class_name RepairPolir
extends RepairGesture
## Polir (métal) : l'objet est terni, avec des taches plus sombres. Le chiffon suit la souris ; on frotte une tache en
## petits cercles : elle pâlit sous le chiffon, puis le métal brille. À chaque tache partie, tout l'objet s'éclaircit.
## Un clic frotte un peu ; au clavier, Entrée fait briller la tache choisie.

const RUB_NEED := 420.0   # px frottés sur une tache pour qu'elle brille (2 à 3 petits cercles)
const CLICK_RUB := 0.2
const VEIL := 0.34        # ternissure de tout l'objet au départ

var _spots := PackedVector2Array()
var _radii := PackedFloat32Array()
var _rots := PackedFloat32Array()
var _rub := 0.0           # chemin frotté : fait onduler le chiffon (le mouvement vient de la main, pas d'une horloge)


func _layout() -> void:
	for i in n:
		_spots.append(pick_on_object(_spots, 16.0, 60.0))
		_radii.append(rng.randf_range(30.0, 35.0))
		_rots.append(rng.randf() * TAU)


func _target(i: int) -> Vector2:
	return _spots[i]


func _hit(p: Vector2) -> int:
	var best := -1
	var bd := 1.0e9
	for i in n:
		var d := p.distance_to(_spots[i])
		if prog[i] < 1.0 and d <= _radii[i] + 4.0 and d < bd:
			bd = d
			best = i
	return best


func _on_press(p: Vector2) -> void:
	add(_hit(p), CLICK_RUB)


func _on_drag(a: Vector2, b: Vector2) -> void:
	_rub += a.distance_to(b)
	add(_hit(b), a.distance_to(b) / RUB_NEED)


func _over(p: Vector2) -> bool:
	return _hit(p) >= 0


func _paint_dull(c: CanvasItem) -> void:
	var left := 0.0
	for i in n:
		left += 1.0 - prog[i]
	var veil := VEIL * left / float(n)
	if veil > 0.01:
		c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(side, 0.0), Vector2(side, side), Vector2(0.0, side)]), Color(0.62, 0.62, 0.58, veil))
	for i in n:
		if prog[i] < 1.0:
			_quad(c, "tache_1" if i % 2 == 0 else "tache_2", _spots[i], _rots[i], _radii[i] / 27.0, Color(1, 1, 1, pow(1.0 - prog[i], 0.7)))


func _paint_marks(c: CanvasItem) -> void:
	# le métal brille là où l'on a frotté : un reflet en biais, qui reste
	for i in n:
		if prog[i] >= 1.0:
			var p := _spots[i]
			c.draw_line(p + Vector2(-10.0, 7.0), p + Vector2(7.0, -10.0), Color(Sketch.WHITE, 0.8), 3.4, true)
			c.draw_line(p + Vector2(3.0, 9.0), p + Vector2(11.0, 1.0), Color(Sketch.WHITE, 0.55), 2.0, true)


func _paint(c: CanvasItem) -> void:
	for i in n:
		_spark(c, i, _spots[i])
	if sel >= 0:
		_focus_ring(c, _spots[sel], _radii[sel] + 4.0)
	if is_complete():
		return
	# le chiffon : sous la souris (il ondule quand on frotte), ou posé au coin quand la souris est ailleurs
	var at := mouse if mouse_in else Vector2(side - 30.0, side - 26.0)
	var rot := sin(_rub * 0.07) * 0.2 if _press else 0.0
	_tool(c, "outil_chiffon", at, rot, 0.35 if _press else 1.0)
