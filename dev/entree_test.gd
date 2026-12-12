extends Node
## D'où vient l'âme (`Counter.entry_style`, headless) : par la porte de la salle d'attente par défaut ; quel que soit le
## style, l'âme met le même temps à entrer (0,9 × délai d'âme) et finit à sa place, à sa taille, opaque ; chaque style
## part d'où il doit (seuil de la porte, carreau de la fenêtre, sous le plateau du guichet, mur du fond) ; la trace
## s'efface et disparaît ; par la porte : elle s'ouvre avant que l'âme paraisse, reste ouverte pendant qu'elle passe le
## seuil, se referme une fois l'âme loin, et se cache (le battant n'est plus redessiné) ; la file avance d'une place ;
## l'âme servie s'en va vers la porte de sortie, à droite, en rapetissant (12 déc. 2026, SoulExit : sortie_test) ; en
## mouvements réduits, l'âme est posée à sa place (par la porte : en
## fondu, porte immobile) ; une entrée interrompue (prestige) repart proprement. Depuis le 11 déc. 2026 (§4), l'âme
## suivante n'entre qu'une fois que l'âme servie a fini de dire son dernier mot et s'en va ; le rythme ne change pas.
## Lancer : godot --headless --path . res://dev/entree_test.tscn

const NAMES := ["bord gauche", "fenêtre", "guichet", "mur du fond", "porte"]

var _fails: int = 0
## La plus longue image depuis la dernière remise à zéro : un tween finit à une image près, et une machine chargée fait
## des images longues (les durées lues sur l'horloge des tweens en tiennent compte).
var _worst_dt: float = 0.0


func _process(delta: float) -> void:
	_worst_dt = maxf(_worst_dt, delta)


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


## Par la porte, vue dès que l'âme suivante entre : son départ, la porte pendant son passage, la file, l'âme servie.
func _door_entry(counter: Counter, tag: String, s: float) -> void:
	var sp := counter.spirit
	var door := SoulDoor.current
	var feet := sp.position + SpiritView.FEET
	_check(tag + " : elle part du seuil de la porte, plus petite et transparente", DoorData.OPENING.has_point(feet)
		and absf(sp.scale.x - DoorData.ENTRY_SCALE * s) < 0.02 and sp.modulate.a < 0.2 and _traces(counter) == 0,
		"pieds %s, %s, %.2f" % [feet, sp.scale, sp.modulate.a])
	_check(tag + " : la porte s'est déjà ouverte (au service)", door != null and door.visible and door.ajar > 0.5,
		"%.2f" % (door.ajar if door != null else -1.0))
	var head_start := door._head
	var min_open := 1.0
	var stepped := -1.0          # avancée de la file quand l'âme a pris corps
	var close_x := -1.0          # pieds de l'âme quand la porte commence à se refermer
	var was_open := false
	var ghost_right := -INF
	var ghost_s0 := -1.0         # [sortie] sa taille au départ, la plus petite ensuite
	var ghost_s := INF
	var t := 0.0
	while t < 2.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var a := sp.modulate.a
		if a > 0.05 and a < 0.98:
			min_open = minf(min_open, door.ajar)
		if a >= 0.98 and stepped < 0.0:
			stepped = door._head - head_start
		if door.ajar >= 0.99:
			was_open = true
		elif was_open and close_x < 0.0:
			close_x = (sp.position + SpiritView.FEET).x
		var gh: SpiritView = counter._ghost
		if gh != null and is_instance_valid(gh):
			ghost_right = maxf(ghost_right, gh.position.x - Counter.SPIRIT_REST.x)
			if ghost_s0 < 0.0:
				ghost_s0 = gh.scale.x
			ghost_s = minf(ghost_s, gh.scale.x)
	_check(tag + " : grande ouverte pendant qu'elle passe le seuil", min_open >= 0.95, "%.2f" % min_open)
	_check(tag + " : l'ombre de tête de la file s'avance pendant qu'elle prend corps", stepped > 0.2, "%.2f" % stepped)
	_check(tag + " : la porte se referme une fois l'âme loin du seuil", close_x > 0.0
		and close_x < DoorData.OPENING.position.x - 40.0, "pieds à x %.0f" % close_x)
	_check(tag + " : l'âme servie s'en va vers la porte de sortie, à droite, en rapetissant", ghost_right > 400.0
		and ghost_s0 > 0.0 and ghost_s < 0.75 * ghost_s0, "%.1f vers la droite, taille %.2f → %.2f" % [ghost_right, ghost_s0, ghost_s])


func _new_main() -> Node:
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 0, 0, 0], "souls_served": 12, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	return main


## 4) Une âme servie (à la main, ou par la pince : `by_arm`), suivie jusqu'à ce que la suivante soit jouable : son dernier
## mot, la porte, la file, l'âme suivante. `want` : le moment où la suivante est jouable, depuis le service (s).
func _parting_case(tag: String, equip: Dictionary, tubes: int, by_arm: bool, want: float) -> void:
	Game.from_dict({"levels": [10, 5, 0, tubes, 0, 0, 0, 0], "souls_served": 120, "ee_lifetime": BigNum.from_float(50.0).to_save()})
	Game.equipment = equip.duplicate()
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	tag = "dernier mot, " + tag
	# relevé avant toute attente : au rythme maximal, la pince prend l'objet pendant que la porte se referme
	var grabs := Game.arm_grabs
	_check(tag + " : une âme au guichet", await _await_state(counter, Counter.State.WAITING))
	await _wait(1.6)   # la porte, ouverte pour la première âme, s'est refermée
	if by_arm:
		var t0 := Time.get_ticks_msec()
		while counter.state != Counter.State.LEAVING and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		_check(tag + " : la pince la sert", counter.state == Counter.State.LEAVING and Game.arm_grabs > grabs)
	else:
		_serve_current(counter)
	_worst_dt = 0.0
	var door := SoulDoor.current
	var line := counter._bubble_text
	var leave_tw: Tween = counter._tween
	var head0 := door._head_to
	var shown := false
	var typed_n := -1              # caractères du dernier mot écrits quand la suivante paraît
	var typed_then := false        # quand la suivante paraît sur le seuil : le dernier mot est écrit en entier…
	var item_then := false         # … l'âme servie a son objet dans les mains…
	var leaving_then := false      # … et elle s'en va
	var open_talking := false      # la porte grande ouverte pendant que l'âme servie parle encore
	var queue_moved := false       # la file a avancé pendant qu'elle parlait
	var t := 0.0
	while counter.state != Counter.State.WAITING and t < 5.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var talking := counter._bubble_text == line and not counter._bubble_typer.done
		if talking and door.visible and door.ajar >= 0.99:
			open_talking = true
			queue_moved = queue_moved or door._head_to != head0
		if not shown and counter.state == Counter.State.ENTERING and counter.spirit.modulate.a > 0.05:
			shown = true
			typed_n = counter._bubble_typer.shown
			typed_then = not talking
			item_then = counter._arm_land_t <= 0.02
			leaving_then = is_instance_valid(counter._ghost)
	_check(tag + " : la suivante paraît sur le seuil", shown)
	_check(tag + " : … une fois le dernier mot de l'âme servie écrit en entier", typed_then,
		"« %s » : %d car. sur %d" % [line, typed_n, line.length()])
	_check(tag + " : … l'âme servie a son objet dans les mains et s'en va", item_then and leaving_then,
		"objet %s, départ %s" % [item_then, leaving_then])
	_check(tag + " : pendant qu'elle parle, la porte est ouverte et l'ombre de tête attend dans la file",
		open_talking and not queue_moved, "porte ouverte %s, file avancée %s" % [open_talking, queue_moved])
	_check(tag + " : son dernier mot est écrit en entier quand la suivante est jouable", counter._bubble_text == line
		and counter._bubble_typer.done, "« %s »" % counter._bubble_text)
	var took := leave_tw.get_total_elapsed_time() + counter._tween.get_total_elapsed_time()
	_check(tag + " : le rythme ne change pas, jouable %.2f s après le service" % want, took >= want - 0.01
		and took < want + 0.05 + 2.0 * _worst_dt, "%.3f s (image la plus longue %.3f s)" % [took, _worst_dt])
	main.queue_free()
	await _wait(0.2)


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Access.reduced_motion = false
	_check("par la porte de la salle d'attente, par défaut", Counter.entry_style == Counter.Entry.DOOR)

	# 1) chaque style : point de départ, durée, arrivée
	var times: Array[float] = []
	for style in 5:
		Counter.entry_style = style
		var main := _new_main()
		var counter: Counter = main._counter
		var d := maxf(Game.spawn_delay_mult(), 0.2)
		var tag := String(NAMES[style])
		_check(tag + " : une âme au guichet", await _await_state(counter, Counter.State.WAITING))
		_check(tag + " : la première est à sa place", _at_rest(counter))
		var door := SoulDoor.current
		var queue0 := door._head_to if door != null else 0.0
		if style == Counter.Entry.DOOR:
			await _wait(1.6)   # la porte, ouverte pour la première âme, s'est refermée
			queue0 = door._head_to
			_check(tag + " : porte fermée, cachée, avant le service", not door.visible and door.ajar == 0.0)
		_serve_current(counter)
		_worst_dt = 0.0
		var leave_tw: Tween = counter._tween   # l'âme servie s'attarde, puis la suivante entre (tween d'après)
		_check(tag + " : servie, la suivante entre", await _await_state(counter, Counter.State.ENTERING))
		var sp := counter.spirit
		var s := float(DecorData.SOUL_SCALE.get(sp.character_id, 1.0))
		match style:
			Counter.Entry.DOOR:
				await _door_entry(counter, tag, s)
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
		# du service à l'âme suivante jouable, lu sur l'horloge des tweens eux-mêmes (l'horloge murale varie avec le coût de
		# l'image où l'âme est installée, que le premier pas du tween rattrape) : l'âme servie s'attarde (et finit de parler),
		# puis la suivante entre ; 1,2 × délai en tout, à une image près par tween
		var took := leave_tw.get_total_elapsed_time() + counter._tween.get_total_elapsed_time()
		times.append(took)
		_check(tag + " : jouable 1,2 × délai après le service", took >= 1.2 * d - 0.001
			and took < 1.2 * d + 0.05 + 2.0 * _worst_dt, "%.3f s pour %.2f s (image la plus longue %.3f s)" % [took, 1.2 * d, _worst_dt])
		_check(tag + " : à sa place, à sa taille, opaque", _at_rest(counter), "%s %s %.2f" % [sp.position, sp.scale, sp.modulate.a])
		await _wait(1.6)
		_check(tag + " : plus aucune trace", _traces(counter) == 0)
		if style == Counter.Entry.DOOR:
			_check(tag + " : la porte s'est refermée et cachée", not door.visible and door.ajar == 0.0, "ouverte à %.2f" % door.ajar)
			_check(tag + " : la file a avancé d'une place", is_equal_approx(fposmod(door._head_to - queue0, 6.0), 1.0),
				"%.2f → %.2f" % [queue0, door._head_to])
			var draws := [0]
			door._leaf.draw.connect(func() -> void: draws[0] += 1)
			await _wait(0.5)
			_check(tag + " : fermée, plus rien n'est redessiné", draws[0] == 0, "%d dessins" % draws[0])
		main.queue_free()
		await _wait(0.2)
	var spread := 0.0
	for t in times:
		spread = maxf(spread, absf(t - times[0]))
	_check("le rythme ne change pas d'un style à l'autre", spread < 0.1, str(times))

	# 2) mouvements réduits : l'âme est posée à sa place, sans trace ; par la porte, elle y paraît en fondu et la porte
	# ne bouge pas
	Access.reduced_motion = true
	for style in 5:
		Counter.entry_style = style
		var main := _new_main()
		var counter: Counter = main._counter
		var tag := "mouvements réduits, " + String(NAMES[style])
		_check(tag + " : une âme au guichet", await _await_state(counter, Counter.State.WAITING))
		_serve_current(counter)
		_worst_dt = 0.0
		var leave_tw: Tween = counter._tween
		var said := counter._bubble_text
		_check(tag + " : la suivante entre", await _await_state(counter, Counter.State.ENTERING))
		_check(tag + " : elle ne paraît qu'une fois le dernier mot de l'âme servie écrit", counter._bubble_text != said
			or counter._bubble_typer.done, "« %s » : %d car. sur %d" % [said, counter._bubble_typer.shown, said.length()])
		var d := maxf(Game.spawn_delay_mult(), 0.2)
		var went := leave_tw.get_total_elapsed_time()
		_check(tag + " : à l'heure, 0,3 × délai après le service, comme avant", went < 0.3 * d + 0.05 + _worst_dt,
			"%.3f s (image la plus longue %.3f s)" % [went, _worst_dt])
		_check(tag + " : aucune trace", _traces(counter) == 0)
		await get_tree().process_frame
		await get_tree().process_frame
		var sp := counter.spirit
		if style == Counter.Entry.DOOR:
			var s := float(DecorData.SOUL_SCALE.get(sp.character_id, 1.0))
			var door := SoulDoor.current
			_check(tag + " : posée à sa place aussitôt, jouable, elle paraît en fondu", sp.position.distance_to(Counter.SPIRIT_REST) < 0.5
				and absf(sp.scale.x - s) < 0.002 and counter.state != Counter.State.ENTERING and sp.modulate.a < 0.9,
				"%s %s %.2f" % [sp.position, sp.scale, sp.modulate.a])
			var moved := false
			var t := 0.0
			while t < 0.6:
				await get_tree().process_frame
				t += get_process_delta_time()
				moved = moved or door.visible or door.ajar != 0.0
			_check(tag + " : la porte n'a pas bougé", not moved)
			_check(tag + " : opaque, à sa place", _at_rest(counter), "%.2f" % sp.modulate.a)
		else:
			_check(tag + " : posée à sa place aussitôt", _at_rest(counter) and counter.state != Counter.State.ENTERING,
				"%s %s" % [sp.position, sp.scale])
		main.queue_free()
		await _wait(0.2)
	Access.reduced_motion = false

	# 3) une entrée interrompue (prestige, cycle cosmique : une autre âme est tirée) repart proprement
	for style in [Counter.Entry.WINDOW, Counter.Entry.COUNTER, Counter.Entry.WALL, Counter.Entry.DOOR]:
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
		if style == Counter.Entry.DOOR:
			await _wait(1.6)
			_check(tag + " : la porte s'est refermée", not SoulDoor.current.visible and SoulDoor.current.ajar == 0.0)
		main.queue_free()
		await _wait(0.2)

	# 4) l'âme suivante n'entre qu'une fois que l'âme servie a fini de parler et s'en va (question de l'utilisateur sur
	# la capture « ouverte, de nuit », 11 déc. 2026) : elle attend derrière la porte, son ombre dans la file ; le rythme
	# ne change pas (jouable 1,2 × délai après le service : 1,2 s au début, 1,2 × 0,5 × 0,94⁴ = 0,469 s au plus vite)
	Counter.entry_style = Counter.Entry.DOOR
	await _parting_case("début de partie, à la main", {}, 0, false, 1.2)
	await _parting_case("rythme maximal, à la main", {"cafetiere": 4}, 1, false, 0.469)
	await _parting_case("rythme maximal, guichet automatique", {"cafetiere": 4, "moteur_vitesse": 4, "moteur_auto": 5,
		"oreille": 2, "bras": 8}, 1, true, 0.469)

	Counter.entry_style = Counter.Entry.DOOR
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
