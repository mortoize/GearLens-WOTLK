## 0.18.2-RC3 – Performance fixes, 2026-12-03

New CreateComparisonBatch(context, profile) and CompareInBatch(batch, candidate, baseline, slot) API for explicit read-only bulk comparisons. Invoke from a consumer coroutine for cooperative slices. GearLens owns the inner evaluation coroutine and error boundary; no yield crosses pcall. A batch retains at most 64 prepared baselines, then is discarded. Existing Compare and tooltip queue behavior, formulas, GS/GLS provenance and settings remain unchanged.

Offline Lua 5.1 ellenőrzés és élő klienspróba külön kezelendő. Ez a csomag nem telepít automatikusan és nem ír WTF-et. A régi kiadások alább történetiek.

ElvUI_GearLens 0.18.2-RC2 — 2026-12-03

RC2 release coordination; runtime behavior remains the validated predecessor behavior.
RC2 package; native client verification is separate. Previous dated notes follow.

ElvUI_GearLens 0.18.1-RC2 — 2026-12-02

Az Indestructible Alchemist's Stone és más, szokatlan natív kategóriájú felszerelhető trinketek nem blokkolják a teljes felszerelés olvasását. A tárgy equip locationje alapján az accessory slotok nem igényelnek armor subclassot. A gem/enchant terv és a részleges GLS publikálható; az ismeretlen proc-/potionhatás továbbra részleges. A GLS modellje és a GRM stabil rögzítési szabálya változatlan. Offline ellenőrzött, élő telepítés/próba nélkül.

ElvUI_GearLens 0.18.0-beta4 — 2026-11-30

Az üres talent-/sablonmunka frame elrejtve marad. Tényleges talenttanulás, sablonkérés és kimenő sabloncsomag felébreszti; befejezés vagy timeout után leáll. A rejtett frame továbbra is kap eseményeket. Üres queue-tábla nem indít ShareTick hívást. Pontozás, tervek, talenttanulási ellenőrzések és comm-protokoll változatlan.
Részletek: AUDIT-CONTINUATION-HU.md. Korábbi kiadási leírások alább történetiek.

GearLens 0.17.1-beta1 · Név szerinti specfülek, arany aktív keret és kék kiválasztás; súgó tree navigációval; közös színek és ASCII irányjelölés. Részletek: SPEC-TABS-HU.md.

GearLens 0.17.0-beta1 · /glhelp → /ec → GearLens → Súgó, kereshető HU/EN kézikönyv az ElvUI-ban. Egységes natív skin/font minden saját felületen. Részletek: ELVUI-DESIGN-HU.md.

GearLens 0.16.2-beta1 · Helyes natív Major/Minor glyphtípus és foglalat; MP5 socketbónusz és korlátozott hiányosadat-újraolvasás; külön talentablaknév a mentés/Escape ütközése nélkül. Részletek: RUNTIME-REPAIR-HU.md.

GearLens 0.16.1-beta1 · Honoros és Wintergrasp/arena enchantok külön kizárhatók, alapból mindkettő kizárt. /ec -> GearLens -> Saját karakter. A régi cél helyett Új terv szükséges; a viselt enchant statjai megmaradnak. Részletek: HONOR-ADVICE-HU.md.

GearLens 0.16.0-beta1 · Shift+kattintás sablonon: rögzített talent/glyph összevetés, piros keret és pontkülönbség; mentett cél Spec 1/Spec 2/pet szerint. Pet nélkül a gomb letiltott. Részletek: TALENT-COMPARE-HU.md.

GearLens 0.15.2-beta1 · Enchant/EndRefund megerősítés javítása: a Blizzard popup-regiszter globális változóját nem írjuk vissza. Frissítés után új UI-munkamenet szükséges. Részletek: POPUP-TAINT-FIX-HU.md.

GearLens 0.15.1-beta1 · Valós karakter/pet talentbeolvasás javítva; sablon nélküli kézi szerkesztés; 31 korábbi Warmane guide-kiosztás teljes glyphtervvel. Részletek: TALENTS-HU.md.

GearLens 0.15.0-beta1 · Talent/glyph szerkesztő: /glt vagy /gltalents. Karakter, dual spec, hunter pet, leírásos saját sablonok és megosztás. Részletek és korlátok: TALENTS-HU.md.

GearLens 0.15.0-beta1 · /glt: új talent/glyph panel, dual spec, hunter pet, leírásos saját és referencia sablonok. Részletek: TALENTS-HU.md.

GearLens 0.14.1-beta1 · Az Ellenőrzés gomb a saját karakterlap és az inspectlap felső külső szélén kattintható. Részletek: AUDIT-BUTTON-FIX-HU.md.

GearLens 0.14.0-beta1 · Rögzített gem/enchant terv, készültségkövetés és kompakt, egylapos ellenőrzőablak saját és inspect módban. Új célokat csak az Új terv gomb készít. Részletek: STABLE-PLAN-AUDIT-HU.md.

GearLens 0.13.1-beta1 · Az Alt class/spec panel az automatikus összehasonlító ablakokat is kikerüli. A jóváhagyott 33 profil marad. Részletek: ALT-AUTO-COMPARE-HU.md.

GearLens 0.13.0-beta1 · Közös szett-terv: előbb a szükséges célértékek, utána a filler. Hiány és raidfeltétel külön látszik. Részletek: CAP-FIRST-ADVICE-HU.md és CAP-ADVICE-RESULTS.json.

GearLens 0.12.9-beta1 · Idegen karakter inspectjénél a kurzor alatti tárgy gem- és enchantajánlása elsőbbséget kap. A többi tárgy ugyanannak a szettnek a már megtervezett cseréit veszi figyelembe.

GearLens 0.12.8-beta1 · A tárgytooltip az inspectlap mellé kerül. A Stat és a tárgy-GLS specenként egy sorban olvasható. Részletek a MODIFIER-REDRAW-HU.md fájlban.

GearLens 0.12.7-beta1 · Inspect Shift-panel és a viselt gemekből, enchantokból következő szakmaajánlások. Részletek a MODIFIER-REDRAW-HU.md fájlban.

GearLens 0.12.6-beta1 · Alt/Shift és inspect. Részletek a MODIFIER-REDRAW-HU.md fájlban.

GearLens 0.12.5-beta1 · Alt-kártya és összehasonlító tooltip javítása. Kiadási jegyzet: ALT-TOOLTIP-FIX-HU.md.

# GearLens 0.12.4-beta1 — tooltip és inspect javítás

2026-11-19. Előzmények: „Kutatás és terv item tooltip addonhoz” és „Tervezd meg az addon-ökoszisztémát”; a kanonikus 0.12.3 forrás és a jelenlegi fejlesztési szabályok alapján.

Az Alt-kártya tulajdonosát nem állítjuk újra minden rajzoláskor. A méret és a UI-skála alapján választott oldal egy hover alatt stabil; a kártya nem követi a natív összehasonlító ablak ide-oda mozgó horgonyát. Az inspect Shift-nézete saját, újrahasznált tooltipet használ, nem pozicionálja át a Blizzard ShoppingTooltip ablakát. Shift+Alt alatt a kiegészítések elkülönítve jelennek meg. A billentyű felengedése és az alaptooltip bezárása elrejti őket.

Az inspectelt karakterhez tartozó, részlegesen betöltött itemadatot legfeljebb tíz alkalommal újraolvassuk. A változatlan InspectData-válasz megtartja a futó és kész gem/enchant számítást. Valódi talent-/felszerelés-/szakmaváltozás új kontextust eredményez. A renderfeladat karakter-GUID-ot is ellenőriz.

Az item GLS többé nem tűnik el egy másik slot ismeretlen procja miatt: a kiszámítható hozzájárulás becslésként (~ és ?) látszik. Hiányzó nyers enhancement/talent vagy nem igazolt szakmabónusz nem válik bizonyított itemponttá. A karakterpont közös tárolási kapui és a GLS modellverzió változatlanok. Nincs új inspect szolgáltatás vagy felszerelés-adatbázis.

Ellenőrzés: 84 célzott Lua 5.1 állítás, idegen Frost DK / saját Blood tank külön kontextus, későn érkező másik slot, konkrét gem/enchant sorok, becsült item-GLS, azonos snapshot megtartása és talentváltás, natív horgony megőrzése, modifier ismétlés, bezárás. A 0.12.3 eredeti ZIP-pel reprodukált hiányzó inspect-adat retry; az új forrással a teszt sikeres. A teljes aktuális EcosystemAudit suite minden csoportja sikeres. A revision_tests inspect-ellenőrzései most az új saját ablak tartalmát vizsgálják, az eredeti célkarakter/spec elvárásokkal.

Telepítés: bezárt kliens mellett csak a ZIP ElvUI_GearLens mappáját frissítsd. InspectData 0.4.6-RC1 maradhat. Személyes mentés nem változott.

Élő kliensbe nem telepítettük, élő renderpróba még szükséges: saját és idegen karakter több socketes tárgya, Alt / Shift / együtt, képernyő mindkét széle, gyors karakterváltás és inspect bezárás. Az offline UI mock nem bizonyítja az ElvUI összes tooltip-kiegészítőjének játékbeli együttműködését.

--- Korábbi dokumentáció ---
# Carbonite 0.3.2-beta1 + GearLens 0.11.1-beta1 – 2026-11-09

A jelentett UPI nil-T hiba az eredeti 0.3.1 csomaggal reprodukálva. Ok: a comm fogadó a PPS ellenőrzése ELŐTT közzétett egy üres játékosrekordot. Elutasított/csonka csomag után a térképi renderer minden frissítéskor a hiányzó T mezővel számolt. A PPS most ideiglenes rekordot ellenőriz, és csak sikeres, teljes koordinátájú státuszt commitol. A fogadók sikertelen csomagot nem publikálnak, a renderer pedig a hiányos, hibás vagy lejárt átmeneti peerpozíciót törli. A személyes térkép-, quest-, node- és WTF-adatok nem törlődnek.

A natív minimap kezelője az ElvUI. A Carbonite többé nem állít kerek maszkot akkor sem, ha a régi minimap-átvétel nem aktív, nem vesz át méretezést/szülőt/dokkolást, és nem pakolja át az ElvUI minimap gombjait. A régi MapMMOwn/MapMMButOwn beállítások megmaradnak a mentésben, de a Revisited nem alkalmazza őket; az elavult minimap-tulajdonosi kapcsolók nincsenek az opciók között. A Carbonite saját térképe és saját minimapgombja megmarad. Az ElvUI minimap profil mérete, alakja, moverhelye és farm módja nem lesz átírva.

Indulási javítás: a questlista 101 teljes adatbázisbejárása helyett egyetlen menet készít szintcsoportokat. A sorrend és a questláncok megmaradnak, a ciklikus láncok végtelen feldolgozása is védett. GearLens natív cache 12 → 32, hogy egy teljes felszerelés ismételt olvasásakor ne szorítsa ki önmagát. Aura/inventory/skill/login eseményhullámok legfeljebb 0,2 másodperces összevont frissítésre kerülnek; explicit felszerelés-/talentváltozás továbbra is azonnali. A worker munka nélkül leáll, harc alatti auraáradat nem indít teljes olvasást.

Telepítés: bezárt WoW mellett a ZIP azonos nevű addonmappáit másold az Interface/AddOns alá. A kis HOTFIX csomag két főmappát tartalmaz: ElvUI_CarboniteRevisited és ElvUI_GearLens. A meglévő MCR társmodulok és InspectData 0.4.6-RC1 maradnak. SavedVariables/WTF nem törlendő. Teljes új belépéssel az ElvUI a saját minimap-beállításait alkalmazhatja; a forró fájlcsere nem tesztelt telepítési mód.

Offline tesztek: az eredeti nil-T crash reprodukálása; üres/hibás/lejárt rekord eltávolítása; rossz csomag után a korábbi jó státusz megőrzése; party/zone rekord atomikus publikálása; minimap méret/mask/szülő/dokkolás védelme; teljes questlista régi/új sorrend-egyezése; ciklusvédelem; cache és eseményvihar. A korábbi Carbonite adat-, quest-, gathering-, csomagfuzz-, térkép- és valódi ElvUI AceConfig-könyvtáras regressziók is sikeresek. Részletek: HOTFIX_RESULTS.json és _Knowledge/EcosystemAudit/RESULTS.json.

Mért részfeladat: 9090 quest rendezése 918090 helyett 9090 fejlécbontás. A helyi Lua 5.1 próbában körülbelül 0,55 s → 0,009 s, azonos sorrenddel. Ez NEM a teljes WoW betöltési ideje. 380 natív itemlookup 19 scannerolvasásra csökkent; 301 indulási esemény egyetlen contextfrissítést okozott. A teljes kliens kezdő homokórázásának megszűnését élő méréssel még ellenőrizni kell, más addon terhelése nincs kizárva.

A GearLens numerikus modellje változatlanul 4; a proc/relic/szett lefedettség a korábbi natív bétához képest nem bővült. A 32 elemű session cache nem tartós felszerelés-katalógus. Élő kliens/WTF ebben a javításban nincs módosítva.

--- Korábbi dokumentáció ---
GearLens 0.11.0-beta1 / GLS model 4 – native item model preview

All equipment facts now come from the 3.3.5 client: GetItemInfo, GetItemStats and one reusable tooltip reader. There is no shipped item-ID -> equipment fact/score database. Retained: BiS/pre-BiS/alternative claims, generic enhancement choices and model/reference coefficients. The 12-entry native cache is transient; InspectData still stores raw observed gear links as required by the shared snapshot contract.

Simple English on-use stat buffs with explicit amount, duration and cooldown are included as sustained-use estimates. Utility is evaluated separately in active/inactive states, so hit/ArP/expertise/haste caps apply before averaging. The old three-item ArP shortcut has been removed. Candidate plans replace the whole slot's effect source instead of inheriting a worn trinket's soft cap.

This is NOT complete proc/relic/set coverage. Hidden-ICD/PPM/chance procs, rotation-specific relic effects, complex on-use buffs, non-flat enchant procs and most secondary meta effects remain unsupported. They are explicitly partial. Definite gem/enchant advice and positive raid-upgrade ranking are suppressed where these unresolved effects can change the result. Simple on-use timing and shared cooldown overlap are also estimates, not a combat simulation. A pure unknown effect does not produce a complete zero GLS. Partial score caches are retried; invalid old scores can be cleared without deleting GS or GRM history.

Localized clients retain native stat tokens, but effect/socket-bonus text parsing currently supports English. Unrecognized enhancement text fails partial. Existing cap, profession, socket, unique/JC/BS and enchant eligibility rules remain in place; this does not certify every Wrath proc or every recommendation as globally optimal.

Fixed scalar calibration anchors are retained as reference coefficients; new model 4 scores must not be compared directly with historical model 3 scores. No live client deployment or gameplay test was performed. Historical reports below describe previous versions. Current audit: NATIVE-MODEL-REPAIR.md and INTEGRATION-RESULTS.json.


--- Historical documentation ---

ElvUI_GearLens 0.10.1-RC1 – ökoszisztéma-integrációs kiadás, 2026-11-09

A közös kiadás: InspectData 0.4.5-RC1, GearLens 0.10.1-RC1, GRM 2.1.1-RC1, GuildDKP 0.2.1.
A részletes aktuális ellenőrzés az INTEGRATION-RESULTS.json fájlban van. Korábbi leírások az alábbiakban történeti információt is tartalmaznak.
Frissítéskor a meglévő mappanevek és SavedVariables fájlok maradjanak meg; a kliens legyen bezárva.
Élő WoW renderelési/raidkommunikációs teszt nem történt; RC/beta csomagok, külön játékbeli ellenőrzés szükséges.

A GS/GLS jogosult eredmények tárolása független a felirat láthatóságától; mindkettő a közös InspectData-szolgáltatásba kerül. AUTO módban a megfigyelt talent dönt, a kézi azonos kasztú értékelési profil megmarad. Az r1: cache-szignatúra a régi hibás kontextuscache-t újraszámíttatja. A numerikus modell, skálák és itemadatok nem módosultak.

