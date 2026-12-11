extends Control
## Écran d'accueil : la salle d'attente du sous-sol, devant la porte du guichet.
## Le fond est une image du style V3 (`art/ecrans/accueil.png`, source `dev/styles/v3_src/ecrans.py`). Par-dessus :
##  - le titre, tapé à la machine sur les deux plaques suspendues (vides dans l'image) ;
##  - une file d'âmes tirées au hasard à chaque ouverture, qu'on peut chatouiller ;
##  - le menu : chaque bouton est un ticket de la bande qui sort du distributeur « Prenez un ticket ».
## Les rectangles ci-dessous sont ceux de l'image : les changer oblige à changer `ecrans.py` et à relancer l'export.

const BG_PATH := "res://art/ecrans/accueil.png"
const PLATE := Rect2(48.0, 34.0, 524.0, 120.0)        # grande plaque : le titre
const SUBPLATE := Rect2(58.0, 166.0, 504.0, 40.0)     # petite plaque : le sous-titre
const TITLE_TEXT := "DESK 404"
const SUB_TEXT := "Le Bureau des Objets Trouvés de l'Au-Delà"
const TITLE_FS := 96
const SUB_FS := 22
const BTN_X := 932.0
const BTN_W := 300.0
const BTN_Y: Array[float] = [208.0, 292.0, 358.0, 424.0, 490.0]
const BTN_H: Array[float] = [76.0, 58.0, 58.0, 58.0, 58.0]
const TAPE := Rect2(924.0, 180.0, 316.0, 377.0)       # la bande de tickets (dessin de repli seulement)
## La file d'attente : point au sol et échelle de chaque place, de la plus proche à la plus lointaine (devant la porte).
const QUEUE := [
	[Vector2(150.0, 593.0), 1.0], [Vector2(312.0, 560.0), 0.9], [Vector2(454.0, 530.0), 0.81],
	[Vector2(580.0, 503.0), 0.73], [Vector2(676.0, 480.0), 0.66],
]
## Dans la boîte de `SpiritView`, le point du sol sous une âme : le bas de l'ourlet flotte `BASE_LIFT` au-dessus.
const GROUND := SpiritView.FEET + Vector2(0.0, SpiritView.BASE_LIFT)
const VERSION_POS := Vector2(1062.0, 702.0)

var _title_typer := Typewriter.new()
var _sub_typer := Typewriter.new()
var _title_layer: DrawLayer
var _float_label: Label = null    # la réplique qui monte (une seule à la fois, voir `_float`)
var _float_tween: Tween = null
var _continue: PaperButton
var _load_btn: PaperButton
var _menu_buttons: Array[PaperButton] = []
var _continue_slot: int = 0
var _picker: SlotPicker
var _settings: Overlay
var _veil: ColorRect
var _ghosts: Array[SpiritView] = []   # de la plus proche à la plus lointaine
var _busy: bool = false
var _tickles: int = 0
var _acc_version: int = -1

static var _shadow_tex: ImageTexture


func _exit_tree() -> void:
	Ui.uninstall_tooltips()


func _ready() -> void:
	Access.ensure_loaded()
	Ui.install_tooltips(get_tree().root)   # infobulles au style V3 dès l'écran titre
	_build_backdrop()
	_build_queue()

	_title_layer = DrawLayer.new(_paint_title)
	_title_layer.size = Vector2(1280.0, 720.0)
	add_child(_title_layer)
	_title_typer.start(TITLE_TEXT, 0.4, 12.0, true)
	_sub_typer.start(SUB_TEXT, 1.4, 30.0, false)

	_build_menu()
	_picker = SlotPicker.new()
	_picker.chosen.connect(_start)
	_picker.cancelled.connect(_refresh_menu)   # une suppression a pu vider « Continuer » ou « Charger »
	_picker.visibility_changed.connect(_sync_menu_focus)
	add_child(_picker)
	# voile derrière les réglages : il assombrit la salle et arrête les clics destinés au menu
	_veil = ColorRect.new()
	_veil.color = Color(Sketch.SHADOW, 0.45)
	_veil.size = Vector2(1280.0, 720.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.visible = false
	add_child(_veil)
	_settings = Overlay.new().setup("Réglages", OptionsView.new())   # même titre que dans la partie (main.gd)
	_settings.position = Vector2(200.0, 0.0)
	_settings.backdrop = false   # la feuille flotte sur la salle voilée, sans bande de papier autour
	add_child(_settings)
	_settings.closed.connect(func() -> void: Audio.duck(false))
	_settings.visibility_changed.connect(func() -> void:
		_veil.visible = _settings.visible
		_sync_menu_focus())
	Audio.start_music()


# ---------------------------------------------------------------- le décor

func _build_backdrop() -> void:
	if ResourceLoader.exists(BG_PATH):
		var bg := TextureRect.new()
		bg.texture = load(BG_PATH) as Texture2D
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bg.size = Vector2(1280.0, 720.0)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		return
	# image absente (export des images pas encore lancé) : les mêmes repères, dessinés à plat
	push_warning("Écran d'accueil : image absente (relancer dev/styles/v3_src/ecrans.py puis --import)")
	var flat := DrawLayer.new(func(ci: CanvasItem) -> void:
		ci.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Sketch.PAPER)
		Sketch.rrect(ci, PLATE, 10.0, Sketch.CREAM, Sketch.INK, 3.0)
		Sketch.rrect(ci, SUBPLATE, 7.0, Sketch.CREAM, Sketch.INK, 2.6)
		Sketch.rrect(ci, TAPE, 4.0, Sketch.CREAM, Sketch.INK, 2.4))
	flat.size = Vector2(1280.0, 720.0)
	add_child(flat)


# ---------------------------------------------------------------- la file d'attente

## Tire `n` personnages différents parmi les âmes ordinaires, de tailles bien distinctes. Le chat n'attend pas ici :
## il a sa place dans le bureau.
static func pick_queue(n: int) -> Array[String]:
	var pool: Array[String] = []
	for id: String in SpiritRoster.SOULS:
		if id != "chat" and String(SpiritRoster.SOULS[id]["kind"]) != "dossier":
			pool.append(id)
	var best: Array[String] = []
	var best_spread := -1.0
	for _attempt in 6:
		pool.shuffle()
		var pick: Array[String] = pool.slice(0, n)
		var lo := INF
		var hi := -INF
		for id in pick:
			var h: float = (SpiritRoster.SOULS[id]["body"] as Rect2).size.y
			lo = minf(lo, h)
			hi = maxf(hi, h)
		if hi - lo > best_spread:
			best_spread = hi - lo
			best = pick
		if best_spread >= 90.0:
			break
	return best


func _build_queue() -> void:
	var ids := pick_queue(QUEUE.size())
	var shadows := Control.new()
	shadows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadows)
	_ghosts.resize(ids.size())
	for i in range(ids.size() - 1, -1, -1):   # du fond vers l'avant : la plus proche est dessinée en dernier
		var id := ids[i]
		var info: Dictionary = SpiritRoster.SOULS[id]
		var ground: Vector2 = QUEUE[i][0]
		var s: float = QUEUE[i][1]
		var body: Rect2 = info["body"]
		var sh := TextureRect.new()
		sh.texture = _shadow_texture()
		sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh.stretch_mode = TextureRect.STRETCH_SCALE
		sh.size = Vector2(body.size.x * 0.92, 20.0) * s
		sh.position = ground - sh.size * 0.5 + Vector2(5.0, 1.0) * s
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadows.add_child(sh)
		var g := SpiritView.new()
		g.show_gauge = false
		g.show_aura = false   # ni halo d'émotion ni petits signes : des indices de jeu, la salle d'attente n'en a pas besoin
		g.setup_soul(int(info["emotion"]), -1, randi(), id)
		g.ensure_loaded()   # visible dès la première image
		g.pivot_offset = GROUND
		g.scale = Vector2(s, s)
		g.position = ground - GROUND
		g.pressed.connect(_on_ghost_pressed.bind(g))
		add_child(g)
		_ghosts[i] = g


## Ombre douce au sol, sous une âme : une petite texture ovale, teintée de l'ombre violette du style V3.
static func _shadow_texture() -> ImageTexture:
	if _shadow_tex != null:
		return _shadow_tex
	var w := 96
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var d := Vector2((x + 0.5 - w * 0.5) / (w * 0.5), (y + 0.5 - h * 0.5) / (h * 0.5)).length()
			var k := 1.0 - smoothstep(0.25, 1.0, d)
			img.set_pixel(x, y, Color(Sketch.SHADOW.r, Sketch.SHADOW.g, Sketch.SHADOW.b, 0.3 * k))
	_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


## Une âme chatouillée saute de rire, et le rire gagne ses voisines de file.
func _on_ghost_pressed(g: SpiritView) -> void:
	_tickles += 1
	Audio.sfx("giggle")
	g.happy = false
	g.happy = true   # le passage à vrai déclenche le petit saut
	var at := _ghosts.find(g)
	for i in _ghosts.size():
		var gap := absi(i - at)
		if gap == 0 or gap > 2:
			continue
		var other := _ghosts[i]
		get_tree().create_timer(0.09 * gap).timeout.connect(other.pulse)
	if _tickles % 3 == 0:
		_float(String(BanterData.tickle_line(randi())), g)


## Une réplique monte au-dessus de l'âme `g`, sans jamais déborder sur le menu. Une seule à la fois : chaque réplique vit
## 2,8 s ; en cliquant vite, la suivante naissait pendant que la précédente montait encore, et les deux se chevauchaient.
## La nouvelle remplace donc l'ancienne.
func _float(text: String, g: SpiritView) -> void:
	if _float_tween != null and _float_tween.is_valid():
		_float_tween.kill()
	if is_instance_valid(_float_label):
		_float_label.queue_free()
	var info: Dictionary = SpiritRoster.SOULS.get(g.character_id, {})
	var tall: float = (info["anchor"] as Vector2).y if not info.is_empty() else 220.0
	var top := g.position + GROUND - Vector2(0.0, (tall + SpiritView.BASE_LIFT + 34.0) * g.scale.y)
	var w := Ui.body.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var label := Label.new()
	label.text = text
	label.position = Vector2(clampf(top.x - w * 0.5, 16.0, 790.0 - w), maxf(top.y, 214.0))
	label.add_theme_font_override("font", Ui.body)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Access.ink_col)
	label.add_theme_color_override("font_outline_color", Sketch.CREAM)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	move_child(label, _title_layer.get_index())   # sous le titre, le menu et les panneaux
	_float_label = label
	var tw := create_tween()
	_float_tween = tw
	if not Access.reduced_motion:
		tw.tween_property(label, "position:y", label.position.y - 40.0, 2.4)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 1.2).set_delay(1.6)
	tw.tween_callback(label.queue_free)


# ---------------------------------------------------------------- le menu (la bande de tickets)

func _build_menu() -> void:
	_continue = PaperButton.new("Continuer")
	_continue.accent = true
	_continue.pressed.connect(func() -> void: _start(_continue_slot, false))
	var new_btn := PaperButton.new("Nouvelle partie")
	new_btn.pressed.connect(func() -> void: _on_new())
	_load_btn = PaperButton.new("Charger une partie")
	_load_btn.pressed.connect(func() -> void: _picker.open("load"))
	var settings_btn := PaperButton.new("Réglages")   # le même mot que le titre de l'écran qu'il ouvre
	settings_btn.pressed.connect(func() -> void:
		_settings.open()
		Audio.duck(true))
	var quit_btn := PaperButton.new("Quitter")
	quit_btn.danger = true
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	_menu_buttons.assign([_continue, new_btn, _load_btn, settings_btn, quit_btn])
	for i in _menu_buttons.size():
		var b := _menu_buttons[i]
		b.position = Vector2(BTN_X, BTN_Y[i])
		b.custom_minimum_size = Vector2(BTN_W, BTN_H[i])   # avant `size` : la taille ne descend jamais sous le minimum
		b.size = Vector2(BTN_W, BTN_H[i])
		add_child(b)
	_refresh_menu()
	# clavier : le premier bouton utile a le focus (Entrée), Tab passe aux suivants
	(new_btn if _continue.disabled else _continue).grab_focus.call_deferred()


## Met à jour « Continuer » et « Charger » d'après les sauvegardes réellement présentes.
func _refresh_menu() -> void:
	_continue_slot = SaveSlots.last_slot()
	if _continue_slot > 0:
		var s := SaveSlots.summary(_continue_slot)
		_continue.set_label("Continuer", "Emplacement %d : %s, %d âmes" % [_continue_slot, SaveSlots.format_playtime(s["playtime"]), s["souls"]])
		_continue.disabled = false
	else:
		_continue.set_label("Continuer", "Aucune partie à reprendre")
		_continue.disabled = true
	_load_btn.disabled = not _any_save()
	_sync_menu_focus()


## Tant qu'un panneau est ouvert, le clavier ne doit pas pouvoir atteindre les boutons cachés derrière lui.
func _sync_menu_focus() -> void:
	if _picker == null or _settings == null:
		return   # appelé pendant la construction du menu
	var covered := _picker.visible or _settings.visible
	for b in _menu_buttons:
		b.focus_mode = Control.FOCUS_NONE if covered else Control.FOCUS_ALL
		if covered and b.has_focus():
			b.release_focus()
	if not covered and not _busy and get_viewport().gui_get_focus_owner() == null:
		_focus_first.call_deferred()


## Focus clavier sur le premier bouton utile, s'il est encore atteignable (un panneau a pu se rouvrir entre-temps).
func _focus_first() -> void:
	var b: PaperButton = _menu_buttons[1] if _continue.disabled else _continue
	if b.focus_mode != Control.FOCUS_NONE and b.is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		b.grab_focus()


func _any_save() -> bool:
	for n in range(1, SaveSlots.COUNT + 1):
		if SaveSlots.exists(n):
			return true
	return false


func _on_new() -> void:
	var free := SaveSlots.first_free()
	if free > 0 and not _any_save():
		_start(free, true)   # aucune sauvegarde : on commence directement
	else:
		_picker.open("new")


func _start(slot: int, new_game: bool) -> void:
	if _busy or slot < 1:
		return
	_busy = true
	Audio.sfx("stamp")
	var scene := Trailer.route(slot, new_game)   # nouvelle partie : la bande-annonce d'abord, elle démarre la partie à sa fin
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, Access.dur(0.45))
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(scene))


# ---------------------------------------------------------------- le titre

func _process(delta: float) -> void:
	# l'état est lu AVANT la frappe : l'image où la dernière lettre apparaît est redessinée elle aussi
	var typing := not _title_typer.done or not _sub_typer.done
	_title_typer.tick(delta)
	_sub_typer.tick(delta)
	if typing or _acc_version != Access.version:   # (contraste élevé basculé dans les réglages : le titre suit)
		_acc_version = Access.version
		_title_layer.queue_redraw()


## Numéro de version affiché : celui du projet (`application/config/version` dans project.godot).
static func version_text() -> String:
	var v := String(ProjectSettings.get_setting("application/config/version", ""))
	return "" if v.is_empty() else "v" + v


func _paint_title(ci: CanvasItem) -> void:
	# le texte complet est centré sur sa plaque ; il s'écrit depuis la gauche
	var full_w := Ui.title.get_string_size(TITLE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FS).x
	var x := PLATE.get_center().x - full_w * 0.5
	var base := PLATE.position.y + 95.0
	var typed := _title_typer.shown_text()
	Sketch.title(ci, typed, Vector2(x, base), TITLE_FS, Access.ink_col)
	if not _title_typer.done and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4:
		var w := Ui.title.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FS).x
		ci.draw_rect(Rect2(x + w + 6.0, base - 68.0, 6.0, 74.0), Color(Sketch.INK, 0.6))
	var sub_w := Ui.title.get_string_size(SUB_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, SUB_FS).x
	Sketch.title(ci, _sub_typer.shown_text(), Vector2(SUBPLATE.get_center().x - sub_w * 0.5, SUBPLATE.position.y + 28.0), SUB_FS, Access.ink_col)
	Sketch.text(ci, version_text(), VERSION_POS, 16, Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
