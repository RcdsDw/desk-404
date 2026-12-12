extends Node
## La commande du Directeur au coin du guichet, avec la carte de pointage (choix de l'utilisateur du 11 déc. 2026 : « au
## coin mais avec la carte de pointage, j'aime pas sur le registre et sur le classeur au fond »). Deux dispositions
## (`DirectorOrder.coin`) : « ficelle » (par défaut : l'étiquette enfilée sur la ficelle de la carte, la carte couchée
## dessous) et « agrafee » (la carte en haut, la commande agrafée dessous). Pour chacune : l'étiquette et la carte tiennent
## dans le coin (entre la fiche de l'âme et le tapis, à gauche de l'aimant du Tri), ne cachent rien de ce qui compte (ni
## l'âme, ni sa bulle, ni sa fiche, ni le tapis, ni la poire, ni les marques des étages à tous les paliers, au pixel
## dessiné près, ni les reçus, les capsules, les signes, ni rien de ce qui se clique) ; entre elles, rien ne se recouvre
## mal (ficelle : un écart ; agrafee : la fiche ne couvre que le bas de la carte, sous ses cases). Leurs textes tiennent
## dans leurs cases à 14 px au moins, pour toutes les sortes de commandes ; EXAUCÉE et « Validé » tiennent, penchés. En
## jeu : la fiche se pose à sa place, devant la façade du guichet et la carte, sous les écrans, prend la teinte de la pièce,
## la carte est à la place de la disposition ; l'étiquette se balance sans jamais toucher l'aimant ; remplie, elle se
## tamponne, puis s'en va ; en mouvements réduits, elle paraît sans bouger. Les places d'essai (en tête ou en pied du
## registre, sur le classeur de droite) sont retirées.
## Lancer : godot --headless --path . res://dev/commande_place_test.tscn

const CORNER_ZONE := Rect2(0.0, 451.0, 88.0, 116.0)   # le coin : x < 88 (l'aimant du Tri), 451 ≤ y < 567 (le tapis)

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
	var was_coin := DirectorOrder.coin
	_check(DirectorOrder.place == "coin" and DirectorOrder.coin == "ficelle" and ReceiptTray.place_carte == "coin",
			"par défaut : la commande au coin du guichet, enfilée sur la ficelle de la carte de pointage, au coin elle aussi")
	_check(DirectorOrder.COINS.size() == 2 and DirectorOrder.COINS.has("ficelle") and DirectorOrder.COINS.has("agrafee"),
			"deux dispositions : « ficelle » et « agrafee »")
	_check(DirectorOrder.stamp_word == "EXAUCÉE", "remplie, le tampon dit « EXAUCÉE »")
	for c: String in DirectorOrder.COINS:
		DirectorOrder.coin = c
		_geometry(c)
		_texts(c)
	for c: String in DirectorOrder.COINS:
		DirectorOrder.coin = c
		await _in_game(c, false)
	DirectorOrder.coin = "ficelle"
	await _in_game("ficelle", true)
	DirectorOrder.coin = was_coin
	Background.forced_phase = -1.0
	print("PROBLÈMES: %d" % _bad)
	SaveManager.delete_save()
	get_tree().quit(1 if _bad > 0 else 0)


# --- Géométrie --------------------------------------------------------------------------------------------------------

## Ce qui compte dans la pièce (pixels du jeu), au plus grand ; la carte de pointage à part (elle va avec la commande).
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
		"le rang des capsules": Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE),
		"la chute des capsules": Rect2(OfficeCrew.CAPSULE_X.x, FloorMarksData.MOUTH.y - 20.0, OfficeCrew.CAPSULE_X.y - OfficeCrew.CAPSULE_X.x, 418.0 - FloorMarksData.MOUTH.y + 40.0),
		"le bout du guichet (panier à capsules)": Rect2(640.0, 330.0, 240.0, 140.0),
		"la chemise du prochain dossier": DossierFolder.FRAME,
		"le signe de la fiche égarée": MinigameSigns.rect_of("fiche"),
		"le signe des formulaires": MinigameSigns.rect_of("formulaires"),
		"le tampon Rythme": Counter.stamp_rect("Rythme ×5", Counter.COMBO_POS, Counter.STATUS_FS),
		"le tampon Affinité": Counter.stamp_rect("Affinité ×7,75", Counter.CHAIN_POS, Counter.STATUS_FS),
		"le tampon Restauré": Counter.stamp_rect("Restauré ×3  45s", Counter.BUFF_POS, Counter.STATUS_FS),
		"l'enseigne GUICHET 404": Rect2(340.0, 484.0, 200.0, 42.0),
		"la carte postale": Rect2(283.0, 457.0, 51.0, 38.0),
		"le bord du plateau": Rect2(0.0, 431.0, 840.0, 17.0),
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


func _hits(r: Rect2, zones: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: String in zones:
		if r.intersects(zones[k] as Rect2):
			out.append("%s %s" % [k, zones[k]])
	return out


func _geometry(c: String) -> void:
	var r := DirectorOrder.rect_of(c)
	var card := DirectorOrder.card_rect_of(c)
	var fp := ReceiptTray.footprint()
	var card_fp: Rect2 = fp["carte"]
	_check(card.is_equal_approx(ReceiptTray.card_rect()), "« %s » : la carte de pointage est à la place de la disposition (%s)" % [c, card])
	_check(CORNER_ZONE.encloses(r) and r.size.x >= 70.0 and r.size.y >= 60.0,
			"« %s » : l'étiquette tient dans le coin du guichet, assez grande (%s)" % [c, r])
	_check(CORNER_ZONE.encloses(card_fp), "« %s » : la carte (cartes validées derrière comprises) tient dans le coin (%s)" % [c, card_fp])
	var zones := _room_zones()
	var hits := _hits(r, zones)
	_check(hits.is_empty(), "« %s » : l'étiquette ne cache rien de ce qui compte%s" % [c, "" if hits.is_empty() else " | " + " ; ".join(hits)])
	hits = _hits(card_fp, zones)
	_check(hits.is_empty(), "« %s » : la carte ne cache rien de ce qui compte%s" % [c, "" if hits.is_empty() else " | " + " ; ".join(hits)])
	# les cases de la carte : toutes dedans, et jamais sous l'étiquette
	var boxes := Rect2(card.position + Vector2(float(ReceiptTray.COIN_COLS[0]), float(ReceiptTray.COIN_ROWS[0])), Vector2.ZERO)
	boxes = boxes.expand(card.position + Vector2(float(ReceiptTray.COIN_COLS[4]), float(ReceiptTray.COIN_ROWS[1]))).grow(ReceiptTray.COIN_RING + 1.0)
	_check(card.encloses(boxes) and not boxes.intersects(r), "« %s » : les dix cases (%s) sont dans la carte, aucune sous l'étiquette" % [c, boxes])
	var pin := Vector2(card.get_center().x, card.position.y + ReceiptTray.COIN_PIN_Y)
	_check(is_equal_approx(pin.x, DirectorOrder.CORNER.x) and is_equal_approx(r.get_center().x, DirectorOrder.CORNER.x),
			"« %s » : la ficelle descend droit du clou à l'épingle de la carte, l'étiquette centrée dessus" % c)
	if c == "ficelle":
		_check(r.end.y + 2.0 <= card.position.y and r.position.y < card.position.y,
				"« ficelle » : l'étiquette au-dessus de la carte, un écart entre les deux (%.0f px)" % (card.position.y - r.end.y))
		_check(pin.y > r.end.y, "« ficelle » : l'épingle de la carte n'est pas sous l'étiquette")
	else:
		var over := card.intersection(r)
		_check(card.position.y < r.position.y and over.size.y <= 3.5 and over.position.y >= boxes.end.y,
				"« agrafee » : la carte en haut, la fiche agrafée ne couvre que le bas de la carte, sous ses cases (%.1f px)" % over.size.y)
	# la prime de la carte pleine monte à droite de la carte (la commande au-dessus, « Validé » sur toute la carte)
	var gain := Vector2(card.end.x + 26.0, card.get_center().y + 8.0)
	_check(not r.has_point(gain) and gain.x - 22.0 >= card.end.x - 10.0 and gain.x < Background.PANEL_X,
			"« %s » : la prime de la carte pleine part à droite de la carte (%s)" % [c, gain])


## Les textes de chaque sorte de commande tiennent dans leurs cases, à 14 px au moins ; les cases dans l'étiquette, sous
## l'œillet ou l'agrafe, la barre à gauche du compte.
func _texts(c: String) -> void:
	var cells: Dictionary = DirectorOrder.cells_of(c)
	var r := DirectorOrder.rect_of(c)
	var inside := true
	for k: String in ["title", "label", "bar", "progress", "prime"]:
		inside = inside and cells.has(k) and Rect2(Vector2.ZERO, r.size).grow(0.5).encloses(cells[k] as Rect2)
	_check(inside, "« %s » : cinq cases (titre, consigne, barre, avancement, prime), dans l'étiquette" % c)
	if not inside:
		return
	var title: Rect2 = cells["title"]
	_check(title.position.y >= (12.0 if c == "ficelle" else 7.0), "« %s » : le titre sous l'œillet ou le bandeau de l'agrafe" % c)
	_check((cells["bar"] as Rect2).end.x + 2.0 <= (cells["progress"] as Rect2).position.x, "« %s » : la barre à gauche du compte" % c)
	var bad: Array[String] = []
	if Ui.title.get_string_size("Commande", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > title.size.x:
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
			var prog := DirectorOrder.progress_for(order)
			if Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > pw:
				bad.append("avancement « %s »" % prog)
			var prime := DirectorOrders.prime_text(order)
			if CurrencyIcons.width(prime, 14) > mw:
				bad.append("prime « %s »" % prime)
	_check(bad.is_empty(), "« %s » : titre, consignes, avancements et primes tiennent à 14 px%s" % [c, "" if bad.is_empty() else " | " + ", ".join(bad)])
	# EXAUCÉE, penché : dans l'étiquette, sous le titre ; « Validé », penché : dans la carte
	var st := DirectorOrder.stamp_extent(DirectorOrder.stamp_word, c)
	_check(Rect2(Vector2.ZERO, r.size).encloses(st) and st.position.y >= title.end.y - 1.0,
			"« %s » : « %s » tient dans l'étiquette, sous le titre (%s)" % [c, DirectorOrder.stamp_word, st])
	var card := DirectorOrder.card_rect_of(c)
	var vw := Ui.title.get_string_size("Validé", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
	var a := absf(ReceiptTray.COIN_VALID_ANGLE)
	var ext := Vector2(vw * cos(a) + 27.0 * sin(a), vw * sin(a) + 27.0 * cos(a))
	var valid := Rect2(card.get_center() - ext * 0.5, ext)
	_check(card.encloses(valid) and not valid.intersects(r), "« %s » : « Validé » tient dans la carte, hors de l'étiquette (%s)" % [c, valid])


# --- En jeu -----------------------------------------------------------------------------------------------------------

func _in_game(c: String, reduced: bool) -> void:
	var tag := "« %s »%s" % [c, ", mouvements réduits" if reduced else ""]
	Background.forced_phase = 0.75   # la nuit : la fiche prend la teinte de la pièce
	Game.from_dict({"levels": [20, 10, 8, 4, 0, 0, 0, 0], "ee": BigNum.from_float(1.0e6).to_save(),
			"ee_lifetime": BigNum.from_float(1.0e7).to_save(), "events_fired": ["start", "floor_3"]})
	Game.story_reading = false
	Game.capsule_hold = false
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = reduced
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	var slip: DirectorOrder = null
	var tray: ReceiptTray = null
	var first_overlay := -1
	for n in main.get_children():
		if n is DirectorOrder:
			slip = n
		elif n is ReceiptTray:
			tray = n
		elif n is Overlay and first_overlay < 0:
			first_overlay = n.get_index()
	_check(slip != null and tray != null, tag + " : la fiche et la carte de pointage sont dans la scène")
	if slip == null or tray == null:
		Access.reduced_motion = was_reduced
		main.queue_free()
		return
	var counter: Counter = main._counter
	_check(slip.get_index() > counter.get_index() and slip.get_index() > tray.get_index() and slip.get_index() < first_overlay,
			tag + " : devant la façade du guichet et la carte, sous les écrans")
	_check(ReceiptTray.card_rect().is_equal_approx(DirectorOrder.card_rect_of(c)), tag + " : la carte à la place de la disposition")
	var scroll: ScrollContainer = main._floor_scroll
	var base := Rect2(scroll.position, scroll.size)
	Game.orders.issue("emotion")
	# l'arrivée : l'étiquette glisse le long de la ficelle et se balance ; son coin le plus loin ne touche pas l'aimant
	var far := 0.0
	var t := 0.0
	while t < DirectorOrder.DROP_TIME + DirectorOrder.SWING_TIME + 0.4:
		await get_tree().process_frame
		t += get_process_delta_time()
		if slip.visible:
			var xf := slip.get_global_transform()
			for p: Vector2 in [Vector2.ZERO, Vector2(slip.size.x, 0.0), slip.size, Vector2(0.0, slip.size.y)]:
				far = maxf(far, (xf * p).x)
	_check(far < 88.0, tag + " : en arrivant, l'étiquette ne touche pas l'aimant du Tri (x ≤ %.1f)" % far)
	var r := Rect2(slip.position, slip.size)
	_check(slip.visible and r.is_equal_approx(DirectorOrder.rect_of(c)) and is_zero_approx(slip.rotation),
			tag + " : posée à sa place, d'aplomb (%s)" % [r])
	_check(slip.paper_tint().is_equal_approx(Background.room_tint), tag + " : la nuit, la teinte de la pièce (%s)" % [slip.paper_tint()])
	var list := Rect2(scroll.position, scroll.size)
	_check(list.is_equal_approx(base), tag + " : la liste des étages ne bouge pas")
	if reduced:
		Game.orders.active["count"] = 1
		Game.orders._advance()
		await get_tree().process_frame
		_check(is_zero_approx(slip.rotation) and r.is_equal_approx(Rect2(slip.position, slip.size)),
				tag + " : le compte avance, l'étiquette ne bouge pas")
	Game.orders.active["count"] = int(Game.orders.active["goal"]) - 1
	Game.orders._advance()
	await _wait(0.5)
	_check(slip._honored and slip.visible and slip._stamp_k > 0.99, tag + " : remplie, tamponnée « %s »" % DirectorOrder.stamp_word)
	await _wait(DirectorOrder.HOLD_DONE + 1.2)
	_check(not slip.visible and is_zero_approx(slip.rotation), tag + " : puis elle s'en va")
	Access.reduced_motion = was_reduced
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
