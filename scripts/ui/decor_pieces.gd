class_name DecorPieces
extends Control
## Le décor qui arrive en cours de partie (12 déc. 2026, demande de l'utilisateur : « on a beaucoup moins d'éléments de
## décoration au début d'une partie et on en rajoute beaucoup au fur et à mesure »). Les pièces de la table
## `DecorPiecesData` (horloge, classeurs, cartons, plante, affiche…), posées comme des nœuds : des images de DecorData,
## chargées d'avance par Background ; rien n'est redessiné, on montre ou on cache.
## Trois plans :
##   « fond » : enfant de Background, juste après le fond nu (au mur et contre le mur, derrière l'âme, les marques des
##              étages et les stagiaires) ;
##   « bas »  : enfant de Counter, juste après le devant du décor (fond_bas) : le bas d'une pièce qui descend sous
##              DecorData.CUT et qu'on voit à côté du guichet (image `<pièce>_bas`, déjà découpée là où le guichet passe
##              devant) ;
##   « coin » : enfant de RoomCorner, le coin de la pièce que découvre le registre replié.
## Une pièce gagnée (`earned` : sa condition, voir la table) part chez les stagiaires (OfficeCrew.place_piece : la même
## file que les marques des étages, une équipe à la fois, rien pendant un mini-jeu) ; elle n'apparaît que quand ils
## l'ont posée (`placed`). Pendant qu'ils la portent, elle suit ses porteurs (`lift`). Sans stagiaires, ou en
## mouvements réduits : elle apparaît tout de suite, sans personne. Rien n'arrive avant la première âme servie.
## Une pièce arrivée ne repart plus (Game.decor_pieces, sauvegardé ; ni la réincarnation ni un cycle n'y touchent).
## Chargement, autre partie (une autre liste Game.decor_pieces) : les pièces déjà gagnées sont là d'emblée, sans défilé.

const POP_TIME := 0.45
## Une pièce « arrive » tant qu'on la pose, puis encore FRESH_TIME s : la note de service s'en écarte (FloorMarks.note_x).
const FRESH_TIME := 3.0

## Faux : toutes les pièces sont là dès le début, rien n'arrive (la pièce d'avant le 12 déc. 2026). À régler AVANT de
## créer la scène du jeu.
static var enabled: bool = true
## Garde-fou : une pièce confiée aux stagiaires qui ne vient jamais apparaît d'elle-même au bout de ce délai (s) ; il
## repart tant qu'ils la gardent dans leur file ou la portent (`hold`).
static var place_timeout: float = 12.0
## Bande-annonce : la partie de démonstration. Rien n'arrive de soi-même, aucune note de service ; la bande-annonce
## fait poser une pièce elle-même (OfficeCrew.place_now).
static var demo: bool = false

static var _all: Array[DecorPieces] = []
static var _driver: int = 0                  # le plan qui fait avancer les arrivées (un seul, le premier vivant)
static var _scan_t: float = 0.0
static var _pending: Dictionary = {}         # pièce -> s avant le garde-fou (confiée aux stagiaires, pas encore posée)
static var _fresh: Dictionary = {}           # pièce -> s pendant lesquelles elle « arrive » encore
static var _lifted: Dictionary = {}          # pièce -> décalage (px) de la pièce que les stagiaires portent en ce moment
static var _list: Array[String] = []         # la liste Game.decor_pieces vue au dernier passage (une autre : chargement)

var plane: String = "fond"
var _nodes: Dictionary = {}   # pièce -> TextureRect
var _pops: Dictionary = {}    # pièce -> Tween du sursaut en cours
var _acc: float = 1.0


func _init(p: String = "fond") -> void:
	plane = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# rien ne déborde sur la colonne de droite (le coin, lui, va jusqu'au bord de l'écran : RoomCorner le rogne à 880)
	size = Vector2(1280.0 if p == "coin" else 880.0, 720.0)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


# ---------------------------------------------------------------- la table

## La fiche d'une pièce (DecorPiecesData.PIECES), {} si elle n'existe pas.
static func entry(id: String) -> Dictionary:
	return DecorPiecesData.PIECES.get(id, {})


static func is_piece(id: String) -> bool:
	return DecorPiecesData.PIECES.has(id)


## Vrai si la pièce `id` est dans la pièce (posée). Toujours vrai quand le décor progressif est éteint (`enabled`).
static func shown(id: String) -> bool:
	return not enabled or Game.decor_pieces.has(id)


## Vrai si la condition de la pièce `id` est remplie (une seule suffit) : âmes servies, étage acheté une fois, dossiers
## restaurés, objets réparés, fin de l'histoire. Des compteurs qui ne baissent jamais.
static func earned(id: String) -> bool:
	for c: Array in entry(id).get("when", []):
		match String(c[0]):
			"ames":
				if Game.souls_served >= int(c[1]):
					return true
			"etage":
				var i := int(c[1])
				if Game.events_fired.has("floor_%d" % i) or (i < Game.levels.size() and Game.levels[i] >= 1):
					return true
			"dossiers":
				if Game.dossiers_done.size() >= int(c[1]):
					return true
			"reparations":
				if Game.jobs_done >= int(c[1]):
					return true
			"fin":
				if Game.ending != "":
					return true
	return false


## Vrai si le meuble où se pose la pièce `id` est déjà là (ou si elle n'en a pas).
static func after_ready(id: String) -> bool:
	var after := String(entry(id).get("after", ""))
	return after == "" or shown(after)


## La place et la taille de la pièce `id` à l'écran (pixels du jeu). Tous les plans sont au repère de l'écran.
static func rect_of(id: String) -> Rect2:
	if not DecorData.PIECES.has(id):
		return Rect2()
	return DecorData.PIECES[id]["rect"]


## Le point d'où une pièce neuve grandit (son sursaut) : le milieu pour ce qui s'accroche au mur, le milieu du bas pour
## ce qui se pose.
static func pivot_of(id: String) -> Vector2:
	var r := rect_of(id)
	if String(entry(id).get("show", "")) == "nacelle":
		return r.get_center()
	return Vector2(r.get_center().x, r.end.y)


## Vrai tant que la pièce `id` attend son équipe ou qu'on la porte.
static func waiting(id: String) -> bool:
	return _pending.has(id)


## Les stagiaires gardent la pièce `id` (dans leur file, ou ils la portent) : son garde-fou repart.
static func hold(id: String) -> void:
	if _pending.has(id):
		_pending[id] = place_timeout


## La pièce `id` est confiée aux stagiaires hors de la file (bande-annonce) : elle attend d'être posée.
static func expect(id: String) -> void:
	if is_piece(id) and not Game.decor_pieces.has(id):
		_pending[id] = place_timeout
		_fresh[id] = FRESH_TIME


## Les stagiaires ont posé la pièce `id` : elle est là pour de bon. `pop` : elle grandit depuis son point d'appui (ce
## qu'on accroche au mur) ; faux : posée net (ce qu'on porte, mouvements réduits). La première fois, le jeu le note
## (« decor_<pièce> » : la note de service de l'horloge attend son arrivée).
static func placed(id: String, pop: bool = true) -> void:
	if not is_piece(id):
		return
	_pending.erase(id)
	_lifted.erase(id)
	var fresh := not Game.decor_pieces.has(id)
	if fresh:
		Game.decor_pieces.append(id)
		if not demo:
			Game.fire("decor_" + id, true)
	for dp: DecorPieces in _all:
		dp._reveal(id, pop and fresh)
	if fresh:
		FloorMarks.support_placed(id)   # les décos des étages qui se posent dessus (le chapeau, le bouquet) viennent à leur tour


## Les stagiaires portent la pièce `id` : elle est à `off` px de sa place (elle suit ses porteurs, à leur cadence).
static func lift(id: String, off: Vector2) -> void:
	_lifted[id] = off
	for dp: DecorPieces in _all:
		dp._place(id)


## L'équipe est repartie sans poser la pièce `id` (un mini-jeu, une capsule qui tombe) : elle disparaît avec eux, et
## attend la suivante.
static func drop(id: String) -> void:
	if _lifted.erase(id):
		for dp: DecorPieces in _all:
			dp._place(id)


## Le texte des pièces que les bulles des curiosités ne couvrent jamais (l'affiche « Perdu ? »), quand elles sont là.
static func protected_rects() -> Array:
	var out: Array = []
	for id: String in DecorPiecesData.PROTECTED:
		if shown(id):
			out.append(DecorData.HOTSPOTS[DecorPiecesData.PROTECTED[id]])
	return out


## La place des pièces qui arrivent en ce moment (on les pose, ou elles viennent de l'être) : la note de service s'en
## écarte (FloorMarks.note_x).
static func fresh_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id: String in _fresh:
		out.append(rect_of(id))
	return out


## Oublie tout ce qui est en cours (fin de la bande-annonce) : la prochaine scène repart de sa propre liste.
static func reset() -> void:
	demo = false
	_pending.clear()
	_fresh.clear()
	_lifted.clear()
	_list = []


# ---------------------------------------------------------------- les arrivées

func _ready() -> void:
	_all.append(self)
	for id: String in DecorPiecesData.PIECES:
		var key := _key(id)
		if String(entry(id)["plane"]) != ("fond" if plane == "bas" else plane) or not DecorData.PIECES.has(key):
			continue
		var r := TextureRect.new()
		r.texture = Background.tex(key)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.size = rect_of(key).size
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_nodes[id] = r
		_place(id)
	modulate = Background.room_tint


func _exit_tree() -> void:
	_all.erase(self)


## Le nom de l'image d'une pièce dans ce plan.
func _key(id: String) -> String:
	return id + "_bas" if plane == "bas" else id


func _process(delta: float) -> void:
	if _driver == 0 or not is_instance_id_valid(_driver):
		_driver = get_instance_id()
	if _driver == get_instance_id():
		_drive(delta)
	_acc += delta
	if _acc >= 0.25:
		# 4 fois par seconde : la teinte de l'heure, et ce qui se voit (un test, un chargement changent la liste)
		_acc = 0.0
		modulate = Background.room_tint
		for id: String in _nodes:
			_place(id)


## Les arrivées, pour toute la pièce (un seul plan les mène) : un chargement d'abord (posé net), le garde-fou des pièces
## confiées aux stagiaires, puis, 4 fois par seconde, les pièces gagnées qui partent chez eux.
static func _drive(delta: float) -> void:
	if not is_same(_list, Game.decor_pieces):
		_settle()
	if not _pending.is_empty():
		for id: String in _pending.keys():
			_pending[id] = float(_pending[id]) - delta
			if float(_pending[id]) <= 0.0:
				placed(id, true)
	if not _fresh.is_empty():
		for id: String in _fresh.keys():
			if not _pending.has(id):
				_fresh[id] = float(_fresh[id]) - delta
				if float(_fresh[id]) <= 0.0:
					_fresh.erase(id)
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.25
		_arrivals()


## Une autre partie, un chargement : les pièces déjà gagnées sont là tout de suite, sans équipe ni sursaut (une
## sauvegarde d'avant le 12 déc. 2026, sans liste, retrouve ainsi tout ce que sa partie avait gagné).
static func _settle() -> void:
	_list = Game.decor_pieces
	_pending.clear()
	_fresh.clear()
	_lifted.clear()
	if enabled and not demo:
		for id: String in DecorPiecesData.PIECES:   # dans l'ordre de la table : un meuble avant ce qui se pose dessus
			if not Game.decor_pieces.has(id) and earned(id) and after_ready(id):
				Game.decor_pieces.append(id)
	for dp: DecorPieces in _all:
		for id: String in dp._nodes:
			dp._reveal(id, false)


## Les pièces gagnées qui ne sont pas encore là partent chez les stagiaires, dans l'ordre de la table ; une pièce qui
## se pose sur un meuble attend qu'il soit là. Rien avant la première âme servie, rien dans la bande-annonce.
static func _arrivals() -> void:
	if not enabled or demo or Game.souls_served < 1:
		return
	for id: String in DecorPiecesData.PIECES:
		if Game.decor_pieces.has(id) or _pending.has(id) or not after_ready(id) or not earned(id):
			continue
		_arrive(id)


## La pièce `id` vient d'être gagnée : à l'équipe qui la posera, ou tout de suite (mouvements réduits : sans sursaut ;
## sans stagiaires : avec).
static func _arrive(id: String) -> void:
	if Access.reduced_motion:
		placed(id, false)
		return
	_pending[id] = place_timeout
	_fresh[id] = FRESH_TIME
	if not OfficeCrew.place_piece(id):
		placed(id, true)


# ---------------------------------------------------------------- l'image

## Pose l'image de la pièce `id` à sa place (décalée si on la porte), visible si elle est là ou qu'on la porte.
func _place(id: String) -> void:
	if not _nodes.has(id):
		return
	var n: TextureRect = _nodes[id]
	var off: Vector2 = _lifted.get(id, Vector2.ZERO)
	n.position = rect_of(_key(id)).position + off
	n.visible = shown(id) or _lifted.has(id)


## Montre la pièce `id` à sa place ; `pop` : elle grandit depuis son point d'appui (pivot_of), comme une marque d'étage.
func _reveal(id: String, pop: bool) -> void:
	if not _nodes.has(id):
		return
	var n: TextureRect = _nodes[id]
	if _pops.has(id) and (_pops[id] as Tween).is_valid():
		(_pops[id] as Tween).kill()
	_place(id)
	n.modulate.a = 1.0
	n.scale = Vector2.ONE
	if not pop or Access.reduced_motion or not n.visible:
		return
	n.pivot_offset = pivot_of(id) - n.position
	n.modulate.a = 0.0
	n.scale = Vector2.ONE * 0.55
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(n, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pops[id] = tw
