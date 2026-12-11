extends Node
## Banc de mesure du dessin (headless, aucune fenêtre) : pour chaque nœud qui dessine, coût CPU d'UN `_draw()` (µs, moyenne),
## nombre de commandes émises par Sketch (polygones / polylignes / multilignes / textes / formes), allocations (objets, octets).
## Les pixels ne se mesurent pas ici (rendu factice) : les commandes sont le meilleur indicateur du coût de rasterisation.
## Usage : stdbuf -oL godot --headless --path . res://dev/perf_bench.tscn [-- detail=2 bake=0 reps=12] > log
## Scénario E : le bureau au pire (toutes les marques, une équipe de stagiaires au travail, des reçus sans cesse ; voir
## `bureau_pire_cas.gd`) ; les nœuds du bureau sont toujours listés.

const PireCas := preload("res://dev/bureau_pire_cas.gd")

var _detail: int = 2
var _reps: int = 12
var _soft: bool = false
var _t_draw: int = 0
var _bench_rows: Array = []


func _ready() -> void:
	Engine.max_fps = 0
	SaveManager.save_path = "user://test_save.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("detail="):
			_detail = int(a.substr(7))
		elif a.begins_with("reps="):
			_reps = int(a.substr(5))
		elif a == "soft=1":
			_soft = true   # simule la détection de rendu logiciel (qualité auto, couches cuites)
	if _soft:
		_detail = mini(_detail, 1)   # comme SaveManager : qualité auto = moyenne
	Sketch.software_render = _soft
	Sketch.apply_quality(_detail)
	Sketch.bake_in_headless = true   # exerce la mécanique de cuisson (le rendu factice ne produit aucun pixel)
	await _run()
	get_tree().quit()


func _rich_state() -> Dictionary:
	var done: Array = []
	for i in 12:
		done.append(100 + i)
	return {
		"ee": {"m": 3.2, "e": 40}, "ee_lifetime": {"m": 4.0, "e": 40}, "pn": {"m": 5.0, "e": 6},
		"levels": [20, 15, 12, 10, 8, 6, 4, 2], "souls_served": 400, "jobs_done": 12, "dossiers_done": done,
		"tk": 5, "se": 1, "equipment": {"moteur_vitesse": 3, "oreille": 2, "bras": 2, "formulaire": 1},
		"skills": {}, "buy_amount": 10,
	}


func _scenario(name: String, state: Dictionary, open_key: String, fn: Callable = Callable()) -> void:
	Game.from_dict(state)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 25:
		await get_tree().process_frame
	if fn.is_valid():
		fn.call(main)
		for i in 3:
			await get_tree().process_frame
	if open_key != "" and not main._overlays.has(open_key):
		main.queue_free()
		return
	if open_key != "":
		main._open(open_key)
		var o: Control = main._overlays[open_key]
		if o._tween:
			o._tween.kill()
		o.modulate.a = 1.0
		o.position.y = 0.0
		for i in 6:
			await get_tree().process_frame
	# 1. coût global par image (tout actif : _process + _draw + moteur)
	Sketch.stats_on = true
	Sketch.stats_reset()
	var n := 90
	var proc_sum := 0.0
	for i in n:
		await get_tree().process_frame
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS)
	var frame_us := proc_sum / n * 1.0e6
	var tot := Sketch.stat_total.duplicate()
	Sketch.stats_on = false
	# 2. coût de chaque nœud (un seul `_draw` à la fois, `_process` coupés)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	var nodes: Array[CanvasItem] = []
	_collect(main, nodes)
	var rows: Array = []
	for node in nodes:
		if not node.is_visible_in_tree() or node.get_viewport() != get_viewport():
			continue   # (les nœuds dans un SubViewport de cuisson ne comptent pas)
		# couche déjà cuite : plus aucune commande vectorielle (steady state)
		if (node is DrawLayer and node.bake and node._state == 3) or (node is Background and node._suppress):
			continue
		rows.append(await _measure(node))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["us"] > b["us"])
	main.queue_free()
	await get_tree().process_frame
	print("")
	print("### %s  (detail=%d, soft=%s, bake=%s)" % [name, _detail, _soft, Sketch.bake_static])
	print("Image complète (TIME_PROCESS : _process + _draw GDScript + moteur) : %.0f µs ; commandes Sketch/image : poly %d, polylignes %d, multilignes %d, textes %d, formes %d" % [frame_us, tot[0] / n, tot[1] / n, tot[2] / n, tot[3] / n, tot[4] / n])
	print("| nœud | µs/_draw | formes | polygones | polylignes | multilignes | textes | objets Δ |")
	print("|---|---:|---:|---:|---:|---:|---:|---:|")
	var shown := 0
	for r: Dictionary in rows:
		var top: bool = shown < 9 and not (float(r["us"]) < 40.0 and shown >= 3)
		if top:
			shown += 1
		elif not _bureau_row(String(r["label"])):
			continue   # (les nœuds du bureau sont toujours listés, même hors des plus coûteux)
		print("| %s | %.0f | %d | %d | %d | %d | %d | %d |" % [r["label"], r["us"], r["c"][4], r["c"][0], r["c"][1], r["c"][2], r["c"][3], r["objs"]])
	var sum_us := 0.0
	var sum_cmd := 0
	for r: Dictionary in rows:
		sum_us += r["us"]
		sum_cmd += r["c"][0] + r["c"][1] + r["c"][2] + r["c"][3]
	print("Somme des `_draw` de la scène : %.0f µs, %d commandes Sketch (une passe de tous les nœuds visibles)" % [sum_us, sum_cmd])
	_bench_rows.append([name, _detail, frame_us, sum_us, sum_cmd, tot[4] / n, (tot[0] + tot[1] + tot[2] + tot[3]) / n])


## Les nœuds du bureau : stagiaires, marques des étages, reçus (la pile et la carte sont des couches de ReceiptTray).
static func _bureau_row(label: String) -> bool:
	return label.begins_with("OfficeCrew") or label.begins_with("FloorMarks") or label.begins_with("ReceiptTray") \
		or label == "DrawLayer:_draw_room" or label == "DrawLayer:_draw_wall"


func _collect(n: Node, out: Array[CanvasItem]) -> void:
	if n is CanvasItem and (n.get_script() != null):
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _label(node: CanvasItem) -> String:
	var s: Script = node.get_script()
	var cls := String(s.get_global_name())
	if cls == "":
		cls = s.resource_path.get_file()
	if node is DrawLayer and (node as DrawLayer).painter.is_valid():
		cls += ":" + String((node as DrawLayer).painter.get_method())
	if node is OfficeCrew or node is FloorMarks:
		cls += " (" + String(node.get("plane")) + ")"
	var par := node.get_parent()
	if par != null and par.get_script() != null and cls == "ItemView":
		return cls
	return cls


func _measure(node: CanvasItem) -> Dictionary:
	var total := 0
	var counts := PackedInt32Array([0, 0, 0, 0, 0])
	var objs := 0
	var drawn := 0
	node.queue_redraw()
	await get_tree().process_frame
	for i in _reps:
		Sketch.stats_on = true
		Sketch.stats_reset()
		var o0 := Performance.get_monitor(Performance.OBJECT_COUNT)
		_t_draw = 0
		_t_end = 0
		node.draw.connect(_on_draw, CONNECT_ONE_SHOT)
		node.queue_redraw()
		_mark.call_deferred()   # file FIFO : exécuté juste après le _draw du nœud
		await get_tree().process_frame
		if _t_draw > 0 and _t_end >= _t_draw:
			total += _t_end - _t_draw
			drawn += 1
		if Sketch.stat_nodes.has(node.get_instance_id()):
			var a: PackedInt32Array = Sketch.stat_nodes[node.get_instance_id()]
			for k in 5:
				counts[k] += a[k]
		objs += int(Performance.get_monitor(Performance.OBJECT_COUNT) - o0)
		Sketch.stats_on = false
	for k in 5:
		counts[k] /= _reps
	return {"label": _label(node), "us": float(total) / maxf(drawn, 1), "c": counts, "objs": objs / _reps}


var _t_end: int = 0


func _mark() -> void:
	_t_end = Time.get_ticks_usec()


func _on_draw() -> void:
	_t_draw = Time.get_ticks_usec()


func _run() -> void:
	var rich := _rich_state()
	await _scenario("A. Début de partie", {}, "")
	await _scenario("B. Belle partie (8 étages, tapis à 12 objets)", rich, "")
	await _scenario("C. Fantôme à accessoires + dossier", rich, "", func(m: Node) -> void:
		var sp: SpiritView = m._counter.spirit
		sp.setup_soul(2, -1, 7, "magicien")   # une grande âme (image 404 × 586), son aura, ses signes, sa jauge et le « ? »
		sp.ensure_loaded()
		sp.patience = 0.6
		sp.story_mark = true)
	for key in ["Atelier", "Compétences", "Dossiers", "Registre", "Direction", "Coffre", "Cycles", "Équipement", "Réglages"]:
		await _scenario("D. Écran « %s » ouvert" % key, rich, key)
	# le bureau au pire : toutes les marques posées, une équipe de stagiaires toujours au travail, des reçus sans cesse
	await _scenario("E. Le bureau au pire (marques, stagiaires, reçus)", PireCas.state(), "", func(m: Node) -> void:
		m.add_child(PireCas.new()))
	print("")
	print("### Résumé (detail=%d)" % _detail)
	print("| scénario | image µs | Σ _draw µs | Σ commandes | formes/image | commandes/image |")
	print("|---|---:|---:|---:|---:|---:|")
	for r in _bench_rows:
		print("| %s | %.0f | %.0f | %d | %d | %d |" % [r[0], r[2], r[3], r[4], r[5], r[6]])
