extends Node
## Vérifie la composition du tapis : objet attendu présent une fois, intrus uniques, aucune marque qui le trahit,
## difficulté croissante, Tri Magnétique modéré (outil de dev, headless, sauvegarde isolée).

func _ready() -> void:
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
			print("âmes=%d tri=%d → objets sur le tapis: %.1f | intrus de même émotion: %.1f | vitesse %.0f px/s" % [souls, magnet, float(count_sum) / runs, float(similar_sum) / runs, Game.belt_speed()])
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
	print("PROBLÈMES: ", problems)
	get_tree().quit()
