extends Label3D
# Namensschild über einem NPC, folgt der eingestellten Sprache.

func _ready():
	add_to_group("name_tag")

func retranslate():
	text = G.t(get_meta("src"))
