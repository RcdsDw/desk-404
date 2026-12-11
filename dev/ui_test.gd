extends Node
## Teste l'onglet Améliorations, les curiosités (easter eggs), le chat de bureau et le rouage (headless, sauvegarde isolée).

func _key(code: int, unicode: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.unicode = unicode
	ev.pressed = true
	_main._eggs._unhandled_key_input(ev)


var _main: Node


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas de carte d'introduction (elle bloque la pause)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.3).timeout
	var ok := true

	# --- améliorations : apparition progressive
	_main._refresh_upgrades()
	var n0 := 0
	for r in _main._upgrade_rows:
		if r.visible:
			n0 += 1
	Game.ee_lifetime = BigNum.from_float(1.0e5)
	Game.ee = BigNum.from_float(5.0e4)
	_main._refresh_upgrades()
	var n1 := 0
	for r in _main._upgrade_rows:
		if r.visible:
			n1 += 1
	print("améliorations visibles: début=", n0, " → après 100K EE cumulés=", n1, " (sur ", _main._upgrade_rows.size(), ")")
	# plus de bulle « conseil » à la première amélioration abordable : les phrases d'aide ont été retirées (demande de l'utilisateur)
	print("aucune phrase d'aide à la première amélioration abordable: ", not ("tip_upgrades" in Game.events_fired))

	# --- achats et effets des nouvelles stats
	var before := Game.stat("reward_mult")
	print("achat tampon_double: ", Game.buy_equip("tampon_double"), " | récompense ×", snappedf(before, 0.01), " → ×", snappedf(Game.stat("reward_mult"), 0.01), " (attendu 1.06 : +6 % par niveau)")
	Game.buy_equip("formulaire")
	print("formulaire de réclamation: première erreur pardonnée=", Game.stat("forgive_first") > 0.0, " (attendu true)")
	Game.buy_equip("etiqueteuse")
	_main._counter._apply_labels()
	print("étiqueteuse: noms toujours visibles=", Game.stat("labels_always") > 0.0, " | label_on_hover sur un objet=", _main._counter.belt_items[0].get("label_on_hover"), " | étiquette sous l'objet=", _main._counter.belt_items[0].get("label_tape"), " (attendus : false, true)")
	var penalty_reward: BigNum = Game.base_soul_reward()
	print("récompense d'une âme avec les améliorations: ", penalty_reward.format())

	# --- chat de bureau
	print("caresse sans chat: ", Game.pet_cat().format(), " (attendu 0)")
	Game.ee = BigNum.from_float(1.0e6)
	Game.buy_equip("chat")
	var gain := Game.pet_cat()
	print("caresse avec chat: +", gain.format(), " EE | seconde caresse immédiate: ", Game.pet_cat().format(), " (délai de récupération)")

	# --- curiosités : première trouvaille récompensée, répliques qui s'enchaînent
	var ee_before := Game.ee
	_main._eggs.trigger("clock", Vector2(810, 80))
	var gained_egg := Game.ee.cmp(ee_before) > 0
	var first_line: String = _main._eggs._bubble_text
	_main._eggs.trigger("clock", Vector2(810, 80))
	print("curiosité 'clock': récompense à la 1re fois=", gained_egg, " | répliques différentes: ", first_line != _main._eggs._bubble_text, " | trouvées: ", Game.eggs_found.size())
	_main._eggs.trigger("clock", Vector2(810, 80))
	print("2e fois: pas de nouvelle récompense: ", Game.eggs_found.count("clock") == 1)

	# --- code Konami et mot « chat »
	for k in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]:
		_key(k)
	print("Konami: particules=", _main._eggs._particles.size(), " | trouvé=", Game.egg_found("konami"))
	for ch in "chat":
		_key(KEY_C, ch.unicode_at(0))
	# le chat qui traversait l'écran est retiré : « chat » réveille le chat noir de l'horloge (Background.cat_groom)
	print("mot 'chat': plus de chat qui court=", not ("_cat_x" in _main._eggs), " | trouvé=", Game.egg_found("word_chat"))
	await get_tree().create_timer(1.0).timeout

	# --- onglets et rouage
	_main._select_tab("Améliorations")
	print("onglet Améliorations: liste affichée=", _main._upgrade_scroll.visible, " | liste des étages masquée=", not _main._floor_scroll.visible)
	_main._select_tab("Immeuble")
	_main._menu_button.pressed.emit()
	print("bouton Menu: menu pause ouvert=", _main._pause.visible)
	_main._pause.close()
	# sauvegarde aller-retour des nouveautés
	SaveManager.save_game()
	var eggs := Game.eggs_found.size()
	var equip := Game.equipment.duplicate()
	Game.from_dict({})
	SaveManager.load_game()
	print("rechargé: curiosités=", Game.eggs_found.size(), "/", eggs, " | améliorations conservées=", Game.equipment == equip)

	# --- infobulles (11 déc. 2026) : le bonus d'abord, court, en rouge ; puis la description, à l'encre
	await _infobulles()
	print("PROBLÈMES: ", _problems)
	SaveManager.delete_save()
	get_tree().quit(1 if _problems > 0 else 0)


var _problems := 0


func _check(name: String, cond: bool, detail: String = "") -> void:
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_problems += 1


## Infobulles de l'Immeuble, des Améliorations et des Compétences (demande du 11 déc. 2026 : « sois plus concis sur les
## bonus, qu'on puisse le lire en un seul coup d'œil, et mets le bonus écrit en rouge sur le hover ; le reste c'est de la
## description »). La bulle d'une ligne : le bonus (court, en rouge), puis la description (à l'encre) ; le prochain palier
## d'un étage est dans sa bulle, plus sur la ligne. Sur une icône de monnaie : son nom, bulle ordinaire ; sur le bouton
## d'achat : rien.
func _infobulles() -> void:
	print("\n=== INFOBULLES ===")
	Game.from_dict({})
	Game.ee = BigNum.from_float(1.0e15)
	Game.ee_lifetime = BigNum.from_float(1.0e15)
	for i in FloorsData.FLOORS.size():
		Game.levels[i] = 12 if i < 4 else 0
	Game.invalidate()
	_main._update_rows()
	_main._refresh_upgrades()
	await get_tree().process_frame
	await get_tree().process_frame
	var red := Access.stamp_col   # le rouge des tampons (agent colonne : Sketch.STAMP_INK), le même pour les bonus
	_check("le rouge des bonus est un rouge (pas l'encre ni l'alerte brune)", red.r > red.g + 0.2 and red.r > red.b + 0.2
			and not red.is_equal_approx(Access.ink_col) and not red.is_equal_approx(Access.alert_col), red.to_html(false))

	# 1) étages : bonus (données de l'étage) + prochain palier, puis la description
	for i in FloorsData.FLOORS.size():
		var row: FloorRow = _main._rows[i]
		var f: Dictionary = FloorsData.FLOORS[i]
		var tip := row.get_tooltip(Vector2(60.0, 40.0))
		var bonus: PackedStringArray = row.tip_bonus()
		var unlocked := Game.is_unlocked(i)
		_check("étage %d : un bonus dans les données" % i, (f.get("bonus", []) as Array).size() > 0)
		_check("étage %d : la bulle commence par le bonus" % i, bonus.size() > 0 and tip.begins_with(bonus[0]), tip.left(60))
		_check("étage %d : la description suit le bonus" % i, tip.ends_with(String(f["desc"])) and tip.length() > String(f["desc"]).length())
		if unlocked:
			_check("étage %d : le prochain palier est dans la bulle" % i, bonus.has(FloorTier.tip_line(Game.levels[i])), " | ".join(bonus))
		_check("étage %d : jamais « + » devant un taux « /s »" % i, not RegEx.create_from_string("\\+[^ ]*/s").search(tip))
		var card: Object = row._make_custom_tooltip(tip)
		_check("étage %d : bulle à deux encres" % i, card is Ui.TipCard)
		if card is Ui.TipCard:
			var tc := card as Ui.TipCard
			_check("étage %d : bonus en rouge, description à l'encre" % i, tc.bonus_col.is_equal_approx(Access.stamp_col)
					and tc.desc_col.is_equal_approx(Access.ink_col) and tc.bonus_lines.size() >= bonus.size() and tc.desc_lines.size() > 0)
			_check("étage %d : fiche compacte (≤ %d px de large, %d px)" % [i, int(Ui.TIP_WIDTH), Ui.TIP_FONT_SIZE],
					tc.custom_minimum_size.x <= Ui.TIP_WIDTH and tc.font_size == Ui.TIP_FONT_SIZE, str(tc.custom_minimum_size))
			tc.free()
	var row0: FloorRow = _main._rows[0]
	var on_btn := row0.get_tooltip(FloorRow.BTN.position + Vector2(8.0, 8.0))   # coin du bouton, loin de l'icône du prix
	_check("sur le bouton d'achat : pas de bulle", on_btn == "", on_btn)
	var icon_tip := ""
	for h: Array in row0._hits:
		icon_tip = row0.get_tooltip((h[0] as Rect2).get_center())
	_check("sur une icône de monnaie : son nom, bulle ordinaire", icon_tip == CurrencyIcons.name_of("ee") and row0._make_custom_tooltip(icon_tip) == null, icon_tip)
	_check("le texte de la bulle est aussi celui de la ligne (lecteur d'écran)", row0.get_tooltip(Vector2(60.0, 40.0)) == row0.tooltip_text)
	# l'annonce « ×1,3 au niv. 20 » n'est plus sur la ligne : le palier ne fait plus que son coup de tampon
	var tier := Papier.floor_tier_of(row0) as FloorTier
	_check("plus d'annonce du palier sur la ligne", tier != null and not tier.visible and tier.mouse_filter == Control.MOUSE_FILTER_IGNORE
			and tier.tooltip_text == "")
	Game.buy(0, 8)   # 12 → 20 : le palier est franchi
	_check("palier franchi : la bulle passe au suivant", row0.tip_bonus().has("Production ×1,3 au niveau 30"), " | ".join(row0.tip_bonus()))
	_check("palier franchi : le coup de tampon tombe toujours", tier != null and tier.visible)

	# 2) améliorations : bonus (données) puis la phrase d'ambiance
	for ur: UpgradeRow in _main._upgrade_rows:
		var e := EquipmentData.by_id(ur.id)
		var flav: Dictionary = FlavorData.UPGRADES.get(ur.id, {})
		var tip := ur.get_tooltip(Vector2(60.0, 30.0))
		_check("amélioration %s : bonus puis ambiance" % ur.id, String(e.get("bonus", "")) != "" and tip.begins_with(String(e["bonus"]))
				and tip.ends_with(String(flav.get("flavor", "?"))), tip)
		var card: Object = ur._make_custom_tooltip(tip)
		_check("amélioration %s : bonus en rouge" % ur.id, card is Ui.TipCard and (card as Ui.TipCard).bonus_col.is_equal_approx(Access.stamp_col))
		if card != null:
			card.free()
	_check("amélioration : sur le bouton d'achat, pas de bulle", (_main._upgrade_rows[0] as UpgradeRow).get_tooltip(UpgradeRow.BTN.get_center()) == "")

	# 3) compétences : la même bulle sur chaque case (variante « bulle ») ; la fiche du bas dit la même chose
	var before_mode := SkillTreeView.tip_mode
	var view := SkillTreeView.new()
	add_child(view)
	for mode: String in ["bulle", "fiche"]:
		SkillTreeView.tip_mode = mode
		for b in SkillsData.BRANCHES.size():
			view._branch = b
			for n: Dictionary in SkillsData.nodes_of_branch(b):
				var id := String(n["id"])
				var at: Vector2 = view._cell_rect(n).position + Vector2(40.0, 20.0)
				var tip := view.get_tooltip(at)
				if not Game.branch_unlocked(b):
					continue
				if mode == "bulle":
					_check("compétence %s : bonus puis description" % id, String(n.get("bonus", "")) != "" and tip.begins_with(String(n["bonus"]))
							and tip.ends_with(String(n["desc"])), tip)
					var card: Object = view._make_custom_tooltip(tip)
					_check("compétence %s : bonus en rouge" % id, card is Ui.TipCard and (card as Ui.TipCard).bonus_col.is_equal_approx(Access.stamp_col))
					if card != null:
						card.free()
				else:
					_check("compétence %s (fiche) : pas de bulle, la fiche du bas suffit" % id, tip == "", tip)
				var lines: Array = view.fiche_lines(id)
				_check("compétence %s : la fiche du bas met le bonus en rouge avant la description" % id, lines.size() >= 2
						and String(lines[0][0]) == String(n["bonus"]) and (lines[0][1] as Color).is_equal_approx(Access.stamp_col)
						and String(lines[1][0]) == String(n["desc"]))
	SkillTreeView.tip_mode = before_mode
	view.queue_free()

	# 4) les chiffres des bonus sont ceux des effets (une donnée changée sans son texte se voit ici)
	for e: Dictionary in EquipmentData.ITEMS:
		_check("chiffres du bonus de l'amélioration %s" % e["id"], _numbers_ok(String(e.get("bonus", "")), e["effects"]), String(e.get("bonus", "")))
	for n: Dictionary in SkillsData.NODES:
		_check("chiffres du bonus de la compétence %s" % n["id"], _numbers_ok(String(n.get("bonus", "")), n["effects"]), String(n.get("bonus", "")))


## Vrai si chaque effet chiffré se retrouve dans le texte du bonus : « +8 % » ou « ×1,08 » pour ×1,08 par niveau, « −6 % »
## pour ×0,94, « +10 % » pour +0,1 d'une stat en part, « +1 » pour un compteur. Les interrupteurs et les effets dits
## autrement (fiabilité du bras, cornet, stagiaire assembleur) ne sont pas lus.
func _numbers_ok(bonus: String, effects: Array) -> bool:
	if bonus == "":
		return false
	const PCT := ["reveal_chance", "belt_auto", "night_prod", "returned_item_bonus", "clean_repair_bonus", "all_floors_bonus",
		"capsule_value", "plant_pn"]
	const COUNT := ["waiting_slots", "combo_max", "chain_extra"]
	for ef: Dictionary in effects:
		var stat := String(ef["stat"])
		var v := float(ef["per_level"])
		var want: Array[String] = []
		if String(ef["mode"]) == "mul":
			if v >= 1.0:
				want = ["+%d %%" % roundi((v - 1.0) * 100.0), "×" + _fr(v)]
			else:
				want = ["−%d %%" % roundi((1.0 - v) * 100.0)]
		elif stat in PCT:
			want = ["%s %%" % _fr(v * 100.0)]
		elif stat in COUNT:
			want = ["+%d" % roundi(v)]
		elif stat == "recycle_pn":
			want = ["+" + _fr(v)]
		else:
			continue
		var found := false
		for w: String in want:
			found = found or w in bonus
		if not found:
			return false
	return true


## Nombre à la française, sans zéros inutiles (1,08 ; 2 ; 0,25 ; 26 pour 25,99…).
func _fr(v: float) -> String:
	var s := ("%.2f" % v).rstrip("0").rstrip(".")
	if absf(v - roundf(v)) < 0.02 and absf(v) >= 10.0:
		s = str(roundi(v))
	return s.replace(".", ",")
