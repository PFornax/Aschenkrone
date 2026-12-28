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
  daneben die vier Ansichten und **▶ Testen** (speichert und startet das Spiel am
  Blickpunkt; `F5` führt zurück).
- Links die Werkzeuge, rechts die Szenenliste (mit Suche) und der Inspektor.

## Bedienung

| Aktion | Eingabe |
|---|---|
| Umsehen / fliegen | rechte Maustaste halten, `W A S D`, `Q`/`E`, `Shift` |
| Drehen um den Blickpunkt | mittlere Taste oder `Alt`+Linksklick, mit `Shift` verschieben |
| Auswählen | Linksklick, `Shift` ergänzt, Rahmen ziehen |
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
| Hitbox bearbeiten | `Tab` |

Alle Kürzel lassen sich unter **Bearbeiten → Tastenkürzel** ändern, `F1` zeigt sie an.
Unter **Bearbeiten → Einstellungen**: Oberflächengröße, Kamera, Raster, Einrasten,
automatisches Speichern.

## Was man bearbeiten kann

- **Objekte:** Grundformen und alle Assets, Position/Drehung/Größe, Material
  (skalieren, drehen, verschieben, Farbton), Kollision, Gruppen mit eigenem Ursprung.
- **Gegner, NPCs, Bosse:** Name, Leben, Größe, Runen, Beute, NPC-Texte.
- **Items und Truhen:** Inhalt.
- **Glutmale:** setzen, benennen; Reihenfolge unter **Karte**.
- **Teleporter, Hebel, Event-Boxen:** Ziel (Punkt, Glutmal oder Box, auch in anderen
  Gebieten) und eine Liste von Aktionen: Tür öffnen, Cutscene, Text, Geräusch, Musik,
  Gegner erscheinen lassen, Gegenstand geben, Wetter, Flagge, Warten.
- **Karte:** Himmel, Wetter, Nebel, Licht, Cutscenes.
- **Import** (Datei-Menü): Modelle als glTF/GLB nach `assets/custom/models/`,
  Materialien aus Texturen (Farbe, Normal, Rauheit, Metall, AO, Height) nach
  `assets/custom/materials/`.

## Grenzen

- Jeder Boss kann pro Spielstand nur einmal besiegt werden und je Gebiet nur einmal stehen.
- OBJ und FBX lassen sich nicht importieren.
- Bestehende Requisiten im Generator-Code möglichst nicht verschieben, sonst findet die
  Änderungsdatei sie nicht mehr (das Spiel warnt und überspringt die Änderung).

## Dateien

- `scripts/level_editor.gd`, `scripts/editor/` – der Editor
- `scripts/world/level_edits.gd` – Änderungen anwenden
- `scripts/world/level_events.gd`, `level_volume.gd` – Auslöser und Aktionen
- `scripts/world/mat_lib.gd`, `assets/shaders/editor_mat.gdshader` – Materialien
- `maps/` – gespeicherte Änderungen (mit committen), `assets/custom/` – Importe
