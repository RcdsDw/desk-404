extends Node
## Planche des styles d'âmes (outil de dev) : une silhouette par case, émotions/yeux/accessoires variés.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Sketch.PAPER
	bg.size = Vector2(1280, 720)
	add_child(bg)
	for i in SpiritView.BODY_COUNT:
		var s := SpiritView.new()
		s.setup(i % 4, i, i % SpiritView.EYE_COUNT, (i * 3 + 1) % SpiritView.ACCESSORY_COUNT, 10.0 + i * 7.0)
		s.scale = Vector2(0.62, 0.62)
		s.position = Vector2(20 + (i % 4) * 310, 10 + (i / 4) * 350)
		add_child(s)
