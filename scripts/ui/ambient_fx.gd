class_name AmbientFx
extends Control
## Ambiance vivante et discrète, à poser par-dessus le décor (position 0,0, zone gauche 880×720) :
## poussière dans le cône de la lampe, trotteuse de l'horloge, vacillement du néon, et, très rarement,
## un papillon de nuit ou une feuille de papier qui traverse la pièce.

const DUST_COUNT := 25
const CLOCK_C := Vector2(810.0, 80.0)
const NEON := Rect2(480.0, 8.0, 250.0, 10.0)

var _t: float = 0.0
var _rd: float = 0.0
var _next_event: float = 0.0
var _fly_on: bool = false
var _fly_t: float = 0.0
var _fly_kind: int = 0
var _fly_y: float = 200.0


func _init() -> void:
	size = Vector2(880.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_next_event = randf_range(25.0, 50.0)


func _process(delta: float) -> void:
	if Access.reduced_motion:   # mouvements réduits : pas de passage de mouche/papillon ni de balancement
		_fly_on = false
		return
	_t += delta
	if _fly_on:
		_fly_t += delta
		if _fly_t > 34.0:
			_fly_on = false
			_next_event = _t + randf_range(40.0, 70.0)
	elif _t >= _next_event:
		_fly_on = true
		_fly_t = 0.0
		_fly_kind = randi() % 2
		_fly_y = randf_range(130.0, 360.0)
	# PERF : mouvements très lents (poussière 2-6 px/s, scintillement) : 15 Hz suffisent, même sur GPU (≈ 60 commandes par redessin)
	_rd += delta
	if _rd >= maxf(Sketch.redraw_interval, 0.066):
		_rd = 0.0
		queue_redraw()


func _draw() -> void:
	_draw_glow()
	_draw_dust()
	_draw_seconds()
	_draw_neon()
	_draw_ghost_cat()
	if _fly_on:
		_draw_flyer()


## Un petit chat noir fantôme dort en rond sur le haut de l'horloge : il respire doucement, et rêve en « z ».
func _draw_ghost_cat() -> void:
	var c := Vector2(CLOCK_C.x, 36.0)               # posé sur le dessus de l'horloge (rayon 40 : sommet à y = 40)
	var breathe := 1.0 + 0.07 * sin(_t * 1.4)
	var body := Color(0.15, 0.15, 0.19, 0.93)
	var rim := Color(0.62, 0.66, 0.74, 0.55)          # liseré clair : le chat noir reste visible sur le mur
	# corps en boule : dessus rond, dessous qui s'effiloche comme un fantôme
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		pts.append(c + Vector2(cos(a) * 25.0, sin(a) * 11.0 * breathe))
	for j in 9:
		var t := float(j) / 8.0
		pts.append(c + Vector2(25.0 - 50.0 * t, 4.0 + sin(t * TAU * 2.0 + _t * 0.6) * 2.4))
	draw_colored_polygon(pts, body)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, rim, 1.4, true)
	# tête blottie à gauche, oreilles pointues bien dégagées (contour clair pour les détacher du corps)
	var head := c + Vector2(-17.0, -4.0)
	for ex in [-5.5, 5.5]:
		var base := head + Vector2(ex, -4.0)
		var ear := PackedVector2Array([base + Vector2(-4.5, 2.0), base + Vector2(ex * 0.3, -9.0), base + Vector2(4.5, 2.0)])
		draw_colored_polygon(ear, body)
		draw_polyline(PackedVector2Array([ear[0], ear[1], ear[2]]), rim, 1.2, true)
	draw_colored_polygon(Sketch.ellipse_pts(head, 9.5, 8.5, 16), body)
	draw_arc(head, 9.5, PI * 0.8, PI * 2.2, 14, rim, 1.2, true)
	# yeux fermés, petit museau
	draw_arc(head + Vector2(-3.0, -0.5), 2.2, 0.15, PI - 0.15, 6, Color(Sketch.CREAM, 0.85), 1.4, true)
	draw_arc(head + Vector2(3.5, -0.5), 2.2, 0.15, PI - 0.15, 6, Color(Sketch.CREAM, 0.85), 1.4, true)
	draw_circle(head + Vector2(0.3, 2.6), 0.9, Color(Sketch.CREAM, 0.6))
	# queue-volute qui retombe sur le côté de l'horloge
	var tail := PackedVector2Array()
	for k in 8:
		var u := float(k) / 7.0
		tail.append(c + Vector2(24.0 + 8.0 * sin(u * 2.6) + sin(_t * 0.9 + u * 3.0) * 1.2 * u, -2.0 + 26.0 * u))
	draw_polyline(tail, body, 4.2, true)
	draw_polyline(tail, Color(rim, 0.35), 1.0, true)
	# Zzz qui montent et s'effacent
	for k in 3:
		var phase := fposmod(_t * 0.35 + k * 0.33, 1.0)
		var zp := c + Vector2(-28.0 + phase * 14.0 + k * 4.0, -16.0 - phase * 18.0)
		draw_string(Ui.hand, zp, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + k * 3, Color(Sketch.INK, 0.75 * sin(phase * PI)))


func _draw_glow() -> void:
	# la lampe respire très lentement ; les étoiles de la fenêtre scintillent doucement
	var k: float = 0.5 + 0.5 * sin(_t * 0.45)
	draw_circle(Vector2(440.0, 86.0), 34.0, Color(0.98, 0.94, 0.78, 0.018 + 0.020 * k))
	draw_circle(Vector2(440.0, 86.0), 20.0, Color(0.98, 0.94, 0.78, 0.030 + 0.030 * k))
	var stars: Array[Vector2] = [Vector2(150, 192), Vector2(180, 208), Vector2(135, 236), Vector2(88, 252), Vector2(184, 244)]
	for i in stars.size():
		var a: float = 0.5 + 0.5 * sin(_t * 0.7 + i * 1.9)
		var sz: float = 3.0 + 2.0 * a
		var sc := Color(Sketch.CREAM, 0.15 + 0.5 * a)
		draw_line(stars[i] + Vector2(-sz, 0.0), stars[i] + Vector2(sz, 0.0), sc, 1.2, true)
		draw_line(stars[i] + Vector2(0.0, -sz), stars[i] + Vector2(0.0, sz), sc, 1.2, true)


func _draw_dust() -> void:
	for i in DUST_COUNT:
		var n1: float = Sketch.noise(17.0, i) + 0.5
		var n2: float = Sketch.noise(23.0, i) + 0.5
		var n3: float = Sketch.noise(29.0, i) + 0.5
		var speed: float = 2.5 + n3 * 4.0
		var y: float = 90.0 + fposmod(n2 * 330.0 - _t * speed, 330.0)
		var x: float = 300.0 + n1 * 280.0 + sin(_t * (0.10 + 0.08 * n3) + n2 * TAU) * 26.0
		var edge: float = clampf(minf(y - 90.0, 420.0 - y) / 40.0, 0.0, 1.0)
		var tw: float = 0.5 + 0.5 * sin(_t * (0.6 + n1) + n3 * TAU)
		var a: float = (0.15 + 0.25 * tw) * edge
		draw_circle(Vector2(x, y), 1.0 + n3 * 1.1, Color(Sketch.GOLD.lightened(0.35), a))


func _draw_seconds() -> void:
	var sec: int = int(Time.get_time_dict_from_system()["second"])
	var ang: float = deg_to_rad(sec * 6.0)
	var dir := Vector2(sin(ang), -cos(ang))
	draw_line(CLOCK_C - dir * 6.0, CLOCK_C + dir * 33.0, Color(Sketch.STAMP, 0.7), 1.4, true)
	draw_circle(CLOCK_C, 2.0, Color(Sketch.STAMP, 0.8))


func _draw_neon() -> void:
	# une fois par minute, le néon éteint a un faible sursaut de lumière
	var m: float = fposmod(_t, 60.0)
	if m > 30.0 and m < 30.7:
		var k: float = (m - 30.0) / 0.7
		var a: float = 0.35 * maxf(0.0, sin(k * PI * 3.0)) * sin(k * PI)
		draw_rect(Rect2(NEON.position + Vector2(3, 2), NEON.size - Vector2(6, 4)), Color(Sketch.CREAM, a))


func _draw_flyer() -> void:
	var u: float = _fly_t / 34.0
	var x: float = -40.0 + u * 960.0
	var y: float = _fly_y + sin(_fly_t * 0.7) * 26.0
	var edge: float = clampf(minf(u, 1.0 - u) / 0.06, 0.0, 1.0)
	var p := Vector2(x, y)
	if _fly_kind == 0:
		var flap: float = 0.35 + 0.65 * absf(sin(_fly_t * 4.0))
		var wing := Color(Sketch.INK_SOFT, 0.55 * edge)
		for sgn in [-1.0, 1.0]:
			var pts := PackedVector2Array([
				p, p + Vector2(sgn * 12.0 * flap, -8.0), p + Vector2(sgn * 15.0 * flap, 2.0), p + Vector2(sgn * 8.0 * flap, 7.0)])
			draw_colored_polygon(pts, wing)
		draw_line(p + Vector2(0, -5), p + Vector2(0, 7), Color(Sketch.INK, 0.6 * edge), 2.0, true)
	else:
		var ang: float = _fly_t * 0.6
		var pts2 := PackedVector2Array()
		for q in [Vector2(-9, -6), Vector2(9, -7), Vector2(10, 6), Vector2(-8, 7)]:
			pts2.append(p + (q as Vector2).rotated(ang))
		draw_colored_polygon(pts2, Color(Sketch.CREAM, 0.8 * edge))
		var loop := pts2.duplicate()
		loop.append(pts2[0])
		draw_polyline(loop, Color(Sketch.INK_SOFT, 0.6 * edge), 1.3, true)
		draw_line(p + Vector2(-5, -2).rotated(ang), p + Vector2(5, -3).rotated(ang), Color(Sketch.INK_SOFT, 0.4 * edge), 1.0, true)
