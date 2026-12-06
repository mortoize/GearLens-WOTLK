local _,A=...
local n=0
local function check(v,m) n=n+1;assert(v,m) end
UnitGUID=function(u) return u=="player" and "PanelPlayer" or u end
UnitName=function() return "Mortoize" end
ElvUI_GearLensPlans=nil;ElvUI_GearLensLanguage="hu"
A.group=nil;A:RefreshContext()
local builds=0;local build=A.BuildCapAdvice
function A:BuildCapAdvice(c) builds=builds+1;return build(self,c) end
A:OpenPanel()
local f=A.panel
check(#f.rows==17 and not f.pageText,"selected character must fit all equipment on one page")
check(f.width<=640 and f.height<=600,"Sidekick footprint exceeds its design")
check(f.template=="Default" and f.replan.skinHandled and f.character.skinHandled,"Native ElvUI frame/button styling missing")
check(f.context==A.context and f.progress and not f.progress.stale,"own plan not selected or not locked")
check(builds==1,"opening panel must create one complete plan")
local record=A:GetAdviceTarget(A.context)
check(record and #record.steps>0,"native outfit fixture needs concrete changes")
if CaptureAuditPanelWidgets then PANEL_INITIAL_WIDGETS=CaptureAuditPanelWidgets() end
local rowSlots={}
for i,row in ipairs(f.rows) do
    check(not rowSlots[row.slot],"duplicate equipment row");rowSlots[row.slot]=true
    check(row.point[5]-row.height>=-f.rowBody.height and f.viewport.height>=f.rowBody.height,"equipment row exceeds the one-page body")
    check(#row.gems==4 and row.enchant and row.state,"compact enhancement columns missing")
end
check(A.adviceFooter.width<=110 and A.adviceFooter.text:GetText()=="Ellenőrzés","character button is not short")
local point,relative,other=A.adviceFooter:GetPoint()
check(point=="BOTTOMRIGHT" and relative==(CharacterFrame.backdrop or CharacterFrame) and other=="TOPRIGHT","audit button must sit on the free outer window edge")
local serial=record.serial
f:Hide();A:OpenPanel();check(A:GetAdviceTarget(A.context).serial==serial and builds==1,"reopening the panel rebuilt the plan")

local step
for _,s in ipairs(record.steps) do if s.index then step=s;break end end
local fields={}
for value in (MOCK_EQUIPPED[step.slot]:match("item:(.*)")..":"):gmatch("([^:]*):") do fields[#fields+1]=value end
local effect
for ench,id in pairs(A.gemEnchantIDs) do if id==step.id then effect=ench;break end end
check(effect~=nil,"native target gem enchant mapping missing")
fields[step.index+2]=tostring(effect);MOCK_EQUIPPED[step.slot]="item:"..table.concat(fields,":")
A:RefreshContext();A:RefreshPanel()
check(builds==1 and A:GetAdviceTarget(A.context).serial==serial,"native gem/equipment update reoptimized saved targets")
check(f.progress.done==1 and f.progress.total==#record.steps,"native gem update does not advance progress")
local changedRow
for _,row in ipairs(f.rows) do if row.slot==step.slot then changedRow=row end end
check(changedRow.gems[step.index].data.status=="done","applied gem is not shown completed in its original cell")
if CaptureAuditPanelWidgets then PANEL_PROGRESS_WIDGETS=CaptureAuditPanelWidgets() end
changedRow.gems[step.index]:Fire("OnEnter")
check(TooltipText(GameTooltip):find(A.gemInfo[step.id].name,1,true),"compact cell tooltip lost the exact gem name")
changedRow.gems[step.index]:Fire("OnLeave")

-- Finish a real native outfit gem by gem and enchant by enchant. Meta colours
-- and the final applied enhancements must not cause a new target allocation.
for _,task in ipairs(record.steps) do
    local values={}
    for v in (MOCK_EQUIPPED[task.slot]:match("item:(.*)")..":"):gmatch("([^:]*):") do values[#values+1]=v end
    if task.index then
        local ench
        for e,id in pairs(A.gemEnchantIDs) do if id==task.id then ench=e;break end end
        check(ench~=nil,"planned gem needs native effect mapping")
        values[task.index+2]=tostring(ench)
    else values[2]=tostring(task.id) end
    MOCK_EQUIPPED[task.slot]="item:"..table.concat(values,":")
    A:RefreshContext();A:RefreshPanel()
    check(builds==1 and not f.progress.stale and A:GetAdviceTarget(A.context).serial==serial,"native enhancement application moved the fixed plan")
end
check(f.progress.complete and f.progress.done==#record.steps,"fully enhanced native outfit is not complete")
if CaptureAuditPanelWidgets then PANEL_COMPLETE_WIDGETS=CaptureAuditPanelWidgets() end
for _,row in ipairs(f.rows) do
    for _,g in ipairs(row.gems) do if g.data then check(g.data.status=="done","completed gem suggested for replacement") end end
    if row.enchant.data then check(row.enchant.data.status=="done","completed enchant suggested for replacement") end
end

-- A raid changes only the selector, not the number of plan pages or rows.
local g={order={},members={}}
for i=1,40 do
    local key=i==1 and "PanelPlayer" or "Member"..i
    g.order[i]=key;g.members[key]={guid=key,name=i==1 and "Mortoize" or "Member "..i,self=i==1,state=i==1 and "U" or "M"}
end
A.group=g;A:RefreshPanel();f.character:Fire("OnClick")
check(f.roster:IsShown() and #f.roster.rows==12,"compact group selector missing")
f.memberOffset=28;A:RefreshAuditRoster()
check(f.roster.rows[12].member.key=="Member40","last raid member cannot be selected")
f.roster.rows[12]:Fire("OnClick")
check(A.panelMember=="Member40" and #f.rows==17 and not f.roster:IsShown(),"member selection changes pages or leaves roster covering the table")
check(not f.replan.enabled,"New plan must be disabled without complete character inputs")
A.group=nil;A.panelMember="PanelPlayer";A:RefreshPanel()
check(f.context==A.context and builds==1,"returning to own plan recalculates it")
f.replan:Fire("OnClick")
check(builds==2 and A:GetAdviceTarget(A.context).serial>serial,"New plan button did not explicitly replace the plan once")

-- Native inspect entry outside any group opens the target, and its worn-item
-- tooltip reads the exact same saved outfit instead of generating another one.
UnitGUID=function(u) return u=="player" and "PanelPlayer" or "InspectGuest" end
UnitName=function(u) return u=="player" and "Mortoize" or "Inspect Guest" end
InspectFrame=CreateFrame("Frame","InspectFrame");InspectFrame.unit="target";InspectFrame:Show()
InspectPaperDollFrame=CreateFrame("Frame","InspectPaperDollFrame",InspectFrame)
local gear={};for slot,link in pairs(MOCK_EQUIPPED) do gear[slot]=link end
A.inspect.last={guid="InspectGuest",name="Inspect Guest",class="DEATHKNIGHT",level=80,race="Orc",faction="Horde",specIndex=3,
    activeGroup=1,equipment=gear,gems={},ranks=";",gear="native inspected outfit",pointsText="0/0/71",stamp=1,state="U"}
A:HookScoreInspect()
local inspectButton=InspectFrame.gearLensAdviceButton
check(inspectButton and inspectButton:IsShown() and inspectButton.width<=110,"inspect audit button missing")
local ip,ir,io=inspectButton:GetPoint()
check(ip=="BOTTOMRIGHT" and ir==(InspectFrame.backdrop or InspectFrame) and io=="TOPRIGHT","inspect audit button is not on the free outer window edge")
inspectButton:Fire("OnClick")
check(f.context and f.context.inspected and f.context.guid=="InspectGuest" and A.panelMember=="InspectGuest","inspect entry opened the player's own plan")
check(#f.rows==17 and f.progress and not f.progress.stale,"inspect plan is not the same compact locked layout")
local targetContext=f.context;local targetRecord=A:GetAdviceTarget(targetContext)
check(targetRecord~=A:GetAdviceTarget(A.context),"inspect and own character share one saved plan")
local owner=CreateFrame("Button","InspectChestSlot",InspectFrame);owner:SetID(5)
GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:SetInventoryItem("target",5);GameTooltip:Show()
check(GameTooltip.gearLensContext==targetContext,"inspect tooltip and audit use different contexts")
local lines=A:ItemAdviceLines(targetContext.actualItems[5].item,5,targetContext,GameTooltip)
check(#lines>0 and A:GetAdviceTarget(GameTooltip.gearLensContext)==targetRecord,"inspect item tooltip lost the shared fixed recommendations")
GameTooltip:Hide()
local inspectBuilds=builds;local targetStep
for _,task in ipairs(targetRecord.steps) do if task.index then targetStep=task;break end end
check(targetStep~=nil,"inspect fixture needs a gem change")
local newGear={};for slot,link in pairs(gear) do newGear[slot]=link end
local values={};for v in (newGear[targetStep.slot]:match("item:(.*)")..":"):gmatch("([^:]*):") do values[#values+1]=v end
for e,id in pairs(A.gemEnchantIDs) do if id==targetStep.id then values[targetStep.index+2]=tostring(e);break end end
newGear[targetStep.slot]="item:"..table.concat(values,":");gear=newGear
local inventory=GetInventoryItemLink
GetInventoryItemLink=function(unit,slot) if unit=="target" then return gear[slot] end;return inventory(unit,slot) end
local nextRecord={};for k,v in pairs(A.inspect.last) do nextRecord[k]=v end
nextRecord.equipment=gear;nextRecord.gear="updated native inspected outfit";nextRecord.stamp=2
A.inspect.last=nextRecord;A.inspect:Emit("UPDATE","InspectGuest");A:RefreshPanel()
check(builds==inspectBuilds and f.context.guid=="InspectGuest" and A:GetAdviceTarget(f.context)==targetRecord,"inspect update silently replaced the fixed targets")
check(f.progress.done==1 and not f.progress.stale,"inspect snapshot update did not follow target progress")
-- A detached inspect audit stays open; the host closes only an attached view.
A:PresentAudit()
InspectFrame:Hide();check(not inspectButton:IsShown(),"inspect opener remains visible after closing inspect")
local laterStep
for _,task in ipairs(targetRecord.steps) do if task.index and (task.slot~=targetStep.slot or task.index~=targetStep.index) then laterStep=task;break end end
check(laterStep~=nil,"closed-inspect progress fixture needs a second gem")
local laterGear={};for slot,link in pairs(gear) do laterGear[slot]=link end
local laterValues={};for v in (laterGear[laterStep.slot]:match("item:(.*)")..":"):gmatch("([^:]*):") do laterValues[#laterValues+1]=v end
for e,id in pairs(A.gemEnchantIDs) do if id==laterStep.id then laterValues[laterStep.index+2]=tostring(e);break end end
laterGear[laterStep.slot]="item:"..table.concat(laterValues,":")
local laterRecord={};for k,v in pairs(nextRecord) do laterRecord[k]=v end
laterRecord.equipment=laterGear;laterRecord.gear="later group snapshot";laterRecord.stamp=3
A.group={order={"InspectGuest"},members={InspectGuest={guid="InspectGuest",name="Inspect Guest",data=laterRecord,state="U"}}}
A:RefreshPanel()
check(f.context.sourceRecord==laterRecord and f.progress.done==2 and builds==inspectBuilds,"closed inspect entry ignored fresher shared group progress")
f:Hide();A.adviceFooter:Fire("OnClick")
check(f:IsShown() and #f.rows==17 and f.context==A.context,"own character button did not return to the player's own fixed plan")
return n
