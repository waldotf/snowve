> Umgesetzt für 8.5.3-B3.4: sechs Farbpaletten angewendet, Civ-DLL ohne Recorder ausgewählt; automatische Prüfungen bestanden. Die folgende Übersicht dokumentiert die vorherige Prüfung. Aktueller Status: RELEASE-3.4-VALIDATION.json.

# Vorschau für 8.5.3-B3.4

Stand: 29. Oktober 2026. Grundlage ist das lokale Native-Civs-PR1.6-Paket.
Dies ist die Regel- und Umfangsübersicht vor Übernahme, Push und Release.
Ein bestandener Daten-/Quellcodecheck ist kein vollständiger Spieltest.

## Umfang und Technik

- Alle zwölf eigenen Civs: Bingus, Atlantis, Qin, Triumvirat, Tikal, Paraguay,
  Olmeken, Oregon, R’lyeh, Pokémon, Walachei und Minecraft.
- Bedingte Gameplay-Regeln der Civs werden von der passenden DLL berechnet.
  Die entsprechenden alten Lua-Gameplay-Skripte sind bei vorhandenem Native-API
  abgeschaltet, damit Boni nicht doppelt angewendet werden.
- Nicht mehr benötigte Hilfsdefinitionen bleiben zur Wahrung der Datenbank-IDs
  reserviert. Neue Partien sind vorgesehen; alte Hilfszustände werden nicht
  automatisch aus bestehenden Spielständen migriert.
- Minecraft behält Lua für die Oberfläche. Auswahl und Belohnungen laufen über
  den synchronisierten Kalender-Auswahlkanal; Zustand wird gespeichert.
- Die vorgeschlagenen neuen Civ-Farben sind **nicht angewendet**.
- Québec ist unverändert. Sein Goldbonus ist durch diese Arbeit nicht behoben;
  die Dateien unter `tools/quebec/` bleiben ein Rechenprototyp.

## 1. Bingus

- Fähigkeit: +1 lokale Zufriedenheit für Flussstädte; normale lokale
  Zufriedenheitsgrenzen gelten.
- Bingus Worker ersetzt den Bautrupp: 44 statt 59 Grundproduktion, kein
  Goldunterhalt.
- Bingus Colosseum ersetzt das Kolosseum: 75 statt 100 Grundproduktion.
  Zusätzlich +2 Produktion und +1 Nahrung, solange kein Kornspeicher bzw.
  Kornspeicher-Klassengebäude in der Stadt steht.
- DLL statt Hilfsgebäude: Bedingung wird bei Bau, Verkauf und Eroberung anhand
  des tatsächlichen Stadtzustands ausgewertet.

## 2. Atlantis

- Interne Handelswege: +3 Nahrung in der Zielstadt und +1 Kultur.
- Flussfelder: +1 Gold erst nach Öffentlicher Verwaltung.
- Atlantean Cargo Ship ersetzt die Karawane und behält seinen einzigartigen
  Einheitentyp nach Ende eines Handelswegs; keine zusätzliche Einheit.
- River Guardian ersetzt den Speerkämpfer: +1 Bewegung, doppelte Bewegung in
  Sümpfen, Amphibisch und +20 % Kampfstärke auf Flussfeldern. Diese
  Beförderungen bleiben beim Aufrüsten erhalten.
- Flussgold, bedingter Kampfbonus und Rückgabe der Handelseinheit sind nativ.

## 3. Qin

- Verlust einer eigenen Einheit durch einen Gegner: einmal Kultur in Höhe
  ihrer XML-Grund-Nahkampfstärke. Aufrüsten, Auflösen und Verbrauch geben keine
  Verlustkultur.
- Cast Iron Forge ersetzt die Schmiede: Ingenieurwesen statt Metallguss,
  kein Eisen erforderlich; zusätzlich +20 % Produktion für Nahkampfeinheiten.
- Dort ausgebildete/gekaufte Nahkampfeinheiten erhalten Mass Produced:
  −10 % Kampfstärke, bleibt nach Aufrüstung erhalten.
- Nu Bing ersetzt den Kompositbogenschützen: Cover I und Ambush Formation I;
  bleiben bei Aufrüstung erhalten.
- Kulturvergabe in der DLL; Lua behält nur die optische Anzeige.

## 4. Erstes Triumvirat

- **Alle mit Gold gekauften Einheiten** kosten 20 % weniger, einschließlich
  Siedlern, Bautrupps und Karawanen.
- Mit Gold gekaufte Militäreinheiten erhalten +15 XP. Diese zusätzlichen
  Kauf-XP gelten nicht für reguläre Ausbildung oder Glaubenskauf.
- Stadt mit Garnison: +2 Gold.
- Legio Mercenaria ersetzt den Schwertkämpfer: Stärke 15, nur Goldkauf;
  baut Straßen und Forts. Siege geben Gold in Höhe der halben gegnerischen
  Kampfstärke.
- Cohors Vigilum ersetzt die Werkstatt: deren Effekte ohne Goldunterhalt,
  zusätzlich +1 Gold je zwei Einwohner.
- Rabatt, Kauf-XP und Garnisonsgold nativ, ohne Manipulation freier Politiken.

## 5. Tikal

- Dschungelfelder: +2 Produktion, auch mit Plantage oder Handelsposten.
- K’uh Nah ersetzt den Schrein: zusätzlich je +1 Glauben und Kultur auf
  bewirtschafteten Dschungelfeldern.
- Ajaw ersetzt den Großen General, wird wie dieser verdient und behält dessen
  Unterstützungsbonus. Reichweite 2, Logistics und March; gegnerische Verluste
  geben Kultur entsprechend ihrer Kampfstärke.
- Fernkampfstärke nach Ära: **12 / 19 / 25 / 32 / 43 / 75 / 120 / 200**.
- Grund-Nahkampfstärke: zunächst 8; Mittelalter 16, Renaissance 21,
  Industrie 28, Moderne und danach 50. Diese bestehende Ära-Skalierung ist
  bereits eine DLL-/XML-Funktion.
- Als Kampfeinheit kann er kein Feld mit einer anderen Militäreinheit teilen.
- Fernkampfskalierung nativ statt prozentualer Lua-Ära-Beförderungen.

## 6. Paraguay

- Feindliche Landeinheiten zahlen in paraguayischem Gebiet je Schritt
  +1 Bewegung. Eigene Landeinheiten zahlen in feindlichem Gebiet +50 % der
  nativen Schrittkosten. Nur zwischen Kriegsgegnern; keine Wasserbewegung.
- Zuschläge dürfen nicht mehr als die verbleibende Bewegung verbrauchen.
- Mbareté ersetzt den Lancier: Stärke 23, Grundkosten 190, +20 % Kampfstärke
  im freundlichen Gebiet; dieser Bonus geht bei Aufrüstung verloren.
- Red de Estancias ersetzt den Stall: zusätzlich +1 Nahrung/+1 Produktion
  für Pferde, Schafe, Rinder und Mais. Mit Stall-Grunderträgen ergibt das
  +1 Nahrung/+2 Produktion für Pferde/Schafe/Rinder und +2 Nahrung/+1
  Produktion für Mais.
- Bewegungszuschläge in beiden nativen Bewegungskostenpfaden. Straßen,
  Eisenbahn, Flussübergänge, ZOC und Routenvorschau benötigen Spielgegenproben.

## 7. Olmeken

- Raptor Scout, Triceratops Pikeman und Rex Rider sind Dinosaurier und erhalten
  im eigenen Gebiet +1 Bewegung. Ihre Kampfstärke wächst nicht mit der Ära.
- Raptor Scout: Stärke 7, Grundkosten 32; nicht aufrüstbar.
- Triceratops Pikeman: Stärke 16, Grundkosten 120, Bonus gegen Berittene,
  Cover I; bis Schießkunst ausbildbar. Aufrüstung zum Lancier.
- Rex Rider: Stärke 26, Grundkosten 200, benötigt Pferde; Terror senkt die
  Kampfstärke benachbarter feindlicher Landeinheiten um 10 %. Bis Verbrennung
  ausbildbar; Aufrüstung zur Kavallerie.
- Beförderungskette: Pack Hunter → Thick Hide → Apex Predator.
  - Pack Hunter: +25 % Flankenbonus und +10 % Angriffsstärke neben einem
    weiteren eigenen Dinosaurier.
  - Thick Hide: +25 % Verteidigung gegen Fernkampf, +10 % im offenen Gelände.
  - Apex Predator: +20 % gegen verwundete Gegner, 15 Heilung pro besiegter Einheit.
- Obsidian Altar ersetzt den Schrein: +1 Glauben/+1 Kultur, kein Goldunterhalt;
  dort ausgebildete/gekaufte Dinosaurier beginnen mit Pack Hunter.
- Nach Aufrüstung aus der Dinosaurierklasse: kein Heimat-Bewegungsbonus und
  keine neuen Dinosaurierbeförderungen. Bereits erworbene bleiben erhalten;
  Cover I des Triceratops bleibt, Terror des Rex geht verloren.
- Bewegung, Nachbarschaftsbonus und Auswahl der Beförderungskette nativ.

## 8. Oregon

- Siedler: +1 Bewegung, insgesamt 3.
- Straßen- und Eisenbahnunterhalt: −50 %.
- Wagon Train ersetzt die Karawane: Grundkosten 80, +25 % Produktion für diese
  Einheit. Nach Ende der Route kommt wieder ein Wagon Train zurück.
- Frontier Post: ab Fallenstellen, +1 Nahrung/+1 Produktion und +1 Gold je
  benachbartem Frontier Post. Flaches Grasland, Ebene, Wüste oder Tundra,
  ohne Ressourcen; Wald, Dschungel und Sumpf werden dafür entfernt.
- Siedlerbewegung und zurückkehrender Einheitentyp nativ.

## 9. R’lyeh

- Heilige Stätten: zusätzlich +1 Nahrung/+1 Produktion. Propheten errichten die
  eigene R’lyeh Holy Site; sie zählt für Glaubenssätze/Politiken als heilige Stätte.
- Blood Shrine ersetzt den Schrein: zusätzlich +1 Wissenschaft je drei
  Einwohner, maximal +2 ab sechs Einwohnern; Stadtmodifikatoren gelten.
- Temple of the Nameless City ersetzt den Tempel: +3 Glauben und Schrein als
  Voraussetzung; bewirtschaftete heilige Stätten zusätzlich +2 Glauben,
  +1 Gold und +1 Kultur.
- Shoggoth ersetzt den Langschwertkämpfer: Stärke 21, Grundkosten 150, kein
  Eisen. Baut Straßen, Forts, Minen und Steinbrüche; Straßenreparatur möglich.
- Amorphous: +25 % gegen Nahkampf-, Schießpulver- und berittene Einheiten;
  Cover I/II gesperrt. Bei Umwandlung werden vorhandene Cover-Beförderungen
  entfernt und die entsprechenden Auswahllevel zurückgegeben.
- Eldritch Terror: −10 % für benachbarte feindliche Landeinheiten, nicht mit
  Haka/Terror stapelbar. Absorption: 10 Heilung je besiegter Einheit.
- Aufrüstung zum Musketier behält diese drei Beförderungen und die Cover-Sperre,
  nicht die Baufähigkeit. Wissenschaft und Beförderungsregeln nativ.

## 10. Pokémon

- Evolution: Aufrüsten kostet 33 % weniger Gold. Der native Rabatt bleibt bei
  Hauptstadtwechsel bestehen und beachtet die allgemeine Rabattgrenze.
- Pikachu ersetzt den Armbrustschützen: Quick Jolt (+1 Bewegung), Super
  Effective (+5 % gegen Nahkampfeinheiten), Not Very Effective (−5 % beim
  Angriff auf Städte).
- Pokémon Gym ersetzt das Kolosseum: einmal pro Stadt eine zufällige Einheit
  aus Nahkampf, Fernkampf oder Belagerung. Pro Kategorie wird die verfügbare
  Einheit mit den höchsten Produktionskosten ermittelt; strategische
  Ressourcen werden für diese Verfügbarkeit ignoriert. Leere Kategorien entfallen.
- Abreißen, Wiederbauen oder Erobern erzeugen keine zweite Gym-Belohnung.
- Rabatt und Belohnung nativ; bestehende gespeicherte Einmal-Markierung bleibt.

## 11. Walachei / Dracula

- Nahkampf- und Schießpulvereinheiten plündern ohne Bewegungskosten.
- Pro eigenem geplündertem Feld im Stadtradius: jede Runde −1 zusätzliche
  Widerstands-/Niederbrenn-Runde, +2 Produktion für die gerade ausgebildete
  Einheit und +2 XP für dort ausgebildete/gekaufte Kampfeinheiten.
- Verbesserung und Straße auf demselben Feld zählen zusammen nur einmal.
  Niederbrennen bleibt bis zur regulären Stadtzerstörung mindestens bei 1.
- Viteaz ersetzt den Ritter: Stärke 20, Bewegung 4, Grundkosten 150, Pferde;
  ignoriert ZOC und hat +25 % gegen befestigte Einheiten. Beide Beförderungen
  bleiben beim Aufrüsten erhalten.
- Das **Stadtgebäude** Befestigte Kirche ist entfernt. Normaler Tempel;
  keine kostenlosen Stadtmauern.
- **Fortified Church ist jetzt die Feldverbesserung**:
  - Originales Oppidum-Modell: drei Varianten, Bau- und Plünderungszustand.
  - JFDs Name und Kirchen-Portrait; eigene Strategieansicht.
  - Bau durch Bautrupps ab Bauwesen, Bauzeit-Datenwert 800.
  - +20 % Verteidigung und 10 Schaden für angrenzende Kriegsgegner.
  - +1 Produktion; ab Gilden +1 Gold, ab Ritterlichkeit +1 Kultur;
    ab Chemie noch +1 Produktion, also insgesamt +2.
  - Erschließt Ressourcen auf dem Feld; keine zusätzlichen Minen-/Plantagen-
    oder anderen Ressourcenverbesserungs-Erträge. 48 bestehende
    Landressourcen-Verknüpfungen, normale Ressourcen-Technologien gelten.
  - **Keine zwei dürfen direkt aneinandergrenzen**, auch nicht auf Ressourcen.
  - Eigenes **Teamgebiet**, auch flaches Land/Hügel und Ressourcenfelder.
    Keine Freigabe für neutrales oder fremdes Teamgebiet.
  - Wald, Dschungel und Sumpf bleiben. Geplündert bleibt sie bestehen,
    verliert ihre Wirkung bis zur Reparatur und zählt für die Fähigkeit.
- Weder Obște noch European Fort 5 sind Teil der aktuellen Darstellung.

## 12. Minecraft

- Creative Mode: eine unmittelbare Belohnung für die ursprüngliche Hauptstadt:
  +2 Nahrung, +2 Produktion, +10 Gold, +2 Kultur, +5 Glauben,
  +10 Golden-Age-Punkte, +1 Ingenieurpunkt, ein Feld oder eine Landeinheit.
- Einheit: schwächste passende Landeinheit der zuletzt erforschten Technologie,
  die eine solche Einheit freischaltet. Keine zufällige stärkere Einheit.
- Neun verschiedene Optionen pro Zyklus; jede einmal, Einheit zuletzt.
  Nach Abschluss: die sechs Ertragsboni jeweils +5, Ingenieurpunkte +2;
  Feldoption bleibt ein Feld.
- Nur bei Kontrolle der ursprünglichen Hauptstadt. KI wählt zufällig unter den
  erlaubten Optionen. Bei erzwungenem Rundenende geht die erste verpasste
  Belohnung verloren; bei erneut verpasster Wahl greift die Zufallsauswahl.
- Kalenderablauf mit eigenem Minecraft-Symbol, Auswahl und OK; eine ausstehende
  Wahl blockiert reguläres Rundenende. Normale Maya-Auswahl bleibt getrennt.
- Steve ersetzt den Bautrupp: Grundkosten 63 statt 59. Einmal eine passende
  Ressourcenverbesserung sofort auf einem eigenen Feld errichten; danach
  normaler Bautrupp. Geschenk/Eroberung entzieht die Sonderladung.
- Steve kann in eigener Stadt mit Crafting Table für exakt 10 Produktion
  verbraucht werden, unabhängig von der Spielgeschwindigkeit.
- Creeper ersetzt das Katapult: Tod verursacht 10 Schaden an Gegnern auf dem
  eigenen oder benachbarten Feld; Beförderung bleibt bei Aufrüstung erhalten.
- Crafting Table ersetzt die Werkstatt und ermöglicht Steves Verbrauch.
- Die bekannte ungültige Einheiten-Portrait-Abfrage beim Rundenwechsel ist
  aus dem Benachrichtigungspfad entfernt. Nutzer meldete einen laufenden
  Minecraft-Test zurück; das ersetzt keine vollständige Testmatrix.

## Zusätzliche Änderungen aus den zusammengeführten Civ-Branches

Der Unterschied zum aktiven Branch betrifft nicht ausschließlich Civ-Dateien:

- Drafter: zwei oder drei Civs pro Spieler auswählbar.
- Gedraftete Paare bleiben bei Slotänderungen, Beitritt und erneutem Anzeigen
  der Lobby erhalten; Neuwürfeln verändert das betreffende Paar.
- Dazu passende Lobby-/Drafter-Dateien und Notizen sind im Testpaket enthalten.
- Die Branch-Zusammenführung enthält außerdem Änderungen an den
  Veröffentlichungswerkzeugen. Diese sind vor 3.4 mit dem vorgesehenen
  Release-Branch abzugleichen, statt ältere Skriptstände zu übernehmen.

## Erneut ausgeführte Prüfungen

- Native Minecraft-Zustands-/Zyklus-/Pakettests bestanden, einschließlich
  45.000 Paket-Rundläufen.
- Staged-Lua-Tests und Kalender-UI-Tests bestanden: Spielregeln-Gates,
  Minecraft-/Maya-Trennung, Auswahl/OK, Bestätigung und Timerbilanz.
- Beide großen XML-Dateien wohlgeformt und ohne verschachtelte Row-Elemente.
- Paketprüfung bestanden: DLL-Hash, x86/PE32 und Exporte, Quellen-/Asset-Hashes,
  Versionsanzeigen, Civ-Gates, Ressourcenverknüpfungen und Nachbarschaftssperre.
- Noch ausstehend: vollständige Spielgegenproben der zwölf Civs,
  neue 3D-Darstellung und Ressourcenerschließung, menschlicher Multiplayer,
  Speichern/Laden und Wiedereinstieg mit dem finalen gemeinsamen DLL-Stand.

## Repo, Recorder und Veröffentlichung

- Tatsächlicher Remote: `origin`, GitLab-Projekt
  `FevziVila/snowve-bingusslopification`.
- Aktiver Branch: `skirm-replay-archive`; Civ-Gesamtstand derzeit isoliert unter
  `local/mod-source` und `local/release/Malros-Native-Civs-PR1.6`.
- Es gibt separat `feature/skirmish-local-recorder`. Dessen Commit `ed3c0be7`
  dokumentiert bereits einen kombinierten Native-Civs-PR1.2/Recorder-Build.
  Recorder-Dokumentation: kombiniert gebaut und installiert, erfolgreicher
  Spieltest noch nicht dokumentiert.
- Unsere PR1.3–PR1.6 ergänzen Daten/UI/Grafiken; sie verwenden weiterhin die
  Native-Civs-PR1.2-DLL. Für 3.4 muss ausdrücklich der endgültige gemeinsame
  DLL-Stand ausgewählt und geprüft werden, damit Recorder-Arbeit erhalten bleibt.
- Geplanter Release-Tag: **8.5.3-B3.4**. Versionsanzeigen und CHANGELOG werden
  gemeinsam angehoben. Annotierte Tag-Nachricht nennt Änderungen und Teststatus.
- Ein Tag-Push löst laut Installer-/CI-Workflow die Veröffentlichung aus.
  In diesem Übersichtsschritt wurde nichts gepusht oder veröffentlicht.

## Vor der Veröffentlichung zu beachten

1. Aktuelle Civ-Farben bleiben ohne weitere Auswahl unverändert; der frühere
   Farbvorschlag gehört nicht automatisch zum Release.
2. Gemeinsamer DLL-Stand mit der Recorder-Session und dessen Teststatus.
3. Die Release-Notizen benennen den tatsächlichen Teststatus ausdrücklich.
   Automatische Prüfungen decken die Laufzeittests nicht ab. Fehlende Spieltests
   bleiben als ausstehend ausgewiesen.

Nächste Schritte nach dieser Übersicht: Regeln systematisch gegen Daten und
DLL-Pfade prüfen, Abweichungen samt Texten korrigieren, vollständigen Stand in
einen geeigneten Release-Branch übernehmen, Version/Changelog auf B3.4 setzen,
Release-Paket prüfen und anschließend Commit/Branch/annotierten Tag pushen.
