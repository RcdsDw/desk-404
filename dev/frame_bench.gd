extends Node
## Banc headless de coût CPU (GDScript) : chronomètre avec Time.get_ticks_usec les _draw et _process critiques de la scène principale.
## Aucune fenêtre. Les pixels ne sont pas mesurés (rendu factice) : à confirmer par F3 en jeu.
## Usage : stdbuf -oL godot --headless --path . res://dev/frame_bench.tscn [-- reps=30 detail=1] > log
## Lecture : somme « par image » à comparer au budget de docs/PERF.md (60 FPS = 16,6 ms, dont ~8 ms de marge pour le rendu).
## Le bureau au pire (marques des étages, stagiaires, reçus ; voir `bureau_pire_cas.gd`) : nœud par nœud, combien de fois
## il se redessine par image, ce que coûtent un `_draw` et un `_process`, et ce que cela fait par image.

const PireCas := preload("res://dev/bureau_pire_cas.gd")

var _reps: int = 30
var _t_draw: int = 0
var _t_end: int = 0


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


## Durée moyenne (µs) d'un `_draw` du nœud. Le signal `draw` part juste avant `_draw()`, et l'appel différé posé juste
## après la demande de redessin passe juste après lui (la file des appels différés garde l'ordre) : comme perf_bench.
## (Envoyer soi-même NOTIFICATION_DRAW n'appelle pas `_draw()` dans Godot 4 : l'ancienne mesure lisait 0 µs.)
func _avg_draw(n: CanvasItem) -> float:
	var total := 0
	var drawn := 0
	for i in _reps:
		_t_draw = 0
		_t_end = 0
		n.draw.connect(_on_draw, CONNECT_ONE_SHOT)
		n.queue_redraw()
		_mark.call_deferred()
		await get_tree().process_frame
		if _t_draw > 0 and _t_end >= _t_draw:
			total += _t_end - _t_draw
			drawn += 1
		elif n.draw.is_connected(_on_draw):
			n.draw.disconnect(_on_draw)   # nœud caché : pas de dessin
	return float(total) / maxf(drawn, 1)


func _on_draw() -> void:
	_t_draw = Time.get_ticks_usec()


func _mark() -> void:
	_t_end = Time.get_ticks_usec()


## Le nom d'un nœud pour le tableau : sa classe de script, et la fonction de dessin d'une couche.
func _label(n: Node) -> String:
	var s: Script = n.get_script()
	var cls := n.get_class() if s == null else String(s.get_global_name())
	if n is DrawLayer and (n as DrawLayer).painter.is_valid():
		cls += ":" + String((n as DrawLayer).painter.get_method())
	if n is OfficeCrew or n is FloorMarks:
		cls += " (" + String(n.get("plane")) + ")"
	return cls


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
				rows.append(["ItemView %d" % c.item_id, await _avg_draw(c)])
			elif c is Control and c.get_child_count() > 0:
				for v in c.get_children():
					if v is ItemView and v.visible:
						rows.append(["ItemView %d (tapis)" % v.item_id, await _avg_draw(v)])
	for n in _all(main):
		if n is SpiritView or n is AmbientFx or n is Background or n is Counter:
			rows.append([_label(n), await _avg_draw(n)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var sum_belt := 0.0
	for r in rows:
		print("%-40s %8.0f µs / _draw" % [r[0], r[1]])
		if String(r[0]).ends_with("(tapis)"):
			sum_belt += r[1]
	print("Σ objets du tapis (une passe) : %.0f µs  (redessinés seulement à un changement d'état)" % sum_belt)
	# l'étiqueteuse, dans chacun de ses styles (ItemView.ETIQUETTES) : une passe des objets du tapis, étiquette comprise
	if counter != null:
		var style_was := ItemView.etiquette
		Game.equipment["etiqueteuse"] = 1
		Game.invalidate()
		counter.call("_apply_labels")
		# deux tours, styles en alternance, le meilleur des deux : la machine partagée fausse une mesure isolée
		var best := {}
		for round_i in 2:
			for style: String in ItemView.ETIQUETTES:
				ItemView.etiquette = style
				# une passe à blanc d'abord : la première fois, la police trace ses lettres à cette taille (cache des glyphes)
				for v: ItemView in counter.get("belt_items"):
					v.queue_redraw()
				for i in 3:
					await get_tree().process_frame
				var sum_style := 0.0
				for v: ItemView in counter.get("belt_items"):
					if v.visible:
						sum_style += await _avg_draw(v)
				best[style] = minf(float(best.get(style, INF)), sum_style)
		var parts := PackedStringArray()
		for style: String in ItemView.ETIQUETTES:
			parts.append("%s %.0f µs" % [style, best[style]])
		ItemView.etiquette = style_was
		Game.equipment.erase("etiqueteuse")
		Game.invalidate()
		counter.call("_apply_labels")
		print("Σ objets du tapis sous l'étiqueteuse (une passe, detail=%d) : %s" % [Sketch.detail, " | ".join(parts)])
	print("Cadence visée : SpiritView sans redessin (image animée par transformations), AmbientFx 15 Hz, couche dynamique du comptoir 10 Hz à l'arrêt, décor 20 Hz.")
	main.queue_free()
	await get_tree().process_frame
	await _bureau()


## Le bureau au pire : une partie dont toutes les marques sont posées, une équipe de stagiaires toujours au travail, des
## reçus qui arrivent et sont tamponnés sans cesse (`bureau_pire_cas.gd`). Pendant vingt secondes à 60 images/s (l'escabeau
## à deux, celui qui monte de derrière le guichet, la nacelle à trois), on compte les redessins de chaque nœud du bureau ;
## puis, les `_process` coupés, on chronomètre un `_draw` (pour les stagiaires : le plus cher des trois chorégraphies, en
## plein travail) et un `_process` de chacun. Coût par image = `_process` + redessins par image × `_draw`.
func _bureau() -> void:
	var fps_was := Engine.max_fps
	Engine.max_fps = 60
	Game.from_dict(PireCas.state())
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var drv := PireCas.new()
	main.add_child(drv)
	for i in 30:
		await get_tree().process_frame
	var nodes: Array[CanvasItem] = []
	for n in _all(main):
		if n is OfficeCrew or n is FloorMarks or n is ReceiptTray:
			nodes.append(n)
		elif n is DrawLayer and (n as DrawLayer).painter.is_valid() and (n as DrawLayer).painter.get_object() is ReceiptTray:
			nodes.append(n)
	var counts: Dictionary = {}
	var hooks: Array = []
	for n in nodes:
		counts[n] = 0
		var hook := func() -> void: counts[n] = int(counts[n]) + 1
		n.draw.connect(hook)
		hooks.append([n, hook])
	var frames := 0
	var shows := 0
	var t_start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t_start < 20000000:
		await get_tree().process_frame
		frames += 1
		if OfficeCrew.busy():
			shows += 1
	var secs := float(Time.get_ticks_usec() - t_start) / 1.0e6
	for h: Array in hooks:
		(h[0] as CanvasItem).draw.disconnect(h[1])
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	print("")
	print("--- Le bureau au pire (detail=%d) : %d marques posées ; %d images en %.1f s ; une équipe au travail %d %% des images (%d poses) ; %d reçus tamponnés" % [
		Sketch.detail, _marks_shown(nodes), frames, secs, roundi(100.0 * shows / maxf(frames, 1)), drv.placements, drv.stamps])
	# les stagiaires en plein travail, chorégraphie par chorégraphie : le plus cher par plan
	var crew_draw := {}
	for c: Array in [["tri", "devant", "l'escabeau à deux"], ["atelier", "devant", "celui qui monte de derrière le guichet"], ["tubes", "fond", "la nacelle à trois"]]:
		OfficeCrew._shows.clear()
		OfficeCrew._start_placement(String(c[0]), FloorMarks.rect_of(String(c[0]), FloorMarksData.TIER_COUNT))
		var s: Dictionary = OfficeCrew._shows[0]
		s["clock"] = maxf(float(s["cue_t"]) - 0.3, 0.0)   # en plein travail : tout le monde est là
		var plane: CanvasItem = null
		for n in nodes:
			if n is OfficeCrew and String(n.get("plane")) == String(c[1]):
				plane = n
		var d := await _avg_draw(plane)
		crew_draw[plane] = maxf(float(crew_draw.get(plane, 0.0)), d)
		print("  stagiaires, %s (%d) : %.0f µs par _draw" % [c[2], (s["actors"] as Array).size(), d])
	OfficeCrew._shows.clear()
	print("%-40s %10s %10s %11s %10s" % ["nœud", "redessins", "µs/_draw", "µs/_process", "µs/image"])
	var sum := 0.0
	for n in nodes:
		var per := float(counts[n]) / maxf(frames, 1)
		var d: float = crew_draw[n] if crew_draw.has(n) else await _avg_draw(n)
		var p := 0.0
		if n.has_method("_process"):
			var t0 := Time.get_ticks_usec()
			for i in _reps:
				n.call("_process", 1.0 / 60.0)
			p = float(Time.get_ticks_usec() - t0) / _reps
		var cost := p + per * d
		sum += cost
		print("%-40s %10.2f %10.0f %11.1f %10.1f" % [_label(n), per, d, p, cost])
	print("Σ bureau par image (scripts du jeu, sans le rendu) : %.0f µs, soit %.1f %% d'une image à 60 images/s" % [sum, sum / 166.67])
	main.queue_free()
	await get_tree().process_frame
	Engine.max_fps = fps_was


func _marks_shown(nodes: Array[CanvasItem]) -> int:
	var n := 0
	for c in nodes:
		if c is FloorMarks:
			for name: String in (c as FloorMarks)._nodes:
				if ((c as FloorMarks)._nodes[name] as CanvasItem).visible:
					n += 1
	return n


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
