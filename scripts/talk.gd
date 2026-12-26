class_name Talk
# Dialogbäume. Knoten: {"n": Sprecher, "l": Zeilen, "o": [[Antwort, Folgeknoten, Effekt?], ...]}
# Folgeknoten: "" beendet, "smith"/"shop" öffnet Handel, "attack" macht feindlich.

static func _n(n: String, l: Array, o: Array = []) -> Dictionary:
	return {"n": n, "l": l, "o": o}

static func _f(f: String) -> bool:
	return G.flag(f)

static func _mark(f: String) -> Callable:
	return func(): G.set_flag(f)

static func _give(kind: String, value, label: String) -> Callable:
	return func(): G.main.give(kind, value, label)

static func _do(list: Array) -> Callable:
	return func():
		for c in list:
			c.call()

static func _adv(q: String, s: int) -> Callable:
	return func(): Quests.advance(q, s)

static func _take(item: String) -> Callable:
	return func(): Items.take(item)

# Belohnung nur einmal.
static func _once(flag: String, list: Array) -> Callable:
	return func():
		if G.flag(flag):
			return
		G.set_flag(flag)
		for c in list:
			c.call()

static func node(id: String, key: String) -> Dictionary:
	var d: Dictionary = {}
	match id:
		"hueterin": d = _hueterin(key)
		"schmied": d = _schmied(key)
		"kraemer": d = _kraemer(key)
		"mira": d = _mira(key)
		"gawen": d = _gawen(key)
		"morwen": d = _morwen(key)
		"orin": d = _orin(key)
		"lenz": d = _lenz(key)
		"agathe": d = _agathe(key)
		"konrad": d = _konrad(key)
		"lene": d = _lene(key)
		"tobias": d = _tobias(key)
		"hedda": d = _hedda(key)
		"sayo": d = _sayo(key)
		"falk": d = _falk(key)
		"anselm": d = _anselm(key)
		"astrid": d = _astrid(key)
		"ruprecht": d = _ruprecht(key)
	if d.is_empty():
		d = _n("", ["…"])
	if key == "start":
		d.o = d.o.duplicate()
		d.o.append(["Lebwohl.", ""])
		d.o.append(["[Die Waffe ziehen]", "bedrohen"])
	return d

# Sicherheitsabfrage vor jedem Angriff.
static func threat(id: String) -> Dictionary:
	var name: String = Npc.LOOK[id].name
	return _n(name, [Npc.LOOK[id].get("threat", "Was … was hast du vor? Leg das weg.")], [
		["Die Waffe wegstecken.", ""],
		["[Angreifen]", "attack"]])

static func _hueterin(k: String) -> Dictionary:
	var n = "Elsbeth"
	match k:
		"start":
			var o = []
			if Quests.stage("atem") == 1 and Items.count("zaehlschnur") > 0:
				o.append(["Lene hat mir diese Schnur gegeben.", "schnur"])
			return _n(n, Story.talk("hueterin")[1], o)
		"schnur":
			return _n(n, ["Das sind Seraphines Knoten. Sie hat sie mit den Zähnen festgezogen, wenn die Finger zu müde waren.",
				"Wenn das Mädchen weiterzählt, wird sie wie meine Schwester. Jemand muss ihr etwas anderes geben.",
				"Ich habe Liora jede Nacht dasselbe Lied gesungen. Zählen kann man es nicht. Man kann es nur singen."], [
				["Gib mir das Lied. Ich bringe es ihr.", "lied", _once("atem_lied", [_take("zaehlschnur"), _give("use", "wiegenlied", "Lioras Wiegenlied"), _adv("atem", 2)])],
				["Sag ihr selbst, was du denkst.", "selbst"]])
		"lied":
			return _n(n, ["Hier. Die zweite Strophe habe ich vergessen. Sag ihr, sie darf eine eigene erfinden."])
		"selbst":
			return _n(n, ["Ich kann diese Glut nicht verlassen. Ich kann hier nur sitzen und hoffen, dass jemand läuft."])
	return {}

static func _schmied(k: String) -> Dictionary:
	var n = "Brunhold"
	match k:
		"start":
			return _n(n, Story.talk("schmied")[1], [["Zeig mir deinen Amboss. (Schmieden)", "smith"], ["Der Riegel am Tor – bereust du ihn?", "riegel"]])
		"riegel":
			return _n(n, ["Jeden Tag. Also die ganze Zeit."], [
				["Du hast ihn nicht vorgelegt. Das war ich.", "troest", _once("brunhold_trost", [_give("glut", 2, "2 Glutsteine")])],
				["Gutes Eisen hält. Auch gegen Kinder.", "kalt"]])
		"troest":
			return _n(n, ["… Dann sind wir zu zweit. Nimm die. Ich habe sie aufgehoben für jemanden, der es wert ist. Vielleicht bist du es."])
		"kalt":
			return _n(n, ["Raus aus meiner Schmiede. Du kannst wiederkommen, wenn du gelernt hast, leiser zu sein."])
	return {}

static func _kraemer(k: String) -> Dictionary:
	var n = "Oswin"
	match k:
		"start":
			var o = [["Zeig mir deine Waren. (Handel)", "shop"]]
			if _f("boss_prinz") and not _f("oswin_oel"):
				o.append(["Sechzig Seelen in Erlenbach. Dein Öl.", "oel"])
			return _n(n, Story.talk("kraemer")[1], o)
		"oel":
			return _n(n, ["Leise! … Ja. Ich habe geliefert. Was willst du? Geld? Ich habe nur Geld."], [
				["Gib es den Lebenden. Fang bei Hedda an.", "buss", _once("oswin_oel", [_mark("oswin_busse"), _give("use", "heimstein", "Heimkehrglut")])],
				["Gib es mir, und ich schweige.", "erpresst", _once("oswin_oel", [_give("runes", 4000, "4000 Runen")])]])
		"buss":
			return _n(n, ["Alles? … Gut. Alles. Vielleicht kann ich danach eine Stunde schlafen. Nimm das, für den Weg."])
		"erpresst":
			return _n(n, ["Natürlich. Jeder hat seinen Preis. Ich habe deinen gerade gekauft."])
	return {}

static func _mira(k: String) -> Dictionary:
	var n = "Mira"
	match k:
		"start":
			var o = [["Was hast du gerettet? (Handel)", "shop"]]
			if Quests.stage("glocke") == 5 and Items.count("gloeckchen") > 0:
				o.append(["Lenz schickt mich. Hier ist der Klöppel.", "kloeppel"])
			return _n(n, Story.talk("mira")[1], o)
		"kloeppel":
			return _n(n, ["Das ist der Klöppel der Essensglocke. Vater hat sie geläutet, bevor er Wächter wurde.",
				"Wenn ich läute, hört er es vielleicht. Dort, wo er jetzt ist. Soll ich?"], [
				["Läute. Sie sollen heimkommen.", "laeuten", _once("glocke_fertig", [_take("gloeckchen"), _give("weapon", "bellstaff", "Glockenstab"), _give("glut", 3, "3 Glutsteine"), _adv("glocke", Quests.DONE)])],
				["Noch nicht.", ""]])
		"laeuten":
			return _n(n, ["… Einmal. Nur einmal.", "Hörst du? Er antwortet nicht. Er muss nicht mehr.",
				"Nimm seinen Priesterstab. Ich will nichts mehr behalten, was nach Glocke klingt."])
	return {}

static func _gawen(k: String) -> Dictionary:
	var n = "Sir Gawen"
	var q = Quests.stage("schwur")
	match k:
		"start":
			var o = [["Zeig mir deine Ausrüstung. (Handel)", "shop"]]
			if _f("boss_frost") and q == 0:
				o.append(["Was wolltest du Isolde sagen?", "ring_frage"])
			if q >= 2 and q < Quests.DONE and Items.count("isoldering") > 0:
				o.append(["[Ring übergeben] Er war im Schnee.", "ring"])
			return _n(n, Story.talk("gawen")[1], o)
		"ring_frage":
			return _n(n, ["Dass ich warte. Nichts Großes. Ein Feigling hat keine großen Sätze.",
				"Sie trug einen Ring von mir. Nein – sie hat ihn nie getragen. Wenn er noch im Garten liegt …"], [
				["Ich suche ihn.", "such", _adv("schwur", 1)],
				["Lass die Toten liegen.", ""]])
		"such":
			return _n(n, ["Frag den alten Gärtner Tobias. Der hebt alles auf, was in seinem Garten liegt."])
		"ring":
			return _n(n, ["I. und G. Nach der Wache.", "… Die Wache ist vorbei, nicht wahr? Du hast sie beendet. Dann darf ich jetzt."], [
				["Trag ihn für sie beide.", "trag", _once("schwur_fertig", [_take("isoldering"), _mark("gawen_frei"), _give("armor", "gawen", "Sonnenritter-Harnisch"), _give("ring", "lebensring", "Herzstein"), _adv("schwur", Quests.DONE)])],
				["Behalte ihn noch nicht. Ich überlege.", ""]])
		"trag":
			return _n(n, ["Er passt nicht mehr. Ich habe dicke Finger bekommen.", "Nimm meine Paraderüstung. Und das hier. Ich brauche kein zweites Herz."])
	return {}

static func _morwen(k: String) -> Dictionary:
	var n = "Morwen"
	var q = Quests.stage("stern")
	match k:
		"start":
			var o = [["Lehre mich. (Handel)", "shop"]]
			if q == 0:
				o.append(["Liora hat nach Sternen gefragt. Gibt es welche?", "sterne"])
			if q == 4 and Items.count("sternglas") > 0:
				o.append(["[Sternenglas zeigen]", "glas"])
			return _n(n, Story.talk("morwen")[1], o)
		"sterne":
			return _n(n, ["Du fragst das mich? Ich habe den Himmel angenagelt. Ich weiß nicht mehr, was dahinter ist.",
				"Auf dem Sonnensteig sitzt eine Frau, die es wissen könnte. Astrid. Sie hat gesagt, mein Ritual sei dumm. Sie hatte recht."], [
				["Ich suche sie.", "", _adv("stern", 1)],
				["Vielleicht ist Dunkelheit einfach leer.", "leer"]])
		"leer":
			return _n(n, ["Dann lass sie nicht fragen. Lügen können wir alle."])
		"glas":
			return _n(n, ["… Da. Siehst du? Eins, zwei. Hunderte.",
				"Wenn die Krone fällt, kann man das Kind nicht einfach ins Dunkel legen. Man kann es unter die Sterne legen. Und die Sonne freilassen, statt sie nur sinken zu lassen."], [
				["Zeig mir wie.", "rit", _once("stern_fertig", [_mark("end_stern"), _give("spell", "glutnova", "Glutnova"), _adv("stern", Quests.DONE)])],
				["Ich brauche noch Zeit.", ""]])
		"rit":
			return _n(n, ["Halte das Glas, wenn du die Krone nimmst. Mehr ist es nicht.", "Zum ersten Mal verlange ich nichts dafür. Sag es niemandem."])
	return {}

static func _orin(k: String) -> Dictionary:
	var n = "Meister Orin"
	match k:
		"start":
			return _n(n, Story.talk("orin")[1], [["Schmiede mit mir. (Schmieden)", "smith"], ["Erzähl mir vom Hammer.", "hammer"]])
		"hammer":
			return _n(n, ["Ein Hammer weiß nicht, was er zerschlägt. Der Schmied schon. Darum weine ich und er nicht."], [
				["Du hast ihm nur gehorcht.", "gehorcht"],
				["Dann schlag jetzt richtig.", "schlag", _once("orin_dank", [_give("glut", 2, "2 Glutsteine")])]])
		"gehorcht":
			return _n(n, ["Das sagen alle. Ganze Reiche sind an diesem Satz verbrannt."])
		"schlag":
			return _n(n, ["Ha! Das ist ein Wort. Da, für deine Klinge."])
	return {}

static func _lenz(k: String) -> Dictionary:
	var n = "Der alte Lenz"
	match k:
		"start":
			var o = [["Erzähl mir eine Geschichte.", "geschichte"]]
			if Quests.stage("glocke") == 4:
				o.append(["Du warst Vharoks Läutgehilfe. Agathe nennt deinen Namen.", "klopp"])
			var l = ["Setz dich! Setz dich. Ich erzähle für einen Becher. Becher habe ich keine mehr, also erzähle ich umsonst. Ein Verlust."]
			if _f("boss_glocke"):
				l = ["Die große Glocke schweigt. Ich habe mir die Ohren gewaschen, um sicher zu sein."]
			return _n(n, l, o)
		"geschichte":
			return _n(n, ["Es war einmal ein König, der konnte keine Nacht ertragen. Also verbot er sie.",
				"Die Leute jubelten. Keine Lampen mehr! Am zehnten Tag jubelte keiner. Am hundertsten brannte das Stroh von selbst.",
				"Die Moral? Wer nie Gute Nacht sagt, sagt auch nie Guten Morgen."], [
				["Und du? Was hast du getan?", "ich"],
				["Schöne Geschichte.", ""]])
		"ich":
			return _n(n, ["Ich habe geläutet. Als er das Tor schließen ließ, habe ich nicht Alarm geläutet. Ich habe zum Essen geläutet. Aus Gewohnheit."], [
				["Du konntest es nicht wissen.", "troest", _once("lenz_trost", [_give("use", "bitterwurz", "Bitterwurzel")])],
				["Feigling.", "feig"]])
		"troest":
			return _n(n, ["Konnte ich nicht? Na. Heute glaube ich dir. Morgen ist ja keins."])
		"feig":
			return _n(n, ["Ja. Aber ein durstiger. Geh jetzt."])
		"klopp":
			return _n(n, ["Agathe. Die mit dem Brot. Ihr Veit hat mir jeden Morgen eins zugeworfen.",
				"Ich habe den Klöppel der kleinen Glocke behalten. Solange sie stumm ist, muss ich nicht wieder das Falsche läuten."], [
				["Gib ihn Mira. Sie läutet richtig.", "gibt", _once("lenz_kloppel", [_give("use", "gloeckchen", "Klöppel der kleinen Glocke"), _adv("glocke", 5)])],
				["Behalte ihn.", ""]])
		"gibt":
			return _n(n, ["Vharoks Kleine. Gut. Sag ihr: einmal. Dreimal heißt Feuer."])
	return {}

static func _agathe(k: String) -> Dictionary:
	var n = "Agathe"
	var q = Quests.stage("glocke")
	match k:
		"start":
			var o = []
			var l = ["Hast du Veit gesehen? Er wollte nur Mehl holen. Ich halte das Brot warm.", "Es ist sehr lange warm."]
			if q == 0:
				o.append(["Ich kann mich umhören.", "hilfe", _adv("glocke", 1)])
			if q == 3 and Items.count("veit_ring") > 0:
				o.append(["[Ring zeigen] Agathe, Veit ist tot.", "wahr"])
				o.append(["Veit lässt grüßen. Er kommt bald.", "luege"])
			if _f("agathe_wahr"):
				l = ["Ich habe das Brot gegessen. Es war steinhart. Ich habe jedes Stück gegessen."]
			elif _f("agathe_luege"):
				l = ["Bald, hast du gesagt. Ich decke den Tisch. Bald.", "Du kommst doch von ihm? Sag es noch einmal."]
			return _n(n, l, o)
		"hilfe":
			return _n(n, ["Frag Konrad, den Totengräber. Er weiß, wer nicht wiederkommt. Ich habe ihn nie gefragt."])
		"wahr":
			return _n(n, ["… ‚Komm heim, bevor das Brot kalt wird.‘", "Danke. Ich glaube, ich habe es gewusst. Ich wollte nur, dass es jemand sagt.",
				"Lenz, der alte Narr am Aschenhort, hat beim Läuten geholfen. Geh zu ihm. Jemand sollte für Veit läuten."], [
				["Ich gehe zu ihm.", "", _once("agathe_antwort", [_mark("agathe_wahr"), _take("veit_ring"), _give("use", "heilkraut", "Heilkraut"), _give("use", "heilkraut", "Heilkraut"), _give("use", "blutharz", "Blutharz"), _adv("glocke", 4)])]])
		"luege":
			return _n(n, ["Bald. Ja. Ich wusste es.", "Hier, mein Erspartes. Kauf ihm Mehl, wenn du ihn siehst."], [
				["[Das Geld nehmen]", "", _once("agathe_antwort", [_mark("agathe_luege"), _take("veit_ring"), _give("runes", 3500, "3500 Runen"), _adv("glocke", Quests.FAILED)])],
				["Nein. Agathe … er ist tot.", "wahr"]])
	return {}

static func _konrad(k: String) -> Dictionary:
	var n = "Konrad"
	var q = Quests.stage("glocke")
	match k:
		"start":
			var o = []
			if q == 1:
				o.append(["Wo ist Veit, der Bäcker?", "veit"])
			var l = ["Ich grabe. Niemand stirbt, und ich grabe trotzdem. Irgendwann lohnt es sich."]
			if q >= 2:
				l = ["Der Henker geht um die Gräber. Solange er steht, hebe ich nichts aus."]
			if q >= 3:
				l = ["Er lag bei den anderen vom Tor. Ich habe ihm ein Kreuz gemacht. Ein gutes."]
			return _n(n, l, o)
		"veit":
			return _n(n, ["Am Tor. Er wollte Mehl holen, sie wollten rein. Ich habe ihn begraben, mit dem Ring.",
				"Aber der Henker hat sein Lager auf dem Grab. Schaff ihn fort, dann grabe ich."], [
				["Ich kümmere mich um den Henker.", "", _do([_mark("konrad_grab"), _adv("glocke", 2)])],
				["Du hast ihn bestohlen, nicht wahr?", "vorwurf"]])
		"vorwurf":
			return _n(n, ["Ich? Ich stehle von Toten, die sich nicht beschweren. Dieser war zu traurig dafür."], [
				["Verzeih. Ich kümmere mich um den Henker.", "", _do([_mark("konrad_grab"), _adv("glocke", 2)])],
				["Ich glaube dir kein Wort.", "boese"]])
		"boese":
			return _n(n, ["Dann geh. Und nimm deine Worte mit, hier ist genug Dreck."])
	return {}

static func _lene(k: String) -> Dictionary:
	var n = "Lene"
	var q = Quests.stage("atem")
	match k:
		"start":
			var o = []
			var l = ["Pst. Ich zähle. … Nein. Ich versuche nicht zu zählen."]
			if q == 0:
				o.append(["Was zählst du?", "zaehlen"])
			if q == 2 and Items.count("wiegenlied") > 0:
				o.append(["Elsbeth schickt dir ein Lied.", "lied"])
			if q == Quests.DONE:
				l = ["Die zweite Strophe habe ich selbst gemacht. Sie handelt von einer Meisterin, die zu viel gezählt hat."]
			elif _f("lene_zaehlt"):
				l = ["Vierhundertzwölf. Vierhundertdreizehn. Störe nicht."]
			return _n(n, l, o)
		"zaehlen":
			return _n(n, ["Atemzüge. Die Meisterin hat sie auf diese Schnur geknotet. Wenn ich aufhöre, hört vielleicht das Mädchen auf.",
				"Soll ich weitermachen?"], [
				["Gib mir die Schnur. Ich frage Elsbeth.", "schnur", _once("lene_schnur", [_give("use", "zaehlschnur", "Seraphines Zählschnur"), _adv("atem", 1)])],
				["Ja. Jemand muss zählen.", "weiter", _once("lene_antwort", [_mark("lene_zaehlt"), _give("use", "mondtau", "Mondtau"), _give("use", "mondtau", "Mondtau"), _adv("atem", Quests.FAILED)])]])
		"schnur":
			return _n(n, ["Meine Hände sind so leer. Komm bald wieder."])
		"weiter":
			return _n(n, ["Dann danke. Nimm das. Sie braucht es nicht mehr, und ich habe keine Zeit zu trinken."])
		"lied":
			return _n(n, ["‚Die Lampe aus, das Fenster weit, der Abend ist kein Dieb …‘", "Das ist ja ganz kurz. Man kann es nicht zählen.",
				"Ich glaube, ich kann schlafen."], [
				["Schlaf, Lene.", "", _once("atem_fertig", [_take("wiegenlied"), _give("scherbe", 1, "Aschenscherbe: eine Flasche mehr"), _give("spell", "aschenlanze", "Aschenlanze"), _adv("atem", Quests.DONE)])]])
	return {}

static func _tobias(k: String) -> Dictionary:
	var n = "Tobias, Gärtner"
	match k:
		"start":
			var o = []
			var l = ["Die Königin mochte Blumen, die nachts aufgehen. Ich gieße sie noch. Sie warten sehr geduldig."]
			if Quests.stage("schwur") == 1:
				o.append(["Hast du einen Ring im Schnee gefunden?", "ring"])
			if Quests.stage("mond") == 3:
				o.append(["Hedda will Corvin verzeihen. Gib mir etwas für die Kinder.", "blume"])
			if _f("tobias_beraubt"):
				l = ["Nimm, was du willst. Du nimmst ja."]
			return _n(n, l, o)
		"ring":
			return _n(n, ["Habe ich. Er gehört einer, die nicht wiederkommt. Wofür?"], [
				["Für den Mann, dem sie ihn schuldet.", "ja", _once("tobias_ring", [_give("use", "isoldering", "Isoldes Ring"), _adv("schwur", 2)])],
				["Er ist Silber. Ich verkaufe ihn.", "nein"],
				["Gib ihn her, alter Mann.", "raub", _once("tobias_ring", [_mark("tobias_beraubt"), _give("use", "isoldering", "Isoldes Ring"), _adv("schwur", 2)])]])
		"ja":
			return _n(n, ["Gawen. Der sitzende Ritter. Er hat stundenlang auf meiner Bank gesessen und nichts gesagt. Ich habe ihn gemocht."])
		"nein":
			return _n(n, ["Dann bleibt er bei mir."])
		"raub":
			return _n(n, ["Hier. Sie hätte dir die Hand abgeschlagen. Ich habe nur eine Gießkanne."])
		"blume":
			return _n(n, ["Kinder. Zwei waren es. Die Kleine kam oft. Den Jungen habe ich nur hinter der Hecke gesehen.",
				"Nimm die Nachtblume. Sie geht erst auf, wenn es Abend wird."], [
				["Ich bringe sie ihnen.", "", _once("tobias_blume", [_give("use", "nachtblume", "Selenes Nachtblume"), _adv("mond", 4)])]])
	return {}

static func _hedda(k: String) -> Dictionary:
	var n = "Hedda"
	var q = Quests.stage("mond")
	match k:
		"start":
			var o = []
			var l = ["Das da war mein Haus. Die Tür steht noch. Ich schließe sie jeden Morgen, damit es nicht zieht."]
			if q == 0:
				o.append(["Wer hat das getan?", "wer"])
			if q == 5 and Items.count("holzpferd") > 0 and Items.count("rensband") > 0 and Items.count("nachtblume") > 0:
				o.append(["[Pferd, Band und Blume zeigen]", "zeigen"])
			if _f("oswin_busse"):
				l.append("Ein Krämer hat mir Geld geschickt. Alles, was er hatte. Ich weiß nicht, wohin damit.")
			if _f("end_mond"):
				l = ["Wenn du sie zusammensetzt, sag dem Jungen, die Tür ist offen."]
			return _n(n, l, o)
		"wer":
			return _n(n, ["Der Prinz. Er hat mich angesehen, als er die Fackel hob. Als wollte er, dass ich ihn mir merke.",
				"Ich will wissen, wer er war, bevor er so wurde. Sonst kann ich ihn nur hassen, und das reicht nicht für immer."], [
				["Ich finde es heraus.", "", _adv("mond", 1)],
				["Hass reicht. Er verdient nichts.", "hass"],
				["Ich habe keine Zeit für Bauern.", "grob"]])
		"hass":
			return _n(n, ["Vielleicht. Frag mich in hundert Tagen. Ach so."])
		"grob":
			return _n(n, ["Nein. Ihr Herren habt nie Zeit. Nur Feuer habt ihr immer."])
		"zeigen":
			return _n(n, ["Ein Spielzeugpferd. Er hat ein Spielzeugpferd gehabt.",
				"Ein Band, das ihm keiner gab. Eine Blume für ein Mädchen. … Er war ein Kind, dem niemand zugesehen hat."], [
				["Kannst du ihm verzeihen?", "verzeih"],
				["Er bleibt ein Mörder.", "moerder"]])
		"moerder":
			return _n(n, ["Ja. Bleibt er. Warum zeigst du mir das dann?"], [
				["Damit du ihn nicht mehr allein hassen musst.", "verzeih"],
				["Das weiß ich auch nicht.", ""]])
		"verzeih":
			return _n(n, ["Nicht für ihn. Für das Mädchen. Sie soll ihren Bruder neben sich haben, wenn es Abend wird.",
				"Nimm alles wieder mit. Setz sie zusammen: den Vater, die Kleine, den Jungen. Einmal."], [
				["Ich verspreche es.", "", _once("mond_fertig", [_mark("end_mond"), _give("ring", "windring", "Windfeder"), _give("runes", 5000, "5000 Runen"), _adv("mond", Quests.DONE)])]])
	return {}

static func _sayo(k: String) -> Dictionary:
	var n = "Sayo"
	var q = Quests.stage("mond")
	match k:
		"start":
			var o = []
			var l = ["Mein Bruder kniet am Schrein der Königin. Wer ihm zu nahe kommt, den schneidet er, bevor er ihn erkennt."]
			if q >= 1 and q <= 2 and not _f("boss_klinge"):
				o.append(["Ren hat den Prinzen unterrichtet. Erzähl mir davon.", "lehrer"])
			if q >= 1 and q <= 2 and _f("boss_klinge"):
				o.append(["Dein Bruder ruht.", "ruht"])
			if _f("sayo_band"):
				l = ["Ich gehe manchmal zum Schrein. Er ist sehr leer. Leer ist gut."]
			elif _f("boss_klinge"):
				l = ["Ich habe kein Schwert mehr gehört. Sag mir, dass er schläft."]
			return _n(n, l, o)
		"lehrer":
			return _n(n, ["Ren ging, als der Junge das erste Dorf anzündete. Er sagte: Ich habe ihm nur gezeigt, wie man trifft.",
				"Er trug ein Band bei sich. Für den Tag, an dem der Junge ein guter Schüler wäre. Lege Ren zur Ruhe, dann gehört es dir."], [
				["Ich gehe zum Schrein.", "", _adv("mond", 2)]])
		"ruht":
			return _n(n, ["Hat er dich pariert? Natürlich. Er hat sogar mich beim Spielen pariert.", "Hier ist das Band. Und seine zweite Klinge. Ich kann sie nicht ansehen."], [
				["Er ging, weil er sich schämte. Nicht vor dir.", "", _once("sayo_band", [_give("use", "rensband", "Rens Schwertband"), _give("weapon", "katana", "Rens Nachtklinge"), _adv("mond", 3)])],
				["Er war schwach, als er ging.", "schwach"]])
		"schwach":
			return _n(n, ["Vielleicht. Nimm das Band. Die Klinge bleibt bei mir, du verdienst sie nicht."], [
				["[Das Band nehmen]", "", _once("sayo_band", [_give("use", "rensband", "Rens Schwertband"), _adv("mond", 3)])]])
	return {}

static func _falk(k: String) -> Dictionary:
	var n = "Falk"
	var q = Quests.stage("jagd")
	match k:
		"start":
			var o = [["Hast du etwas zu verkaufen? (Handel)", "shop"]]
			var l = ["Nicht so laut. Der Wald hört zu, und er petzt."]
			if q == 0:
				o.append(["Was jagst du?", "hirsch"])
			if q == 2:
				o.append(["Der Hirsch liegt still.", "tot"])
			if q == Quests.DONE:
				l = ["Die Vögel sind zurück. Zwei. Immerhin."]
			return _n(n, l, o)
		"hirsch":
			return _n(n, ["Einen Hirsch. Früher war er weiß. Jetzt wächst ihm Asche aus dem Geweih. Er hat meinen Hund genommen."], [
				["Ich erlege ihn.", "", _adv("jagd", 1)],
				["Was zahlst du?", "lohn"],
				["Geh selbst jagen.", "grob"]])
		"lohn":
			return _n(n, ["Meine besten Krüge. Brennen gut."], [["Abgemacht.", "", _adv("jagd", 1)], ["Zu wenig.", ""]])
		"grob":
			return _n(n, ["War ich. Mit Hund. Jetzt ohne."])
		"tot":
			return _n(n, ["Dann ist Bran gerächt. Das war der Hund.", "Nimm. Und die Feder hier, ich laufe nicht mehr so viel."], [
				["Ruh dich aus, Falk.", "", _once("jagd_fertig", [_give("use", "brandkrug", "Brandkrug"), _give("use", "brandkrug", "Brandkrug"), _give("use", "brandkrug", "Brandkrug"), _give("ring", "windring", "Windfeder"), _give("runes", 2500, "2500 Runen"), _adv("jagd", Quests.DONE)])]])
	return {}

static func _anselm(k: String) -> Dictionary:
	var n = "Bruder Anselm"
	var q = Quests.stage("stern")
	match k:
		"start":
			var o = []
			var l = ["Ich steige seit hundert Jahren. Der Gipfel weicht mir aus. Vielleicht gehe ich zu langsam."]
			if q >= 1 and q <= 2 and Items.count("sternkarte") == 0 and not _f("anselm_karte"):
				o.append(["Astrid braucht deine Sternkarte.", "karte"])
			if _f("anselm_karte"):
				l = ["Ohne Karte steige ich leichter. Sonderbar."]
			return _n(n, l, o)
		"karte":
			return _n(n, ["Die Karte ist alles, was mir sagt, dass es oben je Nacht war. Sag mir ehrlich: Wozu?"], [
				["Für ein sterbendes Kind, das im Dunkeln Angst hat.", "ehrlich", _once("anselm_karte", [_give("use", "sternkarte", "Sternkarte"), _adv("stern", 2)])],
				["Der König befiehlt es.", "luege"],
				["Ich zahle 2000 Runen.", "kauf"]])
		"ehrlich":
			return _n(n, ["Dann ist sie bei ihr besser aufgehoben als in meinem Ärmel. Nimm auch den Tee. Er ist bitter."], [
				["Danke, Bruder.", "", _once("anselm_tee", [_give("use", "bitterwurz", "Bitterwurzel")])]])
		"luege":
			return _n(n, ["Der König hat keine Sterne bestellt. Er hat sie abbestellt. Geh."])
		"kauf":
			if G.S.runes < 2000:
				return _n(n, ["Du hast nicht einmal so viel. Und selbst dann würde ich zögern."])
			return _n(n, ["Die Brüder unten haben Hunger. Gut. Aber zähl nicht darauf, dass ich für dich bete."], [
				["[2000 Runen zahlen]", "", _once("anselm_karte", [func(): G.add_runes(0);G.S.runes -= 2000, _give("use", "sternkarte", "Sternkarte"), _adv("stern", 2)])],
				["Doch nicht.", ""]])
	return {}

static func _astrid(k: String) -> Dictionary:
	var n = "Astrid, Sternleserin"
	var q = Quests.stage("stern")
	match k:
		"start":
			var o = []
			var l = ["Ich lese Sterne. Zurzeit lese ich denselben, seit hundert Jahren. Er ist sehr groß und sehr langweilig."]
			if q >= 0 and q <= 1:
				o.append(["Gibt es im Dunkeln Sterne?", "frage"])
			if q == 2 and Items.count("sternkarte") > 0:
				o.append(["[Sternkarte geben]", "karte"])
			if q == 3 and _f("boss_zwillinge"):
				o.append(["Die Wächter sind erlöst.", "frei"])
			elif q == 3:
				l = ["Solange Kaspar und Melchior die Kuppel bewachen, komme ich nicht an mein Rohr."]
			if q == Quests.DONE:
				l = ["Ich habe zwei neue gefunden. Ich nenne sie Kaspar und Melchior."]
			return _n(n, l, o)
		"frage":
			return _n(n, ["Endlich eine gute Frage. Ja. Mehr, als du zählen kannst.", "Aber beweisen kann ich es nur mit der Karte, die der Pilger Anselm mit sich herumträgt."], [
				["Ich hole sie.", "", _adv("stern", 1)]])
		"karte":
			return _n(n, ["Ja … ja, das ist der Himmel von damals. Jetzt fehlt nur mein großes Rohr in der Kuppel.",
				"Die Wächter Kaspar und Melchior haben in die angehaltene Sonne gestarrt, bis sie verbrannten. Sie lassen niemanden mehr hinein."], [
				["Ich erlöse sie.", "", _do([_take("sternkarte"), _adv("stern", 3)])]])
		"frei":
			return _n(n, ["Sie waren freundliche Männer. Sie haben mir immer Äpfel gebracht.",
				"Warte. … Hier. Ein Stück Nacht, eingefangen. Bring es der, die die Frage mitgebracht hat."], [
				["Morwen. Ich bringe es ihr.", "", _once("astrid_glas", [_give("use", "sternglas", "Sternenglas"), _adv("stern", 4)])]])
	return {}

static func _ruprecht(k: String) -> Dictionary:
	var n = "Hauptmann Ruprecht"
	var q = Quests.stage("schwur")
	match k:
		"start":
			var o = [["Warum hältst du noch Wache?", "wache"]]
			var l = ["Halt. Keiner geht zum König, solange ich stehe. Ich stehe allerdings sehr schlecht."]
			if q == 2 and Items.count("isoldering") > 0:
				o.append(["Gawen schickt mich. Er hat auf Isolde gewartet.", "gawen"])
			if _f("ruprecht_krone"):
				l = ["Mein König. Befiehl, und es brennt."]
			elif _f("ruprecht_frei"):
				l = ["Ich habe die Rüstung abgelegt. Darunter war nicht viel."]
			return _n(n, l, o)
		"wache":
			return _n(n, ["Ich habe geschworen. Ein Eid fragt nicht, ob es Abend wird."], [
				["Der König, dem du geschworen hast, ist fort.", "fort"],
				["Schwör mir. Ich nehme die Krone.", "usurp"],
				["Dann halte Wache.", ""]])
		"fort":
			return _n(n, ["… Manchmal höre ich ihn nachts rufen. Nein. Es gibt keine Nacht. Ich höre ihn einfach rufen."], [
				["Du darfst gehen, Hauptmann.", "frei", _once("ruprecht_wahl", [_mark("ruprecht_frei"), _give("use", "siegel", "Königssiegel"), _give("use", "eisensalbe", "Eisensalbe")])],
				["Bleib, wenn du musst.", ""]])
		"frei":
			return _n(n, ["Niemand hat das je gesagt. Nimm das Siegel. Ich will es nicht an mir haben, wenn ich mich setze."])
		"usurp":
			return _n(n, ["Ein neuer Herr mit derselben Sonne. Das kenne ich. Das kann ich.",
				"Schwör zurück: Kein Abend, solange du herrschst. Dann gehört dir jede Klinge, die noch steht."], [
				["[Schwören] Kein Abend. Niemals.", "krone", _once("ruprecht_wahl", [_mark("ruprecht_krone"), _mark("end_usurp"), _give("use", "siegel", "Königssiegel"), _give("weapon", "claymore", "Zweihänder Gawens")])],
				["Nein. Das war ein schlechter Scherz.", ""]])
		"krone":
			return _n(n, ["Dann nimm die Klinge meines Waffenbruders. Er hat sie ohnehin nie geschwungen."])
		"gawen":
			return _n(n, ["Gawen. Der Trottel lebt? Wir haben zusammen geschworen. Er ist sitzen geblieben, ich bin stehen geblieben. Beides falsch."], [
				["Sag ihm das selbst. Der Schwur ist zu Ende.", "gruss", _once("ruprecht_gruss", [_mark("ruprecht_frei"), _give("glut", 3, "3 Glutsteine"), _adv("schwur", 3)])],
				["Er ist desertiert. Nimm seinen Ring als Beweis.", "verrat", _once("ruprecht_gruss", [_take("isoldering"), _mark("gawen_verraten"), _mark("end_usurp"), _give("runes", 8000, "8000 Runen"), _adv("schwur", Quests.FAILED)])]])
		"gruss":
			return _n(n, ["Sag ihm, er schuldet mir einen Krug. Und gib ihm den Ring, bevor er es sich anders überlegt."])
		"verrat":
			return _n(n, ["Deserteure werden vergessen. Das ist schlimmer als hängen. … Du hast ein Talent für diese Burg."])
	return {}
