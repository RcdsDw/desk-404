extends Node
## Atelier (headless) : l'image agrandie de l'objet brisé n'est figée qu'après des images RÉELLEMENT dessinées.
## Régression : un objet qui se brisait pendant que la fenêtre n'était pas dessinée (jeu en arrière-plan sous Wayland,
## fenêtre réduite) restait invisible pendant toute la réparation, parce que le rendu était figé au bout de 4 tours
## de `_process`, avant la moindre image.
## Vérifie aussi : fragments sans fond clair (seulement le morceau d'image), en-tête de la colle selon l'état réel
## (consommation, ou colle à sec quand la Poussière manque) et longueur de la phrase de colle à sec.
## Variantes (RepairData) : chaque objet a sa variante ; chaque geste (recoudre, polir, remonter, défroisser) fait une
## étape à la souris = une pièce, le reste au clavier, sans faux pas ; se promener sans rien réparer est un faux pas.
## Lancer : godot --headless --path . res://dev/workshop_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _enter() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	return ev


var _last := Vector2.ZERO


func _mouse(view: WorkshopView, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	_last = pos
	view._gui_input(ev)


func _move(view: WorkshopView, pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.relative = pos - _last
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	_last = pos
	view._gui_input(ev)


## Fait une étape du geste comme un joueur, d'après la géométrie publique du geste (coordonnées de la vue).
func _gesture_step(view: WorkshopView, g: RepairGesture, vn: String) -> void:
	var c := g.target_pos(0)
	match vn:
		RepairData.RECOUDRE:   # un clic sur le point suivant
			_mouse(view, true, c)
			_mouse(view, false, c)
		RepairData.POLIR:      # de petits cercles sur la tache
			_mouse(view, true, c)
			for k in 120:
				_move(view, c + Vector2.from_angle(k * 0.6) * 12.0)
			_mouse(view, false, _last)
		RepairData.REMONTER:   # un tour et un peu plus autour de la clé
			_mouse(view, true, c + Vector2(48.0, 0.0))
			for k in 48:
				_move(view, c + Vector2.from_angle(TAU * 1.2 * float(k + 1) / 48.0) * 48.0)
			_mouse(view, false, _last)
		RepairData.DEFROISSER: # du centre vers le bord, le long du pli
			var a: Vector2 = (g as RepairDefroisser).crease_a(0)
			var b: Vector2 = (g as RepairDefroisser).crease_b(0)
			_mouse(view, true, a)
			for k in 12:
				_move(view, a.lerp(b, float(k + 1) / 12.0))
			_mouse(view, false, b)


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_WORKSHOP] = 1
	Game.jobs_done = 3                          # pas la première réparation : l'Atelier ne s'ouvre pas tout seul
	Game.pn = BigNum.from_float(500.0)
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.5)
	var view: WorkshopView = null
	for c in main._overlays["Atelier"].get_children():
		if c is WorkshopView:
			view = c
	_check("vue de l'Atelier trouvée", view != null)
	if view == null:
		get_tree().quit(1)
		return

	# 1) l'objet se brise alors qu'aucune image n'est dessinée (fenêtre en arrière-plan) : le rendu ne doit pas se figer
	RenderingServer.render_loop_enabled = false
	Game.start_job(16, 4, 0, -1)   # tasse ébréchée : vaisselle, donc les fragments
	await _wait(1.0)   # des dizaines de tours de `_process`, aucune image
	_check("fragments créés", view._frags.size() == 4, "fragments=%d" % view._frags.size())
	_check("image de l'objet en cours de rendu", view._sv != null and view._tex != null)
	_check("sans image dessinée, le rendu n'est pas figé", view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS,
			"mode=%d âge=%d" % [view._sv.render_target_update_mode, view._sv_age])

	# 2) les images reprennent : figé après SV_FRAMES images dessinées, pas avant
	for k in WorkshopView.SV_FRAMES - 1:
		view._on_frame_drawn()
	_check("pas encore figé avant la dernière image", view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	view._on_frame_drawn()
	_check("figé une fois l'objet dessiné", view._sv.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	# 3) à la réouverture de la vue, l'image est redessinée puis figée de nouveau
	main._open("Atelier")
	await _wait(0.2)
	_check("réouverture : rendu relancé", view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	for k in WorkshopView.SV_FRAMES:
		view._on_frame_drawn()
	_check("réouverture : figé de nouveau", view._sv.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	# 4) une nouvelle réparation, vue restée ouverte et fenêtre toujours sans image : même garantie
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.2)
	Game.start_job(33, 3, 1, -1)   # boule à neige : verre, donc les fragments
	await _wait(1.0)
	_check("nouvel objet, vue ouverte, aucune image : rendu non figé", view._sv != null
			and view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	RenderingServer.render_loop_enabled = true

	# 5) un fragment n'est que son morceau d'image : pas de fond clair qui ferait une plaque sur l'établi
	var plain := 0
	for f in view._frags:
		for c in f.get_children():
			if c is Polygon2D and (c as Polygon2D).texture == null:
				plain += 1
	_check("fragments sans fond clair", plain == 0 and not view._frags.is_empty(), "%d polygone(s) sans image" % plain)

	# 6) en-tête du recollage selon l'état réel de la colle (même règle que Game._repair_funded)
	Game.current_job["assembled"] = true
	Game.current_job["progress"] = 0.37
	Game.pn = BigNum.from_float(500.0)
	var rich := WorkshopView.glue_header(Game.current_job)
	_check("Poussière suffisante : la colle consomme", WorkshopView.glue_funded(Game.current_job) and rich.contains("consomme"), rich)
	Game.pn = BigNum.from_float(0.0)
	var dry := WorkshopView.glue_header(Game.current_job)
	_check("Poussière insuffisante : colle à sec, rien n'est consommé", not WorkshopView.glue_funded(Game.current_job)
			and dry == WorkshopView.DRY_TEXT % Game.repair_pn_gain(Game.current_job).format() and not dry.contains("consomme"), dry)
	var dry_fs := CurrencyIcons.fit_size(WorkshopView.DRY_TEXT % "8.88e45", 16, WorkshopView.VIEW_SIZE.x - 48.0)
	_check("colle à sec : une ligne, 14 px au moins, même avec un grand nombre", dry_fs >= 14, "%d px" % dry_fs)
	Game.pn = BigNum.from_float(500.0)

	# 7) tri des objets : chaque objet a sa variante, déclarée à la main, et valide
	var ids: Array = range(ItemsData.ITEMS.size()) + range(100, 115)
	var bad: Array = []
	var count := {}
	for id in ids:
		var v := RepairData.variant(id)
		if not RepairData.MATTER.has(id) or not v in RepairData.VARIANTS:
			bad.append(id)
		count[v] = int(count.get(v, 0)) + 1
	_check("chaque objet a une variante valide", bad.is_empty() and RepairData.MATTER.size() == ids.size(), str(bad))
	_check("les cinq variantes servent", count.size() == RepairData.VARIANTS.size(), str(count))
	_check("objet inconnu : recoller", RepairData.variant(999) == RepairData.RECOLLER)
	print("répartition : ", count)
	for v in RepairData.VARIANTS:
		_check("textes de « %s »" % v, RepairData.WORK_TITLE.has(v) and RepairData.CREW_TITLE.has(v)
				and RepairData.DONE_TITLE.has(v) and RepairData.DONE_STAMP.has(v))

	# 8) chaque variante à la souris : une étape faite au geste compte une pièce, sans faux pas ; le reste au clavier
	main._open("Atelier")
	for item in [14, 4, 2, 3]:   # écharpe (recoudre), médaille (polir), montre (remonter), lettre (défroisser)
		var vn := RepairData.variant(item)
		Game.current_job = {}
		Game.job_cancelled.emit()
		await _wait(0.2)
		Game.start_job(item, 4, 0, -1)
		await _wait(0.3)
		var g: RepairGesture = view._gesture
		_check("%s : le geste remplace les fragments" % vn, g != null and view._frags.is_empty() and view._variant == vn)
		if g == null:
			continue
		_gesture_step(view, g, vn)
		_check("%s : une étape au geste = une pièce" % vn, int(Game.current_job.get("placed", 0)) == 1 and g.done == 1,
				"posées=%d fait=%d" % [int(Game.current_job.get("placed", 0)), g.done])
		_check("%s : sans faux pas" % vn, bool(Game.current_job.get("clean", false)))
		for k in 8:
			view._on_key(_enter())
		_check("%s : au clavier, le reste est fait" % vn, bool(Game.current_job.get("assembled", false)) and g.done == 4,
				"posées=%d" % int(Game.current_job.get("placed", 0)))
		_check("%s : au clavier, c'est à la main" % vn, bool(Game.current_job.get("clean", false)))
	# un geste qui se promène sans rien réparer est un faux pas (Mains Douces), un clic sans bouger non
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.2)
	Game.start_job(4, 4, 0, -1)
	await _wait(0.3)
	var gp: RepairGesture = view._gesture
	_mouse(view, true, Vector2(30.0, 470.0))
	_mouse(view, false, Vector2(30.0, 470.0))
	_check("polir : un clic à côté n'est pas un faux pas", bool(Game.current_job.get("clean", false)))
	_mouse(view, true, Vector2(30.0, 470.0))
	_move(view, Vector2(200.0, 470.0))
	_move(view, Vector2(30.0, 470.0))
	_mouse(view, false, Vector2(30.0, 470.0))
	_check("polir : frotter à côté, c'est un faux pas", gp != null and not bool(Game.current_job.get("clean", true)))
	# mouvements réduits : rien ne bouge tout seul (anneaux, rouages), l'horloge des éclats avance quand même
	var rm0 := Access.reduced_motion
	Access.reduced_motion = true
	var t0 := gp.t
	gp.tick(1.0)
	_check("mouvements réduits : le geste ne bouge pas tout seul", is_equal_approx(gp.t, t0), "t=%.2f" % gp.t)
	Access.reduced_motion = rm0
	Game.current_job = {}
	Game.job_cancelled.emit()
	main.queue_free()
	await _wait(0.3)

	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
