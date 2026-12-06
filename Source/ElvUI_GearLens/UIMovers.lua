local _,A=...
local E=ElvUI[1]
local records={};A.uiPositions=records
local function combat() return InCombatLockdown and InCombatLockdown() end
function A:UIScale(frame)
    if frame.GetEffectiveScale and UIParent.GetEffectiveScale then return frame:GetEffectiveScale()/UIParent:GetEffectiveScale() end
    local scale=1
    while frame and frame~=UIParent do scale=scale*(frame.GetScale and frame:GetScale() or 1);frame=frame:GetParent() end
    return scale
end
function A:UIRect(frame,depth)
    if frame==UIParent then return 0,0,UIParent:GetWidth(),UIParent:GetHeight() end
    depth=(depth or 0)+1
    local scale=self:UIScale(frame);local w,h=frame:GetWidth()*scale,frame:GetHeight()*scale
    if frame.GetLeft and frame.GetTop then
        local x,top=frame:GetLeft(),frame:GetTop()
        if x and top then return x*scale,UIParent:GetHeight()-top*scale,w,h end
    end
    if depth>12 then return 0,0,w,h end
    local point,relative,anchor,x,y=frame:GetPoint()
    if type(relative)=="number" then x,y=relative,anchor;relative=frame:GetParent();anchor=point end
    if type(relative)=="string" then relative=_G[relative] end
    relative=relative or UIParent;anchor=anchor or point or "CENTER"
    local rx,ry,rw,rh=self:UIRect(relative,depth)
    local function fraction(p)
        p=p or "CENTER"
        return p:find("LEFT",1,true) and 0 or p:find("RIGHT",1,true) and 1 or .5,
            p:find("TOP",1,true) and 0 or p:find("BOTTOM",1,true) and 1 or .5
    end
    local ax,ay=fraction(anchor);local fx,fy=fraction(point)
    return rx+rw*ax+(x or 0)*scale-w*fx,ry+rh*ay-(y or 0)*scale-h*fy,w,h
end
function A:PositionDisabled(key)
    return key=="launcher" and self:LauncherDocked() or key=="audit" and self.auditOwner~=nil
end
function A:UpdatePositionEnabled(key)
    if combat() then self.pendingUIPositions=true;return end
    local r=records[key];if not r or not r.anchor.mover then return end
    if self:PositionDisabled(key) then
        if E.CreatedMovers and E.CreatedMovers[r.name] and E.DisableMover then E:DisableMover(r.name) end
    elseif E.DisabledMovers and E.DisabledMovers[r.name] and E.EnableMover then E:EnableMover(r.name) end
end
function A:RegisterPosition(r)
    if r.anchor.mover or combat() or not E.initialized or not E.CreateMover then return end
    local category="GEARLENS_"..r.key:upper()
    if E.ConfigModeLayouts and E.ConfigModeLocalizedStrings then
        local found;for _,v in ipairs(E.ConfigModeLayouts) do if v==category then found=true end end
        if not found then E.ConfigModeLayouts[#E.ConfigModeLayouts+1]=category end
        E.ConfigModeLocalizedStrings[category]=r.label
    end
    E:CreateMover(r.anchor,r.name,r.label,true,nil,nil,"ALL,GENERAL,GEARLENS,"..category,
        function() return A:PositionDisabled(r.key) end,"gearLens,layout")
    local mover=r.anchor.mover;if not mover then return end
    mover:HookScript("OnShow",function()
        if A:PositionDisabled(r.key) then mover:Hide();return end
        mover:SetFrameStrata("FULLSCREEN");r.oldStrata=r.target:GetFrameStrata();r.target:SetFrameStrata("MEDIUM")
        if A.WakeWorkspace then A:WakeWorkspace() end
    end)
    mover:HookScript("OnHide",function()
        mover:SetFrameStrata("DIALOG")
        if r.oldStrata then r.target:SetFrameStrata(r.oldStrata);r.oldStrata=nil end
        if A.UpdateWorkspaceDriver then A:UpdateWorkspaceDriver() end
    end)
    self:UpdatePositionEnabled(r.key)
end
function A:EnsurePosition(key,target)
    local r=records[key]
    if not r then
        local anchor=CreateFrame("Frame","MortoizeGearLensPosition_"..key,UIParent)
        anchor:EnableMouse(false);anchor:SetClampedToScreen(true)
        local s=self:UIScale(target);anchor:SetSize(target:GetWidth()*s,target:GetHeight()*s)
        local x,y=self:UIRect(target);anchor:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
        r={key=key,target=target,anchor=anchor,name="MortoizeGearLens_"..key.."Mover",
            label="GearLens · "..A.Translate(key=="audit" and "Enhancement plan" or "Launcher",key=="audit" and "Felszerelési terv" or "Gyorsgomb")}
        records[key]=r
    end
    self:RegisterPosition(r);return r
end
function A:BindPosition(key)
    local r=records[key];if not r or self:PositionDisabled(key) or combat() then return end
    self:RegisterPosition(r);self:UpdatePositionEnabled(key)
    local scale=self:UIScale(r.target);local w,h=r.target:GetWidth()*scale,r.target:GetHeight()*scale
    if r.anchor:GetWidth()~=w or r.anchor:GetHeight()~=h then
        r.anchor.dirtyWidth=w;r.anchor.dirtyHeight=h;r.anchor:SetSize(w,h)
        if r.anchor.mover then r.anchor.mover:SetSize(w,h) end
    end
    r.target:ClearAllPoints();r.target:SetPoint("TOPLEFT",r.anchor,"TOPLEFT",0,0)
end
function A:MovePosition(key)
    if combat() then return end
    if key=="audit" and self.auditOwner then self:SetAuditAttached(false) end
    local r=records[key];if not r then return end;self:RegisterPosition(r)
    if not r.anchor.mover or self:PositionDisabled(key) then return end
    if E.ToggleMoveMode then E:ToggleMoveMode("GEARLENS_"..key:upper()) end
end
function A:BeginPositionDrag(key)
    local r=records[key]
    if combat() or not r or self:PositionDisabled(key) then return end
    self:RegisterPosition(r)
    local mover=r.anchor.mover;if not mover then return end
    if not ElvUIMoverNudgeWindow and E.CreateMoverPopup then E:CreateMoverPopup() end
    if not ElvUIMoverNudgeWindow then return end
    local fn=mover:GetScript("OnDragStart")
    if fn then if E.AssignFrameToNudge then E.AssignFrameToNudge(mover) end;fn(mover);r.dragging=true;if self.WakeWorkspace then self:WakeWorkspace() end;return true end
end
function A:EndPositionDrag(key)
    local r=records[key];if not r or not r.dragging then return end
    if combat() then r.pendingStop=true;return end
    local fn=r.anchor.mover:GetScript("OnDragStop");if fn then fn(r.anchor.mover) end
    r.dragging=nil;r.pendingStop=nil
    if self.UpdateWorkspaceDriver then self:UpdateWorkspaceDriver() end
end
function A:InitUIPositions()
    self:InitMoverInputFocus()
    if E.SetMoversPositions and not self.uiProfileHook then
        self.uiProfileHook=true
        hooksecurefunc(E,"SetMoversPositions",function()
            if combat() then A.pendingUIPositions=true;return end
            for key in pairs(records) do A:BindPosition(key) end
            if A.LayoutAuditWorkspace then A:LayoutAuditWorkspace() end
        end)
    end
end
