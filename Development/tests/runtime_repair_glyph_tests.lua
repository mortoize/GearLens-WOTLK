local _,A=...
local T,C=A.Talents,TALENT_CLIENT
local checks=0
local function check(v,why) checks=checks+1;assert(v,why) end
local function glyph(name)
    for effect,g in pairs(T.glyphs) do if g.name=="Glyph of "..name then return effect end end
    error("Missing glyph: "..name)
end
local major={glyph("Penance"),glyph("Prayer of Healing"),glyph("Power Word: Shield")}
local minor={glyph("Fortitude"),glyph("Shadowfiend"),glyph("Levitate")}
local kinds={1,2,2,1,2,1}
local values={[1]={major[1],minor[1],minor[2],major[2],minor[3],major[3]},[2]={major[3],minor[3],minor[2],major[1],minor[1],major[2]}}
ResetTalentClient("PRIEST",71,1)
GetGlyphSocketInfo=function(slot,group) return true,kinds[slot],(values[group or C.active] or {})[slot] end
local spellInfo=GetSpellInfo;GetSpellInfo=function(id) if T.glyphs[id] then return T.glyphs[id].name end;return spellInfo(id) end
local template=T:Empty("PRIEST","Native glyph set");template.glyphs={major[1],minor[1],major[2],minor[2],major[3],minor[3]}
local read=T:Read(false,1)
check(read.glyphsKnown,"Known native types were unavailable")
for slot=1,6 do
    check(read.glyphs[slot]==template.glyphs[slot],"Native glyphs were grouped by socket parity")
    check(T.glyphs[read.glyphs[slot]].type==read.sockets[slot].type,"Major/minor metadata mismatched native type")
end
T:Open();T:Live(false,1);check(T:PinComparison(template),"Native glyph comparison cannot be pinned")
check(T.comparison.glyphTypes[1].matched==3 and T.comparison.glyphTypes[2].matched==3,"Identical native glyph sets report differences")
local f=T.frame
check(f.glyphs[5].label:GetText():find("Major") and f.glyphs[5].label:GetText():find("Power Word: Shield",1,true),"Shield still labelled Minor")
check(f.glyphs[4].label:GetText():find("Minor") and f.glyphs[4].label:GetText():find("Shadowfiend",1,true),"Shadowfiend still labelled Major")

local matched,placed,removed,linked
GlyphMatchesSocket=function(slot) matched=slot;return true end
PlaceGlyphInSocket=function(slot) placed=slot end
RemoveGlyphFromSocket=function(slot) removed=slot end
StaticPopup_Show=function(name) C.popup={name=name};return C.popup end
check(T:GlyphClick(5,"LeftButton") and matched==6 and C.popup.data.slot==6,"Glyph placement used display index instead of native index")
kinds[6]=2;StaticPopupDialogs[C.popup.name].OnAccept(C.popup);check(not placed,"Changed native glyph type accepted a stale confirmation")
kinds[6]=1;C.active=2;StaticPopupDialogs[C.popup.name].OnAccept(C.popup);check(not placed,"Glyph confirmation crossed groups")
C.active=1;StaticPopupDialogs[C.popup.name].OnAccept(C.popup);check(placed==6,"Major replacement targeted the wrong native socket")
SetModifiers(true,false);check(T:GlyphClick(4,"RightButton") and C.popup.data.slot==3,"Minor removal used display index")
StaticPopupDialogs[C.popup.name].OnAccept(C.popup);check(removed==3,"Minor removal targeted a major socket")
IsModifiedClick=function() return true end;ChatEdit_GetActiveWindow=function() return {} end
ChatEdit_InsertLink=function(link) linked=link end;GetGlyphLink=function(slot,group) return "glyph:"..slot..":"..group end
T:GlyphClick(5,"LeftButton");check(linked=="glyph:6:1","Chat link uses a display index")
IsModifiedClick=nil;ChatEdit_GetActiveWindow=nil;SetModifiers(false,false)
values[1][6]=0;placed=nil;T:GlyphClick(5,"LeftButton");check(placed==6,"Empty native major socket placement failed")
values[1][6]=major[3]

-- Every possible arrangement of three native Major and three native Minor
-- sockets, including group 2, must normalize to the same portable GLT1 schema.
for a=1,4 do for b=a+1,5 do for c=b+1,6 do
    local list={};for slot=1,6 do list[slot]=(slot==a or slot==b or slot==c) and 1 or 2 end
    kinds=list;local mi,ni=1,1
    for slot=1,6 do if kinds[slot]==1 then values[2][slot]=major[mi];mi=mi+1 else values[2][slot]=minor[ni];ni=ni+1 end end
    read=T:Read(false,2)
    for slot=1,6 do check(read.glyphs[slot]==template.glyphs[slot] and read.sockets[slot].type==(slot%2==1 and 1 or 2),"Native layout/group normalization failed") end
    local diff=T:Compare(read,template);check(diff.glyphTypes[1].matched==3 and diff.glyphTypes[2].matched==3,"Slot layout changed set comparison")
end end end
kinds={1,2,2,1,2,1};kinds[3]=nil
read=T:Read(false,1);check(read and not read.glyphsKnown,"Unknown socket type erased talents or became a guessed type")
T:Live(false,1);check(not T:GlyphClick(6,"LeftButton"),"Unknown native socket allowed glyph application")
local diff=T:Compare(read,template);check(diff.glyphUnavailable and diff.glyphs[6].state=="unavailable" and not diff.glyphs[6].different,"Unknown glyph type became a false replacement")
return checks
