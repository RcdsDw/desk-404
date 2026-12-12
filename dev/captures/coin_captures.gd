extends Node
## Captures du coin que découvre le registre replié (outil de dev : OUVRE UNE FENÊTRE, à lancer seulement dans un
## écran virtuel). Le registre lui-même n'est pas replié ici (c'est son agent) : la colonne de droite est cachée, et
## `Background.corner_shown` est vrai. Le tapis avance (une âme au guichet) : des objets passent derrière la trappe.
##   coin_<jour|nuit>_<debut|mi|fin>.png   le début (le Guichet seul), la mi-partie (quatre étages), la fin (huit) ;
##   pose_<déco>_<n>.png                   six moments de la pose d'une déco du coin (n = 1..6), l'écran entier ;
##   nacelle_<déco>.png                    les nacelles du coin au travail, près de ses bords (x 880, la languette).
## Lancer (écran virtuel) : godot --path . res://dev/captures/coin_captures.tscn -- <dossier de sortie>

const STAGES := [
	["debut", [1, 0, 0, 0, 0, 0, 0, 0]],
	["mi", [24, 12, 8, 4, 0, 0, 0, 0]],
	["fin", [60, 60, 60, 60, 60, 60, 60, 60]],
]
const MOMENTS := [["jour", 0.25], ["nuit", 0.75]]

var _main: Node
var _out := ""


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	_hide_column()   # les onglets du bas reparaissent quand un étage ouvre
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + name + ".png")
	print("capture: ", name, " ", img.get_size())


## Cache la colonne de droite (le registre et ses onglets) : à sa place, le coin.
func _hide_column() -> void:
	for c: Node in _main.get_children():
		if c is PapierColumn:
			(c as CanvasItem).visible = false
		elif c is Control and (c as Control).get_global_rect().position.x >= 879.0:
			(c as Control).visible = false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://build/shots/")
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
	Background.corner_shown = true
	Background.forced_phase = 0.25
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_COUNTER] = 1
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.0)
	_hide_column()
	var counter: Counter = _main._counter
	OfficeCrew._next_in = 1.0e9   # pas de petites actions pendant les captures
	Game.ee = BigNum.from_float(1.0e30)
	counter._on_spirit_pressed()
	await _wait(2.5)
	_hide_column()

	for mo: Array in MOMENTS:
		Background.forced_phase = float(mo[1])
		for st: Array in STAGES:
			for i in 8:
				Game.levels[i] = int(st[1][i])
			Game.invalidate()
			OfficeCrew._next_in = 1.0e9
			counter._hold_mouse = true
			await _wait(1.6)
			_hide_column()
			await _shot("coin_%s_%s" % [mo[0], st[0]])
			counter._hold_mouse = false

	# la pose d'une déco : le bouquet des Amours (un stagiaire, à pied), puis la caisse du Tri (deux, un carton)
	Background.forced_phase = 0.25
	for c: Array in [["coin_amours", Game.F_LOVE, [12, 8, 6, 4, 3, 2, 0, 0]], ["coin_tri", Game.F_SORT, [1, 0, 0, 0, 0, 0, 0, 0]]]:
		var lv: Array = c[2]
		for i in 8:
			Game.levels[i] = int(lv[i])
		Game.invalidate()
		await _wait(1.0)
		OfficeCrew._shows.clear()
		OfficeCrew._queue.clear()
		OfficeCrew._calm = 0.0
		OfficeCrew._next_in = 1.0e9
		Game.capsule_wait = 1.0e9
		Game.buy(int(c[1]), 1)
		var mark := String(c[0])
		var waited := 0.0
		while not (OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("mark", "")) == mark) and waited < 20.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		if not OfficeCrew.busy():
			print("pas d'équipe pour ", mark)
			continue
		var s: Dictionary = OfficeCrew._shows[0]
		var dur := float(s["dur"])
		var cue := float(s["cue_t"])
		var times := [dur * 0.12, dur * 0.3, cue - 0.6, cue + 0.15, cue + 0.9, dur * 0.9]
		for k in times.size():
			while OfficeCrew.busy() and is_same(OfficeCrew._shows[0], s) and float(s["clock"]) < float(times[k]):
				await get_tree().process_frame
			await _shot("pose_%s_%d" % [mark, k + 1])
		while OfficeCrew.busy():
			await get_tree().process_frame

	# les nacelles du coin au travail, au plus près de ses bords : le miroir (à gauche, x 880), le chapeau (à droite,
	# près de la languette)
	for c: Array in [["coin_atelier", Game.F_WORKSHOP, [3, 2, 0, 0, 0, 0, 0, 0]], ["coin_direction", Game.F_DIRECTION, [20, 12, 9, 6, 4, 3, 2, 0]]]:
		var lv: Array = c[2]
		for i in 8:
			Game.levels[i] = int(lv[i])
		Game.invalidate()
		await _wait(1.0)
		OfficeCrew._shows.clear()
		OfficeCrew._queue.clear()
		OfficeCrew._calm = 0.0
		OfficeCrew._next_in = 1.0e9
		Game.capsule_wait = 1.0e9
		Game.buy(int(c[1]), 1)
		var mark := String(c[0])
		var waited := 0.0
		while not (OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("mark", "")) == mark) and waited < 30.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		if not OfficeCrew.busy():
			print("pas d'équipe pour ", mark)
			continue
		var s: Dictionary = OfficeCrew._shows[0]
		while OfficeCrew.busy() and is_same(OfficeCrew._shows[0], s) and float(s["clock"]) < float(s["cue_t"]) - 0.4:
			await get_tree().process_frame
		await _shot("nacelle_%s" % mark)
		while OfficeCrew.busy():
			await get_tree().process_frame

	Background.forced_phase = -1.0
	Background.corner_shown = false
	get_tree().quit()
