extends Node
## Équipement du guichet revu (headless) : Moteur du tapis en 4 niveaux (vitesse +25 % et démarrage plus vif à chaque
## niveau), Cornet acoustique en 2 niveaux (indice seul après 3 s, puis 0,6 s), Bras de saisie qui a repris les Bras
## Mécaniques (45 % au niveau 1, 97 % au niveau 8), Plante grasse et Tasse fumante.
## Lancer : godot --headless --path . res://dev/equipement_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _equip(id: String, lvl: int) -> void:
	if lvl <= 0:
		Game.equipment.erase(id)
	else:
		Game.equipment[id] = lvl
	Game.invalidate()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 0, 0, 0, 0, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)

	# Moteur du tapis
	_check("Moteur : 4 niveaux", int(EquipmentData.by_id("moteur_vitesse")["max_level"]) == 4)
	var speeds: Array[float] = []
	var accels: Array[float] = []
	for n in 5:
		_equip("moteur_vitesse", n)
		speeds.append(Game.belt_max_speed())
		accels.append(Game.belt_accel_rate())
	_check("sans moteur : 60 px/s", is_equal_approx(speeds[0], 60.0))
	_check("niveau 4 : 146 px/s", absf(speeds[4] - 146.48) < 0.01, "%.2f" % speeds[4])
	var rising := true
	for n in 4:
		rising = rising and speeds[n + 1] > speeds[n] and accels[n + 1] > accels[n]
	_check("chaque niveau va plus vite et démarre plus vite", rising, "%s" % [accels])
	_check("démarrage : de 2 à 12", is_equal_approx(accels[0], 2.0) and is_equal_approx(accels[4], 12.0))
	_equip("moteur_vitesse", 0)

	# Cornet acoustique
	_check("Cornet : 2 niveaux", int(EquipmentData.by_id("oreille")["max_level"]) == 2)
	_check("sans cornet : jamais d'indice seul", Game.ear_delay() < 0.0)
	_equip("oreille", 1)
	_check("niveau 1 : après 3 s", is_equal_approx(Game.ear_delay(), 3.0))
	_equip("oreille", 2)
	_check("niveau 2 : presque aussitôt", is_equal_approx(Game.ear_delay(), 0.6))
	_equip("oreille", 0)

	# Bras de saisie
	_check("sans bras : rien", Game.arm_accuracy() == 0.0)
	var acc: Array[float] = []
	for n in range(1, 9):
		_equip("bras", n)
		acc.append(Game.arm_accuracy())
	_check("niveau 1 : 45 %", is_equal_approx(acc[0], 0.45), "%.3f" % acc[0])
	_check("niveau 8 : 97 %", is_equal_approx(acc[7], 0.97), "%.3f" % acc[7])
	var better := true
	for n in 7:
		better = better and acc[n + 1] > acc[n]
	_check("chaque niveau est plus fiable", better, "%s" % [acc])
	_equip("bras", 0)

	# Plante grasse et Tasse fumante
	_equip("plante", 3)
	_check("Plante grasse 3 : +30 % de Poussière", is_equal_approx(Game.pn_mult(), 1.3))
	_equip("plante", 0)
	Game._prod_frame = -1
	var p0 := Game.total_prod().to_float()
	_equip("mug", 4)
	Game._prod_frame = -1
	var p4 := Game.total_prod().to_float()
	_check("Tasse fumante 4 : production ×1,08^4", absf(p4 / p0 - pow(1.08, 4)) < 0.0001, "×%.4f" % (p4 / p0))
	_equip("mug", 0)

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
