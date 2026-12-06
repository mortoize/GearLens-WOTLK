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
