extends Node
## Joueur virtuel : simule HOURS h de jeu avec les VRAIES formules de Game et affiche le rythme de progression (headless).
## Hypothèses : durée d'une âme calculée par _soul_period() (tapis, bras et plafond de vitesse, indices), 22 % d'objets brisés
## (assemblage 3 s par fragment, réparation et PN par Game), Dossiers Prioritaires par la pitié, étages achetés « au meilleur retour »,
## améliorations ≤ 30 % du stock (hors moteur mort), compétences les moins chères d'abord. Pas de prestige.

const HOURS := 8
var _events: Array[String] = []
var _t: float = 0.0
var _job_frags_left: int = 0
var _job_place_at: float = 0.0
var _job_pending: bool = false
var _job_extra: float = 1.0
var _job_start_t: float = 0.0


func _log(txt: String) -> void:
	_events.append("%6.2f h  %s" % [_t / 3600.0, txt])


## Durée d'une âme pour un joueur actif (secondes) : modèle mécaniste, calé sur la simulation Python de l'équilibrage.
## Départ + arrivée (délai d'âme), indice, lecture du tapis, défilement jusqu'à l'objet (vitesse plafonnée par le bras),
## ou attente du bras de saisie (fiabilité = arm_accuracy, sinon le joueur reprend la main).
func _soul_period() -> float:
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var n := Game.belt_count()
	var decoys := n - 1
	var far := decoys - mini(roundi(decoys * Game.similar_ratio()), 14)
	var n_eff := n - mini(Game.magnet_removal(decoys), far)
	var belt_len := n_eff * maxf(132.0, 800.0 / n_eff)
	var v := Game.belt_max_speed()
	var accel := Game.belt_accel_rate()
	var over := 3.75 * d + 0.6
	var clue := 1.92 * (1.0 - Game.stat("reveal_chance"))
	var dist := pow(maxf(belt_len - 648.0, 0.0), 2.0) / (2.0 * belt_len)
	var scroll := dist / (0.8 * v) + 1.5 / accel
	var scan := 2.0 + 0.3 * (n_eff - 1)
	var best := over + clue + maxf(scan, scroll) + 0.3 * minf(scan, scroll)
	var acc := Game.arm_accuracy()
	if acc > 0.0:
		var arm_t := over + clue + belt_len / 2.0 / v + 1.5 / accel + (1.0 - acc) * (scan + 2.0 + belt_len / v * 0.3)
		best = minf(best, arm_t)
	return best + 2.5 * (0.05 + 0.25 * Game.similar_ratio() * (0.5 if acc > 0.0 else 1.0))   # erreurs : ~2,5 s chacune


## Nombre de niveaux de compétence au-delà duquel le joueur virtuel n'achète plus (nœuds sans effet pour un joueur actif).
const SKILL_CAP := {"heures_sup": 1, "double_tampon": 1, "interets_composes": 1}


## Le moteur n'est plus acheté s'il ne ferait que buter sur le plafond de vitesse lié au bras.
func _moteur_dead() -> bool:
	var cap := minf(Game.BELT_BASE_SPEED * 2.75 + 55.0 * Game.stat("arm_level"), 420.0)
	return Game.BELT_BASE_SPEED * Game.stat("belt_speed_mult") * 1.25 > cap + 0.01 and Game.equip_level("moteur_vitesse") >= 4


## Compétences : la moins chère abordable (hors nœuds inutiles au-delà de SKILL_CAP).
func _buy_skills() -> void:
	var bought := true
	while bought:
		bought = false
		var best := ""
		var best_cost := INF
		for node: Dictionary in SkillsData.NODES:
			var id: String = node["id"]
			if Game.skill_level(id) >= int(SKILL_CAP.get(id, 99)) or not Game.can_buy_skill(id):
				continue
			var c := Game.skill_cost(id).to_float()
			if c < best_cost:
				best_cost = c
				best = id
		if best != "" and Game.buy_skill(best):
			bought = true
			if Game.skill_level(best) == 1:
				_log("compétence : %s" % best)


## Un Dossier Prioritaire ou un objet brisé : l'âme part à l'Atelier (assemblage manuel ~3 s par fragment), la réparation tourne seule
## (Game._process), puis l'âme est servie avec le bonus de réparation. Renvoie false s'il n'y a pas d'Atelier.
func _start_job() -> bool:
	if Game.levels[Game.F_WORKSHOP] < 1:
		return false
	var next := DossiersData.next_undone(Game.dossiers_done)
	var pity := Game.FIRST_DOSSIER_PITY if Game.dossiers_done.is_empty() else Game.DOSSIER_PITY
	var dossier := not next.is_empty() and (Game.souls_since_dossier >= pity or randf() < Game.stat("rare_soul_chance"))
	if not dossier and randf() >= Game.BROKEN_CHANCE:
		return false
	var frag := randi_range(3, 5)
	Game.start_job(0, frag, randi() % 4, int(next["id"]) if dossier else -1)
	_job_frags_left = frag
	_job_place_at = _t + 3.0
	return true


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.dossier_restored.connect(func(id: int) -> void: _log("dossier %d/%d restauré (n°%d)" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size(), id]))
	var next_soul := 24.0
	var vault_logged := false
	var first_floor := {}
	var checkpoints := [0.25, 0.5, 1.0, 2.0, 3.0, 5.0, 8.0]
	var ci := 0
	var floor_names := ["Sous-sol", "RDC (tri)", "Atelier", "Tubes", "Archives", "Rêves", "Amours", "Direction"]
	while _t < HOURS * 3600.0:
		Game._process(1.0)
		_t += 1.0
		if Game.has_job():
			# assemblage manuel : un fragment toutes les 3 s ; la réparation avance ensuite dans Game._process
			while _job_frags_left > 0 and _t >= _job_place_at:
				Game.job_piece_placed()
				_job_frags_left -= 1
				_job_place_at += 3.0
		elif _job_pending:
			# réparation finie : l'âme est servie avec le bonus d'objet réparé (Counter._on_repair_finished)
			_job_pending = false
			Game.serve_soul({"emotion": randi() % 4, "impatient": false, "extra": _job_extra, "mistakes": 0})
			next_soul = _t + 2.0
		elif _t >= next_soul:
			if _start_job():
				_job_pending = true
				var job := Game.current_job
				_job_extra = (1.0 + 0.5 * int(job["fragments"])) * (2.0 if int(job["dossier"]) >= 0 else 1.0)
				_job_start_t = _t
			else:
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
				if id == "moteur_vitesse" and _moteur_dead():
					continue   # le plafond de vitesse lié au bras bloquerait ce niveau : achat mort tant que le bras est faible
				if Game.can_buy_equip(id) and Game.equip_cost(id).to_float() <= Game.ee.to_float() * 0.3:
					var lvl_before := Game.equip_level(id)
					if Game.buy_equip(id) and lvl_before == 0:
						_log("1re amélioration : %s" % id)
			_buy_skills()
		if not vault_logged and Game.can_open_vault():
			vault_logged = true
			_log("COFFRE ouvrable (15 dossiers + Direction)")
		if ci < checkpoints.size() and _t >= checkpoints[ci] * 3600.0:
			print("[%4.1f h] production %s EE/s | âme toutes les %.0f s | niveaux %s | EE %s" % [checkpoints[ci], Game.total_prod().format(), _soul_period(), Game.levels, Game.ee.format()])
			ci += 1
	print("--- chronologie des premiers achats")
	for e in _events:
		print(e)
	print("âmes servies sur %d h : %d | réparations : %d | TK possibles: %d | PN : %s" % [HOURS, Game.souls_served, Game.jobs_done, Game.tk_preview(), Game.pn.format()])
	print("(joueur réel ≈ ×1,4 à ×1,6 ces durées)")
	get_tree().quit()
