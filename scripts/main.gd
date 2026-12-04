extends Control
## Scène principale : décor, HUD, guichet, immeuble (liste d'étages), navigation et écrans.

const INK := Sketch.INK
const NAV_COLS := [902.0, 1026.0, 1150.0]
const NAV_ROWS := [602.0, 640.0, 678.0]
const NAV_SIZE := Vector2(118.0, 34.0)

var _counter: Counter
var _ee_label: Label
var _rate_label: Label
var _pn_label: Label
var _meta_label: Label
var _slip: MemoSlip
var _rows: Array[FloorRow] = []
var _overlays: Dictionary = {}       # nom -> Overlay
var _nav: Dictionary = {}            # nom -> Button
var _registry_seen: int = 0


func _ready() -> void:
	var bg := Background.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(AmbientFx.new())

	_counter = Counter.new()
	_counter.size = Vector2(880.0, 720.0)
	add_child(_counter)
	_counter.job_sent.connect(_on_job_sent)

	_build_hud()
	_build_building()
	_build_nav()
	_build_overlays()
	_registry_seen = Game.memos_seen.size()

	Game.dossier_restored.connect(_on_dossier_restored)
	Game.soul_served.connect(_on_soul_served)
	Game.prestiged.connect(func(n: int) -> void: _show_toast("Réincarnation signée : +%d Tampons Karmiques." % n))
	Game.cosmic_done.connect(func(n: int) -> void: _show_toast("Cycle accompli : +%d Sceau(x) d'Éternité. L'immeuble repart de zéro." % n))
	Narrator.memo_posted.connect(_on_memo)
	_slip = MemoSlip.new()
	add_child(_slip)
	_show_offline_toast()
	Audio.start_music()
	if Game.souls_served == 0 and Game.jobs_done == 0 and Game.ee_lifetime.is_zero():
		add_child(Intro.new())


func _process(_delta: float) -> void:
	_ee_label.text = Game.ee.format()
	_rate_label.text = "+%s EE/s" % Game.total_prod().format()
	_pn_label.visible = Game.levels[Game.F_WORKSHOP] >= 1
	_pn_label.text = "Poussière de nostalgie : %s" % Game.pn.format()
	var meta := ""
	if Game.tk > 0:
		meta += "Tampons Karmiques : %d" % Game.tk
	if Game.se > 0:
		meta += ("   ·   " if meta != "" else "") + "Sceaux d'Éternité : %d" % Game.se
	_meta_label.text = meta
	_update_rows()
	_update_nav()


# --- HUD et notes de service -----------------------------------------------------

func _build_hud() -> void:
	var caption := _label("Éclats d'Éther", Vector2(32.0, 14.0), 17, Sketch.INK_SOFT)
	caption.add_theme_font_override("font", Ui.title)
	_ee_label = _label("0", Vector2(32.0, 30.0), 50, INK)
	_ee_label.add_theme_font_override("font", Ui.title)
	_ee_label.pivot_offset = Vector2(0.0, 56.0)
	_rate_label = _label("", Vector2(34.0, 92.0), 20, Color(INK, 0.8))
	_pn_label = _label("", Vector2(34.0, 116.0), 18, Sketch.INK_SOFT)
	_meta_label = _label("", Vector2(34.0, 138.0), 17, Sketch.INK_SOFT)


func _show_toast(text: String, hold: float = 7.0, from_text: String = "") -> void:
	_slip.show_memo(from_text, text, hold)


func _on_memo(memo: Dictionary) -> void:
	Audio.sfx("pneu")
	_show_toast(String(memo["text"]), 9.0, "De : %s" % memo["from"])


func _show_offline_toast() -> void:
	if SaveManager.offline_gain.is_zero():
		return
	var secs := int(SaveManager.offline_seconds)
	_show_toast("%d h %02d min d'absence : +%s EE" % [secs / 3600, (secs % 3600) / 60, SaveManager.offline_gain.format()], 7.0, "Pendant ton absence")


func _on_dossier_restored(id: int) -> void:
	var d := DossiersData.by_id(id)
	var thought := String(d.get("restored_line", ""))
	if thought.is_empty():
		thought = "Dossier restauré : %s. Le bonus est actif." % d.get("name", "?")
	_show_toast(thought, 12.0, "Numéro 404")


func _on_soul_served(_reward: BigNum, _info: Dictionary) -> void:
	var tw := create_tween()
	tw.tween_property(_ee_label, "scale", Vector2(1.06, 1.06), 0.07)
	tw.tween_property(_ee_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)


func _on_job_sent() -> void:
	if Game.jobs_done == 0:
		_open("Atelier")


# --- Immeuble ------------------------------------------------------------------

func _build_building() -> void:
	var title := _label("L'Immeuble", Vector2(906.0, 22.0), 24, INK)
	title.add_theme_font_override("font", Ui.title)
	var group := ButtonGroup.new()
	var x := 1058.0
	for amount in [1, 10, 100]:
		_amount_button(amount, x, group)
		x += 64.0
	# Coupe verticale : l'étage le plus haut en haut, le sous-sol en bas.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(896.0, 74.0)
	scroll.size = Vector2(376.0, 520.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_rows.resize(FloorsData.FLOORS.size())
	for i in range(FloorsData.FLOORS.size() - 1, -1, -1):
		var row := FloorRow.new()
		box.add_child(row)
		row.setup(i)
		_rows[i] = row


## N'affiche que les étages débloqués plus le suivant (verrouillé, en teaser).
func _update_rows() -> void:
	for i in _rows.size():
		_rows[i].visible = Game.is_unlocked(i) or Game.is_unlocked(i - 1)


func _amount_button(amount: int, x: float, group: ButtonGroup) -> void:
	var b := Button.new()
	b.text = "×%d" % amount
	b.toggle_mode = true
	b.button_group = group
	b.position = Vector2(x, 20.0)
	b.size = Vector2(58.0, 36.0)
	_style_button(b, 17, Sketch.CREAM, Sketch.ACCENT.lerp(Sketch.CREAM, 0.55))
	add_child(b)
	b.button_pressed = Game.buy_amount == amount
	b.pressed.connect(func() -> void:
		Game.buy_amount = amount
		Audio.sfx("click"))


# --- Navigation et écrans ----------------------------------------------------------

func _build_nav() -> void:
	# [nom, colonne, ligne]
	var defs := [
		["Atelier", 0, 0], ["Compétences", 1, 0], ["Dossiers", 2, 0],
		["Registre", 0, 1], ["Direction", 1, 1], ["Réglages", 2, 1],
		["Coffre", 0, 2], ["Cycles", 1, 2],
	]
	for d in defs:
		var b := Button.new()
		b.text = d[0]
		b.position = Vector2(NAV_COLS[d[1]], NAV_ROWS[d[2]])
		b.size = NAV_SIZE
		_style_button(b, 16, Sketch.CREAM, Sketch.CREAM.lightened(0.3))
		var key: String = d[0]
		b.pressed.connect(func() -> void: _open(key))
		add_child(b)
		_nav[key] = b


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
	var registry: Overlay = _overlays["Registre"]
	var unread: bool = Game.memos_seen.size() > _registry_seen and not registry.visible
	_set_nav_label("Registre", "Registre •" if unread else "Registre", unread)
	var vault_ready: bool = Game.can_open_vault() and Game.ending == ""
	_set_nav_label("Coffre", "Coffre •" if vault_ready else "Coffre", vault_ready)


func _set_nav_label(key: String, text: String, alert: bool) -> void:
	var b: Button = _nav[key]
	b.text = text
	b.add_theme_color_override("font_color", Sketch.STAMP if alert else INK)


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


# --- Utilitaires de style ------------------------------------------------------

func _style_button(b: Button, font_size: int, normal: Color, pressed: Color) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_stylebox_override("normal", _box(normal))
	b.add_theme_stylebox_override("hover", _box(normal.lightened(0.25)))
	b.add_theme_stylebox_override("pressed", _box(pressed))
	b.add_theme_stylebox_override("hover_pressed", _box(pressed))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _box(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(9)
	s.set_border_width_all(2)
	s.border_color = INK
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
