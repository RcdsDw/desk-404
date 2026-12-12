class_name ReceiptTray
extends Control
## PROTOTYPE (agent minijeux, 10 déc. 2026 ; allumé par défaut depuis le 11 déc. : `ReceiptTray.enabled`, à régler AVANT
## de créer la scène du jeu) : les reçus à tamponner et la carte de pointage.
## Chaque âme servie (à la main ou par l'automatisation) laisse un reçu sur le bureau. La pile garde cinq reçus au
## plus : rien ne presse et rien ne se perd, au-delà la pile attend simplement. Un clic sur la pile (ou Entrée quand
## elle a le focus) : le tampon tombe, le reçu tamponné file sur la carte de pointage.
## Dix cases pleines : la carte est validée (prime), une carte neuve la remplace.
## Gains : Game.minigame_reward("recu", 1) par reçu, Game.minigame_reward("carte", 1) par carte pleine.
## Place (11 déc., choisie par l'utilisateur) : rien ne se recouvre, toutes les marques des étages posées, de jour comme
## de nuit, ni avec ce que main a posé le même jour (chemise du prochain dossier, porte de la salle d'attente, capsules,
## signes des mini-jeux, commande du Directeur, fantôme qui patiente, objet brisé) : recus_test le vérifie. Les reçus
## s'étalent en éventail sur le devant du plateau, au pied du gros tampon peint du bureau (le tampon, les reçus et la
## carte d'un seul coup d'œil ; à la place de l'ancien rang des capsules, libre avec le panier au bout du guichet) ; la
## carte de pointage pend sous la commande du Directeur, à une ficelle nouée au clou du coin gauche du guichet, devant sa
## façade (« au coin du guichet, mais avec la commande du directeur ») : couchée, dix cases en deux rangées de cinq, à la
## place que lui donne la commande (`DirectorOrder.CARD`, `DirectorOrder.CORNER`). Les reçus font un long vol jusqu'à elle.
## Trois dessins, chacun redessiné seulement quand il change : la carte (teinte de la commande, `DirectorOrder.tint_of`),
## la pièce (pile, tampon, reçus en vol : teinte de la pièce) et l'interface (gains, anneau de focus : jamais teintés).

const PILE_MAX := 5
const CARD_BOXES := 10
const PILE_POS := Vector2(686.0, 423.0)          # centre du premier reçu, couché sur le devant du plateau, au pied du tampon
const PILE_STEP := Vector2(6.0, 0.0)             # chaque reçu de plus se pose un peu à droite, en éventail
const SHEET := Vector2(38.0, 12.0)               # un ticket couché sur le plateau, vu d'en face
const ZONE := Rect2(665.0, 416.5, 68.0, 14.5)    # où cliquer : tout l'éventail, jusqu'au bord du plateau
const CARDS_BEHIND := 3                          # cartes validées qui dépassent derrière la carte en cours
const FLY_TIME := 0.38
const CARD_SHOW := 1.3                           # la carte pleine reste visible ce temps-là, puis laisse la place
const STAMP_IN := 0.18                           # le tampon « Validé » s'abat sur la carte pleine
const GAIN_TIME := 1.4
const GAIN_REDRAW := 0.033                       # les gains montent lentement : 30 redessins par seconde suffisent

## La carte couchée du coin (76 × 41) : cinq cases par rangée (centres, en coordonnées de la carte), leur rayon, le rayon
## du tampon et du point de chaque case ; l'épingle en haut au milieu, où arrive la ficelle ; les cartes validées dépassent
## derrière, vers la gauche (en haut, la commande ; à droite, l'aimant du Tri ; en bas, le tapis) ; « Validé » presque à
## plat, au milieu.
const COIN_COLS := [9.4, 23.7, 38.0, 52.3, 66.6]
const COIN_ROWS := [17.0, 30.5]
const COIN_RING := 6.2
const COIN_STAMP := 4.6
const COIN_DOT := 1.9
const COIN_PIN_Y := 5.5
const COIN_PIN_R := 3.0
const COIN_BEHIND_STEP := Vector2(-2.0, 0.0)
const COIN_VALID_ANGLE := -0.12

## Le seul réglage : allumé ou éteint. Éteint, la scène du jeu ne crée pas la pile de reçus.
static var enabled: bool = true

var pile: int = 0
var card: int = 0
var cards_done: int = 0
var stamped: int = 0
var last_reward: Dictionary = {}
var earned: BigNum = BigNum.zero()   # tout ce que les reçus et les cartes ont rapporté (pour les mesures)
var _drop: float = 0.0
var _drop_at := Vector2.ZERO   # où le tampon tombe : le reçu qu'il vient de tamponner
var _fly: Array = []        # reçus en vol : {"t": float, "box": int, "from": Vector2}
var _gains: Array = []      # montants qui montent : {"t": float, "s": String, "pos": Vector2, "big": bool}
var _full_t: float = 0.0    # > 0 : la carte pleine se montre
var _arrive: float = 0.0    # glissé du reçu qui vient d'arriver (1 → 0)
var _zone: Control
var _room: DrawLayer        # la pile, le tampon et les reçus en vol : des objets de la pièce, teintés par l'heure
var _card_layer: DrawLayer  # la carte de pointage, sa ficelle et son clou, au coin du guichet, teintés comme la commande
var _tint := Color.WHITE
var _acc_version: int = -1
var _gain_acc: float = 0.0
var _ring_pts := PackedVector2Array()             # les dix cases de la carte, en segments (`_box_shapes`)
var _stamp_pts: Array[PackedVector2Array] = []    # le tampon de chaque case : son cercle en segments
var _dot_pts: Array[PackedVector2Array] = []      # et son point, en triangles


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
	_drop = 1.0
	_arrive = 0.0
	var from := _sheet_center(pile)   # le reçu tamponné : celui du dessus
	_drop_at = from
	last_reward = Game.minigame_reward("recu", 1.0)
	earned = earned.add(last_reward["ee"] as BigNum)
	Audio.sfx("stamp")
	_gains.append({"t": 0.0, "s": (last_reward["ee"] as BigNum).format(), "pos": from + Vector2(-8.0, -30.0), "big": false})
	var box := card
	card += 1
	if Access.reduced_motion:
		_landed(box)
	else:
		_fly.append({"t": 0.0, "box": box, "from": from})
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
		_gains.append({"t": 0.0, "s": (r["ee"] as BigNum).format(), "pos": gain_pos(), "big": true})
		queue_redraw()


## D'où monte la prime d'une carte pleine (ligne de base du montant) : à droite de la carte, sous la prime de la commande.
static func gain_pos() -> Vector2:
	var card_r := DirectorOrder.CARD
	return Vector2(card_r.end.x + 26.0, card_r.get_center().y + 8.0)


## Centre du reçu `k` de la pile (0 = celui du dessous) : chacun se pose un peu à droite du précédent, à peine de travers.
func _sheet_center(k: int) -> Vector2:
	return PILE_POS + PILE_STEP * float(k) + Vector2(0.0, (k % 2) * 1.0 - 0.5)


## Les cases de la carte couchée, remplies rangée par rangée : cinq colonnes et deux rangées.
func _box_center(i: int) -> Vector2:
	return DirectorOrder.CARD.position + Vector2(float(COIN_COLS[i % 5]), float(COIN_ROWS[int(i / 5.0)]))


## Les cercles des cases de la carte et ceux de leurs tampons, calculés une fois (la carte ne bouge pas).
func _box_shapes() -> void:
	if not _ring_pts.is_empty():
		return
	for i in CARD_BOXES:
		var c := _box_center(i)
		_ring_segments(_ring_pts, c, COIN_RING, 18)
		var wob := Sketch.noise(77.0, i) * 1.1
		var ring := PackedVector2Array()
		_ring_segments(ring, c + Vector2(wob, -wob), COIN_STAMP, 16)
		_stamp_pts.append(ring)
		var dot := PackedVector2Array()
		_disc_triangles(dot, c + Vector2(wob, -wob), COIN_DOT, 10)
		_dot_pts.append(dot)


## Un cercle en segments, comme `draw_arc` de 0 à TAU avec `n` points : tous les cercles d'un dessin passent ensuite en
## un seul `draw_multiline`.
static func _ring_segments(out: PackedVector2Array, c: Vector2, r: float, n: int) -> void:
	for j in n - 1:
		out.append(c + Vector2.from_angle(TAU * j / (n - 1)) * r)
		out.append(c + Vector2.from_angle(TAU * (j + 1) / (n - 1)) * r)


## Un disque en triangles : tous les disques d'un dessin passent ensuite en un seul `canvas_item_add_triangle_array`.
static func _disc_triangles(out: PackedVector2Array, c: Vector2, r: float, n: int) -> void:
	for j in n:
		out.append(c)
		out.append(c + Vector2.from_angle(TAU * j / n) * r)
		out.append(c + Vector2.from_angle(TAU * (j + 1) / n) * r)


func _process(delta: float) -> void:
	_sync_look(false)
	if _drop <= 0.0 and _fly.is_empty() and _gains.is_empty() and _full_t <= 0.0 and _arrive <= 0.0:
		return
	# PERF : chaque dessin ne se refait que pendant sa propre animation (la pile et les reçus en vol, la carte pendant que
	# « Validé » s'abat, les gains qui montent) ; au repos, plus rien n'est redessiné. Les reçus filent vite : la pile suit
	# la cadence des vues animées (`Sketch.redraw_tick`, 30 Hz en rendu logiciel) ; les gains montent lentement : 30 Hz.
	var room_was := _drop > 0.0 or _arrive > 0.0 or not _fly.is_empty()
	_drop = move_toward(_drop, 0.0, delta * 3.2)
	_arrive = move_toward(_arrive, 0.0, delta * 4.0)
	if _full_t > 0.0:
		var shown_for := CARD_SHOW - _full_t
		_full_t = maxf(_full_t - delta, 0.0)
		if shown_for < STAMP_IN or _full_t <= 0.0:
			_redraw_card()
	var i := 0
	while i < _fly.size():
		var f: Dictionary = _fly[i]
		f["t"] = float(f["t"]) + delta / FLY_TIME
		if float(f["t"]) >= 1.0:
			_fly.remove_at(i)
			_landed(int(f["box"]))
		else:
			i += 1
	if room_was:
		if _drop > 0.0 or _arrive > 0.0 or not _fly.is_empty():
			Sketch.redraw_tick(_room, delta)
		else:
			_room.queue_redraw()   # l'animation finit : la pile au repos
	if not _gains.is_empty():
		var j := 0
		while j < _gains.size():
			var g: Dictionary = _gains[j]
			g["t"] = float(g["t"]) + delta / GAIN_TIME
			if float(g["t"]) >= 1.0:
				_gains.remove_at(j)
			else:
				j += 1
		_gain_acc += delta
		if _gains.is_empty() or _gain_acc >= GAIN_REDRAW:
			_gain_acc = 0.0
			queue_redraw()


## La teinte de l'heure change lentement : la pile la prend comme le bureau, la carte comme la commande du Directeur qui
## pend au-dessus (`DirectorOrder.tint_of`) (modulate, sans redessin). Le contraste élevé change le papier et les traits :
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
		var al := clampf((1.0 - t) * 2.2, 0.0, 1.0)
		var fs := 20 if bool(g["big"]) else 17
		var pos: Vector2 = (g["pos"] as Vector2) + Vector2(0.0, -26.0 * (0.0 if Access.reduced_motion else ease(t, 0.5)))
		CurrencyIcons.draw(self, "ee", pos + Vector2(-fs * 0.6, -fs * 0.34), fs * 1.0, al)
		draw_string_outline(Ui.body, pos, String(g["s"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 5, Color(Sketch.CREAM, al))
		draw_string(Ui.body, pos, String(g["s"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(ink, al))
	if _zone.has_focus() and pile > 0:
		Ui.focus_ring(self, ZONE, 8.0)


## La carte de pointage, devant la façade du guichet : la ficelle part du clou du coin (celui de la commande du Directeur,
## qui y pend par-dessus) jusqu'à l'épingle dorée ; les cartes déjà validées dépassent derrière (trois au plus), dix
## cases ; pleine, le tampon « Validé » s'abat en travers.
func _draw_card(ci: CanvasItem) -> void:
	var ink := Sketch.INK
	var behind := mini(cards_done - (1 if _full_t > 0.0 else 0), CARDS_BEHIND)
	var card_r := DirectorOrder.CARD
	var pin := Vector2(card_r.get_center().x, card_r.position.y + COIN_PIN_Y)
	ci.draw_line(DirectorOrder.CORNER, pin, Color(ink, 0.75), 1.6, true)
	DirectorOrder.nail(ci, DirectorOrder.CORNER)
	for k in range(behind, 0, -1):
		Sketch.rrect(ci, Rect2(card_r.position + COIN_BEHIND_STEP * float(k), card_r.size), 5.0, Access.paper(Sketch.PAPER_DARK), Color(ink, 0.6), 1.4, 500.0 + k, false)
	Sketch.rrect(ci, card_r, 5.0, Access.paper(Sketch.CREAM), ink, Access.line_w(1.8), 510.0, false)
	ci.draw_circle(pin, COIN_PIN_R, Sketch.GOLD)
	ci.draw_arc(pin, COIN_PIN_R, 0.0, TAU, 12, ink, 1.2)
	var shown := CARD_BOXES if _full_t > 0.0 else clampi(card - _fly.size(), 0, CARD_BOXES)
	# PERF : les dix cases d'un seul trait, leurs tampons d'un trait et d'un aplat : trois appels de dessin par image au
	# lieu de trente (chaque cercle dessiné à part en est un)
	_box_shapes()
	# carte pleine : les cases et leurs dix coups de tampon pâlissent sous « Validé », qui se lit seul
	var faded := _full_t > 0.0
	ci.draw_multiline(_ring_pts, Color(ink, 0.08 if faded else 0.4), 1.3)
	if shown > 0:
		var mark_a := 0.14 if faded else 0.9
		var stamped := PackedVector2Array()
		var dots := PackedVector2Array()
		for i in shown:
			stamped.append_array(_stamp_pts[i])
			dots.append_array(_dot_pts[i])
		ci.draw_multiline(stamped, Color(Access.stamp_col, mark_a), 2.2)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), PackedInt32Array(), dots, PackedColorArray([Color(Access.stamp_col, mark_a)]))
	if _full_t > 0.0:
		var k := clampf((CARD_SHOW - _full_t) / STAMP_IN, 0.0, 1.0)
		var zoom := 1.0 if Access.reduced_motion else lerpf(1.35, 1.0, ease(k, 0.4))
		Sketch.stamp(ci, "Validé", card_r.get_center(), 15, Access.stamp_col, COIN_VALID_ANGLE, zoom)


## La pièce : la pile, le tampon qui tombe et les reçus qui filent vers la carte.
func _draw_room(ci: CanvasItem) -> void:
	var ink := Sketch.INK
	var paper := Access.paper(Sketch.CREAM.lerp(Sketch.GOLD, 0.12))   # papier de reçu : une crème à peine beurre
	for k in pile:
		var c := _sheet_center(k)
		if k == pile - 1 and _arrive > 0.0:
			c += Vector2(0.0, -16.0) * ease(_arrive, 2.0)   # le nouveau reçu se pose d'en haut
		var r := Rect2(c - SHEET * 0.5, SHEET)
		# les tickets du dessous, à peine plus sombres : on les distingue l'un de l'autre
		Sketch.rrect(ci, r, 2.0, paper.darkened(0.045 * float(pile - 1 - k)), Color(ink, 0.85), 1.4, 600.0 + k, false)
		if k == pile - 1:   # le ticket du dessus : deux lignes imprimées et son total
			ci.draw_line(r.position + Vector2(5.0, 4.0), r.position + Vector2(20.0, 4.0), Color(ink, 0.55), 1.6)
			ci.draw_line(r.position + Vector2(5.0, 8.0), r.position + Vector2(25.0, 8.0), Color(ink, 0.3), 1.2)
			ci.draw_line(r.position + Vector2(28.0, 8.0), r.position + Vector2(33.0, 8.0), Color(ink, 0.5), 1.6)
	# le tampon : il s'abat sur le ticket du dessus puis se relève (aucun mouvement en mouvements réduits)
	if _drop > 0.0 and not Access.reduced_motion:
		var al := clampf(_drop * 2.5, 0.0, 1.0)
		var down := clampf((_drop - 0.6) / 0.4, 0.0, 1.0)
		var by := _drop_at.y - 1.0 - (1.0 - down) * 22.0   # dessous de la semelle
		var x := _drop_at.x
		Sketch.rrect(ci, Rect2(x - 4.0, by - 21.0, 8.0, 15.0), 3.0, Color(Sketch.WOOD, al), Color(ink, al), 1.6, 650.0, false)
		ci.draw_circle(Vector2(x, by - 23.0), 5.6, Color(Sketch.WOOD_DARK, al))
		ci.draw_arc(Vector2(x, by - 23.0), 5.6, 0.0, TAU, 14, Color(ink, al), 1.6)
		Sketch.rrect(ci, Rect2(x - 12.5, by - 7.0, 25.0, 7.0), 2.5, Color(Sketch.SLATE, al), Color(ink, al), 1.6, 651.0, false)
		ci.draw_rect(Rect2(x - 10.5, by, 21.0, 2.0), Color(Access.stamp_col, 0.85 * al))
	# reçus en vol vers leur case de la carte (plus petits à l'arrivée sur la carte couchée du coin)
	var land := Vector2(13.0, 9.0)
	for f: Dictionary in _fly:
		var t := ease(float(f["t"]), 0.45)
		var a: Vector2 = f["from"]
		var b := _box_center(int(f["box"]) % CARD_BOXES)
		var p := a.lerp(b, t) + Vector2(0.0, -46.0 * sin(t * PI))
		var s := SHEET.lerp(land, t)
		Sketch.rrect(ci, Rect2(p - s * 0.5, s), 3.0, paper, Color(ink, 0.8), 1.6, 640.0, false)
		ci.draw_circle(p, lerpf(6.0, 2.2, t), Color(Access.stamp_col, 0.9))
