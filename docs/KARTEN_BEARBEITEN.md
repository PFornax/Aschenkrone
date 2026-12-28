# Level im Editor bearbeiten

Jedes Gebiet wird weiter aus Code erzeugt (`scripts/world/areas*.gd` über
`Areas.build`). Kleine Handänderungen machst du im eigenen Level-Editor. Sie werden
getrennt vom Code in einer kleinen Datei gespeichert: `maps/<gebiet>_edits.json`. Das
Spiel baut das Gebiet aus dem Code und legt die Änderungen beim Laden darüber. Eine
Codeänderung löscht die Änderungen nicht.

## 1. Level-Editor starten

Im Spiel: **Einstellungen → Werkzeuge → Level-Editor  ›** (aus dem Titelmenü oder aus
dem Pausenmenü). Das Spiel wird vorher gespeichert.

Alternativ direkt:

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --path . res://level_editor.tscn
```

Oder in Godot `level_editor.tscn` öffnen und `F6` drücken.

## 2. Ablauf

1. Startbildschirm: Gebiet anklicken. Das Level wird wie im Spiel aus dem Code gebaut
   (ohne Nebel/Partikel) und die gespeicherten Änderungen sind angewendet.
2. Kamera: Rechte Maustaste halten + Maus = umsehen, `W`/`A`/`S`/`D` = fliegen,
   `Q`/`E` = runter/hoch, `Shift` = schneller, Mausrad = Flugtempo.
3. Objekt mit Linksklick auswählen. Pfeile ziehen (`X` rot, `Y` grün, `Z` blau) =
   verschieben. Rechts im Panel Größe mit `−` / `+` / `Zurücksetzen` ändern.
4. Links im Asset-Browser suchen, Asset anklicken und **„In die Szene setzen“**
   (oder Doppelklick). Es landet vor der Kamera bzw. auf der Fläche darunter unter
   `deco/` und ist danach ausgewählt.
5. **„Speichern“** (oder `Strg`/`Cmd` + `S`) schreibt die Unterschiede zum Generator in
   `maps/<gebiet>_edits.json`:

   | Abschnitt | Inhalt |
   |---|---|
   | `moved` | Objekt-Kennung → neue Position (`p`), Drehung (`r`), Größe (`s`) |
   | `removed` | Kennungen gelöschter Objekte aus dem Generator |
   | `added` | Neue Assets (`scene`, `child`, Position, Drehung, Größe) |

6. **„Level wechseln“** führt zurück zur Gebietsauswahl (fragt vorher, wenn es
   ungespeicherte Änderungen gibt). **„Zum Spiel“** startet das Spiel
   (`main.tscn`, fragt ebenfalls vorher).

## 3. Was der Editor zeigt

- Kein Nebel/Volumetric-Fog im Editor (das Spiel erzeugt seine Atmosphäre selbst).
  Partikel, Nebelvolumen, MultiMeshes und Laufzeit-Spielknoten (Hebel, Tore, Gegner,
  Glutmale …) werden ausgeblendet oder entfernt.
- Kollisionsformen und reine Kollisionskörper sind ausgeblendet.
- Jedes bearbeitbare Objekt (direkte Kinder von `nav/` und `deco/`) trägt im Meta-Feld
  `edit_key` eine inhaltsbasierte Kennung (Gruppe, Klasse, Lage, Mesh-/Formdaten).

## 4. Wichtig für Code-Änderungen (KI)

- Struktur, Gegner, Rätsel, Türen und neue Gebiete weiter im Generator-Code ändern –
  nicht in `_edits.json`.
- Bestehende Requisiten im Generator möglichst nicht verschieben oder umbenennen, sonst
  findet die Änderungsdatei sie nicht mehr (das Spiel gibt dann eine Warnung aus und
  überspringt die Änderung). Neue Requisiten einfach ergänzen: sie lassen sich beim
  nächsten Öffnen im Editor verschieben.
- Marker/Gameplay (Gegner, Truhen, Hebel, Rätsel) sind nicht Teil des Editors; sie
  stehen weiter im Code.
- `Areas.build_edit_base(gebiet)` erzeugt die Basis mit angewendeten Änderungen (ohne
  Kamera-Wände, Mesh-Zusammenfassung und Laufzeit-Nebel). `Areas.build(gebiet)` ist der
  Spielpfad: Generator → `LevelEdits.assign_keys` → `LevelEdits.apply` →
  `CameraWalls.build` → `optimize` → `Gfx`.

## 5. Dateien

- `level_editor.tscn`, `scripts/level_editor.gd` – der Level-Editor.
- `scripts/world/level_edits.gd` – Kennungen, Editor-Ansicht aufräumen,
  Vergleich/Speichern, Anwenden zur Laufzeit.
- `maps/<gebiet>_edits.json` – gespeicherte Handänderungen (wird versioniert).
