-- Route only this addon's ElvUI pages through the optional owned adapter.
local function MortoizeSelectGroup(dialog, app, ...)
 local engine = ElvUI and ElvUI[1]
 if app == 'ElvUI' and engine and engine.Mortoize and type(engine.Mortoize.SelectOptionsPath) == 'function' and type(engine.MortoizeOpenOptions) == 'function' then
  return engine:MortoizeOpenOptions({...})
 end
 return dialog:SelectGroup(app, ...)
end
-- End owned options route adapter.
local _,A=...
local E=ElvUI and ElvUI[1]
-- GearLens help belongs to its ElvUI options page. Leave another addon's
-- legacy E.MortoizeHelp implementation alone.
function A:OpenElvUIHelp()
    if InCombatLockdown and InCombatLockdown() then
        self.pendingHelp=true
        if not self.helpEvent then
            self.helpEvent=CreateFrame("Frame");self.helpEvent:RegisterEvent("PLAYER_REGEN_ENABLED")
            self.helpEvent:SetScript("OnEvent",function()
                if A.pendingHelp then A.pendingHelp=nil;A:OpenElvUIHelp() end
            end)
        end
        return false
    end
    local dialog=E.Libs and E.Libs.AceConfigDialog
    -- MortoizeOpenOptions loads ElvUI_Options on demand. Repeating /glhelp must
    -- select the page, never toggle an already open options window closed.
    if not (dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI) then
        if E.MortoizeOpenOptions then E:MortoizeOpenOptions() end
    end
    self:InsertOptions()
    dialog=E.Libs and E.Libs.AceConfigDialog
    if dialog and dialog.SelectGroup then
        MortoizeSelectGroup(dialog, "ElvUI","gearLens","offlineHelp",self.HelpTopic());return true
    end
    return false
end
