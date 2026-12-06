# GearLens 0.15.2-beta1 — enchant megerősítés javítása

A jelentett hiba: a Blizzard enchant megerősítőablaka az `EndRefund()` védett hívásánál GearLens eredetű taint miatt megállt.

A talentpanel inicializálása a már létező `StaticPopupDialogs` táblát visszaírta ugyanabba a Blizzard globális változóba. Erre nincs szükség, és a közös globális hivatkozás szennyezése más megerősítéseket is érinthet. A javítás a meglévő táblához kizárólag a három saját `GEARLENS_*` bejegyzést adja hozzá, a globális változót nem írja.

## Frissítés

Zárt kliens mellett cseréld le az `Interface/AddOns/ElvUI_GearLens` mappát az új ZIP tartalmára, majd indítsd újra a játékot. Korábbi taintet a forrásfájl cseréje önmagában nem töröl az éppen futó Lua környezetből. A mentett beállítások, talentosablonok és gem/enchant céltervek megmaradnak; WTF/SavedVariables törlése nem szükséges.

## Ellenőrzés

A Lua 5.1 regresszió a tényleges TOC-ból betöltött addonon figyeli a globális írásokat. A kiadott 0.15.1 panellel kimutatja a hibás visszaírást; a javított panellel nulla ilyen írást mér. Az öt natív popup nevén létrehozott sentinel bejegyzés és callback érintetlenségét ellenőrzi, a három saját megerősítés regisztrációját és az inicializálás ismételhetőségét. A talent/glyph regresszió külön ellenőrzi a saját megerősítések működését.

Ez nem a WoW C oldali taint rendszerének futtatása. Az új csomaggal élőben ellenőrizendő: visszaváltható tárgy enchantolása és az EndRefund megerősítés elfogadása, meglévő enchant cseréje, valamint ugyanezek talent/glyph panel használata után. A gépi eredmények a `POPUP-TAINT-RESULTS.json` fájlban vannak.

Elsődleges kliensforrás: [eredeti 3.3.5 StaticPopup.lua](https://github.com/tekkub/wow-ui-source/blob/3.3.5/FrameXML/StaticPopup.lua), a registry létrehozása és a natív EndRefund/ReplaceEnchant callbackek.
