extends Node
## La nuit (headless) : elle se lit sur le cycle du décor (moment « nuit » de Background) ; Heures Supplémentaires fait
## produire les étages 20 % de plus par niveau la nuit seulement ; le dossier d'Hugo paie 25 % de plus la nuit les âmes
## servies à la main, pas celles que le bras attrape.
## Lancer : godot --headless --path . res://dev/nuit_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


## Récompense d'une âme ordinaire servie maintenant (Rythme remis à zéro : il ne fausse pas la comparaison).
func _serve(by_arm: bool) -> float:
	Game.combo = 0
	Game.combo_timer = 0.0
	Game._prod_frame = -1
	return Game.serve_soul({"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": 3, "by_arm": by_arm}).to_float()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [20, 10, 0, 0, 0, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)
	var phase0 := Background.phase

	# 1) le jour, la nuit
	var nights := 0
	var days := 0
	for k in 720:
		var p := k / 720.0
		if Background.moment_at(p) == "nuit":
			nights += 1
		elif Background.moment_at(p) == "jour":
			days += 1
	_check("le cycle a une vraie nuit (2 à 4 min sur 12)", nights >= 120 and nights <= 240, "%d s de nuit" % nights)
	Background.phase = 0.2
	_check("phase 0,2 : jour", not Game.is_night())
	Background.phase = 0.72
	_check("phase 0,72 : nuit", Game.is_night())

	# 2) Heures Supplémentaires : +20 % par niveau, la nuit seulement
	Game.skills["heures_sup"] = 3
	Game.invalidate()
	Background.phase = 0.2
	Game._prod_frame = -1
	var day := Game.total_prod().to_float()
	Background.phase = 0.72
	Game._prod_frame = -1
	var night := Game.total_prod().to_float()
	_check("Heures Supplémentaires 3 : ×1,6 la nuit", absf(night / day - 1.6) < 0.001, "×%.3f" % (night / day))
	Game.skills.erase("heures_sup")
	Game.invalidate()
	Game._prod_frame = -1
	_check("sans elles, la nuit ne change rien", absf(Game.total_prod().to_float() - day) < day * 0.001)

	# 3) dossier d'Hugo (106) : +25 % la nuit pour les âmes servies à la main
	Background.phase = 0.2
	var d0 := _serve(false)
	Game.dossiers_done = [106] as Array[int]
	Game.invalidate()
	var d1 := _serve(false)
	_check("Hugo, le jour : rien de plus", absf(d1 / d0 - 1.0) < 0.001, "×%.3f" % (d1 / d0))
	Background.phase = 0.72
	var n1 := _serve(false)
	_check("Hugo, la nuit, à la main : ×1,25", absf(n1 / d0 - 1.25) < 0.001, "×%.3f" % (n1 / d0))
	var n2 := _serve(true)
	_check("Hugo, la nuit, par le bras : rien de plus", absf(n2 / d0 - 1.0) < 0.001, "×%.3f" % (n2 / d0))
	Game.dossiers_done = [] as Array[int]
	Game.invalidate()
	var n0 := _serve(false)
	_check("sans Hugo, la nuit paie comme le jour", absf(n0 / d0 - 1.0) < 0.001)
	_check("le texte du bonus d'Hugo dit « à la main »", "à la main" in str(DossiersData.by_id(106)["bonus_text"]))

	Background.phase = phase0
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
