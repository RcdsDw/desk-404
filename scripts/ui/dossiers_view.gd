class_name DossiersView
extends Control
## « Le classeur » : 15 fiches de dossier, panneau de détail au clic.

const COLS := 5
const ROWS := 3
const GRID_TOP := 58.0
const MARGIN := 20.0
const GAP := 12.0
const DETAIL_RECT := Rect2(96.0, 36.0, 640.0, 540.0)
## Dossier scellé : une chemise de papier kraft fermée par une ficelle et un cachet de cire (images de `art/dossiers/`,
## produites par dev/styles/v3_src/chemise_scellee.py) : trois chemises, onglet à gauche, au milieu ou à droite. Rien n'y
## dit l'objet. Le numéro et la note sont écrits dans les zones que l'image laisse unies (lignes de base ci-dessous).
const FOLDER_ART := "res://art/dossiers/chemise_%d.png"
const FOLDER_KINDS := 3
const FOLDER_TEXT_X := 2.0      # le devant de la chemise va de x 3 à 139 : texte centré sur x 71
const FOLDER_TEXT_W := 138.0
const FOLDER_NUM_Y := 27.0      # numéro tapé (Special Elite 15 px)
const FOLDER_NOTE_Y := 151.0    # note au crayon (Caveat)
const FOLDER_NOTE_FS := 19
const FOLDER_NOTE := "À rendre à l'Atelier"
static var _folder_tex: Array = []

var _items: Array[ItemView] = []
var _detail_item: ItemView
var _hover: int = -1
var _open: int = -1
var _close_hover: bool = false
var _kb: int = -1         # fiche sous le clavier
var _kb_keys: bool = false   # true : on navigue au clavier (anneau visible : sur la fiche, ou sur « Refermer » si le détail est ouvert)
var _body: Control
var _stamps: Control
var _scroll: float = 0.0
var _max_scroll: float = 0.0
var _redraw_acc: float = 0.0
var _drawn_open: int = -1
var _drawn_scroll: float = 0.0


func _init() -> void:
	custom_minimum_size = Ui.VIEW_RECT.size
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # chemises au double : nettes une fois réduites
	Ui.kb_enable(self)


func _ready() -> void:
	for i: int in DossiersData.DOSSIERS.size():
		var it := ItemView.new()
		it.item_id = int(DossiersData.DOSSIERS[i]["id"])
		it.show_label = false
		it.scale = Vector2(0.55, 0.55)
		it.mouse_filter = Control.MOUSE_FILTER_IGNORE
		it.visible = false
		add_child(it)
		_items.append(it)
	# tampons « RESTAURÉ » : sur une couche posée au-dessus des objets (dessinés dans le dessin du classeur, ils passaient
	# sous l'objet et se lisaient « RE…RÉ »)
	_stamps = Control.new()
	_stamps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamps.size = size
	_stamps.draw.connect(_draw_stamps)
	add_child(_stamps)
	_detail_item = ItemView.new()
	_detail_item.show_label = false
	_detail_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_item.visible = false
	add_child(_detail_item)
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.clip_contents = true
	_body.position = Vector2(DETAIL_RECT.position.x + 8.0, DETAIL_RECT.position.y + 150.0)
	_body.size = Vector2(DETAIL_RECT.size.x - 16.0, DETAIL_RECT.size.y - 150.0 - 84.0)
	_body.visible = false
	_body.draw.connect(_draw_body)
	add_child(_body)


func _card_rect(i: int) -> Rect2:
	var w: float = floorf((size.x - 2.0 * MARGIN - float(COLS - 1) * GAP) / float(COLS))
	var h: float = floorf((size.y - GRID_TOP - MARGIN - float(ROWS - 1) * GAP) / float(ROWS))
	var cx: int = i % COLS
	var cy: int = i / COLS
	return Rect2(MARGIN + float(cx) * (w + GAP), GRID_TOP + float(cy) * (h + GAP), w, h)


func _close_rect() -> Rect2:
	return Rect2(DETAIL_RECT.end.x - 164.0, DETAIL_RECT.end.y - 60.0, 140.0, 40.0)


func _done(i: int) -> bool:
	return Game.dossier_done(int(DossiersData.DOSSIERS[i]["id"]))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var detail_open: bool = _open >= 0
	for i: int in _items.size():
		var show_it: bool = _done(i) and not detail_open
		_items[i].visible = show_it
		if show_it:
			var r: Rect2 = _card_rect(i)
			_items[i].position = Vector2(r.position.x + r.size.x * 0.5 - 33.0, r.position.y + 64.0 - 32.0)
	_detail_item.visible = detail_open
	_body.visible = detail_open
	_stamps.visible = not detail_open
	if detail_open:
		_detail_item.item_id = int(DossiersData.DOSSIERS[_open]["id"])
		_detail_item.position = Vector2(DETAIL_RECT.end.x - 160.0, DETAIL_RECT.position.y + 22.0)
	# classeur presque fixe : redessin à 5 Hz, tout de suite dès que la souris, le clavier ou le défilement changent quelque chose
	_redraw_acc += delta
	var changed: bool = _open != _drawn_open or not is_equal_approx(_scroll, _drawn_scroll)
	if _redraw_acc >= 0.2 or changed:
		_redraw_acc = 0.0
		_drawn_open = _open
		_drawn_scroll = _scroll
		if detail_open:
			Sketch.redraw_tick(_body, delta)
		else:
			_stamps.queue_redraw()
		Sketch.redraw_tick(self, delta)


func _close_detail() -> void:
	_open = -1
	_close_hover = false
	_scroll = 0.0
	Audio.sfx("click")


## Clavier : flèches entre les fiches restaurées, Entrée / Espace ouvre ; détail ouvert : ↑ ↓ font défiler, Entrée referme.
func _on_key(event: InputEvent) -> void:
	var dir := Ui.kb_dir(event)
	var acc := Ui.kb_accept(event)
	if dir == Vector2.ZERO and not acc:
		return
	accept_event()
	if _open >= 0:
		if not _kb_keys:
			_kb_keys = true   # première touche : l'anneau apparaît sur « Refermer »
		elif acc:
			_close_detail()
		elif dir.y != 0.0:
			_scroll = clampf(_scroll + dir.y * 40.0, 0.0, _max_scroll)
		queue_redraw()
		return
	var rects: Array = []
	for i: int in DossiersData.DOSSIERS.size():
		rects.append(_card_rect(i) if _done(i) else Rect2())
	var res := Ui.kb_nav(event, rects, _kb if _kb_keys else -1)
	_kb_keys = true
	_kb = res.x
	if res.y >= 0:
		_open = res.y
		_scroll = 0.0
		Audio.sfx("paper")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_on_key(event)
		return
	if event is InputEventMouseButton and event.pressed:
		_kb_keys = false   # la souris reprend la main : l'anneau de focus disparaît
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		_redraw_acc = 1.0   # prochain _process : redessin immédiat
	if event is InputEventMouseMotion:
		var p: Vector2 = (event as InputEventMouseMotion).position
		if _open >= 0:
			_close_hover = _close_rect().has_point(p)
			_hover = -1
		else:
			_hover = -1
			for i: int in DossiersData.DOSSIERS.size():
				if _card_rect(i).has_point(p) and _done(i):
					_hover = i
					break
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (_hover >= 0 or _close_hover) else Control.CURSOR_ARROW
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and _open >= 0 and (mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_UP):
			var dir: float = 1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
			_scroll = clampf(_scroll + dir * 40.0, 0.0, _max_scroll)
			return
		if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if _open >= 0:
			# fermeture : « Refermer », ou un clic franchement hors du panneau (marge de 14 px : le bord et son contour tremblé ne ferment pas)
			if _close_rect().has_point(mb.position) or not DETAIL_RECT.grow(14.0).has_point(mb.position):
				_open = -1
				_close_hover = false
				_scroll = 0.0
				Audio.sfx("click")
			return
		for i: int in DossiersData.DOSSIERS.size():
			if _card_rect(i).has_point(mb.position) and _done(i):
				_open = i
				_scroll = 0.0
				Audio.sfx("paper")
				return


func _draw() -> void:
	Sketch.rrect(self, Rect2(2, 2, size.x - 4, size.y - 4), 10.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.5), 3.0)
	var total: int = DossiersData.DOSSIERS.size()
	var n: int = 0
	for i: int in total:
		if _done(i):
			n += 1
	Sketch.text(self, "%d / %d restaurés" % [n, total], Vector2(size.x - MARGIN - 260.0, 36), 22, Access.ink_col, HORIZONTAL_ALIGNMENT_RIGHT, 260.0)
	Sketch.line(self, Vector2(MARGIN, 46), Vector2(size.x - MARGIN, 46), Sketch.INK_SOFT, 1.5, 5.0)
	for i: int in total:
		_draw_card(i)
	if _kb_keys and _open < 0 and _kb >= 0 and _kb < total and _done(_kb) and has_focus():
		Ui.focus_ring(self, _card_rect(_kb), 7.0, 131.0 + float(_kb))
	if _open >= 0:
		_draw_detail(DossiersData.DOSSIERS[_open])


func _draw_card(i: int) -> void:
	var d: Dictionary = DossiersData.DOSSIERS[i]
	var r: Rect2 = _card_rect(i)
	var num: String = "Dossier #%03d" % int(d["number"])
	if _done(i):
		var hot: bool = _hover == i
		var stroke: Color = Sketch.ACCENT if hot else Sketch.INK
		# fiche restaurée : carte en relief, qu'on peut ouvrir ; fiche scellée : une chemise fermée
		Sketch.rrect(self, r, 6.0, Access.paper(Sketch.CREAM if not hot else Sketch.WHITE), stroke, Access.line_w(3.0 if hot else 2.0), 10.0 + float(i))
		Sketch.title(self, num, Vector2(r.position.x, r.position.y + 22), 15, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		Sketch.text(self, str(d["name"]), Vector2(r.position.x + 5.0, r.position.y + 122), 17, Access.ink_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 10.0)
		Sketch.text(self, str(d["job"]), Vector2(r.position.x + 5.0, r.position.y + 142), 15, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 10.0)
	else:
		# dossier scellé : chemise kraft fermée par une ficelle et un cachet de cire, numéro tapé dessus, note au crayon
		var tex := folder_tex(i)
		if tex != null:
			draw_texture_rect(tex, r, false)
		else:
			Sketch.rrect(self, r, 6.0, Sketch.PAPER_DARK, Sketch.INK_SOFT, Access.line_w(1.8), 10.0 + float(i), false)
		var ink := kraft_ink()
		var tx := r.position.x + FOLDER_TEXT_X
		Sketch.title(self, num, Vector2(tx, r.position.y + FOLDER_NUM_Y), 15, ink, HORIZONTAL_ALIGNMENT_CENTER, FOLDER_TEXT_W)
		draw_string(Ui.hand, Vector2(tx, r.position.y + FOLDER_NOTE_Y), FOLDER_NOTE, HORIZONTAL_ALIGNMENT_CENTER, FOLDER_TEXT_W, FOLDER_NOTE_FS, ink)


## Encre des mots écrits sur le kraft : celle du jeu, assombrie d'un tiers (le kraft est plus foncé que le papier crème ;
## contraste mesuré par dev/a11y_test sur les pixels des chemises, contraste élevé compris).
static func kraft_ink() -> Color:
	return Access.ink_col.darkened(0.3)


## Chemise de la fiche `i` (null si l'image manque : la fiche reste alors un aplat gris).
static func folder_tex(i: int) -> Texture2D:
	if _folder_tex.is_empty():
		for k in FOLDER_KINDS:
			var p := FOLDER_ART % k
			var t: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
			if t == null:
				push_error("DossiersView : chemise absente (%s). Relancer dev/styles/v3_src/chemise_scellee.py." % p)
			_folder_tex.append(t)
	return _folder_tex[i % FOLDER_KINDS]


## Tampon « RESTAURÉ » de chaque fiche restaurée, posé à cheval sur le bas de l'objet (couche au-dessus des objets).
func _draw_stamps() -> void:
	for i: int in DossiersData.DOSSIERS.size():
		if _done(i):
			var r: Rect2 = _card_rect(i)
			Sketch.stamp(_stamps, "RESTAURÉ", Vector2(r.position.x + r.size.x * 0.5, r.position.y + 88.0), 16, Access.stamp_col, -0.1)


func _draw_detail(d: Dictionary) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Sketch.SHADOW, 0.35))   # voile violet (jamais d'ombre brun-noir)
	var p: Rect2 = DETAIL_RECT
	Sketch.rrect(self, p, 8.0, Access.paper(Sketch.CREAM), Sketch.ACCENT, Access.line_w(3.0), 23.0)
	var x: float = p.position.x + 28.0
	var y: float = p.position.y
	Sketch.title(self, "DOSSIER #%03d" % int(d["number"]), Vector2(x, y + 34), 17, Access.soft_col)
	Sketch.text(self, str(d["name"]), Vector2(x, y + 72), 28, Access.ink_col, HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 200.0)
	Sketch.text(self, "%d ans · %s" % [int(d["age"]), str(d["job"])], Vector2(x, y + 100), 20, Access.soft_col, HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 200.0)
	var emo: Dictionary = ItemsData.EMOTIONS[int(d["emotion"])]
	Sketch.circle(self, Vector2(x + 8, y + 122), 7.0, Color(emo["color"]), Sketch.INK_SOFT, 1.5, 5.0)
	Sketch.text(self, "Émotion : %s" % str(emo["name"]), Vector2(x + 24, y + 128), 17, Access.ink_col)
	Sketch.stamp(self, "RESTAURÉ", Vector2(p.end.x - 100.0, y + 160), 14, Access.stamp_col, -0.1)
	Sketch.line(self, Vector2(x, y + 146), Vector2(p.end.x - 28.0, y + 146), Sketch.INK_SOFT, 1.5, 9.0)
	var bonus_rect := Rect2(x, p.end.y - 78.0, p.size.x - 200.0, 58.0)
	Sketch.rrect(self, bonus_rect, 6.0, Access.paper(Sketch.PAPER), Sketch.INK_SOFT, Access.line_w(1.8), 31.0, false)
	Sketch.title(self, "BONUS OBTENU", Vector2(bonus_rect.position.x + 12, bonus_rect.position.y + 20), 14, Access.soft_col)
	Sketch.text(self, str(d["bonus_text"]), Vector2(bonus_rect.position.x + 12, bonus_rect.position.y + 46), 20, Access.accent_col, HORIZONTAL_ALIGNMENT_LEFT, bonus_rect.size.x - 24.0)
	var cr: Rect2 = _close_rect()
	# survol : le bouton s'éclaircit comme les autres boutons (l'ancien aplat lilas sous un texte crème : 3,7:1, trop peu)
	Sketch.rrect(self, cr, 6.0, Access.paper(Sketch.CREAM.lerp(Sketch.WHITE, 0.6) if _close_hover else Sketch.CREAM), Sketch.ACCENT, Access.line_w(2.2), 41.0)
	Sketch.text_fit(self, "Refermer", cr.position.x + cr.size.x * 0.5, cr.position.y + cr.size.y * 0.5 + 7.0, 20, cr.size.x - 24.0, Access.accent_col)
	if _kb_keys and has_focus():
		Ui.focus_ring(self, cr, 6.0, 132.0)


## Partie défilante du détail : décès, épitaphe, fragments, post-it, relecture après le coffre.
func _draw_body() -> void:
	if _open < 0:
		return
	var d: Dictionary = DossiersData.DOSSIERS[_open]
	var x: float = 20.0
	var w: float = _body.size.x - 2.0 * x
	var y: float = 22.0 - _scroll
	# un dossier qui porte son libellé (Barnabé, un chien : « Plus belle bêtise ») le garde en titre, sans le « Néant » d'avant
	Sketch.title(_body, SoulsLore.dossier_label(d).to_upper() if d.has("death_label") else "CAUSE DU DÉCÈS", Vector2(x, y), 14, Access.soft_col)
	y += 22.0
	for line: String in Typewriter.wrap(Ui.body, SoulsLore.dossier_death(d), 19, w):
		Sketch.text(_body, line, Vector2(x, y), 19, Access.ink_col)
		y += 23.0
	Sketch.text(_body, "Objet perdu : %s" % str(d["item_name"]), Vector2(x, y + 4.0), 17, Access.soft_col, HORIZONTAL_ALIGNMENT_LEFT, w)
	y += 30.0
	for line: String in Typewriter.wrap(Ui.hand, "« %s »" % str(d["epitaph"]), 24, w):
		_body.draw_string(Ui.hand, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, Access.accent_col)
		y += 27.0
	y += 4.0
	Sketch.line(_body, Vector2(x, y), Vector2(x + w, y), Sketch.INK_SOFT, 1.5, 9.0)
	y += 24.0
	Sketch.title(_body, "FRAGMENTS DE VIE", Vector2(x, y), 14, Access.soft_col)
	y += 24.0
	var fragments: Array = d["story"]
	for k: int in fragments.size():
		Sketch.circle(_body, Vector2(x + 4, y - 6), 3.0, Sketch.ACCENT, Sketch.ACCENT, 1.0, 2.0 + float(k))
		for line: String in Typewriter.wrap(Ui.body, str(fragments[k]), 18, w - 18.0):
			Sketch.text(_body, line, Vector2(x + 18, y), 18, Access.ink_col)
			y += 22.0
		y += 10.0
	y += 4.0
	var note_lines: PackedStringArray = Typewriter.wrap(Ui.hand, str(d["restored_line"]), 22, w - 28.0)
	var note_h: float = 18.0 + 25.0 * float(note_lines.size())
	Sketch.rrect(_body, Rect2(x, y, w, note_h), 3.0, Color(Sketch.GOLD, 0.3), Color(Sketch.GOLD, 0.9), 1.6, 51.0)
	var ny: float = y + 24.0
	for line: String in note_lines:
		_body.draw_string(Ui.hand, Vector2(x + 14, ny), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, Access.ink_col)
		ny += 25.0
	y += note_h + 14.0
	if Game.ending != "":
		Sketch.line(_body, Vector2(x, y), Vector2(x + w, y), Sketch.INK_SOFT, 1.5, 13.0)
		y += 22.0
		Sketch.title(_body, "Relu après le coffre :", Vector2(x, y), 14, Access.accent_col)
		y += 24.0
		for line: String in Typewriter.wrap(Ui.body, str(d["post_reveal"]), 18, w):
			Sketch.text(_body, line, Vector2(x, y), 18, Access.ink_col)
			y += 22.0
		y += 8.0
	_max_scroll = maxf(0.0, y + _scroll + 8.0 - _body.size.y)
	_scroll = minf(_scroll, _max_scroll)
	if _scroll < _max_scroll:
		# une petite pointe en bas à droite dit qu'il y a une suite, sans phrase d'aide
		var c := Vector2(_body.size.x - 20.0, _body.size.y - 12.0)
		_body.draw_colored_polygon(PackedVector2Array([c + Vector2(-8.0, -5.0), c + Vector2(8.0, -5.0), c + Vector2(0.0, 5.0)]), Access.soft_col)
