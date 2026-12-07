local function __m(value) local L=_G["ElvUI_GearLens_DocumentationLocale"];return L and L:Source(value)or value end
local _,A=...
local format=string.format
local green,red,unknown,warning="|cff70c98a","|cffff6666","|cffb6b6b6","|cffffcf60"
local names={[1]="Head",[2]="Neck",[3]="Shoulder",[5]="Chest",[6]="Waist",[7]="Legs",[8]="Feet",
    [9]="Wrist",[10]="Hands",[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2",
    [15]="Back",[16]="Main Hand",[17]="Off Hand",[18]="Ranged"}
function A:AdviceEnchantSourceAllowed(id,rule,item)
    -- This is acquisition policy, never enchant legality or observed stats.
    -- Keeping an already worn enchant requires no new purchase.
    if item and id==item.enchant then return true end
    local settings=self:Settings().advice
    if settings.excludeHonorEnchants~=false and self.honorEnchantItems and rule and self.honorEnchantItems[rule.item] then return false end
    if settings.excludePvpCurrencyEnchants~=false and self.pvpCurrencyEnchantItems and rule and self.pvpCurrencyEnchantItems[rule.item] then return false end
    return true
end
function A:AdviceEnchantExcluded(id,item,p,c)
    if not item or not p then return false end
    if id==0 or (item and id==item.enchant) then return false end
    local blocked=false
    for _,rule in ipairs(self.enchantInfo[id] or {}) do
        if self:EnchantAllowed(rule,item,p,c) then
            if self:AdviceEnchantSourceAllowed(id,rule,item) then return false end
            blocked=true
        end
    end
    return blocked
end
local function newEnchantAllowed(id,rule,item,p,c)
    if not A:EnchantAllowed(rule,item,p,c) then return false end
    if not A:AdviceEnchantSourceAllowed(id,rule,item) then return false end
    if id~=item.enchant and rule.mask==32 and rule.spell and rule.spell>0 and c and c.own and not c.inspected and
        IsSpellKnown and not IsSpellKnown(rule.spell) then return false end
    return true
end
local function enchantPool(item,p,c)
    local pool={}
    for id,rules in pairs(A.enchantInfo) do
        for _,r in ipairs(rules) do
            local dkWeapon=p.class=="DEATHKNIGHT" and item.meta.c==2
            if (not dkWeapon or r.mask==32) and newEnchantAllowed(id,r,item,p,c) then pool[#pool+1]=id;break end
        end
    end
    -- Old expansion ranks with weaker versions of the same stat vector
    -- cannot win a cap-aware comparison. Filter only after actual eligibility
    -- is known, preserving the worn choice and every stat tradeoff.
    local facts={}
    for _,id in ipairs(pool) do facts[id]=A:EnchantStats(id,item,p,c) end
    local function dominates(left,right)
        local a,b=facts[left],facts[right]
        if not a or not b or not next(a) or not next(b) then return false end
        local better=false
        for stat,value in pairs(b) do
            if (a[stat] or 0)<value then return false end
            if (a[stat] or 0)>value then better=true end
        end
        for stat,value in pairs(a) do if value>(b[stat] or 0) then better=true end end
        return better or left<right
    end
    local result={}
    for _,id in ipairs(pool) do
        local removed=false
        if id~=item.enchant then
            for _,other in ipairs(pool) do if other~=id and dominates(other,id) then removed=true;break end end
        end
        if not removed then result[#result+1]=id end
    end
    table.sort(result);return result
end
local function weaponChoice(item,p,c,slot)
    if item.meta.c~=2 or item.meta.inv==15 or item.meta.inv==25 or item.meta.inv==26 then return end
    if p.class=="DEATHKNIGHT" then
        if p.role=="TANK" then return item.meta.inv==17 and 3847 or 3883 end
        if p.id=="FDPS" and item.meta.inv~=17 then
            local other=c.actualItems[slot==16 and 17 or 16]
            if other and other.item.enchant==3368 then return 3370 end
            if other and other.item.enchant==3370 then return 3368 end
            return slot==16 and 3370 or 3368
        end
        return 3368
    end
    if p.class=="HUNTER" or (p.weights.sp and not p.weights.dps) then return end
    if p.role=="TANK" then return 2673 end
    return 3789
end

-- Shared legality/protection policy for the complete-outfit cap planner.
function A:AdviceEnchantCandidates(item,p,c,slot)
    local other=c.actualItems[slot==16 and 17 or 16]
    local fix=p.id=="FDPS" and item.meta.c==2 and item.meta.inv~=17 and other and
        ((slot==16 and item.enchant==3368 and other.item.enchant==3368) or
         (slot==17 and item.enchant==3370 and other.item.enchant==3370))
    local preferred=weaponChoice(item,p,c,slot)
    if item.enchant==0 and item.meta.inv==10 and p.role~="TANK" and ((c.skills or {})[4] or 0)>=400 then preferred=3604 end
    if preferred and (item.enchant==0 or fix) then
        local s,rule=self:EnchantStats(preferred,item,p,c)
        if s and newEnchantAllowed(preferred,rule,item,p,c) then return {preferred} end
    end
    local actual=self:ActualEnchantStats(item,c)
    local protected=item.enchant==3232 or item.enchant==3606 or item.enchant==3722 or item.enchant==3728 or item.enchant==3730
    if p.class=="DEATHKNIGHT" and item.meta.c==2 then
        for _,rule in ipairs(self.enchantInfo[item.enchant] or {}) do
            if rule.mask==32 and self:EnchantAllowed(rule,item,p,c) then protected=true end
        end
    end
    if item.enchant~=0 and (not self.enchantInfo[item.enchant] or not next(actual)) then protected=true end
    if protected and not fix then return {item.enchant} end
    local result=enchantPool(item,p,c);local seen=false
    for _,id in ipairs(result) do if id==item.enchant then seen=true end end
    if not seen then result[#result+1]=item.enchant end
    table.sort(result);return result
end

function A:AdviseSlot(slot,c)
    c=self:AdviceEquipment(c)
    local actual=c.actualItems[slot];local p=self.byID[c.activeProfile]
    if not actual or actual.unknown or actual.professionUnknown or not p or not self:IsQualityEnabled(actual.item) or not self:Eligible(actual.item,p,c) then return end
    local item=actual.item;local other=self:ModelBase(item,p,c,slot)
    local raw=self.CopyStats(other);self:AddStats(raw,self:ModelItemStats(item,slot))
    local enchant=self:ActualEnchantStats(item,c)
    local currentGems=self:GemStats(item,actual.gems,c,slot)
    local base=self.CopyStats(raw);self:AddStats(base,currentGems)
    local candidates=enchantPool(item,p,c)
    local best=self:BestEnchant(item,p,c,base,candidates)
    local preferred=weaponChoice(item,p,c,slot)
    local other=c.actualItems[slot==16 and 17 or 16]
    local fixRune=p.id=="FDPS" and item.meta.c==2 and item.meta.inv~=17 and other and
        ((slot==16 and item.enchant==3368 and other.item.enchant==3368) or
        (slot==17 and item.enchant==3370 and other.item.enchant==3370))
    local engineering
    if item.enchant==0 and item.meta.inv==10 and p.role~="TANK" and ((c.skills or {})[4] or 0)>=400 then
        preferred=3604;engineering=true
    end
    if preferred and (item.enchant==0 or fixRune) then
        local s,rule=self:EnchantStats(preferred,item,p,c)
        if s and newEnchantAllowed(preferred,rule,item,p,c) then best={id=preferred,s=s,rule=rule} end
    end
    -- Proc and movement enchants are legitimate choices; a flat-stat score
    -- cannot price them. Keep existing ones rather than inventing a replacement.
    local existingRules=self.enchantInfo[item.enchant]
    local protected=item.enchant==3232 or item.enchant==3606 or item.enchant==3722 or item.enchant==3728 or item.enchant==3730
    if p.class=="DEATHKNIGHT" and item.meta.c==2 then
        for _,rule in ipairs(existingRules or {}) do
            if rule.mask==32 and self:EnchantAllowed(rule,item,p,c) then protected=true;break end
        end
    end
    local hasFlat=next(enchant)~=nil
    if item.enchant~=0 and (not existingRules or not hasFlat) then protected=true end
    local current=self.CopyStats(base);self:AddStats(current,enchant)
    local oldCrit=p.role=="TANK" and c.level==80 and self:TankMetrics(current,p,c).crit or nil
    local usable=self:EnchantStats(item.enchant,item,p,c)~=nil
    if not fixRune and usable and (protected or (item.enchant~=0 and (not best.value or not self:BetterPlan(best.value,best.crit,self:Utility(current,p,c,item),oldCrit)))) then
        best={id=item.enchant,s=enchant}
    end
    -- Compare complete legal gem+enchant alternatives in one stat/cap context.
    -- Fixed, preserved utility/proc enchants and class runeforge rules remain
    -- explicit choices; unrelated item effects do not disable this comparison.
    local forced=preferred and (item.enchant==0 or fixRune) and best.id==preferred
    local jointPlan
    if not forced and not (protected and usable and not fixRune) then
        local winning,winningPlan
        local gemFacts={}
        local ids={item.enchant};local seen={[item.enchant]=true}
        for _,id in ipairs(candidates) do if not seen[id] then ids[#ids+1]=id;seen[id]=true end end
        if not seen[0] then ids[#ids+1]=0 end
        for _,id in ipairs(ids) do
            local stats,rule=self:EnchantStats(id,item,p,c)
            if stats and (id==item.enchant or id==0 or next(stats)) then
                local trial=self.CopyStats(raw);self:AddStats(trial,stats)
                local gems=self:BestGemPlan(item,p,c,slot,trial,gemFacts)
                if not winningPlan or self:BetterPlan(gems.value,gems.crit,winningPlan.value,winningPlan.crit,gems.meta,winningPlan.meta) then
                    winning={id=id,s=stats,rule=rule};winningPlan=gems
                end
            end
        end
        if winning then best=winning;jointPlan=winningPlan end
    end
    self:AddStats(raw,best.s)
    local plan=jointPlan or self:BestGemPlan(item,p,c,slot,raw)
    local gain=plan.value-self:Utility(current,p,c,item)
    local capImproved=plan.crit and oldCrit and plan.crit<oldCrit-0.000001
    local metaImproved=(plan.meta or 0)>self:MetaQuality(item,actual.gems,c,slot,p)
    local after=self.CopyStats(raw);self:AddStats(after,plan.s)
    local delta=self.CopyStats(after);self:AddStats(delta,current,-1)
    local result={gems={},checkEnchant=best.id~=0 or item.enchant~=0,
        basis="spec-stats-caps",gain=gain,statDelta=delta,critBefore=oldCrit,critAfter=plan.crit,
        metaBefore=self:MetaQuality(item,actual.gems,c,slot,p),metaAfter=plan.meta}
    for i in ipairs(self:SocketColors(item,c)) do
        local id=plan.ids[i]
        local metaTypeImproved=id and self.gemInfo[id].color==1 and self:MetaApproved(id,p) and
            not self:MetaApproved(actual.gems[i],p) and (not oldCrit or (plan.crit or 0)<=oldCrit+0.000001)
        if id and id~=actual.gems[i] and (not actual.gems[i] or gain>0.01 or capImproved or metaImproved or metaTypeImproved) then
            result.gems[#result.gems+1]={index=i,id=id,name=self.gemInfo[id].name,
                extra=i>#item.meta.sockets and (item.meta.inv==6 and "Övcsat" or "BS socket") or nil}
        end
    end
    if best.id~=0 and best.id~=item.enchant and (item.enchant==0 or gain>0.01 or capImproved or fixRune) then
        result.enchant={id=best.id,name=best.rule.name..(engineering and " (Engi opció)" or "")}
    end
    return result
end

function A:NewAdvicePlan(c)
    local plan={}
    for k,v in pairs(c) do if k~="advice" and k~="advicePlan" and k~="adviceEquipment" and k~="profileContexts" and
        k~="capAdviceFinal" and k~="capAdviceStatus" and k~="capAdviceKey" then plan[k]=v end end
    plan.actualItems={};plan.totals=self.CopyStats(c.totals);plan.outside=self.CopyStats(c.totals)
    for slot,actual in pairs(c.actualItems) do
        local item={};for k,v in pairs(actual.item) do item[k]=v end
        plan.actualItems[slot]={item=item,gems=self.CopyStats(actual.gems),s=self.CopyStats(actual.s),unknown=actual.unknown,professionUnknown=actual.professionUnknown}
        self:AddStats(plan.outside,actual.s,-1)
    end
    return plan
end
local function refreshAdviceTotals(self,c)
    local totals=self.CopyStats(c.outside);c.readingGear=true
    for s,a in pairs(c.actualItems) do
        a.s=self:ModelItemStats(a.item,s)
        local gems=self:GemStats(a.item,a.gems,c,s)
        self:AddStats(a.s,gems);self:AddStats(a.s,self:ActualEnchantStats(a.item,c));self:AddStats(totals,a.s)
    end
    c.readingGear=nil
    local p=self.byID[c.activeProfile]
    if p and p.role=="TANK" and c.level==80 and c.liveHealth and c.liveArmor then
        local m=self:TankMetrics(totals,p,c);c.liveHealth=m.health;c.liveArmor=m.armor
    end
    c.totals=totals
end
A.RefreshAdviceTotals=refreshAdviceTotals

-- Shared profession reports are authoritative. Without one, only a wearer-only
-- gem or an enchant whose applicable variants all require the same profession
-- gives advice a minimum usable rank. Never feed these estimates back to InspectData.
local function wornEnchantSkill(item,c)
    local profession,rank
    for _,rule in ipairs(A.enchantInfo[item.enchant] or {}) do
        if A:EnchantAllowed(rule,item,c,c,true) then
            if not rule.prof or rule.prof==0 or (profession and profession~=rule.prof) then return end
            profession=rule.prof
            local required=A:EnchantSkill(rule)
            rank=math.min(rank or required,required)
        end
    end
    return profession,rank
end

function A:AdviceEquipment(c)
    if not c.inspected or c.professionsReported or not c.unknownProfessions then return c end
    if c.adviceEquipment then return c.adviceEquipment end
    local view=self:NewAdvicePlan(c)
    view.skills={};view.unknownProfessions=false
    for _,actual in pairs(view.actualItems) do
        actual.professionUnknown=nil
        local profession,rank=wornEnchantSkill(actual.item,c)
        if profession then view.skills[profession]=math.max(view.skills[profession] or 0,rank) end
        for _,id in pairs(actual.gems) do
            local gem=self.gemInfo[id]
            if gem and gem.prof~=0 and gem.level<=c.level then
                view.skills[gem.prof]=math.max(view.skills[gem.prof] or 0,self:GemSkill(gem))
            end
        end
    end
    refreshAdviceTotals(self,view)
    c.adviceEquipment=view
    return view
end
function A:ApplyAdvicePlan(c,slot,r)
    local actual=c.actualItems[slot]
    if not actual or not r or (#r.gems==0 and not r.enchant) then return end
    for _,g in ipairs(r.gems) do actual.gems[g.index]=g.id end
    if r.enchant then actual.item.enchant=r.enchant.id end
    c.colors={};c.gemCounts={}
    for _,a in pairs(c.actualItems) do
        self:GemColors(a.gems,c.colors)
        for _,id in pairs(a.gems) do c.gemCounts[id]=(c.gemCounts[id] or 0)+1 end
    end
    refreshAdviceTotals(self,c)
end

function A:AdviceReady(c)
    c=c or self.context
    return self:Settings().advice.enabled and c and c.level and c.level>0 and not c.unknownEnhancements and not c.unknownEffects and not c.estimatedEffects and not c.talentsUnknown
end
-- Advice completeness and score completeness are separate: enhancement
-- recommendations use the selected stat/cap model and actual raw gear facts.
function A:AdviceAvailable(c)
    c=c or self.context
    return self:Settings().advice.enabled and c and c.level and c.level>0 and
        not c.unknownEnhancements and not c.talentsUnknown and self.byID[c.activeProfile]~=nil
end
function A:EffectIssueText(c,slot)
    local seen,parts={},{}
    for _,issue in ipairs(c and c.effectIssues or {}) do
        if not slot or issue.slot==slot then
            local key=tostring(issue.slot)..":"..issue.kind
            if not seen[key] then seen[key]=true;parts[#parts+1]=(names[issue.slot] or tostring(issue.slot)).." / "..issue.kind end
        end
    end
    return #parts>0 and table.concat(parts,", ") or nil
end
function A:AdviceNotice(c)
    c=c or self.context
    if not self:Settings().advice.enabled then return A.L("Gem/enchant tanácsadás kikapcsolva.") end
    if not c or not c.level or c.level<=0 then return A.L("Karakteradat betöltése; ajánlás még nincs.") end
    if c.talentsUnknown or not self.byID[c.activeProfile] then return A.L("Talent vagy értékelési profil hiányzik; ajánlás még nincs.") end
    if c.unknownEnhancements then
        local detail=self.RawAdviceIssueText and self:RawAdviceIssueText(c)
        return detail or A.L("Tárgy/gem/enchant vagy socketbónusz adata hiányzik; ajánlás még nincs.")
    end

end
function A:SlotAdviceNotice(actual,c)
    if actual and actual.professionUnknown and not (c and c.inspected) then return A.L("Szakmához kötött bónusz nem igazolt.") end
    if actual and actual.unknown then return A.L("Tárgy/gem/enchant vagy socketbónusz adata hiányzik; ajánlás még nincs.") end
end
function A:EnsureSlotAdvice(slot,c,onlyRequestedSlot)
    c=c or self.context
    if not self:AdviceAvailable(c) then return end
    local cache
    if c==self.context then self.advice=self.advice or {};cache=self.advice
    else c.advice=c.advice or {};cache=c.advice end
    if cache[slot]~=nil then return cache[slot] or nil end
    c.advicePlan=c.advicePlan or self:NewAdvicePlan(self:AdviceEquipment(c))
    local nextSlot=c.adviceNext or 1
    for s=onlyRequestedSlot and slot or nextSlot,slot do
        if cache[s]==nil then
            local r=self:AdviseSlot(s,c.advicePlan)
            self:ApplyAdvicePlan(c.advicePlan,s,r)
            cache[s]=r or false
        end
    end
    -- A foreign hover may already have committed a later slot to this outfit.
    while cache[nextSlot]~=nil do nextSlot=nextSlot+1 end
    c.adviceNext=nextSlot
    if nextSlot>18 then c.advicePlan=nil end
    return cache[slot] or nil
end
function A:AdviceRows(item,c,slot,r)
    c=self:AdviceEquipment(c)
    local lines={};local actual=c.actualItems[slot]
    local adviceProfile=self.AdviceProfile and self:AdviceProfile(c) or self.byID[c.activeProfile]
    if not r or not actual then return lines end
    local function add(label,text,status)
        local color=status=="ok" and green or status=="unknown" and unknown or status=="missing" and red or warning
        lines[#lines+1]={left=color..label..": "..text.."|r",label=label,value=text,status=status}
    end
    local changes={};for _,g in ipairs(r.gems) do changes[g.index]=g end
    for i,color in ipairs(self:SocketColors(item,c)) do
        local label="Gem "..i
        if color==1 then label=label.." (Meta)"
        elseif i>#item.meta.sockets then label=label..(item.meta.inv==6 and " (Övcsat)" or " (BS)") end
        local change=changes[i];local id=actual.gems[i]
        local g=self.gemInfo[id]
        if change then add(label,(not id and "Hiányzik: " or "Csere: ")..change.name,not id and "missing" or "change")
        elseif not id then add(label,"Hiányzik","missing")
        elseif i>#item.meta.sockets and (item.meta.inv==9 or item.meta.inv==10) and ((c.skills or {})[2] or 0)<400 then add(label,"BS socket inaktív","inactive")
        elseif g and not self:GemAllowed(id,c,slot,{}) then add(label,"Nem használható","inactive")
        elseif color==1 and not self:MetaActive(id,c.colors) then add(label,"Meta inaktív","inactive")
        elseif color==1 and not self:MetaApproved(id,adviceProfile) then add(label,A.L("Eltérő metaprofil"),"inactive")
        else add(label,"OK","ok") end
    end
    if r.enchant then add("Enchant",(item.enchant==0 and "Hiányzik: " or "Csere: ")..r.enchant.name,item.enchant==0 and "missing" or "change")
    elseif r.checkEnchant then
        local p=adviceProfile
        if item.enchant==0 then add("Enchant","Hiányzik","missing")
        elseif not self:EnchantStats(item.enchant,item,p,c) then add("Enchant","Nem használható","inactive")
        else add("Enchant","OK","ok") end
    end
    if c.inspected and (item.meta.inv==9 or item.meta.inv==10) and ((c.skills or {})[2] or 0)<400 then
        for index in pairs(actual.gems) do
            if index>#item.meta.sockets then add("Gem "..index,"BS socket inaktív","inactive") end
        end
    end
    return lines
end
function A:ItemAdviceLines(item,wornSlot,c,owner)
    c=c or self.context
    if not wornSlot or not c or not self:Settings().advice.enabled then return {} end
    local actual=c.actualItems[wornSlot]
    if not actual or actual.item.id~=item.id or actual.item.link:match("item:([^|]+)")~=item.link:match("item:([^|]+)") then return {} end
    local reason=not self:AdviceAvailable(c) and self:AdviceNotice(c) or self:SlotAdviceNotice(actual,c)
    if reason then return {{left=warning.."Gem / Enchant: "..reason.."|r",status="unknown",label="Gem / Enchant",value=reason}} end
    local equipment=self:AdviceEquipment(c)
    if #self:SocketColors(item,equipment)==0 then
        local profile=self.byID[c.activeProfile]
        local enchantable=false
        for _,rules in pairs(self.enchantInfo) do
            for _,rule in ipairs(rules) do if self:EnchantAllowed(rule,item,profile,equipment) then enchantable=true;break end end
            if enchantable then break end
        end
        if not enchantable and item.enchant==0 and not next(actual.gems) then return {} end
        if profile.class=="DEATHKNIGHT" and profile.role=="TANK" and
            ((item.meta.inv==17 and item.enchant==3847) or (item.meta.inv~=17 and item.enchant==3883)) then
            return self:AdviceRows(item,c,wornSlot,{gems={},checkEnchant=true})
        end
    end
    local result,pending
    if self.CachedSlotAdvice then result,pending=self:CachedSlotAdvice(wornSlot,c,owner)
    else result=self:EnsureSlotAdvice(wornSlot,c) end
    if pending then return {{left=unknown.."Gem / Enchant: "..A.L("Számítás...").."|r",status="pending"}} end
    return self:AdviceRows(item,c,wornSlot,result)
end

function A:ShowAdviceTooltip(owner)
    local t=GameTooltip;t:SetOwner(owner,"ANCHOR_RIGHT");t:ClearLines()
    local c=self.context;local p=c and self.byID[c.activeProfile]
    t:AddLine(p and (self:ClassName(p.class).." / "..p.short) or self.displayName,0.85,0.85,0.85)
    if not self:AdviceAvailable() then
        t:AddLine(self:AdviceNotice(c),0.9,0.75,0.4)
    else
        local notice=self:AdviceNotice(c);if notice then t:AddLine(notice,0.9,0.75,0.4) end
        if p.role=="TANK" and c.level==80 then
            local m=self:TankMetrics(c.totals,p,c)
            if p.id=="BEAR" then t:AddDoubleLine(__m("Boss crit"),format(__m("%.2f%%"),m.crit))
            else t:AddDoubleLine(__m("Defense skill"),m.crit<0.000001 and m.defense<540 and (format(__m("%.0f"),m.defense)..__m(" · kritvédett")) or format(__m("%.0f / 540"),m.defense)) end
            if m.crit>0.00001 then t:AddLine(format(__m("Boss crit kockázat: %.2f%%"),m.crit),1,0.45,0.45) end
        end
        if self.CapAdviceLines then
            for _,row in ipairs(self:CapAdviceLines(c)) do t:AddDoubleLine(row.label,row.value) end
        end
        local count,pendingAny=0,false
        for slot=1,18 do local r,pending=self:CachedSlotAdvice(slot,c,owner);pendingAny=pendingAny or pending
            local skipped=not r and self:SlotAdviceNotice(c.actualItems[slot],c)
            if skipped then t:AddLine(warning..(names[slot] or slot)..": "..skipped..__m("|r"));count=count+1 end
            if r then
                for _,row in ipairs(self:AdviceRows(c.actualItems[slot].item,c,slot,r)) do
                    if row.status~="ok" then t:AddLine(red..(names[slot] or slot)..__m(" / |r")..row.left);count=count+1 end
                end
            end
        end
        if pendingAny then t:AddLine(A.L("Számítás..."),.7,.7,.7)
        elseif count==0 then t:AddLine(green..__m("Gem / Enchant: OK|r")) end
    end
    t:Show()
end
function A:UpdateAdviceSummary()
    if self.inspectAdviceButton then
        self:PositionAuditLauncher(self.inspectAdviceButton,InspectFrame)
        if self:Settings().advice.enabled and InspectFrame and InspectFrame:IsShown() then self.inspectAdviceButton:Show()
        else self.inspectAdviceButton:Hide() end
    end
    local f=self.adviceFooter;if not f then return end
    if not self:Settings().advice.enabled then f:Hide();return end
    f.text:SetText(A.L("Ellenőrzés"));self:PositionAdviceButton();f:Show()
end
function A:PositionAuditLauncher(button,host)
    if not button or not host then return end
    local anchor=host.backdrop or host
    local layer=host.GetFrameStrata and host:GetFrameStrata() or "HIGH"
    if layer=="BACKGROUND" or layer=="LOW" or layer=="MEDIUM" then layer="HIGH" end
    local current=button.GetFrameStrata and button:GetFrameStrata() or button.gearLensButtonStrata
    if current~=layer then button:SetFrameStrata(layer);button.gearLensButtonStrata=layer end
    if host.GetFrameLevel and button.SetFrameLevel then
        local level=host:GetFrameLevel()+40
        if not button.GetFrameLevel or button:GetFrameLevel()~=level then button:SetFrameLevel(level) end
    end
    if button.gearLensButtonAnchor~=anchor then
        button.gearLensButtonAnchor=anchor;button:ClearAllPoints()
        -- A small tab above the visible window edge stays outside the model
        -- drag area and leaves the native close button clear on the right.
        button:SetPoint("BOTTOMRIGHT",anchor,"TOPRIGHT",-28,4)
    end
end
function A:ConfigureAuditLauncher(button,host)
    if button.EnableMouse then button:EnableMouse(true) end
    if button.RegisterForClicks then button:RegisterForClicks("LeftButtonUp") end
    if button.SetHitRectInsets then button:SetHitRectInsets(0,0,0,0) end
    if button.Enable then button:Enable() end
    button:SetClampedToScreen(true)
    local E=ElvUI and ElvUI[1]
    local skins=E and E.GetModule and E:GetModule("Skins",true)
    if skins and skins.HandleButton then skins:HandleButton(button) end
    self:PositionAuditLauncher(button,host)
end
function A:EnsureInspectAdviceButton()
    local frame=InspectFrame;if not frame then return end
    local f=self.inspectAdviceButton
    if not f then
        f=CreateFrame("Button",nil,frame);self.inspectAdviceButton=f
        frame.gearLensAdviceButton=f
        f:SetWidth(106);f:SetHeight(20)
        A:StyleButton(f)
        f.text=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");f.text:SetPoint("CENTER")
        A:StyleFont(f.text)
        f.text:SetText(A.L("Ellenőrzés"))
        self:ConfigureAuditLauncher(f,frame)
        f:SetScript("OnClick",function() if A.OpenInspectAudit then A:OpenInspectAudit() end end)
        f:SetScript("OnEnter",function()
            GameTooltip:SetOwner(f,"ANCHOR_RIGHT");GameTooltip:ClearLines();GameTooltip:AddLine(A.L("Felszerelési terv"),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
            GameTooltip:AddLine(A.L("Az inspectelt karakter rögzített terve."),.8,.8,.8);GameTooltip:Show()
        end)
        f:SetScript("OnLeave",function() GameTooltip:Hide() end)
        frame:HookScript("OnShow",function() A:EnsureInspectAdviceButton() end)
        frame:HookScript("OnHide",function() f:Hide() end)
    end
    self:PositionAuditLauncher(f,frame)
    if self:Settings().advice.enabled and frame:IsShown() then f:Show() else f:Hide() end
end
function A:PositionAdviceButton()
    self:PositionAuditLauncher(self.adviceFooter,CharacterFrame)
end
function A:ScheduleAdvice()
    if self.adviceWorker then self.adviceWorker:SetScript("OnUpdate",nil) end
    self.advice={};self.advicePending=true
    if self.context then self.context.advicePlan=nil;self.context.adviceNext=nil end
    if self.adviceWorker and CharacterFrame and CharacterFrame:IsShown() then self:StartAdvice() end
end
function A:StartAdvice()
    if not self.adviceWorker or not self.advicePending or not self:AdviceAvailable() then self:UpdateAdviceSummary();return end
    local slot=0
    self.adviceWorker:SetScript("OnUpdate",function(frame)
        slot=slot+1;A:EnsureSlotAdvice(slot)
        if slot>=18 then frame:SetScript("OnUpdate",nil);A.advicePending=false;A:UpdateAdviceSummary() end
    end)
end
function A:InitializeAdvice()
    self.adviceWorker=CreateFrame("Frame")
    if not CharacterFrame then return end
    local f=CreateFrame("Button",nil,CharacterFrame)
    self.adviceFooter=f
    f:SetWidth(106);f:SetHeight(20)
    A:StyleButton(f)
    f.text=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    f.text:SetPoint("CENTER");A:StyleFont(f.text)
    self:ConfigureAuditLauncher(f,CharacterFrame)
    f:SetScript("OnEnter",function()
        GameTooltip:SetOwner(f,"ANCHOR_RIGHT");GameTooltip:ClearLines();GameTooltip:AddLine(A.L("Felszerelési terv"),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3])
        local c=A.context;local p=c and A.byID[c.activeProfile]
        if p then GameTooltip:AddLine(p.short,.8,.8,.8) end
        local progress=c and A:AdviceTargetState(c)
        if progress then GameTooltip:AddLine(A.L(progress.stale and "Elavult terv · Új terv szükséges" or "Rögzített terv").." · "..progress.done.."/"..progress.total) end
        GameTooltip:AddLine(A.L("Megnyitás kattintással"),.7,.7,.7);GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f:SetScript("OnClick",function() if A.OpenOwnAudit then A:OpenOwnAudit() elseif A.OpenPanel then A:OpenPanel() end end)
    CharacterFrame:HookScript("OnShow",function() A:StartAdvice();A:UpdateAdviceSummary() end)
    CharacterFrame:HookScript("OnHide",function() A.adviceWorker:SetScript("OnUpdate",nil) end)
    self:UpdateAdviceSummary()
end
