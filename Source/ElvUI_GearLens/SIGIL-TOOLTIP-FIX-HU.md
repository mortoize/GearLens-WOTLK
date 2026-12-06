# GearLens 0.12.2-beta1 — sigil pontozás és tooltip gyorsítás

## Sigil of Insolence: miért maradt nulla?
Két hiba találkozott: a tisztán equip/proc hatás nem kapott numerikus átlagértéket, és a tank gem/item előkészítő ág közvetlenül TankMetrics.value-t használt a hatásokat is kezelő Utility helyett. Így a hozzáadott procút sem juthatott el a tank itempontjáig. A tank ág most a közös Utilityt hívja, miközben a bosskrit-kockázat külön prioritás marad.

A RelicEffects.lua a natív Rune Strike→dodge szövegből és összegből épít effektet. Nincs item-ID felszerelés-/pontkatalógus. Az Insolence-mechanika 80% procchance, 10s belső cooldown, 20s frissülő buff; a dodge összege a kliens tooltipjéből jön. A kapcsolódó garantált 5s Rune Strike-dodge és 15s/5-stack dodge-mechanika is numerikus útba kerül. Elsődleges forrás: https://github.com/wowsims/wotlk/blob/master/sim/deathknight/items.go (Insolence, Deflection, Bone Gryphon mechanikák). A modern on-use shared-CD változásokat nem importáltuk.

A számítás analitikus referencia, nem rotációszimuláció. A Rune Strike lehetőségi rátáját a tank dodge+parry értéke és 2s referencia boss melee intervallum adja, a fegyver ütési sebessége korlátozza. Saját karakteren a natív UnitAttackSpeed pillanatképe, inspectnél a fegyver tooltipsebessége használható; ha nincs fegyversebesség, dokumentált 3.5s referencia szolgál. A modellparaméter rátája explicit c.runeStrikeRate-tal is megadható tesztben; ezt nem állítjuk a szerverről megfigyelt uptime-nak.

Legyen λ = chance × jogosult cast/s, I az ICD, D a buffidő. A frissülő aura becsült uptime-ja D≤I mellett D/(I+1/λ); D>I mellett [I+(1-exp(-λ(D-I)))/λ]/[I+1/λ]. Ez nem a hibás D/I=100% rövidítés. A változatlan trigger-ráta gyenge kulcsú, a statpillanatkép életéhez kötött cache-t használ, nem kerül guildadatbázisba. A garantált, frissülő stacknél q=exp(-rate×D), r=1-q; P(0)=q, P(k)=q×r^k k<N esetén, P(N)=r^N. Az egyes dodgeállapotok külön kapnak diminishing-returnes tankértékelést, utána súlyozzuk őket.

A külön számpéldában 0.2 Rune Strike/s mellett az Insolence uptime 0.9223474931, Stat hozzájárulása 10.37613817. Ez fejlesztési outfit, nem a felhasználó élő pontja. Egy másik teljes BDK-felszereléses összehasonlításban a 0.12.1 eredeti ZIP 0 pontja 6.23564954-re változik: látszik, hogy nem tárolt fix sigilpontot írunk ki. Az item-GLS pozitivitása is ellenőrzött. Az átlagos referencia miatt a közös metrika estimated/partial meta megmarad, a bemeneti szignatúra native4:effects2:. GS és GRM történet nem törlődik.

## Miért volt lassú az itemtooltip?
Egy viselt késői slot kérése szinkron végigszámolhatta az előtte lévő slotok teljes gem/enchant tervét. A közös optimalizáló ezt több enchantszorzatban, túl sok gyengébb, de más szintű gemjelölttel végezte, a tooltip megnyitási eseményében. A socket nélküli tárgyaknál is felépült a drága gemválaszték.

Javítások:
- A natív tooltip megjelenése nem várja meg a teljes outfit keresését. A számolt sorok rövid coroutine munkaszeletekben, 2ms célkerettel készülnek; ez kooperatív keret, egy natív API/GC szakasz túllépheti.
- A pontszámsor és a gemajánlás külön feladat. A kért slot kész eredménye azonnal publikálható, nem kell megvárni minden további slotot. A látható tooltip feladata elsőbbséget élvez a háttérkereséssel szemben.
- Egy kontextushoz egy gemterv-feladat tartozik; a panel/tooltip/összesítő nem indít párhuzamosan több, ugyanazt a projekciót módosító keresést. A panel a már meglévő kontextust használja újra.
- Legfeljebb 16 függő renderfeladat és 64 legális profilpalette. A rejtett, más tárgyra váltott vagy korábbi kontextushoz tartozó feladat nem publikálhat régi eredményt. A megjelenített valódi nyers adatokat nem cseréljük kitalált gyors pontszámra.
- A socket nélküli sigil nem indít teljes gemkeresést; a megtartandó érvényes tankruneforge rövid ágon kap OK-t. A gemválaszték felépítése a no-socket visszatérés után történik.
- A profil/szint/szakma alapján már legális jelöltek között új Pareto-szűrés távolítja el a gyengébb alacsony szintű gemeket, megőrizve a capérzékeny hibrideket és JC/unique korlátokat. Hasonlóan csak valóban dominált enchant-rangot szűrünk ki, a viselt választást és minden statcserét megtartva.

Hideg Lua 5.1 UI/API-mock mérések, azonos szintetikus teljes BDK outfit mellett:
- 0.12.1 fegyvermouseover: kb. 1470ms blokkoló esemény; javítva kb. 0.05ms esemény, a következő worker képkockában kész pontsorok, a mért tick kb. 0.8ms.
- Többsocketes chest: kb. 573ms blokkoló esemény helyett kb. 0.06ms esemény; pontsor a 9. munkaképkockában, a kért gemterv később frissül. Ebben a hideg tesztben a kért terv teljes munkája 150 tick/309ms CPU-idő; nem ígérjük, hogy a teljes keresés egy képkockában kész. A mért leghosszabb tick kb. 2.34ms.

Ez nem élő WoW FPS-mérés. A nyers tooltip azonnal látható; első elemzéskor a kiegészítő pont-/gemeredmény röviden később érkezhet. Újramegnyitáskor a kész cache-t használja. A memória- és cache-korlátok a forrásban explicit módon határoltak.

## Karaktertooltip igazítása
A külön GS/GLS sorok után hiányzott a natív újratördelés. A már látható unittooltip egy védett Show/layout frissítést kap, végig aktív rekurzióőrrel. Rejtett tooltipet nem nyit vissza. Ez az új sorok magasságát is beleszámíttatja a klienssel. A korábbi standalone/Enhanced több soros címke megmarad.

## Ellenőrzés és telepítés
A sigil, a renewal-képlet, a három Rune Strike-dodge változat, a valódi aszinkron ág terhelése, a stale/hidden tooltip és a biztonságos unit reflow külön regresszió. A hibridgem és a független közös gem/enchant-oracle továbbra is sikeres. Az aktuális mérésfájlok a SIGIL-TOOLTIP-RESULTS.json jelentésben szerepelnek. Élő kliensben nem telepítettük és nem rendereltük.

Bezárt kliens mellett írd felül a ZIP ElvUI_GearLens mappájával az Interface/AddOns alatti azonos mappát. InspectData 0.4.6-RC1 maradhat. Személyes mentést ne törölj. Első próba: BDK Sigil of Insolence, egy 2–3 socketes viselt tárgy és egy játékos karaktertooltipje.
