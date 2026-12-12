extends Node
## Captures (agent trappe, 12 déc. 2026 ; outil de dev : OUVRE UNE FENÊTRE, à lancer seulement dans un écran virtuel) :
## le registre replié pour de vrai, la pose de deux décos du coin par les stagiaires, qui entrent par la droite et
## passent devant le paillasson, au-dessus de la trappe des réserves (coin_captures cache la colonne d'une façon qui ne
## marche plus depuis que le registre se replie : ses nœuds sont sous « Registre/Colonne »). Les meubles du décor sont
## là d'emblée (le bouquet se pose sur le paillasson).
##   <préfixe>_<déco>_<n>.png   six moments de la pose (n = 1..6), l'écran entier
## Lancer (écran virtuel) : godot --path . res://dev/captures/trappe/coin_pose_shots.tscn -- <dossier> [préfixe]

var _main: Node
var _fold: PapierFold
var _out := ""
var _pre := "pose"


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + _pre + "_" + name + ".png")
	print("capture: ", _pre, "_", name, " ", img.get_size(), " registre replié : ", _fold.is_folded())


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
	PapierFold.settings_path = "user://test_settings_coin_pose_shots.cfg"
	PapierFold.reload_settings()
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	OfficeCrew.enabled = true
	Background.decor_progress = true
	DecorPieces.enabled = false   # les meubles là d'emblée : le bouquet attend le paillasson (DecorPiecesData.SUPPORTS)
	Background.forced_phase = 0.25
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_COUNTER] = 1
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.5)
	for ch in _main.get_children():
		if ch is PapierFold:
			_fold = ch
	var counter: Counter = _main._counter
	OfficeCrew._next_in = 1.0e9   # pas de petites actions pendant les captures
	Game.ee = BigNum.from_float(1.0e30)
	counter._on_spirit_pressed()
	await _wait(2.5)
	# la pose d'une déco du coin : le bouquet des Amours (un stagiaire, à pied), puis la caisse du Tri (deux, un carton)
	for c: Array in [["coin_amours", Game.F_LOVE, [12, 8, 6, 4, 3, 2, 0, 0]], ["coin_tri", Game.F_SORT, [1, 0, 0, 0, 0, 0, 0, 0]]]:
		var lv: Array = c[2]
		for i in 8:
			Game.levels[i] = int(lv[i])
		Game.invalidate()
		_fold._set_target(1.0)
		await _wait(1.0)
		OfficeCrew._shows.clear()
		OfficeCrew._queue.clear()
		OfficeCrew._calm = 0.0
		OfficeCrew._next_in = 1.0e9
		Game.capsule_wait = 1.0e9
		Game.buy(int(c[1]), 1)
		_fold._set_target(1.0)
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
		var times := [dur * 0.06, dur * 0.14, dur * 0.3, cue + 0.15, dur * 0.86, dur * 0.95]
		for k in times.size():
			while OfficeCrew.busy() and is_same(OfficeCrew._shows[0], s) and float(s["clock"]) < float(times[k]):
				if _fold.target < 1.0:
					_fold._set_target(1.0)
				await get_tree().process_frame
			await _shot("%s_%d" % [mark, k + 1])
		while OfficeCrew.busy():
			await get_tree().process_frame
	Background.forced_phase = -1.0
	_fold._set_target(0.0)
	await _wait(0.5)
	PapierFold.settings_path = "user://settings.cfg"
	PapierFold.reload_settings()
	get_tree().quit()
