class_name FloorRow
extends Control
## Une ligne de l'immeuble : une « pièce » avec son niveau, sa production et son bouton d'achat.

const BTN := Rect2(216.0, 42.0, 134.0, 54.0)
const ROW_SIZE := Vector2(364.0, 108.0)
## Mini-jeux : un petit signe (pile de feuilles à la Direction, fiche qui dépasse aux Archives) apparaît sur la ligne
## toutes les SIGN_EVERY âmes servies une fois l'étage acheté ; un clic ouvre le mini-jeu. Jamais sur un minuteur.
## Le compteur n'est pas sauvegardé : il repart de zéro au chargement.
const SIGN_EVERY := 15
const SIGN_RECT := Rect2(120.0, 0.0, 46.0, 34.0)   # à droite de « 3e étage », au-dessus du nom de la pièce
## À l'achat, les stagiaires de la ligne sautent l'un après l'autre, une petite vague (validée le 10 déc. 2026) :
## chacun part WAVE_STEP s après le précédent et son saut dure WAVE_HOP s ; la vague entière dure WAVE_T s.
const WAVE_T := 0.42
const WAVE_STEP := 0.04
const WAVE_HOP := 0.26

signal minigame_requested(kind: String)

var index: int = 0
var _hover_btn: bool = false
var _bounce: float = 0.0   # 1 → 0 pendant la vague des stagiaires (sert d'horloge)
var _bounce_tw: Tween = null
var _hover_t: float = 0.0
var _acc: float = 0.0
var _key: String = ""
var _art: DrawLayer   # le dessin de la ligne : cuit en texture en rendu logiciel (1 quad au lieu de ~40 primitives)
var _hits: Array = []   # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol
var sign_ready: bool = false
var _toward: int = 0     # âmes servies depuis le dernier signe (hors sauvegarde)
var _sign: _Sign


func setup(i: int) -> void:
	index = i
	custom_minimum_size = ROW_SIZE
	size = ROW_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var data: Dictionary = FloorsData.FLOORS[i]
	# la rangée écrit déjà le nom de la pièce : la bulle n'ajoute que sa description, en lignes courtes
	tooltip_text = Ui.wrap_tip(String(data["desc"]))
	Game.floor_bought.connect(_on_bought)
	_art = DrawLayer.new(_paint_row, true)
	_art.size = ROW_SIZE
	add_child(_art)
	add_child(FloorTier.new(i))   # paliers (11 déc. 2026) : le prochain, ce qu'il donne, et son coup de tampon
	visibility_changed.connect(func() -> void: _hover_btn = false)   # pas de survol « collé » quand la ligne se cache
	if minigame_kind() != "":
		_sign = _Sign.new()
		_sign.kind = minigame_kind()
		_sign.position = SIGN_RECT.position
		_sign.size = SIGN_RECT.size
		_sign.visible = false
		_sign.tooltip_text = "Une pile de formulaires attend ton tampon." if _sign.kind == "formulaires" else "Une fiche s'est égarée dans les tiroirs."
		_sign.pressed.connect(_on_sign_pressed)
		add_child(_sign)
		Game.soul_served.connect(_on_soul_served)


## Sorte du signe de mini-jeu de la ligne : plus aucune depuis le 11 déc. 2026, les signes attendent au guichet
## (MinigameSigns, Game.minigame_signs). Le code du signe de ligne (_Sign) ne sert plus : à retirer après la fusion.
func minigame_kind() -> String:
	return ""


func _on_soul_served(_reward: BigNum, _info: Dictionary) -> void:
	if sign_ready or Game.levels[index] < 1:
		return
	_toward += 1
	if _toward >= SIGN_EVERY:
		sign_ready = true
		_sign.show_sign()


func _on_sign_pressed() -> void:
	if not sign_ready:
		return
	sign_ready = false
	_toward = 0
	_sign.visible = false
	Audio.sfx("paper")
	minigame_requested.emit(minigame_kind())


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
## d'acheter) ; ailleurs : la description de l'étage.
func _get_tooltip(at_position: Vector2) -> String:
	var currency := CurrencyIcons.tooltip_at(_hits, at_position)
	if currency != "":
		return currency
	return "" if BTN.has_point(at_position) else tooltip_text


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


## Le signe dessiné du mini-jeu : une pile de formulaires (Direction) ou une fiche qui dépasse d'un tiroir (Archives).
class _Sign extends Control:
	signal pressed
	var kind: String = ""
	var _k: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func show_sign() -> void:
		visible = true
		_k = 1.0 if Access.reduced_motion else 0.0
		if not Access.reduced_motion:
			create_tween().tween_method(func(v: float) -> void:
				_k = v
				queue_redraw(), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 18.0)
		draw_set_transform(c, 0.0, Vector2.ONE * lerpf(0.45, 0.85, _k))
		var ink := Sketch.INK
		var w := Access.line_w(1.6)
		if kind == "formulaires":
			for k in 3:   # trois feuilles en pile, la dernière tamponnée
				var r := Rect2(-17.0 + k * 3.0, -14.0 - k * 4.0, 30.0, 30.0)
				Sketch.rrect(self, r, 2.0, Sketch.CREAM, ink, w, 90.0 + k, false)
			draw_line(Vector2(-6.0, -16.0), Vector2(14.0, -16.0), Color(ink, 0.5), 1.2)
			draw_line(Vector2(-6.0, -10.0), Vector2(10.0, -10.0), Color(ink, 0.5), 1.2)
			Sketch.circle(self, Vector2(6.0, -1.0), 5.5, Sketch.CLEAR, Color(Sketch.STAMP, 0.9), 1.8, 94.0)
		else:
			Sketch.rrect(self, Rect2(-14.0, -17.0, 26.0, 26.0), 2.0, Sketch.CREAM, ink, w, 95.0, false)   # la fiche qui dépasse
			draw_rect(Rect2(-8.0, -17.0, 10.0, 5.0), Color(Sketch.STAMP, 0.85))   # son onglet rouge
			draw_line(Vector2(-9.0, -6.0), Vector2(7.0, -6.0), Color(ink, 0.5), 1.2)
			Sketch.rrect(self, Rect2(-21.0, 1.0, 42.0, 16.0), 3.0, Sketch.WOOD_LIGHT, ink, w, 96.0, false)   # le tiroir
			Sketch.rrect(self, Rect2(-6.0, 7.0, 12.0, 4.0), 2.0, Sketch.GOLD, ink, 1.0, 97.0, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
