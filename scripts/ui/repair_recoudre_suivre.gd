class_name RepairRecoudreSuivre
extends RepairRecoudre
## Recoudre, prototype « suivre la déchirure » (RepairData.proto = "suivre") : on pose l'aiguille au bout de la
## déchirure et on la suit d'un trait, le long de sa courbe. Les points se cousent tout seuls derrière l'aiguille et la
## déchirure se referme à mesure, comme une fermeture éclair. Chaque quart de la longueur est une étape. Un clic au bout
## de la couture en fait un petit bout ; au clavier, Entrée coud jusqu'au repère suivant.

const NEAR := 26.0        # l'aiguille doit rester à moins de ça de la déchirure
const AHEAD := 0.14       # elle ne saute pas plus loin que ça devant la couture (fraction de la longueur)
const STITCH_PX := 11.0   # un point tous les 11 px
const CLICK_PART := 0.5   # un clic au bout de la couture coud une demi-étape

var _front := 0.0   # jusqu'où la couture est faite, de 0 à 1 le long de la déchirure
var _ticks := 0     # points déjà entendus


func _layout() -> void:
	_build_path()
	_holes.append(_path[0])   # le nœud de départ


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


func _on_drag(_a: Vector2, b: Vector2) -> void:
	if next_target() < 0:
		return
	# le point de la déchirure le plus proche de l'aiguille, un peu devant la couture seulement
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


func _paint(c: CanvasItem) -> void:
	var m := _path.size()
	var px := float(m - 1) * PATH_STEP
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
