"""The actual ranking worker, real evaluator and consumer-owned yield boundary."""
import unittest
from group_ranking_fixture import game,socketed

def sliced_game(reference=False):
    v=game(group_reference='group_ranking_s42_before.lua'if reference else None)
    v.execute('Seed(4)');socketed(v)
    v.execute('''
      SliceClock=0;debugprofilestop=function()SliceClock=SliceClock+.1;return SliceClock end
      function FinishSlices()
       local rank=A:GroupRanking(Item)
       for i=1,20000 do
        assert(A.groupRank==rank,'Rank was abandoned while draining unchanged inputs')
        if not rank.pending then return rank end
        local ok,err=pcall(TickRank);assert(ok,err)
        assert(A.comparisonBatch==nil,'Comparison ownership escaped a native frame')
       end
       assert(false,'Stable sliced ranking never completed')
      end
    ''')
    return v

class GroupRankingSliceTests(unittest.TestCase):
    def test_one_native_frame_suspends_a_real_socketed_member_without_a_partial_row(self):
        v=sliced_game();v.execute('''
          local rank=A:GroupRanking(Item);TickRank()
          assert(rank.pending and #rank.rows==0 and A.groupRankingJob and A.groupRankingJob.index==1,
           'A full real socketed RankMember still ran in a single native callback')
          assert(A.groupRankingJob.thread and coroutine.status(A.groupRankingJob.thread)=='suspended')
          assert(A.comparisonBatch==nil,'The consumer batch escaped its resume scope')
        ''')

    def test_completed_socketed_rank_matches_the_frozen_synchronous_worker(self):
        books=[]
        for reference in (True,False):
            v=sliced_game(reference);v.execute('local rank=FinishSlices();assert(#rank.rows==4 and rank.missing==0);Book=RankBook(rank)')
            books.append(v.globals().Book)
        self.assertEqual(books[0],books[1])

    def test_public_rank_member_remains_synchronous_inside_pcall(self):
        v=sliced_game();v.execute('''
          local ok,row,why=pcall(A.RankMember,A,Item,I.group.members.Self)
          assert(ok and row and row.name=='Self'and row.status=='upgrade'and why==nil)
          assert(A.comparisonBatch==nil and A.groupRankingJob==nil)
        ''')

    def test_native_callback_pcall_has_a_separate_ranking_yield_boundary(self):
        v=sliced_game();v.execute('''
          local errors={};geterrorhandler=function()return function(err)errors[#errors+1]=err end end
          local rank=A:GroupRanking(Item);local listener={}
          I:RegisterCallback(listener,function()TickRank()end);I:Emit('RANK_BOUNDARY');I:UnregisterCallback(listener)
          assert(#errors==0 and rank.pending and #rank.rows==0)
          assert(A.groupRankingJob.thread and coroutine.status(A.groupRankingJob.thread)=='suspended')
          assert(A.comparisonBatch==nil and #FinishSlices().rows==4)
        ''')

    def test_final_fit_score_yield_keeps_the_latest_native_state_at_row_commit(self):
        v=sliced_game();v.execute('''
          I.group.members.Self.state='C';local rank=A:GroupRanking(Item);TickRank()
          local job=A.groupRankingJob;local thread=job.thread;local inScore=false;local target=A.Score
          assert(thread and coroutine.status(thread)=='suspended')
          debug.sethook(thread,function(event)
           if debug.getinfo(2,'f').func==target then
            if event=='call'then inScore=true elseif event=='return'then inScore=false end
           end
          end,'cr')
          for i=1,10000 do if inScore then break end;TickRank();assert(A.groupRankingJob==job and job.index==1)end
          assert(inScore,'Final Score/Usefulness was not suspended by the ranking batch')
          debug.sethook(thread)
          local record={};for k,value in pairs(I.group.members.Self.data)do record[k]=value end
          record.stamp=Epoch+1;record.state='U'
          I.preparingMetrics=true;I:Commit('player',record);I.preparingMetrics=nil
          assert(A.groupRank==rank and I.group.members.Self.state=='U')
          local completed=FinishSlices();local own
          for _,row in ipairs(completed.rows)do if row.name=='Self'then own=row end end
          assert(own and own.state=='U','Suspended final fit published an outdated cached state')
        ''')

    def test_timestamp_only_updates_between_every_slice_do_not_restart_a_member(self):
        v=sliced_game();v.execute('''
          local rank=A:GroupRanking(Item);local starts=0;local last
          for i=1,20000 do
           if not rank.pending then break end
           TickRank();local job=A.groupRankingJob
           if job and job.thread and job.thread~=last then starts=starts+1;last=job.thread end
           Epoch=Epoch+1
           local record={};for k,value in pairs(I.group.members.Member2.data)do record[k]=value end;record.stamp=Epoch
           I.preparingMetrics=true;I:Commit('raid2',record);I.preparingMetrics=nil
           assert(A:GroupRanking(Item)==rank,'Timestamp notifications repeatedly discarded an in-flight member')
          end
          assert(not rank.pending and #rank.rows==4 and starts==4)
          assert(A.comparisonBatch==nil and A.groupRankingJob==nil)
        ''')

    def test_changed_native_record_cancels_suspended_math_and_recovers(self):
        v=sliced_game();v.execute('''
          local rank=A:GroupRanking(Item);TickRank();local old=A.groupRankingJob
          assert(old.thread and coroutine.status(old.thread)=='suspended')
          local record={};for k,value in pairs(I.group.members.Member2.data)do record[k]=value end
          record.ranks=';1:1:1:2;';I.preparingMetrics=true;I:Commit('raid2',record);I.preparingMetrics=nil
          assert(A.groupRank~=rank and A.groupRankingJob~=old and #rank.rows==0)
          assert(A.comparisonBatch==nil and not A.rankWorker.scripts.OnUpdate)
          assert(#FinishSlices().rows==4)
        ''')

    def test_context_configuration_and_query_owner_changes_cancel_before_resume(self):
        changes=["local c={};for k,v in pairs(A.context)do c[k]=v end;A.context=c",
                 "A.context.revision=A.context.revision+1","A:Settings().advice.arpMode='OFF'",
                 "local native=GetItemInfo;GetItemInfo=function(...)return native(...)end",
                 "GetItemStats=function()return {}end","GetItemGem=function()return nil end",
                 "local native=A.Compare;A.Compare=function(...)return native(...)end",
                 "local native=A.TooltipWorkYield;A.TooltipWorkYield=function(...)return native(...)end",
                 "debugprofilestop=function()return 0 end"]
        for change in changes:
            with self.subTest(change=change):
                v=sliced_game();v.execute('local rank=A:GroupRanking(Item);TickRank();local old=A.groupRankingJob;'+change+'''
                  TickRank();assert(A.groupRank~=rank and A.groupRankingJob~=old and #rank.rows==0)
                  assert(A.comparisonBatch==nil and not A.rankWorker.scripts.OnUpdate)
                ''')

    def test_new_candidate_replaces_suspended_math_without_committing_the_old_row(self):
        v=sliced_game();v.execute('''
          local old=A:GroupRanking(Item);TickRank();local job=A.groupRankingJob
          local replacement={};for k,value in pairs(Item)do replacement[k]=value end
          local meta={};for k,value in pairs(Item.meta)do meta[k]=value end;meta.s={sp=300,int=50,sta=80}
          replacement.meta=meta;Item=replacement
          local fresh=A:GroupRanking(Item);assert(fresh~=old and A.groupRankingJob~=job)
          assert(old.pending and #old.rows==0 and A.comparisonBatch==nil)
          local completed=FinishSlices();assert(completed==fresh and #completed.rows==4)
        ''')

    def test_completed_and_between_member_calculation_owner_changes_invalidate_old_work(self):
        changes=["local native=A.Score;A.Score=function(...)return native(...)end",
                 "local native=A.Compare;A.Compare=function(...)return native(...)end",
                 "local native=A.RankMember;A.RankMember=function(...)return native(...)end",
                 "local native=A.ContextFromRecord;A.ContextFromRecord=function(...)return native(...)end",
                 "local native=GetItemInfo;GetItemInfo=function(...)return native(...)end"]
        for change in changes:
            for completed in (False,True):
                with self.subTest(change=change,completed=completed):
                    v=sliced_game();v.execute('''
                      local rank=A:GroupRanking(Item)
                    '''+('rank=FinishSlices()'if completed else'''
                      for i=1,10000 do if A.groupRankingJob.index==2 then break end;TickRank()end
                      assert(#rank.rows==1 and A.groupRankingJob.index==2 and A.groupRankingJob.thread==nil)
                    ''')+change+('''
                      assert(A:GroupRanking(Item)~=rank,'Finished result reused after its calculation owner changed')
                    '''if completed else'''
                      TickRank();assert(A.groupRank~=rank and rank.pending and #rank.rows==1)
                      assert(A.comparisonBatch==nil and not A.rankWorker.scripts.OnUpdate)
                    '''))

    def test_missing_member_and_unsupported_record_keep_native_missing_and_fallback_behavior(self):
        v=sliced_game();v.execute('''
          I.group.members.Member2.data=nil
          local rank=FinishSlices();assert(#rank.rows==3 and rank.missing==1 and rank.total==4)
          assert(A.comparisonBatch==nil)
        ''')
        v=sliced_game();v.execute('''
          setmetatable(I.group.members.Member2.data,{__metatable=false})
          local rank=A:GroupRanking(Item);assert(rank.inputs==nil);TickRank()
          assert(#rank.rows==1 and A.groupRankingJob.index==2 and A.groupRankingJob.thread==nil)
          assert(A.comparisonBatch==nil)
        ''')

    def test_another_active_comparison_batch_is_neither_used_nor_cleared(self):
        v=sliced_game();v.execute('''
          local rank=A:GroupRanking(Item);local foreign={baselineCache={sentinel=true}};A.comparisonBatch=foreign
          TickRank();assert(A.comparisonBatch==foreign and foreign.baselineCache.sentinel and A.groupRankingJob.index==1 and not A.groupRankingJob.thread)
          A.comparisonBatch=nil;TickRank();assert(A.groupRankingJob.thread and #rank.rows==0)
          A.comparisonBatch=foreign;local thread=A.groupRankingJob.thread;TickRank()
          assert(A.comparisonBatch==foreign and A.groupRankingJob.thread==thread and coroutine.status(thread)=='suspended')
          A.comparisonBatch=nil;assert(#FinishSlices().rows==4)
        ''')

    def test_reentrant_batch_owner_handover_preserves_the_foreign_scope(self):
        v=sliced_game();v.execute('''
          local foreign={baselineCache={sentinel=true}};local native=A.Usefulness
          A.Usefulness=function(self,...)A.comparisonBatch=foreign;return native(self,...)end
          local rank=A:GroupRanking(Item)
          for i=1,10000 do if not A.groupRankingJob then break end;TickRank()end
          assert(A.comparisonBatch==foreign and foreign.baselineCache.sentinel)
          assert(A.groupRank==nil and rank.pending and #rank.rows==0)
          local count=0;for _ in pairs(foreign.baselineCache)do count=count+1 end;assert(count==1)
          A.comparisonBatch=nil;A.Usefulness=native;assert(#FinishSlices().rows==4)
        ''')

    def test_deep_input_change_without_notification_cannot_publish_a_finished_rank(self):
        v=sliced_game();v.execute('''
          local rank=A:GroupRanking(Item);TickRank();A.context.talents.focusedPower=2
          for i=1,20000 do if A.groupRank~=rank then break end;TickRank()end
          assert(rank.pending and A.groupRank==nil and A.groupRankingJob==nil)
          assert(A.comparisonBatch==nil and not A.rankWorker.scripts.OnUpdate)
        ''')

    def test_error_reports_the_original_object_once_and_releases_owned_batch(self):
        v=sliced_game();v.execute('''
          Errors={};geterrorhandler=function()return function(err)Errors[#Errors+1]=err end end
          local rank=A:GroupRanking(Item);TickRank();assert(A.groupRankingJob.thread)
          local native=A.GemStats;local graph={payload={}};local marker={original_error=true,graph=graph}
          local weak=setmetatable({marker,graph,A.groupRankingJob.thread,A.groupRankingJob.batch},{__mode='v'})
          A.GemStats=function()error(marker)end
          for i=1,10000 do if not A.groupRankingJob or #Errors>1 then break end;TickRank()end
          A.GemStats=native
          assert(#Errors==1 and Errors[1]==marker)
          assert(A.comparisonBatch==nil and A.groupRank==nil and not A.rankWorker.scripts.OnUpdate)
          assert(rank.pending and #rank.rows==0)
          Errors[1]=nil;marker=nil;graph=nil
          collectgarbage('collect');collectgarbage('collect')
          assert(weak[1]==nil and weak[2]==nil and weak[3]==nil and weak[4]==nil,
           'Ranking retained the original error graph or failed coroutine')
          assert(#FinishSlices().rows==4 and #Errors==0)
        ''')

    def test_purge_leave_hide_and_release_collect_suspended_thread_and_batch(self):
        for action in ("I:Emit('PURGED')","GroupCount=0;I:RefreshGroup()","A.card:Show();A.card:Hide()","A:ReleaseGroupRanking()"):
            with self.subTest(action=action):
                v=sliced_game();v.execute('''
                  local rank=A:GroupRanking(Item);TickRank()
                  local weak=setmetatable({A.groupRankingJob.thread,A.groupRankingJob.batch},{__mode='v'})
                  assert(weak[1]and weak[2])
                '''+action+'''
                  collectgarbage('collect');collectgarbage('collect')
                  assert(weak[1]==nil and weak[2]==nil,'Canceled ranking retained its coroutine/model batch')
                  assert(A.comparisonBatch==nil and A.groupRank==nil and A.groupRankingJob==nil)
                  assert(not A.rankWorker.scripts.OnUpdate and rank.pending)
                ''')

    def test_missing_clock_capability_and_unknown_wrappers_keep_original_call_shape(self):
        changes=["debugprofilestop=nil","debugprofilestop=function()return 'unknown'end",
                 "A.CreateComparisonBatch=nil","A.TooltipWorkYield=nil",
                 "local native=A.Compare;A.Compare=function(self,...)assert(select('#',...)==5);local ok,value,reason=pcall(native,self,...);assert(ok,value);return value,reason end",
                 "local native=A.Score;A.Score=function(self,...)assert(select('#',...)==3);local ok,value=pcall(native,self,...);assert(ok);return value end",
                 "local native=A.ContextFromRecord;A.ContextFromRecord=function(self,...)local ok,value=pcall(native,self,...);assert(ok);return value end",
                 "local native=A.RankMember;A.RankMember=function(self,...)assert(select('#',...)==2);return native(self,...)end"]
        for change in changes:
            with self.subTest(change=change):
                v=sliced_game();v.execute(change+'''
                  local rank=A:GroupRanking(Item);local ok,err=pcall(TickRank);assert(ok,err)
                  assert(#rank.rows==1 and A.groupRankingJob and A.groupRankingJob.index==2 and A.groupRankingJob.thread==nil)
                  assert(A.comparisonBatch==nil)
                ''')

    def test_all_33_current_profiles_keep_their_complete_frozen_rank_outputs(self):
        probe=game();ids=[p['id']for _,p in probe.globals().A.profiles.items()]
        self.assertEqual(len(ids),33)
        for profile in ids:
            with self.subTest(profile=profile):
                books=[]
                for reference in (True,False):
                    v=sliced_game(reference);v.globals().ProfileID=profile
                    v.execute('''
                      A:ReleaseGroupRanking();GroupCount=1;I:RefreshGroup()
                      local p=A.byID[ProfileID];local c=A.context
                      A:Settings().advice.profile=p.id
                      c.class=p.class;c.activeProfile=p.id;c.talents={};c.profileContexts=nil
                      local stats={str=80,agi=80,sta=80,int=80,spi=80,sp=80,ap=120,hit=30,crit=30,haste=30,def=30,dodge=30,parry=30}
                      for _,meta in pairs(FixtureItems)do
                       meta.s={};for k,value in pairs(stats)do meta.s[k]=value end
                      end
                      for k in pairs(Item.meta.s)do Item.meta.s[k]=Item.meta.s[k]*1.4 end
                      A:ReadGearContext(c);c.revision=c.revision+1;A.planCache={};A.planQueue={};A.planNext=1
                      local tick=TickRank
                      TickRank=function()
                       tick();Epoch=Epoch+1
                       local record={};for k,value in pairs(I.group.members.Self.data)do record[k]=value end;record.stamp=Epoch
                       I.preparingMetrics=true;I:Commit('player',record);I.preparingMetrics=nil
                      end
                      local rank=FinishSlices();assert(rank.total==1 and rank.missing==0)
                      for _,row in ipairs(rank.rows)do assert(row.p.id==ProfileID and row.status=='upgrade'and row.delta>.000001)end
                      Book=RankBook(rank)
                    ''')
                    books.append(v.globals().Book)
                self.assertEqual(books[0],books[1])

if __name__=='__main__':unittest.main(verbosity=2)
