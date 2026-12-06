extends Control
## Scène principale : décor, HUD, guichet, immeuble (liste d'étages), navigation et écrans.

const INK := Sketch.INK
const NAV_COLS := [902.0, 1026.0, 1150.0]
const NAV_ROWS := [604.0, 642.0, 680.0]
const NAV_SIZE := Vector2(118.0, 34.0)

var _counter: Counter
var _ee_label: Label
var _rate_label: Label
var _pn_label: Label
var _meta_label: Label
var _slip: MemoSlip
var _rows: Array[FloorRow] = []
var _upgrade_rows: Array[UpgradeRow] = []
var _upgrade_headers: Dictionary = {}     # id de catégorie -> Control
var _upgrade_intro: Control = null        # texte d'introduction de l'onglet Améliorations (disparaît au premier achat)
var _floor_scroll: ScrollContainer
var _upgrade_scroll: ScrollContainer
var _tab_buttons: Dictionary = {}
var _amount_buttons: Array[Button] = []
var _tab: String = "Immeuble"
var _eggs: EasterEggs
var _caption: Label
var _caption_t: float = 20.0
var _vis_t: float = 0.0
var _buy_streak: int = 0
var _last_buy_ms: int = 0
var _overlays: Dictionary = {}       # nom -> Overlay
var _nav: Dictionary = {}            # nom -> Button
var _atelier_badge: Control          # tampon « À RÉPARER » pulsant sur le bouton Atelier
var _registry_seen: int = 0
var _ui_t: float = 0.0
var _pause: PauseMenu
var _recap: RecapView
var _menu_button: PauseButton

## Raccourcis clavier (aucun ne touche aux flèches, B, A ni aux lettres de « chat » : code Konami et mot-clé intacts).
## Valeur : "tab:<onglet>", "amount" (change le lot d'achat) ou le nom d'un écran.
const SHORTCUTS := {
	KEY_1: "tab:Immeuble", KEY_2: "tab:Améliorations", KEY_X: "amount",
	KEY_E: "Registre", KEY_W: "Atelier", KEY_K: "Compétences", KEY_D: "Dossiers",
	KEY_R: "Direction", KEY_O: "Réglages",
}
const ALERT := Color("#6c342e")           # rouge tampon assombri : texte d'alerte ≥ 4,5:1 sur crème
const SOFT := Color("#3f4145")


func _ready() -> void:
	Access.ensure_loaded()
	var bg := Background.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(AmbientFx.new())

	_eggs = EasterEggs.new()
	add_child(_eggs)
	_eggs.discovered.connect(_on_egg_discovered)

	_counter = Counter.new()
	_counter.size = Vector2(880.0, 720.0)
	add_child(_counter)
	_counter.job_sent.connect(_on_job_sent)
	_counter.egg_triggered.connect(_eggs.trigger)

	_build_hud()
	_build_building()
	_build_nav()
	_build_overlays()
	_registry_seen = Game.memos_seen.size()

	Game.dossier_restored.connect(_on_dossier_restored)
	Game.soul_served.connect(_on_soul_served)
	Game.floor_bought.connect(func(_i: int) -> void: _on_bought(false))   # le bouton de l'étage joue déjà son son
	Game.equipment_changed.connect(_on_bought)
	Game.prestiged.connect(func(n: int) -> void: _show_toast("Réincarnation signée : +%d Tampons Karmiques." % n))
	Game.cosmic_done.connect(func(n: int) -> void: _show_toast("Cycle accompli : +%d Sceau(x) d'Éternité. L'immeuble repart de zéro." % n))
	Narrator.memo_posted.connect(_on_memo)
	add_child(_eggs.fx)
	_slip = MemoSlip.new()
	add_child(_slip)
	_add_paper_effects()
	add_child(FpsOverlay.new())   # touche F3 : images par seconde, GPU utilisé
	_build_pause_and_recap()
	_show_offline_toast()
	Audio.start_music()
	if Game.souls_served == 0 and Game.jobs_done == 0 and Game.ee_lifetime.is_zero():
		add_child(Intro.new())


func _process(delta: float) -> void:
	_caption_t -= delta
	if _caption_t <= 0.0 and not FlavorData.HUD_CAPTIONS.is_empty():
		_caption_t = randf_range(18.0, 34.0)
		_caption.text = String(FlavorData.HUD_CAPTIONS.pick_random())
	_vis_t -= delta
	if _vis_t <= 0.0:
		_vis_t = 0.35
		_refresh_upgrades()
	_sync_notes()
	_ui_t -= delta
	if _ui_t > 0.0:
		return
	_ui_t = 0.1   # le texte du HUD, les lignes et la navigation se rafraîchissent à 10 Hz
	_ee_label.text = Game.ee.format()
	_rate_label.text = "%s Éclats d'Éther par seconde" % Game.total_prod().format()
	_pn_label.visible = Game.levels[Game.F_WORKSHOP] >= 1
	var pn_txt := "Poussière de nostalgie : %s" % Game.pn.format()
	if Game.has_job() and bool(Game.current_job.get("assembled", false)):
		var glue := Game.repair_pn_rate()
		if glue > 0.0:
			pn_txt += "   ·   colle : −%s par seconde" % BigNum.from_float(glue).format()
		else:
			pn_txt += "   ·   colle à sec : ralenti"
	_pn_label.text = pn_txt
	var meta := ""
	if Game.tk > 0:
		meta += "Tampons Karmiques : %d" % Game.tk
	if Game.se > 0:
		meta += ("   ·   " if meta != "" else "") + "Sceaux d'Éternité : %d" % Game.se
	_meta_label.text = meta
	_update_rows()
	_update_nav()


## Le mot de service se range à droite quand un écran est ouvert ; la bulle de l'âme et les bulles de
## curiosité contournent sa place.
func _sync_notes() -> void:
	var any_open := false
	for k: String in _overlays:
		if _overlays[k].visible:
			any_open = true
			break
	_slip.dock_overlay = any_open
	var r := _slip.screen_rect()
	_counter.avoid_top = r.end.y if (r.size != Vector2.ZERO and not any_open) else 0.0
	_eggs.protected = [r] if r.size != Vector2.ZERO else []


## Touche de raccourci d'un évènement. Sur un clavier AZERTY, la rangée du haut donne « & é " » : on retombe alors sur la
## position physique de la touche pour que 1 et 2 fonctionnent sans Maj. Les lettres gardent leur sens (E, W, K, D, R, O, X).
func _shortcut_key(ke: InputEventKey) -> int:
	if ke.keycode != KEY_1 and ke.keycode != KEY_2 and (ke.physical_keycode == KEY_1 or ke.physical_keycode == KEY_2):
		return ke.physical_keycode
	return ke.keycode


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var ke := event as InputEventKey
	if ke.keycode == KEY_ESCAPE and not (ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed):
		if _can_open_pause():
			_open_pause()
			get_viewport().set_input_as_handled()
		return
	var key := _shortcut_key(ke)
	if ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed or not SHORTCUTS.has(key):
		return
	for c in get_children():
		if c is Intro or c is EndingView:
			return
	var action: String = SHORTCUTS[key]
	if action.begins_with("tab:"):
		_select_tab(action.substr(4))
	elif action == "amount":
		var amounts := [1, 10, 100, 0]
		var nxt: int = amounts[(amounts.find(Game.buy_amount) + 1) % 4]
		Game.buy_amount = nxt
		for b in _amount_buttons:
			b.button_pressed = b.text == _amount_label(nxt)
		Audio.sfx("click")
	elif _overlays.has(action) and (not _nav.has(action) or (_nav[action] as Button).visible):
		if (_overlays[action] as Overlay).visible:
			(_overlays[action] as Overlay).close()
		else:
			_open(action)
	else:
		return
	get_viewport().set_input_as_handled()


## Grain de papier et vignette posés sur tout l'écran (une seule image chacun, très discrets).
func _add_paper_effects() -> void:
	if Sketch.software_render:
		return   # sur un rendu logiciel, ces deux plein-écrans coûtent plus qu'ils n'apportent
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	var paper := TextureRect.new()
	paper.texture = Sketch.paper_texture()
	paper.stretch_mode = TextureRect.STRETCH_TILE
	paper.size = Vector2(1280.0, 720.0)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(paper)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.55, 1.0])
	grad.colors = PackedColorArray([Color(0.1, 0.08, 0.05, 0.0), Color(0.1, 0.08, 0.05, 0.24)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 144
	var vignette := TextureRect.new()
	vignette.texture = gt
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.size = Vector2(1280.0, 720.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vignette)


# --- HUD et notes de service -----------------------------------------------------

func _build_hud() -> void:
	_caption = _label("Éclats d'Éther", Vector2(32.0, 14.0), 17, INK)
	_caption.add_theme_font_override("font", Ui.title)
	_ee_label = _label("0", Vector2(32.0, 30.0), 50, INK)
	_ee_label.add_theme_font_override("font", Ui.title)
	_ee_label.pivot_offset = Vector2(0.0, 56.0)
	_rate_label = _label("", Vector2(34.0, 92.0), 20, INK)
	_pn_label = _label("", Vector2(34.0, 116.0), 18, INK)
	_meta_label = _label("", Vector2(34.0, 138.0), 17, INK)


func _show_toast(text: String, hold: float = 7.0, from_text: String = "") -> void:
	_slip.show_memo(from_text, text, hold)


func _on_memo(memo: Dictionary) -> void:
	Audio.sfx("pneu")
	_show_toast(String(memo["text"]), 9.0, "De : %s" % memo["from"])


func _show_offline_toast() -> void:
	if SaveManager.offline_gain.is_zero():
		return
	var secs := int(SaveManager.offline_seconds)
	_show_toast("%d h %02d min d'absence : +%s Éclats d'Éther" % [secs / 3600, (secs % 3600) / 60, SaveManager.offline_gain.format()], 7.0, "Pendant ton absence")


func _on_dossier_restored(id: int) -> void:
	var d := DossiersData.by_id(id)
	var thought := String(d.get("restored_line", ""))
	if thought.is_empty():
		thought = "Dossier restauré : %s. Le bonus est actif." % d.get("name", "?")
	_show_toast(thought, 12.0, "Numéro 404")


func _on_soul_served(_reward: BigNum, _info: Dictionary) -> void:
	if Access.reduced_motion:
		return
	var tw := create_tween()
	tw.tween_property(_ee_label, "scale", Vector2(1.06, 1.06), 0.07)
	tw.tween_property(_ee_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)


func _on_job_sent() -> void:
	if Game.jobs_done == 0:
		_open("Atelier")


# --- Panneau de droite : onglets Immeuble / Améliorations, rouage ---------------------------

func _build_building() -> void:
	for key in ["Immeuble", "Améliorations"]:
		var b := Button.new()
		b.text = key
		b.position = Vector2(902.0 if key == "Immeuble" else 1054.0, 12.0)
		b.size = Vector2(148.0, 36.0)
		b.tooltip_text = String(FlavorData.NAV.get(key, ""))
		_style_button(b, 17, Sketch.CREAM, Sketch.ACCENT.lerp(Sketch.CREAM, 0.55))
		var k: String = key
		b.pressed.connect(func() -> void: _select_tab(k))
		add_child(b)
		_tab_buttons[key] = b
	_menu_button = PauseButton.new()
	_menu_button.position = Vector2(1214.0, 9.0)
	_menu_button.tooltip_text = "Menu pause"
	_menu_button.pressed.connect(func() -> void:
		_gear_clicks += 1
		if _gear_clicks % 6 == 0:
			_eggs.trigger("gear", Vector2(1190.0, 60.0))
		_open_pause())
	add_child(_menu_button)

	var group := ButtonGroup.new()
	var x := 902.0
	for amount in [1, 10, 100, 0]:
		_amount_button(amount, x, group)
		x += 64.0

	# Immeuble : l'étage le plus haut en haut, le sous-sol en bas.
	_floor_scroll = _make_scroll()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_floor_scroll.add_child(box)
	_rows.resize(FloorsData.FLOORS.size())
	for i in range(FloorsData.FLOORS.size() - 1, -1, -1):
		var row := FloorRow.new()
		box.add_child(row)
		row.setup(i)
		_rows[i] = row

	# Améliorations : par catégorie, avec un petit titre
	_upgrade_scroll = _make_scroll()
	var ubox := VBoxContainer.new()
	ubox.add_theme_constant_override("separation", 8)
	ubox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrade_scroll.add_child(ubox)
	var intro_text := "Ici, tu achètes du matériel avec des Éclats d'Éther, gagnés en servant les âmes. Chaque niveau acheté t'aide pour de bon : tapis plus rapide, âmes plus patientes, meilleures récompenses. Survole une ligne pour le détail."
	var intro_lines: PackedStringArray = Typewriter.wrap(Ui.body, intro_text, 16, 344.0)
	var intro := DrawLayer.new(func(ci: CanvasItem) -> void:
		for k in intro_lines.size():
			Sketch.text(ci, intro_lines[k], Vector2(8.0, 17.0 + 20.0 * k), 16, Access.ink_col))
	intro.custom_minimum_size = Vector2(364.0, 8.0 + 20.0 * intro_lines.size())
	ubox.add_child(intro)
	_upgrade_intro = intro
	for cat: Dictionary in EquipmentData.CATEGORIES:
		var header := DrawLayer.new(func(ci: CanvasItem) -> void:
			Sketch.title(ci, String(cat["name"]), Vector2(8.0, 20.0), 15, Sketch.ACCENT)
			Sketch.line(ci, Vector2(8.0, 26.0), Vector2(356.0, 26.0), Color(Sketch.INK, 0.35), 1.6, 3.0))
		header.custom_minimum_size = Vector2(364.0, 30.0)
		ubox.add_child(header)
		_upgrade_headers[cat["id"]] = header
		for e: Dictionary in EquipmentData.ITEMS:
			if e["category"] != cat["id"]:
				continue
			var row := UpgradeRow.new()
			ubox.add_child(row)
			row.setup(e["id"])
			_upgrade_rows.append(row)
	_select_tab("Immeuble")


var _gear_clicks: int = 0


func _make_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.position = Vector2(896.0, 92.0)
	sc.size = Vector2(376.0, 492.0)   # finit à y 584 : le tampon « À RÉPARER » (y 586..608) ne recouvre plus la liste
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(sc)
	return sc


func _select_tab(key: String) -> void:
	if key == _tab and _tab_buttons.has(key) and (_tab_buttons[key] as Button).button_pressed and _floor_scroll != null and key == "Immeuble":
		_building_clicks += 1
		if _building_clicks % 4 == 0:
			_eggs.trigger("building_title", Vector2(980.0, 60.0))
	_tab = key
	Audio.sfx("click")
	_floor_scroll.visible = key == "Immeuble"
	_upgrade_scroll.visible = key == "Améliorations"
	for b in _amount_buttons:
		b.visible = key == "Immeuble"
	for k: String in _tab_buttons:
		(_tab_buttons[k] as Button).button_pressed = k == key


var _building_clicks: int = 0


## N'affiche que les étages débloqués plus le suivant (verrouillé, en teaser).
func _update_rows() -> void:
	for i in _rows.size():
		_rows[i].visible = Game.is_unlocked(i) or Game.is_unlocked(i - 1)


## Une amélioration apparaît quand on a gagné assez d'Éclats d'Éther ; l'onglet clignote en rouge quand on peut acheter.
func _refresh_upgrades() -> void:
	var affordable := false
	var shown: Dictionary = {}
	var any_bought := false
	for row in _upgrade_rows:
		var e: Dictionary = EquipmentData.by_id(row.id)
		if Game.equip_level(row.id) > 0:
			any_bought = true
		var show := Game.equip_level(row.id) > 0 or Game.ee_lifetime.gte(BigNum.from_float(float(e["unlock_at"])))
		row.visible = show
		if show:
			shown[e["category"]] = true
			if Game.can_buy_equip(row.id):
				affordable = true
	for cat_id: String in _upgrade_headers:
		(_upgrade_headers[cat_id] as Control).visible = shown.has(cat_id)
	if _upgrade_intro != null:
		_upgrade_intro.visible = not any_bought   # l'explication n'a plus d'utilité une fois le premier achat fait
	var tab: Button = _tab_buttons["Améliorations"]
	tab.text = "Améliorations !" if affordable and _tab != "Améliorations" else "Améliorations"
	tab.add_theme_color_override("font_color", ALERT if affordable and _tab != "Améliorations" else INK)


func _on_bought(play_sound: bool = true) -> void:
	var now := Time.get_ticks_msec()
	_buy_streak = _buy_streak + 1 if now - _last_buy_ms < 4000 else 0
	_last_buy_ms = now
	if play_sound:
		if Audio.has_method("sfx_pitch"):
			Audio.sfx_pitch("buy", float(mini(_buy_streak, 7)))
		else:
			Audio.sfx("buy")
	if not FlavorData.BUY_LINES.is_empty():
		_float_at(String(FlavorData.BUY_LINES.pick_random()), get_global_mouse_position() + Vector2(-90.0, -20.0))


func _float_at(text: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(clampf(pos.x, 8.0, 900.0), clampf(pos.y, 40.0, 680.0))
	label.z_index = 100
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", Ui.body)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Sketch.INK)
	label.add_theme_color_override("font_outline_color", Sketch.CREAM)
	label.add_theme_constant_override("outline_size", 7)
	add_child(label)
	var tw := create_tween()
	if not Access.reduced_motion:
		tw.tween_property(label, "position:y", label.position.y - 46.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(label, "modulate:a", 0.0, Access.dur(1.4) + 0.2).set_delay(0.5)
	tw.tween_callback(label.queue_free)


func _on_egg_discovered(_id: String, count: int, total: int) -> void:
	_show_toast("Curiosité n°%d sur %d. Bien vu : une poignée d'Éclats en cadeau." % [count, total], 6.0, "Trouvaille")


func _amount_label(amount: int) -> String:
	return "Max" if amount == 0 else "×%d" % amount


func _amount_button(amount: int, x: float, group: ButtonGroup) -> void:
	var b := Button.new()
	b.text = _amount_label(amount)
	b.toggle_mode = true
	b.button_group = group
	b.position = Vector2(x, 54.0)
	b.size = Vector2(58.0, 32.0)
	b.tooltip_text = ("Acheter autant que possible" if amount == 0 else "Acheter %d niveau(x) à la fois" % amount)
	_style_button(b, 16, Sketch.CREAM, Sketch.ACCENT.lerp(Sketch.CREAM, 0.55))
	add_child(b)
	_amount_buttons.append(b)
	b.button_pressed = Game.buy_amount == amount
	b.pressed.connect(func() -> void:
		Game.buy_amount = amount
		Audio.sfx("click"))


# --- Navigation et écrans ----------------------------------------------------------

func _build_nav() -> void:
	# [nom, colonne, ligne]
	var defs := [
		["Atelier", 0, 0], ["Compétences", 1, 0], ["Dossiers", 2, 0],
		["Registre", 0, 1], ["Direction", 1, 1],
		["Coffre", 0, 2], ["Cycles", 1, 2],
	]
	for d in defs:
		var b := Button.new()
		b.text = d[0]
		b.position = Vector2(NAV_COLS[d[1]], NAV_ROWS[d[2]])
		b.size = NAV_SIZE
		b.tooltip_text = String(FlavorData.NAV.get(d[0], ""))
		_style_button(b, 16, Sketch.CREAM, Sketch.CREAM.lightened(0.3))
		var key: String = d[0]
		b.pressed.connect(func() -> void: _open(key))
		add_child(b)
		_nav[key] = b
		if key == "Atelier":
			_make_atelier_badge(b)


## Tampon « À RÉPARER » qui pulse sur le bouton Atelier tant qu'un objet brisé attend d'être remonté.
func _make_atelier_badge(b: Button) -> void:
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size = Vector2(100.0, 22.0)
	badge.position = Vector2(NAV_SIZE.x - 104.0, -18.0)   # y 586..608 (écran) : sous la liste d'étages (qui finit à 586), sur le bord du bouton
	badge.pivot_offset = badge.size * 0.5
	badge.visible = false
	badge.draw.connect(func() -> void:
		badge.draw_rect(Rect2(Vector2.ZERO, badge.size), Color(Sketch.CREAM, 0.94))
		badge.draw_rect(Rect2(Vector2.ZERO, badge.size), Color(ALERT, 0.8), false, 1.5)
		Sketch.stamp(badge, "À RÉPARER", badge.size * 0.5, 12, ALERT, -0.03))
	b.add_child(badge)
	_atelier_badge = badge
	if not Access.reduced_motion:
		var tw := badge.create_tween().set_loops()
		tw.tween_property(badge, "scale", Vector2(1.1, 1.1), 0.55).set_trans(Tween.TRANS_SINE)
		tw.tween_property(badge, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


func _key_hint(screen: String) -> String:
	for k: int in SHORTCUTS:
		if SHORTCUTS[k] == screen:
			return "  [touche %s]" % OS.get_keycode_string(k)
	return ""


func _update_nav() -> void:
	var workshop := Game.levels[Game.F_WORKSHOP] >= 1
	var direction := Game.levels[Game.F_DIRECTION] >= 1
	_nav["Atelier"].visible = workshop
	_nav["Compétences"].visible = workshop
	_nav["Dossiers"].visible = workshop
	_nav["Direction"].visible = direction
	_nav["Coffre"].visible = direction
	_nav["Cycles"].visible = Game.director_mode()
	var atelier_overlay: Overlay = _overlays["Atelier"]
	var pending: bool = Game.has_job() and not atelier_overlay.visible
	_set_nav_label("Atelier", "Atelier •" if pending else "Atelier", pending)
	if _atelier_badge != null:
		_atelier_badge.visible = workshop and pending and not bool(Game.current_job.get("assembled", false))
	var registry: Overlay = _overlays["Registre"]
	var unread: bool = Game.memos_seen.size() > _registry_seen and not registry.visible
	_set_nav_label("Registre", "Registre •" if unread else "Registre", unread)
	var vault_ready: bool = Game.can_open_vault() and Game.ending == ""
	_set_nav_label("Coffre", "Coffre •" if vault_ready else "Coffre", vault_ready)


func _set_nav_label(key: String, text: String, alert: bool) -> void:
	var b: Button = _nav[key]
	b.text = text
	b.add_theme_color_override("font_color", ALERT if alert else INK)


func _build_overlays() -> void:
	var vault := VaultView.new()
	vault.request_ending.connect(_start_ending)
	var defs := {
		"Atelier": ["L'Atelier de Restauration", WorkshopView.new()],
		"Compétences": ["Compétences", SkillTreeView.new()],
		"Dossiers": ["Le classeur des Dossiers Prioritaires", DossiersView.new()],
		"Registre": ["Le Registre", RegistryView.new()],
		"Direction": ["Le Bureau de la Direction", PrestigeView.new()],
		"Coffre": ["Le coffre du Directeur", vault],
		"Cycles": ["Cycles cosmiques", CosmicView.new()],
		"Réglages": ["Réglages", OptionsView.new()],
	}
	for key: String in defs:
		var o := Overlay.new().setup(defs[key][0], defs[key][1])
		add_child(o)
		o.closed.connect(_on_overlay_closed)
		_overlays[key] = o


func _open(key: String) -> void:
	for k: String in _overlays:
		if k != key:
			_overlays[k].hide_now()
	_overlays[key].open()
	if key == "Registre":
		_registry_seen = Game.memos_seen.size()
	Audio.duck(true)


func _on_overlay_closed() -> void:
	if get_tree().paused and not _recap.visible:
		_pause.show_again()
	_registry_seen = Game.memos_seen.size()
	for k: String in _overlays:
		if _overlays[k].visible:
			return
	Audio.duck(false)


# --- Fin du jeu ------------------------------------------------------------------

func _start_ending(mode: String) -> void:
	for k: String in _overlays:
		_overlays[k].hide_now()
	var e := EndingView.new()
	e.start_at = mode
	e.finished.connect(_on_ending_finished)
	add_child(e)


func _on_ending_finished() -> void:
	Audio.duck(false)
	SaveManager.save_game()
	if Game.ending == "door":
		_show_toast("Le guichet reste ouvert. Tu peux reprendre ta décision depuis le coffre.", 10.0)
	elif Game.ending == "director":
		_show_toast("Tu es le Directeur. Les Cycles cosmiques sont ouverts.", 10.0)
	_recap.open("end")


# --- Utilitaires de style ------------------------------------------------------

func _style_button(b: Button, font_size: int, normal: Color, pressed: Color) -> void:
	# focus clavier visible (Tab) ; la souris ne garde pas le focus, pour que Espace continue de faire avancer le tapis
	b.focus_mode = Control.FOCUS_ALL
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and not ev.pressed:
			b.release_focus.call_deferred())
	b.add_theme_font_size_override("font_size", font_size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_stylebox_override("normal", _box(normal))
	b.add_theme_stylebox_override("hover", _box(normal.lightened(0.25)))
	b.add_theme_stylebox_override("pressed", _box(pressed))
	b.add_theme_stylebox_override("hover_pressed", _box(pressed))
	var fo := StyleBoxFlat.new()
	fo.draw_center = false
	fo.set_border_width_all(3)
	fo.border_color = Sketch.ACCENT.darkened(0.35)
	fo.set_corner_radius_all(10)
	fo.set_expand_margin_all(2.0)
	b.add_theme_stylebox_override("focus", fo)


func _box(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(9)
	s.set_border_width_all(2)
	s.border_color = INK
	s.set_border_width_all(3 if Access.high_contrast else 2)
	s.set_content_margin_all(4.0)
	return s


func _label(text: String, pos: Vector2, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


# --- Menu pause, retour au titre, récapitulatif ---------------------------------------

func _build_pause_and_recap() -> void:
	_pause = PauseMenu.new()
	add_child(_pause)
	_pause.settings_requested.connect(func() -> void:
		_pause.hide_keep_paused()
		_open("Réglages"))
	_pause.stats_requested.connect(func() -> void:
		_pause.hide_keep_paused()
		_recap.open("pause"))
	_pause.menu_requested.connect(_to_title)
	_pause.quit_requested.connect(_quit_game)
	_recap = RecapView.new()
	add_child(_recap)
	_recap.closed.connect(_on_recap_closed)
	# l'écran de paramètres doit rester utilisable pendant la pause
	(_overlays["Réglages"] as Overlay).process_mode = Node.PROCESS_MODE_ALWAYS


func _can_open_pause() -> bool:
	if _pause.visible or _recap.visible:
		return false
	for c in get_children():
		if c is Intro or c is EndingView:
			return false
	for k: String in _overlays:
		if (_overlays[k] as Overlay).visible:
			return false
	return true


func _open_pause() -> void:
	if _can_open_pause():
		_pause.open()


func _on_recap_closed(action: String) -> void:
	if action == "menu":
		_to_title()
	elif get_tree().paused:
		_pause.show_again()


func _to_title() -> void:
	get_tree().paused = false
	Audio.duck(false)
	SaveManager.leave_game()
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _quit_game() -> void:
	SaveManager.leave_game()
	get_tree().quit()
