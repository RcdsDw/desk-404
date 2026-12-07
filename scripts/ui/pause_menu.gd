class_name PauseMenu
extends Control
## Menu pause : reprendre, sauvegarder, réglages, statistiques, menu principal, quitter.
## Le guichet fait une pause café : le menu est une pancarte émaillée pendue à un clou, par-dessus le jeu assombri.
## Met le jeu en pause ; le menu, lui, continue de tourner (process_mode ALWAYS).

signal settings_requested
signal stats_requested
signal menu_requested
signal quit_requested

const CARD := Rect2(430.0, 104.0, 420.0, 548.0)
const TITLE_TEXT := "Pause café"
const TITLE_FS := 36
const TITLE_BASE := 84.0                 # ligne de base du titre, depuis le haut de la pancarte
const MUG_PATH := "res://art/ecrans/tasse.png"
const MUG_SIZE := Vector2(104.0, 124.0) * 0.62    # la tasse, à gauche du titre
const MUG_GAP := 12.0
const HANG_PATH := "res://art/ecrans/pancarte.png"
const HANG_SIZE := Vector2(440.0, 112.0)          # clou, ficelle, œillets
const HANG_EDGE := 76.0                           # dans cette image, le haut de la pancarte passe à cette hauteur
const BUTTONS_Y := 124.0
const BTN_H := 54.0
const NOTE_BASE := 528.0
## Le mot du bas, tiré au hasard à chaque ouverture.
const NOTES := [
	"Les âmes patientent. Elles ont l'éternité.",
	"Le temps s'est arrêté. Ça lui arrive.",
	"Le tampon refroidit. Il l'a bien mérité.",
	"La file n'avance plus. Elle ne se plaint pas.",
	"Cinq minutes. C'est écrit sur le formulaire.",
]
const SAVED_NOTE := "Sauvegardé. C'est tamponné."

var _resume: PaperButton
var _save: PaperButton
var _settings: PaperButton
var _stats: PaperButton
var _to_menu: PaperButton
var _quit: PaperButton
var _armed: String = ""
var _armed_until: int = 0
var _saved_until: int = 0
var _typer := Typewriter.new()
var _note: String = NOTES[0]
var _mug: Texture2D
var _hang: Texture2D
var _acc_version: int = -1


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_typer.finish()


func _ready() -> void:
	if ResourceLoader.exists(MUG_PATH):
		_mug = load(MUG_PATH) as Texture2D
	if ResourceLoader.exists(HANG_PATH):
		_hang = load(HANG_PATH) as Texture2D
	var y := CARD.position.y + BUTTONS_Y
	_resume = _add("Reprendre", y, true)
	_resume.pressed.connect(close)
	_save = _add("Sauvegarder", y + 62.0)
	_save.pressed.connect(_on_save)
	_settings = _add("Réglages", y + 124.0)   # le même mot que le titre de l'écran qu'il ouvre
	_settings.pressed.connect(func() -> void: settings_requested.emit())
	_stats = _add("Statistiques", y + 186.0)
	_stats.pressed.connect(func() -> void: stats_requested.emit())
	_to_menu = _add("Menu principal", y + 262.0)
	_to_menu.pressed.connect(func() -> void: _confirm("menu", _to_menu, menu_requested))
	_quit = _add("Quitter le jeu", y + 324.0)
	_quit.danger = true
	_quit.pressed.connect(func() -> void: _confirm("quit", _quit, quit_requested))


func _add(label: String, y: float, accent: bool = false) -> PaperButton:
	var b := PaperButton.new(label)
	b.position = Vector2(CARD.position.x + 40.0, y)
	b.custom_minimum_size = Vector2(CARD.size.x - 80.0, BTN_H)   # avant `size` : la taille ne descend jamais sous le minimum
	b.size = b.custom_minimum_size
	b.accent = accent
	add_child(b)
	return b


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	_disarm()
	_saved_until = 0
	_note = NOTES[randi() % NOTES.size()]
	_typer.start(TITLE_TEXT, 0.1, 30.0, false)
	queue_redraw()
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
func _confirm(id: String, btn: PaperButton, sig: Signal) -> void:
	if _armed == id and Time.get_ticks_msec() < _armed_until:
		_disarm()
		sig.emit()
		return
	_disarm()
	_armed = id
	_armed_until = Time.get_ticks_msec() + 3000
	btn.set_label("Sûr ? Clique encore", "Ta partie est sauvegardée d'abord")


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


func _process(delta: float) -> void:
	if not visible:
		return
	if not _typer.done:
		_typer.tick(delta)
		queue_redraw()   # le titre s'écrit : un tiers de seconde de redessin, puis plus rien
	if _acc_version != Access.version:   # contraste élevé basculé : la pancarte se redessine
		_acc_version = Access.version
		queue_redraw()
	if _armed != "" and Time.get_ticks_msec() >= _armed_until:
		_disarm()
	if _saved_until != 0 and Time.get_ticks_msec() >= _saved_until:
		_saved_until = 0
		queue_redraw()   # « Sauvegardé » redevient le mot du bas


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Sketch.SHADOW, 0.5))
	# la pancarte : plaque crème, filet brique (comme la plaque du guichet)
	Sketch.rrect(self, CARD, 16.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(3.0))
	Sketch.rrect(self, CARD.grow(-8.0), 9.0, Sketch.CLEAR, Sketch.STAMP, 2.0, 1.0, false)
	if _hang != null:
		draw_texture_rect(_hang, Rect2(Vector2(CARD.get_center().x - HANG_SIZE.x * 0.5, CARD.position.y - HANG_EDGE), HANG_SIZE), false)
	# en-tête : la tasse qui fume, puis le titre tapé à la machine ; l'ensemble est centré sur sa largeur finale
	var full_w := Ui.title.get_string_size(TITLE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FS).x
	var mug_w := (MUG_SIZE.x + MUG_GAP) if _mug != null else 0.0
	var x := CARD.get_center().x - (mug_w + full_w) * 0.5
	var base := CARD.position.y + TITLE_BASE
	if _mug != null:
		draw_texture_rect(_mug, Rect2(Vector2(x, base + 10.0 - MUG_SIZE.y), MUG_SIZE), false)
	var typed := _typer.shown_text()
	Sketch.title(self, typed, Vector2(x + mug_w, base), TITLE_FS, Access.ink_col)
	if not _typer.done and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4:
		var w := Ui.title.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FS).x
		draw_rect(Rect2(x + mug_w + w + 3.0, base - 27.0, 3.0, 30.0), Color(Sketch.INK, 0.6))
	Sketch.line(self, Vector2(CARD.position.x + 60.0, base + 20.0), Vector2(CARD.end.x - 60.0, base + 20.0), Color(Sketch.INK, 0.45), Access.line_w(2.0))
	var msg := SAVED_NOTE if Time.get_ticks_msec() < _saved_until else _note
	Sketch.text_fit(self, msg, CARD.get_center().x, CARD.position.y + NOTE_BASE, 24, CARD.size.x - 48.0, Access.accent_col, Ui.hand)
