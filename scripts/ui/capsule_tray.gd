class_name CapsuleTray
extends Control
## Les capsules de remerciement (étage Tubes) au guichet (11 déc. 2026) : elles tombent du tube pneumatique dans un panier
## posé au bout du plateau. Game décide quand une capsule tombe, ce qu'elle vaut et le mot de merci qu'elle apporte
## (ThanksData) ; le panier les garde, un clic sur lui ouvre celle du dessus et déplie son mot sur un petit bleu le temps
## de le lire. Enfant de Counter, posé en (0, 0) : ses coordonnées sont celles de l'écran.
##
## Le panier est peint en deux images (dev/styles/v3_src/panier.py) : son fond (l'intérieur, l'arrière du bord) et son
## devant (la paroi, l'avant du bord) ; les capsules se posent entre les deux, la paroi cache leur bas. Une capsule ne
## repart plus : jusqu'à trois s'entassent dedans (POSES). Celle qui arrive sort de la bouche du tube
## (FloorMarksData.MOUTH), tombe tout droit dans le panier, bascule à sa place, et le panier tressaille. Un petit « ! »
## rouge attend au-dessus du bord tant qu'il en reste une. Mouvements réduits : ni chute, ni tressaillement, ni battement
## du « ! » ; elle paraît à sa place. La nuit, le panier et ses capsules bleuissent avec la pièce ; le « ! » et le petit
## bleu restent lisibles (jamais teintés).

const TEX := "res://art/capsule/capsule.png"
const PIVOT := Vector2(42.0, 22.5)      # milieu de la capsule dans son image, en pixels du jeu (capsule.py : CX, CY)
const CAP_HALF := Vector2(28.0, 12.5)   # demi-longueur et demi-épaisseur de son dessin (57 × 25)
const CAP_CORNER := 5.0                 # rayon des coins de ce rectangle : sa boîte tournée couvre tout le dessin

## Deux paniers proposés (réglage statique, à trancher) : le panier d'osier, la corbeille de bureau en fil. Même forme,
## même cadre, mêmes places.
const STYLES := ["osier", "fil"]
static var style: String = "osier"
const FRAME := Vector2(72.0, 68.0)        # cadre de ses deux images, en pixels du jeu (panier.py : W, H)
const FRAME_BASE := Vector2(34.0, 50.0)   # le milieu de son pied dans ce cadre (panier.py : BX, BY)
## Le milieu de son pied à l'écran : au bout du plateau, à droite de la tasse, sous la bouche du tube ; son pied reste en
## deçà du bord avant (y 431) et du bout en biais du plateau.
const BASE := Vector2(819.0, 424.0)
const BODY := Rect2(792.0, 384.0, 54.0, 46.0)   # ses pixels pleins à l'écran (les deux styles) : là où il se clique
## Les trois places (milieu de la capsule depuis le pied, et son angle en degrés) : la première presque debout, la
## deuxième penchée à gauche, la troisième par-dessus, entre les deux. Le bas de chacune est caché par la paroi, aucune
## ne la traverse ; leurs têtes laissent libres la tasse et le coin droit du bord (le « ! »).
const POSES := [Vector3(4.0, -30.0, -87.0), Vector3(-3.5, -29.0, -122.0), Vector3(0.0, -37.0, -104.0)]
## Ce que couvrent le panier, ses trois capsules et le « ! » (à ses deux places) : Counter.CAPSULE_REST et CAPSULE_ZONE,
## x 791,5..849, y 330..430,5.
const AREA_CENTER := Vector2(820.25, 380.25)
const AREA_SIZE := Vector2(57.5, 100.5)

const V0 := 160.0      # elle sort du tube à 160 px/s puis tombe (la pesanteur est réglée pour arriver en T_LAND)
const T_LAND := 0.5    # la chute, de la bouche au panier : le « plop » du son pneu
const TIP := 0.22      # elle bascule de debout à sa place
const SQUASH := Vector2(1.05, 0.93)   # le panier tressaille sous le choc, écrasé sur son pied
const SQUASH_T := 0.2

## Le « ! » : deux places proposées (réglage statique, à trancher), le bas de son point depuis le pied du panier : au coin
## droit du bord, ou au-dessus du tas.
const BANG_SPOTS := {"coin": Vector2(24.0, -38.0), "dessus": Vector2(-4.0, -68.0)}
static var bang_spot: String = "coin"
const BANG_TILT := -0.1                             # penché comme écrit à la main
const BANG_BOX := Rect2(-5.2, -25.2, 10.4, 27.4)    # son dessin, liseré compris, autour du bas de son point
const BEAT_EVERY := 4.0                             # il bat toutes les 4 s (le premier battement dès qu'il paraît)
const BEAT_T := 0.45
const BEAT_GROW := 0.25

## Le petit bleu : le mot de merci, déplié à gauche du panier, au-dessus du plateau (sur les classeurs).
const SLIP_W := 256.0
const SLIP_RIGHT := 790.0            # bord droit : à gauche du panier (x 792), qu'il ne cache jamais
const SLIP_BOTTOM := 386.0           # bas : au-dessus du plateau, la tasse visible
const SLIP_LOW := 447.0              # au plus bas, quand il évite la bulle de l'âme : le bas du bord avant du plateau
const SLIP_PAD := 13.0
const GAIN_BASE := 24.0              # ligne de base de l'en-tête (le gain, et « 17 sur 40 » pour un mot nouveau)
const GAIN_FS := 17
const NOTE_FS := 19
const WORD_FS := 21                  # le mot, à la main (Caveat)
const WORD_LH := 21.0
const FROM_FS := 16                  # la signature (Patrick Hand), réduite si besoin jusqu'à 12
const READ_BASE := 2.4               # il reste READ_BASE s + READ_PER_CHAR s par caractère du mot, puis s'efface
const READ_PER_CHAR := 0.05

## Rectangle de la bulle de l'âme (Rect2() quand elle est cachée), fourni par Counter : le petit bleu l'évite.
var bubble_area: Callable = Callable()
var _list: Array[_Cap] = []    # les capsules du panier, de la première arrivée à celle du dessus (son rang = sa place)
var _room: Control             # le panier et ses capsules : teintés par l'heure, comme le décor
var _basket: Control           # le panier entier (fond, capsules, devant) : il tressaille autour de son pied
var _back: TextureRect
var _caps: Control             # les capsules, découpées sous la bouche du tube (celle qui arrive en sort)
var _front: TextureRect
var _bang: _Bang               # le « ! », hors de la teinte de l'heure
var _zone: _Zone               # la zone de clic : le panier, ses capsules et son « ! »
var _tex: Texture2D
var _tint_seen := Color(0.0, 0.0, 0.0, 0.0)
var _hc_seen := false
var _beat := 0.0               # temps depuis le début du dernier battement du « ! »
var _squash_tw: Tween
var _slip: _Slip


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX):
		_tex = load(TEX) as Texture2D
	_room = _layer(self)
	_basket = _layer(_room)
	_basket.pivot_offset = BASE   # il s'écrase sur son pied
	_back = _image(basket_tex("fond"))
	_basket.add_child(_back)
	_caps = _layer(_basket)
	_caps.clip_contents = true
	# [etages] prototype : la capsule sort de la bouche du tube pneumatique peint au plafond (sans lui, du haut de l'écran)
	var top := FloorMarksData.MOUTH.y + 1.0 if Background.decor_progress else 0.0
	# [etages] fin
	_caps.position = Vector2(0.0, top)
	_caps.size = Vector2(880.0, 720.0 - top)
	_front = _image(basket_tex("devant"))
	_basket.add_child(_front)
	_bang = _Bang.new()
	_bang.position = bang_anchor()
	_bang.visible = false
	add_child(_bang)
	_zone = _Zone.new()
	_zone.pressed.connect(_open_top)
	add_child(_zone)
	Game.capsule_dropped.connect(_on_dropped)
	_sync()   # les capsules déjà là (partie chargée) : à leur place, sans chute


func _layer(parent: Control) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## Une image du panier (fond ou devant : même cadre, au double de la taille du jeu), posée à sa place.
func _image(path: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = BASE - FRAME_BASE
	r.size = FRAME
	return r


func _process(delta: float) -> void:
	var tint := Background.room_tint
	if not tint.is_equal_approx(_tint_seen):
		_tint_seen = tint
		_room.modulate = tint
	if count() != clampi(Game.capsules_waiting, 0, POSES.size()):
		_sync()
	if Access.high_contrast != _hc_seen:
		_hc_seen = Access.high_contrast
		_bang.queue_redraw()
	_beat_tick(delta)
	# le petit bleu suit la bulle de l'âme quand elle bouge (une note de service arrive et la pousse vers le bas)
	var s := slip() as _Slip
	if s != null:
		var bubble: Rect2 = bubble_area.call() if bubble_area.is_valid() else Rect2()
		var y := slip_rect(s.size.y, bubble).position.y
		s.rest.y = y if Access.reduced_motion else move_toward(s.rest.y, y, delta * 600.0)


# --- Ce qu'on en sait de dehors (Counter, essais) ---------------------------------

## Le chemin d'une image du panier : `part` « fond » ou « devant », du style `st` (le réglage, par défaut ; l'osier si
## le style est inconnu).
static func basket_tex(part: String, st: String = "") -> String:
	var s := style if st == "" else st
	if not STYLES.has(s):
		s = "osier"
	return "res://art/capsule/panier_%s_%s.png" % [s, part]


## Le milieu de la capsule à la place `k` du panier, à l'écran.
static func pose_center(k: int) -> Vector2:
	var p: Vector3 = POSES[k]
	return BASE + Vector2(p.x, p.y)


## L'angle de la capsule à la place `k` (radians).
static func pose_angle(k: int) -> float:
	return deg_to_rad((POSES[k] as Vector3).z)


## Le rectangle que couvre la capsule à la place `k` (son dessin tourné : un rectangle aux coins arrondis), à l'écran.
static func pose_box(k: int) -> Rect2:
	var c := absf(cos(pose_angle(k)))
	var s := absf(sin(pose_angle(k)))
	var inner := CAP_HALF - Vector2.ONE * CAP_CORNER
	var h := Vector2(c * inner.x + s * inner.y, s * inner.x + c * inner.y) + Vector2.ONE * CAP_CORNER
	return Rect2(pose_center(k) - h, h * 2.0)


## Le bas du point du « ! », à l'écran (selon le réglage bang_spot).
static func bang_anchor() -> Vector2:
	return BASE + (BANG_SPOTS.get(bang_spot, BANG_SPOTS["coin"]) as Vector2)


## Le rectangle du « ! » au repos (liseré compris), à l'écran.
static func bang_rect() -> Rect2:
	var t := Transform2D(BANG_TILT, bang_anchor())
	var b := BANG_BOX
	var r := Rect2(t * b.position, Vector2.ZERO)
	for p: Vector2 in [b.position + Vector2(b.size.x, 0.0), b.end, b.position + Vector2(0.0, b.size.y)]:
		r = r.expand(t * p)
	return r


## Le rouge du « ! » : celui des mots en rouge des récits (le rouge d'alerte en contraste élevé).
static func bang_color() -> Color:
	return Access.alert_col if Access.high_contrast else Sketch.STAMP.darkened(0.18)


## La zone de clic quand `n` capsules sont arrivées dans le panier : le panier, ces capsules et le « ! ».
static func zone_rect(n: int) -> Rect2:
	var r := BODY
	for k in mini(n, POSES.size()):
		r = r.merge(pose_box(k))
	return r.merge(bang_rect()) if n > 0 else r


## Ce que couvrent le panier plein et son « ! », à l'écran.
static func footprint() -> Rect2:
	return zone_rect(POSES.size())


## Capsules dans le panier, celle qui tombe comprise (celles qui s'effacent après ouverture ne comptent plus).
func count() -> int:
	return _list.size()


## La capsule de la place `k` (null si elle est libre).
func capsule_at(k: int) -> Control:
	return _list[k] if k >= 0 and k < _list.size() else null


## La capsule `c` tombe-t-elle encore (pas encore dans le panier) ?
func is_falling(c: Control) -> bool:
	return c is _Cap and (c as _Cap).falling


## Le milieu de la capsule `c`, à l'écran (le panier qui tressaille compris).
func center_of(c: Control) -> Vector2:
	return (get_global_transform().affine_inverse() * c.get_global_transform()) * PIVOT


func bang_shown() -> bool:
	return _bang.visible


func zone() -> Control:
	return _zone


func zone_active() -> bool:
	return _zone.mouse_filter == Control.MOUSE_FILTER_STOP


## Le petit bleu affiché (null s'il n'y en a pas, ou s'il s'efface).
func slip() -> Control:
	return _slip if _slip != null and is_instance_valid(_slip) and not _slip.gone else null


# --- Les capsules dans le panier -------------------------------------------------

func _on_dropped() -> void:
	Audio.sfx("pneu")   # « pshhh… plop » : le plop tombe avec elle dans le panier (T_LAND)
	_drop(not Access.reduced_motion)


## Une capsule arrive dans le panier, sur les autres : elle sort de la bouche du tube, debout, tombe tout droit jusqu'à
## la hauteur de sa place, puis bascule à sa place (`fall`) ; sinon elle y paraît directement.
func _drop(fall: bool) -> void:
	if _list.size() >= POSES.size():
		_sync()   # panier plein (Game n'en fait jamais tomber une quatrième)
		return
	var c := _new_capsule()
	var k := _list.size() - 1
	if not fall:
		_put(c, pose_center(k), pose_angle(k))
		_update()
		return
	c.falling = true
	var from := Vector2(FloorMarksData.MOUTH.x, _caps.position.y - CAP_HALF.x - 2.0)   # encore dans le tube
	var land := Vector2(from.x, pose_center(k).y)
	var g := 2.0 * (land.y - from.y - V0 * T_LAND) / (T_LAND * T_LAND)
	_put(c, from, -PI * 0.5)
	c.tw = c.create_tween()
	c.tw.tween_method(func(t: float) -> void: _put(c, Vector2(from.x, from.y + V0 * t + 0.5 * g * t * t), -PI * 0.5),
			0.0, T_LAND, T_LAND)
	c.tw.tween_callback(_landed.bind(c))
	c.tw.tween_method(_tip.bind(c, land), 0.0, 1.0, TIP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Elle est dans le panier : il tressaille, le « ! » paraît.
func _landed(c: _Cap) -> void:
	c.falling = false
	if not Access.reduced_motion:
		if _squash_tw:
			_squash_tw.kill()
		_basket.scale = Vector2.ONE
		_squash_tw = _basket.create_tween()
		_squash_tw.tween_property(_basket, "scale", SQUASH, SQUASH_T * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_squash_tw.tween_property(_basket, "scale", Vector2.ONE, SQUASH_T * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update()


## La bascule (`u` de 0 à 1, un peu au-delà en rebondissant) : de debout à son point d'arrivée (`land`) jusqu'à sa place
## (son rang du moment : celle du dessous a pu être ouverte entre-temps).
func _tip(u: float, c: _Cap, land: Vector2) -> void:
	var k := _list.find(c)
	if k >= 0:
		_put(c, land.lerp(pose_center(k), u), lerpf(-PI * 0.5, pose_angle(k), u))


## Rattrape Game.capsules_waiting sans animation : partie chargée, ou capsule ouverte ailleurs (essais, bot d'économie).
func _sync() -> void:
	var want := clampi(Game.capsules_waiting, 0, POSES.size())
	while _list.size() > want:   # en trop : celles du dessus
		_remove(_list.pop_back() as _Cap, 0.0)
	while _list.size() < want:   # en manque : posées à leur place
		var c := _new_capsule()
		var k := _list.size() - 1
		_put(c, pose_center(k), pose_angle(k))
	_update()


func _new_capsule() -> _Cap:
	var c := _Cap.new()
	c.texture = _tex
	c.size = _tex.get_size() / DecorData.TEX_SCALE if _tex != null else Vector2(84.0, 51.0)
	_caps.add_child(c)
	_list.append(c)
	return c


## Pose la capsule `c`, son milieu en `center` (à l'écran), tournée de `angle`.
func _put(c: _Cap, center: Vector2, angle: float) -> void:
	c.position = center - PIVOT - _caps.position
	c.rotation = angle


## Les capsules arrivées dans le panier (celle qui tombe n'y est pas encore).
func _landed_count() -> int:
	var n := 0
	for c: _Cap in _list:
		if not c.falling:
			n += 1
	return n


## Le « ! » et la zone de clic suivent ce qu'il y a dans le panier (les capsules arrivées : pas celle qui tombe).
func _update() -> void:
	var n := _landed_count()
	if (n > 0) != _bang.visible:
		_bang.visible = n > 0
		_beat = 0.0   # il paraît en battant
		_bang.queue_redraw()
	_zone.mouse_filter = Control.MOUSE_FILTER_STOP if n > 0 else Control.MOUSE_FILTER_IGNORE
	var r := zone_rect(n)
	_zone.position = r.position
	_zone.size = r.size


## Le « ! » bat toutes les BEAT_EVERY s, en grandissant vers le haut ; immobile en mouvements réduits.
func _beat_tick(delta: float) -> void:
	var k := 1.0
	if _bang.visible and not Access.reduced_motion:
		_beat = fmod(_beat + delta, BEAT_EVERY)
		if _beat < BEAT_T:
			k += BEAT_GROW * sin(PI * _beat / BEAT_T)
	if not is_equal_approx(_bang.scale.x, k):
		_bang.scale = Vector2(k, k)


func _remove(c: _Cap, secs: float) -> void:
	if c.tw:
		c.tw.kill()
	if Access.reduced_motion or secs <= 0.0:
		c.queue_free()
		return
	c.tw = c.create_tween()
	c.tw.tween_property(c, "position:y", c.position.y - 14.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	c.tw.parallel().tween_property(c, "modulate:a", 0.0, secs)
	c.tw.tween_callback(c.queue_free)


## Un clic sur le panier : la capsule du dessus s'ouvre (celle qui tombe n'est pas encore arrivée).
func _open_top() -> void:
	var c: _Cap = null
	for i in range(_list.size() - 1, -1, -1):
		if not _list[i].falling:
			c = _list[i]
			break
	if c == null:
		return
	var got := Game.open_capsule()
	if got.is_empty():
		return
	Audio.sfx("paper")
	var from := center_of(c)
	_list.erase(c)
	_remove(c, 0.18)
	_update()
	_show_slip(got, from)


# --- Le petit bleu ---------------------------------------------------------------

## Déplie le mot de merci de la capsule ouverte (`got` : Game.open_capsule) : il sort de la capsule (`from`) et se pose
## à gauche du panier, avec le gain en en-tête. Le précédent s'efface.
func _show_slip(got: Dictionary, from: Vector2) -> void:
	var word := ThanksData.word(int(got.get("word", -1)))
	if word.is_empty():
		return
	if _slip != null and is_instance_valid(_slip):
		_slip.dismiss(0.12)
	var gain := "{ee} +%s" % (got["ee"] as BigNum).format()
	var dust: BigNum = got["pn"]
	if not dust.is_zero():
		gain += "   {pn} +%s" % dust.format()
	var note := "%d sur %d" % [Game.thanks_words.size(), ThanksData.count()] if bool(got.get("new", false)) else ""
	_slip = _Slip.new()
	_slip.setup(word, gain, note)
	_slip.clicked.connect(_on_slip_clicked)
	add_child(_slip)   # après les capsules, hors de la teinte de l'heure : il se lit comme la bulle
	var bubble: Rect2 = bubble_area.call() if bubble_area.is_valid() else Rect2()
	_slip.appear(slip_rect(_slip.size.y, bubble).position, from)


## Un clic sur le petit bleu le range (il n'est jamais sur le panier : la capsule suivante s'ouvre pendant qu'on lit).
func _on_slip_clicked(_at: Vector2) -> void:
	var s := slip() as _Slip
	if s != null:
		s.dismiss(0.2)


## Hauteur du petit bleu pour un mot de `n` lignes.
static func slip_height(n: int) -> float:
	return GAIN_BASE + 26.0 + (maxi(n, 1) - 1) * WORD_LH + 23.0 + 11.0


## Où se pose le petit bleu de hauteur `h` : à gauche du panier, au-dessus du plateau. Si la bulle de l'âme (`bubble`)
## descend jusque-là, il se pose sous elle, sans descendre sous le bord avant du plateau.
static func slip_rect(h: float, bubble: Rect2) -> Rect2:
	var r := Rect2(SLIP_RIGHT - SLIP_W, SLIP_BOTTOM - h, SLIP_W, h)
	if bubble.size != Vector2.ZERO and bubble.grow(4.0).intersects(r):
		r.position.y = minf(bubble.end.y + 6.0, SLIP_LOW - h)
	return r


## Les lignes du mot `text` sur le petit bleu.
static func word_lines(text: String) -> PackedStringArray:
	return Typewriter.wrap(Ui.hand, text, WORD_FS, SLIP_W - 2.0 * SLIP_PAD)


## L'en-tête du petit bleu tient sur sa ligne : le gain à gauche, le compte du carnet (« 17 sur 40 ») à droite.
static func head_fits(gain: String, note: String) -> bool:
	var w := CurrencyIcons.width(gain, GAIN_FS)
	if note != "":
		w += Ui.hand.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FS).x + 12.0
	return w <= SLIP_W - 2.0 * SLIP_PAD


## Le bleu pâle des pneumatiques : le petit bleu au guichet, et ceux collés au carnet du Registre.
static func slip_paper() -> Color:
	return Sketch.DUST_BLUE.lightened(0.78).lerp(Sketch.CREAM, 0.25)


## Une capsule du panier : son image, tournée autour de son milieu (PIVOT).
class _Cap extends TextureRect:
	var falling: bool = false   # elle tombe du tube, pas encore dans le panier
	var tw: Tween

	func _init() -> void:
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_SCALE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		pivot_offset = CapsuleTray.PIVOT


## La zone de clic du panier (CapsuleTray.zone_rect) : active tant qu'il contient une capsule.
class _Zone extends Control:
	signal pressed

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit()


## Le « ! » : une barre effilée et un point, du rouge des mots en rouge des récits, cerné d'un liseré crème (pas de
## plaque). Son origine est le bas du point : il bat en grandissant vers le haut.
class _Bang extends Control:
	const TOP := Vector2(0.0, -20.0)   # le haut de la barre (arrondi)
	const BOT := Vector2(0.0, -8.0)    # son bas, effilé
	const R_TOP := 3.0
	const R_BOT := 1.7
	const DOT := Vector2(0.0, -2.7)
	const R_DOT := 2.7
	const HALO := 2.2                  # le liseré crème

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation = CapsuleTray.BANG_TILT

	func _draw() -> void:
		_mark(HALO, Access.paper(Sketch.CREAM))
		_mark(0.0, CapsuleTray.bang_color())

	func _mark(g: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(TOP + Vector2.from_angle(PI + PI * i / 8.0) * (R_TOP + g))
		for i in 9:
			pts.append(BOT + Vector2.from_angle(PI * i / 8.0) * (R_BOT + g))
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, col, 1.0, true)   # bords adoucis
		draw_circle(DOT, R_DOT + g, col, true, -1.0, true)


## Le petit bleu d'une capsule ouverte : papier bleu pâle, le gain en en-tête (et « 17 sur 40 » si le mot est nouveau au
## carnet), le mot écrit à la main, la signature à droite. Un clic le range tout de suite (CapsuleTray._on_slip_clicked).
class _Slip extends Control:
	signal clicked(at: Vector2)   # où, en coordonnées du plateau
	var word: Dictionary = {}
	var gain: String = ""
	var note: String = ""
	var lines: PackedStringArray = PackedStringArray()
	var from_text: String = ""
	var from_fs: int = CapsuleTray.FROM_FS
	var gone: bool = false
	var rest := Vector2.ZERO   # sa place (coin haut gauche) : CapsuleTray la descend si la bulle de l'âme descend
	var _from := Vector2.ZERO  # décalage du départ (la capsule ouverte), effacé à mesure qu'il sort (_k : 0 → 1)
	var _k: float = 1.0
	var _tw: Tween

	func setup(w: Dictionary, g: String, n: String) -> void:
		word = w
		gain = g
		note = n
		lines = CapsuleTray.word_lines(String(w["text"]))
		from_text = "— %s" % w["from"]
		var inner := CapsuleTray.SLIP_W - 2.0 * CapsuleTray.SLIP_PAD
		from_fs = Sketch.fit_size(Ui.body, from_text, CapsuleTray.FROM_FS, inner, 12)
		if not CapsuleTray.head_fits(gain, note):
			note = ""   # gain énorme (Poussière comprise) : le compte du carnet cède la place
		size = Vector2(CapsuleTray.SLIP_W, CapsuleTray.slip_height(lines.size()))
		pivot_offset = Vector2(size.x * 0.5, size.y)   # il sort de la capsule par le bas
		mouse_filter = Control.MOUSE_FILTER_STOP

	## Se pose en `at` (coin haut gauche) en sortant de `from`, reste le temps de lire, puis s'efface.
	func appear(at: Vector2, from: Vector2) -> void:
		var hold := CapsuleTray.READ_BASE + CapsuleTray.READ_PER_CHAR * String(word["text"]).length()
		rest = at
		position = at
		_tw = create_tween()
		if not Access.reduced_motion:
			_from = from - pivot_offset - at   # le bas du papier part du milieu de la capsule
			_k = 0.0
			scale = Vector2(0.3, 0.3)
			modulate.a = 0.0
			_tw.tween_property(self, "_k", 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.parallel().tween_property(self, "modulate:a", 1.0, 0.12)
		_tw.tween_interval(hold)
		_tw.tween_callback(dismiss.bind(0.35))

	func _process(_delta: float) -> void:
		position = rest + _from * (1.0 - _k)

	func dismiss(secs: float) -> void:
		if gone:
			return
		gone = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _tw:
			_tw.kill()
		if Access.reduced_motion or secs <= 0.0:
			queue_free()
			return
		_tw = create_tween()
		_tw.tween_property(self, "modulate:a", 0.0, secs)
		_tw.tween_callback(queue_free)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			clicked.emit(get_transform() * (event as InputEventMouseButton).position)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var pad := CapsuleTray.SLIP_PAD
		var inner := size.x - 2.0 * pad
		Sketch.rrect(self, Rect2(r.position + Vector2(3.0, 4.0), r.size), 6.0, Color(Sketch.SHADOW, 0.16), Sketch.CLEAR, 0.0, 70.0, false)
		Sketch.rrect(self, r, 6.0, Access.paper(CapsuleTray.slip_paper()), Sketch.INK, Access.line_w(2.0), 71.0)
		var gb := CapsuleTray.GAIN_BASE
		CurrencyIcons.text(self, gain, Vector2(pad, gb), CapsuleTray.GAIN_FS, Access.ink_col)
		if note != "":
			draw_string(Ui.hand, Vector2(pad, gb), note, HORIZONTAL_ALIGNMENT_RIGHT, inner, CapsuleTray.NOTE_FS, Access.soft_col)
		Sketch.line(self, Vector2(pad, gb + 8.0), Vector2(size.x - pad, gb + 8.0), Color(Sketch.DUST_BLUE, 0.5), 1.2)
		var y := gb + 26.0
		for ln: String in lines:
			draw_string(Ui.hand, Vector2(pad, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, CapsuleTray.WORD_FS, Access.ink_col)
			y += CapsuleTray.WORD_LH
		Sketch.text(self, from_text, Vector2(pad, y + 2.0), from_fs, Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, inner)
