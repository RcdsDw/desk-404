extends Node
## Captures du registre replié (agent trappe, 12 déc. 2026 ; outil de dev : OUVRE UNE FENÊTRE, à lancer seulement dans
## un écran virtuel) : le tapis rempli jusqu'à la trappe des réserves, de jour et de nuit, et un repli en six images.
##   <préfixe>_ouvert_jour.png         registre ouvert, juste avant le repli
##   <préfixe>_repli_<n>.png           six moments d'un repli (n = 1..6), le tapis en marche
##   <préfixe>_replie_<jour|nuit>.png  registre replié, l'écran entier
##   <préfixe>_sortie_<jour|nuit>.png  registre replié, un objet à moitié sorti du rideau de la trappe
##   <préfixe>_retour_<n>.png          trois moments de son retour (n = 1..3), le tapis en marche
## Lancer (écran virtuel) : godot --path . res://dev/captures/trappe/repli_shots.tscn -- <dossier> <préfixe> [étages]

var _main: Node
var _out := ""
var _pre := "repli"


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + _pre + "_" + name + ".png")
	print("capture: ", _pre, "_", name, " ", img.get_size())


## Attend que l'avancement du registre passe `p` (vers le repli si `out`, vers l'ouverture sinon).
func _until(fold: PapierFold, p: float, out: bool) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		if (out and fold.progress() >= p) or (not out and fold.progress() <= p):
			return
		await get_tree().process_frame


## Attend qu'un objet affiché du tapis ait son bord gauche entre x0 et x1 (il sort à moitié du rideau de la trappe).
func _until_item(counter: Counter, x0: float, x1: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		for i in counter._belt_n:
			var v := counter.belt_items[i]
			if v.visible and v.position.x >= x0 and v.position.x <= x1:
				return
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://build/shots/")
	if args.size() > 1:
		_pre = args[1]
	var floors := int(args[2]) if args.size() > 2 else 60
	if not _out.ends_with("/"):
		_out += "/"
	DirAccess.make_dir_recursive_absolute(_out)
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	PapierFold.settings_path = "user://test_settings_repli_shots.cfg"
	PapierFold.reload_settings()
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	OfficeCrew.enabled = true
	Background.decor_progress = true
	Background.forced_phase = 0.25
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	for i in 8:
		Game.levels[i] = floors
	Game.equipment = {"bras": 8}
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.5)
	var counter: Counter = _main._counter
	var fold: PapierFold = null
	for ch in _main.get_children():
		if ch is PapierFold:
			fold = ch
	OfficeCrew._next_in = 1.0e9   # pas de petites actions pendant les captures
	Game.ee = BigNum.from_float(1.0e30)
	await _wait(2.5)
	# le tapis en marche un moment : les objets bien répartis
	counter.demo_hold = true
	await _wait(1.0)
	counter.demo_hold = false
	await _wait(1.2)
	await _shot("ouvert_jour")
	# un repli, au ralenti, le tapis en marche
	counter.demo_hold = true
	Engine.time_scale = 0.05
	fold._set_target(1.0)
	var marks := [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
	for k in marks.size():
		await _until(fold, float(marks[k]), true)
		await _shot("repli_%d" % (k + 1))
	Engine.time_scale = 1.0
	counter.demo_hold = false
	await _wait(1.2)
	for mo: Array in [["jour", 0.25], ["nuit", 0.75]]:
		Background.forced_phase = float(mo[1])
		OfficeCrew._next_in = 1.0e9
		await _wait(0.8)
		await _shot("replie_" + String(mo[0]))
	# un objet qui sort du rideau, de jour et de nuit : le tapis en marche, au ralenti
	for mo: Array in [["jour", 0.25], ["nuit", 0.75]]:
		Background.forced_phase = float(mo[1])
		OfficeCrew._next_in = 1.0e9
		await _wait(0.8)
		counter.demo_hold = true
		Engine.time_scale = 0.25
		await _until_item(counter, 1044.0, 1054.0)
		await _shot("sortie_" + String(mo[0]))
		Engine.time_scale = 1.0
		counter.demo_hold = false
	# son retour, au ralenti, le tapis en marche
	Background.forced_phase = 0.25
	await _wait(0.5)
	counter.demo_hold = true
	Engine.time_scale = 0.05
	fold._set_target(0.0)
	var back := [0.66, 0.33, 0.0]
	for k in back.size():
		await _until(fold, float(back[k]), false)
		await _shot("retour_%d" % (k + 1))
	Engine.time_scale = 1.0
	counter.demo_hold = false
	Background.forced_phase = -1.0
	PapierFold.settings_path = "user://settings.cfg"
	PapierFold.reload_settings()
	get_tree().quit()
