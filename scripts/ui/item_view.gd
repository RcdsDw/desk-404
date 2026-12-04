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
		if label != "":
			Sketch.text(self, label, Vector2(0.0, 122.0), 13, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, size.x)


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
