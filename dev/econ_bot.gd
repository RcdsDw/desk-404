extends Node
## Joueur virtuel : simule HOURS h de jeu avec les VRAIES formules de Game et affiche le rythme de progression (headless).
## Hypothèses : durée d'une âme calculée par _soul_period() (tapis, bras, indices, erreurs), 22 % d'objets brisés
## (assemblage 3 s par fragment, réparation et PN par Game), Dossiers Prioritaires par la pitié (le récit du fantôme est
## écouté : ses trois phrases lues, rythme gelé), étages achetés « au meilleur retour » (paliers visibles : il compte aussi
## le lot qui mène au prochain palier), améliorations ≤ 30 % du stock, compétences les moins chères d'abord. Pas de prestige.
## Il ouvre 70 % des capsules de remerciement (étage Tubes), fait des erreurs (Formulaire de réclamation, Rythme qui tombe),
## vit le cycle jour et nuit (Heures Supplémentaires, dossier d'Hugo), et ne choisit pas en salle d'attente : la première
## âme passe.
## Variables d'environnement :
##   ECON_SEED=n          graine : la même graine rejoue la même partie (sinon tirée au hasard)
##   ECON_CHOICE=1        il choisit en salle d'attente l'âme la mieux payée tout de suite (mesure à part)
##   ECON_MIX=on,off      jeu mixte : présent `on` min, absent `off` min, en boucle. Absent, il n'achète rien, n'ouvre pas
##                        les capsules, ne pose aucun fragment et n'écoute aucun récit : seul l'automatique sert (main du
##                        stagiaire sur la poire, cornet, bras, stagiaire assembleur).
##   ECON_HOURS=h         durée simulée (8 h par défaut)
##   ECON_TIER_AWARE=0|1  il vise le prochain palier (par défaut : oui si les paliers sont visibles, tous les 10 niveaux)
##   ECON_OLD=1           ancien rythme du guichet (avant le 9 déc. 2026), pour comparer
## Le même fichier mesure l'avant et l'après du 11 déc. 2026 : sans `Counter.STORY_ASIDE`, le fantôme d'un dossier attend au
## guichet qu'on l'écoute (le guichet reste arrêté en ton absence) ; avec, il patiente sur le côté au bout de ce délai.
## Fin de sortie : une ligne « RESUME {json} » (jalons, attentes, achats utiles) lue par dev/econ_runs.py.

const CATCH_RATE := 0.7     # part des capsules qu'un joueur présent ouvre à temps
const SLIP_RATE := 0.1      # part des réparations avec un faux pas (fragment lâché hors de sa place)
const USEFUL_GAIN := 0.03   # achat d'étage « utile » : +3 % de production au moins (un nouvel étage et un gadget le sont toujours)
const STORY_CLICK := 0.6    # temps d'un clic entre deux phrases du récit
var _hours: float = 8.0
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
# jeu mixte, récits, attentes
var _mix_on: float = 0.0       # minutes de présence et d'absence (0 : toujours là)
var _mix_off: float = 0.0
var _seed: int = 0
var _tier_aware: bool = false
var _story_aside: float = -1.0  # Counter.STORY_ASIDE s'il existe (après le 11 déc. 2026), sinon -1 : le fantôme bloque
var _story_wait: int = -1      # dossier dont le fantôme attend au guichet qu'on l'écoute
var _story_t0: float = 0.0
var _aside_t: float = 0.0      # attente sans écoute, guichet automatique (comme Counter._story_aside_t)
const ASIDE_SAY := 5.0         # il dit qu'il patiente (le temps de lire sa réplique), puis se pousse sur le côté
var _story_left: float = 0.0   # secondes de lecture qui restent (joueur présent)
var _story_id: int = -1        # dossier dont on lit le récit
var _aside: int = -1           # dossier dont le fantôme patiente sur le côté
var _stall := {"recit": 0.0, "assemblage": 0.0, "poussiere": 0.0}   # guichet arrêté en ton absence (automatique complet), s
var _noauto_away: float = 0.0  # absent avant d'avoir tout l'automatique : rien n'est servi (pas un arrêt)
var _auto_at: float = -1.0     # premier moment où l'automatique est complet
var _useful: Array[float] = [] # instants (s) des achats utiles d'Éclats (nouvel étage, +3 % de production, gadget)
var _purchases: int = 0
var _tiers_hit: int = 0        # paliers atteints (niveau multiple de FloorsData.TIER_SIZE)
var _first_floor := {}
var _dossier15: float = -1.0
var _vault: float = -1.0
var _ratios: Array[float] = []


func _log(txt: String) -> void:
	_events.append("%6.2f h  %s" % [_t / 3600.0, txt])


## Présent au guichet ? (jeu mixte : `_mix_on` min de présence, puis `_mix_off` min d'absence, en boucle)
func _present() -> bool:
	if _mix_off <= 0.0:
		return true
	return fmod(_t / 60.0, _mix_on + _mix_off) < _mix_on


## Tout l'automatique est là : la main du stagiaire tient la poire, le cornet écoute, le bras attrape.
func _auto_ready() -> bool:
	return Game.arm_accuracy() > 0.0 and Game.stat("belt_auto") > 0.0 and Game.ear_delay() >= 0.0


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


## Durée d'une âme servie sans personne au guichet (AFK) : la main du stagiaire tient la poire (belt_auto), le cornet
## écoute, le bras attrape l'objet quand il passe (fiabilité arm_accuracy). -1 tant qu'il manque l'un des trois.
func _afk_period() -> float:
	if not _auto_ready():
		return -1.0
	var acc := Game.arm_accuracy()
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var n_eff := Game.belt_count() - _removed()
	var belt_len := n_eff * maxf(132.0, 800.0 / n_eff)
	var v := Game.belt_max_speed() * minf(Game.stat("belt_auto"), 1.0)
	return (3.75 * d + 0.6 if _old else 1.2 * d) + Game.ear_delay() + belt_len / 2.0 / v + (1.0 - acc) / acc * belt_len / v


## Gain d'Éclats par seconde des âmes servies sans personne au guichet (AFK), sans prime de la main ni Rythme complet.
## 0 tant qu'il manque l'un des trois automatismes.
func _afk_soul_rate() -> float:
	var t := _afk_period()
	if t <= 0.0:
		return 0.0
	# Affinité : la même suite d'émotions que pour la main (moyenne mesurée sur les âmes servies)
	var r := Game.base_soul_reward().to_float() * Game.stat("reward_mult") * (_chain_sum / maxf(_chain_n, 1.0))
	# le bras n'a pas la prime de la main ; il touche les trois quarts du Rythme (tout le Rythme avant le 9 déc.)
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


## Étages : le meilleur retour parmi les achats abordables (un niveau, ou le lot qui mène au prochain palier quand les
## paliers sont visibles), jusqu'à ne plus rien pouvoir payer.
func _buy_floors() -> void:
	var bought := true
	while bought:
		bought = false
		var best := -1
		var best_k := 1
		var best_pay := INF
		var best_d := 0.0
		for i in Game.levels.size():
			var n := Game.levels[i]
			var ks: Array[int] = [1]
			if _tier_aware:
				var to_tier := FloorsData.TIER_SIZE - n % FloorsData.TIER_SIZE
				if to_tier > 1:
					ks.append(to_tier)
			for k in ks:
				if not Game.can_buy(i, k):
					continue
				var cost := Game.floor_cost(i, k).to_float()
				var d := float(FloorsData.FLOORS[i]["base_prod"]) * Game.extra_mult() * ((n + k) * Game.tier_mult(n + k) - n * Game.tier_mult(n))
				var pay := cost / maxf(d, 1e-9)
				if pay < best_pay:
					best_pay = pay
					best = i
					best_k = k
					best_d = d
		if best < 0:
			return
		Game._prod_frame = -1
		var prod := Game.total_prod().to_float()
		var n0 := Game.levels[best]
		if not Game.buy(best, best_k):
			return
		bought = true
		_purchases += 1
		if floori(float(n0 + best_k) / FloorsData.TIER_SIZE) > floori(float(n0) / FloorsData.TIER_SIZE):
			_tiers_hit += 1
		if n0 == 0 or best_d >= USEFUL_GAIN * prod:
			_useful.append(_t)
		if not _first_floor.has(best):
			_first_floor[best] = _t
			_log("1er achat : étage %d (%s)" % [best, FLOOR_NAMES[best]])


## Améliorations : la moins chère abordable si elle coûte ≤ 30 % du stock.
func _buy_equipment() -> void:
	for e: Dictionary in EquipmentData.ITEMS:
		var id: String = e["id"]
		if Game.can_buy_equip(id) and Game.equip_cost(id).to_float() <= Game.ee.to_float() * 0.3:
			var lvl_before := Game.equip_level(id)
			if Game.buy_equip(id):
				_purchases += 1
				_useful.append(_t)   # un gadget compte toujours
				if lvl_before == 0:
					_log("1re amélioration : %s" % id)


## Un Dossier Prioritaire ? Pas tant que le fantôme du prochain patiente sur le côté (il passera à ton retour).
func _dossier_due() -> Dictionary:
	if Game.levels[Game.F_WORKSHOP] < 1:
		return {}
	var next := DossiersData.next_undone(Game.dossiers_done)
	if next.is_empty() or int(next["id"]) == _aside:
		return {}
	var pity := Game.FIRST_DOSSIER_PITY if Game.dossiers_done.is_empty() else Game.DOSSIER_PITY
	if Game.souls_since_dossier >= pity or randf() < Game.stat("rare_soul_chance"):
		return next
	return {}


## Un objet brisé (ou celui d'un dossier) part à l'Atelier : assemblage à la main (~3 s par fragment) si tu es là, sinon par
## le stagiaire assembleur (Game._process) ; la réparation tourne seule, puis l'âme est servie avec le bonus de réparation.
func _begin_job(item: int, emo: int, dossier: int) -> void:
	var frag := randi_range(3, 5)
	_job_emotion = emo
	_job_item = item
	Game.start_job(item, frag, emo, dossier)
	if randf() < SLIP_RATE:
		Game.job_slip()   # un fragment lâché à côté : pas de bonus Mains Douces
	_job_frags_left = frag
	_job_place_at = _t + 3.0
	_job_pending = true
	_job_extra = (1.0 + 0.5 * frag) * (2.0 if dossier >= 0 else 1.0)
	_job_start_t = _t


## Temps d'écoute du récit d'un dossier : le salut, puis trois phrases, chacune lue jusqu'au bout et suivie d'un clic.
func _story_secs(id: int) -> float:
	var secs := 2.0
	for ln: Variant in DossiersData.by_id(id).get("telling", []):
		secs += Counter.read_secs(String(ln)) + STORY_CLICK
	return secs


## Le fantôme du dossier `id` arrive au guichet (ou revient du côté) : son récit d'abord s'il ne l'a pas encore dit.
func _dossier_arrives(id: int) -> void:
	var d := DossiersData.by_id(id)
	if not Game.story_heard(id):
		_story_wait = id
		_story_t0 = _t
		_aside_t = 0.0
		return
	_begin_job(id, int(d["emotion"]), id)


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	var env_seed := OS.get_environment("ECON_SEED")
	_seed = int(env_seed) if env_seed != "" else randi() % 100000
	seed(_seed)
	_emo_rng.seed = _seed * 7919 + 13
	_choice = OS.get_environment("ECON_CHOICE") == "1"
	_old = OS.get_environment("ECON_OLD") == "1"
	if OS.get_environment("ECON_HOURS") != "":
		_hours = float(OS.get_environment("ECON_HOURS"))
	var mix := OS.get_environment("ECON_MIX").split(",")
	if mix.size() == 2:
		_mix_on = float(mix[0])
		_mix_off = float(mix[1])
	var ta := OS.get_environment("ECON_TIER_AWARE")
	_tier_aware = ta == "1" if ta != "" else FloorsData.TIER_SIZE <= 10
	var consts := (load("res://scripts/ui/counter.gd") as Script).get_script_constant_map()
	_story_aside = float(consts.get("STORY_ASIDE", -1.0))
	if _choice:
		SKILL_CAP = {}
	print("graine %d | jeu %s | paliers tous les %d niveaux (%s) | fantôme d'un dossier : %s" % [_seed,
		"mixte %s min / %s min" % [_mix_on, _mix_off] if _mix_off > 0.0 else "à la main", FloorsData.TIER_SIZE,
		"visés" if _tier_aware else "au fil de l'eau", "patiente sur le côté après %.0f s" % _story_aside if _story_aside > 0.0 else "attend au guichet"])
	Background.forced_phase = -1.0
	Background.phase = DecorData.CYCLE_START
	Game.dossier_restored.connect(func(id: int) -> void:
		_log("dossier %d/%d restauré (n°%d)" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size(), id])
		if Game.dossiers_done.size() >= DossiersData.DOSSIERS.size() and _dossier15 < 0.0:
			_dossier15 = _t)
	Game.capsule_dropped.connect(func() -> void:
		_capsules_seen += 1
		# elles attendent (11 déc. 2026) : ouvertes tout de suite si le joueur est là (CATCH_RATE), sinon plus tard, et
		# jamais en son absence (la boucle attend son retour au guichet)
		var later := randf_range(1.0, 7.0) if (_present() and randf() < CATCH_RATE) else randf_range(30.0, 180.0)
		if _capsule_at < 0.0 or _t + later < _capsule_at:
			_capsule_at = _t + later)
	Game.capsule_opened.connect(func(ee: BigNum, _pn: BigNum) -> void: _ee_caps += ee.to_float())
	Game.soul_served.connect(func(reward: BigNum, info: Dictionary) -> void:
		_ee_souls += reward.to_float()
		_chain_sum += Game.chain_mult(int(info.get("chain", 0)))
		_chain_n += 1.0)
	var next_soul := 24.0
	var checkpoints := [0.25, 0.5, 1.0, 2.0, 3.0, 5.0, 8.0]
	var ci := 0
	while _t < _hours * 3600.0:
		Game._prod_frame = -1   # chaque seconde simulée est une image : la production se recalcule (nuit, bonus de restauration)
		_ee_floors += Game.total_prod().to_float()
		# le récit gèle le rythme, le bonus et les capsules, du salut à la dernière phrase (Counter._begin_story)
		Game.story_reading = _story_wait >= 0 or _story_left > 0.0
		# présent, il répare à la main, l'Atelier ouvert : le stagiaire assembleur attend qu'il le referme (A-DECIDER 8 b)
		Game.assemble_hold = _present() and Game.has_job()
		Game._process(1.0)
		_t += 1.0
		Background.phase = fposmod(Background.phase + 1.0 / DecorData.CYCLE_SECONDS, 1.0)   # le cycle jour et nuit
		var here := _present()
		if _auto_at < 0.0 and _auto_ready():
			_auto_at = _t
			_log("automatique complet (poire, cornet, bras)")
		if _capsule_at >= 0.0 and _t >= _capsule_at and here:   # absent : elles attendent son retour
			_capsule_at = -1.0
			Game.open_capsule()
			if Game.capsules_waiting > 0:
				_capsule_at = _t + randf_range(1.0, 3.0)   # les autres du rang, l'une après l'autre
		var d := maxf(Game.spawn_delay_mult(), 0.2)
		if Game.has_job():
			if here:
				# assemblage manuel : un fragment toutes les 3 s ; la réparation avance ensuite dans Game._process
				while _job_frags_left > 0 and _t >= _job_place_at:
					if not bool(Game.current_job.get("assembled", false)):
						Game.job_piece_placed()
					_job_frags_left -= 1
					_job_place_at += 3.0
			elif not bool(Game.current_job.get("assembled", false)) and _auto_ready():
				# personne pour poser les fragments : le stagiaire assembleur, s'il est là et payé en Poussière
				if Game.auto_assemble_delay() < 0.0:
					_stall["assemblage"] += 1.0
				elif Game.auto_assemble_blocked():
					_stall["poussiere"] += 1.0
			_job_place_at = maxf(_job_place_at, _t)   # au retour, il reprend où il en est
		elif _job_pending:
			# réparation finie : l'âme est servie avec le bonus d'objet réparé (Counter._on_repair_finished, sans le bras)
			_job_pending = false
			Game.serve_soul({"emotion": _job_emotion, "impatient": false, "extra": _job_extra, "mistakes": 0, "item": _job_item})
			next_soul = _t + (2.0 if here else 1.2 * d)
		elif _story_left > 0.0:
			_story_left -= 1.0
			if _story_left <= 0.0:
				# récit fini : l'histoire est connue, son objet est trouvé, il se brise et part à l'Atelier
				Game.mark_story_heard(_story_id)
				_begin_job(_story_id, int(DossiersData.by_id(_story_id)["emotion"]), _story_id)
				_story_id = -1
		elif _story_wait >= 0:
			if here:
				_story_id = _story_wait
				_story_left = _story_secs(_story_wait)
				_story_wait = -1
			elif _auto_ready():
				_stall["recit"] += 1.0   # le guichet est arrêté tant qu'il attend au guichet
				if _story_aside > 0.0:
					# personne ne l'écoute, le guichet tourne seul : il patiente sur le côté, le guichet reprend (Counter.STORY_ASIDE)
					_aside_t += 1.0
					if _aside_t >= _story_aside + ASIDE_SAY:
						_aside = _story_wait
						_story_wait = -1
						next_soul = _t + 0.9 * d
		elif _t >= next_soul:
			if here and _aside >= 0:
				# de retour : le fantôme qui patientait sur le côté revient au guichet
				var back := _aside
				_aside = -1
				_dossier_arrives(back)
			elif here or _auto_ready():
				var emo := _next_emotion()
				Game.recycle_intruders(_removed())   # le tapis de cette âme : le Tri retire ses intrus
				var dos := _dossier_due()
				if not dos.is_empty():
					_dossier_arrives(int(dos["id"]))
				elif Game.levels[Game.F_WORKSHOP] >= 1 and randf() < Game.BROKEN_CHANCE:
					_begin_job(_item_for(emo), emo, -1)   # le bras ou la main l'attrape, il se brise
				elif here:
					Game.serve_soul({"emotion": emo, "impatient": false, "extra": 1.0, "mistakes": _mistakes(), "item": _item_for(emo)})
					next_soul = _t + _soul_period()
				else:
					var p := _afk_period()
					Game.serve_soul({"emotion": emo, "impatient": p * Game.patience_rate() > Counter.PATIENCE_TIME, "extra": 1.0,
						"mistakes": 0, "item": _item_for(emo), "by_arm": true})
					next_soul = _t + p
			else:
				_noauto_away += 1.0
		if int(_t) % 5 == 0:
			_ee_afk += 5.0 * _afk_soul_rate()
			if here:
				_buy_floors()
				_buy_equipment()
				_buy_skills()
		if _vault < 0.0 and Game.can_open_vault():
			_vault = _t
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
			var ratio := (main_cum - _last_main) / maxf(afk_cum - _last_afk, 1e-9)
			_ratios.append(ratio)
			print("         main / AFK sur l'intervalle : ×%.2f" % ratio)
			_last_main = main_cum
			_last_afk = afk_cum
			ci += 1
	print("--- chronologie des premiers achats")
	for e in _events:
		print(e)
	print("âmes servies sur %.0f h : %d | réparations : %d | TK possibles: %d | PN : %s" % [_hours, Game.souls_served, Game.jobs_done, Game.tk_preview(), Game.pn.format()])
	print("capsules : %d tombées, %d ouvertes | objets différents rendus : %d | erreurs : %d" % [_capsules_seen, Game.capsules_opened, Game.returned_items.size(), Game.mistakes_total])
	if _mix_off > 0.0:
		print("guichet arrêté en ton absence : récit %.0f min | assemblage %.0f min | Poussière %.0f min | absent sans automatique : %.0f min" % [
			_stall["recit"] / 60.0, _stall["assemblage"] / 60.0, _stall["poussiere"] / 60.0, _noauto_away / 60.0])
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
	var floors: Array = []
	for i in FloorsData.FLOORS.size():
		floors.append(float(_first_floor.get(i, -1.0)))
	print("RESUME ", JSON.stringify({
		"seed": _seed, "mix": [_mix_on, _mix_off], "tier": FloorsData.TIER_SIZE, "tier_aware": _tier_aware,
		"aside": _story_aside, "floors": floors, "dossier15": _dossier15, "vault": _vault, "auto_at": _auto_at,
		"stall": _stall, "noauto_away": _noauto_away, "useful": _useful, "purchases": _purchases, "tiers_hit": _tiers_hit,
		"ratios": _ratios, "souls": Game.souls_served, "hours": _hours,
	}))
	get_tree().quit()


const FLOOR_NAMES := ["Sous-sol", "RDC (tri)", "Atelier", "Tubes", "Archives", "Rêves", "Amours", "Direction"]
