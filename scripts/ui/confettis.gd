class_name Confettis
extends Node2D
## Une poignée de confettis de papier, lancée quand une curiosité est trouvée pour la première fois (EasterEggs.trigger) :
## des rondelles de perforatrice et des languettes aux couleurs du jeu adoucies (pastel), tirées vers le haut depuis le
## point trouvé, qui retombent en voletant puis s'effacent. Courte (1,05 à 1,5 s) : le nœud se libère tout seul ensuite.
## PERF : toute la gerbe passe en un seul `canvas_item_add_triangle_array` (un seul appel de dessin), redessinée pendant
## la gerbe seulement (cadence de `Sketch.redraw_tick`).
## Mouvement réduit (`still`) : une douzaine de confettis posés autour du point, immobiles, qui s'effacent à la fin ;
## rien n'est redessiné tant qu'ils restent posés.

const COUNT := 40            # confettis de la gerbe
const COUNT_STILL := 14      # confettis posés (mouvement réduit)
const DRAG := 3.4            # le papier freine vite dans l'air (par seconde)
const FALL := 70.0           # px/s : sa chute une fois freiné (il flotte plus qu'il ne tombe)
const FADE := 0.3            # s : chaque confetti s'efface à la fin de sa vie
const STILL_HOLD := 1.0      # s : les confettis posés restent, puis s'effacent en FADE
const SHADOW_OFF := Vector2(1.0, 1.5)

## Les couleurs du jeu mêlées à la crème : ocre, vert tendre, bleu poussière, sarcelle, lilas et la brique du tampon.
static var _palette: Array[Color] = []

## Version immobile (mouvement réduit) : à régler avant l'ajout à l'arbre.
var still: bool = false

var _pieces: Array[Piece] = []
var _t: float = 0.0
var _pts := PackedVector2Array()
var _cols := PackedColorArray()


## Un confetti.
class Piece:
	var p := Vector2.ZERO        # position, par rapport au point de départ
	var v := Vector2.ZERO
	var rot := 0.0
	var spin := 0.0
	var flip := 0.0              # il tourne aussi sur lui-même : sa largeur apparente bat (cos)
	var flip_speed := 0.0
	var sway := 0.0              # phase du balancement en retombant
	var half := Vector2.ONE      # demi-taille (rondelle : son rayon)
	var col := Color.WHITE
	var life := 1.0
	var disc := false            # rondelle de perforatrice ; sinon, languette


static func palette() -> Array[Color]:
	if _palette.is_empty():
		for c: Color in [Sketch.GOLD, Sketch.SAGE, Sketch.DUST_BLUE, Sketch.TEAL, Sketch.ACCENT, Sketch.STAMP]:
			_palette.append(c.lerp(Sketch.CREAM, 0.38))
	return _palette


## Lance une gerbe au point `at` (coordonnées de `parent`), derrière ce que `parent` dessine lui-même (la bulle).
static func burst(parent: CanvasItem, at: Vector2, still_version: bool = false) -> Confettis:
	var c := Confettis.new()
	c.still = still_version
	c.position = at
	c.show_behind_parent = true
	parent.add_child(c)
	return c


func _ready() -> void:
	var pal := palette()
	# près du haut de l'écran, la gerbe monte moins : elle reste visible
	var up := clampf((position.y - 12.0) / 140.0, 0.35, 1.0)
	for i in (COUNT_STILL if still else COUNT):
		var pc := Piece.new()
		pc.disc = i % 5 < 2   # deux sur cinq : des rondelles ; les autres : des languettes
		pc.half = Vector2.ONE * randf_range(2.8, 3.6) if pc.disc else Vector2(randf_range(2.0, 2.6), randf_range(3.8, 5.2))
		pc.col = pal[i % pal.size()]
		pc.rot = randf() * TAU
		if still:
			# posés en couronne autour du point, à plat ou un peu de biais
			pc.p = Vector2.from_angle(randf() * TAU) * randf_range(16.0, 54.0) * Vector2(1.0, 0.75)
			pc.flip = randf_range(-0.9, 0.9)
			pc.life = STILL_HOLD + FADE
		else:
			pc.v = Vector2.from_angle(-PI * 0.5 + randf_range(-0.85, 0.85)) * randf_range(210.0, 430.0)
			if pc.v.y < 0.0:
				pc.v.y *= up
			pc.spin = randf_range(-7.0, 7.0)
			pc.flip = randf() * TAU
			pc.flip_speed = randf_range(7.0, 15.0) * (1.0 if i % 2 == 0 else -1.0)
			pc.sway = randf() * TAU
			pc.life = randf_range(1.05, 1.5)
		_pieces.append(pc)
	queue_redraw()


## Nombre de confettis de la gerbe (les tests).
func count() -> int:
	return _pieces.size()


## Position du confetti `i`, par rapport au point de départ (les tests).
func piece_pos(i: int) -> Vector2:
	return _pieces[i].p


func _process(delta: float) -> void:
	_t += delta
	var alive := false
	for pc: Piece in _pieces:
		alive = alive or _t < pc.life
		if still:
			continue
		# frottement de l'air : la vitesse glisse vers une chute lente qui se balance (intégré exactement sur le pas :
		# la gerbe a la même forme à 30 ou à 144 images par seconde)
		var target := Vector2(sin(_t * 6.5 + pc.sway) * 34.0, FALL)
		var decay := exp(-DRAG * delta)
		pc.p += target * delta + (pc.v - target) * (1.0 - decay) / DRAG
		pc.v = target + (pc.v - target) * decay
		pc.rot += pc.spin * delta
		pc.flip += pc.flip_speed * delta
	if not alive:
		set_process(false)
		queue_free()
		return
	if not still or _t > STILL_HOLD:   # posés : on ne redessine que pendant leur effacement
		Sketch.redraw_tick(self, delta)


func _draw() -> void:
	_pts.clear()
	_cols.clear()
	for pc: Piece in _pieces:
		var a := clampf((pc.life - _t) / FADE, 0.0, 1.0)
		if a <= 0.0:
			continue
		var w := cos(pc.flip)
		var ax := Vector2.from_angle(pc.rot) * pc.half.x * maxf(absf(w), 0.18)
		var ay := Vector2.from_angle(pc.rot + PI * 0.5) * pc.half.y
		# vu par la tranche ou par son revers, le papier s'assombrit un peu (toute ombre tire vers SHADOW)
		var col := pc.col.lerp(Sketch.SHADOW, 0.1 + 0.2 * (1.0 - absf(w)) + (0.06 if w < 0.0 else 0.0))
		_shape(pc.p + SHADOW_OFF, ax, ay, pc.disc, Color(Sketch.SHADOW, 0.24 * a))
		_shape(pc.p, ax, ay, pc.disc, Color(col, a))
	if not _pts.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(), _pts, _cols)


## Ajoute un confetti en triangles : une rondelle (hexagone, aplati par son retournement) ou une languette (2 triangles).
func _shape(c: Vector2, ax: Vector2, ay: Vector2, disc: bool, col: Color) -> void:
	if disc:
		var prev := c + ax
		for j in 6:
			var t := TAU * float(j + 1) / 6.0
			var q := c + ax * cos(t) + ay * sin(t)
			_pts.append(c)
			_pts.append(prev)
			_pts.append(q)
			prev = q
		for k in 18:
			_cols.append(col)
	else:
		var p0 := c - ax - ay
		var p2 := c + ax + ay
		_pts.append_array(PackedVector2Array([p0, c + ax - ay, p2, p0, p2, c - ax + ay]))
		for k in 6:
			_cols.append(col)
