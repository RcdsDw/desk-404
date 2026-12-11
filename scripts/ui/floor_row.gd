class_name FloorRow
extends Control
## Une ligne de l'immeuble : une « pièce » avec son niveau, sa production et son bouton d'achat.

const BTN := Rect2(216.0, 42.0, 134.0, 54.0)
const ROW_SIZE := Vector2(364.0, 108.0)
## (Les signes des mini-jeux ne sont plus sur les lignes d'étage depuis le 11 déc. 2026 : ils attendent au guichet,
## MinigameSigns et Game.minigame_signs.)
## À l'achat, les stagiaires de la ligne sautent l'un après l'autre, une petite vague (validée le 10 déc. 2026) :
## chacun part WAVE_STEP s après le précédent et son saut dure WAVE_HOP s ; la vague entière dure WAVE_T s.
const WAVE_T := 0.42
const WAVE_STEP := 0.04
const WAVE_HOP := 0.26

var index: int = 0
var _hover_btn: bool = false
var _bounce: float = 0.0   # 1 → 0 pendant la vague des stagiaires (sert d'horloge)
var _bounce_tw: Tween = null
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
	# la rangée écrit déjà le nom de la pièce : la bulle dit le bonus, puis la description (tip_bonus, Ui.TipCard)
	tooltip_text = _tip()
	Game.floor_bought.connect(_on_bought)
	_art = DrawLayer.new(_paint_row, true)
	_art.size = ROW_SIZE
	add_child(_art)
	add_child(FloorTier.new(i))   # paliers (11 déc. 2026) : le coup de tampon quand on en franchit un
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
		if _bounce_tw:
			_bounce_tw.kill()   # achats rapprochés : la vague repart du début au lieu de se battre avec la précédente
		_bounce = 1.0
		_bounce_tw = create_tween()
		_bounce_tw.tween_property(self, "_bounce", 0.0, WAVE_T)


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


## Sur une icône de monnaie : son nom ; sur le reste du bouton d'achat : rien (une bulle cacherait le prix au moment
## d'acheter) ; ailleurs : la bulle de l'étage, bonus puis description (relue à chaque survol : niveau, palier, production).
func _get_tooltip(at_position: Vector2) -> String:
	var currency := CurrencyIcons.tooltip_at(_hits, at_position)
	if currency != "":
		return currency
	if BTN.has_point(at_position):
		return ""
	tooltip_text = _tip()
	return tooltip_text


## La bulle de l'étage dessinée : le bonus en rouge, puis la description à l'encre (Ui.TipCard). Le nom d'une monnaie
## garde la bulle ordinaire.
func _make_custom_tooltip(for_text: String) -> Object:
	if for_text == "" or for_text != _tip():
		return null
	return Ui.TipCard.new(tip_bonus(), String(FloorsData.FLOORS[index]["desc"]))


## Le bonus de l'étage, une ligne courte par effet (FloorsData « bonus », « {prod} » = ce que rapporte un niveau
## aujourd'hui), puis le prochain palier (FloorTier.tip_line) une fois l'étage ouvert.
func tip_bonus() -> PackedStringArray:
	var data: Dictionary = FloorsData.FLOORS[index]
	var out := PackedStringArray()
	for b: String in data.get("bonus", []):
		var line := b
		if "{prod}" in line:
			var one := BigNum.from_float(float(data["base_prod"]) * Game.tier_mult(Game.levels[index])).mul_f(Game.extra_mult())
			line = line.replace("{prod}", one.format())
		out.append(line)
	if Game.is_unlocked(index):
		out.append(FloorTier.tip_line(Game.levels[index]))
	return out


func _tip() -> String:
	return Ui.tip_text(tip_bonus(), String(FloorsData.FLOORS[index]["desc"]))


func _paint_row(ci: CanvasItem) -> void:
	_hits.clear()
	var data: Dictionary = FloorsData.FLOORS[index]
	var ink := Sketch.INK           # cernes
	var text := Access.ink_col      # textes (plus sombres en contraste élevé)
	var unlocked := Game.is_unlocked(index)
	if Ui.tiroirs:   # prototype « Tiroirs » (proposition non validée) : la rangée est un tiroir du classeur bleu
		_paint_row_tiroir(ci, data, unlocked)
		return
	if Ui.papier != "":   # direction « papier et tampons » (variantes à choisir) : voir PapierRows
		PapierRows.paint_floor(self, ci)
		return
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
	CurrencyIcons.text(ci, "Niv. %d  ·  {ee} %s/s" % [lvl, prod.format()], Vector2(16.0, 94.0), 17, Access.soft_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)

	# stagiaires squelettes (un par niveau, jusqu'à 5) ; à l'achat, la vague : chaque saut monte de 8 px au plus et
	# retombe un peu plus vite qu'il n'est monté
	var t := (1.0 - _bounce) * WAVE_T if _bounce > 0.001 else WAVE_T
	for k in mini(lvl, 5):
		var u := clampf((t - k * WAVE_STEP) / WAVE_HOP, 0.0, 1.0)
		_skull(ci, Vector2(246.0 + k * 20.0, 24.0 - 8.0 * sin(PI * u) * (1.0 - 0.45 * u)), float(k))

	# bouton d'achat
	var btn_fill := Sketch.SAGE.lerp(Sketch.CREAM, 0.35) if afford else Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3)
	if afford:
		btn_fill = btn_fill.lightened(0.15 * _hover_t)
	Sketch.rrect(ci, BTN, 12.0, Access.paper(btn_fill), ink, Access.line_w(3.2 if afford else 1.6), 50.0 + index, false)
	var bcx := BTN.position.x + BTN.size.x * 0.5
	Sketch.text_fit(ci, ("Acheter ×%d" % count) if Game.buy_amount > 0 else ("Max ×%d" % count), bcx, BTN.position.y + 22.0, 17, BTN.size.x - 16.0, text)
	var cost_col := text if afford else Access.alert_col
	CurrencyIcons.text_fit(ci, "{ee} %s" % cost.format(), bcx, BTN.position.y + 43.0, 17, BTN.size.x - 16.0, cost_col, null, _hits)


## Prototype « Tiroirs » (Ui.tiroirs) : la rangée est un tiroir du classeur bleu de la pièce. Le texte est sur
## l'étiquette crème glissée dans la façade ; les stagiaires restent en haut à droite, sur le métal ; le bouton d'achat
## est la poignée ocre (même zone de clic `BTN`). Mêmes textes, mêmes places, mêmes tailles. Tout reste dans le rect
## de la rangée (cuisson).
func _paint_row_tiroir(ci: CanvasItem, data: Dictionary, unlocked: bool) -> void:
	var text := Access.ink_col
	var front := Rect2(3.0, 3.0, ROW_SIZE.x - 6.0, ROW_SIZE.y - 6.0)
	if not unlocked:
		# tiroir fermé à clé : métal terne, pas d'étiquette, un trou de serrure à côté des mots
		Ui.draw_drawer(ci, front, 40.0 + index, true)
		Ui.draw_keyhole(ci, Vector2(32.0, 52.0))
		var prev: Dictionary = FloorsData.FLOORS[index - 1]
		Sketch.title(ci, "Étage verrouillé", Vector2(54.0, 48.0), 19, text)
		Sketch.text(ci, "Requiert : %s niv. 1" % prev["short"], Vector2(54.0, 74.0), 17, text)
		return

	var lvl := Game.levels[index]
	var count := Game.buy_count(index)
	var cost := Game.floor_cost(index, count)
	var afford := Game.ee.gte(cost)

	Ui.draw_drawer(ci, front, 40.0 + index)
	Ui.draw_label(ci, Rect2(9.0, 9.0, 201.0, 90.0), 44.0 + index)
	Sketch.text(ci, data["short"], Vector2(17.0, 27.0), 15, Access.soft_col)
	ci.draw_multiline_string(Ui.title, Vector2(17.0, 48.0), data["name"], HORIZONTAL_ALIGNMENT_LEFT, 188.0, 16, 2, text)
	# le niveau en encre délavée, la production en encre : c'est elle qu'on lit
	var lvl_txt := "Niv. %d  ·  " % lvl
	Sketch.text(ci, lvl_txt, Vector2(17.0, 91.0), 17, Access.soft_col)
	var lvl_w := Ui.body.get_string_size(lvl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var prod := Game.floor_prod(index).mul_f(Game.extra_mult())
	CurrencyIcons.text(ci, "{ee} %s/s" % prod.format(), Vector2(17.0 + lvl_w, 91.0), 17, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)

	# stagiaires squelettes et leur vague à l'achat : inchangés
	var t := (1.0 - _bounce) * WAVE_T if _bounce > 0.001 else WAVE_T
	for k in mini(lvl, 5):
		var u := clampf((t - k * WAVE_STEP) / WAVE_HOP, 0.0, 1.0)
		_skull(ci, Vector2(246.0 + k * 20.0, 24.0 - 8.0 * sin(PI * u) * (1.0 - 0.45 * u)), float(k))

	# la poignée : ocre, gros cerne et ombre si on peut payer ; métal terne, à plat, cerne fin et prix en brique sinon
	var lift := _hover_t if afford else 0.0
	Ui.draw_handle(ci, BTN, afford, lift, 50.0 + index)
	var bcx := BTN.position.x + BTN.size.x * 0.5
	Sketch.text_fit(ci, ("Acheter ×%d" % count) if Game.buy_amount > 0 else ("Max ×%d" % count), bcx, BTN.position.y + 23.0 - lift, 17, BTN.size.x - 20.0, text)
	CurrencyIcons.text_fit(ci, "{ee} %s" % cost.format(), bcx, BTN.position.y + 44.0 - lift, 18, BTN.size.x - 20.0, text if afford else Access.alert_col, null, _hits)


## Le petit crâne d'un stagiaire : la même image V3 que dans l'Atelier (voir InternArt), centrée un peu sous `p` comme
## l'ancien dessin (crâne et mâchoire). `sd` est le rang du crâne dans la ligne : chacun penche à sa façon.
func _skull(ci: CanvasItem, p: Vector2, sd: float) -> void:
	InternArt.draw_mini(ci, p + Vector2(0.0, 2.0), int(sd))
