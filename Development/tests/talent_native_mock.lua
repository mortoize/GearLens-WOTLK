local _,A=...
local T=A.Talents
TALENT_CLIENT={class="WARRIOR",pet="FEROCITY",active=1,mode="1",budget=71,petBudget=16,groups={},petGroups={},time=0,calls={},glyphs={}}
local C=TALENT_CLIENT
function UnitClass() return C.class,C.class end
function UnitGUID(unit) return unit=="pet" and "Pet-Test" or "Player-Test" end
function GetActiveTalentGroup(_,pet) return pet and 1 or C.active end
function GetNumTalentGroups(_,pet) return pet and 1 or 2 end
function SetActiveTalentGroup(group) C.active=group end
function GetCVar(key) return C.mode end
function SetCVar(key,value) C.mode=tostring(value) end
function GetTime() return C.time end
function InCombatLockdown() return C.combat end
function UnitAffectingCombat() return C.combat end
local function state(pet,group)
    local groups=pet and C.petGroups or C.groups;group=group or (pet and 1 or C.active)
    if not groups[group] then
        local r=T:Empty(pet and C.pet or C.class)
        groups[group]={ranks=T:Copy(r.ranks),preview=T:Copy(r.ranks)}
    end
    return groups[group]
end
function ResetTalentClient(key,budget,mode)
    if T.trees[key] and #T.trees[key]==1 then C.pet=key;C.petBudget=budget else C.class=key;C.budget=budget end
    C.placed=nil;C.removed=nil;C.popup=nil;C.glyphLocked=nil;C.glyphCursor=nil;C.groups={};C.petGroups={};C.active=1;C.mode=tostring(mode or 1);C.calls={};C.combat=false;C.glyphs={};C.reject=false;C.fail=false;C.delay=false;C.pending=nil
    T.transaction=nil;T.pet=false;T.group=1;T.edit=nil
end
function GetTalentTabInfo(tab,inspect,pet) return "Tree",nil,nil,"PetTalent"..(pet and C.pet or C.class) end
function GetNumTalents(tab,inspect,pet) return #(T.trees[pet and C.pet or C.class][tab].nodes) end
-- Native indices deliberately run in the reverse order to the metadata.
local function index(tab,i,pet) return #T.trees[pet and C.pet or C.class][tab].nodes-i+1 end
function GetTalentInfo(tab,native,inspect,pet,group)
    local i=#T.trees[pet and C.pet or C.class][tab].nodes-native+1;local n=T.trees[pet and C.pet or C.class][tab].nodes[i];local s=state(pet,group)
    return n.name,"Interface\\Icons\\Spell_Nature",n.row,n.col,s.ranks[tab][i],n.max,false,true,s.preview[tab][i],true
end
function GetTalentPrereqs(tab,native,inspect,pet,group)
    local i=#T.trees[pet and C.pet or C.class][tab].nodes-native+1;local tree=T.trees[pet and C.pet or C.class][tab];local n=tree.nodes[i]
    if n.req then local req=tree.nodes[n.req];return req.row,req.col,true,true end
end
function GetUnspentTalentPoints(preview,pet,group)
    local s=state(pet,group);return (pet and C.petBudget or C.budget)-T:Total(preview and s.preview or s.ranks)
end
local function nativeValid(ranks,pet)
    local defs=T.trees[pet and C.pet or C.class];local total=0
    for tab,tree in ipairs(defs) do
        local perRow={}
        for i,n in ipairs(tree.nodes) do
            local value=ranks[tab][i]
            if value<0 or value>n.max then return false end
            perRow[n.row]=(perRow[n.row] or 0)+value;total=total+value
            if value>0 and n.req and ranks[tab][n.req]~=tree.nodes[n.req].max then return false end
        end
        local preceding=0
        for row=1,11 do
            if (perRow[row] or 0)>0 and preceding<(row-1)*(pet and 3 or 5) then return false end
            preceding=preceding+(perRow[row] or 0)
        end
    end
    return total<=(pet and C.petBudget or C.budget)
end
-- The client enumerates talents in reverse order to catch accidental use of
-- reference-array indices in native API calls.
function GetNumTalents(tab,_,pet) local d=T.trees[pet and C.pet or C.class][tab];return d and #d.nodes or 0 end
function GetTalentTabInfo(tab,_,pet,group)
    local key=pet and C.pet or C.class;local tree=T.trees[key][tab];local points=0
    for _,rank in ipairs(state(pet,group).ranks[tab]) do points=points+rank end
    return tree.name,nil,points,"PetTalents"..key
end
function GetTalentInfo(tab,native,_,pet,group)
    local tree=T.trees[pet and C.pet or C.class][tab]
    local i=#tree.nodes-native+1;local n=tree.nodes[i];local s=state(pet,group)
    local actual=T:Copy(s.ranks);actual[tab][i]=actual[tab][i]+1
    local staged=T:Copy(s.preview);staged[tab][i]=staged[tab][i]+1
    return n.name,"Icon",n.row,n.col,s.ranks[tab][i],n.max,false,nativeValid(actual,pet),s.preview[tab][i],nativeValid(staged,pet)
end
function GetTalentPrereqs(tab,native,_,pet)
    local tree=T.trees[pet and C.pet or C.class][tab];local n=tree.nodes[#tree.nodes-native+1]
    if n.req then local req=tree.nodes[n.req];return req.row,req.col,true,true end
end
function GetUnspentTalentPoints(preview,pet,group)
    local s=state(pet,group);return (pet and C.petBudget or C.budget)-T:Total(preview and s.preview or s.ranks)
end
function GetGlyphSocketInfo(slot,group) return not C.lockedGlyph,slot%2==1 and 1 or 2,C.glyphs[slot],"Icon" end
function GetGlyphLink(slot,group) return "glyph:"..(C.glyphs[slot] or 0) end
function ResetGroupPreviewTalentPoints(pet,group) local s=state(pet,group);s.preview=T:Copy(s.ranks) end
function AddPreviewTalentPoints(tab,native,delta,pet,group)
    if C.fail then error("Injected native failure") end
    assert(C.mode=="1","Preview mutation while CVar disabled")
    assert((pet and 1 or C.active)==group,"Mutation of inactive group")
    local i=#T.trees[pet and C.pet or C.class][tab].nodes-native+1;local s=state(pet,group);local proposed=T:Copy(s.preview)
    proposed[tab][i]=proposed[tab][i]+delta
    assert(proposed[tab][i]>=s.ranks[tab][i],"Unlearning actual talent")
    assert(nativeValid(proposed,pet),"Native dependency/budget violated")
    C.calls[#C.calls+1]={tab=tab,index=i,delta=delta,pet=pet,group=group}
    if not C.reject then s.preview=proposed end
end
function LearnPreviewTalents(pet)
    assert(C.mode=="1");local s=state(pet);assert(nativeValid(s.preview,pet));C.learnCalls=(C.learnCalls or 0)+1
    if C.delay then C.pending={s=s,ranks=T:Copy(s.preview)} else s.ranks=T:Copy(s.preview) end
end
function DeliverTalentLearning()
    if C.pending then C.pending.s.ranks=C.pending.ranks;C.pending=nil end
end
function LearnTalent(tab,native,pet,group)
    assert(C.mode=="0");local s=state(pet,group);local i=#T.trees[pet and C.pet or C.class][tab].nodes-native+1;local proposed=T:Copy(s.ranks);proposed[tab][i]=proposed[tab][i]+1
    assert(nativeValid(proposed,pet));C.calls[#C.calls+1]={instant=true}
    s.ranks=proposed;s.preview=T:Copy(proposed)
end
function GetGlyphSocketInfo(slot,group) return C.glyphLocked~=slot,slot%2==1 and 1 or 2,(C.glyphs[group] or {})[slot] end
function GlyphMatchesSocket(slot) return C.glyphCursor end
function PlaceGlyphInSocket(slot) C.placed=slot end
function RemoveGlyphFromSocket(slot) C.removed=slot end
function StaticPopup_Show(name,...) C.popup={name=name};return C.popup end
function ChatFrame_OpenChat(message) C.chat=message end
function SendAddonMessage(prefix,message,channel,sender) C.sent={prefix,message,channel,sender} end
function SetItemRef(link) C.fallbackLink=link end
function ChatFrame_AddMessageEventFilter(event,filter) C.filters=C.filters or {};C.filters[event]=filter end
function ToggleTalentFrame() C.nativeOpened=true end
function IsAddOnLoaded(name) return C.talented and name=="Talented" end
-- Extend the existing narrow frame mock solely with original 3.3.5 methods.
local f=CreateFrame("Frame");local F=getmetatable(f).__index
function F:SetSize(w,h) self.width=w;self.height=h end
function F:Enable() self.enabled=true end
function F:Disable() self.enabled=false end
assert(F.SetShown==nil,"Original 3.3.5 frames must not gain SetShown from a test shim")
function F:SetAlpha(v) self.alpha=v end
function F:SetScale(v) self.scale=v end
function F:SetTemplate(v) self.template=v end
function F:ClearAllPoints() end
function F:SetPoint(...) self.point={...} end
function F:EnableMouse(v) self.mouse=v end
function F:RegisterForClicks(...) self.clicks={...} end
function F:SetFrameStrata(v) self.strata=v end
function F:CreateTexture()
    local t=CreateFrame("Frame");function t:SetTexture(...) self.texture={...} end
    function t:SetAllPoints() end;function t:SetTexCoord() end;function t:SetDesaturated() end;function t:SetVertexColor() end
    return t
end
local original=F.CreateFontString
function F:CreateFontString(...)
    local r=original(self,...);r.SetHeight=function() end;r.SetJustifyV=function() end;return r
end
for _,method in ipairs({"SetClampedToScreen","SetMovable","RegisterForDrag","EnableMouseWheel","SetFontObject","SetAutoFocus","SetMultiLine","SetMaxLetters","SetTextInsets","ClearFocus","SetFocus","HighlightText","SetScrollChild","StartMoving","StopMovingOrSizing"}) do F[method]=function() end end
function F:SetText(s) self.editText=s end
function F:GetText() return self.editText end

function ChatFrame_OpenChat(text) C.chat=text end
function ChatFrame_AddMessageEventFilter(event,fn) C.chatFilter=fn end
function SetItemRef(link) C.fallbackLink=link end
function SendAddonMessage(prefix,data,channel,sender) C.sent={prefix,data,channel,sender} end
