# GearLens 0.16.2-beta1 — felszerelésadat, Escape és glyphfoglalatok

A kiadás három, képernyőképpel vagy hibajelentéssel jelzett problémát javít. A pontozási modell, a 33 profil, a capmodell, a rögzített céltervek és a mentésformátumok megmaradnak.

## Beragadt felszerelés-ellenőrzés

Az Ashen Band of Endless Wisdom eredeti socketbónusza „+2 mana every 5 sec.”. Az eddigi hatásolvasó ezt az MP5-megfogalmazást nem ismerte fel, ezért hiányosnak minősítette a felszerelés enhancementadatait, és nem készített ajánlást. Az új olvasó kezeli ezt és a „mana per 5 sec” alakot is; a bónusz továbbra is csak megfelelő gemszínek esetén aktív. A javítás általános szövegértelmezés, nem tárgyazonosítóhoz rendelt statkatalógus.

A natív GetItemStats foglalatszámait összevetjük a tooltipből kiolvasott foglalatokkal. Egy még hiányos tooltip nem kerülhet a rövid session cache-be kész, foglalat nélküli tárgyként. A hiányos saját vagy éppen megtekintett inspect-felszerelést legfeljebb tízszer, 0,3 másodperces közökkel újraolvassuk; harc alatt az újraolvasás vár. Nincs új inspectkérés vagy háttérben futó guildscan. Az InspectData marad az inspect tulajdonosa.

Ténylegesen ismeretlen gem/enchant/socketbónusz esetén az ajánlás továbbra is vár; a státusz már megnevezi az érintett tárgyat és adathiányt. Rendes újrarajzolás nem indít végtelen ismétlést. Az **Új terv** új olvasási keretet is ad, ha még hiányos az adat. Elkészült, mentett terv céljait az adatfrissítés nem osztja át.

Az eredeti +2 MP5 szöveg és hatás a wowgaming/client-data v20.0 kiadás SpellItemEnchantment.dbc állományának 2367-es rekordjával ellenőrizve. A nyers DBC kutatási input, nincs az addonban. A működési regresszió szintetikus, tetszőleges itemazonosítókkal is ellenőrzi az olvasót.

## Escape és a talentmentés névütközése

A korábbi talentablak ugyanazt a globális nevet kapta, mint az account talentadatbázis: ElvUI_GearLensTalents. Ez a frame és a SavedVariables tábla felülírásához vezethetett; az Escape-listában az adatbázistáblát megkapó eredeti CloseSpecialWindows IsShown metódust keresett rajta.

Az ablak új neve ElvUI_GearLensTalentEditor. A régi, saját hibás Escape-bejegyzést eltávolítjuk, és csak ellenőrzött, saját ablakot regisztrálunk. A Blizzard listájának globális kötését és más addon bejegyzéseit nem írjuk át. A talentadatbázis és a saját sablonok eredeti SavedVariables-neve megmarad.

Az offline próba az eredeti 3.3.5 CloseSpecialWindows függvényt és a telepített MerfinPlus ráépülő wrapperét is futtatja. Nem javítunk vagy cserélünk le MerfinPlus/Blizzard fájlt. Egy korábbi munkamenetben már felülírt saját sablon visszaállítását ez a javítás nem tudja garantálni.

## Helyes Major/Minor glyphök

Az eredeti kliens natív foglalatsorrendje nem feltétlenül Major/Minor váltakozás. A képen a Shadowfiend Minor, a Prayer of Healing és a Power Word: Shield Major; a korábbi címkék és az összevetés az indexből téves típust feltételeztek.

A valós karakter Spec 1/2 beolvasása most a GetGlyphSocketInfo típusmezőjét használja. A megjelenítés, a Major/Minor készlet összevetése, a chatlink, a csere és az eltávolítás ugyanazt a típus–natív foglalat megfeleltetést követi. A megerősítés újraellenőrzi az aktív csoportot, karaktert és foglalattípust. Ismeretlen foglalat „?” állapotú; nem állítjuk róla, hogy eltér vagy szint miatt zárt.

A sablonok, GLT1 exportok és rögzített célpillanatképek hordozható formátuma változatlan. A Major és Minor készlet továbbra is saját típusán belül sorrendfüggetlenül hasonlítható össze. Az offline teszt mind a húsz lehetséges három Major / három Minor natív sorrendet lefedi.

## Frissítés és ellenőrzés

A játék teljes bezárása után cseréld az ElvUI_GearLens mappát a kiadásra, majd indítsd újra a klienst. A WTF/SavedVariables megőrzendő; nem szükséges alaphelyzetbe állítás. A meglévő rögzített tervhez csak akkor kell **Új terv**, ha valóban új célokat szeretnél számoltatni.

Ellenőrizendő játékban: az érintett felszerelés terve és itemtooltipje; Escape a talent-, glyph- és ellenőrzőablak után; saját sablon mentése és újratöltése; mindkét talentcsoport glyphcímkéi és sabloneltérései; tényleges glyphcsere/eltávolítás és a natív enchantmegerősítés. Az offline Lua 5.1 teszt nem helyettesíti a kliens renderelését vagy taintmotorját. Élő klienspróba és automatikus telepítés nem történt. Aktuális bizonyíték: RUNTIME-REPAIR-RESULTS.json.
