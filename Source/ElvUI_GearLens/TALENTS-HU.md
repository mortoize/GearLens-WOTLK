GearLens 0.17.1-beta1 · Név szerinti specfülek, arany aktív keret és kék kiválasztás; súgó tree navigációval; közös színek és ASCII irányjelölés. Részletek: SPEC-TABS-HU.md.

GearLens 0.16.2-beta1 · Helyes natív Major/Minor glyphtípus és foglalat; MP5 socketbónusz és korlátozott hiányosadat-újraolvasás; külön talentablaknév a mentés/Escape ütközése nélkül. Részletek: RUNTIME-REPAIR-HU.md.

GearLens 0.16.0-beta1 · Shift+kattintás sablonon: rögzített talent/glyph összevetés, piros keret és pontkülönbség; mentett cél Spec 1/Spec 2/pet szerint. Pet nélkül a gomb letiltott. Részletek: TALENT-COMPARE-HU.md.

# GearLens 0.15.1-beta1 — valós talentek és korábbi Warmane guide-ok

A 0.15.0 három érték helyett négyes csoportokban visszaadott natív talentfüggőséget tévesen olvasta. Ez okozta az „Unknown native prerequisite” üzenetet, az üres karakter/pet nézetet és az elmaradó valós glyphmegjelenítést. A javítás a kiadott régi kóddal és a helyes 3.3.5 API-szerződéssel reprodukált hibát kezeli. Ismeretlen tanulási függőség sem tünteti el a megfigyelt talenteket/glypheket; arra a tanulást tiltjuk le.

A karakter és Spec 1/2 nézet közvetlenül, sablon nélkül szerkeszthető: natív previewban tervez, azonnali módban tanul. A bal oldali kasztfelirat többé nem léptet más kasztokra. Az importált más kasztú vagy petfájú sablon nem cseréli le a jelenlegi szerkesztőt.

31 leírásos, kitöltött glyphtervvel rendelkező sablont emeltünk át a korábbi guide-okból. Példák: Fury raid alap, support, ICC 10/Bane, 25-ös raid, garantált Draenei party; MM raid/execute, Hawk Eye és trap; Protection Warrior két változat; Blood/Frost DK; Feral Cat és három Bear kiosztás; Enhancement WF/FT és Fire Nova; Fire; Resto Shaman; Protection/Retribution Paladin és három Shadow gear/feladatváltozat. Forrásuk a D:/WotLK/Class Guides 16 DOCX-e, valamint a korábban letöltött Fury_Warrior_update.docx és Protection_Warrior_Guide.docx. A dokumentumokat nem módosítottuk.

A könyvtár összesen 144 beépített kiosztást tartalmaz: 31 korábbi guide-ból átemelt, 63 referencia (ebből 6 pet) és 50 történeti kutatási minta. Az alapból látható 88 karaktersablon hat-hat eredeti Wrath glyphhatást tartalmaz. A guide által szabadon hagyott minor helyeken jelölt, szerkeszthető kényelmi példák szerepelnek. A pusztán rangkiosztást tartalmazó történeti minták a Kutatási minták kapcsolóval érhetők el; ezek nem teljes talent/glyph ajánlások. A beépített revízió nem írja felül a saját mentéseidet.

Az MM guide szöveges rangtáblája 68 pontra adódik; a 71 pontos kalkulátorképen Focused Aim 3/3 szerepel. Az átemelt MM profil ezt a ténylegesen látható hit-talentet használja, a 0/3 szöveges értéket nem tekintjük teljes buildnek. A Trap kép ismétli a Hawk Eye képet; a külön Trap Mastery változatot az explicit rangtábla szerinti cserével állítottuk össze és függőségellenőrzéssel validáltuk. Ez nem bizonyíték arra, hogy minden korábbi dokumentum minden változata hibátlan volt.

A warlock Enslave Demon glyph eredeti effect spellID-je 58107 (GlyphProperties 481, item 43393); a modern enum Subjugate neve ugyanahhoz az eredeti tárgyhoz tartozik. A Ret Reckoning Classic-választását az eredeti klienshez illő, korábban kutatott Ret guide-készletre cseréltük. A glyphtervek továbbra sem készítenek tárgyat: tényleges alkalmazáshoz a fizikai glyph szükséges.

Offline ellenőrzés: TALENT-RESULTS.json; a régi kiadás hibája reprodukálva, saját kaszt/pet és kézi szerkesztés, megfigyelt glyph/rang, függőségek és az új adatok tesztelve. A javított ZIP élő klienspróbája még szükséges. Nem telepítettünk automatikusan az élő játékba, és WTF/SavedVariables állományt nem módosítottunk.

Az alábbi 0.15.0 leírás a kezelőszerveket részletezi; a fenti pontosítások az irányadók.

# GearLens 0.15.0-beta1 — talentek és glyphek

A /glt vagy /gltalents nyitja az új, kompakt ElvUI panelt. Alapértelmezésben a talent billentyű és a talent/glyph ablak nyitása is ide vezet. A /ec → GearLens → Talentek és glyphek alatt kikapcsolható a natív panel cseréje; a Natív ablak gomb is elérhető. Külön telepített Talented esetén annak ablaktulajdonosi szerepe megmarad, a GearLens a saját parancsával nyitható.

Mindhárom karakterfa egyszerre látszik. Spec 1 és Spec 2 külön olvasható; az inaktív csoportot előbb aktiválni kell a tanuláshoz. A pet nézet a ténylegesen elérhető hunter petfát használja: Ferocity, Cunning vagy Tenacity. A tanulható pontszámot a kliens adja, így a szint, a DK-nál megszerzett pontok és a pet BM-bónusza is a tényleges állapot szerint számít.

A natív previewTalents BE módjában a bal kattintás tervezett pontot ad, a jobb kattintás tervezett pontot vesz vissza. A Megtanulom rögzíti, a Preview elvetése eldobja a még meg nem tanult pontokat. KIKAPCSOLT előnézetnél a bal kattintás azonnal tanul; a jobb kattintás valós talentpontot nem térít vissza. A panel ugyanazt a kliensbeállítást módosítja. Függő preview mellett a panel nem vált csendben módot.

A könyvtárban kiválasztott sablon külön terv. Szerkesztése soha nem költ valós pontot, az azonnali kliensmódban sem. A Megtanulom egy teljes, érvényes sablont egy művelettel ad át a natív tanulási rendszernek. Üres fa és a célhoz illeszkedő részleges kiosztás is támogatott; ha már megtanult rangot kellene csökkenteni, előbb normál talentreset szükséges. A kliens eredeti előnézeti beállítása a teljes alkalmazás után és hibánál is visszaáll. Siker csak a kért valós rangok kliensoldali visszaolvasása után jelenik meg; elmaradt válasznál nincs automatikus újratanulás.

Minden változtatásnál ellenőrizzük a ranghatárt, az adott fa korábbi soraiban elköltött pontokat, az előzménytalenteket és a pontkeretet. Karakternél soronként 5, petnél 3 pont szükséges. Eltávolítás nem hagyhat érvénytelen függőséget. A natív sorrend a sor/oszlop alapján illeszkedik az adathoz, ezért nem feltételezzük, hogy a referencia és a kliens talentindexei azonosak.

A hat glyphfoglalat valós nézetben a kliensből olvasható. Sablonnál a glyphválasztó a kívánt eredeti 3.3.5 glyphhatást rögzíti. A glyph tárgyát továbbra is meg kell szerezni és használni: a sablon tanulása önmagában nem cserél glyphet. Táskából használt glyph megfelelő foglalatra kattintva alkalmazható; a csere és a Shift+jobb gombos eltávolítás megerősítést kér. Zárt, inaktív vagy harcban kezelt foglalat nem módosítható. A megerősítés a megfelelő aktív talentcsoporthoz kötött.

## Sablonok és leírások

113 beépített, leírással és forrással ellátott kiosztás: 57 karakterreferencia, 6 petreferencia és 50 történeti Warmane guide-kiosztás. Minden jóváhagyott GearLens profilhoz van referencia, egy class/spec alatt több változat is lehet. Ez a kiadás még NEM teljes, naprakész Warmane BiS katalógus: 0 sablont minősítünk ellenőrzött, aktuális Warmane BiS-nak. A történeti kiosztásokból helyreállítottuk a talenteket, de a nem ellenőrzött glyphkészlet ismeretlen marad. A név, leírás és ellenőrzési állapot ezt az ablakban is jelzi. Classic-only glyph nem kerül az eredeti kliens katalógusába.

Új üres sablon, valós kiosztásból pillanatkép, saját másolat, rang- és glyphszerkesztés, név/leírás módosítása, mentés és saját sablon törlése támogatott. A beépített receptek módosítása saját másolatként mentődik. Saját sablonok fiókszintű ElvUI_GearLensTalents SavedVariables-ban, 1-es sémával tárolódnak; legfeljebb 200 mentett sablon lehet. Ezeket egy addonfrissítés nem írja felül. A még nem mentett szerkesztések az aktuális játékmenetben külön draftként maradnak, kilépés előtt Mentés szükséges.

## Megosztás

Az Export/Import önálló GLT1 kódja a kasztot/petfát, pontos rangokat, mind a hat glyphhatást, nevet, leírást, forrást és revíziót hordozza. Ezt másolhatod és beillesztheted; nem futtatható Lua-kód. Hossz- és ellenőrzőösszeg-korlát, majd teljes függőségvizsgálat védi az importot. Az import nem alkalmaz automatikusan talentet és nem kap BiS minősítést.

A Link chatbe csak a chatszerkesztőbe illeszti a rövid tokent, a küldést te végzed. A GearLensszel olvasott token kattintható, a címzett az online küldőtől kérheti a teljes sablont. Korlátos, 10 perces helyi megosztási cache, kért whisper-válaszok és darabolt adatátvitel működik külön GLTAL1 protokollon. Offline/korábbi peer vagy lejárt link esetén a teljes export marad az önálló megoldás. Az InspectData protokollja és inspect-tulajdonosa változatlan.

## Meglévő működés és ellenőrzés

A 33 pontozási profil, a GLS 4-es modell, a cap-first ajánlási motor és a rögzített gem/enchant célok megmaradnak. Sablon vagy preview nem helyettesíti a valós talent/glyph adatot. Tényleges tanulás/csere után a meglévő kontextusfrissítés jelzi a régi felszerelési terv elavulását; új célokat továbbra is csak az Új terv ad.

Offline Lua 5.1, natív API-szerződés mock és meglévő regressziók: TALENT-RESULTS.json. Élő WoW/Warmane klienspróba nem történt; a render, hardveres kattintás/taint, dual spec cast, petalternatívák és a két valódi kliens közötti megosztás játékbeli próba tárgya. A ZIP béta, telepítés és éles SavedVariables-módosítás nem történt.

Telepítés: zárt kliensnél a ZIP ElvUI_GearLens mappájával frissítsd az Interface/AddOns tartalmát. ElvUI és ElvUI_InspectData szükséges. A WTF/SavedVariables állományokat őrizd meg.
