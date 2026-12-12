extends Node
## Le chat noir (headless) : il est à part dans le décor (ClockCat), ses images de toilette existent et ont le cadre du
## chat endormi ; taper « chat » (Background.cat_groom) lui fait ouvrir les yeux, lécher sa patte (trois coups de langue)
## et se rendormir ; mouvements réduits : yeux ouverts puis refermés, rien d'autre ; la caresse marche.
## [decor] 12 déc. 2026 : il dort sur le guichet (enfant de Counter), plus sur l'horloge : sous la lampe, jamais sous la
## fiche d'âme, ni devant le visage d'une âme ou sa jauge, ni sur ce qui se joue au guichet, ni chez l'agent papiers.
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
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	SaveManager.set_process(false)
	var bg := Background.new()
	add_child(bg)
	var counter := Counter.new()
	counter.size = Vector2(880.0, 720.0)
	add_child(counter)
	await get_tree().process_frame
	var cats := 0
	for c in bg.get_children():
		if c is ClockCat:
			cats += 1
	_check("plus de chat au mur (l'horloge arrive en cours de partie, seule)", cats == 0, str(cats))
	for c in counter.get_children():
		if c is ClockCat:
			cats += 1
			_check("le chat ne prend pas la souris", (c as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE)
			_check("il est dessiné devant le guichet, sous la flaque de la lampe", c.get_index() > counter._static_layer.get_index()
					and c.get_index() < counter._decor_layer.get_index())
	_check("un seul chat, sur le guichet", cats == 1, str(cats))
	_place_checks()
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
	for c in counter.get_children():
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


## [decor] Sa place sur le guichet (12 déc. 2026) : couché sur le plateau, sous la lampe ; jamais sous la fiche d'âme ; ni
## devant l'âme (sa plus grande boîte s'arrête au-dessus du plateau) ni sur sa jauge de patience (au pixel dessiné : seules
## ses oreilles montent plus haut, à droite de la jauge) ; ses « z » montent à droite de la jauge ; rien de ce qui se joue
## au guichet (objet brisé, signes des mini-jeux, plaque, chemise du prochain dossier) ni du plateau de l'agent papiers
## (x ≥ 555 : tampon, encreur, reçus), halo compris.
func _place_checks() -> void:
	var cat: Rect2 = DecorData.HOTSPOTS["ghost_cat"]
	var img_r := Background.rect_of("chat")
	var piv := DecorData.CAT_PIVOT
	_check("couché sur le plateau du guichet, sous la lampe", piv.y > 389.0 and piv.y < 432.0 and absf(piv.x - DecorData.LAMP.x) < 120.0
			and cat.end.y < 448.0, "%s, %s" % [piv, cat])
	_check("jamais sous la fiche d'âme", not img_r.intersects(Rect2(16.0, 232.0, 334.0, 218.0)), "%s" % img_r)
	_check("ni devant l'âme (sa plus grande boîte)", not cat.intersects(Rect2(309.0, 95.0, 260.0, 280.0)), "%s" % cat)
	var gauge := Rect2(387.0, 374.0, 104.0, 13.0)
	var top := _drawn_top(img_r, gauge.position.x, gauge.end.x)
	_check("son dos passe sous la jauge de patience de l'âme", top >= gauge.end.y, "haut y = %.1f" % top)
	var z_ok := true
	for z: Vector3 in DecorData.Z_SPOTS:
		z_ok = z_ok and z.x > gauge.end.x and z.y < cat.end.y
	_check("ses « z » montent de sa tête, à droite de la jauge", z_ok, "%s" % [DecorData.Z_SPOTS])
	var keep := {
		"l'objet brisé": Rect2(DeskBrokenItem.SPOT - Vector2(28.0, 48.0), Vector2(56.0, 60.0)),
		"le signe de la fiche": MinigameSigns.rect_of("fiche"), "le signe des formulaires": MinigameSigns.rect_of("formulaires"),
		"la plaque": Rect2(340.0, 484.0, 200.0, 42.0), "la chemise du prochain dossier": DossierFolder.HIT,
	}
	var hit := ""
	for k: String in keep:
		if cat.intersects(keep[k]):
			hit += " " + k
	_check("il ne cache rien de ce qui se joue au guichet", hit == "", hit)
	_check("ni le plateau de l'agent papiers (x ≥ 555), halo compris", img_r.end.x <= 555.0, "%s" % img_r)


## Le haut du dessin du chat (alpha ≥ 120) entre x0 et x1, en pixels du jeu (INF s'il n'y est pas).
func _drawn_top(r: Rect2, x0: float, x1: float) -> float:
	var img := Background.tex("chat").get_image()
	if img.is_compressed():
		img.decompress()
	var k := float(img.get_width()) / r.size.x
	var top := INF
	for x in range(int(maxf(x0, r.position.x)), int(minf(x1, r.end.x))):
		var ix := int((float(x) - r.position.x) * k)
		for iy in img.get_height():
			if img.get_pixel(ix, iy).a >= 120.0 / 255.0:
				top = minf(top, r.position.y + iy / k)
				break
	return top
