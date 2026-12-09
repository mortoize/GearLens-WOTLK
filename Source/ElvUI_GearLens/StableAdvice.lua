local _,A=...
-- Character-local enhancement targets. No inspect records, equipment catalog,
-- GLS, or settings are copied into this store. Targets change only on New Plan.
local function copy(t)
    if type(t)~="table" then return t end
    local r={};for k,v in pairs(t) do r[k]=copy(v) end;return r
end
local function encode(value)
    if type(value)~="table" then return type(value)..":"..tostring(value) end
    local keys,out={},{}
    for k in pairs(value) do keys[#keys+1]=k end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    for _,k in ipairs(keys) do out[#out+1]=tostring(k).."="..encode(value[k]) end
    return "{"..table.concat(out,";").."}"
end
function A:AdvicePlanIdentity(c)
    if not c then return end
    local id=c.guid
    if not id and c==self.context then id=UnitGUID and UnitGUID("player") end
    if not id then return end
    local group=c.sourceRecord and c.sourceRecord.activeGroup or c.activeGroup
    if not group and not c.inspected and GetActiveTalentGroup then group=GetActiveTalentGroup() end
    return tostring(id)..":"..tostring(group or 1)
end
function A:AdvicePlanStore()
    if type(ElvUI_GearLensPlans)~="table" then ElvUI_GearLensPlans={version=1,plans={},serial=0} end
    local db=ElvUI_GearLensPlans
    if type(db.plans)~="table" then db.plans={} end
    db.serial=tonumber(db.serial) or 0
    local own=UnitGUID and UnitGUID("player")
    if own then db.owner=tostring(own) end
    return db
end
function A:AdviceItemIdentity(item)
    if not item then return "empty" end
    local fields={};local payload=(item.link or ""):match("item:([^|]+)") or tostring(item.id)
    for value in (payload..":"):gmatch("([^:]*):") do fields[#fields+1]=value end
    -- Enhancement fields are progress, not a change of equipment identity.
    for i=2,6 do fields[i]="0" end
    return table.concat(fields,":")..encode({s=item.meta.s,sockets=item.meta.sockets,bonus=item.meta.bonus,
        inv=item.meta.inv,c=item.meta.c,sub=item.meta.sub,q=item.meta.q,level=item.meta.level})
end
function A:AdvicePlanBasis(c)
    local glyphs,known=self:AdviceGlyphs(c);local settings=self:Settings()
    local professions={};for id,rank in pairs(c.skills or {}) do if rank>0 then professions[id]=true end end
    return encode({version=self.capAdviceVersion,profile=c.activeProfile,level=c.level,class=c.class,race=c.race,
        talents=c.talents,skills=professions,glyphs=glyphs,glyphsKnown=known,reported=c.professionsReported,
        raidSpellHit=c.raidSpellHit,raidHaste=c.raidHaste,heroicPresence=c.heroicPresence,
        targetLevel=c.targetLevel,baseDefenseSkill=c.baseDefenseSkill,stance=c.adviceStance,battleBonus=c.battleStanceArpBonus,seal=c.sealOfVengeance,
        arpMode=settings.advice.arpMode,hasteTargets=settings.advice.hasteTargets,
        healMode=settings.advice.healMode,utilityEnchants=settings.advice.utilityEnchants,
        excludeHonorEnchants=settings.advice.excludeHonorEnchants~=false,enchantSources=self.enchantSourceVersion,
        excludePvpCurrencyEnchants=settings.advice.excludePvpCurrencyEnchants~=false,
        model=settings.model,quality=settings.qualities})
end
function A:GetAdviceTarget(c)
    local key=self:AdvicePlanIdentity(c)
    if not key then return end
    local record=self:AdvicePlanStore().plans[key]
    if type(record)=="table" and record.version==1 and type(record.items)=="table" and type(record.status)=="table" then return record end
end
function A:SaveAdviceTarget(c,plan,status)
    local key=self:AdvicePlanIdentity(c);if not key then return end
    local db=self:AdvicePlanStore();db.serial=db.serial+1
    local record={version=1,serial=db.serial,basis=self:AdvicePlanBasis(c),profile=c.activeProfile,
        created=time and time() or 0,items={},steps={},ranks=copy(c.skills),status=copy(status)}
    local before=self:AdviceEquipment(c)
    if c.inspected and not c.professionsReported and c.unknownProfessions then record.estimatedSkills=copy(before.skills) end
    for slot,a in pairs(plan.actualItems) do
        local old=before.actualItems[slot]
        record.items[slot]={key=self:AdviceItemIdentity(a.item),gems=copy(a.gems),enchant=a.item.enchant}
        for index,id in pairs(a.gems) do if old and old.gems[index]~=id then
            record.steps[#record.steps+1]={slot=slot,index=index,id=id}
        end end
        if old and old.item.enchant~=a.item.enchant then record.steps[#record.steps+1]={slot=slot,id=a.item.enchant} end
    end
    db.plans[key]=record
    local count,oldest,oldSerial=0,nil,math.huge
    local function protected(id)
        for _,guid in pairs({db.owner,self.panelMember,self.inspectCache and self.inspectCache.guid}) do
            local prefix=tostring(guid)..":"
            if id:sub(1,#prefix)==prefix then return true end
        end
    end
    for id,r in pairs(db.plans) do
        count=count+1
        if id~=key and not protected(id) and (r.serial or 0)<oldSerial then oldest,oldSerial=id,r.serial or 0 end
    end
    if count>64 and oldest then db.plans[oldest]=nil end
    return record
end
function A:AdviceTargetState(c,record)
    record=record or self:GetAdviceTarget(c);if not record then return end
    local stale=record.basis~=self:AdvicePlanBasis(c)
    -- Cutting the next gem can raise a profession skill. That does not undo a
    -- valid target; a lost profession/rank remains a reason to recheck it.
    for id,rank in pairs(record.ranks or {}) do if ((c.skills or {})[id] or 0)<rank then stale=true end end
    local done,total=0,0;local plannedSteps={};local sourceBlocked=false
    for _,step in ipairs(record.steps) do
        total=total+1;local a=c.actualItems[step.slot]
        plannedSteps[step.slot..":"..tostring(step.index or "enchant")]=true
        local value=a and a.item.enchant
        if a and step.index then value=a.gems[step.index] end
        if a and self:AdviceItemIdentity(a.item)==(record.items[step.slot] or {}).key and value==step.id then done=done+1 end
    end
    for slot=1,18 do
        local a=c.actualItems[slot];local target=record.items[slot]
        if (a and self:AdviceItemIdentity(a.item) or "empty")~=(target and target.key or "empty") then stale=true end
        if a and target then
            if self:AdviceEnchantExcluded(target.enchant,a.item,self.byID[c.activeProfile],c) then
                stale=true;sourceBlocked=true
            end
            for index,id in pairs(target.gems) do
                if a.gems[index]~=id and not plannedSteps[slot..":"..index] then total=total+1 end
            end
            if a.item.enchant~=target.enchant and not plannedSteps[slot..":enchant"] then total=total+1 end
        end
    end
    return {record=record,stale=stale,sourceBlocked=sourceBlocked,done=done,total=total,complete=done==total and not stale}
end
function A:ProjectAdviceTarget(c,record)
    local progress=self:AdviceTargetState(c,record)
    local status=copy(record.status);status.locked=true;status.stale=progress.stale
    status.partial=status.partial or c.unknownEffects or c.estimatedEffects or c.unknownProfessions
    status.conditional=status.conditional or status.partial
    local plan=self:NewCapAdvicePlan(c)
    if c.inspected and not c.professionsReported and record.estimatedSkills then
        plan.skills=copy(plan.skills)
        for id,rank in pairs(record.estimatedSkills) do plan.skills[id]=math.max(plan.skills[id] or 0,rank) end
    end
    for slot,a in pairs(plan.actualItems) do
        local target=record.items[slot]
        if target and self:AdviceItemIdentity(a.item)==target.key then a.gems=copy(target.gems);a.item.enchant=target.enchant end
    end
    plan.colors={};plan.gemCounts={}
    for _,a in pairs(plan.actualItems) do
        self:GemColors(a.gems,plan.colors)
        for _,id in pairs(a.gems) do plan.gemCounts[id]=(plan.gemCounts[id] or 0)+1 end
    end
    self:RefreshAdviceTotals(plan)
    if progress.stale then status.ready=false
    else
        local p=self:AdviceProfile(plan)
        status.critRisk=self:AdviceCritRisk(plan.totals,p,plan);status.metaActive=true
        local head=plan.actualItems[1]
        if head then for index,color in ipairs(self:SocketColors(head.item,plan)) do if color==1 then
            local id=head.gems[index]
            status.metaActive=id and self:MetaApproved(id,p) and self:MetaActive(id,plan.colors) or false
        end end end
        status.ready=status.critRisk<.000001 and status.metaActive
        for _,goal in ipairs(status.goals or {}) do
            goal.value=plan.totals[goal.stat] or 0;goal.deficit=math.max(0,goal.need-goal.value)
            if goal.deficit>.000001 then status.ready=false end
        end
    end
    local before=self:AdviceEquipment(c);local results={}
    for slot=1,18 do
        local a=before.actualItems[slot];local target=record.items[slot]
        local r=a and target and self:AdviceItemIdentity(a.item)==target.key and self.CapSlotResult(before,plan,slot,status) or nil
        -- Changed build/profession/equipment is explicitly stale. Keep its
        -- targets in the audit table, but do not issue unsafe live replacements.
        if progress.stale and a then
            r=r or {gems={},checkEnchant=false,basis="outfit-cap-first",capStatus=status}
            r.gems={};r.enchant=nil;r.planStale=true
        end
        results[slot]=r or false
    end
    c.capAdviceStatus=status;c.capAdviceFinal=plan;c.capAdviceKey=self:CapAdviceKey(c);c.adviceNext=19
    c.adviceTargetProgress=progress;c.advicePlan=nil
    local cache=c==self.context and self.advice or c.advice
    cache=cache or {};for slot=1,18 do cache[slot]=results[slot] end
    if c==self.context then self.advice=cache else c.advice=cache end
    return cache
end
local calculate=A.EnsureSlotAdvice
function A:EnsureSlotAdvice(slot,c)
    c=c or self.context
    if not self:AdviceAvailable(c) then return end
    local target=self:GetAdviceTarget(c)
    if target then
        local key=self:CapAdviceKey(c)
        local cache=c==self.context and self.advice or c.advice
        if c.capAdviceKey~=key or not cache or cache[slot]==nil or
            not c.adviceTargetProgress or c.adviceTargetProgress.record~=target then cache=self:ProjectAdviceTarget(c,target) end
        return cache[slot] or nil
    end
    local result=calculate(self,slot,c)
    if c.capAdviceFinal and c.capAdviceStatus then
        target=self:SaveAdviceTarget(c,c.capAdviceFinal,c.capAdviceStatus)
        if target then result=self:ProjectAdviceTarget(c,target)[slot] end
    end
    return result or nil
end
function A:NewAdviceTarget(c)
    c=c or self.context;if not c then return end
    if c.unknownEnhancements and self.RefreshRawAdviceContext then
        c=self:RefreshRawAdviceContext(c) or c
        self:ScheduleRawAdviceRead(c,true)
    end
    local key=self:AdvicePlanIdentity(c);if key then self:AdvicePlanStore().plans[key]=nil end
    if self.CancelTooltipWork then self:CancelTooltipWork() end
    c.capAdviceKey=nil;c.capAdviceStatus=nil;c.capAdviceFinal=nil;c.adviceTargetProgress=nil;c.adviceWanted=nil;c.adviceWaiters=nil
    if c==self.context then self.advice={};self.advicePending=true else c.advice={} end
    self.panelDetails=nil
    if self.RefreshPanel then self:RefreshPanel() end
    if c==self.context and self.StartAdvice then self:StartAdvice() end
    if self.UpdateAdviceSummary then self:UpdateAdviceSummary() end
end
local rows=A.AdviceRows
function A:AdviceRows(item,c,slot,r)
    if r and r.planStale then
        local text=A.L("A rögzített terv elavult. Az ellenőrzőablakban válassz Új tervet.")
        return {{left="|cffffcf60"..text.."|r",label=A.L("Rögzített terv"),value=text,status="stale"}}
    end
    return rows(self,item,c,slot,r)
end
local capLines=A.CapAdviceLines
function A:CapAdviceLines(c)
    if c and c.capAdviceStatus and c.capAdviceStatus.stale then
        return {{label=A.L("Rögzített terv"),value=A.L("Elavult terv · Új terv szükséges"),status="conditional"}}
    end
    return capLines(self,c)
end
