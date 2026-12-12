class_name Trailer
extends Control
## La bande-annonce d'une nouvelle partie (11 déc. 2026, demande de l'utilisateur : « un "trailer" tuto joué auto quand
## on lance une partie, un truc de 10-15 secondes qu'on peut passer si on le souhaite »).
##
## Elle se joue dans la vraie scène du jeu (main.tscn), sur une partie de démonstration jetable : une âme entre par la
## porte et dit ce qu'elle a perdu ; une main fantôme l'écoute, tient la poire, prend l'objet sur le tapis, achète le
## premier étage ; un stagiaire arrive. Variante par défaut : deux cartons façon bande-annonce (`cartons`), jamais une
## consigne ; l'autre est muette. Un clic n'importe où, une touche ou le petit bouton « Passer » l'arrêtent.
##
## Rien n'est enregistré pendant qu'elle passe. À la fin (ou passée) : la scène de démonstration disparaît, les petites
## mémoires partagées du décor sont remises comme avant (`_snapshot`), et la nouvelle partie démarre exactement comme
## sans elle : SaveManager.start_slot, puis main.tscn (l'intro, la première âme et son mot d'accueil).
##
## Mouvements réduits : même déroulé, même durée ; la main ne traverse pas l'écran, elle apparaît là où elle agit ; pas
## de fondu ; l'onde du geste ne s'étend pas (le stagiaire en nacelle reste chez lui, comme dans le jeu).
##
## Chemin : l'écran titre appelle `Trailer.route` ; un chargement va droit à la partie. Les tests qui instancient
## main.tscn ne la voient jamais.

signal finished(skipped: bool)

const SCENE := "res://scenes/trailer.tscn"
const GAME_SCENE := "res://scenes/main.tscn"

## Les cartons (variante « cartons »), ligne par ligne : le ton d'une bande-annonce, pas une consigne. Le premier ouvre,
## le second ferme ; entre les deux, le jeu ne s'arrête pas.
const CARDS := [
	["Dans un monde où même les morts perdent leurs clés…", "… un seul stagiaire peut les aider."],
	["Prochainement. Enfin, tout de suite."],
]
const CARD_FS := 34
const CARD_CPS := 40.0               # frappe des cartons (lettres par seconde)
const LINE_PAUSE := 0.3              # entre deux lignes d'un carton (s)
const CARD_HOLD := [1.0, 1.0]        # temps de lecture une fois le carton tapé (s) : on lit ~20 lettres par seconde

## La main fantôme (source : dev/styles/v3_src/main_fantome.py), image deux fois plus fine que le jeu. Le bout de
## l'index, son point d'action, est en HAND_TIP (pixels du jeu, dans l'image) : TIP dans main_fantome.py.
const HAND_PATH := "res://art/bande_annonce/main.png"
const HAND_SIZE := Vector2(108.0, 124.0)
const HAND_TIP := Vector2(30.0, 20.0)
const HAND_FROM := Vector2(700.0, 800.0)   # elle entre par le bas de l'écran
const RING_TIME := 0.45                    # l'onde d'un geste (s)

## La partie de démonstration : une âme déjà servie (ni intro ni mot d'accueil), de quoi acheter le sous-sol (56 {ee})
## une fois l'âme servie (+2), les notes de service du début déjà parues.
const DEMO_EE := 55.0
const DEMO_EVENTS: Array[String] = ["start", "floor_0"]
## L'âme : le facteur (Espoir), qui a perdu sa clé.
const SOUL := {"emotion": 3, "perso": "facteur", "seed": 404, "item": 6}
const KEY_STOP := 560.0              # où la clé s'arrête sur le tapis (abscisse de son milieu, écran)
const HOLD_TIME := 1.6              # temps d'appui visé sur la poire (s) : la clé part de KEY_STOP + vitesse × ce temps
const SANDBOX_PATH := "user://bande_annonce.json"   # jamais écrit : la sauvegarde automatique est coupée

## Variante : les cartons `CARDS` (vrai, choix par défaut) ou bande-annonce muette (faux). À régler avant la scène.
static var cartons: bool = true
## Faux : une nouvelle partie démarre directement, comme avant le 11 déc. 2026.
static var enabled: bool = true
static var _slot: int = 0

## Faux (tests) : à la fin, la partie est démarrée mais la scène du jeu n'est pas ouverte.
var go_to_game: bool = true

enum Step { CARD, PAPER_OUT, SOUL_IN, TAP_SOUL, LISTEN, TO_PEAR, PRESS, TO_KEY, TAP_KEY, CHEER, TO_FLOOR, TAP_FLOOR,
	CREW, PAPER_IN }

var _main: Control
var _counter: Counter
var _key: ItemView
var _hand: TextureRect
var _ring: Control
var _card: Control
var _skip_button: PaperButton
var _card_lines: Array[String] = []  # les lignes du carton à l'écran, la dernière en cours de frappe (vide : aucun)
var _typer := Typewriter.new()
var _paper_k: float = 1.0            # opacité du papier des cartons (1 : il couvre tout)
var _plan: Array = []                # [[Step, argument], …]
var _step: int = -1
var _t: float = 0.0                  # temps passé dans l'étape (s)
var _phase: int = 0                  # sous-étape d'un carton
var _phase_t: float = 0.0
var _acted: bool = false             # le geste de l'étape a eu lieu
var _hand_from := Vector2.ZERO       # d'où part la main (bout de l'index, écran)
var _hand_tip := Vector2.ZERO        # où est le bout de l'index
var _ring_t: float = -1.0
var _ring_at := Vector2.ZERO
var _key_x: float = 0.0              # milieu de la clé à l'image précédente (vitesse du tapis)
var _ending: bool = false
var _skipped: bool = false
var _saved: Dictionary = {}


## Ce que l'écran titre ouvre pour démarrer la partie de l'emplacement `n` : une nouvelle partie passe d'abord par la
## bande-annonce, qui la démarre à sa fin ; un chargement démarre tout de suite, comme avant.
static func route(n: int, new_game: bool) -> String:
	if new_game and enabled:
		_slot = n
		return SCENE
	SaveManager.start_slot(n, new_game)
	return GAME_SCENE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snapshot()
	_sandbox()
	_main = load(GAME_SCENE).instantiate()
	_main.process_mode = Node.PROCESS_MODE_DISABLED   # figé sous le premier carton (ou le papier) jusqu'au départ
	add_child(_main)
	for c in _main.get_children():
		if c is Counter:
			_counter = c
	for v: ItemView in _counter.belt_items:
		if v.visible and v.item_id == int(SOUL["item"]):
			_key = v
	# la clé attend à droite sur le tapis : la tenue de la poire l'amène à KEY_STOP
	_counter.belt_place(int(SOUL["item"]), KEY_STOP + Game.belt_max_speed() * HOLD_TIME)
	_build_overlay()
	var demo := [[Step.SOUL_IN], [Step.TAP_SOUL], [Step.LISTEN], [Step.TO_PEAR], [Step.PRESS], [Step.TO_KEY],
		[Step.TAP_KEY], [Step.CHEER], [Step.TO_FLOOR], [Step.TAP_FLOOR]]
	# (CREW : le temps de voir le stagiaire, parti à CHEER, accrocher l'horloge au mur)
	if cartons:
		_plan = [[Step.CARD, 0]] + demo + [[Step.CREW, 1.75], [Step.CARD, 1]]
	else:
		_plan = [[Step.PAPER_OUT]] + demo + [[Step.CREW, 2.85], [Step.PAPER_IN]]
	_hand_tip = HAND_FROM
	_next()


# ---------------------------------------------------------------- la partie de démonstration

## Ce que la bande-annonce va toucher et qui survit à la scène du jeu : remis tel quel à la fin (`_restore`).
## (Background : l'heure ; OfficeCrew : le journal, le dernier geste, le tirage ; SpiritView : les âmes récentes ; ClockCat :
## caresse et toilette.)
func _snapshot() -> void:
	_saved = {
		"path": SaveManager.save_path, "phase": Background.phase, "forced": Background.forced_phase,
		"tint": Background.room_tint, "lamp": Background.lamp_on, "night": Background.night_k, "dawn": Background.dawn_k,
		"journal": OfficeCrew.journal.duplicate(), "heard": OfficeCrew.heard.duplicate(), "last": OfficeCrew._last,
		"rng": OfficeCrew._rng.state, "recent": SpiritView._recent.duplicate(),
		"pet": ClockCat._pet_t0, "groom": ClockCat._groom_t0, "calm": ClockCat._groom_calm,
	}


func _restore() -> void:
	SaveManager.save_path = String(_saved["path"])
	Background.phase = float(_saved["phase"])
	Background.forced_phase = float(_saved["forced"])
	Background.room_tint = _saved["tint"]
	Background.lamp_on = float(_saved["lamp"])
	Background.night_k = float(_saved["night"])
	Background.dawn_k = float(_saved["dawn"])
	OfficeCrew.journal = _saved["journal"]
	OfficeCrew.heard = _saved["heard"]
	OfficeCrew._last = String(_saved["last"])
	OfficeCrew._rng.state = int(_saved["rng"])
	SpiritView._recent = _saved["recent"]
	ClockCat._pet_t0 = float(_saved["pet"])
	ClockCat._groom_t0 = float(_saved["groom"])
	ClockCat._groom_calm = bool(_saved["calm"])
	Counter.staged = {}
	DecorPieces.reset()   # [decor] ni pièce en cours de pose, ni mode démonstration : la partie repart de sa liste


## Une partie jetable, jamais enregistrée : la sauvegarde automatique est coupée et pointe ailleurs que les emplacements.
func _sandbox() -> void:
	SaveManager.autosave_enabled = false
	SaveManager.save_path = SANDBOX_PATH
	SaveManager.away_seconds = 0.0
	SaveManager.last_refund = {}
	Game.from_dict({})
	Game.ee = BigNum.from_float(DEMO_EE)
	Game.souls_served = 1
	Game.events_fired = DEMO_EVENTS.duplicate()
	Narrator.reset()   # (aucune note en attente d'une partie précédente)
	Background.forced_phase = DecorData.CYCLE_START   # le décor du début d'une partie, quelle que soit l'heure
	DecorPieces.demo = true   # [decor] la pièce du début d'une partie, presque vide ; rien n'y arrive de soi-même
	var soul := SOUL.duplicate()
	soul["clue_sd"] = _short_clue_seed(int(SOUL["item"]))
	Counter.staged = soul


## La graine qui donne à l'âme son indice vague le plus court, le plus vite lu (Counter._give_clue tire
## ClueData.clue(objet, 1, graine + 977)).
static func _short_clue_seed(item: int) -> int:
	var best := 0
	var best_len := 1 << 30
	for sd in 64:
		var n := ClueData.clue(item, 1, sd + 977).length()
		if n > 0 and n < best_len:
			best = sd
			best_len = n
	return best


# ---------------------------------------------------------------- l'habillage : main, onde, cartons, « Passer »

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 70   # au-dessus du jeu, sous son grain de papier (80) : les cartons ont le grain du jeu
	add_child(layer)
	# rien du jeu ne réagit au survol ni au clic pendant la bande-annonce
	var catcher := Control.new()
	catcher.size = Vector2(1280.0, 720.0)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(catcher)
	_ring = Control.new()
	_ring.size = Vector2(1280.0, 720.0)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_paint_ring)
	layer.add_child(_ring)
	_hand = TextureRect.new()
	_hand.texture = load(HAND_PATH)
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.stretch_mode = TextureRect.STRETCH_SCALE
	_hand.size = HAND_SIZE
	_hand.pivot_offset = HAND_TIP
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.modulate.a = 0.0
	layer.add_child(_hand)
	_card = Control.new()
	_card.size = Vector2(1280.0, 720.0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint_card)
	layer.add_child(_card)
	_skip_button = PaperButton.new("Passer")
	_skip_button.font_size = 17
	_skip_button.custom_minimum_size = Vector2(96.0, 40.0)
	_skip_button.size = Vector2(96.0, 40.0)
	_skip_button.position = Vector2(1170.0, 668.0)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(skip)
	layer.add_child(_skip_button)


func _paint_card() -> void:
	if _paper_k <= 0.0:
		return
	_card.draw_rect(Rect2(Vector2.ZERO, _card.size), Color(Sketch.PAPER, _paper_k))
	if _card_lines.is_empty():
		return
	# toutes les lignes du carton ont leur place dès le début (centrées sur leur texte entier) : rien ne glisse pendant
	# la frappe ; la dernière ligne parue est celle qu'on tape
	var i_card := _card_index()
	var all: Array = CARDS[i_card] if i_card >= 0 else _card_lines
	var rows: Array[String] = []
	for line: String in all:
		rows.append_array(Typewriter.wrap(Ui.title, line, CARD_FS, 1040.0))
	var y := 360.0 - (rows.size() - 1) * 26.0 + CARD_FS * 0.35
	var ink := Color(Access.ink_col, _paper_k)
	var row := 0
	for li in _card_lines.size():
		var typing := li == _card_lines.size() - 1 and not _typer.done
		var left := _typer.shown if li == _card_lines.size() - 1 else 1 << 20
		for part in Typewriter.wrap(Ui.title, _card_lines[li], CARD_FS, 1040.0):
			var w := Ui.title.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, CARD_FS).x
			var x := (1280.0 - w) * 0.5
			var shown := part.substr(0, clampi(left, 0, part.length()))
			Sketch.title(_card, shown, Vector2(x, y + row * 52.0), CARD_FS, ink)
			if typing and left >= 0 and left <= part.length():
				var sw := Ui.title.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, CARD_FS).x
				_card.draw_rect(Rect2(x + 3.0 + sw, y + row * 52.0 - CARD_FS * 0.8, 3.0, CARD_FS), Color(Access.ink_col, 0.6 * _paper_k))
			left -= part.length() + 1
			row += 1


## Le carton dont les lignes sont à l'écran (-1 : aucun).
func _card_index() -> int:
	if _card_lines.is_empty():
		return -1
	for i in CARDS.size():
		if (CARDS[i] as Array).has(_card_lines[0]):
			return i
	return -1


## L'onde d'un geste : un cercle clair cerné d'encre qui s'élargit et s'efface (mouvements réduits : il ne grandit pas).
func _paint_ring() -> void:
	if _ring_t < 0.0:
		return
	var u := clampf(_ring_t / RING_TIME, 0.0, 1.0)
	var r := 16.0 if Access.reduced_motion else lerpf(7.0, 26.0, 1.0 - (1.0 - u) * (1.0 - u))
	var a := 1.0 - u
	_ring.draw_arc(_ring_at, r, 0.0, TAU, 40, Color(Sketch.WHITE, 0.85 * a), 4.0, true)
	_ring.draw_arc(_ring_at, r, 0.0, TAU, 40, Color(Sketch.INK, 0.55 * a), 1.6, true)


# ---------------------------------------------------------------- le déroulé

func _process(delta: float) -> void:
	_typer.tick(delta)
	if _ring_t >= 0.0:
		_ring_t += delta
		if _ring_t > RING_TIME:
			_ring_t = -1.0
		_ring.queue_redraw()
	_card.queue_redraw()
	if _ending:
		return
	_t += delta
	if _run(delta):
		_next()
	_hand.position = _hand_tip - HAND_TIP


func _next() -> void:
	_step += 1
	_t = 0.0
	_phase = 0
	_phase_t = 0.0
	_acted = false
	_hand_from = _hand_tip
	if _step >= _plan.size():
		_finish(false)


## L'étape en cours ; vrai quand elle est finie.
func _run(delta: float) -> bool:
	var s: Array = _plan[_step]
	match int(s[0]):
		Step.CARD:
			return _card_step(int(s[1]), delta)
		Step.PAPER_OUT:
			# muette : le papier s'efface sur le jeu, qui démarre
			if _t >= 0.25:
				_freeze(false)
				_paper_k = 1.0 - _fade_k(_t - 0.25, 0.45)
			return _t >= 0.7
		Step.SOUL_IN:
			# l'âme entre par la porte ; la main arrive du bas de l'écran et la rejoint quand elle est posée
			_freeze(false)
			var arrived := _glide(_soul_point(), 0.2, 0.75)
			return (arrived and _counter.state == Counter.State.WAITING) or _t > 3.0
		Step.TAP_SOUL:
			return _tap(func() -> void: _counter.spirit.pressed.emit())
		Step.LISTEN:
			return _t >= 0.9   # (son indice se tape en 1,3 s : la main part vers la poire avant la fin, la bulle reste)
		Step.TO_PEAR:
			return _glide(_counter.get_global_transform() * Counter.BUTTON_CENTER, 0.0, 0.55)
		Step.PRESS:
			return _press(delta)
		Step.TO_KEY:
			var x := _key_center_x()
			var still := absf(x - _key_x) < 0.05
			_key_x = x
			return (_glide(_key_point(), 0.0, 0.45) and still) or _t > 1.6
		Step.TAP_KEY:
			return _tap(func() -> void: _key.pressed.emit())
		Step.CHEER:
			if not _acted:
				_acted = true
				# [decor] la pièce de démonstration est nue (DecorPieces) : un stagiaire descend en nacelle accrocher la
				# première pièce du décor, l'horloge (1,3 s de descente, 1 s de marteau) ; elle paraît juste après l'achat
				OfficeCrew.place_now("horloge", true)
			return _t >= 0.45
		Step.TO_FLOOR:
			if not _acted:
				_acted = true
				_quiet_buy_line()
			return _glide(_floor_point(), 0.0, 0.65)
		Step.TAP_FLOOR:
			return _tap(_buy)
		Step.CREW:
			# la main s'efface (la liste des étages vient de bouger sous son doigt) ; on regarde le stagiaire accrocher l'horloge
			_hand.modulate.a = 1.0 - _fade_k(_t, 0.3)
			return _t >= float(s[1])
		Step.PAPER_IN:
			_paper_k = _fade_k(_t, 0.6)
			return _t >= 0.6
	return true


## Un carton : le papier couvre le jeu (fondu, sauf le premier qui est là d'emblée), ses lignes se tapent l'une après
## l'autre, on les lit, puis le papier s'efface sur le jeu qui reprend. Le dernier reste : la partie démarre derrière.
func _card_step(i: int, delta: float) -> bool:
	var lines: Array = CARDS[i]
	match _phase:
		0:
			_paper_k = maxf(_paper_k, _fade_k(_t, 0.25))
			if _paper_k >= 1.0:
				_freeze(true)
				_card_lines = [String(lines[0])]
				_typer.start(_card_lines[0], 0.1, CARD_CPS, lines.size() == 1 and i == CARDS.size() - 1)
				_phase = 1
		1:
			if _typer.done:
				_phase_t += delta
				if _card_lines.size() < lines.size() and _phase_t >= LINE_PAUSE:
					var next := String(lines[_card_lines.size()])
					_card_lines.append(next)
					_typer.start(next, 0.0, CARD_CPS, _card_lines.size() == lines.size() and i == CARDS.size() - 1)
					_phase_t = 0.0
				elif _card_lines.size() >= lines.size():
					_phase = 2
					_phase_t = 0.0
		2:
			_phase_t += delta
			if _phase_t >= float(CARD_HOLD[i]):
				if i == CARDS.size() - 1:
					return true
				_freeze(false)
				_phase = 3
				_phase_t = 0.0
		3:
			_phase_t += delta
			_paper_k = 1.0 - _fade_k(_phase_t, 0.3)
			if _paper_k <= 0.0:
				_card_lines = []
				return true
	return false


## La main tient la poire : le tapis avance. Elle lâche quand la clé, sur sa lancée, s'arrêtera à KEY_STOP.
func _press(delta: float) -> bool:
	if not _acted:
		_acted = true
		_counter.demo_hold = true
		_ring_start()
		_key_x = _key_center_x()
	_hand.scale = Vector2.ONE * (1.0 if Access.reduced_motion else 0.9)
	var x := _key_center_x()
	var v := (_key_x - x) / maxf(delta, 0.001)
	_key_x = x
	var stop := x - v / maxf(Game.belt_accel_rate(), 0.1)   # le tapis ralentit d'un facteur constant par seconde
	if (_t > 0.5 and stop <= KEY_STOP) or _t > 2.8:
		_counter.demo_hold = false
		_hand.scale = Vector2.ONE
		return true
	return false


## La main va de là où elle est à `to` en `dur` s, après `wait` s. Mouvements réduits : elle n'est pas là pendant le
## trajet, elle apparaît à l'arrivée. Vrai une fois arrivée.
func _glide(to: Vector2, wait: float, dur: float) -> bool:
	var u := clampf((_t - wait) / dur, 0.0, 1.0)
	if Access.reduced_motion:
		_hand_tip = to
		_hand.modulate.a = 1.0 if u >= 1.0 else 0.0
	else:
		_hand_tip = _hand_from.lerp(to, smoothstep(0.0, 1.0, u))
		_hand.modulate.a = maxf(_hand.modulate.a, clampf((_t - wait) / 0.2, 0.0, 1.0))
	return u >= 1.0


## Un geste : la main se tasse sur le bout de l'index, l'onde part du doigt et `act` a lieu au contact. Vrai à la fin.
func _tap(act: Callable) -> bool:
	const DOWN := 0.1
	const END := 0.26
	if not _acted and _t >= DOWN:
		_acted = true
		_ring_start()
		act.call()
	var squash := 0.0 if Access.reduced_motion else 0.12 * sin(PI * clampf(_t / END, 0.0, 1.0))
	_hand.scale = Vector2.ONE * (1.0 - squash)
	if _t >= END:
		_hand.scale = Vector2.ONE
		return true
	return false


func _ring_start() -> void:
	_ring_t = 0.0
	_ring_at = _hand_tip


## Le jeu de démonstration s'arrête net (sous un carton) ou repart.
func _freeze(on: bool) -> void:
	_main.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## Part d'un fondu de `dur` s au temps `t` (0..1) ; mouvements réduits : tout ou rien.
func _fade_k(t: float, dur: float) -> float:
	var d := Access.dur(dur)
	if d <= 0.0:
		return 1.0 if t >= 0.0 else 0.0
	return clampf(t / d, 0.0, 1.0)


# ---------------------------------------------------------------- où agit la main (écran)

func _soul_point() -> Vector2:
	var sp := _counter.spirit
	return sp.get_global_transform() * sp.click_rect().get_center()


func _key_center_x() -> float:
	return _key.get_global_rect().get_center().x


func _key_point() -> Vector2:
	var g: Vector3 = Counter.ItemFlight.grip_in(_key)   # le point de prise de l'objet (celui de la pince)
	return _key.get_global_transform() * Vector2(g.x, g.y)


func _floor_row() -> FloorRow:
	for n in _main.find_children("*", "FloorRow", true, false):
		if (n as FloorRow).index == 0:
			return n
	return null


func _floor_point() -> Vector2:
	var row := _floor_row()
	return row.get_global_transform() * FloorRow.BTN.get_center() if row != null else Vector2(1179.0, 277.0)


## La réplique d'achat du jeu part de la souris (main.gd) : ici, c'est la main fantôme qui achète, elle partira d'elle.
func _quiet_buy_line() -> void:
	for c: Dictionary in Game.floor_bought.get_connections():
		var cb: Callable = c["callable"]
		if cb.get_object() == _main:
			Game.floor_bought.disconnect(cb)


## L'achat du sous-sol, comme un clic sur son bouton (FloorRow._gui_input), et sa réplique au bout du doigt.
func _buy() -> void:
	if Game.buy(0, Game.buy_count(0)):
		Audio.sfx("buy")
		if _main.has_method("_float_at") and not FlavorData.BUY_LINES.is_empty():
			_main.call("_float_at", String(FlavorData.BUY_LINES.pick_random()), _hand_tip + Vector2(-90.0, -20.0))


# ---------------------------------------------------------------- passer, finir

## Un clic n'importe où ou une touche passe la bande-annonce (F11 garde son plein écran). Pendant que le papier revient,
## les clics et les touches s'arrêtent encore ici : le jeu de démonstration n'entend plus rien (Échap y ouvrirait la
## pause, qui figerait tout derrière le papier).
func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	var k := event as InputEventKey
	var click := (mb != null and mb.pressed
		and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE])
	var key := (k != null and k.pressed and not k.echo
		and k.keycode not in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_F11])
	if click or key:
		get_viewport().set_input_as_handled()
		skip()   # (déjà en train de finir : rien de plus)


## Passe la bande-annonce : le papier recouvre le jeu, puis la partie démarre.
func skip() -> void:
	if not _ending:
		Audio.sfx("paper")   # le papier revient sur le bureau
	_finish(true)


func _finish(skipped: bool) -> void:
	if _ending:
		return
	_ending = true
	_skipped = skipped
	var fade := Access.dur(0.25) * (1.0 - _paper_k)
	if fade <= 0.0:
		_close()
		return
	var tw := create_tween()
	tw.tween_property(self, "_paper_k", 1.0, fade)
	tw.tween_callback(_close)


## La scène de démonstration disparaît, tout ce qu'elle a touché est remis, la nouvelle partie démarre comme avant.
func _close() -> void:
	set_process(false)
	set_process_input(false)
	_counter.demo_hold = false
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	remove_child(_main)
	_main.queue_free()
	Audio.voice_end()
	Audio.belt_loop(false, 0.0)
	_restore()
	if _slot >= 1:
		SaveManager.start_slot(_slot, true)
	else:
		Game.from_dict({})   # (scène ouverte seule, sans emplacement : rien ne s'enregistrera)
	finished.emit(_skipped)
	if go_to_game:
		get_tree().change_scene_to_file(GAME_SCENE)
	else:
		queue_free()
