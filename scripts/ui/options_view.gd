class_name OptionsView
extends Control
## Réglages : volumes, sauvegarde, statistiques.

const SLIDERS := [["master", "Volume général"], ["sfx", "Effets sonores"], ["music", "Musique"]]
const SAVE_BTN := Rect2(0.0, 280.0, 320.0, 48.0)
const WIPE_BTN := Rect2(0.0, 344.0, 320.0, 48.0)
const FULL_BTN := Rect2(0.0, 408.0, 320.0, 48.0)
const QUAL_BTN := Rect2(0.0, 472.0, 320.0, 48.0)
const CONTRAST_BTN := Rect2(420.0, 440.0, 330.0, 48.0)
const MOTION_BTN := Rect2(420.0, 504.0, 330.0, 48.0)
const TAB_SETTINGS := Rect2(560.0, 0.0, 130.0, 36.0)
const TAB_KEYS := Rect2(700.0, 0.0, 130.0, 36.0)
const KEYS := [
	["Espace ou →  (maintenu)", "Faire avancer le tapis"],
	["1", "Onglet Immeuble"],
	["2", "Onglet Améliorations"],
	["X", "Changer le lot d'achat (×1, ×10, ×100, Max)"],
	["E", "Registre"],
	["W", "Atelier"],
	["K", "Compétences"],
	["D", "Dossiers"],
	["R", "Direction"],
	["O", "Réglages"],
	["Échap", "Fermer l'écran ouvert, ou menu pause"],
	["F11", "Plein écran"],
	["F3", "Images par seconde et carte graphique"],
]

var _page: int = 0

var _drag: String = ""
var _wipe_armed: float = 0.0
var _saved_flash: float = 0.0


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _slider_rect(i: int) -> Rect2:
	return Rect2(240.0, 70.0 + i * 56.0, 340.0, 20.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wipe_armed = maxf(_wipe_armed - delta, 0.0)
	_saved_flash = maxf(_saved_flash - delta, 0.0)
	Sketch.redraw_tick(self, delta)


func _set_from_x(i: int, x: float) -> void:
	var r := _slider_rect(i)
	Audio.set_volume(SLIDERS[i][0], clampf((x - r.position.x) / r.size.x, 0.0, 1.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and TAB_SETTINGS.has_point(event.position):
			_page = 0
			Audio.sfx("click")
			return
		if event.pressed and TAB_KEYS.has_point(event.position):
			_page = 1
			Audio.sfx("click")
			return
		if _page == 1:
			return
		if event.pressed:
			for i in SLIDERS.size():
				if _slider_rect(i).grow(10.0).has_point(event.position):
					_drag = SLIDERS[i][0]
					_set_from_x(i, event.position.x)
					return
			if SAVE_BTN.has_point(event.position):
				SaveManager.save_game()
				_saved_flash = 2.0
				Audio.sfx("stamp")
			elif CONTRAST_BTN.has_point(event.position):
				Access.set_high_contrast(not Access.high_contrast)
				Audio.sfx("click")
			elif MOTION_BTN.has_point(event.position):
				Access.set_reduced_motion(not Access.reduced_motion)
				Audio.sfx("click")
			elif QUAL_BTN.has_point(event.position):
				SaveManager.cycle_quality()
				Audio.sfx("click")
			elif FULL_BTN.has_point(event.position):
				SaveManager.toggle_fullscreen()
				Audio.sfx("click")
			elif WIPE_BTN.has_point(event.position) and SaveManager.autosave_enabled:
				if _wipe_armed <= 0.0:
					_wipe_armed = 4.0
					Audio.sfx("click")
				else:
					_wipe()
		elif _drag != "":
			_drag = ""
			Audio.sfx("click")
	elif event is InputEventMouseMotion and _drag != "":
		for i in SLIDERS.size():
			if SLIDERS[i][0] == _drag:
				_set_from_x(i, event.position.x)


## Supprime la partie en cours (son emplacement) et retourne à l'écran titre.
func _wipe() -> void:
	var n := SaveManager.slot
	SaveManager.autosave_enabled = false
	if n > 0:
		SaveSlots.delete(n)
	else:
		SaveManager.delete_save()
	Game.from_dict({})
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _draw_tabs(ink: Color) -> void:
	for k in 2:
		var r := TAB_SETTINGS if k == 0 else TAB_KEYS
		var on := _page == k
		Sketch.rrect(self, r, 8.0, Sketch.CREAM if on else Sketch.PAPER_DARK, ink, 2.4 if on else 1.4, 110.0 + k, false)
		Sketch.text(self, "Réglages" if k == 0 else "Touches", Vector2(r.position.x, r.position.y + 25.0), 19, ink, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _draw_keys(ink: Color) -> void:
	Sketch.title(self, "Touches", Vector2(0.0, 24.0), 22, ink)
	var y := 78.0
	for row: Array in KEYS:
		Sketch.rrect(self, Rect2(0.0, y - 28.0, 250.0, 38.0), 8.0, Sketch.CREAM, ink, 2.0, 120.0 + y, false)
		Sketch.text(self, String(row[0]), Vector2(0.0, y - 2.0), 19, ink, HORIZONTAL_ALIGNMENT_CENTER, 250.0)
		Sketch.text(self, String(row[1]), Vector2(274.0, y - 2.0), 20, ink)
		y += 44.0
	Sketch.text(self, "Les touches ne sont pas modifiables. La souris fait le reste.", Vector2(0.0, y + 14.0), 18, Access.soft_col)


func _draw() -> void:
	var ink := Sketch.INK
	_draw_tabs(ink)
	if _page == 1:
		_draw_keys(ink)
		return
	Sketch.title(self, "Son", Vector2(0.0, 24.0), 22, ink)
	for i in SLIDERS.size():
		var r := _slider_rect(i)
		var v := Audio.get_volume(SLIDERS[i][0])
		Sketch.text(self, SLIDERS[i][1], Vector2(0.0, r.position.y + 17.0), 20, ink)
		Sketch.rrect(self, r, 8.0, Sketch.PAPER_DARK, ink, 2.0, 90.0 + i)
		if v > 0.01:
			Sketch.rrect(self, Rect2(r.position, Vector2(maxf(r.size.x * v, 16.0), r.size.y)), 8.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.35), ink, 2.0, 95.0 + i)
		Sketch.text(self, "%d %%" % roundi(v * 100.0), Vector2(r.end.x + 16.0, r.position.y + 17.0), 18, Access.soft_col)

	Sketch.title(self, "Partie", Vector2(0.0, 258.0), 22, ink)
	Sketch.rrect(self, SAVE_BTN, 10.0, Sketch.CREAM, ink, 2.4, 100.0)
	Sketch.text(self, "Sauvegardé !" if _saved_flash > 0.0 else "Sauvegarder maintenant", Vector2(SAVE_BTN.position.x, SAVE_BTN.position.y + 31.0), 20, ink, HORIZONTAL_ALIGNMENT_CENTER, SAVE_BTN.size.x)
	Sketch.rrect(self, FULL_BTN, 10.0, Sketch.CREAM, ink, 2.4, 102.0)
	var full_label := "Quitter le plein écran" if SaveManager.is_fullscreen() else "Plein écran"
	Sketch.text(self, full_label, Vector2(FULL_BTN.position.x, FULL_BTN.position.y + 31.0), 20, ink, HORIZONTAL_ALIGNMENT_CENTER, FULL_BTN.size.x)
	Sketch.rrect(self, QUAL_BTN, 10.0, Sketch.CREAM, ink, 2.4, 103.0, false)
	Sketch.rrect(self, CONTRAST_BTN, 10.0, Sketch.CREAM, ink, 2.4, 104.0, false)
	Sketch.text(self, "Contraste élevé : %s" % ("oui" if Access.high_contrast else "non"), Vector2(CONTRAST_BTN.position.x, CONTRAST_BTN.position.y + 31.0), 20, ink, HORIZONTAL_ALIGNMENT_CENTER, CONTRAST_BTN.size.x)
	Sketch.rrect(self, MOTION_BTN, 10.0, Sketch.CREAM, ink, 2.4, 105.0, false)
	Sketch.text(self, "Mouvements réduits : %s" % ("oui" if Access.reduced_motion else "non"), Vector2(MOTION_BTN.position.x, MOTION_BTN.position.y + 31.0), 20, ink, HORIZONTAL_ALIGNMENT_CENTER, MOTION_BTN.size.x)
	var q_names := ["Basse", "Moyenne", "Haute"]
	Sketch.text(self, "Qualité du dessin : %s" % q_names[SaveManager.quality], Vector2(QUAL_BTN.position.x, QUAL_BTN.position.y + 31.0), 20, ink, HORIZONTAL_ALIGNMENT_CENTER, QUAL_BTN.size.x)
	if SaveManager.autosave_enabled:   # le bouton n'existe qu'en partie (sur l'écran titre, on supprime depuis la liste des parties)
		var armed := _wipe_armed > 0.0
		Sketch.rrect(self, WIPE_BTN, 10.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.7) if armed else Sketch.CREAM, Sketch.STAMP if armed else ink, 2.4, 101.0)
		Sketch.text(self, "Confirmer : tout effacer ?" if armed else "Effacer cette partie", Vector2(WIPE_BTN.position.x, WIPE_BTN.position.y + 31.0), 20, Access.alert_col if armed else ink, HORIZONTAL_ALIGNMENT_CENTER, WIPE_BTN.size.x)
	Sketch.para(self, "La partie se sauvegarde toute seule toutes les 30 secondes et à la fermeture.", Vector2(0.0, 560.0), 17, 340.0, Access.soft_col)

	Sketch.title(self, "Dossier de service", Vector2(420.0, 258.0), 22, ink)
	var lines := [
		"Âmes servies : %d" % Game.souls_served,
		"Objets restaurés : %d" % Game.jobs_done,
		"Dossiers prioritaires : %d / %d" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size()],
		"Éclats d'Éther cumulés : %s" % Game.ee_lifetime.format(),
		"Tampons Karmiques : %d  (×%.2f)" % [Game.tk, Game.global_mult()],
	]
	for i in lines.size():
		Sketch.text(self, lines[i], Vector2(420.0, 292.0 + i * 30.0), 19, ink)
