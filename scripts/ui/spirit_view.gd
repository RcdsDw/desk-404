class_name SpiritView
extends Control
## Un spectre : silhouette teintée par son émotion (taille et teinte variables selon la graine), visage, accessoire, aura.
## Redessiné à chaque image (respiration, clignement) : corps = un seul polygone dégradé + polylignes groupées.

signal pressed

## Silhouettes : [largeur, hauteur, part de dôme, largeur haut, largeur bas, ondulations ourlet, amplitude, penchant, rond]
## 0 grand fantôme, 1 petit rond, 2 massif, 3 voûté, 4 volute sans ourlet, 5 chien, 6 chat, 7 oiseau,
## 8 haute et mince, 9 poire, 10 minuscule, 11 boule, 12 drapée en cape, 13 en tablier, 14 lapin,
## 15 hibou, 16 ours, 17 grenouille, 18 escargot, 19 souris
const SPECS: Array = [
	[96.0, 150.0, 0.32, 1.0, 1.0, 3, 7.0, 0.0, false],
	[74.0, 112.0, 0.40, 1.0, 1.0, 3, 6.0, 0.0, false],
	[122.0, 132.0, 0.38, 1.0, 1.05, 4, 7.0, 0.0, false],
	[90.0, 140.0, 0.34, 1.0, 1.0, 3, 7.0, 16.0, false],
	[80.0, 150.0, 0.30, 1.0, 1.0, 3, 0.0, 0.0, false],
	[96.0, 104.0, 0.40, 1.0, 1.0, 3, 6.0, 0.0, false],
	[84.0, 100.0, 0.40, 1.0, 1.0, 3, 6.0, 0.0, false],
	[80.0, 86.0, 0.45, 1.0, 1.0, 2, 6.0, 0.0, false],
	[62.0, 172.0, 0.22, 1.0, 0.85, 3, 6.0, 0.0, false],
	[100.0, 128.0, 0.36, 0.62, 1.0, 3, 7.0, 0.0, false],
	[50.0, 74.0, 0.50, 1.0, 1.0, 2, 4.0, 0.0, false],
	[108.0, 108.0, 0.50, 1.0, 1.0, 5, 3.0, 0.0, true],
	[112.0, 140.0, 0.28, 0.55, 1.15, 5, 4.0, 0.0, false],
	[92.0, 138.0, 0.32, 1.0, 1.0, 3, 7.0, 0.0, false],
	[70.0, 118.0, 0.40, 1.0, 1.0, 3, 6.0, 0.0, false],
	[92.0, 112.0, 0.42, 1.0, 1.0, 2, 6.0, 0.0, false],
	[104.0, 112.0, 0.42, 1.0, 1.0, 2, 5.0, 0.0, false],
	[116.0, 92.0, 0.45, 1.0, 1.0, 3, 5.0, 0.0, false],
	[104.0, 72.0, 0.50, 1.0, 1.0, 3, 4.0, 0.0, false],
	[78.0, 92.0, 0.42, 1.0, 1.0, 3, 5.0, 0.0, false],
]
const BODY_COUNT := 20
## 0 points, 1 endormis, 2 ronds à cils, 3 lunettes rondes, 4 monocle, 5 grands yeux brillants, 6 paupières lourdes,
## 7 en fente, 8 écarquillés, 9 ovales hauts, 10 sourcils haussés, 11 sourcils froncés
const EYE_COUNT := 12
## 0 aucun, 1 melon, 2 béret, 3 épi, 4 couronne de papier, 5 casque, 6 foulard, 7 nœud papillon, 8 lunettes sur le front,
## 9 bonnet, 10 fleur, 11 haut-de-forme, 12 lunettes carrées, 13 lunettes demi-lune, 14 cravate, 15 écharpe longue,
## 16 casque audio, 17 couronne dorée, 18 toque, 19 bandeau, 20 col de chemise, 21 bretelles, 22 tablier, 23 afro,
## 24 chignon, 25 queue-de-cheval, 26 chapeau pointu, 27 casquette, 28 bonnet de nuit, 29 collier à médaille, 30 nœud dans les cheveux
const ACCESSORY_COUNT := 31
const ANIMALS: Array = [5, 6, 7, 14, 15, 16, 17, 18, 19]
const LIGHT_DIR := Vector2(-0.7071, -0.7071)

var emotion: int = 0
var body: int = 0
var eyes: int = 0
var accessory: int = 0
var seed_v: float = 1.0
var patience: float = 0.0
var happy: bool = false
var special: bool = false
var _t: float = 0.0
var _rd: float = 0.0
var _sp: Array = SPECS[0]


func _init() -> void:
	size = Vector2(260.0, 340.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## Apparence imposée à l'âme d'un dossier prioritaire ({} si l'id n'est pas un dossier connu).
static func dossier_look(dossier_id: int) -> Dictionary:
	match dossier_id:
		100: return {"body": 3, "eyes": 3, "accessory": 11}  # horloger (voûté, lunettes, haut-de-forme)
		101: return {"body": 8, "eyes": 1, "accessory": 7}  # pianiste (haute et mince, nœud papillon)
		102: return {"body": 5, "eyes": 0, "accessory": 6}  # chien errant
		103: return {"body": 2, "eyes": 0, "accessory": 9}  # marin
		104: return {"body": 10, "eyes": 5, "accessory": 3}  # enfant (minuscule)
		105: return {"body": 4, "eyes": 1, "accessory": 2}  # poétesse
		106: return {"body": 0, "eyes": 5, "accessory": 8}  # astronome
		107: return {"body": 13, "eyes": 2, "accessory": 10}  # jardinière (en tablier)
		108: return {"body": 2, "eyes": 0, "accessory": 4}  # boxeuse
		109: return {"body": 9, "eyes": 3, "accessory": 6}  # couturière (poire)
		110: return {"body": 11, "eyes": 5, "accessory": 3}  # clown (boule)
		111: return {"body": 3, "eyes": 4, "accessory": 2}  # photographe
		112: return {"body": 0, "eyes": 1, "accessory": 9}  # musicien de rue
		113: return {"body": 12, "eyes": 5, "accessory": 7}  # jeune marié (drapé)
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
	if not Access.reduced_motion:   # mouvements réduits : le spectre ne flotte ni ne se balance
		_t += delta
	# PERF : mouvement le plus rapide = bouche qui parle (sin(6t)) : 30 Hz (20 Hz en rendu logiciel) sont imperceptibles et divisent
	# par 2 le coût GDScript du _draw (~150 commandes) sur GPU.
	_rd += delta
	if _rd >= maxf(Sketch.redraw_interval, 0.033):
		_rd = 0.0
		queue_redraw()


## Zone cliquable = la silhouette (corps le plus haut : bas à y ≈ 275) : pas le reste du cadre 260×340, qui déborde
## sur le bureau et sur la plaquette de consigne (écran y 388..416 = local 293..321).
const CLICK_RECT := Rect2(30.0, 0.0, 200.0, 282.0)


func _has_point(point: Vector2) -> bool:
	return CLICK_RECT.has_point(point)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


# ---------------------------------------------------------------- aides

func _rnd(k: int) -> float:
	return fposmod(sin(seed_v * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)


func _is_animal() -> bool:
	return ANIMALS.has(body)


func _edge(fill: Color) -> Color:
	return Color(fill.darkened(0.5).lerp(Sketch.INK, 0.25), 0.9)


func _soften(p: PackedVector2Array) -> PackedVector2Array:
	var n := p.size()
	var out := PackedVector2Array()
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		if a.distance_to(b) < 0.01:
			continue
		out.append(a.lerp(b, 0.22))
		out.append(a.lerp(b, 0.78))
	if out.size() < 3:
		return p
	return out


## Forme pleine douce : coins adoucis, contour de la couleur de la forme en plus foncé.
func _fs(pts: PackedVector2Array, fill: Color, w: float = 2.0, soft: bool = true) -> void:
	var p := pts
	if soft and p.size() <= 12:
		p = _soften(p)
	draw_colored_polygon(p, fill)
	var loop := p.duplicate()
	loop.append(p[0])
	draw_polyline(loop, _edge(fill), w, true)


func _el(c: Vector2, rx: float, ry: float, fill: Color, w: float = 2.0, n: int = 16) -> void:
	_fs(Sketch.ellipse_pts(c, rx, ry, n), fill, w, false)


func _ln(a: Vector2, b: Vector2, col: Color, w: float = 2.0) -> void:
	draw_line(a, b, col, w, true)


func _rloop(c: Vector2, w: float, h: float, r: float) -> PackedVector2Array:
	var pts := Sketch.rrect_pts(Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), r, 3)
	pts.append(pts[0])
	return pts


func _tint() -> Color:
	var col: Color = ItemsData.EMOTIONS[emotion]["color"]
	var t := col
	t.h = fposmod(col.h + (_rnd(11) - 0.5) * 0.03, 1.0)
	t.s = clampf(col.s * (0.80 + 0.40 * _rnd(2)), 0.0, 1.0)
	t.v = clampf(col.v * (0.92 + 0.14 * _rnd(3)), 0.0, 1.0)
	return t


func _acc_col() -> Color:
	var pal: Array[Color] = [
		Sketch.ACCENT.lerp(Sketch.CREAM, 0.3), Sketch.DUST_BLUE, Sketch.SAGE, Sketch.WOOD_DARK,
		Sketch.INK_SOFT, Sketch.STAMP.lerp(Sketch.CREAM, 0.45), Sketch.GOLD]
	return pal[int(_rnd(8) * 7.0) % 7]


func _half_w(dims: Vector2, u: float) -> float:
	var d: float = float(_sp[2])
	var hw: float = dims.x * 0.5
	var ht: float = hw * float(_sp[3])
	var hb: float = hw * float(_sp[4])
	if u < d:
		var a: float = 1.0 - u / d
		return ht * sqrt(maxf(0.0, 1.0 - a * a))
	var t: float = clampf((u - d) / maxf(1.0 - d, 0.01), 0.0, 1.0)
	if bool(_sp[8]):
		return ht * sqrt(maxf(0.0, 1.0 - pow(t * 0.9, 2.0)))
	# transition en S : tangente verticale au raccord du dôme, silhouette de goutte / de cloche sans épaule
	return lerpf(ht, hb, t * t * (3.0 - 2.0 * t))


func _shift_at(u: float) -> float:
	return float(_sp[7]) * pow(1.0 - u, 2.0)


## Hauteur des yeux par rapport au centre, en fraction de la hauteur du corps.
func _eye_k() -> float:
	match body:
		17: return -0.40
		18: return -0.12
		9: return -0.07   # goutte : yeux plus bas, là où le corps est assez large pour les lunettes
	return -0.14


func _eye_y(cc: Vector2, dims: Vector2) -> float:
	return cc.y + dims.y * _eye_k()


func _face_c(cc: Vector2, dims: Vector2) -> Vector2:
	var f := Vector2(cc.x + _shift_at(0.36), cc.y)
	if body == 18:
		f += Vector2(-dims.x * 0.17, dims.y * 0.02)
	return f


func _eye_dx(dims: Vector2) -> float:
	if body == 18:
		return 11.0
	if body == 17:
		return clampf(dims.x * 0.2, 13.0, 26.0)
	# écart des yeux proportionnel à la largeur du corps à leur hauteur (jamais hors de la silhouette)
	return clampf(_half_w(dims, 0.5 + _eye_k()) * 0.42, 13.0, 26.0)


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
	var waves: int = int(_sp[5])
	var amp: float = float(_sp[6])
	var d: float = float(_sp[2])
	var top: float = cc.y - dims.y * 0.5
	var bot: float = cc.y + dims.y * 0.5
	var ht: float = dims.x * 0.5 * float(_sp[3])
	# côté droit : (demi-largeur, y, décalage)
	var side: Array[Vector3] = []
	for k in 9:
		var a2: float = PI * 0.5 * k / 8.0
		var u: float = d * (1.0 - cos(a2))
		side.append(Vector3(ht * sin(a2), top + u * dims.y, _shift_at(u)))
	var u_end: float = (dims.y - 8.0) / dims.y
	for j in range(1, 11):
		var u2: float = d + (u_end - d) * j / 10.0
		side.append(Vector3(_half_w(dims, u2), top + u2 * dims.y, _shift_at(u2)))
	var pts := PackedVector2Array()
	for s in side:
		pts.append(Vector2(cc.x + s.z + s.x, s.y))
	var last: Vector3 = side[side.size() - 1]
	var n: int = waves * 8
	# ourlet symétrique : festons réguliers qui rejoignent les flancs (profondeur nulle aux coins), seule l'amplitude respire
	for j in range(1, n):
		var t3: float = float(j) / n
		var th: float = t3 * waves * TAU
		var depth: float = amp * 0.75 * (1.0 - cos(th)) * (1.0 + 0.1 * sin(ph * 0.6))
		pts.append(Vector2(cc.x + last.z + last.x * (1.0 - 2.0 * t3), bot - 8.0 - depth))
	for i in range(side.size() - 1, 0, -1):
		var s2: Vector3 = side[i]
		pts.append(Vector2(cc.x + s2.z - s2.x, s2.y))
	return pts


# ---------------------------------------------------------------- dessin principal

func _draw() -> void:
	_sp = SPECS[clampi(body, 0, BODY_COUNT - 1)]
	var sc: float = 1.0 + (_rnd(1) - 0.5) * 0.24
	var dims := Vector2(float(_sp[0]), float(_sp[1])) * sc
	var tint := _tint()
	var c := Vector2(size.x * 0.5, size.y * 0.52)
	var bob := sin(_t * 1.2) * 5.0
	var cc := c + Vector2(0.0, bob)
	_draw_aura(c, tint)

	# ombre au sol douce
	var ground := Vector2(c.x, c.y + dims.y * 0.5 + 28.0)
	var sh := 1.0 + bob / 40.0
	var shw: float = 0.25 if body == 4 else 0.42
	draw_colored_polygon(Sketch.ellipse_pts(ground, dims.x * (shw + 0.08) * sh, 9.0, 16), Color(Sketch.INK, 0.05))
	draw_colored_polygon(Sketch.ellipse_pts(ground, dims.x * shw * sh, 6.5, 14), Color(Sketch.INK, 0.09))

	# respiration : léger balancement et étirement, pivot au pied
	var pivot := Vector2(cc.x, c.y + dims.y * 0.5)
	var sy: float = 1.0 + 0.012 * sin(_t * 1.2 + seed_v)
	var rot: float = 0.014 * sin(_t * 0.7 + seed_v * 1.3)
	var xf := Transform2D(0.0, pivot) * Transform2D(rot, Vector2(1.0, sy), 0.0, Vector2.ZERO) * Transform2D(0.0, -pivot)
	draw_set_transform_matrix(xf)

	var fill := tint.lerp(Sketch.CREAM, 0.55)
	fill.a = 0.93
	_draw_back(cc, dims, fill)
	_draw_body(cc, dims, fill)
	_draw_front(cc, dims, fill)

	var fc := _face_c(cc, dims)
	_draw_face(fc, cc, dims)
	_draw_accessory(cc, dims)
	if special:
		_draw_special(cc, dims)
	draw_set_transform_matrix(Transform2D.IDENTITY)

	var tag_y := minf(ground.y + 12.0, 244.0)   # borné : la consigne du guichet commence à y = 388 (écran)

	# jauge d'impatience
	if not happy and patience > 0.03:
		var bar := Rect2(c.x - 50.0, tag_y + 8.0, 100.0, 9.0)
		Sketch.rrect(self, bar, 4.0, Sketch.CREAM, Sketch.INK, 1.8, seed_v + 1.0)
		var inner := Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4.0) * patience, bar.size.y - 4.0))
		var bar_col := Sketch.SAGE.lerp(Sketch.GOLD.lerp(Sketch.STAMP, 0.5), patience)
		draw_rect(inner, bar_col)


func _draw_body(cc: Vector2, dims: Vector2, fill: Color) -> void:
	var pts := _body_pts(cc, dims)
	var n := pts.size()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	cols.resize(n)
	uvs.resize(n)
	var lit := fill.lightened(0.12)
	var shade := fill.darkened(0.17)
	var half := dims * 0.5
	for i in n:
		var d := (pts[i] - cc) / half
		var s: float = clampf(0.45 - d.dot(LIGHT_DIR) * 0.42 + maxf(0.0, d.y) * 0.12, 0.0, 1.0)
		var k := lit.lerp(shade, s)
		cols[i] = Color(minf(k.r * 1.08, 1.0), minf(k.g * 1.08, 1.0), minf(k.b * 1.08, 1.0), fill.a)
		uvs[i] = pts[i] / Sketch.GRAIN_TILE
	draw_polygon(pts, cols, uvs, Sketch.grain_texture())
	# contour coloré doux, doublé d'un second trait décalé (crayon)
	var loop := pts.duplicate()
	loop.append(pts[0])
	var edge := _edge(fill)
	draw_polyline(loop, edge, 2.6, true)
	draw_polyline(Transform2D(0.0, Vector2(1.4, 1.0)) * loop, Color(edge, 0.25), 1.3, true)
	# reflet doux en haut à gauche, ombre en bas à droite
	# (rayons bornés par la largeur réelle du dôme : le reflet reste dans la silhouette, même pour la goutte et la cape)
	var ht: float = dims.x * 0.5 * float(_sp[3])
	var hb: float = dims.x * 0.5 * float(_sp[4])
	var dome_c := cc + Vector2(-ht * 0.32, -dims.y * 0.5 + float(_sp[2]) * dims.y * 0.7)
	if body == 4:
		dome_c = cc + Vector2(-dims.x * 0.16, -dims.y * 0.5 + dims.x * 0.34)
		ht = dims.x * 0.5
	draw_arc(dome_c, ht * 0.55, PI * 1.05, PI * 1.5, 8, Color(Sketch.CREAM, 0.20), 8.0, true)
	draw_arc(dome_c, ht * 0.55, PI * 1.08, PI * 1.46, 8, Color(Sketch.CREAM, 0.55), 2.6, true)
	draw_arc(cc + Vector2(hb * 0.42, dims.y * 0.12), minf(dims.x * 0.22, hb * 0.45), -0.4, 0.9, 6, Color(Sketch.INK, 0.07), 6.0, true)
	if body == 4:
		return
	# hachures de tissu côté ombre + plis de l'ourlet
	var hatch := PackedVector2Array()
	for k in 5:
		var u: float = 0.42 + 0.1 * k
		var y: float = cc.y - dims.y * 0.5 + dims.y * u
		var xe: float = cc.x + _shift_at(u) + _half_w(dims, u) * 0.78
		hatch.append(Vector2(xe - 14.0, y + 9.0))
		hatch.append(Vector2(xe, y))
	draw_multiline(hatch, Color(edge, 0.14), 1.2, true)
	# plis de l'ourlet : un par creux entre deux festons, immobiles
	var base: float = cc.y + dims.y * 0.5 - 8.0
	var waves: int = int(_sp[5])
	var hem_w: float = _half_w(dims, (dims.y - 8.0) / dims.y)
	var folds := PackedVector2Array()
	for k in waves:
		var fx: float = cc.x + hem_w * (1.0 - 2.0 * (k + 0.5) / waves)
		folds.append(Vector2(fx, base - float(_sp[6]) * 1.5 - 2.0))
		folds.append(Vector2(fx, base - float(_sp[6]) * 1.5 - 20.0))
	draw_multiline(folds, Color(Sketch.INK, 0.07), 2.0, true)


func _draw_back(cc: Vector2, dims: Vector2, fill: Color) -> void:
	var topy: float = cc.y - dims.y * 0.5
	var dark := fill.darkened(0.15)
	var edge := _edge(fill)
	# petits bras / moignons (derrière le corps) pour les silhouettes humaines
	if not _is_animal() and body != 4:
		# 0 aucun, 1 deux bras le long du corps (symétriques), 2 le bras droit levé qui salue doucement (choix volontaire)
		var arms: int = int(_rnd(6) * 3.0) % 3
		if arms > 0:
			var u: float = 0.58
			var by: float = cc.y - dims.y * 0.5 + dims.y * u
			var bx: float = _half_w(dims, u) * 0.9
			for sgn in [-1.0, 1.0]:
				var raised: bool = arms == 2 and sgn > 0.0
				var wave: float = sin(_t * 2.0 + seed_v) * 2.5 if raised else 0.0
				var p0 := Vector2(cc.x + _shift_at(u) + sgn * bx, by)
				var tip := p0 + Vector2(sgn * 13.0, 16.0)
				if raised:
					tip = p0 + Vector2(sgn * 15.0, -19.0 + wave)
				var mid := p0.lerp(tip, 0.5) + Vector2(sgn * 4.0, 2.0)
				var arm := PackedVector2Array([p0, mid, tip])
				draw_polyline(arm, edge, 12.0, true)
				draw_polyline(arm, fill.darkened(0.04), 8.0, true)
				draw_circle(tip, 6.0, edge)
				draw_circle(tip, 4.4, fill.darkened(0.04))
	match body:
		5: # chien : queue qui remue
			var wag: float = sin(_t * 2.2) * 5.0
			var tail2 := PackedVector2Array([
				Vector2(cc.x + dims.x * 0.42, cc.y + 22.0), Vector2(cc.x + dims.x * 0.6, cc.y + 6.0 + wag),
				Vector2(cc.x + dims.x * 0.66, cc.y - 12.0 + wag)])
			draw_polyline(tail2, edge, 7.0, true)
			draw_polyline(tail2, dark, 4.0, true)
		6: # chat : oreilles et queue
			for sgn in [-1.0, 1.0]:
				var x: float = cc.x + sgn * dims.x * 0.3
				_fs(PackedVector2Array([Vector2(x - 13.0, topy + 24.0), Vector2(x + sgn * 4.0, topy - 12.0), Vector2(x + 13.0, topy + 24.0)]), dark)
				_fs(PackedVector2Array([Vector2(x - 6.0, topy + 20.0), Vector2(x + sgn * 2.0, topy - 3.0), Vector2(x + 6.0, topy + 20.0)]), Sketch.STAMP.lerp(Sketch.CREAM, 0.6), 1.0)
			var tail := PackedVector2Array([
				Vector2(cc.x + dims.x * 0.4, cc.y + 20.0), Vector2(cc.x + dims.x * 0.62, cc.y + 8.0),
				Vector2(cc.x + dims.x * 0.7, cc.y - 14.0), Vector2(cc.x + dims.x * 0.62, cc.y - 30.0)])
			draw_polyline(tail, edge, 7.0, true)
			draw_polyline(tail, dark, 4.0, true)
		7: # oiseau : huppe
			for k in 3:
				_ln(Vector2(cc.x - 6.0 + k * 6.0, topy + 8.0), Vector2(cc.x - 12.0 + k * 12.0, topy - 10.0), edge, 3.5)
		14: # lapin : longues oreilles
			for sgn in [-1.0, 1.0]:
				var ex: float = cc.x + sgn * dims.x * 0.22
				_el(Vector2(ex, topy - 6.0), 9.5, 27.0, fill.darkened(0.04))
				_el(Vector2(ex, topy - 4.0), 4.5, 18.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.6), 1.0)
		15: # hibou : aigrettes
			for sgn in [-1.0, 1.0]:
				var x2: float = cc.x + sgn * dims.x * 0.3
				_fs(PackedVector2Array([Vector2(x2 - 10.0, topy + 20.0), Vector2(x2 + sgn * 6.0, topy - 8.0), Vector2(x2 + 10.0, topy + 20.0)]), dark)
		16: # ours : oreilles rondes
			for sgn in [-1.0, 1.0]:
				var ox: float = cc.x + sgn * dims.x * 0.34
				_el(Vector2(ox, topy + 12.0), 13.0, 12.0, dark)
				_el(Vector2(ox, topy + 13.0), 6.0, 5.5, fill.lightened(0.15), 1.0, 12)
		17: # grenouille : bosses des yeux
			var dx: float = _eye_dx(dims)
			for sgn in [-1.0, 1.0]:
				_el(Vector2(cc.x + sgn * dx, _eye_y(cc, dims)), 15.0, 14.0, fill.darkened(0.05))
		18: # escargot : antennes
			var fcx: float = cc.x - dims.x * 0.17
			for sgn in [-1.0, 1.0]:
				var a0 := Vector2(fcx + sgn * 8.0, topy + dims.y * 0.2)
				var a1 := Vector2(fcx + sgn * 13.0, topy - 12.0)
				draw_polyline(PackedVector2Array([a0, a0.lerp(a1, 0.5) + Vector2(sgn * 3.0, 0.0), a1]), edge, 2.6, true)
				_el(a1, 3.8, 3.8, fill.darkened(0.05), 1.6, 10)
		19: # souris : grandes oreilles rondes et queue fine
			for sgn in [-1.0, 1.0]:
				var mx: float = cc.x + sgn * dims.x * 0.36
				_el(Vector2(mx, topy + 14.0), 17.0, 16.0, dark)
				_el(Vector2(mx, topy + 15.0), 10.0, 9.5, Sketch.STAMP.lerp(Sketch.CREAM, 0.55), 1.0)
			var tl := PackedVector2Array([
				Vector2(cc.x + dims.x * 0.38, cc.y + 26.0), Vector2(cc.x + dims.x * 0.6, cc.y + 30.0),
				Vector2(cc.x + dims.x * 0.74, cc.y + 14.0), Vector2(cc.x + dims.x * 0.7, cc.y - 4.0)])
			draw_polyline(tl, edge, 3.0, true)


func _draw_front(cc: Vector2, dims: Vector2, fill: Color) -> void:
	var topy: float = cc.y - dims.y * 0.5
	var ey: float = _eye_y(cc, dims)
	var dark := fill.darkened(0.15)
	var edge := _edge(fill)
	var fc := _face_c(cc, dims)
	var pink := Sketch.STAMP.lerp(Sketch.CREAM, 0.5)
	match body:
		3: # voûté : bosse
			draw_arc(cc + Vector2(dims.x * 0.3, -dims.y * 0.1), dims.x * 0.18, -2.2, -0.2, 8, Color(edge, 0.25), 2.0, true)
		5: # chien : oreilles tombantes, museau
			var sway: float = sin(_t * 1.2) * 0.03
			for sgn in [-1.0, 1.0]:
				# oreilles tombantes symétriques, légèrement évasées vers l'extérieur
				var ec := Vector2(cc.x + sgn * dims.x * 0.41, topy + 30.0)
				var ear := Sketch.ellipse_pts(Vector2.ZERO, 10.0, 21.0, 16)
				for i in ear.size():
					ear[i] = ec + ear[i].rotated(-sgn * (0.16 + sway))
				_fs(ear, dark, 2.2, false)
			_el(Vector2(cc.x, ey + 19.0), 16.0, 10.5, fill.lightened(0.15), 1.8, 14)
			_el(Vector2(cc.x, ey + 13.0), 5.0, 3.5, Sketch.INK, 1.0, 8)
		6: # chat : nez et moustaches
			_fs(PackedVector2Array([Vector2(cc.x - 4.0, ey + 11.0), Vector2(cc.x + 4.0, ey + 11.0), Vector2(cc.x, ey + 16.0)]), pink, 1.2)
			var wh := PackedVector2Array()
			for k in 3:
				var dy: float = 10.0 + k * 4.0
				wh.append(Vector2(cc.x - 14.0, ey + dy)); wh.append(Vector2(cc.x - 36.0, ey + dy + (k - 1) * 4.0))
				wh.append(Vector2(cc.x + 14.0, ey + dy)); wh.append(Vector2(cc.x + 36.0, ey + dy + (k - 1) * 4.0))
			draw_multiline(wh, Color(Sketch.INK_SOFT, 0.8), 1.5, true)
		7: # oiseau : bec et ailes
			_fs(PackedVector2Array([Vector2(cc.x - 7.0, ey + 8.0), Vector2(cc.x + 7.0, ey + 8.0), Vector2(cc.x, ey + 20.0)]), Sketch.GOLD, 1.8)
			for sgn in [-1.0, 1.0]:
				_el(Vector2(cc.x + sgn * dims.x * 0.36, cc.y + 14.0), 9.0, 17.0, dark, 2.0, 12)
		8: # haute et mince : boutons
			for k in 3:
				draw_circle(Vector2(cc.x + _shift_at(0.55), cc.y + dims.y * (0.08 + 0.1 * k)), 2.2, Color(edge, 0.55))
		12: # cape : fermoir et plis
			var nk := Vector2(fc.x, ey + 36.0)
			var folds := PackedVector2Array()
			for k in 5:
				var fx: float = cc.x + dims.x * (-0.34 + 0.17 * k)
				folds.append(nk + Vector2((fx - cc.x) * 0.2, 6.0))
				folds.append(Vector2(fx, cc.y + dims.y * 0.4))
			draw_multiline(folds, Color(edge, 0.30), 1.8, true)
			_el(nk, 6.0, 6.0, Sketch.GOLD, 1.8, 12)
		13: # tablier
			_draw_apron(cc, dims, fill, fc, ey)
		14: # lapin : museau, moustaches
			_el(Vector2(cc.x, ey + 14.0), 10.0, 7.0, fill.lightened(0.18), 1.4, 12)
			_el(Vector2(cc.x, ey + 10.0), 3.0, 2.2, pink.darkened(0.2), 0.8, 8)
			var wh2 := PackedVector2Array()
			for k in 2:
				wh2.append(Vector2(cc.x - 10.0, ey + 12.0 + k * 4.0)); wh2.append(Vector2(cc.x - 30.0, ey + 8.0 + k * 9.0))
				wh2.append(Vector2(cc.x + 10.0, ey + 12.0 + k * 4.0)); wh2.append(Vector2(cc.x + 30.0, ey + 8.0 + k * 9.0))
			draw_multiline(wh2, Color(Sketch.INK_SOFT, 0.7), 1.3, true)
		15: # hibou : disques des yeux, bec, plumes, ailes
			var dx: float = _eye_dx(dims)
			for sgn in [-1.0, 1.0]:
				_el(Vector2(cc.x + sgn * dx, ey), 15.0, 15.0, Sketch.CREAM.lerp(fill, 0.25), 1.8, 14)
				_el(Vector2(cc.x + sgn * dims.x * 0.4, cc.y + 14.0), 9.0, 22.0, dark, 2.0, 12)
			_fs(PackedVector2Array([Vector2(cc.x - 5.0, ey + 6.0), Vector2(cc.x + 5.0, ey + 6.0), Vector2(cc.x, ey + 16.0)]), Sketch.GOLD, 1.6)
			for k in 3:
				draw_arc(Vector2(cc.x, cc.y + 22.0 + k * 11.0), 12.0, 0.3, PI - 0.3, 8, Color(edge, 0.30), 1.6, true)
		16: # ours : museau
			_el(Vector2(cc.x, ey + 16.0), 17.0, 12.0, fill.lightened(0.18), 1.8, 14)
			_el(Vector2(cc.x, ey + 9.0), 5.5, 4.0, Sketch.INK_SOFT, 1.0, 8)
		17: # grenouille : disques blancs, taches
			var dx2: float = _eye_dx(dims)
			for sgn in [-1.0, 1.0]:
				_el(Vector2(cc.x + sgn * dx2, ey), 10.5, 10.5, Sketch.CREAM, 1.6, 12)
			for k in 3:
				draw_circle(Vector2(cc.x - 22.0 + k * 22.0, cc.y + 6.0 + (k % 2) * 8.0), 4.0, Color(edge, 0.16))
		18: # escargot : coquille en spirale
			var sc_c := Vector2(cc.x + dims.x * 0.22, cc.y - dims.y * 0.05)
			_el(sc_c, 27.0, 27.0, Sketch.WOOD.lerp(fill, 0.35), 2.4, 20)
			for k in 3:
				draw_arc(sc_c + Vector2(k * 1.2, 0.0), 21.0 - k * 7.0, 0.6 + k * 0.5, TAU * 0.92 - k * 0.2, 14, Color(edge, 0.55), 1.8, true)
			draw_arc(sc_c, 22.0, PI * 1.1, PI * 1.5, 8, Color(Sketch.CREAM, 0.55), 2.5, true)
		19: # souris : nez et moustaches
			_el(Vector2(cc.x, ey + 11.0), 4.5, 3.5, pink.darkened(0.15), 1.0, 8)
			var wh3 := PackedVector2Array()
			for k in 3:
				wh3.append(Vector2(cc.x - 12.0, ey + 12.0 + k * 3.0)); wh3.append(Vector2(cc.x - 34.0, ey + 6.0 + k * 8.0))
				wh3.append(Vector2(cc.x + 12.0, ey + 12.0 + k * 3.0)); wh3.append(Vector2(cc.x + 34.0, ey + 6.0 + k * 8.0))
			draw_multiline(wh3, Color(Sketch.INK_SOFT, 0.7), 1.3, true)


func _draw_apron(cc: Vector2, dims: Vector2, fill: Color, fc: Vector2, ey: float) -> void:
	# bavette qui part du cou (sous le menton), taille marquée, jupe évasée jusqu'au-dessus de l'ourlet : une seule forme symétrique
	var top: float = cc.y - dims.y * 0.5
	var bot: float = cc.y + dims.y * 0.5
	var yn: float = ey + 31.0
	var y2: float = minf(maxf(top + dims.y * 0.85, yn + 26.0), bot - 12.0)
	if y2 - yn < 14.0:
		return   # corps trop petit pour un tablier lisible
	var yw: float = yn + (y2 - yn) * 0.38
	var xn: float = fc.x
	var xw: float = cc.x + _shift_at((yw - top) / dims.y)
	var x2: float = cc.x + _shift_at((y2 - top) / dims.y)
	var ww: float = minf(_half_w(dims, (yw - top) / dims.y) * 0.5, 26.0)
	var w2: float = _half_w(dims, (y2 - top) / dims.y) * 0.84
	var edge := _edge(fill)
	var cloth := Sketch.CREAM.lerp(fill, 0.12)
	var ap := PackedVector2Array([
		Vector2(xn - 10.0, yn), Vector2(xn + 10.0, yn), Vector2(xw + ww, yw),
		Vector2(x2 + w2, y2), Vector2(x2 - w2, y2), Vector2(xw - ww, yw)])
	_fs(ap, cloth, 2.0)
	# cordon de nuque et nœud de taille
	draw_polyline(PackedVector2Array([Vector2(xn - 10.0, yn), Vector2(xn - 15.0, yn - 7.0)]), Color(edge, 0.7), 2.0, true)
	draw_polyline(PackedVector2Array([Vector2(xn + 10.0, yn), Vector2(xn + 15.0, yn - 7.0)]), Color(edge, 0.7), 2.0, true)
	_ln(Vector2(xw - ww, yw), Vector2(xw + ww, yw), Color(edge, 0.4), 1.6)
	if y2 - yw > 20.0:
		draw_polyline(_rloop(Vector2(x2, yw + (y2 - yw) * 0.5 + 2.0), w2 * 0.7, minf(18.0, (y2 - yw) * 0.5), 4.0), Color(edge, 0.5), 1.6, true)


func _draw_special(cc: Vector2, dims: Vector2) -> void:
	var p := Vector2(cc.x, cc.y - dims.y * 0.5 - 34.0)
	var k: float = 0.85 + 0.15 * sin(_t * 2.2)
	draw_circle(p, 22.0 * k, Color(Sketch.GOLD, 0.10))
	draw_circle(p, 16.0 * k, Color(Sketch.GOLD, 0.12))
	var long_r: float = 14.0 * k
	var short_r: float = 5.0 * k
	var star := PackedVector2Array()
	for i in 8:
		var ang: float = -PI * 0.5 + i * PI / 4.0
		var r: float = long_r if i % 2 == 0 else short_r
		star.append(p + Vector2(cos(ang), sin(ang)) * r)
	_fs(star, Sketch.GOLD, 1.6)


static var _aura_tex: ImageTexture
const AURA_R := 178.0


## Les 6 disques concentriques de l'aura (alpha cumulé) en UNE texture blanche, teintée au dessin : 1 commande au lieu de 6 grands
## disques translucides qui se recouvrent (très coûteux en rendu logiciel).
static func _aura_texture() -> ImageTexture:
	if _aura_tex != null:
		return _aura_tex
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5) * AURA_R
			var keep := 1.0
			for i in 6:
				if d < 170.0 - i * 18.0:
					keep *= 1.0 - (0.045 + i * 0.008)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0 - keep))
	_aura_tex = ImageTexture.create_from_image(img)
	return _aura_tex


func _draw_aura(c: Vector2, col: Color) -> void:
	var pulse := 1.0 + sin(_t * 1.2) * 0.04
	if Sketch.detail <= 1:
		var half := AURA_R * pulse
		draw_texture_rect(_aura_texture(), Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), false, Color(col, 1.0))
	else:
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


# ---------------------------------------------------------------- visage

func _draw_eyes(l: Vector2, r: Vector2, blink: bool) -> void:
	var ink := Color(Sketch.INK, 0.95)
	match eyes:
		0:
			if blink:
				draw_line(l + Vector2(-5, 0), l + Vector2(5, 0), ink, 3.0, true)
				draw_line(r + Vector2(-5, 0), r + Vector2(5, 0), ink, 3.0, true)
			else:
				draw_circle(l, 4.5, ink)
				draw_circle(r, 4.5, ink)
				draw_circle(l + Vector2(-1.5, -1.5), 1.3, Sketch.CREAM)
				draw_circle(r + Vector2(-1.5, -1.5), 1.3, Sketch.CREAM)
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
			var lash := PackedVector2Array()
			for k in 3:
				var a: float = -PI * 0.5 - 0.6 + k * 0.6
				var d := Vector2(cos(a), sin(a))
				lash.append(l + d * 6.0); lash.append(l + d * 10.0 + Vector2(-2, 0))
				lash.append(r + d * 6.0); lash.append(r + d * 10.0 + Vector2(2, 0))
			draw_multiline(lash, ink, 1.8, true)
		3: # lunettes rondes : rayon borné par l'écart des yeux, les verres ne se chevauchent jamais
			var gr: float = minf(11.0, (r.x - l.x) * 0.5 - 2.5)
			if blink:
				draw_line(l + Vector2(-4, 0), l + Vector2(4, 0), ink, 2.5, true)
				draw_line(r + Vector2(-4, 0), r + Vector2(4, 0), ink, 2.5, true)
			else:
				draw_circle(l, 3.2, ink)
				draw_circle(r, 3.2, ink)
			draw_arc(l, gr, 0.0, TAU, 20, ink, 2.2, true)
			draw_arc(r, gr, 0.0, TAU, 20, ink, 2.2, true)
			draw_line(l + Vector2(gr, -1.0), r + Vector2(-gr, -1.0), ink, 2.2, true)
		4:
			if blink:
				draw_line(l + Vector2(-4, 0), l + Vector2(4, 0), ink, 2.8, true)
			else:
				draw_circle(l, 4.0, ink)
			draw_circle(r, 3.5, ink)
			draw_arc(r, 11.0, 0.0, TAU, 18, ink, 2.2, true)
			draw_polyline(PackedVector2Array([r + Vector2(8, 8), r + Vector2(12, 22), r + Vector2(8, 34)]), Color(ink, 0.6), 1.5, true)
		5:
			if blink:
				draw_line(l + Vector2(-6, 0), l + Vector2(6, 0), ink, 3.0, true)
				draw_line(r + Vector2(-6, 0), r + Vector2(6, 0), ink, 3.0, true)
			else:
				draw_circle(l, 8.0, ink)
				draw_circle(r, 8.0, ink)
				draw_circle(l + Vector2(-2.5, -2.5), 2.6, Sketch.CREAM)
				draw_circle(r + Vector2(-2.5, -2.5), 2.6, Sketch.CREAM)
		6: # paupières lourdes
			if blink:
				draw_line(l + Vector2(-6, 0), l + Vector2(6, 0), ink, 2.8, true)
				draw_line(r + Vector2(-6, 0), r + Vector2(6, 0), ink, 2.8, true)
			else:
				draw_circle(l + Vector2(0, 2.0), 3.8, ink)
				draw_circle(r + Vector2(0, 2.0), 3.8, ink)
				draw_line(l + Vector2(-7, -1.5), l + Vector2(7, -1.5), ink, 3.0, true)
				draw_line(r + Vector2(-7, -1.5), r + Vector2(7, -1.5), ink, 3.0, true)
		7: # en fente, l'air sournois
			draw_line(l + Vector2(-6, -2), l + Vector2(6, 1), ink, 3.2, true)
			draw_line(r + Vector2(-6, 1), r + Vector2(6, -2), ink, 3.2, true)
		8: # écarquillés, pupilles qui glissent
			var sx: float = sin(_t * 0.6 + seed_v) * 2.6
			draw_arc(l, 8.0, 0.0, TAU, 14, ink, 2.0, true)
			draw_arc(r, 8.0, 0.0, TAU, 14, ink, 2.0, true)
			if not blink:
				draw_circle(l + Vector2(sx, 0), 2.6, ink)
				draw_circle(r + Vector2(sx, 0), 2.6, ink)
			else:
				draw_line(l + Vector2(-7, 0), l + Vector2(7, 0), ink, 2.4, true)
				draw_line(r + Vector2(-7, 0), r + Vector2(7, 0), ink, 2.4, true)
		9: # ovales hauts
			if blink:
				draw_line(l + Vector2(-4, 0), l + Vector2(4, 0), ink, 2.8, true)
				draw_line(r + Vector2(-4, 0), r + Vector2(4, 0), ink, 2.8, true)
			else:
				draw_colored_polygon(Sketch.ellipse_pts(l, 3.6, 6.6, 10), ink)
				draw_colored_polygon(Sketch.ellipse_pts(r, 3.6, 6.6, 10), ink)
				draw_circle(l + Vector2(-1.2, -2.5), 1.2, Sketch.CREAM)
				draw_circle(r + Vector2(-1.2, -2.5), 1.2, Sketch.CREAM)
		10: # sourcils haussés
			draw_circle(l, 3.5, ink)
			draw_circle(r, 3.5, ink)
			draw_arc(l + Vector2(0, -2), 8.5, PI + 0.5, TAU - 0.5, 8, ink, 2.2, true)
			draw_arc(r + Vector2(0, -2), 8.5, PI + 0.5, TAU - 0.5, 8, ink, 2.2, true)
		_: # sourcils froncés
			if blink:
				draw_line(l + Vector2(-4, 0), l + Vector2(4, 0), ink, 2.8, true)
				draw_line(r + Vector2(-4, 0), r + Vector2(4, 0), ink, 2.8, true)
			else:
				draw_circle(l, 4.0, ink)
				draw_circle(r, 4.0, ink)
			draw_line(l + Vector2(-8, -10), l + Vector2(5, -6), ink, 2.8, true)
			draw_line(r + Vector2(8, -10), r + Vector2(-5, -6), ink, 2.8, true)


func _draw_mouth(p: Vector2, kind: int, k: float) -> void:
	var ink := Color(Sketch.INK, 0.95)
	match kind:
		0: # neutre
			draw_polyline(PackedVector2Array([p + Vector2(-6, 0) * k, p + Vector2(0, 0.8), p + Vector2(6, 0) * k]), ink, 2.8, true)
		1: # petite moue
			draw_arc(p + Vector2(0, 5), 5.0 * k, PI + 0.6, TAU - 0.6, 8, ink, 2.6, true)
		2: # sourire en coin
			draw_polyline(PackedVector2Array([p + Vector2(-5, 1) * k, p + Vector2(0, 3), p + Vector2(5, 1) * k, p + Vector2(8, -3) * k]), ink, 2.6, true)
		3: # bouche ouverte qui parle
			var ry: float = 2.5 + 4.0 * absf(sin(_t * 6.0 + seed_v))
			draw_colored_polygon(Sketch.ellipse_pts(p + Vector2(0, 2), 5.5 * k, ry, 10), ink)
		4: # petit « o »
			draw_arc(p + Vector2(0, 1), 3.6, 0.0, TAU, 10, ink, 2.5, true)
		5: # ondulée
			draw_polyline(PackedVector2Array([p + Vector2(-8, 0) * k, p + Vector2(-4, -2) * k, p + Vector2(0, 1), p + Vector2(4, -2) * k, p + Vector2(8, 0) * k]), ink, 2.4, true)
		6: # grand sourire
			draw_arc(p + Vector2(0, -4), 9.0 * k, 0.2 * PI, 0.8 * PI, 10, ink, 2.8, true)
		_: # de guingois
			draw_polyline(PackedVector2Array([p + Vector2(-6, -1) * k, p + Vector2(6, 2) * k]), ink, 2.8, true)


func _draw_face(fc: Vector2, cc: Vector2, dims: Vector2) -> void:
	var ink := Sketch.INK
	var ey := _eye_y(cc, dims)
	var dx := _eye_dx(dims)
	var l := Vector2(fc.x - dx, ey)
	var r := Vector2(fc.x + dx, ey)
	var my: float = ey + 22.0
	var mk: float = 1.0
	if body == 17:
		my = ey + 32.0
		mk = 1.7
	elif body == 18:
		my = ey + 19.0
	var impatient := patience >= 1.0 and not happy
	var period: float = 4.0 + fposmod(seed_v, 1.7)
	var blink: bool = fposmod(_t + seed_v * 1.9, period) < 0.13
	var blush: bool = _rnd(5) > 0.5 and body != 15   # le hibou a déjà ses disques autour des yeux
	if happy:
		draw_arc(l, 7.0, PI, TAU, 10, ink, 3.0, true)
		draw_arc(r, 7.0, PI, TAU, 10, ink, 3.0, true)
		draw_circle(l + Vector2(-5, 14), 8.0, Color(Sketch.STAMP, 0.12))
		draw_circle(l + Vector2(-5, 14), 5.5, Color(Sketch.STAMP, 0.18))
		draw_circle(r + Vector2(5, 14), 8.0, Color(Sketch.STAMP, 0.12))
		draw_circle(r + Vector2(5, 14), 5.5, Color(Sketch.STAMP, 0.18))
		draw_arc(Vector2(fc.x, my - 8.0), 9.0 * mk, 0.15 * PI, 0.85 * PI, 10, ink, 3.0, true)
	elif impatient:
		draw_circle(l, 4.5, ink)
		draw_circle(r, 4.5, ink)
		draw_line(l + Vector2(-9, -12), l + Vector2(7, -8), ink, 3.0, true)
		draw_line(r + Vector2(9, -12), r + Vector2(-7, -8), ink, 3.0, true)
		draw_polyline(PackedVector2Array([
			Vector2(fc.x - 10.0, my), Vector2(fc.x - 4.0, my - 4.0),
			Vector2(fc.x + 3.0, my + 1.0), Vector2(fc.x + 10.0, my - 3.0)]), ink, 3.0, true)
		var drop := Vector2(fc.x + dims.x * 0.38, ey - 14.0 + sin(_t * 4.0) * 2.0)
		_el(drop, 4.0, 6.0, Sketch.DUST_BLUE, 1.6, 8)
	else:
		_draw_eyes(l, r, blink)
		if blush:
			for sgn in [-1.0, 1.0]:
				var q := Vector2(fc.x + sgn * (dx + 7.0), ey + 12.0)
				draw_circle(q, 7.5, Color(Sketch.STAMP, 0.10))
				draw_circle(q, 5.0, Color(Sketch.STAMP, 0.14))
		if body != 7 and body != 15:
			var kind: int = int(_rnd(4) * 7.0) % 7   # 0..6 : pas de bouche « de guingois »
			if eyes == 1:
				kind = 4
			_draw_mouth(Vector2(fc.x, my), kind, mk)
	# arc d'ombre sous le visage
	draw_arc(Vector2(fc.x, ey + 31.0), dims.x * 0.16, 0.25, PI - 0.25, 6, Color(Sketch.INK, 0.08), 3.0, true)


# ---------------------------------------------------------------- accessoires

func _draw_accessory(cc: Vector2, dims: Vector2) -> void:
	var fc := _face_c(cc, dims)
	var top := Vector2(cc.x + _shift_at(0.04), cc.y - dims.y * 0.5 + 2.0)
	var ey: float = _eye_y(cc, dims)
	var dx := _eye_dx(dims)
	var hw: float = maxf(_half_w(dims, 0.12), 12.0)
	var acc: int = accessory
	if _is_animal():
		# pas de chapeaux : collier, nœud, fleur, cravate, écharpe, médaille ou rien
		match acc:
			0, 8: return
			6, 7, 10, 14, 15, 29, 30: pass
			_: acc = 29
	var ny: float = ey + 34.0
	if body == 17:
		ny = ey + 42.0
	var cx: float = fc.x
	var main := _acc_col()
	var paper := Sketch.GOLD.lerp(Sketch.CREAM, 0.3)
	var hair := Sketch.WOOD_DARK.lerp(Sketch.INK_SOFT, 0.4)
	match acc:
		1: # chapeau melon
			_el(top + Vector2(0, -10), hw * 0.54, 16.0, Sketch.INK_SOFT, 2.2, 18)
			_el(top + Vector2(0, 3), hw * 0.84, 6.0, Sketch.INK_SOFT, 2.2, 18)
		2: # béret
			_el(top + Vector2(8, -4), hw * 0.84, 11.0, Sketch.ACCENT.lerp(Sketch.CREAM, 0.3), 2.2, 18)
			_ln(top + Vector2(10, -14), top + Vector2(10, -22), _edge(Sketch.ACCENT), 3.0)
		3: # épi de cheveux
			for k in 3:
				var b0 := top + Vector2(-8 + k * 8, 3)
				var b1 := top + Vector2(-12 + k * 12, -16)
				draw_polyline(PackedVector2Array([b0, b0.lerp(b1, 0.5) + Vector2(2, 0), b1]), _edge(hair), 3.0, true)
		4: # couronne de papier
			var bw: float = hw * 0.42
			_fs(PackedVector2Array([
				top + Vector2(-bw, 4), top + Vector2(-bw, -14), top + Vector2(-bw * 0.5, -6), top + Vector2(0, -17),
				top + Vector2(bw * 0.5, -6), top + Vector2(bw, -14), top + Vector2(bw, 4)]), paper, 2.0)
		5: # casque
			var rx: float = hw * 0.68
			var helm := PackedVector2Array()
			for i in 9:
				var a: float = PI + PI * i / 8.0
				helm.append(top + Vector2(cos(a) * rx, 8.0 + sin(a) * 22.0))
			_fs(helm, Sketch.STONE, 2.2, false)
			_ln(top + Vector2(-rx - 5.0, 8), top + Vector2(rx + 5.0, 8), _edge(Sketch.STONE), 3.0)
			_ln(top + Vector2(0, -13), top + Vector2(0, 7), Color(Sketch.INK_SOFT, 0.8), 2.0)
		6: # foulard / collier
			var wx: float = hw * 0.62
			var sc := Sketch.ACCENT.lerp(Sketch.CREAM, 0.35)
			_el(Vector2(cx, ny), wx, 6.0, sc, 2.0, 14)
			_fs(PackedVector2Array([Vector2(cx + 4, ny + 2), Vector2(cx + 16, ny + 6), Vector2(cx + 13, ny + 24), Vector2(cx + 2, ny + 18)]), sc, 1.8)
		7: # nœud papillon
			var bow := Sketch.WOOD_DARK
			_fs(PackedVector2Array([Vector2(cx, ny), Vector2(cx - 15, ny - 8), Vector2(cx - 15, ny + 8)]), bow, 1.8)
			_fs(PackedVector2Array([Vector2(cx, ny), Vector2(cx + 15, ny - 8), Vector2(cx + 15, ny + 8)]), bow, 1.8)
			_el(Vector2(cx, ny), 3.5, 3.5, bow.darkened(0.2), 1.6, 10)
		8: # lunettes relevées sur le front
			var fy: float = ey - 24.0
			draw_arc(Vector2(cx - 9, fy), 7.0, 0.0, TAU, 14, _edge(Sketch.STONE), 2.2, true)
			draw_arc(Vector2(cx + 9, fy), 7.0, 0.0, TAU, 14, _edge(Sketch.STONE), 2.2, true)
			_ln(Vector2(cx - 2, fy), Vector2(cx + 2, fy), _edge(Sketch.STONE), 2.0)
		9: # bonnet
			var wool := Sketch.DUST_BLUE
			_el(top + Vector2(0, -6), hw * 0.62, 18.0, wool, 2.2, 18)
			_fs(Sketch.rrect_pts(Rect2(top.x - hw * 0.68, top.y + 1.0, hw * 1.36, 10.0), 4.0, 3), Sketch.ACCENT.lerp(Sketch.CREAM, 0.4), 2.0, false)
			_el(top + Vector2(0, -25), 5.0, 5.0, Sketch.CREAM, 1.6, 10)
		10: # fleur
			var fp := top + Vector2(hw * 0.4, -6)
			_ln(fp, fp + Vector2(-3, 14), Sketch.SAGE.darkened(0.3), 2.2)
			for k in 5:
				var a2: float = TAU * k / 5.0 - PI * 0.5
				_el(fp + Vector2(cos(a2), sin(a2)) * 6.0, 4.0, 4.0, Sketch.CREAM, 1.2, 8)
			_el(fp, 3.2, 3.2, Sketch.GOLD, 1.2, 8)
		11: # haut-de-forme
			_fs(Sketch.rrect_pts(Rect2(top.x - hw * 0.5, top.y - 36.0, hw, 40.0), 5.0, 3), Sketch.INK_SOFT.darkened(0.1), 2.2, false)
			_el(top + Vector2(0, -36), hw * 0.5, 5.0, Sketch.INK_SOFT, 1.8, 14)
			_el(top + Vector2(0, 4), hw * 0.88, 6.0, Sketch.INK_SOFT.darkened(0.1), 2.2, 18)
			_fs(Sketch.rrect_pts(Rect2(top.x - hw * 0.5, top.y - 8.0, hw, 8.0), 2.0, 2), main, 1.6, false)
		12: # lunettes carrées
			var gl := _edge(Sketch.STONE)
			var gw: float = minf(22.0, dx * 2.0 - 5.0)
			draw_polyline(_rloop(Vector2(cx - dx, ey), gw, 16.0, 4.0), gl, 2.3, true)
			draw_polyline(_rloop(Vector2(cx + dx, ey), gw, 16.0, 4.0), gl, 2.3, true)
			_ln(Vector2(cx - dx + gw * 0.5, ey - 2.0), Vector2(cx + dx - gw * 0.5, ey - 2.0), gl, 2.3)
			_ln(Vector2(cx - dx - gw * 0.5, ey - 2.0), Vector2(cx - dx - gw * 0.5 - 5.0, ey - 4.0), gl, 2.0)
			_ln(Vector2(cx + dx + gw * 0.5, ey - 2.0), Vector2(cx + dx + gw * 0.5 + 5.0, ey - 4.0), gl, 2.0)
		13: # lunettes demi-lune
			var gl2 := _edge(Sketch.GOLD)
			var gh: float = minf(9.5, dx - 2.5)
			for sgn in [-1.0, 1.0]:
				var ec := Vector2(cx + sgn * dx, ey - 2.0)
				draw_arc(ec, gh, 0.0, PI, 12, gl2, 2.3, true)
				_ln(ec + Vector2(-gh, 0), ec + Vector2(gh, 0), gl2, 2.0)
			_ln(Vector2(cx - dx + gh, ey - 2.0), Vector2(cx + dx - gh, ey - 2.0), gl2, 2.0)
		14: # cravate
			_fs(PackedVector2Array([Vector2(cx - 5, ny - 4), Vector2(cx + 5, ny - 4), Vector2(cx + 3, ny + 3), Vector2(cx - 3, ny + 3)]), main, 1.6)
			_fs(PackedVector2Array([Vector2(cx - 3, ny + 3), Vector2(cx + 3, ny + 3), Vector2(cx + 7, ny + 24), Vector2(cx, ny + 30), Vector2(cx - 7, ny + 24)]), main, 1.8)
			_ln(Vector2(cx - 3, ny + 14), Vector2(cx + 4, ny + 12), Color(Sketch.CREAM, 0.5), 1.6)
		15: # écharpe longue
			var sc2 := Sketch.STAMP.lerp(Sketch.CREAM, 0.45)
			_el(Vector2(cx, ny), hw * 0.62, 7.0, sc2, 2.0, 14)
			_fs(PackedVector2Array([Vector2(cx + 6, ny + 3), Vector2(cx + 19, ny + 6), Vector2(cx + 22, ny + 38), Vector2(cx + 8, ny + 40)]), sc2, 1.8)
			draw_multiline(PackedVector2Array([
				Vector2(cx + 8, ny + 22), Vector2(cx + 21, ny + 24), Vector2(cx + 8, ny + 30), Vector2(cx + 21, ny + 32)]), Color(Sketch.CREAM, 0.7), 2.0, true)
		16: # casque audio
			var hr: float = maxf(_half_w(dims, 0.36) + 1.0, 18.0)
			var hc := Vector2(cx, ey)
			draw_arc(hc, hr, PI + 0.15, TAU - 0.15, 16, _edge(Sketch.INK_SOFT), 6.0, true)
			draw_arc(hc, hr, PI + 0.15, TAU - 0.15, 16, Sketch.INK_SOFT, 3.5, true)
			for sgn in [-1.0, 1.0]:
				_fs(Sketch.rrect_pts(Rect2(hc.x + sgn * hr - 6.0, hc.y - 8.0, 12.0, 20.0), 5.0, 3), main, 2.0, false)
		17: # couronne dorée
			var cw: float = hw * 0.52
			_fs(PackedVector2Array([
				top + Vector2(-cw, 5), top + Vector2(-cw, -14), top + Vector2(-cw * 0.5, -5), top + Vector2(0, -20),
				top + Vector2(cw * 0.5, -5), top + Vector2(cw, -14), top + Vector2(cw, 5)]), Sketch.GOLD, 2.2)
			_el(top + Vector2(0, -3), 3.0, 3.0, Sketch.STAMP.lerp(Sketch.CREAM, 0.4), 1.2, 8)
		18: # toque de cuisinier
			for k in 3:
				_el(top + Vector2((k - 1) * hw * 0.38, -14.0 - (1 - absi(k - 1)) * 6.0), hw * 0.28, 15.0, Sketch.CREAM, 2.0, 14)
			_fs(Sketch.rrect_pts(Rect2(top.x - hw * 0.5, top.y - 4.0, hw, 14.0), 4.0, 3), Sketch.CREAM, 2.0, false)
		19: # bandeau
			var by: float = ey - 17.0
			var hwb: float = _half_w(dims, 0.28) - 1.0
			var band := PackedVector2Array()
			for k in 9:
				var x: float = -hwb + 2.0 * hwb * k / 8.0
				band.append(Vector2(cx + x, by + 5.0 * (x * x) / maxf(hwb * hwb, 1.0)))
			draw_polyline(band, _edge(main), 8.0, true)
			draw_polyline(band, main, 5.5, true)
			_el(Vector2(cx + hwb * 0.7, by + 4.0), 5.0, 4.0, main, 1.6, 10)
		20: # col de chemise
			var cw2 := Sketch.CREAM
			_fs(PackedVector2Array([Vector2(cx - 1, ny - 3), Vector2(cx - 17, ny - 9), Vector2(cx - 14, ny + 9)]), cw2, 1.6)
			_fs(PackedVector2Array([Vector2(cx + 1, ny - 3), Vector2(cx + 17, ny - 9), Vector2(cx + 14, ny + 9)]), cw2, 1.6)
			for k in 2:
				draw_circle(Vector2(cx, ny + 8.0 + k * 9.0), 1.8, Color(_edge(Sketch.CREAM), 0.7))
		21: # bretelles
			var bc := Sketch.WOOD_DARK
			for sgn in [-1.0, 1.0]:
				var bx: float = cx + sgn * 15.0
				draw_line(Vector2(bx, ny - 2.0), Vector2(bx, ny + 34.0), _edge(bc), 7.0, true)
				draw_line(Vector2(bx, ny - 2.0), Vector2(bx, ny + 34.0), bc, 4.5, true)
				draw_circle(Vector2(bx, ny + 28.0), 2.2, Sketch.GOLD)
		22: # tablier
			_draw_apron(cc, dims, Sketch.CREAM, fc, ey)
		23: # afro
			var pcs: Array[Vector2] = [Vector2(-0.72, 2.0), Vector2(-0.38, -9.0), Vector2(0.0, -13.0), Vector2(0.38, -9.0), Vector2(0.72, 2.0)]
			for q in pcs:
				_el(top + Vector2(q.x * hw, q.y), hw * 0.34, hw * 0.32, hair, 2.0, 14)
		24: # chignon
			_el(top + Vector2(0, 5), hw * 0.9, 12.0, hair, 2.0, 18)
			_el(top + Vector2(0, -12), 11.0, 10.0, hair, 2.0, 14)
			_ln(top + Vector2(-6, -3), top + Vector2(6, -3), main, 3.0)
		25: # queue-de-cheval
			_el(top + Vector2(0, 5), hw * 0.9, 12.0, hair, 2.0, 18)
			_el(top + Vector2(hw * 0.98, 12.0), 7.0, 17.0, hair, 2.0, 12)
			_ln(top + Vector2(hw * 0.82, 4.0), top + Vector2(hw * 0.98, 5.0), main, 4.0)
		26: # chapeau pointu
			_fs(PackedVector2Array([top + Vector2(-hw * 0.52, 3), top + Vector2(hw * 0.52, 3), top + Vector2(hw * 0.2, -22), top + Vector2(hw * 0.5, -40), top + Vector2(-hw * 0.1, -26)]), Sketch.ACCENT.lerp(Sketch.INK_SOFT, 0.45), 2.2)
			_el(top + Vector2(0, 3), hw * 0.9, 5.5, Sketch.ACCENT.lerp(Sketch.INK_SOFT, 0.5), 2.2, 18)
			_fs(Sketch.rrect_pts(Rect2(top.x - hw * 0.5, top.y - 5.0, hw, 7.0), 2.0, 2), Sketch.GOLD, 1.4, false)
		27: # casquette
			var cap := PackedVector2Array()
			for i in 9:
				var a3: float = PI + PI * i / 8.0
				cap.append(top + Vector2(cos(a3) * hw * 0.66, 7.0 + sin(a3) * 18.0))
			_fs(cap, main, 2.2, false)
			_el(top + Vector2(hw * 0.7, 6.0), hw * 0.42, 4.5, main.darkened(0.12), 2.0, 14)
		28: # bonnet de nuit
			_fs(PackedVector2Array([top + Vector2(-hw * 0.6, 4), top + Vector2(-hw * 0.35, -18), top + Vector2(hw * 0.3, -27), top + Vector2(hw * 0.95, -18), top + Vector2(hw * 0.95, -8), top + Vector2(hw * 0.35, -12), top + Vector2(hw * 0.6, 4)]), Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.25), 2.2)
			_el(top + Vector2(hw * 0.98, -4.0), 5.0, 5.0, Sketch.CREAM, 1.6, 10)
			_fs(Sketch.rrect_pts(Rect2(top.x - hw * 0.62, top.y - 2.0, hw * 1.24, 8.0), 3.0, 3), Sketch.CREAM, 1.8, false)
		29: # collier à médaille
			_el(Vector2(cx, ny), hw * 0.58, 5.0, main, 1.8, 14)
			_el(Vector2(cx, ny + 11.0), 5.0, 5.0, Sketch.GOLD, 1.6, 10)
		30: # nœud dans les cheveux
			var bp := top + Vector2(hw * 0.42, -2.0)
			_fs(PackedVector2Array([bp, bp + Vector2(-14, -8), bp + Vector2(-14, 8)]), main, 1.8)
			_fs(PackedVector2Array([bp, bp + Vector2(14, -8), bp + Vector2(14, 8)]), main, 1.8)
			_el(bp, 3.4, 3.4, main.darkened(0.2), 1.4, 10)
