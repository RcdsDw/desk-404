class_name UpgradeRow
extends Control
## Une ligne de la liste des améliorations : nom drôle, petite phrase, niveau et bouton d'achat (en Éclats d'Éther).
## 12 déc. 2026 : « les descriptions sur les améliorations, en ouvert c'est suffisant ». Plus de longue description sur
## la rangée : sous le nom, la petite phrase de l'achat (EquipmentData « quip ») sur une ligne, à l'encre douce, ou rien
## (pas de phrase, ou réglage Ui.tip_quip éteint) ; la bulle ne dit que le bonus, en rouge. La rangée raccourcit : c'est
## le bouton (y 30..88) qui donne sa hauteur, 12 px dessous comme aux étages.

signal bought(id: String)

const ROW_SIZE := Vector2(364.0, 100.0)
const BTN := Rect2(212.0, 30.0, 140.0, 58.0)
const NAME_FS := 15
const QUIP_FS := 14
const QUIP_W := 192.0            # la petite phrase tient sur une ligne de cette largeur, avant le bouton (dev/text_fit_test)
const LINE := 18.0               # interligne ≥ 1,2 × la taille (15 px → 18 px)
# Couleurs du texte : celles d'Access (encre brune, texte secondaire brun, coût inabordable en brique sombre, + contour
# fin du bouton comme second indice), mesurées par dev/a11y_test sur la carte crème et son ombre intérieure.

var id: String = ""
var _hover_btn: bool = false
var _hover_t: float = 0.0
var _acc: float = 0.0
var _key: String = ""
var _name: String = ""
var _quip_lines: PackedStringArray = PackedStringArray()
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
	# la bulle : le bonus seul, court, en rouge (EquipmentData « bonus », Ui.TipCard) ; la petite phrase est écrite sur
	# la rangée, sous le nom (la description `desc` ne s'affiche plus)
	tooltip_text = _tip()
	_name_lines = Typewriter.wrap(Ui.title, _name, NAME_FS, 188.0)
	var quip := String(data.get("quip", ""))
	_quip_lines = Typewriter.wrap(Ui.body, quip, QUIP_FS, QUIP_W) if quip != "" else PackedStringArray()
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


## Signature de ce qui est affiché : niveau, achetable, coût, réglages d'accessibilité, petite phrase (Ui.tip_quip).
func _state_key() -> String:
	var data: Dictionary = EquipmentData.by_id(id)
	var lvl := Game.equip_level(id)
	var cost := "" if lvl >= int(data["max_level"]) else Game.equip_cost(id).format()
	return "%d|%s|%s|%d|%s" % [lvl, Game.can_buy_equip(id), cost, Access.version, Ui.tip_quip]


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
## moment d'acheter) ; ailleurs : la bulle de l'amélioration, son bonus seul (la petite phrase est sur la rangée).
func _get_tooltip(at_position: Vector2) -> String:
	var currency := CurrencyIcons.tooltip_at(_hits, at_position)
	if currency != "":
		return currency
	if BTN.has_point(at_position):
		return ""
	tooltip_text = _tip()
	return tooltip_text


## La bulle dessinée : le bonus en rouge, seul (Ui.TipCard, sans petite phrase : elle est déjà sur la rangée). Le nom
## d'une monnaie garde la bulle ordinaire.
func _make_custom_tooltip(for_text: String) -> Object:
	if for_text == "" or for_text != _tip():
		return null
	return Ui.TipCard.new(tip_bonus())


## Le bonus de l'amélioration, en une ligne courte (EquipmentData « bonus »).
func tip_bonus() -> PackedStringArray:
	var b := String(EquipmentData.by_id(id).get("bonus", ""))
	return PackedStringArray([b]) if b != "" else PackedStringArray()


func _tip() -> String:
	return Ui.tip_text(tip_bonus(), "")


## La petite phrase écrite sous le nom (EquipmentData « quip ») : une ligne de QUIP_W px, à l'encre douce. Rien si
## l'amélioration n'en a pas (le Permis de caresser : son nom seul) ou si le réglage Ui.tip_quip est éteint.
func quip_lines() -> PackedStringArray:
	return _quip_lines if Ui.tip_quip else PackedStringArray()


func _draw() -> void:
	_hits.clear()
	if not Ui.tiroirs:   # le registre agrafé : voir PapierRows
		PapierRows.paint_upgrade(self)
		return
	# prototype « Tiroirs » (proposition non validée) : un tiroir du classeur bleu, le texte sur son étiquette crème
	var data: Dictionary = EquipmentData.by_id(id)
	var ink := Access.ink_col
	var soft := Access.soft_col
	var lvl := Game.equip_level(id)
	var maxed := lvl >= int(data["max_level"])
	Ui.draw_drawer(self, Rect2(3.0, 3.0, ROW_SIZE.x - 6.0, ROW_SIZE.y - 6.0), 80.0 + float(id.hash() % 20))
	Ui.draw_label(self, Rect2(8.0, 8.0, 201.0, ROW_SIZE.y - 17.0), 84.0)
	var y := 26.0
	for ln: String in _name_lines:
		draw_string(Ui.title, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FS, ink)
		y += LINE
	y += 2.0
	for ln: String in quip_lines():
		draw_string(Ui.body, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, QUIP_FS, soft)
		y += LINE
	var can := Game.can_buy_equip(id)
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
		Sketch.stamp(self, "AU MAXIMUM", Vector2(tcx, BTN.position.y + BTN.size.y * 0.5), 13, Access.stamp_col, -0.04)
		return
	# la poignée ne porte plus que le prix : ocre, gros cerne et ombre si on peut payer ; métal terne et prix en brique sinon
	var lift := _hover_t if can else 0.0
	Ui.draw_handle(self, BTN, can, lift, 90.0 + float(id.hash() % 20))
	CurrencyIcons.text_fit(self, "{ee} %s" % Game.equip_cost(id).format(), tcx, BTN.position.y + 36.0 - lift, 20, BTN.size.x - 24.0, ink if can else Access.alert_col, null, _hits)
