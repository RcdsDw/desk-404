class_name Ui
extends RefCounted
## Polices et constantes d'interface partagées.
## - title : Special Elite (machine à écrire) — titres, tampons, étiquettes de formulaire.
## - body  : Patrick Hand (écriture manuscrite) — texte courant, nombres, boutons.
## - hand  : Caveat — annotations griffonnées, petites notes.

static var title: Font = load("res://fonts/SpecialElite-Regular.ttf")
static var body: Font = load("res://fonts/PatrickHand-Regular.ttf")
static var hand: Font = load("res://fonts/Caveat.ttf")

## Zone de contenu d'un écran plein (Atelier, Compétences, Dossiers, Options) : Rect2 relatif à l'overlay.
const VIEW_RECT := Rect2(24.0, 84.0, 832.0, 612.0)


# --- Navigation clavier partagée (écrans pleins dessinés à la main : pas de nœuds enfants focalisables) -------
# Principe : la vue prend le focus à l'ouverture (`kb_enable`), garde un index d'élément (-1 = anneau caché) et
# passe chaque touche à `kb_nav` avec la liste de ses rectangles (Rect2() de taille nulle = élément absent).
# Flèches : déplacement vers l'élément le plus proche dans la direction ; Entrée / Espace : activer.
# La première touche ne fait qu'afficher l'anneau (jamais d'action à l'aveugle). Une souris qui clique le cache.

const KB_IGNORED := -2   # `kb_nav` : la touche ne concerne pas la navigation (ne pas la consommer)

## Vue qui détient actuellement le focus clavier (le tapis ignore alors Espace et → : voir Counter._is_holding).
static var kb_owner: Control = null


## Rend une vue navigable au clavier : focus à l'ouverture, `kb_owner` tenu à jour, redessin aux changements de focus.
static func kb_enable(v: Control) -> void:
	v.focus_mode = Control.FOCUS_ALL
	v.focus_entered.connect(func() -> void:
		kb_owner = v
		v.queue_redraw())
	v.focus_exited.connect(func() -> void:
		if kb_owner == v:
			kb_owner = null
		v.queue_redraw())
	v.visibility_changed.connect(func() -> void:
		if v.is_visible_in_tree():
			v.grab_focus.call_deferred())


## true si le clavier est tenu par une vue vivante (et visible).
static func kb_busy() -> bool:
	return kb_owner != null and is_instance_valid(kb_owner) and kb_owner.is_visible_in_tree()


## Direction d'une flèche (écho compris : maintenir une flèche règle un curseur) ; Vector2.ZERO sinon.
static func kb_dir(event: InputEvent) -> Vector2:
	if not (event is InputEventKey):
		return Vector2.ZERO
	if event.is_action_pressed("ui_left", true):
		return Vector2.LEFT
	if event.is_action_pressed("ui_right", true):
		return Vector2.RIGHT
	if event.is_action_pressed("ui_up", true):
		return Vector2.UP
	if event.is_action_pressed("ui_down", true):
		return Vector2.DOWN
	return Vector2.ZERO


## Entrée ou Espace (sans répétition).
static func kb_accept(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select")


## Premier élément présent (-1 s'il n'y en a aucun).
static func kb_first(rects: Array) -> int:
	for i in rects.size():
		if (rects[i] as Rect2).size != Vector2.ZERO:
			return i
	return -1


## Élément voisin dans la direction `dir` : le plus proche vers l'avant, un écart latéral comptant double.
static func kb_step(rects: Array, cur: int, dir: Vector2) -> int:
	if cur < 0 or cur >= rects.size():
		return kb_first(rects)
	var c: Vector2 = (rects[cur] as Rect2).get_center()
	var best := cur
	var best_score := INF
	for i in rects.size():
		var r: Rect2 = rects[i]
		if i == cur or r.size == Vector2.ZERO:
			continue
		var d: Vector2 = r.get_center() - c
		var along := d.dot(dir)
		if along <= 1.0:
			continue
		var score := along + 2.0 * absf(d.dot(dir.orthogonal()))
		if score < best_score:
			best_score = score
			best = i
	return best


## Traite une touche. Renvoie (nouvel index, index activé ou -1) ; (cur, KB_IGNORED) si la touche ne concerne pas
## la navigation. Anneau caché (cur < 0) : la première touche l'affiche sur le premier élément sans rien activer.
static func kb_nav(event: InputEvent, rects: Array, cur: int) -> Vector2i:
	var dir := kb_dir(event)
	var acc := kb_accept(event)
	if dir == Vector2.ZERO and not acc:
		return Vector2i(cur, KB_IGNORED)
	if cur < 0 or cur >= rects.size() or (rects[cur] as Rect2).size == Vector2.ZERO:
		return Vector2i(kb_first(rects), -1)
	if acc:
		return Vector2i(cur, cur)
	return Vector2i(kb_step(rects, cur, dir), -1)


## Anneau de focus (même style que PaperButton) : contour ardoise épais, décollé de l'élément, sans ombre.
static func focus_ring(ci: CanvasItem, r: Rect2, radius: float = 10.0, sd: float = 130.0) -> void:
	Sketch.rrect(ci, r.grow(3.0), radius + 1.0, Sketch.CLEAR, Access.accent_col, 3.0, sd, false)


# --- Infobulles (tous les `tooltip_text` et `_get_tooltip` du jeu) ------------------------------------------------
# Godot dessine les infobulles avec les types de thème TooltipPanel (le cadre) et TooltipLabel (le texte). Le thème est
# posé sur la fenêtre racine (`install_tooltips`) : toute infobulle du jeu le prend sans rien faire, y compris celles des
# tampons du guichet. Papier crème grainé, ombre douce, cerne brun, police manuscrite du projet : jamais de plaque
# blanche ni de couleur vive. Trois variantes, au choix de l'utilisateur (captures : deliverables/interface_infobulles_*).

## « fiche » : fiche crème comme les onglets ; « lilas » : étiquette lilas pâle à cerne lilas ; « kraft » : papier
## de classeur plus soutenu, cerne délavé.
const TOOLTIP_STYLES := ["fiche", "lilas", "kraft"]
static var tooltip_style: String = "fiche"
## Taille des infobulles (10 déc. 2026, « les hover sont beaucoup trop grands, ils prennent tout l'écran ») : 15 px comme
## les noms des rangées, 250 px de large au plus (une bulle reste plus étroite que la colonne de droite), et seulement ce
## que l'élément n'affiche pas déjà.
const TIP_FONT_SIZE := 15
const TIP_WIDTH := 250.0


## Thème des infobulles dans le style demandé (couleurs relues à chaque appel : suit le contraste élevé).
static func tooltip_theme(style: String = tooltip_style) -> Theme:
	var fill := Sketch.CREAM
	var line := Sketch.INK
	var w := 2.0
	match style:
		"lilas":
			fill = Sketch.CREAM.lerp(Sketch.ACCENT, 0.14)
			line = Sketch.ACCENT.lerp(Sketch.INK, 0.35)
		"kraft":
			fill = Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.35)
			line = Sketch.INK_SOFT
			w = 1.6
	var box: StyleBox = preload("res://scripts/art/paper_box.gd").new(Access.paper(fill), true)
	box.set("line", line)
	box.set("width", w)
	box.set("radius", 8.0)
	box.content_margin_left = 12.0
	box.content_margin_right = 15.0    # l'ombre douce déborde à droite et en bas
	box.content_margin_top = 6.0
	box.content_margin_bottom = 9.0
	if tiroirs:   # prototype « Tiroirs » : l'infobulle est une étiquette de tiroir, à liseré bleu
		box = TipBox.new()
	var th := Theme.new()
	th.set_stylebox("panel", "TooltipPanel", box)
	th.set_font("font", "TooltipLabel", body)
	th.set_font_size("font_size", "TooltipLabel", TIP_FONT_SIZE)
	th.set_color("font_color", "TooltipLabel", Access.ink_col)
	th.set_color("font_shadow_color", "TooltipLabel", Color(0.0, 0.0, 0.0, 0.0))
	th.set_color("font_outline_color", "TooltipLabel", Color(0.0, 0.0, 0.0, 0.0))
	th.set_constant("outline_size", "TooltipLabel", 0)
	th.set_constant("shadow_offset_x", "TooltipLabel", 0)
	th.set_constant("shadow_offset_y", "TooltipLabel", 0)
	return th


## Pose le style des infobulles pour tout le jeu (écran titre et partie l'appellent à leur ouverture, et de nouveau
## quand le contraste élevé bascule). Un thème posé sur la fenêtre racine ne suffit pas : la bulle de Godot gardait
## son fond gris sombre (vérifié en capture). Le style va donc dans le thème du projet, ou à défaut dans le thème par
## défaut, que toutes les infobulles consultent en dernier recours.
static func install_tooltips(_root: Window = null, style: String = tooltip_style) -> void:
	var dst := _tooltip_host()
	if dst == null:
		return
	if not _tooltip_saved:   # le cadre et la police d'origine, rendus à la sortie (`uninstall_tooltips`)
		_tooltip_saved = true
		_tooltip_orig_box = dst.get_stylebox("panel", "TooltipPanel") if dst.has_stylebox("panel", "TooltipPanel") else null
		_tooltip_orig_font = dst.get_font("font", "TooltipLabel") if dst.has_font("font", "TooltipLabel") else null
	dst.merge_with(tooltip_theme(style))


## Rend au thème son cadre et sa police d'infobulle d'origine. Appelé quand l'écran titre ou la partie quittent l'arbre :
## sans cela, le thème par défaut garderait nos ressources (cadre scripté, police) jusqu'après le ménage de fin, et
## Godot signalerait « resources still in use at exit ».
static func uninstall_tooltips() -> void:
	var dst := _tooltip_host()
	if dst == null or not _tooltip_saved:
		return
	_tooltip_saved = false
	if _tooltip_orig_box != null:
		dst.set_stylebox("panel", "TooltipPanel", _tooltip_orig_box)
	elif dst.has_stylebox("panel", "TooltipPanel"):
		dst.clear_stylebox("panel", "TooltipPanel")
	if _tooltip_orig_font != null:
		dst.set_font("font", "TooltipLabel", _tooltip_orig_font)
	elif dst.has_font("font", "TooltipLabel"):
		dst.clear_font("font", "TooltipLabel")
	_tooltip_orig_box = null
	_tooltip_orig_font = null


static var _tooltip_saved: bool = false
static var _tooltip_orig_box: StyleBox = null
static var _tooltip_orig_font: Font = null


static func _tooltip_host() -> Theme:
	var dst := ThemeDB.get_project_theme()
	if dst == null:
		dst = ThemeDB.get_default_theme()
	return dst


## Survol commun des boutons dessinés (onglets, navigation, Menu, « Fermer », boutons papier) : l'aplat s'éclaircit vers
## une crème ivoire à peine lilas (l'ACCENT de la sélection, très dilué), jamais vers le blanc pur. `k` : avancement 0..1.
const HOVER_TOP := Color("#f8f3f3")


static func hover_fill(base: Color, k: float = 1.0) -> Color:
	return base.lerp(HOVER_TOP, 0.75 * clampf(k, 0.0, 1.0))


# --- Prototype de la direction « Tiroirs » (10 déc. 2026, soir ; proposition NON validée) ------------------------------
# Éteint par défaut : le jeu est exactement celui d'aujourd'hui. Allumé (lu à la construction de la scène principale),
# la colonne de droite devient le classeur bleu de la pièce : un étage = un tiroir, avec son étiquette crème et sa
# poignée ocre (le bouton d'achat). Les couleurs sont celles des classeurs du décor, relevées sur art/decor.

## Interrupteur du prototype « Tiroirs » (colonne de droite, onglets du bas, cadre des écrans, infobulles).
## Faux : rien ne change.
static var tiroirs: bool = false
## Couleurs relevées sur les deux classeurs du décor. À ramener dans la palette de Sketch si la direction est retenue.
const CABINET := Color("#a9bdd6")       # corps du classeur : le fond de la colonne
const DRAWER := Color("#b7c8db")        # façade d'un tiroir
const DRAWER_DULL := Color("#9fb1ca")   # métal terne : tiroir fermé à clé, poignée trop chère, onglet fermé
const LILAC_PALE := Color("#cfc9d8")    # ACCENT mêlé à CREAM (0,62) : l'étiquette de l'onglet ouvert


## Façade d'un tiroir dans `r`. `locked` : métal terne, à plat, cerne fin.
static func draw_drawer(ci: CanvasItem, r: Rect2, sd: float, locked: bool = false) -> void:
	if locked:
		Sketch.rrect(ci, r, 8.0, DRAWER_DULL, Sketch.INK, Access.line_w(1.2), sd, false)
	else:
		Sketch.rrect(ci, r, 8.0, DRAWER, Sketch.INK, Access.line_w(2.0), sd)


## L'étiquette crème glissée dans la fente du tiroir : c'est elle qui porte le texte.
static func draw_label(ci: CanvasItem, r: Rect2, sd: float) -> void:
	Sketch.rrect(ci, r, 6.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(1.5), sd, false)


## La poignée du tiroir : le bouton d'achat. `on` : on peut payer (ocre à plat, gros cerne, ombre, petit rehaut crème ;
## au survol `lift` 0..1 elle s'éclaircit et monte d'un pixel). Sinon : la place de la poignée, vide, de la couleur du
## corps du classeur, à plat, cerne fin (l'état ne tient pas à la couleur seule ; le prix en brique sombre y garde un
## contraste de 5,1).
static func draw_handle(ci: CanvasItem, r: Rect2, on: bool, lift: float, sd: float) -> void:
	if not on:
		Sketch.rrect(ci, r, 14.0, CABINET, Sketch.INK, Access.line_w(1.2), sd, false)
		return
	var up := Vector2(0.0, -lift)
	Sketch.rrect(ci, Rect2(r.position + Vector2(1.5, 3.0 + lift), r.size), 14.0, Color(Sketch.SHADOW, 0.2), Sketch.CLEAR, 0.0, sd, false)
	Sketch.rrect(ci, Rect2(r.position + up, r.size), 14.0, Sketch.GOLD.lerp(Sketch.CREAM, 0.25 * lift), Sketch.INK, Access.line_w(2.6), sd, false)
	var a := r.position + up + Vector2(16.0, 7.5)
	ci.draw_line(a, a + Vector2(18.0, 0.0), Color(Sketch.CREAM, 0.75), 2.0, true)


## Un curseur des Réglages dans `r` (même zone de clic qu'aujourd'hui) : un rail de métal bleu, la part réglée en
## lilas pâle, une poignée ronde ocre à la valeur `v` (0..1).
static func draw_slider(ci: CanvasItem, r: Rect2, v: float, sd: float) -> void:
	var rail := Rect2(r.position.x, r.position.y + 6.0, r.size.x, r.size.y - 12.0)
	Sketch.rrect(ci, rail, 5.0, DRAWER, Sketch.INK, Access.line_w(1.6), sd, false)
	var x := clampf(r.position.x + r.size.x * v, r.position.x + 11.0, r.end.x - 11.0)
	if v > 0.01:
		Sketch.rrect(ci, Rect2(rail.position, Vector2(x - rail.position.x, rail.size.y)), 5.0, LILAC_PALE, Sketch.INK, Access.line_w(1.6), sd, false)
	var c := Vector2(x, r.get_center().y)
	ci.draw_circle(c + Vector2(1.2, 2.2), 11.0, Color(Sketch.SHADOW, 0.2))
	Sketch.circle(ci, c, 11.0, Sketch.GOLD, Sketch.INK, Access.line_w(2.2))
	ci.draw_line(c + Vector2(-5.0, -5.0), c + Vector2(0.0, -6.5), Color(Sketch.CREAM, 0.75), 2.0, true)


## La petite glissière d'une bascule « oui / non », posée à droite dans le bouton `btn` : le rond est à gauche et crème
## sur « non », à droite et ocre sur « oui ». Le mot reste écrit dans le bouton : la glissière ne porte pas seule le sens.
static func draw_switch(ci: CanvasItem, btn: Rect2, on: bool) -> void:
	var track := Rect2(btn.end.x - 54.0, btn.get_center().y - 10.0, 38.0, 20.0)
	Sketch.rrect(ci, track, 10.0, LILAC_PALE if on else DRAWER, Sketch.INK, Access.line_w(1.6), 7.0, false)
	var c := Vector2(track.end.x - 10.0 if on else track.position.x + 10.0, track.get_center().y)
	Sketch.circle(ci, c, 8.0, Sketch.GOLD if on else Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(1.8))


## Le trou de serrure d'un tiroir fermé à clé, centré en `c`.
static func draw_keyhole(ci: CanvasItem, c: Vector2) -> void:
	Sketch.circle(ci, c, 11.0, DRAWER, Sketch.INK, Access.line_w(1.6))
	ci.draw_circle(c + Vector2(0.0, -2.0), 3.4, Sketch.INK)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.6, -1.0), c + Vector2(1.6, -1.0), c + Vector2(3.0, 6.0), c + Vector2(-3.0, 6.0)]), Sketch.INK)


## Contour d'un intercalaire : coins ronds en haut seulement, du bas gauche au bas droit (le bas reste ouvert).
static func tab_pts(r: Rect2, rad: float, bottom: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.append(Vector2(r.position.x, bottom))
	for i in 5:
		var a := PI + PI * 0.5 * i / 4.0
		out.append(Vector2(r.position.x + rad, r.position.y + rad) + Vector2(cos(a), sin(a)) * rad)
	for i in 5:
		var a := PI * 1.5 + PI * 0.5 * i / 4.0
		out.append(Vector2(r.end.x - rad, r.position.y + rad) + Vector2(cos(a), sin(a)) * rad)
	out.append(Vector2(r.end.x, bottom))
	return out


## Fond d'un des deux onglets du haut (Immeuble, Améliorations) : un cavalier de dossier suspendu, coins ronds en
## haut, posé sur la tringle. `open` : étiquette crème, cerne d'encre, barre lilas de la sélection ; fermé : métal
## terne, posé 4 px plus bas. `alert` : pastille brique dans le coin.
class TabBox extends StyleBox:
	var fill: Color = Color.WHITE
	var open: bool = false
	var alert: bool = false

	func _init(col: Color = Color.WHITE, is_open: bool = false, with_alert: bool = false) -> void:
		fill = col
		open = is_open
		alert = with_alert
		set_content_margin_all(4.0)
		content_margin_top = 4.0 if is_open else 8.0

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		var drop := 0.0 if open else 4.0
		var w := Access.line_w(2.0 if open else 1.6)
		var r := Rect2(rect.position + Vector2(w * 0.5, drop + w * 0.5), rect.size - Vector2(w, drop + w * 0.5))
		Sketch.paint(to_canvas_item, Ui.tab_pts(r, 8.0, r.end.y), fill, Sketch.INK, w, false, false)
		if open:
			# la barre lilas : ACCENT = sélection
			RenderingServer.canvas_item_add_line(to_canvas_item, Vector2(r.position.x + 9.0, r.position.y + 4.5), Vector2(r.end.x - 9.0, r.position.y + 4.5), Sketch.ACCENT, 3.0, true)
		if alert:
			var c := Vector2(r.end.x - 10.0, r.position.y + 9.0)
			Sketch.paint(to_canvas_item, Sketch.ellipse_pts(c, 4.5, 4.5, 12), Sketch.STAMP, Sketch.INK, 1.2, true, false)


## Fond d'un onglet du bas : un porte-étiquette (cadre ocre, étiquette crème dedans), comme ceux des tiroirs.
## `open` : l'écran de cet onglet est ouvert (étiquette lilas pâle, gros cerne, barre lilas). `alert` : pastille brique.
class HolderBox extends StyleBox:
	var label: Color = Color.WHITE
	var open: bool = false
	var alert: bool = false

	func _init(col: Color = Color.WHITE, is_open: bool = false, with_alert: bool = false) -> void:
		label = col
		open = is_open
		alert = with_alert
		set_content_margin_all(6.0)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		var w := Access.line_w(2.6 if open else 2.0)
		var r := rect.grow(-w * 0.5)
		Sketch.paint(to_canvas_item, Sketch.rrect_pts(r, 8.0, 3), Sketch.GOLD, Sketch.INK, w, true, not open)
		var inner := r.grow(-4.5)
		Sketch.paint(to_canvas_item, Sketch.rrect_pts(inner, 4.0, 2), label, Sketch.INK, Access.line_w(1.2), true, false)
		if open:
			RenderingServer.canvas_item_add_line(to_canvas_item, Vector2(inner.position.x + 6.0, inner.end.y - 4.0), Vector2(inner.end.x - 6.0, inner.end.y - 4.0), Sketch.ACCENT, 2.5, true)
		if alert:
			var c := Vector2(r.end.x - 3.0, r.position.y + 3.0)
			Sketch.paint(to_canvas_item, Sketch.ellipse_pts(c, 4.5, 4.5, 12), Sketch.STAMP, Sketch.INK, 1.2, true, false)


## Fond d'une case de la réglette « ×1 ×10 ×100 Max » : rien au repos (la réglette crème est dessinée dessous, d'un
## seul tenant) ; la case choisie est un pavé lilas pâle cerné.
class CellBox extends StyleBox:
	var fill: Color = Color.WHITE
	var on: bool = false

	func _init(col: Color = Color.WHITE, chosen: bool = false) -> void:
		fill = col
		on = chosen
		set_content_margin_all(4.0)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if fill.a <= 0.0:
			return
		var w := Access.line_w(1.6) if on else 0.0
		Sketch.paint(to_canvas_item, Sketch.rrect_pts(rect.grow(-3.0), 6.0, 2), fill, Sketch.INK if on else Sketch.CLEAR, w, true, false)


## Cadre d'une infobulle : une étiquette crème de tiroir, avec un fin liseré bleu à l'intérieur (même taille que la
## « fiche compacte » validée).
class TipBox extends StyleBox:
	func _init() -> void:
		content_margin_left = 12.0
		content_margin_right = 15.0
		content_margin_top = 6.0
		content_margin_bottom = 9.0

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		var w := Access.line_w(2.0)
		var r := rect.grow(-w * 0.5)
		Sketch.paint(to_canvas_item, Sketch.rrect_pts(r, 8.0, 4), Access.paper(Sketch.CREAM), Sketch.INK, w, true, true)
		var inner := Rect2(r.position + Vector2(3.5, 3.5), r.size - Vector2(10.0, 10.0))   # l'ombre douce occupe le bas et la droite
		Sketch.paint(to_canvas_item, Sketch.rrect_pts(inner, 5.0, 2), Sketch.CLEAR, Ui.DRAWER_DULL, 1.4, true, false)


## Texte d'infobulle coupé en lignes d'au plus `width` px (à la taille de TooltipLabel) : une longue légende tient en
## quelques lignes près du curseur au lieu d'une bande sur toute la largeur de l'écran.
static func wrap_tip(text: String, width: float = TIP_WIDTH) -> String:
	if text.is_empty():
		return text
	return "\n".join(Typewriter.wrap(body, text, TIP_FONT_SIZE, width))


# --- Bulles à bonus (étages, améliorations, compétences) -----------------------------------------------------------
# 11 déc. 2026 : « pour les hover, sois plus concis sur les bonus, qu'on puisse le lire en un seul coup d'œil, et mets
# le bonus écrit en rouge sur le hover ». La bulle dit d'abord le bonus, une ligne courte par effet, au rouge des
# tampons (Access.stamp_col).
# 12 déc. 2026 : « les descriptions sur les améliorations, en ouvert [en rouge] c'est suffisant ; ou alors mets une
# petite phrase drôle ». Plus de longue description dans la bulle : sous le bonus, au plus une petite phrase du bureau,
# sur une seule ligne, à l'encre douce (Access.soft_col). Elle vient du champ `quip` des données (FloorsData,
# EquipmentData, SkillsData) ; un achat sans phrase n'a que son bonus. Les descriptions (`desc`) restent dans les
# données : la fiche du bas des compétences les écrit. Les Améliorations (12 déc., suite) : la petite phrase est écrite
# sur la rangée, sous le nom, à la place de la description (UpgradeRow.quip_lines) ; leur bulle ne dit que le bonus.

## Réglage : la petite phrase sous le bonus (et sur les rangées des Améliorations). Faux : la bulle ne dit que le bonus,
## la rangée que le nom.
static var tip_quip: bool = true

## Écart entre le bonus et la petite phrase (px), en plus de l'interligne.
const TIP_GAP := 5.0


## La petite phrase d'un achat (une fiche de FloorsData, EquipmentData ou SkillsData) : son champ `quip`, ou "" s'il
## n'en a pas, ou si le réglage `tip_quip` est éteint.
static func quip_of(d: Dictionary) -> String:
	return String(d.get("quip", "")) if tip_quip else ""


## Texte brut d'une bulle à bonus : les lignes du bonus, puis la petite phrase. C'est ce que renvoie `_get_tooltip` (le
## lecteur d'écran le lit, Godot le compare d'un survol à l'autre) ; le dessin est fait par TipCard.
static func tip_text(bonus: PackedStringArray, quip: String) -> String:
	var parts := PackedStringArray(bonus)
	if quip != "":
		parts.append(quip)
	return "\n".join(parts)


## Contenu d'une bulle à bonus, à renvoyer depuis `_make_custom_tooltip` : Godot le pose dans le cadre TooltipPanel,
## qui garde la fiche crème. Le bonus en rouge (une ligne par effet, coupée seulement si elle ne tient pas), un petit
## écart, puis la petite phrase à l'encre douce (une ligne : text_fit_test vérifie qu'elle tient dans TIP_WIDTH px). Les
## jetons de monnaie ({ee}…) sont dessinés.
class TipCard extends Control:
	var bonus_lines := PackedStringArray()
	var quip_lines := PackedStringArray()
	var bonus_col: Color = Access.stamp_col
	var quip_col: Color = Access.soft_col
	var font_size: int = Ui.TIP_FONT_SIZE
	var line_h: float = 0.0

	func _init(bonus: PackedStringArray = PackedStringArray(), quip: String = "") -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for b: String in bonus:
			bonus_lines.append_array(CurrencyIcons.wrap_lines(b, font_size, Ui.TIP_WIDTH))
		if quip != "":
			quip_lines = CurrencyIcons.wrap_lines(quip, font_size, Ui.TIP_WIDTH)
		line_h = Ui.body.get_height(font_size) + 3.0   # l'interligne d'une bulle ordinaire (TooltipLabel)
		var w := 0.0
		for s: String in bonus_lines + quip_lines:
			w = maxf(w, CurrencyIcons.width(s, font_size))
		var h := line_h * (bonus_lines.size() + quip_lines.size()) - 3.0
		if not bonus_lines.is_empty() and not quip_lines.is_empty():
			h += Ui.TIP_GAP
		custom_minimum_size = Vector2(ceilf(minf(w, Ui.TIP_WIDTH)), ceilf(maxf(h, 0.0)))

	func _draw() -> void:
		var y := Ui.body.get_ascent(font_size)
		for s: String in bonus_lines:
			CurrencyIcons.text(self, s, Vector2(0.0, y), font_size, bonus_col)
			y += line_h
		if not bonus_lines.is_empty():
			y += Ui.TIP_GAP
		for s: String in quip_lines:
			CurrencyIcons.text(self, s, Vector2(0.0, y), font_size, quip_col)
			y += line_h
