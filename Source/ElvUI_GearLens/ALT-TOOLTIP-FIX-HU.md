# GearLens 0.12.5-beta1 · 2026-11-19

Az Alt-kártya megtartja a teljes előző nézetet, amíg elkészül az új specértékelés. Egyező tartalom és pozíció mellett a tooltip sorai és horgonya a helyükön maradnak. Az Alt felengedése azonnal elrejti a kártyát. Az egérgörgő a lapozható raidlistán aktív.

A 0.12.4-ben a Shift-összehasonlítás időzítője hamarabb futhatott, mint a számlálót beállító háttérfeladat. Ez okozta a Tooltip.lua 443. sorában az „attempt to compare nil with number” hibát. A számláló most a kérés létrejöttekor megkapja a kezdőértékét, az időzítő pedig minden frissítés után az aktuális kérés állapotát ellenőrzi.

Az előző ZIP-pel Lua 5.1-ben reprodukáltuk a hibát és a képkockák között eltűnő sorokat. Az új verzióval mindkét próba, az inspect regresszió és a teljes EcosystemAudit sikeres. Élő Warmane-próba még szükséges.
