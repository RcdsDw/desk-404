extends Node

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _ready() -> void:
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
	# force une âme de dossier brisée
	game.dossiers_done = [] as Array[int]
	counter.dossier_id = 100
	counter.target_item = 100
	counter.is_broken = true
	counter.spirit_emotion = 1
	counter.state = Counter.State.WAITING
	for v in counter.belt_items:
		v.item_id = 100
		v.broken = true
		break
	counter.belt_items[0].item_id = 100
	counter._on_spirit_pressed()
	print("révélé: ", counter.revealed)
	counter._on_item_pressed(counter.belt_items[0])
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
	print("bonus prod_mult: ", game.stat("prod_mult"), " (attendu 1.15) | buff ×", game.buff_mult_val)
	await _wait(3.0)
	print("âmes servies: ", game.souls_served, " | état compteur: ", counter.state)
	# prestige
	game.levels[7] = 1
	game.ee_run = BigNum.from_float(5.0e8)
	var prev: int = game.tk_preview()
	print("TK à gagner: ", prev, " (attendu floor(500^0.35)=8) | can: ", game.can_prestige())
	game.prestige()
	print("après prestige: tk=", game.tk, " ee=", game.ee.format(), " niveaux=", game.levels, " dossiers conservés=", game.dossiers_done)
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
