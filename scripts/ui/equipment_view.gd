class_name EquipmentView
extends Control
## L'équipement du guichet : moteur du tapis, entraînement automatique, cornet acoustique, bras de saisie. Acheté en EE.

const ROW_TOP := 74.0
const ROW_H := 88.0
const ROW_GAP := 8.0

var _hover: int = -1


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if is_visible_in_tree():
		Sketch.redraw_tick(self, delta)


func _row_rect(i: int) -> Rect2:
	return Rect2(0.0, ROW_TOP + i * (ROW_H + ROW_GAP), size.x, ROW_H)


func _buy_rect(i: int) -> Rect2:
	var r := _row_rect(i)
	return Rect2(r.end.x - 190.0, r.position.y + 20.0, 176.0, 48.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = -1
		for i in EquipmentData.ITEMS.size():
			if _buy_rect(i).has_point(event.position):
				_hover = i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in EquipmentData.ITEMS.size():
			if _buy_rect(i).has_point(event.position):
				var id: String = EquipmentData.ITEMS[i]["id"]
				Audio.sfx("buy" if Game.buy_equip(id) else "error")


func _draw() -> void:
	var ink := Sketch.INK
	Sketch.title(self, "Équipement du guichet", Vector2(0.0, 26.0), 22, ink)
	Sketch.text(self, "Éclats d'Éther : %s" % Game.ee.format(), Vector2(0.0, 58.0), 22, Sketch.ACCENT)
	for i in EquipmentData.ITEMS.size():
		var e: Dictionary = EquipmentData.ITEMS[i]
		var id: String = e["id"]
		var r := _row_rect(i)
		var lvl := Game.equip_level(id)
		var maxed := lvl >= int(e["max_level"])
		Sketch.rrect(self, r.grow(-2.0), 10.0, Sketch.CREAM, ink, 2.2, 220.0 + i, false)
		Sketch.text(self, String(e["name"]), Vector2(16.0, r.position.y + 30.0), 22, ink)
		var ly := r.position.y + 52.0
		for ln: String in Typewriter.wrap(Ui.body, String(e["desc"]), 16, 520.0):
			Sketch.text(self, ln, Vector2(16.0, ly), 16, Sketch.INK_SOFT)
			ly += 17.0
		Sketch.text(self, "Niveau %d / %d" % [lvl, int(e["max_level"])], Vector2(r.end.x - 360.0, r.position.y + 50.0), 18, ink, HORIZONTAL_ALIGNMENT_RIGHT, 150.0)
		var b := _buy_rect(i)
		var can := Game.can_buy_equip(id)
		var fill := Sketch.SAGE.lerp(Sketch.CREAM, 0.35) if can else Sketch.PAPER_DARK
		if can and _hover == i:
			fill = fill.lightened(0.15)
		Sketch.rrect(self, b, 10.0, fill, ink, 2.4, 230.0 + i, false)
		var txt := "Au maximum" if maxed else "%s EE" % Game.equip_cost(id).format()
		Sketch.text(self, txt, Vector2(b.position.x, b.position.y + 31.0), 20, ink if (can or maxed) else Sketch.STAMP, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
