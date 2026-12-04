class_name Overlay
extends Control
## Écran plein de la zone gauche (Atelier, Compétences, Dossiers, Direction, Réglages) :
## feuille de papier, titre qui s'écrit à la machine, bouton « Fermer ». Héberge une vue à Ui.VIEW_RECT.

signal closed

const CLOSE_RECT := Rect2(736.0, 26.0, 108.0, 38.0)

var title_text: String = ""
var _typer := Typewriter.new()
var _close_hover: bool = false
var _hover_t: float = 0.0
var _tween: Tween
var _closing: bool = false


func setup(title: String, view: Control) -> Overlay:
	title_text = title
	size = Vector2(880.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	view.position = Ui.VIEW_RECT.position
	add_child(view)
	return self


func open() -> void:
	if _tween:
		_tween.kill()
	_closing = false
	visible = true
	modulate.a = 0.0
	position.y = 14.0
	_typer.start(title_text, 0.3, 24.0)
	Audio.sfx("whoosh")
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_property(self, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	Audio.sfx("paper")
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 0.0, 0.18)
	_tween.tween_property(self, "position:y", 10.0, 0.18).set_trans(Tween.TRANS_SINE)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		_closing = false
		position.y = 0.0
		closed.emit())


## Ferme sans animation (quand un autre écran prend la place).
func hide_now() -> void:
	if _tween:
		_tween.kill()
	_closing = false
	visible = false
	position.y = 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_close_hover = CLOSE_RECT.has_point(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if CLOSE_RECT.has_point(event.position):
			close()
			accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_typer.tick(delta)
	_hover_t = move_toward(_hover_t, 1.0 if _close_hover else 0.0, delta * 8.0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Sketch.PAPER)
	Sketch.rrect(self, Rect2(12.0, 12.0, 856.0, 696.0), 14.0, Sketch.CREAM.lerp(Sketch.PAPER, 0.25), Sketch.INK, 3.0, 70.0)
	var typed := _typer.shown_text()
	Sketch.title(self, typed, Vector2(36.0, 58.0), 30, Sketch.INK)
	# curseur de frappe qui clignote tant que le titre s'écrit
	if not _typer.done and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4:
		var w := Ui.title.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_rect(Rect2(38.0 + w, 36.0, 3.0, 26.0), Color(Sketch.INK, 0.6))
	Sketch.line(self, Vector2(36.0, 72.0), Vector2(520.0, 72.0), Color(Sketch.INK, 0.5), 2.0, 71.0)
	var fill := Sketch.PAPER_DARK.lerp(Sketch.CREAM.lightened(0.2), _hover_t)
	Sketch.rrect(self, CLOSE_RECT, 10.0, fill, Sketch.INK, 2.4, 72.0)
	Sketch.text(self, "Fermer", Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 26.0), 20, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x)
