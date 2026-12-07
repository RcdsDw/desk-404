extends Node
## Banc headless de coût CPU (GDScript) : chronomètre avec Time.get_ticks_usec les _draw et _process critiques de la scène principale.
## Aucune fenêtre. Les pixels ne sont pas mesurés (rendu factice) : à confirmer par F3 en jeu.
## Usage : stdbuf -oL godot --headless --path . res://dev/frame_bench.tscn [-- reps=30 detail=1] > log
## Lecture : somme « par image » à comparer au budget de docs/PERF.md (60 FPS = 16,6 ms, dont ~8 ms de marge pour le rendu).

var _reps: int = 30


func _ready() -> void:
	Engine.max_fps = 0
	SaveManager.save_path = "user://test_save.json"
	var detail := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("reps="):
			_reps = int(a.substr(5))
		elif a.begins_with("detail="):
			detail = int(a.substr(7))
	Sketch.apply_quality(detail)
	await _run()
	get_tree().quit()


func _avg_draw(n: CanvasItem) -> float:
	var total := 0
	for i in _reps:
		var t0 := Time.get_ticks_usec()
		n.notification(CanvasItem.NOTIFICATION_DRAW)
		total += Time.get_ticks_usec() - t0
	return float(total) / _reps


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	# _process de tous les nœuds : temps d'une image de script, mesuré en coupant le rendu et en comptant les frames
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
	var per_frame := float(Time.get_ticks_usec() - t0) / 60.0
	print("Image complète (scripts + moteur headless) : %.0f µs" % per_frame)

	var rows: Array = []
	var counter: Node = _find(main, "Counter")
	if counter != null:
		for c in counter.get_children():
			if c is ItemView and c.visible:
				rows.append(["ItemView %d" % c.item_id, _avg_draw(c)])
			elif c is Control and c.get_child_count() > 0:
				for v in c.get_children():
					if v is ItemView and v.visible:
						rows.append(["ItemView %d (tapis)" % v.item_id, _avg_draw(v)])
	for n in _all(main):
		if n is SpiritView or n is AmbientFx or n is Background or n is Counter:
			rows.append([n.get_class() + ":" + String(n.name), _avg_draw(n)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var sum_belt := 0.0
	for r in rows:
		print("%-40s %8.0f µs / _draw" % [r[0], r[1]])
		if String(r[0]).ends_with("(tapis)"):
			sum_belt += r[1]
	print("Σ objets du tapis (une passe) : %.0f µs  (redessinés seulement à un changement d'état)" % sum_belt)
	print("Cadence visée : SpiritView sans redessin (image animée par transformations), AmbientFx 15 Hz, couche dynamique du comptoir 10 Hz à l'arrêt, décor 20 Hz.")


func _find(root: Node, cls: String) -> Node:
	for n in _all(root):
		if n.get_class() == cls or (n.get_script() != null and String(n.get_script().get_global_name()) == cls):
			return n
	return null


func _all(root: Node) -> Array:
	var out: Array = [root]
	var i := 0
	while i < out.size():
		out.append_array(out[i].get_children())
		i += 1
	return out
