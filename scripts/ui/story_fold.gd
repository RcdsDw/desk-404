class_name StoryFold
extends Control
## Le récit d'un fantôme de dossier se replie pour laisser voir la scène (demande de l'utilisateur, 11 déc. 2026 :
## « fais en sorte qu'on puisse rétracter l'histoire du fantôme en cours pour voir ce qu'il y a derrière »). Pendant
## le récit, la bulle reste ouverte et couvre la porte des âmes, son affiche « Perdu ? » et le haut du classeur de
## gauche. Ni bouton ni mot : un geste de papier, au choix (`style`, réglage statique ; DESK404_RECIT=coin|languette
## l'impose au lancement) :
## - CORNER (par défaut) : le coin haut droit de la bulle est corné. Un clic sur le coin, ou le coin tiré vers le
##   fantôme, plie la bulle en un petit billet au départ de la bulle ; le billet garde la place (un point par phrase,
##   comme au bas de la bulle) et son coin corné.
## - TAB : une languette pend sous la bulle. Un clic, ou la languette tirée vers le haut, enroule la bulle comme un
##   store ; il reste le rouleau et sa languette.
## Repliée, l'histoire attend (Counter) : la phrase en cours ne s'écrit plus, le fantôme se tait, et rien ne s'use, comme
## pendant tout le récit (Game.story_reading). Un clic sur la forme réduite ou sur le fantôme la déplie là où elle en
## était (la phrase reprend sa frappe) ; une nouvelle réplique la rouvre aussi, pour qu'on la lise (il refuse qu'on
## fouille avant de l'écouter, il part patienter sur le banc). Le fantôme suivant repart déplié (Counter._spawn).
## Ce nœud n'est que la prise du geste : une zone transparente que Counter pose juste au-dessus de la zone cliquable de
## la bulle (`sync`) ; Counter dessine la bulle par `paint`, puis son texte (`text_alpha`).

enum Style { CORNER, TAB }
static var style: int = Style.TAB if OS.get_environment("DESK404_RECIT") == "languette" else Style.CORNER

const DUR := 0.28                   # le pli ou le dépli (s) ; d'un coup en mouvements réduits
const DRAG_MIN := 6.0               # en deçà (px), un appui suivi d'un relâché est un clic
const DRAG_KEEP := 0.3              # glissement relâché au-delà de cette part du chemin : le geste s'achève, sinon il revient
const INK_GONE := 0.02              # part du pli où le texte a disparu (text_alpha)
const RAD := 16.0                   # rayon des coins de la bulle (Counter._draw_bubble)
const LINE := 2.6                   # son cerne
# coin corné (la première ligne s'arrête à 14 px du bord droit : le rabat au repos ne la touche pas)
const CUT := 14.0                   # côté du coin corné ; survolé, il se soulève
const CUT_LIFT := 18.0
const FLAP := Color("#d6ccbd")      # le dos du papier, dans l'ombre (PAPER_DARK un peu voilé de l'ombre violette)
const PEEK_DELAY := 0.9             # à l'arrivée d'un récit, le coin se soulève une fois, doucement (ni en mouvements réduits)
const PEEK_UP := 0.35
const PEEK_DOWN := 0.5
const NOTE := Vector2(66.0, 34.0)   # le billet plié, au départ de la bulle (en haut à gauche) ; son coin corné
const NOTE_RAD := 11.0
const NOTE_CUT := 10.0
const NOTE_CUT_LIFT := 14.0
const CORNER_GRIP := Vector2(40.0, 40.0)   # la prise du coin : un peu au-delà de la bulle, en haut à droite
# languette
const ROLL_H := 14.0                # épaisseur du rouleau
const TAB_W := 24.0                 # la languette, sous le bord ; survolée, elle s'allonge un peu, comme tirée
const TAB_H := 18.0
const TAB_PULL := 5.0
const TAB_GRIP := Vector2(40.0, 34.0)

var folded: bool = false            # replié : le geste demandé (vrai dès le début du pli)
var k: float = 0.0                  # 0 déplié … 1 replié (animé ; suit la main pendant un glissement)
var lift: float = 0.0               # survol de la prise : 0 … 1
var _full: Rect2 = Rect2()          # la bulle dépliée, au dernier dessin
var _press: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _dragging: bool = false
var _k0: float = 0.0
var _tw: Tween
var _lift_tw: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	visible = false
	mouse_entered.connect(_lift_to.bind(1.0))
	mouse_exited.connect(_lift_to.bind(0.0))


## Déplié, sans animation : un nouveau fantôme, la fin du récit, son départ sur le banc.
func reset() -> void:
	_kill()
	if _lift_tw:
		_lift_tw.kill()
	folded = false
	k = 0.0
	lift = 0.0
	_full = Rect2()
	_pressing = false
	_dragging = false
	visible = false


## Replier (true) ou déplier (false) le récit, en DUR s au plus (d'un coup en mouvements réduits). Annule un glissement.
func set_folded(on: bool) -> void:
	if on != folded:
		Audio.sfx("paper")
	folded = on
	_pressing = false
	_dragging = false
	_kill()
	var goal := 1.0 if on else 0.0
	var d := Access.dur(DUR * absf(goal - k))
	if d <= 0.0:
		k = goal
		return
	_tw = create_tween()
	_tw.tween_property(self, "k", goal, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Vrai tant que le récit n'est pas tout à fait déplié : la phrase attend, le fantôme se tait, la bulle ne prend pas le
## clic qui fait avancer l'histoire.
func holds() -> bool:
	return folded or k > 0.0


## Opacité du texte de la bulle : il ne s'écrit que sur le papier à plat. Il s'efface dès que la bulle se plie (avant
## d'avoir bougé de 6 px) et revient quand elle est de nouveau à plat : il ne déborde jamais du papier qui rétrécit.
func text_alpha() -> float:
	return 1.0 - smoothstep(0.0, INK_GONE, k)


## Counter, à chaque image : `on`, la bulle du récit est affichée. La prise suit la bulle.
func sync(on: bool) -> void:
	var show := on and _full.size.x > 0.0
	if not show:
		if visible:
			visible = false
			lift = 0.0
		return
	visible = true
	var r := grip_rect()
	position = r.position
	size = r.size


## La prise du geste, à l'écran.
func grip_rect() -> Rect2:
	return grip_for(_full, folded)


## La prise du geste pour la bulle dépliée `b` : dépliée, le coin corné ou la languette ; repliée (`shut`), toute la
## forme réduite (le billet, ou le rouleau et sa languette).
static func grip_for(b: Rect2, shut: bool) -> Rect2:
	if style == Style.TAB:
		if shut:
			return Rect2(b.position.x - 4.0, b.position.y - 4.0, b.size.x + 8.0, ROLL_H + TAB_H + 10.0)
		return Rect2(b.get_center().x - TAB_GRIP.x * 0.5, b.end.y - 6.0, TAB_GRIP.x, TAB_GRIP.y)
	if shut:
		return Rect2(b.position - Vector2(4.0, 4.0), NOTE + Vector2(8.0, 8.0))
	return Rect2(b.end.x - CORNER_GRIP.x + 8.0, b.position.y - 8.0, CORNER_GRIP.x, CORNER_GRIP.y)


## Ce que la bulle couvre une fois repliée (`full` : la bulle dépliée).
static func folded_rect(full: Rect2) -> Rect2:
	if style == Style.TAB:
		return Rect2(full.position.x - 3.0, full.position.y, full.size.x + 6.0, ROLL_H + TAB_H)
	return Rect2(full.position, NOTE)


## Le papier encore à plat quand la bulle dépliée `full` est pliée à `t` (0 … 1) : le coin corné la ramène vers le
## billet ; la languette l'enroule par le bas (le rouleau n'en fait plus partie). Le texte n'en sort jamais (text_alpha).
static func paper_at(full: Rect2, t: float) -> Rect2:
	if style == Style.TAB:
		return Rect2(full.position, Vector2(full.size.x, _tab_h(full, t) - _roll_h(t)))
	return Rect2(full.position, full.size.lerp(NOTE, t))


## Languette : la hauteur de la bulle, rouleau compris, à un pli `t` ; l'épaisseur du rouleau déjà formé.
static func _tab_h(full: Rect2, t: float) -> float:
	return lerpf(full.size.y, ROLL_H, t)


static func _roll_h(t: float) -> float:
	return ROLL_H * smoothstep(0.0, 0.35, t)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			_pressing = true
			_dragging = false
			_press = event.global_position
			_k0 = k
			_kill()
		elif _pressing:
			_pressing = false
			if _dragging:
				_dragging = false
				_settle()
			else:
				set_folded(not folded)
	elif event is InputEventMouseMotion and _pressing:
		accept_event()
		var d: Vector2 = event.global_position - _press
		if not _dragging and d.length() >= DRAG_MIN:
			_dragging = true
		if _dragging:
			k = clampf(_k0 + _pull(d), 0.0, 1.0)


## Part du chemin que la main a fait faire au papier, d'un déplacement `d` (px) : le coin vers le fantôme (à gauche),
## la languette vers le haut ; dans l'autre sens, le récit se déplie.
func _pull(d: Vector2) -> float:
	if style == Style.TAB:
		return -d.y / maxf(_full.size.y - ROLL_H, 1.0)
	return -d.x / maxf(_full.size.x - NOTE.x, 1.0)


## Glissement relâché : le geste s'achève s'il a fait plus de DRAG_KEEP du chemin, sinon le papier revient.
func _settle() -> void:
	set_folded(k > DRAG_KEEP if _k0 < 0.5 else k > 1.0 - DRAG_KEEP)


func _kill() -> void:
	if _tw:
		_tw.kill()
		_tw = null


## À l'arrivée d'un récit : le coin se soulève une fois et retombe (la languette se tend), pour qu'on le remarque sans
## qu'aucun mot ne le dise. Rien en mouvements réduits ; la souris qui arrive dessus prend la main.
func peek() -> void:
	if Access.reduced_motion:
		return
	if _lift_tw:
		_lift_tw.kill()
	_lift_tw = create_tween()
	_lift_tw.tween_interval(PEEK_DELAY)
	_lift_tw.tween_property(self, "lift", 1.0, PEEK_UP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_lift_tw.tween_property(self, "lift", 0.0, PEEK_DOWN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _lift_to(v: float) -> void:
	if _lift_tw:
		_lift_tw.kill()
	var d := Access.dur(0.15)
	if d <= 0.0:
		lift = v
		return
	_lift_tw = create_tween()
	_lift_tw.tween_property(self, "lift", v, d)


# --- Dessin (dans le guichet, par Counter._draw_bubble) ------------------------------------------------------------

## La bulle du récit dans `ci` : `full`, la bulle dépliée ; `appear`, son ouverture (Counter.bubble_k : elle grandit
## depuis son centre) ; `parts` phrases, `part` celle en cours (-1 : il a salué). Renvoie ce qu'elle couvre.
func paint(ci: CanvasItem, full: Rect2, appear: float, parts: int, part: int) -> Rect2:
	_full = full
	if style == Style.TAB:
		return _paint_tab(ci, full, appear, parts, part)
	return _paint_corner(ci, full, appear, parts, part)


## Les deux petits ronds de la bulle, vers la tête du fantôme (comme Counter._draw_bubble).
static func _tail(ci: CanvasItem, r: Rect2, appear: float) -> void:
	var paper := Access.paper(Sketch.CREAM)
	ci.draw_circle(Vector2(r.position.x - 12.0, r.position.y + r.size.y * 0.6 + 16.0), 6.0 * appear, paper)
	ci.draw_circle(Vector2(r.position.x - 23.0, r.position.y + r.size.y * 0.6 + 30.0), 4.0 * appear, paper)


## Coin corné : la bulle se plie vers son départ (en haut à gauche) jusqu'au billet, qui montre où en est le récit.
func _paint_corner(ci: CanvasItem, full: Rect2, appear: float, parts: int, part: int) -> Rect2:
	var r := paper_at(full, k)
	_tail(ci, r, appear)
	var c := r.get_center()
	var rs := Rect2(c - r.size * 0.5 * appear, r.size * appear)
	var cut := lerpf(lerpf(CUT, CUT_LIFT, lift), lerpf(NOTE_CUT, NOTE_CUT_LIFT, lift), k) * appear
	var rad := lerpf(RAD, NOTE_RAD, k) * appear
	var paper := Access.paper(Sketch.CREAM)
	if appear < 0.5 or rs.size.y < cut + rad + 4.0:
		Sketch.rrect(ci, rs, rad, paper, Sketch.INK, Access.line_w(LINE), 31.0)   # la bulle qui paraît, trop petite
		return rs
	Sketch.shape(ci, dog_eared(rs, rad, cut), paper, Sketch.INK, Access.line_w(LINE))
	_flap(ci, rs, cut)
	var dots := smoothstep(0.6, 1.0, k)
	if dots > 0.0:
		_dots(ci, Vector2(rs.position.x + (rs.size.x - cut * 0.5) * 0.5, rs.get_center().y + 1.0), parts, part, dots)
	return rs


## Le contour de la bulle au coin haut droit corné : trois coins arrondis (Sketch.rrect_pts), le quatrième coupé en
## biais sur `cut` px. Jamais deux points confondus : `cut` + `rad` restent sous la largeur et la hauteur.
static func dog_eared(r: Rect2, rad: float, cut: float) -> PackedVector2Array:
	var arcs := Sketch.rrect_pts(r, rad, 4)   # 4 coins de 5 points : haut gauche, haut droit, bas droit, bas gauche
	var out := PackedVector2Array()
	for i in arcs.size():
		if i == 5:
			out.append(Vector2(r.end.x - cut, r.position.y))
			out.append(Vector2(r.end.x, r.position.y + cut))
		elif i < 5 or i > 9:
			out.append(arcs[i])
	return out


## Le rabat du coin corné : le dos du papier, un peu plus sombre, rabattu sur la bulle (sa pointe est le coin replié
## par la diagonale), avec une ombre douce dessous ; il s'ombre davantage quand on le soulève.
func _flap(ci: CanvasItem, r: Rect2, cut: float) -> void:
	var a := Vector2(r.end.x - cut, r.position.y)
	var b := Vector2(r.end.x, r.position.y + cut)
	var tip := Vector2(r.end.x - cut, r.position.y + cut)
	var sh := Vector2(-1.5, 2.0) * (1.0 + lift)
	ci.draw_colored_polygon(PackedVector2Array([a + Vector2(0.0, 1.0), tip + sh, b + Vector2(-1.0, 0.0)]), Color(Sketch.SHADOW, 0.22 + 0.1 * lift))
	Sketch.shape(ci, PackedVector2Array([a, b, tip]), Access.paper(FLAP), Sketch.INK, Access.line_w(2.0), 1.0, 1.0, true, false)


## Où en est le récit (comme au bas de la bulle, Counter._draw_story_marks) : un point plein par phrase dite, un rond
## vide pour celles qui restent ; tous vides tant qu'il n'a fait que saluer.
func _dots(ci: CanvasItem, c: Vector2, parts: int, part: int, a: float) -> void:
	var ink := Access.text_col(Sketch.INK)
	var x0 := c.x - (parts - 1) * 6.0
	for i in parts:
		var p := Vector2(x0 + i * 12.0, c.y)
		if i <= part:
			ci.draw_circle(p, 3.2, Color(ink, 0.75 * a))
		else:
			ci.draw_arc(p, 3.0, 0.0, TAU, 10, Color(ink, 0.55 * a), 1.3, true)


## Languette : la bulle s'enroule par le bas comme un store ; le rouleau se forme au bas de la feuille et monte avec
## lui, la languette pend dessous. Enroulé, il garde la place (les points du récit, sur le rouleau).
func _paint_tab(ci: CanvasItem, full: Rect2, appear: float, parts: int, part: int) -> Rect2:
	var r := Rect2(full.position, Vector2(full.size.x, _tab_h(full, k)))
	_tail(ci, r, appear)
	var c := r.get_center()
	var rs := Rect2(c - r.size * 0.5 * appear, r.size * appear)
	var paper := Access.paper(Sketch.CREAM)
	if appear < 0.5:
		Sketch.rrect(ci, rs, RAD * appear, paper, Sketch.INK, Access.line_w(LINE), 31.0)   # la bulle qui paraît
		return rs
	var roll := _roll_h(k)   # épaisseur du rouleau déjà formé
	_tab(ci, Vector2(rs.get_center().x, rs.end.y), appear)   # son haut passe derrière le bas de la feuille ou le rouleau
	var sheet := Rect2(rs.position, Vector2(rs.size.x, rs.size.y - roll))
	if sheet.size.y >= 10.0:
		Sketch.rrect(ci, sheet, minf(RAD * appear, sheet.size.y * 0.5 - 1.0), paper, Sketch.INK, Access.line_w(LINE), 31.0)
	if roll >= 3.0:
		_roll(ci, Rect2(rs.position.x - 3.0, rs.end.y - roll, rs.size.x + 6.0, roll))
	var dots := smoothstep(0.6, 1.0, k)
	if dots > 0.0:
		_dots(ci, Vector2(rs.position.x + 40.0, rs.end.y - roll * 0.5), parts, part, dots)
	if k <= 0.0:
		return rs
	return Rect2(rs.position.x - 3.0, rs.position.y, rs.size.x + 6.0, rs.size.y + TAB_H)


## Le rouleau : un cylindre de papier, un peu plus large que la feuille, un reflet sur le dessus et l'enroulement
## à ses deux bouts.
func _roll(ci: CanvasItem, r: Rect2) -> void:
	var h := r.size.y
	Sketch.rrect(ci, r, h * 0.5 - 0.5, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.2), 1.0, false)
	if h < 8.0:
		return
	ci.draw_line(Vector2(r.position.x + h * 0.6, r.position.y + h * 0.3), Vector2(r.end.x - h * 0.6, r.position.y + h * 0.3), Color(Sketch.WHITE, 0.8), 1.6, true)
	ci.draw_line(Vector2(r.position.x + h * 0.6, r.end.y - h * 0.24), Vector2(r.end.x - h * 0.6, r.end.y - h * 0.24), Color(Sketch.SHADOW, 0.14), 1.6, true)
	for x: float in [r.position.x + h * 0.5, r.end.x - h * 0.5]:
		ci.draw_arc(Vector2(x, r.get_center().y), h * 0.26, 0.3, TAU * 0.8, 10, Color(Sketch.INK, 0.7), 1.2, true)


## La languette : un bout de papier plus sombre qui pend sous le bord (son haut passe derrière), percé d'un œillet ;
## survolée, elle s'allonge un peu, comme tirée.
func _tab(ci: CanvasItem, top: Vector2, appear: float) -> void:
	var w := TAB_W * appear
	var h := (TAB_H + TAB_PULL * lift) * appear
	var r := Rect2(top.x - w * 0.5, top.y - 8.0 * appear, w, h + 8.0 * appear)
	Sketch.rrect(ci, r, 7.0 * appear, Access.paper(Sketch.PAPER_DARK), Sketch.INK, Access.line_w(2.0), 1.0, false)
	var eye := Vector2(top.x, r.end.y - 7.0 * appear)
	ci.draw_circle(eye, 3.0 * appear, Color(Sketch.SHADOW, 0.45))
	ci.draw_arc(eye, 3.0 * appear, 0.0, TAU, 12, Sketch.INK, 1.3, true)
