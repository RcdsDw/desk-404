class_name Moth
extends Control
## Le papillon de nuit du guichet. La nuit (Game.is_night() ou Background.night_k > 0,6), il voltige autour de la
## lampe. Un clic sur lui (ou Entrée / une flèche quand il a le focus) et il suit doucement le pointeur (ou les flèches),
## en flottant, toujours un peu attiré par la lumière : s'il repasse trop près de la lampe, elle le rattrape et il faut
## le reprendre. Raccompagné jusqu'à la fenêtre, il s'envole dehors : Game.minigame_reward("papillon", qualité), la
## qualité venant du temps mis et des fois où la lampe l'a rattrapé. Un seul papillon par nuit ; il revient la suivante.
## Il est posé sous le guichet (main.gd l'ajoute avant Counter) : bulles, âme et objets passent devant lui et gardent
## leurs clics. Dessin tracé une seule fois (formes en cache) ; l'animation ne change que des transformations.

enum State { HIDDEN, CIRCLING, FOLLOWING, LEAVING }

const LAMP_C := DecorData.LAMP + Vector2(0.0, 14.0)   # l'ampoule, sous l'abat-jour : ce qui l'attire
const ORBIT := Vector2(54.0, 20.0)       # demi-largeur et demi-hauteur de sa ronde autour de la lampe
const HIT := 48.0                        # côté de la zone de clic qui le suit (petite : elle ne gêne rien)
const MAX_SPEED := 230.0                 # px/s quand on le guide
const LAMP_REACH := 230.0                # au-delà, la lampe ne le tire plus
const LAMP_PULL := 170.0                 # px/s de tirage tout contre la lampe
const CATCH_R := 26.0                    # si près de l'ampoule, la lampe le rattrape
const LEAVE_R := 95.0                    # il faut d'abord l'avoir éloigné jusque-là
const ROOM := Rect2(12.0, 12.0, 856.0, 540.0)   # où on peut l'emmener (la pièce, au-dessus du tapis)
const EXIT_TIME := 1.4
const KB_SPEED := 260.0                  # px/s du guide au clavier
const SIZE := 1.3                        # échelle du dessin (envergure ~43 px : petit, mais il se lit)

## La nuit en cours a déjà eu son papillon (remis à faux dès que le jour revient).
static var done_tonight: bool = false

var moth_pos: Vector2 = LAMP_C
var kb_target: Vector2 = LAMP_C          # le point que les flèches déplacent (et que les tests fixent)
var caught: int = 0                      # fois où la lampe l'a rattrapé cette nuit
var last_quality: float = 0.0

var _state: State = State.HIDDEN
var _alpha: float = 0.0
var _t: float = 0.0
var _orbit_a: float = 0.0
var _vel: Vector2 = Vector2.ZERO
var _mouse_mode: bool = true
var _left_lamp: bool = false
var _guide_t: float = 0.0
var _leave_t: float = 0.0
var _leave_from: Vector2 = Vector2.ZERO
var _exit_point: Vector2 = Vector2.ZERO
var _body: Node2D
var _wing_l: Node2D
var _wing_r: Node2D
var _hit: Control


## La nuit qui compte : celle du cycle, ou une pièce déjà bien sombre.
static func night_now() -> bool:
	return Game.is_night() or Background.night_k > 0.6


## Qualité 0..1 : 1 jusqu'à 8 s de guidage, puis elle baisse (jamais sous 0,35 pour le temps) ; ×0,75 par rattrapage.
static func quality(secs: float, n_caught: int) -> float:
	var tq := clampf(1.0 - maxf(secs - 8.0, 0.0) / 45.0, 0.35, 1.0)
	return clampf(tq * pow(0.75, maxi(n_caught, 0)), 0.0, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(880.0, 720.0)
	_body = Node2D.new()
	_body.draw.connect(_draw_glow)
	add_child(_body)
	_wing_l = _make_wing(-1.0)
	_wing_r = _make_wing(1.0)
	var torso := Node2D.new()
	torso.draw.connect(_draw_torso.bind(torso))
	_body.add_child(torso)
	_hit = Control.new()
	_hit.size = Vector2(HIT, HIT)
	_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	_hit.focus_mode = Control.FOCUS_ALL
	_hit.gui_input.connect(_on_hit_input)
	_hit.focus_entered.connect(_hit.queue_redraw)
	_hit.focus_exited.connect(_hit.queue_redraw)
	_hit.draw.connect(_draw_focus)
	add_child(_hit)
	_hide_now()


func _process(delta: float) -> void:
	advance(delta)


func is_active() -> bool:
	return _state != State.HIDDEN


func is_following() -> bool:
	return _state == State.FOLLOWING


func state_name() -> String:
	return str(State.keys()[_state])


func hit_area() -> Rect2:
	return Rect2(_hit.position, _hit.size)


## On l'attrape (clic, Entrée, flèche) : il suit le pointeur (souris) ou le point des flèches (clavier).
func grab(with_mouse: bool) -> void:
	if _state != State.CIRCLING:
		return
	_state = State.FOLLOWING
	_mouse_mode = with_mouse
	kb_target = moth_pos
	_left_lamp = false
	Audio.sfx("papillon")   # un froissement d'ailes : il suit


## Un pas de vie du papillon (appelé à chaque image ; les tests l'appellent directement).
func advance(delta: float) -> void:
	_t += delta
	var reduced := Access.reduced_motion
	match _state:
		State.HIDDEN:
			if not night_now():
				done_tonight = false        # le jour : la nuit suivante, il revient
			elif not done_tonight:
				_appear()
			return
		State.CIRCLING:
			if night_now():
				_alpha = move_toward(_alpha, 1.0, delta / 1.5)
			else:
				_alpha = move_toward(_alpha, 0.0, delta / 1.2)   # le jour se lève : il s'éclipse
				if _alpha <= 0.0:
					_hide_now()
					return
			_orbit_a += delta * (0.55 if reduced else 1.5)
			var prev := moth_pos
			moth_pos = moth_pos.lerp(_orbit_point(reduced), 1.0 - exp(-(3.0 if reduced else 6.0) * delta))
			_vel = (moth_pos - prev) / maxf(delta, 0.0001)
		State.FOLLOWING:
			_alpha = move_toward(_alpha, 1.0, delta / 0.5)
			_guide_t += delta
			_follow(delta, reduced)
			if _state == State.FOLLOWING and DecorData.GLASS.grow(-8.0).has_point(moth_pos):
				_start_leaving()
		State.LEAVING:
			_leave_t += delta
			var k := clampf(_leave_t / EXIT_TIME, 0.0, 1.0)
			moth_pos = _leave_from.lerp(_exit_point, ease(k, 0.6))
			_alpha = 1.0 - k
			if k >= 1.0:
				_hide_now()
				return
	_pose(delta, reduced)


func _appear() -> void:
	_state = State.CIRCLING
	caught = 0
	_guide_t = 0.0
	_alpha = 0.0
	_vel = Vector2.ZERO
	_orbit_a = randf() * TAU
	moth_pos = _orbit_point(Access.reduced_motion)
	visible = true
	_hit.visible = true
	_pose(0.0, Access.reduced_motion)


func _hide_now() -> void:
	_state = State.HIDDEN
	_alpha = 0.0
	visible = false
	if _hit != null:
		_hit.visible = false


## Sa ronde : un huit couché autour de l'ampoule, avec un peu de zigzag (pas de zigzag en mouvements réduits).
func _orbit_point(reduced: bool) -> Vector2:
	var a := _orbit_a
	if reduced:
		return LAMP_C + Vector2(sin(a) * ORBIT.x * 0.8, sin(2.0 * a) * ORBIT.y * 0.35)
	return LAMP_C + Vector2(sin(a) * ORBIT.x + sin(_t * 7.3) * 3.5,
			sin(2.0 * a) * ORBIT.y * 0.6 + cos(a) * 6.0 + cos(_t * 5.9) * 3.0)


## Il suit le guide en flottant ; la lampe le tire d'autant plus qu'il en est près.
func _follow(delta: float, reduced: bool) -> void:
	if not _mouse_mode and _hit.has_focus():
		var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		kb_target += v * KB_SPEED * delta
	kb_target = _in_room(kb_target)
	var target := _in_room(get_local_mouse_position()) if _mouse_mode else kb_target
	var want := (target - moth_pos) * 2.4
	if want.length() > MAX_SPEED:
		want = want.normalized() * MAX_SPEED
	var to_lamp := LAMP_C - moth_pos
	var d := to_lamp.length()
	var pull := clampf(1.0 - d / LAMP_REACH, 0.0, 1.0)
	if d > 0.01:
		want += to_lamp / d * LAMP_PULL * pull * pull
	if not reduced:
		want += Vector2(sin(_t * 5.3), cos(_t * 4.1)) * 26.0
	_vel = _vel.lerp(want, 1.0 - exp(-3.2 * delta))
	moth_pos += _vel * delta
	if d > LEAVE_R:
		_left_lamp = true
	elif _left_lamp and d < CATCH_R:
		caught += 1                      # la lumière l'a repris : il reprend sa ronde
		_left_lamp = false
		_state = State.CIRCLING
		Audio.sfx_pitch("papillon", 2.0)   # un battement d'ailes, plus vif : il retourne à sa lampe
		_orbit_a = atan2(moth_pos.x - LAMP_C.x, ORBIT.x)


func _in_room(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, ROOM.position.x, ROOM.end.x), clampf(p.y, ROOM.position.y, ROOM.end.y))


## À la fenêtre : il s'envole dehors ; récompense versée une fois pour la nuit.
func _start_leaving() -> void:
	_state = State.LEAVING
	_leave_t = 0.0
	_leave_from = moth_pos
	var g: Rect2 = DecorData.GLASS
	_exit_point = Vector2(g.position.x + g.size.x * 0.62, g.position.y + g.size.y * 0.18)
	_hit.visible = false
	done_tonight = true
	last_quality = quality(_guide_t, caught)
	var got := Game.minigame_reward("papillon", last_quality)
	_float_reward(got["ee"] as BigNum, moth_pos)
	Audio.sfx_pitch("papillon", -2.0)   # il s'envole dehors
	Audio.sfx("ting")                   # client raccompagné, comme la fin des autres mini-jeux


## Le gain s'élève près de la fenêtre : l'icône de la monnaie et le montant, liseré crème, comme au guichet.
func _float_reward(ee: BigNum, at: Vector2) -> void:
	var s := "{ee} +%s" % ee.format()
	var fs := 26
	var tag := Control.new()
	var base := Ui.body.get_ascent(fs)
	tag.draw.connect(func() -> void:
		CurrencyIcons.text(tag, s, Vector2(0.0, base), fs, Sketch.INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, 7))
	# sur la vitre, sous le compteur du haut et à gauche du chat de l'horloge (on ne cache jamais le chat)
	var g: Rect2 = DecorData.GLASS
	tag.position = Vector2(g.position.x + 2.0, clampf(at.y - 10.0, 175.0, g.end.y - 40.0))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(tag)
	if host != self:
		host.move_child(tag, mini(get_index() + 1, host.get_child_count() - 1))   # juste au-dessus de lui, sous le guichet
	var tw := tag.create_tween()
	if not Access.reduced_motion:
		tw.tween_property(tag, "position:y", tag.position.y - 36.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(tag, "modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.tween_callback(tag.queue_free)


## Pose de l'image : position, léger roulis selon sa vitesse, battement d'ailes (échelle), profondeur de la ronde.
func _pose(delta: float, reduced: bool) -> void:
	_body.position = moth_pos
	var bank := clampf(_vel.x * 0.0035, -0.45, 0.45)
	_body.rotation = lerp_angle(_body.rotation, bank, 1.0 - exp(-8.0 * delta)) if delta > 0.0 else bank
	var hz := 3.0 if reduced else 9.0
	var amp := 0.4 if reduced else 0.6     # ailes jamais tout à fait fermées : on le reconnaît à chaque image
	var k := 1.0 - amp * (0.5 + 0.5 * sin(_t * TAU * hz))
	_wing_r.scale = Vector2(k, 1.0)
	_wing_l.scale = Vector2(-k, 1.0)
	var s := 1.0
	if _state == State.CIRCLING:
		s = 1.0 + 0.08 * cos(_orbit_a)       # il passe « devant » puis « derrière » l'ampoule
	elif _state == State.LEAVING:
		s = lerpf(1.0, 0.4, clampf(_leave_t / EXIT_TIME, 0.0, 1.0))   # il s'éloigne dans la nuit
	_body.scale = Vector2(s, s) * SIZE
	modulate.a = _alpha
	_hit.position = moth_pos - Vector2(HIT, HIT) * 0.5


func _on_hit_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if _state == State.CIRCLING:
			grab(true)
			_hit.grab_focus()
		_hit.accept_event()
		return
	if not _hit.has_focus():
		return
	var arrow := event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_up") or event.is_action("ui_down")
	if _state == State.CIRCLING and (event.is_action_pressed("ui_accept") or (arrow and event.is_pressed())):
		grab(false)
		_hit.accept_event()
	elif _state == State.FOLLOWING and arrow:
		_mouse_mode = false                # les flèches le guident (et ne déplacent pas le focus)
		_hit.accept_event()


func _input(event: InputEvent) -> void:
	# guidé au clavier : un vrai geste de la souris lui rend la main
	var mm := event as InputEventMouseMotion
	if mm != null and _state == State.FOLLOWING and not _mouse_mode and mm.relative.length() > 4.0:
		_mouse_mode = true


# --- Dessin (tracé une fois : le moteur garde ces formes en cache, on ne bouge que les nœuds) --------------------

func _make_wing(side: float) -> Node2D:
	var w := Node2D.new()
	w.position = Vector2(0.0, -1.5)
	w.scale = Vector2(side, 1.0)
	w.draw.connect(_draw_wing.bind(w))
	_body.add_child(w)
	return w


## Une lueur chaude autour de lui : la lampe l'éclaire (et il se lit sur le mur de nuit).
func _draw_glow() -> void:
	_body.draw_circle(Vector2.ZERO, 19.0, Color(Sketch.WHITE, 0.07))
	_body.draw_circle(Vector2.ZERO, 13.0, Color(Sketch.CREAM, 0.10))


## L'aile droite (la gauche est la même en miroir) : aile avant beige à bande brune et ocelle, aile arrière plus claire.
func _draw_wing(ci: Node2D) -> void:
	var line := Color(Sketch.INK, 0.9 if Access.high_contrast else 0.55)
	var hind := PackedVector2Array([Vector2(0.5, 1.0), Vector2(5.0, 1.2), Vector2(9.5, 3.6), Vector2(11.6, 7.4),
			Vector2(9.0, 10.8), Vector2(4.6, 10.6), Vector2(1.2, 7.2)])
	var fore := PackedVector2Array([Vector2(0.4, -1.4), Vector2(3.8, -6.0), Vector2(8.8, -8.6), Vector2(13.8, -8.2),
			Vector2(16.6, -5.2), Vector2(15.8, -1.2), Vector2(11.4, 2.0), Vector2(5.2, 3.1), Vector2(1.0, 2.0)])
	var hind_col := Sketch.CREAM.lerp(Sketch.GOLD, 0.28)
	var fore_col := Sketch.WOOD_LIGHT.lerp(Sketch.CREAM, 0.38)
	_soft_blob(ci, hind, hind_col.lerp(Sketch.SHADOW, 0.25))
	ci.draw_colored_polygon(hind, hind_col)
	ci.draw_polyline(_closed(hind), line, 1.0, true)
	_soft_blob(ci, fore, fore_col.lerp(Sketch.SHADOW, 0.25))
	ci.draw_colored_polygon(fore, fore_col)
	# la bande sombre et l'ocelle : ce qui fait « papillon de nuit » au premier regard
	var band := Color(Sketch.WOOD_DARK.lerp(Sketch.SHADOW, 0.3), 0.5)
	ci.draw_polyline(PackedVector2Array([Vector2(2.6, -2.6), Vector2(7.0, -5.6), Vector2(12.0, -6.0), Vector2(15.6, -3.6)]), band, 2.2, true)
	ci.draw_circle(Vector2(10.2, -1.6), 2.1, Color(Sketch.CREAM, 0.9))
	ci.draw_circle(Vector2(10.2, -1.6), 1.1, Color(Sketch.SLATE, 0.6))
	ci.draw_polyline(_closed(fore), line, 1.0, true)


## Le corps duveteux, la tête, deux yeux et deux antennes plumeuses.
func _draw_torso(ci: Node2D) -> void:
	var body_col := Sketch.WOOD_DARK.lerp(Sketch.SLATE, 0.35)
	var line := Color(Sketch.INK, 0.9 if Access.high_contrast else 0.6)
	var abdomen := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		abdomen.append(Vector2(cos(a) * 2.5, 3.6 + sin(a) * 6.0))
	ci.draw_colored_polygon(abdomen, body_col)
	ci.draw_polyline(_closed(abdomen), line, 0.9, true)
	for j in 3:
		ci.draw_line(Vector2(-2.0, 2.6 + j * 2.6), Vector2(2.0, 2.6 + j * 2.6), Color(Sketch.WOOD_LIGHT, 0.45), 0.9, true)
	ci.draw_circle(Vector2(0.0, -2.0), 3.0, Sketch.WOOD_LIGHT.lerp(Sketch.WOOD_DARK, 0.35))
	ci.draw_circle(Vector2(-0.6, -2.6), 1.4, Color(Sketch.CREAM, 0.55))   # le duvet du thorax
	ci.draw_circle(Vector2(0.0, -5.6), 2.0, body_col)
	ci.draw_circle(Vector2(-0.9, -6.0), 0.65, Sketch.SLATE)
	ci.draw_circle(Vector2(0.9, -6.0), 0.65, Sketch.SLATE)
	for side: float in [-1.0, 1.0]:
		var ant := PackedVector2Array([Vector2(0.7 * side, -7.2), Vector2(2.4 * side, -10.6), Vector2(5.2 * side, -12.6)])
		ci.draw_polyline(ant, line, 1.0, true)
		ci.draw_line(Vector2(2.0 * side, -9.6), Vector2(3.4 * side, -9.4), line, 0.8, true)
		ci.draw_line(Vector2(3.4 * side, -11.4), Vector2(4.6 * side, -11.0), line, 0.8, true)


## Un halo à peine plus grand, de la couleur de la forme mêlée à l'ombre : le bord doux de la gouache.
func _soft_blob(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var big := PackedVector2Array()
	for p in pts:
		big.append(c + (p - c) * 1.14)
	ci.draw_colored_polygon(big, Color(col, 0.22))


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out


## Le focus violet (navigation au clavier) : un anneau autour du papillon.
func _draw_focus() -> void:
	if _hit.has_focus():
		_hit.draw_arc(_hit.size * 0.5, HIT * 0.44, 0.0, TAU, 40, Sketch.ACCENT, 2.5, true)
