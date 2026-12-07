extends Node
## État global et règles du jeu (autoload « Game »). Contrat de l'API : docs/CONTRAT.md.

signal floor_bought(index: int)
signal soul_served(reward: BigNum, info: Dictionary)
signal job_started(job: Dictionary)
signal repair_finished(job: Dictionary, summary: Dictionary)
signal dossier_restored(id: int)
signal prestiged(tk_gained: int)
signal cosmic_done(se_gained: int)
signal event_fired(key: String)
signal ending_chosen(choice: String)
signal equipment_changed
signal job_cancelled                       # le travail en cours est abandonné (prestige / cycle cosmique) : la vue de l'atelier doit se vider
signal job_piece_auto(job: Dictionary)     # le stagiaire assembleur a posé un fragment tout seul

# Indices des étages (voir FloorsData.FLOORS)
const F_COUNTER := 0
const F_SORT := 1
const F_WORKSHOP := 2
const F_TUBES := 3
const F_ARCHIVES := 4
const F_MARKET := 5
const F_LOVE := 6
const F_DIRECTION := 7

const STAT_DEFAULTS := {
	"prod_mult": 1.0, "reward_mult": 1.0, "patience_grace": 0.0,
	"spawn_delay_mult": 1.0, "reveal_chance": 0.0, "auto_pick_level": 0.0,
	"repair_cost_mult": 1.0, "repair_speed_mult": 1.0, "combo_max": 1.0,
	"rare_soul_chance": 0.006, "double_stamp_chance": 0.0, "grind_unclaimed": 0.0,
	"compound_rate": 0.0, "all_floors_bonus": 0.0, "catharsis": 0.0,
	"pn_gain_mult": 1.0, "tk_gain_mult": 1.0,
	"belt_speed_mult": 1.0, "belt_auto": 0.0, "belt_accel": 0.0, "ear_level": 0.0, "arm_level": 0.0,
	"insist_mult": 1.0, "mistake_penalty": 0.2, "labels_always": 0.0,
	"auto_assemble": 0.0,
}
const COMBO_WINDOW := 15.0
const MARKET_PERIOD := 240.0
const BROKEN_CHANCE := 0.22
const HIDDEN_BRANCH_DOSSIERS := 5
const COSMIC_TK_STEP := 20.0
const MANUAL_PROD_SECONDS := 0.5   # une âme servie rapporte 0,5 s de production (réglage d'équilibrage)
const BELT_BASE_SPEED := 60.0   # px/s, tapis tenu, sans amélioration
const DOSSIER_PITY := 140      # un Dossier Prioritaire est garanti au bout de tant d'âmes ordinaires
const FIRST_DOSSIER_PITY := 40  # le premier arrive vite (dès l'Atelier) : c'est l'entrée dans l'histoire
const RECENT_SOULS_MAX := 40
const SOUL_MILESTONES := [10, 50, 100, 250, 500, 1000, 2500]

# --- État sauvegardé ---------------------------------------------------------
var ee: BigNum = BigNum.zero()           # Éclats d'Éther
var ee_run: BigNum = BigNum.zero()       # cumulés sur la run (base du prestige)
var ee_lifetime: BigNum = BigNum.zero()
var pn: BigNum = BigNum.from_float(8.0)  # Poussière de Nostalgie
var tk: int = 0                          # Tampons Karmiques
var tk_cycle: int = 0                    # TK gagnés depuis le dernier cycle cosmique
var se: int = 0                          # Sceaux d'Éternité
var se_lifetime: int = 0
var prestige_count: int = 0
var cosmic_count: int = 0
var rules: Dictionary = {}               # id -> niveau
var equipment: Dictionary = {}           # id -> niveau (améliorations du guichet, achetées en EE)
var eggs_found: Array[String] = []       # curiosités découvertes sur l'interface
var ending: String = ""                  # "", "door" ou "director"
var memos_seen: Array[String] = []
var events_fired: Array[String] = []
var recent_souls: Array[Dictionary] = []
var levels: Array[int] = []
var skills: Dictionary = {}              # id -> niveau
var dossiers_done: Array[int] = []
var stories_heard: Array[int] = []       # dossiers dont le fantôme a déjà raconté son histoire au guichet (jamais rejouée)
var story_reading: bool = false          # session : un fantôme de dossier raconte son histoire (rythme et bonus gelés)
var current_job: Dictionary = {}
var souls_served: int = 0
var jobs_done: int = 0
var souls_since_dossier: int = 0
var buy_amount: int = 1
# statistiques de service (récapitulatif)
var playtime: float = 0.0
var mistakes_total: int = 0
var best_combo: int = 0
var cat_pets: int = 0
var tickles: int = 0
var arm_grabs: int = 0
var belt_distance: float = 0.0     # pixels parcourus par le tapis

# --- État de session (non sauvegardé) ----------------------------------------
var unspent_secs: float = 0.0
var combo: int = 0
var combo_timer: float = 0.0
var chain: int = 0
var last_emotion: int = -1
var buff_left: float = 0.0
var buff_mult_val: float = 1.0
var play_clock: float = 0.0

var cat_cooldown: float = 0.0            # délai avant de pouvoir caresser de nouveau le chat de bureau
var _stats: Dictionary = {}
var _auto_t: float = 0.0                 # chrono du stagiaire assembleur
var _stats_dirty: bool = true
var _prod_cache: BigNum = BigNum.zero()
var _prod_frame: int = -1


func _ready() -> void:
	levels.resize(FloorsData.FLOORS.size())


func _process(delta: float) -> void:
	play_clock += delta
	if SaveManager.autosave_enabled:
		playtime += delta
	cat_cooldown = maxf(cat_cooldown - delta, 0.0)
	unspent_secs += delta
	# le rythme ne s'use ni pendant qu'un objet est à l'Atelier (la réparation dure 3 s ou plus), ni pendant la lecture d'une histoire
	if combo_timer > 0.0 and not has_job() and not story_reading:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
	if buff_left > 0.0 and not story_reading:
		buff_left -= delta
		if buff_left <= 0.0:
			buff_mult_val = 1.0
	add_ee(total_prod().mul_f(delta))
	_tick_repair(delta)


func add_ee(v: BigNum) -> void:
	ee = ee.add(v)
	ee_run = ee_run.add(v)
	ee_lifetime = ee_lifetime.add(v)


func add_pn(v: BigNum) -> void:
	pn = pn.add(v)


# --- Stats -------------------------------------------------------------------

func stat(key: String) -> float:
	if _stats_dirty:
		_rebuild_stats()
	return _stats.get(key, STAT_DEFAULTS.get(key, 0.0))


func _rebuild_stats() -> void:
	_stats = STAT_DEFAULTS.duplicate()
	for id: String in skills:
		var lvl := int(skills[id])
		if lvl <= 0:
			continue
		for fx: Dictionary in SkillsData.by_id(id).get("effects", []):
			_apply_effect(fx["stat"], fx["mode"], float(fx["per_level"]), lvl)
	for eid: String in equipment:
		var el := int(equipment[eid])
		if el <= 0:
			continue
		for fx: Dictionary in EquipmentData.by_id(eid).get("effects", []):
			_apply_effect(fx["stat"], fx["mode"], float(fx["per_level"]), el)
	for rid: String in rules:
		var rl := int(rules[rid])
		if rl <= 0:
			continue
		for fx: Dictionary in RulesData.by_id(rid).get("effects", []):
			_apply_effect(fx["stat"], fx["mode"], float(fx["per_level"]), rl)
	for did in dossiers_done:
		var b: Dictionary = DossiersData.by_id(did).get("bonus", {})
		if not b.is_empty():
			_apply_effect(b["stat"], b["mode"], float(b["value"]), 1)
	_stats_dirty = false


func _apply_effect(key: String, mode: String, v: float, lvl: int) -> void:
	if not _stats.has(key):
		return
	if mode == "add":
		_stats[key] += v * lvl
	else:
		_stats[key] *= pow(v, lvl)


func invalidate() -> void:
	_stats_dirty = true
	_prod_frame = -1


# --- Production --------------------------------------------------------------

## Bonus de production par Tampon Karmique (+3 %, ramené de 5 % après simulation : le 1er prestige donnait ×5,5).
const TK_BONUS := 0.03


func global_mult() -> float:
	return 1.0 + tk * TK_BONUS


func tier_mult(n: int) -> float:
	return pow(2.0, floori(n / float(FloorsData.TIER_SIZE)))


func floor_prod(i: int) -> BigNum:
	var n := levels[i]
	if n <= 0:
		return BigNum.zero()
	var base: float = FloorsData.FLOORS[i]["base_prod"]
	return BigNum.from_float(base * n * tier_mult(n))


func owned_floors() -> int:
	var c := 0
	for n in levels:
		if n >= 1:
			c += 1
	return c


func compound_rate() -> float:
	var r := stat("compound_rate")
	if levels[F_ARCHIVES] >= 1:
		r += 0.01 + 0.0025 * (levels[F_ARCHIVES] - 1)
	return r


## Bonus des Archives : intérêts composés sur les EE non dépensés (jusqu'à +100 %).
func compound_bonus() -> float:
	return minf(1.0, unspent_secs / 60.0 * compound_rate())


func extra_mult() -> float:
	var m := global_mult() * stat("prod_mult") * (1.0 + compound_bonus()) * buff_mult_val
	m *= 1.0 + stat("all_floors_bonus") * maxi(owned_floors() - 1, 0)
	return m


func total_prod() -> BigNum:
	var frame := Engine.get_process_frames()
	if frame == _prod_frame:
		return _prod_cache
	var total := BigNum.zero()
	for i in levels.size():
		total = total.add(floor_prod(i))
	_prod_cache = total.mul_f(extra_mult())
	_prod_frame = frame
	return _prod_cache


# --- Achats d'étages ---------------------------------------------------------

func is_unlocked(i: int) -> bool:
	return i == 0 or levels[i - 1] >= 1


## Coût d'achat de `count` niveaux d'un coup (somme géométrique).
func floor_cost(i: int, count: int) -> BigNum:
	var data: Dictionary = FloorsData.FLOORS[i]
	var r: float = data["cost_r"]
	var base: float = float(data["base_cost"]) * FloorsData.COST_SCALE
	var log10_cost := log(base) / BigNum.LN10 \
		+ levels[i] * log(r) / BigNum.LN10 \
		+ log((pow(r, count) - 1.0) / (r - 1.0)) / BigNum.LN10
	return BigNum.pow10(log10_cost)


## Nombre de niveaux achetés d'un coup : le lot choisi, ou (mode Max = 0) le plus grand nombre abordable (au moins 1).
func buy_count(i: int) -> int:
	if buy_amount > 0:
		return buy_amount
	if not is_unlocked(i) or not ee.gte(floor_cost(i, 1)):
		return 1
	var lo := 1
	var hi := 2
	while hi < 100000 and ee.gte(floor_cost(i, hi)):
		lo = hi
		hi *= 2
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if ee.gte(floor_cost(i, mid)):
			lo = mid
		else:
			hi = mid
	return lo


func can_buy(i: int, count: int) -> bool:
	return is_unlocked(i) and ee.gte(floor_cost(i, count))


func buy(i: int, count: int) -> bool:
	if not can_buy(i, count):
		return false
	ee = ee.sub(floor_cost(i, count))
	var first := levels[i] == 0
	levels[i] += count
	unspent_secs = 0.0
	invalidate()
	floor_bought.emit(i)
	if first:
		fire("floor_%d" % i)
		if i == F_MARKET:
			get_tree().create_timer(30.0).timeout.connect(func() -> void: fire("market"))
	return true


# --- Effets d'étages ---------------------------------------------------------

## Multiplicateur du délai entre deux âmes (Tubes Pneumatiques : -50 %).
func spawn_delay_mult() -> float:
	var m := stat("spawn_delay_mult")
	if levels[F_TUBES] >= 1:
		m *= 0.5
	return m


## Bourse des Rêves Oubliés : valeur courante d'une émotion (0.5 .. 1.5), 1 si l'étage n'est pas acheté.
func market_mult(emotion: int) -> float:
	if levels[F_MARKET] < 1 or emotion < 0:
		return 1.0
	return 1.0 + 0.5 * sin(play_clock * TAU / MARKET_PERIOD + emotion * TAU / 4.0)


## Émotion compatible (Joie↔Espoir, Regret↔Fierté).
static func partner_of(emotion: int) -> int:
	return 3 - emotion


func chain_cap() -> int:
	return mini(2 + floori(levels[F_LOVE] / 5.0), 8)


# --- Curiosités (easter eggs) et chat de bureau --------------------------------

func egg_found(id: String) -> bool:
	return id in eggs_found


## Note une curiosité ; renvoie true si c'est la première fois (récompense : 10 s de production).
func find_egg(id: String) -> bool:
	if id in eggs_found:
		return false
	eggs_found.append(id)
	add_ee(total_prod().mul_f(10.0).add(BigNum.from_float(5.0)))
	return true


## Caresse le chat de bureau : un peu d'EE, avec un délai de récupération.
func pet_cat() -> BigNum:
	if cat_cooldown > 0.0 or equip_level("chat") < 1:
		return BigNum.zero()
	cat_cooldown = 18.0
	cat_pets += 1
	var gain := total_prod().mul_f(4.0 * equip_level("chat")).add(BigNum.from_float(3.0 * equip_level("chat")))
	add_ee(gain)
	return gain


# --- Équipement du guichet ---------------------------------------------------

func equip_level(id: String) -> int:
	return int(equipment.get(id, 0))


func equip_cost(id: String) -> BigNum:
	var e: Dictionary = EquipmentData.by_id(id)
	if e.is_empty():
		return BigNum.zero()
	return BigNum.from_float(float(e["cost_base"]) * pow(float(e["cost_r"]), equip_level(id)))


func can_buy_equip(id: String) -> bool:
	var e: Dictionary = EquipmentData.by_id(id)
	return not e.is_empty() and equip_level(id) < int(e["max_level"]) and ee.gte(equip_cost(id))


func buy_equip(id: String) -> bool:
	if not can_buy_equip(id):
		return false
	ee = ee.sub(equip_cost(id))
	equipment[id] = equip_level(id) + 1
	unspent_secs = 0.0
	invalidate()
	equipment_changed.emit()
	fire("equip_" + id)   # notes de service liées à l'achat (une fois par amélioration)
	return true


# --- Compétences -------------------------------------------------------------

func skill_level(id: String) -> int:
	return int(skills.get(id, 0))


func skill_cost(id: String) -> BigNum:
	var node := SkillsData.by_id(id)
	if node.is_empty():
		return BigNum.zero()
	var r: float = node["cost_r"]
	return BigNum.from_float(node["cost_base"]).mul(BigNum.pow10(skill_level(id) * log(r) / BigNum.LN10))


func branch_unlocked(branch: int) -> bool:
	return branch < 3 or dossiers_done.size() >= HIDDEN_BRANCH_DOSSIERS


func skill_available(id: String) -> bool:
	var node := SkillsData.by_id(id)
	if node.is_empty() or not branch_unlocked(int(node["branch"])):
		return false
	for req: String in node.get("requires", []):
		if skill_level(req) < 1:
			return false
	return true


func can_buy_skill(id: String) -> bool:
	var node := SkillsData.by_id(id)
	return skill_available(id) and skill_level(id) < int(node["max_level"]) and pn.gte(skill_cost(id))


func buy_skill(id: String) -> bool:
	if not can_buy_skill(id):
		return false
	pn = pn.sub(skill_cost(id))
	skills[id] = skill_level(id) + 1
	invalidate()
	fire("first_skill")
	return true


# --- Dossiers ----------------------------------------------------------------

func dossier_done(id: int) -> bool:
	return id in dossiers_done


## Le fantôme de ce dossier a-t-il déjà raconté son histoire au guichet ? (lecture obligatoire, une seule fois par partie)
func story_heard(id: int) -> bool:
	return id in stories_heard


func mark_story_heard(id: int) -> void:
	if not (id in stories_heard):
		stories_heard.append(id)


# --- Atelier -----------------------------------------------------------------

func has_job() -> bool:
	return not current_job.is_empty()


func start_job(item_id: int, fragments: int, emotion: int, dossier: int) -> void:
	current_job = {
		"item_id": item_id, "fragments": fragments, "emotion": emotion, "dossier": dossier,
		"placed": 0, "assembled": false, "progress": 0.0,
	}
	_auto_t = 0.0
	job_started.emit(current_job)
	fire("first_job")


func job_piece_placed() -> void:
	if not has_job():
		return
	current_job["placed"] = int(current_job["placed"]) + 1
	if int(current_job["placed"]) >= int(current_job["fragments"]):
		current_job["assembled"] = true


func intern_count() -> int:
	return levels[F_WORKSHOP]


## Équilibre des PN : la colle COÛTE `repair_pn_cost` (1 PN par fragment, 2 pour un dossier, × repair_cost_mult)
## et la réparation RAPPORTE `repair_pn_gain` (4 PN par fragment, 8 pour un dossier, × pn_gain_mult × bonus d'Atelier).
## Le gain vaut au moins 4× le coût (repair_cost_mult ne fait que baisser, pn_gain_mult que monter) ; le coût est de
## toute façon plafonné à 50 % du gain : une réparation rapporte donc toujours des PN nets, même en tournant sans cesse.
func repair_pn_gain(job: Dictionary) -> BigNum:
	var per_fragment := 8.0 if int(job.get("dossier", -1)) >= 0 else 4.0
	var workshop_bonus := 1.0 + 0.05 * intern_count()
	return BigNum.from_float(int(job["fragments"]) * per_fragment * stat("pn_gain_mult") * workshop_bonus)


func repair_pn_cost(job: Dictionary) -> BigNum:
	var per_fragment := 2.0 if int(job.get("dossier", -1)) >= 0 else 1.0
	var cost := int(job["fragments"]) * per_fragment * stat("repair_cost_mult")
	return BigNum.from_float(minf(cost, repair_pn_gain(job).to_float() * 0.5))


## PN gagnés nets par réparation (gain de fin − PN consommés), pour l'affichage.
func repair_pn_net(job: Dictionary) -> BigNum:
	return repair_pn_gain(job).sub(repair_pn_cost(job))


func repair_duration(job: Dictionary) -> float:
	var speed := (1.0 + 0.35 * sqrt(float(intern_count()))) * stat("repair_speed_mult")
	return maxf(3.0, 4.0 * int(job["fragments"]) / speed)


## Les PN restants suffisent-ils pour finir la réparation en cours ? Sinon la colle sèche : recollage au ralenti et gratuit.
func _repair_funded() -> bool:
	var remaining := repair_pn_cost(current_job).to_float() * (1.0 - float(current_job["progress"]))
	return pn.to_float() >= remaining


## PN consommés par seconde par la colle en ce moment (0 si rien ne se répare ou si les PN manquent).
## C'est ce qui fait descendre le compteur de PN pendant une réparation ; la fin de la réparation rend plus.
func repair_pn_rate() -> float:
	if not has_job() or not bool(current_job.get("assembled", false)) or not _repair_funded():
		return 0.0
	return repair_pn_cost(current_job).to_float() / repair_duration(current_job)


## Délai (s) entre deux fragments posés par le stagiaire assembleur selon son niveau ; -1 sans l'amélioration.
func auto_assemble_delay() -> float:
	match int(stat("auto_assemble")):
		0:
			return -1.0
		1:
			return 12.0
		2:
			return 7.0
		_:
			return 3.5


## Le stagiaire assembleur attend des PN : il ne démarre que si le coût total de la réparation est couvert.
func auto_assemble_blocked() -> bool:
	return has_job() and not bool(current_job.get("assembled", false)) and auto_assemble_delay() > 0.0 \
		and pn.to_float() < repair_pn_cost(current_job).to_float()


func _tick_auto_assemble(delta: float) -> void:
	var delay := auto_assemble_delay()
	if delay < 0.0 or auto_assemble_blocked():
		return
	_auto_t += delta
	if _auto_t >= delay:
		_auto_t = 0.0
		job_piece_placed()
		job_piece_auto.emit(current_job)


func _tick_repair(delta: float) -> void:
	if not has_job():
		_auto_t = 0.0
		return
	if not bool(current_job.get("assembled", false)):
		_tick_auto_assemble(delta)
		return
	var rate := delta / repair_duration(current_job)
	if _repair_funded():
		pn = pn.sub(BigNum.from_float(repair_pn_cost(current_job).to_float() * minf(rate, 1.0 - float(current_job["progress"]))))
		current_job["progress"] = float(current_job["progress"]) + rate
	else:
		current_job["progress"] = float(current_job["progress"]) + rate * 0.25  # recollage au ralenti, sans PN
	if float(current_job["progress"]) >= 1.0:
		_finish_repair()


func _finish_repair() -> void:
	var job := current_job
	current_job = {}
	var dossier := int(job.get("dossier", -1))
	var gain := repair_pn_gain(job)
	add_pn(gain)
	jobs_done += 1
	if jobs_done in [10, 50]:
		fire("repairs_%d" % jobs_done)
	if dossier >= 0:
		souls_since_dossier = 0
	if dossier >= 0 and not dossier_done(dossier):
		dossiers_done.append(dossier)
		invalidate()
		dossier_restored.emit(dossier)
		fire("dossier_%d" % dossiers_done.size())
		if dossiers_done.size() == HIDDEN_BRANCH_DOSSIERS:
			fire("hidden_branch")
		if dossiers_done.size() >= DossiersData.DOSSIERS.size():
			fire("vault_ready")
	if stat("catharsis") > 0.0:
		buff_mult_val = 3.0
		buff_left = 30.0
	else:
		buff_mult_val = 2.0
		buff_left = 20.0
	invalidate()
	repair_finished.emit(job, {"pn": gain, "dossier": dossier})


# --- Guichet -----------------------------------------------------------------

## Difficulté du tapis : plus on a servi d'âmes, plus il y a d'objets, plus il défile vite, plus les intrus ressemblent à l'objet.
func progress_level() -> float:
	return clampf(souls_served / 400.0, 0.0, 1.0)


func belt_count() -> int:
	return clampi(6 + floori(souls_served / 60.0), 6, 12)


## Vitesse maximale du tapis (px/s) quand on tient le bouton.
func belt_max_speed() -> float:
	# Plafond lié au bras : sans bras ~165 px/s (niveau 4 du moteur), +55 px/s par niveau de bras (max 420)
	var cap := minf(BELT_BASE_SPEED * 2.75 + 55.0 * stat("arm_level"), 420.0)
	return minf(BELT_BASE_SPEED * stat("belt_speed_mult"), cap)


## Vitesse de réaction du tapis (plus grand = plus nerveux).
func belt_accel_rate() -> float:
	return lerpf(2.0, 12.0, clampf(stat("belt_accel") / 5.0, 0.0, 1.0))


## Fiabilité du bras de saisie (0 sans bras).
func arm_accuracy() -> float:
	if stat("arm_level") < 1.0:
		return 0.0
	return clampf(0.30 + 0.08 * stat("arm_level") + 0.04 * stat("auto_pick_level"), 0.0, 0.97)


## Délai avant que l'âme soit écoutée automatiquement (-1 : jamais).
func ear_delay() -> float:
	match int(stat("ear_level")):
		0:
			return -1.0
		1:
			return 4.0
		2:
			return 2.0
		_:
			return 0.6


func similar_ratio() -> float:
	return lerpf(0.25, 0.7, progress_level())


## Nombre d'intrus que le Tri Magnétique retire du tapis (jamais plus de 25 %).
func magnet_removal(decoys: int) -> int:
	var lvl := levels[F_SORT]
	if lvl < 1:
		return 0
	return mini(1 + floori(lvl / 10.0), floori(decoys * 0.25))   # 1 intrus, +1 tous les 10 niveaux, jamais plus de 25 %


## Récompense de base d'une âme : 1 EE + ~2 s de production.
func base_soul_reward() -> BigNum:
	return BigNum.from_float(2.0).mul_f(global_mult()).add(total_prod().mul_f(MANUAL_PROD_SECONDS))


## Sert une âme à la main. info : {emotion:int, impatient:bool, extra:float}.
func serve_soul(info: Dictionary) -> BigNum:
	var emotion := int(info.get("emotion", -1))
	# combo « Rythme du Tampon »
	var cmax := maxi(1, floori(stat("combo_max")))
	combo = mini(combo + 1, cmax) if combo_timer > 0.0 else 1
	combo_timer = COMBO_WINDOW
	# affinité (Service des Amours Manquées)
	if levels[F_LOVE] >= 1 and last_emotion >= 0 and emotion == partner_of(last_emotion):
		chain = mini(chain + 1, chain_cap())
	else:
		chain = 0
	last_emotion = emotion

	var mult := stat("reward_mult") * market_mult(emotion) * (1.0 + 0.5 * chain) * combo * float(info.get("extra", 1.0))
	mult *= pow(1.0 - clampf(stat("mistake_penalty"), 0.0, 0.5), int(info.get("mistakes", 0)))  # chaque erreur coûte 20 % de la récompense (moins avec l'assurance)
	if bool(info.get("impatient", false)):
		mult *= 0.5
	var reward := base_soul_reward().mul_f(mult)
	add_ee(reward)
	if randf() < stat("double_stamp_chance"):
		ee_run = ee_run.add(reward)  # « double tamponnage » : compte double pour le prestige
	souls_served += 1
	souls_since_dossier += 1
	best_combo = maxi(best_combo, combo)
	if souls_served in SOUL_MILESTONES:
		fire("souls_%d" % souls_served)
	if combo >= 3:
		fire("combo")
	if chain >= 2:
		fire("chain")
	var out := info.duplicate()
	out["chain"] = chain
	out["combo"] = combo
	soul_served.emit(reward, out)
	return reward


## Âme broyée par Flux Tendu : un peu de PN, pas d'EE.
func grind_soul() -> BigNum:
	var gain := BigNum.from_float(1.0 * stat("pn_gain_mult"))
	add_pn(gain)
	return gain


# --- Prestige ----------------------------------------------------------------

func tk_preview() -> int:
	if ee_run.is_zero():
		return 0
	var lg := ee_run.e + log(ee_run.m) / BigNum.LN10 - 6.0  # log10(EE_run / 1e6)
	if lg < 0.0:
		return 0
	return floori(pow(10.0, 0.35 * lg) * stat("tk_gain_mult"))


func can_prestige() -> bool:
	return levels[F_DIRECTION] >= 1 and tk_preview() >= 1


func prestige() -> int:
	if not can_prestige():
		return 0
	var gained := tk_preview()
	tk += gained
	tk_cycle += gained
	prestige_count += 1
	_reset_run()
	prestiged.emit(gained)
	if prestige_count in [1, 3, 10]:
		fire("prestige_%d" % prestige_count)
	return gained


## Remise à zéro d'une vie : EE et étages (sauf ce que conservent les règles).
func _reset_run() -> void:
	var keep := 2 * rule_level("fonds_de_commerce")
	for i in levels.size():
		levels[i] = mini(levels[i], keep)
	# L'Atelier est remis à zéro : l'objet en cours de réparation est perdu avec lui (la vue et le comptoir se vident via le signal).
	current_job = {}
	_auto_t = 0.0
	job_cancelled.emit()
	ee = BigNum.zero()
	var fan := rule_level("fanfare")
	if fan > 0:
		ee = BigNum.from_float(5000.0 * pow(10.0, fan - 1))
	ee_run = BigNum.zero()
	unspent_secs = 0.0
	combo = 0
	chain = 0
	last_emotion = -1
	buff_left = 0.0
	buff_mult_val = 1.0
	invalidate()


# --- Fin du jeu, Cycles Cosmiques ----------------------------------------------

func can_open_vault() -> bool:
	return levels[F_DIRECTION] >= 1 and dossiers_done.size() >= DossiersData.DOSSIERS.size()


func director_mode() -> bool:
	return ending == "director"


func choose_ending(choice: String) -> void:
	ending = choice
	fire("ending_%s" % choice)
	ending_chosen.emit(choice)


## Sceaux d'Éternité que rapporterait un cycle cosmique maintenant.
func cosmic_preview() -> int:
	if tk_cycle < COSMIC_TK_STEP:
		return 0
	return floori(sqrt(tk_cycle / COSMIC_TK_STEP))


func can_cosmic() -> bool:
	return director_mode() and cosmic_preview() >= 1


func cosmic() -> int:
	if not can_cosmic():
		return 0
	var gained := cosmic_preview()
	se += gained
	se_lifetime += gained
	cosmic_count += 1
	tk = 0
	tk_cycle = 0
	_reset_run()
	cosmic_done.emit(gained)
	if cosmic_count in [1, 3]:
		fire("cosmic_%d" % cosmic_count)
	return gained


func rule_level(id: String) -> int:
	return int(rules.get(id, 0))


func rule_cost(id: String) -> int:
	var r: Dictionary = RulesData.by_id(id)
	if r.is_empty():
		return 0
	return ceili(float(r["cost_base"]) * pow(float(r["cost_r"]), rule_level(id)))


func can_buy_rule(id: String) -> bool:
	var r: Dictionary = RulesData.by_id(id)
	return not r.is_empty() and rule_level(id) < int(r["max_level"]) and se >= rule_cost(id)


func buy_rule(id: String) -> bool:
	if not can_buy_rule(id):
		return false
	se -= rule_cost(id)
	rules[id] = rule_level(id) + 1
	invalidate()
	return true


# --- Événements narratifs ----------------------------------------------------------

## Signale un jalon (la première fois seulement, sauf `repeat`) ; Narrator en tire une note de service.
func fire(key: String, repeat: bool = false) -> void:
	if not repeat:
		if key in events_fired:
			return
		events_fired.append(key)
	event_fired.emit(key)


## Garde la trace des dernières âmes servies (affichées au Registre).
func log_soul(entry: Dictionary) -> void:
	recent_souls.append(entry)
	while recent_souls.size() > RECENT_SOULS_MAX:
		recent_souls.pop_front()


# Aucun gain hors ligne : le jeu ne rapporte que pendant qu'on y joue (décision de l'utilisateur).

# --- Sérialisation -----------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"ee": ee.to_save(), "ee_run": ee_run.to_save(), "ee_lifetime": ee_lifetime.to_save(),
		"pn": pn.to_save(), "equipment": equipment, "eggs_found": eggs_found, "tk": tk, "tk_cycle": tk_cycle, "se": se, "se_lifetime": se_lifetime,
		"prestige_count": prestige_count, "cosmic_count": cosmic_count, "rules": rules, "ending": ending,
		"memos_seen": memos_seen, "events_fired": events_fired, "recent_souls": recent_souls,
		"levels": levels, "skills": skills,
		"dossiers_done": dossiers_done, "stories_heard": stories_heard, "current_job": current_job,
		"souls_served": souls_served, "jobs_done": jobs_done, "souls_since_dossier": souls_since_dossier,
		"playtime": playtime, "mistakes_total": mistakes_total, "best_combo": best_combo, "cat_pets": cat_pets,
		"tickles": tickles, "arm_grabs": arm_grabs, "belt_distance": belt_distance, "buy_amount": buy_amount,
	}


func from_dict(d: Dictionary) -> void:
	ee = BigNum.from_save(d.get("ee"))
	ee_run = BigNum.from_save(d.get("ee_run"))
	ee_lifetime = BigNum.from_save(d.get("ee_lifetime"))
	pn = BigNum.from_save(d.get("pn")) if d.has("pn") else BigNum.from_float(8.0)
	tk = int(d.get("tk", 0))
	tk_cycle = int(d.get("tk_cycle", 0))
	se = int(d.get("se", 0))
	se_lifetime = int(d.get("se_lifetime", 0))
	prestige_count = int(d.get("prestige_count", 0))
	cosmic_count = int(d.get("cosmic_count", 0))
	ending = String(d.get("ending", ""))
	rules = {}
	var saved_rules: Dictionary = d.get("rules", {})
	for rid: String in saved_rules:
		if not RulesData.by_id(rid).is_empty():
			rules[rid] = int(saved_rules[rid])
	memos_seen = []
	for m in d.get("memos_seen", []):
		memos_seen.append(String(m))
	events_fired = []
	for e in d.get("events_fired", []):
		events_fired.append(String(e))
	recent_souls = []
	for entry in d.get("recent_souls", []):
		if entry is Dictionary:
			recent_souls.append(entry)
	souls_served = int(d.get("souls_served", 0))
	jobs_done = int(d.get("jobs_done", 0))
	souls_since_dossier = int(d.get("souls_since_dossier", 0))
	playtime = float(d.get("playtime", 0.0))
	mistakes_total = int(d.get("mistakes_total", 0))
	best_combo = int(d.get("best_combo", 0))
	cat_pets = int(d.get("cat_pets", 0))
	tickles = int(d.get("tickles", 0))
	arm_grabs = int(d.get("arm_grabs", 0))
	belt_distance = float(d.get("belt_distance", 0.0))
	var saved: Array = d.get("levels", [])
	for i in levels.size():
		levels[i] = int(saved[i]) if i < saved.size() else 0
	eggs_found = []
	for egg in d.get("eggs_found", []):
		eggs_found.append(String(egg))
	equipment = {}
	var saved_equipment: Dictionary = d.get("equipment", {})
	for eid: String in saved_equipment:
		if not EquipmentData.by_id(eid).is_empty():
			equipment[eid] = int(saved_equipment[eid])
	skills = {}
	var saved_skills: Dictionary = d.get("skills", {})
	for id: String in saved_skills:
		if not SkillsData.by_id(id).is_empty():
			skills[id] = int(saved_skills[id])
	dossiers_done = []
	for did in d.get("dossiers_done", []):
		dossiers_done.append(int(did))
	stories_heard = []
	for sid in d.get("stories_heard", []):
		stories_heard.append(int(sid))
	story_reading = false
	# état de session : jamais hérité d'une autre partie (changement d'emplacement dans la même session)
	combo = 0
	combo_timer = 0.0
	chain = 0
	last_emotion = -1
	buff_left = 0.0
	buff_mult_val = 1.0
	unspent_secs = 0.0
	cat_cooldown = 0.0
	current_job = {}
	_auto_t = 0.0
	var job: Dictionary = d.get("current_job", {})
	if not job.is_empty():
		current_job = {
			"item_id": int(job.get("item_id", 0)), "fragments": int(job.get("fragments", 3)),
			"emotion": int(job.get("emotion", 0)), "dossier": int(job.get("dossier", -1)),
			"placed": int(job.get("placed", 0)), "assembled": bool(job.get("assembled", false)),
			"progress": float(job.get("progress", 0.0)),
		}
		# l'âme qui reviendra chercher l'objet réparé : son personnage et la graine de sa fiche (écrits par `Counter`) ;
		# absents des anciennes sauvegardes, le comptoir tire alors un personnage de l'émotion
		if job.has("perso"):
			current_job["perso"] = String(job["perso"])
		if job.has("lore_seed"):
			current_job["lore_seed"] = int(job["lore_seed"])
	var amount := int(d.get("buy_amount", 1))
	buy_amount = amount if amount in [0, 1, 10, 100] else 1
	invalidate()
