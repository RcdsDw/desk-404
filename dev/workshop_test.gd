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
		RepairData.RECOUDRE:   # un clic sur chaque trou suivant : PER points de couture font une étape
			for k in RepairRecoudre.PER:
				var h := g.target_pos(g.next_target())
				_mouse(view, true, h)
				_mouse(view, false, h)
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


func _fresh_job(item: int) -> void:
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.2)
	Game.pn = BigNum.from_float(500.0)
	Game.start_job(item, 4, 0, -1)
	await _wait(0.3)


## 9) Les gestes refaits le 10 déc. 2026 : avancée de chaque geste, fin de réparation, mouvements réduits.
func _new_gestures(view: WorkshopView) -> void:
	# images peintes : chaque outil et chaque accessoire nommé dans RepairData existe
	var missing: Array = []
	for v in RepairData.VARIANTS:
		for art_name: String in [String(RepairData.CREW_TOOL.get(v, "")), String(RepairData.BENCH_PROP.get(v, ""))]:
			if art_name != "" and RepairGesture.art(art_name) == null:
				missing.append(art_name)
	for art_name: String in RepairGesture.PIVOT:
		if RepairGesture.art(art_name) == null:
			missing.append(art_name)
	_check("images peintes de l'Atelier présentes", missing.is_empty(), str(missing))
	_check("en-tête sans consigne : deux mots par matière, sans compteur écrit", not String(RepairData.WORK_TITLE[RepairData.RECOUDRE]).contains("%"),
			String(RepairData.WORK_TITLE[RepairData.RECOUDRE]))

	# recoudre : un point de couture = une demi-étape ; d'un seul trait en glissant, toute la couture se fait
	await _fresh_job(14)
	var sew := view._gesture as RepairRecoudre
	_check("recoudre : geste créé", sew != null)
	if sew != null:
		var h0 := sew.target_pos(0)
		_mouse(view, true, h0)
		_mouse(view, false, h0)
		_check("recoudre : un point = une demi-étape, pas encore une pièce", sew.stitch_count() == 1 and sew.done == 0
				and int(Game.current_job.get("placed", 0)) == 0, "points=%d fait=%d" % [sew.stitch_count(), sew.done])
		_check("recoudre : la cible suit le fil (trou suivant)", sew.target_pos(0).distance_to(h0) > 10.0)
		_mouse(view, true, Vector2(40.0, 420.0))
		_mouse(view, false, Vector2(40.0, 420.0))
		_check("recoudre : un clic à côté ne coud rien", sew.stitch_count() == 1)
		var from := sew.target_pos(sew.next_target())
		_mouse(view, true, from)
		var guard := 0
		while not sew.is_complete() and guard < 20:
			guard += 1
			_move(view, sew.target_pos(sew.next_target()))
		_mouse(view, false, _last)
		_check("recoudre : d'un seul trait, toute la couture", sew.is_complete() and sew.stitch_count() == 4 * RepairRecoudre.PER
				and bool(Game.current_job.get("assembled", false)), "points=%d" % sew.stitch_count())
		_check("recoudre : d'un trait, sans faux pas", bool(Game.current_job.get("clean", false)))

	# polir : les taches sont sur l'objet ; un clic frotte un peu ; frotter ailleurs que sur une tache ne fait rien
	await _fresh_job(4)
	var pol := view._gesture as RepairPolir
	_check("polir : geste créé", pol != null)
	if pol != null:
		var on := 0
		for i in pol.n:
			if pol.on_object(pol.target_pos(i) - pol.position):
				on += 1
		_check("polir : chaque tache est posée sur l'objet", on == pol.n, "%d/%d" % [on, pol.n])
		var c0 := pol.target_pos(0)
		_mouse(view, true, c0)
		_mouse(view, false, c0)
		_check("polir : un clic frotte un peu", pol.prog[0] > 0.1 and pol.prog[0] < 0.5 and pol.done == 0, "%.2f" % pol.prog[0])
		_mouse(view, true, c0)
		for k in 12:
			_move(view, c0 + Vector2.from_angle(k * 0.8) * 12.0)
		_check("polir : à mi-chemin, la tache pâlit sans briller encore", pol.prog[0] > 0.5 and pol.prog[0] < 1.0 and pol.done == 0, "%.2f" % pol.prog[0])
		for k in 60:
			_move(view, c0 + Vector2.from_angle(k * 0.8) * 12.0)
		_mouse(view, false, _last)
		_check("polir : frottée jusqu'au bout, elle brille (une pièce)", pol.prog[0] >= 1.0 and pol.done == 1
				and int(Game.current_job.get("placed", 0)) == 1)

	# remonter : un clic sur la clé = un quart de tour ; tourner dans l'autre sens remonte aussi ; n tours = tout
	await _fresh_job(2)
	var win := view._gesture as RepairRemonter
	_check("remonter : geste créé", win != null)
	if win != null:
		var key := win.target_pos(0)
		_mouse(view, true, key)
		_mouse(view, false, key)
		_check("remonter : un clic sur la clé = un quart de tour", is_equal_approx(win.prog[0], 0.25), "%.2f" % win.prog[0])
		_mouse(view, true, key + Vector2(46.0, 0.0))
		for k in 24:
			_move(view, key + Vector2.from_angle(-TAU * 0.5 * float(k + 1) / 24.0) * 46.0)
		_check("remonter : un demi-tour à l'envers remonte aussi", win.prog[0] > 0.7 and win.prog[0] < 0.8, "%.2f" % win.prog[0])
		for k in 240:
			_move(view, key + Vector2.from_angle(-PI - TAU * 4.0 * float(k + 1) / 240.0) * 46.0)
		_mouse(view, false, _last)
		_check("remonter : quatre tours, tout est remonté", win.is_complete() and bool(Game.current_job.get("assembled", false)),
				"fait=%d" % win.done)

	# défroisser : le fer lisse dans les deux sens ; un demi-passage laisse la moitié du pli
	await _fresh_job(3)
	var iron := view._gesture as RepairDefroisser
	_check("défroisser : geste créé", iron != null)
	if iron != null:
		var a0 := iron.crease_a(0)
		var b0 := iron.crease_b(0)
		_mouse(view, true, a0)
		for k in 6:
			_move(view, a0.lerp(b0, 0.5 * float(k + 1) / 6.0))
		_mouse(view, false, _last)
		_check("défroisser : un demi-passage lisse la moitié du pli", iron.prog[0] > 0.4 and iron.prog[0] < 0.85 and iron.done == 0,
				"%.2f" % iron.prog[0])
		_mouse(view, true, b0)
		for k in 6:
			_move(view, b0.lerp(a0, 0.6 * float(k + 1) / 6.0))
		_mouse(view, false, _last)
		_check("défroisser : le reste, passé dans l'autre sens, finit le pli", iron.prog[0] >= 1.0 and iron.done == 1
				and int(Game.current_job.get("placed", 0)) == 1, "%.2f" % iron.prog[0])
		_check("défroisser : sans faux pas", bool(Game.current_job.get("clean", false)))
		# stagiaire assembleur : il fait l'étape suivante sans la recompter
		Game.job_piece_placed()
		view._on_piece_auto(Game.current_job)
		_check("défroisser : le stagiaire assembleur lisse un pli de plus", iron.done == 2 and int(Game.current_job.get("placed", 0)) == 2)

	# en-tête : le nom de l'objet, y compris pour un objet de dossier (sans crochets de mots clés)
	await _fresh_job(100)
	var dn := view._item_name()
	_check("en-tête : un objet de dossier a son nom, sans crochets", dn != "" and not dn.contains("[") and view._gesture is RepairRemonter, dn)
	_check("un geste sans morceaux : le pot de colle reste sur le bois", not view._pieces_loose())

	# recoller : les joints existent, la fin se lit (gain, tampon, retour à l'établi vide), l'économie est celle de Game
	await _fresh_job(16)
	_check("en-tête : le nom de l'objet ordinaire", view._item_name() == String(ItemsData.ITEMS[16]["name"]), view._item_name())
	var shadows := 0
	for f in view._frags:
		if f.shadow != null and f.shadow.visible and f.shadow.texture != null:
			shadows += 1
	_check("recoller : chaque morceau libre a son ombre, à la forme de l'objet", shadows == 4, "%d" % shadows)
	var edges := 0
	for f in view._frags:
		if f.edge_a > 0.01:
			edges += 1
	_check("recoller : pas de cadre au crayon autour d'un morceau au repos (son ombre suffit)", edges == 0, "%d" % edges)
	_check("recoller : des lignes de cassure entre les morceaux", view._gesture == null and view._seam_paths.size() >= 2 and view._seams != null,
			"%d lignes" % view._seam_paths.size())
	# cassures organiques : plus aucune coupe droite, les morceaux s'emboîtent toujours, chaque objet garde la sienne
	var bends := 0
	for path: PackedVector2Array in view._seam_paths:
		var far := 0.0
		for q in path:
			far = maxf(far, q.distance_to(Geometry2D.get_closest_point_to_segment(q, path[0], path[path.size() - 1])))
		if path.size() >= 6 and far >= 2.5:
			bends += 1
	_check("recoller : chaque cassure serpente (aucune ligne droite)", bends == view._seam_paths.size(), "%d sur %d" % [bends, view._seam_paths.size()])
	var area := 0.0
	var tri_ok := true
	for f in view._frags:
		tri_ok = tri_ok and not Geometry2D.triangulate_polygon(f.poly).is_empty()
		var s2 := 0.0
		for k in f.poly.size():
			s2 += f.poly[k].x * f.poly[(k + 1) % f.poly.size()].y - f.poly[(k + 1) % f.poly.size()].x * f.poly[k].y
		area += absf(s2) * 0.5
	_check("recoller : les morceaux dentelés pavent toujours le carré (ni trou ni recouvrement)", tri_ok and absf(area - WorkshopView.SQ * WorkshopView.SQ) < 2.0,
			"aire %.1f pour %.1f" % [area, WorkshopView.SQ * WorkshopView.SQ])
	_check("recoller : de fines fêlures partent des cassures", view._twigs.size() >= 2, "%d" % view._twigs.size())
	var again := WorkshopView._organic(WorkshopView._make_pieces(16, 4), 16)
	var other := WorkshopView._organic(WorkshopView._make_pieces(8, 4), 8)
	_check("recoller : la cassure d'un objet est toujours la même, et pas celle d'un autre",
			(again["paths"] as Array)[0] == view._seam_paths[0] and (other["paths"] as Array)[0] != view._seam_paths[0])
	var bad_items := 0
	var bad_list := ""
	for it in ItemsData.ITEMS.size():
		for nn in [3, 4, 5]:
			if RepairData.variant(it) == RepairData.RECOLLER and not bool(WorkshopView._organic(WorkshopView._make_pieces(it, nn), it)["organic"]):
				bad_items += 1
				bad_list += " %d/%d" % [it, nn]
	_check("recoller : la cassure organique tient pour tous les objets à recoller (3, 4 et 5 morceaux)", bad_items == 0, "%d replis :%s" % [bad_items, bad_list])
	_check("recoller : tant que des morceaux traînent, le pot de colle n'est pas sur le bois", view._pieces_loose())
	for k in 8:
		view._on_key(_enter())
	_check("recoller : au clavier, tout est posé", bool(Game.current_job.get("assembled", false)))
	_check("recoller : tout est posé, le pot de colle sort", not view._pieces_loose())
	var gain := Game.repair_pn_gain(Game.current_job)
	var jobs0 := Game.jobs_done
	var rm := Access.reduced_motion
	Access.reduced_motion = true
	Game.current_job["progress"] = 0.9999
	await _wait(0.3)
	_check("fin : la réparation est finie, la vue le montre", not Game.has_job() and view._state == WorkshopView.State.DONE
			and Game.jobs_done == jobs0 + 1)
	_check("fin : le gain affiché est celui de Game", view._done_gain == "{pn} +" + gain.format(), view._done_gain)
	_check("fin : le buff de production est celui de Game (×2, 20 s)", is_equal_approx(Game.buff_mult_val, 2.0) and Game.buff_left > 18.0
			and Game.buff_left <= 20.0, "×%.0f %.1f s" % [Game.buff_mult_val, Game.buff_left])
	_check("fin, mouvements réduits : l'objet ne tourne pas et ne grossit pas", is_zero_approx(view._frags_root.rotation)
			and view._frags_root.scale.is_equal_approx(Vector2.ONE) and (view._shine == null or not view._shine.visible))
	await _wait(WorkshopView.STAMP_AT + WorkshopView.STAMP_LAND + 0.2)
	_check("fin : le tampon a claqué", view._stamped and view._state == WorkshopView.State.DONE)
	Access.reduced_motion = false
	await _wait(0.2)
	_check("fin, mouvements normaux : l'objet ne tourne plus", is_zero_approx(view._frags_root.rotation))
	Access.reduced_motion = rm
	await _wait(WorkshopView.DONE_DUR)
	_check("fin : l'établi est rendu, vide", view._state == WorkshopView.State.EMPTY and view._seams == null and view._shine == null)


## 10) Prototypes du 10 déc. au soir : d'autres gestes pour recoudre et pour défroisser, derrière RepairData.proto.
func _proto_gestures(view: WorkshopView) -> void:
	_check("prototypes : éteints par défaut", RepairData.proto == "")
	for art_name: String in ["dictionnaire", "main_plate_nue", "pli_bosse"]:
		_check("image peinte présente : %s" % art_name, RepairGesture.art(art_name) != null and RepairGesture.PIVOT.has(art_name))
	for pr: Array in [["suivre", 14, "RepairRecoudreSuivre"], ["repriser", 14, "RepairRecoudreRepriser"],
			["main", 3, "RepairDefroisserMain"], ["presse", 3, "RepairDefroisserPresse"]]:
		var pn := String(pr[0])
		RepairData.proto = pn
		await _fresh_job(int(pr[1]))
		var g: RepairGesture = view._gesture
		var cls := "" if g == null else String((g.get_script() as Script).get_global_name())
		_check("prototype %s : c'est bien son geste" % pn, cls == String(pr[2]), cls)
		if g == null or not g.has_method("path_for"):
			continue
		# à la souris : on suit le trajet de chaque étape (la presse : on se pose et on tient)
		var slips0 := int(Game.current_job.get("slips", 0))
		var guard := 0
		var half_seen := false
		while not g.is_complete() and guard < 12:
			guard += 1
			var i := g.next_target()
			var pts: PackedVector2Array = g.call("path_for", i)
			_mouse(view, true, pts[0])
			for k in range(1, pts.size()):
				for s in 6:
					_move(view, pts[k - 1].lerp(pts[k], float(s + 1) / 6.0))
			if pts.size() == 1:
				await _wait(0.3)
				half_seen = half_seen or (g.prog[i] > 0.2 and g.prog[i] < 1.0)
				await _wait(0.6)
			_mouse(view, false, _last)
		_check("prototype %s : le geste se finit à la souris, étape par étape" % pn, g.is_complete() and g.done == g.n
				and bool(Game.current_job.get("assembled", false)), "%d sur %d en %d gestes" % [g.done, g.n, guard])
		_check("prototype %s : aucun faux pas pour un geste bien fait" % pn, int(Game.current_job.get("slips", 0)) == slips0)
		if pn == "presse":
			_check("prototype presse : un appui trop court ne suffit pas, il faut tenir", half_seen)
		# au clavier : choisir, valider, autant de fois qu'il y a d'étapes
		await _fresh_job(int(pr[1]))
		for k in 10:
			view._on_key(_enter())
		_check("prototype %s : le geste se finit au clavier" % pn, view._gesture != null and view._gesture.is_complete())
		# le stagiaire assembleur fait une étape : elle compte, sans rien casser
		await _fresh_job(int(pr[1]))
		view._gesture.auto_step()
		_check("prototype %s : une étape faite par le stagiaire" % pn, view._gesture.done == 1 and view._gesture.next_target() == 1)
	# « suivre » : loin de la déchirure, ou trop loin devant la couture, l'aiguille ne coud rien
	RepairData.proto = "suivre"
	await _fresh_job(14)
	var gs := view._gesture as RepairRecoudreSuivre
	var far: PackedVector2Array = gs.path_for(3)
	_mouse(view, true, far[4])
	_move(view, far[8])
	_mouse(view, false, far[8])
	_check("prototype suivre : on ne saute pas au bout de la déchirure", gs.done == 0 and gs.prog[0] < 0.01, "%.2f" % gs.prog[0])
	var st: PackedVector2Array = gs.path_for(0)
	_mouse(view, true, st[0])
	_mouse(view, false, st[0])
	_check("prototype suivre : un clic au bout de la couture coud une demi-étape", is_equal_approx(gs.prog[0], 0.5), "%.2f" % gs.prog[0])
	RepairData.proto = ""
	await _fresh_job(14)
	_check("sans prototype : le geste du jeu revient", String((view._gesture.get_script() as Script).get_global_name()) == "RepairRecoudre")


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
	await _new_gestures(view)
	await _proto_gestures(view)
	Game.current_job = {}
	Game.job_cancelled.emit()
	main.queue_free()
	await _wait(0.3)

	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
