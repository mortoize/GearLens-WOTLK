local _, A = ...
local min,max,floor=math.min,math.max,math.floor
local function copy(s) local r={};for k,v in pairs(s or {}) do r[k]=v end;return r end
A.CopyStats=copy
function A:ModelItemStats(item,slot)
    local s=copy(item.meta.s)
    if s.armor and (item.meta.c~=4 or item.meta.sub==0) then
        s.bonusarmor=(s.bonusarmor or 0)+s.armor;s.armor=nil
    end
    if s.dps then s[slot==17 and "ohdps" or "mhdps"]=s.dps;s.dps=nil end
    return s
end
function A:AddStats(dst,src,scale)
    for k,v in pairs(src or {}) do dst[k]=(dst[k] or 0)+v*(scale or 1) end
    return dst
end

-- Rating units are percentages, not fractions. Level-80 original Wrath constants.
A.rating={def=4.918498039,dodge=45.25018692,parry=45.25018692,block=16.39499474,
    meleeHit=32.78998947,spellHit=26.23199272,exp=8.1974969,arp=13.99572614,haste=32.78998947,res=94.27122498}
local rules={
 ARMS={hit="melee",expertise=4,arp=10},FURY={hit="dual",melee=3},PROTWAR={tank=true},
 HOLYPAL={haste=15,softHaste=true},PROTPAL={tank=true,expertise=6},RET={hit="melee",expertise=0},
 BM={hit="ranged"},MM={hit="ranged"},SV={hit="ranged"},
 ASSA={hit="poison",melee=5,spell=5},COMBAT={hit="dual",melee=5,spell=5,expertise=10},SUB={hit="dual",melee=5,spell=5},
 DISC={haste=6,borrowed=25,softHaste=true},HOLYPR={softHaste=true},SHADOW={hit="spell",spell=3,selfRaidHit=3},
 BDPS={hit="melee",expertise=6},BTANK={tank=true,expertise=6},FDPS={hit="hybrid",melee=3,spell=3,expertise=5},
 FTANK={tank=true,melee=3,expertise=5},UH={hit="hybrid2h",spell=3,expertise=5},
 ELE={hit="spell",spell=3},ENH={hit="poison",melee=6,expertise=9},RESTOSH={softHaste=true},
 ARCANE={hit="spell",spell=6},FIRE={hit="spell"},FROSTM={hit="spell",spell=3},
 AFF={hit="spell",spell=3},DEMO={hit="spell"},DESTRO={hit="spell"},
 BALANCE={hit="spell",spell=4,selfRaidHit=3},CAT={hit="melee",expertise=10},BEAR={tank=true,bear=true,critTalent=6,expertise=10},
 RESTODR={haste=10,celestial=3,softHaste=true},
}
for _,p in ipairs(A.profiles) do p.model=rules[p.id] end

local function talent(c,name,default)
    if c and c.active and c.talents then return c.talents[name] or 0 end
    return default or 0
end
function A:RacialExpertise(c,item)
    if not c or not c.own or not item or item.meta.c~=2 then return 0 end
    local sub=item.meta.sub
    if c.race=="Human" and (sub==4 or sub==5 or sub==7 or sub==8) then return 3
    elseif c.race=="Orc" and (sub==0 or sub==1 or sub==13) then return 5
    elseif c.race=="Dwarf" and (sub==4 or sub==5) then return 5 end
    return 0
end
function A:Caps(p,c,item)
    local r=p.model or {};local own=c and c.own
    if not item and own and c.actualItems and c.actualItems[16] then item=c.actualItems[16].item end
    local active=own and c.activeProfile==p.id
    local t={active=active,talents=c and c.talents}
    local weapon=item
    if weapon and weapon.meta.c~=2 and own and c.actualItems and c.actualItems[16] then weapon=c.actualItems[16].item end
    local melee,spell,expertise=r.melee or 0,r.spell or 0,r.expertise or 0
    if active then
        if p.class=="WARRIOR" then melee=talent(t,"precision");expertise=2*talent(t,"strengthOfArms")+4*talent(t,"weaponMastery")
        elseif p.class=="ROGUE" then melee=talent(t,"precision");spell=melee;expertise=5*talent(t,"weaponExpertise")
        elseif p.class=="HUNTER" then melee=talent(t,"focusedAim")
        elseif p.class=="DEATHKNIGHT" then
            melee=weapon and weapon.meta.inv~=17 and talent(t,"nervesOfColdSteel") or 0
            spell=talent(t,"virulence");expertise=2*talent(t,"veteranOfTheThirdWar")+talent(t,"tundraStalker")+talent(t,"rageOfRivendare")
        elseif p.class=="SHAMAN" then melee=2*talent(t,"dualWieldSpecialization");spell=talent(t,"elementalPrecision");expertise=3*talent(t,"unleashedRage")
        elseif p.class=="PALADIN" then expertise=2*talent(t,"combatExpertise")
        elseif p.class=="MAGE" then spell=talent(t,"precision")+(p.id=="ARCANE" and talent(t,"arcaneFocus") or 0)
        elseif p.class=="WARLOCK" then spell=talent(t,"suppression")
        elseif p.class=="PRIEST" then spell=talent(t,"shadowFocus")
        elseif p.class=="DRUID" then spell=2*talent(t,"balanceOfPower");expertise=5*talent(t,"primalPrecision") end
    end
    local racial=own and c.race=="Draenei" and 1 or 0
    local selfRaid=r.selfRaidHit or 0
    if active and p.id=="SHADOW" then selfRaid=talent(t,"misery")
    elseif active and p.id=="BALANCE" then selfRaid=talent(t,"improvedFaerieFire") end
    local raid=max(selfRaid,own and (c.raidSpellHit or 0) or 3)
    if item and item.meta.c~=2 and own and c.actualItems and c.actualItems[16] then item=c.actualItems[16].item end
    local raceExp=self:RacialExpertise(c,item)
    if active and c.expertisePassive then
        expertise=c.expertisePassive+(p.class=="WARRIOR" and 4*talent(t,"weaponMastery") or 0)
    end
    local haste=r.haste or 0
    if active then
        if p.id=="DISC" then haste=2*talent(t,"enlightenment")
        elseif p.id=="RESTODR" then haste=2*talent(t,"giftOfTheEarthmother")
        elseif p.id=="HOLYPAL" then haste=3*talent(t,"judgementsOfThePure") end
    end
    local raidHaste=own and c.raidHaste or 1.05*1.03
    local extra=p.id=="DISC" and (1+(active and 5*talent(t,"borrowedTime") or (r.borrowed or 0))/100) or
        p.id=="RESTODR" and (1+(active and talent(t,"celestialFocus") or (r.celestial or 0))/100) or 1
    local hasteCap=max(0,(1.5/((1+haste/100)*(raidHaste or 1)*extra)-1)*100*self.rating.haste)
    return {melee=max(0,8-melee-racial)*self.rating.meleeHit,
        spell=max(0,17-spell-raid-racial)*self.rating.spellHit,
        white=max(0,27-melee-racial)*self.rating.meleeHit,
        expertise=max(0,26-expertise-raceExp)*self.rating.exp,
        arp=max(0,100-(r.arp or 0))*self.rating.arp,haste=hasteCap}
end

local function segments(v,cuts,weights)
    local result,previous=0,0
    for i,cap in ipairs(cuts) do
        local part=max(0,min(v,cap)-previous);result=result+part*(weights[i] or 0);previous=cap
    end
    return result
end
function A:Diminish(chance,cap,k)
    return chance>0 and 1/(1/cap+k/chance) or 0
end
function A:TankMetrics(s,p,c,item)
    c=c or {};local cl=p.class;local bear=p.id=="BEAR"
    local r=self.rating
    local defSkill=400+floor((s.def or 0)/r.def+0.00001)+(s.defskill or 0)
    local critTalent=bear and 6 or 0
    if c.activeProfile==p.id and bear then critTalent=2*((c.talents or {}).survivalOfTheFittest or 0) end
    local crit=max(0,5.6-(defSkill-400)*0.04-(s.res or 0)/r.res-critTalent)
    local k=bear and 0.972 or 0.956
    local dodgeCap=bear and 116.890707 or 88.129021
    local agiPerDodge=bear and 47.84688995 or cl=="PALADIN" and 59.88023952 or 84.74576271
    local defenseAvoid=max(0,(s.def or 0)/r.def)*0.04
    local defenseFlat=(s.defskill or 0)*0.04
    local agi=(s.agi or 0)*(c.agilityMultiplier or 1)+(c.agilityOffset or 0)
    local str=(s.str or 0)*(c.strengthMultiplier or 1)+(c.strengthOffset or 0)
    local dodge=self:Diminish((s.dodge or 0)/r.dodge+agi/agiPerDodge+defenseAvoid,dodgeCap,k)+defenseFlat
    local parry=bear and 0 or self:Diminish(((s.parry or 0)+(cl=="DEATHKNIGHT" and str*0.25 or 0))/r.parry+defenseAvoid,47.003525,k)+(s.parryPct or 0)+defenseFlat
    local miss=self:Diminish(defenseAvoid,16,k)+defenseFlat
    local staMultiplier=c.staminaMultiplier or (bear and 1.25*1.1*1.06 or cl=="DEATHKNIGHT" and 1.08*(p.id=="BTANK" and 1.06 or 1) or cl=="PALADIN" and 1.08*1.06 or 1.06)
    local armorMultiplier=c.armorMultiplier or (bear and 4.7*1.1*1.33 or cl=="DEATHKNIGHT" and 1.6*1.1 or 1.1)
    local hp=(c.baseHealth or 8000)+(s.sta or 0)*10*staMultiplier*(1+(s.stamPct or 0))+(s.health or 0)*(c.healthMultiplier or 1)
    local armor=((s.armor or 0)*armorMultiplier+(s.bonusarmor or 0)+agi*2)*(1+(s.armorPct or 0))
    if c.liveHealth and c.liveArmor and c.totals then
        local old=c.totals
        hp=c.liveHealth+(((s.sta or 0)+(c.staminaOffset or 0))*(1+(s.stamPct or 0))-
            ((old.sta or 0)+(c.staminaOffset or 0))*(1+(old.stamPct or 0)))*10*staMultiplier+
            ((s.health or 0)-(old.health or 0))*(c.healthMultiplier or 1)
        local raw=c.liveArmor/(1+(old.armorPct or 0))+((s.armor or 0)-(old.armor or 0))*armorMultiplier+
            (s.bonusarmor or 0)-(old.bonusarmor or 0)+2*((s.agi or 0)-(old.agi or 0))*(c.agilityMultiplier or 1)
        armor=raw*(1+(s.armorPct or 0))
    end
    local reduction=min(0.75,max(0,armor)/(max(0,armor)+16635))
    local eh=max(1,hp)/(1-reduction)
    -- Burst survival is primary. Avoidance is a secondary, diminishing contribution.
    dodge=max(0,dodge+(c.dodgeOffset or 0));parry=max(0,parry+(c.parryOffset or 0))
    local avoidance=min(0.85,(dodge+parry+miss)/100)
    local shield=not bear and cl~="DEATHKNIGHT" and ((s.bv or 0)+str*0.5)*min(0.6,(5+(s.block or 0)/r.block+defenseAvoid+defenseFlat)/100) or 0
    local caps=self:Caps(p,c,item)
    local reliability=min(s.hit or 0,caps.melee)*5+min(s.exp or 0,caps.expertise)*3
    return {value=eh*(1+0.25*avoidance)+shield*2-crit*20000+reliability,health=hp,armor=armor,
        dodge=dodge,parry=parry,miss=miss,crit=crit,defense=defSkill,eh=eh}
end

function A:Utility(s,p,c,item)
    if c and c.level and c.level~=80 then
        local stats=copy(s)
        stats.dps=(stats.dps or 0)+(stats.mhdps or 0)+.5*(stats.ohdps or 0)
        stats.mhdps=nil;stats.ohdps=nil
        return self:Weighted(stats,p)
    end
    if p.role=="TANK" then return self:TankMetrics(s,p,c,item).value/100 end
    local caps=self:Caps(p,c,item);local model=p.model or {};local total=0
    for key,value in pairs(s) do
        if key~="sp" and key~="heal" and key~="damage" then
            local w=p.weights[key] or (key=="health" and (p.weights.sta or 0)/10) or 0
            if key=="mhdps" then w=p.weights.dps or 0
            elseif key=="ohdps" then w=(p.weights.dps or 0)*0.5 end
            if key=="hit" then
                if model.hit=="spell" then value=min(value,caps.spell)
                elseif model.hit=="ranged" then value=min(value,caps.melee)
                elseif model.hit=="dual" then value=segments(value,{caps.melee,caps.white},{1,0.2})
                elseif model.hit=="poison" or model.hit=="hybrid" then
                    value=segments(value,{min(caps.melee,caps.spell),max(caps.melee,caps.spell),caps.white},{1,0.65,0.2})
                elseif model.hit=="hybrid2h" then value=segments(value,{caps.melee,caps.spell},{1,0.3})
                else value=min(value,caps.melee) end
            elseif key=="exp" then value=min(value,caps.expertise)
            elseif key=="arp" then
                value=min(value,caps.arp)
            elseif key=="haste" and model.softHaste then value=min(value,caps.haste)+max(0,value-caps.haste)*0.3 end
            total=total+value*w
        end
    end
    return total+max(s.sp or 0,p.role=="HEAL" and (s.heal or 0) or (s.damage or 0))*(p.weights.sp or 0)
end

function A:ModelBase(item,p,c,slot)
    if c and c.totals then
        local base=copy(c.totals)
        local worn=(c.actualItems or {})[slot or (self.slotIDs[self.invLocations[item.meta.inv]] or {})[1]]
        if worn then self:AddStats(base,worn.s,-1) end
        return base
    end
    if p.role=="TANK" then return {sta=2200,armor=20000,bonusarmor=2000,def=p.id=="BEAR" and 0 or 690,dodge=500,parry=400,agi=150,str=150} end
    return {}
end

function A:ModelValue(item,p,c,slot,enhancements)
    slot=slot or (self.slotIDs[self.invLocations[item.meta.inv]] or {})[1]
    local base=self:ModelBase(item,p,c,slot)
    local total=copy(base);self:AddStats(total,self:ModelItemStats(item,slot));self:AddStats(total,enhancements)
    local divisor=p.role=="TANK" and 1 or self:Divisor(p)
    return (self:Utility(total,p,self:EffectContext(c,item,slot),item)-self:Utility(base,p,self:EffectContext(c,nil,slot),item))/divisor,total,base
end
