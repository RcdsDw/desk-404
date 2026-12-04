extends Node
## Joueur virtuel : simule 40 h de jeu avec les VRAIES formules de Game et affiche le rythme de progression (headless).
## Hypothèses : une âme servie toutes les ~24 s au début (plus vite avec les améliorations), achats « au meilleur retour ».

const HOURS := 8
var _events: Array[String] = []
var _t: float = 0.0


func _log(txt: String) -> void:
	_events.append("%6.2f h  %s" % [_t / 3600.0, txt])


func _soul_period() -> float:
	var f := 1.0 + 0.3 * log(maxf(Game.stat("belt_speed_mult"), 1.0)) / log(2.0) + 1.2 * minf(Game.stat("belt_auto"), 1.0)
	f += 0.6 * (1.0 if Game.stat("ear_level") > 0.0 else 0.0) + 1.0 * Game.arm_accuracy()
	return maxf(5.0, 24.0 / f) * (0.6 + 0.4 * Game.spawn_delay_mult())


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	var next_soul := 24.0
	var first_floor := {}
	var checkpoints := [0.25, 0.5, 1.0, 2.0, 3.0, 5.0, 8.0]
	var ci := 0
	var floor_names := ["Sous-sol", "RDC (tri)", "Atelier", "Tubes", "Archives", "Rêves", "Amours", "Direction"]
	while _t < HOURS * 3600.0:
		Game._process(1.0)
		_t += 1.0
		if _t >= next_soul:
			Game.serve_soul({"emotion": randi() % 4, "impatient": false, "extra": 1.0, "mistakes": 0})
			next_soul = _t + _soul_period()
		if int(_t) % 5 == 0:
			# floors : meilleur retour parmi les abordables
			var bought := true
			while bought:
				bought = false
				var best := -1
				var best_pay := INF
				for i in Game.levels.size():
					if not Game.can_buy(i, 1):
						continue
					var cost := Game.floor_cost(i, 1).to_float()
					var d := float(FloorsData.FLOORS[i]["base_prod"]) * Game.extra_mult() * ((Game.levels[i] + 1) * Game.tier_mult(Game.levels[i] + 1) - Game.levels[i] * Game.tier_mult(Game.levels[i]))
					var pay := cost / maxf(d, 1e-9)
					if pay < best_pay:
						best_pay = pay
						best = i
				if best >= 0 and Game.buy(best, 1):
					bought = true
					if not first_floor.has(best):
						first_floor[best] = _t
						_log("1er achat : étage %d (%s)" % [best, floor_names[best]])
			# améliorations : la moins chère abordable si elle coûte ≤ 30 % du stock
			for e: Dictionary in EquipmentData.ITEMS:
				var id: String = e["id"]
				if Game.can_buy_equip(id) and Game.equip_cost(id).to_float() <= Game.ee.to_float() * 0.3:
					var lvl_before := Game.equip_level(id)
					if Game.buy_equip(id) and lvl_before == 0:
						_log("1re amélioration : %s" % id)
		if ci < checkpoints.size() and _t >= checkpoints[ci] * 3600.0:
			print("[%4.1f h] production %s EE/s | âme toutes les %.0f s | niveaux %s | EE %s" % [checkpoints[ci], Game.total_prod().format(), _soul_period(), Game.levels, Game.ee.format()])
			ci += 1
	print("--- chronologie des premiers achats")
	for e in _events:
		print(e)
	print("âmes servies sur %d h : %d | TK possibles: %d" % [HOURS, Game.souls_served, Game.tk_preview()])
	get_tree().quit()
