extends Node
## Captures de la porte de sortie et du départ de l'âme par elle (agent sortie, 12 déc. 2026). OUTIL DE DEV : OUVRE UNE
## FENÊTRE, à lancer seulement dans un écran virtuel (`~/d404/xrun.sh`). Une âme est servie à la main ; on suit sa copie
## qui s'en va (SoulExit) :
##   <cas>_1..6.png    six moments : au guichet, son dernier mot dit ; en route (deux) ; devant la porte grande ouverte ;
##                     sur le seuil (le chambranle passe devant elle) ; dans la lumière ; <cas>_7 : la porte refermée
##   <cas>_film/       chaque image (30 par seconde de jeu), du départ à la porte refermée (le rognage CROP), pour le GIF
##   gros_fermee.png, gros_ouverte.png   la porte de près, fermée puis ouverte (sans âme), ×2
## Cas : jour, nuit (registre replié), ouvert (registre ouvert : elle glisse sous la colonne), banc (un fantôme de
## dossier patiente sur le côté). Le contrat du coin garde nu le mur derrière la porte (x 985..1135, y 135..440) : tant
## que le décor de ce coin n'est pas refait, `nu=<image>` remplace le fond du coin par le même coin sans sièges ni
## tableau (rendu par `export_sortie.py --apercu`, 2560 × 1440), et les décos des étages du coin sont cachées.
## Arguments (après `--`) : out=<dossier> nu=<image> cas=jour,nuit,ouvert,banc film=jour gros=1

const CROP := Rect2i(360, 40, 920, 430)
const GROS := Rect2i(950, 118, 220, 336)

var _main: Node
var _counter: Counter
var _fold: PapierFold
var _out := ""
var _nu: ImageTexture


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _until(cond: Callable, max_s: float) -> bool:
	var t := 0.0
	while t < max_s:
		if cond.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return bool(cond.call())


func _image() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _shot(name: String) -> void:
	var img := await _image()
	img.save_png(_out + name + ".png")
	print("capture: ", name)


func _ready() -> void:
	_out = _arg("out", ProjectSettings.globalize_path("res://build/shots"))
	if not _out.ends_with("/"):
		_out += "/"
	DirAccess.make_dir_recursive_absolute(_out)
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	var nu := _arg("nu", "")
	if nu != "":
		var big := Image.load_from_file(nu)
		if big != null and big.get_width() == 2560:
			_nu = ImageTexture.create_from_image(big.get_region(Rect2i(1760, 0, 800, 1440)))
	var film := _arg("film", "jour")
	for c: String in _arg("cas", "jour,nuit,ouvert,banc").split(","):
		match c:
			"jour":
				await _case("jour", 0.25, true, false, film == "jour", _arg("gros", "1") == "1")
			"nuit":
				await _case("nuit", 0.75, true, false, film == "nuit", false)
			"ouvert":
				await _case("ouvert", 0.25, false, false, film == "ouvert", false)
			"banc":
				await _case("banc", 0.25, true, true, film == "banc", false)
	SaveManager.delete_save()
	get_tree().quit()


func _case(name: String, phase: float, folded: bool, bench: bool, film: bool, gros: bool) -> void:
	seed(7)
	Background.forced_phase = phase
	Game.from_dict({"levels": [6, 2, 0, 0, 0, 0, 0, 0], "souls_served": 30, "ee_lifetime": BigNum.from_float(500.0).to_save(),
		"events_fired": ["start", "floor_0"], "equipment": {"bras": 2} if bench else {}})
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(3)
	SaveManager.set_process(false)
	Narrator.set_process(false)
	_counter = _main._counter
	for c: Node in _main.get_children():
		if c is PapierFold:
			_fold = c
	PapierFold.always_open = false
	if _nu != null:
		for c: Node in _main.find_children("*", "RoomCorner", true, false):
			(c as RoomCorner)._fond.texture = _nu
	for c: Node in _main.find_children("*", "FloorMarks", true, false):
		if (c as FloorMarks).plane == "coin":
			(c as CanvasItem).visible = false
	OfficeCrew._next_in = 1.0e9   # pas de petites actions des stagiaires pendant les captures
	await _until(func() -> bool: return _counter.state == Counter.State.WAITING, 20.0)
	await _wait(1.0)
	if folded:
		_fold._set_target(1.0)
		await _until(_fold.is_folded, 3.0)
	if bench:
		var tmp := SpiritView.new()
		_counter.add_child(tmp)
		var dossier := 103
		var emo := int(DossiersData.by_id(dossier).get("emotion", 0))
		tmp.setup_soul(emo, dossier, 5)
		tmp.position = Counter.SPIRIT_REST
		tmp.pivot_offset = SpiritView.FEET
		_counter.bench.seat(tmp, dossier, emo)
		tmp.queue_free()
		await _wait(StoryBench.SEAT_T + 0.4)
	await _wait(1.6)   # la porte des âmes s'est refermée
	if gros:
		var img := await _image()
		_save_zoom(img, "gros_fermee")
	_serve_current(bench)
	await _wait(0.45)
	await _shot(name + "_1")
	await _until(func() -> bool: return _exit() != null and _exit()._begun, 5.0)
	var ex := _exit()
	if ex == null:
		push_error("sortie_captures : pas de sortie")
		return
	var tg := ex._t_go
	var ti := ex._t_in
	var marks := [0.3 * tg, 0.6 * tg, 0.93 * tg, tg + 0.32 * ti, tg + 0.7 * ti]
	var k := 0
	var f := 0
	var shut := -1   # images depuis que la porte s'est refermée derrière elle (0,25 s de tenue, 0,5 s pour se fermer)
	var dir := _out + name + "_film/"
	if film:
		DirAccess.make_dir_recursive_absolute(dir)
	# (lancer avec --fixed-fps 30 : une image du film tous les 1/30 s de jeu, quel que soit le temps de la capture ;
	# les six moments sont pris dans la même image que le film, qui n'a pas de trou)
	for guard in 900:
		await RenderingServer.frame_post_draw
		var e := _exit()
		var mark := k < marks.size() and (e == null or e.elapsed >= float(marks[k]))
		var closed := shut < 0 and e == null and ExitDoor.current != null and ExitDoor.current.ajar <= 0.0
		if film or mark or closed:
			var img := get_viewport().get_texture().get_image()
			if film:
				img.get_region(CROP).save_png(dir + "f_%03d.png" % f)
				f += 1
			if mark:
				img.save_png(_out + "%s_%d.png" % [name, k + 2])
				print("capture: %s_%d" % [name, k + 2])
				k += 1
			if closed:
				img.save_png(_out + "%s_7.png" % name)
				print("capture: %s_7" % name)
		if closed or shut >= 0:
			shut += 1
		if shut >= 12:
			break
	if gros:
		ExitDoor.hold_open(3.0)
		await _wait(0.6)
		var img := await _image()
		_save_zoom(img, "gros_ouverte")
		await _wait(3.2)
	_main.queue_free()
	await _frames(3)
	Background.forced_phase = -1.0
	Background.corner_shown = false


func _save_zoom(img: Image, name: String) -> void:
	var z := img.get_region(GROS)
	z.resize(GROS.size.x * 2, GROS.size.y * 2, Image.INTERPOLATE_LANCZOS)
	z.save_png(_out + name + ".png")
	print("capture: ", name)


## La sortie en cours (le nœud SoulExit du fantôme de l'âme servie).
func _exit() -> SoulExit:
	var gh: SpiritView = _counter._ghost
	if gh == null or not is_instance_valid(gh):
		return null
	return gh.get_node_or_null("Sortie") as SoulExit


## Sert l'âme au guichet (le bon objet), sans casse ; `arm` : la pince la sert (le fantôme du banc reste assis).
func _serve_current(arm: bool = false) -> void:
	_counter._give_clue(1)
	for i in _counter._belt_n:
		var v: ItemView = _counter.belt_items[i]
		if v.item_id == _counter.target_item:
			_counter.is_broken = false
			if arm:
				_counter._arm_grab(v)
			else:
				_counter._on_item_pressed(v)
			return
