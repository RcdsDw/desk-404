extends Node
## Le rythme du tapis à vitesse max (outil de dev, headless, sauvegarde isolée). Le guichet tourne seul : moteur au
## niveau 4 (220 px/s), entraînement automatique au maximum (la main du stagiaire tient la poire), bras de saisie, cornet
## acoustique pour que l'âme parle sans qu'on clique. Plusieurs minutes de jeu, temps avancé à la main par images de 1/60 s
## (l'arbre est en pause, le test fait tourner le guichet et ses Tweens) : le test ne dépend ni de la machine ni de sa
## charge. À chaque image on relève la vitesse du tapis : d'une image à l'autre, elle ne doit jamais varier plus que ne
## le permet un arrêt en douceur de la vitesse max en 0,25 s (smoothstep : pente maximale 1,5 × vmax / 0,25, soit
## ≈ 22 px/s par image à 220 px/s), que la pince prenne l'objet, le rate, le laisse glisser ou qu'il s'y brise.
## Phases : âmes au rythme normal ; âmes pressées (cafetière 4, Tubes : le geste de la pince ×0,4) ; bras peu fiable (les
## glissades, rares au niveau 8, deviennent courantes) ; Atelier ouvert (objets qui se brisent dans la pince, réparés
## aussitôt par le test) ; mouvements réduits (pas de course : on vérifie que tout marche, pas la douceur).
## Lancer : godot --headless --path . res://dev/tapis_rythme_test.tscn

const DT := 1.0 / 60.0
const EASE := 0.25     # la référence : arrêt en douceur de la vitesse max en 0,25 s
## Images de jeu calculées par image réelle : assez peu pour que l'image réelle dure toujours 1/60 s (le guichet de `main`
## lit encore get_process_delta_time()), assez pour que les minutes de jeu passent en quelques dizaines de secondes.
const STEPS_PER_FRAME := 8

var problems := 0
var _counter: Counter
var _vmax := 0.0
var _limit := 0.0


func _check(ok: bool, what: String) -> void:
	print(("ok     " if ok else "ÉCHEC  ") + what)
	if not ok:
		problems += 1


## Une image de jeu de 1/60 s : le guichet, puis ses Tweens (dans l'ordre du moteur : les nœuds, puis les Tweens).
func _step() -> void:
	_counter._process(DT)
	for tw: Tween in get_tree().get_processed_tweens():
		if tw.is_valid() and tw.is_running():
			tw.custom_step(DT)


func _setup(bras: int, cafetiere: int, tubes: int, atelier: int) -> void:
	Game.equipment = {"moteur_vitesse": 4, "moteur_auto": 5, "bras": bras, "oreille": 2, "cafetiere": cafetiere}
	Game.levels[Game.F_TUBES] = tubes
	Game.levels[Game.F_WORKSHOP] = atelier
	Game.invalidate()


## Une phase de `secs` secondes de jeu. Renvoie le relevé : variation maximale d'une image à l'autre, images au-delà du
## seuil, gestes de la pince par sorte, vitesse la plus basse, âmes servies.
func _run(label: String, secs: float, smooth: bool) -> Dictionary:
	var c := _counter
	var r := {"max": 0.0, "max_at": "", "over": 0, "frames": 0, "prise": 0, "brisé": 0, "glissade": 0, "vide": 0,
		"v_min": INF, "stops": 0, "served": Game.souls_served, "grabs": Game.arm_grabs, "back": 0, "stuck": 0.0, "passe": 0,
		"course": 0}
	var prev := c._belt_v
	var grabs := Game.arm_grabs
	var claw := c._arm_fg_claw != null
	var tried := c._arm_tried
	var kind := "libre"
	var since := 99.0            # temps depuis le début du dernier geste de la pince
	var falling := false
	var waiting_t := 0.0
	var n := int(round(secs / DT))
	for i in n:
		_step()
		r["frames"] = int(r["frames"]) + 1
		since += DT
		# un geste de la pince commence : de quelle sorte ?
		var claw_now := c._arm_fg_claw != null
		if claw_now and not claw:
			if Game.arm_grabs > grabs:
				kind = "brisé" if c.state == Counter.State.REPAIRING else "prise"
			else:
				kind = "vide" if c._arm_void else "glissade"
			r[kind] = int(r[kind]) + 1
			since = 0.0
			# mouvements réduits : pas de course, la pince se montre d'emblée sur sa cible
			if Access.reduced_motion and c._arm_w < 0.999:
				r["course"] = int(r["course"]) + 1
		# la pince décide sans bouger : elle laisse passer l'objet (trop au fond de la zone pour un geste en douceur)
		if c._arm_tried and not tried and not claw_now and Game.arm_grabs == grabs:
			r["passe"] = int(r["passe"]) + 1
		tried = c._arm_tried
		claw = claw_now
		grabs = Game.arm_grabs
		# l'objet qui a glissé retombe : il doit retrouver le tapis
		var fall_now := c._arm_fall != null and is_instance_valid(c._arm_fall)
		if falling and not fall_now:
			r["back"] = int(r["back"]) + 1
		falling = fall_now
		# objet brisé : il part à l'Atelier, le test le répare aussitôt (l'âme est servie, la suivante arrive)
		if c.state == Counter.State.REPAIRING and Game.has_job():
			Game._finish_repair()
		# une âme qui attend son objet sans fin : le guichet serait bloqué
		waiting_t = waiting_t + DT if c.state == Counter.State.WAITING else 0.0
		r["stuck"] = maxf(float(r["stuck"]), waiting_t)
		var v := c._belt_v
		if since < 2.0:
			r["v_min"] = minf(float(r["v_min"]), v)
		if v <= 0.0 and prev > 0.0:
			r["stops"] = int(r["stops"]) + 1
		var dv := absf(v - prev)
		if smooth and dv > float(r["max"]):
			r["max"] = dv
			r["max_at"] = "%.0f → %.0f px/s, %s, %.2f s après le début du geste" % [prev, v, kind, since]
		if smooth and dv > _limit:
			r["over"] = int(r["over"]) + 1
		prev = v
		if i % STEPS_PER_FRAME == STEPS_PER_FRAME - 1:
			await get_tree().process_frame
	r["served"] = Game.souls_served - int(r["served"])
	r["grabs"] = Game.arm_grabs - int(r["grabs"])
	print("       %s : %d images, %d âmes servies, gestes %d prises, %d brisés, %d glissades, %d dans le vide, %d objets laissés passer ; plus bas %.0f px/s ; %d arrêts" % [
		label, int(r["frames"]), int(r["served"]), int(r["prise"]), int(r["brisé"]), int(r["glissade"]), int(r["vide"]),
		int(r["passe"]), float(r["v_min"]) if float(r["v_min"]) < INF else _vmax, int(r["stops"])])
	if smooth:
		print("       %s : plus forte variation d'une image à l'autre %.1f px/s (%s) ; %d images au-delà de %.1f" % [
			label, float(r["max"]), String(r["max_at"]), int(r["over"]), _limit])
	return r


func _ready() -> void:
	Engine.time_scale = 1.0
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.souls_served = 100                     # ni accueil de la première âme, ni tapis du tout début
	var heard: Array[int] = []
	for d in range(100, 115):
		heard.append(d)
	Game.stories_heard = heard                  # aucun récit de dossier : personne pour cliquer
	SaveManager.set_process(false)
	# (graine fixe, mais les sons sont espacés en temps réel et tirent leur hauteur au hasard : d'une fois à l'autre, les
	# comptes varient de quelques unités ; les contrôles, eux, n'en dépendent pas)
	seed(404)
	# l'arbre en pause dès le départ : seul le test fait avancer le guichet, par images de 1/60 s
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE   # (sinon il hériterait du « toujours » du test)
	add_child(main)
	await get_tree().process_frame
	_counter = main._counter
	_setup(8, 0, 0, 0)
	_vmax = Game.belt_max_speed()
	_limit = 1.5 * _vmax / EASE * DT
	print("       seuil : %.1f px/s par image (arrêt en douceur de %.0f px/s en %.2f s, images de 1/60 s)" % [_limit, _vmax, EASE])
	# le tapis démarre (le moteur, pas la pince) : on attend qu'il soit à sa vitesse
	var t := 0.0
	while _counter._belt_v < _vmax * 0.995 and t < 5.0:
		_step()
		t += DT
	_check(_counter._belt_v >= _vmax * 0.995, "le stagiaire tient la poire : le tapis file à %.0f px/s" % _counter._belt_v)

	var r: Dictionary = await _run("rythme normal", 150.0, true)
	_check(int(r["prise"]) >= 20 and int(r["served"]) >= 20, "rythme normal : la pince sert les âmes (%d prises)" % int(r["prise"]))
	_check(int(r["over"]) == 0, "rythme normal : aucun à-coup (%.1f px/s au plus d'une image à l'autre, seuil %.1f)" % [float(r["max"]), _limit])
	_check(float(r["stuck"]) < 30.0, "rythme normal : aucune âme n'attend sans fin (%.0f s au plus)" % float(r["stuck"]))

	_setup(8, 4, 1, 0)
	r = await _run("âmes pressées", 60.0, true)
	_check(int(r["prise"]) >= 10, "âmes pressées : la pince sert les âmes (%d prises)" % int(r["prise"]))
	_check(int(r["over"]) == 0, "âmes pressées : aucun à-coup (%.1f px/s au plus, seuil %.1f)" % [float(r["max"]), _limit])

	_setup(1, 0, 0, 0)
	r = await _run("bras peu fiable", 150.0, true)
	_check(int(r["glissade"]) >= 3, "bras peu fiable : des objets glissent de la pince (%d)" % int(r["glissade"]))
	_check(int(r["back"]) >= int(r["glissade"]) - 1, "bras peu fiable : chaque objet qui glisse retombe sur le tapis (%d sur %d)" % [int(r["back"]), int(r["glissade"])])
	_check(int(r["over"]) == 0, "bras peu fiable : aucun à-coup, glissades comprises (%.1f px/s au plus, seuil %.1f)" % [float(r["max"]), _limit])
	_check(float(r["stuck"]) < 60.0, "bras peu fiable : aucune âme n'attend sans fin (%.0f s au plus)" % float(r["stuck"]))

	_setup(8, 0, 0, 1)
	r = await _run("Atelier ouvert", 150.0, true)
	_check(int(r["brisé"]) >= 2, "Atelier ouvert : des objets se brisent dans la pince (%d)" % int(r["brisé"]))
	_check(int(r["over"]) == 0, "Atelier ouvert : aucun à-coup, objets brisés compris (%.1f px/s au plus, seuil %.1f)" % [float(r["max"]), _limit])

	Access.reduced_motion = true
	_setup(3, 0, 0, 1)
	r = await _run("mouvements réduits", 90.0, false)
	_check(int(r["prise"]) + int(r["brisé"]) >= 5 and int(r["served"]) >= 5, "mouvements réduits : la pince sert les âmes (%d prises)" % (int(r["prise"]) + int(r["brisé"])))
	var gestes := int(r["prise"]) + int(r["brisé"]) + int(r["glissade"]) + int(r["vide"])
	_check(int(r["course"]) == 0, "mouvements réduits : pas de course, la pince se montre d'emblée sur sa cible (%d gestes sur %d)" % [gestes - int(r["course"]), gestes])
	_check(int(r["glissade"]) == 0 or int(r["back"]) >= int(r["glissade"]) - 1, "mouvements réduits : un objet qui glisse est de nouveau sur le tapis (%d sur %d)" % [int(r["back"]), int(r["glissade"])])
	_check(float(r["stuck"]) < 60.0, "mouvements réduits : aucune âme n'attend sans fin (%.0f s au plus)" % float(r["stuck"]))
	Access.reduced_motion = false
	var t2 := 0.0
	while _counter._belt_v < _vmax * 0.995 and t2 < 3.0:
		_step()
		t2 += DT
	_check(_counter._belt_v >= _vmax * 0.995, "à la fin, le tapis a repris sa vitesse (%.0f px/s)" % _counter._belt_v)

	print("PROBLÈMES: ", problems)
	get_tree().paused = false
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()
