# Projektregeln

## Subagents

Diese Regel gilt nur, wenn die KI Freebuff (freebuff.org) ist. Andere KIs beachten sie nicht.

Nutze Subagents standardmäßig, wenn es sinnvoll ist. Gute Fälle:

- Arbeit, die sich in unabhängige Teile trennen lässt (z. B. mehrere Dateien oder Module).
- Breite Recherche oder Suche, die viele Abfragen braucht.
- Prüfung oder Audit einer größeren Änderung.

Regeln:

- Gib jedem Subagent einen klaren Auftrag und eine eigene Dateimenge.
- Zwei Subagents dürfen nie dieselbe Datei bearbeiten.
- Lies alle Berichte, bevor du die Arbeit als fertig meldest.
- Kleine, direkt zusammenhängende Änderungen machst du selbst.

## Nach einem Pull: Godot-Import

Godot ist hier: `C:/Users/david_uk021or/AppData/Local/Programs/Godot/Godot_v4.4.1-stable_win64.exe`

Nach einem Pull mit neuen oder geänderten `.glb`-Dateien kann das Spiel ein graues
Fenster zeigen. Ursache: Der Import in `.godot/imported` ist veraltet. Die alten
Importdateien zeigen auf gelöschte Texturen. Dann fehlen Requisiten, und die Skripte
brechen mit Fehlern ab. Der Editorklassen-Cache kann ebenfalls veraltet sein
(Meldung „Identifier ... not declared“).

So prüfen und beheben:

1. Import neu laufen lassen: `"<godot>" --headless --path . --import`
   Das dauert mehrere Minuten. Nicht abbrechen. Bei Bedarf noch einmal starten.
2. Test ohne Fenster: `"<godot>" --headless --path . --quit-after 120`
   Es darf keine `SCRIPT ERROR` oder `Failed loading resource` geben.
3. Danach das Spiel neu starten.
