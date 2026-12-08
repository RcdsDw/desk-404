extends Node
## Recyclage de Poussière et dossier de Barnabé (headless) : chaque intrus que le Tri Magnétique retire du tapis laisse
## 0,25 PN par niveau de Recyclage (× le multiplicateur de Poussière) ; rien sans la compétence ni sans intrus retiré ;
## le dossier de Barnabé fait retirer un intrus de plus, sans jamais laisser moins de deux intrus.
## Lancer : godot --headless --path . res://dev/recyclage_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)

	# 1) la règle
	var pn0 := Game.pn.to_float()
	Game.recycle_intruders(3)
	_check("sans Recyclage, rien", is_equal_approx(Game.pn.to_float(), pn0))
	Game.skills["recyclage_poussiere"] = 2
	Game.invalidate()
	var got := Game.recycle_intruders(3).to_float()
	_check("Recyclage 2 : 3 intrus = 1,5 PN", is_equal_approx(got, 1.5) and is_equal_approx(Game.pn.to_float(), pn0 + 1.5), "%.2f" % got)
	_check("aucun intrus retiré, rien", Game.recycle_intruders(0).is_zero())
	Game.equipment["plante"] = 2
	Game.invalidate()
	got = Game.recycle_intruders(2).to_float()
	_check("la Plante grasse compte aussi (×1,2)", is_equal_approx(got, 2 * 0.5 * 1.2), "%.2f" % got)
	Game.equipment.erase("plante")
	Game.invalidate()

	# 2) le dossier de Barnabé (102) : un intrus de plus, deux au moins restent
	var base5 := Game.magnet_removal(5)
	var base11 := Game.magnet_removal(11)
	Game.dossiers_done = [102] as Array[int]
	Game.invalidate()
	_check("Barnabé : un intrus de plus (5 intrus)", Game.magnet_removal(5) == base5 + 1, "%d → %d" % [base5, Game.magnet_removal(5)])
	_check("Barnabé : un intrus de plus (11 intrus)", Game.magnet_removal(11) == base11 + 1)
	_check("toujours au moins deux intrus sur le tapis", Game.magnet_removal(3) <= 1 and Game.magnet_removal(2) == 0)
	Game.levels[Game.F_SORT] = 0
	_check("sans Tri Magnétique, Barnabé ne retire rien", Game.magnet_removal(11) == 0)
	Game.levels[Game.F_SORT] = 5
	Game.dossiers_done = [] as Array[int]
	Game.invalidate()

	# 3) au guichet : un tapis composé pour une âme laisse sa Poussière
	Game.souls_served = 12
	Game.ee_lifetime = BigNum.from_float(50.0)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	var counter: Counter = main._counter
	counter.target_item = 4
	counter.spirit_emotion = int(ItemsData.ITEMS[4]["emotion"])
	var removed := mini(Game.magnet_removal(Game.belt_count() - 1), 4)
	pn0 = Game.pn.to_float()
	counter._build_belt(false)
	var gain := Game.pn.to_float() - pn0
	_check("le tapis d'une âme : %d intrus retiré(s), sa Poussière" % removed, removed >= 1 and is_equal_approx(gain, removed * 0.5),
			"+%.2f PN" % gain)
	pn0 = Game.pn.to_float()
	counter._build_belt(true)
	_check("un tapis sans âme (sans objet attendu) ne rapporte rien", is_equal_approx(Game.pn.to_float(), pn0))
	main.queue_free()
	await _wait(0.2)

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
