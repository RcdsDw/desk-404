class_name SpiritView
extends Control
## Un spectre : silhouette de fantôme teintée par son émotion, visage, accessoire, aura.

signal pressed

## 0 grand fantôme, 1 petit rond, 2 massif, 3 voûté, 4 volute, 5 chien, 6 chat, 7 oiseau
const BODIES := [
	Vector2(96.0, 150.0), Vector2(74.0, 112.0), Vector2(122.0, 132.0), Vector2(90.0, 140.0),
	Vector2(80.0, 150.0), Vector2(96.0, 104.0), Vector2(84.0, 100.0), Vector2(80.0, 86.0),
]
const BODY_COUNT := 8
## 0 points, 1 endormis, 2 ronds à cils, 3 lunettes rondes, 4 monocle, 5 grands yeux brillants
const EYE_COUNT := 6
## 0 aucun, 1 melon, 2 béret, 3 épi, 4 couronne de papier, 5 casque, 6 foulard, 7 nœud papillon,
## 8 lunettes sur le front, 9 bonnet, 10 fleur
const ACCESSORY_COUNT := 11

var emotion: int = 0
var body: int = 0
var eyes: int = 0
var accessory: int = 0
var seed_v: float = 1.0
var patience: float = 0.0
var happy: bool = false
var special: bool = false
var _t: float = 0.0


func _init() -> void:
	size = Vector2(260.0, 340.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## Apparence imposée à l'âme d'un dossier prioritaire ({} si l'id n'est pas un dossier connu).
static func dossier_look(dossier_id: int) -> Dictionary:
	match dossier_id:
		100: return {"body": 3, "eyes": 3, "accessory": 1}  # horloger
		101: return {"body": 0, "eyes": 1, "accessory": 7}  # pianiste
		102: return {"body": 5, "eyes": 0, "accessory": 6}  # chien errant
		103: return {"body": 2, "eyes": 0, "accessory": 9}  # marin
		104: return {"body": 1, "eyes": 5, "accessory": 3}  # enfant
		105: return {"body": 4, "eyes": 1, "accessory": 2}  # poétesse
		106: return {"body": 0, "eyes": 5, "accessory": 8}  # astronome
		107: return {"body": 1, "eyes": 2, "accessory": 10}  # jardinière
		108: return {"body": 2, "eyes": 0, "accessory": 4}  # boxeuse
		109: return {"body": 0, "eyes": 3, "accessory": 6}  # couturière
		110: return {"body": 1, "eyes": 5, "accessory": 3}  # clown
		111: return {"body": 3, "eyes": 4, "accessory": 2}  # photographe
		112: return {"body": 0, "eyes": 1, "accessory": 9}  # musicien de rue
		113: return {"body": 0, "eyes": 5, "accessory": 7}  # jeune marié
		114: return {"body": 2, "eyes": 1, "accessory": 5}  # veilleur de nuit
	return {}


func setup(emo: int, b: int, e: int, a: int, sd: float) -> void:
	emotion = emo
	body = b
	eyes = e
	accessory = a
	seed_v = sd
	patience = 0.0
	happy = false
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _is_animal() -> bool:
	return body >= 5


func _lean() -> float:
	return 7.0 if body == 3 else 0.0


func _body_pts(cc: Vector2, dims: Vector2) -> PackedVector2Array:
	var ph: float = _t * 2.0
	if body == 4:
		var out := PackedVector2Array()
		var hw: float = dims.x * 0.5
		var dome_cy: float = cc.y - dims.y * 0.5 + hw
		var tail_len: float = cc.y + dims.y * 0.5 - dome_cy
		for i in 13:
			var a: float = PI + PI * i / 12.0
			out.append(Vector2(cc.x + cos(a) * hw, dome_cy + sin(a) * hw))
		for i in range(1, 11):
			var t: float = i / 10.0
			var off: float = sin(t * 3.0 + ph * 0.5) * 12.0 * t
			out.append(Vector2(cc.x + off + hw * pow(1.0 - t, 0.8), dome_cy + t * tail_len))
		for i in range(9, 0, -1):
			var t2: float = i / 10.0
			var off2: float = sin(t2 * 3.0 + ph * 0.5) * 12.0 * t2
			out.append(Vector2(cc.x + off2 - hw * pow(1.0 - t2, 0.8), dome_cy + t2 * tail_len))
		return out
	var waves: int = 4 if body == 2 else (2 if body == 7 else 3)
	var pts := Sketch.ghost_pts(cc, dims.x, dims.y, waves, ph)
	if body == 3:
		var bottom: float = cc.y + dims.y * 0.5
		for i in pts.size():
			var u: float = clampf((bottom - pts[i].y) / dims.y, 0.0, 1.0)
			pts[i].x += 16.0 * u * u
	return pts


func _draw() -> void:
	var col: Color = ItemsData.EMOTIONS[emotion]["color"]
	var dims: Vector2 = BODIES[body]
	var c := Vector2(size.x * 0.5, size.y * 0.52)
	var bob := sin(_t * 1.5) * 6.0
	var cc := c + Vector2(0.0, bob)
	_draw_aura(c, col)

	# ombre au sol
	var ground := Vector2(c.x, c.y + dims.y * 0.5 + 28.0)
	var sh := 1.0 + bob / 40.0
	var shw: float = 0.25 if body == 4 else 0.42
	Sketch.shape(self, Sketch.ellipse_pts(ground, dims.x * shw * sh, 7.0, 14), Color(Sketch.INK, 0.10), Sketch.INK, 0.0)

	# respiration : léger balancement et étirement, pivot au pied
	var pivot := Vector2(cc.x, c.y + dims.y * 0.5)
	var sy: float = 1.0 + 0.02 * sin(_t * 1.5 + seed_v)
	var rot: float = 0.025 * sin(_t * 0.9 + seed_v * 1.3)
	var xf := Transform2D(0.0, pivot) * Transform2D(rot, Vector2(1.0, sy), 0.0, Vector2.ZERO) * Transform2D(0.0, -pivot)
	draw_set_transform_matrix(xf)

	var fill := col.lerp(Sketch.CREAM, 0.55)
	fill.a = 0.93
	_draw_animal_back(cc, dims, fill)
	Sketch.shape(self, _body_pts(cc, dims), fill, Sketch.INK, 2.8, seed_v)
	draw_arc(cc + Vector2(-dims.x * 0.18, -dims.y * 0.2), dims.x * 0.28, PI * 1.05, PI * 1.5, 8, Color(Sketch.CREAM, 0.7), 3.0, true)
	_draw_animal_front(cc, dims, fill)

	var fc := cc + Vector2(_lean(), 0.0)
	_draw_face(fc, dims)
	_draw_accessory(fc, dims)
	if special:
		_draw_special(cc, dims)
	draw_set_transform_matrix(Transform2D.IDENTITY)

	# jauge d'impatience
	if not happy and patience > 0.03:
		var bar := Rect2(c.x - 50.0, ground.y + 16.0, 100.0, 9.0)
		Sketch.rrect(self, bar, 4.0, Sketch.CREAM, Sketch.INK, 1.8, seed_v + 1.0)
		var inner := Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4.0) * patience, bar.size.y - 4.0))
		var bar_col := Sketch.SAGE.lerp(Sketch.GOLD.lerp(Sketch.STAMP, 0.5), patience)
		draw_rect(inner, bar_col)


func _draw_animal_back(cc: Vector2, dims: Vector2, fill: Color) -> void:
	var topy: float = cc.y - dims.y * 0.5
	var dark := fill.darkened(0.15)
	if body == 6:
		for sgn in [-1.0, 1.0]:
			var x: float = cc.x + sgn * dims.x * 0.3
			var ear := PackedVector2Array([Vector2(x - 13.0, topy + 22.0), Vector2(x + sgn * 4.0, topy - 12.0), Vector2(x + 13.0, topy + 22.0)])
			Sketch.shape(self, ear, dark, Sketch.INK, 2.5, seed_v + 11.0 + sgn)
		var tail := PackedVector2Array([
			Vector2(cc.x + dims.x * 0.4, cc.y + 20.0), Vector2(cc.x + dims.x * 0.62, cc.y + 8.0),
			Vector2(cc.x + dims.x * 0.7, cc.y - 14.0), Vector2(cc.x + dims.x * 0.62, cc.y - 30.0)])
		draw_polyline(tail, Sketch.INK, 6.0, true)
		draw_polyline(tail, dark, 3.0, true)
	elif body == 5:
		var wag: float = sin(_t * 2.2) * 5.0
		var tail2 := PackedVector2Array([
			Vector2(cc.x + dims.x * 0.42, cc.y + 22.0), Vector2(cc.x + dims.x * 0.6, cc.y + 6.0 + wag),
			Vector2(cc.x + dims.x * 0.66, cc.y - 12.0 + wag)])
		draw_polyline(tail2, Sketch.INK, 6.0, true)
		draw_polyline(tail2, dark, 3.0, true)
	elif body == 7:
		for k in 3:
			Sketch.line(self, Vector2(cc.x - 6.0 + k * 6.0, topy + 6.0), Vector2(cc.x - 12.0 + k * 12.0, topy - 10.0), Sketch.INK, 3.0, seed_v + 20.0 + k)


func _draw_animal_front(cc: Vector2, dims: Vector2, fill: Color) -> void:
	var topy: float = cc.y - dims.y * 0.5
	var ey: float = cc.y - dims.y * 0.14
	var dark := fill.darkened(0.15)
	if body == 5:
		for sgn in [-1.0, 1.0]:
			var ear := Sketch.ellipse_pts(Vector2(cc.x + sgn * dims.x * 0.42, topy + 28.0), 10.0, 20.0, 14)
			Sketch.shape(self, ear, dark, Sketch.INK, 2.5, seed_v + 12.0 + sgn)
		Sketch.shape(self, Sketch.ellipse_pts(Vector2(cc.x, ey + 17.0), 16.0, 11.0, 14), fill.lightened(0.15), Sketch.INK, 2.0, seed_v + 13.0, 0.6)
		Sketch.shape(self, Sketch.ellipse_pts(Vector2(cc.x, ey + 10.0), 5.0, 3.5, 8), Sketch.INK, Sketch.INK, 1.0, 5.0, 0.1)
	elif body == 6:
		Sketch.shape(self, PackedVector2Array([Vector2(cc.x - 4.0, ey + 11.0), Vector2(cc.x + 4.0, ey + 11.0), Vector2(cc.x, ey + 16.0)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.5), Sketch.INK, 1.5, 6.0, 0.1)
		for k in 3:
			var dy: float = 14.0 + k * 4.0 - 4.0
			Sketch.line(self, Vector2(cc.x - 14.0, ey + dy), Vector2(cc.x - 36.0, ey + dy + (k - 1) * 4.0), Sketch.INK_SOFT, 1.5, 7.0 + k, 0.2)
			Sketch.line(self, Vector2(cc.x + 14.0, ey + dy), Vector2(cc.x + 36.0, ey + dy + (k - 1) * 4.0), Sketch.INK_SOFT, 1.5, 17.0 + k, 0.2)
	elif body == 7:
		Sketch.shape(self, PackedVector2Array([Vector2(cc.x - 7.0, ey + 8.0), Vector2(cc.x + 7.0, ey + 8.0), Vector2(cc.x, ey + 20.0)]), Sketch.GOLD, Sketch.INK, 2.0, 8.0, 0.2)
		for sgn in [-1.0, 1.0]:
			Sketch.shape(self, Sketch.ellipse_pts(Vector2(cc.x + sgn * dims.x * 0.36, cc.y + 14.0), 9.0, 17.0, 12), dark, Sketch.INK, 2.2, seed_v + 14.0 + sgn, 0.6)


func _draw_special(cc: Vector2, dims: Vector2) -> void:
	var p := Vector2(cc.x, cc.y - dims.y * 0.5 - 34.0)
	var k: float = 0.85 + 0.15 * sin(_t * 2.2)
	draw_circle(p, 22.0 * k, Color(Sketch.GOLD, 0.16))
	var long_r: float = 14.0 * k
	var short_r: float = 4.0 * k
	var star := PackedVector2Array()
	for i in 8:
		var ang: float = -PI * 0.5 + i * PI / 4.0
		var r: float = long_r if i % 2 == 0 else short_r
		star.append(p + Vector2(cos(ang), sin(ang)) * r)
	Sketch.shape(self, star, Sketch.GOLD, Sketch.INK, 1.8, seed_v + 9.0, 0.3)


func _draw_aura(c: Vector2, col: Color) -> void:
	var pulse := 1.0 + sin(_t * 1.2) * 0.04
	for i in 6:
		draw_circle(c, (170.0 - i * 18.0) * pulse, Color(col, 0.045 + i * 0.008))
	var dark := col.darkened(0.2)
	for i in 8:
		var rx: float = Sketch.noise(seed_v + 3.0, i) + 0.5
		var ry: float = Sketch.noise(seed_v + 5.0, i) + 0.5
		var u: float = fposmod(_t * (0.045 + 0.012 * ry) + float(i) / 8.0, 1.0)
		var fade: float = sin(u * PI)
		match emotion:
			0: # étincelles qui montent
				var p := Vector2(c.x + (rx - 0.5) * 260.0, c.y + 130.0 - u * 260.0)
				var sz: float = 2.5 + ry * 2.5
				var sc := Color(Sketch.GOLD, 0.6 * fade)
				draw_line(p + Vector2(-sz, 0), p + Vector2(sz, 0), sc, 1.5, true)
				draw_line(p + Vector2(0, -sz), p + Vector2(0, sz), sc, 1.5, true)
			1: # gouttelettes qui tombent
				var p1 := Vector2(c.x + (rx - 0.5) * 260.0, c.y - 130.0 + u * 260.0)
				draw_circle(p1, 3.0 + ry * 1.5, Color(dark, 0.5 * fade))
				draw_circle(p1 + Vector2(0, -3.5), 1.6, Color(dark, 0.35 * fade))
			2: # losanges en orbite lente
				var a2: float = _t * 0.22 + i * TAU / 8.0
				var r2: float = 118.0 + 14.0 * sin(_t * 0.6 + i)
				var p2 := c + Vector2(cos(a2) * r2, sin(a2) * r2 * 0.75)
				var d: float = 4.0 + ry * 2.5
				var dia := PackedVector2Array([p2 + Vector2(0, -d * 1.4), p2 + Vector2(d, 0), p2 + Vector2(0, d * 1.4), p2 + Vector2(-d, 0)])
				draw_colored_polygon(dia, Color(dark, 0.55))
			_: # graines et feuilles qui dérivent vers le haut
				var p3 := Vector2(c.x + (rx - 0.5) * 240.0 + sin(_t * 0.7 + i) * 12.0, c.y + 130.0 - u * 260.0)
				var an: float = 0.8 + sin(_t * 0.5 + i) * 0.5
				var dir := Vector2(cos(an), -sin(an)) * 6.0
				var nrm := dir.orthogonal().normalized() * 2.6
				var leaf := PackedVector2Array([p3 - dir, p3 + nrm, p3 + dir, p3 - nrm])
				draw_colored_polygon(leaf, Color(dark, 0.55 * fade))


func _draw_eyes(l: Vector2, r: Vector2, blink: bool) -> void:
	var ink := Sketch.INK
	match eyes:
		0:
			if blink:
				draw_line(l + Vector2(-5, 0), l + Vector2(5, 0), ink, 3.0, true)
				draw_line(r + Vector2(-5, 0), r + Vector2(5, 0), ink, 3.0, true)
			else:
				draw_circle(l, 4.5, ink)
				draw_circle(r, 4.5, ink)
		1:
			draw_arc(l, 7.0, 0.0, PI, 10, ink, 3.0, true)
			draw_arc(r, 7.0, 0.0, PI, 10, ink, 3.0, true)
		2:
			if blink:
				draw_line(l + Vector2(-5, 0), l + Vector2(5, 0), ink, 2.8, true)
				draw_line(r + Vector2(-5, 0), r + Vector2(5, 0), ink, 2.8, true)
			else:
				draw_circle(l, 4.0, ink)
				draw_circle(r, 4.0, ink)
			for k in 3:
				var a: float = -PI * 0.5 - 0.6 + k * 0.6
				draw_line(l + Vector2(cos(a), sin(a)) * 6.0, l + Vector2(cos(a), sin(a)) * 10.0 + Vector2(-2, 0), ink, 1.8, true)
				draw_line(r + Vector2(cos(a), sin(a)) * 6.0, r + Vector2(cos(a), sin(a)) * 10.0 + Vector2(2, 0), ink, 1.8, true)
		3:
			if blink:
				draw_line(l + Vector2(-4, 0), l + Vector2(4, 0), ink, 2.5, true)
				draw_line(r + Vector2(-4, 0), r + Vector2(4, 0), ink, 2.5, true)
			else:
				draw_circle(l, 3.2, ink)
				draw_circle(r, 3.2, ink)
			draw_arc(l, 11.0, 0.0, TAU, 16, ink, 2.2, true)
			draw_arc(r, 11.0, 0.0, TAU, 16, ink, 2.2, true)
			draw_line(l + Vector2(11, 0), r + Vector2(-11, 0), ink, 2.2, true)
		4:
			if blink:
				draw_line(l + Vector2(-4, 0), l + Vector2(4, 0), ink, 2.8, true)
			else:
				draw_circle(l, 4.0, ink)
			draw_circle(r, 3.5, ink)
			draw_arc(r, 11.0, 0.0, TAU, 16, ink, 2.2, true)
			draw_polyline(PackedVector2Array([r + Vector2(8, 8), r + Vector2(12, 22), r + Vector2(8, 34)]), Color(ink, 0.6), 1.5, true)
		_:
			if blink:
				draw_line(l + Vector2(-6, 0), l + Vector2(6, 0), ink, 3.0, true)
				draw_line(r + Vector2(-6, 0), r + Vector2(6, 0), ink, 3.0, true)
			else:
				draw_circle(l, 8.0, ink)
				draw_circle(r, 8.0, ink)
				draw_circle(l + Vector2(-2.5, -2.5), 2.6, Sketch.CREAM)
				draw_circle(r + Vector2(-2.5, -2.5), 2.6, Sketch.CREAM)


func _draw_face(cc: Vector2, dims: Vector2) -> void:
	var ink := Sketch.INK
	var ey := cc.y - dims.y * 0.14
	var dx := dims.x * 0.2
	var l := Vector2(cc.x - dx, ey)
	var r := Vector2(cc.x + dx, ey)
	var impatient := patience >= 1.0 and not happy
	var period: float = 4.0 + fposmod(seed_v, 1.7)
	var blink: bool = fposmod(_t + seed_v * 1.9, period) < 0.13
	if happy:
		draw_arc(l, 7.0, PI, TAU, 10, ink, 3.0, true)
		draw_arc(r, 7.0, PI, TAU, 10, ink, 3.0, true)
		draw_circle(l + Vector2(-5, 14), 7.0, Color(Sketch.STAMP, 0.25))
		draw_circle(r + Vector2(5, 14), 7.0, Color(Sketch.STAMP, 0.25))
		draw_arc(Vector2(cc.x, ey + 14.0), 9.0, 0.15 * PI, 0.85 * PI, 10, ink, 3.0, true)
	elif impatient:
		draw_circle(l, 4.5, ink)
		draw_circle(r, 4.5, ink)
		Sketch.line(self, l + Vector2(-9, -12), l + Vector2(7, -8), ink, 3.0, 4.0)
		Sketch.line(self, r + Vector2(9, -12), r + Vector2(-7, -8), ink, 3.0, 5.0)
		draw_polyline(PackedVector2Array([
			Vector2(cc.x - 10.0, ey + 22.0), Vector2(cc.x - 4.0, ey + 18.0),
			Vector2(cc.x + 3.0, ey + 23.0), Vector2(cc.x + 10.0, ey + 19.0)]), ink, 3.0, true)
		var drop := Vector2(cc.x + dims.x * 0.38, ey - 14.0 + sin(_t * 4.0) * 2.0)
		Sketch.shape(self, Sketch.ellipse_pts(drop, 4.0, 6.0, 8), Sketch.DUST_BLUE, ink, 1.8, 2.0)
	else:
		_draw_eyes(l, r, blink)
		if body != 7:
			if eyes == 1:
				draw_arc(Vector2(cc.x, ey + 22.0), 3.5, 0.0, TAU, 10, ink, 2.5, true)
			else:
				Sketch.line(self, Vector2(cc.x - 6.0, ey + 22.0), Vector2(cc.x + 6.0, ey + 22.0), ink, 2.8, 3.0)


func _draw_accessory(cc: Vector2, dims: Vector2) -> void:
	var lean_top: float = 9.0 if body == 3 else 0.0
	var top := Vector2(cc.x + lean_top, cc.y - dims.y * 0.5 + 2.0)
	var ey: float = cc.y - dims.y * 0.14
	var acc: int = accessory
	if _is_animal():
		# pas de chapeaux : collier, nœud, fleur ou rien
		match acc:
			0, 8: return
			6, 7, 10: pass
			_: acc = 6
	var ny: float = ey + 34.0
	var paper := Sketch.GOLD.lerp(Sketch.CREAM, 0.3)
	match acc:
		1: # chapeau melon
			Sketch.shape(self, Sketch.ellipse_pts(top + Vector2(0, -10), dims.x * 0.26, 16.0, 18), Sketch.INK_SOFT, Sketch.INK, 2.5, seed_v + 3.0)
			Sketch.shape(self, Sketch.ellipse_pts(top + Vector2(0, 3), dims.x * 0.4, 6.0, 18), Sketch.INK_SOFT, Sketch.INK, 2.5, seed_v + 4.0)
		2: # béret
			Sketch.shape(self, Sketch.ellipse_pts(top + Vector2(8, -4), dims.x * 0.4, 11.0, 18), Sketch.ACCENT.lerp(Sketch.CREAM, 0.3), Sketch.INK, 2.5, seed_v + 5.0)
			Sketch.line(self, top + Vector2(10, -14), top + Vector2(10, -22), Sketch.INK, 3.0, 2.0)
		3: # épi de cheveux
			for k in 3:
				Sketch.line(self, top + Vector2(-8 + k * 8, 2), top + Vector2(-12 + k * 12, -16), Sketch.INK, 3.0, 5.0 + k)
		4: # couronne de papier
			var bw: float = dims.x * 0.2
			var crown := PackedVector2Array([
				top + Vector2(-bw, 4), top + Vector2(-bw, -14), top + Vector2(-bw * 0.5, -6), top + Vector2(0, -17),
				top + Vector2(bw * 0.5, -6), top + Vector2(bw, -14), top + Vector2(bw, 4)])
			Sketch.shape(self, crown, paper, Sketch.INK, 2.2, seed_v + 6.0, 0.6)
		5: # casque
			var rx: float = dims.x * 0.34
			var helm := PackedVector2Array()
			for i in 9:
				var a: float = PI + PI * i / 8.0
				helm.append(top + Vector2(cos(a) * rx, 8.0 + sin(a) * 22.0))
			Sketch.shape(self, helm, Sketch.STONE, Sketch.INK, 2.5, seed_v + 7.0)
			Sketch.line(self, top + Vector2(-rx - 5.0, 8), top + Vector2(rx + 5.0, 8), Sketch.INK, 3.0, seed_v + 8.0, 0.4)
			Sketch.line(self, top + Vector2(0, -13), top + Vector2(0, 7), Sketch.INK_SOFT, 2.0, 3.0, 0.3)
		6: # foulard / collier
			var cx: float = cc.x
			var wx: float = dims.x * 0.3
			Sketch.shape(self, Sketch.ellipse_pts(Vector2(cx, ny), wx, 6.0, 14), Sketch.ACCENT.lerp(Sketch.CREAM, 0.35), Sketch.INK, 2.2, seed_v + 9.0, 0.5)
			Sketch.shape(self, PackedVector2Array([Vector2(cx + 4, ny + 2), Vector2(cx + 16, ny + 6), Vector2(cx + 13, ny + 24), Vector2(cx + 2, ny + 18)]), Sketch.ACCENT.lerp(Sketch.CREAM, 0.35), Sketch.INK, 2.0, seed_v + 10.0, 0.4)
		7: # nœud papillon
			var cx2: float = cc.x
			var bow := Sketch.WOOD_DARK
			Sketch.shape(self, PackedVector2Array([Vector2(cx2, ny), Vector2(cx2 - 15, ny - 8), Vector2(cx2 - 15, ny + 8)]), bow, Sketch.INK, 2.0, seed_v + 11.0, 0.4)
			Sketch.shape(self, PackedVector2Array([Vector2(cx2, ny), Vector2(cx2 + 15, ny - 8), Vector2(cx2 + 15, ny + 8)]), bow, Sketch.INK, 2.0, seed_v + 12.0, 0.4)
			Sketch.circle(self, Vector2(cx2, ny), 3.5, bow.darkened(0.2), Sketch.INK, 1.8, seed_v + 13.0)
		8: # lunettes relevées sur le front
			var fy: float = ey - 24.0
			draw_arc(Vector2(cc.x - 9, fy), 7.0, 0.0, TAU, 14, Sketch.INK, 2.2, true)
			draw_arc(Vector2(cc.x + 9, fy), 7.0, 0.0, TAU, 14, Sketch.INK, 2.2, true)
			draw_line(Vector2(cc.x - 2, fy), Vector2(cc.x + 2, fy), Sketch.INK, 2.0, true)
		9: # bonnet
			var wool := Sketch.DUST_BLUE
			Sketch.shape(self, Sketch.ellipse_pts(top + Vector2(0, -6), dims.x * 0.3, 18.0, 18), wool, Sketch.INK, 2.5, seed_v + 14.0)
			Sketch.rrect(self, Rect2(top.x - dims.x * 0.33, top.y + 1.0, dims.x * 0.66, 10.0), 4.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), Sketch.INK, 2.2, seed_v + 15.0)
			Sketch.circle(self, top + Vector2(0, -25), 5.0, Sketch.CREAM, Sketch.INK, 1.8, seed_v + 16.0)
		10: # fleur
			var fp := top + Vector2(dims.x * 0.2, -6)
			Sketch.line(self, fp, fp + Vector2(-3, 14), Sketch.SAGE.darkened(0.3), 2.2, 4.0, 0.2)
			for k in 5:
				var a2: float = TAU * k / 5.0 - PI * 0.5
				Sketch.circle(self, fp + Vector2(cos(a2), sin(a2)) * 6.0, 4.0, Sketch.CREAM, Sketch.INK, 1.4, seed_v + 17.0 + k)
			Sketch.circle(self, fp, 3.2, Sketch.GOLD, Sketch.INK, 1.4, seed_v + 30.0)
