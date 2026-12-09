extends Node
## Teste les emplacements de sauvegarde, l'écran titre, le menu pause et le récapitulatif (headless, fichiers isolés).

var _main: Node


func _esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	_main._unhandled_key_input(ev)


## Touche envoyée par la fenêtre (comme au clavier) : chaque écran la reçoit dans l'ordre réel du jeu.
func _key_input(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		get_viewport().push_input(ev)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


## Clic gauche (appui puis relâche) en `pos`, en coordonnées du jeu (la fenêtre headless est minuscule).
func _click(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		get_viewport().push_input(ev, true)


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
	# ce que la couche du titre a réellement dessiné en dernier (la dernière lettre doit avoir son image)
	var drawn := [""]
	title._title_layer.draw.connect(func() -> void: drawn[0] = title._sub_typer.shown_text())
	await _wait(0.4)
	print("écran titre: bouton Continuer actif=", not title._continue.disabled, " (dernier emplacement=", SaveSlots.last_slot(), ")")
	# les tickets tiennent dans la bande (300 px), « Supprimer » et « Retour » sur la feuille de la planchette
	var widths_ok := true
	for b: PaperButton in title._menu_buttons:
		widths_ok = widths_ok and is_equal_approx(b.size.x, title.BTN_W)
	var tape: Rect2 = title.TAPE
	widths_ok = widths_ok and tape.encloses(title._menu_buttons[4].get_rect())
	var card: Rect2 = SlotPicker.CARD
	for d: PaperButton in title._picker._deletes:
		widths_ok = widths_ok and card.encloses(d.get_rect())
	var back: PaperButton = title._picker._back
	widths_ok = widths_ok and is_equal_approx(back.get_rect().get_center().x, card.get_center().x)
	print("écran titre: largeurs des boutons respectées (tickets, Supprimer, Retour centré)=", widths_ok)
	# un clic sur l'âme la plus proche de la file la chatouille
	var g: SpiritView = title._ghosts[0]
	_click(g.get_global_transform() * g.click_rect().get_center())
	await _wait(0.05)
	print("écran titre: clic sur une âme de la file → chatouillée=", title._tickles == 1)
	await _wait(3.0)
	print("écran titre: sous-titre tapé jusqu'au bout et dessiné=", title._sub_typer.done and drawn[0] == title.SUB_TEXT, " (« ", drawn[0].right(12), " »)")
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
	# --- pause et Réglages PAR-DESSUS un écran ouvert (l'Atelier) : à la fermeture, on le retrouve tel quel
	var atelier: Overlay = _main._overlays["Atelier"]
	var reglages: Overlay = _main._overlays["Réglages"]
	_main._open("Atelier")
	await _wait(0.4)
	_main._menu_button.pressed.emit()   # le bouton Menu (trois traits), en haut à droite
	print("bouton Menu sur l'Atelier: pause=", _main._pause.visible, " | Atelier toujours ouvert=", atelier.visible, " | jeu en pause=", get_tree().paused)
	_main._pause.settings_requested.emit()
	await _wait(0.4)
	print("Réglages depuis la pause, par-dessus l'Atelier: ouverts=", reglages.visible, " | Atelier dessous=", atelier.visible,
			" | au-dessus=", reglages.get_index() > atelier.get_index())
	_key_input(KEY_ESCAPE)   # Échap : les Réglages (actifs pendant la pause) se referment, la pause revient
	await _wait(0.5)
	print("Échap ferme les Réglages: fermés=", not reglages.visible, " | pause revenue=", _main._pause.visible, " | Atelier intact=", atelier.visible)
	_key_input(KEY_ESCAPE)   # Échap : la pause se referme
	await _wait(0.2)
	print("Échap reprend: jeu relancé=", not get_tree().paused, " | Atelier retrouvé=", atelier.visible)
	_key_input(KEY_O)        # raccourci O : Réglages par-dessus l'Atelier, sans le fermer
	await _wait(0.4)
	print("raccourci O sur l'Atelier: Réglages=", reglages.visible, " | Atelier dessous=", atelier.visible)
	_key_input(KEY_O)
	await _wait(0.5)
	print("O referme les Réglages: fermés=", not reglages.visible, " | Atelier retrouvé=", atelier.visible)
	if (_main._nav["Atelier"] as Button).visible:   # W n'agit que si le bouton Atelier est là (selon la partie)
		_key_input(KEY_O)
		await _wait(0.4)
		_key_input(KEY_W)        # W pendant que les Réglages couvrent l'Atelier : on retrouve l'Atelier
		await _wait(0.5)
		print("W sous les Réglages: Réglages fermés=", not reglages.visible, " | Atelier retrouvé=", atelier.visible)
	reglages.hide_now()
	_key_input(KEY_ESCAPE)   # Échap sur l'Atelier seul : il se ferme, la pause ne s'ouvre pas
	await _wait(0.5)
	print("Échap sur l'Atelier seul: fermé=", not atelier.visible, " | pas de pause=", not _main._pause.visible)
	# curiosité du bouton Menu (6e clic) : pas de bulle figée sous le voile ; elle parle à la reprise
	_main._eggs._bubble_t = 0.0
	_main._gear_clicks = 5
	_main._menu_button.pressed.emit()
	await _wait(0.2)
	print("6e clic sur Menu: pause=", _main._pause.visible, " | aucune bulle sous le voile=", _main._eggs._bubble_t <= 0.0 or not _main._eggs.fx.visible)
	_main._pause.close()
	await _wait(0.3)
	print("à la reprise, la curiosité parle: ", _main._eggs._bubble_t > 0.0 and _main._eggs.fx.visible)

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
