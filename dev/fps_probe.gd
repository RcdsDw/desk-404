extends Node
## Sonde déterministe : combien de draw calls / primitives chaque nœud (et sa descendance) ajoute-t-il à l'image ? (Xvfb uniquement)

func _calls() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]


func _ready() -> void:
	Engine.max_fps = 0
	SaveManager.save_path = "user://test_save.json"
	var st := {"ee": {"m": 3.2, "e": 40}, "ee_lifetime": {"m": 4.0, "e": 40}, "levels": [20, 15, 12, 10, 8, 6, 4, 2], "souls_served": 400,
		"tk": 5, "se": 1, "equipment": {"moteur_vitesse": 3}, "skills": {}, "buy_amount": 10}
	if OS.get_cmdline_user_args().has("start"):
		st = {}
	Game.from_dict(st)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 80:
		await get_tree().process_frame
	var base := _calls()
	print("[probe] base: %d draw calls, %d primitives" % [base[0], base[1]])
	var rows: Array = []
	var nodes: Array = []
	_collect(main, nodes, 0)
	for n: CanvasItem in nodes:
		if not is_instance_valid(n) or not n.visible:
			continue
		n.visible = false
		for i in 3:
			await get_tree().process_frame
		var c := _calls()
		if is_instance_valid(n):
			n.visible = true
		rows.append([base[0] - c[0], base[1] - c[1], "%s %s" % [n.get_path(), n.get_script().get_global_name() if n.get_script() else n.get_class()]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(30, rows.size()):
		print("[probe] -%d calls -%d prim  %s" % [rows[i][0], rows[i][1], rows[i][2]])
	get_tree().quit()


func _collect(n: Node, out: Array, depth: int) -> void:
	if n is CanvasItem and depth > 0:
		out.append(n)
	if depth < 3:
		for c in n.get_children():
			_collect(c, out, depth + 1)
