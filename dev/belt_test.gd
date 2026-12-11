extends Node
## Vérifie la composition du tapis : objet attendu présent une fois, intrus uniques, aucune marque qui le trahit,
## difficulté croissante, Tri Magnétique modéré (outil de dev, headless, sauvegarde isolée).


## Tient (ou relâche) le bouton du tapis comme un joueur : la touche Espace, lue par `Counter._is_holding()`.
## (`_hold_mouse` seul ne tient pas en headless : le comptoir le relâche dès que la souris n'est pas réellement enfoncée.)
func _hold(on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = on
	Input.parse_input_event(ev)


func _ready() -> void:
	Engine.time_scale = 3.0
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.3).timeout
	var counter: Counter = main._counter
	var problems := 0
	for souls in [0, 120, 400]:
		for magnet in [0, 3, 9]:
			Game.souls_served = souls
			Game.levels[Game.F_SORT] = magnet
			var count_sum := 0
			var similar_sum := 0
			var runs := 120
			for r in runs:
				counter.target_item = randi() % 28
				counter.spirit_emotion = ItemsData.ITEMS[counter.target_item]["emotion"]
				counter.is_broken = r % 2 == 0
				counter.dossier_id = -1
				counter._build_belt(false)
				var ids := {}
				var targets := 0
				var sim := 0
				for i in counter._belt_n:
					var v := counter.belt_items[i]
					if ids.has(v.item_id):
						problems += 1
					ids[v.item_id] = true
					if v.item_id == counter.target_item:
						targets += 1
					elif ItemsData.ITEMS[v.item_id]["emotion"] == counter.spirit_emotion:
						sim += 1
					if v.broken or v.get("special") == true or v.dim:
						problems += 1   # AUCUNE fuite : rien ne distingue l'objet attendu
				if targets != 1:
					problems += 1
				count_sum += counter._belt_n
				similar_sum += sim
			print("âmes=%d tri=%d → objets sur le tapis: %.1f | intrus de même émotion: %.1f | vitesse %.0f px/s" % [souls, magnet, float(count_sum) / runs, float(similar_sum) / runs, Game.belt_max_speed()])
	# objet de dossier : il doit aussi se fondre dans le tapis
	counter.target_item = 103
	counter.spirit_emotion = 2
	counter.dossier_id = 103
	counter.is_broken = true
	counter._build_belt(false)
	var found := false
	for i in counter._belt_n:
		var v := counter.belt_items[i]
		if v.item_id == 103:
			found = true
			if v.broken or v.get("special") == true:
				problems += 1
	print("objet de dossier présent et sans marque: ", found)
	# --- objets confondables : liste cohérente, et jamais ensemble sur le tapis
	var bad_pairs := 0
	for a in ItemsData.CONFUSABLE:
		for b in ItemsData.CONFUSABLE[a]:
			if not (a in ItemsData.CONFUSABLE.get(b, [])):
				bad_pairs += 1   # la liste doit être symétrique
	var targets_to_check: Array = range(ItemsData.ITEMS.size())
	targets_to_check.append_array(range(100, 115))
	var clash := 0
	Game.souls_served = 400
	Game.levels[Game.F_SORT] = 0
	for tid in targets_to_check:
		var emo := 0
		if tid < ItemsData.ITEMS.size():
			emo = int(ItemsData.ITEMS[tid]["emotion"])
		for r in 30:
			counter.target_item = tid
			counter.spirit_emotion = emo
			counter.dossier_id = tid if tid >= 100 else -1
			counter.is_broken = false
			counter._build_belt(false)
			for i in counter._belt_n:
				if ItemsData.confusable(tid, counter.belt_items[i].item_id):
					clash += 1
	print("confusables : paires asymétriques=%d | objets confondables côte à côte sur le tapis=%d" % [bad_pairs, clash])
	problems += bad_pairs + clash
	counter.dossier_id = -1
	# --- tapis à maintenir, moteur automatique, oreille et bras
	Game.equipment = {}
	Game.invalidate()
	counter.target_item = 6
	counter.spirit_emotion = 3
	counter.dossier_id = -1
	counter.is_broken = false
	counter._build_belt(false)
	counter.state = Counter.State.WAITING
	counter.clue_level = 2
	counter._clue_text = "indice"
	counter._wait_time = 0.0
	_hold(false)
	var x0: float = counter._belt_x[0]
	await get_tree().create_timer(0.5).timeout
	print("tapis immobile sans bouton: ", is_equal_approx(counter._belt_x[0], x0), " (vitesse ", snappedf(counter._belt_v, 0.1), ")")
	_hold(true)
	await get_tree().create_timer(0.8).timeout
	print("tapis qui avance en tenant le bouton: ", counter._belt_x[0] != x0, " | vitesse ", snappedf(counter._belt_v, 1.0), " px/s (max ", Game.belt_max_speed(), ")")
	if counter._belt_x[0] == x0:
		problems += 1
	_hold(false)
	await get_tree().create_timer(2.5).timeout
	print("arrêt après relâchement: vitesse ", snappedf(counter._belt_v, 0.1))
	# achats d'équipement
	Game.ee = BigNum.from_float(1.0e6)
	print("achat moteur_vitesse: ", Game.buy_equip("moteur_vitesse"), " | vitesse max ", Game.belt_max_speed(), " (attendu 75) | coût suivant ", Game.equip_cost("moteur_vitesse").format())
	Game.equipment["moteur_auto"] = 2
	Game.equipment["oreille"] = 2
	Game.equipment["bras"] = 8
	Game.invalidate()
	var v0: float = counter._belt_x[0]
	await get_tree().create_timer(1.0).timeout
	print("moteur auto 40 % sans rien tenir: avance=", counter._belt_x[0] != v0, " | vitesse ", snappedf(counter._belt_v, 1.0), " (visée ", snappedf(Game.belt_max_speed() * 0.4, 1.0), ") | fiabilité du bras ", snappedf(Game.arm_accuracy(), 0.01))
	# oreille : l'âme est écoutée toute seule
	counter.clue_level = 0
	counter._ear_t = 0.0
	await get_tree().create_timer(1.2).timeout
	print("oreille niveau 2: indice donné tout seul → niveau ", counter.clue_level)
	# bras : l'objet attendu passe devant le bras et est attrapé
	Game.equipment["bras"] = 8
	# (la pince a pu servir l'âme pendant l'écoute : son départ en cours ferait entrer la suivante pendant la boucle, sans
	# nouveau service ; on attend la suivante. L'âme servie part une fois son dernier mot dit, depuis le 11 déc. 2026)
	var settle := 0.0
	while counter.state != Counter.State.WAITING and settle < 10.0:
		await get_tree().process_frame
		settle += get_process_delta_time()
	counter.state = Counter.State.WAITING
	counter.clue_level = 2
	var served_before := Game.souls_served
	var target_view: ItemView = null
	for v in counter.belt_items:
		if v.visible and v.item_id == counter.target_item:
			target_view = v
	for t in 40:
		_hold(true)
		counter._arm_tried = false
		await get_tree().create_timer(0.5).timeout
		if counter.state != Counter.State.WAITING:
			break
	print("bras: objet attrapé et âme servie: ", Game.souls_served > served_before or counter.state == Counter.State.LEAVING, " | état ", counter.state)
	if not (Game.souls_served > served_before or counter.state == Counter.State.LEAVING):
		problems += 1
	_hold(false)
	print("PROBLÈMES: ", problems)
	get_tree().quit()
