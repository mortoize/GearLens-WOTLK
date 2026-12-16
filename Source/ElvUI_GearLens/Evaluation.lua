local _,A=...
local legacyScore,legacyCompare=A.Score,A.Compare
local abs=math.abs
local rankSlots={[1]=1,[2]=2,[3]=3,[16]=4,[5]=5,[20]=5,[9]=6,[10]=7,[6]=8,[7]=9,[8]=10,
    [11]=11,[12]=12,[13]=13,[17]=13,[21]=13,[14]=14,[22]=14,[23]=14,[15]=15,[25]=15,[26]=15,[28]=15}
function A:RankSlot(item) return rankSlots[item.meta.inv] end
-- Immutable packed strings are content keys: replacing the table or a profile
-- value cannot leave a stale scale. Bounded session cache; never SavedVariables.
local scaleCache,scaleKeys,scaleNext={},{},1
local function ceilingFor(packed,wanted)
    local values=scaleCache[packed]
    if not values then
        values={};local index=0
        for value in packed:gmatch("[^,]+") do
            index=index+1;values[index]=tonumber(value) or 0
            if index==15 then break end
        end
        local old=scaleKeys[scaleNext];if old then scaleCache[old]=nil end
        scaleKeys[scaleNext]=packed;scaleCache[packed]=values;scaleNext=scaleNext%64+1
    end
    return values[wanted] or 0
end
function A:Usefulness(item,p,score)
    local wanted=self:RankSlot(item);local packed=(self.referenceScales or {})[p.id]
    if not packed or not wanted then return 0 end
    if type(packed)=="string" and #packed<=1024 and type(wanted)=="number"
        and wanted>=1 and wanted<=15 and wanted%1==0 then
        local ceiling=ceilingFor(packed,wanted)
        return ceiling>0 and math.min(1,math.max(0,score)/ceiling) or 0
    end
    -- Preserve extension hooks/unsupported shapes through the original parser.
    local index=0
    for value in packed:gmatch("[^,]+") do
        index=index+1
        if index==wanted then local ceiling=tonumber(value) or 0;return ceiling>0 and math.min(1,math.max(0,score)/ceiling) or 0 end
    end
    return 0
end
function A:SortClassRows(rows)
    table.sort(rows,function(x,y)
        if (x.fit or 0)~=(y.fit or 0) then return (x.fit or 0)>(y.fit or 0) end
        if x.class~=y.class then return x.class<y.class end
        return x.index<y.index
    end)
end

-- Live multipliers belong to the active build only. Other builds use their
-- documented reference talents with the same equipped raw stats.
local profileSkip={liveHealth=true,liveArmor=true,strengthMultiplier=true,agilityMultiplier=true,staminaMultiplier=true,
    armorMultiplier=true,strengthOffset=true,agilityOffset=true,staminaOffset=true,healthMultiplier=true,
    expertisePassive=true,dodgeOffset=true,parryOffset=true,advice=true,advicePlan=true,adviceNext=true,profileContexts=true}
function A:ProfileContext(p,c)
    if not c or not c.own or c.activeProfile==p.id then return c end
    c.profileContexts=c.profileContexts or {}
    if c.profileContexts[p.id] then return c.profileContexts[p.id] end
    local r={}
    for k,v in pairs(c) do if not profileSkip[k] then r[k]=v end end
    c.profileContexts[p.id]=r
    return r
end

local function prepare(item,p,c,pool,slot,details,baseline)
    c=A:ProfileContext(p,c)
    local cacheable=c and (c.revision or not c.own)
    local key,previous
    details=details~=false
    if cacheable then
        key=(c.own and tostring(c.revision) or "reference")..":"..p.id..":"..(item.meta.identity or item.id)..":"..tostring(slot or 0)..":"..table.concat(pool or {},",")
        local batch=baseline and A.comparisonBatch
        if batch and batch.baselineCache[key] then return batch.baselineCache[key] end
        previous=A.planCache and A.planCache[key]
        if previous and (not details or type(previous)=="table" and previous.total) then
            if batch and not batch.baselineCache[key] and (batch.baselineCount or 0)<64 then batch.baselineCache[key]=previous;batch.baselineCount=(batch.baselineCount or 0)+1 end
            return previous
        end
    end
    local result=A:PreparedModel(item,p,c,pool,slot)
    local batch=baseline and A.comparisonBatch
    if batch and key and not batch.baselineCache[key] and (batch.baselineCount or 0)<64 then batch.baselineCache[key]=result;batch.baselineCount=(batch.baselineCount or 0)+1 end
    if cacheable then
        A.planCache=A.planCache or {};A.planQueue=A.planQueue or {};A.planNext=A.planNext or 1
        -- A tooltip score needs one number; retain full loadouts only for an
        -- actual comparison. This also bounds player + inspect memory together.
        local stored=result.score
        if details then
            stored={score=result.score,total=result.total,other=result.other,divisor=result.divisor}
        end
        if not previous then
            local evict=A.planQueue[A.planNext];if evict then A.planCache[evict]=nil end
            A.planQueue[A.planNext]=key;A.planNext=A.planNext%48+1
        end
        A.planCache[key]=stored
    end
    return result
end

function A:Score(item,p,c,pool)
    if not c or not c.modelEnabled then return legacyScore(self,item,p,c,pool) end
    if not self:Eligible(item,p,c) then return end
    local result=prepare(item,p,c,pool,nil,false)
    return type(result)=="number" and result or result.score,{special=item.meta.special,meta=false}
end

function A:SetChange(candidate,baseline,slot,c,removed)
    if candidate.id~=baseline.id and (candidate.meta.set==1 or baseline.meta.set==1) then return true end
    if candidate.meta.set==baseline.meta.set and not removed[17] then return false end
    local old,new={},{}
    for s,actual in pairs(c.actualItems or {}) do
        local id=actual.item.meta.set
        if id~=0 then old[id]=(old[id] or 0)+1 end
        if s~=slot and not removed[s] and id~=0 then new[id]=(new[id] or 0)+1 end
    end
    if candidate.meta.set~=0 then new[candidate.meta.set]=(new[candidate.meta.set] or 0)+1 end
    for id in pairs(old) do new[id]=new[id] or 0 end
    for id,n in pairs(new) do
        for _,step in ipairs(self.setThresholds[id] or {}) do
            if ((old[id] or 0)>=step)~=(n>=step) then return true end
        end
    end
    return false
end

function A:Compare(candidate,baseline,slot,p,c,explain)
    if not c or not c.modelEnabled then return legacyCompare(self,candidate,baseline,slot,p,c,explain) end
    if not self:Eligible(candidate,p,c) or not self:Eligible(baseline,p,c) then return nil,"Nem használható e profilhoz" end
    local valid=false
    for _,s in ipairs(self.slotIDs[self.invLocations[candidate.meta.inv]] or {}) do if s==slot then valid=true end end
    if candidate.meta.inv==17 and c.titansGrip and slot==17 then valid=true end
    if not valid then return nil,"Más felszerelési hely" end
    if slot==17 and p.weaponRule=="shield" and candidate.meta.sub~=6 then return nil,"Pajzs szükséges" end
    if slot==17 and candidate.meta.c==2 and p.class~="WARRIOR" and p.class~="ROGUE" and p.class~="HUNTER" and
        p.class~="DEATHKNIGHT" and p.id~="ENH" then return nil,"Nem használható offhandként" end
    local mh=self:Item(c.equipped[16])
    if slot==17 and mh and mh.meta.inv==17 and not c.titansGrip then return nil,"Másik főkéz szükséges" end
    local clears=candidate.meta.inv==17 and slot==16 and not c.titansGrip
    local removed=clears and {[17]=true} or {}
    local conflict=self:SlotConflict(candidate,slot,c,removed);if conflict then return nil,conflict end
    local pool={candidate.enchant or 0,baseline.enchant or 0}
    for _,id in ipairs(pool) do if id~=0 and not self.enchantInfo[id] then return nil,"Enchantadat hiányzik" end end
    local pc=self:ProfileContext(p,c)
    local old,new=prepare(baseline,p,pc,pool,slot,true,true),prepare(candidate,p,pc,pool,slot)
    if clears and c.equipped[17] then
        local off=c.actualItems and c.actualItems[17]
        if not off then return nil,"Offhandadat hiányzik" end
        local common=self.CopyStats(old.other);self:AddStats(common,off.s,-1)
        -- The old setup keeps its prepared MH and actual OH; the new setup
        -- clears both. Both are measured against the identical empty pair.
        local oldCopy={};for k,v in pairs(old) do oldCopy[k]=v end;old=oldCopy
        local pairContext={};for k,v in pairs(pc) do pairContext[k]=v end
        pairContext.actualItems={};for s,v in pairs(pc.actualItems or {}) do if s~=17 then pairContext.actualItems[s]=v end end
        old.score=(self:Utility(old.total,p,self:EffectContext(pc,baseline,slot),baseline)-
            self:Utility(common,p,self:EffectContext(pairContext,nil,slot),baseline))/old.divisor
        pairContext.colors=self.CopyStats(pc.colors);self:GemColors(off.gems,pairContext.colors,-1)
        pairContext.gemCounts=self.CopyStats(pc.gemCounts)
        for _,id in pairs(off.gems) do pairContext.gemCounts[id]=(pairContext.gemCounts[id] or 0)-1 end
        new=self:PreparedModel(candidate,p,pairContext,pool,slot,common)
    end
    local delta=new.score-old.score
    local status=abs(delta)<0.000001 and "equal" or delta>0 and "upgrade" or "downgrade"
    local reason
    if p.role=="TANK" then
        local before,after=self:TankMetrics(old.total,p,pc),self:TankMetrics(new.total,p,pc)
        if before.crit<0.00001 and after.crit>0.00001 then status="downgrade";reason="def" end
    end
    if not reason and self:SetChange(candidate,baseline,slot,c,removed) then reason="set"
    elseif not reason and candidate.id~=baseline.id and (candidate.meta.special or baseline.meta.special or candidate.meta.inv==12) then reason="proc" end
    if not reason and candidate.id~=baseline.id then
        for _,id in ipairs(pool) do if id~=0 and not next(self:EnhancementStats(id)) then reason="proc";break end end
    end
    if not reason and (c.unknownEnhancements or c.unknownEffects or c.estimatedEffects or candidate.meta.unknownEffects or baseline.meta.unknownEffects or #(candidate.meta.effectBounds or {})>0 or #(baseline.meta.effectBounds or {})>0) then reason="adat" end
    if not reason and clears and c.actualItems and c.actualItems[17] and next(c.actualItems[17].gems) then reason="meta" end
    return {new=new.score,old=old.score,delta=delta,pct=old.score>0 and 100*delta/old.score or nil,
        status=status,reason=reason,uncertain=reason and reason~="def",partial=reason~=nil,clearsOffhand=clears}
end
