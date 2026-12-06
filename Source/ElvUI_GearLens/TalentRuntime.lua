local _,A=...
local T=A.Talents
local function packed(...) return {n=select("#",...),...} end
local function active(pet) return GetActiveTalentGroup and GetActiveTalentGroup(false,pet) or 1 end
local function combat() return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) end
local function same(a,b)
    for t,row in ipairs(a) do for i,n in ipairs(row) do if not b[t] or b[t][i]~=n then return false end end end
    return true
end
function T:PetKey()
    if not GetTalentTabInfo or (UnitExists and not UnitExists("pet")) then return end
    if not GetNumTalents then return end
    local _,_,_,texture=GetTalentTabInfo(1,false,true)
    texture=tostring(texture or ""):upper()
    for _,key in ipairs({"FEROCITY","CUNNING","TENACITY"}) do
        if texture:find(key,1,true) and (GetNumTalents(1,false,true) or 0)>0 then return key end
    end
end
function T:Read(pet,group)
    if not GetTalentInfo or not GetNumTalents or not GetUnspentTalentPoints then return nil,"Talent API unavailable" end
    local key
    if pet then key=self:PetKey() else key=select(2,UnitClass("player")) end
    if not key or not self.trees[key] then return nil,self:Text("Nincs elérhető hunter pet talentfa.","No hunter pet talent tree available.") end
    group=group or active(pet)
    local result=self:Empty(key,self:Text("Jelenlegi kiosztás","Current allocation"))
    result.group=group;result.pet=pet;result.map={};result.native={};result.status="observed"
    result.description=self:Text("A kliensből megfigyelt talentek és glyphek pillanatképe.","Snapshot of talents and glyphs observed from the client.")
    local preview=self:Copy(result);local spent=0
    for tab,tree in ipairs(self.trees[key]) do
        result.map[tab]={};result.native[tab]={}
        for index=1,GetNumTalents(tab,false,pet) do
            local name,icon,row,col,rank,maxRank,exceptional,meets,previewRank,meetsPreview=GetTalentInfo(tab,index,false,pet,group)
            if name and row and col then
                local found
                for i,node in ipairs(tree.nodes) do if node.row==row and node.col==col then found=i;break end end
                if not found or maxRank~=tree.nodes[found].max then return nil,"Client talent data differs from original Wrath metadata" end
                if result.map[tab][found] then return nil,"Ambiguous native talent position" end
                result.map[tab][found]=index
                result.native[tab][found]={name=name,icon=icon,rank=rank or 0,meets=meets,meetsPreview=meetsPreview,prereqs={}}
                if GetTalentPrereqs then
                    local req=packed(GetTalentPrereqs(tab,index,false,pet,group))
                    -- Original 3.3.5: tier, column, meetsPrereq, meetsPreviewPrereq.
                    for r=1,req.n,4 do
                        local reqIndex
                        for j,n in ipairs(tree.nodes) do if n.row==req[r] and n.col==req[r+1] then reqIndex=j;break end end
                        if reqIndex then
                            result.native[tab][found].prereqs[#result.native[tab][found].prereqs+1]=reqIndex
                        else
                            -- An unresolved learning dependency must not erase
                            -- already observed talents or glyphs from the view.
                            result.learningBlocked=self:Text("A natív talentfüggőség nem azonosítható; a kiosztás megtekinthető, a tanulás letiltva.","A native prerequisite could not be identified; viewing remains available, learning is disabled.")
                        end
                    end
                end
                result.ranks[tab][found]=rank or 0
                preview.ranks[tab][found]=math.max(rank or 0,previewRank or 0)
                spent=spent+(rank or 0)
            end
        end
        for i in ipairs(tree.nodes) do if not result.map[tab][i] then return nil,"Incomplete native talent tree" end end
    end
    result.unspent=GetUnspentTalentPoints(false,pet,group) or 0
    result.budget=spent+result.unspent;result.preview=preview
    result.pending=not same(result.ranks,preview.ranks)
    if not pet and GetGlyphSocketInfo then
        result.sockets={};result.glyphsKnown=true
        local nextSlot={1,2}
        for native=1,6 do
            local enabled,kind,spell,icon=GetGlyphSocketInfo(native,group)
            local slot=nextSlot[kind]
            if slot and slot<=6 then
                result.glyphs[slot]=spell or 0;preview.glyphs[slot]=spell or 0
                result.sockets[slot]={enabled=enabled,type=kind,icon=icon,native=native}
                nextSlot[kind]=slot+2
            else result.glyphsKnown=false end
        end
        for slot=1,6 do if not result.sockets[slot] then
            result.sockets[slot]={enabled=false,type=slot%2==1 and 1 or 2,unavailable=true};result.glyphsKnown=false
        end end
    end
    return result
end
function T:Guard(pet,group)
    if combat() then return nil,self:Text("Harc közben nem tanulható talent.","Talents cannot be learned in combat.") end
    if self.transaction then return nil,self:Text("A tanulás eredményére várunk.","Waiting for the learning result.") end
    if group~=active(pet) then return nil,self:Text("Először aktiváld ezt a talentcsoportot.","Activate this talent group first.") end
    local read,err=self:Read(pet,group)
    if read and read.learningBlocked then return nil,read.learningBlocked end
    return read,err
end
function T:NativePrereqs(read,tab,index,ranks)
    local node=read.native[tab][index]
    for _,i in ipairs(node.prereqs) do
        if ranks[tab][i]<self.trees[read.key][tab].nodes[i].max then return nil,"Missing native prerequisite" end
    end
    return true
end
function T:Mode() return GetCVar and tostring(GetCVar("previewTalents"))=="1" end
function T:SetMode(enabled)
    if combat() or self.transaction then return nil,"Cannot change learning mode now" end
    for _,pet in ipairs({false,true}) do
        local read=self:Read(pet,active(pet))
        if read and read.pending then return nil,self:Text("Előbb tanuld meg vagy vesd el az előnézetet.","Learn or discard pending preview points first.") end
    end
    SetCVar("previewTalents",enabled and "1" or "0");return true
end
function T:LiveClick(tab,index,delta)
    local read,err=self:Guard(self.pet,self.group or active(self.pet));if not read then return nil,err end
    local preview=self:Mode()
    if read.pending and not preview then return nil,"Pending preview points: Learn or Discard first" end
    if not preview and delta<0 then return nil,self:Text("Megtanult pont csak talentreset után vehető vissza.","Learned points require a talent reset.") end
    local target=self:Copy(preview and read.preview or read)
    if delta<0 and target.ranks[tab][index]<=read.ranks[tab][index] then return nil,"Learned points require a talent reset" end
    local ok,reason=self:Change(target,tab,index,delta,read.budget);if not ok then return nil,reason end
    ok,reason=self:NativePrereqs(read,tab,index,target.ranks);if not ok then return nil,reason end
    if preview then
        AddPreviewTalentPoints(tab,read.map[tab][index],delta,self.pet,read.group)
        local check=self:Read(self.pet,read.group)
        if not check or not same(check.preview.ranks,target.ranks) then return nil,"The client rejected the preview change" end
    else
        if read.native[tab][index].meets==false then return nil,"Native talent prerequisite is not met" end
        LearnTalent(tab,read.map[tab][index],self.pet,read.group)
        self.transaction={pet=self.pet,group=read.group,key=read.key,ranks=target.ranks,guid=UnitGUID(self.pet and "pet" or "player"),elapsed=0}
        if self.events then self.events:Show() end
    end
    return true
end
function T:Discard()
    local read,err=self:Guard(self.pet,self.group or active(self.pet));if not read then return nil,err end
    ResetGroupPreviewTalentPoints(self.pet,read.group);return true
end
-- One native preview transaction. Restore the user's CVar on every exit,
-- including errors, and never claim completion before observed ranks match.
function T:Commit(template,pet,group,existingPreview)
    local read,err=self:Guard(pet,group or active(pet));if not read then return nil,err end
    if template.key~=read.key then return nil,"Template belongs to a different class or pet tree" end
    local ok,reason=self:Validate(template,read.budget);if not ok then return nil,reason end
    if read.pending and not existingPreview then return nil,"Learn or discard the current preview first" end
    if existingPreview and not same(template.ranks,read.preview.ranks) then return nil,"Preview changed; review it again" end
    local additions=0
    for t,row in ipairs(template.ranks) do for i,n in ipairs(row) do
        if read.ranks[t][i]>n then return nil,self:Text("Ez a kiosztás talentresetet igényel.","This allocation requires a talent reset.") end
        additions=additions+n-read.ranks[t][i]
    end end
    if additions==0 then return nil,self:Text("A talentek már megegyeznek. A glyphek külön alkalmazandók.","Talents already match. Apply glyphs separately.") end
    if additions>read.unspent then return nil,"Not enough unspent talent points" end
    local old=GetCVar("previewTalents")
    self.staging=true
    local completed,failure=pcall(function()
        SetCVar("previewTalents","1")
        if not existingPreview then
            ResetGroupPreviewTalentPoints(pet,read.group)
            local pending=self:Empty(read.key);pending.ranks=self:Copy(read.ranks);local left=additions
            -- One point at a time, lower rows first. Native prerequisite checks
            -- remain authoritative; no loop can issue more than 71 operations.
            while left>0 do
                local progress=false
                for tab,tree in ipairs(self.trees[read.key]) do
                    for row=1,11 do for i,node in ipairs(tree.nodes) do
                        if node.row==row and pending.ranks[tab][i]<template.ranks[tab][i] then
                            local candidate=self:Copy(pending)
                            if self:Change(candidate,tab,i,1,read.budget) and self:NativePrereqs(read,tab,i,candidate.ranks) then
                                AddPreviewTalentPoints(tab,read.map[tab][i],1,pet,read.group)
                                local observed=self:Read(pet,read.group)
                                if not observed or not same(observed.preview.ranks,candidate.ranks) then error("Native preview allocation was rejected") end
                                pending.ranks=candidate.ranks;left=left-1;progress=true
                            end
                        end
                    end end
                end
                if not progress then error("Talent dependencies could not be resolved") end
            end
        end
        local check=self:Read(pet,read.group)
        if not check or not same(check.preview.ranks,template.ranks) then error("Preview differs from selected template") end
        LearnPreviewTalents(pet)
    end)
    local restored,restoreError=pcall(SetCVar,"previewTalents",old)
    self.staging=nil
    if not completed then
        if not existingPreview then pcall(ResetGroupPreviewTalentPoints,pet,read.group) end
        return nil,tostring(failure)
    end
    if not restored then return nil,"Could not restore previewTalents: "..tostring(restoreError) end
    self.transaction={pet=pet,group=read.group,key=read.key,ranks=self:Copy(template.ranks),elapsed=0,
        guid=UnitGUID(pet and "pet" or "player")}
    if self.events then self.events:Show() end
    return true,self:Text("Tanulás elküldve; kliens-visszaigazolásra várunk.","Learning requested; awaiting client confirmation.")
end
function T:CheckTransaction(elapsed)
    local tx=self.transaction;if not tx then return end
    tx.elapsed=tx.elapsed+(elapsed or 0)
    local read=self:Read(tx.pet,tx.group)
    if read and read.key==tx.key and active(tx.pet)==tx.group and UnitGUID(tx.pet and "pet" or "player")==tx.guid and same(read.ranks,tx.ranks) then
        self.transaction=nil;self:Message(self:Text("A talentek megtanulását a kliens visszaigazolta. A glyphek külön kezelendők.","The client confirmed the learned talents. Glyphs are applied separately."))
    elseif tx.elapsed>=8 then
        self.transaction=nil;self:Message(self:Text("Nincs teljes visszaigazolás. Ellenőrizd a valós kiosztást; nincs automatikus újrapróbálkozás.","Learning was not fully confirmed. Check the live allocation; no automatic retry."))
    end
end
function T:Activate()
    if combat() or self.transaction then return nil,"Cannot activate a talent group now" end
    if self.pet then return nil,"Pet talents have no dual specialization" end
    local read=self:Read(false,active(false))
    if read and read.pending then return nil,"Learn or discard the current preview first" end
    if not SetActiveTalentGroup or self.group>(GetNumTalentGroups and GetNumTalentGroups() or 1) then return nil,"Talent group is not unlocked" end
    SetActiveTalentGroup(self.group);return true
end
function T:GlyphClick(slot,button)
    if self.edit then return self:ChooseGlyph(slot) end
    if self.pet or combat() or self.transaction or self.group~=active(false) then return nil,self:Text("Glyph csak harcon kívül, az aktív karakter-specen cserélhető, ha nincs folyamatban talenttanulás.","Glyph changes require the active character talent group outside combat") end
    local read,err=self:Read(false,self.group);if not read then return nil,err end
    local socket=read.sockets and read.sockets[slot]
    if not socket or socket.unavailable or not socket.native then return nil,"Native glyph socket type is unavailable" end
    if not socket.enabled then return nil,"This glyph slot is locked at your level" end
    local native=socket.native
    if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then
        local link=GetGlyphLink(native,self.group);if link then ChatEdit_InsertLink(link) end;return true
    end
    if button=="RightButton" then
        if not IsShiftKeyDown() or read.glyphs[slot]==0 then return nil,"Shift + right click removes an installed glyph" end
        local dialog=StaticPopup_Show("GEARLENS_REMOVE_GLYPH",GetSpellInfo(read.glyphs[slot]))
        if dialog then dialog.data={slot=native,glyphType=socket.type,group=self.group,guid=UnitGUID("player")} end
    elseif GlyphMatchesSocket and GlyphMatchesSocket(native) then
        if read.glyphs[slot]>0 then
            local dialog=StaticPopup_Show("GEARLENS_PLACE_GLYPH");if dialog then dialog.data={slot=native,glyphType=socket.type,group=self.group,guid=UnitGUID("player")} end
        else PlaceGlyphInSocket(native) end
    else return nil,self:Text("Használd a táskában lévő glyphet, majd kattints a megfelelő foglalatra.","Use the physical glyph in your bag, then click a matching socket.") end
    return true
end
