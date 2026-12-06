# GearLens 0.17.1-beta1 — név szerinti specfülek és súgófa

A két talentcsoport gombján a megtanult pontok szerinti név látszik, például Holy és Disc. A beolvasás csoportonként a natív GetTalentTabInfo harmadik értékét használja; a külön ötödik previewérték nem nevezi át a valóban megtanult kiosztást. Az eredeti 3.3.5 felület is külön kezeli ezeket: [Blizzard TalentUI, PlayerTalentFrame_UpdateTabs](https://github.com/tekkub/wow-ui-source/blob/3.3.5/AddOns/Blizzard_TalentUI/Blizzard_TalentUI.lua).

Az aktív csoport arany keretet kap. Az éppen megtekintett valós csoport kék aláhúzást és feliratot kap, így egy inaktív build nézegetése nem téveszthető össze aktiválással. A tooltip megtartja a csoportszámot, a pontelosztást és az aktív állapotot. Két azonos nevű specnél számozás különböztet; üres, zárolt vagy még nem olvasható csoport nem kap kitalált specnevet. A név nem hoz létre új tank/DPS profilt és nem módosítja a mentett célok csoportazonosítóját.

A közös arany `d7b56d` és kék `76b8e7` minden saját főablakban következetes. A talentablak címe is a Mortoize’s GearLens nevet használja. Szekciócím arany, kontextus/kiválasztás kék; a hiba, hiány és készültség korábbi szemantikus színei megmaradnak. Profilfont-frissítés sem tünteti el ezeket a szerepeket.

A gombfeliratok függőlegesen középre igazodnak; a talentrang az ikon belső alsó széléhez igazodik. A fejléc és a fa kezdete több helyet kapott. A saját ablakok explicit UIParent-középponttal és korlátos méretezéssel nyílnak; a kézzel arrébb húzott ablak helyét nem dobjuk el.

A súgóban a fejezet-dropdown helyett natív ElvUI **tree** navigáció van. Minden fejezet saját olvasóoldalán ott a nyelv és a kereső. A keresés a fát szűri; ha a jelenlegi fejezet kiesik, elérhető találatra vált, találat nélkül külön üres oldal marad keresővel. A /glhelp közvetlenül a megfelelő fejezetre navigál. A kézikönyv teljes HU/EN tartalma megmarad.

Unicode nyíl többé nem kerülhet játékbeli forrásszövegbe. Helyette `->`, `<-`, `<->` és `vs` használható; a magyar ékezetek változatlanok. Az azonos aktuális és cél-faösszeget nem ismételjük; tényleges eltérésnél ASCII irányjel mutatja a célt. A szabály a közös AGENTS.md / Development/AGENTS.md / STANDARDS.md része, és a kiadási teszt a runtime Lua-forrásokat is ellenőrzi.

Offline bizonyíték: ELVUI-DESIGN-RESULTS.json. A kiadott 0.17.0 sorszámos felirata, dropdownja és nyílkaraktere reprodukálva; a javítás mind a tíz kaszt három fáját, dual specet, külön aktiválást/kiválasztást, previewt, üres/zárolt csoportot, kis képernyőt, mozgatást, színeket és a valódi helyi ElvUI skin/font/regiszter függvényeket ellenőrzi. Ez nem a játék renderelőjének tesztje; élő klienspróba szükséges. Frissítéshez zárt kliens, meglévő WTF/SavedVariables megőrzésével.
