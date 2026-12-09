local _,A=...
local n=0
local examples={}
local function check(v,m) n=n+1;assert(v,m) end
local function near(a,b,m) check(math.abs(a-b)<0.0001,m) end
local function context(profile)
 local p=A.byID[profile]
 return {own=true,modelEnabled=true,activeProfile=profile,class=p.class,level=80,skills={},actualItems={},equipped={},colors={},gemCounts={},talents={},
  totals={sta=3000,armor=23000,def=800,str=300,agi=200,sp=2000},raidSpellHit=3,raidHaste=1.05*1.03}
end
local function piece(c,slot,inv,enchant,gems,sockets)
 local item={id=881000+slot,enchant=enchant or 0,link='item:'..(881000+slot)..':'..(enchant or 0)..':0:0:0:0:0:0:80',
  meta={c=4,sub=0,inv=inv,mask=4294967295,level=80,itemLevel=264,q=4,s={},sockets=sockets or {8},bonus={},effects={},native=true}}
 if slot==16 then item.meta.c=2;item.meta.sub=6;item.meta.inv=17 end
 local a={item=item,gems=gems or {},s={}};c.actualItems[slot]=a;c.equipped[slot]=item.link
 a.s=A:GemStats(item,a.gems,c,slot);A:AddStats(a.s,A:ActualEnchantStats(item,c))
 A:GemColors(a.gems,c.colors);for _,id in pairs(a.gems) do c.gemCounts[id]=(c.gemCounts[id] or 0)+1 end
 A:AddStats(c.totals,a.s)
 return a
end
local function fact(label,c,slot,r)
 local gems={};for _,g in ipairs(r.gems) do gems[#gems+1]={id=g.id,name=g.name,stats=A.gemInfo[g.id].s} end
 examples[#examples+1]={case=label,gems=gems,enchant=r.enchant and r.enchant.name or 'keep',gain=r.gain,delta=r.statDelta,critBefore=r.critBefore,critAfter=r.critAfter}
end
local function gemWith(key,amount)
 for id,g in pairs(A.gemInfo) do if g.prof==0 and g.s[key]==amount and g.color~=1 then return id end end
 error('missing generic gem '..key..' '..amount)
end
local hitGem=gemWith('hit',20)
local c=context('BTANK');local a=piece(c,11,11,0,{hitGem},{8})
c.unknownEffects=true;c.estimatedEffects=true
local r=A:AdviseSlot(11,c)
check(r and #r.gems==1 and A.gemInfo[r.gems[1].id].s.sta==30,'BDK replaces hit gem with 30 stamina after crit immunity')
check(r.gain>0 and r.statDelta.sta==30 and r.statDelta.hit==-20,'BDK replacement records the actual stat difference')
fact('BDK: hit gem to stamina',c,11,r)
local before=A:TankMetrics({sta=3000,armor=23000,def=800,defskill=25,stamPct=.02},A.byID.BTANK,{level=80,skills={},actualItems={}})
near(before.health,8000+3000*10*1.08*1.03*1.02,'Stoneskin and 3 percent Veteran stamina enter the health formula')
near(before.defense,400+math.floor(800/A.rating.def+0.00001)+25,'Stoneskin gives defense SKILL, not rating')
examples[#examples+1]={case='Stoneskin analytical baseline',health=before.health,defenseSkill=before.defense,crit=before.crit}
c=context('BTANK');a=piece(c,11,11,0,{40119},{8});c.totals.def=139*A.rating.def
r=A:AdviseSlot(11,c)
check(r and r.critBefore>0 and r.critAfter<0.000001,'BDK repairs the boss-crit gap before stacking stamina')
check(#r.gems>0 and (A.gemInfo[r.gems[1].id].s.def or 0)>0,'defense deficit produces an actual defense gem')
fact('BDK: defense gap',c,11,r)
c=context('FURY');a=piece(c,11,11,0,{hitGem},{4});c.totals.hit=A:Caps(A.byID.FURY,c).white+20
r=A:AdviseSlot(11,c)
check(r and #r.gems>0 and not A.gemInfo[r.gems[1].id].s.hit,'fully capped hit gem is replaced by a useful stat')
fact('Fury: capped hit',c,11,r)
c=context('SHADOW');a=piece(c,11,11,0,{40113},{4});c.totals.hit=A:Caps(A.byID.SHADOW,c).spell-10
r=A:AdviseSlot(11,c)
local g=r.gems[1] and A.gemInfo[r.gems[1].id]
check(g and g.s.hit==10 and g.s.sp==12,'10-point spell-hit gap chooses hit/SP hybrid rather than wasting a full hit gem')
fact('Shadow: ten hit short',c,11,r)
c=context('BTANK');a=piece(c,11,11,0,{40119},{2});a.item.meta.bonus={agi=1}
r=A:AdviseSlot(11,c)
check(#r.gems==0,'one agility socket bonus does not justify sacrificing 15 stamina')
fact('BDK: weak socket bonus',c,11,r)
local headEnchant
for id,rules in pairs(A.enchantInfo) do for _,rule in ipairs(rules) do if rule.type==1 and rule.s.sta==37 and rule.s.def==20 then headEnchant=id end end end
check(headEnchant~=nil,'native generic enchant facts contain 37 stamina / 20 defense head option')
c=context('BTANK');c.skills[4]=450;a=piece(c,1,1,headEnchant,{},{});c.totals.def=140*A.rating.def
r=A:AdviseSlot(1,c)
check(not r.enchant or r.enchant.id~=3878,'Mind Amplification cannot trade away crit immunity')
fact('BDK: head enchant cap protection',c,1,r)
c.totals.def=160*A.rating.def;r=A:AdviseSlot(1,c)
check(r.enchant and r.enchant.id==3878,'above immunity Engineering 45 stamina head replaces 37 stamina enchant')
fact('BDK: safe Engineering head upgrade',c,1,r)
-- Independent exhaustive oracle for a one-socket hit-cap tradeoff.
-- With a hit gem currently at cap, selecting an enchant first picks SP20.
-- Jointly, hit20 enchant + SP23 gem is better than SP20 + hit20 gem.
c=context('SHADOW');a=piece(c,11,11,0,{hitGem},{4});c.totals.hit=A:Caps(A.byID.SHADOW,c).spell
A.enchantInfo[999901]={{name='Test hit20',s={hit=20},type=11,kind=0,prof=0,mask=4294967295,level=0}}
A.enchantInfo[999902]={{name='Test SP20',s={sp=20},type=11,kind=0,prof=0,mask=4294967295,level=0}}
r=A:AdviseSlot(11,c)
check(r.enchant and r.enchant.id==999901 and r.gems[1] and A.gemInfo[r.gems[1].id].s.sp==23,'joint enchant/gem search beats enchant-first greedy choice')
local raw=A:ModelBase(a.item,A.byID.SHADOW,c,11)
local exhaustive=-math.huge
for _,effect in ipairs({0,999901,999902}) do
 for id,gem in pairs(A.gemInfo) do if gem.color~=1 and gem.prof==0 and gem.q<=4 and A:GemAllowed(id,c,11,{}) then
  local total=A.CopyStats(raw);A:AddStats(total,(A:EnchantStats(effect,a.item,A.byID.SHADOW,c)));A:AddStats(total,(A:GemStats(a.item,{id},c,11)))
  exhaustive=math.max(exhaustive,A:Utility(total,A.byID.SHADOW,c))
 end end
end
near(r.gain,exhaustive-A:Utility(c.totals,A.byID.SHADOW,c),'optimized result equals exhaustive one-socket gem/enchant oracle')
fact('Shadow: joint enchant/gem beats greedy',c,11,r)
A.enchantInfo[999901]=nil;A.enchantInfo[999902]=nil
-- The same legal, cap-aware comparison must work for every registered spec,
-- even with an unrelated unresolved item effect in the outfit.
for _,p in ipairs(A.profiles) do
 local ctx=context(p.id);local gear=piece(ctx,5,5,0,{}, {2,8});ctx.unknownEffects=true
 local plan=A:AdviseSlot(5,ctx)
 check(plan and #plan.gems==2 and plan.enchant,p.id..' has named gem and enchant suggestions')
 for _,change in ipairs(plan.gems) do check(A:GemAllowed(change.id,ctx,5,{}),p.id..' respects gem profession eligibility') end
 local rendered=A:AdviceRows(gear.item,ctx,5,plan)
 for _,row in ipairs(rendered) do check(not row.value:find('igazolva',1,true) and not row.value:find('hatásmodell',1,true),p.id..' has actionable rows only') end
end
ADVICE_MATH_EXAMPLES=examples
return n
