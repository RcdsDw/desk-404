class_name ClockCat
extends Control
## Le chat noir (style V3), le seul chat du jeu : il dort sur le guichet, sous la lampe, respire et rêve en « z ».
## ([decor] 12 déc. 2026 : il dormait sur l'horloge, qui arrive maintenant en cours de partie ; le nom est resté.
## Enfant de Counter, juste après le devant du décor : la flaque de la lampe passe sur lui, l'âme et le reste devant.)
## Caressé (Counter, une fois le chat acheté), il se tasse d'aise et ronronne sans se réveiller. Quand on tape « chat »
## (Background.cat_groom), il ouvre ses yeux jaunes, fait sa toilette (la patte à la bouche, trois coups de langue) et
## se rendort en douceur.
## Tout se fait avec des images précalculées (art/decor/chat.png, et chat_yeux, chat_patte, chat_langue posées dessus,
## même cadre ; sources : chat_dort de dev/styles/v3_src/decor.py), fondues l'une dans l'autre et bougées par
## transformations, à la cadence d'affichage : quelques images par trame, jamais le reste du décor.
## Mouvements réduits : il ne respire plus, les « z » restent en place, la caresse ne le fait pas bouger ; à la place de
## la toilette, il ouvre les yeux, puis les referme.

const PET_TIME := 1.6                # réaction à la caresse (s)
const GROOM_TIME := 6.4              # toilette entière (s)
const CALM_TIME := 3.6               # mouvements réduits : yeux ouverts, puis refermés (s)
const LICK_START := 1.35             # premier coup de langue (s)
const LICKS := 3                     # coups de langue
const LICK_TIME := 1.0               # un coup de langue (s)

static var _pet_t0: float = -100.0   # instant (s) de la dernière caresse
static var _groom_t0: float = -100.0 # instant (s) du début de la toilette
static var _groom_calm: bool = false # toilette commencée en mouvements réduits

var _t: float = 0.0
var _still_acc: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280.0, 720.0)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## On l'a caressé : il ronronne sans se réveiller (rien ne bouge si les mouvements sont réduits).
static func pet() -> void:
	if not Access.reduced_motion:
		_pet_t0 = _now()


## Force de la réaction à la caresse (0 au repos) : monte puis retombe en PET_TIME secondes.
static func pet_k() -> float:
	var s := _now() - _pet_t0
	if s < 0.0 or s >= PET_TIME or Access.reduced_motion:
		return 0.0
	return sin(PI * s / PET_TIME)


## On a tapé « chat » : il ouvre les yeux et fait sa toilette (déjà en train : il continue, sans recommencer).
static func groom() -> void:
	if grooming():
		return
	_groom_t0 = _now()
	_groom_calm = Access.reduced_motion


## Vrai pendant la toilette.
static func grooming() -> bool:
	var s := _now() - _groom_t0
	return s >= 0.0 and s < (CALM_TIME if _groom_calm else GROOM_TIME)


static func _ease(u: float) -> float:
	return smoothstep(0.0, 1.0, u)


## Ce que montre la toilette `s` secondes après son début : [[image, opacité], …], à poser dans l'ordre sur le chat
## endormi. Vide hors de la toilette.
static func groom_layers(s: float, calm: bool) -> Array:
	if s < 0.0:
		return []
	if calm:
		if s >= CALM_TIME:
			return []
		if s < 0.6:
			return [["chat_yeux", _ease(s / 0.6)]]
		if s < 2.4:
			return [["chat_yeux", 1.0]]
		return [["chat_yeux", 1.0 - _ease((s - 2.4) / (CALM_TIME - 2.4))]]
	if s >= GROOM_TIME:
		return []
	if s < 0.5:                                   # il ouvre les yeux
		return [["chat_yeux", _ease(s / 0.5)]]
	if s < 1.1:                                   # il regarde
		return [["chat_yeux", 1.0]]
	if s < LICK_START:                            # la patte monte à la bouche
		return [["chat_yeux", 1.0], ["chat_patte", _ease((s - 1.1) / (LICK_START - 1.1))]]
	var lick_end := LICK_START + LICKS * LICK_TIME
	if s < lick_end:                              # les coups de langue
		return [["chat_patte", 1.0], ["chat_langue", lick_k(s)]]
	if s < lick_end + 0.25:                       # la patte redescend
		return [["chat_patte", 1.0], ["chat_yeux", _ease((s - lick_end) / 0.25)]]
	if s < 5.2:                                   # il regarde encore, content
		return [["chat_yeux", 1.0]]
	return [["chat_yeux", 1.0 - _ease((s - 5.2) / (GROOM_TIME - 5.2))]]   # il se rendort, doucement


## Coup de langue en cours à l'instant `s` de la toilette (0 la langue rentrée … 1 sur la patte).
static func lick_k(s: float) -> float:
	var u := s - LICK_START
	if u < 0.0 or u >= LICKS * LICK_TIME:
		return 0.0
	u = fposmod(u, LICK_TIME) / LICK_TIME
	if u < 0.15:
		return _ease(u / 0.15)
	if u < 0.45:
		return 1.0
	if u < 0.6:
		return 1.0 - _ease((u - 0.45) / 0.15)
	return 0.0


## Part d'éveil (0 endormi … 1 réveillé) `s` secondes après le début de la toilette : ses « z » s'effacent d'autant.
static func awake_k(s: float, calm: bool) -> float:
	var total := CALM_TIME if calm else GROOM_TIME
	if s < 0.0 or s >= total:
		return 0.0
	var rise := 0.6 if calm else 0.5
	var fall := 1.2
	return minf(_ease(s / rise), 1.0 - _ease((s - (total - fall)) / fall))


func _process(delta: float) -> void:
	_t += delta
	if Access.reduced_motion:
		# rien ne bouge : quelques redessins par seconde pour la teinte de l'heure, à chaque trame pendant ses yeux
		_still_acc += delta
		if _still_acc >= 0.25 or grooming():
			_still_acc = 0.0
			queue_redraw()
	else:
		queue_redraw()


func _draw() -> void:
	var tint := Background.room_tint
	var still := Access.reduced_motion
	var s := _now() - _groom_t0
	var layers := groom_layers(s, _groom_calm)
	var awake := awake_k(s, _groom_calm)
	# il respire, lentement, autour du point où il est couché ; caressé, il se tasse un peu d'aise et ronronne (un
	# frémissement) ; réveillé, il se redresse à peine, et chaque coup de langue le fait plonger un peu vers sa patte
	var br := 0.0 if still else sin(_t * TAU / 4.2)
	var pk := pet_k()
	var lk := 0.0 if _groom_calm else lick_k(s)
	var lift := 0.0 if _groom_calm else 0.018 * awake
	var piv := DecorData.CAT_PIVOT + Vector2(0.5 * pk * sin(_t * 70.0), 0.0)
	var sc := Vector2(1.0 + 0.006 * br + 0.025 * pk + 0.004 * lk, 1.0 + 0.022 * br - 0.05 * pk + lift - 0.014 * lk)
	var r := Background.rect_of("chat")
	var at := Rect2(r.position - piv, r.size)
	draw_set_transform(piv, 0.0, sc)
	draw_texture_rect(Background.tex("chat"), at, false, tint)
	for l: Array in layers:
		var a: float = l[1]
		if a > 0.0:
			draw_texture_rect(Background.tex(String(l[0])), at, false, Color(tint, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# ses « z » : ils montent de sa tête, en haut à droite, en grandissant (en place si les mouvements sont réduits) ;
	# réveillé, il n'en a plus
	var zs: Array = DecorData.Z_SPOTS
	for k in 3:
		var p: Vector3 = zs[k]
		var zat := Vector2(p.x, p.y)
		var zsc := p.z
		var a := 0.9
		if not still:
			var u := fposmod(_t / 6.0 + k / 3.0, 1.0)
			var p0: Vector3 = zs[0]
			var p2: Vector3 = zs[2]
			zat = Vector2(lerpf(p0.x, p2.x + 4.0, u), lerpf(p0.y, p2.y - 6.0, u))
			zsc = lerpf(p0.z, 1.05, u)
			a = 0.9 * sin(PI * u)
		a *= 1.0 - awake
		if a > 0.005:
			Background.put_at(self, "z", zat, Color(tint, a), zsc)
