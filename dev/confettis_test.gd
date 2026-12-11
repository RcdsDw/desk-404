extends Node
## Les confettis d'une curiosité trouvée (Confettis, lancés par EasterEggs.trigger) : une première trouvaille en lance
## une gerbe au point trouvé (un seul nœud, quelques dizaines de confettis, derrière la bulle), avec son petit son ; la
## gerbe reste près du point, ne dure pas plus d'une seconde et demie et ne laisse rien derrière elle ; une curiosité
## déjà trouvée n'en relance pas ; mouvement réduit : quelques confettis posés, immobiles, redessinés seulement pendant
## leur effacement. Les couleurs sont celles du jeu, adoucies. Sauvegarde et réglages isolés.

var _problems := 0


func _check(name: String, cond: bool, detail: String = "") -> void:
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_problems += 1


func _confettis(eggs: EasterEggs) -> Array[Confettis]:
	var out: Array[Confettis] = []
	for c: Node in eggs.fx.get_children():
		if c is Confettis and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _ready() -> void:
	SaveManager.save_path = "user://test_confettis_save.json"
	Audio.settings_path = "user://test_confettis_settings.cfg"
	SaveManager.set_process(false)
	Game.from_dict({})
	var motion0 := Access.reduced_motion
	Access.reduced_motion = false
	var eggs := EasterEggs.new()
	add_child(eggs)
	add_child(eggs.fx)
	await get_tree().process_frame

	# 1) une première trouvaille : une gerbe au point trouvé, avec son son
	var at := Vector2(257.0, 189.0)
	var snd0 := int(Audio.sfx_count.get("confettis", 0))
	eggs.trigger("clock", at)
	var list := _confettis(eggs)
	_check("première trouvaille : une gerbe, un seul nœud", list.size() == 1)
	if list.size() != 1:
		_finish(motion0)
		return
	var c: Confettis = list[0]
	_check("quelques dizaines de confettis (%d)" % c.count(), c.count() >= 24 and c.count() <= 60)
	_check("au point trouvé, derrière la bulle", c.position == at and c.show_behind_parent and c.get_child_count() == 0)
	_check("son petit son (« confettis »)", int(Audio.sfx_count.get("confettis", 0)) == snd0 + 1)
	_check("plus d'étincelles en plus des confettis", eggs._particles.is_empty())
	var draws := [0]
	c.draw.connect(func() -> void: draws[0] += 1)

	# 2) ils volent, sans s'éloigner : la gerbe reste autour du point
	var f0 := Engine.get_process_frames()
	await get_tree().create_timer(0.5).timeout
	print("(%d images en 0,5 s)" % (Engine.get_process_frames() - f0))
	var moved := 0
	var far := 0.0
	for i in c.count():
		var p := c.piece_pos(i)
		far = maxf(far, p.length())
		if p.length() > 4.0:
			moved += 1
	_check("ils s'envolent (%d sur %d ont bougé)" % [moved, c.count()], moved >= c.count() * 0.8)
	_check("la gerbe reste près du point (au plus %.0f px)" % far, far < 170.0)
	_check("redessinée pendant qu'elle vole (%d dessins)" % draws[0], draws[0] >= 3)

	# 3) visible avec la bulle seulement : un écran ouvert cache la couche, et la gerbe avec
	eggs.fx.visible = false
	_check("un écran ouvert cache aussi la gerbe", not c.is_visible_in_tree())
	eggs.fx.visible = true

	# 4) au bout d'une seconde et demie, plus rien
	await get_tree().create_timer(1.2).timeout
	_check("après 1,7 s, la gerbe s'est libérée", not is_instance_valid(c) and _confettis(eggs).is_empty())

	# 5) une curiosité déjà trouvée ne relance pas de gerbe (la bulle répond quand même)
	snd0 = int(Audio.sfx_count.get("confettis", 0))
	await get_tree().create_timer(0.45).timeout
	eggs.trigger("clock", at)
	_check("déjà trouvée : pas de nouvelle gerbe, pas de son", _confettis(eggs).is_empty()
		and int(Audio.sfx_count.get("confettis", 0)) == snd0 and eggs._bubble_t > 0.0)

	# 6) près du haut de l'écran (compteur d'Éclats), la gerbe monte moins : elle reste à l'écran
	eggs.trigger("ee_counter", Vector2(182.0, 59.0))
	list = _confettis(eggs)
	var top := INF
	if list.size() == 1:
		for k in 30:
			await get_tree().process_frame
			for i in list[0].count():
				top = minf(top, 59.0 + list[0].piece_pos(i).y)
	_check("près du haut : la gerbe reste dans l'écran (plus haut confetti à y %.0f)" % top, list.size() == 1 and top > -12.0)
	await get_tree().create_timer(1.6).timeout

	# 7) le code Konami : les petits fantômes ET la gerbe, la première fois
	eggs._keys.clear()
	for k: int in EasterEggs.KONAMI:
		var ev := InputEventKey.new()
		ev.keycode = k as Key
		ev.pressed = true
		eggs._unhandled_key_input(ev)
	_check("Konami : les fantômes partent toujours, la gerbe en plus", not eggs._particles.is_empty() and _confettis(eggs).size() == 1)
	await get_tree().create_timer(1.6).timeout

	# 8) mouvement réduit : quelques confettis posés, immobiles, effacés ensuite
	Access.reduced_motion = true
	eggs.trigger("window", Vector2(99.0, 187.0))
	list = _confettis(eggs)
	_check("mouvement réduit : une poignée de confettis posés", list.size() == 1 and list[0].still and list[0].count() <= 16)
	if list.size() == 1:
		var s: Confettis = list[0]
		var p0: Array[Vector2] = []
		for i in s.count():
			p0.append(s.piece_pos(i))
		var sd := [0]
		s.draw.connect(func() -> void: sd[0] += 1)
		await get_tree().create_timer(0.7).timeout
		var still := true
		for i in s.count():
			still = still and s.piece_pos(i) == p0[i]
		_check("mouvement réduit : rien ne bouge", still)
		_check("mouvement réduit : pas redessinés tant qu'ils restent posés (%d dessins)" % sd[0], sd[0] <= 1)
		await get_tree().create_timer(0.9).timeout
		_check("mouvement réduit : effacés et libérés ensuite", not is_instance_valid(s) and _confettis(eggs).is_empty())
	Access.reduced_motion = false

	# 9) des couleurs du jeu, adoucies (pastel) : plus claires et moins saturées que l'original, aucun rouge vif
	var soft := true
	var bases := [Sketch.GOLD, Sketch.SAGE, Sketch.DUST_BLUE, Sketch.TEAL, Sketch.ACCENT, Sketch.STAMP]
	var pal := Confettis.palette()
	for i in pal.size():
		var b: Color = bases[i]
		soft = soft and pal[i].v >= b.v and pal[i].s < b.s and pal[i].s <= 0.42
	_check("palette pastel : les couleurs du jeu mêlées à la crème (%d)" % pal.size(), soft and pal.size() == bases.size())
	_finish(motion0)


func _finish(motion0: bool) -> void:
	Access.reduced_motion = motion0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Audio.settings_path))
	print("PROBLÈMES: %d" % _problems)
	get_tree().quit(0 if _problems == 0 else 1)
