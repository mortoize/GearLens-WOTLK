local _,A=...
-- FrameXML's escape list contains GLOBAL FRAME NAMES, never SavedVariables.
-- ElvUI_GearLensTalents is the account database and must not name a frame.
function A:CleanLegacyEscapeFrame()
    for i=#UISpecialFrames,1,-1 do
        if UISpecialFrames[i]=="ElvUI_GearLensTalents" then table.remove(UISpecialFrames,i) end
    end
end
function A:RegisterEscapeFrame(frame)
    local name=frame and frame.GetName and frame:GetName()
    if type(name)~="string" or _G[name]~=frame or type(frame.IsShown)~="function" or type(frame.Hide)~="function" then return false end
    self:CleanLegacyEscapeFrame()
    for _,value in ipairs(UISpecialFrames) do if value==name then return true end end
    UISpecialFrames[#UISpecialFrames+1]=name;return true
end
A:CleanLegacyEscapeFrame()
