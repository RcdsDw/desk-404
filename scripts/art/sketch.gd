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


## Part du tremblement conservée (0..1) : les formes restent franches, seul le trait garde un léger irrégulier.
const JITTER_SCALE := 0.4


static func jitter(pts: PackedVector2Array, sd: float, amp: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		out[i] = pts[i] + Vector2(noise(sd, i * 2), noise(sd, i * 2 + 1)) * 2.0 * amp * JITTER_SCALE
	return out


## Niveau de détail du dessin : 0 simple, 1 grain + traits doublés, 2 complet (hachures d'ombre, reliefs, ombres portées).
static var detail: int = 2
## Contours « crayon de couleur » (teinte foncée de l'aplat) au lieu du graphite pur, coins légèrement arrondis, ombrage en dégradé.
static var soft: bool = true
## Les couches statiques (DrawLayer avec `bake = true`) sont « cuites » dans une texture : un seul quad par image au lieu de
## centaines de primitives. Activé automatiquement sur rendu logiciel ou en qualité <= 1 (voir `apply_quality`).
## Interrupteur de secours : variable d'environnement DESK404_BAKE=0 (ou 1), ou `bake=false` dans user://display.cfg [display].
static var bake_static: bool = false
## Pour les tests : autorise la cuisson même en headless (le rendu factice ne produit pas de pixels).
static var bake_in_headless: bool = false
## Vrai quand le moteur tourne sur un rendu logiciel (llvmpipe / softpipe / swrast) : tout pixel coûte du CPU.
static var software_render: bool = false
## Intervalle minimal (s) entre deux redessins des vues « vivantes » : 0 = à chaque image ; 0.033 (30 Hz) en rendu logiciel.
static var redraw_interval: float = 0.0
## Valeur imposée par l'utilisateur (-1 : automatique, 0 : jamais cuire, 1 : toujours cuire).
static var bake_override: int = -1

const GRAIN_SIZE := 128
const GRAIN_TILE := 110.0
const LIGHT_DIR := Vector2(-0.7071, -0.7071)   # la lumière vient du haut à gauche
const SHADE_DIR := Vector2(0.7071, 0.7071)

## Compteur de debug (désactivé par défaut) : nombre de commandes de dessin émises par Sketch, par nœud.
## Types : 0 polygones, 1 polylignes, 2 multilignes, 3 textes, 4 formes (appels à shape/rrect/circle).
static var stats_on: bool = false
static var stat_total := PackedInt32Array([0, 0, 0, 0, 0])
static var stat_nodes: Dictionary = {}   # instance_id -> PackedInt32Array (mêmes types)

static var _grain: ImageTexture
static var _paper: ImageTexture
static var _hatch_cache: Dictionary = {}


## Texture de grain (multiplicative) qui donne aux aplats un aspect de papier crayonné.
static func grain_texture() -> ImageTexture:
	if _grain != null:
		return _grain
	var img := Image.create(GRAIN_SIZE, GRAIN_SIZE, false, Image.FORMAT_RGBA8)
	for y in GRAIN_SIZE:
		for x in GRAIN_SIZE:
			var n := fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
			var m := 0.5 + 0.25 * sin(TAU * (3.0 * x + 2.0 * y) / GRAIN_SIZE) + 0.25 * sin(TAU * (5.0 * y - 2.0 * x) / GRAIN_SIZE)
			var v := 0.82 + 0.09 * n + 0.09 * m
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	_grain = ImageTexture.create_from_image(img)
	return _grain


## Texture de papier (taches claires et sombres, peu opaques), à poser en tuiles sur tout l'écran.
static func paper_texture() -> ImageTexture:
	if _paper != null:
		return _paper
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var n := fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
			var blot := 0.5 + 0.5 * sin(TAU * (2.0 * x + 3.0 * y) / size) * sin(TAU * (3.0 * x - y) / size)
			var c := Color(0.0, 0.0, 0.0, 0.0)
			if n > 0.986:
				c = Color(0.20, 0.17, 0.13, 0.16)
			elif n < 0.010:
				c = Color(1.0, 0.99, 0.93, 0.30)
			else:
				c = Color(0.25, 0.20, 0.14, 0.018 + 0.045 * blot * n)
			img.set_pixel(x, y, c)
	_paper = ImageTexture.create_from_image(img)
	return _paper


## Hachures de crayon qui remplissent le polygone (mises en cache : la forme est la même à chaque image, à une translation près).
static func _hatch(p: PackedVector2Array, spacing: float, angle: float, sd: float) -> PackedVector2Array:
	var n := p.size()
	var base := p[0]
	var norm := PackedVector2Array()
	norm.resize(n)
	var c := Vector2.ZERO
	for i in n:
		norm[i] = p[i] - base
		c += norm[i]
	c /= float(n)
	var key: int = hash([hash(norm), snappedf(spacing, 0.5), snappedf(angle, 0.01), snappedf(sd, 0.01)])
	if _hatch_cache.has(key):
		var cached: PackedVector2Array = _hatch_cache[key]
		return Transform2D(0.0, base) * cached
	var q := PackedVector2Array()
	q.resize(n)
	var miny := INF
	var maxy := -INF
	var extent := 1.0
	for i in n:
		var r := (norm[i] - c).rotated(-angle)
		q[i] = r
		miny = minf(miny, r.y)
		maxy = maxf(maxy, r.y)
		extent = maxf(extent, maxf(absf(norm[i].x - c.x), absf(norm[i].y - c.y)))
	var segs := PackedVector2Array()
	var y := miny + spacing * 0.6
	var li := 0
	while y < maxy:
		var xs: Array[float] = []
		for i in n:
			var a := q[i]
			var b := q[(i + 1) % n]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
				xs.append(a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y))
		xs.sort()
		var k := 0
		while k + 1 < xs.size():
			var x1 := xs[k] + 2.0 + noise(sd, li * 3) * 2.0
			var x2 := xs[k + 1] - 2.0 - noise(sd, li * 3 + 1) * 2.0
			if x2 - x1 > 6.0 and noise(sd, li * 3 + 2) > -0.42:
				var yy := y + noise(sd, li) * spacing * 0.3
				var s1 := Vector2(x1, yy).rotated(angle) + c
				var s2 := Vector2(x2, yy).rotated(angle) + c
				# on ne hachure que côté ombre (bas-droite) : le haut-gauche reste clair
				if ((s1 + s2) * 0.5 - c).dot(SHADE_DIR) > -0.18 * extent:
					segs.append(s1)
					segs.append(s2)
			k += 2
		y += spacing
		li += 1
	if _hatch_cache.size() > 4000:
		_hatch_cache.clear()
	_hatch_cache[key] = segs
	return Transform2D(0.0, base) * segs


## Segments décalés vers l'intérieur le long des arêtes tournées vers `toward` (reflets ou ombres de bord).
static func _relief_lines(p: PackedVector2Array, inset: float, toward: Vector2, thr: float) -> PackedVector2Array:
	var n := p.size()
	var area2 := 0.0
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		area2 += a.x * b.y - b.x * a.y
	var segs := PackedVector2Array()
	for i in n:
		var a := p[i]
		var b := p[(i + 1) % n]
		var d := b - a
		var len := d.length()
		if len < 4.0:
			continue
		var nrm := Vector2(d.y, -d.x) / len
		if area2 < 0.0:
			nrm = -nrm
		if nrm.dot(toward) > thr:
			var off := -nrm * inset
			segs.append(a + d * 0.1 + off)
			segs.append(b - d * 0.1 + off)
	return segs


## Nom de la carte graphique contient « llvmpipe », « softpipe » ou « swrast » : rendu logiciel.
static func is_software_adapter(adapter: String) -> bool:
	var a := adapter.to_lower()
	return a.contains("llvmpipe") or a.contains("softpipe") or a.contains("swrast") or a.contains("software rasterizer")


static func is_software_renderer() -> bool:
	return software_render


## À appeler une fois au démarrage (SaveManager) : détecte le rendu logiciel.
static func detect_renderer() -> void:
	software_render = is_software_adapter(RenderingServer.get_video_adapter_name())
	var env := OS.get_environment("DESK404_BAKE")
	if env == "0" or env == "1":
		bake_override = int(env)


## Applique un niveau de qualité (0 basse, 1 moyenne, 2 haute) et en déduit la cuisson des couches statiques.
static func apply_quality(q: int) -> void:
	detail = clampi(q, 0, 2)
	bake_static = (software_render or detail <= 1) if bake_override < 0 else bake_override == 1
	redraw_interval = 0.033 if software_render else 0.0


## Redessin cadencé d'une vue animée : à appeler dans `_process(delta)` à la place de `queue_redraw()`.
static func redraw_tick(node: CanvasItem, delta: float) -> void:
	if redraw_interval <= 0.0:
		node.queue_redraw()
		return
	var acc: float = float(node.get_meta("_rd_acc", 0.0)) + delta
	if acc >= redraw_interval:
		acc = 0.0
		node.queue_redraw()
	node.set_meta("_rd_acc", acc)


## Niveau de détail utilisé pour dessiner UNE FOIS une couche statique cuite : le détail riche est gratuit (une seule rasterisation),
## sauf si le joueur a choisi la qualité la plus basse.
static func bake_detail() -> int:
	return 2 if (software_render and detail >= 1) else detail


static func stats_reset() -> void:
	stat_total = PackedInt32Array([0, 0, 0, 0, 0])
	stat_nodes.clear()


static func _cnt(ci: CanvasItem, kind: int, n: int = 1) -> void:
	stat_total[kind] += n
	var id := ci.get_instance_id()
	if not stat_nodes.has(id):
		stat_nodes[id] = PackedInt32Array([0, 0, 0, 0, 0])
	var a: PackedInt32Array = stat_nodes[id]
	a[kind] += n
	stat_nodes[id] = a


## Trait légèrement tremblé (doublé d'un second trait fin quand le détail le permet).
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color = INK, w: float = 2.5, sd: float = 1.0, amp: float = 1.2) -> void:
	var length := a.distance_to(b)
	if length < 0.5:
		return
	var steps := maxi(2, int(length / 24.0))
	var nrm := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	var pts2 := PackedVector2Array()
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		var p2 := p
		if i > 0 and i < steps:
			p += nrm * noise(sd, i) * 2.0 * amp
			p2 += nrm * noise(sd + 5.7, i) * 3.0 * amp
		pts.append(p)
		pts2.append(p2)
	if stats_on:
		_cnt(ci, 1)
	ci.draw_polyline(pts, col, w, true)
	if detail >= 2 and w >= 1.5:
		if stats_on:
			_cnt(ci, 1)
		ci.draw_polyline(pts2, Color(col, col.a * 0.32), maxf(1.0, w * 0.55), true)


static func _min_side(pts: PackedVector2Array) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	return minf(hi.x - lo.x, hi.y - lo.y)


## Adoucit les angles d'un polygone fermé (découpe chaque coin à `k` de la longueur de l'arête).
static func _chaikin(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	var n := pts.size()
	var out := PackedVector2Array()
	out.resize(n * 2)
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		out[i * 2] = a.lerp(b, k)
		out[i * 2 + 1] = a.lerp(b, 1.0 - k)
	return out


## Polygone rempli + contour crayonné. `w <= 0` : pas de contour. `relief` : grain, hachures d'ombre et reflets.
static func shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, sd: float = 1.0, amp: float = 1.2, closed: bool = true, relief: bool = true) -> void:
	if stats_on:
		_cnt(ci, 4)
	if soft and closed and detail >= 1 and pts.size() >= 3 and pts.size() <= 16 and _min_side(pts) >= 12.0:
		pts = _chaikin(pts, 0.1)   # (pas sur les petites formes : points quasi confondus => échec de triangulation)
	# contour doux : teinte foncée de l'aplat plutôt que graphite pur
	var ink_default := stroke.is_equal_approx(INK)
	if soft and fill.a > 0.5 and ink_default:
		stroke = fill.darkened(0.5).lerp(INK, 0.3)
		stroke.a = 0.9
		w *= 0.88
	# tremblement borné par la taille de la forme : sur une toute petite forme, il ferait se croiser le contour
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for pt0 in pts:
		lo = lo.min(pt0)
		hi = hi.max(pt0)
	var bsize := hi - lo
	var min_side := minf(bsize.x, bsize.y)
	amp = minf(amp, maxf(0.15, min_side * 0.05))
	if min_side < 40.0:
		# petite forme : le tremblement ne doit pas dépasser une fraction de la plus courte arête (sinon contour qui se croise)
		var emin := INF
		var n := pts.size()
		for i in n:
			emin = minf(emin, pts[i].distance_squared_to(pts[(i + 1) % n]))
		amp = minf(amp, maxf(0.05, sqrt(emin) * 0.3))
	var d := detail
	var p := jitter(pts, sd, amp)
	if fill.a > 0.0 and p.size() >= 3:
		if d >= 1:
			# ombre portée douce sous les grandes formes (détail 2 seulement)
			if relief and d >= 2 and fill.a > 0.5 and bsize.x * bsize.y > 5000.0:
				if stats_on:
					_cnt(ci, 0)
				ci.draw_colored_polygon(Transform2D(0.0, Vector2(3.0, 4.0)) * p, Color(0.15, 0.12, 0.10, 0.10))
			if ci.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
				ci.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			var uv := PackedVector2Array()
			uv.resize(p.size())
			for i in p.size():
				uv[i] = p[i] / GRAIN_TILE
			var f := Color(minf(fill.r * 1.08, 1.0), minf(fill.g * 1.08, 1.0), minf(fill.b * 1.08, 1.0), fill.a)
			if d >= 2 and soft and relief and fill.a > 0.5 and min_side >= 10.0:
				# ombrage en dégradé : clair en haut à gauche, plus foncé en bas à droite
				var mid := (lo + hi) * 0.5
				var half := maxf(bsize.x, bsize.y) * 0.5
				var cols := PackedColorArray()
				cols.resize(p.size())
				for i in p.size():
					var t := clampf((p[i] - mid).dot(SHADE_DIR) / half, -1.0, 1.0)
					if t < 0.0:
						cols[i] = f.lerp(Color(1.0, 1.0, 0.94, f.a), -t * 0.20)
					else:
						cols[i] = f.lerp(Color(0.22, 0.17, 0.12, f.a), t * 0.24)
				if stats_on:
					_cnt(ci, 0)
				ci.draw_polygon(p, cols, uv, grain_texture())
			else:
				# détail 1 : un aplat unique, grainé (une seule commande)
				if stats_on:
					_cnt(ci, 0)
				ci.draw_colored_polygon(p, f, uv, grain_texture())
		else:
			if stats_on:
				_cnt(ci, 0)
			ci.draw_colored_polygon(p, fill)
		if relief and d >= 2 and closed and fill.a > 0.5 and min_side >= 18.0:
			var spacing := clampf(min_side / 5.5, 5.0, 9.0)
			var hs := _hatch(p, spacing, 0.9 + noise(sd, 99) * 0.25, sd)
			if hs.size() > 0:
				if stats_on:
					_cnt(ci, 2)
				ci.draw_multiline(hs, Color(stroke, 0.17), 1.0, true)
			var lit := _relief_lines(p, 3.0, LIGHT_DIR, 0.35)
			if lit.size() > 0:
				if stats_on:
					_cnt(ci, 2)
				ci.draw_multiline(lit, Color(1.0, 1.0, 0.95, 0.42), 2.0, true)
			var dark := _relief_lines(p, 3.5, SHADE_DIR, 0.35)
			if dark.size() > 0:
				if stats_on:
					_cnt(ci, 2)
				ci.draw_multiline(dark, Color(stroke, 0.15), 3.0, true)
	if w <= 0.0:
		return
	var loop := p.duplicate()
	if closed:
		loop.append(p[0])
	if stats_on:
		_cnt(ci, 1)
	ci.draw_polyline(loop, stroke, w, d >= 1)
	if d >= 2:
		var q := jitter(pts, sd + 7.31, amp * 1.6)
		if closed:
			q.append(q[0])
		if stats_on:
			_cnt(ci, 1)
		ci.draw_polyline(q, Color(stroke, 0.32), maxf(1.0, w * 0.6), true)
		var r := jitter(pts, sd + 13.7, amp * 2.3)
		if closed:
			r.append(r[0])
		if stats_on:
			_cnt(ci, 1)
		ci.draw_polyline(r, Color(stroke, 0.17), 1.0, false)


static func ellipse_pts(c: Vector2, rx: float, ry: float, n: int = 22) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func rrect_pts(r: Rect2, rad: float, seg: int = 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5 - 0.6)   # jamais deux coins confondus (points en double = triangulation impossible)
	rad = maxf(rad, 0.6)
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
	var n := clampi(int(r * 2.2), 7, 20)   # peu de points pour un petit cercle
	shape(ci, ellipse_pts(c, r, r, n), fill, stroke, w, sd, r * 0.03 + 0.5)


static func rrect(ci: CanvasItem, r: Rect2, rad: float, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, sd: float = 1.0, relief: bool = true) -> void:
	# petit rayon : moins de points et moins de tremblement, sinon le contour s'auto-intersecte
	var seg := 4 if rad >= 8.0 else 2
	shape(ci, rrect_pts(r, rad, seg), fill, stroke, w, sd, clampf(rad * 0.12, 0.3, 1.2), true, relief)


static func text(ci: CanvasItem, s: String, pos: Vector2, font_size: int, col: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	if "\n" in s:
		if stats_on:
			_cnt(ci, 3)
		ci.draw_multiline_string(Ui.body, pos, s, align, width, font_size, -1, col)
	else:
		if stats_on:
			_cnt(ci, 3)
		ci.draw_string(Ui.body, pos, s, align, width, font_size, col)


## Paragraphe qui passe à la ligne dans `width` pixels.
static func para(ci: CanvasItem, s: String, pos: Vector2, font_size: int, width: float, col: Color = INK) -> void:
	if stats_on:
		_cnt(ci, 3)
	ci.draw_multiline_string(Ui.body, pos, s, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, col)


## Texte « machine à écrire » (titres, tampons, étiquettes de formulaire).
static func title(ci: CanvasItem, s: String, pos: Vector2, font_size: int, col: Color = INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	if stats_on:
		_cnt(ci, 3)
	ci.draw_string(Ui.title, pos, s, align, width, font_size, col)


## Plus grande taille (≤ font_size, ≥ min_size) pour laquelle `s` tient dans `max_w` pixels.
static func fit_size(font: Font, s: String, font_size: int, max_w: float, min_size: int = 10) -> int:
	var fs := font_size
	while fs > min_size and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
		fs -= 1
	return fs


## Texte centré horizontalement sur `cx`, réduit si besoin pour tenir dans `max_w` (base = ligne de base).
static func text_fit(ci: CanvasItem, s: String, cx: float, base: float, font_size: int, max_w: float, col: Color = INK, font: Font = null) -> void:
	var f: Font = font if font != null else Ui.body
	var fs := fit_size(f, s, font_size, max_w)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if stats_on:
		_cnt(ci, 3)
	ci.draw_string(f, Vector2(cx - w * 0.5, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)


## Tampon : cadre rectangulaire légèrement incliné + texte machine à écrire, façon tampon encreur.
static func stamp(ci: CanvasItem, s: String, center: Vector2, font_size: int, col: Color = STAMP, angle: float = -0.05, zoom: float = 1.0) -> void:
	var w := Ui.title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 18.0
	var h := font_size + 12.0
	ci.draw_set_transform(center, angle, Vector2(zoom, zoom))
	rrect(ci, Rect2(-w * 0.5, -h * 0.5, w, h), 4.0, CLEAR, Color(col, 0.85), 2.4, 61.0)
	if stats_on:
		_cnt(ci, 3)
	ci.draw_string(Ui.title, Vector2(-w * 0.5, font_size * 0.36), s, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, Color(col, 0.9))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
