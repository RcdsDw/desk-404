extends Node
## Le coin que découvre le registre replié (RoomCorner, chantier du 12 déc. 2026), en headless. Il vérifie :
## 1. la table : une déco par étage (huit, chacune liée à un étage différent), au plan « coin », une image par palier ;
##    rien dans la bande de la languette (x 1232..1280) : ni déco, ni stagiaire au travail ; la trappe des réserves
##    (TrappeData, 12 déc.) va jusqu'au bord droit, sous aucun dessin de la languette, sa plaque à gauche de x 1232, son
##    flanc ouvert vers x 1160, et elle couvre la case des objets à droite de son rideau (TrappeData.MOUTH_X) ;
## 2. dans la scène : le coin est un enfant de Background, caché tant que `Background.corner_shown` est faux ; la trappe
##    est devant les décos et les stagiaires ; rien de cliquable ; toutes ses images (fond, raccord, trappe, décos à
##    tous leurs paliers) sont chargées à la création de la scène ;
## 3. une déco par étage : au début, le seul distributeur de tickets (Guichet d'Accueil) ; quatre étages, quatre ; huit,
##    huit ;
## 4. coin caché : une déco gagnée attend dans la file des stagiaires (son garde-fou retenu) et la marque de la pièce
##    passe devant ; le coin découvert, son équipe entre (à pied, par la droite, devant le paillasson : jamais derrière
##    la trappe, on les voit en entier) et la pose, puis ressort par la droite ;
##    coin visible : la marque de la pièce, puis la déco du coin (en nacelle), une équipe à la fois ;
##    `RoomCorner.wait_for_view` faux : coin caché, elle paraît d'un coup, sans personne ;
## 5. la suite des tubes dans le coin paraît avec la marque des Tubes, posée par la même équipe (pas de poseur à elle) ;
## 6. mouvements réduits : la déco est posée d'un coup, sans personne ;
## 7. réincarnation : les décos repartent de zéro, une déco qui attendait n'attend plus ; sauvegarde et rechargement :
##    une déco qui attendait son équipe est là, posée net ;
## 8. pendant toutes ces poses, aucune image chargée en jeu.
## Lancer : godot --headless --path . res://dev/coin_test.tscn

const TAB := Rect2(1232.0, 0.0, 48.0, 720.0)   # la languette du registre replié

var _bad := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print(("ok    " if ok else "ÉCHEC ") + what)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _start() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


func _levels(lv: Array) -> void:
	for i in 8:
		Game.levels[i] = int(lv[i])
	Game.invalidate()


## La file des stagiaires vide, rien qui retienne, aucune petite action prévue ; une marque laissée en attente est posée.
func _reset_crew() -> void:
	OfficeCrew._shows.clear()
	OfficeCrew._queue.clear()
	for m: String in FloorMarksData.MARKS.keys() + FloorMarksData.CORNER.keys():
		if FloorMarks.waiting(m):
			FloorMarks.placed(m, false)
	OfficeCrew._calm = 0.0
	OfficeCrew.quiet = ""
	OfficeCrew._next_in = 1.0e9
	OfficeCrew.journal.clear()
	Game.capsules_waiting = 0
	Game.capsule_wait = 1.0e9


## Les décos du coin visibles en ce moment, par nom.
func _corner_visible(fm: FloorMarks) -> Array:
	var out: Array = []
	for name: String in fm._nodes:
		if (fm._nodes[name] as TextureRect).visible:
			out.append(name)
	out.sort()
	return out


func _corner_marks(main: Node) -> FloorMarks:
	for fm: Node in main.find_children("*", "FloorMarks", true, false):
		if (fm as FloorMarks).plane == "coin":
			return fm as FloorMarks
	return null


## Les pieds de chaque stagiaire de l'action `s` au temps `t` (pixels du jeu).
func _feet_at(s: Dictionary, t: float) -> Array:
	var base := Vector2.ZERO
	if s.has("nacelle"):
		var nc: Dictionary = s["nacelle"]
		var keys: Array = nc["keys"]
		var y := float(keys[keys.size() - 1][1])
		for i in keys.size() - 1:
			if t >= float(keys[i][0]) and t < float(keys[i + 1][0]):
				var u := (t - float(keys[i][0])) / maxf(0.001, float(keys[i + 1][0]) - float(keys[i][0]))
				y = lerpf(float(keys[i][1]), float(keys[i + 1][1]), u * u * (3.0 - 2.0 * u))
		base = Vector2(float(nc["x"]), y)
	var out: Array = []
	for a: Dictionary in s["actors"]:
		for g: Array in a["segs"]:
			if t >= float(g[0]) and t <= float(g[1]):
				out.append(base + (g[2] as Vector2).lerp(g[3], (t - float(g[0])) / maxf(0.001, float(g[1]) - float(g[0]))))
				break
	return out


## Joue l'action en cours jusqu'au bout (pas de 0,05 s). Rend [pieds au moment de la pose, l'action].
func _play_show() -> Array:
	var s: Dictionary = OfficeCrew._shows[0]
	var at_cue: Array = []
	while OfficeCrew.busy() and is_same(OfficeCrew._shows[0], s):
		if at_cue.is_empty() and float(s["clock"]) >= float(s["cue_t"]):
			at_cue = _feet_at(s, float(s["cue_t"]))
		OfficeCrew._direct(0.05)
	return [at_cue, s]


## Les pieds des stagiaires de l'action à pied `s` qui passent derrière la trappe des réserves (dans sa largeur, plus
## bas que le haut de son image : on ne verrait que le haut de leur crâne), relevés le long de leurs trajets.
func _behind_trappe(s: Dictionary) -> Array:
	var out: Array = []
	for a: Dictionary in s["actors"]:
		for g: Array in a["segs"]:
			if String(g[4]) == "none":
				continue
			for k in 11:
				var p: Vector2 = (g[2] as Vector2).lerp(g[3], float(k) / 10.0)
				if p.x > TrappeData.RECT.position.x - 10.0 and p.x < 1290.0 and p.y >= TrappeData.RECT.position.y:
					out.append(p)
	return out


## Vrai si, à la fin de l'action à pied `s`, tous sont sortis par la droite, hors de l'écran.
func _out_right(s: Dictionary) -> bool:
	for a: Dictionary in s["actors"]:
		var segs: Array = a["segs"]
		var last: Array = segs[segs.size() - 1]
		if String(last[4]) != "none" and (last[3] as Vector2).x < 1280.0 + 20.0:
			return false
	return true


func _ready() -> void:
	seed(404)
	OfficeCrew._rng.seed = 404
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	OfficeCrew.enabled = true
	Background.decor_progress = true
	Background.corner_shown = false
	# [decor] les meubles du coin là d'emblée (portemanteau, paillasson : le chapeau, le bouquet et le coussin s'y posent) ;
	# le décor qui arrive en cours de partie a son test : dev/decor_progressif_test
	var was_pieces := DecorPieces.enabled
	DecorPieces.enabled = false

	# 1. la table
	var floors: Dictionary = {}
	var missing: Array[String] = []
	var in_tab: Array[String] = []
	for name: String in FloorMarksData.CORNER:
		var e: Dictionary = FloorMarksData.CORNER[name]
		floors[int(e["index"])] = name
		var rects: Array = e["rects"]
		for t in rects.size():
			if not ResourceLoader.exists(FloorMarksData.DIR + "%s_%d.png" % [name, t + 1]):
				missing.append("%s_%d" % [name, t + 1])
			var r: Rect2 = rects[t]
			if r.intersects(TAB) or r.position.x < 880.0:
				in_tab.append("%s %s" % [name, r])
		if FloorMarks.LINKED.has(name):
			continue
		# où ils travaillent : celui qui pose, et l'aide au carton, à 46 px derrière lui ; une nacelle à une ou deux places
		var at: Vector2 = e["at"]
		# la planche de la nacelle (une ou deux places), ou un stagiaire à pied (son crâne, le plus large)
		var half: float = float([55.0, 95.0][clampi(int(e["crew"]), 1, 2) - 1]) * 0.5 * OfficeCrew.size_k if String(e["show"]) == "nacelle" else 22.0
		var xs := [at.x]
		if String(e["show"]) == "pied" and int(e["crew"]) >= 2:
			xs.append(at.x - float(e["face"]) * 46.0)
		for x: float in xs:
			if x + half > TAB.position.x or x - half < 880.0:
				in_tab.append("%s : stagiaire à x %d" % [name, x])
	_check(FloorMarksData.CORNER.size() == 8 and floors.size() == 8 and floors.keys().min() == 0 and floors.keys().max() == 7,
		"une déco par étage dans le coin (%d, étages %s)" % [FloorMarksData.CORNER.size(), floors.keys()])
	var planes_ok := true
	for name: String in FloorMarksData.CORNER:
		planes_ok = planes_ok and String(FloorMarksData.CORNER[name]["plane"]) == "coin"
	_check(planes_ok and missing.is_empty(), "toutes au plan « coin », une image par palier %s" % ["" if missing.is_empty() else str(missing)])
	_check(in_tab.is_empty(), "rien sous la languette (x 1232..1280) ni à gauche du coin : décos, stagiaires au travail %s" % [
		"" if in_tab.is_empty() else str(in_tab)])
	# [trappe] au bord droit (12 déc.) : la languette n'est dessinée que sur sa partie haute (plus de tampon « À RÉPARER »
	# depuis le 12 déc., agent bulles)
	var tun: Rect2 = TrappeData.RECT
	var tab_drawn := Rect2(TAB.position + PapierLanguette.tab_rect().position, PapierLanguette.tab_rect().size)
	_check(is_equal_approx(tun.end.x, 1280.0) and tun.position.x <= TrappeData.MOUTH_X and tun.position.y <= DecorData.BELT_CLIP.position.y
		and tun.end.y >= DecorData.BELT_CLIP.end.y and not tun.intersects(tab_drawn) and TrappeData.PLATE_RIGHT <= TAB.position.x
		and absf(TrappeData.FLANK_X - 1160.0) <= 5.0 and TrappeData.MOUTH_X > 1100.0 and TrappeData.MOUTH_X < TrappeData.FLANK_X
		and TrappeData.SEAM_XL <= TrappeData.MOUTH_X,
		"la trappe des réserves au bord droit (x %d..1280), sous aucun dessin de la languette, plaque à gauche de x 1232 (%.1f), flanc ouvert à x %.1f, couvre la case des objets (y %d..%d) à droite de son rideau (x %.1f)" % [
			tun.position.x, TrappeData.PLATE_RIGHT, TrappeData.FLANK_X, DecorData.BELT_CLIP.position.y, DecorData.BELT_CLIP.end.y, TrappeData.MOUTH_X])

	# 2. la scène : le coin, caché ; ses images chargées
	_check(not Background._tex_cache.has("coin_fond") and not FloorMarks._tex.has("coin_accueil_1"),
		"avant la scène du jeu : aucune image du coin en mémoire")
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)
	Game.ee = BigNum.from_float(1.0e30)
	_levels([1, 0, 0, 0, 0, 0, 0, 0])
	var main := _start()
	await _wait(0.6)
	var corners := main.find_children("*", "RoomCorner", true, false)
	var rc: RoomCorner = corners[0] if corners.size() == 1 else null
	_check(rc != null and rc.get_parent() is Background, "le coin est un enfant de Background (derrière l'âme et le guichet)")
	if rc == null:
		get_tree().quit(1)
		return
	_check(not rc.visible, "registre ouvert : le coin n'est pas dessiné")
	var fm := _corner_marks(main)
	var crews := main.find_children("*", "OfficeCrew", true, false)
	var crew: OfficeCrew = null
	for c: Node in crews:
		if (c as OfficeCrew).plane == "coin":
			crew = c
	_check(fm != null and crew != null and rc.is_ancestor_of(fm) and rc.is_ancestor_of(crew),
		"ses décos et ses stagiaires sont dans le coin")
	var box_i := fm.get_parent().get_index() if fm != null else -1
	_check(rc._tunnel != null and rc._tunnel.get_parent() == rc and rc._tunnel.get_index() > box_i,
		"la trappe est devant les décos et les stagiaires du coin")
	_check(rc._tunnel != null and Rect2(rc._tunnel.position, rc._tunnel.size).is_equal_approx(TrappeData.RECT) and rc._tunnel.texture != null
		and absf(rc._tunnel.texture.get_size().aspect() - TrappeData.RECT.size.aspect()) < 0.01,
		"[trappe] posée à TrappeData.RECT, son image aux mêmes proportions")
	var clickable: Array[String] = []
	var controls: Array = [rc]
	controls.append_array(rc.find_children("*", "Control", true, false))
	for n: Node in controls:
		if n is Control and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			clickable.append(String(n.name))
	_check(clickable.is_empty(), "rien de cliquable dans le coin %s" % ["" if clickable.is_empty() else str(clickable)])
	var unloaded: Array[String] = []
	for n: String in ["coin_fond", "coin_raccord", "coin_tunnel"]:
		if Background._tex_cache.get(n) == null:
			unloaded.append(n)
	for name: String in FloorMarksData.CORNER:
		for t in (FloorMarksData.CORNER[name]["rects"] as Array).size():
			if FloorMarks._tex.get("%s_%d" % [name, t + 1]) == null:
				unloaded.append("%s_%d" % [name, t + 1])
	_check(unloaded.is_empty(), "toutes les images du coin chargées à la création de la scène %s" % ["" if unloaded.is_empty() else str(unloaded)])
	Background.corner_shown = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check(rc.visible, "le registre se replie : le coin se voit")
	Background.corner_shown = false
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not rc.visible, "le registre rouvert : le coin est de nouveau caché")

	# 3. une déco par étage
	_check(_corner_visible(fm) == ["coin_accueil"], "début de partie : le seul distributeur de tickets %s" % [_corner_visible(fm)])
	_levels([1, 1, 1, 1, 0, 0, 0, 0])
	await _wait(0.8)
	_check(_corner_visible(fm).size() == 4, "quatre étages (un chargement) : quatre décos, posées net %s" % [_corner_visible(fm)])
	_levels([1, 1, 1, 1, 1, 1, 1, 1])
	await _wait(0.8)
	_check(_corner_visible(fm).size() == 8, "huit étages : huit décos %s" % [_corner_visible(fm)])

	# 4. coin caché : la déco attend son équipe, la marque de la pièce passe devant
	var caches0 := [FloorMarks._tex.size(), Background._tex_cache.size(), OfficeCrew._tex.size()]
	_levels([1, 0, 0, 0, 0, 0, 0, 0])
	await _wait(0.8)
	_reset_crew()
	var tri: TextureRect = fm._nodes["coin_tri"]
	_check(Game.buy(Game.F_SORT, 1), "achat du Tri, coin caché")
	_check(FloorMarks.waiting("coin_tri") and not tri.visible and OfficeCrew._queue.size() == 2,
		"coin caché : la caisse des objets perdus attend son équipe (file : %d)" % OfficeCrew._queue.size())
	for i in 900:
		OfficeCrew._direct(0.1)
	var names: Array = []
	for j: Array in OfficeCrew.journal:
		names.append(String(j[0]))
	_check(names == ["tri"] and not FloorMarks.waiting("tri") and FloorMarks.waiting("coin_tri") and not tri.visible
		and OfficeCrew._queue.size() == 1, "quatre-vingt-dix secondes plus tard : la marque de la pièce est posée, la déco du coin attend toujours %s" % [names])
	Background.corner_shown = true
	await get_tree().process_frame
	var waited := 0.0
	while not OfficeCrew.busy() and waited < 10.0:
		OfficeCrew._direct(0.05)
		waited += 0.05
	var s0: Dictionary = OfficeCrew._shows[0] if OfficeCrew.busy() else {}
	_check(String(s0.get("mark", "")) == "coin_tri" and String(s0.get("kind", "")) == "walk" and String(s0.get("plane", "")) == "coin",
		"le registre replié : l'équipe de la caisse entre à pied dans le coin (%.1f s)" % waited)
	if not s0.is_empty():
		var r := _play_show()
		var feet: Array = r[0]
		var far := true
		for f: Vector2 in feet:
			far = far and f.x > 900.0 and f.x < TAB.position.x - 20.0
		_check(feet.size() == 2 and far, "deux stagiaires au travail, loin de la languette %s" % [feet])
		_check(_out_right(r[1]), "ils ressortent par la droite, hors de l'écran")
		var hid := _behind_trappe(r[1])
		_check(hid.is_empty(), "on les voit en entier : personne ne passe derrière la trappe des réserves %s" % [hid.slice(0, 3)])
	_check(not FloorMarks.waiting("coin_tri") and tri.visible, "la caisse des objets perdus est posée")

	# … coin visible : la marque de la pièce, puis la déco du coin en nacelle, une équipe à la fois
	_reset_crew()
	_check(Game.buy(Game.F_WORKSHOP, 1), "achat de l'Atelier, coin visible")
	var order: Array = []
	var worst := 0
	var nacelle_x := -1.0
	for i in 1200:
		OfficeCrew._direct(0.05)
		worst = maxi(worst, OfficeCrew._shows.size())
		if OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("mark", "")) == "coin_atelier" and nacelle_x < 0.0:
			nacelle_x = float(((OfficeCrew._shows[0] as Dictionary)["nacelle"] as Dictionary)["x"])
		if OfficeCrew.journal.size() > order.size():
			order.append(String(OfficeCrew.journal[OfficeCrew.journal.size() - 1][0]))
	var sorted_order := order.duplicate()
	sorted_order.sort()
	_check(worst == 1 and sorted_order == ["atelier", "coin_atelier"], "une seule équipe à la fois : la pièce et le coin, l'une après l'autre %s" % [order])
	_check(nacelle_x > 880.0 and nacelle_x < TAB.position.x - 30.0 and not FloorMarks.waiting("coin_atelier")
		and (fm._nodes["coin_atelier"] as TextureRect).visible, "le miroir recollé est posé depuis la nacelle (x %d)" % nacelle_x)

	# … `wait_for_view` faux : coin caché, la déco paraît d'un coup
	Background.corner_shown = false
	_levels([1, 1, 1, 1, 0, 0, 0, 0])
	await _wait(0.6)
	_reset_crew()
	RoomCorner.wait_for_view = false
	_check(Game.buy(Game.F_ARCHIVES, 1), "achat des Archives, coin caché, sans attente")
	var cart: TextureRect = fm._nodes["coin_archives"]
	_check(cart.visible and not FloorMarks.waiting("coin_archives") and OfficeCrew._queue.size() == 1
		and String(OfficeCrew._queue[0]["mark"]) == "archives", "wait_for_view faux : le chariot paraît d'un coup, seule la marque de la pièce attend")
	RoomCorner.wait_for_view = true

	# 5. la suite des tubes paraît avec la marque des Tubes, sans poseur à elle
	Background.corner_shown = true
	_levels([1, 1, 1, 0, 0, 0, 0, 0])
	await _wait(0.6)
	_reset_crew()
	_check(Game.buy(Game.F_TUBES, 1), "achat des Tubes, coin visible")
	Game.capsule_wait = 1.0e9   # le premier achat des Tubes tire la première capsule : aucune ne tombe pendant l'essai
	var ctubes: TextureRect = fm._nodes["coin_tubes"]
	_check(not ctubes.visible and not FloorMarks.waiting("coin_tubes") and OfficeCrew._queue.size() == 1,
		"la suite des tubes attend la marque des Tubes (aucune équipe à elle)")
	order.clear()
	for i in 1200:
		OfficeCrew._direct(0.05)
		if OfficeCrew.journal.size() > order.size():
			order.append(String(OfficeCrew.journal[OfficeCrew.journal.size() - 1][0]))
	_check(order == ["tubes"] and ctubes.visible and fm._shown["coin_tubes"] == 1, "posée avec les tubes de la pièce, par la même équipe %s" % [order])
	var caches1 := [FloorMarks._tex.size(), Background._tex_cache.size(), OfficeCrew._tex.size()]

	# 6. mouvements réduits : posée d'un coup, sans personne
	Access.reduced_motion = true
	_levels([1, 1, 1, 1, 1, 0, 0, 0])
	await _wait(0.6)
	_reset_crew()
	_check(Game.buy(Game.F_MARKET, 1), "achat de la Bourse, mouvements réduits")
	OfficeCrew._direct(0.05)
	_check((fm._nodes["coin_reves"] as TextureRect).visible and not FloorMarks.waiting("coin_reves") and OfficeCrew.journal.is_empty(),
		"mouvements réduits : le coussin lune est posé d'un coup, sans stagiaire")
	Access.reduced_motion = false

	# 7. réincarnation : tout repart de zéro, même une déco qui attendait
	Background.corner_shown = false
	_levels([1, 1, 1, 1, 1, 1, 0, 0])
	await _wait(0.6)
	_reset_crew()
	_check(Game.buy(Game.F_LOVE, 1) and FloorMarks.waiting("coin_amours"), "achat des Amours, coin caché : le bouquet attend")
	Game._reset_run()
	await _wait(0.8)
	_check(_corner_visible(fm).is_empty() and not FloorMarks.waiting("coin_amours"),
		"réincarnation : plus aucune déco dans le coin, le bouquet n'attend plus %s" % [_corner_visible(fm)])
	for i in 900:
		OfficeCrew._direct(0.1)   # l'équipe de la pièce qui était entrée finit son tour : rien n'est posé
	_check(OfficeCrew._queue.is_empty() and not OfficeCrew.busy() and _corner_visible(fm).is_empty(),
		"puis la file des stagiaires se vide d'elle-même, le coin reste vide")

	# … sauvegarde et rechargement : une déco qui attendait son équipe est posée net
	Game.ee = BigNum.from_float(1.0e30)
	_levels([1, 1, 1, 1, 1, 1, 1, 0])
	await _wait(0.8)
	_reset_crew()
	_check(Game.buy(Game.F_DIRECTION, 1) and FloorMarks.waiting("coin_direction"), "achat de la Direction, coin caché : le chapeau attend")
	_check(caches1 == [FloorMarks._tex.size(), Background._tex_cache.size(), OfficeCrew._tex.size()] and caches0 == caches1,
		"pendant toutes ces poses, aucune image chargée en jeu (marques, décor, stagiaires : %s)" % [caches1])
	SaveManager.save_game()
	main.queue_free()
	await _wait(0.3)
	Game.from_dict({})
	SaveManager.load_game()
	main = _start()
	await _wait(0.8)
	fm = _corner_marks(main)
	_check(fm != null and _corner_visible(fm).size() == 8 and not FloorMarks.waiting("coin_direction")
		and is_equal_approx((fm._nodes["coin_direction"] as TextureRect).modulate.a, 1.0),
		"rechargé : les huit décos sont là, le chapeau posé net %s" % [_corner_visible(fm) if fm != null else []])

	Access.reduced_motion = was_reduced
	Background.corner_shown = false
	main.queue_free()
	await _wait(0.2)
	DecorPieces.enabled = was_pieces
	SaveManager.delete_save()
	print("PROBLÈMES: ", _bad)
	get_tree().quit(1 if _bad > 0 else 0)
