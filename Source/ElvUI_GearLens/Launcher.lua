-- Route only this addon's ElvUI pages through the optional owned adapter.
local function MortoizeSelectGroup(dialog, app, ...)
 local engine = ElvUI and ElvUI[1]
 if app == 'ElvUI' and engine and engine.Mortoize and type(engine.Mortoize.SelectOptionsPath) == 'function' and type(engine.MortoizeOpenOptions) == 'function' then
  return engine:MortoizeOpenOptions({...})
 end
 return dialog:SelectGroup(app, ...)
end
-- End owned options route adapter.
local function __m(value) local L=_G["ElvUI_GearLens_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI[1]
local gestures={
    {"LeftButton",nil,"Enhancement plan","Felszerelési terv","self"},
    {"RightButton",nil,"Talents and glyphs","Talentek és glyphek","talents"},
    {"MiddleButton",nil,"Group audit","Csoportaudit","group"},
    {"LeftButton","SHIFT","Group audit","Csoportaudit","group"},
    {"LeftButton","CTRL","Help","Súgó","help"},
    {"LeftButton","ALT","ElvUI layout","ElvUI elrendezés","options"},
}
function A:LauncherDocked()
    local b=self.launcher;if not b then return false end
    local dock=MortoizeCarboniteRevisited and MortoizeCarboniteRevisited.MinimapDock
    if dock and dock.enabled and dock.items[b] then return true end
    local parent=b:GetParent();return parent and parent~=Minimap and parent~=UIParent or false
end
function A:OpenLayoutOptions()
    if InCombatLockdown and InCombatLockdown() then self.pendingLayoutOptions=true;return end
    self:InsertOptions()
    local dialog=E.Libs and E.Libs.AceConfigDialog
    if not dialog or not E.Options or not E.Options.args.gearLens then return end
    if not dialog.OpenFrames or not dialog.OpenFrames.ElvUI then E:MortoizeOpenOptions() end
    MortoizeSelectGroup(dialog, "ElvUI","gearLens","layout")
end
function A:LauncherClick(button)
    local shift=IsShiftKeyDown and IsShiftKeyDown();local ctrl=IsControlKeyDown and IsControlKeyDown();local alt=IsAltKeyDown and IsAltKeyDown()
    if (shift and 1 or 0)+(ctrl and 1 or 0)+(alt and 1 or 0)>1 then return end
    local modifier=shift and "SHIFT" or ctrl and "CTRL" or alt and "ALT" or nil
    for _,g in ipairs(gestures) do if g[1]==button and g[2]==modifier then
        if g[5]=="self" then self:ToggleOwnAudit()
        elseif g[5]=="group" then self:ToggleGroupAudit()
        elseif g[5]=="talents" then self.Talents:Toggle()
        elseif g[5]=="help" then self.OpenHelp()
        else self:OpenLayoutOptions() end
        return
    end end
end
function A:LauncherTooltip(button)
    GameTooltip:SetOwner(button,"ANCHOR_LEFT");GameTooltip:SetText(__m("|cff76b8e7Mortoize's|r |cffd7b56dGearLens|r · v")..(self.version or ""),215/255,181/255,109/255)
    local names={LeftButton=A.Translate("Left click","Bal kattintás"),RightButton=A.Translate("Right click","Jobb kattintás"),MiddleButton=A.Translate("Middle click","Középső kattintás")}
    for _,g in ipairs(gestures) do GameTooltip:AddLine((g[2] and g[2].." + " or "")..names[g[1]].." · "..A.Translate(g[3],g[4]),.85,.85,.85) end
    GameTooltip:AddLine(A.Translate(self:LauncherDocked() and "Position owned by the button dock." or "Position: ElvUI movers or drag.",
        self:LauncherDocked() and "A helyzetét a gombgyűjtő kezeli." or "Pozíció: ElvUI mozgató vagy húzás."),unpack(self.uiColors.blue))
    GameTooltip:Show()
end
function A:SyncLauncherPosition()
    local b=self.launcher;if not b or InCombatLockdown and InCombatLockdown() then return end
    local docked=self:LauncherDocked()
    if self.launcherDockState~=docked then
        self.launcherDockState=docked
        if not docked then self:BindPosition("launcher") end
        self:UpdatePositionEnabled("launcher")
    end
    if self:Settings().ui.launcherEnabled==false then
        if not b.IsShown or b:IsShown() then b:Hide() end
    elseif not b.IsShown or not b:IsShown() then b:Show() end
end
function A:HookLauncherDock()
    local dock=MortoizeCarboniteRevisited and MortoizeCarboniteRevisited.MinimapDock
    if not dock or not hooksecurefunc or self.launcherDockHook==dock then return end
    self.launcherDockHook=dock
    if dock.RegisterButton then hooksecurefunc(dock,"RegisterButton",function(_,frame)
        if frame==A.launcher then A:SyncLauncherPosition() end
    end) end
    if dock.Release then hooksecurefunc(dock,"Release",function(_,item)
        if item and item.frame==A.launcher then A:SyncLauncherPosition() end
    end) end
end
function A:InitializeLauncher()
    if self.launcher or not Minimap then return end
    local b=CreateFrame("Button","MortoizeGearLens_Minimap",Minimap);self.launcher=b
    b:SetSize(32,32);b:SetFrameStrata("MEDIUM");b:SetFrameLevel(Minimap:GetFrameLevel()+8);b:EnableMouse(true)
    b:SetPoint("CENTER",Minimap,"CENTER",-70,-50)
    local texture="Interface\\AddOns\\ElvUI_GearLens\\Textures\\launcher.tga"
    local icon=b:CreateTexture(nil,"ARTWORK");icon:SetAllPoints();icon:SetTexture(texture);b.icon=icon
    local highlight=b:CreateTexture(nil,"HIGHLIGHT");highlight:SetAllPoints();highlight:SetTexture(texture);highlight:SetAlpha(.2)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp");b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick",function(_,key) if not b.suppressUntil or GetTime()>=b.suppressUntil then A:LauncherClick(key) end end)
    b:SetScript("OnEnter",function() A:LauncherTooltip(b) end);b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart",function() if A:BeginPositionDrag("launcher") then b.suppressUntil=math.huge end end)
    b:SetScript("OnDragStop",function() A:EndPositionDrag("launcher");b.suppressUntil=GetTime()+.15 end)
    self:EnsurePosition("launcher",b);self:BindPosition("launcher");self:SyncLauncherPosition()
    if hooksecurefunc then hooksecurefunc(b,"SetParent",function() A:SyncLauncherPosition() end) end
    self:HookLauncherDock()
end
