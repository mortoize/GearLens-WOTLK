local function __m(value) local L=_G["ElvUI_GearLens_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local T=A.Talents
local E=ElvUI and ElvUI[1]
local function skin(f)
    A:StyleFrame(f)
end
local function text(f,x,y,w,value,size)
    local r=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    r:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);r:SetWidth(w);r:SetJustifyH("LEFT")
    A:StyleFont(r,size)
    if r.SetWordWrap then r:SetWordWrap(false) end
    r:SetText(value or "");return r
end
local function button(f,x,y,w,value,fn,h)
    local b=CreateFrame("Button",nil,f);b:SetSize(w,h or 24);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    A:StyleButton(b)
    b.label=text(b,5,6,w-10,value);A:AlignButtonLabel(b.label,b,h or 24)
    b:EnableMouse(true);b:RegisterForClicks("LeftButtonUp");b:SetScript("OnClick",fn);return b
end
local function enable(b,value)
    if value then b:Enable() else b:Disable() end
    b:SetAlpha(value and 1 or .4)
end
local function setVisible(frame,value)
    if value then frame:Show() else frame:Hide() end
end
local function editbox(f,x,y,w,h,multi,max)
    local b=CreateFrame("EditBox",nil,f);b:SetSize(w,h);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    b:SetFontObject(GameFontHighlightSmall);b:SetAutoFocus(false);b:SetMultiLine(multi or false);b:SetMaxLetters(max or 1600)
    if b.SetTextInsets then b:SetTextInsets(5,5,5,5) end
    A:StyleEditBox(b,multi and f or nil);b:SetScript("OnEscapePressed",function(self) self:ClearFocus() end);return b
end
local function hint(frame,fn)
    frame.gearLensHint=fn
    frame:SetScript("OnEnter",fn);frame:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function safe(s) return tostring(s or ""):gsub("|","||") end
local function border(b,w,h)
    b.diffBorder={}
    for i=1,4 do
        local t=b:CreateTexture(nil,"OVERLAY");t:SetTexture(.95,.15,.15,1)
        t:SetPoint(i==2 and "BOTTOMLEFT" or i==4 and "TOPRIGHT" or "TOPLEFT",b,i==2 and "BOTTOMLEFT" or i==4 and "TOPRIGHT" or "TOPLEFT",0,0)
        t:SetSize(i<3 and w or 2,i<3 and 2 or h);t:Hide();b.diffBorder[i]=t
    end
end
local function difference(b,shown)
    for _,t in ipairs(b.diffBorder) do if shown then t:Show() else t:Hide() end end
end
local function action(ok,reason) if not ok then T:Message(reason) else T:Refresh() end end
local function active(pet) return GetActiveTalentGroup and GetActiveTalentGroup(false,pet) or 1 end
local groupNames={PRIEST={"Disc","Holy","Shadow"},WARRIOR={"Arms","Fury","Prot"},PALADIN={"Holy","Prot","Ret"},
    HUNTER={"BM","MM","Survival"},ROGUE={"Assa","Combat","Sub"},SHAMAN={"Elemental","Enhance","Resto"},
    MAGE={"Arcane","Fire","Frost"},WARLOCK={"Affli","Demo","Destro"},DRUID={"Balance","Feral","Resto"},DEATHKNIGHT={"Blood","Frost","Unholy"}}
function T:GroupLabel(group)
    if group>(GetNumTalentGroups and GetNumTalentGroups() or 1) then return self:Text("Zárolt","Locked"),{} end
    local _,class=UnitClass("player");local totals={};local highest=0;local names={}
    for tab=1,3 do
        local points=GetTalentTabInfo and select(3,GetTalentTabInfo(tab,false,false,group))
        if type(points)~="number" then return "?",totals end
        totals[tab]=points;highest=math.max(highest,points)
    end
    if highest==0 then return self:Text("Üres","Empty"),totals end
    for tab,points in ipairs(totals) do if points==highest then names[#names+1]=(groupNames[class] or {})[tab] or self.trees[class][tab].name end end
    return table.concat(names,"/"),totals
end
function T:RefreshGroupTabs()
    local f=self.frame;local count=GetNumTalentGroups and GetNumTalentGroups() or 1
    local first=self:GroupLabel(1);local second=self:GroupLabel(2)
    for group,b in ipairs({f.group1,f.group2}) do
        local name=group==1 and first or second
        b.label:SetText(name..(first==second and (" ("..group..")") or ""))
        b.group=group;enable(b,group<=count)
        A:MarkSpecTab(b,group<=count and group==active(false),not self.pet and not self.edit and group==self.group)
    end
end
function T:RememberDraft()
    if self.edit then self.drafts=self.drafts or {};self.drafts[self.draftKey or self.edit.id or "new"]=self:Copy(self.edit) end
end
function T:SelectTemplate(template)
    local class=select(2,UnitClass("player"))
    local petKey=self:PetKey()
    if template.kind=="character" and template.key~=class or template.kind=="pet" and template.key~=petKey then
        self:Message(self:Text("A sablon másik classhoz vagy petfához tartozik.","This template belongs to a different class or pet tree."));return nil
    end
    self.message=nil
    self:RememberDraft();self.draftKey=template.id or ("import:"..self:Checksum(self:Encode(template)))
    self.edit=self:Copy(self.drafts and self.drafts[self.draftKey] or template)
    self.editID=template.id and template.id:match("^own:") and template.id or nil
    self.filter=template.key;self.offset=0;self:Refresh();return true
end
function T:Live(pet,group)
    if pet and not self:PetKey() then self:Message(self:Text("Nincs elérhető hunter pet talentfa.","No hunter pet talent tree available."));return nil end
    self:RememberDraft();self.edit=nil;self.editID=nil;self.pet=pet;self.group=group or active(pet)
    if not pet then self.lastCharacterGroup=self.group end
    local _,class=UnitClass("player");self.filter=pet and self:PetKey() or class
    self.offset=0;self.message=nil;self:Refresh()
end
function T:SaveCurrent(copy)
    if not self.edit then return end
    local id,reason=self:Save(self.edit,not copy and self.editID or nil)
    if not id then self:Message(reason);return end
    self.editID=id;self.edit=self:Copy(reason);self.draftKey=id
    self:Message(self:Text("Saját sablon mentve.","Personal template saved."))
end
function T:Snapshot()
    local read,reason=self:Read(self.pet,self.group);if not read then self:Message(reason);return end
    local copy=self:Empty(read.key,self:Text("Saját pillanatkép","My snapshot"));copy.ranks=self:Copy(read.ranks);copy.glyphs=self:Copy(read.glyphs)
    copy.description=read.description;self:SelectTemplate(copy)
end
function T:TalentClick(tab,index,mouse)
    if not self.edit and self:ComparisonTarget(self:Read(self.pet,self.group)) then
        self:Message(self:Text("A talentpontok szerkesztéséhez zárd be az összevetést.","Close the comparison to edit talent points."));return
    end
    if self.edit then
        action(self:Change(self.edit,tab,index,mouse=="RightButton" and -1 or 1))
    else action(self:LiveClick(tab,index,mouse=="RightButton" and -1 or 1)) end
end
function T:Learn()
    if self.edit then
        local pet=self.edit.kind=="pet";local group=pet and active(true) or self.group
        local ok,reason=self:Commit(self.edit,pet,group,false);self:Message(reason or (ok and self:Text("Tanulás folyamatban…","Learning…") or "Cannot learn"))
    else
        local read,err=self:Read(self.pet,self.group);if not read then self:Message(err);return end
        local shown=self.displayedPreview or read.preview
        local ok,reason=self:Commit(shown,self.pet,self.group,true);self:Message(reason or (ok and "Learning…" or "Cannot learn"))
    end
end
function T:Dialog(mode,payload)
    if not self.dialog then
        local d=CreateFrame("Frame","ElvUI_GearLensTalentImport",UIParent);self.dialog=d
        d:SetSize(720,390);d:SetPoint("CENTER");d:SetFrameStrata("DIALOG");d:SetClampedToScreen(true);skin(d)
        d.title=text(d,14,12,650,"",14);A:SetFontRole(d.title,"gold")
        button(d,678,6,30,"X",function() d:Hide() end)
        local scroll=CreateFrame("ScrollFrame","ElvUI_GearLensTalentImportScroll",d,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",d,"TOPLEFT",16,-42);scroll:SetSize(664,290);A:StyleScroll(scroll)
        local box=editbox(scroll,0,0,658,290,true,8192);scroll:SetScrollChild(box);d.box=box
        box:SetScript("OnTextChanged",function(self) if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end end)
        d.accept=button(d,16,346,120,self:Text("Importálás","Import"),function()
            local template,err=T:Decode(d.box:GetText());if not template then T:Message(err);return end
            T:SelectTemplate(template);d:Hide()
        end)
        d.copyHint=text(d,150,352,540,self:Text("Ctrl+A / Ctrl+C: másolás. A teljes kód a leírást és a glypheket is tartalmazza.","Ctrl+A / Ctrl+C to copy. The full code includes the description and glyphs."))
        A:RegisterEscapeFrame(d)
    end
    local d=self.dialog
    d.title:SetText(mode=="diagnostics" and self:Text("Talent-tanulás diagnosztikája","Talent learning diagnostics") or mode=="export" and self:Text("Teljes sablonexport","Complete template export") or self:Text("Sablon importálása","Import template"))
    d.copyHint:SetText(mode=="diagnostics" and self:Text("Ctrl+A / Ctrl+C: másolás. Legutóbbi tanulási kísérlet.","Ctrl+A / Ctrl+C to copy. Last allocation learning attempt.") or self:Text("Ctrl+A / Ctrl+C: másolás. A teljes kód a leírást és a glypheket is tartalmazza.","Ctrl+A / Ctrl+C to copy. The full code includes the description and glyphs."))
    d.box:SetText(payload or "");setVisible(d.accept,mode=="import");A:FitWindow(d,720,390);d:Show();d.box:SetFocus();d.box:HighlightText()
end
function T:Export()
    local template=self.edit or self:Read(self.pet,self.group)
    if not template then return end
    local payload,err=self:Encode(template);if not payload then self:Message(err);return end
    self:Dialog("export",payload)
end
function T:Link()
    local template=self.edit or self:Read(self.pet,self.group);if not template then return end
    local payload,err=self:Encode(template);if not payload then self:Message(err);return end
    local token=self:Checksum(payload);self.shareCache=self.shareCache or {};self.shareOrder=self.shareOrder or {}
    if not self.shareCache[token] then self.shareOrder[#self.shareOrder+1]=token end
    self.shareCache[token]={data=payload,time=GetTime()}
    while #self.shareOrder>20 do self.shareCache[table.remove(self.shareOrder,1)]=nil end
    local link="[GLT:"..token.."] "..template.name:gsub("[|\r\n]",""):sub(1,90)
    if not ChatEdit_InsertLink or not ChatEdit_InsertLink(link) then
        if ChatFrame_OpenChat then ChatFrame_OpenChat(link) else self:Message(link) end
    end
end
function T:Description()
    local template=self.edit or self:Read(self.pet,self.group);if not template then return end
    if not self.descriptionDialog then
        local d=CreateFrame("Frame","ElvUI_GearLensTalentDescription",UIParent);self.descriptionDialog=d
        d:SetSize(660,370);d:SetPoint("CENTER");d:SetFrameStrata("DIALOG");skin(d);d:SetClampedToScreen(true)
        A:SetFontRole(text(d,14,12,600,self:Text("Név, cél és feltételek","Name, purpose and conditions"),14),"gold")
        button(d,620,6,28,"X",function() d:Hide() end)
        d.name=editbox(d,16,42,626,28,false,100)
        local scroll=CreateFrame("ScrollFrame","ElvUI_GearLensTalentDescriptionScroll",d,"UIPanelScrollFrameTemplate")
        scroll:SetSize(600,180);scroll:SetPoint("TOPLEFT",d,"TOPLEFT",16,-82);A:StyleScroll(scroll)
        d.description=editbox(scroll,0,0,594,180,true,1600);scroll:SetScrollChild(d.description)
        d.source=text(d,16,278,626,"",10);d.source:SetHeight(38)
        d.save=button(d,16,330,160,self:Text("Módosítás megtartása","Keep changes"),function()
            if T.edit then T.edit.name=d.name:GetText();T.edit.description=d.description:GetText();T:Refresh() end;d:Hide()
        end)
        A:RegisterEscapeFrame(d)
    end
    local d=self.descriptionDialog;d.name:SetText(template.name);d.description:SetText(template.description)
    d.source:SetText(safe(template.source or self:Text("Saját / ismeretlen forrás","Personal / unknown source")))
    enable(d.save,self.edit~=nil);A:FitWindow(d,660,370);d:Show()
end
function T:ChooseGlyph(slot)
    if not self.edit or self.edit.kind=="pet" then return nil,"Pet templates do not have glyphs" end
    if not self.glyphDialog then
        local d=CreateFrame("Frame","ElvUI_GearLensTalentGlyphPicker",UIParent);self.glyphDialog=d
        d:SetSize(420,390);d:SetPoint("CENTER");d:SetFrameStrata("DIALOG");skin(d)
        d.title=text(d,12,12,350,"",13);A:SetFontRole(d.title,"gold");button(d,380,6,28,"X",function() d:Hide() end)
        d.rows={}
        for i=1,10 do d.rows[i]=button(d,12,40+(i-1)*28,396,"",function(b)
            local candidate=T:Copy(T.edit);candidate.glyphs[d.slot]=b.effect
            local ok,err=T:Validate(candidate);if not ok then T:Message(err);return end
            T.edit.glyphs=candidate.glyphs;d:Hide();T:Refresh()
        end) end
        button(d,12,340,100,"<",function() d.page=math.max(0,d.page-1);T:RefreshGlyphPicker() end)
        button(d,308,340,100,">",function() d.page=math.min(math.floor((#d.choices-1)/10),d.page+1);T:RefreshGlyphPicker() end)
        A:RegisterEscapeFrame(d)
    end
    local d=self.glyphDialog;d.slot=slot;d.page=0;d.choices={{effect=0,name=self:Text("Nincs / ismeretlen glyph","No / unknown glyph")}}
    local rows={}
    for effect,g in pairs(self.glyphs) do if g.classToken==self.edit.key and g.type==(slot%2==1 and 1 or 2) then rows[#rows+1]={effect=effect,name=g.name} end end
    table.sort(rows,function(a,b) return a.name<b.name end);for _,g in ipairs(rows) do d.choices[#d.choices+1]=g end
    d.title:SetText((slot%2==1 and __m("Major") or __m("Minor")).." · "..self:Text("Sablon glyphje","Template glyph"));self:RefreshGlyphPicker();A:FitWindow(d,420,390);d:Show();return true
end
function T:RefreshGlyphPicker()
    local d=self.glyphDialog
    for i,b in ipairs(d.rows) do local choice=d.choices[d.page*10+i];setVisible(b,choice~=nil)
        if choice then b.effect=choice.effect;b.label:SetText(safe(choice.name)) end
    end
end
function T:CreatePanel()
    local f=CreateFrame("Frame","ElvUI_GearLensTalentEditor",UIParent);self.frame=f
    f:SetSize(980,654);f:SetPoint("CENTER");f:SetFrameStrata("HIGH");f:SetClampedToScreen(true);skin(f)
    f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end);f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing();self.gearLensMoved=true end)
    f.title=text(f,14,12,850,A.displayName.." · "..A:ColorText("gold",self:Text("Talentek és glyphek","Talents and glyphs")),15)
    button(f,938,7,28,"X",function() f:Hide() end)
    button(f,12,42,120,self:Text("Karakter · valós","Character · live"),function() T:Live(false) end)
    f.group1=button(f,140,42,90,"Spec 1",function() T:Live(false,1) end)
    f.group2=button(f,238,42,90,"Spec 2",function() T:Live(false,2) end)
    for _,b in ipairs({f.group1,f.group2}) do hint(b,function(owner)
        local name,points=T:GroupLabel(owner.group);GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:ClearLines()
        GameTooltip:AddLine(__m("Spec ")..owner.group.." · "..name,unpack(A.uiColors.gold))
        GameTooltip:AddLine(table.concat(points,"/"));GameTooltip:AddLine(owner.gearLensActive and T:Text("Aktív kiosztás","Active allocation") or T:Text("Inaktív kiosztás; a megtekintés nem aktiválja.","Inactive allocation; viewing does not activate it."))
        GameTooltip:Show()
    end) end
    f.pet=button(f,336,42,80,"Pet",function() T:Live(true) end)
    hint(f.pet,function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:ClearLines()
        GameTooltip:AddLine(T:PetKey() and T:Text("A megidézett pet talentfája","Summoned pet talent tree") or T:Text("Nincs elérhető hunter pet talentfa.","No hunter pet talent tree available."),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3],true);GameTooltip:Show()
    end)
    f.activate=button(f,424,42,120,self:Text("Aktiválás","Activate"),function() action(T:Activate()) end)
    f.mode=button(f,552,42,220,"",function() action(T:SetMode(not T:Mode())) end)
    button(f,780,42,90,"Import",function() T:Dialog("import") end)
    button(f,878,42,88,"Blizzard",function() T:OpenNative() end)
    -- This is a context label, not a hidden all-class cycling control.
    f.class=button(f,12,82,208,"",function() end)
    A:SetFontRole(f.class.label,"gold")
    f.library={}
    for i=1,14 do
        local b=button(f,12,116+(i-1)*25,208,"",function(self)
            if IsShiftKeyDown() then action(T:PinComparison(self.template)) else T:SelectTemplate(self.template) end
        end,23);f.library[i]=b
        hint(b,function(self)
            if not self.template then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:ClearLines();GameTooltip:AddLine(safe(self.template.name),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
            GameTooltip:AddLine(safe(self.template.description),.85,.88,.92,true)
            GameTooltip:AddLine(T:TemplateStatus(self.template),.7,.8,.9,true)
            local diff,err=T:CompareTemplate(self.template)
            if diff then
                GameTooltip:AddLine((diff.read.pet and __m("Pet") or __m("Spec ")..diff.read.group).." · "..T:ComparisonSummary(diff),1,.6,.4,true)
            elseif err then GameTooltip:AddLine(safe(err),1,.6,.4,true) end
            GameTooltip:AddLine(T:Text("Shift+kattintás: összehasonlítás rögzítése","Shift-click: pin comparison"),A.uiColors.blue[1],A.uiColors.blue[2],A.uiColors.blue[3],true)
            GameTooltip:AddLine(safe(self.template.source or ""),.5,.7,.9,true);GameTooltip:Show()
        end)
    end
    button(f,12,470,98,"<",function() T.offset=math.max(0,(T.offset or 0)-14);T:Refresh() end)
    button(f,122,470,98,">",function() T.offset=math.min(math.max(0,#T:Library(T.filter)-14),(T.offset or 0)+14);T:Refresh() end)
    button(f,12,506,208,self:Text("Új üres sablon","New empty template"),function() local new=T:Empty(T.filter);T.newDraft=(T.newDraft or 0)+1;new.id="draft:"..T.newDraft;T:SelectTemplate(new) end)
    button(f,12,536,208,self:Text("Valós kiosztás másolata","Snapshot live allocation"),function() T:Snapshot() end)
    f.copy=button(f,12,566,98,self:Text("Másolat","Copy"),function() T:SaveCurrent(true) end)
    f.delete=button(f,122,566,98,self:Text("Törlés","Delete"),function()
        if T.editID then local d=StaticPopup_Show("GEARLENS_DELETE_TALENT");if d then d.data=T.editID end end
    end)
    f.research=button(f,12,606,208,"",function() T.showHistorical=not T.showHistorical;T.offset=0;T:Refresh() end)
    f.context=text(f,238,80,728,"",12);A:SetFontRole(f.context,"blue")
    f.compareClear=button(f,864,80,102,self:Text("X Összevetés","X Compare"),function() T:ClearComparison() end,20)
    f.comparisonSummary=text(f,238,100,728,"",10);f.comparisonSummary:SetHeight(17);A:SetFontRole(f.comparisonSummary,"blue")
    f.comparisonDetails=CreateFrame("Frame",nil,f);f.comparisonDetails:SetPoint("TOPLEFT",f,"TOPLEFT",238,-80);f.comparisonDetails:SetSize(620,30);f.comparisonDetails:EnableMouse(true)
    hint(f.comparisonDetails,function(self)
        local diff=T.comparison;if not diff then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:ClearLines()
        GameTooltip:AddLine(safe(diff.target.name),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3]);GameTooltip:AddLine(T:TemplateStatus(diff.target),.7,.8,.9,true)
        GameTooltip:AddLine(safe(diff.target.description),.85,.88,.92,true);GameTooltip:AddLine(T:ComparisonSummary(diff),1,.6,.4,true)
        GameTooltip:AddLine(safe(diff.target.source or ""),.5,.7,.9,true);GameTooltip:Show()
    end)
    f.trees={}
    for tab=1,3 do
        local tree={title=text(f,238+(tab-1)*244,118,230,"",12),nodes={},lines={}};f.trees[tab]=tree;A:SetFontRole(tree.title,"gold")
        for i=1,32 do
            local b=CreateFrame("Button",nil,f);b:SetSize(32,28);A:StyleButton(b);b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetAllPoints(b);b.icon:SetTexCoord(.08,.92,.08,.92)
            b.rank=text(b,0,15,32,"",10);b.rank:SetJustifyH("RIGHT")
            if b.rank.ClearAllPoints then b.rank:ClearAllPoints() end
            b.rank:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-1,1)
            border(b,32,28);b.delta=text(b,33,7,19,"",10)
            b.tab=tab;b.index=i;b:SetScript("OnClick",function(self,mouse) T:TalentClick(self.tab,self.index,mouse) end)
            hint(b,function(self)
                if not self.node then return end
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                local read=not T.edit and T:Read(T.pet,T.group)
                if read and GameTooltip.SetTalent then
                    GameTooltip:SetTalent(self.tab,read.map[self.tab][self.index],false,T.pet,T.group)
                else
                    local rank=math.max(1,self.rankValue or 0)
                    local spell=self.node.spells[math.min(#self.node.spells,rank)]
                    GameTooltip:SetHyperlink("spell:"..spell)
                    GameTooltip:AddLine(T:Text("Tervezett rang: ","Planned rank: ")..(self.rankValue or 0).."/"..self.node.max,A.uiColors.blue[1],A.uiColors.blue[2],A.uiColors.blue[3])
                    if #self.node.spells<rank then GameTooltip:AddLine(T:Text("A spell leírása az ismert alacsonyabb rangot mutatja.","The spell description shows the known lower rank."),.8,.8,.8,true) end
                end
                if read and not self.comparison then
                    local learned=read.ranks[self.tab][self.index]
                    local preview=read.preview.ranks[self.tab][self.index]
                    local waiting=T:PendingLearning(T.pet,read.group)
                    GameTooltip:AddLine(T:Text("Megtanult: ","Learned: ")..learned.."/"..self.node.max,.4,1,.6)
                    if waiting and waiting.key==read.key then
                        GameTooltip:AddLine(T:Text("Kért rang: ","Requested rank: ")..waiting.ranks[self.tab][self.index],1,.5,.5)
                    elseif preview>learned then GameTooltip:AddLine(T:Text("Előnézet: ","Preview: ")..preview,1,.8,.2) end
                end
                if self.comparison then
                    local c=self.comparison
                    GameTooltip:AddLine(T:Text("Megtanult: ","Learned: ")..c.current.."/"..self.node.max,.85,.88,.92)
                    GameTooltip:AddLine(T:Text("Sablon: ","Template: ")..c.target.."/"..self.node.max.." ("..(c.delta>0 and "+" or "")..c.delta..")",1,.4,.3)
                    if c.delta<0 then GameTooltip:AddLine(T:Text("A megtanult pont elvételéhez talent reset szükséges.","Removing learned points requires a talent reset."),1,.6,.3,true) end
                    GameTooltip:AddLine(T:Text("A szerkesztéshez zárd be az összevetést.","Close the comparison to edit talents."),.8,.8,.8,true)
                else GameTooltip:AddLine(T:Text("Bal: +1 · Jobb: tervezett pont vissza","Left: +1 · Right: remove planned point"),.8,.8,.8,true) end
                if self.node.req then GameTooltip:AddLine(T:Text("Előzmény szükséges","Prerequisite required"),1,.7,.25) end
                GameTooltip:Show()
            end)
            tree.nodes[i]=b
            tree.lines[i]={}
            for j=1,3 do local l=f:CreateTexture(nil,"BACKGROUND");l:SetTexture(unpack(E.media and E.media.bordercolor or A.uiColors.body));tree.lines[i][j]=l end
        end
    end
    f.glyphs={}
    for slot=1,6 do
        local b=button(f,238+(slot-1)*122,476,114,"",function(self,mouse) action(T:GlyphClick(self.slot,mouse)) end,44)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp");b.slot=slot;b.label:SetHeight(34);b.label:SetWordWrap(true);f.glyphs[slot]=b
        border(b,114,44);b.change=text(b,62,1,49,"",9);b.change:SetJustifyH("RIGHT")
        hint(b,function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:ClearLines()
            GameTooltip:AddLine(safe(self.glyphName or "Glyph"),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
            if self.comparison then T:GlyphComparisonTooltip(self.comparison) end
            if not T.edit and T.group~=active(false) then GameTooltip:AddLine(T:Text("A glyphcseréhez előbb aktiváld ezt a specet.","Activate this specialization before changing glyphs."),1,.7,.3,true) end
            GameTooltip:AddLine(T.edit and T:Text("Tervezett glyph; ez nem tanulja meg és nem készíti el az itemet.","Planned glyph; this does not learn it or create the item.") or
                T:Text("A táska glyphjének használata után bal kattintás. Shift+jobb: eltávolítás.","Use a glyph from your bag, then left-click. Shift-right: remove."),.85,.88,.92,true)
            if self.item then GameTooltip:AddLine(__m("item:")..self.item,.6,.7,.9) end;GameTooltip:Show()
        end)
    end
    f.description=text(f,238,532,728,"",11);f.description:SetHeight(42);f.description:SetWordWrap(true);f.description:SetJustifyV("TOP")
    f.status=text(f,238,580,728,"",11);f.status:SetHeight(28);f.status:SetWordWrap(true)
    f.learn=button(f,238,614,160,self:Text("Megtanulom","Learn talents"),function() T:Learn() end)
    f.save=button(f,406,614,90,self:Text("Mentés","Save"),function() T:SaveCurrent() end)
    button(f,504,614,110,self:Text("Leírás / név","Description"),function() T:Description() end)
    button(f,622,614,90,"Export",function() T:Export() end)
    button(f,720,614,90,self:Text("Link chatbe","Link to chat"),function() T:Link() end)
    f.discard=button(f,818,614,148,self:Text("Preview elvetése","Discard preview"),function() action(T:Discard()) end)
    A:RegisterEscapeFrame(f)
    f:EnableMouseWheel(true);f:SetScript("OnMouseWheel",function(_,delta) T.offset=math.max(0,math.min(math.max(0,#T:Library(T.filter)-14),(T.offset or 0)-delta*3));T:Refresh() end)
    f:Hide();return f
end
local function line(texture,f,x,y,w,h)
    texture:ClearAllPoints();texture:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);texture:SetSize(math.max(1,w),math.max(1,h));texture:Show()
end
function T:Refresh()
    local f=self.frame;if not f or not f:IsShown() then return end
    local petKey=self:PetKey()
    if self.pet and (not petKey or self.filter~=petKey) then
        self:RememberDraft();self.edit=nil;self.editID=nil;self.offset=0
        self.pet=petKey~=nil;self.group=petKey and active(true) or self.lastCharacterGroup or active(false)
        self.filter=petKey or select(2,UnitClass("player"));self.message=self:Text("A pet elérhetősége megváltozott.","Pet availability changed.")
    end
    local read,err=self:Read(self.pet,self.group)
    local target=not self.edit and self:ComparisonTarget(read)
    local comparison=target and self:Compare(read,target);self.comparison=comparison
    local displayed=self.edit or (read and (comparison and read or read.preview))
    local waiting=read and not self.edit and self:PendingLearning(self.pet,read.group)
    local sending=read and not self.edit and self.transaction and self.transaction.group==read.group
        and self.transaction.key==read.key and self.transaction.guid==UnitGUID(self.pet and "pet" or "player")
    self.displayedPreview=nil
    if read and not self.edit and not comparison then
        self.displayedPreview={key=read.key,kind=read.kind,group=read.group,guid=UnitGUID(self.pet and "pet" or "player"),
            ranks=self:Copy(read.preview.ranks),glyphs={}}
        if waiting then displayed=read end
    end
    f.mode.label:SetText(self:Mode() and self:Text("Előnézet: BE","Preview: ON") or self:Text("Azonnali tanulás","Learn immediately"))
    self:RefreshGroupTabs()
    enable(f.pet,petKey~=nil)
    enable(f.activate,not self.edit and not self.pet and self.group~=active(false) and not self.transaction)
    enable(f.save,self.edit~=nil);enable(f.copy,self.edit~=nil);enable(f.delete,self.editID~=nil)
    f.discard.label:SetText(waiting and self:Text("Kérés lezárása","Clear request") or self:Text("Preview elvetése","Discard preview"))
    enable(f.discard,not self.edit and not comparison and read and (waiting or read.pending) and not self.transaction and self.group==active(self.pet))
    enable(f.learn,not waiting and not comparison and displayed and not self.transaction and (self.edit~=nil or read.pending) and (self.edit and (self.edit.kind=="pet" or self.group==active(false)) or self.group==active(self.pet)))
    f.class.label:SetText(A:ClassName(self.filter) or self.filter)
    f.research.label:SetText(self:Text("Kutatási minták: ","Research samples: ")..(self.showHistorical and self:Text("BE","ON") or self:Text("KI","OFF")))
    local library=self:Library(self.filter);self.offset=math.max(0,math.min(self.offset or 0,math.max(0,#library-14)))
    for i,b in ipairs(f.library) do
        local template=library[self.offset+i];b.template=template;setVisible(b,template~=nil)
        if template then
            b.label:SetText((template.status=="personal" and "|cff76b8e7" or template.status=="historical" and "|cffffb85c" or __m("|cffc4c9d0"))..safe(template.name)..__m("|r"))
            A:MarkSelected(b,self.edit and (self.edit.id==template.id or self.editID==template.id) or target and target.id==template.id)
        else A:MarkSelected(b,false) end
    end
    local total,totals=self:Total(displayed and displayed.ranks)
    local status=self.edit and (self.edit.status=="guide" and self:Text("Warmane · korábbi guide","Warmane · prior guide") or self.edit.status=="historical" and self:Text("Történeti Warmane · nem igazolt BiS","Historical Warmane · unverified BiS") or self.edit.status=="reference" and self:Text("Referencia · nem igazolt Warmane BiS","Reference · unverified Warmane BiS") or self:Text("Saját / importált terv","Personal / imported plan")) or
        ((self.pet and "Pet" or self:GroupLabel(self.group))..(self.group==active(self.pet) and self:Text(" · aktív"," · active") or self:Text(" · inaktív, csak olvasható"," · inactive, read only")))
    f.context:SetText((self.edit and safe(self.edit.name).." · " or "")..status.." · "..total.."/"..(self.edit and (self.edit.kind=="pet" and 20 or 71) or read and read.budget or 0))
    if read and not self.edit and not comparison then
        local learned=self:Total(read.ranks)
        local planned=self:Total(read.preview.ranks)-learned
        local counts=self:Text("Megtanult: %d/%d · Előnézet: +%d · Szabad: %d","Learned: %d/%d · Preview: +%d · Free: %d")
        f.context:SetText(status.." · "..counts:format(learned,read.budget,planned,math.max(0,read.unspent-planned)))
    end
    setVisible(f.compareClear,comparison~=nil);setVisible(f.comparisonDetails,comparison~=nil)
    f.context:SetWidth(comparison and 618 or 728)
    f.comparisonSummary:SetText(comparison and self:ComparisonSummary(comparison,true) or self:Text("Shift+kattintás egy sablonon: összevetés a megtanult kiosztással","Shift-click a template to compare with learned talents"))
    if comparison then f.context:SetText(status.." · "..total.."/"..read.budget..__m(" vs ")..safe(target.name)) end
    f.description:SetText(displayed and safe(self.edit and self.edit.description or self:Text("A valós talentek határozzák meg a felszerelés értékelését. A sablon és a még meg nem tanult preview külön terv.","Equipment evaluation uses learned talents. Templates and unlearned previews are separate plans.")) or "")
    if comparison then f.description:SetText(self:TemplateStatus(target).." · "..safe(target.description)) end
    if not displayed then f.context:SetText(self:Text("Talentadatok nem érhetők el","Talent data unavailable")) end
    f.status:SetText(safe(self.message or err or (read and read.learningBlocked) or self.storageNotice or ""))
    local definitions=displayed and self.trees[displayed.key] or {}
    for tab,tree in ipairs(f.trees) do
        local definition=definitions[tab];tree.title:SetText(definition and (definition.name.." · "..A:ColorText("blue",tostring(totals[tab] or 0)..(comparison and totals[tab]~=comparison.targetTotals[tab] and (" -> "..comparison.targetTotals[tab]) or ""))) or "")
        for i,b in ipairs(tree.nodes) do
            local node=definition and definition.nodes[i];b.node=node;setVisible(b,node~=nil)
            local delta=comparison and comparison.nodes[tab] and comparison.nodes[tab][i];b.comparison=delta
            difference(b,delta and delta.delta~=0);b.delta:SetText(delta and delta.delta~=0 and (__m("|cffff4040")..(delta.delta>0 and "+" or "")..delta.delta..__m("|r")) or "")
            for _,l in ipairs(tree.lines[i]) do l:Hide() end
            if node then
                local x=246+(tab-1)*244+(node.col-1)*52;local y=140+(node.row-1)*30
                b:ClearAllPoints();b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
                local rank=displayed.ranks[tab][i];b.rankValue=rank;b.rank:SetText(rank.."/"..node.max)
                if read and not self.edit and not comparison then
                    local actual=read.ranks[tab][i]
                    local differenceRank=read.preview.ranks[tab][i]-actual
                    local missing=waiting and waiting.key==read.key and waiting.ranks[tab][i]~=actual
                    local color=missing and "|cffff5555" or sending and self.transaction.ranks[tab][i]~=actual and "|cff55bbff"
                        or differenceRank>0 and "|cffffd54f" or actual>0 and "|cff64ed87" or "|cffaaaaaa"
                    b.rank:SetText(color..actual.."/"..node.max.."|r")
                    if missing then b.delta:SetText("|cffff5555!|r")
                    elseif differenceRank>0 then b.delta:SetText(color.."+"..differenceRank.."|r") end
                end
                local _,_,icon=GetSpellInfo(node.spells[1]);b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                local trial={key=displayed.key,kind=displayed.kind,ranks=displayed.ranks,glyphs={}}
                local can=self:Change(trial,tab,i,1,not self.edit and read and read.budget or nil)
                b.icon:SetDesaturated(rank==0 and not can);b.icon:SetVertexColor(rank>0 and 1 or can and .8 or .35,rank>0 and 1 or can and .8 or .35,rank>0 and 1 or can and .8 or .35)
                if node.req then
                    local req=definition.nodes[node.req];local sx=262+(tab-1)*244+(req.col-1)*52;local sy=154+(req.row-1)*30
                    local ex=x+16;local ey=y-2;local mid=(sy+ey)/2
                    line(tree.lines[i][1],f,sx,sy,1,mid-sy);line(tree.lines[i][2],f,math.min(sx,ex),mid,math.abs(sx-ex),1)
                    line(tree.lines[i][3],f,ex,mid,1,ey-mid)
                end
            end
        end
    end
    for slot,b in ipairs(f.glyphs) do
        local effect=displayed and (displayed.glyphs[slot] or 0) or 0;local g=self.glyphs[effect]
        local name=g and (GetSpellInfo(effect) or g.name) or effect>0 and (GetSpellInfo(effect) or tostring(effect)) or self:Text("Üres / ismeretlen","Empty / unknown")
        b.glyphName=name;b.item=g and g.item
        local entry=comparison and comparison.glyphs[slot];b.comparison=entry;difference(b,entry and entry.different)
        b.change:SetText(entry and (entry.state=="different" and "|cffff4040"..self:Text("Csere","Replace").."|r" or entry.state=="missing" and "|cffff4040+1|r" or entry.state=="locked" and self:Text("Zárt","Locked") or (entry.state=="unknown" or entry.state=="unavailable") and "?" or "") or "")
        local unavailable=not self.edit and read and read.sockets and read.sockets[slot].unavailable
        local locked=not self.edit and read and read.sockets and not read.sockets[slot].enabled and not unavailable
        b.label:SetText(A:ColorText("gold",(slot%2==1 and "Major" or "Minor")..(unavailable and " · ?" or locked and " · "..self:Text("Zárt","Locked") or "")).."\n"..safe(name:gsub("^Glyph of ","")))
        setVisible(b,displayed and displayed.kind~="pet");b:SetAlpha((locked or unavailable) and .45 or 1)
    end
end
function T:Open()
    if not self.frame then self:CreatePanel() end
    if not self.transaction then self:CheckTransaction(0) end
    if not self.group then self.group=active(false) end
    if not self.filter then self.filter=select(2,UnitClass("player")) end
    A:FitWindow(self.frame,980,654);self.frame:Show();self:Refresh()
end
function T:Toggle() if self.frame and self.frame:IsShown() then self.frame:Hide() else self:Open() end end
function T:OpenNative()
    if not self.nativeToggle then return end
    self.nativeBypass=true
    local ok,err=pcall(self.nativeToggle)
    self.nativeBypass=nil
    if not ok then self:Message(err) end
end
function T:InstallRoutes()
    if IsAddOnLoaded and IsAddOnLoaded("Talented") then self.routeConflict=true;return end
    if not self.routes and ToggleTalentFrame then
        self.routes=true;self.nativeToggle=ToggleTalentFrame
        local function toggle()
            if A:Settings().talentEditor~=false and not T.nativeBypass then T:Toggle() else T.nativeToggle() end
        end
        ToggleTalentFrame=toggle
        if TalentMicroButton then TalentMicroButton:SetScript("OnClick",toggle) end
    end
    self.routeFunctions=self.routeFunctions or {}
    for _,name in ipairs({"ToggleGlyphFrame","GlyphFrame_Toggle","GlyphFrame_Open","PlayerTalentFrame_Toggle","PlayerTalentFrame_Open","PlayerTalentFrame_ToggleGlyphFrame","PlayerTalentFrame_OpenGlyphFrame"}) do
        if type(_G[name])=="function" and _G[name]~=self.routeFunctions[name] then
            local previous=_G[name];local route=name
            local wrapper=function(...)
                if A:Settings().talentEditor==false or T.nativeBypass then return previous(...) end
                local pet,group=false,select(1,...)
                if route=="PlayerTalentFrame_Toggle" or route=="PlayerTalentFrame_Open" then pet,group=... end
                if type(group)~="number" then group=active(pet) end
                T:Live(pet,group);T:Open()
            end
            self.routeFunctions[name]=wrapper;_G[name]=wrapper
        end
    end
end
function A:InitializeTalents()
    if T.initialized then return end;T.initialized=true
    SLASH_GEARENS_TALENTS1="/gltalents";SLASH_GEARENS_TALENTS2="/glt"
    SlashCmdList.GEARENS_TALENTS=function(message)
        if tostring(message or ""):match("^%s*(.-)%s*$"):lower()=="diagnostics" then T:Dialog("diagnostics",T:LearningDiagnostics()) else T:Toggle() end
    end
    -- FrameXML owns this global. Reassigning even the same table taints the
    -- lookup used by unrelated native confirmations (including EndRefund).
    local dialogs=StaticPopupDialogs
    dialogs.GEARLENS_DELETE_TALENT={text=T:Text("Törlöd a saját talentsablont?","Delete this personal talent template?"),button1=YES or "Yes",button2=NO or "No",
        OnAccept=function(self) local db=T:Storage();if db and self.data then db.templates[self.data]=nil;T.editID=nil;T.edit=nil;T:Refresh() end end,
        timeout=0,whileDead=true,hideOnEscape=true}
    local function glyphConfirm(remove)
        return {text=remove and (CONFIRM_REMOVE_GLYPH or "Remove this glyph?") or (CONFIRM_GLYPH_PLACEMENT or "Replace this glyph?"),
            button1=YES or "Yes",button2=NO or "No",timeout=0,hideOnEscape=true,
            OnAccept=function(self)
                local data=self.data
                if not data or (InCombatLockdown and InCombatLockdown()) or active(false)~=data.group or data.guid~=UnitGUID("player") then return end
                local enabled,kind=GetGlyphSocketInfo(data.slot,data.group)
                if not enabled or (data.glyphType and kind~=data.glyphType) then return end
                if remove then RemoveGlyphFromSocket(data.slot) elseif GlyphMatchesSocket(data.slot) then PlaceGlyphInSocket(data.slot) end
            end}
    end
    dialogs.GEARLENS_REMOVE_GLYPH=glyphConfirm(true)
    dialogs.GEARLENS_PLACE_GLYPH=glyphConfirm(false)
    T:InitializeShare();T:InstallRoutes()
    local events=CreateFrame("Frame");T.events=events
    for _,event in ipairs({"PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","CHARACTER_POINTS_CHANGED","PET_TALENT_UPDATE","PREVIEW_TALENT_POINTS_CHANGED","PREVIEW_PET_TALENT_POINTS_CHANGED","UNIT_PET","GLYPH_ADDED","GLYPH_REMOVED","GLYPH_UPDATED","BAG_UPDATE","CVAR_UPDATE","PLAYER_LEVEL_UP","ADDON_LOADED","CHAT_MSG_ADDON","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent",function(_,event,...)
        if event=="CHAT_MSG_ADDON" then T:ReceiveTemplate(...);return end
        if event=="BAG_UPDATE" then
            -- Bag movement only changes the quantity in the open glyph hint.
            -- Avoid rebuilding all three trees for every bag notification.
            local owner=GameTooltip:GetOwner()
            if T.frame and T.frame:IsShown() and owner and owner.comparison and owner.slot and owner.gearLensHint then owner.gearLensHint(owner) end
            return
        end
        if T.staging then return end
        if event=="ADDON_LOADED" then T:InstallRoutes() end
        if event=="CVAR_UPDATE" then local cvar=tostring(select(1,...)):lower();if cvar~="previewtalents" and cvar~="preview_talents" then return end end
        T:CheckTransaction(0);T:Refresh()
    end)
    events:SetScript("OnUpdate",function(_,elapsed)
        if T.transaction or T:WatchLateLearning() then T:CheckTransaction(elapsed) end
        if next(T.shareQueue or {}) or next(T.sharePending or {}) then T:ShareTick(elapsed) end
        if not T.transaction and not T:WatchLateLearning() and not next(T.shareQueue or {}) and not next(T.sharePending or {}) then events:Hide() end
    end)
    if not T.transaction and not next(T.shareQueue or {}) and not next(T.sharePending or {}) then events:Hide() end
end
