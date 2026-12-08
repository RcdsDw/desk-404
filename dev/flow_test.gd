extends Node

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	var game: Node = Game
	save.set_process(false)
	Engine.time_scale = 6.0
	game.ee = BigNum.from_float(1.0e6)
	for i in 3:
		game.levels[i] = 2
	game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	await _wait(1.0)
	# force une âme de dossier brisée : indice, puis le bon objet sur le tapis
	game.dossiers_done = [] as Array[int]
	counter.dossier_id = 100
	counter.target_item = 100
	counter.is_broken = true
	counter.spirit_emotion = 1
	counter.state = Counter.State.WAITING
	counter.belt_items[0].item_id = 100
	counter.belt_items[0].visible = true
	counter._on_item_pressed(counter.belt_items[0])
	print("choix sans indice refusé: ", counter.state == Counter.State.WAITING, " | état=", counter.state)
	counter._on_spirit_pressed()
	print("indice 1: niveau=", counter.clue_level, " | texte: ", counter._clue_text)
	counter._on_spirit_pressed()
	print("double clic accidentel ignoré (moins de 500 ms): ", counter.clue_level == 1)
	counter._clue_ms = -100000   # une demi-seconde plus tard : le clic suivant compte
	counter._on_spirit_pressed()
	print("indice 2 (coûte de la patience): niveau=", counter.clue_level, " | wait=", snappedf(counter._wait_time, 0.1))
	var wrong := counter.belt_items[1]
	wrong.item_id = 3
	var before: float = counter._wait_time
	counter._on_item_pressed(wrong)
	print("mauvais objet: erreurs=", counter.mistakes, " | patience ajoutée=", snappedf(counter._wait_time - before, 0.1))
	counter._on_item_pressed(counter.belt_items[0])
	await _wait(1.3)
	print("job créé: ", game.has_job(), " état=", counter.state, " dossier=", game.current_job.get("dossier"))
	var frags: int = game.current_job["fragments"]
	for k in frags:
		game.job_piece_placed()
	print("assemblé: ", game.current_job["assembled"], " fragments=", frags)
	var ee0: BigNum = game.ee
	var pn0: float = game.pn.to_float()
	var t := 0.0
	while game.has_job() and t < 60.0:
		await _wait(0.5)
		t += 0.5
	print("réparation terminée (temps jeu ~", t * 6.0, "s) job=", game.has_job())
	print("dossier 100 restauré: ", game.dossier_done(100), " | PN ", pn0, " -> ", game.pn.to_float())
	print("bonus d'Arthur, « Restauré » plus long : buff_time_mult ", game.stat("buff_time_mult"), " (attendu 1.5) | buff ×", game.buff_mult_val)
	await _wait(3.0)
	print("âmes servies: ", game.souls_served, " | état compteur: ", counter.state)
	# prestige
	game.levels[7] = 1
	game.ee_run = BigNum.from_float(5.0e8)
	var prev: int = game.tk_preview()
	print("TK à gagner: ", prev, " (attendu floor(500^0.35)=8) | can: ", game.can_prestige())
	game.prestige()
	print("après prestige: tk=", game.tk, " ee=", game.ee.format(), " niveaux=", game.levels, " dossiers conservés=", game.dossiers_done)
	# prestige avec un objet à l'atelier : le travail est abandonné, le comptoir n'est pas bloqué
	game.levels[2] = 1
	game.start_job(0, 3, 0, -1)
	game.levels[7] = 1
	game.ee_run = BigNum.from_float(5.0e8)
	game.prestige()
	await _wait(0.5)
	print("prestige avec job: job vidé=", not game.has_job(), " | comptoir pas en réparation=", counter.state != 2," (état ", counter.state, ")")
	# PN : une réparation rapporte nettement plus qu'elle ne coûte
	var pj := {"fragments": 4, "dossier": -1}
	print("PN réparation (4 fragments): gain ", game.repair_pn_gain(pj).to_float(), " coût ", game.repair_pn_cost(pj).to_float(), " net ", game.repair_pn_net(pj).to_float())
	# compétence
	game.pn = BigNum.from_float(100.0)
	var sk := "scanner_aura"
	print("compétence dispo: ", game.skill_available(sk), " achat: ", game.buy_skill(sk), " reveal_chance=", game.stat("reveal_chance"))
	# sauvegarde aller-retour
	save.save_game()
	game.skills = {}
	game.tk = 0
	save.load_game()
	print("rechargé: tk=", game.tk, " skills=", game.skills, " dossiers=", game.dossiers_done)
	save.delete_save()
	get_tree().quit()
