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


var _used := {}   # marque et palier -> place dessinée (lue une fois)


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


## [trappe] Vrai si la marque `mt` ([nom, palier]) ne dessine aucun pixel dans `r` : seul un coin vide de son rectangle
## le touche (le tampon Affinité, sous les lettres des Amours, depuis que la pince est au milieu de la plaque).
func _mark_clear(mt: Array, r: Rect2) -> bool:
	var rr := FloorMarks.rect_of(String(mt[0]), int(mt[1]))
	var img := Image.load_from_file(FloorMarksData.DIR + "%s_%d.png" % [mt[0], mt[1]])
	if img == null or img.is_empty():
		return false
	var k := Vector2(img.get_size()) / rr.size
	var o := r.intersection(rr)
	var p0 := Vector2i(((o.position - rr.position) * k).floor()).maxi(0)
	var p1 := Vector2i(((o.end - rr.position) * k).ceil()).min(img.get_size())
	for y in range(p0.y, p1.y):
		for x in range(p0.x, p1.x):
			if img.get_pixel(x, y).a > 0.0:
				return false
	return true


## Disposition : la pile, sa zone cliquable, la carte et les trois tampons d'état ne recouvrent rien, toutes les marques
## des étages posées (chaque palier, au pixel dessiné près), ni le décor, ni l'interface du guichet, ni ce que main a
## ajouté le 11 déc. (porte, chemise, capsules et leur chute, signes, commande, fantôme qui patiente, objet brisé) ; et pas
## non plus entre eux. Rectangles les plus grands possibles : cinq reçus, trois cartes validées derrière, tampons aux
## textes les plus longs. La nuit ne change que la teinte : la même vérification vaut de jour comme de nuit.
func _layout() -> void:
	var fp := ReceiptTray.footprint()
	var fs := Counter.STATUS_FS
	var news := {
		"la pile de reçus": fp["pile"],
		"la zone de la pile": fp["zone"],
		"la carte de pointage": fp["carte"],
		# (images à part depuis le 12 déc., à la place de leur dessin dans le décor)
		"le gros tampon et son encreur": DeskStamp.PAD_FRAME.merge(Rect2(DeskStamp.REST + DeskStamp.BODY_FRAME.position, DeskStamp.BODY_FRAME.size)),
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
		"l'affiche « Perdu ? » (sur le grand classeur)": DecorData.HOTSPOTS["poster"],
		"le classeur de droite": DecorData.HOTSPOTS["cabinet_right"],
		"le tampon du bureau": DecorData.HOTSPOTS["stamp"],
		"la tasse": (DecorData.DESK_HOTSPOTS["desk_mug"] as Array)[1],
		"le rang des capsules": Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE),
		"la poire": Rect2(800.0, 458.0, 80.0, 80.0),
		"le tapis": Rect2(0.0, 567.0, 880.0, 153.0),
		"le chat qui dort sur le guichet (queue comprise)": DecorData.HOTSPOTS["ghost_cat"],   # [decor] 12 déc. 2026
		"l'enseigne GUICHET 404": Rect2(340.0, 484.0, 200.0, 42.0),
		"la Bourse": BoardLettres.RECT,
		"le boîtier du bras": DecorData.PIECES["bras_boitier"]["rect"],
		"la pince du bras (toute sa course)": Rect2(DecorData.ARM_X + Counter.ARM_REACH_L - 16.0, 548.0, Counter.ARM_REACH_R - Counter.ARM_REACH_L + 32.0, 30.0),
		# fusionnés dans main le 11 déc. (agents capsule, directeur, economie, porte, atelier)
		"la chute des capsules (de la bouche du tuyau au rang)": Rect2(OfficeCrew.CAPSULE_X.x, FloorMarksData.MOUTH.y - 20.0, OfficeCrew.CAPSULE_X.y - OfficeCrew.CAPSULE_X.x, 418.0 - FloorMarksData.MOUTH.y + 40.0),
		"la chemise du prochain dossier": DossierFolder.FRAME,
		"la porte de la salle d'attente": DoorData.FRAME,
		"le signe de la fiche égarée": MinigameSigns.rect_of("fiche"),
		"le signe des formulaires": MinigameSigns.rect_of("formulaires"),
		# (au coin du guichet, punaisée au-dessus de la carte ; commande_place_test vérifie le coin en détail)
		"la commande du Directeur": DirectorOrder.RECT,
		# (appelé, il s'avance un instant de 24 px vers le guichet : il passe alors devant le bord de la carte)
		"le fantôme qui patiente (sa plus grande boîte)": Rect2(StoryBench.FEET - SpiritView.FEET * ghost_k, SpiritView.BOX * ghost_k),
		"l'objet brisé qui attend sur le bureau": Rect2(DeskBrokenItem.SPOT - Vector2(28.0, 48.0), Vector2(56.0, 60.0)),
		# dessiné dans l'image du bureau (mesuré sur capture, au double ; la sonnette, le pot à crayons, la loupe et la
		# carte postale n'y sont plus depuis le 12 déc., BRIEF-RETOURS-12DEC)
		"le bord du plateau": Rect2(0.0, 431.0, 840.0, 17.0),
	}
	var marks := {}   # [trappe] une marque ne compte que par ses pixels dessinés (un coin vide de son rectangle ne gêne pas)
	for m: String in FloorMarksData.MARKS:
		for t in range(1, FloorMarksData.TIER_COUNT + 1):
			olds["la marque « %s » (palier %d)" % [m, t]] = _mark_used(m, t)
			marks["la marque « %s » (palier %d)" % [m, t]] = [m, t]
	var hits := 0
	var names: Array[String] = []   # ce que la pile, sa zone ou la carte recouvrent
	for a: String in news:
		var ra: Rect2 = news[a]
		for b: String in olds:
			if ra.intersects(olds[b]) and not (marks.has(b) and _mark_clear(marks[b], ra)):
				hits += 1
				names.append(b)
				print("  CHEVAUCHEMENT : %s %s  ×  %s %s" % [a, ra, b, olds[b]])
		for a2: String in news:
			var pair := [a, a2]
			if a2 < a and not (pair.has("la pile de reçus") and pair.has("la zone de la pile")) and ra.intersects(news[a2]):
				hits += 1
				names.append(a2)
				print("  CHEVAUCHEMENT : %s %s  ×  %s %s" % [a, ra, a2, news[a2]])
	print("  disposition : %d éléments neufs contre %d (marques à tous les paliers, décor, interface, ajouts de main)" % [news.size(), olds.size()])
	# la pile, la carte et le gros tampon ne touchent que ce qui est annoncé pour eux (KNOWN)
	var unexpected := 0
	for n: String in names:
		if not n in KNOWN:
			unexpected += 1
	_check(unexpected == 0, "disposition : rien ne se recouvre hors des contacts annoncés (%d), toutes les marques posées" % [hits - unexpected])
	_check(ReceiptTray.ZONE.encloses(Rect2(ReceiptTray.PILE_POS - ReceiptTray.SHEET * 0.5, ReceiptTray.SHEET)),
			"disposition : la zone cliquable couvre le premier reçu")
	# la marque de l'Atelier (pot de colle) contre ce que main a posé sur le plateau le 11 déc. : laissé tel quel,
	# choix de l'utilisateur du 12 déc. 2026 (« pour le pot non ») ; listé sans compter comme un échec
	var desk_main := {"l'objet brisé qui attend": olds["l'objet brisé qui attend sur le bureau"], "la chemise (son dessin)": DossierFolder.HIT}
	for t in range(1, FloorMarksData.TIER_COUNT + 1):
		var ra := _mark_used("atelier", t)
		for b: String in desk_main:
			var rb: Rect2 = desk_main[b]
			if ra.intersects(rb):
				var o := ra.intersection(rb)
				print("  LAISSÉ TEL QUEL : la marque « atelier » (palier %d) %s  ×  %s %s : %.0f × %.0f px" % [t, ra, b, rb, o.size.x, o.size.y])


## Ce que la pile, la carte et le gros tampon recouvrent, annoncé : le gros tampon et son encreur, images à part depuis le
## 12 déc., sont là où le décor les peignait (la curiosité du tampon, `DecorData.HOTSPOTS["stamp"]`, et, comme avant, le
## bord gauche de la plus grande boîte du fantôme qui patiente, debout derrière le bureau). La carte, au coin du guichet,
## ne touche plus l'aimant du Tri depuis que le décor l'a sorti du coin (12 déc.). La pile ne recouvre rien.
const KNOWN := ["le tampon du bureau", "le fantôme qui patiente (sa plus grande boîte)"]


## Ce qu'une image peinte (au double, posée en `frame` à l'écran) couvre vraiment : ses pixels d'opacité 1/2 au moins.
static func _painted(path: String, frame: Rect2) -> Rect2:
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var k := frame.size / Vector2(img.get_size())
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a >= 0.5:
				lo = lo.min(Vector2(x, y))
				hi = hi.max(Vector2(x + 1, y + 1))
	return Rect2(frame.position + lo * k, (hi - lo) * k)


## La place des reçus (« elles sont trop serrées par rapport à là où est le tampon et par rapport à là où est la fin du
## bureau », 12 déc.) : cinq reçus, au pixel peint près, à 13 px au moins de l'encreur peint, à 8 px du bord de devant
## du plateau, à 4 px du chat qui dort sur le guichet (à la place de la loupe, retirée le 12 déc.) ; la case pointillée
## (là où le tampon s'abat) sur le papier du reçu du dessus.
func _room_margins() -> void:
	var tray := ReceiptTray.new()   # hors de la scène : seulement la place de ses reçus
	var sheet_tex := "res://art/directeur/recu.png"
	var pile := Rect2()
	for k in ReceiptTray.PILE_MAX:
		var c := tray._sheet_center(k)
		var used := _painted(sheet_tex, Rect2(c + ReceiptTray.SHEET_FRAME.position, ReceiptTray.SHEET_FRAME.size))
		pile = used if k == 0 else pile.merge(used)
	var top := tray._sheet_center(ReceiptTray.PILE_MAX - 1)
	tray.free()
	var pad := _painted("res://art/directeur/encreur.png", DeskStamp.PAD_FRAME)
	var cat: Rect2 = DecorData.HOTSPOTS["ghost_cat"]   # queue comprise
	var front := 431.0   # le bord de devant du plateau (« le bord du plateau », _layout)
	_check(pad.position.x - pile.end.x >= 13.0 and front - pile.end.y >= 8.0 and pile.position.x - cat.end.x >= 4.0,
			"les reçus ont de la place : %.1f px jusqu'à l'encreur, %.1f px jusqu'au bord du plateau, %.1f px du chat (%s)" % [
			pad.position.x - pile.end.x, front - pile.end.y, pile.position.x - cat.end.x, pile])
	var box := Rect2(top + ReceiptTray.TARGET - ReceiptTray.TARGET_BOX * 0.5, ReceiptTray.TARGET_BOX)
	_check(Rect2(top - ReceiptTray.SHEET * 0.5, ReceiptTray.SHEET).encloses(box),
			"la case pointillée est sur le papier du reçu du dessus (%s)" % [box])


## Le gros tampon du bureau (`DeskStamp`, images à part) : devant la pile ; tant que des reçus attendent, il se soulève de
## temps en temps (l'invitation, sans rien redessiner), et un clic sur lui tamponne ; le coup (le reçu attend sur la pile
## que le tampon le touche, puis part vers la carte) ; il revient sur son socle. En mouvements réduits, rien ne bouge :
## pas d'invitation qui bouge, le reçu va droit dans sa case.
func _desk_stamp(main: Node, t2: ReceiptTray) -> void:
	var desk: DeskStamp = main.get_node_or_null("DeskStamp")
	_check(desk != null and DeskStamp.instance == desk and desk.get_index() > t2.get_index(),
			"le gros tampon et son encreur sont dans la scène, devant la pile de reçus")
	if desk == null:
		return
	var rest := DeskStamp.REST + DeskStamp.BODY_FRAME.position
	_check(t2.pile == 0 and not desk.waiting and t2._stamp_zone.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"pile vide : le tampon n'invite à rien, un clic sur lui reste sa curiosité")
	t2.add_receipt()
	_check(desk.waiting and t2._stamp_zone.mouse_filter == Control.MOUSE_FILTER_STOP
			and Rect2(t2._stamp_zone.position, t2._stamp_zone.size).is_equal_approx(DecorData.HOTSPOTS["stamp"]),
			"un reçu attend : le tampon invite, un clic sur lui tamponne")
	await get_tree().create_timer(0.5).timeout   # le reçu s'est posé
	for k: String in _draws:
		_draws[k] = 0
	var lifted := false
	var t := 0.0
	while t < DeskStamp.NUDGE_FIRST + DeskStamp.NUDGE_TIME:
		await get_tree().process_frame
		t += get_process_delta_time()
		lifted = lifted or desk._body.position.y < rest.y - 2.0
	_check(lifted, "peu après, le tampon se soulève vers les reçus et tapote (l'invitation)")
	_check(int(_draws["interface"]) + int(_draws["pile"]) + int(_draws["carte"]) == 0,
			"l'invitation ne redessine rien (le tampon ne fait que bouger ses images) (%s)" % _draws)
	t2.stamp()
	_check(t2._fly.size() == 1 and float(t2._fly[0]["t"]) < 0.0 and desk._anim == "blow",
			"un clic : le tampon saute sur le reçu, qui attend le coup sur la pile")
	await get_tree().create_timer(DeskStamp.HOP_TIME + DeskStamp.SLAM_TIME + 0.05).timeout
	_check(t2._fly.is_empty() or float(t2._fly[0]["t"]) >= 0.0, "le tampon touche le reçu : il part vers la carte")
	await get_tree().create_timer(1.0).timeout
	_check(desk._anim == "" and desk._body.position.is_equal_approx(rest) and not desk.waiting and t2._fly.is_empty(),
			"puis le tampon revient sur son socle ; la pile est vide, plus d'invitation")
	# mouvements réduits : la case pointillée seule (fixe) ; le tampon ne bouge ni pour inviter, ni pour tamponner
	Access.reduced_motion = true
	t2.add_receipt()
	var moved := false
	t = 0.0
	while t < DeskStamp.NUDGE_FIRST + DeskStamp.NUDGE_TIME:
		await get_tree().process_frame
		t += get_process_delta_time()
		moved = moved or not desk._body.position.is_equal_approx(rest)
	var c0 := t2.card
	t2.stamp()
	await get_tree().process_frame
	moved = moved or not desk._body.position.is_equal_approx(rest)
	_check(not moved and t2._fly.is_empty() and t2.card == c0 + 1,
			"mouvements réduits : le tampon ne bouge pas, le reçu va droit dans sa case")
	Access.reduced_motion = false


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
	_check(tray._fly.is_empty() and tray._gains.is_empty() and tray._full_t == 0.0, "au repos, plus rien ne s'anime")
	tray.queue_free()
	await get_tree().process_frame
	_layout()
	_room_margins()
	# allumé par défaut : la pile est posée sur le bureau, à gauche du tampon, et la carte punaisée au coin du guichet,
	# devant sa façade (avec la pile) ; éteint : aucune pile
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
		_check(counter != null and t2._card_layer.get_parent() == t2 and t2.get_index() > counter.get_index(),
				"la carte au coin du guichet est devant sa façade, avec la pile")
		_check(Rect2(t2._zone.position, t2._zone.size).is_equal_approx(ReceiptTray.ZONE),
				"la zone cliquable est celle de la pile devant le tampon")
		_check(t2._room.modulate.is_equal_approx(Background.room_tint) and not Background.room_tint.is_equal_approx(Color.WHITE),
			"la nuit, la pile prend la teinte de la pièce (%s)" % Background.room_tint)
		_check(t2._card_layer.modulate.is_equal_approx(DirectorOrder.tint_of(Background.room_tint)),
			"la nuit, la carte prend la teinte de la commande, un peu relevée (%s)" % t2._card_layer.modulate)
		# PERF : au repos, aucun des trois dessins n'est refait ; un reçu ne refait que la pile, un reçu tamponné la pile, la
		# carte (quand il s'y pose) et les gains, puis tout se tait
		_count_draws(t2, "interface")
		_count_draws(t2._room, "pile")
		_count_draws(t2._card_layer, "carte")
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
		await _desk_stamp(main, t2)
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
	print("PROBLÈMES: %d" % _bad)
	get_tree().quit()
