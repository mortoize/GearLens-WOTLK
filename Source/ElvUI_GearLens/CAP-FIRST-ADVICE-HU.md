# GearLens 0.14.0-beta1 — előbb a capek, utána a filler

2026-11-26 · Eredeti WotLK 3.3.5a / Interface 30300 / Lua 5.1.

A gem/enchant ajánlás most egyetlen teljes szett-tervet készít. A tank bosskrit-védelmét, a megfelelő aktív metát és a kiválasztott build célértékeit előrébb sorolja a filler pontértékénél. A capek elérése után a filler nem ronthatja el őket. A publikált terv végső statjait külön ellenőrzi; hiány esetén megmutatja az értéket, célt és a megmaradó hiányt. Az egyes tárgyakon megjelenő cserék összetartoznak: az összes javasolt gem és enchant együttes alkalmazására vonatkoznak. A részleges alkalmazás ugyanannak a rögzített tervnek a készültségét frissíti. Új célokat az Új terv gomb készít; a meglévő célok nem osztódnak újra gemcsere után.

## Célok és feltételek

- A hit/expertise az aktuális talentből, szintből, fajból és a két tényleges fegyverből számolódik. Combat/Assassination, Enhancement és Frost DPS a spell/poison hit feltételét is figyeli. A white-hit maximum nem általános kötelező gemcél. Tanknál a hit/expertise nem előzheti meg a kritvédelmet.
- ArP AUTO: az érintett physical DPS profiloknál megpróbálja a teljes szett hard capjét. Csak minden kiválasztott cél teljesülése esetén fogadja el. Máskülönben a natívan felismert egyetlen ArP-proc alapján feltételes soft célt, ennek hiányában primary fillert használ. Az AUTO fallback külön látszik; ez nem hard-capet teljesítő ArP-build. HARD módban a hard cap marad a cél, és a hiány akkor is látszik, ha a keresés nem tudja teljesíteni. OFF primary buildet választ. Blood Gorged, Serrated Blades, Battle Stance és az alkalmazható mace talent módosítja a célt. Aktív ratingproc nem fizetheti ki a garantált hard capet.
- Haste soft cél: kapcsolható referencia a Discipline PW:S/BT, Resto druida HoT, Holy paladin és Balance Wrath rotációhoz, a tényleges talenttel és kiválasztott raidbuffokkal. Nem univerzális HPS/DPS-minimum. Holy priest, Resto shaman és Shadow számára nem kényszerít ki általános GCD-haste küszöböt. Más rotációhoz kapcsold ki a haste soft célokat.
- A raid spell-hit debuff nem adódik össze önmagával. A stackelő 5% és 3% spell haste szorzódik. Heroic Presence külön partyfeltételezés; saját Draenei automatikus. A panel megmutatja a számításhoz használt bufffeltételeket.
- Igazolt Glyph of Seal of Vengeance és a megfelelő seal csökkenti a paladin expertise-igényt. Idegen glyph ismeretlen marad, ezért a terv nem talál ki kedvezményt.
- Tanknál defense skill, resilience és tényleges kritcsökkentő talent együtt számít. SotF3 bear nem kap kötelező 540 defense célt. A korábbi 33 GLS profil és pontskála külön marad.
- A szakmarang, célkarakter-szint, tárgykorlát, socketbónusz, metaszükséglet, egyedi gem, három Dragon's Eye, BS socket és enchantjogosultság a teljes tervre érvényes. Inspect szakmajelentés hiányában a viselt személyes gem/enchant bizonyítja a minimális szakmarangot; más szakmát nem feltételez.
- A ratingkonverzió 1–80 között az eredeti DBC adatait követi. Saját alacsonyabb szintű defense/expertise kalibrációja is a saját szint konverzióját használja. Referencia a legfeljebb három szinttel magasabb PvE célpont és maximális fegyverskill; a fejlődés alatti skillhiány külön ellenőrzendő.

## Ellenőrzött példák

80-as, raid spell-hit debuffos tesztszettek, a példákban megadott talentekkel:

| Profil | Talentfeltétel | Végső hit rating | Expertise rating | ArP |
| --- | --- | ---: | ---: | ---: |
| Fury | Precision 3, Improved Berserker Stance 5 | 164 | 214 | 1400 |
| Combat | Precision 5, Weapon Expertise 2 | 237 | 132 | 1400 |

A Fury ezután strength fillert kap. Ezek tesztadatok, nem minden warrior/rogue személyes célértékei. Az expertise minimuma egész ratingre felfelé kerekített; a 26 expertise például 214 rating a referencia-konverzióval. A külön gem+enchant teszt egyetlen socket és +20 hit Precision enchant együttműködésével teljesít két hiányt.

## Pontosság és kiadási státusz

A cap-korlátok ellenőrzése a végleges tervre vonatkozik. A keresés korlátozott, determinisztikus javító keresés; nem bizonyítja, hogy minden lehetséges szettre megtalálja a globális DPS/HPS optimumot, vagy hogy a jelzett hiány matematikailag elkerülhetetlen. A filler továbbra is referenciamodell, nem személyes rotációszimuláció. A komplex proc/szett/glyph hatások lefedettsége részleges; ezek és az ismeretlen szakmaadat feltételes jelzést kapnak. A feltételezett buffok tényleges jelenlétét raidben ellenőrizni kell.

Az új ajánlási modell verziója 1. A GS/GLS numerikus modell 4, a közös InspectData score-szerződés és a korábbi mentések megmaradnak. Nem került be statikus felszerelés-adatbázis. A módosítás az addonokat vagy tárgyakat nem telepíti/enchantolja automatikusan.

A végleges offline bizonyíték a CAP-ADVICE-RESULTS.json fájlban van: Lua 5.1 regressziók, az összes jóváhagyott 33 profil, kis szett teljes kombinációs ellenőrzése, inspect/UI életciklus, cache és TOC/szintaxis. Élő kliensben telepítés és raidpróba még nem történt.

## Telepítés és próba

Bezárt kliens mellett a ZIP ElvUI_GearLens mappáját frissítsd az Interface/AddOns alatt. ElvUI és ElvUI_InspectData külön szükséges; a meglévő InspectData 0.4.6-RC1 használható. A WTF/SavedVariables fájlokat őrizd meg. A /gl vagy /glraid lenyitható karakterén nézd meg a teljes terv utáni célokat és a raidfeltételeket. Az ArP AUTO/HARD/OFF és a haste soft cél a GearLens beállításai között állítható.

## Kutatási alap

A részletes 33 profilos kutatás és számítások a fejlesztői Development/CapResearch_20261126 alatt vannak; a runtime mechanikai eredete a CAP-ADVICE-SOURCES.json fájlban. Elsődleges referenciák:

- Eredeti DBC export: https://github.com/Kaev/AzerothcoreDBCToSQL/tree/ef28c4205b329e11cc1327e8d817dbfa967a6797
- WotLK mechanikai referencia: https://github.com/wowsims/wotlk/tree/563e4a08cb15729f1fdcbcf68e6d68224553bfef
- PvE attack table: https://github.com/wowsims/wotlk/blob/563e4a08cb15729f1fdcbcf68e6d68224553bfef/sim/core/target.go#L206
- Skillalapú szerverimplementáció: https://github.com/TrinityCore/TrinityCore/blob/3.3.5/src/server/game/Entities/Unit/Unit.cpp

Warmane-specifikus guide-ok, eltérések és forrásbizonytalanságok a részletes kutatásban szerepelnek; az armory egy karakter pillanatképe, önmagában nem optimális build bizonyítéka.
