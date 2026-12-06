local _,A=...
local t,card=GameTooltip,A.card
local n=0
local function check(v,m) n=n+1;assert(v,m) end
local screenW,screenH=1920,1080
local function scale(f) return f:GetEffectiveScale() end
function UIParent:GetEffectiveScale() return .85 end
function UIParent:GetLeft() return 0 end
function UIParent:GetBottom() return 0 end
function UIParent:GetRight() return screenW/scale(self) end
function UIParent:GetTop() return screenH/scale(self) end
GetScreenWidth=function() return screenW/scale(UIParent) end
GetScreenHeight=function() return screenH/scale(UIParent) end
local function fraction(point,axis)
    if point:find(axis==1 and "LEFT" or "BOTTOM",1,true) then return 0 end
    if point:find(axis==1 and "RIGHT" or "TOP",1,true) then return 1 end
    return .5
end
local function geometry(f,w,h,s)
    f.physicalW=w;f.physicalH=h;f.physicalScale=s
    function f:GetEffectiveScale() return self.physicalScale end
    function f:GetWidth() return self.physicalW/scale(self) end
    function f:GetHeight() return self.physicalH/scale(self) end
    function f:GetPoint() if self.point then return unpack(self.point) end end
    local function edge(self,axis)
        local point,relative,other,x,y=self:GetPoint()
        if not point then return 0 end
        relative=relative or UIParent;other=other or point
        local low=(axis==1 and relative:GetLeft() or relative:GetBottom())*scale(relative)
        local high=(axis==1 and relative:GetRight() or relative:GetTop())*scale(relative)
        local size=axis==1 and self.physicalW or self.physicalH
        local value=low+(high-low)*fraction(other,axis)+(axis==1 and x or y)*scale(self)-size*fraction(point,axis)
        if self.clamped then value=math.max(0,math.min((axis==1 and screenW or screenH)-size,value)) end
        return value/scale(self)
    end
    function f:GetLeft() return edge(self,1) end
    function f:GetBottom() return edge(self,2) end
    function f:GetRight() return self:GetLeft()+self:GetWidth() end
    function f:GetTop() return self:GetBottom()+self:GetHeight() end
    function f:GetAnchorType() return self.anchor or "ANCHOR_PRESERVE" end
end
geometry(t,340,560,.8);geometry(card,360,420,.95)
t:SetOwner(UIParent,"ANCHOR_PRESERVE")
t:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",600/.8,960/.8)
local shops={ShoppingTooltip1,ShoppingTooltip2,CreateFrame("GameTooltip","ShoppingTooltip3")}
t.shoppingTooltips=shops;A:HookTooltips()
for i,shop in ipairs(shops) do
    geometry(shop,220,450,i==2 and 1.1 or .9)
    shop.nativeTitle="Player item "..i
end
SetModifiers(false,true)
t:SetHyperlink(MOCK_EQUIPPED[3]);t:Show()
local function drain()
    for i=1,12000 do
        if A:TooltipWorkPending()==0 then check(not A.lastTooltipWorkError,A.lastTooltipWorkError);return end
        A.tooltipWorkFrame:Fire("OnUpdate",.016)
    end
    error("Alt layout worker did not finish")
end
drain()
check(card:IsShown(),"Alt class/spec card did not open")
local function rect(f)
    return {f:GetLeft()*scale(f),f:GetBottom()*scale(f),f:GetRight()*scale(f),f:GetTop()*scale(f)}
end
local function overlap(a,b)
    return a[1]<b[3]-.01 and a[3]>b[1]+.01 and a[2]<b[4]-.01 and a[4]>b[2]+.01
end
local function checkLayout(label)
    local c=rect(card)
    check(not overlap(c,rect(t)),label..": Alt card overlaps main tooltip")
    check(c[1]>=-.01 and c[3]<=screenW+.01 and c[2]>=-.01 and c[4]<=screenH+.01,label..": Alt card outside screen")
    for _,shop in ipairs(shops) do if shop:IsShown() then
        check(not overlap(c,rect(shop)),label..": Alt card overlaps automatic comparison")
    end end
end
-- Actual original FrameXML automatic comparison, without Shift, after Alt is ready.
GameTooltip_ShowCompareItem(t,false)
card:Fire("OnUpdate",.06)
check(not IsShiftKeyDown(),"test must exercise automatic comparison without Shift")
checkLayout("late automatic compare")
local points={}
for i,shop in ipairs(shops) do points[i]=shop.point end
local moves=0;local set=card.SetPoint
function card:SetPoint(...) moves=moves+1;return set(self,...) end
local classRows=A.ClassRows
function A:ClassRows() error("layout tracking reran class/spec scoring") end
for i=1,30 do card:Fire("OnUpdate",.06);checkLayout("stable hover") end
A.ClassRows=classRows
check(moves==0,"stationary hover continuously reanchors the Alt card")
for i,shop in ipairs(shops) do check(shop.point==points[i] and shop:IsShown(),"GearLens changed native comparison anchors/visibility") end

-- Delayed geometry updates outside GameTooltip_ShowCompareItem, including
-- clamp-back near the bottom edge and different effective UI scales.
for _,shop in ipairs(shops) do shop:Hide() end
t:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",1460/.8,590/.8)
shops[1]:SetOwner(t,"ANCHOR_NONE")
shops[1]:SetPoint("TOPRIGHT",t,"TOPLEFT",0,-10)
shops[1].physicalH=540;shops[1]:Show()
card:Fire("OnUpdate",.06);checkLayout("bottom edge")
shops[1].physicalW=420;shops[1].physicalH=600
card:Fire("OnUpdate",.06);checkLayout("late native resize")
card.physicalH=520;card:Fire("OnUpdate",.06);checkLayout("late Alt card resize")
card.physicalH=420

-- Comparison present before Alt; then change screen size while it stays open.
SetModifiers(true,true)
t:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",1100/.8,960/.8)
GameTooltip_ShowCompareItem(t,true)
A:RefreshAlt(t);drain();card:Fire("OnUpdate",.06);checkLayout("Shift+Alt")
for _,shop in ipairs(shops) do shop:Hide() end
screenW=1400
t:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",800/.8,960/.8)
shops[1].physicalW=260;shops[1].physicalH=450
shops[1]:SetPoint("TOPRIGHT",t,"TOPLEFT",0,-10);shops[1]:Show()
card:Fire("OnUpdate",.06);checkLayout("screen resize")

-- Pinned item-link tooltip uses its own comparison chain as well.
for _,shop in ipairs(shops) do shop:Hide() end
screenW=1920
t=ItemRefTooltip;geometry(t,340,560,.75)
t.shoppingTooltips=shops;t:SetOwner(UIParent,"ANCHOR_PRESERVE")
t:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",600/.75,960/.75)
SetModifiers(false,true);t:SetHyperlink(MOCK_EQUIPPED[3]);t:Show()
GameTooltip_ShowCompareItem(t,false)
A:RefreshAlt(t);drain();card:Fire("OnUpdate",.06);checkLayout("pinned item link")

SetModifiers(false,false);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED","LALT",0)
check(not card:IsShown(),"Alt release left the card visible")
check(not card.scripts.OnUpdate,"hidden card retains a layout polling script")
return n
