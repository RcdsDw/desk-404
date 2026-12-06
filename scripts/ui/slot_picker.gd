class_name SlotPicker
extends Control
## Choix d'un emplacement de sauvegarde, pour charger une partie ou en commencer une nouvelle.

signal chosen(slot: int, new_game: bool)
signal cancelled

const CARD := Rect2(240.0, 100.0, 800.0, 520.0)

var mode: String = "load"      # "load" ou "new"
var _rows: Array[PaperButton] = []
var _deletes: Array[PaperButton] = []
var _back: PaperButton
var _armed: String = ""
var _armed_until: int = 0


func _init() -> void:
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	for i in SaveSlots.COUNT:
		var n := i + 1
		var row := PaperButton.new("Emplacement %d" % n)
		row.position = Vector2(CARD.position.x + 40.0, CARD.position.y + 110.0 + i * 108.0)
		row.size = Vector2(580.0, 90.0)
		row.pressed.connect(func() -> void: _on_row(n))
		add_child(row)
		_rows.append(row)
		var del := PaperButton.new("Supprimer")
		del.font_size = 18
		del.danger = true
		del.position = Vector2(CARD.position.x + 640.0, CARD.position.y + 126.0 + i * 108.0)
		del.size = Vector2(120.0, 56.0)
		del.pressed.connect(func() -> void: _on_delete(n))
		add_child(del)
		_deletes.append(del)
	_back = PaperButton.new("Retour")
	_back.position = Vector2(CARD.position.x + 240.0, CARD.end.y - 76.0)
	_back.size = Vector2(320.0, 52.0)
	_back.pressed.connect(close)
	add_child(_back)


func open(new_mode: String) -> void:
	mode = new_mode
	_armed = ""
	_refresh()
	visible = true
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
		cancelled.emit()


func _refresh() -> void:
	for i in SaveSlots.COUNT:
		var n := i + 1
		var s := SaveSlots.summary(n)
		var row := _rows[i]
		var del := _deletes[i]
		row.size = Vector2(580.0, 90.0)
		if s["exists"]:
			var sub := "%s · %d âmes · %d/%d dossiers · %s" % [SaveSlots.format_playtime(s["playtime"]), s["souls"], s["dossiers"], DossiersData.DOSSIERS.size(), SaveSlots.format_date(s["saved_at"])]
			row.set_label("Emplacement %d" % n, sub)
			row.disabled = false
			del.visible = true
		else:
			row.set_label("Emplacement %d" % n, "Libre")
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


func _process(_delta: float) -> void:
	if not visible:
		return
	if _armed != "" and Time.get_ticks_msec() >= _armed_until:
		_armed = ""
		_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.10, 0.08, 0.55))
	Sketch.rrect(self, CARD, 16.0, Sketch.CREAM, Sketch.INK, 3.2, 190.0)
	var title := "Charger une partie" if mode == "load" else "Nouvelle partie : choisis un emplacement"
	Sketch.text_fit(self, title, CARD.get_center().x, CARD.position.y + 60.0, 28, CARD.size.x - 48.0, Sketch.INK, Ui.title)
	Sketch.line(self, Vector2(CARD.position.x + 60.0, CARD.position.y + 78.0), Vector2(CARD.end.x - 60.0, CARD.position.y + 78.0), Color(Sketch.INK, 0.5), 2.0, 191.0)
