"""Independent stat-budget, cap and actual outfit regressions, original Lua 5.1."""
from pathlib import Path
import json
import os
import unittest
import zipfile
from lupa.lua51 import LuaRuntime

REPO=Path(__file__).resolve().parents[1]
SOURCE=REPO/'Source/ElvUI_GearLens'


def game():
    vm=LuaRuntime(unpack_returned_tuples=True)
    a=vm.table()
    load=vm.eval('function(s,n,a)return assert(loadstring(s,"@"..n))(n,a)end')
    load((REPO/'Development/tests/wow335_mock.lua').read_text(encoding='utf-8-sig'),'wow335_mock.lua',a)
    archive=os.environ.get('GEARLENS_VALUATION_ARCHIVE')
    def raw(name):
        if archive:
            with zipfile.ZipFile(archive) as z:
                path='ElvUI_GearLens/'+name
                if path not in z.namelist():path='Source/'+path
                return z.read(path).decode('utf-8-sig')
        return (SOURCE/name).read_text(encoding='utf-8-sig')
    inspect=REPO.parent/'ElvUI_InspectData/Source/ElvUI_InspectData'
    for line in (inspect/'ElvUI_InspectData.toc').read_text(encoding='utf-8-sig').splitlines():
        if line.endswith('.lua'):load((inspect/line).read_text(encoding='utf-8-sig'),line,a)
    for line in raw('ElvUI_GearLens.toc').splitlines():
        if line.endswith('.lua'):load(raw(line),line,a)
    vm.globals().A=a
    vm.execute('''
      function Context(id,raw,ids,slot,inv,sub,skills)
        slot=slot or 11;inv=inv or 11
        local c={own=true,guid='ValuationPlayer',class=A.byID[id].class,activeProfile=id,level=80,
          talents={},skills=skills or {},actualItems={},equipped={},totals={},gemCounts={},colors={},
          raidHaste=1.05*1.03,raidSpellHit=3,glyphs={},glyphsKnown=true,professionsReported=true}
        local sockets={};ids=ids or {};for i in ipairs(ids)do sockets[i]=4 end
        local item={id=990011,enchant=0,link='item:990011:0:0:0:0:0:0:0:80',
          meta={c=slot==16 and 2 or 4,sub=sub or 0,inv=inv,mask=4294967295,level=80,itemLevel=264,q=4,
            s=raw,sockets=sockets,bonus={},effects={},native=true}}
        c.actualItems[slot]={item=item,gems=ids,s={}};c.equipped[slot]=item.link
        A:GemColors(ids,c.colors);for _,g in pairs(ids)do c.gemCounts[g]=(c.gemCounts[g]or 0)+1 end
        c.readingGear=true
        local s=A:ModelItemStats(item,slot);A:AddStats(s,A:GemStats(item,ids,c,slot));c.actualItems[slot].s=s;A:AddStats(c.totals,s)
        c.readingGear=nil;return c
      end
      function Fill(id,s,c)
        c=c or Context(id,{})
        return A:AdviceFillValue(s,A.byID[id],c,A:AdviceCaps(A.byID[id],c))
      end
      function FillDelta(id,base,key,amount,c)
        local other=A.CopyStats(base);other[key]=(other[key]or 0)+amount
        return Fill(id,other,c)-Fill(id,base,c)
      end
      A:Settings().advice.arpMode='OFF';A:Settings().advice.hasteTargets=false
    ''')
    return vm


class StatValuationTests(unittest.TestCase):
    def check_lua(self,code):
        game().execute(code)

    def test_existing_cap_math_and_locked_plan_contracts(self):
        for name,expected in [('cap_advice_tests.lua',594),('stable_plan_tests.lua',57),('stat_advice_math_tests.lua',212)]:
            with self.subTest(fixture=name):
                vm=game()
                checks=vm.eval('function(s)return assert(loadstring(s))("fixture",A)end')(
                    (REPO/'Development/tests'/name).read_text(encoding='utf-8-sig'))
                self.assertEqual(expected,checks)

    def test_tank_stamina_uses_original_talent_ranks_and_native_delta(self):
        self.check_lua('''
          for _,id in ipairs({'PROTWAR','BTANK'})do
            local c=Context(id,{sta=3000,def=700});c.baseHealth=8000
            for rank=0,3 do
              c.talents={vitality=rank,veteranOfTheThirdWar=rank}
              local x=A:TankMetrics({sta=3000,def=700},A.byID[id],c)
              local y=A:TankMetrics({sta=3030,def=700},A.byID[id],c)
              local expected=id=='PROTWAR' and 300*(1+.03*rank) or 300*1.08*(1+.01*rank)
              assert(math.abs(y.health-x.health-expected)<.00001,id..' stamina rank delta')
              c.liveHealth=50000;c.liveArmor=30000;c.totals={sta=3000,def=700}
              x=A:TankMetrics({sta=3000,def=700},A.byID[id],c)
              y=A:TankMetrics({sta=3030,def=700},A.byID[id],c)
              assert(x.health==50000 and math.abs(y.health-x.health-expected)<.00001,'live calibration keeps correct marginal HP')
              c.liveHealth=nil;c.liveArmor=nil
            end
          end
        ''')

    def test_complete_context_calibrates_vitality_and_veteran_stamina(self):
        self.check_lua('''
          local read=A.ReadTalentRanks;local gear=A.ReadGearContext;local active=A.ActiveProfile
          A.ReadTalentRanks=function(self,c)c.talents={vitality=3,veteranOfTheThirdWar=3}end
          A.ReadGearContext=function(self,c)c.totals={sta=3000,def=700};c.actualItems={}end
          A.ActiveProfile=function(self,c)return c.class=='WARRIOR' and 'PROTWAR' or 'BTANK'end
          GetCombatRating=nil;GetExpertise=nil;UnitDefense=nil;UnitStat=nil;UnitHealthMax=nil;UnitArmor=nil
          UnitBuff=function(_,i)if i==1 then return 'Frost Presence',nil,nil,nil,nil,nil,nil,nil,nil,nil,48263 end end
          for _,class in ipairs({'WARRIOR','DEATHKNIGHT'})do
            local c={class=class,own=true,level=80};A:CompleteContext(c)
            local expected=class=='WARRIOR' and 1.09 or 1.03*1.08
            assert(math.abs(c.staminaMultiplier-expected)<.00001,'actual CompleteContext talent multiplier')
          end
        ''')

    def test_resto_chain_heal_stat_budget_reverses_with_existing_stats(self):
        self.check_lua('''
          local c=Context('RESTOSH',{});local p=A.byID.RESTOSH
          for _,row in ipairs({{3000,600,false},{4000,600,true},{4000,1500,false},{5000,1500,true}})do
            local s={sp=row[1],haste=row[2]};local sp=FillDelta('RESTOSH',s,'sp',23,c)
            local haste=FillDelta('RESTOSH',s,'haste',20,c)
            assert((haste>sp)==row[3],'independent CH equal-gem-budget winner')
            local expected=(1130+1.3428*row[1])*20/(100*32.78998947)/1.3428*1.05*1.03
            assert(math.abs(haste-expected)<.001,'CH haste derivative follows cast formula')
          end
        ''')

    def test_observed_healing_calibration_changes_marginal_gem_choice_without_foreign_reads(self):
        self.check_lua('''
          local c=Context('RESTOSH',{sp=3000,int=1000,haste=600})
          UnitBonusHealing=function()return 4000 end
          A:AdviceCalibrateStats(c)
          assert(c.adviceHealingOffset==1000,'observed healing includes passive sources')
          local s=c.totals
          assert(FillDelta('RESTOSH',s,'haste',20,c)>FillDelta('RESTOSH',s,'sp',23,c),'observed4000 SP changes CH winner')
          c.talents.naturesBlessing=3
          assert(FillDelta('RESTOSH',s,'int',20,c)>FillDelta('RESTOSH',s,'int',20,Context('RESTOSH',{})), 'Intellect healing conversion')
          local key=A:CapAdviceKey(c);c.adviceHealingOffset=1100
          assert(key~=A:CapAdviceKey(c),'calibration is part of recalculation cache identity')
          c=Context('RESTOSH',{sp=3000});c.inspected=true
          UnitBonusHealing=function()error('must not read player healing for inspected target')end
          A:AdviceCalibrateStats(c)
          assert(c.adviceHealingOffset==nil,'foreign snapshot never uses player healing')
        ''')

    def test_healer_soft_target_does_not_stop_long_cast_haste(self):
        self.check_lua('''
          local c=Context('RESTOSH',{sp=5000,haste=1500},{40128,40128})
          assert(FillDelta('RESTOSH',{sp=5000,haste=1500},'haste',20,c)>0,'CH above GCD soft cap')
          A:Settings().advice.healMode='DIRECT'
          assert(math.abs(FillDelta('RESTOSH',{sp=5000,haste=1500},'haste',20,c))<.00001,'LHW GCD floor')
          A:Settings().advice.healMode='RAID';A:Settings().advice.hasteTargets=true
          c=Context('RESTOSH',{sp=4000,haste=1249},{40113})
          local plan,status=A:BuildCapAdvice(c)
          assert(status.ready and plan.totals.haste>=1269,'selected raid-heal soft target met before filler')
          assert(status.goals[1].kind=='soft','soft target is not a universal hard maximum')
        ''')

    def test_mm_reference_prefers_agility_to_equal_budget_ap(self):
        self.check_lua('''
          local c=Context('MM',{});local s={hit=263,arp=1400,haste=400}
          assert(FillDelta('MM',s,'agi',20,c)>FillDelta('MM',s,'ap',40,c),'independent P4 reference Agility/AP ordering')
          assert(FillDelta('MM',s,'arp',20,c)==0,'true ArP hard maximum')
          c=Context('MM',{hit=263,arp=1280,haste=400},{40114,40114,40114,40114,40114,40114,40114})
          A:Settings().advice.arpMode='HARD'
          local plan,status=A:BuildCapAdvice(c)
          assert(status.ready and plan.totals.arp==1400 and plan.totals.hit>=263,'filler preserves both caps')
          local found=false;for _,g in pairs(plan.actualItems[11].gems)do if g==40112 then found=true end end
          assert(found,'Agility filler only after mandatory ArP')
          c=Context('MM',{hit=263,arp=1000},{40114,40114})
          plan,status=A:BuildCapAdvice(c)
          assert(not status.ready and status.goals[#status.goals].deficit>0,'unreachable hard cap cannot be ready')
        ''')

    def test_cat_strength_cannot_lose_to_ap_it_mechanically_dominates(self):
        self.check_lua('''
          local c=Context('CAT',{});A:Settings().model.raidKings=true
          for _,rank in ipairs({0,3})do
            c.talents.survivalOfTheFittest=rank
            local str=FillDelta('CAT',{},'str',20,c);local ap=FillDelta('CAT',{},'ap',40,c)
            assert(str>ap and str>=44,'20 Strength gives at least44 AP under Kings')
          end
        ''')

    def test_enhancement_and_assassination_haste_reference_is_not_a_global_stat_cap(self):
        self.check_lua('''
          for _,id in ipairs({'ENH','ASSA'})do
            local c=Context(id,{});local h=id=='ENH' and 1006 or 411
            assert(FillDelta(id,{haste=h},'haste',20,c)>FillDelta(id,{haste=h},'ap',40,c),'measured equal-budget reference ordering')
            assert(FillDelta(id,{haste=2000},'haste',20,c)>0,'melee haste has no caster GCD hard maximum')
            assert(FillDelta(id,{haste=4000},'haste',20,c)<FillDelta(id,{haste=h},'haste',20,c),'marginal reference changes with haste')
          end
        ''')

    def test_tank_expertise_above_dodge_floor_requires_front_and_parry(self):
        self.check_lua('''
          for _,id in ipairs({'PROTWAR','PROTPAL','BTANK','FTANK','BEAR'})do
            local c=Context(id,{});local s={sta=3000,def=700,exp=214}
            assert(FillDelta(id,s,'exp',20,c)>0,'front parry reliability remains above26')
            c.targetCanParry=false
            assert(FillDelta(id,s,'exp',20,c)==0,'no-parry target cannot benefit above dodge floor')
            c.targetCanParry=true;c.inFrontOfTarget=false
            assert(FillDelta(id,s,'exp',20,c)==0,'behind target no parry benefit')
          end
        ''')

    def test_new_tailoring_and_mobility_choices_keep_legality_and_valid_existing_effects(self):
        self.check_lua('''
          local p=A.byID.RESTOSH;local c=Context('RESTOSH',{sp=4000},nil,15,16,1,{[11]=450})
          local ids=A:AdviceEnchantCandidates(c.actualItems[15].item,p,c,15)
          assert(#ids==1 and ids[1]==3722,'new tailoring cloak uses explicit effect policy')
          c.actualItems[15].item.enchant=3728
          ids=A:AdviceEnchantCandidates(c.actualItems[15].item,p,c,15)
          assert(#ids==1 and ids[1]==3728,'existing valid mana embroidery remains')
          c=Context('RESTOSH',{sp=4000},nil,8,8,3,{})
          ids=A:AdviceEnchantCandidates(c.actualItems[8].item,p,c,8)
          assert(#ids==1 and ids[1]==3232,'new boots include mobility value')
          c.skills={[4]=404};ids=A:AdviceEnchantCandidates(c.actualItems[8].item,p,c,8)
          assert(ids[1]~=3606,'unqualified engineering rank cannot propose Nitro')
          c.skills={[4]=405};ids=A:AdviceEnchantCandidates(c.actualItems[8].item,p,c,8)
          assert(#ids==1 and ids[1]==3606,'qualified Nitro is available')
        ''')

    def test_capped_shield_model_does_not_spend_glove_spellpower_on_useless_haste(self):
        self.check_lua('''
          local c=Context('DISC',{sp=3000,haste=1000},nil,10,10,1,{[4]=450})
          c.talents={enlightenment=3,borrowedTime=5}
          local ids=A:AdviceEnchantCandidates(c.actualItems[10].item,A.byID.DISC,c,10)
          assert(not(#ids==1 and ids[1]==3604),'capped PW:S alone cannot price haste as useful')
          c.actualItems[10].item.enchant=3604
          ids=A:AdviceEnchantCandidates(c.actualItems[10].item,A.byID.DISC,c,10)
          assert(#ids==1 and ids[1]==3604,'existing operational enchant preserved')
        ''')

    def test_healing_tasks_keep_only_the_selected_spell_at_its_floor(self):
        self.check_lua('''
          for _,id in ipairs({'RESTOSH','DISC','HOLYPR'})do
            local c=Context(id,{sp=4000,haste=1700});c.talents={enlightenment=3,borrowedTime=5}
            if id=='DISC' then c.totals.haste=200 end
            A:Settings().advice.healMode='RAID'
            local raid=FillDelta(id,c.totals,'haste',20,c)
            A:Settings().advice.healMode='DIRECT'
            local direct=FillDelta(id,c.totals,'haste',20,c)
            if id=='RESTOSH' then assert(raid>0 and direct==0,'CH/LHW floor distinction')
            else assert(raid==0 and direct>0,id..' shield or Renew GCD must not truncate longer/direct reference')end
          end
          local c=Context('RESTODR',{sp=4000,haste=2000})
          for _,mode in ipairs({'RAID','DIRECT'})do
            A:Settings().advice.healMode=mode
            assert(FillDelta('RESTODR',c.totals,'haste',20,c)==0,'selected1.5s reference reaches GCD floor')
            assert(FillDelta('RESTODR',c.totals,'sp',23,c)>0,'SP still scales beyond GCD floor')
          end
          c=Context('HOLYPAL',{sp=4000,int=1500,haste=2000})
          assert(FillDelta('HOLYPAL',c.totals,'haste',20,c)>0,'HL mana-oriented reference retains long-cast haste value')
        ''')

    def test_raid_kings_changes_the_mechanical_strength_floor_without_mutating_gls_weights(self):
        self.check_lua('''
          local c=Context('CAT',{});local original=A.byID.CAT.weights.str
          A:Settings().model.raidKings=false
          assert(math.abs(FillDelta('CAT',{},'str',20,c)-FillDelta('CAT',{},'ap',40,c))<.00001,'without Kings equal mechanical AP')
          A:Settings().model.raidKings=true
          assert(math.abs(FillDelta('CAT',{},'str',20,c)-44)<.00001,'Kings mechanical conversion')
          assert(A.byID.CAT.weights.str==original,'advice does not rewrite GLS reference weights')
        ''')

    def test_utility_policy_has_rank_toggle_and_passive_speed_boundaries(self):
        self.check_lua('''
          local p=A.byID.RESTOSH;local c=Context('RESTOSH',{})
          for _,row in ipairs({{399,false},{400,3722}})do
            c.skills={[11]=row[1]}
            assert((A:AdvicePolicyEnchant({},p,c,15)or false)==row[2],'Tailoring first eligible rank')
          end
          c.skills={[11]=450};assert(A:AdvicePolicyEnchant({},A.byID.HOLYPAL,c,15)==3728,'mana embroidery policy')
          assert(A:AdvicePolicyEnchant({},A.byID.ARMS,c,15)==3730,'physical embroidery policy')
          c.skills={};c.talents.pursuitOfJustice=1
          assert(A:AdvicePolicyEnchant({},A.byID.RET,c,8)==nil,'passive speed removes new Tuskarr policy')
          c.skills={[4]=450,[11]=450};A:Settings().advice.utilityEnchants=false
          for _,slot in ipairs({8,10,15})do assert(A:AdvicePolicyEnchant({},p,c,slot)==nil,'disabled policy')end
          assert(A:MetaApproved(41333,p) and A:MetaApproved(41401,p),'Resto Shaman accepts Ember and Insightful metas')
        ''')

    def test_all_33_profiles_publish_legal_complete_gem_plans(self):
        self.check_lua('''
          A:Settings().advice.hasteTargets=false
          assert(#A.profiles==33,'approved profile scope remains33')
          for _,p in ipairs(A.profiles)do
            local c=Context(p.id,{hit=1000,exp=1000,haste=1300,def=700,sta=3000,sp=3000,int=1500,agi=1000,str=1000},
              {40114,40114,40114},11,11,0,{[7]=450})
            c.talents={survivalOfTheFittest=3}
            local plan,status=A:BuildCapAdvice(c)
            assert(status.ready and #plan.actualItems[11].gems==3,p.id..' complete legal plan')
            local jc=0
            for _,g in pairs(plan.actualItems[11].gems)do
              assert(A:GemAllowed(g,plan,11,{}),p.id..' actual gem eligibility')
              if A.gemInfo[g].prof==7 then jc=jc+1 end
            end
            assert(jc<=3,p.id..' JC limit')
          end
        ''')

    def test_changed_valuation_or_healing_assumptions_mark_targets_stale_without_replacing(self):
        self.check_lua('''
          UnitGUID=function()return 'ValuationPlayer'end
          local c=Context('RESTOSH',{sp=4000,haste=1300},{40113})
          local plan,status=A:BuildCapAdvice(c);local target=A:SaveAdviceTarget(c,plan,status)
          assert(not A:AdviceTargetState(c,target).stale,'fresh target')
          local original=target.items[11].gems[1]
          A:Settings().advice.healMode='DIRECT'
          assert(A:AdviceTargetState(c,target).stale,'healing objective invalidates target basis')
          A:ProjectAdviceTarget(c,target)
          assert(target.items[11].gems[1]==original,'stale target never silently rewritten')
          A:Settings().advice.healMode='AUTO';A.capAdviceVersion=A.capAdviceVersion+1
          assert(A:AdviceTargetState(c,target).stale,'valuation revision invalidates target basis')
        ''')


if __name__=='__main__':unittest.main(verbosity=2)
