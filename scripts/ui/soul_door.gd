class_name SoulDoor
extends Control
## La porte de la salle d'attente (11 déc. 2026), dans le mur du fond à droite de l'âme : les âmes entrent par là
## (Counter.Entry.DOOR, l'entrée par défaut). Fermée, elle est peinte dans le fond (fond_haut) et ce nœud est caché : il
## ne coûte rien. Ouverte, il pose dans l'ouverture, rognés à elle : la salle d'attente (son sol, son mur du fond éclairé),
## la file d'attente en ombres douces (six silhouettes de tailles variées, qui respirent à peine et avancent d'une place à
## chaque âme qui entre), le battant qui pivote sur ses gonds avec l'affiche « Perdu ? » (redessiné seulement quand son
## angle change), et ce qui, sur le guichet, passe devant la porte. Background le pose juste après le fond : teinté comme
## la pièce, et la nuit, la lumière de la lampe et le reflet de lune passent dessus comme sur le mur.
## Mouvements réduits : la porte ne s'ouvre jamais (l'âme paraît en fondu à sa place : Counter).
## Géométrie et images : DoorData (généré par dev/styles/v3_src/export_porte.py).

const OPEN_TIME := 0.3          # elle s'ouvre en 0,3 s au plus…
const CLOSE_TIME := 0.5         # … et se referme en 0,5 s, une fois l'âme passée
const HOLD := 0.2               # grande ouverte encore un instant après le passage de l'âme
const WAIT_MAX := 1.5           # ouverte et personne n'entre (l'âme suivante n'est pas venue) : elle se referme
const SHUFFLE := 0.6            # la file avance d'une place en 0,6 s (plus vite quand les âmes se pressent)
const BOB := 1.2                # les ombres respirent : 1,2 px à la place la plus proche, moins au loin
const STRIPS := 8               # bandes verticales du battant en perspective

## La porte du décor en jeu (la dernière posée) : Counter l'ouvre par `open_door` et `let_in`.
static var current: SoulDoor

static var _tex_cache: Dictionary = {}

## 0 fermée … 1 grande ouverte (le battant tourne de ajar × DoorData.OPEN_DEG degrés).
var ajar: float = 0.0
var _head: float = 0.0          # avancée de la file (une place par âme entrée), qui suit _head_to en glissant
var _head_to: float = 0.0
var _shuffle: float = SHUFFLE
var _t: float = 0.0
var _tw: Tween
var _leaf: Control
var _shadows: Array[TextureRect] = []
var _drawn: float = -1.0        # ouverture du battant à son dernier dessin


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = DoorData.CLIP.position
	size = DoorData.CLIP.size
	clip_contents = true
	visible = false


func _ready() -> void:
	set_process(false)   # fermée : rien à animer (Godot vient de l'allumer, le script ayant un _process)
	_piece("couloir")
	for j in DoorData.SHADOWS:
		var r := _piece("ombre_%d" % (j + 1))
		r.pivot_offset = DoorData.PIECES["ombre_%d" % (j + 1)]["origin"]
		_shadows.append(r)
	_leaf = Control.new()
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaf.size = size
	_leaf.draw.connect(_draw_leaf)
	add_child(_leaf)
	if DoorData.PIECES.has("devant"):
		_piece("devant")
	_tex("battant")   # chargé d'avance : la première porte qui s'ouvre ne charge rien pendant le jeu (≈ 3 ms)


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func _tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		_tex_cache[name] = load(DoorData.DIR + name + ".png")
	return _tex_cache[name]


## Une image de la porte, posée à sa place de la scène (repère : l'ouverture).
func _piece(name: String) -> TextureRect:
	var r := TextureRect.new()
	var rect: Rect2 = DoorData.PIECES[name]["rect"]
	r.texture = _tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = rect.size
	r.position = rect.position - DoorData.CLIP.position
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


# ---------------------------------------------------------------- ce que Counter demande

## La porte s'ouvre (en `t` secondes au plus) : l'âme servie s'attarde, la suivante va entrer. Si personne n'entre, elle
## se referme d'elle-même.
static func open_door(t: float) -> void:
	if current != null and is_instance_valid(current):
		current._open(t)


## Une âme entre par la porte, sur `t` secondes : la porte s'ouvre si elle ne l'est pas encore (au plus tard quand l'âme
## paraît sur le seuil, à `show` × t), l'ombre de tête de la file s'avance et s'efface pendant que l'âme prend corps,
## puis la porte se referme derrière elle.
static func let_in(t: float, show: float) -> void:
	if current != null and is_instance_valid(current):
		current._let_in(t, show)


func _open(t: float) -> void:
	if Access.reduced_motion:
		return
	_begin()
	_tw = create_tween()
	_tw.tween_property(self, "ajar", 1.0, maxf(t, 0.0) * (1.0 - ajar)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(WAIT_MAX)
	_close_after(_tw)


func _let_in(t: float, show: float) -> void:
	if Access.reduced_motion:
		return
	_begin()
	var t_open := minf(OPEN_TIME, show * t) * (1.0 - ajar)
	_shuffle = clampf(t * 0.7, 0.15, SHUFFLE)
	_tw = create_tween()
	_tw.tween_property(self, "ajar", 1.0, t_open).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_callback(_advance).set_delay(show * t)
	# elle se referme quand l'âme est presque à sa place, loin du seuil (aux trois quarts de son trajet), un instant après
	_tw.tween_interval(maxf(0.0, 0.75 * t + HOLD - maxf(t_open, show * t)))
	_close_after(_tw)


func _begin() -> void:
	if _tw:
		_tw.kill()
	if not visible:
		visible = true
		set_process(true)
		modulate = Background.room_tint
		_place_shadows()


## L'âme de tête entre : la file avance d'une place.
func _advance() -> void:
	_head_to += 1.0


func _close_after(tw: Tween) -> void:
	tw.tween_property(self, "ajar", 0.0, CLOSE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_closed)


## Fermée : peinte dans le fond, le nœud se cache (plus rien à dessiner ni à animer).
func _closed() -> void:
	visible = false
	set_process(false)
	_head = fposmod(_head_to, float(DoorData.SHADOWS))
	_head_to = _head


# ---------------------------------------------------------------- ouverte

func _process(delta: float) -> void:
	_t += delta
	modulate = Background.room_tint
	if _head < _head_to:
		_head = minf(_head_to, _head + delta * maxf(1.0, _head_to - _head) / _shuffle)
	_place_shadows()
	if ajar != _drawn:
		_leaf.queue_redraw()


## La file : la silhouette j est à la place q = j − _head (modulo le nombre de silhouettes). De 0 à la dernière place, elle
## glisse d'une place à l'autre ; entre la dernière et la suivante, elle paraît au fond de la file (une âme arrive) ; juste
## avant la place 0 (q revient de 0 par le haut), elle entre : elle avance vers le seuil en s'effaçant, pendant que l'âme
## prend corps sur le seuil.
func _place_shadows() -> void:
	var n := float(DoorData.SHADOWS)
	var slots: Array = DoorData.SLOTS
	var last := slots.size() - 1
	for j in _shadows.size():
		var r := _shadows[j]
		var q := fposmod(float(j) - _head, n)
		var at: Vector2
		var k: float
		var a: float
		if q <= float(last):
			var i := int(q)
			var f := q - float(i)
			var s0: Array = slots[i]
			var s1: Array = slots[mini(i + 1, last)]
			at = (s0[0] as Vector2).lerp(s1[0], f)
			k = lerpf(float(s0[1]), float(s1[1]), f)
			a = lerpf(float(s0[2]), float(s1[2]), f)
		elif q < float(last + 1):
			var s: Array = slots[last]
			at = s[0]
			k = float(s[1])
			a = float(s[2]) * (float(last + 1) - q)
		else:
			var u := n - q   # 0 … 1 : elle sort de la file
			var s: Array = slots[0]
			at = (s[0] as Vector2).lerp(DoorData.ENTRY_FEET, 0.5 * u)
			k = float(s[1]) * (1.0 + 0.2 * u)
			a = float(s[2]) * (1.0 - u)
		r.visible = a > 0.004
		if not r.visible:
			continue
		at.y += BOB * k * sin(_t * TAU / (2.6 + 0.37 * float(j)) + 1.7 * float(j))
		r.scale = Vector2(k, k)
		r.position = at - r.pivot_offset - position
		r.modulate = Color(1.0, 1.0, 1.0, a)


## Le battant, ouvert de `ajar` : son image (telle qu'il est peint, porte fermée) en bandes verticales, chacune posée là où
## la caméra du décor voit cette tranche du battant tourné ; il s'assombrit en se détournant de la lumière de la pièce.
func _draw_leaf() -> void:
	_drawn = ajar
	var tex := _tex("battant")
	var tr: Rect2 = DoorData.PIECES["battant"]["rect"]
	var th := deg_to_rad(DoorData.OPEN_DEG * ajar)
	var k := DoorData.F / DoorData.WALL_Z
	var dk := 1.0 - 0.22 * sin(th)
	var c := Color(dk, dk, dk)
	var cols := PackedColorArray([c, c, c, c])
	var o := position
	# haut et bas du battant fermé, dans l'image
	var v0 := (DoorData.VY - k * (DoorData.LEAF_H - DoorData.EYE) - tr.position.y) / tr.size.y
	var v1 := (DoorData.VY + k * DoorData.EYE - tr.position.y) / tr.size.y
	var p_top := Vector2.ZERO
	var p_bot := Vector2.ZERO
	var pu := 0.0
	for i in STRIPS + 1:
		var d := DoorData.LEAF_W * float(i) / float(STRIPS)   # distance aux gonds (cm)
		var z := DoorData.WALL_Z + d * sin(th)
		var x := DoorData.VX + DoorData.F * (DoorData.HINGE_X + DoorData.LEAF_SIDE * d * cos(th) - DoorData.CAM_X) / z - o.x
		var top := Vector2(x, DoorData.VY - DoorData.F * (DoorData.LEAF_H - DoorData.EYE) / z - o.y)
		var bot := Vector2(x, DoorData.VY + DoorData.F * DoorData.EYE / z - o.y)
		var u := (DoorData.VX + k * (DoorData.HINGE_X + DoorData.LEAF_SIDE * d - DoorData.CAM_X) - tr.position.x) / tr.size.x
		if i > 0:
			_leaf.draw_polygon(PackedVector2Array([p_top, top, bot, p_bot]), cols,
				PackedVector2Array([Vector2(pu, v0), Vector2(u, v0), Vector2(u, v1), Vector2(pu, v1)]), tex)
		p_top = top
		p_bot = bot
		pu = u
