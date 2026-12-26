class_name Story
# Kern: Prinzessin Liora (7) lag im Sterben. Ihr Vater, König Aldric, hielt mit der Sonnenkrone die Sonne an.
# Das Land verbrannte. Vharok schwieg an der Glocke, die Spielfigur legte den Riegel vor das Stadttor.
# Königin Selene wollte die Krone zerbrechen, Isolde trat beiseite, Selene starb.
# Prinz Corvin, der ungesehene Sohn, verheizt Dörfer, damit das Feuer des Vaters nicht ausgeht.
# Lioras angehaltener Atem ist die Glut, an der alle rasten. Solange er nicht endet, stirbt niemand.

const NOTES: = {
	"v1": ["Kinderkreide an der Wand", ["Vater läutet, wenn wir heimkommen sollen. Heute läutet er nicht.", "Mira sagt, wir warten einfach. Jorin."]],
	"v2": ["Brief eines Torwächters", ["Der Befehl trägt das Siegel des Königs. Niemand herein, bis die Sonne sinkt.", "Aber sie sinkt nicht. Ich höre sie draußen klopfen. Wir haben ausgelost, wer den Riegel vorlegt."]],
	"g1": ["Krankenblatt", ["Patientin: L., sieben Jahre. Fieber seit neun Nächten. Der Puls wird am Abend schwächer.", "Ich vermute, dass sie den nächsten Abend nicht übersteht. Das Wort „vermute“ ist zweimal unterstrichen."]],
	"g2": ["Eingeritzt in einen Sargdeckel", ["Schwester Seraphine sagt, wir geben nur unseren Atem. Wir brauchen ihn ja nicht mehr.", "Aber warum tut es dann so weh?"]],
	"g3": ["Angefangener Brief", ["Liebe Elsbeth, du hältst mich für grausam. Du durftest immer die sein, die singt.", "Ich bin die, die zählt. Jemand muss zählen, wie viele Atemzüge sie noch hat."]],
	"m1": ["Gefrorenes Blatt", ["Selene, sie hat Angst vor der Nacht, sagst du? Nein. Aldric hat Angst.", "Sie hat mich gefragt, ob es im Dunkeln Sterne gibt. Ich habe ja gesagt. Bitte lass es nicht gelogen sein."]],
	"m2": ["Verlobungsring im Schnee", ["Innen eingraviert: I. und G. Nach der Wache.", "Der Ring wurde nie getragen."]],
	"f1": ["Ladeliste", ["Holz: keins mehr. Öl: dreißig Krüge, geliefert von O., bar bezahlt.", "Dorf Erlenbach: sechzig Seelen. Der Prinz hat selbst unterschrieben."]],
	"f2": ["Aufsatz eines Prinzen", ["Mein Vater ist der stärkste Mann der Welt. Heute hat er mich angesehen.", "Durchgestrichen. Darunter in anderer Schrift: Er hat an mir vorbeigesehen, zum Fenster."]],
	"f3": ["Verkohltes Tagebuch", ["Tag 71. Es gibt keine Schatten mehr. Die Kinder haben Angst vor ihren eigenen Händen, weil sie so hell sind.", "Tag 72. Wir gehen zur Stadt. Dort gibt es ein Tor. Tore sind doch dafür da, dass man sie öffnet."]],
	"s1": ["Tagebuch der Königin, letzte Seite", ["Heute Nacht nehme ich ihm die Krone. Dann wird es Abend, und ich halte ihre Hand, wie es sich gehört.", "Isolde steht vor der Tür. Sie wird mich verstehen. Sie hat mich immer verstanden."]],
	"w1": ["In die Rinde geschnitten", ["Erste Stunde: Der Junge schlägt, als wolle er gesehen werden.", "Ich sage ihm: Niemand sieht dir zu. Er schlägt fester. Ich hätte schweigen sollen."]],
	"w2": ["Gebetstafel am Schrein", ["Lass meine Tochter den Abend sehen. Und lass meinen Sohn jemanden finden, der ihm zusieht.", "Selene."]],
	"p1": ["Wachbuch der Sternwarte", ["Tag 1. Die Sonne steht. Kaspar sagt, wir schauen hin, bis sie sich rührt. Melchior bringt Äpfel.", "Tag 40. Ich sehe sie auch mit geschlossenen Augen."]],
	"p2": ["Pilgerstein", ["Oben ist der Himmel dünn. Dort hat man früher gesagt: Die Nacht ist nur der Schatten, den die Welt sich selbst schenkt."]],
	"s2": ["Zettel in Kinderschrift", ["Lieber Corvin, das Pferd ist für dich. Es heißt Mond.", "Papa hat keine Zeit, aber Mond hat immer Zeit. Deine Liora."]],
}

static func talk(id: String) -> Array:
	var b1 = G.flag("boss_glocke")
	var b2 = G.flag("boss_mutter")
	var b3 = G.flag("boss_frost")
	var b4 = G.flag("boss_prinz")
	var b5 = G.flag("boss_koenig")
	match id:
		"hueterin":
			if b5:
				return ["Elsbeth", ["Es ist entschieden. Ich habe hundert Winter gesungen, und du hast mir zugehört.", "Danke. Das hat sonst niemand getan."]]
			if b4:
				return ["Elsbeth", ["Corvin auch. Ich habe ihm das Laufen beigebracht. Er fiel hin und sah sich immer zuerst um, ob jemand schaut.",
					"Jetzt ist nur noch Aldric übrig. Er ist kein Ungeheuer. Er ist ein Vater, dem niemand gesagt hat, wann es genug ist.",
					"Die Glut, an der du rastest, ist kein Feuer. Es ist Lioras letzter Atemzug.",
					"Er hält ihn seit hundert Jahren fest. Und uns alle mit ihm."]]
			if b3:
				return ["Elsbeth", ["Isolde schläft nun neben ihrer Königin. Gut. Sie hat lange genug gestanden.",
					"Auf den Feldern brennt es noch immer. Corvin wirft hinein, was er findet. Holz. Häuser. Menschen.",
					"Er ist Aldrics Sohn. Den vergessen alle. Auch jetzt hast du kurz überlegt, wen ich meine, oder?"]]
			if b2:
				return ["Elsbeth", ["Du hast sie gefunden. Seraphine. Hat sie von mir gesprochen?",
					"Wir haben dasselbe Kind geliebt. Sie wollte es behalten. Ich wollte es nur zudecken.",
					"Geh in den Mondgarten. Dort liegt Königin Selene. Und dort steht Isolde, seit der Nacht, in der sie einmal nicht stehen blieb."]]
			if b1:
				return ["Elsbeth", ["Hörst du? Nichts. Hundert Jahre habe ich Vharoks Glocke gehört. Jetzt höre ich mich selbst atmen.",
					"Aber die Toten, die er gerufen hat, sind noch da. Unter der Vorstadt, in der Weinenden Gruft. Jemand sammelt sie ein.",
					"Es ist meine Schwester. Tu es schnell, wenn du es tun musst."]]
			if G.flag("tutorial_done"):
				return ["Elsbeth", ["Du hast Wendel gesehen. Er hat hundert Jahre vor deinem Tor gestanden. Sei froh, dass er jetzt liegen darf.",
					"Raste an den Glutmalen. Dort formst du verlorene Kraft mit Runen neu, und dort kehrst du zurück, wenn du fällst. In Valdmar stirbt niemand mehr. Glaub mir, das ist kein Segen.",
					"Die Sonnenkrone ist in fünf Zacken zerbrochen. Fünf Menschen tragen sie. Jeder von ihnen hat aus Liebe etwas Unverzeihliches getan.",
					"Der Erste läutet in der Gefallenen Vorstadt. Er heißt Vharok. Er wird dir bekannt vorkommen."]]
			return ["Elsbeth", ["Du bist wach. Nicht viele wachen noch auf. Ich bin Elsbeth. Früher habe ich ein Kind in den Schlaf gesungen. Heute hüte ich diese Glut.",
				"Raste an den Glutmalen. Dort formst du verlorene Kraft mit Runen neu, und dort kehrst du zurück, wenn du fällst. In Valdmar stirbt niemand mehr. Glaub mir, das ist kein Segen.",
				"Die Sonnenkrone ist in fünf Zacken zerbrochen. Fünf Menschen tragen sie. Jeder von ihnen hat aus Liebe etwas Unverzeihliches getan.",
				"Der Erste läutet in der Gefallenen Vorstadt. Er heißt Vharok. Er wird dir bekannt vorkommen."]]
		"schmied":
			if G.flag("npc_orin"):
				return ["Brunhold", ["Orin lebt! Er hat gleich gefragt, wer den Riegel am Stadttor geschmiedet hat. Ich. Es war gute Arbeit. Das ist ja das Schlimme.",
					"Komm, wir holen alles aus deinem Stahl. Etwas Gutes muss diese Hand noch machen."]]
			if b1:
				return ["Brunhold", ["Vharok hat jeden Abend bei mir gegessen. Er und seine zwei. Mira hat den Löffel immer falsch herum gehalten.",
					"Der Riegel am Tor ist von mir. Ich wusste nicht, wofür. Das sage ich mir jede Nacht. Also immer."]]
			return ["Brunhold", ["Bring Glutsteine und Runen, dann wird dein Stahl härter.", "Mein alter Meister Orin wüsste mehr. Er hat dem König den Hammer geschmiedet, der die Krone zerschlug. Seitdem ist er in der Sturmfeste verschollen."]]
		"kraemer":
			if b4:
				return ["Oswin", ["Du warst bei den Scheiterhaufen. Du hast die Krüge gesehen. Ja. Das war mein Öl.",
					"Der Prinz hat bar bezahlt. Ich habe nicht gefragt, wofür. Ich frage nie. Deshalb lebe ich noch. Deshalb schlafe ich nicht."]]
			return ["Oswin", ["Schau dich um. Alles ehrlich aufgesammelt, das meiste jedenfalls. Frag nicht, an wen ich früher verkauft habe."]]
		"mira":
			if b1:
				return ["Mira", ["Du hast meinen Vater getötet. Sag nichts. Ich weiß, wer er geworden ist.",
					"Er hat hundert Jahre nach meinem Bruder gerufen. Ich stand die ganze Zeit hinter dieser Wand und habe jeden Schlag gezählt.",
					"Nach mir hat er nie gerufen. Er dachte wohl, ich wäre sowieso schon weg. Kauf etwas. Bitte. Dann muss ich nicht reden."]]
			return ["Mira", ["Hier hört man die Glocke noch. Ganz leise. Er hört einfach nicht auf.", "Ein paar Dinge habe ich retten können."]]
		"gawen":
			if b3:
				return ["Sir Gawen", ["Sie hat etwas gesagt, oder? Am Ende. Ich sehe es dir an.",
					"Ich hätte ihr die Hand reichen können, damals im Garten. Ich bin sitzen geblieben. Ich dachte, wir hätten Zeit. Es war ja immer Tag.",
					"Hier. Schau dir meine Sachen an. Ein Feigling hat gut erhaltene Ausrüstung."]]
			return ["Sir Gawen", ["Ha! Ein Feuer, ein Stuhl, und niemand, der mich beißt.", "Ein Rat: Schweres Eisen lässt dich stehen, leichtes Leder lässt dich tanzen. Isolde hat getanzt. Ich habe zugesehen. Darin war ich gut."]]
		"morwen":
			if b4:
				return ["Morwen", ["Willst du es hören? Aldric kam zu mir, nicht ich zu ihm. Er fragte: Kann man die Sonne anhalten? Und ich war so stolz, dass ich es wusste.",
					"Ich habe ihm eine Antwort gegeben. Er hatte mir keine Frage gestellt. Er hatte um Hilfe gebeten."]]
			return ["Morwen", ["Du hast mich gefunden, also darfst du lernen. Gegen Runen, versteht sich. Umsonst habe ich nur einmal etwas weitergegeben, und sieh dir den Himmel an."]]
		"orin":
			return ["Meister Orin", ["Mein Hammer ist wieder warm. Mit ihm hat Aldric die Krone zerschlagen. Ich habe die Splitter aufgehoben und geweint wie ein Kind.",
				"Brunhold und ich schmieden deinen Stahl jetzt bis zur Vollendung."]]
		"mira_find":
			return ["Mira", ["Eine Wand, die keine ist. Mein Bruder Jorin hat sie entdeckt. Er wollte nur noch einmal zum Tor, Vater holen.",
				"Das Tor war zu.",
				"Du sagst, am Aschenhort brennt noch ein Feuer? Dann gehe ich dorthin. Bitte sag dem Mann an der Glocke nicht, dass ich lebe. Er würde aufhören. Und dann würde er anfangen nachzudenken."]]
		"gawen_find":
			return ["Sir Gawen", ["Oh! Kein Ungeheuer. Wie erfrischend.", "Ich wollte zu Isolde. Nicht kämpfen. Nur hallo sagen. Dann sah ich sie über das Eis tanzen, allein, und habe mich lieber gesetzt.",
				"Wir waren verlobt. Nach der Wache, hat sie gesagt. Die Wache ist noch nicht vorbei.",
				"Der Aschenhort also. Ich breche auf. Meine Ersatzausrüstung kannst du dir verdienen."]]
		"morwen_find":
			return ["Morwen", ["Hinter zwei Wänden verkrochen, und doch stehst du hier. Kommst du, um mich zu richten? Dann stell dich hinten an.",
				"Nein? Gut. Meine Schriften sind am Aschenhort sicherer. Komm mich besuchen."]]
		"orin_find":
			return ["Meister Orin", ["Vom Pfad gestürzt und zu stur zum Sterben. Nicht dass man hier sterben könnte.",
				"Ich wollte hinauf und dem König seinen Hammer abnehmen. Ein alter Mann mit schlechten Knien. Er hat mich nicht einmal bemerkt.",
				"Brunhold schmiedet noch? Dieser Stümper. Ich muss hin, bevor er alles verdirbt."]]
	return ["", ["..."]]
