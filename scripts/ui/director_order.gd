class_name DirectorOrder
extends Control
## La commande du Directeur, épinglée par un aimant sur la façade du classeur de droite : une petite fiche crème avec son
## titre (« Commande »), ce qu'il faut faire (« Sans erreur », « Espoir » avec la pastille de l'aura…), où on en est
## (« 12 / 40 âmes ») et la prime, avec l'icône de sa monnaie. La logique est dans `DirectorOrders` (`Game.orders`).
##
## Elle tombe du plafond quand la commande arrive (la note de service passe par le Narrateur et la fiche de note), se
## tamponne « NICKEL » (`stamp_word`) quand elle est remplie (la prime s'envole au-dessus), puis remonte. Survol : la consigne entière,
## la prime en toutes lettres ; clic, ou Entrée quand elle a le focus : la note de service se relit.
## C'est aussi elle qui fait arriver les commandes (`Game.orders.try_issue`, à chaque image, guichet visible), et seulement
## dans une vraie partie (`SaveManager.autosave_enabled`) : l'écran titre et les tests n'en reçoivent pas (`force_live`).
##
## Place : `SLIP` = Rect2(764, 296, 86, 92), sur la façade du classeur de droite (767..873 × 300..388), à gauche du fil de
## la poire (x 852) ; la bulle de l'âme s'arrête à x 756. Posée par main.gd AVANT le guichet : la capsule qui tombe, l'âme,
## les bulles et les stagiaires passent devant elle, et le plateau du guichet (y ≥ 388) la coupe comme il coupe le classeur.
## Teinte de l'heure sur le papier et sur l'encre de son tampon (le texte reste à l'encre pleine) ; mouvements réduits :
## elle apparaît et s'efface.

signal read_requested(from_text: String, text: String)

const SLIP := Rect2(764.0, 296.0, 86.0, 92.0)
const W := 86.0
const H := 92.0
const TILT := -0.035                  # un rien de travers, comme posée à la main
const FS_HEAD := 14
const FS_LABEL := 17
const FS_PROGRESS := 16
const FS_PRIME := 16
const TEXT_W := 74.0                  # largeur utile du texte
const HEAD_Y := 21.0                  # lignes de base
const LABEL_Y := 41.0
const PROGRESS_Y := 61.0
const PRIME_Y := 82.0
const MAGNET := Vector2(0.0, 2.0)     # l'aimant brique qui la tient, en haut au milieu
const STAMP_AT := Vector2(0.0, 52.0)
const DROP_TIME := 0.6
const HOLD_DONE := 2.2                # la fiche tamponnée reste un moment avant de remonter
const FLOAT_FS := 30                  # la prime qui s'envole : comme les gains du guichet
const FLOAT_OUTLINE := 8

## true : les commandes arrivent aussi hors d'une vraie partie (tests, captures).
static var force_live: bool = false
## Le mot du tampon d'une commande remplie, au rouge des tampons (11 déc. 2026 : « HONORÉE » ne convenait pas). Les
## propositions, montrées sur captures : STAMP_WORDS ; la première est celle du jeu.
const STAMP_WORDS: Array[String] = ["NICKEL", "TRAITÉE", "BOUCLÉE", "SERVIE", "EXAUCÉE"]
static var stamp_word: String = STAMP_WORDS[0]

var _order: Dictionary = {}           # la commande montrée (y compris honorée, tant que la fiche est là)
var _honored: bool = false
var _stamp_k: float = 0.0             # 0 : pas de tampon, 1 : posé
var _drawn_stamp: float = 0.0         # valeur de `_stamp_k` au dernier dessin
var _pulse: float = 0.0               # avancement qui vient de bouger (petit battement du chiffre)
var _drop: float = 1.0:               # 0 : au-dessus de l'écran, 1 : épinglée
	set(value):
		_drop = value
		position.y = lerpf(-H - 24.0, SLIP.position.y, _drop)
var _tw: Tween
var _tint_seen: Color = Color(0, 0, 0, 0)
var _acc_version: int = -1


func _init() -> void:
	position = SLIP.position
	size = SLIP.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	visible = false


func _ready() -> void:
	var orders: DirectorOrders = Game.orders
	orders.arrived.connect(_on_arrived)
	orders.progressed.connect(_on_progressed)
	orders.completed.connect(_on_completed)
	orders.withdrawn.connect(_on_withdrawn)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	if orders.has_order():   # partie chargée : la commande en cours est déjà épinglée
		_show(orders.active, false)


func _exit_tree() -> void:
	var orders: DirectorOrders = Game.orders
	for pair: Array in [[orders.arrived, _on_arrived], [orders.progressed, _on_progressed],
			[orders.completed, _on_completed], [orders.withdrawn, _on_withdrawn]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])


func _process(delta: float) -> void:
	if force_live or SaveManager.autosave_enabled:
		Game.orders.try_issue(not Game.capsule_hold)
	if not visible:
		return
	var redraw := false
	if _pulse > 0.0:
		_pulse = maxf(_pulse - delta / 0.35, 0.0)
		redraw = true
	var tint := Background.room_tint
	if not tint.is_equal_approx(_tint_seen) or _acc_version != Access.version:
		_tint_seen = tint
		_acc_version = Access.version
		redraw = true
	if redraw or not is_equal_approx(_stamp_k, _drawn_stamp):   # le glissement ne fait que bouger le nœud : pas de redessin
		queue_redraw()


# --- Ce que dit Game.orders ----------------------------------------------------------------------------------------------

func _on_arrived(order: Dictionary) -> void:
	_show(order, not Access.reduced_motion)


func _on_progressed(order: Dictionary) -> void:
	_order = order.duplicate()
	_pulse = 0.0 if Access.reduced_motion else 1.0
	_refresh_tip()
	queue_redraw()


func _on_completed(order: Dictionary, paid: Dictionary) -> void:
	_order = order.duplicate()
	_order["count"] = int(_order["goal"])
	_honored = true
	tooltip_text = ""
	Audio.sfx("stamp")
	Audio.sfx("ting")
	if _tw:
		_tw.kill()
	visible = true
	_drop = 1.0
	modulate.a = 1.0
	_tw = create_tween()
	if Access.reduced_motion:
		_stamp_k = 1.0
	else:
		_stamp_k = 0.0
		_tw.tween_property(self, "_stamp_k", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(HOLD_DONE)
	_tween_away(_tw)
	_float_prime(paid)
	queue_redraw()


func _on_withdrawn() -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tween_away(_tw)


# --- Montrer, cacher ------------------------------------------------------------------------------------------------------

func _show(order: Dictionary, fall: bool) -> void:
	_order = order.duplicate()
	_honored = false
	_stamp_k = 0.0
	_pulse = 0.0
	modulate.a = 1.0
	visible = true
	_refresh_tip()
	if _tw:
		_tw.kill()
	if fall:
		_drop = 0.0
		_tw = create_tween()
		_tw.tween_property(self, "_drop", 1.0, DROP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tw.tween_callback(func() -> void: Audio.sfx("paper"))
	else:
		_drop = 1.0
	queue_redraw()


## La fiche s'en va : elle remonte vers le plafond (mouvements réduits : elle s'efface sur place).
func _tween_away(tw: Tween) -> void:
	if Access.reduced_motion:
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
	else:
		tw.tween_property(self, "_drop", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
		_drop = 1.0
		_order = {}
		_honored = false
		_stamp_k = 0.0)


func _refresh_tip() -> void:
	tooltip_text = Ui.wrap_tip(DirectorOrders.tooltip_text(_order) + " Un clic relit la note.") if not _order.is_empty() else ""


## La prime s'envole au-dessus de la fiche, avec l'icône de sa monnaie et le liseré crème des gains du guichet.
func _float_prime(paid: Dictionary) -> void:
	var parts: Array[String] = []
	if not (paid["ee"] as BigNum).is_zero():
		parts.append("{ee} +%s" % (paid["ee"] as BigNum).format())
	if not (paid["pn"] as BigNum).is_zero():
		parts.append("{pn} +%s" % (paid["pn"] as BigNum).format())
	if int(paid["tk"]) > 0:
		parts.append("{tk} +%d" % int(paid["tk"]))
	var y := -6.0
	# un écran plein (l'Atelier, où se finit une réparation…) couvre la fiche : la prime passe dessous, pas par-dessus
	var covered := false
	if get_parent() != null:
		for n in get_parent().get_children():
			if n is Overlay and (n as Overlay).visible:
				covered = true
	for s: String in parts:
		var tag := Control.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.z_index = 0 if covered else 10
		var base := Ui.body.get_ascent(FLOAT_FS)
		var w := CurrencyIcons.width(s, FLOAT_FS)
		tag.draw.connect(func() -> void:
			CurrencyIcons.text(tag, s, Vector2(0.0, base), FLOAT_FS, Sketch.INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, FLOAT_OUTLINE))
		var start := Vector2(minf(W - w, 0.0) - 6.0, y)   # vers la gauche : le bord droit du guichet est à x 880
		tag.position = start
		add_child(tag)
		var tw := create_tween()
		if not Access.reduced_motion:
			tw.tween_property(tag, "position:y", start.y - 70.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(tag, "modulate:a", 0.0, 1.1).set_delay(0.5)
		tw.tween_callback(tag.queue_free)
		y += 36.0


# --- Clic, clavier ----------------------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not (click or Ui.kb_accept(event)):
		return
	accept_event()
	if _order.is_empty() or _honored:
		return
	Audio.sfx("paper")
	read_requested.emit(DirectorOrders.sender(), DirectorOrders.note_text(_order))


# --- Dessin -------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	_drawn_stamp = _stamp_k
	if _order.is_empty():
		return
	var tint := Background.room_tint
	var paper := Access.paper(Sketch.CREAM) * Color(tint, 1.0)
	var ink := Access.ink_col
	draw_set_transform(Vector2(W * 0.5, 0.0), 0.0 if Access.reduced_motion else TILT, Vector2.ONE)
	Sketch.rrect(self, Rect2(-W * 0.5, 0.0, W, H), 5.0, paper, Sketch.INK, Access.line_w(2.0), 31.0, false)
	draw_rect(Rect2(-W * 0.5 + 9.0, 0.0, W - 18.0, 4.0), Color(Sketch.ACCENT, 0.55) * Color(tint, 1.0))
	# l'aimant : un bouton brique, un reflet
	Sketch.circle(self, MAGNET, 5.5, Sketch.STAMP * Color(tint, 1.0), Sketch.INK, Access.line_w(1.6))
	draw_circle(MAGNET + Vector2(-1.6, -1.6), 1.6, Color(Sketch.WHITE, 0.8))
	Sketch.text_fit(self, "Commande", 0.0, HEAD_Y, FS_HEAD, TEXT_W, Access.accent_col, Ui.title)
	if not _honored:   # honorée : le tampon prend la place de la consigne et du compte
		_draw_label(ink)
		var prog := DirectorOrders.progress_text(_order)
		var fs := Sketch.fit_size(Ui.body, prog, FS_PROGRESS, TEXT_W, 14)
		var grow := 1.0 + 0.14 * _pulse
		draw_set_transform(Vector2(W * 0.5, PROGRESS_Y - 5.0), 0.0 if Access.reduced_motion else TILT, Vector2(grow, grow))
		var pw := Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Ui.body, Vector2(-pw * 0.5, 5.0), prog, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)
		draw_set_transform(Vector2(W * 0.5, 0.0), 0.0 if Access.reduced_motion else TILT, Vector2.ONE)
	CurrencyIcons.text_fit(self, DirectorOrders.prime_text(_order), 0.0, PRIME_Y, FS_PRIME, TEXT_W, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _stamp_k > 0.0:
		# l'encre du tampon est sur le papier : elle prend la teinte de l'heure avec lui (la nuit, elle reste à 4,5:1)
		var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
		Sketch.stamp(self, stamp_word, Vector2(W * 0.5, 0.0) + STAMP_AT, 15, Access.stamp_col * Color(tint, 1.0), -0.22, zoom)
	if has_focus():
		Ui.focus_ring(self, Rect2(Vector2.ZERO, size), 6.0)


## Le titre court ; pour une commande d'émotion, la pastille de la couleur de l'aura devant le nom (deuxième indice que
## la couleur seule).
func _draw_label(ink: Color) -> void:
	var label := DirectorOrders.label_text(_order)
	var emotion := int(_order.get("emotion", -1))
	var dot := 12.0 if emotion >= 0 else 0.0
	var fs := Sketch.fit_size(Ui.body, label, FS_LABEL, TEXT_W - dot, 14)
	var lw := Ui.body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := -(lw + dot) * 0.5
	if emotion >= 0:
		var col: Color = ItemsData.EMOTIONS[emotion]["color"]
		Sketch.circle(self, Vector2(x0 + 4.5, LABEL_Y - 5.5), 4.5, col, Sketch.INK, 1.4)
	draw_string(Ui.body, Vector2(x0 + dot, LABEL_Y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)
