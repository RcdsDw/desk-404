class_name ItemView
extends Control
## Icône d'un objet perdu, dessinée « au crayon », avec son nom en dessous.

signal pressed

const TILT := 0.08

var item_id: int = 0
var dim: bool = false:
	set(value):
		dim = value
		self_modulate = Color(1, 1, 1, 0.35 if dim else 1.0)
var show_label: bool = true
var label_on_hover: bool = false
var broken: bool = false
var special: bool = false

var _hover: float = 0.0
var _hovering: bool = false
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(120, 130)
	size = Vector2(120, 130)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_entered() -> void:
	_hovering = true


func _on_mouse_exited() -> void:
	_hovering = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()


func _process(delta: float) -> void:
	_time += delta
	_hover = move_toward(_hover, 1.0 if _hovering else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	var s: float = 1.0 + 0.1 * _hover
	var tilt: float = TILT if broken else 0.0
	draw_set_transform(Vector2(size.x * 0.5, 58.0 - 4.0 * _hover + 2.0 * sin(_time * 1.3 + item_id * 1.7)), tilt, Vector2(s, s))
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
	if broken:
		_draw_cracks()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if special:
		for k in 24:
			var a0: float = TAU * k / 24.0
			draw_arc(Vector2(size.x * 0.5, 58.0), 56.0, a0, a0 + TAU / 40.0, 4, Color(Sketch.GOLD, 0.6), 2.0, true)
	if show_label:
		var label: String = ""
		if item_id >= 0 and item_id < ItemsData.ITEMS.size():
			label = ItemsData.ITEMS[item_id]["name"]
		elif item_id >= 100:
			label = _dossier_item_name(item_id)
		var la: float = _hover if label_on_hover else 1.0
		if label != "" and la > 0.01:
			Sketch.text(self, label, Vector2(0.0, 122.0), 13, Color(Sketch.INK, la), HORIZONTAL_ALIGNMENT_CENTER, size.x)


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
	draw_polyline(main, Sketch.INK, 2.2, true)
	draw_polyline(PackedVector2Array([Vector2(2, -22), Vector2(14, -18), Vector2(20, -8)]), Sketch.INK, 1.6, true)
	draw_polyline(PackedVector2Array([Vector2(-6, -10), Vector2(-18, -6), Vector2(-24, 4)]), Sketch.INK, 1.6, true)
	# éclat manquant
	Sketch.shape(self, PackedVector2Array([Vector2(26, -32), Vector2(38, -26), Vector2(30, -18)]), Sketch.PAPER_DARK, Sketch.INK, 1.8, 77.0, 0.3)


func _draw_ball() -> void:
	Sketch.circle(self, Vector2.ZERO, 38.0, Sketch.SAGE.lerp(Sketch.GOLD, 0.5), Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2(-50, 0), 38.0, -0.85, 0.85, 16, Sketch.INK, 2.2, true)
	draw_arc(Vector2(50, 0), 38.0, PI - 0.85, PI + 0.85, 16, Sketch.INK, 2.2, true)


func _draw_music_box() -> void:
	# couvercle ouvert (derrière)
	var lid := PackedVector2Array([Vector2(-34, -3), Vector2(-28, -25), Vector2(30, -25), Vector2(36, -3)])
	Sketch.shape(self, lid, Sketch.WOOD_LIGHT, Sketch.INK, 2.5, 2.0)
	# corps
	Sketch.rrect(self, Rect2(-38, -3, 76, 41), 4.0, Sketch.WOOD, Sketch.INK, 2.5, 3.0)
	Sketch.line(self, Vector2(-30, 8), Vector2(30, 8), Sketch.WOOD_DARK, 2.0, 4.0)
	# manivelle
	Sketch.line(self, Vector2(38, 20), Vector2(46, 20), Sketch.INK, 2.5, 5.0, 0.3)
	Sketch.line(self, Vector2(46, 20), Vector2(46, 30), Sketch.INK, 2.5, 6.0, 0.3)
	Sketch.circle(self, Vector2(46, 32), 3.5, Sketch.GOLD, Sketch.INK, 2.0, 7.0)
	# note de musique
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(12, -33), 5.5, 4.0, 12), Sketch.INK, Sketch.INK, 1.5, 8.0, 0.2)
	Sketch.line(self, Vector2(17, -33), Vector2(17, -49), Sketch.INK, 2.2, 9.0, 0.2)
	Sketch.line(self, Vector2(17, -49), Vector2(26, -43), Sketch.INK, 2.2, 10.0, 0.2)


func _draw_watch() -> void:
	var c := Vector2(0, 6)
	# anneau et couronne
	Sketch.circle(self, Vector2(0, -42), 8.0, Sketch.CLEAR, Sketch.INK, 3.0, 2.0)
	Sketch.rrect(self, Rect2(-5, -37, 10, 8), 2.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	# boîtier et cadran
	Sketch.circle(self, c, 38.0, Sketch.GOLD, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, c, 30.0, Sketch.CREAM, Sketch.INK, 2.0, 5.0)
	# graduations
	for k in 4:
		var a: float = k * PI * 0.5
		var dir := Vector2(sin(a), -cos(a))
		Sketch.line(self, c + dir * 23.0, c + dir * 28.0, Sketch.INK, 2.2, 6.0 + k, 0.2)
	# aiguilles arrêtées à 14h12 : heure 66°, minute 72°
	var ha: float = deg_to_rad(66.0)
	var ma: float = deg_to_rad(72.0)
	Sketch.line(self, c, c + Vector2(sin(ha), -cos(ha)) * 15.0, Sketch.INK, 3.0, 11.0, 0.2)
	Sketch.line(self, c, c + Vector2(sin(ma), -cos(ma)) * 23.0, Sketch.INK, 2.2, 12.0, 0.2)
	Sketch.circle(self, c, 2.5, Sketch.INK, Sketch.INK, 1.0, 13.0)


func _draw_letter() -> void:
	Sketch.rrect(self, Rect2(-44, -28, 88, 58), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-43, 29), Vector2(-10, 0), Sketch.INK, 1.8, 2.0, 0.6)
	Sketch.line(self, Vector2(43, 29), Vector2(10, 0), Sketch.INK, 1.8, 3.0, 0.6)
	var flap := PackedVector2Array([Vector2(-44, -28), Vector2(44, -28), Vector2(0, 6)])
	Sketch.shape(self, flap, Sketch.PAPER_DARK, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, Vector2(0, 6), 8.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 5.0)


func _draw_medal() -> void:
	var left := PackedVector2Array([Vector2(-26, -46), Vector2(-10, -46), Vector2(12, -6), Vector2(-4, -6)])
	var right := PackedVector2Array([Vector2(26, -46), Vector2(10, -46), Vector2(-12, -6), Vector2(4, -6)])
	Sketch.shape(self, left, Sketch.DUST_BLUE, Sketch.INK, 2.5, 1.0)
	Sketch.shape(self, right, Sketch.DUST_BLUE, Sketch.INK, 2.5, 2.0)
	var c := Vector2(0, 14)
	Sketch.circle(self, c, 30.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, c, 23.0, Sketch.CLEAR, Sketch.INK, 1.5, 4.0)
	var star := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + i * PI / 5.0
		var r: float = 16.0 if i % 2 == 0 else 7.0
		star.append(c + Vector2(cos(ang), sin(ang)) * r)
	Sketch.shape(self, star, Sketch.CREAM, Sketch.INK, 2.0, 5.0, 0.5)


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
	Sketch.shape(self, outline, Sketch.ACCENT.lerp(Sketch.CREAM, 0.6), Sketch.INK, 2.5, 1.0)
	# barbes
	for i in range(1, 10, 2):
		var u2: float = i / 10.0
		var ax2: Vector2 = p0.lerp(p1, 0.2 + 0.8 * u2)
		var w2: float = 15.0 * sin(PI * pow(u2, 0.7))
		var tip := dir * 6.0
		Sketch.line(self, ax2, ax2 + nrm * w2 * 0.9 + tip, Sketch.INK, 1.2, 2.0 + i, 0.2)
		Sketch.line(self, ax2, ax2 - nrm * w2 * 0.9 + tip, Sketch.INK, 1.2, 20.0 + i, 0.2)
	# tige
	Sketch.line(self, p0 - dir * 4.0, p1, Sketch.INK, 2.5, 3.0, 0.4)


func _draw_key() -> void:
	# tige et dents
	Sketch.rrect(self, Rect2(-5, -12, 10, 56), 3.0, Sketch.GOLD, Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(5, 24, 15, 8), 2.0, Sketch.GOLD, Sketch.INK, 2.5, 2.0)
	Sketch.rrect(self, Rect2(5, 36, 11, 8), 2.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	# anneau percé
	Sketch.circle(self, Vector2(0, -28), 18.0, Sketch.GOLD, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, Vector2(0, -28), 7.0, Sketch.CREAM, Sketch.INK, 2.0, 5.0)


func _draw_sprout() -> void:
	# tige (sous les feuilles)
	Sketch.line(self, Vector2(0, 24), Vector2(0, -22), Sketch.SAGE.darkened(0.35), 4.0, 1.0, 0.8)
	# feuilles
	var leaf_l := PackedVector2Array([Vector2(0, -4), Vector2(-12, -24), Vector2(-32, -28), Vector2(-40, -14), Vector2(-22, -2)])
	var leaf_r := PackedVector2Array([Vector2(0, -16), Vector2(12, -36), Vector2(30, -42), Vector2(40, -28), Vector2(24, -16)])
	Sketch.shape(self, leaf_l, Sketch.SAGE, Sketch.INK, 2.5, 2.0)
	Sketch.shape(self, leaf_r, Sketch.SAGE, Sketch.INK, 2.5, 3.0)
	# tertre de terre
	var mound := PackedVector2Array()
	for i in 13:
		var a: float = PI * i / 12.0
		mound.append(Vector2(-40.0 + 80.0 * i / 12.0, 42.0 - 24.0 * sin(a)))
	Sketch.shape(self, mound, Sketch.WOOD_DARK, Sketch.INK, 2.5, 4.0)


func _draw_pocketwatch() -> void:
	var c := Vector2(0, 8)
	var chain := Sketch.STONE.darkened(0.2)
	draw_polyline(PackedVector2Array([Vector2(0, -38), Vector2(-14, -44), Vector2(-30, -40), Vector2(-40, -26), Vector2(-36, -12)]), chain, 3.0, true)
	Sketch.circle(self, Vector2(0, -38), 7.0, Sketch.CLEAR, Sketch.INK, 3.0, 2.0)
	Sketch.rrect(self, Rect2(-5, -34, 10, 7), 2.0, Sketch.STONE, Sketch.INK, 2.5, 3.0)
	Sketch.circle(self, c, 34.0, Sketch.STONE, Sketch.INK, 2.5, 4.0)
	Sketch.circle(self, c, 27.0, Sketch.CREAM, Sketch.INK, 2.0, 5.0)
	for k in 12:
		var a: float = k * PI / 6.0
		var dir := Vector2(sin(a), -cos(a))
		var l: float = 5.0 if k % 3 == 0 else 2.5
		Sketch.line(self, c + dir * (25.0 - l), c + dir * 25.0, Sketch.INK, 1.8, 6.0 + k, 0.0)
	var ha: float = deg_to_rad(66.0)
	var ma: float = deg_to_rad(72.0)
	Sketch.line(self, c, c + Vector2(sin(ha), -cos(ha)) * 13.0, Sketch.INK, 3.0, 21.0, 0.2)
	Sketch.line(self, c, c + Vector2(sin(ma), -cos(ma)) * 21.0, Sketch.INK, 2.2, 22.0, 0.2)
	Sketch.circle(self, c, 2.5, Sketch.INK, Sketch.INK, 1.0, 23.0)


func _draw_score() -> void:
	var left := PackedVector2Array([Vector2(-36, -42), Vector2(8, -42), Vector2(0, -26), Vector2(14, -10), Vector2(4, 6), Vector2(16, 22), Vector2(6, 42), Vector2(-36, 42)])
	Sketch.shape(self, left, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	var right := PackedVector2Array([Vector2(24, -28), Vector2(42, -34), Vector2(44, 12), Vector2(30, 18), Vector2(34, -4)])
	Sketch.shape(self, right, Sketch.CREAM, Sketch.INK, 2.5, 2.0)
	for k in 4:
		var y: float = -20.0 + k * 7.0
		Sketch.line(self, Vector2(-30, y), Vector2(-4, y), Sketch.INK_SOFT, 1.2, 3.0 + k, 0.3)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(-22, -6), 4.0, 3.0, 10), Sketch.INK, Sketch.INK, 1.0, 8.0, 0.1)
	Sketch.line(self, Vector2(-18, -6), Vector2(-18, -26), Sketch.INK, 1.8, 9.0, 0.2)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(-8, -13), 4.0, 3.0, 10), Sketch.INK, Sketch.INK, 1.0, 10.0, 0.1)
	Sketch.line(self, Vector2(-4, -13), Vector2(-4, -31), Sketch.INK, 1.8, 11.0, 0.2)
	for k in 3:
		var y2: float = 4.0 + k * 7.0
		Sketch.line(self, Vector2(-30, y2), Vector2(4, y2 + 2.0 * k), Sketch.INK_SOFT, 1.2, 12.0 + k, 0.3)
	Sketch.line(self, Vector2(30, -14), Vector2(38, -14), Sketch.INK_SOFT, 1.2, 15.0, 0.2)
	Sketch.line(self, Vector2(34, -6), Vector2(40, -6), Sketch.INK_SOFT, 1.2, 16.0, 0.2)


func _draw_tennis() -> void:
	var ball := Sketch.SAGE.lerp(Sketch.GOLD, 0.6)
	Sketch.circle(self, Vector2(0, 4), 36.0, ball, Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2(-48, 4), 36.0, -0.8, 0.8, 16, Sketch.INK, 2.2, true)
	draw_arc(Vector2(48, 4), 36.0, PI - 0.8, PI + 0.8, 16, Sketch.INK, 2.2, true)
	# marques de dents
	for k in 3:
		var p := Vector2(14 + k * 9, -24 + k * 9)
		Sketch.line(self, p, p + Vector2(5, -3), Sketch.INK, 1.8, 3.0 + k, 0.1)
		Sketch.line(self, p + Vector2(-3, 4), p + Vector2(3, 6), Sketch.INK, 1.8, 6.0 + k, 0.1)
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
		Sketch.line(self, c + dir * 22.0, c + dir * 27.0, Sketch.INK, 2.0, 4.0 + k, 0.1)
	var north := PackedVector2Array([Vector2(0, -22), Vector2(5, 0), Vector2(-5, 0)])
	var south := PackedVector2Array([Vector2(0, 22), Vector2(5, 0), Vector2(-5, 0)])
	var ang: float = 0.6
	var n2 := _rot(north, ang)
	var s2 := _rot(south, ang)
	for i in 3:
		n2[i] += c
		s2[i] += c
	Sketch.shape(self, n2, Sketch.STAMP.lerp(Sketch.CREAM, 0.35), Sketch.INK, 1.8, 5.0, 0.3)
	Sketch.shape(self, s2, Sketch.STONE, Sketch.INK, 1.8, 6.0, 0.3)
	# fêlure du verre
	draw_polyline(PackedVector2Array([Vector2(-20, -14), Vector2(-8, -6), Vector2(-12, 6), Vector2(2, 14), Vector2(0, 28)]), Sketch.INK, 1.8, true)
	draw_polyline(PackedVector2Array([Vector2(-8, -6), Vector2(4, -12)]), Sketch.INK, 1.4, true)


func _draw_kite() -> void:
	var body := PackedVector2Array([Vector2(0, -46), Vector2(26, -14), Vector2(0, 20), Vector2(-26, -14)])
	var wing_r := PackedVector2Array([Vector2(0, -46), Vector2(26, -14), Vector2(0, 20)])
	Sketch.shape(self, body, Sketch.DUST_BLUE, Sketch.INK, 2.5, 1.0)
	Sketch.shape(self, wing_r, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.4), Sketch.CLEAR, 0.0, 1.0)
	Sketch.line(self, Vector2(0, -46), Vector2(0, 20), Sketch.INK, 1.8, 2.0, 0.3)
	Sketch.line(self, Vector2(-26, -14), Vector2(26, -14), Sketch.INK, 1.8, 3.0, 0.3)
	var tail := PackedVector2Array([Vector2(0, 20), Vector2(-8, 28), Vector2(6, 36), Vector2(-6, 44), Vector2(4, 50)])
	draw_polyline(tail, Sketch.INK, 2.0, true)
	for k in 2:
		var p: Vector2 = tail[2 + k]
		var bow := PackedVector2Array([p, p + Vector2(-8, -4), p + Vector2(-8, 4)])
		var bow2 := PackedVector2Array([p, p + Vector2(8, -4), p + Vector2(8, 4)])
		Sketch.shape(self, bow, Sketch.ACCENT.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.5, 4.0 + k, 0.2)
		Sketch.shape(self, bow2, Sketch.ACCENT.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.5, 6.0 + k, 0.2)


func _draw_notebook() -> void:
	var cover := Sketch.ACCENT.lerp(Sketch.CREAM, 0.55)
	Sketch.rrect(self, Rect2(-30, -42, 60, 82), 4.0, cover, Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-30, -42, 12, 82), 3.0, cover.darkened(0.15), Sketch.INK, 2.0, 2.0)
	Sketch.rrect(self, Rect2(-10, -28, 32, 26), 3.0, Sketch.CREAM, Sketch.INK, 1.8, 3.0)
	for k in 3:
		Sketch.line(self, Vector2(-5, -21 + k * 7), Vector2(17 - 3 * k, -21 + k * 7), Sketch.INK_SOFT, 1.4, 4.0 + k, 0.3)
	Sketch.line(self, Vector2(24, -42), Vector2(24, 40), Sketch.INK, 1.5, 8.0, 0.3)
	var rib := PackedVector2Array([Vector2(8, 40), Vector2(16, 40), Vector2(16, 50), Vector2(12, 46), Vector2(8, 50)])
	Sketch.shape(self, rib, Sketch.STAMP.lerp(Sketch.PAPER, 0.4), Sketch.INK, 1.8, 9.0, 0.3)


func _draw_telescope() -> void:
	var a: float = -0.45
	Sketch.line(self, Vector2(0, 8), Vector2(-20, 48), Sketch.INK, 3.0, 1.0, 0.4)
	Sketch.line(self, Vector2(0, 8), Vector2(18, 48), Sketch.INK, 3.0, 2.0, 0.4)
	Sketch.line(self, Vector2(0, 8), Vector2(0, 48), Sketch.INK, 2.5, 3.0, 0.4)
	var eye := _rot(PackedVector2Array([Vector2(-40, -4), Vector2(-28, -6), Vector2(-28, 6), Vector2(-40, 4)]), a)
	Sketch.shape(self, eye, Sketch.STONE, Sketch.INK, 2.5, 4.0, 0.5)
	Sketch.shape(self, _rot(PackedVector2Array([Vector2(-30, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-30, 8)]), a), Sketch.WOOD, Sketch.INK, 2.5, 5.0, 0.8)
	Sketch.shape(self, _rot(PackedVector2Array([Vector2(8, -11), Vector2(34, -15), Vector2(34, 15), Vector2(8, 11)]), a), Sketch.STONE, Sketch.INK, 2.5, 6.0, 0.8)
	Sketch.line(self, Vector2(-18, -8).rotated(a), Vector2(-18, 8).rotated(a), Sketch.INK, 2.0, 7.0, 0.2)
	Sketch.line(self, Vector2(-4, -8).rotated(a), Vector2(-4, 8).rotated(a), Sketch.INK, 2.0, 8.0, 0.2)
	Sketch.shape(self, _rot(PackedVector2Array([Vector2(33, -13), Vector2(37, -13), Vector2(37, 13), Vector2(33, 13)]), a), Sketch.DUST_BLUE, Sketch.INK, 1.8, 9.0, 0.3)


func _draw_can() -> void:
	var metal := Sketch.STONE.lerp(Sketch.DUST_BLUE, 0.4)
	draw_arc(Vector2(-4, -8), 18.0, PI, TAU, 14, Sketch.INK, 6.0, true)
	draw_arc(Vector2(-4, -8), 18.0, PI, TAU, 14, metal, 2.5, true)
	var spout := PackedVector2Array([Vector2(16, 8), Vector2(16, 22), Vector2(46, -16), Vector2(40, -22)])
	Sketch.shape(self, spout, metal, Sketch.INK, 2.5, 1.0, 0.6)
	Sketch.rrect(self, Rect2(-28, -8, 46, 46), 5.0, metal, Sketch.INK, 2.5, 2.0)
	Sketch.line(self, Vector2(-28, 4), Vector2(18, 4), Sketch.INK_SOFT, 1.5, 3.0, 0.3)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(44, -22), 6.0, 10.0, 10), Sketch.STONE, Sketch.INK, 2.2, 4.0, 0.3)
	for k in 3:
		Sketch.circle(self, Vector2(50, -6 + k * 9), 2.2, Sketch.DUST_BLUE, Sketch.INK, 1.2, 5.0 + k)


func _draw_glove() -> void:
	var leather := Sketch.WOOD_DARK.lerp(Sketch.STAMP, 0.25)
	Sketch.rrect(self, Rect2(-20, 20, 40, 26), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	for k in 3:
		Sketch.line(self, Vector2(-8 + k * 8, 26), Vector2(-4 + k * 8, 40), Sketch.INK_SOFT, 1.5, 2.0 + k, 0.2)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(0, -8), 32.0, 30.0, 22), leather, Sketch.INK, 2.5, 5.0)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(-26, 6), 10.0, 14.0, 14), leather, Sketch.INK, 2.5, 6.0, 0.8)
	draw_arc(Vector2(4, -8), 18.0, PI * 1.1, PI * 1.9, 10, Sketch.INK, 1.8, true)
	draw_arc(Vector2(-6, -16), 16.0, PI * 1.1, PI * 1.55, 8, Color(Sketch.CREAM, 0.6), 3.0, true)


func _draw_thimble() -> void:
	var dome := PackedVector2Array()
	for i in 9:
		var a: float = PI + PI * i / 8.0
		dome.append(Vector2(cos(a) * 22.0, -14.0 + sin(a) * 22.0))
	dome.append(Vector2(30, 28))
	dome.append(Vector2(-30, 28))
	Sketch.shape(self, dome, Sketch.STONE, Sketch.INK, 2.5, 1.0, 0.8)
	Sketch.rrect(self, Rect2(-32, 26, 64, 14), 4.0, Sketch.STONE.lightened(0.1), Sketch.INK, 2.5, 2.0)
	for r in 3:
		for k in 4 - (1 if r == 0 else 0):
			var off: float = 0.0 if r == 0 else (7.0 if r % 2 == 1 else 0.0)
			var x: float = -15.0 + k * 10.0 + off + (5.0 if r == 0 else 0.0)
			draw_circle(Vector2(x, -18.0 + r * 12.0), 2.0, Color(Sketch.INK, 0.55))


func _draw_nose() -> void:
	var red := Sketch.STAMP.lerp(Sketch.PAPER_DARK, 0.25)
	draw_polyline(PackedVector2Array([Vector2(-26, 0), Vector2(-38, -14), Vector2(-46, -30)]), Sketch.INK_SOFT, 2.0, true)
	draw_polyline(PackedVector2Array([Vector2(26, 0), Vector2(38, -14), Vector2(46, -30)]), Sketch.INK_SOFT, 2.0, true)
	Sketch.circle(self, Vector2(0, 6), 28.0, red, Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2(0, 6), 19.0, PI * 1.1, PI * 1.45, 8, Color(Sketch.CREAM, 0.8), 4.0, true)
	Sketch.circle(self, Vector2(-8, -10), 2.5, Sketch.CREAM, Sketch.CLEAR, 0.0, 2.0)


func _draw_camera() -> void:
	Sketch.rrect(self, Rect2(-40, -22, 24, 44), 4.0, Sketch.STONE.darkened(0.25), Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-36, -32, 14, 10), 2.0, Sketch.STONE, Sketch.INK, 2.0, 2.0)
	var bell := PackedVector2Array([Vector2(-16, -17), Vector2(8, -28), Vector2(8, 28), Vector2(-16, 17)])
	Sketch.shape(self, bell, Sketch.PAPER_DARK, Sketch.INK, 2.5, 3.0, 0.6)
	for k in 3:
		var x: float = -10.0 + k * 6.0
		Sketch.line(self, Vector2(x, -17.0 - k * 3.5), Vector2(x, 17.0 + k * 3.5), Sketch.INK_SOFT, 1.6, 4.0 + k, 0.2)
	Sketch.rrect(self, Rect2(8, -30, 10, 60), 3.0, Sketch.WOOD_DARK, Sketch.INK, 2.5, 7.0)
	Sketch.rrect(self, Rect2(18, -12, 14, 24), 3.0, Sketch.STONE, Sketch.INK, 2.5, 8.0)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(36, 0), 6.0, 14.0, 12), Sketch.DUST_BLUE, Sketch.INK, 2.0, 9.0, 0.4)
	Sketch.rrect(self, Rect2(-42, 24, 84, 8), 3.0, Sketch.WOOD, Sketch.INK, 2.5, 10.0)


func _draw_harmonica() -> void:
	Sketch.rrect(self, Rect2(-42, -15, 84, 30), 4.0, Sketch.STONE, Sketch.INK, 2.5, 1.0)
	for k in 8:
		draw_rect(Rect2(-35.0 + k * 9.0, -4.0, 6.0, 8.0), Color(Sketch.INK, 0.75))
	Sketch.rrect(self, Rect2(-48, -18, 12, 36), 4.0, Sketch.GOLD, Sketch.INK, 2.5, 2.0)
	Sketch.rrect(self, Rect2(36, -18, 12, 36), 4.0, Sketch.GOLD, Sketch.INK, 2.5, 3.0)
	Sketch.line(self, Vector2(-34, -10), Vector2(34, -10), Sketch.CREAM, 1.5, 4.0, 0.2)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(-4, -34), 4.0, 3.0, 10), Sketch.INK, Sketch.INK, 1.0, 5.0, 0.1)
	Sketch.line(self, Vector2(0, -34), Vector2(0, -46), Sketch.INK, 1.8, 6.0, 0.2)


func _draw_ring() -> void:
	var c := Vector2(0, 14)
	draw_arc(c, 21.0, 0.0, TAU, 36, Sketch.INK, 13.0, true)
	draw_arc(c, 21.0, 0.0, TAU, 36, Sketch.GOLD, 8.5, true)
	draw_arc(c, 24.0, PI * 1.15, PI * 1.45, 8, Color(Sketch.CREAM, 0.7), 2.0, true)
	Sketch.rrect(self, Rect2(-7, -14, 14, 8), 2.0, Sketch.GOLD, Sketch.INK, 2.0, 1.0)
	var gem := PackedVector2Array([Vector2(0, -42), Vector2(12, -30), Vector2(0, -14), Vector2(-12, -30)])
	Sketch.shape(self, gem, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.4), Sketch.INK, 2.2, 2.0, 0.5)
	Sketch.line(self, Vector2(-12, -30), Vector2(12, -30), Sketch.INK, 1.4, 3.0, 0.1)


func _draw_torch() -> void:
	var a: float = -0.6
	var beam := Color(Sketch.GOLD, 0.8)
	for k in 3:
		var y: float = -10.0 + k * 10.0
		Sketch.line(self, Vector2(38, y).rotated(a), Vector2(50, y * 1.8).rotated(a), beam, 2.0, 1.0 + k, 0.2)
	Sketch.shape(self, _rr(Rect2(-40, -9, 52, 18), 4.0, a), Sketch.STONE, Sketch.INK, 2.5, 4.0, 0.8)
	Sketch.shape(self, _rot(PackedVector2Array([Vector2(12, -10), Vector2(32, -18), Vector2(32, 18), Vector2(12, 10)]), a), Sketch.GOLD, Sketch.INK, 2.5, 5.0, 0.8)
	Sketch.shape(self, _rot(PackedVector2Array([Vector2(32, -15), Vector2(36, -13), Vector2(36, 13), Vector2(32, 15)]), a), Sketch.CREAM, Sketch.INK, 1.8, 6.0, 0.3)
	Sketch.shape(self, _rr(Rect2(-20, -13, 10, 5), 1.5, a), Sketch.INK, Sketch.INK, 1.5, 7.0, 0.2)
	Sketch.line(self, Vector2(-30, -9).rotated(a), Vector2(-30, 9).rotated(a), Sketch.INK_SOFT, 1.5, 8.0, 0.2)


func _draw_jar() -> void:
	var jam := Sketch.STAMP.lerp(Sketch.WOOD, 0.55)
	Sketch.rrect(self, Rect2(-26, -20, 52, 62), 8.0, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.6), Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-23, -4, 46, 43), 6.0, jam, Sketch.CLEAR, 0.0, 2.0)
	Sketch.rrect(self, Rect2(-30, -34, 60, 15), 3.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.5, 3.0)
	for k in 5:
		Sketch.line(self, Vector2(-20 + k * 10, -33), Vector2(-20 + k * 10, -20), Sketch.CREAM, 1.5, 4.0 + k, 0.1)
	Sketch.line(self, Vector2(-28, -27), Vector2(28, -27), Sketch.CREAM, 1.5, 9.0, 0.1)
	Sketch.rrect(self, Rect2(-16, 6, 32, 22), 3.0, Sketch.CREAM, Sketch.INK, 1.8, 10.0)
	Sketch.line(self, Vector2(-10, 14), Vector2(10, 14), Sketch.INK_SOFT, 1.5, 11.0, 0.2)
	Sketch.line(self, Vector2(-10, 21), Vector2(4, 21), Sketch.INK_SOFT, 1.5, 12.0, 0.2)


func _draw_balloon() -> void:
	var col := Sketch.STAMP.lerp(Sketch.CREAM, 0.55)
	draw_polyline(PackedVector2Array([Vector2(0, 22), Vector2(-6, 30), Vector2(5, 38), Vector2(-4, 46), Vector2(2, 50)]), Sketch.INK_SOFT, 1.8, true)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(0, -14), 27.0, 33.0, 22), col, Sketch.INK, 2.5, 1.0)
	Sketch.shape(self, PackedVector2Array([Vector2(-6, 24), Vector2(6, 24), Vector2(0, 16)]), col.darkened(0.1), Sketch.INK, 2.0, 2.0, 0.3)
	draw_arc(Vector2(-4, -16), 18.0, PI * 1.05, PI * 1.45, 8, Color(Sketch.CREAM, 0.8), 3.5, true)


func _draw_top() -> void:
	Sketch.rrect(self, Rect2(-4, -44, 8, 22), 2.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	Sketch.shape(self, PackedVector2Array([Vector2(-28, -6), Vector2(28, -6), Vector2(4, 42), Vector2(-4, 42)]), Sketch.GOLD, Sketch.INK, 2.5, 2.0)
	Sketch.line(self, Vector2(-20, 6), Vector2(20, 6), Sketch.INK_SOFT, 1.8, 3.0, 0.2)
	Sketch.line(self, Vector2(-13, 18), Vector2(13, 18), Sketch.INK_SOFT, 1.8, 4.0, 0.2)
	Sketch.rrect(self, Rect2(-32, -22, 64, 18), 6.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 2.5, 5.0)
	Sketch.line(self, Vector2(-26, -13), Vector2(26, -13), Sketch.CREAM, 2.0, 6.0, 0.1)


func _draw_umbrella() -> void:
	var cloth := Sketch.DUST_BLUE
	Sketch.line(self, Vector2(0, -6), Vector2(0, 34), Sketch.INK, 3.0, 1.0, 0.3)
	draw_arc(Vector2(-7, 34), 7.0, 0.0, PI, 8, Sketch.INK, 3.0, true)
	var dome := PackedVector2Array()
	for i in 13:
		var a: float = PI + PI * i / 12.0
		dome.append(Vector2(cos(a) * 44.0, -6.0 + sin(a) * 36.0))
	dome.append_array(PackedVector2Array([Vector2(29, 0), Vector2(15, -6), Vector2(0, 0), Vector2(-15, -6), Vector2(-29, 0)]))
	Sketch.shape(self, dome, cloth, Sketch.INK, 2.5, 2.0)
	Sketch.line(self, Vector2(0, -42), Vector2(0, -6), Sketch.INK, 1.5, 3.0, 0.2)
	Sketch.line(self, Vector2(0, -6), Vector2(-26, -26), Sketch.INK, 1.2, 4.0, 0.2)
	Sketch.line(self, Vector2(0, -6), Vector2(26, -26), Sketch.INK, 1.2, 5.0, 0.2)
	for q in [Vector2(-22, -10), Vector2(-8, -20), Vector2(10, -22), Vector2(24, -12), Vector2(2, -32), Vector2(-26, -2), Vector2(30, -2)]:
		draw_circle(q, 3.0, Sketch.CREAM)


func _draw_corkscrew() -> void:
	Sketch.rrect(self, Rect2(-28, -40, 56, 12), 5.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(0, -28), Vector2(0, -16), Sketch.INK, 3.0, 2.0, 0.2)
	var helix := PackedVector2Array()
	for i in 14:
		helix.append(Vector2(sin(i * 1.7) * 11.0, -14.0 + i * 4.6))
	draw_polyline(helix, Sketch.INK, 6.0, true)
	draw_polyline(helix, Sketch.STONE, 2.6, true)
	Sketch.shape(self, PackedVector2Array([Vector2(-3, 44), Vector2(3, 44), Vector2(0, 50)]), Sketch.STONE, Sketch.INK, 1.5, 3.0, 0.1)


func _draw_frame() -> void:
	Sketch.rrect(self, Rect2(-34, -42, 68, 84), 6.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-24, -32, 48, 64), 3.0, Sketch.CREAM, Sketch.INK, 2.0, 2.0)
	Sketch.line(self, Vector2(-16, -24), Vector2(-4, -24), Color(Sketch.INK_SOFT, 0.4), 1.5, 3.0, 0.1)
	Sketch.line(self, Vector2(-16, -18), Vector2(-10, -18), Color(Sketch.INK_SOFT, 0.4), 1.5, 4.0, 0.1)
	Sketch.line(self, Vector2(-26, 34), Vector2(26, 34), Color(Sketch.WOOD_DARK, 0.7), 2.0, 5.0, 0.1)
	for k in 3:
		Sketch.circle(self, Vector2(-26 + k * 26, -38), 1.8, Sketch.GOLD, Sketch.INK, 1.0, 6.0 + k)


func _draw_scarf() -> void:
	var wool := Sketch.ACCENT.lerp(Sketch.CREAM, 0.55)
	Sketch.shape(self, PackedVector2Array([Vector2(12, 8), Vector2(34, 8), Vector2(38, 38), Vector2(14, 40)]), wool, Sketch.INK, 2.5, 1.0)
	Sketch.shape(self, PackedVector2Array([Vector2(-38, -16), Vector2(36, -16), Vector2(36, 10), Vector2(-38, 10)]), wool, Sketch.INK, 2.5, 2.0)
	for k in 6:
		Sketch.line(self, Vector2(-30 + k * 13, -15), Vector2(-30 + k * 13, 9), Sketch.CREAM, 3.0, 3.0 + k, 0.2)
	for k in 5:
		Sketch.line(self, Vector2(16 + k * 5, 40), Vector2(16 + k * 5, 48), Sketch.INK_SOFT, 1.8, 10.0 + k, 0.2)
		Sketch.line(self, Vector2(15, 14 + k * 6), Vector2(36, 14 + k * 6), Sketch.CREAM, 3.0, 20.0 + k, 0.2)
	for k in 4:
		Sketch.line(self, Vector2(-38, -12 + k * 7), Vector2(-45, -10 + k * 7), Sketch.INK_SOFT, 1.8, 30.0 + k, 0.2)


func _draw_vinyl() -> void:
	Sketch.circle(self, Vector2.ZERO, 40.0, Sketch.INK_SOFT, Sketch.INK, 2.5, 1.0)
	draw_arc(Vector2.ZERO, 32.0, 0.3, 2.4, 14, Color(Sketch.CREAM, 0.3), 1.5, true)
	draw_arc(Vector2.ZERO, 25.0, 3.3, 5.6, 14, Color(Sketch.CREAM, 0.3), 1.5, true)
	Sketch.circle(self, Vector2.ZERO, 13.0, Sketch.GOLD, Sketch.INK, 2.0, 2.0)
	draw_circle(Vector2.ZERO, 2.5, Sketch.CREAM)
	draw_polyline(PackedVector2Array([Vector2(10, -38), Vector2(6, -20), Vector2(12, -4), Vector2(-4, 14), Vector2(-14, 36)]), Sketch.CREAM, 1.8, true)


func _draw_mug() -> void:
	draw_arc(Vector2(24, 4), 15.0, -PI * 0.5, PI * 0.5, 12, Sketch.INK, 7.0, true)
	draw_arc(Vector2(24, 4), 15.0, -PI * 0.5, PI * 0.5, 12, Sketch.CREAM, 3.0, true)
	Sketch.rrect(self, Rect2(-28, -24, 52, 62), 6.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-27, -2, 50, 14), 0.5, Sketch.DUST_BLUE, Sketch.CLEAR, 0.0, 2.0)
	Sketch.shape(self, PackedVector2Array([Vector2(-22, -25), Vector2(-8, -25), Vector2(-15, -14)]), Sketch.PAPER_DARK, Sketch.INK, 1.8, 3.0, 0.3)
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
	Sketch.shape(self, pts, Sketch.CREAM, Sketch.INK, 2.5, 1.0, 0.8)
	Sketch.rrect(self, Rect2(-42, -22, 84, 9), 0.5, Sketch.DUST_BLUE, Sketch.CLEAR, 0.0, 2.0)
	for k in 6:
		draw_circle(Vector2(18, -8 + k * 5), 1.2, Sketch.INK_SOFT)
	Sketch.line(self, Vector2(-32, -2), Vector2(4, -2), Sketch.INK_SOFT, 1.8, 3.0, 0.2)
	Sketch.line(self, Vector2(-32, 6), Vector2(-8, 6), Sketch.INK_SOFT, 1.8, 4.0, 0.2)
	Sketch.circle(self, Vector2(-20, 14), 3.0, Sketch.CLEAR, Sketch.INK, 1.5, 5.0)
	Sketch.line(self, Vector2(-10, 14), Vector2(8, 14), Sketch.INK_SOFT, 1.5, 6.0, 0.2)


func _draw_cup() -> void:
	var tin := Sketch.STONE.lightened(0.1)
	draw_arc(Vector2(-29, -20), 11.0, PI * 0.5, PI * 1.5, 10, Sketch.INK, 5.0, true)
	draw_arc(Vector2(-29, -20), 11.0, PI * 0.5, PI * 1.5, 10, tin, 2.0, true)
	draw_arc(Vector2(29, -20), 11.0, -PI * 0.5, PI * 0.5, 10, Sketch.INK, 5.0, true)
	draw_arc(Vector2(29, -20), 11.0, -PI * 0.5, PI * 0.5, 10, tin, 2.0, true)
	var bowl := PackedVector2Array([Vector2(-30, -38), Vector2(30, -38), Vector2(26, -10), Vector2(10, 4), Vector2(8, 20), Vector2(-8, 20), Vector2(-10, 4), Vector2(-26, -10)])
	Sketch.shape(self, bowl, tin, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-20, -30), Vector2(-17, -12), Sketch.CREAM, 2.5, 2.0, 0.2)
	Sketch.rrect(self, Rect2(-22, 20, 44, 9), 3.0, tin, Sketch.INK, 2.5, 3.0)
	Sketch.rrect(self, Rect2(-30, 29, 60, 11), 3.0, Sketch.STONE, Sketch.INK, 2.5, 4.0)


func _draw_diploma() -> void:
	var a: float = -0.3
	Sketch.shape(self, _rr(Rect2(-40, -14, 80, 28), 10.0, a), Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	var end := PackedVector2Array()
	for p in Sketch.ellipse_pts(Vector2(-40, 0), 7.0, 14.0, 12):
		end.append(p.rotated(a))
	Sketch.shape(self, end, Sketch.PAPER_DARK, Sketch.INK, 2.0, 2.0, 0.5)
	Sketch.shape(self, _rot(PackedVector2Array([Vector2(-6, -15), Vector2(6, -15), Vector2(6, 15), Vector2(-6, 15)]), a), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 2.0, 3.0, 0.4)
	var c := Vector2(0, 0).rotated(a)
	Sketch.shape(self, PackedVector2Array([c + Vector2(-2, 4), c + Vector2(-9, 20), c + Vector2(-1, 16)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.5, 4.0, 0.2)
	Sketch.shape(self, PackedVector2Array([c + Vector2(2, 4), c + Vector2(10, 18), c + Vector2(3, 14)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.5, 5.0, 0.2)
	Sketch.circle(self, c, 4.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.2), Sketch.INK, 1.8, 6.0)


func _draw_hat() -> void:
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(0, 24), 44.0, 10.0, 20), Sketch.INK_SOFT, Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-25, -42, 50, 66), 4.0, Sketch.INK_SOFT, Sketch.INK, 2.5, 2.0)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(0, -42), 25.0, 6.0, 16), Sketch.INK_SOFT.lightened(0.12), Sketch.INK, 2.0, 3.0, 0.5)
	Sketch.rrect(self, Rect2(-25, 6, 50, 14), 1.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 4.0)
	Sketch.rrect(self, Rect2(-6, 8, 12, 10), 2.0, Sketch.GOLD, Sketch.INK, 1.5, 5.0)
	Sketch.line(self, Vector2(-18, -34), Vector2(-18, -6), Color(Sketch.CREAM, 0.4), 2.0, 6.0, 0.2)


func _draw_pin() -> void:
	Sketch.rrect(self, Rect2(-3, -8, 6, 54), 2.0, Sketch.STONE, Sketch.INK, 2.0, 1.0)
	Sketch.shape(self, PackedVector2Array([Vector2(-3, 46), Vector2(3, 46), Vector2(0, 52)]), Sketch.STONE, Sketch.INK, 1.5, 2.0, 0.1)
	Sketch.rrect(self, Rect2(-9, 30, 18, 6), 2.0, Sketch.GOLD, Sketch.INK, 2.0, 3.0)
	Sketch.circle(self, Vector2(0, -26), 19.0, Sketch.GOLD, Sketch.INK, 2.5, 4.0)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(0, -26), 13.0, 13.0, 6), Sketch.ACCENT.lerp(Sketch.DUST_BLUE, 0.5), Sketch.INK, 2.0, 5.0, 0.4)
	Sketch.line(self, Vector2(-6, -32), Vector2(2, -20), Sketch.CREAM, 1.5, 6.0, 0.1)


func _draw_badge() -> void:
	var shield := PackedVector2Array([Vector2(-32, -40), Vector2(32, -40), Vector2(34, 4), Vector2(0, 44), Vector2(-34, 4)])
	Sketch.shape(self, shield, Sketch.SAGE.lerp(Sketch.WOOD, 0.3), Sketch.INK, 2.5, 1.0)
	var inner := PackedVector2Array()
	for p in shield:
		inner.append(p * 0.82 + Vector2(0, -2))
	Sketch.shape(self, inner, Sketch.CLEAR, Sketch.CREAM, 1.5, 2.0, 0.3)
	Sketch.shape(self, PackedVector2Array([Vector2(-17, 8), Vector2(17, 8), Vector2(0, -18)]), Sketch.CREAM, Sketch.INK, 2.0, 3.0, 0.4)
	Sketch.shape(self, PackedVector2Array([Vector2(-5, 8), Vector2(5, 8), Vector2(0, -3)]), Sketch.INK_SOFT, Sketch.INK, 1.2, 4.0, 0.2)
	Sketch.line(self, Vector2(-24, 8), Vector2(24, 8), Sketch.INK, 2.0, 5.0, 0.3)
	Sketch.line(self, Vector2(0, -18), Vector2(0, -28), Sketch.INK, 1.8, 6.0, 0.1)
	Sketch.shape(self, PackedVector2Array([Vector2(0, -28), Vector2(9, -25), Vector2(0, -22)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.4), Sketch.INK, 1.2, 7.0, 0.1)


func _draw_hourglass() -> void:
	Sketch.line(self, Vector2(-27, -38), Vector2(-27, 38), Sketch.WOOD_DARK, 4.0, 1.0, 0.3)
	Sketch.line(self, Vector2(27, -38), Vector2(27, 38), Sketch.WOOD_DARK, 4.0, 2.0, 0.3)
	var glass := PackedVector2Array([
		Vector2(-22, -36), Vector2(22, -36), Vector2(22, -26), Vector2(4, -4), Vector2(4, 4), Vector2(22, 26),
		Vector2(22, 36), Vector2(-22, 36), Vector2(-22, 26), Vector2(-4, 4), Vector2(-4, -4), Vector2(-22, -26)])
	Sketch.shape(self, glass, Color(Sketch.CREAM, 0.9), Sketch.INK, 2.2, 3.0, 0.5)
	Sketch.shape(self, PackedVector2Array([Vector2(-16, 34), Vector2(16, 34), Vector2(12, 24), Vector2(0, 16), Vector2(-12, 24)]), Sketch.GOLD, Sketch.CLEAR, 0.0)
	Sketch.shape(self, PackedVector2Array([Vector2(-14, -33), Vector2(14, -33), Vector2(8, -24), Vector2(0, -16), Vector2(-8, -24)]), Sketch.GOLD, Sketch.CLEAR, 0.0)
	Sketch.line(self, Vector2(0, -8), Vector2(0, 16), Sketch.GOLD, 1.5, 4.0, 0.1)
	Sketch.rrect(self, Rect2(-32, -46, 64, 10), 3.0, Sketch.WOOD, Sketch.INK, 2.5, 5.0)
	Sketch.rrect(self, Rect2(-32, 36, 64, 10), 3.0, Sketch.WOOD, Sketch.INK, 2.5, 6.0)


func _draw_suitcase() -> void:
	draw_polyline(PackedVector2Array([Vector2(-14, -16), Vector2(-14, -28), Vector2(14, -28), Vector2(14, -16)]), Sketch.INK, 5.0, true)
	draw_polyline(PackedVector2Array([Vector2(-14, -16), Vector2(-14, -28), Vector2(14, -28), Vector2(14, -16)]), Sketch.WOOD_DARK, 2.0, true)
	Sketch.rrect(self, Rect2(-42, -18, 84, 58), 6.0, Sketch.WOOD, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-42, 10), Vector2(42, 10), Sketch.WOOD_DARK, 2.0, 2.0, 0.3)
	for q in [Vector2(-42, -18), Vector2(30, -18), Vector2(-42, 28), Vector2(30, 28)]:
		Sketch.rrect(self, Rect2(q.x, q.y, 12, 12), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 3.0 + q.x * 0.1)
	Sketch.rrect(self, Rect2(-22, -6, 10, 8), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 4.0)
	Sketch.rrect(self, Rect2(12, -6, 10, 8), 2.0, Sketch.GOLD, Sketch.INK, 1.8, 5.0)
	draw_polyline(PackedVector2Array([Vector2(26, 12), Vector2(20, 18), Vector2(24, 24), Vector2(16, 28)]), Sketch.WOOD_DARK, 2.0, true)
	Sketch.circle(self, Vector2(-22, 22), 6.0, Sketch.DUST_BLUE, Sketch.INK, 1.5, 6.0)
	Sketch.rrect(self, Rect2(-10, 18, 16, 10), 2.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.55), Sketch.INK, 1.5, 7.0)


func _draw_lotto() -> void:
	Sketch.rrect(self, Rect2(-30, -44, 60, 88), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 1.0)
	Sketch.rrect(self, Rect2(-30, -44, 60, 22), 3.0, Sketch.GOLD.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 2.0)
	Sketch.title(self, "LOTO", Vector2(-30, -26), 13, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
	for r in 3:
		for k in 2:
			var rc := Rect2(-22 + k * 24, -14 + r * 19, 20, 14)
			var scratched: bool = r == 1 and k == 0
			Sketch.rrect(self, rc, 2.0, Sketch.CREAM if scratched else Sketch.STONE, Sketch.INK, 1.5, 3.0 + r * 2 + k)
			if scratched:
				Sketch.line(self, rc.position + Vector2(5, 3), rc.end - Vector2(5, 3), Sketch.INK, 2.0, 20.0, 0.1)
				Sketch.line(self, rc.position + Vector2(5, 11), rc.end - Vector2(5, 11) + Vector2(0, -0.0), Sketch.INK, 2.0, 21.0, 0.1)


func _draw_candle() -> void:
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(0, 44), 28.0, 6.0, 16), Sketch.STONE, Sketch.INK, 2.2, 1.0, 0.5)
	Sketch.rrect(self, Rect2(-14, -8, 28, 52), 4.0, Sketch.CREAM, Sketch.INK, 2.5, 2.0)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(-8, 8), 3.5, 11.0, 10), Sketch.CREAM, Sketch.INK, 1.5, 3.0, 0.2)
	Sketch.shape(self, Sketch.ellipse_pts(Vector2(8, 4), 3.0, 8.0, 10), Sketch.CREAM, Sketch.INK, 1.5, 4.0, 0.2)
	Sketch.line(self, Vector2(0, -8), Vector2(0, -18), Sketch.INK, 2.0, 5.0, 0.1)
	var flame := PackedVector2Array([Vector2(0, -46), Vector2(8, -30), Vector2(6, -19), Vector2(-6, -19), Vector2(-8, -30)])
	Sketch.shape(self, flame, Sketch.GOLD.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.0, 6.0, 0.4)
	Sketch.shape(self, PackedVector2Array([Vector2(0, -34), Vector2(3, -27), Vector2(-3, -27)]), Sketch.CREAM, Sketch.CLEAR, 0.0)


func _draw_map() -> void:
	var parch := Sketch.WOOD_LIGHT.lerp(Sketch.CREAM, 0.4)
	Sketch.shape(self, PackedVector2Array([Vector2(-42, -32), Vector2(-8, -35), Vector2(42, -32), Vector2(40, 0), Vector2(43, 33), Vector2(8, 30), Vector2(-42, 33), Vector2(-39, 0)]), parch, Sketch.INK, 2.5, 1.0)
	Sketch.line(self, Vector2(-14, -34), Vector2(-14, 32), Color(Sketch.WOOD_DARK, 0.6), 1.5, 2.0, 0.3)
	Sketch.line(self, Vector2(14, -34), Vector2(14, 32), Color(Sketch.WOOD_DARK, 0.6), 1.5, 3.0, 0.3)
	Sketch.shape(self, PackedVector2Array([Vector2(-34, -20), Vector2(-24, -26), Vector2(-14, -18), Vector2(-20, -10), Vector2(-32, -10)]), Sketch.SAGE, Sketch.INK, 1.5, 4.0, 0.3)
	var route := PackedVector2Array([Vector2(-22, -4), Vector2(-8, 8), Vector2(6, 2), Vector2(14, 14), Vector2(24, 12)])
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var n: int = 4
		for k in n:
			var p0 := a.lerp(b, float(k) / n)
			var p1 := a.lerp(b, (k + 0.5) / n)
			draw_line(p0, p1, Sketch.INK_SOFT, 1.6, true)
	Sketch.line(self, Vector2(18, 6), Vector2(32, 20), Sketch.STAMP, 3.0, 5.0, 0.2)
	Sketch.line(self, Vector2(32, 6), Vector2(18, 20), Sketch.STAMP, 3.0, 6.0, 0.2)
