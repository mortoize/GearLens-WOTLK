# Gemeinsame Daten und Speicher

InspectData liest Ausrüstung und Talente einmal durch die gemeinsame Warteschlange. GearLens verwendet den Snapshot, um ein Ergebnis zu berechnen, das an seinen Eingabe-Fingerabdruck und die Formelversion gebunden ist. Eine neue Momentaufnahme, ein relevanter Berufsbericht oder eine Modellversion können eine neue Berechnung erfordern. Das Nachschlagen einer Punktzahl ändert den Zeitstempel nicht.

Gilden-Snapshots und förderfähige Ergebnisse können in InspectData gespeichert werden. Die Daten eines Gruppengastes sind temporär, und die Daten eines angezeigten Außenseiters sind auf die aktuelle Ansicht beschränkt. GearLens unterhält keine zweite persistente Gildendatenbank. GRM kann die gespeicherte Partitur separat von der Notiz GS anzeigen. PlayerAlias kann den vorhandenen Score für neue Chat-Nachrichten lesen.

GearLens dekodiert Elementdaten on demand und arbeitet mit Bounded Caches. Beratung und Ranking sind Arbeitsdaten, keine gespeicherte Item-Historie. Die gepackte Speicherstatistik in /ec > InspectData misst die Archivnutzlast. Sie umfasst nicht den gesamten Speicher, der von dekodierten Datensätzen, Elementdaten oder Schnittstellenrahmen verwendet wird.
