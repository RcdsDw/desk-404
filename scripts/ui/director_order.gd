class_name DirectorOrder
extends Control
## La commande du Directeur, au coin gauche du guichet, avec la carte de pointage (choix de l'utilisateur, 11 déc. 2026 :
## « au coin mais avec la carte de pointage, j'aime pas sur le registre et sur le classeur au fond » ; refaite le 12 déc. :
## « les papiers de commande et de tampon à gauche sont moches ») : un bon de commande peint (dev/styles/v3_src/papiers.py,
## art/directeur/commande.png), un double carbone vert d'eau arraché d'un carnet (le haut perforé), punaisé au laiton
## sous la fiche de l'âme, large comme un vrai bon. Le jeu y écrit, avec ses polices : le titre imprimé (« Commande »),
## à gauche ce qu'il faut faire (« Sans erreur », « Espoir » avec la pastille de l'aura…) et à droite le compte
## (« 12 / 40 ») ; dessous, la barre et, à droite, la prime avec l'icône de sa monnaie. La logique est dans
## `DirectorOrders` (`Game.orders`).
##
## Elle arrive quand la commande arrive (la note de service passe par le Narrateur et la fiche de note), se tamponne
## « EXAUCÉE » (`STAMP_WORD`, au rouge des tampons) quand elle est remplie (la barre finit de se remplir, la prime
## s'envole à sa droite ; sous le tampon, tout s'efface sauf le titre : EXAUCÉE se lit seul), puis repart. Survol : la
## consigne entière, la prime en toutes lettres ; clic, ou Entrée quand elle a le focus : la note de service se relit.
## C'est aussi elle qui fait arriver les commandes (`Game.orders.try_issue`, à chaque image, guichet visible), et seulement
## dans une vraie partie (`SaveManager.autosave_enabled`) : l'écran titre et les tests n'en reçoivent pas (`force_live`).
##
## Sa place, avec la carte de pointage (`ReceiptTray`), dans le coin du guichet (x 0..170, entre la fiche de l'âme, dont
## le bas descend jusqu'à y 449, et le tapis, y ≥ 567 ; la façade de bois commence à x 56, à gauche c'est la pièce) : les
## deux papiers l'un sous l'autre (la disposition « en pile », gardée parmi trois pistes le 12 déc.), le bon en haut,
## aligné sur la fiche de l'âme, la carte en dessous ; chacun sa punaise, plantée dans le bois (`CORNER` pour le bon), le
## bon dépasse du coin du guichet comme la fiche au-dessus. Les deux primes partent à droite, sur la façade libre. Rien ne
## monte jusqu'au plateau : la fiche de l'âme, même la plus haute, ne touche ni la punaise, ni le bon. ReceiptTray lit la
## place de la carte ici (`CARD`), pour que les deux ne fassent qu'un. Plan « devant » : posé juste sous le premier écran
## de main, devant la façade du guichet et la carte ; il prend la teinte de la pièce, un peu relevée la nuit pour rester
## lisible (`tint_of` ; le texte reste à l'encre pleine). Mouvements réduits : il apparaît et s'efface, sans geste.
## dev/commande_place_test vérifie que rien n'est caché ni mal recouvert.

signal read_requested(from_text: String, text: String)

const W := 138.0                      # le bon : large comme la colonne de la fiche de l'âme au-dessus
const H := 62.0
const FS_HEAD := 15                   # le titre imprimé
const FS_LABEL := 16                  # la consigne (réduite jusqu'à 14 px si elle est longue)
const FS_PROGRESS := 16
const FS_PRIME := 15
const FS_STAMP := 15                  # EXAUCÉE, en travers du bon (dev/text_fit_test : il y tient, penché)
const STAMP_ANGLE := -0.08
const DROP_TIME := 0.6
const HOLD_DONE := 2.2                # le bon tamponné reste un moment avant de repartir
const FLOAT_FS := 30                  # la prime qui s'envole : comme les gains du guichet
const FLOAT_OUTLINE := 8
## D'où part la prime (haut de sa première ligne, en coordonnées du bon : à sa droite, sur la façade libre), et de
## combien elle monte : jamais jusqu'à la fiche de l'âme (dev/commande_place_test).
const PRIME_AT := Vector2(W + 6.0, 22.0)
const PRIME_RISE := 20.0
const BAR_TIME := 0.35                # la barre avance
const BAR_FILL_TIME := 0.15           # remplie : la barre finit de se remplir, puis le tampon s'abat
## Le balancement du bon autour de sa punaise, à son arrivée (radians), amorti : un bon large ne fait que frémir, ses
## coins du haut ne montent jamais jusqu'à la fiche de l'âme (dev/commande_place_test).
const SWING := 0.025
const SWING_TIME := 1.1
const LIFT := 3.0                     # il descend sur sa punaise de si haut (jamais jusqu'à la fiche de l'âme)
## Le papier peint du bon (papiers.py SAGE : un vert d'eau à peine pastel, le vert d'eau choisi le 11 déc.), pour les
## mesures ; le vert de la barre ; l'impression du titre, en vert sombre comme un formulaire imprimé en couleur.
const PAPER := Color("#e2e9d4")
const STUB := Color("#8dbb97")        # Sketch.SAGE
const PRINT := Color("#33483a")
const BAR_LINE := Color("#3e5646")    # le cadre de la barre, au vert de l'impression du bon (papiers.py SAGE_PRINT)
const DOT_W := 12.0                   # la pastille de l'aura devant le nom d'une émotion
## La nuit, le papier du bon et de la carte prend la teinte de la pièce mêlée de tant de blanc : le texte à l'encre et
## EXAUCÉE y gardent 4,5:1 (dev/a11y_test).
const NIGHT_LIFT := 0.25

## La place du bon à l'écran, et sa punaise (en coordonnées du bon) : il pivote autour d'elle.
const RECT := Rect2(30.0, 452.0, W, H)
const EYE := Vector2(69.0, 3.5)
## La punaise du bon, dans le bois de la façade (RECT.position + EYE ; la façade commence à x 56).
const CORNER := Vector2(99.0, 455.5)
## L'image peinte du bon (ombre et punaise comprises), à l'écran : art/directeur/commande.png (papiers.py ORDER_FRAME).
const FRAME := Rect2(26.0, 448.0, 148.0, 74.0)
const TEX := preload("res://art/directeur/commande.png")
## La carte de pointage, sous le bon, punaisée elle aussi (ReceiptTray la dessine ici).
const CARD := Rect2(44.0, 518.0, 116.0, 46.0)
## Les cases du texte, en coordonnées du bon (ligne de base en bas de case, -4 px) : le titre sous la punaise (le filet
## imprimé passe dessous, y 26) ; la consigne à gauche, le compte à droite ; la barre à gauche de la prime.
const CELLS := {
	"title": Rect2(6.0, 8.0, 126.0, 16.0), "label": Rect2(6.0, 28.0, 80.0, 16.0), "progress": Rect2(86.0, 28.0, 46.0, 16.0),
	"bar": Rect2(7.0, 46.0, 58.0, 8.0), "prime": Rect2(68.0, 42.0, 64.0, 16.0),
}
## Le mot du tampon d'une commande remplie, au rouge des tampons (choisi le 11 déc. 2026, au lieu de « HONORÉE »).
const STAMP_WORD := "EXAUCÉE"

## true : les commandes arrivent aussi hors d'une vraie partie (tests, captures).
static var force_live: bool = false


## La teinte du papier de l'étiquette et de la carte sous la teinte `room` de la pièce : la même, un peu relevée la nuit.
static func tint_of(room: Color) -> Color:
	return Color(room.lerp(Color.WHITE, NIGHT_LIFT), 1.0)


## L'avancement tel qu'il est écrit sur l'étiquette (« 12 / 40 » : l'unité est dans la consigne et l'infobulle).
static func progress_for(order: Dictionary) -> String:
	return "%d / %d" % [int(order.get("count", 0)), int(order.get("goal", 0))]


## La part remplie de la barre (0..1).
static func ratio_of(order: Dictionary) -> float:
	var goal := int(order.get("goal", 0))
	return clampf(float(order.get("count", 0)) / float(goal), 0.0, 1.0) if goal > 0 else 0.0


## Le tampon d'une commande remplie, sous le titre, au milieu de ce qui s'efface sous lui (la consigne, la barre, le compte
## et la prime, qui s'envole) ; `stamp_extent` donne ce qu'il couvre une fois penché (dev/text_fit_test : dans
## l'étiquette, sous le titre).
static func stamp_center() -> Vector2:
	var title: Rect2 = CELLS["title"]
	return Vector2(RECT.size.x * 0.5, (title.end.y + RECT.size.y) * 0.5)


static func stamp_extent(word: String) -> Rect2:
	var w := Ui.title.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, FS_STAMP).x + 18.0
	var h := FS_STAMP + 12.0
	var cw := absf(cos(STAMP_ANGLE))
	var sw := absf(sin(STAMP_ANGLE))
	var ext := Vector2(w * cw + h * sw, w * sw + h * cw)
	return Rect2(stamp_center() - ext * 0.5, ext)


## La teinte du papier : celle de la pièce, un peu relevée la nuit (`tint_of`).
func paper_tint() -> Color:
	return tint_of(Background.room_tint)

var _order: Dictionary = {}           # la commande montrée (y compris honorée, tant que la fiche est là)
var _honored: bool = false
var _stamp_k: float = 0.0             # 0 : pas de tampon, 1 : posé
var _drawn_stamp: float = 0.0         # valeur de `_stamp_k` au dernier dessin
var _bar_k: float = 0.0               # la part de la barre montrée (elle avance en douceur vers le compte)
var _drawn_bar: float = -1.0          # valeur de `_bar_k` au dernier dessin
var _bar_tw: Tween
var _swing_t: float = -1.0            # temps depuis le début du balancement (< 0 : immobile)
var _swing_a: float = 0.0             # son ampleur au départ
var _drop: float = 1.0:               # 0 : pas encore là (au-dessus de son clou), 1 : pendue
	set(value):
		_drop = value
		_place_node()
var _tw: Tween
var _tint_seen: Color = Color(0, 0, 0, 0)
var _tint_acc: float = 0.0            # la teinte de l'heure n'est relue que 10 fois par seconde
var _acc_version: int = -1


func _init() -> void:
	position = RECT.position
	size = RECT.size
	pivot_offset = EYE   # elle pivote autour de son clou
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
	_restack.call_deferred()   # main pose la fiche avant le guichet ; la pile de reçus, la carte et les écrans viennent après
	if orders.has_order():   # partie chargée : la commande en cours est déjà là
		_show(orders.active, false)


## Devant la façade : la fiche passe juste sous le premier écran (Overlay) de main, donc devant le guichet et la carte de
## pointage, sous les écrans.
func _restack() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var target := -1
	for c: Node in parent.get_children():
		if c is Overlay:
			target = c.get_index()
			break
	if target >= 0:
		parent.move_child(self, target - 1 if get_index() < target else target)
	_place_node()


## Pose le nœud selon `_drop` (0 : pas encore là, 1 : pendue) : l'étiquette descend sur son clou en paraissant (de LIFT
## pixels ; à moitié visible, elle est déjà sous la fiche de l'âme). Le nœud ne fait que bouger : rien n'est redessiné.
func _place_node() -> void:
	var k := clampf(_drop, 0.0, 1.0)
	var ease_k := 1.0 - pow(1.0 - k, 3.0)   # elle ralentit en se posant
	position = RECT.position + Vector2(0.0, -LIFT * (1.0 - ease_k))
	self_modulate.a = clampf(k * 2.0, 0.0, 1.0)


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
	# la teinte de l'heure ne bouge qu'au crépuscule et à l'aube : relue 10 fois par seconde
	_tint_acc += delta
	if _tint_acc >= 0.1 or _acc_version != Access.version:
		_tint_acc = 0.0
		var tint := paper_tint()
		if not tint.is_equal_approx(_tint_seen) or _acc_version != Access.version:
			_tint_seen = tint
			_acc_version = Access.version
			redraw = true
	# l'étiquette se balance autour de son clou, de moins en moins (le nœud tourne : pas de redessin)
	if _swing_t >= 0.0:
		_swing_t += delta
		if _swing_t >= SWING_TIME or Access.reduced_motion:
			_swing_t = -1.0
			rotation = 0.0
		else:
			rotation = _swing_a * exp(-3.2 * _swing_t / SWING_TIME) * sin(_swing_t * TAU * 1.6)
	# descendre, se poser, se balancer ne font que bouger le nœud : on ne redessine que ce qui change dessus
	if redraw or not is_equal_approx(_stamp_k, _drawn_stamp) or not is_equal_approx(_bar_k, _drawn_bar):
		queue_redraw()


## Un balancement amorti de l'étiquette (à son arrivée, quand le compte avance) ; rien en mouvements réduits.
func _swing(amount: float) -> void:
	if Access.reduced_motion:
		return
	_swing_a = amount
	_swing_t = 0.0


# --- Ce que dit Game.orders ----------------------------------------------------------------------------------------------

func _on_arrived(order: Dictionary) -> void:
	_show(order, not Access.reduced_motion)


func _on_progressed(order: Dictionary) -> void:
	_order = order.duplicate()
	_bar_to(ratio_of(_order), BAR_TIME)   # la barre avance : c'est elle qui le montre, le compte reste net
	_swing(SWING * 0.35)
	_refresh_tip()
	queue_redraw()


## La barre va jusqu'à `k` en `secs` secondes (d'un coup en mouvements réduits).
func _bar_to(k: float, secs: float) -> void:
	if _bar_tw:
		_bar_tw.kill()
	if Access.reduced_motion or secs <= 0.0 or not visible:
		_bar_k = k
		return
	_bar_tw = create_tween()
	_bar_tw.tween_property(self, "_bar_k", k, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_completed(order: Dictionary, paid: Dictionary) -> void:
	_order = order.duplicate()
	_order["count"] = int(_order["goal"])
	_honored = true
	tooltip_text = ""
	if _tw:
		_tw.kill()
	if _bar_tw:
		_bar_tw.kill()
	visible = true
	_drop = 1.0
	modulate.a = 1.0
	_tw = create_tween()
	if Access.reduced_motion:
		_bar_k = 1.0
		_stamp_k = 1.0
		_stamp_sounds()
	else:
		_stamp_k = 0.0
		if _bar_k < 1.0:   # la barre finit de se remplir, puis le tampon s'abat
			_tw.tween_property(self, "_bar_k", 1.0, BAR_FILL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tw.tween_callback(_stamp_sounds)
		_tw.tween_property(self, "_stamp_k", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(HOLD_DONE)
	_tween_away(_tw)
	_float_prime(paid)
	queue_redraw()


func _stamp_sounds() -> void:
	Audio.sfx("stamp")
	Audio.sfx("ting")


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
	modulate.a = 1.0
	visible = true
	_refresh_tip()
	if _bar_tw:
		_bar_tw.kill()
	_bar_k = ratio_of(_order)
	if _tw:
		_tw.kill()
	if fall:
		# elle descend sur son clou et se balance
		_drop = 0.0
		_tw = create_tween()
		_tw.tween_property(self, "_drop", 1.0, DROP_TIME * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tw.tween_callback(func() -> void:
			Audio.sfx("paper")
			_swing(SWING))
	else:
		_drop = 1.0
	queue_redraw()


## La fiche s'en va : l'étiquette se décroche de son clou en s'effaçant (mouvements réduits : elle s'efface sur place).
func _tween_away(tw: Tween) -> void:
	if Access.reduced_motion:
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
	else:
		tw.tween_property(self, "_drop", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		visible = false
		modulate.a = 1.0
		rotation = 0.0
		_swing_t = -1.0
		_drop = 1.0
		_order = {}
		_honored = false
		_stamp_k = 0.0)


func _refresh_tip() -> void:
	tooltip_text = Ui.wrap_tip(DirectorOrders.tooltip_text(_order) + " Un clic relit la note.") if not _order.is_empty() else ""


## La prime s'envole à droite de l'étiquette (EXAUCÉE reste net, la fiche de l'âme au-dessus n'est pas touchée), avec
## l'icône de sa monnaie et le liseré crème des gains du guichet.
func _float_prime(paid: Dictionary) -> void:
	var parts: Array[String] = []
	if not (paid["ee"] as BigNum).is_zero():
		parts.append("{ee} +%s" % (paid["ee"] as BigNum).format())
	if not (paid["pn"] as BigNum).is_zero():
		parts.append("{pn} +%s" % (paid["pn"] as BigNum).format())
	if int(paid["tk"]) > 0:
		parts.append("{tk} +%d" % int(paid["tk"]))
	var y := PRIME_AT.y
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
		tag.draw.connect(func() -> void:
			CurrencyIcons.text(tag, s, Vector2(0.0, base), FLOAT_FS, Sketch.INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, FLOAT_OUTLINE))
		var start := Vector2(PRIME_AT.x, y)
		tag.position = start
		add_child(tag)
		var tw := create_tween()
		if not Access.reduced_motion:
			tw.tween_property(tag, "position:y", start.y - PRIME_RISE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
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
	_drawn_bar = _bar_k
	if _order.is_empty():
		return
	_draw_card()
	if has_focus():
		Ui.focus_ring(self, Rect2(Vector2.ZERO, size), 6.0)


## Le bon peint (papier, punaise, filet imprimé : une image, à la teinte de l'heure), puis ce que le jeu y écrit : le
## titre imprimé, la consigne, le compte, la barre, la prime ; rempli : EXAUCÉE en travers, seul sous le titre.
func _draw_card() -> void:
	var tint := paper_tint()
	var printed: Color = Access.ink_col if Access.high_contrast else PRINT
	var ink := Access.ink_col
	draw_texture_rect(TEX, Rect2(FRAME.position - RECT.position, FRAME.size), false, tint)
	var t: Rect2 = CELLS["title"]
	Sketch.text_fit(self, "Commande", t.get_center().x, t.end.y - 4.0, FS_HEAD, t.size.x, printed, Ui.title)
	# remplie : la consigne, la barre (pleine), le compte et la prime (qui s'envole) s'effacent sous le tampon, EXAUCÉE se
	# lit seul sur le papier
	var body_a := 1.0 - clampf(_stamp_k, 0.0, 1.0) if _honored else 1.0
	if body_a > 0.0:
		_draw_label(Color(ink, body_a), CELLS["label"], tint, body_a)
		_draw_bar(CELLS["bar"], tint, body_a)
		var pr: Rect2 = CELLS["progress"]
		var prog := progress_for(_order)
		var pfs := Sketch.fit_size(Ui.body, prog, FS_PROGRESS, pr.size.x, 14)
		draw_string(Ui.body, Vector2(pr.position.x, pr.end.y - 4.0), prog, HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x, pfs,
				Color(ink, body_a))
		var mr: Rect2 = CELLS["prime"]
		var prime := DirectorOrders.prime_text(_order)
		var mfs := CurrencyIcons.fit_size(prime, FS_PRIME, mr.size.x, 14)
		CurrencyIcons.text(self, prime, Vector2(mr.position.x, mr.end.y - 4.0), mfs, Color(ink, body_a),
				HORIZONTAL_ALIGNMENT_RIGHT, mr.size.x)
	if _stamp_k > 0.0:
		# l'encre du tampon est sur le papier : elle prend la teinte de l'heure avec lui
		var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
		Sketch.stamp(self, STAMP_WORD, stamp_center(), FS_STAMP, Access.stamp_col * tint, STAMP_ANGLE, zoom)


## Le contour du bon (pour les tests de place : son balancement ne monte pas sur la fiche de l'âme).
func _outline() -> PackedVector2Array:
	return PackedVector2Array([Vector2.ZERO, Vector2(W, 0.0), Vector2(W, H), Vector2(0.0, H)])


## La consigne, à gauche ; pour une commande d'émotion, la pastille de la couleur de l'aura devant le nom (deuxième indice
## que la couleur seule). Ligne de base au bas de la case (-4 px), réduite jusqu'à 14 px si elle est longue. `a` : son
## opacité (elle s'efface sous le tampon).
func _draw_label(ink: Color, r: Rect2, tint: Color, a: float = 1.0) -> void:
	var label := DirectorOrders.label_text(_order)
	var emotion := int(_order.get("emotion", -1))
	var dot := DOT_W if emotion >= 0 else 0.0
	var fs := Sketch.fit_size(Ui.body, label, FS_LABEL, r.size.x - dot, 14)
	var x0 := r.position.x
	var base_y := r.end.y - 4.0
	if emotion >= 0:
		var col: Color = ItemsData.EMOTIONS[emotion]["color"]
		Sketch.circle(self, Vector2(x0 + 4.5, base_y - 5.5), 4.5, Color(col * tint, a), Color(Sketch.INK * tint, a), 1.4)
	draw_string(Ui.body, Vector2(x0 + dot, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)


## La barre, comme imprimée sur le bon : son lit (le vert d'eau à peine plus sombre) et son cadre (le vert sombre de
## l'impression), remplie de vert franc jusqu'à `_bar_k`, d'un bout arrondi. `a` : son opacité (elle s'efface sous le
## tampon).
func _draw_bar(r: Rect2, tint: Color, a: float = 1.0) -> void:
	var bed := Sketch.rrect_pts(r, r.size.y * 0.45, 3)
	draw_colored_polygon(bed, Color(PAPER.lerp(BAR_LINE, 0.10) * tint, a))
	var k := clampf(_bar_k, 0.0, 1.0)
	if k > 0.0:
		var inner := r.grow(-1.6)
		var w := maxf(inner.size.x * k, inner.size.y)
		draw_colored_polygon(Sketch.rrect_pts(Rect2(inner.position, Vector2(w, inner.size.y)), inner.size.y * 0.5, 2),
				Color(STUB.darkened(0.12) * tint, a))
	var edge := bed.duplicate()
	edge.append(bed[0])
	draw_polyline(edge, Color(BAR_LINE * tint, a), Access.line_w(1.0), true)
