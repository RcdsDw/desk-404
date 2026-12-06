class_name RecapView
extends Control
## Le récapitulatif des statistiques de service : consultable depuis le menu pause, et affiché à la fin du jeu.

signal closed(action: String)    # "close" ou "menu"

var mode: String = "pause"       # "pause" ou "end"

var _typer := Typewriter.new()
var _t: float = 0.0
var _rows: Array = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


## Lignes [libellé, valeur, remarque] calculées depuis l'état du jeu.
static func rows() -> Array:
	var m := Game.belt_distance / 100.0
	var dist := "%.1f m" % m if m < 1000.0 else "%.2f km" % (m / 1000.0)
	var corridors := int(m / 40.0)
	var souls_note := "Un début de carrière."
	if Game.souls_served >= 500:
		souls_note = "Plus personne ne compte, sauf le Service Qualité."
	elif Game.souls_served >= 50:
		souls_note = "La file ne désemplit pas. Elle n'a jamais désempli."
	var ending_text := "Pas encore choisie."
	if Game.ending == "door":
		ending_text = "La porte."
	elif Game.ending == "director":
		ending_text = "Le siège."
	return [
		["Temps de service", SaveSlots.format_playtime(Game.playtime), "Un stage à durée indéterminée, vu de près."],
		["Âmes accueillies", str(Game.souls_served), souls_note],
		["Objets restaurés", str(Game.jobs_done), "Recollés à la colle astrale, avec amour."],
		["Dossiers prioritaires", "%d / %d" % [Game.dossiers_done.size(), DossiersData.DOSSIERS.size()], "Chacun avait une vie. Ça se voyait sur la fiche."],
		["Éclats d'Éther gagnés", Game.ee_lifetime.format(), "Non remboursables, ni échangeables."],
		["Erreurs de guichet", str(Game.mistakes_total), "Aucune. Suspect." if Game.mistakes_total == 0 else "Le Service Qualité a tout noté. Tout."],
		["Plus long combo", "×%d" % maxi(Game.best_combo, 1), "Un rythme de tampon presque musical."],
		["Distance du tapis", dist, "Soit %d aller%s du couloir (40 m)." % [corridors, "s-retours" if corridors > 1 else "-retour"]],
		["Objets attrapés par le bras", str(Game.arm_grabs), "Il ne prend jamais de congés. Il n'en demande pas."],
		["Fantômes chatouillés", str(Game.tickles), "Ils ont tous fini par rire."],
		["Caresses au chat", str(Game.cat_pets), "Le chat n'a fait aucune déclaration."],
		["Curiosités trouvées", "%d / %d" % [Game.eggs_found.size(), maxi(FlavorData.EGGS.size(), 1)], "Il y en a d'autres. Probablement."],
		["Réincarnations et cycles", "%d · %d" % [Game.prestige_count, Game.cosmic_count], "Tout recommencer, mais avec de l'expérience."],
		["Ta fin", ending_text, "On peut toujours changer d'avis depuis le coffre." if Game.ending == "door" else ""],
	]


func open(new_mode: String = "pause") -> void:
	mode = new_mode
	_rows = rows()
	_t = 0.0
	_typer.start("Dossier de service" if mode == "pause" else "Fin de stage : le récapitulatif", 0.2, 26.0, true)
	for c in get_children():
		c.queue_free()
	var by := 660.0
	if mode == "end":
		var cont := PaperButton.new("Continuer à jouer")
		cont.position = Vector2(300.0, by)
		cont.size = Vector2(320.0, 48.0)
		cont.accent = true
		cont.pressed.connect(func() -> void: _finish("close"))
		add_child(cont)
		cont.grab_focus.call_deferred()
		var menu := PaperButton.new("Retour au menu")
		menu.position = Vector2(660.0, by)
		menu.size = Vector2(320.0, 48.0)
		menu.pressed.connect(func() -> void: _finish("menu"))
		add_child(menu)
	else:
		var close := PaperButton.new("Fermer")
		close.position = Vector2(480.0, by)
		close.size = Vector2(320.0, 48.0)
		close.accent = true
		close.pressed.connect(func() -> void: _finish("close"))
		add_child(close)
		close.grab_focus.call_deferred()
	visible = true
	Audio.sfx("paper")


func _finish(action: String) -> void:
	visible = false
	closed.emit(action)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and mode == "pause" and event.is_action_pressed("ui_cancel"):
		_finish("close")
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_typer.tick(delta)
	if _t < 3.0 or not _typer.done:   # apparition des lignes (≈ 2,5 s) puis page fixe : plus de redessin
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Sketch.PAPER)
	Sketch.rrect(self, Rect2(20.0, 16.0, 1240.0, 688.0), 16.0, Sketch.CREAM.lerp(Sketch.PAPER, 0.25), Sketch.INK, 3.0, 170.0)
	Sketch.title(self, _typer.shown_text(), Vector2(70.0, 80.0), 36, Sketch.INK)
	Sketch.line(self, Vector2(70.0, 98.0), Vector2(640.0, 98.0), Color(Sketch.INK, 0.5), 2.0, 171.0)
	var y := 142.0
	for i in _rows.size():
		var row: Array = _rows[i]
		var a := clampf((_t - 0.5 - i * 0.12) / 0.3, 0.0, 1.0)
		if a <= 0.0:
			break
		draw_string(Ui.body, Vector2(70.0, y), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, 360.0, 22, Color(Sketch.INK, a))
		draw_string(Ui.title, Vector2(380.0, y), String(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, 200.0, 22, Color(Sketch.INK, a))
		draw_string(Ui.hand, Vector2(620.0, y), String(row[2]), HORIZONTAL_ALIGNMENT_LEFT, 600.0, 21, Color(Access.accent_col, a))
		Sketch.line(self, Vector2(70.0, y + 9.0), Vector2(1210.0, y + 9.0), Color(Sketch.INK, 0.12 * a), 1.2, 180.0 + i, 0.5)
		y += 36.0
