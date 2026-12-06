# GearLens 0.12.8-beta1 · Az inspectlap és a tárgytooltip elrendezése

Az inspectlap felszereléshelyein a tárgytooltip a karakterlap több szabad helyet kínáló oldalán nyílik meg. ElvUI-skinnél a látható keret szélét követi. Az Alt-panel mellé kerül, szűkebb helyen a karakterlap másik oldalára vagy a tárgytooltip fölé, illetve alá. A Shift továbbra is megmutatja a célkarakter összehasonlítását.

A tárgytooltip minden spechez egy sort használ. A Stat és a tárgy-GLS egymás mellett szerepel, így a következő spec értéke saját sorban marad. A gem- és enchantajánlások ezeket a sorokat követik.

# GearLens 0.12.7-beta1 · Idegen karakter inspectje

Lenyomott Shift mellett az inspectablak alatt látható a tárgy neve és az idegen karakter aktív specéhez tartozó GearLens-összehasonlítás. A kliens a fő tárgytooltip mellett mutatja a saját felszerelésedet. A GearLens az inspectablak alatti sorokat csak tárgy- vagy adatváltáskor építi újra.

A gem- és enchantajánláshoz a GearLens először az InspectData szakmajelentését olvassa. Ha nincs jelentés, átnézi a karakter teljes viselt felszerelését. Egy Dragon’s Eye például Jewelcraftingra utal, egy személyes gyűrűenchant pedig a másik gyűrű ajánlását is engedélyezheti. A bizonyítható legkisebb ranggal számol. Más szakmát hiányzónak vesz. Egy bárki által használható enchant vagy egy extra foglalat önmagában nem igazol szakmát. A következtetés helyi, és a rá támaszkodó tárgy-GLS becslésként, ~ jellel látszik.

Az ellenőrzés Lua 5.1 alatt futott az eredeti 3.3.5a-s GameTooltip.xml, GameTooltip.lua és inspectkezelők, valamint szimulált kliens-API használatával. A 0.12.6-os ZIP-pel reprodukálható volt a natív panelek ismételt elrejtése. A javítással 60 egymást követő frissítés alatt a GearLens Shift-sorai végig látszottak, és a panel helye állandó maradt. A játékbeli megjelenés élő próbára vár.

# GearLens 0.12.6-beta1 · Alt és Shift táskánál, felszerelésnél és inspectnél

Az Alt-kártya a főablakhoz tartozik. Ha a játék frissítés közben röviden elrejti a tárgy tooltipjét, a következő képkockán ellenőrizzük, hogy ugyanaz a tárgy látszik-e. Ilyenkor a kész Alt-kártya végig olvasható marad. A Shift-összehasonlítás a natív ablak újratöltésekor azonnal visszailleszti az egyező jelölthöz, viselt tárgyhoz és karakterhez tartozó kész sorokat.

Az ElvUI 6.09 módosítóbillentyű-kezelője bizonyos esetekben a kurzor alatti karakterre váltja a GameTooltip tartalmát. Az eredeti inspect-slot készletfrissítése is elrejtheti a tooltipet. Ha az egér még ugyanazon a látható inspect-felszereléshelyen áll, a GearLens a kliens saját tárgykezelőjével visszaállítja a tárgyat. A Shift-nézet a tényleges itemlinkkel indulhat akkor is, amikor a háttérszámítás még tart.

Ellenőrzés Lua 5.1-ben, az eredeti 3.3.5a GameTooltip.lua és InspectPaperDollFrame.lua függvényekkel, szimulált kliens API-val. A 0.12.5 csomaggal reprodukálható az Alt-panel eltűnése, a Shift-sorok hiánya a megjelenítés pillanatában, valamint az inspect-tárgy elvesztése. Az új verzióban hat táska- és felszereléspróba egyenként 40 újrarajzolással sikeres, továbbá három idegen karakteres próba már lenyomott billentyűkkel, késői talenttel, célpontváltással és valódi kilépéssel. Az előző két célzott suite és a 36 csoportos ökoszisztéma-regresszió is sikeres. A futó Warmane-kliensben a kiadás még kipróbálásra vár.

Reprodukció: a Development/test_native_redraw.py egy argumentuma az auditált FrameXML/GameTooltip.lua útvonala. A szomszédos AddOns/Blizzard_InspectUI könyvtárból tölti az inspectkezelőt.
