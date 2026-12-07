extends Node
## Mesure le coût CPU du moteur de dessin (volume V3 : aplat, ombre portée et ombre intérieure en une commande) en headless.

func _ready() -> void:
	var rid := RenderingServer.canvas_item_create()
	var card := Sketch.rrect_pts(Rect2(0, 0, 130, 170), 12.0, 4)   # 20 points : une carte
	var chip := Sketch._chaikin(PackedVector2Array([Vector2(0, 0), Vector2(60, 0), Vector2(60, 24), Vector2(0, 24)]), 0.1)
	var disc := Sketch.ellipse_pts(Vector2(40, 40), 30.0, 30.0, 20)
	var out := PackedStringArray()
	for item: Array in [["carte 130×170 (20 points, ombre portée)", card, true], ["pastille 60×24 (8 points)", chip, false], ["disque r30 (20 points)", disc, false]]:
		var t0 := Time.get_ticks_usec()
		for i in 3000:
			Sketch._volume(rid, item[1], Sketch.CREAM, item[2])
			if i % 100 == 99:
				RenderingServer.canvas_item_clear(rid)
		out.append("%s : %.1f µs" % [item[0], (Time.get_ticks_usec() - t0) / 3000.0])
	RenderingServer.free_rid(rid)
	print("volume V3 | " + " | ".join(out))
	get_tree().quit()
