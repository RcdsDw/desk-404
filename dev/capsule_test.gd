extends Node
## Capsules de remerciement (étage Tubes, headless) : rien sans l'étage ; la première tombe 45 s après l'achat, les
## suivantes toutes les 2 à 4 min (plus souvent avec Courrier Express) ; ouverte à temps, elle vaut une minute de
## production (plus avec Gratitude), et une sur quatre contient aussi de la Poussière avec le dossier de Tobias ; elle
## repart au bout de 10 s ; rien ne tombe pendant un récit, sous un écran ouvert, en pause ni hors ligne. Au guichet : elle
## tombe du plafond (ou apparaît à sa place en mouvement réduit), son ombre ne se montre qu'une fois posée, un clic l'ouvre.
## Lancer : godot --headless --path . res://dev/capsule_test.tscn

var _fails: int = 0
var _dropped: int = 0
var _missed: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Fait avancer les capsules de `seconds` secondes simulées, par pas d'une seconde (sans attendre en vrai).
func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 1e-6:
		Game._tick_capsule(1.0)
		t += 1.0


## Une partie neuve avec les étages 0 à 3 (jusqu'aux Tubes) achetés.
func _with_tubes(extra: Dictionary = {}) -> void:
	var d := {"levels": [10, 5, 3, 1, 0, 0, 0, 0], "ee": BigNum.from_float(100.0).to_save()}
	d.merge(extra, true)
	Game.from_dict(d)
	Game.capsule_hold = false


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.capsule_dropped.connect(func() -> void: _dropped += 1)
	Game.capsule_missed.connect(func() -> void: _missed += 1)
	_test_timing()
	_test_value()
	await _test_freeze()
	await _test_counter()
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


# 1) quand elles tombent, combien de temps elles restent
func _test_timing() -> void:
	Game.from_dict({"ee": BigNum.from_float(1.0e12).to_save()})
	Game.capsule_hold = false
	_dropped = 0
	_missed = 0
	_run(900.0)
	_check("sans l'étage Tubes, aucune capsule", _dropped == 0 and not Game.capsule_live)
	for i in 4:
		Game.buy(i, 1)
	_check("étage Tubes acheté", Game.levels[Game.F_TUBES] == 1)
	_check("la première capsule est prévue 45 s après l'achat", is_equal_approx(Game.capsule_wait, Game.CAPSULE_FIRST),
			"%.1f s" % Game.capsule_wait)
	_run(Game.CAPSULE_FIRST - 1.0)
	_check("rien avant", _dropped == 0)
	_run(1.0)
	_check("elle tombe à 45 s", _dropped == 1 and Game.capsule_live)
	_run(Game.CAPSULE_LIFE - 1.0)
	_check("elle attend encore à 9 s", Game.capsule_live and _missed == 0)
	_run(1.0)
	_check("elle repart au bout de 10 s", not Game.capsule_live and _missed == 1)
	_check("la suivante dans 2 à 4 min", Game.capsule_wait > Game.CAPSULE_MIN - 1.5 and Game.capsule_wait <= Game.CAPSULE_MAX,
			"%.0f s" % Game.capsule_wait)
	# fréquence : 2 à 4 min ; Courrier Express (+15 % par niveau)
	var lo := INF
	var hi := -INF
	for k in 400:
		var v := Game.capsule_interval()
		lo = minf(lo, v)
		hi = maxf(hi, v)
	_check("intervalle de 2 à 4 min", lo >= Game.CAPSULE_MIN and hi <= Game.CAPSULE_MAX and hi - lo > 90.0, "%.0f à %.0f s" % [lo, hi])
	Game.skills["courrier_express"] = 5
	Game.invalidate()
	var rate := pow(1.15, 5)
	var lo2 := INF
	var hi2 := -INF
	for k in 400:
		var v := Game.capsule_interval()
		lo2 = minf(lo2, v)
		hi2 = maxf(hi2, v)
	_check("Courrier Express 5 : 15 %% plus souvent par niveau (×%.2f)" % rate,
			lo2 >= Game.CAPSULE_MIN / rate - 0.01 and hi2 <= Game.CAPSULE_MAX / rate + 0.01, "%.0f à %.0f s" % [lo2, hi2])
	# une capsule ouverte : la suivante est tirée
	Game.capsule_wait = 0.5
	_run(1.0)
	var got := Game.open_capsule()
	_check("ouverte à temps : elle rapporte", not got.is_empty() and not Game.capsule_live and Game.capsule_wait > 0.0)
	_check("une capsule ne s'ouvre qu'une fois", Game.open_capsule().is_empty())


# 2) ce qu'elles valent : une minute de production, Gratitude, pourboires du dossier de Tobias
func _test_value() -> void:
	_with_tubes()
	Game._prod_frame = -1
	var prod := Game.total_prod().to_float()
	Game.capsule_wait = 0.5
	_run(1.0)
	var ee0 := Game.ee.to_float()
	var got := Game.open_capsule()
	var gain := (got["ee"] as BigNum).to_float()
	_check("elle vaut 60 s de production", absf(gain - prod * Game.CAPSULE_SECONDS) <= prod * 0.01,
			"%.1f pour %.1f EE/s" % [gain, prod])
	_check("les Éclats sont ajoutés au stock", absf(Game.ee.to_float() - ee0 - gain) <= maxf(gain, 1.0) * 0.001)
	_check("sans le dossier de Tobias, pas de Poussière", (got["pn"] as BigNum).is_zero())
	_check("la première ouverte déclenche sa note de service", "first_capsule" in Game.events_fired)
	_with_tubes({"skills": {"gratitude": 2}})
	Game._prod_frame = -1
	prod = Game.total_prod().to_float()
	Game.capsule_wait = 0.5
	_run(1.0)
	gain = (Game.open_capsule()["ee"] as BigNum).to_float()
	_check("Gratitude 2 : +50 % par niveau (2 min de production)", absf(gain - prod * 120.0) <= prod * 0.01, "%.1f" % gain)
	# dossier de Tobias (112) : une capsule sur quatre contient aussi de la Poussière
	_with_tubes({"dossiers_done": [112]})
	var with_dust := 0
	var dust := 0.0
	for k in 12:
		Game.capsule_wait = 0.5
		_run(1.0)
		var g := Game.open_capsule()
		if not (g["pn"] as BigNum).is_zero():
			with_dust += 1
			dust = (g["pn"] as BigNum).to_float()
	_check("dossier de Tobias : 3 capsules sur 12 contiennent de la Poussière", with_dust == 3, "%d" % with_dust)
	_check("le pourboire vaut CAPSULE_PN × le multiplicateur de Poussière", is_equal_approx(dust, Game.CAPSULE_PN * Game.pn_mult()),
			"%.1f" % dust)


# 3) ce qui les retient : récit d'un dossier, écran ouvert, pause, et rien hors ligne
func _test_freeze() -> void:
	_with_tubes()
	Game.capsule_wait = 30.0
	Game.story_reading = true
	_run(120.0)
	_check("pendant un récit, le compte à rebours s'arrête", is_equal_approx(Game.capsule_wait, 30.0) and not Game.capsule_live)
	Game.story_reading = false
	Game.capsule_hold = true
	_run(120.0)
	_check("guichet caché par un écran : rien ne tombe", is_equal_approx(Game.capsule_wait, 30.0) and not Game.capsule_live)
	Game.capsule_hold = false
	Game.capsule_wait = 5.0
	_run(5.0)
	Game.story_reading = true
	var left := Game.capsule_left
	_run(60.0)
	_check("une capsule posée attend la fin du récit", Game.capsule_live and is_equal_approx(Game.capsule_left, left))
	Game.story_reading = false
	Game.open_capsule()
	# en pause, Game ne tourne pas
	Game.capsule_wait = 30.0
	get_tree().paused = true
	await _wait(0.5)
	_check("en pause, le compte à rebours ne bouge pas", is_equal_approx(Game.capsule_wait, 30.0), "%.3f" % Game.capsule_wait)
	get_tree().paused = false
	await _wait(0.3)
	_check("hors pause, il repart", Game.capsule_wait < 30.0, "%.3f" % Game.capsule_wait)
	# hors ligne : une sauvegarde rechargée n'a jamais de capsule en attente, et le délai est tiré à neuf
	Game.capsule_wait = 0.5
	_run(1.0)
	var saved := Game.to_dict()
	saved["saved_at"] = Time.get_unix_time_from_system() - 7200.0
	var f := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(saved))
	f.close()
	SaveManager.load_game()
	_check("sauvegarde rechargée deux heures plus tard : aucune capsule ne l'attend", not Game.capsule_live and Game.capsule_wait < 0.0)
	_run(1.0)
	_check("puis la suivante dans 2 à 4 min, comme si de rien n'était", not Game.capsule_live and Game.capsule_wait > Game.CAPSULE_MIN - 1.5,
			"%.0f s" % Game.capsule_wait)
	SaveManager.away_seconds = 0.0


# 4) au guichet : chute, mouvement réduit, ombre, clic, écran ouvert
func _test_counter() -> void:
	_with_tubes()
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	var cap_tex: Texture2D = load(Counter.CAPSULE_TEX) if ResourceLoader.exists(Counter.CAPSULE_TEX) else null
	var shadow_tex: Texture2D = load(Counter.CAPSULE_SHADOW_TEX) if ResourceLoader.exists(Counter.CAPSULE_SHADOW_TEX) else null
	_check("l'image de la capsule et celle de son ombre existent", cap_tex != null and shadow_tex != null)
	if cap_tex != null and shadow_tex != null:
		_check("même cadre pour les deux, au double de la taille du jeu", cap_tex.get_size() == shadow_tex.get_size()
				and cap_tex.get_size().x / DecorData.TEX_SCALE <= Counter.CAPSULE_ZONE.x + 4.0, "%s" % [cap_tex.get_size()])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.6)
	var counter: Counter = main._counter
	var zone: Control = counter._capsule_zone
	var shadow: Control = counter._capsule_shadow
	_check("aucune capsule affichée au départ", not zone.visible and not shadow.visible)
	var rest := Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5
	_check("la zone de clic tient sur le bout du guichet, hors de la poire", Rect2(rest, Counter.CAPSULE_ZONE).end.y < 458.0
			and Rect2(rest, Counter.CAPSULE_ZONE).end.x <= 860.0)
	# elle tombe du plafond
	Game.capsule_wait = 0.01
	await _wait(0.1)
	_check("elle tombe : la capsule part du haut de l'écran", zone.visible and zone.position.y < rest.y - 100.0, "y %.0f" % zone.position.y)
	_check("son ombre n'est pas encore là", shadow.visible and shadow.modulate.a < 0.1)
	await _wait(Counter.CAPSULE_FALL + 0.3)
	_check("posée au bout du guichet", zone.position.is_equal_approx(rest), "%s" % [zone.position])
	_check("son ombre est sur le plateau", shadow.modulate.a > 0.95)
	# un clic l'ouvre
	var ee0 := Game.ee.to_float()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Counter.CAPSULE_ZONE * 0.5
	counter._on_capsule_input(click)
	_check("un clic l'ouvre et rapporte", not Game.capsule_live and Game.ee.to_float() > ee0)
	await _wait(0.5)
	_check("ouverte, elle disparaît avec son ombre", not zone.visible and not shadow.visible)
	# mouvement réduit : elle apparaît à sa place, sans chute
	Access.reduced_motion = true
	Game.capsule_wait = 0.01
	await _wait(0.1)
	_check("mouvement réduit : posée d'emblée, ombre comprise", zone.visible and zone.position.is_equal_approx(rest)
			and shadow.modulate.a > 0.95)
	Game.open_capsule()
	counter._on_capsule_missed()
	_check("mouvement réduit : elle disparaît d'un coup", not zone.visible and not shadow.visible)
	Access.reduced_motion = false
	# un écran ouvert couvre le guichet : rien ne tombe
	Game.capsule_wait = 0.2
	main._open("Réglages")
	await _wait(0.6)
	_check("écran ouvert : la capsule attend", Game.capsule_hold and not Game.capsule_live and Game.capsule_wait > 0.0)
	main._overlays["Réglages"].hide_now()
	await _wait(0.4)
	_check("écran refermé : le compte à rebours reprend", not Game.capsule_hold and (Game.capsule_live or Game.capsule_wait < 0.2))
	Access.reduced_motion = was_reduced
	main.queue_free()
	await _wait(0.2)
	_check("sans guichet (menu), aucune capsule ne tombe pour rien", Game.capsule_hold)
