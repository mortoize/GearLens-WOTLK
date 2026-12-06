local _,A=...
local T=A.Talents;local n=0
local function check(value,message)n=n+1;assert(value,message)end
check(getmetatable(CreateFrame("Frame")).__index.SetShown==nil,"Test accidentally adds unsupported SetShown")
ResetTalentClient("WARRIOR",71,1)
A:LauncherClick("RightButton")
local f=T.frame
check(f and f:IsShown(),"Minimap right click must open talent editor on original frames")
A:LauncherClick("RightButton");check(not f:IsShown(),"Second right click closes the editor")
A:LauncherClick("RightButton");check(f:IsShown(),"Repeated launcher opening stays supported")
for _,class in ipairs({"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","DEATHKNIGHT","SHAMAN","MAGE","WARLOCK","DRUID"})do
    ResetTalentClient(class,71,1);T:Live(false,1);T:Open()
    for _,b in ipairs(f.library)do check(b:IsShown()==(b.template~=nil),"Template row visibility differs from library")end
    for _,tree in ipairs(f.trees)do for _,b in ipairs(tree.nodes)do
        check(b:IsShown()==(b.node~=nil),"Talent node visibility differs from native tree")
    end end
    for _,b in ipairs(f.glyphs)do check(b:IsShown(),"Character glyph controls must be visible")end
    check(not f.compareClear:IsShown()and not f.comparisonDetails:IsShown(),"Unpinned comparison must stay hidden")
end
ResetTalentClient("WARRIOR",71,1);T:Live(false,1)
local template=T:Library("WARRIOR")[1];check(template~=nil,"Warrior reference is available")
local ok,err=T:PinComparison(template);check(ok,err or "Cannot pin reference")
check(f.compareClear:IsShown()and f.comparisonDetails:IsShown(),"Pinned comparison controls must show")
T:ClearComparison();check(not f.compareClear:IsShown()and not f.comparisonDetails:IsShown(),"Clearing comparison hides both controls")
T:SelectTemplate(template);T:ChooseGlyph(1)
local picker=T.glyphDialog
picker.page=math.floor((#picker.choices-1)/10);T:RefreshGlyphPicker()
for i,b in ipairs(picker.rows)do check(b:IsShown()==(picker.choices[picker.page*10+i]~=nil),"Last glyph page retains stale choices")end
T:Dialog("import");check(T.dialog.accept:IsShown(),"Import accept button must show")
T:Dialog("export","fixture payload");check(not T.dialog.accept:IsShown(),"Export must hide import action")
check(T.dialog.box:GetText()=="fixture payload","Visibility change must preserve export text")
T.dialog:Hide();picker:Hide()
ResetTalentClient("HUNTER",71,1);T:Live(true)
for _,b in ipairs(f.glyphs)do check(not b:IsShown(),"Pet view must hide character glyphs")end
T:Live(false,1)
for _,b in ipairs(f.glyphs)do check(b:IsShown(),"Returning to character restores glyph controls")end
check(getmetatable(CreateFrame("Frame")).__index.SetShown==nil,"Addon must not monkey-patch frame prototypes")
return n
