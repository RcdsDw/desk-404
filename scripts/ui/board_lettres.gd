class_name BoardLettres
extends WaitingBoard
## Le tableau de la Bourse « en toutes lettres », sur la façade du guichet (choisi par l'utilisateur le 8 déc. 2026),
## en quatre colonnes : Joie, Espoir | Regret, Fierté. Dans chaque colonne, de haut en bas : le nom de l'émotion écrit en
## entier, à la couleur de son aura ; ce que rapporte une de ses âmes si on l'appelle maintenant (« ×1,5 » : la Bourse, et
## l'Affinité comprise si elle la continue) avec la flèche de tendance de la Bourse ; le nombre de ses âmes qui attendent
## (« 2 âmes »). Un clic sur une colonne appelle la première de ses âmes ; une colonne sans âme est éteinte (on la lit, on
## ne la clique pas). La colonne de l'âme appelée reste encadrée jusqu'à son passage. Un Dossier Prioritaire qui attend :
## le « ? » rouge du jeu, au coin de la colonne de son émotion.
## Quatre colonnes plutôt que quatre lignes : la façade n'a que 70 px de haut, et chaque colonne garde une zone de clic de
## 60 × 58 px. Ardoise peinte : `art/bourse/tableau.png` (au double de la taille du jeu, source `d12v2_props.py`).

const TABLEAU := "res://art/bourse/tableau.png"
const RECT := Rect2(547.0, 488.0, 251.0, 69.0)
const COL_X0 := 551.5                      # bord gauche de la première colonne, largeur d'une colonne, haut et bas
const COL_W := 60.25
const COL_TOP := 492.5
const COL_BOTTOM := 550.5
const COLS := [0, 3, 1, 2]                 # Joie, Espoir | Regret, Fierté : les familles de l'Affinité côte à côte
const NAME_Y := 507.0                      # lignes de base
const VALUE_Y := 527.5
const COUNT_Y := 547.0
const NAME_FS := 17
const VALUE_FS := 16
const COUNT_FS := 15
const CHALK := Color("#f3eee2")
const ARROW_UP := Color("#a9d6b1")         # sauge claire (monte), brique claire (baisse), craie (étale)
const ARROW_DOWN := Color("#eb9c8f")
const ARROW_FLAT := Color("#d9d1c3")
const HOVER_LIGHT := Color("#c9bfe2")      # le lilas du survol, éclairci pour l'ardoise
const NAME_TINT := [0.12, 0.42, 0.34, 0.30]   # chaque aura éclaircie juste assez pour se lire sur l'ardoise

static var _tex: Texture2D


func area() -> Rect2:
	return RECT


func col_rect(c: int) -> Rect2:
	return Rect2(COL_X0 + c * COL_W, COL_TOP, COL_W, COL_BOTTOM - COL_TOP)


## Première âme de l'émotion `e` dans la file (-1 s'il n'y en a pas).
func first_of(e: int) -> int:
	for i in mini(queue.size(), capacity):
		if int(queue[i].get("emotion", -1)) == e:
			return i
	return -1


func count_of(e: int) -> int:
	var n := 0
	for i in mini(queue.size(), capacity):
		if int(queue[i].get("emotion", -1)) == e:
			n += 1
	return n


func _has_flag(e: int, key: String) -> bool:
	for i in mini(queue.size(), capacity):
		if int(queue[i].get("emotion", -1)) == e and bool(queue[i].get(key, false)):
			return true
	return false


## Une colonne appelle la première âme de son émotion : la file reste celle du guichet (`soul_called(index)`).
func _slot_at(scene_p: Vector2) -> int:
	for c in 4:
		if col_rect(c).has_point(scene_p):
			return first_of(COLS[c])
	return -1


func _draw_board() -> void:
	if _tex == null and ResourceLoader.exists(TABLEAU):
		_tex = load(TABLEAU)
	if _tex != null:
		draw_texture_rect(_tex, RECT, false)
	var he := hover_emotion()
	var flash_e := int(leaving.get("emotion", -1)) if pick_t < 1.0 else -1
	for c in 4:
		var e: int = COLS[c]
		var r := col_rect(c)
		var cx := r.get_center().x
		var n := count_of(e)
		var a := 1.0 if n > 0 else 0.5
		if e == flash_e:
			# l'âme vient d'être appelée : la colonne s'éclaire puis s'apaise
			var k := 1.0 - pick_t
			draw_rect(r.grow(-1.5), Color(HOVER_LIGHT, 0.32 * k))
		if e == he or _has_flag(e, "chosen"):
			if e == he:
				draw_rect(r.grow(-1.5), Color(CHALK, 0.07))
			var pts := Sketch.rrect_pts(r.grow(-2.0), 3.0)
			pts.append(pts[0])
			draw_polyline(pts, HOVER_LIGHT, 1.8, true)
		# le nom, à la couleur de l'aura
		var col: Color = ItemsData.EMOTIONS[e]["color"]
		col = col.lerp(CHALK, NAME_TINT[e])
		_centered(Ui.body, String(ItemsData.EMOTIONS[e]["name"]), cx, NAME_Y, NAME_FS, Color(col, a))
		# ce que rapporte une de ses âmes, et la tendance de la Bourse
		var v := mult_text(value_mult(e))
		var w := Ui.title.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS).x
		var x0 := cx - (w + 11.0) * 0.5
		draw_string(Ui.title, Vector2(x0, VALUE_Y), v, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS, Color(CHALK, a))
		_arrow(Vector2(x0 + w + 6.5, VALUE_Y - 5.5), trend(e), a)
		# combien de ses âmes attendent ; un dossier parmi elles : le « ? » rouge devant le nombre
		var dossier := _has_flag(e, "dossier")
		if n > 0:
			var count := "%d %s" % [n, "âme" if n == 1 else "âmes"]
			_centered(Ui.body, count, cx + (8.0 if dossier else 0.0), COUNT_Y, COUNT_FS, Color(CHALK, 0.78))
		if dossier:
			_mark(Vector2(r.position.x + 10.0, COUNT_Y - 5.0), 0.42)


func _centered(f: Font, s: String, cx: float, base: float, fs: int, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(cx - w * 0.5, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Flèche de tendance de la Bourse : vers le haut (monte), vers le bas (baisse), à plat (étale).
func _arrow(c: Vector2, t: int, a: float) -> void:
	var col := ARROW_UP if t > 0 else (ARROW_DOWN if t < 0 else ARROW_FLAT)
	col.a = a
	var dir := Vector2(0.0, -1.0) if t > 0 else (Vector2(0.0, 1.0) if t < 0 else Vector2(1.0, 0.0))
	var side := Vector2(-dir.y, dir.x)
	var tip := c + dir * 5.5
	var tail := c - dir * 5.0
	draw_line(tail, tip - dir * 2.0, col, 2.0, true)
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 4.2 + side * 3.4, tip - dir * 4.2 - side * 3.4]), col)


## Le « ? » rouge des Dossiers Prioritaires (le même qu'au-dessus de leur tête), centré en `c` (scène), à l'échelle `k`.
func _mark(c: Vector2, k: float) -> void:
	var red: Color = Access.alert_col if Access.high_contrast else Sketch.STAMP.darkened(0.22)
	draw_set_transform(c - position, -0.14, Vector2(k, k))
	draw_circle(Vector2.ZERO, 17.0, Access.paper(Sketch.CREAM))
	draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 28, red, 2.6, true)
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Color(red, 0.35), 1.0, true)
	var fs := 26
	var w := Ui.title.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(Ui.title, Vector2(-w * 0.5, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, red)
	draw_set_transform(-position)
