extends Node
## La pince et le don (outil de dev, headless, sauvegarde isolée). Un don à la main fait voler l'objet jusqu'à l'âme et le
## retire aussitôt du tapis ; la pince attrape (tapis arrêté un court instant, pince fermée sur l'objet, envol) ; ses
## ratés se voient (pince refermée dans le vide, objet qui glisse et retombe sur le tapis) ; l'économie ne change pas
## (service au même moment, envol de 0,35 s au plus).

const ItemFlight := preload("res://scripts/ui/item_flight.gd")

var problems := 0


func _check(ok: bool, what: String) -> void:
	print(("ok     " if ok else "ÉCHEC  ") + what)
	if not ok:
		problems += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _flights() -> int:
	return get_tree().get_nodes_in_group("item_flight").size()


## Une âme ordinaire qui attend, indice donné, son objet sur le tapis (rien de brisé, pas de récit).
func _fresh_soul(counter: Counter) -> ItemView:
	counter._spawn()
	counter.dossier_id = -1
	counter.is_broken = false
	counter.state = Counter.State.WAITING
	counter.clue_level = 2
	counter.spirit.position = Counter.SPIRIT_REST
	for i in counter._belt_n:
		var v := counter.belt_items[i]
		if v.visible and v.item_id == counter.target_item:
			return v
	return null


func _center_x(counter: Counter, v: ItemView) -> float:
	return counter.belt_clip.position.x + v.position.x + Counter.ITEM_W * 0.5


## Observe la prise image par image pendant `secs` (le rythme des âmes peut resserrer la prise : on ne vise pas un instant).
func _watch(counter: Counter, v: ItemView, secs: float) -> Dictionary:
	var seen := {"stopped": false, "closed_low": false, "carried": false, "lifted": false}
	var t := 0.0
	while t < secs:
		var closed := bool(counter.get("_arm_closed"))
		if counter._belt_v == 0.0 and float(counter.get("_arm_hold_t")) > 0.0:
			seen["stopped"] = true
		if closed and counter._arm_drop > 0.5:
			seen["closed_low"] = true
		if not v.visible and _flights() == 1:
			seen["lifted"] = true
			if closed or counter.get("_arm_head") != null:
				seen["carried"] = true
		await get_tree().process_frame
		t += get_process_delta_time()
	return seen


func _ready() -> void:
	Engine.time_scale = 1.0
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	SaveManager.set_process(false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	var counter: Counter = main._counter
	Game.levels[Game.F_WORKSHOP] = 0
	Game.invalidate()

	# 1. Don à la main : l'objet quitte le tapis aussitôt et vole jusqu'à l'âme ; service au même moment qu'avant
	var v := _fresh_soul(counter)
	var served := Game.souls_served
	var given_id := v.item_id
	counter._on_item_pressed(v)
	_check(Game.souls_served == served + 1 and counter.state == Counter.State.LEAVING, "don à la main : âme servie tout de suite")
	_check(not v.visible, "don à la main : l'objet n'est plus sur le tapis")
	_check(_flights() == 1, "don à la main : l'objet vole vers l'âme")
	await _wait(0.45)
	_check(_flights() == 0, "don à la main : envol fini en moins de 0,45 s")
	# (la vue peut déjà resservir au tapis de l'âme suivante, qui entre plus tôt depuis le 9 déc. 2026 : on vérifie l'objet)
	_check(not v.visible or v.item_id != given_id, "don à la main : l'objet n'est pas revenu sur le tapis")
	_check(ItemFlight.FLY <= 0.35, "envol de 0,35 s au plus (%.2f)" % ItemFlight.FLY)

	# 2. La pince prend : le tapis s'arrête, la pince se referme sur l'objet, le soulève, l'objet s'envole
	Game.equipment["bras"] = 8
	Game.invalidate()
	await _wait(0.2)
	v = _fresh_soul(counter)
	served = Game.souls_served
	counter._belt_v = 200.0
	counter.call("_arm_grab", v, _center_x(counter, v))
	_check(Game.souls_served == served + 1, "pince : âme servie au même moment qu'avant")
	var seen: Dictionary = await _watch(counter, v, 0.4)
	_check(seen["stopped"], "pince : le tapis s'arrête un court instant")
	_check(seen["closed_low"], "pince : fermée sur l'objet, en bas")
	_check(seen["carried"], "pince : l'objet est dans la pince, plus sur le tapis")
	await _wait(0.5)
	_check(_flights() == 0, "pince : l'objet a fini son envol")
	_check(not bool(counter.get("_arm_closed")) and counter._arm_drop < 0.05, "pince : relevée et rouverte")
	_check(float(counter.get("_arm_hold_t")) <= 0.0, "pince : le tapis peut repartir")

	# 3. Raté : la pince se referme dans le vide, l'objet poursuit sa route
	v = _fresh_soul(counter)
	served = Game.souls_served
	counter.call("_arm_miss", v, _center_x(counter, v), false)
	seen = await _watch(counter, v, 0.3)
	_check(seen["closed_low"], "raté : la pince se referme dans le vide")
	_check(v.visible and not seen["lifted"], "raté : l'objet reste sur le tapis")
	await _wait(0.45)
	_check(not bool(counter.get("_arm_closed")) and counter._arm_drop < 0.05, "raté : la pince se relève")
	_check(Game.souls_served == served and counter.state == Counter.State.WAITING, "raté : âme non servie, elle attend toujours")

	# 4. Raté : l'objet glisse de la pince et retombe sur le tapis
	v = _fresh_soul(counter)
	served = Game.souls_served
	counter._belt_v = 200.0
	counter.call("_arm_miss", v, _center_x(counter, v), true)
	seen = await _watch(counter, v, 0.25)
	_check(seen["stopped"], "glisse : le tapis s'arrête")
	_check(seen["carried"], "glisse : l'objet est soulevé par la pince")
	await _wait(0.65)
	_check(v.visible and _flights() == 0, "glisse : l'objet est retombé sur le tapis")
	_check(Game.souls_served == served and counter.state == Counter.State.WAITING, "glisse : âme non servie, objet toujours attendu")

	# 5. Mouvements réduits : envol direct
	Access.reduced_motion = true
	v = _fresh_soul(counter)
	counter._on_item_pressed(v)
	_check(not v.visible, "mouvements réduits : l'objet quitte le tapis")
	await _wait(0.25)
	_check(_flights() == 0, "mouvements réduits : envol court")
	Access.reduced_motion = false

	print("PROBLÈMES: ", problems)
	# on laisse l'âme servie finir de partir : quitter pendant son départ (tweens de _leave) fuit à la sortie, comme dans la base
	await _wait(4.0)
	get_tree().quit()
