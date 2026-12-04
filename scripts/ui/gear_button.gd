class_name GearButton
extends Control
## Le rouage des réglages, en haut à droite : il tourne quand on le survole (et plus vite quand on insiste).

signal pressed

var _hover: bool = false
var _angle: float = 0.0
var _speed: float = 0.0
var _clicks: int = 0
var _pts: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	custom_minimum_size = Vector2(46.0, 42.0)
	size = Vector2(46.0, 42.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL   # Tab atteint le rouage ; Entrée l'actionne (Espace reste réservé au tapis)
	# contour du rouage : 10 dents carrées
	for i in 40:
		var a := TAU * i / 40.0
		var tooth := (i % 4) < 2
		var r := 15.0 if tooth else 11.5
		_pts.append(Vector2(cos(a), sin(a)) * r)


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hover = true)
	mouse_exited.connect(func() -> void: _hover = false)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_clicks += 1
		_speed = 0.0 if Access.reduced_motion else 14.0
		pressed.emit()
		release_focus()   # la souris ne garde pas le focus (Espace = tapis)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		pressed.emit()
		accept_event()


func _process(delta: float) -> void:
	var target := 2.2 if _hover and not Access.reduced_motion else 0.0
	_speed = move_toward(_speed, target, delta * 10.0)
	if absf(_speed) > 0.01:
		_angle += _speed * delta
		queue_redraw()
	elif _speed == 0.0 and not _hover:
		pass


func _draw() -> void:
	var c := size * 0.5
	if has_focus():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_arc(c, 21.0, 0.0, TAU, 32, Sketch.ACCENT.darkened(0.35), 3.0, true)
	draw_set_transform(c, _angle, Vector2.ONE)
	Sketch.shape(self, _pts, Sketch.STONE.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.2, 7.0, 0.3)
	Sketch.circle(self, Vector2.ZERO, 5.0, Sketch.PAPER_DARK, Sketch.INK, 1.8, 8.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
