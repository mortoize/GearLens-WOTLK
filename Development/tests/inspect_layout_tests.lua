local _,A=...
-- Geometry in physical pixels; the frame methods below return local UI units.
local width,height=1920,1080
local panelLeft,panelWidth=16,434
local mainWidth,mainHeight=430,780
local cardWidth,cardHeight=330,150
if TEST_CASE=="layout-right" then panelLeft=1470
elseif TEST_CASE=="layout-centre" then width=1300;panelLeft=425
elseif TEST_CASE=="layout-stack" then width=1000 end
local t,card=GameTooltip,A.card
local guest="LayoutGuest"
UnitGUID=function(unit) return unit=="player" and "Self" or guest end
UnitIsUnit=function(a,b) return UnitGUID(a)==UnitGUID(b) end
UnitName=function(unit) return UnitGUID(unit) end
GetScreenWidth=function() return width end
GetScreenHeight=function() return height end
local equipment={[3]=MOCK_EQUIPPED[3]}
GetInventoryItemLink=function(unit,slot) return (unit=="target" and equipment or MOCK_EQUIPPED)[slot] end
A.inspect.last={guid=guest,name=guest,class="DEATHKNIGHT",level=80,race="Orc",faction="Horde",specIndex=3,
    equipment=equipment,gems={},ranks=";",gear="shoulder",pointsText="0/0/71",activeGroup=1,stamp=1,state="U"}
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="target";InspectFrame:Show()
local panel=CreateFrame("Frame",nil,InspectFrame);InspectFrame.backdrop=panel
local slot=CreateFrame("Button","InspectShoulderSlot",InspectFrame);slot:SetID(3)
CursorUpdate=function() end
function UIParent:GetEffectiveScale() return 1 end
function panel:GetEffectiveScale() return 0.85 end
function panel:GetLeft() return panelLeft/self:GetEffectiveScale() end
function panel:GetRight() return (panelLeft+panelWidth)/self:GetEffectiveScale() end
function slot:GetEffectiveScale() return 1 end
function slot:GetLeft() return panelLeft+8 end
function slot:GetRight() return panelLeft+56 end
local function geometry(tip,w,h,scale)
    function tip:GetEffectiveScale() return scale end
    function tip:GetWidth() return w/scale end
    function tip:GetHeight() return h/scale end
    function tip:GetPoint() if self.point then return unpack(self.point) end end
    function tip:GetLeft()
        local point,owner,other,x=self:GetPoint()
        if not owner then return 0 end
        local edge=other:find("RIGHT",1,true) and owner:GetRight() or owner:GetLeft()
        local left=edge*owner:GetEffectiveScale()+x*scale
        if point:find("RIGHT",1,true) then left=left-w end
        return math.max(0,math.min(width-w,left))/scale
    end
    function tip:GetRight() return self:GetLeft()+self:GetWidth() end
end
geometry(t,mainWidth,mainHeight,0.8);geometry(card,cardWidth,cardHeight,0.9)
function t:GetTop() return 960/self:GetEffectiveScale() end
function t:GetBottom() return self:GetTop()-self:GetHeight() end
function t:SetAnchorType(kind) self.anchor=kind end
local own=t.SetOwner
local ownerCalls=0
function t:SetOwner(button,kind)
    ownerCalls=ownerCalls+1
    self:SetPoint("TOPLEFT",button,"TOPRIGHT",0,0)
    return own(self,button,kind)
end
local set=t.SetInventoryItem
function t:SetInventoryItem(unit,id)
    set(self,unit,id);self:Show();return GetInventoryItemLink(unit,id)~=nil
end
local clock=0
function debugprofilestop() clock=clock+0.015;return clock end
local function drain()
    for i=1,12000 do
        if A:TooltipWorkPending()==0 then assert(not A.lastTooltipWorkError,A.lastTooltipWorkError);return end
        A.tooltipWorkFrame:Fire("OnUpdate",.016)
    end
    error("layout worker did not finish")
end
local shopping=TEST_CASE=="layout-shift-alt"
if shopping then
    IsModifiedClick=function() return IsShiftKeyDown() end
    GetCVarBool=function() return false end
    function t:GetAnchorType() return self.anchor end
    t.shoppingTooltips={ShoppingTooltip1,ShoppingTooltip2,CreateFrame("GameTooltip","ShoppingTooltip3")}
    A:HookTooltips()
    for i,shop in ipairs(t.shoppingTooltips) do
        shop.nativeTitle="Player item "..i
        function shop:GetWidth() return 210 end
        function shop:GetHeight() return 300 end
        function shop:GetEffectiveScale() return 1 end
        function shop:GetBottom() return 650 end
    end
    t:SetScript("OnTooltipSetItem",NATIVE_INSPECT_SET_ITEM)
end
SetModifiers(shopping,true)
InspectPaperDollItemSlotButton_OnEnter(slot);drain()
if TEST_CASE=="layout-scores" then
    local scores=0
    for i=1,t:NumLines() do
        local value=_G[t:GetName().."TextRight"..i]
        local right=value and value:GetText() or ""
        if right:find("Stat ",1,true) then
            assert(not right:find("\n",1,true),"score spills into next native row")
            assert(right:find("GLS ",1,true),"item GLS lost")
            scores=scores+1
        end
    end
    assert(scores==5,"five Death Knight profiles expected")
    return scores
end
local function edges(tip) return tip:GetLeft()*tip:GetEffectiveScale(),tip:GetRight()*tip:GetEffectiveScale() end
local function checkGeometry()
    local left,right=edges(t)
    assert(right<=panelLeft or left>=panelLeft+panelWidth,"main tooltip covers inspect equipment")
    assert(t:GetOwner()==slot and t.anchor=="ANCHOR_PRESERVE","inspect slot lost native ownership or stable anchor")
    assert(card:IsShown(),"Alt card missing")
    local a,b=edges(card)
    assert(b<=panelLeft or a>=panelLeft+panelWidth,"Alt card covers inspect equipment")
    local point,relative,other,_,y=card:GetPoint()
    if TEST_CASE=="layout-stack" then
        assert(relative==t and point=="TOPLEFT" and other=="BOTTOMLEFT" and y<0,"narrow screen must stack below main tooltip")
        assert(t:GetBottom()*t:GetEffectiveScale()>=cardHeight-y*card:GetEffectiveScale(),"stacked card would be clamped over main tooltip")
    else
        assert(b<=left or a>=right,"Alt card covers main tooltip")
        if shopping then
            for _,tip in ipairs(t.shoppingTooltips) do assert(tip:IsShown(),"native comparison disappeared") end
            assert(A.inspectComparisonTip:IsShown(),"foreign comparison missing")
            assert(t:GetTop()*t:GetEffectiveScale()+y*card:GetEffectiveScale()<ShoppingTooltip1:GetBottom(),"Alt card covers native comparison")
        end
        if TEST_CASE=="layout-centre" then assert(relative==panel,"use free opposite flank") end
    end
end
checkGeometry()
local hides,moves=0,0
card:HookScript("OnHide",function() hides=hides+1 end)
local move=card.SetPoint
function card:SetPoint(...) moves=moves+1;return move(self,...) end
for i=1,40 do
    InspectPaperDollItemSlotButton_OnEnter(slot)
    A.altLifecycle:Fire("OnUpdate",.016);A.tooltipWorkFrame:Fire("OnUpdate",.016)
    checkGeometry()
end
assert(hides==0 and moves==0 and ownerCalls==41,"stationary hover reset detail or native owner")
local talent=CreateFrame("Button","InspectTalentFrameTalent1",InspectFrame);talent:SetID(1)
t:SetOwner(talent,"ANCHOR_RIGHT")
assert(t.anchor=="ANCHOR_RIGHT" and not t.gearLensInspectPanel,"changed unrelated talent tooltip anchor")
t:SetOwner(CharacterFrame,"ANCHOR_RIGHT")
assert(t.anchor=="ANCHOR_RIGHT" and not t.gearLensInspectPanel,"inspect layout leaked to player frame")
return 40
