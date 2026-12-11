extends Node
## Prend des captures d'écran de plusieurs états du jeu (outil de dev : OUVRE UNE FENÊTRE, à lancer seulement sur demande).

var _main: Node


## Dossier des captures : la variable d'environnement DESK404_SHOTS, sinon `build/shots/` dans la copie (hors git).
static func out_dir() -> String:
	var d := OS.get_environment("DESK404_SHOTS")
	if d == "":
		d = ProjectSettings.globalize_path("res://build/shots")
	DirAccess.make_dir_recursive_absolute(d)
	return d if d.ends_with("/") else d + "/"


func _shot(name: String) -> void:
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir() + name + ".png")
	print("capture: ", name, " ", img.get_size())


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)  # pas d'introduction
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	var counter: Counter = _main._counter
	await _wait(2.5)

	# 1) début de partie : l'âme parle, le tapis avance
	Game.ee = BigNum.from_float(60.0)
	counter._on_spirit_pressed()
	await _wait(2.2)
	counter._hold_mouse = true
	await _wait(0.9)
	await _shot("01_debut_indice_tapis")
	counter._hold_mouse = false

	# 2) partie avancée : étages, améliorations, décor
	for i in 5:
		Game.levels[i] = [9, 6, 4, 3, 2][i]
	Game.ee = BigNum.from_float(8.0e4)
	Game.ee_lifetime = BigNum.from_float(2.0e5)
	Game.equipment = {"moteur_vitesse": 3, "moteur_auto": 1, "plante": 1, "mug": 1, "chat": 1, "bras": 2, "etiqueteuse": 1, "formulaire": 1}
	Game.invalidate()
	_main._refresh_upgrades()
	counter._cat_zone.visible = true
	counter._apply_labels()
	counter._static_layer.queue_redraw()
	counter._on_spirit_pressed()
	counter._on_spirit_pressed()
	await _wait(1.0)
	counter._hold_mouse = true
	await _wait(0.6)
	await _shot("02_partie_avancee")
	counter._hold_mouse = false

	# 3) onglet Améliorations
	_main._select_tab("Améliorations")
	await _shot("03_ameliorations")
	_main._select_tab("Immeuble")

	# 4) carte « CLASSÉ » : on sert l'âme
	for v in counter.belt_items:
		if v.visible and v.item_id == counter.target_item:
			counter.is_broken = false
			counter._on_item_pressed(v)
			break
	await _wait(1.3)
	await _shot("04_ame_servie_classe")

	# 5) curiosité
	_main._eggs.trigger("clock", Vector2(810, 80))
	await _shot("05_easter_egg_horloge")

	# 6) écrans plein format
	for name in ["Réglages", "Registre", "Dossiers", "Compétences"]:
		_main._open(name)
		await _wait(1.6)
		await _shot("06_ecran_" + name)
	Game.dossiers_done = [100, 101, 102] as Array[int]
	Game.start_job(100, 4, 1, 100)
	_main._open("Atelier")
	await _wait(1.6)
	await _shot("07_ecran_atelier")
	SaveManager.delete_save()
	get_tree().quit()
