class_name CosmicView
extends Control
## Les Cycles Cosmiques (une fois Directeur) : réincarner l'immeuble entier contre des Sceaux d'Éternité,
## puis les dépenser en règles permanentes.

const CYCLE_BTN := Rect2(500.0, 34.0, 332.0, 62.0)
const ROW_TOP := 140.0
const ROW_H := 60.0
const ROW_GAP := 4.0

var _hover: String = ""
var _armed: float = 0.0
var _flash: float = 0.0


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_armed = maxf(_armed - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	Sketch.redraw_tick(self, delta)


func _row_rect(i: int) -> Rect2:
	return Rect2(0.0, ROW_TOP + i * (ROW_H + ROW_GAP), size.x, ROW_H)


func _buy_rect(i: int) -> Rect2:
	var r := _row_rect(i)
	return Rect2(r.end.x - 150.0, r.position.y + 10.0, 138.0, 40.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = ""
		if CYCLE_BTN.has_point(event.position):
			_hover = "cycle"
		for i in RulesData.RULES.size():
			if _buy_rect(i).has_point(event.position):
				_hover = "rule_%d" % i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if CYCLE_BTN.has_point(event.position):
			_on_cycle()
			return
		for i in RulesData.RULES.size():
			if _buy_rect(i).has_point(event.position):
				var id: String = RulesData.RULES[i]["id"]
				Audio.sfx("buy" if Game.buy_rule(id) else "error")


func _on_cycle() -> void:
	if not Game.can_cosmic():
		Audio.sfx("error")
	elif _armed <= 0.0:
		_armed = 4.0
		Audio.sfx("click")
	else:
		_armed = 0.0
		var n := Game.cosmic()
		_flash = 3.0
		Audio.sfx("stamp")
		Audio.sfx("fusion")
		if n > 0:
			SaveManager.save_game()


func _draw() -> void:
	var ink := Sketch.INK
	Sketch.title(self, "Cycle cosmique", Vector2(0.0, 26.0), 22, ink)
	Sketch.text(self, "Sceaux d'Éternité : %d" % Game.se, Vector2(0.0, 62.0), 24, Access.accent_col)
	var gain := Game.cosmic_preview()
	Sketch.text(self, "Tampons de ce cycle : %d  ·  à gagner : +%d Sceau(x)" % [Game.tk_cycle, gain], Vector2(0.0, 92.0), 18, ink)
	var note := "Un cycle remet à zéro l'immeuble ET les Tampons Karmiques. Les règles ci-dessous restent."
	if gain < 1:
		note = "Il faut 20 Tampons Karmiques gagnés dans le cycle pour obtenir un premier Sceau."
	Sketch.text(self, note, Vector2(0.0, 118.0), 16, Access.soft_col)

	var can := Game.can_cosmic()
	var fill := Sketch.CREAM.lightened(0.2) if (_hover == "cycle" and can) else Sketch.CREAM
	if not can:
		fill = Sketch.PAPER_DARK
	Sketch.rrect(self, CYCLE_BTN, 12.0, fill, Color(ink, 1.0 if can else 0.4), 3.0, 180.0)
	var label := "Lancer le cycle" if _armed <= 0.0 else "Confirmer : tout recommencer ?"
	Sketch.title(self, label, Vector2(CYCLE_BTN.position.x, CYCLE_BTN.position.y + 38.0), 17, ink if can else Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, CYCLE_BTN.size.x)

	for i in RulesData.RULES.size():
		var rule: Dictionary = RulesData.RULES[i]
		var id: String = rule["id"]
		var r := _row_rect(i)
		var lvl := Game.rule_level(id)
		var maxed := lvl >= int(rule["max_level"])
		Sketch.rrect(self, r.grow(-2.0), 9.0, Sketch.CREAM, ink, 2.0, 190.0 + i)
		Sketch.text(self, String(rule["name"]), Vector2(14.0, r.position.y + 24.0), 20, ink)
		var ly := r.position.y + 42.0
		var lines := Typewriter.wrap(Ui.body, String(rule["desc"]), 14, 560.0)
		for k in mini(lines.size(), 2):
			Sketch.text(self, lines[k], Vector2(14.0, ly), 14, Access.soft_col)
			ly += 14.0
		Sketch.text(self, "%d / %d" % [lvl, int(rule["max_level"])], Vector2(r.end.x - 230.0, r.position.y + 36.0), 18, ink, HORIZONTAL_ALIGNMENT_RIGHT, 64.0)
		var b := _buy_rect(i)
		var can_buy := Game.can_buy_rule(id)
		var bfill := Sketch.SAGE.lerp(Sketch.CREAM, 0.35) if can_buy else Sketch.PAPER_DARK
		if can_buy and _hover == "rule_%d" % i:
			bfill = bfill.lightened(0.15)
		Sketch.rrect(self, b, 9.0, bfill, ink, 2.2, 200.0 + i)
		var txt := "Maximum" if maxed else "%d SE" % Game.rule_cost(id)
		Sketch.text(self, txt, Vector2(b.position.x, b.position.y + 27.0), 18, ink if (can_buy or maxed) else Access.alert_col, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)

	if _flash > 0.0:
		Sketch.stamp(self, "CYCLE ACCOMPLI", Vector2(size.x * 0.5, 80.0), 30, Access.alert_col, -0.06)
