-- Select only at the native constructor boundary; base retains its semantic kind.
local function MortoizeNativeWidget(gui,kind)
 if gui and gui.GetWidgetVersion and gui:GetWidgetVersion(kind..'-ElvUI')then return kind..'-ElvUI'end
 return kind
end
local _,A=...
local E=ElvUI[1]
local inputs=setmetatable({},{__mode="k"})
local function visible(edit) return not edit.IsVisible or edit:IsVisible() end
local function paint(r,border,color)
    r.painting=true;border:SetBackdropBorderColor(unpack(color));r.painting=nil
end
function A:InputFocus(edit,off)
    local r=inputs[edit];if not r then return end
    local focus=not off and r.owner and r.owner() and visible(edit) and edit.HasFocus and edit:HasFocus()
        and not r.mouseDisabled and not r.keyboardDisabled
    local border=r.border
    if r.active and not focus then paint(r,border,r.rest);r.active=nil;r.rest=nil end
    if not focus or not border or not border.SetBackdropBorderColor then return end
    if not r.active then
        local red,green,blue,alpha=border:GetBackdropBorderColor()
        if red==nil then return end
        r.rest={red,green,blue,alpha or 1};r.active=true
    end
    paint(r,border,{A.uiColors.blue[1],A.uiColors.blue[2],A.uiColors.blue[3],1})
end
function A:SyncInputGeometry(edit,rebase)
    local r=inputs[edit];if not r or r.syncing or not r.owner or not r.owner() then return end;r.syncing=true
    local border=r.border;local parent=edit:GetParent();local host=parent
    if r.viewport then host=r.viewport:GetParent() elseif parent==border then host=border:GetParent() end
    local minimum=(host and host:GetFrameLevel() or 0)+2
    if r.viewport then
        local level=rebase and minimum or math.max(minimum,r.viewport:GetFrameLevel())
        if r.viewport:GetFrameLevel()~=level then r.viewport:SetFrameLevel(level) end
        minimum=level+1
    elseif parent==border then minimum=minimum+1 end
    local level=rebase and minimum or math.max(minimum,edit:GetFrameLevel())
    if border and border~=edit and border~=r.viewport then
        border:EnableMouse(false)
        local behind=r.viewport and r.viewport:GetFrameLevel()-1 or level-1
        if border:GetFrameLevel()~=behind then border:SetFrameLevel(behind) end
    end
    if edit:GetFrameLevel()~=level then edit:SetFrameLevel(level) end
    r.syncing=nil
end
local own=function() return true end
function A:StyleInput(edit,border,viewport,owner)
    if not edit or not edit.HookScript then return end
    edit.gearLensInputStyled=true
    border=border or edit.backdrop or edit
    local r=inputs[edit]
    if not r then r={};inputs[edit]=r end
    if r.border~=border or r.owner~=(owner or own) then self:InputFocus(edit,true) end
    r.border=border;r.viewport=viewport;r.owner=owner or own
    if edit.SetBlinkSpeed then
        if not r.blinkOwned then r.previousBlink=edit.GetBlinkSpeed and edit:GetBlinkSpeed();r.blinkOwned=true end
        edit:SetBlinkSpeed(.5)
    end
    if edit.IsMouseEnabled then r.mouseDisabled=edit:IsMouseEnabled()==false end
    if edit.IsKeyboardEnabled then r.keyboardDisabled=edit:IsKeyboardEnabled()==false end
    if border and border.GetBackdropBorderColor and not r.borderHooks then r.borderHooks=setmetatable({},{__mode="k"}) end
    if r.borderHooks and not r.borderHooks[border] and hooksecurefunc then
        r.borderHooks[border]=true
        hooksecurefunc(border,"SetBackdropBorderColor",function(_,red,green,blue,alpha)
            if r.border==border and r.active and not r.painting then
                if red~=A.uiColors.blue[1] or green~=A.uiColors.blue[2] or blue~=A.uiColors.blue[3] or (alpha or 1)~=1 then
                    r.rest={red,green,blue,alpha or 1}
                end
                A:InputFocus(edit)
            end
        end)
    end
    if not r.hooked then
        r.hooked=true
        edit:HookScript("OnEditFocusGained",function() A:SyncInputGeometry(edit);A:InputFocus(edit) end)
        edit:HookScript("OnEditFocusLost",function() A:InputFocus(edit,true) end)
        edit:HookScript("OnHide",function() if r.owner and r.owner() then edit:ClearFocus() end;A:InputFocus(edit,true) end)
        edit:HookScript("OnShow",function() A:SyncInputGeometry(edit);A:InputFocus(edit) end)
        if hooksecurefunc then
            for _,method in ipairs({"EnableMouse","EnableKeyboard"}) do local key=method
                hooksecurefunc(edit,key,function(_,enabled)
                    if key=="EnableMouse" then r.mouseDisabled=not enabled else r.keyboardDisabled=not enabled end
                    if not enabled and r.owner and r.owner() then edit:ClearFocus() end
                    A:InputFocus(edit)
                end)
            end
            hooksecurefunc(edit,"SetFrameLevel",function() A:SyncInputGeometry(edit) end)
            hooksecurefunc(edit,"SetParent",function() A:SyncInputGeometry(edit,true) end)
        end
    end
    self:SyncInputGeometry(edit);self:InputFocus(edit)
end
function A:ReleaseInput(edit,clear)
    local r=inputs[edit];if not r then return end
    self:InputFocus(edit,true);r.owner=nil
    if clear then edit:ClearFocus() end
    if r.blinkOwned and r.previousBlink~=nil and edit.SetBlinkSpeed then edit:SetBlinkSpeed(r.previousBlink) end
    r.blinkOwned=nil;r.previousBlink=nil
end
function A:InputControl()
    local gui=LibStub and LibStub("AceGUI-3.0",true)
    if not gui or not gui.RegisterWidgetType then return end
    local kind="GearLensInput"
    if not gui:GetWidgetVersion(kind) then
        gui:RegisterWidgetType(kind,function()
            local w=gui:Create(MortoizeNativeWidget(gui,"EditBox"));w.type=kind
            local edit=w.editbox;local acquire,release,disable,parent=w.OnAcquire,w.OnRelease,w.SetDisabled,w.SetParent
            local owner=function() return w.gearLensLease and not w.gearLensDisabled end
            w.OnAcquire=function(self)
                acquire(self);self.gearLensLease=true;self.gearLensDisabled=false
                A:StyleEditBox(edit);A:StyleInput(edit,nil,nil,owner)
            end
            w.OnRelease=function(self)
                A:ReleaseInput(edit,true);self.gearLensLease=false;if release then release(self) end
            end
            w.SetDisabled=function(self,value,...)
                self.gearLensDisabled=not not value;disable(self,value,...)
                if value then edit:ClearFocus() end;A:InputFocus(edit,value)
            end
            w.SetParent=function(self,value) parent(self,value);A:SyncInputGeometry(edit,true) end
            return w
        end,1)
    end
    return kind
end
function A:StyleInputOptions(node)
    if node.type=="input" and not node.dialogControl and not node.control then node.dialogControl=self:InputControl() end
    for _,child in pairs(node.args or {}) do self:StyleInputOptions(child) end
end
function A:OwnNudgeInput()
    local window=ElvUIMoverNudgeWindow;local child=window and window.child
    for _,r in pairs(self.uiPositions or {}) do if child and child==r.anchor.mover then return true end end
    return false
end
function A:RefreshMoverInputFocus()
    local window=ElvUIMoverNudgeWindow;if not window then return end
    self.nudgeOwner=self.nudgeOwner or function() return A:OwnNudgeInput() end
    for _,edit in pairs({window.xOffset,window.yOffset}) do
        if self:OwnNudgeInput() then self:StyleInput(edit,nil,nil,self.nudgeOwner)
        elseif inputs[edit] and inputs[edit].owner==self.nudgeOwner then self:ReleaseInput(edit) end
    end
end
function A:InitMoverInputFocus()
    if self.nudgeHooks or not hooksecurefunc or not E.AssignFrameToNudge or not E.CreateMoverPopup then return end
    self.nudgeHooks=true
    hooksecurefunc(E,"AssignFrameToNudge",function() A:RefreshMoverInputFocus() end)
    hooksecurefunc(E,"CreateMoverPopup",function() A:RefreshMoverInputFocus() end)
end
