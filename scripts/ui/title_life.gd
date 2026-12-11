class_name TitleLife
extends Control
## La vie de la salle d'attente de l'écran d'accueil (11 déc. 2026 ; l'utilisateur : « sur l'écran d'accueil, il n'y a
## pas d'animations »). Posée par l'écran titre juste après le fond, sous la file d'âmes ; la composition ne change pas.
##  - La lampe (`lampe.png`, ôtée du fond) se balance à peine, comme un pendule qu'un courant d'air entretient ; touchée,
##    elle se balance plus fort, puis se calme (celle du guichet se balance aussi au clic).
##  - La poussière danse dans sa lumière, sous l'abat-jour, devant le mur : des grains dorés qui dérivent, paraissent et
##    s'effacent (un lot de petits carrés de la même texture : un seul tracé groupé par le moteur).
##  - Des ombres passent derrière la vitre dépolie de la porte (`ombre_vitre_*.png`, déjà floues), rognées à la vitre :
##    un chapeau, des oreilles de lapin, un pompon, une pile de dossiers ; parfois l'ombre s'arrête, ou rebrousse chemin.
##  - Quand l'écran titre appelle la suivante (`ring`, `open_door`, `close_door`) : le voyant du distributeur s'allume, et
##    la porte s'ouvre sur le bureau éclairé (`porte_couloir.png`) : son battant (`porte_battant.png`, découpé dans le fond)
##    tourne sur ses gonds, en perspective, et sa lumière passe au sol.
## Trois variantes, `style` (DESK404_ACCUEIL au lancement) : "sobre" (la lampe et la poussière), "douce" (par défaut ; en
## plus, des ombres derrière la vitre, et de loin en loin la file avance), "vivante" (plus de poussière, des ombres plus
## souvent, la file avance plus souvent et une âme de la file sautille de temps en temps : voir `title_screen.gd`).
## Mouvements réduits : rien ne bouge (la lampe pend droite, ni poussière ni ombre, la porte reste fermée).
## Coût : seule la poussière se redessine (30 fois par seconde) ; la lampe, l'ombre et le voyant bougent par
## transformations ; la porte n'est dessinée que pendant qu'elle tourne (cachée, fermée : elle est peinte dans le fond).
## Repères : ceux de l'image de fond (`dev/styles/v3_src/ecrans.py`, qui les imprime) ; les changer oblige à réexporter.

const STYLES: Array[String] = ["sobre", "douce", "vivante"]
## La variante (lue à la construction de l'écran titre). DESK404_ACCUEIL=sobre|douce|vivante l'impose au lancement.
static var style: String = _style_at_launch()

const DIR := "res://art/ecrans/"
# --- la lampe : un pendule (période LAMP_PERIOD, amortissement LAMP_DAMP) qu'un léger courant d'air entretient
const LAMP_RECT := Rect2(575.0, 85.0, 94.0, 114.0)   # l'image de la lampe, à l'écran
const LAMP_PIVOT := Vector2(621.49, 89.66)            # son accroche au plafond
const LAMP_SWAY := 1.3          # amplitude entretenue (degrés)
const LAMP_PERIOD := 3.4        # secondes par aller-retour
const LAMP_DAMP := 0.09         # amortissement (part du critique) : un grand balancement s'éteint en une dizaine de secondes
const LAMP_PUSH := 6.0          # touchée : elle gagne autant de degrés d'amplitude, dans le sens où elle allait
const LAMP_HIT := Rect2(586.0, 140.0, 72.0, 60.0)    # où la toucher (l'abat-jour, en coordonnées de l'écran)
# --- la poussière, dans le cône de lumière : du bord de l'abat-jour au milieu de la flaque au sol
const LIGHT_TOP := Vector2(621.5, 200.0)
const LIGHT_FLOOR := Vector2(621.5, 508.0)
const LIGHT_HALF := Vector2(30.0, 168.0)   # demi-largeur du cône en haut et au sol
const DUST := {"sobre": 14, "douce": 20, "vivante": 26}
const DUST_DEPTH := 0.6         # jusqu'où les grains naissent dans le cône (0 l'abat-jour, 1 le sol) : devant le mur
const DUST_COL := Color(1.0, 0.9, 0.64)   # doré, comme la lumière de la lampe (sur le mur vert d'eau, il se voit)
# --- les ombres derrière la vitre
const GLASS := Rect2(689.0, 268.0, 62.0, 85.0)       # la vitre dépolie de la porte
const SHADE_SIZE := Vector2(76.0, 124.0)               # la toile d'une ombre (ombre_vitre_*.png, au double)
const SHADE_KINDS := 4
const SHADE_ALPHA := 0.38
const SHADE_EVERY := {"douce": Vector2(7.0, 15.0), "vivante": Vector2(4.5, 9.0)}   # entre deux passages (s)
const SHADE_FIRST := Vector2(2.5, 4.5)                 # le premier, peu après l'ouverture de l'écran
# --- la porte : la caméra du fond (le point (X, Y, Z) en cm est à l'écran en (VX + F × X / Z, VY − F × (Y − EYE) / Z))
const LEAF := Rect2(675.0, 252.0, 90.0, 205.0)        # le battant fermé
const VX := 430.0
const VY := 262.0
const F := 600.0
const EYE := 195.0
const HINGE_X := 335.0          # les gonds, à droite (la poignée est à gauche) ; le battant s'ouvre vers la salle
const LEAF_W := 90.0
const LEAF_H := 205.0
const WALL_Z := 600.0
const OPEN_DEG := 70.0          # vu d'ici, le battant passe par la tranche à 61° : grand ouvert, on voit son revers
const STRIPS := 8               # bandes verticales du battant en perspective
const OPEN_TIME := 0.55
const CLOSE_TIME := 0.75
const SPILL := Rect2(668.0, 452.0, 132.0, 28.0)      # la lumière du bureau au sol, devant la porte ouverte
# --- le voyant du distributeur
const BULB := Vector2(1211.0, 53.0)   # le milieu du dôme (un demi-disque de 15 px posé sur la machine)
const BULB_RISE := 0.15
const BULB_HOLD := 0.7
const BULB_FADE := 1.1

## Plus aucune ombre ne commence (un panneau couvre l'écran, une partie démarre) ; la lampe et la poussière continuent.
var quiet: bool = false
## Passages d'ombre commencés depuis l'ouverture (tests).
var shadows_passed: int = 0

var _t: float = 0.0
var _still: bool = false
var _rng := RandomNumberGenerator.new()
# lampe
var _lamp: TextureRect
var _theta: float = 0.0         # degrés
var _omega: float = 0.0         # degrés par seconde
# poussière
var _dust_layer: Control
var _dust_drawn: bool = false
# (un grain suit un chemin calculé d'après son âge : départ + dérive en sinus + une lente retombée)
var _m_from := PackedVector2Array()
var _m_amp := PackedVector2Array()     # amplitude de la dérive (px)
var _m_w := PackedVector3Array()       # pulsations : dérive en x, en y, scintillement
var _m_ph := PackedVector3Array()      # phases
var _m_age := PackedFloat32Array()
var _m_life := PackedFloat32Array()
var _m_r := PackedFloat32Array()
var _m_lit := PackedFloat32Array()     # l'éclat de l'endroit où il est né (plus vif au cœur de la lumière, en haut)
var _m_p := PackedVector2Array()       # où il est
var _m_a := PackedFloat32Array()       # son opacité (0 : invisible)
var _dust_dt: float = 0.0              # temps pas encore passé à la poussière (elle avance 30 fois par seconde)
# ombres
var _glass: Control
var _shade: TextureRect
var _shade_tex: Array[Texture2D] = []
var _shade_on: bool = false
var _shade_t: float = 0.0
var _shade_dur: float = 4.0
var _shade_dir: float = 1.0
var _shade_stop: float = -1.0    # fraction du trajet où elle s'arrête (-1 : jamais)
var _shade_hold: float = 0.0
var _shade_back: bool = false    # après l'arrêt, elle rebrousse chemin
var _shade_y: float = 0.0
var _next_shade: float = 0.0
# porte
var _door: Control
var _spill: TextureRect
var _tex_leaf: Texture2D
var _tex_room: Texture2D
var _ajar: float = 0.0
var _door_from: float = 0.0
var _door_to: float = 0.0
var _door_t: float = 1.0
var _door_dur: float = 1.0
var _door_drawn: float = -1.0
# voyant
var _bulb_core: TextureRect
var _bulb_halo: TextureRect
var _bulb_t: float = -1.0

static var _dot_tex: ImageTexture
static var _glow_tex: ImageTexture


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280.0, 720.0)
	_rng.seed = randi()   # du tirage global : une capture qui le fixe (seed) se refait à l'identique


func _ready() -> void:
	_tex_room = _load("porte_couloir.png")
	_tex_leaf = _load("porte_battant.png")
	for i in SHADE_KINDS:
		var tx := _load("ombre_vitre_%d.png" % (i + 1))
		if tx != null:
			_shade_tex.append(tx)
	# la porte ouverte : le bureau éclairé, puis le battant qui tourne (caché, fermée : elle est peinte dans le fond)
	_door = DrawLayer.new(_draw_door)
	_door.name = "Porte"
	_door.position = LEAF.position
	_door.size = LEAF.size
	_door.visible = false
	add_child(_door)
	_spill = _glow_rect(SPILL, Color(1.0, 0.94, 0.75, 0.0))
	_spill.name = "LumiereDeLaPorte"
	# l'ombre derrière la vitre, rognée à la vitre (sans toucher à son cerne)
	_glass = Control.new()
	_glass.name = "Vitre"
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.clip_contents = true
	_glass.position = GLASS.position + Vector2(1.5, 1.5)
	_glass.size = GLASS.size - Vector2(3.0, 3.0)
	add_child(_glass)
	_shade = TextureRect.new()
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shade.size = SHADE_SIZE
	_shade.modulate = Color(1.0, 1.0, 1.0, SHADE_ALPHA)
	_shade.visible = false
	_glass.add_child(_shade)
	# la lampe, son accroche au plafond pour pivot
	_lamp = TextureRect.new()
	_lamp.name = "Lampe"
	_lamp.texture = _load("lampe.png")
	_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lamp.stretch_mode = TextureRect.STRETCH_SCALE
	_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_lamp.position = LAMP_RECT.position
	_lamp.size = LAMP_RECT.size
	_lamp.pivot_offset = LAMP_PIVOT - LAMP_RECT.position
	add_child(_lamp)
	var hit := Control.new()   # l'abat-jour se touche (sans prendre le focus du clavier)
	hit.name = "ToucherLaLampe"
	hit.position = LAMP_HIT.position
	hit.size = LAMP_HIT.size
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND   # comme sur les âmes de la file
	hit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Audio.sfx_pitch("squeak", randf_range(-3.0, 3.0))   # comme le décor touché au bureau (EasterEggs)
			nudge_lamp())
	add_child(hit)
	# la poussière, dans la lumière de la lampe
	_dust_layer = DrawLayer.new(_draw_dust)
	_dust_layer.name = "Poussiere"
	_dust_layer.size = size
	add_child(_dust_layer)
	var n := int(DUST.get(style, 20))
	_m_from.resize(n)
	_m_amp.resize(n)
	_m_w.resize(n)
	_m_ph.resize(n)
	_m_age.resize(n)
	_m_life.resize(n)
	_m_r.resize(n)
	_m_lit.resize(n)
	_m_p.resize(n)
	_m_a.resize(n)
	for i in n:
		_spawn_mote(i, true)
	# le voyant du distributeur : un halo et un cœur, éteints
	_bulb_halo = _glow_rect(Rect2(BULB - Vector2(34.0, 30.0), Vector2(68.0, 60.0)), Color(1.0, 0.9, 0.62, 0.0))
	_bulb_core = _glow_rect(Rect2(BULB - Vector2(14.0, 11.0), Vector2(28.0, 22.0)), Color(1.0, 0.98, 0.86, 0.0))
	# la lampe part de son balancement entretenu (pas d'un arrêt) ; la première ombre vient vite
	var w := TAU / LAMP_PERIOD
	var ph := _rng.randf() * TAU
	_theta = LAMP_SWAY * sin(ph)
	_omega = LAMP_SWAY * w * cos(ph)
	_t = ph / w
	_next_shade = _rng.randf_range(SHADE_FIRST.x, SHADE_FIRST.y)


static func _style_at_launch() -> String:
	var v := OS.get_environment("DESK404_ACCUEIL")
	return v if v in STYLES else "douce"


static func _load(file: String) -> Texture2D:
	var p := DIR + file
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	push_warning("Écran d'accueil : image absente (%s) : relancer dev/styles/v3_src/ecrans.py accueil, puis --import" % p)
	return null


func _glow_rect(r: Rect2, col: Color) -> TextureRect:
	var g := TextureRect.new()
	g.texture = _glow_texture()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.position = r.position
	g.size = r.size
	g.modulate = col
	g.visible = false
	add_child(g)
	return g


# ---------------------------------------------------------------- ce que l'écran titre et les tests appellent

## Angle de la lampe (degrés ; positif : le bas de l'abat-jour part vers la gauche).
func lamp_angle() -> float:
	return _theta


## Touchée : elle gagne LAMP_PUSH degrés d'amplitude, dans le sens où elle allait.
func nudge_lamp() -> void:
	if Access.reduced_motion:
		return
	var w := TAU / LAMP_PERIOD
	_omega += (1.0 if _omega >= 0.0 else -1.0) * LAMP_PUSH * w


## Les grains de poussière visibles (positions à l'écran).
func dust_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	if _still:
		return out
	for i in _m_a.size():
		if _m_a[i] > 0.02:
			out.append(_m_p[i])
	return out


## Une ombre passe derrière la vitre (faux si elle ne peut pas : mouvements réduits, porte ouverte, une autre passe).
func pass_shadow() -> bool:
	if Access.reduced_motion or _shade_on or _ajar > 0.0 or _shade_tex.is_empty():
		return false
	_shade_on = true
	_shade_t = 0.0
	_shade_dur = _rng.randf_range(3.6, 5.4)
	_shade_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	var r := _rng.randf()
	_shade_stop = _rng.randf_range(0.42, 0.58) if r < 0.4 else -1.0   # deux fois sur cinq, elle s'arrête un instant…
	_shade_back = r < 0.15                                             # … et parfois elle rebrousse chemin
	_shade_hold = _rng.randf_range(0.8, 1.4)
	_shade_y = _rng.randf_range(-10.0, 4.0)
	var k := _rng.randf_range(0.94, 1.06)
	_shade.texture = _shade_tex[_rng.randi() % _shade_tex.size()]
	_shade.size = SHADE_SIZE * k
	_shade.visible = true
	shadows_passed += 1
	_place_shade()
	return true


func shadow_shown() -> bool:
	return _shade.visible


## Ce qu'on voit de l'ombre : la part de la vitre où elle est rognée (coordonnées de l'écran).
func shadow_clip() -> Rect2:
	return Rect2(_glass.global_position, _glass.size).intersection(Rect2(_shade.global_position, _shade.size))


## 0 fermée … 1 grande ouverte.
func door_ajar() -> float:
	return _ajar


func open_door() -> void:
	_move_door(1.0, OPEN_TIME)


func close_door() -> void:
	_move_door(0.0, CLOSE_TIME)


## Le voyant du distributeur s'allume, puis s'éteint doucement.
func ring() -> void:
	if not Access.reduced_motion:
		_bulb_t = 0.0


## Éclat du voyant (0 éteint … 1).
func bulb_level() -> float:
	if _bulb_t < 0.0:
		return 0.0
	if _bulb_t < BULB_RISE:
		return smoothstep(0.0, BULB_RISE, _bulb_t)
	if _bulb_t < BULB_RISE + BULB_HOLD:
		return 1.0
	return 1.0 - smoothstep(0.0, BULB_FADE, _bulb_t - BULB_RISE - BULB_HOLD)


# ---------------------------------------------------------------- chaque image

func _process(delta: float) -> void:
	if Access.reduced_motion:
		_rest()
		return
	_still = false
	_t += delta
	_tick_lamp(delta)
	_tick_dust(delta)
	_tick_shade(delta)
	_tick_door(delta)
	_tick_bulb(delta)


## Mouvements réduits : tout s'arrête net, une fois (la lampe pend droite, ni poussière, ni ombre, porte fermée).
func _rest() -> void:
	if _still:
		return
	_still = true
	_theta = 0.0
	_omega = 0.0
	_lamp.rotation = 0.0
	_shade_on = false
	_shade.visible = false
	_ajar = 0.0
	_door_to = 0.0
	_door_from = 0.0
	_door.visible = false
	_spill.visible = false
	_bulb_t = -1.0
	_bulb_core.visible = false
	_bulb_halo.visible = false
	if _dust_drawn:
		_dust_layer.queue_redraw()   # efface les grains


## Un pendule amorti (période LAMP_PERIOD) qu'un léger courant d'air pousse à sa résonance : il entretient LAMP_SWAY
## degrés ; un coup (`nudge_lamp`) s'éteint en une dizaine de secondes. Pas de 20 ms au plus (`_t` a déjà avancé).
func _tick_lamp(delta: float) -> void:
	var w := TAU / LAMP_PERIOD
	var drive := LAMP_SWAY * 2.0 * LAMP_DAMP * w * w
	var dt := minf(delta, 0.25)
	var steps := maxi(1, ceili(dt / 0.02))
	var h := dt / float(steps)
	var t0 := _t - dt
	for i in steps:
		var acc := -w * w * _theta - 2.0 * LAMP_DAMP * w * _omega + drive * cos(w * (t0 + h * float(i + 1)))
		_omega += acc * h
		_theta += _omega * h
	_lamp.rotation = deg_to_rad(_theta)


# ---------------------------------------------------------------- la poussière

## (Re)place le grain `i` dans le cône de lumière : `born` = déjà là à l'ouverture (âge tiré au hasard dans sa vie).
## Seulement dans le haut du cône (DUST_DEPTH), devant le mur : plus bas, la file le cacherait. Il dérive d'une dizaine
## de pixels au plus : il garde l'éclat de l'endroit où il est né.
func _spawn_mote(i: int, born: bool) -> void:
	var v := DUST_DEPTH * pow(_rng.randf(), 0.8)   # un peu plus de grains près de la lampe
	var u := _rng.randf_range(-0.8, 0.8)
	_m_from[i] = Vector2(LIGHT_TOP.x + u * lerpf(LIGHT_HALF.x, LIGHT_HALF.y, v), lerpf(LIGHT_TOP.y, LIGHT_FLOOR.y, v))
	_m_lit[i] = 0.95 * (1.0 - smoothstep(0.5, 0.8, absf(u))) * (1.0 - 0.5 * v)
	_m_life[i] = _rng.randf_range(5.0, 11.0)
	_m_age[i] = _rng.randf() * _m_life[i] if born else 0.0
	_m_r[i] = _rng.randf_range(1.3, 2.6)
	_m_amp[i] = Vector2(_rng.randf_range(5.0, 10.0), _rng.randf_range(3.0, 5.0))
	_m_w[i] = Vector3(_rng.randf_range(0.35, 0.7), _rng.randf_range(0.25, 0.55), _rng.randf_range(1.2, 2.6))
	_m_ph[i] = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU)
	_m_a[i] = 0.0


## Chaque grain flotte (une lente dérive en sinus, qui retombe à peine), naît et s'éteint en douceur et scintille un
## peu. Elle avance 30 fois par seconde, quelle que soit la cadence : un pas fait moins d'un cinquième de pixel.
func _tick_dust(delta: float) -> void:
	_dust_dt += delta
	if _dust_dt < 1.0 / 30.0 - 0.001:
		return
	var dt := _dust_dt
	_dust_dt = 0.0
	for i in _m_age.size():
		var age := _m_age[i] + dt
		var life := _m_life[i]
		if age >= life:
			_spawn_mote(i, false)
			age = 0.0
			life = _m_life[i]
		_m_age[i] = age
		var w := _m_w[i]
		var ph := _m_ph[i]
		var amp := _m_amp[i]
		_m_p[i] = _m_from[i] + Vector2(amp.x * sin(w.x * age + ph.x), amp.y * sin(w.y * age + ph.y) + 1.2 * age)
		_m_a[i] = _m_lit[i] * smoothstep(0.0, 1.2, age) * (1.0 - smoothstep(life - 1.6, life, age)) \
			* (0.75 + 0.25 * sin(w.z * age + ph.z))
	_dust_layer.queue_redraw()


func _draw_dust(ci: CanvasItem) -> void:
	_dust_drawn = false
	if _still:
		return
	var tex := _dot_texture()
	for i in _m_a.size():
		var a := _m_a[i]
		if a > 0.02:
			var r := _m_r[i] * 2.0
			var p := _m_p[i]
			ci.draw_texture_rect(tex, Rect2(p.x - r, p.y - r, r * 2.0, r * 2.0), false, Color(DUST_COL, a))
			_dust_drawn = true


## Un grain : un point doux (texture calculée une fois, partagée).
static func _dot_texture() -> ImageTexture:
	if _dot_tex != null:
		return _dot_tex
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2((x + 0.5 - n * 0.5) / (n * 0.5), (y + 0.5 - n * 0.5) / (n * 0.5)).length()
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.3, 1.0, d)))   # un cœur plein, un bord doux
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex


## Une lueur ronde (voyant, lumière au sol) : calculée une fois, partagée, étirée à la taille voulue.
static func _glow_texture() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2((x + 0.5 - n * 0.5) / (n * 0.5), (y + 0.5 - n * 0.5) / (n * 0.5)).length()
			var k := 1.0 - smoothstep(0.0, 1.0, d)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, k * k))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


# ---------------------------------------------------------------- les ombres derrière la vitre

func _tick_shade(delta: float) -> void:
	if _shade_on:
		_shade_t += delta
		var end := _shade_dur
		if _shade_stop >= 0.0:
			end = _shade_hold + (2.0 * _shade_stop * _shade_dur if _shade_back else _shade_dur)
		if _ajar > 0.0 or _shade_t >= end:
			_shade_on = false
			_shade.visible = false
		else:
			_place_shade()
		return
	if quiet or not SHADE_EVERY.has(style) or _ajar > 0.0:
		return
	_next_shade -= delta
	if _next_shade <= 0.0:
		var every: Vector2 = SHADE_EVERY[style]
		_next_shade = _rng.randf_range(every.x, every.y)
		pass_shadow()


## L'ombre glisse d'un bord de la vitre à l'autre en flottant (elle mord toujours un peu sur la vitre tant qu'elle
## passe) ; arrêtée un instant, elle repart, ou rebrousse chemin. Vers la gauche, elle se retourne.
func _place_shade() -> void:
	var f := _shade_t / _shade_dur   # 0 → 1 : d'un bord à l'autre
	if _shade_stop >= 0.0:
		var t_stop := _shade_stop * _shade_dur
		if _shade_t >= t_stop + _shade_hold:
			var after := (_shade_t - t_stop - _shade_hold) / _shade_dur
			f = _shade_stop - after if _shade_back else _shade_stop + after
		elif _shade_t >= t_stop:
			f = _shade_stop
	var span := _glass.size.x + _shade.size.x - 4.0
	var x := 2.0 - _shade.size.x + span * clampf(f, 0.0, 1.0)
	if _shade_dir < 0.0:
		x = _glass.size.x - _shade.size.x - x   # le même trajet, de droite à gauche
	var back := _shade_back and _shade_t >= _shade_stop * _shade_dur + _shade_hold
	_shade.flip_h = (_shade_dir < 0.0) != back
	_shade.position = Vector2(x, _shade_y + 1.6 * sin(_t * 3.4))


# ---------------------------------------------------------------- la porte

func _move_door(to: float, dur: float) -> void:
	if Access.reduced_motion:
		return
	_door_from = _ajar
	_door_to = to
	_door_t = 0.0
	_door_dur = dur
	if to > 0.0 and _shade_on:
		_shade_on = false
		_shade.visible = false


func _tick_door(delta: float) -> void:
	if is_equal_approx(_ajar, _door_to) and _door_t >= _door_dur:
		return
	_door_t = minf(_door_t + delta, _door_dur)
	var k := _door_t / _door_dur
	var e := 1.0 - (1.0 - k) * (1.0 - k) if _door_to > _door_from else smoothstep(0.0, 1.0, k)   # s'ouvre d'un élan, se referme en douceur
	_ajar = lerpf(_door_from, _door_to, e)
	if _door_t >= _door_dur:
		_ajar = _door_to
	_door.visible = _ajar > 0.0
	_spill.visible = _ajar > 0.0
	_spill.modulate.a = 0.6 * _ajar
	if _ajar != _door_drawn:
		_door.queue_redraw()


## Le bureau éclairé dans l'ouverture, puis le battant ouvert de `_ajar` vers la salle, en bandes verticales : chacune
## posée là où la caméra du fond voit cette tranche du battant tourné (au-delà de la tranche, l'image se retourne d'elle-
## même : c'est son revers) ; il s'assombrit un peu en se détournant de la lampe.
func _draw_door(ci: CanvasItem) -> void:
	_door_drawn = _ajar
	if _ajar <= 0.0:
		return
	if _tex_room != null:
		ci.draw_texture_rect(_tex_room, Rect2(Vector2.ZERO, LEAF.size), false)
	if _tex_leaf == null:
		return
	var th := deg_to_rad(OPEN_DEG * _ajar)
	var dk := 1.0 - 0.2 * sin(th)
	var c := Color(dk, dk, dk)
	var cols := PackedColorArray([c, c, c, c])
	var o := LEAF.position
	var p_top := Vector2.ZERO
	var p_bot := Vector2.ZERO
	var pu := 0.0
	for i in STRIPS + 1:
		var d := LEAF_W * float(i) / float(STRIPS)   # distance aux gonds (cm)
		var z := WALL_Z - d * sin(th)
		var x := VX + F * (HINGE_X - d * cos(th)) / z - o.x
		var top := Vector2(x, VY - F * (LEAF_H - EYE) / z - o.y)
		var bot := Vector2(x, VY + F * EYE / z - o.y)
		var u := 1.0 - d / LEAF_W                    # dans l'image du battant fermé : 1 aux gonds, 0 au bord libre
		if i > 0:
			ci.draw_polygon(PackedVector2Array([p_top, top, bot, p_bot]), cols,
				PackedVector2Array([Vector2(pu, 0.0), Vector2(u, 0.0), Vector2(u, 1.0), Vector2(pu, 1.0)]), _tex_leaf)
		p_top = top
		p_bot = bot
		pu = u


# ---------------------------------------------------------------- le voyant

func _tick_bulb(delta: float) -> void:
	if _bulb_t < 0.0:
		return
	_bulb_t += delta
	var k := bulb_level()
	if _bulb_t > BULB_RISE + BULB_HOLD + BULB_FADE:
		_bulb_t = -1.0
		k = 0.0
	_bulb_halo.visible = k > 0.0
	_bulb_core.visible = k > 0.0
	_bulb_halo.modulate.a = 0.75 * k
	_bulb_core.modulate.a = 0.95 * k
