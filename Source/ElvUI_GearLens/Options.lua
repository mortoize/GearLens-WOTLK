local _, A = ...
local E=ElvUI and ElvUI[1]
if not E then return end
local function details() return A:Settings().details end
local function changed()
    if A.initialized and A.RefreshContext then A:RefreshContext() end
    if A.ApplySettings then A:ApplySettings() end
    local registry=E.Libs and E.Libs.AceConfigRegistry
    if registry and registry.NotifyChange then registry:NotifyChange("ElvUI") end
end
local function toggle(key,order,name,desc)
    return {type="toggle",order=order,name=name,desc=desc,
        get=function() return details()[key] end,
        set=function(_,value) details()[key]=value;changed() end}
end
function A:InsertOptions()
    if not E.Options or not E.Options.args or E.Options.args.gearLens then return end
    local classes={}
    local names={};for class in pairs(self.byClass) do names[#names+1]=class end;table.sort(names)
    for order,class in ipairs(names) do
        -- Lua 5.1 closures need their own class binding for each option group.
        local classID=class
        local specNames={}
        for _,p in ipairs(self.byClass[classID]) do specNames[p.id]=p.short end
        classes[classID]={type="group",order=order,name=A:ClassName(classID),args={
            enabled={type="toggle",order=1,name="Class megjelenítése",
                get=function() return details().classes[classID]~=false end,
                set=function(_,value) details().classes[classID]=value;changed() end},
            specs={type="multiselect",order=2,name="Megjeleníthető specek",width="full",
                values=function() return specNames end,
                disabled=function() return not details().enabled or details().classes[classID]==false end,
                get=function(_,id) return details().specs[id]~=false end,
                set=function(_,id,value) details().specs[id]=value;changed() end},
        }}
    end
    E.Options.args.gearLens={type="group",name=A.displayName,order=96,childGroups="tree",args={
        talents={type="group",name=A.Translate("Talents and glyphs","Talentek és glyphek"),order=-.5,args={
            open={type="execute",order=1,name=A.Translate("Open editor (/glt)","Szerkesztő megnyitása (/glt)"),width="double",func=function() A.Talents:Open() end},
            enabled={type="toggle",order=2,name=A.Translate("Replace the native talent window","Natív talentablak lecserélése"),width="double",
                get=function() return A:Settings().talentEditor~=false end,set=function(_,v) A:Settings().talentEditor=v end},
            description={type="description",order=3,name=A.Translate("Personal templates can be edited and shared. Reference and historical builds carry their verification status; they are not verified current Warmane BiS. Preview mode follows the client setting.","Saját sablonok szerkeszthetők és megoszthatók. A referencia és történeti kiosztások ellenőrzési állapota látszik; ezek még nem igazolt, aktuális Warmane BiS sablonok. Az előnézet a kliens beállítását követi.")},
        }},
        character={type="group",name="Saját karakter",order=-1,args={
            panel={type="execute",order=0,name="Ellenőrző panel (/gl)",width="double",func=function() A:OpenOwnAudit() end},
            profile={type="select",order=1,name="Aktív szerep / spec",width="double",
                values=function()
                    local _,class=UnitClass("player");local v={AUTO=A.L("Automatikus (talent / szerep)")}
                    for _,p in ipairs(A.byClass[class] or {}) do v[p.id]=p.short end;return v
                end,
                get=function() return A:Settings().advice.profile end,
                set=function(_,v) A:Settings().advice.profile=v;changed() end},
            help={type="description",order=2,name="Blood/Frost tank és Feral esetén válassz szerepet, ha az automatikus felismerés eltér attól, amire a felszerelést használod."},
            advice={type="toggle",order=3,name="Gem / enchant javaslatok",
                get=function() return A:Settings().advice.enabled end,
                set=function(_,v) A:Settings().advice.enabled=v;changed() end},
            excludeHonorEnchants={type="toggle",order=3.2,name="Honorért vásárolható enchantok kizárása",width="double",
                desc="Ne ajánljon új, honorból beszerezhető enchantot. A már viselt enchant megmaradhat, statjai beleszámítanak. Módosítás után a rögzített terv elavult: az Új terv gombbal számolj új célokat. A resilience önmagában nem kizáró ok.",
                get=function() return A:Settings().advice.excludeHonorEnchants~=false end,
                set=function(_,v) A:Settings().advice.excludeHonorEnchants=v;changed() end},
            excludePvpCurrencyEnchants={type="toggle",order=3.3,name="Wintergrasp / arena enchantok kizárása",width="double",
                desc="A Stone Keeper's Shard, Wintergrasp Mark of Honor vagy arenapont beszerzésű közvetlen enchantokat zárja ki. A honoros tételeket a külön honorkapcsoló kezeli. A kereskedhető, készíthető enchantokat és a reputációs beszerzést nem zárja ki. Változtatás után Új terv szükséges.",
                get=function() return A:Settings().advice.excludePvpCurrencyEnchants~=false end,
                set=function(_,v) A:Settings().advice.excludePvpCurrencyEnchants=v;changed() end},
            characterScore={type="toggle",order=3.5,name="GearLensScore",
                desc="Karakter- és tárgy-tooltip, saját karakterlap és inspect. Tényleges felszerelés, a specreferencia hagyományos GS-éhez igazított skálán. A kapcsoló csak a megjelenítést vezérli; a GS/GLS közös tárolását nem tiltja.",
                get=function() return A:Settings().characterScore end,
                set=function(_,v) A:Settings().characterScore=v;changed() end},
            gsCompatibility={type="toggle",order=3.6,name="GearScore Lite API",
                desc="Az eredeti GearScore számítást biztosítja a GearScore Lite API-t használó addonoknak. Kikapcsolva visszaállnak a telepített GearScore Lite függvényei.",
                get=function() return A:Settings().gsCompatibility end,
                set=function(_,v) A:Settings().gsCompatibility=v;changed() end},
            raidSpellHit={type="toggle",order=4,name="Raid: 3% spell hit debuff",
                desc="Misery / Improved Faerie Fire. Nem adódik össze a saját ugyanilyen debuffoddal.",
                get=function() return A:Settings().model.raidSpellHit end,
                set=function(_,v) A:Settings().model.raidSpellHit=v;changed() end},
            raidHaste={type="toggle",order=5,name="Raid: 5% és 3% spell haste",
                desc="A healer GCD haste soft caphez használt raidfeltételezés.",
                get=function() return A:Settings().model.raidHaste end,
                set=function(_,v) A:Settings().model.raidHaste=v;changed() end},
            heroicPresence={type="toggle",order=6,name="Party: Heroic Presence",
                desc="Az ajánlásban számolj az állandó Draenei party-aura 1% hit bónuszával. Saját Draenei esetén automatikus.",
                get=function() return A:Settings().model.heroicPresence end,
                set=function(_,v) A:Settings().model.heroicPresence=v;changed() end},
            arpMode={type="select",order=7,name="Armor Penetration cél",width="double",
                values={AUTO=A.L("Automatikus: elérhető hard cap, különben proc / primary"),HARD=A.L("Hard cap cél; hiány jelzése"),OFF=A.L("Primary stat build")},
                desc="A megfelelő physical DPS profilok teljes felszerelését tervezi. Blood Gorged, Serrated Blades, stance és fegyvertalent módosíthatja a célt.",
                get=function() return A:Settings().advice.arpMode end,
                set=function(_,v) A:Settings().advice.arpMode=v;changed() end},
            hasteTargets={type="toggle",order=8,name="Haste soft célértékek",
                desc="Discipline PW:S, Resto druida HoT, Holy paladin és Balance Wrath soft cél a kiválasztott talent- és raidbuff-feltételekkel. Más rotációnál kikapcsolható; nem általános haste-minimum minden casternek.",
                get=function() return A:Settings().advice.hasteTargets~=false end,
                set=function(_,v) A:Settings().advice.hasteTargets=v;changed() end},
        }},
        quality={type="group",name="Tárgyminőség",order=0,args={
            intro={type="description",order=1,name="Mely tárgyak kapjanak GearLens-értékelést? A szűrő a normál tooltipre, az Alt-részletekre és a Shift-összehasonlítás jelöltjére is érvényes. A viselt összehasonlítási alap más minőségű is lehet."},
            qualities={type="multiselect",order=2,name="Figyelt minőségek",width="full",
                values={[2]="|cff1eff00Zöld – uncommon|r",[3]="|cff0070ddKék – rare|r",
                    [4]="|cffa335eeLila – epic|r",[5]="|cffff8000Narancs – legendary|r"},
                get=function(_,quality) return A:Settings().qualities[quality]==true end,
                set=function(_,quality,value) A:Settings().qualities[quality]=value;changed() end},
            leveling={type="description",order=3,name=function() return A.Translate("All four qualities are enabled by default. Equipment stats come from the client; unavailable native inputs remain unknown.","Alapból mind a négy minőség engedélyezett. A felszerelés statjai a kliensből érkeznek; a hiányzó natív adatok ismeretlenek maradnak.") end},
        }},
        detail={type="group",name="Részletes tooltip",order=1,args={
            intro={type="description",order=1,name=function() return A.Translate("Content of the Alt detail tooltip. Regular scores and Shift comparisons remain available. GearLens display settings retain their character-local scope.","Az Alt-részletek tartalma; a normál pontozás és a Shift-összevetés megmarad. A GearLens megjelenítési beállításai megőrzik a karakterhelyi hatókörüket.") end},
            enabled=toggle("enabled",2,"Részletes tooltip engedélyezése"),
            mode={type="select",order=3,name="Megjelenítés",width="double",
                values={best=A.L("Classonként a legjobb kiválasztott spec"),all=A.L("Összes kiválasztott spec")},
                get=function() return details().mode end,
                set=function(_,value) details().mode=value;changed() end},
            showScores=toggle("showScores",4,"Hasznossági százalék"),
            showBadges=toggle("showBadges",5,"BiS / Alternatív BiS / Pre-BiS jelölések"),
            showLegend=toggle("showLegend",6,"Rövid forrásmegjegyzés"),
            all={type="execute",order=10,name="Minden class és spec",width="double",func=function()
                details().mode="all"
                for class in pairs(A.byClass) do details().classes[class]=true end
                for _,p in ipairs(A.profiles) do details().specs[p.id]=true end;changed()
            end},
            own={type="execute",order=11,name="Csak a saját class",func=function()
                details().mode="all"
                local _,own=UnitClass("player")
                for class in pairs(A.byClass) do details().classes[class]=class==own end
                for _,p in ipairs(A.byClass[own] or {}) do details().specs[p.id]=true end;changed()
            end},
            reset={type="execute",order=12,name="Alaphelyzet",func=function()
                E.db.gearLens=A.CopyDefaults();changed()
            end},
        }},
        classes={type="group",name="Classok és specek",order=2,args=classes},
        group={type="group",name="Ellenőrzés",order=3,args={
            open={type="execute",order=1,name="Ellenőrző panel",func=function() A:OpenPanel();A:PresentAudit() end},
            help={type="description",order=3,name=function() return A.Translate("The selector chooses one character; all 17 equipment slots share one plan view. U/C/M marks data freshness. Choosing another character detaches the Sidekick.","A karakterválasztó egy karakter teljes, 17 helyes tervét mutatja. U/C/M jelzi az adat frissességét. Másik karakter választásakor a Sidekick leválik.") end},
            clear={type="execute",order=4,name="Guild-cache törlése",func=function()
                A.inspect:PurgeStorage();A.panelDetails=nil;A:RefreshPanel()
            end},
        }},
    }}
    E.Options.args.gearLens.args.layout={type="group",order=4,name=function() return A.Translate("Layout and minimap","Elrendezés és minimap") end,args={
        attached={type="toggle",order=1,width="double",name=function() return A.Translate("Attach the plan to the character sheet","Terv csatolása a karakterlaphoz") end,
            get=function() return A:Settings().ui.attached~=false end,set=function(_,v) A:SetAuditAttached(v) end},
        launcher={type="toggle",order=2,name=function() return A.Translate("Minimap button","Minimapgomb") end,
            get=function() return A:Settings().ui.launcherEnabled~=false end,set=function(_,v) A:Settings().ui.launcherEnabled=v;A:SyncLauncherPosition() end},
        moveAudit={type="execute",order=3,name=function() return A.Translate("Move enhancement plan","Felszerelési terv mozgatása") end,
            disabled=function() return InCombatLockdown and InCombatLockdown() end,
            func=function() A:OpenPanel();A:MovePosition("audit") end},
        moveLauncher={type="execute",order=4,name=function() return A.Translate("Move minimap button","Minimapgomb mozgatása") end,
            disabled=function() return A:LauncherDocked() or InCombatLockdown and InCombatLockdown() end,
            func=function() A:MovePosition("launcher") end},
        note={type="description",order=5,width="full",name=function() return A.Translate("A collected button is positioned by the Carbonite dock. Drag the plan header to detach and move it. New plan is the only action that replaces locked targets.","A begyűjtött gomb helyzetét a Carbonite dock kezeli. A terv fejlécén húzva leválaszthatod és mozgathatod az ablakot. Rögzített célokat csak az Új terv cserél.") end},
    }}
    if A.BuildHelpOptions then E.Options.args.gearLens.args.offlineHelp = A.BuildHelpOptions() end
    A:FrameConfiguration(E.Options.args.gearLens)
    if A.StyleInputOptions then A:StyleInputOptions(E.Options.args.gearLens) end
    if A.LocalizeOptions then A.LocalizeOptions(E.Options.args.gearLens) end
end
local plugin=LibStub and LibStub("LibElvUIPlugin-1.0",true)
if plugin then plugin:RegisterPlugin("ElvUI_GearLens",function() A:InsertOptions() end) end
