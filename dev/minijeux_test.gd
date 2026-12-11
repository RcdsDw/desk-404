extends Node
## Mini-jeux de la Direction et des Archives (headless) : un signe arrive au guichet toutes les 15 âmes servies (jamais sur
## un minuteur), la fiche des Archives et les formulaires de la Direction en alternance ; pas joués, ils s'empilent (trois de
## chaque au plus) ; un clic sur une pile ouvre l'écran ; plus rien sur les lignes des étages. Une partie simulée donne une
## qualité 0..1 ; la récompense est versée.
## - Formulaires : tamponner chaque feuille au passage sous le tampon. Juste = qualité haute ; tamponner au hasard = basse.
## - Fiche égarée : tiroirs classés par ordre alphabétique. Recherche par moitiés = peu d'essais = qualité haute.
## Lancer : godot --headless --path . res://dev/minijeux_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _click(c: Control) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = c.size * 0.5
	c._gui_input(ev)


func _serve(n: int) -> void:
	for k in n:
		Game.soul_served.emit(BigNum.from_float(1.0), {})


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)

	# 1) déclenchement : rien avant l'achat des étages ; un signe au guichet toutes les SIGN_EVERY âmes, en alternance ; pas
	#    joués, ils s'empilent (SIGN_MAX de chaque) ; plus rien sur les lignes des étages
	var signs: MinigameSigns = main.get_node("MinigameSigns")
	var fiche: Control = signs.pile("fiche")
	var forms_pile: Control = signs.pile("formulaires")
	var row: FloorRow = main._rows[Game.F_DIRECTION]
	var arow: FloorRow = main._rows[Game.F_ARCHIVES]
	_check("plus de signe sur les lignes des étages", row.get("_sign") == null and arow.get("_sign") == null
			and not row.has_signal("minigame_requested") and not arow.has_signal("minigame_requested"))
	_check("les deux piles sont sur la façade du guichet, au-dessus de la plaque", fiche != null and forms_pile != null
			and fiche.position == MinigameSigns.rect_of("fiche").position and MinigameSigns.rect_of("fiche").end.y <= 484.0
			and MinigameSigns.rect_of("formulaires").end.y <= 484.0 and MinigameSigns.rect_of("fiche").position.y >= 447.0
			and not MinigameSigns.rect_of("fiche").intersects(MinigameSigns.rect_of("formulaires")))
	_serve(Game.SIGN_EVERY + 2)
	_check("étages non achetés : pas de signe", Game.minigame_signs.is_empty() and not fiche.visible and not forms_pile.visible)
	Game.levels[Game.F_DIRECTION] = 1
	Game.levels[Game.F_ARCHIVES] = 1
	Game.invalidate()
	_serve(Game.SIGN_EVERY - 1)
	_check("pas encore de signe à %d âmes" % (Game.SIGN_EVERY - 1), Game.minigame_signs.is_empty())
	await _wait(5.0)
	_check("jamais sur un minuteur", Game.minigame_signs.is_empty())
	_serve(1)
	var first: String = Game.minigame_signs[0] if not Game.minigame_signs.is_empty() else ""
	_check("un signe après %d âmes, au guichet" % Game.SIGN_EVERY, Game.minigame_signs.size() == 1 and signs.pile(first) != null
			and signs.pile(first).visible)
	_serve(Game.SIGN_EVERY)
	_check("le suivant est de l'autre sorte (alternance)", Game.minigame_signs.size() == 2 and Game.minigame_signs[1] != first
			and fiche.visible and forms_pile.visible)
	_serve(Game.SIGN_EVERY * 6)
	_check("pas joués, ils s'empilent : trois de chaque au plus", Game.signs_of("fiche") == Game.SIGN_MAX
			and Game.signs_of("formulaires") == Game.SIGN_MAX and Game.minigame_signs.size() == 2 * Game.SIGN_MAX)
	_check("une feuille par signe sur chaque pile", int(fiche.get("n")) == Game.SIGN_MAX and int(forms_pile.get("n")) == Game.SIGN_MAX)
	Game.levels[Game.F_ARCHIVES] = 0
	Game.minigame_signs.assign(["fiche"])
	Game.minigame_signs_changed.emit()
	_serve(Game.SIGN_EVERY * 3)
	_check("un seul étage : ses signes seulement (formulaires)", Game.signs_of("fiche") == 1 and Game.signs_of("formulaires") == 3)
	Game.levels[Game.F_ARCHIVES] = 1
	_click(forms_pile)
	await _wait(0.3)
	_check("un clic sur la pile ouvre les formulaires", main._overlays["Formulaires"].visible)
	_check("le signe joué s'en va, les autres attendent", Game.signs_of("formulaires") == 2 and int(forms_pile.get("n")) == 2
			and forms_pile.visible)

	# 2) formulaires : partie juste (on tamponne quand la feuille est sous le tampon)
	var forms: FormsView = null
	for c in main._overlays["Formulaires"].get_children():
		if c is FormsView:
			forms = c
	_check("vue des formulaires trouvée", forms != null)
	if forms == null:
		get_tree().quit(1)
		return
	forms.set_process(false)   # la partie est simulée pas à pas
	forms.start()
	var ee0 := Game.ee.copy()
	var t := 0.0
	while not forms.finished and t < 60.0:
		forms.step(1.0 / 120.0)
		t += 1.0 / 120.0
		var near := forms.nearest_open()
		if near >= 0 and absf(forms.forms[near]["x"] - FormsView.TARGET_X) < 3.0:
			forms.press()
	_check("partie de formulaires entre 20 et 40 s", t >= 20.0 and t <= 40.0, "%.1f s" % t)
	_check("partie juste : qualité haute", forms.quality >= 0.9, "q=%.2f" % forms.quality)
	_check("récompense versée (formulaires)", Game.ee.cmp(ee0) > 0 and not (forms.reward["ee"] as BigNum).is_zero(),
			"%s → %s" % [ee0.format(), Game.ee.format()])
	_check("phrase de fin", forms.outcome_line() != "")
	# partie au hasard : on tamponne sans arrêt
	forms.start()
	t = 0.0
	while not forms.finished and t < 60.0:
		forms.step(1.0 / 30.0)
		t += 1.0 / 30.0
		forms.press()
	_check("tamponner au hasard : qualité basse", forms.quality < 0.35, "q=%.2f" % forms.quality)
	# personne ne tamponne : qualité nulle, rien de cassé
	forms.start()
	t = 0.0
	while not forms.finished and t < 60.0:
		forms.step(1.0 / 30.0)
		t += 1.0 / 30.0
	_check("sans tampon : qualité nulle", forms.quality == 0.0, "q=%.2f" % forms.quality)
	main._overlays["Formulaires"].hide_now()

	# 3) fiche égarée : ouverture par la pile des Archives, puis recherche par moitiés
	_click(fiche)
	await _wait(0.3)
	_check("un clic ouvre la fiche égarée", main._overlays["Fiche"].visible)
	_check("dernière fiche jouée : la pile disparaît", Game.signs_of("fiche") == 0 and not fiche.visible)
	var arch: ArchiveView = null
	for c in main._overlays["Fiche"].get_children():
		if c is ArchiveView:
			arch = c
	_check("vue des archives trouvée", arch != null)
	if arch == null:
		get_tree().quit(1)
		return
	var best_tries := 99
	for sd in 6:
		arch.start(sd)
		var lo := 0
		var hi := ArchiveView.DRAWERS - 1
		while not arch.finished and arch.tries < 30:
			var mid := (lo + hi) / 2
			arch.open_drawer(mid)
			if arch.finished:
				break
			var rng: Array = arch.drawer_range(mid)
			if arch.target_name.naturalnocasecmp_to(String(rng[0])) < 0:
				hi = mid - 1
			else:
				lo = mid + 1
		best_tries = mini(best_tries, arch.tries)
		_check("recherche par moitiés (graine %d) : trouvée en %d essais au plus" % [sd, ArchiveView.FAIR_TRIES], arch.finished and arch.tries <= ArchiveView.FAIR_TRIES, "essais=%d" % arch.tries)
		_check("recherche par moitiés (graine %d) : qualité pleine" % sd, arch.quality >= 0.99, "q=%.2f" % arch.quality)
	var ee1 := Game.ee.copy()
	arch.start(3)
	for i in ArchiveView.DRAWERS:   # tiroir par tiroir, dans l'ordre inverse : beaucoup d'essais
		arch.open_drawer(ArchiveView.DRAWERS - 1 - i)
		if arch.finished:
			break
	_check("ordre de la fiche cachée cohérent", arch.target_drawer >= 0 and arch.target_drawer < ArchiveView.DRAWERS)
	var slow_q := arch.quality
	_check("plus d'essais, qualité moindre", arch.tries <= ArchiveView.FAIR_TRIES or slow_q < 0.99, "essais=%d q=%.2f" % [arch.tries, slow_q])
	_check("récompense versée (fiche)", Game.ee.cmp(ee1) > 0 and not (arch.reward["ee"] as BigNum).is_zero())
	_check("un tiroir rouvert ne compte pas deux fois", true)
	arch.start(4)
	arch.open_drawer(0 if arch.target_drawer != 0 else 1)
	var tr := arch.tries
	arch.open_drawer(0 if arch.target_drawer != 0 else 1)
	_check("tiroir déjà ouvert : pas d'essai de plus", arch.tries == tr, "essais %d → %d" % [tr, arch.tries])
	# tiroirs triés : la fin d'un tiroir précède le début du suivant
	var sorted := true
	for i in ArchiveView.DRAWERS - 1:
		if String(arch.drawer_range(i)[1]).naturalnocasecmp_to(String(arch.drawer_range(i + 1)[0])) >= 0:
			sorted = false
	_check("tiroirs classés par ordre alphabétique", sorted)

	# 4) clavier : la vue prend le focus et Entrée ouvre le tiroir sous l'anneau
	main._overlays["Fiche"].hide_now()
	main._open("Fiche")
	await _wait(0.4)
	arch.start(5)
	var down := InputEventKey.new()
	down.keycode = KEY_RIGHT
	down.physical_keycode = KEY_RIGHT
	down.pressed = true
	arch._gui_input(down)   # 1re touche : l'anneau s'affiche
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	arch._gui_input(enter)
	_check("clavier : Entrée ouvre un tiroir", arch.tries == 1, "essais=%d" % arch.tries)
	main._overlays["Fiche"].hide_now()
	main._open("Formulaires")
	await _wait(0.4)
	forms.start()
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	var n0 := forms.presses
	forms._gui_input(space)
	_check("clavier : Espace tamponne", forms.presses == n0 + 1)

	# 5) phrases de fin : deux lignes au plus dans leur cadre (jamais coupées)
	for q in [1.0, 0.6, 0.2, 0.0]:
		forms.quality = q
		var w := Ui.body.get_string_size(forms.outcome_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_check("phrase des formulaires (q=%.1f) sur deux lignes" % q, w < 2.0 * (FormsView.RESULT.size.x - 36.0) * 0.92, "%.0f px" % w)
	for q in [1.0, 0.7, 0.3]:
		arch.quality = q
		var w := Ui.body.get_string_size(arch.outcome_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_check("phrase de la fiche (q=%.1f) sur deux lignes" % q, w < 2.0 * (ArchiveView.RESULT.size.x - 36.0) * 0.92, "%.0f px" % w)
	# 6) récompense : la Pâte s'affiche aussi si le point de jonction en verse un jour
	_check("montant : Éther seul", FormsView.reward_text({"ee": BigNum.from_float(1200.0), "pn": BigNum.zero()}) == "{ee} 1.2K",
			FormsView.reward_text({"ee": BigNum.from_float(1200.0), "pn": BigNum.zero()}))
	_check("montant : Éther et Pâte", FormsView.reward_text({"ee": BigNum.from_float(1200.0), "pn": BigNum.from_float(3.0)}).contains("{pn} 3"))
	# 7) mouvements réduits : la cadence ralentit un peu, la partie reste courte
	Access.reduced_motion = true
	forms.start()
	t = 0.0
	while not forms.finished and t < 60.0:
		forms.step(1.0 / 60.0)
		t += 1.0 / 60.0
	Access.reduced_motion = false
	_check("mouvements réduits : partie un peu plus lente, 40 s au plus", t > 23.0 and t <= 40.0, "%.1f s" % t)

	print("PROBLÈMES: ", _fails)
	main.queue_free()
	await _wait(0.6)   # les sons de fin de partie se terminent avant de quitter
	get_tree().quit(1 if _fails > 0 else 0)
