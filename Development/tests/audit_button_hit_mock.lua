-- Screen-coordinate dispatch: a test click goes to the highest visible mouse
-- frame, not directly to the desired button's OnClick handler.
AUDIT_HIT_FRAMES={};UIParent.hitRect={0,0,1920,1080};UIParent.visible=true
function UIParent:GetEffectiveScale() return 1 end
function UIParent:GetFrameLevel() return 0 end
function UIParent:GetFrameStrata() return "BACKGROUND" end
local create=CreateFrame
local function fraction(p,low,high)
    if p:find(low,1,true) then return 0 end
    if p:find(high,1,true) then return 1 end
    return .5
end
local function bounds(f)
    if f==UIParent then return unpack(f.hitRect) end
    local p=f.point
    if not p then return 0,0,f.width or 1,f.height or 1 end
    local point,relative,other,x,y=unpack(p)
    if type(relative)~="table" then relative=f.parent or UIParent;other=point;x=0;y=0 end
    local l,b,r,t=bounds(relative);local scale=f:GetEffectiveScale()
    local w,h=(f.width or 1)*scale,(f.height or 1)*scale
    l=l+(r-l)*fraction(other,"LEFT","RIGHT")+(x or 0)*scale-w*fraction(point,"LEFT","RIGHT")
    b=b+(t-b)*fraction(other,"BOTTOM","TOP")+(y or 0)*scale-h*fraction(point,"BOTTOM","TOP")
    if f.clamped then l=math.max(0,math.min(1920-w,l));b=math.max(0,math.min(1080-h,b)) end
    return l,b,l+w,b+h
end
AUDIT_HIT_BOUNDS=bounds
local function decorate(f,kind,parent)
    f.parent=parent or UIParent;f.hitKind=kind;f.hitOrder=#AUDIT_HIT_FRAMES+1
    f.frameLevel=(f.parent.GetFrameLevel and f.parent:GetFrameLevel() or 0)+1
    f.mouseEnabled=kind=="Button";f.clicks={"LeftButtonUp"};f.enabled=true;f.visible=true
    AUDIT_HIT_FRAMES[#AUDIT_HIT_FRAMES+1]=f
    function f:EnableMouse(value) self.mouseEnabled=value;self.mouseExplicit=true end
    function f:RegisterForClicks(...) self.clicks={...};self.clickExplicit=true end
    function f:SetHitRectInsets(...) self.hitInsets={...} end
    function f:Enable() self.enabled=true end
    function f:Disable() self.enabled=false end
    function f:GetPoint() if self.point then return unpack(self.point) end end
    function f:GetWidth() return self.width or 1 end
    function f:GetHeight() return self.height or 1 end
    function f:GetEffectiveScale() return (self.scale or 1)*self.parent:GetEffectiveScale() end
    function f:GetFrameStrata() return self.strata or self.parent:GetFrameStrata() end
    function f:SetScale(s) self.scale=s end
    function f:SetMovable(v) self.movable=v end
    function f:RegisterForDrag(...) self.dragButtons={...} end
    function f:StartMoving() end
    function f:StopMovingOrSizing() end
    function f:GetLeft() local l=bounds(self);return l/self:GetEffectiveScale() end
    function f:GetBottom() local _,b=bounds(self);return b/self:GetEffectiveScale() end
    function f:GetRight() local _,_,r=bounds(self);return r/self:GetEffectiveScale() end
    function f:GetTop() local _,_,_,t=bounds(self);return t/self:GetEffectiveScale() end
    return f
end
CreateFrame=function(kind,name,parent,...) return decorate(create(kind,name,parent,...),kind,parent) end
decorate(CharacterFrame,"Frame",UIParent);CharacterFrame:SetWidth(384);CharacterFrame:SetHeight(512)
CharacterFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",120,-150);CharacterFrame:SetFrameLevel(10);CharacterFrame:SetFrameStrata("HIGH")
PaperDollFrame=CreateFrame("Frame","PaperDollFrame",CharacterFrame);PaperDollFrame:SetWidth(384);PaperDollFrame:SetHeight(512)
PaperDollFrame:SetPoint("TOPLEFT",CharacterFrame,"TOPLEFT",0,0)
CharacterModelFrame=CreateFrame("PlayerModel","CharacterModelFrame",PaperDollFrame)
CharacterModelFrame:SetWidth(237);CharacterModelFrame:SetHeight(217);CharacterModelFrame:SetPoint("TOPLEFT",PaperDollFrame,"TOPLEFT",63,-76)
CharacterModelFrame:EnableMouse(true)
InspectFrame=CreateFrame("Frame","InspectFrame",UIParent);InspectFrame.unit="target";InspectFrame:SetWidth(384);InspectFrame:SetHeight(512)
InspectFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",800,-150);InspectFrame:SetFrameLevel(10);InspectFrame:SetFrameStrata("HIGH")
InspectPaperDollFrame=CreateFrame("Frame","InspectPaperDollFrame",InspectFrame);InspectPaperDollFrame:SetWidth(384);InspectPaperDollFrame:SetHeight(512)
InspectPaperDollFrame:SetPoint("TOPLEFT",InspectFrame,"TOPLEFT",0,0)
InspectModelFrame=CreateFrame("PlayerModel","InspectModelFrame",InspectPaperDollFrame)
InspectModelFrame:SetWidth(237);InspectModelFrame:SetHeight(324);InspectModelFrame:SetPoint("TOPLEFT",InspectPaperDollFrame,"TOPLEFT",63,-76)
InspectModelFrame:EnableMouse(true)
-- The installed WotLK ElvUI skins place their visible backdrop at these insets.
for _,host in ipairs({CharacterFrame,InspectFrame}) do
    local bg=CreateFrame("Frame",nil,host);bg:SetWidth(341);bg:SetHeight(424);bg:SetPoint("TOPLEFT",host,"TOPLEFT",11,-12)
    host.backdrop=bg
    local close=CreateFrame("Button",nil,host);close:SetWidth(20);close:SetHeight(20)
    close:SetPoint("TOPRIGHT",bg,"TOPRIGHT",-4,-4);close:SetFrameLevel(25);host.testClose=close
end
CharacterFrame:Hide();InspectFrame:Hide()
UnitGUID=function(u) return u=="player" and "ButtonPlayer" or "ButtonGuest" end
UnitName=function(u) return u=="player" and "Player" or "Guest" end
UnitClass=function(u) return u=="player" and "Priest" or "Warrior",u=="player" and "PRIEST" or "WARRIOR" end
local strata={BACKGROUND=0,LOW=1,MEDIUM=2,HIGH=3,DIALOG=4,FULLSCREEN=5,FULLSCREEN_DIALOG=6,TOOLTIP=7}
local function visible(f)
    if f==UIParent then return true end
    return f.visible and f.parent and visible(f.parent)
end
function AuditHitTarget(x,y)
    local best,bestStrata,bestLevel,bestOrder
    for _,f in ipairs(AUDIT_HIT_FRAMES) do if f.mouseEnabled and visible(f) then
        local l,b,r,t=bounds(f);local inset=f.hitInsets or {0,0,0,0};local s=f:GetEffectiveScale()
        if x>=l+inset[1]*s and x<=r-inset[2]*s and y>=b+inset[4]*s and y<=t-inset[3]*s then
            local layer=strata[f:GetFrameStrata()] or 0;local level=f:GetFrameLevel();local order=f.hitOrder
            if not best or layer>bestStrata or layer==bestStrata and (level>bestLevel or level==bestLevel and order>bestOrder) then
                best,bestStrata,bestLevel,bestOrder=f,layer,level,order
            end
        end
    end end
    return best
end
function AuditMouseClick(x,y)
    local f=AuditHitTarget(x,y)
    if f and f.enabled and f.hitKind=="Button" then
        for _,event in ipairs(f.clicks) do if event=="LeftButtonUp" then f:Fire("OnClick","LeftButton");break end end
    end
    return f
end
