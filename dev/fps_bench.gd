extends Node
## Banc de FPS RÉEL (pixels compris) : à lancer sous Xvfb avec le rendu logiciel, JAMAIS sur l'écran du joueur.
## Usage : Xvfb :99 -screen 0 1280x720x24 & ; DISPLAY=:99 godot --path . res://dev/fps_bench.tscn -- [quality=2] [bake=0] > log
## Mesure le temps réel de N images par scénario (max_fps = 0), avec le chemin de démarrage normal (détection du rendu logiciel).

var _scen: Array = []


func _rich_state() -> Dictionary:
	var done: Array = []
	for i in 12:
		done.append(100 + i)
	return {
		"ee": {"m": 3.2, "e": 40}, "ee_lifetime": {"m": 4.0, "e": 40}, "pn": {"m": 5.0, "e": 6},
		"levels": [20, 15, 12, 10, 8, 6, 4, 2], "souls_served": 400, "jobs_done": 12, "dossiers_done": done,
		"tk": 5, "se": 1, "equipment": {"moteur_vitesse": 3, "roulements": 2, "oreille": 2, "bras": 2, "chaise": 1},
		"skills": {}, "buy_amount": 10,
	}


func _ready() -> void:
	Engine.max_fps = 0
	SaveManager.save_path = "user://test_save.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("quality="):
			Sketch.apply_quality(int(a.substr(8)))
		elif a == "bake=0":
			Sketch.bake_static = false
		elif a == "soft=0":
			Sketch.software_render = false
			Sketch.redraw_interval = 0.0
	print("[bench] GPU=%s soft=%s detail=%d bake=%s" % [RenderingServer.get_video_adapter_name(), Sketch.software_render, Sketch.detail, Sketch.bake_static])
	await _scenario("A début de partie", {}, "")
	await _scenario("B belle partie", _rich_state(), "")
	for k in ["Atelier", "Registre", "Réglages"]:
		await _scenario("C écran " + k, _rich_state(), k)
	get_tree().quit()


func _scenario(name: String, state: Dictionary, open_key: String) -> void:
	Game.from_dict(state)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().process_frame
	if open_key != "":
		if not main._overlays.has(open_key):
			main.queue_free()
			await get_tree().process_frame
			return
		main._open(open_key)
		for i in 30:
			await get_tree().process_frame
	var n := 120
	var worst := 0.0
	var proc := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, float(now - last))
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		last = now
	var dt := float(last - t0) / 1.0e6
	print("[bench] %-24s %5.1f FPS (%.1f ms/image, pire %.1f ms) | _process+_draw %.1f ms | draw calls %d, primitives %d" % [name, n / dt, dt / n * 1000.0, worst / 1000.0, proc / n * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	main.queue_free()
	await get_tree().process_frame
