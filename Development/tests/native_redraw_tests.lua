local _, A=...
local work=A.tooltipWorkFrame
local clock=0
function debugprofilestop() clock=clock+0.015;return clock end
local function drain()
    for i=1,16000 do
        if A:TooltipWorkPending()==0 then assert(not A.lastTooltipWorkError,A.lastTooltipWorkError);return end
        work:Fire("OnUpdate",.016)
    end
    error("tooltip worker did not finish")
end
local function drawBoundary()
    if A.altLifecycle then A.altLifecycle:Fire("OnUpdate",.016) end
end
local t=GameTooltip
local owner=CreateFrame("Button",nil,UIParent)
local shop=ShoppingTooltip1
local third=CreateFrame("GameTooltip","ShoppingTooltip3")
t.shoppingTooltips={shop,ShoppingTooltip2,third}
A:HookTooltips()
shop.nativeTitle=GetItemInfo(MOCK_EQUIPPED[5])
function t:GetLeft() return 400 end
function t:GetAnchorType() return "ANCHOR_PRESERVE" end
-- Model the temporary Hide/Clear from the C++ owner setter. The two
-- GameTooltip_* Lua functions driving the sequence are loaded from FrameXML.
for _,tip in ipairs({t,shop,ShoppingTooltip2,third}) do
    local set=tip.SetOwner
    function tip:SetOwner(...)
        if self:IsShown() then self:Hide() end
        self:ClearLines()
        return set(self,...)
    end
end
TOOLTIP_UPDATE_TIME=0.2
t.updateTooltip=0
local slot=5
local bag=TEST_CASE:find("bag",1,true)
local link=function() return MOCK_EQUIPPED[slot] end
function owner:UpdateTooltip()
    t:SetOwner(self,"ANCHOR_RIGHT")
    if bag then t:SetHyperlink(link()) else t:SetInventoryItem("player",slot) end
    if IsShiftKeyDown() then GameTooltip_ShowCompareItem(t,1) end
    t:Show()
end
t:SetOwner(owner,"ANCHOR_RIGHT")
SetModifiers(TEST_CASE:find("shift",1,true)~=nil,TEST_CASE:find("alt",1,true)~=nil)
GameTooltip_OnUpdate(t,.21)
drain()
local card=A.card
local before=TooltipText(card)
local compare=TooltipText(shop)
if IsAltKeyDown() then assert(card:IsShown() and before:find("Class / Spec",1,true),"Alt warmup") end
if IsShiftKeyDown() then assert(compare:find("Jelölt / viselt",1,true),"Shift warmup") end
local hides=0
card:HookScript("OnHide",function() hides=hides+1 end)
for cycle=1,40 do
    GameTooltip_OnUpdate(t,.21)
    drawBoundary()
    if IsAltKeyDown() then
        assert(hides==0 and card:IsShown() and TooltipText(card)==before,"Alt panel disappeared during native refresh")
    end
    if IsShiftKeyDown() then
        assert(shop:IsShown() and TooltipText(shop)==compare,"Shift rows missing between native Show and next worker tick")
    end
    work:Fire("OnUpdate",.016)
end
if IsShiftKeyDown() then
    -- Native GetItem may still expose the same baseline for a different candidate.
    shop.nativeLink=link()
    shop:SetHyperlinkCompareItem(MOCK_EQUIPPED[7],1,true,t)
    assert(not TooltipText(shop):find("Jelölt / viselt",1,true),"restored stale candidate")
    shop.nativeLink=nil
    shop.nativeTitle="Different equipped variant"
    shop:SetHyperlinkCompareItem(link(),2,true,t)
    assert(not TooltipText(shop):find("Jelölt / viselt",1,true),"restored stale baseline")
end
if IsAltKeyDown() then
    slot=7
    GameTooltip_OnUpdate(t,.21);drawBoundary()
    assert(not card:IsShown() or card.gearLensAnchorLink==link(),"old Alt rows on new item")
    drain()
    assert(card:IsShown() and card.gearLensAnchorLink==link(),"Alt failed to follow item")
end
t:Hide();drawBoundary()
assert(not card:IsShown(),"Alt survived real mouse leave")
return 40

