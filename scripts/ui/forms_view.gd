class_name FormsView
extends Control
## Mini-jeu du Bureau de la Direction : la pile de formulaires. Les feuilles glissent de droite à gauche sur le bureau,
## en cadence ; on tamponne chacune quand elle passe sous le tampon (clic, Espace ou Entrée). La qualité est la
## précision moyenne : une feuille tamponnée pile au centre vaut 1, une feuille ratée vaut 0. Partie d'environ 22 s.
## À la fin : Game.minigame_reward("formulaires", qualité), montant affiché avec l'icône de la monnaie.

const COUNT := 18                  # feuilles par partie
const SPACING := 270.0             # écart entre deux feuilles (la cadence)
const V0 := 210.0                  # vitesse au début (px/s)…
const V1 := 300.0                  # … et à la fin : la cadence s'accélère doucement
const TARGET_X := 416.0            # sous le tampon
const TOL := 70.0                  # écart au-delà duquel un coup de tampon ne vaut plus rien
const REACH := 120.0               # au-delà, le tampon frappe le bureau à vide
const FORM_SIZE := Vector2(112.0, 144.0)
const DESK := Rect2(0.0, 218.0, 832.0, 250.0)
const LANE_Y := 343.0              # centre des feuilles
const START_X := 900.0             # la première feuille entre par la droite
const RESULT := Rect2(196.0, 488.0, 440.0, 112.0)   # cadre de fin : montant, tampon de note, phrase

var forms: Array = []              # {x: float, q: float (-1 = pas tamponnée), off: float (écart au moment du coup)}
var playing: bool = false
var finished: bool = false
var quality: float = 0.0
var reward: Dictionary = {}
var presses: int = 0
var _drop: float = 0.0             # 1 = tampon en bas, redescend vers 0
var _lead: float = 0.0             # petite attente avant la première feuille
var _kb: bool = false


func _ready() -> void:
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)
	visibility_changed.connect(_on_visibility)


func _on_visibility() -> void:
	if is_visible_in_tree():
		start()
	elif playing:
		_finish()   # fermé en cours de partie : les feuilles non tamponnées comptent pour 0


## Nouvelle partie.
func start() -> void:
	forms.clear()
	for k in COUNT:
		forms.append({"x": START_X + k * SPACING, "q": -1.0, "off": 0.0})
	playing = true
	finished = false
	quality = 0.0
	reward = {}
	presses = 0
	_drop = 0.0
	_lead = 0.4
	queue_redraw()


func _speed() -> float:
	var passed := 0
	for f: Dictionary in forms:
		if f["x"] < TARGET_X:
			passed += 1
	var v := lerpf(V0, V1, float(passed) / float(COUNT))
	return v * (0.85 if Access.reduced_motion else 1.0)


## Avance la partie de `dt` secondes (appelé par _process ; les tests l'appellent directement).
func step(dt: float) -> void:
	if not playing:
		return
	_drop = move_toward(_drop, 0.0, dt * 6.0)
	if _lead > 0.0:
		_lead -= dt
		return
	var v := _speed() * dt
	for f: Dictionary in forms:
		f["x"] = float(f["x"]) - v
	if float(forms[COUNT - 1]["x"]) < -FORM_SIZE.x:
		_finish()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if playing or _drop > 0.0:
		step(delta)
		queue_redraw()


## Feuille non tamponnée la plus proche du tampon (-1 s'il n'y en a pas).
func nearest_open() -> int:
	var best := -1
	var best_d := INF
	for i in forms.size():
		var f: Dictionary = forms[i]
		if f["q"] >= 0.0:
			continue
		var d := absf(float(f["x"]) - TARGET_X)
		if d < best_d:
			best_d = d
			best = i
	return best


## Coup de tampon.
func press() -> void:
	if not playing:
		return
	presses += 1
	_drop = 1.0
	var i := nearest_open()
	if i >= 0:
		var f: Dictionary = forms[i]
		var off := float(f["x"]) - TARGET_X
		if absf(off) < REACH:
			f["q"] = clampf(1.0 - absf(off) / TOL, 0.0, 1.0)
			f["off"] = off
			Audio.sfx("stamp")
			queue_redraw()
			return
	Audio.sfx("paper")   # le tampon frappe le bureau à vide
	queue_redraw()


func _finish() -> void:
	playing = false
	finished = true
	var total := 0.0
	for f: Dictionary in forms:
		total += maxf(float(f["q"]), 0.0)
	quality = total / float(COUNT)
	reward = Game.minigame_reward("formulaires", quality)
	Audio.sfx("ting")
	queue_redraw()


## Courte phrase de fin, selon la qualité.
func outcome_line() -> String:
	if quality >= 0.85:
		return "Pas une feuille de travers. La Direction en est presque émue."
	if quality >= 0.5:
		return "Signé, classé, presque droit. Personne ne mesure les marges."
	if quality > 0.0:
		return "Quelques tampons ont pris l'air. Les formulaires ont l'habitude."
	return "La pile est repartie vierge. Elle reviendra, elle revient toujours."


func _grade() -> String:
	if quality >= 0.85:
		return "Impeccable"
	if quality >= 0.5:
		return "Conforme"
	return "Passable"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_kb = false
		press()
		accept_event()
	elif Ui.kb_accept(event):
		_kb = true
		press()
		accept_event()


# --- Dessin ---------------------------------------------------------------------

func _draw() -> void:
	var ink := Sketch.INK
	# le bureau : une planche de bois, la zone où la feuille doit passer sous le tampon
	Sketch.rrect(self, DESK, 12.0, Sketch.WOOD_LIGHT, ink, Access.line_w(2.4), 301.0)
	draw_line(Vector2(DESK.position.x + 14.0, DESK.end.y - 22.0), Vector2(DESK.end.x - 14.0, DESK.end.y - 22.0), Color(Sketch.WOOD_DARK, 0.5), 2.0)
	var pad := Rect2(TARGET_X - FORM_SIZE.x * 0.5 - 8.0, LANE_Y - FORM_SIZE.y * 0.5 - 8.0, FORM_SIZE.x + 16.0, FORM_SIZE.y + 16.0)
	_dashed_rect(pad, Color(ink, 0.45))
	# la pile qui reste, en haut à droite : elle fond au fil de la partie
	var left := 0
	for f: Dictionary in forms:
		if float(f["x"]) > 832.0:
			left += 1
	for k in mini(left, 10):
		Sketch.rrect(self, Rect2(712.0 - k * 1.5, 160.0 - k * 4.0, 84.0, 34.0), 4.0, Sketch.CREAM, Color(ink, 0.7), 1.4, 330.0 + k, false)
	# les feuilles
	for i in forms.size():
		var f: Dictionary = forms[i]
		var x := float(f["x"])
		if x < -FORM_SIZE.x or x > 832.0 + FORM_SIZE.x:
			continue
		_paint_form(Vector2(x, LANE_Y), f, i)
	# le tampon, au-dessus de la zone
	var down := 0.0 if Access.reduced_motion else _drop
	var base_y := 196.0 + down * 62.0
	Sketch.rrect(self, Rect2(TARGET_X - 14.0, base_y - 96.0, 28.0, 64.0), 8.0, Sketch.WOOD, ink, Access.line_w(2.2), 310.0)
	Sketch.circle(self, Vector2(TARGET_X, base_y - 104.0), 22.0, Sketch.WOOD_DARK, ink, Access.line_w(2.2), 311.0)
	Sketch.rrect(self, Rect2(TARGET_X - 58.0, base_y - 34.0, 116.0, 26.0), 6.0, Sketch.SLATE, ink, Access.line_w(2.2), 312.0)
	draw_rect(Rect2(TARGET_X - 52.0, base_y - 10.0, 104.0, 5.0), Color(Access.stamp_col, 0.85))
	if has_focus() and _kb and playing:
		Ui.focus_ring(self, Rect2(TARGET_X - 66.0, base_y - 130.0, 132.0, 128.0), 12.0)
	if finished:
		_paint_result()


func _paint_form(c: Vector2, f: Dictionary, i: int) -> void:
	var r := Rect2(c - FORM_SIZE * 0.5, FORM_SIZE)
	Sketch.rrect(self, r, 5.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.0), 340.0 + i, false)
	# lignes du formulaire, comme un vrai : un titre, des champs, une case
	var ink_l := Color(Sketch.INK, 0.4)
	draw_line(r.position + Vector2(14.0, 20.0), r.position + Vector2(70.0, 20.0), Color(Sketch.INK, 0.6), 3.0)
	for k in 5:
		var y := r.position.y + 42.0 + k * 16.0
		draw_line(Vector2(r.position.x + 14.0, y), Vector2(r.end.x - 14.0 - (k % 2) * 22.0, y), ink_l, 1.4)
	draw_rect(Rect2(r.end.x - 30.0, r.end.y - 28.0, 14.0, 14.0), ink_l, false, 1.4)
	# l'empreinte du tampon, là où il est tombé sur la feuille (décalée si le coup était en avance ou en retard)
	if float(f["q"]) >= 0.0:
		var off := float(f["off"])
		var angle := -0.06 - off * 0.004
		Sketch.stamp(self, "Vu", Vector2(c.x - off, c.y + 18.0), 22, Access.stamp_col, angle)


## Montant d'une récompense de mini-jeu, avec les icônes de monnaie : l'Éther, et la Pâte si elle n'est pas nulle.
static func reward_text(r: Dictionary) -> String:
	var s := "{ee} %s" % (r.get("ee", BigNum.zero()) as BigNum).format()
	var pn: BigNum = r.get("pn", BigNum.zero())
	if not pn.is_zero():
		s += "   {pn} %s" % pn.format()
	return s


func _paint_result() -> void:
	var box := RESULT
	Sketch.rrect(self, box, 10.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.4), 360.0)
	CurrencyIcons.text_fit(self, reward_text(reward), box.position.x + 150.0, box.position.y + 44.0, 30, 260.0, Access.ink_col)
	Sketch.stamp(self, _grade(), Vector2(box.end.x - 92.0, box.position.y + 34.0), 20, Access.stamp_col, -0.12)
	draw_multiline_string(Ui.body, Vector2(box.position.x + 18.0, box.position.y + 76.0), outcome_line(), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 36.0, 18, 2, Access.soft_col)


func _dashed_rect(r: Rect2, col: Color) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for s in 4:
		var a: Vector2 = pts[s]
		var b: Vector2 = pts[s + 1]
		var n := int(a.distance_to(b) / 14.0)
		for k in n:
			if k % 2 == 0:
				draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, 2.0)
