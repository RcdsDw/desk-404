extends Node
## Le registre agrafé (la colonne de droite) dans la vraie scène principale : montage (le fond, les onglets du bas à
## leur place, « Guichet » en premier), habillage des onglets et du lot d'achat, onglet allumé et pastilles d'alerte,
## zones d'icône des rangées, coups de tampon au palier et au maximum, teinte de nuit. Sauvegarde isolée. Les mesures
## statiques (textes et tampons dans leur place) sont dans dev/text_fit_test, les contrastes de jour et de nuit dans
## dev/a11y_test, le repli et la languette dans dev/repli_test.
## Décisions du 11 déc. 2026 (A-DECIDER, point 1) : le registre agrafé est la colonne du jeu (les autres propositions
## sont retirées du code) ; le cercle au stylo
## de l'onglet ouvert se trace à chaque changement (d'un coup en mouvements réduits) ; plus aucun tampon d'état sur
## l'Immeuble ; aux Améliorations, le seul tampon est CLASSÉ (au maximum) ; tous les tampons du jeu sont du même rouge
## (Access.stamp_col) ; la commande honorée ne dit plus « HONORÉE ». Les tampons dessinés sont relevés par
## Sketch.stamp_log (Sketch.stats_on).

var _main: Node
var _problems := 0


func _check(name: String, cond: bool, detail: String = "") -> void:
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_problems += 1


func _ready() -> void:
	SaveManager.save_path = "user://test_papier_save.json"
	Sketch.stats_on = true
	await _column()
	# tous les tampons dessinés pendant le test, où qu'ils soient : un seul rouge
	var other: Array[String] = []
	for e: Array in _all_stamps:
		if not (e[2] as Color).is_equal_approx(Access.stamp_col) and not other.has(String(e[1])):
			other.append(String(e[1]))
	_check("tous les tampons dessinés (%d) sont du rouge des tampons" % _all_stamps.size(), other.is_empty() and _all_stamps.size() > 0, ", ".join(other))
	Sketch.stats_on = false
	Background.forced_phase = -1.0
	print("PROBLÈMES: %d" % _problems)
	get_tree().quit(0 if _problems == 0 else 1)


var _all_stamps: Array = []   # tous les tampons relevés pendant le test (Sketch.stamp_log, mis de côté)


## Relève les tampons dessinés depuis le dernier relevé (et les garde pour le contrôle final du rouge).
func _take_stamps() -> Array:
	var out: Array = Sketch.stamp_log.duplicate()
	_all_stamps.append_array(out)
	Sketch.stamp_log.clear()
	return out


## Les tampons de `stamps` dessinés par `n` ou l'un de ses descendants : [mot, couleur].
func _stamps_in(n: Node, stamps: Array) -> Array:
	var ids := {}
	_collect_ids(n, ids)
	var out: Array = []
	for e: Array in stamps:
		if ids.has(int(e[0])):
			out.append([String(e[1]), e[2]])
	return out


func _collect_ids(n: Node, ids: Dictionary) -> void:
	ids[n.get_instance_id()] = true
	for c: Node in n.get_children():
		_collect_ids(c, ids)


## Les mots d'une liste de tampons [mot, couleur], chacun une fois (un tampon redessiné à chaque image compte pour un).
func _words(stamps: Array) -> Array:
	var out: Array = []
	for e: Array in stamps:
		if not out.has(e[0]):
			out.append(e[0])
	return out


## Les tampons de `stamps` dessinés par le nœud `n` lui-même (pas ses enfants) : [mot, couleur].
func _stamps_own(n: Node, stamps: Array) -> Array:
	var out: Array = []
	for e: Array in stamps:
		if int(e[0]) == n.get_instance_id():
			out.append([String(e[1]), e[2]])
	return out


## Vrai si tous les tampons [mot, couleur] sont du rouge des tampons.
func _all_red(stamps: Array, light: Color = Color.WHITE) -> bool:
	for e: Array in stamps:
		if not (e[1] as Color).is_equal_approx(Access.stamp_col * light):
			return false
	return true


## Redessine tout ce que montre la colonne (rangées d'étage, d'amélioration) et attend deux images.
func _redraw_rows() -> void:
	for r: FloorRow in _main._rows:
		r._art.queue_redraw()
	for ur: UpgradeRow in _main._upgrade_rows:
		ur.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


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


func _column() -> void:
	Background.forced_phase = 0.2   # plein jour
	var maxed_id := _setup_game()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.6).timeout
	var tag := "registre"
	var found := _main.find_children("*", "PapierColumn", true, false)
	var col: PapierColumn = found[0] if found.size() == 1 else null
	var nav: Dictionary = _main._nav
	var tabs: Dictionary = _main._tab_buttons
	_check(tag + " : la colonne du jeu est posée (une seule), son fond est celui que main.gd redessine", col != null and _main._tiroirs_back == col.back)

	# --- plus aucun tampon d'état sur l'Immeuble : étage verrouillé, nouveau (niv. 0), abordable, puis trop cher
	_take_stamps()
	await _redraw_rows()
	var floor_stamps: Array = []
	for r: FloorRow in _main._rows:
		floor_stamps.append_array(_stamps_in(r, Sketch.stamp_log))
	var saved_ee: BigNum = Game.ee
	Game.ee = BigNum.zero()
	_take_stamps()
	await _redraw_rows()
	for r: FloorRow in _main._rows:
		floor_stamps.append_array(_stamps_in(r, Sketch.stamp_log))
	var states_seen := not Game.is_unlocked(4) and Game.is_unlocked(3) and Game.levels[3] == 0
	_check(tag + " : aucun tampon d'état sur l'Immeuble (verrouillé, nouveau, abordable, trop cher)", floor_stamps.is_empty() and states_seen, str(_words(floor_stamps)))
	_take_stamps()
	# trop cher : le bouton reste du papier terne, son libellé et son prix s'écrivent plus pâles qu'à l'ocre
	_check(tag + " : trop cher, l'encre du bouton est plus pâle que sur l'ocre", Access.luminance(PapierRows.btn_text_ink(false)) > Access.luminance(PapierRows.btn_text_ink(true)) + 0.02)
	Game.ee = saved_ee
	await _redraw_rows()
	_take_stamps()

	# --- onglets du bas : à leur place, assez grands, sans chevauchement, libellé dans l'onglet, « Guichet » en premier
	var rects := Papier.nav_rects()
	var bad: Array[String] = []
	var first := ""
	var first_pos := Vector2(INF, INF)
	for k: String in nav:
		var b: Button = nav[k]
		var r := Rect2(b.position, b.size)
		var tw := Ui.body.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, Papier.NAV_FS).x
		var room := r.size.x - 8.0   # marges de BottomTab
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
	# --- le bouton Menu (12 déc. 2026, « il mord un peu sur les améliorations ou l'immeuble ») : sur le bureau, au-dessus
	# du bord de la feuille, sans toucher les onglets du haut, la carte alignée sur le haut de l'onglet ouvert ; son anneau
	# de focus tient dans sa prise (Papier.MENU_RECT, Papier.MENU_CARD)
	var menu: Control = _main._menu_button
	var mr := menu.get_global_rect()
	var menu_bad: Array[String] = []
	if not mr.is_equal_approx(Papier.MENU_RECT) or mr.size.x < 32.0 or mr.size.y < 32.0:
		menu_bad.append("prise %s" % mr)
	if mr.end.y > Papier.SHEET_TOP - 1.5 or mr.end.x > Papier.SHEET.end.x or mr.position.x < Papier.X0:
		menu_bad.append("hors du bureau au-dessus de la feuille %s" % mr)
	for k: String in tabs:
		if (tabs[k] as Control).get_global_rect().intersects(mr):
			menu_bad.append("touche l'onglet %s" % k)
	if not Rect2(Vector2.ZERO, mr.size).encloses(Papier.MENU_CARD.grow(4.5)):
		menu_bad.append("l'anneau de focus sort de la prise")
	if not is_equal_approx(mr.position.y + Papier.MENU_CARD.position.y, (tabs["Immeuble"] as Control).global_position.y + 1.0):
		menu_bad.append("haut de la carte à y %.1f" % (mr.position.y + Papier.MENU_CARD.position.y))
	_check(tag + " : bouton Menu sur le bureau, au-dessus de la feuille, sans rien chevaucher", menu_bad.is_empty(), ", ".join(menu_bad))

	# --- l'onglet allumé et les pastilles
	_check(tag + " : « Guichet » allumé au départ", _main._tiroirs_open_key() == "Guichet" and _bottom(nav, "Guichet").open)
	# le cercle au stylo : déjà tracé à l'ouverture de la partie, sans animation
	_check(tag + " : « Guichet » déjà entouré à l'ouverture", Papier.pen_k_for("Guichet") >= 1.0 and Papier.pen_k_for("Registre") <= 0.0)
	Game.memos_seen.append("test_papier")
	_main._update_nav()
	_check(tag + " : un mot de service non lu met une pastille sur « Registre »", _bottom(nav, "Registre").alert)
	_main._tiroirs_nav_pressed("Registre")
	# le cercle se trace autour de l'onglet qu'on vient d'ouvrir, comme un trait de stylo (≈ 0,4 s)
	var k0 := Papier.pen_k_for("Registre")
	await get_tree().create_timer(0.15).timeout
	var k1 := Papier.pen_k_for("Registre")
	await get_tree().create_timer(0.55).timeout
	var k2 := Papier.pen_k_for("Registre")
	_check(tag + " : changement d'onglet, le cercle au stylo se trace (0 → en cours → entier)", k0 < 0.25 and k1 > k0 and k1 < 1.0 and k2 >= 1.0 and Papier.pen_k_for("Guichet") <= 0.0, "%.2f → %.2f → %.2f" % [k0, k1, k2])
	_main._update_nav()
	_check(tag + " : « Registre » ouvert, son onglet allumé, plus de pastille", _main._tiroirs_open_key() == "Registre" and _bottom(nav, "Registre").open and not _bottom(nav, "Registre").alert and not _bottom(nav, "Guichet").open)
	Access.reduced_motion = true   # mouvements réduits : le cercle paraît d'un coup
	_main._tiroirs_nav_pressed("Guichet")
	_check(tag + " : mouvements réduits, le cercle paraît d'un coup", Papier.pen_k_for("Guichet") >= 1.0)
	await get_tree().create_timer(0.9).timeout
	Access.reduced_motion = false
	_main._update_nav()
	_check(tag + " : « Guichet » referme l'écran et se rallume", _main._tiroirs_open_key() == "Guichet" and _bottom(nav, "Guichet").open)
	# le lot d'achat choisi est entouré du même trait, qui se trace aussi
	var lot10: Button = (_main._amount_buttons as Array)[1]
	lot10.button_pressed = true
	lot10.pressed.emit()
	await get_tree().process_frame
	var l0 := Papier.lot_k_for(1)
	await get_tree().create_timer(0.7).timeout
	var l1 := Papier.lot_k_for(1)
	_check(tag + " : le lot ×10 choisi, son cercle se trace", Game.buy_amount == 10 and l0 < 0.3 and l1 >= 1.0 and Papier.lot_k_for(0) <= 0.0, "%.2f → %.2f" % [l0, l1])
	var lot1: Button = (_main._amount_buttons as Array)[0]
	lot1.button_pressed = true
	lot1.pressed.emit()
	await get_tree().create_timer(0.7).timeout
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
	# puis la petite phrase depuis le 12 déc.), quelle que soit la colonne ; la ligne ne garde que le coup de tampon
	var tier := _tier_node(row)
	if tier != null:
		_check(tag + " : plus d'annonce du palier sur la ligne", not tier.visible and tier.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		# la colonne ne le fonce plus : son tampon est du rouge des tampons, comme tous les autres
		_check(tag + " : la colonne ne fonce plus le tampon du palier", tier.self_modulate.is_equal_approx(Color.WHITE))
	var tip := row.get_tooltip(Vector2(60.0, 40.0))
	_check(tag + " : la bulle de l'étage, bonus et palier d'abord", tip.begins_with(row.tip_bonus()[0]) and FloorTier.tip_line(Game.levels[0]) in tip
			and tip.ends_with(Ui.quip_of(FloorsData.FLOORS[0])), tip)
	var card: Object = row._make_custom_tooltip(tip)
	_check(tag + " : bulle à deux encres (bonus en rouge)", card is Ui.TipCard and (card as Ui.TipCard).bonus_col.is_equal_approx(Access.stamp_col))
	if card != null:
		card.free()
	var fx := _fx(row)
	_take_stamps()
	_click(row, FloorRow.BTN.get_center())
	var words: Array = []
	if fx != null:
		for b: Array in fx._blows:
			words.append(b[0])
	# plus de coup de tampon à l'achat ; celui du palier vient de la ligne (FloorTier) s'il existe, sinon de PapierFx
	var expect: Array = []
	if tier == null:
		expect.append(Papier.tier_word(1))
	_check(tag + " : achat d'étage qui passe un palier, coups de tampon de la colonne %s" % str(expect), Game.levels[0] == FloorsData.TIER_SIZE and words == expect and (fx != null and fx.row_has_tier() == (tier != null)), str(words))
	await get_tree().process_frame
	await get_tree().process_frame
	var tier_stamps := _stamps_in(row, _take_stamps())
	_check(tag + " : le tampon PALIER tombe, au rouge des tampons", _words(tier_stamps).has(Papier.tier_word(1)) and _all_red(tier_stamps), str(tier_stamps))
	if tier != null:
		_check(tag + " : le tampon du palier de la ligne tombe", float(tier.get("_stamp_left")) > 0.0)
	await get_tree().create_timer(PapierFx.TIER_T + 0.2).timeout
	_check(tag + " : les coups de tampon s'effacent et le calque s'endort", fx != null and fx.active() == 0 and not fx.is_processing())

	# --- améliorations : coût dans le bouton ; un seul tampon, CLASSÉ, au maximum, à la place du bouton
	_main._select_tab("Améliorations")
	await get_tree().create_timer(0.5).timeout
	_check(tag + " : onglet « Améliorations » ouvert, sa pastille tombe", _top(tabs, "Améliorations").open and not _top(tabs, "Améliorations").alert)
	var buyable: UpgradeRow = null   # une amélioration à plusieurs niveaux, loin du maximum
	var last: UpgradeRow = null      # une amélioration à un niveau du maximum
	var maxed_ok := false
	var cost_ok := true
	_take_stamps()
	await _redraw_rows()
	var shown_stamps := _take_stamps()
	var up_stamps: Array = []        # tampons des améliorations qui ne sont pas au maximum (dont celles au niveau 0)
	var maxed_stamps: Array = []
	var fresh := 0                   # améliorations au niveau 0 montrées
	for ur: UpgradeRow in _main._upgrade_rows:
		if not ur.visible:
			continue
		if ur.id == maxed_id:
			maxed_ok = ur._hits.is_empty()
			maxed_stamps = _stamps_in(ur, shown_stamps)
			continue
		up_stamps.append_array(_stamps_in(ur, shown_stamps))
		var data := EquipmentData.by_id(ur.id)
		if Game.equip_level(ur.id) == 0:
			fresh += 1
		if Game.equip_level(ur.id) < int(data["max_level"]):
			cost_ok = cost_ok and ur._hits.size() == 1 and UpgradeRow.BTN.encloses(ur._hits[0][0] as Rect2)
			if buyable == null and Game.can_buy_equip(ur.id) and int(data["max_level"]) - Game.equip_level(ur.id) >= 2:
				buyable = ur
			elif last == null and Game.can_buy_equip(ur.id) and int(data["max_level"]) - Game.equip_level(ur.id) == 1:
				last = ur
	_check(tag + " : amélioration au maximum, plus de bouton ni de prix", maxed_ok)
	_check(tag + " : amélioration au maximum : un seul tampon, CLASSÉ, rouge", _words(maxed_stamps) == ["CLASSÉ"] and _all_red(maxed_stamps), str(maxed_stamps))
	_check(tag + " : aucun autre tampon aux Améliorations (dont %d au niveau 0)" % fresh, up_stamps.is_empty() and fresh > 0, str(_words(up_stamps)))
	_check(tag + " : améliorations, le prix (et son icône) dans le bouton", cost_ok)
	saved_ee = Game.ee
	Game.ee = BigNum.zero()
	await _redraw_rows()
	var poor_stamps: Array = []
	for ur: UpgradeRow in _main._upgrade_rows:
		if ur.visible and ur.id != maxed_id:
			poor_stamps.append_array(_stamps_in(ur, _take_stamps()))
	_check(tag + " : aucun tampon sur une amélioration trop chère", poor_stamps.is_empty(), str(_words(poor_stamps)))
	Game.ee = saved_ee
	await _redraw_rows()
	_take_stamps()
	if buyable != null:
		var ufx := _fx(buyable)
		_click(buyable, UpgradeRow.BTN.get_center())
		_check(tag + " : achat d'un niveau d'amélioration : aucun coup de tampon", ufx != null and ufx.active() == 0)
	else:
		_check(tag + " : une amélioration à acheter", false)
	if last != null:   # le dernier niveau : CLASSÉ s'abat sur le bouton, puis reste à sa place
		var lfx := _fx(last)
		_click(last, UpgradeRow.BTN.get_center())
		last.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		var during := _take_stamps()
		var blow := _stamps_in(lfx, during) if lfx != null else []
		var own := _stamps_own(last, during)   # le tampon posé de la rangée attend la fin du coup : jamais deux à la fois
		_check(tag + " : dernier niveau acheté : CLASSÉ s'abat, rouge, seul à l'écran", lfx != null and lfx.active() == 1 and _words(blow) == ["CLASSÉ"] and _all_red(blow) and own.is_empty(), "coup %s, rangée %s" % [_words(blow), _words(own)])
		await get_tree().create_timer(0.6).timeout
		last.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		var after := _stamps_in(last, _take_stamps())
		_check(tag + " : puis CLASSÉ reste à la place du bouton, rouge", lfx.active() == 0 and _words(after) == ["CLASSÉ"] and _all_red(after), str(after))
	else:
		_check(tag + " : une amélioration à un niveau du maximum", false)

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
	await _other_stamps()
	await _close_main()


## Les autres tampons du jeu, au même rouge : Rythme, Affinité et Restauré sur le bureau, la commande du Directeur
## remplie (et son mot, qui n'est plus « HONORÉE »), CLASSÉ de la fiche d'âme, « À RÉPARER » sur l'onglet de
## l'Atelier, puis ceux des écrans (Dossiers, Coffre, Compétences, Direction, Cycles).
func _other_stamps() -> void:
	var counter: Counter = _main._counter
	_take_stamps()
	Game.combo = 3
	Game.chain = 2
	Game.buff_mult_val = 2.0
	Game.buff_left = 12.0
	await get_tree().create_timer(0.3).timeout
	var desk := _stamps_in(counter, _take_stamps())
	var desk_words: Array[String] = []
	for w: String in _words(desk):
		desk_words.append(w.get_slice(" ", 0))
	_check("tampons du bureau Rythme, Affinité, Restauré : au rouge des tampons", desk_words.has("Rythme") and desk_words.has("Affinité") and desk_words.has("Restauré") and _all_red(desk), str(desk))
	Game.combo = 0
	Game.chain = 0
	Game.buff_left = 0.0

	# la commande du Directeur remplie : son tampon
	var slip: DirectorOrder = null
	for n: Node in _main.get_children():
		if n is DirectorOrder:
			slip = n
	Game.orders.issue("sans_faute")
	await get_tree().create_timer(0.8).timeout
	_take_stamps()
	Game.orders._complete()
	await get_tree().create_timer(0.4).timeout
	var order_stamps := _stamps_in(slip, _take_stamps()) if slip != null else []
	# l'encre du tampon prend la teinte de l'heure avec le papier de la fiche
	var light := DirectorOrder.tint_of(Background.room_tint)
	_check("commande remplie : un tampon « %s », rouge (plus « HONORÉE »)" % DirectorOrder.STAMP_WORD, _words(order_stamps) == [DirectorOrder.STAMP_WORD] and DirectorOrder.STAMP_WORD != "HONORÉE" and _all_red(order_stamps, light), str(order_stamps))

	# la fiche d'âme servie : CLASSÉ
	counter.card.show_for(SoulsLore.generate(0, 3, 7), 901, false, false, true)
	counter.card.served()
	await get_tree().create_timer(1.3).timeout
	var card_stamps := _stamps_in(counter.card, _take_stamps())
	_check("fiche d'âme servie : CLASSÉ, rouge", _words(card_stamps) == ["CLASSÉ"] and _all_red(card_stamps), str(card_stamps))

	# « À RÉPARER » sur l'onglet de l'Atelier
	var badge: Control = _main._atelier_badge
	badge.visible = true
	badge.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var badge_stamps := _stamps_in(badge, _take_stamps())
	_check("« À RÉPARER » sur l'onglet de l'Atelier, rouge", _words(badge_stamps) == ["À RÉPARER"] and _all_red(badge_stamps), str(badge_stamps))
	badge.visible = false

	# les écrans : un dossier restauré, le coffre scellé, la branche cachée scellée, puis les coups de tampon de la
	# réincarnation et du cycle cosmique
	Game.dossiers_done.append(100)
	var expect := {"Dossiers": "RESTAURÉ", "Coffre": "SCELLÉ", "Compétences": "SCELLÉ", "Direction": "RÉINCARNÉ", "Cycles": "CYCLE ACCOMPLI"}
	for key: String in expect:
		_take_stamps()
		_main._open(key)
		var o: Overlay = _main._overlays[key]
		for n: Node in o.get_children():
			if n is PrestigeView or n is CosmicView:
				n.set("_flash", 2.5)
			if n is SkillTreeView:
				n.set("_branch", SkillsData.BRANCHES.size() - 1)
				n.queue_redraw()
		await get_tree().create_timer(0.8).timeout
		var seen := _stamps_in(o, _take_stamps())
		_check("écran « %s » : tampon %s, rouge" % [key, expect[key]], _words(seen).has(expect[key]) and _all_red(seen), str(_words(seen)))
		o.close()
		await get_tree().create_timer(0.6).timeout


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
