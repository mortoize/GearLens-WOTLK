local _,A=...
local checks=0
local function check(v,msg) checks=checks+1;assert(v,msg) end
local function contains(ids,id) for _,v in ipairs(ids) do if v==id then return true end end;return false end
local settings=A:Settings().advice
check(settings.excludeHonorEnchants==true,"Honor exclusion must default on")
check(settings.excludePvpCurrencyEnchants==true,"Other PvP currency exclusion must default on")
settings.excludeHonorEnchants=false;A:PrepareSettings();check(settings.excludeHonorEnchants==false,"Default fill overwrote an explicit allowance")
settings.excludeHonorEnchants=nil;A:PrepareSettings();check(settings.excludeHonorEnchants==true,"An old character lacks the new default")
check(A.honorEnchantItems[44957]==10000,"Pinned original honor acquisition fact absent")

-- Real AceConfig registration and setter contract, with refresh callbacks
-- isolated from unrelated mock equipment so this fixture remains controlled.
A:InsertOptions();local option=ElvUI[1].Options.args.gearLens.args.character.args.sectionAcquisition.args.excludeHonorEnchants
check(option and option.get(),"New character option missing")
local refresh,apply,initialized=A.RefreshContext,A.ApplySettings,A.initialized;local changed,applied=0,0
A.RefreshContext=function() changed=changed+1 end;A.ApplySettings=function() applied=applied+1 end;A.initialized=true
option.set(nil,false);check(not option.get() and changed==1 and applied==1,"Option did not persist/refresh")
option.set(nil,true);check(option.get() and changed==2 and applied==2,"Option could not restore exclusion")
local pvpOption=ElvUI[1].Options.args.gearLens.args.character.args.sectionAcquisition.args.excludePvpCurrencyEnchants
check(pvpOption and pvpOption.get(),"Wintergrasp/arena option absent")
pvpOption.set(nil,false);check(not pvpOption.get() and option.get(),"Currency options are not independent")
pvpOption.set(nil,true)
A.RefreshContext=refresh;A.ApplySettings=apply;A.initialized=initialized
assert(A.DocumentationLocale:SetSelection("enUS"));check(type(option.name)=="function" and option.name():find("honor"),"English option translation missing")
assert(A.DocumentationLocale:SetSelection("huHU"))

local c=HonorAdviceContext();local item=c.actualItems[3].item;local p=A.byID.PROTWAR
local key=A:CapAdviceKey(c);local basis=A:AdvicePlanBasis(c)
check(not contains(A:AdviceEnchantCandidates(item,p,c,3),3852),"Honor item escaped the candidate filter")
for _,profile in ipairs(A.profiles) do
    c.class=profile.class;c.activeProfile=profile.id
    check(not contains(A:AdviceEnchantCandidates(item,profile,c,3),3852),profile.id..": honor filter bypass")
end
c.class="WARRIOR";c.activeProfile="PROTWAR"
settings.excludeHonorEnchants=false
check(contains(A:AdviceEnchantCandidates(item,p,c,3),3852),"Unchecking exclusion did not restore the honor option")
check(A:CapAdviceKey(c)~=key and A:AdvicePlanBasis(c)~=basis,"Policy change reused a cached/locked-plan basis")
local allowed,status=A:BuildCapAdvice(c)
check(allowed.actualItems[3].item.enchant==3852 and status.ready,"Released tank recommendation was not reproduced")
settings.excludeHonorEnchants=true
local filtered,filteredStatus=A:BuildCapAdvice(c)
check(filtered.actualItems[3].item.enchant~=3852 and filteredStatus.ready and filteredStatus.critRisk<.000001,"Filtered tank plan violated source or crit requirements")
check(filtered.actualItems[3].item.enchant~=3793 and filtered.actualItems[3].item.enchant~=3794,"PvP token enchant became the fallback")
local constrained=HonorAdviceContext(0,false,nil,670);local constrainedPlan,constrainedStatus=A:BuildCapAdvice(constrained)
check(not constrainedStatus.ready and constrainedStatus.critRisk>0,"Unavailable PvP resilience falsely satisfied crit immunity")
local legacy=A:AdviseSlot(3,c);check(not legacy.enchant or legacy.enchant.id~=3852,"Single-slot advice bypassed the filter")
check(c.actualItems[3].item.enchant==0 and (c.totals.res or 0)==0,"Advice modified observed gear")
local inspected=HonorAdviceContext(0,true,"Player-Inspected-Honor")
local inspectedPlan=A:BuildCapAdvice(inspected);check(inspectedPlan.actualItems[3].item.enchant~=3852,"Inspect advice bypassed the source setting")

-- Neither a PvP-looking name nor resilience defines an honor requirement.
check(A:AdviceEnchantSourceAllowed(3842,A.enchantInfo[3842][1],item),"Gold/reputation Gladiator arcanum falsely blocked")
check(not A:AdviceEnchantSourceAllowed(3793,A.enchantInfo[3793][1],item),"Wintergrasp fallback bypassed default currency exclusion")
settings.excludePvpCurrencyEnchants=false
check(A:AdviceEnchantSourceAllowed(3793,A.enchantInfo[3793][1],item) and not A:AdviceEnchantSourceAllowed(3852,A.enchantInfo[3852][1],item),"Wintergrasp toggle changed honor policy")
local tokenKey=A:CapAdviceKey(c);local tokenBasis=A:AdvicePlanBasis(c)
settings.excludePvpCurrencyEnchants=true
check(A:CapAdviceKey(c)~=tokenKey and A:AdvicePlanBasis(c)~=tokenBasis,"PvP token policy did not invalidate caches/basis")
check(A:AdviceEnchantSourceAllowed(3837,A.enchantInfo[3837][1],item),"Profession inscription falsely blocked")
-- Shared effect IDs must respect eligible alternative application routes.
local rules=A.enchantInfo[3852];local alternative={};for k,v in pairs(rules[1]) do alternative[k]=v end
alternative.item=0;rules[#rules+1]=alternative
check(contains(A:AdviceEnchantCandidates(item,p,c,3),3852) and not A:AdviceEnchantExcluded(3852,item,p,c),"Non-honor application route discarded")
alternative.mask=A.classBits.HUNTER
check(not contains(A:AdviceEnchantCandidates(item,p,c,3),3852) and A:AdviceEnchantExcluded(3852,item,p,c),"Ineligible application route bypassed the source filter")
table.remove(rules)

-- Worn stats, crit immunity, score and keeping the enchant are independent of
-- how another copy would be acquired. No fake removal of equipped resilience.
local worn=HonorAdviceContext(3852);local actual=A:ActualEnchantStats(worn.actualItems[3].item,worn)
check(actual.sta==30 and actual.res==15,"Observed honor enchant stats lost")
local utility=A:Utility(worn.totals,p,worn,worn.actualItems[3].item)
local wornPlan,wornStatus=A:BuildCapAdvice(worn)
check(wornPlan.actualItems[3].item.enchant==3852 and wornStatus.ready,"Exclusion forced replacement of an already worn enchant")
settings.excludeHonorEnchants=false
check(A:Utility(worn.totals,p,worn,worn.actualItems[3].item)==utility,"Acquisition setting changed actual item evaluation")
settings.excludeHonorEnchants=true
local raw=A:EnchantStats(3852,item,p,c);check(raw.sta==30 and raw.res==15,"Source filter leaked into raw enchant legality/stats")

-- Immutable targets: changing policy suppresses replacements and marks stale;
-- only New plan creates different goals. Same for own and inspected contexts.
local build=A.BuildCapAdvice;local builds=0
A.BuildCapAdvice=function(self,...) builds=builds+1;return build(self,...) end
ElvUI_GearLensPlans=nil;settings.excludeHonorEnchants=false;c=HonorAdviceContext();A.context=c;A.advice={}
A:EnsureSlotAdvice(3,c);local record=A:GetAdviceTarget(c);local serial=record.serial
check(builds==1 and record.items[3].enchant==3852,"Honor-enabled fixed plan absent")
settings.excludeHonorEnchants=true
local result=A:EnsureSlotAdvice(3,c)
check(builds==1 and A:GetAdviceTarget(c)==record and record.serial==serial,"Toggling source silently reoptimized the target")
check(c.capAdviceStatus.stale and not c.capAdviceStatus.ready and c.adviceTargetProgress.sourceBlocked,"Blocked fixed plan was presented as ready")
check(result.planStale and not result.enchant and #result.gems==0,"Excluded old target still became a live recommendation")
local rows=A:AdviceRows(item,c,3,result);for _,row in ipairs(rows) do check(not row.left:find("Gladiator"),"Tooltip proposed excluded enchant") end

-- Real audit cells must label the blocked historical goal, rather than merely
-- printing the old honor item as another yellow pending action.
A.AuditMembers=function() return {{key=c.guid,name="Honor fixture",context=c,state="U",self=true}} end
A:OpenPanel();local panel=A.panel;local shoulder
for _,row in ipairs(panel.rows) do if row.slot==3 then shoulder=row end end
check(shoulder.enchant.data.excluded and shoulder.enchant.text:GetText():find("PvP"),"Audit cell still offers old honor goal")
shoulder.enchant:Fire("OnEnter");check(TooltipText(GameTooltip):find("Korábbi cél:") and TooltipText(GameTooltip):find("kizárt"),"Blocked-cell tooltip lacks historical/excluded status")
panel:Hide()
A:NewAdviceTarget(c);A:EnsureSlotAdvice(3,c)
local replacement=A:GetAdviceTarget(c)
check(builds==2 and replacement~=record and replacement.items[3].enchant~=3852,"Explicit New plan did not apply source policy")
check(replacement.status.ready,"Replacement plan lost crit safety")
local completed=HonorAdviceContext(replacement.items[3].enchant);A.context=completed;A.advice={};A:EnsureSlotAdvice(3,completed)
check(builds==2 and A:GetAdviceTarget(completed)==replacement and A:AdviceTargetState(completed).complete,"Enchant application changed/reoptimized locked targets")
settings.excludeHonorEnchants=false;A:EnsureSlotAdvice(3,completed)
check(builds==2 and A:GetAdviceTarget(completed)==replacement and completed.capAdviceStatus.stale,"Relaxing source policy silently replaced a locked goal")
settings.excludeHonorEnchants=true

-- Keeping an enchant is free, but restoring a removed one would require a new
-- purchase. Enhancement fields alone do not alter the saved basis, so this
-- requires an explicit availability check as well as the policy cache key.
c=HonorAdviceContext(3852,false,"Player-Worn-Honor");A.context=c;A.advice={};A:EnsureSlotAdvice(3,c)
record=A:GetAdviceTarget(c);check(record.items[3].enchant==3852,"Already worn target unexpectedly discarded")
local previousBasis=record.basis;c=HonorAdviceContext(0,false,"Player-Worn-Honor");A.context=c;A.advice={}
check(A:AdvicePlanBasis(c)==previousBasis,"Fixture does not exercise a pure enhancement change")
result=A:EnsureSlotAdvice(3,c)
check(A:AdviceTargetState(c).sourceBlocked and result.planStale and not result.enchant,"Removed honor enchant was recommended for repurchase")
-- Persistence must not resurrect the disallowed target as actionable advice.
local function literal(v)
    if type(v)=="string" then return string.format("%q",v) end
    if type(v)~="table" then return tostring(v) end
    local parts={};for k,x in pairs(v) do parts[#parts+1]="["..literal(k).."]="..literal(x) end
    return "{"..table.concat(parts,",").."}"
end
ElvUI_GearLensPlans=assert(loadstring("return "..literal(ElvUI_GearLensPlans)))()
c=HonorAdviceContext(0,false,"Player-Worn-Honor");A.context=c;A.advice={};A:EnsureSlotAdvice(3,c)
check(c.capAdviceStatus.stale and c.adviceTargetProgress.sourceBlocked,"Restored plan lost the source restriction")
A.BuildCapAdvice=build
return checks
