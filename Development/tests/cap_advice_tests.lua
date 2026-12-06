local _,A=...
local n=0;local cases={}
local function check(v,m) n=n+1;assert(v,m) end
local function near(a,b,m) check(math.abs(a-b)<.001,m) end
local function setting(arp,haste)
    A:Settings().advice.arpMode=arp or "AUTO"
    A:Settings().advice.hasteTargets=haste or false
end
local function ctx(id,raw,count)
    local c={own=true,level=80,class=A.byID[id].class,activeProfile=id,talents={},skills={},
        actualItems={},equipped={},totals={},gemCounts={},colors={},raidSpellHit=3,raidHaste=1.05*1.03,glyphs={},glyphsKnown=true}
    for i,slot in ipairs({2,3,5,7,8,9,10,11}) do
        local sockets={};local ids={}
        for j=1,math.min(3,math.max(0,count-(i-1)*3)) do sockets[j]=2;ids[j]=40114 end
        if #sockets>0 then
            local item={id=991000+slot,enchant=0,link="item:"..(991000+slot)..":0:0:0:0:0:0:0:80",
                meta={c=4,sub=0,inv=11,mask=4294967295,level=80,itemLevel=264,q=4,s=i==1 and A.CopyStats(raw) or {},sockets=sockets,bonus={},effects={},native=true}}
            local a={item=item,gems=ids,s={}}
            c.actualItems[slot]=a;c.equipped[slot]=item.link
            A:GemColors(ids,c.colors);for _,gid in pairs(ids) do c.gemCounts[gid]=(c.gemCounts[gid] or 0)+1 end
        end
    end
    c.readingGear=true
    for slot,a in pairs(c.actualItems) do a.s=A:ModelItemStats(a.item,slot);A:AddStats(a.s,A:GemStats(a.item,a.gems,c,slot));A:AddStats(c.totals,a.s) end
    c.readingGear=nil
    return c
end
local function advice(c,slot)
    local old={};for s,a in pairs(c.actualItems) do old[s]=table.concat(a.gems,",")..":"..a.item.enchant end
    local r=A:EnsureSlotAdvice(slot or 2,c)
    for s,a in pairs(c.actualItems) do check(old[s]==table.concat(a.gems,",")..":"..a.item.enchant,"observed gear never mutated") end
    local final=c.capAdviceFinal
    check(final~=nil and c.capAdviceStatus~=nil,"atomic outfit and verified status published")
    local jc=0;local counts={};local limits={}
    for s,a in pairs(final.actualItems) do for _,id in pairs(a.gems) do
        check(A:GemAllowed(id,final,s,{}),"final gem meets profession/unique constraint")
        counts[id]=(counts[id] or 0)+1
        local g=A.gemInfo[id]
        if g.limit>0 then limits[g.limit]=(limits[g.limit] or 0)+1 end
        if A.gemInfo[id].prof==7 then jc=jc+1 end
    end end
    check(jc<=3,"JC cap across outfit")
    for id,count in pairs(counts) do check(not A.gemInfo[id].unique or count<=1,"unique gem checked across and within slots") end
    for group,count in pairs(limits) do check(count<=(A.limitMax[group] or 1),"gem limit group across complete outfit") end
    return final,c.capAdviceStatus,r
end
local function snapshot(c)
    local out={}
    for slot=1,18 do local a=c.actualItems[slot];if a then out[#out+1]=slot..":"..a.item.enchant..":"..table.concat(a.gems,",") end end
    return table.concat(out,";")
end
setting()
local c=ctx("FURY",{hit=154,exp=204,arp=1000},24)
c.talents.precision=3;c.talents.improvedBerserkerStance=5
local final,status=advice(c,11)
check(status.ready and status.strategy=="arp-hard","Fury chooses attainable whole-outfit hard ArP")
check(final.totals.hit>=164 and final.totals.exp>=214 and final.totals.arp>=1400,"Fury all independently specified minima met")
local strength=0
for _,a in pairs(final.actualItems) do for _,id in pairs(a.gems) do if (A.gemInfo[id].s.str or 0)>0 then strength=strength+1 end end end
check(strength>0,"Fury strength filler only after cap")
cases.FURY={hit=final.totals.hit,exp=final.totals.exp,arp=final.totals.arp,strength_gems=strength}
local same=ctx("FURY",{hit=154,exp=204,arp=1000},24);same.talents.precision=3;same.talents.improvedBerserkerStance=5
local other=advice(same,2)
check(snapshot(final)==snapshot(other),"hover order does not change outfit")
local cache=c.advice;local previous=c.capAdviceFinal;A:EnsureSlotAdvice(2,c);check(c.advice==cache and c.capAdviceFinal==previous,"same inputs reuse complete plan")
c.talents.precision=2;A:EnsureSlotAdvice(2,c);check(c.capAdviceFinal~=previous,"talent change invalidates plan")
check(c.capAdviceFinal.totals.hit>=197,"new hit target applied after talent change")

c=ctx("COMBAT",{hit=227,exp=122,arp=1000},24);c.talents.precision=5;c.talents.weaponExpertise=2
final,status=advice(c)
check(status.ready and final.totals.hit>=237 and final.totals.exp>=132 and final.totals.arp>=1400,"Combat poison, expertise and ArP together")
cases.COMBAT={hit=final.totals.hit,exp=final.totals.exp,arp=final.totals.arp}
c=ctx("BDPS",{hit=263,exp=164,arp=1200},4);c.talents.bloodGorged=5;c.talents.veteranOfTheThirdWar=3
final,status=advice(c);check(status.ready and final.totals.arp>=1260 and final.totals.arp<1400,"Blood Gorged reduces target to 1260")
c=ctx("SUB",{hit=263,exp=214,arp=1200},4);c.talents.serratedBlades=3
final,status=advice(c);check(status.ready and final.totals.arp>=1274 and final.totals.arp<1400,"Serrated Blades reduces target to 1274")

setting("HARD")
c=ctx("FURY",{hit=164,exp=214,arp=0},2);c.talents.precision=3
final,status=advice(c)
check(not status.ready and final.totals.arp<1400,"unattainable hard target never reported ready")
local missing=false;for _,line in ipairs(A:CapAdviceLines(c)) do if line.status=="missing" then missing=true end end
check(missing,"unmet target has explicit deficit")
setting()
c=ctx("FURY",{hit=164,exp=214,arp=800},3);c.talents.precision=3;c.liveRatings=true;c.totals.arp=1600
final,status=advice(c)
check(status.strategy~="arp-hard" and final.totals.arp<1400,"active live proc cannot fund guaranteed hard cap")
c=ctx("FURY",{hit=164,exp=214,arp=600},10);c.talents.precision=3
c.actualItems[2].item.meta.effectBounds={{states={{},{arp=665}},text="native ArP proc"}}
final,status=advice(c)
check(status.strategy=="arp-proc" and final.totals.arp>=735 and final.totals.arp<1400,"native proc yields conditional soft target")
check(status.goals[#status.goals].conditional~=nil,"proc target marked conditional")

setting("OFF",true)
c=ctx("DISC",{sp=2000,haste=144},2);c.talents.enlightenment=3;c.talents.borrowedTime=5
final,status=advice(c);check(status.ready and final.totals.haste>=154,"Discipline BT/raid soft minimum before SP filler")
c=ctx("RESTODR",{sp=2000,haste=725},2);c.talents.giftOfTheEarthmother=5;c.talents.celestialFocus=3
final,status=advice(c);check(status.ready and final.totals.haste>=735,"Resto CF3 minimum")
c.talents.celestialFocus=0
final,status=advice(c);check(not status.ready and status.goals[1].need==856,"CF removed: new target and truthful infeasibility")
c=ctx("HOLYPAL",{int=1500,haste=666},2);c.talents.judgementsOfThePure=5
final,status=advice(c);check(status.ready and final.totals.haste>=676,"Holy Pal JotP threshold")

setting("OFF")
c=ctx("COMBAT",{hit=237,exp=132,arp=1300},5);c.talents.precision=5;c.talents.weaponExpertise=2;c.skills[7]=450
final,status=advice(c);check(status.ready,"profession-restricted plan remains legal")
c=ctx("SHADOW",{hit=280,sp=2000},2);c.talents.shadowFocus=3
final,status=advice(c);check(status.ready and final.totals.hit>=289,"caster ceil target filled")
c=ctx("RET",{hit=263,exp=120},2);c.glyphs[56416]=true
final,status=advice(c);check(status.ready and status.goals[2].need==132,"confirmed seal glyph reduces expertise target")
c.sealOfVengeance=false;A:EnsureSlotAdvice(2,c)
check(c.capAdviceStatus.goals[2].need==214,"changing the glyph's seal condition invalidates the plan")
c.sealOfVengeance=nil
c.glyphs={};final,status=advice(c);check(not status.ready and status.goals[2].need==214,"glyph removal invalidates cap and cache")

local rating=A:AdviceRatings(70);near(rating.meleeHit,15.76923,"level70 melee conversion")
c=ctx("FURY",{hit=79,exp=103},1);c.level=70;c.talents.precision=3
local caps=A:AdviceCaps(A.byID.FURY,c);check(caps.melee==79 and caps.arp==674,"level70 caps use original scalar rather than level80")
c=ctx("FURY",{},1);c.targetLevel=82;c.talents.precision=3
caps=A:AdviceCaps(A.byID.FURY,c);check(caps.melee==99,"level82 target changes melee cap")
c=ctx("SHADOW",{},1);c.targetLevel=82;c.talents.shadowFocus=3;c.talents.misery=3
caps=A:AdviceCaps(A.byID.SHADOW,c);check(caps.spell==0,"spell-hit debuffs do not stack twice")
c=ctx("FURY",{},1);c.talents.precision=3;c.heroicPresence=true
check(A:AdviceCaps(A.byID.FURY,c).melee==132,"party Presence lowers target for non-Draenei")

-- Small independent exhaustive oracle: two sockets, two simultaneous deficits.
-- Actual optimum is scored with the documented Fury coefficients, without
-- invoking the planner's objective, ranking or fill-value functions.
setting("OFF")
c=ctx("FURY",{hit=154,exp=204},2);c.talents.precision=3;c.talents.improvedBerserkerStance=5
final,status=advice(c)
local palette=A:LegalGemPalette(A.byID.FURY,c,4);local best=-math.huge;local feasible=0
local function independent(s)
    return 2.4*(s.str or 0)+(s.ap or 0)+1.1*(s.agi or 0)+1.4*(s.crit or 0)+1.1*(s.haste or 0)+1.8*(s.arp or 0)
        +1.4*(math.min(s.hit or 0,164)+.2*math.max(0,math.min(s.hit or 0,788)-164))+1.6*math.min(s.exp or 0,214)
end
for _,one in ipairs(palette) do for _,two in ipairs(palette) do
    local s={hit=154,exp=204};A:AddStats(s,A.gemInfo[one].s);A:AddStats(s,A.gemInfo[two].s)
    if s.hit>=164 and s.exp>=214 then feasible=feasible+1;best=math.max(best,independent(s)) end
end end
check(feasible>0 and status.ready,"exhaustive oracle has cap-feasible alternatives")
near(independent(final.totals),best,"two-socket plan matches independent exhaustive cap/fill optimum")
cases.exhaustive={candidate_pairs=#palette*#palette,feasible=feasible}

setting("OFF",true)
for _,id in ipairs({"SHADOW","HOLYPR","RESTOSH"}) do
    c=ctx(id,{hit=800,haste=0},1);final,status=advice(c)
    for _,g in ipairs(status.goals) do check(g.stat~="haste",id.." has no universal GCD haste minimum") end
end
c=ctx("FURY",{},1);c.targetLevel=82
check(A:AdviceCaps(A.byID.FURY,c).expertise==197,"level82 dodge target is 24 expertise")

-- Replacing an inappropriate existing meta must outrank a flat-stat gain.
setting("OFF")
c=ctx("FURY",{hit=263,exp=214},3)
local a=c.actualItems[2];c.actualItems[1]=a;c.actualItems[2]=nil
a.item.meta.inv=1;a.item.meta.sockets[1]=1;a.gems[1]=41380
c.colors={};c.gemCounts={};c.totals={};c.readingGear=true
for slot,actual in pairs(c.actualItems) do
    A:GemColors(actual.gems,c.colors)
    for _,id in pairs(actual.gems) do c.gemCounts[id]=(c.gemCounts[id] or 0)+1 end
end
A:RefreshAdviceTotals(c);c.readingGear=nil
final,status=advice(c,1)
check(status.metaActive and A:MetaApproved(final.actualItems[1].gems[1],A.byID.FURY),"approved active meta replaces inappropriate one")

-- One socket cannot pay both deficits alone; its enchant must cooperate.
c=ctx("FURY",{hit=144,exp=194},1);c.talents.precision=3;c.talents.improvedBerserkerStance=5
a=c.actualItems[2];c.actualItems[10]=a;c.actualItems[2]=nil;a.item.meta.inv=10
final,status=advice(c,10)
check(status.ready and final.totals.hit>=164 and final.totals.exp>=214,"gem and enchant jointly satisfy two floors")
check(final.actualItems[10].item.enchant==3234,"joint plan includes the required +20 hit enchant")
cases.joint_enhancements={hit=final.totals.hit,exp=final.totals.exp,enchant=final.actualItems[10].item.enchant}

c=ctx("PROTWAR",{def=679,sta=2000,armor=25000},2)
final,status=advice(c)
check(status.ready and A:AdviceCritRisk(final.totals,A.byID.PROTWAR,final)<.000001,"tank crit immunity before stamina fill")
c=ctx("BEAR",{def=0,sta=2000,armor=25000},2);c.talents.survivalOfTheFittest=3
final,status=advice(c)
check(status.ready and (final.totals.def or 0)==0,"SotF3 bear does not gem defense to 540")

-- Native own-character calibration must use level-70 rating conversion too.
local readGear,readRanks=A.ReadGearContext,A.ReadTalentRanks
local defense,expertise,combat=UnitDefense,GetExpertise,GetCombatRating
local profile=A:Settings().advice.profile
A:Settings().advice.profile="FURY"
local r70=A:AdviceRatings(70)
function A:ReadTalentRanks(v) v.talents={} end
function A:ReadGearContext(v) v.actualItems={};v.totals={def=100};v.colors={};v.gemCounts={} end
UnitDefense=function() return 350,math.floor(100/r70.def+.00001) end
GetCombatRating=function(i) return i==24 and 80 or 0 end
GetExpertise=function() return math.floor(80/r70.exp+.00001) end
c={own=true,class="WARRIOR",level=70,skills={},equipped={}}
A:CompleteContext(c)
near(c.totals.defskill,0,"level70 native defense calibration does not invent negative skill")
near(c.expertisePassive,0,"level70 expertise from rating is not mistaken for a passive talent")
A.ReadGearContext,A.ReadTalentRanks=readGear,readRanks
UnitDefense,GetExpertise,GetCombatRating=defense,expertise,combat
A:Settings().advice.profile=profile

-- A defense item or an obsolete 0.13.0 setting must not invent another spec.
A:Settings().advice.unholyRole="TANK"
c=ctx("UH",{def=679,hit=263,sta=2000,armor=25000},2)
final,status=advice(c)
check(status.profile=="UH" and status.critRisk==0,"Unholy stays DPS regardless of obsolete role setting or defense gear")
check(A.byID.UH.role=="DPS" and #A.profiles==33,"exactly the approved 33 profiles remain")
A:Settings().advice.unholyRole=nil

c=ctx("PROTWAR",{def=600,sta=2000,armor=25000},3)
c.liveDefense=562;c.totals.defskill=40
final,status=advice(c)
check(not status.ready and status.critRisk>0,"temporary outside defense skill cannot pay guaranteed crit immunity")
c=ctx("BTANK",{def=600,defskill=25,sta=2000,armor=25000},1);c.liveDefense=547
final,status=advice(c)
check(status.ready and final.totals.defskill==25,"permanent gear/runeforge defense skill survives transient removal")

for _,p in ipairs(A.profiles) do
    setting("OFF",false)
    c=ctx(p.id,{hit=800,exp=300,def=800,haste=1500,sp=2000,sta=3000,armor=25000},2)
    final,status=advice(c)
    check(status.ready,p.id.." sufficient starting caps stay satisfied")
    for _,g in ipairs(status.goals) do check(g.value>=g.need,p.id.." verified published floor") end
end
CAP_ADVICE_CASES=cases
return n
