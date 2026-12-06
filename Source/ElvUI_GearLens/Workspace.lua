local _,A=...
local E=ElvUI[1]
local function combat() return InCombatLockdown and InCombatLockdown() end
local function point(frame,owner,x,y,w,h)
    frame:ClearAllPoints();frame:SetPoint("TOPLEFT",owner,"TOPLEFT",x,y)
    if w then frame:SetWidth(w) end;if h then frame:SetHeight(h) end
end
function A:LayoutAuditPanel()
    local f=self.panel;if not f or combat() then return end
    local font=E.db and E.db.general and E.db.general.fontSize or 11
    local sw=UIParent.GetWidth and UIParent:GetWidth() or GetScreenWidth()
    local sh=UIParent.GetHeight and UIParent:GetHeight() or 768
    local width=math.min(640,math.max(320,sw-24));local rh=math.max(22,font+10)
    local top=140+math.max(0,font-11)*3;local height=math.min(top+17*rh+34,sh-24)
    height=math.max(210,height)
    local signature=table.concat({width,height,rh,top},":");if f.layoutSignature==signature then return end
    f.layoutSignature=signature;f:SetWidth(width);f:SetHeight(height);f:SetScale(1)
    f.header:SetWidth(width);f.title:SetWidth(math.max(80,width-330))
    point(f.attach,f.header,width-202,-6,86);point(f.move,f.header,width-112,-6,70);point(f.close,f.header,width-36,-6,24)
    point(f.character,f,12,-40,width-208);f.character.text:SetWidth(width-238)
    point(f.character.arrow,f.character,width-226,-5,14)
    point(f.state,f,width-190,-46,76);point(f.replan,f,width-108,-40,96)
    point(f.caps,f,12,-74,width-24,font+8);point(f.progressText,f,12,-96-math.max(0,font-11),width-24,font+8)
    point(f.progressHint,f,12,-70,width-24,top-82)
    local rowWidth=width-44;local itemWidth=math.floor(rowWidth*.335)
    local gemWidth=math.floor(rowWidth*.087);local enchantX=itemWidth+gemWidth*4
    local stateX=rowWidth-28;local enchantWidth=stateX-enchantX-3
    point(f.headings[1],f,12,-top+20,itemWidth)
    for i=1,4 do point(f.headings[i+1],f,12+itemWidth+(i-1)*gemWidth,-top+20,gemWidth-2) end
    point(f.headings[6],f,12+enchantX,-top+20,enchantWidth)
    point(f.headings[7],f,12+stateX,-top+20,28)
    local vh=math.max(40,height-top-34)
    point(f.viewport,f,12,-top,rowWidth,vh);f.rowBody:SetWidth(rowWidth);f.rowBody:SetHeight(17*rh)
    for i,row in ipairs(f.rows) do
        point(row,f.rowBody,0,-(i-1)*rh,rowWidth,rh)
        local slotWidth=math.min(72,math.floor(itemWidth*.38))
        point(row.slotText,row,3,-4,slotWidth-3,rh-6);point(row.name,row,slotWidth,-4,itemWidth-slotWidth-3,rh-6)
        point(row.itemHint,row,0,0,itemWidth-2,rh)
        for index,cell in ipairs(row.gems) do
            point(cell,row,itemWidth+(index-1)*gemWidth,0,gemWidth-2,rh);cell.text:SetWidth(gemWidth-6);cell.text:SetHeight(rh-6)
        end
        point(row.enchant,row,enchantX,0,enchantWidth,rh);row.enchant.text:SetWidth(enchantWidth-4);row.enchant.text:SetHeight(rh-6)
        point(row.state,row,stateX,-4,28,rh-6)
    end
    point(f.footer,f,12,-height+24,width-24,font+7)
    f.roster:SetWidth(math.min(420,width-24));f.roster:SetClampedToScreen(true)
    for i,row in ipairs(f.roster.rows) do point(row,f.roster,5,-5-(i-1)*23,f.roster:GetWidth()-10);row.text:SetWidth(f.roster:GetWidth()-20) end
    if f.viewport.UpdateScrollChildRect then f.viewport:UpdateScrollChildRect() end
    if self.uiPositions.audit and not self.auditOwner then self:BindPosition("audit") end
end
function A:QueueAudit(kind,guid)
    if not combat() then return false end
    self.pendingAudit={kind=kind,guid=guid};return true
end
function A:HookWorkspaceHost(host)
    if not host or host.gearLensWorkspaceHook then return end
    host.gearLensWorkspaceHook=true
    host:HookScript("OnHide",function()
        if A.pendingAudit and ((host==CharacterFrame and A.pendingAudit.kind=="self") or (host==InspectFrame and A.pendingAudit.kind=="inspect")) then A.pendingAudit=nil end
        if A.auditOwner and A.auditOwner.frame==host and A.panel then A.panel:Hide() end
    end)
    if host==CharacterFrame and PaperDollFrame then PaperDollFrame:HookScript("OnHide",function()
        if A.auditOwner and A.auditOwner.kind=="self" then A.panel:Hide() end
    end) end
    if host==InspectFrame and InspectPaperDollFrame then InspectPaperDollFrame:HookScript("OnHide",function()
        if A.auditOwner and A.auditOwner.kind=="inspect" then A.panel:Hide() end
    end) end
end
function A:RefreshAuditOwner()
    local owner=self.auditOwner;if not owner then return true end
    if not owner.frame:IsShown() then self.panel:Hide();return false end
    if owner.kind=="inspect" then
        local unit=owner.frame.unit;local guid=unit and UnitGUID(unit)
        if not guid then self.panel:Hide();return false end
        if guid~=owner.guid then
            owner.guid=guid;self.panelMember=guid;self.panelDetails=nil
            self.panelInspection={guid=guid,name=UnitName(unit) or guid,context=self:InspectContext(unit)}
            self.panel.context=nil
        end
    end
    return true
end
function A:PresentAudit(host,kind,guid)
    local f=self.panel;if not f then return end
    f.workspaceSignature=nil
    if host and self:Settings().ui.attached~=false and host:IsShown() then
        self.auditOwner={frame=host,kind=kind,guid=guid};self:HookWorkspaceHost(host)
        self:UpdatePositionEnabled("audit");self:LayoutAuditWorkspace()
    else self.auditOwner=nil;self:BindPosition("audit") end
    self:RefreshAuditButtons()
end
function A:RefreshAuditButtons()
    local f=self.panel;if not f then return end
    f.attach.text:SetText(A.Translate(self.auditOwner and "Attached" or "Detached",self.auditOwner and "Csatolt" or "Önálló"))
    self:MarkSelected(f.attach,self.auditOwner~=nil)
end
function A:SetAuditAttached(value)
    if combat() then self.pendingAttach=value and "attach" or "detach";return end
    self:Settings().ui.attached=value
    if not self.panel or not self.panel:IsShown() then return end
    if not value then self:PresentAudit()
    elseif self.panelInspection and self.panelMember==self.panelInspection.guid and InspectFrame and InspectFrame:IsShown() and InspectFrame.unit and
        UnitGUID(InspectFrame.unit)==self.panelInspection.guid then
        self:OpenInspectAudit()
    else self:OpenOwnAudit() end
end
function A:LayoutAuditWorkspace()
    local f=self.panel;local owner=self.auditOwner
    if not f or not f:IsShown() or not owner or combat() or not self:RefreshAuditOwner() then return end
    local anchor=owner.frame.backdrop or owner.frame
    local x,y,w,h=self:UIRect(anchor);local scale=self:UIScale(f)
    local fw,fh=f:GetWidth()*scale,f:GetHeight()*scale
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight();local px,side
    if x+w+8+fw<=sw-8 then px=x+w+8;side="right"
    elseif x-8-fw>=8 then px=x-8-fw;side="left"
    else px=(sw-fw)/2;side="floating" end
    local py=math.max(8,math.min(y,sh-fh-8));px=math.max(8,math.min(px,sw-fw-8))
    local signature=table.concat({x,y,w,h,fw,fh,sw,sh},":")
    if signature~=f.workspaceSignature then
        f.workspaceSignature=signature;f:ClearAllPoints();f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",px/scale,-py/scale)
    end
    f.workspaceSide=side
end
function A:ToggleOwnAudit()
    if self.panel and self.panel:IsShown() and self.panelMember==UnitGUID("player") then self.panel:Hide();self.pendingAudit=nil
    else self:OpenOwnAudit() end
end
function A:ToggleGroupAudit()
    if self:QueueAudit("group") then return end
    if self.panel and self.panel:IsShown() and not self.auditOwner then self.panel:Hide()
    else self.auditOwner=nil;self:OpenPanel();self:PresentAudit() end
end
function A:WorkspaceTick()
    if combat() then self:UpdateWorkspaceDriver();return end
    self.workspaceDirty=nil
    for key,r in pairs(self.uiPositions) do
        self:RegisterPosition(r);if r.pendingStop then self:EndPositionDrag(key) end
    end
    if self.pendingUIPositions then self.pendingUIPositions=nil;for key in pairs(self.uiPositions) do self:BindPosition(key) end end
    if self.pendingAttach then local value=self.pendingAttach=="attach";self.pendingAttach=nil;self:SetAuditAttached(value) end
    local pending=self.pendingAudit;self.pendingAudit=nil
    if pending then
        if pending.kind=="self" then self:OpenOwnAudit()
        elseif pending.kind=="group" then self:ToggleGroupAudit()
        elseif pending.kind=="inspect" and InspectFrame and InspectFrame:IsShown() and InspectFrame.unit and UnitGUID(InspectFrame.unit)==pending.guid then self:OpenInspectAudit() end
    end
    if self.pendingLayoutOptions then self.pendingLayoutOptions=nil;self:OpenLayoutOptions() end
    if self.SyncLauncherPosition then self:SyncLauncherPosition() end
    if self.panel and self.panel:IsShown() then
        local guid=self.auditOwner and self.auditOwner.guid
        if self:RefreshAuditOwner() and guid and self.auditOwner and guid~=self.auditOwner.guid then self:RefreshPanel() end
        self:LayoutAuditPanel();self:LayoutAuditWorkspace()
    end
    self:UpdateWorkspaceDriver()
end
function A:UpdateWorkspaceDriver()
    local f=self.workspaceDriver;if not f then return end
    local active=self.workspaceDirty or self.pendingAudit or self.pendingAttach or self.pendingLayoutOptions or self.pendingUIPositions or
        self.panel and self.panel:IsShown()
    if not active then
        for _,record in pairs(self.uiPositions or {}) do
            if record.dragging or record.pendingStop or record.anchor and record.anchor.mover and record.anchor.mover:IsShown() then active=true;break end
        end
    end
    active=not combat() and not not active
    if f.active==active then return end
    f.active=active;f.elapsed=0;f:SetScript("OnUpdate",active and self.workspaceUpdate or nil)
end
function A:WakeWorkspace()
    self.workspaceDirty=true;self:UpdateWorkspaceDriver()
end
function A:InitializeWorkspace()
    self:HookWorkspaceHost(CharacterFrame);self:HookWorkspaceHost(InspectFrame)
    if self.workspaceDriver then return end
    local f=CreateFrame("Frame");self.workspaceDriver=f
    for _,event in ipairs({"PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","ADDON_LOADED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do f:RegisterEvent(event) end
    self.workspaceUpdate=function(_,elapsed)
        f.elapsed=(f.elapsed or 0)+elapsed;if f.elapsed<.2 then return end;f.elapsed=0;A:WorkspaceTick()
    end
    f:SetScript("OnEvent",function()
        A:HookWorkspaceHost(InspectFrame)
        if A.HookLauncherDock then A:HookLauncherDock() end
        A:WorkspaceTick()
    end)
    self:UpdateWorkspaceDriver()
end
