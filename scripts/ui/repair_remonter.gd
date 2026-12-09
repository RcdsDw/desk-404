class_name RepairRemonter
extends RepairGesture
## Remonter (mécanisme) : une clé de remontage au coin de l'objet. On la tourne en glissant en rond autour d'elle (un
## tour = une étape) ; un clic sur la clé lui fait faire un quart de tour. Les rouages suivent la clé, prennent la
## couleur du laiton à mesure qu'on remonte, puis tournent tout seuls une fois remontés (immobiles en mouvements réduits).

const GRAB_R := 80.0     # on peut saisir la clé jusque-là
const CLICK_TURN := 0.25
const ORBIT_R := 46.0

var _key := Vector2.ZERO
var _gears: Array = []   # [Vector3(x, y, rayon)]
var _ang := 0.0          # angle de la souris autour de la clé
var _winding := false


func _layout() -> void:
	_key = Vector2(side - 44.0, side - 44.0)
	var g0 := Vector2(46.0, side - 46.0)
	_gears = [Vector3(g0.x, g0.y, 22.0), Vector3(g0.x + 31.0, g0.y - 25.0, 14.0)]


func _target(_i: int) -> Vector2:
	return _key


## Tours faits jusqu'ici (toutes étapes confondues).
func _wound() -> float:
	var s := 0.0
	for i in n:
		s += prog[i]
	return s


func _on_press(p: Vector2) -> void:
	_winding = p.distance_to(_key) <= GRAB_R
	_ang = (p - _key).angle()
	if p.distance_to(_key) <= 26.0:
		add(next_target(), CLICK_TURN)


func _on_drag(_a: Vector2, b: Vector2) -> void:
	if not _winding:
		return
	var v := b - _key
	if v.length() < 12.0:
		return
	var a1 := v.angle()
	var d := wrapf(a1 - _ang, -PI, PI)
	_ang = a1
	if absf(d) < 1.2:
		add(next_target(), absf(d) / TAU)


func _over(p: Vector2) -> bool:
	return p.distance_to(_key) <= GRAB_R


func _gear(c: CanvasItem, at: Vector2, r: float, rot: float, col: Color) -> void:
	var teeth := int(r * 0.5) + 4
	var pts := PackedVector2Array()
	for k in teeth * 4:
		var a := rot + TAU * float(k) / float(teeth * 4)
		var rr := r + (4.0 if (k % 4) < 2 else 0.0)
		pts.append(at + Vector2.from_angle(a) * rr)
	c.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	c.draw_polyline(pts, Color(Sketch.INK, 0.85), 1.6, true)
	c.draw_circle(at, r * 0.32, Color(Sketch.INK, 0.25))
	c.draw_circle(at, 2.4, Color(Sketch.INK, 0.8))


func _paint(c: CanvasItem) -> void:
	var w := _wound()
	var k := w / float(n)
	var run := (t * 0.9) if is_complete() else 0.0
	var rot := w * TAU * 0.5 + run
	var metal := Sketch.STONE.lerp(Sketch.GOLD, k)
	var g0: Vector3 = _gears[0]
	var g1: Vector3 = _gears[1]
	_gear(c, Vector2(g0.x, g0.y), g0.z, rot, metal)
	_gear(c, Vector2(g1.x, g1.y), g1.z, -rot * g0.z / g1.z + 0.3, metal.lightened(0.1))
	# l'orbite de la main tant qu'il reste à remonter
	if not is_complete():
		var pulse := 0.5 + 0.5 * sin(t * 2.4)
		var segs := 18
		for s in segs:
			if s % 2 == 0:
				var a0 := TAU * float(s) / float(segs) + w * TAU
				c.draw_arc(_key, ORBIT_R, a0, a0 + TAU / float(segs), 4, Color(Sketch.ACCENT, 0.3 + 0.2 * pulse), 2.0, true)
	# la clé : tige vers l'objet, puis l'anneau à deux ailes qui tourne avec le remontage
	var ka := w * TAU
	var tow := (Vector2(side, side) * 0.5 - _key).normalized()
	c.draw_line(_key, _key + tow * 22.0, Color(Sketch.INK, 0.8), 6.0, true)
	c.draw_line(_key, _key + tow * 22.0, Sketch.GOLD.darkened(0.1), 3.6, true)
	var ax := Vector2.from_angle(ka)
	for side_k in [-1.0, 1.0]:
		var lobe: Vector2 = _key + ax * 15.0 * side_k
		c.draw_circle(lobe, 12.0, Color(Sketch.INK, 0.85))
		c.draw_circle(lobe, 10.2, Sketch.GOLD)
		c.draw_circle(lobe, 4.0, Color(Sketch.WOOD_DARK, 0.9))
	c.draw_circle(_key, 7.0, Color(Sketch.INK, 0.85))
	c.draw_circle(_key, 5.4, Sketch.GOLD.lightened(0.2))
	if sel >= 0:
		_focus_ring(c, _key, 34.0)
	for i in n:
		_spark(c, i, Vector2(g0.x, g0.y) + Vector2(0.0, -g0.z - 10.0))
