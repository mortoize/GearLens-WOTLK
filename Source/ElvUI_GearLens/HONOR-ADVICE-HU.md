# GearLens 0.16.1-beta1 — enchantok beszerzési korlátai

Az **/ec → GearLens → Saját karakter** alatt két egymástól független kapcsoló érhető el, alapból bekapcsolva:

- **Honorért vásárolható enchantok kizárása**: nem javasol új, honoros beszerzést igénylő enchantot.
- **Wintergrasp / arena enchantok kizárása**: a Stone Keeper's Shard, Wintergrasp Mark of Honor és arenapont beszerzésű közvetlen enchantokat szűri.

Ha ezekre a forrásokra van kereted, a megfelelő kapcsolót kikapcsolhatod. A beállítás saját és inspect ajánlásra egyaránt vonatkozik; a célkarakter szakma-, szint-, kaszt- és tárgykorlátai továbbra is érvényesek.

## Mi kerül ki a választékból?

A jelenlegi enchantkatalógus 139 hivatkozott itemjét összevetettük az eredeti 3.3.5 vendor- és költségadatokkal; 68-at érint vendoradat. Honoros közvetlen alkalmazás: **Greater Inscription of the Gladiator**, item 44957, effect 3852. Az eredeti költségrekord 10 000 honor.

A második kapcsoló a jelenlegi választékból az **Inscription of Triumph**, **Inscription of Dominance**, **Arcanum of Triumph** és **Arcanum of Dominance** Wintergrasp-beszerzését zárja ki. Így honor kizárásakor nem lép helyükbe automatikusan egy másik PvP-valutás ajánlás.

A szűrés a beszerzési követelményt követi. A resilience vagy a Gladiator elnevezés önmagában nem elég a kizáráshoz. A reputációs/aranyos beszerzés és a készíthető, kereskedhető enchantok elérhetők maradnak. Egy recept ára nem lesz automatikusan a másik játékos által felrakható/készíthető enchant megvásárlásának feltétele.

A kis runtime forrástábla `EnchantSources.lua`, az ellenőrzési eredet és a konkrét költségek `ENCHANT-SOURCES.json`. Forrás: rögzített AzerothCore vendor SQL és az eredeti kliens ItemExtendedCost.dbc táblája. Ez nem élő Warmane vendorlekérdezés; eltérő egyedi szerverbeszerzés külön forrásfrissítést igényelhet.

## Már viselt enchant és rögzített tervek

A már viselt enchant megtartása nem igényel új beszerzést. Statjai továbbra is beleszámítanak a tényleges felszerelésbe és a GS/GLS értékelésbe. A kapcsoló nem nullázza le a meglévő staminát vagy resilience-et, és önmagában nem kényszerít cserére.

Beállításváltáskor a rögzített terv **elavult** jelzést kap. A régi célok megmaradnak, új optimalizálást az **Új terv** gomb kér. A még fel nem tett, most kizárt enchant cellája **„PvP-valuta miatt kizárt · Új terv”** jelzést mutat. Tooltipjében a régi név korábbi célként olvasható; aktív csereajánlásként nem jelenik meg.

Ez frissítéskor a korábbi tervre is érvényes: az új beszerzési feltételekkel kérj egyszer **Új tervet**. A további gem/enchant cserék ugyanennek az új tervnek a készültségét követik. Ha később eltávolítasz egy eredetileg már viselt, de most kizárt enchantot, a rendszer észleli, hogy annak visszarakása új vásárlást igényelne, és elavultként kezeli a régi célt.

A teljes outfit-terv továbbra is a tankkrit-védelmet, aktív metát és a kiválasztott célértékeket kezeli a filler előtt. Ha a szűkített választékból valamelyik cap nem teljesíthető, a hiány látszik; a kizárt enchant statja nem fizetheti ki a hiányzó célt.

## Ellenőrzés

A `HONOR-ADVICE-RESULTS.json` az aktuális kiadás eredménye. Az új teszt a kiadott 0.16.0-val reprodukálja a Gladiator-ajánlást az akkor figyelmen kívül hagyott kizárás mellett. Valódi Lua 5.1 és TOC, minden profil jelöltlistája, teljes tankterv, inspect, kritikus hiány, megtartott viselt statok, több alkalmazási út, beállítások, cache, rögzített terv, Új terv, SavedVariables-visszatöltés és tényleges auditcellák szerepelnek benne. Az élő ElvUI-megjelenítés külön játékbeli próbát igényel.
