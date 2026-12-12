extends Node
## Captures du décor qui arrive en cours de partie (12 déc. 2026, agent decor). OUVRE UNE FENÊTRE : sous écran virtuel
## uniquement (`~/d404/xrun.sh`). Arguments (après `--`) : out=<dossier> (défaut : build/shots), modes=<liste> parmi :
##   temps    la pièce au début d'une partie, vers 10, 30, 60 et 100 minutes de jeu, à la fin de l'histoire ; de jour et
##            de nuit ; registre ouvert et replié : temps_<étape>_<jour|nuit>_<ouvert|replie>.png
##   sansbulle  les mêmes étapes, de jour, registre replié, la bulle de l'âme cachée (elle couvre le haut des classeurs,
##            où se posent les cartons) : temps_<étape>_jour_replie_sans_bulle.png
##   guichet  le chat qui dort sur le guichet, une âme au guichet, de jour et de nuit (écran entier et gros plan ×2), sa
##            toilette (yeux ouverts, coup de langue) : chat_<jour|nuit>.png, chat_<jour|nuit>_x2.png, chat_<pose>_x2.png ;
##            le guichet en entier : bureau_<jour|nuit>.png (×1)
##   pose     une équipe qui apporte un meuble (le grand classeur, à trois, derrière le guichet) : six moments,
##            pose_<n>.png (n = 1..6, écran entier)
##   coin     la fontaine portée à deux dans le coin du registre replié : six moments, pose_coin_<n>.png (le coin,
##            x 880..1280) ; puis le coin à la fin de l'histoire, de jour et de nuit : coin_<jour|nuit>.png
## Les étapes viennent du rythme mesuré au bot (dev/decor_rythme, quatre graines ; minutes de joueur ≈ minutes du bot × 1,5).

const STAGES := [
	# nom, âmes servies, niveaux des étages, étages achetés (événements), dossiers restaurés, fin
	["debut", 0, [1, 0, 0, 0, 0, 0, 0, 0], [], 0, ""],
	["10min", 60, [9, 0, 0, 0, 0, 0, 0, 0], [], 0, ""],
	["30min", 180, [16, 4, 0, 0, 0, 0, 0, 0], [1], 0, ""],
	["60min", 300, [24, 12, 6, 3, 0, 0, 0, 0], [1, 2, 3], 1, ""],
	["100min", 470, [34, 20, 12, 8, 5, 1, 0, 0], [1, 2, 3, 4, 5], 4, ""],
	["fin", 1200, [60, 60, 50, 40, 30, 20, 12, 4], [1, 2, 3, 4, 5, 6, 7], 15, "door"],
]
const MOMENTS := {"jour": 0.25, "nuit": 0.75}
const CAT_CROP := Rect2i(380, 330, 240, 130)       # le chat, l'âme au-dessus, la plaque dessous
const DESK_CROP := Rect2i(0, 160, 880, 420)        # le guichet en entier : les classeurs, le plateau, la façade
const CORNER_CROP := Rect2i(880, 0, 400, 720)      # le coin que découvre le registre replié

var _out := ""
var _main: Node = null


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String, crop: Rect2i = Rect2i(), k: int = 1) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
		if k > 1:
			img.resize(crop.size.x * k, crop.size.y * k, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out + name + ".png")
	print("capture: ", name, " ", img.get_size())


func _ready() -> void:
	_out = _arg("out", ProjectSettings.globalize_path("res://build/shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	if not _out.ends_with("/"):
		_out += "/"
	get_tree().create_timer(900.0).timeout.connect(get_tree().quit)   # garde-fou : la scène se ferme quoi qu'il arrive
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	OfficeCrew.enabled = true
	Background.decor_progress = true
	for m: String in _arg("modes", "temps,guichet,pose").split(","):
		match m:
			"temps":
				await _times()
			"sansbulle":
				await _times_quiet()
			"guichet":
				await _desk()
			"pose":
				await _carry()
			"coin":
				await _corner()
	Background.forced_phase = -1.0
	SaveManager.delete_save()
	get_tree().quit()


## La partie à l'étape `st` (voir STAGES), la scène du jeu neuve : les pièces gagnées sont là d'emblée (comme au
## chargement d'une sauvegarde), les marques des étages aussi ; une âme au guichet.
func _open(st: Array, phase: float, fold: bool) -> void:
	if _main != null:
		_main.queue_free()
		_main = null
		await get_tree().process_frame
	Background.forced_phase = phase
	Background.corner_shown = false
	var events: Array = ["start"]
	for i: int in st[3]:
		events.append("floor_%d" % i)
	var done: Array = []
	for d: Dictionary in DossiersData.DOSSIERS.slice(0, int(st[4])):
		done.append(int(d["id"]))
	Game.from_dict({"levels": st[2], "ee": BigNum.from_float(1.0e30).to_save(), "ee_lifetime": BigNum.from_float(1.0e31).to_save(),
			"events_fired": events, "souls_served": int(st[1]), "dossiers_done": done, "ending": String(st[5])})
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.0)
	OfficeCrew._next_in = 1.0e9   # pas de petites actions pendant les captures
	Game.capsule_wait = 1.0e9
	if fold:
		_fold_registre(_main)
	var counter: Counter = _main._counter
	counter._on_spirit_pressed()
	await _wait(3.0)


## Le registre replié (comme fps_bureau) : le coin de la pièce se voit, avec la languette au bord.
static func _fold_registre(main: Node) -> bool:
	for n: Node in main.find_children("*", "PapierFold", true, false):
		var f := n as PapierFold
		f.set_process_input(false)
		f._open_t = PapierFold.MIN_OPEN
		f._set_target(1.0)
		return true
	return false


func _times() -> void:
	for st: Array in STAGES:
		for mo: String in MOMENTS:
			for fold: bool in [false, true]:
				await _open(st, float(MOMENTS[mo]), fold)
				await _shot("temps_%s_%s_%s" % [st[0], mo, "replie" if fold else "ouvert"])


## Chaque étape de jour, registre replié, sans la bulle de l'âme (qui cache les cartons posés sur les classeurs).
func _times_quiet() -> void:
	for st: Array in STAGES:
		await _open(st, float(MOMENTS["jour"]), true)
		var counter: Counter = _main._counter
		counter.bubble_k = 0.0
		counter.queue_redraw()
		await get_tree().process_frame
		await _shot("temps_%s_jour_replie_sans_bulle" % st[0])


func _desk() -> void:
	var st: Array = STAGES[3]
	for mo: String in MOMENTS:
		await _open(st, float(MOMENTS[mo]), false)
		await _shot("chat_%s" % mo)
		await _shot("chat_%s_x2" % mo, CAT_CROP, 2)
		await _shot("bureau_%s" % mo, DESK_CROP)
	# sa toilette : on tape « chat »
	Background.cat_groom()
	await _wait(0.8)
	await _shot("chat_yeux_x2", CAT_CROP, 2)
	ClockCat._groom_t0 = ClockCat._now() - (ClockCat.LICK_START + 0.3)
	await get_tree().process_frame
	await _shot("chat_langue_x2", CAT_CROP, 2)
	ClockCat._groom_t0 = -100.0


## Trois stagiaires apportent le grand classeur, derrière le guichet (registre ouvert : ils sortent de derrière lui).
func _carry() -> void:
	var st: Array = STAGES[0].duplicate()
	st[1] = 24   # le petit classeur est déjà là ; le grand arrive à la 25e âme servie
	await _open(st, 0.25, false)
	OfficeCrew._shows.clear()
	OfficeCrew._queue.clear()
	OfficeCrew._calm = 0.0
	Game.souls_served = 25
	var waited := 0.0
	while not (OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("name", "")) == "piece:classeur_grand") and waited < 30.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if not OfficeCrew.busy():
		print("pas d'équipe pour le grand classeur")
		return
	var s: Dictionary = OfficeCrew._shows[0]
	var dur := float(s["dur"])
	var cue := float(s["cue_t"])
	var times := [dur * 0.1, dur * 0.25, cue - 0.9, cue - 0.2, cue + 0.5, dur * 0.88]
	for k in times.size():
		while OfficeCrew.busy() and is_same(OfficeCrew._shows[0], s) and float(s["clock"]) < float(times[k]):
			await get_tree().process_frame
		await _shot("pose_%d" % (k + 1))
	while OfficeCrew.busy():
		await get_tree().process_frame


## Deux stagiaires apportent la fontaine dans le coin (registre replié), puis le portemanteau ; enfin le coin à la fin
## de l'histoire.
func _corner() -> void:
	await _corner_carry("fontaine", 60, 70, "pose_coin", true)
	await _corner_carry("portemanteau", 599, 600, "pose_portemanteau", false)
	for mo: String in MOMENTS:
		await _open(STAGES[STAGES.size() - 1], float(MOMENTS[mo]), true)
		await _shot("coin_%s" % mo, CORNER_CROP)


## La pièce `id` du coin apportée par son équipe : la partie à `before` âmes (tout ce qui est gagné est là), registre
## replié, puis `after` âmes ; six moments (`six`) ou trois : <prefix>_<n>.png.
func _corner_carry(id: String, before: int, after: int, prefix: String, six: bool) -> void:
	var st: Array = STAGES[1].duplicate()
	st[1] = before
	await _open(st, 0.25, true)
	OfficeCrew._shows.clear()
	OfficeCrew._queue.clear()
	OfficeCrew._calm = 0.0
	Game.souls_served = after
	var waited := 0.0
	while not (OfficeCrew.busy() and String((OfficeCrew._shows[0] as Dictionary).get("name", "")) == "piece:" + id) and waited < 30.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if not OfficeCrew.busy():
		print("pas d'équipe pour ", id)
		return
	var s: Dictionary = OfficeCrew._shows[0]
	var dur := float(s["dur"])
	var cue := float(s["cue_t"])
	var times := [dur * 0.12, dur * 0.3, cue - 1.4, cue - 0.3, cue + 0.6, dur * 0.8] if six else [dur * 0.2, cue - 0.6, cue + 0.6]
	for k in times.size():
		while OfficeCrew.busy() and is_same(OfficeCrew._shows[0], s) and float(s["clock"]) < float(times[k]):
			await get_tree().process_frame
		await _shot("%s_%d" % [prefix, k + 1], CORNER_CROP)
	while OfficeCrew.busy():
		await get_tree().process_frame
