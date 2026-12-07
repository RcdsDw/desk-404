extends Node
## Planche des âmes (outil de dev) : tous les personnages de `SpiritRoster`, une case chacun, animés comme au guichet.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Sketch.PAPER
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var ids: Array = SpiritRoster.SOULS.keys()
	# la plus grande échelle qui fait tenir toutes les cases (260 × 340) dans 1280 × 720
	var k := 1.0
	var cols := 1
	while k > 0.1:
		cols = maxi(1, int(1280.0 / (SpiritView.BOX.x * k)))
		if ceili(float(ids.size()) / cols) * SpiritView.BOX.y * k <= 700.0:
			break
		k -= 0.02
	for i in ids.size():
		var id: String = ids[i]
		var info: Dictionary = SpiritRoster.SOULS[id]
		var s := SpiritView.new()
		s.setup_soul(int(info["emotion"]), int(info["dossier"]), 10 + i * 7, id)
		s.ensure_loaded()
		s.story_mark = int(info["dossier"]) >= 0
		s.scale = Vector2(k, k)
		s.position = Vector2((i % cols) * SpiritView.BOX.x * k, 20.0 * k + (i / cols) * SpiritView.BOX.y * k)
		add_child(s)
