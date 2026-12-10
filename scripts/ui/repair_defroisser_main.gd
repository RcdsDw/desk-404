class_name RepairDefroisserMain
extends RepairGesture
## Défroisser, prototype « chasser les plis à la main » (RepairData.proto = "main") : chaque pli est une petite bosse
## du papier. On pose la main dessus, on appuie et on la fait glisser : la bosse part avec la main. Poussée hors du
## papier, elle disparaît. Un clic sur une bosse la pousse d'un cran vers le bord le plus proche ; au clavier, Entrée
## chasse la bosse choisie.

const HAND_R := 34.0      # la paume emporte une bosse à moins de ça
const NUDGE := 30.0       # un clic pousse la bosse de 30 px vers le bord

var _pos := PackedVector2Array()    # où est chaque bosse
var _ang := PackedFloat32Array()    # son orientation
var _exit := PackedVector2Array()   # la direction du bord le plus proche
var _held := -1                     # la bosse que la main emporte


func _layout() -> void:
	for i in n:
		var p := pick_on_object(_pos, 16.0, 56.0)
		_pos.append(p)
		_ang.append(rng.randf() * PI)
		# le bord le plus proche : on regarde dans seize directions jusqu'où va le papier
		var best := Vector2.RIGHT
		var best_r := 1.0e9
		for k in 16:
			var d := Vector2.from_angle(TAU * float(k) / 16.0)
			var r := 6.0
			while r < 200.0 and on_object(p + d * r):
				r += 6.0
			if r < best_r:
				best_r = r
				best = d
		_exit.append(best)


func _target(i: int) -> Vector2:
	return _pos[i]


## Le trajet de la souris pour chasser la bosse i, dans la vue (tests et films).
func path_for(i: int) -> PackedVector2Array:
	var p := _pos[i]
	var r := 0.0
	while r < 220.0 and on_object(p + _exit[i] * r):
		r += 6.0
	return PackedVector2Array([position + p, position + p + _exit[i] * (r + 16.0)])


func _hit(p: Vector2) -> int:
	var best := -1
	var bd := HAND_R
	for i in n:
		if prog[i] < 1.0 and p.distance_to(_pos[i]) <= bd:
			bd = p.distance_to(_pos[i])
			best = i
	return best


## La bosse i a bougé : sortie du papier, elle est chassée.
func _moved(i: int) -> void:
	_gain = true   # une bosse déplacée, même pas encore sortie, n'est pas un faux pas
	if not on_object(_pos[i]):
		_held = -1
		Audio.sfx("paper")
		puff("eclat", _pos[i], Vector2.ZERO, 0.5, 0.7)
		add(i, 1.0)
	redraw()


func _on_press(p: Vector2) -> void:
	_held = _hit(p)
	if _held >= 0:
		_pos[_held] += _exit[_held] * NUDGE
		_moved(_held)


func _on_drag(a: Vector2, b: Vector2) -> void:
	if _held < 0 or prog[_held] >= 1.0:
		_held = _hit(b)
	if _held >= 0:
		_pos[_held] += b - a
		_moved(_held)


func _over(p: Vector2) -> bool:
	return _hit(p) >= 0


func _paint_marks(c: CanvasItem) -> void:
	for i in n:
		if prog[i] >= 1.0:
			continue
		# la bosse : une arête claire, son ombre, deux petites rides
		_quad(c, "pli_bosse", _pos[i], _ang[i], 1.35, Color.WHITE)
		var d := Vector2.from_angle(_ang[i])
		var nr := d.orthogonal()
		c.draw_line(_pos[i] - d * 22.0 + nr * 4.0, _pos[i] + d * 22.0 + nr * 4.0, Color(Sketch.SHADOW, 0.32), 2.0, true)
		c.draw_line(_pos[i] + d * 26.0, _pos[i] + d * 38.0 + nr * 5.0, Color(Sketch.SHADOW, 0.3), 1.3, true)
		c.draw_line(_pos[i] - d * 26.0, _pos[i] - d * 37.0 - nr * 4.0, Color(Sketch.SHADOW, 0.3), 1.3, true)


func _paint(c: CanvasItem) -> void:
	for i in n:
		_spark(c, i, _pos[i])
	if sel >= 0:
		_focus_ring(c, _target(sel), 20.0)
	if is_complete():
		return
	# la main : sous la souris (posée à plat quand on appuie), ou rangée au coin quand la souris est ailleurs
	var at := mouse if mouse_in else Vector2(side - 30.0, side - 26.0)
	_tool(c, "main_plate_nue", at, 0.0, 0.2 if _press else 1.0)
