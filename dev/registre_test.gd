extends Node
## Registre des Objets Rendus (headless) : chaque objet différent rendu une fois est noté (sans doublon), le Registre
## donne +0,5 % de production par objet noté, la liste est sauvegardée, et une sauvegarde d'avant (sans ce champ) se
## charge avec une liste vide. Au guichet, l'objet de l'âme servie est noté.
## Lancer : godot --headless --path . res://dev/registre_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _serve(item: int) -> void:
	Game.serve_soul({"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": item})


func _prod() -> float:
	Game._prod_frame = -1
	return Game.total_prod().to_float()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [20, 10, 0, 0, 0, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)

	# 1) la liste des objets rendus
	_check("partie neuve : rien de rendu", Game.returned_items.is_empty())
	_serve(5)
	_serve(5)
	_serve(17)
	_serve(-1)   # âme servie sans objet connu (ne devrait pas arriver) : rien n'est noté
	_check("deux objets différents notés, sans doublon", Game.returned_items == ([5, 17] as Array[int]), "%s" % [Game.returned_items])

	# 2) le Registre : +0,5 % de production par objet noté
	var base := _prod()
	Game.skills["registre_objets"] = 1
	Game.invalidate()
	var with := _prod()
	_check("Registre : +1 % pour deux objets", absf(with / base - 1.01) < 0.0001, "×%.4f" % (with / base))
	for i in 40:
		_serve(20 + i)
	_check("Registre : +21 % pour 42 objets", absf(_prod() / base - 1.21) < 0.0001, "×%.4f" % (_prod() / base))
	var cached := Game.total_prod().to_float()
	_serve(99)
	_check("la production se recalcule dès qu'un objet nouveau est rendu (même image)", Game.total_prod().to_float() > cached)

	# 3) sauvegarde
	var d := Game.to_dict()
	_check("la liste est sauvegardée (43 objets)", d.has("returned_items") and (d["returned_items"] as Array).size() == 43,
			"%d" % (d.get("returned_items", []) as Array).size())
	var json: Dictionary = JSON.parse_string(JSON.stringify(d))
	Game.from_dict(json)
	_check("et relue (entiers, même ordre)", Game.returned_items.size() == 43 and Game.returned_items[0] == 5
			and typeof(Game.returned_items[1]) == TYPE_INT)
	var old := Game.to_dict()
	old.erase("returned_items")
	Game.from_dict(old)
	_check("une sauvegarde d'avant (sans le champ) se charge avec une liste vide", Game.returned_items.is_empty())
	Game.from_dict({"returned_items": [3, 3, 8]})
	_check("un doublon dans la sauvegarde est ignoré", Game.returned_items == ([3, 8] as Array[int]))

	# 4) au guichet : l'objet de l'âme servie est noté
	Game.from_dict({"souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	for i in 250:
		if counter.state == Counter.State.WAITING:
			break
		await _wait(0.1)
	counter._give_clue(1)
	var target := counter.target_item
	for i in counter._belt_n:
		var v: ItemView = counter.belt_items[i]
		if v.item_id == target:
			counter.is_broken = false
			counter._on_item_pressed(v)
			break
	_check("au guichet, l'objet rendu est noté", Game.returned_items.has(target), "objet %d, liste %s" % [target, Game.returned_items])
	main.queue_free()
	await _wait(0.2)

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
