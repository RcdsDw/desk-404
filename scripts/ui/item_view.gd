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
## Étiqueteuse : comment le nom de chaque objet reste écrit sous lui sur le tapis (`label_tape`). Le ruban d'étiqueteuse
## est refusé (11 déc. 2026 : « je n'aime pas les rubans pour les noms des objets, surtout la couleur ») ; trois styles à
## choisir sur captures, le premier par défaut :
##   "kraft"      une étiquette à bagage en kraft, nouée à l'objet par une ficelle, le nom écrit à l'encre ;
##   "craie"      le nom écrit à la craie à même le caoutchouc du tapis, un léger liseré sombre autour des lettres ;
##   "pensebete"  un pense-bête jaune pâle collé sur le tapis, le nom au stylo bleu, le coin du bas qui rebique ;
##   "ruban"      l'ancien ruban d'étiqueteuse (sarcelle sombre, lettres crème), gardé pour comparer.
## Lu au dessin (un changement se voit au prochain redessin). La variable d'environnement DESK404_ETIQUETTE (un de ces
## mots) l'impose au lancement : tests et captures.
const ETIQUETTES := ["kraft", "craie", "pensebete", "ruban"]
static var etiquette: String = OS.get_environment("DESK404_ETIQUETTE") \
		if OS.get_environment("DESK404_ETIQUETTE") in ETIQUETTES else "kraft"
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
## Étiqueteuse : le nom reste affiché sous l'objet, dans le style `etiquette` (étiquette kraft, craie, pense-bête ou
## ruban), au lieu du nom écrit au survol. Réglé par le tapis (`Counter._apply_labels`).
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
## Commun aux styles de l'étiqueteuse : tout ce qui est dessiné (ombre et liseré compris) tient entre y = ETIQ_TOP et
## LABEL_BOTTOM, dans LABEL_MAX_W autour du milieu de l'objet ; deux lignes au plus, lettres jamais réduites. De travers,
## un bord monte ou descend d'au plus ETIQ_RISE px de son milieu à ses bouts (les longues étiquettes penchent moins, les
## plus hautes encore moins : elles n'ont que la place qui leur reste).
const ETIQ_TOP := 82.0
const ETIQ_RISE := 1.6
const ETIQ_LINE := 17.0                  # interligne des lettres de LABEL_FS px (kraft, pense-bête) : 1,2 fois leur taille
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
## Craie : le nom écrit à la craie sur le caoutchouc, sans support, en écriture manuscrite (Caveat) ; un liseré sombre
## (l'ombre violette) autour des lettres les détache de la bande et de ses joints clairs (sans lui : 2,2:1).
const CRAIE := Color("#f4eee3")
const CRAIE_FS := 18                     # Caveat 18 px : la hauteur d'x (7 px) des lettres de 14 px des deux autres styles
const CRAIE_LINE := 17.0                 # 1,2 fois ces 14 px
const CRAIE_ASC := 16.0                  # Caveat 18 px, mesuré : les capitales accentuées montent à 16 px de la ligne de base
const CRAIE_DESC := 5.0                  # ... et les jambages descendent à 5 px
const CRAIE_WRAP := 116.0
const CRAIE_HALO := 4                    # liseré : épaisseur du contour des lettres (px), la moitié déborde
const CRAIE_HALO_A := 0.8
const CRAIE_BOLD := 1                    # la craie appuyée : contour de craie qui épaissit le trait fin de Caveat
const CRAIE_TILT := 2.0
const CRAIE_FLASH := Color("#fbe3dc")    # mauvais objet : la craie rosit
## Pense-bête : jaune pâle, collé à plat sur le tapis, le coin du bas à droite qui rebique ; le nom au stylo bille bleu
## nuit (bout des jambages dans l'ombre douce du bord bas compris : ≥ 4,5:1).
const NOTE := Color("#efdb8c")
const NOTE_INK := Color("#202c3a")       # Sketch.DUST_BLUE très assombri : l'encre du stylo bille
const NOTE_INK_HC := Color("#1b2430")    # en contraste élevé
const NOTE_H := 21.0
const NOTE_BASE := 14.5
const NOTE_PAD := 7.0                    # de part et d'autre du nom (plus que le coin qui rebique)
const NOTE_CURL := 5.5                   # le coin replié
const NOTE_WRAP := 104.0
const NOTE_TILT := 3.2
const NOTE_SHIFT := 3.0
const NOTE_DROP := Vector2(1.3, 2.0)
const NOTE_DROP_A := 0.28
const NOTE_FLASH := Color("#f7d4c4")     # mauvais objet : le jaune rosit (l'encre ne bouge pas)

var _hovering: bool = false
## Étiquette de l'objet dans le style courant, calculée une fois (`_etiquette_layout`) : [style, objet, largeur, nom] et
## ce qui en découle (lignes, forme, abscisse de chaque ligne centrée).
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
	if etiquette == "kraft" and show_label and label_tape:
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
				match etiquette:
					"kraft":
						_draw_kraft(label, la)
					"craie":
						_draw_craie(label, la)
					"pensebete":
						_draw_note(label, la)
					"ruban":
						_draw_tape(label, la)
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
	return _balanced_lines(Ui.body, LABEL_FS, TAPE_WRAP, label)


## Le nom en lignes de `wrap` px au plus ; sur deux lignes, coupé là où elles sont le plus égales.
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


# --- Étiqueteuse, styles du 11 déc. 2026 : étiquette kraft, craie, pense-bête -------------------------------------------

## Police, taille et largeur de ligne des lettres d'un style (le ruban : celles de LABEL_FS et TAPE_WRAP).
static func etiquette_font(style: String) -> Font:
	return Ui.hand if style == "craie" else Ui.body


static func etiquette_fs(style: String) -> int:
	return CRAIE_FS if style == "craie" else LABEL_FS


static func etiquette_wrap(style: String) -> float:
	match style:
		"kraft":
			return KRAFT_WRAP
		"craie":
			return CRAIE_WRAP
		"pensebete":
			return NOTE_WRAP
	return TAPE_WRAP


## Lignes du nom dans le style `style` : deux au plus, coupées là où elles sont le plus égales.
static func etiquette_lines(style: String, label: String) -> PackedStringArray:
	return _balanced_lines(etiquette_font(style), etiquette_fs(style), etiquette_wrap(style), label)


## Couleurs d'un style : {"paper" (le support ; transparent pour la craie), "ink" (les lettres), "halo" (le liseré des
## lettres à la craie)}. `red` (flash d'erreur, 0..1) : le papier rosit en s'éclaircissant, l'encre ne bouge pas ; la
## craie rosit. En contraste élevé : papiers plus clairs, encres plus sombres, liseré plus marqué. Contrastes (bout des
## jambages, bande du tapis de jour comme de nuit, daltonismes) : dev/a11y_test.
static func etiquette_colors(style: String, red: float = 0.0) -> Dictionary:
	var r := clampf(red, 0.0, 1.0)
	var hc := Access.high_contrast
	match style:
		"kraft":
			var kraft := KRAFT.lerp(Sketch.CREAM, 0.3) if hc else KRAFT
			return {"paper": kraft.lerp(KRAFT_FLASH, 0.7 * r), "ink": KRAFT_INK_HC if hc else KRAFT_INK, "halo": Sketch.CLEAR}
		"craie":
			return {"paper": Sketch.CLEAR, "ink": (Sketch.WHITE if hc else CRAIE).lerp(CRAIE_FLASH, r),
					"halo": Color(Sketch.SHADOW, 0.9 if hc else CRAIE_HALO_A)}
		"pensebete":
			var note := NOTE.lerp(Sketch.WHITE, 0.3) if hc else NOTE
			return {"paper": note.lerp(NOTE_FLASH, 0.7 * r), "ink": NOTE_INK_HC if hc else NOTE_INK, "halo": Sketch.CLEAR}
	var tape := tape_colors(r)
	return {"paper": tape[0], "ink": tape[1], "halo": Sketch.CLEAR}


## Ce que couvre l'étiquette de l'objet `id` sous une icône large de `item_w`, dans le style `style` (repère de l'objet ;
## ombre portée et liseré compris ; la ficelle de l'étiquette kraft, qui monte sous l'objet, n'en fait pas partie) : tests.
static func etiquette_rect(style: String, label: String, item_w: float, id: int) -> Rect2:
	var lines := etiquette_lines(style, label)
	match style:
		"kraft", "pensebete":
			return paper_shape(style, lines, item_w, id)["rect"]
		"craie":
			return chalk_shape(lines, item_w, id)["rect"]
	return tape_rect(tape_strips(lines, item_w, id))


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


## Étiquette kraft ou pense-bête (`style`) de l'objet `id`, une ligne du nom par ETIQ_LINE : {"poly" (contour tourné),
## "center", "angle", "size" (avant rotation), "rect", "eye" (centre de l'œillet, kraft), "flap" (coin qui rebique,
## pense-bête)}. Inclinaison et décalage viennent de l'id : un objet a toujours la même étiquette.
static func paper_shape(style: String, lines: PackedStringArray, item_w: float, id: int) -> Dictionary:
	var kraft := style == "kraft"
	var text_w := 0.0
	for ln: String in lines:
		text_w = maxf(text_w, _text_w(ln))
	var sz := Vector2(text_w + (KRAFT_LEFT + KRAFT_PAD if kraft else NOTE_PAD * 2.0),
			(KRAFT_H if kraft else NOTE_H) + ETIQ_LINE * maxi(lines.size() - 1, 0))
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var rel: PackedVector2Array
	if kraft:
		rel = PackedVector2Array([Vector2(-hx + KRAFT_CUT, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx + KRAFT_CUT, hy),
				Vector2(-hx, hy - KRAFT_CUT), Vector2(-hx, -hy + KRAFT_CUT)])
	else:
		rel = PackedVector2Array([Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy - NOTE_CURL), Vector2(hx - NOTE_CURL, hy),
				Vector2(-hx, hy)])
	var sd := float(id) * 1.618 + (3.1 if kraft else 5.3)
	var drop := KRAFT_DROP if kraft else NOTE_DROP
	var ang := _tilt(sd, sz.x, sz.y + drop.y, KRAFT_TILT if kraft else NOTE_TILT)
	var placed := _place(rel, ang, item_w, drop, Sketch.noise(sd, 2) * 2.0 * (KRAFT_SHIFT if kraft else NOTE_SHIFT))
	var c: Vector2 = placed["center"]
	var out := {"poly": placed["poly"], "center": c, "angle": ang, "size": sz, "rect": placed["rect"]}
	if kraft:
		out["eye"] = c + (Vector2(-hx, -hy) + KRAFT_EYE).rotated(ang)
	else:
		var flap := PackedVector2Array([Vector2(hx, hy - NOTE_CURL), Vector2(hx - NOTE_CURL, hy),
				Vector2(hx - NOTE_CURL, hy - NOTE_CURL)])
		for i in flap.size():
			flap[i] = c + flap[i].rotated(ang)
		out["flap"] = flap
	return out


## Le nom à la craie de l'objet `id` : {"center", "angle", "size" (bloc des lettres, liseré compris, avant rotation),
## "bases" (ligne de base de chaque ligne, dans le repère du bloc), "rect"}. Le bloc va du haut des capitales accentuées
## (CRAIE_ASC) au bout des jambages (CRAIE_DESC), plus le liseré, qui déborde des lettres de la moitié de son épaisseur.
static func chalk_shape(lines: PackedStringArray, item_w: float, id: int) -> Dictionary:
	var w := 0.0
	for ln: String in lines:
		w = maxf(w, Ui.hand.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, CRAIE_FS).x)
	var halo := CRAIE_HALO * 0.5
	var sz := Vector2(w + halo * 2.0, CRAIE_ASC + CRAIE_DESC + CRAIE_LINE * maxi(lines.size() - 1, 0) + halo * 2.0)
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var sd := float(id) * 1.618 + 8.9
	var ang := _tilt(sd, sz.x, sz.y, CRAIE_TILT)
	var placed := _place(PackedVector2Array([Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)]), ang,
			item_w, Vector2.ZERO, Sketch.noise(sd, 2) * 4.0)
	var bases := PackedFloat32Array()
	for i in lines.size():
		bases.append(-hy + halo + CRAIE_ASC + CRAIE_LINE * i)
	return {"center": placed["center"], "angle": ang, "size": sz, "bases": bases, "rect": placed["rect"]}


## Un support de papier à plat sur le tapis : ombre violette portée, puis l'aplat grainé (volume V3) cerné d'encre.
func _draw_paper(poly: PackedVector2Array, drop: Vector2, drop_a: float, fill: Color, alpha: float) -> void:
	var under := PackedVector2Array()
	for p: Vector2 in poly:
		under.append(p + drop)
	Sketch.shape(self, under, Color(Sketch.SHADOW, drop_a * alpha), Sketch.CLEAR, 0.0, 0.0, 0.0, true, false)
	Sketch.shape(self, poly, fill, Color(Access.ink_col, alpha), Access.line_w(1.2), 0.0)


## L'étiquette de cet objet dans le style courant : la forme de `paper_shape` ou de `chalk_shape`, plus "lines" (le nom
## en lignes) et "xs" (abscisse de chaque ligne centrée). Calculée une fois par style, objet, largeur et nom : un objet
## du tapis se redessine au survol et au flash d'erreur, sans que rien de cela change.
func _etiquette_layout(label: String) -> Dictionary:
	var key := [etiquette, item_id, size.x, label]
	if key == _etiq_key:
		return _etiq_layout
	_etiq_key = key
	var lines := etiquette_lines(etiquette, label)
	match etiquette:
		"kraft", "pensebete":
			_etiq_layout = paper_shape(etiquette, lines, size.x, item_id)
		"craie":
			_etiq_layout = chalk_shape(lines, size.x, item_id)
		_:
			_etiq_layout = {}
	var font := etiquette_font(etiquette)
	var fs := etiquette_fs(etiquette)
	var xs := PackedFloat32Array()
	for ln: String in lines:
		xs.append(-font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5)
	_etiq_layout["lines"] = lines
	_etiq_layout["xs"] = xs
	return _etiq_layout


## Étiquette à bagage : le kraft, son œillet renforcé (on voit le tapis par le trou), le nom à l'encre. Le flash d'erreur
## rosit le kraft. La ficelle est dessinée avant l'objet (`_draw_twine`).
func _draw_kraft(label: String, alpha: float) -> void:
	var s := _etiquette_layout(label)
	var lines: PackedStringArray = s["lines"]
	var cols := etiquette_colors("kraft", flash)
	var paper: Color = cols["paper"]
	var ink: Color = cols["ink"]
	_draw_paper(s["poly"], KRAFT_DROP, KRAFT_DROP_A, Color(paper, alpha), alpha)
	var eye: Vector2 = s["eye"]
	draw_circle(eye, KRAFT_EYE_R, Color(KRAFT_RING, alpha))
	draw_arc(eye, KRAFT_EYE_R, 0.0, TAU, 16, Color(KRAFT_RING_EDGE, alpha), 1.0, true)
	draw_circle(eye, KRAFT_HOLE_R, Color(KRAFT_HOLE, alpha))
	var sz: Vector2 = s["size"]
	draw_set_transform(s["center"], s["angle"])
	var pos := Vector2(-sz.x * 0.5 + KRAFT_LEFT, -sz.y * 0.5 + KRAFT_BASE)
	for ln: String in lines:
		draw_string(Ui.body, pos, ln, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS, Color(ink, alpha))
		pos.y += ETIQ_LINE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## La ficelle de l'étiquette kraft : elle quitte l'œillet vers le haut et passe sous l'objet (dessinée avant lui : il la
## cache). Ombre sombre dessous, coton écru dessus.
func _draw_twine() -> void:
	var label := _label_text()
	if label == "":
		return
	var a: Vector2 = _etiquette_layout(label)["eye"]
	var b := room_point(TWINE_TIE + Vector2(Sketch.noise(float(item_id) * 1.618, 9) * 10.0, 0.0))
	var c1 := a + Vector2(-3.0, -11.0)
	var c2 := b + Vector2(-10.0, 5.0)
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var u := 1.0 - t
		pts.append(a * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + b * (t * t * t))
	draw_polyline(pts, TWINE_DARK, TWINE_DARK_W, true)
	draw_polyline(pts, TWINE, TWINE_W, true)


## Le nom à la craie, à même le caoutchouc : le liseré sombre de toutes les lignes, puis les lettres, appuyées (un contour
## de craie de CRAIE_BOLD px les épaissit). Le flash d'erreur rosit la craie.
func _draw_craie(label: String, alpha: float) -> void:
	var s := _etiquette_layout(label)
	var lines: PackedStringArray = s["lines"]
	var xs: PackedFloat32Array = s["xs"]
	var cols := etiquette_colors("craie", flash)
	var ink := Color(cols["ink"] as Color, alpha)
	var halo: Color = cols["halo"]
	var bases: PackedFloat32Array = s["bases"]
	draw_set_transform(s["center"], s["angle"])
	for lit in [false, true]:
		for i in lines.size():
			var pos := Vector2(xs[i], bases[i])
			if lit:
				draw_string_outline(Ui.hand, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, CRAIE_FS, CRAIE_BOLD, ink)
				draw_string(Ui.hand, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, CRAIE_FS, ink)
			else:
				draw_string_outline(Ui.hand, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, CRAIE_FS, CRAIE_HALO, Color(halo, halo.a * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pense-bête : jaune pâle cerné d'encre, ombre portée, le coin du bas qui rebique (son revers, plus clair) ; le nom au
## stylo bleu, centré. Le flash d'erreur rosit le papier.
func _draw_note(label: String, alpha: float) -> void:
	var s := _etiquette_layout(label)
	var lines: PackedStringArray = s["lines"]
	var xs: PackedFloat32Array = s["xs"]
	var cols := etiquette_colors("pensebete", flash)
	var paper: Color = cols["paper"]
	var ink: Color = cols["ink"]
	_draw_paper(s["poly"], NOTE_DROP, NOTE_DROP_A, Color(paper, alpha), alpha)
	var flap: PackedVector2Array = s["flap"]
	draw_colored_polygon(flap, Color(paper.lerp(Sketch.WHITE, 0.45), alpha))
	var edge := flap.duplicate()
	edge.append(flap[0])
	draw_polyline(edge, Color(Access.ink_col, alpha), Access.line_w(1.0), true)
	var sz: Vector2 = s["size"]
	draw_set_transform(s["center"], s["angle"])
	var y := -sz.y * 0.5 + NOTE_BASE
	for i in lines.size():
		draw_string(Ui.body, Vector2(xs[i], y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS, Color(ink, alpha))
		y += ETIQ_LINE
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
