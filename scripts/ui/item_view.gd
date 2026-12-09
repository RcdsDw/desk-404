class_name ItemView
extends Control
## Icône d'un objet perdu, avec son nom en dessous.
## L'objet est une image du style V3 (`art/objets/`, produite par `dev/styles/v3_src/export_objets.py`) : les 75 objets
## (ids 0 à 59, objets de dossier 100 à 114) ont la leur. Une image absente est une erreur d'export (signalée une fois).
## Statique : aucun mouvement propre (seul le tapis porte l'objet). Le survol éclaircit l'icône et affiche le nom.
## Redessin uniquement quand l'état change (aucun _process).

signal pressed

## Images des objets. `NNN.png` : l'objet posé sur son ombre (256 px pour une case de 128) ; `NNN_b.png` : le même, brisé en
## deux ; `grand/NNN.png` : l'objet seul et centré (512 px), pour l'établi de l'Atelier.
const ART_DIR := "res://art/objets/"
## Côté de la case de l'image, en unités de l'icône. La case est centrée sur le centre de l'icône (60, 58) : la ligne de sol
## de l'objet tombe à y = 104, là où l'ancien dessin posait son ombre.
const ART_CELL := 128.0
enum { ART_NONE, ART_NORMAL, ART_BROKEN, ART_LARGE }

const TILT := 0.08
## Étiquette toujours affichée (étiqueteuse) : l'objet se tasse d'autant vers le haut de sa case, pour que son nom, même
## sur deux lignes, ne cache pas le bas de l'objet. Au survol seul, rien ne bouge.
const LABEL_ROOM := 0.88
const _ROOM_TOP := 6.0   # point fixe de ce tassement : le haut de la case visible sur le tapis

var item_id: int = 0:
	set(value):
		if value == item_id:
			return   # rien ne change : pas de redessin
		item_id = value
		_invalidate()
var dim: bool = false:
	set(value):
		if value == dim:
			return   # rien ne change : pas de redessin
		dim = value
		self_modulate = Color(1, 1, 1, 0.35 if dim else 1.0)
var show_label: bool = true:
	set(value):
		if value == show_label:
			return   # rien ne change : pas de redessin
		show_label = value
		queue_redraw()
var label_on_hover: bool = false:
	set(value):
		if value == label_on_hover:
			return   # rien ne change : pas de redessin
		label_on_hover = value
		queue_redraw()
var broken: bool = false:
	set(value):
		if value == broken:
			return   # rien ne change : pas de redessin
		broken = value
		_invalidate()
var special: bool = false:
	set(value):
		if value == special:
			return   # rien ne change : pas de redessin
		special = value
		_invalidate()
## Atelier : l'objet seul, centré dans la case, sans ombre au sol, dans une image deux fois plus fine (il y est agrandi).
var large: bool = false:
	set(value):
		if value == large:
			return   # rien ne change : pas de redessin
		large = value
		_invalidate()

## Flash de « mauvais objet » (0..1) : dessiné par l'ItemView, indépendant du survol (ne touche pas à `modulate`).
var flash: float = 0.0:
	set(value):
		if is_equal_approx(value, flash):
			return   # rien ne change : pas de redessin
		flash = value
		queue_redraw()

## Sans effet : servait à cuire en texture l'ancien dessin par code. Chaque objet est maintenant une image (1 quad), il n'y
## a plus rien à cuire. Gardé pour les appelants qui le règlent encore (le tapis du comptoir).
var bake_cache: bool = false

## Image de l'objet dans son état courant (null : image absente). Résolue au premier dessin après un changement.
var _art: Texture2D = null
var _art_kind: int = ART_NONE
var _art_dirty: bool = true
## Images courantes gardées en mémoire (les 12 objets du tapis changent à chaque âme : pas de rechargement) et chemins absents.
static var _art_cache: Dictionary = {}     # chemin -> Texture2D
static var _art_missing: Dictionary = {}   # chemin -> true
static var _glow_tex: ImageTexture

const LABEL_FS := 14
const LABEL_MAX_W := 128.0   # < 132 (pas minimal entre deux objets) : deux plaquettes voisines ne se touchent jamais
const LABEL_BOTTOM := 125.0  # le tapis découpe à y = 126 (bande de 122 px, objets posés à y = -4)
const LABEL_LINE := 16.0     # interligne : deux lignes de 14 px sans se toucher

var _hovering: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(120, 130)
	size = Vector2(120, 130)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# l'image est au double de la case : avec ses mipmaps, elle reste nette quand elle est réduite (tapis, classeur des dossiers)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_entered() -> void:
	_hovering = true   # léger éclaircissement dessiné dans _draw, rien ne bouge
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovering = false
	queue_redraw()


## Changement d'état de l'icône : l'image est à retrouver, redessin immédiat.
func _invalidate() -> void:
	_art_dirty = true
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()


func _draw() -> void:
	var tex := _art_texture()
	if tex != null:
		_draw_sprite(tex)
	_draw_overlay()


## Image de l'objet dans son état courant, ou null si elle manque (erreur déjà signalée par `_load_art`).
func _art_texture() -> Texture2D:
	if _art_dirty:
		_art_dirty = false
		_art = null
		_art_kind = ART_NONE
		if large:
			_art = _load_art("%sgrand/%03d.png" % [ART_DIR, item_id], false)
			_art_kind = ART_LARGE
		elif broken:
			_art = _load_art("%s%03d_b.png" % [ART_DIR, item_id], false)
			_art_kind = ART_BROKEN
		if _art == null:
			_art = _load_art("%s%03d.png" % [ART_DIR, item_id], true)
			_art_kind = ART_NORMAL if _art != null else ART_NONE
	return _art


## Charge une image d'objet ; null si elle n'existe pas (erreur signalée une seule fois par image). `keep` : elle reste en
## mémoire pour toute la session.
static func _load_art(path: String, keep: bool) -> Texture2D:
	if _art_cache.has(path):
		return _art_cache[path] as Texture2D
	if _art_missing.has(path):
		return null
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		_art_missing[path] = true
		push_error("ItemView : image d'objet absente (%s). Relancer dev/styles/v3_src/export_objets.py." % path)
	elif keep:
		_art_cache[path] = tex
	return tex


## Halo doux en UNE texture blanche, teintée au dessin : survol, flash d'erreur, objet de dossier.
## Plein au cœur puis fondu jusqu'au bord : il reste visible autour de l'objet, qui en cache le milieu.
static func _glow() -> ImageTexture:
	if _glow_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.3, 1.0, d)))
		_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


func _halo(c: Vector2, r: Vector2, col: Color) -> void:
	draw_texture_rect(_glow(), Rect2(c - r, r * 2.0), false, col)


## L'objet en image : un quad, plus un halo derrière lui quand il est survolé, refusé (flash) ou mis en valeur (dossier).
func _draw_sprite(tex: Texture2D) -> void:
	# étiquette toujours affichée : l'objet se tasse vers le haut (voir LABEL_ROOM) ; au survol seul, rien ne bouge
	var k: float = LABEL_ROOM if show_label and not label_on_hover and _art_kind != ART_LARGE else 1.0
	var top := Vector2(size.x * 0.5, _ROOM_TOP)
	var c := top + (Vector2(size.x * 0.5, 58.0) - top) * k
	# le halo entoure l'objet : au centre de la case dans l'Atelier, un peu plus bas quand l'objet est posé sur son ombre
	var gc := c if _art_kind == ART_LARGE else c + Vector2(0.0, 8.0 * k)
	if special:
		# objet de dossier : médaillon doré (halo et anneau en pointillé). Dans l'Atelier, l'anneau tient dans le carré
		# découpé en fragments (135 px de demi-côté pour une icône agrandie 2,6 fois) et passe autour de l'objet.
		var ring: float = (49.0 if _art_kind == ART_LARGE else 56.0) * k
		_halo(gc, Vector2(ring + 3.0, ring + 3.0), Color(Sketch.GOLD, 0.5))
		for i in 24:
			var a0: float = TAU * i / 24.0
			draw_arc(gc, ring, a0, a0 + TAU / 40.0, 4, Color(Sketch.GOLD, 0.8), 2.0, true)
	var tint := Color.WHITE
	if _hovering:
		_halo(gc, Vector2(62.0, 56.0) * k, Color(1.0, 0.98, 0.9, 0.55))
		tint = Color(1.1, 1.1, 1.07)
	if flash > 0.01:
		_halo(gc, Vector2(62.0, 56.0) * k, Color(Sketch.STAMP, 0.55 * flash))
		tint = Color(tint.r, tint.g * (1.0 - 0.35 * flash), tint.b * (1.0 - 0.35 * flash))
	# l'image brisée est déjà fendue et de travers ; sans elle, l'objet cassé est au moins penché
	var tilt: float = TILT if broken and _art_kind != ART_BROKEN else 0.0
	draw_set_transform(c, tilt, Vector2(k, k))
	draw_texture_rect(tex, Rect2(-ART_CELL * 0.5, -ART_CELL * 0.5, ART_CELL, ART_CELL), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Au-dessus de l'objet : son étiquette (le survol et le flash sont portés par `_draw_sprite`).
func _draw_overlay() -> void:
	if show_label:
		var label: String = ""
		if item_id >= 0 and item_id < ItemsData.ITEMS.size():
			label = ItemsData.ITEMS[item_id]["name"]
		elif item_id >= 100:
			label = _dossier_item_name(item_id)
		var la: float = (1.0 if _hovering else 0.0) if label_on_hover else 1.0
		if label != "" and la > 0.01:
			_draw_label(label, la)


## Étiquette sous l'objet : texte graphite 14 px (contraste ≥ 7:1) cerné d'un léger contour clair, 2 lignes au plus.
## Largeur bornée à LABEL_MAX_W (< 132) : deux étiquettes voisines (pas ≥ 132 px) ne se touchent jamais.
func _draw_label(label: String, alpha: float) -> void:
	var lines := label_lines(label)
	var rect := label_rect(lines, size.x)
	var halo := Color(Access.paper(Sketch.CREAM), alpha)
	var ink := Color(Access.text_col(Sketch.INK), alpha)
	if flash > 0.01:
		ink = Color(Sketch.STAMP.darkened(0.4), alpha)
	var y := rect.position.y + 3.0
	for ln: String in lines:
		y += LABEL_LINE
		var pos := Vector2(rect.position.x, y - 3.0)
		draw_string_outline(Ui.body, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, LABEL_FS, 4, halo)
		draw_string(Ui.body, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, LABEL_FS, ink)


static func label_lines(label: String) -> PackedStringArray:
	return Typewriter.wrap(Ui.body, label, LABEL_FS, LABEL_MAX_W - 8.0)


## Rectangle de la plaquette (dans le repère de l'objet), utilisé aussi par les tests.
static func label_rect(lines: PackedStringArray, item_w: float) -> Rect2:
	var w := 0.0
	for ln: String in lines:
		w = maxf(w, Ui.body.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS).x)
	w = minf(w + 8.0, LABEL_MAX_W)
	var h := lines.size() * LABEL_LINE + 6.0
	return Rect2((item_w - w) * 0.5, LABEL_BOTTOM - h, w, h)


func _dossier_item_name(id: int) -> String:
	var path := "res://scripts/data/dossiers_data.gd"
	if not ResourceLoader.exists(path):
		return ""
	var d = load(path)
	if d == null:
		return ""
	var r = d.by_id(id)
	if r is Dictionary:
		return Typewriter.strip_marks(str(r.get("item_name", "")))   # mots clés : jamais de crochets à l'écran
	return ""
