extends Node
## Captures des papiers du guichet : la commande du Directeur et la carte de pointage au coin gauche, les reçus qui
## attendent sur le plateau, un coup de tampon image par image (OUVRE UNE FENÊTRE : sous écran virtuel uniquement,
## `~/d404/xrun.sh`). Chaque capture est l'écran entier (1280 × 720) : les planches se découpent ensuite en Python.
## Arguments (après `--`) : out=<dossier> (défaut : build/shots), hc=1 (contraste élevé), reduit=1 (mouvements réduits),
## moments=jour,nuit, cas=etats,recus,invite,coup (ce qui est capturé), images=18 (coup : nombre d'images après le clic),
## propre=<dossier absolu> (fond_haut.png et fond_bas.png de ce dossier à la place de ceux du jeu : le plateau sans les
## objets que l'agent décor retire du vrai fond ; pour les captures seulement).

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
	var clean := _arg("propre", "")
	if clean != "":
		for f: String in ["fond_haut", "fond_bas"]:
			var img := Image.load_from_file(clean.path_join(f + ".png"))
			img.generate_mipmaps()
			Background._tex_cache[f] = ImageTexture.create_from_image(img)
	var moments := {"jour": 0.2, "nuit": 0.7}
	var cases := _arg("cas", "etats,recus").split(",")
	for m: String in _arg("moments", "jour,nuit").split(","):
		_prefix = "%s%s%s_" % ["contraste_" if Access.high_contrast else "", "reduit_" if Access.reduced_motion else "", m]
		for c: String in cases:
			await _scene(float(moments[m]), c)
	SaveManager.delete_save()
	get_tree().quit()


func _scene(phase: float, what: String) -> void:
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
	var counter: Counter = main._counter
	counter.card.inspected()   # la fiche de l'âme la plus haute, juste au-dessus du coin
	match what:
		"etats":
			await _states(tray)
		"recus":
			await _receipts(tray)
		"invite":
			await _invite(tray)
		"coup":
			await _blow(tray)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Le coin : commande neuve et carte vide, à moitié, carte pleine « Validé », commande remplie (EXAUCÉE, la prime qui
## s'envole, puis le tampon seul).
func _states(tray: ReceiptTray) -> void:
	Game.orders.issue("emotion")
	await _wait(1.8)
	await _shot("1_neuve")
	var goal := int(Game.orders.active["goal"])
	Game.orders.active["count"] = goal / 2 - 1
	Game.orders._advance()
	if tray != null:
		tray.card = 5
		tray._redraw_card()
	await _wait(1.0)
	await _shot("2_moitie")
	if tray != null:
		tray.card = 9
		tray.pile = 0
		tray.add_receipt()
		await _wait(0.5)
		tray.stamp()
		await _wait(ReceiptTray.FLY_TIME + 0.35)
		await _shot("3_pleine_valide")
		await _wait(1.6)
	Game.orders.active["count"] = goal - 1
	Game.orders._advance()
	await _wait(0.3)
	await _shot("4_exaucee_prime")
	await _wait(1.1)
	await _shot("5_exaucee")


## Les reçus sur le plateau : aucun, un, trois, cinq (le signe qui invite à les tamponner, capturé à plusieurs instants).
func _receipts(tray: ReceiptTray) -> void:
	if tray == null:
		return
	Game.orders.issue("sans_faute")
	await _wait(1.0)
	await _shot("recus_0")
	tray.add_receipt()
	await _wait(1.2)
	await _shot("recus_1")
	tray.add_receipt()
	tray.add_receipt()
	await _wait(1.2)
	await _shot("recus_3")
	tray.add_receipt()
	tray.add_receipt()
	for i in 6:
		await _wait(0.7)
		await _shot("recus_5_%d" % i)


## L'invitation, image par image (à lancer avec --fixed-fps 30) : trois reçus arrivent, puis une image toutes les deux
## pendant deux secondes (le tampon se soulève et tapote peu après le premier reçu).
func _invite(tray: ReceiptTray) -> void:
	if tray == null:
		return
	Game.orders.issue("sans_faute")
	await _wait(1.0)
	for i in 3:
		tray.add_receipt()
	await _wait(1.0)
	for i in 16:
		await _shot("invite_%02d" % i)
		await get_tree().process_frame


## Un coup de tampon, image par image (à lancer avec --fixed-fps 30) : trois reçus attendent, un clic, puis `images`
## images.
func _blow(tray: ReceiptTray) -> void:
	if tray == null:
		return
	Game.orders.issue("sans_faute")
	tray.card = 3
	tray._redraw_card()
	for i in 3:
		tray.add_receipt()
	await _wait(1.5)
	await _shot("coup_00")
	tray.stamp()
	for i in int(_arg("images", "18")):
		await _shot("coup_%02d" % (i + 1))
