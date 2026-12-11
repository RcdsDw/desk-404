class_name RegistryView
extends Control
## Le Registre : toutes les notes de service reçues, les dernières âmes accueillies et, une fois l'étage Tubes ouvert, le
## carnet des mots de merci des capsules. Défile à la molette.

const TAB_NOTES := 0
const TAB_SOULS := 1
const TAB_WORDS := 2
const TAB_Y := 0.0
const LIST_TOP := 52.0
const TEXT_W := 770.0
## Carnet des mots de merci (ThanksData, Game.thanks_words) : deux colonnes de petits bleus collés chacun à sa place
## (l'ordre du carnet), les places vides en pointillés avec leur numéro au crayon.
const WORD_W := 404.0
const WORD_H := 84.0
const WORD_GAP := 14.0       # entre les deux colonnes
const WORD_PITCH := 94.0     # d'une rangée à la suivante
const WORD_HEAD := 46.0      # l'en-tête du carnet : une phrase, et le compte au crayon (le tampon une fois complet)
const WORD_FS := 21          # le mot, à la main (Caveat), deux lignes au plus
const WORD_LH := 21.0

## Mots de merci déjà vus au carnet (-1 : pas encore compté ; au premier compte, ceux de la partie chargée sont vus).
static var words_seen: int = -1

var _tab: int = TAB_NOTES
var _scroll: float = 0.0
var _content_h: float = 0.0
var _drawn_sig: int = -1
var _acc_version: int = -1
var _new_from: int = -1      # rang (dans Game.thanks_words) du premier mot « nouveau » pendant cette visite, -1 : aucun


func _init() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	Ui.kb_enable(self)   # ↑ ↓ défilent, ← → changent d'onglet ; le tapis ignore alors Espace et →
	visibility_changed.connect(_on_visibility)


## Le carnet des mots de merci a son onglet dès l'ouverture de l'étage Tubes (et le garde à la réincarnation).
static func words_open() -> bool:
	return not Game.thanks_words.is_empty() or Game.levels[Game.F_TUBES] >= 1


## Des mots de merci attendent d'être vus au carnet (Main met alors un point au bouton du Registre).
static func words_unread() -> bool:
	if words_seen < 0 or words_seen > Game.thanks_words.size():
		words_seen = Game.thanks_words.size()
	return Game.thanks_words.size() > words_seen


func _tab_count() -> int:
	return 3 if words_open() else 2


## À l'ouverture : s'il y a des mots nouveaux, le Registre s'ouvre sur le carnet, à la hauteur du premier.
func _on_visibility() -> void:
	if not is_visible_in_tree():
		_new_from = -1
		return
	if _tab >= _tab_count():
		_tab = TAB_NOTES
	if words_open() and words_unread():
		_tab = TAB_WORDS
		_scroll = _word_scroll(Game.thanks_words[words_seen])
	queue_redraw()


func _tab_rect(i: int) -> Rect2:
	return Rect2(i * 260.0, TAB_Y, 250.0, 38.0)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	# la liste (jusqu'à des centaines de notes, découpées en lignes à chaque dessin) ne se redessine que si elle change
	var sig := Game.memos_seen.size() * 1000000 + Game.recent_souls.size() * 1000 + Game.thanks_words.size()
	if sig != _drawn_sig or _acc_version != Access.version:   # (contraste élevé basculé : la liste suit)
		_drawn_sig = sig
		_acc_version = Access.version
		queue_redraw()
	# le carnet est sous les yeux : ses mots nouveaux sont vus (ils gardent « nouveau » jusqu'à la fermeture)
	if _tab == TAB_WORDS and words_unread():
		if _new_from < 0:
			_new_from = words_seen
		words_seen = Game.thanks_words.size()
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
				var t := clampi(_tab + (1 if dir.x > 0.0 else -1), 0, _tab_count() - 1)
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
			for i in _tab_count():
				if _tab_rect(i).has_point(event.position) and _tab != i:
					_tab = i
					_scroll = 0.0
					Audio.sfx("paper")


func _draw() -> void:
	var y := LIST_TOP - _scroll
	if _tab == TAB_NOTES:
		y = _draw_notes(y)
	elif _tab == TAB_SOULS:
		y = _draw_souls(y)
	else:
		y = _draw_words(y)
	_content_h = y + _scroll - LIST_TOP
	if _scroll < _content_h - (size.y - LIST_TOP) - 1.0:
		_draw_fade()   # la liste s'efface dans le papier : c'est le seul signe qu'il y a une suite (pas de phrase d'aide)
	if _scroll > 0.0:
		_draw_fade(true)   # et passe sous les onglets quand elle défile

	var ink := Access.ink_col
	for i in _tab_count():
		var r := _tab_rect(i)
		var sel := _tab == i
		# onglets : même dessin que ceux des Compétences et des Réglages (actif : crème, cerne lilas ; inactif : creux)
		Sketch.rrect(self, r, 9.0, Access.paper(Sketch.CREAM) if sel else Sketch.PAPER_DARK, Sketch.ACCENT if sel else Sketch.INK_SOFT, Access.line_w(2.6 if sel else 1.6), 210.0 + i, false)
		var label: String = ["Notes de service", "Âmes accueillies", "Mots de merci"][i]
		Sketch.title(self, label, Vector2(r.position.x, r.position.y + 25.0), 15, ink if sel else Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


## Bas de la liste fondu dans la feuille du cadre (même aplat, même grain que `Overlay._paint_frame`, la vue étant posée en
## `Ui.VIEW_RECT.position`) : la ligne coupée s'efface dans le papier, sans plaque visible. `top_side` : le haut de la
## liste défilée, qui s'efface sous les onglets.
func _draw_fade(top_side: bool = false) -> void:
	var top := size.y - 64.0
	var solid := size.y - 32.0
	var fill := Sketch.CREAM.lerp(Sketch.PAPER, 0.25)
	var grained := Sketch.detail >= 1
	if grained:
		fill = Color(minf(fill.r * Sketch.GRAIN_GAIN, 1.0), minf(fill.g * Sketch.GRAIN_GAIN, 1.0), minf(fill.b * Sketch.GRAIN_GAIN, 1.0))
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var clear := Color(fill, 0.0)
	var bands := [[top, solid, clear, fill], [solid, size.y, fill, fill]]
	if top_side:
		bands = [[0.0, LIST_TOP - 12.0, fill, fill], [LIST_TOP - 12.0, LIST_TOP + 6.0, fill, clear]]
	for band: Array in bands:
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


# --- Carnet des mots de merci ------------------------------------------------------

## Place du mot `i` dans le carnet, en coordonnées du carnet (0 : haut de son en-tête, sans défilement).
static func word_rect(i: int) -> Rect2:
	var col := i % 2
	var row := int(i / 2.0)
	return Rect2(col * (WORD_W + WORD_GAP), WORD_HEAD + row * WORD_PITCH, WORD_W, WORD_H)


## Hauteur du carnet entier (en-tête et toutes les rangées).
static func words_height() -> float:
	return WORD_HEAD + ceilf(ThanksData.count() / 2.0) * WORD_PITCH


## Défilement qui montre la place du mot `idx` (sa rangée un peu sous le haut de la liste).
func _word_scroll(idx: int) -> float:
	return clampf(word_rect(idx).position.y - 60.0, 0.0, maxf(0.0, words_height() - (size.y - LIST_TOP)))


## Phrases d'en-tête du carnet : vide, en cours, complet (à côté du tampon « Collection complète »).
const WORDS_HEADS := [
	"Aucun mot pour l'instant. Chaque capsule des Tubes en apporte un.",
	"Un mot par capsule ouverte, collé à sa place.",
	"Carnet complet : chaque capsule vaut une demi-minute de production de plus.",
]
const WORDS_STAMP := "Collection complète"


static func words_head() -> String:
	if Game.thanks_words.is_empty():
		return WORDS_HEADS[0]
	return WORDS_HEADS[2] if Game.thanks_complete() else WORDS_HEADS[1]


func _draw_words(y: float) -> float:
	var have := Game.thanks_words
	var total := ThanksData.count()
	Sketch.text(self, words_head(), Vector2(0.0, y + 26.0), 19, Access.soft_col)
	if Game.thanks_complete():
		var red: Color = Access.alert_col if Access.high_contrast else Sketch.STAMP
		Sketch.stamp(self, WORDS_STAMP, Vector2(size.x - 124.0, y + 21.0), 18, red, -0.06)
	elif not have.is_empty():
		draw_string(Ui.hand, Vector2(size.x - 214.0, y + 28.0), "%d sur %d" % [have.size(), total], HORIZONTAL_ALIGNMENT_RIGHT, 200.0, 24, Access.soft_col)
	for i in total:
		var r := word_rect(i)
		r.position.y += y
		if r.end.y < -8.0 or r.position.y > size.y + 8.0:
			continue
		var at := have.find(i)
		if at < 0:
			_draw_word_gap(r, i)
		else:
			_draw_word(r, i, _new_from >= 0 and at >= _new_from)
	return y + words_height()


## Une place vide : pointillés et numéro au crayon.
func _draw_word_gap(r: Rect2, i: int) -> void:
	var col := Color(Sketch.INK_SOFT, 0.4)
	var b := r.grow(-3.0)
	for side: Array in [[b.position, Vector2(b.end.x, b.position.y)], [Vector2(b.end.x, b.position.y), b.end],
			[b.end, Vector2(b.position.x, b.end.y)], [Vector2(b.position.x, b.end.y), b.position]]:
		draw_dashed_line(side[0], side[1], col, Access.line_w(1.4), 7.0)
	draw_string(Ui.hand, Vector2(r.position.x, r.get_center().y + 8.0), "n° %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color(Access.soft_col, 0.7))


## Un mot collé : petit bleu un peu de travers, tenu par un ruban (lilas pour un mot nouveau), le mot à la main et sa
## signature à droite.
func _draw_word(r: Rect2, i: int, fresh: bool) -> void:
	var w := ThanksData.word(i)
	var c := r.get_center()
	var tilt := Sketch.noise(float(i) * 1.7, 3) * 0.03
	var box := Rect2(-r.size * 0.5, r.size)
	draw_set_transform(c, tilt, Vector2.ONE)
	Sketch.rrect(self, Rect2(box.position + Vector2(2.0, 3.0), box.size), 5.0, Color(Sketch.SHADOW, 0.12), Sketch.CLEAR, 0.0, 300.0 + i, false)
	Sketch.rrect(self, box, 5.0, Access.paper(CapsuleTray.slip_paper()), Sketch.INK, Access.line_w(1.6), 340.0 + i)
	var x := box.position.x + 14.0
	var inner := box.size.x - 28.0
	var ty := box.position.y + 28.0
	for ln: String in Typewriter.wrap(Ui.hand, String(w["text"]), WORD_FS, inner):
		draw_string(Ui.hand, Vector2(x, ty), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_FS, Access.ink_col)
		ty += WORD_LH
	var from := "— %s" % w["from"]
	var base := box.end.y - 12.0
	Sketch.text(self, from, Vector2(x, base), Sketch.fit_size(Ui.body, from, 16, inner - 70.0, 12), Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, inner)
	if fresh:
		draw_string(Ui.hand, Vector2(x, base), "nouveau", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Access.accent_col)
	# le ruban adhésif, à cheval sur le haut du papier
	draw_set_transform(c + Vector2(0.0, box.position.y).rotated(tilt), tilt - 0.05 + Sketch.noise(float(i), 5) * 0.08, Vector2.ONE)
	draw_rect(Rect2(-27.0, -7.0, 54.0, 14.0), Color(Sketch.ACCENT if fresh else Sketch.GOLD, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
