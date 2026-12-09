local _,A=...
-- At most one owner and one inspected context, ten native rereads each.
-- This loads local item data only; InspectData remains the inspect owner.
local function key(c)
    local out={tostring(c.guid or "player"),tostring(c.level),tostring(c.class)}
    for slot=1,18 do out[#out+1]=tostring((c.equipped or {})[slot] or "") end
    return table.concat(out,"\030")
end
function A:RawAdviceIssueText(c)
    local out={}
    local labels={item="Tárgyadat nem olvasható",gem="Ismeretlen gemhatás",enchant="Ismeretlen enchant",
        ["socket-bonus"]="Socketbónusz nem olvasható",["socket-bonus-missing"]="Socketbónusz még hiányzik",
        ["socket-layout"]="A foglalatok adatai még hiányosak",["tooltip-empty"]="Itemtooltip még hiányzik"}
    for _,issue in ipairs(c and c.enhancementIssues or {}) do
        local name=GetItemInfo(issue.link) or ("Slot "..issue.slot)
        out[#out+1]=name..": "..self.L(labels[issue.kind] or labels.item)..(issue.id and (" ("..issue.id..")") or "")
        if #out==3 then break end
    end
    return #out>0 and table.concat(out,"; ") or nil
end
function A:RefreshRawAdviceContext(c)
    if c==self.context then self:RefreshContext();return self.context end
    if c and c.inspected and c.sourceRecord then
        local fresh=self:ContextFromRecord(c.sourceRecord)
        fresh.unit=c.unit;fresh.fromGuildCache=c.fromGuildCache
        if self.inspectCache==c then self.inspectCache=fresh end
        if self.panelDetails and self.panelDetails.context and self.panelDetails.context.sourceRecord==c.sourceRecord then self.panelDetails.context=fresh end
        if self.panel and self.panel.context and self.panel.context.sourceRecord==c.sourceRecord then self.panel.context=fresh end
        return fresh
    end
end
local update
local function arm(frame)
    if InCombatLockdown and InCombatLockdown() then
        frame:SetScript("OnUpdate",nil);frame.running=false;frame.waitingForCombat=true;return
    end
    frame.waitingForCombat=false;frame.elapsed=0;frame.running=true;frame:SetScript("OnUpdate",update)
end
update=function(frame,elapsed)
    frame.elapsed=(frame.elapsed or 0)+elapsed;if frame.elapsed<.3 then return end;frame.elapsed=0
    if InCombatLockdown and InCombatLockdown() then arm(frame);return end
    for _,kind in ipairs({"player","inspect"}) do
        local state=A.rawAdviceReads and A.rawAdviceReads[kind]
        if state and state.active then
            local c=kind=="player" and A.context or state.context
            local inUse=kind=="player" or A.inspectCache==c or (A.panel and A.panel:IsShown() and A.panel.context==c)
            if not inUse or not c or key(c)~=state.key or not c.unknownEnhancements then state.active=false
            else
                state.attempts=state.attempts+1
                local fresh=A:RefreshRawAdviceContext(c)
                state.context=fresh or c
                if not fresh or not fresh.unknownEnhancements or state.attempts>=10 then state.active=false end
                if kind=="player" and A.ApplySettings then A:ApplySettings()
                elseif A.RefreshPanel then A:RefreshPanel() end
            end
        end
    end
    local active=false;for _,state in pairs(A.rawAdviceReads or {}) do if state.active then active=true end end
    if not active then frame:SetScript("OnUpdate",nil);frame.running=false end
end
function A:ScheduleRawAdviceRead(c,reset)
    if not c then return end
    local kind=c.inspected and "inspect" or "player"
    local state=self.rawAdviceReads and self.rawAdviceReads[kind]
    if not c.unknownEnhancements then if state and state.key==key(c) then state.active=false end;return end
    if c.inspected and not c.sourceRecord then return end
    self.rawAdviceReads=self.rawAdviceReads or {}
    local identity=key(c)
    if not state or reset or state.key~=identity then
        state={key=identity,context=c,attempts=0};self.rawAdviceReads[kind]=state
    end
    state.context=c;state.active=state.attempts<10
    if not state.active then return end
    if not self.rawAdviceFrame then
        self.rawAdviceFrame=CreateFrame("Frame");self.rawAdviceFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        self.rawAdviceFrame:SetScript("OnEvent",function(frame) if frame.waitingForCombat then arm(frame) end end)
    end
    if not self.rawAdviceFrame.running then
        arm(self.rawAdviceFrame)
    end
end
