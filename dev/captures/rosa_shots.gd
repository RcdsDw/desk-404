extends Node
## Captures de Rosa (dossier 108, au bandeau) en jeu, de jour et de nuit (OUVRE UNE FENÊTRE : sous écran virtuel
## uniquement, `~/d404/xrun.sh`) : au guichet (son récit, sa bulle avec le mot en rouge et le « ? » des Dossiers
## Prioritaires, puis normale, les yeux clos de l'état « alt » et fâchée quand elle attend trop), puis sur le côté, quand
## elle patiente devant les classeurs (normale, « alt », fâchée). Chaque capture : l'image entière et le détail agrandi.
## Arguments (après `--`) : out=<dossier> (défaut : build/shots), hc=1 (contraste élevé), moments=jour,nuit.

const ROSA := 108
const GUICHET := Rect2i(280, 60, 320, 340)    # l'âme au guichet et son « ? »
const BULLE := Rect2i(280, 60, 490, 340)      # l'âme et sa bulle
const BANC := Rect2i(715, 200, 165, 230)      # le fantôme qui patiente devant le classeur de droite

var _out := ""
var _prefix := ""


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String, crop_r: Rect2i, k: int) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + _prefix + name + ".png")
	var crop := img.get_region(crop_r)
	crop.resize(crop_r.size.x * k, crop_r.size.y * k, Image.INTERPOLATE_NEAREST)
	crop.save_png(_out + _prefix + name + "_x%d.png" % k)
	print("capture: ", _prefix + name)


func _ready() -> void:
	_out = _arg("out", ProjectSettings.globalize_path("res://build/shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	if not _out.ends_with("/"):
		_out += "/"
	SaveManager.save_path = "user://test_save.json"
	Access.high_contrast = _arg("hc", "0") == "1"
	Access._apply()
	var moments := {"jour": 0.2, "nuit": 0.7}
	for m: String in _arg("moments", "jour,nuit").split(","):
		_prefix = "%s%s_" % ["contraste_" if Access.high_contrast else "", m]
		await _scene(float(moments[m]))
	SaveManager.delete_save()
	get_tree().quit()


## Les yeux de `v` : ceux de base, ou ceux de l'état « alt » (tenus le temps de la capture).
func _eyes(v: SpiritView, alt: bool) -> void:
	v._spr.texture = v._tex_alt if alt else v._tex_base
	v._eye_left = 5.0 if alt else 0.0
	v._eye_wait = 30.0


func _scene(phase: float) -> void:
	seed(2)
	Background.forced_phase = phase
	Game.from_dict({"levels": [20, 12, 8, 4, 0, 0, 0, 0], "ee": BigNum.from_float(1.0e6).to_save(),
			"ee_lifetime": BigNum.from_float(1.0e7).to_save(), "events_fired": ["start", "floor_3"], "souls_served": 160,
			"dossiers_done": [100]})
	Narrator.set_process(false)
	Counter.staged = {"emotion": 2, "dossier": ROSA, "seed": 5, "perso": "d108"}
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	await _wait(4.5)
	print("au guichet : %s, dossier %d" % [counter.spirit.character_id, counter.dossier_id])
	await _shot("1_guichet_recit", BULLE, 2)
	# sa bulle, avec le mot en rouge (« gant de boxe »), et le « ? » des Dossiers Prioritaires au-dessus d'elle
	var d: Dictionary = DossiersData.by_id(ROSA)
	counter._say(String((d["telling"] as Array)[2]))
	counter.spirit.story_mark = true
	await _wait(3.5)
	await _shot("2_guichet_bulle_mot_rouge", BULLE, 2)
	_eyes(counter.spirit, false)
	await _shot("3_guichet_normale", GUICHET, 2)
	_eyes(counter.spirit, true)
	await _shot("4_guichet_yeux_clos", GUICHET, 2)
	_eyes(counter.spirit, false)
	# fâchée : elle attend son objet bien trop longtemps (la vapeur, le rose, son visage boudeur)
	counter.state = Counter.State.WAITING
	counter._wait_time = Counter.PATIENCE_TIME * 3.0
	await _wait(1.6)
	await _shot("5_guichet_fachee", GUICHET, 2)
	# sur le côté : elle patiente devant les classeurs, une autre âme au guichet
	counter._wait_time = 0.0
	counter.bench.seat(counter.spirit, ROSA, 2)
	counter.spirit.setup_soul(0, -1, 11)
	counter.fit_soul()
	counter.spirit.story_mark = false
	await _wait(StoryBench.SEAT_T + 1.0)
	var ghost: SpiritView = counter.bench.ghost
	_eyes(ghost, false)
	await _shot("6_banc_normale", BANC, 3)
	_eyes(ghost, true)
	await _shot("7_banc_yeux_clos", BANC, 3)
	_eyes(ghost, false)
	ghost.anger = 1.0
	await _wait(1.6)
	await _shot("8_banc_fachee", BANC, 3)
	Counter.staged = {}
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
