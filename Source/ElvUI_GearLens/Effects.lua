local _,A=...
-- Equipment statistics always come from the native tooltip/GetItemStats.
-- These are language/algorithm rules, never item-ID -> stats/score records.
local labels={
    {"armor penetration rating","arp"},{"attack power","ap"},{"spell power","sp"},
    {"haste rating","haste"},{"critical strike rating","crit"},{"hit rating","hit"},
    {"expertise rating","exp"},{"defense rating","def"},{"dodge rating","dodge"},
    {"parry rating","parry"},{"block rating","block"},{"strength","str"},
    {"block value","bv"},{"resilience rating","res"},
    {"agility","agi"},{"stamina","sta"},{"intellect","int"},{"spirit","spi"},
    {"armor","bonusarmor"},
}
local function clean(s) return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower():gsub("%s+"," ")) end
local function statAmount(text)
    local mana=text:match("(%d+) mana per 5 sec") or text:match("(%d+) mana every 5 sec")
    if mana then return "mp5",tonumber(mana) end
    for _,row in ipairs(labels) do
        local amount=text:match(row[1].." by (%d+)") or text:match("(%d+) "..row[1])
        if amount then return row[2],tonumber(amount) end
    end
end
local function prefix(text,label)
    label=label and (label:match("^(.-)%%") or label)
    return label and #label>0 and text:sub(1,#label)==label
end
function A:ReadNativeEffects(m,lines)
    local english=not GetLocale or GetLocale()=="enUS" or GetLocale()=="enGB"
    local socketBonus=false
    for _,text in ipairs(lines) do
        local t=clean(text)
        local equip=prefix(text,ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:")
        local use=prefix(text,ITEM_SPELL_TRIGGER_ONUSE or "Use:")
        if t:find("socket bonus:",1,true) then
            socketBonus=true
            local key,amount=statAmount(t)
            -- Typical bonus is '+5 Spell Power', without an equip prefix.
            if english and key then m.bonus[key]=amount
            else m.unknownEnhancements=true;m.unknownEnhancementReason="socket-bonus" end
        elseif equip or use then
            local key,amount=statAmount(t)
            local duration=tonumber(t:match("for (%d+) sec"))
            -- A permanent flat equip stat is already included in GetItemStats.
            local flat=english and equip and key and not duration and
                not t:find("chance",1,true) and not t:find("when",1,true) and
                not t:find("your .*attacks") and not t:find("your .*spells") and
                (t:match("^equip: increases? .- by %d+%.$") or t:match("^equip: improves? .- by %d+%.$"))
            if english and equip and t:match("^equip: restores %d+ mana per 5 sec%.$") then flat=true end
            if flat then
                m.s[key]=math.max(m.s[key] or 0,amount)
            else
                m.special=true
                local minutes=tonumber(t:match("(%d+)%s*min cooldown"))
                local seconds=tonumber(t:match("(%d+)%s*sec cooldown"))
                local cooldown=minutes and minutes*60 or seconds
                -- Do not guess ICD, chance, PPM, stacks, rotation, or damage coefficients.
                -- On-use duty cycle is an explicitly estimated sustained-use model.
                local simple
                if key and duration then
                    local normalized=t:gsub("your ","")
                    for _,row in ipairs(labels) do if row[2]==key then
                        local start="use: increases "..row[1].." by "..amount.." for "..duration.." sec. "
                        if normalized:sub(1,#start)==start then
                            local tail=normalized:sub(#start+1)
                            simple=tail:match("^%(%d+%s*min cooldown%)$") or tail:match("^%(%d+%s*sec cooldown%)$")
                        end
                    end end
                end
                if english and use and simple and key and duration and cooldown and cooldown>=duration and
                    not t:find("stack",1,true) and not t:find("up to",1,true) then
                    m.effects[#m.effects+1]={s={[key]=amount},duration=duration,cooldown=cooldown,
                        kind="use",key=t,estimated=true}
                else m.unknownEffects=true end
            end
        elseif t:find("set:",1,true) or t:match("%(%d+/%d+%)") then
            m.set=1;m.unknownEffects=true;m.special=true
        end
        -- Native Unique-Equipped categories are string identities, not a static ID catalog.
        local category,count=t:match("^unique%-equipped: (.-) %((%d+)%)$")
        if category then m.nativeLimit=category;m.nativeLimitMax=tonumber(count) end
    end
    -- Sockets with an unreadable/localized bonus cannot produce complete advice.
    if #m.sockets>0 and not socketBonus then m.unknownEnhancements=true;m.unknownEnhancementReason="socket-bonus-missing" end
    -- Relics always contain an ability/proc effect. Missing lines are pending, never zero.
    if m.inv==28 and not m.special then m.special=true;m.unknownEffects=true end
end

function A:EmptyEffectContext(c)
    local result={};for k,v in pairs(c or {}) do result[k]=v end
    result.effectItems={};return result
end
function A:EffectContext(c,item,slot)
    local result=self:EmptyEffectContext(c)
    for s,actual in pairs(c and c.actualItems or {}) do
        if s~=slot then result.effectItems[#result.effectItems+1]=actual.item end
    end
    if item then result.effectItems[#result.effectItems+1]=item end
    return result
end
local baseUtility=A.Utility
function A:Utility(s,p,c,item)
    local effects={}
    local items=c and c.effectItems
    if not items then
        items={};for _,actual in pairs(c and c.actualItems or {}) do items[#items+1]=actual.item end
    end
    for _,equipped in ipairs(items) do
        for _,effect in ipairs(equipped.meta.effects or {}) do effects[#effects+1]=effect end
    end
    if #effects==0 then return baseUtility(self,s,p,c,item) end
    -- Enumerate inactive/active states so a capped stat never gains fictitious
    -- value from averaging its amount before applying the hard cap.
    -- Supported proc/on-use probabilities apply AFTER per-state caps.
    if #effects>4 then return baseUtility(self,s,p,c,item) end
    local function state(index,stats,probability)
        local effect=effects[index]
        if not effect then return probability*baseUtility(A,stats,p,c,item) end
        local total=0
        for _,outcome in ipairs(self:EffectDistribution(effect,p,c)) do
            if outcome.probability>0 then
                local active=A.CopyStats(stats);A:AddStats(active,outcome.s)
                total=total+state(index+1,active,probability*outcome.probability)
            end
        end
        return total
    end
    return state(1,s,1)
end
