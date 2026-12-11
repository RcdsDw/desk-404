class_name RepairRecoudre
extends RepairGesture
## Recoudre (tissu), « suivre la déchirure » (choisi par l'utilisateur le 11 déc. 2026) : une déchirure irrégulière en
## travers de l'objet. Elle serpente, ses lèvres ne sont pas parallèles et elles s'effilochent (une déchirure par objet,
## graine fixe). On pose l'aiguille au bout de la couture et on suit la déchirure d'un trait, le long de sa courbe : les
## points se cousent tout seuls derrière l'aiguille et la déchirure se referme à mesure, comme une fermeture éclair.
## Chaque n-ième de la longueur est une étape. Un clic au bout de la couture en coud une demi-étape ; au clavier, Entrée
## coud jusqu'au repère suivant.

const GAP := 7.5           # demi-ouverture de la déchirure, là où elle est la plus large
const THREAD := Color("#c8875a")            # fil ocre-brique, celui de la bobine
const EYE := Vector2(42.8, -42.8)           # le chas de l'aiguille, depuis sa pointe (px à l'écran)
const PATH_STEP := 4.0     # un point de la déchirure tous les 4 px
const NEAR := 26.0         # l'aiguille doit rester à moins de ça de la déchirure
const AHEAD := 0.14        # elle ne saute pas plus loin que ça devant la couture (fraction de la longueur)
const STITCH_PX := 11.0    # un point tous les 11 px
const CLICK_PART := 0.5    # un clic au bout de la couture coud une demi-étape

var _path := PackedVector2Array()    # la ligne de la déchirure, d'un bout à l'autre
var _nrm := PackedVector2Array()     # sa normale en chaque point
var _lip := PackedFloat32Array()     # largeur propre de chaque lèvre : deux valeurs par point (dessus, dessous)
var _fray: Array = []                # fibres qui dépassent : [n° du point, côté ±1, angle, longueur, boucle]
var _front := 0.0                    # jusqu'où la couture est faite, de 0 à 1 le long de la déchirure
var _ticks := 0                      # points déjà entendus


## La déchirure : elle traverse l'objet en serpentant (deux ondes lentes tirées par objet, plus de petites dents).
func _layout() -> void:
	var c := Vector2(side, side) * 0.5
	var dir := Vector2.from_angle(rng.randf_range(-0.35, 0.35))
	# on cherche jusqu'où va l'objet de part et d'autre du centre
	var ext := [50.0, 50.0]
	for s in 2:
		var d := dir * (1.0 if s == 1 else -1.0)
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
	var nr := dir.orthogonal()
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
		_path.append(c + dir * x + nr * y)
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


## Main, clavier, stagiaire, reprise : la couture va jusqu'où les étapes faites la mènent.
func _progressed(_live: bool) -> void:
	var s := 0.0
	for i in n:
		s += prog[i]
	_front = maxf(_front, s / float(n))
	if done >= n:
		_front = 1.0


## Le bout de la couture : c'est de là qu'on repart.
func front_pos() -> Vector2:
	return _path[_idx(_front)]


## La cible de l'étape en cours est le bout de la couture ; celle d'une étape suivante, son repère sur la déchirure.
func _target(i: int) -> Vector2:
	if i == next_target():
		return front_pos()
	return _path[_idx(float(i) / float(n))]


## Le trajet de la souris pour faire l'étape i, dans la vue (tests et films).
func path_for(i: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var u0 := maxf(_front, float(i) / float(n))
	for k in 9:
		out.append(position + _path[_idx(lerpf(u0, float(i + 1) / float(n) + 0.02, float(k) / 8.0))])
	return out


func _in_order() -> bool:
	return true


## Ouverture au point j de la ligne : 1 béant devant l'aiguille … 0 refermé derrière elle (sur 5 % de la longueur).
func _open_at(j: int) -> float:
	return clampf((float(j) / float(_path.size() - 1) - _front) / 0.05, 0.0, 1.0)


## Coud jusqu'à la fraction u de la déchirure, étape par étape.
func _sew_to(u: float) -> void:
	var guard := 0
	while u > _front + 0.0005 and guard <= n:
		guard += 1
		var i := next_target()
		if i < 0:
			break
		var to := minf(u, float(i + 1) / float(n))
		add(i, (to - _front) * float(n))
		_front = maxf(_front, to)
	var made := int(_front * float(_path.size() - 1) * PATH_STEP / STITCH_PX)
	if made > _ticks and not is_complete():
		_ticks = made
		Audio.sfx_pitch("pick", float(made % 6))   # chaque point cousu : un petit « tic »
	redraw()


func _on_press(p: Vector2) -> void:
	if next_target() >= 0 and p.distance_to(front_pos()) <= NEAR:
		_sew_to(minf(1.0, _front + CLICK_PART / float(n)))


## En glissant : l'aiguille coud jusqu'au point de la déchirure le plus proche d'elle, un peu devant la couture seulement.
func _on_drag(_a: Vector2, b: Vector2) -> void:
	if next_target() < 0:
		return
	var j0 := _idx(_front)
	var j1 := _idx(_front + AHEAD)
	var best := -1
	var bd := NEAR
	for j in range(j0, j1 + 1):
		var d := b.distance_to(_path[j])
		if d <= bd:
			bd = d
			best = j
	if best > j0:
		_sew_to(float(best) / float(_path.size() - 1))


func _over(p: Vector2) -> bool:
	return next_target() >= 0 and p.distance_to(front_pos()) <= NEAR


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
	var px := float(_path.size() - 1) * PATH_STEP
	# les points cousus : de petites barres de fil en travers de la couture, penchées comme un surjet
	var k := 0
	while float(k) * STITCH_PX <= _front * px - 3.0:
		var j := _idx(float(k) * STITCH_PX / px)
		var tng := _nrm[j].orthogonal()
		var a := _path[j] - _nrm[j] * 5.5 - tng * 2.4
		var b := _path[j] + _nrm[j] * 5.5 + tng * 2.4
		c.draw_line(a, b, Color(Sketch.INK, 0.6), 4.4, true)
		c.draw_line(a, b, THREAD, 2.6, true)
		k += 1
	c.draw_circle(_path[0], 3.0, THREAD.darkened(0.2))   # le nœud de départ
	if not is_complete():
		var fp := front_pos()
		if sel < 0 and not _press:
			_next_ring(c, fp, 9.5)
		_needle(c, fp, fp + Vector2(-6.0, 8.0))
	if sel >= 0:
		_focus_ring(c, _target(sel), 12.0)
	for i in n:
		_spark(c, i, _path[_idx(float(i + 1) / float(n))])
