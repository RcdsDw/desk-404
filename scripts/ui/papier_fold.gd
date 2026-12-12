class_name PapierFold
extends Control
## Le registre qui se replie (choix de l'utilisateur, 11 déc. 2026, 15 h 30 : « la languette avec le repli automatique,
## languette redessinée ») : la colonne de droite se range toute seule quand on joue dans la pièce, et il en reste une
## languette (PapierLanguette) au bord droit de l'écran ; la pièce continue derrière (le coin, RoomCorner, dessiné par
## Background quand `Background.corner_shown` est vrai).
##
## Montage : main.gd appelle `attach` une fois la colonne construite. Le nœud prend la place de la colonne dans main et
## en adopte les nœuds (fond, onglets du haut et du bas, bouton Menu, lot d'achat, les deux listes), dans le même ordre,
## sous `sheet` : le glissement déplace ce seul nœud, rien n'est redessiné. Ouvert, tout est exactement à sa place
## d'avant.
##
## Règles (A-FAIRE §1) :
##  - il se replie après un geste de jeu dans la pièce (un clic à gauche de x 880 : la poire, le tapis, l'âme, le
##    bureau… ; Espace ou → pour le tapis), FOLD_DELAY plus tard (le temps de voir si le geste ouvre un écran) ; un clic
##    sur un écran plein, le menu pause, l'introduction ou la fin n'en est pas un (`_covered`) ;
##  - il revient quand la souris reste OPEN_DWELL au bord droit de l'écran ou sur la languette, d'un clic sur la
##    languette, quand le focus du clavier entre dans le registre, à un raccourci de la colonne (1, 2, X), et chaque
##    fois qu'un écran plein s'ouvre (ses onglets du bas disent où l'on est) ; il reste alors ouvert jusqu'au geste de
##    jeu suivant (pas de va-et-vient : rouvert, il tient au moins MIN_OPEN) ;
##  - jamais pendant un achat ou une infobulle : pas de repli tant que la souris est sur le registre, qu'un bouton y est
##    tenu, qu'une infobulle est ouverte, que le clavier y navigue (`blocker`) ; un repli empêché attend au plus
##    PENDING_MAX, puis il faut un nouveau geste ;
##  - un joueur neuf découvre le registre : rien ne se replie avant le premier achat du Guichet d'Accueil (`armed`) ;
##  - réglage « Registre toujours ouvert » (`always_open`, Réglages, sauvegardé dans user://settings.cfg avec les
##    volumes ; par défaut le repli est actif) ;
##  - mouvements réduits : pas de glissement, un fondu enchaîné très court (FADE_T) ;
##  - sons « registre_replie » et « registre_ouvre », jamais plus rapprochés que SOUND_GAP (pas d'empilement).
## Background.corner_shown : vrai dès que le registre commence à se replier, faux quand il est de nouveau tout ouvert
## (écrit seulement à ces changements ; remis à faux si la scène part pendant qu'il est replié).

const SCENE_X := 880.0          # la pièce : un clic à gauche de cette ligne est un geste de jeu
const EDGE_X := Papier.EDGE_X   # le trait qui sépare la pièce du registre (il part avec lui)
const DX := 1280.0 - EDGE_X     # la course : replié, le bord du registre est au bord droit de l'écran
const EDGE_PX := 6.0            # la bande du bord droit de l'écran qui rappelle le registre
const FOLD_DELAY := 0.3         # entre le geste et le début du repli (s)
const PENDING_MAX := 1.5        # un repli empêché attend au plus ce temps après le geste (s)
const MIN_OPEN := 0.8           # rouvert, il tient au moins ce temps (s)
const OPEN_DWELL := 0.12        # la souris reste ce temps au bord ou sur la languette avant qu'il revienne (s)
const OUT_T := 0.32             # durée du repli (s)
const IN_T := 0.24              # durée du retour (s)
const FADE_T := 0.16            # mouvements réduits : le fondu enchaîné entier (s)
const SOUND_GAP := 0.35         # deux sons du registre jamais plus rapprochés (s)
const SETTINGS_SECTION := "registre"
const SETTINGS_KEY := "toujours_ouvert"

## Réglage « Registre toujours ouvert » : vrai, il ne se replie jamais. Lu une fois (`load_settings`), écrit par
## `set_always_open` (les Réglages).
static var always_open: bool = false
## Fichier des réglages : celui des volumes (Audio garde les autres sections, et nous les siennes). Les tests le
## détournent.
static var settings_path: String = "user://settings.cfg"
static var _loaded: bool = false

var main: Control
var sheet: Control              # la colonne : tout ce qui glisse, sauf la languette
var tab: PapierLanguette        # la languette (enfant direct : son fondu ne touche pas la colonne)
var edge: DrawLayer             # le trait de séparation, qui part avec le registre
var target: float = 0.0         # 0 : ouvert ; 1 : replié
var _u: float = 0.0             # avancement (linéaire) de 0 ouvert à 1 replié
var _clock: float = 0.0
var _gesture_t: float = -1.0    # instant du geste de jeu qui attend son repli (-1 : aucun)
var _gesture_key: bool = false  # ce geste venait du clavier
var _open_t: float = 100.0      # temps depuis le dernier retour
var _edge_t: float = 0.0        # temps passé au bord droit ou sur la languette
var _held: bool = false         # un bouton de la souris est tenu, pris sur le registre
var _mouse_in: bool = true      # la souris est dans la fenêtre
var _mouse_pos := Vector2(-1.0, -1.0)   # dernière position de la souris, prise aux événements (x < 0 : inconnue)
var _want_reveal: bool = false  # focus entré, raccourci, clic sur la languette : il revient
var _corner: bool = false       # ce que nous avons écrit dans Background.corner_shown
var _corner_off_t: float = -10.0
var _last_sound: float = -10.0
var _overlays: Dictionary = {}
var _shortcuts: Dictionary = {}   # main.SHORTCUTS : touche -> action


## Pose le repli dans la scène principale `m` : à appeler une fois la colonne construite (onglets du bas compris).
static func attach(m: Control) -> PapierFold:
	if Ui.tiroirs:
		return null   # le prototype « Tiroirs » (éteint) garde sa colonne fixe
	load_settings()
	var f := PapierFold.new()
	f.main = m
	f._adopt()
	return f


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280.0, 720.0)
	# il glisse aussi pendant la pause (les Réglages ouverts depuis le menu le rappellent) ; la colonne, elle, reste
	# figée comme le reste du jeu (`sheet`, ci-dessous)
	process_mode = Node.PROCESS_MODE_ALWAYS
	sheet = Control.new()
	sheet.name = "Colonne"
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.size = size
	sheet.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sheet)


## Prend la place de la colonne dans main et en adopte les nœuds, dans leur ordre.
func _adopt() -> void:
	name = "Registre"
	var nodes: Array[Node] = []
	var back: Variant = main.get("_tiroirs_back")
	if back is Node and (back as Node).get_parent() != null and (back as Node).get_parent() != main:
		nodes.append((back as Node).get_parent())   # PapierColumn (son fond)
	for key: String in ["_floor_scroll", "_upgrade_scroll", "_menu_button"]:
		var n: Variant = main.get(key)
		if n is Node:
			nodes.append(n)
	for d: String in ["_tab_buttons", "_nav"]:
		for n: Variant in (main.get(d) as Dictionary).values():
			nodes.append(n)
	for n: Variant in main.get("_amount_buttons"):
		nodes.append(n)
	var at := main.get_child_count()
	for n: Node in nodes:
		if n.get_parent() == main:
			at = mini(at, n.get_index())
	main.add_child(self)
	main.move_child(self, at)
	for c: Node in main.get_children():   # dans l'ordre de main : les plans restent ceux d'avant
		if nodes.has(c):
			c.reparent(sheet, false)
	# la languette, collée au bord gauche de la colonne ; puis le trait de ce bord, qui passe sur elle
	tab = PapierLanguette.new()
	tab.main = main
	tab.position = Vector2(EDGE_X - PapierLanguette.W, 0.0)
	tab.visible = false
	tab.pressed.connect(_on_tab_pressed)
	add_child(tab)
	edge = DrawLayer.new(_paint_edge)
	edge.size = Vector2(12.0, 720.0)
	edge.position = Vector2(EDGE_X - 6.0, 0.0)
	edge.visible = false
	add_child(edge)
	var consts: Dictionary = main.get_script().get_script_constant_map() if main.get_script() != null else {}
	_shortcuts = consts.get("SHORTCUTS", {})


func _ready() -> void:
	_overlays = main.get("_overlays") if main != null else {}
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	var w := get_window()
	if w != null:
		w.mouse_entered.connect(_on_mouse_entered)
		w.mouse_exited.connect(_on_mouse_exited)
		w.focus_exited.connect(_on_window_focus_out)


func _on_mouse_entered() -> void:
	_mouse_in = true


func _on_mouse_exited() -> void:
	_mouse_in = false


func _on_window_focus_out() -> void:
	_held = false


func _on_tab_pressed() -> void:
	_want_reveal = true


func _exit_tree() -> void:
	if _corner:   # la scène part pendant qu'il est replié : le coin ne reste pas montré pour la suivante
		Background.corner_shown = false
		_corner = false


# ---------------------------------------------------------------- réglage « toujours ouvert »

static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(settings_path) == OK:
		always_open = bool(cf.get_value(SETTINGS_SECTION, SETTINGS_KEY, false))


## Le réglage des Réglages : enregistré aussitôt, avec les autres (les sections déjà là sont gardées).
static func set_always_open(on: bool) -> void:
	always_open = on
	_loaded = true
	var cf := ConfigFile.new()
	cf.load(settings_path)
	cf.set_value(SETTINGS_SECTION, SETTINGS_KEY, on)
	cf.save(settings_path)


## Relit le fichier (tests : après avoir changé `settings_path`).
static func reload_settings() -> void:
	_loaded = false
	always_open = false
	load_settings()


# ---------------------------------------------------------------- l'état

## Un joueur neuf découvre le registre : il ne se replie qu'une fois le Guichet d'Accueil acheté (une première fois,
## dans cette partie : la réincarnation ne le réapprend pas).
static func armed() -> bool:
	return Game.events_fired.has("floor_0") or (Game.levels.size() > 0 and Game.levels[0] > 0) or Game.prestige_count > 0


## Avancement du repli, 0 (ouvert) … 1 (replié).
func progress() -> float:
	return _u


## Vrai une fois le registre tout replié.
func is_folded() -> bool:
	return target >= 1.0 and _u >= 1.0


## Vrai quand il est tout ouvert, et le reste.
func is_open() -> bool:
	return target <= 0.0 and _u <= 0.0


## Le jeu de démonstration figé (bande-annonce) ou la scène pas encore posée : le repli ne fait rien.
func _live() -> bool:
	return main != null and is_inside_tree() and main.process_mode != Node.PROCESS_MODE_DISABLED


## Ce qui empêche de le replier maintenant ("" : rien). Lu au moment de commencer un repli.
func blocker() -> String:
	if always_open:
		return "réglage"
	if not armed():
		return "premier achat"
	if _screen_open():
		return "écran"
	if _paused():
		return "pause"
	if _open_t < MIN_OPEN:
		return "tout juste rouvert"
	if _held:
		return "achat tenu"
	if _mouse_on_registre():
		return "souris sur le registre"
	if tooltip_open():
		return "infobulle"
	if _gesture_key and _focus_inside():
		return "clavier dans le registre"
	return ""


## Ce qui le fait revenir tout de suite ("" : rien).
func _reveal_reason() -> String:
	if always_open:
		return "réglage"
	if not armed():
		return "premier achat"
	if _screen_open():
		return "écran"
	if _want_reveal:
		return "demandé"
	return ""


## Un écran plein est ouvert (et ne se referme pas) : ses onglets du bas disent lequel.
func _screen_open() -> bool:
	for k: String in _overlays:
		var o: Overlay = _overlays[k]
		if is_instance_valid(o) and o.visible and not o.is_closing():
			return true
	return false


## Le menu pause, le récapitulatif, l'introduction ou la fin couvrent le jeu : on ne touche à rien.
func _paused() -> bool:
	if get_tree().paused:
		return true
	for c: Node in main.get_children():
		if c is Intro or c is EndingView:
			return true
		if (c is PauseMenu or c is RecapView) and (c as Control).visible:
			return true
	return false


## Bord gauche de ce qu'on voit du registre (la languette comprise quand elle est là).
func left_x() -> float:
	var x := EDGE_X + position.x
	if tab.visible:
		x -= PapierLanguette.W
	return minf(x, SCENE_X) if _u <= 0.0 else x


func _mouse_on_registre() -> bool:
	if not _mouse_in or _mouse_pos.x < 0.0:
		return false
	var mp := _mouse_pos
	return mp.x >= left_x() and mp.x <= 1280.0 and mp.y >= 0.0 and mp.y <= 720.0


## Une infobulle est ouverte : Godot la pose (une fenêtre « TooltipPanel ») sous le contrôle survolé.
func tooltip_open() -> bool:
	var h := get_viewport().gui_get_hovered_control()
	if h == null:
		return false
	for c: Node in h.get_children(true):
		if c is Window and (c as Window).visible and (c as Window).theme_type_variation == &"TooltipPanel":
			return true
	return false


func _focus_inside() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f != null and sheet.is_ancestor_of(f)


# ---------------------------------------------------------------- les gestes

func _input(event: InputEvent) -> void:
	var me := event as InputEventMouse
	if me != null:
		_mouse_pos = me.position   # (aux coordonnées du jeu, 1280 × 720, quelle que soit la fenêtre)
	if not _live():
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if not mb.pressed:
			_held = false
		elif mb.position.x >= left_x():
			_held = true   # sur le registre (ou sa languette) : un achat, un onglet…
		elif not _covered():
			game_gesture(false)
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_SPACE or k.keycode == KEY_RIGHT:
		if not Ui.kb_busy() and not _covered():
			game_gesture(true)
	elif not (k.ctrl_pressed or k.alt_pressed or k.meta_pressed) and main.has_method("_shortcut_key"):
		# 1, 2 (onglets du haut) et X (lot d'achat) agissent sur le registre : il revient
		var action := String(_shortcuts.get(int(main.call("_shortcut_key", k)), ""))
		if action.begins_with("tab:") or action == "amount":
			_want_reveal = true


## Un écran plein, la pause, l'introduction ou la fin couvrent la pièce : un clic à gauche n'est pas un geste de jeu
## (« Fermer » d'un écran, le menu pause…), il n'y a rien à replier ensuite.
func _covered() -> bool:
	return _screen_open() or _paused()


## Un geste de jeu dans la pièce (`key` : au clavier) : le registre se repliera FOLD_DELAY plus tard, si rien ne
## l'empêche à ce moment-là.
func game_gesture(key: bool = false) -> void:
	_gesture_t = _clock
	_gesture_key = key


func _on_focus_changed(node: Control) -> void:
	if node != null and sheet.is_ancestor_of(node):
		_want_reveal = true   # le clavier entre dans le registre


## Fait revenir le registre (tests, et les demandes ci-dessus).
func reveal() -> void:
	_want_reveal = true
	if _live():
		_step(0.0)


# ---------------------------------------------------------------- chaque image

func _process(delta: float) -> void:
	if not _live():
		return
	_step(delta)


func _step(delta: float) -> void:
	_clock += delta
	if target <= 0.0:
		_open_t += delta
	var why := _reveal_reason()
	_want_reveal = false
	if why != "":
		_gesture_t = -1.0
		_set_target(0.0)
	elif _gesture_t >= 0.0 and target <= 0.0:
		var age := _clock - _gesture_t
		if age >= FOLD_DELAY:
			if blocker() == "":
				_gesture_t = -1.0
				if not _gesture_key and _focus_inside():
					get_viewport().gui_release_focus()   # on joue dans la pièce : le registre lâche le clavier
				_set_target(1.0)
			elif age > PENDING_MAX:
				_gesture_t = -1.0
	_track_edge(delta)
	var dur := FADE_T if Access.reduced_motion else (OUT_T if target > _u else IN_T)
	_u = move_toward(_u, target, delta / dur)
	_apply()
	_sync_corner()


## La souris au bord droit de l'écran, ou sur la languette, OPEN_DWELL durant : il revient.
func _track_edge(delta: float) -> void:
	if target <= 0.0 or not _mouse_in or _mouse_pos.x < 0.0:
		_edge_t = 0.0
		return
	var mp := _mouse_pos
	var on_edge := mp.x >= 1280.0 - EDGE_PX and mp.x <= 1280.0 and mp.y >= 0.0 and mp.y <= 720.0
	var on_tab := tab.visible and tab.hit_test(mp)
	if on_edge or on_tab:
		_edge_t += delta
		if _edge_t >= OPEN_DWELL:
			_edge_t = 0.0
			_set_target(0.0)
	else:
		_edge_t = 0.0


func _set_target(t: float) -> void:
	if is_equal_approx(t, target):
		return
	target = t
	if t >= 1.0:
		_sound("registre_replie")
	else:
		_open_t = 0.0
		_gesture_t = -1.0
		_sound("registre_ouvre")


func _sound(sfx_name: String) -> void:
	if _clock - _last_sound >= SOUND_GAP:
		_last_sound = _clock
		Audio.sfx(sfx_name)


## Place le registre selon l'avancement : il glisse (le nœud se déplace, rien n'est redessiné) ; mouvements réduits :
## il s'efface sur place, puis la languette paraît au bord.
func _apply() -> void:
	var fade := 1.0
	if Access.reduced_motion:
		var gone := _u >= 0.5
		position.x = DX if gone else 0.0
		sheet.modulate.a = 1.0 if gone else 1.0 - 2.0 * _u
		fade = clampf(2.0 * _u - 1.0, 0.0, 1.0)
	else:
		position.x = DX * _u * _u * (3.0 - 2.0 * _u)
		sheet.modulate.a = 1.0
		fade = clampf(_u / 0.25, 0.0, 1.0)
	tab.visible = _u > 0.0
	tab.fade = fade


## Background.corner_shown suit le repli : vrai dès qu'il commence, faux quand il est de nouveau tout ouvert.
func _sync_corner() -> void:
	var want := target > 0.0 or _u > 0.0
	if want != _corner:
		_corner = want
		Background.corner_shown = want
		if not want:
			_corner_off_t = _clock
	# notre trait de séparation part avec lui ; tout ouvert, celui du décor revient (redessiné à 20 Hz : on tient le
	# nôtre un instant de plus, sinon le bord manquerait une image ou deux)
	var show_edge := _corner or _clock - _corner_off_t < 0.12
	if edge.visible != show_edge:
		edge.visible = show_edge


## Le trait qui sépare la pièce du registre, comme celui du décor (Background._draw_over), à x EDGE_X.
func _paint_edge(ci: CanvasItem) -> void:
	var x := 6.0
	Sketch.line(ci, Vector2(x, 0.0), Vector2(x, 720.0), Sketch.INK, 2.5, 12.0, 1.4)
	ci.draw_line(Vector2(x - 3.0, 0.0), Vector2(x - 3.0, 720.0), Color(Sketch.INK, 0.10), 3.0, true)
