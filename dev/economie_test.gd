extends Node
## Règles d'économie du 9 déc. 2026 (headless) : tapis plus vif, prime de la main (la main bat l'automatique), étages sans
## mur, prime de nuit d'Hugo pour toutes les âmes, veilleur de nuit (patience), âmes de nuit plus fréquentes la nuit,
## récompenses des mini-jeux.
## Lancer : godot --headless --path . res://dev/economie_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _only(ids: Array) -> void:
	var done: Array[int] = []
	for id: int in ids:
		done.append(id)
	Game.dossiers_done = done
	Game.invalidate()


## Récompense d'une âme ordinaire (sans Rythme ni Affinité), servie à la main ou par le bras.
func _serve(by_arm: bool) -> float:
	Game.combo = 0
	Game.combo_timer = 0.0
	Game.chain = 0
	Game.last_emotion = -1
	return Game.serve_soul({"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": -1, "by_arm": by_arm}).to_float()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Background.forced_phase = -1.0
	var phase0 := Background.phase
	Game.levels[0] = 40
	Game.levels[1] = 20
	Game.invalidate()
	Game._prod_frame = -1
	var prod := Game.total_prod().to_float()

	# 1) tapis : 90 px/s tenu, réaction de 6 (sans moteur nerveux) à 16 (au maximum)
	_check("tapis tenu : 90 px/s", absf(Game.belt_max_speed() - 90.0) < 0.01, "%.1f" % Game.belt_max_speed())
	_check("réaction du tapis : 6 sans amélioration", absf(Game.belt_accel_rate() - 6.0) < 0.01, "%.2f" % Game.belt_accel_rate())

	# 2) la main bat l'automatique : une âme servie à la main vaut plusieurs secondes de production, bien plus que le bras
	Background.phase = 0.2
	var hand := _serve(false)
	var arm := _serve(true)
	_check("une âme à la main vaut au moins 6 s de production", hand >= prod * 6.0, "%.1f s" % (hand / prod))
	_check("la main rapporte au moins 3× le bras", hand >= arm * 3.0, "×%.2f" % (hand / maxf(arm, 1e-9)))
	# le bras fait monter le Rythme comme la main, mais n'en touche que la moitié
	Game.equipment["encrier"] = 2
	Game.invalidate()
	var r_arm1 := _serve(true)
	Game.combo = 2
	Game.combo_timer = 5.0
	Game._prod_frame = -1
	var r_arm3 := Game.serve_soul({"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": -1, "by_arm": true}).to_float()
	_check("le bras fait monter le Rythme", Game.combo == 3, "combo %d" % Game.combo)
	_check("le bras touche les trois quarts du Rythme (×2,5 au Rythme 3)", absf(r_arm3 / r_arm1 - 2.5) < 0.001, "×%.3f" % (r_arm3 / r_arm1))
	Game.equipment.erase("encrier")
	Game.invalidate()

	# 3) dossier d'Hugo (106) : la prime de nuit compte toutes les âmes, même celles du bras
	_only([])
	Background.phase = 0.72
	var arm0 := _serve(true)
	_only([106])
	var arm1 := _serve(true)
	_check("Hugo, la nuit, par le bras : ×1,25", absf(arm1 / arm0 - 1.25) < 0.001, "×%.3f" % (arm1 / arm0))
	_check("le texte du bonus d'Hugo ne parle plus de la main", not ("à la main" in str(DossiersData.by_id(106)["bonus_text"])))

	# 4) veilleur de nuit (114) : aucune impatience la nuit, patience deux fois plus longue le jour
	_only([])
	Background.phase = 0.2
	_check("sans le veilleur, le jour : 1", absf(Game.patience_rate() - 1.0) < 0.001)
	Background.phase = 0.72
	_check("sans le veilleur, la nuit : 1", absf(Game.patience_rate() - 1.0) < 0.001)
	_only([114])
	_check("veilleur, la nuit : 0", absf(Game.patience_rate()) < 0.001, "%.2f" % Game.patience_rate())
	Background.phase = 0.2
	_check("veilleur, le jour : 0,5", absf(Game.patience_rate() - 0.5) < 0.001, "%.2f" % Game.patience_rate())
	Game._prod_frame = -1
	var p_day := Game.total_prod().to_float()
	Background.phase = 0.72
	Game._prod_frame = -1
	var p_night := Game.total_prod().to_float()
	_check("veilleur : +10 % de production la nuit", absf(p_night / p_day - 1.1) < 0.001, "×%.3f" % (p_night / p_day))
	_only([])

	# 5) la nuit, les âmes nocturnes passent trois fois plus souvent
	Background.phase = 0.2
	var day_owl := _count("hibou", 1)
	Background.phase = 0.72
	var night_owl := _count("hibou", 1)
	var night_bat := _count("chauve_souris", 0)
	Background.phase = 0.2
	var day_bat := _count("chauve_souris", 0)
	_check("le hibou, la nuit : bien plus souvent", night_owl >= day_owl * 2.2, "%d → %d" % [day_owl, night_owl])
	_check("la chauve-souris, la nuit : bien plus souvent", night_bat >= day_bat * 2.2, "%d → %d" % [day_bat, night_bat])
	_check("poids de nuit : 3 pour le hibou, 1 pour le chat", absf(Game.soul_weight("hibou", true) - 3.0) < 0.001 \
			and absf(Game.soul_weight("chat", true) - 1.0) < 0.001 and absf(Game.soul_weight("hibou", false) - 1.0) < 0.001)

	# 6) mini-jeux : entre 30 et 60 s de production pour une partie réussie, rien pour une partie ratée
	for kind: String in ["papillon", "formulaires", "fiche"]:
		Game.ee = BigNum.zero()
		Game._prod_frame = -1
		var r: Dictionary = Game.minigame_reward(kind, 1.0)
		var s: float = (r["ee"] as BigNum).to_float() / prod
		_check("mini-jeu %s : 30 à 60 s de production" % kind, s >= 30.0 and s <= 60.0, "%.1f s" % s)
	var r0: Dictionary = Game.minigame_reward("papillon", 0.0)
	_check("mini-jeu raté : rien", (r0["ee"] as BigNum).to_float() <= 0.0)

	# 7) étages sans mur : d'un étage au suivant, le coût et le temps de retour montent sans à-coup
	var walls: Array[String] = []
	for i in range(1, FloorsData.FLOORS.size()):
		var a: Dictionary = FloorsData.FLOORS[i - 1]
		var b: Dictionary = FloorsData.FLOORS[i]
		var cost_ratio := float(b["base_cost"]) / float(a["base_cost"])
		var pay_ratio := (float(b["base_cost"]) / float(b["base_prod"])) / (float(a["base_cost"]) / float(a["base_prod"]))
		if cost_ratio > 36.0 or pay_ratio > 4.0:
			walls.append("%s (coût ×%.1f, retour ×%.1f)" % [b["short"], cost_ratio, pay_ratio])
	_check("aucun mur entre deux étages", walls.is_empty(), ", ".join(walls))

	Background.phase = phase0
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


## Nombre de fois où `id` est tiré parmi 3 000 âmes de son émotion.
func _count(id: String, emo: int) -> int:
	SpiritView.forget_recent()
	var n := 0
	for k in 3000:
		if SpiritView.pick(emo, 7919 * k + 13) == id:
			n += 1
	return n
