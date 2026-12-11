extends Node
## Mesure le coût CPU du moteur de dessin (volume V3 : aplat, ombre portée et ombre intérieure en une commande) en headless.
## Puis celui de la vie de l'écran d'accueil (11 déc. 2026) : ce qu'elle calcule et redessine à chaque image.

const STEP := 1.0 / 60.0

var _problems: int = 0
var _t_draw: int = 0
var _t_end: int = 0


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
	await _title_life()
	print("PROBLÈMES : %d" % _problems)
	get_tree().quit()


func _check(name: String, cond: bool, detail: String = "") -> void:
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_problems += 1


## Écran d'accueil : la vie de la salle (lampe, poussière, ombre derrière la vitre, porte et voyant pendant un appel de
## la file) doit rester négligeable à 60 images/s. Logique : `_process` de la salle et de l'écran, une image de 1/60 s,
## pendant un appel de la file (le pire moment : la porte tourne, cinq âmes glissent). Dessin : ce que la salle
## redessine à chaque image (la poussière), mesuré comme `perf_bench` (du signal `draw` à la fin de `_draw`).
func _title_life() -> void:
	SaveManager.save_path = "user://test_save.json"
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	for i in 5:
		await get_tree().process_frame
	var life: Node = title.get("_life")
	if life == null:
		_check("écran d'accueil : la vie de la salle existe", false)
		title.queue_free()
		return
	title.set_process(false)
	life.set_process(false)   # le temps n'avance plus que par les appels mesurés
	# trois appels de la file, 4 s chacun (on garde le moins chargé : la machine de test est partagée)
	var n := 240
	var best := [INF, 0.0, 0.0, 0]
	for run in 3:
		title.call_next()
		title._ghosts[0].ensure_loaded()   # (en jeu, ses images se chargent en arrière-plan : pas un coût par image)
		life.pass_shadow()
		var t_life := 0
		var t_title := 0
		var worst := 0
		for i in n:
			var t0 := Time.get_ticks_usec()
			life._process(STEP)
			var t1 := Time.get_ticks_usec()
			title._process(STEP)
			var t2 := Time.get_ticks_usec()
			t_life += t1 - t0
			t_title += t2 - t1
			worst = maxi(worst, t2 - t0)
		var us := float(t_life + t_title) / n
		if us < float(best[0]):
			best = [us, float(t_life) / n, float(t_title) / n, worst]
		await get_tree().process_frame   # (l'appelée quitte la scène)
	var logic_us: float = best[0]
	# le dessin de ce qui change : la poussière (moins le coût de la mesure : une couche qui ne dessine rien) ; elle avance
	# 30 fois par seconde, donc à 60 images/s n'est redessinée qu'une image sur deux
	var empty := DrawLayer.new(func(_ci: CanvasItem) -> void: pass)
	empty.size = Vector2(8.0, 8.0)
	add_child(empty)
	var base_us := await _draw_us(empty)
	var draw_us := maxf(0.0, await _draw_us(life.get_node("Poussiere")) - base_us)
	empty.queue_free()
	var frame_us := logic_us + draw_us * 0.5
	print("écran d'accueil | vie de la salle, par image à 60 images/s pendant un appel de la file : logique %.0f µs (salle %.0f, file %.0f ; pire image %d µs), dessin de la poussière %.0f µs une image sur deux (%d grains) : %.0f µs par image"
		% [logic_us, best[1], best[2], best[3], draw_us, life.dust_points().size(), frame_us])
	_check("écran d'accueil : la vie de la salle coûte moins de 0,3 ms par image", frame_us < 300.0, "%.0f µs" % frame_us)
	title.queue_free()
	await get_tree().process_frame


## Coût d'un dessin de `ci` (µs), du signal `draw` à la fin de son `_draw` : la médiane de 31 images.
func _draw_us(ci: CanvasItem) -> float:
	var got: Array[int] = []
	for i in 31:
		_t_draw = 0
		_t_end = 0
		ci.draw.connect(_on_draw, CONNECT_ONE_SHOT)
		ci.queue_redraw()
		_mark.call_deferred()
		await get_tree().process_frame
		if _t_draw > 0 and _t_end >= _t_draw:
			got.append(_t_end - _t_draw)
	if got.is_empty():
		return 0.0
	got.sort()
	return float(got[got.size() / 2])


func _on_draw() -> void:
	_t_draw = Time.get_ticks_usec()


func _mark() -> void:
	_t_end = Time.get_ticks_usec()
