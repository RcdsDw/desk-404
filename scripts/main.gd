extends Control
## Scène principale : décor, HUD, guichet, immeuble (liste d'étages), navigation et écrans.

const INK := Sketch.INK
const NAV_COLS := [902.0, 1026.0, 1150.0]
const NAV_ROWS := [604.0, 642.0, 680.0]
const NAV_SIZE := Vector2(118.0, 34.0)

var _counter: Counter
var _hud: Hud                        # bandeau des monnaies : icônes + montants, noms au survol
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
# Prototype « Tiroirs » (Ui.tiroirs, proposition non validée) : tringle des onglets, réglette du lot, onglets du bas.
var _tiroirs_back: DrawLayer
var _tab_alert: bool = false         # une amélioration est achetable : pastille sur l'onglet fermé
var _tabs_state: String = ""         # dernier habillage posé sur les deux onglets du haut
var _nav_alert: Dictionary = {}      # nom -> bool : pastille brique sur l'onglet du bas
var _nav_state: String = ""          # dernier habillage posé sur les onglets du bas
## Onglets du bas en mode tiroirs : [nom, x, largeur, rangée]. « Guichet » referme l'écran ouvert.
const TIROIRS_NAV := [
	["Guichet", 900.0, 80.0, 0], ["Atelier", 984.0, 80.0, 0], ["Compétences", 1068.0, 110.0, 0], ["Dossiers", 1182.0, 88.0, 0],
	["Registre", 900.0, 90.0, 1], ["Direction", 994.0, 92.0, 1], ["Coffre", 1090.0, 80.0, 1], ["Cycles", 1174.0, 80.0, 1],
]
const TIROIRS_NAV_Y := [606.0, 660.0]
const TIROIRS_NAV_H := 42.0
const TIROIRS_LOT := Rect2(900.0, 54.0, 248.0, 32.0)   # la réglette « ×1 ×10 ×100 Max », d'un seul tenant

## Raccourcis clavier (aucun ne touche aux flèches, B, A ni aux lettres de « chat » : code Konami et mot-clé intacts).
## Valeur : "tab:<onglet>", "amount" (change le lot d'achat) ou le nom d'un écran.
const SHORTCUTS := {
	KEY_1: "tab:Immeuble", KEY_2: "tab:Améliorations", KEY_X: "amount",
	KEY_E: "Registre", KEY_W: "Atelier", KEY_K: "Compétences", KEY_D: "Dossiers",
	KEY_R: "Direction", KEY_O: "Réglages",
}
## L'écran des Réglages : il s'ouvre par-dessus l'écran en cours au lieu de le remplacer (voir `_open`).
const SETTINGS_KEY := "Réglages"
# Couleurs du texte : celles d'Access (encre, alerte en brique sombre ≥ 4,5:1 sur crème), lues au moment du dessin pour
# suivre le contraste élevé. Les boutons standard sont recolorés quand il bascule (voir `_restyle_buttons`).
var _styled: Array[Button] = []
var _acc_version: int = Access.version


func _ready() -> void:
	Access.ensure_loaded()
	Ui.install_tooltips(get_tree().root)   # toutes les infobulles du jeu au style V3 (voir Ui.tooltip_theme)
	var bg := Background.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(AmbientFx.new())

	_eggs = EasterEggs.new()
	add_child(_eggs)
	_eggs.discovered.connect(_on_egg_discovered)
	add_child(Moth.new())   # papillon de nuit autour de la lampe (mini-jeu sur place), sous le guichet
	# commandes du Directeur : la fiche se place elle-même selon `DirectorOrder.place` (en tête du registre par défaut ;
	# au classeur de droite, elle reste ici, sous le guichet : capsule et âme passent devant)
	var order := DirectorOrder.new()
	add_child(order)
	order.read_requested.connect(func(f: String, t: String) -> void: _show_toast(t, 9.0, "De : %s" % f))

	_counter = Counter.new()
	_counter.size = Vector2(880.0, 720.0)
	add_child(_counter)
	# l'objet brisé qui attend sur le bureau : un clic dessus ouvre l'Atelier (décision du 11 déc. 2026)
	var desk_item := DeskBrokenItem.new()
	desk_item.pressed.connect(func() -> void: _open("Atelier"))
	_counter.add_child(desk_item)
	# PROTOTYPE minijeux (10 déc. 2026, allumé par défaut depuis le 11 déc. : `ReceiptTray.enabled`) : reçus à tamponner
	# sur le devant du bureau, au pied du tampon, carte de pointage pendue au coin du guichet
	if ReceiptTray.enabled:
		var tray := ReceiptTray.new()
		tray.name = "ReceiptTray"
		add_child(tray)
	_counter.job_sent.connect(_on_job_sent)
	_counter.egg_triggered.connect(_eggs.trigger)
	# mini-jeux : leurs signes s'empilent sur la façade du guichet (11 déc. 2026), plus sur les lignes des étages
	var signs := MinigameSigns.new()
	signs.name = "MinigameSigns"
	add_child(signs)
	signs.minigame_requested.connect(func(kind: String) -> void: _open("Formulaires" if kind == "formulaires" else "Fiche"))

	_build_hud()
	_build_building()
	_build_nav()
	_build_overlays()
	_registry_seen = Game.memos_seen.size()

	Game.dossier_restored.connect(_on_dossier_restored)
	Game.soul_served.connect(_on_soul_served)
	Game.floor_bought.connect(func(_i: int) -> void: _on_bought(false))   # le bouton de l'étage joue déjà son son
	Game.equipment_changed.connect(_on_bought)
	Game.prestiged.connect(func(n: int) -> void: _show_toast("Réincarnation signée : {tk} +%d." % n))
	Game.cosmic_done.connect(func(n: int) -> void: _show_toast("Cycle accompli : {se} +%d. L'immeuble repart de zéro." % n))
	Narrator.memo_posted.connect(_on_memo)
	add_child(_eggs.fx)
	_slip = MemoSlip.new()
	add_child(_slip)
	_add_paper_effects()
	add_child(FpsOverlay.new())   # touche F3 : images par seconde, GPU utilisé
	_build_pause_and_recap()
	Audio.start_music()
	if Game.souls_served == 0 and Game.jobs_done == 0 and Game.ee_lifetime.is_zero():
		add_child(Intro.new())


func _exit_tree() -> void:
	Ui.uninstall_tooltips()   # le thème rend ses infobulles d'origine (l'écran suivant repose le style V3)


func _process(delta: float) -> void:
	if _gear_pending and not get_tree().paused and not _pause.visible:
		_gear_pending = false   # la partie a repris : le bouton Menu dit sa réplique
		_eggs.trigger("gear", Vector2(1190.0, 60.0))
	_vis_t -= delta
	if _vis_t <= 0.0:
		_vis_t = 0.35
		_refresh_upgrades()
	_sync_notes()
	_ui_t -= delta
	if _ui_t > 0.0:
		return
	_ui_t = 0.1   # le texte du HUD, les lignes et la navigation se rafraîchissent à 10 Hz
	if _acc_version != Access.version:
		_acc_version = Access.version
		_restyle_buttons()
		Ui.install_tooltips(get_tree().root)   # contraste élevé basculé : les infobulles suivent
	_hud.refresh()
	_update_rows()
	_update_nav()


## Le mot de service se range à droite quand un écran est ouvert ; la bulle de l'âme et les bulles de
## curiosité contournent sa place. Une bulle de curiosité ne couvre jamais non plus la bulle ni la fiche de l'âme,
## et ne s'affiche pas par-dessus un écran ouvert (son calque est ajouté après les écrans).
func _sync_notes() -> void:
	var any_open := false
	for k: String in _overlays:
		if _overlays[k].visible:
			any_open = true
			break
	_slip.dock_overlay = any_open
	_counter.screen_open = any_open   # capsules de remerciement : elles attendent qu'on revoie le guichet
	var r := _slip.screen_rect()
	_counter.avoid_top = r.end.y if (r.size != Vector2.ZERO and not any_open) else 0.0
	var zones: Array = []
	if r.size != Vector2.ZERO:
		zones.append(r)
	if _counter.bubble_k > 0.01 and _counter._bubble_rect.size.x > 0.0:
		zones.append(_counter._bubble_rect)   # le comptoir est posé en (0, 0) : ses coordonnées sont celles de l'écran
	var card := _counter.card
	if card.visible and card.modulate.a > 0.01 and not card.data.is_empty():
		zones.append(Rect2(card.global_position, card.size))
	_eggs.protected = zones
	_eggs.fx.visible = not any_open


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
		Audio.sfx("stylo")   # le lot choisi s'entoure au stylo
	elif _overlays.has(action) and (not _nav.has(action) or (_nav[action] as Button).visible):
		var settings: Overlay = _overlays[SETTINGS_KEY]
		if action != SETTINGS_KEY and settings.visible and (_overlays[action] as Overlay).visible:
			settings.close()   # l'écran demandé est sous les Réglages : on les referme et on le retrouve tel quel
		elif (_overlays[action] as Overlay).visible:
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
	paper.stretch_mode = TextureRect.STRETCH_SCALE   # étirée : de grandes nuances très douces, sans motif répété
	paper.size = Vector2(1280.0, 720.0)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(paper)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.55, 1.0])
	grad.colors = PackedColorArray([Color(Sketch.SHADOW, 0.0), Color(Sketch.SHADOW, 0.12)])   # ombre violette, jamais de brun-noir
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
	_hud = Hud.new()
	add_child(_hud)
	# le bandeau recouvre la curiosité du compteur : un clic sur le total la déclenche comme avant
	_hud.total_clicked.connect(func() -> void: _eggs.trigger("ee_counter", Vector2(182.0, 59.0)))


func _show_toast(text: String, hold: float = 7.0, from_text: String = "") -> void:
	_slip.show_memo(from_text, text, hold)


func _on_memo(memo: Dictionary) -> void:
	Audio.sfx("pneu")
	_show_toast(String(memo["text"]), 9.0, "De : %s" % memo["from"])


func _on_dossier_restored(id: int) -> void:
	var d := DossiersData.by_id(id)
	var thought := String(d.get("restored_line", ""))
	if thought.is_empty():
		thought = "Dossier restauré : %s. Le bonus est actif." % d.get("name", "?")
	_show_toast(thought, 12.0, "Numéro 404")


func _on_soul_served(_reward: BigNum, _info: Dictionary) -> void:
	_hud.pop()


func _on_job_sent() -> void:
	if Game.jobs_done == 0:
		_open("Atelier")


# --- Panneau de droite : onglets Immeuble / Améliorations, rouage ---------------------------

func _build_building() -> void:
	if Ui.tiroirs:
		_tiroirs_build_back()   # la tringle des onglets et la réglette du lot, derrière les boutons
	elif Ui.papier != "":
		_tiroirs_back = PapierColumn.attach(self)   # direction « papier et tampons » : fond, nuit, coups de tampon
	for key in ["Immeuble", "Améliorations"]:
		var b := Button.new()
		b.text = key
		b.position = Vector2(902.0 if key == "Immeuble" else 1054.0, 12.0)
		b.size = Vector2(148.0, 36.0)
		b.tooltip_text = Ui.wrap_tip(String(FlavorData.NAV.get(key, "")))   # légende en lignes courtes
		_style_button(b, 17, Sketch.CREAM, Sketch.ACCENT.lerp(Sketch.CREAM, 0.62))   # enfoncé : lilas pâle des PaperButton
		var k: String = key
		b.pressed.connect(func() -> void: _select_tab(k))
		add_child(b)
		_tab_buttons[key] = b
	_menu_button = PauseButton.new()
	_menu_button.position = Vector2(1214.0, 9.0)
	_menu_button.tooltip_text = "Menu pause"
	_menu_button.pressed.connect(func() -> void:
		_gear_clicks += 1
		# 6e clic : la curiosité attend la fin de la pause. Jouée dans le même clic, sa bulle et le mot « Trouvaille »
		# restaient figés sous le voile de la Pause café (le jeu est en pause) et semblaient posés dessus.
		if _gear_clicks % 6 == 0:
			_gear_pending = true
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
	# phrase d'explication : le nom reste écrit, suivi de son icône (c'est elle qui figure ensuite sur chaque bouton)
	var intro_text := "Catalogue du matériel de bureau, payable en Éclats d'Éther {ee}, gagnés en servant les âmes. Livraison immédiate, notice au survol."
	var intro_lines: PackedStringArray = CurrencyIcons.wrap_lines(intro_text, 16, 344.0)
	var intro := DrawLayer.new(func(ci: CanvasItem) -> void:
		for k in intro_lines.size():
			CurrencyIcons.text(ci, intro_lines[k], Vector2(8.0, 17.0 + 20.0 * k), 16, Papier.ink() if Ui.papier != "" else Access.ink_col))
	intro.custom_minimum_size = Vector2(364.0, 8.0 + 20.0 * intro_lines.size())
	ubox.add_child(intro)
	_upgrade_intro = intro
	for cat: Dictionary in EquipmentData.CATEGORIES:
		var header := DrawLayer.new(func(ci: CanvasItem) -> void:
			if Ui.papier != "":   # direction « papier et tampons » : voir Papier.paint_header
				Papier.paint_header(ci, String(cat["name"]))
				return
			if Ui.tiroirs:   # prototype : le titre de famille est une petite étiquette crème posée sur le métal
				var tw := Ui.title.get_string_size(String(cat["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				Ui.draw_label(ci, Rect2(4.0, 3.0, tw + 18.0, 24.0), 3.0)
				Sketch.title(ci, String(cat["name"]), Vector2(13.0, 20.0), 15, Access.ink_col)
				return
			Sketch.title(ci, String(cat["name"]), Vector2(8.0, 20.0), 15, Access.accent_col)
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
	_select_tab("Immeuble", true)


var _gear_clicks: int = 0
var _gear_pending: bool = false   # curiosité du bouton Menu à jouer dès que la pause se referme


func _make_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.position = Vector2(896.0, 92.0)
	sc.size = Vector2(376.0, 492.0)   # finit à y 584 : le tampon « À RÉPARER » (y 586..608) ne recouvre plus la liste
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(sc)
	return sc


func _select_tab(key: String, quiet: bool = false) -> void:
	if key == _tab and _tab_buttons.has(key) and (_tab_buttons[key] as Button).button_pressed and _floor_scroll != null and key == "Immeuble":
		_building_clicks += 1
		if _building_clicks % 4 == 0:
			_eggs.trigger("building_title", Vector2(980.0, 60.0))
	_tab = key
	if not quiet:   # (pas au montage de la scène : un onglet ne claque pas tout seul à l'arrivée de la partie)
		Audio.sfx("onglet")
	_floor_scroll.visible = key == "Immeuble"
	_upgrade_scroll.visible = key == "Améliorations"
	for b in _amount_buttons:
		b.visible = key == "Immeuble"
	for k: String in _tab_buttons:
		(_tab_buttons[k] as Button).button_pressed = k == key
	if Ui.tiroirs or Ui.papier != "":
		if key == "Améliorations":
			_tab_alert = false
		_tiroirs_sync_tabs()
		_tiroirs_back.queue_redraw()   # la réglette du lot n'est dessinée que sous l'onglet Immeuble


var _building_clicks: int = 0
var _rows_primed: bool = false
var _upgrades_primed: bool = false


## N'affiche que les étages débloqués plus le suivant (verrouillé, en teaser).
func _update_rows() -> void:
	var sc: ScrollContainer = _floor_scroll if _rows_primed else null   # 1er passage : pas d'animation
	for i in _rows.size():
		ListReveal.set_shown(_rows[i], Game.is_unlocked(i) or Game.is_unlocked(i - 1), sc)
	_rows_primed = true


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
		ListReveal.set_shown(row, show, _upgrade_scroll if _upgrades_primed else null)
		if show:
			shown[e["category"]] = true
			if Game.can_buy_equip(row.id):
				affordable = true
	for cat_id: String in _upgrade_headers:
		ListReveal.set_shown(_upgrade_headers[cat_id] as Control, shown.has(cat_id), _upgrade_scroll if _upgrades_primed else null)
	if _upgrade_intro != null:
		ListReveal.set_shown(_upgrade_intro, not any_bought, _upgrade_scroll if _upgrades_primed else null)   # l'explication n'a plus d'utilité une fois le premier achat fait
	_upgrades_primed = true
	var tab: Button = _tab_buttons["Améliorations"]
	if Ui.tiroirs or Ui.papier != "":   # prototypes : une pastille brique dans le coin de l'onglet, le libellé ne change pas
		_tab_alert = affordable and _tab != "Améliorations"
		_tiroirs_sync_tabs()
		return
	tab.text = "Améliorations !" if affordable and _tab != "Améliorations" else "Améliorations"
	tab.add_theme_color_override("font_color", Access.alert_col if affordable and _tab != "Améliorations" else Access.ink_col)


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
	label.add_theme_color_override("font_color", Access.ink_col)
	label.add_theme_color_override("font_outline_color", Access.paper(Sketch.CREAM))   # léger contour clair, sans plaque
	label.add_theme_constant_override("outline_size", 7)
	add_child(label)
	var tw := create_tween()
	if not Access.reduced_motion:
		tw.tween_property(label, "position:y", label.position.y - 46.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(label, "modulate:a", 0.0, Access.dur(1.4) + 0.2).set_delay(0.5)
	tw.tween_callback(label.queue_free)


func _on_egg_discovered(_id: String, count: int, total: int) -> void:
	_show_toast("Curiosité n°%d sur %d. Bien vu : une poignée d'Éclats d'Éther, offerte par la maison." % [count, total], 6.0, "Trouvaille")


func _amount_label(amount: int) -> String:
	return "Max" if amount == 0 else "×%d" % amount


func _amount_button(amount: int, x: float, group: ButtonGroup) -> void:
	var b := Button.new()
	b.text = _amount_label(amount)
	b.toggle_mode = true
	b.button_group = group
	b.position = Vector2(x, 54.0)
	b.size = Vector2(58.0, 32.0)
	b.tooltip_text = ("Acheter autant que la caisse le permet" if amount == 0 else "Acheter %d à la fois" % amount)
	_style_button(b, 16, Sketch.CREAM, Sketch.ACCENT.lerp(Sketch.CREAM, 0.62))
	if Ui.tiroirs:   # prototype : une case de la réglette (dessinée d'un seul tenant dessous), la choisie en lilas pâle
		b.position = Vector2(TIROIRS_LOT.position.x + 62.0 * _amount_buttons.size(), TIROIRS_LOT.position.y)
		b.size = Vector2(62.0, TIROIRS_LOT.size.y)
		b.add_theme_stylebox_override("normal", Ui.CellBox.new(Sketch.CLEAR))
		b.add_theme_stylebox_override("hover", Ui.CellBox.new(Ui.HOVER_TOP))
		b.add_theme_stylebox_override("pressed", Ui.CellBox.new(Ui.LILAC_PALE, true))
		b.add_theme_stylebox_override("hover_pressed", Ui.CellBox.new(Ui.LILAC_PALE, true))
	elif Ui.papier != "":   # direction « papier et tampons » : voir Papier.style_amount
		Papier.style_amount(b, _amount_buttons.size())
	add_child(b)
	_amount_buttons.append(b)
	b.button_pressed = Game.buy_amount == amount
	b.pressed.connect(func() -> void:
		Game.buy_amount = amount
		Audio.sfx("stylo"))   # le lot choisi s'entoure au stylo


# --- Navigation et écrans ----------------------------------------------------------

func _build_nav() -> void:
	if Ui.tiroirs or Ui.papier != "":   # onglets du bas, « Guichet » en premier (placés par PapierColumn en papier)
		_tiroirs_build_nav()
		return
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
		b.tooltip_text = Ui.wrap_tip(String(FlavorData.NAV.get(d[0], "")))
		_style_button(b, 16, Sketch.CREAM, Sketch.CREAM.lightened(0.3))
		var key: String = d[0]
		b.pressed.connect(func() -> void: _open(key))
		add_child(b)
		_nav[key] = b
		if key == "Atelier":
			_make_atelier_badge(b)


## Tampon « À RÉPARER » qui bat sur le bouton Atelier tant qu'un objet brisé attend d'être remonté.
func _make_atelier_badge(b: Button) -> void:
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size = Vector2(100.0, 22.0)
	badge.position = Vector2(NAV_SIZE.x - 104.0, -18.0)   # y 586..608 (écran) : sous la liste d'étages (qui finit à 586), sur le bord du bouton
	badge.pivot_offset = badge.size * 0.5
	badge.visible = false
	badge.draw.connect(func() -> void:
		# une seule étiquette : le tampon (cadre et texte brique sombre) sur un papier crème taillé à sa mesure et penché
		# comme lui (avant : un rectangle droit cerné en plus du cadre penché du tampon, soit deux cadres)
		var txt := "À RÉPARER"
		var c := badge.size * 0.5
		var w := Ui.title.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		badge.draw_set_transform(c, -0.03, Vector2.ONE)
		Sketch.rrect(badge, Rect2(-w * 0.5, -12.0, w, 24.0), 4.0, Access.paper(Sketch.CREAM), Sketch.CLEAR, 0.0, 60.0, false)
		badge.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Sketch.stamp(badge, txt, c, 12, Access.stamp_col, -0.03))
	b.add_child(badge)
	_atelier_badge = badge
	# un battement toutes les 4 s (décision du 11 déc. 2026), le premier dès qu'il paraît ; aucun en mouvements réduits,
	# même cochés en cours de partie
	const BEAT := 0.6
	const EVERY := 4.0
	var tw := badge.create_tween().set_loops()
	tw.tween_method(func(k: float) -> void:
		badge.scale = Vector2.ONE * (1.0 if Access.reduced_motion else 1.0 + 0.1 * sin(PI * k)), 0.0, 1.0, BEAT)
	tw.tween_interval(EVERY - BEAT)
	tw.stop()
	badge.visibility_changed.connect(func() -> void:
		tw.stop()   # il reprend au début quand il reparaît
		if badge.is_visible_in_tree():
			tw.play())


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
	var unread: bool = (Game.memos_seen.size() > _registry_seen or RegistryView.words_unread()) and not registry.visible   # notes, mots de merci
	_set_nav_label("Registre", "Registre •" if unread else "Registre", unread)
	var vault_ready: bool = Game.can_open_vault() and Game.ending == ""
	_set_nav_label("Coffre", "Coffre •" if vault_ready else "Coffre", vault_ready)
	if Ui.tiroirs or Ui.papier != "":
		_tiroirs_sync_nav()


func _set_nav_label(key: String, text: String, alert: bool) -> void:
	var b: Button = _nav[key]
	if Ui.tiroirs or Ui.papier != "":   # prototypes : pastille brique sur l'onglet, libellé inchangé (ni « • » ni texte rouge)
		_nav_alert[key] = alert
		return
	b.text = text
	b.add_theme_color_override("font_color", Access.alert_col if alert else Access.ink_col)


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
		"Formulaires": ["La pile de formulaires", FormsView.new()],   # mini-jeux (Direction, Archives)
		"Fiche": ["La fiche égarée", ArchiveView.new()],
	}
	for key: String in defs:
		var o := Overlay.new().setup(defs[key][0], defs[key][1])
		add_child(o)
		o.closed.connect(_on_overlay_closed)
		_overlays[key] = o


func _open(key: String) -> void:
	if key == SETTINGS_KEY:
		# Les Réglages s'ouvrent PAR-DESSUS l'écran en cours (l'Atelier, par exemple) sans le fermer : à leur fermeture,
		# on retrouve l'écran tel quel. On les remonte juste au-dessus du dernier écran (sous les bulles et la pause).
		var reg: Overlay = _overlays[key]
		var top := reg.get_index()
		for k: String in _overlays:
			top = maxi(top, (_overlays[k] as Overlay).get_index())
		move_child(reg, top)
	else:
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
		_show_toast("Le guichet reste ouvert, la lampe aussi. Le coffre accepte les décisions en retard.", 10.0)
	elif Game.ending == "director":
		_show_toast("Tu es le Directeur. Les Cycles cosmiques sont ouverts : le formulaire attend dans le tiroir, en triplicata.", 10.0)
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
		b.add_theme_color_override(c, Access.ink_col)
	_styled.append(b)
	b.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # le grain de papier du fond se répète (voir PaperBox)
	b.add_theme_stylebox_override("normal", _box(normal))
	b.add_theme_stylebox_override("hover", _box(Ui.hover_fill(normal)))   # survol commun (Ui.hover_fill)
	b.add_theme_stylebox_override("pressed", _box(pressed, false))
	b.add_theme_stylebox_override("hover_pressed", _box(pressed, false))
	var fo := StyleBoxFlat.new()
	fo.draw_center = false
	fo.set_border_width_all(3)
	fo.border_color = Access.accent_col
	fo.set_corner_radius_all(10)
	fo.set_expand_margin_all(2.0)
	b.add_theme_stylebox_override("focus", fo)


## Contraste élevé basculé : les boutons standard reprennent l'encre et l'anneau de focus du réglage (les libellés en
## alerte sont recolorés au rafraîchissement suivant de la navigation), et leur cerne se redessine à la bonne épaisseur.
func _restyle_buttons() -> void:
	for b: Button in _styled:
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Access.ink_col)
		var fo := b.get_theme_stylebox("focus") as StyleBoxFlat
		if fo != null:
			fo.border_color = Access.accent_col
		b.queue_redraw()
	# l'explication et les titres de catégorie de l'onglet Améliorations (couches dessinées une seule fois)
	if _upgrade_intro != null:
		_upgrade_intro.queue_redraw()
	for cat_id: String in _upgrade_headers:
		(_upgrade_headers[cat_id] as Control).queue_redraw()
	if Ui.tiroirs or Ui.papier != "":   # prototypes : le fond de la colonne et les onglets suivent aussi le contraste élevé
		_tabs_state = ""
		_nav_state = ""
		_tiroirs_back.queue_redraw()
		_tiroirs_sync_tabs()
		_tiroirs_sync_nav()


# --- Prototype « Tiroirs » (Ui.tiroirs, proposition non validée) : la colonne de droite est le classeur bleu ------------

## Ce qui est posé derrière les boutons de la colonne, dessiné une fois : la tringle des deux onglets du haut, la
## réglette crème du lot d'achat (sous l'onglet Immeuble seulement) et le trait qui sépare la liste des onglets du bas.
func _tiroirs_build_back() -> void:
	var layer := DrawLayer.new(func(ci: CanvasItem) -> void:
		Sketch.rrect(ci, Rect2(894.0, 46.0, 312.0, 5.0), 2.0, Ui.DRAWER_DULL, Sketch.INK, Access.line_w(1.4), 33.0, false)
		if _tab == "Immeuble":
			Sketch.rrect(ci, TIROIRS_LOT, 9.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.0), 34.0)
			for k in range(1, 4):
				var x := TIROIRS_LOT.position.x + 62.0 * k
				ci.draw_line(Vector2(x, TIROIRS_LOT.position.y + 7.0), Vector2(x, TIROIRS_LOT.end.y - 7.0), Color(Sketch.INK, 0.35), 1.2, true)
		ci.draw_line(Vector2(884.0, 592.0), Vector2(1280.0, 592.0), Color(Sketch.INK, 0.55), Access.line_w(1.6), true))
	layer.size = Vector2(1280.0, 720.0)
	add_child(layer)
	_tiroirs_back = layer


## Habille un bouton en onglet. `top` : un des deux onglets du haut (cavalier ; ouvert en crème, fermé en métal terne) ;
## sinon un onglet du bas (porte-étiquette ocre ; ouvert, son étiquette est lilas pâle).
func _tiroirs_tab_style(b: Button, on: bool, top: bool, alert: bool) -> void:
	if Ui.papier != "":   # direction « papier et tampons » : mêmes onglets, autre habillage
		Papier.tab_style(b, on, top, alert, b.text)
		return
	var names := ["normal", "hover", "pressed", "hover_pressed"]
	for i in names.size():
		var lit := i == 1 or i == 3
		var box: StyleBox
		if top:
			var base := Access.paper(Sketch.CREAM) if on else Ui.DRAWER_DULL
			box = Ui.TabBox.new(base if (on or not lit) else Ui.DRAWER, on, alert)
		else:
			var base := Ui.LILAC_PALE if on else Access.paper(Sketch.CREAM)
			box = Ui.HolderBox.new(base if (on or not lit) else Ui.hover_fill(base), on, alert)
		b.add_theme_stylebox_override(names[i], box)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Access.ink_col)


## Les deux onglets du haut (Immeuble, Améliorations) : rhabillés seulement quand leur état change.
func _tiroirs_sync_tabs() -> void:
	var state := "%s|%s|%d" % [_tab, _tab_alert, Access.version]
	if state == _tabs_state or _tab_buttons.size() < 2:
		return
	_tabs_state = state
	for k: String in _tab_buttons:
		var on := k == _tab
		_tiroirs_tab_style(_tab_buttons[k] as Button, on, true, _tab_alert and k == "Améliorations" and not on)


## Les boutons du bas deviennent des onglets : « Guichet » en plus, et l'écran ouvert se voit sur son onglet.
func _tiroirs_build_nav() -> void:
	for d: Array in TIROIRS_NAV:
		var key: String = d[0]
		var b := Button.new()
		b.text = key
		b.position = Vector2(float(d[1]), float(TIROIRS_NAV_Y[int(d[3])]))
		b.size = Vector2(float(d[2]), TIROIRS_NAV_H)
		b.tooltip_text = Ui.wrap_tip(String(FlavorData.NAV.get(key, "")))
		_style_button(b, 16, Sketch.CREAM, Sketch.CREAM)
		b.pressed.connect(func() -> void: _tiroirs_nav_pressed(key))
		add_child(b)
		_nav[key] = b
		if key == "Atelier":
			_make_atelier_badge(b)
			_atelier_badge.position = Vector2(-10.0, -19.0)


## Un clic sur un onglet du bas : « Guichet » (ou l'onglet déjà ouvert) referme l'écran, les autres ouvrent le leur.
func _tiroirs_nav_pressed(key: String) -> void:
	if key == "Guichet" or (_overlays[key] as Overlay).visible:
		var shut := false   # un écran refermé fait son bruit de papier ; sinon, l'onglet répond quand même
		for k: String in _overlays:
			if k != SETTINGS_KEY and (_overlays[k] as Overlay).visible:
				(_overlays[k] as Overlay).close()
				shut = true
		if not shut:
			Audio.sfx("onglet")
	else:
		_open(key)
	_tiroirs_sync_nav()


## L'onglet allumé : celui de l'écran ouvert, « Guichet » quand aucun ne l'est ("" pendant un mini-jeu d'étage).
func _tiroirs_open_key() -> String:
	var other := false
	for k: String in _overlays:
		var o: Overlay = _overlays[k]
		if k == SETTINGS_KEY or not o.visible or o.is_closing():
			continue
		if _nav.has(k):
			return k
		other = true
	return "" if other else "Guichet"


## Les onglets du bas : rhabillés seulement quand l'écran ouvert ou une alerte change.
func _tiroirs_sync_nav() -> void:
	if _overlays.is_empty():
		return
	var state := "%s|%s|%d" % [_tiroirs_open_key(), str(_nav_alert), Access.version]
	if state == _nav_state:
		return
	_nav_state = state
	var open_key := _tiroirs_open_key()
	for k: String in _nav:
		_tiroirs_tab_style(_nav[k] as Button, k == open_key, false, bool(_nav_alert.get(k, false)) and k != open_key)


## Fond d'un bouton au style V3 (aplat grainé, ombre douce, cerne brun). `relief` faux : bouton enfoncé, à plat.
func _box(col: Color, relief: bool = true) -> StyleBox:
	# Préchargé, sans nommer la classe : le bouton se dessine même si le cache des `class_name` n'a pas été régénéré.
	# Cerne INK de 2 px (3 en contraste élevé, via Access.line_w) et rayon 9 : les valeurs par défaut de PaperBox.
	return preload("res://scripts/art/paper_box.gd").new(col, relief)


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


## La pause s'ouvre aussi par-dessus un écran ouvert (Atelier, Registre…) : l'écran reste derrière, figé, et on le
## retrouve tel quel en reprenant. (Échap, lui, ferme d'abord l'écran ouvert : c'est l'écran qui la reçoit en premier.)
func _can_open_pause() -> bool:
	if _pause.visible or _recap.visible:
		return false
	for c in get_children():
		if c is Intro or c is EndingView:
			return false
	return true


func _open_pause() -> void:
	if _can_open_pause():
		_eggs.fx.visible = false   # pas de bulle de curiosité figée sous le voile ; `_sync_notes` la rend à la reprise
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
