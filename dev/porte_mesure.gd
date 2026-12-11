extends Node
## Banc de la porte des âmes (11 déc. 2026). Question de l'utilisateur sur la capture « ouverte, de nuit » : « l'âme est
## déjà en train de rentrer que l'autre parle encore : c'est normal ? ». Le guichet tourne en temps de jeu avancé à la
## main (images de 1/60 s, arbre en pause : ni la machine ni sa charge ne comptent), dans quatre régimes : début de
## partie à la main, Tubes à la main, rythme maximal à la main, rythme maximal en automatique (tapis à fond, cornet,
## pince). Un joueur simulé sert à la main : il écoute l'âme, lit l'indice, tient la poire et clique l'objet dès qu'il
## passe devant lui. Pour chaque âme servie, la chronologie depuis le service : porte grande ouverte, fin de la frappe du
## dernier mot, départ de l'âme servie, l'âme suivante paraît sur le seuil, prend corps, est jouable, bulle du dernier
## mot fermée ou remplacée. Puis les âmes par minute.
## Chaque régime tourne avec chaque réglage du départ de l'âme servie (Counter.parting) : « avant » (OVERLAP, l'âme
## suivante entre pendant le dernier mot), « attente » (WAIT, frappe normale, l'entrée absorbe ce qu'elle peut) et
## « après » (HURRY, le réglage du jeu : le dernier mot est dit à temps), avec la même graine.
## Lancer : godot --headless --path . res://dev/porte_mesure.tscn
## Variables d'environnement (facultatives) : PORTE_VARIANTES=avant,attente,apres ; PORTE_GRAINES=404,405 ;
## PORTE_REGIMES=0,3 (numéros des régimes).

const DT := 1.0 / 60.0
const STEPS_PER_FRAME := 8
## Le joueur simulé : il écoute l'âme 0,35 s après son arrivée, lit l'indice écrit 0,5 s, tient la poire, et clique
## l'objet 0,25 s après qu'il est passé dans la partie bien visible du tapis.
const R_LISTEN := 0.35
const R_READ := 0.5
const R_PICK := 0.25
const SEEN := Vector2(150.0, 760.0)

const REGIMES := [
	{"nom": "début de partie, à la main", "secs": 360.0, "souls": 5, "tubes": 0, "main": true, "equip": {}},
	{"nom": "Tubes, à la main", "secs": 240.0, "souls": 150, "tubes": 1, "main": true,
		"equip": {"moteur_vitesse": 2, "cafetiere": 2}},
	{"nom": "rythme maximal, à la main", "secs": 240.0, "souls": 400, "tubes": 1, "main": true,
		"equip": {"moteur_vitesse": 4, "moteur_auto": 5, "oreille": 2, "cafetiere": 4}},
	{"nom": "rythme maximal, guichet automatique", "secs": 360.0, "souls": 400, "tubes": 1, "main": false,
		"equip": {"moteur_vitesse": 4, "moteur_auto": 5, "oreille": 2, "bras": 8, "cafetiere": 4}},
]

const VARIANTS := {"avant": Counter.Parting.OVERLAP, "attente": Counter.Parting.WAIT, "apres": Counter.Parting.HURRY}

var _counter: Counter
var _t := 0.0
var _table: Array[String] = []     # une ligne par régime, réglage et graine, pour le récapitulatif
var _rec: Dictionary = {}          # chronologie de l'âme servie en cours de relevé
var _recs: Array = []
var _prev_state: int = -1
var _prev_served: int = 0
var _ghost_seen: Object = null
var _ghost_from := Vector2.ZERO
# joueur simulé
var _p_phase := ""
var _p_t := 0.0
var _holding := false


func _step() -> void:
	_counter._process(DT)
	for tw: Tween in get_tree().get_processed_tweens():
		if tw.is_valid() and tw.is_running():
			tw.custom_step(DT)
	_t += DT


func _hold(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = on
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## Le joueur simulé, une image : écouter, lire, chercher, cliquer.
func _player() -> void:
	var c := _counter
	if c.state != Counter.State.WAITING:
		_p_phase = ""
		_hold(false)
		return
	if _p_phase == "":
		_p_phase = "écoute"
		_p_t = 0.0
	_p_t += DT
	match _p_phase:
		"écoute":
			if c.clue_level >= 1:
				_p_phase = "lecture"
				_p_t = 0.0
			elif _p_t >= R_LISTEN:
				c._on_spirit_pressed()
		"lecture":
			if not c._bubble_typer.done:
				_p_t = 0.0
			elif _p_t >= R_READ:
				_p_phase = "recherche"
				_p_t = 0.0
		"recherche":
			_hold(true)
			var v := _target_seen()
			if v != null:
				_p_phase = "clic"
				_p_t = 0.0
		"clic":
			if _p_t >= R_PICK:
				var v := _target_seen()
				if v == null:
					_p_phase = "recherche"
				else:
					_hold(false)
					c._on_item_pressed(v)


func _target_seen() -> ItemView:
	var c := _counter
	for i in c._belt_n:
		var v: ItemView = c.belt_items[i]
		if v.visible and v.item_id == c.target_item:
			var x := c.belt_clip.position.x + v.position.x + 60.0
			if x >= SEEN.x and x <= SEEN.y:
				return v
	return null


## Relevé d'une image : les moments de la chronologie de l'âme servie.
func _watch() -> void:
	var c := _counter
	var st := int(c.state)
	if st == Counter.State.LEAVING and _prev_state != Counter.State.LEAVING and Game.souls_served > _prev_served:
		_close_rec()
		var line := c._bubble_text
		_rec = {"srv": _t, "line": line, "n": line.length(), "arm": float(c.get("_arm_land_t")) > 0.0,
			"open": -1.0, "said": -1.0, "leave": -1.0, "spawn": -1.0, "show": -1.0, "lit": -1.0, "play": -1.0,
			"bubble": -1.0, "cps": c._bubble_typer.cps}
		_ghost_seen = null
	_prev_served = Game.souls_served
	if not _rec.is_empty():
		var r := _rec
		var door: SoulDoor = SoulDoor.current
		if float(r["open"]) < 0.0 and door != null and door.visible and door.ajar >= 0.99:
			r["open"] = _t
		if float(r["said"]) < 0.0 and (c._bubble_text != String(r["line"]) or c._bubble_typer.done):
			r["said"] = _t
		if float(r["bubble"]) < 0.0 and (c.bubble_k <= 0.02 or c._bubble_text != String(r["line"])):
			r["bubble"] = _t
		var gh: Variant = c.get("_ghost")   # (non typé : l'âme partie peut déjà être libérée)
		if is_instance_valid(gh) and gh != _ghost_seen and float(r["leave"]) < 0.0:
			_ghost_seen = gh
			_ghost_from = (gh as Control).position
		if _ghost_seen != null and is_instance_valid(_ghost_seen) and float(r["leave"]) < 0.0:
			var g := _ghost_seen as Control
			if g.position.distance_to(_ghost_from) > 1.0 or g.modulate.a < 0.97:
				r["leave"] = _t
		if float(r["spawn"]) < 0.0 and st == Counter.State.ENTERING and _prev_state != Counter.State.ENTERING:
			r["spawn"] = _t
		if float(r["spawn"]) >= 0.0:
			var a := c.spirit.modulate.a
			if float(r["show"]) < 0.0 and a > 0.05:
				r["show"] = _t
			if float(r["lit"]) < 0.0 and a >= 0.98:
				r["lit"] = _t
			if float(r["play"]) < 0.0 and (st == Counter.State.WAITING or st == Counter.State.STORY):
				r["play"] = _t
	_prev_state = st


func _close_rec() -> void:
	if not _rec.is_empty() and float(_rec["play"]) >= 0.0:
		_recs.append(_rec)
	_rec = {}


func _setup(reg: Dictionary) -> void:
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)
	Game.souls_served = int(reg["souls"])
	var heard: Array[int] = []
	for d in range(100, 115):
		heard.append(d)
	Game.stories_heard = heard
	Game.equipment = (reg["equip"] as Dictionary).duplicate()
	Game.levels[Game.F_TUBES] = int(reg["tubes"])
	Game.invalidate()


func _run(reg: Dictionary, variant: String, sd: int) -> void:
	_setup(reg)
	Counter.parting = int(VARIANTS[variant])
	seed(sd)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await get_tree().process_frame
	_counter = main._counter
	_t = 0.0
	_recs = []
	_rec = {}
	_prev_state = -1
	_prev_served = Game.souls_served
	_p_phase = ""
	_holding = false
	var served0 := Game.souls_served
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var n := int(round(float(reg["secs"]) / DT))
	for i in n:
		if bool(reg["main"]):
			_player()
		_step()
		_watch()
		if i % STEPS_PER_FRAME == STEPS_PER_FRAME - 1:
			await get_tree().process_frame
	_hold(false)
	_close_rec()
	var served := Game.souls_served - served0
	_report(reg, d, served, variant, sd)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _stat(key: String, from: String = "srv") -> Vector3:
	var lo := INF
	var hi := -INF
	var sum := 0.0
	var k := 0
	for r: Dictionary in _recs:
		if float(r[key]) < 0.0:
			continue
		var v := float(r[key]) - float(r[from])
		lo = minf(lo, v)
		hi = maxf(hi, v)
		sum += v
		k += 1
	return Vector3(sum / maxf(k, 1), lo, hi)


func _report(reg: Dictionary, d: float, served: int, variant: String, sd: int) -> void:
	var mins := float(reg["secs"]) / 60.0
	print("")
	print("== %s [%s, graine %d] : d = %.3f, %d âmes servies en %.0f min de jeu : %.2f âmes/min" % [
		reg["nom"], variant, sd, d, served, mins, served / mins])
	for key: String in ["open", "said", "leave", "spawn", "show", "lit", "play", "bubble"]:
		var s := _stat(key)
		print("   %-7s après le service : moyenne %.2f s (de %.2f à %.2f)" % [key, s.x, s.y, s.z])
	var before_said := 0
	var overlap := 0.0
	var before_leave := 0
	var at_rest_talking := 0
	var arm := 0
	for r: Dictionary in _recs:
		if bool(r["arm"]):
			arm += 1
		if float(r["show"]) >= 0.0 and float(r["show"]) < float(r["said"]):
			before_said += 1
			overlap += float(r["said"]) - float(r["show"])
		# (à deux images près : l'âme servie part au moment même où la suivante paraît, il faut deux images pour le voir)
		if float(r["show"]) >= 0.0 and float(r["leave"]) >= 0.0 and float(r["show"]) < float(r["leave"]) - 2.5 * DT:
			before_leave += 1
		if float(r["play"]) < float(r["said"]):
			at_rest_talking += 1
	var nr := _recs.size()
	print("   l'âme suivante paraît sur le seuil avant la fin du dernier mot : %d sur %d (%.0f %%), %.2f s en moyenne avant" % [
		before_said, nr, 100.0 * before_said / maxf(nr, 1), overlap / maxf(before_said, 1)])
	print("   elle paraît avant que l'âme servie ne parte : %d sur %d ; elle est déjà jouable, sous la lampe, pendant le dernier mot : %d" % [
		before_leave, nr, at_rest_talking])
	print("   servies par la pince : %d ; frappe du dernier mot : %.0f car./s en moyenne ; jouable 1,2·d = %.2f s" % [
		arm, _mean_cps(), 1.2 * d])
	for i in mini(3, nr):
		var r: Dictionary = _recs[i]
		print("   ex. %d (%d car.%s) : porte %.2f | mot dit %.2f | départ %.2f | sur le seuil %.2f | corps %.2f | jouable %.2f | bulle %.2f" % [
			i + 1, int(r["n"]), ", pince" if bool(r["arm"]) else "", _rel(r, "open"), _rel(r, "said"), _rel(r, "leave"),
			_rel(r, "show"), _rel(r, "lit"), _rel(r, "play"), _rel(r, "bubble")])
	_table.append("%-38s | %-7s | %5d | %6.2f | %4d/%-4d | %5.2f s | %5.2f s | %4.0f" % [
		reg["nom"], variant, sd, served / mins, before_said, nr, _stat("play").x, _stat("show").x, _mean_cps()])


func _mean_cps() -> float:
	var s := 0.0
	for r: Dictionary in _recs:
		s += float(r["cps"])
	return s / maxf(_recs.size(), 1)


func _env_list(key: String, fallback: String) -> PackedStringArray:
	var s := OS.get_environment(key)
	return (s if s != "" else fallback).split(",", false)


func _rel(r: Dictionary, key: String) -> float:
	return float(r[key]) - float(r["srv"]) if float(r[key]) >= 0.0 else -1.0


func _ready() -> void:
	Engine.time_scale = 1.0
	SaveManager.save_path = "user://test_save.json"
	SaveManager.set_process(false)
	Access.reduced_motion = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var variants := _env_list("PORTE_VARIANTES", "avant,apres")
	var seeds := _env_list("PORTE_GRAINES", "404")
	var regs := _env_list("PORTE_REGIMES", "0,1,2,3")
	for ri: String in regs:
		for sd: String in seeds:
			for v: String in variants:
				await _run(REGIMES[int(ri)], v, int(sd))
	get_tree().paused = false
	Counter.parting = Counter.Parting.HURRY
	SaveManager.delete_save()
	print("")
	print("RÉCAPITULATIF : régime | réglage | graine | âmes/min | paraît avant la fin du dernier mot | jouable (moy.) | sur le seuil (moy.) | frappe car./s")
	for ln: String in _table:
		print(ln)
	print("FIN DU BANC")
	get_tree().quit()
