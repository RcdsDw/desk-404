class_name Papier
extends RefCounted
## Direction « papier et tampons » de la colonne de droite. `Ui.papier` : "a" registre agrafé, la colonne du jeu
## (retenue le 11 déc. 2026) ; "b" fiches bristol dans une chemise kraft et "c" formulaire à cases, les deux autres
## propositions, gardées éteintes ; "" : la colonne d'avant. Ce fichier : couleurs, mots des tampons, teinte de nuit,
## onglets du haut et du bas, lot d'achat, cercle au stylo, fond de la colonne, titres de famille des améliorations. Les
## rangées : PapierRows ; le montage de la colonne et sa nuit : PapierColumn ; les coups de tampon : PapierFx.
##
## Langage de la colonne (décisions du 11 déc. 2026) :
##  - papier crème grainé, encre brune, ombre violette ; le bouton d'achat est ocre quand on peut payer, papier terne
##    sinon (son libellé et son prix s'y écrivent à l'encre délavée : ce n'est pas une faute) ;
##  - aucun tampon d'état (nouveau, payé, verrouillé, trop cher) : un seul tampon aux Améliorations, CLASSÉ, sur celle qui
##    est au maximum ; à l'Immeuble, le seul coup de tampon est celui du palier franchi (FloorTier, sur main) ;
##  - tous les tampons du jeu et le cercle au stylo sont au rouge des tampons (Sketch.STAMP_INK, Access.stamp_col) ;
##  - en bas, les onglets des écrans, « Guichet » en premier (il referme l'écran ouvert) ; l'onglet de l'écran ouvert est
##    entouré au stylo, et le cercle se trace à chaque changement (`pen_k_for`) ; une pastille brique signale ce qui
##    attend (Atelier, Registre, Coffre) ;
##  - la nuit, toute la colonne bleuit avec la pièce (teinte multipliée, comme le décor : voir `tint`).

const X0 := 885.0                       # bord gauche de la colonne (le trait de séparation du décor est à x 884)
const SHEET_TOP := 46.0                 # haut de la feuille (a) et de la chemise (b) : les onglets du haut s'y fondent
const SHEET := Rect2(888.0, 46.0, 378.0, 550.0)   # la feuille du registre (a), la chemise kraft (b)
const OCHRE := Color("#e5c384")         # GOLD éclairci de 30 % vers CREAM : le bouton d'achat abordable
## Le bouton quand c'est trop cher : PAPER_DARK éclairci de 65 % vers CREAM, un papier à peine terne où l'encre délavée
## (Access.soft_col) garde 4,5:1 sous la teinte de nuit de la colonne (dev/a11y_test).
const DULL := Color("#eee7d8")
const KRAFT := Color("#ddcebb")         # la chemise kraft (b)
const KRAFT_DARK := Color("#d6c6b0")    # onglet fermé de la chemise (b)
## Part de la teinte de nuit de la pièce que prend la colonne : assez pour qu'elle bleuisse avec le décor, pas plus
## (les contrastes de nuit sont mesurés par dev/a11y_test, teinte pleine).
const NIGHT_SHARE := 0.75
## Onglets du bas : deux rangées, « Guichet » en premier. Largeurs calculées sur les libellés (voir `nav_rects`).
const NAV_ROWS := [["Guichet", "Atelier", "Compétences", "Dossiers"], ["Registre", "Direction", "Coffre", "Cycles"]]
const NAV_Y := [604.0, 656.0]
const NAV_H := 40.0
const NAV_X := Vector2(900.0, 1272.0)
const NAV_GAP := 6.0
const GUICHET_TIP := "Retour au guichet : les âmes t'attendent."
## Les deux seuls mots de tampon de la colonne, en capitales comme de vrais tampons : CLASSÉ sur une amélioration au
## maximum, et celui du palier franchi par un étage (« PALIER ×1,3 », voir `tier_word`).
const WORDS := {"max": "CLASSÉ", "tier": "PALIER"}
## Le lot d'achat, case par case (Game.buy_amount ; 0 : « Max »).
const LOTS := [1, 10, 100, 0]
## (b) les onglets du bas sont des intercalaires de couleur, à peine teintés (mêlés à 66 % de crème)
const B_TABS := {
	"Guichet": Sketch.CREAM, "Atelier": Sketch.SAGE, "Compétences": Sketch.DUST_BLUE, "Dossiers": Sketch.GOLD,
	"Registre": Sketch.ACCENT, "Direction": Sketch.STONE, "Coffre": Sketch.WOOD_LIGHT, "Cycles": Sketch.TEAL,
}
const B_TAB_MIX := 0.66


static func on() -> bool:
	return Ui.papier != ""


## Variante en cours ("a" si le réglage est vide : sert aux tests qui dessinent hors de la scène).
static func v() -> String:
	return Ui.papier if Ui.papier != "" else "a"


static func word(key: String) -> String:
	return String(WORDS[key])


## Teinte de la colonne : la nuit de la pièce (DecorData.MOMENTS, « nuit »), à NIGHT_SHARE, selon Background.night_k.
## `k` imposé (0..1) : pour les tests.
static func tint(k: float = -1.0) -> Color:
	var night: Color = (DecorData.MOMENTS["nuit"] as Dictionary)["room"]
	var kk := Background.night_k if k < 0.0 else k
	return Color.WHITE.lerp(night, clampf(kk, 0.0, 1.0) * NIGHT_SHARE)


## Encres de la colonne. La nuit, la teinte assombrit le papier autant que l'encre : les textes posés sur un aplat plus
## soutenu que la crème (onglets kraft ou teintés, chemise kraft, bouton ocre) prennent une encre un peu plus foncée que
## INK, de jour comme de nuit, pour garder 4,5:1 sous la teinte pleine et le voile d'écran (mesuré par dev/a11y_test).
## Onglets, lot d'achat, explication des améliorations :
static func ink() -> Color:
	return Access.ink_col.darkened(0.2)


## Libellé et prix du bouton d'achat ocre (l'aplat le plus soutenu de la colonne) :
static func btn_ink() -> Color:
	return Access.ink_col.darkened(0.4)


## Le nœud du palier posé sur une ligne d'étage (FloorTier, enfant de FloorRow : son coup de tampon), ou null. Cherché par
## son nom de classe en texte.
static func floor_tier_of(row: Node) -> CanvasItem:
	for n: Node in row.get_children():
		var s: Script = n.get_script()
		if s != null and s.get_global_name() == &"FloorTier":
			return n as CanvasItem
	return null


## Fond du bouton d'achat : ocre (abordable, s'éclaircit au survol `hover`) ou papier terne.
static func buy_fill(afford: bool, hover: float) -> Color:
	if not afford:
		return Access.paper(DULL)
	return Access.paper(OCHRE.lerp(Ui.HOVER_TOP, 0.45 * clampf(hover, 0.0, 1.0)))


## Fond des rangées (papier de lecture) et de la feuille.
static func paper() -> Color:
	return Access.paper(Sketch.CREAM)


## Couleur d'un intercalaire (b).
static func b_tab_col(key: String) -> Color:
	return Access.paper((B_TABS.get(key, Sketch.CREAM) as Color).lerp(Sketch.CREAM, B_TAB_MIX))


## Aplat sous le libellé d'un onglet, du haut (`top` : Immeuble, Améliorations) ou du bas (`key` : l'écran), ouvert ou
## non, survolé (`lit`) ou non. Sert au dessin des onglets et aux mesures de contraste (dev/a11y_test).
static func tab_fill(variant: String, top: bool, key: String, open: bool, lit: bool) -> Color:
	if variant == "c":
		# (c) le libellé est écrit sur le formulaire ; seul le coupon du bas s'éclaircit au survol
		return Ui.hover_fill(paper(), 0.8) if lit and not top else paper()
	var base: Color
	if top:
		if open:
			base = paper() if variant == "a" else Access.paper(KRAFT)
		else:
			base = Access.paper(Sketch.PAPER_DARK if variant == "a" else KRAFT_DARK)
		return Ui.hover_fill(base, 0.7) if lit and not open else base
	if variant == "a":
		base = paper() if open else Access.paper(Sketch.PAPER)
	else:
		base = b_tab_col(key)
	return Ui.hover_fill(base, 0.7) if lit else base


## Aplat sous le libellé d'une case du lot d'achat : la feuille (a), le ticket (b), le formulaire (c).
static func lot_fill(variant: String, chosen: bool, lit: bool) -> Color:
	if variant != "b":
		return paper()
	var fill := paper() if chosen else Access.paper(Sketch.PAPER)
	return Ui.hover_fill(fill, 0.7) if lit else fill


# --- Tampons ---------------------------------------------------------------------------------------------------------

## Rectangle occupé par un tampon `s` (taille `fs`) centré en `c`, sans son inclinaison (contrôles de mise en page).
static func stamp_rect(s: String, c: Vector2, fs: int) -> Rect2:
	var w := Ui.title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
	var h := fs + 12.0
	return Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))


## Le mot du coup de tampon d'un palier franchi : « PALIER ×1,3 » (le multiplicateur d'un palier, à la française), ou
## « 3 PALIERS » quand un achat en franchit plusieurs. Le même que celui de FloorTier sur main.
static func tier_word(crossed: int) -> String:
	if crossed > 1:
		return "%d %sS" % [crossed, word("tier")]
	return "%s ×%s" % [word("tier"), mult_text(Game.tier_mult(FloorsData.TIER_SIZE))]


## « 1,3 » : un multiplicateur à la française (deux décimales au plus, sans zéro inutile).
static func mult_text(m: float) -> String:
	return ("%.2f" % m).rstrip("0").rstrip(".").replace(".", ",")


## Un trait à la main (a) : ellipse un peu ouverte qui se chevauche, comme un choix entouré au stylo. `k` (0..1) : la part
## déjà tracée, depuis le début du trait (le cercle qui se dessine).
static func circled(rid: RID, c: Vector2, rx: float, ry: float, col: Color, w: float, k: float = 1.0) -> void:
	if k <= 0.0:
		return
	var n := 30
	var reach := clampf(k, 0.0, 1.0) * n   # segments tracés, le dernier en partie
	var pts := PackedVector2Array()
	for i in int(ceil(reach)) + 1:
		var t := minf(float(i), reach) / n
		var a := -2.6 + t * (TAU + 0.5)
		var r := 1.0 + 0.06 * t
		pts.append(c + Vector2(cos(a) * rx * r, sin(a) * ry * (1.0 + 0.1 * t) - 1.5 * t))
	if pts.size() >= 2:
		RenderingServer.canvas_item_add_polyline(rid, pts, PackedColorArray([col]), w, true)


# --- Le cercle au stylo (a) ------------------------------------------------------------------------------------------
# Autour de l'onglet du bas ouvert et de la case choisie du lot d'achat. Il se trace comme un trait de stylo à chaque
# changement (11 déc. 2026) ; mouvements réduits : il paraît d'un coup. Celui de l'ouverture de la partie est déjà tracé.
# PapierColumn redessine l'onglet ou la case pendant le trait.

## Durée du trait (s).
static var pen_t: float = 0.4
## Faux : le cercle du lot d'achat paraît d'un coup (seul celui des onglets se trace).
static var trace_lot: bool = true
static var _pen_key: String = ""       # l'onglet du bas entouré ("" : aucun)
static var _pen_t0: float = -1000.0    # instant où son trait a commencé (s)
static var _pen_quiet: bool = true     # le prochain cercle est déjà tracé : l'ouverture de la partie
static var _lot_i: int = -1            # la case du lot entourée (-1 : pas encore vue)
static var _lot_t0: float = -1000.0


## Remet le stylo au repos : une nouvelle scène principale (PapierColumn.attach).
static func pen_reset() -> void:
	_pen_key = ""
	_pen_t0 = -1000.0
	_pen_quiet = true
	_lot_i = -1
	_lot_t0 = -1000.0


static func _now() -> float:
	return Time.get_ticks_usec() * 0.000001


## Part tracée d'un trait commencé à `t0` : lent au départ et à l'arrivée, comme une main.
static func _stroke(t0: float) -> float:
	if Access.reduced_motion or pen_t <= 0.0:
		return 1.0
	var u := clampf((_now() - t0) / pen_t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## L'onglet du bas `key` vient d'être habillé, ouvert (`open`) ou non : un nouvel onglet ouvert lance un trait.
static func _pen_follow(key: String, open: bool) -> void:
	if open and key != _pen_key:
		_pen_key = key
		_pen_t0 = -1000.0 if _pen_quiet else _now()
		_pen_quiet = false
	elif not open and key == _pen_key:
		_pen_key = ""


## Part tracée (0..1) du cercle au stylo autour de l'onglet du bas `key` (0 : il n'est pas entouré).
static func pen_k_for(key: String) -> float:
	return _stroke(_pen_t0) if key != "" and key == _pen_key else 0.0


## L'onglet dont le cercle se trace en ce moment ("" : aucun).
static func pen_busy() -> String:
	return _pen_key if pen_k_for(_pen_key) < 1.0 else ""


## La case du lot d'achat entourée (celle de Game.buy_amount) ; un nouveau choix lance un trait.
static func lot_sync() -> int:
	var i := LOTS.find(Game.buy_amount)
	if i != _lot_i:
		_lot_t0 = -1000.0 if _lot_i < 0 else _now()
		_lot_i = i
	return _lot_i


## Part tracée (0..1) du cercle au stylo autour de la case `i` du lot d'achat (0 : elle n'est pas entourée).
static func lot_k_for(i: int) -> float:
	if i < 0 or i != lot_sync():
		return 0.0
	return _stroke(_lot_t0) if trace_lot else 1.0


## Croix de case cochée (c), à l'encre violette.
static func cross(rid: RID, box: Rect2, col: Color, w: float) -> void:
	var r := box.grow(-3.5)
	RenderingServer.canvas_item_add_line(rid, r.position, r.end, col, w, true)
	RenderingServer.canvas_item_add_line(rid, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), col, w, true)


## La case à cocher (c) : papier, cerne fin ; cochée d'une croix violette.
static func checkbox(rid: RID, box: Rect2, ticked: bool, lit: bool) -> void:
	var fill := Ui.hover_fill(paper(), 0.8) if lit else paper()
	Sketch.paint(rid, Sketch.rrect_pts(box, 1.5, 1), fill, Sketch.INK, Access.line_w(1.5), true, false)
	if ticked:
		cross(rid, box, Access.accent_col, Access.line_w(2.4))


## Pastille brique (a, b) ou astérisque de champ obligatoire (c) : quelque chose attend derrière cet onglet.
static func alert_mark(rid: RID, c: Vector2, variant: String) -> void:
	if variant == "c":
		var col := Access.alert_col
		for k in 3:
			var a := PI * 0.5 + k * PI / 3.0
			var d := Vector2(cos(a), sin(a)) * 5.5
			RenderingServer.canvas_item_add_line(rid, c - d, c + d, col, 2.2, true)
		return
	Sketch.paint(rid, Sketch.ellipse_pts(c, 4.5, 4.5, 12), Sketch.STAMP, Sketch.INK, 1.2, true, false)


## Pointillé (perforation) entre `a` et `b`.
static func dashes(rid: RID, a: Vector2, b: Vector2, col: Color, w: float, dash: float = 5.0, gap: float = 4.0) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var d := (b - a) / length
	var s := 0.0
	while s < length:
		var e := minf(s + dash, length)
		RenderingServer.canvas_item_add_line(rid, a + d * s, a + d * e, col, w, true)
		s = e + gap


## Contour pointillé d'un rectangle (coupon détachable, c).
static func dashed_rect(rid: RID, r: Rect2, col: Color, w: float) -> void:
	dashes(rid, r.position, Vector2(r.end.x, r.position.y), col, w)
	dashes(rid, Vector2(r.end.x, r.position.y), r.end, col, w)
	dashes(rid, r.end, Vector2(r.position.x, r.end.y), col, w)
	dashes(rid, Vector2(r.position.x, r.end.y), r.position, col, w)


# --- Onglets, lot d'achat --------------------------------------------------------------------------------------------

## Habille un onglet : `top` (Immeuble, Améliorations) ou du bas (`key` : nom de l'écran). Appelé par main.gd
## (`_tiroirs_tab_style`) chaque fois que l'onglet ouvert ou une alerte change.
static func tab_style(b: Button, on_tab: bool, top: bool, alert: bool, key: String = "") -> void:
	if not top:
		_pen_follow(key, on_tab)   # l'onglet qu'on vient d'ouvrir : son cercle au stylo se trace
	# PERF : les neuf surcharges en un seul changement de thème (sinon le bouton refait son texte à chacune : rhabiller
	# les dix onglets du bas, à l'arrivée d'une note, coûtait une image de 10 ms)
	b.begin_bulk_theme_override()
	var names := ["normal", "hover", "pressed", "hover_pressed"]
	for i in names.size():
		var lit := i == 1 or i == 3
		var box: StyleBox = TopTab.new(v(), on_tab, lit, alert) if top else BottomTab.new(v(), key, on_tab, lit, alert)
		b.add_theme_stylebox_override(names[i], box)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink())
	b.end_bulk_theme_override()


## Lot d'achat (×1 ×10 ×100 Max) : place et habillage de la case `k` (0..3). Appelé par main.gd (`_amount_button`).
static func style_amount(b: Button, k: int) -> void:
	var r := amount_rect(k)
	b.position = r.position
	b.size = r.size
	b.add_theme_stylebox_override("normal", LotCell.new(v(), false, false, k))
	b.add_theme_stylebox_override("hover", LotCell.new(v(), false, true, k))
	b.add_theme_stylebox_override("pressed", LotCell.new(v(), true, false, k))
	b.add_theme_stylebox_override("hover_pressed", LotCell.new(v(), true, true, k))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink())


## Place de la case `k` du lot d'achat (la case à cocher de « c » demande plus de largeur).
static func amount_rect(k: int, variant: String = "") -> Rect2:
	if (variant if variant != "" else v()) == "c":
		return Rect2(902.0 + 72.0 * k, 54.0, 68.0, 32.0)
	return Rect2(902.0 + 64.0 * k, 54.0, 58.0, 32.0)


## Taille de police des onglets du bas.
static func nav_font(variant: String = "") -> int:
	return 15 if (variant if variant != "" else v()) == "c" else 16


## Marge de texte d'un onglet du bas (les deux côtés ensemble ; « c » y ajoute sa case à cocher).
static func nav_pad(variant: String = "") -> float:
	return 30.0 if (variant if variant != "" else v()) == "c" else 22.0


## Rectangles des onglets du bas : deux rangées justifiées entre NAV_X.x et NAV_X.y, chaque largeur tirée de son libellé.
static func nav_rects(variant: String = "") -> Dictionary:
	var vv := variant if variant != "" else v()
	var fs := nav_font(vv)
	var out := {}
	for row in NAV_ROWS.size():
		var keys: Array = NAV_ROWS[row]
		var widths: Array[float] = []
		var total := NAV_GAP * (keys.size() - 1)
		for key: String in keys:
			var w := Ui.body.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + nav_pad(vv) + (24.0 if vv == "c" else 0.0)
			widths.append(w)
			total += w
		var extra := (NAV_X.y - NAV_X.x - total) / keys.size()
		var x := NAV_X.x
		for i in keys.size():
			var w := widths[i] + extra
			out[keys[i]] = Rect2(x, float(NAV_Y[row]), w, NAV_H)
			x += w + NAV_GAP
	return out


# --- Fond de la colonne ----------------------------------------------------------------------------------------------

## Le fond de la colonne, dessiné une fois (et à chaque changement d'onglet) derrière les boutons et les listes.
## `tab` : l'onglet du haut ouvert (la ligne du lot d'achat n'est écrite que sous « Immeuble »).
static func paint_back(ci: CanvasItem, tab: String) -> void:
	var vv := v()
	var col_rect := Rect2(X0, 0.0, 1280.0 - X0, 720.0)
	if vv == "c":
		_back_form(ci, col_rect, tab)
		return
	Sketch.rrect(ci, col_rect, 0.6, Sketch.PAPER_DARK, Sketch.CLEAR, 0.0, 1.0, false)   # le bureau sous la colonne
	if vv == "a":
		# deux feuilles dessous, décalées : le registre en compte d'autres
		for k: int in [2, 1]:
			var o := Vector2(2.5, 2.5) * float(k)
			Sketch.rrect(ci, Rect2(SHEET.position + o, SHEET.size), 3.0, Sketch.PAPER.lerp(Sketch.PAPER_DARK, 0.3 * (k - 1)), Sketch.INK, Access.line_w(1.1), 30.0 + k, false)
		Sketch.rrect(ci, SHEET, 3.0, paper(), Sketch.INK, Access.line_w(2.0), 33.0, true)
		# la marge du registre : un double filet brique très pâle
		for x in [901.0, 904.0]:
			ci.draw_line(Vector2(x, SHEET.position.y + 46.0), Vector2(x, SHEET.end.y - 4.0), Color(Sketch.STAMP, 0.35), 1.2, true)
		# l'agrafe, en haut à droite, sous le bouton Menu
		ci.draw_set_transform(Vector2(1240.0, 64.0), -0.45, Vector2.ONE)
		Sketch.rrect(ci, Rect2(-10.0, -2.2, 20.0, 4.4), 1.5, Sketch.STONE, Sketch.INK, 1.2, 35.0, false)
		ci.draw_line(Vector2(-7.0, 0.0), Vector2(7.0, 0.0), Color(Sketch.WHITE, 0.7), 1.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# double filet de comptable sous l'en-tête
		for y in [88.5, 91.5]:
			ci.draw_line(Vector2(SHEET.position.x + 4.0, y), Vector2(SHEET.end.x - 4.0, y), Color(Sketch.INK, 0.45), 1.1, true)
	else:
		# la chemise kraft
		Sketch.rrect(ci, SHEET, 5.0, Access.paper(KRAFT), Sketch.INK, Access.line_w(2.0), 33.0, true)
		ci.draw_line(Vector2(SHEET.position.x + 6.0, 90.5), Vector2(SHEET.end.x - 6.0, 90.5), Color(Sketch.INK, 0.3), 1.2, true)
	# les rangées d'onglets du bas posent sur leur filet
	for y: float in NAV_Y:
		ci.draw_line(Vector2(SHEET.position.x + 2.0, y + NAV_H + 0.5), Vector2(1276.0, y + NAV_H + 0.5), Color(Sketch.INK, 0.6), Access.line_w(1.4), true)


## (c) Toute la colonne est le formulaire : un double cadre imprimé, la ligne des rubriques, celle du lot, la liste,
## puis les coupons des écrans.
static func _back_form(ci: CanvasItem, col_rect: Rect2, _tab: String) -> void:
	Sketch.rrect(ci, col_rect, 0.6, paper(), Sketch.CLEAR, 0.0, 1.0, false)
	var frame := Rect2(890.0, 5.0, 385.0, 710.0)
	ci.draw_rect(frame, Color(Sketch.INK, 0.55), false, Access.line_w(1.3))
	ci.draw_rect(frame.grow(-3.0), Color(Sketch.INK, 0.3), false, 0.8)
	for y in [50.5, 90.5]:
		ci.draw_line(Vector2(frame.position.x + 3.0, y), Vector2(frame.end.x - 3.0, y), Color(Sketch.INK, 0.5), 1.0, true)
	ci.draw_line(Vector2(frame.position.x + 3.0, 595.5), Vector2(frame.end.x - 3.0, 595.5), Color(Sketch.INK, 0.6), Access.line_w(1.4), true)


## Titre d'une famille d'améliorations (Le tapis, Le guichetier…), dans une couche de 364×30.
static func paint_header(ci: CanvasItem, label: String) -> void:
	var vv := v()
	match vv:
		"a":
			# titre à l'encre violette, souligné du double filet du comptable
			Sketch.title(ci, label, Vector2(10.0, 19.0), 15, Access.accent_col)
			for y in [24.5, 27.5]:
				ci.draw_line(Vector2(10.0, y), Vector2(354.0, y), Color(Sketch.INK, 0.45), 1.1, true)
		"b":
			# un petit intercalaire crème qui dépasse de la pile de fiches
			var tw := Ui.title.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			Sketch.shape(ci, Ui.tab_pts(Rect2(6.0, 3.0, tw + 22.0, 26.0), 6.0, 29.0), paper(), Sketch.INK, Access.line_w(1.6), 1.0, 1.2, false, false)
			Sketch.title(ci, label, Vector2(17.0, 22.0), 15, Access.ink_col)
		_:
			# rubrique du formulaire : entre deux filets
			ci.draw_line(Vector2(4.0, 4.5), Vector2(360.0, 4.5), Color(Sketch.INK, 0.5), 1.0, true)
			ci.draw_line(Vector2(4.0, 27.5), Vector2(360.0, 27.5), Color(Sketch.INK, 0.5), 1.0, true)
			Sketch.title(ci, label, Vector2(10.0, 21.0), 15, Access.ink_col)


# --- Boîtes de style (onglets et cases) -------------------------------------------------------------------------------

## Onglet du haut. (a) cavalier de la feuille, coins ronds ; (b) cavalier taillé de la chemise kraft ; ouverts, ils se
## fondent dans la feuille (le trait du bord passe dessous) ; fermés, ils restent derrière, plus bas, plus sombres.
## (c) une case à cocher de rubrique, cochée sur l'onglet ouvert.
class TopTab extends StyleBox:
	var vv: String = "a"
	var open: bool = false
	var lit: bool = false
	var alert: bool = false

	func _init(variant: String = "a", is_open: bool = false, is_lit: bool = false, with_alert: bool = false) -> void:
		vv = variant
		open = is_open
		lit = is_lit
		alert = with_alert
		set_content_margin_all(4.0)
		if vv == "c":
			content_margin_left = 34.0
		else:
			content_margin_top = 2.0 if open else 10.0

	func _draw(rid: RID, rect: Rect2) -> void:
		if vv == "c":
			var box := Rect2(rect.position.x + 10.0, rect.get_center().y - 9.0, 18.0, 18.0)
			Papier.checkbox(rid, box, open, lit)
			if lit and not open:
				RenderingServer.canvas_item_add_line(rid, Vector2(rect.position.x + 34.0, rect.end.y - 5.0), Vector2(rect.end.x - 8.0, rect.end.y - 5.0), Color(Sketch.INK, 0.35), 1.2, true)
			if alert:
				Papier.alert_mark(rid, Vector2(rect.end.x - 9.0, rect.position.y + 9.0), vv)
			return
		var edge := Papier.SHEET_TOP - 12.0   # le bord de la feuille, dans le repère du bouton (posé à y 12)
		var w := Access.line_w(2.0 if open else 1.6)
		var x0 := rect.position.x + w * 0.5
		var x1 := rect.end.x - w * 0.5
		var top := rect.position.y + (w * 0.5 if open else 6.0)
		var base := Papier.tab_fill(vv, true, "", open, lit)
		var r := Rect2(x0, top, x1 - x0, edge - top)
		var pts: PackedVector2Array
		if vv == "a":
			pts = Ui.tab_pts(r, 8.0, edge)
		else:
			pts = PackedVector2Array([Vector2(x0, edge), Vector2(x0 + 11.0, top), Vector2(x1 - 11.0, top), Vector2(x1, edge)])
		if open:
			# le corps descend sous le bord de la feuille et le couvre : l'onglet et la feuille ne font qu'un
			var body := pts.duplicate()
			body[0] = Vector2(body[0].x, rect.end.y)
			body[body.size() - 1] = Vector2(body[body.size() - 1].x, rect.end.y)
			Sketch.paint(rid, body, base, Sketch.CLEAR, 0.0, true, false)
			RenderingServer.canvas_item_add_polyline(rid, pts, PackedColorArray([Sketch.INK]), w, true)
			RenderingServer.canvas_item_add_line(rid, Vector2(x0 + 12.0, top + 4.5), Vector2(x1 - 12.0, top + 4.5), Sketch.ACCENT, 3.0, true)
		else:
			Sketch.paint(rid, pts, base, Sketch.INK, w, true, false)
		if alert:
			Papier.alert_mark(rid, Vector2(x1 - 12.0, top + 9.0), vv)


## Onglet du bas (un écran). (a) étiquette crème de registre posée sur son filet, l'écran ouvert est entouré au stylo
## rouge, d'un cercle qui se trace (Papier.pen_k_for) ; (b) intercalaire de couleur à peine teinté, l'ouvert dépasse et porte la barre lilas ; (c) coupon détachable
## au pointillé, avec sa case à cocher (cochée : l'écran ouvert ; « Guichet » quand aucun ne l'est).
class BottomTab extends StyleBox:
	var vv: String = "a"
	var key: String = ""
	var open: bool = false
	var lit: bool = false
	var alert: bool = false

	func _init(variant: String = "a", tab_key: String = "", is_open: bool = false, is_lit: bool = false, with_alert: bool = false) -> void:
		vv = variant
		key = tab_key
		open = is_open
		lit = is_lit
		alert = with_alert
		set_content_margin_all(4.0)
		if vv == "c":
			content_margin_left = 28.0
			content_margin_right = 4.0
		else:
			content_margin_top = 2.0 if open else 8.0

	func _draw(rid: RID, rect: Rect2) -> void:
		var w := Access.line_w(2.2 if open else 1.5)
		if vv == "c":
			var r := rect.grow(-1.5)
			var fill := Papier.tab_fill(vv, false, key, open, lit)
			Sketch.paint(rid, Sketch.rrect_pts(r, 2.0, 1), fill, Sketch.CLEAR, 0.0, true, false)
			if open:
				RenderingServer.canvas_item_add_polyline(rid, _closed(Sketch.rrect_pts(r, 2.0, 1)), PackedColorArray([Sketch.INK]), w, true)
			else:
				Papier.dashed_rect(rid, r, Color(Sketch.INK, 0.75), Access.line_w(1.3))
			var box := Rect2(r.position.x + 8.0, r.get_center().y - 7.0, 14.0, 14.0)
			Papier.checkbox(rid, box, open, false)
			if alert:
				Papier.alert_mark(rid, Vector2(r.end.x - 8.0, r.position.y + 8.0), vv)
			return
		var x0 := rect.position.x + w * 0.5
		var x1 := rect.end.x - w * 0.5
		var bottom := rect.end.y
		var top := rect.position.y + (w * 0.5 if open else 6.0)
		var r2 := Rect2(x0, top, x1 - x0, bottom - top)
		var base := Papier.tab_fill(vv, false, key, open, lit)
		var pts: PackedVector2Array
		if vv == "a":
			pts = Ui.tab_pts(r2, 7.0, bottom)
		else:
			pts = PackedVector2Array([Vector2(x0, bottom), Vector2(x0 + 8.0, top), Vector2(x1 - 8.0, top), Vector2(x1, bottom)])
		Sketch.paint(rid, pts, base, Sketch.CLEAR, 0.0, true, false)
		RenderingServer.canvas_item_add_polyline(rid, pts, PackedColorArray([Sketch.INK]), w, true)
		if open:
			if vv == "a":
				var c := Vector2(rect.get_center().x, top + (bottom - top) * 0.5 + 1.0)
				Papier.circled(rid, c, (x1 - x0) * 0.5 - 6.0, (bottom - top) * 0.5 - 4.0, Access.stamp_col, Access.line_w(2.0), Papier.pen_k_for(key))
			else:
				RenderingServer.canvas_item_add_line(rid, Vector2(x0 + 10.0, top + 4.5), Vector2(x1 - 10.0, top + 4.5), Sketch.ACCENT, 3.0, true)
		if alert:
			Papier.alert_mark(rid, Vector2(x1 - 9.0, top + 8.0), vv)

	static func _closed(p: PackedVector2Array) -> PackedVector2Array:
		var out := p.duplicate()
		out.append(p[0])
		return out


## Case du lot d'achat. (a) rien au repos, le lot choisi est entouré au stylo rouge, d'un cercle qui se trace
## (Papier.lot_k_for) ; (b) petit ticket crème, le choisi est cerné plus gras et porte la barre lilas ; (c) case à cocher
## devant le libellé.
class LotCell extends StyleBox:
	var vv: String = "a"
	var on: bool = false
	var lit: bool = false
	var index: int = -1   # la case : 0 ×1, 1 ×10, 2 ×100, 3 Max

	func _init(variant: String = "a", chosen: bool = false, is_lit: bool = false, i: int = -1) -> void:
		vv = variant
		on = chosen
		lit = is_lit
		index = i
		set_content_margin_all(4.0)
		if vv == "c":
			content_margin_left = 26.0

	func _draw(rid: RID, rect: Rect2) -> void:
		match vv:
			"a":
				var c := rect.get_center() + Vector2(0.0, 1.0)
				if on:
					# la case enfoncée est celle du lot choisi : son cercle se trace (entier si elles ne s'accordent pas)
					var k := Papier.lot_k_for(index) if index == Papier.lot_sync() else 1.0
					Papier.circled(rid, c, rect.size.x * 0.5 - 3.0, rect.size.y * 0.5 - 2.0, Access.stamp_col, Access.line_w(2.2), k)
				elif lit:
					Papier.circled(rid, c, rect.size.x * 0.5 - 3.0, rect.size.y * 0.5 - 2.0, Color(Sketch.INK, 0.3), 1.4)
			"b":
				var r := rect.grow(-2.0)
				var fill := Papier.lot_fill(vv, on, lit)
				Sketch.paint(rid, Sketch.rrect_pts(r, 5.0, 2), fill, Sketch.INK, Access.line_w(2.2 if on else 1.2), true, false)
				if on:
					RenderingServer.canvas_item_add_line(rid, Vector2(r.position.x + 9.0, r.end.y - 5.0), Vector2(r.end.x - 9.0, r.end.y - 5.0), Sketch.ACCENT, 2.5, true)
			_:
				var box := Rect2(rect.position.x + 5.0, rect.get_center().y - 8.0, 16.0, 16.0)
				Papier.checkbox(rid, box, on, lit)
