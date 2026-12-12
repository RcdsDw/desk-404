class_name ExitDoor
extends Control
## [sortie] La porte de sortie des âmes (12 déc. 2026, demande de l'utilisateur : « Quand l'âme s'en va, j'aimerais [...]
## qu'elle reparte vers une porte qu'on mettrait sur la droite, peut-être, derrière le menu ») : dans le mur du fond du
## coin que découvre le registre replié. Enfant de RoomCorner, juste après le fond du coin : cachée avec lui, derrière
## les décos du coin, les stagiaires et l'âme. La même famille que la porte des âmes (SoulDoor), son reflet : gonds à
## gauche (son battant ouvert disparaît derrière le tableau gauche : on ne voit plus que la lumière), une petite plaque
## émaillée « SORTIE ». Elle n'est pas peinte dans le fond (le décor garde le mur nu, x 985..1135, y 135..440) : ce nœud
## la pose toujours, en quatre images d'ExitDoorData (dev/styles/v3_src/export_sortie.py), chargées à sa création (le
## masque de l'âme qui s'en va y est préparé aussi, `_warm_mask`) :
##   halo     la lumière qui déborde de la porte ouverte (le carrelage devant elle, un voile autour) ;
##   lumière  ce qu'on voit par l'ouverture : le seuil, le tableau droit, une clarté crème et or (pas de salle) ;
##   battant  le battant fermé, posé tel quel ; quand il pivote, son image en bandes de perspective (comme SoulDoor),
##            redessinée seulement quand son angle change ;
##   cadre    le chambranle et son ombre sur le mur, par-dessus ; fermée, un fil de lumière passe sous la porte.
## L'âme servie qui s'en va (SoulExit) la tient ouverte (`hold_open`) : elle s'ouvre en OPEN_TIME, et se referme en
## CLOSE_TIME quand plus personne ne la tient (plusieurs âmes peuvent la tenir à la fois). Elle s'ouvre et se ferme même
## cachée (registre ouvert) : replié en plein passage, le registre la découvre telle qu'elle doit être. Teintée comme la
## pièce ; sa lumière l'est à peine (la nuit, elle brille). Mouvements réduits : elle ne bouge jamais. Muette, comme la
## porte des âmes.

const OPEN_TIME := 0.3          # elle s'ouvre en 0,3 s…
const CLOSE_TIME := 0.5         # … et se referme en 0,5 s
const STRIPS := 8               # bandes verticales du battant en perspective
const LIGHT_KEEP := 0.6         # sa lumière ne prend que 40 % de la teinte de la pièce

## La porte du décor en jeu (la dernière posée) : SoulExit la tient ouverte par `hold_open`.
static var current: ExitDoor

static var _tex_cache: Dictionary = {}

## 0 fermée … 1 grande ouverte (le battant tourne de ajar × ExitDoorData.OPEN_DEG degrés).
var ajar: float = 0.0
var _k: float = 0.0             # avancée de l'ouverture, au pas du temps (ajar en est la courbe douce)
var _clock: float = 0.0
var _hold_until: float = -1.0   # tenue ouverte jusqu'à ce moment (horloge de la porte)
var _tint := Color(0.0, 0.0, 0.0, 0.0)
var _halo: TextureRect
var _light: TextureRect
var _leaf: Control
var _frame: TextureRect
var _drawn: float = -1.0        # ouverture du battant à son dernier dessin
var _warm := RID()              # le point qui prépare le masque de l'âme qui s'en va (`_warm_mask`)…
var _warm_mat: ShaderMaterial
var _warm_n: int = 0            # … encore dessiné ce nombre d'images


func _init() -> void:
	name = "PorteSortie"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for n: String in ExitDoorData.PIECES:
		_tex(n)   # chargées à la création de la scène : la première âme qui sort ne charge rien pendant le jeu
	_halo = _piece("halo")
	_light = _piece("lumiere")
	var box := Control.new()   # le battant, rogné à l'ouverture (ouvert, il passe derrière le tableau gauche)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = ExitDoorData.CLIP.position
	box.size = ExitDoorData.CLIP.size
	box.clip_contents = true
	add_child(box)
	_leaf = Control.new()
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaf.size = box.size
	_leaf.draw.connect(_draw_leaf)
	box.add_child(_leaf)
	_frame = _piece("cadre")
	_show(0.0)
	_apply_tint()
	_warm_mask()


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	_end_warm()


## Le masque de l'âme qui s'en va (SoulExit) préparé avec la scène, comme les images : un point invisible (1 px presque
## transparent, dans le coin de l'écran) dessiné trois images avec lui, hors des nœuds (le coin peut être caché) ; le
## pilote compile son shader là, pas au premier départ d'une âme.
func _warm_mask() -> void:
	_warm_mat = SoulExit.material()
	_warm = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_warm, get_canvas())
	RenderingServer.canvas_item_set_material(_warm, _warm_mat.get_rid())
	RenderingServer.canvas_item_add_rect(_warm, Rect2(0.0, 0.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.004))
	RenderingServer.canvas_item_add_circle(_warm, Vector2(0.5, 0.5), 0.5, Color(1.0, 1.0, 1.0, 0.004))
	_warm_n = 3


func _end_warm() -> void:
	if _warm.is_valid():
		RenderingServer.free_rid(_warm)
	_warm = RID()
	_warm_mat = null
	_warm_n = 0


static func _tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		_tex_cache[name] = load(ExitDoorData.DIR + name + ".png")
	return _tex_cache[name]


## Une image de la porte, posée à sa place de l'écran.
func _piece(name: String) -> TextureRect:
	var r := TextureRect.new()
	var rect: Rect2 = ExitDoorData.PIECES[name]["rect"]
	r.texture = _tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = rect.position
	r.size = rect.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


# ---------------------------------------------------------------- ce que SoulExit demande

## Une âme arrive ou passe le seuil : la porte s'ouvre (si elle ne l'est pas) et reste ouverte au moins `sec` s. Rien en
## mouvements réduits.
static func hold_open(sec: float) -> void:
	if current != null and is_instance_valid(current) and not Access.reduced_motion:
		current._hold_until = maxf(current._hold_until, current._clock + sec)


## Vrai tant que quelqu'un la tient ouverte (tests).
func is_held() -> bool:
	return _clock < _hold_until


# ---------------------------------------------------------------- chaque image

func _process(delta: float) -> void:
	_clock += delta
	if _warm_n > 0:
		_warm_n -= 1
		if _warm_n == 0:
			_end_warm()
	if Access.reduced_motion:
		_hold_until = -1.0
		if _k > 0.0:   # (mouvements réduits choisis porte ouverte : elle est fermée, d'un coup)
			_k = 0.0
			_show(0.0)
	var want := 1.0 if _clock < _hold_until else 0.0
	if _k != want:
		_k = move_toward(_k, want, delta / (OPEN_TIME if want > _k else CLOSE_TIME))
		_show(_k * _k * (3.0 - 2.0 * _k))
	if Background.room_tint != _tint and is_visible_in_tree():
		_apply_tint()


func _show(a: float) -> void:
	ajar = a
	_light.visible = a > 0.0
	_halo.visible = a > 0.0
	_halo.modulate.a = a
	if a != _drawn:
		_leaf.queue_redraw()


## La teinte de l'heure, comme le fond du coin (RoomCorner) ; la lumière à peine.
func _apply_tint() -> void:
	_tint = Background.room_tint
	var lit := _tint.lerp(Color.WHITE, LIGHT_KEEP)
	_frame.modulate = _tint
	_leaf.modulate = _tint
	_light.modulate = lit
	_halo.modulate = Color(lit, ajar)


## Le battant, ouvert de `ajar` : fermé, son image telle quelle ; ouvert, en bandes verticales, chacune posée là où la
## caméra du décor voit cette tranche du battant tourné (comme SoulDoor) ; il s'assombrit en se détournant de la pièce.
func _draw_leaf() -> void:
	_drawn = ajar
	var tex := _tex("battant")
	var tr: Rect2 = ExitDoorData.PIECES["battant"]["rect"]
	var o := ExitDoorData.CLIP.position
	if ajar <= 0.0:
		_leaf.draw_texture_rect(tex, Rect2(tr.position - o, tr.size), false)
		return
	var th := deg_to_rad(ExitDoorData.OPEN_DEG * ajar)
	var k := ExitDoorData.F / ExitDoorData.WALL_Z
	var dk := 1.0 - 0.22 * sin(th)
	var c := Color(dk, dk, dk)
	var cols := PackedColorArray([c, c, c, c])
	# haut et bas du battant fermé, dans l'image
	var v0 := (ExitDoorData.VY - k * (ExitDoorData.LEAF_H - ExitDoorData.EYE) - tr.position.y) / tr.size.y
	var v1 := (ExitDoorData.VY + k * ExitDoorData.EYE - tr.position.y) / tr.size.y
	var p_top := Vector2.ZERO
	var p_bot := Vector2.ZERO
	var pu := 0.0
	for i in STRIPS + 1:
		var d := ExitDoorData.LEAF_W * float(i) / float(STRIPS)   # distance aux gonds (cm)
		var z := ExitDoorData.WALL_Z + d * sin(th)
		var x := ExitDoorData.VX + ExitDoorData.F * (ExitDoorData.HINGE_X + ExitDoorData.LEAF_SIDE * d * cos(th) - ExitDoorData.CAM_X) / z - o.x
		var top := Vector2(x, ExitDoorData.VY - ExitDoorData.F * (ExitDoorData.LEAF_H - ExitDoorData.EYE) / z - o.y)
		var bot := Vector2(x, ExitDoorData.VY + ExitDoorData.F * ExitDoorData.EYE / z - o.y)
		var u := (ExitDoorData.VX + k * (ExitDoorData.HINGE_X + ExitDoorData.LEAF_SIDE * d - ExitDoorData.CAM_X) - tr.position.x) / tr.size.x
		if i > 0:
			_leaf.draw_polygon(PackedVector2Array([p_top, top, bot, p_bot]), cols,
				PackedVector2Array([Vector2(pu, v0), Vector2(u, v0), Vector2(u, v1), Vector2(pu, v1)]), tex)
		p_top = top
		p_bot = bot
		pu = u
