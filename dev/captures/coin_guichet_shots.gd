extends Node
## Captures du coin gauche du guichet : la commande du Directeur et la carte de pointage, de jour et de nuit (OUVRE UNE
## FENÊTRE : sous écran virtuel uniquement, `~/d404/xrun.sh`). Pour chaque moment : carte vide et commande neuve, à moitié,
## carte pleine « Validé », commande remplie EXAUCÉE (la prime qui s'envole, puis le tampon seul). Chaque capture est
## enregistrée en entier et le coin agrandi ×2.
## Arguments (après `--`) : out=<dossier> (défaut : build/shots), hc=1 (contraste élevé), reduit=1 (mouvements réduits),
## moments=jour,nuit.

const CROP := Rect2i(0, 380, 240, 220)   # le coin : la fiche de l'âme au-dessus, le tapis dessous (l'aimant du Tri, à x 274 depuis le 12 déc., n'y est plus)

var _out := ""
var _prefix := ""


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + _prefix + name + ".png")
	var crop := img.get_region(CROP)
	crop.resize(CROP.size.x * 2, CROP.size.y * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png(_out + _prefix + name + "_x2.png")
	print("capture: ", _prefix + name)


func _ready() -> void:
	_out = _arg("out", ProjectSettings.globalize_path("res://build/shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	if not _out.ends_with("/"):
		_out += "/"
	SaveManager.save_path = "user://test_save.json"
	Access.high_contrast = _arg("hc", "0") == "1"
	Access.reduced_motion = _arg("reduit", "0") == "1"
	Access._apply()
	var moments := {"jour": 0.2, "nuit": 0.7}
	for m: String in _arg("moments", "jour,nuit").split(","):
		_prefix = "%s%s_" % ["contraste_" if Access.high_contrast else "", m]
		await _scene(float(moments[m]))
	SaveManager.delete_save()
	get_tree().quit()


func _scene(phase: float) -> void:
	seed(2)
	Background.forced_phase = phase
	Game.from_dict({"levels": [20, 12, 8, 4, 0, 0, 0, 0], "ee": BigNum.from_float(1.0e6).to_save(),
			"ee_lifetime": BigNum.from_float(1.0e7).to_save(), "events_fired": ["start", "floor_3"], "souls_served": 160,
			"dossiers_done": [100], "jobs_done": 3})
	Game.souls_since_dossier = 0
	Narrator.set_process(false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(2.5)
	var tray: ReceiptTray = null
	for n in main.get_children():
		if n is ReceiptTray:
			tray = n
	# la fiche de l'âme, inspectée (cause du décès et objet) : la plus haute, juste au-dessus du coin
	var counter: Counter = main._counter
	counter.card.inspected()
	print("fiche de l'âme : %.0f px de haut (au plus %.0f)" % [counter.card._layout(16), SoulCard.MAX_H])
	Game.orders.issue("emotion")
	await _wait(1.8)
	await _shot("1_vide")
	# à moitié : la commande et la carte
	var goal := int(Game.orders.active["goal"])
	Game.orders.active["count"] = goal / 2 - 1
	Game.orders._advance()
	if tray != null:
		tray.card = 5
		tray._redraw_card()
	await _wait(1.0)
	await _shot("2_moitie")
	# la carte pleine : le dixième reçu arrive, « Validé » s'abat
	if tray != null:
		tray.card = 9
		tray.pile = 1
		tray.stamp()
		await _wait(ReceiptTray.FLY_TIME + 0.35)
		await _shot("3_pleine_valide")
		await _wait(1.6)
	# la commande remplie : EXAUCÉE, la prime s'envole
	Game.orders.active["count"] = goal - 1
	Game.orders._advance()
	await _wait(0.3)
	await _shot("4_exaucee_prime")
	await _wait(1.1)
	await _shot("5_exaucee")
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
