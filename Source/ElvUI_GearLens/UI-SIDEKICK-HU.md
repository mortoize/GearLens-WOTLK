# GearLens 0.18.0-beta1 — Sidekick és közös inputjelzés

Eredeti WotLK 3.3.5a / 12340 / Lua 5.1. Az új megjelenítés a meglévő rögzített gem/enchant terveket olvassa. Nincs terv-, talent-, score-, InspectData- vagy megosztási séma/protokoll-váltás.

- `/gl` és a minimapgomb bal kattintása a saját karakterlapot és a felszerelési Sidekicket nyitja; ismétlésre a tervablak elrejtőzik. A saját Ellenőrzés gomb ugyanerre a karakterre nyit.
- Az inspect Ellenőrzés gombja a vizsgált karakterhez csatolja a tervet. Célváltáskor az új GUID kontextusa kerül be; a gazda bezárásakor a csatolt nézet elrejtőzik.
- `/glraid`, középső kattintás vagy Shift+bal: önálló csoportaudit. A karakterválasztóban másik karakterre váltás leválasztja a panelt. A leválasztott inspectnézet az inspect bezárása után is megmarad.
- A fejlécen húzva a panel leválik és a natív ElvUI mozgatóval mozgatható. A Csatolt/Önálló gomb visszacsatol; a Mozgatás a megfelelő ElvUI-mozgatót választja. A paneltest nem húzási felület. A minimapgomb húzása is az eredeti ElvUI mozgatót/nudge-ot használja.
- Jobb oldal az első hely, helyhiánynál bal, végül képernyőre igazított lebegő hely. A látható ElvUI-backdrop és az effective scale az alap. A 640×548-as normál panelen mind a 17 sor és mind a négy gemcella elfér; nagyobb profilfont növeli a sorokat. Alacsony UI-magasságnál natív görgetés segít, a font nem zsugorodik.
- A név, leírás, közös import/export mező, összes EC-súgókereső és a GearLens-mozgató két számboxának tényleges fókusza tartós `76b8e7` keretet és 0,5 másodperces natív kurzorvillogást kap, ahol az API támogatja. Blur/tiltás/hide/pool után eredeti keret és alpha; más addon widgetpoolja érintetlen. Multiline mezőnél a látható viewport kapja a keretet, natív ElvUI-s görgetősávval.
- A súgó szülőpontján is olvasható kezdőtartalom van. Megmarad a 16 fejezet, a HU/EN nyelv és keresés. A szülőoldallal együtt 18 input-opciócsomópont épül a közös gyártóból.

## Minimapgomb

Saját, 32 UI-egységes arany páncéllap/kék lencse ikon, átlátszó textúraszéllel. A `Textures/launcher.svg` a helyben készített geometrikus forrás, a `launcher.tga` a 128×128-as RGBA runtime textúra. Az Auctions és GuildDKP szín-/gyűrűcsaládjához illeszkedik; nincs új ikonkönyvtár vagy addonfüggőség.

| Kattintás | Funkció |
| --- | --- |
| Bal | Saját Sidekick |
| Jobb | Talentek és glyphek |
| Középső vagy Shift+bal | Csoportaudit |
| Ctrl+bal | GearLens EC-súgó |
| Alt+bal | GearLens EC-elrendezés |

Több modifier együtt nem indít műveletet; húzás után a kattintás rövid ideig elnyomott. A Carbonite által begyűjtött ikon pozícióját a dock kezeli, a saját mover/húzás ilyenkor tiltott; visszaadáskor az ElvUI-horgony tér vissza. Láthatóság és csatolás: `/ec > GearLens > Elrendezés és minimap`. A zárt ablak csatolási beállításának megváltoztatása nem nyitja meg a karakterlapot.

## Adatok és ellenőrzés

Az első teljes célterv továbbra is automatikusan rögzül; a meglevő célokat csak az explicit **Új terv** cseréli. Gem/enchant-változás a készültséget frissíti. GS és GLS a tényleges felszerelésből számolódik, és külön fogalom marad. A launcher nem tanít talentet, nem cserél glyphöt, nem indít pénzügyet és nem kér külön automatikus inspectet. A geometriakövetés a látható csatolt panel helyét figyeli, nem pontoz vagy optimalizál.

Az offline bizonyíték `UI-SIDEKICK-RESULTS.json`, a részletes célzott jelentés `Development/SIDEKICK_RESULTS.json`. Az eredeti ElvUI Movers/Config, skin/font, natív AceGUI EditBox és AceConfigDialog FeedGroup/FeedOptions függvénytörzsei is szerepelnek a próbákban. A C widget/pointer/scroll primitívek modellezettek; ez nem igazolja a natív renderelést, a kurzor képpontjait, a taint-kezelést vagy a szerver működését.

Kliensben szükséges: valódi kattintás/gépelés/kijelölés és kurzorvillogás mindhárom mezőn és az EC-ben; blur/hide/tiltás/reuse; nagy font és eltérő scale; inspect célváltás/bezárás; Alt/Shift tooltipütközések; natív mover cold drag/nudge, combat utáni folytatás, dock begyűjtés/visszaadás és reload. A kiadás nem telepíti magát a játékba és nem módosít WTF/SavedVariables fájlokat.
