extends Node
## Test headless de la chaîne narrative et de la méta-progression (outil de dev, aucune fenêtre).

var _main: Node
var _ending_finished: bool = false


func _click(node: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	node._gui_input(ev)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Engine.time_scale = 8.0
	SaveManager.set_process(false)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(0.5)

	# --- état avancé
	Game.ee = BigNum.from_float(1.0e9)
	for i in 8:
		Game.levels[i] = 3
	var all_ids: Array[int] = []
	for d: Dictionary in DossiersData.DOSSIERS:
		all_ids.append(int(d["id"]))
	Game.dossiers_done = all_ids
	Game.invalidate()
	print("coffre ouvrable: ", Game.can_open_vault())

	# --- notes de service
	var seen_before := Game.memos_seen.size()
	Game.fire("souls_10")
	Game.fire("floor_3")
	await _wait(0.5)
	print("notes reçues: ", Game.memos_seen.size() - seen_before, " | événements: ", Game.events_fired.size())

	# --- fiche d'âme (ordinaire et dossier)
	var counter: Counter = _main._counter
	counter._make_lore(false)
	print("fiche: ", counter.lore.get("name"), " | ", counter.lore.get("job"), " | ", counter.lore.get("death"))
	for k in 5:
		var l := SoulsLore.generate(randi() % 4, randi() % 8, randi())
		for key in ["name", "age", "job", "death", "last_words", "item_line", "broken_line", "serve_line"]:
			assert(l.has(key), "clé manquante " + key)
	counter.card.served()
	await _wait(1.0)

	# --- tous les écrans se dessinent sans erreur
	for key: String in _main._overlays.keys():
		_main._open(key)
		await _wait(0.4)
	_main._overlays["Registre"].hide_now()

	# --- révélation : on clique jusqu'au choix
	_main._start_ending("scenes")
	var ending: EndingView = _main.get_child(_main.get_child_count() - 1)
	ending.finished.connect(func() -> void: _ending_finished = true)
	var guard := 0
	while ending._state != EndingView.S.CHOICE and guard < 400:
		await _wait(0.25)
		_click(ending, Vector2(640, 400))
		guard += 1
	print("arrivé au choix après ", guard, " clics, état=", ending._state)
	await _wait(1.0)
	_click(ending, Vector2(640, 400))   # termine la saisie du prompt
	await _wait(0.3)
	_click(ending, EndingView.DIRECTOR_RECT.get_center())
	await _wait(0.3)
	print("choix: ", Game.ending, " | état=", ending._state)
	guard = 0
	while not _ending_finished and guard < 300:
		await _wait(0.25)
		if is_instance_valid(ending):
			_click(ending, Vector2(640, 400))
		guard += 1
	print("épilogue terminé: ", _ending_finished, " après ", guard, " clics")
	await _wait(1.5)

	# --- Cycles cosmiques
	Game.tk_cycle = 85
	Game.tk = 85
	print("director: ", Game.director_mode(), " | SE à gagner: ", Game.cosmic_preview(), " (attendu 2)")
	var gained := Game.cosmic()
	print("cycle: +", gained, " SE | se=", Game.se, " tk=", Game.tk, " niveaux=", Game.levels)
	print("règle: ", Game.buy_rule("poussiere_abondante"), " | pn_gain_mult=", Game.stat("pn_gain_mult"), " | se=", Game.se)
	Game.rules["fonds_de_commerce"] = 2
	Game.prestige_count = 0
	Game.levels[7] = 1
	Game.ee_run = BigNum.from_float(5.0e8)
	Game.prestige()
	print("prestige avec fonds de commerce: ", Game.levels)

	# --- sauvegarde / rechargement
	SaveManager.save_game()
	var snap := {"se": Game.se, "ending": Game.ending, "memos": Game.memos_seen.size(), "events": Game.events_fired.size()}
	Game.from_dict({})
	SaveManager.load_game()
	print("rechargé: se=", Game.se, " ending=", Game.ending, " memos=", Game.memos_seen.size(), " events=", Game.events_fired.size(), " | attendu ", snap)
	SaveManager.delete_save()
	get_tree().quit()
