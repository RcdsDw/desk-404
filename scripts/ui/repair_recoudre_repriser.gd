class_name RepairRecoudreRepriser
extends RepairRecoudre
## Recoudre, prototype « repriser » (RepairData.proto = "repriser") : un trou aux bords effilochés, qu'on referme en
## tissant un petit carré de fil. Le fil est noué d'un côté du trou ; on amène l'aiguille au repère d'en face (un clic,
## ou en glissant) et une bande de fils se tend en travers. Une bande dans un sens, la suivante dans l'autre : les fils
## passent dessus-dessous. Une bande par étape.

const HOLE_R := 24.0       # rayon du trou
const REACH := 10.0        # les repères sont à 10 px du bord du trou
const THREADS := 6         # fils dans chaque sens, une fois la reprise finie
const PITCH := 6.0         # écart entre deux fils

var _c := Vector2.ZERO
var _ax := Vector2.RIGHT
var _ay := Vector2.DOWN
var _rim := PackedVector2Array()     # le bord du trou
var _from := PackedVector2Array()    # d'où part la bande de chaque étape
var _to := PackedVector2Array()      # où elle arrive
var _band: Array = []                # par étape : [0 = en long ou 1 = en travers, premier fil, nombre de fils]
var _tuft: Array = []                # fibres du bord : [point du bord, angle, longueur]


func _layout() -> void:
	per = 1
	_c = pick_on_object(PackedVector2Array(), HOLE_R + REACH + 4.0, 10.0)
	var rot := rng.randf_range(-0.3, 0.3)
	_ax = Vector2.from_angle(rot)
	_ay = _ax.orthogonal()
	for k in 16:
		var a := TAU * float(k) / 16.0
		_rim.append(_c + Vector2.from_angle(a) * HOLE_R * rng.randf_range(0.74, 1.08))
		if rng.randf() < 0.8:
			_tuft.append([k, a + PI + rng.randf_range(-0.7, 0.7), rng.randf_range(5.0, 10.0)])
	# les bandes alternent : en long, en travers, en long… chacune prend sa part des fils de son sens
	var n_long := (n + 1) >> 1
	var n_cross := n - n_long
	var made := PackedInt32Array([0, 0])
	for i in n:
		var way := i % 2 if n_cross > 0 else 0
		if made[way] >= (n_long if way == 0 else n_cross):
			way = 1 - way
		var total: int = n_long if way == 0 else n_cross
		var first := int(float(made[way] * THREADS) / float(total))
		var count := int(float((made[way] + 1) * THREADS) / float(total)) - first
		_band.append([way, first, count])
		var mid := (float(first) + float(count - 1) * 0.5 - float(THREADS - 1) * 0.5) * PITCH
		var along := _ax if way == 0 else _ay
		var across := _ay if way == 0 else _ax
		var flip := 1.0 if made[way] % 2 == 0 else -1.0   # le fil repart du côté où il vient d'arriver
		_from.append(_c + across * mid - along * (HOLE_R + REACH) * flip)
		_to.append(_c + across * mid + along * (HOLE_R + REACH) * flip)
		made[way] += 1
	_holes.append(_from[0])
	_st_at.resize(n)
	_st_at.fill(NOT_YET)


func _target(i: int) -> Vector2:
	return _to[clampi(i, 0, n - 1)]


func _next_hole() -> Vector2:
	return _to[clampi(next_target(), 0, n - 1)]


func _stitch() -> void:
	add(next_target(), 1.0)


## Le trajet de la souris pour faire l'étape i, dans la vue (tests et films).
func path_for(i: int) -> PackedVector2Array:
	return PackedVector2Array([position + _from[i], position + _to[i]])


## Les bouts du fil n° k d'une bande (0 = en long, 1 = en travers).
func _wire(way: int, k: int, flat: float) -> PackedVector2Array:
	var off := (float(k) - float(THREADS - 1) * 0.5) * PITCH
	var along := _ax if way == 0 else _ay
	var across := _ay if way == 0 else _ax
	var half := (HOLE_R + REACH - 3.0) * flat
	return PackedVector2Array([_c + across * off - along * half, _c + across * off + along * half])


func _paint_marks(c: CanvasItem) -> void:
	# le trou : sombre, au bord irrégulier, avec des fibres claires qui rentrent dedans
	c.draw_colored_polygon(_rim, Color(Sketch.SHADOW.darkened(0.25), 0.9))
	var loop := _rim.duplicate()
	loop.append(_rim[0])
	c.draw_polyline(loop, Color(Sketch.INK, 0.45), 1.4, true)
	for tf: Array in _tuft:
		var base := _rim[int(tf[0])]
		var d := Vector2.from_angle(float(tf[1]))
		c.draw_polyline(PackedVector2Array([base, base + d * float(tf[2]) * 0.6, base + d.rotated(0.6) * float(tf[2])]), Color(Sketch.CREAM, 0.8), 1.2, true)
	# les bandes déjà tissées : chaque fil se tend en un quart de seconde (d'un coup en mouvements réduits)
	var laid: Array = [[], []]   # fils posés dans chaque sens
	for i in n:
		if prog[i] < 1.0:
			continue
		var flat := 1.0 - 0.25 * _open(i)
		for k in range(int(_band[i][1]), int(_band[i][1]) + int(_band[i][2])):
			var w := _wire(int(_band[i][0]), k, flat)
			c.draw_line(w[0], w[1], Color(Sketch.INK, 0.55), 4.0, true)
			c.draw_line(w[0], w[1], THREAD, 2.4, true)
			(laid[int(_band[i][0])] as Array).append(k)
	# dessus-dessous : un croisement sur deux, le fil en long repasse par-dessus le fil en travers
	for ka: int in laid[0]:
		for kb: int in laid[1]:
			if (ka + kb) % 2 == 0:
				var x := _c + _ay * (float(ka) - float(THREADS - 1) * 0.5) * PITCH + _ax * (float(kb) - float(THREADS - 1) * 0.5) * PITCH
				c.draw_line(x - _ax * 3.6, x + _ax * 3.6, Color(Sketch.INK, 0.55), 4.0, true)
				c.draw_line(x - _ax * 3.2, x + _ax * 3.2, THREAD.lightened(0.08), 2.4, true)


func _paint(c: CanvasItem) -> void:
	var i := next_target()
	if i >= 0:
		c.draw_circle(_from[i], 3.0, THREAD.darkened(0.2))   # le fil est noué là
		c.draw_circle(_to[i], 4.4, Color(Sketch.CREAM, 0.95))
		c.draw_circle(_to[i], 2.6, Color(Sketch.INK, 0.85))
		if sel < 0:
			_next_ring(c, _to[i], 8.5)
		_needle(c, _from[i], _from[i] + Vector2(-6.0, 8.0))
	if sel >= 0:
		_focus_ring(c, _target(sel), 12.0)
	for k in n:
		_spark(c, k, _to[k])
