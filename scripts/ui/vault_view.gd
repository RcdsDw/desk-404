class_name VaultView
extends Control
## Le coffre du Directeur. Il ne s'ouvre qu'une fois les 15 dossiers restaurés.

signal request_ending(mode: String)

const BTN_A := Rect2(266.0, 438.0, 300.0, 54.0)
const BTN_B := Rect2(266.0, 504.0, 300.0, 54.0)

var _hover: String = ""
var _t: float = 0.0
var _redraw_acc: float = 0.0
var _kb: int = -1   # index dans `_buttons()` sous le clavier (-1 : anneau caché)


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_redraw_acc += delta
	if _redraw_acc >= 0.25 or Game.can_open_vault():   # la molette ne tourne que coffre prêt ; sinon 4 Hz suffisent
		_redraw_acc = 0.0
		Sketch.redraw_tick(self, delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = ""


func _buttons() -> Array:
	var out: Array = []
	if not Game.can_open_vault():
		return out
	if Game.ending == "":
		out.append(["Ouvrir le coffre", "scenes", BTN_A])
	else:
		out.append(["Relire la révélation", "scenes", BTN_A])
		if Game.ending == "door":
			out.append(["Changer d'avis", "choice", BTN_B])
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var btns := _buttons()
		var rects: Array = []
		for b: Array in btns:
			rects.append(b[2])
		var res := Ui.kb_nav(event, rects, _kb)
		if res.y == Ui.KB_IGNORED:
			return
		accept_event()
		_kb = res.x
		if res.y >= 0 and res.y < btns.size():
			Audio.sfx("click")
			request_ending.emit(btns[res.y][1])
		queue_redraw()
	elif event is InputEventMouseMotion:
		_hover = ""
		for b: Array in _buttons():
			if (b[2] as Rect2).has_point(event.position):
				_hover = b[1]
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_kb = -1
		for b: Array in _buttons():
			if (b[2] as Rect2).has_point(event.position):
				Audio.sfx("click")
				request_ending.emit(b[1])


func _draw() -> void:
	var ink := Sketch.INK
	var ready := Game.can_open_vault()
	var n := Game.dossiers_done.size()
	var total := DossiersData.DOSSIERS.size()

	# le coffre
	var door := Rect2(266.0, 20.0, 300.0, 290.0)
	Sketch.rrect(self, door, 16.0, Sketch.STONE, ink, 3.5, 150.0)
	Sketch.rrect(self, door.grow(-18.0), 10.0, Sketch.STONE.lightened(0.08), ink, 2.0, 151.0)
	var c := door.get_center() + Vector2(0.0, -10.0)
	Sketch.circle(self, c, 70.0, Sketch.STONE.darkened(0.1), ink, 3.0, 152.0)
	var spin := _t * 0.5 if ready else 0.0
	for i in 12:
		var a := TAU * i / 12.0 + spin
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * 52.0, c + d * 62.0, ink, 2.5, true)
	draw_arc(c, 38.0, spin, spin + TAU * 0.8, 24, ink, 2.5, true)
	Sketch.circle(self, c, 12.0, Sketch.GOLD if ready else Sketch.STONE.darkened(0.25), ink, 2.5, 153.0)
	Sketch.rrect(self, Rect2(door.end.x - 54.0, door.position.y + 120.0, 30.0, 70.0), 8.0, Sketch.WOOD_DARK, ink, 2.5, 154.0)
	if not ready:
		Sketch.stamp(self, "SCELLÉ", Vector2(c.x, door.end.y - 26.0), 22, Access.stamp_col, -0.06)

	# état
	var msg := ""
	if Game.levels[Game.F_DIRECTION] < 1:
		msg = "Le coffre est au Bureau de la Direction. Achète l'étage : on n'y monte pas sans rendez-vous."
	elif not ready:
		msg = "Sur le coffre, une étiquette : « Ne s'ouvre qu'après le dernier dossier. Inutile de frapper. »"
	elif Game.ending == "":
		msg = "Les quinze dossiers sont restaurés. Dans le coffre, quelque chose a fait clic. Puis : « Ah, enfin. »"
	elif Game.ending == "door":
		msg = "Tu as pris la porte. Si tu changes d'avis, le coffre accepte les décisions en retard. C'est la maison qui veut ça."
	else:
		msg = "Tu es le Directeur. La lumière du guichet est allumée. Le mot de Félicie est dans ta poche."
	var y := 346.0
	for ln: String in Typewriter.wrap(Ui.body, msg, 20, 700.0):
		Sketch.text(self, ln, Vector2(66.0, y), 20, Access.ink_col)
		y += 26.0

	# progression des dossiers : une pastille par dossier
	var px := 266.0
	for i in total:
		var done := i < n
		Sketch.circle(self, Vector2(px + i * 20.0, 400.0), 7.0, Sketch.GOLD if done else Sketch.CLEAR, ink if done else Sketch.INK_SOFT, 1.8, 160.0 + i)
	Sketch.text(self, "%d / %d" % [n, total], Vector2(266.0 + total * 20.0 + 4.0, 406.0), 18, Access.soft_col)

	var drawn := _buttons()
	for k in drawn.size():
		var b: Array = drawn[k]
		var r: Rect2 = b[2]
		if k == _kb and has_focus():
			Ui.focus_ring(self, r, 12.0, 171.0)
		var fill := Sketch.CREAM.lerp(Sketch.WHITE, 0.6) if _hover == b[1] else Sketch.CREAM   # survol : s'éclaircit (comme PaperBox)
		Sketch.rrect(self, r, 12.0, Access.paper(fill), ink, Access.line_w(2.8), 170.0)
		Sketch.title(self, String(b[0]), Vector2(r.position.x, r.position.y + 34.0), 17, Access.ink_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
