class_name EasterEggs
extends Control
## Les petites curiosités de l'interface : on clique sur le décor et il répond. Chaque première trouvaille
## rapporte un peu d'Éclats (10 s de production). Code Konami et mot « chat » tapé au clavier : bonus.
## Ce nœud porte les zones cliquables (à placer SOUS le guichet) ; `fx` est la couche d'affichage (à placer AU-DESSUS).

signal discovered(id: String, count: int, total: int)

const KONAMI := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
const SCREEN := Vector2(1280.0, 720.0)

var fx: DrawLayer
## Rectangles à ne jamais couvrir en plus de ceux de PROTECTED (par ex. le mot de service, renseigné par main).
var protected: Array = []

## Texte du jeu que les bulles ne doivent jamais recouvrir (coordonnées écran).
const PROTECTED := [
	Rect2(24.0, 8.0, 350.0, 124.0),      # bandeau des monnaies (Hud) : total et « /s » jusqu'à x 372 au pire, rangées jusqu'à y 126
	Rect2(16.0, 232.0, 334.0, 218.0),    # fiche d'âme (Counter.CARD_POS, penchée, pleine)
	Rect2(533.5, 102.0, 90.5, 123.0),    # affiche « Perdu ? » (DecorData.HOTSPOTS["poster"])
	Rect2(896.0, 6.0, 376.0, 84.0),      # onglets, lots d'achat, rouage
	Rect2(896.0, 598.0, 380.0, 120.0),   # boutons de navigation
	Rect2(880.0, 90.0, 400.0, 508.0),    # liste des étages / améliorations (la bulle reste dans la zone gauche)
]
const BUBBLE_W := 236.0

var _counts: Dictionary = {}
var _bubble_text: String = ""
var _bubble_pos: Vector2 = Vector2.ZERO
var _bubble_t: float = 0.0
var _bubble_rect: Rect2 = Rect2()
var _particles: Array[Dictionary] = []
var _cat_x: float = -1000.0
var _keys: Array[int] = []
var _typed: String = ""
var _desk_zones: Dictionary = {}   # id → [achat, zone]


func _init() -> void:
	size = SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx = DrawLayer.new(_paint)
	fx.size = SCREEN


func _ready() -> void:
	# le décor (DecorData, généré avec ses images) : horloge, le chat qui dort sur l'horloge, fenêtre, lampe du guichet,
	# plante, classeurs, affiche « Perdu ? », tampon, plaque. Dans cet ordre : ce qui est devant est ajouté après.
	for id: String in DecorData.HOTSPOTS:
		add_hotspot(id, DecorData.HOTSPOTS[id])
	# les objets achetés posés sur le guichet (plante de bureau, tasse) : leur zone ne sert que quand ils sont là
	for id: String in DecorData.DESK_HOTSPOTS:
		var e: Array = DecorData.DESK_HOTSPOTS[id]
		_desk_zones[id] = [String(e[0]), add_hotspot(id, e[1])]
	_update_desk_zones()
	Game.equipment_changed.connect(_update_desk_zones)
	# le compteur d'Éclats du HUD
	add_hotspot("ee_counter", Rect2(32.0, 28.0, 300.0, 62.0))


func add_hotspot(id: String, rect: Rect2) -> Control:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Background.poke(id)
			trigger(id, rect.get_center()))
	add_child(c)
	return c


## Zones des objets du guichet : visibles (cliquables) seulement si l'objet a été acheté.
func _update_desk_zones() -> void:
	for id: String in _desk_zones:
		var e: Array = _desk_zones[id]
		(e[1] as Control).visible = Game.equip_level(String(e[0])) >= 1


## Joue la curiosité `id` : réplique suivante de la série, petite récompense la première fois.
func trigger(id: String, pos: Vector2) -> void:
	var lines: Array = FlavorData.EGGS.get(id, [])
	if lines.is_empty():
		lines = ["Rien à voir ici.", "Vraiment rien.", "Bon, un peu."]
	var n := int(_counts.get(id, 0))
	_counts[id] = n + 1
	_bubble_text = String(lines[n % lines.size()])
	_bubble_pos = pos
	_bubble_rect = place_bubble(pos, bubble_size(_bubble_text), protected)
	_bubble_t = 3.6 + _bubble_text.length() * 0.03
	if id == "ghost_cat":
		Audio.sfx("purr")
	elif Audio.has_method("sfx_pitch"):
		Audio.sfx_pitch("squeak", randf_range(-3.0, 3.0))
	else:
		Audio.sfx("click")
	if Game.find_egg(id):
		Audio.sfx("egg")
		if not Access.reduced_motion:
			_burst(pos, 14, "spark")
		discovered.emit(id, Game.eggs_found.size(), maxi(FlavorData.EGGS.size(), 1))
	fx.queue_redraw()


func _process(delta: float) -> void:
	var active := _bubble_t > 0.0 or not _particles.is_empty() or _cat_x > -900.0
	if not active:
		return
	_bubble_t = maxf(_bubble_t - delta, 0.0)
	var i := 0
	while i < _particles.size():
		var p := _particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
			continue
		p["v"] = (p["v"] as Vector2) + Vector2(0.0, 380.0 if p["kind"] == "ghost" else 160.0) * delta
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * delta
		i += 1
	if _cat_x > -900.0:
		_cat_x += 260.0 * delta
		if _cat_x > SCREEN.x + 80.0:
			_cat_x = -1000.0
	fx.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	_keys.append(event.keycode)
	if _keys.size() > KONAMI.size():
		_keys.pop_front()
	if _keys == KONAMI:
		_keys.clear()
		if not Access.reduced_motion:
			_burst(Vector2(SCREEN.x * 0.5, 140.0), 70, "ghost")
		trigger("konami", Vector2(SCREEN.x * 0.5, 200.0))
	if event.unicode > 0:
		_typed = (_typed + char(event.unicode).to_lower()).right(8)
		if _typed.ends_with("chat"):
			_typed = ""
			if not Access.reduced_motion:
				_cat_x = -60.0
			trigger("word_chat", Vector2(SCREEN.x * 0.5, 640.0))


func _burst(pos: Vector2, count: int, kind: String) -> void:
	for k in count:
		var ang := randf() * TAU
		var speed := randf_range(60.0, 320.0) if kind == "spark" else randf_range(30.0, 160.0)
		var v := Vector2(cos(ang), sin(ang) - (0.7 if kind == "spark" else 1.4)) * speed
		var col: Color = [Sketch.GOLD, Sketch.ACCENT, Sketch.SAGE, Sketch.STAMP][k % 4]
		_particles.append({"p": pos, "v": v, "life": randf_range(0.9, 1.6) if kind == "spark" else randf_range(2.0, 3.4), "kind": kind, "col": col, "r": randf_range(2.5, 5.0)})


func _paint(ci: CanvasItem) -> void:
	for p in _particles:
		var life: float = p["life"]
		var col: Color = p["col"]
		col.a = clampf(life, 0.0, 1.0)
		var pos: Vector2 = p["p"]
		if p["kind"] == "ghost":
			# petit fantôme-confetti
			ci.draw_circle(pos, 6.0, Color(Sketch.CREAM, col.a))
			ci.draw_rect(Rect2(pos.x - 6.0, pos.y, 12.0, 6.0), Color(Sketch.CREAM, col.a))
			ci.draw_circle(pos + Vector2(-2.0, -1.0), 1.1, Color(Sketch.INK, col.a))
			ci.draw_circle(pos + Vector2(2.0, -1.0), 1.1, Color(Sketch.INK, col.a))
		else:
			ci.draw_circle(pos, float(p["r"]), col)
	if _cat_x > -900.0:
		_paint_cat(ci, Vector2(_cat_x, 700.0))
	if _bubble_t > 0.0 and _bubble_text != "":
		_paint_bubble(ci)


static func bubble_size(text: String) -> Vector2:
	var lines := Typewriter.wrap(Ui.body, text, 17, BUBBLE_W - 24.0)
	return Vector2(BUBBLE_W, 20.0 + lines.size() * 21.0)


## Place la bulle au plus près du point cliqué sans recouvrir aucun texte protégé ni l'objet cliqué.
## Les bulles restent dans la zone de gauche (x ≤ 872) : jamais sur la liste d'étages ni les onglets.
static func place_bubble(pos: Vector2, sz: Vector2, extra: Array = []) -> Rect2:
	var blockers: Array = PROTECTED.duplicate()
	blockers.append_array(extra)
	blockers.append(Rect2(pos - Vector2(26.0, 26.0), Vector2(52.0, 52.0)))
	var best := Rect2(clampf(pos.x - sz.x * 0.5, 8.0, 872.0 - sz.x), clampf(pos.y + 34.0, 8.0, 712.0 - sz.y), sz.x, sz.y)
	var best_d := INF
	var y := 8.0
	while y <= 712.0 - sz.y:
		var x := 8.0
		while x <= 872.0 - sz.x:
			var r := Rect2(x, y, sz.x, sz.y)
			var free := true
			for bl: Rect2 in blockers:
				if r.grow(4.0).intersects(bl):
					free = false
					break
			if free:
				var c := r.get_center()
				# on préfère être au-dessus ou en dessous du point plutôt qu'à côté
				var d := c.distance_to(pos) + absf(c.x - pos.x) * 0.15
				if d < best_d:
					best_d = d
					best = r
			x += 8.0
		y += 8.0
	return best


func _paint_bubble(ci: CanvasItem) -> void:
	var lines := Typewriter.wrap(Ui.body, _bubble_text, 17, BUBBLE_W - 24.0)
	var alpha := clampf(_bubble_t / 0.4, 0.0, 1.0)
	var rect := _bubble_rect
	# queue : de la bulle vers le point cliqué
	var q := Vector2(clampf(_bubble_pos.x, rect.position.x + 14.0, rect.end.x - 14.0), clampf(_bubble_pos.y, rect.position.y, rect.end.y))
	var gap := _bubble_pos.distance_to(q)
	if gap > 6.0:
		var dir := (_bubble_pos - q).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var tip := q + dir * minf(gap - 8.0, 24.0)
		ci.draw_colored_polygon(PackedVector2Array([q - dir * 3.0 + perp * 8.0, q - dir * 3.0 - perp * 8.0, tip]), Color(Access.paper(Sketch.CREAM), alpha))
	Sketch.rrect(ci, rect, 12.0, Color(Access.paper(Sketch.CREAM), alpha), Color(Sketch.INK, alpha * 0.95), Access.line_w(2.2), 71.0, false)
	var ty := rect.position.y + 22.0
	for ln: String in lines:
		ci.draw_string(Ui.body, Vector2(rect.position.x + 12.0, ty), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Access.text_col(Sketch.INK), alpha))
		ty += 21.0


## Un chat qui traverse l'écran en courant (mot « chat » tapé au clavier).
func _paint_cat(ci: CanvasItem, at: Vector2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var col := Sketch.WOOD.darkened(0.1).lerp(Sketch.STONE, 0.4)
	Sketch.shape(ci, Transform2D(0.0, at) * Sketch.ellipse_pts(Vector2(0.0, -22.0), 30.0, 13.0, 14), col, Sketch.INK, 2.0, 9.0, 0.3)
	Sketch.shape(ci, Transform2D(0.0, at) * Sketch.ellipse_pts(Vector2(32.0, -32.0), 11.0, 10.0, 12), col, Sketch.INK, 2.0, 10.0, 0.3)
	for ex in [26.0, 38.0]:
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(ex - 4.0, -39.0), at + Vector2(ex, -50.0), at + Vector2(ex + 4.0, -39.0)]), col)
	ci.draw_polyline(PackedVector2Array([at + Vector2(-30.0, -24.0), at + Vector2(-46.0, -34.0 + sin(t * 14.0) * 4.0), at + Vector2(-52.0, -48.0)]), Color(Sketch.INK, 0.7), 4.0, true)
	for k in 4:
		var phase := t * 18.0 + k * 1.6
		var lx := at.x + (-18.0 if k % 2 == 0 else 18.0)
		ci.draw_line(Vector2(lx, at.y - 12.0), Vector2(lx + sin(phase) * 9.0, at.y + (0.0 if cos(phase) > 0.0 else -4.0)), Color(Sketch.INK, 0.8), 3.0, true)
