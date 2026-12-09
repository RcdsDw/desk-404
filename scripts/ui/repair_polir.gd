class_name RepairPolir
extends RepairGesture
## Polir (métal) : des taches ternes sur l'objet. On frotte en petits cercles (le chiffon suit la souris) : la tache
## pâlit puis le métal brille. Un clic frotte un peu ; au clavier, Entrée fait briller la tache choisie.

const RUB_NEED := 700.0   # px frottés sur une tache pour qu'elle brille (4 à 5 petits cercles)
const CLICK_RUB := 0.2

var _spots := PackedVector2Array()
var _radii := PackedFloat32Array()
var _blobs: Array = []   # par tache : [Vector3(dx, dy, r)] petites flaques qui forment la tache


func _layout() -> void:
	var c := Vector2(side, side) * 0.5
	var start := rng.randf() * TAU
	for i in n:
		var a := start + TAU * float(i) / float(n) + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(36.0, 70.0)
		_spots.append(c + Vector2.from_angle(a) * d)
		_radii.append(rng.randf_range(21.0, 27.0))
		var blobs: Array = []
		for k in 5:
			var r := _radii[i] * rng.randf_range(0.4, 0.62)
			var off := Vector2.from_angle(rng.randf() * TAU) * (_radii[i] - r) * rng.randf_range(0.2, 0.9)
			blobs.append(Vector3(off.x, off.y, r))
		_blobs.append(blobs)


func _target(i: int) -> Vector2:
	return _spots[i]


func _hit(p: Vector2) -> int:
	for i in n:
		if prog[i] < 1.0 and p.distance_to(_spots[i]) <= _radii[i] + 6.0:
			return i
	return -1


func _on_press(p: Vector2) -> void:
	add(_hit(p), CLICK_RUB)


func _on_drag(a: Vector2, b: Vector2) -> void:
	add(_hit(b), a.distance_to(b) / RUB_NEED)


func _over(p: Vector2) -> bool:
	return _hit(p) >= 0


func _paint(c: CanvasItem) -> void:
	for i in n:
		var left := 1.0 - prog[i]
		if left > 0.0:
			# la tache ternie : des flaques grises qui se chevauchent, plus pâles à mesure qu'on frotte
			for b in _blobs[i]:
				var v: Vector3 = b
				c.draw_circle(_spots[i] + Vector2(v.x, v.y), v.z, Color(Sketch.SHADOW, 0.22 * left))
				c.draw_circle(_spots[i] + Vector2(v.x, v.y), v.z * 0.7, Color(Sketch.STONE.darkened(0.3), 0.42 * left))
		else:
			# le métal brille : un reflet en biais, qui reste
			var p := _spots[i]
			c.draw_line(p + Vector2(-7.0, 5.0), p + Vector2(5.0, -7.0), Color(Sketch.WHITE, 0.75), 3.0, true)
			c.draw_line(p + Vector2(4.0, 6.0), p + Vector2(9.0, 1.0), Color(Sketch.WHITE, 0.55), 2.0, true)
		_spark(c, i, _spots[i])
	if sel >= 0:
		_focus_ring(c, _spots[sel], _radii[sel] + 6.0)
	# le chiffon sous la main pendant qu'on frotte
	if _press:
		var at := _last
		c.draw_circle(at + Vector2(2.0, 3.0), 13.0, Color(Sketch.SHADOW, 0.18))
		c.draw_circle(at, 12.0, Sketch.CREAM)
		c.draw_arc(at, 12.0, 0.0, TAU, 24, Color(Sketch.INK_SOFT, 0.9), 1.6, true)
		c.draw_arc(at + Vector2(-2.0, -1.0), 6.0, 0.4, 2.6, 10, Color(Sketch.INK_SOFT, 0.6), 1.2, true)
