local _,A=...
local T=A.Talents
local C=TALENT_CLIENT
local checks=0
local function check(value,why) checks=checks+1;assert(value,why) end
local function find(id) for _,r in ipairs(T.builtins) do if r.id==id then return r end end end
local hunter=find('local:mm-raid');check(hunter,'Prior Hunter guide preset missing')
ResetTalentClient('HUNTER',71,1);T.transaction=nil;T:Live(false,1)
C.groups[1]={ranks=T:Copy(hunter.ranks),preview=T:Copy(hunter.ranks)}
C.glyphs[1]=T:Copy(hunter.glyphs)
local read,err=T:Read(false,1)
check(read and not read.learningBlocked,err or 'Four-value prerequisites broke native Hunter read')
check(T:Total(read.ranks)==71 and read.budget==71,'Learned Hunter ranks lost')
T:Open();T:Live(false,1);local f=T.frame
check(f.context:GetText():find('71/71'),'Observed UI is empty or reports 0/0')
local icons=0
for _,tree in ipairs(f.trees) do for _,b in ipairs(tree.nodes) do if b.node and b.rankValue>0 then icons=icons+1 end end end
check(icons>20,'Learned talent icons disappeared')
for i=1,6 do check(read.glyphs[i]==hunter.glyphs[i] and read.glyphs[i]>0,'Observed glyph slot lost') end
local originalFilter=T.filter;f.class:Fire('OnClick','LeftButton')
check(T.filter==originalFilter and T.filter=='HUNTER','Context label cycled to a foreign class')
T:SelectTemplate(find('local:btank'))
check(not T.edit and T.filter=='HUNTER','DK template replaced Hunter editor')
for _,row in ipairs(T:Library()) do check(row.key=='HUNTER','Unfiltered library suggests a foreign class') end
T.showHistorical=nil
for _,template in ipairs(T.builtins) do
 if template.kind=='character' and template.status~='historical' then
  for slot=1,6 do check((template.glyphs[slot] or 0)>0,template.id..' has an empty default glyph slot') end
 end
 if template.status=='guide' then check(template.proof and template.guideFile,'Prior guide provenance lost') end
end
for _,row in ipairs(T:Library('HUNTER')) do check(row.status~='historical','Incomplete research sample shown as a default recommendation') end
T.showHistorical=true;local historical=false
for _,row in ipairs(T:Library('HUNTER')) do if row.status=='historical' then historical=true end end
check(historical,'Historical research became inaccessible');T.showHistorical=nil

-- Unknown learning dependency: preserve observed data, refuse mutation.
local nativePrereqs=GetTalentPrereqs
GetTalentPrereqs=function(...) return 99,99,false,false end
read=T:Read(false,1)
check(read and read.learningBlocked and T:Total(read.ranks)==71,'Dependency failure erased observed ranks')
check(read.glyphs[1]==hunter.glyphs[1],'Dependency failure erased observed glyphs')
check(not T:Guard(false,1),'Unresolved prerequisite allowed learning')
GetTalentPrereqs=nativePrereqs

-- Multiple four-value prerequisites, including false/nil availability flags.
GetTalentPrereqs=function(tab,index,inspect,pet,group)
 local a,b,c,d=nativePrereqs(tab,index,inspect,pet,group)
 if a then return a,b,false,nil,a,b,nil,nil end
end
read=T:Read(false,1);check(read and not read.learningBlocked,'Multiple native prerequisite records parsed incorrectly')
GetTalentPrereqs=nativePrereqs

-- Direct hand editing with no template in both native modes.
for _,mode in ipairs({0,1}) do
 ResetTalentClient('HUNTER',1,mode);T.transaction=nil;T:Live(false,1)
 f.trees[1].nodes[1]:Fire('OnClick','LeftButton')
 read=T:Read(false,1)
 check(not T.edit,'Hand editing unexpectedly required a template')
 check(T:Total(mode==1 and read.preview.ranks or read.ranks)==1,'Direct native click failed')
 if mode==1 then T:Discard() else T:CheckTransaction(.1) end
end

-- Original pet enumeration may contain nil-name alternatives (Dash / Dive).
ResetTalentClient('FEROCITY',16,1);T.transaction=nil;T:Live(true,1)
local nativeInfo,nativeCount=GetTalentInfo,GetNumTalents
GetNumTalents=function(tab,inspect,pet) return nativeCount(tab,inspect,pet)+(pet and 1 or 0) end
GetTalentInfo=function(tab,index,inspect,pet,group)
 if pet then if index==1 then return nil end;index=index-1 end
 return nativeInfo(tab,index,inspect,pet,group)
end
GetTalentPrereqs=function(tab,index,inspect,pet,group)
 if pet then if index==1 then return end;index=index-1 end
 return nativePrereqs(tab,index,inspect,pet,group)
end
read=T:Read(true,1);check(read and read.key=='FEROCITY' and not read.learningBlocked,'Inactive pet alternative erased the active pet tree')
GetTalentInfo=nativeInfo;GetNumTalents=nativeCount;GetTalentPrereqs=nativePrereqs
local petKey=T.PetKey;T.PetKey=function() end
check(not T:Read(true,1),'Missing pet fell through to character talent data');T.PetKey=petKey

-- Current/preview tooltips retain native context for learned ranks.
ResetTalentClient('HUNTER',71,1);T:Live(false,1);T:SelectTemplate(hunter)
check(T.edit and T.edit.key=='HUNTER','Guide Hunter template not selectable')
check(T.edit.glyphs[1]>0 and T.edit.glyphs[3]>0 and T.edit.glyphs[5]>0,'Guide major glyphs missing')
for _,template in ipairs(T.builtins) do
 if template.status=="guide" and template.key=="SHAMAN" then
  for _,effect in ipairs(template.glyphs) do check(not T.glyphs[effect].name:find("Thunderstorm"),"Elemental-only minor borrowed for a different spec") end
 end
end
return checks
