extends Node
## Bonus revus des Dossiers Prioritaires (headless) : Arthur (« Restauré » dure 50 % de plus), Léo (le Rythme tient
## 20 s), Ines (l'âme donne d'emblée son indice précis), Mireille (Plante grasse ×2) ; chaque texte de bonus tient dans
## son cadre du Registre des dossiers. (Barnabé, Octave, Hugo, Rosa, Tobias et Mathis ont leur test : recyclage_test,
## bourse_test, nuit_test, formulaire_test, capsule_test, affinite_test.)
## Lancer : godot --headless --path . res://dev/dossiers_bonus_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _only(ids: Array) -> void:
	var done: Array[int] = []
	for id: int in ids:
		done.append(id)
	Game.dossiers_done = done
	Game.invalidate()


## Termine une réparation ordinaire et renvoie la durée de « Restauré ».
func _repair() -> float:
	Game.pn = BigNum.from_float(1000.0)
	Game.start_job(0, 4, 0, -1)
	Game.current_job["assembled"] = true
	Game.current_job["progress"] = 1.0
	Game._finish_repair()
	return Game.buff_left


func _serve_window() -> float:
	Game.combo = 0
	Game.combo_timer = 0.0
	Game.serve_soul({"emotion": 0, "extra": 1.0, "mistakes": 0, "item": -1})
	return Game.combo_timer


## Attend la prochaine âme posée au guichet.
func _await_soul(counter: Counter) -> bool:
	for i in 250:
		if counter.state == Counter.State.WAITING:
			return true
		await _wait(0.1)
	return false


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 5, 3, 0, 0, 0, 0, 0], "souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	await get_tree().process_frame
	SaveManager.set_process(false)

	# Arthur (100) : « Restauré » dure 50 % de plus, Catharsis comprise
	_check("sans Arthur : « Restauré » 20 s", is_equal_approx(_repair(), 20.0), "%.1f" % Game.buff_left)
	_only([100])
	_check("Arthur : 30 s", is_equal_approx(_repair(), 30.0), "%.1f" % Game.buff_left)
	Game.skills["catharsis"] = 1
	Game.invalidate()
	_check("Arthur et Catharsis : 45 s", is_equal_approx(_repair(), 45.0), "%.1f" % Game.buff_left)
	Game.skills.erase("catharsis")
	_only([])

	# Léo (104) : le Rythme tient 20 s au lieu de 15
	_check("sans Léo : le Rythme tient 15 s", is_equal_approx(_serve_window(), 15.0))
	_only([104])
	_check("Léo : 20 s", is_equal_approx(_serve_window(), 20.0), "%.1f" % Game.combo_timer)
	_only([])

	# Mireille (107) : la Plante grasse donne deux fois plus
	Game.equipment["plante"] = 3
	Game.invalidate()
	_check("Plante grasse 3 : Poussière ×1,3", is_equal_approx(Game.pn_mult(), 1.3), "%.3f" % Game.pn_mult())
	_only([107])
	_check("Mireille : ×1,6", is_equal_approx(Game.pn_mult(), 1.6), "%.3f" % Game.pn_mult())
	Game.equipment.erase("plante")
	Game.invalidate()
	_check("Mireille sans Plante : rien", is_equal_approx(Game.pn_mult(), 1.0))
	_only([])

	# Ines (105) : l'âme donne tout de suite son indice précis, sans faire payer l'insistance
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	_check("une âme au guichet", await _await_soul(counter))
	counter._on_spirit_pressed()
	_check("sans Ines : d'abord l'indice vague", counter.clue_level == 1)
	_only([105])
	counter.clue_level = 0
	var patience := counter.patience
	counter._on_spirit_pressed()
	_check("Ines : l'indice précis d'emblée", counter.clue_level == 2)
	_check("et sans perte de patience", counter.patience >= patience - 0.5, "%.1f → %.1f" % [patience, counter.patience])
	main.queue_free()
	await _wait(0.2)
	_only([])

	# les textes tiennent dans le cadre « BONUS OBTENU » du Registre des dossiers (texte à 20 px)
	var max_w := DossiersView.DETAIL_RECT.size.x - 224.0
	var long: Array[String] = []
	for d: Dictionary in DossiersData.DOSSIERS:
		var w := Ui.body.get_string_size(String(d["bonus_text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		if w > max_w:
			long.append("%s (%.0f px)" % [d["bonus_text"], w])
	_check("chaque bonus tient dans son cadre (%.0f px)" % max_w, long.is_empty(), ", ".join(long))

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
