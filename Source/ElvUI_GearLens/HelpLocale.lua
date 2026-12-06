local _, A = ...
if not A then return end
local E = ElvUI[1]
local topics = {
    {id="talents", en="Talents and glyphs", hu="Talentek és glyphek", enText=[=[
Open /glt or /gltalents for the compact three-tree editor, both talent groups and hunter pets. Preview ON stages points; Learn applies them and Discard removes only unlearned preview points. Preview OFF learns each valid live click immediately. Editing a saved template always changes only the plan. The Learn action can apply a complete compatible template to an empty tree; conflicting learned ranks require a normal talent reset.

Use New empty template or Snapshot live allocation, then edit its name, purpose description, ranks and glyphs. Save keeps a personal copy; addon updates preserve these copies. Exports carry the complete description, ranks and all six glyph slots. Link chat inserts a short token in the chat editor for you to send; an online recipient with GearLens can request its full contents. Full export also works independently of an online sender.

144 allocations include 31 recovered prior-guide builds, 63 references (six for pets) and 50 optional historical research samples. All 33 scoring profiles have references, but no template is approved as current Warmane BiS in this beta. Check the source, verification label and purpose. Unknown glyphs remain unknown. A planned glyph does not create or apply its item: use the physical glyph in your bag and click the active unlocked socket. Replacement and Shift-right removal require confirmation.

Equipment scoring uses observed talents and glyphs. Templates and preview points do not alter the observed build or replace a saved enhancement plan. Real changes can make that plan stale; New plan remains explicit. See TALENTS-HU.md for details and live-test limitations.
]=], huText=[=[
A /glt vagy /gltalents nyitja a kompakt háromfás szerkesztőt, mindkét talentcsoporttal és hunter petekkel. BE előnézetnél a kattintás tervez, a Megtanulom rögzít, az elvetés csak meg nem tanult pontot töröl. KI előnézetnél a valós nézet érvényes bal kattintása azonnal tanul. Sablon szerkesztése mindig csak a tervet módosítja. A Megtanulom teljes, illeszkedő sablont is alkalmaz üres fára; ütköző valós rangokhoz normál talentreset szükséges.

Új üres sablon vagy valós pillanatkép után szerkesztheted a nevet, a kötelező célleírást, a rangokat és a glypheket. A Mentés saját másolatot tart meg, amit az addonfrissítés nem ír felül. A teljes export a leírást, rangokat és mind a hat glyphfoglalatot hordozza. A Link chatbe csak a chatszerkesztőbe illeszt, te küldöd el; az online, GearLenssel rendelkező címzett lekérheti a tartalmát. A teljes export offline küldő mellett is használható.

A 144 kiosztás között 31 korábbi guide-ból átemelt, 63 referencia (ebből hat pet) és 50 külön kapcsolható történeti kutatási minta szerepel. Mind a 33 pontozási profilhoz van referencia, de ebben a bétában még nincs igazolt, aktuális Warmane BiS sablon. Olvasd el a forrást, a státuszt és a célt. Ismeretlen glyph ismeretlen marad. A glyphterv nem készít és nem alkalmaz tárgyat: használd a táska glyphjét, majd kattints az aktív, nyitott foglalatra. A csere és a Shift+jobb gombos eltávolítás megerősítést kér.

A pontozás a megfigyelt talent/glyph állapotot használja. A sablon és a preview nem írja át a valós buildet vagy a mentett felszerelési tervet. Valós változás elavulttá teheti a tervet; az Új terv továbbra is kézi művelet. Részletek és a játékbeli próba korlátai: TALENTS-HU.md.
]=]},
    {id="start", en="First steps", hu="Első lépések", enText=[=[
GearLens compares equipment and audits gems and enchants for the original WoW 3.3.5a client. Its model is tuned for Warmane Icecrown PvE. Install ElvUI, ElvUI_InspectData and ElvUI_GearLens as separate folders in Interface/AddOns. The GearLens ZIP contains only ElvUI_GearLens. Enable all three in the character-selection AddOns list.

For a first comparison, hover an equipped item, then try a candidate for the same slot with Shift held. Hold Alt for more spec rows and, in a group, the upgrade list. Open /gl or /glraid for the equipment audit. The character-sheet GearLens summary and /ec > Mortoize’s GearLens also open that panel.

Use /glhelp or /ec > GearLens > Help to read this manual inside ElvUI. Chapters appear in the navigation tree. Language, text search and content stay on each reader page. The module settings are character-local; switching the ElvUI profile does not copy another character’s choices.
]=], huText=[=[
A GearLens felszerelést hasonlít össze, valamint gemeket és enchantokat ellenőriz az eredeti WoW 3.3.5a kliensben. A modell a Warmane Icecrown PvE környezetéhez készült. Az ElvUI, az ElvUI_InspectData és az ElvUI_GearLens külön mappába kerüljön az Interface/AddOns alatt. A GearLens ZIP csak az ElvUI_GearLens mappát tartalmazza. A karakterválasztó AddOns listájában engedélyezd mindhármat.

Első próbához vigyél egeret egy viselt tárgyra, majd Shiftet nyomva nézz meg egy ugyanoda felszerelhető jelöltet. Alttal több specsort és csoportban upgrade-listát kapsz. A /gl vagy /glraid megnyitja a felszerelés-ellenőrzőt. Ugyanez elérhető a karakterlap GearLens-összesítőjéből és az /ec > Mortoize’s GearLens alatt.

A /glhelp vagy az /ec > GearLens > Súgó az ElvUI-ba épített kézikönyvet nyitja. A fejezetek a navigációs fában látszanak. A nyelv, szöveges kereső és tartalom minden olvasóoldalon együtt marad. A modul beállításai karakterhelyiek; az ElvUI-profil váltása nem másolja át másik karakter döntéseit.
]=]},
    {id="tooltips", en="Item tooltip and labels", hu="Tárgytooltip és jelölések", enText=[=[
The normal item tooltip lists usable specs for the relevant class, with the active profile first when known. Stat is a spec-weighted evaluation, including modeled preparation. Item GLS estimates the contribution of the linked item with its actual enhancements to a particular slot and set. It depends on the surrounding gear and caps, so adding item GLS rows is not how the character score is obtained.

Hold Alt to view other eligible classes and specs selected in /ec. Usefulness compares prepared item value with that spec's slot reference, capped at 100%. It gives the rows a common comparison scale. In best-per-class mode, a spec with a list label can still receive its own row.

BiS and Alternative BiS come from sourced lists. Pre-BiS and Alternative Pre-BiS mark supported earlier variants in those progressions. A label describes a list under its assumptions. A particular character can still get a larger upgrade from an unlabelled piece. The ZIP includes FORRASOK.txt and RANK-SOURCES.json for provenance.
]=], huText=[=[
A normál tárgytooltip az érintett kaszt használható specjeit sorolja fel. Ha ismert az aktív profil, az kerül előre. A Stat a spec súlyaival értékelt pont, amely a modell szerinti előkészítést is figyelembe veszi. Az item-GLS a linkelt tárgy tényleges gemjeinek és enchantjának hatásával becsüli, mennyit ad hozzá az adott slothoz és szetthez. A környező felszerelés és a capek is számítanak, ezért a karakterpontszám nem az item-GLS sorok összege.

Alt alatt az /ec-ben kiválasztott további használható kasztok és specek látszanak. A Hasznosság az előkészített tárgyértéket a spec adott slothoz tartozó referenciájához viszonyítja, legfeljebb 100%-ig. Így a sorok közös skálán rendezhetők. A kasztonkénti legjobb mód külön sorban hagyhatja a forráslistás jelöléssel rendelkező speceket.

A BiS és az Alternatív BiS forráslistából származik. A Pre-BiS és az Alternatív Pre-BiS az adott felszerelési út támogatott korábbi változatait jelöli. A jelölés az adott lista feltételei szerint érvényes. Egy konkrét karakternek jelöletlen tárgy is lehet jobb upgrade. A csomag FORRASOK.txt és RANK-SOURCES.json fájlja dokumentálja a forrásokat.
]=]},
    {id="shift", en="Shift and slot comparisons", hu="Shift és tárgycsere", enText=[=[
Hold Shift over a candidate to compare it with the equipment it would replace. GearLens evaluates both alternatives with the rest of the gear as context. A two-hander can displace both weapons. Ring and trinket comparisons use the relevant available slots and respect supported unique-equipment restrictions.

For example, +8.2% means the candidate scores higher in this modeled comparison. It does not predict 8.2% more damage or healing. An empty slot has no meaningful percentage baseline. A defense warning means the change can lose protection against boss critical hits. A question mark can flag a set, proc, meta or data dependency that limits the comparison.

The GearLens Shift panel below the inspect window uses the inspected character’s gear and active spec. The standard item comparisons beside the tooltip show your own equipment. Missing data can leave an estimate or prevent the comparison. The candidate must pass the configured item-quality filter, while the worn baseline can be of a different quality.
]=], huText=[=[
Tartsd lenyomva a Shiftet a jelölt tárgy fölött. A GearLens azzal a felszereléssel hasonlítja össze, amelyet a jelölt kiváltana, és mindkét változatnál számol a szett többi részével. Kétkezes fegyver a főkezet és a mellékkezet is kiválthatja. Gyűrűnél és trinketnél a használható helyeket és a támogatott egyediségkorlátokat veszi figyelembe.

A +8,2% például azt jelenti, hogy a jelölt ebben a modellben magasabb összehasonlítási pontot ér el. Ebből nem következik 8,2%-kal több sebzés vagy gyógyítás. Üres slothoz nincs százalékos viszonyítási alap. A defense-figyelmeztetés a bosskrit elleni védelem elvesztését jelezheti. A kérdőjel szett-, proc-, meta- vagy adatfüggő bizonytalanságra utalhat.

Az inspectablak alatti GearLens Shift-panel a megtekintett karakter felszerelésével és aktív specével számol. A tárgytooltip melletti szokásos összehasonlító ablakok a saját felszerelésedet mutatják. Hiányos adatból becslés készülhet, vagy elmaradhat az összevetés. A jelöltnek át kell mennie a beállított tárgyminőség-szűrőn. A viselt összehasonlítási alap más minőségű is lehet.
]=]},
    {id="score", en="GearLensScore calculation", hu="A GearLensScore számítása", enText=[=[
GearLensScore measures the actual equipped set for the selected spec. At level 80, the model calculates the set's utility above the empty-set baseline. It divides by the utility of a fixed spec reference and multiplies by that reference's legacy GearScore. For example, 80% of the reference utility with a 6500 reference GS gives a GLS of 5200. That is a scaling example, not a universal reference.

The calculation uses actual item stats, gems, enchants, working socket bonuses and active metas, with supported cap and profession logic. Tank utility accounts for survival, avoidance and boss critical-hit risk. The character score is buff-free. Procs, set bonuses, glyphs and other non-flat effects are not fully simulated. Below 80 it uses a simpler weighted estimate. The display shows the original GS alongside GLS, for example GS 6100 / GLS 5900. A question mark marks a partial calculation independently of freshness. The ~ marker identifies an archived observation. Model 5 separates older calculation revisions without changing the current formula or deleting GRM history.

The character sheet, Inspect and player tooltip can display GLS. With compatible ElvUI Enhanced it can occupy the Item Level row. A tilde on the GearLens display denotes a modeled estimate, and ? marks a partial result. Missing data may produce no score at all. The score describes gear for a spec and does not measure a player's performance.
]=], huText=[=[
A GearLensScore az adott spechez ténylegesen viselt szettet értékeli. 80-as szinten a modell kiszámolja a szett hasznosságát az üres szetthez képest. Ezt elosztja a spec rögzített referenciaszettjének hasznosságával, és megszorozza annak hagyományos GearScore-jával. Például 80% referenciahasznosság és 6500 referencia-GS mellett a GLS 5200. Ez a skálázást szemlélteti, a referencia specenként eltér.

A számítás a tényleges tárgystatokat, gemeket, enchantokat, teljesülő socketbónuszokat és aktív metákat használja, a támogatott capekkel és szakmafeltételekkel. Tanknál a túlélés, avoidance és bosskrit-kockázat is számít. A karakterpontszám buffmentes. Procokat, szettbónuszokat, glypheket és más nem statikus hatásokat a modell nem szimulál teljesen. 80 alatt egyszerűbb, súlyozott becslést használ. Az eredeti GS a GLS mellett látszik, például GS 6100 / GLS 5900. A kérdőjel a részleges számítást jelzi, a frissességtől függetlenül. A ~ archivált megfigyelést jelöl. Az 5-ös modellazonosító elkülöníti a korábbi számítási változatokat; a jelenlegi képlet és a GRM története megmarad.

A GLS a karakterlapon, Inspectben és a karakter tooltipjében jelenhet meg. Kompatibilis ElvUI Enhanced mellett elfoglalhatja az Item Level sort. A GearLens felületén a hullámjel modellbecslést, a kérdőjel részleges eredményt jelöl. Hiányos adatnál a pontszám el is maradhat. Az érték a gear és a spec párosát jellemzi, játékosteljesítményt nem mér.
]=]},
    {id="inspect", en="Inspect and snapshot status", hu="Inspect és adatállapot", enText=[=[
In Inspect, GearLens uses the other character's class, equipment and active talents. A Marksmanship hunter is evaluated as MM once that spec is known. While talents load, usable profiles of the target's class can show estimates based on available gear and reference talents. Personal cap-based gem advice waits for validated context.

U means a validated snapshot from this session, C means a cached snapshot with its original timestamp, and M means no usable snapshot. U describes the moment of inspection. A character can change gear afterwards. A cached result does not become current just because a tooltip opens.

InspectData owns the request queue. Manual Inspect takes priority. A visible player tooltip can request the displayed character when eligible. Range, combat, unavailable item data and incomplete talents can delay the result. Let the native Inspect complete before checking the new score.
]=], huText=[=[
Inspectben a GearLens a másik karakter kasztját, gearjét és aktív talentjeit használja. Egy Marksmanship hunter értékelése MM alapján fut, amint ismert a spec. Amíg töltődik a talent, a célpont kasztjának használható profiljai becslést mutathatnak az elérhető gearrel és referenciatalentekkel. A személyes capekre épülő gemtanács ellenőrzött adatokra vár.

Az U a munkamenetben ellenőrzött pillanatkép, a C a mentett pillanatkép az eredeti időpontjával, az M a használható pillanatkép hiánya. Az U az inspect pillanatát írja le. A karakter utána válthat geart. A mentett eredmény a tooltip megnyitásától nem frissül.

A kérések sorát az InspectData kezeli. A kézi Inspect elsőbbséget élvez. A karaktertooltip kérhet adatot a megjelenített játékosról, ha inspectelhető. Távolság, harc, hiányzó tárgyadat és hiányos talent késleltetheti az eredményt. Várd meg a kézi Inspect betöltését, majd ellenőrizd az új pontot.
]=]},
    {id="audit", en="Gear audit and advice", hu="Gear-ellenőrzés és tanácsok", enText=[=[
Open /gl or /glraid. Solo, the panel lists your character. In a party or raid, the character selector includes current members as InspectData makes snapshots available. Choose a character from the selector at the top. All 17 equipment slots fit on one page, with gem targets, enchant target and progress; scroll the character selector for larger raids. On an equipped inventory tooltip, gem/enchant rows also show individual suggestions. Gems and legal enchants are compared together using the selected spec, caps, socket bonuses, active meta and profession limits. Non-dominated hybrid gems remain in the candidate list. Existing valid DK runeforges are preserved. Linked changes belong to one saved outfit plan; applying a step updates progress without changing the targets. Choose New plan to replace them. Missing raw enhancement/talent data shows a blocked reason. Green OK in a complete context means the model suggests no replacement. Yellow calls out a change or inactive condition. Red marks missing enhancements. Unverifiable information is treated as unknown.

Advice considers the current set together. For example, two different pieces can each supply a blue gem for one meta. A defense deficit need not be repaired independently on every item. Plans consider eligible gems and enchants, socket bonuses, meta colors, unique gems and known profession limits such as three Dragon's Eyes. The search is bounded and can recommend linked changes across slots. One verified whole-outfit plan is published together for all slots. Hover order does not change that plan. Its required caps precede filler; applying every linked gem and enchant change is necessary to obtain the projected totals.

Your own profession ranks come from the client. For inspected characters, advice uses the InspectData profession report when available. Otherwise a worn profession-only gem or enchant establishes the minimum rank needed to use it. Advice treats other professions as absent. Ordinary consumable enchants can be recommended to a non-Enchanter when legal. The plan changes no items. Applying part of the plan updates progress. Its remaining targets stay fixed until you choose New plan.
]=], huText=[=[
Nyisd meg a /gl vagy /glraid panelt. Egyedül a saját karaktered szerepel. Partyban vagy raidben az aktuális tagok is látszanak, amint az InspectData hozzáfér a pillanatképekhez. Felül a karakterválasztóval válts karaktert. Mind a 17 tárgyhely egy oldalon látszik gemcélokkal, enchantcéllal és készültséggel; nagy raidnél a karakterválasztó görgethető. A viselt tárgy tooltipjében is megjelennek az egyedi javaslatok. A gem és a legális enchant közös összehasonlítást kap a kiválasztott spec, capek, socketbónusz, aktív meta és szakmakorlátok szerint. A nem dominált hibrid gemek a jelöltlistában maradnak. A meglévő érvényes DK runeforge megmarad. A kapcsolt cserék egy mentett szett-tervhez tartoznak; a végrehajtott lépés a készültséget frissíti. Új célokat az Új terv gomb készít. Hiányzó nyers enhancement/talent adatnál az akadály oka látszik. Teljes kontextusban a zöld OK szerint a modell nem javasol cserét. A sárga cserét vagy inaktív feltételt, a piros hiányt jelöl. A nem ellenőrizhető adat ismeretlenként szerepel.

A tanács egyben nézi a szettet. Egy meta két kék gemjét például két külön tárgy is biztosíthatja. A hiányzó defense-t nem kell minden tárgyon külön kipótolni. A terv figyeli a használható gemeket és enchantokat, socketbónuszokat, metaszíneket, egyedi gemeket és az ismert szakmakorlátokat, például a három Dragon's Eye határt. A keresés korlátozott, és összetartozó cseréket is javasolhat több sloton. Minden tárgyhely egy közös, ellenőrzött szett-tervet kap. Az egér sorrendje nem változtatja meg a tervet. A szükséges capek megelőzik a fillert; a vetített értékhez az összes kapcsolt gem- és enchantcsere szükséges.

A saját szakmarangokat a kliens adja. Idegen karakternél az ajánlás az InspectData szakmajelentését használja, ha van ilyen. Ennek hiányában a teljes viselt felszerelés szakmához kötött gemjei és enchantjai alapján következtet a használatukhoz szükséges legkisebb rangra. Minden más szakmát hiányzónak tekint. A közönséges, más által elkészíthető enchant szakma nélküli viselőnek is ajánlható, ha használhatja. A terv nem módosít tárgyakat. A kézzel elvégzett csere a készültséget frissíti; a többi cél az Új terv gombig rögzített marad.
]=]},
    {id="loot", en="Group upgrade list", hu="Csoportos upgrade-lista", enText=[=[
In a party or raid, hold Alt over an item to show a group upgrade section alongside the class/spec list. GearLens compares the item against each member's own active profile and recorded gear. It lists positive upgrades and skips members already wearing that item ID, members who cannot use it, and members without usable inputs. Empty-slot upgrades have no percentage.

For example, a ranged weapon can rank highly for a hunter with an older ranged weapon and be absent for a hunter already wearing it. Bags cannot be inspected. The order reflects the modeled slot change, with uncertainty for effects the model cannot fully evaluate. Use guild loot rules and player context when making the actual allocation.

The list is calculated as needed for the hovered item, may fill after a brief wait, and can be scrolled when long. Releasing Alt or closing the tooltip releases the ranking. GearLens keeps no persistent loot list.
]=], huText=[=[
Partyban vagy raidben Alt alatt a kaszt- és speclista mellett külön csoportos upgrade-rész látható. A GearLens tagonként a saját aktív profilhoz és rögzített felszereléshez hasonlítja a tárgyat. Pozitív upgrade-eket listáz. Kihagyja, aki már viseli ugyanezt a tárgyazonosítót, aki nem használhatja, vagy akiről nincs használható bemenet. Üres slotnál nincs százalék.

Egy ranged fegyver például előre kerülhet egy régebbi fegyvert használó hunternél, miközben kimarad az a hunter, aki már viseli. A táska tartalma nem inspectelhető. A sorrend a slotcsere modell szerinti értéke, a nem teljesen modellezett hatások bizonytalanságával. A tényleges kiosztásnál a guild loot szabályai és a játékos helyzete számít.

A lista az éppen nézett tárgyra, igény szerint készül. Rövid várakozás után telhet meg, hosszú listánál görgethető. Alt elengedésekor vagy a tooltip bezárásakor az ideiglenes rangsor felszabadul. A GearLens nem tartósít lootlistát.
]=]},
    {id="settings", en="Settings and compatibility", hu="Beállítások és kompatibilitás", enText=[=[
In /ec > Mortoize’s GearLens, start with automatic role selection. Pick an explicit role for your own character when the intended job differs from the talent-based choice, such as Feral Bear versus Cat or a Death Knight tank. The inspection view still uses the inspected character's own profile.

The raid options assume a 3% spell-hit debuff and the 5% and 3% spell-haste buffs used in comparison and advice. The spell-hit assumption does not stack with your own equivalent debuff. Compare two candidates under the same settings. The character GLS model is buff-free.

Quality filters cover uncommon through legendary items. Detailed tooltip settings control selected classes/specs, one best row per class or all selected specs, usefulness, list labels and source notes. GearLensScore and gem/enchant advice have separate switches.

GearScore Lite API supplies original GS to callers of GearScore_GetScore and GearScore_GetItemScore. Disable that option to restore the installed GearScore Lite functions. GearLensScore continues to use its own metric. A legacy GS parsed from a Guild Note in GRM is the published note value and may be older than a fresh inspection.
]=], huText=[=[
Az /ec > Mortoize’s GearLens alatt érdemes automatikus szereppel kezdeni. Saját karakteredhez válassz kézzel szerepet, ha a szettet másra használod, mint amit a talentfelismerés kijelöl. Ilyen lehet a Feral Bear és Cat különválasztása vagy egy Death Knight tank. Inspectben továbbra is a megtekintett karakter profilja az alap.

A raidkapcsolók az összehasonlításhoz és a tanácshoz 3% spell-hit debuffot és 5%, illetve 3% spell-haste buffot feltételeznek. Az egyenértékű saját spell-hit debuff nem adódik hozzá kétszer. Két jelöltet azonos beállításokkal hasonlíts össze. A karakter GLS modellje buffmentes.

A minőségszűrő a zöldtől a narancsig állítható. A részletes tooltipnél kiválaszthatod a kasztokat és speceket, a kasztonkénti legjobb vagy összes kiválasztott sort, a hasznosságot, listajelölést és forrásmegjegyzést. A GearLensScore és a gem/enchant tanács külön kapcsolható.

A GearScore Lite API az eredeti GS-t adja a GearScore_GetScore és GearScore_GetItemScore hívóinak. Kikapcsoláskor a telepített GearScore Lite függvényei állnak vissza. A GearLensScore továbbra is a saját metrikáját használja. A GRM által a Guild Note-ból olvasott hagyományos GS a közzétett note értéke, amely régebbi lehet a friss inspectnél.
]=]},
    {id="architecture", en="Shared data and memory", hu="Közös adatok és memória", enText=[=[
InspectData reads gear and talents once through the shared queue. GearLens uses the snapshot to calculate a result tied to its input fingerprint and formula version. A new snapshot, relevant profession report or model version can require a new calculation. Looking up a score does not change the inspect timestamp.

Guild snapshots and eligible results can be saved in InspectData. A group guest's data is temporary, and a displayed outsider's data is limited to the current view. GearLens keeps no second persistent guild database. GRM can show the stored score separately from note GS. PlayerAlias can read the existing score for new chat messages.

GearLens decodes item data on demand and works with bounded caches. Advice and ranking are working data, not saved item history. The packed storage statistic in /ec > InspectData measures archive payload. It does not include all memory used by decoded records, item data or interface frames.
]=], huText=[=[
Az InspectData a közös soron olvassa a geart és a talentet. A GearLens a pillanatképből számol, és az eredményt a bemenet lenyomatához és a képlet verziójához köti. Új pillanatkép, releváns szakmajelentés vagy modellverzió esetén új számításra lehet szükség. A score lekérése nem változtatja meg az inspect időpontját.

Guildtag pillanatképe és menthető eredménye az InspectDatában maradhat. A csoportvendég adata átmeneti, az éppen megjelenített külső karakter adata a megtekintéshez kötött. A GearLens nem tart fenn második tartós guildadatbázist. A GRM a mentett score-t a note GS-től elkülönítve mutathatja. A PlayerAlias a meglévő pontot olvashatja az új chatsorokhoz.

A GearLens igény szerint bontja ki a tárgyadatokat, és korlátos gyorsítótárakkal dolgozik. A tanács és a rangsor ideiglenes munkadat, nem mentett tárgyelőzmény. Az /ec > InspectData alatt a tömör méret az archívum adattartalmát mutatja. A kibontott rekordok, tárgyadatok és felületi elemek teljes memóriaigénye nem szerepel benne.
]=]},
    {id="native", en="Native item model", hu="Natív tárgymodell", enText=[=[
Every equipped item is read from native client information and base stats. No equipment fact database is shipped. Class and armor/weapon restrictions still apply. Suffix variants are identified separately, so two random versions of the same item do not share a score. Scaling items retain their link level.

For example, an unknown cloth chest with intellect, spell power and crit can receive scores for the usable caster and healer specs. Shift can compare it with the equipped chest. Native evaluation is marked as an estimate. A missing item-cache response must arrive before it can be evaluated.

Socket bonuses, special procs and set effects cannot always be recovered reliably from native stats. A character result using this fallback is partial and is not stored as a complete GLS. There are at most 32 decoded native records, with one reusable tooltip reader and no persistent item history.
]=], huText=[=[
Minden felszerelés adata a kliensből érkezik. A csomag nem tartalmaz felszerelés-adatbázist. A kaszt-, páncél- és fegyverkorlátozások továbbra is érvényesek. A véletlen statváltozatok külön azonosítót kapnak, így ugyanannak a tárgynak két változata külön pontot kaphat. A skálázódó tárgy linkben szereplő szintje is megmarad.

Egy ismeretlen, intellectet, spell powert és critet adó cloth mellkas például a használható caster- és healer-specekhez is kaphat pontot. Shift alatt a viselt mellkassal is összevethető. A játékból olvasott értékelés becslésjelölést kap. Hiányzó kliensadatnál meg kell várni a tárgyadat betöltését.

A socketbónusz, az egyedi proc és a szetthatás nem mindig olvasható ki megbízhatóan az alapstatokból. Az ilyen tárgyat használó karakter GLS-e részleges, ezért teljes eredményként nem kerül a tárba. Legfeljebb 32 kibontott natív tárgy marad a cache-ben, egy újrahasznált tooltipolvasóval és tartós tárgyelőzmény nélkül.
]=]},
    {id="legacy", en="Original GS and leveling", hu="Eredeti GS és szintezés", enText=[=[
The embedded GearScore engine follows GearScoreLite 3x04 by Mirrikat45. An item's original GS uses its level, quality and equipment-slot multiplier. A character total applies the original Hunter weapon weights and Titan's Grip treatment. The original heirloom convention is retained. A separate GearScoreLite installation is optional.

GS and GLS answer different comparisons. Two items with the same level, quality and slot have the same GS even when their stats fit different specs. GLS evaluates the actual outfit with the selected spec's model. Both are shown together on player tooltips, the character sheet and Inspect. Item tooltips show original GS above the spec rows.

Below level 80, stat-weighted gem and enchant advice can be available from complete inputs. It uses the recipient's level and confirmed professions, plus the enchant's minimum target item level and equipment restrictions. Advice model 1 uses original level-specific rating conversion from 1 to 80; it assumes a PvE target up to three levels above and maximum weapon skill. The separate historical score model remains unchanged. Proc and movement choices remain estimates and supported valid existing choices can be kept.
]=], huText=[=[
A beépített GearScore motor Mirrikat45 GearScoreLite 3x04 képletét követi. A tárgy eredeti GS-e a tárgyszintből, minőségből és slothorzóból készül. A karakterösszeg az eredeti hunterfegyver-súlyokat és a Titan's Grip kezelését is alkalmazza. Az eredeti heirloom-szabály megmarad. A GearScoreLite külön telepítése opcionális.

A GS és a GLS más összehasonlítást ad. Azonos szintű, minőségű és azonos helyre való két tárgy GS-e azonos, miközben statjaik más spechez illhetnek. A GLS a tényleges szettet értékeli a kiválasztott spec modelljével. A karaktertooltip, karakterlap és Inspect együtt mutatja őket. A tárgytooltipen az eredeti GS a specsorok fölött látszik.

80-as szint alatt teljes bemenetnél statokkal súlyozott gem- és enchanttanács is elérhető. Figyeli a viselő szintjét és igazolt szakmáit, valamint az enchant minimális céltárgyszintjét és felszerelési korlátait. Az 1-es ajánlási modell az eredeti, szintenkénti ratingkonverziót használja 1–80 között; legfeljebb három szinttel magasabb PvE célpontot és maximális fegyverskillt feltételez. A külön történeti pontmodell megmarad. A proc- és mozgási hatások becslések maradnak, a támogatott, működő meglévő választás megőrizhető.
]=]},
    {id="trouble", en="Troubleshooting checklist", hu="Hibaelhárítás", enText=[=[
No GearLens menus or scores. Verify ElvUI and InspectData are enabled and installed beside GearLens. Restart WoW after replacing addon folders. If only GLS is absent, check its own toggle.

No item rows. Try a known item of an enabled quality. Check whether the profile can equip it and whether Alt details are enabled. Unknown item data can prevent evaluation. If Shift compares an unexpected ring or weapon, inspect the replaced slot or slots.

No player score or an unexpected score. Check U/C/M, level, active spec, the actually equipped set and the comparison's role assumptions. Wait for inspectable range and leave combat, then try a normal Inspect. The first group snapshot can remain in use for the group session. Missing enhancements can make a displayed result partial.

If the guild archive must be rebuilt, clear it from /ec > InspectData. This removes saved guild gear, profession reports and metrics together. A subsequent inspection can repopulate it.
]=], huText=[=[
Nincs GearLens menü vagy pont. Ellenőrizd, hogy az ElvUI és az InspectData a GearLens mellett van és engedélyezett. Addonmappa-csere után indítsd újra a WoW-ot. Ha csak a GLS hiányzik, nézd meg a saját kapcsolóját.

Nincsenek tárgysorok. Próbálj ismert tárgyat engedélyezett minőségből. Ellenőrizd, hogy a profil használhatja-e, és aktív-e az Alt-részletezés. Ismeretlen tárgyadatnál elmaradhat a pontozás. Ha Shift alatt váratlan gyűrűt vagy fegyvert hasonlít össze, nézd meg a kiváltott helyet vagy helyeket.

Hiányzó vagy szokatlan karakterpont. Ellenőrizd az U/C/M állapotot, szintet, aktív specet, a ténylegesen viselt szettet és az összevetés szerepfeltételeit. Menj inspecttávolságba, várd meg a harc végét, és próbálj kézi Inspectet. A csoport első pillanatképe a munkamenetben tovább használható. Ismeretlen gem vagy enchant részleges eredményt adhat.

Ha a guildarchívumot újra kell építeni, az /ec > InspectData alatt üríthető. A művelet együtt törli a mentett guild geart, szakmajelentéseket és pontszámokat. Egy későbbi inspect ismét feltöltheti.
]=]},
}

table.insert(topics, {id="comparison",en="Talent and glyph comparison",hu="Talent- és glyphösszevetés",enText=[=[
Shift-click a template to pin a comparison for the selected Spec 1, Spec 2 or summoned pet family. A normal click edits the template instead. Red talent borders and signed numbers compare learned ranks with the pinned target. Negative differences require a normal talent reset; pending preview points do not count as learned. Close comparison to edit talent ranks.

Major and Minor glyphs are compared as separate unordered sets. Socket types come from the client, not the native slot number. Red glyph borders show a missing or different choice; hover shows the current glyph, target and quantity in your bags. Locked slots and unavailable data remain distinct. Use the physical glyph from your bag, then left-click a matching active socket; replacements require confirmation. Shift-right-click removes an installed glyph after confirmation. Inactive specs must be activated first, outside combat.

Pinned targets remain independent of library edits and are saved per character and talent group. A dismissed pet disables Pet and returns to the character group; its target is preserved. Template purpose, source and verification status explain which raid size, gear or utility assumptions it covers. Multiple alternatives can serve one spec; a reference label is not current Warmane BiS approval.
]=],huText=[=[
Shift+kattintással rögzíts sablont a kijelölt Spec 1, Spec 2 vagy megidézett petcsalád összevetéséhez. A normál kattintás a sablont szerkeszti. A piros talentkeret és az előjeles szám a megtanult rang és a rögzített cél különbsége. Negatív eltéréshez normál talentreset kell; a függő preview nem megtanult pont. Talentpont szerkesztéséhez zárd be az összevetést.

A Major és Minor glyphek külön, sorrendfüggetlen készletként hasonlíthatók össze. A foglalattípust a kliens adja, nem a natív sorszám. Piros keretnél a glyph hiányzik vagy eltér; az egér megmutatja a jelenlegi és a célglyphet, valamint a táskában lévő mennyiséget. A zárt foglalat és az ismeretlen adat külön állapot. Használd a táska fizikai glyphjét, majd bal kattintás egy illeszkedő aktív foglalatra; cserénél megerősítés kell. Shift+jobb kattintás megerősítés után eltávolítja a viselt glyphet. Inaktív specet előbb aktiválni kell, harcon kívül.

A rögzített cél független a könyvtári sablon későbbi szerkesztésétől, karakterenként és talentcsoportonként mentődik. Pet elbocsátásakor a Pet gomb letiltódik és visszatér a karaktercsoport; a pet célja megmarad. A sablon célleírása, forrása és státusza jelzi a raidméretet, geart és utility-feltételeket. Egy spechez több alternatíva is tartozhat; a referencia nem jelent aktuális Warmane BiS-jóváhagyást.
]=]})
table.insert(topics, {id="caps",en="Caps and locked plans",hu="Capek és rögzített tervek",enText=[=[
The plan evaluates the whole outfit for the recipient’s level, class, active specialization, race, talents, glyphs and known professions. Required supported targets and meta activation come before filler. Targets are conditional: spell hit depends on talents and the selected raid debuff; expertise depends on race and weapon; a healer haste target depends on the selected rotation/buffs. Raid assumptions are settings, not observed buffs.

Choose Armor Penetration AUTO for the supported physical builds: use a reachable hard-cap plan, otherwise a supported proc soft target or primary-stat plan. HARD keeps the hard-cap goal and reports a deficit; OFF selects a primary-stat build. A proc target includes the relevant supported proc amount. Haste soft targets can be disabled when their rotation assumptions do not apply. Unreachable targets remain visible; the bounded search is not a global DPS/HPS simulation.

The first complete plan is locked per character and talent group. Apply its linked gem/enchant steps together; the audit and equipped item tooltip show the same remaining targets. Progress changes, targets stay fixed. Changed gear, talents, professions or source settings can mark it stale. New plan explicitly replaces the targets. Incomplete native data is reread at most ten times outside combat; an unresolved item or effect is named instead of receiving guessed stats.
]=],huText=[=[
A terv a teljes felszerelést vizsgálja a viselő szintje, kasztja, aktív specje, faja, talentjei, glyphjei és ismert szakmái szerint. A támogatott kötelező célértékek és az aktív meta megelőzik a fillert. A cél feltételes: a spell hit talent- és raiddebuff-függő, az expertise faj- és fegyverfüggő, a healer haste pedig a választott rotációtól és buffoktól függ. A raidfeltétel beállítás, nem megfigyelt buff.

A támogatott physical buildeknél az Armor Penetration AUTO elérhető hard capet választ, egyébként támogatott proc soft célt vagy primary stat tervet. A HARD megtartja a hard cap célt és jelzi a hiányt; az OFF primary stat buildet választ. A proc cél az érintett támogatott proc mennyiségét is figyeli. A haste soft cél kikapcsolható, ha a rotációs feltétele nem érvényes. Elérhetetlen cél esetén a hiány látható; a korlátozott keresés nem globális DPS/HPS szimuláció.

Az első teljes terv karakterenként és talentcsoportonként rögzül. A kapcsolt gem/enchant lépéseit együtt kövesd; az ellenőrző és a viselt tárgy tooltipje azonos hátralévő célokat mutat. A készültség változik, a cél nem. Gear-, talent-, szakma- vagy beszerzésibeállítás-változás elavulttá teheti. Új célt az Új terv készít. Hiányos natív adatot legfeljebb tízszer olvas újra harcon kívül; a továbbra sem ismert tárgyat vagy hatást megnevezi, statot nem talál ki.
]=]})
table.insert(topics, {id="sources",en="Enchant acquisition filters",hu="Enchantok beszerzési szűrése",enText=[=[
In /ec > GearLens > My character, Exclude enchants purchased with honor and Exclude Wintergrasp / arena enchants are independent switches. Both exclusions are enabled by default. They restrict new acquisitions by their source, not by resilience or the word Gladiator. Ordinary crafted/tradeable consumables and reputation purchases stay eligible when their application rules allow them.

An already worn enchant still supplies its real stats and may remain in place. Changing a source setting marks the saved plan stale; blocked old targets are labelled excluded. Choose New plan to calculate allowed replacements. Removing a previously worn excluded enchant can make restoring it a new blocked acquisition. The filters do not spend currency, buy items or apply enchants.
]=],huText=[=[
Az /ec > GearLens > Saját karakter alatt a Honorért vásárolható enchantok kizárása és a Wintergrasp / arena enchantok kizárása külön kapcsoló. Alapból mindkét kizárás aktív. Az új beszerzést a forrás szerint szűrik, nem a resilience vagy a Gladiator név alapján. A közönséges készíthető/kereskedhető enchantok és a reputációs beszerzés elérhetők maradnak, ha a felrakási feltételeik teljesülnek.

A már viselt enchant valódi statja továbbra is számít, a helyén maradhat. Forrásbeállítás módosításakor a mentett terv elavult; a tiltott régi cél kizártként jelölt. Az Új terv számol engedélyezett alternatívát. Egy korábban viselt, kizárt enchant eltávolítása után a visszarakása már tiltott új beszerzés lehet. A szűrő nem költ valutát, nem vásárol és nem enchantol.
]=]})

function A.GetLanguage()
    local language = ElvUI_GearLensLanguage
    if language == "hu" or language == "en" then return language end
    return "hu"
end

function A.Translate(english, hungarian)
    if A.GetLanguage() == "hu" then return hungarian end
    return english
end

A.HelpTitle = "Mortoize's GearLens"

function A.SetLanguage(value)
    if value ~= "en" and value ~= "hu" then return end
    ElvUI_GearLensLanguage = value
    local registry=E.Libs and E.Libs.AceConfigRegistry
    if registry then registry:NotifyChange("ElvUI") end
end

function A.HelpPages()
    local pages = {}
    for index,topic in ipairs(topics) do
        pages[index] = {id=topic.id or index, title=A.Translate(topic.en,topic.hu),
            text=A.Translate(topic.enText,topic.huText)}
        if topic.id=="audit" or topic.id=="start" then
            pages[index].text=pages[index].text.."\n\n"..A.Translate(
                "/gl and minimap left-click open your character sheet and its Sidekick; /glraid or middle/Shift-left opens the detached group audit. The inspect audit button attaches the inspected character's plan. The header detaches/moves the plan through ElvUI; Attached reconnects it. The attached view closes with its sheet, while a detached view stays open. Another character in the selector detaches the view. All 17 slots fit at the standard size; a short screen uses a scroll viewport without shrinking the font. Settings and minimap visibility: /ec > GearLens > Layout and minimap. A collected icon belongs to the Carbonite button dock. Right-click opens talents and glyphs, Ctrl-left opens this help, Alt-left opens layout options. No gesture replaces locked targets or learns talents automatically.",
                "A /gl és a minimap bal kattintása a saját karakterlapot és Sidekickjét nyitja; a /glraid vagy középső/Shift+bal az önálló csoportauditot. Az inspect Ellenőrzés gombja a vizsgált karakter tervét csatolja. A fejlécen húzva leválaszthatod és ElvUI-val mozgathatod; a Csatolt gomb visszacsatolja. A csatolt nézet a karakterlappal bezárul, az önálló nyitva marad. Másik karakter választásakor a nézet leválik. Normál méreten mind a 17 hely elfér; alacsony képernyőn görgetés segít, a font kicsinyítése nélkül. Beállítások és minimapláthatóság: /ec > GearLens > Elrendezés és minimap. A begyűjtött ikon helyzetét a Carbonite gombdokk kezeli. Jobb katt: talentek és glyphek; Ctrl+bal: súgó; Alt+bal: elrendezés. A gyorsgombok nem cserélik a rögzített célokat és nem tanítanak automatikusan talentet.")
        end
        if topic.id=="talents" or topic.id=="audit" then
            pages[index].text=pages[index].text.."\n\n"..A.Translate(
                "An active textbox has a persistent blue border and a native blinking caret. Clicking another field, disabling/hiding it or closing its dialog restores the resting border. The name, description and import/export editors and all help searches use the same focus rule. Mover coordinate editors receive it only while a GearLens mover is selected.",
                "Az aktív textbox tartós kék keretet és natív villogó kurzort kap. Másik mezőre kattintva, tiltáskor, elrejtéskor vagy a dialógus bezárásakor az eredeti keret áll vissza. A név-, leírás-, import/export-mező és minden súgókereső azonos fókuszszabályt használ. A mozgató koordinátamezői csak kijelölt GearLens mozgatónál kapják ezt a stílust.")
        end
    end
    for i,page in ipairs(pages) do if page.id=="start" then table.remove(pages,i);table.insert(pages,1,page);break end end
    return pages
end

local helpState={topic="start",query=""}
local function pageByID(id)
    for _,page in ipairs(A.HelpPages()) do if page.id==id then return page end end
end
local function matches(page)
    local query=helpState.query:lower()
    return query=="" or (page.title.."\n"..page.text):lower():find(query,1,true)~=nil
end
function A.HelpTopic()
    local page=pageByID(helpState.topic)
    if page and matches(page) then return page.id end
    for _,candidate in ipairs(A.HelpPages()) do if matches(candidate) then return candidate.id end end
    return "noResults"
end
local function navigate(id)
    helpState.topic=id
    local dialog=E.Libs and E.Libs.AceConfigDialog
    if dialog and dialog.SelectGroup and dialog.OpenFrames and dialog.OpenFrames.ElvUI then
        dialog:SelectGroup("ElvUI","gearLens","offlineHelp",A.HelpTopic())
    end
end
function A.OpenHelp(topic)
    helpState.query="";helpState.topic=pageByID(topic) and topic or helpState.topic
    return A:OpenElvUIHelp()
end
function A.BuildHelpOptions()
    local groups={}
    local function chapter(id,order)
        local args={
            language={type="select",order=1,width="normal",name=function() return A.Translate("Language","Nyelv") end,
                values={en="English",hu="Magyar"},sorting={"en","hu"},get=A.GetLanguage,
                set=function(_,v) A.SetLanguage(v);navigate(id) end},
            search={type="input",order=2,width="double",name=function() return A.Translate("Search topics","Témák keresése") end,
                get=function() return helpState.query end,set=function(_,v) helpState.query=v;navigate(id) end},
            title={type="header",order=3,name=function()
                helpState.topic=id;local page=pageByID(id)
                return A:ColorText("gold",page and page.title or A.Translate("No matching topic.","Nincs megfelelő témakör."))
            end},
        }
        local page=pageByID(id);local count=0
        for text in ((page and page.text or "").."\n\n"):gmatch("(.-)\n%s*\n") do if text:match("%S") then
            count=count+1;local paragraph=count
            args["paragraph"..count]={type="description",order=3+count,width="full",fontSize="medium",name=function()
                local current=pageByID(id);local n=0
                for value in ((current and current.text or "").."\n\n"):gmatch("(.-)\n%s*\n") do
                    if value:match("%S") then n=n+1;if n==paragraph then return value:gsub("^%s+","") end end
                end
                return ""
            end}
        end end
        return {type="group",order=order,name=function()
            local current=pageByID(id);return current and current.title or A.Translate("No matching topic.","Nincs megfelelő témakör.")
        end,hidden=function() local current=pageByID(id);return current and not matches(current) or not current and A.HelpTopic()~="noResults" end,args=args}
    end
    for order,page in ipairs(A.HelpPages()) do groups[page.id]=chapter(page.id,order) end
    groups.noResults=chapter("noResults",999)
    for key,option in pairs(chapter("start",0).args) do groups[key]=option end
    return {type="group",order=90,childGroups="tree",name=function() return A.Translate("Help","Súgó") end,args=groups}
end

SlashCmdList = SlashCmdList or {}
SLASH_ELVUI_GEARLENSHELP1 = "/glhelp"
SlashCmdList.ELVUI_GEARLENSHELP = function() A.OpenHelp() end

local english = {
    ["Tárgyadat nem olvasható"] = "Item data unavailable",
    ["Ismeretlen gemhatás"] = "Unknown gem effect",
    ["Ismeretlen enchant"] = "Unknown enchant",
    ["Socketbónusz nem olvasható"] = "Socket bonus unreadable",
    ["Socketbónusz még hiányzik"] = "Socket bonus still missing",
    ["A foglalatok adatai még hiányosak"] = "Socket layout is incomplete",
    ["Tárgyleírás még hiányzik"] = "Item tooltip still missing",
    ["Honorért vásárolható enchantok kizárása"] = "Exclude enchants purchased with honor",
    ["Ne ajánljon új, honorból beszerezhető enchantot. A már viselt enchant megmaradhat, statjai beleszámítanak. Módosítás után a rögzített terv elavult: az Új terv gombbal számolj új célokat. A resilience önmagában nem kizáró ok."] = "Do not recommend new enchants requiring honor. Already worn enchants may be kept and their stats still count. Changing this setting marks the locked plan outdated: use New plan to calculate new targets. Resilience alone is not an exclusion.",
    ["Wintergrasp / arena enchantok kizárása"] = "Exclude Wintergrasp / arena enchants",
    ["A Stone Keeper's Shard, Wintergrasp Mark of Honor vagy arenapont beszerzésű közvetlen enchantokat zárja ki. A honoros tételeket a külön honorkapcsoló kezeli. A kereskedhető, készíthető enchantokat és a reputációs beszerzést nem zárja ki. Változtatás után Új terv szükséges."] = "Exclude direct enchant applications acquired with Stone Keeper's Shards, Wintergrasp Marks of Honor or arena points. Honor purchases use the separate honor toggle. Tradeable/crafted enchants and reputation purchases remain available. Use New plan after changes.",
    ["PvP-valuta miatt kizárt · Új terv"] = "Excluded: PvP currency · New plan",
    ["Korábbi cél:"] = "Previous target:",
    ["Hiányos hatásmodell"] = "Incomplete effect model",
    ["Proc / relic / szett: hiányos hatásmodell; tanácsadás szünetel."] = "Proc / relic / set: incomplete effect model; advice paused.",
    ["On-use becslés; időzítés és közös cooldown nincs szimulálva."] = "On-use estimate; timing and shared cooldowns are not simulated.",
    ["Blood/Frost tank és Feral esetén válassz szerepet, ha az automatikus felismerés eltér attól, amire a felszerelést használod."] = "Choose a role for Blood, Frost or Feral when automatic detection differs from how you use the gear.",
    ["Karakter- és tárgy-tooltip, saját karakterlap és inspect. Tényleges felszerelés, a specreferencia hagyományos GS-éhez igazított skálán."] = "Show the actual equipped gear score on tooltips, character sheets and inspect, calibrated to the reference outfit for the spec.",
    ["Mely tárgyak kapjanak GearLens-értékelést? A szűrő a normál tooltipre, az Alt-részletekre és a Shift-összehasonlítás jelöltjére is érvényes. A viselt összehasonlítási alap más minőségű is lehet."] = "Choose which item qualities GearLens evaluates. The filter applies to normal, Alt and Shift candidate tooltips. Equipped comparison gear may have a different quality.",
    ["Alapból mind a négy minőség engedélyezett. Fejlődés közben hagyd bekapcsolva a zöldet és a kéket is; csak raid tárgyakhoz szűkíthetsz lilára és narancsra. A pontozáshoz a kliensből betöltött tárgyadat szükséges."] = "All four qualities are enabled by default. Keep uncommon and rare items while levelling. Narrow the filter for raid gear. Scores require native item data to be available.",
    ["Az Alt alatt megnyíló részletes tooltip tartalma. A normál tooltip saját class-pontjai és a Shift-összehasonlítás változatlanul működnek. A beállítások karakterhelyiek."] = "Choose what Alt shows in the detailed tooltip. These settings are character-local.",
    ["Egy lista: név, talent/spec, U/C/M. Karakterre kattintva nyílnak le a konkrét cserejavaslatok. Csoport nélkül csak a saját karaktered szerepel. A guild-cache tömör mentés, külön nézet és 100 fős korlát nélkül."] = "Select a character for suggestions. U is read this session, C is cached and M is missing. Outside a group the panel shows your character.",
    ["Class megjelenítése"] = "Show class",
    ["Megjeleníthető specek"] = "Displayed specs",
    ["Saját karakter"] = "My character",
    ["Ellenőrző panel (/gl)"] = "Gear audit panel (/gl)",
    ["Aktív szerep / spec"] = "Active role / spec",
    ["Automatikus (talent / szerep)"] = "Automatic (talent / role)",
    ["Gem / enchant javaslatok"] = "Gem / enchant suggestions",
    ["Raid: 5% és 3% spell haste"] = "Raid: 5% and 3% spell haste",
    ["Tárgyminőség"] = "Item quality",
    ["Figyelt minőségek"] = "Tracked qualities",
    ["Részletes tooltip"] = "Detailed tooltip",
    ["Részletes tooltip engedélyezése"] = "Enable detailed tooltip",
    ["Megjelenítés"] = "Display mode",
    ["Classonként a legjobb kiválasztott spec"] = "Best selected spec per class",
    ["Összes kiválasztott spec"] = "All selected specs",
    ["Hasznossági százalék"] = "Usefulness percentage",
    ["BiS / Alternatív BiS / Pre-BiS jelölések"] = "BiS / Alternative BiS / Pre-BiS badges",
    ["Rövid forrásmegjegyzés"] = "Source note",
    ["Minden class és spec"] = "All classes and specs",
    ["Csak a saját class"] = "My class only",
    ["Alaphelyzet"] = "Restore defaults",
    ["Classok és specek"] = "Classes and specs",
    ["Ellenőrzés"] = "Gear audit",
    ["Ellenőrző panel"] = "Gear audit panel",
    ["Guild-cache törlése"] = "Clear guild cache",
    ["Név"] = "Name",
    ["Állapot"] = "Status",
    [" · Felszerelés-ellenőrzés"] = " · Gear audit",
    ["U = frissen beolvasva · C = cache · M = nincs adat"] = "U = read this session · C = cached · M = missing",
    ["Hiba / csere"] = "Issue / replacement",
    ["Hiány"] = "Missing",
    ["betöltés..."] = "loading...",
    ["nincs aktív talent"] = "no active spec",
    ["nincs referencia"] = "no reference",
    ["Talentadat betöltése..."] = "Loading talents...",
    ["Inspect adat nem elérhető"] = "Inspect data unavailable",
    ["Számítás..."] = "Calculating...",
    ["Becsült csere"] = "Estimated upgrade",
    ["Hasznosság"] = "Usefulness",
    ["Inspect adat betöltés..."] = "Loading inspect data...",
    ["Tárgyadat hiányzik"] = "Item data missing",
    ["Alternatíva"] = "Alternative",
    ["Nincs kiválasztott, használható profil."] = "No eligible profile selected.",
    ["Nincs kimutatható upgrade az értékelhető tagoknál."] = "No upgrade found for members with usable data.",
    ["Szakmához kötött bónusz nem igazolt."] = "Profession-restricted bonus is unverified.",
    ["Játékból olvasott statbecslés; egyedi hatások részlegesek."] = "Native stat estimate; special effects are partial.",
    ["GearScore Lite API"] = "GearScore Lite API",
    ["Az eredeti GearScore számítást biztosítja a GearScore Lite API-t használó addonoknak. Kikapcsolva visszaállnak a telepített GearScore Lite függvényei."] = "Provide original GS to GearScore Lite API callers. Disable to restore installed GearScore Lite functions.",
    ["Gem/enchant tanácsadás kikapcsolva."] = "Gem/enchant advice is disabled.",
    ["Karakteradat betöltése; ajánlás még nincs."] = "Loading character data; advice is not ready.",
    ["Talent vagy értékelési profil hiányzik; ajánlás még nincs."] = "Talents or evaluation profile missing; advice is not ready.",
    ["Tárgy/gem/enchant vagy socketbónusz adata hiányzik; ajánlás még nincs."] = "Item/gem/enchant or socket bonus data missing; advice is not ready.",
    ["Feltételes statjavaslat: proc/meta/relic/szetthatás nincs teljesen modellezve."] = "Conditional stat suggestion: proc/meta/relic/set effects are not fully modeled.",
    ["Feltételes statjavaslat: on-use időzítés/közös cooldown csak becsült."] = "Conditional stat suggestion: on-use timing/shared cooldown is estimated.",
    ["Feltételes statjavaslat: a választott proc/metahatás nem teljesen modellezett."] = "Conditional stat suggestion: the proposed proc/meta effect is not fully modeled.",
    ["A részleges modellben nincs kimutatott csere; ez nem teljes OK."] = "No replacement found by the partial model; this is not a complete OK.",
    ["feltételes"] = "conditional",
    ["Proc / relic / szett: hiányos hatásmodell; a statjavaslat feltételes."] = "Proc / relic / set: incomplete effect model; stat suggestions are conditional.",
    ["Hiányzó helyek kitöltési javaslata; meglévő gem/enchant cseréje nincs igazolva."] = "Suggestions fill empty sockets/enchant slots; replacing existing enhancements is not validated.",
    ["Hiányzó helyek kitöltési javaslata; on-use időzítés becsült, meglévő cseréje nincs igazolva."] = "Suggestions fill empty slots; on-use timing is estimated and existing replacements are not validated.",
    ["Hiányos hatásmodell:"] = "Unmodeled effects:",
    ["Meglévő; csere nincs igazolva"] = "Present; replacement not validated",
    ["Tárgyhatás részleges:"] = "Partial item effect:",
    ["Tárgyhatás részleges; nincs igazolt proc/szettszámítás."] = "Partial item effect; proc/set calculation is not validated.",
    ["Hatásállapotokkal ellenőrzött csere:"] = "Replacement validated across effect states:",
    ["A javasolt hatás nem számolható; nincs igazolt csere."] = "The effect cannot be evaluated; no validated replacement.",
    ["A csere eredménye a procállapottól függ; nincs egyértelmű ajánlás."] = "The result depends on proc state; no unambiguous recommendation.",
    ["A hatásállapotokat külön ellenőrizzük; a procuptime nem feltételezett."] = "Effect states are evaluated separately; proc uptime is not assumed.",
    ["Összetartozó metaterv: a gemcserék együtt alkalmazandók, külön nem igazolt upgrade."] = "Linked meta plan: apply its gem changes together; individual swaps are not validated upgrades.",
    ["hatásállapotok ellenőrizve"] = "effect states checked",
    ["Eltérő metaprofil"] = "Different meta profile",
    ["Hiány:"] = "Missing:",
    ["Bosskrit-kockázat"] = "Boss critical-hit risk",
    ["Célértékek"] = "Targets",
    ["A teljes javaslattal sem teljesül minden cél."] = "The complete proposal still leaves unmet targets.",
    ["Célértékek teljesülnek"] = "Targets reached",
    ["Hiányzó célérték"] = "Unmet target",
    ["talent / raid haste"] = "talents / raid haste",
    ["ArP proc"] = "ArP proc",
    ["Party: Heroic Presence"] = "Party: Heroic Presence",
    ["Az ajánlásban számolj az állandó Draenei party-aura 1% hit bónuszával. Saját Draenei esetén automatikus."] = "Include a guaranteed Draenei party aura for 1% hit in advice. Automatic for a Draenei character.",
    ["Armor Penetration cél"] = "Armor Penetration target",
    ["Automatikus: elérhető hard cap, különben proc / primary"] = "Automatic: attainable hard cap, otherwise proc / primary",
    ["Hard cap cél; hiány jelzése"] = "Hard cap target; report deficits",
    ["Primary stat build"] = "Primary stat build",
    ["A megfelelő physical DPS profilok teljes felszerelését tervezi. Blood Gorged, Serrated Blades, stance és fegyvertalent módosíthatja a célt."] = "Plan the whole outfit for applicable physical DPS profiles. Blood Gorged, Serrated Blades, stance and weapon talents can change the target.",
    ["Haste soft célértékek"] = "Haste soft targets",
    ["Discipline PW:S, Resto druida HoT, Holy paladin és Balance Wrath soft cél a kiválasztott talent- és raidbuff-feltételekkel. Más rotációnál kikapcsolható; nem általános haste-minimum minden casternek."] = "Discipline PW:S, Restoration druid HoT, Holy paladin and Balance Wrath soft targets under the selected talents and raid buffs. Disable for another rotation; there is no universal haste minimum for every caster.",
    ["Teljes terv után"] = "After the complete plan",
    ["Rögzített terv"] = "Locked plan",
    ["Az inspectelt karakter rögzített terve."] = "The inspected character's locked plan.",
    ["Friss"] = "Fresh",
    ["Nincs"] = "None",
    ["Új terv"] = "New plan",
    ["Kész"] = "Done",
    ["kész"] = "done",
    ["Még hátravan"] = "Remaining",
    ["Jelenlegi:"] = "Current:",
    ["Hátralévő:"] = "Remaining:",
    ["Elavult terv · Új terv szükséges"] = "Outdated plan · New plan required",
    ["Elavult terv · felszerelés vagy feltétel változott. Válassz Új tervet."] = "Outdated plan · Equipment or conditions changed. Choose New plan.",
    ["A rögzített terv elavult. Az ellenőrzőablakban válassz Új tervet."] = "The locked plan is outdated. Choose New plan in the audit window.",
    ["A célok csak az Új terv gombbal változnak."] = "Targets change only when you choose New plan.",
    ["Adat betöltése..."] = "Loading data...",
    ["Most -> terv / cél"] = "Current -> plan / target",
    ["Bosskrit"] = "Boss crit",
    ["Üres"] = "Empty",
    ["Felszerelés"] = "Equipment",
    ["Részletek: egér a cella fölé"] = "Details: hover a cell",
    ["Ellenőrzés"] = "Gear audit",
    ["Felszerelési terv"] = "Enhancement plan",
    ["Megnyitás kattintással"] = "Click to open",
    ["Szerep"] = "Role",
    ["ArP-stratégia"] = "ArP strategy",
    ["AUTO: primary filler; a hard ArP-cél itt nem teljesül."] = "AUTO: primary filler; this plan does not reach the hard ArP target.",
    ["Primary stat build"] = "Primary stat build",
    ["A hard capet ez a terv nem éri el; AUTO primary fillert választ."] = "This plan does not reach the hard cap; AUTO selects primary-stat filler.",
    ["Feltételes"] = "Conditional",
    ["Feltételek"] = "Conditions",
    ["Raidfeltételek"] = "Raid assumptions",
    ["Részleges effekt-, glyph- vagy szakmaadat; ellenőrizd a feltételeket."] = "Partial effect, glyph or profession data; check the assumptions.",
    ["A kiválasztott raidbuffokkal és rotációval számolva."] = "Calculated for the selected raid buffs and rotation.",
    ["Maximális fegyver- és defense skillt feltételez; fejlődés közben ellenőrizd."] = "Assumes maximum weapon and defense skill; check while levelling.",
}

function A.L(text)
    return A.Translate(english[text] or text, text)
end

function A.LocalizeOptions(node)
    for _, key in ipairs({"name","desc"}) do
        local label = node[key]
        if type(label) == "string" and english[label] then
            node[key] = function() return A.L(label) end
        end
    end
    if node.args then
        for _, child in pairs(node.args) do A.LocalizeOptions(child) end
    end
end

-- Current native model notes override the historical fallback explanation.
for _,topic in ipairs(topics) do if topic.id=="native" then
    topic.enText=topic.enText.."\nModel 4: simple English on-use stat buffs include explicit duration/cooldown and cap-aware active/inactive states. Complex procs, relics, sets, non-flat enchants and most secondary meta effects remain partial. Native stat procs and stacking relics are analyzed over their inactive/active/stack states. Gem/enchant advice uses the selected spec stat model, caps and actual enhancement choices. Unchanged effects on another item do not globally disable advice. The tooltip gives a named replacement, a missing enhancement or OK. Proc-state diagnostics are not an advice prerequisite. Set thresholds use the equipped outfit; inactive bonuses do not contaminate the result. Missing raw enhancement or talent data still blocks suggestions with a reason. Such suggestions are not guaranteed optimal; complete GLS remains gated. Partial GLS caches retry; obsolete GLS is cleared independently from GS."
    topic.huText=topic.huText.."\n4-es modell: az egyszerű angol on-use statbuff időtartammal/cooldownnal, capelt aktív/inaktív állapotokkal számolódik. A komplex proc, relic, szett, nem statikus enchant és a legtöbb másodlagos metahatás még részleges. A natív statproc és stackelő relic inaktív/aktív/stackelt állapotai külön számolódnak. A gem/enchant tanács alapja a kiválasztott spec statmodellje, a cap és a tényleges enhancement-választék. Egy másik tárgy változatlan effektje nem tiltja le globálisan az ajánlást. A tooltip név szerinti cserét, hiányt vagy OK eredményt ad; a procállapot-diagnosztika nem belépési feltétel. A szettküszöb a viselt darabokból adódik; az inaktív bónusz nem szennyezi az eredményt; hiányzó nyers enhancement/talent adat továbbra is indokolt tiltás. Ez nem garantált optimum, a teljes GLS kapuja változatlan. A részleges GLS újraszámolható, az elavult GLS a GS érintése nélkül törlődik."
end end

-- Current tooltip latency and Rune Strike relic behavior.
for _,topic in ipairs(topics) do
    if topic.id=="audit" then
        topic.huText=topic.huText.."\nElső elemzéskor a natív tooltip azonnal megjelenik, a számolt gem/enchant sorok rövid háttérmunka után érkeznek. A Számítás... átmeneti állapot. Kész eredménynél a cache-t használja; rejtett tooltipet nem nyit vissza."
        topic.enText=topic.enText.."\nOn first evaluation the native tooltip opens immediately; computed enhancement rows arrive after short background work. Calculating... is temporary. Completed results use the cache; hidden tooltips are not reopened."
    elseif topic.id=="native" then
        topic.huText=topic.huText.."\nA Rune Strike-dodge relicek támogatott 20s proc, 5s garantált és 15s/5-stack változatai analitikus valószínűségi értéket kapnak. Az összeg a kliensből érkezik; a tankértékelés az egyes dodgeállapotokat a diminishing returns után átlagolja."
        topic.enText=topic.enText.."\nSupported Rune Strike dodge relics include the 20-second proc, guaranteed 5-second buff and 15-second/five-stack buff. Amounts come from the client; tank utility is averaged after applying diminishing returns in each state."
    end
end

-- 0.12.3: stable input snapshots and immediate warm-tooltip rows.
for _,topic in ipairs(topics) do
    if topic.id=="audit" then
        topic.huText=topic.huText.."\nAzonos felszerelés- és statbemenet frissítése, illetve Shift/Alt váltás nem indítja újra a gemkeresést. A kész sorok azonos tárgy újrarajzolásakor azonnal visszatérnek. A megfigyelt bemenet frissíti a készültséget és a pontszámot; eltérő felszerelés/build elavultnak jelöli a rögzített tervet. Új optimalizálást az Új terv gomb kér."
        topic.enText=topic.enText.."\nRefreshing identical equipment and stat inputs, or toggling Shift/Alt, does not restart the gem search. Completed rows reappear immediately when the same item is redrawn. Observed inputs refresh progress and scores; structural or build changes mark the locked plan outdated. New plan explicitly runs the optimizer again."
    end
end

-- 0.13.0: complete-outfit cap constraints.
for _,topic in ipairs(topics) do if topic.id=="audit" then
    topic.huText=topic.huText.."\nA teljes terv utáni hit/expertise/ArP/haste érték, cél és hiány a lenyitható karakterpanelen látszik. Filler nem ronthat el már teljesített célokat. Az ArP AUTO csak a minden célt teljesítő hard tervet fogadja el, különben felismert proc soft cél vagy primary filler következik; a fallback külön jelzést kap. HARD módban a hard cél és hiánya látszik. Haste soft cél csak a Discipline PW:S, Resto druida HoT, Holy paladin és Balance Wrath referenciarotációhoz kapcsolható; más rotációhoz kapcsold ki. A raidfeltételek, procsoft cél és hiányos adat feltételes. A keresés nem globális DPS/HPS-optimalitási bizonyíték."
    topic.enText=topic.enText.."\nExpand a character to see the full plan's projected hit/expertise/ArP/haste values, targets and remaining deficits. Filler cannot break completed targets. ArP AUTO accepts a hard plan only when all goals hold; otherwise it uses a recognized proc soft target or primary filler and labels the fallback. HARD retains the hard target and any deficit. Optional haste targets are reference rotations for Discipline PW:S, Restoration druid HoTs, Holy paladin and Balance Wrath; disable for another rotation. Raid assumptions, proc soft targets and partial inputs are conditional. The search does not prove globally optimal DPS/HPS."
end end

-- 0.13.1: automatic comparison layout.
for _,topic in ipairs(topics) do if topic.id=="tooltips" then
    topic.huText=topic.huText.."\nAz Alt class/spec panel az automatikus összehasonlító ablakot Shift nélkül is figyeli. A látható ablakok mérete és UI-skálája alapján szabad helyre igazodik, és követi a későbbi méretváltozást. Az eredeti összehasonlító ablakok helyét és láthatóságát a kliens kezeli."
    topic.enText=topic.enText.."\nThe Alt class/spec panel accounts for automatic comparison windows without Shift. It uses visible window bounds and UI scales to find free space and follows later size changes. The client retains control of the original comparison windows' positions and visibility."
end end

-- 0.14.0: locked plans and compact audit.
for _,topic in ipairs(topics) do if topic.id=="audit" then
    topic.huText="A /gl vagy /glraid, illetve a saját karakterlap és inspectlap felső külső szélén lévő Ellenőrzés gomb nyitja a felszerelési tervet. Az inspectgomb az inspectelt, a saját gomb a saját karaktert választja. Csoportban a felső karakterválasztóval válthatsz. Mind a 17 felszereléshely egy oldalon látszik, külön gem- és enchantoszlopokkal. A rövid gemstatok fölé vitt egér megmutatja a pontos gem/enchant nevét. Zöld: kész; sárga: hátralévő.\n\nAz első elkészült terv automatikusan rögzül, karakterenként és talentcsoportonként külön; /reload és kilépés után is megmarad. Egy gem vagy enchant cseréje csak a teljesítést frissíti. Új célokat az Új terv gomb számol. Másik tárgy, talent, szint, szakma vagy célbeállítás esetén a régi terv elavult jelzést kap, és nem változik meg csendben. Hiányzó nyers adatnál betöltési/tiltási ok jelenik meg.\n\nA saját és az inspect itemtooltip ugyanazt a mentett tervet mutatja, mint az ellenőrzőablak. A teljes capek a teljes kapcsolt terv alkalmazására vonatkoznak: tankkrit-védelem, aktív meta és kiválasztott célértékek előzik meg a fillert. ArP AUTO/HARD/OFF és kapcsolható Discipline/Resto druida/Holy paladin/Balance rotációs haste cél marad; raid/proc/glyph/szakma feltételek ellenőrizendők. A keresés és a filler referenciamodell, nem globális DPS/HPS-optimalitási bizonyíték.\n\nA saját szakmarangot a kliens adja. Inspectben az InspectData jelentése az irányadó, enélkül a viselt személyes gem/enchant igazolja a minimális feltételezett rangot. A terv a gem-, meta-, egyedi-, JC-, BS- és enchantkorlátokat együtt figyeli. Nem módosít tárgyakat automatikusan. A GS/GLS továbbra is a tényleges felszerelést követi."
    topic.enText="Open the enhancement plan with /gl, /glraid, or the short Gear audit button above the outer top edge of the player or inspect sheet. The inspect button selects the inspected character; the player button selects yourself. In a group, switch characters in the top selector. All 17 equipment slots fit on one page with separate gem and enchant columns. Hover a short gem stat to see its exact gem/enchant name. Green: done; yellow: remaining.\n\nThe first completed plan locks automatically, separately per character and talent group, and survives /reload and logout. Replacing a gem or enchant updates progress only. New plan explicitly calculates new targets. Different equipment, talents, level, professions or target settings mark the old plan outdated without silently changing it. Missing raw inputs retain their loading/blocking reason.\n\nYour own and inspected inventory tooltips read the same saved plan as the audit window. Full caps apply to the complete linked outfit: tank crit protection, active meta and selected targets precede filler. ArP AUTO/HARD/OFF and optional Discipline/Restoration druid/Holy paladin/Balance rotation-specific haste remain available. Check raid/proc/glyph/profession assumptions. Search and filler are a reference model, not a proof of global DPS/HPS optimality.\n\nYour profession ranks come from the client. InspectData reports are authoritative for inspected characters; otherwise worn personal gems/enchants establish minimum estimated ranks. Gem, meta, unique, JC, BS and enchant constraints apply together. No items change automatically. GS/GLS continues to follow actual equipment."
end end

-- 0.16.1: acquisition restrictions are separate from actual enchant stats.
for _,topic in ipairs(topics) do if topic.id=="audit" then
    topic.huText=topic.huText.."\nAz /ec -> GearLens -> Saját karakter alatt alapból kizárjuk az új honoros és Wintergrasp/arena valutás enchantokat. A két forrás külön kapcsolható. Már viselt enchant statjai megmaradnak. A korábbi, most kizárt cél elavultként és kizártként látszik; új ajánlást az Új terv készít. A resilience vagy egy PvP-s név önmagában nem kizáró ok. A kézműves receptek ára nem válik automatikusan az elkészült enchant beszerzési követelményévé."
    topic.enText=topic.enText.."\nUnder /ec -> GearLens -> Your character, new honor and Wintergrasp/arena currency enchants are excluded by default, with independent toggles. Already worn enchant stats remain valid. A newly excluded old goal is marked outdated/excluded; New plan calculates new recommendations. Resilience or a PvP-looking name alone is not an exclusion. A crafting recipe cost is not automatically an acquisition requirement for the finished enchant."
end end
