local _, A = ...
local E = ElvUI and ElvUI[1]
if not E then return end
local M = E:NewModule("GearLens")
E.GearLens = A
local format, abs = string.format, math.abs
local MAIN = {"GameTooltip", "ItemRefTooltip", "MerfinAtlasLootTooltip", "AtlasLootTooltip"}
local COMPARE = {"ShoppingTooltip1", "ShoppingTooltip2", "ShoppingTooltip3", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2"}
local MAIN_SET, COMPARE_SET = {}, {}
local grey, white = "|cff888888", "|cffe0e0e0"
local function shown(t) return t and t:IsShown() end
local function hex(class)
    local c = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS or {})[class]
    if not c then return "|cffcccccc" end
    return format("|cff%02x%02x%02x", c.r*255, c.g*255, c.b*255)
end
local function clean(s) return s and s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
local function sameLink(x,y)
    if not x or not y then return false end
    return (x:match("item:([^|]+)") or x)==(y:match("item:([^|]+)") or y)
end
local function left(t,i) return _G[t:GetName().."TextLeft"..i] end
local function font(region)
    if region and GameTooltipText then region:SetFont(GameTooltipText:GetFont()) end
end

-- Only our own rows are updated. Other addons' tooltip content is preserved.
function A:SetBlock(t, lines, skipShow)
    local slots={}
    for i=1,t:NumLines() do
        local l=left(t,i);local r=_G[t:GetName().."TextRight"..i]
        if l and l.gearLensOwner==self and l:GetText()==l.gearLensText and
            (r and r:GetText() or nil)==l.gearLensRight then slots[#slots+1]=i end
    end
    while #slots<#lines do
        local line=lines[#slots+1]
        local label=type(line)=="table" and line.left or line
        local value=type(line)=="table" and line.right
        t:AddDoubleLine(label or " ",value or " ",0.8,0.8,0.8,0.8,0.8,0.8)
        slots[#slots+1]=t:NumLines()
    end
    local b={slots=slots,start=slots[1],count=#slots};t.gearLensBlock=b
    for i,index in ipairs(slots) do
        local line=lines[i]
        local l=type(line)=="table" and line.left or line
        local r=type(line)=="table" and line.right or nil
        local region=left(t,index)
        if region then
            region:SetText(l);font(region)
            region.gearLensOwner=self;region.gearLensText=l;region.gearLensRight=r
            if l and l~="" then region:Show() else region:Hide() end
        end
        region=_G[t:GetName().."TextRight"..index]
        if region then
            region:SetText(r);font(region)
            if r and r~="" then region:Show() else region:Hide() end
        end
    end
    if not skipShow and shown(t) then t:Show() end
end

function A:HideBlock(t)
    local b=t.gearLensBlock
    if not b then return end
    for _,index in ipairs(b.slots or {}) do
        local r=left(t,index)
        if r and r.gearLensOwner==self and r:GetText()==r.gearLensText then
            r:SetText(nil);r.gearLensText=nil;r.gearLensRight=nil;r:Hide()
            r=_G[t:GetName().."TextRight"..index];if r then r:SetText(nil);r:Hide() end
        end
    end
end

local professionSpell = {[1]=2259,[2]=2018,[3]=7411,[4]=4036,[5]=2366,[6]=45357,
    [7]=25229,[8]=2108,[9]=2575,[10]=8613,[11]=3908}
function A:RefreshContext()
    local _,class=UnitClass("player")
    local faction=UnitFactionGroup("player")
    local c={own=true,class=class,level=UnitLevel("player"),faction=faction=="Horde" and 1 or faction=="Alliance" and 2 or 0,
        skills={},equipped={},titansGrip=false}
    for slot=1,18 do c.equipped[slot]=GetInventoryItemLink("player",slot) end
    local names={}
    for id,spell in pairs(professionSpell) do local name=GetSpellInfo(spell);if name then names[name]=id end end
    if GetNumSkillLines and GetSkillLineInfo then
        for i=1,GetNumSkillLines() do
            local name,header,_,rank=GetSkillLineInfo(i)
            if not header and names[name] then c.skills[names[name]]=rank end
        end
    end
    if class=="WARRIOR" and GetNumTalents and GetTalentInfo then
        for i=1,GetNumTalents(2) do
            local _,_,row,column,rank=GetTalentInfo(2,i)
            if row==11 and column==2 and rank and rank>0 then c.titansGrip=true;break end
        end
    end
    self:CompleteContext(c)
    self.context=c
    if self.ScheduleAdvice then self:ScheduleAdvice() end
    if self.ScheduleRawAdviceRead then self:ScheduleRawAdviceRead(self.context) end
end

local function badge(item,p)
    local claim=A:Claim(item,p)
    if not claim then return "" end
    local color=claim[1]==1 and "|cffd7b56d" or claim[1]==3 and "|cff76b8e7" or "|cffb2a4d8"
    return " "..color..(A.rankLabels[claim[1]] or A.L("Alternatíva")).."*|r"
end
function A:DrawMain(t)
    if self.drawing then return end
    local _,link=t:GetItem()
    if not link and t.gearLensScoreGUID then return end
    if link and t.gearLensScoreGUID then self:EndScoreUnit(t) end
    local item=self:Item(link)
    if link and not item then
        if not t.gearLensItemPending or t.gearLensItemPending.link~=link then
            t.gearLensItemPending={link=link,attempts=0}
        end
        self:ScheduleRetry(t)
    elseif item and t.gearLensItemPending then
        t.gearLensItemPending=nil
        self:RefreshContext();self.inspectCache=nil;self.panelDetails=nil
    end
    if not item or not self:IsQualityEnabled(item) then
        self:HideBlock(t);t.gearLensLink=nil
        if self.card.gearLensParent==t then self.card:Hide();self.card.gearLensParent=nil end
        return -- Native tooltip stays intact for unknown or filtered equipment.
    end
    self.drawing=true
    local lines={}
    local gs=self:LegacyItemScore(link)
    if gs then lines[#lines+1]=grey.."GS "..gs.."|r" end
    local c=self:TooltipContext(t);t.gearLensContext=c
    if c and c.inspected and c.unknownEnhancements then
        local retry=t.gearLensInspectRetry
        if not retry or retry.link~=link or retry.guid~=c.guid then
            t.gearLensInspectRetry={link=link,guid=c.guid,attempts=0}
        end
        self:ScheduleRetry(t)
    else t.gearLensInspectRetry=nil end
    if not c then lines[1]=grey.."Inspect adat nem elérhető|r"
    else
        if c.inspected then
            local state=c.talentsUnknown and (c.sourceRecord and " · nincs kiosztott talent" or " · talentadat betöltés...") or
                c.fromGuildCache and " · C (Cached)" or " · U"
            lines[#lines+1]=grey.."Inspect: "..c.name..state.."|r"
        end
        local profiles={}
        local active=self.byID[c.activeProfile]
        if active and active.class==c.class then profiles[#profiles+1]=active end
        for _,p in ipairs(self.byClass[c.class] or {}) do
            if p~=active then profiles[#profiles+1]=p end
        end
        local equipment=self:AdviceEquipment(c)
        for _,p in ipairs(profiles) do
            local score=self:Score(item,p,c)
            if score then
                local gls=self:Settings().characterScore and self:ItemGLS(item,p,equipment,t.gearLensWornSlot)
                lines[#lines+1]={left=hex(p.class)..self:ClassName(p.class).." / "..p.short.."|r",
                    right=white.."Stat "..((c.inspected or item.meta.native) and "~" or "")..format("%.1f",score)..
                        (gls and ("  ·  GLS "..((equipment~=c or c.estimatedEffects or c.unknownEffects or item.meta.unknownEffects or #(item.meta.effectBounds or {})>0) and "~" or "")..gls) or "")..((item.meta.unknownEffects or c.unknownEffects or #(item.meta.effectBounds or {})>0) and " ?" or "").."|r"..badge(item,p)}
            end
        end
        if self.ItemAdviceLines then
            for _,line in ipairs(self:ItemAdviceLines(item,t.gearLensWornSlot,c,t)) do lines[#lines+1]=line end
        end
        if c.inspected and c.unknownEnhancements then lines[#lines+1]=grey.."Inspect: hiányos tárgy/gem adat|r" end

    end
    if #lines>0 then
        self:SetBlock(t,lines)
    end
    t.gearLensLink=link
    self.drawing=false
    if shown(t) and not self.updatingVisible then
        -- A native compare probe may run before SetInventoryItem supplies the
        -- inspect unit/slot, or before a hidden parent receives OnShow.
        if IsShiftKeyDown() and c and c.inspected then self:ShowInspectComparison(t) end
        self:RefreshAlt(t)
    end
end

local function sameCardLines(previous,lines)
    if not previous or #previous~=#lines then return false end
    for i,line in ipairs(lines) do
        local old=previous[i]
        if #old~=#line then return false end
        for j,value in ipairs(line) do
            if old[j]~=value then return false end
        end
    end
    return true
end

function A:RefreshAlt(t)
    local card=self.card
    if not card then return end
    local settings=self:Settings().details
    local _,nativeLink=t:GetItem()
    if not settings.enabled or not shown(t) or not IsAltKeyDown() or not nativeLink then
        if card.gearLensParent==t then card:Hide();card.gearLensParent=nil end
        return
    end
    local item=self:Item(nativeLink)
    if not item or not self:IsQualityEnabled(item) then
        if card.gearLensParent==t then card:Hide();card.gearLensParent=nil end
        return
    end
    local reference={own=false,level=80,skills={},equipped={},modelEnabled=true}
    local rows=self:ClassRows(item,reference,settings)
    -- A classified selected spec gets its own normal row, even in best-per-class mode.
    if settings.mode=="best" and settings.showBadges then
        local seen,classes={},{}
        for _,r in ipairs(rows) do seen[r.p.id]=true;classes[r.class]=true end
        for class in pairs(classes) do
            for index,p in ipairs(self.byClass[class]) do
                if not seen[p.id] and settings.specs[p.id]~=false and self:Claim(item,p) then
                    local score=self:Score(item,p,reference)
                    if score and score>0 then rows[#rows+1]={class=class,p=p,score=score,fit=self:Usefulness(item,p,score),index=index} end
                end
            end
        end
        self:SortClassRows(rows)
    end
    -- ClassRows and badge scoring can yield. Build a complete view in Lua
    -- before touching the visible tooltip, including the latest group result.
    local lines={}
    local function addLine(...) lines[#lines+1]={...} end
    if self.group and self.GroupRanking then
        local rank=self:GroupRanking(item)
        addLine("Party / Raid · upgrade",rank.pending and A.L("Számítás...") or A.L("Becsült csere"),A.uiColors.gold[1],A.uiColors.gold[2],A.uiColors.gold[3],0.65,0.65,0.65)
        local first=((rank.page or 1)-1)*10+1
        for index,r in ipairs(rank.rows) do if not rank.pending and index>=first and index<first+10 then
            local value=r.pct and format("~+%.1f%%",r.pct) or "> üres slot"
            if r.uncertain then value=value.." ?" end
            addLine(hex(r.p.class)..r.name.." / "..self:ClassName(r.p.class).." / "..r.p.short.."|r",
                self.statusText[r.state].." · "..value..(settings.showBadges and badge(item,r.p) or ""))
        end end
        if not rank.pending and #rank.rows==0 then addLine(A.L("Nincs kimutatható upgrade az értékelhető tagoknál."),0.65,0.65,0.65) end
        if #rank.rows>10 then addLine("Tagok: "..first.."–"..math.min(first+9,#rank.rows).." / "..#rank.rows.." · egérgörgő",0.65,0.65,0.65) end
        if rank.missing>0 then addLine("M · "..rank.missing.." tag adata még hiányzik.",0.9,0.5,0.4) end
        addLine(" ")
    end
    addLine("Class / Spec",settings.showScores and A.L("Hasznosság") or " ",0.65,0.65,0.65,0.65,0.65,0.65)
    for _,r in ipairs(rows) do
        local value=(settings.showScores and format("%.1f%%",100*r.fit) or "")..
            (settings.showBadges and badge(item,r.p) or "")
        addLine(hex(r.class)..self:ClassName(r.class).." / "..r.p.short.."|r",value,0.8,0.8,0.8,0.8,0.8,0.8)
    end
    if #rows==0 then addLine(A.L("Nincs kiválasztott, használható profil."),0.6,0.6,0.6) end
    if settings.showLegend and settings.showBadges then
        addLine("* A forráslista feltételeivel.",0.5,0.5,0.5)
    end
    local _,visibleLink=t:GetItem()
    if not shown(t) or not IsAltKeyDown() or not sameLink(visibleLink,item.link) then return end
    local newOwner=card.gearLensParent~=t
    -- A native tooltip is hidden/re-owned during an ordinary item refresh.
    -- Its window is only our positioning anchor; UIParent owns our display.
    if card:GetOwner()~=UIParent then card:SetOwner(UIParent,"ANCHOR_NONE") end
    card.gearLensParent=t
    if newOwner or not shown(card) or not sameCardLines(card.gearLensLines,lines) then
        self:StyleCard()
        card:ClearLines()
        for i,line in ipairs(lines) do
            if type(line[2])=="string" then card:AddDoubleLine(unpack(line))
            else card:AddLine(unpack(line)) end
            font(left(card,i));font(_G[card:GetName().."TextRight"..i])
        end
        card.gearLensLines=lines
        card:Show()
    end
    local scrollable=self.groupRank and #self.groupRank.rows>10 or false
    if card.EnableMouseWheel and card.gearLensScrollable~=scrollable then
        card:EnableMouseWheel(scrollable)
        card.gearLensScrollable=scrollable
    end
    self:PlaceDetailTooltip(card,t,6)
end

function A:StyleCard()
    self:StyleTooltip(self.card)
end

function A:CandidateSlots(item,c)
    c=c or self.context
    local slots={}
    for _,slot in ipairs(self.slotIDs[self.invLocations[item.meta.inv]] or {}) do slots[#slots+1]=slot end
    if item.meta.inv==17 and c.titansGrip then slots[#slots+1]=17 end
    -- A native 2H comparison may also show the displaced offhand.
    if item.meta.inv==17 and not c.titansGrip and c.equipped[17] then slots[#slots+1]=17 end
    return slots
end

-- Native comparison tooltips do not reliably expose the worn link in 3.3.5.
-- Prefer a known inventory slot; otherwise resolve the visible item title.
function A:ResolveBaseline(t,candidate,c)
    c=c or self.context
    local slots=self:CandidateSlots(candidate,c)
    local slot=t.gearLensInventorySlot
    if slot then
        for _,s in ipairs(slots) do if s==slot and c.equipped[s] then return self:Item(c.equipped[s]),s end end
    end
    local titles={}
    for i=1,math.min(4,t:NumLines()) do local r=left(t,i);if r then titles[clean(r:GetText()) or ""]=true end end
    local possible={}
    for _,s in ipairs(slots) do
        local link=c.equipped[s]
        local name=link and GetItemInfo(link)
        if not name and link then name=link:match("%[([^%]]+)%]") end
        if name and titles[name] then possible[#possible+1]={link=link,slot=s} end
    end
    if #possible==1 then return self:Item(possible[1].link),possible[1].slot end
    if #possible>1 then
        local _,native=t:GetItem()
        -- Some clients expose a full baseline link; the candidate link is not evidence.
        if native and not sameLink(native,candidate.link) then
            for _,v in ipairs(possible) do if sameLink(v.link,native) then return self:Item(v.link),v.slot end end
        end
        local allSame=true
        for i=2,#possible do if not sameLink(possible[1].link,possible[i].link) then allSame=false end end
        if allSame then return self:Item(possible[1].link),possible[1].slot end
        return nil,nil,"Azonos nevű tárgyváltozatok: nincs biztos összevetés"
    end
    return nil,nil,"A viselt tárgy adata még nem azonosítható"
end

local function deltaText(r)
    if r.reason=="def" then return "|cffd77f7f< def|r" end
    if r.status=="equal" then return white.."=|r" end
    if r.uncertain then
        return "|cffc6ad79? "..(r.pct and format("%+.1f%%",r.pct) or format("%+.1f",r.delta)).." · "..r.reason.."|r"
    end
    local color=r.status=="upgrade" and "|cff70c98a" or "|cffd77f7f"
    local value=r.pct and format("%+.1f%%",r.pct) or format("%+.1f pont",r.delta)
    return color..(r.status=="upgrade" and "> " or "< ")..value.."|r"
end

function A:DrawComparison(t)
    if self.drawing then return end
    if not IsShiftKeyDown() then self:HideBlock(t);return end
    local state=t.gearLensCompare
    if not state then return end
    state.attempts=(state.attempts or 0)+1
    local candidate=self:Item(state.link)
    if not candidate then return end
    if not self:IsQualityEnabled(candidate) then state.ready=true;self:HideBlock(t);return end
    local c=t.gearLensInspectComparison and t.gearLensContext or (state.parent and self:TooltipContext(state.parent) or self.context)
    if not c or c.talentsUnknown then self:SetBlock(t,{grey.."Inspect adat betöltés...|r"});return end
    local baseline,slot,err=self:ResolveBaseline(t,candidate,c)
    if not baseline then
        self:SetBlock(t,{grey.."GL · "..(err or A.L("Tárgyadat hiányzik")).."|r"})
        self:ScheduleRetry(t)
        return
    end
    state.ready=true
    if candidate.meta.inv==17 and slot==17 and not c.titansGrip then
        self:SetBlock(t,{grey.."Kétkezes csere: a főkéznél.|r"})
        return
    end
    self.drawing=true
    local lines,combined={},false
    local reason
    for _,p in ipairs(self.byClass[c.class] or {}) do
        if (not c.inspected or p.id==c.activeProfile) and self:Eligible(candidate,p,c) then
            local result,why=self:Compare(candidate,baseline,slot,p,c,false)
            if result then
                lines[#lines+1]={left=white..p.short.."|r",right=deltaText(result)}
                combined=combined or result.clearsOffhand
            else reason=why end
        end
    end
    if #lines==0 then lines={grey.."GL · "..(reason or "A saját classnak nem használható").."|r"}
    else
        table.insert(lines,1,grey..(c.inspected and ("Inspect: "..c.name.." / viselt") or combined and "Jelölt / főkéz + offhand" or "Jelölt / viselt").."|r")
    end
    self:SetBlock(t,lines)
    self.drawing=false
end

local function scaleOf(frame)
    return frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
end

local function anchorPoint(t,point,relative,otherPoint,x,y)
    if t.GetPoint then
        local old,frame,other,dx,dy=t:GetPoint(1)
        if old==point and frame==relative and other==otherPoint and dx==x and dy==y then return end
    end
    t:ClearAllPoints()
    t:SetPoint(point,relative,otherPoint,x,y)
end

local function frameRect(frame)
    if not frame or not frame.GetLeft or not frame.GetRight or not frame.GetBottom or not frame.GetTop then return end
    local l,r,b,t=frame:GetLeft(),frame:GetRight(),frame:GetBottom(),frame:GetTop()
    if not l or not r or not b or not t then return end
    local s=scaleOf(frame)
    if r<=l or t<=b then return end
    return {l=l*s,r=r*s,b=b*s,t=t*s}
end
local function pointFraction(point,low,high)
    if point:find(low,1,true) then return 0 end
    if point:find(high,1,true) then return 1 end
    return .5
end
local function intersects(a,b,gap)
    return a.l<b.r+gap and a.r>b.l-gap and a.b<b.t+gap and a.t>b.b-gap
end

-- Native comparisons can appear automatically, after Alt, and at a different
-- effective scale. Choose a free on-screen rectangle without moving them.
local function comparisonSafeAnchor(self,t,parent,gap,point,relative,other,x,y)
    if t~=self.card or not t.GetWidth or not t.GetHeight then return point,relative,other,x,y end
    local obstacles,seen={},{}
    local function add(frame)
        if frame and shown(frame) and not seen[frame] then
            seen[frame]=true
            local r=frameRect(frame)
            if r then obstacles[#obstacles+1]=r;return true end
        end
    end
    local comparisons=false
    for _,native in ipairs(parent.shoppingTooltips or {}) do if add(native) then comparisons=true end end
    if self.panel and shown(self.panel) and add(self.panel) then comparisons=true end
    if self.auditOwner then add(self.auditOwner.frame.backdrop or self.auditOwner.frame) end
    local inspect=self.inspectComparisonTip
    if inspect and inspect.gearLensParent==parent and add(inspect) then comparisons=true end
    if not comparisons then return point,relative,other,x,y end
    add(parent);add(parent.gearLensInspectPanel)
    local r=frameRect(relative)
    if not r then return point,relative,other,x,y end
    local s=scaleOf(t);local w,h=t:GetWidth()*s,t:GetHeight()*s
    local screenW=GetScreenWidth()*scaleOf(UIParent)
    local screenH=GetScreenHeight()*scaleOf(UIParent)
    if w<=0 or h<=0 or w>screenW or h>screenH then return point,relative,other,x,y end
    local space=gap*s
    local baseX=r.l+(r.r-r.l)*pointFraction(other,"LEFT","RIGHT")+x*s-w*pointFraction(point,"LEFT","RIGHT")
    local baseY=r.b+(r.t-r.b)*pointFraction(other,"BOTTOM","TOP")+y*s-h*pointFraction(point,"BOTTOM","TOP")
    baseX=math.max(0,math.min(screenW-w,baseX));baseY=math.max(0,math.min(screenH-h,baseY))
    local function free(l,b)
        local test={l=l,r=l+w,b=b,t=b+h}
        for _,obstacle in ipairs(obstacles) do if intersects(test,obstacle,space-.01) then return false end end
        return true
    end
    if free(baseX,baseY) then return point,relative,other,x,y end
    -- A free rectangle can be slid until its edge reaches the screen or an
    -- obstacle edge. Testing these finite coordinates covers those placements.
    local xs,ys={baseX,0,screenW-w},{baseY,0,screenH-h}
    for _,o in ipairs(obstacles) do
        xs[#xs+1]=o.l-w-space;xs[#xs+1]=o.r+space
        ys[#ys+1]=o.b-h-space;ys[#ys+1]=o.t+space
    end
    local bestX,bestY,bestDistance
    for _,l in ipairs(xs) do if l>=0 and l+w<=screenW then
        for _,b in ipairs(ys) do if b>=0 and b+h<=screenH and free(l,b) then
            local distance=math.abs(l-baseX)+math.abs(b-baseY)
            if not bestDistance or distance<bestDistance-.01 then bestX,bestY,bestDistance=l,b,distance end
        end end
    end end
    if bestX then return "BOTTOMLEFT",UIParent,"BOTTOMLEFT",bestX/s,bestY/s end
    return point,relative,other,x,y
end

local function inspectSlotPanel(owner)
    if not owner or not InspectFrame or not shown(InspectFrame) or not owner.GetID then return end
    local name=owner:GetName()
    if not name or not name:match("^Inspect[%w]+Slot$") then return end
    local slot=owner:GetID()
    if not slot or slot<1 or slot>19 then return end
    local ancestor=owner
    while ancestor do
        if ancestor==InspectFrame then return InspectFrame.backdrop or InspectFrame end
        ancestor=ancestor.GetParent and ancestor:GetParent()
    end
end

local function sideSpace(panel)
    local left=panel.GetLeft and panel:GetLeft()
    local right=panel.GetRight and panel:GetRight()
    if not left or not right then return end
    local scale=scaleOf(panel)
    return left*scale,GetScreenWidth()*scaleOf(UIParent)-right*scale
end

-- Blizzard anchors a shoulder tooltip to the shoulder button, inside the
-- paper doll. Keep the button as owner and set the anchor before item layout.
local function anchorInspectItem(t,owner,anchor)
    t.gearLensInspectPanel=nil
    if anchor~="ANCHOR_RIGHT" then return end
    local panel=inspectSlotPanel(owner)
    if not panel then return end
    if A.auditOwner and A.auditOwner.kind=="inspect" and A.panel and A.panel:IsShown() then panel=A.panel end
    local left,right=sideSpace(panel)
    if not left then return end
    local onRight=right>=left
    t:SetAnchorType("ANCHOR_PRESERVE",0,0)
    anchorPoint(t,onRight and "TOPLEFT" or "TOPRIGHT",panel,onRight and "TOPRIGHT" or "TOPLEFT",onRight and 6 or -6,0)
    t.gearLensInspectPanel=panel
    t.gearLensInspectSide=onRight and "RIGHT" or "LEFT"
end

-- Owned detail tips never reanchor Blizzard's ShoppingTooltip frames.
function A:PlaceDetailTooltip(t,parent,gap)
    local width=(t.GetWidth and t:GetWidth() or 300)*scaleOf(t)
    local space=gap*scaleOf(t)
    local panel=parent.gearLensInspectPanel
    local side,relative,stack
    if panel then
        -- Use the inspector edges, not the old slot tooltip coordinates.
        -- If both tooltips cannot fit side by side, use the other flank.
        local left,right=sideSpace(panel)
        if left then
            side=parent.gearLensInspectSide
            local outer=side=="RIGHT" and right or left
            local opposite=side=="RIGHT" and left or right
            local mainWidth=(parent.GetWidth and parent:GetWidth() or 0)*scaleOf(parent)
            if outer<mainWidth+6*scaleOf(parent)+width+space then
                if opposite>=width+space then
                    side=side=="RIGHT" and "LEFT" or "RIGHT"
                    relative=panel
                else
                    stack=true
                end
            end
        end
    end
    local _,parentLink=parent:GetItem()
    if not side then
        if t.gearLensAnchorParent==parent and t.gearLensAnchorLink==parentLink and not t.gearLensAnchorInspect then
            side=t.gearLensAnchorSide
        else
            local right=(parent:GetRight() or 0)*scaleOf(parent)
            side=right+width+space<GetScreenWidth()*scaleOf(UIParent) and "RIGHT" or "LEFT"
        end
    end
    t.gearLensAnchorParent=parent;t.gearLensAnchorLink=parentLink;t.gearLensAnchorSide=side;t.gearLensAnchorInspect=panel
    local onRight=side=="RIGHT"
    local point=onRight and "TOPLEFT" or "TOPRIGHT"
    relative=relative or parent
    local otherPoint=onRight and "TOPRIGHT" or "TOPLEFT"
    local x,y=onRight and gap or -gap,0
    if stack then
        local below=(parent:GetBottom() or 0)*scaleOf(parent)
        local above=GetScreenHeight()*scaleOf(UIParent)-(parent:GetTop() or 0)*scaleOf(parent)
        local down=below>=above
        local edge=onRight and "LEFT" or "RIGHT"
        point=(down and "TOP" or "BOTTOM")..edge
        otherPoint=(down and "BOTTOM" or "TOP")..edge
        x,y=0,down and -gap or gap
    elseif relative==parent and t==self.card and IsShiftKeyDown() then
        local height=0
        for _,native in ipairs(parent.shoppingTooltips or {}) do
            if shown(native) and native.GetHeight then
                local bottom=native.GetBottom and native:GetBottom()
                local top=parent.GetTop and parent:GetTop()
                local depth=bottom and top and top*scaleOf(parent)-bottom*scaleOf(native)
                height=math.max(height,(depth or ((native:GetHeight() or 0)+10)*scaleOf(native))/scaleOf(t))
            end
        end
        if height>0 then y=-height-gap end
    end
    point,relative,otherPoint,x,y=comparisonSafeAnchor(self,t,parent,gap,point,relative,otherPoint,x,y)
    anchorPoint(t,point,relative,otherPoint,x,y)
end

local function updateDetailLayout(card,elapsed)
    card.gearLensLayoutElapsed=(card.gearLensLayoutElapsed or 0)+(elapsed or 0)
    if card.gearLensLayoutElapsed<.05 then return end
    card.gearLensLayoutElapsed=0
    local parent=card.gearLensParent
    if parent and shown(parent) and IsAltKeyDown() then A:PlaceDetailTooltip(card,parent,6) end
end
function A:ShowInspectComparison(parent)
    if not parent or not shown(parent) then return end
    local tip=self.inspectComparisonTip
    if not IsShiftKeyDown() then
        if tip and tip.gearLensParent==parent then tip:Hide();tip.gearLensParent=nil end
        return
    end
    local _,link=parent:GetItem()
    local c=link and self:TooltipContext(parent)
    local slot=parent.gearLensWornSlot
    if not c or not c.inspected or not slot then return end
    local item=self:Item(link)
    if not item or not self:IsQualityEnabled(item) then
        if tip and tip.gearLensParent==parent then tip:Hide();tip.gearLensParent=nil end
        return
    end
    local owner=parent:GetOwner()
    local anchor=(owner~=UIParent and owner) or parent
    local ancestor=owner
    while ancestor do
        if ancestor==InspectFrame then anchor=ancestor;break end
        ancestor=ancestor.GetParent and ancestor:GetParent()
    end
    if not tip then
        tip=CreateFrame("GameTooltip","ElvUI_GearLensInspectComparison",UIParent,"GameTooltipTemplate")
        tip:SetClampedToScreen(true);tip:SetFrameStrata("TOOLTIP")
        if tip.EnableMouse then tip:EnableMouse(false) end
        self:StyleTooltip(tip)
        tip.gearLensInspectComparison=true
        self.inspectComparisonTip=tip;COMPARE_SET[tip]=true
    end
    local state=tip.gearLensCompare
    if shown(tip) and tip.gearLensParent==parent and tip.gearLensContext==c and
        tip.gearLensInventorySlot==slot and tip.gearLensAnchorParent==anchor and state and state.link==link then return end
    if tip:GetOwner()~=UIParent then tip:SetOwner(UIParent,"ANCHOR_NONE") end
    tip.gearLensContext=c;tip.gearLensParent=parent;tip.gearLensInventorySlot=slot
    tip.gearLensCompare={link=link,parent=parent,attempts=0}
    -- Plain text avoids the client's periodic refresh of an inventory tooltip.
    -- Anchor to the inspector, outside the native shopping tooltip layout.
    tip:ClearLines();tip.gearLensBlock=nil
    tip:AddLine(GetItemInfo(link) or link)
    if tip.gearLensAnchorParent~=anchor then
        tip:ClearAllPoints();tip:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-4)
        tip.gearLensAnchorParent=anchor
    end
    tip:Show();self:DrawComparison(tip)
end

-- No tooltip history or item-link cache is retained. Only visible tips refresh.
function A:ApplySettings()
    self:PrepareSettings()
    self:InstallGSCompatibility()
    if not self.initialized then return end
    if self.context and self.context.activeProfile~=self:ActiveProfile(self.context) then self:RefreshContext() end
    self.updatingVisible=true
    local active=shown(GameTooltip) and GameTooltip.gearLensLink and GameTooltip or self.card.gearLensParent
    for t in pairs(MAIN_SET) do
        if shown(t) then self:DrawMain(t);if not active and t.gearLensLink then active=t end end
    end
    self.updatingVisible=false
    if active then self:RefreshAlt(active) else self.card:Hide();self.card.gearLensParent=nil end
    for t in pairs(COMPARE_SET) do if shown(t) then self:DrawComparison(t) end end
    for t in pairs(MAIN_SET) do if shown(t) then self:ShowInspectComparison(t) end end
    if self.UpdateAdviceSummary then self:UpdateAdviceSummary() end
    if self.RefreshPanel then self:RefreshPanel() end
    if self.UpdateCharacterScores then self:UpdateCharacterScores() end
    if self.SyncLauncherPosition then self:SyncLauncherPosition() end
    if self.LayoutAuditWorkspace then self:LayoutAuditWorkspace();self:RefreshAuditButtons() end
end

local function comparisonPending(t)
    local state=t.gearLensCompare
    return shown(t) and state and not state.ready and (state.attempts or 0)<10
end

local function retryUpdate(frame,dt)
    A.retryElapsed=A.retryElapsed+dt;if A.retryElapsed<0.2 then return end;A.retryElapsed=0
    local pending=false
    if A.contextRefreshPending then
        A.contextRefreshPending=nil
        A:RefreshContext();A:ApplySettings()
    end
    for t in pairs(MAIN_SET) do
        local inspectRetry=t.gearLensInspectRetry
        if shown(t) and inspectRetry and inspectRetry.attempts<10 then
            inspectRetry.attempts=inspectRetry.attempts+1;A:DrawMain(t)
            if t.gearLensInspectRetry and inspectRetry.attempts<10 then pending=true end
        end
        local state=t.gearLensItemPending
        if shown(t) and state and state.attempts<10 then
            state.attempts=state.attempts+1
            A:DrawMain(t)
            if t.gearLensItemPending and state.attempts<10 then pending=true end
        end
    end
    if IsShiftKeyDown() then
        for t in pairs(COMPARE_SET) do
            if comparisonPending(t) then
                A:DrawComparison(t)
                if comparisonPending(t) then pending=true end
            end
        end
    end
    if A.contextRefreshPending then pending=true end
    if not pending then frame:SetScript("OnUpdate",nil);A.retryRunning=false end
end
function A:ScheduleContextRefresh()
    self.contextRefreshPending=true
    if self.retryRunning then return end
    self.retryElapsed=0;self.retryRunning=true
    self.events:SetScript("OnUpdate",retryUpdate)
end
function A:ScheduleRetry(t)
    local item=t.gearLensItemPending
    local inspectRetry=t.gearLensInspectRetry
    if not self.events or self.retryRunning or not shown(t) then return end
    if not comparisonPending(t) and not (item and item.attempts<10) and not (inspectRetry and inspectRetry.attempts<10) then return end
    self.retryElapsed=0;self.retryRunning=true
    self.events:SetScript("OnUpdate",retryUpdate)
end

-- ElvUI's modifier handler can replace an inspect item with the mouseover
-- unit. Blizzard can also hide an occupied slot during its inventory update.
-- Restore through the stock handler only while that exact slot has mouse focus.
local function focusedInspectSlot()
    if not InspectFrame or not InspectFrame:IsShown() or not InspectFrame.unit or
        not GetMouseFocus or not InspectPaperDollItemSlotButton_OnEnter then return end
    local focus=GetMouseFocus()
    local button
    while focus and focus~=UIParent do
        if focus==InspectFrame then return button end
        local name=focus.GetName and focus:GetName()
        if name and name:match("^Inspect[%w]+Slot$") and focus.GetID then button=focus end
        focus=focus.GetParent and focus:GetParent()
    end
end
local function restoreInspectSlot()
    if not IsAltKeyDown() and not IsShiftKeyDown() then return end
    local button=focusedInspectSlot()
    if not button then return end
    local slot=button:GetID()
    local worn=GetInventoryItemLink(InspectFrame.unit,slot)
    if not worn then return end
    local _,current=GameTooltip:GetItem()
    if not shown(GameTooltip) or GameTooltip:GetOwner()~=button or not sameLink(worn,current) then
        InspectPaperDollItemSlotButton_OnEnter(button)
    end
end

-- Reconcile the final owner/item on the next UI update. SetOwner can hide
-- and immediately rebuild the same tooltip before a single frame is painted.
local function reconcileDetails(frame)
    frame:SetScript("OnUpdate",nil)
    if frame.inspectRefresh then
        frame.inspectRefresh=nil
        restoreInspectSlot()
    end
    local card=A.card
    local parent=card.gearLensParent
    if parent then
        local _,link=parent:GetItem()
        if not shown(parent) or not IsAltKeyDown() or not sameLink(link,card.gearLensAnchorLink) then
            card:Hide();card.gearLensParent=nil;card.gearLensAnchorParent=nil
        end
    end
    local tip=A.inspectComparisonTip
    parent=tip and tip.gearLensParent
    if parent then
        local _,link=parent:GetItem()
        local unit=link and A:TooltipUnit(parent)
        if not shown(parent) or not IsShiftKeyDown() or not unit or not tip.gearLensContext or
            UnitGUID(unit)~=tip.gearLensContext.guid or not tip.gearLensCompare or not sameLink(link,tip.gearLensCompare.link) then
            tip:Hide();tip.gearLensParent=nil
        end
    end
end
local function scheduleInspectRefresh()
    if (IsShiftKeyDown() or IsAltKeyDown()) and focusedInspectSlot() then
        A.altLifecycle.inspectRefresh=true
        A.altLifecycle:SetScript("OnUpdate",reconcileDetails)
    end
end
local function hookInspectUpdates()
    if not A.inspectUpdatesHooked and InspectPaperDollItemSlotButton_Update then
        hooksecurefunc("InspectPaperDollItemSlotButton_Update",function(button)
            if button==focusedInspectSlot() then scheduleInspectRefresh() end
        end)
        A.inspectUpdatesHooked=true
    end
end
local function checkDetailOwner(t)
    if A.card.gearLensParent==t or (A.inspectComparisonTip and A.inspectComparisonTip.gearLensParent==t) then
        A.altLifecycle:SetScript("OnUpdate",reconcileDetails)
    end
end

function A:HookMain(t)
    if not t or MAIN_SET[t] then return end
    MAIN_SET[t]=true
    if t==GameTooltip then hooksecurefunc(t,"SetOwner",anchorInspectItem) end
    t:HookScript("OnTooltipSetItem",function(tip)
        local card=A.card
        if card.gearLensParent==tip then
            local _,newLink=tip:GetItem()
            if not sameLink(card.gearLensAnchorLink,newLink) then card:Hide();card.gearLensParent=nil end
        end
        if A.EndScoreUnit then A:EndScoreUnit(tip) end
        A:DrawMain(tip)
    end)
    t:HookScript("OnTooltipCleared",function(tip)
        checkDetailOwner(tip)
        tip.gearLensBlock=nil;tip.gearLensLink=nil;tip.gearLensWornSlot=nil;tip.gearLensUnit=nil;tip.gearLensContext=nil
        tip.gearLensItemPending=nil
        tip.gearLensScoreGUID=nil;tip.gearLensScoreUnit=nil
    end)
    hooksecurefunc(t,"SetInventoryItem",function(tip,unit,slot)
        tip.gearLensWornSlot=slot;tip.gearLensUnit=unit
        A:DrawMain(tip)
        A:ShowInspectComparison(tip)
    end)
    t:HookScript("OnShow",function(tip)
        local unit
        if tip.GetUnit then local name;name,unit=tip:GetUnit() end
        local _,itemLink=tip:GetItem()
        if unit and not itemLink and A.DrawScoreUnit then A:DrawScoreUnit(tip) else A:DrawMain(tip) end
    end)
    t:HookScript("OnHide",function(tip)
        if A.EndScoreUnit then A:EndScoreUnit(tip) end
        checkDetailOwner(tip)
    end)
end

function A:HookComparison(t)
    if not t or COMPARE_SET[t] then return end
    COMPARE_SET[t]=true
    t:HookScript("OnTooltipCleared",function(tip)
        tip.gearLensBlock=nil;tip.gearLensCompare=nil;tip.gearLensInventorySlot=nil
    end)
    t:HookScript("OnShow",function(tip) A:DrawComparison(tip) end)
    hooksecurefunc(t,"SetHyperlinkCompareItem",function(tip,link,index,shift,parent)
        -- Stock shopping frames contain the local player's gear. Only our
        -- inspect detail renders deltas for the foreign character.
        local unit=parent and A:TooltipUnit(parent)
        if unit and unit~="player" and not (UnitIsUnit and UnitIsUnit(unit,"player")) then
            tip.gearLensCompare=nil
            return
        end
        -- In 3.3.5 GetItem() can return the candidate on both shopping tips.
        -- Capture native baseline evidence before GearLens appends its rows.
        local labels={}
        for i=1,math.min(4,tip:NumLines()) do
            local region=left(tip,i)
            labels[i]=region and region:GetText() or ""
        end
        tip.gearLensCompare={link=link,index=index,parent=parent,attempts=0,titles=table.concat(labels,"\031")}
        A:DrawComparison(tip)
    end)
    hooksecurefunc(t,"SetInventoryItem",function(tip,unit,slot)
        tip.gearLensInventorySlot=slot;A:DrawComparison(tip)
    end)
end

function A:HookTooltips()
    for _,name in ipairs(MAIN) do self:HookMain(_G[name]) end
    for _,name in ipairs(COMPARE) do self:HookComparison(_G[name]) end
end

function M:Initialize()
    if A.initialized then return end
    A.initialized=true
    A:PrepareSettings()
    A:RefreshContext()
    local card=CreateFrame("GameTooltip","ElvUI_GearLensClassTooltip",UIParent,"GameTooltipTemplate")
    A.altLifecycle=CreateFrame("Frame")
    A.card=card
    card:SetClampedToScreen(true)
    card:SetFrameStrata("TOOLTIP")
    A:StyleCard()
    card:HookScript("OnHide",function()
        card:SetScript("OnUpdate",nil);card.gearLensLayoutElapsed=nil
        card.gearLensLines=nil
        A:ReleaseGroupRanking()
    end)
    card:HookScript("OnShow",function() card:SetScript("OnUpdate",updateDetailLayout) end)
    if card.EnableMouse then card:EnableMouse(false) end
    card:SetScript("OnMouseWheel",function(_,delta)
        local rank=A.groupRank;local parent=card.gearLensParent
        if not rank or not parent or not IsAltKeyDown() then return end
        rank.page=math.max(1,math.min(math.ceil(#rank.rows/10), (rank.page or 1)-(delta>0 and 1 or -1)))
        A:RefreshAlt(parent)
    end)
    card:Hide()
    A:HookTooltips()
    A:HookInspectFrame()
    hookInspectUpdates()
    GameTooltip:HookScript("OnTooltipSetUnit",scheduleInspectRefresh)
    if GameTooltip_ShowCompareItem then hooksecurefunc("GameTooltip_ShowCompareItem",function(tip)
        tip=tip or GameTooltip
        A:ShowInspectComparison(tip)
        if shown(A.card) and A.card.gearLensParent==tip then A:PlaceDetailTooltip(A.card,tip,6) end
    end) end
    if A.InitializeAdvice then A:InitializeAdvice() end
    A:InitializeGroup();A:InitializePanel();A:InitializeCharacterScore()
    A:InitializeTalents()
    if IsAddOnLoaded and IsAddOnLoaded("ElvUI_OptionsUI") then A:InsertOptions() end
    if E.UpdateAll then hooksecurefunc(E,"UpdateAll",function() A:ApplySettings() end) end
    local events=CreateFrame("Frame")
    A.events=events
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED",
        "PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","CHARACTER_POINTS_CHANGED","SKILL_LINES_CHANGED","PLAYER_LEVEL_UP",
        "UNIT_AURA","PLAYER_REGEN_ENABLED","ADDON_LOADED","MODIFIER_STATE_CHANGED"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent",function(_,event,unit)
        if event=="ADDON_LOADED" then
            A:HookTooltips()
            A:HookInspectFrame()
            hookInspectUpdates()
            A:HookScoreInspect()
            A:HookEnhancedCharacterScore()
            A:InstallGSCompatibility()
            if unit=="ElvUI_OptionsUI" then A:InsertOptions() end
            return
        end
        if event=="MODIFIER_STATE_CHANGED" then scheduleInspectRefresh() end
        if event=="MODIFIER_STATE_CHANGED" and not IsAltKeyDown() and shown(A.card) then
            A.card:Hide();A.card.gearLensParent=nil
        end
        if event~="MODIFIER_STATE_CHANGED" then
            if (event=="UNIT_INVENTORY_CHANGED" or event=="UNIT_AURA") and unit~="player" then
                -- Foreign recommendations use snapshot gear and talents. Aura
                -- churn must not discard a partially computed outfit.
                local c=A.inspectCache
                if event=="UNIT_INVENTORY_CHANGED" and c and UnitGUID(unit)==c.guid then
                    for slot=1,18 do
                        local live=GetInventoryItemLink(unit,slot)
                        if slot~=4 and (live or c.equipped[slot]) and not sameLink(live,c.equipped[slot]) then
                            A.inspect:Request(unit,true)
                            break
                        end
                    end
                    A:ApplySettings()
                end
                return
            end
            if event=="UNIT_AURA" and InCombatLockdown and InCombatLockdown() then return end
            if event=="UNIT_AURA" or event=="UNIT_INVENTORY_CHANGED" or event=="SKILL_LINES_CHANGED" or event=="PLAYER_ENTERING_WORLD" then
                A:ScheduleContextRefresh();return
            end
            A.contextRefreshPending=nil
            A:RefreshContext()
        end
        A:ApplySettings()
    end)
end

E:RegisterModule(M:GetName(),function() M:Initialize() end)
