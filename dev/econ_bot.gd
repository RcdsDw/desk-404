extends Node
## Joueur virtuel : simule HOURS h de jeu avec les VRAIES formules de Game et affiche le rythme de progression (headless).
## Hypothèses : durée d'une âme calculée par _soul_period() (tapis, bras, indices, erreurs), 22 % d'objets brisés
## (assemblage 3 s par fragment, réparation et PN par Game), Dossiers Prioritaires par la pitié, étages achetés « au meilleur retour »,
## améliorations ≤ 30 % du stock, compétences les moins chères d'abord. Pas de prestige.
## Il ouvre 70 % des capsules de remerciement (étage Tubes), fait des erreurs (Formulaire de réclamation, Rythme qui tombe),
## vit le cycle jour et nuit (Heures Supplémentaires, dossier d'Hugo), et ne choisit pas en salle d'attente : la première
## âme passe. ECON_CHOICE=1 (variable d'environnement) : il y choisit l'âme la mieux payée tout de suite (mesure à part).

const HOURS := 8
const CATCH_RATE := 0.7     # part des capsules qu'un joueur présent ouvre à temps
const SLIP_RATE := 0.1      # part des réparations avec un faux pas (fragment lâché hors de sa place)
var _events: Array[String] = []
var _t: float = 0.0
var _job_frags_left: int = 0
var _job_place_at: float = 0.0
var _job_pending: bool = false
var _job_extra: float = 1.0
var _job_start_t: float = 0.0
var _job_emotion: int = 0
var _job_item: int = 0
var _capsule_at: float = -1.0
var _capsules_seen: int = 0
var _choice: bool = false
var _emo_rng := RandomNumberGenerator.new()   # émotions des âmes, tirées à part : le mode ECON_CHOICE ne décale pas les
                                              # autres tirages (dossiers, casse, erreurs, capsules), la comparaison reste juste
var _queue: Array[int] = []   # émotions de la salle d'attente (mode ECON_CHOICE)
var _choice_gain: float = 0.0  # somme des (valeur choisie / valeur de la première) : gain moyen du choix
var _choice_n: int = 0
var _ee_floors: float = 0.0    # EE gagnés : production des étages, âmes servies, capsules (parts affichées aux points d'étape)
var _ee_souls: float = 0.0
var _ee_caps: float = 0.0
var _ee_afk: float = 0.0       # ce que les âmes auraient rapporté sans personne au guichet (bras seul), même progression
var _old: bool = false         # ECON_OLD=1 : ancien rythme du guichet (avant le 9 déc. 2026), pour comparer
var _last_main: float = 0.0    # cumuls au point d'étape précédent (gain main / AFK sur l'intervalle)
var _last_afk: float = 0.0
var _chain_sum: float = 0.0    # somme des multiplicateurs d'Affinité des âmes servies (moyenne pour le modèle AFK)
var _chain_n: float = 0.0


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
	# guichet du 9 déc. 2026 : l'âme suivante est jouable ~1,2·d s après le service, les indices s'écrivent à 60 car./s
	# (ECON_OLD=1 : l'ancien rythme, 3,75·d + 0,6 s et 42 car./s, pour comparer)
	var over := 3.75 * d + 0.6 if _old else 1.2 * d
	var clue := (1.92 if _old else 1.92 * 42.0 / 60.0) * (1.0 - Game.stat("reveal_chance"))
	var dist := pow(maxf(belt_len - 648.0, 0.0), 2.0) / (2.0 * belt_len)
	var scroll := dist / (0.8 * v) + 1.5 / accel
	var scan := 2.0 + 0.3 * (n_eff - 1)
	if Game.stat("skip_vague") > 0.0:
		clue *= 0.55   # dossier d'Ines : l'indice précis du premier coup, plus de second clic
	var best := over + clue + maxf(scan, scroll) + 0.3 * minf(scan, scroll)
	var acc := Game.arm_accuracy()
	if acc > 0.0:
		var arm_t := over + clue + belt_len / 2.0 / v + 1.5 / accel + (1.0 - acc) * (scan + 2.0 + belt_len / v * 0.3)
		best = minf(best, arm_t)
	return best + 2.5 * _error_rate()   # erreurs : ~2,5 s chacune


## Gain d'Éclats par seconde des âmes servies sans personne au guichet (AFK) : la main du stagiaire tient la poire
## (belt_auto), le cornet écoute, le bras attrape l'objet quand il passe (fiabilité arm_accuracy), sans prime de la main
## ni Rythme. 0 tant qu'il manque l'un des trois.
func _afk_soul_rate() -> float:
	var acc := Game.arm_accuracy()
	var auto := minf(Game.stat("belt_auto"), 1.0)
	var ear := Game.ear_delay()
	if acc <= 0.0 or auto <= 0.0 or ear < 0.0:
		return 0.0
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var n_eff := Game.belt_count() - _removed()
	var belt_len := n_eff * maxf(132.0, 800.0 / n_eff)
	var v := Game.belt_max_speed() * auto
	var t := (3.75 * d + 0.6 if _old else 1.2 * d) + ear + belt_len / 2.0 / v + (1.0 - acc) / acc * belt_len / v
	# Affinité : la même suite d'émotions que pour la main (moyenne mesurée sur les âmes servies)
	var r := Game.base_soul_reward().to_float() * Game.stat("reward_mult") * (_chain_sum / maxf(_chain_n, 1.0))
	# le bras n'a pas la prime de la main ; il touche la moitié du Rythme (tout le Rythme avant le 9 déc.)
	if Game.stat("combo_max") > 1.0 and t < Game.stat("combo_window"):
		var cmax := floorf(Game.stat("combo_max"))
		r *= cmax if _old else 1.0 + (cmax - 1.0) * Game.ARM_RHYTHM_SHARE
	if t > 30.0:
		r *= 0.5   # l'âme s'impatiente (Counter.PATIENCE_TIME)
	return r / t


## Erreurs par âme (mauvais objet cliqué) : plus d'intrus ressemblants, moins avec le bras, moins avec l'indice précis d'emblée.
func _error_rate() -> float:
	var e := 0.05 + 0.25 * Game.similar_ratio() * (0.5 if Game.arm_accuracy() > 0.0 else 1.0)
	return e * (0.7 if Game.stat("skip_vague") > 0.0 else 1.0)


## Intrus retirés du tapis par le Tri Magnétique pour une âme (comme Counter._build_belt).
func _removed() -> int:
	var decoys := Game.belt_count() - 1
	var far := decoys - mini(roundi(decoys * Game.similar_ratio()), 14)
	return mini(Game.magnet_removal(decoys), far)


## Émotion d'une nouvelle âme, comme Counter._pick_emotion (Amours : elle attire la voisine de la précédente).
func _draw_emotion(prev: int) -> int:
	if Game.levels[Game.F_LOVE] >= 1 and prev >= 0 and _emo_rng.randf() < 0.45:
		return Game.partner_of(prev)
	return _emo_rng.randi() % 4


## Valeur relative d'une âme si on la sert maintenant : cours de la Bourse × Affinité qu'elle donnerait.
func _soul_value(e: int) -> float:
	var c := 0
	if Game.levels[Game.F_LOVE] >= 1 and Game.last_emotion >= 0 and Game.family_of(e) == Game.family_of(Game.last_emotion):
		c = mini(Game.chain + 1, Game.chain_cap())
	return Game.market_mult(e) * Game.chain_mult(c)


## L'âme qui passe : sans choix, la suivante ; en mode ECON_CHOICE, la mieux payée de la salle d'attente.
func _next_emotion() -> int:
	var cap := Game.waiting_capacity()
	if not _choice or cap <= 0:
		_queue.clear()
		return _draw_emotion(Game.last_emotion)
	while _queue.size() < cap:
		_queue.append(_draw_emotion(_queue[_queue.size() - 1] if not _queue.is_empty() else Game.last_emotion))
	var best := 0
	var best_v := -1.0
	for i in _queue.size():
		var v := _soul_value(_queue[i])
		if v > best_v + 1e-9:
			best_v = v
			best = i
	_choice_gain += best_v / maxf(_soul_value(_queue[0]), 1e-9)
	_choice_n += 1
	var out := _queue[best]
	_queue.remove_at(best)
	return out


## Un objet de l'émotion (Registre des Objets Rendus).
func _item_for(emo: int) -> int:
	return int(ItemsData.items_for_emotion(emo).pick_random())


## Erreurs de l'âme servie : le Formulaire classe la première sans suite ; sinon elle coûte 20 % et fait tomber le Rythme
## (sauf dossier de Rosa).
func _mistakes() -> int:
	if randf() >= _error_rate():
		return 0
	Game.mistakes_total += 1
	if Game.stat("forgive_first") > 0.0:
		return 0
	if Game.stat("combo_guard") <= 0.0:
		Game.combo = 0
		Game.combo_timer = 0.0
	return 1


## Nombre de niveaux de compétence au-delà duquel le joueur virtuel n'achète plus (nœuds sans effet pour lui) : la
## Salle d'Attente ne sert qu'à qui choisit (mode ECON_CHOICE).
var SKILL_CAP := {"salle_attente": 0}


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
func _start_job(emo: int) -> bool:
	if Game.levels[Game.F_WORKSHOP] < 1:
		return false
	var next := DossiersData.next_undone(Game.dossiers_done)
	var pity := Game.FIRST_DOSSIER_PITY if Game.dossiers_done.is_empty() else Game.DOSSIER_PITY
	var dossier := not next.is_empty() and (Game.souls_since_dossier >= pity or randf() < Game.stat("rare_soul_chance"))
	if not dossier and randf() >= Game.BROKEN_CHANCE:
		return false
	var frag := randi_range(3, 5)
	_job_emotion = int(next["emotion"]) if dossier else emo
	_job_item = int(next["id"]) if dossier else _item_for(emo)
	Game.start_job(_job_item, frag, _job_emotion, int(next["id"]) if dossier else -1)
	if randf() < SLIP_RATE:
		Game.job_slip()   # un fragment lâché à côté : pas de bonus Mains Douces
	_job_frags_left = frag
	_job_place_at = _t + 3.0
	return true


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	_emo_rng.seed = randi()
	_choice = OS.get_environment("ECON_CHOICE") == "1"
	_old = OS.get_environment("ECON_OLD") == "1"
	if _choice:
		SKILL_CAP = {}
	Background.forced_phase = -1.0
	Background.phase = DecorData.CYCLE_START
	Game.dossier_restored.connect(func(id: int) -> void: _log("dossier %d/%d restauré (n°%d)" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size(), id]))
	Game.capsule_dropped.connect(func() -> void:
		_capsules_seen += 1
		# elles attendent (11 déc. 2026) : ouvertes tout de suite (CATCH_RATE) ou au retour du joueur au guichet
		var later := randf_range(1.0, 7.0) if randf() < CATCH_RATE else randf_range(30.0, 180.0)
		if _capsule_at < 0.0 or _t + later < _capsule_at:
			_capsule_at = _t + later)
	Game.capsule_opened.connect(func(ee: BigNum, _pn: BigNum) -> void: _ee_caps += ee.to_float())
	Game.soul_served.connect(func(reward: BigNum, info: Dictionary) -> void:
		_ee_souls += reward.to_float()
		_chain_sum += Game.chain_mult(int(info.get("chain", 0)))
		_chain_n += 1.0)
	var next_soul := 24.0
	var vault_logged := false
	var first_floor := {}
	var checkpoints := [0.25, 0.5, 1.0, 2.0, 3.0, 5.0, 8.0]
	var ci := 0
	var floor_names := ["Sous-sol", "RDC (tri)", "Atelier", "Tubes", "Archives", "Rêves", "Amours", "Direction"]
	while _t < HOURS * 3600.0:
		Game._prod_frame = -1   # chaque seconde simulée est une image : la production se recalcule (nuit, bonus de restauration)
		_ee_floors += Game.total_prod().to_float()
		Game._process(1.0)
		_t += 1.0
		Background.phase = fposmod(Background.phase + 1.0 / DecorData.CYCLE_SECONDS, 1.0)   # le cycle jour et nuit
		if _capsule_at >= 0.0 and _t >= _capsule_at:
			_capsule_at = -1.0
			Game.open_capsule()
			if Game.capsules_waiting > 0:
				_capsule_at = _t + randf_range(1.0, 3.0)   # les autres du rang, l'une après l'autre
		if Game.has_job():
			# assemblage manuel : un fragment toutes les 3 s ; la réparation avance ensuite dans Game._process
			while _job_frags_left > 0 and _t >= _job_place_at:
				if not bool(Game.current_job.get("assembled", false)):
					Game.job_piece_placed()
				_job_frags_left -= 1
				_job_place_at += 3.0
		elif _job_pending:
			# réparation finie : l'âme est servie avec le bonus d'objet réparé (Counter._on_repair_finished)
			_job_pending = false
			Game.serve_soul({"emotion": _job_emotion, "impatient": false, "extra": _job_extra, "mistakes": 0, "item": _job_item})
			next_soul = _t + 2.0
		elif _t >= next_soul:
			var emo := _next_emotion()
			Game.recycle_intruders(_removed())   # le tapis de cette âme : le Tri retire ses intrus
			if _start_job(emo):
				_job_pending = true
				var job := Game.current_job
				_job_extra = (1.0 + 0.5 * int(job["fragments"])) * (2.0 if int(job["dossier"]) >= 0 else 1.0)
				_job_start_t = _t
			else:
				Game.serve_soul({"emotion": emo, "impatient": false, "extra": 1.0, "mistakes": _mistakes(), "item": _item_for(emo)})
				next_soul = _t + _soul_period()
		if int(_t) % 5 == 0:
			_ee_afk += 5.0 * _afk_soul_rate()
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
			_buy_skills()
		if not vault_logged and Game.can_open_vault():
			vault_logged = true
			_log("COFFRE ouvrable (15 dossiers + Direction)")
		if ci < checkpoints.size() and _t >= checkpoints[ci] * 3600.0:
			print("[%4.1f h] production %s EE/s | âme toutes les %.0f s | niveaux %s | EE %s" % [checkpoints[ci], Game.total_prod().format(), _soul_period(), Game.levels, Game.ee.format()])
			var tot := maxf(_ee_floors + _ee_souls + _ee_caps, 1e-9)
			print("         EE gagnés : étages %.0f %% | âmes %.0f %% | capsules %.0f %% | archives +%.0f %% | registre +%.0f %% | prod_mult ×%.2f" % [
				100.0 * _ee_floors / tot, 100.0 * _ee_souls / tot, 100.0 * _ee_caps / tot, 100.0 * Game.archives_bonus(),
				100.0 * Game.registre_bonus(), Game.stat("prod_mult")])
			# à progression égale : ce que la main a gagné sur l'intervalle / ce que l'AFK aurait gagné (étages + bras seul)
			var main_cum := _ee_floors + _ee_souls + _ee_caps
			var afk_cum := _ee_floors + _ee_afk
			print("         main / AFK sur l'intervalle : ×%.2f" % ((main_cum - _last_main) / maxf(afk_cum - _last_afk, 1e-9)))
			_last_main = main_cum
			_last_afk = afk_cum
			ci += 1
	print("--- chronologie des premiers achats")
	for e in _events:
		print(e)
	print("âmes servies sur %d h : %d | réparations : %d | TK possibles: %d | PN : %s" % [HOURS, Game.souls_served, Game.jobs_done, Game.tk_preview(), Game.pn.format()])
	print("capsules : %d tombées, %d ouvertes | objets différents rendus : %d | erreurs : %d" % [_capsules_seen, Game.capsules_opened, Game.returned_items.size(), Game.mistakes_total])
	if _choice:
		print("salle d'attente : %d choix, valeur moyenne de l'âme choisie / la première = ×%.3f" % [_choice_n, _choice_gain / maxf(_choice_n, 1)])
	# chaque boost achetable : son niveau au bout de HOURS h (0 = jamais acheté)
	var eq: Array[String] = []
	for e: Dictionary in EquipmentData.ITEMS:
		eq.append("%s %d/%d" % [e["id"], Game.equip_level(e["id"]), int(e["max_level"])])
	print("améliorations : ", ", ".join(eq))
	var sk: Array[String] = []
	for n: Dictionary in SkillsData.NODES:
		sk.append("%s %d/%d" % [n["id"], Game.skill_level(n["id"]), int(n["max_level"])])
	print("compétences : ", ", ".join(sk))
	print("(joueur réel ≈ ×1,4 à ×1,6 ces durées)")
	get_tree().quit()
