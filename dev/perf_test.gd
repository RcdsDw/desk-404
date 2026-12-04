extends Node
## Mesure le coût CPU du moteur de dessin (hachures, reliefs) en headless.

func _ready() -> void:
	var pts := Sketch.rrect_pts(Rect2(0, 0, 130, 170), 12.0, 4)
	var t0 := Time.get_ticks_usec()
	for i in 300:   # défauts de cache : formes toutes différentes
		var shifted := PackedVector2Array()
		for p in pts:
			shifted.append(p + Vector2(i * 0.37, 0))
		Sketch._hatch(Sketch.jitter(shifted, float(i), 1.0), 8.0, 0.9, float(i))
	var miss := (Time.get_ticks_usec() - t0) / 300.0
	t0 = Time.get_ticks_usec()
	var jp := Sketch.jitter(pts, 3.0, 1.0)
	for i in 3000:  # succès de cache : même forme déplacée
		Sketch._hatch(PackedVector2Array(Transform2D(0.0, Vector2(i, i * 0.5)) * jp), 8.0, 0.9, 3.0)
	var hit := (Time.get_ticks_usec() - t0) / 3000.0
	t0 = Time.get_ticks_usec()
	for i in 3000:
		Sketch._relief_lines(jp, 3.0, Sketch.LIGHT_DIR, 0.35)
	var rel := (Time.get_ticks_usec() - t0) / 3000.0
	print("hachures (forme neuve): %.0f µs | (en cache): %.0f µs | reflets de bord: %.0f µs" % [miss, hit, rel])
	get_tree().quit()
