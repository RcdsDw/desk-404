class_name EndingView
extends Control
## L'ouverture du coffre : révélation lettre par lettre, choix final, épilogue, puis générique (fin « Traverser »).
## Plein écran, au-dessus de tout. Clic : finir la ligne, puis passer à la suite.

signal finished

enum S { SCENES, CHOICE, EPILOGUE, CREDITS }

const MARGIN_X := 180.0
const TEXT_W := 920.0
const DOOR_RECT := Rect2(180.0, 360.0, 440.0, 150.0)
const DIRECTOR_RECT := Rect2(660.0, 360.0, 440.0, 150.0)

var start_at: String = "scenes"      # "scenes" (depuis la révélation) ou "choice" (reprendre la décision)

var _state: S = S.SCENES
var _story: Array = []
var _scene_i: int = 0
var _queue: Array[Dictionary] = []
var _qi: int = 0
var _done: Array[Dictionary] = []
var _typer := Typewriter.new()
var _choice_typer := Typewriter.new()
var _pause: float = 0.0
var _await_click: bool = false
var _alpha: float = 1.0
var _busy: bool = false
var _hover: String = ""
var _chosen: String = ""
var _credits_y: float = 720.0
var _credits_total: float = 0.0
var _credits_end: bool = false
var _t: float = 0.0
var _cursor: Vector2 = Vector2.ZERO
# Couleurs du texte : Access.ink_col (encre) et Access.soft_col (texte secondaire brun, ≥ 4,5:1 sur PAPER, mesuré par
# dev/a11y_test) ; elles suivent le contraste élevé. Jamais de gris neutre.


func _ready() -> void:
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, Access.dur(0.9))
	Audio.duck(true)
	if start_at == "choice":
		_enter_choice()
	else:
		_story = EndingData.SCENES
		_begin_scene(0)


# --- Récit ---------------------------------------------------------------------

func _begin_scene(i: int) -> void:
	_scene_i = i
	_queue = []
	_done = []
	_qi = 0
	_await_click = false
	var sc: Dictionary = _story[i]
	if not String(sc.get("title", "")).is_empty():
		_queue.append({"text": String(sc["title"]), "kind": "title"})
	for line: String in sc.get("lines", []):
		_queue.append({"text": line, "kind": "line"})
	if _queue.is_empty():
		_await_click = true
		return
	_start_current()


func _start_current() -> void:
	var q: Dictionary = _queue[_qi]
	var last := _qi == _queue.size() - 1
	var speed := 16.0 if q["kind"] == "title" else 28.0
	_typer.start(q["text"], 0.5 if _qi == 0 else 0.0, speed, last)
	_pause = 0.0


func _tick_story(delta: float) -> void:
	if _await_click or _queue.is_empty():
		return
	if not _typer.done:
		_typer.tick(delta)
		if _typer.done:
			_pause = 0.9 if _queue[_qi]["kind"] == "title" else 0.75
		return
	_pause -= delta
	if _pause <= 0.0:
		_done.append(_queue[_qi])
		_qi += 1
		if _qi >= _queue.size():
			_await_click = true
		else:
			_start_current()


func _next_scene() -> void:
	if _busy:
		return
	Audio.sfx("paper")   # la page se tourne (au clic ou à la touche du joueur, comme l'ouverture passée)
	if _scene_i + 1 < _story.size():
		_busy = true
		var tw := create_tween()
		tw.tween_property(self, "_alpha", 0.0, Access.dur(0.35))
		tw.tween_callback(func() -> void: _begin_scene(_scene_i + 1))
		tw.tween_property(self, "_alpha", 1.0, Access.dur(0.35))
		tw.tween_callback(func() -> void: _busy = false)
		return
	match _state:
		S.SCENES:
			_enter_choice()
		S.EPILOGUE:
			if _chosen == "door":
				_enter_credits()
			else:
				_leave()


# --- Choix ---------------------------------------------------------------------

func _enter_choice() -> void:
	_state = S.CHOICE
	_busy = false
	_alpha = 1.0
	_choice_typer.start(String(EndingData.CHOICE["prompt"]), 0.6, 24.0, true)


func _choose(choice: String) -> void:
	_chosen = choice
	Game.choose_ending(choice)
	_state = S.EPILOGUE
	var lines: Array = EndingData.EPILOGUE_DOOR if choice == "door" else EndingData.EPILOGUE_DIRECTOR
	_story = [{"title": "", "lines": lines}]
	Audio.sfx("stamp")
	_begin_scene(0)


# --- Générique -----------------------------------------------------------------

func _enter_credits() -> void:
	_state = S.CREDITS
	_alpha = 1.0
	_credits_y = 740.0
	_credits_end = false
	_credits_total = 120.0 + EndingData.CREDITS.size() * 104.0 + 90.0


func _leave() -> void:
	if _busy:
		return
	_busy = true
	Audio.duck(false)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, Access.dur(0.8))
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())


# --- Entrées -------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = ""
		if _state == S.CHOICE and _choice_typer.done:
			if DOOR_RECT.has_point(event.position):
				_hover = "door"
			elif DIRECTOR_RECT.has_point(event.position):
				_hover = "director"
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	_advance(event.position)


## Clavier : Espace, Entrée ou flèche droite avancent ; 1 et 2 choisissent la porte ou le Directeur.
func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var ek := event as InputEventKey
	var code: int = ek.keycode
	# AZERTY : la rangée du haut donne « & é » sans Maj ; on lit alors la position physique de la touche.
	if ek.physical_keycode == KEY_1 or ek.physical_keycode == KEY_2:
		code = ek.physical_keycode
	match code:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT:
			_advance(Vector2(-1.0, -1.0))
		KEY_1:
			if _state == S.CHOICE and _choice_typer.done:
				_choose("door")
		KEY_2:
			if _state == S.CHOICE and _choice_typer.done:
				_choose("director")
		_:
			return
	get_viewport().set_input_as_handled()


func _advance(pos: Vector2) -> void:
	match _state:
		S.SCENES, S.EPILOGUE:
			if _await_click:
				_next_scene()
			elif not _typer.done:
				_typer.finish()
				_pause = 0.5
			else:
				_pause = 0.0
		S.CHOICE:
			if not _choice_typer.done:
				_choice_typer.finish()
			elif DOOR_RECT.has_point(pos):
				_choose("door")
			elif DIRECTOR_RECT.has_point(pos):
				_choose("director")
		S.CREDITS:
			if _credits_end:
				if not _busy:
					Audio.sfx("paper")   # le générique se referme
				_leave()


func _process(delta: float) -> void:
	_t += delta
	match _state:
		S.SCENES, S.EPILOGUE:
			_tick_story(delta)
		S.CHOICE:
			_choice_typer.tick(delta)
		S.CREDITS:
			if not _credits_end:
				_credits_y -= 44.0 * delta
				if _credits_y + _credits_total < 380.0:
					_credits_end = true
	queue_redraw()


# --- Dessin --------------------------------------------------------------------

func _c(col: Color) -> Color:
	return Color(col, col.a * _alpha)


func _block(text: String, shown: int, font: Font, fs: int, col: Color, y: float) -> float:
	var left := shown
	for ln: String in Typewriter.wrap(font, text, fs, TEXT_W):
		y += font.get_height(fs) * 0.98
		if left > 0:
			var part := ln.substr(0, left)
			draw_string(font, Vector2(MARGIN_X, y - 5.0), part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _c(col))
			_cursor = Vector2(MARGIN_X + font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 3.0, y - 5.0)
		left -= ln.length() + 1
	return y


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Sketch.PAPER)
	match _state:
		S.SCENES, S.EPILOGUE:
			_draw_story()
		S.CHOICE:
			_draw_choice()
		S.CREDITS:
			_draw_credits()


func _draw_story() -> void:
	var y := 150.0
	for q: Dictionary in _done:
		y = _draw_q(q, q["text"].length(), y, false)
	if _qi < _queue.size():
		y = _draw_q(_queue[_qi], _typer.shown, y, true)
	if _await_click and fmod(_t, 1.4) < 0.9:
		Sketch.text(self, "Clique pour continuer", Vector2(0.0, 690.0), 18, _c(Access.soft_col), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _draw_q(q: Dictionary, shown: int, y: float, current: bool) -> float:
	var is_title: bool = q["kind"] == "title"
	var fs := 30 if is_title else 22
	var col := Access.ink_col if (is_title or current) else Access.ink_col.lerp(Sketch.PAPER, 0.2)
	var y2 := _block(q["text"], shown, Ui.title, fs, col, y)
	if current and not _typer.done and fmod(_t, 0.7) < 0.4:
		draw_rect(Rect2(_cursor.x, _cursor.y - fs * 0.8, 3.0, fs), _c(Color(Access.ink_col, 0.6)))
	return y2 + (26.0 if is_title else 16.0)


func _draw_choice() -> void:
	var prompt := String(EndingData.CHOICE["prompt"])
	var y := _block(prompt, _choice_typer.shown, Ui.title, 28, Access.ink_col, 160.0)
	if _choice_typer.done:
		_draw_choice_card(DOOR_RECT, EndingData.CHOICE["door"], _hover == "door")
		_draw_choice_card(DIRECTOR_RECT, EndingData.CHOICE["director"], _hover == "director")
	elif fmod(_t, 0.7) < 0.4:
		draw_rect(Rect2(_cursor.x, _cursor.y - 22.0, 3.0, 28.0), Color(Access.ink_col, 0.6))
	if y > 330.0:
		pass


func _draw_choice_card(r: Rect2, d: Dictionary, hover: bool) -> void:
	var fill := Sketch.CREAM.lightened(0.25) if hover else Sketch.CREAM
	var lift := 4.0 if (hover and not Access.reduced_motion) else 0.0
	Sketch.rrect(self, Rect2(r.position + Vector2(0.0, -lift), r.size), 12.0, Access.paper(fill), Sketch.INK, Access.line_w(3.0), 140.0 + r.position.x)
	Sketch.title(self, String(d["label"]), Vector2(r.position.x + 24.0, r.position.y + 48.0 - lift), 25, Access.ink_col)
	var hint_y := r.position.y + 84.0 - lift
	for ln: String in Typewriter.wrap(Ui.body, String(d["hint"]), 19, r.size.x - 48.0):
		draw_string(Ui.body, Vector2(r.position.x + 24.0, hint_y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Access.soft_col)
		hint_y += 24.0


func _draw_credits() -> void:
	var y := _credits_y
	Sketch.title(self, "Desk 404", Vector2(0.0, y), 54, Access.ink_col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	y += 120.0
	for e: Dictionary in EndingData.CREDITS:
		Sketch.text(self, String(e["role"]), Vector2(0.0, y), 22, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		Sketch.title(self, String(e["name"]), Vector2(0.0, y + 34.0), 28, Access.ink_col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		y += 104.0
	y += 40.0
	Sketch.title(self, String(EndingData.AUTHOR_LINE), Vector2(0.0, y), 24, Access.ink_col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if _credits_end and fmod(_t, 1.4) < 0.9:
		Sketch.text(self, "Clique pour revenir au guichet", Vector2(0.0, 690.0), 18, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, size.x)
