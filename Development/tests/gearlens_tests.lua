local _,A=...
local count=0
local function check(v,msg) count=count+1;assert(v,msg or ("check "..count)) end
local function near(x,y) check(x and y and math.abs(x-y)<0.00001,tostring(x).." ~= "..tostring(y)) end
local function link(id,enchant,gem,suffix,name)
    return "|cffa335ee|Hitem:"..id..":"..(enchant or 0)..":"..(gem or 0)..":0:0:0:"..(suffix or 0)..":0:80|h["..(name or "Item"..id).."]|h|r"
end
local function item(id) return assert(A:Item(link(id))) end
local function bothText(t)
    local lines={}
    for i=1,t:NumLines() do
        for _,side in ipairs({"Left","Right"}) do
            local r=_G[t:GetName().."Text"..side..i]
            if r and r:GetText() then lines[#lines+1]=r:GetText() end
        end
    end
    return table.concat(lines,"\n")
end
local function context(class,equipped)
    return {own=true,class=class or "PRIEST",level=80,faction=1,skills={},equipped=equipped or {}}
end
local function fixture(id,inv,s,extra)
    local m={c=4,sub=0,inv=inv,mask=4294967295,faction=0,level=80,limit=0,unique=false,set=0,special=false,s=s,sockets={},bonus={},q=4}
    for k,v in pairs(extra or {}) do m[k]=v end
    A.items[id]=m;return item(id)
end
check(#A.profiles==33,"33 profiles")
local classes=0;for _ in pairs(A.byClass) do classes=classes+1 end;check(classes==10)
check(A.initialized and ElvUI[1].GearLens==A)
check(A.card.template=="Default","Native ElvUI fallback template")
for _,p in ipairs(A.profiles) do check(A:Divisor(p)>0,p.id) end
local disc,holy,shadow=A.byID.DISC,A.byID.HOLYPR,A.byID.SHADOW
local c=context()

-- Real native item identities, restrictions and no alias double counting.
check(item(50731).meta.sub==10,"Archus is staff")
check(item(50664).meta.limit==item(50008).meta.limit,"normal/HC category")
check(A:SlotConflict(item(50664),11,context(nil,{[11]=link(40719),[12]=link(50008)})))
check(not A:SlotConflict(item(50664),12,context(nil,{[11]=link(40719),[12]=link(50008)})))
check(not A:Eligible(item(50672),A.byID.ASSA,context("ROGUE")),"Assassination sword")
check(A:Eligible(item(50621),A.byID.ASSA,context("ROGUE")),"Assassination dagger")
check(A.items[50065].s.bv==395 and A.items[50729].s.bv==427,"block value once")
check(not A:Item(link(50664,0,0,12)),"random suffix must not use base facts")
check(not A:Item("spell:17"))
check(not A:Item(link(999999)))
near(A:Weighted({sp=100,heal=100},disc),130)
near(A:Weighted({sp=100,damage=150},shadow),150)
near(A:Weighted({health=10},disc),disc.weights.sta)

local low=fixture(990001,11,{sp=100,int=20})
local high=fixture(990002,11,{sp=120,int=24})
local blocked=fixture(990003,1,{sp=100},{c=4,sub=4})
check(not A:Eligible(blocked,disc,c),"cloth class cannot plate")
blocked.meta.sub=1;blocked.meta.mask=8
check(not A:Eligible(blocked,disc,c),"class mask")
blocked.meta.mask=4294967295;blocked.meta.faction=2
check(not A:Eligible(blocked,disc,c),"wrong faction")
check(A:Eligible(blocked,disc,{own=false}),"other-class reference ignores own faction")
blocked.meta.faction=0;blocked.meta.level=81
check(not A:Eligible(blocked,disc,c),"required level")

local r=A:Compare(high,low,11,disc,c)
near(r.pct,20);check(r.status=="upgrade")
r=A:Compare(low,high,11,disc,c);near(r.pct,-100/6);check(r.status=="downgrade")
r=A:Compare(low,low,11,disc,c);near(r.delta,0);check(r.status=="equal")
local zero=fixture(990004,11,{})
r=A:Compare(high,zero,11,disc,c);check(not r.pct and r.status=="upgrade","zero baseline")
high.meta.unique=true
check(not A:Compare(high,low,12,disc,context(nil,{[11]=link(high.id)})),"unique equip")
high.meta.unique=false
check(not A:Compare(high,low,1,disc,c),"wrong slot")

-- Existing gems are stripped conceptually; both pieces get the same policy.
low.meta.sockets={2,4};high.meta.sockets={2,4};high.meta.s=low.meta.s
local gemmed=A:Item(link(low.id,0,40113))
near(A:Score(low,disc,c),A:Score(gemmed,disc,c))
r=A:Compare(high,gemmed,11,disc,c);near(r.delta,0)
local socketBase=A:GemValue(low,disc,c)
low.meta.inv=9;local bs=context();bs.skills[2]=400
check(A:GemValue(low,disc,bs)>A:GemValue(low,disc,c),"BS sockets")
low.meta.inv=11
low.meta.sockets={1,2};local _,meta=A:GemValue(low,disc,c);check(meta)
low.meta.sockets={}

-- Exact same known enchant pool on each side: actual existing enchants don't fake gain.
A.enchants[99901]={{type=11,kind=0,prof=0,s={sp=30}}}
A.enchants[99902]={{type=11,kind=0,prof=0,s={sp=10}}}
A.enchants[99903]={{type=13,kind=4,prof=0,s={sp=81}}}
high.meta.sockets={};high.meta.s=low.meta.s
local enchLow=A:Item(link(low.id,99901));local enchHigh=A:Item(link(high.id,99902))
r=A:Compare(enchHigh,enchLow,11,disc,c);near(r.delta,0)
check(not A:Compare(A:Item(link(high.id,99999)),low,11,disc,c),"unknown enchant")
near(A:EnchantValue(99901,low,disc,c),39)
A.enchants[99904]={{type=11,kind=0,prof=3,s={sp=30}}}
check(not A:EnchantValue(99904,low,disc,c),"profession enchant forbidden")
local enchanter=context();enchanter.skills[3]=400
near(A:EnchantValue(99904,low,disc,enchanter),39)

local staff=fixture(990005,17,{sp=200},{c=2,sub=10})
local mh=fixture(990006,21,{sp=100},{c=2,sub=4})
local oh=fixture(990007,23,{sp=100})
local pair=context(nil,{[16]=link(mh.id),[17]=link(oh.id)})
check(not A:EnchantValue(99903,mh,disc,c),"staff enchant on one hand")
near(A:EnchantValue(99903,staff,disc,c),81*1.3)
r=A:Compare(staff,mh,16,disc,pair);near(r.delta,0);check(r.clearsOffhand,"2H must replace both slots")
pair.equipped[16]=link(staff.id);pair.equipped[17]=nil
check(not A:Compare(oh,oh,17,disc,pair),"offhand needs free main hand")
local tg=context("WARRIOR",{[16]=link(staff.id),[17]=link(staff.id)});tg.titansGrip=true
staff.meta.sub=8;staff.meta.s={str=100,dps=200}
r=A:Compare(staff,staff,17,A.byID.FURY,tg);check(r and not r.clearsOffhand,"Titan's Grip offhand")
staff.meta.sub=10;staff.meta.s={sp=200}
check(A.gems[41285] and A.gems[41398] and A.gems[41380] and A.gems[41401],"all generic meta facts")
local special=fixture(990008,11,{sp=100},{special=true})
r=A:Compare(special,low,11,disc,c);check(r.partial,"proc caveat")
A.enchants[99905]={{type=11,kind=0,prof=0,s={}}}
r=A:Compare(A:Item(link(high.id,99905)),low,11,disc,c);check(r.partial,"proc enchant caveat")

-- Default rows: own class only, bounded count, shared font, no extra control panel.
MOCK_EQUIPPED[11]=link(low.id,0,0,0,"Old ring")
MOCK_EQUIPPED[12]=link(40719,0,0,0,"Other ring")
A:RefreshContext()
SetModifiers(false,false)
GameTooltip:SetHyperlink(link(high.id,0,0,0,"New ring"));GameTooltip:Show()
local text=bothText(GameTooltip)
check(text:find("Disc",1,true) and text:find("Holy",1,true) and text:find("Shadow",1,true))
check(not text:find("Fury",1,true) and not text:find("Shaman",1,true),"own class only")
check(GameTooltip:NumLines()==4,"one row per own spec; no repeated helper line")
check(GameTooltipTextLeft2.font[1]=="InheritedFont","ElvUI font")
local owner=GameTooltip:GetOwner()
for i=1,20 do GameTooltip:Fire("OnTooltipSetItem") end
check(GameTooltip:NumLines()==4,"no repeated hook duplicates")
check(GameTooltip:GetOwner()==owner,"preserve owner")
check(not A.card:IsShown())
SetModifiers(false,true);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED")
check(A.card:IsShown() and A.card.gearLensParent==GameTooltip,"Alt class card")
check(TooltipText(A.card):find("Priest",1,true) and TooltipText(A.card):find("Shaman",1,true))
check(GameTooltip:NumLines()==4,"Alt doesn't grow main tooltip")
SetModifiers(false,false);A.events:Fire("OnEvent","MODIFIER_STATE_CHANGED")
check(not A.card:IsShown(),"Alt release hides card")
GameTooltip:SetHyperlink("spell:17");check(GameTooltip:NumLines()==1,"unknown item untouched")
GameTooltip:SetHyperlink(link(high.id));check(GameTooltip:NumLines()==4,"clear resets block")

-- Native worn tooltip can expose the candidate link. Resolve from title + equipped slots.
ShoppingTooltip1.nativeTitle="Old ring"
SetModifiers(true,false)
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
ShoppingTooltip1:Show()
text=bothText(ShoppingTooltip1)
check(text:find("Jelölt / viselt",1,true) and text:find("Discipline",1,true) and text:find("=",1,true),"native candidate direction")
local lineCount=ShoppingTooltip1:NumLines()
for i=1,20 do A:DrawComparison(ShoppingTooltip1) end
check(ShoppingTooltip1:NumLines()==lineCount,"no comparison duplicates")
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
check(ShoppingTooltip1:NumLines()==lineCount,"repeated native setter")
MOCK_EQUIPPED[12]=link(high.id,0,0,0,"Old ring");A:RefreshContext()
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
text=TooltipText(ShoppingTooltip1)
check(text:find("nincs biztos összevetés",1,true),"ambiguous variants must not guess")
ShoppingTooltip1.nativeLink=MOCK_EQUIPPED[11]
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
check(TooltipText(ShoppingTooltip1):find("Jelölt /",1,true),"actual baseline link resolves ambiguity")
ShoppingTooltip1.nativeLink=nil
MOCK_EQUIPPED[12]=MOCK_EQUIPPED[11];A:RefreshContext()
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
check(TooltipText(ShoppingTooltip1):find("Jelölt /",1,true),"identical full links safe")
SetModifiers(false,false)
ShoppingTooltip2.nativeTitle="Old ring"
ShoppingTooltip2:SetHyperlinkCompareItem(link(high.id),1,false,GameTooltip)
check(ShoppingTooltip2:NumLines()==2,"no Shift means no scoring rows")

-- Late optional addon tooltip gets hooked; no hidden scanners are touched.
local late=CreateFrame("GameTooltip","MerfinAtlasLootTooltip")
A.events:Fire("OnEvent","ADDON_LOADED","MerfinAtlasLoot")
late:SetHyperlink(link(high.id));check(late:NumLines()==4,"Merfin tooltip hooked")
local hidden=CreateFrame("GameTooltip","SomeHiddenScanTooltip")
hidden:SetHyperlink(link(high.id));check(hidden:NumLines()==1,"scanner untouched")
late:Show();SetModifiers(false,true);A:RefreshAlt(late)
late:Hide();A.altLifecycle:Fire("OnUpdate",.016);check(not A.card:IsShown(),"parent hide closes class card")
check(A.events.events.PLAYER_EQUIPMENT_CHANGED and A.events.events.SKILL_LINES_CHANGED)

-- Options are built only when ElvUI's configuration addon is loaded.
local E=ElvUI[1]
check(not E.Options.args.gearLens,"options not allocated at login")
A.events:Fire("OnEvent","ADDON_LOADED","ElvUI_OptionsUI")
local options=E.Options.args.gearLens
check(options and options.args.classes.args.PRIEST,"ElvUI options integration")
local originalOptions=options;A:InsertOptions();check(E.Options.args.gearLens==originalOptions,"options reused")
local d=A:Settings().details
check(d.mode=="all" and d.classes.PRIEST and d.specs.DISC,"default visibility")
check(ElvUI[4].gearLens==A.defaults,"ElvUI profile defaults")
local classOptions=options.args.classes.args
local display={}
for _,section in pairs(options.args.detail.args)do
    for id,option in pairs(section.args or {})do display[id]=option end
end
local filters=options.args.classes.args.sectionFilters.args
filters.own.func()
for class in pairs(A.byClass) do check(d.classes[class]==(class=="PRIEST"),"own class selector "..class) end
classOptions.SHAMAN.args.sectionClass.args.enabled.set(nil,true)
check(d.classes.SHAMAN and d.classes.PRIEST,"separate class closures")
classOptions.SHAMAN.args.sectionClass.args.specs.set(nil,"ELE",false)
check(not d.specs.ELE and d.specs.DISC,"separate spec closures")
check(classOptions.SHAMAN.args.sectionClass.args.specs.values().ELE=="Elemental")
filters.all.func()
for class in pairs(A.byClass) do check(d.classes[class],"all classes") end
for _,p in ipairs(A.profiles) do check(d.specs[p.id],"all specs") end
filters.own.func()
classOptions.PRIEST.args.sectionClass.args.specs.set(nil,"HOLYPR",false)
display.mode.set(nil,"all")
local filtered=A:ClassRows(high,{own=false,level=80,skills={},equipped={}},d)
check(#filtered==2 and ((filtered[1].p.id=="DISC" and filtered[2].p.id=="SHADOW") or (filtered[1].p.id=="SHADOW" and filtered[2].p.id=="DISC")),"all chosen specs only")
display.mode.set(nil,"best")
filtered=A:ClassRows(high,{own=false,level=80,skills={},equipped={}},d)
check(#filtered==1 and filtered[1].p.id~="HOLYPR","best from enabled subset")
classOptions.PRIEST.args.sectionClass.args.specs.set(nil,"DISC",false)
filtered=A:ClassRows(high,{own=false,level=80,skills={},equipped={}},d)
check(#filtered==1 and filtered[1].p.id=="SHADOW","excluded profiles do not win")

local function cardText()
    local lines={}
    for i=1,A.card:NumLines() do
        for _,side in ipairs({"Left","Right"}) do
            local r=_G[A.card:GetName().."Text"..side..i]
            if r and r:GetText() then lines[#lines+1]=r:GetText() end
        end
    end
    return table.concat(lines,"\n")
end
GameTooltip:SetHyperlink(link(high.id));GameTooltip:Show()
SetModifiers(false,true);A:ApplySettings()
text=cardText()
check(text:find("Shadow",1,true) and not text:find("Disc",1,true) and not text:find("Shaman",1,true),"visible detail filtering")
check(bothText(GameTooltip):find("Disc",1,true),"detail filter leaves own default scores alone")
classOptions.PRIEST.args.sectionClass.args.specs.set(nil,"DISC",true)
classOptions.PRIEST.args.sectionClass.args.specs.set(nil,"SHADOW",false)
A.claims[high.id]={[disc.source]={1,1}}
A:ApplySettings();check(cardText():find("BiS*",1,true),"detail badge visible")
display.showBadges.set(nil,false)
check(not cardText():find("BiS*",1,true),"badges and their legend hidden")
display.showScores.set(nil,false)
check(not cardText():find("Statpont",1,true),"score label hidden")
check(not display.showNotes and not display.showReasons,"paragraph controls removed")
check(not cardText():find("Proc / set",1,true),"no explanation paragraphs")
display.enabled.set(nil,false)
check(not A.card:IsShown(),"detail toggle applies immediately")
check(not bothText(GameTooltip):find("Alt: classok",1,true),"disabled detail hint removed")
display.reset.func();d=A:Settings().details
check(d.enabled and d.showScores and d.showBadges and d.mode=="all","reset")
check(A.card:IsShown(),"enabled detail immediately restored")
check(A.defaults.details.mode=="all" and A.defaults.details.specs.ELE,"defaults were not mutated")

-- The settings follow the current ElvUI profile; false selections survive merging.
local firstProfile=E.db
E.db={gearLens={details={classes={PRIEST=false},specs={DISC=false}}}}
E:UpdateAll()
check(not A:Settings().details.classes.PRIEST and not A:Settings().details.specs.DISC,"profile false values survive")
check(A:Settings().details.classes.SHAMAN and A:Settings().details.mode=="all","new default fields filled")
E.db=firstProfile;E:UpdateAll()
check(A:Settings().details.classes.PRIEST,"profile switch restores selections")

-- All 33 profiles remain compact (two specs per row); filtering does not change scores.
local broad=fixture(990010,2,{str=20,agi=20,sta=20,int=20,sp=100,ap=30,crit=20})
filters.all.func();display.mode.set(nil,"all")
GameTooltip:SetHyperlink(link(broad.id));A:ApplySettings()
check(#A:ClassRows(broad,{own=false,level=80,skills={},equipped={}},A:Settings().details)==33)
check(A.card:NumLines()==34,"one header and exactly one row per selected profile")
for i=2,A.card:NumLines() do
    local l=_G[A.card:GetName().."TextLeft"..i]:GetText()
    local r=_G[A.card:GetName().."TextRight"..i]:GetText()
    check(l:find(" / ",1,true) and r and r:find("%d"),"aligned class/spec and score columns")
end
display.reset.func()

-- Idle has no per-frame handler; unresolved native data gets at most ten attempts.
SetModifiers(false,false)
A.events:Fire("OnUpdate",0.2)
check(not A.events.scripts.OnUpdate,"no idle polling")
SetModifiers(true,false)
ShoppingTooltip1.nativeTitle="Unresolved title"
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
check(A.events.scripts.OnUpdate,"pending comparison starts bounded retry")
for i=1,20 do A.events:Fire("OnUpdate",0.2) end
check(ShoppingTooltip1.gearLensCompare.attempts==10,"retry bound")
check(not A.events.scripts.OnUpdate,"retry polling stops")
SetModifiers(false,false)

-- Global quality filters cover normal/Alt/candidate Shift rows; old gear stays comparable.
local qualityOptions=options.args.quality.args.sectionQualities.args.qualities
check(qualityOptions.get(nil,2) and qualityOptions.get(nil,3) and qualityOptions.get(nil,4) and qualityOptions.get(nil,5))
check(item(50731).meta.q==4 and item(49623).meta.q==5,"native quality facts")
local green=fixture(990011,11,{sp=20},{q=2,level=20})
local blue=fixture(990012,11,{sp=30},{q=3,level=20})
local orange=fixture(990013,11,{sp=40},{q=5,level=20})
for _,it in ipairs({green,blue,high,orange}) do
    GameTooltip:SetHyperlink(link(it.id));check(bothText(GameTooltip):find("Disc",1,true),"included quality "..it.meta.q)
    qualityOptions.set(nil,it.meta.q,false)
    check(not bothText(GameTooltip):find("Disc",1,true),"visible quality filter applies immediately")
    GameTooltip:SetHyperlink(link(it.id));check(GameTooltip:NumLines()==1,"filtered item adds zero rows")
    SetModifiers(false,true);A:ApplySettings();check(not A.card:IsShown(),"filtered Alt hidden")
    SetModifiers(false,false)
    qualityOptions.set(nil,it.meta.q,true)
end
qualityOptions.set(nil,2,false);qualityOptions.set(nil,3,false)
check(not A:Settings().qualities[2] and not A:Settings().qualities[3] and A:Settings().qualities[4],"independent quality closures")
MOCK_EQUIPPED[11]=link(blue.id,0,0,0,"Blue ring");MOCK_EQUIPPED[12]=nil
A:RefreshContext();ShoppingTooltip1.nativeTitle="Blue ring"
SetModifiers(true,false)
ShoppingTooltip1:SetHyperlinkCompareItem(link(high.id),1,true,GameTooltip)
check(TooltipText(ShoppingTooltip1):find("Jelölt /",1,true),"epic can compare to filtered blue baseline")
ShoppingTooltip1:SetHyperlinkCompareItem(link(green.id),1,true,GameTooltip)
check(not TooltipText(ShoppingTooltip1):find("Jelölt /",1,true),"filtered candidate has no Shift score")
SetModifiers(false,false)
A.context.level=25
qualityOptions.set(nil,2,true)
GameTooltip:SetHyperlink(link(green.id))
check(bothText(GameTooltip):find("Disc",1,true),"green scoring during leveling")
display.reset.func()
check(A:Settings().qualities[2] and A:Settings().qualities[3],"reset restores all quality defaults")

-- Readable labels use real source claims; this change does not invent categories.
A:RefreshContext()
GameTooltip:SetHyperlink(link(50734))
text=bothText(GameTooltip)
check(text:find("Discipline",1,true) and text:find("BiS*",1,true),"real Discipline BiS claim")
check(text:find("Alternatív BiS*",1,true),"real Holy alternative claim")
check(not text:find("P?",1,true) and not text:find("B*",1,true),"cryptic marks removed")
check(not text:find("PreBiS",1,true),"alternative is not relabeled as PreBiS")
for i=1,10 do GameTooltip:Fire("OnTooltipSetItem") end
check(GameTooltip:NumLines()<=5,"full label rows do not duplicate")
check(A.byID.MM.short=="Marksmanship" and A.byID.BM.short=="Beast Mastery")
check(A.byID.ENH.short=="Enhancement" and A.byID.RESTOSH.short=="Restoration")
check(A.byID.ASSA.short=="Assassination" and A.byID.SUB.short=="Subtlety")
check(A.byID.PROTPAL.short=="Protection" and A.byID.RET.short=="Retribution")
check(A.byID.CAT.short=="Feral Combat (Cat)" and A.byID.BEAR.short=="Feral Combat (Bear)")
check(A:ClassName("DEATHKNIGHT")=="Death Knight" and A:ClassName("WARLOCK")=="Warlock","class display fallback")
check(classOptions.DEATHKNIGHT.name=="Death Knight","readable configuration class")
check(classOptions.ROGUE.args.sectionClass.args.specs.values().ASSA=="Assassination","readable configuration spec")

-- Actual source-derived ranks, including original normal and T10 progressions.
check(A:Claim(item(50428),disc)[1]==3,"normal Scepter is Pre-BiS")
check(A:Claim(item(50428),disc)[2]==50734,"Pre-BiS preserves its exact parent")
check(A:Claim(item(50765),disc)[1]==3,"251 healing T10 is Pre-BiS")
check(A:Claim(item(51178),disc)[1]==3,"264 healing T10 is Pre-BiS")
check(A:Claim(item(50008),shadow)[1]==3,"normal ICC ring is Pre-BiS")
check(A:Claim(item(50664),shadow)[1]==1,"heroic counterpart stays BiS")
check(A:Claim(item(50698),A.byID.ELE)[1]==2,"explicit alternative stays Alt-BiS")
check(A:Claim(item(50059),A.byID.ELE)[1]==4,"normal alternative is alternative Pre-BiS")
check(A:Claim(item(49998),A.byID.FURY),"model-only cloak progression retained")
check(item(50411).meta.inv==13,"one-hand metadata supports either weapon slot")
check(not A:Claim(green,disc),"high or low score never invents a list rank")
GameTooltip:SetHyperlink(link(50428))
text=bothText(GameTooltip)
check(text:find("Pre-BiS*",1,true) and text:find("Discipline",1,true),"Pre-BiS in the NORMAL tooltip")
check(not A.card:IsShown(),"normal classification needs no Alt")
SetModifiers(false,true);A:ApplySettings()
check(cardText():find("Pre-BiS*",1,true) and not cardText():find("BiS-cél:",1,true),"Pre-BiS stays in its spec row")
SetModifiers(false,false);A:ApplySettings()
display.showBadges.set(nil,false)
check(bothText(GameTooltip):find("Pre-BiS*",1,true),"Alt display option cannot hide normal classification")
display.showBadges.set(nil,true)
filters.own.func();display.mode.set(nil,"best")
GameTooltip:SetHyperlink(link(50734));SetModifiers(false,true);A:ApplySettings()
text=cardText()
check(text:find("Priest / Holy",1,true) and text:find("Alternatív BiS*",1,true),"best-score mode retains other claims as normal rows")
check(not text:find("Fő pontforrás",1,true) and not text:find("További besorolás",1,true),"Alt has no stat-source paragraphs")
check(text:find("Hasznosság",1,true) and not text:find("Base",1,true),"one clear score heading")
A:Settings().details.showReasons=true;A:Settings().details.showNotes=true;A:ApplySettings()
check(not cardText():find("Fő pontforrás",1,true),"legacy settings cannot restore removed paragraphs")
display.reset.func();SetModifiers(false,false)

-- Contributions must add up to the exact same score and delta shown to the user.
local mixedNew=fixture(990020,11,{sp=140,haste=10,crit=8,int=25})
local mixedOld=fixture(990021,11,{sp=100,haste=40,crit=8,int=25})
for _,p in ipairs({disc,holy,shadow}) do
    local b=A:Breakdown(mixedNew,p,c);local sum=0
    for _,part in pairs(b) do sum=sum+part.points end
    near(sum,A:Score(mixedNew,p,c))
    local comparison=A:Compare(mixedNew,mixedOld,11,p,c)
    near(comparison.reasons.net,comparison.delta)
    check(#comparison.reasons.positive>0 and #comparison.reasons.negative>0,"gain and loss both explained")
    check(comparison.reasons.positive[1].key=="sp" and comparison.reasons.negative[1].key=="haste")
end
mixedNew.meta.sockets={2,4}
r=A:Compare(mixedNew,mixedOld,11,disc,c)
near(r.reasons.net,r.delta)
local foundGems=false;for _,part in ipairs(r.reasons.all) do if part.key=="gems" then foundGems=true end end
check(foundGems,"socket preparation is a real reason")
r=A:Compare(low,low,11,disc,c);near(r.reasons.net,0);check(#r.reasons.all==0)
local twohand=context(nil,{[16]=link(mh.id),[17]=link(oh.id)})
r=A:Compare(staff,mh,16,disc,twohand);near(r.reasons.net,r.delta)
mixedNew.meta.sockets={}
MOCK_EQUIPPED[11]=link(mixedOld.id,0,0,0,"Comparison ring");MOCK_EQUIPPED[12]=nil
A:RefreshContext();ShoppingTooltip1.nativeTitle="Comparison ring"
SetModifiers(true,false)
ShoppingTooltip1:SetHyperlinkCompareItem(link(mixedNew.id),1,true,GameTooltip)
text=bothText(ShoppingTooltip1)
check(text:find("> +",1,true),"greater-than marks an upgrade with magnitude")
check(not text:find("Fő ok:",1,true) and not text:find("jobb",1,true) and not text:find("Nyer:",1,true),"comparison is symbols only")
check(not text:find("→",1,true) and not text:find("enchant",1,true),"no repeated scores or preparation prose")
check(ShoppingTooltip1:NumLines()==6,"native two rows plus header and three comparison rows")
ShoppingTooltip1:SetHyperlinkCompareItem(link(mixedOld.id),1,true,GameTooltip)
check(bothText(ShoppingTooltip1):find("=",1,true),"equal relation")
MOCK_EQUIPPED[11]=link(mixedNew.id,0,0,0,"Comparison ring");A:RefreshContext()
ShoppingTooltip1:SetHyperlinkCompareItem(link(mixedOld.id),1,true,GameTooltip)
check(bothText(ShoppingTooltip1):find("< -",1,true),"less-than marks a downgrade")
local b=ShoppingTooltip1.gearLensBlock
SetModifiers(false,false);A:DrawComparison(ShoppingTooltip1)
for i=1,b.count do
    local right=_G[ShoppingTooltip1:GetName().."TextRight"..(b.start+i-1)]
    check(not right:GetText(),"hidden comparison clears its right column")
end
SetModifiers(false,false)

return count
