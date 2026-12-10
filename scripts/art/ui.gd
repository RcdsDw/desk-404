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


## Texte d'infobulle coupé en lignes d'au plus `width` px (à la taille de TooltipLabel) : une longue légende tient en
## quelques lignes près du curseur au lieu d'une bande sur toute la largeur de l'écran.
static func wrap_tip(text: String, width: float = TIP_WIDTH) -> String:
	if text.is_empty():
		return text
	return "\n".join(Typewriter.wrap(body, text, TIP_FONT_SIZE, width))
