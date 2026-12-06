# GearLens 0.11.2-beta1 — gem/enchant tooltip javítás

## Ok és eredmény
A korábbi AdviceReady a teljes karakterre kizárta az ismeretlen proc/meta/relic/szetthatás vagy becsült on-use jelenlétét. A viselt tárgy tooltipje üres sorlistát kapott még akkor is, amikor az adott tárgy nyers statjai, gemjei és socketjei ismertek voltak. Egy átlagos raidfelszerelés is könnyen ebbe az ágba került.

Az AdviceReady szigorú teljességi jelentése megmarad. Az új AdviceAvailable a felületen megengedi a feltételes statmodell-javaslatot, ha csak az effektmodell bizonytalan. A tooltip kiírja a feltételességet és az okot, valamint a konkrét gem/enchant neveket. Hiányzó nyers tárgy-, gem-, enchant-, socketbónusz- vagy talentadat nem válik teljes adattá: ilyen esetben nincs cserejavaslat, hanem pontos akadályjelzés látszik. Nem állítjuk, hogy a feltételes választás procokkal együtt globálisan optimális.

Szakmához kötött, nem igazolt viselt bónusz továbbra is slotonként tiltja a cseretervet. A belső projekció korábban elhagyta az actual.unknown/professionUnknown jelzőket; most ezeket is megőrzi. Ez valódi védelmi hiba javítása. A capek, szakma-, szint-, JC/BS-, unique-, meta- és socketbónuszszabályok változatlanok. A terv csak memóriaobjektum, nem módosít felszerelést. Új kontextusnál a régi worker leáll. A karakterlap és /gl panel a tooltipével azonos bizonytalanságot jelez.

## Használat
ElvUI → Mortoize's GearLens → Gem / enchant javaslatok legyen bekapcsolva. A karakterlap vagy Inspect ténylegesen viselt tárgya fölé vidd az egeret. A bag/chat link önmagában nem viselt slot, így ott továbbra sincs személyes csereterv. Feltételes statjavaslat mellett a csere a részleges modell eredménye. Tárgy/talent betöltési üzenetnél várd meg az adatok beérkezését. Más játékos szakmáját az InspectData igazolt szolgáltatói jelentése adja, nem a viselt tárgyból következtetjük ki.

## Ellenőrzés
A 0.11.1 ZIP eredeti ItemAdviceLines függvényével azonos, natív GetItemInfo/GetItemStats/tooltip adatokon reprodukált az üres ajánlás. A javított SetInventoryItem → HookMain → DrawMain út ugyanott két gemsort, enchantot és feltételes jelzést rajzol. A célzott 29 ellenőrzés vizsgálja a nyers adat-, talent-, profession-kaput, rossz slot/baglink elutasítását, normál teljes kontextust és a régi worker megszakítását is. Nincs a tesztben betöltött felszereléskatalógus. A közös suite 27 csoportja sikeres; a korábbi cap/szakma/JC/BS/meta regressziók és a shared score szerződés tesztjei is lefutottak.

A pontszám modellje továbbra is 4; a közös GLS publikálás teljességi jelzőit nem enyhítettük, GS/InspectData/GRM tárolási séma nem változott. Komplett proc/relic/set implementáció nem része ennek a javításnak. Élő kliensben nem teszteltük és nem telepítettük automatikusan.

## Telepítés
Bezárt kliens mellett írd felül a ZIP ElvUI_GearLens mappájával az Interface/AddOns alatti azonos mappát. Az InspectData 0.4.6-RC1 maradhat. Személyes mentés/WTF törlése nem szükséges. Ellenőrizd a tooltipet egy hiányzó gemes/enchantos viselt tárgyon, majd egy procot viselő teljes felszereléssel is.
