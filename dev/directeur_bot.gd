extends Node
## Joueur virtuel des commandes du Directeur (headless) : la boucle de `econ_bot.gd` (version de main du 11 déc. 2026,
## mêmes hypothèses : joueur actif au guichet, étages « au meilleur retour », améliorations ≤ 30 % du stock, compétences
## les moins chères), plus les commandes, remplies comme le ferait un joueur qui les lit :
##   émotion, Bourse : il choisit en salle d'attente l'âme demandée (ou la mieux cotée) quand il y en a une ;
##   nuit : les âmes de nuit passent selon le vrai tirage (SpiritRoster, poids de nuit de Game.soul_weight) ;
##   papillon : il le raccompagne la nuit venue ; formulaires, archives : il joue le mini-jeu quand l'enseigne est là
##   (toutes les 15 âmes, Game.SIGN_EVERY), ce qui lui prend ~30 s de guichet ;
##   capsules : il en ouvre 95 % au lieu de 70 % tant qu'une commande en demande ;
##   sans erreur, Rythme, Affinité, réparations : son jeu ordinaire (erreurs ; il pose un fragment toutes les 3 s, le
##   stagiaire assembleur aussi quand il l'a).
## Sans commande (ORDERS=0), il ne joue aucun mini-jeu (comme econ_bot).
##
## Mesure, jusqu'à l'ouverture du coffre (au-delà, le joueur choisit sa fin et l'économie change), cinq façons de dire
## « il se passe quelque chose » ; pour chacune, la plus longue attente et celles de plus de 10 min :
##   achats       : un achat utile d'Éclats, comme le bot de l'économie (nouvel étage, niveau qui monte la production
##                  d'au moins 3 %, amélioration) ;
##   nouveautés   : du neuf (nouvel étage, amélioration, compétence, dossier restauré) ; les niveaux d'étage achetés en
##                  routine n'en sont pas : c'est l'attente que voit le joueur entre deux choses nouvelles ;
##   rien à faire : les nouveautés, plus les commandes (une commande en cours occupe : on la remplit) ;
##   jalons       : les grandes étapes seulement (nouvel étage, dossier restauré), sans les achats de routine ;
##   jalons_cmd   : les jalons, plus les commandes.
## Avec et sans commandes, à graine égale : « jalons » contre « jalons_cmd » (et « nouveautés » contre « rien à faire »),
## c'est l'attente que les commandes remplissent ; les dates des étages et du coffre disent ce que leurs primes changent.
## Mesure du 11 déc. 2026 (graines 1 à 8) : après l'ouverture des Tubes, sans commandes, 1 à 6 attentes de plus de
## 10 min sans jalon par partie (la plus longue 22 min) ; avec, aucune attente de plus de 10 min sans jalon ni commande.
## Coffre ouvrable en 137,6 min de moyenne sans, 137,2 avec (± 15 min d'une graine à l'autre) ; 8,4 commandes honorées en moyenne avant le coffre.
## Variables d'environnement : ORDERS (1 : commandes, défaut ; 0 : sans), BOT_SEED (graine, défaut 1), BOT_HOURS (défaut 8).
## Lancer : godot --headless --path . res://dev/directeur_bot.tscn

const CATCH_RATE := 0.7     # part des capsules qu'un joueur présent ouvre à temps
const CATCH_ORDER := 0.95   # … quand une commande en demande
const SLIP_RATE := 0.1      # part des réparations avec un faux pas (fragment lâché hors de sa place)
const USEFUL_GAIN := 0.03   # un lot d'étages « utile » : +3 % de production au moins (comme le bot de l'économie)
const IDLE_REPORT := 600.0  # attentes signalées : plus de 10 min
const MINIGAME_TIME := 30.0 # secondes de guichet prises par un mini-jeu

var _hours: float = 8.0
var _orders_on: bool = true
var _t: float = 0.0
var _events: Array[String] = []
var _job_frags_left: int = 0
var _job_place_at: float = 0.0
var _job_pending: bool = false
var _job_extra: float = 1.0
var _job_emotion: int = 0
var _job_item: int = 0
var _capsule_at: float = -1.0
var _emo_rng := RandomNumberGenerator.new()
var _queue: Array[int] = []           # émotions de la salle d'attente
var _toward := {"formulaires": 0, "fiche": 0}   # âmes servies depuis le dernier signe de chaque sorte
var _moth_done: bool = false          # papillon déjà raccompagné cette nuit
var _night_since: float = -1.0
# mesure (voir l'en-tête)
const METRICS := ["achats", "nouveautes", "rien_a_faire", "jalons", "jalons_cmd"]
const ALL := ["achats", "nouveautes", "rien_a_faire", "jalons", "jalons_cmd"]   # un étage neuf
const MILESTONE := ["nouveautes", "rien_a_faire", "jalons", "jalons_cmd"]      # un dossier restauré
const EQUIP := ["achats", "nouveautes", "rien_a_faire"]                        # une amélioration
const NEWS := ["nouveautes", "rien_a_faire"]                                   # une compétence
const ORDER := ["rien_a_faire", "jalons_cmd"]                                  # une commande (arrivée, en cours, honorée)
var _hit := {}                        # mesure -> il s'est passé quelque chose cette seconde
var _run := {}                        # mesure -> durée de l'attente en cours (s)
var _best := {}                       # mesure -> [durée, fin] de la plus longue
var _long := {}                       # mesure -> [[durée, fin], …] des attentes de plus de 10 min
var _orders_in: int = 0
var _orders_log: Array[String] = []
var _order_t0: float = 0.0
var _order_time: float = 0.0          # temps total passé avec une commande en cours


func _log(txt: String) -> void:
	_events.append("%6.2f h  %s" % [_t / 3600.0, txt])


func _soul_period() -> float:
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var n := Game.belt_count()
	var decoys := n - 1
	var far := decoys - mini(roundi(decoys * Game.similar_ratio()), 14)
	var n_eff := n - mini(Game.magnet_removal(decoys), far)
	var belt_len := n_eff * maxf(132.0, 800.0 / n_eff)
	var v := Game.belt_max_speed()
	var accel := Game.belt_accel_rate()
	var over := 1.2 * d
	var clue := 1.92 * 42.0 / 60.0 * (1.0 - Game.stat("reveal_chance"))
	var dist := pow(maxf(belt_len - 648.0, 0.0), 2.0) / (2.0 * belt_len)
	var scroll := dist / (0.8 * v) + 1.5 / accel
	var scan := 2.0 + 0.3 * (n_eff - 1)
	if Game.stat("skip_vague") > 0.0:
		clue *= 0.55
	var best := over + clue + maxf(scan, scroll) + 0.3 * minf(scan, scroll)
	var acc := Game.arm_accuracy()
	if acc > 0.0:
		var arm_t := over + clue + belt_len / 2.0 / v + 1.5 / accel + (1.0 - acc) * (scan + 2.0 + belt_len / v * 0.3)
		best = minf(best, arm_t)
	return best + 2.5 * _error_rate()


func _error_rate() -> float:
	var e := 0.05 + 0.25 * Game.similar_ratio() * (0.5 if Game.arm_accuracy() > 0.0 else 1.0)
	return e * (0.7 if Game.stat("skip_vague") > 0.0 else 1.0)


func _removed() -> int:
	var decoys := Game.belt_count() - 1
	var far := decoys - mini(roundi(decoys * Game.similar_ratio()), 14)
	return mini(Game.magnet_removal(decoys), far)


func _draw_emotion(prev: int) -> int:
	if Game.levels[Game.F_LOVE] >= 1 and prev >= 0 and _emo_rng.randf() < 0.45:
		return Game.partner_of(prev)
	return _emo_rng.randi() % 4


func _order_kind() -> String:
	return String(Game.orders.active.get("kind", ""))


## L'âme qui passe : la première de la salle d'attente, sauf si une commande fait choisir (émotion demandée, cours haut).
func _next_emotion() -> int:
	var cap := Game.waiting_capacity()
	var kind := _order_kind()
	if cap <= 0 or not kind in ["emotion", "bourse"]:
		if cap <= 0:
			_queue.clear()
		if _queue.is_empty():
			return _draw_emotion(Game.last_emotion)
		var first := _queue[0]
		_queue.remove_at(0)
		return first
	while _queue.size() < cap:
		_queue.append(_draw_emotion(_queue[_queue.size() - 1] if not _queue.is_empty() else Game.last_emotion))
	var pick := 0
	if kind == "emotion":
		pick = maxi(_queue.find(int(Game.orders.active["emotion"])), 0)
	else:
		var best := -1.0
		for i in _queue.size():
			var m := Game.market_mult(_queue[i])
			if m > best + 1e-9:
				best = m
				pick = i
	var out := _queue[pick]
	_queue.remove_at(pick)
	return out


## Personnage de l'âme : une âme de nuit selon le vrai tirage (poids de nuit), sinon « » (le reste ne compte pas ici).
func _perso_for(emo: int) -> String:
	var pool: Array = SpiritRoster.BY_EMOTION[clampi(emo, 0, 3)]
	var total := 0.0
	var night := 0.0
	for id: String in pool:
		var w := Game.soul_weight(id)
		total += w
		if id in Game.NIGHT_SOULS:
			night += w
	if total <= 0.0 or randf() >= night / total:
		return ""
	for id: String in pool:
		if id in Game.NIGHT_SOULS:
			return id
	return ""


func _item_for(emo: int) -> int:
	return int(ItemsData.items_for_emotion(emo).pick_random())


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


var SKILL_CAP := {"salle_attente": 0}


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
			_mark(NEWS)
			if Game.skill_level(best) == 1:
				_log("compétence : %s" % best)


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
		Game.job_slip()
	_job_frags_left = frag
	_job_place_at = _t + 3.0
	return true


## Il se passe quelque chose cette seconde, pour ces mesures-là.
func _mark(metrics: Array) -> void:
	for m: String in metrics:
		_hit[m] = true


## Les mini-jeux qu'un joueur joue pour sa commande ; renvoie le temps de guichet pris.
func _play_for_order() -> float:
	var kind := _order_kind()
	if kind in ["formulaires", "fiche"] and int(_toward[kind]) >= Game.SIGN_EVERY:
		_toward[kind] = 0
		Game.minigame_reward(kind, randf_range(0.55, 1.0) if kind == "formulaires" else 1.0)
		return MINIGAME_TIME
	if kind == "papillon" and Game.is_night() and not _moth_done and _night_since >= 0.0 and _t - _night_since >= 15.0:
		_moth_done = true
		Game.minigame_reward("papillon", randf_range(0.6, 1.0))
		return MINIGAME_TIME
	return 0.0


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	_orders_on = OS.get_environment("ORDERS") != "0"
	var sd := OS.get_environment("BOT_SEED")
	seed(int(sd) if sd != "" else 1)
	var hours := OS.get_environment("BOT_HOURS")
	if hours != "":
		_hours = float(hours)
	Game.from_dict({})
	_emo_rng.seed = randi()
	Background.forced_phase = -1.0
	Background.phase = DecorData.CYCLE_START
	Narrator.set_process(false)
	for m: String in METRICS:
		_hit[m] = false
		_run[m] = 0.0
		_best[m] = [0.0, 0.0]
		_long[m] = []
	Game.dossier_restored.connect(func(id: int) -> void:
		_mark(MILESTONE)
		_log("dossier %d/%d restauré (n°%d)" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size(), id]))
	Game.capsule_dropped.connect(func() -> void:
		if randf() < (CATCH_ORDER if _order_kind() == "capsules" else CATCH_RATE):
			_capsule_at = _t + randf_range(1.0, 7.0))
	Game.equipment_changed.connect(func() -> void: _mark(EQUIP))
	Game.orders.arrived.connect(func(_o: Dictionary) -> void:
		_mark(ORDER)
		_orders_in += 1
		_order_t0 = _t)
	Game.orders.completed.connect(func(o: Dictionary, paid: Dictionary) -> void:
		_mark(ORDER)
		_order_time += _t - _order_t0
		var p: String = ("{ee} %s" % (paid["ee"] as BigNum).format()) if not (paid["ee"] as BigNum).is_zero() \
			else (("{pn} %s" % (paid["pn"] as BigNum).format()) if not (paid["pn"] as BigNum).is_zero() else "{tk} %d" % int(paid["tk"]))
		var calm := Game.total_prod().to_float() / maxf(Game.buff_mult_val, 1.0)   # hors « Restauré », passager
		var secs := (paid["ee"] as BigNum).to_float() / maxf(calm, 1e-9)
		_orders_log.append("%6.2f h  %-11s %3d en %4.1f min  prime %s%s" % [_t / 3600.0, String(o["kind"]), int(o["goal"]),
			(_t - _order_t0) / 60.0, p, (" (%.0f s de production)" % secs) if not (paid["ee"] as BigNum).is_zero() else ""]))
	Game.soul_served.connect(func(_r: BigNum, _info: Dictionary) -> void:
		for k: String in _toward:
			var floor_i := Game.F_DIRECTION if k == "formulaires" else Game.F_ARCHIVES
			if Game.levels[floor_i] >= 1:
				_toward[k] = int(_toward[k]) + 1)
	var next_soul := 24.0
	var vault_t := -1.0
	var first_floor := {}
	var floor_names := ["Sous-sol", "RDC (tri)", "Atelier", "Tubes", "Archives", "Rêves", "Amours", "Direction"]
	while _t < _hours * 3600.0:
		for m: String in METRICS:
			_hit[m] = false
		Game._prod_frame = -1
		Game.assemble_hold = Game.has_job()   # il répare à la main, l'Atelier ouvert : le stagiaire assembleur attend (A-DECIDER 8 b)
		Game._process(1.0)
		_t += 1.0
		Background.phase = fposmod(Background.phase + 1.0 / DecorData.CYCLE_SECONDS, 1.0)
		if Game.is_night():
			if _night_since < 0.0:
				_night_since = _t
		else:
			_night_since = -1.0
			_moth_done = false
		if _orders_on:
			Game.orders.try_issue(true)
		if _capsule_at >= 0.0 and _t >= _capsule_at:
			_capsule_at = -1.0
			Game.open_capsule()
		if Game.has_job():
			while _job_frags_left > 0 and _t >= _job_place_at:
				if not bool(Game.current_job.get("assembled", false)):
					Game.job_piece_placed()
				_job_frags_left -= 1
				_job_place_at += 3.0
		elif _job_pending:
			_job_pending = false
			Game.serve_soul({"emotion": _job_emotion, "impatient": false, "extra": _job_extra, "mistakes": 0, "item": _job_item,
				"perso": _perso_for(_job_emotion)})
			next_soul = _t + 2.0
		elif _t >= next_soul:
			var busy := _play_for_order() if _orders_on else 0.0
			if busy > 0.0:
				next_soul = _t + busy
			else:
				var emo := _next_emotion()
				Game.recycle_intruders(_removed())
				if _start_job(emo):
					_job_pending = true
					var job := Game.current_job
					_job_extra = (1.0 + 0.5 * int(job["fragments"])) * (2.0 if int(job["dossier"]) >= 0 else 1.0)
				else:
					Game.serve_soul({"emotion": emo, "impatient": false, "extra": 1.0, "mistakes": _mistakes(), "item": _item_for(emo),
						"perso": _perso_for(emo)})
					next_soul = _t + _soul_period()
		if int(_t) % 5 == 0:
			var bought := true
			while bought:
				bought = false
				var best := -1
				var best_pay := INF
				var best_d := 0.0
				for i in Game.levels.size():
					if not Game.can_buy(i, 1):
						continue
					var cost := Game.floor_cost(i, 1).to_float()
					var d := float(FloorsData.FLOORS[i]["base_prod"]) * Game.extra_mult() * ((Game.levels[i] + 1) * Game.tier_mult(Game.levels[i] + 1) - Game.levels[i] * Game.tier_mult(Game.levels[i]))
					var pay := cost / maxf(d, 1e-9)
					if pay < best_pay:
						best_pay = pay
						best = i
						best_d = d
				Game._prod_frame = -1
				var prod := Game.total_prod().to_float()
				var n0 := Game.levels[best] if best >= 0 else 0
				if best >= 0 and Game.buy(best, 1):
					bought = true
					if n0 == 0:
						_mark(ALL)            # un nouvel étage : du neuf
					elif best_d >= USEFUL_GAIN * prod:
						_mark(["achats"])     # +3 % de production : un achat utile, pas une nouveauté
					if not first_floor.has(best):
						first_floor[best] = _t
						_log("1er achat : étage %d (%s)" % [best, floor_names[best]])
			for e: Dictionary in EquipmentData.ITEMS:
				var id: String = e["id"]
				if Game.can_buy_equip(id) and Game.equip_cost(id).to_float() <= Game.ee.to_float() * 0.3:
					var lvl_before := Game.equip_level(id)
					if Game.buy_equip(id) and lvl_before == 0:
						_log("1re amélioration : %s" % id)
			_buy_skills()
		if vault_t < 0.0 and Game.can_open_vault():
			vault_t = _t
			_log("COFFRE ouvrable (15 dossiers + Direction)")
		_measure()
		if vault_t >= 0.0:
			break   # le joueur ouvre le coffre : la suite est une autre économie (fin, réincarnations)
	_report(first_floor, vault_t, floor_names)
	get_tree().quit()


## Attentes en cours : chaque mesure repart de zéro quand il s'y passe quelque chose ; « rien à faire » aussi tant
## qu'une commande est en cours (on la remplit).
func _measure() -> void:
	if Game.orders.has_order():
		_mark(ORDER)
	for m: String in METRICS:
		if _hit[m]:
			_close(m)
		else:
			_run[m] = float(_run[m]) + 1.0


func _close(m: String) -> void:
	var length := float(_run[m])
	_run[m] = 0.0
	var best: Array = _best[m]
	if length > float(best[0]):
		best[0] = length
		best[1] = _t
	if length >= IDLE_REPORT:
		(_long[m] as Array).append([length, _t])


func _fmt_gaps(gaps: Array) -> String:
	var out: Array[String] = []
	for g: Array in gaps:
		out.append("%.0f min (%.2f→%.2f h)" % [float(g[0]) / 60.0, (float(g[1]) - float(g[0])) / 3600.0, float(g[1]) / 3600.0])
	return ", ".join(out) if not out.is_empty() else "aucune"


func _report(first_floor: Dictionary, vault_t: float, floor_names: Array) -> void:
	for m: String in METRICS:
		_close(m)
	print("=== directeur_bot : commandes %s, graine %s, %.0f h" % ["OUI" if _orders_on else "NON", OS.get_environment("BOT_SEED"), _hours])
	var fl: Array[String] = []
	for i in floor_names.size():
		fl.append("%s %s" % [floor_names[i], ("%.0f min" % (float(first_floor[i]) / 60.0)) if first_floor.has(i) else "—"])
	print("étages (1er achat) : ", ", ".join(fl))
	print("coffre ouvrable : %s | dossiers : %d | âmes : %d | production finale %s EE/s" % [
		("%.0f min" % (vault_t / 60.0)) if vault_t >= 0.0 else "non", Game.dossiers_done.size(), Game.souls_served, Game.total_prod().format()])
	var titles := {"achats": "achats (achat utile d'Éclats)",
		"nouveautes": "nouveautés (étage neuf, amélioration, compétence, dossier)",
		"rien_a_faire": "rien à faire (nouveautés ou commande)",
		"jalons": "jalons (étage neuf, dossier)",
		"jalons_cmd": "jalons ou commande"}
	for m: String in METRICS:
		print("%s : plus longue attente %.0f min (finie à %.2f h) ; > 10 min : %s" % [titles[m],
			float(_best[m][0]) / 60.0, float(_best[m][1]) / 3600.0, _fmt_gaps(_long[m])])
	if _orders_on:
		if Game.orders.has_order():
			_order_time += _t - _order_t0
		print("commandes : %d arrivées, %d honorées, %.0f %% du temps avec une commande en cours%s" % [
			_orders_in, Game.orders.done, 100.0 * _order_time / maxf(_t, 1.0),
			(" ; en cours à la fin : %s %d/%d depuis %.1f min" % [_order_kind(), int(Game.orders.active["count"]),
				int(Game.orders.active["goal"]), (_t - _order_t0) / 60.0]) if Game.orders.has_order() else ""])
		for line in _orders_log:
			print("   ", line)
	print("--- chronologie")
	for e in _events:
		print(e)
	var res := {"orders": _orders_on, "seed": OS.get_environment("BOT_SEED"),
		"vault_min": snappedf(vault_t / 60.0, 0.1) if vault_t >= 0.0 else -1.0, "orders_done": Game.orders.done}
	for m: String in METRICS:
		res[m + "_max_min"] = snappedf(float(_best[m][0]) / 60.0, 0.1)
		res[m + "_long"] = (_long[m] as Array).size()
	print("RESUME %s" % JSON.stringify(res))
