# Farbvorschlag – in 8.5.3-B3.4 angewendet

[Vorher/Nachher ansehen](color-proposal.svg)

Verglichen werden alle 149 definierten Civ-Farbpaare aus dem zusammengeführten Modbestand, einschließlich Basisspiel, DLCs und weiterer Mod-Civs. Das garantiert nicht, dass jede Kombination gleichzeitig auswählbar ist. Die Berechnung dient der Vorauswahl; Kartenansicht, Einheiten und Farbsehschwächen sind noch nicht getestet.

## Vorgeschlagene Änderungen

| Civ | Primär | Sekundär | Begründung |
|---|---|---|---|
| Tikal | #176D87 | #EED7A8 | **Maya-Blau / Kalkstein:** Blaues Maya-Pigment als kulturelles Motiv; Abstand zu Olmeken sowie zum Petrol/Kupfer der normalen Maya. Kein belegtes Staatswappen Tikals. |
| Paraguay | #F0EDE3 | #146FA3 | **Weiß / kräftiges Blau:** Die vorhandene Farbfamilie bleibt, das Blau wird heller und gesättigter. So wächst der Abstand zu USA und Québec. Eine Zweifarbpalette bildet die Trikolore nur teilweise ab. |
| Olmeken | #008C7A | #EFE1B3 | **Jade / Elfenbein:** Blaugrüner Grünstein ist ein belegtes olmekisches Prestige-Material. Trennt die Civ vom bisherigen Gold/Grün Tikals. |
| Oregon | #6A3E28 | #B6CE82 | **Biberbraun / Salbeigrün:** Pelzhandel und Landschaft passen zu McLoughlins Oregon Country. Vermeidet die aktuelle Nähe zu Norsk; keine Behauptung einer damaligen Landesflagge. |
| Pokémon | #FFD52E | #2151A1 | **Gelb / Logo-Blau:** An die vertraute Pokémon-Wortmarke angelehnt. Weniger Verwechslungsgefahr mit Bohemia als das bisherige Beige/Bordeaux; Norsk bleibt in derselben groben Farbfamilie. |
| Walachei / Dracula | #141419 | #BE9C50 | **Schwarz / Altgold:** An Wappenadler, schwarze Tinte und Goldschmuck walachischer Urkunden angelehnt. Eine Gestaltungsidee, keine belegte Flaggenpalette Vlads III. |

Beibehalten: Bingus (Rosa/Violett), Atlantis (Gold/Petrol), Qin (Schwarz/Rot), Triumvirat (Gold/Weinrot), R’lyeh (Mint/Dunkelgrün), Minecraft (Schwarz/Grün). Atlantis und Triumvirat behalten zwar Gold als Primärfarbe, ihre vollständigen Paare unterscheiden sich durch Petrol bzw. Weinrot.

## Abstand zu bestehenden Civs

CIELAB D65, ΔE76, quadratischer Mittelwert beider Farbabstände; größer bedeutet hier weiter entfernt. Primär und Sekundär haben gleiches Gewicht. Dieser Wert ist keine verbindliche Wahrnehmungs- oder Lesbarkeitsgrenze. Die rechte Spalte berücksichtigt alle Vorschläge gleichzeitig.

| Unsere Civ | Nächster Nachbar aktuell | Abstand | Nächster Nachbar im Vorschlag | Abstand |
|---|---|---:|---|---:|
| Bingus | LATVIA | 22.4 | LATVIA | 22.4 |
| Atlantis | IROQUOIS | 16.6 | IROQUOIS | 16.6 |
| Qin | LEKBOERS | 26.6 | LEKBOERS | 26.6 |
| Triumvirat | MACEDON | 21.6 | MACEDON | 21.6 |
| Tikal | OLMEC | 7.2 | SOMISSOURI | 19.5 |
| Paraguay | ROC_QUEBEC | 8.1 | BABYLON | 21.6 |
| Olmeken | TIKAL | 7.2 | TIKAL | 22.9 |
| Oregon | NORSK | 6.6 | HITTITE | 18.2 |
| R’lyeh | SHOSHONE | 20.6 | SHOSHONE | 20.6 |
| Minecraft | PALMYRA | 19.9 | PALMYRA | 19.9 |
| Pokémon | JFD_BOHEMIA_VACLAV_II | 13.1 | NORSK | 19.8 |
| Walachei / Dracula | ROMANIA | 17.0 | MAYA | 20.8 |

Tikal/Olmeken liegen aktuell bei 7.2 und mit diesem Vorschlag bei 22.9. Pokémon/Norsk und Oregon/Hittite bleiben relativ nahe Nachbarn; die Vorschau macht diese Restkonflikte sichtbar.

## Historische und gestalterische Bezugspunkte

Die Hex-Werte sind neue Designentscheidungen. Material- und Wappensymbolik belegt keine exakte historische Staatsflagge.

- [Met: olmekische Jade-Ohrpflöcke](https://www.metmuseum.org/art/collection/search/316286) und [Jade in Mesoamerika](https://www.metmuseum.org/pt/essays/jade-in-mesoamerica): Bedeutung von Grünstein.
- [Met: Maya-Figur mit Maya-Blau und Hämatit](https://www.metmuseum.org/art/collection/search/312915): Blau als kultureller Bezug, nicht als nachgewiesene Flaggenfarbe Tikals.
- [Museum Bukarest: walachische Urkunden](https://muzeulbucurestiului.ro/en/pergamente-din-patrimoniul-muzeului-municipiului-bucuresti-2/): Wappenadler sowie schwarze Tinte und Gold in der Urkundengestaltung. Kein Beleg für eine schwarz-goldene Flagge Vlads III.
- [National Park Service: McLoughlin und Fort Vancouver](https://www.nps.gov/people/johnmcloughlin.htm): Pelzhandel, Landwirtschaft und Oregon Country als Bezug für Braun/Grün.
- [Pokémon](https://www.pokemon.com/): Gelb/Blau als Anlehnung an die Wortmarke; keine offizielle Farbvorgabe für den Mod.

Die sechs hier vorgeschlagenen Änderungen sind für B3.4 freigegeben und angewendet. Maßgeblich sind `APPLIED-COLORS.json` und die Laufzeit-XML.
