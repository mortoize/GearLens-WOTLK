local _,A=...
local min,max,log=math.min,math.max,math.log
A.adviceValuationVersion=1

-- Advice-only reference derivatives. Provenance and finite-difference inputs
-- are maintained in Development/Fixtures/advice_reference.json. These are
-- reference EPs, never measured DPS of the inspected character or GLS weights.
local references={
    MM={ap=1,agi=2.40062,haste=2.11096,crit=1.96586,hasteReference=60},
    ENH={ap=1,agi=1.74547,haste=2.23751,hasteReference=1006},
    ASSA={ap=1,agi=2.03419,haste=2.23871,hasteReference=411},
}
A.adviceDpsReferences=references
local function rank(c,key) return (c.talents or {})[key] or 0 end

-- Original talent coordinates are recovered from the already bundled Wrath
-- talent tree. InspectData still owns the snapshot and all foreign inspection.
local wanted={divineStrength="Divine Strength",ravenousDead="Ravenous Dead",endlessWinter="Endless Winter",
    abominationsMight="Abominations Might",sinisterCalling="Sinister Calling",lightningReflexes="Lightning Reflexes",
    combatExperience="Combat Experience",mentalDexterity="Mental Dexterity",naturesBlessing="Natures Blessing",
    pursuitOfJustice="Pursuit Of Justice",feralSwiftness="Feral Swiftness",fleetFooted="Fleet Footed"}
local function normalized(s) return (s or ""):lower():gsub("[^a-z]","") end
for class,trees in pairs(A.Talents and A.Talents.trees or {}) do
    local locations=A.talentLocations[class]
    if locations then
        for tree,t in ipairs(trees) do for _,node in ipairs(t.nodes) do
            for key,name in pairs(wanted) do if normalized(node.name)==normalized(name) then
                locations[key]={tree,node.row,node.col}
            end end
        end end
    end
end

function A:AdviceHealingMode(p)
    local selected=self:Settings().advice.healMode or "AUTO"
    if selected~="AUTO" then return selected end
    return p.id=="HOLYPR" and "DIRECT" or "RAID"
end
function A:AdviceUsesHasteTarget(p)
    -- Resto Shaman's generic GCD is optional, not a universal HPS minimum.
    -- An explicitly selected raid-heal plan may request that response target.
    if p.id=="RESTOSH" then return self:Settings().advice.healMode=="RAID" end
    if p.id=="HOLYPR" then return self:AdviceHealingMode(p)=="RAID" end
    return p.id=="DISC" or p.id=="HOLYPAL" or p.id=="RESTODR" or p.id=="BALANCE"
end

function A:TankStaminaMultiplier(p,c)
    c=c or {}
    if c.staminaMultiplier then return c.staminaMultiplier end
    local known=c.activeProfile==p.id and c.talents and not c.talentsUnknown
    local function points(key,reference) return known and rank(c,key) or reference end
    if p.class=="WARRIOR" then return 1+.03*points("vitality",3) end
    if p.class=="DEATHKNIGHT" then
        return (1+.01*points("veteranOfTheThirdWar",p.id=="BTANK" and 3 or 0))*(c.frostPresence==false and 1 or 1.08)
    end
    if p.class=="PALADIN" then return (1+.04*points("sacredDuty",2))*(1+.02*points("combatExpertise",3)) end
    if p.id=="BEAR" then return 1.25*(1+.02*points("heartOfTheWild",5))*(1+.02*points("survivalOfTheFittest",3)) end
    return 1
end

function A:AdvicePrimaryWeights(p,c,weights)
    local w=self.CopyStats(weights)
    local kings=self:Settings().model.raidKings~=false and 1.1 or 1
    local str,agi=kings,kings
    if p.class=="WARRIOR" then
        str=str*(1+.02*rank(c,"strengthOfArms"))
        if p.id=="FURY" then str=str*(1+.04*rank(c,"improvedBerserkerStance")) end
    elseif p.class=="PALADIN" then str=str*(1+.03*rank(c,"divineStrength"))
    elseif p.class=="DEATHKNIGHT" then
        str=str*(1+.02*rank(c,"veteranOfTheThirdWar"))*(1+.01*rank(c,"ravenousDead"))*
            (1+.02*rank(c,"endlessWinter"))*(1+.01*rank(c,"abominationsMight"))
    elseif p.class=="DRUID" then
        str=str*(1+.02*rank(c,"survivalOfTheFittest"));agi=agi*(1+.02*rank(c,"survivalOfTheFittest"))
    end
    local ap=w.ap or 0
    if ap>0 then
        local strAP=(p.class=="ROGUE" or p.class=="SHAMAN") and 1 or 2
        w.str=max(w.str or 0,strAP*ap)*str
        if p.class=="ROGUE" or p.class=="HUNTER" or p.class=="SHAMAN" or p.id=="CAT" then
            -- Preserve the reference's non-AP Agility benefit; never value an
            -- attribute below the AP it mechanically grants in the chosen raid.
            local ref=references[p.id]
            w.agi=max((w.agi or 0)*(ref and kings/1.1 or kings),agi*ap)
        end
        if p.id=="ENH" then w.int=max(w.int or 0,kings*rank(c,"mentalDexterity")/3*ap) end
    end
    return w
end

function A:AdviceCalibrateStats(c)
    local p=self.byID[c.activeProfile]
    if not p or not c.totals or c.inspected then return end
    if p.role=="HEAL" and UnitBonusHealing then
        local healing=UnitBonusHealing()
        if type(healing)=="number" then
            c.adviceHealingOffset=healing-max(c.totals.sp or 0,c.totals.heal or 0)
            c.adviceHealingInt=c.totals.int or 0
        end
    end
end

function A:AdviceHealingValue(s,p,c,caps)
    local mode=self:AdviceHealingMode(p)
    local sp=max(0,max(s.sp or 0,s.heal or 0)+(c.adviceHealingOffset or 0))
    if p.id=="RESTOSH" and c.adviceHealingInt then
        sp=sp+.05*rank(c,"naturesBlessing")*((s.int or 0)-c.adviceHealingInt)
    end
    local base,coefficient,cast
    if p.id=="RESTOSH" then
        if mode=="DIRECT" then base,coefficient,cast=1738,0.807+.02*rank(c,"tidalWaves"),1.5
        else base,coefficient,cast=1130,1.3428,2.5 end
    elseif p.id=="DISC" then
        if mode=="DIRECT" then base,coefficient,cast=2040,0.8068,1.5
        else base,coefficient,cast=2230,0.8068+.08*rank(c,"borrowedTime"),1.5 end
    elseif p.id=="RESTODR" then
        if mode=="DIRECT" then base,coefficient,cast=2035,0.6714,1.5
        else base,coefficient,cast=1690,1.88,1.5 end
    elseif p.id=="HOLYPR" then
        if mode=="DIRECT" then base,coefficient,cast=2200,0.526,3
        else base,coefficient,cast=1400,1.88,1.5 end
    else
        -- Holy Light's principal filler is mana capacity/sustainability. Do not
        -- equate an unlimited-mana healing-rate derivative with INT's value.
        local h=max(0,s.haste or 0);local scale=100*caps.rating.haste
        local v=(s.int or 0)*(p.weights.int or 0)+sp*(p.weights.sp or 0)
        v=v+(p.weights.haste or 0)*(scale+caps.haste)*log(1+h/scale)
        for _,k in ipairs({"crit","mp5","spi","sta"}) do v=v+(s[k] or 0)*(p.weights[k] or 0) end
        return v
    end
    -- Cast/GCD floor is applied per selected spell, not to all healing at the
    -- first generic GCD breakpoint. Equal heal/crit/bounce multipliers cancel.
    local multiplier=caps.hasteMultiplier or (c.raidHaste or 1)
    local speed=min(cast,multiplier*(1+max(0,s.haste or 0)/(100*caps.rating.haste)))
    local v=(base/coefficient+sp)*speed*(p.weights.sp or 1)
    for _,k in ipairs({"int","spi","mp5","crit","sta"}) do v=v+(s[k] or 0)*(p.weights[k] or 0) end
    return v
end

function A:AdviceStatValue(s,p,c,caps)
    if p.role=="HEAL" and c.level==80 then return self:AdviceHealingValue(s,p,c,caps),s.sp or 0 end
    if p.role=="TANK" and c.level==80 then
        local v=self:TankMetrics(s,p,c).value/100
        -- The dodge threshold does not remove front-facing parry. This is a
        -- separate optional reliability contribution, never a survival floor.
        if c.targetCanParry~=false and c.inFrontOfTarget~=false then
            local extra=max(0,min(s.exp or 0,caps.parryExpertise or caps.expertise)-(caps.expertise or 0))
            v=v+extra*.03
        end
        return v,0
    end
    local ref=references[p.id];local w=self.CopyStats(p.weights)
    if ref and c.level==80 then
        local unit=p.weights.ap or 1
        for _,k in ipairs({"agi","haste","crit"}) do if ref[k] then w[k]=ref[k]*unit end end
    end
    w=self:AdvicePrimaryWeights(p,c,w)
    local v=0
    for stat,amount in pairs(s) do
        local weight=w[stat] or 0
        if stat=="mhdps" then weight=w.dps or 0 elseif stat=="ohdps" then weight=(w.dps or 0)*.5 end
        if stat=="hit" then
            if p.class=="ROGUE" or p.id=="ENH" or p.id=="FDPS" then
                local a,b=min(caps.melee,caps.spell),max(caps.melee,caps.spell)
                amount=min(amount,a)+.65*max(0,min(amount,b)-a)+.2*max(0,min(amount,caps.white)-b)
            elseif p.model.hit=="spell" then amount=min(amount,caps.spell)
            elseif p.id=="FURY" then amount=min(amount,caps.melee)+.2*max(0,min(amount,caps.white)-caps.melee)
            elseif p.id=="UH" then amount=min(amount,caps.melee)+.3*max(0,min(amount,caps.spell)-caps.melee)
            else amount=min(amount,caps.melee) end
        elseif stat=="exp" then amount=min(amount,caps.expertise)
        elseif stat=="arp" then amount=min(amount,caps.arp)
        elseif stat=="haste" and ref and c.level==80 then
            local conversion=100*caps.rating.haste/(p.id=="ENH" and 1.3 or 1)
            amount=(conversion+ref.hasteReference)*log(1+max(0,amount)/conversion)
        end
        if stat~="sp" and stat~="heal" and stat~="damage" then v=v+amount*weight end
    end
    v=v+max(s.sp or 0,p.role=="HEAL" and (s.heal or 0) or (s.damage or 0))*(w.sp or 0)
    local primary=(p.class=="WARRIOR" or p.class=="DEATHKNIGHT" or p.id=="RET") and (s.str or 0) or
        (p.class=="ROGUE" or p.class=="HUNTER" or p.id=="CAT") and (s.agi or 0) or (s.sp or 0)
    return v,primary
end

function A:AdvicePolicyEnchant(item,p,c,slot)
    if self:Settings().advice.utilityEnchants==false then return end
    local skills=c.skills or {}
    if slot==15 and (skills[11] or 0)>=400 then
        return p.id=="HOLYPAL" and 3728 or ((p.weights.sp and not p.weights.dps) and 3722 or 3730)
    end
    if slot==8 then
        if (skills[4] or 0)>=405 then return 3606 end
        local passive=(p.class=="PALADIN" and rank(c,"pursuitOfJustice")>0) or
            (p.id=="CAT" and rank(c,"feralSwiftness")>0) or (p.class=="ROGUE" and rank(c,"fleetFooted")>0)
        if not passive then return 3232 end
    end
    if slot==10 and p.role~="TANK" and (skills[4] or 0)>=400 then
        local caps=self:AdviceCaps(p,c)
        if p.role=="HEAL" then
            local s=self.CopyStats(c.totals);local old=self:AdviceHealingValue(s,p,c,caps)
            s.haste=(s.haste or 0)+340
            if self:AdviceHealingValue(s,p,c,caps)<=old+.000001 then return end
        end
        return 3604
    end
end
