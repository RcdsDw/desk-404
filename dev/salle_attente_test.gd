extends Node
## Salle d'attente (Bureau des Rêves Oubliés, headless) : 2 âmes attendent, +1 par niveau de la compétence Salle
## d'Attente ; le joueur choisit qui appeler (Counter.call_waiting), sans choix la première passe ; un Dossier
## Prioritaire passe toujours en premier. Sans le Bureau des Rêves, pas de salle d'attente : le guichet tourne comme avant.
## L'interface de la salle d'attente n'existe pas encore : sans choix, le jeu se comporte comme avant.
## Lancer : godot --headless --path . res://dev/salle_attente_test.tscn

var _fails: int = 0
var _changed: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _soul(emotion: int, dossier: int = -1) -> Dictionary:
	return {"emotion": emotion, "dossier": dossier, "perso": "", "seed": 1}


func _emotions() -> Array:
	var out: Array = []
	for w: Dictionary in Game.waiting_souls():
		out.append(int(w["emotion"]))
	return out


## Attend la prochaine âme posée au guichet.
func _await_soul(counter: Counter) -> bool:
	for i in 250:
		if counter.state == Counter.State.WAITING:
			return true
		await _wait(0.1)
	return false


## Sert l'âme au guichet (le bon objet), sans casse.
func _serve_current(counter: Counter) -> void:
	counter._give_clue(1)
	for i in counter._belt_n:
		var v: ItemView = counter.belt_items[i]
		if v.item_id == counter.target_item:
			counter.is_broken = false
			counter._on_item_pressed(v)
			return


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.waiting_changed.connect(func() -> void: _changed += 1)

	# 1) les places
	_check("sans le Bureau des Rêves, pas de salle d'attente", Game.waiting_capacity() == 0)
	Game.levels[Game.F_MARKET] = 1
	_check("Bureau des Rêves : 2 âmes", Game.waiting_capacity() == 2)
	Game.skills["salle_attente"] = 2
	Game.invalidate()
	_check("Salle d'Attente 2 : 4 âmes", Game.waiting_capacity() == 4)
	Game.skills.erase("salle_attente")
	Game.invalidate()

	# 2) qui passe
	_changed = 0
	Game.waiting_add(_soul(0))
	Game.waiting_add(_soul(1))
	Game.waiting_add(_soul(2))
	_check("chaque changement est signalé", _changed == 3)
	_check("sans choix, la première passe", int(Game.waiting_take()["emotion"]) == 0 and _emotions() == [1, 2])
	_check("choisir une âme qui n'existe pas : refusé", not Game.waiting_choose(5) and not Game.waiting_choose(-1))
	_check("on choisit la deuxième", Game.waiting_choose(1))
	var view := Game.waiting_souls()
	_check("la liste montre le choix", not bool(view[0]["chosen"]) and bool(view[1]["chosen"]))
	view[0]["emotion"] = 3
	_check("la liste est une copie (la modifier ne change rien)", _emotions() == [1, 2])
	_check("l'âme choisie passe", int(Game.waiting_take()["emotion"]) == 2)
	_check("puis le choix est oublié : la première passe", int(Game.waiting_take()["emotion"]) == 1 and Game.waiting.is_empty())
	Game.waiting_add(_soul(0))
	Game.waiting_add(_soul(1))
	Game.waiting_choose(1)
	Game.waiting_add(_soul(3, 105))
	_check("un Dossier Prioritaire se range devant", int(Game.waiting_souls()[0]["dossier"]) == 105)
	_check("et passe avant l'âme choisie", int(Game.waiting_take()["dossier"]) == 105)
	_check("l'âme choisie passe ensuite", int(Game.waiting_take()["emotion"]) == 1)
	_check("puis la dernière", int(Game.waiting_take()["emotion"]) == 0)
	_check("salle vide : personne", Game.waiting_take().is_empty())
	Game.waiting_add(_soul(0))
	Game.from_dict({})
	_check("une partie chargée ne garde personne en attente", Game.waiting.is_empty() and Game.waiting_pick == -1)

	# 3) au guichet
	# (sans Atelier : ni objet brisé ni Dossier Prioritaire, l'ordre des âmes ne dépend que de la salle d'attente)
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 1, 0, 0], "souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	_check("une âme au guichet", await _await_soul(counter))
	_check("la salle d'attente se remplit (2 âmes)", Game.waiting.size() == 2, "%d" % Game.waiting.size())
	var first: Dictionary = Game.waiting_souls()[0]
	_serve_current(counter)
	_check("âme suivante au guichet", await _await_soul(counter))
	_check("sans choix, c'est la première de la salle qui vient", counter.spirit_emotion == int(first["emotion"])
			and counter.spirit.character_id == String(first["perso"]), "%d/%s pour %d/%s" % [counter.spirit_emotion,
			counter.spirit.character_id, int(first["emotion"]), String(first["perso"])])
	_check("la salle est de nouveau pleine", Game.waiting.size() == 2)
	var second: Dictionary = Game.waiting_souls()[1]
	var stays: Dictionary = Game.waiting_souls()[0]
	_check("on appelle la deuxième", counter.call_waiting(1))
	_serve_current(counter)
	_check("âme suivante au guichet", await _await_soul(counter))
	_check("c'est l'âme choisie qui vient", counter.spirit_emotion == int(second["emotion"])
			and counter.spirit.character_id == String(second["perso"]))
	_check("l'autre attend toujours, en tête", int(Game.waiting_souls()[0]["uid"]) == int(stays["uid"]))
	var personas := {}
	personas[counter.spirit.character_id] = true
	for w: Dictionary in Game.waiting_souls():
		personas[String(w["perso"])] = true
	_check("trois âmes différentes (guichet et salle)", personas.size() == 3)
	main.queue_free()
	await _wait(0.2)

	# 4) sans le Bureau des Rêves : comme avant
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 0, 0, 0], "souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	counter = main._counter
	_check("une âme au guichet", await _await_soul(counter))
	_serve_current(counter)
	_check("puis une autre", await _await_soul(counter))
	_check("sans Bureau des Rêves, personne n'attend", Game.waiting.is_empty())
	_check("appeler une âme en attente : refusé", not counter.call_waiting(0))
	main.queue_free()
	await _wait(0.2)

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
