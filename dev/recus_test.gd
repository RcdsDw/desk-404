extends Node
## Vérifie en headless la logique du prototype « reçus à tamponner et carte de pointage » (`ReceiptTray`), qu'il est
## allumé par défaut (la scène du jeu crée la pile de reçus ; éteint, elle n'en crée pas), sa disposition (rien ne se
## recouvre, toutes les marques des étages posées, ni avec ce que main a ajouté le 11 déc.) et qu'au repos plus rien
## n'est redessiné.

var _bad: int = 0
var _draws := {}   # dessin -> nombre de _draw (signal « draw »)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "ÉCHEC ") + what)
	if not ok:
		_bad += 1


func _count_draws(ci: CanvasItem, key: String) -> void:
	_draws[key] = 0
	ci.draw.connect(func() -> void: _draws[key] = int(_draws[key]) + 1)


var _used := {}   # marque et palier -> place dessinée (lue une fois : `_layout` sert aussi pour chaque autre place)


## La place vraiment dessinée (pixels non transparents) du dessin d'une marque à un palier, à l'écran.
func _mark_used(mark: String, tier: int) -> Rect2:
	var key := "%s_%d" % [mark, tier]
	if not _used.has(key):
		_used[key] = _mark_used_read(mark, tier)
	return _used[key]


func _mark_used_read(mark: String, tier: int) -> Rect2:
	var r := FloorMarks.rect_of(mark, tier)
	var img := Image.load_from_file(FloorMarksData.DIR + "%s_%d.png" % [mark, tier])
	if img == null or img.is_empty():
		return r
	var used := img.get_used_rect()
	var k := r.size / Vector2(img.get_size())
	return Rect2(r.position + Vector2(used.position) * k, Vector2(used.size) * k)


## Disposition : la pile, sa zone cliquable, la carte et les trois tampons d'état ne recouvrent rien, toutes les marques
## des étages posées (chaque palier, au pixel dessiné près), ni le décor, ni l'interface du guichet, ni ce que main a
## ajouté le 11 déc. (porte, chemise, capsules et leur chute, signes, commande, fantôme qui patiente, objet brisé) ; et pas
## non plus entre eux. Rectangles les plus grands possibles : cinq reçus, trois cartes validées derrière, tampons aux
## textes les plus longs. La nuit ne change que la teinte : la même vérification vaut de jour comme de nuit.
func _layout(tag: String = "") -> Array[String]:
	var fp := ReceiptTray.footprint()
	var fs := Counter.STATUS_FS
	var news := {
		"la pile de reçus": fp["pile"],
		"la zone de la pile": fp["zone"],
		"la carte de pointage": fp["carte"],
		"le tampon Rythme": Counter.stamp_rect("Rythme ×5", Counter.COMBO_POS, fs),
		"le tampon Affinité": Counter.stamp_rect("Affinité ×7,75", Counter.CHAIN_POS, fs),
		"le tampon Restauré": Counter.stamp_rect("Restauré ×3  45s", Counter.BUFF_POS, fs),
	}
	var ghost_k := StoryBench.SCALE   # le fantôme qui patiente, au plus grand (aucune âme n'est plus grande que 1)
	var olds := {
		"la fiche de l'âme": Rect2(16.0, 232.0, 329.0, 218.0),   # penchée : coins à ±4 px
		"l'âme (sa plus grande boîte, jusqu'à sa jauge)": Rect2(309.0, 95.0, 260.0, 280.0),
		"la jauge de patience": Rect2(387.0, 374.0, 104.0, 13.0),
		"la bulle (trois lignes)": Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 104.0),
		"l'affiche « Perdu ? » (sur la porte)": DecorData.HOTSPOTS["poster"],
		# (la carte est aimantée sur les tiroirs du classeur de gauche : elle n'en cache que des étiquettes peintes)
		"le classeur de droite": DecorData.HOTSPOTS["cabinet_right"],
		"le tampon du bureau": DecorData.HOTSPOTS["stamp"],
		"la tasse": (DecorData.DESK_HOTSPOTS["desk_mug"] as Array)[1],
		"le rang des capsules": Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE),
		"la poire": Rect2(800.0, 458.0, 80.0, 80.0),
		"le tapis": Rect2(0.0, 567.0, 880.0, 153.0),
		"l'enseigne GUICHET 404": Rect2(340.0, 484.0, 200.0, 42.0),
		"la Bourse": BoardLettres.RECT,
		"le boîtier du bras": DecorData.PIECES["bras_boitier"]["rect"],
		"la pince du bras (toute sa course)": Rect2(466.0, 548.0, 74.0, 30.0),
		# fusionnés dans main le 11 déc. (agents capsule, directeur, economie, porte, atelier)
		"la chute des capsules (de la bouche du tuyau au rang)": Rect2(OfficeCrew.CAPSULE_X.x, FloorMarksData.MOUTH.y - 20.0, OfficeCrew.CAPSULE_X.y - OfficeCrew.CAPSULE_X.x, 418.0 - FloorMarksData.MOUTH.y + 40.0),
		"la chemise du prochain dossier": DossierFolder.FRAME,
		"la porte de la salle d'attente": DoorData.FRAME,
		"le signe de la fiche égarée": MinigameSigns.rect_of("fiche"),
		"le signe des formulaires": MinigameSigns.rect_of("formulaires"),
		# (au coin du guichet, avec la carte : la disposition du jeu, « ficelle », l'étiquette au-dessus de la carte ;
		# commande_place_test vérifie les deux dispositions)
		"la commande du Directeur": DirectorOrder.rect_of(),
		# (appelé, il s'avance un instant de 24 px vers le guichet : il passe alors devant le bord de la carte)
		"le fantôme qui patiente (sa plus grande boîte)": Rect2(StoryBench.FEET - SpiritView.FEET * ghost_k, SpiritView.BOX * ghost_k),
		"l'objet brisé qui attend sur le bureau": Rect2(DeskBrokenItem.SPOT - Vector2(28.0, 48.0), Vector2(56.0, 60.0)),
		# dessinés dans l'image du bureau (mesurés sur capture, au double)
		"la sonnette": Rect2(563.0, 386.0, 45.0, 29.5),
		"la loupe": Rect2(512.0, 402.0, 60.0, 28.0),
		"le pot à crayons (crayons compris)": Rect2(624.0, 340.0, 30.0, 74.0),
		"la carte postale": Rect2(283.0, 457.0, 51.0, 38.0),
		"le bord du plateau": Rect2(0.0, 431.0, 840.0, 17.0),
	}
	for m: String in FloorMarksData.MARKS:
		for t in range(1, FloorMarksData.TIER_COUNT + 1):
			olds["la marque « %s » (palier %d)" % [m, t]] = _mark_used(m, t)
	var hits := 0
	var names: Array[String] = []   # ce que la pile, sa zone ou la carte recouvrent (pour les autres places, `_places`)
	for a: String in news:
		var ra: Rect2 = news[a]
		for b: String in olds:
			if ra.intersects(olds[b]):
				hits += 1
				names.append(b)
				print("  %sCHEVAUCHEMENT : %s %s  ×  %s %s" % [tag, a, ra, b, olds[b]])
		for a2: String in news:
			var pair := [a, a2]
			if a2 < a and not (pair.has("la pile de reçus") and pair.has("la zone de la pile")) and ra.intersects(news[a2]):
				hits += 1
				names.append(a2)
				print("  %sCHEVAUCHEMENT : %s %s  ×  %s %s" % [tag, a, ra, a2, news[a2]])
	if tag != "":
		return names
	print("  disposition : %d éléments neufs contre %d (marques à tous les paliers, décor, interface, ajouts de main)" % [news.size(), olds.size()])
	# les places du jeu ne touchent que ce qui est annoncé pour elles (PLACES_KNOWN : la pile au pied du tampon)
	var allowed: Array = (PLACES_KNOWN.get("pile:" + ReceiptTray.place_recus, []) as Array) \
			+ (PLACES_KNOWN.get("carte:" + ReceiptTray.place_carte, []) as Array)
	var unexpected := 0
	for n: String in names:
		if not n in allowed:
			unexpected += 1
	_check(unexpected == 0, "disposition : rien ne se recouvre hors des contacts annoncés (%d), toutes les marques posées" % [hits - unexpected])
	# la marque de l'Atelier (pot de colle) contre ce que main a posé sur le plateau le 11 déc. : à trancher par
	# l'utilisateur (rapport de l'agent bureau), donc listé sans compter comme un échec
	var desk_main := {"l'objet brisé qui attend": olds["l'objet brisé qui attend sur le bureau"], "la chemise (son dessin)": DossierFolder.HIT}
	for t in range(1, FloorMarksData.TIER_COUNT + 1):
		var ra := _mark_used("atelier", t)
		for b: String in desk_main:
			var rb: Rect2 = desk_main[b]
			if ra.intersects(rb):
				var o := ra.intersection(rb)
				print("  À TRANCHER : la marque « atelier » (palier %d) %s  ×  %s %s : %.0f × %.0f px" % [t, ra, b, rb, o.size.x, o.size.y])
	return names


## Places « mise en page » (11 déc. 2026 ; à la fusion, la pile devant le tampon et la carte au coin du guichet sont
## devenues les places du jeu) : chaque place de la pile et de la carte (ReceiptTray.PILES, ReceiptTray.CARDS) ne recouvre
## rien de plus que ce qui est annoncé ici (et dit dans le rapport « mise en page ») : la pile devant le tampon du bureau
## prend la place de l'ancien rang des capsules (libre avec le panier à capsules au bout du guichet : ce recouvrement-là
## disparaît alors, sans échec) et touche le pied du tampon ; la pile sous la chemise la touche, ainsi que le bord du
## plateau ; la carte pendue au coin du guichet ne recouvre rien, pas plus que les places d'avant (plateau, classeur).
const PLACES_KNOWN := {
	"pile:tampon": ["le rang des capsules", "le tampon du bureau"],
	"pile:chemise": ["la chemise du prochain dossier", "le bord du plateau"],
	"pile:plateau": [],
	"carte:coin": [],
	"carte:classeur": [],
}


func _places() -> void:
	_check(ReceiptTray.place_recus == "tampon" and ReceiptTray.place_carte == "coin",
			"places : par défaut, la pile devant le tampon, la carte au coin du guichet")
	_check(ReceiptTray.PILES.has("tampon") and ReceiptTray.PILES.has("chemise") and ReceiptTray.CARDS.has("coin"),
			"places : la pile devant le tampon, sous la chemise ; la carte au coin du guichet")
	var was := [ReceiptTray.place_recus, ReceiptTray.place_carte]
	for key: String in PLACES_KNOWN:
		var kind := key.get_slice(":", 0)
		var p := key.get_slice(":", 1)
		ReceiptTray.place_recus = p if kind == "pile" else "plateau"
		ReceiptTray.place_carte = p if kind == "carte" else "classeur"
		var fp := ReceiptTray.footprint()
		var moved: Rect2 = fp["pile"] if kind == "pile" else fp["carte"]
		var hits := _layout("[%s] " % key)
		var extra: Array[String] = []
		for h: String in hits:
			if not h in (PLACES_KNOWN[key] as Array) and not h in extra:
				extra.append(h)
		var missing: Array[String] = []
		for k: String in PLACES_KNOWN[key]:
			if not k in hits:
				missing.append(k)
		_check(extra.is_empty() and moved.size.x > 0.0,
				"places : %s %s ne recouvre rien de plus que ce qui est annoncé%s" % [key, moved,
				"" if extra.is_empty() else " | en plus : %s" % [extra]])
		if not missing.is_empty():
			print("      (%s ne recouvre plus : %s)" % [key, ", ".join(PackedStringArray(missing))])
		if kind == "pile":
			_check(fp["zone"].encloses(Rect2(ReceiptTray.pile_pos() - ReceiptTray.SHEET * 0.5, ReceiptTray.SHEET)),
					"places : %s, la zone cliquable couvre le premier reçu" % key)
	ReceiptTray.place_recus = was[0]
	ReceiptTray.place_carte = was[1]


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.levels[0] = 10
	Game.invalidate()
	var tray := ReceiptTray.new()
	add_child(tray)
	_check(tray.pile == 0 and not tray.stamp(), "pile vide : le tampon ne fait rien")
	Game.soul_served.emit(BigNum.zero(), {})
	_check(tray.pile == 1, "une âme servie laisse un reçu")
	for i in 8:
		tray.add_receipt()
	_check(tray.pile == 5, "la pile s'arrête à cinq reçus")
	Game.soul_served.emit(BigNum.zero(), {})
	_check(tray.pile == 5, "pile pleine : une âme servie n'ajoute ni ne retire rien")
	# gain d'un reçu : exactement Game.minigame_reward("recu", 1)
	var attendu: String = Game.base_soul_reward().mul_f(2.0).add(Game.total_prod().mul_f(3.0)).format()
	Access.reduced_motion = true
	_check(tray.stamp(), "un clic tamponne le reçu du dessus")
	_check((tray.last_reward["ee"] as BigNum).format() == attendu, "gain d'un reçu = 2 × base + 3 s de production (%s)" % attendu)
	_check(tray.pile == 4 and tray.card == 1, "le reçu tamponné remplit une case de la carte")
	for i in 9:
		tray.add_receipt()
		tray.stamp()
	_check(tray.cards_done == 1 and tray.card == 0, "dix cases : la carte est validée, une carte neuve la remplace")
	# avec les mouvements : le reçu vole, puis se pose
	Access.reduced_motion = false
	tray.add_receipt()
	var c0: int = tray.card
	tray.stamp()
	_check(tray._fly.size() == 1, "mouvements normaux : le reçu vole vers la carte")
	tray._process(0.5)
	_check(tray._fly.is_empty() and tray.card == c0 + 1, "le reçu se pose, la case est remplie")
	for i in 400:
		tray._process(0.05)
	_check(tray._drop == 0.0 and tray._gains.is_empty() and tray._full_t == 0.0, "au repos, plus rien ne s'anime")
	tray.queue_free()
	await get_tree().process_frame
	_layout()
	_places()
	# allumé par défaut : la pile est posée sur le bureau, devant le tampon, et la carte pendue au coin du guichet, devant
	# sa façade (avec la pile) ; éteint : aucune pile
	_check(ReceiptTray.enabled, "le prototype est allumé par défaut")
	Background.forced_phase = 0.75   # la nuit : la pile et la carte prennent la teinte de la pièce
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var t2: ReceiptTray = main.get_node_or_null("ReceiptTray")
	_check(t2 != null, "allumé : la pile de reçus est dans la scène du jeu")
	if t2 != null:
		var counter: Node = null
		for c: Node in main.get_children():
			if c is Counter:
				counter = c
		_check(counter != null and t2._wall.get_parent() == t2 and t2.get_index() > counter.get_index(),
				"la carte au coin du guichet est devant sa façade, avec la pile")
		_check(Rect2(t2._zone.position, t2._zone.size).is_equal_approx(ReceiptTray.PILES["tampon"]["zone"]),
				"la zone cliquable est celle de la pile devant le tampon")
		_check(t2._room.modulate.is_equal_approx(Background.room_tint) and t2._wall.modulate.is_equal_approx(Background.room_tint) and not Background.room_tint.is_equal_approx(Color.WHITE),
			"la nuit, la pile et la carte prennent la teinte de la pièce (%s)" % Background.room_tint)
		# PERF : au repos, aucun des trois dessins n'est refait ; un reçu ne refait que la pile, un reçu tamponné la pile, la
		# carte (quand il s'y pose) et les gains, puis tout se tait
		_count_draws(t2, "interface")
		_count_draws(t2._room, "pile")
		_count_draws(t2._wall, "carte")
		for i in 30:
			await get_tree().process_frame
		_check(int(_draws["interface"]) + int(_draws["pile"]) + int(_draws["carte"]) == 0, "au repos : aucun redessin (%s)" % _draws)
		t2.add_receipt()
		for i in 30:
			await get_tree().process_frame
		_check(int(_draws["pile"]) > 0 and int(_draws["carte"]) == 0 and int(_draws["pile"]) <= 20, "un reçu arrive : seule la pile se redessine, le temps de son glissé (%s)" % _draws)
		t2.stamp()
		for i in 120:
			await get_tree().process_frame
		var after := _draws.duplicate()
		_check(int(after["carte"]) >= 1 and int(after["interface"]) >= 1, "un reçu tamponné : la carte et les gains se redessinent (%s)" % after)
		var cap := ceili(ReceiptTray.GAIN_TIME / ReceiptTray.GAIN_REDRAW) + 3
		_check(int(after["interface"]) <= cap, "les gains montent à 30 redessins par seconde au plus (%d, %d au plus)" % [int(after["interface"]), cap])
		for i in 30:
			await get_tree().process_frame
		_check(_draws == after, "puis tout se tait (%s)" % _draws)
	Background.forced_phase = -1.0
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	ReceiptTray.enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(main.get_node_or_null("ReceiptTray") == null, "éteint : aucune pile de reçus dans la scène du jeu")
	main.queue_free()
	ReceiptTray.enabled = true
	await get_tree().process_frame
	# les places d'avant, gardées en réglage : la carte aimantée au classeur de gauche est au mur (dans Background, juste
	# devant le fond : l'âme et sa bulle passent devant), la zone de la pile suit la pile
	var was_places := [ReceiptTray.place_recus, ReceiptTray.place_carte]
	ReceiptTray.place_carte = "classeur"
	ReceiptTray.place_recus = "plateau"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 3:
		await get_tree().process_frame
	var t3: ReceiptTray = main.get_node_or_null("ReceiptTray")
	var counter3: Node = null
	for c: Node in main.get_children():
		if c is Counter:
			counter3 = c
	var bg3: Node = t3._wall.get_parent() if t3 != null else null
	_check(bg3 is Background and counter3 != null and bg3.get_index() < counter3.get_index()
			and t3._wall.get_index() == ReceiptTray._wall_slot(bg3 as Background),
			"places : la carte au classeur est au mur, juste devant le fond, derrière l'âme et sa bulle")
	_check(t3 != null and Rect2(t3._zone.position, t3._zone.size).is_equal_approx(ReceiptTray.zone_rect())
			and ReceiptTray.zone_rect().is_equal_approx(ReceiptTray.PILES["plateau"]["zone"]), "places : la zone cliquable suit la pile")
	main.queue_free()
	ReceiptTray.place_recus = was_places[0]
	ReceiptTray.place_carte = was_places[1]
	await get_tree().process_frame
	print("PROBLÈMES: %d" % _bad)
	get_tree().quit()
