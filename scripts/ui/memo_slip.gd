class_name MemoSlip
extends Control
## Le mot qui arrive par tube pneumatique : une petite fiche qui descend du haut, s'écrit à la machine, puis remonte.

const W := 292.0
const PAD := 14.0
const REST_Y := 6.0

var _from: String = ""
var _body: String = ""
var _typer := Typewriter.new()
var _tween: Tween
var _h: float = 80.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(478.0, -300.0)
	size = Vector2(W, 80.0)
	visible = false


func show_memo(from_text: String, body: String, hold: float = 8.0) -> void:
	_from = from_text
	_body = body
	var lines := Typewriter.wrap(Ui.body, body, 17, W - 2.0 * PAD)
	_h = PAD + (22.0 if from_text != "" else 0.0) + lines.size() * 21.0 + PAD
	size = Vector2(W, _h)
	_typer.start(body, 0.55, 36.0, false)
	if _tween:
		_tween.kill()
	visible = true
	position.y = -_h - 12.0
	_tween = create_tween()
	_tween.tween_property(self, "position:y", REST_Y, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(hold + body.length() / 36.0)
	_tween.tween_property(self, "position:y", -_h - 12.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


func _process(delta: float) -> void:
	if visible:
		_typer.tick(delta)
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(W * 0.5, 0.0), 0.012, Vector2.ONE)
	Sketch.rrect(self, Rect2(-W * 0.5, 0.0, W, _h), 6.0, Sketch.CREAM, Sketch.INK_SOFT, 2.2, 23.0)
	draw_rect(Rect2(-W * 0.5 + 10.0, 0.0, W - 20.0, 4.0), Color(Sketch.ACCENT, 0.55))
	var x := -W * 0.5 + PAD
	var y := PAD + 4.0
	if _from != "":
		draw_string(Ui.title, Vector2(x, y + 8.0), _from, HORIZONTAL_ALIGNMENT_LEFT, W - 2.0 * PAD, 13, Sketch.ACCENT)
		y += 22.0
	var left := _typer.shown
	for ln: String in Typewriter.wrap(Ui.body, _body, 17, W - 2.0 * PAD):
		y += 21.0
		if left > 0:
			draw_string(Ui.body, Vector2(x, y - 5.0), ln.substr(0, left), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Sketch.INK)
		left -= ln.length() + 1
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
