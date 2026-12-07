local function __m(value) local L=_G["ElvUI_GearLens_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local E=ElvUI and ElvUI[1]
local green,yellow,red,grey="|cff70c98a","|cffffcf60","|cffff6666","|cffaaaaaa"
local slots={[1]="Head",[2]="Neck",[3]="Shoulder",[5]="Chest",[6]="Waist",[7]="Legs",[8]="Feet",[9]="Wrist",[10]="Hands",
    [11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2",[15]="Back",[16]="Main Hand",[17]="Off Hand",[18]="Ranged"}
local huSlots={[1]="Fej",[2]="Nyak",[3]="Váll",[5]="Mellkas",[6]="Öv",[7]="Láb",[8]="Csizma",[9]="Csukló",[10]="Kesztyű",
    [11]="Gyűrű 1",[12]="Gyűrű 2",[13]="Trinket 1",[14]="Trinket 2",[15]="Köpeny",[16]="Főkéz",[17]="Másodkéz",[18]="Távolsági"}
local function slotName(slot) return A.Translate(slots[slot],huSlots[slot]) end
local function dateText(stamp) return date and date("%m.%d. %H:%M",stamp) or tostring(stamp or "") end
function A:PanelAdvice(c)
    local rows={}
    if not self:AdviceAvailable(c) then
        rows[#rows+1]=yellow..self:AdviceNotice(c).."|r"
        return rows
    end
    local notice=self:AdviceNotice(c);if notice then rows[#rows+1]=yellow..notice.."|r" end
    if self.CapAdviceLines then for _,row in ipairs(self:CapAdviceLines(c)) do
        rows[#rows+1]="    "..(row.status=="ok" and green or yellow)..row.label..": "..row.value.."|r"
    end end
    local pendingAny=false
    for slot=1,18 do
        local a=c.actualItems[slot];local r,pending=self:CachedSlotAdvice(slot,c);pendingAny=pendingAny or pending
        if a and not r and self:SlotAdviceNotice(a,c) then rows[#rows+1]=yellow..(slots[slot] or slot)..": "..self:SlotAdviceNotice(a,c).."|r" end
        if a and r then
            local itemRows=self:AdviceRows(a.item,c,slot,r);local header=false
            for _,row in ipairs(itemRows) do if row.status~="ok" then
                if not header then
                    rows[#rows+1]="    "..(slots[slot] or slot).." · "..(GetItemInfo(a.item.link) or ("Item "..a.item.id));header=true
                end
                rows[#rows+1]="        "..row.left
            end end
        end
    end
    if pendingAny then rows[#rows+1]=grey..A.L("Számítás...").."|r" end
    if #rows==0 then rows[1]="    "..green.."Gem / Enchant: OK|r" end
    return rows
end
function A:PanelMemberLines(lines,key,s,state,name,selfMember)
    local expanded=self.panelMember==key
    local p=selfMember and self.context and self.byID[self.context.activeProfile]
    local spec=p and (self:ClassName(p.class).." / "..p.short) or
        s and (self:ClassName(s.class).." / "..self:RecordSpec(s)) or A.L("Talentadat betöltése...")
    lines[#lines+1]={text=(expanded and "[-] " or "[+] ")..name,key=key,state=state,
        spec=spec..(s and s.pointsText and (" ("..s.pointsText..")") or "")}
    if not expanded then return end
    if not s and not selfMember then lines[#lines+1]=grey.."    M: nincs gear/talent adat. Beolvasás, amikor inspectelhető.|r";return end
    if s then lines[#lines+1]=grey.."    "..(state=="U" and "Beolvasva: " or "Cache: ")..dateText(s.stamp).."|r" end
    local revision=selfMember and self.context and self.context.revision or s
    if not self.panelDetails or self.panelDetails.key~=key or self.panelDetails.revision~=revision then
        local c=selfMember and self.context or self.inspectCache
        if not selfMember and (not c or c.sourceRecord~=s or c.unknownEnhancements or
            c.professionRevision~=(self.inspect.professionRevision or 0)) then c=self:ContextFromRecord(s) end
        self.panelDetails={key=key,revision=revision,context=c,rows=self:PanelAdvice(c)}
    end
    for _,row in ipairs(self.panelDetails.rows) do lines[#lines+1]=row end
end
function A:RefreshPanel()
    local f=self.panel;if not f or not f:IsShown() then return end
    if self.RefreshAuditOwner and not self:RefreshAuditOwner() then return end
    if self.LayoutAuditPanel then self:LayoutAuditPanel() end
    local members=self:AuditMembers();f.members=members
    local member
    for _,r in ipairs(members) do if r.key==self.panelMember then member=r;break end end
    member=member or members[1]
    if not member then return end
    self.panelMember=member.key
    local c
    if member.context then c=member.context
    elseif member.self then c=self.context
    elseif member.data then
        local previous=self.panelDetails and self.panelDetails.context or self.inspectCache
        if previous and previous.guid==member.key and previous.sourceRecord==member.data and
            previous.professionRevision==(self.inspect.professionRevision or 0) then c=previous
        else c=self:ContextFromRecord(member.data) end
    end
    f.context=c
    if c and c.inspected and c.unknownEnhancements and self.ScheduleRawAdviceRead then self:ScheduleRawAdviceRead(c) end
    self.panelDetails={key=member.key,context=c}
    local p=c and self.byID[c.activeProfile]
    f.character.text:SetText(member.name.." · "..(p and (self:ClassName(p.class).." / "..p.short) or A.L("Adat betöltése...")))
    f.state:SetText(member.state=="U" and green..A.L("Friss").."|r" or member.state=="C" and yellow.."Cache|r" or grey..A.L("Nincs")..__m("|r"))
    local pending=false
    if c and self:AdviceAvailable(c) then local _,waiting=self:CachedSlotAdvice(1,c);pending=waiting end
    local progress=c and self:AdviceTargetState(c)
    f.progress=progress
    local notice
    if progress then
        notice=progress.stale and (yellow..A.L("Elavult terv · felszerelés vagy feltétel változott. Válassz Új tervet.").."|r") or
            ((progress.complete and green or yellow)..A.L("Rögzített terv").." · "..progress.done.." / "..progress.total.." "..A.L("kész").."|r")
    else notice=c and self:AdviceNotice(c) or A.L("Karakteradat betöltése; ajánlás még nincs.") end
    f.progressText:SetText(pending and A.L("Számítás...") or notice or A.L("Adat betöltése..."))
    local status=c and c.capAdviceStatus;local caps={}
    local short={hit="Hit",exp="Exp",arp="ArP",haste="Haste"}
    for _,g in ipairs(status and status.goals or {}) do
        local current=c.totals[g.stat] or 0
        caps[#caps+1]=(not status.stale and g.deficit<.001 and green or yellow)..(short[g.stat] or g.label).." "..
            string.format("%.0f -> %.0f/%d",current,g.value,g.need).."|r"
    end
    if status and p and p.role=="TANK" then caps[#caps+1]=(status.critRisk<.001 and green or red)..A.L("Bosskrit").." "..string.format("%.2f%%",status.critRisk).."|r" end
    f.caps:SetText(#caps>0 and table.concat(caps,"   ·   ") or A.L("Most -> terv / cél"))
    self.panelLines={}
    local remainingGems,remainingEnchants=0,0
    for i,row in ipairs(f.rows) do
        local a=c and c.actualItems[row.slot]
        local target=progress and progress.record.items[row.slot]
        local matched=a and target and self:AdviceItemIdentity(a.item)==target.key
        local itemName=a and (GetItemInfo(a.item.link) or ("Item "..a.item.id)) or A.L("Üres")
        row.context=c;row.actual=a;row.target=target;row.name:SetText(itemName)
        local dirty=false
        for index,cell in ipairs(row.gems) do
            local id=target and target.gems[index]
            local gem=id and self.gemInfo[id]
            local current=a and a.gems[index]
            local done=matched and id==current
            cell.data=gem and {name=gem.name,id=id,current=current and self.gemInfo[current] and self.gemInfo[current].name,
                status=done and "done" or "pending",index=index,stale=progress.stale or not matched} or nil
            cell.text:SetText(gem and ((done and green or yellow)..self:ShortPlanGem(id)..__m("|r")) or "")
            if gem and not done then dirty=true;remainingGems=remainingGems+1 end
        end
        local enchant=target and target.enchant or a and a.item.enchant or 0
        local enchantName=self:PlanEnchantName(enchant,a and a.item,c)
        local done=matched and a.item.enchant==enchant
        local excluded=target and a and self:AdviceEnchantExcluded(enchant,a.item,self.byID[c.activeProfile],c)
        local enchantDisplay=excluded and A.L("PvP-valuta miatt kizárt · Új terv") or enchantName
        row.enchant.data=enchant~=0 and {name=enchantName,current=a and self:PlanEnchantName(a.item.enchant,a.item,c),
            status=done and "done" or "pending",excluded=excluded,stale=progress and (progress.stale or not matched)} or nil
        row.enchant.text:SetText(enchant~=0 and ((target and (done and green or yellow) or grey)..enchantDisplay..__m("|r")) or grey..__m("—|r"))
        if target and enchant~=0 and not done then dirty=true;remainingEnchants=remainingEnchants+1 end
        row.state:SetText(a and (progress and progress.stale and yellow.."!|r" or dirty and yellow.."·|r" or progress and green.."OK|r" or "") or "")
        local line=slotName(row.slot).." · "..itemName.." · Enchant "..enchantDisplay
        self.panelLines[#self.panelLines+1]=line
        row:Show()
    end
    f.footer:SetText(A.L("Hátralévő:").." "..remainingGems..__m(" gem · ")..remainingEnchants..__m(" enchant   |   ")..A.L("Részletek: egér a cella fölé"))
    if c and self:AdviceAvailable(c) then
        if f.replan.Enable then f.replan:Enable() end
    elseif f.replan.Disable then f.replan:Disable() end
end

function A:AuditMembers()
    local result={};local g=self.group
    local own=UnitGUID and UnitGUID("player") or "player";local hasOwn=false
    for _,id in ipairs(g and g.order or {}) do
        local r=g.members[id]
        local isOwn=r.self or id==own
        if isOwn then hasOwn=true end
        result[#result+1]={key=id,name=r.name,data=r.data,self=isOwn,state=isOwn and "U" or r.state}
    end
    if not hasOwn then
        table.insert(result,1,{key=own,name=UnitName and UnitName("player") or A.L("Saját karakter"),
            data=self.inspect:GetCharacter("player"),self=true,state="U"})
    end
    local inspected=self.panelInspection
    if inspected then
        local member
        for _,r in ipairs(result) do if r.key==inspected.guid then member=r;break end end
        local active=InspectFrame and InspectFrame:IsShown() and InspectFrame.unit and UnitGUID(InspectFrame.unit)==inspected.guid
        if active then
            local current=self:InspectContext(InspectFrame.unit)
            if current and current.guid==inspected.guid then inspected.context=current end
        elseif member and member.data and (not inspected.context or inspected.context.sourceRecord~=member.data or
            inspected.context.professionRevision~=(self.inspect.professionRevision or 0)) then
            inspected.context=self:ContextFromRecord(member.data)
        end
        local c=inspected.context
        if not member then
            member={key=inspected.guid,name=inspected.name,data=c and c.sourceRecord,self=false,state=active and "U" or "C"}
            result[#result+1]=member
        end
        member.context=c
        if c and c.talentsUnknown then member.state="M" elseif c and c.fromGuildCache then member.state="C" end
    end
    return result
end
function A:OpenOwnAudit()
    if self.QueueAudit and self:QueueAudit("self") then return end
    if CharacterFrame and not CharacterFrame:IsShown() and ShowUIPanel then ShowUIPanel(CharacterFrame) end
    self.auditOwner=nil;self.panelInspection=nil;self.panelMember=UnitGUID and UnitGUID("player") or "player";self.panelDetails=nil
    self:OpenPanel()
    if self.PresentAudit then self:PresentAudit(CharacterFrame,"self",self.panelMember) end
end
function A:OpenInspectAudit()
    if not InspectFrame or not InspectFrame:IsShown() or not InspectFrame.unit then return end
    local unit=InspectFrame.unit;local id=UnitGUID and UnitGUID(unit)
    if not id then return end
    if self.QueueAudit and self:QueueAudit("inspect",id) then return end
    self.auditOwner=nil
    self.panelInspection={guid=id,name=UnitName and UnitName(unit) or id,context=self:InspectContext(unit)}
    self.panelMember=id;self.panelDetails=nil;self:OpenPanel()
    if self.PresentAudit then self:PresentAudit(InspectFrame,"inspect",id) end
end
function A:PlanEnchantName(id,item,c)
    if not id or id==0 then return "—" end
    if item and c then
        local _,rule=self:EnchantStats(id,item,self.byID[c.activeProfile] or {class=c.class},self:AdviceEquipment(c))
        if rule then return rule.name end
    end
    local rules=self.enchantInfo[id];return rules and rules[1] and rules[1].name or ("Enchant "..id)
end
local stats={{"str","Str"},{"agi","Agi"},{"sp","SP"},{"int","Int"},{"arp","ArP"},{"hit","Hit"},{"exp","Exp"},
    {"haste","Hst"},{"crit","Crt"},{"sta","Sta"},{"def","Def"},{"res","Res"},{"spi","Spi"},{"mp5","MP5"},{"ap","AP"}}
function A:ShortPlanGem(id)
    local g=self.gemInfo[id];if not g then return "" end
    if g.color==1 then return "Meta" end
    if (g.s.str or 0)>0 and g.s.str==g.s.agi and g.s.str==g.s.int and g.s.str==g.s.sta then return "+"..g.s.str.." All" end
    local out={}
    for _,pair in ipairs(stats) do if (g.s[pair[1]] or 0)>0 then out[#out+1]=g.s[pair[1]]..pair[2] end end
    return table.concat(out,"/")
end
local function label(owner,x,y,width,text,size)
    local r=owner:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    r:SetPoint("TOPLEFT",owner,"TOPLEFT",x,y);r:SetWidth(width)
    A:StyleFont(r,size)
    if r.SetJustifyH then r:SetJustifyH("LEFT") end
    if r.SetWordWrap then r:SetWordWrap(false) end
    r:SetText(text or "");return r
end
local function button(owner,text,x,y,w,fn)
    local b=CreateFrame("Button",nil,owner);b:SetWidth(w);b:SetHeight(22);b:SetPoint("TOPLEFT",owner,"TOPLEFT",x,y)
    A:StyleButton(b)
    b.text=label(b,5,-5,w-10,text)
    A:AlignButtonLabel(b.text,b,22)
    b:SetScript("OnClick",fn);return b
end
local function cellTooltip(cell)
    local d=cell.data;if not d then return end
    GameTooltip:SetOwner(cell,"ANCHOR_RIGHT");GameTooltip:ClearLines()
    GameTooltip:AddLine((d.excluded and (A.L("Korábbi cél:").." ") or "")..d.name,A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
    if d.excluded then GameTooltip:AddLine(A.L("PvP-valuta miatt kizárt · Új terv"),1,.6,.3,true) end
    if d.index then GameTooltip:AddLine(__m("Gem ")..d.index) end
    if d.current and d.current~=d.name then GameTooltip:AddLine(A.L("Jelenlegi:").." "..d.current,.7,.7,.7) end
    GameTooltip:AddLine(A.L(d.stale and "Elavult terv · Új terv szükséges" or d.status=="done" and "Kész" or "Még hátravan"))
    GameTooltip:Show()
end
local function cell(row,x,w)
    local f=CreateFrame("Button",nil,row);f:SetWidth(w);f:SetHeight(21);f:SetPoint("TOPLEFT",row,"TOPLEFT",x,0)
    f.text=label(f,2,-4,w-4,"",10)
    f:SetScript("OnEnter",cellTooltip);f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return f
end
function A:RefreshAuditRoster()
    local f=self.panel;local menu=f.roster
    local offset=math.max(0,math.min(f.memberOffset or 0,math.max(0,#f.members-12)));f.memberOffset=offset
    for i,row in ipairs(menu.rows) do
        local member=f.members[offset+i]
        row.member=member;row.text:SetText(member and (member.name.." · "..(self.statusText[member.state] or member.state or "")) or "")
        self:MarkSelected(row,member and member.key==self.panelMember)
        if member then row:Show() else row:Hide() end
    end
    menu:SetHeight(math.min(12,#f.members)*23+10)
end
function A:OpenPanel()
    if self.QueueAudit and self:QueueAudit("group") then return end
    if not self.panel then
        local f=CreateFrame("Frame","ElvUI_GearLensPanel",UIParent);self.panel=f
        f:SetWidth(640);f:SetHeight(552);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true)
        A:StyleFrame(f)
        f:EnableMouse(true)
        f.header=CreateFrame("Frame",nil,f);f.header:SetPoint("TOPLEFT",f,"TOPLEFT",0,0);f.header:SetWidth(640);f.header:SetHeight(34)
        f.header:EnableMouse(true);f.header:RegisterForDrag("LeftButton")
        f.header:SetScript("OnDragStart",function() if A.auditOwner then A:SetAuditAttached(false) end;A:BeginPositionDrag("audit") end)
        f.header:SetScript("OnDragStop",function() A:EndPositionDrag("audit") end)
        f.title=label(f.header,12,-12,300,A:ColorText("gold","Gear")..A:ColorText("blue","Lens").." · "..A:ColorText("gold",A.L("Felszerelési terv")),12)
        f.attach=button(f.header,A.Translate("Detached","Önálló"),438,-6,86,function() A:SetAuditAttached(not A.auditOwner) end)
        f.move=button(f.header,A.Translate("Move","Mozgatás"),528,-6,70,function() A:MovePosition("audit") end)
        f.close=button(f.header,"X",604,-6,24,function() f:Hide() end)
        f.character=button(f,"",12,-40,420,function()
            if f.roster:IsShown() then f.roster:Hide() else A:RefreshAuditRoster();f.roster:Show() end
        end)
        A:SetFontRole(f.character.text,"blue");f.character.text:SetWidth(390);f.character.arrow=label(f.character,401,-5,14,__m("v"),10)
        f.state=label(f,438,-46,80,"")
        f.replan=button(f,A.L("Új terv"),532,-40,96,function() if f.context and A:AdviceAvailable(f.context) then A:NewAdviceTarget(f.context) end end)
        f.caps=label(f,12,-74,612,"")
        f.progressText=label(f,12,-96,612,"")
        f.progressHint=CreateFrame("Button",nil,f);f.progressHint:SetWidth(612);f.progressHint:SetHeight(38);f.progressHint:SetPoint("TOPLEFT",f,"TOPLEFT",12,-70)
        f.progressHint:SetScript("OnEnter",function(owner)
            local c=f.context;if not c then return end
            GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:ClearLines();GameTooltip:AddLine(A.L("Rögzített terv"),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
            for _,r in ipairs(A:CapAdviceLines(c)) do GameTooltip:AddDoubleLine(r.label,r.value) end
            GameTooltip:AddLine(A.L("A célok csak az Új terv gombbal változnak."),.7,.7,.7);GameTooltip:Show()
        end)
        f.progressHint:SetScript("OnLeave",function() GameTooltip:Hide() end)
        f.headings={label(f,12,-120,200,A.L("Felszerelés"))}
        for i=1,4 do f.headings[#f.headings+1]=label(f,218+(i-1)*52,-120,50,__m("Gem ")..i,10) end
        f.headings[#f.headings+1]=label(f,426,-120,164,__m("Enchant"))
        f.headings[#f.headings+1]=label(f,594,-120,30,"OK",10)
        for _,heading in ipairs(f.headings) do A:SetFontRole(heading,"gold") end
        f.viewport=CreateFrame("ScrollFrame","ElvUI_GearLensAuditScroll",f,"UIPanelScrollFrameTemplate")
        f.viewport:SetPoint("TOPLEFT",f,"TOPLEFT",12,-140);f.viewport:SetWidth(596);f.viewport:SetHeight(374);A:StyleScroll(f.viewport)
        f.rowBody=CreateFrame("Frame",nil,f.viewport);f.rowBody:SetWidth(596);f.rowBody:SetHeight(374);f.viewport:SetScrollChild(f.rowBody)
        f.rows={}
        for _,slot in ipairs({1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}) do
            local i=#f.rows+1
            local r=CreateFrame("Frame",nil,f.rowBody);r.slot=slot;r:SetWidth(596);r:SetHeight(22);r:SetPoint("TOPLEFT",f.rowBody,"TOPLEFT",0,-(i-1)*22)
            A:StyleFrame(r)
            r.slotText=label(r,3,-4,79,slotName(slot),10);r.name=label(r,86,-4,146,"",10)
            r.gems={};for index=1,4 do r.gems[index]=cell(r,242+(index-1)*68,66) end
            r.enchant=cell(r,520,194);r.state=label(r,725,-4,25,"",10)
            r.itemHint=cell(r,0,232);r.itemHint.text:SetText("")
            r.itemHint:SetScript("OnEnter",function(owner)
                if not r.actual then return end
                GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:ClearLines()
                GameTooltip:AddLine(GetItemInfo(r.actual.item.link) or (__m("Item ")..r.actual.item.id),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
                GameTooltip:AddLine(slotName(slot));GameTooltip:Show()
            end)
            f.rows[i]=r
        end
        f.footer=label(f,12,-530,612,"")
        f.roster=CreateFrame("Frame",nil,f);f.roster:SetWidth(420);f.roster:SetPoint("TOPLEFT",f.character,"BOTTOMLEFT",0,-2)
        A:StyleFrame(f.roster)
        if f.roster.SetFrameLevel and f.GetFrameLevel then f.roster:SetFrameLevel(f:GetFrameLevel()+30) end
        f.roster.rows={}
        for i=1,12 do
            local row=button(f.roster,"",5,-5-(i-1)*23,410,function(owner)
                if owner.member then
                    if A.auditOwner and owner.member.key~=A.auditOwner.guid then A:PresentAudit() end
                    A.panelMember=owner.member.key;A.panelDetails=nil;f.roster:Hide();A:RefreshPanel()
                end
            end);f.roster.rows[i]=row
        end
        if f.roster.EnableMouseWheel then
            f.roster:EnableMouseWheel(true)
            f.roster:SetScript("OnMouseWheel",function(_,delta) f.memberOffset=(f.memberOffset or 0)-(delta>0 and 1 or -1);A:RefreshAuditRoster() end)
        end
        f.roster:Hide()
        f:SetScript("OnHide",function()
            f.roster:Hide();A.panelLines=nil;A.panelDetails=nil;A.auditOwner=nil;A.pendingAudit=nil;A.pendingAttach=nil;A:EndPositionDrag("audit")
            A:UpdatePositionEnabled("audit")
        end)
        A:RegisterEscapeFrame(f)
        A:EnsurePosition("audit",f)
        f:HookScript("OnShow",function() A:WakeWorkspace() end)
        f:HookScript("OnHide",function() A:UpdateWorkspaceDriver() end)
    end
    self:LayoutAuditPanel();self:BindPosition("audit");self.panel:Show();self:RefreshPanel()
end
function A:TogglePanel()
    if self.panel and self.panel:IsShown() then self.panel:Hide() else self:OpenPanel() end
end
function A:InitializePanel()
    SLASH_GEARENS1="/gl";SlashCmdList=SlashCmdList or {}
    SlashCmdList.GEARENS=function() A:ToggleOwnAudit() end
    SLASH_GEARENS_RAID1="/glraid";SlashCmdList.GEARENS_RAID=function() A:ToggleGroupAudit() end
    self:InitUIPositions();self:InitializeWorkspace();self:InitializeLauncher()
end
