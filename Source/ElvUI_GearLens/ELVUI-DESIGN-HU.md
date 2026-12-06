GearLens 0.17.1-beta1 · Név szerinti specfülek, arany aktív keret és kék kiválasztás; súgó tree navigációval; közös színek és ASCII irányjelölés. Részletek: SPEC-TABS-HU.md.

# GearLens 0.17.0-beta1 — beépített súgó és egységes ElvUI felület

A súgó az **/ec → GearLens → Súgó** oldalon olvasható. A **/glhelp** ugyanezt az oldalt választja ki; ismételt használata nem csukja be a már nyitott konfigurációt. Harc közben kért megnyitás a harc végéig vár. A GearLens nem hoz létre külön helpablakot, és más addon régi közös súgókezelőjét nem írja át.

Az olvasóoldalon együtt látszik a nyelv, a szöveges kereső, a rendezett fejezetválasztó és a teljes szöveg. Magyar és angol nyelven azonos a lefedettség. A keresés a fejezetcímeket és a tartalmat is vizsgálja; találat nélkül nem marad régi fejezetszöveg. A hosszú fejezeteket a natív ElvUI konfiguráció görgeti.

A kézikönyv a jelenlegi működést írja le: 144 talentkiosztás és forrásstátuszaik; sablon nélküli szerkesztés, preview és azonnali tanulás; Spec 1/2 és pet; rögzített talent/glyph cél, Major/Minor készletek és tényleges glyphcsere; capek, kapcsolt gem/enchant célterv és készültség; honoros és más PvP-valutás enchantok szűrése; inspect, pontszámok, tooltip, csoport és hibaelhárítás. A GearLens beállításai karakterhelyiek. A sablonleírások és a forrásellenőrzési korlátok megmaradnak.

Az ellenőrzőablak, a karakterválasztó, a talent/glyph szerkesztő, az import/export, a leírásszerkesztő, a glyphválasztó és a saját gombok közös UIStyle kezelést használnak. Az ablakok a natív Default ElvUI hátteret és keretet kapják; nincs külön kékes/félig átlátszó GearLens-paletta. A gombok és beviteli mezők a fork skinsegédjeivel készülnek. A feliratok az ElvUI FontTemplate útvonalán követik a profil fontját és stílusát, a kompakt méretkülönbségekkel; a már létrehozott feliratok fontmérete profilfrissítéskor is igazodik. A saját tooltipkártyák az ElvUI tooltipstílusát használják. Piros eltéréskeret, készültségszínek és a Mortoize névszínei továbbra is jelentést hordoznak.

A felhasználó kérésére az egységes ElvUI design és az ElvUI-ba épített súgó közös fejlesztési alapelv lett: a gyűjtemény AGENTS.md, Development/AGENTS.md és _Knowledge/STANDARDS.md dokumentumaiban rögzítve. Ez a kiadás a GearLens felületeit alakítja át; más addonokat és mentéseiket nem módosítja.

Offline ellenőrzés: 129 célzott Lua 5.1 vizsgálat az eredeti helyi ElvUI AceConfigRegistry-ElvUI validátorával, SetTemplate/FontTemplate és HandleButton/HandleEditBox függvénytesteivel. A korábbi külön help belépési pont a kiadott 0.16.2-ben reprodukálva. A teljes talent-, cap-, terv-, glyph-, popup- és ökoszisztéma-regresszió eredménye ELVUI-DESIGN-RESULTS.json. A widgetpróba nem a WoW renderelője vagy taintmotorja; élő klienspróba még szükséges.

Frissítéshez teljesen zárt kliens mellett cseréld az ElvUI_GearLens mappát. WTF/SavedVariables és a meglévő sablonok/céltervek megőrzendők. Ez a kiadás nem változtat a pontozási modellen, a 33 profilon, a capkeresésen vagy a mentéssémákon.
