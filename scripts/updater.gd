extends Node
# Auto-Update über Git: prüft im Hintergrund, ob auf dem Server neuere Commits liegen.
# Ein Klick im Hauptmenü beendet das Spiel, führt "git pull" aus und startet es neu.
# Eigene Änderungen, die mit dem Update kollidieren, blockieren das Update.

signal changed

var behind: = 0
var ahead: = 0
var blocked: = ""
var latest: = ""
var checking: = false
var _thread: Thread = null
var _pending: = ""
var _quitting: = false

func _ready():
	var r := _take_result()
	if r == "error":
		_pending = "Das Update ist fehlgeschlagen. Bitte im Projektordner 'git pull' ausführen und die Ausgabe prüfen (update_log.txt im Spielordner)."
	var t := Timer.new()
	t.wait_time = 180.0
	t.autostart = true
	t.timeout.connect(func():
		if not is_inside_tree():
			return
		if get_node_or_null("/root/G") != null and G.main != null and not G.main.in_game:
			check())
	add_child(t)

func _exit_tree():
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()

func has_update() -> bool:
	return behind > 0

func can_apply() -> bool:
	return behind > 0 and blocked == ""

func button_text() -> String:
	if behind <= 0:
		return ""
	return G.t("Update verfügbar (%d)") % behind

func tooltip_text() -> String:
	if latest != "":
		return G.t("Neueste Änderung: ") + latest
	return ""

func take_message() -> String:
	var m := _pending
	_pending = ""
	return m

# Prüfung anstoßen; läuft in einem eigenen Thread, damit das Spiel nicht ruckelt.
func check():
	if checking or _quitting:
		return
	var dir := _project_dir()
	if dir == "":
		return
	checking = true
	_thread = Thread.new()
	_thread.start(_worker.bind(dir))

func _worker(dir: String):
	var res := _inspect(dir)
	call_deferred("_finish", res)

func _finish(res: Dictionary):
	checking = false
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	behind = int(res.get("behind", 0))
	ahead = int(res.get("ahead", 0))
	blocked = String(res.get("blocked", ""))
	if blocked != "":
		blocked = G.t(blocked)
	latest = String(res.get("latest", ""))
	changed.emit()

func _project_dir() -> String:
	var dir := ProjectSettings.globalize_path("res://")
	if OS.has_feature("editor"):
		return dir
	# Exportiertes Spiel: Git-Ordner ist der, in dem die exe liegt.
	dir = OS.get_executable_path().get_base_dir()
	return dir

func _result_path() -> String:
	return ProjectSettings.globalize_path("user://update_result.txt")

func _log_path() -> String:
	return ProjectSettings.globalize_path("user://update_log.txt")

func _take_result() -> String:
	var p := _result_path()
	if not FileAccess.file_exists(p):
		return ""
	var s := FileAccess.get_file_as_string(p).strip_edges()
	DirAccess.remove_absolute(p)
	return s.substr(0, s.find("\n") if s.find("\n") >= 0 else s.length())

func _git(dir: String, args: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute("git", ["-C", dir, "-c", "core.quotepath=false"] + args, out, true)
	return {"code": code, "out": "\n".join(out).strip_edges()}

func _inspect(dir: String) -> Dictionary:
	if OS.execute("git", ["--version"], [], true) != 0:
		return {}
	if _git(dir, ["rev-parse", "--is-inside-work-tree"]).out != "true":
		return {}
	var up := _git(dir, ["rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}"])
	if up.code != 0 or up.out == "":
		return {}
	# Abholen der Server-Änderungen; ohne Netz bleibt der letzte Stand.
	_git(dir, ["fetch", "--quiet"])
	var b := _git(dir, ["rev-list", "--count", "HEAD..@{u}"])
	if b.code != 0:
		return {}
	var res := {"behind": int(b.out), "ahead": 0, "blocked": "", "latest": ""}
	if int(res.behind) <= 0:
		return res
	var a := _git(dir, ["rev-list", "--count", "@{u}..HEAD"])
	res.ahead = int(a.out) if a.code == 0 else 0
	res.latest = _git(dir, ["log", "-1", "--format=%s", "@{u}"]).out
	# Laufende Zusammenführung/Rebase: erst aufräumen.
	var gd := _git(dir, ["rev-parse", "--absolute-git-dir"])
	if gd.code == 0:
		for f in ["MERGE_HEAD", "REBASE_HEAD", "CHERRY_PICK_HEAD", "rebase-merge", "rebase-apply"]:
			if FileAccess.file_exists(gd.out.path_join(f)) or DirAccess.dir_exists_absolute(gd.out.path_join(f)):
				res.blocked = "Eine Zusammenführung oder ein Rebase läuft noch. Bitte zuerst abschließen oder abbrechen."
				return res
	if int(res.ahead) > 0:
		res.blocked = "Du hast eigene Commits, die noch nicht auf dem Server sind."
		return res
	var dirty: = {}
	var st := _git(dir, ["status", "--porcelain", "--untracked-files=all"])
	if st.code != 0:
		res.blocked = "Der Git-Status konnte nicht gelesen werden."
		return res
	for line: String in st.out.split("\n", false):
		if line.length() < 4:
			continue
		var path: String = line.substr(3)
		if line.substr(0, 2).contains("R") and path.contains(" -> "):
			dirty[path.get_slice(" -> ", 0)] = true
			dirty[path.get_slice(" -> ", 1)] = true
		else:
			dirty[path] = true
	var inc := _git(dir, ["diff", "--name-only", "--no-renames", "HEAD..@{u}"])
	var hits: = []
	for f: String in inc.out.split("\n", false):
		if dirty.has(f):
			hits.append(f)
	if hits.size() > 0:
		var shown := hits.slice(0, 3)
		res.blocked = "Du hast eigene Änderungen an Dateien, die das Update ebenfalls ändert: " + ", ".join(shown) + (" …" if hits.size() > 3 else "")
	return res

# Update starten: Hilfsskript schreiben, aufräumen lassen, Spiel beenden.
# Gibt "" zurück, wenn das Update läuft, sonst die Meldung, warum nicht.
func apply() -> String:
	if behind <= 0:
		return G.t("Es gibt kein Update.")
	if blocked != "":
		return blocked
	var dir := _project_dir()
	var exe := OS.get_executable_path()
	var args: Array = []
	if OS.has_feature("editor"):
		args = ["--path", dir]
	var err := ""
	if OS.get_name() == "Windows":
		err = _spawn_windows(dir, exe, args)
	else:
		err = _spawn_unix(dir, exe, args)
	if err != "":
		return err
	_quitting = true
	# Ergebnis-Datei leeren, damit ein alter Fehler nicht angezeigt wird.
	DirAccess.remove_absolute(_result_path())
	get_tree().quit()
	return ""

func _q_unix(s: String) -> String:
	return "'" + s.replace("'", "'\\''") + "'"

func _q_ps(s: String) -> String:
	return "'" + s.replace("'", "''") + "'"

func _spawn_windows(dir: String, exe: String, args: Array) -> String:
	var script := OS.get_temp_dir().path_join("aschenkrone_update.ps1")
	var result := _result_path()
	var log := _log_path()
	var arg_list := "@(" + ", ".join(args.map(func(a): return _q_ps(String(a)))) + ")"
	var ps := "$ErrorActionPreference = 'Stop'\n"
	ps += "try { Wait-Process -Id %d -Timeout 30 -ErrorAction SilentlyContinue } catch {}\n" % OS.get_process_id()
	ps += "Set-Location -LiteralPath %s\n" % _q_ps(dir)
	ps += "$out = & git pull --no-edit 2>&1 | Out-String\n"
	ps += "$code = $LASTEXITCODE\n"
	ps += "if ($code -eq 0) { Set-Content -LiteralPath %s -Value 'ok' -Encoding ascii -NoNewline }\n" % _q_ps(result)
	ps += "else { Set-Content -LiteralPath %s -Value $out -Encoding utf8; Set-Content -LiteralPath %s -Value 'error' -Encoding ascii -NoNewline }\n" % [_q_ps(log), _q_ps(result)]
	ps += "Start-Process -FilePath %s -ArgumentList %s -WorkingDirectory %s\n" % [_q_ps(exe), arg_list, _q_ps(dir)]
	var f := FileAccess.open(script, FileAccess.WRITE)
	if f == null:
		return G.t("Das Update-Skript konnte nicht geschrieben werden.")
	f.store_string(ps)
	f.close()
	var pid := OS.create_process("powershell.exe", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script])
	if pid <= 0:
		return G.t("Das Update konnte nicht gestartet werden.")
	return ""

func _spawn_unix(dir: String, exe: String, args: Array) -> String:
	var script := OS.get_temp_dir().path_join("aschenkrone_update.sh")
	var result := _result_path()
	var log := _log_path()
	var cmd := _q_unix(exe)
	for a in args:
		cmd += " " + _q_unix(String(a))
	var sh := "#!/bin/sh\n"
	sh += "while kill -0 %d 2>/dev/null; do sleep 0.5; done\n" % OS.get_process_id()
	sh += "cd %s || exit 1\n" % _q_unix(dir)
	sh += "if git pull --no-edit > %s 2>&1; then\n" % _q_unix(log)
	sh += "\tprintf ok > %s\n" % _q_unix(result)
	sh += "else\n"
	sh += "\tprintf error > %s\n" % _q_unix(result)
	sh += "fi\n"
	sh += "exec %s\n" % cmd
	var f := FileAccess.open(script, FileAccess.WRITE)
	if f == null:
		return G.t("Das Update-Skript konnte nicht geschrieben werden.")
	f.store_string(sh)
	f.close()
	OS.execute("chmod", ["+x", script], [], true)
	var pid := OS.create_process("/bin/sh", [script])
	if pid <= 0:
		return G.t("Das Update konnte nicht gestartet werden.")
	return ""
