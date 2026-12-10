class_name RepairRecoudre
extends RepairGesture
## Recoudre (tissu) : une déchirure irrégulière en travers de l'objet. Elle serpente, ses lèvres ne sont pas parallèles et
## elles s'effilochent (une déchirure par objet, graine fixe). L'aiguille suit la souris, le fil la relie au dernier
## point ; on pique les trous l'un après l'autre (un clic sur chacun, ou d'un seul trait en glissant) et la déchirure se
## referme derrière le fil. PER points de couture par étape.

const PER := 2             # points de couture par étape
const HOLE_HIT := 24.0
const GAP := 7.5           # demi-ouverture de la déchirure, là où elle est la plus large
const CLOSE_DUR := 0.28    # elle se referme en un quart de seconde derrière chaque point
const NOT_YET := 1.0e9
const THREAD := Color("#c8875a")            # fil ocre-brique, celui de la bobine
const EYE := Vector2(42.8, -42.8)           # le chas de l'aiguille, depuis sa pointe (px à l'écran)
const PATH_STEP := 4.0     # un point de la déchirure tous les 4 px

var per := PER                       # points de couture par étape (les variantes en changent)
var _holes := PackedVector2Array()   # n × per + 1 trous ; le fil part du premier
var _st_at := PackedFloat32Array()   # instant où chaque point a été cousu (NOT_YET : pas encore)
var _dir := Vector2.RIGHT
var _path := PackedVector2Array()    # la ligne de la déchirure, d'un bout à l'autre
var _nrm := PackedVector2Array()     # sa normale en chaque point
var _lip := PackedFloat32Array()     # largeur propre de chaque lèvre : deux valeurs par point (dessus, dessous)
var _fray: Array = []                # fibres qui dépassent : [n° du point, côté ±1, angle, longueur, boucle]


func _layout() -> void:
	_build_path()
	var m := n * per + 1
	for k in m:
		var j := _idx(lerpf(0.07, 0.93, float(k) / float(m - 1)))
		var up := -1.0 if k % 2 == 0 else 1.0
		_holes.append(_path[j] + _nrm[j] * up * (13.0 + rng.randf_range(-2.0, 2.0)))
	_st_at.resize(m - 1)
	_st_at.fill(NOT_YET)


## La déchirure : elle traverse l'objet en serpentant (deux ondes lentes tirées par objet, plus de petites dents).
func _build_path() -> void:
	var c := Vector2(side, side) * 0.5
	_dir = Vector2.from_angle(rng.randf_range(-0.35, 0.35))
	# on cherche jusqu'où va l'objet de part et d'autre du centre
	var ext := [50.0, 50.0]
	for s in 2:
		var d := _dir * (1.0 if s == 1 else -1.0)
		var r := 20.0
		var miss := 0
		while r < 104.0 and miss < 2:
			r += 6.0
			if on_object(c + d * r):
				miss = 0
				ext[s] = maxf(float(ext[s]), r)
			else:
				miss += 1
	var x0 := -(float(ext[0]) - 5.0)
	var x1 := float(ext[1]) - 5.0
	var nr := _dir.orthogonal()
	var cnt := maxi(10, int((x1 - x0) / PATH_STEP))
	var ph1 := rng.randf() * TAU
	var ph2 := rng.randf() * TAU
	var len1 := rng.randf_range(95.0, 140.0)
	var len2 := rng.randf_range(32.0, 50.0)
	var amp1 := rng.randf_range(7.0, 11.0)
	var amp2 := rng.randf_range(2.5, 4.5)
	var tooth := 0.0
	for j in cnt + 1:
		var x := lerpf(x0, x1, float(j) / float(cnt))
		var edge := clampf(minf(x - x0, x1 - x) / 24.0, 0.0, 1.0)   # les deux pointes restent dans l'axe
		if j % 2 == 0:
			tooth = rng.randf_range(-2.4, 2.4)
		var y := (amp1 * sin(x / len1 * TAU + ph1) + amp2 * sin(x / len2 * TAU + ph2) + tooth + rng.randf_range(-0.7, 0.7)) * edge
		_path.append(c + _dir * x + nr * y)
		_lip.append(rng.randf_range(0.5, 1.3))
		_lip.append(rng.randf_range(0.5, 1.3))
	for j in _path.size():   # la normale se lit sur six pas : les petites dents ne font pas se croiser les lèvres
		_nrm.append((_path[mini(j + 3, _path.size() - 1)] - _path[maxi(j - 3, 0)]).normalized().orthogonal())
	for j in range(2, _path.size() - 2):
		for s in 2:
			if rng.randf() < 0.45:
				_fray.append([j, -1.0 if s == 0 else 1.0, rng.randf_range(-0.9, 0.9), rng.randf_range(4.0, 9.5), rng.randf_range(-0.9, 0.9)])


## Le point de la déchirure à la fraction u de sa longueur (0 = un bout, 1 = l'autre).
func _idx(u: float) -> int:
	return clampi(roundi(u * float(_path.size() - 1)), 0, _path.size() - 1)


## Points de couture faits, toutes étapes confondues.
func stitch_count() -> int:
	var s := 0
	for i in n:
		s += roundi(prog[i] * float(per))
	return s


func _progressed(live: bool) -> void:
	var cnt := stitch_count()
	for k in _st_at.size():
		if k < cnt and _st_at[k] >= NOT_YET:
			_st_at[k] = _now if live else -100.0


## La cible de l'étape en cours est le prochain trou à piquer.
func _target(i: int) -> Vector2:
	if i == next_target():
		return _holes[mini(stitch_count() + 1, _holes.size() - 1)]
	return _holes[mini((i + 1) * per, _holes.size() - 1)]


func _in_order() -> bool:
	return true


func _next_hole() -> Vector2:
	return _holes[mini(stitch_count() + 1, _holes.size() - 1)]


func _stitch() -> void:
	var i := next_target()
	if i < 0:
		return
	add(i, 1.0 / float(per))
	if i == next_target():
		Audio.sfx_pitch("pick", float(stitch_count()))   # le point du milieu : un petit « tic », la note vient à l'étape


func _on_press(p: Vector2) -> void:
	if next_target() >= 0 and p.distance_to(_next_hole()) <= HOLE_HIT:
		_stitch()


## En glissant : chaque trou suivant traversé est cousu, l'un après l'autre (même d'un geste rapide).
func _on_drag(a: Vector2, b: Vector2) -> void:
	if next_target() < 0:
		return
	var h := _next_hole()
	if Geometry2D.get_closest_point_to_segment(h, a, b).distance_to(h) <= HOLE_HIT * 0.7:
		_stitch()


func _over(p: Vector2) -> bool:
	return next_target() >= 0 and p.distance_to(_next_hole()) <= HOLE_HIT


## Ouverture du tronçon k de la déchirure : 1 béant … 0 refermé (d'un coup en mouvements réduits).
func _open(k: int) -> float:
	if k < 0 or k >= _st_at.size():
		return 0.0
	var cl := clampf((_now - _st_at[k]) / CLOSE_DUR, 0.0, 1.0)
	if Access.reduced_motion:
		cl = 1.0 if _now >= _st_at[k] else 0.0
	return 1.0 - cl * cl * (3.0 - 2.0 * cl)


## Ouverture au point j de la ligne : fondue entre les deux tronçons voisins, pour que la fermeture glisse.
func _open_at(j: int) -> float:
	var m1 := _st_at.size()
	if m1 <= 0:
		return 0.0
	var v := float(j) / float(_path.size() - 1) * float(m1) - 0.5
	var k0 := int(floorf(v))
	var f := v - float(k0)
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_open(clampi(k0, 0, m1 - 1)), _open(clampi(k0 + 1, 0, m1 - 1)), f)


## La déchirure : un trou sombre aux lèvres irrégulières, des fibres claires qui dépassent, les deux bouts en pointe.
## Là où elle est refermée, il reste une fine ligne qui serpente.
func _paint_marks(c: CanvasItem) -> void:
	var m := _path.size()
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	var w := PackedFloat32Array()
	for j in m:
		var tip := clampf(float(mini(j, m - 1 - j)) * PATH_STEP / 18.0, 0.0, 1.0)
		var o := GAP * _open_at(j) * sqrt(tip)
		w.append(o)
		up.append(_path[j] - _nrm[j] * o * _lip[j * 2])
		dn.append(_path[j] + _nrm[j] * o * _lip[j * 2 + 1])
	var dark := Color(Sketch.SHADOW.darkened(0.25), 0.9)
	var cols := PackedColorArray([dark, dark, dark])
	var uvs := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	for j in m - 1:
		if w[j] < 0.4 and w[j + 1] < 0.4:
			c.draw_line(_path[j], _path[j + 1], Color(Sketch.SHADOW, 0.42), 1.6, true)   # refermé : il reste la couture
			continue
		# deux triangles plutôt qu'un quadrilatère : en pointe, deux coins se touchent, et rien n'est à trianguler
		c.draw_primitive(PackedVector2Array([up[j], up[j + 1], dn[j + 1]]), cols, uvs)
		c.draw_primitive(PackedVector2Array([up[j], dn[j + 1], dn[j]]), cols, uvs)
		# les lèvres du tissu : un bord clair d'un côté, un bord sombre de l'autre
		c.draw_line(up[j], up[j + 1], Color(Sketch.WHITE, 0.75), 1.6, true)
		c.draw_line(dn[j], dn[j + 1], Color(Sketch.INK, 0.5), 1.4, true)
	# les fibres : elles partent d'une lèvre, penchent, se recourbent, et rentrent avec la déchirure qui se referme
	for fr: Array in _fray:
		var j := int(fr[0])
		if w[j] < 1.2:
			continue
		var sd := float(fr[1])
		var base := up[j] if sd < 0.0 else dn[j]
		var d := (_nrm[j] * -sd).rotated(float(fr[2]))
		var ln := float(fr[3]) * w[j] / GAP
		var mid := base + d * ln * 0.55
		var tip2 := mid + d.rotated(float(fr[4])) * ln * 0.45
		c.draw_polyline(PackedVector2Array([base, mid, tip2]), Color(Sketch.CREAM, 0.8), 1.2, true)
		if j % 3 == 0:   # une fibre sur trois se couche aussi sur le tissu, dehors
			c.draw_line(base, base - d * ln * 0.6, Color(Sketch.SHADOW, 0.38), 1.1, true)


## Un brin de fil de a à b, qui pend de `sag` px : cerne d'encre, fil, petit reflet.
func _thread(c: CanvasItem, a: Vector2, b: Vector2, sag: float) -> void:
	var pts := PackedVector2Array()
	var ctrl := a.lerp(b, 0.5) + Vector2(0.0, sag)
	for s in 9:
		var u := float(s) / 8.0
		pts.append(a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u))
	c.draw_polyline(pts, Color(Sketch.INK, 0.6), 4.6, true)
	c.draw_polyline(pts, THREAD, 2.8, true)
	var hi := PackedVector2Array()
	for q in pts:
		hi.append(q + Vector2(-0.5, -0.8))
	c.draw_polyline(hi, Color(Sketch.WHITE, 0.4), 1.0, true)


## L'aiguille : sous la souris, ou piquée près de `rest` quand la souris est ailleurs ; le fil la relie à `last`.
func _needle(c: CanvasItem, last: Vector2, rest: Vector2) -> void:
	var tip := mouse if mouse_in else rest
	var rot := -0.14 if _press else 0.0
	var eye := tip + EYE.rotated(rot)
	_thread(c, last, eye, 12.0 if mouse_in else 6.0)
	_tool(c, "outil_aiguille", tip, rot, 0.4 if _press else 1.0)


func _paint(c: CanvasItem) -> void:
	var cnt := stitch_count()
	var m := _holes.size()
	# les trous qui restent à piquer
	for k in range(cnt + 1, m):
		c.draw_circle(_holes[k], 4.4, Color(Sketch.CREAM, 0.95))
		c.draw_circle(_holes[k], 2.6, Color(Sketch.INK, 0.85))
	# les points cousus : le fil se tend en se posant
	for k in mini(cnt, m - 1):
		_thread(c, _holes[k], _holes[k + 1], 7.0 * _open(k))
		c.draw_circle(_holes[k + 1], 2.2, Color(Sketch.INK, 0.55))
	c.draw_circle(_holes[0], 3.0, THREAD.darkened(0.2))   # le nœud de départ
	if not is_complete():
		var last := _holes[mini(cnt, m - 1)]
		if sel < 0:
			_next_ring(c, _next_hole(), 8.5)
		_needle(c, last, last + Vector2(-6.0, 8.0))
	if sel >= 0:
		_focus_ring(c, _target(sel), 12.0)
	for i in n:
		_spark(c, i, _holes[mini((i + 1) * per, m - 1)])
