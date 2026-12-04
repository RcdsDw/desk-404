class_name Background
extends Control
## Décor statique du guichet : mur en dégradé, lampe, fenêtre, horloge (4h04), classeurs, affiche, plante.
## Dessiné une seule fois (aucun _process). Les rectangles de HOTSPOTS correspondent à ce qui est dessiné.

const WALL := Color("#dedcd3")
const LIGHT := Color(0.96, 0.93, 0.78, 0.10)
const LAMP_X := 440.0

## Zones interactives (coordonnées écran), utilisées par le lead pour les easter eggs.
const HOTSPOTS := {
	"clock": Rect2(770.0, 40.0, 80.0, 80.0),
	"window": Rect2(70.0, 170.0, 130.0, 130.0),
	"lamp": Rect2(394.0, 50.0, 92.0, 41.0),
	"plant_wall": Rect2(773.0, 232.0, 44.0, 68.0),
	"cabinet_left": Rect2(50.0, 320.0, 100.0, 110.0),
	"cabinet_right": Rect2(740.0, 300.0, 100.0, 130.0),
	"poster": Rect2(770.0, 136.0, 84.0, 64.0),
}


## Vrai pour l'instance interne qui vit dans la texture cuite (voir BakedLayer) : même dessin, rendu une seule fois.
var art_only: bool = false
var _suppress: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	if art_only or not BakedLayer.available():
		return
	# Le décor ne change jamais : en rendu logiciel (ou qualité <= 1) on le cuit dans une texture (1 quad au lieu de ~250 primitives
	# plein écran rasterisées à chaque image). Le dessin vectoriel reste visible tant que la texture n'est pas prête.
	var layer := BakedLayer.new(_make_art, Vector2(1280.0, 720.0))
	layer.opaque = true   # le mur couvre tout l'écran : copie sans mélange
	layer.baked.connect(_on_baked)
	add_child(layer)


func _make_art() -> Control:
	var b := Background.new()
	b.art_only = true
	b.size = Vector2(1280.0, 720.0)
	return b


func _on_baked() -> void:
	_suppress = true
	queue_redraw()


func _draw() -> void:
	if _suppress:
		return
	var old := Sketch.detail
	if art_only:
		Sketch.detail = Sketch.bake_detail()
	_paint()
	Sketch.detail = old


func _paint() -> void:
	# Fond papier + panneau droit
	draw_rect(Rect2(0, 0, 1280, 720), Sketch.PAPER)
	draw_rect(Rect2(880, 0, 400, 720), Sketch.PAPER_DARK)

	_draw_wall()
	_draw_texture()
	_draw_baseboard()

	# Séparateur vertical
	Sketch.line(self, Vector2(884, 0), Vector2(884, 720), Sketch.INK, 2.5, 12.0, 1.4)
	draw_line(Vector2(881, 0), Vector2(881, 720), Color(Sketch.INK, 0.10), 3.0, true)

	_draw_light_pool()
	_draw_extras()
	_draw_lamp()
	_draw_window()
	_draw_clock()
	_draw_cabinet(HOTSPOTS["cabinet_left"], 3, 21.0)
	_draw_cabinet(HOTSPOTS["cabinet_right"], 3, 22.0)
	_draw_plant(Vector2(795, 300))


# ---------------------------------------------------------------- aides

func _vgrad(r: Rect2, top: Color, bot: Color) -> void:
	draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))


func _hgrad(r: Rect2, left: Color, right: Color) -> void:
	draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([left, right, right, left]))


## Ombre portée douce d'un rectangle sur le mur (3 couches de plus en plus larges et claires).
func _wall_shadow(r: Rect2, off: Vector2, rad: float, alpha: float) -> void:
	for k in 3:
		var g: float = 1.0 + k * 3.5
		var rr := Rect2(r.position + off - Vector2(g, g) * 0.3, r.size + Vector2(g, g) * 0.6)
		draw_colored_polygon(Sketch.rrect_pts(rr, rad + g, 4), Color(0.16, 0.13, 0.10, alpha * (1.0 - k * 0.28)))


func _wall_col(x: float, y: float) -> Color:
	var t: float = clampf(Vector2((x - LAMP_X) * 0.85, y - 70.0).length() / 560.0, 0.0, 1.0)
	var c := WALL.lightened(0.085 * (1.0 - t)).darkened(0.13 * t * t + 0.03 * clampf(y / 700.0, 0.0, 1.0))
	return c.lerp(Color("#d4d0c4"), 0.10 * t)


func _draw_wall() -> void:
	# dégradé du mur : plus clair autour de la lampe, plus sombre dans les coins (grille de quadrilatères)
	var cols: int = 11
	var rows: int = 9
	var cw: float = 880.0 / cols
	var rh: float = 700.0 / rows
	for j in rows:
		for i in cols:
			var x0: float = i * cw
			var y0: float = j * rh
			draw_polygon(
				PackedVector2Array([Vector2(x0, y0), Vector2(x0 + cw + 0.5, y0), Vector2(x0 + cw + 0.5, y0 + rh + 0.5), Vector2(x0, y0 + rh + 0.5)]),
				PackedColorArray([_wall_col(x0, y0), _wall_col(x0 + cw, y0), _wall_col(x0 + cw, y0 + rh), _wall_col(x0, y0 + rh)]))
	# lambris sombre sous la ligne du bureau (visible sur les côtés) avec lisse
	_vgrad(Rect2(0, 436, 880, 270), Color(Sketch.WOOD_DARK, 0.10), Color(Sketch.WOOD_DARK, 0.22))
	var panels := PackedVector2Array()
	for k in 9:
		var px: float = 10.0 + k * 110.0
		panels.append(Vector2(px, 452)); panels.append(Vector2(px, 692))
	draw_multiline(panels, Color(Sketch.INK, 0.06), 2.0, true)
	draw_rect(Rect2(0, 430, 880, 7), Color(Sketch.WOOD_LIGHT, 0.55))
	draw_line(Vector2(0, 430), Vector2(880, 430), Color(Sketch.CREAM, 0.55), 1.5, true)
	draw_line(Vector2(0, 437), Vector2(880, 437), Color(Sketch.INK, 0.14), 2.0, true)
	# occlusion ambiante contre le bord du bureau (hors fiche d'âme)
	_vgrad(Rect2(284, 396, 456, 22), Color(Sketch.INK, 0.0), Color(Sketch.INK, 0.11))
	_vgrad(Rect2(840, 396, 40, 22), Color(Sketch.INK, 0.0), Color(Sketch.INK, 0.11))
	# corniche en haut : bande qui s'assombrit vers le plafond
	_vgrad(Rect2(0, 0, 880, 26), Color(Sketch.INK, 0.16), Color(Sketch.INK, 0.0))
	draw_line(Vector2(0, 5), Vector2(880, 5), Color(Sketch.CREAM, 0.5), 2.0, true)
	draw_line(Vector2(0, 8), Vector2(880, 8), Color(Sketch.INK, 0.10), 2.0, true)
	draw_line(Vector2(0, 12), Vector2(880, 12), Color(Sketch.CREAM, 0.25), 1.5, true)
	# légère ombre contre le séparateur et sur le bord gauche
	_hgrad(Rect2(852, 0, 28, 700), Color(Sketch.INK, 0.0), Color(Sketch.INK, 0.08))
	_hgrad(Rect2(0, 0, 24, 700), Color(Sketch.INK, 0.07), Color(Sketch.INK, 0.0))
	# papier peint : bandes verticales à peine visibles
	var stripes := PackedVector2Array()
	for k in 8:
		var sx: float = 55.0 + k * 110.0
		stripes.append(Vector2(sx, 14)); stripes.append(Vector2(sx, 428))
	draw_multiline(stripes, Color(Sketch.WOOD_DARK, 0.035), 22.0, false)


func _draw_texture() -> void:
	# plâtre : texture papier en tuiles + moucheture de petits tirets
	draw_texture_rect(Sketch.paper_texture(), Rect2(0, 0, 880, 700), true)
	var dark := PackedVector2Array()
	var light := PackedVector2Array()
	for i in 420:
		var x: float = (Sketch.noise(41.0, i) + 0.5) * 874.0
		var y: float = (Sketch.noise(43.0, i) + 0.5) * 694.0
		var a: float = (Sketch.noise(47.0, i) + 0.5) * PI
		var d := Vector2(cos(a), sin(a)) * (2.0 + (Sketch.noise(49.0, i) + 0.5) * 3.0)
		if i % 3 == 0:
			light.append(Vector2(x, y)); light.append(Vector2(x, y) + d)
		else:
			dark.append(Vector2(x, y)); dark.append(Vector2(x, y) + d)
	draw_multiline(dark, Color(Sketch.INK, 0.06), 1.2, true)
	draw_multiline(light, Color(Sketch.CREAM, 0.32), 1.5, true)
	# grain discret
	for i in 70:
		var gx: float = (Sketch.noise(1.7, i) + 0.5) * 876.0
		var gy: float = (Sketch.noise(3.1, i) + 0.5) * 696.0
		var gr: float = 1.0 + (Sketch.noise(5.3, i) + 0.5) * 1.5
		draw_circle(Vector2(gx, gy), gr, Color(Sketch.INK, 0.05))
	# taches d'humidité très légères, en halos
	for q in [Vector2(30, 250), Vector2(240, 396), Vector2(600, 40), Vector2(850, 360), Vector2(130, 620)]:
		draw_circle(q, 34.0, Color(Sketch.WOOD_DARK, 0.022))
		draw_circle(q, 22.0, Color(Sketch.WOOD_DARK, 0.026))
		draw_circle(q, 11.0, Color(Sketch.WOOD_DARK, 0.03))
	# fissures
	var c1 := PackedVector2Array([Vector2(262, 296), Vector2(270, 318), Vector2(260, 338), Vector2(268, 362), Vector2(258, 384)])
	draw_polyline(c1, Color(Sketch.INK, 0.26), 1.3, true)
	draw_polyline(PackedVector2Array([Vector2(270, 318), Vector2(284, 326), Vector2(290, 340)]), Color(Sketch.INK, 0.20), 1.0, true)
	draw_polyline(Transform2D(0.0, Vector2(1.6, 0.0)) * c1, Color(Sketch.CREAM, 0.35), 1.0, true)
	var c2 := PackedVector2Array([Vector2(852, 190), Vector2(846, 214), Vector2(856, 236), Vector2(848, 262)])
	draw_polyline(c2, Color(Sketch.INK, 0.24), 1.2, true)
	draw_polyline(Transform2D(0.0, Vector2(1.6, 0.0)) * c2, Color(Sketch.CREAM, 0.35), 1.0, true)


func _draw_baseboard() -> void:
	# plinthe en bois avec relief, puis sol en perspective
	var pr := Rect2(0, 696, 880, 18)
	_vgrad(pr, Sketch.WOOD_LIGHT.lightened(0.08), Sketch.WOOD_LIGHT.darkened(0.14))
	draw_line(Vector2(0, 697), Vector2(880, 697), Color(Sketch.CREAM, 0.55), 2.0, true)
	draw_line(Vector2(0, 706), Vector2(880, 706), Color(Sketch.INK, 0.12), 1.5, true)
	Sketch.line(self, Vector2(0, 696), Vector2(880, 696), Sketch.INK, 2.2, 11.0, 1.0)
	var vein := PackedVector2Array()
	for k in 16:
		var vy: float = 699.0 + (k % 4) * 3.5
		var vx: float = k * 56.0 + 8.0
		vein.append(Vector2(vx, vy)); vein.append(Vector2(vx + 36.0 + (Sketch.noise(8.0, k) + 0.5) * 22.0, vy + Sketch.noise(9.0, k) * 2.0))
	draw_multiline(vein, Color(Sketch.WOOD_DARK, 0.5), 1.2, true)
	# sol : plus sombre, lames qui fuient
	_vgrad(Rect2(0, 714, 880, 6), Sketch.WOOD_DARK.darkened(0.1), Sketch.WOOD_DARK.darkened(0.32))
	var planks := PackedVector2Array()
	for k in 14:
		var fx: float = k * 66.0 + 10.0
		planks.append(Vector2(fx, 714)); planks.append(Vector2(fx + (fx - 440.0) * 0.04, 720))
	draw_multiline(planks, Color(Sketch.INK, 0.25), 1.2, true)
	draw_line(Vector2(0, 714), Vector2(880, 714), Color(Sketch.INK, 0.35), 1.5, true)
	# ombre de la plinthe sur le mur au-dessus
	_vgrad(Rect2(0, 686, 880, 10), Color(Sketch.INK, 0.0), Color(Sketch.INK, 0.10))


func _draw_light_pool() -> void:
	# cône de lumière de la lampe : dégradé (clair en haut, qui s'éteint vers le bas), deux couches
	var cx: float = LAMP_X
	var top_c := Color(0.97, 0.94, 0.78, 0.17)
	var bot_c := Color(0.97, 0.94, 0.78, 0.0)
	draw_polygon(
		PackedVector2Array([Vector2(cx - 42, 80), Vector2(cx + 42, 80), Vector2(cx + 150, 420), Vector2(cx - 150, 420)]),
		PackedColorArray([top_c, top_c, bot_c, bot_c]))
	var top2 := Color(0.98, 0.95, 0.80, 0.12)
	draw_polygon(
		PackedVector2Array([Vector2(cx - 30, 80), Vector2(cx + 30, 80), Vector2(cx + 80, 400), Vector2(cx - 80, 400)]),
		PackedColorArray([top2, top2, bot_c, bot_c]))
	# flaque de lumière sur le mur, au-dessus du bureau (empilement d'ellipses)
	for k in 6:
		var f: float = 1.0 - k * 0.15
		draw_colored_polygon(Sketch.ellipse_pts(Vector2(cx, 408), 175.0 * f, 40.0 * f, 24), Color(0.98, 0.95, 0.80, 0.035))
	# halo autour de la lampe
	for k in 5:
		draw_circle(Vector2(cx, 84), 70.0 - k * 12.0, Color(0.98, 0.94, 0.78, 0.03))


func _draw_extras() -> void:
	# néon éteint au plafond (hors zones libres : x 470..740, y 6..22)
	var tube := Rect2(480, 8, 250, 10)
	_wall_shadow(tube, Vector2(3, 6), 4.0, 0.09)
	_vgrad(tube, Sketch.CREAM.lightened(0.1), Sketch.CREAM.darkened(0.14))
	Sketch.rrect(self, tube, 4.0, Sketch.CLEAR, Sketch.INK_SOFT, 2.0, 120.0)
	draw_line(Vector2(486, 11), Vector2(724, 11), Color(1, 1, 1, 0.5), 1.5, true)
	draw_rect(Rect2(480, 8, 7, 10), Color(Sketch.STONE, 0.7))
	draw_rect(Rect2(723, 8, 7, 10), Color(Sketch.STONE, 0.7))
	Sketch.line(self, Vector2(500, 18), Vector2(500, 26), Sketch.INK_SOFT, 2.0, 121.0, 0.2)
	Sketch.line(self, Vector2(710, 18), Vector2(710, 26), Sketch.INK_SOFT, 2.0, 122.0, 0.2)
	# affiche « Veuillez patienter » au-dessus du classeur de droite
	var poster: Rect2 = HOTSPOTS["poster"]
	_wall_shadow(poster, Vector2(5, 6), 3.0, 0.11)
	_vgrad(poster, Sketch.CREAM.lightened(0.05), Sketch.CREAM.darkened(0.08))
	Sketch.rrect(self, poster, 3.0, Sketch.CLEAR, Sketch.INK_SOFT, 1.8, 123.0)
	Sketch.title(self, "Veuillez", Vector2(poster.position.x, poster.position.y + 28.0), 14, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, poster.size.x)
	Sketch.title(self, "patienter", Vector2(poster.position.x, poster.position.y + 50.0), 14, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, poster.size.x)
	# ruban adhésif aux coins, coin corné
	var tape := Color(Sketch.GOLD, 0.45)
	draw_colored_polygon(PackedVector2Array([Vector2(poster.position.x + 3, poster.position.y + 1), Vector2(poster.position.x + 15, poster.position.y + 1), Vector2(poster.position.x + 3, poster.position.y + 11)]), tape)
	draw_colored_polygon(PackedVector2Array([Vector2(poster.end.x - 3, poster.position.y + 1), Vector2(poster.end.x - 15, poster.position.y + 1), Vector2(poster.end.x - 3, poster.position.y + 11)]), tape)
	Sketch.shape(self, PackedVector2Array([Vector2(poster.end.x - 12, poster.end.y - 1), Vector2(poster.end.x - 1, poster.end.y - 12), Vector2(poster.end.x - 12, poster.end.y - 12)]), Sketch.PAPER_DARK, Sketch.INK_SOFT, 1.2, 125.0, 0.2)
	Sketch.line(self, Vector2(784, 246), Vector2(826, 246), Color(Sketch.INK_SOFT, 0.6), 1.2, 124.0, 0.3)


func _draw_lamp() -> void:
	var cx: float = LAMP_X
	# ombre de l'abat-jour sur le mur
	draw_colored_polygon(Sketch.ellipse_pts(Vector2(cx + 14, 76), 52.0, 11.0, 18), Color(0.16, 0.13, 0.10, 0.07))
	# fil + reflet
	Sketch.line(self, Vector2(cx, 0), Vector2(cx, 50), Sketch.INK, 2.0, 31.0, 0.6)
	draw_line(Vector2(cx - 1.5, 0), Vector2(cx - 1.5, 48), Color(Sketch.CREAM, 0.5), 1.0, true)
	# douille
	Sketch.rrect(self, Rect2(cx - 5, 42, 10, 9), 3.0, Sketch.STONE, Sketch.INK, 1.8, 33.0)
	# abat-jour : dégradé gauche clair, droite sombre
	var shade := PackedVector2Array([Vector2(cx - 22, 50), Vector2(cx + 22, 50), Vector2(cx + 46, 80), Vector2(cx - 46, 80)])
	var gl := Sketch.GOLD.lightened(0.18)
	var gd := Sketch.GOLD.darkened(0.14)
	draw_polygon(shade, PackedColorArray([gl, gd, gd, gl]))
	# lumière qui filtre par le bas de l'abat-jour
	_vgrad(Rect2(cx - 40, 68, 80, 12), Color(Sketch.CREAM, 0.0), Color(Sketch.CREAM, 0.35))
	var ribs := PackedVector2Array()
	for k in 5:
		var f: float = -0.8 + k * 0.4
		ribs.append(Vector2(cx + 22 * f, 52)); ribs.append(Vector2(cx + 46 * f, 79))
	draw_multiline(ribs, Color(Sketch.INK, 0.10), 1.2, true)
	Sketch.shape(self, shade, Sketch.CLEAR, Sketch.INK, 2.5, 32.0, 1.0)
	draw_line(Vector2(cx - 16, 54), Vector2(cx - 33, 77), Color(Sketch.CREAM, 0.6), 2.5, true)
	# ampoule + halo
	draw_circle(Vector2(cx, 85), 15.0, Color(0.98, 0.95, 0.80, 0.14))
	draw_circle(Vector2(cx, 85), 10.0, Color(0.98, 0.95, 0.80, 0.22))
	draw_circle(Vector2(cx, 85), 6.0, Sketch.CREAM)
	draw_circle(Vector2(cx - 2, 83), 2.0, Color(1, 1, 1, 0.8))


func _draw_window() -> void:
	var r: Rect2 = HOTSPOTS["window"]
	# ciel en dégradé
	var sky_top := Sketch.DUST_BLUE.darkened(0.16)
	var sky_bot := Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.5)
	_vgrad(r, sky_top, sky_bot)
	# halo de la lune puis croissant
	draw_circle(Vector2(108, 210), 26.0, Color(Sketch.CREAM, 0.10))
	draw_circle(Vector2(108, 210), 19.0, Color(Sketch.CREAM, 0.12))
	draw_arc(Vector2(108, 210), 11.0, PI * 0.45, PI * 1.55, 14, Sketch.CREAM, 7.0, true)
	draw_arc(Vector2(108, 210), 11.0, PI * 0.55, PI * 1.45, 12, Color(1, 1, 0.95, 0.7), 3.0, true)
	# étoiles
	var stars: Array[Vector2] = [
		Vector2(150, 192), Vector2(180, 208), Vector2(135, 236),
		Vector2(88, 252), Vector2(184, 244),
	]
	for k in stars.size():
		var s: Vector2 = stars[k]
		var sz: float = 2.5 + float(k % 2)
		draw_line(s + Vector2(-sz, 0), s + Vector2(sz, 0), Color(Sketch.CREAM, 0.8), 1.2, true)
		draw_line(s + Vector2(0, -sz), s + Vector2(0, sz), Color(Sketch.CREAM, 0.8), 1.2, true)
	# petit nuage
	var cloud := Color(Sketch.CREAM, 0.7)
	draw_circle(Vector2(160, 270), 8.0, cloud)
	draw_circle(Vector2(171, 267), 10.0, cloud)
	draw_circle(Vector2(183, 271), 7.5, cloud)
	draw_rect(Rect2(160, 270, 23, 8), cloud)
	# ville lointaine (plus claire, plus petite) puis proche (plus sombre)
	var far_c := Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.3)
	draw_colored_polygon(PackedVector2Array([
		Vector2(70, 300), Vector2(70, 284), Vector2(82, 284), Vector2(82, 276), Vector2(94, 276), Vector2(94, 286),
		Vector2(108, 286), Vector2(108, 272), Vector2(120, 272), Vector2(120, 282), Vector2(138, 282), Vector2(138, 278),
		Vector2(152, 278), Vector2(152, 288), Vector2(170, 288), Vector2(170, 280), Vector2(186, 280), Vector2(186, 286),
		Vector2(200, 286), Vector2(200, 300)]), far_c)
	var near_c := Sketch.DUST_BLUE.darkened(0.12)
	draw_colored_polygon(PackedVector2Array([
		Vector2(70, 300), Vector2(70, 292), Vector2(90, 292), Vector2(90, 286), Vector2(104, 286), Vector2(104, 294),
		Vector2(128, 294), Vector2(128, 289), Vector2(146, 289), Vector2(146, 296), Vector2(172, 296), Vector2(172, 290),
		Vector2(188, 290), Vector2(188, 295), Vector2(200, 295), Vector2(200, 300)]), near_c)
	for q in [Vector2(94, 289), Vector2(110, 297), Vector2(134, 292), Vector2(178, 293)]:
		draw_rect(Rect2(q, Vector2(2, 3)), Color(Sketch.GOLD.lightened(0.3), 0.7))
	# reflets doux sur la vitre
	draw_colored_polygon(PackedVector2Array([Vector2(82, 296), Vector2(110, 296), Vector2(178, 174), Vector2(150, 174)]), Color(Sketch.CREAM, 0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(120, 296), Vector2(132, 296), Vector2(196, 180), Vector2(184, 180)]), Color(Sketch.CREAM, 0.12))
	# ombre intérieure sous le cadre (profondeur)
	_vgrad(Rect2(r.position.x + 6, r.position.y + 6, r.size.x - 12, 14), Color(Sketch.INK, 0.20), Color(Sketch.INK, 0.0))
	_hgrad(Rect2(r.position.x + 6, r.position.y + 6, 12, r.size.y - 12), Color(Sketch.INK, 0.14), Color(Sketch.INK, 0.0))
	# cadre : haut et gauche éclairés, bas et droite à l'ombre
	var lt := Sketch.WOOD_LIGHT.lightened(0.05)
	var dk := Sketch.WOOD_DARK
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 6), lt)
	draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), lt)
	draw_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 6), dk)
	draw_rect(Rect2(r.end.x - 6, r.position.y, 6, r.size.y), dk)
	# croisillons (avec reflet et ombre)
	var mx: float = r.position.x + r.size.x * 0.5
	var my: float = r.position.y + r.size.y * 0.5
	draw_rect(Rect2(mx - 2.5, r.position.y, 5, r.size.y), Sketch.WOOD)
	draw_rect(Rect2(r.position.x, my - 2.5, r.size.x, 5), Sketch.WOOD)
	draw_line(Vector2(mx - 1.5, r.position.y + 6), Vector2(mx - 1.5, r.end.y - 6), Color(Sketch.CREAM, 0.5), 1.0, true)
	draw_line(Vector2(r.position.x + 6, my - 1.5), Vector2(r.end.x - 6, my - 1.5), Color(Sketch.CREAM, 0.5), 1.0, true)
	draw_line(Vector2(mx + 2.5, r.position.y + 6), Vector2(mx + 2.5, r.end.y - 6), Color(Sketch.INK, 0.18), 1.0, true)
	draw_line(Vector2(r.position.x + 6, my + 2.5), Vector2(r.end.x - 6, my + 2.5), Color(Sketch.INK, 0.18), 1.0, true)
	Sketch.shape(self, Sketch.rrect_pts(r, 2.0, 2), Sketch.CLEAR, Sketch.INK, 3.5, 41.0, 1.0)
	Sketch.line(self, Vector2(mx, r.position.y), Vector2(mx, r.end.y), Sketch.INK, 2.4, 42.0, 0.8)
	Sketch.line(self, Vector2(r.position.x, my), Vector2(r.end.x, my), Sketch.INK, 2.4, 43.0, 0.8)
	# rebord : ombre sur le mur dessous, dessus clair, face avant sombre
	var sill := Rect2(60, 300, 150, 9)
	_vgrad(Rect2(64, 309, 150, 16), Color(Sketch.INK, 0.16), Color(Sketch.INK, 0.0))
	_vgrad(sill, Sketch.WOOD_LIGHT, Sketch.WOOD)
	draw_line(Vector2(61, 301), Vector2(209, 301), Color(Sketch.CREAM, 0.6), 1.5, true)
	Sketch.rrect(self, sill, 2.0, Sketch.CLEAR, Sketch.INK, 2.5, 44.0)


func _draw_clock() -> void:
	var c := Vector2(810, 80)
	var rad := 40.0
	# ombre portée sur le mur
	for k in 3:
		draw_circle(c + Vector2(5, 7), rad + 1.0 + k * 3.0, Color(0.16, 0.13, 0.10, 0.07 - k * 0.018))
	# lunette en laiton, cadran en dégradé concentrique
	draw_circle(c, rad, Sketch.GOLD.darkened(0.1))
	draw_arc(c, rad - 2.0, PI * 1.05, PI * 1.55, 10, Color(Sketch.CREAM, 0.55), 2.5, true)
	draw_arc(c, rad - 2.0, -0.3, PI * 0.55, 10, Color(Sketch.INK, 0.25), 2.5, true)
	draw_circle(c, rad - 5.5, Sketch.CREAM.darkened(0.08))
	draw_circle(c, rad - 7.5, Sketch.CREAM)
	draw_circle(c + Vector2(-4, -5), rad - 13.0, Color(1, 1, 0.97, 0.35))
	Sketch.circle(self, c, rad, Sketch.CLEAR, Sketch.INK, 3.0, 61.0)
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		var dir := Vector2(sin(a), -cos(a))
		var inner: float = rad - (11.0 if i % 3 == 0 else 8.0)
		Sketch.line(self, c + dir * inner, c + dir * (rad - 7.0), Sketch.INK, 2.0 if i % 3 == 0 else 1.5, 62.0 + i, 0.0)
	# 4h04 : aiguille des heures à 122°, minutes à 24°, avec ombre portée
	var ah: float = deg_to_rad(4.0 * 30.0 + 4.0 * 0.5)
	var am: float = deg_to_rad(4.0 * 6.0)
	var eh := c + Vector2(sin(ah), -cos(ah)) * 18.0
	var em := c + Vector2(sin(am), -cos(am)) * 27.0
	draw_line(c + Vector2(1.5, 2.0), eh + Vector2(1.5, 2.0), Color(Sketch.INK, 0.18), 3.5, true)
	draw_line(c + Vector2(1.5, 2.0), em + Vector2(1.5, 2.0), Color(Sketch.INK, 0.18), 2.5, true)
	Sketch.line(self, c, eh, Sketch.INK, 3.5, 80.0, 0.4)
	Sketch.line(self, c, em, Sketch.INK, 2.5, 81.0, 0.4)
	draw_circle(c, 3.0, Sketch.INK)
	draw_circle(c + Vector2(-0.8, -0.8), 1.0, Color(Sketch.CREAM, 0.8))
	# reflet de verre
	draw_arc(c, rad - 10.0, PI * 1.1, PI * 1.4, 8, Color(1, 1, 1, 0.55), 3.0, true)


func _draw_cabinet(r: Rect2, drawers: int, sd: float) -> void:
	# ombre sur le mur : à droite et en dessous, plus marquée près du meuble
	_wall_shadow(r, Vector2(9, 7), 4.0, 0.11)
	# corps métallique : dégradé diagonal (haut-gauche clair, bas-droite sombre)
	var lt := Sketch.STONE.lightened(0.14)
	var dk := Sketch.STONE.darkened(0.16)
	draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([lt, lt.lerp(dk, 0.5), dk, lt.lerp(dk, 0.5)]))
	# reflet vertical de métal brossé + lignes de brossage
	_hgrad(Rect2(r.position.x + r.size.x * 0.12, r.position.y, r.size.x * 0.18, r.size.y), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.10))
	_hgrad(Rect2(r.position.x + r.size.x * 0.30, r.position.y, r.size.x * 0.14, r.size.y), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.0))
	var g := PackedVector2Array()
	for k in 22:
		var y: float = r.position.y + 4.0 + (k + 0.5) * (r.size.y - 8.0) / 22.0
		var x0: float = r.position.x + 3.0 + (Sketch.noise(sd, k) + 0.5) * 10.0
		g.append(Vector2(x0, y)); g.append(Vector2(x0 + 18.0 + (Sketch.noise(sd + 1.0, k) + 0.5) * 40.0, y + Sketch.noise(sd + 2.0, k) * 1.5))
	draw_multiline(g, Color(Sketch.INK, 0.10), 1.0, true)
	# dessus éclairé
	draw_rect(Rect2(r.position.x + 2, r.position.y + 1, r.size.x - 4, 4), Color(Sketch.CREAM, 0.45))
	var dh: float = (r.size.y - 14.0) / float(drawers)
	for k in drawers:
		var top: float = r.position.y + 8.0 + dh * float(k)
		var dr := Rect2(r.position.x + 7.0, top + 2.0, r.size.x - 14.0, dh - 5.0)
		# creux sombre autour du tiroir
		draw_rect(Rect2(dr.position.x - 2, dr.position.y - 2, dr.size.x + 4, dr.size.y + 5), Color(Sketch.INK, 0.20))
		# face du tiroir : dégradé vertical
		_vgrad(dr, Sketch.STONE.lightened(0.04), Sketch.STONE.darkened(0.12))
		draw_line(dr.position + Vector2(2, 1.5), Vector2(dr.end.x - 2, dr.position.y + 1.5), Color(Sketch.CREAM, 0.55), 1.5, true)
		draw_line(Vector2(dr.position.x + 2, dr.end.y - 1.5), Vector2(dr.end.x - 2, dr.end.y - 1.5), Color(Sketch.INK, 0.18), 1.5, true)
		Sketch.rrect(self, dr, 3.0, Sketch.CLEAR, Sketch.INK, 2.0, sd + 1.0 + k)
		# porte-étiquette en laiton + étiquette
		var holder := Rect2(dr.position.x + dr.size.x * 0.5 - 17.0, dr.position.y + 4.0, 34.0, 14.0)
		draw_rect(Rect2(holder.position + Vector2(1, 2), holder.size), Color(Sketch.INK, 0.14))
		draw_rect(holder, Sketch.GOLD.darkened(0.05))
		var lab := Rect2(holder.position + Vector2(2, 2), holder.size - Vector2(4, 4))
		draw_rect(lab, Sketch.CREAM)
		Sketch.line(self, lab.position + Vector2(3, 3), lab.position + Vector2(lab.size.x - 5, 3), Color(Sketch.INK, 0.5), 1.0, sd + 10.0 + k, 0.2)
		Sketch.line(self, lab.position + Vector2(3, 6), lab.position + Vector2(lab.size.x - 11, 6), Color(Sketch.INK, 0.3), 1.0, sd + 11.0 + k, 0.2)
		# poignée encastrée : fente sombre, lèvre claire
		var hy: float = dr.end.y - 10.0
		var hx: float = dr.position.x + dr.size.x * 0.5
		draw_rect(Rect2(hx - 11.0, hy - 1.0, 22.0, 6.0), Color(Sketch.INK, 0.38))
		draw_line(Vector2(hx - 11.0, hy + 6.0), Vector2(hx + 11.0, hy + 6.0), Color(Sketch.CREAM, 0.55), 1.5, true)
		Sketch.line(self, Vector2(hx - 10.0, hy - 2.0), Vector2(hx + 10.0, hy - 2.0), Sketch.INK_SOFT, 2.2, sd + 20.0 + k, 0.3)
	# arête gauche éclairée, flanc droit à l'ombre, occlusion au contact du bureau
	draw_line(r.position + Vector2(3, 3), Vector2(r.position.x + 3.0, r.end.y - 3.0), Color(Sketch.CREAM, 0.45), 2.0, true)
	_hgrad(Rect2(r.end.x - 9, r.position.y, 8, r.size.y), Color(Sketch.INK, 0.0), Color(Sketch.INK, 0.16))
	_vgrad(Rect2(r.position.x, r.end.y - 24, r.size.x, 24), Color(Sketch.INK, 0.0), Color(Sketch.INK, 0.20))
	Sketch.rrect(self, r, 4.0, Sketch.CLEAR, Sketch.INK, 3.0, sd, false)


func _leaf_pts(root: Vector2, tip: Vector2, half_w: float) -> PackedVector2Array:
	var dir := tip - root
	var nrm := dir.normalized().orthogonal()
	var out := PackedVector2Array()
	var n := 6
	for i in range(0, n + 1):
		var t: float = float(i) / n
		var w: float = sin(t * PI) * half_w * (1.0 - 0.25 * t)
		out.append(root + dir * t + nrm * w)
	for i in range(n - 1, 0, -1):
		var t2: float = float(i) / n
		var w2: float = sin(t2 * PI) * half_w * (1.0 - 0.25 * t2)
		out.append(root + dir * t2 - nrm * w2)
	return out


func _draw_plant(base: Vector2) -> void:
	# base : point central posé sur le dessus du classeur
	var root: Vector2 = base + Vector2(0, -26)
	var leaves: Array[Vector2] = [
		Vector2(-18, -52), Vector2(0, -66), Vector2(18, -52), Vector2(-8, -48), Vector2(9, -44),
	]
	# ombre du pot sur le dessus du classeur et des feuilles sur le mur
	draw_colored_polygon(Sketch.ellipse_pts(base + Vector2(3, 0), 19.0, 3.5, 14), Color(0.16, 0.13, 0.10, 0.22))
	for k in leaves.size():
		var sh_pts := Transform2D(0.0, Vector2(9, 6)) * _leaf_pts(root, base + leaves[k], 5.0)
		draw_colored_polygon(sh_pts, Color(0.16, 0.13, 0.10, 0.05))
	for k in leaves.size():
		var tip: Vector2 = base + leaves[k]
		var lf := _leaf_pts(root, tip, 5.0)
		var leaf_col := Sketch.SAGE.lerp(Sketch.SAGE.darkened(0.12), float(k) / 5.0)
		Sketch.shape(self, lf, leaf_col, Sketch.INK, 2.0, 90.0 + k, 0.4, true, false)
		# nervure et moitié éclairée
		draw_line(root.lerp(tip, 0.1), root.lerp(tip, 0.92), Color(Sketch.INK, 0.28), 1.2, true)
		var nrm: Vector2 = (tip - root).normalized().orthogonal()
		draw_line(root.lerp(tip, 0.3) + nrm * 1.8, root.lerp(tip, 0.7) + nrm * 2.4, Color(Sketch.CREAM, 0.5), 1.5, true)
	# pot en terre : dégradé, rebord, ombre propre
	var pot := PackedVector2Array([base + Vector2(-14, -22), base + Vector2(14, -22), base + Vector2(10, 0), base + Vector2(-10, 0)])
	var pl := Sketch.WOOD_DARK.lightened(0.12)
	var pd := Sketch.WOOD_DARK.darkened(0.12)
	draw_polygon(pot, PackedColorArray([pl, pd, pd, pl]))
	_hgrad(Rect2(base.x - 12, base.y - 22, 8, 22), Color(Sketch.CREAM, 0.0), Color(Sketch.CREAM, 0.16))
	Sketch.shape(self, pot, Sketch.CLEAR, Sketch.INK, 2.5, 99.0, 0.6)
	var rim := Rect2(base.x - 17, base.y - 28, 34, 7)
	_vgrad(rim, Sketch.WOOD_DARK.lightened(0.2), Sketch.WOOD_DARK)
	Sketch.rrect(self, rim, 3.0, Sketch.CLEAR, Sketch.INK, 2.4, 100.0, false)
	draw_line(Vector2(rim.position.x + 3, rim.position.y + 1.5), Vector2(rim.position.x + 14, rim.position.y + 1.5), Color(Sketch.CREAM, 0.6), 1.5, true)
