class_name PapierRows
extends RefCounted
## Les rangées de la colonne « papier et tampons » (Ui.papier) : étages (FloorRow) et améliorations (UpgradeRow).
## Mêmes tailles, même zone de clic (FloorRow.BTN, UpgradeRow.BTN), mêmes textes et mêmes zones d'icône (production et
## coût : `_hits`) que les rangées d'aujourd'hui ; seuls le papier et la façon de dire les états changent.
##  (a) registre agrafé : une écriture du registre, un filet dessous ; « Niv. » et la production en colonnes alignées
##      d'une rangée à l'autre ; bon de caisse ocre à perforation ; tampons posés librement sur la ligne ;
##  (b) fiche bristol : une fiche par étage, à peine de travers, filet lilas d'en-tête et lignes bleu pâle, étiquette ocre
##      à œillet ;
##  (c) formulaire : une rubrique encadrée, le niveau dans sa case, un cadre de visa où tombent les tampons d'un étage pas
##      encore ouvert (nouveau, fermé), la case ocre d'achat.
## Les paliers (main, 11 déc.) : l'annotation du prochain (FloorTier, à l'encre violette, à la main) garde sa place à
## droite du nom court (TIER_NOTE) ; son coup de tampon s'abat sur le nom quand on le franchit.
## Tout reste dans le rect de la rangée (la rangée d'étage est cuite en texture en rendu logiciel).

const NAME_X := 16.0
const NAME_W := 196.0       # même largeur qu'aujourd'hui (dev/text_fit_test : 2 lignes au plus)
const PROD_X := 88.0        # (a, b) colonne de la production, après « Niv. 888 »
const PROD_X_C := 104.0     # (c) après la case du niveau
const LVL_BOX := Rect2(52.0, 80.0, 44.0, 22.0)   # (c) la case du niveau
## La place de l'annotation du prochain palier (« ×1,3 au niv. 20 », FloorTier, enfant de la ligne sur main depuis le
## 11 déc.) : à droite du nom court, finie à x 210. Rien d'autre n'y est dessiné (dev/text_fit_test).
const TIER_NOTE := Rect2(118.0, 6.0, 92.0, 28.0)
const NEW_AT := Vector2(298.0, 22.0)            # (a, b) tampon NOUVEAU d'un étage
const LOCK_AT := Vector2(290.0, 30.0)           # (a, b) tampon d'un étage verrouillé
const SKULL_X := 262.0      # premier stagiaire (à gauche : l'annotation du palier)
const VISA := Rect2(262.0, 6.0, 96.0, 25.0)     # (c) cadre de visa d'un étage pas encore ouvert (NOUVEAU, FERMÉ)
const TIER_BLOW := Vector2(112.0, 58.0)         # coup de tampon d'un palier franchi, sur le nom (comme FloorTier)
const UP_NEW_LEFT := 209.0  # tampon NOUVEAU d'une amélioration : au-dessus du bouton, calé à gauche (à droite : le niveau)
const UP_NEW_Y := 13.0
const STAMP_FS := 14        # tampons d'état d'une rangée (jamais sous 14 px)


## Centre du tampon NOUVEAU d'une amélioration.
static func up_new_center(variant: String) -> Vector2:
	var w := Papier.stamp_rect(Papier.word("new", variant), Vector2.ZERO, STAMP_FS).size.x
	return Vector2(UP_NEW_LEFT + w * 0.5, UP_NEW_Y)


## Texte du niveau d'une amélioration, au-dessus du bouton, aligné à droite.
static func up_level_text(variant: String, lvl: int, max_lvl: int) -> String:
	return ("Niv. %d / %d" if variant == "b" else "%d / %d") % [lvl, max_lvl]


## Zone de texte du bouton d'achat (le reste : perforation du bon, œillet de l'étiquette).
static func text_box(variant: String, btn: Rect2) -> Rect2:
	match variant:
		"a":
			return Rect2(btn.position.x + 14.0, btn.position.y, btn.size.x - 20.0, btn.size.y)
		"b":
			return Rect2(btn.position.x + 22.0, btn.position.y, btn.size.x - 28.0, btn.size.y)
	return Rect2(btn.position.x + 8.0, btn.position.y, btn.size.x - 16.0, btn.size.y)


# --- Étages ------------------------------------------------------------------------------------------------------------

static func paint_floor(row: FloorRow, ci: CanvasItem) -> void:
	var vv := Papier.v()
	var i := row.index
	var data: Dictionary = FloorsData.FLOORS[i]
	var ink := Access.ink_col
	var soft := Access.soft_col
	var unlocked := Game.is_unlocked(i)
	_floor_paper(ci, vv, i, unlocked)
	if not unlocked:
		var prev: Dictionary = FloorsData.FLOORS[i - 1]
		var y0 := 52.0 if vv == "c" else 44.0
		Sketch.title(ci, "Étage verrouillé", Vector2(NAME_X, y0), 19, soft)
		Sketch.text(ci, "Requiert : %s niv. 1" % prev["short"], Vector2(NAME_X, y0 + 28.0), 17, soft)
		_floor_state(ci, vv, "locked")
		return

	var lvl := Game.levels[i]
	var count := Game.buy_count(i)
	var cost := Game.floor_cost(i, count)
	var afford := Game.ee.gte(cost)
	if vv == "c" and lvl == 0:
		Papier.dashed_rect(ci.get_canvas_item(), VISA, Color(Sketch.INK, 0.55), 1.1)   # le visa attend son tampon
	Sketch.text(ci, data["short"], Vector2(NAME_X, 24.0 if vv == "c" else 26.0), 15, soft)
	ci.draw_multiline_string(Ui.title, Vector2(NAME_X, 52.0 if vv == "c" else 48.0), data["name"], HORIZONTAL_ALIGNMENT_LEFT, NAME_W, 16, 2, ink)
	var prod := Game.floor_prod(i).mul_f(Game.extra_mult())
	if vv == "c":
		# le champ du niveau : son intitulé imprimé, le nombre dans sa case
		Sketch.title(ci, "Niv.", Vector2(NAME_X, 96.0), 14, soft)
		ci.draw_rect(LVL_BOX, Color(Sketch.INK, 0.8), false, Access.line_w(1.2))
		Sketch.text_fit(ci, str(lvl), LVL_BOX.get_center().x, 97.0, 17, LVL_BOX.size.x - 6.0, ink)
		CurrencyIcons.text(ci, "{ee} %s/s" % prod.format(), Vector2(PROD_X_C, 96.0), 17, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, row._hits)
	else:
		# deux colonnes, comme dans un registre : le niveau (encre délavée), la production (encre : c'est elle qu'on lit)
		Sketch.text(ci, "Niv. %d" % lvl, Vector2(NAME_X, 94.0), 17, soft)
		CurrencyIcons.text(ci, "{ee} %s/s" % prod.format(), Vector2(PROD_X, 94.0), 17, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, row._hits)

	# stagiaires squelettes et leur vague à l'achat : comme aujourd'hui (FloorRow)
	var t := (1.0 - row._bounce) * FloorRow.WAVE_T if row._bounce > 0.001 else FloorRow.WAVE_T
	var sy := 22.0 if vv == "c" else 24.0
	for k in mini(lvl, 5):
		var u := clampf((t - k * FloorRow.WAVE_STEP) / FloorRow.WAVE_HOP, 0.0, 1.0)
		InternArt.draw_mini(ci, Vector2(SKULL_X + k * 20.0, sy + 2.0 - 8.0 * sin(PI * u) * (1.0 - 0.45 * u)), k)

	# état : NOUVEAU tant que l'étage n'a aucun niveau. Le palier, lui, est dit par l'annotation du prochain et par son
	# coup de tampon quand on le franchit (FloorTier sur main ; PapierFx sinon).
	if lvl == 0:
		_floor_state(ci, vv, "new")

	buy_button(ci, vv, FloorRow.BTN, afford, row._hover_t if afford else 0.0, 50.0 + i)
	var label := ("Acheter ×%d" % count) if Game.buy_amount > 0 else ("Max ×%d" % count)
	buy_text(ci, vv, FloorRow.BTN, label, "{ee} %s" % cost.format(), afford, 17, 17, 22.0, 43.0, row._hits)


## Le papier d'une rangée d'étage : filet du registre (a), fiche (b), rubrique du formulaire (c).
static func _floor_paper(ci: CanvasItem, vv: String, i: int, unlocked: bool) -> void:
	var sz := FloorRow.ROW_SIZE
	match vv:
		"a":
			ci.draw_line(Vector2(0.0, sz.y - 1.5), Vector2(sz.x, sz.y - 1.5), Color(Sketch.INK, 0.32), 1.2, true)
		"b":
			var fill := Papier.paper() if unlocked else Access.paper(Sketch.PAPER)   # verrouillé : une fiche grise
			_card(ci, Rect2(4.0, 3.0, sz.x - 8.0, sz.y - 8.0), 40.0 + i, fill, i)
			if unlocked:
				# la fiche bristol : son filet lilas d'en-tête, ses lignes bleu pâle sous le texte
				ci.draw_line(Vector2(10.0, 32.5), Vector2(sz.x - 10.0, 32.5), Color(Sketch.ACCENT, 0.55), 1.4, true)
				for y in [51.5, 71.5, 97.5]:
					ci.draw_line(Vector2(10.0, y), Vector2(206.0, y), Color(Sketch.DUST_BLUE, 0.24), 1.0, true)
		_:
			var r := Rect2(3.0, 3.0, sz.x - 6.0, sz.y - 6.0)
			Sketch.rrect(ci, r, 2.0, Papier.paper(), Sketch.INK, Access.line_w(1.4), 40.0 + i, false)
			ci.draw_line(Vector2(r.position.x, 33.5), Vector2(r.end.x, 33.5), Color(Sketch.INK, 0.5), 1.0, true)
			if not unlocked:
				Papier.dashed_rect(ci.get_canvas_item(), VISA, Color(Sketch.INK, 0.55), 1.1)   # le visa du tampon FERMÉ
				_hatch(ci, FloorRow.BTN)   # la case d'achat est barrée : rien à remplir


## Tampon d'état d'un étage : `state` = "locked" ou "new" ; dans le cadre de visa en « c ».
static func _floor_state(ci: CanvasItem, vv: String, state: String) -> void:
	var col := Papier.stamp_ink()
	if vv == "c":
		Sketch.stamp(ci, Papier.word(state, vv), VISA.get_center() + Vector2(0.0, 0.5), STAMP_FS, col, -0.05)
		return
	if state == "locked":
		if vv == "a":
			Sketch.stamp(ci, Papier.word("locked", vv), LOCK_AT, 16, col, -0.08)
		else:
			Sketch.stamp(ci, Papier.word("locked", vv), LOCK_AT + Vector2(2.0, 0.0), 18, col, -0.14)
	else:
		Sketch.stamp(ci, Papier.word("new", vv), NEW_AT, 15, col, -0.08 if vv == "a" else 0.1)


## Fiche bristol (b) dans `r`, à peine de travers (l'angle dépend du rang `k`) ; le texte, lui, reste droit.
static func _card(ci: CanvasItem, r: Rect2, sd: float, fill: Color, k: int) -> void:
	var ang := 0.006 if posmod(k, 2) == 0 else -0.005
	ci.draw_set_transform(r.get_center(), ang, Vector2.ONE)
	Sketch.rrect(ci, Rect2(-r.size * 0.5, r.size), 6.0, fill, Sketch.INK, Access.line_w(1.8), sd, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Hachures fines à 45° dans `r` (c : case barrée).
static func _hatch(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Color(Sketch.INK, 0.5), false, 1.0)
	var col := Color(Sketch.INK, 0.16)
	var h := r.size.y
	var x := r.position.x - h
	while x < r.end.x:
		var x0 := x
		var y0 := r.end.y
		var x1 := x + h
		var y1 := r.position.y
		if x0 < r.position.x:
			y0 -= r.position.x - x0
			x0 = r.position.x
		if x1 > r.end.x:
			y1 += x1 - r.end.x
			x1 = r.end.x
		if x1 > x0:
			ci.draw_line(Vector2(x0, y0), Vector2(x1, y1), col, 1.0, true)
		x += 9.0


# --- Bouton d'achat ----------------------------------------------------------------------------------------------------

## Le bouton d'achat dans `btn` : bon de caisse à perforation (a), étiquette à œillet (b), case de formulaire à double
## filet (c). Ocre et cerné gras quand on peut payer (il s'éclaircit au survol `hover`), papier terne et cerne fin sinon.
static func buy_button(ci: CanvasItem, vv: String, btn: Rect2, afford: bool, hover: float, sd: float) -> void:
	var fill := Papier.buy_fill(afford, hover)
	var w := Access.line_w(2.6 if afford else 1.4)
	match vv:
		"a":
			Sketch.rrect(ci, btn, 6.0, fill, Sketch.INK, w, sd, afford)
			var x := btn.position.x + 10.0
			var y := btn.position.y + 6.0
			while y < btn.end.y - 4.0:
				ci.draw_circle(Vector2(x, y), 1.1, Color(Sketch.INK, 0.5))
				y += 5.0
		"b":
			Sketch.shape(ci, tag_pts(btn), fill, Sketch.INK, w, sd, 1.2, true, afford)
			Sketch.circle(ci, Vector2(btn.position.x + 12.0, btn.get_center().y), 4.2, Papier.paper(), Sketch.INK, 1.3)
		_:
			Sketch.rrect(ci, btn, 2.0, fill, Sketch.INK, Access.line_w(1.2), sd, false)
			ci.draw_rect(btn.grow(-3.5), Sketch.INK, false, w * 0.8)


## Contour de l'étiquette à œillet (b) : pointe à gauche, coins coupés.
static func tag_pts(r: Rect2) -> PackedVector2Array:
	var c := r.get_center().y
	return PackedVector2Array([
		Vector2(r.position.x, c - 9.0), Vector2(r.position.x + 16.0, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y), Vector2(r.position.x + 16.0, r.end.y), Vector2(r.position.x, c + 9.0)])


## Les deux lignes du bouton : « Acheter ×N » (ou, trop cher, le petit tampon brun de la variante) puis le prix, en
## encre (abordable) ou en brique sombre. Le prix ajoute sa zone d'icône à `hits`.
static func buy_text(ci: CanvasItem, vv: String, btn: Rect2, label: String, price: String, afford: bool, fs_label: int, fs_price: int, base_label: float, base_price: float, hits: Array) -> void:
	var box := text_box(vv, btn)
	var cx := box.get_center().x
	var mw := box.size.x - 6.0
	if afford:
		Sketch.text_fit(ci, label, cx, btn.position.y + base_label, fs_label, mw, Papier.btn_ink())
	else:
		Sketch.stamp(ci, Papier.word("poor", vv), Vector2(cx, btn.position.y + base_label - 5.0), STAMP_FS, Papier.poor_ink(), -0.04)
	CurrencyIcons.text_fit(ci, price, cx, btn.position.y + base_price, fs_price, mw, Papier.btn_ink() if afford else Access.alert_col, null, hits)


# --- Améliorations -----------------------------------------------------------------------------------------------------

static func paint_upgrade(row: UpgradeRow) -> void:
	var vv := Papier.v()
	var data: Dictionary = EquipmentData.by_id(row.id)
	var ink := Access.ink_col
	var soft := Access.soft_col
	var lvl := Game.equip_level(row.id)
	var max_lvl := int(data["max_level"])
	var maxed := lvl >= max_lvl
	var sd := 80.0 + float(row.id.hash() % 20)
	var sz := UpgradeRow.ROW_SIZE
	var btn := UpgradeRow.BTN
	var name_end := 26.0 + (row._name_lines.size() - 1) * UpgradeRow.LINE
	match vv:
		"a":
			row.draw_line(Vector2(0.0, sz.y - 1.5), Vector2(sz.x, sz.y - 1.5), Color(Sketch.INK, 0.32), 1.2, true)
		"b":
			_card(row, Rect2(4.0, 3.0, sz.x - 8.0, sz.y - 8.0), sd, Papier.paper(), row.id.hash())
			row.draw_line(Vector2(10.0, name_end + 6.5), Vector2(206.0, name_end + 6.5), Color(Sketch.ACCENT, 0.55), 1.4, true)
		_:
			var r := Rect2(3.0, 3.0, sz.x - 6.0, sz.y - 6.0)
			Sketch.rrect(row, r, 2.0, Papier.paper(), Sketch.INK, Access.line_w(1.4), sd, false)
			row.draw_line(Vector2(r.position.x, name_end + 6.5), Vector2(206.0, name_end + 6.5), Color(Sketch.INK, 0.5), 1.0, true)
	# le nom et l'effet : mêmes places et tailles qu'aujourd'hui (dev/text_fit_test)
	var y := 26.0
	for ln: String in row._name_lines:
		row.draw_string(Ui.title, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, UpgradeRow.NAME_FS, ink)
		y += UpgradeRow.LINE
	y += 2.0
	for ln: String in row._desc_lines:
		row.draw_string(Ui.body, Vector2(14.0, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, UpgradeRow.DESC_FS, soft)
		y += UpgradeRow.LINE

	# le niveau, au-dessus du bouton : « 2 / 8 » écrit, et des bâtons (a) ou des cases cochées (c)
	Sketch.text(row, up_level_text(vv, lvl, max_lvl), Vector2(btn.end.x - 70.0, 22.0), 15, soft, HORIZONTAL_ALIGNMENT_RIGHT, 70.0)
	if lvl == 0:
		Sketch.stamp(row, Papier.word("new", vv), up_new_center(vv), STAMP_FS, Papier.stamp_ink(), 0.07 if vv == "b" else -0.06)
	elif vv == "a":
		_tallies(row, Vector2(btn.position.x + 4.0, 9.0), lvl, max_lvl)
	elif vv == "c":
		for k in max_lvl:
			var cell := Rect2(btn.position.x + 4.0 + 12.0 * k, 10.0, 10.0, 10.0)
			row.draw_rect(cell, Color(Sketch.INK, 0.8), false, 1.0)
			if k < lvl:
				Papier.cross(row.get_canvas_item(), cell.grow(2.0), Access.accent_col, 1.8)
	if maxed:
		# plus de bouton : le tampon de la variante, en grand, à sa place
		Sketch.stamp(row, Papier.word("max", vv), btn.get_center(), 20, Papier.stamp_ink(), -0.1)
		return
	var can := Game.can_buy_equip(row.id)
	buy_button(row, vv, btn, can, row._hover_t if can else 0.0, 90.0 + float(row.id.hash() % 20))
	buy_text(row, vv, btn, "Acheter", "{ee} %s" % Game.equip_cost(row.id).format(), can, 15, 18, 22.0, 46.0, row._hits)


## (a) Les bâtons du registre : un par niveau possible, à l'encre s'il est acquis, à peine marqué sinon ; le cinquième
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
