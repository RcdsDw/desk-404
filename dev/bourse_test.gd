extends Node
## Bourse des émotions (Bureau des Rêves Oubliés, headless) : chaque émotion a son cours, de ×0,5 à ×1,5 ; Clé Perdue
## l'empêche de descendre sous ×1 ; le dossier d'Octave le fait monter jusqu'à ×1,75. Rien sans l'étage. (Le tableau de
## la Bourse lui-même n'est pas touché ici : son nouveau dessin attend son choix sur planche.)
## Lancer : godot --headless --path . res://dev/bourse_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


## Plus bas et plus haut cours de toutes les émotions sur une période entière.
func _range() -> Vector2:
	var lo := INF
	var hi := -INF
	for k in 480:
		Game.play_clock = k * Game.MARKET_PERIOD / 480.0
		for e in 4:
			var m := Game.market_mult(e)
			lo = minf(lo, m)
			hi = maxf(hi, m)
	return Vector2(lo, hi)


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 5, 3, 1, 1, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)

	var r := _range()
	_check("sans le Bureau des Rêves, cours fixe à ×1", is_equal_approx(r.x, 1.0) and is_equal_approx(r.y, 1.0))
	Game.levels[Game.F_MARKET] = 1
	Game.invalidate()
	r = _range()
	_check("Bourse : de ×0,5 à ×1,5", absf(r.x - 0.5) < 0.01 and absf(r.y - 1.5) < 0.01, "×%.3f à ×%.3f" % [r.x, r.y])
	Game.dossiers_done = [103] as Array[int]
	Game.invalidate()
	r = _range()
	_check("dossier d'Octave : jusqu'à ×1,75, plancher inchangé", absf(r.y - 1.75) < 0.01 and absf(r.x - 0.5) < 0.01,
			"×%.3f à ×%.3f" % [r.x, r.y])
	Game.dossiers_done = [100, 101, 102, 104, 105] as Array[int]   # branche cachée ouverte, sans Octave
	Game.invalidate()
	_check("Bureau des Rêves acheté : Clé Perdue n'attend plus d'étage", Game.skill_floor_missing("cle_perdue") == -1)
	Game.skills["registre_oublie"] = 1
	Game.pn = BigNum.from_float(1.0e6)
	_check("Clé Perdue s'achète (un seul niveau)", Game.buy_skill("cle_perdue") and not Game.can_buy_skill("cle_perdue"))
	r = _range()
	_check("Clé Perdue : jamais sous ×1, toujours jusqu'à ×1,5", absf(r.x - 1.0) < 0.001 and absf(r.y - 1.5) < 0.01,
			"×%.3f à ×%.3f" % [r.x, r.y])
	Game.dossiers_done.append(103)
	Game.invalidate()
	r = _range()
	_check("Clé Perdue et Octave : de ×1 à ×1,75", absf(r.x - 1.0) < 0.001 and absf(r.y - 1.75) < 0.01, "×%.3f à ×%.3f" % [r.x, r.y])
	# la récompense suit le cours de l'émotion servie
	Game.play_clock = Game.MARKET_PERIOD * 0.25   # sinus de Joie au plus haut
	Game.combo = 0
	Game.combo_timer = 0.0
	Game.chain = 0
	Game.last_emotion = -1
	var hi := Game.serve_soul({"emotion": 0, "extra": 1.0, "mistakes": 0}).to_float()
	Game.combo = 0
	Game.combo_timer = 0.0
	var m0 := Game.market_mult(0)
	var m2 := Game.market_mult(2)
	var lo := Game.serve_soul({"emotion": 2, "extra": 1.0, "mistakes": 0}).to_float()
	_check("la récompense suit le cours", absf((hi / lo) - (m0 / m2)) < 0.001, "×%.3f / ×%.3f" % [m0, m2])

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
