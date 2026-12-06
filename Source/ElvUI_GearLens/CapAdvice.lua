local _,A=...
local min,max,ceil,floor,abs=math.min,math.max,math.ceil,math.floor,math.abs
-- Advice has its own constraint model. The historical GLS model/anchors and
-- InspectData metric signatures are intentionally independent of this planner.
A.capAdviceVersion=1
local arpProfiles={ARMS=true,FURY=true,COMBAT=true,SUB=true,BDPS=true,FDPS=true,MM=true,BM=true,CAT=true}
local expertiseProfiles={ARMS=true,FURY=true,RET=true,ASSA=true,COMBAT=true,SUB=true,BDPS=true,FDPS=true,ENH=true,CAT=true}
-- Reference rotation targets, not universal minimum haste for every caster.
local hasteProfiles={DISC=true,HOLYPAL=true,RESTODR=true,BALANCE=true}
local capStats={"hit","exp","arp","haste","def","res"}
local statNames={hit="Hit rating",exp="Expertise rating",arp="Armor Penetration",haste="Haste rating"}
local function tick() if A.TooltipWorkYield then A:TooltipWorkYield() end end
local function copy(s) return A.CopyStats(s) end
local function rank(c,k) return (c.talents or {})[k] or 0 end
local function whole(x) return ceil(max(0,x)-0.000001) end
local function scalarKey(t)
    local keys,parts={},{}
    for k,v in pairs(t or {}) do if type(v)~="table" then keys[#keys+1]=k end end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    for _,k in ipairs(keys) do parts[#parts+1]=tostring(k).."="..tostring(t[k]) end
    return table.concat(parts,",")
end

function A:AdviceProfile(c)
    return self.byID[c.activeProfile]
end

function A:AdviceGlyphs(c)
    if c.glyphs then return c.glyphs,c.glyphsKnown~=false end
    local result={}
    if not c.inspected and GetGlyphSocketInfo then
        local group=GetActiveTalentGroup and GetActiveTalentGroup() or 1
        for socket=1,6 do
            local enabled,_,spell=GetGlyphSocketInfo(socket,group)
            if enabled and spell then result[spell]=true end
        end
        return result,true
    end
    return result,false
end
function A:CapAdviceKey(c)
    local settings=self:Settings();local glyphs,known=self:AdviceGlyphs(c)
    local parts={self.capAdviceVersion,c.activeProfile,self:AdviceProfile(c).id,c.level,c.race or "",c.gear or "",scalarKey(c.totals),
        scalarKey(c.skills),scalarKey(c.talents),scalarKey(glyphs),tostring(known),scalarKey(settings.model),
        scalarKey(settings.advice),scalarKey(settings.qualities),tostring(c.professionsReported),tostring(c.raidSpellHit),tostring(c.raidHaste),tostring(c.heroicPresence),
        tostring(c.expertisePassive),tostring(c.baseDefenseSkill),tostring(c.targetLevel),tostring(c.adviceStance),
        tostring(c.battleStanceArpBonus),tostring(c.sealOfVengeance),tostring(c.unknownEffects),
        tostring(c.estimatedEffects),tostring(c.unknownProfessions)}
    for slot=1,18 do
        local a=c.actualItems[slot]
        if a then parts[#parts+1]=slot..":"..a.item.link..":"..a.item.enchant..":"..scalarKey(a.gems) end
    end
    return table.concat(parts,";")
end

function A:AdviceCaps(p,c)
    local r=self:AdviceRatings(c.level);local settings=self:Settings().model
    local raid=c.inspected and (settings.raidSpellHit and 3 or 0) or (c.raidSpellHit or 0)
    local raidHaste=c.inspected and (settings.raidHaste and 1.05*1.03 or 1) or (c.raidHaste or 1)
    local presence=(c.race=="Draenei" or c.heroicPresence or settings.heroicPresence) and 1 or 0
    local target=c.targetLevel or (c.level+3)
    local delta=target-c.level
    local dodgeExpertise=(delta>=3 and 6.5 or 5+max(0,delta)*.5)*4
    local melee,spell,expertise,dodgeReduction,arpBonus=0,0,0,0,0
    if p.class=="WARRIOR" then
        melee=rank(c,"precision");expertise=2*rank(c,"strengthOfArms")+2*rank(c,"vitality")
        dodgeReduction=4*rank(c,"weaponMastery")
        if p.id=="ARMS" and c.adviceStance~="BERSERKER" then arpBonus=10+(c.battleStanceArpBonus or 0) end
    elseif p.class=="ROGUE" then
        melee=rank(c,"precision");spell=melee;expertise=5*rank(c,"weaponExpertise")
        arpBonus=3*rank(c,"serratedBlades")
    elseif p.class=="HUNTER" then melee=rank(c,"focusedAim")
    elseif p.class=="DEATHKNIGHT" then
        local mh,oh=c.actualItems[16],c.actualItems[17]
        if mh and oh and mh.item.meta.c==2 and oh.item.meta.c==2 and mh.item.meta.inv~=17 then melee=rank(c,"nervesOfColdSteel") end
        spell=rank(c,"virulence")
        expertise=2*rank(c,"veteranOfTheThirdWar")+rank(c,"tundraStalker")+rank(c,"rageOfRivendare")
        arpBonus=2*rank(c,"bloodGorged")
    elseif p.class=="SHAMAN" then
        local oh=c.actualItems[17]
        if oh and oh.item.meta.c==2 then melee=2*rank(c,"dualWieldSpecialization") end
        spell=rank(c,"elementalPrecision");expertise=3*rank(c,"unleashedRage")
    elseif p.class=="PALADIN" then
        expertise=2*rank(c,"combatExpertise")
        local glyphs,known=self:AdviceGlyphs(c)
        if known and glyphs[56416] and c.sealOfVengeance~=false then expertise=expertise+10 end
    elseif p.class=="MAGE" then spell=rank(c,"precision")+(p.id=="ARCANE" and rank(c,"arcaneFocus") or 0)
    elseif p.class=="WARLOCK" then spell=rank(c,"suppression")
    elseif p.class=="PRIEST" then spell=rank(c,"shadowFocus");raid=max(raid,rank(c,"misery"))
    elseif p.class=="DRUID" then
        spell=2*rank(c,"balanceOfPower");expertise=5*rank(c,"primalPrecision")
        raid=max(raid,rank(c,"improvedFaerieFire"))
    end
    -- Live passive expertise is usable only for the same worn weapon/build.
    -- Ratings are recomputed below, so temporary rating procs cannot pay a floor.
    if not c.inspected and c.expertisePassive then expertise=c.expertisePassive end
    local expNeed,weaponArp=0,nil
    local weapons=0
    for _,slot in ipairs({16,17}) do
        local a=c.actualItems[slot];local item=a and a.item
        if item and item.meta.c==2 then
            weapons=weapons+1
            expNeed=max(expNeed,dodgeExpertise-expertise-dodgeReduction-self:RacialExpertise(c,item))
            local bonus=0
            if item.meta.sub==4 or item.meta.sub==5 then bonus=3*rank(c,"maceSpecialization") end
            weaponArp=weaponArp and min(weaponArp,bonus) or bonus
        end
    end
    if weapons==0 then expNeed=max(0,dodgeExpertise-expertise-dodgeReduction) end
    arpBonus=arpBonus+(weaponArp or 0)
    local hasteMultiplier=raidHaste
    if p.id=="DISC" then hasteMultiplier=hasteMultiplier*(1+.02*rank(c,"enlightenment"))*(1+.05*rank(c,"borrowedTime"))
    elseif p.id=="HOLYPAL" then hasteMultiplier=hasteMultiplier*(1+.03*rank(c,"judgementsOfThePure"))
    elseif p.id=="RESTODR" then hasteMultiplier=hasteMultiplier*(1+.02*rank(c,"giftOfTheEarthmother"))*(1+.01*rank(c,"celestialFocus"))
    elseif p.id=="BALANCE" then hasteMultiplier=hasteMultiplier*(1+.01*rank(c,"celestialFocus"))*(rank(c,"naturesGrace")>0 and 1.2 or 1) end
    local physicalMiss=delta>=3 and 8 or delta==2 and 6 or delta==1 and 5.5 or 5
    local spellMiss=delta>=3 and 17 or delta==2 and 6 or delta==1 and 5 or 4
    local caps={melee=whole((physicalMiss-melee-presence)*r.meleeHit),
        spell=whole((spellMiss-spell-raid-presence)*r.spellHit),
        white=whole((physicalMiss+19-melee-presence)*r.meleeHit),
        expertise=whole(max(0,expNeed)*r.exp),arp=whole((100-arpBonus)*r.arp),
        haste=whole((1.5/hasteMultiplier-1)*100*r.haste),arpBonus=arpBonus,rating=r,
        targetLevel=target,presence=presence,raidSpellHit=raid,raidHaste=raidHaste}
    return caps
end

function A:AdviceCritRisk(s,p,c)
    if p.role~="TANK" then return 0 end
    local r=self:AdviceRatings(c.level)
    local skill=(c.baseDefenseSkill or c.level*5)+floor(max(0,s.def or 0)/r.def+0.000001)+(s.defskill or 0)
    local talent=p.id=="BEAR" and 2*rank(c,"survivalOfTheFittest") or 0
    return max(0,5+((c.targetLevel or c.level+3)*5-skill)*.04-(s.res or 0)/r.res-talent)
end
local function segmented(value,a,b,d)
    local first=min(value,a);local second=max(0,min(value,b)-a)
    return first+.65*second+.2*max(0,min(value,d or b)-b)
end
function A:AdviceFillValue(s,p,c,caps)
    if p.role=="TANK" and c.level==80 then return self:TankMetrics(s,p,c).value/100,0 end
    local value,primary=0,0
    for stat,amount in pairs(s) do
        local w=p.weights[stat] or 0
        if stat=="mhdps" then w=p.weights.dps or 0 elseif stat=="ohdps" then w=(p.weights.dps or 0)*.5 end
        if stat=="hit" then
            if p.class=="ROGUE" or p.id=="ENH" or p.id=="FDPS" then amount=segmented(amount,min(caps.melee,caps.spell),max(caps.melee,caps.spell),caps.white)
            elseif p.model.hit=="spell" then amount=min(amount,caps.spell)
            elseif p.id=="FURY" then amount=min(amount,caps.melee)+.2*max(0,min(amount,caps.white)-caps.melee)
            elseif p.id=="UH" then amount=min(amount,caps.melee)+.3*max(0,min(amount,caps.spell)-caps.melee)
            else amount=min(amount,caps.melee) end
        elseif stat=="exp" then amount=min(amount,caps.expertise)
        elseif stat=="arp" then amount=min(amount,caps.arp)
        elseif stat=="haste" and (p.id=="DISC" or p.id=="RESTODR") then amount=min(amount,caps.haste)+.3*max(0,amount-caps.haste)
        elseif stat=="str" and p.id=="FURY" then w=w*(1+.04*rank(c,"improvedBerserkerStance")) end
        if stat~="heal" and stat~="damage" and stat~="sp" then value=value+amount*w end
    end
    value=value+max(s.sp or 0,p.role=="HEAL" and (s.heal or 0) or (s.damage or 0))*(p.weights.sp or 0)
    if p.class=="WARRIOR" or p.class=="DEATHKNIGHT" or p.id=="RET" then primary=s.str or 0
    elseif p.class=="ROGUE" or p.class=="HUNTER" or p.id=="CAT" then primary=s.agi or 0
    elseif p.id=="HOLYPAL" then primary=s.int or 0 else primary=s.sp or 0 end
    return value,primary
end
local function metaValue(c,p,colors,headGems)
    local head=c.actualItems[1]
    if not head then return 1 end
    local result,hasSocket=0,false
    for i,color in ipairs(A:SocketColors(head.item,c)) do if color==1 then
        hasSocket=true;local id=(headGems or head.gems)[i]
        if id and A:MetaApproved(id,p) then
            if A:MetaActive(id,colors or c.colors) then return 1 end
            local total,met=0,0
            for _,rule in ipairs(A.metaConditions[A.gemInfo[id].condition] or {}) do
                if rule[2]==5 and rule[3]==0 then total=total+rule[4];met=met+min(rule[4],max(0,(colors or c.colors)[rule[1]] or 0)) end
            end
            result=max(result,total>0 and .5*met/total or 0)
        end
    end end
    return not hasSocket and 1 or result
end
local function objective(s,p,c,goals,colors,missing,headGems)
    local gap=0
    for _,g in ipairs(goals) do gap=gap+max(0,g.need-(s[g.stat] or 0))/g.unit end
    local value,primary=A:AdviceFillValue(s,p,c,c.capCaps)
    return {crit=A:AdviceCritRisk(s,p,c),meta=metaValue(c,p,colors,headGems),gap=gap,missing=missing or 0,fill=value,primary=primary}
end
local function better(a,b)
    if not b then return true end
    for _,key in ipairs({"crit","meta","gap","missing","fill","primary"}) do
        if abs(a[key]-b[key])>0.000001 then
            if key=="meta" or key=="fill" or key=="primary" then return a[key]>b[key] end
            return a[key]<b[key]
        end
    end
    return false
end
local function legalItem(a,p,c)
    return a and not a.unknown and not a.professionUnknown and A:IsQualityEnabled(a.item) and A:Eligible(a.item,p,c)
end
local function missingGems(c)
    local count=0
    for _,a in pairs(c.actualItems) do for i in ipairs(A:SocketColors(a.item,c)) do if not a.gems[i] then count=count+1 end end end
    return count
end
local function mutations(c,p)
    local result={};local palette=A:LegalGemPalette(p,c,4)
    for slot=1,18 do
        local a=c.actualItems[slot]
        if legalItem(a,p,c) then
            for i,color in ipairs(A:SocketColors(a.item,c)) do
                local choices=color==1 and A:MetaChoices(p,c,slot) or palette
                result[#result+1]={slot=slot,index=i,ids=choices,kind="gem"}
            end
            result[#result+1]={slot=slot,ids=A:AdviceEnchantCandidates(a.item,p,c,slot),kind="enchant"}
        end
    end
    return result
end
local function trial(c,p,m,id)
    local a=c.actualItems[m.slot];local ids=copy(a.gems);local item=a.item
    local colors=c.colors;local missing=missingGems(c)
    local enchant=item.enchant
    if m.kind=="gem" then
        if id==ids[m.index] then return end
        ids[m.index]=nil
        if not A:GemAllowed(id,c,m.slot,ids) then return end
        local gem=A.gemInfo[id];local socket=A:SocketColors(item,c)[m.index]
        if (socket==1)~=(gem.color==1) then return end
        if not a.gems[m.index] then missing=missing-1 end
        ids[m.index]=id
        colors=A:GemColors(a.gems,copy(c.colors),-1);A:GemColors(ids,colors)
    else
        if id==enchant then return end
        enchant=id
    end
    local stats=A:ModelItemStats(item,m.slot)
    local gems=A:GemStats(item,ids,c,m.slot);A:AddStats(stats,gems)
    local ench=A:EnchantStats(enchant,item,p,c)
    if not ench then return end
    A:AddStats(stats,ench)
    local total=copy(c.totals);A:AddStats(total,a.s,-1);A:AddStats(total,stats)
    return {move=m,id=id,total=total,colors=colors,missing=missing,headGems=m.slot==1 and ids or nil}
end
local function apply(c,change)
    local m=change.move;local a=c.actualItems[m.slot]
    if m.kind=="gem" then a.gems[m.index]=change.id else a.item.enchant=change.id end
    c.colors={};c.gemCounts={}
    for _,actual in pairs(c.actualItems) do
        A:GemColors(actual.gems,c.colors)
        for _,id in pairs(actual.gems) do c.gemCounts[id]=(c.gemCounts[id] or 0)+1 end
    end
    A:RefreshAdviceTotals(c)
end
local function scan(c,p,goals,moves,bridges)
    local baseline=objective(c.totals,p,c,goals,nil,missingGems(c))
    local best,bestRank=nil,baseline
    for _,m in ipairs(moves) do
        for _,id in ipairs(m.ids) do
            tick()
            local change=trial(c,p,m,id)
            if change then
                local score=objective(change.total,p,c,goals,change.colors,change.missing,change.headGems)
                if better(score,bestRank) then best,bestRank=change,score end
                if bridges and m.kind=="gem" then
                    local delta={};local useful=false
                    for _,g in ipairs(goals) do
                        delta[g.stat]=(change.total[g.stat] or 0)-(c.totals[g.stat] or 0)
                        if delta[g.stat]>0 and (c.totals[g.stat] or 0)<g.need then useful=true end
                    end
                    -- Keep a bounded set of promising exchange starts per goal.
                    if useful then
                        local key=m.slot..":"..m.index..":"..id
                        if not bridges.seen[key] then
                            bridges.seen[key]=true;change.score=score;bridges[#bridges+1]=change
                        end
                    end
                end
            end
        end
    end
    return best,bestRank,baseline
end
local function exchanges(c,p,goals,moves,bridges,baseline)
    table.sort(bridges,function(a,b) return better(a.score,b.score) end)
    local best,bestRank=nil,baseline
    for n=1,min(12,#bridges) do
        local first=bridges[n];local temp=A:NewAdvicePlan(c)
        temp.capCaps=c.capCaps;apply(temp,first)
        for _,m in ipairs(moves) do if m~=first.move then
            for _,id in ipairs(m.ids) do
                tick()
                local second=trial(temp,p,m,id)
                if second then
                    local score=objective(second.total,p,temp,goals,second.colors,second.missing,second.headGems)
                    if better(score,bestRank) then best={first,second};bestRank=score end
                end
            end
        end end
    end
    return best
end
local function optimize(c,p,goals)
    local moves=mutations(c,p);local rounds=0;local pairRounds=0
    -- Seed in a fixed outfit order. A cold, empty 40-socket outfit should not
    -- require 40 full-outfit rescans just to place its initial legal gems.
    -- Every accepted seed uses the same cap/meta/safety objective; the global
    -- scan and bounded exchanges below still repair and verify the result.
    for _,m in ipairs(moves) do
        local best,bestRank=nil,objective(c.totals,p,c,goals,nil,missingGems(c))
        for _,id in ipairs(m.ids) do
            tick()
            local change=trial(c,p,m,id)
            if change then
                local score=objective(change.total,p,c,goals,change.colors,change.missing,change.headGems)
                if better(score,bestRank) then best,bestRank=change,score end
            end
        end
        if best then apply(c,best) end
    end
    while rounds<96 do
        rounds=rounds+1
        local bridges={seen={}}
        local best,_,baseline=scan(c,p,goals,moves,bridges)
        if best then apply(c,best)
        elseif baseline.gap>0.000001 and pairRounds<3 then
            pairRounds=pairRounds+1
            local pair=exchanges(c,p,goals,moves,bridges,baseline)
            if not pair then break end
            apply(c,pair[1]);apply(c,pair[2])
        else break end
    end
    return objective(c.totals,p,c,goals,nil,missingGems(c)),rounds
end
local function goalsFor(p,c,caps)
    local goals={}
    local function add(stat,need,unit,label,conditional)
        if need>0 then goals[#goals+1]={stat=stat,need=need,unit=unit,label=label or statNames[stat],conditional=conditional} end
    end
    if p.role=="DPS" then
        local hit=caps.melee
        if p.model.hit=="spell" then hit=caps.spell
        elseif p.id=="COMBAT" or p.id=="ASSA" or p.id=="ENH" or p.id=="FDPS" then hit=max(caps.melee,caps.spell) end
        add("hit",hit,20,"Hit rating")
        if expertiseProfiles[p.id] then add("exp",caps.expertise,20) end
    end
    if hasteProfiles[p.id] and A:Settings().advice.hasteTargets~=false then
        add("haste",caps.haste,20,nil,"talent / raid haste")
    end
    return goals,add
end
local function maxArpProc(c)
    local amount=0
    local domains=A:EffectDomains(c)
    for _,domain in ipairs(domains) do
        for _,state in ipairs(domain.states or {}) do amount=max(amount,state.arp or 0) end
    end
    return amount
end
local function arpPossible(c,p,caps)
    local base=c.totals.arp or 0;local sockets=0
    for _,a in pairs(c.actualItems) do
        base=base-(a.s.arp or 0)+(a.item.meta.s.arp or 0)
        for _,color in ipairs(A:SocketColors(a.item,c)) do if color~=1 then sockets=sockets+1 end end
    end
    local best=0
    for _,id in ipairs(A:LegalGemPalette(p,c,4)) do best=max(best,A.gemInfo[id].s.arp or 0) end
    return base+sockets*best>=caps.arp
end

function A:NewCapAdvicePlan(original)
    local input=self:AdviceEquipment(original);local p=self:AdviceProfile(input)
    local plan=self:NewAdvicePlan(input)
    -- Native combat ratings can contain active procs/consumes. Guaranteed
    -- enhancement targets use observed gear facts; no active proc pays a floor.
    if input.liveRatings then
        for _,stat in ipairs(capStats) do if stat~="def" and stat~="res" then plan.outside[stat]=0 end end
    end
    -- Native defense calibration may include a temporary defense aura. Keep
    -- under-trained skill penalties, but do not fund immunity with that aura.
    -- Permanent runeforge/enchant skill remains in each actual gear vector.
    if input.liveDefense then plan.outside.defskill=min(0,plan.outside.defskill or 0) end
    if input.liveRatings or input.liveDefense then
        self:RefreshAdviceTotals(plan)
    end
    plan.glyphs,plan.glyphsKnown=self:AdviceGlyphs(original)
    plan.capCaps=self:AdviceCaps(p,plan)
    return plan
end
function A:BuildCapAdvice(original)
    local plan=self:NewCapAdvicePlan(original);local p=self:AdviceProfile(plan)
    for slot=1,18 do
        local a=plan.actualItems[slot]
        if legalItem(a,p,plan) then
            local ids=self:AdviceEnchantCandidates(a.item,p,plan,slot)
            if #ids==1 and ids[1]~=a.item.enchant then apply(plan,{move={slot=slot,kind="enchant"},id=ids[1]}) end
        end
    end
    local goals=goalsFor(p,plan,plan.capCaps)
    local result,rounds=optimize(plan,p,goals)
    local strategy="primary";local proc=maxArpProc(plan)
    local mode=self:Settings().advice.arpMode or "AUTO"
    if arpProfiles[p.id] and mode~="OFF" then
        local amount=plan.capCaps.arp
        local canTry=mode=="HARD" or arpPossible(plan,p,plan.capCaps)
        local hard
        if canTry then
            local candidate=self:NewAdvicePlan(plan);candidate.capCaps=plan.capCaps
            local targets={};for i,g in ipairs(goals) do targets[i]=g end
            targets[#targets+1]={stat="arp",need=amount,unit=20,label=statNames.arp}
            local state,n=optimize(candidate,p,targets);rounds=rounds+n
            if state.gap<0.000001 and state.crit<=result.crit+0.000001 and state.meta>=result.meta then
                hard={plan=candidate,goals=targets,result=state}
            elseif mode=="HARD" then hard={plan=candidate,goals=targets,result=state} end
        end
        if hard then plan,goals,result=hard.plan,hard.goals,hard.result;strategy="arp-hard"
        elseif proc>0 and mode~="HARD" then
            goals[#goals+1]={stat="arp",need=max(0,amount-proc),unit=20,label=statNames.arp,conditional="ArP proc",proc=proc}
            result=optimize(plan,p,goals);strategy="arp-proc"
        end
    end
    local status={version=self.capAdviceVersion,strategy=strategy,ready=result.crit<0.000001 and result.gap<0.000001 and result.meta>=1,
        goals={},critRisk=result.crit,metaActive=result.meta>=1,rounds=rounds,proc=proc,
        talentsKnown=not original.talentsUnknown,glyphsKnown=plan.glyphsKnown}
    status.profile=p.id;status.arpProfile=arpProfiles[p.id];status.arpMode=mode;status.arpTarget=plan.capCaps.arp
    for _,g in ipairs(goals) do
        local row={};for k,v in pairs(g) do row[k]=v end
        row.value=plan.totals[g.stat] or 0;row.deficit=max(0,g.need-row.value)
        status.goals[#status.goals+1]=row
    end
    status.partial=original.unknownEffects or original.estimatedEffects or original.unknownProfessions or not plan.glyphsKnown and p.class=="PALADIN"
    status.conditional=status.partial or original.level<80 or strategy=="arp-proc" or plan.capCaps.raidSpellHit>0 or
        plan.capCaps.presence>0 or (hasteProfiles[p.id] and self:Settings().advice.hasteTargets~=false)
    status.scenario={targetLevel=plan.capCaps.targetLevel,raidSpellHit=plan.capCaps.raidSpellHit,
        raidHaste=plan.capCaps.raidHaste,presence=plan.capCaps.presence}
    return plan,status
end

local function slotResult(before,after,slot,status)
    local old,new=before.actualItems[slot],after.actualItems[slot]
    if not old or not new then return end
    local p=A:AdviceProfile(before)
    local result={gems={},checkEnchant=new.item.enchant~=0 or old.item.enchant~=0,basis="outfit-cap-first",capStatus=status}
    for i in ipairs(A:SocketColors(new.item,after)) do
        local id=new.gems[i]
        if id and id~=old.gems[i] then result.gems[#result.gems+1]={index=i,id=id,name=A.gemInfo[id].name} end
    end
    if new.item.enchant~=old.item.enchant then
        local _,rule=A:EnchantStats(new.item.enchant,new.item,p,after)
        if rule then result.enchant={id=new.item.enchant,name=rule.name} end
    end
    result.statDelta=copy(new.s);A:AddStats(result.statDelta,old.s,-1)
    result.gain=A:AdviceFillValue(after.totals,p,after,after.capCaps)-A:AdviceFillValue(before.totals,p,after,after.capCaps)
    return result
end
A.CapSlotResult=slotResult
function A:EnsureSlotAdvice(slot,c)
    c=c or self.context
    if not self:AdviceAvailable(c) then return end
    local key=self:CapAdviceKey(c)
    local cache=c==self.context and self.advice or c.advice
    if c.capAdviceKey==key and cache and cache[slot]~=nil then return cache[slot] or nil end
    local plan,status=self:BuildCapAdvice(c)
    local before=self:AdviceEquipment(c);local results={}
    for s=1,18 do results[s]=slotResult(before,plan,s,status) or false end
    -- Publish atomically after the entire plan has been verified. No observed
    -- character record or shared InspectData table is mutated by this search.
    c.capAdviceKey=key;c.capAdviceStatus=status;c.capAdviceFinal=plan;c.adviceNext=19;c.advicePlan=nil
    local published=cache or {}
    for s=1,18 do published[s]=results[s] end
    if c==self.context then self.advice=published else c.advice=published end
    return published[slot] or nil
end
function A:CapAdviceLines(c)
    local status=c and c.capAdviceStatus;local result={}
    if not status then return result end
    result[#result+1]={label=A.L("Teljes terv után"),value=A.L(status.ready and "Célértékek teljesülnek" or "Hiányzó célérték"),status=status.ready and "ok" or "missing"}
    if status.arpProfile then
        local label=status.strategy=="arp-hard" and "ArP hard cap" or status.strategy=="arp-proc" and "ArP proc soft cap" or "Primary stat build"
        result[#result+1]={label=A.L("ArP-stratégia"),value=A.L(label),status="conditional"}
        if status.strategy=="primary" and status.arpMode=="AUTO" then
            result[#result+1]={label=A.L("Armor Penetration"),value=A.L("A hard capet ez a terv nem éri el; AUTO primary fillert választ."),status="conditional"}
        end
    end
    for _,g in ipairs(status.goals) do
        local label=g.label..(g.conditional and " ("..A.L(g.conditional)..")" or "")
        result[#result+1]={label=label,value=string.format("%.0f / %d%s",g.value,g.need,g.deficit>.000001 and (" · "..A.L("Hiány:").." "..ceil(g.deficit)) or ""),status=g.deficit>.000001 and "missing" or "ok"}
    end
    if status.critRisk>.000001 then result[#result+1]={label=A.L("Bosskrit-kockázat"),value=string.format("%.2f%%",status.critRisk),status="missing"} end
    if status.partial then result[#result+1]={label=A.L("Feltételek"),value=A.L("Részleges effekt-, glyph- vagy szakmaadat; ellenőrizd a feltételeket."),status="conditional"} end
    if status.scenario then
        local s=status.scenario
        result[#result+1]={label=A.L("Raidfeltételek"),value=string.format("Lv %d; spell hit +%d%%; haste x%.4f; hit aura +%d%%",s.targetLevel,s.raidSpellHit,s.raidHaste,s.presence),status="conditional"}
    end
    if c.level<80 then result[#result+1]={label=A.L("Feltételek"),value=A.L("Maximális fegyver- és defense skillt feltételez; fejlődés közben ellenőrizd."),status="conditional"} end
    if status.conditional then result[#result+1]={label=A.L("Feltételek"),value=A.L("A kiválasztott raidbuffokkal és rotációval számolva."),status="conditional"} end
    if not status.ready then result[#result+1]={label=A.L("Célértékek"),value=A.L("A teljes javaslattal sem teljesül minden cél."),status="missing"} end
    return result
end
local rows=A.AdviceRows
function A:AdviceRows(item,c,slot,r)
    local result=rows(self,item,c,slot,r)
    if r and r.capStatus and r.capStatus.arpProfile and r.capStatus.strategy=="primary" and r.capStatus.arpMode=="AUTO" then
        local text=A.L("AUTO: primary filler; a hard ArP-cél itt nem teljesül.")
        result[#result+1]={left="|cffffcf60"..text.."|r",label=A.L("ArP-stratégia"),value=text,status="conditional"}
    end
    if r and r.capStatus and not r.capStatus.ready then
        local missing={}
        for _,line in ipairs(self:CapAdviceLines(c)) do if line.status=="missing" and line.label~=A.L("Célértékek") and line.label~=A.L("Teljes terv után") then missing[#missing+1]=line.label.." "..line.value end end
        local text=#missing>0 and table.concat(missing,"; ") or A.L("A teljes javaslattal sem teljesül minden cél.")
        result[#result+1]={left="|cffffcf60"..A.L("Célértékek")..": "..text.."|r",label=A.L("Célértékek"),value=text,status="cap"}
    end
    return result
end
