extends Node
## Places de la commande du Directeur (« mise en page », 11 déc. 2026 : `DirectorOrder.place`). Par défaut, depuis la
## fusion du 11 déc., la fiche est en tête du registre ; la place d'avant (« classeur ») reste en réglage. Chaque place
## tient dans l'écran et ne cache rien de ce qui compte : dans la pièce, ni l'âme, ni sa bulle, ni sa fiche, ni le
## tapis, ni la poire, ni les marques des étages (tous les paliers, au pixel dessiné près), ni les reçus, la carte de
## pointage, les capsules et leur chute, le bout du guichet (le futur panier), ni rien de ce qui se clique ; dans la
## colonne, ni les onglets, ni le lot d'achat, ni le bouton Menu, ni le tampon « À RÉPARER », ni la liste qui lui laisse
## la place. Ses textes tiennent dans leurs cases à 14 px au moins, pour toutes les sortes de commandes. En jeu : la
## fiche se pose à sa place, au bon plan (sous le guichet au classeur, devant lui au coin, au-dessus de la colonne),
## prend la teinte de ce qui l'entoure (la pièce, ou la colonne qui bleuit la nuit), la liste des étages lui laisse la
## place le temps qu'elle est là, puis la reprend.
## Lancer : godot --headless --path . res://dev/commande_place_test.tscn

var _bad: int = 0


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "ÉCHEC ") + what)
	if not ok:
		_bad += 1


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Narrator.set_process(false)
	var was_place := DirectorOrder.place
	var was_papier := Ui.papier
	_check(DirectorOrder.place == "tete", "par défaut (depuis le 11 déc.), la fiche est en tête du registre")
	_check(DirectorOrder.PLACES.has("classeur") and DirectorOrder.rect_of("classeur") == DirectorOrder.SLIP,
			"la place « classeur » est celle d'aujourd'hui (%s)" % [DirectorOrder.SLIP])
	for p: String in ["coin", "tete", "pied"]:
		_check(DirectorOrder.PLACES.has(p), "la place « %s » existe" % p)
	for p: String in DirectorOrder.PLACES:
		_geometry(p)
		_texts(p)
	for papier: String in ["a", ""]:
		Ui.papier = papier
		for p: String in DirectorOrder.PLACES:
			await _in_game(p, papier)
	DirectorOrder.place = was_place
	Ui.papier = was_papier
	Background.forced_phase = -1.0
	print("PROBLÈMES: %d" % _bad)
	SaveManager.delete_save()
	get_tree().quit(1 if _bad > 0 else 0)


# --- Géométrie --------------------------------------------------------------------------------------------------------

## Ce qui compte dans la pièce (pixels du jeu), au plus grand.
func _room_zones() -> Dictionary:
	var fp := ReceiptTray.footprint()
	var ghost_k := StoryBench.SCALE
	var z := {
		"la fiche de l'âme": Rect2(16.0, 232.0, 329.0, 218.0),
		"l'âme (sa plus grande boîte)": Rect2(Counter.SPIRIT_REST, SpiritView.BOX),
		"la bulle (trois lignes)": Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 104.0),
		"le tapis": Counter.BELT,
		"la poire": Rect2(800.0, 458.0, 80.0, 80.0),
		"la pile de reçus": fp["pile"],
		"la zone des reçus": fp["zone"],
		"la carte de pointage": fp["carte"],
		"le rang des capsules": Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE),
		"la chute des capsules": Rect2(OfficeCrew.CAPSULE_X.x, FloorMarksData.MOUTH.y - 20.0, OfficeCrew.CAPSULE_X.y - OfficeCrew.CAPSULE_X.x, 418.0 - FloorMarksData.MOUTH.y + 40.0),
		"le bout du guichet (futur panier à capsules)": Rect2(640.0, 330.0, 240.0, 140.0),
		"la chemise du prochain dossier": DossierFolder.FRAME,
		"le signe de la fiche égarée": MinigameSigns.rect_of("fiche"),
		"le signe des formulaires": MinigameSigns.rect_of("formulaires"),
		"le tampon Rythme": Counter.stamp_rect("Rythme ×5", Counter.COMBO_POS, Counter.STATUS_FS),
		"le tampon Affinité": Counter.stamp_rect("Affinité ×7,75", Counter.CHAIN_POS, Counter.STATUS_FS),
		"le tampon Restauré": Counter.stamp_rect("Restauré ×3  45s", Counter.BUFF_POS, Counter.STATUS_FS),
		"l'enseigne GUICHET 404": Rect2(340.0, 484.0, 200.0, 42.0),
		"la Bourse": BoardLettres.RECT,
		"le fantôme qui patiente": Rect2(StoryBench.FEET - SpiritView.FEET * ghost_k, SpiritView.BOX * ghost_k),
		"l'objet brisé sur le bureau": Rect2(DeskBrokenItem.SPOT - Vector2(28.0, 48.0), Vector2(56.0, 60.0)),
		"la porte des âmes": DoorData.FRAME,
		"le bandeau des monnaies": Rect2(0.0, 0.0, Hud.MAX_RIGHT, Hud.BOTTOM),
	}
	for k: String in DecorData.HOTSPOTS:
		z["le décor : " + k] = DecorData.HOTSPOTS[k]
	for k: String in DecorData.DESK_HOTSPOTS:
		z["le bureau : " + k] = (DecorData.DESK_HOTSPOTS[k] as Array)[1]
	for m: String in FloorMarksData.MARKS:
		for t in range(1, FloorMarksData.TIER_COUNT + 1):
			z["la marque « %s » (palier %d)" % [m, t]] = _mark_used(m, t)
	return z


## La place vraiment dessinée (pixels non transparents) du dessin d'une marque à un palier, à l'écran.
func _mark_used(mark: String, tier: int) -> Rect2:
	var r := FloorMarks.rect_of(mark, tier)
	var img := Image.load_from_file(FloorMarksData.DIR + "%s_%d.png" % [mark, tier])
	if img == null or img.is_empty():
		return r
	var used := img.get_used_rect()
	var k := r.size / Vector2(img.get_size())
	return Rect2(r.position + Vector2(used.position) * k, Vector2(used.size) * k)


## Ce qui compte dans la colonne (variante papier A, la plus chargée ; « Cycles » compris).
func _column_zones() -> Dictionary:
	var z := {
		"l'onglet Immeuble": Rect2(902.0, 12.0, 148.0, 36.0),
		"l'onglet Améliorations": Rect2(1054.0, 12.0, 148.0, 36.0),
		"le bouton Menu": Rect2(1214.0, 9.0, 52.0, 46.0),
	}
	for k in 4:
		z["la case %d du lot d'achat" % k] = Papier.amount_rect(k, "a")
	var nav := Papier.nav_rects("a")
	for k: String in nav:
		z["l'onglet " + k] = nav[k]
	var at: Rect2 = nav["Atelier"]
	z["le tampon « À RÉPARER »"] = Rect2(at.position + Vector2(-10.0, -19.0), Vector2(100.0, 22.0))
	return z


func _geometry(p: String) -> void:
	var r := DirectorOrder.rect_of(p)
	_check(Rect2(0.0, 0.0, 1280.0, 720.0).encloses(r) and r.size.x >= 60.0 and r.size.y >= 36.0, "« %s » : dans l'écran, assez grande (%s)" % [p, r])
	var plane := String((DirectorOrder.PLACES[p] as Dictionary)["plane"])
	if p == "classeur":
		return   # la place d'aujourd'hui (ses chevauchements connus sont décrits dans CLAUDE.md, « Restes connus »)
	# la commande au coin du guichet prend le coin de la carte de pointage (sa place depuis le 11 déc.) : les deux ne vont
	# pas ensemble (rapport « mise en page ») ; choisir la commande au coin, c'est remettre la carte sur le classeur
	var was_carte := ReceiptTray.place_carte
	if p == "coin":
		ReceiptTray.place_carte = "classeur"
	var zones := _column_zones() if plane == "colonne" else _room_zones()
	ReceiptTray.place_carte = was_carte
	if plane == "colonne":
		_check(r.position.x >= Papier.X0, "« %s » : entièrement dans la colonne (x ≥ %.0f)" % [p, Papier.X0])
		var list := DirectorOrder.list_rect_with(p)
		_check(not list.intersects(r) and list.size.y >= 400.0, "« %s » : la liste des étages lui laisse la place et garde %.0f px de haut" % [p, list.size.y])
	else:
		_check(r.end.x <= Background.PANEL_X, "« %s » : entièrement dans la pièce (x ≤ %.0f)" % [p, Background.PANEL_X])
	var hits: Array[String] = []
	for k: String in zones:
		if r.intersects(zones[k] as Rect2):
			hits.append("%s %s" % [k, zones[k]])
	_check(hits.is_empty(), "« %s » : ne cache rien de ce qui compte%s" % [p, "" if hits.is_empty() else " | " + " ; ".join(hits)])


## Les textes de chaque sorte de commande tiennent dans leurs cases, à 14 px au moins.
func _texts(p: String) -> void:
	var cells: Dictionary = DirectorOrder.cells_of(p)
	var r := DirectorOrder.rect_of(p)
	var inside := true
	for k: String in ["title", "label", "progress", "prime"]:
		inside = inside and cells.has(k) and Rect2(Vector2.ZERO, r.size).grow(0.5).encloses(cells[k] as Rect2)
	_check(inside, "« %s » : quatre cases (titre, consigne, avancement, prime), dans la fiche" % p)
	if not inside:
		return
	var bad: Array[String] = []
	if Ui.title.get_string_size("Commande", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > (cells["title"] as Rect2).size.x:
		bad.append("titre")
	var lw := (cells["label"] as Rect2).size.x
	var pw := (cells["progress"] as Rect2).size.x
	var mw := (cells["prime"] as Rect2).size.x
	for spec: Dictionary in OrdersData.KINDS:
		var kind := String(spec["kind"])
		for emo in (range(4) if kind == "emotion" else [-1]):
			var goal := int((spec["goal"] as Array)[1])   # l'objectif au plus grand (DirectorOrders.goal_for le borne)
			var order := {"kind": kind, "goal": goal, "count": goal - 1, "emotion": emo, "variant": 0,
					"ee": BigNum.make(888.8, 60), "pn": BigNum.zero(), "tk": 0}
			if String(spec["pay"]) == "pn":
				order["pn"] = BigNum.make(888.8, 60)
			var label := DirectorOrders.label_text(order)
			var dot := DirectorOrder.DOT_W if emo >= 0 else 0.0
			if Ui.body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + dot > lw:
				bad.append("consigne « %s »" % label)
			var prog := DirectorOrder.progress_for(order, p)
			if Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > pw:
				bad.append("avancement « %s »" % prog)
			var prime := DirectorOrders.prime_text(order)
			if CurrencyIcons.width(prime, 14) > mw:
				bad.append("prime « %s »" % prime)
	_check(bad.is_empty(), "« %s » : titre, consignes, avancements et primes tiennent à 14 px%s" % [p, "" if bad.is_empty() else " | " + ", ".join(bad)])


# --- En jeu -----------------------------------------------------------------------------------------------------------

func _in_game(p: String, papier: String) -> void:
	var tag := "« %s », colonne %s" % [p, "papier A" if papier == "a" else "d'aujourd'hui"]
	DirectorOrder.place = p
	Background.forced_phase = 0.75   # la nuit : la fiche prend la teinte de ce qui l'entoure
	Game.from_dict({"levels": [20, 10, 8, 4, 0, 0, 0, 0], "ee": BigNum.from_float(1.0e6).to_save(),
			"ee_lifetime": BigNum.from_float(1.0e7).to_save(), "events_fired": ["start", "floor_3"]})
	Game.story_reading = false
	Game.capsule_hold = false
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	var slip: DirectorOrder = null
	var first_overlay := -1
	var last_column := -1
	for c in main.get_children():
		if c is DirectorOrder:
			slip = c
		elif c is Overlay and first_overlay < 0:
			first_overlay = c.get_index()
	for b: Button in (main._nav as Dictionary).values():
		last_column = maxi(last_column, b.get_index())
	_check(slip != null, tag + " : la fiche est dans la scène")
	if slip == null:
		main.queue_free()
		return
	var counter: Counter = main._counter
	var plane := String((DirectorOrder.PLACES[p] as Dictionary)["plane"])
	if plane == "piece":
		_check(slip.get_index() < counter.get_index(), tag + " : sous le guichet (l'âme, ses bulles et les capsules passent devant)")
	elif plane == "devant":
		_check(slip.get_index() > counter.get_index() and slip.get_index() < first_overlay,
				tag + " : devant la façade du guichet (peinte dans le devant du décor), sous les écrans")
	else:
		_check(slip.get_index() > last_column and slip.get_index() < first_overlay,
				tag + " : au-dessus de la colonne, sous les écrans (%d, colonne ≤ %d, écrans ≥ %d)" % [slip.get_index(), last_column, first_overlay])
	var scroll: ScrollContainer = main._floor_scroll
	var base := Rect2(scroll.position, scroll.size)
	Game.orders.issue("emotion")
	await _wait(DirectorOrder.DROP_TIME + 0.5)
	var r := Rect2(slip.position, slip.size)
	_check(slip.visible and r.is_equal_approx(DirectorOrder.rect_of(p)), tag + " : posée à sa place (%s)" % [r])
	var want := (Papier.tint() if Papier.on() else Color.WHITE) if plane == "colonne" else Background.room_tint
	_check(slip.paper_tint().is_equal_approx(want), tag + " : la nuit, la teinte de ce qui l'entoure (%s)" % [slip.paper_tint()])
	var list := Rect2(scroll.position, scroll.size)
	if plane == "colonne":
		_check(not list.intersects(r) and list.is_equal_approx(DirectorOrder.list_rect_with(p)),
				tag + " : la liste des étages lui laisse la place (%s)" % [list])
	else:
		_check(list.is_equal_approx(base), tag + " : la liste des étages ne bouge pas")
	Game.orders.active["count"] = int(Game.orders.active["goal"]) - 1
	Game.orders._advance()
	await _wait(0.4)
	_check(slip._honored and slip.visible, tag + " : honorée, tamponnée")
	await _wait(DirectorOrder.HOLD_DONE + 1.2)
	_check(not slip.visible, tag + " : puis elle s'en va")
	list = Rect2(scroll.position, scroll.size)
	_check(list.is_equal_approx(base), tag + " : la liste des étages reprend toute sa place (%s)" % [list])
	Access.reduced_motion = was_reduced
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
