extends Node
## Affinité (Service des Amours Manquées, headless) : elle continue avec une âme de la même famille (Joie ou Espoir,
## Regret ou Fierté), la même émotion comprise, et retombe sur l'autre famille ; chaque cran ajoute 50 % à la récompense
## (75 % avec le dossier de Mathis) ; plafond de l'étage, +1 par niveau d'Âmes Sœurs. Rien sans l'étage.
## Lancer : godot --headless --path . res://dev/affinite_test.tscn

const JOIE := 0
const REGRET := 1
const FIERTE := 2
const ESPOIR := 3

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _serve(emotion: int) -> float:
	Game.combo = 0
	Game.combo_timer = 0.0
	# servie par le bras : la prime de la main ne suit pas l'Affinité (9 déc. 2026), la récompense de l'âme, si
	return Game.serve_soul({"emotion": emotion, "impatient": false, "extra": 1.0, "mistakes": 0, "item": -1, "by_arm": true}).to_float()


func _chain_after(seq: Array) -> Array:
	var out: Array = []
	Game.chain = 0
	Game.last_emotion = -1
	for e: int in seq:
		_serve(e)
		out.append(Game.chain)
	return out


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 0, 0, 0, 0, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)

	_check("familles : Joie et Espoir ensemble, Regret et Fierté ensemble",
			Game.family_of(JOIE) == Game.family_of(ESPOIR) and Game.family_of(REGRET) == Game.family_of(FIERTE)
			and Game.family_of(JOIE) != Game.family_of(REGRET))
	_check("sans l'étage Amours, pas d'Affinité", _chain_after([JOIE, ESPOIR, JOIE]) == [0, 0, 0])
	Game.levels[Game.F_LOVE] = 1
	Game.invalidate()
	_check("plafond de l'étage au niveau 1 : 2 crans", Game.chain_cap() == 2)
	_check("Joie, Espoir, Joie : la chaîne monte jusqu'au plafond", _chain_after([JOIE, ESPOIR, JOIE]) == [0, 1, 2], "%s" % [_chain_after([JOIE, ESPOIR, JOIE])])
	_check("la même émotion deux fois continue aussi", _chain_after([REGRET, REGRET]) == [0, 1])
	_check("Regret puis Fierté continue, puis Joie la fait retomber", _chain_after([REGRET, FIERTE, JOIE]) == [0, 1, 0])
	Game.skills["ames_soeurs"] = 2
	Game.invalidate()
	_check("Âmes Sœurs 2 : plafond 4", Game.chain_cap() == 4)
	_check("et la chaîne y monte", _chain_after([JOIE, ESPOIR, JOIE, ESPOIR, JOIE, JOIE]) == [0, 1, 2, 3, 4, 4])
	Game.levels[Game.F_LOVE] = 40
	Game.invalidate()
	_check("plafond de l'étage : 8 au plus, + Âmes Sœurs", Game.chain_cap() == 10)
	Game.levels[Game.F_LOVE] = 1
	Game.skills.erase("ames_soeurs")
	Game.invalidate()

	# ce que rapporte un cran
	_check("un cran ajoute 50 %", is_equal_approx(Game.chain_mult(1), 1.5) and is_equal_approx(Game.chain_mult(2), 2.0))
	Game.chain = 0
	Game.last_emotion = -1
	var r0 := _serve(JOIE)
	var r1 := _serve(ESPOIR)
	_check("la récompense suit (×1,5 au premier cran)", absf(r1 / r0 - 1.5) < 0.001, "×%.3f" % (r1 / r0))
	Game.dossiers_done = [113] as Array[int]
	Game.invalidate()
	_check("dossier de Mathis : 75 % par cran", is_equal_approx(Game.chain_mult(2), 2.5))
	Game.chain = 0
	Game.last_emotion = -1
	r0 = _serve(JOIE)
	r1 = _serve(ESPOIR)
	_check("et la récompense suit (×1,75)", absf(r1 / r0 - 1.75) < 0.001, "×%.3f" % (r1 / r0))
	_check("le texte de l'étage Amours parle de famille", "même famille" in str(FloorsData.FLOORS[Game.F_LOVE]["desc"]))

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
