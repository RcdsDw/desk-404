class_name Overlay
extends Control
## Écran plein de la zone gauche (Atelier, Compétences, Dossiers, Direction, Réglages) :
## feuille de papier, titre qui s'écrit à la machine, bouton « Fermer ». Héberge une vue à Ui.VIEW_RECT.

signal closed

const CLOSE_RECT := Rect2(716.0, 24.0, 128.0, 42.0)
const TITLE_X := 36.0
const TITLE_MAX_W := 660.0       # le titre se réduit (30 → 22 px) pour ne jamais toucher « Fermer »

var title_text: String = ""
var title_fs: int = 30
## false : pas de fond de papier sur toute la zone, la feuille flotte sur ce qu'il y a derrière (écran d'accueil, où
## l'écran n'est pas calé sur la zone gauche du bureau).
var backdrop: bool = true:
	set(value):
		backdrop = value
		queue_redraw()
var _typer := Typewriter.new()
var _close_hover: bool = false
var _hover_t: float = 0.0
var _tween: Tween
var _closing: bool = false
var _frame_layer: DrawLayer
var _title_layer: DrawLayer
var _acc_version: int = Access.version


func setup(title: String, view: Control) -> Overlay:
	title_text = title
	title_fs = 30
	while title_fs > 22 and Ui.title.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_fs).x > TITLE_MAX_W:
		title_fs -= 2
	size = Vector2(880.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_frame_layer = DrawLayer.new(_paint_frame, true)
	_frame_layer.size = size
	add_child(_frame_layer)
	_title_layer = DrawLayer.new(_paint_title)
	_title_layer.size = size
	add_child(_title_layer)
	view.position = Ui.VIEW_RECT.position
	add_child(view)
	return self


func open() -> void:
	if _tween:
		_tween.kill()
	_closing = false
	visible = true
	modulate.a = 0.0
	position.y = 0.0 if Access.reduced_motion else 14.0
	_typer.start(title_text, 0.3, 24.0)
	Audio.sfx("whoosh")
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, Access.dur(0.25))
	_tween.tween_property(self, "position:y", 0.0, Access.dur(0.3)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	Audio.sfx("paper")
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 0.0, Access.dur(0.18))
	_tween.tween_property(self, "position:y", 0.0 if Access.reduced_motion else 10.0, Access.dur(0.18)).set_trans(Tween.TRANS_SINE)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		_closing = false
		position.y = 0.0
		closed.emit())


## Vrai pendant le fondu de fermeture (l'écran est encore visible mais il s'en va).
func is_closing() -> bool:
	return _closing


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


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_close_hover = false   # sinon « Fermer » reste éclairci quand la souris sort vite


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	var typing := not _typer.done
	_typer.tick(delta)
	var target := 1.0 if _close_hover else 0.0
	var fading := not is_equal_approx(_hover_t, target)
	_hover_t = move_toward(_hover_t, target, delta * 8.0)
	if typing or fading:   # le titre n'est redessiné que pendant la frappe ou le survol de « Fermer »
		_title_layer.queue_redraw()
	if _acc_version != Access.version:   # contraste élevé basculé (depuis les Réglages eux-mêmes) : cadre et titre suivent
		_acc_version = Access.version
		_title_layer.queue_redraw()
		_frame_layer.queue_redraw()


func _draw() -> void:
	if backdrop:
		draw_rect(Rect2(Vector2.ZERO, size), Ui.CABINET if Ui.tiroirs else Sketch.PAPER)   # prototype « Tiroirs » : le bleu du classeur


## Cadre de la feuille : dessiné une seule fois.
func _paint_frame(ci: CanvasItem) -> void:
	Sketch.rrect(ci, Rect2(12.0, 12.0, 856.0, 696.0), 14.0, Sketch.CREAM.lerp(Sketch.PAPER, 0.25), Sketch.INK, Access.line_w(3.0), 70.0)
	if Ui.tiroirs:
		# prototype « Tiroirs » : le titre est sur l'étiquette d'un porte-étiquette ocre, comme sur un tiroir
		var tw := Ui.title.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_fs).x
		var holder := Rect2(22.0, 22.0, tw + 32.0, 50.0)
		Sketch.rrect(ci, holder, 9.0, Sketch.GOLD, Sketch.INK, Access.line_w(2.0), 71.0, false)
		Sketch.rrect(ci, holder.grow(-5.0), 5.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(1.2), 71.0, false)
		return
	Sketch.line(ci, Vector2(36.0, 72.0), Vector2(520.0, 72.0), Color(Sketch.INK, 0.5), Access.line_w(2.0), 71.0)


## Titre tapé à la machine et bouton « Fermer » (animés).
func _paint_title(ci: CanvasItem) -> void:
	var typed := _typer.shown_text()
	Sketch.title(ci, typed, Vector2(TITLE_X, 58.0), title_fs, Access.ink_col)
	# curseur de frappe qui clignote tant que le titre s'écrit
	if not _typer.done and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4:
		var w := Ui.title.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, title_fs).x
		ci.draw_rect(Rect2(38.0 + w, 36.0, 3.0, 26.0), Color(Sketch.INK, 0.6))
	if Ui.tiroirs:   # prototype « Tiroirs » : « Fermer » est une poignée ocre, comme les boutons d'achat
		Ui.draw_handle(ci, CLOSE_RECT, true, _hover_t, 72.0)
		Sketch.text_fit(ci, "Fermer", CLOSE_RECT.position.x + CLOSE_RECT.size.x * 0.5, CLOSE_RECT.position.y + 28.0 - _hover_t, 20, CLOSE_RECT.size.x - 24.0, Access.ink_col)
		return
	var fill := Ui.hover_fill(Sketch.PAPER_DARK, _hover_t)   # « Fermer » : survol commun, plus de plaque blanche
	Sketch.rrect(ci, CLOSE_RECT, 10.0, fill, Sketch.INK, Access.line_w(2.4), 72.0)
	Sketch.text_fit(ci, "Fermer", CLOSE_RECT.position.x + CLOSE_RECT.size.x * 0.5, CLOSE_RECT.position.y + 28.0, 20, CLOSE_RECT.size.x - 20.0, Access.ink_col)
