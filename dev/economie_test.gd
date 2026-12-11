extends Node
## Règles d'économie du 9 déc. 2026 (headless) : tapis plus vif, prime de la main (la main bat l'automatique), étages sans
## mur, prime de nuit d'Hugo pour toutes les âmes, veilleur de nuit (patience), âmes de nuit plus fréquentes la nuit,
## récompenses des mini-jeux. 11 déc. : paliers visibles (×1,3 tous les 10 niveaux), Amours et Direction moins chers, et
## le fantôme d'un dossier qui patiente sur le côté quand le guichet tourne seul (StoryBench).
## Lancer : godot --headless --path . res://dev/economie_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _only(ids: Array) -> void:
	var done: Array[int] = []
	for id: int in ids:
		done.append(id)
	Game.dossiers_done = done
	Game.invalidate()


## Récompense d'une âme ordinaire (sans Rythme ni Affinité), servie à la main ou par le bras.
func _serve(by_arm: bool) -> float:
	Game.combo = 0
	Game.combo_timer = 0.0
	Game.chain = 0
	Game.last_emotion = -1
	return Game.serve_soul({"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": -1, "by_arm": by_arm}).to_float()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Background.forced_phase = -1.0
	var phase0 := Background.phase
	Game.levels[0] = 40
	Game.levels[1] = 20
	Game.invalidate()
	Game._prod_frame = -1
	var prod := Game.total_prod().to_float()

	# 1) tapis : 90 px/s tenu, réaction de 6 (sans moteur nerveux) à 16 (au maximum)
	_check("tapis tenu : 90 px/s", absf(Game.belt_max_speed() - 90.0) < 0.01, "%.1f" % Game.belt_max_speed())
	_check("réaction du tapis : 6 sans amélioration", absf(Game.belt_accel_rate() - 6.0) < 0.01, "%.2f" % Game.belt_accel_rate())

	# 2) la main bat l'automatique : une âme servie à la main vaut plusieurs secondes de production, bien plus que le bras
	Background.phase = 0.2
	var hand := _serve(false)
	var arm := _serve(true)
	_check("une âme à la main vaut au moins 6 s de production", hand >= prod * 6.0, "%.1f s" % (hand / prod))
	_check("la main rapporte au moins 3× le bras", hand >= arm * 3.0, "×%.2f" % (hand / maxf(arm, 1e-9)))
	# le bras fait monter le Rythme comme la main, mais n'en touche que la moitié
	Game.equipment["encrier"] = 2
	Game.invalidate()
	var r_arm1 := _serve(true)
	Game.combo = 2
	Game.combo_timer = 5.0
	Game._prod_frame = -1
	var r_arm3 := Game.serve_soul({"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": -1, "by_arm": true}).to_float()
	_check("le bras fait monter le Rythme", Game.combo == 3, "combo %d" % Game.combo)
	_check("le bras touche les trois quarts du Rythme (×2,5 au Rythme 3)", absf(r_arm3 / r_arm1 - 2.5) < 0.001, "×%.3f" % (r_arm3 / r_arm1))
	Game.equipment.erase("encrier")
	Game.invalidate()

	# 3) dossier d'Hugo (106) : la prime de nuit compte toutes les âmes, même celles du bras
	_only([])
	Background.phase = 0.72
	var arm0 := _serve(true)
	_only([106])
	var arm1 := _serve(true)
	_check("Hugo, la nuit, par le bras : ×1,25", absf(arm1 / arm0 - 1.25) < 0.001, "×%.3f" % (arm1 / arm0))
	_check("le texte du bonus d'Hugo ne parle plus de la main", not ("à la main" in str(DossiersData.by_id(106)["bonus_text"])))

	# 4) veilleur de nuit (114) : aucune impatience la nuit, patience deux fois plus longue le jour
	_only([])
	Background.phase = 0.2
	_check("sans le veilleur, le jour : 1", absf(Game.patience_rate() - 1.0) < 0.001)
	Background.phase = 0.72
	_check("sans le veilleur, la nuit : 1", absf(Game.patience_rate() - 1.0) < 0.001)
	_only([114])
	_check("veilleur, la nuit : 0", absf(Game.patience_rate()) < 0.001, "%.2f" % Game.patience_rate())
	Background.phase = 0.2
	_check("veilleur, le jour : 0,5", absf(Game.patience_rate() - 0.5) < 0.001, "%.2f" % Game.patience_rate())
	Game._prod_frame = -1
	var p_day := Game.total_prod().to_float()
	Background.phase = 0.72
	Game._prod_frame = -1
	var p_night := Game.total_prod().to_float()
	_check("veilleur : +10 % de production la nuit", absf(p_night / p_day - 1.1) < 0.001, "×%.3f" % (p_night / p_day))
	_only([])

	# 5) la nuit, les âmes nocturnes passent trois fois plus souvent
	Background.phase = 0.2
	var day_owl := _count("hibou", 1)
	Background.phase = 0.72
	var night_owl := _count("hibou", 1)
	var night_bat := _count("chauve_souris", 0)
	Background.phase = 0.2
	var day_bat := _count("chauve_souris", 0)
	_check("le hibou, la nuit : bien plus souvent", night_owl >= day_owl * 2.2, "%d → %d" % [day_owl, night_owl])
	_check("la chauve-souris, la nuit : bien plus souvent", night_bat >= day_bat * 2.2, "%d → %d" % [day_bat, night_bat])
	_check("poids de nuit : 3 pour le hibou, 1 pour le chat", absf(Game.soul_weight("hibou", true) - 3.0) < 0.001 \
			and absf(Game.soul_weight("chat", true) - 1.0) < 0.001 and absf(Game.soul_weight("hibou", false) - 1.0) < 0.001)

	# 6) mini-jeux : entre 30 et 60 s de production pour une partie réussie, rien pour une partie ratée
	for kind: String in ["papillon", "formulaires", "fiche"]:
		Game.ee = BigNum.zero()
		Game._prod_frame = -1
		var r: Dictionary = Game.minigame_reward(kind, 1.0)
		var s: float = (r["ee"] as BigNum).to_float() / prod
		_check("mini-jeu %s : 30 à 60 s de production" % kind, s >= 30.0 and s <= 60.0, "%.1f s" % s)
	var r0: Dictionary = Game.minigame_reward("papillon", 0.0)
	_check("mini-jeu raté : rien", (r0["ee"] as BigNum).to_float() <= 0.0)

	# 7) étages sans mur : d'un étage au suivant, le coût et le temps de retour montent sans à-coup
	var walls: Array[String] = []
	for i in range(1, FloorsData.FLOORS.size()):
		var a: Dictionary = FloorsData.FLOORS[i - 1]
		var b: Dictionary = FloorsData.FLOORS[i]
		var cost_ratio := float(b["base_cost"]) / float(a["base_cost"])
		var pay_ratio := (float(b["base_cost"]) / float(b["base_prod"])) / (float(a["base_cost"]) / float(a["base_prod"]))
		if cost_ratio > 36.0 or pay_ratio > 4.0:
			walls.append("%s (coût ×%.1f, retour ×%.1f)" % [b["short"], cost_ratio, pay_ratio])
	_check("aucun mur entre deux étages", walls.is_empty(), ", ".join(walls))
	_check("Amours 560 M, Direction 11 G (11 déc.)", is_equal_approx(float(FloorsData.FLOORS[Game.F_LOVE]["base_cost"]), 5.6e8)
			and is_equal_approx(float(FloorsData.FLOORS[Game.F_DIRECTION]["base_cost"]), 1.1e10))

	# 8) paliers (11 déc. 2026) : ×1,3 tous les 10 niveaux, annoncés sur la ligne d'étage, un coup de tampon quand on y arrive
	_check("palier : ×1 avant le niveau 10, ×1,3 au 10e, ×1,69 au 20e", is_equal_approx(Game.tier_mult(9), 1.0)
			and is_equal_approx(Game.tier_mult(10), 1.3) and is_equal_approx(Game.tier_mult(29), 1.69),
			"%.3f / %.3f / %.3f" % [Game.tier_mult(9), Game.tier_mult(10), Game.tier_mult(29)])
	_check("prochain palier", FloorsData.next_tier(0) == 10 and FloorsData.next_tier(9) == 10 and FloorsData.next_tier(10) == 20
			and FloorsData.is_tier(20) and not FloorsData.is_tier(0) and not FloorsData.is_tier(15))
	Game.levels[0] = 9
	var p9 := Game.floor_prod(0).to_float()
	Game.levels[0] = 10
	var p10 := Game.floor_prod(0).to_float()
	_check("10e niveau du guichet : ×(10/9)×1,3", absf(p10 / p9 - 13.0 / 9.0) < 1e-6, "×%.4f" % (p10 / p9))
	# sur la durée, pas plus que l'ancien doublement tous les 25 niveaux (×16 à 100 niveaux) : rien ne s'emballe
	var long_run := Game.tier_mult(100) / 16.0
	_check("à 100 niveaux : 0,7 à 1 fois l'ancien doublement", long_run >= 0.7 and long_run <= 1.0, "×%.2f" % long_run)
	# le prochain palier se lit dans la bulle de l'étage (11 déc. 2026 : « ne mets pas ×1,3 au niveau 10 sur l'immeuble,
	# tu le laisses dans le hover ») ; la ligne ne garde que le coup de tampon
	_check("le palier dans la bulle de l'étage", FloorTier.tip_line(12) == "Production ×1,3 au niveau 20" and FloorTier.mult_text() == "1,3", FloorTier.tip_line(12))
	var ft := FloorTier.new(0)
	add_child(ft)
	Game.levels[0] = 19
	ft._refresh()
	_check("plus d'annonce du palier sur la ligne (ni texte, ni bulle, ni souris)", not ft.visible and ft.tooltip_text == ""
			and ft.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	Game.ee = BigNum.from_float(1.0e30)
	Game.buy(0, 1)
	_check("palier atteint en achetant : coup de tampon", ft._stamp_left > 0.0 and ft._stamp_text == "PALIER ×1,3" and ft.visible, ft._stamp_text)
	_check("la bulle passe au palier suivant", FloorTier.tip_line(Game.levels[0]) == "Production ×1,3 au niveau 30", FloorTier.tip_line(Game.levels[0]))
	ft._stamp_left = 0.0
	Game.buy(0, 5)
	_check("achat sans palier : pas de tampon", ft._stamp_left == 0.0)
	Game.buy(0, 20)   # 25 → 45
	_check("deux paliers d'un coup", ft._stamp_left > 0.0 and ft._stamp_text == "2 PALIERS", ft._stamp_text)
	ft._stamp_left = 0.0
	Game.levels[0] = 0   # réincarnation : le niveau retombe sans achat
	ft._refresh()
	Game.buy(0, 10)
	_check("après une réincarnation, le premier palier tamponne de nouveau", ft._stamp_left > 0.0 and ft._stamp_text == "PALIER ×1,3", ft._stamp_text)
	ft.queue_free()
	Background.phase = phase0

	# 9) [banc] guichet automatique : le fantôme d'un dossier qu'on n'écoute pas patiente sur le côté, le guichet continue
	await _bench()

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Attend (en temps de jeu) que `cond` soit vrai, `max_s` s au plus. Renvoie `cond`.
func _until(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while not bool(cond.call()) and t < max_s:
		await get_tree().process_frame
		t += get_process_delta_time()
	return bool(cond.call())


## 9) Point 8 b du 11 déc. 2026 : le guichet ne s'arrête plus en silence. Guichet automatique (tapis, cornet, bras) :
## le fantôme d'un dossier qu'on n'écoute pas dit qu'il patiente, se pousse sur le côté et laisse passer les autres ;
## une âme servie à la main ou un clic sur lui, et il repasse ; son récit s'écoute toujours à la main. Sans guichet
## automatique, rien ne change : il attend au guichet.
func _bench() -> void:
	Game.from_dict({})
	SaveManager.set_process(false)
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_WORKSHOP] = 1
	Game.souls_served = 60
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY   # le prochain fantôme est le premier dossier
	Game.equipment["moteur_auto"] = 2
	Game.equipment["oreille"] = 2
	Game.equipment["bras"] = 8
	Game.invalidate()
	await get_tree().process_frame
	Engine.time_scale = 6.0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	var bench: StoryBench = counter.bench
	# pas de stagiaire assembleur ici : un objet brisé ordinaire se répare d'un coup, le guichet ne reste pas en réparation
	var fix := func(job: Dictionary) -> void:
		if int(job.get("dossier", -1)) < 0:
			job["assembled"] = true
			job["progress"] = 1.0
	Game.job_started.connect(fix)
	await get_tree().process_frame
	var ok: bool = await _until(func() -> bool: return counter.state == Counter.State.STORY and counter.dossier_id == 100, 20.0)
	_check("banc : le fantôme du dossier 100 arrive, guichet automatique", ok and StoryBench.automation_ready())
	await _wait(30.0)
	_check("banc : il attend d'abord au guichet", counter.state == Counter.State.STORY and counter.dossier_id == 100 and bench.dossier < 0)
	ok = await _until(func() -> bool: return counter._story_aside_t < 0.0, Counter.STORY_ASIDE)
	_check("banc : personne ne l'écoute, il dit qu'il patiente à côté", ok and counter._bubble_text in StoryBench.LINES, counter._bubble_text)
	ok = await _until(func() -> bool: return bench.dossier == 100, 20.0)
	_check("banc : il se pousse sur le côté, son « ? » sur la tête", ok and bench.ghost.visible and bench.ghost.story_mark)
	_check("banc : le guichet reprend avec une autre âme", counter.dossier_id != 100 and counter.state != Counter.State.STORY
			and not Game.story_reading, "état=%d dossier=%d" % [counter.state, counter.dossier_id])
	_check("banc : son histoire reste à écouter", not Game.story_heard(100))
	var served0: int = Game.souls_served
	ok = await _until(func() -> bool: return Game.souls_served >= served0 + 2, 90.0)
	_check("banc : le guichet sert sans toi pendant qu'il patiente", ok and bench.dossier == 100, "%d → %d" % [served0, Game.souls_served])
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY + 10
	_check("banc : aucun autre dossier tant qu'il patiente", int(counter._draw_soul(0, 0)["dossier"]) == -1)

	# une âme servie à la main : tu es là, il repasse juste après
	ok = await _until(func() -> bool: return counter.state == Counter.State.WAITING, 20.0)
	var target: ItemView = null
	for v in counter.belt_items:
		if v.visible and v.item_id == counter.target_item:
			target = v
	if ok and target != null:
		counter.clue_level = maxi(counter.clue_level, 1)
		counter.is_broken = false   # servie tout de suite (sans détour par l'Atelier)
		counter._on_item_pressed(target)
	_check("banc : une âme servie à la main le rappelle", bench.called, "attente=%s objet=%s" % [ok, target != null])
	# pendant son retour : la porte des âmes ne se rouvre pas (elle peut finir de se refermer derrière l'âme servie) et il
	# reste visible : il vient du côté, pas de la salle d'attente
	var seen := [0.0, 1.0, -1.0]   # [plus forte réouverture de la porte, plus faible opacité de l'âme revenue, ouverture à l'image d'avant]
	ok = await _until(func() -> bool:
		var door: SoulDoor = SoulDoor.current
		var a: float = door.ajar if door != null and door.visible else 0.0
		if float(seen[2]) >= 0.0:
			seen[0] = maxf(float(seen[0]), a - float(seen[2]))
		seen[2] = a
		if counter.dossier_id == 100:
			seen[1] = minf(float(seen[1]), counter.spirit.modulate.a)
		return counter.dossier_id == 100 and counter.state == Counter.State.STORY, 30.0)
	_check("banc : il repasse au guichet, son récit d'abord", ok and bench.dossier < 0 and not bench.ghost.visible and Game.story_reading,
			"état=%d dossier=%d banc=%d" % [counter.state, counter.dossier_id, bench.dossier])
	_check("banc : la porte ne s'ouvre pas pour lui, il ne disparaît pas en revenant", Counter.entry_style != Counter.Entry.DOOR
			or (seen[0] < 0.01 and seen[1] > 0.95), "porte=%.2f opacité=%.2f" % [seen[0], seen[1]])
	var clicks := 0
	while counter.state == Counter.State.STORY and clicks < 20:
		counter._on_spirit_pressed()
		clicks += 1
		await _wait(1.0)
	_check("banc : son récit s'écoute à la main, puis le guichet reprend", Game.story_heard(100) and counter.state != Counter.State.STORY,
			"état=%d clics=%d" % [counter.state, clicks])

	# dossier suivant : il patiente à son tour ; une réincarnation le renvoie (il reviendra par la garantie)
	var done: Array[int] = [100]
	Game.dossiers_done = done
	Game.current_job = {}
	Game.invalidate()
	Game.souls_since_dossier = Game.DOSSIER_PITY
	counter._spawn()
	ok = await _until(func() -> bool: return counter.state == Counter.State.STORY and counter.dossier_id == 101, 20.0)
	_check("banc : le dossier 101 au guichet", ok, "état=%d dossier=%d" % [counter.state, counter.dossier_id])
	ok = await _until(func() -> bool: return bench.dossier == 101, Counter.STORY_ASIDE + 20.0)
	_check("banc : 101 patiente à son tour", ok)
	Game.levels[Game.F_WORKSHOP] = 0   # réincarnation (Game._reset_run) : les étages repartent de zéro, puis l'Atelier se vide
	Game.job_cancelled.emit()
	_check("banc : réincarnation, il s'en va (son dossier reviendra)", bench.dossier < 0 and not bench.ghost.visible
			and not counter._dossier_pending(101))
	Game.levels[Game.F_WORKSHOP] = 1

	# un clic sur lui le rappelle ; sans guichet automatique, il attend au guichet comme avant
	Game.souls_since_dossier = Game.DOSSIER_PITY
	counter._spawn()
	await _until(func() -> bool: return counter.state == Counter.State.STORY and counter.dossier_id == 101, 20.0)
	ok = await _until(func() -> bool: return bench.dossier == 101, Counter.STORY_ASIDE + 20.0)
	bench.ghost.pressed.emit()
	_check("banc : un clic sur lui le rappelle", ok and bench.called)
	ok = await _until(func() -> bool: return counter.dossier_id == 101 and counter.state == Counter.State.STORY, 90.0)
	_check("banc : rappelé, il repasse au guichet (après l'âme en cours)", ok)
	Game.equipment = {}
	Game.invalidate()
	await _wait(Counter.STORY_ASIDE + 15.0)
	_check("banc : sans guichet automatique, il reste au guichet", counter.state == Counter.State.STORY and counter.dossier_id == 101
			and bench.dossier < 0, "état=%d dossier=%d banc=%d" % [counter.state, counter.dossier_id, bench.dossier])
	Game.job_started.disconnect(fix)
	main.queue_free()
	await _wait(0.3)
	Engine.time_scale = 1.0


## Nombre de fois où `id` est tiré parmi 3 000 âmes de son émotion.
func _count(id: String, emo: int) -> int:
	SpiritView.forget_recent()
	var n := 0
	for k in 3000:
		if SpiritView.pick(emo, 7919 * k + 13) == id:
			n += 1
	return n
