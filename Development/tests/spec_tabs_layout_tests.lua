local _,A=...
local T=A.Talents;local C=TALENT_CLIENT;local E=ElvUI[1];local checks=0
local function check(v,message) checks=checks+1;assert(v,message) end
local function seed(template,group)
    C.groups[group]={ranks=T:Copy(template.ranks),preview=T:Copy(template.ranks)}
end
local disc,holy
for _,build in ipairs(T.builtins) do
    if build.key=="PRIEST" and build.status=="reference" then
        for _,id in ipairs(build.profiles) do if id=="DISC" then disc=disc or build elseif id=="HOLYPR" then holy=holy or build end end
    end
end
check(disc and holy,"Priest reference fixtures missing")
ResetTalentClient("PRIEST",71,1);seed(holy,1);seed(disc,2);C.active=2
T:Live(false,1);T:Open();local f=T.frame
check(f.group1.label:GetText()=="Holy" and f.group2.label:GetText()=="Disc","Tabs still show ordinal labels or wrong group")
check(f.group2.gearLensActive and not f.group1.gearLensActive,"Viewed inactive group stole active border")
check(f.group1.gearLensSelected and not f.group2.gearLensSelected,"Viewed group is not separately marked")
for _,line in ipairs(f.group2.activeBorder) do check(line:IsShown(),"Active gold border incomplete") end
for _,line in ipairs(f.group1.activeBorder) do check(not line:IsShown(),"Inactive group has active border") end
check(f.group1.selectedLine:IsShown() and not f.group2.selectedLine:IsShown(),"Blue selection underline incorrect")
check(f.title:GetText():find("|cffd7b56dGear|r|cff76b8e7Lens|r",1,true),"Talent title lost shared gold/blue brand")
check(f.trees[1].title.color[1]==215/255 and f.group1.label.color[1]==118/255,"Header/selection use inconsistent colors")
f.group2:Fire("OnEnter");check(TooltipText(GameTooltip):find("Spec 2",1,true) and TooltipText(GameTooltip):find("Disc",1,true),"Named tab tooltip lost group identity")
check(C.active==2,"Viewing or hover activated a spec")
C.groups[1].preview=T:Copy(disc.ranks);T:Refresh()
check(f.group1.label:GetText()=="Holy","Preview renamed the learned spec")
seed(holy,2);T:Refresh()
check(f.group1.label:GetText()=="Holy (1)" and f.group2.label:GetText()=="Holy (2)","Duplicate spec names are ambiguous")
seed(T:Empty("PRIEST"),2);T:Refresh();check(f.group2.label:GetText()==T:Text("Üres","Empty"),"Empty tree invented a spec")
local groups=GetNumTalentGroups;GetNumTalentGroups=function() return 1 end;C.active=1;T:Live(false,1)
check(f.group2.enabled==false and f.group2.label:GetText()==T:Text("Zárolt","Locked") and not f.group2.gearLensActive,"Locked group was named/activated")
GetNumTalentGroups=groups
local nativeInfo=GetTalentTabInfo
local expected={PRIEST={"Disc","Holy","Shadow"},WARRIOR={"Arms","Fury","Prot"},PALADIN={"Holy","Prot","Ret"},
    HUNTER={"BM","MM","Survival"},ROGUE={"Assa","Combat","Sub"},SHAMAN={"Elemental","Enhance","Resto"},
    MAGE={"Arcane","Fire","Frost"},WARLOCK={"Affli","Demo","Destro"},DRUID={"Balance","Feral","Resto"},DEATHKNIGHT={"Blood","Frost","Unholy"}}
for class,names in pairs(expected) do
    ResetTalentClient(class,71,1)
    for dominant=1,3 do
        GetTalentTabInfo=function(tab,inspect,pet,group)
            check(inspect==false and pet==false and group==1,"Label queried wrong talent context")
            return T.trees[class][tab].name,nil,tab==dominant and 51 or 0,"Native"
        end
        check(T:GroupLabel(1)==names[dominant],"Class tree name is wrong: "..class)
    end
end
GetTalentTabInfo=nativeInfo;ResetTalentClient("PRIEST",71,1);seed(holy,1);seed(disc,2);T:Live(false,1)
for _,b in ipairs({f.group1,f.group2,f.mode,f.activate}) do
    local left,right=b.label.points.LEFT,b.label.points.RIGHT
    check(left and right and left[2]==b and right[2]==b and left[5]==0 and right[5]==0 and left[4]>0 and right[4]<0,"Label is not bounded on both sides at the vertical center")
    check(b.label.height==24,"Button label height differs from button")
end
local first=f.trees[1].nodes[1];check(first.rank.point[1]=="BOTTOMRIGHT","Talent rank can overflow the icon bottom")
check(-first.point[5]>=140 and -f.trees[1].title.point[5]==118,"Tree starts inside the header region")
for _,tree in ipairs(f.trees) do for _,b in ipairs(tree.nodes) do if b.node then
    check(-b.point[5]+b.height<=476,"Talent overlaps the glyph row")
end end end
check(not f.trees[1].title:GetText():find("%?"),"Tree comparison retains a missing symbol")
local width,height=UIParent.GetWidth,UIParent.GetHeight
UIParent.GetWidth=function() return 320 end;UIParent.GetHeight=function() return 240 end
f.gearLensMoved=nil;T:Open()
check(f.width*f.scale<=296.001 and f.height*f.scale<=216.001,"Panel does not fit a small parent")
check(f.point[1]=="CENTER" and f.point[2]==UIParent and f.point[3]=="CENTER","Center anchor depends on an implicit relative frame")
f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",20,-20);f:Fire("OnDragStop")
UIParent.GetWidth=function() return 1920 end;UIParent.GetHeight=function() return 1080 end;T:Open()
check(f.point[1]=="TOPLEFT" and f.point[4]==20,"Fit discarded a manually moved window")
A:OpenOwnAudit();check((A.panel.point[2]==UIParent or A.panel.point[2]==A.uiPositions.audit.anchor) and A.panel.scale==1,"Audit is not attached to its UIParent/native mover geometry")
UIParent.GetWidth=width;UIParent.GetHeight=height
local gold=f.trees[1].title.color[1];E.db.general.fontSize=14;E:UpdateFontTemplates()
check(f.trees[1].title.color[1]==gold and f.group1.label.color[1]==118/255,"Profile refresh erased semantic color roles")
return checks
