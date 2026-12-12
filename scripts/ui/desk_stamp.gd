class_name DeskStamp
extends Control
## Le gros tampon du bureau et son encreur, sur le plateau à droite des reçus (images peintes à part,
## dev/styles/v3_src/papiers.py : le tampon bouge). Au repos, rien ne bouge et rien ne se redessine : le tampon ne fait que
## déplacer ses images (position, rotation, échelle), jamais un redessin.
##   - Des reçus attendent (`waiting`, réglé par ReceiptTray) : de temps en temps, le tampon se soulève, se penche vers eux
##     et tapote le plateau, sans bruit — l'invitation : « il y a à tamponner ». Jamais en mouvements réduits : là, c'est la
##     case pointillée du reçu du dessus (ReceiptTray) qui le dit, sans bouger (elle est là aussi en mouvements normaux).
##   - Un reçu tamponné (`blow`) : le tampon saute sur le reçu du dessus, s'abat (c'est là que l'empreinte se pose et que le
##     reçu part vers la carte de pointage), se relève et revient sur son socle. Rien en mouvements réduits.
## Il prend la teinte de la pièce, comme le décor du plateau. Créé par main dans tous les cas (le décor ne le peint plus) ;
## la zone de clic et la curiosité du tampon (`DecorData.HOTSPOTS["stamp"]`) restent celles de ReceiptTray et d'EasterEggs.

const REST := Vector2(732.0, 414.5)                      # le milieu du dessous de la semelle, au repos
const BODY_FRAME := Rect2(-15.0, -48.0, 30.0, 51.0)      # l'image du tampon autour de ce point (papiers.py STAMP_FRAME)
const SHADOW_FRAME := Rect2(-26.0, -7.0, 52.0, 14.0)     # son ombre, autour de son centre (papiers.py STAMP_SHADOW_FRAME)
const SHADOW_DY := 0.5                                   # l'ombre, juste sous la semelle
const PAD_FRAME := Rect2(664.0, 394.0, 60.0, 30.0)       # l'encreur, à sa place (papiers.py PAD_FRAME)
## L'invitation : toutes les NUDGE_EVERY secondes tant que des reçus attendent (la première peu après le premier reçu),
## le tampon se soulève de NUDGE_LIFT pixels en se penchant vers eux (NUDGE_TILT, radians), et tapote deux fois.
const NUDGE_EVERY := 4.5
const NUDGE_FIRST := 1.2
const NUDGE_TIME := 0.9
const NUDGE_LIFT := 7.0
const NUDGE_TILT := -0.14
## Le coup : le saut jusqu'au reçu (en arc), le coup lui-même, le temps posé, le retour.
const HOP_TIME := 0.11
const SLAM_TIME := 0.05
const HOLD_TIME := 0.06
const BACK_TIME := 0.22
const HOP_LIFT := 14.0
const SQUASH := 0.08                                     # il s'écrase un rien en touchant le reçu

const TEX_BODY := preload("res://art/directeur/tampon.png")
const TEX_SHADOW := preload("res://art/directeur/tampon_ombre.png")
const TEX_PAD := preload("res://art/directeur/encreur.png")

## Le tampon du bureau en jeu (ReceiptTray le fait bouger) ; null hors de la scène du jeu.
static var instance: DeskStamp = null

## Des reçus attendent d'être tamponnés : l'invitation revient de temps en temps.
var waiting: bool = false:
	set(value):
		if value and not waiting:
			_wait_t = NUDGE_EVERY - NUDGE_FIRST
		waiting = value
var _pad: TextureRect
var _shadow: TextureRect
var _body: TextureRect
var _anim: String = ""                                   # "", "nudge" ou "blow"
var _t: float = 0.0                                      # temps dans l'animation en cours
var _from := REST                                        # d'où part le coup (là où était le tampon)
var _to := REST                                          # où il s'abat
var _from_lift: float = 0.0
var _cur_at := REST                                      # la pose montrée (`_pose`)
var _cur_lift: float = 0.0
var _wait_t: float = 0.0
var _tint := Color(0.0, 0.0, 0.0, 0.0)


## Une image du tampon, posée à la taille du jeu (au double dans le fichier), filtrée comme le décor.
static func _image(tex: Texture2D, frame: Rect2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = frame.position
	r.size = frame.size
	return r


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad = _image(TEX_PAD, PAD_FRAME)
	add_child(_pad)
	_shadow = _image(TEX_SHADOW, SHADOW_FRAME)
	_shadow.pivot_offset = -SHADOW_FRAME.position
	add_child(_shadow)
	_body = _image(TEX_BODY, BODY_FRAME)
	_body.pivot_offset = -BODY_FRAME.position   # il pivote et s'écrase autour du milieu de sa semelle
	add_child(_body)
	_pose(REST, 0.0, 0.0, 0.0)


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


## Où est le tampon : le milieu du dessous de la semelle (`at`), soulevé de `lift`, penché de `tilt`, écrasé de `squash`.
## L'ombre reste sur le plateau, sous lui, plus petite et plus pâle quand il monte.
func _pose(at: Vector2, lift: float, tilt: float, squash: float) -> void:
	_cur_at = at
	_cur_lift = lift
	_body.position = at + Vector2(0.0, -lift) + BODY_FRAME.position
	_body.rotation = tilt
	_body.scale = Vector2(1.0 + squash, 1.0 - squash)
	var k := clampf(1.0 - lift / 30.0, 0.35, 1.0)
	_shadow.position = at + Vector2(0.0, SHADOW_DY) + SHADOW_FRAME.position
	_shadow.scale = Vector2(k, k)
	_shadow.modulate.a = k


## Le coup sur le reçu dont le tampon vise `at` (le milieu de la case pointillée) : renvoie dans combien de secondes il
## touche le reçu (0 en mouvements réduits : rien ne bouge).
func blow(at: Vector2) -> float:
	if Access.reduced_motion:
		return 0.0
	# il part d'où il est (un coup peut en suivre un autre avant son retour, ou couper l'invitation)
	_from = _cur_at
	_from_lift = _cur_lift
	_to = at
	_anim = "blow"
	_t = 0.0
	return HOP_TIME + SLAM_TIME


## L'invitation : il se soulève en se penchant vers les reçus, tapote deux fois, se repose.
func nudge() -> void:
	if Access.reduced_motion or _anim != "":
		return
	_anim = "nudge"
	_t = 0.0


func _process(delta: float) -> void:
	var tint := Background.room_tint
	if not tint.is_equal_approx(_tint):
		_tint = tint
		modulate = tint
	if waiting and _anim == "" and not Access.reduced_motion:
		_wait_t += delta
		if _wait_t >= NUDGE_EVERY:
			_wait_t = 0.0
			nudge()
	if _anim == "":
		return
	_t += delta
	if _anim == "nudge":
		_step_nudge()
	else:
		_step_blow()


func _step_nudge() -> void:
	var t := _t / NUDGE_TIME
	if t >= 1.0 or Access.reduced_motion:
		_anim = ""
		_pose(REST, 0.0, 0.0, 0.0)
		return
	# monte et se penche (0..0,35), redescend tapoter (0,35..0,5), un petit rebond, un second tapotis (0,5..0,7), se repose
	var lift := 0.0
	var tilt := 0.0
	if t < 0.35:
		var u := ease(t / 0.35, 0.4)
		lift = NUDGE_LIFT * u
		tilt = NUDGE_TILT * u
	elif t < 0.5:
		var u := (t - 0.35) / 0.15
		lift = NUDGE_LIFT * (1.0 - u * u)
		tilt = NUDGE_TILT
	elif t < 0.7:
		var u := (t - 0.5) / 0.2
		lift = NUDGE_LIFT * 0.4 * sin(u * PI)
		tilt = NUDGE_TILT * (1.0 - u * 0.3)
	else:
		var u := (t - 0.7) / 0.3
		tilt = NUDGE_TILT * 0.7 * (1.0 - ease(u, 0.5))
	_pose(REST, lift, tilt, 0.0)


func _step_blow() -> void:
	var t := _t
	if Access.reduced_motion or t >= HOP_TIME + SLAM_TIME + HOLD_TIME + BACK_TIME:
		_anim = ""
		_pose(REST, 0.0, 0.0, 0.0)
		return
	var at: Vector2
	var lift := 0.0
	var tilt := 0.0
	var squash := 0.0
	if t < HOP_TIME:
		# le saut : en arc, au-dessus du reçu
		var u := t / HOP_TIME
		at = _from.lerp(_to, ease(u, 0.6))
		lift = lerpf(_from_lift, HOP_LIFT * 0.6, u) + HOP_LIFT * 0.6 * sin(u * PI)
		tilt = -0.1 * sin(u * PI)
	elif t < HOP_TIME + SLAM_TIME:
		# il s'abat
		var u := (t - HOP_TIME) / SLAM_TIME
		at = _to
		lift = HOP_LIFT * 0.6 * (1.0 - u * u)
	elif t < HOP_TIME + SLAM_TIME + HOLD_TIME:
		# posé, il s'écrase un rien, puis se redresse
		var u := (t - HOP_TIME - SLAM_TIME) / HOLD_TIME
		at = _to
		squash = SQUASH * (1.0 - u)
	else:
		# il se relève et rentre sur son socle, en arc
		var u := (t - HOP_TIME - SLAM_TIME - HOLD_TIME) / BACK_TIME
		var e := ease(u, -1.8)
		at = _to.lerp(REST, e)
		lift = HOP_LIFT * 0.8 * sin(e * PI)
		tilt = 0.06 * sin(e * PI)
	_pose(at, lift, tilt, squash)
