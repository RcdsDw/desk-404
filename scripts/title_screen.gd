extends Control
## Écran titre : continuer, nouvelle partie, charger une partie, paramètres, quitter.

const VERSION := "0.1.0"

var _title_typer := Typewriter.new()
var _sub_typer := Typewriter.new()
var _title_layer: DrawLayer
var _continue: PaperButton
var _picker: SlotPicker
var _settings: Overlay
var _ghost: SpiritView
var _busy: bool = false
var _tickles: int = 0


func _ready() -> void:
	Access.ensure_loaded()
	var bg := Background.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(AmbientFx.new())

	# un petit guichet pour l'ambiance : bureau et plaque
	var desk := DrawLayer.new(func(ci: CanvasItem) -> void:
		Sketch.rrect(ci, Rect2(40.0, 430.0, 800.0, 112.0), 14.0, Sketch.WOOD, Sketch.INK, 3.0, 21.0)
		Sketch.rrect(ci, Rect2(30.0, 418.0, 820.0, 26.0), 10.0, Sketch.WOOD_LIGHT, Sketch.INK, 3.0, 22.0)
		Sketch.rrect(ci, Rect2(340.0, 484.0, 200.0, 42.0), 8.0, Sketch.CREAM, Sketch.INK, 2.5, 23.0)
		Sketch.title(ci, "GUICHET 404", Vector2(340.0, 512.0), 21, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, 200.0))
	desk.size = Vector2(880.0, 720.0)
	add_child(desk)

	_ghost = SpiritView.new()
	_ghost.setup(randi() % 4, randi() % SpiritView.BODY_COUNT, randi() % SpiritView.EYE_COUNT, randi() % SpiritView.ACCESSORY_COUNT, randf() * 100.0)
	_ghost.position = Vector2(310.0, 150.0)
	_ghost.happy = true
	_ghost.pressed.connect(_on_ghost_pressed)
	add_child(_ghost)

	_title_layer = DrawLayer.new(_paint_title)
	_title_layer.size = Vector2(1280.0, 720.0)
	add_child(_title_layer)
	_title_typer.start("DESK 404", 0.4, 12.0, true)
	_sub_typer.start("Le Bureau des Objets Trouvés de l'Au-Delà", 1.4, 30.0, false)

	_build_menu()
	_picker = SlotPicker.new()
	_picker.chosen.connect(_start)
	add_child(_picker)
	_settings = Overlay.new().setup("Paramètres", OptionsView.new())
	_settings.position = Vector2(200.0, 0.0)
	add_child(_settings)
	_settings.closed.connect(func() -> void: Audio.duck(false))
	Audio.start_music()


func _build_menu() -> void:
	var x := 920.0
	var y := 130.0
	var last := SaveSlots.last_slot()
	_continue = PaperButton.new("Continuer")
	_continue.accent = true
	if last > 0:
		var s := SaveSlots.summary(last)
		_continue.set_label("Continuer", "Emplacement %d · %s · %d âmes" % [last, SaveSlots.format_playtime(s["playtime"]), s["souls"]])
	else:
		_continue.set_label("Continuer", "Aucune partie")
		_continue.disabled = true
	_continue.pressed.connect(func() -> void: _start(last, false))
	_add_button(_continue, x, y, 76.0)
	var new_btn := PaperButton.new("Nouvelle partie")
	new_btn.pressed.connect(func() -> void: _on_new())
	_add_button(new_btn, x, y + 96.0)
	var load_btn := PaperButton.new("Charger une partie")
	load_btn.pressed.connect(func() -> void: _picker.open("load"))
	load_btn.disabled = SaveSlots.first_free() == 1 and SaveSlots.COUNT > 0 and not _any_save()
	_add_button(load_btn, x, y + 168.0)
	var settings_btn := PaperButton.new("Paramètres")
	settings_btn.pressed.connect(func() -> void:
		_settings.open()
		Audio.duck(true))
	_add_button(settings_btn, x, y + 240.0)
	var quit_btn := PaperButton.new("Quitter")
	quit_btn.danger = true
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	_add_button(quit_btn, x, y + 330.0)
	# clavier : le premier bouton utile a le focus (Entrée), Tab passe aux suivants
	(new_btn if _continue.disabled else _continue).grab_focus.call_deferred()


func _add_button(b: PaperButton, x: float, y: float, h: float = 58.0) -> void:
	b.position = Vector2(x, y)
	b.size = Vector2(320.0, h)
	add_child(b)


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
	SaveManager.start_slot(slot, new_game)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, Access.dur(0.45))
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file("res://scenes/main.tscn"))


func _on_ghost_pressed() -> void:
	_tickles += 1
	Audio.sfx("giggle")
	if _tickles % 3 == 0:
		_float(String(BanterData.tickle_line(randi())), _ghost.position + Vector2(120.0, 20.0))


func _float(text: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_override("font", Ui.body)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Sketch.INK)
	label.add_theme_color_override("font_outline_color", Sketch.CREAM)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var tw := create_tween()
	if not Access.reduced_motion:
		tw.tween_property(label, "position:y", pos.y - 50.0, 2.0)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 2.0).set_delay(0.8)
	tw.tween_callback(label.queue_free)


func _process(delta: float) -> void:
	_title_typer.tick(delta)
	_sub_typer.tick(delta)
	if not _title_typer.done or not _sub_typer.done:
		_title_layer.queue_redraw()


func _paint_title(ci: CanvasItem) -> void:
	var typed := _title_typer.shown_text()
	Sketch.title(ci, typed, Vector2(60.0, 120.0), 96, Sketch.INK)
	if not _title_typer.done and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4:
		var w := Ui.title.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		ci.draw_rect(Rect2(66.0 + w, 52.0, 6.0, 80.0), Color(Sketch.INK, 0.6))
	Sketch.title(ci, _sub_typer.shown_text(), Vector2(64.0, 164.0), 24, Access.soft_col)
	Sketch.text(ci, "v%s" % VERSION, Vector2(1180.0, 700.0), 16, Access.soft_col)
