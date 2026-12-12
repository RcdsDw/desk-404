class_name AmbientFx
extends Control
## Ambiance vivante et discrète, à poser par-dessus le décor (position 0,0, zone gauche 880×720) :
## poussière dans le cône de la lampe du guichet (plus visible quand elle éclaire fort, le soir et la nuit) et, très
## rarement, un papillon de nuit ou une feuille de papier qui traverse la pièce.
## (L'horloge, le chat qui dort sur le guichet et la lampe sont des images du décor : voir Background.)

const DUST_COUNT := 25
const DUST_TOP := Vector2(446.0, 80.0)   # sous l'abat-jour de la lampe du guichet
const DUST_BOTTOM := 384.0               # le plateau du guichet

var _t: float = 0.0
var _rd: float = 0.0
var _next_event: float = 0.0
var _fly_on: bool = false
var _fly_t: float = 0.0
var _fly_kind: int = 0
var _fly_y: float = 200.0
# le hasard de chaque grain, tiré une fois pour toutes (le dessin par image ne fait plus que des sinus)
var _n1 := PackedFloat32Array()
var _n2 := PackedFloat32Array()
var _n3 := PackedFloat32Array()


func _init() -> void:
	size = Vector2(880.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in DUST_COUNT:
		_n1.append(Sketch.noise(17.0, i) + 0.5)
		_n2.append(Sketch.noise(23.0, i) + 0.5)
		_n3.append(Sketch.noise(29.0, i) + 0.5)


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
		# la nuit, le vrai papillon (Moth, à raccompagner) tourne autour de la lampe : le passage décoratif est alors la feuille
		_fly_kind = 1 if Game.is_night() else randi() % 2
		_fly_y = randf_range(130.0, 360.0)
	# PERF : redessinée à chaque image pour être fluide (à 15 Hz, les grains sautillaient) : 25 petits disques, le hasard
	# précalculé, ≈ 25 commandes ; voir perf_bench (AmbientFx) et docs/PERF.md. En rendu logiciel, la cadence de Sketch.
	_rd += delta
	if _rd >= Sketch.redraw_interval:
		_rd = 0.0
		queue_redraw()


func _draw() -> void:
	_draw_dust()
	if _fly_on:
		_draw_flyer()


## Poussière qui descend lentement dans le cône de lumière, de l'abat-jour au plateau du guichet.
func _draw_dust() -> void:
	var h: float = DUST_BOTTOM - DUST_TOP.y - 10.0
	var light: float = 0.3 + 0.7 * Background.lamp_on
	for i in DUST_COUNT:
		var n1: float = _n1[i]
		var n2: float = _n2[i]
		var n3: float = _n3[i]
		var speed: float = 2.5 + n3 * 4.0
		var y: float = DUST_TOP.y + 10.0 + fposmod(n2 * h - _t * speed, h)
		var spread: float = 24.0 + 130.0 * (y - DUST_TOP.y) / (DUST_BOTTOM - DUST_TOP.y)
		var x: float = DUST_TOP.x + (n1 - 0.5) * 2.0 * spread + sin(_t * (0.10 + 0.08 * n3) + n2 * TAU) * 12.0
		var edge: float = clampf(minf(y - DUST_TOP.y - 10.0, DUST_BOTTOM - y) / 40.0, 0.0, 1.0)
		var tw: float = 0.5 + 0.5 * sin(_t * (0.6 + n1) + n3 * TAU)
		var a: float = (0.15 + 0.25 * tw) * edge * light
		draw_circle(Vector2(x, y), 1.0 + n3 * 1.1, Color(Sketch.GOLD.lightened(0.35), a))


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
