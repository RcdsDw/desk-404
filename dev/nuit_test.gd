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
	_check("le cycle a une longue nuit (environ 4 min sur 12)", nights >= 225 and nights <= 265, "%d s de nuit" % nights)
	var dusk := 0
	var dawn := 0
	for k in 720:
		var m := Background.moment_at(k / 720.0)
		dusk += 1 if m == "soir" else 0
		dawn += 1 if m == "aube" else 0
	_check("un crépuscule et une aube lisibles (au moins une minute chacun)", dusk >= 60 and dawn >= 60, "soir %d s, aube %d s" % [dusk, dawn])
	Background.phase = 0.2
	_check("phase 0,2 : jour", not Game.is_night())
	Background.phase = 0.72
	_check("phase 0,72 : nuit", Game.is_night())
	# night_k / dawn_k (points de jonction) et la lumière de la pièce, sur un vrai décor
	var bg := Background.new()
	add_child(bg)
	Background.forced_phase = 0.2
	await get_tree().process_frame
	bg._update_values()
	var day_room := Background.room_tint
	_check("plein jour : night_k 0, dawn_k 0", Background.night_k == 0.0 and Background.dawn_k == 0.0)
	_check("plein jour : pas de flaque de lampe ni de reflet de lune", not bg._pool.visible and not bg._moon_patch.visible)
	Background.forced_phase = 0.7
	Background.phase = 0.7
	bg._update_values()
	_check("pleine nuit : night_k 1", Background.night_k == 1.0, str(Background.night_k))
	var nr := Background.room_tint
	_check("la nuit, la pièce est plus sombre et plus bleue, jamais noire",
		nr.r < day_room.r - 0.2 and nr.b > nr.r + 0.15 and nr.get_luminance() > 0.6, str(nr))
	_check("la nuit, la lampe est la vraie lumière (flaque visible)", bg._pool.visible and bg._pool.modulate.a >= 0.25)
	_check("la nuit, un reflet de lune pâle sur le mur", bg._moon_patch.visible and bg._moon_patch.modulate.a > 0.2 and bg._moon_patch.modulate.a <= 0.35)
	Background.forced_phase = 0.905
	Background.phase = 0.905
	bg._update_values()
	_check("pleine aube : dawn_k 1, night_k 0", Background.dawn_k == 1.0 and Background.night_k == 0.0)
	Background.forced_phase = -1.0
	bg.queue_free()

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

	# 3) dossier d'Hugo (106) : +25 % la nuit pour toutes les âmes (à la main, par le bras ou par les stagiaires)
	Background.phase = 0.2
	var d0 := _serve(false)
	var a0 := _serve(true)
	Game.dossiers_done = [106] as Array[int]
	Game.invalidate()
	var d1 := _serve(false)
	_check("Hugo, le jour : rien de plus", absf(d1 / d0 - 1.0) < 0.001, "×%.3f" % (d1 / d0))
	Background.phase = 0.72
	var n1 := _serve(false)
	_check("Hugo, la nuit, à la main : ×1,25", absf(n1 / d0 - 1.25) < 0.001, "×%.3f" % (n1 / d0))
	var n2 := _serve(true)
	_check("Hugo, la nuit, par le bras aussi : ×1,25", absf(n2 / a0 - 1.25) < 0.001, "×%.3f" % (n2 / a0))
	Game.dossiers_done = [] as Array[int]
	Game.invalidate()
	var n0 := _serve(false)
	_check("sans Hugo, la nuit paie comme le jour", absf(n0 / d0 - 1.0) < 0.001)
	_check("le texte du bonus d'Hugo dit « chaque âme »", "chaque âme" in str(DossiersData.by_id(106)["bonus_text"]))

	Background.phase = phase0
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
