class_name PaperButton
extends Control
## Gros bouton « papier » des menus (titre, pause) : s'éclaircit au survol, s'enfonce au clic, deux lignes possibles.

signal pressed

var text: String = ""
var subtitle: String = ""
var font_size: int = 24
var disabled: bool = false
var accent: bool = false          # mise en avant (bouton principal)
var danger: bool = false          # actions destructrices (teinte rouge passé)

var _hover_t: float = 0.0
var _hovering: bool = false
var _down: bool = false


func _init(label: String = "", sub: String = "") -> void:
	text = label
	subtitle = sub
	custom_minimum_size = Vector2(340.0, 56.0)
	size = Vector2(340.0, 56.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL   # Tab / flèches puis Entrée ou Espace ; la souris ne garde pas le focus (voir _gui_input)


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(func() -> void:
		_hovering = true
		if not disabled:
			Audio.sfx("hover"))
	mouse_exited.connect(func() -> void:
		_hovering = false
		_down = false)


func set_label(label: String, sub: String = "") -> void:
	text = label
	subtitle = sub
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		Audio.sfx("click")
		pressed.emit()
		accept_event()
		return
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


func _process(delta: float) -> void:
	var target := 1.0 if (_hovering and not disabled) else 0.0
	if not is_equal_approx(_hover_t, target):
		_hover_t = move_toward(_hover_t, target, delta * 9.0)
		queue_redraw()


func _draw() -> void:
	var ink := Sketch.INK if not disabled else Access.soft_col
	var fill := Sketch.CREAM
	if accent:
		fill = Sketch.ACCENT.lerp(Sketch.CREAM, 0.72)
	elif danger:
		fill = Sketch.STAMP.lerp(Sketch.CREAM, 0.82)
	if disabled:
		fill = Sketch.PAPER_DARK
	fill = fill.lightened(0.12 * _hover_t)
	var lift := (-2.0 * _hover_t + (2.0 if _down else 0.0)) * (0.0 if Access.reduced_motion else 1.0)
	var r := Rect2(3.0, 3.0 + lift, size.x - 6.0, size.y - 8.0)
	Sketch.rrect(self, r, 12.0, fill, Sketch.INK if not disabled else Sketch.INK_SOFT, Access.line_w(2.6 if not disabled else 1.4), 120.0 + text.length())
	if has_focus() and not disabled:
		Sketch.rrect(self, r.grow(2.0), 13.0, Sketch.CLEAR, Sketch.ACCENT.darkened(0.35), 3.0, 130.0, false)
	var max_w: float = r.size.x - 24.0
	var cx: float = r.position.x + r.size.x * 0.5
	if subtitle == "":
		var fs: int = Sketch.fit_size(Ui.title, text, font_size, max_w)
		Sketch.text_fit(self, text, cx, r.position.y + r.size.y * 0.5 + fs * 0.36, font_size, max_w, ink, Ui.title)
	else:
		Sketch.text_fit(self, text, cx, r.position.y + 26.0, font_size, max_w, ink, Ui.title)
		Sketch.text_fit(self, subtitle, cx, r.position.y + 48.0, 16, max_w, Access.soft_col, Ui.body)
