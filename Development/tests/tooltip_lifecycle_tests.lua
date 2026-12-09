local _,A=...
local checks=0
local function check(value,message) checks=checks+1;assert(value,message) end
local clock=0
function debugprofilestop() clock=clock+0.015;return clock end
local function tick() A.tooltipWorkFrame:Fire('OnUpdate',.016) end
local function drain()
    for i=1,12000 do
        if A:TooltipWorkPending()==0 then check(not A.lastTooltipWorkError,'worker error: '..tostring(A.lastTooltipWorkError));return i end
        tick()
    end
    error('work did not finish')
end
CharacterFrame:Show()
local owner=CreateFrame('Button',nil,CharacterFrame);owner:SetID(5)
GameTooltip:SetOwner(owner,'ANCHOR_RIGHT');GameTooltip:Show()
A:RefreshContext();A:StartAdvice()
local context=A.context;local advice=A.advice
local cache=A.planCache
GameTooltip:SetInventoryItem('player',5)
for i=1,1600 do
    if i%2==0 then GameTooltip:SetInventoryItem('player',5) end
    if i%5==0 then
        A:RefreshContext()
        check(A.context==context,'identical refresh replaced active context')
        check(A.advice==advice,'identical refresh cleared completed advice')
        check(A.planCache==cache,'identical refresh cleared score cache')
    end
    if i%3==0 then SetModifiers(i%6==0,i%12==0) end
    tick()
end
SetModifiers(false,false);drain()
check(A.advice[5]~=nil,'chest advice never completed during repeated refresh')
GameTooltip:SetInventoryItem('player',5);drain()
local text=TooltipText(GameTooltip)
check(text:find('Gem 1',1,true),'concrete gem advice absent')
check(not text:find('Számítás...',1,true),'calculating remained after completion')
GameTooltip:SetInventoryItem('player',5)
check(TooltipText(GameTooltip):find('Gem 1',1,true),'completed rows disappeared until next worker frame')
local completed=A.advice[5]
for i=1,30 do A:RefreshContext();GameTooltip:SetInventoryItem('player',5);tick() end
drain();check(A.advice[5]==completed,'cached advice recomputed without changed inputs')
check(A.context==context,'warm repeated requests changed context')
-- Real changes invalidate, including same-link newly available item stats.
context.liveHealth=(context.liveHealth or 0)+1
A:RefreshContext();check(A.context~=context,'changed live input reused old context')
context=A.context
local worn=MOCK_EQUIPPED[5]
MOCK_EQUIPPED[5]=worn:gsub(':0:',':3297:',1)
A:RefreshContext();check(A.context~=context,'changed enchant failed to invalidate')
GameTooltip:SetInventoryItem('player',5);drain()
check(A.advice[5]~=completed,'old enhancement advice survived changed gear')
-- Fast item switches publish only the current link and terminate normally.
for i=1,30 do GameTooltip:SetInventoryItem('player',i%2==0 and 5 or 7);tick() end
drain();check(GameTooltip.gearLensLink==MOCK_EQUIPPED[5],'stale tooltip published after item switches')
context=A.context
local meta=context.actualItems[5].item.meta
local old=meta.s.sta;meta.s.sta=(old or 0)+1
A:RefreshContext();check(A.context~=context,'same-link native stat update reused obsolete advice')
meta.s.sta=old
GameTooltip:Hide();A:RefreshContext();A:StartAdvice();drain()
check(A.advice[18]~=nil,'hidden tooltip canceled outfit data job')
check(not GameTooltip:IsShown(),'hidden tooltip reopened')
-- Identical inspect snapshots retain one advice projection across source timestamps.
local service,readRecord,getGUID=A.inspect,A.ContextFromRecord,UnitGUID
local record={stamp=1,gear='same',ranks='same',activeGroup=1}
A.inspect={professionRevision=0,GetCharacter=function() return record,'U' end}
UnitGUID=function(unit) if unit=='lifecycle-target' then return 'lifecycle-guid' end;return getGUID(unit) end
A.ContextFromRecord=function(self,r)
    return {own=true,inspected=true,guid='lifecycle-guid',level=80,class='DEATHKNIGHT',activeProfile='BTANK',
        revision=r.stamp,sourceRecord=r,equipped={[5]=MOCK_EQUIPPED[5]},skills={},totals={sta=200},talents={},actualItems={},professionRevision=self.inspect.professionRevision}
end
A.inspectCache=nil
local first=A:InspectContext('lifecycle-target');first.advice={marker=true}
record={stamp=2,gear='same',ranks='same',activeGroup=1}
local second=A:InspectContext('lifecycle-target')
check(first==second and second.advice.marker,'timestamp-only inspect update discarded advice')
check(second.sourceRecord==record,'retained inspect lost latest source metadata')
record={stamp=3,gear='changed',ranks='same',activeGroup=1}
local base=A.ContextFromRecord
A.ContextFromRecord=function(self,r) local c=base(self,r);c.totals.sta=300;return c end
check(A:InspectContext('lifecycle-target')~=first,'changed inspect stats reused old advice')
A.inspect,A.ContextFromRecord,UnitGUID=service,readRecord,getGUID;A.inspectCache=nil
return checks
