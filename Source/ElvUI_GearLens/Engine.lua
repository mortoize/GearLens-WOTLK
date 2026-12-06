local _, A = ...
local floor, max, abs = math.floor, math.max, math.abs
local function flag(value, bit) return value and floor(value / bit) % 2 == 1 end
A.HasFlag = flag
local gemCache = {}
local gemColors = {2,4,8}

function A:Item(link)
    if type(link) ~= "string" then return end
    local payload = link:match("item:([^|]+)")
    if not payload then return end
    local id, enchant = payload:match("^(%d+):(%-?%d+)")
    id = tonumber(id or payload:match("^(%d+)"))
    if not id then return end
    local m = self.LiveItem and self:LiveItem(link)
    if not m then return nil, "Tárgyadat nem elérhető" end
    return {id=id, enchant=tonumber(enchant) or 0, meta=m, link=link}
end

function A:Eligible(item, p, context)
    if not item or not p then return false end
    local m, class = item.meta, p.class
    if not flag(m.mask, self.classBits[class]) then return false end
    local own = context and context.own
    if own then
        local required=m.level
        if required==0 then
            local _,_,_,_,nativeRequired=GetItemInfo(item.link)
            required=nativeRequired or 0
        end
        if required > (context.level or 80) then return false end
        if m.faction ~= 0 and m.faction ~= context.faction then return false end
    end
    if m.c == 2 then
        if not self.weapons[class][m.sub] then return false end
        if m.inv ~= 15 and m.inv ~= 25 and m.inv ~= 26 then
            if p.weaponRule == "daggers" and m.sub ~= 15 then return false end
            if p.weaponRule == "twohand" and m.inv ~= 17 then return false end
            if p.weaponRule == "shield" and m.inv == 17 then return false end
            if p.weaponRule == "feral" and m.inv ~= 17 then return false end
            if p.role == "HEAL" and m.inv == 17 and class == "PALADIN" then return false end
        end
    elseif m.c == 4 then
        if m.sub >= 1 and m.sub <= 4 then
            local limit = self.armorMax[class]
            if own and (context.level or 80) < 40 and (limit == 3 or limit == 4) then limit = limit-1 end
            if m.sub > limit then return false end
        elseif m.sub == 6 then
            if class ~= "WARRIOR" and class ~= "PALADIN" and class ~= "SHAMAN" then return false end
            if p.role == "DPS" and class ~= "SHAMAN" then return false end
        elseif m.sub == 7 and class ~= "PALADIN" then return false
        elseif m.sub == 8 and class ~= "DRUID" then return false
        elseif m.sub == 9 and class ~= "SHAMAN" then return false
        elseif m.sub == 10 and class ~= "DEATHKNIGHT" then return false end
    end
    return true
end

function A:Weighted(s, p)
    local total = 0
    for key, value in pairs(s or {}) do
        if key ~= "sp" and key ~= "heal" and key ~= "damage" then
            local weight = p.weights[key]
            if key == "health" and not weight then weight = (p.weights.sta or 0)/10 end
            total = total + value * (weight or 0)
        end
    end
    local power = max(s.sp or 0, p.role == "HEAL" and (s.heal or 0) or (s.damage or 0))
    return total + power*(p.weights.sp or 0)
end

function A:Divisor(p)
    if p.divisor then return p.divisor end
    local total = 0
    for k,v in pairs(p.weights) do
        if k ~= "armor" and k ~= "bonusarmor" and k ~= "dps" and k ~= "rdps" and v > 0 then total=total+v end
    end
    p.divisor = max(total, 1)
    return p.divisor
end

function A:GemChoices(p, quality, context)
    local level=context and context.level or 80
    local key = p.id..":"..quality
    if gemCache[key] and gemCache[key].level==level then return gemCache[key] end
    local result = {level=level,any={value=0}, [2]={value=0}, [4]={value=0}, [8]={value=0}}
    for id, gem in pairs(self.gems) do
        local native=self.gemInfo and self.gemInfo[id]
        if gem.color ~= 1 and gem.q <= quality and (not native or native.level<=level) then
            local value = self:Weighted(gem.s,p)
            local choice
            if value > result.any.value or (value == result.any.value and id < (result.any.id or math.huge)) then
                choice={value=value,id=id}
                result.any=choice
            end
            for _,color in ipairs(gemColors) do
                if flag(gem.color,color) and (value > result[color].value or
                    (value == result[color].value and id < (result[color].id or math.huge))) then
                    choice=choice or {value=value,id=id}
                    result[color]=choice
                end
            end
        end
    end
    local metaID = p.role == "TANK" and 41380 or p.role == "HEAL" and 41401 or
        (p.weights.sp and not p.weights.dps and 41285 or 41398)
    local meta = self.gems[metaID]
    local nativeMeta=self.gemInfo and self.gemInfo[metaID]
    result.meta = {id=metaID, value=meta and (not nativeMeta or nativeMeta.level<=level) and self:Weighted(meta.s,p) or 0}
    gemCache[key] = result
    return result
end

function A:GemValue(item,p,context)
    local choices = self:GemChoices(p,4,context)
    local matched,free,count,meta = 0,0,0,false
    for _,color in ipairs(item.meta.sockets) do
        if color == 1 then
            matched=matched+choices.meta.value;free=free+choices.meta.value;meta=true
        else
            local best = color == 14 and choices.any or choices[color]
            matched=matched+(best and best.value or choices.any.value)
            free=free+choices.any.value;count=count+1
        end
    end
    if context and context.own then
        if item.meta.inv == 6 and item.meta.level >= 70 then
            matched=matched+choices.any.value;free=free+choices.any.value
        end
        if (item.meta.inv == 9 or item.meta.inv == 10) and ((context.skills or {})[2] or 0)>=400 then
            matched=matched+choices.any.value;free=free+choices.any.value
        end
    end
    local bonus = count>0 and self:Weighted(item.meta.bonus,p) or 0
    return max(matched+bonus,free),meta
end

local invType = {[1]=1,[2]=2,[3]=3,[16]=4,[5]=5,[20]=5,[9]=6,[10]=7,[6]=8,[7]=9,[8]=10,
    [11]=11,[12]=12,[13]=13,[14]=13,[17]=13,[21]=13,[22]=13,[23]=13,[15]=14,[25]=14,[26]=14,[28]=14}

function A:EnchantValue(id,item,p,context)
    if not id or id == 0 then return 0 end
    local rules = (self.enchantInfo and self.enchantInfo[id]) or self.enchants[id]
    if not rules then return nil end
    local best
    for _,r in ipairs(rules) do
        local allowed = invType[item.meta.inv] == r.type
        if self.EnchantAllowed then allowed=self:EnchantAllowed(r,item,p,context) end
        if allowed and r.type == 13 then
            if r.kind == 2 then allowed=item.meta.inv==14
            elseif r.kind == 4 then allowed=item.meta.c==2 and item.meta.sub==10
            elseif r.kind == 1 then allowed=item.meta.inv==17
            else allowed=item.meta.c==2 end
        end
        if allowed then
            local value = self:Weighted(r.s,p)
            if not best or value>best then best=value end
        end
    end
    return best
end

function A:Preparation(item,p,context,pool)
    local gems,meta = self:GemValue(item,p,context)
    local enchant, effect = 0, false
    for _,id in ipairs(pool or {}) do
        local e=self:EnchantValue(id,item,p,context)
        if e and e>enchant then enchant=e end
        if id ~= 0 and e == 0 then effect=true end
    end
    return gems,meta,enchant,effect
end

function A:Score(item,p,context,pool)
    if not self:Eligible(item,p,context) then return end
    local value=self:Weighted(item.meta.s,p)
    local gems,meta,enchant,effect=self:Preparation(item,p,context,pool)
    local score=(value+gems+enchant)/self:Divisor(p)
    if pool then return score,{meta=meta,special=item.meta.special or item.meta.set~=0 or effect} end
    return score
end

function A:Claim(item,p)
    local ranks=self.rankings and self.rankings[item.id]
    if ranks and ranks[p.id] then return ranks[p.id] end
    local list = self.claims[item.id]
    return list and p.source and list[p.source]
end

function A:SlotConflict(candidate,slot,context,removed)
    local c = candidate.meta
    local count,nativeCount = 0,0
    for s,link in pairs(context.equipped) do
        if s ~= slot and not (removed and removed[s]) then
            local other=self:Item(link)
            if other then
                if c.unique and other.id == candidate.id then return "Egyediségi korlát" end
                if c.limit>0 and other.meta.limit==c.limit then count=count+1 end
                if c.nativeLimit and other.meta.nativeLimit==c.nativeLimit then nativeCount=nativeCount+1 end
            end
        end
    end
    if c.nativeLimit and nativeCount >= (c.nativeLimitMax or 1) then return "Közös egyediségi korlát" end
    if c.limit>0 and count >= (self.limitMax[c.limit] or 1) then return "Közös egyediségi korlát" end
end

function A:Compare(candidate,baseline,slot,p,context,explain)
    if not self:Eligible(candidate,p,context) then return nil,"Nem használható e profilhoz" end
    local location=self.invLocations[candidate.meta.inv]
    local slotOK=false
    for _,s in ipairs(self.slotIDs[location] or {}) do if s==slot then slotOK=true end end
    if candidate.meta.inv==17 and context.titansGrip and slot==17 then slotOK=true end
    if not slotOK then return nil,"Más felszerelési hely" end
    local mh=self:Item(context.equipped[16])
    if slot==17 and mh and mh.meta.inv==17 and not context.titansGrip then return nil,"Másik főkéz szükséges" end
    local removed={}
    local clearsOffhand=candidate.meta.inv==17 and slot==16 and not context.titansGrip
    if clearsOffhand then removed[17]=true end
    local conflict=self:SlotConflict(candidate,slot,context,removed)
    if conflict then return nil,conflict end
    local pool={candidate.enchant or 0,baseline.enchant or 0}
    for _,id in ipairs(pool) do if id~=0 and not self.enchants[id] then return nil,"Enchantadat hiányzik" end end
    local new,nflags=self:Score(candidate,p,context,pool)
    local old,oflags=self:Score(baseline,p,context,pool)
    if not new or not old then return nil,"A két tárgy nem összevethető" end
    local partial=nflags.special or oflags.special or nflags.meta or oflags.meta
    local displaced
    if clearsOffhand and context.equipped[17] then
        local offhand=self:Item(context.equipped[17])
        displaced=offhand
        if not offhand then return nil,"Offhandadat hiányzik" end
        if offhand.enchant~=0 and not self.enchants[offhand.enchant] then return nil,"Offhand-enchantadat hiányzik" end
        local off,flags=self:Score(offhand,p,context,{offhand.enchant})
        -- A profile may reject a shield; its absence must not invent a gain.
        if off==nil then
            local gems=self:GemValue(offhand,p,context)
            local enchant=self:EnchantValue(offhand.enchant,offhand,p,context) or 0
            off=(self:Weighted(offhand.meta.s,p)+gems+enchant)/self:Divisor(p)
        end
        old=old+off
        partial=partial or (flags and (flags.meta or flags.special)) or offhand.meta.special or offhand.meta.set~=0
    end
    local delta=new-old
    local pct=old>0 and 100*delta/old or nil
    local status=abs(delta)<0.000001 and "equal" or delta>0 and "upgrade" or "downgrade"
    return {new=new,old=old,delta=delta,pct=pct,status=status,partial=partial,clearsOffhand=clearsOffhand,
        reasons=explain~=false and self:ComparisonReasons(candidate,baseline,displaced,p,context,pool) or nil}
end

function A:ClassRows(item,context,settings)
    local rows={}
    for class,list in pairs(self.byClass) do
        if not settings or settings.classes[class]~=false then
            local best
            for index,p in ipairs(list) do
                if not settings or settings.specs[p.id]~=false then
                    local score=self:Score(item,p,context)
                    if score and score>0 then
                        local fit=self:Usefulness(item,p,score)
                        if settings and settings.mode=="all" then
                            rows[#rows+1]={class=class,p=p,score=score,fit=fit,index=index}
                        elseif not best or fit>best.fit then best={class=class,p=p,score=score,fit=fit,index=index} end
                    end
                end
            end
            if best then rows[#rows+1]=best end
        end
    end
    self:SortClassRows(rows)
    return rows
end
