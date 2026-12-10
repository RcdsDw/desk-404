class_name ReceiptTray
extends Control
## PROTOTYPE (agent minijeux, 10 déc. 2026, éteint par défaut : `ReceiptTray.enabled`, à mettre à vrai AVANT de créer
## la scène du jeu) : les reçus à tamponner et la carte de pointage.
## Chaque âme servie (à la main ou par l'automatisation) laisse un reçu sur le bureau. La pile garde cinq reçus au
## plus : rien ne presse et rien ne se perd, au-delà la pile attend simplement. Un clic sur la pile (ou Entrée quand
## elle a le focus) : le tampon tombe, le reçu tamponné file sur la carte de pointage clouée au devant du bureau.
## Dix cases pleines : la carte est validée (prime), une carte neuve la remplace.
## Gains : Game.minigame_reward("recu", 1) par reçu, Game.minigame_reward("carte", 1) par carte pleine.

const PILE_MAX := 5
const CARD_BOXES := 10
const PILE_POS := Vector2(372.0, 422.0)        # centre du reçu du bas, sur le plateau du bureau
const SHEET := Vector2(50.0, 30.0)
const CARD := Rect2(84.0, 456.0, 190.0, 92.0)  # la carte de pointage, clouée sur le devant du bureau
const FLY_TIME := 0.38
const CARD_SHOW := 1.3                         # la carte pleine reste visible ce temps-là, puis laisse la place
const GAIN_TIME := 1.4

## Le seul réglage : allumé ou éteint. Éteint, la scène du jeu ne crée pas la pile de reçus.
static var enabled: bool = false

var pile: int = 0
var card: int = 0
var cards_done: int = 0
var stamped: int = 0
var last_reward: Dictionary = {}
var earned: BigNum = BigNum.zero()   # tout ce que les reçus et les cartes ont rapporté (pour les mesures)
var _drop: float = 0.0
var _fly: Array = []        # reçus en vol : {"t": float, "box": int}
var _gains: Array = []      # montants qui montent : {"t": float, "s": String, "pos": Vector2, "big": bool}
var _full_t: float = 0.0    # > 0 : la carte pleine se montre
var _arrive: float = 0.0    # glissé du reçu qui vient d'arriver (1 → 0)
var _zone: Control


func _ready() -> void:
	size = Vector2(880.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone = Control.new()
	_zone.position = PILE_POS - Vector2(36.0, 44.0)
	_zone.size = Vector2(72.0, 64.0)
	_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_zone.gui_input.connect(_on_zone_input)
	_zone.focus_entered.connect(queue_redraw)
	_zone.focus_exited.connect(queue_redraw)
	add_child(_zone)
	_sync_zone()
	Game.soul_served.connect(_on_soul_served)


func _on_soul_served(_reward: BigNum, _info: Dictionary) -> void:
	add_receipt()


## Un reçu de plus sur la pile (cinq au plus : le sixième n'est pas imprimé, rien n'est retiré).
func add_receipt() -> void:
	if pile >= PILE_MAX:
		return
	pile += 1
	_arrive = 0.0 if Access.reduced_motion else 1.0
	_sync_zone()
	queue_redraw()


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
	last_reward = Game.minigame_reward("recu", 1.0)
	earned = earned.add(last_reward["ee"] as BigNum)
	Audio.sfx("stamp")
	_gains.append({"t": 0.0, "s": (last_reward["ee"] as BigNum).format(), "pos": _top() + Vector2(-8.0, -30.0), "big": false})
	var box := card
	card += 1
	if Access.reduced_motion:
		_landed(box)
	else:
		_fly.append({"t": 0.0, "box": box})
	_sync_zone()
	queue_redraw()
	return true


## Le reçu est arrivé sur la carte : si c'était la dernière case, la carte est validée.
func _landed(box: int) -> void:
	if box == CARD_BOXES - 1:
		card = maxi(card - CARD_BOXES, 0)
		cards_done += 1
		var r := Game.minigame_reward("carte", 1.0)
		earned = earned.add(r["ee"] as BigNum)
		_full_t = CARD_SHOW
		Audio.sfx("ting")
		_gains.append({"t": 0.0, "s": (r["ee"] as BigNum).format(), "pos": Vector2(CARD.end.x + 26.0, CARD.end.y - 2.0), "big": true})   # à droite de la carte : la fiche de l'âme couvre le dessus


func _top() -> Vector2:
	return PILE_POS + Vector2(0.0, -4.0 * maxi(pile - 1, 0))


func _box_center(i: int) -> Vector2:
	return CARD.position + Vector2(25.0 + (i % 5) * 35.0, 30.0 + int(i / 5.0) * 36.0)


func _process(delta: float) -> void:
	if _drop <= 0.0 and _fly.is_empty() and _gains.is_empty() and _full_t <= 0.0 and _arrive <= 0.0:
		return
	_drop = move_toward(_drop, 0.0, delta * 3.2)
	_arrive = move_toward(_arrive, 0.0, delta * 4.0)
	_full_t = maxf(_full_t - delta, 0.0)
	for f: Dictionary in _fly.duplicate():
		f["t"] = float(f["t"]) + delta / FLY_TIME
		if float(f["t"]) >= 1.0:
			_fly.erase(f)
			_landed(int(f["box"]))
	for g: Dictionary in _gains.duplicate():
		g["t"] = float(g["t"]) + delta / GAIN_TIME
		if float(g["t"]) >= 1.0:
			_gains.erase(g)
	queue_redraw()


# --- Dessin ---------------------------------------------------------------------

func _draw() -> void:
	var ink := Sketch.INK
	_draw_card(ink)
	_draw_pile(ink)
	# reçus en vol vers la carte
	for f: Dictionary in _fly:
		var t := ease(float(f["t"]), 0.45)
		var a := PILE_POS + Vector2(0.0, -14.0)
		var b := _box_center(int(f["box"]) % CARD_BOXES)
		var p := a.lerp(b, t) + Vector2(0.0, -46.0 * sin(t * PI))
		var s := SHEET.lerp(Vector2(22.0, 14.0), t)
		Sketch.rrect(self, Rect2(p - s * 0.5, s), 3.0, Sketch.CREAM, Color(ink, 0.8), 1.6, 640.0, false)
		draw_circle(p, lerpf(6.0, 3.5, t), Color(Sketch.STAMP, 0.9))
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
		Ui.focus_ring(self, Rect2(_zone.position, _zone.size), 8.0)


func _draw_card(ink: Color) -> void:
	# les cartes déjà validées dépassent derrière (quatre au plus)
	var behind := mini(cards_done - (1 if _full_t > 0.0 else 0), 4)
	for k in range(behind, 0, -1):
		Sketch.rrect(self, Rect2(CARD.position + Vector2(3.0 * k, -3.0 * k), CARD.size), 6.0, Access.paper(Sketch.PAPER_DARK), Color(ink, 0.6), 1.4, 500.0 + k, false)
	Sketch.rrect(self, CARD, 6.0, Access.paper(Sketch.CREAM), ink, Access.line_w(2.0), 510.0, false)
	draw_circle(Vector2(CARD.get_center().x, CARD.position.y + 7.0), 3.6, Sketch.GOLD)
	draw_arc(Vector2(CARD.get_center().x, CARD.position.y + 7.0), 3.6, 0.0, TAU, 12, ink, 1.2)
	var shown := CARD_BOXES if _full_t > 0.0 else clampi(card - _fly.size(), 0, CARD_BOXES)
	for i in CARD_BOXES:
		var c := _box_center(i)
		draw_arc(c, 12.0, 0.0, TAU, 22, Color(ink, 0.4), 1.4)
		if i < shown:
			var wob := Sketch.noise(77.0, i) * 2.0
			draw_arc(c + Vector2(wob, -wob), 9.5, 0.0, TAU, 20, Color(Sketch.STAMP, 0.9), 2.6)
			draw_circle(c + Vector2(wob, -wob), 3.6, Color(Sketch.STAMP, 0.9))
	if _full_t > 0.0:
		var k := clampf((CARD_SHOW - _full_t) / 0.18, 0.0, 1.0)
		var zoom := 1.0 if Access.reduced_motion else lerpf(1.35, 1.0, ease(k, 0.4))
		Sketch.stamp(self, "Validé", CARD.get_center() + Vector2(0.0, 4.0), 24, Sketch.STAMP, -0.1, zoom)


func _draw_pile(ink: Color) -> void:
	for k in pile:
		var c := PILE_POS + Vector2((k % 2) * 3.0 - 1.5, -4.0 * k)
		if k == pile - 1 and _arrive > 0.0:
			c += Vector2(26.0, -18.0) * ease(_arrive, 2.0)
		var r := Rect2(c - SHEET * 0.5, SHEET)
		Sketch.rrect(self, r, 3.0, Access.paper(Sketch.CREAM), Color(ink, 0.85), 1.6, 600.0 + k, false)
		if k == pile - 1:
			draw_line(r.position + Vector2(8.0, 9.0), r.position + Vector2(30.0, 9.0), Color(ink, 0.55), 2.0)
			draw_line(r.position + Vector2(8.0, 16.0), r.position + Vector2(40.0, 16.0), Color(ink, 0.3), 1.4)
			draw_line(r.position + Vector2(8.0, 22.0), r.position + Vector2(34.0, 22.0), Color(ink, 0.3), 1.4)
	# le tampon : il tombe sur le reçu puis se relève (aucun mouvement en mouvements réduits)
	if _drop > 0.0 and not Access.reduced_motion:
		var al := clampf(_drop * 2.5, 0.0, 1.0)
		var down := clampf((_drop - 0.6) / 0.4, 0.0, 1.0)
		var by := _top().y - 22.0 - (1.0 - down) * 30.0
		var x := PILE_POS.x
		Sketch.rrect(self, Rect2(x - 6.0, by - 30.0, 12.0, 22.0), 4.0, Color(Sketch.WOOD, al), Color(ink, al), 1.8, 650.0, false)
		draw_circle(Vector2(x, by - 33.0), 8.0, Color(Sketch.WOOD_DARK, al))
		draw_arc(Vector2(x, by - 33.0), 8.0, 0.0, TAU, 16, Color(ink, al), 1.8)
		Sketch.rrect(self, Rect2(x - 18.0, by - 9.0, 36.0, 10.0), 3.0, Color(Sketch.SLATE, al), Color(ink, al), 1.8, 651.0, false)
		draw_rect(Rect2(x - 15.0, by + 1.0, 30.0, 3.0), Color(Sketch.STAMP, 0.85 * al))
