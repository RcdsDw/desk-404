class_name Background
extends Control
## Décor statique du guichet : mur, lampe, fenêtre, horloge (4h04), classeurs.
## Dessiné une seule fois (aucun _process).

const WALL := Color("#dedcd3")
const LIGHT := Color(0.96, 0.93, 0.78, 0.10)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	# Fond papier + mur + panneau droit
	draw_rect(Rect2(0, 0, 1280, 720), Sketch.PAPER)
	draw_rect(Rect2(0, 0, 880, 720), WALL)
	draw_rect(Rect2(880, 0, 400, 720), Sketch.PAPER_DARK)

	# Grain discret
	for i in 160:
		var gx: float = (Sketch.noise(1.7, i) + 0.5) * 876.0
		var gy: float = (Sketch.noise(3.1, i) + 0.5) * 696.0
		var gr: float = 1.0 + (Sketch.noise(5.3, i) + 0.5) * 1.5
		draw_circle(Vector2(gx, gy), gr, Color(Sketch.INK, 0.06))

	# Plinthe
	draw_rect(Rect2(0, 700, 880, 20), Sketch.WOOD_LIGHT)
	Sketch.line(self, Vector2(0, 700), Vector2(880, 700), Sketch.INK, 2.5, 11.0, 1.0)

	# Séparateur vertical
	Sketch.line(self, Vector2(884, 0), Vector2(884, 720), Sketch.INK, 2.5, 12.0, 1.4)

	_draw_extras()
	_draw_lamp()
	_draw_window()
	_draw_clock()
	_draw_cabinet(Rect2(50, 320, 100, 110), 3, 21.0)
	_draw_cabinet(Rect2(740, 300, 100, 130), 3, 22.0)
	_draw_plant(Vector2(795, 300))


func _draw_extras() -> void:
	# néon éteint au plafond (hors zones libres : x 470..740, y 6..22)
	var tube := Rect2(480, 8, 250, 10)
	Sketch.rrect(self, tube, 4.0, Sketch.CREAM.darkened(0.06), Sketch.INK_SOFT, 2.0, 120.0)
	Sketch.line(self, Vector2(500, 18), Vector2(500, 26), Sketch.INK_SOFT, 2.0, 121.0, 0.2)
	Sketch.line(self, Vector2(710, 18), Vector2(710, 26), Sketch.INK_SOFT, 2.0, 122.0, 0.2)
	# affiche « Veuillez patienter » au-dessus du classeur de droite
	var poster := Rect2(776, 138, 66, 58)
	Sketch.rrect(self, poster, 3.0, Sketch.CREAM, Sketch.INK_SOFT, 1.8, 123.0)
	Sketch.title(self, "Veuillez", Vector2(poster.position.x, 164), 12, Sketch.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, poster.size.x)
	Sketch.title(self, "patienter", Vector2(poster.position.x, 182), 12, Sketch.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, poster.size.x)
	Sketch.line(self, Vector2(784, 246), Vector2(826, 246), Sketch.INK_SOFT, 1.2, 124.0, 0.3)
	# tampon très atténué près de la fenêtre
	Sketch.stamp(self, "ARCHIVÉ", Vector2(250, 240), 14, Color(Sketch.STAMP, 0.28), -0.12)


func _draw_lamp() -> void:
	var cx := 440.0
	# Cône de lumière
	var cone := PackedVector2Array([
		Vector2(cx - 42, 80), Vector2(cx + 42, 80),
		Vector2(cx + 140, 420), Vector2(cx - 140, 420),
	])
	draw_colored_polygon(cone, LIGHT)
	# Fil
	Sketch.line(self, Vector2(cx, 0), Vector2(cx, 50), Sketch.INK, 2.0, 31.0, 0.6)
	# Abat-jour
	var shade := PackedVector2Array([
		Vector2(cx - 22, 50), Vector2(cx + 22, 50),
		Vector2(cx + 46, 80), Vector2(cx - 46, 80),
	])
	Sketch.shape(self, shade, Sketch.GOLD, Sketch.INK, 2.5, 32.0, 1.0)
	# Ampoule
	draw_circle(Vector2(cx, 85), 6.0, Sketch.CREAM)


func _draw_window() -> void:
	var r := Rect2(70, 170, 130, 130)
	# Ciel
	draw_rect(r, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.25))
	# Lune (croissant : deux cercles)
	draw_circle(Vector2(108, 210), 15.0, Sketch.CREAM)
	draw_circle(Vector2(114, 206), 13.0, Sketch.DUST_BLUE.lerp(Sketch.CREAM, 0.25))
	# Étoiles
	var stars: Array[Vector2] = [
		Vector2(150, 192), Vector2(180, 208), Vector2(135, 236),
		Vector2(88, 252), Vector2(184, 244),
	]
	for k in stars.size():
		var s: Vector2 = stars[k]
		var sz: float = 2.5 + float(k % 2)
		Sketch.line(self, s + Vector2(-sz, 0), s + Vector2(sz, 0), Color(Sketch.INK, 0.5), 1.2, 40.0 + k, 0.0)
		Sketch.line(self, s + Vector2(0, -sz), s + Vector2(0, sz), Color(Sketch.INK, 0.5), 1.2, 50.0 + k, 0.0)
	# Petit nuage
	var cloud := Color(Sketch.CREAM, 0.85)
	draw_circle(Vector2(160, 276), 9.0, cloud)
	draw_circle(Vector2(172, 273), 11.0, cloud)
	draw_circle(Vector2(184, 278), 8.0, cloud)
	draw_rect(Rect2(160, 276, 24, 9), cloud)
	# Cadre + croisillons
	Sketch.shape(self, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Sketch.CLEAR, Sketch.INK, 3.5, 41.0, 1.0)
	Sketch.line(self, Vector2(r.position.x + r.size.x * 0.5, r.position.y), Vector2(r.position.x + r.size.x * 0.5, r.end.y), Sketch.INK, 3.0, 42.0, 0.8)
	Sketch.line(self, Vector2(r.position.x, r.position.y + r.size.y * 0.5), Vector2(r.end.x, r.position.y + r.size.y * 0.5), Sketch.INK, 3.0, 43.0, 0.8)
	# Rebord
	var sill := Rect2(60, 300, 150, 9)
	Sketch.shape(self, PackedVector2Array([
		sill.position, Vector2(sill.end.x, sill.position.y),
		sill.end, Vector2(sill.position.x, sill.end.y),
	]), Sketch.WOOD, Sketch.INK, 2.5, 44.0, 0.8)


func _draw_clock() -> void:
	var c := Vector2(810, 80)
	var rad := 40.0
	Sketch.circle(self, c, rad, Sketch.CREAM, Sketch.INK, 3.0, 61.0)
	for i in 12:
		var a: float = TAU * float(i) / 12.0
		var dir := Vector2(sin(a), -cos(a))
		var inner: float = rad - (9.0 if i % 3 == 0 else 5.5)
		Sketch.line(self, c + dir * inner, c + dir * (rad - 3.5), Sketch.INK, 2.0, 62.0 + i, 0.0)
	# 4h04 : aiguille des heures à 122°, minutes à 24°
	var ah: float = deg_to_rad(4.0 * 30.0 + 4.0 * 0.5)
	var am: float = deg_to_rad(4.0 * 6.0)
	Sketch.line(self, c, c + Vector2(sin(ah), -cos(ah)) * 20.0, Sketch.INK, 3.5, 80.0, 0.4)
	Sketch.line(self, c, c + Vector2(sin(am), -cos(am)) * 29.0, Sketch.INK, 2.5, 81.0, 0.4)
	draw_circle(c, 3.0, Sketch.INK)


func _draw_cabinet(r: Rect2, drawers: int, sd: float) -> void:
	var body := PackedVector2Array([
		r.position, Vector2(r.end.x, r.position.y),
		r.end, Vector2(r.position.x, r.end.y),
	])
	Sketch.shape(self, body, Sketch.STONE, Sketch.INK, 3.0, sd, 1.2)
	var dh: float = (r.size.y - 12.0) / float(drawers)
	for k in drawers:
		var top: float = r.position.y + 6.0 + dh * float(k)
		var dr := Rect2(r.position.x + 6.0, top + 2.0, r.size.x - 12.0, dh - 4.0)
		Sketch.rrect(self, dr, 3.0, Sketch.STONE.darkened(0.12), Sketch.INK, 2.0, sd + 1.0 + k)
		# Étiquette
		var lab := Rect2(dr.position.x + dr.size.x * 0.5 - 14.0, dr.position.y + 5.0, 28.0, 10.0)
		draw_rect(lab, Sketch.CREAM)
		Sketch.line(self, lab.position + Vector2(4, 5), lab.position + Vector2(lab.size.x - 4, 5), Color(Sketch.INK, 0.5), 1.0, sd + 10.0 + k, 0.2)
		# Poignée
		var hy: float = dr.position.y + dr.size.y - 9.0
		var hx: float = dr.position.x + dr.size.x * 0.5
		Sketch.line(self, Vector2(hx - 10.0, hy), Vector2(hx + 10.0, hy), Sketch.INK, 3.0, sd + 20.0 + k, 0.3)


func _draw_plant(base: Vector2) -> void:
	# base : point central posé sur le dessus du classeur
	var pot := PackedVector2Array([
		base + Vector2(-16, -26), base + Vector2(16, -26),
		base + Vector2(11, 0), base + Vector2(-11, 0),
	])
	var leaves: Array[Vector2] = [
		Vector2(-18, -52), Vector2(0, -66), Vector2(18, -52), Vector2(-8, -48), Vector2(9, -44),
	]
	for k in leaves.size():
		var tip: Vector2 = base + leaves[k]
		var root: Vector2 = base + Vector2(0, -26)
		var mid: Vector2 = root.lerp(tip, 0.5)
		var nrm: Vector2 = (tip - root).normalized().orthogonal() * 7.0
		var lf := PackedVector2Array([root, mid + nrm, tip, mid - nrm])
		Sketch.shape(self, lf, Sketch.SAGE, Sketch.INK, 2.0, 90.0 + k, 0.6)
	Sketch.shape(self, pot, Sketch.WOOD_DARK, Sketch.INK, 2.5, 99.0, 0.8)
	Sketch.line(self, base + Vector2(-17, -26), base + Vector2(17, -26), Sketch.INK, 3.0, 100.0, 0.4)
