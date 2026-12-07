# Überprüfen und Snapshot-Status

In Inspect verwendet GearLens die Klasse, Ausrüstung und aktiven Talente des anderen Charakters. Ein Treffsicherheit-Jäger wird als MM bewertet, sobald diese Spezifikation bekannt ist. Während Talente geladen werden, können nutzbare Profile der Klasse des Ziels Schätzungen basierend auf verfügbarer Ausrüstung und Referenztalenten anzeigen. Persönliche Cap-basierte Edelsteinberatung wartet auf validierten Kontext.

U bedeutet einen validierten Snapshot aus dieser Sitzung, C bedeutet einen zwischengespeicherten Snapshot mit seinem ursprünglichen Zeitstempel und M bedeutet keinen verwendbaren Snapshot. U beschreibt den Zeitpunkt der Inspektion. Ein Charakter kann danach den Gang wechseln. Ein zwischengespeichertes Ergebnis wird nicht aktuell, nur weil sich ein Tooltip öffnet.

InspectData besitzt die Anforderungswarteschlange. Manual Inspect hat Priorität. Ein sichtbarer Player-Tooltip kann den angezeigten Charakter anfordern, wenn er berechtigt ist. Reichweite, Kampf, nicht verfügbare Item-Daten und unvollständige Talente können das Ergebnis verzögern. Lassen Sie den nativen Inspect abschließen, bevor Sie die neue Punktzahl überprüfen.
