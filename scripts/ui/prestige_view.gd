class_name PrestigeView
extends Control
## Le Bureau de la Direction : réincarner l'immeuble contre des Tampons Karmiques.

const BTN := Rect2(266.0, 470.0, 300.0, 60.0)

var _hover: bool = false
var _redraw_acc: float = 0.0
var _armed: float = 0.0
var _flash: float = 0.0
var _kb: int = -1   # 0 : le bouton « Signer » a le focus clavier (-1 : anneau caché)


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_armed = maxf(_armed - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_redraw_acc += delta
	if _redraw_acc >= 0.25 or _armed > 0.0 or _flash > 0.0 or _hover:   # texte presque fixe : 4 Hz au repos
		_redraw_acc = 0.0
		Sketch.redraw_tick(self, delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var res := Ui.kb_nav(event, [BTN], _kb)
		if res.y == Ui.KB_IGNORED:
			return
		accept_event()
		_kb = res.x
		if res.y >= 0:
			_sign()
		queue_redraw()
	elif event is InputEventMouseMotion:
		_hover = BTN.has_point(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_kb = -1
		if not BTN.has_point(event.position):
			return
		_sign()


## Le bouton « Signer » (souris et clavier) : 1er appui = armer, 2e = réincarner.
func _sign() -> void:
	if not Game.can_prestige():
		Audio.sfx("error")
	elif _armed <= 0.0:
		_armed = 4.0
		Audio.sfx("click")
	else:
		_armed = 0.0
		var gained := Game.prestige()
		_flash = 3.0
		Audio.sfx("stamp")
		Audio.sfx("fusion")
		if gained > 0:
			SaveManager.save_game()


func _draw() -> void:
	var ink := Sketch.INK
	var can := Game.can_prestige()
	var gain := Game.tk_preview()
	var mult_now := 1.0 + Game.tk * Game.TK_BONUS
	var mult_next := 1.0 + (Game.tk + gain) * Game.TK_BONUS

	Sketch.title(self, "Formulaire de réincarnation", Vector2(0.0, 24.0), 22, ink)
	Sketch.para(self, "Tu recommences l'immeuble de zéro. En échange, tu reçois des Tampons Karmiques : chacun ajoute +%d %% de production, pour toujours. Plus ta vie a rapporté d'Éclats d'Éther, plus tu en reçois." % roundi(Game.TK_BONUS * 100.0), Vector2(0.0, 56.0), 18, 800.0, Access.soft_col)

	# colonnes « Tu perds » / « Tu gardes »
	Sketch.rrect(self, Rect2(0.0, 100.0, 400.0, 150.0), 10.0, Sketch.CREAM, ink, 2.4, 80.0)
	Sketch.title(self, "Tu perds", Vector2(16.0, 128.0), 18, ink)
	Sketch.text(self, "Tes Éclats d'Éther\nTous tes étages et leurs niveaux\nL'objet en cours de réparation\n(sauf ce que gardent tes règles)", Vector2(16.0, 154.0), 18, ink)
	Sketch.rrect(self, Rect2(432.0, 100.0, 400.0, 150.0), 10.0, Sketch.CREAM, ink, 2.4, 81.0)
	Sketch.title(self, "Tu gardes et tu gagnes", Vector2(448.0, 128.0), 18, ink)
	Sketch.text(self, "Gardés : Poussière de nostalgie,\ncompétences, améliorations du guichet,\ndossiers restaurés\nGagnés : des Tampons Karmiques", Vector2(448.0, 154.0), 18, ink)

	# bilan chiffré
	Sketch.text(self, "Éclats d'Éther de cette vie : %s" % Game.ee_run.format(), Vector2(0.0, 296.0), 22, ink)
	Sketch.text(self, "Tampons Karmiques actuels : %d  (×%.2f)" % [Game.tk, mult_now], Vector2(0.0, 332.0), 22, ink)
	var gain_col := Access.accent_col if can else Access.soft_col
	Sketch.text(self, "Tampons à gagner maintenant : +%d  (×%.2f ensuite)" % [gain, mult_next], Vector2(0.0, 368.0), 24, gain_col)
	var note := "Calcul : (Éclats d'Éther de cette vie ÷ 1 million) ^ 0,35, arrondi à l'inférieur."
	if Game.levels[Game.F_DIRECTION] < 1:
		note = "Achète le Bureau de la Direction pour pouvoir signer."
	elif gain < 1:
		note = "Il faut au moins 1 million d'Éclats d'Éther gagnés dans cette vie pour obtenir un tampon."
	Sketch.text(self, note, Vector2(0.0, 402.0), 18, Access.soft_col)

	# bouton tampon
	var fill := Sketch.CREAM.lightened(0.2) if (_hover and can) else Sketch.CREAM
	if not can:
		fill = Sketch.PAPER_DARK
	Sketch.rrect(self, BTN, 12.0, fill, Color(ink, 1.0 if can else 0.4), 3.0, 82.0)
	var label := "Signer la réincarnation" if _armed <= 0.0 else "Confirmer : tout recommencer ?"
	Sketch.text_fit(self, label, BTN.get_center().x, BTN.position.y + 37.0, 18, BTN.size.x - 24.0, ink if can else Access.soft_col, Ui.title)
	if _kb >= 0 and has_focus():
		Ui.focus_ring(self, BTN, 12.0, 83.0)
	if _flash > 0.0:
		Sketch.stamp(self, "RÉINCARNÉ", Vector2(416.0, 580.0), 34, Access.alert_col, -0.08)
