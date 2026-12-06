local _,A=...
local E=ElvUI[1];local n=0
local function check(value,message)n=n+1;assert(value,message)end
local function fire(frame,event,...)local fn=frame:GetScript(event);if fn then fn(frame,...)end end
function SetCombat(value)COMBAT=value end
function SetModifiers(shift,ctrl,alt)SHIFT=shift;CTRL=ctrl;ALT=alt end
local function blue(border)local r,g,b=border:GetBackdropBorderColor();return math.abs(r-118/255)<.0001 and math.abs(g-184/255)<.0001 and math.abs(b-231/255)<.0001 end
local function click(edit)
    local x,y=edit:GetCenter();local hit=NativeHit(x,y)
    check(hit==edit,'Native pointer did not reach editor')
    edit:SetFocus()
end
function UnitGUID(unit)return unit=='player'and 'OwnPlayer'or TEST_INSPECT_GUID or 'InspectOne'end
function UnitName(unit)return unit=='player'and 'OwnPlayer'or TEST_INSPECT_GUID or 'InspectOne'end
function ShowUIPanel(frame)frame:Show()end
function A:RefreshPanel()self.panel.refreshes=(self.panel.refreshes or 0)+1;self:RefreshAuditOwner()end
function A:InspectContext(unit)return {guid=UnitGUID(unit),name=UnitName(unit),inspected=true}end
CharacterFrame=CreateFrame('Frame','CharacterFrame',UIParent);CharacterFrame:SetSize(384,512);CharacterFrame:SetPoint('TOPLEFT',UIParent,'TOPLEFT',10,-70)
CharacterFrame.backdrop=CreateFrame('Frame',nil,CharacterFrame);CharacterFrame.backdrop:SetSize(341,424);CharacterFrame.backdrop:SetPoint('TOPLEFT',CharacterFrame,'TOPLEFT',11,-12)
InspectFrame=CreateFrame('Frame','InspectFrame',UIParent);InspectFrame:SetSize(384,512);InspectFrame:SetPoint('TOPLEFT',UIParent,'TOPLEFT',10,-70);InspectFrame.unit='target'
E.initialized=nil;A:InitializePanel()
check(not A.uiPositions.launcher.anchor.mover,'Native mover registration waits for ElvUI initialization')
E.initialized=true;A:WorkspaceTick();A:OpenOwnAudit()
local f=A.panel
check(A.auditOwner and A.auditOwner.frame==CharacterFrame,'Own entry must dock to character sheet')
check(f.workspaceSide=='right'and #f.rows==17,'Sidekick uses free right flank and all 17 slots')
check(f:GetWidth()==640 and f.viewport:GetHeight()>=f.rowBody:GetHeight(),'Standard panel fits full plan without paging')
A:PresentAudit();fire(f.attach,'OnClick')
check(A.auditOwner and A.auditOwner.kind=='self','Temporary group detachment reattaches with one click')
local before=#FRAMES;local refreshes=f.refreshes
for i=1,10 do A:WorkspaceTick()end
check(#FRAMES==before and f.refreshes==refreshes,'Geometry ticks allocate no frames or refresh data')
local x=A:UIRect(f)
CharacterFrame:SetScale(.85);CharacterFrame:ClearAllPoints();CharacterFrame:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-10,-70);A:WorkspaceTick()
check(f.workspaceSide=='left'and A:UIRect(f)~=x,'Moved/scaled character sheet selects left flank')
A:SetAuditAttached(false);check(not A.auditOwner and A.uiPositions.audit.anchor.mover,'Detached plan owns native mover')
local popup=ElvUIMoverNudgeWindow
check(A:BeginPositionDrag('audit'),'Cold header drag starts through original ElvUI')
check(ElvUIMoverNudgeWindow and ElvUIMoverNudgeWindow.child==A.uiPositions.audit.anchor.mover,'Cold drag initializes and assigns nudge')
A:EndPositionDrag('audit');check(E.db.movers[A.uiPositions.audit.name]~=nil,'Native drag saves profile position')
CharacterFrame:Hide();check(f:IsShown(),'Detached plan survives host close')
A:SetAuditAttached(true);check(CharacterFrame:IsShown()and A.auditOwner,'Attach opens own sheet and owns it')
CharacterFrame:Hide();check(not f:IsShown(),'Attached plan closes with owner')
InspectFrame:Show();A:OpenInspectAudit();check(A.auditOwner.kind=='inspect'and A.panelMember=='InspectOne','Inspect entry binds exact GUID')
TEST_INSPECT_GUID='InspectTwo';A:WorkspaceTick()
check(A.panelMember=='InspectTwo'and A.panelInspection.context.guid=='InspectTwo','Inspect target change cannot keep previous context')
A:PresentAudit();fire(f.attach,'OnClick')
check(A.auditOwner and A.auditOwner.kind=='inspect'and A.panelMember=='InspectTwo','Inspect reattachment keeps the matching GUID')
MortoizesAuctions.ah=false
SetCombat(true);A:OpenInspectAudit();TEST_INSPECT_GUID='InspectThree';SetCombat(false);A:WorkspaceTick()
check(not A.pendingAudit and A.panelMember=='InspectThree','Stale deferred inspect request is discarded, active owner follows current target')
A:PresentAudit();InspectFrame:Hide();check(f:IsShown(),'Detached inspect remains readable')
local width,height=UIParent:GetWidth(),UIParent:GetHeight();UIParent:SetSize(720,380);A:LayoutAuditPanel()
check(f:GetHeight()<=356 and f.viewport:GetHeight()<f.rowBody:GetHeight(),'Short screen uses scroll viewport without shrinking text')
UIParent:SetSize(width,height);A:LayoutAuditPanel()
E.db.general.fontSize=18;A:LayoutAuditPanel();check(f.rows[1]:GetHeight()>=28,'Profile font grows native rows')
E.db.general.fontSize=11;A:LayoutAuditPanel()
local b=A.launcher;check(b and b:GetWidth()==32 and b.icon.texture:find('launcher.tga',1,true),'Launcher uses approved own 32px texture')
local parent=b:GetParent();local dock=CreateFrame('Frame',nil,UIParent)
MortoizeCarboniteRevisited={MinimapDock={enabled=true,items={[b]={}}}}
b:SetParent(dock);A:SyncLauncherPosition();check(A:LauncherDocked()and E.DisabledMovers[A.uiPositions.launcher.name],'Dock owns position and disables native mover')
check(not A:BeginPositionDrag('launcher'),'Collected icon cannot start competing drag')
MortoizeCarboniteRevisited.MinimapDock.items[b]=nil;b:SetParent(Minimap);A:SyncLauncherPosition()
check(not A:LauncherDocked()and E.CreatedMovers[A.uiPositions.launcher.name],'Returning icon restores mover ownership')
A:Settings().ui.launcherEnabled=false;A:SyncLauncherPosition();check(not b:IsShown(),'Launcher visibility uses saved setting')
A:Settings().ui.launcherEnabled=true;A:SyncLauncherPosition()
local calls={};local own,group,talents,help,options=A.ToggleOwnAudit,A.ToggleGroupAudit,A.Talents.Toggle,A.OpenHelp,A.OpenLayoutOptions
A.ToggleOwnAudit=function()calls.self=(calls.self or 0)+1 end;A.ToggleGroupAudit=function()calls.group=(calls.group or 0)+1 end
A.Talents.Toggle=function()calls.talents=true end;A.OpenHelp=function()calls.help=true end;A.OpenLayoutOptions=function()calls.options=true end
SetModifiers(false,false,false);A:LauncherClick('LeftButton');A:LauncherClick('RightButton');A:LauncherClick('MiddleButton')
SetModifiers(true,false,false);A:LauncherClick('LeftButton');SetModifiers(false,true,false);A:LauncherClick('LeftButton');SetModifiers(false,false,true);A:LauncherClick('LeftButton')
check(calls.self==1 and calls.group==2 and calls.talents and calls.help and calls.options,'All declared launcher gestures route correctly')
SetModifiers(true,true,false);A:LauncherClick('LeftButton');check(calls.self==1 and calls.group==2,'Combined modifiers are inert')
A.ToggleOwnAudit=own;A.ToggleGroupAudit=group;A.Talents.Toggle=talents;A.OpenHelp=help;A.OpenLayoutOptions=options;SetModifiers(false,false,false)
-- Test the three actual runtime editors and native AceGUI-owned EC pool.
f:Hide();local T=A.Talents;T.edit=T:Empty('WARRIOR','Focus fixture');T:Description()
local d=T.descriptionDialog;local name=d.name;name:SetPoint('TOPLEFT',d,'TOPLEFT',16,-42)
click(name);check(blue(name.backdrop)and name.blinkSpeed==.5,'Name receives persistent blue native focus style')
name.backdrop:SetBackdropBorderColor(.12,.23,.34,.6);fire(name,'OnLeave');check(blue(name.backdrop),'Native restyle cannot erase active border')
name:ClearFocus();local red,green,bl,alpha=name.backdrop:GetBackdropBorderColor();check(red==.12 and alpha==.6,'Blur restores new resting color and alpha')
local description=d.description;click(description);check(blue(description:GetParent()),'Description border belongs to viewport')
d:Hide();check(not description:HasFocus()and not blue(description:GetParent()),'Closing dialog clears multiline caret/highlight')
T:Dialog('import');click(T.dialog.box);check(blue(T.dialog.box:GetParent()),'Import code uses same viewport focus')
T:Dialog('export','GLT1 fixture');check(T.dialog.box:HasFocus()and blue(T.dialog.box:GetParent()),'Export remains focusable/selectable')
T.dialog:Hide()
local gui=LibStub('AceGUI-3.0');A:InsertOptions()
local count=0;local function walk(node)
    if node.type=='input'then count=count+1;check(node.dialogControl=='GearLensInput','Every owned EC input uses isolated native pool')end
    for _,child in pairs(node.args or {})do walk(child)end
end;walk(E.Options.args.gearLens);check(count==18,'Help parent plus sixteen chapters and no-results are audited')
local w=gui:Create('GearLensInput');local host=CreateFrame('Frame',nil,UIParent);host:SetSize(600,300);host:SetPoint('CENTER');host:Show()
w:SetParent({content=host});w:SetLabel('Query');w.frame:SetPoint('TOPLEFT',host,'TOPLEFT',0,-20);w:SetWidth(280);w.frame:Show()
local edit=w.editbox;click(edit);check(blue(edit.backdrop),'Original AceGUI edit receives pointer focus')
local submits=0;w:SetCallback('OnEnterPressed',function()submits=submits+1 end);fire(edit,'OnEnterPressed');check(submits==1,'Native submit callback is preserved')
w:SetDisabled(true);check(not edit:HasFocus()and not blue(edit.backdrop),'Disabled EC input releases caret and border')
w:SetDisabled(false);click(edit);gui:Release(w);check(not edit:HasFocus()and not blue(edit.backdrop),'Pool release restores border')
local reused=gui:Create('GearLensInput');check(reused==w and not edit:HasFocus(),'Reused own widget starts unfocused')
local plain=gui:Create('EditBox');check(not plain.editbox.gearLensInputStyled,'Standard external pool is unchanged')
local nudge=ElvUIMoverNudgeWindow;E.AssignFrameToNudge(A.uiPositions.audit.anchor.mover);nudge:Show();A:RefreshMoverInputFocus()
nudge.xOffset:SetFocus();check(blue(nudge.xOffset.backdrop or nudge.xOffset),'Owned mover numeric input has active border')
local other=CreateFrame('Frame',nil,UIParent);other.name='ForeignMover';nudge.child=other;A:RefreshMoverInputFocus()
check(nudge.xOffset:HasFocus()and not blue(nudge.xOffset.backdrop or nudge.xOffset),'Foreign mover gets original style without losing its input focus')
return n
