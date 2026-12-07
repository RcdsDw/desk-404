extends Node
## Atelier (headless) : l'image agrandie de l'objet brisé n'est figée qu'après des images RÉELLEMENT dessinées.
## Régression : un objet qui se brisait pendant que la fenêtre n'était pas dessinée (jeu en arrière-plan sous Wayland,
## fenêtre réduite) restait invisible pendant toute la réparation, parce que le rendu était figé au bout de 4 tours
## de `_process`, avant la moindre image.
## Vérifie aussi : fragments sans fond clair (seulement le morceau d'image), en-tête de la colle selon l'état réel
## (consommation, ou colle à sec quand la Poussière manque) et longueur de la phrase de colle à sec.
## Lancer : godot --headless --path . res://dev/workshop_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_WORKSHOP] = 1
	Game.jobs_done = 3                          # pas la première réparation : l'Atelier ne s'ouvre pas tout seul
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

	# 1) l'objet se brise alors qu'aucune image n'est dessinée (fenêtre en arrière-plan) : le rendu ne doit pas se figer
	RenderingServer.render_loop_enabled = false
	Game.start_job(6, 4, 0, -1)
	await _wait(1.0)   # des dizaines de tours de `_process`, aucune image
	_check("fragments créés", view._frags.size() == 4, "fragments=%d" % view._frags.size())
	_check("image de l'objet en cours de rendu", view._sv != null and view._tex != null)
	_check("sans image dessinée, le rendu n'est pas figé", view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS,
			"mode=%d âge=%d" % [view._sv.render_target_update_mode, view._sv_age])

	# 2) les images reprennent : figé après SV_FRAMES images dessinées, pas avant
	for k in WorkshopView.SV_FRAMES - 1:
		view._on_frame_drawn()
	_check("pas encore figé avant la dernière image", view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	view._on_frame_drawn()
	_check("figé une fois l'objet dessiné", view._sv.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	# 3) à la réouverture de la vue, l'image est redessinée puis figée de nouveau
	main._open("Atelier")
	await _wait(0.2)
	_check("réouverture : rendu relancé", view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	for k in WorkshopView.SV_FRAMES:
		view._on_frame_drawn()
	_check("réouverture : figé de nouveau", view._sv.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	# 4) une nouvelle réparation, vue restée ouverte et fenêtre toujours sans image : même garantie
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.2)
	Game.start_job(12, 3, 1, -1)
	await _wait(1.0)
	_check("nouvel objet, vue ouverte, aucune image : rendu non figé", view._sv != null
			and view._sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	RenderingServer.render_loop_enabled = true

	# 5) un fragment n'est que son morceau d'image : pas de fond clair qui ferait une plaque sur l'établi
	var plain := 0
	for f in view._frags:
		for c in f.get_children():
			if c is Polygon2D and (c as Polygon2D).texture == null:
				plain += 1
	_check("fragments sans fond clair", plain == 0 and not view._frags.is_empty(), "%d polygone(s) sans image" % plain)

	# 6) en-tête du recollage selon l'état réel de la colle (même règle que Game._repair_funded)
	Game.current_job["assembled"] = true
	Game.current_job["progress"] = 0.37
	Game.pn = BigNum.from_float(500.0)
	var rich := WorkshopView.glue_header(Game.current_job)
	_check("Poussière suffisante : la colle consomme", WorkshopView.glue_funded(Game.current_job) and rich.contains("consomme"), rich)
	Game.pn = BigNum.from_float(0.0)
	var dry := WorkshopView.glue_header(Game.current_job)
	_check("Poussière insuffisante : colle à sec, rien n'est consommé", not WorkshopView.glue_funded(Game.current_job)
			and dry == WorkshopView.DRY_TEXT % Game.repair_pn_gain(Game.current_job).format() and not dry.contains("consomme"), dry)
	var dry_fs := CurrencyIcons.fit_size(WorkshopView.DRY_TEXT % "8.88e45", 16, WorkshopView.VIEW_SIZE.x - 48.0)
	_check("colle à sec : une ligne, 14 px au moins, même avec un grand nombre", dry_fs >= 14, "%d px" % dry_fs)
	Game.pn = BigNum.from_float(500.0)

	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
