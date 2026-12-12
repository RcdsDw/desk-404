class_name DirectorOrder
extends Control
## La commande du Directeur, au coin gauche du guichet, avec la carte de pointage (choix de l'utilisateur, 11 déc. 2026 :
## « au coin mais avec la carte de pointage, j'aime pas sur le registre et sur le classeur au fond ») : une étiquette
## vert d'eau, qu'on voit d'un coup d'œil sur le bois du guichet, avec son titre (« Commande »), ce qu'il faut faire
## (« Sans erreur », « Espoir » avec la pastille de l'aura…), une barre qui se remplit et le compte (« 12 / 40 »), puis la
## prime, avec l'icône de sa monnaie. La logique est dans `DirectorOrders` (`Game.orders`).
##
## Elle arrive quand la commande arrive (la note de service passe par le Narrateur et la fiche de note), se tamponne
## « EXAUCÉE » (`stamp_word`, au rouge des tampons) quand elle est remplie (la barre finit de se remplir, la prime
## s'envole au-dessus), puis repart. Survol : la consigne entière, la prime en toutes lettres ; clic, ou Entrée quand elle a
## le focus : la note de service se relit.
## C'est aussi elle qui fait arriver les commandes (`Game.orders.try_issue`, à chaque image, guichet visible), et seulement
## dans une vraie partie (`SaveManager.autosave_enabled`) : l'écran titre et les tests n'en reçoivent pas (`force_live`).
##
## Deux dispositions avec la carte de pointage (`ReceiptTray`, place « coin »), toutes deux dans le coin du guichet
## (x 0..87, entre la fiche de l'âme, y ≤ 450, et le tapis, y ≥ 567 ; l'aimant du Tri commence à x 88) ; réglage `coin`, à
## régler AVANT de créer la scène du jeu (`DESK404_COIN=ficelle|agrafee` l'impose au lancement) :
##   ficelle (par défaut) : l'étiquette est enfilée sur la ficelle de la carte, entre le clou et la carte ;
##   agrafee : la carte pend sous le plateau, la commande est agrafée sous la carte.
## La carte y est couchée (dix cases en deux rangées de cinq) : ReceiptTray lit sa place ici (`card_rect_of`), pour que
## les deux ne fassent qu'une disposition. Plan « devant » : posée juste sous le premier écran de main, devant la façade du
## guichet et la carte ; elle prend la teinte de la pièce (le texte reste à l'encre pleine). Mouvements réduits : elle
## apparaît et s'efface, sans geste. dev/commande_place_test vérifie que rien n'est caché ni mal recouvert.
## Les places d'essai du 11 déc. (en tête ou en pied du registre, sur le classeur de droite) sont retirées.

signal read_requested(from_text: String, text: String)

const W := 80.0                       # l'étiquette (les deux dispositions)
const FS_HEAD := 14                   # le titre imprimé
const FS_LABEL := 16                  # la consigne (réduite jusqu'à 14 px si elle est longue)
const FS_PROGRESS := 15
const FS_PRIME := 15
const FS_STAMP := 13                  # EXAUCÉE, en travers de l'étiquette (dev/text_fit_test : il y tient, penché)
const STAMP_ANGLE := -0.16
const DROP_TIME := 0.6
const HOLD_DONE := 2.2                # la fiche tamponnée reste un moment avant de repartir
const FLOAT_FS := 30                  # la prime qui s'envole : comme les gains du guichet
const FLOAT_OUTLINE := 8
const BAR_TIME := 0.35                # la barre avance
const BAR_FILL_TIME := 0.15           # remplie : la barre finit de se remplir, puis le tampon s'abat
## Le balancement de l'étiquette enfilée, à son arrivée (radians), amorti : son coin ne touche jamais l'aimant du Tri
## (x 88 ; dev/commande_place_test).
const SWING := 0.07
const SWING_TIME := 1.1
const LIFT := 18.0                    # elle glisse le long de la ficelle (ficelle) / elle tombe un peu (agrafee)
## Le papier de l'étiquette, à peine pastel, d'une autre couleur que le bois et la carte crème pour qu'on la voie d'un
## coup d'œil (le vert d'eau de la fiche agrafée proposée le 11 déc.) ; le renfort et la barre en vert franc ; l'impression
## (titre, cadre de la barre) en vert sombre, comme un formulaire imprimé en couleur.
const PAPER := Color("#d8f2cf")
const STUB := Color("#8dbb97")        # Sketch.SAGE
const PRINT := Color("#304033")
const DOT_W := 12.0                   # la pastille de l'aura devant le nom d'une émotion
## Le clou, au bord du plateau, au coin gauche du guichet : la ficelle de la carte (et de l'étiquette enfilée) y tient.
const CORNER := Vector2(45.0, 437.0)

## Les deux dispositions (voir l'en-tête) : la place de l'étiquette à l'écran (rect), celle de la carte de pointage
## (carte, couchée : 76 × 41), la forme de l'étiquette (look : « tag », étiquette à œillet ; « slip », fiche agrafée par le
## haut, sur les 3 derniers pixels de la carte) et les cases du texte, en coordonnées de l'étiquette (ligne de base en bas
## de case, -4 px ; la barre à gauche du compte).
const COINS := {
	"ficelle": {"rect": Rect2(5.0, 451.0, W, 70.0), "carte": Rect2(7.0, 524.0, 76.0, 41.0), "look": "tag",
		"cells": {"title": Rect2(4.0, 12.0, 72.0, 16.0), "label": Rect2(4.0, 28.0, 72.0, 17.0),
			"bar": Rect2(6.0, 46.0, 27.0, 7.0), "progress": Rect2(35.0, 42.0, 41.0, 14.0), "prime": Rect2(4.0, 54.0, 72.0, 16.0)}},
	"agrafee": {"rect": Rect2(5.0, 489.0, W, 72.0), "carte": Rect2(7.0, 451.0, 76.0, 41.0), "look": "slip",
		"cells": {"title": Rect2(4.0, 7.0, 72.0, 16.0), "label": Rect2(4.0, 25.0, 72.0, 17.0),
			"bar": Rect2(6.0, 46.0, 27.0, 7.0), "progress": Rect2(35.0, 42.0, 41.0, 14.0), "prime": Rect2(4.0, 55.0, 72.0, 16.0)}},
}
const STAPLE_Y := 1.5                 # agrafee : l'agrafe, sur la bande où la fiche couvre le bas de la carte

## true : les commandes arrivent aussi hors d'une vraie partie (tests, captures).
static var force_live: bool = false
## Le mot du tampon d'une commande remplie, au rouge des tampons (choisi le 11 déc. 2026, au lieu de « HONORÉE »).
static var stamp_word: String = "EXAUCÉE"
## Où est la commande : au coin du guichet (« coin », la seule place depuis le 11 déc. 2026).
static var place: String = "coin"
## Sa disposition avec la carte de pointage (voir l'en-tête) : "ficelle" (par défaut) ou "agrafee".
static var coin: String = OS.get_environment("DESK404_COIN") if OS.get_environment("DESK404_COIN") in COINS else "ficelle"


static func _spec(c: String) -> Dictionary:
	return COINS.get(c, COINS["ficelle"])


## La place de l'étiquette à l'écran, dans la disposition `c` (par défaut, celle du jeu).
static func rect_of(c: String = "") -> Rect2:
	return _spec(c if c != "" else coin)["rect"]


## La place de la carte de pointage au coin, dans la disposition `c` (lue par ReceiptTray.card_rect).
static func card_rect_of(c: String = "") -> Rect2:
	return _spec(c if c != "" else coin)["carte"]


## Les cases du texte, en coordonnées de l'étiquette : {"title", "label", "bar", "progress", "prime"} -> Rect2.
static func cells_of(c: String = "") -> Dictionary:
	return _spec(c if c != "" else coin)["cells"]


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
static func stamp_center(c: String = "") -> Vector2:
	var r := rect_of(c)
	var title: Rect2 = cells_of(c)["title"]
	return Vector2(r.size.x * 0.5, (title.end.y + r.size.y) * 0.5)


static func stamp_extent(word: String, c: String = "") -> Rect2:
	var w := Ui.title.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, FS_STAMP).x + 18.0
	var h := FS_STAMP + 12.0
	var cw := absf(cos(STAMP_ANGLE))
	var sw := absf(sin(STAMP_ANGLE))
	var ext := Vector2(w * cw + h * sw, w * sw + h * cw)
	return Rect2(stamp_center(c) - ext * 0.5, ext)


## Le clou du coin du guichet, où tient la ficelle (la carte de pointage le dessine ; sans elle, l'étiquette enfilée).
static func nail(ci: CanvasItem, at: Vector2, tint: Color = Color.WHITE) -> void:
	ci.draw_circle(at, 2.6, Sketch.STONE * tint)
	ci.draw_arc(at, 2.6, 0.0, TAU, 12, Sketch.INK * tint, 1.1, true)
	ci.draw_circle(at + Vector2(-0.8, -0.8), 0.9, Color(Sketch.WHITE * tint, 0.7))


## La teinte du papier : celle de la pièce.
func paper_tint() -> Color:
	return Background.room_tint

var _order: Dictionary = {}           # la commande montrée (y compris honorée, tant que la fiche est là)
var _honored: bool = false
var _stamp_k: float = 0.0             # 0 : pas de tampon, 1 : posé
var _drawn_stamp: float = 0.0         # valeur de `_stamp_k` au dernier dessin
var _bar_k: float = 0.0               # la part de la barre montrée (elle avance en douceur vers le compte)
var _drawn_bar: float = -1.0          # valeur de `_bar_k` au dernier dessin
var _bar_tw: Tween
var _staple_k: float = 1.0            # l'agrafe (agrafee) : 0 pas encore posée, 1 posée (suit `_drop`)
var _drawn_staple: float = -1.0
var _swing_t: float = -1.0            # ficelle : temps depuis le début du balancement (< 0 : immobile)
var _swing_a: float = 0.0             # son ampleur au départ
var _drop: float = 1.0:               # 0 : pas encore là (au-dessus, ou tombée), 1 : posée
	set(value):
		_drop = value
		_place_node()
var _tw: Tween
var _tint_seen: Color = Color(0, 0, 0, 0)
var _tint_acc: float = 0.0            # la teinte de l'heure n'est relue que 10 fois par seconde
var _acc_version: int = -1
var _coin: String = "ficelle"        # `coin` au moment de la création de la fiche
var _rect: Rect2 = Rect2()            # sa place à l'écran
var _look: String = "tag"


func _init() -> void:
	_coin = coin if COINS.has(coin) else "ficelle"
	_rect = rect_of(_coin)
	_look = String(_spec(_coin)["look"])
	position = _rect.position
	size = _rect.size
	# ficelle : elle pivote autour de son œillet ; agrafee : autour de son agrafe (en haut au milieu)
	pivot_offset = Vector2(W * 0.5, 7.0) if _look == "tag" else Vector2(W * 0.5, STAPLE_Y)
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


## Pose le nœud selon `_drop` (0 : pas encore là, 1 : posée). Ficelle : l'étiquette descend le long de la ficelle en
## paraissant (de LIFT pixels) ; agrafee : la fiche paraît un rien plus grande et se pose sous la carte, puis l'agrafe
## tombe (sur la fin du geste). Le nœud ne fait que bouger : seule l'agrafe est redessinée.
func _place_node() -> void:
	var k := clampf(_drop, 0.0, 1.0)
	var ease_k := 1.0 - pow(1.0 - k, 3.0)   # elle ralentit en se posant
	if _look == "tag":
		position = _rect.position + Vector2(0.0, -LIFT * (1.0 - ease_k))
		self_modulate.a = clampf(k * 3.0, 0.0, 1.0)
		_staple_k = 1.0
	else:
		var pose := clampf(k / 0.7, 0.0, 1.0)
		var pose_k := 1.0 - pow(1.0 - pose, 3.0)
		position = _rect.position + Vector2(0.0, LIFT * 0.5 * (1.0 - pose_k))
		scale = Vector2.ONE * (1.0 + 0.05 * (1.0 - pose_k))
		self_modulate.a = clampf(pose * 3.0, 0.0, 1.0)
		_staple_k = clampf((k - 0.7) / 0.3, 0.0, 1.0)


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
	# ficelle : l'étiquette se balance autour de son œillet, de moins en moins (le nœud tourne : pas de redessin)
	if _swing_t >= 0.0:
		_swing_t += delta
		if _swing_t >= SWING_TIME or Access.reduced_motion:
			_swing_t = -1.0
			rotation = 0.0
		else:
			rotation = _swing_a * exp(-3.2 * _swing_t / SWING_TIME) * sin(_swing_t * TAU * 1.6)
	# glisser, se poser, se balancer ne font que bouger le nœud : on ne redessine que ce qui change dessus
	if redraw or not is_equal_approx(_stamp_k, _drawn_stamp) or not is_equal_approx(_bar_k, _drawn_bar) \
			or not is_equal_approx(_staple_k, _drawn_staple):
		queue_redraw()


## Ficelle : un balancement amorti de l'étiquette (à son arrivée, quand le compte avance) ; rien en mouvements réduits.
func _swing(amount: float) -> void:
	if _look != "tag" or Access.reduced_motion:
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
		# ficelle : elle descend le long de la ficelle et se balance ; agrafee : elle se pose sous la carte, l'agrafe tombe
		_drop = 0.0
		_tw = create_tween()
		if _look == "tag":
			_tw.tween_property(self, "_drop", 1.0, DROP_TIME * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_tw.tween_callback(func() -> void:
				Audio.sfx("paper")
				_swing(SWING))
		else:
			_tw.tween_property(self, "_drop", 1.0, DROP_TIME)
			_tw.parallel().tween_callback(func() -> void: Audio.sfx("piece")).set_delay(DROP_TIME * 0.7)
	else:
		_drop = 1.0
	queue_redraw()


## La fiche s'en va : l'étiquette remonte le long de la ficelle, la fiche agrafée se désagrafe et tombe un peu, en
## s'effaçant (mouvements réduits : elle s'efface sur place).
func _tween_away(tw: Tween) -> void:
	if Access.reduced_motion:
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
	elif _look == "tag":
		tw.tween_property(self, "_drop", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(self, "_staple_k", 0.0, 0.12)
		tw.tween_property(self, "position:y", _rect.position.y + 14.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.4)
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


## La prime s'envole au-dessus de la fiche, avec l'icône de sa monnaie et le liseré crème des gains du guichet.
func _float_prime(paid: Dictionary) -> void:
	var parts: Array[String] = []
	if not (paid["ee"] as BigNum).is_zero():
		parts.append("{ee} +%s" % (paid["ee"] as BigNum).format())
	if not (paid["pn"] as BigNum).is_zero():
		parts.append("{pn} +%s" % (paid["pn"] as BigNum).format())
	if int(paid["tk"]) > 0:
		parts.append("{tk} +%d" % int(paid["tk"]))
	var y := -6.0 - float(FLOAT_FS) - 2.0   # elle part juste au-dessus de l'étiquette : le titre et EXAUCÉE restent nets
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
		var start := Vector2(4.0 - position.x, y)   # au bord gauche de l'écran : vers la droite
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
	_drawn_bar = _bar_k
	_drawn_staple = _staple_k
	if _order.is_empty():
		return
	_draw_card()
	if has_focus():
		Ui.focus_ring(self, Rect2(Vector2.ZERO, size), 6.0)


## L'étiquette : papier vert d'eau, cerné à l'encre ; « tag » (ficelle) : coins du haut coupés, un œillet renforcé de
## vert franc où passe la ficelle ; « slip » (agrafee) : un bandeau vert franc en tête, l'agrafe qui la tient à la carte.
## Le titre imprimé, la consigne, la barre et le compte, la prime ; remplie : la barre pleine, EXAUCÉE en travers.
func _draw_card() -> void:
	var tint := Color(paper_tint(), 1.0)
	var paper := Access.paper(PAPER) * tint
	var stub := STUB * tint
	var printed: Color = Access.ink_col if Access.high_contrast else PRINT
	var ink := Access.ink_col
	var line_w := Access.line_w(1.8)
	var outline := _outline()
	var eye := Vector2(W * 0.5, 7.0)
	# la ficelle vient du clou ; c'est celle de la carte de pointage (ReceiptTray la dessine, derrière l'étiquette) : sans
	# la carte au coin, l'étiquette enfilée a la sienne, et son clou
	if _look == "tag" and not (ReceiptTray.enabled and ReceiptTray.place_carte == "coin"):
		draw_line(CORNER - _rect.position, eye, Color(Sketch.INK, 0.75) * tint, 1.6, true)
		nail(self, CORNER - _rect.position, tint)
	Sketch.shape(self, outline, paper, Sketch.CLEAR, 0.0, 37.0, 1.0, true, true)
	if _look == "tag":
		# l'œillet : un renfort de vert franc, le trou (l'ombre derrière) et la ficelle qui y passe
		Sketch.circle(self, eye, 5.6, stub, Sketch.INK * tint, Access.line_w(1.3))
		draw_circle(eye, 2.4, Sketch.SHADOW * tint)
		draw_line(Vector2(eye.x, eye.y - 2.4), Vector2(eye.x, eye.y + 1.0), Color(Sketch.INK, 0.75) * tint, 1.6, true)
	else:
		# le bandeau de tête, vert franc, sous l'agrafe
		draw_colored_polygon(PackedVector2Array([Vector2(1.0, 4.0), Vector2(4.0, 1.0), Vector2(W - 4.0, 1.0),
				Vector2(W - 1.0, 4.0), Vector2(W - 1.0, 7.0), Vector2(1.0, 7.0)]), stub)
		draw_line(Vector2(1.0, 7.0), Vector2(W - 1.0, 7.0), Color(Sketch.INK, 0.45) * tint, 1.0, true)
	var closed := PackedVector2Array(outline)
	closed.append(outline[0])
	draw_polyline(closed, Sketch.INK * tint, line_w, true)
	var cells := cells_of(_coin)
	var t: Rect2 = cells["title"]
	Sketch.text_fit(self, "Commande", t.get_center().x, t.end.y - 4.0, FS_HEAD, t.size.x, printed, Ui.title)
	# remplie : la consigne, la barre, le compte et la prime (qui s'envole) s'effacent sous le tampon, EXAUCÉE se lit seul
	var body_a := 1.0 - clampf(_stamp_k, 0.0, 1.0) if _honored else 1.0
	if body_a > 0.0:
		_draw_label(Color(ink, body_a), cells["label"], tint, body_a)
		_draw_bar(cells["bar"], printed, tint, body_a)
		var pr: Rect2 = cells["progress"]
		var prog := progress_for(_order)
		var pfs := Sketch.fit_size(Ui.body, prog, FS_PROGRESS, pr.size.x, 14)
		draw_string(Ui.body, Vector2(pr.position.x, pr.end.y - 4.0), prog, HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x, pfs,
				Color(ink, body_a))
		var mr: Rect2 = cells["prime"]
		CurrencyIcons.text_fit(self, DirectorOrders.prime_text(_order), mr.get_center().x, mr.end.y - 4.0, FS_PRIME,
				mr.size.x, Color(ink, body_a))
	if _look == "slip":
		_draw_staple(tint)
	if _stamp_k > 0.0:
		# l'encre du tampon est sur le papier : elle prend la teinte de l'heure avec lui
		var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
		Sketch.stamp(self, stamp_word, stamp_center(_coin), FS_STAMP, Access.stamp_col * tint, STAMP_ANGLE, zoom)


## Le contour de l'étiquette : « tag », les deux coins du haut coupés (une étiquette à bagage) ; « slip », coins arrondis.
func _outline() -> PackedVector2Array:
	var h := size.y
	if _look == "tag":
		var cut := 11.0
		return PackedVector2Array([Vector2(cut, 0.0), Vector2(W - cut, 0.0), Vector2(W, cut), Vector2(W, h - 3.0),
				Vector2(W - 3.0, h), Vector2(3.0, h), Vector2(0.0, h - 3.0), Vector2(0.0, cut)])
	return Sketch.rrect_pts(Rect2(0.0, 0.0, W, h), 4.0, 2)


## La consigne ; pour une commande d'émotion, la pastille de la couleur de l'aura devant le nom (deuxième indice que la
## couleur seule). Centrée dans sa case, ligne de base au bas de la case (-4 px), réduite jusqu'à 14 px si elle est longue.
## `a` : son opacité (elle s'efface sous le tampon).
func _draw_label(ink: Color, r: Rect2, tint: Color, a: float = 1.0) -> void:
	var label := DirectorOrders.label_text(_order)
	var emotion := int(_order.get("emotion", -1))
	var dot := DOT_W if emotion >= 0 else 0.0
	var fs := Sketch.fit_size(Ui.body, label, FS_LABEL, r.size.x - dot, 14)
	var lw := Ui.body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := r.get_center().x - (lw + dot) * 0.5
	var base_y := r.end.y - 4.0
	if emotion >= 0:
		var col: Color = ItemsData.EMOTIONS[emotion]["color"]
		Sketch.circle(self, Vector2(x0 + 4.5, base_y - 5.5), 4.5, Color(col * tint, a), Color(Sketch.INK * tint, a), 1.4)
	draw_string(Ui.body, Vector2(x0 + dot, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)


## La barre imprimée : une rainure au cadre fin, remplie de vert franc jusqu'à `_bar_k` ; `a` : son opacité.
func _draw_bar(r: Rect2, printed: Color, tint: Color, a: float = 1.0) -> void:
	var groove := Color(Access.paper(PAPER).darkened(0.1) * tint, a)
	var pts := Sketch.rrect_pts(r, 3.0, 2)
	draw_colored_polygon(pts, groove)
	var k := clampf(_bar_k, 0.0, 1.0)
	if k > 0.0:
		var inner := r.grow(-1.5)
		draw_rect(Rect2(inner.position, Vector2(maxf(inner.size.x * k, 1.0), inner.size.y)), Color(STUB.darkened(0.12) * tint, a))
	pts.append(pts[0])
	draw_polyline(pts, Color(printed, a), Access.line_w(1.3), true)


## L'agrafe (agrafee), en haut au milieu, à cheval sur le bas de la carte de pointage (métal pierre, un reflet) ; elle
## tombe à la fin de la pose, en arrivant un peu plus grande.
func _draw_staple(tint: Color) -> void:
	if _staple_k <= 0.0:
		return
	var k := _staple_k
	var m := k - 1.0
	var back := 1.0 + 2.70158 * m * m * m + 1.70158 * m * m   # « ease-out back », comme Sketch.stamp_blow
	var zoom := lerpf(1.8, 1.0, back)
	draw_set_transform(Vector2(W * 0.5, STAPLE_Y), 0.0, Vector2(zoom, zoom))
	var a := clampf(k * 3.0, 0.0, 1.0)
	Sketch.rrect(self, Rect2(-9.0, -2.1, 18.0, 4.2), 1.5, Color(Sketch.STONE * tint, a), Color(Sketch.INK * tint, a), 1.2, 35.0, false)
	draw_line(Vector2(-6.5, -0.2), Vector2(6.5, -0.2), Color(Sketch.WHITE, 0.7 * a), 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
