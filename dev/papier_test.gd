extends Node
## Colonne « papier et tampons » (Ui.papier) dans la vraie scène principale, pour chaque variante (a, b, c) puis
## éteinte ("", la colonne d'aujourd'hui) : montage (le fond, les onglets du bas à leur place, « Guichet » en premier),
## habillage des onglets et du lot d'achat, onglet allumé et pastilles d'alerte, zones d'icône des rangées, coups de
## tampon à l'achat et au palier, teinte de nuit. Sauvegarde isolée. Les mesures statiques (textes et tampons dans leur
## place) sont dans dev/text_fit_test, les contrastes de jour et de nuit dans dev/a11y_test.

var _main: Node
var _problems := 0


func _check(name: String, cond: bool, detail: String = "") -> void:
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_problems += 1


func _ready() -> void:
	SaveManager.save_path = "user://test_papier_save.json"
	var before := Ui.papier
	for vv: String in ["a", "b", "c", ""]:
		await _variant(vv)
	Ui.papier = before
	Background.forced_phase = -1.0
	print("PROBLÈMES: %d" % _problems)
	get_tree().quit(0 if _problems == 0 else 1)


## Une partie avancée : le premier étage juste sous son palier, l'Atelier ouvert, de quoi tout acheter, une amélioration
## au maximum.
func _setup_game() -> String:
	Game.from_dict({})
	Game.ee = BigNum.from_float(1.0e12)
	Game.ee_lifetime = BigNum.from_float(1.0e12)
	Game.souls_served = 40
	Game.jobs_done = 2
	Game.levels[0] = FloorsData.TIER_SIZE - 1
	Game.levels[1] = 3
	Game.levels[2] = 1
	Game.buy_amount = 1
	var maxed_id := String((EquipmentData.ITEMS[0] as Dictionary)["id"])
	Game.equipment[maxed_id] = int((EquipmentData.ITEMS[0] as Dictionary)["max_level"])
	Game.invalidate()
	return maxed_id


func _variant(vv: String) -> void:
	Ui.papier = vv
	Background.forced_phase = 0.2   # plein jour
	var maxed_id := _setup_game()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.6).timeout
	var tag := "papier %s" % (vv if vv != "" else "éteint")
	var col: PapierColumn = null
	for n: Node in _main.get_children():
		if n is PapierColumn:
			col = n
	var nav: Dictionary = _main._nav
	var tabs: Dictionary = _main._tab_buttons
	if vv == "":
		_check(tag + " : pas de colonne papier, pas d'onglet « Guichet »", col == null and not nav.has("Guichet"))
		_check(tag + " : onglets et rangées d'aujourd'hui", not ((tabs["Immeuble"] as Button).get_theme_stylebox("normal") is Papier.TopTab) and _fx(_main._rows[0]) == null)
		await _close_main()
		return

	_check(tag + " : la colonne est posée, son fond est celui que main.gd redessine", col != null and _main._tiroirs_back == col.back)

	# --- onglets du bas : à leur place, assez grands, sans chevauchement, libellé dans l'onglet, « Guichet » en premier
	var rects := Papier.nav_rects()
	var bad: Array[String] = []
	var first := ""
	var first_pos := Vector2(INF, INF)
	for k: String in nav:
		var b: Button = nav[k]
		var r := Rect2(b.position, b.size)
		var tw := Ui.body.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, Papier.nav_font()).x
		var room := r.size.x - (32.0 if vv == "c" else 8.0)   # marges de BottomTab (et la case à cocher de « c »)
		if not rects.has(k) or not r.is_equal_approx(rects[k]) or r.size.x < 32.0 or r.size.y < 32.0 or tw > room:
			bad.append(k)
		for k2: String in nav:
			if k2 < k and r.grow(-0.5).intersects(Rect2((nav[k2] as Button).position, (nav[k2] as Button).size).grow(-0.5)):
				bad.append("%s/%s" % [k, k2])
		if r.position.y < first_pos.y or (is_equal_approx(r.position.y, first_pos.y) and r.position.x < first_pos.x):
			first_pos = r.position
			first = k
	_check(tag + " : onglets du bas à leur place, ≥ 32 px, sans chevauchement, libellé dedans", bad.is_empty() and nav.size() == rects.size(), ", ".join(bad))
	_check(tag + " : « Guichet » en premier", first == "Guichet", first)
	_check(tag + " : « Guichet » a sa bulle", String((nav["Guichet"] as Button).tooltip_text).contains("guichet"))

	# --- habillage : onglets du haut et du bas, lot d'achat à sa place
	var styled := true
	for k: String in tabs:
		styled = styled and (tabs[k] as Button).get_theme_stylebox("normal") is Papier.TopTab
	for k: String in nav:
		styled = styled and (nav[k] as Button).get_theme_stylebox("normal") is Papier.BottomTab
	var lots: Array = _main._amount_buttons
	var lot_ok := lots.size() == 4
	for i in lots.size():
		var lb: Button = lots[i]
		styled = styled and lb.get_theme_stylebox("normal") is Papier.LotCell
		lot_ok = lot_ok and Rect2(lb.position, lb.size).is_equal_approx(Papier.amount_rect(i))
	_check(tag + " : onglets et lot habillés (TopTab, BottomTab, LotCell)", styled)
	_check(tag + " : lot d'achat à sa place", lot_ok)

	# --- l'onglet allumé et les pastilles
	_check(tag + " : « Guichet » allumé au départ", _main._tiroirs_open_key() == "Guichet" and _bottom(nav, "Guichet").open)
	Game.memos_seen.append("test_papier")
	_main._update_nav()
	_check(tag + " : un mot de service non lu met une pastille sur « Registre »", _bottom(nav, "Registre").alert)
	_main._tiroirs_nav_pressed("Registre")
	await get_tree().create_timer(0.7).timeout
	_main._update_nav()
	_check(tag + " : « Registre » ouvert, son onglet allumé, plus de pastille", _main._tiroirs_open_key() == "Registre" and _bottom(nav, "Registre").open and not _bottom(nav, "Registre").alert and not _bottom(nav, "Guichet").open)
	_main._tiroirs_nav_pressed("Guichet")
	await get_tree().create_timer(0.9).timeout
	_main._update_nav()
	_check(tag + " : « Guichet » referme l'écran et se rallume", _main._tiroirs_open_key() == "Guichet" and _bottom(nav, "Guichet").open)
	_main._refresh_upgrades()
	_check(tag + " : une amélioration abordable met une pastille sur « Améliorations »", _top(tabs, "Améliorations").alert and _top(tabs, "Immeuble").open)

	# --- rangée d'étage : deux zones d'icône (production, coût dans le bouton) ; achat : coups « payé » et « palier »
	var row: FloorRow = _main._rows[0]
	row._art.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var in_btn := 0
	for h: Array in row._hits:
		if FloorRow.BTN.encloses(h[0] as Rect2):
			in_btn += 1
	_check(tag + " : rangée d'étage, zones d'icône (production + coût dans le bouton)", row._hits.size() == 2 and in_btn == 1, "%d zones, %d dans le bouton" % [row._hits.size(), in_btn])
	# le palier (11 déc.) : plus d'annonce sur la ligne, le prochain palier est dans la bulle de l'étage (bonus en rouge,
	# puis la description), quelle que soit la colonne ; la ligne ne garde que le coup de tampon
	var tier := _tier_node(row)
	if tier != null:
		_check(tag + " : plus d'annonce du palier sur la ligne", not tier.visible and tier.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		if vv != "":
			_check(tag + " : le coup de tampon du palier est à l'encre des tampons de la colonne", tier.self_modulate.is_equal_approx(Papier.tier_note_mod()))
	var tip := row.get_tooltip(Vector2(60.0, 40.0))
	_check(tag + " : la bulle de l'étage, bonus et palier d'abord", tip.begins_with(row.tip_bonus()[0]) and FloorTier.tip_line(Game.levels[0]) in tip
			and tip.ends_with(String(FloorsData.FLOORS[0]["desc"])), tip)
	var card: Object = row._make_custom_tooltip(tip)
	_check(tag + " : bulle à deux encres (bonus en rouge)", card is Ui.TipCard and (card as Ui.TipCard).bonus_col.is_equal_approx(Access.stamp_col))
	if card != null:
		card.free()
	var fx := _fx(row)
	_click(row, FloorRow.BTN.get_center())
	var words: Array = []
	if fx != null:
		for b: Array in fx._blows:
			words.append(b[0])
	# le coup de tampon du palier : celui de la ligne (FloorTier) s'il existe, sinon celui de PapierFx (jamais les deux)
	var expect: Array = [Papier.word("paid")]
	if tier == null:
		expect.append(Papier.tier_word(1))
	_check(tag + " : achat d'étage qui passe un palier, coups de tampon %s" % str(expect), Game.levels[0] == FloorsData.TIER_SIZE and words == expect and (fx != null and fx.row_has_tier() == (tier != null)), str(words))
	if tier != null:
		_check(tag + " : le tampon du palier de la ligne tombe", float(tier.get("_stamp_left")) > 0.0)
	await get_tree().create_timer(PapierFx.TIER_T + 0.2).timeout
	_check(tag + " : les coups de tampon s'effacent et le calque s'endort", fx != null and fx.active() == 0 and not fx.is_processing())

	# --- améliorations : coût dans le bouton, rien sous le tampon du maximum, coup de tampon à l'achat
	_main._select_tab("Améliorations")
	await get_tree().create_timer(0.5).timeout
	_check(tag + " : onglet « Améliorations » ouvert, sa pastille tombe", _top(tabs, "Améliorations").open and not _top(tabs, "Améliorations").alert)
	var buyable: UpgradeRow = null
	var maxed_ok := false
	var cost_ok := true
	for ur: UpgradeRow in _main._upgrade_rows:
		if not ur.visible:
			continue
		ur.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	for ur: UpgradeRow in _main._upgrade_rows:
		if not ur.visible:
			continue
		if ur.id == maxed_id:
			maxed_ok = ur._hits.is_empty()
			continue
		var data := EquipmentData.by_id(ur.id)
		if Game.equip_level(ur.id) < int(data["max_level"]):
			cost_ok = cost_ok and ur._hits.size() == 1 and UpgradeRow.BTN.encloses(ur._hits[0][0] as Rect2)
			if buyable == null and Game.can_buy_equip(ur.id) and int(data["max_level"]) - Game.equip_level(ur.id) >= 2:
				buyable = ur
	_check(tag + " : amélioration au maximum, plus de bouton ni de prix", maxed_ok)
	_check(tag + " : améliorations, le prix (et son icône) dans le bouton", cost_ok)
	if buyable != null:
		var ufx := _fx(buyable)
		_click(buyable, UpgradeRow.BTN.get_center())
		_check(tag + " : achat d'une amélioration : coup « %s »" % Papier.word("paid"), ufx != null and ufx.active() == 1 and ufx._blows[0][0] == Papier.word("paid"))
	else:
		_check(tag + " : une amélioration à acheter", false)

	# --- la nuit : toute la colonne prend la teinte de la pièce ; le jour, rien
	Background.forced_phase = 0.68
	await get_tree().create_timer(0.8).timeout
	var night := Papier.tint()
	var tinted := Background.night_k > 0.9 and night.b > night.r + 0.05
	for n: CanvasItem in [col, _main._floor_scroll, _main._upgrade_scroll, _main._menu_button, tabs["Immeuble"], nav["Guichet"], lots[0]]:
		tinted = tinted and n.modulate.is_equal_approx(night)
	_check(tag + " : la nuit, la colonne bleuit avec la pièce", tinted, "night_k %.2f, teinte %s" % [Background.night_k, night])
	Background.forced_phase = 0.2
	await get_tree().create_timer(0.8).timeout
	_check(tag + " : le jour, plus de teinte", col.modulate.is_equal_approx(Color.WHITE) and (_main._floor_scroll as CanvasItem).modulate.is_equal_approx(Color.WHITE))
	await _close_main()


func _close_main() -> void:
	_main.queue_free()
	_main = null
	await get_tree().process_frame
	await get_tree().process_frame


func _fx(row: Control) -> PapierFx:
	for n: Node in row.get_children():
		if n is PapierFx:
			return n
	return null


## L'annotation du palier de la ligne (FloorTier, sur main), ou null.
func _tier_node(row: Control) -> Control:
	return Papier.floor_tier_of(row) as Control


func _bottom(nav: Dictionary, key: String) -> Papier.BottomTab:
	return (nav[key] as Button).get_theme_stylebox("normal") as Papier.BottomTab


func _top(tabs: Dictionary, key: String) -> Papier.TopTab:
	return (tabs[key] as Button).get_theme_stylebox("normal") as Papier.TopTab


func _click(row: Control, at: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = at
	row._gui_input(ev)
