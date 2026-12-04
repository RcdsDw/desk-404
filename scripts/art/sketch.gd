class_name Sketch
extends RefCounted
## Outils de dessin « crayon » : traits légèrement tremblés et double contour.
## Le tremblement est déterministe (bruit seedé) : les formes ne frétillent pas d'une image à l'autre.

# Palette « bureau d'administration » : papier gris tiède, encre graphite, un seul accent (violet ronéo).
# Règle : tout aplat de couleur reste désaturé (~30-45 %). Seuls l'ACCENT et le STAMP ressortent, avec parcimonie.
const INK := Color("#34363a")          # graphite
const INK_SOFT := Color("#6a6c70")     # texte secondaire
const PAPER := Color("#e6e4da")        # fond général
const PAPER_DARK := Color("#d8d5c8")   # fond du panneau, zones creuses
const CREAM := Color("#f2f0e7")        # « formulaire » : cartes, plaques, bulles
const WOOD := Color("#b8a58b")
const WOOD_LIGHT := Color("#c8b89f")
const WOOD_DARK := Color("#968369")
const GOLD := Color("#c4b072")         # laiton terni
const STONE := Color("#a7a79f")        # métal, tapis, classeurs
const SAGE := Color("#9aab9b")         # vert-gris (feuilles, classeurs)
const DUST_BLUE := Color("#9aaab9")    # ciel, eau
const ACCENT := Color("#6a6592")       # violet ronéo : boutons actifs, tampons, sélection
const STAMP := Color("#a85d54")        # rouge tampon passé, à n'utiliser que pour les alertes et le tampon
const CLEAR := Color(0, 0, 0, 0)


static func noise(sd: float, i: int) -> float:
	return fposmod(sin(sd * 12.9898 + float(i) * 78.233) * 43758.5453, 1.0) - 0.5


static func jitter(pts: PackedVector2Array, sd: float, amp: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		out[i] = pts[i] + Vector2(noise(sd, i * 2), noise(sd, i * 2 + 1)) * 2.0 * amp
	return out


## Trait légèrement tremblé.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color = INK, w: float = 2.5, sd: float = 1.0, amp: float = 1.2) -> void:
	var length := a.distance_to(b)
	if length < 0.5:
		return
	var steps := maxi(2, int(length / 24.0))
	var nrm := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		if i > 0 and i < steps:
			p += nrm * noise(sd, i) * 2.0 * amp
		pts.append(p)
	ci.draw_polyline(pts, col, w, true)


## Polygone rempli + contour doublé façon crayon. `w <= 0` : pas de contour.
static func shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, sd: float = 1.0, amp: float = 1.2, closed: bool = true) -> void:
	var p := jitter(pts, sd, amp)
	if fill.a > 0.0 and p.size() >= 3:
		ci.draw_colored_polygon(p, fill)
	if w <= 0.0:
		return
	var loop := p.duplicate()
	if closed:
		loop.append(p[0])
	ci.draw_polyline(loop, stroke, w, true)
	var q := jitter(pts, sd + 7.31, amp * 1.4)
	if closed:
		q.append(q[0])
	ci.draw_polyline(q, Color(stroke, 0.3), maxf(1.0, w * 0.6), true)


static func ellipse_pts(c: Vector2, rx: float, ry: float, n: int = 22) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func rrect_pts(r: Rect2, rad: float, seg: int = 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var centers: Array[Vector2] = [
		Vector2(r.position.x + rad, r.position.y + rad),
		Vector2(r.end.x - rad, r.position.y + rad),
		Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad),
	]
	for k in 4:
		for s in seg + 1:
			var a := PI + (k * 0.5 + 0.5 * s / seg) * PI
			out.append(centers[k] + Vector2(cos(a), sin(a)) * rad)
	return out


## Silhouette de fantôme : dôme arrondi en haut, ourlet ondulant en bas.
static func ghost_pts(c: Vector2, w: float, h: float, waves: int, phase: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var hw := w * 0.5
	var dome_cy := c.y - h * 0.5 + hw
	for i in 13:
		var a := PI + PI * i / 12.0
		out.append(Vector2(c.x + cos(a) * hw, dome_cy + sin(a) * hw))
	var n := waves * 4
	for j in n + 1:
		var t := float(j) / n
		out.append(Vector2(c.x + hw - w * t, c.y + h * 0.5 - 8.0 + sin(t * waves * TAU + phase) * 7.0))
	return out


static func circle(ci: CanvasItem, c: Vector2, r: float, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, sd: float = 1.0) -> void:
	shape(ci, ellipse_pts(c, r, r, 20), fill, stroke, w, sd, r * 0.03 + 0.5)


static func rrect(ci: CanvasItem, r: Rect2, rad: float, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, sd: float = 1.0) -> void:
	# petit rayon : moins de points et moins de tremblement, sinon le contour s'auto-intersecte
	var seg := 4 if rad >= 8.0 else 2
	shape(ci, rrect_pts(r, rad, seg), fill, stroke, w, sd, clampf(rad * 0.12, 0.3, 1.2))


static func text(ci: CanvasItem, s: String, pos: Vector2, font_size: int, col: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	if "\n" in s:
		ci.draw_multiline_string(Ui.body, pos, s, align, width, font_size, -1, col)
	else:
		ci.draw_string(Ui.body, pos, s, align, width, font_size, col)


## Paragraphe qui passe à la ligne dans `width` pixels.
static func para(ci: CanvasItem, s: String, pos: Vector2, font_size: int, width: float, col: Color = INK) -> void:
	ci.draw_multiline_string(Ui.body, pos, s, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, col)


## Texte « machine à écrire » (titres, tampons, étiquettes de formulaire).
static func title(ci: CanvasItem, s: String, pos: Vector2, font_size: int, col: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	ci.draw_string(Ui.title, pos, s, align, width, font_size, col)


## Tampon : cadre rectangulaire légèrement incliné + texte machine à écrire, façon tampon encreur.
static func stamp(ci: CanvasItem, s: String, center: Vector2, font_size: int, col: Color = STAMP, angle: float = -0.05, zoom: float = 1.0) -> void:
	var w := Ui.title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 18.0
	var h := font_size + 12.0
	ci.draw_set_transform(center, angle, Vector2(zoom, zoom))
	rrect(ci, Rect2(-w * 0.5, -h * 0.5, w, h), 4.0, CLEAR, Color(col, 0.85), 2.4, 61.0)
	ci.draw_string(Ui.title, Vector2(-w * 0.5, font_size * 0.36), s, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, Color(col, 0.9))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
