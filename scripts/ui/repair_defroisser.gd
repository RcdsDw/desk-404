class_name RepairDefroisser
extends RepairGesture
## Défroisser (papier) : des plis partent du centre de l'objet. On les lisse en glissant du centre vers le bord, le long
## du pli : la partie lissée s'efface au passage de la main. Un clic sur un pli le lisse d'un tiers.

const R0 := 18.0     # le pli part d'ici (distance au centre)
const R1 := 88.0     # et s'arrête là, avant le bord de l'objet (l'objet tient dans ±95 px environ)
const NEAR := 26.0
const CLICK_SMOOTH := 0.34

var _dirs := PackedVector2Array()
var _kinks: Array = []   # par pli : petits décalages perpendiculaires, du centre au bord


func _layout() -> void:
	var start := rng.randf() * TAU
	for i in n:
		var a := start + TAU * float(i) / float(n) + rng.randf_range(-0.25, 0.25)
		_dirs.append(Vector2.from_angle(a))
		var ks: Array = []
		for k in 5:
			ks.append(rng.randf_range(-4.0, 4.0))
		_kinks.append(ks)


func _center() -> Vector2:
	return Vector2(side, side) * 0.5


func _target(i: int) -> Vector2:
	return _center() + _dirs[i] * (R0 + R1) * 0.5


## Début et bout du pli i, dans la vue (pour les tests).
func crease_a(i: int) -> Vector2:
	return position + _center() + _dirs[i] * R0


func crease_b(i: int) -> Vector2:
	return position + _center() + _dirs[i] * R1


func _dist(i: int, p: Vector2) -> float:
	var a := _center() + _dirs[i] * R0
	var b := _center() + _dirs[i] * R1
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


func _hit(p: Vector2) -> int:
	var best := -1
	var bd := NEAR
	for i in n:
		if prog[i] < 1.0:
			var d := _dist(i, p)
			if d <= bd:
				bd = d
				best = i
	return best


func _on_press(p: Vector2) -> void:
	add(_hit(p), CLICK_SMOOTH)


## Seul compte ce qui va du centre vers le bord, le long du pli.
func _on_drag(a: Vector2, b: Vector2) -> void:
	var i := _hit(b)
	if i < 0:
		return
	var along := (b - a).dot(_dirs[i])
	if along > 0.0:
		add(i, along / (R1 - R0) * 1.1)


func _over(p: Vector2) -> bool:
	return _hit(p) >= 0


func _crease_pt(i: int, r: float) -> Vector2:
	var ks: Array = _kinks[i]
	var f := clampf((r - R0) / (R1 - R0), 0.0, 1.0) * float(ks.size() - 1)
	var k0 := int(floorf(f))
	var k1 := mini(k0 + 1, ks.size() - 1)
	var off := lerpf(float(ks[k0]), float(ks[k1]), f - float(k0))
	return _center() + _dirs[i] * r + _dirs[i].orthogonal() * off


func _paint(c: CanvasItem) -> void:
	for i in n:
		# la partie pas encore lissée : du point atteint jusqu'au bord
		var r_from := R0 + (R1 - R0) * prog[i]
		if prog[i] < 1.0:
			var pts := PackedVector2Array()
			var steps := 10
			for s in steps + 1:
				pts.append(_crease_pt(i, lerpf(r_from, R1, float(s) / float(steps))))
			var nrm := _dirs[i].orthogonal()
			# ombre du pli d'un côté, arête claire de l'autre
			var shade := PackedVector2Array(pts)
			for s in range(pts.size() - 1, -1, -1):
				shade.append(pts[s] + nrm * 7.0)
			c.draw_colored_polygon(shade, Color(Sketch.SHADOW, 0.12))
			c.draw_polyline(pts, Color(Sketch.SHADOW, 0.6), 2.0, true)
			var lit := PackedVector2Array()
			for q in pts:
				lit.append(q - nrm * 1.8)
			c.draw_polyline(lit, Color(Sketch.WHITE, 0.8), 1.6, true)
			if i == next_target() and sel < 0:
				_next_ring(c, _crease_pt(i, r_from), 7.0)
		_spark(c, i, _crease_pt(i, R1 - 8.0))
	if sel >= 0:
		_focus_ring(c, _target(sel), 16.0)
