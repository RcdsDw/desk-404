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
var _acc_version: int = -1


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
	if sig != _drawn_sig or _acc_version != Access.version:   # (contraste élevé basculé : la liste suit)
		_drawn_sig = sig
		_acc_version = Access.version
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
	var ink := Access.ink_col
	for i in 2:
		var r := _tab_rect(i)
		var sel := _tab == i
		# onglets : même dessin que ceux des Compétences et des Réglages (actif : crème, cerne lilas ; inactif : creux)
		Sketch.rrect(self, r, 9.0, Access.paper(Sketch.CREAM) if sel else Sketch.PAPER_DARK, Sketch.ACCENT if sel else Sketch.INK_SOFT, Access.line_w(2.6 if sel else 1.6), 210.0 + i, false)
		var label := "Notes de service" if i == TAB_NOTES else "Âmes accueillies"
		Sketch.title(self, label, Vector2(r.position.x, r.position.y + 25.0), 15, ink if sel else Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

	var y := LIST_TOP - _scroll
	if _tab == TAB_NOTES:
		y = _draw_notes(y)
	else:
		y = _draw_souls(y)
	_content_h = y + _scroll - LIST_TOP
	if _scroll < _content_h - (size.y - LIST_TOP) - 1.0:
		_draw_fade()   # la liste s'efface dans le papier : c'est le seul signe qu'il y a une suite (pas de phrase d'aide)


## Bas de la liste fondu dans la feuille du cadre (même aplat, même grain que `Overlay._paint_frame`, la vue étant posée en
## `Ui.VIEW_RECT.position`) : la ligne coupée s'efface dans le papier, sans plaque visible.
func _draw_fade() -> void:
	var top := size.y - 64.0
	var solid := size.y - 32.0
	var fill := Sketch.CREAM.lerp(Sketch.PAPER, 0.25)
	var grained := Sketch.detail >= 1
	if grained:
		fill = Color(minf(fill.r * Sketch.GRAIN_GAIN, 1.0), minf(fill.g * Sketch.GRAIN_GAIN, 1.0), minf(fill.b * Sketch.GRAIN_GAIN, 1.0))
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var clear := Color(fill, 0.0)
	for band: Array in [[top, solid, clear, fill], [solid, size.y, fill, fill]]:
		var y0: float = band[0]
		var y1: float = band[1]
		var pts := PackedVector2Array([Vector2(0.0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0.0, y1)])
		var cols := PackedColorArray([band[2], band[2], band[3], band[3]])
		if grained:
			var uvs := PackedVector2Array()
			for p in pts:
				uvs.append((p + Ui.VIEW_RECT.position) / Sketch.GRAIN_TILE)
			draw_polygon(pts, cols, uvs, Sketch.grain_texture())
		else:
			draw_polygon(pts, cols)


func _draw_notes(y: float) -> float:
	var ids := Game.memos_seen
	if ids.is_empty():
		Sketch.text(self, "Aucune note pour l'instant. La première est déjà dans le tube.", Vector2(0.0, y + 30.0), 20, Access.soft_col)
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
				Sketch.text(self, ln, Vector2(0.0, ty), 19, Access.ink_col)
				ty += 24.0
			Sketch.line(self, Vector2(0.0, y + h - 4.0), Vector2(size.x - 10.0, y + h - 4.0), Color(Sketch.INK_SOFT, 0.35), 1.2, 7.0 + k)
		y += h
	return y


func _draw_souls(y: float) -> float:
	var list := Game.recent_souls
	if list.is_empty():
		Sketch.text(self, "Aucune âme accueillie pour l'instant. Le guichet est ouvert, la lampe aussi.", Vector2(0.0, y + 30.0), 20, Access.soft_col)
		return y + 60.0
	for k in range(list.size() - 1, -1, -1):
		var e: Dictionary = list[k]
		# libellé de la cause : « Décès », ou « Plus belle bêtise » pour une âme animale (absent des anciennes sauvegardes)
		var death := Typewriter.wrap(Ui.body, "%s : %s" % [e.get("death_label", "Décès"), e.get("death", "")], 17, TEXT_W)
		var note := Typewriter.wrap(Ui.hand, String(e.get("serve_line", "")), 20, TEXT_W)
		var h := 34.0 + death.size() * 21.0 + note.size() * 22.0 + 14.0
		if y + h > 0.0 and y < size.y:
			var head := "%s · %d ans · %s" % [e.get("name", "?"), int(e.get("age", 0)), e.get("job", "")]
			Sketch.text(self, head, Vector2(0.0, y + 22.0), 21, Access.ink_col)
			if bool(e.get("dossier", false)):
				Sketch.title(self, "Dossier prioritaire", Vector2(size.x - 220.0, y + 20.0), 14, Access.accent_col, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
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
