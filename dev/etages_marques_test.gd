extends Node
## Les marques des étages dans la pièce (FloorMarks, headless) : allumées par défaut (`Background.decor_progress`,
## décision du 11 déc.) ; éteintes, rien n'est ajouté à la scène ; allumées, chaque étage pose sa marque à son premier
## niveau et elle change à chacun de ses paliers (`"tiers"` de `FloorMarksData.MARKS`) ; un étage perdu (réincarnation,
## les marques repartent de zéro) la retire ; mouvements
## réduits : elle est posée d'un coup ; aucune marque n'empiète sur le tapis, la poire, la place de la capsule ni la
## case de l'âme ; sur le guichet, rien ne déborde (le plateau, la façade). La note de service s'écarte de la marque qui
## arrive.
## Le point d'accroche des poseurs : sans poseur, un achat qui franchit un palier montre la marque tout de suite ; avec
## un poseur (`FloorMarks.placer`), il est prévenu (marque, étage, palier, place à l'écran) et le nouveau dessin
## n'apparaît qu'à `FloorMarks.placed` ; un poseur muet ne laisse jamais une marque invisible.
## Lancer : godot --headless --path . res://dev/etages_marques_test.tscn

var _fails: int = 0
var _calls: Array = []   # ce que le poseur d'essai a reçu pour la pièce du guichet : [marque, étage, palier, place]
var _corner_calls: Array = []   # … et pour le coin découvert par le registre replié (plan « coin », coin_test)


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _marks(n: Node, out: Array) -> void:
	if n is FloorMarks:
		out.append(n)
	for c in n.get_children():
		_marks(c, out)


func _start() -> Node:
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.ee = BigNum.from_float(1.0e30)
	Game.levels[Game.F_COUNTER] = 1   # le Guichet d'Accueil ouvert : le Tri peut s'acheter
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


## Le poseur d'essai : il note l'appel et ne dit pas « posée » (le test le dit lui-même). Les décos du coin (coin caché,
## elles attendent leur poseur) sont notées à part et posées aussitôt : leur test est coin_test.
func _poseur(mark: String, floor_index: int, tier: int, rect: Rect2) -> void:
	if FloorMarksData.CORNER.has(mark):
		_corner_calls.append([mark, floor_index, tier, rect])
		FloorMarks.placed.call_deferred(mark, false)
		return
	_calls.append([mark, floor_index, tier, rect])


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	SaveManager.set_process(false)
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	# [decor] les pièces du décor là d'emblée (le chapeau, le bouquet et le coussin du coin s'y posent) ; le décor qui
	# arrive en cours de partie a son test : dev/decor_progressif_test
	var was_pieces := DecorPieces.enabled
	DecorPieces.enabled = false
	var nt: int = FloorMarksData.TIER_COUNT
	var tiers: Array = FloorMarksData.MARKS["tri"]["tiers"]   # les paliers du Tri, qui sert aux essais d'achat

	var steps_ok := nt == 4
	for name: String in FloorMarksData.MARKS:
		var tt: Array = FloorMarksData.MARKS[name]["tiers"]
		steps_ok = steps_ok and tt.size() == nt and int(tt[0]) == 1 and FloorMarks.tier_of(name, 0) == 0 and FloorMarks.tier_of(name, 100000) == nt
		for k in tt.size():
			steps_ok = steps_ok and FloorMarks.tier_of(name, int(tt[k])) == k + 1 and FloorMarks.tier_of(name, int(tt[k]) - 1) == k
			steps_ok = steps_ok and (k == 0 or int(tt[k]) > int(tt[k - 1]))
	_check("quatre paliers par étage, le premier au niveau 1, chacun à son niveau", steps_ok)

	# les images et leur place
	# l'âme : sa case, jusqu'à ses pieds (les marques du mur sont derrière elle ; celles du guichet ne doivent pas la cacher)
	var feet: Vector2 = DecorData.SOUL_FIT_LAYOUT["feet"]
	var soul := Rect2(DecorData.SOUL_FIT_LAYOUT["rest"], Vector2((DecorData.SOUL_FIT_LAYOUT["box"] as Vector2).x, feet.y - 8.0))
	var pear := Rect2(DecorData.BUTTON_CENTER - Vector2.ONE * DecorData.BUTTON_RADIUS, Vector2.ONE * DecorData.BUTTON_RADIUS * 2.0)
	var capsule := Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE)
	var missing := 0
	var clash: Array[String] = []
	for name: String in FloorMarksData.MARKS:
		var e: Dictionary = FloorMarksData.MARKS[name]
		if (e["rects"] as Array).size() != nt:
			missing += 1
			continue
		for t in nt:
			if FloorMarks.tex("%s_%d" % [name, t + 1]) == null:
				missing += 1
			var r: Rect2 = (e["rects"] as Array)[t]
			var front := String(e["plane"]) == "devant"
			if r.intersects(DecorData.BELT_CLIP) or r.intersects(pear) or r.intersects(capsule) or (front and r.intersects(soul)) or r.end.x > 880.0:
				clash.append("%s %d" % [name, t + 1])
	_check("une image par étage et par palier (7 × %d)" % nt, missing == 0 and FloorMarksData.MARKS.size() == 7, "%d manquantes" % missing)
	_check("aucune marque sur le tapis, la poire ni la capsule ; aucune devant l'âme", clash.is_empty(), ", ".join(clash))
	# sur le guichet, rien ne déborde (11 déc. : « les pots que le stagiaire pose dépassent vers le bas du bureau ») : ce
	# qui est posé sur le plateau reste au-dessus de son bord avant, ce qui est accroché à la façade reste dedans
	var spill: Array[String] = []
	for name: String in FloorMarksData.MARKS:
		var e: Dictionary = FloorMarksData.MARKS[name]
		if String(e["plane"]) != "devant":
			continue
		for r: Rect2 in e["rects"]:
			var on_top := r.position.y < DecorData.CUT   # sur le plateau : le stagiaire monte de derrière le guichet
			if (on_top and r.end.y > FloorMarksData.DESK_EDGE) or (not on_top and not FloorMarksData.FACADE.encloses(r)):
				spill.append("%s %s" % [name, r])
	_check("sur le guichet, rien ne déborde : le plateau garde ses objets au-dessus de son bord, la façade les siens",
		spill.is_empty(), ", ".join(spill))

	# allumé par défaut ; éteint : rien dans la scène
	_check("les marques sont allumées par défaut", Background.decor_progress)
	_check("aucun poseur branché hors de la scène du jeu", not FloorMarks.placer.is_valid())
	var crew_was := OfficeCrew.enabled
	OfficeCrew.enabled = false   # les stagiaires (le poseur du jeu) ont leur test, stagiaires_test : ici, les marques seules
	Background.decor_progress = false
	var main := _start()
	await _wait(0.6)
	var found: Array = []
	_marks(main, found)
	_check("éteint : aucun nœud ajouté au décor", found.is_empty(), "%d" % found.size())
	main.queue_free()
	await _wait(0.3)

	# allumé : trois plans (au mur, sur le guichet, dans le coin que découvre le registre replié), rien de visible dans la
	# pièce avec le seul Guichet d'Accueil (dans le coin, sa déco : le distributeur de tickets)
	Background.decor_progress = true
	main = _start()
	await _wait(0.6)
	found.clear()
	_marks(main, found)
	_check("allumé : trois plans (au mur, sur le guichet, dans le coin)", found.size() == 3, "%d" % found.size())
	var nodes: Dictionary = {}
	var corner_nodes: Dictionary = {}
	for fm: FloorMarks in found:
		if fm.plane == "coin":
			corner_nodes.merge(fm._nodes)
		else:
			nodes.merge(fm._nodes)
	var shown := 0
	for name: String in nodes:
		if (nodes[name] as TextureRect).visible:
			shown += 1
	_check("début de partie : la pièce est celle de la planche (aucune marque)", nodes.size() == 7 and shown == 0, "%d visibles" % shown)
	var corner_shown: Array = []
	for name: String in corner_nodes:
		if (corner_nodes[name] as TextureRect).visible:
			corner_shown.append(name)
	_check("début de partie : dans le coin, la seule déco du Guichet d'Accueil", corner_nodes.size() == FloorMarksData.CORNER.size()
		and corner_shown == ["coin_accueil"], str(corner_shown))

	# sans poseur : un achat ouvre le Tri, sa marque apparaît tout de suite (en grandissant), puis elle est posée
	_check("achat du Tri", Game.buy(Game.F_SORT, 1))
	var tri: TextureRect = nodes["tri"]
	_check("sans poseur : la marque apparaît dès l'achat", tri.visible and tri.texture == FloorMarks.tex("tri_1"))
	await _wait(0.8)
	_check("la marque du Tri est posée (palier 1)", tri.visible and is_equal_approx(tri.modulate.a, 1.0) and tri.scale.is_equal_approx(Vector2.ONE))

	# avec un poseur : il est prévenu, et l'ancien dessin reste tant qu'il n'a pas dit « posée »
	FloorMarks.placer = _poseur
	Game.levels[Game.F_SORT] = int(tiers[1]) - 1
	await _wait(0.4)
	_check("un palier non franchi ne dérange pas le poseur", _calls.is_empty() and tri.texture == FloorMarks.tex("tri_1"))
	_check("achat du niveau du palier 2", Game.buy(Game.F_SORT, 1))
	var want: Rect2 = (FloorMarksData.MARKS["tri"]["rects"] as Array)[1]
	_check("le poseur est prévenu : marque, étage, palier, place à l'écran", _calls.size() == 1 and String(_calls[0][0]) == "tri"
		and int(_calls[0][1]) == Game.F_SORT and int(_calls[0][2]) == 2 and (_calls[0][3] as Rect2).is_equal_approx(want)
		and FloorMarks.rect_of("tri", 2).is_equal_approx(want), str(_calls))
	await _wait(0.6)
	_check("tant que la marque n'est pas posée, l'ancien dessin reste", tri.texture == FloorMarks.tex("tri_1"))
	FloorMarks.placed("tri")
	_check("« posée » : le nouveau dessin apparaît", tri.texture == FloorMarks.tex("tri_2"))
	await _wait(0.7)
	_check("après le sursaut, la marque est au repos", tri.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(tri.modulate.a, 1.0))

	# une marque neuve confiée au poseur : rien de visible avant « posée » ; « posée » sans sursaut : posée net
	_calls.clear()
	_check("achat de l'Atelier", Game.buy(Game.F_WORKSHOP, 1))
	var pot: TextureRect = nodes["atelier"]
	await _wait(0.4)
	_check("marque neuve : invisible tant qu'elle n'est pas posée", _calls.size() == 1 and int(_calls[0][2]) == 1 and not pot.visible)
	FloorMarks.placed("atelier", false)
	_check("« posée » sans sursaut : la marque est là, nette", pot.visible and pot.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(pot.modulate.a, 1.0))

	# un poseur muet : la marque apparaît d'elle-même après le délai du garde-fou
	var timeout_was := FloorMarks.place_timeout
	FloorMarks.place_timeout = 0.3
	_calls.clear()
	_check("achat des Tubes", Game.buy(Game.F_TUBES, 1))
	var tubes: TextureRect = nodes["tubes"]
	_check("poseur muet : pas encore de marque", _calls.size() == 1 and not tubes.visible)
	await _wait(0.7)
	_check("poseur muet : la marque apparaît d'elle-même", tubes.visible)
	FloorMarks.place_timeout = timeout_was
	FloorMarks.placer = Callable()

	# les paliers sans achat (un chargement) : posés nets, sans poseur
	for k in range(1, nt):
		Game.levels[Game.F_SORT] = int(tiers[k])
		await _wait(0.4)
		_check("niveau %d : palier %d" % [int(tiers[k]), k + 1], tri.texture == FloorMarks.tex("tri_%d" % (k + 1)))

	# la note de service s'écarte de la marque qui arrive : les Archives ouvrent, l'étagère reste visible ; puis la
	# Direction, et son portrait
	var slip: MemoSlip = main._slip
	Game.levels[Game.F_ARCHIVES] = 0
	Game.levels[Game.F_DIRECTION] = 0
	Game.levels[Game.F_MARKET] = 1
	Game.levels[Game.F_LOVE] = 1
	await _wait(0.4)
	Narrator._queue.clear()   # les notes des achats d'avant : on repart d'une file vide, sans délai entre deux notes
	Narrator._gap = 0.0
	_check("achat des Archives", Game.buy(Game.F_ARCHIVES, 1))
	await _wait(0.3)
	var shelf := FloorMarks.rect_of("archives", 1)
	_check("la note de service ne tombe pas sur l'étagère qui arrive", slip.visible and not slip.screen_rect().intersects(shelf)
		and slip.screen_rect().position.x >= FloorMarks.NOTE_MIN_X, "note %s, étagère %s" % [slip.screen_rect(), shelf])
	# quelques secondes plus tard, la note est encore posée quand le portrait arrive : elle glisse à côté
	await _wait(FloorMarks.FRESH_TIME + 0.4)
	_check("achat de la Direction", Game.buy(Game.F_DIRECTION, 1))
	await _wait(1.2)
	var frame := FloorMarks.rect_of("direction", 1)
	_check("la note déjà posée s'écarte du portrait qui arrive", slip.visible and not slip.screen_rect().intersects(frame)
		and slip.screen_rect().end.x <= 880.0, "note %s, portrait %s" % [slip.screen_rect(), frame])
	await _wait(3.6)
	slip.show_memo("De : Test", "Un mot de service de test.", 1.0)
	_check("plus rien n'arrive : la note reprend sa place habituelle", is_equal_approx(slip.screen_rect().position.x, MemoSlip.TOP_X))

	# tous les étages : sept marques ; dans le coin, une déco par étage
	for i in 8:
		Game.levels[i] = 100
	await _wait(0.5)
	shown = 0
	for name: String in nodes:
		if (nodes[name] as TextureRect).visible:
			shown += 1
	_check("huit étages : sept marques visibles", shown == 7, "%d" % shown)
	var corner_n := 0
	for name: String in corner_nodes:
		if (corner_nodes[name] as TextureRect).visible:
			corner_n += 1
	_check("huit étages : huit décos dans le coin", corner_n == 8 and corner_nodes.size() == 8, "%d" % corner_n)

	# mouvements réduits : rien ne bouge, un palier gagné est posé d'un coup, même avec un poseur branché
	Access.reduced_motion = true
	Game.levels[Game.F_LOVE] = 0
	await _wait(0.5)
	var love: TextureRect = nodes["amours"]
	_check("étage perdu (réincarnation) : la marque est retirée", not love.visible)
	FloorMarks.placer = _poseur
	_calls.clear()
	_check("achat des Amours", Game.buy(Game.F_LOVE, 1))
	_check("mouvements réduits : la marque est posée tout de suite, sans poseur ni sursaut", _calls.is_empty() and love.visible
		and is_equal_approx(love.modulate.a, 1.0) and love.scale.is_equal_approx(Vector2.ONE))
	FloorMarks.placer = Callable()
	await _wait(0.4)
	var mobile: TextureRect = nodes["reves"]
	_check("mouvements réduits : le mobile ne se balance pas", is_zero_approx(mobile.rotation))

	Access.reduced_motion = was_reduced
	Background.decor_progress = true
	OfficeCrew.enabled = crew_was
	main.queue_free()
	await _wait(0.2)
	DecorPieces.enabled = was_pieces
	SaveManager.delete_save()
	print("PROBLÈMES: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
