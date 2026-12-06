# GearLens 0.18.0-beta2 — natív láthatósági hotfix

A felhasználó 2026-11-29-i klienshibája a 0.18.0-beta1 minimapgomb jobb kattintására jelentkezett: `TalentPanel.lua:369: attempt to call method 'SetShown' (a nil value)`. A kiadott ZIP változatlan paneljével, nem létező SetShown metódus mellett ugyanez a sor és hívási lánc reprodukálható.

A saját talentpanel mind a hét SetShown-hívása helyi, kizárólag natív Show/Hide metódusokra épülő láthatóságkezelést kapott. Érintett: sablonlista, talentcsomópontok, összevetés két vezérlője, glyphválasztó sorai, karakter/pet glyphgombjai és az import/export műveletgombja. Nem került új metódus a frame-prototípusra vagy globális API-ba.

A korábbi két tesztfixture tévesen biztosította a SetShown metódust; ez elfedte a valódi klienskorlátot. Mindkét pótlás megszűnt. Az új regresszió metódus nélkül vizsgálja a jobb kattintásos nyitást/bezárást, mind a tíz classt, az üres sorok/csomópontok rejtését, az összevetést, a glyphlapozást, az import/export és a pet/karakter váltást. A régi, ettől független történeti hibák tesztjei nem kapnak hamis frame API-t: a létrehozási hibát közvetlenül vizsgálják, illetve az archivált Shift-click/pet esetnél csak a régi láthatósági kódot alakítják át elkülönített VM-ben. Az új beta1 hibareprodukció változatlan archivált forrást futtat.

Az új ellenőrzés `Development/FRAME_VISIBILITY_RESULTS.json`, a kiadás összesítése `UI-SIDEKICK-RESULTS.json`. A runtime-ban a TalentPanelen és a verzión kívül semmi nem változott a beta1-hez képest. A Sidekick, ikon, fókuszjelzés, mentések, pontozás és protokoll megmaradt.

A javítás offline Lua 5.1-ben ellenőrzött. Az eredeti hiba élő kliensből származik, a javítás utáni játékbeli nyitást/renderelést nem igazolja offline teszt. Frissítéshez zárd be a klienst, cseréld az ElvUI_GearLens addonmappát a beta2 csomag tartalmára, és tartsd meg a WTF/SavedVariables fájlokat. Élő telepítés vagy WTF-módosítás nem történt.
