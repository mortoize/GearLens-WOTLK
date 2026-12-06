# GearLens 0.13.1-beta1 — Alt-panel és automatikus összehasonlítás

Az automatikusan megnyíló összehasonlító tooltip korábban ráfedhetett az Alt class/spec panelre. Az elhelyezés csak lenyomott Shift mellett számolt a natív összehasonlítással, és később megváltozó méretét/helyét sem követte.

Az Alt-panel most a látható fő tooltip, natív összehasonlítók és az inspectpanel tényleges képernyőtéglalapjai alapján választ szabad helyet. Az eltérő effective UI scale és a képernyőszél miatti visszatolás is számít. Először megtartja az eredeti helyet, ha az szabad; ütközésnél a legközelebbi elférő helyre kerül. A natív összehasonlítók horgonyait és láthatóságát nem módosítja. A választás a rendelkezésre álló képernyőterülethez igazodik.

A natív összehasonlítás megnyitása után az elhelyezés azonnal frissül. Amíg az Alt-panel látható, egy könnyű, 50 ms-os geometriai ellenőrzés követi a később megjelenő/átméreteződő ablakokat. Ehhez nem indul új stat- vagy gemkeresés. Változatlan hover nem írja át újra a horgonyt. Elrejtés után az ellenőrzés leáll. A rögzített tárgylink tooltip is ezt használja.

A felhasználó által jóváhagyott 33 profil marad. Az előző verzióban hozzáadott Unholy tank szerepváltozat, automatikus felismerés és opció kikerült; az Unholy DPS. Régi mentésben maradt szerepmező nem aktiválhat másik profilt. A cap-first szett-tervezés és a GS/GLS szerződés megmarad.

Ellenőrzés: az eredeti 3.3.5 FrameXML GameTooltip_ShowCompareItem függvénnyel a kiadott 0.13.0 reprodukálja az automatikus átfedést, a javított forrás átmegy. A célzott teszt lefedi az Alt után megjelenő összehasonlítást Shift nélkül, három natív ablakot, eltérő UI scale-t, alsó képernyőszélt és clampinget, későbbi méretváltozást, Shift+Alt-ot, rögzített itemlinket, képernyőméret-váltást, stabil horgonyt és az Alt felengedését. Részletes aktuális eredmény: ALT-COMPARE-RESULTS.json. A korábbi native redraw/inspect/modifier elrendezési és teljes ökoszisztéma-regresszió is a kiadás része.

Telepítés: bezárt kliens mellett a ZIP ElvUI_GearLens mappájával frissítsd az azonos nevű Interface/AddOns mappát. A meglévő ElvUI/InspectData és személyes mentések maradhatnak. Élő kliensbe nem telepítettük; játékbeli renderpróba még szükséges, különösen az ElvUI automatikus összehasonlításával.
