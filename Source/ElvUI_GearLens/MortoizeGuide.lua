-- Generated help index. Body strings are in the optional documentation addon.
local L=_G["ElvUI_GearLens_DocumentationLocale"]
L.guide={order={"installation","start","talents","tooltips","shift","score","inspect","audit","loot","settings","architecture","native","legacy","trouble","comparison","caps","sources","localization"},locales={}}
L.guideDataAddon="ElvUI_GearLens_Documentation"
L.guideState="not-ready"
function L:EnsureGuide()
 if self.guideDataReady then self.guideState="ready";return true end
 if self.guideState=="loading"or self.guideState=="error"then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 self.guideState="loading"
 local ok,reason
 if LoadAddOn then
  local success,value,err=pcall(LoadAddOn,self.guideDataAddon)
  ok=success and value;reason=success and err or value
 end
 if ok and self.guideDataReady then self.guideState="ready";self.guideError=nil;return true end
 self.guideState="error";self.guideError=tostring(reason or"MISSING");return false
end
local function page(code,id,title)
 return setmetatable({title=title},{__index=function(t,key)
  if key~="text"then return end
  if not L:EnsureGuide()then
   return (L.TextID and L:TextID("HELP")or"Help")..": "..L.guideDataAddon.." ("..tostring(L.guideError or"combat")..")"
  end
  local selected=L.guideBodies[code]or{}
  local value=selected[id]or(L.guideBodies.enUS or{})[id]or""
  rawset(t,"text",value);return value
 end})
end
L.guide.locales["enUS"]={
 ["installation"]=page("enUS","installation","Installation and updates"),
 ["start"]=page("enUS","start","First steps"),
 ["talents"]=page("enUS","talents","Talents and glyphs"),
 ["tooltips"]=page("enUS","tooltips","Item tooltip and labels"),
 ["shift"]=page("enUS","shift","Shift and slot comparisons"),
 ["score"]=page("enUS","score","GearLensScore calculation"),
 ["inspect"]=page("enUS","inspect","Inspect and snapshot status"),
 ["audit"]=page("enUS","audit","Gear audit and advice"),
 ["loot"]=page("enUS","loot","Group upgrade list"),
 ["settings"]=page("enUS","settings","Settings and compatibility"),
 ["architecture"]=page("enUS","architecture","Shared data and memory"),
 ["native"]=page("enUS","native","Native item model"),
 ["legacy"]=page("enUS","legacy","Original GS and leveling"),
 ["trouble"]=page("enUS","trouble","Troubleshooting checklist"),
 ["comparison"]=page("enUS","comparison","Talent and glyph comparison"),
 ["caps"]=page("enUS","caps","Caps and locked plans"),
 ["sources"]=page("enUS","sources","Enchant acquisition filters"),
 ["localization"]=page("enUS","localization","Languages and the EC guide"),
}
L.guide.locales["huHU"]={
 ["installation"]=page("huHU","installation","Telepítés és frissítés"),
 ["start"]=page("huHU","start","Első lépések"),
 ["talents"]=page("huHU","talents","Talentek és glyphek"),
 ["tooltips"]=page("huHU","tooltips","Tárgytooltip és jelölések"),
 ["shift"]=page("huHU","shift","Shift és tárgycsere"),
 ["score"]=page("huHU","score","A GearLensScore számítása"),
 ["inspect"]=page("huHU","inspect","Inspect és adatállapot"),
 ["audit"]=page("huHU","audit","Gear-ellenőrzés és tanácsok"),
 ["loot"]=page("huHU","loot","Csoportos upgrade-lista"),
 ["settings"]=page("huHU","settings","Beállítások és kompatibilitás"),
 ["architecture"]=page("huHU","architecture","Közös adatok és memória"),
 ["native"]=page("huHU","native","Natív tárgymodell"),
 ["legacy"]=page("huHU","legacy","Eredeti GS és szintezés"),
 ["trouble"]=page("huHU","trouble","Hibaelhárítás"),
 ["comparison"]=page("huHU","comparison","Talent- és glyphösszevetés"),
 ["caps"]=page("huHU","caps","Capek és rögzített tervek"),
 ["sources"]=page("huHU","sources","Enchantok beszerzési szűrése"),
 ["localization"]=page("huHU","localization","Nyelvek és az EC súgó"),
}
L.guide.locales["deDE"]={
 ["installation"]=page("deDE","installation","Installation und Aktualisierungen"),
 ["start"]=page("deDE","start","Erste Schritte"),
 ["talents"]=page("deDE","talents","Talente und Glyphen"),
 ["tooltips"]=page("deDE","tooltips","Artikel-Tooltip und Labels"),
 ["shift"]=page("deDE","shift","Shift und Slot Vergleiche"),
 ["score"]=page("deDE","score","GearLensScore Berechnung"),
 ["inspect"]=page("deDE","inspect","Überprüfen und Snapshot-Status"),
 ["audit"]=page("deDE","audit","Prüfung der Fanggeräte und Beratung"),
 ["loot"]=page("deDE","loot","Gruppenupgradeliste"),
 ["settings"]=page("deDE","settings","Einstellungen und Kompatibilität"),
 ["architecture"]=page("deDE","architecture","Gemeinsame Daten und Speicher"),
 ["native"]=page("deDE","native","Native item model"),
 ["legacy"]=page("deDE","legacy","Original GS und Nivellierung"),
 ["trouble"]=page("deDE","trouble","Checkliste zur Fehlerbehebung"),
 ["comparison"]=page("deDE","comparison","Talent und Glyphenvergleich"),
 ["caps"]=page("deDE","caps","Deckel und verriegelte Pläne"),
 ["sources"]=page("deDE","sources","Verzaubernde Erfassungsfilter"),
 ["localization"]=page("deDE","localization","Sprachen und der EG-Leitfaden"),
}
L.guide.locales["frFR"]={
 ["installation"]=page("frFR","installation","Installation et mises à jour"),
 ["start"]=page("frFR","start","Premières étapes"),
 ["talents"]=page("frFR","talents","Talents et glyphes"),
 ["tooltips"]=page("frFR","tooltips","Article tooltip et étiquettes"),
 ["shift"]=page("frFR","shift","Comparaisons des postes et des créneaux"),
 ["score"]=page("frFR","score","Calcul de GearLensScore"),
 ["inspect"]=page("frFR","inspect","Inspecter et snapshot status"),
 ["audit"]=page("frFR","audit","Audit et conseils sur les équipements"),
 ["loot"]=page("frFR","loot","Liste des mises à jour de groupe"),
 ["settings"]=page("frFR","settings","Paramètres et compatibilité"),
 ["architecture"]=page("frFR","architecture","Données et mémoire partagées"),
 ["native"]=page("frFR","native","Modèle d'élément autochtone"),
 ["legacy"]=page("frFR","legacy","GS original et nivellement"),
 ["trouble"]=page("frFR","trouble","Liste de contrôle pour le dépannage"),
 ["comparison"]=page("frFR","comparison","Comparaison des talents et des glyphes"),
 ["caps"]=page("frFR","caps","Caps et plans verrouillés"),
 ["sources"]=page("frFR","sources","Filtres d'acquisition enchant"),
 ["localization"]=page("frFR","localization","Les langues et le guide de la CE"),
}
L.guide.locales["esES"]={
 ["installation"]=page("esES","installation","Instalación y actualizaciones"),
 ["start"]=page("esES","start","Primer paso"),
 ["talents"]=page("esES","talents","Talentos y glifos"),
 ["tooltips"]=page("esES","tooltips","Artículo de herramientas y etiquetas"),
 ["shift"]=page("esES","shift","Comparaciones de desplazamiento y ranura"),
 ["score"]=page("esES","score","Cálculo GearLensScore"),
 ["inspect"]=page("esES","inspect","Estado de inspección y instantáneas"),
 ["audit"]=page("esES","audit","Auditoría y asesoramiento en equipo"),
 ["loot"]=page("esES","loot","Lista de actualización del grupo"),
 ["settings"]=page("esES","settings","Ajustes y compatibilidad"),
 ["architecture"]=page("esES","architecture","Datos compartidos y memoria"),
 ["native"]=page("esES","native","Modelo de artículo nativo"),
 ["legacy"]=page("esES","legacy","GS original y nivelación"),
 ["trouble"]=page("esES","trouble","Lista de verificación para la solución de problemas"),
 ["comparison"]=page("esES","comparison","Comparación de talentos y glifos"),
 ["caps"]=page("esES","caps","Cápsulas y planes cerrados"),
 ["sources"]=page("esES","sources","Filtros de adquisición encantadores"),
 ["localization"]=page("esES","localization","Idiomas y guía de la CE"),
}
L.guide.locales["esMX"]={
 ["installation"]=page("esMX","installation","Instalación y actualizaciones"),
 ["start"]=page("esMX","start","Primer paso"),
 ["talents"]=page("esMX","talents","Talentos y glifos"),
 ["tooltips"]=page("esMX","tooltips","Artículo de herramientas y etiquetas"),
 ["shift"]=page("esMX","shift","Comparaciones de desplazamiento y ranura"),
 ["score"]=page("esMX","score","Cálculo GearLensScore"),
 ["inspect"]=page("esMX","inspect","Estado de inspección y instantáneas"),
 ["audit"]=page("esMX","audit","Auditoría y asesoramiento en equipo"),
 ["loot"]=page("esMX","loot","Lista de actualización del grupo"),
 ["settings"]=page("esMX","settings","Ajustes y compatibilidad"),
 ["architecture"]=page("esMX","architecture","Datos compartidos y memoria"),
 ["native"]=page("esMX","native","Modelo de artículo nativo"),
 ["legacy"]=page("esMX","legacy","GS original y nivelación"),
 ["trouble"]=page("esMX","trouble","Lista de verificación para la solución de problemas"),
 ["comparison"]=page("esMX","comparison","Comparación de talentos y glifos"),
 ["caps"]=page("esMX","caps","Cápsulas y planes cerrados"),
 ["sources"]=page("esMX","sources","Filtros de adquisición encantadores"),
 ["localization"]=page("esMX","localization","Idiomas y guía de la CE"),
}
L.guide.locales["ruRU"]={
 ["installation"]=page("ruRU","installation","Установка и обновления"),
 ["start"]=page("ruRU","start","Первые шаги"),
 ["talents"]=page("ruRU","talents","Таланты и глифы"),
 ["tooltips"]=page("ruRU","tooltips","Наконечник элемента и этикетки"),
 ["shift"]=page("ruRU","shift","Сравнение смещений и слотов"),
 ["score"]=page("ruRU","score","Расчет GearLensScore"),
 ["inspect"]=page("ruRU","inspect","Статус осмотра и снимка"),
 ["audit"]=page("ruRU","audit","Аудит и консультирование Gear"),
 ["loot"]=page("ruRU","loot","Список обновлений группы"),
 ["settings"]=page("ruRU","settings","Настройки и совместимость"),
 ["architecture"]=page("ruRU","architecture","Общие данные и память"),
 ["native"]=page("ruRU","native","Модель нативного элемента"),
 ["legacy"]=page("ruRU","legacy","Оригинал GS и выравнивание"),
 ["trouble"]=page("ruRU","trouble","Устранение неполадок контрольный список"),
 ["comparison"]=page("ruRU","comparison","Талант и сравнение глифов"),
 ["caps"]=page("ruRU","caps","Капс и запертые планы"),
 ["sources"]=page("ruRU","sources","Фильтры для приобретения Enchant"),
 ["localization"]=page("ruRU","localization","Языки и руководство ЕС"),
}
L.guide.locales["koKR"]={
 ["installation"]=page("koKR","installation","설치 및 업데이트"),
 ["start"]=page("koKR","start","첫 번째 단계"),
 ["talents"]=page("koKR","talents","재능과 글리프"),
 ["tooltips"]=page("koKR","tooltips","아이템 툴팁 및 라벨"),
 ["shift"]=page("koKR","shift","Shift 및 슬롯 비교"),
 ["score"]=page("koKR","score","GearLensScore 계산"),
 ["inspect"]=page("koKR","inspect","검사 및 스냅 샷 상태"),
 ["audit"]=page("koKR","audit","기어 감사 및 조언"),
 ["loot"]=page("koKR","loot","그룹 업그레이드 목록"),
 ["settings"]=page("koKR","settings","설정 및 호환성"),
 ["architecture"]=page("koKR","architecture","공유 데이터 및 메모리"),
 ["native"]=page("koKR","native","Native 아이템 모델"),
 ["legacy"]=page("koKR","legacy","본래 GS와 수평하게 하기"),
 ["trouble"]=page("koKR","trouble","문제 해결 체크리스트"),
 ["comparison"]=page("koKR","comparison","재능과 글리프 비교"),
 ["caps"]=page("koKR","caps","캡 및 고정 계획"),
 ["sources"]=page("koKR","sources","Enchant 취득 필터"),
 ["localization"]=page("koKR","localization","언어 및 EC 가이드"),
}
L.guide.locales["zhCN"]={
 ["installation"]=page("zhCN","installation","安装和更新"),
 ["start"]=page("zhCN","start","第一步"),
 ["talents"]=page("zhCN","talents","才华和格言"),
 ["tooltips"]=page("zhCN","tooltips","项目工具提示和标签"),
 ["shift"]=page("zhCN","shift","相位和相位比较"),
 ["score"]=page("zhCN","score","GearLensScore 计算"),
 ["inspect"]=page("zhCN","inspect","检查和快照状态"),
 ["audit"]=page("zhCN","audit","工具审计和咨询"),
 ["loot"]=page("zhCN","loot","组升级列表"),
 ["settings"]=page("zhCN","settings","设置和兼容性"),
 ["architecture"]=page("zhCN","architecture","共享数据和内存"),
 ["native"]=page("zhCN","native","原生项目模型"),
 ["legacy"]=page("zhCN","legacy","原样 GS 和平分情况"),
 ["trouble"]=page("zhCN","trouble","解决问题清单"),
 ["comparison"]=page("zhCN","comparison","人才和格言比较"),
 ["caps"]=page("zhCN","caps","盖子和锁上的计划"),
 ["sources"]=page("zhCN","sources","智能获取过滤器"),
 ["localization"]=page("zhCN","localization","语文和欧共体指南"),
}
L.guide.locales["zhTW"]={
 ["installation"]=page("zhTW","installation","安裝和更新"),
 ["start"]=page("zhTW","start","第一步"),
 ["talents"]=page("zhTW","talents","才華和格言"),
 ["tooltips"]=page("zhTW","tooltips","專案工具提示和標籤"),
 ["shift"]=page("zhTW","shift","相位和相位比較"),
 ["score"]=page("zhTW","score","GearLensScore 計算"),
 ["inspect"]=page("zhTW","inspect","檢查和快照狀態"),
 ["audit"]=page("zhTW","audit","工具審計和諮詢"),
 ["loot"]=page("zhTW","loot","組升級列表"),
 ["settings"]=page("zhTW","settings","設定和相容性"),
 ["architecture"]=page("zhTW","architecture","共享資料和記憶體"),
 ["native"]=page("zhTW","native","原生專案模型"),
 ["legacy"]=page("zhTW","legacy","原樣 GS 和平分情況"),
 ["trouble"]=page("zhTW","trouble","解決問題清單"),
 ["comparison"]=page("zhTW","comparison","人才和格言比較"),
 ["caps"]=page("zhTW","caps","蓋子和鎖上的計劃"),
 ["sources"]=page("zhTW","sources","智慧獲取過濾器"),
 ["localization"]=page("zhTW","localization","語文和歐共體指南"),
}
