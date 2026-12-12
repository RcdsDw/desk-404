class_name OptionsView
extends Control
## Réglages : volumes, voix des fantômes, sauvegarde, confort de lecture, statistiques.

## Curseurs de volume : [nom du curseur dans Audio, libellé]. Les voix des âmes et l'ambiance ont chacune le leur.
const SLIDERS := [["master", "Volume général"], ["sfx", "Effets sonores"], ["music", "Musique"],
		["ambience", "Ambiance"], ["voices", "Voix des fantômes"]]
const SLIDER_Y := 52.0      # premier curseur
const SLIDER_STEP := 38.0   # cinq curseurs : y 52..224, le titre « Partie » reste à y 258
const SAVE_BTN := Rect2(0.0, 280.0, 320.0, 48.0)
const WIPE_BTN := Rect2(0.0, 344.0, 320.0, 48.0)
const FULL_BTN := Rect2(0.0, 408.0, 320.0, 48.0)
const QUAL_BTN := Rect2(0.0, 472.0, 320.0, 48.0)
const CONTRAST_BTN := Rect2(420.0, 432.0, 330.0, 48.0)
const MOTION_BTN := Rect2(420.0, 490.0, 330.0, 48.0)
const REGISTRE_BTN := Rect2(420.0, 548.0, 330.0, 48.0)   # le registre qui se replie (PapierFold) : finit à y 596
const TAB_SETTINGS := Rect2(560.0, 0.0, 130.0, 36.0)
const TAB_KEYS := Rect2(700.0, 0.0, 130.0, 36.0)
const KEYS := [
	["Espace ou →  (maintenu)", "Faire avancer le tapis"],
	["1", "Onglet Immeuble"],
	["2", "Onglet Améliorations"],
	["X", "Changer le lot d'achat : ×1, ×10, ×100, Max"],
	["E", "Registre"],
	["W", "Atelier"],
	["K", "Compétences"],
	["D", "Dossiers"],
	["R", "Direction"],
	["O", "Réglages"],
	["Flèches, Entrée ou Espace", "Choisir et valider dans un écran, régler un volume"],
	["Échap", "Fermer l'écran ouvert, ou menu pause"],
	["F11", "Plein écran"],
	["F3", "Images par seconde et carte graphique"],
]

var _page: int = 0
var _kb: int = -1              # élément sous le clavier dans `_kb_list()` (-1 : anneau caché)

var _drag: String = ""
var _notch_step: int = -1   # le dixième du curseur tenu au dernier cran (voir `_notch`)
var _wipe_armed: float = 0.0
var _saved_flash: float = 0.0
var _redraw_acc: float = 0.0
var _hits: Array = []   # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)
	PapierFold.load_settings()   # « Registre toujours ouvert » (aussi depuis l'écran titre)


## Nom de la monnaie dont l'icône est sous la souris.
func _get_tooltip(at_position: Vector2) -> String:
	return CurrencyIcons.tooltip_at(_hits, at_position)


func _slider_rect(i: int) -> Rect2:
	return Rect2(240.0, SLIDER_Y + i * SLIDER_STEP, 340.0, 20.0)


## Éléments navigables au clavier : [id, rect]. Les onglets d'abord (leurs index ne changent pas d'une page à l'autre).
func _kb_list() -> Array:
	var out: Array = [["tab0", TAB_SETTINGS], ["tab1", TAB_KEYS]]
	if _page == 1:
		return out
	for i in SLIDERS.size():
		out.append(["slider:%d" % i, _slider_rect(i).grow(5.0)])
	out.append(["save", SAVE_BTN])
	out.append(["full", FULL_BTN])
	out.append(["qual", QUAL_BTN])
	if SaveManager.autosave_enabled:
		out.append(["wipe", WIPE_BTN])
	out.append(["contrast", CONTRAST_BTN])
	out.append(["motion", MOTION_BTN])
	out.append(["registre", REGISTRE_BTN])
	return out


## Bouton (hors onglets et curseurs) sous la souris ; "" si aucun.
func _button_at(pt: Vector2) -> String:
	for it: Array in _kb_list():
		var id := String(it[0])
		if not (id.begins_with("tab") or id.begins_with("slider")) and (it[1] as Rect2).has_point(pt):
			return id
	return ""


## Action d'un onglet ou d'un bouton (souris et clavier).
func _press(id: String) -> void:
	match id:
		"tab0":
			_page = 0
			Audio.sfx("onglet")
		"tab1":
			_page = 1
			Audio.sfx("onglet")
		"save":
			SaveManager.save_game()
			_saved_flash = 2.0
			Audio.sfx("stamp")
		"contrast":
			Access.set_high_contrast(not Access.high_contrast)
			Audio.sfx("click")
		"motion":
			Access.set_reduced_motion(not Access.reduced_motion)
			Audio.sfx("click")
		"registre":
			PapierFold.set_always_open(not PapierFold.always_open)
			Audio.sfx("click")
		"qual":
			SaveManager.cycle_quality()
			Audio.sfx("click")
		"full":
			SaveManager.toggle_fullscreen()
			Audio.sfx("click")
		"wipe":
			if _wipe_armed <= 0.0:
				_wipe_armed = 4.0
				Audio.sfx("click")
			else:
				_wipe()


## Clavier : flèches (← → règlent un curseur de volume), Entrée / Espace valident.
func _on_key(event: InputEvent) -> void:
	var list := _kb_list()
	var dir := Ui.kb_dir(event)
	if dir.x != 0.0 and _kb >= 0 and _kb < list.size() and String(list[_kb][0]).begins_with("slider:"):
		var bus: String = SLIDERS[int(String(list[_kb][0]).substr(7))][0]
		Audio.set_volume(bus, clampf(Audio.get_volume(bus) + dir.x * 0.05, 0.0, 1.0))
		_notch(bus, true, true)
		accept_event()
		queue_redraw()
		return
	var rects: Array = []
	for it: Array in list:
		rects.append(it[1])
	var res := Ui.kb_nav(event, rects, _kb)
	if res.y == Ui.KB_IGNORED:
		return
	accept_event()
	_kb = res.x
	if res.y >= 0:
		var id := String(list[res.y][0])
		if id == "tab0":
			_kb = 0
		elif id == "tab1":
			_kb = 1
		_press(id)
	queue_redraw()


func _draw_kb_ring() -> void:
	if _kb < 0 or not has_focus():
		return
	var list := _kb_list()
	if _kb < list.size():
		Ui.focus_ring(self, list[_kb][1], 10.0, 140.0 + _kb)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wipe_armed = maxf(_wipe_armed - delta, 0.0)
	_saved_flash = maxf(_saved_flash - delta, 0.0)
	# le dessin est coûteux et presque immobile : redessin à 4 Hz (les clics et touches redessinent aussitôt)
	_redraw_acc += delta
	if _redraw_acc >= 0.25 or _saved_flash > 0.0 or _wipe_armed > 0.0 or _drag != "":
		_redraw_acc = 0.0
		Sketch.redraw_tick(self, delta)


func _set_from_x(i: int, x: float) -> void:
	var r := _slider_rect(i)
	Audio.set_volume(SLIDERS[i][0], clampf((x - r.position.x) / r.size.x, 0.0, 1.0))


## Le cran d'un curseur (11 déc. 2026) : un « tic » de bois, plus aigu vers le haut, au clic (`force`) et à chaque
## dixième franchi en glissant. Il s'entend au niveau des effets qu'on règle ; le curseur des voix fait en plus dire une
## syllabe à un fantôme, au niveau choisi (`speak` : à chaque pas du clavier ; à la souris, au relâcher).
func _notch(bus: String, force: bool = false, speak: bool = false) -> void:
	var v := Audio.get_volume(bus)
	var step := roundi(v * 10.0)
	if force or step != _notch_step:
		_notch_step = step
		Audio.cran(v)
	if speak and bus == "voices":
		Audio.voice_sample()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_on_key(event)
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_kb = -1   # la souris reprend la main : l'anneau de focus disparaît
		if event.pressed and TAB_SETTINGS.has_point(event.position):
			_page = 0
			Audio.sfx("onglet")
			return
		if event.pressed and TAB_KEYS.has_point(event.position):
			_page = 1
			Audio.sfx("onglet")
			return
		if _page == 1:
			return
		if event.pressed:
			for i in SLIDERS.size():
				if _slider_rect(i).grow(10.0).has_point(event.position):
					_drag = SLIDERS[i][0]
					_set_from_x(i, event.position.x)
					_notch(_drag, true)
					return
			var hit := _button_at(event.position)
			if hit != "":
				_press(hit)
		elif _drag != "":
			if _drag == "voices":
				Audio.voice_sample()   # la voix, au niveau où on la laisse
			_drag = ""
	elif event is InputEventMouseMotion and _drag != "":
		for i in SLIDERS.size():
			if SLIDERS[i][0] == _drag:
				_set_from_x(i, event.position.x)
				_notch(_drag)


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


## Onglets : même dessin que ceux du Registre et des Compétences (actif : crème, cerne lilas ; inactif : creux, cerne délavé).
func _draw_tabs(ink: Color) -> void:
	for k in 2:
		var r := TAB_SETTINGS if k == 0 else TAB_KEYS
		var on := _page == k
		Sketch.rrect(self, r, 8.0, Access.paper(Sketch.CREAM) if on else Sketch.PAPER_DARK, Sketch.ACCENT if on else Sketch.INK_SOFT, Access.line_w(2.6 if on else 1.6), 110.0 + k, false)
		Sketch.text_fit(self, "Réglages" if k == 0 else "Touches", r.get_center().x, r.position.y + 25.0, 19, r.size.x - 16.0, ink if on else Access.soft_col)


func _draw_keys(ink: Color) -> void:
	Sketch.title(self, "Touches", Vector2(0.0, 24.0), 22, ink)
	var y := 70.0   # 14 lignes au pas de 38 px : la dernière finit à y 572, la note à y 594 (la vue mesure 612)
	for row: Array in KEYS:
		Sketch.rrect(self, Rect2(0.0, y - 26.0, 250.0, 34.0), 8.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.0), 120.0 + y, false)
		Sketch.text_fit(self, String(row[0]), 125.0, y - 2.0, 19, 234.0, ink)
		Sketch.text(self, String(row[1]), Vector2(274.0, y - 2.0), 20, ink)
		y += 38.0
	Sketch.text(self, "Les touches sont fixées par le règlement. La souris fait tout le reste.", Vector2(0.0, y - 8.0), 18, Access.soft_col)


func _draw() -> void:
	_hits.clear()
	var ink := Access.ink_col     # textes (plus sombres en contraste élevé) ; les cernes restent Sketch.INK
	var lw := Access.line_w(2.4)  # cerne des boutons (plus épais en contraste élevé)
	var card := Access.paper(Sketch.CREAM)
	_draw_tabs(ink)
	if _page == 1:
		_draw_keys(ink)
		_draw_kb_ring()
		return
	Sketch.title(self, "Son", Vector2(0.0, 24.0), 22, ink)
	for i in SLIDERS.size():
		var r := _slider_rect(i)
		var v := Audio.get_volume(SLIDERS[i][0])
		Sketch.text(self, SLIDERS[i][1], Vector2(0.0, r.position.y + 17.0), 20, ink)
		if Ui.tiroirs:   # prototype « Tiroirs » : rail bleu, poignée ronde ocre (même zone de clic)
			Ui.draw_slider(self, r, v, 90.0 + i)
			Sketch.text(self, "%d %%" % roundi(v * 100.0), Vector2(r.end.x + 16.0, r.position.y + 17.0), 18, Access.soft_col)
			continue
		Sketch.rrect(self, r, 8.0, Sketch.PAPER_DARK, Sketch.INK, Access.line_w(2.0), 90.0 + i, false)   # rainure : en creux, sans relief
		if v > 0.01:
			Sketch.rrect(self, Rect2(r.position, Vector2(maxf(r.size.x * v, 16.0), r.size.y)), 8.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.35), Sketch.INK, Access.line_w(2.0), 95.0 + i)
		Sketch.text(self, "%d %%" % roundi(v * 100.0), Vector2(r.end.x + 16.0, r.position.y + 17.0), 18, Access.soft_col)
	# tous les boutons de la page ont le même relief V3 (avant : la moitié était à plat, sans raison visible)

	Sketch.title(self, "Partie", Vector2(0.0, 258.0), 22, ink)
	Sketch.rrect(self, SAVE_BTN, 10.0, card, Sketch.INK, lw, 100.0)
	Sketch.text_fit(self, "Sauvegardé !" if _saved_flash > 0.0 else "Sauvegarder maintenant", SAVE_BTN.get_center().x, SAVE_BTN.position.y + 31.0, 20, SAVE_BTN.size.x - 20.0, ink)
	Sketch.rrect(self, FULL_BTN, 10.0, card, Sketch.INK, lw, 102.0)
	var full_label := "Quitter le plein écran" if SaveManager.is_fullscreen() else "Plein écran"
	Sketch.text_fit(self, full_label, FULL_BTN.get_center().x, FULL_BTN.position.y + 31.0, 20, FULL_BTN.size.x - 20.0, ink)
	Sketch.rrect(self, QUAL_BTN, 10.0, card, Sketch.INK, lw, 103.0)
	var sw := 28.0 if Ui.tiroirs else 0.0   # prototype « Tiroirs » : une petite glissière à droite, le mot reste écrit
	Sketch.rrect(self, CONTRAST_BTN, 10.0, card, Sketch.INK, lw, 104.0)
	Sketch.text_fit(self, "Contraste élevé : %s" % ("oui" if Access.high_contrast else "non"), CONTRAST_BTN.get_center().x - sw, CONTRAST_BTN.position.y + 31.0, 20, CONTRAST_BTN.size.x - 20.0 - sw * 3.0, ink)
	Sketch.rrect(self, MOTION_BTN, 10.0, card, Sketch.INK, lw, 105.0)
	Sketch.text_fit(self, "Mouvements réduits : %s" % ("oui" if Access.reduced_motion else "non"), MOTION_BTN.get_center().x - sw, MOTION_BTN.position.y + 31.0, 20, MOTION_BTN.size.x - 20.0 - sw * 3.0, ink)
	Sketch.rrect(self, REGISTRE_BTN, 10.0, card, Sketch.INK, lw, 106.0)
	Sketch.text_fit(self, "Registre toujours ouvert : %s" % ("oui" if PapierFold.always_open else "non"), REGISTRE_BTN.get_center().x - sw, REGISTRE_BTN.position.y + 31.0, 20, REGISTRE_BTN.size.x - 20.0 - sw * 3.0, ink)
	if Ui.tiroirs:
		Ui.draw_switch(self, CONTRAST_BTN, Access.high_contrast)
		Ui.draw_switch(self, MOTION_BTN, Access.reduced_motion)
		Ui.draw_switch(self, REGISTRE_BTN, PapierFold.always_open)
	var q_names := ["Basse", "Moyenne", "Haute"]
	Sketch.text_fit(self, "Qualité du dessin : %s" % q_names[SaveManager.quality], QUAL_BTN.get_center().x, QUAL_BTN.position.y + 31.0, 20, QUAL_BTN.size.x - 20.0, ink)
	if SaveManager.autosave_enabled:   # le bouton n'existe qu'en partie (sur l'écran titre, on supprime depuis la liste des parties)
		var armed := _wipe_armed > 0.0
		Sketch.rrect(self, WIPE_BTN, 10.0, Access.paper(Sketch.STAMP.lerp(Sketch.CREAM, 0.7)) if armed else card, Sketch.STAMP if armed else Sketch.INK, lw, 101.0)
		Sketch.text_fit(self, "Confirmer : tout effacer ?" if armed else "Effacer cette partie", WIPE_BTN.get_center().x, WIPE_BTN.position.y + 31.0, 20, WIPE_BTN.size.x - 20.0, Access.alert_col if armed else ink)
	Sketch.para(self, "La partie est classée aux Archives toutes les 30 secondes, et à la fermeture.", Vector2(0.0, 560.0), 17, 340.0, Access.soft_col)

	Sketch.title(self, "Dossier de service", Vector2(420.0, 258.0), 22, ink)
	var lines := [
		"Âmes servies : %d" % Game.souls_served,
		"Objets restaurés : %d" % Game.jobs_done,
		"Dossiers prioritaires : %d / %d" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size()],
		"Gains cumulés : {ee} %s" % Game.ee_lifetime.format(),          # montants : icône de la monnaie, pas son nom
		"Bonus de production : {tk} %d  (×%.2f)" % [Game.tk, Game.global_mult()],
	]
	for i in lines.size():
		CurrencyIcons.text(self, lines[i], Vector2(420.0, 292.0 + i * 30.0), 19, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)
	_draw_kb_ring()
