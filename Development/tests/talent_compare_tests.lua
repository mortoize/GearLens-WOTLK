local _,A=...
local T,C=A.Talents,TALENT_CLIENT
local checks=0
local function check(v,why) checks=checks+1;assert(v,why) end
local function find(id) for _,r in ipairs(T.builtins) do if r.id==id then return r end end end
local fury=find("ref:2");check(fury and fury.key=="WARRIOR","Fury reference absent")
function UnitExists(unit) return unit~="pet" or not C.noPet end
local function native(template,group)
    local state={ranks=T:Copy(template.ranks),preview=T:Copy(template.ranks)}
    if template.kind=="pet" then C.petGroups[1]=state else C.groups[group or 1]=state;C.glyphs[group or 1]=T:Copy(template.glyphs) end
end
local function reset(key,budget)
    ResetTalentClient(key or "WARRIOR",budget or 71,1);ElvUI_GearLensTalentCompare=nil;C.noPet=false;SetModifiers(false,false);T:Open();T:Live(false,1)
end
local function ownRead(template)
    local read=T:Copy(template);read.pet=read.kind=="pet";read.group=1;read.budget=read.pet and 20 or 71;read.sockets={}
    for slot=1,6 do read.sockets[slot]={enabled=true,type=slot%2==1 and 1 or 2} end
    return read
end
-- All 144 allocations, including partial historical glyph sets: identity and
-- order independence. Neither the reference nor observed input may be mutated.
for _,template in ipairs(T.builtins) do
    local read=ownRead(template);local before=T:Encode(template);local observed=T:Encode(read)
    local diff=T:Compare(read,template)
    check(diff and diff.changed==0 and diff.missing==0 and diff.extra==0,template.id..": identity mismatch")
    check(T:Encode(read)==observed,"Comparison mutated observed ranks/glyphs")
    if template.kind=="character" then
        for kind=1,2 do
            local a,b,c=kind,kind+2,kind+4
            read.glyphs[a],read.glyphs[b],read.glyphs[c]=read.glyphs[c],read.glyphs[a],read.glyphs[b]
        end
        diff=T:Compare(read,template)
        for slot=1,6 do check(not diff.glyphs[slot].different,template.id..": slot order caused a false change") end
        for kind=1,2 do check(diff.glyphTypes[kind].matched==diff.glyphTypes[kind].required,"Set match count incorrect") end
    end
    check(T:Encode(template)==before,"Comparison mutated a reference")
end

reset();local f=T.frame;local score=A.context;local plans=ElvUI_GearLensPlans;local mode=C.mode
local row
for _,b in ipairs(f.library) do if b.template and b.template.id==fury.id then row=b end end
if not row then T:SelectTemplate(fury);T:Live(false,1);for _,b in ipairs(f.library) do if b.template and b.template.key=="WARRIOR" then row=b;fury=b.template;break end end end
check(row,"No reference in the visible library")
local refcode=T:Encode(fury);local calls=#C.calls
row:Fire("OnEnter");check(not T.edit and not T:ComparisonTarget(T:Read(false,1)),"Hover changed editor/target")
check(TooltipText(GameTooltip):find("Shift"),"Hover lacks comparison affordance")
SetModifiers(true,false);row:Fire("OnClick","LeftButton");SetModifiers(false,false)
local target=T:ComparisonTarget(T:Read(false,1));check(target and not T.edit,"Shift-click edited instead of pinned")
check(target~=fury and target.ranks~=fury.ranks,"Pinned target aliases a mutable library row")
check(#C.calls==calls and C.active==1 and C.mode==mode and not C.placed,"Pinning changed native state")
check(A.context==score and ElvUI_GearLensPlans==plans,"Comparison changed score or locked enhancement plan")
check(T:Encode(fury)==refcode,"Pinning mutated the reference")
check(f.compareClear:IsShown() and f.context:GetText():find(target.name,1,true),"Pinned header lacks target name")
check(f.description:GetText():find(target.description,1,true),"Target purpose lost")
check(f.comparisonSummary:GetText():find("Major"),"Glyph summary missing")
check(not f.learn.enabled and not f.discard.enabled,"Comparison exposed learning actions")
local changed=0
for tab,tree in ipairs(f.trees) do for i,b in ipairs(tree.nodes) do if b.node then
    local delta=target.ranks[tab][i]
    check(b.rankValue==0,"Comparison showed preview/target as learned")
    check(b.diffBorder[1]:IsShown()==(delta~=0),"Wrong red border")
    if delta~=0 then changed=changed+1;check(b.delta:GetText():find("+"..delta,1,true),"Missing numerical delta") end
end end end
check(changed==T.comparison.changed,"Header and node differences disagree")
f.trees[1].nodes[1]:Fire("OnClick","LeftButton");check(#C.calls==calls,"Comparison node click spent a talent point")
local nativeMode=C.mode;C.mode="0";T:Refresh()
check(T.comparison and T.comparison.missing==T:Total(target.ranks) and C.mode=="0","Immediate-learning preference changed comparison ranks or mode")
f.trees[1].nodes[1]:Fire("OnClick","LeftButton");check(#C.calls==calls,"Comparison click learned immediately when CVar was off")
C.mode=nativeMode;T:Refresh()
f.trees[1].nodes[1]:Fire("OnEnter");check(TooltipText(GameTooltip):find("Sablon") or TooltipText(GameTooltip):find("Template"),"Talent tooltip lacks target rank")

-- Native preview is not learned. Positive and negative point totals have an
-- independent arithmetic oracle; decreases always require a reset.
C.groups[1].preview=T:Copy(target.ranks);T:Refresh()
check(T.comparison.missing==T:Total(target.ranks) and f.trees[1].nodes[1].rankValue==0,"Pending preview counted as learned")
check(f.comparisonSummary:GetText():find("Preview"),"Pending preview unlabelled")
native(fury,1)
local other=find("ref:1");native(other,1);T:Refresh()
local missing,extra,nodes=0,0,0
for tab,rowRanks in ipairs(other.ranks) do for i,n in ipairs(rowRanks) do
    local d=target.ranks[tab][i]-n;if d~=0 then nodes=nodes+1 end
    missing=missing+math.max(0,d);extra=extra+math.max(0,-d)
end end
check(T.comparison.changed==nodes and T.comparison.missing==missing and T.comparison.extra==extra,"Rank delta arithmetic wrong")
check(T.comparison.reset==(extra>0),"Reset requirement incorrect")

-- Context separation, persistent snapshots and deliberate replacement.
local pinned=T:Encode(target);T:SelectTemplate(fury);T.edit.description="Later library edit"
T:SaveCurrent(true);T:Live(false,1);check(T:Encode(T:ComparisonTarget(T:Read(false,1)))==pinned,"Editing changed a pinned target")
T:Live(false,2);check(not T.comparison and C.active==1,"Spec 2 inherited Spec 1 or activated itself")
check(T:PinComparison(other),"Cannot pin an inactive group")
check(T.comparison.target.id==other.id and C.active==1,"Inactive pin activated/replaced wrong group")
T:Live(false,1);check(T:Encode(T.comparison.target)==pinned,"Spec 1 target lost")
check(not T:PinComparison(find("local:btank")),"Foreign-class comparison accepted")
check(T:Encode(T.comparison.target)==pinned,"Rejected pin altered target")
f.compareClear:Fire("OnClick");check(not T.comparison,"Close did not clear current comparison")
for _,tree in ipairs(f.trees) do for _,b in ipairs(tree.nodes) do check(not b.diffBorder[1]:IsShown() and b.delta:GetText()=="","Closing left stale red markers") end end
T:Live(false,2);check(T.comparison and T.comparison.target.id==other.id,"Closing Spec 1 deleted Spec 2 target")
T:ClearComparison()

-- Same-type glyph sets, missing glyphs, locked levels, unknown target values.
reset();native(fury,1);check(T:PinComparison(fury));local read=T:Read(false,1)
local glyphs=C.glyphs[1]
glyphs[1],glyphs[3],glyphs[5]=glyphs[5],glyphs[1],glyphs[3]
glyphs[2],glyphs[4],glyphs[6]=glyphs[6],glyphs[2],glyphs[4];T:Refresh()
check(T.comparison.glyphTypes[1].matched==3 and T.comparison.glyphTypes[2].matched==3,"Reordered glyph set mismatch")
for _,b in ipairs(f.glyphs) do check(not b.diffBorder[1]:IsShown(),"Glyph reordered into red state") end
local missingGlyph=glyphs[3];glyphs[3]=0;T:Refresh()
check(f.glyphs[3].comparison.target==missingGlyph and f.glyphs[3].comparison.state=="missing","Wrong replacement glyph selected")
check(f.glyphs[3].diffBorder[1]:IsShown() and f.glyphs[3].change:GetText():find("+1",1,true),"Missing glyph has no visual/numeric marker")
local bagCount=2;local g=T.glyphs[missingGlyph];function GetItemCount(item,bank) check(item==g.item and bank==false,"Bag lookup includes bank/wrong item");return bagCount end
f.glyphs[3]:Fire("OnEnter");check(TooltipText(GameTooltip):find("2"),"Bag availability absent")
bagCount=0;local refresh=T.Refresh;T.Refresh=function() error("Bag update rebuilt all talent trees") end
T.events:Fire("OnEvent","BAG_UPDATE",0);T.Refresh=refresh
check(TooltipText(GameTooltip):find("0"),"Bag event did not refresh quantity")
C.glyphLocked=3;T:Refresh();check(f.glyphs[3].comparison.state=="locked" and not f.glyphs[3].diffBorder[1]:IsShown(),"Locked slot marked actionable")
C.glyphLocked=nil
local partial=T:Copy(fury);partial.glyphs[3]=0;partial.glyphs[5]=0;partial.glyphs[2]=0;partial.glyphs[4]=0;partial.glyphs[6]=0
native(fury,1);local partialDiff=T:Compare(T:Read(false,1),partial)
check(partialDiff.glyphTypes[1].unknown==2 and partialDiff.glyphTypes[2].unknown==3,"Unknown target glyphs became empty requirements")
for slot=1,6 do check(not partialDiff.glyphs[slot].different,"Partial target falsely rejects an extra glyph") end
read=T:Read(false,1);read.sockets=nil
local noAPI=T:Compare(read,fury);check(noAPI.glyphUnavailable,"Absent glyph API became missing glyphs")
for slot=1,6 do check(not noAPI.glyphs[slot].different,"Unavailable glyph data marked wrong") end

-- Actual physical glyph changes remain explicit and group guarded while the
-- comparison is visible. A native glyph event advances the fixed target.
native(fury,1);missingGlyph=C.glyphs[1][3];C.glyphs[1][3]=0;T:Refresh();C.glyphCursor=true
function PlaceGlyphInSocket(slot) C.placed=slot;C.glyphs[C.active][slot]=missingGlyph end
check(T:GlyphClick(3,"LeftButton") and C.placed==3,"Comparison blocked physical glyph placement")
T.events:Fire("OnEvent","GLYPH_ADDED",3);check(not f.glyphs[3].diffBorder[1]:IsShown(),"Native glyph event did not update progress")
check(T:Encode(T.comparison.target)==refcode,"Glyph progress changed target")
T:Live(false,2);check(T:PinComparison(other));check(not T:GlyphClick(3,"LeftButton"),"Inactive group glyph changed")

-- Pet disappears even though the client's tab texture is still cached.
T:Live(false,2);C.noPet=true;T:Refresh();check(f.pet.enabled==false,"No pet button stayed enabled")
check(not T:PetKey() and not T:Live(true),"Cached pet metadata opened a phantom tree")
C.noPet=false;T:Refresh();check(f.pet.enabled==true,"Summoned pet did not enable its panel")
local countTalents=GetNumTalents;GetNumTalents=function(tab,inspect,pet) if pet then return nil end;return countTalents(tab,inspect,pet) end
check(not T:PetKey(),"Missing pet enumeration treated as a live tree");GetNumTalents=countTalents
local tabInfo=GetTalentTabInfo
GetTalentTabInfo=function() return "Demon",nil,0,"NonTalentPet" end
GetNumTalents=function(tab,inspect,pet) if pet then error("Invalid non-talent pet tab queried") end;return countTalents(tab,inspect,pet) end
check(not T:PetKey(),"A pet without a talent family requested talent enumeration")
GetTalentTabInfo=tabInfo;GetNumTalents=countTalents
T:Live(true,1);check(T.pet and T.filter=="FEROCITY","Pet panel did not open")
local pet
for _,row in ipairs(T.builtins) do if row.kind=="pet" and row.key=="FEROCITY" then pet=row;break end end
check(T:PinComparison(pet) and T.comparison.read.pet,"Pet comparison absent")
C.noPet=true;T.events:Fire("OnEvent","UNIT_PET","player")
check(not T.pet and T.group==2 and not f.pet.enabled,"Pet dismissal did not restore selected character group")
check(T.comparison and T.comparison.target.id==other.id,"Pet dismissal lost character comparison")
C.noPet=false;T:Live(true,1);check(T.comparison and T.comparison.target.id==pet.id,"Pet target snapshot lost on dismissal")
T:SelectTemplate(pet);T.edit.description="Preserve pet draft on family switch";local draftKey=T.draftKey
C.pet="CUNNING";C.petGroups={};T.events:Fire("OnEvent","UNIT_PET","player")
check(T.pet and T.filter=="CUNNING" and not T.edit and not T.comparison,"Family change retained old pet tree/target")
check(T.drafts[draftKey].description=="Preserve pet draft on family switch","Family change lost the pet draft")
C.pet="FEROCITY";C.petGroups={};T.events:Fire("OnEvent","UNIT_PET","player")
check(T.comparison and T.comparison.target.id==pet.id,"Returning pet family lost its independent target")

-- Native budget, hostile/unknown storage schemas, and real SavedVariables
-- serialization are checked independently of the in-memory target object.
T:Live(false,1);native(fury,1);C.budget=20;check(T:PinComparison(fury));check(T.comparison.overBudget,"Low-level point budget unreported")
C.budget=71
local saved=ElvUI_GearLensTalentCompare;ElvUI_GearLensTalentCompare={schema=999,targets={preserve="yes"}}
check(not T:PinComparison(fury) and ElvUI_GearLensTalentCompare.targets.preserve=="yes","Unknown save schema overwritten")
ElvUI_GearLensTalentCompare=saved
local context=T:ComparisonKey(false,1,"WARRIOR");local validTarget=saved.targets[context]
saved.targets[context]=123;check(not T:ComparisonTarget(T:Read(false,1)) and saved.targets[context]==123,"Malformed saved target crashed or was overwritten")
saved.targets[context]=validTarget
local function serialize(v)
    if type(v)=="table" then local out={"{"};for k,x in pairs(v) do out[#out+1]="["..serialize(k).."]="..serialize(x).."," end;out[#out+1]="}";return table.concat(out)
    elseif type(v)=="string" then return string.format("%q",v) else return tostring(v) end
end
COMPARE_SAVED_LITERAL=serialize(saved)

-- Capture actual rendered Lua widget values for the offline visual review.
ResetTalentClient("WARRIOR",71,1);C.noPet=true;native(other,1);T:Live(false,1);T:PinComparison(fury)
COMPARE_PANEL_WIDGETS={width=f.width,height=f.height,title=f.title:GetText(),context=f.context:GetText(),summary=f.comparisonSummary:GetText(),description=f.description:GetText(),petAvailable=f.pet.enabled,nodes={},glyphs={},library={},groups={},treeTitles={}}
for i,b in ipairs({f.group1,f.group2}) do COMPARE_PANEL_WIDGETS.groups[i]={label=b.label:GetText(),active=b.gearLensActive,selected=b.gearLensSelected} end
for i,tree in ipairs(f.trees) do COMPARE_PANEL_WIDGETS.treeTitles[i]=tree.title:GetText() end
for tab,tree in ipairs(f.trees) do for _,b in ipairs(tree.nodes) do if b.node then
    COMPARE_PANEL_WIDGETS.nodes[#COMPARE_PANEL_WIDGETS.nodes+1]={tab=tab,row=b.node.row,col=b.node.col,name=b.node.name,rank=b.rankValue,max=b.node.max,delta=b.comparison.delta,red=b.diffBorder[1]:IsShown(),x=b.point[4],y=-b.point[5],width=b.width,height=b.height}
end end end
for i,b in ipairs(f.glyphs) do COMPARE_PANEL_WIDGETS.glyphs[i]={label=b.label:GetText(),red=b.diffBorder[1]:IsShown(),change=b.change:GetText(),target=b.comparison.target} end
for _,b in ipairs(f.library) do if b.template then COMPARE_PANEL_WIDGETS.library[#COMPARE_PANEL_WIDGETS.library+1]=b.template.name end end
return checks
