class_name PauseButton
extends Control
## Bouton « Menu » en haut à droite (trois traits) : ouvre le menu pause, comme la touche Échap.

signal pressed

var _hover_t: float = 0.0
var _hovering: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(46.0, 42.0)
	size = Vector2(46.0, 42.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Menu (Échap)"


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hovering = true)
	mouse_exited.connect(func() -> void: _hovering = false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Audio.sfx("click")
		pressed.emit()


func _process(delta: float) -> void:
	var target := 1.0 if _hovering else 0.0
	if not is_equal_approx(_hover_t, target):
		_hover_t = move_toward(_hover_t, target, delta * 9.0)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(2.0, 3.0, size.x - 4.0, size.y - 6.0)
	Sketch.rrect(self, r, 9.0, Sketch.CREAM.lightened(0.15 * _hover_t), Sketch.INK, 2.2, 140.0)
	for k in 3:
		var y := r.position.y + 11.0 + k * 9.0
		Sketch.line(self, Vector2(r.position.x + 9.0, y), Vector2(r.end.x - 9.0, y), Sketch.INK, 2.8, 150.0 + k, 0.6)
