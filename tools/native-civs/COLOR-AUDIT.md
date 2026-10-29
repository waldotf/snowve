# Farbprüfung unserer zwölf Civs

Geprüft sind die Standardwerte aus `Colors` und `PlayerColors` des Testpakets.
Die Paletten wurden nicht verändert. Ingame-Beleuchtung, Flaggen, Grenzen und
Farbwechsel bei mehrfach gewählten Civs sind noch nicht visuell geprüft.

| Civ | Primär | Sekundär |
| --- | --- | --- |
| Bingus | #FAC7CC | #6B2654 |
| Atlantis | #F5D678 | #0A6680 |
| Qin | #171414 | #B8291F |
| Triumvirat | #F2CC66 | #780D45 |
| Tikal | #F2D180 | #1A614D |
| Paraguay | #F7F7F2 | #00388F |
| Olmeken | #F5DB8C | #1F5938 |
| Oregon | #FCC72E | #002963 |
| R’lyeh | #6BDBA8 | #0F3833 |
| Minecraft | #1A1A1A | #61AD42 |
| Pokémon | #DBD1B8 | #4D0A0D |
| Walachei / Dracula | #B2B045 | #125A5A |

## Ähnlichste Kombinationen

Vergleich in CIELAB (ΔE76), beide Farben gleich gewichtet; kleinere Werte
bedeuten mehr Ähnlichkeit. Dies ist eine Rangfolge, kein Nachweis für
Barrierefreiheit oder eine Simulation der tatsächlichen Spielansicht.

| Paar | Primär-Abstand | Sekundär-Abstand | Kombiniert |
| --- | ---: | ---: | ---: |
| Tikal / Olmeken | 4.9 | 8.9 | 7.2 |
| Tikal / Walachei / Dracula | 22.5 | 13.4 | 18.5 |
| Atlantis / Walachei / Dracula | 20.6 | 17.0 | 18.9 |
| Atlantis / Tikal | 6.1 | 29.5 | 21.3 |
| Olmeken / Walachei / Dracula | 24.1 | 21.1 | 22.6 |
| Atlantis / Olmeken | 8.3 | 37.6 | 27.3 |

## Bewertung

- **Tikal und Olmeken:** stärkster Konflikt; beide Gold/Grün, auch in Kombination sehr ähnlich. Eine der beiden Civs sollte eine andere Palette bekommen.
- **Walachei und Tikal/Atlantis:** ebenfalls verwandt; Olive/Gold und dunkles Grün/Petrol liegen näher beieinander als bei den übrigen Paaren.
- **Atlantis, Triumvirat, Tikal und Olmeken:** ähnliche helle Gold-Primärfarben. Die Sekundärfarben trennen Atlantis (Petrol), Triumvirat (Weinrot) und die beiden grünen Civs besser.
- **Qin und Minecraft:** fast gleiches dunkles Primär, aber Rot gegen Hellgrün trennt die vollständigen Kombinationen. Einfarbige Darstellungen bleiben ähnlich.
- **Oregon und Paraguay:** beide dunkles Blau als Sekundärfarbe; Gold gegen Weiß unterscheidet sie gut.

Empfehlung: zuerst die Olmeken von Tikal absetzen, etwa mit Orange/Kupfer und
einem dunklen Violett. Danach die Gold-Gruppe gezielt in der Kartenansicht
prüfen. Eine automatische Umfärbung wurde nicht vorgenommen.

[Farbfelder ansehen](color-audit.svg)
