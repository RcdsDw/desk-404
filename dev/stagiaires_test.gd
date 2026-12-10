extends Node
## Test du prototype « les stagiaires dans le bureau » (agent « stagiaires »), en headless.
## Il vérifie : éteint par défaut (aucun nœud, aucun poseur) ; allumé : deux plans, le poseur des marques branché ;
## le rythme sur une partie mesurée (niveaux du joueur virtuel à 15 min, 30 min, 1 h, 2 h, 3 h) : dix minutes simulées à
## chaque moment, une seule action à la fois, de plus en plus souvent ; aucune petite action dans le champ du guichet
## (l'âme, sa bulle, sa fiche, la bande du tapis, la poire) ; mouvements réduits : aucune action ; la pose d'une marque :
## elle n'apparaît qu'une fois posée, avant le délai de secours.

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


## La boîte d'un stagiaire dont les pieds sont en `feet` (son crâne, le plus large, et son corps ; sans l'outil).
func _box(feet: Vector2) -> Rect2:
	var k := OfficeCrew.size_k
	return Rect2(feet.x - 20.5 * k, feet.y - 74.0 * k, 41.0 * k, 74.0 * k)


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
						if _box(feet).intersects(FIELD[zone]):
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

	# 1. éteint par défaut
	_check(not OfficeCrew.enabled, "le prototype est éteint par défaut")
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
	_check(_crew(main).size() == 2, "allumé : deux plans (au mur, devant le guichet)")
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
	await get_tree().create_timer(0.4).timeout
	OfficeCrew.journal.clear()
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
			OfficeCrew.place_mark(mark, int((FloorMarksData.MARKS[mark] as Dictionary)["index"]), tier, r)
			if OfficeCrew.busy():
				var s2: Dictionary = OfficeCrew._shows[0]
				line += " | palier %d : %d stag., posée à %.1f s, fin à %.1f s" % [tier, (s2["actors"] as Array).size(), float(s2["cue_t"]), float(s2["dur"])]
				if float(s2["cue_t"]) >= FloorMarks.place_timeout:
					_check(false, "%s palier %d : posée après le délai de secours" % [mark, tier])
		print(line)
	OfficeCrew._shows.clear()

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
	OfficeCrew._shows.clear()
	OfficeCrew.journal.clear()
	var tier_before := FloorMarks.tier_of("tubes", 9)
	Game.buy(Game.F_TUBES, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(FloorMarks.tier_of("tubes", Game.levels[Game.F_TUBES]) > tier_before, "mouvements réduits : l'achat fait bien gagner un palier aux Tubes")
	_check(OfficeCrew.journal.is_empty() and not OfficeCrew.busy(), "mouvements réduits : la marque se pose seule, aucun stagiaire appelé (%s)" % [OfficeCrew.journal])
	Access.reduced_motion = false

	print("PROBLÈMES: ", _bad)
	SaveManager.delete_save()
	get_tree().quit()
