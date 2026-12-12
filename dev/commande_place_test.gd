extends Node
## La commande du Directeur au coin du guichet, avec la carte de pointage (choix de l'utilisateur du 11 déc. 2026 : « au
## coin mais avec la carte de pointage, j'aime pas sur le registre et sur le classeur au fond ») : l'étiquette pendue par
## son œillet à un clou de la façade, la carte couchée dessous, à une ficelle nouée au même clou. Une seule disposition
## (la « ficelle », recommandée et gardée le 12 déc. 2026 ; la commande agrafée sous la carte est retirée).
## L'étiquette, le clou et la carte tiennent dans le coin (entre la fiche de l'âme et le tapis, à gauche de l'aimant du
## Tri), ne cachent rien de ce qui compte (ni l'âme, ni sa bulle, ni sa fiche, même la plus haute et penchée, ni le tapis,
## ni la poire, ni les marques des étages à tous les paliers, au pixel dessiné près, ni les reçus, les capsules, les
## signes, ni rien de ce qui se clique) ; entre eux, un écart ; les primes qui s'envolent (commande remplie, carte pleine)
## ne passent ni sur l'étiquette, ni sur la carte, ni sur la fiche de l'âme. Les textes tiennent dans leurs cases à 14 px
## au moins, pour toutes les sortes de commandes, la barre nettement à gauche du compte ; EXAUCÉE et « Validé » tiennent,
## penchés. En jeu : la fiche se pose à sa place, devant la façade du guichet et la carte, sous les écrans, prend la
## teinte de la pièce (relevée la nuit, la carte aussi) ; elle se balance sans jamais toucher l'aimant ni monter jusqu'à
## la fiche de l'âme ; remplie, elle se tamponne, puis s'en va ; en mouvements réduits, elle paraît sans bouger.
## Lancer : godot --headless --path . res://dev/commande_place_test.tscn

const CORNER_ZONE := Rect2(0.0, 451.0, 88.0, 116.0)   # le coin : x < 88 (l'aimant du Tri), 451 ≤ y < 567 (le tapis)
const NAIL_R := 2.6                                    # le clou (DirectorOrder.nail)
const FICHE_TILT := -0.025                             # SoulCard._draw : la fiche de l'âme est penchée de tant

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
	_check(DirectorOrder.STAMP_WORD == "EXAUCÉE", "remplie, le tampon dit « EXAUCÉE »")
	_geometry()
	_primes()
	_texts()
	await _in_game(false)
	await _in_game(true)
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


## Un rectangle en polygone.
static func _poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## La fiche de l'âme la plus haute (SoulCard.MAX_H), penchée comme SoulCard la dessine, son trait compris (1 px).
static func _fiche_poly() -> PackedVector2Array:
	var xf := Transform2D(FICHE_TILT, Counter.CARD_POS + Vector2(SoulCard.CARD_W * 0.5, 0.0))
	var r := Rect2(-SoulCard.CARD_W * 0.5, 0.0, SoulCard.CARD_W, SoulCard.MAX_H).grow(1.0)
	var out := PackedVector2Array()
	for p: Vector2 in _poly(r):
		out.append(xf * p)
	return out


## Le point le plus bas de la fiche de l'âme la plus haute, entre x0 et x1 (son bord du bas est une droite penchée).
static func _fiche_low(x0: float, x1: float) -> float:
	var poly := _fiche_poly()
	var a: Vector2 = poly[3]   # coin bas gauche
	var b: Vector2 = poly[2]   # coin bas droit
	var low := -INF
	for x: float in [clampf(x0, a.x, b.x), clampf(x1, a.x, b.x)]:
		low = maxf(low, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return low


func _geometry() -> void:
	var r := DirectorOrder.RECT
	var card := DirectorOrder.CARD
	var fp := ReceiptTray.footprint()
	var card_fp: Rect2 = fp["carte"]
	var nail := Rect2(DirectorOrder.CORNER - Vector2.ONE * NAIL_R, Vector2.ONE * NAIL_R * 2.0)
	_check(CORNER_ZONE.encloses(r) and r.size.x >= 70.0 and r.size.y >= 60.0,
			"l'étiquette tient dans le coin du guichet, assez grande (%s)" % [r])
	_check(CORNER_ZONE.encloses(card_fp), "la carte (cartes validées derrière comprises) tient dans le coin (%s)" % [card_fp])
	_check(DirectorOrder.CORNER.is_equal_approx(r.position + DirectorOrder.EYE) and CORNER_ZONE.encloses(nail),
			"le clou est dans l'œillet de l'étiquette, dans le coin, sous le bord du plateau (%s)" % [DirectorOrder.CORNER])
	var zones := _room_zones()
	var hits := _hits(r, zones)
	_check(hits.is_empty(), "l'étiquette ne cache rien de ce qui compte%s" % ["" if hits.is_empty() else " | " + " ; ".join(hits)])
	hits = _hits(card_fp, zones)
	_check(hits.is_empty(), "la carte ne cache rien de ce qui compte%s" % ["" if hits.is_empty() else " | " + " ; ".join(hits)])
	# la fiche de l'âme, même la plus haute et penchée : ni l'étiquette, ni le clou, ni la carte ne la touchent
	var fiche := _fiche_poly()
	for pair: Array in [["l'étiquette", r], ["le clou", nail], ["la carte", card_fp]]:
		var rr: Rect2 = pair[1]
		var low := _fiche_low(rr.position.x, rr.end.x)
		_check(Geometry2D.intersect_polygons(fiche, _poly(rr)).is_empty(),
				"la fiche de l'âme la plus haute ne touche pas %s (son bas au-dessus : y %.1f ; %s commence en y %.1f)" % [pair[0], low, pair[0], rr.position.y])
	# les cases de la carte : toutes dedans, et jamais sous l'étiquette
	var boxes := Rect2(card.position + Vector2(float(ReceiptTray.COIN_COLS[0]), float(ReceiptTray.COIN_ROWS[0])), Vector2.ZERO)
	boxes = boxes.expand(card.position + Vector2(float(ReceiptTray.COIN_COLS[4]), float(ReceiptTray.COIN_ROWS[1]))).grow(ReceiptTray.COIN_RING + 1.0)
	_check(card.encloses(boxes) and not boxes.intersects(r), "les dix cases (%s) sont dans la carte, aucune sous l'étiquette" % [boxes])
	var pin := Vector2(card.get_center().x, card.position.y + ReceiptTray.COIN_PIN_Y)
	_check(is_equal_approx(pin.x, DirectorOrder.CORNER.x) and is_equal_approx(r.get_center().x, DirectorOrder.CORNER.x),
			"la ficelle descend droit du clou à l'épingle de la carte, l'étiquette centrée dessus")
	_check(r.end.y + 2.0 <= card.position.y and r.position.y < card.position.y,
			"l'étiquette au-dessus de la carte, un écart entre les deux (%.0f px)" % (card.position.y - r.end.y))
	_check(pin.y - ReceiptTray.COIN_PIN_R > r.end.y, "l'épingle de la carte n'est pas sous l'étiquette")


## Les primes qui s'envolent : celle d'une commande remplie (à droite de l'étiquette, deux lignes au plus) et celle d'une
## carte pleine (à droite de la carte), sur tout leur trajet et au plus large montant : ni sur l'étiquette, ni sur la
## carte, ni sur la fiche de l'âme (la plus haute), ni sur l'âme ou le bandeau, et dans la pièce. Ce qu'elles survolent
## un instant (le décor, l'aimant du Tri) est seulement listé.
func _primes() -> void:
	var r := DirectorOrder.RECT
	var card_fp: Rect2 = ReceiptTray.footprint()["carte"]
	var fiche := _fiche_poly()
	var fs := DirectorOrder.FLOAT_FS
	var o := float(DirectorOrder.FLOAT_OUTLINE) * 0.5
	var w := CurrencyIcons.width("{ee} +888.8Qa", fs) + 2.0 * o
	var start := r.position + DirectorOrder.PRIME_AT - Vector2(o, o)
	var order_path := Rect2(start - Vector2(0.0, DirectorOrder.PRIME_RISE), Vector2(w, Ui.body.get_height(fs) + 2.0 * o + DirectorOrder.PRIME_RISE + 36.0))
	# la prime de la carte (ReceiptTray._draw) : l'icône centrée à 0,6 fs à gauche du montant, le liseré de 5 px, 26 px de montée
	var gfs := 20
	var g := ReceiptTray.gain_pos()
	var left := g.x - gfs * 1.1 - 1.0
	var right := g.x + Ui.body.get_string_size("888.8Qa", HORIZONTAL_ALIGNMENT_LEFT, -1, gfs).x + 2.5
	var top := minf(g.y - gfs * 0.84, g.y - Ui.body.get_ascent(gfs)) - 2.5 - 26.0
	var card_path := Rect2(left, top, right - left, g.y + Ui.body.get_descent(gfs) + 2.5 - top)
	var keep := {
		"l'étiquette": r, "la carte": card_fp,
		"l'âme": Rect2(Counter.SPIRIT_REST, SpiritView.BOX), "le bandeau des monnaies": Rect2(0.0, 0.0, Hud.MAX_RIGHT, Hud.BOTTOM),
	}
	for pair: Array in [["la prime de la commande", order_path], ["la prime de la carte pleine", card_path]]:
		var p: Rect2 = pair[1]
		var hits := _hits(p, keep)
		if not Geometry2D.intersect_polygons(fiche, _poly(p)).is_empty():
			hits.append("la fiche de l'âme")
		_check(hits.is_empty() and p.position.x >= 0.0 and p.end.x <= Background.PANEL_X,
				"%s (trajet %s) ne passe sur rien de ce qu'on lit%s" % [pair[0], p, "" if hits.is_empty() else " | " + " ; ".join(hits)])
		var over := _hits(p, _room_zones())
		print("      %s survole un instant : %s" % [pair[0], ", ".join(PackedStringArray(over)) if not over.is_empty() else "rien"])


## Les textes de chaque sorte de commande tiennent dans leurs cases, à 14 px au moins ; les cases dans l'étiquette, sous
## l'œillet, la barre nettement à gauche du compte.
func _texts() -> void:
	var cells: Dictionary = DirectorOrder.CELLS
	var r := DirectorOrder.RECT
	var inside := true
	for k: String in ["title", "label", "bar", "progress", "prime"]:
		inside = inside and cells.has(k) and Rect2(Vector2.ZERO, r.size).grow(0.5).encloses(cells[k] as Rect2)
	_check(inside, "cinq cases (titre, consigne, barre, avancement, prime), dans l'étiquette")
	if not inside:
		return
	var title: Rect2 = cells["title"]
	_check(title.position.y >= DirectorOrder.EYE.y + 5.0, "le titre sous l'œillet")
	var bar: Rect2 = cells["bar"]
	var pr: Rect2 = cells["progress"]
	var gap := INF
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
			for prog: String in [DirectorOrder.progress_for(order), "%d / %d" % [goal, goal]]:
				if Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > pw:
					bad.append("avancement « %s »" % prog)
				# comme il est écrit (aligné à droite dans sa case, réduit au besoin) : son début, loin de la barre
				var pfs := Sketch.fit_size(Ui.body, prog, DirectorOrder.FS_PROGRESS, pr.size.x, 14)
				gap = minf(gap, pr.end.x - Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs).x - bar.end.x)
			var prime := DirectorOrders.prime_text(order)
			if CurrencyIcons.width(prime, 14) > mw:
				bad.append("prime « %s »" % prime)
	_check(bad.is_empty(), "titre, consignes, avancements et primes tiennent à 14 px%s" % ["" if bad.is_empty() else " | " + ", ".join(bad)])
	_check(gap >= 4.0, "la barre est nettement à gauche du compte, même le plus long (écart %.1f px)" % gap)
	# EXAUCÉE, penché : dans l'étiquette, sous le titre ; « Validé », penché : dans la carte
	var st := DirectorOrder.stamp_extent(DirectorOrder.STAMP_WORD)
	_check(Rect2(Vector2.ZERO, r.size).encloses(st) and st.position.y >= title.end.y - 1.0,
			"« %s » tient dans l'étiquette, sous le titre (%s)" % [DirectorOrder.STAMP_WORD, st])
	var card := DirectorOrder.CARD
	var vw := Ui.title.get_string_size("Validé", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
	var a := absf(ReceiptTray.COIN_VALID_ANGLE)
	var ext := Vector2(vw * cos(a) + 27.0 * sin(a), vw * sin(a) + 27.0 * cos(a))
	var valid := Rect2(card.get_center() - ext * 0.5, ext)
	_check(card.encloses(valid) and not valid.intersects(r), "« Validé » tient dans la carte, hors de l'étiquette (%s)" % [valid])


# --- En jeu -----------------------------------------------------------------------------------------------------------

func _in_game(reduced: bool) -> void:
	var tag := "en jeu%s" % [", mouvements réduits" if reduced else ""]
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
	_check(tray._card_layer.get_parent() == tray, tag + " : la carte de pointage est dessinée avec la pile de reçus, sous l'étiquette")
	var scroll: ScrollContainer = main._floor_scroll
	var base := Rect2(scroll.position, scroll.size)
	Game.orders.issue("emotion")
	# l'arrivée : l'étiquette descend sur son clou en paraissant et se balance ; son coin le plus loin ne touche pas
	# l'aimant, et dès qu'elle se voit (à moitié), elle ne monte jamais sur la fiche de l'âme, même la plus haute
	var fiche := _fiche_poly()
	var far := 0.0
	var touch := ""
	var t := 0.0
	while t < DirectorOrder.DROP_TIME + DirectorOrder.SWING_TIME + 0.4:
		await get_tree().process_frame
		t += get_process_delta_time()
		if slip.visible:
			var poly: PackedVector2Array = slip.get_global_transform() * slip._outline()
			for p: Vector2 in poly:
				far = maxf(far, p.x)
			if touch.is_empty() and slip.self_modulate.a >= 0.5 and not Geometry2D.intersect_polygons(fiche, poly).is_empty():
				touch = " | à %.2f s : en y %.1f, penchée de %.3f" % [t, slip.position.y, slip.rotation]
	_check(far < 88.0, tag + " : en arrivant, l'étiquette ne touche pas l'aimant du Tri (x ≤ %.1f)" % far)
	_check(touch.is_empty(), tag + " : en arrivant, l'étiquette ne monte pas sur la fiche de l'âme" + touch)
	var r := Rect2(slip.position, slip.size)
	_check(slip.visible and r.is_equal_approx(DirectorOrder.RECT) and is_zero_approx(slip.rotation),
			tag + " : posée à sa place, d'aplomb (%s)" % [r])
	var night := DirectorOrder.tint_of(Background.room_tint)
	_check(slip.paper_tint().is_equal_approx(night) and night.get_luminance() > Background.room_tint.get_luminance(),
			tag + " : la nuit, la teinte de la pièce, un peu relevée (%s)" % [slip.paper_tint()])
	_check(tray._card_layer.modulate.is_equal_approx(night), tag + " : la carte de pointage, la même teinte (%s)" % [tray._card_layer.modulate])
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
	_check(slip._honored and slip.visible and slip._stamp_k > 0.99, tag + " : remplie, tamponnée « %s »" % DirectorOrder.STAMP_WORD)
	await _wait(DirectorOrder.HOLD_DONE + 1.2)
	_check(not slip.visible and is_zero_approx(slip.rotation), tag + " : puis elle s'en va")
	Access.reduced_motion = was_reduced
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
