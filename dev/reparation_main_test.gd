extends Node
## L'Atelier, décisions du 11 déc. 2026 (headless) :
## - réparer à la main paie : à la fin, la prime du mini-jeu, Game.minigame_reward("reparation", q), soit 40 s de
##   production (et deux gains d'âme) pour q = 1 ; q = étapes faites à la main / (étapes + faux pas) ; ce que pose le
##   stagiaire assembleur n'y compte pas (seul, il ne touche rien) ; une ancienne sauvegarde garde un compte juste ;
## - le tampon « À RÉPARER » bat une fois toutes les 4 s, dès qu'il paraît, et jamais en mouvements réduits ;
## - l'objet brisé attend sur le bureau (DeskBrokenItem) sans rien cacher ; un clic dessus ouvre l'Atelier ; il s'en va
##   quand la réparation est faite (la prime s'envole de lui si elle a été faite à la main) ou annulée.
## Lancer : godot --headless --path . res://dev/reparation_main_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Écart relatif entre deux montants.
static func _gap(a: BigNum, b: BigNum) -> float:
	return absf(a.to_float() - b.to_float()) / maxf(absf(b.to_float()), 1e-9)


## Une tasse en 4 étapes : `hand` faites à la main, les autres par le stagiaire assembleur, et `slips` faux pas ; puis
## la fin de la réparation. Renvoie q, la prime attendue (au taux du moment), l'Éther versé et le résumé de la fin.
func _repair(hand: int, slips: int) -> Dictionary:
	Game.current_job = {}
	Game.start_job(16, 4, 0, -1)
	for k in slips:
		Game.job_slip()
	for k in 4:
		Game.job_piece_placed(k < hand)
	var q := Game.repair_quality(Game.current_job)
	var expect := Game.base_soul_reward().mul_f(2.0 * q).add(Game.total_prod().mul_f(40.0 * q))
	var ee0 := Game.ee.copy()
	var got: Array = []
	var cb := func(_j: Dictionary, s: Dictionary) -> void: got.append(s)
	Game.repair_finished.connect(cb)
	Game._finish_repair()
	Game.repair_finished.disconnect(cb)
	return {"q": q, "expect": expect, "paid": Game.ee.sub(ee0), "sum": got[0] if got.size() == 1 else {}}


## Suit l'échelle du tampon pendant `dur` s : instants où un battement commence, échelle la plus grande, et la plus grande
## entre deux battements (de 0,75 s à 3,85 s après le début du dernier).
func _watch_badge(badge: Control, dur: float) -> Dictionary:
	var t := 0.0
	var starts: Array[float] = []
	var top := 1.0
	var calm := 1.0
	var up := false
	while t < dur:
		await get_tree().process_frame
		t += get_process_delta_time()
		var s := badge.scale.x
		if s > 1.002 and not up:
			starts.append(t)
		up = s > 1.002
		top = maxf(top, s)
		if not starts.is_empty() and t - starts[-1] > 0.75 and t - starts[-1] < 3.85:
			calm = maxf(calm, s)
	return {"starts": starts, "top": top, "calm": calm}


## Le rectangle vraiment dessiné (alpha > 0,5) de l'image `path` posée dans `cell` (pixels du jeu) ; `from_x` : seulement
## ses colonnes à droite de cette abscisse. Rect2() si rien n'y est dessiné.
static func _drawn_px(path: String, cell: Rect2, from_x: float = -INF) -> Rect2:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return Rect2()
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var a := img.get_data()
	var k := cell.size / Vector2(w, h)
	var x0 := 0 if from_x == -INF else clampi(ceili((from_x - cell.position.x) / k.x), 0, w)
	var left := -1
	var right := -1
	var top := -1
	var bottom := -1
	for x in range(x0, w):
		for y in h:
			if a[(y * w + x) * 4 + 3] > 127:
				left = x
				break
		if left >= 0:
			break
	if left < 0:
		return Rect2()
	for x in range(w - 1, left - 1, -1):
		for y in h:
			if a[(y * w + x) * 4 + 3] > 127:
				right = x
				break
		if right >= 0:
			break
	for y in h:
		for x in range(left, right + 1):
			if a[(y * w + x) * 4 + 3] > 127:
				top = y
				break
		if top >= 0:
			break
	for y in range(h - 1, top - 1, -1):
		for x in range(left, right + 1):
			if a[(y * w + x) * 4 + 3] > 127:
				bottom = y
				break
		if bottom >= 0:
			break
	return Rect2(cell.position + Vector2(left, top) * k, Vector2(right + 1 - left, bottom + 1 - top) * k)


## Gains qui s'envolent de l'objet du bureau (textes posés par le guichet juste au-dessus de lui).
static func _desk_floats(counter: Counter) -> int:
	var n := 0
	var y := DeskBrokenItem.SPOT.y - DeskBrokenItem.FLOAT_RISE
	for c in counter.get_children():
		if c is Control and (c as Control).z_index == 10 and absf((c as Control).position.y - y) < 1.0:
			n += 1
	return n


## L'objet brisé sur le bureau : sa place, son clic, son départ (réparé à la main, par le stagiaire, annulé), une partie
## chargée avec un objet en cours.
func _desk_checks(main: Node, counter: Counter, desk: DeskBrokenItem) -> void:
	var job_item := int(Game.current_job.get("item_id", -1))
	var view: ItemView = desk._view
	_check("un objet attend : il est posé sur le bureau, brisé", desk.visible and desk.item_id == job_item
			and view.item_id == job_item and view._art_texture() != null
			and view._art_texture().resource_path.ends_with("%03d_b.png" % job_item), str(desk.item_id))
	# dans le repère du guichet : l'image de l'icône (sa case de ART_CELL, centrée en (60, 58)) et sa zone de clic
	var to_counter := desk.get_transform() * view.get_transform()
	var foot := to_counter * DeskBrokenItem.VIEW_FOOT
	var img := to_counter * Rect2(Vector2(60.0, 58.0) - Vector2.ONE * ItemView.ART_CELL * 0.5, Vector2.ONE * ItemView.ART_CELL)
	_check("posé sur sa ligne de sol, à sa taille", foot.is_equal_approx(DeskBrokenItem.SPOT)
			and is_equal_approx(img.size.x, DeskBrokenItem.SIDE), "%s, %s" % [foot, img])
	# ce qu'il ne doit pas cacher (relevé sur les captures du guichet, 11 déc. 2026), ni par son image ni par son clic
	var zone := img.merge(to_counter * Rect2(Vector2.ZERO, view.size))
	var keep := {
		"la fiche de l'âme": DecorData.SOUL_FIT_LAYOUT["card"], "la bulle": DecorData.SOUL_FIT_LAYOUT["bubble"],
		"les papiers": Rect2(420.0, 386.0, 92.0, 36.0), "la loupe": Rect2(512.0, 404.0, 60.0, 28.0),
		"la sonnette": Rect2(560.0, 384.0, 52.0, 32.0), "le pot à crayons": Rect2(624.0, 356.0, 30.0, 60.0),
		"le tampon": DecorData.HOTSPOTS["stamp"], "la tasse": DecorData.DESK_HOTSPOTS["desk_mug"][1],
		"la plante": DecorData.DESK_HOTSPOTS["desk_plant"][1], "l'écriteau": DecorData.HOTSPOTS["sign"],
		"la capsule": Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE),
		"la poire": Rect2(DecorData.BUTTON_CENTER - Vector2.ONE * DecorData.BUTTON_RADIUS, Vector2.ONE * DecorData.BUTTON_RADIUS * 2.0),
		# posés par les autres chantiers du 11 déc. 2026 : signes des mini-jeux, commande du Directeur, prochain dossier
		"le signe de la fiche": MinigameSigns.RECTS["fiche"], "le signe des formulaires": MinigameSigns.RECTS["formulaires"],
		"la commande du Directeur": DirectorOrder.rect_of(), "la chemise du prochain dossier": DossierFolder.HIT,
	}
	var hidden := ""
	for k: String in keep:
		if zone.intersects(keep[k] as Rect2):
			hidden += " " + k
	_check("il ne cache rien du bureau", hidden == "", "%s :%s" % [zone, hidden])
	# décalé à droite (A-DECIDER 10, 11 déc. 2026) : au pixel vraiment dessiné, quel que soit l'objet brisé, le pot de
	# colle de l'Atelier (la marque de l'étage, le même à ses quatre paliers) se voit entier à sa gauche, et l'objet ne
	# passe ni sur les papiers ni sur le remplissage de la jauge de l'âme
	var pot := _drawn_px(FloorMarksData.DIR + "atelier_1.png", FloorMarks.rect_of("atelier", 1))
	var fill := Rect2(Counter.SPIRIT_REST + counter.spirit.gauge_pos + Vector2(2.0, 2.0), SpiritView.GAUGE_SIZE - Vector2(4.0, 4.0))
	var ids: Array[int] = []
	for i in ItemsData.ITEMS.size():
		ids.append(i)
	for i in range(100, 115):
		ids.append(i)
	var bad := ""
	var tightest := INF
	for id: int in ids:
		var path := "res://art/objets/%03d_b.png" % id
		var used := _drawn_px(path, img)
		var top := _drawn_px(path, img, fill.position.x)   # le haut du dessin, au-dessus de la jauge seulement
		tightest = minf(tightest, used.position.x - pot.end.x)
		if used.size.x <= 0.0 or used.position.x < pot.end.x or used.end.x > 420.0 \
				or (top.size.x > 0.0 and top.position.y < fill.end.y):
			bad += " %03d" % id
	_check("le pot de colle de l'Atelier se voit entier à côté de chaque objet brisé (%d), ni papiers ni jauge cachés"
			% ids.size(), pot.size.x > 0.0 and bad == "", "pot %s, écart le plus serré %.1f px :%s" % [pot, tightest, bad])
	var feet: Vector2 = DecorData.SOUL_FIT_LAYOUT["rest"] + DecorData.SOUL_FIT_LAYOUT["feet"]
	_check("ni l'âme : il est sous ses pieds, sur le plateau", img.position.y > feet.y and img.end.y <= 431.0, str(img))
	_check("teinté à l'heure de la pièce", view.self_modulate.is_equal_approx(Background.room_tint))
	view.mouse_entered.emit()
	_check("au survol, il s'éclaircit comme sur le tapis et dit son nom et ce qu'il lui faut", view._hovering
			and view.tooltip_text.contains(RepairData.item_name(job_item)) and view.tooltip_text.contains("à "), view.tooltip_text)
	view.mouse_exited.emit()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = view.size * 0.5
	view._gui_input(ev)
	await _wait(0.3)
	var atelier: Overlay = main._overlays["Atelier"]
	_check("un clic dessus ouvre l'Atelier", atelier.visible)
	atelier.close()
	await _wait(0.4)

	# réparé à la main : il reparaît entier, la prime s'envole de lui, puis il s'en va
	Access.reduced_motion = true   # le gain reste à sa place : on le retrouve
	for k in 4:
		Game.job_piece_placed()
	var n0 := _desk_floats(counter)
	Game._finish_repair()
	_check("réparé à la main : la prime s'envole de l'objet", _desk_floats(counter) == n0 + 1)
	_check("réparé : il reparaît entier le temps de s'effacer, sans plus se laisser cliquer", desk._leaving
			and view._art_texture() != null and view._art_texture().resource_path.ends_with("%03d.png" % job_item)
			and view.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	await _wait(1.3)
	_check("puis il s'en va", not desk.visible and desk.item_id == -1)

	# le stagiaire seul : il s'en va sans prime
	Game.start_job(8, 4, 0, -1)
	_check("mouvements réduits : il est posé d'un coup, sans tomber", desk.visible and desk.item_id == 8
			and desk.position.is_equal_approx(DeskBrokenItem.SPOT) and is_equal_approx(desk.modulate.a, 1.0))
	await _wait(1.3)   # le gain précédent s'est effacé
	n0 = _desk_floats(counter)
	for k in 4:
		Game.job_piece_placed(false)
	Game._finish_repair()
	_check("réparé par le stagiaire seul : rien ne s'envole", _desk_floats(counter) == n0)
	await _wait(1.3)
	_check("et il s'en va aussi", not desk.visible)

	# réparé à la main, l'Atelier ouvert : la prime est dans la fin de l'Atelier, rien ne passe par-dessus l'écran
	Game.start_job(8, 4, 0, -1)
	main._open("Atelier")
	await _wait(0.4)
	n0 = _desk_floats(counter)
	for k in 4:
		Game.job_piece_placed()
	Game._finish_repair()
	_check("réparé l'Atelier ouvert : rien ne s'envole du bureau par-dessus l'écran", _desk_floats(counter) == n0)
	# un gain du guichet pendant ce temps (une âme servie par la pince) passe sous l'écran, pas par-dessus
	counter._float_text("{ee} +1", Vector2(300.0, 300.0))
	var tag := counter.get_child(counter.get_child_count() - 1) as CanvasItem
	_check("l'Atelier ouvert : un gain du guichet passe sous l'écran", tag.z_index == 0, str(tag.z_index))
	atelier.close()
	await _wait(1.3)
	counter._float_text("{ee} +1", Vector2(300.0, 300.0))
	tag = counter.get_child(counter.get_child_count() - 1) as CanvasItem
	_check("l'écran fermé : le gain passe devant le guichet, comme avant", tag.z_index == 10, str(tag.z_index))

	# un objet qui arrive tombe sur le plateau ; un prestige l'emporte
	Access.reduced_motion = false
	Game.start_job(16, 4, 0, -1)
	# vérifié sans attendre d'image : la vue de l'Atelier prépare l'objet, l'image suivante peut durer toute la chute
	_check("un objet qui arrive tombe sur le plateau", desk.visible and desk.position.y < DeskBrokenItem.SPOT.y - 4.0
			and desk.modulate.a < 0.5, str(desk.position))
	await _wait(0.5)
	_check("et s'y pose", desk.position.is_equal_approx(DeskBrokenItem.SPOT), str(desk.position))
	var saved := Game.current_job.duplicate()
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.6)
	_check("annulé (prestige) : il s'en va", not desk.visible and desk.item_id == -1)

	# une partie chargée avec un objet en cours : il est là, posé, dès la création du guichet
	Game.current_job = saved
	var fresh := DeskBrokenItem.new()
	counter.add_child(fresh)
	_check("partie chargée avec un objet en cours : il est sur le bureau, posé", fresh.visible and fresh.item_id == 16
			and fresh._view.broken and fresh.position.is_equal_approx(DeskBrokenItem.SPOT))
	fresh.queue_free()
	Game.current_job = {}


## Attend que le tampon paraisse (au plus 1 s).
func _until_shown(badge: Control) -> bool:
	for i in 100:
		if badge.is_visible_in_tree():
			return true
		await _wait(0.01)
	return false


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.levels[Game.F_COUNTER] = 10   # une production, pour que les 40 s comptent
	Game.levels[Game.F_WORKSHOP] = 1
	Game.invalidate()
	_check("une production en cours", Game.total_prod().to_float() > 0.0, Game.total_prod().format())

	# 1) la prime : tout à la main, sans faux pas = 40 s de production et deux gains d'âme
	var r := _repair(4, 0)
	_check("tout à la main, sans faux pas : q = 1", is_equal_approx(float(r["q"]), 1.0), "%.3f" % float(r["q"]))
	var full: BigNum = Game.minigame_reward("reparation", 0.0)["ee"]   # q = 0 : ne verse rien, ne sert qu'à vérifier
	_check("q = 0 ne verse rien", full.is_zero())
	_check("la prime versée vaut 40 s de production et deux gains d'âme", _gap(r["paid"], r["expect"]) < 1e-6,
			"%s pour %s" % [(r["paid"] as BigNum).format(), (r["expect"] as BigNum).format()])
	var sum: Dictionary = r["sum"]
	_check("le résumé de la fin porte la prime (pour l'Atelier et le bureau)", sum.get("ee") is BigNum
			and _gap(sum["ee"], r["paid"]) < 1e-9)
	r = _repair(2, 0)
	_check("moitié à la main, moitié par le stagiaire : q = 0,5, prime à moitié", is_equal_approx(float(r["q"]), 0.5)
			and _gap(r["paid"], r["expect"]) < 1e-6, "q=%.3f, %s" % [float(r["q"]), (r["paid"] as BigNum).format()])
	r = _repair(0, 0)
	_check("le stagiaire seul : rien", float(r["q"]) == 0.0 and (r["paid"] as BigNum).is_zero()
			and (r["sum"] as Dictionary).get("ee") is BigNum and ((r["sum"] as Dictionary)["ee"] as BigNum).is_zero())
	r = _repair(4, 4)
	_check("tout à la main mais quatre faux pas : q = 0,5", is_equal_approx(float(r["q"]), 0.5)
			and _gap(r["paid"], r["expect"]) < 1e-6, "q=%.3f" % float(r["q"]))
	r = _repair(4, 400)
	_check("faux pas sans fin : la prime tend vers zéro sans jamais être négative", float(r["q"]) > 0.0 and float(r["q"]) < 0.01)
	_check("qualité d'un travail vide : 0", Game.repair_quality({}) == 0.0)

	# 2) une sauvegarde d'avant (ni « hand » ni « slips ») : un travail propre a tout posé à la main
	Game.current_job = {}
	Game.start_job(16, 4, 0, -1)
	Game.job_piece_placed()
	Game.job_piece_placed()
	var d := Game.to_dict()
	var job: Dictionary = (d["current_job"] as Dictionary).duplicate()
	job.erase("hand")
	job.erase("slips")
	d["current_job"] = job
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check("ancienne sauvegarde, travail propre : ses étapes comptent à la main",
			int(Game.current_job.get("hand", -1)) == 2 and int(Game.current_job.get("slips", -1)) == 0)
	job["clean"] = false
	d["current_job"] = job
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check("ancienne sauvegarde, travail taché : rien ne compte à la main (pas de prime offerte)",
			int(Game.current_job.get("hand", -1)) == 0)
	Game.current_job["hand"] = 3
	Game.current_job["slips"] = 2
	Game.from_dict(JSON.parse_string(JSON.stringify(Game.to_dict())))
	_check("sauvegarde : les étapes à la main et les faux pas sont gardés",
			int(Game.current_job.get("hand", -1)) == 3 and int(Game.current_job.get("slips", -1)) == 2)
	Game.current_job = {}

	# 3) le tampon « À RÉPARER » : un battement toutes les 4 s
	Game.from_dict({})
	Game.levels[Game.F_WORKSHOP] = 1
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.jobs_done = 3                          # l'Atelier ne s'ouvre pas tout seul
	Game.invalidate()
	var rm := Access.reduced_motion
	Access.reduced_motion = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	var badge: Control = main._atelier_badge
	_check("tampon « À RÉPARER » trouvé, caché sans objet à réparer", badge != null and not badge.is_visible_in_tree())
	if badge == null:
		get_tree().quit(1)
		return
	Game.start_job(16, 4, 0, -1)
	_check("un objet attend : le tampon paraît", await _until_shown(badge))
	var w := await _watch_badge(badge, 0.8)
	_check("il bat dès qu'il paraît", float(w["top"]) > 1.02, "max %.3f" % float(w["top"]))
	main._open("Atelier")
	await _wait(0.4)
	_check("l'Atelier ouvert : le tampon s'efface", not badge.is_visible_in_tree())
	# mesuré au retour, à images régulières (l'arrivée de l'objet prépare l'Atelier : une image plus longue que les
	# autres peut y avaler le début du premier battement)
	(main._overlays["Atelier"] as Overlay).close()
	_check("l'Atelier refermé : il revient", await _until_shown(badge))
	w = await _watch_badge(badge, 4.7)
	var st: Array = w["starts"]
	_check("revenu, il bat tout de suite (il reprend au début)", st.size() >= 1 and float(st[0]) < 0.25, str(st))
	_check("puis une fois toutes les 4 s", st.size() == 2 and absf(float(st[1]) - float(st[0]) - 4.0) < 0.15, str(st))
	_check("un vrai battement, au repos entre deux", float(w["top"]) > 1.05 and float(w["calm"]) <= 1.0005,
			"max %.3f, entre deux %.4f" % [float(w["top"]), float(w["calm"])])
	Access.reduced_motion = true
	main._open("Atelier")
	await _wait(0.4)
	(main._overlays["Atelier"] as Overlay).close()
	await _until_shown(badge)
	w = await _watch_badge(badge, 4.6)
	_check("mouvements réduits : il ne bat jamais", float(w["top"]) <= 1.0005, "max %.4f" % float(w["top"]))
	Access.reduced_motion = false
	w = await _watch_badge(badge, 4.2)
	_check("mouvements réduits décochés en cours de partie : il rebat", float(w["top"]) > 1.05, "max %.3f" % float(w["top"]))

	# 4) l'objet brisé attend sur le bureau
	var counter: Counter = main._counter
	var desk: DeskBrokenItem = null
	for c in counter.get_children():
		if c is DeskBrokenItem:
			desk = c
	_check("l'objet du bureau est un enfant du guichet, devant l'âme, la fiche et le plateau", desk != null
			and desk.get_index() > counter.card.get_index() and desk.get_index() > counter.spirit.get_index())
	if desk != null:
		await _desk_checks(main, counter, desk)
	Access.reduced_motion = rm

	Game.current_job = {}
	Game.job_cancelled.emit()
	main.queue_free()
	await _wait(0.2)
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
