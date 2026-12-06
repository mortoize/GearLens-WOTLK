local _,A=...
-- A spell-mechanic rule, not an equipment-ID -> score/stat catalog. Buff amount
-- and duration are read from the native item's text. Source: WoWSims DK items.go
-- Rune Strike -> dodge, 80% chance, 10s ICD, refreshable 20s aura (Insolence).
local reader=A.ReadNativeEffects
function A:ReadNativeEffects(m,lines)
    reader(self,m,lines)
    local remaining={}
    for _,domain in ipairs(m.effectBounds or {}) do
        local text=domain.text:lower()
        local rune=m.inv==28 and domain.stat=='dodge' and text:find('rune strike',1,true)
        if rune and domain.duration==20 and domain.maxStacks==1 and text:find('chance',1,true) then
            m.effects[#m.effects+1]={kind='rune-strike-dodge',s={dodge=domain.amount},duration=domain.duration,
                chance=.8,icd=10,key=text,estimated=true}
        elseif rune and not text:find('chance',1,true) and domain.duration==5 and domain.maxStacks==1 then
            m.effects[#m.effects+1]={kind='rune-strike-dodge',s={dodge=domain.amount},duration=domain.duration,
                chance=1,icd=0,key=text,estimated=true}
        elseif rune and not text:find('chance',1,true) and domain.duration==15 and domain.maxStacks==5 then
            m.effects[#m.effects+1]={kind='rune-strike-dodge-stack',s={dodge=domain.amount},duration=domain.duration,
                maxStacks=domain.maxStacks,states=domain.states,key=text,estimated=true}
        else remaining[#remaining+1]=domain end
    end
    m.effectBounds=remaining
end

-- Renewal process with an ICD and Poisson eligible casts. A refreshable aura's
-- uptime is E[min(inter-proc-time,duration)] / E[inter-proc-time], not simply
-- duration/ICD (which incorrectly forces 100% uptime).
function A:RefreshingProcUptime(duration,icd,chance,triggersPerSecond)
    local rate=chance*triggersPerSecond
    if rate<=0 or duration<=0 then return 0 end
    local mean=icd+1/rate
    if duration<=icd then return duration/mean end
    return math.min(1,(icd+(1-math.exp(-rate*(duration-icd)))/rate)/mean)
end
local rateCache=setmetatable({}, {__mode="k"})
function A:RuneStrikeRate(p,c)
    if p.class~='DEATHKNIGHT' or p.role~='TANK' then return 0 end
    if c and c.runeStrikeRate~=nil then return math.max(0,c.runeStrikeRate) end
    local weapon=c and c.actualItems and c.actualItems[16]
    local speed=c and c.weaponAttackSpeed or weapon and weapon.item.meta.weaponSpeed or 3.5
    speed=math.max(.5,tonumber(speed) or 3.5)
    local stats=c and c.totals
    if not stats then stats=self:ModelBase({meta={inv=28}},p,nil,18) end
    local incoming=c and c.bossAttackInterval or 2
    local group=stats and rateCache[stats]
    local cached=group and group[p.id]
    if cached and cached.speed==speed and cached.incoming==incoming and cached.dodgeOffset==(c and c.dodgeOffset) and cached.parryOffset==(c and c.parryOffset) then return cached.rate end
    local tank=self:TankMetrics(stats,p,c or {level=80})
    -- Reference boss melee cadence: one attack / 2s. Actual character avoidance
    -- supplies opportunities; outgoing weapon cadence caps consumption. This is
    -- an explicit analytical tanking scenario, not a rotation simulator.
    local rate=math.min(1/speed,math.max(0,tank.dodge+tank.parry)/100/math.max(.5,incoming))
    if stats then
        group=group or {};rateCache[stats]=group
        group[p.id]={speed=speed,incoming=incoming,dodgeOffset=c and c.dodgeOffset,parryOffset=c and c.parryOffset,rate=rate}
    end
    return rate
end
function A:EffectUptime(effect,p,c)
    if effect.kind=='rune-strike-dodge' then
        return self:RefreshingProcUptime(effect.duration,effect.icd,effect.chance,self:RuneStrikeRate(p,c))
    end
    return math.min(1,effect.duration/effect.cooldown)
end

function A:EffectDistribution(effect,p,c)
    if effect.kind=='rune-strike-dodge-stack' then
        local rate=self:RuneStrikeRate(p,c)
        local off=math.exp(-rate*effect.duration);local refresh=1-off
        local result={{s={},probability=off}}
        for stack=1,effect.maxStacks do
            local probability=stack==effect.maxStacks and refresh^stack or off*refresh^stack
            result[#result+1]={s={dodge=effect.s.dodge*stack},probability=probability}
        end
        return result
    end
    local uptime=self:EffectUptime(effect,p,c)
    return {{s={},probability=1-uptime},{s=effect.s,probability=uptime}}
end
