class_name FloorRow
extends Control
## Une ligne de l'immeuble : une « pièce » avec son niveau, sa production et son bouton d'achat.

const BTN := Rect2(216.0, 42.0, 134.0, 54.0)
const ROW_SIZE := Vector2(364.0, 108.0)

var index: int = 0
var _hover_btn: bool = false
var _bounce: float = 0.0
var _hover_t: float = 0.0
var _acc: float = 0.0
var _key: String = ""
var _art: DrawLayer   # le dessin de la ligne : cuit en texture en rendu logiciel (1 quad au lieu de ~40 primitives)
var _hits: Array = []   # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol


func setup(i: int) -> void:
	index = i
	custom_minimum_size = ROW_SIZE
	size = ROW_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var data: Dictionary = FloorsData.FLOORS[i]
	tooltip_text = "%s\n\n%s" % [data["name"], data["desc"]]
	Game.floor_bought.connect(_on_bought)
	_art = DrawLayer.new(_paint_row, true)
	_art.size = ROW_SIZE
	add_child(_art)
	visibility_changed.connect(func() -> void: _hover_btn = false)   # pas de survol « collé » quand la ligne se cache


func _process(delta: float) -> void:
	if not visible:
		return
	var prev_h := _hover_t
	_hover_t = move_toward(_hover_t, 1.0 if _hover_btn else 0.0, delta * 9.0)
	_acc += delta
	# Redessin seulement quand quelque chose change : le dessin crayonné coûte cher (et plus encore en rendu logiciel).
	if _hover_t != prev_h or _bounce > 0.001:
		if _acc >= 0.033 or (_bounce <= 0.001 and is_equal_approx(_hover_t, 1.0 if _hover_btn else 0.0)):
			_acc = 0.0
			_art.queue_redraw()
	elif _acc >= 0.2:
		_acc = 0.0
		var key := _state_key()
		if key != _key:
			_key = key
			_art.queue_redraw()


## Signature de ce qui est affiché (les textes et l'état « achetable »).
func _state_key() -> String:
	if not Game.is_unlocked(index):
		return "locked|%d" % Access.version
	var count := Game.buy_count(index)
	var cost := Game.floor_cost(index, count)
	# Access.version : le contraste élevé basculé redessine la ligne (textes et cernes)
	return "%d|%d|%s|%s|%s|%d" % [Game.levels[index], count, Game.ee.gte(cost), cost.format(), Game.floor_prod(index).mul_f(Game.extra_mult()).format(), Access.version]


func _on_bought(i: int) -> void:
	if i == index and not Access.reduced_motion:
		_bounce = 1.0
		create_tween().tween_property(self, "_bounce", 0.0, 0.3)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var inside := BTN.has_point(event.position)
		if inside != _hover_btn:
			_hover_btn = inside
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if inside else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if BTN.has_point(event.position):
			if Game.buy(index, Game.buy_count(index)):
				Audio.sfx("buy")
			else:
				Audio.sfx("error")


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_btn = false


## Sur une icône de monnaie : son nom ; ailleurs : la fiche de l'étage.
func _get_tooltip(at_position: Vector2) -> String:
	var currency := CurrencyIcons.tooltip_at(_hits, at_position)
	return currency if currency != "" else tooltip_text


func _paint_row(ci: CanvasItem) -> void:
	_hits.clear()
	var data: Dictionary = FloorsData.FLOORS[index]
	var ink := Sketch.INK           # cernes
	var text := Access.ink_col      # textes (plus sombres en contraste élevé)
	var unlocked := Game.is_unlocked(index)
	var room_fill := Access.paper(Sketch.CREAM) if unlocked else Sketch.PAPER_DARK   # verrouillé : le creux des boutons au repos
	# pièce ouverte : carte en relief comme les lignes d'Améliorations ; étage verrouillé : à plat
	Sketch.rrect(ci, Rect2(3.0, 3.0, ROW_SIZE.x - 6.0, ROW_SIZE.y - 6.0), 10.0, room_fill, ink, Access.line_w(2.6), 40.0 + index, unlocked)

	if not unlocked:
		var prev: Dictionary = FloorsData.FLOORS[index - 1]
		Sketch.title(ci, "Étage verrouillé", Vector2(16.0, 40.0), 19, Access.soft_col)
		Sketch.text(ci, "Requiert : %s niv. 1" % prev["short"], Vector2(16.0, 68.0), 17, Access.soft_col)
		return

	var lvl := Game.levels[index]
	var count := Game.buy_count(index)
	var cost := Game.floor_cost(index, count)
	var afford := Game.ee.gte(cost)

	Sketch.text(ci, data["short"], Vector2(16.0, 26.0), 15, Access.soft_col)
	ci.draw_multiline_string(Ui.title, Vector2(16.0, 48.0), data["name"], HORIZONTAL_ALIGNMENT_LEFT, 196.0, 16, 2, text)
	var prod := Game.floor_prod(index).mul_f(Game.extra_mult())
	CurrencyIcons.text(ci, "Niv. %d  ·  {ee} +%s /s" % [lvl, prod.format()], Vector2(16.0, 94.0), 17, Access.soft_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)

	# stagiaires squelettes (un par niveau, jusqu'à 5)
	for k in mini(lvl, 5):
		_skull(ci, Vector2(246.0 + k * 20.0, 24.0 - _bounce * 5.0 * (1.0 if k % 2 == 0 else 0.6)), float(k))

	# bouton d'achat
	var btn_fill := Sketch.SAGE.lerp(Sketch.CREAM, 0.35) if afford else Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3)
	if afford:
		btn_fill = btn_fill.lightened(0.15 * _hover_t)
	Sketch.rrect(ci, BTN, 12.0, Access.paper(btn_fill), ink, Access.line_w(3.2 if afford else 1.6), 50.0 + index, false)
	var bcx := BTN.position.x + BTN.size.x * 0.5
	Sketch.text_fit(ci, ("Acheter ×%d" % count) if Game.buy_amount > 0 else ("Max ×%d" % count), bcx, BTN.position.y + 22.0, 17, BTN.size.x - 16.0, text)
	var cost_col := text if afford else Access.alert_col
	CurrencyIcons.text_fit(ci, "{ee} %s" % cost.format(), bcx, BTN.position.y + 43.0, 17, BTN.size.x - 16.0, cost_col, null, _hits)


## Le petit crâne d'un stagiaire : la même image V3 que dans l'Atelier (voir InternArt), centrée un peu sous `p` comme
## l'ancien dessin (crâne et mâchoire). `sd` est le rang du crâne dans la ligne : chacun penche à sa façon.
func _skull(ci: CanvasItem, p: Vector2, sd: float) -> void:
	InternArt.draw_mini(ci, p + Vector2(0.0, 2.0), int(sd))
