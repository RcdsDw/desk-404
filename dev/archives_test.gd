extends Node
## Salle des Archives (headless) : +4 % de production par Dossier Prioritaire restauré, un peu plus à chaque niveau de
## l'étage ; rien sans l'étage ; plus aucun bonus lié au temps sans dépense (acheter ne fait rien perdre).
## Lancer : godot --headless --path . res://dev/archives_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _prod() -> float:
	Game._prod_frame = -1
	return Game.total_prod().to_float()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [30, 20, 10, 5, 0, 0, 0, 0], "dossiers_done": [100, 101, 102, 103, 104]})
	await get_tree().process_frame
	SaveManager.set_process(false)

	_check("sans l'étage Archives, aucun bonus", Game.archives_bonus() == 0.0)
	var no_arch := _prod()
	Game.levels[Game.F_ARCHIVES] = 1
	Game.invalidate()
	_check("Archives niveau 1, 5 dossiers : +20 %", is_equal_approx(Game.archives_bonus(), 0.20), "%.4f" % Game.archives_bonus())
	var floor4 := FloorsData.FLOORS[Game.F_ARCHIVES]
	var own := float(floor4["base_prod"]) * Game.extra_mult()
	_check("la production totale porte le bonus", absf(_prod() - (no_arch * 1.2 + own)) < _prod() * 0.0001,
			"%.1f pour %.1f" % [_prod(), no_arch * 1.2 + own])
	Game.levels[Game.F_ARCHIVES] = 11
	Game.invalidate()
	_check("Archives niveau 11 : +4,4 % par dossier", is_equal_approx(Game.archives_bonus(), 5 * 0.044), "%.4f" % Game.archives_bonus())
	Game.dossiers_done = [] as Array[int]
	Game.invalidate()
	_check("sans dossier restauré, rien", Game.archives_bonus() == 0.0)
	Game.dossiers_done = [100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114] as Array[int]
	Game.invalidate()
	_check("les 15 dossiers au niveau 11 : +66 %", is_equal_approx(Game.archives_bonus(), 15 * 0.044))
	# acheter ne fait plus rien perdre (l'ancien bonus des intérêts composés retombait à chaque dépense)
	var before := Game.archives_bonus()
	Game.ee = BigNum.from_float(1.0e12)
	Game.buy(0, 1)
	_check("une dépense ne change pas le bonus", is_equal_approx(Game.archives_bonus(), before))
	_check("la bulle de l'étage le dit (bonus)", "+4 % de production par Dossier restauré" in (floor4.get("bonus", []) as Array), str(floor4.get("bonus", [])))

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
