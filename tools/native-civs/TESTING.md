# Native Civs PR1.6 - Testversion

Neu: Die Feldverbesserung erschließt Landressourcen, ohne Erträge einer Mine, Plantage oder anderer Ressourcenverbesserungen zu übernehmen. Zwei dürfen weiterhin nicht direkt nebeneinander stehen. Ressourcenfreischaltung, Plünderung und Reparatur im Spiel prüfen.

Version: **8.5.3-B3.3-NativeCivs-PR1.6**. Enthält alle zwölf eigenen Civs.
Die Befestigte Kirche wurde als Sondergebäude der Walachei entfernt. Dracula
baut den normalen Tempel und bekommt dadurch keine kostenlosen Stadtmauern.
Die **Fortified Church** ist eine eigene Feldverbesserung mit neuem 3D-Modell,
Kirchen-Portrait, Bauaktion und Strategieansicht. Sie gibt zunächst +1 Produktion, ab Gilden zusätzlich +1
Gold, ab Ritterlichkeit +1 Kultur und ab Chemie noch einmal +1 Produktion.
Die Civ-Farben wurden nicht geändert. Der bisherige Verteidigungsbonus von 20%
und 10 Schaden an benachbarten Kriegsgegnern bleiben erhalten.
Creative Mode verwendet jetzt den nativen Kalender-Auswahlablauf: eigene große
Minecraft-Benachrichtigung, Auswahl eines Bonus, Bestätigung mit OK und Sperre
des Rundenendes bis zur Wahl. Titel, Symbol und Belohnungen gehören zu Minecraft.
PR1 hatte einen Minecraft-Absturz beim Rundenwechsel: Eine Kennzahl wurde als
Einheiten-ID an eine Große-Persönlichkeit-Benachrichtigung übergeben.
PR1.1 verwendet eine allgemeine Benachrichtigung ohne Einheitenporträt.
Die DLL wurde kompiliert. Gameplay, Darstellung und Multiplayer sind noch
nicht im Spiel geprüft. Quebec wurde nicht verändert.

## Installation für den Test

1. Civ V beenden. Das bisherige Modpack aus `Assets/DLC` in einen separaten
   Sicherungsordner außerhalb von `Assets/DLC` verschieben.
2. Den vollständigen Ordner `Malros-Native-Civs-PR1.6` aus der ZIP nach
   `Assets/DLC` kopieren. Nicht mit dem bisherigen Paket mischen: Paketkennung
   und Dateinamen sind dieselben. Die Installation erfolgt hier nicht automatisch.
3. Den Spielcache wie bei einem normalen Modpack-Wechsel leeren und Civ V starten.
   Hauptmenü und Lobby müssen `NativeCivs-PR1.6` anzeigen. Bei einer Meldung
   über eine falsche DLL abbrechen und die Installation prüfen.
4. **Eine neue Partie beginnen.** Alte Saves mit bisherigen Hilfsgebäuden,
   Gratispolitiken, Bewegungs- oder Ära-Beförderungen werden nicht migriert.
5. Im Multiplayer müssen alle Clients dieses vollständige, identische Paket
   verwenden. Zuerst Einzelspieler, danach ein neuer Test mit zwei Clients.

## Prüfungen je Civ

| Civ | Erwartung und Gegenprobe |
| --- | --- |
| Paraguay | Feindliche Landeinheit auf eigenem Land: +1 Bewegung je Schritt. Eigene Einheiten in Feindesland: +50% der nativen Schrittkosten. Vorschau und tatsächliche Route vergleichen, auch Straße, Eisenbahn, Brücke, ZOC und beide Paraguay-Spieler. Frieden und Wasserbewegung ohne Zuschlag. |
| Bingus | Flussstadt erhält +1 lokale Zufriedenheit, unter der normalen Bevölkerungsgrenze. Kolosseum ohne Kornspeicher: +2 Produktion/+1 Nahrung; Kornspeicher bauen und verkaufen. Eroberung prüfen. |
| Atlantis | Flussgold erst nach Öffentlicher Verwaltung. River Guardian: +20% auf Flussfeldern, auch nach Upgrade; abseits kein Bonus. Handelsroute beenden/erneuern: einzigartiger Karawanentyp bleibt erhalten, keine zusätzliche Einheit. |
| Triumvirat | Goldkauf von Militär, Siedler und Bautrupp 20% günstiger; Militärkauf +15 XP, Ausbildung und Glaubenskauf ohne diese Kauf-XP. Garnison +2 Gold. Sozialpolitikkosten bleiben unverändert. |
| Tikal | Ajaw-Fernkampfstärke: 12/19/25/32/43/75/120/200 nach Ära. Einheitentafel und Kampf prüfen. Keine alten Ära-Beförderungen in neuer Partie. |
| Olmeken | Dinosaurier +1 Bewegung im eigenen Gebiet; außerhalb kein Bonus. Pack Hunter +10% Angriff bei benachbartem eigenem Dinosaurier; Nachbar bewegen/verlieren. Altar gibt Pack Hunter nur ausgebildeten/gekauften Dinosauriern. Upgrade behält erworbene Linien, erlaubt keine neue Dino-Auswahl. |
| Oregon | Siedler startet mit 3 Bewegungspunkten. Geschenk/Eroberung und Einschiffen prüfen. Wagon Train bleibt nach Routenende ein Wagon Train. |
| R'lyeh | Blutschrein bei 2/3/5/6/9 Bevölkerung: 0/1/1/2/2 Wissenschaft vor Stadtmodifikatoren. Verkauf/Eroberung prüfen. Schwertkämpfer mit Cover wird Shoggoth: Cover entfernt, Auswahllevel zurück; erneute Cover-Auswahl gesperrt. |
| Qin | Eigene Einheit durch Gegner verlieren: einmal Kultur in Höhe ihrer XML-Nahkampfstärke. Upgrade, Auflösen und Verbrauch ohne Kultur. |
| Pokémon | Upgrades 33% günstiger, auch bei Hauptstadtwechsel. Arena gibt pro Stadt einmal zufällig den besten verfügbaren Nahkampf-/Fernkampf-/Belagerungstyp. Abreißen, Wiederbauen und Erobern geben keine zweite Belohnung. |
| Walachei | Geplünderte eigene Felder im Stadtradius zählen einmal je Stadt. Pro Feld +2 Einheitenproduktion und +2 XP bei Ausbildung/Kauf; Widerstand und Niederbrennen sinken zusätzlich. Niederbrennen bleibt bis zur regulären Zerstörung mindestens bei 1. |
| Minecraft | Auswahl über Benachrichtigung öffnet das Fenster; Bestätigung gibt sofort genau einen Bonus. Derselbe oder veralteter Auftrag darf keinen zweiten Bonus geben. Alle neun Optionen pro Zyklus, Einheit zuletzt. Danach normale Erträge +5, Ingenieurpunkte +2 je Zyklus, Landwahl stets ein Feld. Steve baut die passende Ressourcenverbesserung einmal sofort und bleibt als normaler Arbeiter erhalten; Verbrauch in eigener Stadt mit Crafting Table gibt genau 10 Produktion, unabhängig von Spielgeschwindigkeit. |

## Gemeinsame Prüfungen

- Walachei: normales Tempelgebäude ohne kostenlose Mauern; Befestigte Kirche
  darf nicht auswählbar sein. Verbesserung ohne Technologien: +1 Produktion,
  kein Gold und keine Kultur aus der Verbesserung selbst. Gilden: +1 Gold;
  Ritterlichkeit: +1 Kultur; Chemie: insgesamt +2 Produktion. Technologie-Boni
  addieren sich unabhängig vom Forschungsweg. Grundgelände-Erträge gesondert
  berücksichtigen. Bau im eigenen Teamgebiet, nicht auf neutralem oder fremdem
  Land; als Gegenprobe normales Fort auf neutralem Land versuchen.
- Fortified Church: Oppidum-Modell in normalen Kartenansichten prüfen, einschließlich Bau,
  Fertigstellung, Plünderung und Reparatur. Bau- und Plünderungszustand separat kontrollieren. Kirchen-Portrait, Bautrupp-Icon, Civilopedia,
  Technologieanzeige und Strategieansicht dürfen keine alte Fort-/Pfahlgrafik
  oder den alten Namen anzeigen. Darstellung auf Hügeln und bei erhaltenem Wald
  prüfen. Verteidigung und benachbarten Feindschaden separat im Spiel prüfen.
- Save/Reload nach Bonusvergabe und bei offener Minecraft-Auswahl; kein Verlust
  oder doppelter Bonus. Ursprüngliche Minecraft-Hauptstadt verlieren/zurückerobern.
- Zwei ausgelassene Minecraft-Wahlen: zweite verpasste Wahl wird zufällig vergeben,
  die neue Runde bietet ihre eigene Wahl an. KI wählt zufällig. Normale freie
  Große Persönlichkeiten anderer Quellen müssen weiter funktionieren.
- Minecraft: große Benachrichtigung mit Minecraft-Symbol anklicken; alternativ
  die blockierte Rundenende-Schaltfläche verwenden. Eintrag markieren und mit
  OK bestätigen. Minecraft darf keine Maya-Beschriftung anzeigen. Eine echte
  Maya-Partie muss weiterhin den normalen Maya-Kalender anbieten.
- Bewegung vor/nach Grenzübertritt und Eigentümerwechsel prüfen. Einheiten mit
  verbrauchten Bewegungspunkten dürfen durch das Aktualisieren keinen Nachschub
  erhalten. Geschenk/Upgrade darf keine Gratisladung für Steve erzeugen.
- Beiden MP-Clients dieselbe Aktion zeigen lassen, synchronen Rundenausgang und
  erneutes Laden/Beitreten prüfen. KI-Routen und Tooltips ebenfalls kontrollieren.

Fehlerbericht: Civ, Zug, Aktion, erwartetes/tatsächliches Ergebnis und ein Save
kurz vor der Aktion; bei MP beide Client-Logs und die Paketversion festhalten.
