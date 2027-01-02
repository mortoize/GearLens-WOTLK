local _,A=...
-- Lua Lab opt-in only. Never pass a link, note, unit or character key.
local function gearMeter()
    local m=rawget(_G,"MortoizeLabMeter")
    if type(m)=="table" and rawget(m,"version")==1 and rawget(m,"gear")==true
        and type(rawget(m,"Count"))=="function" then return m end
end
local function gearCount(m,key,n)
    if m then pcall(rawget(m,"Count"),m,"GLS",key,n or 1) end
end

local function gearStart(m)
    if m and type(rawget(m,"Start"))=="function" and type(rawget(m,"Finish"))=="function" then
        local ok,token=pcall(rawget(m,"Start"),m,"GLS","tooltip")
        if ok then return token end
    end
end
local function gearFinish(m,token)
    if token then pcall(rawget(m,"Finish"),m,"GLS","tooltip",token) end
end

-- A visible native tooltip is never held up by a complete outfit search.
-- UI jobs resume within a small frame budget; published results still use the
-- same stat/gem/enchant calculation and normal bounded result caches.
local queue={};local current;local epoch=0
local frame=CreateFrame('Frame');A.tooltipWorkFrame=frame
A.tooltipWorkStats={queued=0,canceled=0,yields=0,completed=0,maxQueue=0,maxSliceMS=0}
local originals={};A.tooltipWorkOriginals=originals
local views=setmetatable({},{__mode="k"})
local setBlock=A.SetBlock
local function enabled() return type(debugprofilestop)=='function' end
local function link(t) if t and t.GetItem then local _,value=t:GetItem();return value end;return nil end
-- Data work belongs to an input snapshot, never to modifier keys or UI visibility.
local function dataJob(kind) return kind=='AdviceContext' or kind=='WarmScores' end
local function identity(owner,kind,ignoreSlot)
    if dataJob(kind) then return kind..':'..tostring(owner) end
    if kind=='DrawComparison' then
        local state=owner and owner.gearLensCompare
        if not state then return 'no comparison' end
        local parent=state.parent
        return table.concat({kind,tostring(state.link),tostring(state.index),tostring(owner.gearLensInventorySlot),
            state.titles or '',tostring(owner.gearLensInspectComparison and owner.gearLensContext),
            tostring(link(owner)),tostring(parent),tostring(parent and parent:GetOwner()),
            identity(parent,'DrawMain'),tostring(IsShiftKeyDown())},'\030')
    end
    local unit=owner and owner.gearLensUnit
    if owner and owner.GetOwner and not unit then
        local parent=owner:GetOwner()
        for i=1,5 do
            if not parent then break end
            if parent==CharacterFrame then unit='player';break end
            if parent==InspectFrame then unit=parent.unit;break end
            unit=parent.unit or parent.unitID
            if unit then break end
            parent=parent.GetParent and parent:GetParent()
        end
    end
    local modifier=(kind=='RefreshAlt' or kind=='DrawComparison') and
        (tostring(IsAltKeyDown and IsAltKeyDown())..tostring(IsShiftKeyDown and IsShiftKeyDown())) or ''
    local inspectRevision=unit and unit~='player' and A.inspectRenderRevision or 0
    return table.concat({kind,tostring(link(owner)),tostring(unit),tostring(unit and UnitGUID and UnitGUID(unit)),tostring(A.context),inspectRevision,modifier},':')
end
local function valid(job)
    if job.cancelled or job.epoch~=epoch then return false end
    if not dataJob(job.kind) and job.owner and job.owner.IsShown and not job.owner:IsShown() then return false end
    return job.validation==identity(job.owner,job.kind,true)
end
function A:TooltipWorkYield()
    local batch=self.comparisonBatch
    if batch and coroutine.running()==batch.thread and debugprofilestop and debugprofilestop()>=batch.deadline then
        coroutine.yield()
        return
    end
    if current and coroutine.running()==current.thread and debugprofilestop()>=current.deadline then
        local drawing,score,updating=self.drawing,self.scoreDrawing,self.updatingVisible
        self.drawing=false;self.scoreDrawing=false;self.updatingVisible=false
        self.tooltipWorkStats.yields=self.tooltipWorkStats.yields+1
        coroutine.yield()
        self.drawing=drawing;self.scoreDrawing=score;self.updatingVisible=updating
    end
end
-- Consumer-owned batches use the same evaluator with their own protected
-- coroutine boundary. No yield crosses pcall and no tooltip job is impersonated.
function A:CreateComparisonBatch(context,profile)
    return {context=context,profile=profile,baselineCache={}}
end
function A:CompareInBatch(batch,candidate,baseline,slot)
    local parent=coroutine.running()
    local thread=coroutine.create(function()return self:Compare(candidate,baseline,slot,batch.profile,batch.context,true)end)
    while true do
        batch.thread=thread;batch.deadline=(debugprofilestop and debugprofilestop() or 0)+1
        self.comparisonBatch=batch
        local ok,result,reason=coroutine.resume(thread)
        self.comparisonBatch=nil
        if not ok then batch.thread=nil;batch.failed=true;return nil,tostring(result) end
        if coroutine.status(thread)=="dead" then batch.thread=nil;return result,reason end
        if parent then coroutine.yield() end
    end
end
local function discard(index) table.remove(queue,index) end
local function removeJob(job)
    for i=#queue,1,-1 do if queue[i]==job then discard(i);return end end
end
-- Only the resumed worker can consume this one-entry cache. A caller
-- outside that coroutine (including other jobs) always reads live data.
function A:TooltipEnchantLevel(link)
    local job=current
    if not job or coroutine.running()~=job.thread then return select(4,GetItemInfo(link)) end
    if job.meter then job.requests=job.requests+1 end
    if link and job.levelLink==link then return job.level end
    if job.meter then job.reads=job.reads+1 end
    local _,_,_,level=GetItemInfo(link)
    if link and type(level)=="number" then job.levelLink,job.level=link,level end
    return level
end
local function update()
    local start=debugprofilestop();local deadline=start+2
    while #queue>0 do
        local job=queue[1]
        if not valid(job) then A.tooltipWorkStats.canceled=A.tooltipWorkStats.canceled+1;discard(1)
        else
            local meter=gearMeter()
            local token=gearStart(meter)
            job.meter=meter
            if meter then job.requests,job.reads=0,0 end
            current=job;job.deadline=deadline
            local ok,err=coroutine.resume(job.thread)
            current=nil
            job.levelLink,job.level,job.meter=nil,nil,nil
            if meter then
                gearFinish(meter,token)
                gearCount(meter,"request",job.requests)
                gearCount(meter,"read",job.reads)
                gearCount(meter,"hit",job.requests-job.reads)
            end
            if not ok then
                A.drawing=false;A.scoreDrawing=false;A.updatingVisible=false
                removeJob(job);A.lastTooltipWorkError=err
                if geterrorhandler then geterrorhandler()(err) end
            elseif coroutine.status(job.thread)=='dead' then
                removeJob(job);A.tooltipWorkStats.completed=A.tooltipWorkStats.completed+1
            else break end
        end
        if debugprofilestop()>=deadline then break end
    end
    A.tooltipWorkStats.maxSliceMS=math.max(A.tooltipWorkStats.maxSliceMS,debugprofilestop()-start)
    if #queue==0 then frame:SetScript('OnUpdate',nil) end
end
local function viewKey(owner)
    local slot=owner and owner.gearLensWornSlot
    local parent=owner and owner.GetOwner and owner:GetOwner()
    if not slot and parent and parent.GetID then local id=parent:GetID();if id and id>=1 and id<=18 then slot=id end end
    local settings=A:Settings();local quality={}
    for i=0,7 do quality[#quality+1]=tostring(settings.qualities and settings.qualities[i]) end
    return identity(owner,'DrawMain',true)..':'..tostring(slot)..':'..tostring(A.inspectCache)..':'..
        tostring(A.inspect and A.inspect.professionRevision)..':'..tostring(settings.characterScore)..':'..table.concat(quality,',')
end
-- Keep visible renders ahead of data work. A requested inspect item gets
-- the next data slice, even if another outfit was already warming up.
local function prioritizeInspect(job)
    if job.kind~="AdviceContext" or not job.owner.adviceFocusSlot then return end
    for i,other in ipairs(queue) do
        if other==job then return end
        if dataJob(other.kind) then
            removeJob(job);table.insert(queue,i,job);return
        end
    end
end
local function request(kind,owner,fn,...)
    if not enabled() then return fn(A,owner,...) end
    if current and coroutine.running()==current.thread and current.owner==owner and current.kind==kind and valid(current) then
        return fn(A,owner,...)
    end
    if owner and owner.IsShown and not owner:IsShown() then return end
    local key=identity(owner,kind)
    if kind=='DrawComparison' and IsShiftKeyDown() and owner.gearLensCompare then
        local view=views[owner]
        if view and view.key==key and view.contextKey==viewKey(owner.gearLensCompare.parent) then
            owner.gearLensCompare.ready=true
            setBlock(A,owner,view.lines)
            return
        end
    end
    if kind=='DrawMain' and views[owner] and views[owner].key==viewKey(owner) then
        -- Native ClearLines can run every tooltip refresh. Restore known rows in
        -- this event; still queue a fresh view so newly completed advice appears.
        local wasDrawing=A.drawing;A.drawing=true
        setBlock(A,owner,views[owner].lines)
        owner.gearLensLink=link(owner);owner.gearLensContext=views[owner].context
        A.drawing=wasDrawing
    end
    for i=#queue,1,-1 do
        local job=queue[i]
        if job.owner==owner and job.kind==kind then
            if job.key==key and valid(job) then prioritizeInspect(job);return end
            job.cancelled=true
            if job~=current then discard(i) end
        end
    end
    while #queue>=16 do
        local index=queue[1]==current and 2 or 1
        queue[index].cancelled=true;discard(index)
    end
    local args={...}
    local job={kind=kind,owner=owner,key=key,validation=identity(owner,kind,true),epoch=epoch}
    job.thread=coroutine.create(function() fn(A,owner,unpack(args)) end)
    local urgent=kind=='DrawMain' or kind=='DrawComparison' or kind=='RefreshAlt'
    if urgent and #queue>0 then table.insert(queue,1,job)
    else queue[#queue+1]=job;prioritizeInspect(job) end
    gearCount(gearMeter(),"queued")
    A.tooltipWorkStats.queued=A.tooltipWorkStats.queued+1
    A.tooltipWorkStats.maxQueue=math.max(A.tooltipWorkStats.maxQueue,#queue)
    frame:SetScript('OnUpdate',update)
end
function A:CancelTooltipWork()
    views=setmetatable({},{__mode="k"})
    epoch=epoch+1
    for _,job in ipairs(queue) do job.cancelled=true end
    queue={};frame:SetScript('OnUpdate',nil)
end
function A:TooltipWorkPending() return #queue end
function A:SetBlock(t,lines,skip)
    if current and not valid(current) then return end
    if current and current.kind=='DrawMain' and current.owner==t then
        views[t]={key=viewKey(t),lines=lines,context=t.gearLensContext}
    elseif current and current.kind=='DrawComparison' and current.owner==t then
        local state=t.gearLensCompare
        if state and state.ready and IsShiftKeyDown() then
            views[t]={key=current.validation,contextKey=viewKey(state.parent),lines=lines}
        end
    end
    return setBlock(self,t,lines,skip)
end
for _,name in ipairs({'DrawMain','DrawComparison','RefreshAlt','ShowAdviceTooltip'}) do
    local kind=name;local original=A[name];originals[name]=original
    A[name]=function(self,owner,...) return request(kind,owner,original,...) end
end
local function nextAdviceSlot(c)
    local focus=c.adviceFocusSlot
    if focus and c.adviceWanted[focus] then return focus end
    for slot=1,18 do
        if c.adviceWanted[slot] then return slot end
    end
end

function A:QueueContextAdvice(c,wanted,focus)
    local pending=c.adviceWanted or {}
    c.adviceWanted=pending
    local cache=c==self.context and self.advice or c.advice
    for slot=(c.inspected and wanted) or 1,wanted or 18 do
        if not cache or cache[slot]==nil then pending[slot]=true end
    end
    if focus then c.adviceFocusSlot=wanted end
    request('AdviceContext',c,function()
        local slot=nextAdviceSlot(c)
        while slot do
            self:EnsureSlotAdvice(slot,c,c.inspected)
            pending[slot]=nil
            if slot==c.adviceFocusSlot then c.adviceFocusSlot=nil end
            for tip,required in pairs(c.adviceWaiters or {}) do if required==slot then
                c.adviceWaiters[tip]=nil
                if tip.IsShown and tip:IsShown() and tip.gearLensContext==c then self:DrawMain(tip)
                elseif GameTooltip:IsShown() and GameTooltip:GetOwner()==tip then self:ShowAdviceTooltip(tip) end
            end end
            self:TooltipWorkYield()
            slot=nextAdviceSlot(c)
        end
        c.adviceFocusSlot=nil
        if c==self.context and (c.adviceNext or 1)>18 then self.advicePending=false;self:UpdateAdviceSummary() end
        if self.panel and self.panel:IsShown() and self.panelDetails and self.panelDetails.context==c then self.panelDetails.rows=self:PanelAdvice(c);self:RefreshPanel() end
    end)
end

function A:CachedSlotAdvice(slot,c,owner)
    if c.capAdviceKey and self.CapAdviceKey and c.capAdviceKey~=self:CapAdviceKey(c) then
        if c==self.context then self.advice={} else c.advice={} end
        c.capAdviceKey=nil;c.capAdviceStatus=nil;c.capAdviceFinal=nil
    end
    local focus=c.inspected and owner and owner.gearLensContext==c
    if not enabled() then return self:EnsureSlotAdvice(slot,c,focus) end
    local cache=c==self.context and self.advice or c.advice
    if cache and cache[slot]~=nil then return cache[slot] or nil end
    if not self:AdviceAvailable(c) then return end
    if owner then
        c.adviceWaiters=c.adviceWaiters or {}
        c.adviceWaiters[owner]=focus and slot or math.max(c.adviceWaiters[owner] or 0,slot)
    end
    self:QueueContextAdvice(c,slot,focus)
    return nil,true
end
-- Only input data participates: derived plans, caches, revisions and source timestamps do not.
local function encode(value)
    local kind=type(value)
    if kind=='number' then return string.format('%.6f',value) end
    if kind~='table' then return kind..':'..tostring(value) end
    local keys={};for k,v in pairs(value) do if type(v)~='function' then keys[#keys+1]=k end end
    table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
    local rows={};for _,k in ipairs(keys) do rows[#rows+1]=encode(k)..'='..encode(value[k]) end
    return '{'..table.concat(rows,';')..'}'
end
-- The ranking consumer compares this same read-only input view structurally;
-- existing advice/tooltip callers retain their exact encoded key.
function A:ContextInputData(c)
    if not c then return end
    local input={}
    for k,v in pairs(c) do
        if type(v)~='table' and type(v)~='function' and k~='revision' and k~='stamp' and
            k~='unit' and k~='name' and k~='fromGuildCache' and k~='professionRevision' and
            not k:lower():find('advice',1,true) then input[k]=v end
    end
    for _,k in ipairs({'totals','talents','skills','equipped','colors','gemCounts'}) do input[k]=c[k] end
    input.items={}
    for slot,actual in pairs(c.actualItems or {}) do
        local item=actual.item
        input.items[slot]={gems=actual.gems,s=actual.s,unknown=actual.unknown,professionUnknown=actual.professionUnknown,
            id=item.id,enchant=item.enchant,meta=item.meta}
    end
    input.settings=self:Settings().advice
    input.modelSettings=self:Settings().model
    return input
end
function A:ContextInputKey(c)
    local input=self:ContextInputData(c)
    return input and encode(input) or ''
end
local retained,lastKey
local refresh=A.RefreshContext
function A:RefreshContext()
    local cache,queue,nextPlan=self.planCache,self.planQueue,self.planNext
    refresh(self)
    if self.context==retained and self.retainedAdviceContext then
        self.planCache,self.planQueue,self.planNext=cache,queue,nextPlan
    end
end
local inspectContext=A.InspectContext
function A:InspectContext(unit)
    local previous=self.inspectCache
    local c=inspectContext(self,unit)
    if c and previous and c~=previous and c.guid==previous.guid and
        self:ContextInputKey(c)==self:ContextInputKey(previous) then
        previous.sourceRecord=c.sourceRecord;previous.unit=unit
        previous.fromGuildCache=c.fromGuildCache;previous.professionRevision=c.professionRevision
        self.inspectCache=previous;return previous
    end
    return c
end
local schedule=A.ScheduleAdvice
function A:ScheduleAdvice()
    local key=self:ContextInputKey(self.context)
    self.retainedAdviceContext=retained and key==lastKey and self:ContextInputKey(retained)==lastKey
    if self.retainedAdviceContext then self.context=retained;return end
    retained,lastKey=self.context,key
    self:CancelTooltipWork()
    schedule(self)
    if enabled() and self.context then
        local c=self.context;local p=self.byID[c.activeProfile]
        if p then request('WarmScores',c,function()
            for slot=1,18 do
                if self.context~=c then return end
                local actual=c.actualItems[slot]
                if actual then self:Score(actual.item,p,c) end
                self:TooltipWorkYield()
            end
        end) end
    end
end
local start=A.StartAdvice;originals.StartAdvice=start
function A:StartAdvice()
    if not enabled() then return start(self) end
    if not self:AdviceAvailable() or not self.advicePending then self:UpdateAdviceSummary();return end
    self:QueueContextAdvice(self.context)
end
