class_name RepairDefroisserPresse
extends RepairDefroisser
## Défroisser, prototype « la presse » (RepairData.proto = "presse") : un gros dictionnaire suit la souris. On le pose
## sur les plis et on appuie : il s'enfonce, et au bout d'une demi-seconde les plis qu'il couvre sont à plat. On le
## soulève, le papier est lisse dessous. Au clavier, Entrée presse le pli choisi.

const HOLD := 0.55                    # temps d'appui pour aplatir un pli
const HALF := Vector2(66.0, 50.0)     # demi-emprise du livre sur le papier
const BOOK_SHIFT := Vector2(6.0, 8.0) # le centre de la couverture, par rapport à la souris

var _sink := 0.0   # 0 livre levé … 1 livre enfoncé


## Le pli i est-il sous le livre posé en p ?
func _covered(i: int, p: Vector2) -> bool:
	var d := (_target(i) - (p + BOOK_SHIFT)).abs()
	return d.x <= HALF.x and d.y <= HALF.y


## Le trajet de la souris pour presser le pli i, dans la vue (tests et films) : on s'y pose et on tient.
func path_for(i: int) -> PackedVector2Array:
	return PackedVector2Array([position + _target(i) - BOOK_SHIFT])


func _on_press(_p: Vector2) -> void:
	pass   # tout se fait en tenant appuyé (tick)


func _on_drag(_a: Vector2, _b: Vector2) -> void:
	pass


func _over(p: Vector2) -> bool:
	for i in n:
		if prog[i] < 1.0 and _covered(i, p):
			return true
	return false


func tick(delta: float) -> void:
	super.tick(delta)
	var want := 1.0 if _press and not is_complete() else 0.0
	if not is_equal_approx(_sink, want):
		_sink = want if Access.reduced_motion else move_toward(_sink, want, delta / 0.12)
		redraw()
	if _press and not is_complete():
		for i in n:
			if prog[i] < 1.0 and _covered(i, mouse):
				var before := done
				add(i, delta / HOLD)
				if done > before:
					Audio.sfx("paper")
					puff("vapeur", _target(i) + Vector2(0.0, -30.0), Vector2(rng.randf_range(-12.0, 12.0), -26.0), 0.8, 0.8)


func _progressed(_live: bool) -> void:
	# le pli s'efface par ses deux bouts à mesure qu'on presse (et d'un coup au clavier, pour le stagiaire, à la reprise)
	for i in n:
		var gone := clampi(int(prog[i] * float(CELLS) * 0.5 + 0.001), 0, CELLS >> 1)
		var bits := 0
		for k in gone:
			bits |= 1 << k
			bits |= 1 << (CELLS - 1 - k)
		if prog[i] >= 1.0:
			bits = (1 << CELLS) - 1
		_cells[i] = bits


func _paint(c: CanvasItem) -> void:
	for i in n:
		_spark(c, i, _target(i))
	if sel >= 0:
		_focus_ring(c, _target(sel), 18.0)
	if is_complete():
		return
	# le dictionnaire : sous la souris, ou rangé au coin ; posé, il s'enfonce un peu et son ombre se resserre
	var at := (mouse if mouse_in else Vector2(side - 60.0, side - 46.0)) + BOOK_SHIFT
	var sc := 1.0 - 0.035 * _sink
	_sprite(c, "dictionnaire", at + Vector2(4.0, 9.0) * (1.0 - 0.8 * _sink), 0.0, sc, Color(0.29, 0.25, 0.35, 0.3))
	_sprite(c, "dictionnaire", at, 0.0, sc)
