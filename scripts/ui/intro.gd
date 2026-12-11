class_name Intro
extends Control
## Carte de titre d'une nouvelle partie : quelques lignes tapées à la machine, puis fondu. Un clic passe.

signal finished

const LINES := [
	"BUREAU DES OBJETS TROUVÉS DE L'AU-DELÀ",
	"Stage à durée indéterminée.",
	"Poste : guichet, sous-sol. Horaires : oui.",
	"Matricule : 404.",
	"Bienvenue. On t'a gardé une chaise.",
]

var _typer := Typewriter.new()
var _line: int = 0
var _wait: float = 0.0
var _fading: bool = false


func _ready() -> void:
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_next_line()


func _next_line() -> void:
	if _line >= LINES.size():
		_wait = 1.4
		return
	_typer.start(LINES[_line], 0.5 if _line == 0 else 0.35, 20.0, _line == LINES.size() - 1)
	_line += 1


func _process(delta: float) -> void:
	if _fading:
		return
	_typer.tick(delta)
	if _typer.done:
		if _line < LINES.size():
			_wait += delta
			if _wait >= 0.5:
				_wait = 0.0
				_next_line()
		else:
			_wait -= delta
			if _wait <= 0.0:
				_leave()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_skip()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		_skip()
		get_viewport().set_input_as_handled()


## Passée d'un clic ou d'une touche : la page se tourne (un bruit de papier ; rien quand elle finit seule).
func _skip() -> void:
	if not _fading:
		Audio.sfx("paper")
	_leave()


func _leave() -> void:
	if _fading:
		return
	_fading = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, Access.dur(0.9))
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Sketch.PAPER)
	var x := 200.0
	var y := 280.0
	for i in LINES.size():
		var line_text: String = LINES[i]
		var shown := line_text
		if i == _line - 1:
			shown = _typer.shown_text()
		elif i > _line - 1:
			break
		var big := i == 0
		var fs := 30 if big else 24
		# texte secondaire en brun d'Access (≥ 4,5:1 sur PAPER, mesuré par dev/a11y_test), jamais de gris neutre
		Sketch.title(self, shown, Vector2(x, y), fs, Access.ink_col if big else Access.soft_col)
		if i == _line - 1 and not _typer.done:
			var w := Ui.title.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_rect(Rect2(x + 3.0 + w, y - fs * 0.8, 3.0, fs), Color(Access.ink_col, 0.6))
		y += 50.0 if big else 38.0
