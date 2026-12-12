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
signal waiting_changed                     # la salle d'attente a changé (âme arrivée, appelée ou choisie)
signal capsule_dropped                     # une capsule de remerciement tombe sur le guichet (étage Tubes)
signal capsule_opened(ee: BigNum, pn: BigNum)
signal minigame_signs_changed              # un signe de mini-jeu est arrivé au guichet, ou a été joué
signal minigame_played(kind: String, quality: float)   # un mini-jeu vient d'être payé (minigame_reward) : commandes du Directeur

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
	"prod_mult": 1.0, "reward_mult": 1.0,
	"spawn_delay_mult": 1.0, "reveal_chance": 0.0,
	"repair_cost_mult": 1.0, "repair_speed_mult": 1.0, "combo_max": 1.0,
	"rare_soul_chance": 0.006, "grind_unclaimed": 0.0,
	"all_floors_bonus": 0.0, "catharsis": 0.0,
	"pn_gain_mult": 1.0, "tk_gain_mult": 1.0,
	"belt_speed_mult": 1.0, "belt_auto": 0.0, "belt_accel": 0.0, "ear_level": 0.0, "arm_level": 0.0,
	"labels_always": 0.0, "auto_assemble": 0.0,
	"forgive_first": 0.0, "plant_pn": 0.0, "plant_mult": 1.0,
	"waiting_slots": 0.0, "capsule_rate": 1.0, "capsule_value": 1.0, "capsule_pn": 0.0, "recycle_pn": 0.0,
	"night_prod": 0.0, "night_reward": 0.0, "returned_item_bonus": 0.0, "clean_repair_bonus": 0.0,
	"chain_step": 0.5, "chain_extra": 0.0, "market_top": 1.5, "market_floor": 0.5,
	"buff_time_mult": 1.0, "magnet_extra": 0.0, "combo_window": 15.0, "skip_vague": 0.0, "combo_guard": 0.0,
}
const COMBO_WINDOW := 15.0       # durée du Rythme sans dossier de Léo (stat « combo_window »)
const MISTAKE_PENALTY := 0.2     # chaque erreur coûte 20 % de la récompense de l'âme
const MARKET_PERIOD := 240.0
const WAITING_BASE := 2          # âmes en salle d'attente avec le Bureau des Rêves (+1 par niveau de Salle d'Attente)
const CAPSULE_WAITING_MAX := 3   # une capsule attend qu'on l'ouvre ; jusqu'à trois sur le guichet, au-delà il n'en tombe plus
const THANKS_BONUS := 0.5        # carnet des mots de merci complet : chaque capsule vaut une demi-minute de production de plus
const SIGN_EVERY := 15           # mini-jeux : un signe au guichet toutes les 15 âmes servies (fiche, formulaires, en alternance)
const SIGN_MAX := 3              # au plus trois signes de chaque sorte en attente ; au-delà, il n'en vient plus
const CAPSULE_SECONDS := 60.0    # elle vaut 60 s de production (× Gratitude des Âmes)
const CAPSULE_MIN := 120.0       # une capsule toutes les 2 à 4 min (÷ Courrier Express)
const CAPSULE_MAX := 240.0
const CAPSULE_FIRST := 45.0      # la première tombe peu après l'achat des Tubes
const CAPSULE_PN := 20.0         # Poussière d'une capsule « pourboire » (dossier de Tobias), × gain de Poussière
const ARCHIVES_PER_DOSSIER := 0.04   # Archives : +4 % de production par dossier restauré…
const ARCHIVES_PER_LEVEL := 0.0004   # … et un peu plus à chaque niveau de l'étage (8 % par dossier au niveau 101)
const BROKEN_CHANCE := 0.22
const HIDDEN_BRANCH_DOSSIERS := 5
const COSMIC_TK_STEP := 20.0
const MANUAL_PROD_SECONDS := 0.5   # une âme servie rapporte 0,5 s de production (réglage d'équilibrage)
const HAND_SECONDS := 7.0          # prime de la main : une âme servie à la main (pas par le bras) rapporte en plus 7 s de
                                   # production (× tampons, cours, Affinité, objet ; pas × Rythme) : la main bat l'automatique
const ARM_RHYTHM_SHARE := 0.75     # le bras touche les trois quarts du Rythme (Rythme 7 : ×5,5 pour le bras, ×7 à la main)
const BELT_BASE_SPEED := 90.0   # px/s, tapis tenu, sans amélioration
const DOSSIER_PITY := 125      # un Dossier Prioritaire est garanti au bout de tant d'âmes ordinaires (85 avant le guichet
                               # plus vif du 9 déc. 2026 : une âme toutes les ~4 s au lieu de ~7)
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
var decor_pieces: Array[String] = []     # [decor] pièces du décor arrivées dans la pièce (DecorPieces), gardées à vie
var recent_souls: Array[Dictionary] = []
var levels: Array[int] = []
var skills: Dictionary = {}              # id -> niveau
var dossiers_done: Array[int] = []
var stories_heard: Array[int] = []       # dossiers dont le fantôme a déjà raconté son histoire au guichet (jamais rejouée)
var returned_items: Array[int] = []      # objets différents déjà rendus au moins une fois (Registre des Objets Rendus)
var thanks_words: Array[int] = []        # mots de merci collés au carnet (indices de ThanksData.WORDS), gardés à la réincarnation
var capsules_waiting: int = 0            # capsules de remerciement posées sur le guichet, pas encore ouvertes (0 à 3)
var minigame_signs: Array[String] = []   # signes des mini-jeux qui attendent au guichet (« fiche », « formulaires »), dans l'ordre d'arrivée
var sign_toward: int = 0                 # âmes servies depuis le dernier signe de mini-jeu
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
var orders := DirectorOrders.new()   # commandes du Directeur (à remplir à la main), sauvegardées sous « orders »

# --- État de session (non sauvegardé) ----------------------------------------
var combo: int = 0
var combo_timer: float = 0.0
var chain: int = 0
var last_emotion: int = -1
var buff_left: float = 0.0
var buff_mult_val: float = 1.0
var play_clock: float = 0.0

var cat_cooldown: float = 0.0            # délai avant de pouvoir caresser de nouveau le chat de bureau
# salle d'attente (Bureau des Rêves) : les âmes qui passeront ensuite, tirées d'avance par le comptoir
var waiting: Array[Dictionary] = []      # {uid, emotion, dossier, perso, seed}
var waiting_pick: int = -1               # uid de l'âme choisie pour passer ensuite (-1 : la première)
var _waiting_uid: int = 0
# capsules de remerciement (étage Tubes) : celles qui attendent sur le guichet sont sauvegardées (capsules_waiting)
var capsule_wait: float = -1.0           # secondes avant la prochaine (-1 : à tirer)
var capsule_hold: bool = false           # le guichet est caché (un écran est ouvert) : les capsules attendent
var capsules_opened: int = 0
var _capsule_tip: float = 0.0            # part de « pourboire » accumulée (dossier de Tobias : une capsule sur quatre)
var _sign_last: String = ""              # sorte du dernier signe de mini-jeu arrivé : le suivant alterne
var _stats: Dictionary = {}
var _auto_t: float = 0.0                 # chrono du stagiaire assembleur
var assemble_hold: bool = false          # l'Atelier est ouvert (WorkshopView) : tu répares toi-même, le stagiaire assembleur attend
var _stats_dirty: bool = true
var _prod_cache: BigNum = BigNum.zero()
var _prod_frame: int = -1


func _ready() -> void:
	levels.resize(FloorsData.FLOORS.size())
	soul_served.connect(_count_sign)   # mini-jeux : un signe au guichet toutes les SIGN_EVERY âmes servies
	orders.attach()


func _process(delta: float) -> void:
	play_clock += delta
	if SaveManager.autosave_enabled:
		playtime += delta
	cat_cooldown = maxf(cat_cooldown - delta, 0.0)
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
	_tick_capsule(delta)
	orders.tick(delta)   # la pause entre deux commandes du Directeur : du temps de jeu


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
	if thanks_complete():
		_apply_effect("capsule_value", "add", THANKS_BONUS, 1)   # carnet des mots de merci complet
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


## Paliers de production d'un étage à `n` niveaux : ×TIER_MULT tous les TIER_SIZE niveaux (FloorsData).
func tier_mult(n: int) -> float:
	return pow(FloorsData.TIER_MULT, floori(n / float(FloorsData.TIER_SIZE)))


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


## Bonus des Archives : +4 % de production par Dossier Prioritaire restauré, un peu plus à chaque niveau de l'étage.
func archives_bonus() -> float:
	var n := levels[F_ARCHIVES]
	if n < 1:
		return 0.0
	return dossiers_done.size() * (ARCHIVES_PER_DOSSIER + ARCHIVES_PER_LEVEL * (n - 1))


## Registre des Objets Rendus : +0,5 % de production par objet différent déjà rendu.
func registre_bonus() -> float:
	return stat("returned_item_bonus") * returned_items.size()


## La nuit, vue par la fenêtre du guichet (Background.moment_at) : Heures Supplémentaires et dossier d'Hugo.
func is_night() -> bool:
	return Background.moment_at(Background.phase) == "nuit"


func extra_mult() -> float:
	var m := global_mult() * stat("prod_mult") * buff_mult_val
	m *= 1.0 + stat("all_floors_bonus") * maxi(owned_floors() - 1, 0)
	m *= (1.0 + archives_bonus()) * (1.0 + registre_bonus())
	if stat("night_prod") > 0.0 and is_night():
		m *= 1.0 + stat("night_prod")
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
	invalidate()
	floor_bought.emit(i)
	if first:
		fire("floor_%d" % i)
		if i == F_TUBES and capsules_waiting == 0:
			capsule_wait = CAPSULE_FIRST   # la première capsule tombe peu après l'ouverture de l'étage
		if i == F_MARKET:
			get_tree().create_timer(30.0).timeout.connect(func() -> void: fire("market"))
	return true


# --- Effets d'étages ---------------------------------------------------------

## Vitesse à laquelle la patience d'une âme s'use au guichet (1 : normale, 0 : elle ne s'impatiente pas). Lu par Counter
## à chaque image. (Point d'entrée commun du 9 déc. 2026 ; le dossier 404 le règle selon le jour et la nuit.)
## Dossier 114 (le veilleur de nuit) : la nuit, plus aucune impatience ; le jour, la patience dure deux fois plus longtemps.
func patience_rate() -> float:
	if not dossiers_done.has(NIGHT_WATCH_DOSSIER):
		return 1.0
	return 0.0 if is_night() else 0.5


## Âmes de nuit : la nuit, elles passent trois fois plus souvent au guichet (poids lu par SpiritView.pick).
const NIGHT_SOULS := ["hibou", "chauve_souris", "raton", "herisson"]
const NIGHT_SOUL_WEIGHT := 3.0
const NIGHT_WATCH_DOSSIER := 114


## Poids de tirage d'une âme ordinaire (`night` : null lit l'heure du décor, sinon true la nuit, false le jour).
func soul_weight(id: String, night: Variant = null) -> float:
	var is_n: bool = is_night() if night == null else bool(night)
	return NIGHT_SOUL_WEIGHT if is_n and id in NIGHT_SOULS else 1.0


## Récompense d'un mini-jeu réussi (`kind` : "papillon", "formulaires", "fiche", "reparation" ; `quality` 0..1, la part
## réussie). Applique les gains et les renvoie : {"ee": BigNum, "pn": BigNum}. Une partie parfaite vaut de 30 à 60 s de
## production (assez pour valoir le détour, trop peu pour remplacer le guichet).
func minigame_reward(kind: String, quality: float = 1.0) -> Dictionary:
	var q := clampf(quality, 0.0, 1.0)
	# PROTOTYPE minijeux (10 déc.) : "recu" (un reçu tamponné sur le bureau) et "carte" (carte de pointage pleine)
	var secs: float = float({"papillon": 30.0, "formulaires": 45.0, "fiche": 45.0, "reparation": 40.0, "recu": 3.0, "carte": 30.0}.get(kind, 30.0))
	var ee := base_soul_reward().mul_f(2.0 * q).add(total_prod().mul_f(secs * q))
	add_ee(ee)
	minigame_played.emit(kind, q)
	return {"ee": ee, "pn": BigNum.zero()}


## Multiplicateur du délai entre deux âmes (Tubes Pneumatiques : -50 %).
func spawn_delay_mult() -> float:
	var m := stat("spawn_delay_mult")
	if levels[F_TUBES] >= 1:
		m *= 0.5
	return m


## Bourse des Rêves Oubliés : valeur courante d'une émotion, de « market_floor » (×0,5 ; ×1 avec la Clé Perdue) à
## « market_top » (×1,5 ; ×1,75 avec le dossier d'Octave). 1 si l'étage n'est pas acheté.
func market_mult(emotion: int) -> float:
	if levels[F_MARKET] < 1 or emotion < 0:
		return 1.0
	var s := sin(play_clock * TAU / MARKET_PERIOD + emotion * TAU / 4.0)
	if s >= 0.0:
		return 1.0 + (stat("market_top") - 1.0) * s
	return 1.0 + (1.0 - minf(stat("market_floor"), 1.0)) * s


## Émotion compatible (Joie↔Espoir, Regret↔Fierté).
static func partner_of(emotion: int) -> int:
	return 3 - emotion


## Famille d'une émotion pour l'Affinité : 0 pour Joie ou Espoir, 1 pour Regret ou Fierté.
static func family_of(emotion: int) -> int:
	return 0 if emotion == 0 or emotion == 3 else 1


func chain_cap() -> int:
	return mini(2 + floori(levels[F_LOVE] / 5.0), 8) + int(stat("chain_extra"))


## Ce que chaque cran d'Affinité ajoute à la récompense (50 % ; 75 % avec le dossier de Mathis).
func chain_mult(c: int = -1) -> float:
	return 1.0 + stat("chain_step") * (chain if c < 0 else c)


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
	if skill_floor_missing(id) >= 0:
		return false
	for req: String in node.get("requires", []):
		if skill_level(req) < 1:
			return false
	return true


## Étage (F_*) dont la compétence a besoin et qui n'est pas encore acheté ; -1 si rien ne manque.
func skill_floor_missing(id: String) -> int:
	var f := int(SkillsData.by_id(id).get("floor", -1))
	return f if f >= 0 and levels[f] < 1 else -1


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
		"clean": true,   # Mains Douces : tous les fragments posés à la main, sans faux pas (jusqu'ici)
		"hand": 0, "slips": 0,   # mini-jeu de l'Atelier : étapes faites à la main, faux pas (repair_quality)
	}
	_auto_t = 0.0
	job_started.emit(current_job)
	fire("first_job")


## Un faux pas : un fragment lâché hors de sa place, un geste qui se promène sans rien réparer. La réparation n'est plus
## « propre » (Mains Douces) et la prime de l'Atelier baisse (repair_quality).
func job_slip() -> void:
	if has_job():
		current_job["clean"] = false
		current_job["slips"] = int(current_job.get("slips", 0)) + 1


## Un fragment posé ou une étape du geste faite, à la main (souris ou clavier) ou par le stagiaire assembleur.
func job_piece_placed(by_hand: bool = true) -> void:
	if not has_job():
		return
	current_job["placed"] = int(current_job["placed"]) + 1
	if by_hand:
		current_job["hand"] = int(current_job.get("hand", 0)) + 1
	else:
		current_job["clean"] = false   # posé par le stagiaire, pas à la main : plus de bonus Mains Douces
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
	var clean := 1.0 + stat("clean_repair_bonus") if bool(job.get("clean", false)) else 1.0   # Mains Douces
	return BigNum.from_float(int(job["fragments"]) * per_fragment * pn_mult() * workshop_bonus * clean)


## Multiplicateur de toute la Poussière gagnée : compétences, règles, et la Plante grasse (deux fois plus avec le dossier
## de Mireille).
func pn_mult() -> float:
	return stat("pn_gain_mult") * (1.0 + stat("plant_pn") * stat("plant_mult"))


func repair_pn_cost(job: Dictionary) -> BigNum:
	var per_fragment := 2.0 if int(job.get("dossier", -1)) >= 0 else 1.0
	var cost := int(job["fragments"]) * per_fragment * stat("repair_cost_mult")
	return BigNum.from_float(minf(cost, repair_pn_gain(job).to_float() * 0.5))


## PN gagnés nets par réparation (gain de fin − PN consommés), pour l'affichage.
func repair_pn_net(job: Dictionary) -> BigNum:
	return repair_pn_gain(job).sub(repair_pn_cost(job))


## Qualité de la réparation, mini-jeu de l'Atelier (décision du 11 déc. 2026) : la part des étapes faites à la main, chaque
## faux pas comptant comme une étape ratée (à la main / (étapes + faux pas)). Ce que pose le stagiaire assembleur ne
## compte pas : seul, il ne touche pas la prime.
static func repair_quality(job: Dictionary) -> float:
	var tries := int(job.get("fragments", 0)) + int(job.get("slips", 0))
	return clampf(float(job.get("hand", 0)) / float(tries), 0.0, 1.0) if tries > 0 else 0.0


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


## Le stagiaire assembleur pose un fragment toutes les `auto_assemble_delay()` s. Il attend que la Poussière couvre la
## réparation (`auto_assemble_blocked`) et, l'Atelier ouvert, que tu le refermes : c'est toi qui répares, il ne te prend
## ni la prime de la main ni le bonus Mains Douces (A-DECIDER 8 b, 11 déc. 2026). Son compte reprend où il en était.
func _tick_auto_assemble(delta: float) -> void:
	var delay := auto_assemble_delay()
	if delay < 0.0 or auto_assemble_blocked() or assemble_hold:
		return
	_auto_t += delta
	if _auto_t >= delay:
		_auto_t = 0.0
		job_piece_placed(false)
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
	# mini-jeu de l'Atelier : réparée à la main, elle verse ses 40 s de production (au taux d'avant le bonus « Restauré »)
	var prime: BigNum = minigame_reward("reparation", repair_quality(job))["ee"]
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
	buff_left *= stat("buff_time_mult")   # dossier d'Arthur : « Restauré » dure plus longtemps
	invalidate()
	repair_finished.emit(job, {"pn": gain, "dossier": dossier, "clean": bool(job.get("clean", false)), "ee": prime})


# --- Guichet -----------------------------------------------------------------

## Difficulté du tapis : plus on a servi d'âmes, plus il y a d'objets, plus il défile vite, plus les intrus ressemblent à l'objet.
func progress_level() -> float:
	return clampf(souls_served / 400.0, 0.0, 1.0)


func belt_count() -> int:
	return clampi(6 + floori(souls_served / 60.0), 6, 12)


## Vitesse maximale du tapis (px/s) quand on tient le bouton : 90 px/s, +25 % par niveau du moteur (220 px/s au niveau 4).
func belt_max_speed() -> float:
	return BELT_BASE_SPEED * stat("belt_speed_mult")


## Vitesse de réaction du tapis (plus grand = plus nerveux) : 6 sans amélioration, 16 au maximum.
func belt_accel_rate() -> float:
	return lerpf(6.0, 16.0, clampf(stat("belt_accel") / 5.0, 0.0, 1.0))


## Fiabilité du bras de saisie (0 sans bras) : 45 % au niveau 1, 97 % au niveau 8 (il a repris les Bras Mécaniques).
func arm_accuracy() -> float:
	if stat("arm_level") < 1.0:
		return 0.0
	return clampf(0.375 + 0.075 * stat("arm_level"), 0.0, 0.97)


## Délai avant que l'âme soit écoutée automatiquement (-1 : jamais) : 3 s, puis presque aussitôt.
func ear_delay() -> float:
	match int(stat("ear_level")):
		0:
			return -1.0
		1:
			return 3.0
		_:
			return 0.6


func similar_ratio() -> float:
	return lerpf(0.25, 0.7, progress_level())


## Nombre d'intrus que le Tri Magnétique retire du tapis (jamais plus de 25 %), plus un avec le dossier de Barnabé.
## Il en reste toujours au moins deux.
func magnet_removal(decoys: int) -> int:
	var lvl := levels[F_SORT]
	if lvl < 1:
		return 0
	var n := mini(1 + floori(lvl / 10.0), floori(decoys * 0.25))   # 1 intrus, +1 tous les 10 niveaux, jamais plus de 25 %
	return clampi(n + int(stat("magnet_extra")), 0, maxi(decoys - 2, 0))


## Recyclage de Poussière : chaque intrus retiré par le Tri Magnétique laisse un peu de Poussière. Renvoie le gain.
func recycle_intruders(count: int) -> BigNum:
	if count <= 0 or stat("recycle_pn") <= 0.0:
		return BigNum.zero()
	var gain := BigNum.from_float(count * stat("recycle_pn") * pn_mult())
	add_pn(gain)
	return gain


## Récompense de base d'une âme : 1 EE + ~2 s de production.
func base_soul_reward() -> BigNum:
	return BigNum.from_float(2.0).mul_f(global_mult()).add(total_prod().mul_f(MANUAL_PROD_SECONDS))


## Sert une âme à la main. info : {emotion:int, impatient:bool, extra:float, mistakes:int, item:int}.
func serve_soul(info: Dictionary) -> BigNum:
	var emotion := int(info.get("emotion", -1))
	var by_arm := bool(info.get("by_arm", false))
	# combo « Rythme » (l'Encrier le laisse monter ; le dossier de Léo le fait tenir plus longtemps) : le bras le fait
	# monter comme la main, mais n'en touche que la moitié (ARM_RHYTHM_SHARE)
	var cmax := maxi(1, floori(stat("combo_max")))
	combo = mini(combo + 1, cmax) if combo_timer > 0.0 else 1
	combo_timer = stat("combo_window")
	# affinité (Service des Amours Manquées) : elle continue avec une âme de la même famille (Joie ou Espoir, Regret ou Fierté)
	if levels[F_LOVE] >= 1 and last_emotion >= 0 and emotion >= 0 and family_of(emotion) == family_of(last_emotion):
		chain = mini(chain + 1, chain_cap())
	else:
		chain = 0
	last_emotion = emotion

	var mult := stat("reward_mult") * market_mult(emotion) * chain_mult() * float(info.get("extra", 1.0))
	mult *= pow(1.0 - MISTAKE_PENALTY, int(info.get("mistakes", 0)))  # chaque erreur coûte 20 % de la récompense
	if bool(info.get("impatient", false)):
		mult *= 0.5
	if stat("night_reward") > 0.0 and is_night():
		mult *= 1.0 + stat("night_reward")   # dossier d'Hugo : la prime de nuit, pour toutes les âmes (main, bras, stagiaires)
	var rhythm := 1.0 + (combo - 1) * ARM_RHYTHM_SHARE if by_arm else float(combo)
	var reward := base_soul_reward().mul_f(mult * rhythm)
	if not by_arm:
		# prime de la main : ni Rythme ni Affinité (sinon la fin de partie écrase l'automatique)
		reward = reward.add(total_prod().mul_f(HAND_SECONDS * mult / chain_mult()))
	add_ee(reward)
	# Registre des Objets Rendus : chaque objet différent rendu au moins une fois
	var item := int(info.get("item", -1))
	if item >= 0 and not returned_items.has(item):
		returned_items.append(item)
		_prod_frame = -1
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
	var gain := BigNum.from_float(1.0 * pn_mult())
	add_pn(gain)
	return gain


# --- Capsules de remerciement (étage Tubes) ----------------------------------------

## Délai avant la prochaine capsule : 2 à 4 min, plus court avec Courrier Express.
func capsule_interval() -> float:
	return randf_range(CAPSULE_MIN, CAPSULE_MAX) / maxf(stat("capsule_rate"), 0.01)


## Les capsules ne tombent qu'avec l'étage Tubes, jamais pendant le récit d'un dossier ni quand le guichet est caché
## (écran ouvert) ; en pause, Game ne tourne pas. Une capsule ne repart plus : elle attend qu'on l'ouvre. Jusqu'à trois
## attendent ensemble ; tant qu'elles y sont toutes les trois, le compte à rebours de la suivante s'arrête.
func _tick_capsule(delta: float) -> void:
	if levels[F_TUBES] < 1:
		capsule_wait = -1.0   # sans l'étage, rien ne tombe (celles qui attendent déjà restent sur le guichet)
		return
	if story_reading or capsule_hold or capsules_waiting >= CAPSULE_WAITING_MAX:
		return
	if capsule_wait < 0.0:
		capsule_wait = capsule_interval()
	capsule_wait -= delta
	if capsule_wait <= 0.0:
		capsules_waiting += 1
		capsule_wait = capsule_interval()
		capsule_dropped.emit()


## Ouvre une des capsules posées sur le guichet : 60 s de production (+50 % par niveau de Gratitude des Âmes, et une
## demi-minute de plus une fois le carnet complet) ; avec le dossier de Tobias, une sur quatre contient aussi de la
## Poussière. Chacune apporte un mot de merci (ThanksData) : nouveau tant que le carnet n'est pas complet.
## Renvoie {"ee", "pn"} (BigNum), "word" (indice du mot) et "new" (il vient d'être collé), vide sans capsule.
func open_capsule() -> Dictionary:
	if capsules_waiting <= 0:
		return {}
	capsules_waiting -= 1
	var gain := total_prod().mul_f(CAPSULE_SECONDS * stat("capsule_value"))
	add_ee(gain)
	var dust := BigNum.zero()
	if stat("capsule_pn") > 0.0:
		_capsule_tip += stat("capsule_pn")
		if _capsule_tip >= 0.999:
			_capsule_tip -= 1.0
			dust = BigNum.from_float(CAPSULE_PN * pn_mult())
			add_pn(dust)
	capsules_opened += 1
	var word := ThanksData.next_word(thanks_words, randf())
	var fresh := word >= 0 and not thanks_words.has(word)
	if fresh:
		thanks_words.append(word)
	capsule_opened.emit(gain, dust)
	fire("first_capsule")
	if fresh and thanks_complete():
		invalidate()   # le bonus du carnet complet vaut pour les capsules suivantes
		fire("thanks_complete")
	return {"ee": gain, "pn": dust, "word": word, "new": fresh}


## Le carnet des mots de merci est complet (tous les mots de ThanksData collés).
func thanks_complete() -> bool:
	return thanks_words.size() >= ThanksData.count()


# --- Signes des mini-jeux (Archives, Direction) ----------------------------------------
# Toutes les SIGN_EVERY âmes servies (à la main, par le bras ou par la poire), un signe arrive au guichet : la fiche
# égarée (Archives) ou la pile de formulaires (Direction), en alternance quand les deux étages sont ouverts. Pas joués,
# ils s'accumulent, SIGN_MAX de chaque sorte au plus. Un clic sur un signe ouvre son mini-jeu (MinigameSigns, Main).

## Les sortes de mini-jeux que les étages achetés envoient au guichet : « fiche » (Archives), « formulaires » (Direction).
func sign_kinds() -> Array[String]:
	var out: Array[String] = []
	if levels[F_ARCHIVES] >= 1:
		out.append("fiche")
	if levels[F_DIRECTION] >= 1:
		out.append("formulaires")
	return out


## Signes de la sorte `kind` qui attendent au guichet.
func signs_of(kind: String) -> int:
	return minigame_signs.count(kind)


func _count_sign(_reward: BigNum, _info: Dictionary) -> void:
	var kinds := sign_kinds()
	if kinds.is_empty():
		return   # rien avant l'achat des Archives ou de la Direction
	sign_toward += 1
	if sign_toward < SIGN_EVERY:
		return
	sign_toward = 0
	# en alternance : d'abord la sorte qui n'est pas venue la dernière fois, l'autre si celle-ci est au complet
	if kinds.size() > 1 and kinds[0] == _sign_last:
		kinds.reverse()
	for kind: String in kinds:
		if signs_of(kind) < SIGN_MAX:
			minigame_signs.append(kind)
			_sign_last = kind
			minigame_signs_changed.emit()
			return


## On ouvre le mini-jeu `kind` depuis son signe au guichet : le plus ancien signe de cette sorte s'en va. false sans signe.
func take_sign(kind: String) -> bool:
	var i := minigame_signs.find(kind)
	if i < 0:
		return false
	minigame_signs.remove_at(i)
	minigame_signs_changed.emit()
	return true


# --- Salle d'attente (Bureau des Rêves Oubliés) ----------------------------------------
# Les âmes qui passeront ensuite sont tirées d'avance par le comptoir (Counter) et rangées ici. Le comptoir garde son
# rythme : quand il est prêt, il appelle l'âme choisie, sinon la première ; un Dossier Prioritaire passe toujours devant.

## Places de la salle d'attente : 0 sans le Bureau des Rêves, 2 avec, +1 par niveau de Salle d'Attente.
func waiting_capacity() -> int:
	if levels[F_MARKET] < 1:
		return 0
	return WAITING_BASE + int(stat("waiting_slots"))


## Les âmes en attente, dans l'ordre de passage sans choix : copies {uid, emotion, dossier, perso, seed, chosen}.
func waiting_souls() -> Array:
	var out: Array = []
	for w: Dictionary in waiting:
		var c := w.duplicate()
		c["chosen"] = int(w["uid"]) == waiting_pick
		out.append(c)
	return out


## Range une âme dans la salle d'attente (écrit par Counter). Un Dossier Prioritaire se met devant.
func waiting_add(entry: Dictionary) -> void:
	_waiting_uid += 1
	var e := entry.duplicate()
	e["uid"] = _waiting_uid
	if int(e.get("dossier", -1)) >= 0:
		waiting.push_front(e)
	else:
		waiting.append(e)
	waiting_changed.emit()


## Choisit l'âme `i` de la salle d'attente pour le prochain passage. false si elle n'existe pas.
func waiting_choose(i: int) -> bool:
	if i < 0 or i >= waiting.size():
		return false
	waiting_pick = int(waiting[i]["uid"])
	waiting_changed.emit()
	return true


## L'âme qui passe au guichet : un Dossier Prioritaire d'abord, puis l'âme choisie, sinon la première. {} si personne.
func waiting_take() -> Dictionary:
	if waiting.is_empty():
		return {}
	var idx := 0
	if int(waiting[0].get("dossier", -1)) < 0:
		for k in waiting.size():
			if int(waiting[k]["uid"]) == waiting_pick:
				idx = k
				break
	var e: Dictionary = waiting[idx]
	waiting.remove_at(idx)
	if int(e["uid"]) == waiting_pick:
		waiting_pick = -1
	waiting_changed.emit()
	return e


## Vide la salle d'attente (réincarnation, autre partie).
func waiting_clear() -> void:
	waiting.clear()
	waiting_pick = -1
	waiting_changed.emit()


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
	combo = 0
	chain = 0
	last_emotion = -1
	buff_left = 0.0
	buff_mult_val = 1.0
	waiting_clear()   # les étages repartent de zéro : le Bureau des Rêves aussi
	capsule_wait = -1.0   # les capsules et les signes déjà posés sur le guichet attendent toujours (le guichet est gardé)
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
		"memos_seen": memos_seen, "events_fired": events_fired, "decor_pieces": decor_pieces, "recent_souls": recent_souls,
		"levels": levels, "skills": skills,
		"dossiers_done": dossiers_done, "stories_heard": stories_heard, "returned_items": returned_items, "current_job": current_job,
		"thanks_words": thanks_words, "capsules_waiting": capsules_waiting, "minigame_signs": minigame_signs, "sign_toward": sign_toward,
		"souls_served": souls_served, "jobs_done": jobs_done, "souls_since_dossier": souls_since_dossier,
		"playtime": playtime, "mistakes_total": mistakes_total, "best_combo": best_combo, "cat_pets": cat_pets,
		"tickles": tickles, "arm_grabs": arm_grabs, "belt_distance": belt_distance, "buy_amount": buy_amount,
		"orders": orders.to_dict(),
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
	# [decor] absent des sauvegardes d'avant le 12 déc. 2026 : liste vide, et DecorPieces pose d'emblée, sans défilé,
	# tout ce que la partie avait déjà gagné
	decor_pieces = []
	for p in d.get("decor_pieces", []):
		if DecorPiecesData.PIECES.has(String(p)) and not decor_pieces.has(String(p)):
			decor_pieces.append(String(p))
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
	returned_items = []   # absent des sauvegardes d'avant la version 2 : le Registre des Objets Rendus repart de zéro
	for rid in d.get("returned_items", []):
		if not returned_items.has(int(rid)):
			returned_items.append(int(rid))
	# absents des sauvegardes d'avant le 11 déc. 2026 : carnet vide, aucune capsule ni aucun signe au guichet
	thanks_words = []
	for wid in d.get("thanks_words", []):
		if int(wid) >= 0 and int(wid) < ThanksData.count() and not thanks_words.has(int(wid)):
			thanks_words.append(int(wid))
	capsules_waiting = clampi(int(d.get("capsules_waiting", 0)), 0, CAPSULE_WAITING_MAX)
	minigame_signs = []
	for kind in d.get("minigame_signs", []):
		if String(kind) in ["fiche", "formulaires"] and minigame_signs.count(String(kind)) < SIGN_MAX:
			minigame_signs.append(String(kind))
	sign_toward = clampi(int(d.get("sign_toward", 0)), 0, SIGN_EVERY - 1)
	_sign_last = minigame_signs[-1] if not minigame_signs.is_empty() else ""
	story_reading = false
	# état de session : jamais hérité d'une autre partie (changement d'emplacement dans la même session)
	combo = 0
	combo_timer = 0.0
	chain = 0
	last_emotion = -1
	buff_left = 0.0
	buff_mult_val = 1.0
	cat_cooldown = 0.0
	waiting.clear()
	waiting_pick = -1
	capsule_wait = -1.0
	capsule_hold = false
	_capsule_tip = 0.0
	current_job = {}
	_auto_t = 0.0
	assemble_hold = false   # (la vue de l'Atelier le repose à l'image suivante si elle est ouverte)
	var job: Dictionary = d.get("current_job", {})
	if not job.is_empty():
		current_job = {
			"item_id": int(job.get("item_id", 0)), "fragments": int(job.get("fragments", 3)),
			"emotion": int(job.get("emotion", 0)), "dossier": int(job.get("dossier", -1)),
			"placed": int(job.get("placed", 0)), "assembled": bool(job.get("assembled", false)),
			"progress": float(job.get("progress", 0.0)),
			"clean": bool(job.get("clean", false)),   # inconnu dans les anciennes sauvegardes : pas de bonus Mains Douces
			# mini-jeu de l'Atelier, absents avant le 11 déc. 2026 : un travail encore propre a tout posé à la main
			"hand": int(job.get("hand", int(job.get("placed", 0)) if bool(job.get("clean", false)) else 0)),
			"slips": int(job.get("slips", 0)),
		}
		# l'âme qui reviendra chercher l'objet réparé : son personnage et la graine de sa fiche (écrits par `Counter`) ;
		# absents des anciennes sauvegardes, le comptoir tire alors un personnage de l'émotion
		if job.has("perso"):
			current_job["perso"] = String(job["perso"])
		if job.has("lore_seed"):
			current_job["lore_seed"] = int(job["lore_seed"])
	var amount := int(d.get("buy_amount", 1))
	buy_amount = amount if amount in [0, 1, 10, 100] else 1
	orders.from_dict(d.get("orders", {}))   # absent des anciennes sauvegardes : aucune commande, la première arrive bientôt
	invalidate()
