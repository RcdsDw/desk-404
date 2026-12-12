extends Node
## Captures de la pince sous la plaque (agent trappe ; outil de dev : OUVRE UNE FENÊTRE, à lancer seulement dans un
## écran virtuel). La façade au repos (le tampon Affinité affiché, les marques des étages au plus haut), puis six moments
## d'une prise.
##   <préfixe>_repos_<jour|nuit>.png   la pince au repos, l'écran entier
##   <préfixe>_prise_<n>.png           six moments d'une prise (n = 1..6)
## Lancer (écran virtuel) : godot --path . res://dev/captures/trappe/pince_shots.tscn -- <dossier> <préfixe>

var _main: Node
var _out := ""
var _pre := "pince"


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + _pre + "_" + name + ".png")
	print("capture: ", _pre, "_", name, " ", img.get_size())


func _busy(c: Counter) -> bool:
	return c._arm_tw != null and c._arm_tw.is_valid() and c._arm_tw.is_running()


func _idle(c: Counter) -> bool:
	return not _busy(c) and c._arm_drop <= 0.0 and absf(c._arm_dx) < 0.01


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://build/shots/")
	if args.size() > 1:
		_pre = args[1]
	if not _out.ends_with("/"):
		_out += "/"
	DirAccess.make_dir_recursive_absolute(_out)
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	OfficeCrew.enabled = true
	Background.decor_progress = true
	Background.forced_phase = 0.25
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	for i in 8:
		Game.levels[i] = 60
	Game.equipment = {"bras": 8}
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.5)
	var counter: Counter = _main._counter
	OfficeCrew._next_in = 1.0e9   # pas de petites actions pendant les captures
	Game.ee = BigNum.from_float(1.0e30)
	Game.chain = 13
	counter._on_spirit_pressed()
	await _wait(2.5)
	for mo: Array in [["jour", 0.25], ["nuit", 0.75]]:
		Background.forced_phase = float(mo[1])
		OfficeCrew._next_in = 1.0e9
		Game.chain = 13
		await _wait(0.6)
		var waited := 0.0
		while not _idle(counter) and waited < 20.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		await _shot("repos_" + String(mo[0]))
	# une prise : six moments, de la descente au départ de l'objet
	Background.forced_phase = 0.25
	var waited2 := 0.0
	while _busy(counter) and waited2 < 20.0:   # la prise en cours se finit
		await get_tree().process_frame
		waited2 += get_process_delta_time()
	waited2 = 0.0
	counter.clue_level = maxi(counter.clue_level, 1)   # la pince n'attrape qu'une fois l'âme écoutée, le tapis en marche
	counter.is_broken = false   # une prise ordinaire (l'objet ne se brise pas dans la pince)
	counter.demo_hold = true   # la poire tenue (comme la main fantôme de la bande-annonce)
	var said := 0.0
	while not _busy(counter) and waited2 < 40.0:
		await get_tree().process_frame
		waited2 += get_process_delta_time()
		if waited2 - said > 4.0:
			said = waited2
			var on := 0
			for v in counter.belt_items:
				if v.visible and v.item_id == counter.target_item:
					on += 1
			print("attente : état %d, écoute %d, tapis %.0f px/s, objet attendu sur le tapis %d, précision %.2f" % [counter.state, counter.clue_level, counter._belt_v, on, Game.arm_accuracy()])
	counter.demo_hold = false
	if _busy(counter):
		var tw: Tween = counter._arm_tw
		Engine.time_scale = 0.06   # le geste au ralenti : l'écran virtuel dessine lentement, chaque capture tombe à son temps
		# la descente (ARM_IN + ARM_DOWN), le serrage, la remontée, l'envol vers l'âme (temps du geste, en s)
		var pace: float = counter._arm_pace()
		print("allure de la pince : ", pace)
		for k in 6:
			var at: float = [0.02, 0.1, 0.2, 0.3, 0.42, 0.56][k] * pace
			while tw.is_valid() and tw.is_running() and tw.get_total_elapsed_time() < at:
				await get_tree().process_frame
			await _shot("prise_%d" % (k + 1))
		Engine.time_scale = 1.0
	else:
		print("pas de prise")
	Background.forced_phase = -1.0
	get_tree().quit()
