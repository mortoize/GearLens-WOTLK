local _, A = ...
A.version = "0.18.4-RC4"
A.displayName = "Mortoize's |cffd7b56dGear|r|cff76b8e7Lens|r"
A.profiles, A.byClass, A.byID = {}, {}, {}

-- Keep rendering usable if an older manifest omitted the localization file.
function A.L(text) return text end

-- Initial, fixed stat-priority references. These are not simulated DPS weights.
local function profile(id, class, short, role, source, weights, weaponRule)
    local p = {id=id, class=class, short=short, role=role, source=source,
        weights=weights, weaponRule=weaponRule}
    weights.sta = weights.sta or 0.05
    A.profiles[#A.profiles+1] = p
    A.byID[id] = p
    A.byClass[class] = A.byClass[class] or {}
    A.byClass[class][#A.byClass[class]+1] = p
end

profile("ARMS","WARRIOR","Arms","DPS","WARRIOR_1",{str=2,agi=1.1,ap=1,hit=1.7,exp=1.5,crit=1.5,haste=0.8,arp=1.8,dps=7},"twohand")
profile("FURY","WARRIOR","Fury","DPS","WARRIOR_2",{str=2,agi=1.1,ap=1,hit=1.4,exp=1.6,crit=1.4,haste=1.1,arp=1.8,dps=6},"melee")
profile("PROTWAR","WARRIOR","Prot","TANK","WARRIOR_3",{sta=1.5,armor=0.015,bonusarmor=0.08,def=1,dodge=0.9,parry=0.8,block=0.7,bv=0.3,str=0.3,hit=0.3,exp=0.3},"shield")
profile("HOLYPAL","PALADIN","Holy","HEAL","PALADIN_1",{int=1.5,sp=0.7,haste=1,crit=0.7,mp5=1})
profile("PROTPAL","PALADIN","Prot","TANK","PALADIN_2",{sta=1.5,armor=0.015,bonusarmor=0.08,def=1,dodge=0.85,parry=0.8,block=0.8,bv=0.4,str=0.3,hit=0.4,exp=0.3},"shield")
profile("RET","PALADIN","Ret","DPS","PALADIN_3",{str=2,agi=1.1,ap=0.85,hit=1.7,exp=1.5,crit=1.2,haste=1,arp=0.6,dps=6},"twohand")
profile("BM","HUNTER","BM","DPS","HUNTER_1",{agi=1.5,ap=1,hit=1.7,crit=0.9,haste=0.4,arp=0.7,rdps=5})
profile("MM","HUNTER","MM","DPS","HUNTER_2",{agi=1.7,ap=0.9,hit=1.8,crit=1.2,haste=0.6,arp=1.5,rdps=6})
profile("SV","HUNTER","Surv","DPS","HUNTER_3",{agi=2,ap=0.8,hit=1.7,crit=1.2,haste=0.6,arp=0.6,rdps=4})
profile("ASSA","ROGUE","Assa","DPS","ROGUE_1",{str=1,agi=1.4,ap=1,hit=1.6,exp=1.4,crit=1,haste=1.4,arp=0.6,dps=5},"daggers")
profile("COMBAT","ROGUE","Combat","DPS","ROGUE_2",{str=1,agi=1.6,ap=1,hit=1.5,exp=1.5,crit=1.1,haste=1.2,arp=1.7,dps=6},"melee")
profile("SUB","ROGUE","Sub","DPS","ROGUE_3",{str=1,agi=1.7,ap=1,hit=1.4,exp=1.2,crit=1.6,haste=0.8,arp=1.3,dps=5},"melee")
profile("DISC","PRIEST","Disc","HEAL","PRIEST_1",{int=0.9,spi=0.45,sp=1.3,haste=0.7,crit=0.7,mp5=1})
profile("HOLYPR","PRIEST","Holy","HEAL","PRIEST_2",{int=0.8,spi=1,sp=1.1,haste=0.8,crit=0.5,mp5=1})
profile("SHADOW","PRIEST","Shadow","DPS","PRIEST_3",{int=0.25,spi=0.4,sp=1,hit=1.5,haste=1,crit=0.7})
profile("BDPS","DEATHKNIGHT","Blood","DPS",nil,{str=2,agi=0.8,ap=1,hit=1.7,exp=1.5,crit=1.2,haste=0.6,arp=1.7,dps=6},"twohand")
profile("BTANK","DEATHKNIGHT","B Tank","TANK",nil,{sta=1.6,armor=0.02,bonusarmor=0.09,def=1,dodge=0.85,parry=0.8,str=0.35,hit=0.4,exp=0.3},"melee")
profile("FDPS","DEATHKNIGHT","Frost","DPS","DEATHKNIGHT_2",{str=2,agi=0.8,ap=1,hit=1.7,exp=1.5,crit=1.1,haste=1,arp=1.1,dps=6},"melee")
profile("FTANK","DEATHKNIGHT","F Tank","TANK",nil,{sta=1.5,armor=0.02,bonusarmor=0.09,def=1,dodge=0.9,parry=0.85,str=0.35,hit=0.4,exp=0.4},"melee")
profile("UH","DEATHKNIGHT","Unholy","DPS","DEATHKNIGHT_3",{str=2,agi=0.7,ap=1,hit=1.7,exp=1.2,crit=0.9,haste=1.1,arp=0.7,dps=5},"melee")
profile("ELE","SHAMAN","Ele","DPS","SHAMAN_1",{int=0.3,sp=1,hit=1.5,haste=1,crit=0.7})
profile("ENH","SHAMAN","Enh","DPS","SHAMAN_2",{str=0.9,agi=1.5,int=0.6,ap=1,sp=0.75,hit=1.7,exp=1.5,crit=1,haste=1.3,arp=0.4,dps=5},"melee")
profile("RESTOSH","SHAMAN","Resto","HEAL","SHAMAN_3",{int=0.8,sp=1,haste=1.1,crit=0.6,mp5=1.2})
profile("ARCANE","MAGE","Arcane","DPS","MAGE_1",{int=0.6,spi=0.2,sp=1,hit=1.5,haste=1.1,crit=0.6})
profile("FIRE","MAGE","Fire","DPS","MAGE_2",{int=0.3,spi=0.4,sp=1,hit=1.5,haste=0.9,crit=0.9})
profile("FROSTM","MAGE","Frost","DPS",nil,{int=0.3,spi=0.2,sp=1,hit=1.5,haste=0.9,crit=0.65})
profile("AFF","WARLOCK","Affli","DPS","WARLOCK_1",{int=0.25,spi=0.5,sp=1,hit=1.5,haste=1,crit=0.6})
profile("DEMO","WARLOCK","Demo","DPS","WARLOCK_2",{int=0.25,spi=0.7,sp=1.2,hit=1.5,haste=0.9,crit=0.7})
profile("DESTRO","WARLOCK","Destro","DPS","WARLOCK_3",{int=0.3,spi=0.4,sp=1,hit=1.5,haste=0.9,crit=0.8})
profile("BALANCE","DRUID","Balance","DPS","DRUID_1",{int=0.3,spi=0.2,sp=1,hit=1.5,haste=0.9,crit=0.85})
profile("CAT","DRUID","Cat","DPS","DRUID_2_CAT",{str=1.1,agi=1.8,ap=1,hit=1.3,exp=1.3,crit=1.1,haste=0.9,arp=1.7,dps=14},"feral")
profile("BEAR","DRUID","Bear","TANK","DRUID_2_BEAR",{sta=1.7,agi=1.2,armor=0.02,bonusarmor=0.09,dodge=0.8,def=0.5,str=0.4,ap=0.2,hit=0.3,exp=0.4},"feral")
profile("RESTODR","DRUID","Resto","HEAL","DRUID_3",{int=0.6,spi=0.9,sp=1.1,haste=1,crit=0.3,mp5=1})

-- Use the Wrath talent-tree names in every player-facing label.
local specNames={ARMS="Arms",FURY="Fury",PROTWAR="Protection",
 HOLYPAL="Holy",PROTPAL="Protection",RET="Retribution",
 BM="Beast Mastery",MM="Marksmanship",SV="Survival",
 ASSA="Assassination",COMBAT="Combat",SUB="Subtlety",
 DISC="Discipline",HOLYPR="Holy",SHADOW="Shadow",
 BDPS="Blood (DPS)",BTANK="Blood (Tank)",FDPS="Frost (DPS)",FTANK="Frost (Tank)",UH="Unholy",
 ELE="Elemental",ENH="Enhancement",RESTOSH="Restoration",
 ARCANE="Arcane",FIRE="Fire",FROSTM="Frost",AFF="Affliction",DEMO="Demonology",DESTRO="Destruction",
 BALANCE="Balance",CAT="Feral Combat (Cat)",BEAR="Feral Combat (Bear)",RESTODR="Restoration"}
for _,p in ipairs(A.profiles) do p.short=specNames[p.id] end
local classNames={WARRIOR="Warrior",PALADIN="Paladin",HUNTER="Hunter",ROGUE="Rogue",PRIEST="Priest",
 DEATHKNIGHT="Death Knight",SHAMAN="Shaman",MAGE="Mage",WARLOCK="Warlock",DRUID="Druid"}
function A:ClassName(class)
    return self.DocumentationLocale and self.DocumentationLocale:ClassName(class)or(LOCALIZED_CLASS_NAMES_MALE or {})[class]or classNames[class]or class
end

A.classBits = {WARRIOR=1,PALADIN=2,HUNTER=4,ROGUE=8,PRIEST=16,DEATHKNIGHT=32,
    SHAMAN=64,MAGE=128,WARLOCK=256,DRUID=1024}
A.armorMax = {WARRIOR=4,PALADIN=4,DEATHKNIGHT=4,HUNTER=3,SHAMAN=3,ROGUE=2,DRUID=2,PRIEST=1,MAGE=1,WARLOCK=1}
A.weapons = {
 WARRIOR={0,1,2,3,4,5,6,7,8,10,13,15,16,18},PALADIN={0,1,4,5,6,7,8},
 DEATHKNIGHT={0,1,4,5,6,7,8},HUNTER={0,1,2,3,6,7,8,10,13,15,16,18},
 ROGUE={0,2,3,4,7,13,15,16,18},PRIEST={4,10,15,19},MAGE={7,10,15,19},
 WARLOCK={7,10,15,19},SHAMAN={0,1,4,5,10,13,15},DRUID={4,5,6,10,13,15},
}
for class, list in pairs(A.weapons) do
    local set = {}; for _, id in ipairs(list) do set[id] = true end
    A.weapons[class] = set
end
A.slotIDs = {INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_CLOAK={15},
 INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_WAIST={6},
 INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},
 INVTYPE_WEAPON={16,17},INVTYPE_WEAPONMAINHAND={16},INVTYPE_WEAPONOFFHAND={17},
 INVTYPE_2HWEAPON={16},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},
 INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18}}
A.invLocations = {[1]="INVTYPE_HEAD",[2]="INVTYPE_NECK",[3]="INVTYPE_SHOULDER",[5]="INVTYPE_CHEST",
 [6]="INVTYPE_WAIST",[7]="INVTYPE_LEGS",[8]="INVTYPE_FEET",[9]="INVTYPE_WRIST",[10]="INVTYPE_HAND",
 [11]="INVTYPE_FINGER",[12]="INVTYPE_TRINKET",[13]="INVTYPE_WEAPON",[14]="INVTYPE_SHIELD",
 [15]="INVTYPE_RANGED",[16]="INVTYPE_CLOAK",[17]="INVTYPE_2HWEAPON",[20]="INVTYPE_ROBE",
 [21]="INVTYPE_WEAPONMAINHAND",[22]="INVTYPE_WEAPONOFFHAND",[23]="INVTYPE_HOLDABLE",
 [25]="INVTYPE_THROWN",[26]="INVTYPE_RANGEDRIGHT",[28]="INVTYPE_RELIC"}
