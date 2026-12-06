class_name UpgradeRow
extends Control
## Une ligne de la liste des améliorations : nom drôle, effet, niveau et bouton d'achat (en Éclats d'Éther).

signal bought(id: String)

const ROW_SIZE := Vector2(364.0, 132.0)
const BTN := Rect2(212.0, 30.0, 140.0, 58.0)
const NAME_FS := 15
const DESC_FS := 14
const LINE := 18.0               # interligne ≥ 1,2 × la taille (15 px → 18 px)
const SOFT := Color("#3f4145")   # texte secondaire : ≥ 4,5:1 même sur l'ombrage du papier
const ALERT := Color("#6c342e")  # coût inabordable : rouge tampon assombri (+ contour fin du bouton, second indice)

var id: String = ""
var _hover_btn: bool = false
var _hover_t: float = 0.0
var _acc: float = 0.0
var _key: String = ""
var _name: String = ""
var _desc: String = ""
var _flavor: String = ""
var _desc_lines: PackedStringArray = PackedStringArray()
var _name_lines: PackedStringArray = PackedStringArray()


func setup(equip_id: String) -> void:
	id = equip_id
	custom_minimum_size = ROW_SIZE
	size = ROW_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var data: Dictionary = EquipmentData.by_id(id)
	var flav: Dictionary = FlavorData.UPGRADES.get(id, {})
	_name = String(flav.get("name", data["name"]))
	_desc = String(flav.get("desc", data["desc"]))
	_flavor = String(flav.get("flavor", ""))
	tooltip_text = "%s\n\n%s%s" % [_name, _desc, ("\n\n" + _flavor) if _flavor != "" else ""]
	_name_lines = Typewriter.wrap(Ui.title, _name, NAME_FS, 188.0)
	_desc_lines = Typewriter.wrap(Ui.body, _desc, DESC_FS, 192.0)


func _process(delta: float) -> void:
	if not visible:
		return
	var prev_h := _hover_t
	var target := 1.0 if _hover_btn else 0.0
	_hover_t = move_toward(_hover_t, target, delta * 9.0)
	_acc += delta
	# Redessin seulement quand l'affichage change (une vingtaine de lignes : redessiner chacune à 15 Hz coûtait cher)
	if _hover_t != prev_h:
		if _acc >= 0.033 or is_equal_approx(_hover_t, target):
			_acc = 0.0
			queue_redraw()
	elif _acc >= 0.2:
		_acc = 0.0
		var key := _state_key()
		if key != _key:
			_key = key
			queue_redraw()


## Signature de ce qui est affiché : niveau, achetable, coût, réglages d'accessibilité.
func _state_key() -> String:
	var data: Dictionary = EquipmentData.by_id(id)
	var lvl := Game.equip_level(id)
	var cost := "" if lvl >= int(data["max_level"]) else Game.equip_cost(id).format()
	return "%d|%s|%s|%d" % [lvl, Game.can_buy_equip(id), cost, Access.version]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var inside := BTN.has_point(event.position)
		if inside != _hover_btn:
			_hover_btn = inside
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if inside else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if BTN.has_point(event.position):
			if Game.buy_equip(id):
				bought.emit(id)
			else:
				Audio.sfx("error")


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_btn = false


func _draw() -> void:
	var data: Dictionary = EquipmentData.by_id(id)
	var ink := Access.text_col(Sketch.INK)
	var soft := Access.soft(SOFT)
	var lvl := Game.equip_level(id)
	var maxed := lvl >= int(data["max_level"])
	Sketch.rrect(self, Rect2(3.0, 3.0, ROW_SIZE.x - 6.0, ROW_SIZE.y - 6.0), 10.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.4), 80.0 + float(id.hash() % 20))
	var y := 26.0
	for ln: String in _name_lines:
		draw_string(Ui.title, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FS, ink)
		y += LINE
	y += 2.0
	for k in _desc_lines.size():
		draw_string(Ui.body, Vector2(14.0, y), _desc_lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, DESC_FS, soft)
		y += LINE
	var can := Game.can_buy_equip(id)
	var fill := Sketch.SAGE.lerp(Sketch.CREAM, 0.35) if can else Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3)
	if can:
		fill = fill.lightened(0.15 * _hover_t)
	# achetable : contour épais ; inabordable : contour fin (le vert/gris ne porte pas seul l'information)
	Sketch.rrect(self, BTN, 11.0, Access.paper(fill), Sketch.INK, Access.line_w(3.2 if can else 1.6), 90.0 + float(id.hash() % 20), false)
	var cx: float = BTN.position.x + BTN.size.x * 0.5
	Sketch.text_fit(self, "Niveau %d / %d" % [lvl, int(data["max_level"])], cx, BTN.position.y + 22.0, 15, BTN.size.x - 16.0, ink)
	var txt := "Au maximum" if maxed else "%s Éclats d'Éther" % Game.equip_cost(id).format()
	Sketch.text_fit(self, txt, cx, BTN.position.y + 46.0, 18, BTN.size.x - 16.0, ink if (can or maxed) else Access.text_col(ALERT))
