class_name UpgradeRow
extends Control
## Une ligne de la liste des améliorations : nom drôle, effet, niveau et bouton d'achat (en Éclats d'Éther).

signal bought(id: String)

const ROW_SIZE := Vector2(364.0, 132.0)
const BTN := Rect2(212.0, 30.0, 140.0, 58.0)
const NAME_FS := 15
const DESC_FS := 14
const LINE := 18.0               # interligne ≥ 1,2 × la taille (15 px → 18 px)
# Couleurs du texte : celles d'Access (encre brune, texte secondaire brun, coût inabordable en brique sombre, + contour
# fin du bouton comme second indice), mesurées par dev/a11y_test sur la carte crème et son ombre intérieure.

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
var _hits: Array = []   # [Rect2, id] de l'icône de monnaie du bouton : son nom s'affiche au survol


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
	# la bulle : le bonus, court, en rouge (EquipmentData « bonus »), puis la phrase d'ambiance (Ui.TipCard)
	tooltip_text = Ui.tip_text(tip_bonus(), _flavor if _flavor != "" else _desc)
	_name_lines = Typewriter.wrap(Ui.title, _name, NAME_FS, 188.0)
	_desc_lines = Typewriter.wrap(Ui.body, _desc, DESC_FS, 192.0)
	visibility_changed.connect(func() -> void: _hover_btn = false)   # pas de survol « collé » quand la ligne se cache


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


## Sur l'icône de monnaie du bouton : son nom ; sur le reste du bouton d'achat : rien (une bulle cacherait le prix au
## moment d'acheter) ; ailleurs : la phrase d'ambiance de l'amélioration.
func _get_tooltip(at_position: Vector2) -> String:
	var currency := CurrencyIcons.tooltip_at(_hits, at_position)
	if currency != "":
		return currency
	return "" if BTN.has_point(at_position) else tooltip_text


## La bulle dessinée : le bonus en rouge, puis la phrase d'ambiance à l'encre. Le nom d'une monnaie garde la bulle
## ordinaire.
func _make_custom_tooltip(for_text: String) -> Object:
	if for_text == "" or for_text != tooltip_text:
		return null
	return Ui.TipCard.new(tip_bonus(), _flavor if _flavor != "" else _desc)


## Le bonus de l'amélioration, en une ligne courte (EquipmentData « bonus »).
func tip_bonus() -> PackedStringArray:
	var b := String(EquipmentData.by_id(id).get("bonus", ""))
	return PackedStringArray([b]) if b != "" else PackedStringArray()


func _draw() -> void:
	_hits.clear()
	if Ui.papier != "":   # direction « papier et tampons » (variantes à choisir) : voir PapierRows
		PapierRows.paint_upgrade(self)
		return
	var data: Dictionary = EquipmentData.by_id(id)
	var ink := Access.ink_col
	var soft := Access.soft_col
	var lvl := Game.equip_level(id)
	var maxed := lvl >= int(data["max_level"])
	if Ui.tiroirs:
		# prototype « Tiroirs » (proposition non validée) : un tiroir du classeur bleu, le texte sur son étiquette crème
		Ui.draw_drawer(self, Rect2(3.0, 3.0, ROW_SIZE.x - 6.0, ROW_SIZE.y - 6.0), 80.0 + float(id.hash() % 20))
		Ui.draw_label(self, Rect2(8.0, 8.0, 201.0, ROW_SIZE.y - 17.0), 84.0)
	else:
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
	if Ui.tiroirs:
		# le niveau sort du bouton : une case par niveau (lilas = acquis) et « Niv. 2 / 8 » écrit, sur le métal
		var max_lvl := int(data["max_level"])
		for k in max_lvl:
			var cell := Rect2(BTN.position.x + 2.0 + 10.0 * k, 12.0, 8.0, 8.0)
			draw_rect(cell, Sketch.ACCENT if k < lvl else Access.paper(Sketch.CREAM))
			draw_rect(cell, Sketch.INK, false, 1.0)
		Sketch.text(self, "Niv. %d / %d" % [lvl, max_lvl], Vector2(BTN.end.x - 60.0, 22.0), 15, ink, HORIZONTAL_ALIGNMENT_RIGHT, 60.0)
		var tcx: float = BTN.position.x + BTN.size.x * 0.5
		if maxed:
			# plus de poignée : une petite étiquette crème tamponnée
			Ui.draw_label(self, Rect2(BTN.position + Vector2(4.0, 10.0), BTN.size - Vector2(8.0, 20.0)), 92.0)
			Sketch.stamp(self, "AU MAXIMUM", Vector2(tcx, BTN.position.y + BTN.size.y * 0.5), 13, Access.accent_col, -0.04)
			return
		# la poignée ne porte plus que le prix : ocre, gros cerne et ombre si on peut payer ; métal terne et prix en brique sinon
		var lift := _hover_t if can else 0.0
		Ui.draw_handle(self, BTN, can, lift, 90.0 + float(id.hash() % 20))
		CurrencyIcons.text_fit(self, "{ee} %s" % Game.equip_cost(id).format(), tcx, BTN.position.y + 36.0 - lift, 20, BTN.size.x - 24.0, ink if can else Access.alert_col, null, _hits)
		return
	# achetable : contour épais ; inabordable : contour fin (le vert/gris ne porte pas seul l'information)
	Sketch.rrect(self, BTN, 11.0, Access.paper(fill), Sketch.INK, Access.line_w(3.2 if can else 1.6), 90.0 + float(id.hash() % 20), false)
	var cx: float = BTN.position.x + BTN.size.x * 0.5
	Sketch.text_fit(self, "Niveau %d / %d" % [lvl, int(data["max_level"])], cx, BTN.position.y + 22.0, 15, BTN.size.x - 16.0, ink)
	var txt := "Au maximum" if maxed else "{ee} %s" % Game.equip_cost(id).format()
	CurrencyIcons.text_fit(self, txt, cx, BTN.position.y + 46.0, 18, BTN.size.x - 16.0, ink if (can or maxed) else Access.alert_col, null, _hits)
