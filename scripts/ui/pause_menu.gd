class_name PauseMenu
extends Control
## Menu pause (touche Échap) : reprendre, sauvegarder, paramètres, statistiques, menu principal, quitter.
## Met le jeu en pause ; le menu, lui, continue de tourner (process_mode ALWAYS).

signal settings_requested
signal stats_requested
signal menu_requested
signal quit_requested

const CARD := Rect2(430.0, 90.0, 420.0, 540.0)

var _resume: PaperButton
var _save: PaperButton
var _settings: PaperButton
var _stats: PaperButton
var _to_menu: PaperButton
var _quit: PaperButton
var _armed: String = ""
var _armed_until: int = 0
var _saved_until: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var y := CARD.position.y + 96.0
	_resume = _add("Reprendre", y, true)
	_resume.pressed.connect(close)
	_save = _add("Sauvegarder", y + 64.0)
	_save.pressed.connect(_on_save)
	_settings = _add("Paramètres", y + 128.0)
	_settings.pressed.connect(func() -> void: settings_requested.emit())
	_stats = _add("Statistiques", y + 192.0)
	_stats.pressed.connect(func() -> void: stats_requested.emit())
	_to_menu = _add("Menu principal", y + 272.0)
	_to_menu.pressed.connect(func() -> void: _confirm("menu", _to_menu, "Menu principal", menu_requested))
	_quit = _add("Quitter le jeu", y + 336.0)
	_quit.danger = true
	_quit.pressed.connect(func() -> void: _confirm("quit", _quit, "Quitter le jeu", quit_requested))


func _add(label: String, y: float, accent: bool = false) -> PaperButton:
	var b := PaperButton.new(label)
	b.position = Vector2(CARD.position.x + 40.0, y)
	b.size = Vector2(CARD.size.x - 80.0, 54.0)
	b.accent = accent
	add_child(b)
	return b


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	_disarm()
	_resume.grab_focus()   # Entrée reprend la partie
	Audio.sfx("paper")
	Audio.duck(true)


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	_disarm()
	Audio.sfx("paper")
	Audio.duck(false)


## Affiche à nouveau le menu (après un sous-écran) sans toucher à la pause.
func show_again() -> void:
	visible = true
	_resume.grab_focus.call_deferred()   # le focus clavier s'est perdu quand le menu a été masqué


func hide_keep_paused() -> void:
	visible = false


func _on_save() -> void:
	SaveManager.save_game()
	_saved_until = Time.get_ticks_msec() + 2000
	queue_redraw()
	Audio.sfx("stamp")


## Action destructrice en deux temps : un premier clic arme le bouton, un second dans les 3 s confirme.
func _confirm(id: String, btn: PaperButton, label: String, sig: Signal) -> void:
	if _armed == id and Time.get_ticks_msec() < _armed_until:
		_disarm()
		sig.emit()
		return
	_disarm()
	_armed = id
	_armed_until = Time.get_ticks_msec() + 3000
	btn.set_label("Sûr ? Clique encore", "La partie est sauvegardée d'abord")


func _disarm() -> void:
	_armed = ""
	_to_menu.set_label("Menu principal")
	_quit.set_label("Quitter le jeu")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not CARD.has_point(event.position):
		close()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	if _armed != "" and Time.get_ticks_msec() >= _armed_until:
		_disarm()
	if _saved_until != 0 and Time.get_ticks_msec() >= _saved_until:
		_saved_until = 0
		queue_redraw()   # le message « Sauvegardé. » redevient la phrase d'attente


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.10, 0.08, 0.55))
	Sketch.rrect(self, CARD, 16.0, Sketch.CREAM, Sketch.INK, 3.2, 160.0)
	Sketch.title(self, "Pause", Vector2(CARD.position.x, CARD.position.y + 56.0), 36, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x)
	Sketch.line(self, Vector2(CARD.position.x + 60.0, CARD.position.y + 70.0), Vector2(CARD.end.x - 60.0, CARD.position.y + 70.0), Color(Sketch.INK, 0.5), 2.0, 161.0)
	var msg := "Sauvegardé." if Time.get_ticks_msec() < _saved_until else "Le temps s'est arrêté. Ça lui arrive."
	Sketch.text_fit(self, msg, CARD.get_center().x, CARD.end.y - 22.0, 22, CARD.size.x - 32.0, Access.accent_col, Ui.hand)
