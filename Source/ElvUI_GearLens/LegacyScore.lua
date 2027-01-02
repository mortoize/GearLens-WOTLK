local _, A = ...
-- Original GearScoreLite 3x04 formula by Mirrikat45. Adapted to immutable
-- InspectData snapshots without its scanner, globals or character database.
local weights = {INVTYPE_HEAD=1,INVTYPE_NECK=.5625,INVTYPE_SHOULDER=.75,INVTYPE_CHEST=1,INVTYPE_ROBE=1,
    INVTYPE_WAIST=.75,INVTYPE_LEGS=1,INVTYPE_FEET=.75,INVTYPE_WRIST=.5625,INVTYPE_HAND=.75,
    INVTYPE_FINGER=.5625,INVTYPE_TRINKET=.5625,INVTYPE_CLOAK=.5625,INVTYPE_2HWEAPON=2,
    INVTYPE_WEAPON=1,INVTYPE_WEAPONMAINHAND=1,INVTYPE_WEAPONOFFHAND=1,INVTYPE_SHIELD=1,
    INVTYPE_HOLDABLE=1,INVTYPE_RANGED=.3164,INVTYPE_RANGEDRIGHT=.3164,INVTYPE_THROWN=.3164,
    INVTYPE_RELIC=.3164,INVTYPE_BODY=0}
local high = {[2]={73,1},[3]={81.375,.8125},[4]={91.45,.65}}
local low = {[2]={8,2},[3]={.75,1.8},[4]={26,1.2}}
local colors = {
    {.55,.00045,.55,.00045,.55,.00045,"Trash"},
    {1,-.00088,1,-.001,1,0,"Common"},
    {.12,-.00012,0,.001,1,-.0005,"Uncommon"},
    {0,.00069,1,-.00003,.5,-.00022,"Superior"},
    {.69,.00025,.97,-.00096,.28,.00019,"Epic"},
    {.94,.00006,0,0,.47,-.00047,"Legendary"},
}
function A:LegacyQuality(value)
    value=math.min(5999,tonumber(value) or 0)
    if value<=0 then return .1,.1,.1,"Trash" end
    local index=math.ceil(value/1000)
    local row=colors[index];local offset=value-(index-1)*1000
    return row[1]+offset*row[2],row[3]+offset*row[4],row[5]+offset*row[6],row[7]
end

function A:LegacyItemScore(link)
    local name, _, quality, level, _, _, _, _, location = GetItemInfo(link or "")
    if not name or not quality or not level or not location then return end
    local weight=weights[location]
    if not weight then return 0,level,location end
    local scale=1
    if quality==5 then quality=4;scale=1.3
    elseif quality==0 or quality==1 then quality=2;scale=.005
    elseif quality==7 then quality=3;level=187.05 end
    local coefficients=(level>120 and high or low)[quality]
    if not coefficients then return 0,level,location end
    local score=math.max(0,math.floor((level-coefficients[1])/coefficients[2]*weight*1.8618*scale))
    return score,level==187.05 and 0 or level,location,
        math.floor((level-coefficients[1])/coefficients[2]*1.8618)*11.25
end

function A:LegacyOutfitScore(record)
    if not record then return end
    local main,off=record.equipment[16],record.equipment[17]
    local mainScore,mainLevel,mainType
    local offScore,offLevel,offType
    if main then mainScore,mainLevel,mainType=self:LegacyItemScore(main) end
    if off then offScore,offLevel,offType=self:LegacyItemScore(off) end
    local incomplete=false
    local weaponScale=(off and mainType=="INVTYPE_2HWEAPON" or offType=="INVTYPE_2HWEAPON") and .5 or 1
    local total,levels,count=0,0,0
    for slot,link in pairs(record.equipment) do if slot~=4 and slot~=19 then
        local score,level
        if slot==16 then score,level=mainScore,mainLevel
        elseif slot==17 then score,level=offScore,offLevel
        else score,level=self:LegacyItemScore(link) end
        -- A cold item must not serialize all subsequent item-cache misses.
        if not score then incomplete=true
        else
        if record.class=="HUNTER" then
            if slot==16 or slot==17 then score=score*.3164
            elseif slot==18 then score=score*5.3224 end
        end
        total=total+score*((slot==16 or slot==17) and weaponScale or 1)
        levels=levels+level;count=count+1
    end end end
    if incomplete then return nil,nil,true end
    return math.floor(total),count>0 and math.floor(levels/count) or 0
end

function A:LegacyCharacterScore(key)
    local I=self.inspect
    if not I then return end
    local record=I:GetCharacter(key)
    if not record then return end
    if record.captureVerified==false or (I.captureEvidenceVersion==1 and (type(I.IsCaptureVerified)~="function" or not I:IsCaptureVerified(record))) then return end
    local previous=I:GetMetric(key,"GearScore")
    if previous and previous.version==1 and previous.signature=="GearScoreLite-3x04" then return previous.value end
    local value,_,pending=self:LegacyOutfitScore(record)
    if value then I:SetMetric(key,"GearScore",{value=value,profile=record.class,version=1,
        snapshot=I:Fingerprint(record),signature="GearScoreLite-3x04"}) end
    return value,pending
end
