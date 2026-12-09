extends Node
## Le chat noir de l'horloge (headless) : il est à part dans le décor (ClockCat), ses images de toilette existent et ont
## le cadre du chat endormi ; taper « chat » (Background.cat_groom) lui fait ouvrir les yeux, lécher sa patte (trois
## coups de langue) et se rendormir ; mouvements réduits : yeux ouverts puis refermés, rien d'autre ; la caresse marche.
## Lancer : godot --headless --path . res://dev/chat_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _names(layers: Array) -> String:
	var out: PackedStringArray = []
	for l: Array in layers:
		out.append("%s %.2f" % [l[0], l[1]])
	return ", ".join(out)


## Part visible de chaque image, du dessus vers le dessous, le chat endormi (« chat ») en dernier.
func _visible(layers: Array) -> Dictionary:
	var out := {}
	var left := 1.0
	for i in range(layers.size() - 1, -1, -1):
		var a: float = layers[i][1]
		out[String(layers[i][0])] = float(out.get(String(layers[i][0]), 0.0)) + a * left
		left *= 1.0 - a
	out["chat"] = left
	return out


func _ready() -> void:
	var bg := Background.new()
	add_child(bg)
	await get_tree().process_frame
	var cats := 0
	for c in bg.get_children():
		if c is ClockCat:
			cats += 1
			_check("le chat ne prend pas la souris", (c as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_check("un seul chat dans le décor", cats == 1, str(cats))
	var size0 := Background.tex("chat").get_size()
	for n in ["chat_yeux", "chat_patte", "chat_langue"]:
		var t := Background.tex(n)
		_check("image %s : même cadre que le chat endormi" % n, t != null and t.get_size() == size0, str(t.get_size() if t != null else Vector2.ZERO))
	# toilette : la frise
	var lick_mid := ClockCat.LICK_START + 0.3
	_check("au repos : rien par-dessus", ClockCat.groom_layers(-1.0, false).is_empty())
	_check("0,6 s : yeux grands ouverts", _names(ClockCat.groom_layers(0.6, false)) == "chat_yeux 1.00", _names(ClockCat.groom_layers(0.6, false)))
	_check("coup de langue : langue sur la patte", _names(ClockCat.groom_layers(lick_mid, false)) == "chat_patte 1.00, chat_langue 1.00", _names(ClockCat.groom_layers(lick_mid, false)))
	var licks := 0
	var was := false
	var s := 0.0
	while s < ClockCat.GROOM_TIME:
		var on := ClockCat.lick_k(s) > 0.5
		if on and not was:
			licks += 1
		was = on
		s += 1.0 / 60.0
	_check("deux ou trois coups de langue", licks >= 2 and licks <= 3, str(licks))
	_check("il se rendort : plus rien à la fin", ClockCat.groom_layers(ClockCat.GROOM_TIME, false).is_empty())
	var fade := ClockCat.groom_layers(ClockCat.GROOM_TIME - 0.6, false)
	_check("il se rendort en douceur (yeux qui se ferment)", fade.size() == 1 and float(fade[0][1]) > 0.05 and float(fade[0][1]) < 0.95, _names(fade))
	# continuité : d'une trame à l'autre (60 i/s), ce qui se VOIT ne saute pas (une image posée sous une autre déjà
	# pleine est cachée : on compte la part visible de chacune, du dessus vers le dessous, le chat endormi en dernier)
	var jump := 0.0
	var prev := {}
	s = 0.0
	while s <= ClockCat.GROOM_TIME + 0.1:
		var cur := _visible(ClockCat.groom_layers(s, false))
		if not prev.is_empty():
			for k in ["chat", "chat_yeux", "chat_patte", "chat_langue"]:
				jump = maxf(jump, absf(float(cur.get(k, 0.0)) - float(prev.get(k, 0.0))))
		prev = cur
		s += 1.0 / 60.0
	_check("fondus sans saut d'une trame à l'autre", jump < 0.35, "%.2f" % jump)
	# mouvements réduits : yeux ouverts, puis refermés ; ni patte ni langue
	var calm_ok := true
	s = 0.0
	while s < ClockCat.CALM_TIME + 0.2:
		for l: Array in ClockCat.groom_layers(s, true):
			if String(l[0]) != "chat_yeux":
				calm_ok = false
		s += 0.05
	_check("mouvements réduits : seulement les yeux", calm_ok and _names(ClockCat.groom_layers(1.0, true)) == "chat_yeux 1.00")
	# taper « chat » : le point d'entrée commun (l'horloge du chat est celle du système : on la recule à la main)
	Background.cat_groom()
	_check("cat_groom : la toilette commence", ClockCat.grooming())
	ClockCat._groom_t0 -= ClockCat.GROOM_TIME + 0.1
	_check("après la toilette, il dort", not ClockCat.grooming())
	Access.reduced_motion = true
	Background.cat_groom()
	ClockCat._groom_t0 -= ClockCat.CALM_TIME + 0.1
	_check("mouvements réduits : la toilette calme est plus courte", not ClockCat.grooming())
	Background.pet()
	_check("mouvements réduits : la caresse ne le fait pas bouger", Background.pet_k() == 0.0)
	Access.reduced_motion = false
	Background.pet()
	ClockCat._pet_t0 -= 0.4
	_check("caresse : il se tasse et ronronne", Background.pet_k() > 0.1, "%.2f" % Background.pet_k())
	# quelques trames avec le chat qui bouge : aucune erreur au dessin ; ce que coûte un dessin du chat (PERF : il est
	# redessiné à chaque trame, seul : quelques images, jamais le reste du décor)
	Background.cat_groom()
	ClockCat._groom_t0 -= ClockCat.LICK_START + 0.3
	for i in 10:
		await get_tree().process_frame
	var cat: ClockCat = null
	for c in bg.get_children():
		if c is ClockCat:
			cat = c
	var total := 0
	for i in 200:
		var t0 := Time.get_ticks_usec()
		cat.notification(CanvasItem.NOTIFICATION_DRAW)
		total += Time.get_ticks_usec() - t0
	var us := float(total) / 200.0
	_check("dessin du chat à sa toilette : moins de 150 µs", us < 150.0, "%.1f µs / _draw" % us)
	# plus de sautillement : il est redessiné à chaque trame (la respiration, les « z » et la caresse ne vont plus par
	# à-coups de 10 à 20 images par seconde) ; mouvements réduits : quelques redessins par seconde seulement
	var draws := [0]
	cat.draw.connect(func() -> void: draws[0] += 1)
	for i in 30:
		await get_tree().process_frame
	_check("redessiné à chaque trame", draws[0] >= 28, "%d dessins en 30 trames" % draws[0])
	ClockCat._groom_t0 = -100.0
	Access.reduced_motion = true
	draws[0] = 0
	for i in 30:
		await get_tree().process_frame
	_check("mouvements réduits : presque jamais redessiné", draws[0] <= 6, "%d dessins en 30 trames" % draws[0])
	Access.reduced_motion = false
	print("PROBLÈMES : %d" % _fails)
	get_tree().quit()
