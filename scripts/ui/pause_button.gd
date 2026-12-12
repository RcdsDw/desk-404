class_name PauseButton
extends Control
## Bouton « Menu » en haut à droite (trois traits) : ouvre le menu pause, comme la touche Échap.
## Style V3, comme les onglets voisins (`PaperBox`) : aplat crème grainé, ombre douce à droite et en bas, cerne brun.
## Il s'éclaircit au survol et s'enfonce sous le doigt. Tab l'atteint (anneau de focus), Entrée l'actionne ; Espace reste
## au tapis, et la souris ne garde pas le focus.
## Sa place et sa carte : Papier.MENU_RECT et Papier.MENU_CARD (12 déc. 2026 : au-dessus du bord de la feuille, à
## distance de l'onglet Améliorations ; avant, la carte descendait sur le bord de la feuille).

signal pressed

var _hover_t: float = 0.0
var _hovering: bool = false
var _down: bool = false
var _acc_version: int = Access.version


func _init() -> void:
	custom_minimum_size = Papier.MENU_RECT.size
	size = Papier.MENU_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le grain de l'aplat se répète au lieu de s'étirer
	tooltip_text = "Menu"


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void:
		_hovering = false
		_down = false
		queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
		elif _down:
			_down = false
			release_focus.call_deferred()   # le contour de focus ne sert qu'au clavier
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				Audio.sfx("click")
				pressed.emit()
		queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		Audio.sfx("click")
		pressed.emit()
		accept_event()


func _process(delta: float) -> void:
	var target := 1.0 if _hovering else 0.0
	if not is_equal_approx(_hover_t, target):
		_hover_t = move_toward(_hover_t, target, delta * 9.0)
		queue_redraw()
	if _acc_version != Access.version:   # contraste élevé basculé : barres et cerne suivent
		_acc_version = Access.version
		queue_redraw()


func _draw() -> void:
	# la carte (Papier.MENU_CARD) : aplat crème, cerne de 2 px (3 en contraste élevé), rayon 8 ; enfoncé = à plat. Son
	# anneau de focus tient dans la prise, au-dessus du bord de la feuille.
	var sink := 1.0 if _down else 0.0
	var r := Rect2(Papier.MENU_CARD.position + Vector2(0.0, sink), Papier.MENU_CARD.size)
	var fill := Ui.hover_fill(Sketch.CREAM, _hover_t)   # survol commun à tous les boutons
	Sketch.rrect(self, r, 8.0, fill, Sketch.INK, Access.line_w(2.0), 140.0, not _down)
	if has_focus():
		Ui.focus_ring(self, r, 8.0)
	# trois barres à bouts ronds, à l'encre du texte
	var ink := Access.ink_col
	var bar_w := r.size.x - 22.0
	for k in 3:
		var y := r.get_center().y + (k - 1) * 6.0
		Sketch.rrect(self, Rect2(r.get_center().x - bar_w * 0.5, y - 1.5, bar_w, 3.0), 1.5, ink, Sketch.CLEAR, 0.0, 150.0 + k, false)
