class_name Sketch
extends RefCounted
## Outils de dessin de l'interface, au style V3 (dev/styles/DESCRIPTIFS_V3.md) : une forme se peint en quatre gestes,
## l'aplat, l'ombre douce à droite et en bas, le cerne brun au trait propre, puis l'ombre portée sous les grandes formes.
## Ni hachures, ni tremblement, ni salissures : la matière vient d'un grain de papier fin.

# Palette V3 : papier crème, encre brune, ombres violettes. Jamais de noir pur ni de gris neutre.
# Les couleurs de TEXTE passent par Access (ink_col, soft_col, alert_col, accent_col), qui garantit le contraste.
const INK := Color("#443b37")          # encre brune : le cerne et le texte
const INK_SOFT := Color("#7b6f68")     # encre délavée : traits secondaires (jamais pour du texte de lecture)
const PAPER := Color("#ece6d8")        # fond général
const PAPER_DARK := Color("#dfd6c5")   # zones creuses, boutons au repos, éléments verrouillés
const CREAM := Color("#f6f0e2")        # « formulaire » : cartes, plaques, bulles
const WHITE := Color("#fffaf0")        # blanc cassé : reflets, survol
const WOOD := Color("#c79a6b")
const WOOD_LIGHT := Color("#d8b793")
const WOOD_DARK := Color("#a67c52")
const GOLD := Color("#ddb05c")         # ocre : le laiton, la joie
const STONE := Color("#b3a9a1")        # gris coloré (métal nu, pierre) : jamais un gris neutre
const SAGE := Color("#8dbb97")         # vert tendre : boutons d'achat, feuilles, l'espoir
const DUST_BLUE := Color("#7397c0")    # bleu poussière : la nuit, le regret
const TEAL := Color("#6a9c9a")         # sarcelle : métal peint, tapis roulant
const ACCENT := Color("#7f7698")       # lilas soutenu : sélection, focus, boutons actifs
const STAMP := Color("#c47062")        # brique : tampons et alertes, avec parcimonie
## Rouge d'encre de tampon (11 déc. 2026, « les tampons et le cercle au stylo, en rouge ») : TOUS les tampons du jeu et
## le cercle au stylo de la colonne. Un rouge brique profond de la famille de STAMP, assez foncé pour se lire en
## 14 px sur la crème, la nuit comprise (dev/a11y_test). Pour un texte, passer par Access.stamp_col (contraste élevé).
const STAMP_INK := Color("#8e3329")
const SLATE := Color("#4b4862")        # ardoise : l'aplat le plus sombre (le « noir » du chat)
const SHADOW := Color("#4b3f58")       # ombre violette : toute ombre est la couleur de la forme mêlée à cette teinte
const CLEAR := Color(0, 0, 0, 0)


static func noise(sd: float, i: int) -> float:
	return fposmod(sin(sd * 12.9898 + float(i) * 78.233) * 43758.5453, 1.0) - 0.5


## Part du tremblement conservée (0..1). Style V3 : trait propre, plus aucun tremblement.
const JITTER_SCALE := 0.0


static func jitter(pts: PackedVector2Array, sd: float, amp: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		out[i] = pts[i] + Vector2(noise(sd, i * 2), noise(sd, i * 2 + 1)) * 2.0 * amp * JITTER_SCALE
	return out


## Niveau de détail du dessin : 0 aplats nus, 1 aplats grainés, 2 complet (ombre douce à droite et en bas, ombres portées).
static var detail: int = 2
## Coins légèrement arrondis sur les polygones simples (formes « molles » du style V3).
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
## Le grain assombrit l'aplat de 4,3 % en moyenne (il varie de 0,915 à 1,0) : l'aplat est éclairci d'autant avant d'être posé.
const GRAIN_LOW := 0.915
const GRAIN_GAIN := 1.045
const LIGHT_DIR := Vector2(-0.7071, -0.7071)   # la lumière vient du haut à gauche
const SHADE_DIR := Vector2(0.7071, 0.7071)
## Volume V3 (kit.vol des planches) : l'ombre est la forme décalée vers le bas-droite, fondue vers l'intérieur.
const SHADE_OFFSET := Vector2(4.5, 4.0)
const SHADE_SPREAD := 1.7      # le fondu s'étire sur 1,7 fois le décalage
const SHADE_ALPHA := 0.30      # part d'ombre violette au bord (24 % en moyenne sur la bande)
const DROP_OFFSET := Vector2(2.5, 4.0)   # ombre portée sous les grandes formes
const DROP_ALPHA := 0.13
const CORNER_CUT := 3.0        # arrondi des coins d'un polygone simple, en pixels (jamais plus du dixième de l'arête)
const PAPER_VEIL := 0.04       # opacité maximale du voile de papier plein écran

## Compteur de debug (désactivé par défaut) : nombre de commandes de dessin émises par Sketch, par nœud.
## Types : 0 polygones, 1 polylignes, 2 multilignes, 3 textes, 4 formes (appels à shape/rrect/circle).
static var stats_on: bool = false
static var stat_total := PackedInt32Array([0, 0, 0, 0, 0])
static var stat_nodes: Dictionary = {}   # instance_id -> PackedInt32Array (mêmes types)
## Tampons dessinés pendant que `stats_on` est vrai (tests) : [instance_id du nœud, mot, couleur], dans l'ordre.
static var stamp_log: Array = []

static var _grain: ImageTexture
static var _paper: ImageTexture


## Bruit de valeur lissé et répétable (grille de `cells` cases sur le carré unité) : 0..1.
static func _cloud(x: float, y: float, cells: int, sd: float) -> float:
	var fx := x * cells
	var fy := y * cells
	var ix := int(floor(fx))
	var iy := int(floor(fy))
	var tx := fx - ix
	var ty := fy - iy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a := _lattice(ix, iy, cells, sd)
	var b := _lattice(ix + 1, iy, cells, sd)
	var c := _lattice(ix, iy + 1, cells, sd)
	var d := _lattice(ix + 1, iy + 1, cells, sd)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _lattice(ix: int, iy: int, cells: int, sd: float) -> float:
	return fposmod(sin(float(posmod(ix, cells)) * 127.1 + float(posmod(iy, cells)) * 311.7 + sd) * 43758.5453, 1.0)


## Texture de grain (multiplicative) posée sur chaque aplat : un grain de papier fin et des nuances très douces.
## Aucune trame, aucune hachure. Valeurs de GRAIN_LOW à 1,0.
static func grain_texture() -> ImageTexture:
	if _grain != null:
		return _grain
	var n := GRAIN_SIZE
	var h := PackedFloat32Array()
	h.resize(n * n)
	for y in n:
		for x in n:
			h[y * n + x] = fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		var yu := posmod(y - 1, n) * n
		var yd := posmod(y + 1, n) * n
		for x in n:
			# grain fin, à peine flouté (moyenne pondérée avec les quatre voisins, répétable d'un bord à l'autre)
			var fine := 0.6 * h[y * n + x] + 0.1 * (h[y * n + posmod(x - 1, n)] + h[y * n + posmod(x + 1, n)] + h[yu + x] + h[yd + x])
			var soft_n := _cloud(float(x) / n, float(y) / n, 6, 3.7)
			var v := 1.0 - 0.055 * fine - 0.03 * soft_n
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	_grain = ImageTexture.create_from_image(img)
	return _grain


## Voile de papier à étirer sur tout l'écran (une seule image, très discrète) : de grandes nuances très douces, teintées
## d'ombre violette. Ni taches ni traits. Répétable : peut aussi se poser en tuiles.
static func paper_texture() -> ImageTexture:
	if _paper != null:
		return _paper
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var big := _cloud(float(x) / size, float(y) / size, 4, 9.1)
			var mid := _cloud(float(x) / size, float(y) / size, 9, 5.3)
			img.set_pixel(x, y, Color(SHADOW.r, SHADOW.g, SHADOW.b, PAPER_VEIL * (0.7 * big + 0.3 * mid)))
	_paper = ImageTexture.create_from_image(img)
	return _paper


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
	stamp_log.clear()


static func _cnt(ci: CanvasItem, kind: int, n: int = 1) -> void:
	stat_total[kind] += n
	var id := ci.get_instance_id()
	if not stat_nodes.has(id):
		stat_nodes[id] = PackedInt32Array([0, 0, 0, 0, 0])
	var a: PackedInt32Array = stat_nodes[id]
	a[kind] += n
	stat_nodes[id] = a


## Trait droit et propre. `_sd` et `_amp` (anciens réglages du tremblement) restent dans la signature, sans effet.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color = INK, w: float = 2.5, _sd: float = 1.0, _amp: float = 1.2) -> void:
	if a.distance_squared_to(b) < 0.25:
		return
	if stats_on:
		_cnt(ci, 1)
	ci.draw_line(a, b, col, w, true)


static func _min_side(pts: PackedVector2Array) -> float:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	return minf(hi.x - lo.x, hi.y - lo.y)


## Adoucit les angles d'un polygone fermé : chaque coin est coupé à `k` de la longueur de l'arête, CORNER_CUT pixels au plus
## (un grand rectangle garde ses côtés droits, seuls ses coins s'arrondissent).
static func _chaikin(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	var n := pts.size()
	var out := PackedVector2Array()
	out.resize(n * 2)
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var length := a.distance_to(b)
		var c := minf(k, CORNER_CUT / length) if length > 0.01 else k
		out[i * 2] = a.lerp(b, c)
		out[i * 2 + 1] = a.lerp(b, 1.0 - c)
	return out


## Aplat grainé, ombre portée (grandes formes) et ombre intérieure du style V3, en UNE commande (un tableau de triangles).
## L'ombre intérieure longe les bords tournés vers le bas-droite : c'est la bande comprise entre le contour et le contour
## décalé de SHADE_OFFSET, fondue vers l'intérieur (ombre violette au bord, rien au bout). Renvoie false si le polygone ne se
## triangule pas (rien n'est alors dessiné).
static func _volume(rid: RID, p: PackedVector2Array, f: Color, big: bool) -> bool:
	var tris := Geometry2D.triangulate_polygon(p)
	if tris.is_empty():
		return false
	var m := p.size()
	# normale sortante, épaisseur et opacité de l'ombre pour chaque arête
	var en := PackedVector2Array()
	en.resize(m)
	var ek := PackedFloat32Array()
	ek.resize(m)
	var ea := PackedFloat32Array()
	ea.resize(m)
	var area2 := 0.0
	var perimeter := 0.0
	for i in m:
		var a := p[i]
		var b := p[(i + 1) % m]
		area2 += a.x * b.y - b.x * a.y
		var dd := b - a
		var l := dd.length()
		perimeter += l
		en[i] = Vector2(dd.y, -dd.x) / l if l > 0.001 else Vector2.ZERO
	var sgn := 1.0 if area2 >= 0.0 else -1.0
	var kmax := 0.3 * absf(area2) / maxf(perimeter, 1.0)   # jamais plus du tiers de l'épaisseur de la forme
	for i in m:
		en[i] *= sgn
		var t := maxf(0.0, en[i].dot(SHADE_OFFSET))
		ek[i] = minf(t * SHADE_SPREAD, kmax)
		ea[i] = SHADE_ALPHA * f.a * minf(t / 2.5, 1.0)
	var count := m * 3 + (m if big else 0)
	var pts := PackedVector2Array()
	pts.resize(count)
	var cols := PackedColorArray()
	cols.resize(count)
	var idx := PackedInt32Array()
	var base := 0
	if big:
		var drop := Color(SHADOW.r, SHADOW.g, SHADOW.b, DROP_ALPHA * f.a)
		for i in m:
			pts[i] = p[i] + DROP_OFFSET
			cols[i] = drop
		idx.append_array(tris)
		base = m
	for i in m:
		pts[base + i] = p[i]
		cols[base + i] = f
	for t in tris:
		idx.append(base + t)
	var b0 := base + m
	var clear := Color(SHADOW.r, SHADOW.g, SHADOW.b, 0.0)
	for i in m:
		var prev := (i + m - 1) % m
		var n1 := en[prev]
		var n2 := en[i]
		var k1 := ek[prev]
		var k2 := ek[i]
		var off := Vector2.ZERO
		if k1 > 0.0 or k2 > 0.0:
			var det := n1.x * n2.y - n1.y * n2.x
			if absf(det) > 0.08:
				# coin : intersection des deux bords décalés vers l'intérieur (n1·off = -k1, n2·off = -k2)
				off = Vector2((-k1 * n2.y + k2 * n1.y) / det, (-k2 * n1.x + k1 * n2.x) / det)
				var lim := maxf(k1, k2) * 2.2
				if off.length_squared() > lim * lim:
					off = off.normalized() * lim
			else:
				var nv := n1 + n2
				off = -nv.normalized() * (k1 + k2) * 0.5 if nv.length_squared() > 0.0001 else -n2 * k2
		pts[b0 + 2 * i] = p[i]
		cols[b0 + 2 * i] = Color(SHADOW.r, SHADOW.g, SHADOW.b, maxf(ea[prev], ea[i]))
		pts[b0 + 2 * i + 1] = p[i] + off
		cols[b0 + 2 * i + 1] = clear
	for i in m:
		if ek[i] <= 0.0:
			continue
		var o1 := b0 + 2 * i
		var o2 := b0 + 2 * ((i + 1) % m)
		idx.append(o1)
		idx.append(o2)
		idx.append(o2 + 1)
		idx.append(o1)
		idx.append(o2 + 1)
		idx.append(o1 + 1)
	var uvs := PackedVector2Array()
	uvs.resize(count)
	for i in count:
		uvs[i] = pts[i] / GRAIN_TILE
	RenderingServer.canvas_item_add_triangle_array(rid, idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), grain_texture().get_rid())
	return true


## Polygone rempli + cerne. `w <= 0` : pas de cerne. `relief` : volume V3 (ombre douce à droite et en bas, ombre portée sous
## les grandes formes). Le trait est propre : `_sd` et `_amp` (anciens réglages du tremblement) restent dans la signature,
## sans effet.
static func shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, _sd: float = 1.0, _amp: float = 1.2, closed: bool = true, relief: bool = true) -> void:
	if stats_on:
		_cnt(ci, 4)
		if fill.a > 0.0 and pts.size() >= 3:
			_cnt(ci, 0)
		if w > 0.0 and pts.size() >= 2:
			_cnt(ci, 1)
	if fill.a > 0.0 and detail >= 1 and ci.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
		ci.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le grain se répète sur l'aplat
	paint(ci.get_canvas_item(), pts, fill, stroke, w, closed, relief)


## Le dessin de `shape`, adressé au RID d'un élément de canevas : sert aussi aux StyleBox faits main (voir PaperBox).
## L'élément doit répéter ses textures (`texture_repeat`), sinon le grain s'étire au lieu de se répéter.
static func paint(rid: RID, pts: PackedVector2Array, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, closed: bool = true, relief: bool = true) -> void:
	if pts.size() < 2:
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for pt0 in pts:
		lo = lo.min(pt0)
		hi = hi.max(pt0)
	var bsize := hi - lo
	var min_side := minf(bsize.x, bsize.y)
	var d := detail
	var p := pts
	if soft and closed and d >= 1 and pts.size() >= 3 and pts.size() <= 16 and min_side >= 12.0:
		p = _chaikin(pts, 0.1)   # (pas sur les petites formes : points quasi confondus => échec de triangulation)
	if fill.a > 0.0 and p.size() >= 3:
		if d <= 0:
			RenderingServer.canvas_item_add_polygon(rid, p, PackedColorArray([fill]))
		else:
			var f := Color(minf(fill.r * GRAIN_GAIN, 1.0), minf(fill.g * GRAIN_GAIN, 1.0), minf(fill.b * GRAIN_GAIN, 1.0), fill.a)
			var vol := relief and d >= 2 and closed and fill.a > 0.5 and min_side >= 10.0
			if not (vol and _volume(rid, p, f, bsize.x * bsize.y > 5000.0)):
				# détail 1, petite forme ou forme sans relief : un aplat unique, grainé
				var uv := PackedVector2Array()
				uv.resize(p.size())
				for i in p.size():
					uv[i] = p[i] / GRAIN_TILE
				RenderingServer.canvas_item_add_polygon(rid, p, PackedColorArray([f]), uv, grain_texture().get_rid())
	if w <= 0.0:
		return
	var loop := p.duplicate()
	if closed:
		loop.append(p[0])
		if stroke.a >= 0.99 and p.size() >= 3:
			loop.append(p[1])   # referme proprement le coin de départ (trait opaque : aucun double passage visible)
	RenderingServer.canvas_item_add_polyline(rid, loop, PackedColorArray([stroke]), w, d >= 1)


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
	var n := clampi(int(r * 2.2), 8, 20 if r < 36.0 else 32)   # peu de points pour un petit cercle, assez pour qu'un grand reste rond
	shape(ci, ellipse_pts(c, r, r, n), fill, stroke, w, sd, r * 0.03 + 0.5)


static func rrect(ci: CanvasItem, r: Rect2, rad: float, fill: Color = CLEAR, stroke: Color = INK, w: float = 2.5, sd: float = 1.0, relief: bool = true) -> void:
	# petit rayon : moins de points par coin (ils seraient presque confondus)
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


## Tampon : cadre aux coins ronds, légèrement incliné, et texte machine à écrire, à l'encre de la couleur donnée (le rouge
## des tampons par défaut ; dans le jeu : Access.stamp_col). Trait propre, sans aplat : le papier se voit au travers ; le
## texte à l'encre pleine (il se lit en 12 à 14 px, la nuit comprise). `alpha` : pour l'effacer en fondu.
static func stamp(ci: CanvasItem, s: String, center: Vector2, font_size: int, col: Color = STAMP_INK, angle: float = -0.05, zoom: float = 1.0, alpha: float = 1.0) -> void:
	if stats_on:
		stamp_log.append([ci.get_instance_id(), s, col])
	var w := Ui.title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 18.0
	var h := font_size + 12.0
	ci.draw_set_transform(center, angle, Vector2(zoom, zoom))
	rrect(ci, Rect2(-w * 0.5, -h * 0.5, w, h), 4.0, CLEAR, Color(col, 0.85 * alpha), 2.4, 61.0)
	if stats_on:
		_cnt(ci, 3)
	ci.draw_string(Ui.title, Vector2(-w * 0.5, font_size * 0.36), s, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, Color(col, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Coup de tampon, le geste du tampon CLASSÉ : il s'abat en 0,2 s (de 190 % à sa taille, en dépassant un peu, d'abord plus
## penché), reste, puis s'efface sur ses 0,4 dernières secondes. `age` : temps écoulé depuis le coup ; `left` : temps qu'il
## lui reste à l'écran. Mouvements réduits : posé d'un coup, le fondu de sortie reste.
static func stamp_blow(ci: CanvasItem, s: String, center: Vector2, font_size: int, col: Color, angle: float, age: float, left: float) -> void:
	var fade := clampf(left / 0.4, 0.0, 1.0)
	if Access.reduced_motion:
		stamp(ci, s, center, font_size, col, angle, 1.0, fade)
		return
	var k := clampf(age / 0.2, 0.0, 1.0)
	var m := k - 1.0
	var back := 1.0 + 2.70158 * m * m * m + 1.70158 * m * m   # « ease-out back » : de 0 à 1 en dépassant un peu
	stamp(ci, s, center, font_size, col, angle - 0.10 * (1.0 - k), lerpf(1.9, 1.0, back), fade * clampf(age / 0.06, 0.0, 1.0))
