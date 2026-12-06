local _,A=...
local R=RAW_REPAIR
local checks=0
local function check(v,why) checks=checks+1;assert(v,why) end
local metadata={effects={},s={},sockets={4},bonus={},inv=11,set=0}
A:ReadNativeEffects(metadata,{"Yellow Socket","Socket Bonus: +2 mana every 5 sec."})
check(metadata.bonus.mp5==2 and not metadata.unknownEnhancements,"Original Ashen Band MP5 bonus still unrecognized")
for _,text in ipairs({"Socket Bonus: +4 mana per 5 sec.","Socket Bonus: +4 Mana every 5 sec."}) do
    local m={effects={},s={},sockets={4},bonus={},inv=11,set=0};A:ReadNativeEffects(m,{text})
    check(m.bonus.mp5==4 and not m.unknownEnhancements,"Native MP5 spelling unsupported")
end
local bad={effects={},s={},sockets={4},bonus={},inv=11,set=0}
A:ReadNativeEffects(bad,{"Socket Bonus: Unknown Effect"});check(bad.unknownEnhancements,"Unknown socket effect became guessed stats")

-- Both arbitrary IDs and the reported item use the identical native reader.
for _,id in ipairs({50400,999801}) do
    local item=A:Item(RepairLink(id));check(item.meta.bonus.mp5==2 and not item.meta.unknownEnhancements,"MP5 fix depends on an equipment lookup")
    local yellow,red
    for effect,gid in pairs(A.gemEnchantIDs) do
        local g=A.gemInfo[gid]
        if g and g.color==4 and not yellow then yellow=effect end
        if g and g.color==2 and not red then red=effect end
    end
    local c={own=true,class="PRIEST",level=80,skills={},equipped={[11]=RepairLink(id):gsub(":0:0:0:0:0:0:0:80$",":0:"..yellow..":0:0:0:0:0:80")}}
    A:ReadGearContext(c);check((c.totals.mp5 or 0)==2,"Matching gem did not activate the parsed bonus")
    c.equipped[11]=RepairLink(id):gsub(":0:0:0:0:0:0:0:80$",":0:"..red..":0:0:0:0:0:80")
    A:ReadGearContext(c);check((c.totals.mp5 or 0)==0,"Inactive socket bonus leaked into stats")
end

-- GetItemStats already describes a socket while the cache tooltip is partial.
-- The partial metadata must never be retained as a zero-socket complete item.
R.ready=false;MOCK_EQUIPPED[11]=RepairLink(999802);A:RefreshContext()
check(A.context.unknownEnhancements,"Partial native tooltip was accepted")
check(A.rawAdviceFrame and A.rawAdviceFrame.running,"Own missing data has no bounded retry")
check(A:AdviceNotice(A.context):find("Repair Ring 999802",1,true),"Missing data reason does not identify the item")
local before=R.reads;A.rawAdviceFrame:Fire("OnUpdate",.31)
check(R.reads>before and A.context.unknownEnhancements,"Warm-up did not reread native metadata")
R.ready=true;A.rawAdviceFrame:Fire("OnUpdate",.31)
check(not A.context.unknownEnhancements and A:AdviceAvailable(A.context),"Own context remained stuck after data arrived")
check(not A.rawAdviceFrame.running,"Completed data kept retrying")
A:EnsureSlotAdvice(11,A.context);local target=A:GetAdviceTarget(A.context)
check(target~=nil,"Ready data did not resume outfit planning")
local serial=target.serial;A:RefreshContext();A:EnsureSlotAdvice(11,A.context)
check(A:GetAdviceTarget(A.context).serial==serial,"Reread silently replaced a fixed enhancement plan")

-- Persistent unsupported effects stop at exactly ten attempts, even when
-- another ordinary UI refresh reuses the same missing input.
MOCK_EQUIPPED[11]=RepairLink(999803);R.bad=true;A:RefreshContext()
local state=A.rawAdviceReads.player
for i=1,15 do A.rawAdviceFrame:Fire("OnUpdate",.31) end
check(state.attempts==10 and not A.rawAdviceFrame.running,"Unknown data caused an unbounded read loop")
check(A.context.unknownEnhancements and A:AdviceNotice():find("Repair Ring 999803",1,true),"Persistent missing data became complete or generic")
A:RefreshContext();check(not A.rawAdviceFrame.running,"An ordinary redraw renewed an exhausted retry budget")
R.bad=false;A:NewAdviceTarget(A.context)
check(not A.context.unknownEnhancements,"New plan failed to refresh a now-ready raw item")
A:EnsureSlotAdvice(11,A.context);check(A:GetAdviceTarget(A.context),"Explicit retry did not create a plan")

-- Rebuild from an existing foreign record only. Never acquire another inspect
-- request owner merely because a local tooltip cache is warming.
R.ready=false
local record={guid="Player-Inspect-Repair",name="Inspect Repair",class="PRIEST",level=80,specIndex=1,activeGroup=1,stamp=1,
    equipment={[11]=RepairLink(999804)},gems={},ranks="",faction="Alliance"}
local calls=0;local notify=NotifyInspect;NotifyInspect=function() calls=calls+1 end
local passive=A:ContextFromRecord(record)
check(not A.rawAdviceReads.inspect,"Passive score reads scheduled an inspect-side retry")
local get=A.inspect.GetCharacter;A.inspect.GetCharacter=function() return record,"U" end
local c=A:InspectContext("target")
check(c.unknownEnhancements and A.rawAdviceReads.inspect.active,"Foreign partial item did not schedule a local reread")
R.ready=true;A.rawAdviceFrame:Fire("OnUpdate",.31)
check(not A.inspectCache.unknownEnhancements and A.inspectCache.sourceRecord==record,"Foreign data stayed stuck or lost record ownership")
check(calls==0 and record.equipment[11]==RepairLink(999804),"Reread issued NotifyInspect or mutated shared gear")
NotifyInspect=notify
A.inspect.GetCharacter=get
R.ready=false;MOCK_EQUIPPED[11]=RepairLink(999805);A:RefreshContext()
local lockdown=InCombatLockdown;InCombatLockdown=function() return true end
local readCount=R.reads;A.rawAdviceFrame:Fire("OnUpdate",.31)
check(A.rawAdviceFrame.waitingForCombat and not A.rawAdviceFrame.running and R.reads==readCount,"Background reread updated UI during combat")
InCombatLockdown=function() return false end;R.ready=true;A.rawAdviceFrame:Fire("OnEvent","PLAYER_REGEN_ENABLED")
check(A.rawAdviceFrame.running,"Combat end did not resume pending raw data")
A.rawAdviceFrame:Fire("OnUpdate",.31);check(not A.context.unknownEnhancements,"Deferred data failed to recover after combat")
InCombatLockdown=lockdown
return checks
