-- Narrow 3.3.5 UI mock: it deliberately offers no modern WoW APIs.
_G=_G or _ENV
-- FrameXML creates the native registry before addon loading.
StaticPopupDialogs={}
UISpecialFrames={}
UIParent={}
RAID_CLASS_COLORS={PRIEST={r=1,g=1,b=1},WARRIOR={r=0.78,g=0.61,b=0.43}}
LOCALIZED_CLASS_NAMES_MALE={PRIEST="Priest",WARRIOR="Warrior",SHAMAN="Shaman"}
local shift,alt=false,false
function SetModifiers(s,a) shift=s;alt=a end
function IsShiftKeyDown() return shift end
function IsAltKeyDown() return alt end
function GetScreenWidth() return 1920 end
function UnitClass() return "Priest","PRIEST" end
function UnitLevel() return 80 end
function UnitFactionGroup() return "Horde" end
function GetSpellInfo(id) return "Profession"..id end
function GetNumSkillLines() return 0 end
function GetNumTalents() return 0 end
MOCK_EQUIPPED={}
MOCK_NAMES={}
function GetInventoryItemLink(_,slot) return MOCK_EQUIPPED[slot] end
function GetItemInfo(link)
    local id=tonumber((link or ""):match("item:(%d+)"))
    return MOCK_NAMES[id] or (link or ""):match("%[([^%]]+)%]")
end
local function region()
    return {SetText=function(s,x) s.text=x end,GetText=function(s) return s.text end,
        Show=function(s) s.visible=true end,Hide=function(s) s.visible=false end,IsShown=function(s) return s.visible==true end,
        SetFont=function(s,...) s.font={...} end,SetPoint=function() end,ClearAllPoints=function(s) s.point=nil end,
        SetHeight=function(s,h) s.height=h end,SetWidth=function(s,w) s.width=w end,
        SetJustifyH=function() end,SetWordWrap=function() end,GetFont=function() return "InheritedFont",12,"OUTLINE" end}
end
GameTooltipText=region()
local Frame={}
function Frame:GetName() return self.nativeName or self.name end
function Frame:HookScript(name,fn)
    self.hooks[name]=self.hooks[name] or {};table.insert(self.hooks[name],fn)
end
function Frame:SetScript(name,fn) self.scripts[name]=fn end
function Frame:Fire(name,...)
    if self.scripts[name] then self.scripts[name](self,...) end
    for _,fn in ipairs(self.hooks[name] or {}) do fn(self,...) end
end
function Frame:RegisterEvent(e) self.events[e]=true end
function Frame:IsShown() return self.visible end
function Frame:Show() if not self.visible then self.visible=true;self:Fire("OnShow") end end
function Frame:Hide() self.visible=false;self:Fire("OnHide") end
function Frame:NumLines() return self.count end
function Frame:AddLine(text)
    self.count=self.count+1
    local n=self.name.."TextLeft"..self.count
    _G[n]=_G[n] or region();_G[n]:SetText(text);_G[n]:Show()
    local r=_G[self.name.."TextRight"..self.count];if r then r:SetText(nil);r:Hide() end
end
function Frame:AddDoubleLine(l,r)
    self:AddLine(l)
    local n=self.name.."TextRight"..self.count
    _G[n]=_G[n] or region();_G[n]:SetText(r);_G[n]:Show()
end
function Frame:ClearLines()
    for i=1,self.count do
        _G[self.name.."TextLeft"..i]:SetText(nil)
        local right=_G[self.name.."TextRight"..i];if right then right:SetText(nil) end
    end
    self.count=0;self.link=nil;self.unit=nil;self:Fire("OnTooltipCleared")
end
function Frame:GetItem() return GetItemInfo(self.link),self.link end
function Frame:GetUnit() return self.unit and UnitName(self.unit),self.unit end
function Frame:SetUnit(unit)
    self:ClearLines();self.unit=unit;self:AddLine(UnitName(unit) or unit)
    self:Fire("OnTooltipSetUnit")
end
function Frame:SetHyperlink(link)
    self:ClearLines();self.link=link;self:AddLine(GetItemInfo(link) or "Unknown")
    self:Fire("OnTooltipSetItem")
end
function Frame:SetHyperlinkCompareItem(link,index,_,parent)
    self:ClearLines();self.link=link
    if self.nativeLink then self.link=self.nativeLink end
    if not self.nativeTitle then return false end
    self:AddLine("Currently Equipped");self:AddLine(self.nativeTitle)
    return true
end
function Frame:SetInventoryItem(unit,slot) self:SetHyperlink(GetInventoryItemLink(unit,slot)) end
function Frame:SetOwner(owner,anchor) self.owner=owner;self.anchor=anchor end
function Frame:GetOwner() return self.owner end
function Frame:GetParent() return self.parent end
function Frame:GetID() return self.id or 0 end
function Frame:SetID(id) self.id=id end
function Frame:ClearAllPoints() self.point=nil end
function Frame:SetPoint(...) self.point={...} end
function Frame:SetTemplate(value) self.template=value end
function Frame:SetFont(...) self.font={...} end
function Frame:SetFrameStrata(value) self.strata=value end
function Frame:GetFrameLevel() return self.frameLevel or 1 end
function Frame:SetFrameLevel(value) self.frameLevel=value end
function Frame:SetClampedToScreen(value) self.clamped=value end
function Frame:SetWidth(v) self.width=v end
function Frame:SetHeight(v) self.height=v end
function Frame:SetSize(w,h) self.width=w;self.height=h end
function Frame:GetWidth() return self.width or 300 end
function Frame:GetHeight() return self.height or 400 end
function Frame:GetPoint() if self.point then return unpack(self.point) end end
function Frame:SetScale(v) self.scale=v end
function Frame:GetScale() return self.scale or 1 end
function Frame:GetEffectiveScale() return self:GetScale()*(self.parent and self.parent.GetEffectiveScale and self.parent:GetEffectiveScale() or 1) end
function Frame:GetFrameStrata() return self.strata or "MEDIUM" end
function Frame:SetScrollChild(child) self.scrollChild=child end
function Frame:SetVerticalScroll(value) self.verticalScroll=value end
function Frame:GetVerticalScroll() return self.verticalScroll or 0 end
function Frame:UpdateScrollChildRect() self.scrollRectUpdated=true end
function Frame:EnableMouse(value) self.mouseEnabled=value end
function Frame:IsMouseEnabled() return self.mouseEnabled~=false end
function Frame:EnableKeyboard(value) self.keyboardEnabled=value end
function Frame:IsKeyboardEnabled() return self.keyboardEnabled~=false end
function Frame:IsVisible() return self:IsShown() and (not self.parent or not self.parent.IsVisible or self.parent:IsVisible()) end
function Frame:RegisterForDrag(...) self.dragButtons={...} end
function Frame:RegisterForClicks(...) self.clickButtons={...} end
function Frame:SetMovable(value) self.movable=value end
function Frame:SetAllPoints(frame) self.allPoints=frame or self.parent end
function Frame:SetBackdropBorderColor(...) self.borderColor={...} end
function Frame:GetBackdropBorderColor() return unpack(self.borderColor or {.2,.2,.2,1}) end
function Frame:SetAlpha(value) self.alpha=value end
function Frame:GetAlpha() return self.alpha or 1 end
function Frame:SetBlinkSpeed(value) self.blinkSpeed=value end
function Frame:GetBlinkSpeed() return self.blinkSpeed or .5 end
function Frame:SetFocus()
    if MOCK_FOCUS==self then return end
    if MOCK_FOCUS then MOCK_FOCUS:ClearFocus() end
    MOCK_FOCUS=self;self:Fire("OnEditFocusGained")
end
function Frame:ClearFocus() if MOCK_FOCUS==self then MOCK_FOCUS=nil;self:Fire("OnEditFocusLost") end end
function Frame:HasFocus() return MOCK_FOCUS==self end
function Frame:CreateFontString()
    local r=region();self.regions=self.regions or {};self.regions[#self.regions+1]=r;return r
end
function Frame:StripTextures()
    for _,r in ipairs(self.regions or {}) do r:Hide() end
end
function Frame:GetRight() return 1100 end
function CreateFrame(kind,name,parent,template)
    local f=setmetatable({nativeName=name or "Anonymous",name=name or "Anonymous",parent=parent,hooks={},scripts={},events={},count=0,visible=false},{__index=Frame})
    if name then _G[name]=f end
    if template=="UIPanelScrollFrameTemplate" then f.ScrollBar=CreateFrame("Slider",name and name.."ScrollBar",f) end
    return f
end
setmetatable(UIParent,{__index=Frame});UIParent.width=1920;UIParent.height=1080;UIParent.visible=true
function hooksecurefunc(object,method,fn)
    if type(object)=="string" then fn=method;method=object;object=_G end
    local original=object[method]
    object[method]=function(self,...)
        local result=original(self,...);fn(self,...);return result
    end
end
function NotifyInspect(unit) MOCK_INSPECT_REQUEST=unit end
function GameTooltip_ShowCompareItem() end
GameTooltip=CreateFrame("GameTooltip","GameTooltip")
ItemRefTooltip=CreateFrame("GameTooltip","ItemRefTooltip")
ShoppingTooltip1=CreateFrame("GameTooltip","ShoppingTooltip1")
ShoppingTooltip2=CreateFrame("GameTooltip","ShoppingTooltip2")
GameTooltip.shoppingTooltips={ShoppingTooltip1,ShoppingTooltip2}
CharacterFrame=CreateFrame("Frame","CharacterFrame")
local E={db={},Options={args={}}}
function E:UpdateAll() end
function E:NewModule(name)
    local module={name=name};function module:GetName() return self.name end
    return module
end
function E:RegisterModule(_,fn) fn() end
MOCK_PLUGINS={}
function LibStub(name,silent)
    if name=="LibElvUIPlugin-1.0" then return {RegisterPlugin=function(_,addon,callback) MOCK_PLUGINS[addon]=callback end} end
end
ElvUI={E,{}, {}, {}}
function TooltipText(t)
    local lines={}
    for i=1,t:NumLines() do lines[#lines+1]=_G[t:GetName().."TextLeft"..i]:GetText() or "" end
    return table.concat(lines,"\n")
end
