local _,A=...
local E=ElvUI and ElvUI[1]
-- Preserve the public GearScore Lite tuple contracts and original GS values.
-- No dependency on its data tables, scanner, SavedVariables or UI.
local slots={[1]=1,[2]=2,[3]=3,[5]=5,[6]=6,[7]=7,[8]=8,[9]=9,[10]=10,[11]=31,[12]=33,
 [13]=36,[14]=17,[15]=18,[16]=15,[17]=16,[20]=5,[21]=16,[22]=17,[23]=17,[25]=18,[26]=18,[28]=18}
local locationSlots={}
for index,location in pairs(A.invLocations) do locationSlots[location]=slots[index] end
local function quality(value) return A:LegacyQuality(value) end
local function enchant() return 1 end -- GearScoreLite 3x04 does not penalize missing enchants.
local function getScore(name,unit)
    local I=A.inspect or (E and E.InspectData)
    if not I or not A.context then return 0,0 end
    local key=unit or name or "player"
    if key==UnitName("player") then key="player" end
    local r,state=I:GetCharacter(key)
    local retained=r and I.recentForeignVersion==1 and type(I.RecentRecord)=="function" and
        I:RecentRecord(r.guid)==r and type(I.IsCaptureVerified)=="function" and I:IsCaptureVerified(r)
    if state~="U" and not retained and UnitGUID and UnitGUID(key) and key~="player" then I:Request(key,true) end
    if not r then return 0,0 end
    if r.captureVerified==false or (I.captureEvidenceVersion==1 and (type(I.IsCaptureVerified)~="function" or not I:IsCaptureVerified(r))) then return 0,0 end
    local value,level=A:LegacyOutfitScore(r)
    return value or 0,level or 0
end
local function getItem(link)
    local _,_,_,level,_,_,_,_,location=GetItemInfo(link or "")
    local value,nativeLevel,_,colorScore=A:LegacyItemScore(link)
    value=value or 0;level=nativeLevel or level
    local r,g,b=quality(colorScore or value*11.25)
    return value,tonumber(level) or 0,locationSlots[location] or 50,r,g,b,0,location,enchant(link,location)
end
A.gsBridge={GearScore_GetScore=getScore,GearScore_GetItemScore=getItem,GearScore_GetQuality=quality,GearScore_GetEnchantInfo=enchant}
A.gsOriginal={}
function A:InstallGSCompatibility()
    for name,fn in pairs(self.gsBridge) do
        if self:Settings().gsCompatibility then
            if _G[name]~=fn then
                self.gsOriginal[name]=_G[name];_G[name]=fn
            end
        elseif _G[name]==fn then _G[name]=self.gsOriginal[name] end
    end
end
A:InstallGSCompatibility()
