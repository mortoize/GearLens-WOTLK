local _,A=...
local T=A.Talents
local function packed(...) return {n=select("#",...),...} end
local function active(pet) return GetActiveTalentGroup and GetActiveTalentGroup(false,pet) or 1 end
local function combat() return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) end
local function same(a,b)
    for t,row in ipairs(a) do for i,n in ipairs(row) do if not b[t] or b[t][i]~=n then return false end end end
    return true
end
function T:LearningFailure(code,message,details)
    local record=self.lastLearning or {schema=1}
    record.code=code
    for key,value in pairs(details or {}) do record[key]=value end
    self.lastLearning=record
    return nil,tostring(message or "").." [GLT:"..code.."]",code
end
function T:LearningNode(expected,observed,tab,index)
    local native=observed.native[tab] and observed.native[tab][index]
    return {tab=tab,index=index,nativeIndex=observed.map[tab] and observed.map[tab][index],
        talent=self.trees[expected.key][tab].nodes[index].name,expectedRank=expected.ranks[tab][index],
        rank=native and native.rank or "unavailable",previewRank=native and native.previewRank~=nil and native.previewRank or "unavailable"}
end
function T:LearningDifference(expected,observed,preview)
    if not observed then return {} end
    local ranks=preview and observed.preview.ranks or observed.ranks
    for tab,row in ipairs(expected.ranks) do for index,rank in ipairs(row) do
        if not ranks[tab] or ranks[tab][index]~=rank then
            return self:LearningNode(expected,observed,tab,index)
        end
    end end
    return {}
end
function T:LearningDiagnostics()
    local record=self.lastLearning or {schema=1,code="NO_ATTEMPT"}
    local rows={"GearLens Talent diagnostics 1"}
    for _,key in ipairs({"code","attempt","key","pet","group","budget","unspent","targetPoints","modeBefore",
        "phase","tab","index","nativeIndex","talent","expectedRank","rank","previewRank","elapsed","cvarRestored","error","restoreError"}) do
        if record[key]~=nil then rows[#rows+1]=key.."="..tostring(record[key]):gsub("[|%c]"," "):sub(1,240) end
    end
    return table.concat(rows,"\n")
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
                result.native[tab][found]={name=name,icon=icon,rank=rank or 0,previewRank=previewRank,meets=meets,meetsPreview=meetsPreview,prereqs={}}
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
    if combat() then return nil,self:Text("Harc közben nem tanulható talent.","Talents cannot be learned in combat."),"COMBAT" end
    if self.transaction then return nil,self:Text("A tanulás eredményére várunk.","Waiting for the learning result."),"BUSY" end
    if group~=active(pet) then return nil,self:Text("Először aktiváld ezt a talentcsoportot.","Activate this talent group first."),"INACTIVE_GROUP" end
    local read,err=self:Read(pet,group)
    if read and read.learningBlocked then return nil,read.learningBlocked,"NATIVE_PREREQUISITE" end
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
-- Native glyph metadata is independent of spending talent points.
local function allocation(t)
    return {key=t.key,kind=t.kind,ranks=t.ranks,glyphs={}}
end
local function identity(pet,group)
    return tostring(UnitGUID(pet and "pet" or "player"))..":"..tostring(group)
end
function T:PendingLearning(pet,group)
    return self.unconfirmed and self.unconfirmed[identity(pet,group)]
end
function T:LiveClick(tab,index,delta)
    local read,err=self:Guard(self.pet,self.group or active(self.pet));if not read then return nil,err end
    local preview=self:Mode()
    if read.pending and not preview then return nil,"Pending preview points: Learn or Discard first" end
    if not preview and delta<0 then return nil,self:Text("Megtanult pont csak talentreset után vehető vissza.","Learned points require a talent reset.") end
    local target=self:Copy(allocation(preview and read.preview or read))
    if self:PendingLearning(self.pet,read.group) then
        return nil,self:Text("Ellenőrizd a megtanult pontokat, majd zárd le a függő kérést.","Review learned ranks and clear the pending request first.")
    end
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
    if read.pending then ResetGroupPreviewTalentPoints(self.pet,read.group) end
    local actual,reason=self:Read(self.pet,read.group)
    if not actual or actual.pending then return nil,reason or "Preview still pending" end
    if self.unconfirmed then self.unconfirmed[identity(self.pet,read.group)]=nil end
    self.message=nil;self.displayedPreview=nil
    return true
end
-- One native preview transaction. Restore the user's CVar on every exit,
-- including errors, and never claim completion before observed ranks match.
function T:Commit(template,pet,group,existingPreview)
    group=group or active(pet)
    self.learningAttempt=(self.learningAttempt or 0)+1
    self.lastLearning={schema=1,attempt=self.learningAttempt,pet=not not pet,group=group,phase="precheck"}
    local read,err,guardCode=self:Guard(pet,group)
    if not read then
        if guardCode then return self:LearningFailure(guardCode,err) end
        return self:LearningFailure("NATIVE_DATA",self:Text("A natív Talent-adatok nem olvashatók. Részletek: /glt diagnostics.","Native Talent data could not be read. Details: /glt diagnostics."),{error=err})
    end
    local record=self.lastLearning;record.key=read.key;record.budget=read.budget;record.unspent=read.unspent
    if type(template)~="table" or template.key~=read.key then return self:LearningFailure("WRONG_TREE",self:Text("A sablon másik Classhoz vagy petfához tartozik.","The template belongs to a different Class or pet tree.")) end
    if existingPreview and (template.guid and template.guid~=UnitGUID(pet and "pet" or "player") or template.group and template.group~=group) then
        return self:LearningFailure("CONTEXT_CHANGED",self:Text("Másik karakter, pet vagy talentcsoport aktív.","Character, pet or talent group changed."))
    end
    local outstanding=self:PendingLearning(pet,group)
    if outstanding then
        self.lastLearning=outstanding.diagnostic or self.lastLearning
        return nil,self:Text("A korábbi kérés még nincs visszaigazolva. Ellenőrizd a megtanult pontokat.","Previous request unconfirmed. Review learned ranks."),"UNCONFIRMED"
    end
    local ok,reason=self:Validate(allocation(template))
    if not ok then return self:LearningFailure("INVALID_TEMPLATE",self:Text("A Talent-sablon ellenőrzése sikertelen. Részletek: /glt diagnostics.","Talent template validation failed. Details: /glt diagnostics."),{error=reason}) end
    record.targetPoints=self:Total(template.ranks)
    if record.targetPoints>read.budget then return self:LearningFailure("POINTS",self:Text("Nincs elég szabad Talent-pont.","There are not enough unspent Talent points.")) end
    if read.pending and not existingPreview then return self:LearningFailure("PENDING_PREVIEW",self:Text("Előbb tanuld meg vagy vesd el a meglévő előnézetet.","Learn or discard the existing preview first."),self:LearningDifference(read,read,true)) end
    if existingPreview and (not read.pending or not same(template.ranks,read.preview.ranks)) then return self:LearningFailure("PREVIEW_CHANGED",self:Text("Az előnézet megváltozott; ellenőrizd újra.","The preview changed; review it again.")) end
    local additions=0
    for t,row in ipairs(template.ranks) do for i,n in ipairs(row) do
        if read.ranks[t][i]>n then return self:LearningFailure("RESET_REQUIRED",self:Text("Ez a kiosztás talentresetet igényel.","This allocation requires a talent reset."),self:LearningNode(template,read,t,i)) end
        additions=additions+n-read.ranks[t][i]
    end end
    if additions==0 then return self:LearningFailure("ALREADY_MATCH",self:Text("A talentek már megegyeznek. A glyphek külön alkalmazandók.","Talents already match. Apply glyphs separately.")) end
    if additions>read.unspent then return self:LearningFailure("POINTS",self:Text("Nincs elég szabad Talent-pont.","There are not enough unspent Talent points.")) end
    if type(GetCVar)~="function" or type(SetCVar)~="function" or type(AddPreviewTalentPoints)~="function"
        or type(ResetGroupPreviewTalentPoints)~="function" or type(LearnPreviewTalents)~="function" then
        return self:LearningFailure("API_UNAVAILABLE",self:Text("A natív Talent-tanulás API-ja nem érhető el.","The native Talent learning API is unavailable."))
    end
    local old=GetCVar("previewTalents")
    record.modeBefore=old
    local guid=UnitGUID(pet and "pet" or "player")
    local function contextValid() return not combat() and active(pet)==read.group and guid and UnitGUID(pet and "pet" or "player")==guid end
    local failureCode,failureMessage
    local function stop(code,message,details)
        failureCode=code;failureMessage=message
        for key,value in pairs(details or {}) do record[key]=value end
        error(code,0)
    end
    self.staging=true
    local completed,failure=pcall(function()
        if not contextValid() then stop("CONTEXT_CHANGED",self:Text("A karakter, a pet vagy az aktív Talent-csoport megváltozott. Ellenőrizd a valós kiosztást.","The character, pet or active Talent group changed. Check the live allocation.")) end
        record.phase="preview_mode"
        if not self:Mode() then SetCVar("previewTalents","1") end
        if not self:Mode() then stop("MODE_REJECTED",self:Text("A kliens nem kapcsolta be a Talent-előnézetet.","The client did not enable Talent preview.")) end
        if not existingPreview then
            record.phase="staging"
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
                                if not contextValid() then stop("CONTEXT_CHANGED",self:Text("A karakter, a pet vagy az aktív Talent-csoport megváltozott. Ellenőrizd a valós kiosztást.","The character, pet or active Talent group changed. Check the live allocation.")) end
                                AddPreviewTalentPoints(tab,read.map[tab][i],1,pet,read.group)
                                local observed,readError=self:Read(pet,read.group)
                                if not observed or not same(observed.preview.ranks,candidate.ranks) then
                                    record.error=readError
                                    stop("PREVIEW_REJECTED",self:Text("A kliens nem fogadta el a Talent-előnézetet. Részletek: /glt diagnostics.","The client rejected Talent preview. Details: /glt diagnostics."),self:LearningDifference(candidate,observed,true))
                                end
                                pending.ranks=candidate.ranks;left=left-1;progress=true
                            end
                        end
                    end end
                end
                if not progress then stop("DEPENDENCIES",self:Text("A Talent-előzmények alapján a kiosztás nem készíthető elő.","The allocation cannot be staged with these Talent prerequisites.")) end
            end
        end
        local check=self:Read(pet,read.group)
        if not check or not same(check.preview.ranks,template.ranks) then stop("PREVIEW_CHANGED",self:Text("Az előnézet megváltozott; ellenőrizd újra.","The preview changed; review it again."),self:LearningDifference(template,check,true)) end
        if not contextValid() then stop("CONTEXT_CHANGED",self:Text("A karakter, a pet vagy az aktív Talent-csoport megváltozott. Ellenőrizd a valós kiosztást.","The character, pet or active Talent group changed. Check the live allocation.")) end
        record.phase="native_request"
        LearnPreviewTalents(pet)
    end)
    local restored,restoreError=pcall(function()
        if tostring(GetCVar("previewTalents"))~=tostring(old) then SetCVar("previewTalents",old) end
        if tostring(GetCVar("previewTalents"))~=tostring(old) then error("previewTalents was not restored",0) end
    end)
    record.cvarRestored=restored
    if not restored then record.restoreError=tostring(restoreError):sub(1,240) end
    self.staging=nil
    if not completed then
        if not existingPreview and contextValid() then pcall(ResetGroupPreviewTalentPoints,pet,read.group) end
        record.error=record.error or tostring(failure):sub(1,240)
        return self:LearningFailure(failureCode or "NATIVE_ERROR",failureMessage or self:Text("A natív Talent-művelet hibával leállt. Részletek: /glt diagnostics.","The native Talent operation failed. Details: /glt diagnostics."))
    end
    self.transaction={pet=pet,group=read.group,key=read.key,ranks=self:Copy(template.ranks),elapsed=0,
        guid=guid,diagnostic=record}
    if self.events then self.events:Show() end
    if not restored then return self:LearningFailure("CVAR_RESTORE",self:Text("A tanulási kérés elküldve, de az előnézet kapcsolója nem állt vissza. Ellenőrizd a valós kiosztást és a kapcsolót.","Learning was requested, but the preview setting was not restored. Check the live allocation and preview setting.")) end
    record.code="REQUESTED";record.phase="awaiting_confirmation"
    return true,self:Text("Tanulás elküldve; kliens-visszaigazolásra várunk.","Learning requested; awaiting client confirmation.")
end
function T:WatchLateLearning()
    for id,waiting in pairs(self.unconfirmed or {}) do
        if waiting.polls>0 and identity(waiting.pet,waiting.group)==id and active(waiting.pet)==waiting.group then return true end
    end
    return false
end
function T:CheckTransaction(elapsed)
    local tx=self.transaction
    if not tx then
        -- A late update may confirm the original request, never re-send it.
        if not self.unconfirmed or not next(self.unconfirmed) then return end
        self.latePoll=(self.latePoll or 0)+(elapsed or 0)
        if elapsed and elapsed>0 and self.latePoll<.5 then return end
        self.latePoll=0
        for id,waiting in pairs(self.unconfirmed) do
            if identity(waiting.pet,waiting.group)==id and active(waiting.pet)==waiting.group then
                local actual=self:Read(waiting.pet,waiting.group)
                if elapsed and elapsed>0 then waiting.polls=math.max(0,(waiting.polls or 0)-1) end
                if actual and actual.key==waiting.key and same(actual.ranks,waiting.ranks) then
                    self.unconfirmed[id]=nil
                    if waiting.diagnostic then
                        self.lastLearning=waiting.diagnostic
                        waiting.diagnostic.code="CONFIRMED";waiting.diagnostic.phase="late_confirmation"
                    end
                    if self.group==waiting.group and (not not self.pet)==(not not waiting.pet) then
                        self:Message(self:Text("A kliens utólag visszaigazolta a talentpontokat.","Talent ranks confirmed after a delay."))
                    end
                end
            end
        end
        return
    end
    tx.elapsed=tx.elapsed+(elapsed or 0)
    if elapsed and elapsed>0 and tx.elapsed<(tx.nextCheck or 0) and tx.elapsed<8 then return end
    tx.nextCheck=tx.elapsed+.1
    local read=self:Read(tx.pet,tx.group)
    if tx.diagnostic then tx.diagnostic.elapsed=tx.elapsed end
    if read and read.key==tx.key and active(tx.pet)==tx.group and UnitGUID(tx.pet and "pet" or "player")==tx.guid and same(read.ranks,tx.ranks) then
        if tx.diagnostic then self.lastLearning=tx.diagnostic;tx.diagnostic.code="CONFIRMED";tx.diagnostic.phase="complete" end
        self.transaction=nil
        if tx.diagnostic and tx.diagnostic.cvarRestored==false then
            self:Message(self:Text("A Talent-kiosztás megegyezik. Az előnézet kapcsolóját külön ellenőrizd.","The Talent allocation matches. Check the preview setting separately."))
        else self:Message(self:Text("A talentek megtanulását a kliens visszaigazolta. A glyphek külön kezelendők.","The client confirmed the learned talents. Glyphs are applied separately.")) end
    elseif tx.elapsed>=8 then
        if tx.diagnostic then
            self.lastLearning=tx.diagnostic;tx.diagnostic.code="TIMEOUT";tx.diagnostic.phase="unconfirmed"
            if read and read.key==tx.key and UnitGUID(tx.pet and "pet" or "player")==tx.guid then
                for key,value in pairs(self:LearningDifference({key=tx.key,ranks=tx.ranks},read,false)) do tx.diagnostic[key]=value end
            end
        end
        self.unconfirmed=self.unconfirmed or {}
        tx.polls=44
        self.unconfirmed[tostring(tx.guid)..":"..tx.group]=tx
        self.transaction=nil;self:Message(self:Text("Nincs teljes visszaigazolás. Ellenőrizd a valós kiosztást. A kérés lezárása elveti a maradék előnézetet.","Learning was not fully confirmed. Review learned ranks. Clearing the request discards remaining preview points."))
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
