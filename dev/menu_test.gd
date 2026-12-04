extends Node
## Teste les emplacements de sauvegarde, l'écran titre, le menu pause et le récapitulatif (headless, fichiers isolés).

var _main: Node


func _esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	_main._unhandled_key_input(ev)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _ready() -> void:
	SaveSlots.prefix = "test_save"
	SaveManager.save_path = "user://test_save_0.json"
	for n in range(1, 4):
		SaveSlots.delete(n)

	# --- emplacements
	print("avant: aucun emplacement: ", not SaveSlots.exists(1) and not SaveSlots.exists(2) and SaveSlots.first_free() == 1, " | dernier=", SaveSlots.last_slot())
	SaveManager.start_slot(2, true)
	Game.souls_served = 42
	Game.ee_lifetime = BigNum.from_float(12345.0)
	Game.dossiers_done = [100, 101] as Array[int]
	await _wait(1.1)   # le temps de jeu avance seulement en partie
	SaveManager.save_game()
	var s := SaveSlots.summary(2)
	print("emplacement 2 sauvegardé: ", s["exists"], " | âmes=", s["souls"], " | dossiers=", s["dossiers"], " | EE=", s["ee"], " | temps de jeu>0: ", float(s["playtime"]) > 0.5, " | dernier=", SaveSlots.last_slot())
	Game.souls_served = 0
	SaveManager.start_slot(2, false)
	print("chargé: âmes=", Game.souls_served, " (attendu 42) | autosave actif: ", SaveManager.autosave_enabled)
	SaveManager.start_slot(3, true)
	print("nouvelle partie dans l'emplacement 3: âmes=", Game.souls_served, " (attendu 0) | fichier 2 intact: ", SaveSlots.exists(2), " | 3 absent avant 1re sauvegarde: ", not SaveSlots.exists(3))
	SaveManager.leave_game()
	print("quitter la partie: autosave coupé=", not SaveManager.autosave_enabled)

	# --- sélecteur d'emplacement
	var picker := SlotPicker.new()
	add_child(picker)
	var got: Array = []
	picker.chosen.connect(func(n: int, new_game: bool) -> void: got.append([n, new_game]))
	picker.open("load")
	picker._on_row(1)     # emplacement libre : rien
	picker._on_row(2)
	print("sélecteur (charger): vide ignoré + existant choisi=", got == [[2, false]])
	got.clear()
	picker.open("new")
	picker._on_row(2)     # existant : demande confirmation
	var armed_first := got.is_empty()
	picker._on_row(2)
	print("sélecteur (nouvelle): écraser demande une confirmation=", armed_first, " puis confirme=", got == [[2, true]])
	got.clear()
	picker._on_row(1)
	print("emplacement libre: démarre tout de suite=", got == [[1, true]])
	SaveManager.save_path = "user://test_save_0.json"

	# --- écran titre
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await _wait(0.4)
	print("écran titre: bouton Continuer actif=", not title._continue.disabled, " (dernier emplacement=", SaveSlots.last_slot(), ")")
	title.queue_free()

	# --- menu pause dans la partie
	SaveManager.start_slot(2, false)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(0.4)
	_esc()
	print("Échap ouvre la pause: menu visible=", _main._pause.visible, " | jeu en pause=", get_tree().paused)
	var ee_a: BigNum = Game.ee
	await _wait(0.3)
	print("production arrêtée pendant la pause: ", Game.ee.cmp(ee_a) == 0)
	_main._pause.settings_requested.emit()
	await _wait(0.3)
	print("paramètres depuis la pause: écran ouvert=", _main._overlays["Réglages"].visible, " | menu masqué=", not _main._pause.visible, " | toujours en pause=", get_tree().paused)
	_main._overlays["Réglages"].close()
	await _wait(0.5)
	print("fermer les paramètres revient à la pause: ", _main._pause.visible, " | toujours en pause=", get_tree().paused)
	_main._pause.stats_requested.emit()
	await _wait(0.2)
	print("statistiques depuis la pause: récap visible=", _main._recap.visible)
	_main._recap._finish("close")
	print("fermer le récap revient à la pause: ", _main._pause.visible)
	_main._pause.close()
	print("reprendre: jeu relancé=", not get_tree().paused)
	_esc()
	_main._overlays["Registre"].open()
	await _wait(0.3)
	_main._pause.close()
	_esc()
	print("pas de pause par-dessus un écran ouvert: ", not _main._pause.visible)
	_main._overlays["Registre"].hide_now()

	# --- récapitulatif
	var rows := RecapView.rows()
	print("récapitulatif: ", rows.size(), " lignes | exemple: ", rows[0][0], " = ", rows[0][1])
	_main._recap.open("end")
	await _wait(1.0)
	print("récap de fin dessiné sans erreur: ", _main._recap.visible)

	SaveManager.autosave_enabled = false
	for n in range(1, 4):
		SaveSlots.delete(n)
	get_tree().quit()
