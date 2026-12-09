local function __m(value) local L=_G["ElvUI_GearLens_DocumentationLocale"];return L and L:Source(value)or value end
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
            enabled={type="toggle",order=1,name=function() return __m("Class megjelenítése") end,
                get=function() return details().classes[classID]~=false end,
                set=function(_,value) details().classes[classID]=value;changed() end},
            specs={type="multiselect",order=2,name=function() return __m("Megjeleníthető specek") end,width="full",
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
        character={type="group",name=function() return __m("Saját karakter") end,order=-1,args={
            panel={type="execute",order=0,name=function() return __m("Ellenőrző panel (/gl)") end,width="double",func=function() A:OpenOwnAudit() end},
            profile={type="select",order=1,name=function() return __m("Aktív szerep / spec") end,width="double",
                values=function()
                    local _,class=UnitClass("player");local v={AUTO=A.L("Automatikus (talent / szerep)")}
                    for _,p in ipairs(A.byClass[class] or {}) do v[p.id]=p.short end;return v
                end,
                get=function() return A:Settings().advice.profile end,
                set=function(_,v) A:Settings().advice.profile=v;changed() end},
            help={type="description",order=2,name=function() return __m("Blood/Frost tank és Feral esetén válassz szerepet, ha az automatikus felismerés eltér attól, amire a felszerelést használod.") end},
            advice={type="toggle",order=3,name=function() return __m("Gem / enchant javaslatok") end,
                get=function() return A:Settings().advice.enabled end,
                set=function(_,v) A:Settings().advice.enabled=v;changed() end},
            excludeHonorEnchants={type="toggle",order=3.2,name=function() return __m("Honorért vásárolható enchantok kizárása") end,width="double",
                desc=function() return __m("Ne ajánljon új, honorból beszerezhető enchantot. A már viselt enchant megmaradhat, statjai beleszámítanak. Módosítás után a rögzített terv elavult: az Új terv gombbal számolj új célokat. A resilience önmagában nem kizáró ok.") end,
                get=function() return A:Settings().advice.excludeHonorEnchants~=false end,
                set=function(_,v) A:Settings().advice.excludeHonorEnchants=v;changed() end},
            excludePvpCurrencyEnchants={type="toggle",order=3.3,name=function() return __m("Wintergrasp / arena enchantok kizárása") end,width="double",
                desc=function() return __m("A Stone Keeper's Shard, Wintergrasp Mark of Honor vagy arenapont beszerzésű közvetlen enchantokat zárja ki. A honoros tételeket a külön honorkapcsoló kezeli. A kereskedhető, készíthető enchantokat és a reputációs beszerzést nem zárja ki. Változtatás után Új terv szükséges.") end,
                get=function() return A:Settings().advice.excludePvpCurrencyEnchants~=false end,
                set=function(_,v) A:Settings().advice.excludePvpCurrencyEnchants=v;changed() end},
            characterScore={type="toggle",order=3.5,name=function() return __m("GearLensScore") end,
                desc=function() return __m("Karakter- és tárgy-tooltip, saját karakterlap és inspect. Tényleges felszerelés, a specreferencia hagyományos GS-éhez igazított skálán. A kapcsoló csak a megjelenítést vezérli; a GS/GLS közös tárolását nem tiltja.") end,
                get=function() return A:Settings().characterScore end,
                set=function(_,v) A:Settings().characterScore=v;changed() end},
            gsCompatibility={type="toggle",order=3.6,name=function() return __m("GearScore Lite API") end,
                desc=function() return __m("Az eredeti GearScore számítást biztosítja a GearScore Lite API-t használó addonoknak. Kikapcsolva visszaállnak a telepített GearScore Lite függvényei.") end,
                get=function() return A:Settings().gsCompatibility end,
                set=function(_,v) A:Settings().gsCompatibility=v;changed() end},
            raidSpellHit={type="toggle",order=4,name=function() return __m("Raid: 3% spell hit debuff") end,
                desc=function() return __m("Misery / Improved Faerie Fire. Nem adódik össze a saját ugyanilyen debuffoddal.") end,
                get=function() return A:Settings().model.raidSpellHit end,
                set=function(_,v) A:Settings().model.raidSpellHit=v;changed() end},
            raidHaste={type="toggle",order=5,name=function() return __m("Raid: 5% és 3% spell haste") end,
                desc=function() return __m("A healer GCD haste soft caphez használt raidfeltételezés.") end,
                get=function() return A:Settings().model.raidHaste end,
                set=function(_,v) A:Settings().model.raidHaste=v;changed() end},
            raidKings={type="toggle",order=5.5,name=function() return __m("Raid: Blessing of Kings") end,
                desc=function() return __m("A gemekből kapott Strength és Agility értékénél számolj a Kings 10% bónuszával. A tank natív HP-kalibrációja továbbra a megfigyelt buffokat követi.") end,
                get=function() return A:Settings().model.raidKings~=false end,
                set=function(_,v) A:Settings().model.raidKings=v;changed() end},
            heroicPresence={type="toggle",order=6,name=function() return __m("Party: Heroic Presence") end,
                desc=function() return __m("Az ajánlásban számolj az állandó Draenei party-aura 1% hit bónuszával. Saját Draenei esetén automatikus.") end,
                get=function() return A:Settings().model.heroicPresence end,
                set=function(_,v) A:Settings().model.heroicPresence=v;changed() end},
            arpMode={type="select",order=7,name=function() return __m("Armor Penetration cél") end,width="double",
                values={AUTO=A.L("Automatikus: elérhető hard cap, különben proc / primary"),HARD=A.L("Hard cap cél; hiány jelzése"),OFF=A.L("Primary stat build")},
                desc=function() return __m("A megfelelő physical DPS profilok teljes felszerelését tervezi. Blood Gorged, Serrated Blades, stance és fegyvertalent módosíthatja a célt.") end,
                get=function() return A:Settings().advice.arpMode end,
                set=function(_,v) A:Settings().advice.arpMode=v;changed() end},
            hasteTargets={type="toggle",order=8,name=function() return __m("Haste soft célértékek") end,
                desc=function() return __m("Discipline, Resto Shaman, Resto Druid, Holy Paladin és Balance feltételes soft célja. A kiválasztott healing feladatot és raidbuffokat követi; a soft cél fölött más spellek tovább gyorsulhatnak. Más feladathoz kikapcsolható.") end,
                get=function() return A:Settings().advice.hasteTargets~=false end,
                set=function(_,v) A:Settings().advice.hasteTargets=v;changed() end},
            healMode={type="select",order=9,name=function() return __m("Healing feladat") end,width="double",
                values={AUTO=__m("Automatikus referencia"),RAID=__m("Raid heal / HoT / shield"),DIRECT=__m("Közvetlen heal")},
                desc=function() return __m("Resto Shaman: Chain Heal vagy Lesser Healing Wave; Discipline: shield vagy Flash Heal; Holy Priest: Renew vagy Prayer of Healing; Resto Druid: Rejuvenation vagy Nourish. A Holy Paladin manaorientált Holy Light referenciát használ. Változtatás után Új terv szükséges.") end,
                get=function() return A:Settings().advice.healMode or "AUTO" end,
                set=function(_,v) A:Settings().advice.healMode=v;changed() end},
            utilityEnchants={type="toggle",order=10,name=function() return __m("Szakma- és mozgási enchantok") end,width="double",
                desc=function() return __m("Új enchantnál vedd figyelembe az embroidery, Hyperspeed, Nitro és Tuskarr lehetőségeket. A már viselt érvényes proc- és mozgási enchant megmarad. Változtatás után Új terv szükséges.") end,
                get=function() return A:Settings().advice.utilityEnchants~=false end,
                set=function(_,v) A:Settings().advice.utilityEnchants=v;changed() end},
        }},
        quality={type="group",name=function() return __m("Tárgyminőség") end,order=0,args={
            intro={type="description",order=1,name=function() return __m("Mely tárgyak kapjanak GearLens-értékelést? A szűrő a normál tooltipre, az Alt-részletekre és a Shift-összehasonlítás jelöltjére is érvényes. A viselt összehasonlítási alap más minőségű is lehet.") end},
            qualities={type="multiselect",order=2,name=function() return __m("Figyelt minőségek") end,width="full",
                values={[2]="|cff1eff00Zöld – uncommon|r",[3]="|cff0070ddKék – rare|r",
                    [4]="|cffa335eeLila – epic|r",[5]="|cffff8000Narancs – legendary|r"},
                get=function(_,quality) return A:Settings().qualities[quality]==true end,
                set=function(_,quality,value) A:Settings().qualities[quality]=value;changed() end},
            leveling={type="description",order=3,name=function() return A.Translate("All four qualities are enabled by default. Equipment stats come from the client; unavailable native inputs remain unknown.","Alapból mind a négy minőség engedélyezett. A felszerelés statjai a kliensből érkeznek; a hiányzó natív adatok ismeretlenek maradnak.") end},
        }},
        detail={type="group",name=function() return __m("Részletes tooltip") end,order=1,args={
            intro={type="description",order=1,name=function() return A.Translate("Content of the Alt detail tooltip. Regular scores and Shift comparisons remain available. GearLens display settings retain their character-local scope.","Az Alt-részletek tartalma; a normál pontozás és a Shift-összevetés megmarad. A GearLens megjelenítési beállításai megőrzik a karakterhelyi hatókörüket.") end},
            enabled=toggle("enabled",2,__m("Részletes tooltip engedélyezése")),
            mode={type="select",order=3,name=function() return __m("Megjelenítés") end,width="double",
                values={best=A.L("Classonként a legjobb kiválasztott spec"),all=A.L("Összes kiválasztott spec")},
                get=function() return details().mode end,
                set=function(_,value) details().mode=value;changed() end},
            showScores=toggle("showScores",4,__m("Hasznossági százalék")),
            showBadges=toggle("showBadges",5,__m("BiS / Alternatív BiS / Pre-BiS jelölések")),
            showLegend=toggle("showLegend",6,__m("Rövid forrásmegjegyzés")),
            all={type="execute",order=10,name=function() return __m("Minden class és spec") end,width="double",func=function()
                details().mode="all"
                for class in pairs(A.byClass) do details().classes[class]=true end
                for _,p in ipairs(A.profiles) do details().specs[p.id]=true end;changed()
            end},
            own={type="execute",order=11,name=function() return __m("Csak a saját class") end,func=function()
                details().mode="all"
                local _,own=UnitClass("player")
                for class in pairs(A.byClass) do details().classes[class]=class==own end
                for _,p in ipairs(A.byClass[own] or {}) do details().specs[p.id]=true end;changed()
            end},
            reset={type="execute",order=12,name=function() return __m("Alaphelyzet") end,func=function()
                E.db.gearLens=A.CopyDefaults();changed()
            end},
        }},
        classes={type="group",name=function() return __m("Classok és specek") end,order=2,args=classes},
        group={type="group",name=function() return __m("Ellenőrzés") end,order=3,args={
            open={type="execute",order=1,name=function() return __m("Ellenőrző panel") end,func=function() A:OpenPanel();A:PresentAudit() end},
            help={type="description",order=3,name=function() return A.Translate("The selector chooses one character; all 17 equipment slots share one plan view. U/C/M marks data freshness. Choosing another character detaches the Sidekick.","A karakterválasztó egy karakter teljes, 17 helyes tervét mutatja. U/C/M jelzi az adat frissességét. Másik karakter választásakor a Sidekick leválik.") end},
            clear={type="execute",order=4,name=function() return __m("Guild-cache törlése") end,func=function()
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
