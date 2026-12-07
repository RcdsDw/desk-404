class_name CurrencyIcons
extends RefCounted
## Icônes des monnaies, dessinées par code (aucune image importée), et texte d'interface avec icônes en ligne.
##
## Règle d'interface : un montant ou un libellé de monnaie s'écrit avec l'ICÔNE, jamais avec le nom ni une abréviation.
## Dans un texte passé à `text()`, `text_fit()` ou `para()`, les jetons {ee} {pn} {tk} {se} sont remplacés par l'icône :
##     CurrencyIcons.text(self, "{ee} %s" % cost.format(), pos, 17, col)
## Les phrases d'explication gardent le nom en toutes lettres ; l'icône suit le nom à sa première mention sur un écran
## (« la Poussière de nostalgie {pn} ») pour que la correspondance se lise sans survol. Une espace collée à un jeton devient
## un écart fixe et ne provoque jamais de retour à la ligne.
## Nom complet : `name_of(id)`. Infobulles : passer un tableau `hits` aux fonctions de dessin, puis `tooltip_at(hits, position)`
## dans `_get_tooltip`.
##
## Les quatre icônes se distinguent par la FORME (pas seulement par la teinte) : éclat pointu, tas de poussière et ses grains,
## tampon à poignée, sceau rond à rubans. Elles restent lisibles de 16 à 22 px et coûtent 4 à 9 primitives.

const EE := "ee"   # Éclats d'Éther
const PN := "pn"   # Poussière de nostalgie
const TK := "tk"   # Tampons Karmiques
const SE := "se"   # Sceaux d'Éternité
const IDS: Array[String] = ["ee", "pn", "tk", "se"]
const NAMES := {
	"ee": "Éclats d'Éther",
	"pn": "Poussière de nostalgie",
	"tk": "Tampons Karmiques",
	"se": "Sceaux d'Éternité",
}
const TOKENS := {"{ee}": "ee", "{pn}": "pn", "{tk}": "tk", "{se}": "se"}
## Largeur occupée par l'icône, en fraction de sa hauteur (l'éclat est étroit, le tas de poussière est large).
const ASPECT := {"ee": 0.70, "pn": 1.0, "tk": 0.90, "se": 0.86}
## Plus petite taille dessinée : en dessous, les formes ne se distinguent plus.
const MIN_SIZE := 16.0
## Espace insécable (U+00A0), posée par `Typewriter.nbsp` devant « : ; ? ! » : collée à un jeton, elle compte comme une espace.
const NBSP := " "

# Formes, dans un carré de côté 1 centré sur l'origine (y vers le bas). Tracées à la main, légèrement irrégulières.
# Style V3 : aplat, facette ou pièce d'ombre, cerne brun au trait propre ; les teintes viennent de la palette de Sketch.
const EE_BODY := [Vector2(0.06, -0.50), Vector2(0.33, -0.13), Vector2(0.20, 0.17), Vector2(-0.06, 0.50), Vector2(-0.33, 0.01)]
const EE_SHADE := [Vector2(0.06, -0.50), Vector2(0.33, -0.13), Vector2(0.20, 0.17), Vector2(-0.06, 0.50), Vector2(0.01, -0.05)]
const EE_RIDGE := [Vector2(0.06, -0.50), Vector2(0.01, -0.05), Vector2(-0.06, 0.50)]
const EE_GIRDLE := [Vector2(-0.33, 0.01), Vector2(0.01, -0.05), Vector2(0.33, -0.13)]
const PN_MOUND := [
	Vector2(-0.48, 0.43), Vector2(-0.41, 0.30), Vector2(-0.29, 0.17), Vector2(-0.14, 0.05), Vector2(0.00, 0.00),
	Vector2(0.13, 0.05), Vector2(0.27, 0.16), Vector2(0.40, 0.30), Vector2(0.48, 0.43),
]
const PN_GRAINS := [Vector3(-0.21, -0.19, 0.070), Vector3(0.05, -0.36, 0.085), Vector3(0.27, -0.14, 0.062)]   # x, y, rayon
const PN_SPECKS := [Vector2(-0.17, 0.27), Vector2(0.08, 0.20), Vector2(0.24, 0.33)]
const TK_HANDLE := [
	Vector2(-0.085, -0.15), Vector2(-0.175, -0.26), Vector2(-0.165, -0.40), Vector2(-0.07, -0.49), Vector2(0.07, -0.49),
	Vector2(0.165, -0.40), Vector2(0.175, -0.26), Vector2(0.085, -0.15), Vector2(0.125, 0.13), Vector2(-0.125, 0.13),
]
const TK_BASE := [Vector2(-0.37, 0.13), Vector2(0.37, 0.13), Vector2(0.42, 0.47), Vector2(-0.42, 0.47)]
const SE_CENTER := Vector2(0.0, -0.08)
const SE_RIBBON_L := [Vector2(-0.24, 0.12), Vector2(-0.03, 0.20), Vector2(-0.09, 0.50), Vector2(-0.20, 0.39), Vector2(-0.33, 0.46)]
const SE_RIBBON_R := [Vector2(0.24, 0.12), Vector2(0.33, 0.46), Vector2(0.20, 0.39), Vector2(0.09, 0.50), Vector2(0.03, 0.20)]

static var _se_disc: PackedVector2Array      # contour festonné du sceau (24 points)
static var _se_ring: PackedVector2Array      # anneau gravé au centre


static func name_of(id: String) -> String:
	return String(NAMES.get(id, ""))


# --- Couleurs (toutes dérivées de la palette de Sketch : aucune teinte vive) -------------------------

## Aplat principal de l'icône.
static func fill_col(id: String) -> Color:
	match id:
		PN:
			return Sketch.GOLD.lerp(Sketch.CREAM, 0.2)
		TK:
			return Sketch.ACCENT.lerp(Sketch.CREAM, 0.3)
		SE:
			return Sketch.STAMP.lerp(Sketch.CREAM, 0.25)
	return Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.35)


## Second aplat : facette sombre de l'éclat, poignée en bois du tampon, rubans du sceau (la Poussière n'en a pas).
static func shade_col(id: String) -> Color:
	match id:
		EE:
			# éclaircie d'un cinquième vers la crème : le contour s'en détache à 3:1 même sous la vignette de l'écran
			return Sketch.DUST_BLUE.lerp(Sketch.ACCENT, 0.45).lerp(Sketch.CREAM, 0.2)
		TK:
			return Sketch.WOOD_LIGHT
		SE:
			return Sketch.STAMP
	return fill_col(id)


## Grains de la Poussière : posés sans contour sur le fond (mur, papier, bois de l'établi), donc de la couleur du trait.
static func grain_col() -> Color:
	return line_col(PN)


## Contour : graphite teinté par l'aplat. Mesuré par dev/a11y_test : ≥ 3:1 sur chaque fond du jeu (bois de l'établi compris)
## et contre chacun des aplats qu'il entoure ; encre pure en contraste élevé.
static func line_col(id: String) -> Color:
	if Access.high_contrast:
		return Sketch.INK.darkened(0.45)
	match id:
		PN:
			return Sketch.INK.lerp(Sketch.WOOD_DARK.darkened(0.55), 0.4)
		TK:
			return Sketch.INK.lerp(Sketch.ACCENT.darkened(0.5), 0.35)
		SE:
			return Sketch.INK.lerp(Sketch.STAMP.darkened(0.8), 0.5)   # plus sombre : l'aplat du sceau est lui-même soutenu
	return Sketch.INK.lerp(Sketch.ACCENT.darkened(0.45), 0.3)


# --- Dessin d'une icône ------------------------------------------------------------------

## Dessine l'icône `id` centrée sur `center`, haute de `size` pixels (jamais moins de MIN_SIZE). `alpha` : fondu.
## `halo` > 0 : liseré clair de cette épaisseur autour de l'icône (gains flottants posés sur le décor).
static func draw(ci: CanvasItem, id: String, center: Vector2, size: float, alpha: float = 1.0, halo: float = 0.0, halo_col: Color = Sketch.CREAM) -> void:
	if not NAMES.has(id):
		return
	var s := maxf(size, MIN_SIZE)
	var c := (center * 2.0).round() * 0.5   # au demi-pixel : les bases horizontales restent nettes
	var w := Access.line_w(clampf(s * 0.075, 1.25, 2.4))
	if halo > 0.0:
		_halo(ci, id, c, s, w + halo * 2.0, Color(halo_col, halo_col.a * alpha))
	var line := Color(line_col(id), alpha)
	var fill := Color(fill_col(id), alpha)
	match id:
		EE:
			var body := _xf(EE_BODY, c, s)
			_fill(ci, body, fill)
			_fill(ci, _xf(EE_SHADE, c, s), Color(shade_col(EE), alpha))
			_stroke(ci, _xf(EE_RIDGE, c, s), Color(line, alpha * 0.7), maxf(1.0, w * 0.7), false, s)
			if s >= 26.0:
				_stroke(ci, _xf(EE_GIRDLE, c, s), Color(line, alpha * 0.45), maxf(1.0, w * 0.6), false, s)
			_stroke(ci, body, line, w, true, s)
		PN:
			var mound := _xf(PN_MOUND, c, s)
			_fill(ci, mound, fill)
			if s >= 20.0:
				for q: Vector2 in PN_SPECKS:
					_dot(ci, c + q * s, maxf(0.8, s * 0.035), Color(line, alpha * 0.5))
			_stroke(ci, mound, line, w, true, s)
			var grain := Color(grain_col(), alpha)
			for g: Vector3 in PN_GRAINS:
				_dot(ci, c + Vector2(g.x, g.y) * s, maxf(1.05, g.z * s), grain)
		TK:
			var handle := _xf(TK_HANDLE, c, s)
			var base := _xf(TK_BASE, c, s)
			_fill(ci, handle, Color(shade_col(TK), alpha))
			_stroke(ci, handle, line, w, true, s)
			_fill(ci, base, fill)
			_stroke(ci, base, line, w, true, s)
		SE:
			_build_seal()
			var dark := Color(shade_col(SE), alpha)
			for rib: Array in [SE_RIBBON_L, SE_RIBBON_R]:
				var r := _xf(rib, c, s)
				_fill(ci, r, dark)
				_stroke(ci, r, line, w, true, s)
			var disc := _xf(_se_disc, c, s)
			_fill(ci, disc, fill)
			_stroke(ci, disc, line, w, true, s)
			_stroke(ci, _xf(_se_ring, c, s), Color(line, alpha * 0.9), maxf(1.0, w * 0.65), true, s)
			_dot(ci, c + SE_CENTER * s, maxf(1.0, s * 0.055), Color(line, alpha * 0.85))


static func _build_seal() -> void:
	if not _se_disc.is_empty():
		return
	for i in 24:
		var a := TAU * i / 24.0 - PI * 0.5
		var r := 0.405 if i % 2 == 0 else 0.345
		_se_disc.append(SE_CENTER + Vector2(cos(a), sin(a)) * r)
	for i in 14:
		var a := TAU * i / 14.0
		_se_ring.append(SE_CENTER + Vector2(cos(a), sin(a)) * 0.205)


## Liseré clair sous l'icône : chaque silhouette est tracée en trait épais avant les aplats.
static func _halo(ci: CanvasItem, id: String, c: Vector2, s: float, w: float, col: Color) -> void:
	var shapes: Array = []
	match id:
		EE:
			shapes = [EE_BODY]
		PN:
			shapes = [PN_MOUND]
			for g: Vector3 in PN_GRAINS:
				_dot(ci, c + Vector2(g.x, g.y) * s, maxf(1.05, g.z * s) + w * 0.5, col)
		TK:
			shapes = [TK_HANDLE, TK_BASE]
		SE:
			_build_seal()
			shapes = [SE_RIBBON_L, SE_RIBBON_R, _se_disc]
	for sh: Variant in shapes:
		var pts := _xf(sh, c, s)
		_fill(ci, pts, col)
		_stroke(ci, pts, col, w, true, 0.0)


static func _xf(pts: Variant, c: Vector2, s: float) -> PackedVector2Array:
	return Transform2D(Vector2(s, 0.0), Vector2(0.0, s), c) * PackedVector2Array(pts)


static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	ci.draw_colored_polygon(pts, col)


## Cerne : un seul trait propre, comme les contours de `Sketch.shape` (style V3). `_size` reste dans la signature.
static func _stroke(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float, closed: bool, _size: float) -> void:
	var loop := pts
	if closed:
		loop = pts.duplicate()
		loop.append(pts[0])
		if col.a >= 0.99:
			loop.append(pts[1])   # ferme proprement le coin de départ (sans double passage visible : trait opaque)
	ci.draw_polyline(loop, col, w, true)


static func _dot(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(p, r, col, true, -1.0, true)


# --- Texte avec icônes en ligne -----------------------------------------------------------

## Hauteur des chiffres en fraction du corps (mesurée sur les contours des polices).
static func _cap(f: Font) -> float:
	if f == Ui.title:
		return 0.72   # Special Elite
	if f == Ui.hand:
		return 0.60   # Caveat
	return 0.66       # Patrick Hand


## Taille d'icône accordée à un corps de texte : la hauteur des chiffres plus un débord de 4 à 7 px, 16 px au moins.
static func icon_size(font_size: int, font: Font = null) -> float:
	var cap := _cap(font if font != null else Ui.body) * font_size
	return maxf(MIN_SIZE, roundf(cap + clampf(cap * 0.42, 4.0, 7.0)))


## Rectangle occupé par l'icône `id` dessinée en tête d'un texte dont la ligne de base commence en `pos`
## (mêmes arguments que `text`) : sert aux zones de survol et aux contrôles de chevauchement.
static func icon_rect(id: String, pos: Vector2, font_size: int, font: Font = null, icon_px: float = 0.0) -> Rect2:
	var f: Font = font if font != null else Ui.body
	var isz := icon_px if icon_px > 0.0 else icon_size(font_size, f)
	return Rect2(pos.x, pos.y - _cap(f) * font_size * 0.5 - isz * 0.5, roundf(isz * float(ASPECT.get(id, 1.0))), isz)


static func has_token(s: String) -> bool:
	if not "{" in s:
		return false
	for tok: String in TOKENS:
		if tok in s:
			return true
	return false


## Découpe « a {ee} b » en ["a ", "{ee}", " b"].
static func _split(s: String) -> PackedStringArray:
	var out := PackedStringArray()
	var start := 0
	var i := s.find("{")
	while i >= 0:
		if TOKENS.has(s.substr(i, 4)):
			if i > start:
				out.append(s.substr(start, i - start))
			out.append(s.substr(i, 4))
			start = i + 4
			i = s.find("{", start)
		else:
			i = s.find("{", i + 1)
	if start < s.length():
		out.append(s.substr(start))
	return out


## Mise en ligne : liste de [texte ou id, largeur, est_icône]. Une espace collée à une icône devient un écart fixe
## (indépendant de la police : l'espace de la machine à écrire est très large).
static func _layout(s: String, font_size: int, f: Font, icon_px: float) -> Array:
	var out: Array = []
	if not has_token(s):
		if s != "":
			out.append([s, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, false])
		return out
	var parts := _split(s)
	var isz := icon_px if icon_px > 0.0 else icon_size(font_size, f)
	var gap := maxf(4.0, roundf(font_size * 0.28))
	for i in parts.size():
		var p := parts[i]
		if TOKENS.has(p):
			var id: String = TOKENS[p]
			out.append([id, roundf(isz * float(ASPECT[id])), true])
			continue
		var lead := 0.0
		var trail := 0.0
		if i > 0 and TOKENS.has(parts[i - 1]) and (p.begins_with(" ") or p.begins_with(NBSP)):
			p = p.substr(1)
			lead = gap
		if i + 1 < parts.size() and TOKENS.has(parts[i + 1]) and (p.ends_with(" ") or p.ends_with(NBSP)):
			p = p.substr(0, p.length() - 1)
			trail = gap
		if lead > 0.0:
			out.append(["", lead, false])
		if p != "":
			out.append([p, f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, false])
		if trail > 0.0:
			out.append(["", trail, false])
	return out


## Largeur en pixels de `s`, icônes comprises. `icon_px` > 0 impose la taille des icônes (sinon `icon_size`).
static func width(s: String, font_size: int, font: Font = null, icon_px: float = 0.0) -> float:
	var total := 0.0
	for it: Array in _layout(s, font_size, font if font != null else Ui.body, icon_px):
		total += float(it[1])
	return total


## Dessine `s` (une ligne) ; `pos` est le point de départ sur la ligne de base, comme `Sketch.text`. Avec `box_w` ≥ 0, le texte
## est aligné dans la largeur [pos.x, pos.x + box_w]. Les icônes sont centrées sur la hauteur des chiffres.
## `hits` (Array ou null) reçoit [Rect2, id] pour chaque icône dessinée, montant qui la suit compris (infobulles).
## `outline` : liseré clair en pixels.
## Renvoie la largeur dessinée.
static func text(ci: CanvasItem, s: String, pos: Vector2, font_size: int, col: Color = Sketch.INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, box_w: float = -1.0, font: Font = null, hits: Variant = null, icon_px: float = 0.0, outline: int = 0, outline_col: Color = Sketch.CREAM) -> float:
	var f: Font = font if font != null else Ui.body
	var items := _layout(s, font_size, f, icon_px)
	var total := 0.0
	for it: Array in items:
		total += float(it[1])
	var x0 := pos.x
	if box_w >= 0.0:
		if align == HORIZONTAL_ALIGNMENT_RIGHT:
			x0 += box_w - total
		elif align == HORIZONTAL_ALIGNMENT_CENTER:
			x0 += (box_w - total) * 0.5
	var isz := icon_px if icon_px > 0.0 else icon_size(font_size, f)
	var cy := pos.y - _cap(f) * font_size * 0.5
	if outline > 0:
		var ox := x0
		var ocol := Color(outline_col, outline_col.a * col.a)
		for it: Array in items:
			var w0: float = it[1]
			if it[2]:
				_halo(ci, String(it[0]), Vector2(ox + w0 * 0.5, cy), isz, Access.line_w(clampf(isz * 0.075, 1.25, 2.4)) + outline * 0.55, ocol)
			elif String(it[0]) != "":
				ci.draw_string_outline(f, Vector2(ox, pos.y), String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, outline, ocol)
			ox += w0
	var x := x0
	for i in items.size():
		var it: Array = items[i]
		var w: float = it[1]
		if it[2]:
			var id := String(it[0])
			draw(ci, id, Vector2(x + w * 0.5, cy), isz, col.a)
			if hits != null:
				# zone de survol : l'icône et, s'il la suit, son montant (cible plus large que 16 px)
				(hits as Array).append([Rect2(x - 3.0, cy - isz * 0.5 - 3.0, w + 6.0 + _amount_width(items, i, font_size, f), isz + 6.0), id])
		elif String(it[0]) != "":
			ci.draw_string(f, Vector2(x, pos.y), String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, col)
		x += w
	return total


## Largeur, écart compris, du montant écrit juste après l'icône de rang `i` (0 si ce qui suit n'est pas un nombre).
static func _amount_width(items: Array, i: int, font_size: int, f: Font) -> float:
	var extra := 0.0
	for j in range(i + 1, items.size()):
		var it: Array = items[j]
		if it[2]:
			break
		var s := String(it[0])
		if s == "":
			extra += float(it[1])   # écart entre l'icône et le texte
			continue
		if not (s[0] in "0123456789+−-×"):
			break
		return extra + f.get_string_size(s.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return 0.0


## Plus grande taille (≤ font_size, ≥ min_size) pour laquelle `s`, icônes comprises, tient dans `max_w` pixels.
static func fit_size(s: String, font_size: int, max_w: float, min_size: int = 10, font: Font = null) -> int:
	var fs := font_size
	while fs > min_size and width(s, fs, font) > max_w:
		fs -= 1
	return fs


## Comme `Sketch.text_fit` : centré sur `cx`, réduit si besoin pour tenir dans `max_w` (base = ligne de base).
static func text_fit(ci: CanvasItem, s: String, cx: float, base: float, font_size: int, max_w: float, col: Color = Sketch.INK, font: Font = null, hits: Variant = null) -> void:
	var fs := fit_size(s, font_size, max_w, 10, font)
	text(ci, s, Vector2(cx - width(s, fs, font) * 0.5, base), fs, col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font, hits)


## Découpe en lignes de largeur maximale `max_w`, icônes comprises (même règle que `Typewriter.wrap`, qui sert sans jeton).
## (Nommée `wrap_lines` : `wrap` est une fonction globale de GDScript.)
static func wrap_lines(s: String, font_size: int, max_w: float, font: Font = null) -> PackedStringArray:
	var f: Font = font if font != null else Ui.body
	if not has_token(s):
		return Typewriter.wrap(f, s, font_size, max_w)
	var lines := PackedStringArray()
	for para_text in Typewriter.nbsp(s).split("\n"):
		var cur := ""
		for word in _words(para_text):
			var test := word if cur.is_empty() else cur + " " + word
			if cur.is_empty() or width(test, font_size, f) <= max_w:
				cur = test
			else:
				lines.append(cur)
				cur = word
		lines.append(cur)
	return lines


## Mots de `s`. Une icône reste soudée au mot qui la précède et à celui qui la suit : jamais de retour à la ligne entre un nom
## et son icône, ni entre une icône et son montant.
static func _words(s: String) -> PackedStringArray:
	var out := PackedStringArray()
	for word in s.split(" "):
		var n := out.size()
		if n > 0 and (TOKENS.has(word.left(4)) or TOKENS.has(out[n - 1].right(4))):
			out[n - 1] = out[n - 1] + " " + word
		else:
			out.append(word)
	return out


## Paragraphe qui passe à la ligne dans `max_w` pixels (remplace `Sketch.para` quand le texte contient des icônes).
## `line_h` ≤ 0 : interligne de la police. Renvoie le nombre de lignes.
static func para(ci: CanvasItem, s: String, pos: Vector2, font_size: int, max_w: float, col: Color = Sketch.INK, line_h: float = 0.0, font: Font = null, hits: Variant = null) -> int:
	var f: Font = font if font != null else Ui.body
	var lh := line_h if line_h > 0.0 else f.get_height(font_size)
	var lines := wrap_lines(s, font_size, max_w, f)
	for k in lines.size():
		text(ci, lines[k], Vector2(pos.x, pos.y + lh * k), font_size, col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, f, hits)
	return lines.size()


## Début de `s` limité à `n` caractères, sans jeton coupé en deux (texte qui s'écrit lettre par lettre).
static func cut(s: String, n: int) -> String:
	var out := s.substr(0, maxi(n, 0))
	var a := out.rfind("{")
	if a >= 0 and out.find("}", a) < 0 and TOKENS.has(s.substr(a, 4)):
		out = out.substr(0, a)
	return out


## Nom de la monnaie dont l'icône se trouve sous `at` ("" si aucune) : à renvoyer depuis `_get_tooltip`.
static func tooltip_at(hits: Array, at: Vector2) -> String:
	for h: Array in hits:
		if (h[0] as Rect2).has_point(at):
			return name_of(String(h[1]))
	return ""
