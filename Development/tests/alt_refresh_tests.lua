local _, A = ...
local checks = 0
local function check(v, why)
    checks = checks + 1
    assert(v, why)
end
local clock = 0
function debugprofilestop() clock=clock+0.02; return clock end
local function tick() A.tooltipWorkFrame:Fire("OnUpdate",0.016) end
local function drain()
    for i=1,16000 do
        if A:TooltipWorkPending()==0 then
            check(not A.lastTooltipWorkError,tostring(A.lastTooltipWorkError))
            return
        end
        tick()
    end
    error("queue did not finish")
end

GameTooltip:SetOwner(UIParent,"ANCHOR_RIGHT")
GameTooltip:SetInventoryItem("player",5)
GameTooltip:Show()
drain()
if TEST_CASE=="retry" then
    SetModifiers(true,false)
    ShoppingTooltip1:Show()
    ShoppingTooltip1.nativeTitle="Unresolved comparison"
    ShoppingTooltip1:SetHyperlinkCompareItem(MOCK_EQUIPPED[5],1,true,GameTooltip)
    -- A retry timer (e.g. from an earlier item) fires before the new render runs.
    A:ScheduleRetry(ShoppingTooltip1)
    A.events:Fire("OnUpdate",0.21)
    for i=1,20 do drain();A.events:Fire("OnUpdate",0.21) end
    check(ShoppingTooltip1.gearLensCompare.attempts==10,"wrong compare retry count")
    check(not A.events.scripts.OnUpdate,"retry timer stayed active")
    return checks
end

SetModifiers(false,true)
A:RefreshAlt(GameTooltip)
drain()
local card=A.card
local previous=TooltipText(card)
check(card:IsShown() and previous:find(" / ",1,true),"first Alt card missing spec rows")

-- Force an expensive refresh to span two frames at the class ranking boundary.
local original=A.ClassRows
local suspended=false
function A:ClassRows(...)
    suspended=true
    for i=1,120 do debugprofilestop() end
    self:TooltipWorkYield()
    return original(self,...)
end
local anchors=0
local setPoint=card.SetPoint
function card:GetPoint() return unpack(self.point or {}) end
function card:SetPoint(...) anchors=anchors+1;return setPoint(self,...) end
local clears=0
local clear=card.ClearLines
function card:ClearLines() clears=clears+1;return clear(self) end
local function suspend()
    suspended=false
    A:RefreshAlt(GameTooltip)
    for i=1,200 do tick();if suspended then break end end
    check(suspended,"refresh did not reach class ranking")
end
suspend()
check(card:IsShown() and TooltipText(card)==previous,"visible Alt card lost completed rows during a worker yield")
drain()
check(clears==0,"identical Alt content was cleared and redrawn")

check(anchors==0,"identical Alt anchor moved during refresh")
A:Settings().details.showLegend=not A:Settings().details.showLegend
suspend()
check(TooltipText(card)==previous,"settings refresh exposed partial content")
drain()
check(TooltipText(card)~=previous,"new settings were not committed")
suspend()
SetModifiers(false,false)
A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED","LALT")
check(not card:IsShown(),"Alt release waited for worker")
drain()
check(not card:IsShown(),"canceled Alt calculation reopened the card")
SetModifiers(false,true)
A:RefreshAlt(GameTooltip);drain()
suspend()
GameTooltip:SetInventoryItem("player",7)
drain()
check(card.gearLensAnchorLink==MOCK_EQUIPPED[7],"old item's Alt card committed after item switch")
GameTooltip:Hide();A.altLifecycle:Fire("OnUpdate",.016)
check(not card:IsShown(),"hidden owner left an Alt card")
return checks
