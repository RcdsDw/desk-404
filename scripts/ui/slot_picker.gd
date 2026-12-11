class_name SlotPicker
extends Control
## Choix d'un emplacement de sauvegarde, pour charger une partie ou en commencer une nouvelle.
## Le registre des parties : une feuille sur une planchette à pince, une ligne par emplacement.

signal chosen(slot: int, new_game: bool)
signal cancelled

const CARD := Rect2(240.0, 112.0, 800.0, 508.0)                 # la feuille
const BOARD := Rect2(222.0, 84.0, 836.0, 554.0)                 # la planchette, qui dépasse autour
const CLIP_PATH := "res://art/ecrans/pince.png"
const CLIP_SIZE := Vector2(188.0, 92.0)                         # taille logique de l'image de la pince
const CLIP_BITE := 46.0                                         # la pince mord le haut de la feuille à cette hauteur de l'image
const TITLE_FS := 28
const TITLE_BASE := 78.0                                        # ligne de base du titre, depuis le haut de la feuille
const ROW_Y := 114.0
const ROW_STEP := 102.0
const ROW_SIZE := Vector2(580.0, 90.0)                          # une ligne : l'emplacement
const DEL_SIZE := Vector2(132.0, 56.0)                          # « Supprimer », à droite de sa ligne, sur la feuille (18 px sans réduction)
const BACK_SIZE := Vector2(320.0, 52.0)

var mode: String = "load"      # "load" ou "new"
var _rows: Array[PaperButton] = []
var _deletes: Array[PaperButton] = []
var _back: PaperButton
var _armed: String = ""
var _armed_until: int = 0
var _typer := Typewriter.new()
var _clip: Texture2D
var _acc_version: int = -1


func _init() -> void:
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	if ResourceLoader.exists(CLIP_PATH):
		_clip = load(CLIP_PATH) as Texture2D
	for i in SaveSlots.COUNT:
		var n := i + 1
		var row := PaperButton.new("Emplacement %d" % n)
		row.position = Vector2(CARD.position.x + 40.0, CARD.position.y + ROW_Y + i * ROW_STEP)
		row.custom_minimum_size = ROW_SIZE   # avant `size` : la taille ne descend jamais sous le minimum
		row.size = ROW_SIZE
		row.pressed.connect(func() -> void: _on_row(n))
		add_child(row)
		_rows.append(row)
		var del := PaperButton.new("Supprimer")
		del.font_size = 18
		del.danger = true
		del.position = Vector2(CARD.position.x + 640.0, CARD.position.y + ROW_Y + 16.0 + i * ROW_STEP)
		del.custom_minimum_size = DEL_SIZE
		del.size = DEL_SIZE
		del.pressed.connect(func() -> void: _on_delete(n))
		add_child(del)
		_deletes.append(del)
	_back = PaperButton.new("Retour")
	_back.position = Vector2(CARD.get_center().x - BACK_SIZE.x * 0.5, CARD.end.y - 76.0)   # centré sur la feuille
	_back.custom_minimum_size = BACK_SIZE
	_back.size = BACK_SIZE
	_back.pressed.connect(close)
	add_child(_back)


func title_text() -> String:
	return "Charger une partie" if mode == "load" else "Nouvelle partie"


func open(new_mode: String) -> void:
	mode = new_mode
	_armed = ""
	_refresh()
	visible = true
	_typer.start(title_text(), 0.12, 30.0, false)
	queue_redraw()
	Audio.sfx("paper")
	# clavier : premier emplacement utilisable, sinon « Retour »
	var first: PaperButton = _back
	for r in _rows:
		if not r.disabled:
			first = r
			break
	first.grab_focus.call_deferred()


func close() -> void:
	if visible:
		visible = false
		Audio.sfx("paper")   # le registre des parties se range, comme il s'est ouvert
		cancelled.emit()


func _refresh() -> void:
	for i in SaveSlots.COUNT:
		var n := i + 1
		var s := SaveSlots.summary(n)
		var row := _rows[i]
		var del := _deletes[i]
		row.size = ROW_SIZE
		if s["exists"]:
			var sub := "%s, %d âmes, %d dossiers sur %d, le %s" % [SaveSlots.format_playtime(s["playtime"]), s["souls"], s["dossiers"], DossiersData.DOSSIERS.size(), SaveSlots.format_date(s["saved_at"])]
			row.set_label("Emplacement %d" % n, sub)
			row.disabled = false
			del.visible = true
		else:
			row.set_label("Emplacement %d" % n, "Poste vacant")
			row.disabled = mode == "load"
			del.visible = false
		del.set_label("Supprimer")


func _on_row(n: int) -> void:
	var exists := SaveSlots.exists(n)
	if mode == "load":
		if exists:
			chosen.emit(n, false)
		return
	# nouvelle partie : écraser une partie existante demande une confirmation
	if exists and not (_armed == "new%d" % n and Time.get_ticks_msec() < _armed_until):
		_refresh()
		_armed = "new%d" % n
		_armed_until = Time.get_ticks_msec() + 3000
		_rows[n - 1].set_label("Écraser cette partie ?", "Clique encore pour confirmer")
		return
	chosen.emit(n, true)


func _on_delete(n: int) -> void:
	if _armed == "del%d" % n and Time.get_ticks_msec() < _armed_until:
		SaveSlots.delete(n)
		_armed = ""
		_refresh()
		_back.grab_focus.call_deferred()   # le bouton Supprimer vient de disparaître : le focus clavier ne se perd pas
		return
	_refresh()
	_armed = "del%d" % n
	_armed_until = Time.get_ticks_msec() + 3000
	_deletes[n - 1].set_label("Confirmer")


func _process(delta: float) -> void:
	if not visible:
		return
	if not _typer.done:
		_typer.tick(delta)
		queue_redraw()   # le titre s'écrit : une demi-seconde de redessin, puis plus rien
	if _acc_version != Access.version:   # contraste élevé basculé : la feuille se redessine
		_acc_version = Access.version
		queue_redraw()
	if _armed != "" and Time.get_ticks_msec() >= _armed_until:
		_armed = ""
		_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Sketch.SHADOW, 0.5))
	Sketch.rrect(self, BOARD, 18.0, Sketch.WOOD, Sketch.INK, Access.line_w(3.0))
	Sketch.rrect(self, CARD, 6.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.4))
	# titre tapé à la machine, centré sur sa largeur finale
	var full_w := Ui.title.get_string_size(title_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FS).x
	var x := CARD.get_center().x - full_w * 0.5
	var base := CARD.position.y + TITLE_BASE
	var typed := _typer.shown_text()
	Sketch.title(self, typed, Vector2(x, base), TITLE_FS, Access.ink_col)
	if not _typer.done and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.4:
		var w := Ui.title.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FS).x
		draw_rect(Rect2(x + w + 3.0, base - 21.0, 3.0, 24.0), Color(Sketch.INK, 0.6))
	Sketch.line(self, Vector2(CARD.position.x + 60.0, base + 16.0), Vector2(CARD.end.x - 60.0, base + 16.0), Color(Sketch.INK, 0.45), Access.line_w(2.0))
	if _clip != null:
		draw_texture_rect(_clip, Rect2(Vector2(CARD.get_center().x - CLIP_SIZE.x * 0.5, CARD.position.y - CLIP_BITE), CLIP_SIZE), false)
