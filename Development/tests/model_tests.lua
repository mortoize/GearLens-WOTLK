local _,A=...
local n=0
local function check(v,msg) n=n+1;assert(v,msg or ("model check "..n)) end
local function near(x,y) check(math.abs(x-y)<0.0001,tostring(x).." ~= "..tostring(y)) end
local function link(id,e,g1,g2,g3,g4)
    return "item:"..id..":"..(e or 0)..":"..(g1 or 0)..":"..(g2 or 0)..":"..(g3 or 0)..":"..(g4 or 0)..":0:0:80"
end
local function item(id) return assert(A:Item(link(id))) end
local function fixture(id,inv,s,extra)
    local m={c=4,sub=0,inv=inv,mask=4294967295,faction=0,level=80,limit=0,unique=false,set=0,special=false,s=s,sockets={},bonus={},q=4}
    for k,v in pairs(extra or {}) do m[k]=v end
    A.items[id]=m;return item(id)
end
local function context(id)
    return {own=true,modelEnabled=true,class=A.byID[id].class,activeProfile=id,level=80,faction=1,
        skills={},equipped={},talents={},actualItems={},colors={},gemCounts={},raidSpellHit=3,raidHaste=1.05*1.03}
end
local function tankContext(baseline,slot)
    local c=context("BTANK");c.talents={veteranOfTheThirdWar=3,toughness=5}
    c.equipped[slot]=baseline.link
    c.totals={sta=2200,armor=18000,bonusarmor=1500,def=700,dodge=400,parry=400,str=150,agi=150}
    local actual={item=baseline,s=A.CopyStats(baseline.meta.s),gems={}}
    c.actualItems[slot]=actual;A:AddStats(c.totals,actual.s)
    return c
end
local tank=A.byID.BTANK
-- Concrete HC token T10 regression: every matched armour slot, not just chest.
for _,pair in ipairs({{51305,51310,5},{51306,51312,1},{51307,51311,10},{51308,51313,7},{51309,51314,3}}) do
    local t,d=item(pair[1]),item(pair[2]);local c=tankContext(t,pair[3])
    local result=A:Compare(d,t,pair[3],tank,c,false)
    check(result and result.delta<0,"DPS HC T10 outranks tank HC T10 at slot "..pair[3])
    check(result.status~="upgrade","no green tank upgrade for DPS HC T10")
    check(A:Score(t,tank,c)>A:Score(d,tank,c),"main stat score agrees with comparison")
end
-- Actual Frost-emblem 251 DPS chest vs HC277 tank chest.
local tc=tankContext(item(51305),5)
check(A:Compare(item(50094),item(51305),5,tank,tc,false).delta<0)
-- Defense is rating, Rune of Stoneskin Gargoyle is defense skill.
local function metrics(s) return A:TankMetrics(s,tank,{}) end
near(metrics({def=689}).defense,540)
check(metrics({def=688}).crit>0)
near(metrics({def=0,defskill=25}).defense,425)
near(metrics({def=689,defskill=25}).miss-metrics({def=689}).miss,1)
near(metrics({def=566,defskill=25}).crit,0)
near(metrics({def=0,res=5.6*A.rating.res}).crit,0)
local a=metrics({sta=2200,armor=20000,def=689,dodge=400,parry=400})
local b=metrics({sta=2200,armor=20000,def=689,dodge=500,parry=500})
local d=metrics({sta=2200,armor=20000,def=689,dodge=600,parry=600})
check(b.dodge-a.dodge>d.dodge-b.dodge,"dodge has diminishing returns")
check(b.parry-a.parry>d.parry-b.parry,"parry has diminishing returns")
check(metrics({sta=2300,armor=20000,def=689}).value>metrics({sta=2200,armor=20000,def=689}).value)
check(metrics({sta=2200,armor=21000,def=689}).value>metrics({sta=2200,armor=20000,def=689}).value)
-- Weapon legality remains separate from survival: a DPS-named 2H is legal.
check(A:Eligible(item(50730),tank,context("BTANK")),"Glorenzelg is legal tank weapon")
local defChest=fixture(991002,5,{def=100,sta=100},{sub=4})
local critRiskChest=fixture(991003,5,{sta=10000},{sub=4})
local defContext=tankContext(defChest,5);defContext.totals.def=700
local guarded=A:Compare(critRiskChest,defChest,5,tank,defContext,false)
check(guarded.delta>0 and guarded.status=="downgrade" and guarded.reason=="def","crit immunity loss cannot turn green")
local setContext=tankContext(item(51305),5)
for slot,id in pairs({[1]=51306,[7]=51308,[10]=51307}) do
    setContext.actualItems[slot]={item=item(id),s=A.CopyStats(item(id).meta.s),gems={}}
    setContext.equipped[slot]=link(id);A:AddStats(setContext.totals,setContext.actualItems[slot].s)
end
check(A:Compare(item(51310),item(51305),5,tank,setContext,false).reason=="set","four-piece loss detected")
check(not A:Compare(item(51133),item(51306),1,tank,setContext,false).reason,"same set normal/HC does not invent set loss")

-- A 2H replaces the complete MH+OH setup in the nonlinear model as well.
local staff=fixture(991004,17,{sp=200},{c=2,sub=10})
local mh=fixture(991005,21,{sp=100},{c=2,sub=4})
local oh=fixture(991006,23,{sp=100})
local pair=context("DISC");pair.equipped={[16]=mh.link,[17]=oh.link}
A:ReadGearContext(pair)
local paired=A:Compare(staff,mh,16,A.byID.DISC,pair,false)
near(paired.delta,0);check(paired.clearsOffhand)
near(A:Compare(staff,mh,16,A.byID.DISC,pair,false).delta,0)
near(A:Utility({mhdps=100},A.byID.FURY,{}),2*A:Utility({ohdps=100},A.byID.FURY,{}))

-- Independent cap examples from original Wrath hit/expertise conversions.
local ref={own=false,modelEnabled=true,level=80}
near(A:Caps(A.byID.SHADOW,ref).spell,11*A.rating.spellHit)
near(A:Caps(A.byID.ARCANE,ref).spell,8*A.rating.spellHit)
near(A:Caps(A.byID.FIRE,ref).spell,14*A.rating.spellHit)
near(A:Caps(A.byID.CAT,ref).expertise,16*A.rating.exp)
local arms=context("ARMS");arms.talents.weaponMastery=2;arms.expertisePassive=4
near(A:Caps(A.byID.ARMS,arms).expertise,14*A.rating.exp)
local frostTank=context("FTANK");frostTank.talents.nervesOfColdSteel=3
frostTank.actualItems[16]={item=item(50654)}
near(A:Caps(A.byID.FTANK,frostTank).melee,5*A.rating.meleeHit)
near(A:Caps(A.byID.FURY,ref).melee,5*A.rating.meleeHit)
near(A:Caps(A.byID.COMBAT,ref).expertise,16*A.rating.exp)
local human=context("BDPS");human.race="Human";human.talents.veteranOfTheThirdWar=3
near(A:Caps(A.byID.BDPS,human,item(50730)).expertise,17*A.rating.exp)
human.expertisePassive=6
near(A:Caps(A.byID.BDPS,human,item(50730)).expertise,17*A.rating.exp)
local axe=fixture(991020,17,{dps=200},{c=2,sub=1})
near(A:Caps(A.byID.BDPS,human,axe).expertise,20*A.rating.exp)
local draenei=context("ELE");draenei.race="Draenei";draenei.talents.elementalPrecision=3
near(A:Caps(A.byID.ELE,draenei).spell,10*A.rating.spellHit)
draenei.raidSpellHit=0;near(A:Caps(A.byID.ELE,draenei).spell,13*A.rating.spellHit)
for _,p in ipairs(A.profiles) do
    check(p.model~=nil,"missing mechanics profile "..p.id)
    local caps=A:Caps(p,ref)
    if p.role~="TANK" then
        near(A:Utility({hit=2000},p,ref),A:Utility({hit=2001},p,ref))
        near(A:Utility({exp=1000},p,ref),A:Utility({exp=1001},p,ref))
        near(A:Utility({arp=1600},p,ref),A:Utility({arp=1601},p,ref))
    end
    if p.model.softHaste then
        check(A:Utility({haste=caps.haste+20},p,ref)>A:Utility({haste=caps.haste},p,ref),"healer GCD is a soft cap")
        check(A:Utility({haste=caps.haste+20},p,ref)-A:Utility({haste=caps.haste},p,ref)<20*p.weights.haste)
    end
end
-- Gem link fields are enchant-effect IDs, not gem item IDs.
local parsed=A:ReadActualItem(link(51305,0,3532),context("BTANK"))
check(parsed.gems[1]==40119,"Solid Majestic Zircon link decode")
check(A:MetaActive(41380,{[2]=1,[4]=2}) and not A:MetaActive(41380,{[2]=0,[4]=2}),"Austere conditions")
local c=context("BTANK")
local head=item(51306)
local tear={49110,40119,40119};local colors=A:GemColors(tear)
check(A:MetaActive(41380,colors),"prismatic counts as all colours")
check(A:GemAllowed(49110,c,5,{}) and not A:GemAllowed(49110,c,5,{49110}),"Nightmare Tear unique")
c.skills[7]=450
local dragon
for id,g in pairs(A.gemInfo) do if g.prof==7 and g.limit>0 then dragon=id;break end end
check(dragon and A:GemAllowed(dragon,c,5,{dragon,dragon}))
check(not A:GemAllowed(dragon,c,5,{dragon,dragon,dragon}),"three Dragon's Eyes maximum")
c.skills[7]=0;check(not A:GemAllowed(dragon,c,5,{}),"profession gated")
-- Extra sockets do not invalidate the native socket bonus when empty.
local belt=fixture(991001,6,{sta=100},{sockets={8,8},bonus={sta=9}})
local beltStats=A:GemStats(belt,{40119,40119},context("BTANK"),6)
local baselineGemSta=60+(belt.meta.bonus.sta or 0)
near(beltStats.sta,baselineGemSta)
local bs=context("BTANK");bs.skills[2]=400
check(#A:SocketColors(item(51307),bs)==#item(51307).meta.sockets+1)
check(#A:SocketColors(item(51307),c)==#item(51307).meta.sockets)
-- Other-slot meta activation must participate in a proposed gem change.
c=context("BTANK");c.actualItems[1]={item=head,gems={41380},s={}}
c.colors={[2]=0,[4]=1}
local before=A:GemStats(item(51305),{40119,40119},c,5)
local after=A:GemStats(item(51305),{49110,40119},c,5)
near(after.armorPct,0.02);check(not before.armorPct,"no invented active meta")
-- Restrict DK-only runes, shield/staff enchants and ranged scopes correctly.
check(A:EnchantStats(3847,item(50730),tank,context("BTANK")))
check(not A:EnchantStats(3847,item(50730),A.byID.FURY,context("FURY")))
check(not A:EnchantStats(3855,item(50734),A.byID.DISC,context("DISC")))
near(A:EnhancementStats(3847).defskill,25)
near(A:EnhancementStats(3365).parryPct,4)

-- Actual advice: use the active build, report empty sockets and cap-safe gems.
c=tankContext(item(51305),5);c.colors={};c.gemCounts={}
local advice=A:AdviseSlot(5,c)
check(advice and #advice.gems==#item(51305).meta.sockets,"empty tank sockets suggested")
for _,g in ipairs(advice.gems) do check((A.gemInfo[g.id].s.sta or 0)>0,"tank gem must help survival") end
check(advice.enchant,"missing chest enchant suggested")
-- With hit far beyond cap, a hit gem cannot improve a caster's score.
local caster=context("SHADOW");caster.totals={hit=1000,sp=2000};caster.talents.shadowFocus=3;caster.talents.misery=3
local plan=A:BestGemPlan(item(50717),A.byID.SHADOW,caster,11,{hit=1000,sp=2000})
for _,id in pairs(plan.ids) do check((A.gemInfo[id].s.hit or 0)==0,"no hit gem above hit cap") end
local ring=fixture(991010,11,{sp=100},{sockets={4}})
A.enchantInfo[991010]={{name="Test hit",s={hit=20},type=11,kind=0,prof=0,mask=4294967295,level=0}}
caster.totals.hit=A:Caps(A.byID.SHADOW,caster).spell-20
local joint=A:PreparedModel(ring,A.byID.SHADOW,caster,{991010},11)
check(joint.enchant.id==991010,"enchant participates in gem planning")
near(joint.gems.s.hit or 0,0)
A.enchantInfo[991010]=nil
-- Defense immunity takes priority even when only one rating is missing.
local deficit=context("BTANK");deficit.totals={sta=3000,armor=20000,def=688}
local socket=fixture(991030,11,{},{sockets={8}})
local safety=A:BestGemPlan(socket,tank,deficit,11,deficit.totals)
near(safety.crit,0);check((safety.s.def or 0)>0,"defense first, stamina after crit immunity")
local safe=A.CopyStats(deficit.totals);safe.def=800
local stamina=A:BestGemPlan(socket,tank,deficit,11,safe)
check(stamina.ids[1]==40119,"stamina once defense is sufficient: "..tostring(stamina.ids[1]).." / "..tostring(stamina.s.sta))
-- Profession perks are legal only with the required profession rank.
local ringItem=item(50622)
local rings=tankContext(ringItem,11);rings.totals.def=900
local noProfession=A:AdviseSlot(11,rings)
check(not noProfession or not noProfession.enchant,"ring cannot be enchanted without Enchanting")
rings.skills[3]=450
local enchanter=A:AdviseSlot(11,rings)
check(enchanter and enchanter.enchant and enchanter.enchant.id==3791,"Enchanter ring stamina")
local hands=tankContext(item(51307),10);hands.skills[4]=450;hands.totals.def=900
local eng=A:AdviseSlot(10,hands)
check(eng and eng.enchant and eng.enchant.id==3860,"engineering armour webbing for tank")
hands.skills[4]=0
local plain=A:AdviseSlot(10,hands)
check(not plain or not plain.enchant or plain.enchant.id~=3860,"no engineering tinker without Engineering")
local casterHands=context("DISC");local gloves=item(50722)
casterHands.equipped[10]=gloves.link;casterHands.skills[4]=450
A:ReadGearContext(casterHands)
local speed=A:AdviseSlot(10,casterHands)
check(speed and speed.enchant and speed.enchant.id==3604,"missing engineer gloves offer Hyperspeed")
local frost=context("FDPS")
frost.equipped={[16]=link(50654),[17]=link(50737)};A:ReadGearContext(frost)
local mhRune,ohRune=A:AdviseSlot(16,frost),A:AdviseSlot(17,frost)
check(mhRune and mhRune.enchant and mhRune.enchant.id==3370 and ohRune and ohRune.enchant and ohRune.enchant.id==3368,"Frost receives the researched complementary runeforge rule")
frost.equipped={[16]=link(50654,3368),[17]=link(50737,3368)};A:ReadGearContext(frost)
local duplicate=A:AdviseSlot(16,frost);check(not duplicate.enchant or duplicate.enchant.id==3370,"Frost never receives a generic flat-stat enchant instead of a runeforge")
local hunter=context("MM");hunter.equipped[16]=link(50735);A:ReadGearContext(hunter)
local hunterEnchant=A:AdviseSlot(16,hunter)
check(hunterEnchant and hunterEnchant.enchant and hunterEnchant.enchant.id~=3789,"hunter melee stat stick does not get Berserking")
-- Shirts are not missing gear data.
local shirt=context("BTANK");shirt.equipped[4]=link(999999)
A:ReadGearContext(shirt);check(not shirt.unknownEnhancements,"ignore shirt")
-- Normal tooltip: five individually labelled DK spec rows, ranks in right column.
local savedClass=UnitClass
UnitClass=function() return "Death Knight","DEATHKNIGHT" end
ElvUI[1].db.gearLens.advice.profile="BTANK"
MOCK_EQUIPPED={};A:RefreshContext();SetModifiers(false,false)
GameTooltip:SetHyperlink(link(51310));GameTooltip:Show()
local seen={}
for i=2,6 do
    local l=_G["GameTooltipTextLeft"..i]:GetText()
    check(l:find("Death Knight / ",1,true),"one class/spec per main row")
    for _,p in ipairs(A.byClass.DEATHKNIGHT) do if l:find(p.short,1,true) then seen[p.id]=true end end
end
for _,p in ipairs(A.byClass.DEATHKNIGHT) do check(seen[p.id],"visible DK spec "..p.id) end
check(GameTooltip:NumLines()==6,"no packed or repeated ranking rows")
MOCK_EQUIPPED[5]=link(51305);A:RefreshContext()
GameTooltip:SetHyperlink(MOCK_EQUIPPED[5])
local bagLines=GameTooltip:NumLines()
check(not A:ItemAdviceLines(item(51305))[1],"even identical bag/chat link gets no worn advice")
GameTooltip:SetInventoryItem("player",5)
check(GameTooltip.gearLensWornSlot==5 and GameTooltip:NumLines()>bagLines,"worn item gets gem/enchant advice")
local capRow=A.context.capAdviceStatus and not A.context.capAdviceStatus.ready and 1 or 0
check(GameTooltip:NumLines()==bagLines+#A:SocketColors(item(51305),A.context)+1+capRow,"one status per socket/enchant plus one explicit unmet-target row")
GameTooltip:SetHyperlink(link(51310))
check(not GameTooltip.gearLensWornSlot,"clear inventory source on bag/link tooltip")
check(A.adviceFooter and A.adviceFooter.template=="Default","Native ElvUI character advice launcher")
CharacterFrame:Show()
for i=1,18 do A.adviceWorker:Fire("OnUpdate",0.02) end
check(not A.adviceWorker.scripts.OnUpdate,"no idle advice scan")
check(A.adviceFooter.text:GetText()==A.L("Ellenőrzés"),"short character audit button")
A.adviceFooter:Fire("OnEnter");check(TooltipText(GameTooltip):find("Blood (Tank)",1,true),"active build remains in compact button tooltip")
A.adviceFooter:Fire("OnLeave")
CharacterFrame:Hide()
-- Live 0.4.0 failure: GemStats returns (stats, hasMeta). A filled meta
-- must never become AddStats' numeric scale through Lua multiple returns.
local metaHead=item(51306)
local metaContext=tankContext(metaHead,1)
metaContext.colors={[2]=1,[4]=2}
metaContext.actualItems[1].gems={41380,40119}
metaContext.gemCounts={[41380]=1,[40119]=1}
local currentGems,hasMeta=A:GemStats(metaHead,metaContext.actualItems[1].gems,metaContext,1)
check(hasMeta and currentGems.armorPct==0.02,"filled active tank meta fixture")
A:AddStats(metaContext.actualItems[1].s,currentGems)
A:AddStats(metaContext.totals,currentGems)
local ok,err=pcall(function() A:AdviseSlot(1,metaContext) end)
check(ok,"filled meta gem advice crashes: "..tostring(err))
-- Exercise the exact asynchronous character-sheet caller from the report.
A.context=metaContext;A.advice={};A.advicePending=true
CharacterFrame:Show();A:StartAdvice()
for i=1,18 do A.adviceWorker:Fire("OnUpdate",0.02) end
check(not A.adviceWorker.scripts.OnUpdate,"filled-meta character advice completes")
check(A.advice[1]~=nil,"filled-meta head was evaluated")
CharacterFrame:Hide()
-- Per-socket red/green states must match the actual equipped preparation.
local statusItem=fixture(991040,5,{sta=100,armor=1500},{sub=4,sockets={8,8}})
local sc=tankContext(statusItem,5);sc.totals.def=900
local function prepareStatusItem(gems,enchant)
    local actual=sc.actualItems[5]
    A:AddStats(sc.totals,actual.s,-1)
    actual.item=A:Item(link(statusItem.id,enchant));actual.gems=gems
    actual.s=A:ModelItemStats(actual.item,5)
    sc.colors=A:GemColors(gems);sc.gemCounts={}
    for _,id in pairs(gems) do sc.gemCounts[id]=(sc.gemCounts[id] or 0)+1 end
    local stats=A:GemStats(actual.item,gems,sc,5)
    A:AddStats(actual.s,stats);A:AddStats(actual.s,A:EnhancementStats(enchant))
    A:AddStats(sc.totals,actual.s);return actual.item
end
local initial=A:AdviseSlot(5,sc)
local finalGems={};for _,g in ipairs(initial.gems) do finalGems[g.index]=g.id end
local finalEnchant=assert(initial.enchant).id
local ready=prepareStatusItem(finalGems,finalEnchant)
local readyAdvice=A:AdviseSlot(5,sc)
check(readyAdvice and #readyAdvice.gems==0 and not readyAdvice.enchant,"applying advice leaves no replacement")
local rows=A:AdviceRows(ready,sc,5,readyAdvice)
check(#rows==3,"two sockets and one enchant each get a row")
for _,row in ipairs(rows) do
    check(row.status=="ok" and row.left:find("|cff70c98a",1,true) and row.value=="OK","good gem/enchant is green OK")
end
local mixed=prepareStatusItem({40111,40119},finalEnchant)
rows=A:AdviceRows(mixed,sc,5,A:AdviseSlot(5,sc))
check(rows[1].label=="Gem 1" and rows[1].left:find("|cffffcf60Gem 1: Csere: Solid Majestic Zircon",1,true),"wrong gem names its slot and yellow replacement")
check(rows[2].status=="ok" and rows[3].status=="ok","correct second socket and enchant stay green")
local empty=prepareStatusItem({},0)
rows=A:AdviceRows(empty,sc,5,A:AdviseSlot(5,sc))
for _,row in ipairs(rows) do check(row.status=="missing" and row.left:find("|cffff6666",1,true) and row.value:find("Hiányzik: ",1,true),"each missing enhancement gets a red named replacement") end
check(rows[1].left:find("Gem 1",1,true) and rows[2].left:find("Gem 2",1,true) and rows[3].left:find("Enchant",1,true),"changes are individually ordered")
rings.skills[3]=0
for _,row in ipairs(A:AdviceRows(ringItem,rings,11,noProfession)) do check(not row.left:find("Enchant",1,true),"no false enchant OK on a non-Enchanter ring") end
local beltStatus=fixture(991041,6,{sta=100},{sockets={8,8}})
local bc=tankContext(beltStatus,6);bc.totals.def=900
local beltRows=A:AdviceRows(beltStatus,bc,6,A:AdviseSlot(6,bc))
check(#beltRows==3 and beltRows[3].left:find("Gem 3 (Övcsat)",1,true),"buckle socket separately numbered")
metaContext.colors={[4]=2}
local inactive=A:AdviceRows(metaHead,metaContext,1,{gems={},checkEnchant=false})
check(inactive[1].status=="inactive" and inactive[1].left:find("|cffffcf60",1,true) and inactive[1].value=="Meta inaktív","inactive meta is a warning, not missing")
A.context=sc;A.advice={};sc.unknownEnhancements=true
local blocked=A:ItemAdviceLines(empty,5);check(#blocked==1 and blocked[1].status=="unknown","unknown gear explains the block and never gets green OK")
sc.unknownEnhancements=false
check(#A:ItemAdviceLines(empty)==0,"status rows remain worn-only")
UnitClass=savedClass;ElvUI[1].db.gearLens.advice.profile="AUTO";A:RefreshContext()
return n
