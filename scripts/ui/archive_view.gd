class_name ArchiveView
extends Control
## Mini-jeu de la Salle des Archives : la fiche perdue. Le prénom de l'âme est en haut ; seize tiroirs, classés par
## ordre alphabétique dans le sens de la lecture, ont perdu leurs étiquettes. Ouvrir un tiroir montre son premier et
## son dernier prénom : par moitiés, on retrouve la fiche en cinq essais au plus. Moins d'essais, meilleure qualité.
## À la fin : Game.minigame_reward("fiche", qualité), montant affiché avec l'icône de la monnaie.

const DRAWERS := 16
const PER := 3                     # fiches par tiroir
const COLS := 4
const FAIR_TRIES := 5              # recherche par moitiés sur 16 tiroirs : 5 essais au pire, qualité pleine
const CAB := Rect2(126.0, 150.0, 580.0, 452.0)
const CARD := Rect2(40.0, 6.0, 300.0, 124.0)
const RESULT := Rect2(360.0, 6.0, 450.0, 124.0)
## Prénoms des âmes en attente de classement (sans accent là où il fausserait l'ordre alphabétique).
const NAMES := ["Adèle", "Agathe", "Albert", "Alphonse", "Ambroise", "Anatole", "Augustin", "Aurore",
	"Barnabé", "Basile", "Berthe", "Blanche", "Camille", "Capucine", "Charles", "Clément", "Colette", "Cyprien",
	"Daphné", "Denise", "Edmond", "Eugénie", "Fernand", "Firmin", "Gaspard", "Germaine", "Gustave",
	"Hortense", "Hubert", "Ignace", "Irène", "Isidore", "Jeanne", "Joséphine", "Jules", "Justin",
	"Lise", "Louis", "Lucien", "Lucienne", "Mabel", "Madeleine", "Marcel", "Margot", "Mathurin", "Mireille",
	"Nestor", "Octave", "Odette", "Olympe", "Oscar", "Pauline", "Philomène", "Prosper", "Quentin",
	"Raymond", "Rosalie", "Sidonie", "Simone", "Solange", "Théodore", "Ursule", "Victor", "Yvonne"]

var drawers: Array = []            # tiroir -> Array de prénoms triés
var opened: Array = []             # tiroir -> bool
var target_name: String = ""
var target_drawer: int = -1
var tries: int = 0
var finished: bool = false
var quality: float = 0.0
var reward: Dictionary = {}
var _focus: int = -1
var _hover: int = -1
var _pop: float = 0.0              # la fiche retrouvée sort du tiroir


func _ready() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			start())


## Nouvelle partie (graine < 0 : au hasard).
func start(sd: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if sd >= 0:
		rng.seed = sd
	else:
		rng.randomize()
	var pool: Array = NAMES.duplicate()
	for i in range(pool.size() - 1, 0, -1):   # mélange de Fisher-Yates, reproductible avec la graine
		var j := rng.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var picked: Array = pool.slice(0, DRAWERS * PER)
	picked.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	drawers.clear()
	opened.clear()
	for d in DRAWERS:
		drawers.append(picked.slice(d * PER, d * PER + PER))
		opened.append(false)
	var t := rng.randi_range(0, DRAWERS * PER - 1)
	target_name = picked[t]
	target_drawer = t / PER
	tries = 0
	finished = false
	quality = 0.0
	reward = {}
	_pop = 0.0
	queue_redraw()


## Premier et dernier prénom d'un tiroir.
func drawer_range(i: int) -> Array:
	var names: Array = drawers[i]
	return [names[0], names[names.size() - 1]]


func drawer_rect(i: int) -> Rect2:
	var gap := 10.0
	var w := (CAB.size.x - 28.0 - gap * (COLS - 1)) / COLS
	var rows := DRAWERS / COLS
	var h := (CAB.size.y - 28.0 - gap * (rows - 1)) / rows
	return Rect2(CAB.position.x + 14.0 + (i % COLS) * (w + gap), CAB.position.y + 14.0 + (i / COLS) * (h + gap), w, h)


## Ouvre un tiroir : un essai de plus s'il était fermé ; la partie finit sur le bon tiroir.
func open_drawer(i: int) -> void:
	if finished or i < 0 or i >= DRAWERS or opened[i]:
		return
	opened[i] = true
	tries += 1
	if i == target_drawer:
		_finish()
	else:
		Audio.sfx("paper")
	queue_redraw()


func _finish() -> void:
	finished = true
	quality = 1.0 if tries <= FAIR_TRIES else clampf(1.0 - 0.12 * (tries - FAIR_TRIES), 0.2, 1.0)
	reward = Game.minigame_reward("fiche", quality)
	Audio.sfx("stamp")
	_pop = 1.0 if Access.reduced_motion else 0.0
	if not Access.reduced_motion:
		create_tween().tween_property(self, "_pop", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Courte phrase de fin, selon la qualité.
func outcome_line() -> String:
	if quality >= 0.99:
		return "Retrouvée sans fouiller. L'âme récupère son prénom, et le sourire qui va avec."
	if quality >= 0.6:
		return "Un ou deux tiroirs de trop, mais la fiche est rentrée au bercail."
	return "Tous les tiroirs ont pris l'air. La fiche, elle, a fini par se montrer."


func _rects() -> Array:
	var out: Array = []
	for i in DRAWERS:
		out.append(drawer_rect(i))
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := -1
		for i in DRAWERS:
			if drawer_rect(i).has_point(event.position):
				h = i
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 else Control.CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_focus = -1
		for i in DRAWERS:
			if drawer_rect(i).has_point(event.position):
				open_drawer(i)
		accept_event()
	else:
		var r := Ui.kb_nav(event, _rects(), _focus)
		if r.y == Ui.KB_IGNORED:
			return
		_focus = r.x
		if r.y >= 0:
			open_drawer(r.y)
		queue_redraw()
		accept_event()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and finished and _pop < 1.0:
		queue_redraw()


# --- Dessin ---------------------------------------------------------------------

func _draw() -> void:
	if drawers.is_empty():
		return
	var ink := Sketch.INK
	# la fiche recherchée : un petit fantôme et son prénom
	Sketch.rrect(self, CARD, 8.0, Access.paper(Sketch.CREAM), ink, Access.line_w(2.4), 401.0)
	Sketch.shape(self, Sketch.ghost_pts(CARD.position + Vector2(52.0, 62.0), 46.0, 64.0, 3, 0.4), Sketch.WHITE, ink, Access.line_w(2.0), 402.0)
	draw_circle(CARD.position + Vector2(44.0, 54.0), 3.5, ink)
	draw_circle(CARD.position + Vector2(60.0, 54.0), 3.5, ink)
	Sketch.title(self, target_name, CARD.position + Vector2(96.0, 60.0), Sketch.fit_size(Ui.title, target_name, 28, CARD.size.x - 110.0), Access.ink_col)
	# les essais, en bâtons de crayon
	for k in tries:
		var x := CARD.position.x + 100.0 + (k % 5) * 12.0 + (k / 5) * 74.0
		if k % 5 == 4:
			draw_line(Vector2(x - 52.0, CARD.position.y + 98.0), Vector2(x + 4.0, CARD.position.y + 80.0), Access.soft_col, 2.2)
		else:
			draw_line(Vector2(x, CARD.position.y + 78.0), Vector2(x - 2.0, CARD.position.y + 104.0), Access.soft_col, 2.2)
	# le meuble à tiroirs
	Sketch.rrect(self, CAB, 10.0, Sketch.WOOD, ink, Access.line_w(2.8), 410.0)
	for i in DRAWERS:
		_paint_drawer(i)
	if _focus >= 0 and has_focus() and not finished:
		Ui.focus_ring(self, drawer_rect(_focus), 8.0)
	if finished:
		_paint_found()
		_paint_result()


func _paint_drawer(i: int) -> void:
	var r := drawer_rect(i)
	var ink := Sketch.INK
	var fill := Sketch.WOOD_LIGHT
	if opened[i]:
		fill = Sketch.WOOD_LIGHT.darkened(0.12)   # ouvert : le tiroir tiré, son fond dans l'ombre
	elif i == _hover and not finished:
		fill = Sketch.WOOD_LIGHT.lightened(0.12)
	Sketch.rrect(self, r, 6.0, fill, ink, Access.line_w(2.0), 420.0 + i)
	var label := Rect2(r.position.x + 14.0, r.position.y + 10.0, r.size.x - 28.0, 50.0)
	Sketch.rrect(self, label, 3.0, Access.paper(Sketch.CREAM) if opened[i] else Sketch.PAPER_DARK, Color(ink, 0.8), Access.line_w(1.4), 440.0 + i, false)
	Sketch.rrect(self, Rect2(r.position.x + r.size.x * 0.5 - 18.0, r.end.y - 24.0, 36.0, 11.0), 5.0, Sketch.GOLD, ink, Access.line_w(1.6), 460.0 + i, false)
	if opened[i]:
		var rng := drawer_range(i)
		var cx := label.position.x + label.size.x * 0.5
		Sketch.text_fit(self, String(rng[0]), cx, label.position.y + 21.0, 17, label.size.x - 8.0, Access.ink_col)
		Sketch.text_fit(self, String(rng[1]), cx, label.position.y + 43.0, 17, label.size.x - 8.0, Access.ink_col)


func _paint_found() -> void:
	var r := drawer_rect(target_drawer)
	var lift := 46.0 * _pop
	var card := Rect2(r.position.x + 10.0, r.position.y - lift - 10.0, r.size.x - 20.0, 64.0)
	Sketch.rrect(self, card, 4.0, Sketch.WHITE, Sketch.INK, Access.line_w(2.0), 480.0, false)
	Sketch.text_fit(self, target_name, card.position.x + card.size.x * 0.5, card.position.y + 26.0, 18, card.size.x - 12.0, Access.ink_col, Ui.title)
	Sketch.stamp(self, "Trouvée", card.position + Vector2(card.size.x * 0.5, 46.0), 15, Access.stamp_col, -0.1)


func _paint_result() -> void:
	Sketch.rrect(self, RESULT, 10.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.4), 490.0)
	CurrencyIcons.text_fit(self, FormsView.reward_text(reward), RESULT.position.x + RESULT.size.x * 0.5, RESULT.position.y + 44.0, 30, RESULT.size.x - 40.0, Access.ink_col)
	draw_multiline_string(Ui.body, Vector2(RESULT.position.x + 18.0, RESULT.position.y + 78.0), outcome_line(), HORIZONTAL_ALIGNMENT_CENTER, RESULT.size.x - 36.0, 18, 2, Access.soft_col)
