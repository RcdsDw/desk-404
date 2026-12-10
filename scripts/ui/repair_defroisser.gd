class_name RepairDefroisser
extends RepairGesture
## Défroisser (papier) : des plis marquent l'objet. Le petit fer suit la souris ; on appuie et on le passe sur un pli,
## dans le sens qu'on veut : le pli disparaît là où le fer est passé, une bouffée de vapeur s'échappe. Un clic sur un
## pli en lisse un bout ; au clavier, Entrée lisse le pli choisi.

const NEAR := 30.0
const LEN := 78.0
const CELLS := 12          # chaque pli est découpé en 12 tronçons : lissé = tous passés au fer
const FULL := 0.9          # il suffit d'en lisser 90 %
const PRESS_HALF := 0.17   # un clic lisse un tiers du pli (la largeur de la semelle)

var _a := PackedVector2Array()
var _b := PackedVector2Array()
var _cells := PackedInt32Array()   # par pli : un bit par tronçon lissé
var _kinks: Array = []             # par pli : petits décalages qui cassent la ligne
var _steam := 0.0


func _layout() -> void:
	var mids := PackedVector2Array()
	for i in n:
		var mid := pick_on_object(mids, 14.0, 54.0)
		mids.append(mid)
		var d := Vector2.from_angle(rng.randf() * PI)
		_a.append(mid - d * LEN * 0.5)
		_b.append(mid + d * LEN * 0.5)
		_cells.append(0)
		var ks := PackedFloat32Array()
		for k in CELLS + 1:
			ks.append(rng.randf_range(-3.5, 3.5))
		_kinks.append(ks)


func _target(i: int) -> Vector2:
	return _a[i].lerp(_b[i], 0.5)


## Les deux bouts du pli i, dans la vue (pour les tests et les films).
func crease_a(i: int) -> Vector2:
	return position + _a[i]


func crease_b(i: int) -> Vector2:
	return position + _b[i]


func _param(i: int, p: Vector2) -> float:
	var ab := _b[i] - _a[i]
	return (p - _a[i]).dot(ab) / ab.length_squared()


func _dist(i: int, p: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, _a[i], _b[i]))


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


func _count(bits: int) -> int:
	var cnt := 0
	for k in CELLS:
		if bits & (1 << k):
			cnt += 1
	return cnt


## Le fer est passé sur le pli i, de s0 à s1 (0 = un bout, 1 = l'autre).
func _cover(i: int, s0: float, s1: float) -> void:
	var k0 := clampi(int(floorf(s0 * CELLS)), 0, CELLS - 1)
	var k1 := clampi(int(floorf(s1 * CELLS)), 0, CELLS - 1)
	var bits := _cells[i]
	for k in range(k0, k1 + 1):
		bits |= 1 << k
	if bits == _cells[i]:
		return
	_cells[i] = bits
	var want := minf(1.0, float(_count(bits)) / float(CELLS) / FULL)
	if want >= 0.999:
		Audio.sfx("paper")
	add(i, want - prog[i])


func _on_press(p: Vector2) -> void:
	var i := _hit(p)
	if i >= 0:
		var s := _param(i, p)
		_cover(i, s - PRESS_HALF, s + PRESS_HALF)


func _on_drag(a: Vector2, b: Vector2) -> void:
	_steam += a.distance_to(b)
	if _steam > 52.0:
		_steam = 0.0
		puff("vapeur", b + Vector2(-8.0, -26.0), Vector2(rng.randf_range(-10.0, 10.0), -30.0), 0.9, 0.85)
	var i := _hit(b)
	if i < 0:
		return
	var sb := _param(i, b)
	var sa := _param(i, a) if _dist(i, a) <= NEAR * 1.6 else sb
	_cover(i, minf(sa, sb) - 0.07, maxf(sa, sb) + 0.07)


func _progressed(_live: bool) -> void:
	for i in n:
		if prog[i] >= 1.0:
			_cells[i] = (1 << CELLS) - 1   # clavier, stagiaire, reprise : tout le pli est lissé


func _over(p: Vector2) -> bool:
	return _hit(p) >= 0


func _pt(i: int, k: int) -> Vector2:
	var ks: PackedFloat32Array = _kinks[i]
	return _a[i].lerp(_b[i], float(k) / float(CELLS)) + (_b[i] - _a[i]).normalized().orthogonal() * ks[k]


func _paint_marks(c: CanvasItem) -> void:
	for i in n:
		if prog[i] >= 1.0:
			continue
		var nrm := (_b[i] - _a[i]).normalized().orthogonal()
		for k in CELLS:
			if _cells[i] & (1 << k):
				continue   # le fer est passé là
			var p0 := _pt(i, k)
			var p1 := _pt(i, k + 1)
			# le pli : son ombre d'un côté, l'arête claire de l'autre
			c.draw_colored_polygon(PackedVector2Array([p0, p1, p1 + nrm * 9.0, p0 + nrm * 9.0]), Color(Sketch.SHADOW, 0.16))
			c.draw_line(p0, p1, Color(Sketch.SHADOW, 0.62), 2.2, true)
			c.draw_line(p0 - nrm * 2.2, p1 - nrm * 2.2, Color(Sketch.WHITE, 0.9), 1.8, true)
			if k % 4 == 1:   # une petite ride part du pli
				var side_k := 1.0 if k % 8 == 1 else -1.0
				c.draw_line(p0, p0 + (nrm * side_k).rotated(0.5) * 13.0, Color(Sketch.SHADOW, 0.4), 1.4, true)


func _paint(c: CanvasItem) -> void:
	for i in n:
		_spark(c, i, _target(i))
	if sel >= 0:
		_focus_ring(c, _target(sel), 18.0)
	if is_complete():
		return
	# le fer : sous la souris (il se pose quand on appuie), ou rangé au coin quand la souris est ailleurs
	var at := mouse if mouse_in else Vector2(side - 34.0, side - 30.0)
	_tool(c, "outil_fer", at, 0.0, 0.25 if _press else 1.0)
