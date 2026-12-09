extends Node
## Le papillon de nuit du guichet (headless) : il n'est là que la nuit, autour de la lampe ; un clic (ou Entrée) le fait
## suivre ; la lampe le rattrape si on repasse trop près ; à la fenêtre, il s'envole et la récompense est versée une
## seule fois par nuit ; il revient la nuit suivante.
## Lancer : godot --headless --path . res://dev/papillon_test.tscn

const DT := 1.0 / 60.0
var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


## Fait avancer le papillon de `secs` secondes, pas à pas (sans attendre de vraies images).
func _run(m: Moth, secs: float) -> void:
	for i in int(secs / DT):
		m.advance(DT)


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [20, 10, 0, 0, 0, 0, 0, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)
	var phase0 := Background.phase
	Moth.done_tonight = false
	var lamp: Vector2 = DecorData.LAMP
	var glass: Rect2 = DecorData.GLASS

	# 1) le jour : pas de papillon
	Background.phase = 0.2
	Background.night_k = 0.0
	var m := Moth.new()
	add_child(m)
	m.set_process(false)
	_run(m, 2.0)
	_check("le jour, pas de papillon", not m.is_active() and not m.visible)

	# 2) la nuit : il voltige autour de la lampe
	Background.phase = 0.72
	_run(m, 3.0)
	_check("la nuit, le papillon est là", m.is_active() and m.visible)
	var far := 0.0
	var moved := 0.0
	var prev := m.moth_pos
	for i in 240:
		m.advance(DT)
		far = maxf(far, m.moth_pos.distance_to(lamp))
		moved += m.moth_pos.distance_to(prev)
		prev = m.moth_pos
	_check("il tourne autour de la lampe", far < 95.0 and moved > 60.0, "écart max %.0f px, parcours %.0f px" % [far, moved])
	_check("il ne bloque pas le guichet (zone de clic petite)", m.hit_area().size.x <= 56.0 and m.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	# 3) la qualité : vite et sans se faire rattraper = 1 ; plus lent ou rattrapé = moins
	var q0 := Moth.quality(6.0, 0)
	_check("qualité : rapide et sans faute = 1", is_equal_approx(q0, 1.0), "%.2f" % q0)
	_check("qualité : plus lent = moins", Moth.quality(40.0, 0) < q0 and Moth.quality(40.0, 0) > 0.0)
	_check("qualité : rattrapé par la lampe = moins", Moth.quality(6.0, 2) < Moth.quality(6.0, 1) and Moth.quality(6.0, 1) < q0)
	_check("qualité bornée 0..1", Moth.quality(9999.0, 99) >= 0.0 and Moth.quality(0.0, 0) <= 1.0)

	# 4) on le prend, on l'emmène près de la lampe : la lampe le rattrape
	m.grab(false)
	_check("un clic : il suit", m.is_following())
	m.kb_target = Vector2(700.0, 300.0)
	_run(m, 3.0)
	_check("il suit le guide", m.moth_pos.distance_to(Vector2(700.0, 300.0)) < 60.0, "à %.0f px" % m.moth_pos.distance_to(Vector2(700.0, 300.0)))
	m.kb_target = lamp + Vector2(0.0, 10.0)
	_run(m, 4.0)
	_check("trop près de la lampe : elle le rattrape", not m.is_following() and m.caught == 1, "rattrapé %d fois" % m.caught)

	# 5) on le raccompagne à la fenêtre : il s'envole dehors, récompense versée une fois
	var ee0 := Game.ee.to_float()
	m._hit.grab_focus()                  # au clavier : il a le focus, Entrée le prend
	var enter := InputEventAction.new()
	enter.action = "ui_accept"
	enter.pressed = true
	m._hit.gui_input.emit(enter)
	_check("au clavier : focus puis Entrée, il suit", m.is_following() and m._hit.has_focus())
	m.kb_target = Vector2(450.0, 300.0)
	_run(m, 2.0)
	m.kb_target = glass.get_center()
	_run(m, 8.0)
	_check("à la fenêtre, il s'envole", Moth.done_tonight and not m.is_active(), "état %s" % m.state_name())
	var gained := Game.ee.to_float() - ee0
	_check("récompense versée", gained > 0.0, "+%.1f" % gained)
	_check("la qualité tient compte de la lampe", m.last_quality > 0.0 and m.last_quality < 1.0, "%.2f" % m.last_quality)
	_run(m, 6.0)
	_check("un seul papillon par nuit", not m.is_active() and absf(Game.ee.to_float() - ee0 - gained) < 0.001)
	m.grab(false)
	_check("plus rien à attraper cette nuit", not m.is_following())

	# 6) la nuit suivante, il revient (et marche quelle que soit la durée de la nuit)
	Background.phase = 0.2
	_run(m, 2.0)
	_check("le jour revient : il n'est pas là", not m.is_active())
	Background.phase = 0.72
	_run(m, 3.0)
	_check("la nuit suivante, il revient", m.is_active() and not Moth.done_tonight)

	# 7) mouvements réduits : trajectoire calme (moins de chemin parcouru)
	Access.reduced_motion = true
	var calm := 0.0
	prev = m.moth_pos
	for i in 240:
		m.advance(DT)
		calm += m.moth_pos.distance_to(prev)
		prev = m.moth_pos
	Access.reduced_motion = false
	_check("mouvements réduits : plus calme", calm < moved * 0.7, "%.0f px contre %.0f" % [calm, moved])

	# 8) à la souris : un clic sur lui et il suit
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var was_following := m.is_following()
	m._hit.gui_input.emit(click)
	_check("un clic sur lui : il suit", not was_following and m.is_following())

	Background.phase = phase0
	Moth.done_tonight = false
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
