class_name PapierLanguette
extends Control
## La languette du registre replié (PapierFold) : ce qui reste du registre au bord droit de l'écran, dans la bande
## réservée x 1232..1280 (contrat avec le coin de la pièce, RoomCorner : rien d'important ni de cliquable dessous).
## Accrochée au bord gauche de la colonne, elle part et revient avec elle ; tout ouvert, elle n'est pas là. La souris
## qui s'y pose (ou un clic) rappelle le registre.
## Elle montre les alertes des onglets, sans un mot d'explication : la pastille brique quand quelque chose attend
## derrière un onglet (une amélioration achetable, le Registre à lire, le coffre, un objet à l'Atelier), et le tampon
## « À RÉPARER » de l'onglet Atelier, qui bat comme lui (un battement toutes les 4 s, aucun en mouvements réduits).
## La nuit, elle bleuit avec la colonne (Papier.tint).
##
## PROPOSITIONS (12 déc. 2026), une seule sera gardée : `style` « onglet » (l'intercalaire de carton du registre, son
## agrafe), « tranche » (la tranche des feuilles du registre et son onglet), « fiche » (une fiche lignée agrafée au bord,
## REGISTRE tamponné).

signal pressed

const W := 48.0                       # largeur de la bande (x 1232..1280 replié)
const STYLES := ["onglet", "tranche", "fiche"]
static var style: String = "onglet"

const LABEL := "Registre"
const LABEL_FS := 16
const FIX := "À RÉPARER"
const FIX_FS := 12

var main: Node
## Opacité (le fondu pendant le repli), composée avec la teinte de nuit.
var fade: float = 1.0:
	set(value):
		fade = value
		_tint_apply()
var _alert: bool = false
var _fix: bool = false
var _state: String = ""
var _acc: float = 1.0
var _tint: Color = Color.WHITE
var _badge: Control
var _beat: Tween


func _init() -> void:
	size = Vector2(W, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le grain du papier se répète
	_badge = Control.new()
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_badge.visible = false
	_badge.draw.connect(_paint_badge)
	add_child(_badge)


func _ready() -> void:
	_place_badge()
	# un battement toutes les 4 s, comme le tampon de l'onglet Atelier (main.gd, `_make_atelier_badge`)
	const BEAT := 0.6
	const EVERY := 4.0
	_beat = _badge.create_tween().set_loops()
	_beat.tween_method(func(k: float) -> void:
		_badge.scale = Vector2.ONE * (1.0 if Access.reduced_motion else 1.0 + 0.1 * sin(PI * k)), 0.0, 1.0, BEAT)
	_beat.tween_interval(EVERY - BEAT)
	_beat.stop()
	_badge.visibility_changed.connect(func() -> void:
		_beat.stop()
		_badge.scale = Vector2.ONE
		if _badge.is_visible_in_tree():
			_beat.play())


## La place de la languette dessinée, dans son repère (le reste de la bande est transparent à la souris).
static func tab_rect() -> Rect2:
	match style:
		"tranche":
			return Rect2(4.0, 250.0, W - 4.0, 136.0)
		"fiche":
			return Rect2(4.0, 136.0, W - 4.0, 250.0)
	return Rect2(4.0, 236.0, W - 4.0, 150.0)


## La place du tampon « À RÉPARER » (debout), dans le repère de la languette.
static func fix_rect() -> Rect2:
	match style:
		"fiche":
			return Rect2(10.0, 282.0, 32.0, 96.0)
	var t := tab_rect()
	return Rect2(10.0, t.end.y - 12.0, 32.0, 100.0)   # à cheval sur le bas de la languette, comme celui de l'Atelier sur son onglet


## Ce qui est dessiné, dans le repère de la languette : la souris s'y pose pour rappeler le registre.
func hot_rects() -> Array[Rect2]:
	var out: Array[Rect2] = [tab_rect()]
	if style == "tranche":
		out.append(Rect2(30.0, Papier.SHEET.position.y, W - 30.0, Papier.SHEET.size.y))
	if _fix:
		out.append(fix_rect())
	return out


## Vrai si le point `p` de l'écran est sur la languette.
func hit_test(p: Vector2) -> bool:
	return _has_point(p - global_position)


func _has_point(p: Vector2) -> bool:
	for r: Rect2 in hot_rects():
		if r.has_point(p):
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


## Les alertes des onglets : {pastille, réparer}. La pastille : une amélioration achetable (même sous l'onglet
## Améliorations ouvert : replié, on ne la voit plus), le Registre à lire, le coffre, un objet à l'Atelier ; « À
## RÉPARER » : le tampon de l'onglet Atelier est là.
func alerts() -> Dictionary:
	var out := {"pastille": false, "reparer": false}
	if main == null:
		return out
	var any := bool(main.get("_tab_alert"))
	if not any and String(main.get("_tab")) == "Améliorations":
		for row: Variant in main.get("_upgrade_rows"):
			var r := row as UpgradeRow
			if r != null and r.visible and Game.can_buy_equip(r.id):
				any = true
				break
	var nav_alert: Dictionary = main.get("_nav_alert")
	for k: String in nav_alert:
		if bool(nav_alert[k]):
			any = true
	var badge: Variant = main.get("_atelier_badge")
	out["pastille"] = any
	out["reparer"] = badge is Control and (badge as Control).visible
	return out


func _process(delta: float) -> void:
	if not visible:
		return
	_acc += delta
	if _acc < 0.25:
		return
	_acc = 0.0
	var a := alerts()
	_alert = bool(a["pastille"])
	_fix = bool(a["reparer"])
	var state := "%s|%s|%s|%d" % [style, _alert, _fix, Access.version]
	if state != _state:
		_state = state
		_place_badge()
		_badge.visible = _fix
		queue_redraw()
		_badge.queue_redraw()
	var t := Papier.tint()
	if not t.is_equal_approx(_tint):
		_tint = t
		_tint_apply()


## Relit tout de suite les alertes (tests, captures).
func refresh() -> void:
	_acc = 1.0
	_state = ""
	_process(0.0)


func _tint_apply() -> void:
	var t := Papier.tint()
	_tint = t
	modulate = Color(t.r, t.g, t.b, clampf(fade, 0.0, 1.0))


func _place_badge() -> void:
	var r := fix_rect()
	_badge.position = r.position
	_badge.size = r.size
	_badge.pivot_offset = r.size * 0.5


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	match style:
		"tranche":
			_draw_tranche()
		"fiche":
			_draw_fiche()
		_:
			_draw_onglet()


## Contour d'une languette accrochée à droite : coins ronds à gauche, le côté droit collé au registre.
static func _side_tab_pts(r: Rect2, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.append(Vector2(r.end.x, r.position.y))
	for i in 5:
		var a := PI * 1.5 - PI * 0.5 * i / 4.0
		out.append(Vector2(r.position.x + rad, r.position.y + rad) + Vector2(cos(a), sin(a)) * rad)
	for i in 5:
		var a := PI - PI * 0.5 * i / 4.0
		out.append(Vector2(r.position.x + rad, r.end.y - rad) + Vector2(cos(a), sin(a)) * rad)
	out.append(Vector2(r.end.x, r.end.y))
	return out


## Le papier d'une languette : aplat grainé, ombre douce, cerne d'encre sur les trois côtés libres.
func _paper_tab(r: Rect2, rad: float, fill: Color, sd: float) -> void:
	var pts := _side_tab_pts(r, rad)
	Sketch.paint(get_canvas_item(), pts, fill, Sketch.CLEAR, 0.0, true, true)
	RenderingServer.canvas_item_add_polyline(get_canvas_item(), pts, PackedColorArray([Sketch.INK]), Access.line_w(2.0), true)


## Le mot écrit debout (de bas en haut), centré en `c`.
func _vertical_title(s: String, c: Vector2, fs: int, col: Color) -> void:
	var w := Ui.title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_set_transform(c, -PI * 0.5, Vector2.ONE)
	Sketch.title(self, s, Vector2(-w * 0.5, fs * 0.36), fs, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## L'agrafe du registre (celle de la feuille, Papier.paint_back) : posée en `c`, penchée de `angle`.
func _staple(c: Vector2, angle: float) -> void:
	draw_set_transform(c, angle, Vector2.ONE)
	Sketch.rrect(self, Rect2(-10.0, -2.2, 20.0, 4.4), 1.5, Sketch.STONE, Sketch.INK, 1.2, 35.0, false)
	draw_line(Vector2(-7.0, 0.0), Vector2(7.0, 0.0), Color(Sketch.WHITE, 0.7), 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## « onglet » : l'intercalaire de carton du registre, cousin des onglets du bas ; son agrafe en haut, la marge brique.
func _draw_onglet() -> void:
	var r := tab_rect()
	_paper_tab(r, 10.0, Papier.paper(), 140.0)
	for x: float in [r.end.x - 9.0, r.end.x - 6.0]:
		draw_line(Vector2(x, r.position.y + 6.0), Vector2(x, r.end.y - 6.0), Color(Sketch.STAMP, 0.35), 1.2, true)
	_staple(Vector2(r.position.x + 24.0, r.position.y + 2.0), -0.45)
	_vertical_title(LABEL, Vector2(r.position.x + 18.0, r.get_center().y + 6.0), LABEL_FS, Papier.ink())
	if _alert:
		Papier.alert_mark(get_canvas_item(), Vector2(r.position.x + 11.0, r.position.y + 14.0))


## « tranche » : la tranche des feuilles du registre (le bord gauche de la feuille, sa marge, l'agrafe en haut), et un
## onglet qui en sort.
func _draw_tranche() -> void:
	var top := Papier.SHEET.position.y
	var bottom := Papier.SHEET.end.y
	var x0 := 30.0
	for k: int in [2, 1]:
		var o := 2.5 * float(k)
		Sketch.rrect(self, Rect2(x0 + o, top + o, W + 4.0 - x0 - o, bottom - top), 3.0, Sketch.PAPER.lerp(Sketch.PAPER_DARK, 0.3 * (k - 1)), Sketch.INK, Access.line_w(1.1), 30.0 + k, false)
	Sketch.rrect(self, Rect2(x0, top, W + 4.0 - x0, bottom - top), 3.0, Papier.paper(), Sketch.INK, Access.line_w(2.0), 33.0, true)
	for x: float in [x0 + 7.0, x0 + 10.0]:
		draw_line(Vector2(x, top + 46.0), Vector2(x, bottom - 4.0), Color(Sketch.STAMP, 0.35), 1.2, true)
	_staple(Vector2(x0 + 12.0, top + 18.0), -0.45)
	var r := tab_rect()
	var t := Rect2(r.position, Vector2(x0 + 2.0 - r.position.x, r.size.y))
	_paper_tab(t, 9.0, Papier.paper(), 141.0)
	_vertical_title(LABEL, Vector2(t.position.x + 14.0, t.get_center().y), 15, Papier.ink())
	if _alert:
		Papier.alert_mark(get_canvas_item(), Vector2(t.position.x + 10.0, t.position.y + 13.0))


## « fiche » : une fiche lignée agrafée au bord du registre, un peu penchée, REGISTRE tamponné dessus.
func _draw_fiche() -> void:
	var r := tab_rect()
	var card := Rect2(r.position.x + 2.0, r.position.y + 4.0, r.size.x - 4.0, r.size.y - 8.0)
	draw_set_transform(Vector2(card.get_center().x, card.position.y), -0.035, Vector2.ONE)
	var local := Rect2(-card.size.x * 0.5, 0.0, card.size.x, card.size.y)
	Sketch.rrect(self, local, 4.0, Papier.paper(), Sketch.INK, Access.line_w(2.0), 142.0, true)
	var y := 22.0
	while y < card.size.y - 6.0:
		draw_line(Vector2(local.position.x + 3.0, y), Vector2(local.end.x - 3.0, y), Color(Sketch.DUST_BLUE, 0.28), 1.0, true)
		y += 13.0
	draw_line(Vector2(local.position.x + 8.0, 4.0), Vector2(local.position.x + 8.0, card.size.y - 4.0), Color(Sketch.STAMP, 0.4), 1.2, true)
	if _alert:
		Papier.alert_mark(get_canvas_item(), Vector2(local.position.x + 9.0, 12.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# (Sketch.stamp pose son propre repère : son centre est dans celui de la languette)
	Sketch.stamp(self, LABEL.to_upper(), Vector2(card.get_center().x + 3.0, card.position.y + 86.0), 13, Access.stamp_col, -PI * 0.5 - 0.035)
	_staple(Vector2(card.get_center().x + 4.0, card.position.y + 3.0), -0.5)


## Le tampon « À RÉPARER », debout : sur la fiche (style « fiche »), ou sur un bout de papier crème sous la languette,
## comme celui de l'onglet Atelier.
func _paint_badge() -> void:
	var c := _badge.size * 0.5
	var angle := -PI * 0.5 - 0.03
	if style != "fiche":
		var w := Ui.title.get_string_size(FIX, HORIZONTAL_ALIGNMENT_LEFT, -1, FIX_FS).x + 18.0
		_badge.draw_set_transform(c, angle, Vector2.ONE)
		Sketch.rrect(_badge, Rect2(-w * 0.5, -12.0, w, 24.0), 4.0, Access.paper(Sketch.CREAM), Sketch.CLEAR, 0.0, 60.0, false)
		_badge.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Sketch.stamp(_badge, FIX, c, FIX_FS, Access.stamp_col, angle)
