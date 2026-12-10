class_name CosmicView
extends Control
## Les Cycles Cosmiques (une fois Directeur) : réincarner l'immeuble entier contre des Sceaux d'Éternité,
## puis les dépenser en règles permanentes.

const CYCLE_BTN := Rect2(500.0, 34.0, 332.0, 62.0)
const ROW_TOP := 124.0
const ROW_H := 64.0          # 7 règles : 124 + 6 × 68 + 64 = 596 (cadre de la vue : 612)
const ROW_GAP := 4.0
const DESC_FS := 16          # description de règle : 16 px, interligne 20 px (1,25), 2 lignes max
const DESC_LH := 20.0
const DESC_W := 560.0
const STOCK_TEXT := "{se} %d"
const STAMP_TEXT := "CYCLE ACCOMPLI"
const CYCLE_TEXT := "Gagnés dans ce cycle : {tk} %d  ·  à gagner : {se} +%d"
# notes d'explication : les noms y restent écrits, chacun suivi de son icône (l'une des deux est toujours affichée)
const NOTE_RESET := "Un cycle remet à zéro l'immeuble et les Tampons Karmiques {tk}. Les Sceaux d'Éternité {se} et les règles ci-dessous te suivent."
const NOTE_FIRST := "Le premier Sceau d'Éternité {se} se délivre à 20 Tampons Karmiques {tk} gagnés dans le cycle."

var _hover: String = ""
var _armed: float = 0.0
var _flash: float = 0.0
var _redraw_acc: float = 0.0
var _kb: int = -1   # 0 : bouton du cycle ; 1 + i : bouton d'achat de la règle i (-1 : anneau caché)
var _hits: Array = []   # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_armed = maxf(_armed - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_redraw_acc += delta
	if _redraw_acc >= 0.25 or _armed > 0.0 or _flash > 0.0 or _hover != "":   # vue presque fixe : 4 Hz au repos
		_redraw_acc = 0.0
		Sketch.redraw_tick(self, delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = ""


func _row_rect(i: int) -> Rect2:
	return Rect2(0.0, ROW_TOP + i * (ROW_H + ROW_GAP), size.x, ROW_H)


func _buy_rect(i: int) -> Rect2:
	var r := _row_rect(i)
	return Rect2(r.end.x - 150.0, r.position.y + 12.0, 138.0, 40.0)


## Rectangles navigables au clavier : le cycle, puis le bouton d'achat de chaque règle.
func _kb_rects() -> Array:
	var out: Array = [CYCLE_BTN]
	for i in RulesData.RULES.size():
		out.append(_buy_rect(i))
	return out


func _buy_rule(i: int) -> void:
	var id: String = RulesData.RULES[i]["id"]
	Audio.sfx("buy" if Game.buy_rule(id) else "error")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var res := Ui.kb_nav(event, _kb_rects(), _kb)
		if res.y == Ui.KB_IGNORED:
			return
		accept_event()
		_kb = res.x
		if res.y == 0:
			_on_cycle()
		elif res.y > 0:
			_buy_rule(res.y - 1)
		queue_redraw()
	elif event is InputEventMouseMotion:
		_hover = ""
		if CYCLE_BTN.has_point(event.position):
			_hover = "cycle"
		for i in RulesData.RULES.size():
			if _buy_rect(i).has_point(event.position):
				_hover = "rule_%d" % i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_kb = -1
		if CYCLE_BTN.has_point(event.position):
			_on_cycle()
			return
		for i in RulesData.RULES.size():
			if _buy_rect(i).has_point(event.position):
				_buy_rule(i)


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


## Nom de la monnaie dont l'icône est sous la souris.
func _get_tooltip(at_position: Vector2) -> String:
	return CurrencyIcons.tooltip_at(_hits, at_position)


func _draw() -> void:
	_hits.clear()
	var ink := Access.ink_col   # textes et cernes (plus sombres en contraste élevé)
	Sketch.title(self, "Cycle cosmique", Vector2(0.0, 26.0), 22, ink)
	# montants : icône de la monnaie ; phrases d'explication : nom écrit, suivi de son icône à la première mention
	CurrencyIcons.text(self, STOCK_TEXT % Game.se, Vector2(0.0, 62.0), 24, Access.accent_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)
	var gain := Game.cosmic_preview()
	CurrencyIcons.text(self, CYCLE_TEXT % [Game.tk_cycle, gain], Vector2(0.0, 92.0), 18, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)
	var note := NOTE_RESET
	if gain < 1:
		note = NOTE_FIRST
	CurrencyIcons.text(self, note, Vector2(0.0, 112.0), 16, Access.soft_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)

	var can := Game.can_cosmic()
	var fill := Sketch.CREAM.lightened(0.2) if (_hover == "cycle" and can) else Sketch.CREAM
	if not can:
		fill = Sketch.PAPER_DARK
	# disponible : bouton en relief ; indisponible : à plat, cerne effacé
	Sketch.rrect(self, CYCLE_BTN, 12.0, Access.paper(fill) if can else fill, Color(ink, 1.0 if can else 0.4), Access.line_w(3.0), 180.0, can)
	var label := "Lancer le cycle" if _armed <= 0.0 else "Confirmer : tout recommencer ?"
	if _flash <= 0.0:   # pendant le tampon « CYCLE ACCOMPLI », posé sur ce bouton, le libellé s'efface
		Sketch.title(self, label, Vector2(CYCLE_BTN.position.x, CYCLE_BTN.position.y + 38.0), 17, ink if can else Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, CYCLE_BTN.size.x)

	for i in RulesData.RULES.size():
		var rule: Dictionary = RulesData.RULES[i]
		var id: String = rule["id"]
		var r := _row_rect(i)
		var lvl := Game.rule_level(id)
		var maxed := lvl >= int(rule["max_level"])
		# carte de 62 px (6 px entre deux cartes) : le nom et les deux lignes de description gardent 2 px d'air sous et sur le cerne
		Sketch.rrect(self, r.grow(-1.0), 9.0, Access.paper(Sketch.CREAM), ink, Access.line_w(2.0), 190.0 + i)
		Sketch.text(self, String(rule["name"]), Vector2(14.0, r.position.y + 19.0), 19, ink)
		var ly := r.position.y + 36.0
		var lines := Typewriter.wrap(Ui.body, String(rule["desc"]), DESC_FS, DESC_W)
		for k in mini(lines.size(), 2):
			Sketch.text(self, lines[k], Vector2(14.0, ly), DESC_FS, Access.soft_col)
			ly += DESC_LH
		Sketch.text(self, "%d / %d" % [lvl, int(rule["max_level"])], Vector2(r.end.x - 230.0, r.position.y + 38.0), 18, ink, HORIZONTAL_ALIGNMENT_RIGHT, 64.0)
		var b := _buy_rect(i)
		var can_buy := Game.can_buy_rule(id)
		var bfill := Sketch.SAGE.lerp(Sketch.CREAM, 0.35) if can_buy else Sketch.PAPER_DARK
		if can_buy and _hover == "rule_%d" % i:
			bfill = bfill.lightened(0.15)
		Sketch.rrect(self, b, 9.0, Access.paper(bfill), ink, Access.line_w(2.2), 200.0 + i, false)
		var cost := Game.rule_cost(id)
		var txt := "Maximum" if maxed else "{se} %d" % cost   # icône du Sceau, jamais « SE » abrégé
		CurrencyIcons.text_fit(self, txt, b.position.x + b.size.x * 0.5, b.position.y + 27.0, 18, b.size.x - 14.0, ink if (can_buy or maxed) else Access.alert_col, null, _hits)

	if _kb >= 0 and has_focus():
		var kr: Rect2 = CYCLE_BTN if _kb == 0 else _buy_rect(_kb - 1)
		Ui.focus_ring(self, kr, 12.0 if _kb == 0 else 9.0, 210.0 + _kb)
	if _flash > 0.0:
		# Tamponné SUR le bouton du cycle : centré à (416, 80), le tampon (y 59..101) recouvrait le total « Sceaux » et la
		# ligne « Gagnés dans ce cycle » (lignes de base 62 et 92, de x 0 à ~480). Le bouton (332 × 62) le contient entier.
		var fs := 30
		while fs > 20 and Ui.title.get_string_size(STAMP_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0 > CYCLE_BTN.size.x - 24.0:
			fs -= 2
		# le coup de tampon : il s'abat comme CLASSÉ, reste, s'efface (_flash part de 3 s)
		Sketch.stamp_blow(self, STAMP_TEXT, CYCLE_BTN.get_center(), fs, Access.alert_col, -0.06, 3.0 - _flash, _flash)
