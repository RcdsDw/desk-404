extends Node
## Mesure de l'attente de l'objet attendu (agent trappe, 12 déc. 2026 ; headless, sauvegarde isolée), dans le vrai jeu :
## le tapis tenu à sa vitesse maximale, chaque âme servie dès que son objet passe devant la pince. Pour chaque âme, le
## temps entre le moment où elle attend et le passage de son objet devant la pince ; image par image, le nombre d'objets
## en vue (cases qui touchent la bande x 0..découpe des objets). Le nombre d'âmes servies reste celui demandé (le tapis
## garde son nombre d'objets). Fonctionne sur le code d'avant le 12 déc. (sans TapisReplie) comme sur celui d'après.
## Lancer : godot --headless --fixed-fps 60 --path . res://dev/captures/trappe/attente.tscn -- <ouvert|replie> <âmes servies> <âmes mesurées>

const ItemFlight := preload("res://scripts/ui/item_flight.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := String(args[0]) if args.size() > 0 else "ouvert"
	var souls := int(args[1]) if args.size() > 1 else 0
	var count := int(args[2]) if args.size() > 2 else 300
	seed(2026 + souls)
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	PapierFold.settings_path = "user://test_settings_attente.cfg"
	PapierFold.reload_settings()
	Access.reduced_motion = false
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Game.from_dict({"souls_served": souls, "ee": "5.0|3", "ee_lifetime": "5.0|3", "events_fired": ["start"]})
	Game.levels[0] = 1   # le Guichet d'Accueil acheté : le registre peut se replier (même réglage partout)
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 3:
		await get_tree().process_frame
	SaveManager.set_process(false)
	Narrator.set_process(false)
	var counter: Counter = main._counter
	var fold: Node = null
	for ch in main.get_children():
		if ch is PapierFold:
			fold = ch
	Engine.time_scale = 8.0
	if mode == "replie" and fold != null:
		fold.call("_set_target", 1.0)
		for i in 120:
			await get_tree().process_frame
	counter.demo_hold = true
	var waits: Array[float] = []
	var seen_sum := 0.0
	var seen_frames := 0
	var clip_seen := 0.0
	var t := 0.0
	var t0 := -1.0
	var guard := 0
	while waits.size() < count and guard < 2000000:
		await get_tree().process_frame
		guard += 1
		var dt := get_process_delta_time()
		t += dt
		Game.souls_served = souls
		if counter.state != Counter.State.WAITING:
			t0 = -1.0
			continue
		if t0 < 0.0:
			t0 = t
		var clip := counter.belt_clip.size.x
		clip_seen = maxf(clip_seen, clip)
		var seen := 0
		var target: ItemView = null
		for i in counter._belt_n:
			var v := counter.belt_items[i]
			if not v.visible:
				continue
			var x := v.position.x
			if x + Counter.ITEM_W > 0.0 and x < clip:
				seen += 1
			if v.item_id == counter.target_item:
				target = v
		seen_sum += seen
		seen_frames += 1
		if target == null:
			continue
		var cx := counter.belt_clip.position.x + target.position.x + ItemFlight.grip_in(target).x
		var reach := maxf(Counter.ZONE_HALF, counter._belt_v * dt * 0.5)
		if absf(cx - Counter.ZONE_X) <= reach:
			waits.append(t - t0)
			counter.clue_level = 2
			counter._on_item_pressed(target)
			t0 = -1.0
	Engine.time_scale = 1.0
	var n := waits.size()
	var mean := 0.0
	for w in waits:
		mean += w
	mean /= maxf(n, 1)
	var var_sum := 0.0
	for w in waits:
		var_sum += (w - mean) * (w - mean)
	var sd := sqrt(var_sum / maxf(n - 1, 1))
	var sorted := waits.duplicate()
	sorted.sort()
	var med := float(sorted[n / 2]) if n > 0 else 0.0
	print("MESURE mode=%s âmes_servies=%d objets=%d âmes=%d attente_moyenne=%.3f s écart_type=%.3f s erreur_type=%.3f s médiane=%.3f s en_vue=%.3f découpe=%.1f vitesse=%.0f px/s zone=%.0f" % [
		mode, souls, counter._belt_n, n, mean, sd, sd / sqrt(maxf(n, 1)), med, seen_sum / maxf(seen_frames, 1), clip_seen,
		Game.belt_max_speed(), Counter.ZONE_X])
	SaveManager.delete_save()
	get_tree().quit()
