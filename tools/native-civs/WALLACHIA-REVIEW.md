# Walachei: Verbesserung, Grafik und Baugebiet

Current combat correction: Fortified Church has no Defense bonus or adjacent HP
damage. Unpillaged churches give directly adjacent units at war with their owner
-10% Combat Strength, without stacking across churches. Yields remain unchanged.
Viteaz has no fortified-unit bonus; it heals 15 additional HP when pillaging a
non-route improvement (normally 35 total, capped at missing HP). ZOC immunity
and the healing promotion are retained on upgrade. Live testing remains pending.


Current trait correction: Markets, Workshops and Universities each provide +1 Culture,
+1 Gold and -10% local population Unhappiness. All former pillaging bonuses
(free pillaging movement, tile-based Production/XP and Resistance/Razing) are removed
from the XML promotions, native hooks and legacy Lua. New-game testing is required.


## Unreleased follow-up

Fortified Church construction now explicitly removes Forest, Jungle and Marsh. The paired DLL restores the missing -10% local population Unhappiness
per Market, University and Workshop. See [DRACULA-POLICIES.md](DRACULA-POLICIES.md)
for the recovered agreement, compiled candidate and pending game tests.
The PR1.x investigation below is historical.


## Aktueller Stand: PR1.6 – Ressourcen erschließen

Die Fortified Church erschließt die Ressource auf ihrem Feld. Dafür werden
48 im Modbestand bereits durch Landverbesserungen erschlossene Ressourcentypen
über `Improvement_ResourceTypes.ResourceTrade=true` verknüpft. Es werden keine
ressourcenabhängigen Erträge einer Mine, Plantage oder anderer Verbesserungen
übernommen. `ResourceMakesValid=false` lässt die bisherigen Geländeregeln
unangetastet. `NoTwoAdjacent=true` bleibt erhalten, auch auf Ressourcenfeldern.
Normale Ressourcen-/Technologie- und Plünderungsprüfungen erfolgen weiterhin
durch die vorhandene DLL. Keine DLL-Änderung nötig.

XML-Vergleich gegen PR1.5: sämtliche Verbesserungseigenschaften, Bauvorgaben,
Basis- und Technologie-Erträge sind identisch. Die Ressourcenverknüpfungen und
Hilfetexte sind ergänzt; Spieltest der Erschließung steht aus.

## Aktueller Stand: PR1.5 – Fortified Church mit Oppidum-Modell

Auf ausdrücklichen Nutzerwunsch ersetzt das originale Oppidum die verworfene Obște-Darstellung. Der Name lautet wie bei JFD **Fortified Church**, mit dessen bereits vorhandenem Kirchen-Portrait (WALLACHIA_ATLAS, Index 3). Verwendet werden alle drei originalen Castro-Modellvarianten und die eigenen Bau-/Plünderungsmodelle mit Originalskalierung 0.0018 sowie Strategieansicht. Es werden keine fremden Spielregeln importiert. DefenseModifier 20, NearbyEnemyDamage 10, Baugrenzen und die Erträge von PR1.3 bleiben erhalten. Kein neues Stadtgebäude und kein European-Fort-Modell. Die nachfolgenden Abschnitte sind Recherchehistorie.


## Aktueller Stand: PR1.4 – Obște

Die gezielte Nachsuche ergab eine passendere Grafik als das iberische Oppidum:
[DJSHenningers Wallachia (Mircea)](https://steamcommunity.com/sharedfiles/filedetails/?id=640385373)
enthält echte Obște-Dorfmodelle. Die öffentliche Originaldatei wurde lokal
geprüft. Aus ihr wird das mittlere Dorfmodell `Obste2` mit Bau- und
Plünderungszustand übernommen, dazu das Dorf-Portrait, die Bauaktions-Icons und
die Strategieansicht. Name und Pedia lauten jetzt **Obște**. Es bleibt eine
eigene Feldverbesserung mit exakt den PR1.3-Spielwerten; keine fremden
Farm-Entstehungsregeln, Erträge oder Einheiten werden importiert.

`import-obste-art.mjs` erzeugt die geprüften Assets unter
`assets/wallachia-obste/`; dort stehen Originalquelle, Archivhash und Credits.
Die Porträts werden verlustfrei aus dem Originalatlas ausgeschnitten. Der
originale Bau-Wrapper zeigte irrtümlich auf das geplünderte Modell und löste
Plünderungsrauch aus; unser Wrapper verwendet das mitgelieferte Baumodell.
Die internen Verbesserung-/Bau-IDs bleiben erhalten, ihre Anzeigenamen ändern
sich. Ein Datenvergleich gegen PR1.3 bestätigt unveränderte Bau- und
Verbesserungswerte außerhalb der Grafikfelder. Die Ingame-Darstellung wurde
noch nicht getestet. Die folgenden Abschnitte dokumentieren die frühere Suche.

## Erträge im lokalen PR1.3-Kandidaten

| Voraussetzung | Zusätzlicher Ertrag der Verbesserung |
|---|---|
| Keine weitere Technologie | +1 Produktion |
| Gilden | +1 Gold |
| Ritterlichkeit | +1 Kultur |
| Chemie | +1 weitere Produktion |

Das bisherige +1 Basis-Gold entfällt. Ritterlichkeit gibt Kultur statt des
bisherigen weiteren Goldes. Die Boni werden addiert; Grundgelände und andere
Modifikatoren sind nicht Teil dieser Tabelle. Daten und beide Hilfetexte werden
in `stage.mjs` gemeinsam geändert. Kein neuer DLL-Build erforderlich.
Paketdaten geprüft; noch kein Spieltest dieser Ertragsänderung.

## Grafikvorschlag – noch nicht eingebaut

Die Verbesserung verwendet derzeit `ART_DEF_IMPROVEMENT_FORT`, also tatsächlich
die normale Fort-Grafik. Ihr eigenes Auswahl-Icon ändert das 3D-Modell nicht.

**Praktisch verfügbare Alternative: Motte-and-Bailey.** Der zusammengeführte Mod
enthält bereits `ART_DEF_IMPROVEMENT_MOTTE_BAILEY`, verwendet von den Normannen:

- fertig: `Norman_Fort.fxsxml`;
- im Bau: `HB_Norman_Fort.fxsxml`;
- geplündert: separate bestehende Landmark-Definition.

Das ist eine mittelalterliche Anlage mit Hügel, Turm und Palisaden, sichtbar
anders als das normale Fort. Die Grafik stammt aus dem 1066-Szenario und benötigt
das Dänemark-DLC. Dieses DLC liegt lokal unter `Assets/DLC/DLC_04` vor. Nachteil:
Walachei und Normannen würden sich dieses Modell teilen. Es zeigt eine
Befestigung, keinen belegten historischen Wald der Gepfählten.

[Beschreibung und Bilder beim Modautor BlouBlou](https://steamcommunity.com/sharedfiles/filedetails/?id=116349281).
Eine Übernahme seines Gameplay-Mods ist dafür nicht nötig; im Bestand sind die
Landmark-Definitionen bereits vorhanden.

**Weitere Recherche:** DJSHenninger veröffentlicht für Civ V konvertierte
`European Fort 1`, `European Fort 3`, `European Fort 5` und ein `Eastern Regiment
Camp`, mit Original-Credits und Downloadlinks. Diese sind externe Kandidaten,
noch nicht heruntergeladen, visuell verifiziert oder im Spiel getestet. Die
verlinkten Bild-/Dateihosts ließen sich im Recherchewerkzeug nicht abrufen.

[Originalbeitrag des Konvertierers](https://forums.civfanatics.com/threads/djshenningers-converted-civ4-improvement-graphics.548771/).

Ein fertiges Civ-V-Modell speziell für einen Wald mit gepfählten Menschen wurde
bei dieser Suche nicht bestätigt. Für eine treffende eigene Darstellung wäre
eine neue oder angepasste 3D-Grafik nötig. Ein neues 2D-Icon löst das nicht.

## Nachrecherche im Steam Workshop

Zwei öffentliche Civ5Mod-Dateien wurden über Steams öffentliche
`GetPublishedFileDetails`-Schnittstelle gefunden und ausschließlich nach
`local/workshop/` heruntergeladen und entpackt. Nichts wurde abonniert,
installiert oder ins Testpaket übernommen.

### LastSword/Teddyk: Romania, Scythia & Tibet

[Workshop: 239623122](https://steamcommunity.com/sharedfiles/filedetails/?id=239623122)
– LS Civilization Set VIII, Version 21.

Der vielversprechende Name „Impalement“ ist in den echten Textdateien vorhanden.
Die Verbesserung `IMPROVEMENT_LS_ROMANIA` verwendet aber in
`RomaniaEstate/Romania Building Mod.xml` ausdrücklich
`ART_DEF_IMPROVEMENT_POLDER`. Im Rumänien-Verzeichnis gibt es kein eigenes
Granny-/FXSXML-Modell für Pfähle. Deshalb **kein passender Pfahlwald-Fund**.
Die Suche nach einer Verbesserung gleichen Namens bestätigt nicht deren Grafik.

Datei: `local/workshop/ls-set-viii-v21.civ5mod`, SHA256:
`3c5addeca0eac4a3b04e2839fe2340eadbda98c1463d2a45919e65899857fa32`.

### TarcisioCM: The Iberians

[Workshop: 354049390](https://steamcommunity.com/sharedfiles/filedetails/?id=354049390)
– Version 2. Die Workshop-Credits nennen Leugi für Modell und Icons des Oppidums.

**Eigene 3D-Assets sind in der Originaldatei bestätigt:**

- `Art/Castro/castro_01.gr2`, `castro_02.gr2`, `castro_03.gr2`;
- `castro_hb.gr2` für den Bauzustand;
- `castro_pl.gr2` für den geplünderten Zustand;
- die zugehörigen `.fxsxml`-Dateien, Texturen und `sv_castro.dds`.

`Code/CastroDefine.sql` registriert dafür
`ART_DEF_IMPROVEMENT_IBERIAN_CASTRO`, inklusive drei fertiger Varianten und
eigener Strategieansicht. Die eigenen Texte beschreiben ein befestigtes Dorf
mit runden Bauten. Technisch eine bestätigte Alternative zur Standardfort-Grafik,
thematisch aber eine antike iberische Siedlung, kein walachisches Pfahlfeld.
Die tatsächliche Darstellung und Skalierung wurden noch nicht im Spiel geprüft.

Datei: `local/workshop/iberians-v2.civ5mod`, SHA256:
`d0c61336241936e92239ecad8e9cd9b4b85bac994579334646146cfa8291caaa`.

### Weitere passende defensive Verbesserung

[MC's Polynesian Civilisation Pack](https://steamcommunity.com/sharedfiles/filedetails/?id=323041325)
enthält das Māori-Pā; seine Credits nennen Leugi für die UI-Modelle und Icons.
Das Pā ist im bestehenden Modbestand bereits als eigene Grafik registriert.
Es ist ein weiterer technischer Kandidat, kulturell jedoch deutlich weniger
passend für die Walachei. Der Workshop-Name allein wird auch hier nicht als
Beleg für eine historische walachische Darstellung verwendet.

## Baugebiet: konfigurierbar, nicht durch „custom fort“ festgelegt

In der passenden DLL prüft `CvPlot.cpp` in `CvPlot::canBuild`, etwa Zeilen
2660–2725, das **Team** des Feldes. Ohne Sonderflags muss es dem Team des
Bauenden gehören. Das umfasst Teammitglieder, aber nicht beliebige Verbündete
mit offenen Grenzen. `SpecificCivRequired` beschränkt in `CvPlayer::canBuild`
die bauende Zivilisation; diese Option ersetzt die Gebietsprüfung nicht.

| Verbesserung im Modbestand | Außerhalb der Grenzen | An eigenes Gebiet angrenzend | Normale Gebietsregel |
|---|---|---|---|
| Wald der Gepfählten | nein | nein | eigenes Teamgebiet |
| Normannische Motte | nein | nein | eigenes Teamgebiet |
| Māori-Pā | nein | nein | eigenes Teamgebiet |
| Normales Fort | ja | nein | eigenes Teamgebiet oder neutrales Land |
| Zitadelle | nein | ja | eigenes Teamgebiet oder angrenzendes Feld |

`OutsideBorders=true` erlaubt eigenes Teamgebiet und neutrales Land, nicht
beliebiges fremdes Gebiet. `InAdjacentFriendly=true` hat eine eigene Prüfung
auf angrenzendes Teamgebiet. `IgnoreOwnership=true` kann die Besitzprüfung
überspringen; `OnlyCityStateTerritory` ist eine weitere Sonderregel. Sonderpfade
wie Geschenke an Stadtstaaten können die reguläre Besitzprüfung aussetzen.

Man könnte Draculas Verbesserung also per Datenänderung auch auf neutralem Land
zulassen. Diese Änderung wurde nicht beauftragt und nicht vorgenommen.
