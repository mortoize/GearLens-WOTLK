"""Ranking content, native freshness and lifecycle through the actual provider."""
import unittest
from pathlib import Path
from group_ranking_fixture import game,socketed

class GroupRankingInputTests(unittest.TestCase):
    def test_inventory_pending_event_cancels_previously_verified_ranking(self):
        v=game();v.execute('''
          Seed(4);local rank=FinishRank();assert(#rank.rows==4)
          I:Emit('GEAR_PENDING','Member2')
          assert(A.groupRank==nil,'Pending native equipment retained the published ranking')
        ''')
    def test_context_input_key_refactor_preserves_exact_original_bytes(self):
        frozen=(Path(__file__).parent/'tests/group_context_key_before.lua').read_text('utf-8-sig')
        for complex_gear in (False,True):
            with self.subTest(socketed=complex_gear):
                v=game();v.execute('Seed(4)')
                if complex_gear:socketed(v)
                v.execute("KeyBefore=A:ContextInputKey(A.context);EmptyBefore=A:ContextInputKey(nil)")
                v.eval('function(s)return assert(loadstring(s))("reference",A)end')(frozen)
                self.assertEqual(v.globals().KeyBefore,v.eval('A:ContextInputKey(A.context)'))
                self.assertEqual(v.globals().EmptyBefore,v.eval('A:ContextInputKey(nil)'))

    def test_repeated_pending_poll_has_bounded_work_and_preserves_final_rows(self):
        v=game();v.execute('''
          Seed(4);local rank=A:GroupRanking(Item);TickRank();local instructions=0
          debug.sethook(function()instructions=instructions+1000 end,'',1000)
          for i=1,1000 do assert(A:GroupRanking(Item)==rank)end
          debug.sethook()
          assert(instructions<1000000,'Pending polling repeatedly traversed complete mathematical inputs')
          for i=1,4 do TickRank()end
          assert(not rank.pending and #rank.rows==4 and rank.missing==0)
        ''')

    def test_complete_real_evaluator_rank_matches_frozen_for_plain_and_socketed_equipment(self):
        for complex_gear in (False,True):
            with self.subTest(socketed=complex_gear):
                books=[]
                for legacy in (True,False):
                    v=game(legacy=legacy);v.execute('Seed(8)')
                    if complex_gear:socketed(v)
                    v.execute('local rank=FinishRank();assert(#rank.rows==8 and rank.missing==0 and rank.total==8);Book=RankBook(rank)')
                    books.append(v.globals().Book)
                self.assertEqual(books[0],books[1])

    def test_native_timestamp_commits_and_equivalent_roster_finish_current_rank(self):
        v=game();v.execute('''
          Seed(40);local calls=0;local native=A.RankMember
          A.RankMember=function(self,...)calls=calls+1;return native(self,...)end
          local rank=A:GroupRanking(Item);local revision=I.group.revision
          for i=1,40 do
           TickRank();Epoch=Epoch+1;I:Commit('raid2',Record('raid2',Epoch))
           if i%2==0 then I:RefreshGroup()end
           assert(A:GroupRanking(Item)==rank,'Timestamp/roster notification discarded current mathematical inputs')
          end
          TickRank();assert(not rank.pending and #rank.rows==40 and calls==40)
          assert(I.group.revision>revision,'Native group revision ownership was redefined')
        ''')

    def test_native_cached_to_updated_state_refreshes_rows_without_losing_results(self):
        v=game();v.execute('''
          Seed(4);I.group.members.Member2.state='C'
          local rank=A:GroupRanking(Item);for i=1,5 do TickRank()end
          assert(not rank.pending and #rank.rows==4)
          local row;for _,r in ipairs(rank.rows)do if r.name=='Member2'then row=r end end
          assert(row and row.state=='C')
          Epoch=Epoch+1;I:Commit('raid2',Record('raid2',Epoch))
          assert(A:GroupRanking(Item)==rank and row.state=='U','Fresh state was hidden or unchanged score work discarded')
        ''')

    def test_unrelated_inspect_close_metric_and_outside_updates_preserve_group_work(self):
        v=game();v.execute('''
          Seed(4);local rank=A:GroupRanking(Item);TickRank()
          for _,event in ipairs({'INSPECT_CLOSED','METRIC','UPDATE','PROFESSIONS'})do
           I:Emit(event,'Outsider');assert(A:GroupRanking(Item)==rank,'Unrelated observer event discarded group inputs')
          end
          for i=1,4 do TickRank()end;assert(not rank.pending and #rank.rows==4)
        ''')

    def test_each_record_equipment_gem_and_talent_input_invalidates(self):
        changes=["r.guid='OtherSource'","r.name='Renamed'","r.class='HUNTER'","r.level=79",
                 "r.race='Human'","r.faction='Alliance'","r.activeGroup=2","r.pointsText='0/1/0'",
                 "r.ranks=';1:1:1:2;'","r.gear=r.gear..';18=x'","r.specIndex=2",
                 "r.gearComplete=false","r.talentsComplete=false","r.equipment[11]=Link(2)",
                 "r.gems[11]={[1]=40113}"]
        for change in changes:
            with self.subTest(change=change):
                v=game();v.execute('''
                  Seed(3);local rank=FinishRank();local r=Record('raid2',Epoch+1)
                '''+change+'''
                  -- Emit the actual service callback with the controlled input;
                  -- bypass metric production for deliberately invalid raw shapes.
                  I.group.members.Member2.data=r;I.group.revision=I.group.revision+1
                  I.preparingMetrics=true;I:Emit('UPDATE','Member2');I.preparingMetrics=nil
                  assert(A.groupRank~=rank,'A changed mathematical/source input retained an old rank')
                ''')

    def test_native_profession_presence_values_and_provider_only_refresh(self):
        v=game();v.execute('''
          Seed(4);local rank=FinishRank()
          assert(I:SetProfessions('Member2',{},'First',false));assert(A.groupRank~=rank)
          rank=FinishRank();local revision=I.professionRevision
          assert(I:SetProfessions('Member2',{},'Second',false));assert(I.professionRevision>revision)
          assert(A:GroupRanking(Item)==rank,'Provider label invalidated equal profession inputs')
          assert(I:SetProfessions('Member2',{[755]=400},'Second',false));assert(A.groupRank~=rank)
          rank=FinishRank();assert(I:SetProfessions('Member2',{[755]=450},'Second',false));assert(A.groupRank~=rank)
        ''')

    def test_membership_order_and_self_role_changes_discard_old_rank(self):
        changes=["GroupCount=3;I:RefreshGroup()",
                 "local native=UnitGUID;UnitGUID=function(unit)if unit=='raid2'then return 'Member3'elseif unit=='raid3'then return 'Member2'end;return native(unit)end;I:RefreshGroup()",
                 "I.group.members.Member2.self=true;I:Emit('ROSTER')"]
        for change in changes:
            with self.subTest(change=change):
                v=game();v.execute('Seed(4);local rank=A:GroupRanking(Item);TickRank();TickRank();'+change+'''
                  assert(A.groupRank~=rank,'Changed roster ownership/order reused old ranking')
                  local fresh=FinishRank();local seen={}
                  for _,row in ipairs(fresh.rows)do assert(not seen[row.name],'Reordered roster duplicated a processed member');seen[row.name]=true end
                  assert(#fresh.rows==#I.group.order)
                  for _,id in ipairs(I.group.order)do assert(seen[I.group.members[id].name],'Reordered roster omitted a member')end
                ''')

    def test_owner_change_between_ticks_stops_before_another_member_is_evaluated(self):
        for change in ("local c={};for k,v in pairs(A.context)do c[k]=v end;A.context=c",
                       "A.context.revision=A.context.revision+1"):
            with self.subTest(change=change):
                v=game();v.execute('''
                  Seed(4);local native=A.RankMember;local calls=0
                  A.RankMember=function(self,...)calls=calls+1;return native(self,...)end
                  local rank=A:GroupRanking(Item);TickRank();assert(calls==1 and #rank.rows==1)
                '''+change+'''
                  TickRank();assert(calls==1 and #rank.rows==1 and rank.pending)
                  assert(A.groupRank~=rank and not A.rankWorker.scripts.OnUpdate,'Old owner continued another calculation')
                ''')

    def test_stable_missing_metadata_finishes_before_a_later_recovery_retry(self):
        v=game();v.execute('''
          Seed(4)
          function MissingRecord()
           local r=Record('raid2',Epoch);r.equipment[11]=Link(9);SyncRecordGear(r);return r
          end
          I.preparingMetrics=true;I:Commit('raid2',MissingRecord());I.preparingMetrics=nil
          local rank=A:GroupRanking(Item)
          for i=1,4 do
           TickRank();Epoch=Epoch+1;I.preparingMetrics=true;I:Commit('raid2',MissingRecord());I.preparingMetrics=nil
           assert(A:GroupRanking(Item)==rank,'Missing metadata starved stable running work')
          end
          TickRank();assert(not rank.pending and rank.missing==1 and #rank.rows==3)
          FixtureItems[995009]=FixtureItems[995001]
          I.preparingMetrics=true;I:Commit('raid2',MissingRecord());I.preparingMetrics=nil
          assert(A.groupRank~=rank,'Completed missing result never retried recovered native metadata')
          local recovered=FinishRank();assert(recovered.missing==0 and #recovered.rows==4)
        ''')

    def test_player_settings_context_and_candidate_metadata_revalidate_before_reuse(self):
        changes=["A:Settings().advice.arpMode='OFF'","A:Settings().model.raidHaste=false",
                 "A.context.talents.focusedPower=2","A.context.revision=A.context.revision+1",
                 "local c={};for k,v in pairs(A.context)do c[k]=v end;A.context=c",
                 "Item.meta.s.sp=300",
                 "local replacement={};for k,v in pairs(Item)do replacement[k]=v end;local meta={};for k,v in pairs(Item.meta)do meta[k]=v end;meta.s={sp=300};replacement.meta=meta;Item=replacement"]
        for change in changes:
            with self.subTest(change=change):
                v=game();v.execute('Seed(4);local rank=FinishRank();'+change+";assert(A:GroupRanking(Item)~=rank,'Changed player/model/candidate input reused old rank')")

    def test_final_publication_revalidates_inputs_changed_without_a_notification(self):
        v=game();v.execute('''
          Seed(4);local rank=A:GroupRanking(Item)
          for i=1,4 do TickRank()end;assert(rank.pending and #rank.rows==4)
          A.context.talents.focusedPower=2;TickRank()
          assert(rank.pending and A.groupRank~=rank and not A.rankWorker.scripts.OnUpdate,
           'Final rank published after its mathematical input changed')
        ''')

    def test_native_callback_reentry_cannot_append_to_or_publish_an_abandoned_job(self):
        v=game();v.execute('''
          Seed(4);local native=A.RankMember;local first=true
          A.RankMember=function(self,...)
           local row,why=native(self,...)
           if first then first=false;I.group.members.Member2.data.equipment[11]=Link(2);I:Emit('ROSTER')end
           return row,why
          end
          local rank=A:GroupRanking(Item);TickRank();A.RankMember=native
          assert(A.groupRank~=rank and rank.pending and #rank.rows==0,'Reentrant changed inputs committed an old row')
          assert(not A.rankWorker.scripts.OnUpdate)
          assert(not FinishRank().pending)
        ''')

    def test_purge_leave_and_visible_card_hide_release_the_current_job(self):
        for action in ("I:Emit('PURGED')","GroupCount=0;I:RefreshGroup()","A.card:Show();A.card:Hide()"):
            with self.subTest(action=action):
                v=game();v.execute('Seed(4);local rank=A:GroupRanking(Item);TickRank();'+action+'''
                  assert(A.groupRank==nil and A.groupRankingJob==nil and not A.rankWorker.scripts.OnUpdate)
                  assert(rank.pending,'Cancellation published a finished result')
                ''')

    def test_unknown_metatable_protected_false_and_large_record_maps_keep_legacy_invalidation(self):
        changes=["setmetatable(r,{__metatable=false})","setmetatable(r.equipment,{__metatable=false})",
                 "setmetatable(r.gems,{__metatable=false})","r.gems[11]=setmetatable({},{__metatable=false})",
                 "for i=1,129 do r.equipment['unused'..i]=Link(1)end","r.level=0/0","r.level=math.huge",
                 "I.group.order[5]='Member2'"]
        for change in changes:
            with self.subTest(change=change):
                v=game();v.execute("Seed(4);local r=I.group.members.Member2.data;"+change+'''
                  local rank=A:GroupRanking(Item);assert(rank.inputs==nil,'Unsupported dynamic record was cached')
                  assert(A:GroupRanking(Item)==rank,'Legacy native revision no longer reused current work')
                  I.preparingMetrics=true;I:Emit('UPDATE','Member2');I.preparingMetrics=nil
                  assert(A.groupRank~=rank,'Unknown record lost original callback invalidation')
                ''')

    def test_timestamp_refresh_does_not_retain_old_record_or_roster_graphs(self):
        v=game();v.execute('''
          Seed(4);local rank=A:GroupRanking(Item)
          local weak=setmetatable({I.group.members.Member2.data,I.group.members.Member2.data.equipment,I.group},{__mode='v'})
          Epoch=Epoch+1;I:Commit('raid2',Record('raid2',Epoch));I:RefreshGroup()
          collectgarbage('collect');collectgarbage('collect')
          assert(weak[1]==nil and weak[2]==nil and weak[3]==nil,'Ranking retained old producer graphs')
          assert(A:GroupRanking(Item)==rank)
          A:ReleaseGroupRanking();assert(not A.groupRankingJob and not A.rankWorker.scripts.OnUpdate)
        ''')

if __name__=='__main__':unittest.main(verbosity=2)
