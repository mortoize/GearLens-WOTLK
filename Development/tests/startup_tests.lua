local _,A=...
local n=0
local function check(value,message) n=n+1;assert(value,message) end
local reads,frames=0,0
GetLocale=function() return 'enUS' end
GetAuctionItemSubClasses=function() return 'Miscellaneous','Cloth','Leather','Mail','Plate','Shields','Librams','Idols','Totems','Sigils' end
GetItemInfo=function(link) return 'Cache Test',link,4,264,80,'Armor','Miscellaneous',1,'INVTYPE_TRINKET' end
GetItemStats=function() reads=reads+1;return {ITEM_MOD_ATTACK_POWER_SHORT=100} end
local create=CreateFrame
CreateFrame=function(kind,name,...)
 local f=create(kind,name,...)
 if name=='ElvUI_GearLensItemReader' then
  frames=frames+1
  local set=f.SetHyperlink
  f.SetHyperlink=function(self,link) set(self,link);self:AddLine('Item Level 264') end
 end
 return f
end
for pass=1,20 do for slot=1,19 do
 check(A:Item('item:'..(998000+slot)..':0:0:0:0:0:0:0:80')~=nil,'native equipped item resolves')
end end
check(reads==19,'a full loadout fits the native cache: 380 lookups cause 19 scans, not 380')
check(frames==1,'cache reuses one native tooltip scanner')
local size,limit=A:ItemCacheInfo();check(size==19 and limit==32,'equipment and candidate records remain bounded')
local refreshes,applies=0,0
A.RefreshContext=function() refreshes=refreshes+1 end
A.ApplySettings=function() applies=applies+1 end
InCombatLockdown=function() return false end
for i=1,100 do
 A.events:Fire('OnEvent','UNIT_AURA','player')
 A.events:Fire('OnEvent','UNIT_INVENTORY_CHANGED','player')
 A.events:Fire('OnEvent','SKILL_LINES_CHANGED')
end
A.events:Fire('OnEvent','PLAYER_ENTERING_WORLD')
check(refreshes==0 and A.contextRefreshPending,'startup event burst schedules one deferred context refresh')
A.events:Fire('OnUpdate',.21)
check(refreshes==1 and applies==1,'301 startup events cause one expensive refresh')
check(not A.events.scripts.OnUpdate and not A.retryRunning,'worker stops when no work remains')
A.events:Fire('OnEvent','UNIT_AURA','player')
A.events:Fire('OnEvent','PLAYER_EQUIPMENT_CHANGED')
check(refreshes==2 and not A.contextRefreshPending,'explicit equipment change remains immediate and consumes pending refresh')
A.events:Fire('OnUpdate',.21)
check(refreshes==2,'consumed pending refresh is not run twice')
InCombatLockdown=function() return true end
A.events:Fire('OnEvent','UNIT_AURA','player')
check(not A.contextRefreshPending,'combat aura spam stays out of the expensive reader')
return n
