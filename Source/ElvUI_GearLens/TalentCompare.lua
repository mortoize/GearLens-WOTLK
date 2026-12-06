local _,A=...
local T=A.Talents
local function active(pet) return GetActiveTalentGroup and GetActiveTalentGroup(false,pet) or 1 end
function T:ComparisonStorage(create)
    if ElvUI_GearLensTalentCompare==nil and create then ElvUI_GearLensTalentCompare={schema=1,targets={}} end
    local db=ElvUI_GearLensTalentCompare
    if type(db)=="table" and db.schema==1 and type(db.targets)=="table" then return db end
    if db~=nil then return nil,self:Text("Az összehasonlítás mentése nem olvasható; az adatokat megőriztük.","Comparison storage cannot be read; existing data was preserved.") end
end
function T:ComparisonKey(pet,group,key)
    if not key then if pet then key=self:PetKey() else key=select(2,UnitClass("player")) end end
    if not key then return end
    return pet and ("pet:"..key) or ("character:"..key..":"..tostring(group or active(false)))
end
function T:ComparisonTarget(read)
    if not read then return end
    local db=self:ComparisonStorage(false)
    local target=db and db.targets[self:ComparisonKey(read.pet,read.group,read.key)]
    if type(target)=="table" and target.key==read.key and target.kind==read.kind and self:Validate(target)
        and type(target.name)=="string" and type(target.description)=="string" then return target end
end
function T:PinComparison(template)
    local ok,reason=self:Validate(template);if not ok then return nil,reason end
    local pet=template.kind=="pet"
    local key;if pet then key=self:PetKey() else key=select(2,UnitClass("player")) end
    if template.key~=key then return nil,self:Text("Másik kaszt vagy petfa nem hasonlítható össze.","Cannot compare a different class or pet tree.") end
    local group=pet and active(true) or (not self.pet and self.group or self.lastCharacterGroup) or active(false)
    if not pet and group>(GetNumTalentGroups and GetNumTalentGroups() or 1) then return nil,"Talent group is not unlocked" end
    local read,err=self:Read(pet,group);if not read then return nil,err end
    local db,failure=self:ComparisonStorage(true);if not db then return nil,failure end
    -- Keep an independent snapshot: editing/deleting a library row cannot
    -- silently change a pinned goal. No learning, glyph use or spec activation.
    db.targets[self:ComparisonKey(pet,group,key)]=self:Copy(template)
    self:Live(pet,group);return true
end
function T:ClearComparison()
    local db=self:ComparisonStorage(false)
    local key=self:ComparisonKey(self.pet,self.group)
    if db and key then db.targets[key]=nil end
    self:Refresh()
end
function T:Compare(read,target)
    if not read or not target or read.key~=target.key or read.kind~=target.kind then return end
    local valid=self:Validate(target);if not valid then return end
    local diff={target=target,read=read,nodes={},changed=0,missing=0,extra=0,glyphs={},glyphTypes={}}
    for tab,tree in ipairs(self.trees[read.key]) do
        diff.nodes[tab]={}
        for i in ipairs(tree.nodes) do
            local current=read.ranks[tab][i];local goal=target.ranks[tab][i];local delta=goal-current
            diff.nodes[tab][i]={current=current,target=goal,delta=delta}
            if delta~=0 then diff.changed=diff.changed+1 end
            diff.missing=diff.missing+math.max(0,delta);diff.extra=diff.extra+math.max(0,-delta)
        end
    end
    diff.reset=diff.extra>0;diff.targetTotal,diff.targetTotals=self:Total(target.ranks)
    diff.overBudget=diff.targetTotal>(read.budget or 0)
    if read.kind=="pet" then return diff end
    if not read.sockets then
        diff.glyphUnavailable=true
        for slot=1,6 do diff.glyphs[slot]={current=read.glyphs[slot] or 0,state="unavailable"} end
        return diff
    end
    -- Match sets separately by type. Same glyphs in another slot order agree.
    -- Zero in a historical/personal target means unspecified, not a demand to
    -- destroy an installed glyph. Prefer empty enabled slots for missing goals.
    for kind=1,2 do
        local need,order,candidates={}, {}, {}
        local summary={matched=0,required=0,unknown=0,missing=0,locked=0};diff.glyphTypes[kind]=summary
        for slot=kind,6,2 do
            local effect=target.glyphs[slot] or 0
            if effect>0 then need[effect]=(need[effect] or 0)+1;order[#order+1]=effect;summary.required=summary.required+1
            else summary.unknown=summary.unknown+1 end
        end
        for slot=kind,6,2 do
            local effect=read.glyphs[slot] or 0;local socket=read.sockets and read.sockets[slot]
            local entry={current=effect,type=kind,locked=socket and not socket.enabled,state="unknown"};diff.glyphs[slot]=entry
            if not socket or socket.unavailable then entry.state="unavailable";diff.glyphUnavailable=true
            elseif effect>0 and (need[effect] or 0)>0 then
                entry.target=effect;entry.state="match";need[effect]=need[effect]-1;summary.matched=summary.matched+1
            else candidates[#candidates+1]=slot end
        end
        table.sort(candidates,function(a,b)
            local x,y=diff.glyphs[a],diff.glyphs[b]
            local xs=x.locked and 2 or x.current==0 and 0 or 1;local ys=y.locked and 2 or y.current==0 and 0 or 1
            if xs~=ys then return xs<ys end;return a<b
        end)
        local nextSlot=1
        for _,effect in ipairs(order) do
            if (need[effect] or 0)>0 then
                need[effect]=need[effect]-1;summary.missing=summary.missing+1
                local slot=candidates[nextSlot];nextSlot=nextSlot+1
                if slot then
                    local entry=diff.glyphs[slot];entry.target=effect
                    entry.state=entry.locked and "locked" or entry.current==0 and "missing" or "different"
                    entry.different=not entry.locked
                    if entry.locked then summary.locked=summary.locked+1 end
                end
            end
        end
    end
    return diff
end
function T:CompareTemplate(template)
    if not template then return end
    local pet=template.kind=="pet"
    if template.key~=(pet and self:PetKey() or select(2,UnitClass("player"))) then return end
    local group=pet and active(true) or (not self.pet and self.group or self.lastCharacterGroup) or active(false)
    local read,err=self:Read(pet,group);if not read then return nil,err end
    return self:Compare(read,template)
end
function T:ComparisonSummary(diff,compact)
    local s=diff.changed..(compact and " talent · +" or self:Text(" eltérő talent · +"," differing talents · +"))..diff.missing.." / −"..diff.extra
    if not compact then s=s..self:Text(" pont"," points") end
    if diff.reset then s=s..(compact and " · Reset" or self:Text(" · Újraosztás szükséges"," · Reset required")) end
    if diff.overBudget then s=s..(compact and self:Text(" · Pontkeret!"," · Budget!") or self:Text(" · A célhoz még nincs elég pont"," · Target exceeds available points")) end
    if diff.read.pending then s=s..(compact and " · Preview!" or self:Text(" · A preview még nincs megtanulva"," · Preview not learned yet")) end
    if diff.glyphUnavailable then s=s..self:Text(" · Glyphadatok nem érhetők el"," · Glyph data unavailable") end
    for kind,summary in ipairs(diff.glyphTypes) do
        s=s.." · "..(kind==1 and "Major " or "Minor ")..summary.matched.."/"..summary.required
        if summary.unknown>0 then s=s.." (?"..summary.unknown..")" end
        if summary.locked>0 then s=s..self:Text(" [zárt: "," [locked: ")..summary.locked.."]" end
    end
    return s
end
function T:TemplateStatus(template)
    if template.status=="guide" then return self:Text("Warmane · korábbi guide","Warmane · prior guide") end
    if template.status=="historical" then return self:Text("Történeti Warmane · nem igazolt BiS","Historical Warmane · unverified BiS") end
    if template.status=="reference" then return self:Text("Referencia · nem igazolt Warmane BiS","Reference · unverified Warmane BiS") end
    return self:Text("Saját / importált terv","Personal / imported plan")
end
function T:GlyphName(effect)
    local g=self.glyphs[effect or 0]
    return g and (GetSpellInfo(effect) or g.name) or (effect or 0)>0 and (GetSpellInfo(effect) or tostring(effect)) or self:Text("Üres / ismeretlen","Empty / unknown")
end
function T:GlyphComparisonTooltip(entry)
    if entry.state=="unavailable" then GameTooltip:AddLine(self:Text("A kliens foglalattípusa még nem ismert; itt nem alkalmazható glyph.","The native socket type is unavailable; glyph application is disabled."),1,.7,.3,true) end
    GameTooltip:AddLine(self:Text("Jelenlegi: ","Current: ")..self:GlyphName(entry.current),.85,.88,.92,true)
    if entry.target then
        GameTooltip:AddLine(self:Text("Sablon szerint: ","Template: ")..self:GlyphName(entry.target),1,.6,.4,true)
        if entry.current~=entry.target then
            local g=self.glyphs[entry.target];local count=g and g.item and GetItemCount and GetItemCount(g.item,false)
            GameTooltip:AddLine(count and (self:Text("Táskában: ","In bags: ")..count) or self:Text("A táskában lévő mennyiség nem ismert.","Bag quantity is unknown."),.75,.8,.9,true)
        end
    else GameTooltip:AddLine(self:Text("A sablon ehhez nem ad meg ellenőrizhető célt.","The template has no verifiable target for this slot."),.8,.8,.8,true) end
    if entry.locked then GameTooltip:AddLine(self:Text("A foglalat ezen a szinten még zárt.","This socket is locked at your level."),1,.7,.3,true) end
end
