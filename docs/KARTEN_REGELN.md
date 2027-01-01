# Regeln für neue Karten und Regionen

Gilt für jedes Gebiet: Stadt, Wald, Burg, Gebirge, Sumpf. Die Regeln stammen aus dem Bau des Grünlands
und der neuen Gefallenen Vorstadt. Vorlagen im Code: `scripts/world/vorstadt.gd` (dicht bebaut, mit Straßen)
und `scripts/world/testland.gd` (offene Landschaft). Den Level-Editor beschreibt `KARTEN_BEARBEITEN.md`.

## 1. Die zehn Grundregeln

1. **Der Boden ist Fels, keine Platte.** Das Gelände entsteht aus dem Felsmodell, riesig gezogen und ineinandergeschoben. Keine flachen Ebenen unterlegen.
2. **Kein eckiger Rand.** Grenzen sind Klippen, Schluchten, Wasser, Mauern oder dichte Häuser, nie eine sichtbare Rechteckkante oder unsichtbare Wand.
3. **Nie flach.** Jeder Weg steigt oder fällt. Auch eine ruhige Karte braucht mindestens drei erkennbare Höhenlagen.
4. **Ein Wahrzeichen, das man fast überall sieht** (Kirche, Turm, Baum). Es sagt dem Spieler, wo er ist.
5. **Jeder Ort erzählt etwas.** Nicht „Fass, Kiste, Fass“, sondern: Hier endete eine Flucht, hier wurde gebetet, hier wurde gegraben.
6. **Nur vorhandene Assets.** Vielfalt kommt aus Drehung, Größe, Neigung, Verfall und Zusammenstellung.
7. **Düster heißt lesbar.** Kühle, entsättigte Grundfarbe, warme Lichter als Wegweiser, kein reines Schwarz auf Laufwegen.
8. **Abkürzungen statt Rückweg.** Schleifen führen zum Leuchtfeuer zurück und öffnen sich von der fernen Seite.
9. **Erst laufen, dann schmücken.** Der Rohbau muss begehbar sein, bevor Details dazukommen.
10. **Fertig ist es erst nach Lauftest, Bildkontrolle und FPS-Messung auf dem PC.**

## 2. Reihenfolge beim Bauen

1. **Thema in einem Satz**, dazu Stimmung, Hauptfarbe und Wahrzeichen festlegen.
2. **Ablauf** aufschreiben: Start → Orte → Hindernisse → Boss → Ausgänge. Dazu, welcher Hebel welches Tor öffnet.
3. **Grundriss als Daten**: Wege, Plätze, Höhenpunkte und Sperrflächen als Listen von Koordinaten.
4. **Gelände** erzeugen, Wege und Plätze darauflegen, Lauftest.
5. **Große Bauten** setzen, zuletzt die Reihe dahinter nur als Silhouette.
6. **Spielinhalt**: Leuchtfeuer, Tore, Gegner, Gegenstände, Boss, Übergänge. Zweiter Lauftest.
7. **Szenen und Kleinkram**, Bewuchs, Licht, Nebel, Ferne.
8. **Prüfen** nach Abschnitt 11, dann committen und pushen.

## 3. Grundriss und Ablauf

- Ein Hauptweg mit 3 bis 5 Nebenvierteln. Jedes Viertel hat eine eigene Lage und einen eigenen Zweck.
- Enge und Weite wechseln: Gasse → Platz → Gasse. Nach 40 bis 60 m Weg muss sich das Bild ändern.
- Wege biegen ab, bevor man das Ende sieht. Lange Geraden nur mit einem Wahrzeichen am Ende.
- Vor jedem schweren Abschnitt ein sicherer Punkt, vor dem Boss ein kurzer Rückweg.
- Ein versperrter Hauptweg wird **vor** seiner Lösung gezeigt und durch einen Hinweis erklärt.
- Zwei bis vier Geheimnisse pro Gebiet, jedes mit einer sichtbaren Spur davor (Kerzen, Knochen, Lichtschein).

Bewährte Maße:

| Teil | Maß |
|---|---|
| Hauptstraße | 6 bis 8 m breit |
| Gasse, Kai | 5 bis 6,5 m |
| Pfad | 3 bis 4,6 m |
| Kleiner Platz | 7 bis 10 m Radius |
| Großer Platz | 13 bis 20 m Radius |
| Bossarena | rund 24 m Radius |
| Schlucht | rund 18 m breit, ohne Brücke unüberwindbar |
| Steigung auf Wegen | bis etwa 20 % angenehm, steiler als Treppe |
| Höhenunterschied im Gebiet | 15 m und mehr |

## 4. Gelände aus dem Fels

- Modell: `assets/models/felsen/felsen.gltf`.
- **Bildgröße bleibt gleich:** Der Shader hält Gras und Stein bei großer Skalierung auf fester Meterzahl. Nie eigene Materialien mit gestreckter UV benutzen.
- **Offene Landschaft:** Wenige Felsen extrem groß ziehen, die Graskuppe ist die Wiese. Vorbild `testland.gd`.
- **Gelände mit Wegen und Bauten:** Höhenfeld aus Wegen, Plätzen und Höhenpunkten rechnen und die Felsen darauf biegen. Vorbild `vorstadt.gd`; Skalierung dort 7 bis 10 breit, 5 bis 6,5 hoch, ein Fels etwa alle 21 m, versetzt und zufällig gedreht.
- Felsen immer deutlich überlappen lassen, sonst entstehen Löcher. Unterseiten tief genug ziehen, damit nichts schwebt.
- Unter Wegen bleibt der Fels etwas tiefer als der Belag. Neben Wegen steigt er erst nach gut 1,5 m an, damit niemand an Kanten hängt.
- An Wegen und Mauern Trampelerde einmischen (Eckfarbe Rot, nur mit `gelaende = 1`), sonst wirkt das Pflaster aufgelegt.
- Farbe je Region über `gras_ton` und `stein_ton` ändern, nicht über neue Texturen.
- Steile Wände tragen kein Gras. Flächen tragen viel davon: Büschel in Gruppen, dazwischen kahle Stellen.
- Für Kanäle, Tunnel und Kellerräume Sperrflächen anlegen, die der Fels freihält.

## 5. Bauten

- Häuser stehen mit der Tür zur Straße, 0,2 bis 1,3 m versetzt und leicht verdreht (bis etwa 5 Grad). Keine Reihe wie mit dem Lineal.
- Typen mischen: `haus`, `gut`, `huette`, `turm`, jeweils ganz oder als Ruine. Ruinenanteil 15 bis 25 % in belebten, 30 bis 60 % in verfallenen Vierteln.
- Jedes Haus am Hang braucht einen Sockel, der bis in den Fels reicht.
- Dahinter eine zweite Reihe und Türme in der Ferne, damit die Stadt nicht nach zwei Häusern endet.
- Große Quader ohne Schmuck vermeiden. Geheimkammern in Häuserzeilen oder Hänge legen, nicht frei auf eine Wiese.
- Brücken und Stege enden mit einer flachen Rampe. Eine Kante von 0,3 m stoppt die Spielfigur bereits.
- `w.drawbridge` liegt offen immer **waagrecht auf Höhe des Scharniers**. Liegt das andere Ufer tiefer, braucht es dort eine Auffahrt.
- Mauern neben Toren bis an Klippe, Haus oder Wasser ziehen, sonst läuft man außen herum.

## 6. Leben und Details

- **Drei Ebenen:** große Form (Haus, Fels), mittlere Form (Karren, Stand, Zaun, Baum), Kleinkram (Bretter, Steine, Knochen, Gras).
- Kleinkram sammelt sich an Rändern und vor Türen, die Laufspur in der Mitte bleibt frei.
- Pro Platz eine Hauptszene in der Mitte und zwei bis drei kleine am Rand. Leere Pflasterflächen über 10 m vermeiden.
- Spuren von Menschen: sitzende und kniende Gestalten, Kerzen, zurückgelassenes Gepäck, Barrikaden, Rauch.
- Bewegung in jedem Bild: Feuer, Rauch, Nebel, Banner oder Wasser.
- Laternen stehen am Wegrand, nie auf Plätzen oder mitten im Weg. Nur etwa 60 % brennen.
- Keine sichtbare Wiederholung: gleiche Modelle nebeneinander immer anders drehen und skalieren.
- Zufall mit festem Startwert, damit die Karte bei jedem Laden gleich ist.

## 7. Licht und Farbe

- Eine Grundstimmung je Region, eingestellt über `w.environment(...)` und den Eintrag in `Gfx.AREAS`.
- Warm gegen kühl: graue oder bläuliche Umgebung, orange Feuer. Warme Lichter markieren Weg, Leuchtfeuer und wichtige Funde.
- Zu dunkel? Zuerst `amb_e` erhöhen, nicht mehr Lampen setzen.
- Nebel staffelt die Tiefe, darf Wahrzeichen aber nicht verschlucken.
- Nachbargebiete müssen sich auf den ersten Blick unterscheiden (Gras-, Himmels- und Steinfarbe).
- Rot nur sparsam: Banner, Büsche, Marktstände.

## 8. Gegner, Gegenstände, Boss

- Gegner bewachen etwas: Tor, Brücke, Truhe, Kreuzung. Gruppen von höchstens drei, gemischt aus Nah- und Fernkampf.
- Vor jedem Leuchtfeuer mindestens 12 m ohne Gegner.
- Jeder Umweg lohnt sich mit einem Fund. Truhen für Ausrüstung, Leuchtpunkte für Verbrauch.
- Ein Zwischenboss auf einem Nebenplatz, der Gebietsboss in einer ebenen Arena ohne Stolperkanten.
- Höhen nie von Hand schätzen. Alles über eine Funktion auf den Boden setzen (`Vorstadt.ort(x, z)`, `Testland.ort(...)`).
- **Ids sind dauerhaft.** Spielstände, Aufgaben und Übergänge hängen daran. Beim Umbau einer Karte alle alten Ids behalten, neue mit eigenem Kürzel beginnen (`v_`, `x_` …).

## 9. Neues Gebiet anmelden

| Was | Wo |
|---|---|
| Bau-Aufruf | `areas.gd`, `_generate` |
| Name, Musik | `areas.gd`, `NAMES`, `MUSIC` |
| Leuchtfeuer (Glutmale) | `main.gd`, `BASE_BONFIRES` |
| Kurzbeschreibung | `menus.gd`, `PLACES` |
| Übergänge | `links.gd`, `PAIRS` |
| Himmel, Nebel, Farbstimmung | `gfx.gd`, `AREAS` |
| Boden- und Pflanzenersatz | `flora.gd`, `AREA_GROUND`, `REPLACE` |
| Boss | `world.gd`, `AREA_BOSS`, und `boss.gd` |
| Notizen, Waffentruhen | `areas.gd`, `NOTE_SPOTS`, `WEAPON_CHESTS` |
| Englische Texte | `assets/lang/en.json` |

- Ein Übergangstunnel braucht hinter der Mündung etwa 20 × 26 m freien Raum. Diese Fläche für Fels und Häuser sperren.
- Beim Umbau die alte `maps/<gebiet>_edits.json` nach `maps/alt` verschieben. Ihre Änderungen passen nicht mehr zur neuen Form.
- `w.kill_y` unter den tiefsten begehbaren Punkt setzen.
- Bergiges Gelände: `w.nav_climb = 0.25`, `w.nav_slope = 36`. Höhere Werte schicken Gegner über Kanten, an denen sie hängen.

## 10. Leistung

Gemessen am 31.12.2026 auf einer RTX 2080 Super bei 2560 × 1440:

| Ansicht | Dreiecke | Zeichenaufrufe | FPS |
|---|---|---|---|
| Aschenhort | 1,3 Mio. | 2800 | etwa 80 |
| Vorstadt, volle Straße | 2,7 bis 3,3 Mio. | 4000 bis 4500 | 37 bis 46 |

Nachmessung am 01.01.2027 auf demselben Rechner (1920 × 1080 innen, Mittel über feste Ansichten), nachdem Fels-Shader, Texturen und ruhende Gegner sparsamer geworden sind: Aschenhort 70 → 154 FPS, Vorstadt 54 → 103, Felder 30 → 89.

Für neue Karten gilt weiter:

- **Ziel: mindestens 60 FPS.** Richtwert je Ansicht: höchstens 1,5 bis 2 Mio. Dreiecke und 3000 Aufrufe.
- **Gegner kosten viel.** 55 gleichzeitig rechnende Gegner haben etwa ein Drittel der FPS gekostet. Höchstens rund 35 bis 40, oder ferne Gegner anhalten.
- **Schatten machen mehr als die Hälfte der Zeichenaufrufe aus.** Geländefelsen und Kleinkram werfen keine Schatten, `w.shadow_reach` klein halten.
- In dichten Gebieten `w.sparsam = true` setzen: Kleinkram und Gegner in der Ferne werden ausgeblendet.
- Hinter Häusern Verdeckungskörper setzen (`OccluderInstance3D`), kleiner als das sichtbare Haus.
- Gras in Kacheln bündeln (`Flora.multi`) und nach 40 bis 50 m ausblenden.
- **Große Flächen kosten nach Bildpunkten, nicht nach Dreiecken.** Jede Textur, die ein Flächen-Shader liest, zählt. Der Fels-Shader liest darum nur, was wirklich zu sehen ist (Seiten der Dreiseiten-Kachel unter 2 % Anteil, verdeckten Stein und verdecktes Gras überspringt er). Neue Flächen-Shader genauso bauen.
- **Neue Flächentexturen immer komprimiert und mit Mipmaps importieren:** `compress/mode=2`, `compress/high_quality=true`, `mipmaps/generate=true`, bei Normalen zusätzlich `compress/normal_map=1`. Ohne Mipmaps flimmert die Ferne, und die Grafikkarte liest ein Vielfaches an Daten.
- Partikel und ruhende Gegner außerhalb des Bildes hält `scripts/world/sparer.gd` von selbst an. Dafür ist in neuen Karten nichts zu tun.
- In `_process` nie die ganze Welt mit `find_children` durchsuchen: das dauert je Aufruf bis zu 10 ms und ruckelt.

## 11. Abnahme

- [ ] Vom Start aus ist jeder Ort erreichbar, wenn alle Tore offen sind.
- [ ] Mit geschlossenen Toren ist **kein** gesperrter Ort erreichbar.
- [ ] Die Spielfigur ist jeden Hauptweg abgelaufen, Brücken in **beide** Richtungen, ohne hängen zu bleiben.
- [ ] Kein Gegner, Gegenstand oder Hebel schwebt, steckt im Boden oder liegt außer Reichweite.
- [ ] Geheimkammern sind ringsum geschlossen, bis man die Scheinwand trifft.
- [ ] Übergänge in beide Richtungen sind frei von Fels.
- [ ] Bosskampf mit Zwischensequenz einmal durchgespielt.
- [ ] Bilder aus jedem Viertel angesehen: keine Löcher, kein Keil im Wasser, keine schwarze Wand, nichts mitten im Weg.
- [ ] FPS auf dem PC in der dichtesten Straße gemessen.
- [ ] Neue Texte auch auf Englisch vorhanden.
- [ ] Committet und gepusht.

## 12. Vorlage für den Auftrag

> **Gebiet:** Name und Id
> **Thema in einem Satz:**
> **Stimmung und Farben:** Himmel, Gras, Stein, Licht
> **Wahrzeichen:**
> **Ablauf:** Start → … → Boss → Ausgänge
> **Viertel (3 bis 5):** je Lage, Zweck, Hauptszene
> **Hindernisse:** Was sperrt, was öffnet es, wo steht der Hebel
> **Geheimnisse (2 bis 4):** Ort und Spur davor
> **Gegner:** Arten, Zwischenboss, Boss
> **Größe und Höhenunterschied:**
> **Verboten:** z. B. keine neuen Assets

Dazu der Satz: „Baue nach `docs/KARTEN_REGELN.md`.“
