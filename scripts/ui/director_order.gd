class_name DirectorOrder
extends Control
## La commande du Directeur, en tête du registre (ou, selon `place`, épinglée sur le classeur de droite) : une fiche
## crème avec son titre (« Commande »), ce qu'il faut faire (« Sans erreur », « Espoir » avec la pastille de l'aura…),
## où on en est (« 12 / 40 âmes ») et la prime, avec l'icône de sa monnaie. La logique est dans `DirectorOrders`
## (`Game.orders`).
##
## Elle arrive quand la commande arrive (du bord droit dans le registre, du plafond dans la pièce ; la note de service
## passe par le Narrateur et la fiche de note), se tamponne « EXAUCÉE » (`stamp_word`) quand elle est remplie (la prime
## s'envole au-dessus), puis repart. Survol : la consigne entière, la prime en toutes lettres ; clic, ou Entrée quand
## elle a le focus : la note de service se relit.
## C'est aussi elle qui fait arriver les commandes (`Game.orders.try_issue`, à chaque image, guichet visible), et seulement
## dans une vraie partie (`SaveManager.autosave_enabled`) : l'écran titre et les tests n'en reçoivent pas (`force_live`).
##
## Place « classeur » : `SLIP` = Rect2(764, 296, 86, 92), sur la façade du classeur de droite (767..873 × 300..388), à gauche du fil de
## la poire (x 852) ; la bulle de l'âme s'arrête à x 756. Posée par main.gd AVANT le guichet : la capsule qui tombe, l'âme,
## les bulles et les stagiaires passent devant elle, et le plateau du guichet (y ≥ 388) la coupe comme il coupe le classeur.
## Teinte de l'heure sur le papier et sur l'encre de son tampon (le texte reste à l'encre pleine) ; mouvements réduits :
## elle apparaît et s'efface.
##
## Places « mise en page » (11 déc. 2026 : `place`, à régler AVANT de créer la scène du jeu), au choix de l'utilisateur.
## Dans le jeu depuis la fusion du 11 déc. : « tete » (la place « classeur », ci-dessus, était celle d'avant).
##   coin : une étiquette pendue au coin gauche du guichet, à une ficelle (devant la façade : posée après le guichet) ;
##   tete : un bandeau agrafé en tête du registre, sous le lot d'achat ; la liste des étages descend d'autant ;
##   pied : le même bandeau en pied du registre, au-dessus des onglets du bas ; la liste remonte d'autant.
## Dans la colonne, la fiche entre par le bord droit de l'écran et prend la teinte de la colonne (qui bleuit la nuit) ;
## la liste lui rend sa place quand elle repart. dev/commande_place_test vérifie qu'aucune place ne cache rien.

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

## Les places (prototype) : rect à l'écran, plan (piece : sous le guichet ; devant : devant sa façade ; colonne : sur le
## registre), dessin (fiche : en hauteur ; bande : en long), cases du texte (lignes de base en bas de case, -4 px),
## et pour la colonne, ce que la liste des étages lui laisse (en haut, en bas).
const PLACES := {
	"classeur": {"rect": SLIP, "plane": "piece", "look": "fiche",
		"cells": {"title": Rect2(6.0, 5.0, 74.0, 20.0), "label": Rect2(6.0, 25.0, 74.0, 20.0),
			"progress": Rect2(6.0, 45.0, 74.0, 20.0), "prime": Rect2(6.0, 66.0, 74.0, 20.0)}},
	"coin": {"rect": Rect2(2.0, 455.0, 76.0, 104.0), "plane": "devant", "look": "fiche",
		"cells": {"title": Rect2(2.0, 10.0, 72.0, 18.0), "label": Rect2(2.0, 28.0, 72.0, 20.0),
			"progress": Rect2(2.0, 48.0, 72.0, 18.0), "prime": Rect2(2.0, 81.0, 72.0, 20.0)}},
	"tete": {"rect": Rect2(892.0, 94.0, 372.0, 40.0), "plane": "colonne", "look": "bande", "list_top": 44.0,
		"cells": {"title": Rect2(14.0, 9.0, 76.0, 24.0), "label": Rect2(96.0, 9.0, 88.0, 24.0),
			"progress": Rect2(188.0, 9.0, 104.0, 24.0), "prime": Rect2(294.0, 9.0, 70.0, 24.0)}},
	"pied": {"rect": Rect2(892.0, 542.0, 372.0, 40.0), "plane": "colonne", "look": "bande", "list_bottom": 44.0,
		"cells": {"title": Rect2(14.0, 9.0, 76.0, 24.0), "label": Rect2(96.0, 9.0, 88.0, 24.0),
			"progress": Rect2(188.0, 9.0, 104.0, 24.0), "prime": Rect2(294.0, 9.0, 70.0, 24.0)}},
}
const DOT_W := 12.0                   # la pastille de l'aura devant le nom d'une émotion
const LIST := Rect2(896.0, 92.0, 376.0, 492.0)   # la liste des étages (et celle des améliorations) : main._make_scroll
const CORNER := Vector2(54.0, 437.0)  # coin gauche du plateau du guichet : la ficelle de l'étiquette « coin » y tient

## true : les commandes arrivent aussi hors d'une vraie partie (tests, captures).
static var force_live: bool = false
## Le mot du tampon d'une commande remplie, au rouge des tampons (11 déc. 2026 : « HONORÉE » ne convenait pas). Les
## propositions, montrées sur captures : STAMP_WORDS ; la première est celle du jeu.
const STAMP_WORDS: Array[String] = ["NICKEL", "TRAITÉE", "BOUCLÉE", "SERVIE", "EXAUCÉE"]
static var stamp_word: String = "EXAUCÉE"   # choisi par l'utilisateur le 11 déc. 2026
## Où est la fiche (voir l'en-tête) : "tete" (défaut depuis le 11 déc.), "classeur" (la place d'avant), "coin", "pied".
static var place: String = "tete"


static func _spec(p: String) -> Dictionary:
	return PLACES.get(p, PLACES["classeur"])


static func rect_of(p: String) -> Rect2:
	return _spec(p)["rect"]


static func plane_of(p: String) -> String:
	return String(_spec(p)["plane"])


## Les cases du texte, en coordonnées de la fiche : {"title", "label", "progress", "prime"} -> Rect2.
static func cells_of(p: String) -> Dictionary:
	return _spec(p)["cells"]


## L'avancement tel qu'il est écrit à cette place (l'étiquette du coin met l'unité sur une ligne à part).
static func progress_for(order: Dictionary, p: String) -> String:
	if p == "coin":
		return "%d / %d" % [int(order.get("count", 0)), int(order.get("goal", 0))]
	return DirectorOrders.progress_text(order)


## La liste des étages pendant que la fiche est là (elle ne bouge pas si la fiche est dans la pièce).
static func list_rect_with(p: String) -> Rect2:
	var s := _spec(p)
	var top := float(s.get("list_top", 0.0))
	var bottom := float(s.get("list_bottom", 0.0))
	return Rect2(LIST.position + Vector2(0.0, top), LIST.size - Vector2(0.0, top + bottom))


## La teinte du papier : celle de la pièce, ou celle de la colonne si la fiche y est.
func paper_tint() -> Color:
	if _plane == "colonne":
		return Papier.tint() if Papier.on() else Color.WHITE
	return Background.room_tint

var _order: Dictionary = {}           # la commande montrée (y compris honorée, tant que la fiche est là)
var _honored: bool = false
var _stamp_k: float = 0.0             # 0 : pas de tampon, 1 : posé
var _drawn_stamp: float = 0.0         # valeur de `_stamp_k` au dernier dessin
var _pulse: float = 0.0               # avancement qui vient de bouger (petit battement du chiffre)
var _drop: float = 1.0:               # 0 : hors de l'écran (au-dessus ; à gauche ou à droite selon la place), 1 : posée
	set(value):
		_drop = value
		_place_node()
var _tw: Tween
var _tint_seen: Color = Color(0, 0, 0, 0)
var _acc_version: int = -1
var _place: String = "classeur"      # `place` au moment de la création de la fiche
var _rect: Rect2 = SLIP               # sa place à l'écran
var _plane: String = "piece"
var _look: String = "fiche"
var _lists: Array[Control] = []       # colonne : les listes du registre, qui lui laissent la place


func _init() -> void:
	_place = place if PLACES.has(place) else "classeur"
	_rect = rect_of(_place)
	_plane = plane_of(_place)
	_look = String(_spec(_place)["look"])
	position = _rect.position
	size = _rect.size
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
	if _plane != "piece":
		_restack.call_deferred()   # main pose la fiche avant le guichet ; la colonne et les écrans viennent après
	if orders.has_order():   # partie chargée : la commande en cours est déjà épinglée
		_show(orders.active, false)


## Hors de la pièce (prototype) : la fiche passe juste sous le premier écran (Overlay) de main, donc devant le guichet
## et la colonne ; dans la colonne, elle retrouve les listes du registre, qui lui laisseront la place.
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
	_lists.clear()
	if _plane == "colonne":
		for key: String in ["_floor_scroll", "_upgrade_scroll"]:
			var sc: Variant = parent.get(key)
			if sc is Control:
				_lists.append(sc as Control)
	_place_node()


## Pose le nœud selon `_drop` : dans la pièce, il tombe du plafond ; devant la façade, il entre par la gauche ; dans la
## colonne, par la droite. Dans la colonne, la liste lui laisse la place le temps qu'il est là.
func _place_node() -> void:
	match _plane:
		"devant":
			position = Vector2(lerpf(-_rect.size.x - 12.0, _rect.position.x, _drop), _rect.position.y)
		"colonne":
			position = Vector2(lerpf(1292.0, _rect.position.x, _drop), _rect.position.y)
		_:
			position = Vector2(_rect.position.x, lerpf(-_rect.size.y - 24.0, _rect.position.y, _drop))
	if _lists.is_empty():
		return
	var k := _drop if visible and not _order.is_empty() else 0.0
	var full := list_rect_with(_place)
	var r := Rect2(LIST.position.lerp(full.position, k), LIST.size.lerp(full.size, k))
	for sc: Control in _lists:
		if is_instance_valid(sc):
			sc.position = r.position
			sc.size = r.size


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
	var tint := paper_tint()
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
		if _plane == "devant":
			start.x = 4.0                               # au bord gauche de l'écran : vers la droite
		elif _plane == "colonne":
			start.x = size.x - w - 8.0                  # au-dessus de la prime, dans la colonne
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
	if _look == "bande":
		_draw_band()
	elif _place == "coin":
		_draw_tag()
	else:
		_draw_slip()
	if has_focus():
		Ui.focus_ring(self, Rect2(Vector2.ZERO, size), 6.0)


## La fiche épinglée au classeur (la place d'avant le 11 déc., gardée en réglage).
func _draw_slip() -> void:
	var tint := paper_tint()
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


## Le titre court ; pour une commande d'émotion, la pastille de la couleur de l'aura devant le nom (deuxième indice que
## la couleur seule). Centré sur x = 0 et la ligne de base `base_y` (fiche), ou calé à gauche de `left` (bandeau).
func _draw_label(ink: Color, base_y: float = LABEL_Y, width: float = TEXT_W, left: float = NAN) -> void:
	var label := DirectorOrders.label_text(_order)
	var emotion := int(_order.get("emotion", -1))
	var dot := DOT_W if emotion >= 0 else 0.0
	var fs := Sketch.fit_size(Ui.body, label, FS_LABEL, width - dot, 14)
	var lw := Ui.body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := -(lw + dot) * 0.5 if is_nan(left) else left
	if emotion >= 0:
		var col: Color = ItemsData.EMOTIONS[emotion]["color"]
		Sketch.circle(self, Vector2(x0 + 4.5, base_y - 5.5), 4.5, col, Sketch.INK, 1.4)
	draw_string(Ui.body, Vector2(x0 + dot, base_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)


## Prototype « coin » : une étiquette pendue au coin gauche du plateau par une ficelle, un œillet en haut ; l'avancement
## sur deux lignes (le compte, puis l'unité).
func _draw_tag() -> void:
	var tint := paper_tint()
	var paper := Access.paper(Sketch.CREAM) * Color(tint, 1.0)
	var ink := Access.ink_col
	var w := size.x
	var cells := cells_of(_place)
	var eye := Vector2(w * 0.5, 6.0)
	# la ficelle, du coin du plateau à l'œillet (elle ne bouge pas avec l'étiquette qui entre : elle se tend)
	draw_line(CORNER - position, eye, Color(Sketch.INK, 0.75) * Color(tint, 1.0), 1.6, true)
	var tilt := 0.0 if Access.reduced_motion else 0.05
	draw_set_transform(Vector2(w * 0.5, 0.0), tilt, Vector2.ONE)
	var pts := PackedVector2Array([Vector2(-w * 0.5 + 10.0, 0.0), Vector2(w * 0.5 - 10.0, 0.0), Vector2(w * 0.5, 12.0),
		Vector2(w * 0.5, size.y), Vector2(-w * 0.5, size.y), Vector2(-w * 0.5, 12.0)])
	draw_colored_polygon(pts, paper)
	pts.append(pts[0])
	draw_polyline(pts, Sketch.INK, Access.line_w(1.8), true)
	Sketch.circle(self, Vector2(0.0, 6.0), 3.6, Sketch.GOLD * Color(tint, 1.0), Sketch.INK, Access.line_w(1.4))
	var tw := (cells["title"] as Rect2).size.x
	Sketch.text_fit(self, "Commande", 0.0, (cells["title"] as Rect2).end.y - 4.0, FS_HEAD, tw, Access.accent_col, Ui.title)
	if not _honored:
		_draw_label(ink, (cells["label"] as Rect2).end.y - 4.0, (cells["label"] as Rect2).size.x)
		var prog := progress_for(_order, _place)
		var pr: Rect2 = cells["progress"]
		var fs := Sketch.fit_size(Ui.body, prog, FS_PROGRESS, pr.size.x, 14)
		var grow := 1.0 + 0.14 * _pulse
		draw_set_transform(Vector2(w * 0.5, pr.end.y - 9.0), tilt, Vector2(grow, grow))
		var pw := Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Ui.body, Vector2(-pw * 0.5, 5.0), prog, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)
		draw_set_transform(Vector2(w * 0.5, 0.0), tilt, Vector2.ONE)
		var unit := String(OrdersData.by_kind(String(_order.get("kind", ""))).get("unit", ""))
		if unit != "":
			Sketch.text_fit(self, unit, 0.0, pr.end.y + 12.0, 14, pr.size.x, Color(ink, 0.8))
	CurrencyIcons.text_fit(self, DirectorOrders.prime_text(_order), 0.0, (cells["prime"] as Rect2).end.y - 4.0, FS_PRIME,
			(cells["prime"] as Rect2).size.x, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _stamp_k > 0.0:
		var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
		Sketch.stamp(self, stamp_word, Vector2(w * 0.5, size.y * 0.55), 14, Access.stamp_col * Color(tint, 1.0), -0.3, zoom)


## Prototype « tete » / « pied » : un bandeau de papier agrafé sur le registre, tout en long ; titre, consigne,
## avancement, prime, de gauche à droite, séparés par un pointillé.
func _draw_band() -> void:
	var tint := paper_tint()
	var paper := Access.paper(Sketch.CREAM) * Color(tint, 1.0)
	var ink := Access.ink_col
	var r := Rect2(Vector2.ZERO, size)
	Sketch.rrect(self, r, 4.0, paper, Sketch.INK, Access.line_w(1.8), 33.0, false)
	draw_rect(Rect2(0.0, 0.0, 6.0, size.y), Color(Sketch.ACCENT, 0.55) * Color(tint, 1.0))
	# l'agrafe, comme celle du registre
	for dx: float in [-3.0, 3.0]:
		draw_line(Vector2(size.x - 18.0 + dx, -3.0), Vector2(size.x - 18.0 + dx, 5.0), Color(Sketch.STONE.darkened(0.3), 0.95), 2.0)
	draw_line(Vector2(size.x - 21.0, -3.0), Vector2(size.x - 15.0, -3.0), Color(Sketch.STONE.darkened(0.3), 0.95), 2.0)
	var cells := cells_of(_place)
	var t: Rect2 = cells["title"]
	Sketch.text_fit(self, "Commande", t.get_center().x, t.end.y - 6.0, FS_HEAD + 1, t.size.x, Access.accent_col, Ui.title)
	for k: String in ["label", "progress", "prime"]:
		var c: Rect2 = cells[k]
		Sketch.line(self, Vector2(c.position.x - 3.0, 9.0), Vector2(c.position.x - 3.0, size.y - 9.0), Color(Sketch.INK, 0.25), 1.2, 41.0)
	if not _honored:
		var lr: Rect2 = cells["label"]
		_draw_label(ink, lr.end.y - 6.0, lr.size.x, lr.position.x + 3.0)
		var prog := progress_for(_order, _place)
		var pr: Rect2 = cells["progress"]
		var fs := Sketch.fit_size(Ui.body, prog, FS_PROGRESS, pr.size.x, 14)
		var grow := 1.0 + 0.14 * _pulse
		draw_set_transform(Vector2(pr.get_center().x, pr.end.y - 11.0), 0.0, Vector2(grow, grow))
		var pw := Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Ui.body, Vector2(-pw * 0.5, 5.0), prog, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, ink)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var mr: Rect2 = cells["prime"]
	CurrencyIcons.text_fit(self, DirectorOrders.prime_text(_order), mr.get_center().x, mr.end.y - 6.0, FS_PRIME, mr.size.x, ink)
	if _stamp_k > 0.0:
		var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
		var mid: Rect2 = (cells["label"] as Rect2).merge(cells["progress"])
		Sketch.stamp(self, stamp_word, mid.get_center() + Vector2(0.0, 6.0), 16, Access.stamp_col * Color(tint, 1.0), -0.05, zoom)
