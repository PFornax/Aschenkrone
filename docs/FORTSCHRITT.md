# Umsetzungsplan und Fortschritt: große Überarbeitung

Status: `Nicht begonnen` · `In Arbeit` · `Implementiert` · `Getestet` · `Abgeschlossen` (von Pascal abgenommen)

## 1. Was die Analyse ergeben hat

| Bereich | Wie es heute gebaut ist | Folge für die Umsetzung |
|---|---|---|
| Welt | Jedes Gebiet wird einzeln geladen (`Areas.build`). Alle acht Portale stehen im Aschenhort. | Gebiete bekommen direkte Übergänge. Die Hort-Portale werden Abkürzungen, die sich erst nach dem Weg öffnen. |
| Schaden | `actor.gd` reicht das Angriffs-Wörterbuch bis zu `receive_hit` durch. Geschoss, Druckwelle und Bodenschlag tun das nur teilweise. | Schadensart wird ein Feld dieses Wörterbuchs, kein zweites System. |
| Waffen | 15 Waffen, zwei Schlagfolgen (Schwert, Groß). Die Kunst hängt am Zauber, nicht an der Waffe. | Schlagfolgen je Klasse, eigene Waffenkunst je Waffe auf einer eigenen Taste. |
| Bosse | Gemeinsamer Rahmen `boss.gd`, je Boss ein Baukasten in `scripts/bosses/`. Alle nutzen dieselben drei Hiebe. | Eigene Angriffe in den Baukästen. Schutz beim Aufladen läuft über `receive_hit` und endet mit dem Angriff. |
| Runen | Wer im Bosskampf stirbt, verliert die Runen am Nebeltor, also draußen. | Ablage in der Arena, vom Eingang erreichbar. |
| Speichern | Neue Felder ergänzen alte Spielstände automatisch. | Alte Spielstände bleiben gültig. |

## 2. Reihenfolge

Sortiert nach technischer Abhängigkeit, dann Wirkung im Spiel, dann Risiko.

1. **Paket A, Grundsysteme:** Schadensarten zuerst, weil Waffen, Gegner und Bosse darauf aufbauen.
2. **Paket B, Bosse:** Fehler, zweite Phasen, eigene Angriffe, Lebenspunkte.
3. **Paket C, Waffen:** Modelle, Haltung, Waffenkünste, eine Waffe je Klasse und Gebiet.
4. **Paket D, Welt:** Verbindungen, Pflanzen je Biom, Hundert-Tage-Felder.
5. **Paket E, Zugänge und Endgame:** Bosszugänge, Blitzgeist, neues Gebiet.

## 3. Fortschritt

| Nr. | Aufgabe | Status |
|---|---|---|
| A1 | Schadensarten, Schwächen, Resistenzen | Getestet |
| A2 | Sprint ohne Ausdauer außerhalb von Kämpfen | Getestet |
| A3 | Helligkeit | Getestet |
| A4 | Verkaufen bei Händlern | Getestet |
| A5 | Entwicklermodus: Geheimnisse, Creative-Inventar, Boss- und Zustandstest | Getestet |
| B1 | Henker: Tod | Getestet |
| B2 | Vharok: Stacheln aus der Glocke | Getestet |
| B3 | Seraphine: Wandhände, Körper Phase 2, Knochenhand, Tod | Getestet |
| B4 | Isolde: Eiskristall beim Aufladen | Getestet |
| B5 | Ren: Arena, Blitz, Auflösung | Getestet |
| B6 | Corvin: neues Modell | Getestet |
| B7 | Aldric: Parry-Anzeige, Sichtbarkeit Phase 3, Gravitationsfeld | Getestet |
| B8 | Eigene Angriffsmuster für Bosse und Gegner | Getestet |
| B9 | Lebenspunkte der Bosse | Getestet |
| C1 | Waffenmodelle | Nicht begonnen |
| C2 | Haltung der Waffe | Nicht begonnen |
| C3 | Waffenkünste, Schlagfolgen, Attribut-Multiplikator | Nicht begonnen |
| C4 | Eine Waffe je Klasse und Gebiet | Nicht begonnen |
| D1 | Zusammenhängende Welt | Nicht begonnen |
| D2 | Pflanzen und Stimmung je Biom | Nicht begonnen |
| D3 | Hundert-Tage-Felder, Windmühle, Wasser | Nicht begonnen |
| D4 | Mehr zu entdecken in den Gebieten | Nicht begonnen |
| E1 | Runen in der Arena | Nicht begonnen |
| E2 | Abwechslungsreiche Bosszugänge | Nicht begonnen |
| E3 | Blitzgeist und neues Gebiet | Nicht begonnen |

## Stand Paket A (Grundsysteme)

Neue Dateien: `scripts/damage.gd` (Schadensarten, Resistenzen), `scripts/trade.gd` (Verkaufen), `scripts/devmenu.gd` (Entwicklermenü).
Getestet: headless mit kurzem Testskript (Schadensfaktoren, Kampferkennung, Verkauf, Helligkeit, Menüs öffnen). Noch nicht am PC angespielt.
Behoben: Der Talisman "Ring der letzten Glut" aus der Gruft-Truhe war nirgends definiert.

## Stand Paket B (Bosse)

Unangreifbar nur während bestimmter Aufladeangriffe (`ward` im Angriff, `boss.gd`), mit sichtbarem Zeichen. Neue Modelle: `assets/models/boss_extra.glb` (`tools/blender/boss_extra.py`).
Getestet mit Einzelbildern unter Software-Rendering. Noch nicht am PC gespielt: Balance, Takt der neuen Angriffe, Wirkung des Schwerkraftfelds.
