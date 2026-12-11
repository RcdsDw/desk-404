extends Control
## Écran d'accueil : la salle d'attente du sous-sol, devant la porte du guichet.
## Le fond est une image du style V3 (`art/ecrans/accueil.png`, source `dev/styles/v3_src/ecrans.py`). Par-dessus :
##  - la vie de la salle (`TitleLife`) : la lampe qui se balance, la poussière dans sa lumière, des ombres derrière la
##    vitre de la porte ; sa variante (`TitleLife.style`) règle aussi le rythme de la file ;
##  - le titre, tapé à la machine sur la plaque suspendue (vide dans l'image). Le sous-titre « Le Bureau des Objets
##    Trouvés de l'Au-Delà » et sa petite plaque sont partis le 11 déc. 2026 (« on répète deux fois "objets trouvés" ») :
##    reste la plaque « OBJETS TROUVÉS » peinte au-dessus de la porte ;
##  - une file d'âmes tirées au hasard à chaque ouverture, qu'on peut chatouiller ; de loin en loin, la suivante est
##    appelée (`call_next`) : la première passe la porte, les autres avancent d'une place, une nouvelle arrive ;
##  - le menu : chaque bouton est un ticket de la bande qui sort du distributeur « Prenez un ticket ».
## Les rectangles ci-dessous sont ceux de l'image : les changer oblige à changer `ecrans.py` et à relancer l'export.

const BG_PATH := "res://art/ecrans/accueil.png"
const PLATE := Rect2(48.0, 34.0, 524.0, 120.0)        # la plaque suspendue : le titre
const TITLE_TEXT := "DESK 404"
const TITLE_FS := 96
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
## L'appel de la suivante (`call_next`), en secondes depuis la sonnerie : la porte s'ouvre ; la première de la file
## sautille, puis la passe ; les autres avancent d'une place, la plus proche de la porte d'abord ; une nouvelle arrive au
## bout de la file ; la porte se referme derrière l'appelée.
const CALL_OPEN := 0.45
const CALL_HOP := 0.6
const CALL_GO := 0.95
const CALL_GO_TIME := 1.25
const CALL_SHIFT := 1.35
const CALL_SHIFT_GAP := 0.15
const CALL_SHIFT_TIME := 1.5
const CALL_ARRIVE := 1.6
const CALL_ARRIVE_TIME := 2.0
const CALL_CLOSE := 2.3
const CALL_END := 3.7
const DOOR_IN := Vector2(722.0, 454.0)       # le seuil de la porte, au sol : l'appelée y entre et s'efface
const DOOR_IN_SCALE := 0.875                 # (un peu plus loin que la première place : un peu plus petite)
const ARRIVE_FROM := Vector2(-130.0, 618.0)  # d'où vient la nouvelle : hors de l'écran, à gauche
## Le rythme de la file, selon la variante (`TitleLife.style`) : le premier appel, puis l'écart entre deux appels (s).
## « sobre » : la file ne bouge pas d'elle-même.
const CALL_FIRST := {"douce": Vector2(10.0, 14.0), "vivante": Vector2(6.0, 9.0)}
const CALL_EVERY := {"douce": Vector2(40.0, 60.0), "vivante": Vector2(16.0, 26.0)}
const HOP_EVERY := {"vivante": Vector2(5.0, 9.0)}   # « vivante » : de temps en temps, une âme de la file sautille

## Appels de la suivante depuis l'ouverture (tests).
var calls_done: int = 0

var _title_typer := Typewriter.new()
var _title_layer: DrawLayer
var _life: TitleLife
var _shadow_layer: Control
var _shadows: Array[TextureRect] = []   # l'ombre au sol de chaque âme de la file (mêmes places que `_ghosts`)
var _call_t: float = -1.0               # temps depuis la sonnerie (−1 : pas d'appel en cours)
var _leaving: SpiritView = null         # l'appelée, qui passe la porte
var _leaving_shadow: TextureRect = null
var _call_k := PackedFloat32Array()     # où en est chaque âme de son trajet (les places de la file, puis l'appelée)
var _next_call: float = 0.0
var _next_hop: float = 0.0
var _rng := RandomNumberGenerator.new()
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
	_life = TitleLife.new()   # sur le fond, sous la file : la lampe, la poussière, la porte
	add_child(_life)
	move_child(_life, 1)
	# (tirés après la file : à graine égale, une capture montre la même file qu'avant la vie de la salle)
	_rng.seed = randi()
	if CALL_FIRST.has(TitleLife.style):
		var first: Vector2 = CALL_FIRST[TitleLife.style]
		_next_call = _rng.randf_range(first.x, first.y)
	_next_hop = _hop_wait()

	_title_layer = DrawLayer.new(_paint_title)
	_title_layer.size = Vector2(1280.0, 720.0)
	add_child(_title_layer)
	_title_typer.start(TITLE_TEXT, 0.4, 12.0, true)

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
		Sketch.rrect(ci, TAPE, 4.0, Sketch.CREAM, Sketch.INK, 2.4))
	flat.size = Vector2(1280.0, 720.0)
	add_child(flat)


# ---------------------------------------------------------------- la file d'attente

## Les âmes qui peuvent faire la queue : les âmes ordinaires. Le chat n'attend pas ici : il a sa place dans le bureau.
static func _queue_pool() -> Array[String]:
	var pool: Array[String] = []
	for id: String in SpiritRoster.SOULS:
		if id != "chat" and String(SpiritRoster.SOULS[id]["kind"]) != "dossier":
			pool.append(id)
	return pool


## Tire `n` personnages différents parmi les âmes ordinaires, de tailles bien distinctes.
static func pick_queue(n: int) -> Array[String]:
	var pool := _queue_pool()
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
	_shadow_layer = Control.new()
	_shadow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_layer)
	_ghosts.resize(ids.size())
	_shadows.resize(ids.size())
	for i in range(ids.size() - 1, -1, -1):   # du fond vers l'avant : la plus proche est dessinée en dernier
		var g := _new_ghost(ids[i])
		g.ensure_loaded()   # visible dès la première image
		add_child(g)
		_ghosts[i] = g
		_shadows[i] = _new_shadow()
		_set_place(g, _shadows[i], QUEUE[i][0], QUEUE[i][1])


## Une âme de la file, pas encore posée (voir `_set_place`) : on peut la chatouiller.
func _new_ghost(id: String) -> SpiritView:
	var g := SpiritView.new()
	g.show_gauge = false
	g.show_aura = false   # ni halo d'émotion ni petits signes : des indices de jeu, la salle d'attente n'en a pas besoin
	g.setup_soul(int(SpiritRoster.SOULS[id]["emotion"]), -1, randi(), id)
	g.pivot_offset = GROUND
	g.pressed.connect(_on_ghost_pressed.bind(g))
	return g


## L'ombre au sol d'une âme, dans la couche des ombres (sous toute la file).
func _new_shadow() -> TextureRect:
	var sh := TextureRect.new()
	sh.texture = _shadow_texture()
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.stretch_mode = TextureRect.STRETCH_SCALE
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow_layer.add_child(sh)
	return sh


## Pose une âme et son ombre : `ground`, le point du sol sous elle ; `s`, son échelle ; `a`, son opacité.
func _set_place(g: SpiritView, sh: TextureRect, ground: Vector2, s: float, a: float = 1.0) -> void:
	g.scale = Vector2(s, s)
	g.position = ground - GROUND
	g.modulate.a = a
	var body: Rect2 = SpiritRoster.SOULS[g.character_id]["body"]
	sh.size = Vector2(body.size.x * 0.92, 20.0) * s
	sh.position = ground - sh.size * 0.5 + Vector2(5.0, 1.0) * s
	sh.modulate.a = a


## La suivante est appelée : le voyant du distributeur s'allume, la porte s'ouvre, la première de la file la passe, les
## autres avancent d'une place et une nouvelle arrive au bout (le déroulé : `_tick_call`). Faux si ce n'est pas le
## moment : un appel en cours, une partie qui démarre, mouvements réduits.
func call_next() -> bool:
	if _call_t >= 0.0 or _busy or Access.reduced_motion or _ghosts.size() != QUEUE.size():
		return false
	_leaving = _ghosts.pop_back()
	_leaving_shadow = _shadows.pop_back()
	_leaving.mouse_filter = Control.MOUSE_FILTER_IGNORE   # elle s'en va : on ne la chatouille plus
	var taken: Array[String] = [_leaving.character_id]   # la nouvelle n'est aucune de celles qui étaient là
	for q in _ghosts:
		taken.append(q.character_id)
	var pool := _queue_pool().filter(func(id: String) -> bool: return not taken.has(id))
	var g := _new_ghost(String(pool[_rng.randi() % pool.size()]) if not pool.is_empty() else _leaving.character_id)
	add_child(g)   # (ses images se chargent en arrière-plan : elle n'entre qu'à CALL_ARRIVE)
	move_child(g, _ghosts[0].get_index() + 1)   # devant toute la file : c'est la plus proche
	g.visible = false
	_ghosts.push_front(g)
	_shadows.push_front(_new_shadow())
	_shadows[0].visible = false
	_call_t = 0.0
	_call_k.resize(QUEUE.size() + 1)
	_call_k.fill(-1.0)
	calls_done += 1
	if CALL_EVERY.has(TitleLife.style):
		var every: Vector2 = CALL_EVERY[TitleLife.style]
		_next_call = _rng.randf_range(every.x, every.y)
	_life.ring()
	_tick_call(0.0)
	return true


## L'appel en cours, `_call_t` secondes après la sonnerie (les temps : CALL_*). Une âme n'est reposée que si elle a
## bougé depuis l'image d'avant (la plupart du temps, chacune attend son tour ou est arrivée).
func _tick_call(delta: float) -> void:
	var t0 := _call_t
	_call_t += delta
	var t := _call_t
	if t0 < CALL_OPEN and t >= CALL_OPEN:
		_life.open_door()
	if t0 < CALL_HOP and t >= CALL_HOP:
		_leaving.happy = false
		_leaving.happy = true   # elle a entendu son numéro : un petit saut
	if t0 < CALL_CLOSE and t >= CALL_CLOSE:
		_life.close_door()
	# l'appelée va jusqu'au seuil et s'efface en le passant
	var last := QUEUE.size() - 1
	var k := smoothstep(0.0, 1.0, clampf((t - CALL_GO) / CALL_GO_TIME, 0.0, 1.0))
	if k != _call_k[last + 1]:
		_call_k[last + 1] = k
		var head: Vector2 = QUEUE[last][0]
		_set_place(_leaving, _leaving_shadow, head.lerp(DOOR_IN, k), float(QUEUE[last][1]) * lerpf(1.0, DOOR_IN_SCALE, k),
			1.0 - smoothstep(0.55, 1.0, k))
	# les autres avancent d'une place : la plus proche de la porte d'abord
	for i in range(1, _ghosts.size()):
		var start := CALL_SHIFT + CALL_SHIFT_GAP * float(last - i)
		var m := smoothstep(0.0, 1.0, clampf((t - start) / CALL_SHIFT_TIME, 0.0, 1.0))
		if m != _call_k[i]:
			_call_k[i] = m
			var from: Vector2 = QUEUE[i - 1][0]
			_set_place(_ghosts[i], _shadows[i], from.lerp(QUEUE[i][0], m), lerpf(QUEUE[i - 1][1], QUEUE[i][1], m))
	# la nouvelle arrive au bout de la file, et ralentit en arrivant
	if t >= CALL_ARRIVE:
		var g := _ghosts[0]
		if not g.visible:
			g.ensure_loaded()   # (en général déjà chargée)
			g.visible = true
			_shadows[0].visible = true
		var n := clampf((t - CALL_ARRIVE) / CALL_ARRIVE_TIME, 0.0, 1.0)
		n = 1.0 - (1.0 - n) * (1.0 - n)
		if n != _call_k[0]:
			_call_k[0] = n
			_set_place(g, _shadows[0], ARRIVE_FROM.lerp(QUEUE[0][0], n), QUEUE[0][1])
	if t >= CALL_END:
		_finish_call()


## L'appel fini (ou coupé net : mouvements réduits) : chacune à sa place exacte, l'appelée partie, la porte fermée.
func _finish_call() -> void:
	_call_t = -1.0
	if is_instance_valid(_leaving):
		_leaving.queue_free()
	if is_instance_valid(_leaving_shadow):
		_leaving_shadow.queue_free()
	_leaving = null
	_leaving_shadow = null
	for i in _ghosts.size():
		_ghosts[i].visible = true
		_shadows[i].visible = true
		_set_place(_ghosts[i], _shadows[i], QUEUE[i][0], QUEUE[i][1])
	if _life.door_ajar() > 0.0:
		_life.close_door()


## La file : l'appel en cours avance ; sinon, selon la variante, la suivante est appelée de loin en loin et (« vivante »)
## une âme sautille de temps en temps. Rien ne commence sous un panneau ni quand une partie démarre ; en mouvements
## réduits, un appel en cours finit d'un coup.
func _tick_queue(delta: float) -> void:
	var calm := _busy or _picker.visible or _settings.visible
	_life.quiet = calm
	if Access.reduced_motion:
		if _call_t >= 0.0:
			_finish_call()
		return
	if _call_t >= 0.0:
		_tick_call(delta)
		return
	if calm:
		return
	if CALL_EVERY.has(TitleLife.style):
		_next_call -= delta
		if _next_call <= 0.0:
			call_next()
			return
	if HOP_EVERY.has(TitleLife.style):
		_next_hop -= delta
		if _next_hop <= 0.0:
			_next_hop = _hop_wait()
			var g := _ghosts[_rng.randi() % _ghosts.size()]
			g.happy = false
			g.happy = true


func _hop_wait() -> float:
	if not HOP_EVERY.has(TitleLife.style):
		return 0.0
	var every: Vector2 = HOP_EVERY[TitleLife.style]
	return _rng.randf_range(every.x, every.y)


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
		if at < 0 or gap == 0 or gap > 2:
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
	var typing := not _title_typer.done
	_title_typer.tick(delta)
	if typing or _acc_version != Access.version:   # (contraste élevé basculé dans les réglages : le titre suit)
		_acc_version = Access.version
		_title_layer.queue_redraw()
	_tick_queue(delta)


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
	Sketch.text(ci, version_text(), VERSION_POS, 16, Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
