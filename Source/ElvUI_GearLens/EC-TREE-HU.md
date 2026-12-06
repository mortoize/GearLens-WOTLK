# GearLens EC — 0.18.0-beta3

Az /ec GearLens-konfigurációja a GuildDKP mintájára a bal oldali, közös ElvUI-menüfát használja. Nincs felső fülsor vagy külön belső navigációs panel.

- GearLens: gyors elérés a saját tervhez, talentekhez, csoportellenőrzéshez és súgóhoz.
- Saját karakter: felszerelési terv, ajánlási célok, raidfeltételezések, enchantok beszerzése, pontszámok és kompatibilitás.
- Talentek és glyphek: talentablak, sablonok és összevetés.
- Tárgyminőség: figyelt minőségek és az értékelés alapja.
- Részletes tooltip: megjelenítés, tartalom/jelölések, a karakter GearLens-alapbeállításai.
- Classok és specek: gyors szűrés; a tíz class a külső fa gyermekoldalain választható.
- Ellenőrzés: csoport felszerelési terve és InspectData-cache.
- Elrendezés és minimap: Sidekick, minimapgomb és elhelyezés.
- Súgó: tizenhat fejezet a közös fában; nyelv, kereső és egyetlen olvasó minden oldalon. A Súgó főoldala az Első lépéseket mutatja, egyszer.

A logikai részek natív InlineGroup keretet és d7b56d arany címet/szegélyt kapnak. A keret nem hoz létre új faelemet. A natív multiselect vezérlők saját megjelenése megmarad. A kereső aktív kerete továbbra is 76b8e7 kék, a natív kurzor villogási ideje 0,5 másodperc. A keretjelölő nem fog egeret; közös, újrahasznált felületen az utolsó saját jelölő elrejtése/kioldása az eredeti teljes RGBA-t állítja vissza. Nincs globális skinmódosítás.

A gyorsszűrők a Classok és specek oldalra kerültek. Az alaphelyzet művelet pontosabb nevet és megerősítést kapott: a karakter összes GearLens-beállítását visszaállítja, a mentett terveket és talentsablonokat megőrzi. A meglévő beállítások és műveletek eredeti objektumai/callbackjei megmaradnak; pontozási modell, mentésséma, kommunikáció, Sidekick és launcher runtime nem változik. A beta2 Show/Hide kompatibilitási javítása benne marad.

## Ellenőrzés

`Development/test_ec_layout.py`: tényleges helyi ElvUI AceConfigRegistry, AceConfigDialog, Flow, InlineGroup és vezérlők, HU/EN nyelven, 650/780/1000 szélességen. Minden oldal/fejezet, eredeti callbackobjektumok, logikai keretek, egy olvasó, belső navigáció hiánya, kék inputfókusz és több tulajdonos melletti pool-visszaállítás.

`Development/test_sidekick.py`: a változatlan beta2 Options.lua és a natív dialog reprodukálja a dupla keresőt/belső súgófát. Az új változat ténylegesen felépített külső fájában nyolc főoldal, tíz class és tizenhat fejezet látszik; a kiválasztott súgóoldalon egy kereső marad. A többi GearLens- és ökoszisztéma-regresszió eredményét az EC-TREE-RESULTS.json rögzíti.

Az offline teszt a kliens C frame-geometriáját, egérkezelését és kurzorát primitív modellel helyettesíti. Nem élő játékbeli renderelés. Telepítés, WTF-írás és játékvezérlés nem történt.

Az aktuális közös audit 46 funkcionális csoportja sikeres. A 47., teljes gyűjteményt vizsgáló statikus ellenőrzést az MRC Visual TOC-ban hivatkozott, hiányzó NativeEditor.lua blokkolta. Ez másik addon forráshiánya, nem lett csendben javítva vagy sikeresnek jelölve. A GearLens összes Lua-/TOC-bemenetét a kiadás külön fordítja/ellenőrzi; a részletes eredmény a csomag jelentésében szerepel.

Klienspróba: /ec alatt nyisd le a GearLens-fát, járd végig a nyolc oldalt, egy classt és több súgófejezetet. Ellenőrizd a kereteket, görgetést, HU/EN váltást, keresést/törlést, kék fókuszt és látható kurzort, majd egy másik addon beállításain a pool színeinek visszaállását. A minimap jobb kattintás talentablaka se adjon SetShown hibát.
