class_name PapierRows
extends RefCounted
## Les rangées du registre agrafé (la colonne du jeu) : étages (FloorRow) et améliorations (UpgradeRow). Une écriture du
## registre, un filet dessous ; « Niv. » et la production en colonnes alignées d'une rangée à l'autre ; bon de caisse
## ocre à perforation. Zone de clic : FloorRow.BTN, UpgradeRow.BTN ; zones d'icône (production et coût) : `_hits`.
## Les états se lisent sans tampon (11 déc. 2026) : un étage verrouillé le dit en toutes lettres, un étage ou une
## amélioration trop chers ont un bouton de papier terne écrit à l'encre délavée. Un seul tampon : CLASSÉ, à la place du
## bouton d'une amélioration au maximum, au rouge des tampons (Access.stamp_col).
## Les paliers (11 déc.) : rien n'est écrit sur la ligne (le prochain palier est dans la bulle de l'étage) ; le coup de
## tampon de FloorTier s'abat sur le nom quand on en franchit un. La place à droite du nom court (TIER_NOTE) reste vide.
## Tout reste dans le rect de la rangée (la rangée d'étage est cuite en texture en rendu logiciel).

const NAME_X := 16.0
const NAME_W := 196.0       # même largeur qu'aujourd'hui (dev/text_fit_test : 2 lignes au plus)
const PROD_X := 88.0        # colonne de la production, après « Niv. 888 »
## L'ancienne place de l'annotation du prochain palier (retirée le 11 déc. : elle est dans la bulle de l'étage) : à droite
## du nom court, finie à x 210. Laissée vide (dev/text_fit_test vérifie que le nom court n'y déborde pas).
const TIER_NOTE := Rect2(118.0, 6.0, 92.0, 28.0)
const SKULL_X := 262.0      # premier stagiaire (à gauche : la place vide de l'ancienne annotation)
const TIER_BLOW := Vector2(112.0, 58.0)         # coup de tampon d'un palier franchi, sur le nom (comme FloorTier)
const MAX_FS := 20          # le tampon CLASSÉ d'une amélioration au maximum, centré sur la place du bouton
const MAX_ANGLE := -0.1


## Texte du niveau d'une amélioration, au-dessus du bouton, aligné à droite.
static func up_level_text(lvl: int, max_lvl: int) -> String:
	return "%d / %d" % [lvl, max_lvl]


## Zone de texte du bouton d'achat (le reste : la perforation du bon).
static func text_box(btn: Rect2) -> Rect2:
	return Rect2(btn.position.x + 14.0, btn.position.y, btn.size.x - 20.0, btn.size.y)


# --- Étages ------------------------------------------------------------------------------------------------------------

static func paint_floor(row: FloorRow, ci: CanvasItem) -> void:
	var i := row.index
	var data: Dictionary = FloorsData.FLOORS[i]
	var ink := Access.ink_col
	var soft := Access.soft_col
	var sz := FloorRow.ROW_SIZE
	# l'écriture du registre : un filet dessous
	ci.draw_line(Vector2(0.0, sz.y - 1.5), Vector2(sz.x, sz.y - 1.5), Color(Sketch.INK, 0.32), 1.2, true)
	if not Game.is_unlocked(i):
		var prev: Dictionary = FloorsData.FLOORS[i - 1]
		Sketch.title(ci, "Étage verrouillé", Vector2(NAME_X, 44.0), 19, soft)
		Sketch.text(ci, "Requiert : %s niv. 1" % prev["short"], Vector2(NAME_X, 72.0), 17, soft)
		return

	var lvl := Game.levels[i]
	var count := Game.buy_count(i)
	var cost := Game.floor_cost(i, count)
	var afford := Game.ee.gte(cost)
	Sketch.text(ci, data["short"], Vector2(NAME_X, 26.0), 15, soft)
	ci.draw_multiline_string(Ui.title, Vector2(NAME_X, 48.0), data["name"], HORIZONTAL_ALIGNMENT_LEFT, NAME_W, 16, 2, ink)
	var prod := Game.floor_prod(i).mul_f(Game.extra_mult())
	# deux colonnes, comme dans un registre : le niveau (encre délavée), la production (encre : c'est elle qu'on lit)
	Sketch.text(ci, "Niv. %d" % lvl, Vector2(NAME_X, 94.0), 17, soft)
	CurrencyIcons.text(ci, "{ee} %s/s" % prod.format(), Vector2(PROD_X, 94.0), 17, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, row._hits)

	# stagiaires squelettes et leur vague à l'achat (FloorRow)
	var t := (1.0 - row._bounce) * FloorRow.WAVE_T if row._bounce > 0.001 else FloorRow.WAVE_T
	for k in mini(lvl, 5):
		var u := clampf((t - k * FloorRow.WAVE_STEP) / FloorRow.WAVE_HOP, 0.0, 1.0)
		InternArt.draw_mini(ci, Vector2(SKULL_X + k * 20.0, 26.0 - 8.0 * sin(PI * u) * (1.0 - 0.45 * u)), k)

	# aucun tampon d'état : le palier est dit par son coup de tampon quand on le franchit (FloorTier sur main ; PapierFx
	# sinon)
	buy_button(ci, FloorRow.BTN, afford, row._hover_t if afford else 0.0, 50.0 + i)
	var label := ("Acheter ×%d" % count) if Game.buy_amount > 0 else ("Max ×%d" % count)
	buy_text(ci, FloorRow.BTN, label, "{ee} %s" % cost.format(), afford, 17, 17, 22.0, 43.0, row._hits)


# --- Bouton d'achat ----------------------------------------------------------------------------------------------------

## Le bouton d'achat dans `btn` : bon de caisse à perforation. Ocre et cerné gras quand on peut payer (il s'éclaircit au
## survol `hover`), papier terne et cerne fin sinon.
static func buy_button(ci: CanvasItem, btn: Rect2, afford: bool, hover: float, sd: float) -> void:
	var fill := Papier.buy_fill(afford, hover)
	var w := Access.line_w(2.6 if afford else 1.4)
	Sketch.rrect(ci, btn, 6.0, fill, Sketch.INK, w, sd, afford)
	var x := btn.position.x + 10.0
	var y := btn.position.y + 6.0
	while y < btn.end.y - 4.0:
		ci.draw_circle(Vector2(x, y), 1.1, Color(Sketch.INK, 0.5))
		y += 5.0


## Encre du libellé et du prix du bouton d'achat : encre foncée sur l'ocre ; trop cher, encre délavée sur le papier terne
## (ni brique ni tampon : ce n'est pas une faute).
static func btn_text_ink(afford: bool) -> Color:
	return Papier.btn_ink() if afford else Access.soft_col


## Les deux lignes du bouton : « Acheter ×N » puis le prix, à l'encre de `btn_text_ink` (plus pâle quand c'est trop
## cher). Le prix ajoute sa zone d'icône à `hits`.
static func buy_text(ci: CanvasItem, btn: Rect2, label: String, price: String, afford: bool, fs_label: int, fs_price: int, base_label: float, base_price: float, hits: Array) -> void:
	var box := text_box(btn)
	var cx := box.get_center().x
	var mw := box.size.x - 6.0
	var col := btn_text_ink(afford)
	Sketch.text_fit(ci, label, cx, btn.position.y + base_label, fs_label, mw, col)
	CurrencyIcons.text_fit(ci, price, cx, btn.position.y + base_price, fs_price, mw, col, null, hits)


# --- Améliorations -----------------------------------------------------------------------------------------------------

static func paint_upgrade(row: UpgradeRow) -> void:
	var data: Dictionary = EquipmentData.by_id(row.id)
	var ink := Access.ink_col
	var soft := Access.soft_col
	var lvl := Game.equip_level(row.id)
	var max_lvl := int(data["max_level"])
	var maxed := lvl >= max_lvl
	var sz := UpgradeRow.ROW_SIZE
	var btn := UpgradeRow.BTN
	row.draw_line(Vector2(0.0, sz.y - 1.5), Vector2(sz.x, sz.y - 1.5), Color(Sketch.INK, 0.32), 1.2, true)
	# le nom, puis la petite phrase sur une ligne à l'encre douce (12 déc. 2026 : plus de longue description ; rien sous le
	# nom si l'amélioration n'a pas de phrase ou si Ui.tip_quip est éteint) ; dev/text_fit_test
	var y := 26.0
	for ln: String in row._name_lines:
		row.draw_string(Ui.title, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, UpgradeRow.NAME_FS, ink)
		y += UpgradeRow.LINE
	y += 2.0
	for ln: String in row.quip_lines():
		row.draw_string(Ui.body, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, UpgradeRow.QUIP_FS, soft)
		y += UpgradeRow.LINE

	# le niveau, au-dessus du bouton : « 2 / 8 » écrit, et les bâtons du registre, dès le niveau 0
	Sketch.text(row, up_level_text(lvl, max_lvl), Vector2(btn.end.x - 70.0, 22.0), 15, soft, HORIZONTAL_ALIGNMENT_RIGHT, 70.0)
	_tallies(row, Vector2(btn.position.x + 4.0, 9.0), lvl, max_lvl)
	if maxed:
		# plus de bouton : CLASSÉ, en grand, à sa place (pendant qu'il s'abat, c'est le coup de PapierFx qui le montre)
		if not PapierFx.landing_on(row):
			Sketch.stamp(row, Papier.word("max"), btn.get_center(), MAX_FS, Access.stamp_col, MAX_ANGLE)
		return
	var can := Game.can_buy_equip(row.id)
	buy_button(row, btn, can, row._hover_t if can else 0.0, 90.0 + float(row.id.hash() % 20))
	buy_text(row, btn, "Acheter", "{ee} %s" % Game.equip_cost(row.id).format(), can, 15, 18, 22.0, 46.0, row._hits)


## Les bâtons du registre : un par niveau possible, à l'encre s'il est acquis, à peine marqué sinon ; le cinquième
## barre les quatre premiers.
static func _tallies(ci: CanvasItem, at: Vector2, lvl: int, max_lvl: int) -> void:
	var x := at.x
	for k in max_lvl:
		var got := k < lvl
		if k % 5 == 4:
			var x0 := x - 4.0 * 7.0 - 2.0
			ci.draw_line(Vector2(x0, at.y + 12.0), Vector2(x - 3.0, at.y + 2.0), Color(Sketch.INK, 0.9 if got else 0.25), 1.8 if got else 1.1, true)
			x += 6.0
			continue
		ci.draw_line(Vector2(x, at.y), Vector2(x + 1.0, at.y + 14.0), Color(Sketch.INK, 0.9 if got else 0.25), 2.0 if got else 1.1, true)
		x += 7.0
