extends Node
## Le décor qui arrive en cours de partie (DecorPieces, table DecorPiecesData ; 12 déc. 2026), en headless.
## Il vérifie : la table (chaque pièce a son image, une condition, un geste ; ce qui se pose sur un meuble vient après
## lui) ; une nouvelle partie commence presque vide (aucune pièce, le chat est là) ; rien n'arrive avant la première âme
## servie ; une pièce gagnée part chez les stagiaires et n'apparaît qu'une fois posée ; une seule équipe à la fois, dans
## l'ordre ; ce qui se pose sur un meuble attend le meuble ; les gros meubles attendent que le registre soit ouvert ; la
## pièce portée suit ses porteurs puis tombe juste à sa place ; personne dans le champ du guichet ; rien pendant un
## mini-jeu (l'équipe repart avec la pièce, elle revient après) ; mouvements réduits : la pièce paraît sans équipe ; la
## réincarnation garde les pièces (les marques des étages, elles, repartent de zéro) ; sauvegarde et chargement (les
## pièces sont là d'emblée, sans défilé), et une sauvegarde d'avant le 12 déc. 2026 (sans la liste) ; les curiosités
## d'une pièce ne répondent que quand elle est là, et la bulle d'une curiosité ne couvre l'affiche que si elle est
## absente ; la note de service s'écarte d'une pièce qui arrive ; l'horloge arrive tôt et amène sa note de service
## (start_b) ; toutes les images chargées d'avance ; le chat se caresse dès le début.
## Lancer : godot --headless --path . res://dev/decor_progressif_test.tscn

## Le champ du guichet (comme stagiaires_test) : l'âme au plus large, sa fiche, la bande du tapis, la poire.
const FIELD := {
	"l'âme": Rect2(358.0, 170.0, 154.0, 218.0),
	"la fiche": Rect2(18.0, 238.0, 320.0, 206.0),
	"le tapis": Rect2(0.0, 586.5, 880.0, 133.5),
	"la poire": Rect2(800.0, 458.0, 80.0, 80.0),
}

var _fails: int = 0
var _fired: Array[String] = []
var _crew_fond: OfficeCrew


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _all(n: Node, cls: String, out: Array) -> void:
	if n.get_script() != null and (n.get_script() as Script).get_global_name() == cls:
		out.append(n)
	for c in n.get_children():
		_all(c, cls, out)


func _find(n: Node, cls: String) -> Node:
	var out: Array = []
	_all(n, cls, out)
	return out[0] if not out.is_empty() else null


## La pièce vide de stagiaires, rien en attente, rien qui retienne ; aucune petite action (le test mène tout).
func _calm_crew() -> void:
	OfficeCrew._shows.clear()
	OfficeCrew._queue.clear()
	OfficeCrew._calm = 0.0
	OfficeCrew.quiet = ""
	OfficeCrew._moth_out = false
	OfficeCrew._bench_busy = false
	OfficeCrew._next_in = 1.0e9
	OfficeCrew.journal.clear()
	Game.capsules_waiting = 0
	Game.capsule_wait = 1.0e9


## Fait avancer les stagiaires et les arrivées de `sec` secondes (pas de 0,05 s), sans laisser tourner la scène : la
## pièce portée suit ses porteurs à chaque pas. `each` (facultatif) est appelé à chaque pas.
func _run(sec: float, each: Callable = Callable()) -> void:
	var t := 0.0
	while t < sec:
		OfficeCrew._direct(0.05)
		DecorPieces._drive(0.05)
		if _crew_fond != null:
			_crew_fond._carry_cargo()
		if each.is_valid():
			each.call()
		t += 0.05


## Les pièces visibles d'un plan (nœuds DecorPieces) : leurs noms.
func _visible(plane: DecorPieces) -> Array:
	var out: Array = []
	for id: String in plane._nodes:
		if (plane._nodes[id] as TextureRect).visible:
			out.append(id)
	return out


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	SaveManager.set_process(false)
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	Background.corner_shown = false
	Game.event_fired.connect(func(k: String) -> void: _fired.append(k))

	# 1. la table
	_check("allumé par défaut", DecorPieces.enabled)
	var bad: Array = []
	var seen: Array = []
	for id: String in DecorPiecesData.PIECES:
		var e: Dictionary = DecorPiecesData.PIECES[id]
		if not DecorData.PIECES.has(id):
			bad.append("%s : pas d'image" % id)
		if not String(e.get("plane", "")) in ["fond", "coin"]:
			bad.append("%s : plan" % id)
		if not String(e.get("show", "")) in ["nacelle", "porte", "treuil", "debout", "pied"]:
			bad.append("%s : geste" % id)
		if int(e.get("crew", 0)) < 1 or int(e.get("crew", 0)) > 3:
			bad.append("%s : équipe" % id)
		if (e.get("when", []) as Array).is_empty():
			bad.append("%s : aucune condition" % id)
		for c: Array in e.get("when", []):
			if not String(c[0]) in ["ames", "etage", "dossiers", "reparations", "fin"]:
				bad.append("%s : condition %s" % [id, c])
		var after := String(e.get("after", ""))
		if after != "" and not seen.has(after):
			bad.append("%s : posée sur %s, qui vient après elle dans la table" % [id, after])
		if String(e.get("show", "")) in ["nacelle", "treuil", "pied"] and not e.has("at"):
			bad.append("%s : pas de place pour l'équipe" % id)
		seen.append(id)
	for m: Dictionary in [DecorPiecesData.HOTSPOTS, DecorPiecesData.AMBIENT]:
		for k: String in m:
			if not DecorPiecesData.PIECES.has(String(m[k])):
				bad.append("%s : pièce %s inconnue" % [k, m[k]])
	for id: String in DecorPiecesData.PROTECTED:
		if not DecorData.HOTSPOTS.has(String(DecorPiecesData.PROTECTED[id])):
			bad.append("%s : zone protégée inconnue" % id)
	_check("la table : image, plan, geste, équipe, condition ; un meuble avant ce qui se pose dessus", bad.is_empty(), str(bad))

	# 2. une nouvelle partie : la pièce presque vide
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.6)
	var planes: Array = []
	_all(main, "DecorPieces", planes)
	var fond: DecorPieces = null
	var bas: DecorPieces = null
	for p: DecorPieces in planes:
		if p.plane == "fond":
			fond = p
		elif p.plane == "bas":
			bas = p
	_crew_fond = null
	for c: Node in main.find_children("*", "OfficeCrew", true, false):
		if (c as OfficeCrew).plane == "fond":
			_crew_fond = c
	_check("trois plans (le mur, le bas à côté du guichet, le coin)", planes.size() == 3 and fond != null and bas != null,
		"%d" % planes.size())
	if fond == null or bas == null or _crew_fond == null:
		print("PROBLÈMES: ", _fails + 1)
		get_tree().quit()
		return
	_check("nouvelle partie : aucune pièce du décor", Game.decor_pieces.is_empty() and _visible(fond).is_empty() and _visible(bas).is_empty(),
		str(_visible(fond)))
	var cat := _find(main, "ClockCat") as CanvasItem
	_check("nouvelle partie : le chat est là", cat != null and cat.is_visible_in_tree())
	var cached := true
	for id: String in DecorPiecesData.PIECES:
		cached = cached and Background._tex_cache.has(id)
		if DecorData.PIECES.has(id + "_bas"):
			cached = cached and Background._tex_cache.has(id + "_bas")
	_check("toutes les images des pièces chargées d'avance (création de la scène)", cached)

	# 3. rien avant la première âme servie
	_calm_crew()
	Game.souls_served = 0
	await _wait(1.5)
	_check("rien n'arrive avant la première âme servie", Game.decor_pieces.is_empty() and OfficeCrew._queue.is_empty()
		and not DecorPieces.waiting("horloge"))

	# 4. l'horloge : la première ; elle part chez les stagiaires et n'apparaît qu'une fois accrochée
	_calm_crew()
	Game.souls_served = 3
	_run(0.3)
	_check("3 âmes : l'horloge est gagnée et confiée aux stagiaires", DecorPieces.waiting("horloge") and not DecorPieces.shown("horloge"))
	_check("l'équipe de l'horloge entre (en nacelle)", OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("name", "")) == "piece:horloge",
		str(OfficeCrew.journal))
	var seen4 := {"early": false, "hammer": false}   # (une lambda ne change pas une variable locale : un dictionnaire)
	var s0: Dictionary = OfficeCrew._shows[0] if OfficeCrew.busy() else {}
	_run(12.0, func() -> void:
		if not s0.is_empty() and not bool(s0.get("placed", false)):
			seen4["hammer"] = true
			if DecorPieces.shown("horloge"):
				seen4["early"] = true)
	_check("l'horloge n'apparaît qu'une fois accrochée, puis elle est là", bool(seen4["hammer"]) and not bool(seen4["early"])
		and DecorPieces.shown("horloge") and (fond._nodes["horloge"] as TextureRect).visible)
	_check("son arrivée amène la note de service de l'horloge (start_b)", _fired.has("decor_horloge")
		and MemosData.for_trigger("decor_horloge").size() == 1)
	_check("l'horloge à épousseter : seulement maintenant", OfficeCrew.play("horloge"))
	OfficeCrew._shows.clear()

	# 5. plusieurs pièces gagnées d'un coup : une seule équipe à la fois, dans l'ordre ; la plante attend son classeur ;
	# les gros meubles attendent que le registre soit ouvert ; la pièce portée suit ses porteurs et tombe à sa place
	_calm_crew()
	Background.corner_shown = true
	Game.souls_served = 60
	_run(3.0)
	_check("registre replié : le petit classeur (porté depuis la droite) attend", not DecorPieces.shown("classeur_petit")
		and DecorPieces.waiting("classeur_petit") and not OfficeCrew.busy())
	_check("la plante attend son classeur (pas encore confiée)", not DecorPieces.waiting("plante_classeur"))
	Background.corner_shown = false
	var st5 := {"worst": 0, "carried": 0}
	var order: Array = []
	var field_hits: Array = []
	var off_ok := true
	var each := func() -> void:
		st5["worst"] = maxi(int(st5["worst"]), OfficeCrew._shows.size())
		if OfficeCrew.journal.size() > order.size():
			order.append(String(OfficeCrew.journal[OfficeCrew.journal.size() - 1][0]))
		for s: Dictionary in OfficeCrew._shows:
			if not s.has("piece") or not s.has("cargo") or bool(s.get("placed", false)):
				continue
			var id := String(s["piece"])
			var n: TextureRect = fond._nodes[id]
			var off := OfficeCrew._cargo_offset(s, float(s["clock"]))
			if n.visible and off.length() > 1.0 and n.position.is_equal_approx(DecorPieces.rect_of(id).position + off):
				st5["carried"] = int(st5["carried"]) + 1
			var r := Rect2(DecorPieces.rect_of(id).position + off, DecorPieces.rect_of(id).size)
			for z: String in FIELD:
				if r.intersects(FIELD[z]) and not field_hits.has(id + " / " + z):
					field_hits.append(id + " / " + z)
	_run(120.0, each)
	var want := ["piece:classeur_petit", "piece:classeur_grand", "piece:plante_classeur", "piece:cartons"]
	_check("une seule équipe à la fois", int(st5["worst"]) == 1, "%d" % int(st5["worst"]))
	_check("dans l'ordre de la table, la plante après son classeur, les cartons après le leur", order.slice(0, 4) == want, str(order))
	for id: String in ["classeur_petit", "classeur_grand", "plante_classeur", "cartons"]:
		var n: TextureRect = fond._nodes[id]
		off_ok = off_ok and n.visible and n.position.is_equal_approx(DecorPieces.rect_of(id).position) and n.scale.is_equal_approx(Vector2.ONE)
	_check("les meubles portés sont là, chacun juste à sa place", off_ok)
	_check("pendant qu'on les porte, on les voit bouger avec leurs porteurs", int(st5["carried"]) > 100, "%d pas" % int(st5["carried"]))
	_check("rien de ce qu'ils portent ne passe dans l'âme, sa fiche, le tapis ni la poire", field_hits.is_empty(), str(field_hits))
	_check("le bas du petit classeur, à côté du guichet : avec lui", (bas._nodes.get("classeur_petit") as TextureRect) != null
		and (bas._nodes["classeur_petit"] as TextureRect).visible)

	# 6. rien pendant un mini-jeu : l'équipe repart avec la pièce, qui attend ; le calme revenu, elle revient
	_calm_crew()
	Game.souls_served = 85   # l'affiche « Perdu ? » (sur le grand classeur, déjà là)
	_run(0.5)
	var s6: Dictionary = OfficeCrew._shows[0] if OfficeCrew.busy() else {}
	_check("l'affiche : un stagiaire monte de derrière le guichet", not s6.is_empty() and String(s6.get("name", "")) == "piece:affiche"
		and String(s6["kind"]) == "popup", str(OfficeCrew.journal))
	if not s6.is_empty():
		while float(s6["clock"]) < float(s6["cue_t"]) * 0.6:
			_run(0.05)
		OfficeCrew.quiet = "un mini-jeu (test)"
		_run(0.1)
		_check("un mini-jeu : il redescend avec l'affiche, elle retourne dans la file",
			bool(s6.get("leaving", false)) and not DecorPieces.shown("affiche") and OfficeCrew._queue.size() == 1)
		_run(8.0)
		_check("pendant le mini-jeu : personne, l'affiche attend (cachée)", not OfficeCrew.busy() and not DecorPieces.shown("affiche")
			and not (fond._nodes["affiche"] as TextureRect).visible and DecorPieces.waiting("affiche"))
		OfficeCrew.quiet = ""
		_run(20.0)
		_check("le calme revenu, il revient la poser", DecorPieces.shown("affiche") and not DecorPieces.waiting("affiche"))
	var prot: Array = DecorPieces.protected_rects()
	_check("l'affiche là : les bulles des curiosités l'évitent", prot.size() == 1)

	# 7. les curiosités d'une pièce ne répondent que quand elle est là
	var eggs := _find(main, "EasterEggs") as EasterEggs
	eggs._update_piece_zones()
	var zones_ok := true
	for hid: String in DecorPiecesData.HOTSPOTS:
		var z: Control = (eggs._piece_zones[hid] as Array)[1]
		zones_ok = zones_ok and z.visible == DecorPieces.shown(String(DecorPiecesData.HOTSPOTS[hid]))
	_check("curiosités : l'horloge, les classeurs, la plante, l'affiche répondent (elles sont là)", zones_ok
		and ((eggs._piece_zones["clock"] as Array)[1] as Control).visible)

	# 8. mouvements réduits : la pièce paraît tout de suite, sans équipe
	_calm_crew()
	Access.reduced_motion = true
	Game.souls_served = 150   # la boîte à clés (110) et le petit carton (150)
	_run(1.0)
	_check("mouvements réduits : la boîte à clés et le petit carton sont là, sans personne",
		DecorPieces.shown("boite_cles") and DecorPieces.shown("carton") and OfficeCrew.journal.is_empty(), str(OfficeCrew.journal))
	Access.reduced_motion = false

	# 9. la réincarnation garde les pièces ; les marques des étages repartent de zéro
	_calm_crew()
	Game.levels[Game.F_SORT] = 3
	Game.invalidate()
	await _wait(0.6)
	var had: Array = Game.decor_pieces.duplicate()
	var tri_before := FloorMarks.shown_tier("tri")
	Game._reset_run()
	await _wait(0.6)
	_check("réincarnation : toutes les pièces restent", Game.decor_pieces == had and _visible(fond).size() == had.size(), str(Game.decor_pieces))
	_check("réincarnation : la marque du Tri, elle, repart de zéro", tri_before >= 1 and FloorMarks.shown_tier("tri") == 0,
		"palier %d → %d" % [tri_before, FloorMarks.shown_tier("tri")])

	# 10. sauvegarde et chargement : là d'emblée, sans défilé
	var d := Game.to_dict()
	_check("sauvegarde : la liste des pièces", d.has("decor_pieces") and (d["decor_pieces"] as Array).size() == had.size())
	_calm_crew()
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	_run(0.5)
	_check("chargement : les mêmes pièces, là d'emblée, sans équipe", Game.decor_pieces == had and _visible(fond).size() == had.size()
		and OfficeCrew.journal.is_empty() and OfficeCrew._queue.is_empty())
	# une sauvegarde d'avant le 12 déc. 2026 : sans la liste
	var old := d.duplicate(true)
	old.erase("decor_pieces")
	old["souls_served"] = 300
	old["events_fired"] = ["start", "floor_0", "floor_1", "floor_2"]
	_calm_crew()
	Game.from_dict(JSON.parse_string(JSON.stringify(old)))
	_run(0.5)
	var all_main: Array = []
	for id: String in DecorPiecesData.PIECES:
		if String(DecorPiecesData.PIECES[id]["plane"]) == "fond":
			all_main.append(id)
	var missing: Array = all_main.filter(func(id: String) -> bool: return not DecorPieces.shown(id))
	_check("vieille sauvegarde (sans la liste, 300 âmes) : tout ce qu'elle avait gagné est là d'emblée, sans équipe",
		missing.is_empty() and OfficeCrew.journal.is_empty(), "manque %s" % [missing])
	var none := {}
	_calm_crew()
	Game.from_dict(none)
	_run(0.5)
	_check("nouvelle partie après coup : la pièce redevient nue", Game.decor_pieces.is_empty() and _visible(fond).is_empty())
	eggs._update_piece_zones()
	var zones_off := true
	for hid: String in DecorPiecesData.HOTSPOTS:
		zones_off = zones_off and not ((eggs._piece_zones[hid] as Array)[1] as Control).visible
	_check("curiosités des pièces absentes : aucune ne répond", zones_off)
	_check("affiche absente : rien à protéger", DecorPieces.protected_rects().is_empty())

	# 11. la note de service s'écarte d'une pièce qui arrive (les cartons, sous sa place habituelle ; l'horloge, elle, est
	# à gauche de x = FloorMarks.NOTE_MIN_X : jamais sous la note)
	var r: Rect2 = DecorPieces.rect_of("cartons")
	var nx0 := FloorMarks.note_x(r.position.x + 10.0, 120.0, r.end.y)
	DecorPieces._fresh["cartons"] = DecorPieces.FRESH_TIME
	var nx := FloorMarks.note_x(r.position.x + 10.0, 120.0, r.end.y)
	DecorPieces._fresh.clear()
	_check("la note de service s'écarte des cartons qui arrivent (et pas sinon)",
		is_equal_approx(nx0, r.position.x + 10.0) and (nx + 120.0 <= r.position.x or nx >= r.end.x), "x = %.0f" % nx)

	# 12. le chat se caresse dès le début (chat acheté)
	Game.equipment["chat"] = 1
	Game.equipment_changed.emit()
	await _wait(0.3)
	var counter := _find(main, "Counter") as Counter
	var pets := Game.cat_pets
	Game.cat_cooldown = 0.0
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	counter._on_cat_input(ev)
	_check("le chat se caresse (une caresse comptée)", counter._cat_zone.visible and Game.cat_pets == pets + 1)

	Access.reduced_motion = was_reduced
	main.queue_free()
	await _wait(0.2)
	print("PROBLÈMES: ", _fails)
	get_tree().quit()
