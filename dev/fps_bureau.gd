extends Node
## Fluidité du bureau sur une vraie machine : le vrai jeu dans le pire cas du bureau (toutes les marques des étages
## posées, une équipe de stagiaires toujours au travail, des reçus qui arrivent et qu'on tamponne : voir
## `bureau_pire_cas.gd`), trente secondes de jour puis trente secondes de nuit. Écrit dans la console et dans
## `user://fps_bureau.txt` : images par seconde moyennes, les 1 % d'images les plus lentes, la pire image, le nombre
## d'images (de jour, de nuit, en tout) ; par image, en moyenne : le temps des scripts et des dessins (de process_frame
## à la fin des _draw), le temps de rendu (processeur, carte) et les appels de dessin 2D ; avec la machine et les
## réglages du rendu. Se ferme seule.
## Muet (bus Master coupé, aucun réglage enregistré) ; sauvegarde isolée, effacée à la fin : la partie du joueur n'est
## pas touchée. Le plafond d'images et la synchronisation verticale du jeu sont gardés : c'est ce que le joueur voit.
## Lancer : godot --path . res://dev/fps_bureau.tscn
##   -- off=1   : marques, stagiaires et reçus éteints (pour comparer) ; off=marques, off=stagiaires, off=recus (ou
##                plusieurs, séparés par des virgules) : seulement ceux-là
##   -- libre=1 : sans plafond d'images ni synchronisation verticale (pour voir la marge)
##   -- duree=N : N secondes de mesure en tout au lieu de 60 (moitié de jour, moitié de nuit)
##   -- replie=1 : le registre replié (12 déc. 2026) : le coin de la pièce se voit, avec ses décos d'étage

const OUT := "user://fps_bureau.txt"
const SAVE := "user://fps_bureau_save.json"
const WARMUP := 3.0      # chargement des images, premiers dessins : pas mesuré
const DAY := 0.25        # phases imposées du cycle (Background.forced_phase)
const NIGHT := 0.75
const PireCas := preload("res://dev/bureau_pire_cas.gd")

var _master: int = 0
var _frame_t0: int = 0       # début de l'image en cours (signal process_frame), en µs
var _work_us: float = 0.0    # scripts et dessins de la dernière image finie, en µs (voir `_process`)


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var off_arg := String(args.get("off", "0"))
	var off_marks := off_arg == "1" or off_arg.contains("marques")
	var off_crew := off_arg == "1" or off_arg.contains("stagiaires")
	var off_tray := off_arg == "1" or off_arg.contains("recus")
	var free := String(args.get("libre", "0")) == "1"
	var total := maxf(float(args.get("duree", "60")), 2.0)
	var fold := String(args.get("replie", "0")) == "1"
	# garde-fou : quoi qu'il arrive, la scène se ferme
	get_tree().create_timer(WARMUP + total + 30.0).timeout.connect(get_tree().quit)

	SaveManager.save_path = SAVE
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	_master = maxi(AudioServer.get_bus_index("Master"), 0)
	AudioServer.set_bus_mute(_master, true)
	var reduced_was := Access.reduced_motion
	Access.reduced_motion = false   # sans l'enregistrer : le pire cas, c'est quand tout bouge
	if free:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Background.decor_progress = not off_marks
	OfficeCrew.enabled = not off_crew
	ReceiptTray.enabled = not off_tray
	Background.forced_phase = DAY
	Game.from_dict(PireCas.state())
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var drv := PireCas.new()
	drv.name = "PireCasBureau"
	main.add_child(drv)
	var folded := fold and _fold_registre(main)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# l'horloge des scripts et des dessins : ce nœud passe le dernier de chaque image (`_process`)
	process_priority = 1000000
	get_tree().process_frame.connect(_frame_begins)

	await _wait(WARMUP)
	var marks := _marks_shown(main)
	var day := await _measure(total * 0.5)
	Background.forced_phase = NIGHT
	await _wait(1.0)   # la nuit tombe d'un coup : la pièce prend sa teinte avant la mesure
	var night := await _measure(total * 0.5)
	# (un tableau Packed se copie : on le remplit avant de le ranger dans le dictionnaire)
	var both := PackedFloat64Array()
	both.append_array(day["t"])
	both.append_array(night["t"])
	var all := {"t": both}
	for key: String in ["work", "cpu", "gpu", "calls", "crew"]:
		all[key] = float(day[key]) + float(night[key])
	all["work_max"] = maxf(float(day["work_max"]), float(night["work_max"]))

	var on: Array[String] = []
	var offs: Array[String] = []
	for e: Array in [[off_marks, "toutes les marques", "marques"], [off_crew, "une équipe de stagiaires toujours au travail", "stagiaires"],
			[off_tray, "des reçus tamponnés sans cesse", "reçus"]]:
		if bool(e[0]):
			offs.append(String(e[2]))
		else:
			on.append(String(e[1]))
	var what := ", ".join(on)
	if not offs.is_empty():
		what += ("" if on.is_empty() else " ; ") + ", ".join(offs) + " ÉTEINTS"
	if fold:
		what += " ; registre replié, coin visible" if folded and Background.corner_shown else " ; registre replié DEMANDÉ, PAS OBTENU"
	var lines: Array[String] = []
	lines.append("Desk 404 : fluidité du bureau, pire cas (%s) | %s" % [what, Time.get_datetime_string_from_system(false, true)])
	lines.append("Machine : %s %s | processeur %s | carte %s (%s) | pilote %s" % [OS.get_name(), OS.get_version(),
		OS.get_processor_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
		RenderingServer.get_current_rendering_driver_name()])
	lines.append("Réglages : fenêtre %s, écran %.0f Hz | qualité du dessin %d, rendu logiciel %s, couches cuites %s | plafond %s, synchro verticale %s" % [
		str(DisplayServer.window_get_size()), DisplayServer.screen_get_refresh_rate(), Sketch.detail,
		"oui" if Sketch.software_render else "non", "oui" if Sketch.bake_static else "non",
		("%d images/s" % Engine.max_fps) if Engine.max_fps > 0 else "aucun",
		"non" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "oui"])
	lines.append(_line("Jour", day))
	lines.append(_line("Nuit", night))
	lines.append(_line("En tout", all))
	lines.append("Pendant la mesure : %d marques posées (7 au plus dans la pièce, 8 dans le coin), une équipe au travail %d %% des images (%d poses de marques), %d reçus tamponnés" % [
		marks, roundi(100.0 * float(all["crew"]) / maxf(float((all["t"] as PackedFloat64Array).size()), 1.0)), drv.placements, drv.stamps])
	var text := "\n".join(lines)
	print(text)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	if f != null:
		f.store_string(text + "\n")
		f.close()
		print("Écrit dans ", ProjectSettings.globalize_path(OUT))

	Access.reduced_motion = reduced_was
	Background.forced_phase = -1.0
	main.queue_free()
	await get_tree().process_frame
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _frame_begins() -> void:
	_frame_t0 = Time.get_ticks_usec()


## Ce nœud passe le dernier de l'image (priorité la plus haute) : son appel différé est rangé après ceux des autres
## nœuds, donc après leurs _draw (un `queue_redraw` est un appel différé). (`Performance.TIME_PROCESS` ne convient pas :
## c'est le plus long traitement de la seconde écoulée, pas celui de chaque image.)
func _process(_delta: float) -> void:
	_frame_ends.call_deferred()


func _frame_ends() -> void:
	_work_us = float(Time.get_ticks_usec() - _frame_t0)


## Mesure `sec` secondes d'images : la durée de chacune (ms), et les sommes des temps de scripts et dessins, de rendu,
## et des appels de dessin 2D.
func _measure(sec: float) -> Dictionary:
	var times := PackedFloat64Array()
	var work := 0.0
	var work_max := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var calls := 0.0
	var crew := 0.0   # images avec une équipe de stagiaires au travail
	var vp := get_viewport().get_viewport_rid()
	var t0 := Time.get_ticks_usec()
	var last := t0
	while float(last - t0) < sec * 1.0e6:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
		work += _work_us / 1000.0
		work_max = maxf(work_max, _work_us / 1000.0)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		calls += float(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		if OfficeCrew.busy():
			crew += 1.0
		if not AudioServer.is_bus_mute(_master):
			AudioServer.set_bus_mute(_master, true)
	return {"t": times, "work": work, "work_max": work_max, "cpu": cpu, "gpu": gpu, "calls": calls, "crew": crew}


## Une ligne du rapport : images par seconde moyennes, les 1 % d'images les plus lentes (moyenne de leurs durées,
## en images par seconde), la pire image, le nombre d'images ; puis, par image en moyenne, les scripts et dessins, le
## rendu et les appels de dessin 2D.
static func _line(label: String, m: Dictionary) -> String:
	var t: PackedFloat64Array = m["t"]
	var n := t.size()
	if n == 0:
		return "%-8s: aucune image" % label
	var sum := 0.0
	for v in t:
		sum += v
	var sorted := t.duplicate()
	sorted.sort()
	var k := maxi(1, ceili(float(n) * 0.01))
	var slow := 0.0
	for i in k:
		slow += sorted[n - 1 - i]
	slow /= float(k)
	var s := "%-8s: %.1f images/s en moyenne | 1 %% les plus lentes : %.1f images/s (%.1f ms) | pire image : %.1f ms | %d images" % [
		label, float(n) / (sum / 1000.0), 1000.0 / slow, slow, sorted[n - 1], n]
	s += " | par image : scripts et dessins %.2f ms (au pire %.1f ms), rendu %.2f ms (processeur)" % [float(m["work"]) / n,
		float(m["work_max"]), float(m["cpu"]) / n]
	if float(m["gpu"]) > 0.0:
		s += ", %.2f ms (carte)" % (float(m["gpu"]) / n)
	s += ", %.0f appels de dessin" % (float(m["calls"]) / n)
	return s


## Replie le registre (le coin de la pièce se voit). La fenêtre est sur l'écran du joueur : sa souris ne doit pas le
## rappeler, le registre n'écoute donc plus les événements (sans position de souris, ni bord ni languette ne comptent).
static func _fold_registre(main: Node) -> bool:
	for n: Node in main.find_children("*", "PapierFold", true, false):
		var f := n as PapierFold
		f.set_process_input(false)
		f._open_t = PapierFold.MIN_OPEN
		f._set_target(1.0)
		return true
	return false


## Les marques des étages visibles dans la pièce.
static func _marks_shown(main: Node) -> int:
	var n := 0
	for fm: Node in main.find_children("*", "FloorMarks", true, false):
		for name: String in (fm as FloorMarks)._nodes:
			if ((fm as FloorMarks)._nodes[name] as CanvasItem).visible:
				n += 1
	return n
