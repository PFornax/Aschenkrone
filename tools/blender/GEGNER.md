# Gegner und Bosse als Vollmodelle (Remake)

Vorbild ist der **Hohle Soldat** (`tools/blender/hollow.py` -> `assets/models/hollow/`).
Er wurde zuletzt umgebaut und ist die Messlatte: echtes Vollmodell aus `figur.py` (Körper + Kleidung +
Rüstung in einem Netz, eigene 2K-Textur mit Albedo, Normal, ORM), dazu Umhang und/oder Schöße als
Stoff für `ClothSim`. Die alten Gegner bestanden aus lose zusammengesteckten Rüstungsteilen
(`armory.glb`, Farbpalette) und wirkten dadurch plastikhaft.

## Ablauf

1. Vorlage wählen und nach `tools/blender/<name>.py` kopieren, `start("<name>", BAU)` anpassen:
   - `hollow.py`: leichter Fußsoldat (Wams, Leder, Kettenfetzen, Eisenhut, kurzer Umhang)
   - `ritter.py`: schwere Plattenrüstung (Helm, Harnisch, Schienen, langer Umhang)
   - `koloss.py`: massiger Koloss (dicke Platten, schwerer Gang)
   - `hexer.py`: Robe, Kapuze, Zauberstab-Träger
   - `assassine.py`: enges Leder, Kapuze, Wurfmesser, Mantelschöße
2. Farbe/Palette, Kopfbedeckung, Rüstungsdetails, Stoffteile (Umhang/Schöße) und Silhouette anpassen.
   Immer `schoss(...)` und/oder `umhang(...)` verwenden, damit der Gegner Stoffphysik hat.
3. Bauen (schreibt in `assets/models/<name>/`):

   ```
   cd tools/blender
   ASS_PX=1024 FIGUR_ZIEL= /opt/homebrew/bin/blender -b --python <name>.py
   ```

   `ASS_PX`: 1024 für normale Gegner, 1536 für Minibosse, 2048 für Bosse.
   Dauer bei 2048 rund 20 s.
4. Importieren und ansehen:

   ```
   tools/gegner_pruefen.sh import
   tools/gegner_pruefen.sh studio <name>
   tools/gegner_pruefen.sh ingame <name> /tmp/gg_<name> <gegend> <glutmal>
   ```

   `studio` zeigt das Modell neutral auf dunklem Grund (`/tmp/gg_pruef/studio_<name>.png`).
   `ingame` stellt den Spieler in der Testgegend vor den Gegner und speichert ein Bild wie im Spiel
   (`/tmp/gg_<name>/ingame_<name>.png`). Ohne Gegendangabe wird `testland` (Grünland) benutzt; dort stehen
   alle normalen Gegner. Bosse stehen in ihrer eigenen Gegend (z. B. `vorstadt`/`v_glocke` für Vharok,
   `gruft`/`g_mutter` für Seraphine, `mond`/`m_teich` für Isolde, `felder`/`f_prinz` für Corvin,
   `sturm`/`s_thron` für Aldric, `wald`/`w_klinge` für Ren, `gipfel`/`p_zwillinge` für die Zwillinge,
   `kluft`/`k_torre` für die Wache, `friedhof`/`t_grab` für Wendel, `riss`/`r_ende` für den Blitzgeist).
5. Bildrate prüfen (nur mit Erlaubnis, nicht während parallel andere Agenten bauen):

   ```
   tools/gegner_pruefen.sh fps
   ```

   Ausgabe `FPS avg=.. worst_ms=..`. Ist-Wert ohne neue Modelle: avg ≈ 64, worst ≈ 21 ms.
   Keine merkbare Verschlechterung erlauben.

## Einhängen ins Spiel

`scripts/enemy.gd` hat die Tabelle `VOLLMODELLE` (Gegnerart -> Modellname). Sobald
`assets/models/<name>/<name>.gltf` existiert und importiert ist, benutzt die Gegnerart automatisch
dieses Modell (sonst weiter die alte Rüstung). Bei Bossen und Arten mit besonderen Körperteilen die
zugehörige Kit-Datei (`scripts/bosses/<id>.gd`) anpassen: `look()`, `ready()`, `hide_pieces(...)`,
`rig.body.material_override` (bei Vollmodellen ist der sichtbare Körper `rig.pieces[0]`, nicht `rig.body`),
`attach(...)` bleibt für Anbauten nutzbar.

## Regeln

- Jeder Agent fasst nur seine eigenen Dateien an: `tools/blender/<name>.py`, `assets/models/<name>/`
  und (falls für seinen Boss zugewiesen) `scripts/bosses/<id>.gd`.
- Gemeinsame Dateien (`scripts/lib.gd`, `scripts/rig.gd`, `scripts/enemy.gd`, `scripts/enemy_data.gd`,
  `scripts/cloth_sim.gd`, `CREDITS.txt`, `_t/gegner_shot.gd`, `tools/gegner_pruefen.sh`) nicht ändern;
  nötige Änderungen im Bericht nennen.
- Die Figur muss mit allen vorhandenen Animationen funktionieren (Skelett ist dasselbe), Waffen und
  Schilde setzt das Spiel weiter über `weapon`, `weapon2`, `shield`, `bow` aus den Daten.
- Stoffnetze immer `stoff_umhang` / `stoff_schoss` nennen (dafür sind Kapseln und Form in
  `scripts/cloth_sim.gd` hinterlegt).
- Texturen nicht übertreiben: 1024 px reicht für Fußvolk.
