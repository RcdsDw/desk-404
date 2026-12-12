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
## Étiqueteuse : le nom de chaque objet reste écrit sous lui sur le tapis (`label_tape`), sur une étiquette à bagage en
## kraft nouée à l'objet par une ficelle, à l'encre (choisie par l'utilisateur le 11 déc. 2026 ; le ruban, la craie et le
## pense-bête sont retirés). Quand la pince l'emporte, l'étiquette reste nouée à lui et pend sous lui (HangingTag).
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
## Tassement imposé (> 0) : la copie d'un objet du tapis qui s'envole (ItemFlight.make_copy) garde celui de l'objet (son
## étiquette, s'il en a une, lui est nouée à part : HangingTag) ; sinon il suit l'étiquette (`room_k`).
var room_override: float = -1.0
## Étiqueteuse : le nom reste affiché sous l'objet, sur son étiquette kraft, au lieu du nom écrit au survol. Réglé par le
## tapis (`Counter._apply_labels`).
var label_tape: bool = false:
	set(value):
		if value == label_tape:
			return   # rien ne change : pas de redessin
		label_tape = value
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
## Étiqueteuse, sur le tapis : tout ce qui est dessiné (ombre portée comprise) tient entre y = ETIQ_TOP et LABEL_BOTTOM,
## dans LABEL_MAX_W autour du milieu de l'objet ; deux lignes au plus, lettres jamais réduites. De travers, un bord monte
## ou descend d'au plus ETIQ_RISE px de son milieu à ses bouts (les longues étiquettes penchent moins, les plus hautes
## encore moins : elles n'ont que la place qui leur reste).
const ETIQ_TOP := 82.0
const ETIQ_RISE := 1.6
const ETIQ_LINE := 17.0                  # interligne des lettres de LABEL_FS px : 1,2 fois leur taille
## Étiquette à bagage (« kraft ») : le kraft des chemises de dossier, coins coupés côté œillet, œillet renforcé, ficelle
## de coton écru nouée à l'objet ; le nom à l'encre, en lettres de LABEL_FS px, une ligne de plus tous les ETIQ_LINE px.
## Le bout des jambages descend dans l'ombre douce du bord bas : encre presque noire, contraste ≥ 4,5:1 jusque-là.
const KRAFT := Color("#dcbe9c")          # le kraft des chemises de dossier (Sketch.WOOD_LIGHT), à peine éclairci
const KRAFT_INK := Color("#28211e")      # encre brun noir (l'encre du jeu, Access.ink_col, n'atteint pas 4,5:1 sur le kraft)
const KRAFT_INK_HC := Color("#25201e")   # en contraste élevé, sur un kraft plus clair
const KRAFT_H := 21.0                    # une ligne ; une de plus : ETIQ_LINE
const KRAFT_BASE := 14.5                 # ligne de base de la première ligne, sous le bord haut
const KRAFT_LEFT := 16.0                 # du bord gauche (côté œillet) à la première lettre
const KRAFT_PAD := 6.0                   # après la dernière lettre
const KRAFT_WRAP := 98.0                 # largeur de texte : étiquette de 120 px au plus
const KRAFT_CUT := 5.0                   # les deux coins coupés côté œillet
const KRAFT_EYE := Vector2(8.0, 10.5)    # centre de l'œillet, depuis le coin haut gauche
const KRAFT_EYE_R := 4.3                 # son renfort de papier clair
const KRAFT_HOLE_R := 2.0                # le trou, où l'on voit le tapis
const KRAFT_RING := Color("#e6d1b7")     # renfort : kraft éclairci de crème
const KRAFT_RING_EDGE := Color("#99817a")
const KRAFT_HOLE := Color("#5d5970")     # le caoutchouc du tapis, dans l'ombre du trou
const KRAFT_TILT := 2.6                  # de travers, d'au plus 2,6°...
const KRAFT_SHIFT := 3.0                 # ... et décalée d'au plus 3 px d'un côté ou de l'autre
const KRAFT_DROP := Vector2(1.2, 1.8)    # ombre portée violette : elle est posée à plat sur le tapis
const KRAFT_DROP_A := 0.30
const KRAFT_FLASH := Color("#f2cdbf")    # mauvais objet : le kraft rosit en s'éclaircissant (l'encre ne bouge pas)
const TWINE := Color("#e5d1b7")          # ficelle de coton écru (crème mêlée de bois, celle des chemises de dossier)
const TWINE_DARK := Color("#8f7f83")     # son ombre, qui la détache du tapis
const TWINE_W := 1.3
const TWINE_DARK_W := 2.6
const TWINE_TIE := Vector2(60.0, 96.0)   # où elle passe sous l'objet (repère de l'objet à pleine taille, avant tassement)
const GROUND_Y := 104.0                  # la ligne de sol de l'objet (repère de l'objet à pleine taille, avant tassement)

var _hovering: bool = false
## Étiquette de l'objet, calculée une fois (`_etiquette_layout`) : [objet, largeur, nom] et ce qui en découle (lignes,
## forme).
var _etiq_key: Array = []
var _etiq_layout: Dictionary = {}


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
	if show_label and label_tape:
		_draw_twine()   # la ficelle de l'étiquette passe sous l'objet : dessinée avant lui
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


## De combien l'objet se tasse vers le haut de sa case : 1 (pas du tout), LABEL_ROOM sous une étiquette toujours affichée.
func room_k() -> float:
	if room_override > 0.0:
		return room_override
	return LABEL_ROOM if show_label and not label_on_hover and _art_kind != ART_LARGE else 1.0


## Où tombe le point `p` du dessin à pleine taille (repère de l'ItemView) une fois l'objet tassé (`room_k`).
func room_point(p: Vector2) -> Vector2:
	var top := Vector2(size.x * 0.5, _ROOM_TOP)
	return top + (p - top) * room_k()


## L'objet en image : un quad, plus un halo derrière lui quand il est survolé, refusé (flash) ou mis en valeur (dossier).
func _draw_sprite(tex: Texture2D) -> void:
	# étiquette toujours affichée : l'objet se tasse vers le haut (voir LABEL_ROOM) ; au survol seul, rien ne bouge
	var k := room_k()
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
		var label := _label_text()
		var la: float = (1.0 if _hovering else 0.0) if label_on_hover and not label_tape else 1.0
		if label != "" and la > 0.01:
			if label_tape:
				_draw_kraft(label, la)
			else:
				_draw_label(label, la)


## Le nom de l'objet : celui d'ItemsData, ou pour un objet de dossier (id ≥ 100) celui de DossiersData.
func _label_text() -> String:
	if item_id >= 0 and item_id < ItemsData.ITEMS.size():
		return ItemsData.ITEMS[item_id]["name"]
	if item_id >= 100:
		return _dossier_item_name(item_id)
	return ""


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


## Le nom en lignes de `wrap` px au plus ; sur deux lignes, coupé là où elles sont le plus égales (« Moulin à vent / en
## papier », pas « Moulin à vent en / papier »).
static func _balanced_lines(font: Font, fs: int, wrap: float, label: String) -> PackedStringArray:
	var lines := Typewriter.wrap(font, label, fs, wrap)
	if lines.size() != 2:
		return lines
	var words := (lines[0] + " " + lines[1]).split(" ")
	var best_w := INF
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		var w := maxf(font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x,
				font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if w <= wrap and w < best_w:
			best_w = w
			lines = PackedStringArray([a, b])
	return lines


static func _text_w(s: String) -> float:
	return Ui.body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS).x


# --- Étiqueteuse : l'étiquette kraft (choisie le 11 déc. 2026) ------------------------------------------------------------

## Lignes du nom sur l'étiquette : deux au plus, de KRAFT_WRAP px au plus, coupées là où elles sont le plus égales.
static func etiquette_lines(label: String) -> PackedStringArray:
	return _balanced_lines(Ui.body, LABEL_FS, KRAFT_WRAP, label)


## Couleurs de l'étiquette : {"paper" (le kraft), "ink" (les lettres)}. `red` (flash d'erreur, 0..1) : le kraft rosit en
## s'éclaircissant, l'encre ne bouge pas. En contraste élevé : kraft plus clair, encre plus sombre. Contrastes (bout des
## jambages, daltonismes ; le kraft sur la bande du tapis, de jour comme de nuit) : dev/a11y_test.
static func etiquette_colors(red: float = 0.0) -> Dictionary:
	var hc := Access.high_contrast
	var kraft := KRAFT.lerp(Sketch.CREAM, 0.3) if hc else KRAFT
	return {"paper": kraft.lerp(KRAFT_FLASH, 0.7 * clampf(red, 0.0, 1.0)), "ink": KRAFT_INK_HC if hc else KRAFT_INK}


## Ce que couvre l'étiquette de l'objet `id` sous une icône large de `item_w` (repère de l'objet ; ombre portée comprise ;
## la ficelle, qui monte sous l'objet, n'en fait pas partie) : tests.
static func etiquette_rect(label: String, item_w: float, id: int) -> Rect2:
	return kraft_shape(etiquette_lines(label), item_w, id)["rect"]


## Contour `rel` (autour de son centre) tourné de `ang` et posé sous l'objet : son bas (ombre portée `drop` comprise) touche
## LABEL_BOTTOM, son milieu est décalé de `shift` sans sortir de LABEL_MAX_W. {"center", "poly", "rect" (ombre comprise)}.
static func _place(rel: PackedVector2Array, ang: float, item_w: float, drop: Vector2, shift: float) -> Dictionary:
	var rot := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in rel:
		var q := p.rotated(ang)
		rot.append(q)
		lo = lo.min(q)
		hi = hi.max(q)
	var half := LABEL_MAX_W * 0.5
	var c := Vector2(clampf(item_w * 0.5 + shift, item_w * 0.5 - half - lo.x, item_w * 0.5 + half - hi.x - drop.x),
			LABEL_BOTTOM - drop.y - hi.y)
	var poly := PackedVector2Array()
	for q: Vector2 in rot:
		poly.append(q + c)
	return {"center": c, "poly": poly, "rect": Rect2(c + lo, hi - lo + drop)}


## Inclinaison (radians) d'une étiquette large de `w` et haute de `h` (ombre portée comprise) : du côté et de 50 à 100 %
## de `max_deg` selon la graine `sd`, sans qu'un bord monte de plus de ETIQ_RISE px de son milieu à ses bouts, ni que
## l'étiquette penchée sorte de la place qu'elle a (de ETIQ_TOP à LABEL_BOTTOM).
static func _tilt(sd: float, w: float, h: float, max_deg: float) -> float:
	var rise := clampf((LABEL_BOTTOM - ETIQ_TOP - h) * 0.5 - 0.1, 0.0, ETIQ_RISE)
	var t := minf(deg_to_rad(max_deg), asin(minf(rise * 2.0 / maxf(w, 1.0), 1.0)))
	return (1.0 if Sketch.noise(sd, 0) >= 0.0 else -1.0) * t * (0.5 + absf(Sketch.noise(sd, 1)))


## L'étiquette kraft de l'objet `id`, une ligne du nom par ETIQ_LINE : {"poly" (contour tourné), "center", "angle",
## "size" (avant rotation), "rect", "eye" (centre de l'œillet)}. Inclinaison et décalage viennent de l'id : un objet a
## toujours la même étiquette.
static func kraft_shape(lines: PackedStringArray, item_w: float, id: int) -> Dictionary:
	var text_w := 0.0
	for ln: String in lines:
		text_w = maxf(text_w, _text_w(ln))
	var sz := Vector2(text_w + KRAFT_LEFT + KRAFT_PAD, KRAFT_H + ETIQ_LINE * maxi(lines.size() - 1, 0))
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var rel := PackedVector2Array([Vector2(-hx + KRAFT_CUT, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx + KRAFT_CUT, hy),
			Vector2(-hx, hy - KRAFT_CUT), Vector2(-hx, -hy + KRAFT_CUT)])
	var sd := float(id) * 1.618 + 3.1
	var ang := _tilt(sd, sz.x, sz.y + KRAFT_DROP.y, KRAFT_TILT)
	var placed := _place(rel, ang, item_w, KRAFT_DROP, Sketch.noise(sd, 2) * 2.0 * KRAFT_SHIFT)
	var c: Vector2 = placed["center"]
	return {"poly": placed["poly"], "center": c, "angle": ang, "size": sz, "rect": placed["rect"],
			"eye": c + (Vector2(-hx, -hy) + KRAFT_EYE).rotated(ang)}


## L'étiquette de cet objet : la forme de `kraft_shape`, plus "lines" (le nom en lignes). Calculée une fois par objet,
## largeur et nom : un objet du tapis se redessine au survol et au flash d'erreur, sans que rien de cela change.
func _etiquette_layout(label: String) -> Dictionary:
	var key := [item_id, size.x, label]
	if key == _etiq_key:
		return _etiq_layout
	_etiq_key = key
	var lines := etiquette_lines(label)
	_etiq_layout = kraft_shape(lines, size.x, item_id)
	_etiq_layout["lines"] = lines
	return _etiq_layout


## L'étiquette telle qu'elle est dessinée sous cet objet ({} s'il n'en a pas) : la pince qui l'emporte la garde nouée à
## lui (HangingTag part de là, à la même place).
func etiquette_layout() -> Dictionary:
	var label := _label_text() if show_label and label_tape else ""
	return {} if label == "" else _etiquette_layout(label)


## Où la ficelle de l'étiquette passe sous l'objet (repère de l'objet, tassement compris) : il la cache.
func twine_tie() -> Vector2:
	return room_point(TWINE_TIE + Vector2(Sketch.noise(float(item_id) * 1.618, 9) * 10.0, 0.0))


## Étiquette à bagage : le kraft, son œillet renforcé (on voit le tapis par le trou), le nom à l'encre. Le flash d'erreur
## rosit le kraft. La ficelle est dessinée avant l'objet (`_draw_twine`).
func _draw_kraft(label: String, alpha: float) -> void:
	paint_kraft(self, _etiquette_layout(label), etiquette_colors(flash), alpha)


## L'étiquette de forme `s` (`_etiquette_layout`) dessinée dans `ci`, dans le repère de l'objet : ombre violette portée,
## kraft grainé (volume V3) cerné d'encre, œillet renforcé, le nom à l'encre. Sert à l'objet du tapis et à son étiquette
## pendue dans la pince (HangingTag), qui sont ainsi le même dessin.
static func paint_kraft(ci: CanvasItem, s: Dictionary, cols: Dictionary, alpha: float) -> void:
	var poly: PackedVector2Array = s["poly"]
	var under := PackedVector2Array()
	for p: Vector2 in poly:
		under.append(p + KRAFT_DROP)
	Sketch.shape(ci, under, Color(Sketch.SHADOW, KRAFT_DROP_A * alpha), Sketch.CLEAR, 0.0, 0.0, 0.0, true, false)
	Sketch.shape(ci, poly, Color(cols["paper"] as Color, alpha), Color(Access.ink_col, alpha), Access.line_w(1.2), 0.0)
	var eye: Vector2 = s["eye"]
	ci.draw_circle(eye, KRAFT_EYE_R, Color(KRAFT_RING, alpha))
	ci.draw_arc(eye, KRAFT_EYE_R, 0.0, TAU, 16, Color(KRAFT_RING_EDGE, alpha), 1.0, true)
	ci.draw_circle(eye, KRAFT_HOLE_R, Color(KRAFT_HOLE, alpha))
	var sz: Vector2 = s["size"]
	var ink := Color(cols["ink"] as Color, alpha)
	ci.draw_set_transform(s["center"], s["angle"])
	var pos := Vector2(-sz.x * 0.5 + KRAFT_LEFT, -sz.y * 0.5 + KRAFT_BASE)
	for ln: String in s["lines"]:
		ci.draw_string(Ui.body, pos, ln, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS, ink)
		pos.y += ETIQ_LINE
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## La ficelle de l'étiquette kraft : elle quitte l'œillet vers le haut et passe sous l'objet (dessinée avant lui : il la
## cache).
func _draw_twine() -> void:
	var label := _label_text()
	if label != "":
		paint_twine(self, twine_points(_etiquette_layout(label)["eye"], twine_tie()))


## La ficelle, de l'œillet `a` jusque sous l'objet en `b` : une courbe (13 points). `slack` 1 : posée sur le tapis, elle
## remonte en boucle ; vers 0, elle se tend (l'étiquette pend sous l'objet, HangingTag).
static func twine_points(a: Vector2, b: Vector2, slack: float = 1.0) -> PackedVector2Array:
	var c1 := a + Vector2(-3.0, -11.0) * slack + (b - a) * (0.3 * (1.0 - slack))
	var c2 := b + Vector2(-10.0, 5.0) * slack + (a - b) * (0.3 * (1.0 - slack))
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var u := 1.0 - t
		pts.append(a * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + b * (t * t * t))
	return pts


## La ficelle dessinée dans `ci` : ombre sombre dessous, coton écru dessus.
static func paint_twine(ci: CanvasItem, pts: PackedVector2Array) -> void:
	ci.draw_polyline(pts, TWINE_DARK, TWINE_DARK_W, true)
	ci.draw_polyline(pts, TWINE, TWINE_W, true)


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
