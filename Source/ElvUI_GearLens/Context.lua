local _, A = ...
local E=ElvUI and ElvUI[1]
local tabs={WARRIOR={"ARMS","FURY","PROTWAR"},PALADIN={"HOLYPAL","PROTPAL","RET"},
 HUNTER={"BM","MM","SV"},ROGUE={"ASSA","COMBAT","SUB"},PRIEST={"DISC","HOLYPR","SHADOW"},
 DEATHKNIGHT={"BTANK","FDPS","UH"},SHAMAN={"ELE","ENH","RESTOSH"},MAGE={"ARCANE","FIRE","FROSTM"},
 WARLOCK={"AFF","DEMO","DESTRO"},DRUID={"BALANCE","CAT","RESTODR"}}
function A:ReadTalentRanks(c,inspect,group)
    c.talents={}
    group=group or (GetActiveTalentGroup and GetActiveTalentGroup(inspect)) or 1
    if group~=1 and group~=2 then group=1 end
    if GetNumTalents and GetTalentInfo then
        for field,loc in pairs(self.talentLocations[c.class] or {}) do
            for i=1,(GetNumTalents(loc[1],inspect==true,false) or 0) do
                local _,_,row,col,rank=GetTalentInfo(loc[1],i,inspect==true,false,group)
                if row==loc[2] and col==loc[3] then c.talents[field]=rank or 0;break end
            end
        end
    end
    return group
end
function A:DeathKnightProfile(index,c,role)
    local t=c.talents or {}
    if index==1 then
        if (t.vampiricBlood or 0)>0 or (t.willOfTheNecropolis or 0)>0 then return "BTANK" end
        if (t.dancingRuneWeapon or 0)>0 then return "BDPS" end
        if role then return role=="TANK" and "BTANK" or "BDPS" end
        return (c.totals and (c.totals.def or 0)>=400) and "BTANK" or "BDPS"
    elseif index==2 then
        return ((t.frigidDreadplate or 0)>0 or role=="TANK" or (not role and c.totals and (c.totals.def or 0)>=400)) and "FTANK" or "FDPS"
    end
    return "UH"
end
function A:ActiveProfile(c)
    local selected=self:Settings().advice.profile
    if selected~="AUTO" and self.byID[selected] and self.byID[selected].class==c.class then return selected end
    local index=1
    if E and E.GetTalentSpecInfo then index=E:GetTalentSpecInfo() or 1
    elseif GetTalentTabInfo then
        local most=-1
        for i=1,3 do local _,_,points=GetTalentTabInfo(i);if (points or 0)>most then most=points or 0;index=i end end
    end
    local role=E and E.GetPlayerRole and E:GetPlayerRole() or nil
    local id=(tabs[c.class] or {})[index] or (self.byClass[c.class] or {})[1].id
    if c.class=="DEATHKNIGHT" then
        id=self:DeathKnightProfile(index,c,role)
    elseif c.class=="DRUID" and index==2 and (role=="TANK" or c.bearForm) then id="BEAR" end
    return id
end
function A:CompleteContext(c)
    c.modelEnabled=c.level==80
    self.contextRevision=(self.contextRevision or 0)+1;c.revision=self.contextRevision
    self:ReadTalentRanks(c,false)
    local kings,raidHP,frostPresence=false,0,false
    if UnitBuff then
        for i=1,40 do
            local name,_,_,_,_,_,_,_,_,_,spell=UnitBuff("player",i)
            if not name then break end
            if spell==20217 or spell==25898 or spell==20911 or spell==25899 then kings=true end
            if spell==48263 then frostPresence=true end
            if spell==5487 or spell==9634 then c.bearForm=true end
            raidHP=math.max(raidHP,self.raidHealthBuffs[spell] or 0)
        end
    end
    if UnitRace then local _,race=UnitRace("player");c.race=race end
    c.activeProfile=self:ActiveProfile(c)
    local settings=self:Settings().model
    c.raidSpellHit=settings.raidSpellHit and 3 or 0
    c.raidHaste=settings.raidHaste and 1.05*1.03 or 1
    self:ReadGearContext(c)
    local levelRatings=c.level==80 and self.rating or self:AdviceRatings(c.level)
    if UnitDefense then
        local base,bonus=UnitDefense("player")
        if base and base>0 then
            c.liveDefense=base+(bonus or 0)
            c.totals.defskill=(c.totals.defskill or 0)+c.liveDefense-(c.level*5+math.floor((c.totals.def or 0)/levelRatings.def+0.00001)+(c.totals.defskill or 0))
        end
    end
    if GetExpertise and GetCombatRating then
        local main=GetExpertise();local rating=GetCombatRating(24)
        if main and rating then
            c.expertisePassive=math.max(0,main-math.floor(rating/levelRatings.exp+0.00001)-
                self:RacialExpertise(c,(c.actualItems[16] or {}).item))
        end
    end
    local p=self.byID[c.activeProfile]
    if p and c.modelEnabled and GetCombatRating then
        local hit=(p.model.hit=="spell" or p.role=="HEAL") and 8 or p.class=="HUNTER" and 7 or 6
        for key,index in pairs({hit=hit,exp=24,arp=25,haste=(p.weights.sp and not p.weights.dps) and 20 or 18}) do
            local value=GetCombatRating(index)
            if value then c.totals[key]=value;c.liveRatings=true end
        end
    end
    if p and p.role=="TANK" then
        if UnitHealthMax then c.liveHealth=UnitHealthMax("player") end
        if UnitArmor then local _,effective=UnitArmor("player");c.liveArmor=effective end
        local t=c.talents
        local sta=1
        if c.class=="DEATHKNIGHT" then sta=(1+0.02*(t.veteranOfTheThirdWar or 0))*(frostPresence and 1.08 or 1)
        elseif c.class=="PALADIN" then sta=(1+0.04*(t.sacredDuty or 0))*(1+0.02*(t.combatExpertise or 0))
        elseif c.class=="WARRIOR" then sta=1+0.02*(t.vitality or 0)
        elseif c.class=="DRUID" then sta=1.25*(1+0.02*(t.heartOfTheWild or 0))*(1+0.02*(t.survivalOfTheFittest or 0)) end
        c.staminaMultiplier=sta*(kings and 1.1 or 1)*(1+raidHP)
        c.healthMultiplier=1+raidHP
        c.armorMultiplier=(1+0.02*(t.toughness or 0))*(frostPresence and 1.6 or 1)
        if c.class=="DRUID" then c.armorMultiplier=4.7*(1+({[0]=0,[1]=0.04,[2]=0.07,[3]=0.1})[t.thickHide or 0])*(1+0.11*(t.survivalOfTheFittest or 0)) end
        c.strengthMultiplier=(kings and 1.1 or 1)*(c.class=="DEATHKNIGHT" and (1+0.02*(t.veteranOfTheThirdWar or 0)) or 1)
        c.agilityMultiplier=(kings and 1.1 or 1)*(c.class=="DRUID" and (1+0.02*(t.survivalOfTheFittest or 0)) or 1)
        if UnitStat then
            local _,str=UnitStat("player",1);local _,agi=UnitStat("player",2);local _,stamina=UnitStat("player",3)
            if str then c.strengthOffset=str-(c.totals.str or 0)*c.strengthMultiplier end
            if agi then c.agilityOffset=agi-(c.totals.agi or 0)*c.agilityMultiplier end
            if stamina then c.staminaOffset=stamina/(sta*(kings and 1.1 or 1)*(1+(c.totals.stamPct or 0)))-(c.totals.sta or 0) end
        end
        local metric=self:TankMetrics(c.totals,p,c)
        if GetDodgeChance then c.dodgeOffset=GetDodgeChance()-metric.dodge end
        if GetParryChance then c.parryOffset=GetParryChance()-metric.parry end
    end
    if not c.inspected and UnitAttackSpeed then c.weaponAttackSpeed=UnitAttackSpeed("player") end
    c.arpProc=0 -- No item-ID soft cap: Effects evaluates active/inactive states.
    self.planCache={};self.planQueue={};self.planNext=1
end

-- The shared InspectData service owns all foreign-character requests and data.
local professionIDs={[1]=171,[2]=164,[3]=333,[4]=202,[5]=182,[6]=773,[7]=755,[8]=165,[9]=186,[10]=393,[11]=197}
function A:ReadProfessionReport(c)
    c.skills={}
    local skills=self.inspect and self.inspect:GetProfessions(c.guid)
    c.professionsReported=skills~=nil
    for id,native in pairs(professionIDs) do if skills and skills[native] then c.skills[id]=skills[native] end end
    c.professionRevision=self.inspect and self.inspect.professionRevision or 0
end
-- Read-only role projection. Never resolves items, gems, enchants or effects.
function A:ObservedProfile(r)
    if not r or not r.class or not r.specIndex or r.specIndex<1 or r.specIndex>3
        or r.talentsComplete==false then return end
    local cached=self.observedProfiles and self.observedProfiles[r]
    if cached then return cached end
    if self.inspect and self.inspect.ReadMetric then
        local metric=self.inspect:ReadMetric(r,r.state,"GearLensScore")
        local p=metric and self.byID[metric.profile]
        if p and p.class==r.class then return p.id end
    end
    local function rank(field)
        local loc=(self.talentLocations[r.class] or {})[field]
        return loc and self.inspect and self.inspect:TalentRank(r,loc[1],loc[2],loc[3]) or 0
    end
    if r.class=="DEATHKNIGHT" then
        if r.specIndex==3 then return "UH" end
        if r.specIndex==1 then
            if rank("vampiricBlood")>0 or rank("willOfTheNecropolis")>0 then return "BTANK" end
            if rank("dancingRuneWeapon")>0 then return "BDPS" end
        elseif rank("frigidDreadplate")>0 then return "FTANK" end
        -- Defense-dependent hybrids need a previously evaluated snapshot.
        return
    end
    if r.class=="DRUID" and r.specIndex==2 and rank("naturalReaction")>0 then return "BEAR" end
    return (tabs[r.class] or {})[r.specIndex]
end
function A:ContextFromRecord(r)
    if not r then return end
    self.contextRevision=(self.contextRevision or 0)+1
    local c={own=true,inspected=true,guid=r.guid,name=r.name,class=r.class,level=r.level,race=r.race,
        faction=r.faction=="Horde" and 1 or r.faction=="Alliance" and 2 or 0,
        equipped=r.equipment,modelEnabled=r.level==80,revision=self.contextRevision,talents={},
        raidSpellHit=0,raidHaste=1,arpProc=0,talentPoints=r.pointsText,sourceRecord=r,fromGuildCache=r.state=="C"}
    for field,loc in pairs(self.talentLocations[c.class] or {}) do c.talents[field]=self.inspect:TalentRank(r,loc[1],loc[2],loc[3]) end
    c.snapshotGems={}
    for slot,ids in pairs(r.gems) do c.snapshotGems[r.equipment[slot]]=ids end
    self:ReadProfessionReport(c)
    self:ReadGearContext(c);c.snapshotGems=nil
    c.activeProfile=(tabs[c.class] or {})[r.specIndex]
    if c.class=="DEATHKNIGHT" then
        if r.specIndex and r.specIndex>0 then c.activeProfile=self:DeathKnightProfile(r.specIndex,c) end
    elseif c.class=="DRUID" and r.specIndex==2 and (c.talents.naturalReaction or 0)>0 then c.activeProfile="BEAR" end
    self.observedProfiles=self.observedProfiles or setmetatable({},{__mode="k"})
    self.observedProfiles[r]=c.activeProfile
    c.talentsUnknown=not c.activeProfile
    c.titansGrip=(c.talents.titansGrip or 0)>0
    c.arpProc=0 -- No item-ID soft cap: Effects evaluates active/inactive states.
    return c
end
function A:PendingInspectContext(unit,id)
    local _,class=UnitClass(unit);if not self.byClass[class] then return end
    local equipped,signature={},{}
    for slot=1,18 do if slot~=4 then
        local link=GetInventoryItemLink(unit,slot)
        if link then equipped[slot]=link;signature[#signature+1]=slot..":"..link end
    end end
    local key=table.concat(signature,";")
    local cached=self.inspectCache
    if cached and cached.guid==id and cached.pendingGear==key and cached.professionRevision==(self.inspect.professionRevision or 0) then
        cached.unit=unit;return cached
    end
    self.contextRevision=(self.contextRevision or 0)+1
    local faction=UnitFactionGroup(unit);local level=UnitLevel(unit)
    local c={own=level>0,inspected=true,guid=id,unit=unit,class=class,name=UnitName and UnitName(unit) or unit,
        level=level,modelEnabled=level==80,revision=self.contextRevision,equipped=equipped,talents={},talentsUnknown=true,
        faction=faction=="Horde" and 1 or faction=="Alliance" and 2 or 0,raidSpellHit=0,raidHaste=1,
        pendingGear=key,arpProc=0}
    if UnitRace then local _,race=UnitRace(unit);c.race=race end
    self:ReadProfessionReport(c);self:ReadGearContext(c)
    self.inspectCache=c
    if self.ScheduleRawAdviceRead then self:ScheduleRawAdviceRead(c) end
    return c
end
function A:RecordSpec(r)
    if not r then return "Talentadat betöltése..." end
    if r.class=="DEATHKNIGHT" then return ({"Blood","Frost","Unholy"})[r.specIndex] or "Talent nélkül" end
    if r.class=="DRUID" and r.specIndex==2 then return "Feral" end
    local p=self.byID[(tabs[r.class] or {})[r.specIndex]]
    return p and p.short or "Talent nélkül"
end
function A:SameInspectInputs(a,b)
    return a==b or (a and b and a.guid==b.guid and a.gear==b.gear and a.ranks==b.ranks and
        a.activeGroup==b.activeGroup and a.specIndex==b.specIndex and a.level==b.level and
        a.class==b.class and a.faction==b.faction and a.race==b.race and a.pointsText==b.pointsText)
end
function A:InspectContext(unit)
    local I=self.inspect;if not I then return end
    local id=UnitGUID and UnitGUID(unit);if not id then return end
    local r,state=I:GetCharacter(unit)
    if state~="U" then I:Request(unit,true) end
    if not r then return self:PendingInspectContext(unit,id) end
    local cached=self.inspectCache
    local panel=self.panelDetails and self.panelDetails.context
    if panel and panel.inspected and panel.sourceRecord==r then cached=panel end
    if cached and cached.sourceRecord and cached.guid==id and cached.sourceRecord.stamp==r.stamp and
        self:SameInspectInputs(cached.sourceRecord,r) and cached.fromGuildCache==(state=="C") and
        not cached.unknownEnhancements then
        if cached.professionRevision==(I.professionRevision or 0) then cached.unit=unit;self.inspectCache=cached;return cached end
    end
    local c=self:ContextFromRecord(r);c.unit=unit;self.inspectCache=c
    if self.ScheduleRawAdviceRead then self:ScheduleRawAdviceRead(c) end
    return c
end
function A:TooltipUnit(t)
    local unit=t.gearLensUnit
    if not unit then
        local owner=t:GetOwner()
        local slot=owner and owner.GetID and owner:GetID()
        for i=1,5 do
            if not owner then break end
            if owner==InspectFrame and InspectFrame:IsShown() then unit=InspectFrame.unit;break end
            if owner==CharacterFrame then unit="player";break end
            local candidate=owner.unit or owner.unitID
            if type(candidate)=="string" and slot and slot>=1 and slot<=18 and UnitGUID and UnitGUID(candidate) then
                local worn=GetInventoryItemLink(candidate,slot);local _,hovered=t:GetItem()
                if worn and hovered and worn:match("item:([^|]+)")==hovered:match("item:([^|]+)") then unit=candidate;break end
            end
            owner=owner.GetParent and owner:GetParent()
        end
        if unit and slot and slot>=1 and slot<=18 then t.gearLensWornSlot=slot end
    end
    return unit
end
function A:TooltipContext(t)
    local unit=self:TooltipUnit(t)
    if not unit or unit=="player" or (UnitIsUnit and UnitIsUnit(unit,"player")) then return self.context end
    return self:InspectContext(unit)
end
function A:HookInspectFrame()
    if E.InspectData then E.InspectData:HookInspectFrame() end
end
