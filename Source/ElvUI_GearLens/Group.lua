local _,A=...
local E=ElvUI and ElvUI[1]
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
        owner:ReleaseGroupRanking()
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
function A:GroupRanking(item)
    local g=self.group;if not g then return end
    local key=item.link..":"..g.revision..":"..(self.context and self.context.revision or 0)
    if self.groupRank and self.groupRank.key==key then return self.groupRank end
    self.groupRank={key=key,rows={},pending=true,total=#g.order,missing=0}
    self.groupRankingJob={item=item,key=key,index=1}
    self.rankWorker=self.rankWorker or CreateFrame("Frame")
    self.rankWorker:SetScript("OnUpdate",function(f)
        local job=A.groupRankingJob;local rank=A.groupRank;local group=A.group
        if not job or not rank or not group or rank.key~=job.key then f:SetScript("OnUpdate",nil);return end
        local guid=group.order[job.index];local r=guid and group.members[guid]
        if r then
            local row,why=A:RankMember(job.item,r);if row then rank.rows[#rank.rows+1]=row end
            if not r.data or why=="data" then rank.missing=rank.missing+1 end
            job.index=job.index+1;return
        end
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
