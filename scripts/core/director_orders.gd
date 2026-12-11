class_name DirectorOrders
extends RefCounted
## Les commandes du Directeur : l'état (une commande à la fois), ce qui les fait avancer (À LA MAIN seulement), la prime.
## Une seule instance, tenue par Game (`Game.orders`) et sauvegardée avec la partie (`to_dict` / `from_dict`, chaque champ
## avec sa valeur par défaut). Le catalogue et les textes sont dans `OrdersData` ; la fiche (au coin du guichet, avec la
## carte de pointage), dans `DirectorOrder`.
##
## Rythme : les commandes s'ouvrent avec l'étage Tubes (elles arrivent par tube) ; la suivante arrive au bout de
## `GAP_SOULS` âmes servies (main ou bras) après la précédente ET d'au moins `GAP_SECONDS` de jeu (5 min, la pause), au
## premier moment calme (`try_issue` : guichet visible, aucun récit en cours). La pause (décision de l'utilisateur, 11 déc.
## 2026 : « il ne doit pas en tomber toutes les minutes ») ne compte que le temps de jeu (`tick`, depuis `Game._process` :
## ni la pause café, ni le jeu fermé) ; elle commence quand une commande est honorée ou retirée. La première commande n'en
## a pas. Mesure (dev/commandes_rythme.gd, dev/directeur_bot.gd) : 45 âmes passent en 2,5 à 3,3 min pour la main la plus
## rapide, 6,4 à 7,2 min pour le guichet automatique à fond, 5,4 à 5,6 min pour le joueur virtuel ; la pause ne
## freine donc que le jeu le plus rapide (une commande toutes les 3 min au plus vite sans elle). Une commande n'a pas
## d'heure limite.
## Ce qui compte : une âme servie à la main (pas par le bras), une capsule ouverte, une réparation où au moins un fragment
## a été posé à la main (le stagiaire assembleur peut aider, pas tout faire : à son plus haut niveau, une réparation
## « propre » des Mains Douces devient presque impossible), une pile de formulaires, une fiche retrouvée, le papillon
## raccompagné. Les stagiaires, le bras et la pince ne remplissent jamais une commande.
## Une réincarnation ou un cycle cosmique retire la commande en cours, sans prime (l'immeuble repart de zéro, la prime
## promise ne doit pas passer dans la vie suivante).

signal arrived(order: Dictionary)
signal progressed(order: Dictionary)
signal completed(order: Dictionary, paid: Dictionary)   # paid : {"ee": BigNum, "pn": BigNum, "tk": int}
signal withdrawn

const UNLOCK_EVENT := "floor_3"     # Game.fire("floor_3") : l'étage Tubes a été ouvert une fois (jalon gardé à vie)
const FIRST_GAP := 10               # âmes servies entre l'ouverture des Tubes (ou une commande retirée) et la commande suivante
const GAP_SOULS := 45               # âmes servies (main ou bras) entre une commande honorée et la suivante
const GAP_SECONDS := 300.0          # et au moins tant de secondes de jeu (5 min) après une commande honorée ou retirée
const GOAL_RAMP := 8.0              # l'objectif atteint le haut de sa fourchette après tant de commandes honorées
const AVOID_LAST := 2               # une sorte de commande ne revient pas avant deux autres
const BASE_SOULS := 10.0            # fond de prime en Éclats : la récompense de base de dix âmes (pèse en début de partie)
const PN_PER_REPAIR := 12.0         # Poussière d'une réparation moyenne (3 fragments × 4), × gain de Poussière, × Atelier
const TK_SHARE := 0.03              # prime en Tampons Karmiques : 3 % de ceux qu'on a déjà, au moins 1
const FORMS_MIN_QUALITY := 0.4      # une pile tamponnée trop de travers ne compte pas
const NIGHT_WEIGHT := 3.0           # le soir et la nuit, les commandes « de nuit » et « papillon » sortent plus souvent

var active: Dictionary = {}         # {kind, goal, count, emotion, variant, ee, pn, tk} (ee, pn : BigNum) ; {} : aucune
var done: int = 0                   # commandes honorées depuis le début de la partie
var souls_left: int = FIRST_GAP     # âmes à servir avant la prochaine commande
var wait_left: float = 0.0          # secondes de jeu avant la prochaine commande (la pause ; 0 : aucune)
var recent: Array[String] = []      # dernières sortes tirées (AVOID_LAST)
var _attached: bool = false
var _auto_pieces: int = 0           # fragments de la réparation en cours posés par le stagiaire assembleur


## Branche les signaux de Game (une fois, depuis `Game._ready`).
func attach() -> void:
	if _attached:
		return
	_attached = true
	Game.soul_served.connect(_on_soul_served)
	Game.repair_finished.connect(_on_repair_finished)
	Game.job_started.connect(_on_job_started)
	Game.job_piece_auto.connect(_on_job_piece_auto)
	Game.capsule_opened.connect(_on_capsule_opened)
	Game.minigame_played.connect(_on_minigame)
	Game.prestiged.connect(_on_new_life)
	Game.cosmic_done.connect(_on_new_life)


## Les commandes existent-elles déjà dans cette partie ? (l'étage Tubes a été ouvert au moins une fois)
func unlocked() -> bool:
	return UNLOCK_EVENT in Game.events_fired or Game.levels[Game.F_TUBES] >= 1


func has_order() -> bool:
	return not active.is_empty()


## Le temps de jeu passe (appelé par `Game._process`) : la pause entre deux commandes s'écoule.
func tick(delta: float) -> void:
	if wait_left > 0.0 and not has_order():
		wait_left = maxf(wait_left - delta, 0.0)


## Fait arriver la commande suivante si c'est son tour (les âmes servies, la pause finie) et que le moment s'y prête :
## guichet visible (`counter_visible`), aucun récit en cours. Renvoie true si une commande vient d'arriver.
func try_issue(counter_visible: bool) -> bool:
	if has_order() or not unlocked() or souls_left > 0 or wait_left > 0.0:
		return false
	if Game.story_reading or not counter_visible:
		return false
	return not issue().is_empty()


## Tire et pose une commande (`force_kind` : pour les tests). Poste la note de service par le Narrateur.
func issue(force_kind: String = "") -> Dictionary:
	var very_first := done == 0 and recent.is_empty()
	var kind := force_kind
	if kind == "":
		kind = OrdersData.FIRST_KIND if very_first else _pick_kind()
	var spec := OrdersData.by_kind(kind)
	if spec.is_empty():
		return {}
	var goal := goal_for(spec)
	var emotion := randi() % ItemsData.EMOTIONS.size() if kind == "emotion" else -1
	var paid := reward_for(spec, goal)
	active = {
		"kind": kind, "goal": goal, "count": 0, "emotion": emotion,
		"variant": randi() % (spec["notes"] as Array).size(), "first": very_first and kind == OrdersData.FIRST_KIND,
		"ee": paid["ee"], "pn": paid["pn"], "tk": paid["tk"],
	}
	recent.append(kind)
	while recent.size() > AVOID_LAST:
		recent.pop_front()
	arrived.emit(active)
	Narrator.post_note(sender(), note_text(active))
	return active


## Réincarnation ou cycle cosmique : l'immeuble repart de zéro, la commande en cours avec lui.
func _on_new_life(_gained: int) -> void:
	withdraw()


## Retire la commande en cours, sans prime (réincarnation, cycle cosmique).
func withdraw() -> void:
	if not has_order():
		return
	active = {}
	souls_left = FIRST_GAP
	wait_left = GAP_SECONDS
	withdrawn.emit()


# --- Ce qui fait avancer une commande --------------------------------------------------------------------------------

func _on_soul_served(_reward: BigNum, info: Dictionary) -> void:
	if not has_order():
		if unlocked():
			souls_left = maxi(souls_left - 1, 0)
		return
	if bool(info.get("by_arm", false)):
		return   # le bras ne remplit jamais une commande
	if counts_soul(String(active["kind"]), info):
		_advance()


## Cette âme servie à la main compte-t-elle pour une commande de cette sorte ?
func counts_soul(kind: String, info: Dictionary) -> bool:
	var emotion := int(info.get("emotion", -1))
	match kind:
		"sans_faute":
			return int(info.get("mistakes", 0)) == 0
		"emotion":
			return emotion >= 0 and emotion == int(active.get("emotion", -2))
		"rythme":
			return int(info.get("combo", 0)) >= 3
		"affinite":
			return int(info.get("chain", 0)) >= 1
		"bourse":
			return emotion >= 0 and Game.market_mult(emotion) > 1.0
		"nuit":
			return String(info.get("perso", "")) in Game.NIGHT_SOULS
	return false


func _on_job_started(_job: Dictionary) -> void:
	_auto_pieces = 0


func _on_job_piece_auto(_job: Dictionary) -> void:
	_auto_pieces += 1


## Une réparation compte si au moins un de ses fragments a été posé à la main (faux pas compris).
func _on_repair_finished(job: Dictionary, summary: Dictionary) -> void:
	var by_hand := bool(summary.get("clean", false)) or int(job.get("fragments", 0)) - _auto_pieces >= 1
	_auto_pieces = 0
	if has_order() and String(active["kind"]) == "reparation" and by_hand:
		_advance()


func _on_capsule_opened(_ee: BigNum, _pn: BigNum) -> void:
	if has_order() and String(active["kind"]) == "capsules":
		_advance()


func _on_minigame(kind: String, quality: float) -> void:
	if not has_order() or String(active["kind"]) != kind:
		return
	if kind == "formulaires" and quality < FORMS_MIN_QUALITY:
		return
	if kind in ["formulaires", "fiche", "papillon"]:
		_advance()


func _advance() -> void:
	active["count"] = mini(int(active["count"]) + 1, int(active["goal"]))
	progressed.emit(active)
	if int(active["count"]) >= int(active["goal"]):
		_complete()


## Commande remplie : la prime promise (ou davantage si la production a grandi depuis), puis la suivante se prépare.
func _complete() -> void:
	var order := active
	var spec := OrdersData.by_kind(String(order["kind"]))
	var now := reward_for(spec, int(order["goal"]))
	var ee: BigNum = order["ee"]
	var pn: BigNum = order["pn"]
	if (now["ee"] as BigNum).gte(ee):
		ee = now["ee"]
	if (now["pn"] as BigNum).gte(pn):
		pn = now["pn"]
	var tk := maxi(int(order["tk"]), int(now["tk"])) if int(order["tk"]) > 0 else 0
	if not ee.is_zero():
		Game.add_ee(ee)
	if not pn.is_zero():
		Game.add_pn(pn)
	if tk > 0:
		Game.tk += tk
		Game.tk_cycle += tk
		Game.invalidate()
	done += 1
	souls_left = GAP_SOULS
	wait_left = GAP_SECONDS
	active = {}
	completed.emit(order, {"ee": ee, "pn": pn, "tk": tk})


# --- Tirage ------------------------------------------------------------------------------------------------------------

## La commande est-elle possible maintenant ? (l'étage qu'elle demande est ouvert, etc.)
func eligible(kind: String) -> bool:
	match kind:
		"sans_faute", "emotion", "nuit":
			return true
		"rythme":
			return floori(Game.stat("combo_max")) >= 3
		"affinite":
			return Game.levels[Game.F_LOVE] >= 1
		"bourse":
			return Game.levels[Game.F_MARKET] >= 1
		"papillon":
			return not Moth.done_tonight
		"capsules":
			return Game.levels[Game.F_TUBES] >= 1
		"reparation":
			return Game.levels[Game.F_WORKSHOP] >= 1
		"formulaires":
			return Game.levels[Game.F_DIRECTION] >= 1
		"fiche":
			return Game.levels[Game.F_ARCHIVES] >= 1
	return false


func _pick_kind() -> String:
	var evening := Background.moment_at(Background.phase) in ["soir", "nuit"]
	var pool: Array[String] = []
	var weights: Array[float] = []
	for spec: Dictionary in OrdersData.KINDS:
		var kind := String(spec["kind"])
		if not eligible(kind) or kind in recent:
			continue
		pool.append(kind)
		weights.append(NIGHT_WEIGHT if evening and kind in ["nuit", "papillon"] else 1.0)
	if pool.is_empty():
		return OrdersData.FIRST_KIND
	var total := 0.0
	for w in weights:
		total += w
	var r := randf() * total
	for i in pool.size():
		r -= weights[i]
		if r <= 0.0:
			return pool[i]
	return pool[-1]


## Objectif : le bas de la fourchette au début, le haut après `GOAL_RAMP` commandes honorées ; arrondi à 5 au-delà de 20.
func goal_for(spec: Dictionary) -> int:
	var lo := int(spec["goal"][0])
	var hi := int(spec["goal"][1])
	var g := lo + roundi((hi - lo) * clampf(done / GOAL_RAMP, 0.0, 1.0) * randf_range(0.7, 1.0))
	if g >= 20:
		g = roundi(g / 5.0) * 5
	return clampi(g, lo, hi)


## Prime d'une commande, à la production d'aujourd'hui : {"ee": BigNum, "pn": BigNum, "tk": int}.
##   ee : `secs` × objectif secondes de production (hors coup de fouet « Restauré » d'une réparation, qui ne dure
##        que quelques secondes) + la récompense de base de `BASE_SOULS` âmes ;
##   pn : `pn_repairs` × objectif réparations moyennes ;
##   tk_or_ee : 3 % des Tampons Karmiques déjà gagnés (au moins 1) après la première réincarnation, sinon des Éclats.
static func reward_for(spec: Dictionary, goal: int) -> Dictionary:
	var out := {"ee": BigNum.zero(), "pn": BigNum.zero(), "tk": 0}
	var pay := String(spec.get("pay", "ee"))
	if pay == "tk_or_ee" and Game.prestige_count >= 1:
		out["tk"] = maxi(1, roundi(Game.tk * TK_SHARE))
	elif pay == "pn":
		var per := PN_PER_REPAIR * Game.pn_mult() * (1.0 + 0.05 * Game.intern_count())
		out["pn"] = BigNum.from_float(per * float(spec.get("pn_repairs", 1.0)) * goal)
	else:
		var secs := float(spec.get("secs", 60.0)) * goal
		var buff := Game.buff_mult_val   # le « Restauré » d'une réparation ne dure que quelques secondes : hors prime
		if buff != 1.0:
			Game.buff_mult_val = 1.0
			Game.invalidate()
		out["ee"] = Game.total_prod().mul_f(secs).add(Game.base_soul_reward().mul_f(BASE_SOULS))
		if buff != 1.0:
			Game.buff_mult_val = buff
			Game.invalidate()
	return out


# --- Textes ------------------------------------------------------------------------------------------------------------

## Qui signe : la Direction ; après la fin « Directeur », c'est toi.
static func sender() -> String:
	return OrdersData.SENDER_DIRECTOR if Game.director_mode() else OrdersData.SENDER


## La prime avec l'icône de sa monnaie (« {ee} 1,24 M »).
static func prime_text(order: Dictionary) -> String:
	if int(order.get("tk", 0)) > 0:
		return "{tk} %d" % int(order["tk"])
	var pn: BigNum = order.get("pn", BigNum.zero())
	if not pn.is_zero():
		return "{pn} %s" % pn.format()
	var ee: BigNum = order.get("ee", BigNum.zero())
	return "{ee} %s" % ee.format()


## La prime en toutes lettres, pour une infobulle (« 1,24 M Éclats d'Éther »).
static func prime_words(order: Dictionary) -> String:
	if int(order.get("tk", 0)) > 0:
		var n := int(order["tk"])
		return "%d %s" % [n, "Tampon Karmique" if n == 1 else CurrencyIcons.name_of("tk")]
	var pn: BigNum = order.get("pn", BigNum.zero())
	if not pn.is_zero():
		return "%s %s" % [pn.format(), CurrencyIcons.name_of("pn")]
	var ee: BigNum = order.get("ee", BigNum.zero())
	return "%s %s" % [ee.format(), CurrencyIcons.name_of("ee")]


## La note de service de l'arrivée, prime comprise.
static func note_text(order: Dictionary) -> String:
	var spec := OrdersData.by_kind(String(order.get("kind", "")))
	if spec.is_empty():
		return ""
	var notes: Array = spec["notes"]
	var body := OrdersData.FIRST_NOTE if bool(order.get("first", false)) else String(notes[clampi(int(order.get("variant", 0)), 0, notes.size() - 1)])
	return "%s Prime : %s." % [OrdersData.fill(body, int(order["goal"]), int(order.get("emotion", -1))), prime_text(order)]


## Le titre court de la fiche (« Sans erreur », « Espoir »).
static func label_text(order: Dictionary) -> String:
	var spec := OrdersData.by_kind(String(order.get("kind", "")))
	return OrdersData.fill(String(spec.get("label", "")), int(order.get("goal", 0)), int(order.get("emotion", -1)))


## L'avancement (« 12 / 40 âmes »).
static func progress_text(order: Dictionary) -> String:
	var spec := OrdersData.by_kind(String(order.get("kind", "")))
	var s := "%d / %d" % [int(order.get("count", 0)), int(order.get("goal", 0))]
	var unit := String(spec.get("unit", ""))
	return s + " " + unit if unit != "" else s


## L'infobulle de la fiche : la consigne entière, où on en est, la prime en toutes lettres.
static func tooltip_text(order: Dictionary) -> String:
	var spec := OrdersData.by_kind(String(order.get("kind", "")))
	var rule := OrdersData.fill(String(spec.get("rule", "")), int(order.get("goal", 0)), int(order.get("emotion", -1)))
	return "Commande de la Direction : %s. Fait : %d sur %d. Prime : %s. À remplir à la main, sans heure limite." % [
		rule, int(order.get("count", 0)), int(order.get("goal", 0)), prime_words(order)]


# --- Sauvegarde --------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var a := {}
	if has_order():
		a = active.duplicate()
		a["ee"] = (active["ee"] as BigNum).to_save()
		a["pn"] = (active["pn"] as BigNum).to_save()
	return {"active": a, "done": done, "souls_left": souls_left, "wait_left": wait_left, "recent": recent.duplicate()}


## Valeurs par défaut pour tout champ absent (anciennes sauvegardes : aucune commande, la première arrive bientôt ;
## d'avant la pause : pas de pause, les âmes gardées).
func from_dict(d: Dictionary) -> void:
	done = maxi(int(d.get("done", 0)), 0)
	souls_left = clampi(int(d.get("souls_left", FIRST_GAP)), 0, GAP_SOULS)
	wait_left = clampf(float(d.get("wait_left", 0.0)), 0.0, GAP_SECONDS)
	recent = []
	for k in d.get("recent", []):
		if not OrdersData.by_kind(String(k)).is_empty():
			recent.append(String(k))
	active = {}
	var a: Variant = d.get("active", {})
	if a is Dictionary and not (a as Dictionary).is_empty():
		var kind := String(a.get("kind", ""))
		var spec := OrdersData.by_kind(kind)
		if not spec.is_empty():
			var goal := maxi(int(a.get("goal", spec["goal"][0])), 1)
			active = {
				"kind": kind, "goal": goal, "count": clampi(int(a.get("count", 0)), 0, goal - 1),
				"emotion": clampi(int(a.get("emotion", -1)), -1, ItemsData.EMOTIONS.size() - 1),
				"variant": maxi(int(a.get("variant", 0)), 0), "first": bool(a.get("first", false)),
				"ee": BigNum.from_save(a.get("ee")), "pn": BigNum.from_save(a.get("pn")), "tk": maxi(int(a.get("tk", 0)), 0),
			}
			if kind == "emotion" and int(active["emotion"]) < 0:
				active["emotion"] = 0
