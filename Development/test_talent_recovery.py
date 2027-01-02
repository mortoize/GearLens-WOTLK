"""Actual TOC recovery and native learning transitions on both Lua engines."""
import importlib,os,unittest,zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
DEV=ROOT/'Development'

def client(engine):
    v=importlib.import_module('lupa.'+engine).LuaRuntime(unpack_returned_tuples=True)
    a=v.table();load=v.eval('function(s,n,a)return assert(loadstring(s,"@"..n))(n,a)end')
    load((DEV/'tests/wow335_mock.lua').read_text('utf-8-sig'),'wow335_mock.lua',a)
    v.execute('MortoizeLocale_ElvUI_GearLens="huHU";MortoizeLocale_ElvUI_InspectData="huHU"')
    archive=os.environ.get('GEARLENS_TALENT_TEST_ARCHIVE');override=os.environ.get('GEARLENS_TALENT_TEST_SOURCE')
    def source(name):
        if archive:
            with zipfile.ZipFile(archive)as z:return z.read('ElvUI_GearLens/'+name).decode('utf-8-sig')
        return (Path(override)if override else ROOT/'Source/ElvUI_GearLens').joinpath(name).read_text('utf-8-sig')
    peer=ROOT.parent/'ElvUI_InspectData/Source/ElvUI_InspectData'
    for line in (peer/'ElvUI_InspectData.toc').read_text('utf-8-sig').splitlines():
        if line.endswith('.lua'):load((peer/line).read_text('utf-8-sig'),line,a)
    for line in source('ElvUI_GearLens.toc').splitlines():
        if line.endswith('.lua'):load(source(line),line,a)
    # Keep the original host's focus behavior; the historical talent-only
    # fixture supplies no-op focus methods for its unrelated tree tests.
    v.execute('local f=CreateFrame("Frame");local p=getmetatable(f).__index;NativeSetFocus=p.SetFocus;NativeClearFocus=p.ClearFocus')
    load((DEV/'tests/talent_native_mock.lua').read_text('utf-8-sig'),'talent_native_mock.lua',a)
    v.execute('local f=CreateFrame("Frame");local p=getmetatable(f).__index;p.SetFocus=NativeSetFocus;p.ClearFocus=NativeClearFocus')
    v.globals().A=a
    v.execute('''T=A.Talents;C=TALENT_CLIENT;A:InitializeTalents()
      function OnePoint()local t=T:Empty('WARRIOR','Personal original name');t.description='Original description';t.ranks[1][1]=1;return t end
      function Reset()ResetTalentClient('WARRIOR',71,0);C.learnCalls=0;T.lastLearning=nil end
      function Legacy()
        local d={trees={},library={},glyphs={},template='Transparent'}
        for _,k in ipairs({'learn','save','discard','group1','group2','activate'})do d[k]={isSkinned=true,label={}}end
        return d
      end
    ''')
    return v

class TalentRecoveryTests(unittest.TestCase):
    def each(self,body):
        for engine in ('lua51','luajit21'):
            with self.subTest(engine=engine):client(engine).execute(body)

    def test_known_legacy_table_preserved_and_personal_save_survives_reload(self):
        self.each('''local old=Legacy();old.extra={keep='untouched'}
          old.library[1]={template=T.builtins[1]};ElvUI_GearLensTalents=old
          local db=assert(T:Storage());assert(db~=old and db.schema==1 and db.nextID==1)
          assert(rawequal(db.recovery.original,old)and db.recovery.original.extra.keep=='untouched')
          assert(db.recovery.recovered==0 and next(db.templates)==nil and old.schema==nil)
          local id=assert(T:Save(OnePoint()));assert(id=='own:1'and db.nextID==2)
          assert(T:Storage()==db and db.recovery.original==old)
          ElvUI_GearLensTalents=T:Copy(db);local reloaded=assert(T:Storage())
          assert(reloaded.templates[id].name=='Personal original name'and reloaded.nextID==2)
          assert(reloaded.recovery.original.schema==nil and reloaded.recovery.original.extra.keep=='untouched')
          assert(reloaded.recovery.original.recovery==nil)''')

    def test_existing_unknown_future_and_ambiguous_values_remain_unchanged(self):
        self.each('''for _,value in ipairs({'unknown',false,{schema=999,templates={keep=true}},
            {schema=1,templates={},nextID=0},{trees={},library={},glyphs={}}})do
            ElvUI_GearLensTalents=value;assert(not T:Storage());assert(rawequal(ElvUI_GearLensTalents,value))
          end
          local ambiguous=Legacy();ambiguous.templates={keep=true};ElvUI_GearLensTalents=ambiguous
          assert(not T:Storage()and ElvUI_GearLensTalents==ambiguous and ambiguous.templates.keep)
          local valid={schema=1,templates={important=OnePoint()},nextID=42};ElvUI_GearLensTalents=valid
          assert(T:Storage()==valid and valid.recovery==nil and valid.nextID==42)
          ElvUI_GearLensTalents=nil;assert(T:Storage().schema==1)
          local object=Legacy();object.GetObjectType=function()return 'Frame'end;ElvUI_GearLensTalents=object
          assert(not T:Storage()and ElvUI_GearLensTalents==object)''')

    def test_unique_personal_rows_recovered_without_promoting_builtins_or_aliasing(self):
        self.each('''local old=Legacy();local own=OnePoint();own.id='own:7';own.status='personal';own.source='My source'
          old.library[1]={template=own};old.library[2]={template=T.builtins[1]}
          local duplicate=OnePoint();duplicate.id='own:8';duplicate.status='personal'
          old.library[3]={template=duplicate};old.library[4]={template=T:Copy(duplicate)}
          local broken=OnePoint();broken.id='own:9';broken.status='personal';broken.ranks[1][1]=99
          old.library[5]={template=broken};ElvUI_GearLensTalents=old
          local db=assert(T:Storage());assert(db.recovery.recovered==1 and db.nextID==8)
          assert(db.templates['own:7'].source=='My source'and not db.templates['own:8']and not db.templates['own:9'])
          local count=0;for _ in pairs(db.templates)do count=count+1 end;assert(count==1)
          db.templates['own:7'].ranks[1][1]=2;assert(own.ranks[1][1]==1)
          assert(db.recovery.original.library[3].template==duplicate)
          local huge=Legacy();for i=1,201 do huge.library[i]={}end;ElvUI_GearLensTalents=huge
          assert(not T:Storage()and ElvUI_GearLensTalents==huge)''')

    def test_rejected_native_preview_reports_original_talent_and_exact_ranks(self):
        self.each('''Reset();C.reject=true;local ok,why,code=T:Commit(OnePoint(),false,1,false)
          assert(not ok and code=='PREVIEW_REJECTED'and why:find('/glt diagnostics',1,true))
          local r=T.lastLearning;assert(r.expectedRank==1 and r.rank==0 and r.previewRank==0)
          assert(r.talent==T.trees.WARRIOR[1].nodes[1].name and r.nativeIndex==#T.trees.WARRIOR[1].nodes)
          assert(C.mode=='0'and r.cvarRestored and C.learnCalls==0 and not T.transaction)
          local text=T:LearningDiagnostics();assert(text:find('code=PREVIEW_REJECTED',1,true))
          assert(text:find('expectedRank=1',1,true)and text:find(r.talent,1,true))
          assert(not text:find('Player-Test',1,true)and not text:find('Personal original name',1,true)and #text<8192)''')

    def test_preconditions_are_distinct_and_issue_no_learning_request(self):
        self.each('''Reset();C.combat=true;local _,_,code=T:Commit(OnePoint(),false,1,false);assert(code=='COMBAT')
          Reset();local _,_,code=T:Commit(OnePoint(),false,2,false);assert(code=='INACTIVE_GROUP')
          Reset();local t=OnePoint();C.groups[1]={ranks=T:Copy(t.ranks),preview=T:Copy(t.ranks)}
          local _,_,code=T:Commit(T:Empty('WARRIOR'),false,1,false);assert(code=='RESET_REQUIRED')
          assert(T.lastLearning.expectedRank==0 and T.lastLearning.rank==1)
          Reset();AddPreviewTalentPoints=nil;local _,_,code=T:Commit(OnePoint(),false,1,false)
          assert(code=='API_UNAVAILABLE'and C.mode=='0'and C.learnCalls==0 and #C.calls==0)''')

    def test_existing_preview_and_actual_point_budget_are_reported_before_mutation(self):
        self.each('''Reset();C.mode='1';assert(T:LiveClick(1,1,1))
          local calls=#C.calls;local _,_,code=T:Commit(OnePoint(),false,1,false)
          assert(code=='PENDING_PREVIEW'and #C.calls==calls and C.learnCalls==0)
          assert(T.lastLearning.expectedRank==0 and T.lastLearning.rank==0 and T.lastLearning.previewRank==1)
          Reset();C.budget=0;local _,_,code=T:Commit(OnePoint(),false,1,false)
          assert(code=='POINTS'and #C.calls==0 and C.learnCalls==0 and C.mode=='0')''')

    def test_reset_diagnostic_identifies_the_learned_rank_to_remove_not_an_earlier_addition(self):
        self.each('''Reset();local current=T:Empty('WARRIOR');current.ranks[1][2]=1
          C.groups[1]={ranks=T:Copy(current.ranks),preview=T:Copy(current.ranks)}
          local _,_,code=T:Commit(OnePoint(),false,1,false)
          assert(code=='RESET_REQUIRED'and T.lastLearning.index==2 and T.lastLearning.expectedRank==0 and T.lastLearning.rank==1)
          assert(#C.calls==0 and C.learnCalls==0)''')

    def test_mode_rejection_and_wrong_native_rank_are_visible_without_unchecked_commit(self):
        self.each('''Reset();local setter=SetCVar
          SetCVar=function(key,value)if tostring(value)~='1'then setter(key,value)end end
          local _,_,code=T:Commit(OnePoint(),false,1,false)
          assert(code=='MODE_REJECTED'and #C.calls==0 and C.learnCalls==0 and C.mode=='0')
          SetCVar=setter;Reset();local add=AddPreviewTalentPoints
          AddPreviewTalentPoints=function(tab,index,delta,pet,group)add(tab,index,delta+1,pet,group)end
          local _,_,code=T:Commit(OnePoint(),false,1,false)
          assert(code=='PREVIEW_REJECTED'and T.lastLearning.expectedRank==1 and T.lastLearning.previewRank==2)
          assert(C.learnCalls==0 and C.mode=='0'and T:Total(T:Read(false,1).ranks)==0)''')

    def test_request_confirmation_and_timeout_use_observed_ranks_without_retry(self):
        self.each('''Reset();C.delay=true;assert(T:Commit(OnePoint(),false,1,false))
          assert(T.lastLearning.code=='REQUESTED'and T.transaction and C.learnCalls==1)
          assert(T:Total(T:Read(false,1).ranks)==0)
          DeliverTalentLearning();T:CheckTransaction(.1)
          assert(not T.transaction and T.lastLearning.code=='CONFIRMED'and C.learnCalls==1)
          Reset();C.delay=true;assert(T:Commit(OnePoint(),false,1,false));T:CheckTransaction(8)
          assert(not T.transaction and T.lastLearning.code=='TIMEOUT'and T.lastLearning.rank==0)
          assert(C.learnCalls==1 and C.mode=='0'and T:Total(T:Read(false,1).ranks)==0)''')

    def test_group_or_combat_change_during_staging_does_not_commit_or_clear_new_context(self):
        self.each('''for _,fault in ipairs({'group','combat','guid'})do
            Reset();local native=AddPreviewTalentPoints;local guid=UnitGUID;local changed=false
            if fault=='guid'then UnitGUID=function(u)if changed then return 'NewIdentity'end;return guid(u)end end
            AddPreviewTalentPoints=function(...)native(...);changed=true
              if fault=='group'then C.active=2 elseif fault=='combat'then C.combat=true end end
            local _,_,code=T:Commit(OnePoint(),false,1,false)
            assert(code=='CONTEXT_CHANGED'and C.learnCalls==0 and not T.transaction and C.mode=='0')
            assert(C.groups[1].preview[1][1]==1 and C.groups[1].ranks[1][1]==0)
            AddPreviewTalentPoints=native;UnitGUID=guid
          end''')

    def test_restore_failure_keeps_an_already_sent_request_under_observation(self):
        self.each('''Reset();C.delay=true;local setter=SetCVar
          SetCVar=function(key,value)if tostring(value)~='0'then setter(key,value)end end
          local ok,_,code=T:Commit(OnePoint(),false,1,false)
          assert(not ok and code=='CVAR_RESTORE'and T.transaction and C.learnCalls==1)
          assert(T.lastLearning.cvarRestored==false and T.lastLearning.restoreError)
          SetCVar=setter;DeliverTalentLearning();T:CheckTransaction(.1)
          assert(not T.transaction and T.lastLearning.code=='CONFIRMED'and T.lastLearning.cvarRestored==false)''')

    def test_existing_preview_and_native_exception_preserve_user_preview(self):
        self.each('''Reset();C.mode='1';assert(T:LiveClick(1,1,1))
          local read=T:Read(false,1);local native=LearnPreviewTalents
          LearnPreviewTalents=function()error('controlled native failure')end
          local ok,_,code=T:Commit(read.preview,false,1,true)
          assert(not ok and code=='NATIVE_ERROR'and C.mode=='1'and T:Read(false,1).pending)
          LearnPreviewTalents=native;assert(T:Commit(T:Read(false,1).preview,false,1,true))
          T:CheckTransaction(.1);assert(T.lastLearning.code=='CONFIRMED')''')

    def test_diagnostics_dialog_is_copyable_and_cannot_import_the_report(self):
        self.each('''Reset();C.reject=true;T:Commit(OnePoint(),false,1,false)
          SlashCmdList.GEARENS_TALENTS('  diagnostics  ')
          assert(T.dialog and T.dialog.box:GetText():find('code=PREVIEW_REJECTED',1,true))
          assert(not T.dialog.accept:IsShown()and T.dialog.title:GetText()=='Talent-tanulás diagnosztikája')
          assert(T.dialog.box:HasFocus()and #T.dialog.box:GetText()<8192)
          T:Dialog('import');assert(T.dialog.accept:IsShown())
          T:Dialog('export','GLT1');assert(not T.dialog.accept:IsShown())
          assert(C.learnCalls==0 and not T.transaction)''')

    def test_manual_preview_wait_timeout_repeat_and_late_confirmation(self):
        self.each('''Reset();C.mode='1';C.delay=true;T:Toggle()
          T:TalentClick(1,1,'LeftButton')
          local node=T.frame.trees[1].nodes[1]
          assert(node.delta:GetText():find('+1',1,true) and node.rank:GetText():find('0/',1,true))
          T:Learn();assert(C.learnCalls==1 and T.transaction)
          T:CheckTransaction(8.1)
          assert(not T.transaction and T.lastLearning.code=='TIMEOUT' and node.rankValue==0)
          assert(T:Read(false,1).pending and T:PendingLearning(false,1))
          T:Learn();assert(C.learnCalls==1)
          DeliverTalentLearning();T:CheckTransaction(0)
          assert(T.lastLearning.code=='CONFIRMED' and T.lastLearning.phase=='late_confirmation')
          assert(node.rankValue==1 and not T:PendingLearning(false,1) and C.learnCalls==1)''')

    def test_manual_preview_lost_or_changed_before_click_never_submits(self):
        self.each('''Reset();C.mode='1';T:Toggle();T:TalentClick(1,1,'LeftButton')
          ResetGroupPreviewTalentPoints(false,1);T:Learn()
          assert(T.lastLearning.code=='PREVIEW_CHANGED' and C.learnCalls==0)
          T:TalentClick(1,1,'LeftButton')
          C.groups[1].preview[1][1]=2;T:Learn()
          assert(T.lastLearning.code=='PREVIEW_CHANGED' and C.learnCalls==0)''')

    def test_manual_ranks_ignore_glyph_metadata_without_editing_glyphs(self):
        self.each('''Reset();C.mode='1';C.glyphs[1]={[1]=999999};T:Toggle()
          SetCVar=function()error('No CVar writes for an existing preview')end
          T:TalentClick(1,1,'LeftButton');T:TalentClick(1,1,'LeftButton')
          T:Learn();T:CheckTransaction(.1)
          assert(T.lastLearning.code=='CONFIRMED' and C.learnCalls==1)
          assert(T:Read(false,1).ranks[1][1]==2 and C.glyphs[1][1]==999999)
          assert(not T:Validate(T:Read(false,1).preview))''')

    def test_manual_partial_confirmation_group_isolation_and_discard(self):
        self.each('''Reset();C.mode='1';C.delay=true;T:Toggle()
          T:TalentClick(1,1,'LeftButton');T:TalentClick(1,1,'LeftButton');T:Learn()
          C.groups[1].ranks[1][1]=1;T:CheckTransaction(8)
          assert(T.frame.trees[1].nodes[1].rankValue==1 and T:PendingLearning(false,1))
          C.active=2;T:Live(false,2);assert(not T:PendingLearning(false,2))
          C.active=1;T:Live(false,1);assert(T:Discard())
          assert(not T:PendingLearning(false,1) and T:Read(false,1).ranks[1][1]==1 and C.learnCalls==1)''')

    def test_manual_full_build_and_late_poll_without_event(self):
        self.each('''Reset();C.mode='1';C.delay=true
          local target
          for _,plan in ipairs(T.builtins) do
            if plan.key=='WARRIOR' and T:Total(plan.ranks)==71 then target=plan;break end
          end
          assert(target)
          for tab,tree in ipairs(T.trees.WARRIOR) do
            for row=1,11 do for index,node in ipairs(tree.nodes) do
              if node.row==row then for i=1,target.ranks[tab][index] do assert(T:LiveClick(tab,index,1)) end end
            end end
          end
          T:Toggle();T:Learn();T:CheckTransaction(8)
          assert(T:WatchLateLearning() and C.learnCalls==1)
          DeliverTalentLearning();T:CheckTransaction(.6)
          assert(not T:WatchLateLearning() and T.lastLearning.code=='CONFIRMED')
          assert(T:Total(T:Read(false,1).ranks)==71 and C.learnCalls==1)''')

if __name__=='__main__':unittest.main()
