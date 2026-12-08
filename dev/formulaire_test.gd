extends Node
## Formulaire de réclamation et dossier de Rosa (headless) : sans eux, un mauvais objet coûte de la patience, une erreur
## sur la récompense et fait tomber le Rythme ; avec le Formulaire, la première erreur de chaque âme est classée sans
## suite (rien de tout cela), les suivantes comptent ; avec le dossier de Rosa, une erreur ne fait plus tomber le Rythme.
## Lancer : godot --headless --path . res://dev/formulaire_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Attend qu'une âme soit au guichet, puis lui fait donner son indice.
func _await_soul(counter: Counter) -> bool:
	for i in 250:
		if counter.state == Counter.State.WAITING:
			counter._give_clue(1)
			return true
		await _wait(0.1)
	return false


## Un objet du tapis qui n'est pas celui de l'âme (et pas encore cliqué).
func _wrong(counter: Counter, skip: Array) -> ItemView:
	for i in counter._belt_n:
		var v: ItemView = counter.belt_items[i]
		if v.item_id != counter.target_item and not skip.has(v):
			return v
	return null


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	await get_tree().process_frame
	SaveManager.set_process(false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	var counter: Counter = main._counter
	_check("une âme arrive au guichet", await _await_soul(counter))
	var used: Array = []

	# 1) sans Formulaire : l'erreur compte
	Game.combo = 3
	Game.combo_timer = 10.0
	var w1 := _wrong(counter, used)
	used.append(w1)
	var wait0 := counter._wait_time
	counter._on_item_pressed(w1)
	_check("sans Formulaire : une erreur comptée", counter.mistakes == 1, "%d" % counter.mistakes)
	_check("sans Formulaire : la patience baisse", counter._wait_time - wait0 >= Counter.PATIENCE_TIME * Counter.WRONG_PENALTY - 0.01)
	_check("sans Formulaire : le Rythme tombe", Game.combo == 0)
	_check("l'erreur est notée au total de la partie", Game.mistakes_total == 1)

	# 2) le Formulaire : la première erreur de l'âme est classée sans suite (ici, la première depuis l'achat)
	Game.equipment["formulaire"] = 1
	Game.invalidate()
	_check("le Formulaire donne forgive_first", Game.stat("forgive_first") >= 1.0)
	Game.combo = 3
	Game.combo_timer = 10.0
	var w2 := _wrong(counter, used)
	used.append(w2)
	wait0 = counter._wait_time
	counter._on_item_pressed(w2)
	_check("Formulaire : l'erreur suivante est classée sans suite (pas d'erreur de plus)", counter.mistakes == 1, "%d" % counter.mistakes)
	_check("Formulaire : patience intacte", is_equal_approx(counter._wait_time, wait0))
	_check("Formulaire : Rythme intact", Game.combo == 3)
	_check("Formulaire : l'erreur reste au total de la partie", Game.mistakes_total == 2)
	var w3 := _wrong(counter, used)
	used.append(w3)
	counter._on_item_pressed(w3)
	_check("Formulaire : une seule par âme, la suivante compte", counter.mistakes == 2 and Game.combo == 0)

	# 3) dossier de Rosa (108) : une erreur ne fait plus tomber le Rythme, mais elle compte
	Game.dossiers_done = [108] as Array[int]
	Game.invalidate()
	Game.combo = 4
	Game.combo_timer = 10.0
	var w4 := _wrong(counter, used)
	used.append(w4)
	counter._on_item_pressed(w4)
	_check("Rosa : l'erreur compte", counter.mistakes == 3)
	_check("Rosa : le Rythme tient", Game.combo == 4)
	Game.dossiers_done = [] as Array[int]
	Game.invalidate()

	# 4) l'âme suivante a droit à son propre Formulaire
	for i in counter._belt_n:
		var v: ItemView = counter.belt_items[i]
		if v.item_id == counter.target_item:
			counter.is_broken = false
			counter._on_item_pressed(v)
			break
	_check("l'âme est servie", counter.state == Counter.State.LEAVING)
	_check("âme suivante au guichet", await _await_soul(counter))
	_check("le Formulaire est neuf pour elle", not counter._forgiven and counter.mistakes == 0)
	var w5 := _wrong(counter, [])
	Game.combo = 2
	Game.combo_timer = 10.0
	counter._on_item_pressed(w5)
	_check("sa première erreur est classée sans suite", counter.mistakes == 0 and Game.combo == 2 and counter._forgiven)

	main.queue_free()
	await _wait(0.2)
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
