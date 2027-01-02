local _, A = ...
local max=math.max
local invType={[1]=1,[2]=2,[3]=3,[16]=4,[5]=5,[20]=5,[9]=6,[10]=7,[6]=8,[7]=9,[8]=10,
 [11]=11,[12]=12,[13]=13,[14]=13,[17]=13,[21]=13,[22]=13,[23]=13,[15]=14,[25]=14,[26]=14,[28]=14}
local metaExtra={[41380]={armorPct=0.02}}
local paletteCache={}
function A:BetterPlan(value,crit,bestValue,bestCrit,meta,bestMeta)
    if crit and bestCrit and math.abs(crit-bestCrit)>0.000001 then return crit<bestCrit end
    if meta and bestMeta and meta~=bestMeta then return meta>bestMeta end
    return not bestValue or value>bestValue+0.000001
end

function A:EnhancementStats(effect)
    local rules=self.enchantInfo[effect]
    local result=self.CopyStats(rules and rules[1].s or {})
    for key,value in (self.enhancementFlat[effect] or ""):gmatch("([^,:]+):([^,]+)") do result[key]=tonumber(value) end
    if result.armor then result.bonusarmor=(result.bonusarmor or 0)+result.armor;result.armor=nil end
    if effect==3847 then result.defskill=25;result.stamPct=0.02
    elseif effect==3883 then result.defskill=13;result.stamPct=0.01
    elseif effect==3365 then result.parryPct=4 end
    return result
end
function A:GemColors(ids,counts,sign)
    counts=counts or {};sign=sign or 1
    for _,id in pairs(ids or {}) do
        local g=self.gemInfo[id]
        if g and g.color~=1 then
            for n,bit in ipairs({2,4,8}) do if self.HasFlag(g.color,bit) then counts[n+1]=(counts[n+1] or 0)+sign end end
        end
    end
    return counts
end
function A:MetaActive(id,counts)
    local g=self.gemInfo[id];if not g then return false end
    if g.color~=1 or not self.metaConditions[g.condition] then return false end
    for _,r in ipairs(self.metaConditions[g.condition] or {}) do
        local left=counts[r[1]] or 0;local right=r[3]>0 and (counts[r[3]] or 0) or r[4]
        if r[2]==2 then if not (left<right) then return false end
        elseif r[2]==3 then if not (left>right) then return false end
        elseif r[2]==5 then if not (left>=right) then return false end
        else return false end
    end
    return true
end
function A:MetaApproved(id,p)
    if p.role=="TANK" then return id==41380 or (id==41396 and p.weaponRule=="shield") end
    if p.role=="HEAL" then
        return id==41401 or ((p.id=="DISC" or p.id=="HOLYPR" or p.id=="RESTODR" or p.id=="RESTOSH") and id==41333) or
            ((p.id=="HOLYPR" or p.id=="RESTOSH") and id==41376)
    end
    if p.class=="DEATHKNIGHT" then return id==41285 or id==41398 end
    if p.weights.sp and not p.weights.dps then return id==41285 or (p.id=="ARCANE" and id==41333) end
    return id==41398
end
function A:MetaChoices(p,c,slot)
    local actual=c and c.actualItems and c.actualItems[slot]
    local current
    for _,id in pairs(actual and actual.gems or {}) do
        if self.gemInfo[id] and self.gemInfo[id].color==1 and self:MetaApproved(id,p) and self:GemAllowed(id,c,slot,{}) then
            if self:MetaActive(id,c.colors or {}) then return {id} end
            current=id
        end
    end
    local preferred=self:PreferredMeta(p)
    -- Mana procs, critical-heal effects and intellect multipliers are not
    -- interchangeable flat stats. Use a guide default, preserve valid choices.
    if p.class=="DEATHKNIGHT" and p.role=="DPS" then return {41285,41398} end
    if current and current~=preferred then return {current,preferred} end
    return {current or preferred}
end
function A:MetaQuality(item,ids,c,slot,p)
    local counts=self:GemColors(ids,self.CopyStats(c and c.colors or {}))
    local worn=c and c.actualItems and c.actualItems[slot]
    if worn then self:GemColors(worn.gems,counts,-1) end
    if not c or not c.own then counts[2]=3;counts[3]=3;counts[4]=3 end
    local head=c and c.actualItems and c.actualItems[1]
    local metas=slot==1 and ids or (head and head.gems or {})
    if slot~=1 and head then
        local approved=false
        for _,id in pairs(metas) do if self:MetaApproved(id,p) then approved=true end end
        if not approved then
            for _,color in ipairs(head.item.meta.sockets) do if color==1 then metas={self:PreferredMeta(p)};break end end
        end
    end
    local progress=0
    for _,id in pairs(metas) do if self:MetaApproved(id,p) then
        if self:MetaActive(id,counts) then return 1 end
        local total,met=0,0
        for _,rule in ipairs(self.metaConditions[self.gemInfo[id].condition] or {}) do
            if rule[2]==5 and rule[3]==0 then
                total=total+rule[4];met=met+math.min(rule[4],math.max(0,counts[rule[1]] or 0))
            end
        end
        if total>0 then progress=math.max(progress,0.5*met/total) end
    end end
    return progress
end
function A:SocketColors(item,c)
    local result={};for _,color in ipairs(item.meta.sockets) do result[#result+1]=color end
    if c and c.own then
        if item.meta.inv==6 and item.meta.level>=70 then result[#result+1]=14 end
        if (item.meta.inv==9 or item.meta.inv==10) and ((c.skills or {})[2] or 0)>=400 then result[#result+1]=14 end
        if c.inspected and ((c.skills or {})[2] or 0)>=400 and (item.meta.inv==9 or item.meta.inv==10) then
            for _,actual in pairs(c.actualItems or {}) do if actual.item.id==item.id then
                local last=#result;for i in pairs(actual.gems) do last=max(last,i) end
                while #result<last do result[#result+1]=14 end
                break
            end end
        end
    end
    return result
end
function A:ReadActualItem(link,c)
    local item=self:Item(link);if not item then return end
    local fields={};local payload=link:match("item:([^|]+)")
    for value in (payload..":"):gmatch("([^:]*):") do fields[#fields+1]=value end
    local ids,unknown,unknownGemEffects={},false,{}
    for i=1,4 do
        local effect=tonumber(fields[i+2]) or 0
        if effect~=0 then
            local id=self.gemEnchantIDs[effect]
            if not id and c and c.snapshotGems and c.snapshotGems[link] then id=c.snapshotGems[link][i] end
            if not id and GetItemGem then local _,gemLink=GetItemGem(link,i);id=gemLink and tonumber(gemLink:match("item:(%d+)")) end
            if id and self.gemInfo[id] then ids[i]=id else unknown=true;unknownGemEffects[#unknownGemEffects+1]=effect end
        end
    end
    return {item=item,gems=ids,s=self.CopyStats(item.meta.s),unknown=unknown,unknownGemEffects=unknownGemEffects}
end
function A:GemSkill(g)
    return g.skill>0 and g.skill or g.prof==7 and 350 or 400
end
function A:GemStats(item,ids,c,slot)
    local counts=self.CopyStats(c and c.colors or {})
    if not c or not c.own then counts[2]=3;counts[3]=3;counts[4]=3 end
    local worn=c and c.actualItems and c.actualItems[slot]
    if worn then self:GemColors(worn.gems,counts,-1) end
    self:GemColors(ids,counts,1)
    local result,matched,meta={},true,false
    local sockets=self:SocketColors(item,c)
    for i,color in ipairs(sockets) do
        local g=self.gemInfo[ids[i]]
        if not g then if i<=#item.meta.sockets then matched=false end
        else
            local active=(color==1)==(g.color==1) and (g.color~=1 or self:MetaActive(ids[i],counts))
            if g.level>(c and c.level or 80) then active=false end
            if c and c.own and g.prof~=0 and ((c.skills or {})[g.prof] or 0)<self:GemSkill(g) then active=false end
            if c and c.own and i>#item.meta.sockets and (item.meta.inv==9 or item.meta.inv==10) and ((c.skills or {})[2] or 0)<400 then active=false end
            if active then self:AddStats(result,g.s);self:AddStats(result,metaExtra[ids[i]]) end
            if g.color==1 then meta=true end
            if i<=#item.meta.sockets then
                if color==1 then if g.color~=1 then matched=false end
                elseif color~=14 and not self.HasFlag(g.color,color) then matched=false end
            end
        end
    end
    if matched and #item.meta.sockets>0 then self:AddStats(result,item.meta.bonus) end
    -- A colour change can activate/deactivate the meta in a different worn slot.
    if c and c.own and c.actualItems and not c.readingGear then
        for otherSlot,actual in pairs(c.actualItems) do if otherSlot~=slot then
            for _,id in pairs(actual.gems) do local g=self.gemInfo[id]
                if g and g.color==1 then
                    local change=(self:MetaActive(id,counts) and 1 or 0)-(self:MetaActive(id,c.colors) and 1 or 0)
                    if change~=0 then self:AddStats(result,g.s,change);self:AddStats(result,metaExtra[id],change) end
                end
            end
        end end
    end
    return result,meta
end
function A:ReadGearContext(c)
    c.effectIssues={}
    c.enhancementIssues={}
    local function rawIssue(slot,kind,link,id) c.enhancementIssues[#c.enhancementIssues+1]={slot=slot,kind=kind,link=link,id=id} end
    local function issue(slot,kind) c.effectIssues[#c.effectIssues+1]={slot=slot,kind=kind} end
    c.actualItems={};c.colors={};c.totals={};c.gemCounts={};c.unknownEnhancements=false;c.unknownProfessions=false;c.unknownEffects=false;c.estimatedEffects=false
    for slot,link in pairs(c.equipped) do if slot~=4 then
        local actual=self:ReadActualItem(link,c)
        if actual then
            actual.s=self:ModelItemStats(actual.item,slot)
            c.actualItems[slot]=actual;self:GemColors(actual.gems,c.colors)
            for _,id in pairs(actual.gems) do c.gemCounts[id]=(c.gemCounts[id] or 0)+1 end
        else c.unknownEnhancements=true;rawIssue(slot,"item",link) end
    end end
    c.readingGear=true
    for slot,actual in pairs(c.actualItems) do
        local gems=self:GemStats(actual.item,actual.gems,c,slot)
        self:AddStats(actual.s,gems);self:AddStats(actual.s,self:ActualEnchantStats(actual.item,c))
        if actual.item.meta.unknownEnhancements or (actual.item.enchant~=0 and not self.enchantInfo[actual.item.enchant]) then actual.unknown=true end
        if actual.item.meta.unknownEnhancements then rawIssue(slot,actual.item.meta.unknownEnhancementReason or "item",actual.item.link) end
        if actual.item.enchant~=0 and not self.enchantInfo[actual.item.enchant] then rawIssue(slot,"enchant",actual.item.link,actual.item.enchant) end
        for _,effect in ipairs(actual.unknownGemEffects or {}) do rawIssue(slot,"gem",actual.item.link,effect) end
        if actual.item.meta.unknownEffects then c.unknownEffects=true;issue(slot,actual.item.meta.inv==28 and "relic" or actual.item.meta.set~=0 and "set" or "proc") end
        if actual.item.meta.native then
            -- Static regression fixtures may explicitly describe complete effects;
            -- real native enhancements need coverage of their secondary effects too.
            if actual.item.enchant~=0 and self.enchantInfo[actual.item.enchant] and
                not next(self:EnhancementStats(actual.item.enchant)) and not self.enchantEffectDomains[actual.item.enchant] then c.unknownEffects=true;issue(slot,"enchant") end
            for _,id in pairs(actual.gems) do
                local gem=self.gemInfo[id]
                if gem and gem.color==1 and id~=41380 then c.unknownEffects=true;issue(slot,"meta") end
            end
        end
        if #(actual.item.meta.effects or {})>0 then c.estimatedEffects=true;issue(slot,"on-use") end
        if c.inspected and not c.professionsReported then
            local private,ordinary=false,false
            for _,rule in ipairs(self.enchantInfo[actual.item.enchant] or {}) do
                if self:EnchantAllowed(rule,actual.item,{class=c.class},c,true) then
                    if rule.prof==0 then ordinary=true else private=true end
                end
            end
            if private and not ordinary then actual.professionUnknown=true;c.unknownProfessions=true end
            for _,id in pairs(actual.gems) do
                if self.gemInfo[id] and self.gemInfo[id].prof~=0 then actual.professionUnknown=true;c.unknownProfessions=true end
            end
            if slot==9 or slot==10 then
                for index in pairs(actual.gems) do
                    if index>#actual.item.meta.sockets then actual.professionUnknown=true;c.unknownProfessions=true end
                end
            end
        end
        if actual.unknown then c.unknownEnhancements=true end
        self:AddStats(c.totals,actual.s)
    end
    c.readingGear=nil
    local domains,unresolved=self:EffectDomains(c)
    if #domains>0 then c.estimatedEffects=true end
    for _,entry in ipairs(unresolved) do c.unknownEffects=true;issue(entry.slot,entry.kind) end
    for slot,actual in pairs(c.actualItems) do
        if #(actual.item.meta.effectBounds or {})>0 then issue(slot,"stat-proc states") end
    end
end
function A:ActualEnchantStats(item,c)
    if c and c.own and self.enchantInfo[item.enchant] then
        local allowed=false
        for _,rule in ipairs(self.enchantInfo[item.enchant]) do
            if self:EnchantAllowed(rule,item,{class=c.class},c) then allowed=true;break end
        end
        if not allowed then return {} end
    end
    return self:EnhancementStats(item.enchant)
end
function A:GemAllowed(id,c,slot,chosen)
    local g=self.gemInfo[id];if not g then return false end
    if g.level>(c and c.level or 80) then return false end
    if g.prof~=0 and (not c or not c.own or ((c.skills or {})[g.prof] or 0)<self:GemSkill(g)) then return false end
    if not g.unique and g.limit==0 and g.prof~=7 then return true end
    local counts={}
    if c and c.gemCounts then for gid,n in pairs(c.gemCounts) do counts[gid]=n end end
    local worn=c and c.actualItems and c.actualItems[slot]
    for _,gid in pairs(worn and worn.gems or {}) do counts[gid]=(counts[gid] or 0)-1 end
    for _,gid in pairs(chosen or {}) do counts[gid]=(counts[gid] or 0)+1 end
    if g.prof==7 then
        local n=0;for gid,count in pairs(counts) do if self.gemInfo[gid] and self.gemInfo[gid].prof==7 then n=n+count end end
        if n>=3 then return false end
    end
    if g.unique and (counts[id] or 0)>0 then return false end
    if g.limit>0 then
        local n=0;for gid,count in pairs(counts) do if self.gemInfo[gid] and self.gemInfo[gid].limit==g.limit then n=n+count end end
        if n>=(self.limitMax[g.limit] or 1) then return false end
    end
    return true
end
function A:GemPalette(quality)
    if paletteCache[quality] then return paletteCache[quality] end
    -- Preserve the complete stat tradeoff, not just each stat's strongest gem.
    -- Two orange gems can have equal spell power but different hit/haste: both
    -- are needed when a cap changes. Discard only truly dominated vectors with
    -- identical colour and use restrictions. Unique IDs are separate constraints.
    local groups={}
    for id,g in pairs(self.gemInfo) do
        if g.color~=1 and g.q<=quality and (g.prof==0 or g.prof==7) and next(g.s) then
            local key=table.concat({g.color,g.prof,g.level,self:GemSkill(g),g.limit,g.condition or 0,g.unique and id or 0},":")
            groups[key]=groups[key] or {};groups[key][#groups[key]+1]=id
        end
    end
    local function dominates(left,right)
        local a,b=self.gemInfo[left].s,self.gemInfo[right].s
        local better=false
        for stat,value in pairs(b) do
            if (a[stat] or 0)<value then return false end
            if (a[stat] or 0)>value then better=true end
        end
        for stat,value in pairs(a) do if value>(b[stat] or 0) then better=true end end
        return better or left<right
    end
    local result={};local seen={}
    for _,group in pairs(groups) do
        table.sort(group)
        for _,id in ipairs(group) do
            if self.TooltipWorkYield then self:TooltipWorkYield() end
            local dominated=false
            for _,other in ipairs(group) do
                if other~=id and dominates(other,id) then dominated=true;break end
            end
            if not dominated then result[#result+1]=id;seen[id]=true end
        end
    end
    if self.gemInfo[49110] and not seen[49110] then result[#result+1]=49110 end
    table.sort(result);paletteCache[quality]=result;return result
end

local legalPalettes,legalOrder,legalCursor={},{},1
function A:LegalGemPalette(p,c,quality)
    local jc=c and c.own and ((c.skills or {})[7] or 0) or 0
    local key=p.id..":"..tostring(c.level or 80)..":"..jc..":"..quality
    if legalPalettes[key] then return legalPalettes[key] end
    local relevant={}
    for stat,weight in pairs(p.weights) do if weight>0 then relevant[stat]=true end end
    if p.role=="TANK" then
        for _,stat in ipairs({"sta","health","str","agi","armor","bonusarmor","def","dodge","parry","block","bv","hit","exp","res"}) do relevant[stat]=true end
    end
    local groups={}
    for _,id in ipairs(self:GemPalette(quality)) do
        local g=self.gemInfo[id]
        if g.level<=(c.level or 80) and (g.prof==0 or jc>=self:GemSkill(g)) then
            -- Once level/skill eligibility is known, weaker low-level gems can
            -- be dominated across those former restriction buckets. Preserve
            -- every relevant hybrid dimension and separate JC/unique limits.
            local group=table.concat({g.color,g.prof,g.limit,g.unique and id or 0},":")
            groups[group]=groups[group] or {};groups[group][#groups[group]+1]=id
        end
    end
    local function dominates(a,b)
        local left,right=self.gemInfo[a].s,self.gemInfo[b].s;local better=false
        for stat in pairs(relevant) do
            local x,y=left[stat] or 0,right[stat] or 0
            if x<y then return false end
            if x>y then better=true end
        end
        return better or a<b
    end
    local result={}
    for _,group in pairs(groups) do
        for _,id in ipairs(group) do
            if self.TooltipWorkYield then self:TooltipWorkYield() end
            local removed=false
            for _,other in ipairs(group) do if other~=id and dominates(other,id) then removed=true;break end end
            if not removed then result[#result+1]=id end
        end
    end
    table.sort(result)
    local previous=legalOrder[legalCursor];if previous then legalPalettes[previous]=nil end
    legalOrder[legalCursor]=key;legalCursor=legalCursor%64+1;legalPalettes[key]=result
    return result
end
function A:PreferredMeta(p)
    return p.role=="TANK" and 41380 or p.role=="HEAL" and 41401 or (p.weights.sp and not p.weights.dps and 41285 or 41398)
end
function A:BestGemPlan(item,p,c,slot,base,gemFacts)
    local sockets=self:SocketColors(item,c);local quality=4
    local function value(ids)
        if self.TooltipWorkYield then self:TooltipWorkYield() end
        -- Enchant trials share this slot and projected outfit. Only the gem
        -- contribution and meta state are independent of the enchant's stats.
        local key,fact
        if gemFacts and #sockets<=4 then
            key=table.concat({ids[1] or 0,ids[2] or 0,ids[3] or 0,ids[4] or 0},":")
            fact=gemFacts[key]
        end
        local st,meta
        if fact then st,meta=fact.stats,fact.meta
        else
            st=self:GemStats(item,ids,c,slot)
            meta=self:MetaQuality(item,ids,c,slot,p)
            if key then gemFacts[key]={stats=st,meta=meta} end
        end
        local total=self.CopyStats(base);self:AddStats(total,st)
        if p.role=="TANK" and (not c or c.level==80) then local m=self:TankMetrics(total,p,c,item);return self:Utility(total,p,c,item),st,m.crit,meta end
        return self:Utility(total,p,c,item),st,nil,meta
    end
    if #sockets==0 then
        local score,stats,crit,meta=value({})
        return {ids={},s=stats,value=score,crit=crit,meta=meta}
    end
    local palette
    if c and c.own and c.activeProfile==p.id then palette=self:LegalGemPalette(p,c,quality) end
    if not c or not c.own or c.activeProfile~=p.id then
        local choices=self:GemChoices(p,quality,c);local selected={}
        for _,key in ipairs({"any",2,4,8}) do if choices[key].id then selected[choices[key].id]=true end end
        local small={};for id in pairs(selected) do small[#small+1]=id end;table.sort(small);palette=small
    end
    local best,bestValue,bestStats,bestCrit,bestMeta={},-math.huge,{},nil,nil
    local actual=c and c.actualItems and c.actualItems[slot]
    local seed=true
    if p.role~="TANK" then
        for _,id in pairs(actual and actual.gems or {}) do
            if self.gemInfo[id] and self.gemInfo[id].color==1 and not self:MetaApproved(id,p) then seed=false end
        end
    end
    if seed and actual then
        local chosen={}
        for _,id in pairs(actual.gems) do
            if not self:GemAllowed(id,c,slot,chosen) then seed=false;break end
            chosen[#chosen+1]=id
        end
    end
    if seed and actual and actual.item.id==item.id then
        best=self.CopyStats(actual.gems);bestValue,bestStats,bestCrit,bestMeta=value(best)
    end
    -- Different meta IDs only change the search when the item has a meta socket.
    local metas={0}
    for _,color in ipairs(sockets) do
        if color==1 then metas=self:MetaChoices(p,c,slot);break end
    end
    for _,metaID in ipairs(metas) do
    -- Matching and unrestricted starts, followed by a bounded one-slot search.
    for _,match in ipairs({true,false}) do
        local ids={}
        for i,color in ipairs(sockets) do
            if color==1 then
                if self:GemAllowed(metaID,c,slot,ids) then ids[i]=metaID end
            else
                local candidate,score,crit,meta
                for _,id in ipairs(palette) do
                    local g=self.gemInfo[id]
                    if (not match or color==14 or self.HasFlag(g.color,color)) and self:GemAllowed(id,c,slot,ids) then
                        ids[i]=id;local v,_,risk,m=value(ids);ids[i]=nil
                        if self:BetterPlan(v,risk,score,crit,m,meta) then score=v;crit=risk;meta=m;candidate=id end
                    end
                end
                ids[i]=candidate
            end
        end
        local score,st,crit,meta=value(ids)
        if self:BetterPlan(score,crit,bestValue,bestCrit,meta,bestMeta) then best=self.CopyStats(ids);bestValue=score;bestStats=st;bestCrit=crit;bestMeta=meta end
    end
    end
    -- The active character's advice also checks cap/meta trade-offs after all sockets exist.
    if c and c.own and c.activeProfile==p.id then
        for pass=1,2 do
            local changed=false
            for i,color in ipairs(sockets) do if color~=1 then
                local current=best[i];best[i]=nil
                for _,id in ipairs(palette) do
                    if self:GemAllowed(id,c,slot,best) then
                        best[i]=id;local v,st,crit,meta=value(best);best[i]=nil
                        if self:BetterPlan(v,crit,bestValue,bestCrit,meta,bestMeta) then bestValue=v;bestStats=st;bestCrit=crit;bestMeta=meta;current=id;changed=true end
                    end
                end
                best[i]=current
            end end
            if not changed then break end
        end
    end
    return {ids=best,s=bestStats,value=bestValue,crit=bestCrit,meta=bestMeta}
end
function A:EnchantSkill(rule)
    return (rule.skill or 0)>0 and rule.skill or 400
end
function A:EnchantAllowed(rule,item,p,c,ignoreProfession)
    if rule.type~=invType[item.meta.inv] or not self.HasFlag(rule.mask or 4294967295,self.classBits[p.class]) then return false end
    if (rule.level or 0)>(c and c.level or 80) then return false end
    if (rule.itemlevel or 0)>0 then
        local level
        if self.TooltipEnchantLevel then level=self:TooltipEnchantLevel(item.link)
        else level=select(4,GetItemInfo(item.link)) end
        level=level or item.meta.itemLevel or item.meta.level
        if not level or level<rule.itemlevel then return false end
    end
    if rule.itemclass and rule.itemclass>=0 and item.meta.c~=rule.itemclass then return false end
    if (rule.subclasses or 0)>0 and not self.HasFlag(rule.subclasses,2^item.meta.sub) then return false end
    if not ignoreProfession and (rule.prof or 0)~=0 and (not c or not c.own or ((c.skills or {})[rule.prof] or 0)<self:EnchantSkill(rule)) then return false end
    -- Wearing a valid enchant is independent of knowing its application spell.
    -- Crafting knowledge is checked separately when proposing a NEW runeforge.
    if rule.type==14 then return item.meta.c==2 and (item.meta.sub==2 or item.meta.sub==3 or item.meta.sub==18) end
    if rule.type==13 then
        if rule.kind==2 then return item.meta.inv==14
        elseif rule.kind==4 then return item.meta.c==2 and item.meta.sub==10
        elseif rule.kind==1 then return item.meta.inv==17
        else return item.meta.c==2 end
    end
    return true
end
function A:EnchantStats(effect,item,p,c)
    if effect==0 then return {} end
    for _,rule in ipairs(self.enchantInfo[effect] or {}) do
        if self:EnchantAllowed(rule,item,p,c) then
            local s=self.CopyStats(rule.s)
            if effect==3847 then s.defskill=25;s.stamPct=0.02
            elseif effect==3883 then s.defskill=13;s.stamPct=0.01
            elseif effect==3365 then s.parryPct=4 end
            return s,rule
        end
    end
end
function A:BestEnchant(item,p,c,base,pool)
    local best={id=0,s={},value=self:Utility(base,p,c,item)}
    if p.role=="TANK" and (not c or c.level==80) then best.crit=self:TankMetrics(base,p,c).crit end
    for _,id in ipairs(pool or {}) do
        local s,rule=self:EnchantStats(id,item,p,c)
        if s then
            local total=self.CopyStats(base);self:AddStats(total,s)
            local v=self:Utility(total,p,c,item)
            local crit=p.role=="TANK" and (not c or c.level==80) and self:TankMetrics(total,p,c).crit or nil
            if self:BetterPlan(v,crit,best.value,best.crit) then best={id=id,s=s,value=v,crit=crit,rule=rule} end
        end
    end
    return best
end
function A:PreparedModel(item,p,c,pool,slot,baseOverride)
    slot=slot or (self.slotIDs[self.invLocations[item.meta.inv]] or {})[1]
    c=self:EffectContext(c,item,slot)
    local other=baseOverride or self:ModelBase(item,p,c,slot)
    local raw=self.CopyStats(other);self:AddStats(raw,self:ModelItemStats(item,slot))
    local bestValue,best,bestCrit,bestMeta=-math.huge,nil,nil,nil
    local options={0};local seen={[0]=true}
    for _,id in ipairs(pool or {}) do if not seen[id] then options[#options+1]=id;seen[id]=true end end
    -- The comparison pool has at most the two existing enchant choices.
    -- Re-plan gems with each legal enchant already present, so hit/defense
    -- supplied by the enchant cannot be counted a second time in gems.
    for _,id in ipairs(options) do
        local es,rule=self:EnchantStats(id,item,p,c)
        if es then
            local base=self.CopyStats(raw);self:AddStats(base,es)
            local gems=self:BestGemPlan(item,p,c,slot,base);self:AddStats(base,gems.s)
            local value=gems.value
            if self:BetterPlan(value,gems.crit,bestValue,bestCrit,gems.meta,bestMeta) then
                bestValue=value;bestCrit=gems.crit;bestMeta=gems.meta;best={total=base,gems=gems,enchant={id=id,s=es,rule=rule}}
            end
        end
    end
    local divisor=p.role=="TANK" and 1 or self:Divisor(p)
    best.score=(bestValue-self:Utility(other,p,self:EffectContext(c,nil,slot),item))/divisor;best.other=other;best.divisor=divisor
    return best
end
