# Talentek és glyphek

A /glt vagy /gltalents nyitja a kompakt háromfás szerkesztőt, mindkét talentcsoporttal és hunter petekkel. BE előnézetnél a kattintás tervez, a Megtanulom rögzít, az elvetés csak meg nem tanult pontot töröl. KI előnézetnél a valós nézet érvényes bal kattintása azonnal tanul. Sablon szerkesztése mindig csak a tervet módosítja. A Megtanulom teljes, illeszkedő sablont is alkalmaz üres fára; ütköző valós rangokhoz normál talentreset szükséges.

Új üres sablon vagy valós pillanatkép után szerkesztheted a nevet, a kötelező célleírást, a rangokat és a glypheket. A Mentés saját másolatot tart meg, amit az addonfrissítés nem ír felül. A teljes export a leírást, rangokat és mind a hat glyphfoglalatot hordozza. A Link chatbe csak a chatszerkesztőbe illeszt, te küldöd el; az online, GearLenssel rendelkező címzett lekérheti a tartalmát. A teljes export offline küldő mellett is használható.

A 144 kiosztás között 31 korábbi guide-ból átemelt, 63 referencia (ebből hat pet) és 50 külön kapcsolható történeti kutatási minta szerepel. Mind a 33 pontozási profilhoz van referencia, de ebben a bétában még nincs igazolt, aktuális Warmane BiS sablon. Olvasd el a forrást, a státuszt és a célt. Ismeretlen glyph ismeretlen marad. A glyphterv nem készít és nem alkalmaz itemet: használd a táska glyphjét, majd kattints az aktív, nyitott foglalatra. A csere és a Shift+jobb gombos eltávolítás megerősítést kér.

A pontozás a megfigyelt talent/glyph állapotot használja. A sablon és a preview nem írja át a valós buildet vagy a mentett felszerelési tervet. Valós változás elavulttá teheti a tervet; az Új terv továbbra is kézi művelet. Részletek és a játékbeli próba korlátai: TALENTS-HU.md.


Az aktív textbox tartós kék keretet és natív villogó kurzort kap. Másik mezőre kattintva, tiltáskor, elrejtéskor vagy a dialógus bezárásakor az eredeti keret áll vissza. A név-, leírás-, import/export-mező és minden súgókereső azonos fókuszszabályt használ. A mozgató koordinátamezői csak kijelölt GearLens mozgatónál kapják ezt a stílust.

## Helyreállítás és tanulási diagnosztika

A régi Talent-felületből származó, egyértelműen felismert mentett táblából egyszeri helyreállítással érvényes saját könyvtár készül. A teljes eredeti tábla megmarad a könyvtár helyreállítási rekordjában. Csak az érvényes, egyedileg azonosított saját sablon kerül vissza saját bejegyzésként; a gyorsítótárazott referenciák nem válnak saját sablonná. A már érvényes könyvtár és az ismeretlen/jövőbeli séma változatlan. A helyreállított account-könyvtárat a normál kilépés vagy reload menti; az addonfrissítés nem szerkeszti közvetlenül a WTF-fájljaidat.

A sablont a Megtanulom alkalmazza. Eltérő megtanult kiosztásnál továbbra is a normál Talent-reset szükséges; nincs automatikus reset vagy újrapróbálkozás. A sikertelen művelet GLT-kódot ad. A `/glt diagnostics` a legutóbbi kiosztástanulási kísérlet másolható, helyi jelentését nyitja meg; ha elérhető, benne az első érintett Talent eredeti neve és a várt/megfigyelt rang. Karakter-GUID és saját sablonnév nincs benne, és nem küld el semmit. Az elküldött kérés csak a valóban megtanult rangok egyezése után sikeres. Visszaállítási figyelmeztetésnél az előnézet kapcsolóját is ellenőrizd. A jelentés reloadig marad a memóriában.
