local _, A = ...
local cache, order, cursor = {}, {}, 1
local capacity=32
function A:LiveItemCacheInfo() return #order,capacity end
local scanner
local statKeys = {
    ITEM_MOD_STRENGTH_SHORT="str", ITEM_MOD_AGILITY_SHORT="agi", ITEM_MOD_STAMINA_SHORT="sta",
    ITEM_MOD_INTELLECT_SHORT="int", ITEM_MOD_SPIRIT_SHORT="spi", ITEM_MOD_HEALTH_SHORT="health",
    ITEM_MOD_MANA_SHORT="mana", ITEM_MOD_SPELL_POWER_SHORT="sp", ITEM_MOD_SPELL_HEALING_DONE_SHORT="heal",
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT="damage", ITEM_MOD_ATTACK_POWER_SHORT="ap",
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT="ap", ITEM_MOD_MANA_REGENERATION_SHORT="mp5",
    ITEM_MOD_HIT_RATING_SHORT="hit", ITEM_MOD_CRIT_RATING_SHORT="crit", ITEM_MOD_HASTE_RATING_SHORT="haste",
    ITEM_MOD_EXPERTISE_RATING_SHORT="exp", ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT="arp",
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT="def", ITEM_MOD_DODGE_RATING_SHORT="dodge",
    ITEM_MOD_PARRY_RATING_SHORT="parry", ITEM_MOD_BLOCK_RATING_SHORT="block",
    ITEM_MOD_BLOCK_VALUE_SHORT="bv", ITEM_MOD_RESILIENCE_RATING_SHORT="res", RESISTANCE0_NAME="armor",
    ITEM_MOD_HIT_MELEE_RATING_SHORT="hit", ITEM_MOD_HIT_RANGED_RATING_SHORT="hit",
    ITEM_MOD_HIT_SPELL_RATING_SHORT="hit", ITEM_MOD_CRIT_MELEE_RATING_SHORT="crit",
    ITEM_MOD_CRIT_RANGED_RATING_SHORT="crit", ITEM_MOD_CRIT_SPELL_RATING_SHORT="crit",
    ITEM_MOD_HASTE_MELEE_RATING_SHORT="haste", ITEM_MOD_HASTE_RANGED_RATING_SHORT="haste",
    ITEM_MOD_HASTE_SPELL_RATING_SHORT="haste",
}
local weaponSubclasses = {0,1,2,3,4,5,6,7,8,10,13,14,15,16,18,19,20}
local armorSubclasses = {0,1,2,3,4,6,7,8,9,10}
local locations = {}
for index, location in pairs(A.invLocations) do locations[location] = index end

local function subclass(name, auctionClass, indices)
    if not GetAuctionItemSubClasses then return end
    local labels = {GetAuctionItemSubClasses(auctionClass)}
    for index, label in ipairs(labels) do if label == name then return indices[index] end end
end

function A:LiveItem(link)
    if not GetItemStats then return end
    local name, _, quality, itemLevel, requiredLevel, _, kind, _, location = GetItemInfo(link)
    local inv = locations[location]
    if not name or not inv or not quality then return end
    local fields = {}
    for value in ((link:match("item:([^|]+)") or "")..":"):gmatch("([^:]*):") do fields[#fields+1] = value end
    -- Keep suffix, unique seed and scaling level, with enhancements removed.
    local base = "item:"..fields[1]..":0:0:0:0:0:"..(fields[7] or "0")..":"..
        (fields[8] or "0")..":"..((tonumber(fields[9]) or 0)>0 and fields[9] or tostring(UnitLevel("player")))
    if cache[base] then return cache[base] end
    local weapon = inv==13 or inv==15 or inv==17 or inv==21 or inv==22 or inv==25 or inv==26
    local sub = subclass(kind, weapon and 1 or 2, weapon and weaponSubclasses or armorSubclasses)
    -- Accessory equip locations have no armor proficiency. Some equippable
    -- profession trinkets are Trade Goods / Other in the native item template;
    -- looking up that label among Armor subclasses would reject the whole set.
    if inv==14 then sub=6
    elseif inv==2 or inv==11 or inv==12 or inv==23 then sub=0 end
    if sub == nil then return end
    local stats = GetItemStats(base)
    if type(stats)~="table" then return end
    local m = {c=weapon and 2 or 4, sub=sub, inv=inv, mask=4294967295, faction=0,
        level=requiredLevel or 0, itemLevel=itemLevel, q=quality, limit=0, unique=false,
        set=0, special=false, s={}, sockets={}, bonus={}, native=true, identity=base, effects={}, unknownEffects=false}
    for token, value in pairs(stats) do
        local key=statKeys[token]
        if key then m.s[key]=math.max(m.s[key] or 0,tonumber(value) or 0) end
    end
    local dps=tonumber(stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT)
    if weapon and dps then m.s[(inv==15 or inv==25 or inv==26) and "rdps" or "dps"]=dps end
    -- One reusable native tooltip supplies socket order and class restrictions.
    if not scanner then scanner=CreateFrame("GameTooltip","ElvUI_GearLensItemReader",UIParent,"GameTooltipTemplate") end
    scanner:SetOwner(UIParent,"ANCHOR_NONE")
    scanner:ClearLines()
    scanner:SetHyperlink(base)
    local classFormat=ITEM_CLASSES_ALLOWED and ITEM_CLASSES_ALLOWED:match("^(.-)%%s")
    local dpsPattern=DPS_TEMPLATE and DPS_TEMPLATE:gsub("%%%d*%.?%d*[fds]","<number>")
    if dpsPattern then
        dpsPattern=dpsPattern:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])","%%%1"):gsub("<number>","([%%d%%.,]+)")
    end
    local lines={}
    for index=2,scanner:NumLines() do
        local region=_G["ElvUI_GearLensItemReaderTextLeft"..index]
        local text=region and region:GetText()
        if text then
            text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            local right=_G["ElvUI_GearLensItemReaderTextRight"..index]
            local extra=right and right:GetText()
            local fullText=text..(extra and (" "..extra) or "")
            lines[#lines+1]=fullText
            local speed=tonumber(fullText:match("Speed%s+(%d+%.?%d*)"))
            if weapon and speed and speed>0 and speed<10 then m.weaponSpeed=speed end
            if weapon and not dps and dpsPattern then
                local value=text:match(dpsPattern)
                if value then m.s[(inv==15 or inv==25 or inv==26) and "rdps" or "dps"]=tonumber((value:gsub(",","."))) end
            end
            for _,socket in ipairs({{"EMPTY_SOCKET_META",1},{"EMPTY_SOCKET_RED",2},{"EMPTY_SOCKET_YELLOW",4},{"EMPTY_SOCKET_BLUE",8}}) do
                if _G[socket[1]] and text==_G[socket[1]] then m.sockets[#m.sockets+1]=socket[2] end
            end
            if classFormat and text:sub(1,#classFormat)==classFormat then
                m.mask=0
                for class,bit in pairs(A.classBits) do
                    local label=(LOCALIZED_CLASS_NAMES_MALE or {})[class]
                    local female=(LOCALIZED_CLASS_NAMES_FEMALE or {})[class]
                    if (label and text:find(label,1,true)) or (female and text:find(female,1,true)) then m.mask=m.mask+bit end
                end
            end
            if (ITEM_UNIQUE_EQUIPPABLE and text==ITEM_UNIQUE_EQUIPPABLE) or
                (ITEM_UNIQUE and text==ITEM_UNIQUE) then m.unique=true end
        end
    end
    scanner:Hide()
    self:ReadNativeEffects(m,lines)
    local expected,observed,total={},{},0
    for _,socket in ipairs({{"EMPTY_SOCKET_META",1},{"EMPTY_SOCKET_RED",2},{"EMPTY_SOCKET_YELLOW",4},{"EMPTY_SOCKET_BLUE",8}}) do
        local count=tonumber(stats[socket[1]]) or 0
        if count>0 then expected[socket[2]]=count;total=total+count end
    end
    if total>0 then
        for _,color in ipairs(m.sockets) do observed[color]=(observed[color] or 0)+1 end
        for color,count in pairs(expected) do if observed[color]~=count then m.unknownEnhancements=true;m.unknownEnhancementReason="socket-layout" end end
        if #m.sockets~=total then m.unknownEnhancements=true;m.unknownEnhancementReason="socket-layout" end
    end
    -- Never retain a partly populated item-cache tooltip. The visible tooltip
    -- already has bounded retries; the reader must allow the next read to succeed.
    if #lines==0 then m.unknownEnhancements=true;m.unknownEnhancementReason="tooltip-empty";return m end
    if m.unknownEnhancements then return m end
    cache[order[cursor] or ""]=nil
    order[cursor]=base;cursor=cursor%capacity+1
    cache[base]=m
    return m
end

