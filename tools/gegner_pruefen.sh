#!/bin/bash
# Prüfwerkzeuge für Gegner-Modelle. Aufruf im Projektordner:
#   tools/gegner_pruefen.sh import
#   tools/gegner_pruefen.sh studio knight,archer [/tmp/gg_name]
#   tools/gegner_pruefen.sh ingame knight [/tmp/gg_name]
#   tools/gegner_pruefen.sh fps
# "import" läuft unter einer Sperre, damit sich mehrere Läufe nicht in die Quere kommen.
set -u
GODOT=/Users/davidfeil/Applications/Godot.app/Contents/MacOS/Godot
cd "$(dirname "$0")/.." || exit 1
case "${1:-}" in
import)
	LOCK=/tmp/gegner_godot_import.lock
	while ! mkdir "$LOCK" 2>/dev/null; do sleep 2; done
	trap 'rmdir "$LOCK" 2>/dev/null' EXIT
	"$GODOT" --headless --path . --import 2>&1 | tail -3
	;;
studio)
	OUT="${3:-/tmp/gg_pruef}"
	"$GODOT" --path . --resolution 1280x720 -- --test=gegner_shot --modus=studio --typ="${2:?Typen angeben}" --out="$OUT" 2>&1 | grep -E 'SHOT|ERROR|SCRIPT|WARNING: Ruestung|Modell'
	;;
ingame)
	OUT="${3:-/tmp/gg_pruef}"
	AREA="${4:-testland}"
	SPAWN="${5:-x_beginn}"
	"$GODOT" --path . --resolution 1280x720 -- --test=gegner_shot --modus=ingame --typ="${2:?Typen angeben}" --out="$OUT" --area="$AREA" --spawn="$SPAWN" 2>&1 | grep -E 'SHOT|INGAME|ERROR|SCRIPT'
	;;
fps)
	"$GODOT" --path . --resolution 1280x720 -- --test=gegner_shot --modus=fps --area="${2:-testland}" --spawn="${3:-x_beginn}" 2>&1 | grep -E 'FPS|SCRIPT'
	;;
*)
	echo "Aufruf: tools/gegner_pruefen.sh import|studio|ingame|fps ..."
	exit 1
	;;
esac
