extends Node
## Vérifie que tous les sons se chargent et que l'API Audio tient (outil de dev).

func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Audio.settings_path = "user://test_settings.cfg"   # les volumes réglés ici ne touchent pas aux vrais réglages
	Game.from_dict({})
	var missing: Array = []
	for n: String in Audio.SFX_NAMES:
		if not Audio._sfx.has(n):
			missing.append(n)
	for r in Audio.VOICE_REG.size():
		for v in Audio.VOICE_VOWELS.size():
			if (Audio._voice_bank[r] as Array)[v] == null:
				missing.append("voix_%s_%s" % [Audio.VOICE_REG[r], Audio.VOICE_VOWELS[v]])
	for i in Audio._voice_yaps.size():
		if Audio._voice_yaps[i] == null:
			missing.append("voix_ouaf%d" % (i + 1))
	print("sons chargés : ", Audio._sfx.size(), " effets, ", Audio.VOICE_REG.size() * Audio.VOICE_VOWELS.size(), " syllabes, ",
		Audio._voice_yaps.size(), " jappements | manquants : ", missing)
	var names := ["stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal", "piece",
		"type", "type_space", "type_return", "whoosh", "hover"]
	for n in names:
		Audio.sfx(n)
	# voix des fantômes : une réplique dite d'un bout à l'autre, deux caractères par image
	var line := "Bonjour, je cherche un objet rond."
	Audio.voices_on = true
	Audio.voice_begin(line, 42.0, "ame1")
	var before := Audio.voice_count
	for i in range(2, line.length() + 2, 2):
		Audio.voice_type(i)
		await get_tree().process_frame
		await get_tree().process_frame
	print("voix : ", Audio.voice_count - before, " syllabes pour ", line.length(), " caractères | dernière : ", Audio.voice_last)
	for i in 30:
		Audio.sfx("type")
		await get_tree().process_frame
	Audio.start_music()
	# le cycle s'entend : pleine nuit pendant l'attente (pas de décor ici : la valeur posée reste), les grillons montent
	var night0 := Background.night_k
	var phase0 := Background.phase
	Background.night_k = 1.0
	Audio.duck(true)
	await get_tree().create_timer(1.0).timeout
	Audio.duck(false)
	Audio.set_volume("music", 0.3)
	print("volume music: ", Audio.get_volume("music"), " | sfx: ", Audio.get_volume("sfx"))
	var cyc_fails := 0
	var crick: AudioStreamPlayer = Audio._cycle_players[0]
	print("grillons, la nuit : son %s, bus %s, force %.2f, %.1f dB" % [crick.stream != null, crick.bus, Audio._cycle_k[0], crick.volume_db])
	if crick.stream == null or crick.bus != "Ambience" or Audio._cycle_k[0] < 0.3:
		cyc_fails += 1
	# puis l'aube (une phase du cycle où le décor est tout à l'aube) : les oiseaux montent, les grillons s'en vont
	Background.night_k = 0.0
	for k in 1000:
		Background.phase = k / 1000.0
		if Audio.dawn_part() >= 0.99:
			break
	var crick_k: float = Audio._cycle_k[0]
	await get_tree().create_timer(1.0).timeout
	var bird: AudioStreamPlayer = Audio._cycle_players[1]
	print("oiseaux, à l'aube (phase %.3f) : son %s, bus %s, force %.2f, %.1f dB | grillons : force %.2f" % [Background.phase,
		bird.stream != null, bird.bus, Audio._cycle_k[1], bird.volume_db, Audio._cycle_k[0]])
	if bird.stream == null or bird.bus != "Ambience" or Audio._cycle_k[1] < 0.3 or Audio._cycle_k[0] >= crick_k:
		cyc_fails += 1
	Background.night_k = night0
	Background.phase = phase0
	var t := Typewriter.new()
	t.start("Le Bureau", 0.0, 50.0)
	var frames := 0
	while not t.done and frames < 200:
		t.tick(0.016)
		frames += 1
	print("typewriter: '", t.shown_text(), "' en ", frames, " images, done=", t.done)
	await _interface()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Audio.settings_path))
	var fails := missing.size() + (0 if Audio.voice_count > before else 1) + (0 if t.done else 1) + cyc_fails + _ui_fails
	print("PROBLÈMES: ", fails)
	get_tree().quit(1 if fails > 0 else 0)


# --------------------------------------------------------------- sons d'interface (11 déc. 2026)

## Les sons d'interface : chacun existe, est chargé dès le lancement (Audio._ready), part sur le bus des effets et suit
## leur curseur ; puis chaque geste, dans les vraies vues, joue le sien (compté par Audio.sfx_count). « registre_replie »
## et « registre_ouvre » : le registre qui se replie et revient (PapierFold, 12 déc. 2026).
const INTERFACE := ["onglet", "stylo", "cran", "craie", "papillon", "confettis", "registre_replie", "registre_ouvre"]
var _ui_fails := 0


func _ok(name: String, cond: bool, detail: String = "") -> void:
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_ui_fails += 1


## `geste` doit faire partir `son` ; on attend d'abord la fin de l'anti-empilement et du son précédent.
func _geste(name: String, son: String, geste: Callable) -> void:
	await get_tree().create_timer(0.5).timeout
	var n0 := int(Audio.sfx_count.get(son, 0))
	geste.call()
	var n := int(Audio.sfx_count.get(son, 0)) - n0
	_ok("%s → « %s »" % [name, son], n >= 1, "%d fois" % n)


func _clic(at: Vector2, pressed: bool = true) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = at
	return ev


func _glisse(at: Vector2) -> InputEventMouseMotion:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	return ev


func _find(root: Node, cond: Callable) -> Node:
	for c: Node in root.get_children():
		if cond.call(c):
			return c
		var r := _find(c, cond)
		if r != null:
			return r
	return null


func _interface() -> void:
	print("--- sons d'interface")
	# 1) chargés au lancement, courts
	for n: String in INTERFACE:
		var s: AudioStream = Audio._sfx.get(n)
		_ok("« %s » chargé au lancement" % n, Audio.SFX_NAMES.has(n) and s != null)
		if s != null:
			_ok("« %s » court (%.2f s)" % [n, s.get_length()], s.get_length() >= 0.05 and s.get_length() <= 0.9)
	# 2) sur le bus des effets, qui suit le curseur « Effets » (coupé à 0)
	var vols := {}
	for b: String in ["master", "sfx", "music", "voices", "ambience"]:
		vols[b] = Audio.get_volume(b)
	var bus := AudioServer.get_bus_index("SFX")
	Audio.set_volume("sfx", 0.5)
	_ok("effets à 0,5 : bus SFX à %.1f dB" % AudioServer.get_bus_volume_db(bus),
		is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5)) and not AudioServer.is_bus_mute(bus))
	for n: String in INTERFACE:
		await _geste("lecture", n, func() -> void: Audio.sfx(n))
		_ok("« %s » part sur le bus des effets" % n, String(Audio.sfx_last.get("bus", "")) == "SFX")
	Audio.set_volume("sfx", 0.0)
	_ok("effets à 0 : bus SFX coupé", AudioServer.is_bus_mute(bus))
	Audio.set_volume("sfx", 0.8)

	# 3) les gestes de la colonne, dans la vraie scène principale
	Game.from_dict({})
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	var tabs: Dictionary = main._tab_buttons
	var nav: Dictionary = main._nav
	await _geste("onglet du haut « Améliorations »", "onglet", func() -> void: (tabs["Améliorations"] as Button).pressed.emit())
	await _geste("onglet du haut « Immeuble »", "onglet", func() -> void: (tabs["Immeuble"] as Button).pressed.emit())
	await _geste("lot d'achat ×10", "stylo", func() -> void: (main._amount_buttons[1] as Button).pressed.emit())
	await _geste("lot d'achat ×1", "stylo", func() -> void: (main._amount_buttons[0] as Button).pressed.emit())
	_ok("la colonne a son onglet « Guichet »", nav.has("Guichet"))
	if nav.has("Guichet"):
		await _geste("« Guichet », aucun écran ouvert", "onglet", func() -> void: (nav["Guichet"] as Button).pressed.emit())
		await _geste("onglet du bas « Registre » : l'écran s'ouvre", "whoosh", func() -> void: (nav["Registre"] as Button).pressed.emit())
		var reg := _find(main, func(n: Node) -> bool: return n is RegistryView) as RegistryView
		await _geste("onglet du Registre", "onglet", func() -> void: reg._gui_input(_clic(reg._tab_rect(1).get_center())))
		await _geste("« Guichet » : l'écran se range", "paper", func() -> void: (nav["Guichet"] as Button).pressed.emit())
	# le registre qui se replie après un geste de jeu (le Guichet d'Accueil acheté), et revient
	var fold := _find(main, func(n: Node) -> bool: return n is PapierFold) as PapierFold
	_ok("le registre a son repli", fold != null)
	if fold != null:
		Game.events_fired.append("floor_0")
		for c: Node in main.get_children():
			if c is Intro:
				(c as Intro)._leave()   # l'introduction d'une nouvelle partie couvre le jeu : rien ne se replie dessous
		await get_tree().create_timer(1.2).timeout   # l'introduction partie, l'écran du Registre rangé
		await _geste("geste de jeu dans la pièce : le registre se replie", "registre_replie", func() -> void:
			fold.game_gesture(false)
			fold._gesture_t = fold._clock - PapierFold.FOLD_DELAY - 0.01   # le geste a eu lieu FOLD_DELAY plus tôt
			fold._step(0.0))
		await _geste("clic sur la languette : il revient", "registre_ouvre", func() -> void:
			fold.tab.pressed.emit()
			fold._step(0.0))
	main._open("Compétences")
	var sk := _find(main, func(n: Node) -> bool: return n is SkillTreeView) as SkillTreeView
	await _geste("onglet des Compétences", "onglet", func() -> void: sk._gui_input(_clic(sk._tab_rect(1).get_center())))
	# 4) les Réglages : onglets, crans des curseurs (plus aigus vers le haut), essai de la voix
	main._open("Réglages")
	var ov := _find(main, func(n: Node) -> bool: return n is OptionsView) as OptionsView
	await _geste("onglet « Touches » des Réglages", "onglet", func() -> void: ov._gui_input(_clic(OptionsView.TAB_KEYS.get_center())))
	await _geste("onglet « Réglages » des Réglages", "onglet", func() -> void: ov._gui_input(_clic(OptionsView.TAB_SETTINGS.get_center())))
	var si := -1
	var vi := -1
	for i in OptionsView.SLIDERS.size():
		if OptionsView.SLIDERS[i][0] == "sfx":
			si = i
		elif OptionsView.SLIDERS[i][0] == "voices":
			vi = i
	var r: Rect2 = ov._slider_rect(si)
	var y := r.get_center().y
	await _geste("curseur « Effets » pris à 20 %", "cran", func() -> void: ov._gui_input(_clic(Vector2(r.position.x + r.size.x * 0.2, y))))
	var p_low := float(Audio.sfx_last.get("pitch", 0.0))
	var n0 := int(Audio.sfx_count.get("cran", 0))
	for k in range(3, 10):
		await get_tree().create_timer(0.06).timeout
		ov._gui_input(_glisse(Vector2(r.position.x + r.size.x * k * 0.1, y)))
	var p_high := float(Audio.sfx_last.get("pitch", 0.0))
	ov._gui_input(_clic(Vector2(r.position.x + r.size.x * 0.9, y), false))
	var crans := int(Audio.sfx_count.get("cran", 0)) - n0
	_ok("glissé de 20 à 90 % : un cran par dixième franchi", crans >= 6 and crans <= 8, "%d crans" % crans)
	_ok("le cran monte avec le volume", p_high > p_low * 1.25, "%.2f → %.2f" % [p_low, p_high])
	_ok("le curseur règle bien les effets", absf(Audio.get_volume("sfx") - 0.9) < 0.02)
	var rv: Rect2 = ov._slider_rect(vi)
	var v0 := Audio.voice_count
	await _geste("curseur « Voix » pris", "cran", func() -> void: ov._gui_input(_clic(Vector2(rv.position.x + rv.size.x * 0.6, rv.get_center().y))))
	await get_tree().create_timer(0.2).timeout
	ov._gui_input(_clic(Vector2(rv.position.x + rv.size.x * 0.6, rv.get_center().y), false))
	_ok("curseur « Voix » relâché : un fantôme dit une syllabe, sur le bus des voix",
		Audio.voice_count == v0 + 1 and (Audio._voice_players[0] as AudioStreamPlayer).bus == "Voices")
	# 5) une curiosité trouvée : confettis
	await _geste("curiosité trouvée (l'horloge)", "confettis", func() -> void: main._eggs.trigger("clock", Vector2(257.0, 189.0)))
	main.queue_free()

	# 6) les autres vues, seules
	var board := BoardLettres.new()
	add_child(board)
	board.queue = [{"emotion": 0, "dossier": false, "chosen": false}]
	await _geste("âme appelée au tableau de la Bourse", "craie", func() -> void: board.call_soul(0))
	board.queue_free()
	var moth := Moth.new()
	add_child(moth)
	moth.set_process(false)
	moth._appear()
	await _geste("papillon attrapé", "papillon", func() -> void: moth.grab(true))
	moth.queue_free()
	var dv := DossiersView.new()
	add_child(dv)
	dv._open = 0
	await _geste("fiche de dossier refermée", "paper", func() -> void: dv._close_detail())
	dv.queue_free()
	var recap := RecapView.new()
	add_child(recap)
	recap.open("pause")
	await _geste("feuille des statistiques refermée", "paper", func() -> void: recap._finish("close"))
	recap.queue_free()
	var picker := SlotPicker.new()
	add_child(picker)
	picker.open("load")
	await _geste("registre des parties refermé (Retour, Échap)", "paper", func() -> void: picker.close())
	picker.queue_free()
	var life := TitleLife.new()
	add_child(life)
	var hit := life.find_child("ToucherLaLampe", true, false) as Control
	await _geste("lampe de l'écran titre touchée", "squeak", func() -> void: hit.gui_input.emit(_clic(Vector2(4.0, 4.0))))
	life.queue_free()
	var intro := Intro.new()
	add_child(intro)
	await _geste("carte d'ouverture passée d'un clic", "paper", func() -> void: intro._gui_input(_clic(Vector2(640.0, 360.0))))
	intro.queue_free()
	for b: String in vols:
		Audio.set_volume(b, float(vols[b]))
	await get_tree().process_frame
