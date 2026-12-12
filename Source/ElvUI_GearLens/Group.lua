local _,A=...
local E=ElvUI and ElvUI[1]
-- Ranking owns its content snapshot. InspectData's revision still describes
-- every native commit, including timestamp/freshness-only notifications.
local rankFields={"guid","name","class","level","race","faction","activeGroup","pointsText","ranks","gear","specIndex","gearComplete","talentsComplete","captureVerified","captureGeneration"}
local function plain(t) return type(t)=="table" and getmetatable(t)==nil end
local function scalar(v)
    local k=type(v)
    return k=="nil" or k=="string" or k=="boolean" or
        (k=="number" and v==v and v~=math.huge and v~=-math.huge)
end
local function copyFlat(t)
    if not plain(t) then return end
    local result,n={},0
    for k,v in pairs(t) do
        n=n+1;if n>128 or not scalar(k) or not scalar(v) then return end
        result[k]=v
    end
    return result
end
local function sameFlat(a,b)
    if not plain(b) then return false end
    for k,v in pairs(a) do if b[k]~=v then return false end end
    for k,v in pairs(b) do if a[k]~=v then return false end end
    return true
end
local function copyData(value,depth,budget)
    if type(value)~="table" then return value,scalar(value) end
    if not plain(value) or depth>16 then return nil,false end
    local result={}
    for k,v in pairs(value) do if type(v)~="function" then
        budget.n=budget.n+1;if budget.n>8192 or not scalar(k) then return nil,false end
        local copy,ok=copyData(v,depth+1,budget);if not ok then return nil,false end
        result[k]=copy
    end end
    return result,true
end
local function sameData(before,value,depth)
    if type(before)~="table" then return before==value end
    depth=depth or 0;if not plain(value) or depth>16 then return false end
    for k,v in pairs(before) do if not sameData(v,value[k],depth+1) then return false end end
    for k,v in pairs(value) do if type(v)~="function" and before[k]==nil then return false end end
    return true
end
local function recordInput(r)
    if not r then return false end
    if not plain(r) or not plain(r.gems) then return end
    local input={equipment=copyFlat(r.equipment),gems={}}
    if not input.equipment then return end
    for _,k in ipairs(rankFields) do if not scalar(r[k]) then return end;input[k]=r[k] end
    local n=0
    for slot,ids in pairs(r.gems) do
        n=n+1;if n>32 or not scalar(slot) then return end
        local gems=copyFlat(ids);if not gems then return end
        input.gems[slot]=gems
    end
    return input
end
local function sameRecord(input,r)
    if input==false then return not r end
    if not plain(r) or not plain(r.gems) or not sameFlat(input.equipment,r.equipment) then return false end
    for _,k in ipairs(rankFields) do if input[k]~=r[k] then return false end end
    for slot,ids in pairs(input.gems) do if not sameFlat(ids,r.gems[slot]) then return false end end
    for slot in pairs(r.gems) do if input.gems[slot]==nil then return false end end
    return true
end
function A:GroupRankingInputs(item)
    local g=self.group;local I=self.inspect
    if not plain(g) or not plain(g.order) or not plain(g.members) or #g.order>40 or
        not I or type(I.GetProfessions)~="function" or not self.context or not self.ContextInputData then return end
    local context,contextOK=copyData(self:ContextInputData(self.context),0,{n=0})
    local candidate,candidateOK=copyData({id=item.id,enchant=item.enchant,meta=item.meta},0,{n=0})
    if not contextOK or not candidateOK then return end
    local input={inspect=I,professionGetter=I.GetProfessions,contextDataFunction=self.ContextInputData,context=self.context,
        contextRevision=self.context and self.context.revision,contextData=context,
        rankMember=self.RankMember,rankContext=self.ContextFromRecord,rankCompare=self.Compare,rankScore=self.Score,
        itemInfo=GetItemInfo,itemStats=GetItemStats,itemGem=GetItemGem,
        item=item,itemData=candidate,order={},members={}}
    for i,id in ipairs(g.order) do
        local member=g.members[id];if not plain(member) or not scalar(id) or input.members[id]~=nil then return end
        local data=recordInput(member.data);if data==nil then return end
        local skills=I:GetProfessions(id);local professions=skills and copyFlat(skills)
        if skills and not professions then return end
        input.order[i]=id;input.members[id]={name=member.name,self=member.self,data=data,professions=professions or false}
    end
    if #input.order~=#g.order then return end
    input.validatedGroup=g;input.validatedRevision=g.revision;input.validatedProfessions=I.professionRevision
    return input
end
function A:SameGroupRankingInputs(input,item,force)
    local g=self.group;local I=self.inspect
    if not input or not plain(g) or not plain(g.order) or not plain(g.members) or
        input.inspect~=I or input.professionGetter~=I.GetProfessions or input.contextDataFunction~=self.ContextInputData or input.context~=self.context or
        input.rankMember~=self.RankMember or input.rankContext~=self.ContextFromRecord or input.rankCompare~=self.Compare or input.rankScore~=self.Score or
        input.itemInfo~=GetItemInfo or input.itemStats~=GetItemStats or input.itemGem~=GetItemGem or
        input.contextRevision~=(self.context and self.context.revision) or
        not sameData(input.contextData,self:ContextInputData(self.context)) or #input.order~=#g.order then return false end
    item=item or input.item
    if not sameData(input.itemData,{id=item.id,enchant=item.enchant,meta=item.meta}) then return false end
    -- The native service increments these on every commit/profession write.
    -- They are freshness hints, never the mathematical ranking cache key.
    if not force and input.validatedGroup==g and input.validatedRevision==g.revision and
        input.validatedProfessions==I.professionRevision then return true end
    for i,id in ipairs(input.order) do
        local member=g.members[id];local before=input.members[id]
        if g.order[i]~=id or not plain(member) or member.name~=before.name or member.self~=before.self or
            not sameRecord(before.data,member.data) then return false end
        local skills=I:GetProfessions(id)
        if before.professions==false then if skills~=nil then return false end
        elseif not sameFlat(before.professions,skills) then return false end
    end
    input.validatedGroup=g;input.validatedRevision=g.revision;input.validatedProfessions=I.professionRevision
    return true
end
function A:RefreshGroupRankingState()
    local rank=self.groupRank;local g=self.group
    if rank then rank.currentGroup=g end
    for id,row in pairs(rank and rank.memberRows or {}) do
        local member=g and g.members[id];if member then row.state=member.state end
    end
end
local function currentOwner(owner,rank)
    local input=rank.inputs
    return not input or (input.inspect==owner.inspect and input.context==owner.context and
        input.rankMember==owner.RankMember and input.rankContext==owner.ContextFromRecord and
        input.rankCompare==owner.Compare and input.rankScore==owner.Score and
        input.itemInfo==GetItemInfo and input.itemStats==GetItemStats and input.itemGem==GetItemGem and
        input.contextRevision==(owner.context and owner.context.revision) and rank.currentGroup==owner.group)
end
local function pendingInputsCurrent(owner,rank,item)
    local input=rank.inputs;local settings=owner:Settings()
    -- In-flight results remain pending. Native callbacks and final publication
    -- perform the full content check; polling must not rescan the whole outfit.
    return rank.pending and input and currentOwner(owner,rank) and
        input.itemData.id==item.id and input.itemData.enchant==item.enchant and input.item.meta==item.meta and
        sameFlat(input.contextData.settings,settings.advice) and sameFlat(input.contextData.modelSettings,settings.model)
end
-- Publishing is independent of whether a score label is currently visible.
function A:PublishSharedScores(key)
    if self.LegacyCharacterScore then self:LegacyCharacterScore(key) end
    if self.CharacterScore then self:CharacterScore(key) end
end
function A:InitializeGroup()
    self.inspect=E.InspectData
    if self.inspect.RegisterMetricProvider then
        self.inspect:RegisterMetricProvider(self,function(owner,_,id) owner:PublishSharedScores(id) end)
    end
    self.inspect:Initialize();self.group=self.inspect:GetGroup()
    self.inspect:RegisterCallback(self,function(owner,event,id)
        if event=="METRIC" then
            if owner.UpdateCharacterScores then owner:UpdateCharacterScores() end
            return
        end
        if event=="PURGED" then
            if owner.ClearCharacterScoreCache then owner:ClearCharacterScoreCache() end
            owner.inspectCache=nil;owner.panelDetails=nil;owner:ReleaseGroupRanking();return
        end
        if event=="PROFESSIONS" and not (owner.group and owner.group.members[id]) and
            not (owner.inspectCache and owner.inspectCache.guid==id) and
            not (GameTooltip and GameTooltip.gearLensScoreGUID==id) then return end
        if (event=="UPDATE" or event=="PROFESSIONS") and id and not owner.inspect.RegisterMetricProvider then owner:PublishSharedScores(id) end
        owner.group=owner.inspect:GetGroup()
        if event=="GEAR_PENDING" and owner.group and owner.group.members[id] then owner:ReleaseGroupRanking() end
        local rank=owner.groupRank
        if rank and owner:SameGroupRankingInputs(rank.inputs,nil,true) then
            owner:RefreshGroupRankingState()
            -- Incomplete item metadata may recover without different gear.
            -- A running stable-input job must finish before a later retry.
            if not rank.pending and rank.missing>0 and id and owner.group.members[id] and
                (event=="UPDATE" or event=="PROFESSIONS") then owner:ReleaseGroupRanking() end
        else owner:ReleaseGroupRanking() end
        -- UPDATE/PROFESSIONS are revalidated by InspectContext; retain identical
        -- snapshots so repeated replies do not discard a running advice plan.
        local cached=owner.inspectCache
        if cached and cached.guid==id then
            local changed=event=="UPDATE" and not owner:SameInspectInputs(cached.sourceRecord,owner.inspect:GetCharacter(id))
            if changed or (event=="PROFESSIONS" and cached.professionRevision~=owner.inspect.professionRevision) then
                owner.inspectRenderRevision=(owner.inspectRenderRevision or 0)+1
            end
        end
        if event=="INSPECT_CLOSED" then owner.inspectCache=nil
        elseif event=="ROSTER" and cached and not (InspectFrame and InspectFrame:IsShown() and
            InspectFrame.unit and UnitGUID(InspectFrame.unit)==cached.guid) and
            not (owner.group and owner.group.members[cached.guid]) then owner.inspectCache=nil end
        if not id or owner.panelMember==id then owner.panelDetails=nil end
        if event=="ROSTER" and owner.panelMember and (not owner.group or not owner.group.members[owner.panelMember]) then owner.panelMember=nil end
        if event=="INSPECT_CLOSED" then owner:UpdateCharacterScores();return end
        if owner.ApplySettings and owner.card then owner:ApplySettings() end
    end)
    local previous=self.inspect.preparingMetrics
    self.inspect.preparingMetrics=true
    self:PublishSharedScores("player")
    for id,member in pairs(self.group and self.group.members or {}) do
        if member.data and not member.self then self:PublishSharedScores(id) end
    end
    self.inspect.preparingMetrics=previous
end
function A:RankMember(item,r)
    local s=r.data;if not s then return end
    if s.captureVerified==false or (self.inspect.captureEvidenceVersion==1 and (type(self.inspect.IsCaptureVerified)~="function" or not self.inspect:IsCaptureVerified(s))) then return nil,"data" end
    local c=r.self and self.context or self:ContextFromRecord(s);local p=c and self.byID[c.activeProfile]
    if not p or c.unknownEnhancements then return nil,"data" end
    if not self:Eligible(item,p,c) then return end
    for _,link in pairs(c.equipped) do if tonumber(link:match("item:(%d+)"))==item.id then return end end
    local best,slot
    for _,candidateSlot in ipairs(self:CandidateSlots(item,c)) do
        local old=self:Item(c.equipped[candidateSlot])
        if not old then
            local m={};for k,v in pairs(item.meta) do m[k]=v end
            m.s={};m.sockets={};m.bonus={};m.set=0;m.special=false;m.unique=false;m.limit=0
            old={id=0,enchant=0,meta=m,link="item:0:0:0:0:0:0:0:0:80"}
        end
        local result=self:Compare(item,old,candidateSlot,p,c)
        if result and (not best or (result.status~="downgrade" and best.status=="downgrade") or
            (result.status==best.status and (result.pct or result.delta)>(best.pct or best.delta))) then best=result;slot=candidateSlot end
    end
    if not best or best.uncertain or best.status~="upgrade" or best.delta<=0.000001 then return end
    return {name=r.name,p=p,state=r.state,pct=best.pct,delta=best.delta,status=best.status,
        reason=best.reason,uncertain=best.uncertain,slot=slot,fit=self:Usefulness(item,p,self:Score(item,p,c) or 0)}
end
local rankMember,rankContext,rankCompare,rankScore=A.RankMember,A.ContextFromRecord,A.Compare,A.Score
local function rankSliceClock(owner)
    if owner.RankMember~=rankMember or owner.ContextFromRecord~=rankContext or owner.Compare~=rankCompare or
        owner.Score~=rankScore or type(owner.CreateComparisonBatch)~="function" or
        type(owner.TooltipWorkYield)~="function" or type(debugprofilestop)~="function" then return end
    local now=debugprofilestop()
    if type(now)=="number" and scalar(now) then return now end
end
function A:GroupRanking(item)
    local g=self.group;if not g then return end
    local base=item.link..":"..(self.context and self.context.revision or 0)
    local previous=self.groupRank
    if previous and previous.base==base and ((previous.inputs and
        (pendingInputsCurrent(self,previous,item) or self:SameGroupRankingInputs(previous.inputs,item))) or
        (not previous.inputs and previous.legacyRevision==g.revision)) then
        self:RefreshGroupRankingState();return previous
    end
    self.groupRankingSerial=(self.groupRankingSerial or 0)+1
    local key=base..":"..self.groupRankingSerial
    self.groupRank={key=key,base=base,inputs=self:GroupRankingInputs(item),currentGroup=g,legacyRevision=g.revision,
        rows={},memberRows={},pending=true,total=#g.order,missing=0}
    self.groupRankingJob={item=item,key=key,index=1}
    self.rankWorker=self.rankWorker or CreateFrame("Frame")
    self.rankWorker:SetScript("OnUpdate",function(f)
        local job=A.groupRankingJob;local rank=A.groupRank;local group=A.group
        if not job or not rank or not group or rank.key~=job.key then f:SetScript("OnUpdate",nil);return end
        -- Native callbacks validate content; between members retain their
        -- current owner. Recheck all inputs before publishing the final sort.
        if not currentOwner(A,rank) or (rank.inputs and not pendingInputsCurrent(A,rank,job.item)) then
            A:ReleaseGroupRanking();return
        end
        -- Never borrow another consumer's currently active evaluator scope.
        if A.comparisonBatch~=nil then return end
        local guid=group.order[job.index];local r=guid and group.members[guid]
        if r then
            local row,why
            local now=rank.inputs and r.data and rankSliceClock(A)
            if job.thread and (not now or debugprofilestop~=job.clock or A.TooltipWorkYield~=job.yieldFunction) then
                A:ReleaseGroupRanking();return
            end
            if now then
                if not job.thread then
                    job.batch=A:CreateComparisonBatch(nil,nil)
                    job.clock=debugprofilestop;job.yieldFunction=A.TooltipWorkYield
                    job.thread=coroutine.create(function()return A:RankMember(job.item,r)end)
                end
                local batch,thread=job.batch,job.thread
                batch.thread=thread;batch.deadline=now+1
                A.comparisonBatch=batch
                local ok;ok,row,why=coroutine.resume(thread)
                local owned=A.comparisonBatch==batch
                if owned then A.comparisonBatch=nil end
                batch.thread=nil
                if not ok then
                    A:ReleaseGroupRanking()
                    if geterrorhandler then geterrorhandler()(row) else error(row,0) end
                    return
                end
                if not owned then A:ReleaseGroupRanking();return end
                if A.groupRankingJob~=job or A.groupRank~=rank then return end
                if coroutine.status(thread)~="dead" then return end
                job.thread=nil;job.batch=nil
            else
                -- Public RankMember and unknown wrappers retain their original
                -- synchronous call shape; no yield crosses a caller's pcall.
                row,why=A:RankMember(job.item,r)
            end
            if A.groupRankingJob~=job or A.groupRank~=rank then return end
            if not currentOwner(A,rank) then A:ReleaseGroupRanking();return end
            if row then row.state=r.state;rank.rows[#rank.rows+1]=row;rank.memberRows[guid]=row end
            if not r.data or why=="data" then rank.missing=rank.missing+1 end
            job.index=job.index+1;return
        end
        if rank.inputs and not A:SameGroupRankingInputs(rank.inputs,nil,true) then A:ReleaseGroupRanking();return end
        table.sort(rank.rows,function(a,b)
            if (a.pct or 0)~=(b.pct or 0) then return (a.pct or 0)>(b.pct or 0) end
            if a.fit~=b.fit then return a.fit>b.fit end
            return a.name<b.name
        end)
        rank.pending=false;A.groupRankingJob=nil;f:SetScript("OnUpdate",nil)
        if A.card and A.card.gearLensParent then A:RefreshAlt(A.card.gearLensParent) end
        if A.RefreshPanel then A:RefreshPanel() end
    end)
    return self.groupRank
end
function A:ReleaseGroupRanking()
    local had=self.groupRank~=nil
    self.groupRank=nil;self.groupRankingJob=nil
    if self.rankWorker then self.rankWorker:SetScript("OnUpdate",nil) end
    if had then self.planCache={};self.planQueue={};self.planNext=1 end
end
