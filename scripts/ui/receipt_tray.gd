class_name ReceiptTray
extends Control
## PROTOTYPE (agent minijeux, 10 déc. 2026 ; allumé par défaut depuis le 11 déc. : `ReceiptTray.enabled`, à régler AVANT
## de créer la scène du jeu) : les reçus à tamponner et la carte de pointage.
## Chaque âme servie (à la main ou par l'automatisation) laisse un reçu sur le bureau. La pile garde cinq reçus au
## plus : rien ne presse et rien ne se perd, au-delà la pile attend simplement. Un clic sur la pile (ou Entrée quand
## elle a le focus) : le tampon tombe, le reçu tamponné file sur la carte de pointage.
## Dix cases pleines : la carte est validée (prime), une carte neuve la remplace.
## Gains : Game.minigame_reward("recu", 1) par reçu, Game.minigame_reward("carte", 1) par carte pleine.
## Place (11 déc., choisie par l'utilisateur ; refaite le 12 déc. : « elles sont trop serrées par rapport à là où est le
## tampon et par rapport à là où est la fin du bureau ») : rien ne se recouvre, toutes les marques des étages posées, de
## jour comme de nuit, ni avec ce que main a posé (chemise du prochain dossier, porte de la salle d'attente, capsules,
## signes des mini-jeux, commande du Directeur, fantôme qui patiente, objet brisé) : recus_test le vérifie. Les reçus
## s'étalent en éventail au milieu du plateau, à gauche de l'encreur (à 13 px au moins de lui, à 8 px du bord de devant ;
## la sonnette et le pot à crayons n'y sont plus) ; le gros tampon (`DeskStamp`, à part : il bouge) saute sur le reçu du
## dessus à chaque coup. Ce qui dit qu'il y a à tamponner, sans un mot (« on rajoute un petit truc qui nous dit qu'il faut
## le faire ») : une case pointillée, au rouge des tampons, sur le reçu du dessus (fixe : c'est le signe des mouvements
## réduits), et le tampon qui, de temps en temps, se soulève vers les reçus et tapote le plateau (`DeskStamp.waiting`).
## La carte de pointage, peinte (dev/styles/v3_src/papiers.py) : un bristol bleu pâle punaisé sous la commande du
## Directeur, au coin gauche du guichet, devant sa façade (« au coin du guichet, mais avec la commande du directeur ») ;
## dix cases en deux rangées de cinq, la dernière porte l'éclat de la prime ; à sa place (`DirectorOrder.CARD`). Les
## reçus font un long vol jusqu'à elle.
## Trois dessins, chacun redessiné seulement quand il change : la carte (teinte de la commande, `DirectorOrder.tint_of`),
## la pièce (pile, case pointillée, reçus en vol : teinte de la pièce) et l'interface (gains, anneau de focus : jamais
## teintés).

const PILE_MAX := 5
const CARD_BOXES := 10
const PILE_POS := Vector2(602.0, 415.0)          # centre du premier reçu, couché au milieu du plateau, à gauche de l'encreur
const PILE_STEP := Vector2(7.0, -1.2)            # chaque reçu de plus se pose un peu à droite et un peu plus loin, en éventail
const SHEET := Vector2(46.0, 16.0)               # un reçu couché sur le plateau, vu d'en face (papiers.py RECEIPT)
const SHEET_FRAME := Rect2(-26.0, -11.0, 54.0, 25.0)   # son image, autour de son centre (ombre comprise)
const ZONE := Rect2(576.0, 400.0, 84.0, 27.0)    # où cliquer : tout l'éventail (le tampon aussi, tant que des reçus attendent)
## Où le tampon s'abat sur un reçu (depuis son centre) : la case pointillée, à droite du reçu, de cette taille.
const TARGET := Vector2(11.0, -0.5)
const TARGET_BOX := Vector2(15.0, 10.0)
const CARDS_BEHIND := 3                          # cartes validées qui dépassent derrière la carte en cours
const FLY_TIME := 0.38
const CARD_SHOW := 1.3                           # la carte pleine reste visible ce temps-là, puis laisse la place
const STAMP_IN := 0.18                           # le tampon « Validé » s'abat sur la carte pleine
const GAIN_TIME := 1.4
const GAIN_REDRAW := 0.033                       # les gains montent lentement : 30 redessins par seconde suffisent
const GAIN_FS := 17                              # le montant d'un reçu (celui d'une carte pleine : GAIN_FS_BIG)
const GAIN_FS_BIG := 20

## La carte peinte du coin (116 × 46, `DirectorOrder.CARD`) : son image (ombre et punaise comprises, coupée au bas de la
## façade), cinq cases par rangée (centres, en coordonnées de la carte) et la demi-largeur d'une case ; la punaise en haut
## (dans le bois de la façade, à droite de son bord x 56) ; les cartes validées dépassent derrière, vers la gauche (en
## haut, la commande ; en bas, le tapis) ; « Validé » presque à plat, sur les cases, cerné d'un liseré du papier clair des
## cases (autour des lettres seulement, pas de plaque : il efface sous elles les traits des cases et les empreintes pâlies,
## et le mot se lit de nuit comme de jour).
const CARD_FRAME := Rect2(40.0, 514.0, 126.0, 53.0)
const CARD_TACK := Vector2(108.0, 521.5)
const COIN_COLS := [24.25, 43.75, 63.25, 82.75, 102.25]
const COIN_ROWS := [16.5, 34.5]
const COIN_RING := 8.25
const COIN_BEHIND_STEP := Vector2(-3.0, 0.0)
const COIN_VALID_ANGLE := -0.12
const VALID_FS := 15
const VALID_HALO := Color("#eceef0")
const VALID_HALO_W := 4
## L'empreinte du tampon (sur un reçu, dans une case), autour de son centre ; elle arrive sur la carte à cette taille.
const MARK_FRAME := Rect2(-8.0, -8.0, 16.0, 16.0)
const LAND := Vector2(15.0, 13.0)

const TEX_CARD := preload("res://art/directeur/carte.png")
const TEX_CARD_UNDER := preload("res://art/directeur/carte_dessous.png")
const TEX_SHEET := preload("res://art/directeur/recu.png")
const TEX_MARK := preload("res://art/directeur/coup.png")

## Le seul réglage : allumé ou éteint. Éteint, la scène du jeu ne crée pas la pile de reçus.
static var enabled: bool = true

var pile: int = 0
var card: int = 0
var cards_done: int = 0
var stamped: int = 0
var last_reward: Dictionary = {}
var earned: BigNum = BigNum.zero()   # tout ce que les reçus et les cartes ont rapporté (pour les mesures)
## Reçus tamponnés : {"t": float, "box": int, "from": Vector2}. t < 0 : le tampon n'a pas encore touché le reçu (il reste
## sur la pile) ; 0..1 : il vole vers sa case de la carte.
var _fly: Array = []
var _gains: Array = []      # montants qui montent : {"t": float, "s": String, "pos": Vector2, "big": bool} (t < 0 : pas encore)
var _full_t: float = 0.0    # > 0 : la carte pleine se montre
var _arrive: float = 0.0    # glissé du reçu qui vient d'arriver (1 → 0)
var _zone: Control
var _stamp_zone: Control    # le tampon du bureau, cliquable lui aussi tant que des reçus attendent
var _room: DrawLayer        # la pile, la case pointillée et les reçus en vol : des objets de la pièce, teintés par l'heure
var _card_layer: DrawLayer  # la carte de pointage, au coin du guichet, teintée comme la commande
var _tint := Color.WHITE
var _acc_version: int = -1
var _gain_acc: float = 0.0


func _ready() -> void:
	size = Vector2(880.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_layer = DrawLayer.new(_draw_card)
	_card_layer.size = size
	add_child(_card_layer)   # devant la façade du guichet, avec la pile ; la commande passe devant (DirectorOrder)
	_card_layer.show_behind_parent = true   # les gains (dessinés par la pile elle-même) passent devant la carte
	_room = DrawLayer.new(_draw_room)
	_room.size = size
	add_child(_room)
	_zone = Control.new()
	_zone.position = ZONE.position
	_zone.size = ZONE.size
	_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_zone.gui_input.connect(_on_zone_input)
	_zone.focus_entered.connect(queue_redraw)
	_zone.focus_exited.connect(queue_redraw)
	add_child(_zone)
	# le tampon lui-même : un clic dessus tamponne aussi, tant que des reçus attendent (sinon, c'est la curiosité du
	# tampon, `DecorData.HOTSPOTS["stamp"]`, posée plus tôt dans la scène, qui reçoit le clic)
	_stamp_zone = Control.new()
	var hot: Rect2 = DecorData.HOTSPOTS["stamp"]
	_stamp_zone.position = hot.position
	_stamp_zone.size = hot.size
	_stamp_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stamp_zone.gui_input.connect(_on_zone_input)
	add_child(_stamp_zone)
	_sync_zone()
	_sync_look(true)
	Game.soul_served.connect(_on_soul_served)


## Ce que la pile (cinq reçus), sa zone cliquable et la carte (cartes validées derrière comprises) occupent au plus :
## pour les tests de disposition.
static func footprint() -> Dictionary:
	var jit := Vector2(0.0, 0.5)
	var low := Rect2(PILE_POS - SHEET * 0.5 - jit, SHEET + jit * 2.0)
	var high := Rect2(low.position + PILE_STEP * float(PILE_MAX - 1), low.size)
	var card_r := DirectorOrder.CARD
	var behind := Rect2(card_r.position + COIN_BEHIND_STEP * float(CARDS_BEHIND), card_r.size)
	return {"pile": low.merge(high).grow(1.0), "zone": ZONE, "carte": card_r.merge(behind).grow(1.0)}


func _on_soul_served(_reward: BigNum, _info: Dictionary) -> void:
	add_receipt()


## Un reçu de plus sur la pile (cinq au plus : le sixième n'est pas imprimé, rien n'est retiré).
func add_receipt() -> void:
	if pile >= PILE_MAX:
		return
	pile += 1
	_arrive = 0.0 if Access.reduced_motion else 1.0
	_sync_zone()
	_room.queue_redraw()


func _sync_zone() -> void:
	var on := pile > 0
	_zone.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_zone.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	_stamp_zone.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	var desk := DeskStamp.instance
	if desk != null and is_instance_valid(desk):
		desk.waiting = on


func _on_zone_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		stamp()
		_zone.accept_event()
		_zone.release_focus.call_deferred()   # à la souris, pas d'anneau de focus : il est réservé au clavier
	elif Ui.kb_accept(event):
		stamp()
		_zone.accept_event()


## Tamponne le reçu du dessus. Renvoie faux s'il n'y en a pas.
func stamp() -> bool:
	if pile <= 0:
		return false
	pile -= 1
	stamped += 1
	_arrive = 0.0
	var from := _sheet_center(pile)   # le reçu tamponné : celui du dessus
	last_reward = Game.minigame_reward("recu", 1.0)
	earned = earned.add(last_reward["ee"] as BigNum)
	# le gros tampon saute sur le reçu : le bruit, l'empreinte, le gain et l'envol attendent qu'il le touche
	var delay := 0.0
	var desk := DeskStamp.instance
	if desk != null and is_instance_valid(desk) and not Access.reduced_motion:
		delay = desk.blow(from + TARGET)
	if delay <= 0.0:
		Audio.sfx("stamp")
	# le montant monte à gauche du reçu tamponné : le tampon s'abat à sa droite et rentre vers la droite, il ne le cache pas
	# (« +12 », comme tous les gains du guichet)
	var gain := "+" + (last_reward["ee"] as BigNum).format()
	var gw := Ui.body.get_string_size(gain, HORIZONTAL_ALIGNMENT_LEFT, -1.0, GAIN_FS).x
	_gains.append({"t": -delay / GAIN_TIME, "s": gain, "pos": from + Vector2(-8.0 - gw, -26.0), "big": false})
	var box := card
	card += 1
	if Access.reduced_motion:
		_landed(box)
	else:
		_fly.append({"t": -delay / FLY_TIME, "box": box, "from": from})
	_sync_zone()
	_room.queue_redraw()
	queue_redraw()
	return true


## Le reçu est arrivé sur la carte : sa case se remplit ; si c'était la dernière, la carte est validée.
func _landed(box: int) -> void:
	_redraw_card()
	if box == CARD_BOXES - 1:
		card = maxi(card - CARD_BOXES, 0)
		cards_done += 1
		var r := Game.minigame_reward("carte", 1.0)
		earned = earned.add(r["ee"] as BigNum)
		_full_t = CARD_SHOW
		Audio.sfx("ting")
		# la prime monte à droite de la carte (« Validé » la couvre toute ; au-dessus, la commande)
		_gains.append({"t": 0.0, "s": "+" + (r["ee"] as BigNum).format(), "pos": gain_pos(), "big": true})
		queue_redraw()


## D'où monte la prime d'une carte pleine (ligne de base du montant) : à droite de la carte, sur la façade libre, sous la
## prime de la commande (dev/commande_place_test : ni sur la commande, ni sur la carte).
static func gain_pos() -> Vector2:
	var card_r := DirectorOrder.CARD
	return Vector2(card_r.end.x + 32.0, card_r.get_center().y + 8.0)


## Centre du reçu `k` de la pile (0 = celui du dessous) : chacun se pose un peu à droite du précédent, à peine de travers.
func _sheet_center(k: int) -> Vector2:
	return PILE_POS + PILE_STEP * float(k) + Vector2(0.0, (k % 2) * 1.0 - 0.5)


## Les cases de la carte, remplies rangée par rangée : cinq colonnes et deux rangées.
func _box_center(i: int) -> Vector2:
	return DirectorOrder.CARD.position + Vector2(float(COIN_COLS[i % 5]), float(COIN_ROWS[int(i / 5.0)]))


func _process(delta: float) -> void:
	_sync_look(false)
	if _fly.is_empty() and _gains.is_empty() and _full_t <= 0.0 and _arrive <= 0.0:
		return
	# PERF : chaque dessin ne se refait que pendant sa propre animation (le reçu qui arrive et les reçus en vol, la carte
	# pendant que « Validé » s'abat, les gains qui montent) ; au repos, plus rien n'est redessiné, et pas davantage pendant
	# que le gros tampon saute sur le reçu (il ne fait que bouger ses images). Les reçus filent vite : la pile suit la cadence
	# des vues animées (`Sketch.redraw_tick`, 30 Hz en rendu logiciel) ; les gains montent lentement : 30 Hz.
	var room_was := _arrive > 0.0 or _flying()
	_arrive = move_toward(_arrive, 0.0, delta * 4.0)
	if _full_t > 0.0:
		var shown_for := CARD_SHOW - _full_t
		_full_t = maxf(_full_t - delta, 0.0)
		if shown_for < STAMP_IN or _full_t <= 0.0:
			_redraw_card()
	var i := 0
	var hit := false
	while i < _fly.size():
		var f: Dictionary = _fly[i]
		var t0 := float(f["t"])
		f["t"] = t0 + delta / FLY_TIME
		if t0 < 0.0 and float(f["t"]) >= 0.0:
			hit = true   # le tampon touche le reçu : l'empreinte, le bruit, l'envol
		if float(f["t"]) >= 1.0:
			_fly.remove_at(i)
			_landed(int(f["box"]))
		else:
			i += 1
	if hit:
		Audio.sfx("stamp")
		_room.queue_redraw()   # l'empreinte se pose et le reçu part au moment même du coup
	elif room_was:
		if _arrive > 0.0 or _flying():
			Sketch.redraw_tick(_room, delta)
		else:
			_room.queue_redraw()   # l'animation finit : la pile au repos
	if not _gains.is_empty():
		var shown := false
		var j := 0
		while j < _gains.size():
			var g: Dictionary = _gains[j]
			g["t"] = float(g["t"]) + delta / GAIN_TIME
			if float(g["t"]) >= 1.0:
				_gains.remove_at(j)
			else:
				shown = shown or float(g["t"]) >= 0.0
				j += 1
		_gain_acc += delta
		if _gains.is_empty() or (shown and _gain_acc >= GAIN_REDRAW):
			_gain_acc = 0.0
			queue_redraw()


## Un reçu tamponné est-il en vol (le tampon l'a touché, il n'est pas encore sur la carte) ?
func _flying() -> bool:
	for f: Dictionary in _fly:
		if float(f["t"]) >= 0.0:
			return true
	return false


## La teinte de l'heure change lentement : la pile la prend comme le bureau, la carte comme la commande du Directeur
## punaisée au-dessus (`DirectorOrder.tint_of`) (modulate, sans redessin). Le contraste élevé change le papier et les traits :
## là, les trois dessins sont refaits.
func _sync_look(force: bool) -> void:
	var tint := Background.room_tint
	if force or not tint.is_equal_approx(_tint):
		_tint = tint
		_room.modulate = tint
		_card_layer.modulate = DirectorOrder.tint_of(tint)
	if force or _acc_version != Access.version:
		_acc_version = Access.version
		_room.queue_redraw()
		_redraw_card()
		queue_redraw()


func _redraw_card() -> void:
	_card_layer.queue_redraw()


# --- Dessin ---------------------------------------------------------------------

## L'interface, jamais teintée : les montants gagnés et l'anneau de focus.
func _draw() -> void:
	var ink := Sketch.INK
	# montants gagnés, qui montent doucement (liseré clair autour des chiffres, pas de plaque)
	for g: Dictionary in _gains:
		var t := float(g["t"])
		if t < 0.0:
			continue   # le tampon n'a pas encore touché le reçu
		var al := clampf((1.0 - t) * 2.2, 0.0, 1.0)
		var fs := GAIN_FS_BIG if bool(g["big"]) else GAIN_FS
		var pos: Vector2 = (g["pos"] as Vector2) + Vector2(0.0, -26.0 * (0.0 if Access.reduced_motion else ease(t, 0.5)))
		CurrencyIcons.draw(self, "ee", pos + Vector2(-fs * 0.6, -fs * 0.34), fs * 1.0, al)
		draw_string_outline(Ui.body, pos, String(g["s"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 5, Color(Sketch.CREAM, al))
		draw_string(Ui.body, pos, String(g["s"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(ink, al))
	if _zone.has_focus() and pile > 0:
		Ui.focus_ring(self, ZONE, 8.0)


## Où « Validé » s'abat : au milieu des dix cases.
static func valid_center() -> Vector2:
	return DirectorOrder.CARD.position + Vector2((float(COIN_COLS[0]) + float(COIN_COLS[4])) * 0.5,
			(float(COIN_ROWS[0]) + float(COIN_ROWS[1])) * 0.5)


## La teinte de l'empreinte du tampon (une image au rouge des tampons) : plus foncée en contraste élevé, comme
## `Access.stamp_col`.
static func mark_tint(a: float = 1.0) -> Color:
	var k := 0.75 if Access.high_contrast else 1.0
	return Color(k, k, k, a)


## La carte de pointage peinte, punaisée devant la façade du guichet, sous la commande : les cartes déjà validées
## dépassent derrière, à gauche (trois au plus, on voit leur bandeau) ; une empreinte du tampon par reçu ; pleine, les
## empreintes pâlissent et « Validé » s'abat en travers des cases, cerné de son liseré clair (`VALID_HALO`).
func _draw_card(ci: CanvasItem) -> void:
	var behind := mini(cards_done - (1 if _full_t > 0.0 else 0), CARDS_BEHIND)
	for k in range(behind, 0, -1):
		var g := 1.0 - 0.05 * float(k)
		ci.draw_texture_rect(TEX_CARD_UNDER, Rect2(CARD_FRAME.position + COIN_BEHIND_STEP * float(k), CARD_FRAME.size), false,
				Color(g, g, g))
	ci.draw_texture_rect(TEX_CARD, CARD_FRAME, false)
	var shown := CARD_BOXES if _full_t > 0.0 else clampi(card - _fly.size(), 0, CARD_BOXES)
	var mark := mark_tint(0.16 if _full_t > 0.0 else 1.0)
	for i in shown:
		ci.draw_texture_rect(TEX_MARK, Rect2(_box_center(i) + MARK_FRAME.position, MARK_FRAME.size), false, mark)
	if _full_t > 0.0:
		var k := clampf((CARD_SHOW - _full_t) / STAMP_IN, 0.0, 1.0)
		var zoom := 1.0 if Access.reduced_motion else lerpf(1.35, 1.0, ease(k, 0.4))
		# le liseré, placé comme le mot dans Sketch.stamp (même largeur, même ligne de base)
		var w := Ui.title.get_string_size("Validé", HORIZONTAL_ALIGNMENT_LEFT, -1, VALID_FS).x + 18.0
		ci.draw_set_transform(valid_center(), COIN_VALID_ANGLE, Vector2(zoom, zoom))
		ci.draw_string_outline(Ui.title, Vector2(-w * 0.5, VALID_FS * 0.36), "Validé", HORIZONTAL_ALIGNMENT_CENTER, w, VALID_FS,
				VALID_HALO_W, Access.paper(VALID_HALO))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Sketch.stamp(ci, "Validé", valid_center(), VALID_FS, Access.stamp_col, COIN_VALID_ANGLE, zoom)


## La pièce : la pile de reçus (le reçu que le tampon va toucher y reste jusqu'au coup), la case pointillée du reçu du
## dessus, les reçus tamponnés qui filent vers la carte (ils rapetissent en s'éloignant ; l'empreinte arrive dans sa case).
func _draw_room(ci: CanvasItem) -> void:
	var top := Vector2.ZERO
	for k in pile:
		var c := _sheet_center(k)
		if k == pile - 1 and _arrive > 0.0:
			c += Vector2(0.0, -16.0) * ease(_arrive, 2.0)   # le nouveau reçu se pose d'en haut
		var g := 1.0 - 0.045 * float(pile - 1 - k)   # les reçus du dessous, à peine plus sombres : on les distingue
		ci.draw_texture_rect(TEX_SHEET, Rect2(c + SHEET_FRAME.position, SHEET_FRAME.size), false, Color(g, g, g))
		top = c
	# le tampon saute sur un reçu : le reçu reste sur la pile jusqu'au coup (les plus récents, plus bas dans la pile, d'abord)
	for j in range(_fly.size() - 1, -1, -1):
		var f: Dictionary = _fly[j]
		if float(f["t"]) < 0.0:
			var c: Vector2 = f["from"]
			ci.draw_texture_rect(TEX_SHEET, Rect2(c + SHEET_FRAME.position, SHEET_FRAME.size), false)
	# la case pointillée : là où le tampon va s'abattre (le reçu qu'il vise, sinon celui du dessus de la pile)
	if not _fly.is_empty() and float(_fly[-1]["t"]) < 0.0:
		_dashed_box(ci, (_fly[-1]["from"] as Vector2) + TARGET)
	elif pile > 0:
		_dashed_box(ci, top + TARGET)
	for f: Dictionary in _fly:
		var t0 := float(f["t"])
		if t0 < 0.0:
			continue
		var t := ease(t0, 0.45)
		var a: Vector2 = f["from"]
		var b := _box_center(int(f["box"]) % CARD_BOXES)
		var p := a.lerp(b, t) + Vector2(0.0, -46.0 * sin(t * PI))
		var s := lerpf(1.0, LAND.x / SHEET.x, t)
		ci.draw_texture_rect(TEX_SHEET, Rect2(p + SHEET_FRAME.position * s, SHEET_FRAME.size * s), false)
		var m := p + TARGET * s * (1.0 - t)
		ci.draw_texture_rect(TEX_MARK, Rect2(m + MARK_FRAME.position, MARK_FRAME.size), false, mark_tint())


## La case pointillée, au rouge des tampons : où le tampon s'abat sur le reçu du dessus. Le signe qu'il y a à tamponner,
## qui ne bouge pas (mouvements réduits compris) ; des tirets, d'un seul trait.
func _dashed_box(ci: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c - TARGET_BOX * 0.5, TARGET_BOX)
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var pts := PackedVector2Array()
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var n := maxi(int(round(a.distance_to(b) / 3.4)), 1)
		for j in n:
			pts.append(a.lerp(b, (float(j) + 0.15) / float(n)))
			pts.append(a.lerp(b, (float(j) + 0.7) / float(n)))
	ci.draw_multiline(pts, Color(Access.stamp_col, 0.9), Access.line_w(1.2))
