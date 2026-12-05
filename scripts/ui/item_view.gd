class_name ItemView
extends Control
## Icône d'un objet perdu, dessinée « au crayon », avec son nom en dessous.
## Statique : aucun mouvement propre (seul le tapis porte l'objet). Le survol éclaircit l'icône et affiche le nom.
## Redessin uniquement quand l'état change (aucun _process).

signal pressed

const TILT := 0.08
## Trait « à la main » plus doux que l'encre pure.
const _LN := Color("#4b4843")

var item_id: int = 0:
	set(value):
		if value == item_id:
			return   # rien ne change : pas de redessin
		item_id = value
		_invalidate()
var dim: bool = false:
	set(value):
		if value == dim:
			return   # rien ne change : pas de redessin
		dim = value
		self_modulate = Color(1, 1, 1, 0.35 if dim else 1.0)
		_sync_layer()
var show_label: bool = true:
	set(value):
		if value == show_label:
			return   # rien ne change : pas de redessin
		show_label = value
		queue_redraw()
var label_on_hover: bool = false:
	set(value):
		if value == label_on_hover:
			return   # rien ne change : pas de redessin
		label_on_hover = value
		queue_redraw()
var broken: bool = false:
	set(value):
		if value == broken:
			return   # rien ne change : pas de redessin
		broken = value
		_invalidate()
var special: bool = false:
	set(value):
		if value == special:
			return   # rien ne change : pas de redessin
		special = value
		_invalidate()

## Flash de « mauvais objet » (0..1) : dessiné par l'ItemView, indépendant du survol (ne touche pas à `modulate`).
var flash: float = 0.0:
	set(value):
		if is_equal_approx(value, flash):
			return   # rien ne change : pas de redessin
		flash = value
		_sync_layer()
		queue_redraw()

## PERF : les objets du tapis activent ce mode. Quand `Sketch.bake_static` est vrai (rendu logiciel ou qualité <= 1), l'icône est
## cuite UNE fois dans une texture (BakedLayer) : l'objet coûte 1 quad par image au lieu de ~15 formes rasterisées. Les calques
## de survol / flash / étiquette restent dessinés par-dessus en vectoriel. Sinon, ou en headless, rien ne change (dessin vectoriel).
var bake_cache: bool = false:
	set(value):
		if value == bake_cache:
			return
		bake_cache = value
		_invalidate()
var _baked: bool = false
var _layer: BakedLayer = null
var _bake_pending: bool = false
var _bake_src: bool = false   # vrai pour l'instance interne dessinée dans la texture cuite (détail riche, gratuit : dessiné une fois)

const LABEL_FS := 14
const LABEL_MAX_W := 128.0   # < 132 (pas minimal entre deux objets) : deux plaquettes voisines ne se touchent jamais
const LABEL_BOTTOM := 124.0

var _hovering: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(120, 130)
	size = Vector2(120, 130)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_entered() -> void:
	_hovering = true   # léger éclaircissement dessiné dans _draw, rien ne bouge
	_sync_layer()
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovering = false
	_sync_layer()
	queue_redraw()


## Changement d'état de l'icône : redessin vectoriel immédiat (repli) et, en mode `bake_cache`, nouvelle cuisson (une par image au plus).
func _invalidate() -> void:
	_baked = false
	queue_redraw()
	if _layer != null:
		_layer.queue_free()
		_layer = null
	if bake_cache and not _bake_pending and is_inside_tree():
		_bake_pending = true
		_rebuild_bake.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE and bake_cache and _layer == null and not _bake_pending:
		_bake_pending = true
		_rebuild_bake.call_deferred()


func _rebuild_bake() -> void:
	_bake_pending = false
	if not bake_cache or _layer != null or not is_inside_tree() or not BakedLayer.available():
		return
	var layer := BakedLayer.new(_make_art.bind(item_id, broken, special), Vector2(120.0, 130.0))
	layer.show_behind_parent = true   # l'icône cuite passe sous le survol / flash / étiquette dessinés par le parent
	layer.baked.connect(_on_layer_baked.bind(layer))
	_layer = layer
	add_child(layer)
	_sync_layer()


static func _make_art(id: int, br: bool, sp: bool) -> Control:
	var a := ItemView.new()
	a._bake_src = true
	a.item_id = id
	a.broken = br
	a.special = sp
	a.show_label = false
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a


func _on_layer_baked(layer: BakedLayer) -> void:
	if layer != _layer:
		return
	_baked = true
	queue_redraw()   # le parent cesse de dessiner l'icône


## Survol = léger éclaircissement, flash = teinte rouge : appliqués à la texture cuite par `modulate` (le dessin vectoriel le fait lui-même).
func _sync_layer() -> void:
	if _layer == null:
		return
	var m := Color(1, 1, 1, 0.35 if dim else 1.0)
	if _hovering:
		m = Color(m.r * 1.12, m.g * 1.12, m.b * 1.10, m.a)
	if flash > 0.01:
		m = Color(m.r, m.g * (1.0 - 0.35 * flash), m.b * (1.0 - 0.35 * flash), m.a)
	_layer.modulate = m


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()


## Polygone adouci : les angles des petites formes sont arrondis (découpe de coins), les grandes courbes restent telles quelles.
func _sh(pts: PackedVector2Array, fill: Color = Sketch.CLEAR, stroke: Color = Sketch.INK, w: float = 2.5, sd: float = 1.0, amp: float = 1.2, closed: bool = true, relief: bool = true) -> void:
	var p := pts
	if pts.size() >= 3 and pts.size() <= 12:
		p = _chaikin(pts, closed)
	Sketch.shape(self, p, fill, stroke, w, sd, amp, closed, relief)


func _chaikin(pts: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var n := pts.size()
	var out := PackedVector2Array()
	if closed:
		for i in n:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			if a.distance_to(b) < 0.01:
				continue
			out.append(a.lerp(b, 0.1))
			out.append(a.lerp(b, 0.9))
	else:
		out.append(pts[0])
		for i in n - 1:
			var a2 := pts[i]
			var b2 := pts[i + 1]
			if i > 0:
				out.append(a2.lerp(b2, 0.1))
			if i < n - 2:
				out.append(a2.lerp(b2, 0.9))
		out.append(pts[n - 1])
	if out.size() < 3:
		return pts
	return out


## Rectangle arrondi : rayon minimal proportionnel à la taille (coins jamais secs).
func _rd(r: Rect2, rad: float, fill: Color = Sketch.CLEAR, stroke: Color = Sketch.INK, w: float = 2.5, sd: float = 1.0, relief: bool = true) -> void:
	Sketch.rrect(self, r, maxf(rad, minf(r.size.x, r.size.y) * 0.2), fill, stroke, w, sd, relief)


func _draw() -> void:
	if not _baked:   # icône cuite en texture : le parent ne dessine plus que survol / flash / étiquette
		if _bake_src:
			var old := Sketch.detail
			Sketch.detail = Sketch.bake_detail()   # détail riche : dessiné une seule fois
			_draw_art()
			Sketch.detail = old
		else:
			_draw_art()
	_draw_overlay()


func _draw_art() -> void:
	var tilt: float = TILT if broken else 0.0
	# ombre au sol douce (3 ellipses empilées)
	draw_set_transform(Vector2(size.x * 0.5, 58.0), 0.0, Vector2.ONE)
	draw_colored_polygon(Sketch.ellipse_pts(Vector2(0, 47), 36.0, 7.0, 16), Color(Sketch.INK, 0.05))
	draw_colored_polygon(Sketch.ellipse_pts(Vector2(0, 47), 30.0, 5.5, 14), Color(Sketch.INK, 0.07))
	draw_colored_polygon(Sketch.ellipse_pts(Vector2(1, 47), 22.0, 3.5, 12), Color(Sketch.INK, 0.09))
	draw_set_transform(Vector2(size.x * 0.5, 58.0), tilt, Vector2.ONE)
	match item_id:
		0: _draw_ball()
		1: _draw_music_box()
		2: _draw_watch()
		3: _draw_letter()
		4: _draw_medal()
		5: _draw_feather()
		6: _draw_key()
		7: _draw_sprout()
		8: _draw_jar()
		9: _draw_balloon()
		10: _draw_top()
		11: _draw_umbrella()
		12: _draw_corkscrew()
		13: _draw_frame()
		14: _draw_scarf()
		15: _draw_vinyl()
		16: _draw_mug()
		17: _draw_ticket()
		18: _draw_cup()
		19: _draw_diploma()
		20: _draw_hat()
		21: _draw_pin()
		22: _draw_badge()
		23: _draw_hourglass()
		24: _draw_suitcase()
		25: _draw_lotto()
		26: _draw_candle()
		27: _draw_map()
		28: _draw_cone()
		29: _draw_monkey()
		30: _draw_whistle()
		31: _draw_partyhat()
		32: _draw_puppet()
		33: _draw_snowglobe()
		34: _draw_pinwheel()
		35: _draw_cards()
		36: _draw_bouquet()
		37: _draw_oddglove()
		38: _draw_alarm()
		39: _draw_teddy()
		40: _draw_pipe()
		41: _draw_diary()
		42: _draw_chocbox()
		43: _draw_slipper()
		44: _draw_sword()
		45: _draw_cardcrown()
		46: _draw_monocle()
		47: _draw_signet()
		48: _draw_novel()
		49: _draw_waxseal()
		50: _draw_palette()
		51: _draw_arms()
		52: _draw_horseshoe()
		53: _draw_clover()
		54: _draw_paperstar()
		55: _draw_globe()
		56: _draw_boarding()
		57: _draw_nest()
		58: _draw_bottle()
		59: _draw_anchor()
		100: _draw_pocketwatch()
		101: _draw_score()
		102: _draw_tennis()
		103: _draw_compass()
		104: _draw_kite()
		105: _draw_notebook()
		106: _draw_telescope()
		107: _draw_can()
		108: _draw_glove()
		109: _draw_thimble()
		110: _draw_nose()
		111: _draw_camera()
		112: _draw_harmonica()
		113: _draw_ring()
		114: _draw_torch()
	_draw_touch()
	if broken:
		_draw_cracks()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if special:
		for k in 24:
			var a0: float = TAU * k / 24.0
			draw_arc(Vector2(size.x * 0.5, 58.0), 56.0, a0, a0 + TAU / 40.0, 4, Color(Sketch.GOLD, 0.6), 2.0, true)


## Calques légers au-dessus de l'icône : survol, flash d'erreur, étiquette (jamais cuits : ils changent).
func _draw_overlay() -> void:
	if _hovering and not _baked:
		Sketch.rrect(self, Rect2(8.0, 6.0, size.x - 16.0, 104.0), 14.0, Color(1.0, 1.0, 0.95, 0.16), Sketch.CLEAR, 0.0, 3.0, false)
	if flash > 0.01:
		Sketch.rrect(self, Rect2(8.0, 6.0, size.x - 16.0, 104.0), 14.0, Color(Sketch.STAMP, 0.38 * flash), Sketch.CLEAR, 0.0, 4.0, false)
	if show_label:
		var label: String = ""
		if item_id >= 0 and item_id < ItemsData.ITEMS.size():
			label = ItemsData.ITEMS[item_id]["name"]
		elif item_id >= 100:
			label = _dossier_item_name(item_id)
		var la: float = (1.0 if _hovering else 0.0) if label_on_hover else 1.0
		if label != "" and la > 0.01:
			_draw_label(label, la)


## Étiquette : texte graphite avec un léger contour clair sous l'objet, texte graphite 14 px (contraste ≥ 7:1), 2 lignes au plus.
## Largeur bornée à LABEL_MAX_W (< 120) : deux étiquettes voisines (pas ≥ 132 px) ne se touchent jamais.
func _draw_label(label: String, alpha: float) -> void:
	var lines := label_lines(label)
	var rect := label_rect(lines, size.x)
	var halo := Color(Access.paper(Sketch.CREAM), alpha)
	var ink := Color(Access.text_col(Sketch.INK), alpha)
	if flash > 0.01:
		ink = Color(Sketch.STAMP.darkened(0.4), alpha)
	var y := rect.position.y + 3.0
	for ln: String in lines:
		y += 17.0
		var pos := Vector2(rect.position.x, y - 3.0)
		draw_string_outline(Ui.body, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, LABEL_FS, 4, halo)
		draw_string(Ui.body, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, LABEL_FS, ink)


static func label_lines(label: String) -> PackedStringArray:
	return Typewriter.wrap(Ui.body, label, LABEL_FS, LABEL_MAX_W - 8.0)


## Rectangle de la plaquette (dans le repère de l'objet), utilisé aussi par les tests.
static func label_rect(lines: PackedStringArray, item_w: float) -> Rect2:
	var w := 0.0
	for ln: String in lines:
		w = maxf(w, Ui.body.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS).x)
	w = minf(w + 8.0, LABEL_MAX_W)
	var h := lines.size() * 17.0 + 6.0
	return Rect2((item_w - w) * 0.5, LABEL_BOTTOM - h, w, h)


func _dossier_item_name(id: int) -> String:
	var path := "res://scripts/data/dossiers_data.gd"
	if not ResourceLoader.exists(path):
		return ""
	var d = load(path)
	if d == null:
		return ""
	var r = d.by_id(id)
	if r is Dictionary:
		return str(r.get("item_name", ""))
	return ""


func _rot(pts: PackedVector2Array, ang: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p.rotated(ang))
	return out


func _rr(r: Rect2, rad: float, ang: float) -> PackedVector2Array:
	return _rot(Sketch.rrect_pts(r, rad, 2), ang)


func _draw_cracks() -> void:
	var main := PackedVector2Array([Vector2(-8, -36), Vector2(2, -22), Vector2(-6, -10), Vector2(6, 2), Vector2(-2, 14), Vector2(8, 28)])
	draw_polyline(main, _LN, 2.2, true)
	draw_polyline(PackedVector2Array([Vector2(2, -22), Vector2(14, -18), Vector2(20, -8)]), _LN, 1.6, true)
	draw_polyline(PackedVector2Array([Vector2(-6, -10), Vector2(-18, -6), Vector2(-24, 4)]), _LN, 1.6, true)
	# éclat manquant
	_sh(PackedVector2Array([Vector2(26, -32), Vector2(38, -26), Vector2(30, -18)]), Sketch.PAPER_DARK, Sketch.INK, 1.8, 77.0, 0.3)


func _draw_ball() -> void:
	Sketch.circle(self, Vector2.ZERO, 38.0, Sketch.SAGE.lerp(Sketch.GOLD, 0.5), Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2(-50, 0), 38.0, -0.85, 0.85, 16, _LN, 2.2, true)
	draw_arc(Vector2(50, 0), 38.0, PI - 0.85, PI + 0.85, 16, _LN, 2.2, true)
	_arc_hatch(Vector2.ZERO, 29.0, 36.0, 0.3, 1.3, 6)


func _draw_music_box() -> void:
	# couvercle ouvert (derrière) avec son miroir
	var lid := PackedVector2Array([Vector2(-34, -3), Vector2(-28, -25), Vector2(30, -25), Vector2(36, -3)])
	_sh(lid, Sketch.WOOD_LIGHT, Sketch.INK, 2.5, 2.0)
	_rd(Rect2(-22, -21, 44, 14), 2.0, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.6), Sketch.INK_SOFT, 1.3, 11.0)
	_shine(Vector2(-16, -18), Vector2(-8, -18), 1.5)
	# pieds
	_rd(Rect2(-34, 36, 10, 7), 2.0, Sketch.WOOD_DARK, Sketch.INK, 1.8, 12.0)
	_rd(Rect2(24, 36, 10, 7), 2.0, Sketch.WOOD_DARK, Sketch.INK, 1.8, 13.0)
	# corps avec panneau marqueté
	_rd(Rect2(-38, -3, 76, 41), 4.0, Sketch.WOOD, Sketch.INK, 2.5, 3.0)
	_rd(Rect2(-30, 6, 60, 26), 2.0, Sketch.CLEAR, Sketch.WOOD_DARK, 1.6, 4.0)
	_sh(PackedVector2Array([Vector2(0, 11), Vector2(8, 19), Vector2(0, 27), Vector2(-8, 19)]), Sketch.WOOD_LIGHT, Sketch.WOOD_DARK, 1.3, 14.0, 0.2)
	_hatch(Vector2(-27, 10), Vector2(-27, 28), 5, Vector2(5, 3), Color(Sketch.WOOD_DARK, 0.5))
	# fermoir doré
	_rd(Rect2(-5, -8, 10, 12), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 15.0)
	draw_circle(Vector2(0, -2), 1.6, _LN)
	# manivelle
	Sketch.line(self, Vector2(38, 20), Vector2(46, 20), _LN, 2.5, 5.0, 0.3)
	Sketch.line(self, Vector2(46, 20), Vector2(46, 30), _LN, 2.5, 6.0, 0.3)
	Sketch.circle(self, Vector2(46, 32), 3.5, Sketch.GOLD, Sketch.INK, 2.0, 7.0)
	# notes de musique
	_sh(Sketch.ellipse_pts(Vector2(12, -33), 5.5, 4.0, 12), Sketch.INK, Sketch.INK, 1.5, 8.0, 0.2)
	Sketch.line(self, Vector2(17, -33), Vector2(17, -49), _LN, 2.2, 9.0, 0.2)
	Sketch.line(self, Vector2(17, -49), Vector2(26, -43), _LN, 2.2, 10.0, 0.2)
	_sh(Sketch.ellipse_pts(Vector2(-18, -32), 4.5, 3.4, 10), Sketch.INK, Sketch.INK, 1.2, 16.0, 0.2)
	Sketch.line(self, Vector2(-14, -32), Vector2(-14, -45), _LN, 2.0, 17.0, 0.2)


func _draw_watch() -> void:
	var c := Vector2(0, 6)
	# anneau et couronne
	Sketch.circle(self, Vector2(0, -42), 8.0, Sketch.CLEAR, Sketch.INK, 3.0, 2.0)
	_rd(Rect2(-5, -37, 10, 8), 2.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	# boîtier et cadran
	Sketch.circle(self, c, 38.0, Sketch.GOLD, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, c, 30.0, Sketch.CREAM, Sketch.INK, 2.0, 5.0)
	# graduations
	for k in 4:
		var a: float = k * PI * 0.5
		var dir := Vector2(sin(a), -cos(a))
		Sketch.line(self, c + dir * 23.0, c + dir * 28.0, _LN, 2.2, 6.0 + k, 0.2)
	# aiguilles arrêtées à 14h12 : heure 66°, minute 72°
	var ha: float = deg_to_rad(66.0)
	var ma: float = deg_to_rad(72.0)
	Sketch.line(self, c, c + Vector2(sin(ha), -cos(ha)) * 15.0, _LN, 3.0, 11.0, 0.2)
	Sketch.line(self, c, c + Vector2(sin(ma), -cos(ma)) * 23.0, _LN, 2.2, 12.0, 0.2)
	Sketch.circle(self, c, 2.5, Sketch.INK, Sketch.INK, 1.0, 13.0)


func _draw_letter() -> void:
	# face avant : timbre, cachet et adresse
	_rd(Rect2(-44, -28, 88, 58), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	_hatch(Vector2(-40, 27), Vector2(40, 27), 14, Vector2(3, -5), Color(Sketch.INK, 0.14))
	_rd(Rect2(20, -23, 19, 23), 1.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.8, 2.0)
	Sketch.circle(self, Vector2(29.5, -13), 5.0, Sketch.CREAM, Sketch.INK_SOFT, 1.3, 3.0)
	Sketch.circle(self, Vector2(12, -6), 9.0, Sketch.CLEAR, Color(Sketch.INK_SOFT, 0.8), 1.4, 4.0)
	Sketch.line(self, Vector2(-6, -12), Vector2(3, -12), Sketch.INK_SOFT, 1.3, 5.0, 0.3)
	Sketch.line(self, Vector2(-6, -6), Vector2(2, -6), Sketch.INK_SOFT, 1.3, 6.0, 0.3)
	Sketch.line(self, Vector2(-34, 4), Vector2(6, 4), _LN, 1.8, 7.0, 0.4)
	Sketch.line(self, Vector2(-34, 12), Vector2(12, 12), Sketch.INK_SOFT, 1.6, 8.0, 0.4)
	Sketch.line(self, Vector2(-34, 20), Vector2(-4, 20), Sketch.INK_SOFT, 1.6, 9.0, 0.4)
	# petit coeur-sceau en coin
	_sh(PackedVector2Array([Vector2(-34, -20), Vector2(-26, -20), Vector2(-24, -14), Vector2(-30, -8), Vector2(-36, -14)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.35), Sketch.INK, 1.4, 10.0, 0.2)


func _draw_medal() -> void:
	var left := PackedVector2Array([Vector2(-26, -46), Vector2(-10, -46), Vector2(12, -6), Vector2(-4, -6)])
	var right := PackedVector2Array([Vector2(26, -46), Vector2(10, -46), Vector2(-12, -6), Vector2(4, -6)])
	_sh(left, Sketch.DUST_BLUE, Sketch.INK, 2.5, 1.0)
	_sh(right, Sketch.DUST_BLUE, Sketch.INK, 2.5, 2.0)
	var c := Vector2(0, 14)
	Sketch.circle(self, c, 30.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, c, 23.0, Sketch.CLEAR, Sketch.INK, 1.5, 4.0)
	var star := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + i * PI / 5.0
		var r: float = 16.0 if i % 2 == 0 else 7.0
		star.append(c + Vector2(cos(ang), sin(ang)) * r)
	_sh(star, Sketch.CREAM, Sketch.INK, 2.0, 5.0, 0.5)


func _draw_feather() -> void:
	var p0 := Vector2(-32, 44)
	var p1 := Vector2(34, -44)
	var dir := (p1 - p0).normalized()
	var nrm := dir.orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 11:
		var u: float = i / 10.0
		var t: float = 0.2 + 0.8 * u
		var w: float = 15.0 * sin(PI * pow(u, 0.7))
		var ax: Vector2 = p0.lerp(p1, t)
		left.append(ax + nrm * w)
		right.append(ax - nrm * w)
	# les pointes (largeur 0) sont déjà dans `left` : on les retire de `right` pour éviter des doublons
	right = right.slice(1, right.size() - 1)
	right.reverse()
	var outline := PackedVector2Array()
	outline.append_array(left)
	outline.append_array(right)
	_sh(outline, Sketch.ACCENT.lerp(Sketch.CREAM, 0.6), Sketch.INK, 2.5, 1.0)
	# barbes (toutes), plus marquées côté ombre (hachures)
	for i in range(1, 10):
		var u2: float = i / 10.0
		var ax2: Vector2 = p0.lerp(p1, 0.2 + 0.8 * u2)
		var w2: float = 15.0 * sin(PI * pow(u2, 0.7))
		var tip := dir * 6.0
		Sketch.line(self, ax2, ax2 + nrm * w2 * 0.9 + tip, Color(_LN, 0.55), 1.1, 2.0 + i, 0.2)
		Sketch.line(self, ax2, ax2 - nrm * w2 * 0.9 + tip, Color(_LN, 0.85), 1.3, 20.0 + i, 0.2)
	# fente dans le vexille (silhouette de plume)
	var fa: Vector2 = p0.lerp(p1, 0.2 + 0.8 * 0.62)
	var fw: float = 15.0 * sin(PI * pow(0.62, 0.7))
	draw_line(fa + nrm * fw, fa + nrm * fw * 0.3 + dir * 4.0, Sketch.PAPER, 2.5, true)
	draw_line(fa + nrm * fw, fa + nrm * fw * 0.3 + dir * 4.0, Color(_LN, 0.6), 1.0, true)
	# rachis et calamus nu, bout encré
	Sketch.line(self, p0 - dir * 12.0, p1, _LN, 2.5, 3.0, 0.4)
	Sketch.line(self, p0 - dir * 13.0, p0 - dir * 8.0, Sketch.INK, 3.5, 4.0, 0.1)


func _draw_key() -> void:
	# panneton à encoches (derrière la tige)
	_sh(PackedVector2Array([Vector2(3, 20), Vector2(22, 20), Vector2(22, 29), Vector2(14, 29), Vector2(14, 33), Vector2(22, 33), Vector2(22, 44), Vector2(3, 44)]), Sketch.GOLD, Sketch.INK, 2.5, 3.0, 0.5)
	# tige avec bagues
	_rd(Rect2(-5, -12, 10, 56), 3.0, Sketch.GOLD, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-8, -4, 16, 5), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 2.0)
	_rd(Rect2(-8, 8, 16, 5), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 6.0)
	# anneau trilobé percé
	for q in [Vector2(-17, -30), Vector2(17, -30), Vector2(0, -44)]:
		Sketch.circle(self, q, 6.0, Sketch.GOLD, Sketch.INK, 2.0, 7.0 + q.x)
	Sketch.circle(self, Vector2(0, -28), 18.0, Sketch.GOLD, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, Vector2(0, -28), 7.0, Sketch.CREAM, Sketch.INK, 2.0, 5.0)
	_arc_hatch(Vector2(0, -28), 11.0, 16.0, 0.1, 1.4, 5)


func _draw_sprout() -> void:
	# tige (sous les feuilles)
	Sketch.line(self, Vector2(0, 24), Vector2(0, -22), Sketch.SAGE.darkened(0.35), 4.0, 1.0, 0.8)
	# feuilles
	var leaf_l := PackedVector2Array([Vector2(0, -4), Vector2(-12, -24), Vector2(-32, -28), Vector2(-40, -14), Vector2(-22, -2)])
	var leaf_r := PackedVector2Array([Vector2(0, -16), Vector2(12, -36), Vector2(30, -42), Vector2(40, -28), Vector2(24, -16)])
	_sh(leaf_l, Sketch.SAGE, Sketch.INK, 2.5, 2.0)
	_sh(leaf_r, Sketch.SAGE, Sketch.INK, 2.5, 3.0)
	# tertre de terre
	var mound := PackedVector2Array()
	for i in 13:
		var a: float = PI * i / 12.0
		mound.append(Vector2(-40.0 + 80.0 * i / 12.0, 42.0 - 24.0 * sin(a)))
	_sh(mound, Sketch.WOOD_DARK, Sketch.INK, 2.5, 4.0)


func _draw_pocketwatch() -> void:
	var c := Vector2(0, 8)
	var chain := Sketch.STONE.darkened(0.2)
	draw_polyline(PackedVector2Array([Vector2(0, -38), Vector2(-14, -44), Vector2(-30, -40), Vector2(-40, -26), Vector2(-36, -12)]), chain, 3.0, true)
	Sketch.circle(self, Vector2(0, -38), 7.0, Sketch.CLEAR, Sketch.INK, 3.0, 2.0)
	_rd(Rect2(-5, -34, 10, 7), 2.0, Sketch.STONE, Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, c, 34.0, Sketch.STONE, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, c, 27.0, Sketch.CREAM, Sketch.INK, 2.0, 5.0)
	for k in 12:
		var a: float = k * PI / 6.0
		var dir := Vector2(sin(a), -cos(a))
		var l: float = 5.0 if k % 3 == 0 else 2.5
		Sketch.line(self, c + dir * (25.0 - l), c + dir * 25.0, _LN, 1.8, 6.0 + k, 0.0)
	var ha: float = deg_to_rad(66.0)
	var ma: float = deg_to_rad(72.0)
	Sketch.line(self, c, c + Vector2(sin(ha), -cos(ha)) * 13.0, _LN, 3.0, 21.0, 0.2)
	Sketch.line(self, c, c + Vector2(sin(ma), -cos(ma)) * 21.0, _LN, 2.2, 22.0, 0.2)
	Sketch.circle(self, c, 2.5, Sketch.INK, Sketch.INK, 1.0, 23.0)


func _draw_score() -> void:
	var left := PackedVector2Array([Vector2(-36, -42), Vector2(8, -42), Vector2(0, -26), Vector2(14, -10), Vector2(4, 6), Vector2(16, 22), Vector2(6, 42), Vector2(-36, 42)])
	_sh(left, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	var right := PackedVector2Array([Vector2(24, -28), Vector2(42, -34), Vector2(44, 12), Vector2(30, 18), Vector2(34, -4)])
	_sh(right, Sketch.CREAM, Sketch.INK, 2.5, 2.0)
	for k in 4:
		var y: float = -20.0 + k * 7.0
		Sketch.line(self, Vector2(-30, y), Vector2(-4, y), Sketch.INK_SOFT, 1.2, 3.0 + k, 0.3)
	_sh(Sketch.ellipse_pts(Vector2(-22, -6), 4.0, 3.0, 10), Sketch.INK, Sketch.INK, 1.0, 8.0, 0.1)
	Sketch.line(self, Vector2(-18, -6), Vector2(-18, -26), _LN, 1.8, 9.0, 0.2)
	_sh(Sketch.ellipse_pts(Vector2(-8, -13), 4.0, 3.0, 10), Sketch.INK, Sketch.INK, 1.0, 10.0, 0.1)
	Sketch.line(self, Vector2(-4, -13), Vector2(-4, -31), _LN, 1.8, 11.0, 0.2)
	for k in 3:
		var y2: float = 4.0 + k * 7.0
		Sketch.line(self, Vector2(-30, y2), Vector2(4, y2 + 2.0 * k), Sketch.INK_SOFT, 1.2, 12.0 + k, 0.3)
	Sketch.line(self, Vector2(30, -14), Vector2(38, -14), Sketch.INK_SOFT, 1.2, 15.0, 0.2)
	Sketch.line(self, Vector2(34, -6), Vector2(40, -6), Sketch.INK_SOFT, 1.2, 16.0, 0.2)


func _draw_tennis() -> void:
	var ball := Sketch.SAGE.lerp(Sketch.GOLD, 0.6)
	Sketch.circle(self, Vector2(0, 4), 36.0, ball, Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2(-48, 4), 36.0, -0.8, 0.8, 16, _LN, 2.2, true)
	draw_arc(Vector2(48, 4), 36.0, PI - 0.8, PI + 0.8, 16, _LN, 2.2, true)
	# marques de dents
	for k in 3:
		var p := Vector2(14 + k * 9, -24 + k * 9)
		Sketch.line(self, p, p + Vector2(5, -3), _LN, 1.8, 3.0 + k, 0.1)
		Sketch.line(self, p + Vector2(-3, 4), p + Vector2(3, 6), _LN, 1.8, 6.0 + k, 0.1)
	Sketch.circle(self, Vector2(-8, 4), 2.0, Sketch.INK_SOFT, Sketch.INK_SOFT, 1.0, 9.0)
	Sketch.circle(self, Vector2(-14, 12), 1.6, Sketch.INK_SOFT, Sketch.INK_SOFT, 1.0, 10.0)


func _draw_compass() -> void:
	var c := Vector2(0, 6)
	Sketch.circle(self, Vector2(0, -34), 6.0, Sketch.CLEAR, Sketch.INK, 3.0, 1.0)
	Sketch.circle(self, c, 36.0, Sketch.GOLD, Sketch.INK, 2.5, 2.0)
	Sketch.circle(self, c, 29.0, Sketch.CREAM, Sketch.INK, 2.0, 3.0)
	for k in 4:
		var a: float = k * PI * 0.5
		var dir := Vector2(sin(a), -cos(a))
		Sketch.line(self, c + dir * 22.0, c + dir * 27.0, _LN, 2.0, 4.0 + k, 0.1)
	var north := PackedVector2Array([Vector2(0, -22), Vector2(5, 0), Vector2(-5, 0)])
	var south := PackedVector2Array([Vector2(0, 22), Vector2(5, 0), Vector2(-5, 0)])
	var ang: float = 0.6
	var n2 := _rot(north, ang)
	var s2 := _rot(south, ang)
	for i in 3:
		n2[i] += c
		s2[i] += c
	_sh(n2, Sketch.STAMP.lerp(Sketch.CREAM, 0.35), Sketch.INK, 1.8, 5.0, 0.3)
	_sh(s2, Sketch.STONE, Sketch.INK, 1.8, 6.0, 0.3)
	# fêlure du verre
	draw_polyline(PackedVector2Array([Vector2(-20, -14), Vector2(-8, -6), Vector2(-12, 6), Vector2(2, 14), Vector2(0, 28)]), _LN, 1.8, true)
	draw_polyline(PackedVector2Array([Vector2(-8, -6), Vector2(4, -12)]), _LN, 1.4, true)


func _draw_kite() -> void:
	var body := PackedVector2Array([Vector2(0, -46), Vector2(26, -14), Vector2(0, 20), Vector2(-26, -14)])
	var wing_r := PackedVector2Array([Vector2(0, -46), Vector2(26, -14), Vector2(0, 20)])
	_sh(body, Sketch.DUST_BLUE, Sketch.INK, 2.5, 1.0)
	_sh(wing_r, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.4), Sketch.CLEAR, 0.0, 1.0)
	Sketch.line(self, Vector2(0, -46), Vector2(0, 20), _LN, 1.8, 2.0, 0.3)
	Sketch.line(self, Vector2(-26, -14), Vector2(26, -14), _LN, 1.8, 3.0, 0.3)
	var tail := PackedVector2Array([Vector2(0, 20), Vector2(-8, 28), Vector2(6, 36), Vector2(-6, 44), Vector2(4, 50)])
	draw_polyline(tail, _LN, 2.0, true)
	for k in 2:
		var p: Vector2 = tail[2 + k]
		var bow := PackedVector2Array([p, p + Vector2(-8, -4), p + Vector2(-8, 4)])
		var bow2 := PackedVector2Array([p, p + Vector2(8, -4), p + Vector2(8, 4)])
		_sh(bow, Sketch.ACCENT.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.5, 4.0 + k, 0.2)
		_sh(bow2, Sketch.ACCENT.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.5, 6.0 + k, 0.2)


func _draw_notebook() -> void:
	var cover := Sketch.ACCENT.lerp(Sketch.CREAM, 0.55)
	_rd(Rect2(-30, -42, 60, 82), 4.0, cover, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-30, -42, 12, 82), 3.0, cover.darkened(0.15), Sketch.INK, 2.0, 2.0)
	_rd(Rect2(-10, -28, 32, 26), 3.0, Sketch.CREAM, Sketch.INK, 1.8, 3.0)
	for k in 3:
		Sketch.line(self, Vector2(-5, -21 + k * 7), Vector2(17 - 3 * k, -21 + k * 7), Sketch.INK_SOFT, 1.4, 4.0 + k, 0.3)
	Sketch.line(self, Vector2(24, -42), Vector2(24, 40), _LN, 1.5, 8.0, 0.3)
	var rib := PackedVector2Array([Vector2(8, 40), Vector2(16, 40), Vector2(16, 50), Vector2(12, 46), Vector2(8, 50)])
	_sh(rib, Sketch.STAMP.lerp(Sketch.PAPER, 0.4), Sketch.INK, 1.8, 9.0, 0.3)


func _draw_telescope() -> void:
	var a: float = -0.45
	Sketch.line(self, Vector2(0, 8), Vector2(-20, 48), _LN, 3.0, 1.0, 0.4)
	Sketch.line(self, Vector2(0, 8), Vector2(18, 48), _LN, 3.0, 2.0, 0.4)
	Sketch.line(self, Vector2(0, 8), Vector2(0, 48), _LN, 2.5, 3.0, 0.4)
	var eye := _rot(PackedVector2Array([Vector2(-40, -4), Vector2(-28, -6), Vector2(-28, 6), Vector2(-40, 4)]), a)
	_sh(eye, Sketch.STONE, Sketch.INK, 2.5, 4.0, 0.5)
	_sh(_rot(PackedVector2Array([Vector2(-30, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-30, 8)]), a), Sketch.WOOD, Sketch.INK, 2.5, 5.0, 0.8)
	_sh(_rot(PackedVector2Array([Vector2(8, -11), Vector2(34, -15), Vector2(34, 15), Vector2(8, 11)]), a), Sketch.STONE, Sketch.INK, 2.5, 6.0, 0.8)
	Sketch.line(self, Vector2(-18, -8).rotated(a), Vector2(-18, 8).rotated(a), _LN, 2.0, 7.0, 0.2)
	Sketch.line(self, Vector2(-4, -8).rotated(a), Vector2(-4, 8).rotated(a), _LN, 2.0, 8.0, 0.2)
	_sh(_rot(PackedVector2Array([Vector2(33, -13), Vector2(37, -13), Vector2(37, 13), Vector2(33, 13)]), a), Sketch.DUST_BLUE, Sketch.INK, 1.8, 9.0, 0.3)


func _draw_can() -> void:
	var metal := Sketch.STONE.lerp(Sketch.DUST_BLUE, 0.4)
	draw_arc(Vector2(-4, -8), 18.0, PI, TAU, 14, _LN, 6.0, true)
	draw_arc(Vector2(-4, -8), 18.0, PI, TAU, 14, metal, 2.5, true)
	var spout := PackedVector2Array([Vector2(16, 8), Vector2(16, 22), Vector2(46, -16), Vector2(40, -22)])
	_sh(spout, metal, Sketch.INK, 2.5, 1.0, 0.6)
	_rd(Rect2(-28, -8, 46, 46), 5.0, metal, Sketch.INK, 2.5, 2.0)
	Sketch.line(self, Vector2(-28, 4), Vector2(18, 4), Sketch.INK_SOFT, 1.5, 3.0, 0.3)
	_sh(Sketch.ellipse_pts(Vector2(44, -22), 6.0, 10.0, 10), Sketch.STONE, Sketch.INK, 2.2, 4.0, 0.3)
	for k in 3:
		Sketch.circle(self, Vector2(50, -6 + k * 9), 2.2, Sketch.DUST_BLUE, Sketch.INK, 1.2, 5.0 + k)


func _draw_glove() -> void:
	var leather := Sketch.WOOD_DARK.lerp(Sketch.STAMP, 0.25)
	_rd(Rect2(-20, 20, 40, 26), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	for k in 3:
		Sketch.line(self, Vector2(-8 + k * 8, 26), Vector2(-4 + k * 8, 40), Sketch.INK_SOFT, 1.5, 2.0 + k, 0.2)
	_sh(Sketch.ellipse_pts(Vector2(0, -8), 32.0, 30.0, 22), leather, Sketch.INK, 2.5, 5.0)
	_sh(Sketch.ellipse_pts(Vector2(-26, 6), 10.0, 14.0, 14), leather, Sketch.INK, 2.5, 6.0, 0.8)
	draw_arc(Vector2(4, -8), 18.0, PI * 1.1, PI * 1.9, 10, _LN, 1.8, true)
	draw_arc(Vector2(-6, -16), 16.0, PI * 1.1, PI * 1.55, 8, Color(Sketch.CREAM, 0.6), 3.0, true)


func _draw_thimble() -> void:
	var dome := PackedVector2Array()
	for i in 9:
		var a: float = PI + PI * i / 8.0
		dome.append(Vector2(cos(a) * 22.0, -14.0 + sin(a) * 22.0))
	dome.append(Vector2(30, 28))
	dome.append(Vector2(-30, 28))
	_sh(dome, Sketch.STONE, Sketch.INK, 2.5, 1.0, 0.8)
	_rd(Rect2(-32, 26, 64, 14), 4.0, Sketch.STONE.lightened(0.1), Sketch.INK, 2.5, 2.0)
	for r in 3:
		for k in 4 - (1 if r == 0 else 0):
			var off: float = 0.0 if r == 0 else (7.0 if r % 2 == 1 else 0.0)
			var x: float = -15.0 + k * 10.0 + off + (5.0 if r == 0 else 0.0)
			draw_circle(Vector2(x, -18.0 + r * 12.0), 2.0, Color(_LN, 0.55))


func _draw_nose() -> void:
	var red := Sketch.STAMP.lerp(Sketch.PAPER_DARK, 0.25)
	draw_polyline(PackedVector2Array([Vector2(-26, 0), Vector2(-38, -14), Vector2(-46, -30)]), Sketch.INK_SOFT, 2.0, true)
	draw_polyline(PackedVector2Array([Vector2(26, 0), Vector2(38, -14), Vector2(46, -30)]), Sketch.INK_SOFT, 2.0, true)
	Sketch.circle(self, Vector2(0, 6), 28.0, red, Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2(0, 6), 19.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.8), 4.0, true)
	Sketch.circle(self, Vector2(-8, -10), 2.5, Sketch.CREAM, Sketch.CLEAR, 0.0, 2.0)


func _draw_camera() -> void:
	_rd(Rect2(-40, -22, 24, 44), 4.0, Sketch.STONE.darkened(0.25), Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-36, -32, 14, 10), 2.0, Sketch.STONE, Sketch.INK, 2.0, 2.0)
	var bell := PackedVector2Array([Vector2(-16, -17), Vector2(8, -28), Vector2(8, 28), Vector2(-16, 17)])
	_sh(bell, Sketch.PAPER_DARK, Sketch.INK, 2.5, 3.0, 0.6)
	for k in 3:
		var x: float = -10.0 + k * 6.0
		Sketch.line(self, Vector2(x, -17.0 - k * 3.5), Vector2(x, 17.0 + k * 3.5), Sketch.INK_SOFT, 1.6, 4.0 + k, 0.2)
	_rd(Rect2(8, -30, 10, 60), 3.0, Sketch.WOOD_DARK, Sketch.INK, 2.5, 7.0)
	_rd(Rect2(18, -12, 14, 24), 3.0, Sketch.STONE, Sketch.INK, 2.5, 8.0)
	_sh(Sketch.ellipse_pts(Vector2(36, 0), 6.0, 14.0, 12), Sketch.DUST_BLUE, Sketch.INK, 2.0, 9.0, 0.4)
	_rd(Rect2(-42, 24, 84, 8), 3.0, Sketch.WOOD, Sketch.INK, 2.5, 10.0)


func _draw_harmonica() -> void:
	_rd(Rect2(-42, -15, 84, 30), 4.0, Sketch.STONE, Sketch.INK, 2.5, 1.0)
	for k in 8:
		draw_rect(Rect2(-35.0 + k * 9.0, -4.0, 6.0, 8.0), Color(Sketch.INK, 0.75))
	_rd(Rect2(-48, -18, 12, 36), 4.0, Sketch.GOLD, Sketch.INK, 2.5, 2.0)
	_rd(Rect2(36, -18, 12, 36), 4.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	Sketch.line(self, Vector2(-34, -10), Vector2(34, -10), Sketch.CREAM, 1.5, 4.0, 0.2)
	_sh(Sketch.ellipse_pts(Vector2(-4, -34), 4.0, 3.0, 10), Sketch.INK, Sketch.INK, 1.0, 5.0, 0.1)
	Sketch.line(self, Vector2(0, -34), Vector2(0, -46), _LN, 1.8, 6.0, 0.2)


func _draw_ring() -> void:
	var c := Vector2(0, 14)
	draw_arc(c, 21.0, 0.0, TAU, 36, _LN, 13.0, true)
	draw_arc(c, 21.0, 0.0, TAU, 36, Sketch.GOLD, 8.5, true)
	draw_arc(c, 24.0, PI * 1.15, PI * 1.45, 8, Color(Sketch.CREAM, 0.7), 2.0, true)
	_rd(Rect2(-7, -14, 14, 8), 2.0, Sketch.GOLD, Sketch.INK, 2.0, 1.0)
	var gem := PackedVector2Array([Vector2(0, -42), Vector2(12, -30), Vector2(0, -14), Vector2(-12, -30)])
	_sh(gem, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.4), Sketch.INK, 2.2, 2.0, 0.5)
	Sketch.line(self, Vector2(-12, -30), Vector2(12, -30), _LN, 1.4, 3.0, 0.1)


func _draw_torch() -> void:
	var a: float = -0.6
	var beam := Color(Sketch.GOLD, 0.8)
	for k in 3:
		var y: float = -10.0 + k * 10.0
		Sketch.line(self, Vector2(38, y).rotated(a), Vector2(50, y * 1.8).rotated(a), beam, 2.0, 1.0 + k, 0.2)
	_sh(_rr(Rect2(-40, -9, 52, 18), 4.0, a), Sketch.STONE, Sketch.INK, 2.5, 4.0, 0.8)
	_sh(_rot(PackedVector2Array([Vector2(12, -10), Vector2(32, -18), Vector2(32, 18), Vector2(12, 10)]), a), Sketch.GOLD, Sketch.INK, 2.5, 5.0, 0.8)
	_sh(_rot(PackedVector2Array([Vector2(32, -15), Vector2(36, -13), Vector2(36, 13), Vector2(32, 15)]), a), Sketch.CREAM, Sketch.INK, 1.8, 6.0, 0.3)
	_sh(_rr(Rect2(-20, -13, 10, 5), 1.5, a), Sketch.INK, Sketch.INK, 1.5, 7.0, 0.2)
	Sketch.line(self, Vector2(-30, -9).rotated(a), Vector2(-30, 9).rotated(a), Sketch.INK_SOFT, 1.5, 8.0, 0.2)


func _draw_jar() -> void:
	var jam := Sketch.STAMP.lerp(Sketch.WOOD, 0.55)
	_rd(Rect2(-26, -20, 52, 62), 8.0, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.6), Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-23, -4, 46, 43), 6.0, jam, Sketch.CLEAR, 0.0, 2.0)
	_rd(Rect2(-30, -34, 60, 15), 3.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.5, 3.0)
	for k in 5:
		Sketch.line(self, Vector2(-20 + k * 10, -33), Vector2(-20 + k * 10, -20), Sketch.CREAM, 1.5, 4.0 + k, 0.1)
	Sketch.line(self, Vector2(-28, -27), Vector2(28, -27), Sketch.CREAM, 1.5, 9.0, 0.1)
	_rd(Rect2(-16, 6, 32, 22), 3.0, Sketch.CREAM, Sketch.INK, 1.8, 10.0)
	Sketch.line(self, Vector2(-10, 14), Vector2(10, 14), Sketch.INK_SOFT, 1.5, 11.0, 0.2)
	Sketch.line(self, Vector2(-10, 21), Vector2(4, 21), Sketch.INK_SOFT, 1.5, 12.0, 0.2)


func _draw_balloon() -> void:
	var col := Sketch.STAMP.lerp(Sketch.CREAM, 0.55)
	draw_polyline(PackedVector2Array([Vector2(0, 22), Vector2(-6, 30), Vector2(5, 38), Vector2(-4, 46), Vector2(2, 50)]), Sketch.INK_SOFT, 1.8, true)
	_sh(Sketch.ellipse_pts(Vector2(0, -14), 27.0, 33.0, 22), col, Sketch.INK, 2.5, 1.0)
	_sh(PackedVector2Array([Vector2(-6, 24), Vector2(6, 24), Vector2(0, 16)]), col.darkened(0.1), Sketch.INK, 2.0, 2.0, 0.3)
	draw_arc(Vector2(-4, -16), 18.0, PI * 1.05, PI * 1.45, 8, Color(Sketch.CREAM, 0.8), 3.5, true)


func _draw_top() -> void:
	# ficelle enroulée qui pend
	draw_polyline(PackedVector2Array([Vector2(28, -12), Vector2(40, -6), Vector2(36, 8), Vector2(46, 20)]), _LN, 3.5, true)
	draw_polyline(PackedVector2Array([Vector2(28, -12), Vector2(40, -6), Vector2(36, 8), Vector2(46, 20)]), Sketch.CREAM, 1.6, true)
	_rd(Rect2(-4, -44, 8, 22), 2.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	_sh(PackedVector2Array([Vector2(-28, -6), Vector2(28, -6), Vector2(4, 42), Vector2(-4, 42)]), Sketch.GOLD, Sketch.INK, 2.5, 2.0)
	_sh(PackedVector2Array([Vector2(-4, 42), Vector2(4, 42), Vector2(0, 50)]), Sketch.STONE, Sketch.INK, 1.6, 7.0, 0.1)
	Sketch.line(self, Vector2(-20, 6), Vector2(20, 6), Sketch.INK_SOFT, 1.8, 3.0, 0.2)
	Sketch.line(self, Vector2(-13, 18), Vector2(13, 18), Sketch.INK_SOFT, 1.8, 4.0, 0.2)
	Sketch.line(self, Vector2(-7, 30), Vector2(7, 30), Sketch.INK_SOFT, 1.6, 8.0, 0.2)
	_hatch(Vector2(21, 0), Vector2(9, 26), 6, Vector2(-6, 2), Color(Sketch.INK, 0.22))
	_rd(Rect2(-32, -22, 64, 18), 6.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.5, 5.0)
	Sketch.line(self, Vector2(-26, -13), Vector2(26, -13), Sketch.CREAM, 2.0, 6.0, 0.1)
	# marques de rotation
	draw_arc(Vector2(0, -8), 44.0, PI * 0.82, PI * 0.95, 5, Color(Sketch.INK_SOFT, 0.5), 1.5, true)
	draw_arc(Vector2(0, -8), 44.0, PI * 0.05, PI * 0.18, 5, Color(Sketch.INK_SOFT, 0.5), 1.5, true)


func _draw_umbrella() -> void:
	var cloth := Sketch.DUST_BLUE
	Sketch.line(self, Vector2(0, -6), Vector2(0, 34), _LN, 3.0, 1.0, 0.3)
	draw_arc(Vector2(-7, 34), 7.0, 0.0, PI, 8, _LN, 3.0, true)
	var dome := PackedVector2Array()
	for i in 13:
		var a: float = PI + PI * i / 12.0
		dome.append(Vector2(cos(a) * 44.0, -6.0 + sin(a) * 36.0))
	dome.append_array(PackedVector2Array([Vector2(29, 0), Vector2(15, -6), Vector2(0, 0), Vector2(-15, -6), Vector2(-29, 0)]))
	_sh(dome, cloth, Sketch.INK, 2.5, 2.0)
	Sketch.line(self, Vector2(0, -42), Vector2(0, -6), _LN, 1.5, 3.0, 0.2)
	Sketch.line(self, Vector2(0, -6), Vector2(-26, -26), _LN, 1.2, 4.0, 0.2)
	Sketch.line(self, Vector2(0, -6), Vector2(26, -26), _LN, 1.2, 5.0, 0.2)
	for q in [Vector2(-22, -10), Vector2(-8, -20), Vector2(10, -22), Vector2(24, -12), Vector2(2, -32), Vector2(-26, -2), Vector2(30, -2)]:
		draw_circle(q, 3.0, Sketch.CREAM)


func _draw_corkscrew() -> void:
	# poignée en T
	_rd(Rect2(-30, -42, 60, 12), 6.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	_grain(Rect2(-26, -42, 52, 12), 2, Color(Sketch.WOOD_DARK, 0.7), 2.0)
	_rd(Rect2(-5, -31, 10, 12), 2.0, Sketch.STONE, Sketch.INK, 2.0, 3.0)
	# hélice qui rétrécit vers la pointe
	var helix := PackedVector2Array()
	for i in 41:
		var t: float = i * 0.45
		var r: float = 12.0 - i * 0.12
		helix.append(Vector2(sin(t) * r, -18.0 + i * 0.85))
	draw_polyline(helix, _LN, 6.0, true)
	draw_polyline(helix, Sketch.STONE, 3.2, true)
	for i in 40:
		if cos(i * 0.45) > 0.0:
			draw_line(helix[i], helix[i + 1], Color(Sketch.CREAM, 0.7), 1.2, true)
	# bouchon de liège piqué au bout
	_rd(Rect2(-9, 14, 18, 30), 4.0, Sketch.WOOD_LIGHT, Sketch.INK, 2.2, 4.0)
	_rd(Rect2(-8, 36, 16, 7), 2.0, Sketch.STAMP.lerp(Sketch.WOOD, 0.5), Sketch.CLEAR, 0.0)
	for q in [Vector2(-3, 20), Vector2(3, 26), Vector2(-2, 31)]:
		draw_circle(q, 1.2, Color(Sketch.WOOD_DARK, 0.8))
	_hatch(Vector2(5, 16), Vector2(5, 34), 4, Vector2(-3, 3), Color(Sketch.INK, 0.2))


func _draw_frame() -> void:
	_rd(Rect2(-34, -42, 68, 84), 6.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-24, -32, 48, 64), 3.0, Sketch.CREAM, Sketch.INK, 2.0, 2.0)
	Sketch.line(self, Vector2(-16, -24), Vector2(-4, -24), Color(Sketch.INK_SOFT, 0.4), 1.5, 3.0, 0.1)
	Sketch.line(self, Vector2(-16, -18), Vector2(-10, -18), Color(Sketch.INK_SOFT, 0.4), 1.5, 4.0, 0.1)
	Sketch.line(self, Vector2(-26, 34), Vector2(26, 34), Color(Sketch.WOOD_DARK, 0.7), 2.0, 5.0, 0.1)
	for k in 3:
		Sketch.circle(self, Vector2(-26 + k * 26, -38), 1.8, Sketch.GOLD, Sketch.INK, 1.0, 6.0 + k)


func _draw_scarf() -> void:
	var wool := Sketch.ACCENT.lerp(Sketch.CREAM, 0.55)
	_sh(PackedVector2Array([Vector2(12, 8), Vector2(34, 8), Vector2(38, 38), Vector2(14, 40)]), wool, Sketch.INK, 2.5, 1.0)
	_sh(PackedVector2Array([Vector2(-38, -16), Vector2(36, -16), Vector2(36, 10), Vector2(-38, 10)]), wool, Sketch.INK, 2.5, 2.0)
	for k in 6:
		Sketch.line(self, Vector2(-30 + k * 13, -15), Vector2(-30 + k * 13, 9), Sketch.CREAM, 3.0, 3.0 + k, 0.2)
	for k in 5:
		Sketch.line(self, Vector2(16 + k * 5, 40), Vector2(16 + k * 5, 48), Sketch.INK_SOFT, 1.8, 10.0 + k, 0.2)
		Sketch.line(self, Vector2(15, 14 + k * 6), Vector2(36, 14 + k * 6), Sketch.CREAM, 3.0, 20.0 + k, 0.2)
	for k in 4:
		Sketch.line(self, Vector2(-38, -12 + k * 7), Vector2(-45, -10 + k * 7), Sketch.INK_SOFT, 1.8, 30.0 + k, 0.2)


func _draw_vinyl() -> void:
	# disque qui sort de sa pochette
	var c := Vector2(16, 2)
	Sketch.circle(self, c, 32.0, Sketch.INK_SOFT, Sketch.INK, 2.5, 1.0)
	draw_arc(c, 26.0, 0.3, 2.4, 14, Color(Sketch.CREAM, 0.3), 1.5, true)
	draw_arc(c, 20.0, 3.3, 5.6, 14, Color(Sketch.CREAM, 0.3), 1.5, true)
	draw_arc(c, 15.0, 0.5, 2.0, 10, Color(Sketch.CREAM, 0.25), 1.3, true)
	Sketch.circle(self, c, 10.0, Sketch.GOLD, Sketch.INK, 2.0, 2.0)
	draw_circle(c, 2.2, Sketch.CREAM)
	draw_polyline(PackedVector2Array([c + Vector2(12, -30), c + Vector2(10, -16), c + Vector2(16, -2)]), Sketch.CREAM, 1.8, true)
	# pochette cartonnée
	_rd(Rect2(-44, -38, 58, 76), 3.0, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, Vector2(-15, -14), 13.0, Sketch.CLEAR, Sketch.INK_SOFT, 1.5, 4.0)
	Sketch.circle(self, Vector2(-15, -14), 5.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.4), Sketch.INK_SOFT, 1.2, 5.0)
	Sketch.line(self, Vector2(-38, 12), Vector2(6, 12), _LN, 1.8, 6.0, 0.2)
	Sketch.line(self, Vector2(-38, 20), Vector2(-8, 20), Sketch.INK_SOFT, 1.5, 7.0, 0.2)
	Sketch.line(self, Vector2(-38, 28), Vector2(-16, 28), Sketch.INK_SOFT, 1.5, 8.0, 0.2)
	_hatch(Vector2(10, -32), Vector2(10, 32), 10, Vector2(-4, 3), Color(Sketch.INK, 0.14))


func _draw_mug() -> void:
	draw_arc(Vector2(24, 4), 15.0, -PI * 0.5, PI * 0.5, 12, _LN, 7.0, true)
	draw_arc(Vector2(24, 4), 15.0, -PI * 0.5, PI * 0.5, 12, Sketch.CREAM, 3.0, true)
	_rd(Rect2(-28, -24, 52, 62), 6.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-27, -2, 50, 14), 0.5, Sketch.DUST_BLUE, Sketch.CLEAR, 0.0, 2.0)
	_sh(PackedVector2Array([Vector2(-22, -25), Vector2(-8, -25), Vector2(-15, -14)]), Sketch.PAPER_DARK, Sketch.INK, 1.8, 3.0, 0.3)
	Sketch.line(self, Vector2(-22, 24), Vector2(10, 24), Color(Sketch.INK_SOFT, 0.4), 1.5, 4.0, 0.1)


func _draw_ticket() -> void:
	var pts := PackedVector2Array([Vector2(-42, -22), Vector2(42, -22)])
	for i in 5:
		var a: float = -PI * 0.5 + i * PI * 0.25
		pts.append(Vector2(42.0 - cos(a) * 6.0, sin(a) * 6.0))
	pts.append(Vector2(42, 22))
	pts.append(Vector2(-42, 22))
	for i in 5:
		var a2: float = PI * 0.5 - i * PI * 0.25
		pts.append(Vector2(-42.0 + cos(a2) * 6.0, sin(a2) * 6.0))
	_sh(pts, Sketch.CREAM, Sketch.INK, 2.5, 1.0, 0.8)
	_rd(Rect2(-42, -22, 84, 9), 0.5, Sketch.DUST_BLUE, Sketch.CLEAR, 0.0, 2.0)
	for k in 6:
		draw_circle(Vector2(18, -8 + k * 5), 1.2, Sketch.INK_SOFT)
	Sketch.line(self, Vector2(-32, -2), Vector2(4, -2), Sketch.INK_SOFT, 1.8, 3.0, 0.2)
	Sketch.line(self, Vector2(-32, 6), Vector2(-8, 6), Sketch.INK_SOFT, 1.8, 4.0, 0.2)
	Sketch.circle(self, Vector2(-20, 14), 3.0, Sketch.CLEAR, Sketch.INK, 1.5, 5.0)
	Sketch.line(self, Vector2(-10, 14), Vector2(8, 14), Sketch.INK_SOFT, 1.5, 6.0, 0.2)


func _draw_cup() -> void:
	var tin := Sketch.STONE.lightened(0.1)
	draw_arc(Vector2(-29, -20), 11.0, PI * 0.5, PI * 1.5, 10, _LN, 5.0, true)
	draw_arc(Vector2(-29, -20), 11.0, PI * 0.5, PI * 1.5, 10, tin, 2.0, true)
	draw_arc(Vector2(29, -20), 11.0, -PI * 0.5, PI * 0.5, 10, _LN, 5.0, true)
	draw_arc(Vector2(29, -20), 11.0, -PI * 0.5, PI * 0.5, 10, tin, 2.0, true)
	var bowl := PackedVector2Array([Vector2(-30, -38), Vector2(30, -38), Vector2(26, -10), Vector2(10, 4), Vector2(8, 20), Vector2(-8, 20), Vector2(-10, 4), Vector2(-26, -10)])
	_sh(bowl, tin, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-20, -30), Vector2(-17, -12), Sketch.CREAM, 2.5, 2.0, 0.2)
	_rd(Rect2(-22, 20, 44, 9), 3.0, tin, Sketch.INK, 2.5, 3.0)
	_rd(Rect2(-30, 29, 60, 11), 3.0, Sketch.STONE, Sketch.INK, 2.5, 4.0)


func _draw_diploma() -> void:
	var a: float = -0.3
	_sh(_rr(Rect2(-40, -14, 80, 28), 10.0, a), Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	var end := PackedVector2Array()
	for p in Sketch.ellipse_pts(Vector2(-40, 0), 7.0, 14.0, 12):
		end.append(p.rotated(a))
	_sh(end, Sketch.PAPER_DARK, Sketch.INK, 2.0, 2.0, 0.5)
	_sh(_rot(PackedVector2Array([Vector2(-6, -15), Vector2(6, -15), Vector2(6, 15), Vector2(-6, 15)]), a), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 2.0, 3.0, 0.4)
	var c := Vector2(0, 0).rotated(a)
	_sh(PackedVector2Array([c + Vector2(-2, 4), c + Vector2(-9, 20), c + Vector2(-1, 16)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.5, 4.0, 0.2)
	_sh(PackedVector2Array([c + Vector2(2, 4), c + Vector2(10, 18), c + Vector2(3, 14)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.5, 5.0, 0.2)
	Sketch.circle(self, c, 4.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.2), Sketch.INK, 1.8, 6.0)


func _draw_hat() -> void:
	_sh(Sketch.ellipse_pts(Vector2(0, 24), 44.0, 10.0, 20), Sketch.INK_SOFT, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-25, -42, 50, 66), 4.0, Sketch.INK_SOFT, Sketch.INK, 2.5, 2.0)
	_sh(Sketch.ellipse_pts(Vector2(0, -42), 25.0, 6.0, 16), Sketch.INK_SOFT.lightened(0.12), Sketch.INK, 2.0, 3.0, 0.5)
	_rd(Rect2(-25, 6, 50, 14), 1.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 4.0)
	_rd(Rect2(-6, 8, 12, 10), 2.0, Sketch.GOLD, Sketch.INK, 1.5, 5.0)
	Sketch.line(self, Vector2(-18, -34), Vector2(-18, -6), Color(Sketch.CREAM, 0.4), 2.0, 6.0, 0.2)


func _draw_pin() -> void:
	_rd(Rect2(-3, -8, 6, 54), 2.0, Sketch.STONE, Sketch.INK, 2.0, 1.0)
	_sh(PackedVector2Array([Vector2(-3, 46), Vector2(3, 46), Vector2(0, 52)]), Sketch.STONE, Sketch.INK, 1.5, 2.0, 0.1)
	_rd(Rect2(-9, 30, 18, 6), 2.0, Sketch.GOLD, Sketch.INK, 2.0, 3.0)
	Sketch.circle(self, Vector2(0, -26), 19.0, Sketch.GOLD, Sketch.INK, 2.5, 4.0)
	_sh(Sketch.ellipse_pts(Vector2(0, -26), 13.0, 13.0, 6), Sketch.ACCENT.lerp(Sketch.DUST_BLUE, 0.5), Sketch.INK, 2.0, 5.0, 0.4)
	Sketch.line(self, Vector2(-6, -32), Vector2(2, -20), Sketch.CREAM, 1.5, 6.0, 0.1)


func _draw_badge() -> void:
	var shield := PackedVector2Array([Vector2(-32, -40), Vector2(32, -40), Vector2(34, 4), Vector2(0, 44), Vector2(-34, 4)])
	_sh(shield, Sketch.SAGE.lerp(Sketch.WOOD, 0.3), Sketch.INK, 2.5, 1.0)
	var inner := PackedVector2Array()
	for p in shield:
		inner.append(p * 0.82 + Vector2(0, -2))
	_sh(inner, Sketch.CLEAR, Sketch.CREAM, 1.5, 2.0, 0.3)
	_sh(PackedVector2Array([Vector2(-17, 8), Vector2(17, 8), Vector2(0, -18)]), Sketch.CREAM, Sketch.INK, 2.0, 3.0, 0.4)
	_sh(PackedVector2Array([Vector2(-5, 8), Vector2(5, 8), Vector2(0, -3)]), Sketch.INK_SOFT, Sketch.INK, 1.2, 4.0, 0.2)
	Sketch.line(self, Vector2(-24, 8), Vector2(24, 8), _LN, 2.0, 5.0, 0.3)
	Sketch.line(self, Vector2(0, -18), Vector2(0, -28), _LN, 1.8, 6.0, 0.1)
	_sh(PackedVector2Array([Vector2(0, -28), Vector2(9, -25), Vector2(0, -22)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.2, 7.0, 0.1)


func _draw_hourglass() -> void:
	Sketch.line(self, Vector2(-27, -38), Vector2(-27, 38), Sketch.WOOD_DARK, 4.0, 1.0, 0.3)
	Sketch.line(self, Vector2(27, -38), Vector2(27, 38), Sketch.WOOD_DARK, 4.0, 2.0, 0.3)
	var glass := PackedVector2Array([
		Vector2(-22, -36), Vector2(22, -36), Vector2(22, -26), Vector2(4, -4), Vector2(4, 4), Vector2(22, 26),
		Vector2(22, 36), Vector2(-22, 36), Vector2(-22, 26), Vector2(-4, 4), Vector2(-4, -4), Vector2(-22, -26)])
	_sh(glass, Color(Sketch.CREAM, 0.9), Sketch.INK, 2.2, 3.0, 0.5)
	_sh(PackedVector2Array([Vector2(-16, 34), Vector2(16, 34), Vector2(12, 24), Vector2(0, 16), Vector2(-12, 24)]), Sketch.GOLD, Sketch.CLEAR, 0.0)
	_sh(PackedVector2Array([Vector2(-14, -33), Vector2(14, -33), Vector2(8, -24), Vector2(0, -16), Vector2(-8, -24)]), Sketch.GOLD, Sketch.CLEAR, 0.0)
	# hachures dans le sable et filet qui tombe
	_hatch(Vector2(-11, 30), Vector2(11, 30), 5, Vector2(3, 3), Color(Sketch.INK, 0.28))
	_hatch(Vector2(-9, -30), Vector2(9, -30), 4, Vector2(3, 3), Color(Sketch.INK, 0.28))
	Sketch.line(self, Vector2(0, -8), Vector2(0, 16), Sketch.GOLD, 1.5, 4.0, 0.1)
	draw_circle(Vector2(0, 0), 1.2, Sketch.GOLD.darkened(0.2))
	draw_circle(Vector2(0, 9), 1.2, Sketch.GOLD.darkened(0.2))
	_rd(Rect2(-32, -46, 64, 10), 3.0, Sketch.WOOD, Sketch.INK, 2.5, 5.0)
	_rd(Rect2(-32, 36, 64, 10), 3.0, Sketch.WOOD, Sketch.INK, 2.5, 6.0)
	Sketch.line(self, Vector2(-24, -41), Vector2(24, -41), Color(Sketch.WOOD_DARK, 0.6), 1.3, 11.0, 0.2)
	Sketch.line(self, Vector2(-24, 41), Vector2(24, 41), Color(Sketch.WOOD_DARK, 0.6), 1.3, 12.0, 0.2)


func _draw_suitcase() -> void:
	draw_polyline(PackedVector2Array([Vector2(-14, -16), Vector2(-14, -28), Vector2(14, -28), Vector2(14, -16)]), _LN, 5.0, true)
	draw_polyline(PackedVector2Array([Vector2(-14, -16), Vector2(-14, -28), Vector2(14, -28), Vector2(14, -16)]), Sketch.WOOD_DARK, 2.0, true)
	_rd(Rect2(-42, -18, 84, 58), 6.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-42, 10), Vector2(42, 10), Sketch.WOOD_DARK, 2.0, 2.0, 0.3)
	# sangles verticales
	_rd(Rect2(-30, -18, 6, 58), 1.0, Sketch.WOOD_DARK, Sketch.INK, 1.5, 8.0)
	_rd(Rect2(24, -18, 6, 58), 1.0, Sketch.WOOD_DARK, Sketch.INK, 1.5, 9.0)
	for q in [Vector2(-42, -18), Vector2(30, -18), Vector2(-42, 28), Vector2(30, 28)]:
		_rd(Rect2(q.x, q.y, 12, 12), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 3.0 + q.x * 0.1)
	_rd(Rect2(-22, -6, 10, 8), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 4.0)
	_rd(Rect2(12, -6, 10, 8), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 5.0)
	# autocollants : rond bleu et étiquette rouge
	Sketch.circle(self, Vector2(-14, 22), 6.0, Sketch.DUST_BLUE, Sketch.INK, 1.5, 6.0)
	_rd(Rect2(-4, 18, 18, 11), 2.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.55), Sketch.INK, 1.5, 7.0)
	Sketch.line(self, Vector2(-1, 23), Vector2(11, 23), Sketch.INK_SOFT, 1.0, 10.0, 0.1)
	# usure : hachures en bas
	_hatch(Vector2(-22, 33), Vector2(22, 33), 12, Vector2(3, 5), Color(Sketch.INK, 0.22))


func _draw_lotto() -> void:
	_rd(Rect2(-30, -44, 60, 88), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-30, -44, 60, 22), 3.0, Sketch.GOLD.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 2.0)
	Sketch.title(self, "LOTO", Vector2(-30, -26), 14, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	for r in 3:
		for k in 2:
			var rc := Rect2(-22 + k * 24, -14 + r * 19, 20, 14)
			var scratched: bool = r == 1 and k == 0
			_rd(rc, 2.0, Sketch.CREAM if scratched else Sketch.STONE, Sketch.INK, 1.5, 3.0 + r * 2 + k)
			if scratched:
				Sketch.line(self, rc.position + Vector2(5, 3), rc.end - Vector2(5, 3), _LN, 2.0, 20.0, 0.1)
				Sketch.line(self, rc.position + Vector2(5, 11), rc.end - Vector2(5, 11) + Vector2(0, -0.0), _LN, 2.0, 21.0, 0.1)


func _draw_candle() -> void:
	# anse du bougeoir
	draw_arc(Vector2(30, 38), 8.0, -PI * 0.5, PI * 0.5, 10, _LN, 6.0, true)
	draw_arc(Vector2(30, 38), 8.0, -PI * 0.5, PI * 0.5, 10, Sketch.GOLD, 3.0, true)
	# bougie, flaque de cire, coulures
	_rd(Rect2(-13, -8, 26, 44), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 2.0)
	_hatch(Vector2(7, -2), Vector2(7, 32), 8, Vector2(4, -3), Color(Sketch.INK, 0.16))
	_sh(Sketch.ellipse_pts(Vector2(0, -8), 13.0, 3.5, 14), Sketch.PAPER_DARK, Sketch.INK, 1.5, 7.0, 0.2)
	_sh(Sketch.ellipse_pts(Vector2(-8, 4), 3.5, 11.0, 10), Sketch.CREAM, Sketch.INK, 1.5, 3.0, 0.2)
	_sh(Sketch.ellipse_pts(Vector2(8, 0), 3.0, 8.0, 10), Sketch.CREAM, Sketch.INK, 1.5, 4.0, 0.2)
	# plateau du bougeoir
	_sh(Sketch.ellipse_pts(Vector2(0, 38), 30.0, 7.0, 18), Sketch.GOLD, Sketch.INK, 2.2, 1.0, 0.5)
	# mèche, flamme et lueur
	Sketch.line(self, Vector2(0, -9), Vector2(0, -19), _LN, 2.0, 5.0, 0.1)
	var flame := PackedVector2Array([Vector2(0, -46), Vector2(8, -30), Vector2(6, -19), Vector2(-6, -19), Vector2(-8, -30)])
	_sh(flame, Sketch.GOLD.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 6.0, 0.4)
	_sh(PackedVector2Array([Vector2(0, -34), Vector2(3, -27), Vector2(-3, -27)]), Sketch.CREAM, Sketch.CLEAR, 0.0)
	draw_arc(Vector2(0, -32), 20.0, PI * 1.15, PI * 1.4, 6, Color(Sketch.GOLD, 0.5), 1.5, true)
	draw_arc(Vector2(0, -32), 20.0, PI * 1.6, PI * 1.85, 6, Color(Sketch.GOLD, 0.5), 1.5, true)


func _draw_map() -> void:
	var parch := Sketch.WOOD_LIGHT.lerp(Sketch.CREAM, 0.4)
	_sh(PackedVector2Array([Vector2(-42, -32), Vector2(-8, -35), Vector2(42, -32), Vector2(40, 0), Vector2(43, 33), Vector2(8, 30), Vector2(-42, 33), Vector2(-39, 0)]), parch, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-14, -34), Vector2(-14, 32), Color(Sketch.WOOD_DARK, 0.6), 1.5, 2.0, 0.3)
	Sketch.line(self, Vector2(14, -34), Vector2(14, 32), Color(Sketch.WOOD_DARK, 0.6), 1.5, 3.0, 0.3)
	# île, vagues et rose des vents
	_sh(PackedVector2Array([Vector2(-34, -20), Vector2(-24, -26), Vector2(-14, -18), Vector2(-20, -10), Vector2(-32, -10)]), Sketch.SAGE, Sketch.INK, 1.5, 4.0, 0.3)
	_hatch(Vector2(-30, -14), Vector2(-20, -14), 4, Vector2(2, 3), Color(Sketch.INK, 0.25))
	draw_arc(Vector2(-4, 24), 5.0, PI * 1.1, PI * 1.9, 6, Color(Sketch.DUST_BLUE.darkened(0.2), 0.9), 1.5, true)
	draw_arc(Vector2(6, 24), 5.0, PI * 1.1, PI * 1.9, 6, Color(Sketch.DUST_BLUE.darkened(0.2), 0.9), 1.5, true)
	draw_arc(Vector2(-26, 2), 4.0, PI * 1.1, PI * 1.9, 6, Color(Sketch.DUST_BLUE.darkened(0.2), 0.9), 1.5, true)
	Sketch.circle(self, Vector2(30, -20), 7.0, Sketch.CLEAR, Sketch.INK_SOFT, 1.3, 7.0)
	draw_line(Vector2(30, -26), Vector2(30, -14), _LN, 1.3, true)
	draw_line(Vector2(24, -20), Vector2(36, -20), _LN, 1.3, true)
	# parcours en pointillés et croix du trésor
	var route := PackedVector2Array([Vector2(-22, -4), Vector2(-8, 8), Vector2(6, 2), Vector2(14, 14), Vector2(24, 12)])
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var n: int = 4
		for k in n:
			var p0 := a.lerp(b, float(k) / n)
			var p1 := a.lerp(b, (k + 0.5) / n)
			draw_line(p0, p1, Sketch.INK_SOFT, 1.6, true)
	Sketch.line(self, Vector2(18, 6), Vector2(32, 20), Sketch.STAMP, 3.2, 5.0, 0.2)
	Sketch.line(self, Vector2(32, 6), Vector2(18, 20), Sketch.STAMP, 3.2, 6.0, 0.2)
	# coin corné
	_sh(PackedVector2Array([Vector2(-42, 33), Vector2(-40, 15), Vector2(-24, 31)]), parch.darkened(0.12), Sketch.INK, 1.6, 8.0, 0.2)


# ---------------------------------------------------------------- aides de relief

func _ell(c: Vector2, rx: float, ry: float, ang: float, n: int = 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(ang))
	return out


func _hl(p: Vector2, r: float = 2.5) -> void:
	draw_circle(p, r, Color(Sketch.CREAM, 0.85))


func _shine(a: Vector2, b: Vector2, w: float = 2.5) -> void:
	draw_line(a, b, Color(Sketch.CREAM, 0.65), w, true)


func _grain(r: Rect2, n: int, col: Color, sd: float) -> void:
	var pts := PackedVector2Array()
	for k in n:
		var y: float = r.position.y + (k + 0.5) * r.size.y / n
		var x0: float = r.position.x + 3.0 + (Sketch.noise(sd, k) + 0.5) * 6.0
		var x1: float = r.end.x - 3.0 - (Sketch.noise(sd + 1.0, k) + 0.5) * 6.0
		pts.append(Vector2(x0, y))
		pts.append(Vector2(x1, y + Sketch.noise(sd + 2.0, k) * 3.0))
	draw_multiline(pts, col, 1.1, true)


func _shift(pts: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(q + off)
	return out


## Hachures parallèles de crayon : n traits partant de points répartis entre a et b, chacun de vecteur d.
func _hatch(a: Vector2, b: Vector2, n: int, d: Vector2, col: Color = Color(Sketch.INK, 0.22), w: float = 1.1) -> void:
	var seg := PackedVector2Array()   # une seule commande de dessin pour tous les traits
	for k in n:
		var p := a.lerp(b, (float(k) + 0.5) / float(n))
		seg.append(p)
		seg.append(p + d)
	draw_multiline(seg, col, w, true)


## Bande de hachures radiales (ombre au bord d'un rond), entre les rayons r0 et r1, angles a0..a1.
func _arc_hatch(c: Vector2, r0: float, r1: float, a0: float, a1: float, n: int, col: Color = Color(Sketch.INK, 0.2)) -> void:
	var seg := PackedVector2Array()
	for k in n:
		var a: float = lerpf(a0, a1, (float(k) + 0.5) / float(n))
		var dir := Vector2(cos(a), sin(a))
		seg.append(c + dir * r0)
		seg.append(c + dir * r1)
	draw_multiline(seg, col, 1.1, true)


func _draw_touch() -> void:
	var soft := Color(Sketch.INK, 0.18)
	match item_id:
		0, 102:
			_shine(Vector2(-20, -22), Vector2(-8, -30))
		1:
			_grain(Rect2(-36, 12, 72, 24), 3, Color(Sketch.WOOD_DARK, 0.6), 3.0)
			_hl(Vector2(-30, 2))
		2, 100:
			draw_arc(Vector2(0, 8), 24.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.7), 2.5, true)
		3:
			draw_line(Vector2(-36, 24), Vector2(36, 24), Color(_LN, 0.10), 3.0, true)
			_hl(Vector2(-36, -22))
		4:
			_shine(Vector2(-18, 0), Vector2(-8, -10))
			draw_line(Vector2(-12, -40), Vector2(0, -22), soft, 1.5, true)
		5:
			_shine(Vector2(-10, 26), Vector2(14, -14), 1.5)
		6:
			_shine(Vector2(-14, -34), Vector2(-14, -22))
			_shine(Vector2(-2, -6), Vector2(-2, 30), 1.5)
		7:
			draw_line(Vector2(-4, -8), Vector2(-26, -20), soft, 1.3, true)
			draw_line(Vector2(6, -24), Vector2(26, -34), soft, 1.3, true)
		8:
			_shine(Vector2(-19, -2), Vector2(-19, 30), 3.0)
		10:
			_shine(Vector2(-22, -16), Vector2(-10, -14))
		11:
			draw_line(Vector2(-6, -4), Vector2(-20, -22), soft, 1.2, true)
		12, 21:
			_shine(Vector2(-6, -4), Vector2(-6, 24), 1.5) if item_id == 21 else _shine(Vector2(-22, -38), Vector2(18, -38), 1.5)
		13, 24:
			_grain(Rect2(-36, -38, 72, 76), 6, Color(Sketch.WOOD_DARK, 0.55), 5.0)
		14:
			var st := PackedVector2Array()
			for k in 7:
				st.append(Vector2(-34 + k * 11, -12))
				st.append(Vector2(-31 + k * 11, -8))
			draw_multiline(st, Color(Sketch.CREAM, 0.6), 1.2, true)
		15:
			draw_arc(Vector2(16, 2), 28.0, -1.3, -0.5, 8, Color(Sketch.CREAM, 0.35), 3.0, true)
		16:
			_shine(Vector2(-20, -16), Vector2(-20, 14), 3.0)
		17:
			draw_line(Vector2(-42, 22), Vector2(42, 22), Color(_LN, 0.12), 2.0, true)
		19:
			_shine(Vector2(-30, -12), Vector2(-4, -22), 2.0)
		22:
			_shine(Vector2(-24, -34), Vector2(-26, -14), 2.5)
		23:
			_shine(Vector2(-17, -30), Vector2(-17, -20), 2.5)
		25, 27:
			draw_circle(Vector2(14, -10), 5.0, Color(Sketch.WOOD_DARK, 0.18))
		26:
			draw_circle(Vector2(0, -32), 16.0, Color(Sketch.GOLD, 0.14))
		101:
			draw_line(Vector2(-36, 0), Vector2(14, 0), soft, 1.3, true)
		103:
			draw_arc(Vector2(0, 6), 24.0, PI * 1.1, PI * 1.4, 8, Color(Sketch.CREAM, 0.7), 2.5, true)
		104:
			draw_line(Vector2(0, 20), Vector2(26, -14), soft, 1.3, true)
		105:
			_grain(Rect2(-28, 14, 56, 24), 3, Color(Sketch.INK, 0.15), 7.0)
		106:
			_shine(Vector2(-14, -22), Vector2(10, -30), 2.0)
		107:
			_shine(Vector2(-22, -2), Vector2(-22, 26), 3.0)
		108:
			draw_polyline(PackedVector2Array([Vector2(12, -30), Vector2(20, -16), Vector2(22, 0)]), Color(Sketch.CREAM, 0.6), 1.5, true)
		109:
			_shine(Vector2(-14, -26), Vector2(-12, 22), 3.0)
		111:
			_hl(Vector2(32, -6), 2.0)
		112:
			_shine(Vector2(-38, -11), Vector2(34, -11), 1.5)
		114:
			_hl(Vector2(-22, -10), 2.0)


func _draw_cone() -> void:
	var cone := PackedVector2Array([Vector2(-19, -4), Vector2(19, -4), Vector2(0, 47)])
	_sh(cone, Sketch.WOOD_LIGHT, Sketch.INK, 2.5, 1.0)
	var w := PackedVector2Array()
	for k in 4:
		var y: float = 4.0 + k * 10.0
		var hw: float = 19.0 * (47.0 - y) / 51.0
		w.append(Vector2(-hw, y)); w.append(Vector2(hw, y + 8.0))
		w.append(Vector2(hw, y)); w.append(Vector2(-hw, y + 8.0))
	draw_multiline(w, Color(Sketch.WOOD_DARK, 0.7), 1.2, true)
	Sketch.circle(self, Vector2(0, -12), 21.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.6), Sketch.INK, 2.5, 2.0)
	Sketch.circle(self, Vector2(3, -32), 15.0, Sketch.GOLD.lerp(Sketch.CREAM, 0.55), Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, Vector2(5, -46), 3.5, Sketch.STAMP.lerp(Sketch.CREAM, 0.25), Sketch.INK, 1.5, 4.0)
	_sh(_ell(Vector2(-17, -1), 4.0, 8.0, 0.0, 10), Sketch.STAMP.lerp(Sketch.CREAM, 0.6), Sketch.INK, 1.5, 5.0, 0.2)
	_hl(Vector2(-8, -20), 3.0)
	_hl(Vector2(-4, -38), 2.5)


func _draw_monkey() -> void:
	var fur := Sketch.WOOD
	var tail := PackedVector2Array([Vector2(12, 40), Vector2(28, 48), Vector2(40, 42), Vector2(42, 32)])
	draw_polyline(tail, _LN, 6.0, true)
	draw_polyline(tail, fur, 3.0, true)
	_sh(_ell(Vector2(0, 22), 17.0, 20.0, 0.0), fur, Sketch.INK, 2.5, 1.0)
	_sh(_ell(Vector2(0, 26), 10.0, 12.0, 0.0, 12), Sketch.WOOD_LIGHT, Sketch.CLEAR, 0.0)
	for sgn in [-1.0, 1.0]:
		Sketch.line(self, Vector2(sgn * 14.0, 12.0), Vector2(sgn * 26.0, 6.0), _LN, 3.0, 2.0 + sgn, 0.3)
		_sh(_ell(Vector2(sgn * 10.0, 42.0), 8.0, 4.5, 0.0, 10), fur, Sketch.INK, 2.0, 4.0 + sgn, 0.3)
		Sketch.circle(self, Vector2(sgn * 18.0, -16.0), 7.0, fur, Sketch.INK, 2.2, 6.0 + sgn)
		Sketch.circle(self, Vector2(sgn * 34.0, 6.0), 13.0, Sketch.GOLD, Sketch.INK, 2.5, 8.0 + sgn)
		Sketch.circle(self, Vector2(sgn * 34.0, 6.0), 5.0, Sketch.GOLD.darkened(0.15), Sketch.INK, 1.5, 9.0 + sgn)
		_shine(Vector2(sgn * 34.0 - 7.0, -2.0), Vector2(sgn * 34.0 - 3.0, -6.0), 2.0)
	Sketch.circle(self, Vector2(0, -12), 18.0, fur, Sketch.INK, 2.5, 10.0)
	_sh(_ell(Vector2(0, -8), 12.0, 10.0, 0.0, 14), Sketch.WOOD_LIGHT, Sketch.INK, 1.8, 11.0, 0.4)
	draw_circle(Vector2(-5, -12), 2.2, _LN)
	draw_circle(Vector2(5, -12), 2.2, _LN)
	draw_arc(Vector2(0, -6), 5.0, 0.3, PI - 0.3, 8, _LN, 1.8, true)
	_sh(PackedVector2Array([Vector2(-8, -28), Vector2(8, -28), Vector2(6, -38), Vector2(-6, -38)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.0, 12.0, 0.3)
	_hl(Vector2(-8, -20), 2.5)
	_arc_hatch(Vector2(0, 22), 13.0, 17.0, 0.3, 1.3, 4)
	for sgn in [-1.0, 1.0]:
		draw_line(Vector2(sgn * 44.0, -10.0), Vector2(sgn * 49.0, -18.0), Sketch.INK_SOFT, 1.6, true)
		draw_line(Vector2(sgn * 36.0, -14.0), Vector2(sgn * 38.0, -24.0), Sketch.INK_SOFT, 1.6, true)
		draw_line(Vector2(sgn * 28.0, -12.0), Vector2(sgn * 26.0, -20.0), Sketch.INK_SOFT, 1.6, true)


func _draw_whistle() -> void:
	var brass := Sketch.GOLD
	draw_arc(Vector2(-38, -6), 7.0, 0.0, TAU, 12, _LN, 3.0, true)
	_rd(Rect2(8, -10, 34, 18), 4.0, brass, Sketch.INK, 2.5, 1.0)
	_sh(_ell(Vector2(-10, 2), 26.0, 20.0, 0.0, 20), brass, Sketch.INK, 2.5, 2.0)
	_rd(Rect2(-14, -20, 14, 8), 2.0, Sketch.INK_SOFT, Sketch.INK, 1.8, 3.0)
	Sketch.circle(self, Vector2(-12, 4), 7.0, Sketch.GOLD.darkened(0.2), Sketch.INK, 1.5, 4.0)
	draw_line(Vector2(14, -2), Vector2(38, -2), Color(_LN, 0.3), 1.2, true)
	_shine(Vector2(-26, -8), Vector2(-18, -14), 3.0)
	_hl(Vector2(24, -6), 2.0)


func _draw_partyhat() -> void:
	_sh(PackedVector2Array([Vector2(-27, 36), Vector2(27, 36), Vector2(0, -38)]), Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.25), Sketch.INK, 2.5, 1.0)
	_sh(PackedVector2Array([Vector2(0, -38), Vector2(27, 36), Vector2(10, 36)]), Color(Sketch.INK, 0.10), Sketch.CLEAR, 0.0)
	for q in [Vector2(-6, 14), Vector2(8, 4), Vector2(-2, -12), Vector2(12, 22), Vector2(-14, 26)]:
		Sketch.circle(self, q, 3.5, Sketch.GOLD, Sketch.INK, 1.2, q.x)
	_rd(Rect2(-29, 32, 58, 9), 3.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.2, 3.0)
	Sketch.circle(self, Vector2(0, -41), 7.0, Sketch.CREAM, Sketch.INK, 2.0, 4.0)
	_shine(Vector2(-8, 22), Vector2(-2, -10), 2.0)


func _draw_puppet() -> void:
	_rd(Rect2(-22, -48, 44, 6), 3.0, Sketch.WOOD, Sketch.INK, 2.2, 1.0)
	var st := PackedVector2Array([Vector2(-14, -42), Vector2(-4, -30), Vector2(10, -42), Vector2(4, -30), Vector2(-18, -42), Vector2(-26, 2), Vector2(18, -42), Vector2(26, 2)])
	draw_multiline(st, Color(Sketch.INK_SOFT, 0.8), 1.2, true)
	_rd(Rect2(-8, 12, 7, 24), 3.0, Sketch.DUST_BLUE, Sketch.INK, 2.0, 2.0)
	_rd(Rect2(1, 12, 7, 24), 3.0, Sketch.DUST_BLUE, Sketch.INK, 2.0, 3.0)
	_sh(_ell(Vector2(-5, 40), 7.0, 4.0, 0.0, 10), Sketch.INK_SOFT, Sketch.INK, 1.5, 4.0, 0.2)
	_sh(_ell(Vector2(5, 40), 7.0, 4.0, 0.0, 10), Sketch.INK_SOFT, Sketch.INK, 1.5, 5.0, 0.2)
	Sketch.line(self, Vector2(-9, -6), Vector2(-26, 2), _LN, 3.0, 6.0, 0.3)
	Sketch.line(self, Vector2(9, -6), Vector2(26, 2), _LN, 3.0, 7.0, 0.3)
	_rd(Rect2(-10, -10, 20, 26), 5.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.5, 8.0)
	Sketch.circle(self, Vector2(0, -22), 11.0, Sketch.CREAM, Sketch.INK, 2.5, 9.0)
	draw_circle(Vector2(-4, -23), 1.8, _LN)
	draw_circle(Vector2(4, -23), 1.8, _LN)
	draw_arc(Vector2(0, -18), 4.0, 0.3, PI - 0.3, 6, _LN, 1.5, true)
	draw_circle(Vector2(0, 2), 2.0, Sketch.GOLD)
	_hl(Vector2(-4, -28), 2.0)


func _draw_snowglobe() -> void:
	Sketch.circle(self, Vector2(0, -6), 35.0, Color(Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.65), 0.85), Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-11, 8, 22, 15), 1.0, Sketch.CREAM, Sketch.INK, 1.8, 2.0)
	_sh(PackedVector2Array([Vector2(-14, 8), Vector2(14, 8), Vector2(0, -6)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.8, 3.0, 0.3)
	_rd(Rect2(-3, 14, 6, 9), 1.0, Sketch.WOOD_DARK, Sketch.CLEAR, 0.0)
	for q in [Vector2(-22, -22), Vector2(-6, -26), Vector2(14, -20), Vector2(24, -4), Vector2(-24, -2), Vector2(4, -12), Vector2(18, 4), Vector2(-16, 6)]:
		draw_circle(q, 1.8, Sketch.CREAM)
	_sh(PackedVector2Array([Vector2(-22, 24), Vector2(22, 24), Vector2(28, 44), Vector2(-28, 44)]), Sketch.WOOD_DARK, Sketch.INK, 2.5, 4.0)
	_grain(Rect2(-26, 26, 52, 16), 2, Color(Sketch.INK, 0.2), 5.0)
	draw_arc(Vector2(0, -6), 27.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.9), 3.0, true)


func _draw_pinwheel() -> void:
	Sketch.line(self, Vector2(0, -8), Vector2(6, 48), Sketch.WOOD_DARK, 3.5, 1.0, 0.4)
	var c := Vector2(0, -14)
	var cols: Array[Color] = [Sketch.DUST_BLUE, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.GOLD.lerp(Sketch.CREAM, 0.3), Sketch.SAGE]
	for k in 4:
		var a: float = k * PI * 0.5 - 0.3
		var tri := PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * 33.0, c + Vector2(cos(a + 0.95), sin(a + 0.95)) * 26.0])
		_sh(tri, cols[k], Sketch.INK, 2.2, 2.0 + k, 0.5)
		draw_line(c, c + Vector2(cos(a + 0.5), sin(a + 0.5)) * 18.0, Color(_LN, 0.2), 1.2, true)
	Sketch.circle(self, c, 3.5, Sketch.GOLD, Sketch.INK, 1.5, 9.0)
	_hl(c + Vector2(-1, -1), 1.2)


func _draw_cards() -> void:
	var off := Vector2(0, 40)
	var angs: Array[float] = [-0.5, 0.0, 0.5]
	for k in 3:
		var pts := _shift(_rr(Rect2(-16, -84, 32, 58), 4.0, angs[k]), off)
		_sh(pts, Sketch.CREAM, Sketch.INK, 2.2, 1.0 + k)
		if k < 2:
			var inner := _shift(_rr(Rect2(-11, -79, 22, 48), 2.0, angs[k]), off)
			_sh(inner, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.4), Sketch.INK_SOFT, 1.2, 5.0 + k, 0.4)
	var f := Vector2(-5, -72).rotated(0.5) + off
	var d := PackedVector2Array([f + Vector2(0, -6), f + Vector2(5, 0), f + Vector2(0, 6), f + Vector2(-5, 0)])
	_sh(d, Sketch.STAMP.lerp(Sketch.CREAM, 0.3), Sketch.INK, 1.2, 9.0, 0.2)
	var g := Vector2(5, -34).rotated(0.5) + off
	var d2 := PackedVector2Array([g + Vector2(0, -6), g + Vector2(5, 0), g + Vector2(0, 6), g + Vector2(-5, 0)])
	_sh(d2, Sketch.STAMP.lerp(Sketch.CREAM, 0.3), Sketch.INK, 1.2, 10.0, 0.2)
	Sketch.circle(self, off, 3.0, Sketch.GOLD, Sketch.INK, 1.5, 11.0)


func _draw_bouquet() -> void:
	var stems := PackedVector2Array([Vector2(0, 40), Vector2(-20, -8), Vector2(0, 40), Vector2(0, -22), Vector2(0, 40), Vector2(18, -10), Vector2(0, 40), Vector2(-8, -20), Vector2(0, 40), Vector2(8, -2)])
	draw_multiline(stems, Sketch.WOOD_DARK, 2.0, true)
	var heads: Array = [[Vector2(-20, -12), Sketch.ACCENT.lerp(Sketch.CREAM, 0.5)], [Vector2(0, -26), Sketch.DUST_BLUE], [Vector2(18, -14), Sketch.WOOD_LIGHT], [Vector2(-8, -22), Sketch.STONE], [Vector2(9, -4), Sketch.ACCENT.lerp(Sketch.PAPER, 0.6)]]
	for k in heads.size():
		var q: Vector2 = heads[k][0]
		_sh(_ell(q, 8.0, 10.0, 0.4 * k, 10), heads[k][1], Sketch.INK, 1.8, 2.0 + k, 0.3)
		draw_circle(q, 2.0, Color(_LN, 0.35))
	_sh(PackedVector2Array([Vector2(-14, 18), Vector2(14, 18), Vector2(8, 44), Vector2(-8, 44)]), Sketch.PAPER_DARK, Sketch.INK, 2.0, 8.0, 0.5)
	_rd(Rect2(-10, 16, 20, 7), 2.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.8, 9.0)
	Sketch.line(self, Vector2(-8, 20), Vector2(-20, 30), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), 2.2, 10.0, 0.2)


func _draw_oddglove() -> void:
	var wool := Sketch.DUST_BLUE.lerp(Sketch.STONE, 0.35)
	var xs: Array[float] = [-19.0, -9.5, 0.0, 9.5]
	var hs: Array[float] = [26.0, 34.0, 30.0, 22.0]
	for k in 4:
		_rd(Rect2(xs[k], -8.0 - hs[k], 10.0, hs[k] + 10.0), 4.0, wool, Sketch.INK, 2.2, 1.0 + k)
	_sh(_ell(Vector2(-23, 6), 8.0, 14.0, -0.5, 12), wool, Sketch.INK, 2.2, 6.0, 0.5)
	_rd(Rect2(-20, -8, 40, 40), 5.0, wool, Sketch.INK, 2.5, 7.0)
	_rd(Rect2(-21, 32, 42, 14), 3.0, Sketch.CREAM, Sketch.INK, 2.2, 8.0)
	for k in 5:
		Sketch.line(self, Vector2(-14 + k * 7, 33), Vector2(-14 + k * 7, 45), Sketch.INK_SOFT, 1.2, 9.0 + k, 0.1)
	_sh(PackedVector2Array([Vector2(2, 12), Vector2(14, 12), Vector2(14, 24), Vector2(2, 24)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK_SOFT, 1.2, 15.0, 0.3)
	draw_line(Vector2(4, 18), Vector2(12, 18), Sketch.INK_SOFT, 1.0, true)
	_shine(Vector2(-14, -6), Vector2(-14, 18), 2.0)


func _draw_alarm() -> void:
	var metal := Sketch.STONE
	Sketch.line(self, Vector2(-22, 38), Vector2(-30, 48), _LN, 3.0, 1.0, 0.2)
	Sketch.line(self, Vector2(22, 38), Vector2(30, 48), _LN, 3.0, 2.0, 0.2)
	Sketch.circle(self, Vector2(-23, -34), 11.0, metal, Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, Vector2(23, -34), 11.0, metal, Sketch.INK, 2.5, 4.0)
	Sketch.line(self, Vector2(0, -38), Vector2(0, -26), _LN, 3.0, 5.0, 0.2)
	Sketch.circle(self, Vector2(0, 4), 36.0, Sketch.DUST_BLUE.lerp(Sketch.STONE, 0.4), Sketch.INK, 2.5, 6.0)
	Sketch.circle(self, Vector2(0, 4), 28.0, Sketch.CREAM, Sketch.INK, 2.0, 7.0)
	for k in 4:
		var a: float = k * PI * 0.5
		var dir := Vector2(sin(a), -cos(a))
		Sketch.line(self, Vector2(0, 4) + dir * 21.0, Vector2(0, 4) + dir * 26.0, _LN, 2.0, 8.0 + k, 0.1)
	var ah: float = deg_to_rad(125.0)
	var am: float = deg_to_rad(24.0)
	Sketch.line(self, Vector2(0, 4), Vector2(0, 4) + Vector2(sin(ah), -cos(ah)) * 14.0, _LN, 3.0, 12.0, 0.2)
	Sketch.line(self, Vector2(0, 4), Vector2(0, 4) + Vector2(sin(am), -cos(am)) * 21.0, _LN, 2.2, 13.0, 0.2)
	draw_circle(Vector2(0, 4), 2.5, _LN)
	draw_arc(Vector2(0, 4), 31.0, PI * 1.15, PI * 1.45, 8, Color(Sketch.CREAM, 0.7), 2.5, true)


func _draw_teddy() -> void:
	var fur := Sketch.WOOD
	for sgn in [-1.0, 1.0]:
		_sh(_ell(Vector2(sgn * 15.0, 40.0), 9.0, 9.0, 0.0, 12), fur, Sketch.INK, 2.2, 1.0 + sgn)
		_sh(_ell(Vector2(sgn * 15.0, 41.0), 4.5, 4.5, 0.0, 8), Sketch.WOOD_LIGHT, Sketch.CLEAR, 0.0)
		_sh(_ell(Vector2(sgn * 28.0, 12.0), 8.0, 15.0, sgn * 0.4, 12), fur, Sketch.INK, 2.2, 3.0 + sgn)
		Sketch.circle(self, Vector2(sgn * 16.0, -38.0), 7.0, fur, Sketch.INK, 2.2, 5.0 + sgn)
		Sketch.circle(self, Vector2(sgn * 16.0, -38.0), 3.0, Sketch.WOOD_LIGHT, Sketch.CLEAR, 0.0)
	_sh(_ell(Vector2(0, 22), 23.0, 24.0, 0.0, 18), fur, Sketch.INK, 2.5, 7.0)
	_sh(_ell(Vector2(0, 26), 12.0, 14.0, 0.0, 12), Sketch.WOOD_LIGHT, Sketch.CLEAR, 0.0)
	_arc_hatch(Vector2(0, 22), 18.0, 22.0, 0.2, 1.3, 6)
	Sketch.circle(self, Vector2(0, -20), 21.0, fur, Sketch.INK, 2.5, 8.0)
	_sh(_ell(Vector2(0, -13), 10.0, 8.0, 0.0, 12), Sketch.WOOD_LIGHT, Sketch.INK, 1.8, 9.0, 0.3)
	draw_circle(Vector2(0, -16), 2.6, _LN)
	draw_arc(Vector2(0, -12), 4.0, 0.4, PI - 0.4, 6, _LN, 1.5, true)
	draw_circle(Vector2(-8, -24), 2.0, _LN)
	# oeil-bouton cousu en croix : détail qui distingue l'ours abîmé
	var bx := Vector2(8, -24)
	draw_line(bx + Vector2(-3, -3), bx + Vector2(3, 3), _LN, 1.8, true)
	draw_line(bx + Vector2(3, -3), bx + Vector2(-3, 3), _LN, 1.8, true)
	# noeud papillon
	var bow := Sketch.STAMP.lerp(Sketch.CREAM, 0.45)
	_sh(PackedVector2Array([Vector2(0, 2), Vector2(-12, -3), Vector2(-12, 8)]), bow, Sketch.INK, 1.6, 12.0, 0.2)
	_sh(PackedVector2Array([Vector2(0, 2), Vector2(12, -3), Vector2(12, 8)]), bow, Sketch.INK, 1.6, 13.0, 0.2)
	Sketch.circle(self, Vector2(0, 2), 3.0, bow.darkened(0.1), Sketch.INK, 1.4, 14.0)
	# pièce cousue sur le ventre
	_sh(PackedVector2Array([Vector2(6, 16), Vector2(18, 16), Vector2(18, 28), Vector2(6, 28)]), Sketch.CREAM, Sketch.INK_SOFT, 1.2, 10.0, 0.3)
	var stitch := PackedVector2Array([Vector2(8, 16), Vector2(8, 28), Vector2(12, 16), Vector2(12, 28), Vector2(16, 16), Vector2(16, 28)])
	draw_multiline(stitch, Color(Sketch.INK_SOFT, 0.7), 1.0, true)
	_hl(Vector2(-10, -30), 2.5)


func _draw_pipe() -> void:
	var stem := PackedVector2Array([Vector2(-44, 32), Vector2(-26, 30), Vector2(-10, 18)])
	draw_polyline(stem, _LN, 9.0, true)
	draw_polyline(stem, Sketch.INK_SOFT, 5.5, true)
	_rd(Rect2(-8, -18, 32, 34), 9.0, Sketch.WOOD_DARK, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-10, -26, 36, 9), 3.0, Sketch.STONE, Sketch.INK, 2.2, 2.0)
	_sh(_ell(Vector2(8, -22), 11.0, 3.0, 0.0, 10), Sketch.INK, Sketch.CLEAR, 0.0)
	_grain(Rect2(-6, -14, 28, 26), 4, Color(Sketch.INK, 0.25), 4.0)
	draw_polyline(PackedVector2Array([Vector2(8, -30), Vector2(12, -38), Vector2(6, -44), Vector2(10, -50)]), Color(Sketch.INK_SOFT, 0.25), 2.0, true)
	_shine(Vector2(-2, -8), Vector2(-2, 6), 2.5)


func _draw_diary() -> void:
	var cover := Sketch.ACCENT.lerp(Sketch.INK_SOFT, 0.45)
	_rd(Rect2(-30, -42, 60, 84), 5.0, cover, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-30, -42, 10, 84), 3.0, cover.darkened(0.15), Sketch.INK, 2.0, 2.0)
	_rd(Rect2(-12, -30, 28, 20), 2.0, Sketch.CREAM, Sketch.INK, 1.5, 3.0)
	Sketch.line(self, Vector2(-8, -22), Vector2(12, -22), Sketch.INK_SOFT, 1.3, 4.0, 0.2)
	Sketch.line(self, Vector2(-8, -16), Vector2(6, -16), Sketch.INK_SOFT, 1.3, 5.0, 0.2)
	_rd(Rect2(14, 2, 22, 10), 2.0, Sketch.GOLD, Sketch.INK, 2.0, 6.0)
	draw_arc(Vector2(24, 14), 6.0, PI, TAU, 8, _LN, 2.5, true)
	_rd(Rect2(16, 14, 16, 14), 3.0, Sketch.GOLD, Sketch.INK, 2.0, 7.0)
	draw_circle(Vector2(24, 21), 2.0, _LN)
	_grain(Rect2(-18, 14, 30, 24), 4, Color(Sketch.INK, 0.2), 6.0)
	_shine(Vector2(-14, -38), Vector2(-14, -14), 2.0)


func _draw_chocbox() -> void:
	var lid := Sketch.ACCENT.lerp(Sketch.PAPER, 0.5)
	_sh(PackedVector2Array([Vector2(-34, -2), Vector2(-28, -42), Vector2(32, -42), Vector2(38, -2)]), lid, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-4, -42, 8, 40), 0.5, Sketch.CREAM, Sketch.CLEAR, 0.0)
	Sketch.circle(self, Vector2(0, -22), 6.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.45), Sketch.INK, 1.5, 2.0)
	_rd(Rect2(-38, 0, 76, 42), 5.0, Sketch.WOOD_DARK, Sketch.INK, 2.5, 3.0)
	_rd(Rect2(-32, 6, 64, 30), 3.0, Sketch.INK_SOFT, Sketch.INK, 1.5, 4.0)
	for r in 2:
		for k in 4:
			_sh(_ell(Vector2(-21 + k * 14, 14 + r * 13), 6.0, 4.5, 0.0, 10), Sketch.WOOD_LIGHT, Sketch.INK, 1.2, 5.0 + r * 4 + k, 0.2)
	_hl(Vector2(-26, -36), 2.0)


func _draw_slipper() -> void:
	var sole := PackedVector2Array([Vector2(-42, 30), Vector2(-42, 14), Vector2(-24, 8), Vector2(0, -6), Vector2(26, -4), Vector2(40, 10), Vector2(42, 28), Vector2(30, 34), Vector2(-34, 34)])
	_sh(sole, Sketch.DUST_BLUE, Sketch.INK, 2.5, 1.0)
	_sh(_ell(Vector2(8, -1), 19.0, 6.0, -0.1, 14), Sketch.INK_SOFT, Sketch.INK, 1.8, 2.0, 0.4)
	_rd(Rect2(-43, 30, 86, 9), 3.0, Sketch.WOOD, Sketch.INK, 2.2, 3.0)
	_sh(_ell(Vector2(-22, 20), 7.0, 5.0, 0.0, 10), Sketch.PAPER_DARK, Sketch.INK, 1.8, 4.0, 0.3)
	var fuzz := PackedVector2Array([Vector2(24, 10), Vector2(28, 6), Vector2(30, 14), Vector2(35, 11), Vector2(34, 22), Vector2(39, 20)])
	draw_multiline(fuzz, Color(Sketch.CREAM, 0.7), 1.5, true)
	_shine(Vector2(-4, 6), Vector2(14, 14), 2.0)


func _draw_sword() -> void:
	var a: float = 0.7
	var blade := _rot(PackedVector2Array([Vector2(0, -52), Vector2(4, -16), Vector2(-4, -16)]), a)
	_sh(blade, Sketch.STONE.lightened(0.15), Sketch.INK, 2.0, 1.0, 0.5)
	_sh(_rr(Rect2(-3, -2, 6, 28), 2.0, a), Sketch.INK_SOFT, Sketch.INK, 2.0, 2.0, 0.4)
	var bell := PackedVector2Array()
	for i in 9:
		var ang: float = PI * i / 8.0
		bell.append(Vector2(cos(ang) * 15.0, -12.0 + sin(ang) * 14.0).rotated(a))
	_sh(bell, Sketch.GOLD, Sketch.INK, 2.5, 3.0, 0.6)
	_sh(_rr(Rect2(-19, -16, 38, 5), 2.0, a), Sketch.GOLD, Sketch.INK, 2.0, 4.0, 0.3)
	Sketch.circle(self, Vector2(0, 30).rotated(a), 5.5, Sketch.GOLD, Sketch.INK, 2.0, 5.0)
	_shine(Vector2(0, -44).rotated(a), Vector2(0, -22).rotated(a), 1.5)
	_hl(Vector2(-6, -8).rotated(a), 2.0)


func _draw_cardcrown() -> void:
	var card := Sketch.GOLD.lerp(Sketch.WOOD_LIGHT, 0.5)
	var crown := PackedVector2Array([Vector2(-38, 38), Vector2(-38, -14), Vector2(-19, 8), Vector2(0, -32), Vector2(19, 8), Vector2(38, -14), Vector2(38, 38)])
	_sh(crown, card, Sketch.INK, 2.5, 1.0, 0.8)
	var cor := PackedVector2Array()
	for k in 9:
		cor.append(Vector2(-32 + k * 8, 14)); cor.append(Vector2(-32 + k * 8, 36))
	draw_multiline(cor, Color(Sketch.WOOD_DARK, 0.45), 1.2, true)
	_rd(Rect2(-38, 24, 76, 14), 2.0, Sketch.WOOD_LIGHT, Sketch.INK, 2.0, 2.0)
	var jc: Array[Color] = [Sketch.STAMP.lerp(Sketch.CREAM, 0.4), Sketch.DUST_BLUE, Sketch.SAGE]
	for k in 3:
		Sketch.circle(self, Vector2(-20 + k * 20, 31), 4.0, jc[k], Sketch.INK, 1.5, 3.0 + k)
	Sketch.circle(self, Vector2(0, -22), 3.5, Sketch.CREAM, Sketch.INK, 1.5, 7.0)
	_hl(Vector2(-30, -6), 2.0)


func _draw_monocle() -> void:
	var chain := PackedVector2Array([Vector2(20, 16), Vector2(32, 28), Vector2(26, 40), Vector2(10, 46), Vector2(-6, 44)])
	draw_polyline(chain, _LN, 4.0, true)
	draw_polyline(chain, Sketch.GOLD, 2.0, true)
	Sketch.circle(self, Vector2(0, -8), 28.0, Color(Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.6), 0.45), Sketch.INK, 2.0, 1.0)
	draw_arc(Vector2(0, -8), 30.0, 0.0, TAU, 28, _LN, 8.0, true)
	draw_arc(Vector2(0, -8), 30.0, 0.0, TAU, 28, Sketch.GOLD, 4.5, true)
	draw_arc(Vector2(0, -8), 20.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.9), 3.0, true)
	_hl(Vector2(-10, -26), 2.0)


func _draw_signet() -> void:
	var gold := Sketch.GOLD.darkened(0.1)
	draw_arc(Vector2(0, 18), 24.0, 0.0, TAU, 30, _LN, 12.0, true)
	draw_arc(Vector2(0, 18), 24.0, 0.0, TAU, 30, gold, 7.5, true)
	_sh(_ell(Vector2(0, -12), 22.0, 17.0, 0.0, 20), gold, Sketch.INK, 2.5, 1.0)
	_sh(_ell(Vector2(0, -12), 15.0, 11.0, 0.0, 16), gold.lightened(0.12), Sketch.INK_SOFT, 1.5, 2.0, 0.4)
	_sh(PackedVector2Array([Vector2(-6, -18), Vector2(6, -18), Vector2(6, -10), Vector2(0, -4), Vector2(-6, -10)]), Sketch.INK_SOFT, Sketch.CLEAR, 0.0)
	_shine(Vector2(-14, -20), Vector2(-6, -26), 2.5)
	draw_arc(Vector2(0, 18), 27.0, PI * 0.6, PI * 0.9, 6, Color(Sketch.CREAM, 0.5), 2.0, true)


func _draw_novel() -> void:
	_sh(PackedVector2Array([Vector2(22, -38), Vector2(32, -34), Vector2(32, 40), Vector2(22, 38)]), Sketch.CREAM, Sketch.INK, 2.2, 1.0, 0.5)
	var pg := PackedVector2Array()
	for k in 6:
		pg.append(Vector2(24, -30 + k * 12)); pg.append(Vector2(31, -28 + k * 12))
	draw_multiline(pg, Color(Sketch.INK_SOFT, 0.5), 1.0, true)
	var cover := Sketch.WOOD_DARK.lerp(Sketch.ACCENT, 0.4)
	_rd(Rect2(-30, -42, 54, 80), 4.0, cover, Sketch.INK, 2.5, 2.0)
	Sketch.line(self, Vector2(-22, -42), Vector2(-22, 38), cover.darkened(0.25), 2.0, 3.0, 0.3)
	_rd(Rect2(-16, -30, 34, 22), 2.0, Sketch.CREAM, Sketch.INK, 1.5, 4.0)
	Sketch.line(self, Vector2(-10, -22), Vector2(12, -22), _LN, 1.8, 5.0, 0.2)
	Sketch.line(self, Vector2(-10, -15), Vector2(6, -15), Sketch.INK_SOFT, 1.3, 6.0, 0.2)
	_sh(PackedVector2Array([Vector2(-4, 38), Vector2(4, 38), Vector2(4, 48), Vector2(0, 44), Vector2(-4, 48)]), Sketch.STAMP.lerp(Sketch.PAPER, 0.4), Sketch.INK, 1.5, 7.0, 0.2)
	_grain(Rect2(-20, 6, 40, 30), 4, Color(Sketch.INK, 0.18), 8.0)
	_shine(Vector2(-16, -38), Vector2(-16, -34), 2.0)


func _draw_waxseal() -> void:
	var rib := Sketch.ACCENT.lerp(Sketch.CREAM, 0.5)
	_sh(PackedVector2Array([Vector2(-14, 14), Vector2(-2, 18), Vector2(-14, 48), Vector2(-24, 42)]), rib, Sketch.INK, 2.0, 1.0, 0.4)
	_sh(PackedVector2Array([Vector2(14, 14), Vector2(2, 18), Vector2(14, 48), Vector2(24, 42)]), rib, Sketch.INK, 2.0, 2.0, 0.4)
	var wax := Sketch.STAMP.lerp(Sketch.WOOD_DARK, 0.5)
	var blob := PackedVector2Array()
	for i in 14:
		var a: float = TAU * i / 14.0
		var r: float = 30.0 if i % 2 == 0 else 26.0
		blob.append(Vector2(cos(a) * r, -4.0 + sin(a) * r))
	_sh(blob, wax, Sketch.INK, 2.5, 3.0, 0.8)
	Sketch.circle(self, Vector2(0, -4), 18.0, wax.darkened(0.12), Sketch.INK, 1.8, 4.0)
	var star := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + i * PI / 5.0
		var r2: float = 10.0 if i % 2 == 0 else 4.5
		star.append(Vector2(cos(ang) * r2, -4.0 + sin(ang) * r2))
	_sh(star, wax.lightened(0.15), Sketch.CLEAR, 0.0)
	draw_arc(Vector2(0, -4), 24.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.55), 3.0, true)
	_hl(Vector2(-16, -22), 2.5)


func _draw_palette() -> void:
	_sh(_ell(Vector2(0, 8), 42.0, 31.0, 0.1, 24), Sketch.WOOD_LIGHT.lerp(Sketch.CREAM, 0.35), Sketch.INK, 2.5, 4.0)
	_arc_hatch(Vector2(0, 8), 34.0, 40.0, 0.2, 1.6, 8)
	_sh(_ell(Vector2(-20, 18), 7.0, 5.0, 0.0, 10), Sketch.PAPER, Sketch.INK, 2.0, 5.0, 0.3)
	var dabs: Array = [[Vector2(-26, -8), Sketch.STAMP.lerp(Sketch.CREAM, 0.4)], [Vector2(-8, -16), Sketch.DUST_BLUE], [Vector2(12, -12), Sketch.GOLD], [Vector2(28, 2), Sketch.SAGE], [Vector2(22, 22), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4)], [Vector2(0, 28), Sketch.CREAM]]
	for k in dabs.size():
		_sh(_ell(dabs[k][0], 7.0, 5.5, 0.3 * k, 10), dabs[k][1], Sketch.INK, 1.4, 6.0 + k, 0.3)
		_hl(dabs[k][0] + Vector2(-2, -2), 1.3)
	# pinceau posé en travers, devant la palette
	Sketch.line(self, Vector2(48, -46), Vector2(20, -18), _LN, 5.0, 1.0, 0.3)
	Sketch.line(self, Vector2(48, -46), Vector2(20, -18), Sketch.WOOD_DARK, 3.0, 1.0, 0.3)
	Sketch.line(self, Vector2(20, -18), Vector2(11, -9), _LN, 8.0, 2.0, 0.2)
	Sketch.line(self, Vector2(20, -18), Vector2(11, -9), Sketch.STONE, 5.5, 2.0, 0.2)
	Sketch.line(self, Vector2(11, -9), Vector2(3, -1), _LN, 6.5, 3.0, 0.2)
	Sketch.line(self, Vector2(11, -9), Vector2(3, -1), Sketch.STAMP.lerp(Sketch.CREAM, 0.35), 4.0, 3.0, 0.2)
	_shine(Vector2(44, -44), Vector2(30, -30), 1.2)


func _draw_arms() -> void:
	var shield := PackedVector2Array([Vector2(-30, -40), Vector2(30, -40), Vector2(30, 0), Vector2(18, 26), Vector2(0, 44), Vector2(-18, 26), Vector2(-30, 0)])
	_sh(shield, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	_sh(PackedVector2Array([Vector2(-30, -40), Vector2(0, -40), Vector2(0, -2), Vector2(-30, -2)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.45), Sketch.CLEAR, 0.0)
	_sh(PackedVector2Array([Vector2(0, -2), Vector2(30, -2), Vector2(30, 0), Vector2(18, 26), Vector2(0, 44)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.45), Sketch.CLEAR, 0.0)
	Sketch.line(self, Vector2(0, -40), Vector2(0, 44), _LN, 2.0, 2.0, 0.3)
	Sketch.line(self, Vector2(-30, -2), Vector2(30, -2), _LN, 2.0, 3.0, 0.3)
	var star := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + i * PI / 5.0
		var r: float = 9.0 if i % 2 == 0 else 4.0
		star.append(Vector2(15.0 + cos(ang) * r, -21.0 + sin(ang) * r))
	_sh(star, Sketch.GOLD, Sketch.INK, 1.5, 4.0, 0.2)
	Sketch.circle(self, Vector2(-15, 18), 6.0, Sketch.GOLD, Sketch.INK, 1.5, 5.0)
	_shine(Vector2(-25, -34), Vector2(-25, -8), 2.0)


func _draw_horseshoe() -> void:
	var c := Vector2(0, -2)
	draw_arc(c, 27.0, -0.3, PI + 0.3, 28, _LN, 17.0, true)
	draw_arc(c, 27.0, -0.3, PI + 0.3, 28, Sketch.STONE.darkened(0.1), 12.0, true)
	for k in 7:
		var a: float = PI * (0.08 + k * 0.14)
		draw_circle(c + Vector2(cos(a), sin(a)) * 27.0, 2.0, _LN)
	draw_arc(c, 31.0, PI * 0.15, PI * 0.5, 8, Color(Sketch.CREAM, 0.5), 2.5, true)
	var rust := PackedVector2Array([Vector2(-24, 6), Vector2(-20, 10), Vector2(20, 14), Vector2(24, 18)])
	draw_multiline(rust, Color(Sketch.WOOD_DARK, 0.6), 2.0, true)


func _draw_clover() -> void:
	var stem := PackedVector2Array([Vector2(0, 2), Vector2(6, 18), Vector2(2, 34), Vector2(8, 48)])
	draw_polyline(stem, Sketch.SAGE.darkened(0.4), 4.0, true)
	var leaf := Sketch.SAGE.lerp(Sketch.CREAM, 0.1)
	for k in 4:
		var a: float = k * PI * 0.5 + PI * 0.25
		var d := Vector2(cos(a), sin(a))
		_sh(_ell(Vector2(0, -12) + d * 16.0, 14.0, 12.0, a, 14), leaf, Sketch.INK, 2.3, 1.0 + k, 0.5)
		draw_line(Vector2(0, -12) + d * 4.0, Vector2(0, -12) + d * 22.0, Color(_LN, 0.25), 1.2, true)
	Sketch.circle(self, Vector2(0, -12), 3.0, Sketch.SAGE.darkened(0.2), Sketch.INK, 1.5, 8.0)
	_hl(Vector2(-14, -28), 2.5)
	_hl(Vector2(14, -2), 2.0)


func _draw_paperstar() -> void:
	var c := Vector2(0, 2)
	var outer := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + i * PI / 5.0
		var r: float = 44.0 if i % 2 == 0 else 22.0
		outer.append(c + Vector2(cos(ang), sin(ang)) * r)
	for i in 10:
		var tri := PackedVector2Array([c, outer[i], outer[(i + 1) % 10]])
		var f := Sketch.SAGE.lerp(Sketch.CREAM, 0.35 if i % 2 == 0 else 0.7)
		_sh(tri, f, Sketch.CLEAR, 0.0)
	_sh(outer, Sketch.CLEAR, Sketch.INK, 2.5, 1.0, 0.6)
	var cr := PackedVector2Array()
	for i in 5:
		cr.append(c); cr.append(outer[i * 2])
	draw_multiline(cr, Color(_LN, 0.3), 1.2, true)
	_hl(Vector2(-4, -18), 2.0)


func _draw_globe() -> void:
	draw_arc(Vector2(0, -8), 38.0, PI * 0.2, PI * 0.8, 10, _LN, 6.0, true)
	draw_arc(Vector2(0, -8), 38.0, PI * 0.2, PI * 0.8, 10, Sketch.WOOD_DARK, 3.0, true)
	_rd(Rect2(-4, 28, 8, 12), 2.0, Sketch.WOOD_DARK, Sketch.INK, 2.0, 1.0)
	_sh(_ell(Vector2(0, 42), 24.0, 6.0, 0.0, 16), Sketch.WOOD_DARK, Sketch.INK, 2.2, 2.0, 0.5)
	Sketch.circle(self, Vector2(0, -8), 31.0, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.5, 3.0)
	_sh(PackedVector2Array([Vector2(-20, -24), Vector2(-6, -28), Vector2(-4, -14), Vector2(-14, -6), Vector2(-24, -12)]), Sketch.SAGE, Sketch.INK, 1.3, 4.0, 0.3)
	_sh(PackedVector2Array([Vector2(8, -8), Vector2(22, -12), Vector2(20, 6), Vector2(12, 14), Vector2(6, 4)]), Sketch.SAGE, Sketch.INK, 1.3, 5.0, 0.3)
	draw_arc(Vector2(0, -8), 31.0, -0.3, 0.3, 4, Sketch.CLEAR, 1.0)
	draw_line(Vector2(-31, -8), Vector2(31, -8), Color(_LN, 0.2), 1.0, true)
	draw_line(Vector2(0, -39), Vector2(0, 23), Color(_LN, 0.2), 1.0, true)
	draw_arc(Vector2(0, -8), 25.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.8), 3.0, true)


func _draw_boarding() -> void:
	_rd(Rect2(-42, -26, 84, 52), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	_rd(Rect2(-42, -26, 84, 11), 2.0, Sketch.SAGE, Sketch.CLEAR, 0.0)
	Sketch.line(self, Vector2(-42, -15), Vector2(42, -15), _LN, 1.5, 2.0, 0.2)
	var dots := PackedVector2Array()
	for k in 7:
		dots.append(Vector2(20, -12 + k * 5.5)); dots.append(Vector2(21, -11 + k * 5.5))
	draw_multiline(dots, Sketch.INK_SOFT, 2.0, true)
	_sh(_ell(Vector2(-12, 4), 17.0, 3.5, 0.0, 12), Sketch.INK_SOFT, Sketch.INK, 1.2, 3.0, 0.2)
	_sh(PackedVector2Array([Vector2(-14, 3), Vector2(-4, -11), Vector2(1, -11), Vector2(-4, 3), Vector2(-4, 5), Vector2(1, 19), Vector2(-4, 19), Vector2(-14, 5)]), Sketch.INK_SOFT, Sketch.INK, 1.2, 4.0, 0.2)
	Sketch.line(self, Vector2(-36, 20), Vector2(0, 20), Sketch.INK_SOFT, 1.3, 5.0, 0.2)
	Sketch.title(self, "A 404", Vector2(-40, -17), 9, Sketch.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
	_hl(Vector2(-38, -22), 2.0)


func _draw_nest() -> void:
	# brindilles qui dépassent de la silhouette
	Sketch.line(self, Vector2(-34, 10), Vector2(-48, -4), Sketch.WOOD_DARK, 2.4, 20.0, 0.3)
	Sketch.line(self, Vector2(32, 8), Vector2(47, -8), Sketch.WOOD_DARK, 2.4, 21.0, 0.3)
	Sketch.line(self, Vector2(-26, 2), Vector2(-34, -14), Sketch.WOOD_DARK, 2.0, 22.0, 0.3)
	_sh(_ell(Vector2(0, 16), 40.0, 20.0, 0.0, 22), Sketch.WOOD_DARK, Sketch.INK, 2.5, 1.0)
	# trois oeufs tachetés
	var egg := Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.6)
	_sh(_ell(Vector2(-12, 4), 9.0, 11.0, -0.2, 14), egg, Sketch.INK, 2.0, 2.0, 0.4)
	_sh(_ell(Vector2(12, 4), 9.0, 11.0, 0.2, 14), egg, Sketch.INK, 2.0, 5.0, 0.4)
	_sh(_ell(Vector2(0, -5), 9.0, 11.0, 0.0, 14), egg, Sketch.INK, 2.0, 6.0, 0.4)
	for q in [Vector2(-15, 6), Vector2(-9, 1), Vector2(10, 7), Vector2(15, 2), Vector2(-3, -8), Vector2(3, -2)]:
		draw_circle(q, 1.2, Sketch.SAGE.darkened(0.2))
	_hatch(Vector2(-16, -2), Vector2(-16, 12), 3, Vector2(3, 2), Color(Sketch.INK, 0.2))
	# bord tressé de brindilles
	var front := PackedVector2Array()
	for i in 11:
		var a: float = PI * i / 10.0
		front.append(Vector2(cos(a) * 40.0, 16.0 + sin(a) * 20.0))
	_sh(front, Sketch.WOOD, Sketch.INK, 2.5, 3.0, 0.6)
	var tw := PackedVector2Array()
	for k in 8:
		var a1: float = PI * (0.06 + k * 0.12)
		var a2: float = a1 + 0.55 - (k % 2) * 1.0
		tw.append(Vector2(cos(a1) * 37.0, 16.0 + sin(a1) * 17.0))
		tw.append(Vector2(cos(a2) * 29.0, 16.0 + sin(a2) * 12.0 + 2.0))
	draw_multiline(tw, Color(Sketch.WOOD_DARK, 0.9), 1.8, true)
	_hl(Vector2(-6, -9), 2.0)


func _draw_bottle() -> void:
	var a: float = -0.6
	var glass := Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.55)
	var water := PackedVector2Array([Vector2(-44, 44), Vector2(-30, 40), Vector2(-14, 46), Vector2(2, 41), Vector2(18, 47)])
	draw_polyline(water, Color(Sketch.DUST_BLUE, 0.6), 2.0, true)
	_sh(_rr(Rect2(-6, -36, 12, 26), 3.0, a), glass, Sketch.INK, 2.3, 1.0)
	_sh(_rr(Rect2(-14, -14, 28, 54), 9.0, a), glass, Sketch.INK, 2.5, 2.0)
	_sh(_rr(Rect2(-5, -44, 10, 9), 2.0, a), Sketch.WOOD, Sketch.INK, 2.0, 3.0)
	_sh(_rr(Rect2(-5, -6, 10, 34), 4.0, a), Sketch.PAPER, Sketch.INK_SOFT, 1.5, 4.0, 0.5)
	for k in 3:
		var y: float = -2.0 + k * 8.0
		Sketch.line(self, Vector2(-3, y).rotated(a), Vector2(3, y).rotated(a), Sketch.INK_SOFT, 1.0, 5.0 + k, 0.1)
	_shine(Vector2(-9, -6).rotated(a), Vector2(-9, 26).rotated(a), 2.5)


func _draw_anchor() -> void:
	var rope := PackedVector2Array([Vector2(6, -44), Vector2(22, -36), Vector2(14, -24), Vector2(26, -14)])
	draw_polyline(rope, Sketch.WOOD_DARK, 3.0, true)
	var iron := Sketch.INK_SOFT
	draw_arc(Vector2(0, 14), 30.0, PI * 0.1, PI * 0.9, 20, _LN, 11.0, true)
	draw_arc(Vector2(0, 14), 30.0, PI * 0.1, PI * 0.9, 20, iron, 6.5, true)
	_sh(PackedVector2Array([Vector2(-26, 28), Vector2(-40, 12), Vector2(-20, 16)]), iron, Sketch.INK, 2.2, 1.0, 0.3)
	_sh(PackedVector2Array([Vector2(26, 28), Vector2(40, 12), Vector2(20, 16)]), iron, Sketch.INK, 2.2, 2.0, 0.3)
	_rd(Rect2(-4, -30, 8, 74), 3.0, iron, Sketch.INK, 2.3, 3.0)
	_rd(Rect2(-17, -26, 34, 7), 3.0, iron, Sketch.INK, 2.3, 4.0)
	Sketch.circle(self, Vector2(0, -40), 8.0, Sketch.CLEAR, Sketch.INK, 3.0, 5.0)
	_shine(Vector2(-1, -14), Vector2(-1, 30), 1.5)
	draw_circle(Vector2(0, 14), 0.1, Sketch.CLEAR)
