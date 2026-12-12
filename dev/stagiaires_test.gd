extends Node
## Test du prototype « les stagiaires dans le bureau » (agents « stagiaires » puis « bureau »), en headless.
## Il vérifie : allumé par défaut (taille 56 px, rythme mesuré), trois plans (le mur, le guichet, le coin du registre
## replié : son test est coin_test), le poseur des marques branché ; éteint :
## aucun nœud, aucun poseur ; le rythme sur une partie mesurée (niveaux du joueur virtuel à 15 min, 30 min, 1 h, 2 h,
## 3 h) : dix minutes simulées à chaque moment, une seule action à la fois, de plus en plus souvent ; aucune petite
## action dans le champ du guichet (l'âme, sa bulle, sa fiche, la bande du tapis, la poire) ; mouvements réduits : aucune
## action ; la pose d'une marque : elle n'apparaît qu'une fois posée, avant le délai de secours ; une seule équipe à la
## fois (les marques font la queue) ; rien pendant un mini-jeu, un écran ouvert ou un récit (l'équipe en cours s'en va,
## la marque attend, son garde-fou est retenu) ; les sons des actions, et aucun pendant un mini-jeu ; pas de lampe à
## astiquer quand le papillon est là ; rien dans la chute des capsules quand une capsule va tomber (la marque des Tubes
## attend son passage), l'équipe remonte si une capsule tombe quand même ; pas de plante quand le fantôme d'un dossier
## patiente dessous ; les dix stagiaires : chacun a son torse, on les voit tous avant d'en revoir un, jamais deux fois le
## même dans une équipe, la mélomane bat la mesure sur la nacelle.

## Niveaux des huit étages du joueur virtuel (dev/econ_bot, 9 déc. 2026) : [moment, niveaux].
const GAME := [
	["15 min", [18, 3, 0, 0, 0, 0, 0, 0]],
	["30 min", [37, 20, 5, 0, 0, 0, 0, 0]],
	["1 h", [92, 67, 50, 33, 15, 0, 0, 0]],
	["2 h", [139, 109, 88, 72, 51, 33, 14, 0]],
	["3 h", [170, 137, 116, 99, 76, 56, 35, 18]],
]
## Le champ du guichet : l'âme (au plus large), sa bulle, sa fiche, la bande du tapis, la poire.
const FIELD := {
	"l'âme": Rect2(358.0, 170.0, 154.0, 218.0),
	"la bulle": Rect2(532.0, 112.0, 224.0, 104.0),
	"la fiche": Rect2(18.0, 238.0, 320.0, 206.0),
	"le tapis": Rect2(0.0, 586.5, 880.0, 133.5),
	"la poire": Rect2(800.0, 458.0, 80.0, 80.0),
}

var _bad := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print(("ok    " if ok else "ÉCHEC ") + what)


func _crew(main: Node) -> Array:
	return main.find_children("*", "OfficeCrew", true, false)


func _levels(lv: Array) -> void:
	for i in 8:
		Game.levels[i] = int(lv[i])
	Game.invalidate()


## La pièce vide, rien en attente, rien qui retienne, aucune petite action prévue (le test les lance lui-même) ; une
## marque qu'un essai d'avant a laissée en attente de son équipe est posée.
func _reset_crew() -> void:
	OfficeCrew._shows.clear()
	OfficeCrew._queue.clear()
	for m: String in FloorMarksData.MARKS.keys() + FloorMarksData.CORNER.keys():
		if FloorMarks.waiting(m):
			FloorMarks.placed(m, false)
	OfficeCrew._calm = 0.0
	OfficeCrew.quiet = ""
	OfficeCrew._moth_out = false
	OfficeCrew._bench_busy = false
	OfficeCrew._next_in = 1.0e9
	OfficeCrew.journal.clear()
	OfficeCrew.heard.clear()
	Game.capsules_waiting = 0
	Game.capsule_wait = 1.0e9   # aucune capsule ne tombe pendant les essais (la section 13 s'en charge)


## Vrai si, à la fin de l'action `s`, tout le monde est sorti : la nacelle au-dessus du plafond, les marcheurs à la porte
## de gauche (ceux du coin découvert par le registre replié : à droite, hors de l'écran), celui de derrière le guichet
## redescendu sous le plateau.
func _gone(s: Dictionary) -> bool:
	if String(s["kind"]) == "walk":
		for a: Dictionary in s["actors"]:
			var segs: Array = a["segs"]
			var last: Array = segs[segs.size() - 1]
			if String(last[4]) != "none" and (last[3] as Vector2).x < 1280.0 + 20.0:
				return false
		return true
	if s.has("nacelle"):
		var keys: Array = (s["nacelle"] as Dictionary)["keys"]
		return is_equal_approx(float(keys[keys.size() - 1][1]), OfficeCrew.TOP_Y)
	for a: Dictionary in s["actors"]:
		var segs: Array = a["segs"]
		var last: Array = segs[segs.size() - 1]
		if String(last[4]) == "none":
			continue
		var p: Vector2 = last[3]
		if String(s["kind"]) == "popup":
			if p.y < DecorData.CUT + 72.5 * OfficeCrew.size_k:
				return false
		elif p.x > OfficeCrew.DOOR_X + 0.5:
			return false
	return true


## La boîte du stagiaire `who` dont les pieds sont en `feet` (son crâne, le plus large, et son corps ; sans l'outil) : au
## moins celle des cinq premiers (41 × 74 px à la taille de l'Atelier), plus large pour un chapeau, plus haute pour un pompon.
func _box(feet: Vector2, who: int) -> Rect2:
	var me: Dictionary = InternRoster.INTERNS[who]
	var half := 0.0
	for v: Vector2 in InternRoster.PARTS[String(me["id"]) + "_tete"]["hull"]:
		half = maxf(half, absf(v.x))
	var k := OfficeCrew.size_k
	var w := maxf(20.5, half * float(me["scale"])) * k
	var h := maxf(74.0, float(me["height"]) * float(me["scale"])) * k
	return Rect2(feet.x - w, feet.y - h, 2.0 * w, h)


## Vrai si l'action en cours ne passe jamais dans le champ du guichet (échantillonnée toutes les 0,1 s).
func _clear_of_field(name: String) -> bool:
	var s: Dictionary = OfficeCrew._shows[0]
	var ok := true
	var t := 0.0
	while t < float(s["dur"]):
		var base := Vector2.ZERO
		if s.has("nacelle"):
			var keys: Array = (s["nacelle"] as Dictionary)["keys"]
			var y := float(keys[keys.size() - 1][1])
			for i in keys.size() - 1:
				if t >= float(keys[i][0]) and t < float(keys[i + 1][0]):
					var u := (t - float(keys[i][0])) / maxf(0.001, float(keys[i + 1][0]) - float(keys[i][0]))
					y = lerpf(float(keys[i][1]), float(keys[i + 1][1]), u * u * (3.0 - 2.0 * u))
			base = Vector2(float((s["nacelle"] as Dictionary)["x"]), y)
		for a: Dictionary in s["actors"]:
			for g: Array in a["segs"]:
				if t >= float(g[0]) and t < float(g[1]):
					var feet: Vector2 = base + (g[2] as Vector2).lerp(g[3], (t - float(g[0])) / (float(g[1]) - float(g[0])))
					for zone: String in FIELD:
						if _box(feet, int(a["who"])).intersects(FIELD[zone]):
							if ok:
								print("      ", name, " touche ", zone, " à t = %.1f s, pieds en " % t, feet)
							ok = false
		t += 0.1
	return ok


func _ready() -> void:
	seed(404)
	OfficeCrew._rng.seed = 404   # le même tirage à chaque passage : le tableau et la frise du document en viennent
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)
	SaveManager.set_process(false)
	# [decor] la pièce pleine, rien n'arrive en cours de route (le décor qui arrive : dev/decor_progressif_test) : la
	# plante et l'horloge des petites actions sont là, la file ne reçoit que des marques
	DecorPieces.enabled = false

	# 1. allumé par défaut, au réglage choisi (56 px, rythme mesuré) ; éteint, rien n'est ajouté
	_check(OfficeCrew.enabled and Background.decor_progress, "le prototype est allumé par défaut (avec les marques des étages)")
	_check(is_equal_approx(OfficeCrew.size_k, 0.8) and is_equal_approx(OfficeCrew.pace, 1.0), "taille 56 px (0,8) et rythme mesuré (1)")
	OfficeCrew.enabled = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(_crew(main).is_empty(), "éteint : aucun nœud ajouté à la scène")
	_check(not FloorMarks.placer.is_valid(), "éteint : aucun poseur branché sur les marques")
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	# 2. allumé
	OfficeCrew.enabled = true
	Background.decor_progress = true
	_levels([1, 0, 0, 0, 0, 0, 0, 0])
	Game.ee = BigNum.from_float(1.0e18)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(_crew(main).size() == 3, "allumé : trois plans (au mur, devant le guichet, dans le coin du registre replié)")
	_check(FloorMarks.placer.is_valid(), "allumé : le poseur des marques est branché")

	# 3. le rythme sur une partie mesurée : dix minutes simulées à chaque moment
	print("--- la vie du bureau, dix minutes à chaque moment de la partie (rythme = %.1f)" % OfficeCrew.pace)
	var last_n := -1
	for row: Array in GAME:
		_levels(row[1])
		var crew := OfficeCrew.crew_count()
		OfficeCrew._shows.clear()
		OfficeCrew.journal.clear()
		OfficeCrew._next_in = OfficeCrew.interval(crew) * 0.5
		var worst := 0
		var on := 0.0
		var frise := ""     # pour le dessin du rythme : nom@début-fin, en secondes
		var seen := 0
		for i in 6000:
			OfficeCrew._direct(0.1)
			worst = maxi(worst, OfficeCrew._shows.size())
			if OfficeCrew.busy():
				on += 0.1
			if OfficeCrew.journal.size() > seen:
				seen = OfficeCrew.journal.size()
				var st: Dictionary = OfficeCrew._shows[0]
				frise += "%s@%.1f-%.1f " % [OfficeCrew.journal[seen - 1][0], i * 0.1, i * 0.1 + float(st["dur"])]
		print("FRISE|%s|%d|%s" % [row[0], crew, frise])
		var count := {}
		for e: Array in OfficeCrew.journal:
			count[e[0]] = int(count.get(e[0], 0)) + 1
		var n := OfficeCrew.journal.size()
		print("%-6s  %2d petits crânes | une action toutes les %3.0f s en moyenne | %2d actions en 10 min | quelqu'un à l'écran %2.0f %% du temps | %s" % [
			row[0], crew, OfficeCrew.interval(crew), n, on / 6.0, count])
		_check(worst <= 1, "%s : une seule action à la fois" % row[0])
		_check(n >= last_n, "%s : au moins autant d'actions qu'avant (%d)" % [row[0], n])
		last_n = n
	_check(OfficeCrew.interval(OfficeCrew.crew_count()) >= 20.0, "fin de partie : jamais plus d'une action toutes les 20 s")
	OfficeCrew._shows.clear()
	# les deux autres rythmes du document (calme, vivant), au début et à la fin de la partie
	for p: float in [0.5, 1.5]:
		OfficeCrew.pace = p
		for row: Array in [GAME[0], GAME[GAME.size() - 1]]:
			_levels(row[1])
			var crew2 := OfficeCrew.crew_count()
			OfficeCrew._shows.clear()
			OfficeCrew.journal.clear()
			OfficeCrew._next_in = OfficeCrew.interval(crew2) * 0.5
			var on2 := 0.0
			for i in 6000:
				OfficeCrew._direct(0.1)
				if OfficeCrew.busy():
					on2 += 0.1
			print("rythme %.1f, %-6s : calme de %3.0f s entre deux actions | %2d actions en 10 min | quelqu'un à l'écran %2.0f %% du temps" % [
				p, row[0], OfficeCrew.interval(crew2), OfficeCrew.journal.size(), on2 / 6.0])
	OfficeCrew.pace = 1.0
	OfficeCrew._shows.clear()

	# 4. aucune petite action dans le champ du guichet
	for a: Array in OfficeCrew.AMBIENT:
		OfficeCrew._shows.clear()
		_check(OfficeCrew.play(String(a[0])), "« %s » se joue" % a[0])
		if OfficeCrew.busy():
			print("      durée : %.1f s" % float((OfficeCrew._shows[0] as Dictionary)["dur"]))
			_check(_clear_of_field(String(a[0])), "« %s » ne passe pas dans le champ du guichet" % a[0])
	OfficeCrew._shows.clear()

	# 5. la pose d'une marque : elle n'apparaît qu'une fois posée
	_levels([12, 9, 6, 0, 0, 0, 0, 0])
	Game.capsule_wait = 1.0e9   # aucune capsule ne tombe ici (section 13)
	await get_tree().create_timer(0.4).timeout
	OfficeCrew.journal.clear()
	OfficeCrew._calm = 0.0
	Game.buy(Game.F_TUBES, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(OfficeCrew.journal.size() == 1 and String(OfficeCrew.journal[0][0]) == "tubes", "achat des Tubes : les stagiaires sont appelés (%s)" % [OfficeCrew.journal])
	if OfficeCrew.busy():
		var s: Dictionary = OfficeCrew._shows[0]
		print("      pose des Tubes : %d stagiaire(s), posée à %.1f s, durée %.1f s" % [(s["actors"] as Array).size(), float(s["cue_t"]), float(s["dur"])])
		_check(float(s["cue_t"]) < FloorMarks.place_timeout, "la marque est posée avant le délai de secours (%.0f s)" % FloorMarks.place_timeout)
	# durée de la pose de chaque marque, à chaque palier (sans rien acheter)
	for mark: String in FloorMarksData.MARKS:
		var line := "      %-10s" % mark
		for tier in range(1, int(FloorMarksData.TIER_COUNT) + 1):
			OfficeCrew._shows.clear()
			var r := FloorMarks.rect_of(mark, tier)
			OfficeCrew._start_placement(mark, r)
			if OfficeCrew.busy():
				var s2: Dictionary = OfficeCrew._shows[0]
				line += " | palier %d : %d stag., posée à %.1f s, fin à %.1f s" % [tier, (s2["actors"] as Array).size(), float(s2["cue_t"]), float(s2["dur"])]
				if float(s2["cue_t"]) >= FloorMarks.place_timeout:
					_check(false, "%s palier %d : posée après le délai de secours" % [mark, tier])
		print(line)
	_reset_crew()   # la pose des Tubes, laissée en plan ci-dessus : la marque est posée, plus rien n'attend son équipe

	# 6. mouvements réduits : aucune petite action
	Access.reduced_motion = true
	_levels(GAME[4][1])
	OfficeCrew.journal.clear()
	OfficeCrew._next_in = 1.0
	for i in 3000:
		OfficeCrew._direct(0.1)
	_check(OfficeCrew.journal.is_empty(), "mouvements réduits : aucune action en cinq minutes")
	# … et une marque gagnée se pose seule, sans stagiaires (les Tubes passent du niveau 9 au niveau 10 : palier 2)
	_levels([12, 9, 6, 9, 0, 0, 0, 0])
	await get_tree().create_timer(0.4).timeout
	_reset_crew()
	var tier_before := FloorMarks.tier_of("tubes", 9)
	Game.buy(Game.F_TUBES, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(FloorMarks.tier_of("tubes", Game.levels[Game.F_TUBES]) > tier_before, "mouvements réduits : l'achat fait bien gagner un palier aux Tubes")
	_check(OfficeCrew.journal.is_empty() and not OfficeCrew.busy() and not FloorMarks.waiting("tubes"), "mouvements réduits : la marque se pose seule, aucun stagiaire appelé (%s)" % [OfficeCrew.journal])
	Access.reduced_motion = false

	# 7. une seule équipe à la fois : deux marques gagnées d'un coup font la queue ; la seconde garde son ancien dessin
	# tant que la première équipe n'est pas sortie
	_levels([12, 9, 9, 9, 19, 0, 0, 0])   # Tubes 9 → 10 (palier 2), Archives 19 → 20 (palier 3)
	await get_tree().create_timer(0.4).timeout
	_reset_crew()
	Game.buy(Game.F_TUBES, 1)
	Game.buy(Game.F_ARCHIVES, 1)
	_check(OfficeCrew._queue.size() == 2 and not OfficeCrew.busy(), "deux marques gagnées d'un coup : elles font la queue (%d)" % OfficeCrew._queue.size())
	var worst1 := 0
	var order: Array = []
	var arch_waits := true
	for i in 600:
		OfficeCrew._direct(0.1)
		worst1 = maxi(worst1, OfficeCrew._shows.size())
		if OfficeCrew.journal.size() > order.size():
			order.append(String(OfficeCrew.journal[OfficeCrew.journal.size() - 1][0]))
		if order.size() == 1 and not FloorMarks.waiting("archives"):
			arch_waits = false
	_check(worst1 == 1 and order == ["tubes", "archives"], "une seule équipe à la fois, dans l'ordre (%s)" % [order])
	_check(arch_waits, "la seconde marque attend que la première équipe soit sortie")
	_check(not FloorMarks.waiting("tubes") and not FloorMarks.waiting("archives"), "puis les deux marques sont posées")

	# 8. rien pendant un mini-jeu : l'équipe en cours laisse tout et sort (par le plafond, par la porte, derrière le
	# guichet) ; rien de ce qui restait n'arrive, ni coup ni son ; la marque retourne en tête de la file, personne n'entre
	# tant que dure le mini-jeu ; le calme revenu (et ses quelques secondes), l'équipe revient poser la marque
	for c: Array in [["direction", Game.F_DIRECTION, 2, "nacelle"], ["tri", Game.F_SORT, 14, "ladder"], ["atelier", Game.F_WORKSHOP, 14, "popup"]]:
		var lv: Array = [12, 1, 1, 9, 20, 1, 1, 1]   # tous les étages ouverts (la Direction s'achète si les Amours le sont)
		lv[int(c[1])] = int(c[2])
		_levels(lv)
		await get_tree().create_timer(0.4).timeout
		_reset_crew()
		Game.buy(int(c[1]), 1)
		OfficeCrew._direct(0.0)
		var mark := String(c[0])
		_check(OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary)["kind"]) == String(c[3]), "%s : l'équipe entre (%s)" % [mark, c[3]])
		if not OfficeCrew.busy():
			continue
		var s3: Dictionary = OfficeCrew._shows[0]
		while float(s3["clock"]) < float(s3["cue_t"]) * 0.6:
			OfficeCrew._direct(0.05)
		var heard0 := OfficeCrew.heard.size()
		OfficeCrew.quiet = "un mini-jeu (test)"
		OfficeCrew._direct(0.05)
		_check(bool(s3.get("leaving", false)) and (s3["cues"] as Array).is_empty() and OfficeCrew._queue.size() == 1,
			"%s : un mini-jeu commence, l'équipe s'en va, la marque retourne dans la file" % mark)
		if mark != "atelier":
			_check(_clear_of_field("%s (sortie)" % mark), "%s : en sortant, ils ne passent pas dans le champ du guichet" % mark)
		var steps := 0
		while OfficeCrew.busy() and steps < 400:
			OfficeCrew._direct(0.05)
			steps += 1
		_check(not OfficeCrew.busy() and _gone(s3), "%s : sortis de la pièce en %.1f s" % [mark, steps * 0.05])
		for i in 600:
			OfficeCrew._direct(0.05)
		_check(not OfficeCrew.busy() and OfficeCrew.journal.size() == 1 and FloorMarks.waiting(mark) and OfficeCrew.heard.size() == heard0,
			"%s : pendant le mini-jeu, personne n'entre, rien ne sonne, la marque attend" % mark)
		OfficeCrew.quiet = ""
		var waited := 0.0
		while not OfficeCrew.busy() and waited < 20.0:
			OfficeCrew._direct(0.05)
			waited += 0.05
		_check(OfficeCrew.busy() and waited >= OfficeCrew.CALM_TIME - 0.1, "%s : le calme revenu, l'équipe revient après %.1f s" % [mark, waited])
		while OfficeCrew.busy():
			OfficeCrew._direct(0.05)
		_check(not FloorMarks.waiting(mark), "%s : puis la marque est posée" % mark)
	# … et les petites actions aussi : le balai fait demi-tour, la nacelle de l'arrosoir remonte
	for amb: String in ["balai", "plante"]:
		_reset_crew()
		OfficeCrew.play(amb)
		var s4: Dictionary = OfficeCrew._shows[0]
		for i in 20:
			OfficeCrew._direct(0.05)
		OfficeCrew.quiet = "un mini-jeu (test)"
		var steps2 := 0
		while OfficeCrew.busy() and steps2 < 400:
			OfficeCrew._direct(0.05)
			steps2 += 1
		_check(_gone(s4) and OfficeCrew.heard.is_empty(), "« %s » : un mini-jeu commence, il s'en va sans bruit (%.1f s)" % [amb, steps2 * 0.05])

	# 9. le garde-fou est retenu : une marque qui attend son équipe (ici pendant un récit de dossier, vu de la vraie
	# scène) n'apparaît pas d'elle-même ; le récit fini, l'équipe vient la poser
	_levels([12, 1, 1, 9, 20, 1, 1, 5])   # Direction 5 → 6 : palier 3
	await get_tree().create_timer(0.4).timeout
	_reset_crew()
	var timeout0 := FloorMarks.place_timeout
	FloorMarks.place_timeout = 0.5
	Game.story_reading = true
	await get_tree().create_timer(0.35).timeout
	_check(Game.buy(Game.F_DIRECTION, 1), "achat de la Direction pendant le récit")
	for i in 16:   # le récit dure (une âme neuve au guichet le remettrait à faux : on le redit)
		Game.story_reading = true
		await get_tree().create_timer(0.1).timeout
	_check(OfficeCrew.quiet == "un récit de dossier", "un récit de dossier : les stagiaires se tiennent tranquilles (%s)" % OfficeCrew.quiet)
	_check(FloorMarks.waiting("direction") and not OfficeCrew.busy(), "pendant le récit, la marque attend son équipe (garde-fou retenu, trois fois son délai)")
	Game.story_reading = false
	await get_tree().create_timer(0.35).timeout
	_check(OfficeCrew.quiet == "", "le récit fini, plus rien ne les retient")
	OfficeCrew._calm = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	_check(OfficeCrew.busy() and OfficeCrew.journal.size() == 1 and String(OfficeCrew.journal[0][0]) == "direction", "puis l'équipe vient poser la marque")
	FloorMarks.place_timeout = timeout0
	_reset_crew()

	# 10. ce qui retient les stagiaires, vu de la scène du jeu : un écran ouvert par-dessus le guichet (les mini-jeux des
	# formulaires et de la fiche égarée en sont), le papillon guidé
	for key: String in ["Formulaires", "Fiche", "Atelier", "Réglages"]:
		(main._overlays[key] as CanvasItem).visible = true
		await get_tree().create_timer(0.35).timeout
		_check(OfficeCrew.quiet == "un écran ouvert", "« %s » ouvert : les stagiaires se tiennent tranquilles" % key)
		(main._overlays[key] as CanvasItem).visible = false
		await get_tree().create_timer(0.35).timeout
	_check(OfficeCrew.quiet == "", "les écrans fermés, plus rien ne les retient")
	var moth: Moth = null
	for ch: Node in main.get_children():
		if ch is Moth:
			moth = ch
	if moth != null:
		moth._state = Moth.State.FOLLOWING
		await get_tree().create_timer(0.35).timeout
		_check(OfficeCrew.quiet == "le papillon", "le papillon guidé : les stagiaires se tiennent tranquilles (%s)" % OfficeCrew.quiet)
		moth._hide_now()
		await get_tree().create_timer(0.35).timeout
		_check(OfficeCrew.quiet == "", "le papillon parti, plus rien ne les retient")

	# 11. les sons : peu, discrets, chargés et bridés (une voix à la fois, un écart minimal)
	_reset_crew()
	OfficeCrew._start_placement("tubes", FloorMarks.rect_of("tubes", 2))
	while OfficeCrew.busy():
		OfficeCrew._direct(0.05)
	var taps := OfficeCrew.heard.count("crew_tap")
	_check(taps >= 1 and taps <= 3 and OfficeCrew.heard.count("crew_set") == 1 and OfficeCrew.heard.count("crew_bones") == 1,
		"pose au mur : %d coups de marteau, la marque posée, un cliquetis d'os (%s)" % [taps, OfficeCrew.heard])
	for amb2: Array in [["plante", "crew_water", 1], ["balai", "crew_brush", 2], ["horloge", "crew_brush", 2], ["tuyau", "crew_tap", 3]]:
		_reset_crew()
		OfficeCrew.play(String(amb2[0]))
		while OfficeCrew.busy():
			OfficeCrew._direct(0.05)
		_check(OfficeCrew.heard.count(String(amb2[1])) == int(amb2[2]) and OfficeCrew.heard.size() == int(amb2[2]),
			"« %s » : %s × %d, rien d'autre (%s)" % [amb2[0], amb2[1], amb2[2], OfficeCrew.heard])
	for n: String in ["crew_tap", "crew_set", "crew_bones", "crew_brush", "crew_water"]:
		_check(Audio._sfx.has(n) and int(Audio.MAX_VOICES_BY.get(n, 0)) == 1 and Audio.MIN_GAP_BY.has(n),
			"son « %s » : chargé, une voix à la fois, écart minimal réglé" % n)

	# 12. le papillon de nuit tourne autour de la lampe : personne ne vient l'astiquer
	_levels(GAME[4][1])
	_reset_crew()
	OfficeCrew._moth_out = true
	OfficeCrew._next_in = 1.0
	for i in 6000:
		OfficeCrew._direct(0.1)
	var names: Array = []
	for e: Array in OfficeCrew.journal:
		names.append(e[0])
	_check(names.size() >= 5 and not names.has("lampe"), "papillon autour de la lampe : %d actions en dix minutes, aucune à la lampe" % names.size())

	# 13. la chute des capsules (étage Tubes, x 767..825) : une nacelle n'y descend pas si une capsule doit tomber avant
	# qu'elle soit remontée ; si une capsule tombe quand même, l'équipe qui y est remonte. Pas de plante à arroser quand le
	# fantôme d'un dossier patiente juste dessous.
	_reset_crew()
	var plante := OfficeCrew._ambient_show("plante")
	var dur_p := float(plante["dur"])
	_check(OfficeCrew.in_capsule_column(plante) and OfficeCrew.in_capsule_column(OfficeCrew._ambient_show("tuyau"))
		and not OfficeCrew.in_capsule_column(OfficeCrew._ambient_show("horloge")) and not OfficeCrew.in_capsule_column(OfficeCrew._ambient_show("plaque")),
		"la plante et le tuyau passent dans la chute des capsules, l'horloge et la plaque non")
	_check(OfficeCrew.in_capsule_column(OfficeCrew._placement_show("tubes", FloorMarks.rect_of("tubes", 1)))
		and OfficeCrew.in_capsule_column(OfficeCrew._placement_show("tubes", FloorMarks.rect_of("tubes", 4)))
		and not OfficeCrew.in_capsule_column(OfficeCrew._placement_show("reves", FloorMarks.rect_of("reves", 4))),
		"la pose des Tubes passe dans la chute des capsules, celle des Rêves non")
	Game.capsule_wait = dur_p * 0.5
	_check(not OfficeCrew.capsule_clear(dur_p), "une capsule tombera pendant l'arrosage (dans %.1f s) : pas d'arrosage" % Game.capsule_wait)
	Game.capsule_wait = dur_p + OfficeCrew.CAPSULE_MARGIN + 0.5
	_check(OfficeCrew.capsule_clear(dur_p), "la prochaine capsule tombera après l'arrosage : la nacelle peut descendre")
	Game.capsules_waiting = Game.CAPSULE_WAITING_MAX
	Game.capsule_wait = 0.5
	_check(OfficeCrew.capsule_clear(dur_p), "trois capsules attendent déjà : il n'en tombe plus, la colonne est libre")
	Game.capsules_waiting = 0
	# dix minutes simulées avec une capsule toujours imminente : rien n'entre dans la colonne, la vie continue ailleurs
	_levels(GAME[4][1])
	OfficeCrew._next_in = 1.0
	var in_col := 0
	for i in 6000:
		Game.capsule_wait = 4.0
		OfficeCrew._direct(0.1)
		for s: Dictionary in OfficeCrew._shows:
			if OfficeCrew.in_capsule_column(s):
				in_col += 1
	var names13: Array = []
	for e: Array in OfficeCrew.journal:
		names13.append(e[0])
	_check(in_col == 0 and names13.size() >= 5, "capsule imminente : %d actions en dix minutes, aucune dans la chute des capsules (%s)" % [names13.size(), names13])
	# une marque des Tubes attend que la capsule soit passée, puis son équipe entre
	_reset_crew()
	Game.capsule_wait = 3.0
	for fm: FloorMarks in FloorMarks._all:
		if fm.plane == "fond":
			fm._pending["tubes"] = FloorMarks.place_timeout   # la marque des Tubes vient de gagner un palier
	OfficeCrew.place_mark("tubes", Game.F_TUBES, 4, FloorMarks.rect_of("tubes", 4))
	for i in 10:
		OfficeCrew._direct(0.1)
	_check(not OfficeCrew.busy() and OfficeCrew._queue.size() == 1, "une capsule va tomber : la marque des Tubes attend son passage")
	Game.capsule_wait = 150.0   # la capsule est tombée, la suivante est loin
	for i in 4:   # (la marque qui attend regarde de nouveau tous les quarts de seconde)
		if not OfficeCrew.busy():
			OfficeCrew._direct(0.1)
	_check(OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("mark", "")) == "tubes", "la capsule passée, l'équipe des Tubes entre")
	# une capsule tombe quand même pendant l'action : l'équipe remonte, la marque retourne en tête de la file
	var fond: OfficeCrew = OfficeCrew._planes.get("fond")
	_check(fond != null and Game.capsule_dropped.is_connected(fond._on_capsule_dropped), "le plan du mur écoute la chute des capsules")
	if fond != null and OfficeCrew.busy():
		var st: Dictionary = OfficeCrew._shows[0]
		for i in 15:
			OfficeCrew._direct(0.1)
		fond._on_capsule_dropped()
		_check(bool(st.get("leaving", false)) and OfficeCrew._queue.size() == 1, "une capsule tombe quand même : l'équipe remonte, la marque attend")
		var steps := 0
		while OfficeCrew.busy() and steps < 400:
			OfficeCrew._direct(0.05)
			steps += 1
		_check(_gone(st), "remontée en %.1f s" % (steps * 0.05))
	# le fantôme d'un dossier patiente devant les classeurs : pas de plante, et l'arrosage en cours s'arrête
	_reset_crew()
	_check(OfficeCrew.play("plante"), "l'arrosage commence")
	OfficeCrew._bench_busy = true
	OfficeCrew._direct(0.1)
	_check(bool((OfficeCrew._shows[0] as Dictionary).get("leaving", false)), "un fantôme vient patienter sous la plante : l'arrosage s'arrête")
	_reset_crew()
	OfficeCrew._bench_busy = true
	OfficeCrew._next_in = 1.0
	for i in 6000:
		OfficeCrew._direct(0.1)
	var names_b: Array = []
	for e: Array in OfficeCrew.journal:
		names_b.append(e[0])
	_check(names_b.size() >= 5 and not names_b.has("plante"), "fantôme sur le banc : %d actions en dix minutes, aucune à la plante" % names_b.size())
	_reset_crew()
	OfficeCrew._next_in = 24.0

	# 14. les dix stagiaires : chacun a son torse ; on les voit tous avant d'en revoir un (un sac qu'on vide, puis qu'on
	# remplit) ; jamais deux fois le même dans une équipe ; la mélomane bat la mesure quand elle attend sur la nacelle
	var torsos: Array = []
	for me: Dictionary in InternRoster.INTERNS:
		var part := "torse_" + String(me["id"])
		if not OfficeCrewData.PARTS.has(part) or OfficeCrew._texture(part) == null:
			torsos.append(part)
	_check(InternRoster.INTERNS.size() == 10 and torsos.is_empty(), "les dix stagiaires ont leur torse dans le bureau (%s)" % [torsos])
	OfficeCrew._bag.clear()
	var firsts := {}
	for i in 10:
		var s14 := OfficeCrew._ambient_show(String(OfficeCrew.AMBIENT[i % 3][0]))
		firsts[int((s14["actors"] as Array)[0]["who"])] = true
	_check(firsts.size() == 10, "dix petites actions de suite : dix stagiaires différents (%d)" % firsts.size())
	var seen14 := {}
	var twins14 := 0
	for i in 60:
		var team := OfficeCrew._pick(1 + i % 3)
		var uniq := {}
		for w: int in team:
			uniq[w] = true
			seen14[w] = int(seen14.get(w, 0)) + 1
		if uniq.size() != team.size():
			twins14 += 1
	var lo14 := 1000
	var hi14 := 0
	for w in InternRoster.INTERNS.size():
		lo14 = mini(lo14, int(seen14.get(w, 0)))
		hi14 = maxi(hi14, int(seen14.get(w, 0)))
	_check(twins14 == 0 and hi14 - lo14 <= 2, "soixante équipes : jamais deux fois le même, chacun vient autant que les autres (de %d à %d fois)" % [lo14, hi14])
	var music14 := -1
	for w in InternRoster.INTERNS.size():
		if String(InternRoster.INTERNS[w].get("quirk", "")) == "musique":
			music14 = w
	var bob := 0.0
	var bob_other := 0.0
	var bob_work := 0.0
	for j in 40:
		var u := j * 0.05
		bob = maxf(bob, absf(OfficeCrew.quirk_tilt(InternRoster.INTERNS[maxi(music14, 0)], "ride", u)))
		bob_other = maxf(bob_other, absf(OfficeCrew.quirk_tilt(InternRoster.INTERNS[0], "ride", u)))
		bob_work = maxf(bob_work, absf(OfficeCrew.quirk_tilt(InternRoster.INTERNS[maxi(music14, 0)], "hammer", u)))
	_check(music14 >= 0 and bob > 0.03 and is_zero_approx(bob_other) and is_zero_approx(bob_work),
		"sur la nacelle, la mélomane bat la mesure (pas le zélé ; pas en clouant)")
	# chaque petite action, avec chacun des dix (le chapeau de paille et le casque audio sont plus larges qu'un crâne)
	var touch14: Array = []
	for a: Array in OfficeCrew.AMBIENT:
		for w in InternRoster.INTERNS.size():
			_reset_crew()
			OfficeCrew._bag = [w]
			if not OfficeCrew.play(String(a[0])) or not _clear_of_field("%s avec %s" % [a[0], InternRoster.INTERNS[w]["id"]]):
				touch14.append("%s/%s" % [a[0], InternRoster.INTERNS[w]["id"]])
	_check(touch14.is_empty(), "chaque petite action, avec chacun des dix : rien dans le champ du guichet (%s)" % [touch14])
	_reset_crew()

	print("PROBLÈMES: ", _bad)
	SaveManager.delete_save()
	get_tree().quit()
