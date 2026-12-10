class_name RepairRemonter
extends RepairGesture
## Remonter (mécanisme) : une clé papillon de laiton plantée dans l'objet. On la tourne en glissant en rond autour d'elle
## (un tour = une étape), elle suit la main et cliquette huit fois par tour ; un clic dessus lui fait faire un quart de
## tour. Autour d'elle, un cadran en n arcs se remplit ; les rouages suivent, puis tournent seuls une fois remontés
## (immobiles en mouvements réduits).

const GRAB_R := 84.0     # on peut saisir la clé jusque-là
const CLICK_TURN := 0.25
const DIAL_R := 52.0
const NOTCH := 0.125     # un cran tous les huitièmes de tour

var _key := Vector2.ZERO
var _g0 := Vector2.ZERO  # grand rouage
var _g1 := Vector2.ZERO  # petit rouage, en prise
var _ang := 0.0          # angle de la souris autour de la clé
var _spin := 0.0         # angle de la clé : elle suit la main
var _winding := false
var _notch_acc := 0.0


func _layout() -> void:
	var c := Vector2(side, side) * 0.5
	_key = c + Vector2(56.0, 46.0)
	_g0 = Vector2(50.0, side - 52.0)
	_g1 = _g0 + Vector2.from_angle(-0.8) * 44.0


func _target(_i: int) -> Vector2:
	return _key


## Tours faits jusqu'ici (toutes étapes confondues).
func _wound() -> float:
	var s := 0.0
	for i in n:
		s += prog[i]
	return s


func _turn(amount: float) -> void:
	if next_target() < 0:
		return
	add(next_target(), amount)
	_notch_acc += amount
	if _notch_acc >= NOTCH:
		_notch_acc = fmod(_notch_acc, NOTCH)
		if not is_complete():
			Audio.sfx_pitch("click", -5.0 + 9.0 * _wound() / float(n))   # le ressort se tend : le cran monte


func _on_press(p: Vector2) -> void:
	_winding = p.distance_to(_key) <= GRAB_R
	_ang = (p - _key).angle()
	if p.distance_to(_key) <= 30.0:
		_spin += TAU * CLICK_TURN
		_turn(CLICK_TURN)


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
		_spin += d
		_turn(absf(d) / TAU)


func _progressed(live: bool) -> void:
	if not live or not _press:
		_spin = _wound() * TAU   # clavier, stagiaire, reprise : la clé a tourné d'autant


func _over(p: Vector2) -> bool:
	return p.distance_to(_key) <= GRAB_R


func _paint(c: CanvasItem) -> void:
	var w := _wound()
	var run := (t * 1.1) if is_complete() else 0.0
	var rot := w * TAU * 0.4 + run
	# les rouages, en prise : le petit tourne à l'envers, une fois et demie plus vite (12 dents contre 8)
	_sprite(c, "rouage_petit", _g1 + Vector2(2.0, 4.0), -rot * 1.5 + 0.2, 1.0, Color(0.29, 0.25, 0.35, 0.3))
	_sprite(c, "rouage", _g0 + Vector2(2.0, 4.0), rot, 1.0, Color(0.29, 0.25, 0.35, 0.3))
	_sprite(c, "rouage_petit", _g1, -rot * 1.5 + 0.2)
	_sprite(c, "rouage", _g0, rot)
	# le cadran : un arc par tour à faire, qui se remplit de laiton
	var gap := 0.09
	for i in n:
		var a0 := -PI * 0.5 + TAU * float(i) / float(n) + gap
		var a1 := -PI * 0.5 + TAU * float(i + 1) / float(n) - gap
		c.draw_arc(_key, DIAL_R, a0, a1, 20, Color(Sketch.INK, 0.3), 7.0, true)
		c.draw_arc(_key, DIAL_R, a0, a1, 20, Color(Sketch.CREAM, 0.85), 4.4, true)
		if prog[i] > 0.01:
			c.draw_arc(_key, DIAL_R, a0, lerpf(a0, a1, prog[i]), 20, Sketch.GOLD.darkened(0.08), 4.4, true)
	if not is_complete() and not _press and sel < 0:
		# une perle fait le tour du cadran : le geste à faire (immobile en mouvements réduits)
		var bead := _key + Vector2.from_angle(-PI * 0.5 + t * 2.4) * DIAL_R
		c.draw_circle(bead, 6.0, Color(Sketch.WHITE, 0.9))
		c.draw_circle(bead, 4.0, Sketch.ACCENT)
	_tool(c, "outil_cle", _key, _spin, 0.35 if _press else 0.8)
	if sel >= 0:
		_focus_ring(c, _key, DIAL_R + 10.0)
	for i in n:
		var am := -PI * 0.5 + TAU * (float(i) + 0.5) / float(n)
		_spark(c, i, _key + Vector2.from_angle(am) * DIAL_R)
