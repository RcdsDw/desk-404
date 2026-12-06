class_name RegistryView
extends Control
## Le Registre : toutes les notes de service reçues, et les dernières âmes accueillies. Défile à la molette.

const TAB_NOTES := 0
const TAB_SOULS := 1
const TAB_Y := 0.0
const LIST_TOP := 52.0
const TEXT_W := 770.0

var _tab: int = TAB_NOTES
var _scroll: float = 0.0
var _content_h: float = 0.0
var _drawn_sig: int = -1


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	Ui.kb_enable(self)   # ↑ ↓ défilent, ← → changent d'onglet ; le tapis ignore alors Espace et →


func _tab_rect(i: int) -> Rect2:
	return Rect2(i * 260.0, TAB_Y, 250.0, 38.0)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	# la liste (jusqu'à des centaines de notes, découpées en lignes à chaque dessin) ne se redessine que si elle change
	var sig := Game.memos_seen.size() * 100000 + Game.recent_souls.size()
	if sig != _drawn_sig:
		_drawn_sig = sig
		queue_redraw()


func _scroll_by(dy: float) -> void:
	_scroll = clampf(_scroll + dy, 0.0, maxf(0.0, _content_h - (size.y - LIST_TOP)))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		var key := (event as InputEventKey).keycode
		if key == KEY_PAGEDOWN:
			_scroll_by(300.0)
		elif key == KEY_PAGEUP:
			_scroll_by(-300.0)
		else:
			var dir := Ui.kb_dir(event)
			if dir.y != 0.0:
				_scroll_by(50.0 * dir.y)
			elif dir.x != 0.0 and not event.is_echo():
				var t := 1 if dir.x > 0.0 else 0
				if t != _tab:
					_tab = t
					_scroll = 0.0
					Audio.sfx("paper")
					queue_redraw()
			else:
				return
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed:
		queue_redraw()
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll = clampf(_scroll + 50.0, 0.0, maxf(0.0, _content_h - (size.y - LIST_TOP)))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll = maxf(_scroll - 50.0, 0.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			for i in 2:
				if _tab_rect(i).has_point(event.position) and _tab != i:
					_tab = i
					_scroll = 0.0
					Audio.sfx("paper")


func _draw() -> void:
	var ink := Sketch.INK
	for i in 2:
		var r := _tab_rect(i)
		var sel := _tab == i
		Sketch.rrect(self, r, 9.0, Sketch.CREAM if sel else Sketch.PAPER_DARK, ink if sel else Sketch.INK_SOFT, 2.4 if sel else 1.6, 210.0 + i, false)
		var label := "Notes de service" if i == TAB_NOTES else "Âmes accueillies"
		Sketch.title(self, label, Vector2(r.position.x, r.position.y + 25.0), 15, ink if sel else Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

	var y := LIST_TOP - _scroll
	if _tab == TAB_NOTES:
		y = _draw_notes(y)
	else:
		y = _draw_souls(y)
	_content_h = y + _scroll - LIST_TOP
	if _scroll < _content_h - (size.y - LIST_TOP) - 1.0:
		var hint := "Molette ou flèches : lire la suite"
		var hw := Ui.body.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0
		Sketch.rrect(self, Rect2(size.x - hw - 12.0, size.y - 34.0, hw, 26.0), 6.0, Access.paper(Sketch.CREAM), Sketch.INK_SOFT, 1.4, 212.0, false)
		Sketch.text(self, hint, Vector2(size.x - hw - 2.0, size.y - 15.0), 16, Access.soft_col)


func _draw_notes(y: float) -> float:
	var ids := Game.memos_seen
	if ids.is_empty():
		Sketch.text(self, "Aucune note pour l'instant. La première arrive par tube pneumatique.", Vector2(0.0, y + 30.0), 20, Access.soft_col)
		return y + 60.0
	for k in range(ids.size() - 1, -1, -1):
		var memo := MemosData.by_id(ids[k])
		if memo.is_empty():
			continue
		var lines := Typewriter.wrap(Ui.body, String(memo["text"]), 19, TEXT_W)
		var h := 26.0 + lines.size() * 24.0 + 16.0
		if y + h > 0.0 and y < size.y:
			Sketch.title(self, "De : %s" % memo["from"], Vector2(0.0, y + 16.0), 14, Access.accent_col)
			var ty := y + 42.0
			for ln: String in lines:
				Sketch.text(self, ln, Vector2(0.0, ty), 19, Sketch.INK)
				ty += 24.0
			Sketch.line(self, Vector2(0.0, y + h - 4.0), Vector2(size.x - 10.0, y + h - 4.0), Color(Sketch.INK_SOFT, 0.35), 1.2, 7.0 + k)
		y += h
	return y


func _draw_souls(y: float) -> float:
	var list := Game.recent_souls
	if list.is_empty():
		Sketch.text(self, "Aucune âme accueillie pour l'instant. Le guichet est ouvert.", Vector2(0.0, y + 30.0), 20, Access.soft_col)
		return y + 60.0
	for k in range(list.size() - 1, -1, -1):
		var e: Dictionary = list[k]
		var death := Typewriter.wrap(Ui.body, "Décès : %s" % e.get("death", ""), 17, TEXT_W)
		var note := Typewriter.wrap(Ui.hand, String(e.get("serve_line", "")), 20, TEXT_W)
		var h := 34.0 + death.size() * 21.0 + note.size() * 22.0 + 14.0
		if y + h > 0.0 and y < size.y:
			var head := "%s · %d ans · %s" % [e.get("name", "?"), int(e.get("age", 0)), e.get("job", "")]
			Sketch.text(self, head, Vector2(0.0, y + 22.0), 21, Sketch.INK)
			if bool(e.get("dossier", false)):
				Sketch.title(self, "Dossier prioritaire", Vector2(size.x - 220.0, y + 20.0), 14, Sketch.ACCENT.darkened(0.4), HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
			var ty := y + 44.0
			for ln: String in death:
				Sketch.text(self, ln, Vector2(0.0, ty), 17, Access.soft_col)
				ty += 21.0
			for ln: String in note:
				draw_string(Ui.hand, Vector2(0.0, ty + 4.0), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Access.accent_col)
				ty += 22.0
			Sketch.line(self, Vector2(0.0, y + h - 4.0), Vector2(size.x - 10.0, y + h - 4.0), Color(Sketch.INK_SOFT, 0.35), 1.2, 9.0 + k)
		y += h
	return y
