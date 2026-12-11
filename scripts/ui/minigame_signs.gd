class_name MinigameSigns
extends Control
## Les signes des mini-jeux, au guichet (11 déc. 2026) : épinglés sur la façade, au-dessus de la plaque « GUICHET 404 »,
## la fiche égarée des Archives à gauche, la pile de formulaires de la Direction à droite. Game les compte (un toutes les
## SIGN_EVERY âmes servies, les deux sortes en alternance, au plus SIGN_MAX de chaque : Game.minigame_signs) ; ici,
## chaque sorte est une petite pile, une feuille par signe en attente, et un clic ouvre son mini-jeu (Main). Teintés par
## l'heure, comme le décor. Ajouté par Main juste après le guichet (posé en (0, 0) : coordonnées de l'écran).

signal minigame_requested(kind: String)

const KINDS := ["fiche", "formulaires"]
## Zones des deux piles (toutes les feuilles comprises), sur la façade entre le bord avant du plateau (y 447) et la
## plaque (y 484) : la carte postale est à gauche (x ≤ 332), le tampon « Restauré » à droite (x ≥ 597). La fiche s'étale
## vers la gauche, les formulaires vers la droite : les deux piles restent de part et d'autre du milieu de la plaque.
const RECTS := {"fiche": Rect2(382.0, 449.0, 56.0, 33.0), "formulaires": Rect2(444.0, 449.0, 54.0, 33.0)}
const TIPS := {
	"fiche": "Une fiche s'est égarée dans les tiroirs.",
	"formulaires": "Une pile de formulaires attend ton tampon.",
}

var _piles: Dictionary = {}   # sorte -> _Pile
var _tint_seen := Color(0.0, 0.0, 0.0, 0.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind: String in KINDS:
		var p := _Pile.new()
		p.kind = kind
		p.position = (RECTS[kind] as Rect2).position
		p.size = (RECTS[kind] as Rect2).size
		p.tooltip_text = String(TIPS[kind])
		p.pressed.connect(_on_pressed)
		add_child(p)
		_piles[kind] = p
	Game.minigame_signs_changed.connect(_sync.bind(true))
	_sync(false)


func _process(_delta: float) -> void:
	var tint := Background.room_tint
	if not tint.is_equal_approx(_tint_seen):
		_tint_seen = tint
		modulate = tint


## Zone de la pile `kind` (Rect2() pour une sorte inconnue).
static func rect_of(kind: String) -> Rect2:
	return RECTS.get(kind, Rect2())


## La pile de la sorte `kind` (pour les essais).
func pile(kind: String) -> Control:
	return _piles.get(kind)


func _sync(animate: bool) -> void:
	for kind: String in KINDS:
		(_piles[kind] as _Pile).set_count(Game.signs_of(kind), animate)


func _on_pressed(kind: String) -> void:
	if not Game.take_sign(kind):
		return
	Audio.sfx("paper")
	minigame_requested.emit(kind)


## Une pile de signes d'une sorte : jusqu'à trois feuilles épinglées l'une sur l'autre, la dernière arrivée dessus (elle
## se pose d'un petit saut). Invisible sans signe.
class _Pile extends Control:
	signal pressed(kind: String)
	const FICHE_ANGLES := [-0.04, 0.05, -0.02]
	const FORMS_ANGLES := [0.04, -0.05, 0.02]
	var kind: String = ""
	var n: int = 0
	var _k: float = 1.0   # la feuille du dessus : 0 → 1 quand elle arrive
	var _tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		visible = false

	func set_count(count: int, animate: bool) -> void:
		var more := count > n
		n = count
		visible = n > 0
		if _tw:
			_tw.kill()
		_k = 1.0
		if more and animate and not Access.reduced_motion:
			_k = 0.0
			_tw = create_tween()
			_tw.tween_method(func(v: float) -> void:
				_k = v
				queue_redraw(), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit(kind)

	## Milieu et inclinaison de la feuille `j` (0 : la plus ancienne, dessous).
	func sheet(j: int) -> Array:
		if kind == "fiche":
			return [Vector2(35.0 - 7.0 * j, 17.0 + (j % 2) * 1.0), float(FICHE_ANGLES[j % 3])]
		return [Vector2(14.0 + 7.0 * j, 16.5 + (j % 2) * 0.5), float(FORMS_ANGLES[j % 3])]

	func _draw() -> void:
		for j in mini(n, 3):
			var s := sheet(j)
			var zoom := lerpf(0.5, 1.0, _k) if j == n - 1 else 1.0
			draw_set_transform(s[0], s[1], Vector2(zoom, zoom))
			if kind == "fiche":
				_card(j)
			else:
				_form(j)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## La fiche bristol (Archives) : filet rouge en tête, lignes bleues, une punaise lilas.
	func _card(j: int) -> void:
		var r := Rect2(-20.0, -12.5, 40.0, 25.0)
		Sketch.rrect(self, Rect2(r.position + Vector2(1.5, 2.0), r.size), 2.0, Color(Sketch.SHADOW, 0.2), Sketch.CLEAR, 0.0, 40.0 + j, false)
		Sketch.rrect(self, r, 2.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(1.5), 41.0 + j, false)
		draw_line(Vector2(-16.0, -5.5), Vector2(16.0, -5.5), Color(Sketch.STAMP, 0.85), 1.4)
		for k in 2:
			draw_line(Vector2(-16.0, 0.0 + 5.0 * k), Vector2(16.0, 0.0 + 5.0 * k), Color(Sketch.DUST_BLUE, 0.55), 1.0)
		_pin(Vector2(0.0, -9.0))

	## Le formulaire (Direction) : en-tête, lignes à remplir et la case du tampon, encore vide.
	func _form(j: int) -> void:
		var r := Rect2(-12.5, -15.0, 25.0, 30.0)
		Sketch.rrect(self, Rect2(r.position + Vector2(1.5, 2.0), r.size), 2.0, Color(Sketch.SHADOW, 0.2), Sketch.CLEAR, 0.0, 50.0 + j, false)
		Sketch.rrect(self, r, 2.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(1.5), 51.0 + j, false)
		draw_rect(Rect2(-8.5, -9.0, 17.0, 2.6), Color(Sketch.INK_SOFT, 0.6))
		for k in 3:
			draw_line(Vector2(-8.5, -2.5 + 4.5 * k), Vector2(8.5, -2.5 + 4.5 * k), Color(Sketch.INK, 0.35), 1.0)
		draw_rect(Rect2(2.0, 7.0, 7.0, 5.0), Color(Sketch.STAMP, 0.75), false, 1.1)
		_pin(Vector2(0.0, -12.0))

	func _pin(p: Vector2) -> void:
		draw_circle(p + Vector2(0.6, 0.9), 3.4, Color(Sketch.SHADOW, 0.25))
		draw_circle(p, 3.2, Sketch.ACCENT)
		draw_arc(p, 3.2, 0.0, TAU, 14, Sketch.INK, 1.1, true)
		draw_circle(p + Vector2(-1.0, -1.0), 1.0, Color(Sketch.WHITE, 0.8))
