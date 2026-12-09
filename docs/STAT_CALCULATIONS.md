# Statértékelés, capek és gem/enchant tervezés

Érvényes: **0.18.4-RC10**, eredeti WotLK 3.3.5a, level 80. A 33 profil mindegyikének cap- és fillerútját átvizsgáltuk. Ez nem jelenti azt, hogy minden karakterhez és encounterhez teljes DPS/HPS-szimuláció készült. A mechanikai korlátokat, a gyógyítási részmodelleket és a szimulációból származó referenciákat alább külön megnevezzük.

## GS, GLS és az ajánlás

A GS a hagyományos GearScore. A GLS az adott spechez tartozó felszerelés modellértékét skálázza:

```text
GLS = referenciaGS * (U(viselt szett) - U(üres szett)) / referenciaHasznosság
```

A rögzített numerikus skálák a `CharacterScales.lua` fájlban maradnak; ezek megőrzött normalizálási horgonyok, nem az új képlettel újraszimulált BiS-tanúsítványok. A karakterképlet azonosítója **6**, mert a tanktalentek Stamina-szorzója javult; az előző képlettel számolt tárolt metrika újraszámolandó. Az InspectData API-ja, a tárolás gazdája és a GS képlete változatlan.

A teljes gem/enchant terv külön értékelést használ (`capAdviceVersion=2`, `AdviceValuation.lua`). Először a megfelelő profil, a legális szakmai lehetőségek, az aktív meta és a kiválasztott capcélok számítanak. Ezután a filler a teljes szett értékének változásából következik:

```text
gem haszna = AdviceValue(szett a gemmel) - AdviceValue(szett a gem nélkül)
```

Egy összehasonlításban a **gemkeret** azonos: például 23 SP, 20 Haste, 20 Agility vagy 40 AP. A puszta statpontok összevetése hibás. A terv socketbónuszt, metaaktiválást, JC-korlátot, szakmát és enchant-alkalmasságot is ellenőriz. A keresés korlátozott; nem teljes kombinatorikus optimalizáló. A régi, itemenkénti GLS-különbség és a teljes szett ajánlásának rangsora eltérhet.

## Minimum, soft cél és hard cap

Level 80-on a ratingváltók: melee/ranged Hit 32.78998947; spell Hit 26.23199272; Expertise 8.197497368 rating / 1 Expertise; Haste 32.78998947; Defense 4.918498039 rating / 1 skill; ArP 13.99572754 rating / 1%. A szükséges ratinget felfelé kerekítjük. A cél a talent, racial, fegyver, seal/glyph és a beállított raidfeltétel után számolódik, nem egy minden specen azonos szám.

| Cél, level 83 boss ellen | Példa | A cél fölött |
|---|---|---|
| Yellow melee / ranged Hit | 8% = 263 rating; Precision 3-mal 164 | Dual wield white és bizonyos spellek még profitálhatnak |
| Spell Hit | 17% = 446; 3% raiddebuff mellett 368; további 3% talenttel 289 | A megfelelő spell találati esélye már nem nő |
| Rogue poison Hit | Precision 5 + 3% debuff: 9% = 237 rating | White Hit tovább hasznos lehet |
| Expertise dodge-cél | 26 Expertise = 214 rating; 10 passzívval 132 | Elölről a parry még csökkenhet; hátulról nem |
| Tank bosskrit kizárása | Teljes alap skillnél 540 Defense skill = 689 rating; Stoneskin Gargoyle +25 skill mellett 566 | Defense tovább ad avoidance-ot; nem teljes stat-hard-cap |
| Bear bosskrit kizárása | Survival of the Fittest 3/3 önmagában 6% | Nem kell mindenáron 540 Defense |
| ArP hard cap | Talent/stance nélkül 1400 rating | További ArP nem növeli a támogatott physical részt |
| Armor | 75% fizikai csökkentés vs 83: kb. 49905 effektív armor | A modellben további armor már nem csökkent |

ArP AUTO a támogatott profiloknál elérhető hard célt, különben támogatott proc-soft célt vagy primary buildet választ. HARD a hiányt is megmutatja, OFF elhagyja ezt a külön célt. Egy ArP-proc soft célja nem azt jelenti, hogy a stat a proc inaktív idejében haszontalan.

A tank Expertise 26 fölötti frontális parry-csökkentése külön, opcionális megbízhatósági hozzájárulás. **56 Expertise nem minden tank számára kötelező minimum.** A cél parry-képessége és a pozíció feltétel; az ajánló nem ismeri minden boss aktuális viselkedését.

## Healing: miért változik az SP és a Haste sorrendje?

`Healing feladat`: AUTO referenciát választ; Holy Priestnél közvetlen Prayer of Healing, a többi felsorolt healernél RAID. RAID/DIRECT feladattal megváltoztatható. Holy Paladin mindkét esetben manaorientált Holy Light referenciát használ, külön FoL-optimalizálást ez a verzió nem állít.

Az ismételt heal vagy cast-GCD throughput részmodellje:

```text
speed = min(alap cast/GCD, hasteSzorzó * (1 + HasteRating / 3278.998947))
Vheal = (átlagos alapheal / SP-együttható + SP) * speed * profilSPsúly
```

Az 1 másodperces cast/GCD-padló a **kiválasztott spellre** hat. A közös crit-, heal- és bounce-szorzók az SP/Haste összevetésében kiesnek. Ez manaellátást feltételező, folyamatos castolási részmodell, nem tényleges effective HPS: overheal, célhiány, mozgás, spellmix, manaelfogyás és bossmechanika módosíthatja az eredményt. Intellect, Spirit, MP5, Crit és Stamina megmaradó profilhozzájárulásai lineáris referenciaértékek, nem mért HPS-egységek.

| Profil | RAID referencia: alap / SP-együttható / cast-GCD | DIRECT referencia |
|---|---|---|
| Resto Shaman | Chain Heal rank 7: 1130 / 1.3428 / 2.5 s | Lesser Healing Wave: 1738 / (0.807 + 0.02 × Tidal Waves rank) / 1.5 s |
| Discipline | Power Word: Shield: 2230 / (0.8068 + 0.08 × Borrowed Time rank) / 1.5 s | Flash Heal: 2040 / 0.8068 / 1.5 s; folyamatos Borrowed Time nélkül |
| Holy Priest | Renew cast-throughput: 1400 / 1.88 / 1.5 s | Prayer of Healing: 2200 / 0.526 / 3 s |
| Resto Druid | Rejuvenation cast-throughput: 1690 / 1.88 / 1.5 s | Nourish: 2035 / 0.6714 / 1.5 s |

A HoT-sorok a castok sebességét értékelik; nem állítják, hogy minden HoT tickje glyph nélkül gyorsul. A Glyph of Rapid Rejuvenation és a teljes spellmix külön értékelése nem része ennek a részmodellnek.

Resto Shaman Chain Heal példák, azonos többi feltétellel:

| Meglévő SP / Haste | +23 SP throughput | +20 Haste throughput | Erősebb gem |
|---|---|---|---|
| 3000 / 600 | +0.599% | +0.516% | SP |
| 4000 / 600 | +0.475% | +0.516% | Haste |
| 4000 / 1500 | +0.475% | +0.418% | SP |
| 5000 / 1500 | +0.394% | +0.418% | Haste |

A saját karakter ismert natív `UnitBonusHealing()` értékét a gear fölötti SP-korrekcióként használjuk; Nature's Blessing mellett az Intellect változásának healingrésze is számít. Idegen karakterhez nem olvasunk saját healingértéket: ott a megfigyelt statikus adatokból képzett referencia marad.

5% és 3% raid spell haste mellett a generikus 1.5 s GCD célja 1269 rating. Ez **nem univerzális Resto Shaman minimum**, és nem Chain Heal hard cap. AUTO Resto Shaman ezért nem erőlteti; kifejezett RAID feladattal és bekapcsolt soft célokkal választható. Ugyanilyen buffokkal: Discipline Enlightenment 3 + Borrowed Time 5: 154; folyamatos BT nélkül 1012; Holy Paladin JotP 5: 676; Resto Druid GotEM 5, CF 3: 735, CF nélkül 856; Balance CF 3 + Nature's Grace: 401. Ezek feltételes rotációs célok. A hosszabb cast a GCD célja fölött tovább gyorsulhat.

Holy Paladin Intellect-, SP- és regenértékei a meglévő manaorientált referenciát követik. A Haste hozzájárulása logaritmikus, pozitív marad a GCD-cél fölött; ez nem állít korlátlan manás Holy Light HPS-optimumot.

## DPS: igazolt átváltás és szimulációs referencia

A Strength mechanikai AP-részét az ajánló nem értékeli a belőle kapott AP alá. A raid Kings kapcsoló alapból 10%-ot feltételez; a tank saját natív HP-kalibrációja a tényleges buffokat követi. Például Catnél 20 Strength Kings mellett legalább 44 AP, SotF 3/3 mellett 46.64 AP; 40 AP nem előzheti meg pusztán hibás Strength-súly miatt. A talentekből ismert további Strength- és Mental Dexterity-átváltások is számítanak.

MM, Enhancement és Assassination esetén külön WoWSims v0.1.92 véges differenciás referencia készült. Forráscommit: `563e4a08cb15729f1fdcbcf68e6d68224553bfef`. A specifikáció és a fordítható együtthatók: [advice_reference.json](../Development/Fixtures/advice_reference.json). P4, egy célpont, 300 s, rögzített seed; MM 20000, Enhancement/Assassination 10000 iteráció variánsonként. Ezek **referenciaszettek**, nem a vizsgált karakter szimulációi. A kötelező minimumok elkülönítéséhez szintetikus pluszrating szerepel a bemenetekben; a MM 1400 ArP + Hit feltétel nem állított valós felszerelési budget.

MM eredmény: 13313.89 baseline DPS; +20 Agility: +44.49; +40 AP: +37.06; +20 Haste: +39.12; +20 Crit: +36.43; további +20 ArP a hard cap fölött: 0. A vizsgált esetben tehát **Agility nyert az AP-val szemben**, miután a capfeltételeket rögzítettük. Ebből nem következik minden buildre ugyanaz a gem.

AP=1-re normalizált referenciák:

| Profil | Agility | Haste | Crit, ha újramértük | Referencia statikus Haste |
|---|---|---|---|---|
| MM | 2.400621 | 2.110960 | 1.965857 | 60 |
| Enhancement | 1.745466 | 2.237509 | korábbi profilsúly | 1006 |
| Assassination | 2.034186 | 2.238709 | korábbi profilsúly | 411 |

A Haste eltérő gearen változó marginális értékét egy illesztett referencia közelíti: `wH × (R + Href) × ln(1 + H/R)`. `R=3278.998947`, Enhancementnél a 30%-os melee haste-rating előny miatt `R/1.3`. A derivált a referencián `wH`; magasabb Haste mellett csökken, de nem nullázódik egy caster GCD-célnál. Ez extrapoláció, nem új szimuláció minden karakterváltozásra.

A többi DPS profil meglévő referenciasúlyait a mechanikai primary-stat korrekcióval használjuk. A dual wield Hit szakaszos referenciája yellow/poison/white tartományokat különít el; a további white Hit kis pozitív hozzájárulása nem általános simelt EP. A **white Crit cap nem teljes spec-hard-cap**: a special/poison/magical rész tovább profitálhat. A jelenlegi értékelés nem bont minden profilnál hit table-re és sebzésösszetételre; critcap-közeli egyedi gearhez külön szimuláció szükséges. Nem alkalmazunk kitalált, minden specen azonos white-damage százalékot.

## Tank: minimum után túlélési filler

A bosskrit kizárása megelőzi a fillert. Utána a Stamina/armor/avoidance értékét a meglévő túlélési proxy adja, nem egy DPS-súlylista:

```text
HP = alapHP + Stamina × 10 × staminaSzorzó × (1 + staminaPct) + flatHP × healthSzorzó
physicalReduction = min(0.75, armor / (armor + 16635))
EH = HP / (1 - physicalReduction)
Vtank = [EH × (1 + 0.25 × avoidance) + 2 × shieldValue - 20000 × bossCritRisk
         + 5 × hasznosHitRating + 3 × dodgeCéligHasznosExpertiseRating] / 100
```

Az avoidance a modell diminishing-return függvényét használja (`1 / (1/cap + k/chance)`), és a tankprofil szerint dodge/parry/miss részre bomlik. A 0.25, a shield-, crit- és reliability súlyok **modellfeltételezések**, nem mért halálozási valószínűségek. A frontális Expertise a dodge-cél után a parry-célig további 0.03 proxyértéket ad ratingenként, ha a cél parry-képes. Nem írja felül a survival prioritást kötelező 56-os capként.

Vitality: **3% Stamina/rank**, tehát 3/3 = 9%, a korábbi hibás 6% helyett. Veteran of the Third War: **1% Stamina/rank**, tehát 3/3 = 3%, a korábbi hibás 6% helyett; Frost Presence külön 8%. +30 Stamina buff nélkül Warriornál 327 HP; Veteran 3 + Frost Presence mellett DK-nál 333.72 elméleti HP kerekítés előtt. Saját natív HP-alapra kalibrálva is ezek a marginális szorzók érvényesek.

A Stamina fillernek nincs általános kötelező végcélja. Defense 540 után sem nulla az avoidance értéke; a tényleges bossfizika, mágikus burst, block, cooldownok és healerellátás más optimális elosztást adhatnak. A GLS tankreferencia nem encounter-szimulátor.

## Enchantok és szakmák

Az egyértelmű flat statok azonos szettértékeléssel versenyeznek. A már viselt, érvényes embroidery, Hyperspeed, Nitro, Tuskarr és támogatott runeforge védett marad. Bekapcsolt **Szakma- és mozgási enchantok** mellett az új terv explicit policyt is alkalmaz: Tailoring cloak Lightweave (caster/healer), Darkglow (Holy Paladin), Swordguard (physical); Engineering boots Nitro megfelelő ranknál; különben Tuskarr, ha nincs a figyelt passzív mozgástalent. Engineering gloves Hyperspeed nem tanknál; kizárólag már GCD-padlón lévő shield-részmodell nem erőlteti a haszontalan Haste-cserét.

Ez szakmai/mozgási választási szabály, nem kitalált átlagos proc-uptime vagy minden encounteren igazolt BiS. Szakmai rank, slot, fegyvertípus, beszerzési szűrők és meglévő érvényes effectek továbbra feltételek. Resto Shaman Ember meta támogatott alternatíva; Insightful marad a referencia-alapértelmezés, manaigénytől függően.

## Profilonkénti ellenőrzés

Az alábbi áttekintés a capfeltételeket és a referencia irányát írja le, nem minden karakterre kötelező gemlistát. A „minimum” az ajánló támogatott célját jelenti; egyes DPS rotációk simelt optimuma eltérhet a mindenáron teljesített Expertise-céltól.

| Profil | Cél és capfeltétel | Filler / értelmezés |
|---|---|---|
| ARMS | Hit 8%, a tényleges talent/racial mellett. Expertise 26 dodge-soft; ArP Battle Stance/talent/2T9 szerint. | Korai Strength; ArP-build cél után Strength/hasznos Crit. |
| FURY | Yellow Hit 8%; Precision3-mal 164 rating; dodge-cél kézenként. White Hit tovább hasznos; ArP hard 1400, proc-soft külön állapot. | Strength, majd a tényleges damage mix szerinti Crit/Hit/Haste hibrid. |
| PROTWAR | Bosskrit kizárása; teljes alap defense-nél 540 skill vs 83. Defense 540 után avoidance; Expertise 26 után elölről még parry; armor 75% hard. | Stamina/EHP, encounter szerinti armor/avoidance; threat csak külön indokkal. |
| HOLYPAL | Healhez nincs Hit/Expertise minimum; a választott harcra elegendő mana. JotP5 és raid haste mellett 676 GCD/FoL-soft; Holy Light tovább gyorsul. | HL: Intellect erős mana- és throughput-forrás; FoL: más SP-arány. |
| PROTPAL | Critmentesség; glyph+Seal+racial alapján számolt szükséglet. 540 defense nem a defense teljes hard capje; Expertise26 dodge-soft, CTC külön. | Stamina/EHP; armor, block és threat a támadásmix szerint. |
| RET | Melee Hit 8%; dodge-cél talent/glyph/racial szerint. Glyph of Seal of Vengeance +10 csak megfelelő seal mellett; ArP nem kötelező. | Strength; socketbónuszhoz a hasznos Hit/Crit/Haste hibrid. |
| BM | Ranged Hit 8%, Focused Aim/Presence levonásával. Nincs ranged Expertise-cél; ArP a hunter physical részére hat, nem általános pet-stat. | AP/Agility/ArP teljes szett- és pet-arány szerinti összevetése. |
| MM | Ranged Hit 8%; a kiválasztott hard-ArP buildben az ArP-cél is kötelező. ArP 1400 hard; Steady Shot 1.5 s soft, auto-shot még skálázódhat Haste-tel. | Hit és a választott ArP-cél után Agility, a dokumentált P4 referencia szerint. |
| SV | Ranged Hit 8%, valódi talent/aura szerint. Nincs ranged Expertise; mágikus damage miatt 1400 ArP nem kötelező. | Agility, a talentek AP/Crit-átváltásaival; másodlagos statok damage mixből. |
| ASSA | Yellow és poison Hit külön; Precision5 + debuff3 esetén poison 237 rating. Poison Hit után white Hit még értékes lehet; Expertise26 dodge-soft; white Crit tábla. | AP/Haste/Agi a mért P4 referencia szerint; poison és white Hit eltérő tartomány. |
| COMBAT | Yellow/poison minimum, Expertise a valódi talent/racial mellett. ArP1400 vagy fegyvertalent szerinti hard cél; white Hit/Crit külön. | ArP-cél után Agility/AP/Haste/Hit az aktuális crittábla és rotáció szerint. |
| SUB | A tényleges Precision/Weapon Expertise rankból számolt minimumok. Serrated Blades3 esetén ArP1274; HaT és támadástábla külön. | Agility/AP/Haste a party/HaT/rotation feltételei mellett. |
| DISC | PW:S/BT célhoz 154 Haste teljes talenttel és raidbuffal; fenntartható mana. BT nélkül ugyanaz a spell/GCD-cél más ratinget igényel; más healek tovább gyorsulnak. | SP; manahelyzet szerint Intellect/regen; Crit a tényleges healekre. |
| HOLYPR | Healhez nincs Hit; mana-fenntarthatóság és választott healing feladat. Renew GCD-soft1269 lehet cél; Serendipity/direct heal más; nem univerzális minimum. | SP, megfelelő Spirit/Intellect; Haste/Crit a használt spellek alapján. |
| SHADOW | Shadow Focus3 + debuff3 esetén 289 spell Hit; Presence mellett263. 1269 GCD/egyes castok soft pontja, nem a teljes rotáció hard capje. | SP/Haste/Crit a Mind Flay, DoTok, glyph és T10 mellett. |
| BDPS | Melee Hit; Expertise26 a Veteran/racial levonásával. Blood Gorged5 mellett ArP1260; procállapot külön. | Korai Strength, ArP-stratégia után Strength/hasznos Crit. |
| BTANK | Critmentesség; Stoneskin +25 defense SKILL nettó számítása. 26 Expertise után frontális parry még marad; Death Strike/taunt külön. | Stamina/EHP, armor és self-heal/reliability a boss szerint. |
| FDPS | DW/2H és NoCS szerint melee minimum; Virulence/raid szerint spell Hit külön. Expertise26 dodge-soft; Strength/ArP-build külön, ArP1400 csak a megfelelő stratégiánál. | Strength vagy elérhető/nyereséges ArP; cap után hasznos Strength/Crit/Haste. |
| FTANK | Critmentesség; valódi Blood/Frost talent és runeforge kézenként. Expertise26 nem frontális hard cap; Hit/taunt nem kötelező minden survival-buildben. | Stamina/EHP és armor/avoidance; DW/2H megbízhatóság külön. |
| UH | Melee Hit; spell-hit/pet/guardian igény külön. Expertise26 dodge-határ, de nem minden UH-nál kötelező odagemelni; nincs általános ArP-minimum. | Strength, hasznos Haste/Crit, pet/guardian feltételeivel. |
| ELE | Elemental Precision3 + debuff3 esetén 289 spell Hit; Presence-szel263. Lava Burst critje feltételes; GCD-soft nem minden spell plafonja. | SP/Haste; Crit a nem garantált critű spellekre. |
| ENH | DW Spec3 csak melee +6%; spell Hit külön; Unleashed Rage3 után 140 Expertise rating a 26-hoz. White Hit/Crit tábla, spell/physical Haste külön; nincs kötelező ArP1400. | AP/Haste/Agi a mért P4 referencia szerint; a Haste marginális értéke gearfüggő. |
| RESTOSH | Nincs heal-Hit/Expertise minimum; mana és healing feladat. 1269 teljes raidbuffos GCD/LHW soft; Chain Heal tovább gyorsul, nincs univerzális stop. | SP/Haste a meglévő statok és CH/LHW feladat szerint; nincs univerzális 1269 minimum. |
| ARCANE | Arcane Focus3 + Precision3 + debuff3:210 arcane Hit; más school külön. Arcane Blast/GCD, IV, Bloodlust és T10 állapotfüggő soft pontok. | SP/Haste a mana és rotáció mellett. |
| FIRE | TTW/FFB alapján a valódi Precision rank szerinti spell Hit. Hot Streak, Molten Armor és célpont/spell Crit bónuszok; nem fix paperdoll minimum. | SP/Crit/Haste a build és damage mix alapján. |
| FROSTM | Precision3 + debuff3:289 frost Hit; Arcane Focus nem frost bónusz. Frozen/FoF Shatter +50 százalékpont feltételes; nem Cataclysm 33.34%. | SP/Haste/Crit és Water Elemental tényleges szerepe szerint. |
| AFF | Suppression valódi rankja; rank3 + debuff3 esetén289 spell Hit. DoT/Quick Decay és execute külön; 1378/1400 nem univerzális Haste hard cap. | SP/Haste/Crit az alkalmazható spellmechanikából. |
| DEMO | Suppression rank szerinti spell Hit. Demonic Pact raidhaszon és saját DPS két külön cél; Fel Armor/Life Tap glyph külön. | SP/Spirit/Haste/Crit a kimondott cél szerint. |
| DESTRO | Suppression rank szerinti spell Hit; nem a fa nevéből jár a bónusz. Backdraft/GCD csak érintett castokra; nincs általános 1000 Haste stop. | SP/Haste/Crit a spellmixből. |
| BALANCE | Balance of Power2 + debuff3:263 Hit; Presence-szel237. Wrath NG/CF/raid soft401; Starfire Haste és Lunar Crit külön. | SP; hasznos Starfire Haste és még hasznos Crit. |
| CAT | Melee Hit/Expertise a kiválasztott DPS-cél szerint, energy refunddal együtt. ArP1400/proc-soft; white Crit nem a bleed/special attack teljes critplafonja. | ArP-cél után Strength/Agi/Crit; Strength AP-része és Kings/SotF átváltása javítva. |
| BEAR | Survival of the Fittest3 biztosíthatja a critmentességet; nem általános540 defense. Expertise26 dodge-soft, parry külön; armor75% fizikai hard cap. | Stamina/EHP, armor/Agility és Savage Defense az encounter szerint. |
| RESTODR | GotEM5 + CF3 + raid:735 Haste; CF nélkül856; mana fenntarthatóság. Rejuvenation GCD-soft, más spellek/glyphek külön; nincs későbbi patch extra-tick szabály. | Soft cél után SP, elegendő Spirit/Intellect; más healing feladatnál újraértékelés. |

## Rögzített terv, újraszámítás és játékbeli kontroll

A korábbi rögzített célok nem íródnak át maguktól. A képlet, healing feladat, Kings vagy enchant-policy változása elavulttá teszi a régi tervet; **Új terv** készít új célt. A hátralévő lépések ezután a rögzített célhoz mérnek. Ismeretlen bemenetet az addon nem minősít bizonyított capnek.

Frissítés után teljes kliensindítás, `/gl`, a megfelelő spec és raid-/healingfeltételek ellenőrzése, majd Új terv. Resto Shamannál érdemes megnézni a jelenlegi SP/Haste mellett javasolt gemet, és RAID/DIRECT váltással a választott feladat hatását. MM-nél az Agility/AP összevetés előtt a Hit és a választott ArP-cél teljesüljön. Tanknál a bosskrit-feltétel teljesüljön, utána a Stamina és az esetleges avoidance-váltás legyen vizsgálva.

## Forrás és reprodukálás

- [WoWSims rögzített mechanikai és szimulációs forrás](https://github.com/wowsims/wotlk/tree/563e4a08cb15729f1fdcbcf68e6d68224553bfef).
- [Warrior talentek, Vitality](https://github.com/wowsims/wotlk/blob/563e4a08cb15729f1fdcbcf68e6d68224553bfef/sim/warrior/talents.go), [DK Blood talentek, Veteran](https://github.com/wowsims/wotlk/blob/563e4a08cb15729f1fdcbcf68e6d68224553bfef/sim/deathknight/talents_blood.go).
- Ratingadatok eredete és hash: [CAP-ADVICE-SOURCES.json](../Source/ElvUI_GearLens/CAP-ADVICE-SOURCES.json).
- Számítás: [AdviceValuation.lua](../Source/ElvUI_GearLens/AdviceValuation.lua), [CapAdvice.lua](../Source/ElvUI_GearLens/CapAdvice.lua), [Model.lua](../Source/ElvUI_GearLens/Model.lua).
- `python Development/build_advice_reference.py --check` ellenőrzi a referenciafordítást; `python Development/test_stat_valuation.py` a viselkedést, tényleges Lua 5.1 TOC-betöltéssel. `GEARLENS_VALUATION_ARCHIVE` a pontos installer ZIP-en futtatja ugyanezt.
- `python Development/publication.py ci`: kötelező érintett addonintegrációk, majd termékregressziók és csomagellenőrzés. A sikeres offline teszt nem natív Warmane/raid elfogadás.
