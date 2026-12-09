local _, A = ...
local E=ElvUI and ElvUI[1]
if not E then return end
local defaults={characterScore=true,gsCompatibility=true,talentEditor=true,qualities={[2]=true,[3]=true,[4]=true,[5]=true},advice={enabled=true,profile="AUTO",arpMode="AUTO",hasteTargets=true,healMode="AUTO",utilityEnchants=true,excludeHonorEnchants=true,excludePvpCurrencyEnchants=true},
    ui={attached=true,launcherEnabled=true},model={raidSpellHit=true,raidHaste=true,raidKings=true,heroicPresence=false},details={enabled=true,mode="all",showScores=true,showBadges=true,
    showLegend=false,classes={},specs={}}}
for class in pairs(A.byClass) do defaults.details.classes[class]=true end
for _,p in ipairs(A.profiles) do defaults.details.specs[p.id]=true end
A.defaults=defaults
local function fill(target,source)
    for k,v in pairs(source) do
        if type(v)=="table" then
            if type(target[k])~="table" then target[k]={} end
            fill(target[k],v)
        elseif target[k]==nil then target[k]=v end
    end
    return target
end
A.CopyDefaults=function() return fill({},defaults) end
if ElvUI[4] then ElvUI[4].gearLens=defaults end
function A:Settings()
    if not E.db then return defaults end
    if type(E.db.gearLens)~="table" then E.db.gearLens=self.CopyDefaults() end
    return E.db.gearLens
end
function A:PrepareSettings()
    local settings=self:Settings()
    fill(settings,defaults)
    return settings
end
function A:IsQualityEnabled(item)
    return item and self:Settings().qualities[item.meta.q]==true
end
