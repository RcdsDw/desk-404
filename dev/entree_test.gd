extends Node
## D'où vient l'âme (prototype `Counter.entry_style`, headless) : éteint par défaut ; quel que soit le style, l'âme met le
## même temps à entrer (0,9 × délai d'âme) et finit à sa place, à sa taille, opaque ; chaque style part d'où il doit
## (carreau de la fenêtre, sous le plateau du guichet, mur du fond) ; la trace s'efface et disparaît ; en mouvements
## réduits, rien ne change par rapport à aujourd'hui ; une entrée interrompue (prestige) repart proprement.
## Lancer : godot --headless --path . res://dev/entree_test.tscn

const NAMES := ["bord gauche", "fenêtre", "guichet", "mur du fond"]

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _await_state(counter: Counter, st: Counter.State, max_s: float = 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		if counter.state == st:
			return true
		await get_tree().process_frame
	return false


## Sert l'âme au guichet (le bon objet), sans casse.
func _serve_current(counter: Counter) -> void:
	counter._give_clue(1)
	for i in counter._belt_n:
		var v: ItemView = counter.belt_items[i]
		if v.item_id == counter.target_item:
			counter.is_broken = false
			counter._on_item_pressed(v)
			return


func _traces(counter: Counter) -> int:
	var n := 0
	for c in counter.get_children():
		if "EntryTrace" in String(c.name) and not c.is_queued_for_deletion():
			n += 1
	return n


func _at_rest(counter: Counter) -> bool:
	var s := float(DecorData.SOUL_SCALE.get(counter.spirit.character_id, 1.0))
	return counter.spirit.position.distance_to(Counter.SPIRIT_REST) < 0.5 and absf(counter.spirit.scale.x - s) < 0.002 \
		and absf(counter.spirit.scale.y - s) < 0.002 and counter.spirit.modulate.a > 0.999


func _new_main() -> Node:
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 0, 0, 0], "souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Access.reduced_motion = false
	_check("éteint par défaut (l'arrivée d'aujourd'hui)", Counter.entry_style == Counter.Entry.LEFT)

	# 1) chaque style : point de départ, durée, arrivée
	var times: Array[float] = []
	for style in 4:
		Counter.entry_style = style
		var main := _new_main()
		var counter: Counter = main._counter
		var d := maxf(Game.spawn_delay_mult(), 0.2)
		var tag := String(NAMES[style])
		_check(tag + " : une âme au guichet", await _await_state(counter, Counter.State.WAITING))
		_check(tag + " : la première est à sa place", _at_rest(counter))
		_serve_current(counter)
		_check(tag + " : servie, la suivante entre", await _await_state(counter, Counter.State.ENTERING))
		var sp := counter.spirit
		var s := float(DecorData.SOUL_SCALE.get(sp.character_id, 1.0))
		match style:
			Counter.Entry.LEFT:
				_check(tag + " : elle part du bord gauche, hors de l'écran", sp.position.x <= -299.0 and _traces(counter) == 0,
					str(sp.position))
			Counter.Entry.WINDOW:
				var c := sp.position + SpiritView.FEET - Vector2(0.0, Counter.ENTRY_BODY * sp.scale.y)
				_check(tag + " : elle part du carreau, toute petite et transparente", DecorData.GLASS.has_point(c)
					and absf(sp.scale.x - Counter.ENTRY_SMALL * s) < 0.02 and sp.modulate.a < 0.2, "%s %s" % [c, sp.scale])
				_check(tag + " : une trace sur la vitre", _traces(counter) == 1)
			Counter.Entry.COUNTER:
				# le haut de sa tête (mesuré sur son dessin, à son échelle) part sous le plateau, et pas plus bas qu'il ne faut
				var info: Dictionary = SpiritRoster.SOULS[sp.character_id]
				var tall := ((info["anchor"] as Vector2).y - (info["head"] as Vector2).y
					+ maxf(0.0, float(info["lift"]) - SpiritView.BASE_LIFT)) * s
				var depth := counter._entry_depth(s)
				var head0 := Counter.SPIRIT_REST.y + depth + SpiritView.FEET.y - tall
				_check(tag + " : sa tête part juste sous le plateau, cachée par le guichet", head0 >= DecorData.CUT + 10.0
					and head0 <= DecorData.CUT + 30.0, "tête à y %.0f, plateau à y %.0f" % [head0, DecorData.CUT])
				_check(tag + " : elle est encore en bas, à l'aplomb de sa place, sans trace", sp.position.y > Counter.SPIRIT_REST.y
					+ 0.5 * depth and absf(sp.position.x - Counter.SPIRIT_REST.x) < 0.5 and _traces(counter) == 0, str(sp.position))
			Counter.Entry.WALL:
				_check(tag + " : elle part du mur, transparente", sp.modulate.a < 0.2
					and sp.position.distance_to(Counter.SPIRIT_REST) < 40.0, str(sp.position))
				_check(tag + " : une trace sur le papier peint", _traces(counter) == 1)
		_check(tag + " : elle arrive", await _await_state(counter, Counter.State.WAITING))
		# la durée de l'entrée, lue sur l'horloge du tween lui-même (l'horloge murale varie avec le coût de l'image où l'âme
		# est installée, que le premier pas du tween rattrape) : 0,9 × délai, à une image près
		var took := counter._tween.get_total_elapsed_time()
		times.append(took)
		_check(tag + " : en 0,9 × délai d'âme", took >= 0.9 * d - 0.001 and took < 0.9 * d + 0.1, "%.3f s pour %.2f s" % [took, 0.9 * d])
		_check(tag + " : à sa place, à sa taille, opaque", _at_rest(counter), "%s %s %.2f" % [sp.position, sp.scale, sp.modulate.a])
		await _wait(1.6)
		_check(tag + " : plus aucune trace", _traces(counter) == 0)
		main.queue_free()
		await _wait(0.2)
	var spread := 0.0
	for t in times:
		spread = maxf(spread, absf(t - times[0]))
	_check("le rythme ne change pas d'un style à l'autre", spread < 0.1, str(times))

	# 2) mouvements réduits : comme aujourd'hui, l'âme est posée à sa place, sans trace
	Access.reduced_motion = true
	for style in 4:
		Counter.entry_style = style
		var main := _new_main()
		var counter: Counter = main._counter
		var tag := "mouvements réduits, " + String(NAMES[style])
		_check(tag + " : une âme au guichet", await _await_state(counter, Counter.State.WAITING))
		_serve_current(counter)
		_check(tag + " : la suivante entre", await _await_state(counter, Counter.State.ENTERING))
		_check(tag + " : aucune trace", _traces(counter) == 0)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(tag + " : posée à sa place aussitôt", _at_rest(counter) and counter.state != Counter.State.ENTERING,
			"%s %s" % [counter.spirit.position, counter.spirit.scale])
		main.queue_free()
		await _wait(0.2)
	Access.reduced_motion = false

	# 3) une entrée interrompue (prestige, cycle cosmique : une autre âme est tirée) repart proprement
	for style in [Counter.Entry.WINDOW, Counter.Entry.COUNTER, Counter.Entry.WALL]:
		Counter.entry_style = style
		var main := _new_main()
		var counter: Counter = main._counter
		var tag := "entrée interrompue, " + String(NAMES[style])
		await _await_state(counter, Counter.State.WAITING)
		_serve_current(counter)
		await _await_state(counter, Counter.State.ENTERING)
		await _wait(0.3)
		counter._spawn()
		_check(tag + " : elle arrive quand même", await _await_state(counter, Counter.State.WAITING))
		_check(tag + " : à sa place, à sa taille, opaque", _at_rest(counter))
		main.queue_free()
		await _wait(0.2)

	Counter.entry_style = Counter.Entry.LEFT
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
