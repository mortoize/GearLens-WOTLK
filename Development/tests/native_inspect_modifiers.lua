local _,A=...
local I=A.inspect
local ticks=0
function debugprofilestop() ticks=ticks+0.015;return ticks end
local function boundary()
    if A.altLifecycle then A.altLifecycle:Fire("OnUpdate",.016) end
end
local function drain()
    for i=1,12000 do
        if A:TooltipWorkPending()==0 then assert(not A.lastTooltipWorkError,A.lastTooltipWorkError);return end
        A.tooltipWorkFrame:Fire("OnUpdate",.016)
    end
    error("inspect queue did not finish")
end
local guid="GuestFrost"
UnitGUID=function(unit) return unit=="player" and "Self" or (unit=="target" or unit=="mouseover") and guid end
UnitName=function(unit) return UnitGUID(unit) end
UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end
local gear={[5]=MOCK_EQUIPPED[5]}
local function record(spec)
    return {guid=guid,name=guid,class="DEATHKNIGHT",level=80,race="Orc",faction="Horde",specIndex=spec,
        activeGroup=1,equipment=gear,gems={},ranks=";",gear="fixture",pointsText="0/71/0",stamp=1,state="U"}
end
GetInventoryItemLink=function(unit,slot) return (unit=="target" and gear or MOCK_EQUIPPED)[slot] end
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="target";InspectFrame:Show()
local button=CreateFrame("Button","InspectChestSlot",InspectFrame);button:SetID(5);button:Show()
local focus=button
GetMouseFocus=function() return focus end
CursorUpdate=function() end
SetItemButtonTexture=function() end
SetItemButtonCount=function() end
GetInventoryItemCount=function() return 1 end
GetInventoryItemTexture=function(unit,slot) return GetInventoryItemLink(unit,slot) and "texture" end
local t=GameTooltip
function t:IsOwned(b) return self:GetOwner()==b end
local set=t.SetInventoryItem
function t:SetInventoryItem(unit,slot)
    set(self,unit,slot);self:Show();return GetInventoryItemLink(unit,slot)~=nil
end
-- Install GameTooltip.xml's actual OnTooltipSetItem script ahead of addon
-- hooks. It probes, opens and positions the native player comparison panes.
if TEST_CASE=="inspect-shopping" then
    IsModifiedClick=function() return IsShiftKeyDown() end
    GetCVarBool=function() return false end
    local third=CreateFrame("GameTooltip","ShoppingTooltip3")
    t.shoppingTooltips={ShoppingTooltip1,ShoppingTooltip2,third}
    A:HookTooltips()
    for index,shop in ipairs(t.shoppingTooltips) do
        shop.nativeTitle="Player item "..index
        function shop:GetWidth() return 400 end
        function shop:GetHeight() return 150 end
        local setOwner=shop.SetOwner
        function shop:SetOwner(...)
            self:Hide();self:ClearLines()
            return setOwner(self,...)
        end
    end
    function t:GetLeft() return 650 end
    function t:GetRight() return 1050 end
    function t:GetAnchorType() return "ANCHOR_RIGHT" end
    function t:SetAnchorType(...) self.nativeOffset={...} end
    t:SetScript("OnTooltipSetItem",NATIVE_INSPECT_SET_ITEM)
end
local alt=TEST_CASE:find("alt",1,true)~=nil
local shift=TEST_CASE=="inspect-shopping" or TEST_CASE:find("shift",1,true)~=nil
SetModifiers(shift,alt)
InspectPaperDollItemSlotButton_OnEnter(button)
boundary();drain()
if alt then assert(A.card:IsShown(),"held Alt failed on entry to inspect") end
if shift then assert(A.inspectComparisonTip and A.inspectComparisonTip:IsShown(),"held Shift failed on entry to inspect") end
-- Mirror ElvUI 6.09's modifier callback, which can run after GearLens.
A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED",alt and "LALT" or "LSHIFT")
t:SetUnit("mouseover")
boundary();drain()
assert(select(2,t:GetItem())==gear[5],"modifier changed inspect item tooltip into unit tooltip")
I.last=record(2);I:Emit("UPDATE",guid)
drain()
assert(t.gearLensContext and t.gearLensContext.activeProfile=="FDPS","late inspect talents did not reach visible item")
if shift then assert(TooltipText(A.inspectComparisonTip):find("Frost",1,true),"late talents missing in inspect comparison") end
if alt then assert(A.card:IsShown() and A.card.gearLensParent==t,"Alt lost inspect item") end
if TEST_CASE=="inspect-shopping" then
    local detail=A.inspectComparisonTip
    local expected=TooltipText(detail)
    local hides,clears,moves=0,0,0
    detail:HookScript("OnHide",function() hides=hides+1 end)
    detail:HookScript("OnTooltipCleared",function() clears=clears+1 end)
    local setPoint=detail.SetPoint
    function detail:SetPoint(...) moves=moves+1;return setPoint(self,...) end
    for i=1,60 do
        InspectPaperDollItemSlotButton_OnEnter(button)
        boundary()
        for _,shop in ipairs(t.shoppingTooltips) do
            assert(shop:IsShown(),"GearLens hid Blizzard's native inspect comparison")
            assert(not shop.gearLensCompare and not TooltipText(shop):find("Frost",1,true),"player baseline acquired foreign GearLens rows")
        end
        assert(detail:IsShown() and TooltipText(detail)==expected,"inspect Shift results vanished between native draw and worker tick")
        assert(detail.point[2]==InspectFrame and t.nativeOffset,"inspect rows followed sliding native tooltip")
        A.tooltipWorkFrame:Fire("OnUpdate",.016)
    end
    assert(hides==0 and clears==0 and moves==0,"stationary hover rebuilt the foreign comparison")
    -- Release and press again without leaving the inspected slot.
    SetModifiers(false,false);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED","LSHIFT")
    boundary();drain();assert(not detail:IsShown(),"released inspect comparison stayed open")
    SetModifiers(true,false);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED","LSHIFT")
    boundary();drain();assert(detail:IsShown() and TooltipText(detail)==expected,"pressing Shift again lost target")
end
local function update()
    InspectPaperDollItemSlotButton_Update(button)
    boundary();drain()
end
update()
assert(t:IsShown() and select(2,t:GetItem())==gear[5],"stock inspect inventory update hid hovered item")
guid="GuestUnholy";I.last=record(3);I:Emit("UPDATE",guid);update()
assert(t.gearLensContext.guid==guid and t.gearLensContext.activeProfile=="UH","same target token reused previous character")
if shift then assert(TooltipText(A.inspectComparisonTip):find("Unholy",1,true),"old inspect comparison survived target switch") end
-- Leave before deferred repair, while the keys are still down.
t:SetUnit("mouseover");focus=UIParent;InspectFrame:Hide();boundary();drain()
assert(not select(2,t:GetItem()),"reopened inspect slot after leaving")
assert(not A.card:IsShown(),"leaving inspect kept Alt card")
return 1
