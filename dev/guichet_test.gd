extends Node
## Guichet du 9 déc. 2026 : rythme à la main (âme suivante jouable vite), frappe à 60 car./s et clic qui la termine,
## jauge de la poire qui montre l'appui, âme qui parle (talking) et qui se fâche (anger, ronchonnements, merci du bout
## des lèvres), mots clés sans crochets dans la bulle, légendes des tampons (outil de dev, headless, sauvegarde isolée).

var problems := 0


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		problems += 1


func _hold(on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = on
	Input.parse_input_event(ev)


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _click() -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	return ev


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.souls_served = 5   # pas l'accueil de la première âme
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter = main._counter   # non typé : les nouveaux membres sont lus par get() (test rouge sans erreur de script)
	for i in 300:
		if counter.state == Counter.State.WAITING:
			break
		await get_tree().process_frame

	# --- 1. rythme à la main : temps réel entre le service et l'âme suivante jouable
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var t0 := Time.get_ticks_msec()
	counter._serve(1.0)
	while counter.state != Counter.State.WAITING and counter.state != Counter.State.STORY:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > 8000:
			break
	var gap := (Time.get_ticks_msec() - t0) / 1000.0
	print("rythme à la main : âme suivante jouable %.2f s après le service (d = %.2f)" % [gap, d])
	_check(gap <= 1.2 * d + 0.25, "âme suivante jouable en ~1,2·d s (%.2f s)" % gap)

	# --- 2. frappe à 60 car./s, clic sur la bulle = frappe terminée, l'âme parle pendant la frappe
	counter.state = Counter.State.WAITING
	counter._temp_t = 0.0
	counter._say("Une phrase assez longue pour que la frappe dure un bon moment, vraiment très longue, oui.")
	_check(is_equal_approx(counter._bubble_typer.cps, 60.0), "frappe des indices à 60 car./s (%.0f)" % counter._bubble_typer.cps)
	await _wait(0.4)
	_check(counter.spirit.talking, "SpiritView.talking vrai pendant la frappe")
	_check(counter._story_zone.visible, "la bulle en cours de frappe est cliquable")
	counter._on_story_zone_input(_click())
	_check(counter._bubble_typer.done, "un clic sur la bulle termine la frappe")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not counter.spirit.talking, "SpiritView.talking faux une fois la bulle écrite")

	# --- 3. mots clés : sans crochets dans la bulle, positions rouges
	counter._say("Le [[tube 7]] fuit.")
	_check(counter._bubble_text == "Le tube 7 fuit.", "bulle sans crochets (« %s »)" % counter._bubble_text)
	_check(counter._bubble_typer.text == "Le tube 7 fuit.", "frappe sur le texte sans crochets")
	_check(str(counter.get("_bubble_marks")) == "[[3, 9]]", "mots clés repérés %s" % str(counter.get("_bubble_marks")))

	# --- 4. jauge de la poire : elle montre l'appui
	_hold(true)
	await _wait(0.3)
	_check(float(counter.get("_gauge_k")) >= 0.9, "jauge pleine vite quand on appuie (%.2f)" % float(counter.get("_gauge_k")))
	_hold(false)
	await _wait(0.6)
	_check(float(counter.get("_gauge_k")) <= 0.1, "jauge redescend quand on lâche (%.2f)" % float(counter.get("_gauge_k")))
	counter.pear_intern.forced = 1
	Game.equipment["moteur_auto"] = 1
	Game.invalidate()
	await _wait(0.5)
	_check(float(counter.get("_gauge_k")) >= 0.99, "sous le stagiaire la jauge reste au max (%.2f)" % float(counter.get("_gauge_k")))
	counter.pear_intern.forced = -1
	Game.equipment.erase("moteur_auto")
	Game.invalidate()

	# --- 5. colère : nulle avant le retard, monte ensuite ; ronchonne ; merci du bout des lèvres
	counter.state = Counter.State.WAITING
	counter._wait_time = Counter.PATIENCE_TIME * 0.5
	await get_tree().process_frame
	_check(counter.spirit.anger == 0.0, "pas de colère à mi-patience (%.2f)" % counter.spirit.anger)
	counter._wait_time = Counter.PATIENCE_TIME * 1.4
	await get_tree().process_frame
	_check(counter.spirit.anger > 0.3, "colère quand l'âme est en retard (%.2f)" % counter.spirit.anger)
	counter._temp_t = 0.0
	counter.set("_grumble_t", 0.01)
	await _wait(0.1)
	var g1: Array = BanterData.GRUMBLE1
	_check(g1.has(counter._bubble_text), "elle ronchonne (grumble1) : « %s »" % counter._bubble_text)
	counter._temp_t = 0.0
	counter.set("_grumble_t", 0.01)
	await _wait(0.1)
	var g2: Array = BanterData.GRUMBLE2
	_check(g2.has(counter._bubble_text), "puis monte d'un cran (grumble2) : « %s »" % counter._bubble_text)
	counter._serve(1.0)
	var lt: Array = BanterData.LATE_THANKS
	_check(lt.has(counter._bubble_text), "servie après colère : merci du bout des lèvres « %s »" % counter._bubble_text)
	for i in 300:
		if counter.state == Counter.State.WAITING:
			break
		await get_tree().process_frame
	_check(counter.spirit.anger == 0.0, "l'âme suivante arrive calme")

	# --- 6. légendes des tampons
	Game.combo = 3
	Game.chain = 1
	Game.buff_left = 6.0
	Game.buff_mult_val = 2.0
	await _wait(0.3)
	var tcb: Control = counter.get("_tip_combo")
	var tch: Control = counter.get("_tip_chain")
	var tbf: Control = counter.get("_tip_buff")
	var tip_c: String = tcb.tooltip_text if tcb != null else ""
	var win := int(Game.stat("combo_window"))
	_check(tcb != null and tcb.visible and ("%d s" % win) in tip_c, "légende du Rythme avec %d s : « %s »" % [win, tip_c])
	_check(tch != null and tch.visible and tch.tooltip_text == FlavorData.STAMP_TIPS["affinite"], "légende de l'Affinité")
	_check(tbf != null and tbf.visible and "par 2" in tbf.tooltip_text, "légende de Restauré ×2 : « %s »" % (tbf.tooltip_text if tbf != null else ""))
	Game.combo = 1
	Game.chain = 0
	Game.buff_left = 0.0
	await _wait(0.3)
	_check(tcb != null and not tcb.visible and not tch.visible and not tbf.visible, "pas de légende sans tampon")

	# --- 7. mesure (pour le modèle d'économie) : cycle d'un joueur « parfait » à la main, de service en service. Il clique
	# l'âme dès qu'elle est posée (+0,3 s de réaction), lit l'indice 1 s, tient le tapis jusqu'à voir l'objet, le clique.
	var cycles: Array = []
	var last := -1
	for soul in 6:
		for i in 600:
			if counter.state == Counter.State.WAITING:
				break
			await get_tree().process_frame
		await _wait(0.3)
		counter._on_spirit_pressed()
		await _wait(1.0)
		var view: ItemView = null
		for k in 1200:
			for i in counter._belt_n:
				var v: ItemView = counter.belt_items[i]
				if v.item_id == counter.target_item and counter._belt_x[i] >= 0.0 and counter._belt_x[i] <= Counter.BELT_INNER.size.x - Counter.ITEM_W:
					view = v
			if view != null:
				break
			_hold(true)
			await get_tree().process_frame
		_hold(false)
		await _wait(0.3)
		if view == null:
			continue
		counter._on_item_pressed(view)
		var now := Time.get_ticks_msec()
		if last >= 0:
			cycles.append((now - last) / 1000.0)
		last = now
	var mean := 0.0
	for c: float in cycles:
		mean += c / maxf(cycles.size(), 1.0)
	print("cycle à la main (joueur parfait, vitesse %.0f px/s) : %s → moyenne %.2f s" % [Game.belt_max_speed(), str(cycles), mean])

	print("PROBLÈMES: ", problems)
	get_tree().quit()
