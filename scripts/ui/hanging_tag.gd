class_name HangingTag
extends Node2D
## Étiqueteuse : l'étiquette kraft d'un objet que la pince emporte (ou qu'on donne à la main) reste nouée à lui (essai
## demandé le 11 déc. 2026, actif par défaut : `enabled`). Enfant de la copie de l'objet (ItemFlight.make_copy), elle
## part posée exactement comme sur le tapis ; quand l'objet monte, elle quitte le tapis (`hang` de 0 à 1) et pend sous
## lui par sa ficelle, un peu penchée (son bout libre descend), avec un léger balancement : un pendule amorti que
## l'élan de l'objet relance, borné à SWING_MAX pour rester lisible et loin de la pince. Mouvements réduits : aucun
## balancement. Elle suit l'objet jusque dans les mains de l'âme et s'efface avec lui ; s'il glisse de la pince, elle
## retombe avec lui à sa place (`hang` revient à 0 : la même étiquette que celle du tapis). Rien ne reste derrière :
## elle et sa ficelle sont libérées avec la copie.
## Le câble et la pince, ajoutés au guichet après la copie, passent toujours devant elle. Dessin : celui de l'objet du
## tapis (ItemView.paint_kraft, mêmes coordonnées, même grain), fait une seule fois ; seule sa transformation change. La
## ficelle (un nœud à part, derrière l'objet) se redessine quand l'étiquette bouge.

## L'essai : vrai, l'étiquette reste nouée à l'objet dans la pince ; faux, elle disparaît quand la pince le prend
## (comportement d'avant le 12 déc. 2026).
static var enabled := true

const HANG_GAP := 10.0     # ficelle visible entre la ligne de sol de l'objet et le haut de l'étiquette pendue (px)
const HANG_TILT := 0.09    # l'étiquette pendue penche (rad, ≈ 5°) : son bout libre, loin de l'œillet, descend
const HANG_SLACK := 0.2    # la ficelle de l'étiquette pendue : presque tendue
const SWING_MAX := 0.14    # balancement borné (rad, ≈ 8°)
const SWING_W := 10.5      # pulsation du balancement (rad/s) : un aller-retour en 0,6 s
const SWING_DAMP := 0.30   # amortissement (il s'éteint en ≈ 1 s)
const SWING_GAIN := 0.35   # part de l'accélération de l'objet que l'étiquette ressent
const SWING_ACC := 4000.0  # accélération prise en compte au plus (px/s²) : une image très longue ne la jette pas en l'air

## 0 : posée comme sur le tapis ; 1 : pendue sous l'objet.
var hang: float = 0.0:
	set(value):
		hang = clampf(value, 0.0, 1.0)
		_apply()

var _shape: Dictionary = {}          # la forme de l'étiquette sur le tapis (ItemView._etiquette_layout), repère de l'objet
var _cols: Dictionary = {}
var _tie := Vector2.ZERO             # où la ficelle passe sous l'objet (repère de l'objet)
var _eye0 := Vector2.ZERO            # l'œillet, posé sur le tapis
var _drop := 0.0                     # de combien l'étiquette descend sous l'objet quand elle pend
var _len := 40.0                     # longueur du pendule : de la ficelle au milieu de l'étiquette (px)
var _twine: Twine = null
var _tw: Tween = null
var _phi := 0.0                      # balancement (rad) et sa vitesse
var _phi_v := 0.0
var _prev_p := Vector2.ZERO          # point d'attache de la ficelle (repère du guichet) aux deux images d'avant
var _prev_v := Vector2.ZERO
var _primed := 0


## La ficelle : derrière l'objet (il cache le bout noué sous lui), de l'œillet de l'étiquette jusque sous l'objet.
class Twine extends Node2D:
	var pts := PackedVector2Array()

	func _draw() -> void:
		if pts.size() >= 2:
			ItemView.paint_twine(self, pts)


## Noue l'étiquette de l'objet `v` du tapis à sa copie `c` (ItemFlight.make_copy), posée exactement comme sur le tapis.
## null si l'objet n'a pas d'étiquette (pas d'étiqueteuse, nom au survol) ou si l'essai est éteint.
static func attach(c: ItemView, v: ItemView) -> HangingTag:
	if not enabled:
		return null
	var s := v.etiquette_layout()
	if s.is_empty():
		return null
	var t := HangingTag.new()
	t._shape = s
	t._cols = ItemView.etiquette_colors()
	t._tie = v.twine_tie()
	t._eye0 = s["eye"]
	# pendue, son haut tombe HANG_GAP px sous la ligne de sol de l'objet (elle ne remonte jamais : une étiquette d'une
	# ligne, déjà sous l'objet sur le tapis, ne fait que pencher)
	var rect: Rect2 = s["rect"]
	t._drop = maxf(v.room_point(Vector2(0.0, ItemView.GROUND_Y)).y + HANG_GAP - rect.position.y, 0.0)
	t._len = maxf((rect.get_center() + Vector2(0.0, t._drop)).distance_to(t._tie), 12.0)
	t._twine = Twine.new()
	t._twine.show_behind_parent = true
	c.add_child(t._twine)
	c.add_child(t)
	t._apply()
	return t


## L'étiquette pendue à la copie `c`, ou null.
static func of(c: Node) -> HangingTag:
	if c == null or not is_instance_valid(c):
		return null
	for n in c.get_children():
		if n is HangingTag:
			return n
	return null


func _draw() -> void:
	ItemView.paint_kraft(self, _shape, _cols, 1.0)


## Elle quitte le tapis (`to` 1 : elle pend sous l'objet) ou s'y repose (0), en `d` s, après `delay` s. Mouvements
## réduits ou `d` nul : d'un coup.
func hang_to(to: float, d: float, delay: float = 0.0) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	if d <= 0.0 or Access.reduced_motion:
		hang = to
		return
	_tw = create_tween()
	if delay > 0.0:
		_tw.tween_interval(delay)
	_tw.tween_property(self, "hang", to, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Le balancement actuel (rad), borné à SWING_MAX : 0 posée sur le tapis ou en mouvements réduits.
func swing() -> float:
	return SWING_MAX * tanh(_phi / SWING_MAX)


## Où est l'œillet de l'étiquette (repère de l'objet), et de combien elle est tournée par rapport à sa pose sur le tapis.
func pose() -> Array:
	var host := get_parent()
	# pendue, elle tombe à la verticale de la pièce (balancement compris), quelle que soit la rotation de l'objet
	var psi := (swing() - ((host as Control).rotation if host is Control else 0.0)) * hang
	var eye := _tie + (_eye0 + Vector2(0.0, _drop * hang) - _tie).rotated(psi)
	return [eye, HANG_TILT * hang + psi]


## Les points de son contour (repère du guichet) : tests (elle ne passe jamais devant la pince ni hors de l'écran).
func outline_global() -> PackedVector2Array:
	var out := PackedVector2Array()
	var xf := get_global_transform()
	for p: Vector2 in _shape.get("poly", PackedVector2Array()):
		out.append(xf * p)
	return out


func _process(delta: float) -> void:
	var host := get_parent() as CanvasItem
	if host == null:
		return
	# l'élan de l'objet : accélération du point d'attache de la ficelle, dans le repère du guichet
	var p := host.get_global_transform() * _tie
	var dt := maxf(delta, 0.001)
	var vel := (p - _prev_p) / dt
	var acc := Vector2.ZERO
	if _primed >= 2:
		acc = ((vel - _prev_v) / dt).limit_length(SWING_ACC)
	_primed = mini(_primed + 1, 2)
	_prev_p = p
	_prev_v = vel
	if Access.reduced_motion or hang <= 0.0:
		_phi = 0.0
		_phi_v = 0.0
	else:
		# pendule amorti (pas de 1/60 s au plus) ; l'objet qui accélère vers la droite laisse l'étiquette en arrière
		var steps := clampi(ceili(dt * 60.0), 1, 6)
		var h := minf(dt, 0.1) / steps
		for i in steps:
			_phi_v += (-SWING_W * SWING_W * _phi - 2.0 * SWING_DAMP * SWING_W * _phi_v + SWING_GAIN * acc.x / _len) * h
			_phi += _phi_v * h
	_apply()


## Place l'étiquette (tournée autour de son œillet) et sa ficelle.
func _apply() -> void:
	if _shape.is_empty():
		return
	var pz := pose()
	var eye: Vector2 = pz[0]
	var rot: float = pz[1]
	rotation = rot
	position = eye - _eye0.rotated(rot)
	if _twine != null and is_instance_valid(_twine):
		var pts := ItemView.twine_points(eye, _tie, lerpf(1.0, HANG_SLACK, hang))
		if pts != _twine.pts:
			_twine.pts = pts
			_twine.queue_redraw()
