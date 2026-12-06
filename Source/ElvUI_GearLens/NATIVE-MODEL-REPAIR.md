GearLens 0.14.1-beta1 · Az Ellenőrzés gomb a saját karakterlap és az inspectlap felső külső szélén kattintható. Részletek: AUDIT-BUTTON-FIX-HU.md.

GearLens 0.14.0-beta1 · Rögzített gem/enchant terv, készültségkövetés és kompakt, egylapos ellenőrzőablak saját és inspect módban. Új célokat csak az Új terv gomb készít. Részletek: STABLE-PLAN-AUDIT-HU.md.

GearLens 0.13.1-beta1 · Az Alt class/spec panel az automatikus összehasonlító ablakokat is kikerüli. A jóváhagyott 33 profil marad. Részletek: ALT-AUTO-COMPARE-HU.md.

GearLens 0.13.0-beta1 · Közös szett-terv: előbb a szükséges célértékek, utána a filler. Hiány és raidfeltétel külön látszik. Részletek: CAP-FIRST-ADVICE-HU.md és CAP-ADVICE-RESULTS.json.

# GearLens 0.12.3-beta1 — megszakadó tooltip-számítás javítása

## A hiba oka
A 0.12.2 képkockákra osztott keresését az azonos bemenetű kontextusfrissítés is megszakította: új context objektumot hozott létre, törölte a munkasort, a pontcache-t és a gemprojekciót. A Shift/Alt billentyűállapot a háttéradat-feladatok érvényességét is befolyásolta. Ismétlődő frissítés mellett az ajánlás nem jutott el a publikálásig. A natív tooltip újraépítése ezen felül a már kész sorokat is egy következő worker-tickig eltüntette.

## Javítás
- A felszerelés, nyers itemmeta, gem/enchant, talent, szakma, spec és kalibrált karakterstatok alapján azonos bemenetű saját kontextus megtartja a futó gemtervet, kész ajánlást és pontcache-t. A kontextus helyben megváltoztatott bemenete sem kerülheti meg az érvénytelenítést.
- Valódi felszerelés-, enchant-, stat- vagy más számítási bemenet változásakor a korábbi feladat törlődik. Az azonos itemlinkhez később megérkező natív stat is változásnak számít.
- A háttérszámítás érvényessége különbözik a nézetétől. Shift/Alt és a tooltip elrejtése nem szakítja félbe az outfit gemtervét; más tárgyra vagy régi kontextusra készült render továbbra sem publikálhat.
- Azonos inspectbemenet mellett a timestamp-frissítés megtartja az ajánlási projekciót, miközben az új forrásrekord és frissességi meta átvezetődik.
- A natív tooltip azonos tárgyhoz tartozó újrarajzolásakor a legutóbbi kész sorok azonnal visszaállnak. A gyenge kulcsú nézetcache tooltipenként csak egy nézetet tart; a friss háttéreredmény felülírja. Valódi saját kontextusváltás törli.
- Törölt vagy érvénytelen job nem nyomhatja el az új kérést pusztán egyező kulccsal. Egy kontextushoz továbbra is egy projekciót módosító job tartozik.

## Bizonyíték
Azonos natív API/UI mock és teljes, szintetikus BDK outfit mellett 1200 worker-tick; itemtooltip-frissítés minden második, saját kontextusfrissítés minden ötödik tickben. Az eredeti 0.12.2 ZIP 240 azonos kontextust cserélt le és nem adott konkrét gemjavaslatot. A javított változat egyet sem cserélt le, a konkrét gemsor a 122. tickben megjelent, a munka befejeződött. Ez stresszteszt, nem játékbeli késleltetési ígéret.

A külön életciklus-regresszió 982 ellenőrzés: 1600 frissítési tick, modifier-váltások, kész eredmény azonnali visszaállítása, cache-megtartás, valódi enchant/stat-változás, azonos link későbbi statadata, gyors itemváltás, rejtett tooltip melletti háttérmunka és inspect timestamp-frissítés. A közös suite 5743 ellenőrzése / 31 tesztcsoportja sikeres; a TOC-k által érintett 126 Lua fájl szintaxisa is megfelelő. Az állítások között ismételt invariánsellenőrzések is vannak, nem ennyi külön hibaforgatókönyv.

Források: Development/tests/tooltip_lifecycle_setup.lua és tooltip_lifecycle_tests.lua; Development/compare_tooltip_lifecycle.py; TOOLTIP-LIFECYCLE-RESULTS.json. A stat/gem/enchant oracle, a Stoneskin-védelem, sigil és GS/GLS integráció korábbi regressziói is sikeresek.

## Használat / próba
Bezárt kliens mellett a ZIP ElvUI_GearLens mappáját másold az Interface/AddOns alatti azonos mappa helyére. InspectData 0.4.6-RC1 maradhat, a személyes mentéseket őrizd meg. Első elemzéskor a Számítás... átmenetileg látszhat; utána konkrét gem/enchant eredményre vált. Tartsd az egeret egy több socketes viselt tárgyon, válts néhány másik tárgyra, majd vissza. A kész javaslat nem indulhat újra változatlan felszerelés mellett.

Élő kliensben nem telepítettük és nem teszteltük; a mérések Lua 5.1 natív API/UI mockra vonatkoznak.

--- Korábbi kiadási dokumentáció ---
# GearLens 0.12.2-beta1 — sigil pontozás és tooltip gyorsítás

## Sigil of Insolence: miért maradt nulla?
Két hiba találkozott: a tisztán equip/proc hatás nem kapott numerikus átlagértéket, és a tank gem/item előkészítő ág közvetlenül TankMetrics.value-t használt a hatásokat is kezelő Utility helyett. Így a hozzáadott procút sem juthatott el a tank itempontjáig. A tank ág most a közös Utilityt hívja, miközben a bosskrit-kockázat külön prioritás marad.

A RelicEffects.lua a natív Rune Strike→dodge szövegből és összegből épít effektet. Nincs item-ID felszerelés-/pontkatalógus. Az Insolence-mechanika 80% procchance, 10s belső cooldown, 20s frissülő buff; a dodge összege a kliens tooltipjéből jön. A kapcsolódó garantált 5s Rune Strike-dodge és 15s/5-stack dodge-mechanika is numerikus útba kerül. Elsődleges forrás: https://github.com/wowsims/wotlk/blob/master/sim/deathknight/items.go (Insolence, Deflection, Bone Gryphon mechanikák). A modern on-use shared-CD változásokat nem importáltuk.

A számítás analitikus referencia, nem rotációszimuláció. A Rune Strike lehetőségi rátáját a tank dodge+parry értéke és 2s referencia boss melee intervallum adja, a fegyver ütési sebessége korlátozza. Saját karakteren a natív UnitAttackSpeed pillanatképe, inspectnél a fegyver tooltipsebessége használható; ha nincs fegyversebesség, dokumentált 3.5s referencia szolgál. A modellparaméter rátája explicit c.runeStrikeRate-tal is megadható tesztben; ezt nem állítjuk a szerverről megfigyelt uptime-nak.

Legyen λ = chance × jogosult cast/s, I az ICD, D a buffidő. A frissülő aura becsült uptime-ja D≤I mellett D/(I+1/λ); D>I mellett [I+(1-exp(-λ(D-I)))/λ]/[I+1/λ]. Ez nem a hibás D/I=100% rövidítés. A változatlan trigger-ráta gyenge kulcsú, a statpillanatkép életéhez kötött cache-t használ, nem kerül guildadatbázisba. A garantált, frissülő stacknél q=exp(-rate×D), r=1-q; P(0)=q, P(k)=q×r^k k<N esetén, P(N)=r^N. Az egyes dodgeállapotok külön kapnak diminishing-returnes tankértékelést, utána súlyozzuk őket.

A külön számpéldában 0.2 Rune Strike/s mellett az Insolence uptime 0.9223474931, Stat hozzájárulása 10.37613817. Ez fejlesztési outfit, nem a felhasználó élő pontja. Egy másik teljes BDK-felszereléses összehasonlításban a 0.12.1 eredeti ZIP 0 pontja 6.23564954-re változik: látszik, hogy nem tárolt fix sigilpontot írunk ki. Az item-GLS pozitivitása is ellenőrzött. Az átlagos referencia miatt a közös metrika estimated/partial meta megmarad, a bemeneti szignatúra native4:effects2:. GS és GRM történet nem törlődik.

## Miért volt lassú az itemtooltip?
Egy viselt késői slot kérése szinkron végigszámolhatta az előtte lévő slotok teljes gem/enchant tervét. A közös optimalizáló ezt több enchantszorzatban, túl sok gyengébb, de más szintű gemjelölttel végezte, a tooltip megnyitási eseményében. A socket nélküli tárgyaknál is felépült a drága gemválaszték.

Javítások:
- A natív tooltip megjelenése nem várja meg a teljes outfit keresését. A számolt sorok rövid coroutine munkaszeletekben, 2ms célkerettel készülnek; ez kooperatív keret, egy natív API/GC szakasz túllépheti.
- A pontszámsor és a gemajánlás külön feladat. A kért slot kész eredménye azonnal publikálható, nem kell megvárni minden további slotot. A látható tooltip feladata elsőbbséget élvez a háttérkereséssel szemben.
- Egy kontextushoz egy gemterv-feladat tartozik; a panel/tooltip/összesítő nem indít párhuzamosan több, ugyanazt a projekciót módosító keresést. A panel a már meglévő kontextust használja újra.
- Legfeljebb 16 függő renderfeladat és 64 legális profilpalette. A rejtett, más tárgyra váltott vagy korábbi kontextushoz tartozó feladat nem publikálhat régi eredményt. A megjelenített valódi nyers adatokat nem cseréljük kitalált gyors pontszámra.
- A socket nélküli sigil nem indít teljes gemkeresést; a megtartandó érvényes tankruneforge rövid ágon kap OK-t. A gemválaszték felépítése a no-socket visszatérés után történik.
- A profil/szint/szakma alapján már legális jelöltek között új Pareto-szűrés távolítja el a gyengébb alacsony szintű gemeket, megőrizve a capérzékeny hibrideket és JC/unique korlátokat. Hasonlóan csak valóban dominált enchant-rangot szűrünk ki, a viselt választást és minden statcserét megtartva.

Hideg Lua 5.1 UI/API-mock mérések, azonos szintetikus teljes BDK outfit mellett:
- 0.12.1 fegyvermouseover: kb. 1470ms blokkoló esemény; javítva kb. 0.05ms esemény, a következő worker képkockában kész pontsorok, a mért tick kb. 0.8ms.
- Többsocketes chest: kb. 573ms blokkoló esemény helyett kb. 0.06ms esemény; pontsor a 9. munkaképkockában, a kért gemterv később frissül. Ebben a hideg tesztben a kért terv teljes munkája 150 tick/309ms CPU-idő; nem ígérjük, hogy a teljes keresés egy képkockában kész. A mért leghosszabb tick kb. 2.34ms.

Ez nem élő WoW FPS-mérés. A nyers tooltip azonnal látható; első elemzéskor a kiegészítő pont-/gemeredmény röviden később érkezhet. Újramegnyitáskor a kész cache-t használja. A memória- és cache-korlátok a forrásban explicit módon határoltak.

## Karaktertooltip igazítása
A külön GS/GLS sorok után hiányzott a natív újratördelés. A már látható unittooltip egy védett Show/layout frissítést kap, végig aktív rekurzióőrrel. Rejtett tooltipet nem nyit vissza. Ez az új sorok magasságát is beleszámíttatja a klienssel. A korábbi standalone/Enhanced több soros címke megmarad.

## Ellenőrzés és telepítés
A sigil, a renewal-képlet, a három Rune Strike-dodge változat, a valódi aszinkron ág terhelése, a stale/hidden tooltip és a biztonságos unit reflow külön regresszió. A hibridgem és a független közös gem/enchant-oracle továbbra is sikeres. Az aktuális mérésfájlok a SIGIL-TOOLTIP-RESULTS.json jelentésben szerepelnek. Élő kliensben nem telepítettük és nem rendereltük.

Bezárt kliens mellett írd felül a ZIP ElvUI_GearLens mappájával az Interface/AddOns alatti azonos mappát. InspectData 0.4.6-RC1 maradhat. Személyes mentést ne törölj. Első próba: BDK Sigil of Insolence, egy 2–3 socketes viselt tárgy és egy játékos karaktertooltipje.

--- Történeti kiadási dokumentáció ---
# GearLens 0.12.1-beta1 — konkrét statalapú ajánlás és többsoros pontszám

## Eredmény
A viselt tárgy tooltipje konkrét gem/enchant cserét, hiányzó enhancementet vagy OK eredményt mutat. A korábbi "Meglévő; csere nincs igazolva", "Hiányos hatásmodell", illetve az állapotkombinációkat felsoroló belső mondatok nem helyettesítik az ajánlást. A ténylegesen hiányzó nyers tárgy-, talent- vagy szakmaadat továbbra is betöltési/hiányjelzés. A meglévő érvényes DK runeforge védelme és a Stoneskin hiba javítása megmarad.

Az ajánlás az aktív spec statmodellje alapján hasonlítja össze az aktuális és a jelölt teljes gem+enchant konfigurációt, a környező felszerelés, talentek, racial, capek, socketbónusz, metaszínek és ismert szakmák mellett. A DPS/heal modellben rögzített prioritási együtthatók vannak; a tankoknál bosskrit-kockázat, health/armor/EHP és diminishing-returnes avoidance is számít. Ez a meglévő statértékelő modell használata; nem DPS/HPS-szimuláció és nem minden lehetséges felszerelési kombináció globális optimumának ígérete.

## A kutatás és a számszerű példák által feltárt hibák
1. A GemPalette statonként és színenként csak egy "legjobb" gemet tartott meg. Azonos spell power vagy hit mellett egy másik másodlagos statú hibridet már a keresés előtt eldobhatott. Ezért a Veiled Ametrine bizonyos helyzetekben nem is kerülhetett az optimalizáló elé. Most az egész statvektor alapján csak valóban dominált gemet szűrünk ki, azonos szín/szakma/szint/limit feltételekkel. A külön unique gemazonosító saját korlát marad. A választék a generikus gemadatokból épül, nem felszereléslistából.
2. A korábbi sorrend előbb választott enchantot a jelenlegi gemek mellett, majd csak utána gemelt. Capnél ez kihagyhatott jobb párost. Most minden legális stat-enchant jelölthöz külön gemterv készül; a teljes kombinációt hasonlítjuk össze. Az aktuális enchant azonos eredménynél elsőbbséget élvez, nincs értelmetlen csere. A megtartott proc/movement enchant és a kasztspecifikus runeforge explicit szabálya megmarad. A megnyert gemtervet nem számoljuk újra feleslegesen.
3. Egy másik slot változatlan proc-/szetthatása globális ajánlási tilalom lett, majd technikai diagnosztika jelent meg a konkrét eredmény helyén. Ez a felhasználó szándékával ellentétes irány volt. Az ajánlás közvetlen spec/stat/cap eredményét nem kapuzza az összes feltételezett procállapotban megkövetelt dominancia. Az állapotelemző kutatási funkció nem a gem/enchant UI belépési feltétele. A pontszámhoz tartozó partial meta megőrzése ettől külön adatkezelési szerződés.

## Ellenőrzött számpéldák
- Shadow, 10 spell hit hiány: Runed Cardinal Ruby 23 SP helyett Veiled Ametrine 12 SP + 10 hit. Delta: -11 SP + 10 hit, a modellben +4 pont. A teljes +20 hitből csak 10 hasznosulna, ezért az nem nyer a hibrid ellen.
- Egy-socketes külön példa: ha a jelenlegi hitgemmel capen állsz, a külön enchantválasztás SP20-at venne fel. A közös keresés hit20 enchant + SP23 gem párost talál, ami 3 ponttal jobb. A teszt minden elérhető, legális generikus gemet és mindkét tesztenchantot végigpróbálva független teljes kereséssel ellenőrzi az eredményt. A tesztenchantok csak Development fixture-k; nincsenek a runtime adatbázisban.
- BDK crit immunity után a gyenge hitgem helyett Solid Majestic Zircon: +30 stamina / -20 hit. A hipotetikus példában a tankmodell nyeresége pozitív. A valódi hiányzó defense viszont elsőbbséget kap: az egy skillnyi hiányt Enduring Eye of Zul (+10 defense rating / +15 stamina) javítja, nem vak stamina-stackelés.
- BDK gyenge, +1 agility socketbónusz kedvéért nem ad fel 15 staminát.
- Engineering fej: Mind Amplification Dish a 37 stamina / 20 defense fejenchanthoz képest +8 stamina / -20 defense rating, nem +45 ingyen stamina. A cserét crit immunity elvesztésekor elutasítja, megfelelő tartaléknál javasolja.
- Stoneskin alapképlet a tesztben 3000 nyers stamina, 1.08 Frost Presence, 1.06 talent, 1.02 rune és 8000 fix health alap mellett: 43030.88 health. A +25 defense SKILL külön tag: 400 + floor(rating/4.918498039) + 25. A kód nem keveri a ratinget és a skillt.

A részletes, géppel ellenőrzött példákat az ADVICE-MATH-EXAMPLES.json tartalmazza. Ezek fejlesztési számítási példák, nem az aktuális játékos élő statjai. A saját BDK-guide is ugyanazt a Stoneskin, Austere, stamina/armor és nettó szakmaelőköltség-logikát rögzíti.

## GS / GLS elrendezés
A két érték külön sorba kerül a karakterlapon, Inspecten és a karaktertooltipen. A spec és az U/C/M állapot további rövid sorok. A modellre horgonyzott saját tartó legfeljebb 220 széles, 76 magas, 12 pontos betűvel, teljes szövegszélesség-korláttal. ElvUI Enhanced esetén a natív kategória sora 58 magas, a címke 180×56; az eredeti 20 pontos, 30 magas Item Level sor nem fogja levágni a többsoros szöveget. A kategória ezt a megnövelt sormagasságot számolja bele az elrendezésbe. A tárgytooltip specenkénti Stat/GLS jobb oldali része is két sorba törik. Kikapcsoláskor az Enhanced eredeti Item Level működése visszatér.

## Kutatási források és eredet
- D:/WotLK/Class Guides/Blood_Death_Knight_Tank_Guide_Warmane_Icecrown_HU_v3.0.docx — a felhasználó meglévő helyi guide-ja; csak olvasva, nincs módosítva.
- D:/WotLK/Class Guides/Frost_Death_Knight_Guide_Warmane_Icecrown.docx — a meglévő runeforge- és enhancementreferencia; csak olvasva.
- https://github.com/wowsims/wotlk/blob/master/sim/deathknight/items.go — runeforge statmechanika, különösen Stoneskin/Carapace és egymásra nem stackelő Fallen Crusader.
- https://github.com/wowsims/wotlk/blob/master/sim/core/constants.go — defense skillhez tartozó miss/dodge/parry/crit konverzió.
- https://github.com/wowsims/wotlk/blob/master/ui/tank_deathknight/sim.ts — statdimenziók és referencia-EP fogalmának ellenőrzése; az ottani más fázisú súlyokat nem másoltuk át vakon.

A statonkénti referencia-együttható nem egy megmért DPS-állítás. A tényleges itemstat továbbra is a kliensből érkezik. Csak a megengedett BiS/pre-BiS referenciák és a generikus gem/enchant/mechanikai adatok maradnak statikusak.

## Teszt és telepítés
A közös suite mind a 33 profilra ellenőriz konkrét gem/enchant sort, az eligibilityt és a fenti számpéldákat. A GS/GLS sorbontás, saját tartóméret, Enhanced betűméret/sormagasság, rejtett frame és kikapcsolás külön regresszióval ellenőrzött. A régi runeforge-hibareprodukció továbbra is része a suite-nak. Élő WoW-renderelés és automatikus telepítés nem történt.

Bezárt kliens mellett a ZIP ElvUI_GearLens mappáját másold az Interface/AddOns alatti azonos mappa helyére. InspectData 0.4.6-RC1 maradhat, WTF-törlés nem szükséges. Ellenőrizd a karakterlapot, Inspectet és a viselt tárgytooltipet.

--- Történeti kiadási dokumentáció ---
# GearLens 0.12.0-beta1 — hatásállapot-elemzés és runeforge javítás

## Konkrét hiba
A felhasználó BTANK profilon, meglévő Stoneskin Gargoyle mellett Major Agility cserejavaslatot kapott. A 0.11.2 ZIP eredeti AdviseSlot és EnchantAllowed függvényeivel ez pontosan reprodukálva: IsSpellKnown hamis válasza a meglévő runeforge-ot is használhatatlannak minősítette; a generikus választó enchant 2670-et adott. A viselhetőség és a felrakási spell ismerete külön fogalom. A meglévő rune érvényessége most független a spellkönyv-lekérdezéstől, az új rune felajánlása továbbra is külön ellenőrzi az alkalmazási spellt, ha lekérdezhető. DK fegyvernél nincs generikus agility-enchant fallback. Az érvényes runeforge megmarad; Stoneskin 25 defense skill és 2% stamina bónusza nem vész el. Ugyanez külön ellenőrzött egykezes Carapace esetén.

## Az új elemzés
Az EffectAnalysis.lua a kliens natív tooltipjéből értelmezi a tisztán statot adó proc/relic sorokat: stat, összeg, időtartam és explicit stackmaximum. Nem tárol felszerelés-ID katalógust. Az ismeretlen procchance/PPM/ICD nem kap kitalált értéket. Az inaktív, aktív és minden megengedett stackállapot külön elemzési tartomány; a már támogatott on-use hatás inaktív/aktív állapota szintén szerepel. A kiválasztott gem/enchant terv akkor kap állapotokkal igazolt cserejelzést, ha egyik vizsgált állapotban sem rosszabb és legalább egyben jobb. A hit/expertise/ArP cap és tank bosskrit-kockázat az egyes állapotokon belül számolódik. A jelentés állapotszámot és minimális/maximális eltérést is tartalmaz a belső analysis rekordban.

Ez konzervatív dominanciavizsgálat. Olyan csere is kimaradhat, amely megfelelő valós uptime mellett átlagosan nyerne; azt uptime/rotáció nélkül nem állítjuk biztosan. A keresés továbbra is korlátos, nem globális szimuláció. Legfeljebb 256 állapotkombináció; keretátlépéskor nincs igazolt ajánlás. Élő HP/rating kalibrációban már jelen lehet proc: az elemzés előjeles tartománnyal védi ki a bizonytalan aktív buff dupla beszámítását. Külön teszt őrzi, hogy ez nem módosítja az item cache domainjeit és más karakter pillanatképét.

A szett neve és bónusz-küszöbe a natív tooltipből érkezik, a tényleges darabszám az értékelt outfitből. A tooltip cache régi (n/m) darabszámát nem tekintjük aktuálisnak. Az inaktív 4-piece bónusz egyetlen szettdarabtól nem tesz mindent hiányossá; az aktív, még nem értelmezhető bónusz egyszer, konkrét szettforrással jelenik meg. A stackelő statrelic maximális buffja nem tekinthető állandó statnak.

Az újonnan felrakott és a már meglévő, támogatott tinker külön állapottengelyt kap; nem örökli ingyen a régi buffot. Hyperspeed 340 haste / 12 sec / 60 sec generikus enchantmechanika szerepel, saját/shared cooldown-átlagolást nem találunk ki. A különbség állapottartományban vizsgált. Az összetartozó metaaktiváló terv külön jelzést kap: egyes részlépése nem állítható önálló upgrade-nak.

## Mi marad részleges?
Nem készült teljes sebzés-, gyógyítás-, threat-, rotáció- vagy cooldown-szimulátor. A kevert/nem statikus proc, az ismeretlen másodlagos metahatás, illetve az aktív, nem támogatott szetthatás nem válik számítottá egy általános üzenet eltüntetésétől. Ilyenkor konkrét forráshely/fajta jelzi a hiányt és nincs bizonyított csere. Az általános proc/relic/szett figyelmeztetés nem kerül rá minden tárgyra egy másik slot bizonytalansága miatt. A viselt slot tanácsa megnevezheti a teljes terv valódi függőségeit.

A korábbi Frost empty-weapon "mindig ezt a runepárt" teszt guide-alapú állítása módosult: támogatott damage/proc modell nélkül nem állítunk egy új runepárt számított optimumnak. A már érvényes rune megmarad. A hiányzó szakma/talent/nyers gemadat továbbra sem használható. A JC/BS/unique/meta/socket és cap regressziók megmaradtak.

A karakter GLS numerikus modellje továbbra is 4, a bemenet szignatúrája native4:effects1:. A bizonytalan átlagos uptime miatt a pontszám részleges marad akkor is, ha egy konkrét csere minden állapotban igazolható. Tisztán állapottartományos effektből nincs kitalált nulla GLS. A GS és a GRM történet megmarad, a közös adatszerződés nem változott. A state-dominance eredmény nem új tartós inspectadatbázis.

## Elsődleges kutatási források
- WoWSims DK runeforge és sigil mechanikák: https://github.com/wowsims/wotlk/blob/master/sim/deathknight/items.go
- Proc paraméterek elkülönítése: https://github.com/wowsims/wotlk/blob/master/sim/common/wotlk/stat_bonus_procs.go
- Enchant/tinker mechanikák: https://github.com/wowsims/wotlk/blob/master/sim/common/wotlk/enchant_effects.go

A források szerkezetet és mechanikai tényeket támasztanak alá; felszerelés-ID listát nem másoltunk a runtime-ba. Modern shared-CD változást nem emeltünk át az eredeti 3.3.5 kliensbe. A statproc tényleges összege a saját kliens tooltipjéből származik.

## Ellenőrzés és telepítés
Az eredeti Major Agility hibareprodukció, a runeforge viselhetőség, az új rune spellismerete, a one-/two-hand korlát, az ArP-cap alatti/feletti állapot, a stackmaximum, a tényleges szettküszöb, a 256-os budget és az élő buffkalibráció külön tesztelt. A valós HookMain → DrawMain út gem/enchant sorokat és állapotellenőrzést mutat. A teljes közös regresszió eredménye az EFFECT-ANALYSIS-RESULTS.json fájlban van. Élő WoW-kliensben még nem teszteltük; automatikus telepítés vagy WTF-módosítás nem történt.

Bezárt kliens mellett a ZIP ElvUI_GearLens mappáját másold az Interface/AddOns alá, az azonos mappát felülírva. InspectData 0.4.6-RC1 továbbra is megfelelő; személyes mentést nem kell törölni. Első próba: BTANK, a már Stoneskin-es fegyver, majd egy procot viselő outfit gemes tárgya.

--- Történeti kiadási dokumentáció ---
# GearLens 0.11.2-beta1 — gem/enchant tooltip javítás

## Ok és eredmény
A korábbi AdviceReady a teljes karakterre kizárta az ismeretlen proc/meta/relic/szetthatás vagy becsült on-use jelenlétét. A viselt tárgy tooltipje üres sorlistát kapott még akkor is, amikor az adott tárgy nyers statjai, gemjei és socketjei ismertek voltak. Egy átlagos raidfelszerelés is könnyen ebbe az ágba került.

Az AdviceReady szigorú teljességi jelentése megmarad. Az új AdviceAvailable a felületen megengedi a feltételes statmodell-javaslatot, ha csak az effektmodell bizonytalan. A tooltip kiírja a feltételességet és az okot, valamint a konkrét gem/enchant neveket. Hiányzó nyers tárgy-, gem-, enchant-, socketbónusz- vagy talentadat nem válik teljes adattá: ilyen esetben nincs cserejavaslat, hanem pontos akadályjelzés látszik. Nem állítjuk, hogy a feltételes választás procokkal együtt globálisan optimális.

Szakmához kötött, nem igazolt viselt bónusz továbbra is slotonként tiltja a cseretervet. A belső projekció korábban elhagyta az actual.unknown/professionUnknown jelzőket; most ezeket is megőrzi. Ez valódi védelmi hiba javítása. A capek, szakma-, szint-, JC/BS-, unique-, meta- és socketbónuszszabályok változatlanok. A terv csak memóriaobjektum, nem módosít felszerelést. Új kontextusnál a régi worker leáll. A karakterlap és /gl panel a tooltipével azonos bizonytalanságot jelez.

## Használat
ElvUI → Mortoize's GearLens → Gem / enchant javaslatok legyen bekapcsolva. A karakterlap vagy Inspect ténylegesen viselt tárgya fölé vidd az egeret. A bag/chat link önmagában nem viselt slot, így ott továbbra sincs személyes csereterv. Feltételes statjavaslat mellett a csere a részleges modell eredménye. Tárgy/talent betöltési üzenetnél várd meg az adatok beérkezését. Más játékos szakmáját az InspectData igazolt szolgáltatói jelentése adja, nem a viselt tárgyból következtetjük ki.

## Ellenőrzés
A 0.11.1 ZIP eredeti ItemAdviceLines függvényével azonos, natív GetItemInfo/GetItemStats/tooltip adatokon reprodukált az üres ajánlás. A javított SetInventoryItem → HookMain → DrawMain út ugyanott két gemsort, enchantot és feltételes jelzést rajzol. A célzott 29 ellenőrzés vizsgálja a nyers adat-, talent-, profession-kaput, rossz slot/baglink elutasítását, normál teljes kontextust és a régi worker megszakítását is. Nincs a tesztben betöltött felszereléskatalógus. A közös suite 27 csoportja sikeres; a korábbi cap/szakma/JC/BS/meta regressziók és a shared score szerződés tesztjei is lefutottak.

A pontszám modellje továbbra is 4; a közös GLS publikálás teljességi jelzőit nem enyhítettük, GS/InspectData/GRM tárolási séma nem változott. Komplett proc/relic/set implementáció nem része ennek a javításnak. Élő kliensben nem teszteltük és nem telepítettük automatikusan.

## Telepítés
Bezárt kliens mellett írd felül a ZIP ElvUI_GearLens mappájával az Interface/AddOns alatti azonos mappát. Az InspectData 0.4.6-RC1 maradhat. Személyes mentés/WTF törlése nem szükséges. Ellenőrizd a tooltipet egy hiányzó gemes/enchantos viselt tárgyon, majd egy procot viselő teljes felszereléssel is.

--- Korábbi kiadási dokumentáció ---
GearLens 0.11.0-beta1 / GLS model 4 – native item model preview

All equipment facts now come from the 3.3.5 client: GetItemInfo, GetItemStats and one reusable tooltip reader. There is no shipped item-ID -> equipment fact/score database. Retained: BiS/pre-BiS/alternative claims, generic enhancement choices and model/reference coefficients. The 12-entry native cache is transient; InspectData still stores raw observed gear links as required by the shared snapshot contract.

Simple English on-use stat buffs with explicit amount, duration and cooldown are included as sustained-use estimates. Utility is evaluated separately in active/inactive states, so hit/ArP/expertise/haste caps apply before averaging. The old three-item ArP shortcut has been removed. Candidate plans replace the whole slot's effect source instead of inheriting a worn trinket's soft cap.

This is NOT complete proc/relic/set coverage. Hidden-ICD/PPM/chance procs, rotation-specific relic effects, complex on-use buffs, non-flat enchant procs and most secondary meta effects remain unsupported. They are explicitly partial. Definite gem/enchant advice and positive raid-upgrade ranking are suppressed where these unresolved effects can change the result. Simple on-use timing and shared cooldown overlap are also estimates, not a combat simulation. A pure unknown effect does not produce a complete zero GLS. Partial score caches are retried; invalid old scores can be cleared without deleting GS or GRM history.

Localized clients retain native stat tokens, but effect/socket-bonus text parsing currently supports English. Unrecognized enhancement text fails partial. Existing cap, profession, socket, unique/JC/BS and enchant eligibility rules remain in place; this does not certify every Wrath proc or every recommendation as globally optimal.

Fixed scalar calibration anchors are retained as reference coefficients; new model 4 scores must not be compared directly with historical model 3 scores. No live client deployment or gameplay test was performed. Historical reports below describe previous versions. Current audit: NATIVE-MODEL-REPAIR.md and INTEGRATION-RESULTS.json.


# Natív itemmodell javítás – 0.11.0-beta1

Elkészült a felszerelés-katalógus eltávolítása, a natív stat/socket/korlátozás olvasásra váltás, az egyszerű on-use statbuff állapotonként capelt értékelése, az item-ID alapú ArP soft-cap kivétele, a lecserélt effekt kontextusának eltávolítása és az ismeretlen/részleges hatások jelzése. A nem támogatott meta/enchant másodlagos hatások is részlegesek. Bizonytalan hatások mellett nincs határozott gem/enchant vagy pozitív raid-upgrade ajánlás.

A részleges GLS nem ragad a cache-be. A régi modell sikertelen újraszámításkor ClearMetric segítségével érvényteleníthető; a GS és a GRM történet megmarad. Tisztán ismeretlen effekt nem kap teljes nulla GLS-t. Az új modell 4, a szignatúra native4:. A scalar referencia-együtthatók megmaradtak, más modellverzióval közvetlen pontösszehasonlítás nem igazolt.

Ellenőrzés: 1153 explicit assert, 24 tesztcsoport, 119 Lua fájl Lua 5.1 szintaxisellenőrzése, mind sikeres. A korábbi 993 GearLens regresszió fejlesztési történeti itemfixture-ket használ; ezek NINCSENEK a csomagban. Az új 83 ellenőrzés külön, felszerelés-fixture adatbázis NÉLKÜL tölti a tényleges runtime-ot. A régi cap/szakma/JC/BS/socket/meta/egyediség tesztek megmaradtak; ez nem minden lehetséges játékszituáció matematikai optimalitási bizonyítása.

Memória: 3569.304 KiB → 1778.026 KiB megtartott Lua allokáció a mockolt modulbetöltésben; a teljes kliens és raid alatti CPU nincs mérve. Egy tooltipolvasó, legfeljebb 12 natív item cache. Az ismételt 500 változatlan közös frissítés tesztje is sikeres.

## Fennmaradó munka és kutatás

Ez NEM teljes proc/relic/set javítás. A rejtett ICD/PPM/esély, sebző/gyógyító/rotációfüggő/stackelő effekt, a legtöbb metagem másodlagos hatása és az enchantproc még nincs számszerűsítve. A fenti védelmek ezeket nem tekintik megoldottnak. Az offhand alapmodell továbbra is súlyozott DPS és 0.5 offhand szorzó; teljes talent-/rotációmodell nem készült. Az egyszerű on-use átlag időzítési és közös trinket-cooldown szimuláció nélkül becslés, emiatt részleges. Az effekt- és socketbónusz-szöveg olvasása angol; más locale-nál a nem feldolgozható rész hiányos. Játékbeli smoke test nem történt, élő addon/WTF nincs módosítva.

Elsődleges kutatási forrás: [WoWSims proc engine](https://github.com/wowsims/wotlk/blob/master/sim/common/wotlk/stat_bonus_procs.go), [on-use implementáció](https://github.com/wowsims/wotlk/blob/master/sim/common/wotlk/stat_bonus_cds.go), [paladin hatások](https://github.com/wowsims/wotlk/blob/master/sim/paladin/items.go), [DK hatások](https://github.com/wowsims/wotlk/blob/master/sim/deathknight/items.go). Ezek külön kezelik a triggert, proc esélyt, időtartamot, ICD-t és a rotációt. A WoWSims kliens-/verzióeltéréseit nem emeltük át vakon a 12340 kliensbe; a Mjolnir Runestone proc mennyisége például eltér a helyi 3.3.5 adatforrástól. A támogatott statbuff összege ezért a natív tooltipből jön, nem más verzió itemlistájából. A további spellmechanikai szabályokhoz eredeti szerver/kliens forrásegyeztetés és teszt szükséges.

Telepíthető béta és InspectData RC a Package mappákban. A korábbi RC-k megmaradnak. A legutolsó fejlesztési változat az etalon Source-ban van, de nem jelölhető teljes proc-lefedettségű kész kiadásnak.
