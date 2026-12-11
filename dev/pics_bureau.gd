extends Node
## Les pics du bureau au pire : quelles images sont longues côté scripts et dessins, et pourquoi. Le vrai jeu dans le pire
## cas du bureau (`bureau_pire_cas.gd`), de jour puis de nuit, comme `fps_bureau` ; pour chaque image, la part des
## `_process` et celle de chaque `_draw` (le signal `draw` de chaque nœud date son dessin), les images chargées depuis
## l'image d'avant (caches des stagiaires, de l'Atelier, des marques) et la mémoire des textures. Écrit les images les
## plus longues, et ce qui les a rendues longues. Headless (aucune fenêtre) ou sous écran virtuel.
## Lancer : godot --headless --path . res://dev/pics_bureau.tscn [-- duree=40 top=25 gpu=1 off=…]
##   gpu=1 : sous rendu logiciel, le chemin d'une vraie carte graphique (qualité 2, sans cuisson, redessins à chaque image)
##   servir=S : toutes les S secondes, l'âme qui attend reçoit son objet, réparé d'un coup s'il s'est brisé (une autre
##              entre, avec un nouveau tapis)
##   marqueurs=1 : les `_process` par nœud (repères avant chaque enfant de main et du guichet, et chaque autoload)

const PireCas := preload("res://dev/bureau_pire_cas.gd")
const WARMUP := 3.0
const DAY := 0.25
const NIGHT := 0.75


## Passe le premier de chaque image : le début des `_process`.
class Early extends Node:
	var cb: Callable

	func _process(_delta: float) -> void:
		cb.call()


## Un repère posé juste avant un nœud : son `_process` date le début de ceux de ce nœud et de ses enfants.
class Marker extends Node:
	var cb: Callable
	var label: String = ""

	func _process(_delta: float) -> void:
		cb.call(label)


var _frame_t0: int = 0
var _proc_t0: int = 0
var _proc_t1: int = 0
var _ev_t := PackedInt64Array()
var _ev_id := PackedInt64Array()
var _labels: Dictionary = {}
var _frames: Array = []
var _recording: bool = false
var _phase: String = "jour"
var _t_start: int = 0
var _sizes: Array = []        # tailles des caches à l'image d'avant
var _tex_mem: float = 0.0
var _objs: float = 0.0
var _growth: Array = []       # [temps, image, cache, avant, après, travail µs]
var _counter: Counter
var _mk_t := PackedInt64Array()   # repères de l'image en cours : instant, libellé
var _mk_l := PackedStringArray()
var _serve_every: float = 0.0   # servir=S : l'âme qui attend est servie toutes les S secondes (0 : jamais)
var _serve_t: float = 0.0
var served: int = 0


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var total := maxf(float(args.get("duree", "40")), 2.0)
	var top := int(args.get("top", "25"))
	var off_arg := String(args.get("off", "0"))
	_serve_every = float(args.get("servir", "0"))
	get_tree().create_timer(WARMUP + total + 30.0).timeout.connect(get_tree().quit)
	SaveManager.save_path = "user://pics_bureau_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	if String(args.get("gpu", "0")) == "1":
		Sketch.software_render = false
		Sketch.bake_override = 0
		Sketch.apply_quality(2)
	Background.decor_progress = not (off_arg == "1" or off_arg.contains("marques"))
	OfficeCrew.enabled = not (off_arg == "1" or off_arg.contains("stagiaires"))
	ReceiptTray.enabled = not (off_arg == "1" or off_arg.contains("recus"))
	Background.forced_phase = DAY
	Game.from_dict(PireCas.state())
	if _serve_every > 0.0:
		# des âmes servies à la chaîne : aucun dossier en attente (son récit arrêterait le guichet)
		for d: Dictionary in DossiersData.DOSSIERS:
			if not int(d["id"]) in Game.dossiers_done:
				Game.dossiers_done.append(int(d["id"]))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var drv := PireCas.new()
	drv.name = "PireCasBureau"
	main.add_child(drv)
	for c: Node in main.get_children():
		if c is Counter:
			_counter = c as Counter
	var early := Early.new()
	early.cb = func() -> void: _proc_t0 = Time.get_ticks_usec()
	early.process_priority = -1000000
	add_child(early)
	process_priority = 1000000
	get_tree().process_frame.connect(func() -> void: _frame_t0 = Time.get_ticks_usec())
	_hook(main)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is CanvasItem:
			_hook_one(n as CanvasItem))
	if String(args.get("marqueurs", "0")) == "1":
		await get_tree().process_frame
		_add_markers(main, "main/")
		if _counter != null:
			_add_markers(_counter, "Counter/")
		var mm := Marker.new()
		mm.label = "main (son propre _process)"
		mm.cb = _on_marker
		add_child(mm)
		move_child(mm, main.get_index())
		var root := get_tree().root
		for c: Node in root.get_children():
			if c == self:
				break
			var m := Marker.new()
			m.label = "racine/" + String(c.name)
			m.cb = _on_marker
			root.add_child(m)
			root.move_child(m, c.get_index())
	print("Réglages : qualité %d, rendu logiciel %s, cuisson %s, redessins cadencés %.3f s | %s" % [Sketch.detail,
		Sketch.software_render, Sketch.bake_static, Sketch.redraw_interval, RenderingServer.get_video_adapter_name()])
	await get_tree().create_timer(WARMUP).timeout
	_sizes = _cache_sizes()
	_tex_mem = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	_objs = Performance.get_monitor(Performance.OBJECT_COUNT)
	_t_start = Time.get_ticks_usec()
	_recording = true
	await get_tree().create_timer(total * 0.5).timeout
	Background.forced_phase = NIGHT
	_phase = "nuit"
	await get_tree().create_timer(total * 0.5).timeout
	_recording = false
	if _serve_every > 0.0:
		print("âmes servies pendant la mesure et l'échauffement : %d" % served)
	_report(top)
	Background.forced_phase = -1.0
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit()


## Un repère avant chaque enfant de `parent` (les `_process` passent dans l'ordre de l'arbre, à priorité égale).
func _add_markers(parent: Node, prefix: String) -> void:
	var kids := parent.get_children()
	for c: Node in kids:
		var m := Marker.new()
		m.label = prefix + _label(c)
		m.cb = _on_marker
		parent.add_child(m)
		parent.move_child(m, c.get_index())
	var tail := Marker.new()
	tail.label = prefix + "(fin)"
	tail.cb = _on_marker
	parent.add_child(tail)


func _on_marker(label: String) -> void:
	_mk_t.append(Time.get_ticks_usec())
	_mk_l.append(label)


func _hook(n: Node) -> void:
	if n is CanvasItem:
		_hook_one(n as CanvasItem)
	for c in n.get_children():
		_hook(c)


func _hook_one(ci: CanvasItem) -> void:
	var id := ci.get_instance_id()
	if _labels.has(id):
		return
	_labels[id] = _label(ci)
	ci.draw.connect(_on_draw.bind(id))


func _on_draw(id: int) -> void:
	_ev_t.append(Time.get_ticks_usec())
	_ev_id.append(id)


static func _label(n: Node) -> String:
	var s: Script = n.get_script()
	var cls := n.get_class()
	if s != null:
		cls = String(s.get_global_name())
		if cls == "":
			cls = s.resource_path.get_file()
			if cls == "":
				cls = n.get_class() + "*"
	if n is DrawLayer and (n as DrawLayer).painter.is_valid():
		cls += ":" + String((n as DrawLayer).painter.get_method())
	if n is OfficeCrew or n is FloorMarks:
		cls += " (" + String(n.get("plane")) + ")"
	var p := n.get_parent()
	if p != null and p.get_script() != null and s == null:
		cls += " < " + String(p.get_script().get_global_name())
	return cls


static func _cache_sizes() -> Array:
	return [OfficeCrew._tex.size(), InternArt._cache.size(), FloorMarks._tex.size(), ItemView._art_cache.size(),
		SpiritView._cache.size() + SpiritView._loading.size() * 100, Background._tex_cache.size(), SoulDoor._tex_cache.size()]


const CACHE_NAMES := ["OfficeCrew._tex", "InternArt._cache", "FloorMarks._tex", "ItemView._art_cache",
	"SpiritView._cache(+100×_loading)", "Background._tex_cache", "SoulDoor._tex_cache"]


func _process(delta: float) -> void:
	_proc_t1 = Time.get_ticks_usec()
	if _serve_every > 0.0 and _counter != null:
		_serve_t += delta
		if _serve_t >= _serve_every and _counter.state == Counter.State.REPAIRING and Game.has_job():
			_serve_t = 0.0
			Game._finish_repair()   # l'objet brisé est réparé d'un coup : l'âme repart avec
		elif _serve_t >= _serve_every and _counter.state == Counter.State.WAITING:
			for v: ItemView in _counter.belt_items:
				if v.visible and v.item_id == _counter.target_item:
					_serve_t = 0.0
					served += 1
					_counter._on_item_pressed(v)
					break
	_frame_ends.call_deferred()


func _frame_ends() -> void:
	var t_end := Time.get_ticks_usec()
	if _recording and _frame_t0 > 0:
		var work := t_end - _frame_t0
		var p0 := _proc_t0 if _proc_t0 >= _frame_t0 else _frame_t0
		var per := {}
		var per_n := {}   # id -> dessins de l'image
		var n := _ev_t.size()
		for i in n:
			var t := _ev_t[i]
			if t < _frame_t0:
				continue
			var nxt := _ev_t[i + 1] if i + 1 < n else t_end
			if t < p0 and nxt > p0:
				nxt = p0
			if t >= p0 and t < _proc_t1 and nxt > _proc_t1:
				nxt = _proc_t1
			per[_ev_id[i]] = int(per.get(_ev_id[i], 0)) + int(nxt - t)
			per_n[_ev_id[i]] = int(per_n.get(_ev_id[i], 0)) + 1
		var draws := 0
		for id: int in per:
			draws += int(per[id])
		var sizes := _cache_sizes()
		var grew := ""
		for k in sizes.size():
			if int(sizes[k]) != int(_sizes[k]):
				grew += "%s %d→%d ; " % [CACHE_NAMES[k], _sizes[k], sizes[k]]
				_growth.append([float(t_end - _t_start) / 1e6, _frames.size(), CACHE_NAMES[k], _sizes[k], sizes[k], work])
		_sizes = sizes
		var tm := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		var ob := Performance.get_monitor(Performance.OBJECT_COUNT)
		var crew := ""
		if _counter != null:
			crew = "guichet %s %s ; " % [Counter.State.keys()[_counter.state], _counter.spirit.character_id if _counter.spirit != null else ""]
		for s: Dictionary in OfficeCrew._shows:
			var who: Array = []
			for a: Dictionary in s["actors"]:
				who.append(int(a["who"]))
			crew += "%s t=%.2f %s " % [String(s.get("kind", "?")), float(s["clock"]), str(who)]
		# les _process par repère : du repère au suivant (avant le premier : les autoloads)
		var procs := {}
		var prev_t := p0
		var prev_l := "(autoloads)"
		for i in _mk_t.size():
			procs[prev_l] = int(procs.get(prev_l, 0)) + int(_mk_t[i] - prev_t)
			prev_t = _mk_t[i]
			prev_l = _mk_l[i]
		procs[prev_l] = int(procs.get(prev_l, 0)) + int(_proc_t1 - prev_t)
		_frames.append({"at": float(t_end - _t_start) / 1e6, "phase": _phase, "work": work, "pre": p0 - _frame_t0,
			"proc": maxi(_proc_t1 - p0, 0), "draws": draws, "per": per, "per_n": per_n, "grew": grew, "tex": (tm - _tex_mem) / 1024.0,
			"objs": ob - _objs, "crew": crew, "procs": procs})
		_tex_mem = tm
		_objs = ob
	_ev_t.clear()
	_ev_id.clear()
	_mk_t.clear()
	_mk_l.clear()


func _report(top: int) -> void:
	var n := _frames.size()
	if n == 0:
		print("aucune image")
		return
	var works := PackedFloat64Array()
	var sum_proc := 0.0
	var sum_draw := 0.0
	var by_node := {}   # libellé -> µs en tout
	var by_node_n := {}   # libellé -> dessins en tout
	var by_proc := {}
	for f: Dictionary in _frames:
		works.append(float(f["work"]))
		sum_proc += float(f["proc"])
		sum_draw += float(f["draws"])
		for id: int in f["per"]:
			var lb := String(_labels.get(id, "?"))
			by_node[lb] = float(by_node.get(lb, 0.0)) + float(f["per"][id])
			by_node_n[lb] = int(by_node_n.get(lb, 0)) + int((f["per_n"] as Dictionary).get(id, 0))
		for lb: String in f["procs"]:
			by_proc[lb] = float(by_proc.get(lb, 0.0)) + float(f["procs"][lb])
	var sorted := works.duplicate()
	sorted.sort()
	var sum := 0.0
	for w in works:
		sum += w
	print("")
	print("%d images | scripts et dessins par image : moyenne %.2f ms, médiane %.2f, 99e centile %.2f, pire %.2f ms | _process %.2f ms, _draw %.2f ms en moyenne" % [
		n, sum / n / 1000.0, sorted[n / 2] / 1000.0, sorted[mini(n - 1, int(n * 0.99))] / 1000.0, sorted[n - 1] / 1000.0,
		sum_proc / n / 1000.0, sum_draw / n / 1000.0])
	var nodes := by_node.keys()
	nodes.sort_custom(func(a: String, b: String) -> bool: return float(by_node[a]) > float(by_node[b]))
	print("Dessins, temps moyen par image (les 15 plus chers ; dessins par image ; µs par dessin) :")
	for i in mini(15, nodes.size()):
		var dn := int(by_node_n.get(nodes[i], 0))
		print("  %-46s %7.1f µs  %5.2f /image  %7.1f µs/dessin" % [nodes[i], float(by_node[nodes[i]]) / n, float(dn) / n,
			float(by_node[nodes[i]]) / maxf(float(dn), 1.0)])
	if by_proc.size() > 1:
		var pk := by_proc.keys()
		pk.sort_custom(func(a: String, b: String) -> bool: return float(by_proc[a]) > float(by_proc[b]))
		print("_process, temps moyen par image (les 20 plus chers, avec leurs enfants) :")
		for i in mini(20, pk.size()):
			print("  %-46s %7.1f µs" % [pk[i], float(by_proc[pk[i]]) / n])
	var idx := range(n)
	idx.sort_custom(func(a: int, b: int) -> bool: return int(_frames[a]["work"]) > int(_frames[b]["work"]))
	print("Les %d images les plus longues :" % mini(top, n))
	for j in mini(top, n):
		var f: Dictionary = _frames[idx[j]]
		var per: Dictionary = f["per"]
		var ids := per.keys()
		ids.sort_custom(func(a: int, b: int) -> bool: return int(per[a]) > int(per[b]))
		var tops: Array[String] = []
		for k in mini(4, ids.size()):
			tops.append("%s %.2f" % [String(_labels.get(ids[k], "?")), float(per[ids[k]]) / 1000.0])
		var pr: Dictionary = f["procs"]
		if pr.size() > 1:
			var pks := pr.keys()
			pks.sort_custom(func(a: String, b: String) -> bool: return int(pr[a]) > int(pr[b]))
			for k in mini(3, pks.size()):
				tops.append("[p] %s %.2f" % [pks[k], float(pr[pks[k]]) / 1000.0])
		print("  #%d %5.2f s %s : %.2f ms (avant %.2f, _process %.2f, _draw %.2f) | %s | textures %+.0f Ko, objets %+d | %s%s" % [
			idx[j], float(f["at"]), String(f["phase"]), float(f["work"]) / 1000.0, float(f["pre"]) / 1000.0,
			float(f["proc"]) / 1000.0, float(f["draws"]) / 1000.0, ", ".join(tops), float(f["tex"]), int(f["objs"]),
			String(f["grew"]), String(f["crew"])])
	print("Caches qui grandissent pendant la mesure (temps, image, cache, avant → après, travail de l'image) :")
	for g: Array in _growth:
		print("  %5.2f s #%d %s %d → %d : %.2f ms" % [g[0], g[1], g[2], g[3], g[4], float(g[5]) / 1000.0])
