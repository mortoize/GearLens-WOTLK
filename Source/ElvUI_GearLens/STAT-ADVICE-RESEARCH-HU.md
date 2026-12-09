> Történeti kutatás. A 0.18.4-RC10 javítás és az aktuális képletek: docs/STAT_CALCULATIONS.md. A régi DK6% Stamina- és Warrior6% Stamina-feltételezést a Veteran3%, illetve Vitality9% mechanika felülírja; régi számtáblák nem az aktuális eredmények.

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
