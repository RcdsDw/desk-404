class_name MemoSlip
extends Control
## Le mot qui arrive par tube pneumatique : une petite fiche qui descend, s'écrit à la machine, puis remonte.
## Placement : en haut au centre (x 470..730), donc ni sur le bouton « Fermer » des écrans (x 736..844) ni sur
## l'horloge (x ≥ 770). Quand un écran plein est ouvert (`dock_overlay`), le mot passe dans la colonne de droite,
## sous les onglets : il ne cache alors ni le titre de l'écran, ni « Fermer », ni son contenu.

const W := 260.0
const PAD := 14.0
const FS := 17
const LH := 21.0
const REST_Y := 6.0
const TOP_X := 470.0
const SIDE_X := 1000.0
const SIDE_Y := 94.0

## true : un écran plein est ouvert, le mot se range à droite.
var dock_overlay: bool = false

var _from: String = ""
var _body: String = ""
var _typer := Typewriter.new()
var _tween: Tween
var _closing: bool = false
var _h: float = 80.0
var _lines := PackedStringArray()   # texte déjà découpé (calculé une fois par note, pas à chaque image)
var _acc_version: int = Access.version
# [etages] prototype : la place du haut. C'est TOP_X, sauf si une marque d'étage arrive dessous (FloorMarks.note_x) :
# la note se pose alors à côté (`_top_goal`), et y reste jusqu'à ce qu'elle remonte.
var _top_x: float = TOP_X
var _top_goal: float = TOP_X
var _slide: float = 0.0:          # 0 = rangé hors de l'écran, 1 = posé
	set(value):
		_slide = value
		_place()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # un clic sur la note la referme (elle ne bloque rien d'autre : invisible = pas de souris)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size = Vector2(W, 80.0)
	visible = false
	_place()


## Un clic gauche sur la note la range tout de suite (glissement court, ou d'un coup en mouvements réduits).
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and visible and not _closing:
		_closing = true
		accept_event()
		Audio.sfx("paper")
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(self, "_slide", 0.0, Access.dur(0.3)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_callback(func() -> void: visible = false)


func _rest_pos() -> Vector2:
	return Vector2(SIDE_X, SIDE_Y) if dock_overlay else Vector2(_top_x, REST_Y)


func _place() -> void:
	var rest := _rest_pos()
	position = Vector2(rest.x, lerpf(-_h - 12.0, rest.y, _slide))


## Rectangle occupé à l'écran (vide quand le mot est rangé).
func screen_rect() -> Rect2:
	if not visible:
		return Rect2()
	return Rect2(position, size)


## Hauteur de la fiche pour un texte donné (aussi utilisée par les tests).
static func height_for(from_text: String, body: String) -> float:
	var lines := CurrencyIcons.wrap_lines(body, FS, W - 2.0 * PAD)
	return PAD + (22.0 if from_text != "" else 0.0) + lines.size() * LH + PAD


func show_memo(from_text: String, body: String, hold: float = 8.0) -> void:
	_from = from_text
	_body = body
	_lines = CurrencyIcons.wrap_lines(body, FS, W - 2.0 * PAD)   # un gain s'écrit avec l'icône de sa monnaie (« {ee} +12 »)
	_h = PAD + (22.0 if from_text != "" else 0.0) + _lines.size() * LH + PAD
	size = Vector2(W, _h)
	# [etages] prototype : la note ne tombe pas sur une marque d'étage en train d'arriver, elle se pose à côté
	_top_goal = FloorMarks.note_x(TOP_X, W, REST_Y + _h) if Background.decor_progress else TOP_X
	_top_x = _top_goal
	# [etages] fin
	_typer.start(body, 0.55, 36.0, false)
	_closing = false
	if _tween:
		_tween.kill()
	visible = true
	_slide = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "_slide", 1.0, Access.dur(0.55)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(hold + body.length() / 36.0)
	_tween.tween_property(self, "_slide", 0.0, Access.dur(0.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void: visible = false)


func _process(delta: float) -> void:
	if visible:
		var typing := not _typer.done
		_typer.tick(delta)
		# [etages] prototype : une marque d'étage arrive sous la note déjà posée : la note glisse à côté, et y reste
		if Background.decor_progress and not dock_overlay:
			var want := FloorMarks.note_x(TOP_X, W, REST_Y + _h)
			if not is_equal_approx(want, TOP_X):
				_top_goal = want
			_top_x = _top_goal if Access.reduced_motion else move_toward(_top_x, _top_goal, delta * 520.0)
		# [etages] fin
		_place()
		# la fiche est immobile une fois écrite : plus de redessin (le glissement ne fait que bouger le nœud), sauf si le
		# contraste élevé vient d'être basculé
		if typing or _acc_version != Access.version:
			_acc_version = Access.version
			queue_redraw()


func _draw() -> void:
	var bg := Access.paper(Sketch.CREAM)
	draw_set_transform(Vector2(W * 0.5, 0.0), 0.0 if Access.reduced_motion else 0.012, Vector2.ONE)
	# cerne brun comme la fiche d'âme et les cartes (V3) ; la fiche reste à plat : elle glisse, elle ne se soulève pas
	Sketch.rrect(self, Rect2(-W * 0.5, 0.0, W, _h), 6.0, bg, Sketch.INK, Access.line_w(2.2), 23.0, false)
	draw_rect(Rect2(-W * 0.5 + 10.0, 0.0, W - 20.0, 4.0), Color(Sketch.ACCENT, 0.55))
	var x := -W * 0.5 + PAD
	var y := PAD + 4.0
	if _from != "":
		draw_string(Ui.title, Vector2(x, y + 8.0), _from, HORIZONTAL_ALIGNMENT_LEFT, W - 2.0 * PAD, 14, Access.accent_col)
		y += 22.0
	var left := _typer.shown
	for ln: String in _lines:
		y += LH
		if left > 0:
			CurrencyIcons.text(self, CurrencyIcons.cut(ln, left), Vector2(x, y - 5.0), FS, Access.ink_col)
		left -= ln.length() + 1
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
