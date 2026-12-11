extends Node
## Mains Douces (headless) : une réparation dont tous les fragments ont été posés à la main sans faux pas rapporte 10 %
## de Poussière en plus par niveau. Un fragment lâché loin de sa place est un faux pas ; un simple clic sans le bouger
## n'en est pas un ; poser au clavier compte comme à la main ; un fragment posé par le stagiaire assembleur ne compte pas
## comme posé à la main. Les mêmes comptes servent à la prime d'Éther de l'Atelier (Game.repair_quality) : les faux pas
## la baissent, le stagiaire n'y compte pas.
## Lancer : godot --headless --path . res://dev/mains_douces_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _enter() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	return ev


## Un objet brisé arrive à l'Atelier ; attend que la vue ait ses fragments.
func _new_job(view: WorkshopView) -> bool:
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.3)
	Game.start_job(16, 4, 0, -1)   # tasse ébréchée : vaisselle, donc les fragments
	for i in 30:
		if view._frags.size() == 4 and view._state == WorkshopView.State.WORK:
			return true
		await _wait(0.1)
	return false


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)

	# 1) la règle : +10 % de Poussière par niveau, seulement pour une réparation « propre »
	Game.levels[Game.F_WORKSHOP] = 1
	Game.skills["mains_douces"] = 3
	Game.invalidate()
	var job := {"fragments": 4, "dossier": -1, "clean": true}
	var clean := Game.repair_pn_gain(job).to_float()
	job["clean"] = false
	var dirty := Game.repair_pn_gain(job).to_float()
	_check("Mains Douces 3 : ×1,3 de Poussière sans faux pas", absf(clean / dirty - 1.3) < 0.0001, "×%.3f" % (clean / dirty))
	job.erase("clean")
	_check("un travail sans la marque (sauvegarde d'avant) ne compte pas comme propre", is_equal_approx(Game.repair_pn_gain(job).to_float(), dirty))
	Game.start_job(16, 4, 0, -1)   # tasse ébréchée : vaisselle, donc les fragments
	_check("un travail neuf est propre", bool(Game.current_job["clean"]))
	Game.job_slip()
	_check("un faux pas le salit", not bool(Game.current_job["clean"]))
	_check("le faux pas est compté (il baisse la prime de l'Atelier)", int(Game.current_job.get("slips", 0)) == 1)
	Game.current_job = {}

	# 2) l'Atelier : lâcher loin, cliquer sans bouger, poser au clavier
	Game.ee_lifetime = BigNum.from_float(1.0)
	Game.jobs_done = 3
	Game.pn = BigNum.from_float(500.0)
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.5)
	var view: WorkshopView = null
	for c in main._overlays["Atelier"].get_children():
		if c is WorkshopView:
			view = c
	_check("vue de l'Atelier trouvée", view != null)
	if view == null:
		get_tree().quit(1)
		return
	main._open("Atelier")
	await _wait(0.4)

	_check("objet brisé à l'Atelier", await _new_job(view))
	var f = view._frags[0]
	view._grab(f.position + f.centroid)
	_check("un fragment saisi à la souris", view._drag == f)
	var away := view._grab_from + Vector2(70.0, 50.0)
	if away.distance_to(f.slot) <= WorkshopView.SNAP_DIST + 1.0:
		away = view._grab_from + Vector2(-70.0, 50.0)
	f.position = away
	view._release()
	_check("lâché loin de sa place : faux pas, plus de bonus", not bool(Game.current_job["clean"]) and not f.placed)

	_check("un autre objet brisé", await _new_job(view))
	f = view._frags[1]
	view._grab(f.position + f.centroid)
	view._release()
	_check("un clic sans bouger n'est pas un faux pas", bool(Game.current_job["clean"]) and view._drag == null)
	view.grab_focus()
	for k in 8:
		view._on_key(_enter())
	_check("au clavier : tous les fragments posés", bool(Game.current_job.get("assembled", false)),
			"%d posés" % int(Game.current_job.get("placed", 0)))
	_check("au clavier, c'est à la main : réparation propre", bool(Game.current_job["clean"]))
	var pn0 := Game.pn.to_float()
	var expected := Game.repair_pn_gain(Game.current_job).to_float()
	var sum: Array = []
	var cb := func(_j: Dictionary, s: Dictionary) -> void: sum.append(s)
	Game.repair_finished.connect(cb)
	for i in 200:
		if sum.size() > 0:
			break
		await _wait(0.1)
	Game.repair_finished.disconnect(cb)
	_check("réparation finie, propre, avec le bonus", sum.size() == 1 and bool(sum[0].get("clean", false))
			and absf((sum[0]["pn"] as BigNum).to_float() - expected) < 0.01)
	_check("faite à la main : la prime d'Éther de l'Atelier est versée", sum.size() == 1 and sum[0].get("ee") is BigNum
			and not (sum[0]["ee"] as BigNum).is_zero())
	_check("la Poussière gagnée est la bonne", Game.pn.to_float() > pn0 - Game.repair_pn_cost({"fragments": 4, "dossier": -1}).to_float())

	# 3) le stagiaire assembleur pose seul : ce n'est plus « à la main »
	_check("encore un objet brisé", await _new_job(view))
	Game.equipment["stagiaire_assembleur"] = 3
	Game.invalidate()
	Game.pn = BigNum.from_float(500.0)
	for i in 60:
		if int(Game.current_job.get("placed", 0)) >= 1:
			break
		await _wait(0.1)
	_check("le stagiaire a posé un fragment", int(Game.current_job.get("placed", 0)) >= 1)
	_check("un fragment posé par le stagiaire : pas de bonus Mains Douces", not bool(Game.current_job["clean"]))
	_check("ni compté comme fait à la main (prime de l'Atelier), ni comme un faux pas",
			int(Game.current_job.get("hand", -1)) == 0 and int(Game.current_job.get("slips", -1)) == 0)
	Game.equipment.erase("stagiaire_assembleur")
	Game.invalidate()

	Game.current_job = {}
	Game.job_cancelled.emit()
	main.queue_free()
	await _wait(0.2)
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
