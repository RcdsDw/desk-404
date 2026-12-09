class_name RepairRecoudre
extends RepairGesture
## Recoudre (tissu) : une déchirure en travers de l'objet, des trous de part et d'autre. Chaque point de couture relie
## le trou cousu au suivant : un clic sur le trou qui respire, ou on glisse le long. Fil doré, posé dans l'ordre.

const HOLE_HIT := 26.0

var _holes := PackedVector2Array()   # n + 1 trous ; le trou 0 est déjà piqué (le fil part de là)
var _tear := PackedVector2Array()    # la déchirure, en zigzag


func _layout() -> void:
	var c := Vector2(side, side) * 0.5
	var tilt := rng.randf_range(-0.3, 0.3)
	var x0 := 52.0
	var x1 := side - 52.0
	var step := (x1 - x0) / float(n)
	for k in n + 1:
		var y := (-15.0 if k % 2 == 0 else 15.0) + rng.randf_range(-3.0, 3.0)
		_holes.append(c + Vector2(x0 + step * k - c.x, y).rotated(tilt))
	var segs := n * 3
	for k in segs + 1:
		var x := x0 - 10.0 + (x1 - x0 + 20.0) * float(k) / float(segs)
		var y := rng.randf_range(-5.0, 5.0) if k % 2 == 0 else rng.randf_range(-2.0, 2.0)
		_tear.append(c + Vector2(x - c.x, y).rotated(tilt))


func _target(i: int) -> Vector2:
	return _holes[i + 1]


func _in_order() -> bool:
	return true


func _on_press(p: Vector2) -> void:
	var i := next_target()
	if i >= 0 and p.distance_to(_holes[i + 1]) <= HOLE_HIT:
		add(i, 1.0)


## En glissant : chaque trou suivant effleuré est cousu, l'un après l'autre.
func _on_drag(_a: Vector2, b: Vector2) -> void:
	var i := next_target()
	if i >= 0 and b.distance_to(_holes[i + 1]) <= HOLE_HIT * 0.8:
		add(i, 1.0)


func _over(p: Vector2) -> bool:
	var i := next_target()
	return i >= 0 and p.distance_to(_holes[i + 1]) <= HOLE_HIT


func _paint(c: CanvasItem) -> void:
	# la déchirure : un tronçon s'efface dès que le point qui le couvre est cousu
	var per := float(_tear.size() - 1) / float(n)
	for k in _tear.size() - 1:
		var stitch := clampi(int(float(k) / per), 0, n - 1)
		var a := 0.25 if prog[stitch] >= 1.0 else 0.8
		c.draw_line(_tear[k] + Vector2(0.0, 2.0), _tear[k + 1] + Vector2(0.0, 2.0), Color(Sketch.WHITE, a * 0.8), 2.4, true)
		c.draw_line(_tear[k], _tear[k + 1], Color(Sketch.SHADOW, a), 3.2, true)
	# les trous
	for k in _holes.size():
		c.draw_circle(_holes[k], 4.8, Color(Sketch.CREAM, 0.95))
		c.draw_circle(_holes[k], 3.0, Color(Sketch.INK, 0.8))
	# le fil cousu : cerne d'encre puis fil doré
	for i in n:
		if prog[i] < 1.0:
			break
		c.draw_line(_holes[i], _holes[i + 1], Color(Sketch.INK, 0.6), 5.6, true)
		c.draw_line(_holes[i], _holes[i + 1], Sketch.GOLD.lightened(0.15), 3.4, true)
	var nx := next_target()
	if nx >= 0:
		var from := _holes[nx]
		var to := _holes[nx + 1]
		# l'aiguille attend au dernier trou, pointée vers le suivant
		var d := (to - from).normalized()
		var tip := from + d * 16.0
		var tail := from - d * 10.0
		c.draw_line(tail, tip, Color(Sketch.INK, 0.6), 4.0, true)
		c.draw_line(tail, tip, Sketch.STONE.lightened(0.35), 2.2, true)
		c.draw_circle(tail, 1.4, Color(Sketch.INK, 0.8))
		_next_ring(c, to, 9.0)
	if sel >= 0:
		_focus_ring(c, _holes[sel + 1], 12.0)
	for i in n:
		_spark(c, i, _holes[i + 1])
