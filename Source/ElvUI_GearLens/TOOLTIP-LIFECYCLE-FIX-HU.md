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
