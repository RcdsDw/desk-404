class_name PapierColumn
extends Control
## Montage de la colonne « papier et tampons » (Ui.papier) dans la scène principale : le fond (feuille du registre,
## chemise kraft ou formulaire), la place des onglets du bas, les coups de tampon des rangées et la teinte de nuit.
## Créé par main.gd (`_build_building`) avant les boutons de la colonne, donc dessous. Les onglets du haut et du bas, le
## lot d'achat et les pastilles d'alerte passent par les fonctions du prototype « Tiroirs » de main.gd (« Guichet » en
## premier, l'onglet de l'écran ouvert marqué) : seul leur habillage change (Papier.tab_style, Papier.style_amount).
##
## La nuit : la colonne prend la teinte de la pièce (Papier.tint, selon Background.night_k), posée en `modulate` sur
## tout ce qui la compose : son fond, les onglets, le lot d'achat, les deux listes, le bouton Menu.
## Les paliers (main, 11 déc.) : l'annotation de chaque ligne d'étage (FloorTier) écrit et tamponne à l'encre des
## tampons de la colonne (Papier.tier_note_mod) ; PapierFx ne double pas son coup de tampon.

var main: Node
var back: DrawLayer
var _targets: Array = []
var _tint: Color = Color.WHITE
var _acc: float = 0.0


## Pose la colonne dans `m` (la scène principale) et renvoie son fond, que main.gd redessine au changement d'onglet.
static func attach(m: Node) -> DrawLayer:
	var col := PapierColumn.new()
	col.main = m
	m.add_child(col)
	return col.back


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280.0, 720.0)
	back = DrawLayer.new(func(ci: CanvasItem) -> void:
		Papier.paint_back(ci, String(main.get("_tab")) if main != null else "Immeuble"))
	back.size = size
	add_child(back)


func _ready() -> void:
	_adopt.call_deferred()   # après la construction de la scène : onglets du bas, rangées et listes existent


## Place les onglets du bas, pose les coups de tampon sur les rangées, liste ce que la nuit teinte.
func _adopt() -> void:
	if main == null:
		return
	var nav: Dictionary = main.get("_nav")
	var rects := Papier.nav_rects()
	for k: String in nav:
		var b: Button = nav[k]
		if rects.has(k):
			var r: Rect2 = rects[k]
			b.position = r.position
			b.size = r.size
		b.add_theme_font_size_override("font_size", Papier.nav_font())
	if nav.has("Guichet"):
		(nav["Guichet"] as Button).tooltip_text = Ui.wrap_tip(Papier.GUICHET_TIP)
	for r: FloorRow in main.get("_rows"):
		r.add_child(PapierFx.new(r, true))
		var tier := Papier.floor_tier_of(r)   # l'annotation du palier (main) : à l'encre des tampons de la colonne
		if tier != null:
			tier.self_modulate = Papier.tier_note_mod()
	for r: UpgradeRow in main.get("_upgrade_rows"):
		r.add_child(PapierFx.new(r, false))
	_targets = [self, main.get("_floor_scroll"), main.get("_upgrade_scroll"), main.get("_menu_button")]
	_targets.append_array((main.get("_tab_buttons") as Dictionary).values())
	_targets.append_array(main.get("_amount_buttons"))
	_targets.append_array(nav.values())
	_apply(Papier.tint())


func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.1:
		return
	_acc = 0.0
	var t := Papier.tint()
	if not t.is_equal_approx(_tint):
		_apply(t)


func _apply(t: Color) -> void:
	_tint = t
	for n: Variant in _targets:
		if is_instance_valid(n) and n is CanvasItem:
			(n as CanvasItem).modulate = t
