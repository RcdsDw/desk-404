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
## Tassement imposé (> 0) : la copie d'un objet du tapis qui s'envole (ItemFlight.make_copy) garde celui de l'objet, sans
## son étiquette ; sinon il suit l'étiquette (`room_k`).
var room_override: float = -1.0
## Étiqueteuse : le nom est un bout de ruban d'étiqueteuse collé sous l'objet (voir `_draw_tape`), au lieu du nom écrit.
## Réglé par le tapis (`Counter._apply_labels`).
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
## Ruban d'étiqueteuse : un bout par ligne (2 au plus), lettres de LABEL_FS px embossées. Couleurs : `tape_colors()`.
const TAPE_H := 18.0         # hauteur du ruban : lettres de 14 px, accents et jambages compris
const TAPE_BASE := 13.2      # ligne de base des lettres sous le bord haut du ruban
const TAPE_PAD := 6.0        # ruban laissé avant la première lettre et après la dernière
const TAPE_WRAP := 106.0     # largeur de texte d'un bout : ruban de 118 px au plus, voisins séparés d'au moins 14 px
const TAPE_GAP := 1.0        # entre deux bouts empilés
const TAPE_RISE := 1.6       # de travers : un bout monte ou descend d'au plus 1,6 px de son milieu à ses bouts...
const TAPE_TILT := 2.8       # ... et jamais de plus de 2,8° (les bouts courts)
const TAPE_CUT := 3.0        # biais de la coupe aux deux bouts, en pixels (moins que TAPE_PAD : les lettres restent sur le ruban)
const TAPE_SHIFT := 3.0      # décalage horizontal d'un bout, d'un côté ou de l'autre
const TAPE_DROP := Vector2(1.0, 1.5)   # ombre portée violette : le ruban est collé à plat sur le tapis
const TAPE_DROP_A := 0.32
const TAPE_RELIEF := Vector2(0.6, 0.9)  # flanc des lettres en relief (la lumière vient du haut à gauche)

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
		var label: String = ""
		if item_id >= 0 and item_id < ItemsData.ITEMS.size():
			label = ItemsData.ITEMS[item_id]["name"]
		elif item_id >= 100:
			label = _dossier_item_name(item_id)
		var la: float = (1.0 if _hovering else 0.0) if label_on_hover and not label_tape else 1.0
		if label != "" and la > 0.01:
			if label_tape:
				_draw_tape(label, la)
			else:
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


## Étiqueteuse : chaque ligne du nom est un bout de ruban collé de travers sous l'objet, coupé en biais aux deux bouts, aux
## lettres claires en relief (flanc sombre en bas à droite). Bande pleine cernée d'encre, ombre violette portée ; le flash
## d'erreur tire la bande vers la brique.
func _draw_tape(label: String, alpha: float) -> void:
	var cols := tape_colors(flash)
	var band: Color = cols[0]
	var face := Color(cols[1] as Color, alpha)
	var low := Color(band.darkened(0.55), 0.9 * alpha)
	var drop := Color(Sketch.SHADOW, TAPE_DROP_A * alpha)
	var edge := Color(Access.ink_col, alpha)
	for s: Dictionary in tape_strips(tape_lines(label), size.x, item_id):
		var poly: PackedVector2Array = s["poly"]
		var under := PackedVector2Array()
		for p in poly:
			under.append(p + TAPE_DROP)
		Sketch.shape(self, under, drop, Sketch.CLEAR, 0.0, 0.0, 0.0, true, false)
		Sketch.shape(self, poly, Color(band, alpha), edge, Access.line_w(1.2), 0.0)
		var sz: Vector2 = s["size"]
		var pos := Vector2(-sz.x * 0.5 + TAPE_PAD, -sz.y * 0.5 + TAPE_BASE)
		draw_set_transform(s["center"], s["angle"])
		draw_string(Ui.body, pos + TAPE_RELIEF, s["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS, low)
		draw_string(Ui.body, pos, s["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS, face)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Couleurs du ruban : [bande, lettres]. La sarcelle du tapis très assombrie, lettres crème ; en contraste élevé, bande plus
## sombre et lettres blanches. `red` (flash d'erreur, 0..1) tire la bande vers la brique sombre. Contrastes mesurés par
## dev/a11y_test (daltonismes compris).
static func tape_colors(red: float = 0.0) -> Array:
	var band := Sketch.TEAL.darkened(0.60 if Access.high_contrast else 0.48)
	if red > 0.01:
		band = band.lerp(Sketch.STAMP.darkened(0.45), clampf(red, 0.0, 1.0))
	return [band, Sketch.WHITE if Access.high_contrast else Sketch.CREAM]


## Lignes du ruban. Un nom qui tient sur deux bouts est coupé là où ils sont le plus égaux (« Moulin à vent / en papier »,
## pas « Moulin à vent en / papier »).
static func tape_lines(label: String) -> PackedStringArray:
	var lines := Typewriter.wrap(Ui.body, label, LABEL_FS, TAPE_WRAP)
	if lines.size() != 2:
		return lines
	var words := (lines[0] + " " + lines[1]).split(" ")
	var best_w := INF
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		var w := maxf(_text_w(a), _text_w(b))
		if w <= TAPE_WRAP and w < best_w:
			best_w = w
			lines = PackedStringArray([a, b])
	return lines


static func _text_w(s: String) -> float:
	return Ui.body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS).x


## Bouts de ruban de l'objet `id` sous une icône large de `item_w` (repère de l'objet), de haut en bas, un par ligne :
## {"text", "center", "angle" (radians), "size" (avant rotation), "poly" (les 4 coins, tournés)}. Inclinaison, biais des
## coupes et décalage viennent de l'id : un objet a toujours le même ruban. Le bout du bas touche LABEL_BOTTOM (ombre
## comprise) ; celui du dessus penche du même côté, posé à TAPE_GAP px de lui au plus près. Tout tient dans LABEL_MAX_W.
static func tape_strips(lines: PackedStringArray, item_w: float, id: int) -> Array:
	var out: Array = []
	var side := 1.0 if Sketch.noise(float(id) * 1.618, 0) >= 0.0 else -1.0
	for k in range(lines.size() - 1, -1, -1):
		var text: String = lines[k]
		var sd := float(id) * 1.618 + float(k) * 7.3
		var sz := Vector2(_text_w(text) + TAPE_PAD * 2.0, TAPE_H)
		var tilt := minf(deg_to_rad(TAPE_TILT), asin(minf(TAPE_RISE * 2.0 / sz.x, 1.0)))
		var ang := side * tilt * (0.55 + 0.9 * absf(Sketch.noise(sd, 1)))   # de 55 à 100 % de l'inclinaison permise
		var cut_l := Sketch.noise(sd, 3) * 2.0 * TAPE_CUT
		var cut_r := Sketch.noise(sd, 4) * 2.0 * TAPE_CUT
		var hx := sz.x * 0.5
		var hy := sz.y * 0.5
		var rel := PackedVector2Array([Vector2(-hx + maxf(cut_l, 0.0), -hy), Vector2(hx - maxf(cut_r, 0.0), -hy),
				Vector2(hx - maxf(-cut_r, 0.0), hy), Vector2(-hx + maxf(-cut_l, 0.0), hy)])
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for i in rel.size():
			rel[i] = rel[i].rotated(ang)
			lo = lo.min(rel[i])
			hi = hi.max(rel[i])
		# décalage de côté, sans sortir de LABEL_MAX_W (ombre comprise)
		var half := LABEL_MAX_W * 0.5
		var cx := clampf(item_w * 0.5 + Sketch.noise(sd, 2) * 2.0 * TAPE_SHIFT, item_w * 0.5 - half - lo.x,
				item_w * 0.5 + half - hi.x - TAPE_DROP.x)
		var cy := LABEL_BOTTOM - TAPE_DROP.y - hi.y
		if not out.is_empty():
			cy = _tape_above(rel, cx, out[0]["poly"])
		var poly := PackedVector2Array()
		for p in rel:
			poly.append(p + Vector2(cx, cy))
		out.push_front({"text": text, "center": Vector2(cx, cy), "angle": ang, "size": sz, "poly": poly})
	return out


## Hauteur du centre d'un bout (coins `rel` autour de son centre, en x = `cx`) posé juste au-dessus du bout `below` : son
## bord bas reste à TAPE_GAP px du bord haut de l'autre, là où ils se font face (les bords sont droits : on compare aux bouts).
static func _tape_above(rel: PackedVector2Array, cx: float, below: PackedVector2Array) -> float:
	var a := rel[3] + Vector2(cx, 0.0)   # bord bas du bout du dessus (centre à y = 0)
	var b := rel[2] + Vector2(cx, 0.0)
	var c := below[0]                    # bord haut du bout du dessous
	var d := below[1]
	var cy := INF
	for x: float in [a.x, b.x, c.x, d.x]:
		if x >= maxf(a.x, c.x) - 0.01 and x <= minf(b.x, d.x) + 0.01:
			var y_top := c.y + (x - c.x) * (d.y - c.y) / (d.x - c.x)
			var y_bot := a.y + (x - a.x) * (b.y - a.y) / (b.x - a.x)
			cy = minf(cy, y_top - y_bot - TAPE_GAP)
	if cy == INF:
		cy = minf(c.y, d.y) - TAPE_GAP - maxf(a.y, b.y)
	return cy


## Rectangle couvert par les bouts de ruban (ombre portée comprise), dans le repère de l'objet : pour les tests.
static func tape_rect(strips: Array) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for s: Dictionary in strips:
		for p: Vector2 in s["poly"]:
			lo = lo.min(p)
			hi = hi.max(p + TAPE_DROP)
	return Rect2(lo, hi - lo)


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
