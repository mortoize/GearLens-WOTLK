local _,A=...
local E=ElvUI and ElvUI[1]
local provider="GearLensScore"
local function isSelf(r) return r and UnitGUID and r.guid==UnitGUID("player") end
local function clock() return GetTime and GetTime() or 0 end
function A:CharacterMetricCompatibility(metric)
    if type(metric)~="table" or metric.version~=self.characterFormulaVersion then return false,"oldModel" end
    if not self.byID[metric.profile] then return false,"unknownProfile" end
    local prefix="native"..self.characterFormulaVersion..":effects2:"
    if metric.signature and (type(metric.signature)~="string" or metric.signature:sub(1,#prefix)~=prefix) then return false,"oldComputation" end
    return true,"current"
end
function A:ClearCharacterScoreCache()
    self.characterScoreCache={};self.characterScoreOrder={}
end
local function remember(self,id,key,result,displayOnly)
    if not self.characterScoreCache then self:ClearCharacterScoreCache() end
    local cache,order=self.characterScoreCache,self.characterScoreOrder
    if not cache[id] then
        if #order>=128 then cache[table.remove(order,1)]=nil end
        order[#order+1]=id
    end
    cache[id]={key=key,result=result,displayOnly=displayOnly,retryAt=result.partial and clock()+2 or nil}
end

-- Score actual equipment, never the prepared/optimized item-tooltip values.
-- Use the same buff-free model for the player and foreign characters.
function A:CharacterValue(c,p)
    if c.level~=80 then
        local s=self.CopyStats(c.totals)
        s.dps=(s.mhdps or 0)+0.5*(s.ohdps or 0);s.mhdps=nil;s.ohdps=nil
        return math.max(0,self:Weighted(s,p))
    end
    return math.max(0,self:Utility(c.totals,p,c)-self:Utility({},p,self:EmptyEffectContext(c)))
end
function A:CharacterScoreSignature(r)
    local snapshot=self.inspect:Fingerprint(r)
    local prefix="native"..self.characterFormulaVersion..":effects2:"
    local signature=prefix..snapshot
    if isSelf(r) and self.context then
        local skills={};for id=1,11 do skills[#skills+1]=self.context.skills[id] or 0 end
        local suffix=":"..table.concat(skills,",")..":"..tostring(self:Settings().advice.profile or "AUTO")
        signature=signature..suffix
    end
    return signature,snapshot
end
function A:CharacterScore(key)
    local I=self.inspect
    if not I then return nil,"M",A.L("betöltés...") end
    local r,state=I:GetCharacter(key)
    if not r then return nil,"M",A.L("betöltés...") end
    if r.captureVerified==false or (I.captureEvidenceVersion==1 and (type(I.IsCaptureVerified)~="function" or not I:IsCaptureVerified(r))) then
        return nil,state,A.L("betöltés...")
    end
    local signature,snapshot=self:CharacterScoreSignature(r)
    local previous=I:GetMetric(key,provider)
    if previous and not previous.partial and previous.version==self.characterFormulaVersion and previous.signature==signature and self.byID[previous.profile] then
        return previous,state
    end
    local prefix="native"..self.characterFormulaVersion..":effects2:"
    local input=prefix..(I.ComputationFingerprint and I:ComputationFingerprint(r) or snapshot)..signature:sub(#prefix+#snapshot+1)
    local id=r.guid or key
    local cached=self.characterScoreCache and self.characterScoreCache[id]
    if cached and cached.key==input and (not cached.retryAt or clock()<cached.retryAt) then
        local result={};for field,value in pairs(cached.result) do result[field]=value end
        result.signature=signature;result.snapshot=snapshot;result.stamp=r.stamp
        if not cached.displayOnly then I:SetMetric(key,provider,result) end
        return result,state
    end
    local function missing(why)
        if cached then cached.key=nil end
        if previous and I.ClearMetric then I:ClearMetric(key,provider) end
        return nil,state,why
    end
    local c=self:ContextFromRecord(r)
    if isSelf(r) and self.context then
        c.skills=self.CopyStats(self.context.skills);c.professionsReported=true;c.inspected=false
        -- AUTO follows the observed talents, not a native context from the previous event.
        -- Preserve the existing explicit same-class evaluation-profile override.
        local selected=self:Settings().advice.profile
        if selected~="AUTO" and self.byID[selected] and self.byID[selected].class==r.class then c.activeProfile=selected end
        self:ReadGearContext(c)
    end
    local p=self.byID[c.activeProfile]
    if not p or c.talentsUnknown then return missing(A.L("nincs aktív talent")) end
    local anchor=self.characterAnchors[p.id]
    if not anchor or anchor<=0 then return missing(A.L("nincs referencia")) end
    local value=self:CharacterValue(c,p)
    if value<=0 and (c.unknownEffects or c.estimatedEffects) then return missing(A.L("Hiányos hatásmodell")) end
    local result={value=math.min(100000000,math.floor(self.characterGSAnchors[p.id]*value/anchor+0.5)),profile=p.id,
        version=self.characterFormulaVersion,signature=signature,snapshot=snapshot,stamp=r.stamp,
        partial=c.unknownEnhancements or c.unknownEffects or c.estimatedEffects or c.unknownProfessions or c.level~=80}
    if not c.unknownEnhancements and not c.unknownProfessions then
        remember(self,id,input,result);I:SetMetric(key,provider,result)
    else
        -- Reuse the partial label briefly; it remains ineligible for shared
        -- metrics and native notes. Input/model/profession changes rekey it.
        remember(self,id,input,result,true)
        if previous and I.ClearMetric then I:ClearMetric(key,provider) end
    end
    return result,state
end
function A:ItemGLS(item,p,c,slot)
    if not self:Eligible(item,p,c) then return end
    -- Display the calculable contribution with a partial marker, like character GLS.
    -- Raw enhancement/profession gaps still cannot become an item score.
    if c and (c.unknownEnhancements or c.unknownProfessions or c.talentsUnknown) then return end
    c=c or {own=false,level=80,skills={},equipped={}}
    slot=slot or (self.slotIDs[self.invLocations[item.meta.inv]] or {})[1]
    local pc={own=c.own,class=p.class,level=c.level,race=c.race,skills=c.skills,equipped=c.equipped or {},
        activeProfile=c.activeProfile,talents=c.talents,actualItems=c.actualItems,colors=c.colors,
        inspected=c.inspected,professionsReported=c.professionsReported,
        gemCounts=c.gemCounts,raidSpellHit=0,raidHaste=1,arpProc=c.arpProc or 0}
    local base={}
    if c.actualItems then
        for s,actual in pairs(c.actualItems) do if s~=slot then self:AddStats(base,actual.s) end end
    elseif p.role=="TANK" then base=self:ModelBase(item,p,nil,slot) end
    local actual=c.actualItems and c.actualItems[slot]
    if not actual or actual.item.link:match("item:([^|]+)")~=item.link:match("item:([^|]+)") then
        actual=self:ReadActualItem(item.link,c)
    end
    if not actual or actual.unknown or actual.professionUnknown then return end
    local stats=self:ModelItemStats(item,slot)
    local gems=self:GemStats(item,actual.gems,pc,slot)
    self:AddStats(stats,gems)
    self:AddStats(stats,self:ActualEnchantStats(item,pc))
    local full=self.CopyStats(base);self:AddStats(full,stats)
    local value
    if c.level and c.level~=80 then
        stats.dps=(stats.mhdps or 0)+0.5*(stats.ohdps or 0);stats.mhdps=nil;stats.ohdps=nil
        value=self:Weighted(stats,p)
    else value=self:Utility(full,p,self:EffectContext(c,item,slot),item)-self:Utility(base,p,self:EffectContext(c,nil,slot),item) end
    return math.max(0,math.floor(value*self.characterGSAnchors[p.id]/self.characterAnchors[p.id]+0.5))
end
function A:ScoreColor(value)
    if value>=6000 then return "|cff70c98a" end
    if value>=4500 then return "|cffd7b56d" end
    if value>=2500 then return "|cffffcf60" end
    return "|cffd77f7f"
end
function A:CharacterScoreText(key,withSpec)
    local r,state,why=self:CharacterScore(key)
    local legacy,pending=self:LegacyCharacterScore(key)
    local rows={"GS "..(legacy and tostring(legacy) or "—")}
    if r then
        rows[#rows+1]="GLS "..self:ScoreColor(r.value)..(state=="C" and "~" or "")..r.value..(r.partial and " ?" or "").."|r"
        if withSpec and self.byID[r.profile] then rows[#rows+1]=self.byID[r.profile].short end
        rows[#rows+1]=self.statusText[state] or state or ""
    else
        rows[#rows+1]="|cff888888GLS · "..(self.statusText[state] or state or "M").."|r"
        rows[#rows+1]=why or A.L("betöltés...")
    end
    return table.concat(rows,"\n"),pending
end

-- Only the visible player tooltip may retry. A recycled unit token cannot
-- receive the previous character's score. No extra inspect requests here.
local retryDelays={.15,.35,.75,1.25}
local function retryScore(t,id,unit,pending)
    local f=A.scoreRetryFrame
    if not pending or not CreateFrame then
        if f and f.tip==t then f.tip=nil;f:SetScript("OnUpdate",nil) end
        return
    end
    if not f then f=CreateFrame("Frame");A.scoreRetryFrame=f end
    if f.tip==t and f.id==id and f.unit==unit then return end
    f.tip,f.id,f.unit,f.elapsed,f.attempt=t,id,unit,0,1
    f:SetScript("OnUpdate",function(frame,dt)
        frame.elapsed=frame.elapsed+dt
        if frame.elapsed<retryDelays[frame.attempt] then return end
        frame.elapsed=0
        local _,live=t:GetUnit()
        if not t:IsShown() or t.gearLensScoreGUID~=id or UnitGUID(unit)~=id or (live and UnitGUID(live)~=id) then
            frame.tip=nil;frame:SetScript("OnUpdate",nil);return
        end
        local rec=A.inspect:GetCharacter(unit)
        local entry=A.characterScoreCache and A.characterScoreCache[id]
        if rec and rec.guid==id and entry and entry.displayOnly then entry.retryAt=0 end
        frame.attempt=frame.attempt+1
        if frame.attempt>#retryDelays then frame:SetScript("OnUpdate",nil) end
        A:DrawScoreUnit(t)
    end)
end
function A:EndScoreUnit(t)
    retryScore(t)
    if not t.gearLensScoreGUID and not (self.inspect and self.inspect.hover and self.inspect.hover.owner==t) then return end
    if self.inspect then self.inspect:WatchUnit(t,nil) end
    t.gearLensScoreGUID=nil;t.gearLensScoreUnit=nil
    if self.inspectCache and not (InspectFrame and InspectFrame:IsShown()) and
        not (self.group and self.group.members[self.inspectCache.guid]) then self.inspectCache=nil end
end
function A:DrawScoreUnit(t)
    if self.scoreDrawing or not t.GetUnit then return end
    local _,item=t:GetItem()
    if item then self:EndScoreUnit(t);return end
    local name,unit=t:GetUnit()
    -- A unit-frame fallback must agree with the tooltip's actual name.
    -- Focus alone may belong to a recycled or disappearing nameplate.
    if not unit and name and GetMouseFocus and UnitName then
        local focus=GetMouseFocus()
        local candidate=focus and focus.GetAttribute and focus:GetAttribute("unit")
        if candidate and UnitName(candidate)==name then unit=candidate end
    end
    local id=unit and UnitGUID and UnitGUID(unit)
    if not id or (UnitIsPlayer and not UnitIsPlayer(unit)) then self:EndScoreUnit(t);return end
    if not self:Settings().characterScore then self:EndScoreUnit(t);self:HideBlock(t);return end
    self.scoreDrawing=true
    if self.card and self.card.gearLensParent==t then self.card:Hide();self.card.gearLensParent=nil end
    self.inspect:WatchUnit(t,unit)
    t.gearLensScoreGUID=id;t.gearLensScoreUnit=unit
    -- Callbacks re-resolve the actual tooltip unit; an old inspect reply can
    -- never write the score of the previous character into the current tip.
    local rows={"|cffd7b56dGear|r|cff76b8e7LensScore|r"}
    local label,pending=self:CharacterScoreText(unit,true)
    retryScore(t,id,unit,pending)
    for line in label:gmatch("[^\n]+") do rows[#rows+1]=line end
    self:SetBlock(t,rows,true)
    if t:IsShown() then t:Show() end
    self.scoreDrawing=false
end
local function scoreLabel(parent,model)
    local holder=CreateFrame("Frame",nil,parent)
    local width=model and model.GetWidth and model:GetWidth() or 220
    width=math.max(150,math.min(220,tonumber(width) or 220))
    holder:SetWidth(width);holder:SetHeight(76)
    if model then holder:SetPoint("BOTTOM",model,"BOTTOM",0,4)
    else holder:SetPoint("TOPLEFT",parent,"TOPLEFT",70,-272) end
    if holder.SetFrameLevel and parent.GetFrameLevel then
        local level=parent:GetFrameLevel()
        if model and model.GetFrameLevel then level=math.max(level,model:GetFrameLevel()) end
        holder:SetFrameLevel(level+20)
    end
    local text=holder:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("TOPLEFT",holder,"TOPLEFT",4,-2);text:SetWidth(width-8)
    if text.SetHeight then text:SetHeight(72) end
    if text.SetJustifyH then text:SetJustifyH("CENTER") end
    if text.SetJustifyV then text:SetJustifyV("TOP") end
    if text.SetWordWrap then text:SetWordWrap(true) end
    A:StyleFont(text,12)
    holder:Show();return text,holder
end
function A:HookScoreInspect()
    local frame=InspectFrame
    if not frame or frame.gearLensScoreHooked then return end
    frame.gearLensScoreHooked=true
    local text,holder=scoreLabel(InspectPaperDollFrame or frame,InspectModelFrame)
    frame.gearLensScoreText=text;frame.gearLensScoreHolder=holder
    if self.EnsureInspectAdviceButton then self:EnsureInspectAdviceButton() end
    frame:HookScript("OnShow",function() A:UpdateCharacterScores() end)
    frame:HookScript("OnHide",function() text:SetText("") end)
end
local scoreTitle = "|cffd7b56dGear|r|cff76b8e7LensScore|r"

function A:HookEnhancedCharacterScore()
    local elvui = ElvUI[1]
    local module = elvui.GetModule and elvui:GetModule("Enhanced_CharacterFrame", true)
    if not module or type(module.ItemLevel) ~= "function"
        or type(module.PaperDollFrame_UpdateStatCategory) ~= "function" then return end
    if self.enhancedScoreModule == module then return module end
    self.enhancedScoreModule = module
    local oldItemLevel = module.ItemLevel
    local oldCategory = module.PaperDollFrame_UpdateStatCategory
    module.ItemLevel = function(owner, stat, unit, ...)
        if owner.Initialized and self.inspect and self:Settings().characterScore
            and (not unit or unit == "player") then
            stat.Label:SetTextColor(1, 1, 1)
            if stat.SetHeight then stat:SetHeight(58) end
            if stat.Label.SetWidth then stat.Label:SetWidth(180) end
            if stat.Label.SetHeight then stat.Label:SetHeight(56) end
            if stat.Label.SetWordWrap then stat.Label:SetWordWrap(true) end
            if stat.Label.SetJustifyH then stat.Label:SetJustifyH("CENTER") end
            if stat.Label.SetJustifyV then stat.Label:SetJustifyV("TOP") end
            A:StyleFont(stat.Label,12)
            stat.Label:SetText(self:CharacterScoreText("player", false))
            return
        end
        return oldItemLevel(owner, stat, unit, ...)
    end
    module.PaperDollFrame_UpdateStatCategory = function(owner, category, ...)
        oldCategory(owner, category, ...)
        if owner.Initialized and category.Category == "ITEM_LEVEL" and self:Settings().characterScore then
            category.NameText:SetText(scoreTitle)
        end
    end
    return module
end

function A:UpdateCharacterScores()
    local enabled=self:Settings().characterScore
    local enhanced = self:HookEnhancedCharacterScore()
    local enhancedRow
    if enhanced and enhanced.Initialized and CharacterFrame and CharacterFrame:IsShown()
        and (not PaperDollFrame or PaperDollFrame:IsShown()) then
        for _, category in ipairs(CharacterStatsPane and CharacterStatsPane.Categories or {}) do
            if category.Category == "ITEM_LEVEL" then
                enhanced:PaperDollFrame_UpdateStatCategory(category)
                enhancedRow = true
                break
            end
        end
    end
    if self.characterScoreText then
        if enabled and not enhancedRow and CharacterFrame:IsShown() and (not PaperDollFrame or PaperDollFrame:IsShown()) then
            self.characterScoreText:SetText(scoreTitle.."\n"..self:CharacterScoreText("player",true));self.characterScoreText:Show()
        else self.characterScoreText:SetText("") end
    end
    self:HookScoreInspect()
    local frame=InspectFrame
    if frame and frame.gearLensScoreText then
        if enabled and frame:IsShown() and frame.unit and UnitGUID and UnitGUID(frame.unit) then
            local _,state=self.inspect:GetCharacter(frame.unit)
            if state~="U" then self.inspect:Request(frame.unit,true) end
            frame.gearLensScoreText:SetText(scoreTitle.."\n"..self:CharacterScoreText(frame.unit,true));frame.gearLensScoreText:Show()
        else frame.gearLensScoreText:SetText("") end
    end
    if GameTooltip and GameTooltip:IsShown() and GameTooltip.GetUnit then
        local _,unit=GameTooltip:GetUnit()
        local _,item=GameTooltip:GetItem()
        if not item and (unit or GameTooltip.gearLensScoreGUID) then self:DrawScoreUnit(GameTooltip) end
    end
end
function A:InitializeCharacterScore()
    if CharacterFrame then
        local text,holder=scoreLabel(PaperDollFrame or CharacterFrame,CharacterModelFrame)
        self.characterScoreText=text;self.characterScoreHolder=holder
        if self.PositionAdviceButton then self:PositionAdviceButton() end
        CharacterFrame:HookScript("OnShow",function() A:UpdateCharacterScores() end)
        CharacterFrame:HookScript("OnHide",function() text:SetText("") end)
        if PaperDollFrame then PaperDollFrame:HookScript("OnShow",function() A:UpdateCharacterScores() end) end
    end
    self:HookScoreInspect()
    GameTooltip:HookScript("OnTooltipSetUnit",function(t) A:DrawScoreUnit(t) end)
    GameTooltip:HookScript("OnTooltipSetSpell",function(t) A:EndScoreUnit(t) end)
    self:UpdateCharacterScores()
end
