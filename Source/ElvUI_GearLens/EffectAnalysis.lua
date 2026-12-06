local _,A=...
-- State-domain analysis: a recommendation must survive every possible active
-- stat-buff/stack state. No chance, ICD, PPM or rotation rate is fabricated.
-- This validates changes; it does not pretend to calculate expected uptime.
local statLabels={
    {'armor penetration rating','arp'},{'critical strike rating','crit'},
    {'defense rating','def'},{'dodge rating','dodge'},{'parry rating','parry'},
    {'block rating','block'},{'block value','bv'},{'attack power','ap'},
    {'spell power','sp'},{'hit rating','hit'},{'expertise rating','exp'},
    {'haste rating','haste'},{'strength','str'},{'agility','agi'},
    {'stamina','sta'},{'intellect','int'},{'spirit','spi'},
}
local function normalize(s)
    return s:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):lower():gsub('%s+',' ')
end
local function stateEffect(text)
    local t=normalize(text)
    -- Reject modifiers, damage, healing and mixed effects instead of losing
    -- an unparsed component. Percentages cannot be read as flat amounts.
    if t:find('%%') or t:find('damage',1,true) or t:find('heal',1,true) or t:find('and armor',1,true) then return end
    local stat,amount
    for _,row in ipairs(statLabels) do
        local n=t:match(row[1]..' by (%d+)') or t:match('(%d+) '..row[1])
        if n then if stat and stat~=row[2] then return end;stat=row[2];amount=tonumber(n) end
    end
    if not stat or not amount or amount<=0 or amount>10000 then return end
    local duration=tonumber(t:match('for (%d+) sec'))
    if not duration or duration<=0 or duration>600 then return end
    -- Only finite, explicitly described stat gains are admitted.
    if not (t:find('increase',1,true) or t:find('grant',1,true) or t:find('gain',1,true)) then return end
    local stacks=tonumber(t:match('stacks up to (%d+)')) or tonumber(t:match('stacking up to (%d+)')) or 1
    if stacks<1 or stacks>10 then return end
    if t:find('stack',1,true) and stacks==1 then return end
    local states={{}}
    for i=1,stacks do states[#states+1]={[stat]=amount*i} end
    return {states=states,stat=stat,amount=amount,duration=duration,maxStacks=stacks,text=text,method='all-states'}
end
A.ParseStatEffectDomain=stateEffect
local native=A.ReadNativeEffects
function A:ReadNativeEffects(m,lines)
    native(self,m,lines)
    if GetLocale and GetLocale()~='enUS' and GetLocale()~='enGB' then return end
    m.effectBounds={};m.setRules={};m.unresolvedEffects={}
    local unresolved=false;local equipLines=0
    for _,text in ipairs(lines) do
        local t=normalize(text)
        local name=t:match('^(.-) %(%d+/%d+%)$')
        if name then m.setName=name end
        local required,body=t:match('^%((%d+)%) set: (.+)$')
        if required then
            m.setRules[#m.setRules+1]={pieces=tonumber(required),text=text,effect=stateEffect(body)}
        elseif t:match('^equip:') or t:match('^use:') then
            equipLines=equipLines+1
            -- Reuse the existing native flat/on-use classifier for each line.
            local probe={s={},sockets={},bonus={},effects={},inv=m.inv==28 and 12 or m.inv,set=0}
            native(self,probe,{text})
            if probe.unknownEffects then
                local domain=stateEffect(text)
                if domain then m.effectBounds[#m.effectBounds+1]=domain
                else unresolved=true;m.unresolvedEffects[#m.unresolvedEffects+1]=text end
            end
        elseif t:find('set:',1,true) then
            unresolved=true;m.unresolvedEffects[#m.unresolvedEffects+1]=text
        end
    end
    if m.inv==28 and equipLines==0 then unresolved=true end
    -- Set activation is resolved from the actual outfit, never a cached count
    -- embedded in an item's tooltip. A lone T10 piece is not a 4-piece bonus.
    if #m.setRules>0 and not m.setName then unresolved=true end
    m.unknownEffects=unresolved
end

A.enchantEffectDomains={
    [3604]={states={{},{haste=340}},duration=12,cooldown=60,text="Hyperspeed Accelerators",method="all-states"},
}
function A:EffectDomains(c)
    local domains={};local unresolved={};local sets={};local count={}
    for _,actual in pairs(c.actualItems or {}) do
        local m=actual.item.meta
        if m.setName then count[m.setName]=(count[m.setName] or 0)+1;sets[m.setName]=m.setRules end
    end
    local function add(effect,source) domains[#domains+1]={states=effect.states,source=source,description=effect.text} end
    for slot,actual in pairs(c.actualItems or {}) do
        local m=actual.item.meta
        for _,effect in ipairs(m.effectBounds or {}) do add(effect,slot) end
        for _,effect in ipairs(m.effects or {}) do add({states=effect.states or {{},effect.s},text=effect.key},slot) end
        local enhancement=self.enchantEffectDomains[actual.item.enchant]
        if enhancement then add(enhancement,tostring(slot).." enchant") end
        if m.unknownEffects then unresolved[#unresolved+1]={slot=slot,kind=m.inv==28 and 'relic' or 'proc'} end
    end
    for name,rules in pairs(sets) do
        for _,rule in ipairs(rules or {}) do if count[name]>=rule.pieces then
            if rule.effect then add(rule.effect,name)
            else unresolved[#unresolved+1]={slot=name,kind='set',text=rule.text} end
        end end
    end
    return domains,unresolved
end

function A:AnalyzeEffectChange(before,after,p,c,slot,enchant)
    local domains,unresolved=self:EffectDomains(c)
    if #unresolved>0 or c.unknownEffects then return {valid=false,reason='unresolved',sources=unresolved} end
    local states=1
    for _,d in ipairs(domains) do
        states=states*#d.states
        if states>256 then return {valid=false,reason='state-limit',states=states} end
    end
    if slot and enchant and c.actualItems[slot] and enchant~=c.actualItems[slot].item.enchant then
        local old=self.enchantEffectDomains[c.actualItems[slot].item.enchant]
        local new=self.enchantEffectDomains[enchant]
        -- Different enchant activations are independent axes. The robust test
        -- includes old-active/new-inactive, preventing fictitious free swaps.
        if old or new then
            for i=#domains,1,-1 do if domains[i].source==tostring(slot).." enchant" then table.remove(domains,i) end end
            if old then domains[#domains+1]={states=old.states,side="before"} end
            if new then domains[#domains+1]={states=new.states,side="after"} end
        end
    end
    -- Live health/avoidance/rating calibration can already contain a proc.
    -- Without an aura identity we cannot subtract an assumed active amount.
    -- Include signed deltas around that baseline, covering both possibilities.
    if c.own and (c.liveHealth or c.liveRatings) then
        for _,domain in ipairs(domains) do if domain.side~="after" then
            local expanded={};for _,buff in ipairs(domain.states) do expanded[#expanded+1]=buff end
            for _,buff in ipairs(domain.states) do if next(buff) then
                local negative={};for stat,value in pairs(buff) do negative[stat]=-value end
                expanded[#expanded+1]=negative
            end end
            domain.states=expanded
        end end
    end
    states=1;for _,domain in ipairs(domains) do states=states*#domain.states end
    if states>256 then return {valid=false,reason="state-limit",states=states} end
    local context=self:EmptyEffectContext(c)
    local worst,best=math.huge,-math.huge
    local beforeCrit,afterCrit=0,0
    local evaluated=0
    local function visit(index,old,new)
        local domain=domains[index]
        if domain then
            for _,buff in ipairs(domain.states) do
                local a,b=self.CopyStats(old),self.CopyStats(new)
                if domain.side~="after" then self:AddStats(a,buff) end
                if domain.side~="before" then self:AddStats(b,buff) end
                visit(index+1,a,b)
            end
        else
            local delta=self:Utility(new,p,context)-self:Utility(old,p,context)
            worst=math.min(worst,delta);best=math.max(best,delta);evaluated=evaluated+1
            if p.role=='TANK' and c.level==80 then
                local a,b=self:TankMetrics(old,p,context),self:TankMetrics(new,p,context)
                beforeCrit=math.max(beforeCrit,a.crit);afterCrit=math.max(afterCrit,b.crit)
                -- Improving average value may never buy new boss-crit exposure.
                if b.crit>a.crit+0.000001 then worst=-math.huge end
            end
        end
    end
    visit(1,before,after)
    local valid=worst>=-0.000001 and best>0.000001
    return {valid=valid,reason=valid and 'dominates' or 'state-dependent',
        minGain=worst,maxGain=best,states=evaluated,effects=#domains,method='state-dominance',
        oldWorstCrit=beforeCrit,newWorstCrit=afterCrit}
end
