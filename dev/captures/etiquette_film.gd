extends Node
## Film (hors suite) : l'étiquette kraft pendue sous l'objet que la pince emporte, ou qu'on donne à la main (HangingTag,
## essai du 12 déc. 2026). À lancer sous écran virtuel (`xrun.sh`), avec `--fixed-fps 30` ; sauvegarde isolée.
## Arguments après « -- » (clé=valeur) :
##   out=dossier (images NNN.png), cas=prise|glisse|vide|main, id=objet, phase=0.3 (jour) | 0.72 (nuit),
##   x=abscisse du milieu de l'objet au départ (défaut : entrée de la zone de saisie), images=N (défaut 40), avant=N
##   (images avant le geste, défaut 4), pendue=0 (l'essai éteint : l'étiquette disparaît, comme avant), rm=1 (mouvements
##   réduits), moteur=0..4 (défaut 2), debug=1 (les copies de l'objet visibles, toutes les trois images).

var args := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	SaveManager.save_path = "user://test_save.json"
	Access.path = "user://test_display.cfg"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)
	Game.souls_served = 30
	Game.equipment = {"moteur_vitesse": int(args.get("moteur", "2")), "bras": 8, "etiqueteuse": 1}
	Game.invalidate()
	HangingTag.enabled = String(args.get("pendue", "1")) != "0"
	Access.reduced_motion = args.has("rm")
	Background.forced_phase = float(args.get("phase", "0.3"))
	Background.phase = Background.forced_phase
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(1.5).timeout
	var counter: Counter = m._counter
	Game.levels[Game.F_WORKSHOP] = 0
	Game.invalidate()
	counter._apply_labels()
	var out := String(args.get("out", "/tmp/etiq"))
	DirAccess.make_dir_recursive_absolute(out)
	var cas := String(args.get("cas", "prise"))
	var id := int(args.get("id", "39"))
	# la poire tenue : le tapis roule
	if cas != "main":
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().create_timer(1.0).timeout
	var x_mid := float(args.get("x", str(Counter.ZONE_X + Counter.ZONE_HALF - 1.0)))
	var v := _fresh_soul(counter, x_mid, id)
	counter._arm_tried = true   # la pince automatique ne part pas d'elle-même pendant les images d'avant le geste
	var before := int(args.get("avant", "4"))
	var frames := int(args.get("images", "40"))
	var n := 0
	for i in before:
		await RenderingServer.frame_post_draw
		_save(out, n)
		n += 1
	counter._arm_tried = true
	match cas:
		"prise":
			counter._arm_grab(v)
		"glisse":
			counter._arm_miss(v, true)
		"vide":
			counter._arm_miss(v, false)
		"main":
			counter._on_item_pressed(v)
	for i in frames:
		await RenderingServer.frame_post_draw
		_save(out, n)
		if args.has("debug") and i % 3 == 0:
			for node in get_tree().root.find_children("*", "ItemView", true, false):
				var iv := node as ItemView
				if iv.item_id == id and iv.is_visible_in_tree():
					print("image %d : %s parent=%s gpos=%s modulate=%s label=%s" % [n, iv.name, iv.get_parent().name, iv.global_position, iv.modulate, iv.show_label])
		n += 1
	print("film: ", out, " ", n, " images")
	get_tree().quit()


func _save(out: String, n: int) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [out, n])


## Une âme qui attend l'objet `id`, son milieu (point de prise) amené à l'abscisse `x_mid` du guichet (pince_test).
func _fresh_soul(counter: Counter, x_mid: float, id: int) -> ItemView:
	counter._spawn()
	counter.dossier_id = -1
	counter.is_broken = false
	counter.state = Counter.State.WAITING
	counter._tween.custom_step(60.0)
	counter.clue_level = 2
	counter.spirit.position = Counter.SPIRIT_REST
	var v: ItemView = null
	for i in counter._belt_n:
		if counter.belt_items[i].visible and counter.belt_items[i].item_id == counter.target_item:
			v = counter.belt_items[i]
	v.item_id = id
	counter.target_item = id
	var shift := counter.belt_clip.position.x + v.position.x + Counter.ItemFlight.grip_of(id).x - x_mid
	for j in counter._belt_n:
		counter._belt_x[j] = fposmod(counter._belt_x[j] - shift + Counter.ITEM_W, counter._belt_len) - Counter.ITEM_W
		counter.belt_items[j].position.x = counter._belt_x[j]
	return v
