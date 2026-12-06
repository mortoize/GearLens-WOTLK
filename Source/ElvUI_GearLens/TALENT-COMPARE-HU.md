# GearLens 0.16.0-beta1 — rögzített talent/glyph összehasonlítás

A `/glt` panelen válaszd a **Spec 1** vagy **Spec 2** lapot, majd **Shift+bal kattintással egy sablonon** rögzíts összehasonlítási célt. A sablon lehet saját, guide vagy referencia. Normál kattintás továbbra is a sablonszerkesztőt nyitja. Sablon fölött az egér gyors összevetést mutat a kiválasztott csoport megtanult kiosztásával; nem módosítja a nézetet vagy a rögzített célt.

## Talentek

Az ikonokon a megtanult rang látszik. Piros keret és számszerű jel mutatja a sablontól való eltérést: **+2** két hiányzó pont, **−1** egy elveendő pont. Egérrel fölötte a megtanult és a célrang is olvasható. Megtanult pont elvételéhez talent reset szükséges; ezt a fejléc jelzi. A fák címe megmutatja a jelenlegi és a kívánt faösszeget.

A még meg nem tanult preview nem számít teljesítésnek. Az összevetésben a talentikonokra kattintás nem költ pontot, a Megtanulom és Preview elvetése gomb letiltott. A pontszerkesztéshez használd az **× Összevetés** gombot. A sablon másolása vagy kézi szerkesztése ezután a korábbi módon működik. Összehasonlítás kiválasztása nem aktivál másik specet és nem alkalmaz talentet vagy glyphet.

A fejléc mutatja a cél nevét; az alatta lévő sor a talent- és glyphkülönbséget összesíti. Egérrel a fejléc fölött a teljes név, leírás, forrás és guide/referencia minősítés olvasható. A célpontszám és a karakter rendelkezésre álló pontkerete különbözhet alacsonyabb szinten; ez külön jelzés, nem automatikus újratervezés.

## Glyphek

Major és Minor csoporton belül **a készletet hasonlítjuk össze**. Ugyanaz a három glyph más foglalatsorrendben teljes egyezés. Hiányzó glyph piros keretet és **+1** jelzést, eltérő glyph **Csere** jelzést kap. A tooltip megnevezi a jelenlegi és a szükséges glyphet, és ha ismert az itemazonosító, megmutatja a táskában található mennyiséget, bank nélkül.

Ha egy sablon nem ad meg minden glyphet, a hiányosan meghatározott rész **?**, nem kötelező eltávolítás. Szint miatt zárt foglalat külön, szürke állapot: a jövőbeli cél megtekinthető, de nem jelzünk végrehajtható cserét. Nem elérhető glyphadatot nem tekintünk bizonyítottan hiányzó glyphnek.

A fizikai alkalmazás az aktív specen, harcon kívül működik: használd a táskában a glyphet, majd bal kattintással válassz megfelelő foglalatot. Meglévő glyph cseréjét meg kell erősíteni. Shift+jobb kattintás eltávolítást kezdeményez, megerősítéssel. A sablon glyphválasztója csak tervet szerkeszt. A glyphesemények a rögzített cél készültségét frissítik, a célt nem változtatják meg. Táskaeseménynél csak a megnyitott tooltip mennyisége frissül, nem épül újra mindhárom talentfa.

## Pet és mentés

A Pet gomb csak elérhető hunter pettalentfa mellett kattintható. A pusztán gyorsítótárazott petfakép nem elegendő: az élő pet és a natív talentlista elérhetőségét is figyeljük. Pet eltűnésekor a panel visszatér a legutóbb kiválasztott karakter-specre; a piszkozat és a rögzített petcél megmarad. Új pet megidézésekor a gomb automatikusan engedélyeződik. A peteknek nincs glyphösszevetése.

A cél önálló pillanatkép, Spec 1/Spec 2 és petcsalád szerint. A személyes sablon későbbi módosítása vagy törlése nem írja át. Új Shift+kattintás szándékosan lecseréli az adott csoport célját; **× Összevetés** csak az adott csoport összevetését törli. A karakterhelyi `ElvUI_GearLensTalentCompare` mentés schema 1; a beállítások, saját sablonok és gem/enchant céltervek külön maradnak.

## Ellenőrzés és korlátok

Az aktuális offline ellenőrzéseket a `TALENT-COMPARE-RESULTS.json` tartalmazza. Lua 5.1, tényleges TOC és UI-kezelők; mind a 144 kiosztás azonossága és a glyphsorrend függetlensége, natív preview/dual spec/pet események, rögzített célok és új környezetbe visszatöltött SavedVariables. A 0.15.2 panellel reprodukáljuk, hogy a Shift+kattintás még szerkesztést nyitott és a pet nélküli gomb engedélyezett maradt. A 0.15.2 EndRefund-javítása megmarad, saját popupregisztrációval.

Az elrendezési előnézet offline, helyettesítő ikonokkal és betűtípussal készült. A valódi ElvUI-megjelenítés, egérkezelés és fizikai glyphcsere játékbeli próbája még szükséges. A meglevő guide- és referenciakatalógust ez a kiadás nem minősíti át igazolt aktuális Warmane BiS katalógussá.
