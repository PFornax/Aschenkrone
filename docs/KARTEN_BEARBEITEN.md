# Level-Editor

Jedes Gebiet wird weiter aus Code erzeugt (`scripts/world/areas*.gd`). Der Editor
speichert nur deine Änderungen in `maps/<gebiet>_edits.json`, gebietsübergreifende
Dinge in `maps/game.json`. Das Spiel baut das Gebiet aus dem Code und legt die
Änderungen beim Laden darüber.

## Starten

Im Spiel: **Einstellungen → Werkzeuge → Level-Editor**. Oder direkt:
`godot --path . res://level_editor.tscn` (in Godot: `level_editor.tscn` öffnen, `F6`).

## Aufbau

- Oben: Menüs **Datei, Bearbeiten, Hinzufügen, Objekt, Ansicht, Karte, Hilfe**,
  daneben die vier Ansichten und **▶ Testen** (spielt am Blickpunkt, ohne zu
  speichern; `F5` führt zurück, der ungespeicherte Stand bleibt).
- Links die Werkzeuge, rechts die Szenenliste (mit Suche) und der Inspektor, unten
  auf Wunsch der Content-Browser (`Strg+Leertaste`): Assets und Materialien lassen
  sich von dort in die Ansicht bzw. auf ein Objekt ziehen.
- Sprache Deutsch oder Englisch unter **Ansicht → Sprache / Language**.

## Bedienung

| Aktion | Eingabe |
|---|---|
| Umsehen / fliegen | rechte Maustaste halten, `W A S D`, `Q`/`E`, `Shift` |
| Drehen um den Blickpunkt | mittlere Taste oder `Alt`+Linksklick, mit `Shift` verschieben |
| Auswählen | Linksklick, `Shift` oder `Cmd` (Mac) ergänzt, Rahmen ziehen |
| Objekt dahinter / darin | an derselben Stelle nochmal klicken, oder kurzer Rechtsklick für die Liste |
| Hinzufügen-Menü mit Suche und Vorschau | `Shift+A` |
| Verschieben / Drehen / Skalieren | `G` / `R` / `S`, dann `X` `Y` `Z` oder Achse anklicken, Zahl tippen |
| Rückgängig / Wiederholen | `Strg+Z` / `Strg+Shift+Z` |
| Duplizieren / Kopieren / Einfügen | `Shift+D` / `Strg+C` / `Strg+V` |
| Löschen | `X` oder `Entf` |
| Gruppieren / lösen | `Strg+G` / `Strg+Shift+G` |
| Verstecken / alles zeigen / fokussieren | `H` / `Alt+H` / `F` |
| Ansicht Drahtgitter / Schattiert / Material / Spiel | `1` `2` `3` `4` |
| Hitboxen / Namen / Raster | `B` / `N` / `Shift+G` |
| Hitbox bearbeiten | `Shift+H` |
| Flächenauswahl (Objekt → Fläche) | `Tab` |
| Fläche extrudieren | Fläche anklicken, `E`, dann `X` `Y` `Z` für die Richtung und Zahl tippen, `Enter` |
| Vollbild | `F11` |
| Live bearbeiten (im Testspiel) | `F4` |

Alle Kürzel lassen sich unter **Bearbeiten → Tastenkürzel** ändern, `F1` zeigt sie an.
Unter **Bearbeiten → Einstellungen**: Oberflächengröße, Kamera, Raster, Einrasten,
automatisches Speichern.

## Was man bearbeiten kann

- **Flächen:** gesetzte Objekte mit einer Form oder einem einzelnen Modell lassen
  sich mit `Tab` in die Flächenauswahl schalten. Ein Klick wählt eine Fläche, `E`
  zieht sie heraus (Richtung mit `X` `Y` `Z`, Zahl tippen, `Enter` bestätigt).
  Gespeichert wird das geänderte Netz beim Objekt.
- **Objekte:** Grundformen und alle Assets, Position/Drehung/Größe, Material
  (skalieren, drehen, verschieben, Farbton), Kollision, Gruppen mit eigenem Ursprung.
- **Gegner, NPCs, Bosse:** Name, Leben, Größe, Runen, Beute, NPC-Texte.
- **Items und Truhen:** Inhalt.
- **Glutmale:** setzen, benennen; Reihenfolge unter **Karte**.
- **Teleporter, Hebel, Event-Boxen:** Ziel (Punkt, Glutmal oder Box, auch in anderen
  Gebieten) und eine Liste von Aktionen: Tür öffnen, Cutscene, Text, Geräusch, Musik,
  Gegner erscheinen lassen, Gegenstand geben, Wetter, Flagge, Warten.
- **Unsichtbare Wände, Illusionswände, Fackeln, Hinweise, Untersuchen-Texte,
  Steintafeln:** neu setzen oder die vorhandenen ändern.
- **Durchgänge:** die Gänge in Nachbargebiete lassen sich verschieben, umlenken und
  mit eigenem Ankunftstext versehen. **Karte → Ortsnamen** ändert die Gebietsnamen.
- **Neue Gebiete:** **Datei → Neues Gebiet** legt Boden, Mauern, Himmel und Musik an.
  Hin und zurück geht über Teleporter-Boxen.
- **Boss-Phasen:** im Inspektor eines Bosses Gestalt und Arena jeder Phase ansehen,
  die Arena je Phase wechseln; eigene Objekte per **Sichtbar in** an eine Phase binden.
- **Animationen:** **Ansicht → Animationsvorschau** für Bosse, Gegner, NPCs, Spielfiguren.
- **Material-Editor:** eigene Materialien mit Vorschau, auch ohne Objekt.
- **Cutscenes:** eigenes Panel mit Einstellungen, Kamera übernehmen und Abspielen in
  der Ansicht; die Cutscenes des Spiels lassen sich ansehen und in Events abspielen.
- **Karte:** Himmel, Wetter, Nebel, Licht.
- **Import** (Datei-Menü): Modelle als glTF/GLB nach `assets/custom/models/`,
  Materialien aus Texturen (Farbe, Normal, Rauheit, Metall, AO, Height) nach
  `assets/custom/materials/`.

## Grenzen

- Jeder Boss kann pro Spielstand nur einmal besiegt werden und je Gebiet nur einmal stehen.
- OBJ und FBX lassen sich nicht importieren.
- Rätsel, Abkürzungen und Schlüssel des Spiels lassen sich verschieben und ändern,
  aber nicht neu anlegen.
- Beim Verschieben eines Durchgangs bleibt der gebaute Gang stehen.
- Boss-Auftritte lassen sich nur im Gebiet des Bosses abspielen.
- Live bearbeiten geht nur in dem Gebiet, das im Editor offen ist.
- Bestehende Requisiten im Generator-Code möglichst nicht verschieben, sonst findet die
  Änderungsdatei sie nicht mehr (das Spiel warnt und überspringt die Änderung).

## Dateien

- `scripts/level_editor.gd`, `scripts/editor/` – der Editor
- `scripts/world/level_edits.gd` – Änderungen anwenden
- `scripts/world/level_events.gd`, `level_volume.gd` – Auslöser und Aktionen
- `scripts/world/mat_lib.gd`, `assets/shaders/editor_mat.gdshader` – Materialien
- `assets/lang/editor_en.json` – englische Texte des Editors
- `maps/` – gespeicherte Änderungen (mit committen), `assets/custom/` – Importe
