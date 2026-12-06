# GearLens 0.12.4-beta1 — tooltip és inspect javítás

2026-11-19. Előzmények: „Kutatás és terv item tooltip addonhoz” és „Tervezd meg az addon-ökoszisztémát”; a kanonikus 0.12.3 forrás és a jelenlegi fejlesztési szabályok alapján.

Az Alt-kártya tulajdonosát nem állítjuk újra minden rajzoláskor. A méret és a UI-skála alapján választott oldal egy hover alatt stabil; a kártya nem követi a natív összehasonlító ablak ide-oda mozgó horgonyát. Az inspect Shift-nézete saját, újrahasznált tooltipet használ, nem pozicionálja át a Blizzard ShoppingTooltip ablakát. Shift+Alt alatt a kiegészítések elkülönítve jelennek meg. A billentyű felengedése és az alaptooltip bezárása elrejti őket.

Az inspectelt karakterhez tartozó, részlegesen betöltött itemadatot legfeljebb tíz alkalommal újraolvassuk. A változatlan InspectData-válasz megtartja a futó és kész gem/enchant számítást. Valódi talent-/felszerelés-/szakmaváltozás új kontextust eredményez. A renderfeladat karakter-GUID-ot is ellenőriz.

Az item GLS többé nem tűnik el egy másik slot ismeretlen procja miatt: a kiszámítható hozzájárulás becslésként (~ és ?) látszik. Hiányzó nyers enhancement/talent vagy nem igazolt szakmabónusz nem válik bizonyított itemponttá. A karakterpont közös tárolási kapui és a GLS modellverzió változatlanok. Nincs új inspect szolgáltatás vagy felszerelés-adatbázis.

Ellenőrzés: 84 célzott Lua 5.1 állítás, idegen Frost DK / saját Blood tank külön kontextus, későn érkező másik slot, konkrét gem/enchant sorok, becsült item-GLS, azonos snapshot megtartása és talentváltás, natív horgony megőrzése, modifier ismétlés, bezárás. A 0.12.3 eredeti ZIP-pel reprodukált hiányzó inspect-adat retry; az új forrással a teszt sikeres. A teljes aktuális EcosystemAudit suite minden csoportja sikeres. A revision_tests inspect-ellenőrzései most az új saját ablak tartalmát vizsgálják, az eredeti célkarakter/spec elvárásokkal.

Telepítés: bezárt kliens mellett csak a ZIP ElvUI_GearLens mappáját frissítsd. InspectData 0.4.6-RC1 maradhat. Személyes mentés nem változott.

Élő kliensbe nem telepítettük, élő renderpróba még szükséges: saját és idegen karakter több socketes tárgya, Alt / Shift / együtt, képernyő mindkét széle, gyors karakterváltás és inspect bezárás. Az offline UI mock nem bizonyítja az ElvUI összes tooltip-kiegészítőjének játékbeli együttműködését.
