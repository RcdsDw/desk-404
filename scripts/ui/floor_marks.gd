class_name FloorMarks
extends Control
## PROTOTYPE (10 déc. 2026 ; allumé par défaut depuis le 11 déc. : `Background.decor_progress`). Elles repartent de zéro
## à la réincarnation (les paliers suivent les niveaux des étages). Les marques des étages dans la pièce du
## guichet : chaque étage acheté pose la sienne (aimant du Tri sur la façade, pot de colle de l'Atelier, tubes au plafond,
## étagère des Archives, mobile des Rêves, lettres des Amours, portrait du Directeur) et elle grandit trois fois, à des
## niveaux réglés par étage (`"tiers"` de `FloorMarksData.MARKS`). Images de `res://art/decor/etages/` (source :
## dev/styles/v3_src/marques_etages.py), posées comme des nœuds : rien n'est redessiné, on change une texture quand un
## palier est franchi.
## Deux plans : « fond » (au mur, derrière l'âme : enfant de Background) et « devant » (sur le guichet : enfant de Counter).
## Un troisième, « coin » (11 déc. 2026) : le coin de la pièce que découvre le registre replié (enfant de RoomCorner),
## une déco par étage (table `FloorMarksData.CORNER`). Une déco gagnée coin caché (`Background.corner_shown` faux : on
## achète registre ouvert) attend qu'il se découvre pour que son stagiaire vienne la poser (`RoomCorner.wait_for_view` ;
## faux : elle apparaît d'un coup). La suite des tubes dans le coin (`LINKED`) n'a pas de poseur : elle paraît avec la
## marque des Tubes de la pièce, posée par la même équipe. [decor] Le chapeau du Directeur, le bouquet et le coussin lune
## attendent la pièce du décor où ils se posent, le portemanteau ou le paillasson (DecorPiecesData.SUPPORTS).
## Ce qui bouge, lentement et loin du jeu : le mobile se balance (6 s), une capsule traverse le second tube (5 s, de
## temps en temps). Mouvements réduits : rien ne bouge. La nuit : la pièce teinte les marques, la colle et la lune luisent.
##
## POINT D'ACCROCHE (pour qui pose les marques : les stagiaires squelettes). Quand un ACHAT fait gagner un palier à une
## marque, FloorMarks appelle `placer` avec le nom de la marque, l'étage, le palier atteint et la place du nouveau dessin
## à l'écran. Le nouveau dessin n'apparaît que lorsque le poseur appelle `FloorMarks.placed(nom)`. Sans poseur branché,
## ou en mouvements réduits, la marque apparaît tout de suite (voir `placer`, `placed`, `rect_of`).

const SWAY_PERIOD := 6.0
const SWAY_DEG := 1.6
const CAPSULE_TIME := 5.0
const POP_TIME := 0.45
## La note de service (MemoSlip) s'écarte d'une marque qui arrive (`note_x`) : une marque « arrive » tant qu'on la
## pose, puis encore FRESH_TIME s ; la note garde NOTE_GAP px d'écart et reste entre NOTE_MIN_X (à droite de l'horloge
## et du chat) et NOTE_MAX_X (le bord de la pièce).
const FRESH_TIME := 3.0
const NOTE_GAP := 6.0
const NOTE_MIN_X := 326.0
const NOTE_MAX_X := 878.0
## Les décos du coin qui prolongent une marque de la pièce (déco -> marque) : elles paraissent avec elle, au même palier
## au plus, sans poseur à elles (la suite des tubes de verre, qui arrive de la gauche à x 880).
const LINKED := {"coin_tubes": "tubes"}

## Qui pose les marques. Un Callable `func(mark: String, floor_index: int, tier: int, rect: Rect2) -> void` :
##   mark         le nom de la marque (une clé de FloorMarksData.MARKS : « tri », « atelier », « tubes »…) ;
##   floor_index  l'indice de l'étage dans Game.levels ;
##   tier         le palier atteint (1 = la marque apparaît, puis 2, 3…) ;
##   rect         la place et la taille du NOUVEAU dessin à l'écran (pixels du jeu, repère global).
## Appelé une fois par achat qui franchit un palier (jamais en mouvements réduits, jamais au chargement). L'ancien
## dessin reste en place tant que le poseur n'a pas appelé `placed(mark)`. Callable invalide : personne ne pose, la
## marque apparaît tout de suite avec son petit sursaut.
static var placer: Callable = Callable()
## Garde-fou : si le poseur ne dit jamais « posée », la marque apparaît d'elle-même au bout de ce délai (s).
static var place_timeout: float = 10.0
static var _tex: Dictionary = {}
static var _all: Array[FloorMarks] = []   # les plans vivants (pour `placed` et `rect_of`)

var plane: String = "fond"
var _nodes: Dictionary = {}     # nom -> TextureRect
var _tiers: Dictionary = {}     # nom -> palier de l'étage (ce que le jeu dit)
var _shown: Dictionary = {}     # nom -> palier affiché (en retard sur _tiers tant que la marque n'est pas posée)
var _pending: Dictionary = {}   # nom -> secondes restantes avant que la marque n'apparaisse d'elle-même
var _pops: Dictionary = {}      # nom -> Tween du sursaut en cours
var _fresh: Dictionary = {}     # nom -> secondes pendant lesquelles la marque « arrive » encore (la note s'en écarte)
var _glows: Dictionary = {}     # nom -> TextureRect (lueur de nuit)
var _cap: TextureRect           # la capsule qui passe dans le second tube
var _cap_front: TextureRect     # bagues et reflet du second tube, devant la capsule
var _t: float = 0.0
var _acc: float = 1.0
var _cap_t: float = -6.0        # horloge de la capsule (s) ; elle part à 0, repart à chaque période


func _init(p: String = "fond") -> void:
	plane = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# la capsule arrive de derrière la colonne de droite ; le coin va jusqu'au bord de l'écran (RoomCorner le rogne à 880)
	size = Vector2(1280.0 if p == "coin" else 880.0, 720.0)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Le palier (0 : pas de marque, puis 1 à FloorMarksData.TIER_COUNT) de la marque `mark` quand son étage est au niveau
## `level`. Les paliers sont réglés par étage (`"tiers"` de FloorMarksData.MARKS).
static func tier_of(mark: String, level: int) -> int:
	var t := 0
	for v: int in entry(mark)["tiers"]:
		if level >= v:
			t += 1
	return t


## La fiche d'une marque : celles de la pièce du guichet (`FloorMarksData.MARKS`) et celles du coin que découvre le
## registre replié (`FloorMarksData.CORNER`, plan « coin »). {} si elle n'existe pas.
static func entry(mark: String) -> Dictionary:
	if FloorMarksData.MARKS.has(mark):
		return FloorMarksData.MARKS[mark]
	return FloorMarksData.CORNER.get(mark, {})


static func tex(file: String) -> Texture2D:
	if not _tex.has(file):
		_tex[file] = load(FloorMarksData.DIR + file + ".png")
	return _tex[file]


## Le poseur a fini : le dessin du palier courant de la marque `mark` apparaît maintenant. `pop` : avec son petit
## sursaut (0,45 s) ; faux : posé net, le poseur fait sa propre fin. Sans effet si rien n'attend pour cette marque.
static func placed(mark: String, pop: bool = true) -> void:
	for fm: FloorMarks in _all:
		if fm._pending.has(mark):
			fm._reveal(mark, pop)


## Le poseur a bien pris la marque `mark` mais la fait attendre (une autre équipe travaille, un mini-jeu est en cours) :
## son garde-fou repart de `place_timeout`. Sans effet si rien n'attend pour cette marque.
static func hold(mark: String) -> void:
	for fm: FloorMarks in _all:
		if fm._pending.has(mark):
			fm._pending[mark] = place_timeout


## Vrai tant que le nouveau dessin de la marque `mark` attend son poseur (faux après « posée », le garde-fou, une
## réincarnation ou un chargement).
static func waiting(mark: String) -> bool:
	for fm: FloorMarks in _all:
		if fm._pending.has(mark):
			return true
	return false


## Le palier affiché en ce moment de la marque `mark` (0 : pas de dessin), -1 si aucun plan ne la porte.
static func shown_tier(mark: String) -> int:
	for fm: FloorMarks in _all:
		if fm._shown.has(mark):
			return int(fm._shown[mark])
	return -1


## La place et la taille à l'écran (pixels du jeu, repère global) du dessin de la marque `mark` au palier `tier`
## (1 à FloorMarksData.TIER_COUNT). Rect2 vide si la marque ou le palier n'existe pas.
static func rect_of(mark: String, tier: int) -> Rect2:
	var e := entry(mark)
	if e.is_empty():
		return Rect2()
	var rects: Array = e["rects"]
	if tier < 1 or tier > rects.size():
		return Rect2()
	var r: Rect2 = rects[tier - 1]
	for fm: FloorMarks in _all:
		if fm._nodes.has(mark):
			return fm.get_global_transform() * r
	return r


## Où poser la note de service pour qu'elle ne cache pas une marque qui arrive. `x` : sa place habituelle, `w` : sa
## largeur, `bottom` : son bord bas. Rend `x` si rien n'arrive dessous ; sinon la place la plus proche, à gauche ou à
## droite, qui dégage la marque ; `x` si aucune ne convient.
static func note_x(x: float, w: float, bottom: float) -> float:
	var busy: Array[Rect2] = []
	for fm: FloorMarks in _all:
		for name: String in fm._fresh:
			var t: int = fm._tiers[name]
			if t > 0:
				var r: Rect2 = fm.get_global_transform() * ((entry(name)["rects"] as Array)[t - 1] as Rect2)
				if r.position.y < bottom:
					busy.append(r.grow_individual(NOTE_GAP, 0.0, NOTE_GAP, 0.0))
	for r: Rect2 in DecorPieces.fresh_rects():   # [decor] une pièce du décor qui arrive, elle aussi
		if r.position.y < bottom and r.position.x < NOTE_MAX_X:
			busy.append(r.grow_individual(NOTE_GAP, 0.0, NOTE_GAP, 0.0))
	var left := x
	var right := x
	for r: Rect2 in busy:
		if r.end.x > x and r.position.x < x + w:
			left = minf(left, r.position.x - w)
			right = maxf(right, r.end.x)
	var best := x
	var best_d := INF
	for c: float in [left, right]:
		if is_equal_approx(c, x) or c < NOTE_MIN_X or c + w > NOTE_MAX_X:
			continue
		var free := true
		for r: Rect2 in busy:
			if r.end.x > c + 0.01 and r.position.x < c + w - 0.01:
				free = false
		if free and absf(c - x) < best_d:
			best = c
			best_d = absf(c - x)
	return best


func _ready() -> void:
	_all.append(self)
	var corner := plane == "coin"
	var table: Dictionary = FloorMarksData.CORNER if corner else FloorMarksData.MARKS
	var glows: Dictionary = FloorMarksData.CORNER_GLOWS if corner else FloorMarksData.GLOWS
	for name: String in table:
		var e: Dictionary = table[name]
		if String(e["plane"]) != plane:
			continue
		_nodes[name] = _image()
		_tiers[name] = 0
		_shown[name] = 0
		if glows.has(name):
			_glows[name] = _glow(glows[name])   # par-dessus la marque, en lumière ajoutée
		if name == "tubes":
			# la capsule passe sur le verre du second tube, derrière ses bagues et son reflet
			_cap = _image()
			_cap.texture = tex("capsule_passe")
			_cap.size = FloorMarksData.CAPSULE_SIZE
			_cap_front = _image()
		# tous les paliers chargés d'avance (création de la scène, qui fige déjà l'écran) : un achat qui fait grandir la
		# marque ne charge rien pendant le jeu (≈ 1 ms par image, plus sur un disque lent)
		for t in range(1, (e["rects"] as Array).size() + 1):
			tex("%s_%d" % [name, t])
			if name == "tubes" and t >= 2:
				tex("tubes_devant_%d" % t)
	Game.floor_bought.connect(_on_bought)
	_sync(false)


func _exit_tree() -> void:
	_all.erase(self)


func _image() -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	add_child(r)
	return r


## Une lueur ronde et douce [centre, rayon, couleur], invisible le jour.
func _glow(g: Array) -> TextureRect:
	var c: Color = g[2]
	var grad := Gradient.new()
	grad.set_color(0, Color(c, 1.0))
	grad.set_color(1, Color(c, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var r := _image()
	r.texture = gt
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	r.material = add
	r.size = Vector2.ONE * float(g[1]) * 2.0
	r.position = (g[0] as Vector2) - r.size * 0.5
	return r


func _on_bought(_i: int) -> void:
	_sync(true)


## Met chaque marque au palier de son étage. `bought` : l'appel vient d'un achat. Un palier gagné par un achat est
## confié au poseur (`placer`) s'il y en a un, sinon il apparaît avec un petit sursaut ; tout le reste (chargement,
## réincarnation, mouvements réduits) est posé net. Une déco du coin gagnée coin caché attend qu'il se découvre (le poseur
## la garde dans sa file), ou paraît d'un coup (`RoomCorner.wait_for_view` faux) ; une déco liée (`LINKED`) ne dépasse
## jamais le palier affiché de sa marque.
func _sync(bought: bool) -> void:
	for name: String in _nodes:
		var e := entry(name)
		var t := tier_of(name, int(Game.levels[int(e["index"])])) if Background.decor_progress else 0
		if LINKED.has(name):
			var lead := shown_tier(String(LINKED[name]))
			if lead >= 0:
				t = mini(t, lead)
		if DecorPiecesData.SUPPORTS.has(name) and not DecorPieces.shown(String(DecorPiecesData.SUPPORTS[name])):
			t = 0   # [decor] la pièce où elle se pose (portemanteau, paillasson) n'est pas encore là : elle l'attend
		var was: int = _tiers[name]
		if t == was:
			continue
		_tiers[name] = t
		if bought and t > was:
			_fresh[name] = FRESH_TIME
		if _pending.has(name) and t > 0:
			continue   # une pose est en cours pour cette marque : à « posée », elle prendra le dessin le plus récent
		if bought and t > was and not Access.reduced_motion and not LINKED.has(name):
			var hidden := plane == "coin" and not Background.corner_shown
			if placer.is_valid() and not (hidden and not RoomCorner.wait_for_view):
				_pending[name] = place_timeout
				placer.call(name, int(e["index"]), t, get_global_transform() * ((e["rects"] as Array)[t - 1] as Rect2))
			else:
				_reveal(name, not hidden)
		else:
			_reveal(name, false)
	_tint()


## [decor] La pièce du décor `piece` vient d'être posée (DecorPieces.placed) : les décos des étages qui se posent dessus
## (DecorPiecesData.SUPPORTS), gagnées en l'attendant, viennent à leur tour, posées par leur équipe comme après un achat.
## (Au chargement, elles sont là d'emblée : le passage régulier de `_sync` les pose net.)
static func support_placed(piece: String) -> void:
	for fm: FloorMarks in _all:
		for name: String in DecorPiecesData.SUPPORTS:
			if String(DecorPiecesData.SUPPORTS[name]) == piece and fm._nodes.has(name):
				fm._sync(true)
				break


## La marque `lead` d'un autre plan vient de prendre son dessin : les décos qui la prolongent ici (`LINKED`) le prennent
## avec elle, avec le même sursaut.
func _follow(lead: String, pop: bool) -> void:
	for name: String in _nodes:
		if String(LINKED.get(name, "")) != lead:
			continue
		var t := tier_of(name, int(Game.levels[int(entry(name)["index"])])) if Background.decor_progress else 0
		t = mini(t, maxi(shown_tier(lead), 0))
		if t != int(_tiers[name]):
			_tiers[name] = t
			_reveal(name, pop)


## Montre le dessin du palier courant de la marque `name`. `pop` : une marque neuve grandit depuis son ancre, une
## marque déjà là prend son nouveau dessin avec un petit sursaut.
func _reveal(name: String, pop: bool) -> void:
	var was: int = _shown[name]
	_pending.erase(name)
	if _pops.has(name) and (_pops[name] as Tween).is_valid():
		(_pops[name] as Tween).kill()
	_apply(name)
	for fm: FloorMarks in _all:
		if fm != self:
			fm._follow(name, pop)   # [coin] la suite des tubes dans le coin paraît avec eux
	if not pop or Access.reduced_motion or int(_shown[name]) <= was:
		return
	var n: TextureRect = _nodes[name]
	if was == 0:
		n.modulate.a = 0.0
		n.scale = Vector2.ONE * 0.55
	else:
		n.scale = Vector2.ONE * 1.14
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(n, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pops[name] = tw


## Pose l'image du palier courant de la marque `name` (ou la cache : palier 0).
func _apply(name: String) -> void:
	var e := entry(name)
	var t: int = _tiers[name]
	_shown[name] = t
	var n: TextureRect = _nodes[name]
	n.modulate.a = 1.0
	n.scale = Vector2.ONE
	if t == 0:
		n.visible = false
	else:
		var r: Rect2 = (e["rects"] as Array)[t - 1]
		n.texture = tex("%s_%d" % [name, t])
		n.position = r.position
		n.size = r.size
		n.pivot_offset = (FloorMarksData.MOBILE_PIVOT if name == "reves" else (e["anchor"] as Vector2)) - r.position
		n.visible = true
	if name == "tubes":
		_cap_front.visible = t >= 2
		if t >= 2:
			var fr: Rect2 = FloorMarksData.TUBES_FRONT[t - 2]
			_cap_front.texture = tex("tubes_devant_%d" % t)
			_cap_front.position = fr.position
			_cap_front.size = fr.size
		_cap.visible = false
		_cap_t = -6.0   # la première capsule passe six secondes plus tard
	_tint()


func _tint() -> void:
	var tint := Background.room_tint
	var nk := Background.night_k
	for name: String in _nodes:
		var n: TextureRect = _nodes[name]
		n.self_modulate = tint
		if _glows.has(name):
			var g: TextureRect = _glows[name]
			g.visible = n.visible and nk > 0.02
			g.modulate.a = 0.3 * nk
	if _cap != null:
		_cap.self_modulate = tint
		_cap_front.self_modulate = tint


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc >= 0.25:
		# 4 fois par seconde : la teinte de l'heure, et les paliers (un chargement ou une réincarnation les changent sans achat)
		_acc = 0.0
		_sync(false)
	if not _pending.is_empty():
		# le garde-fou des poses en cours : un poseur muet ne laisse jamais une marque invisible
		for name: String in _pending.keys():
			_pending[name] = float(_pending[name]) - delta
			if float(_pending[name]) <= 0.0:
				_reveal(name, true)
	if not _fresh.is_empty():
		for name: String in _fresh.keys():
			if not _pending.has(name):
				_fresh[name] = float(_fresh[name]) - delta
				if float(_fresh[name]) <= 0.0:
					_fresh.erase(name)
	var still := Access.reduced_motion
	if _nodes.has("reves") and (_nodes["reves"] as TextureRect).visible:
		(_nodes["reves"] as TextureRect).rotation = 0.0 if still else deg_to_rad(SWAY_DEG) * sin(_t * TAU / SWAY_PERIOD)
	if _cap != null and int(_shown["tubes"]) >= 2:
		_run_capsule(delta, still)


## La capsule du second tube : elle arrive de la droite, file vers le coude et disparaît en montant au plafond.
func _run_capsule(delta: float, still: bool) -> void:
	var run := FloorMarksData.CAPSULE_RUN
	var half := FloorMarksData.CAPSULE_SIZE * 0.5
	if still:
		_cap.visible = true
		_cap.modulate.a = 1.0
		_cap.position = Vector2(772.0, FloorMarksData.CAPSULE_Y) - half
		return
	var period := maxf(8.0, 20.0 - 3.0 * float(int(_shown["tubes"])))   # palier 2 : 14 s ; 3 : 11 s ; 4 : 8 s
	_cap_t += delta
	if _cap_t >= period:
		_cap_t = 0.0
	var u := _cap_t / CAPSULE_TIME
	_cap.visible = u >= 0.0 and u <= 1.0
	if _cap.visible:
		var e := u * u * (3.0 - 2.0 * u)
		_cap.position = Vector2(lerpf(run.x, run.y, e), FloorMarksData.CAPSULE_Y) - half
		_cap.modulate.a = clampf((1.0 - u) / 0.08, 0.0, 1.0)
