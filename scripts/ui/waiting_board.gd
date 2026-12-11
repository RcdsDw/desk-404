class_name WaitingBoard
extends Control
## Base du tableau de la Bourse et de la salle d'attente (le style retenu le 8 déc. 2026 est `BoardLettres`). Les âmes
## attendent à deux, trois ou quatre avec la compétence Salle d'Attente, un Dossier Prioritaire en tête. Cliquer appelle
## une âme (`soul_called`) : elle passera juste après l'âme du guichet ; sans clic, la première passe. Une seule valeur
## par émotion : ce que rapporte une de ses âmes si on l'appelle maintenant, Bourse et Affinité comprises (`value_mult`).
## Aucun signe à apprendre.
##
## La mécanique (qui attend, qui passe) est dans `Game` (`waiting_souls`, `waiting_choose`) : le guichet remplit `queue`
## et `capacity`, et écoute `soul_called`.
## Dessiné à 10 images/s au repos, à chaque image seulement pendant une animation (survol, appel).

signal soul_called(index: int)

const AREA := Rect2(546.0, 487.0, 252.0, 70.0)    # sous le tampon « Restauré », à gauche de la poire (x 800)
const PICK_TIME := 0.55

var queue: Array = []          # copies de Game.waiting_souls() : {"emotion": 0..3, "dossier": bool, "chosen": bool}
var capacity: int = 2
var chain_from: int = -1       # émotion de l'âme au guichet (sinon la dernière servie) : l'Affinité s'y rattache
var love_on: bool = false      # Service des Amours Manquées acheté : l'Affinité compte
var counter_pending: bool = false   # l'âme du guichet n'est pas encore servie : celle qu'on appelle passera après elle
var hover: int = -1
var force_hover: int = -1      # captures : survol simulé
var pick_index: int = -1       # âme qu'on vient d'appeler
var pick_t: float = 1.0        # 0 -> 1 pendant l'éclair de l'appel
var leaving: Dictionary = {}   # l'âme appelée (copie)
var freeze: bool = false       # captures : le temps du tableau ne tourne plus
var clock: float = 0.0
var _acc: float = 0.0


func _ready() -> void:
	var a := area()
	position = a.position
	size = a.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Rectangle occupé dans la scène (chaque style peut avoir le sien).
func area() -> Rect2:
	return AREA


func _has_point(p: Vector2) -> bool:
	return _slot_at(p + position) >= 0


## Âme (index dans `queue`) sous le point `scene_p` de la scène, -1 sinon. À écrire par chaque style.
func _slot_at(_scene_p: Vector2) -> int:
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _slot_at(event.position + position)
		if h != hover:
			hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _slot_at(event.position + position)
		if i >= 0 and pick_t >= 1.0:
			call_soul(i)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover >= 0:
		hover = -1
		queue_redraw()


## L'âme `i` est appelée : le tableau s'éclaire, le guichet la choisit pour le prochain passage.
func call_soul(i: int) -> void:
	pick_index = i
	pick_t = 0.0
	leaving = queue[i].duplicate()
	Audio.sfx("craie")   # la craie tape l'ardoise : c'est noté
	soul_called.emit(i)


func shown_hover() -> int:
	return force_hover if force_hover >= 0 else hover


## Émotion de l'âme survolée (-1 sinon).
func hover_emotion() -> int:
	var h := shown_hover()
	if h >= 0 and h < queue.size():
		return int(queue[h]["emotion"])
	return -1


func animating() -> bool:
	return pick_t < 1.0 or shown_hover() >= 0


func _process(delta: float) -> void:
	if not freeze:
		# mouvements réduits : rien ne s'éclaire en fondu, tout va droit à son état final
		var d := 1000.0 if Access.reduced_motion else delta
		if not Access.reduced_motion:
			clock += delta
		if pick_t < 1.0:
			pick_t = minf(pick_t + d / PICK_TIME, 1.0)
	_acc += delta
	if animating() or _acc >= 0.1:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	draw_set_transform(-position)
	_draw_board()
	draw_set_transform(Vector2.ZERO)


## À écrire par chaque style, en coordonnées de la scène.
func _draw_board() -> void:
	pass


# ------------------------------------------------------------------ cours et Affinité
## Tendance du cours : 1 monte, -1 baisse, 0 étale (la dérivée du sinus de Game.market_mult).
static func trend(e: int) -> int:
	if Game.levels[Game.F_MARKET] < 1:
		return 0
	var c := cos(Game.play_clock * TAU / Game.MARKET_PERIOD + e * TAU / 4.0)
	return 1 if c > 0.2 else (-1 if c < -0.2 else 0)


## L'âme d'émotion `e` continuerait l'Affinité (même famille que l'âme au guichet : Joie ou Espoir, Regret ou Fierté).
func continues_chain(e: int) -> bool:
	return love_on and chain_from >= 0 and same_family(e, chain_from)


static func same_family(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and Game.family_of(a) == Game.family_of(b)


## Affinité qu'aurait l'âme d'émotion `e` si on l'appelait maintenant (elle passe juste après l'âme du guichet) :
## 0 si elle ne la continue pas. Même règle que Game.serve_soul, plafond de Game.chain_cap().
func next_chain(e: int) -> int:
	if not continues_chain(e):
		return 0
	var c := Game.chain
	if counter_pending:
		# l'âme du guichet passe d'abord : elle prolonge l'Affinité de la dernière servie, ou la remet à zéro
		c = mini(c + 1, Game.chain_cap()) if same_family(chain_from, Game.last_emotion) else 0
	return mini(c + 1, Game.chain_cap())


## Ce que rapporte une âme d'émotion `e` si on l'appelle maintenant, en multiplicateur : Bourse × Affinité.
func value_mult(e: int) -> float:
	return Game.market_mult(e) * Game.chain_mult(next_chain(e))


## « ×1,5 », « ×3 » : une décimale à la française, sans « ,0 ».
static func mult_text(v: float) -> String:
	var r := roundf(v * 10.0) / 10.0
	if is_equal_approx(r, roundf(r)):
		return "×%d" % int(roundf(r))
	return ("×%.1f" % r).replace(".", ",")
