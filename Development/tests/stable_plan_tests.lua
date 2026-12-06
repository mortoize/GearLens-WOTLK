local _,A=...
local n=0
local function check(v,m) n=n+1;assert(v,m) end
ElvUI_GearLensPlans=nil
UnitGUID=function(u) return u=="player" and "StablePlayer" or "GuestPlan" end
UnitName=function(u) return u=="player" and "Mortoize" or "Guest" end
local slots={2,3,5,7,8,9,10,11}
local function recount(c)
    c.colors={};c.gemCounts={};c.totals={};c.readingGear=true
    for _,a in pairs(c.actualItems) do
        A:GemColors(a.gems,c.colors)
        for _,id in pairs(a.gems) do c.gemCounts[id]=(c.gemCounts[id] or 0)+1 end
    end
    for slot,a in pairs(c.actualItems) do
        a.s=A:ModelItemStats(a.item,slot);A:AddStats(a.s,A:GemStats(a.item,a.gems,c,slot));A:AddStats(a.s,A:ActualEnchantStats(a.item,c));A:AddStats(c.totals,a.s)
    end
    c.readingGear=nil
end
local function context()
    local c={own=true,guid="StablePlayer",level=80,class="WARRIOR",activeProfile="FURY",talents={precision=3,improvedBerserkerStance=5},
        skills={[7]=400},actualItems={},equipped={},raidSpellHit=3,raidHaste=1.05*1.03,glyphs={},glyphsKnown=true}
    for i,slot in ipairs(slots) do
        local item={id=992000+slot,enchant=0,link="item:"..(992000+slot)..":0:0:0:0:0:0:0:80",
            meta={c=4,sub=0,inv=11,mask=4294967295,level=80,itemLevel=264,q=4,s=i==1 and {hit=154,exp=204,arp=1000} or {},sockets={2,2,2},bonus={},effects={},native=true}}
        c.actualItems[slot]={item=item,gems={40114,40114,40114},s={}};c.equipped[slot]=item.link
    end
    recount(c);return c
end
local function observed(c)
    local v=A:NewAdvicePlan(c);v.adviceTargetProgress=nil;recount(v);A.context=v;A.advice={};return v
end
local function signature(c)
    local out={};for slot=1,18 do local a=c.actualItems[slot];if a then out[#out+1]=slot..":"..a.item.enchant..":"..table.concat(a.gems,",") end end
    return table.concat(out,";")
end
local builds=0;local build=A.BuildCapAdvice
function A:BuildCapAdvice(c) builds=builds+1;return build(self,c) end
A:Settings().advice.arpMode="AUTO";A:Settings().advice.hasteTargets=false
local c=context();A.context=c;A.advice={}
local original=signature(c)
A:EnsureSlotAdvice(2,c)
check(builds==1,"initial plan must run once")
check(signature(c)==original,"planning overwrote observed character enhancements")
local final=c.capAdviceFinal;local expected=signature(final)
check(c.capAdviceStatus.ready and final.totals.arp>=1400 and final.totals.hit>=164 and final.totals.exp>=214,"locked plan starts with all cap floors")
local firstStep
for slot,a in pairs(final.actualItems) do for index,id in pairs(a.gems) do
    if c.actualItems[slot].gems[index]~=id then firstStep={slot=slot,index=index,id=id};break end
end;if firstStep then break end end
check(firstStep~=nil,"fixture needs enhancement changes")
local record=A.GetAdviceTarget and A:GetAdviceTarget(c)
local originalTotal=record and #record.steps or 0
c.actualItems[firstStep.slot].gems[firstStep.index]=firstStep.id
c=observed(c);A:EnsureSlotAdvice(2,c)
check(builds==1,"applying a gem must not run the optimizer again")
check(signature(c.capAdviceFinal)==expected,"applying a gem changed the fixed target outfit")
check(A:GetAdviceTarget(c)==record,"partial progress replaced the saved plan")
local progress=A:AdviceTargetState(c)
check(progress.done==1 and progress.total==originalTotal and not progress.stale,"one applied gem advances exactly one task")
c.skills[7]=401;c=observed(c);A:EnsureSlotAdvice(2,c)
check(builds==1 and not c.capAdviceStatus.stale and signature(c.capAdviceFinal)==expected,"cutting a gem and gaining profession skill invalidated or changed the plan")

for _,step in ipairs(record.steps) do
    local a=c.actualItems[step.slot]
    if step.index then a.gems[step.index]=step.id else a.item.enchant=step.id end
    c=observed(c);A:EnsureSlotAdvice(2,c)
    check(builds==1 and signature(c.capAdviceFinal)==expected,"a later step changed the locked targets")
end
progress=A:AdviceTargetState(c)
check(progress.complete and progress.done==progress.total,"all applied changes complete the same plan")
for slot=1,18 do local r=A:EnsureSlotAdvice(slot,c);if r then check(#r.gems==0 and not r.enchant,"finished plan still asks to replace an applied enhancement") end end

-- Native SavedVariables serializes plain Lua data. Exercise that exact shape.
local function literal(v)
    if type(v)=="string" then return string.format("%q",v) end
    if type(v)~="table" then return tostring(v) end
    local out={};for k,x in pairs(v) do out[#out+1]="["..literal(k).."]="..literal(x) end
    return "{"..table.concat(out,",").."}"
end
ElvUI_GearLensPlans=assert(loadstring("return "..literal(ElvUI_GearLensPlans)))()
c=observed(c);A:EnsureSlotAdvice(2,c)
check(builds==1 and signature(c.capAdviceFinal)==expected,"SavedVariables reload changes a plan or invokes optimization")
record=A:GetAdviceTarget(c)
c.actualItems[firstStep.slot].gems[firstStep.index]=40114
c=observed(c);A:EnsureSlotAdvice(firstStep.slot,c)
check(builds==1 and signature(c.capAdviceFinal)==expected,"an accidental wrong gem must restore the same target")
check(not A:AdviceTargetState(c).complete,"wrong gem cannot be shown as completed")
c.talents.precision=2;A:EnsureSlotAdvice(2,c)
check(builds==1 and c.capAdviceStatus.stale,"changed talents must mark stale without changing the plan")
check(A:GetAdviceTarget(c)==record,"stale build discarded saved targets")
local r=A:EnsureSlotAdvice(2,c)
check(r and r.planStale and #r.gems==0,"outdated constraints produce no unsafe live substitutions")
c.actualItems[2].item.link="item:999999:0:0:0:0:0:0:0:80";c.actualItems[2].item.id=999999
local changed=A:EnsureSlotAdvice(2,c)
check(builds==1 and c.capAdviceStatus.stale and changed and changed.planStale,"new base item silently reoptimized the plan or lost its stale notice")
A:NewAdviceTarget(c);A:EnsureSlotAdvice(2,c)
check(builds==2 and A:GetAdviceTarget(c)~=record and not c.capAdviceStatus.stale,"New plan explicitly replaces targets exactly once")
local currentRecord=A:GetAdviceTarget(c)
A:Settings().qualities[4]=false;A:CachedSlotAdvice(2,c)
check(builds==2 and c.capAdviceStatus.stale and A:GetAdviceTarget(c)==currentRecord,"quality setting change replayed cached live substitutions or changed targets")
A:Settings().qualities[4]=true;A:CachedSlotAdvice(2,c)
check(builds==2 and not c.capAdviceStatus.stale,"restored conditions did not retain the same fixed plan")
local guest=context();guest.guid="GuestPlan";guest.inspected=true;guest.professionsReported=true
A:EnsureSlotAdvice(2,guest)
check(builds==3 and A:GetAdviceTarget(guest)~=A:GetAdviceTarget(c),"character plans share targets")
local second=context();second.activeGroup=2;A:EnsureSlotAdvice(2,second)
check(builds==4 and A:GetAdviceTarget(second)~=A:GetAdviceTarget(c),"two talent groups share a plan")
local keep=A:GetAdviceTarget(c)
for i=1,70 do
    local temporary=context();temporary.guid="Bounded"..i
    A:SaveAdviceTarget(temporary,second.capAdviceFinal,second.capAdviceStatus)
end
local count=0;for _ in pairs(A:AdvicePlanStore().plans) do count=count+1 end
check(count==64,"persistent plan history is not bounded")
check(A:AdvicePlanStore().plans["Bounded70:1"]~=nil,"bounded store evicted its newest plan")
check(A:GetAdviceTarget(c)==keep,"inspecting other characters evicted the owner's unfinished fixed plan")
STABLE_PLAN_CHECKS=n
return n
