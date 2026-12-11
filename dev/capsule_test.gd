extends Node
## Capsules de remerciement (étage Tubes, headless) : rien sans l'étage ; la première tombe 45 s après l'achat, les
## suivantes toutes les 2 à 4 min (plus souvent avec Courrier Express) ; elle vaut une minute de production (plus avec
## Gratitude, et une demi-minute de plus une fois le carnet complet), une sur quatre contient aussi de la Poussière avec le
## dossier de Tobias. Elle ne repart plus : jusqu'à trois attendent, et tant qu'elles y sont toutes les trois rien ne tombe.
## Chacune apporte un mot de merci, nouveau jusqu'au carnet complet (Registre). Rien ne tombe pendant un récit, sous un
## écran ouvert, en pause ni hors ligne. Au guichet (CapsuleTray) : chute dans la première place qui pousse les autres,
## ombre une fois posée, un clic l'ouvre et déplie le mot (petit bleu), qui évite la bulle de l'âme ; mouvements réduits.
## Lancer : godot --headless --path . res://dev/capsule_test.tscn

var _fails: int = 0
var _dropped: int = 0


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


## Fait tomber une capsule tout de suite (simulé).
func _drop_one() -> void:
	Game.capsule_wait = 0.5
	_run(1.0)


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.capsule_dropped.connect(func() -> void: _dropped += 1)
	_test_timing()
	_test_value()
	_test_words()
	_test_save()
	await _test_freeze()
	_test_layout()
	await _test_counter()
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


# 1) quand elles tombent ; elles attendent, trois au plus
func _test_timing() -> void:
	Game.from_dict({"ee": BigNum.from_float(1.0e12).to_save()})
	Game.capsule_hold = false
	_dropped = 0
	_run(900.0)
	_check("sans l'étage Tubes, aucune capsule", _dropped == 0 and Game.capsules_waiting == 0)
	for i in 4:
		Game.buy(i, 1)
	_check("étage Tubes acheté", Game.levels[Game.F_TUBES] == 1)
	_check("la première capsule est prévue 45 s après l'achat", is_equal_approx(Game.capsule_wait, Game.CAPSULE_FIRST),
			"%.1f s" % Game.capsule_wait)
	_run(Game.CAPSULE_FIRST - 1.0)
	_check("rien avant", _dropped == 0)
	_run(1.0)
	_check("elle tombe à 45 s", _dropped == 1 and Game.capsules_waiting == 1)
	_check("la suivante dans 2 à 4 min", Game.capsule_wait > Game.CAPSULE_MIN - 1.5 and Game.capsule_wait <= Game.CAPSULE_MAX,
			"%.0f s" % Game.capsule_wait)
	_run(Game.CAPSULE_MIN - 5.0)
	_check("elle ne repart plus : toujours sur le guichet deux minutes plus tard", Game.capsules_waiting == 1 and _dropped == 1)
	_run(3600.0)
	_check("trois attendent au plus, et il n'en tombe pas une de plus", Game.capsules_waiting == Game.CAPSULE_WAITING_MAX
			and _dropped == Game.CAPSULE_WAITING_MAX, "%d posées, %d tombées" % [Game.capsules_waiting, _dropped])
	var w := Game.capsule_wait
	_run(600.0)
	_check("trois sur le guichet : le compte à rebours de la suivante s'arrête", is_equal_approx(Game.capsule_wait, w)
			and _dropped == Game.CAPSULE_WAITING_MAX, "%.1f → %.1f s" % [w, Game.capsule_wait])
	_check("on en ouvre une : il en reste deux", not Game.open_capsule().is_empty() and Game.capsules_waiting == 2)
	_run(1.0)
	_check("le compte à rebours reprend", Game.capsule_wait < w, "%.1f → %.1f s" % [w, Game.capsule_wait])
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
	Game.capsules_waiting = 1
	_check("une capsule ne s'ouvre qu'une fois", not Game.open_capsule().is_empty() and Game.open_capsule().is_empty())
	Game.skills.erase("courrier_express")
	Game.invalidate()
	# sans l'étage (réincarnation), celles qui attendent restent ; il n'en tombe plus
	Game.capsules_waiting = 2
	Game.levels[Game.F_TUBES] = 0
	_dropped = 0
	_run(900.0)
	_check("sans l'étage, celles qui attendent restent sur le guichet", Game.capsules_waiting == 2 and _dropped == 0)


# 2) ce qu'elles valent : une minute de production, Gratitude, pourboires du dossier de Tobias
func _test_value() -> void:
	_with_tubes()
	Game._prod_frame = -1
	var prod := Game.total_prod().to_float()
	_drop_one()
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
	_drop_one()
	gain = (Game.open_capsule()["ee"] as BigNum).to_float()
	_check("Gratitude 2 : +50 % par niveau (2 min de production)", absf(gain - prod * 120.0) <= prod * 0.01, "%.1f" % gain)
	# dossier de Tobias (112) : une capsule sur quatre contient aussi de la Poussière
	_with_tubes({"dossiers_done": [112]})
	var with_dust := 0
	var dust := 0.0
	for k in 12:
		_drop_one()
		var g := Game.open_capsule()
		if not (g["pn"] as BigNum).is_zero():
			with_dust += 1
			dust = (g["pn"] as BigNum).to_float()
	_check("dossier de Tobias : 3 capsules sur 12 contiennent de la Poussière", with_dust == 3, "%d" % with_dust)
	_check("le pourboire vaut CAPSULE_PN × le multiplicateur de Poussière", is_equal_approx(dust, Game.CAPSULE_PN * Game.pn_mult()),
			"%.1f" % dust)


# 3) les mots de merci : le premier d'abord, puis un nouveau par capsule jusqu'au carnet complet, et son bonus
func _test_words() -> void:
	var n := ThanksData.count()
	_check("au moins trente mots au carnet", n >= 30, "%d" % n)
	_check("tirage : le mot 0 d'abord", ThanksData.next_word([], 0.99) == 0 and ThanksData.next_word([3, 5], 0.0) == 0)
	var miss_ok := true
	for k in 20:
		var have: Array = [0, 1, 2]
		var nw := ThanksData.next_word(have, k / 20.0)
		miss_ok = miss_ok and nw >= 3 and nw < n
	_check("tirage : ensuite, un mot qui manque", miss_ok)
	var full: Array = range(n)
	var w_full := ThanksData.next_word(full, 0.5)
	_check("tirage : carnet complet, un mot déjà collé", w_full >= 0 and w_full < n)
	_check("hors du carnet : vide", ThanksData.word(-1).is_empty() and ThanksData.word(n).is_empty())
	# textes : charte (CLAUDE.md §7), longueurs ; mêmes listes que personas_test (noms réservés, mots et signes bannis)
	var pt: Dictionary = (load("res://dev/personas_test.gd") as GDScript).get_script_constant_map()
	var banned: Array = (pt["BANNED"] as Array) + (pt["ANIMAL_BANNED"] as Array)
	var bad: Array[String] = []
	var seen := {}
	for i in n:
		var w := ThanksData.word(i)
		var text := String(w["text"])
		var from := String(w["from"])
		var low := (text + " " + from).to_lower()
		var why := ""
		if text.length() > ThanksData.TEXT_MAX or from.length() > ThanksData.FROM_MAX:
			why = "trop long"
		elif seen.has(text):
			why = "en double"
		elif not text.ends_with("."):
			why = "pas de point final"
		elif RegEx.create_from_string("[0-9]").search(text + from) != null:
			why = "chiffre"
		for bit: String in pt["BANNED_BITS"]:
			if bit in text or bit in from:
				why = "signe « %s »" % bit
		for word: String in banned + (pt["RESERVED"] as Array):
			if RegEx.create_from_string("(^|[^a-zà-ÿ])" + word + "($|[^a-zà-ÿ])").search(low) != null:
				why = "mot « %s »" % word
		seen[text] = true
		if why != "":
			bad.append("%d (%s)" % [i, why])
	_check("mots : ≤ %d car., signature ≤ %d, charte respectée" % [ThanksData.TEXT_MAX, ThanksData.FROM_MAX], bad.is_empty(), ", ".join(bad))

	# en jeu : une capsule, un mot nouveau, jusqu'au carnet complet
	_with_tubes()
	Game._prod_frame = -1
	var prod := Game.total_prod().to_float()
	_drop_one()
	var got := Game.open_capsule()
	_check("la première capsule apporte le mot 0, nouveau", int(got["word"]) == 0 and bool(got["new"]) and Game.thanks_words == [0])
	var all_new := true
	for k in n - 1:
		_drop_one()
		var g := Game.open_capsule()
		all_new = all_new and bool(g["new"])
	var distinct := {}
	for wid in Game.thanks_words:
		distinct[wid] = true
	_check("une capsule, un mot nouveau : %d capsules, carnet complet" % n, all_new and Game.thanks_words.size() == n
			and distinct.size() == n and Game.thanks_complete())
	_check("carnet complet : la note de Capsule", "thanks_complete" in Game.events_fired)
	_check("la note existe (MemosData)", not MemosData.by_id("thanks_complete").is_empty())
	_drop_one()
	got = Game.open_capsule()
	var gain := (got["ee"] as BigNum).to_float()
	var want := prod * Game.CAPSULE_SECONDS * (1.0 + Game.THANKS_BONUS)
	_check("carnet complet : une demi-minute de production de plus par capsule", absf(gain - want) <= prod * 0.01,
			"%.1f pour %.1f" % [gain, want])
	_check("ensuite, des mots déjà collés", not bool(got["new"]) and int(got["word"]) >= 0 and Game.thanks_words.size() == n)
	# réincarnation : le carnet, les capsules posées et les signes restent (le guichet est gardé)
	Game.capsules_waiting = 2
	Game.minigame_signs.assign(["fiche"])
	Game._reset_run()
	_check("réincarnation : carnet, capsules posées et signes gardés", Game.thanks_words.size() == n and Game.capsules_waiting == 2
			and Game.minigame_signs == ["fiche"] and Game.thanks_complete())


# 4) sauvegarde : aller-retour, valeurs abîmées ramenées dans les bornes
func _test_save() -> void:
	_with_tubes({"thanks_words": [0, 4, 9], "capsules_waiting": 2, "minigame_signs": ["fiche", "formulaires", "fiche"], "sign_toward": 7})
	var d := Game.to_dict()
	Game.from_dict({})
	_check("partie neuve : carnet vide, rien sur le guichet", Game.thanks_words.is_empty() and Game.capsules_waiting == 0
			and Game.minigame_signs.is_empty() and Game.sign_toward == 0)
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check("aller-retour : mots, capsules, signes et compte des âmes", Game.thanks_words == [0, 4, 9] and Game.capsules_waiting == 2
			and Game.minigame_signs == ["fiche", "formulaires", "fiche"] and Game.sign_toward == 7)
	Game.from_dict({"thanks_words": [0, 0, -3, 999, 5], "capsules_waiting": 9, "minigame_signs": ["fiche", "chat", "fiche", "fiche", "fiche"], "sign_toward": 99})
	_check("valeurs abîmées : bornées", Game.thanks_words == [0, 5] and Game.capsules_waiting == Game.CAPSULE_WAITING_MAX
			and Game.minigame_signs == ["fiche", "fiche", "fiche"] and Game.sign_toward == Game.SIGN_EVERY - 1)
	Game.from_dict({"capsules_waiting": -2})
	_check("capsules négatives : zéro", Game.capsules_waiting == 0)


# 5) ce qui les retient : récit d'un dossier, écran ouvert, pause, et rien hors ligne
func _test_freeze() -> void:
	_with_tubes()
	Game.capsule_wait = 30.0
	Game.story_reading = true
	_run(120.0)
	_check("pendant un récit, le compte à rebours s'arrête", is_equal_approx(Game.capsule_wait, 30.0) and Game.capsules_waiting == 0)
	Game.story_reading = false
	Game.capsule_hold = true
	_run(120.0)
	_check("guichet caché par un écran : rien ne tombe", is_equal_approx(Game.capsule_wait, 30.0) and Game.capsules_waiting == 0)
	Game.capsule_hold = false
	Game.capsule_wait = 5.0
	_run(5.0)
	Game.story_reading = true
	_run(600.0)
	_check("une capsule posée attend la fin du récit, et toutes les suivantes aussi", Game.capsules_waiting == 1)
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
	# hors ligne : rien ne tombe ; celles qui attendaient attendent toujours, et le délai est tiré à neuf
	Game.capsules_waiting = 1
	Game.capsule_wait = 10.0
	var saved := Game.to_dict()
	saved["saved_at"] = Time.get_unix_time_from_system() - 7200.0
	var f := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(saved))
	f.close()
	SaveManager.load_game()
	_check("sauvegarde rechargée deux heures plus tard : la capsule posée attend, aucune de plus", Game.capsules_waiting == 1
			and Game.capsule_wait < 0.0)
	_run(1.0)
	_check("puis la suivante dans 2 à 4 min, comme si de rien n'était", Game.capsules_waiting == 1 and Game.capsule_wait > Game.CAPSULE_MIN - 1.5,
			"%.0f s" % Game.capsule_wait)
	SaveManager.away_seconds = 0.0


# 6) le rang au guichet : trois places sur le plateau, hors de tout ce qui doit rester visible
func _test_layout() -> void:
	var cap_tex: Texture2D = load(CapsuleTray.TEX) if ResourceLoader.exists(CapsuleTray.TEX) else null
	var shadow_tex: Texture2D = load(CapsuleTray.SHADOW_TEX) if ResourceLoader.exists(CapsuleTray.SHADOW_TEX) else null
	_check("l'image de la capsule et celle de son ombre existent", cap_tex != null and shadow_tex != null)
	if cap_tex != null and shadow_tex != null:
		_check("même cadre pour les deux, au double de la taille du jeu", cap_tex.get_size() == shadow_tex.get_size()
				and cap_tex.get_size() == Vector2(84.0, 51.0) * DecorData.TEX_SCALE, "%s" % [cap_tex.get_size()])
		var used := cap_tex.get_image().get_used_rect().size / DecorData.TEX_SCALE
		_check("une fois et demie l'ancienne (38 × 17) : 57 × 25 environ", absf(used.x - 57.0) <= 2.0 and absf(used.y - 25.5) <= 2.0,
				"%.0f × %.0f" % [used.x, used.y])
	var row := Rect2(CapsuleTray.ROW_CENTER - CapsuleTray.ROW_SIZE * 0.5, CapsuleTray.ROW_SIZE)
	_check("Counter.CAPSULE_REST et CAPSULE_ZONE : le rang entier", Counter.CAPSULE_REST == CapsuleTray.ROW_CENTER
			and Counter.CAPSULE_ZONE == CapsuleTray.ROW_SIZE)
	var inside := true
	var apart := true
	for i in CapsuleTray.SLOTS.size():
		var r := CapsuleTray.slot_rect(i)
		inside = inside and row.grow(0.5).encloses(r)
		for j in range(i + 1, CapsuleTray.SLOTS.size()):
			apart = apart and r.intersection(CapsuleTray.slot_rect(j)).get_area() < 1.0
	_check("trois places, dans le rang, sans se chevaucher", CapsuleTray.SLOTS.size() == Game.CAPSULE_WAITING_MAX and inside and apart)
	_check("sur le plateau : sous son bord arrière (389), au-dessus du bas de son bord avant (447), avant son bout (832)",
			row.position.y >= 389.0 and row.end.y <= 447.0 and row.end.x <= 832.0, "%s" % [row])
	var feet: Vector2 = DecorData.SOUL_FIT_LAYOUT["feet"]
	var soul := Rect2(DecorData.SOUL_FIT_LAYOUT["rest"], Vector2((DecorData.SOUL_FIT_LAYOUT["box"] as Vector2).x, feet.y - 8.0))
	var pear := Rect2(DecorData.BUTTON_CENTER - Vector2.ONE * DecorData.BUTTON_RADIUS, Vector2.ONE * DecorData.BUTTON_RADIUS * 2.0)
	var guard := {"âme": soul, "poire": pear, "tapis": DecorData.BELT_CLIP, "Bourse": BoardLettres.RECT,
		"plaque": Rect2(340.0, 484.0, 200.0, 42.0), "fiche d'âme": Rect2(Counter.CARD_POS, Vector2(SoulCard.CARD_W, 140.0))}
	var hits: Array[String] = []
	for k: String in guard:
		if row.intersects(guard[k]):
			hits.append("rang/" + k)
	# le petit bleu : à droite, au-dessus des capsules ; s'il évite une bulle très basse, il descend sans toucher la poire
	for h in [CapsuleTray.slip_height(1), CapsuleTray.slip_height(3)]:
		for bubble in [Rect2(), Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 150.0), Rect2(Counter.BUBBLE_X, 180.0, Counter.BUBBLE_W, 200.0)]:
			var s := CapsuleTray.slip_rect(h, bubble)
			for k: String in guard:
				if k != "âme" and s.intersects(guard[k]):
					hits.append("petit bleu/" + k)
			if s.end.x > 880.0 or s.position.y < 0.0:
				hits.append("petit bleu hors du guichet")
	_check("ni le rang ni le petit bleu ne cachent l'âme, la poire, le tapis, la Bourse, la plaque ou la fiche", hits.is_empty(), ", ".join(hits))
	var hi := Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 120.0)
	var low := Rect2(Counter.BUBBLE_X, 160.0, Counter.BUBBLE_W, 170.0)
	var s1 := CapsuleTray.slip_rect(CapsuleTray.slip_height(3), hi)
	var s2 := CapsuleTray.slip_rect(CapsuleTray.slip_height(2), low)
	_check("petit bleu : au-dessus des capsules quand la bulle est haute", is_equal_approx(s1.end.y, CapsuleTray.SLIP_BOTTOM) and not s1.intersects(hi))
	_check("petit bleu : sous la bulle quand elle descend jusqu'à lui", not s2.intersects(low) and s2.end.y <= CapsuleTray.SLIP_LOW, "%s" % [s2])


# 7) au guichet : chute, rang qui glisse, ombre, clic, petit bleu, mouvement réduit, écran ouvert, nuit
func _test_counter() -> void:
	_with_tubes()
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.6)
	var counter: Counter = main._counter
	var tray: CapsuleTray = counter._capsules
	_check("le plateau des capsules est au guichet, vide au départ", tray != null and tray.count() == 0)
	var rest0 := CapsuleTray.slot_rect(0).position
	# elle tombe du plafond, dans la première place
	Game.capsule_wait = 0.01
	await _wait(0.1)
	var a := tray.capsule_at(0)
	_check("elle tombe : la capsule part du haut de l'écran", a != null and a.position.y < rest0.y - 100.0,
			"y %.0f" % (a.position.y if a else -1.0))
	_check("son ombre n'est pas encore là", a != null and a.get("shadow").modulate.a < 0.1)
	await _wait(CapsuleTray.FALL + 0.3)
	_check("posée à la première place, au bout du guichet", a.position.is_equal_approx(rest0), "%s" % [a.position])
	_check("son ombre est sur le plateau", a.get("shadow").modulate.a > 0.95)
	# la deuxième pousse la première d'une place, la troisième pousse les deux
	Game.capsule_wait = 0.01
	await _wait(CapsuleTray.FALL + CapsuleTray.SLIDE + 0.4)
	var b := tray.capsule_at(0)
	_check("la deuxième prend la première place et pousse la première", tray.capsule_at(1) == a and b != a
			and a.position.is_equal_approx(CapsuleTray.slot_rect(1).position), "%s" % [a.position])
	Game.capsule_wait = 0.01
	await _wait(CapsuleTray.FALL + CapsuleTray.SLIDE + 0.4)
	var c := tray.capsule_at(0)
	_check("la troisième pousse les deux autres", tray.capsule_at(2) == a and tray.capsule_at(1) == b and tray.count() == 3
			and a.position.is_equal_approx(CapsuleTray.slot_rect(2).position) and b.position.is_equal_approx(CapsuleTray.slot_rect(1).position))
	Game.capsule_wait = 0.01
	await _wait(0.3)
	_check("pas de quatrième", tray.count() == 3 and Game.capsules_waiting == 3)
	Game.capsule_wait = 500.0   # la suivante attendra : rien ne tombe pendant les essais qui suivent
	# un clic ouvre celle du milieu : les autres ne bougent pas ; le mot se déplie
	var ee0 := Game.ee.to_float()
	var words0 := Game.thanks_words.size()
	_click(b)
	_check("un clic l'ouvre et rapporte", Game.capsules_waiting == 2 and Game.ee.to_float() > ee0 and tray.capsule_at(1) == null)
	_check("son mot est collé au carnet", Game.thanks_words.size() == words0 + 1)
	_check("le petit bleu se déplie", tray.slip() != null)
	await _wait(0.6)
	_check("les deux autres restent à leur place", tray.capsule_at(0) == c and tray.capsule_at(2) == a
			and c.position.is_equal_approx(rest0) and a.position.is_equal_approx(CapsuleTray.slot_rect(2).position))
	var slip := tray.slip()
	if slip != null:
		var want := CapsuleTray.slip_rect(slip.size.y, counter._bubble_rect if counter.bubble_k > 0.02 else Rect2())
		_check("petit bleu à sa place, au-dessus du rang, hors de la bulle", slip.position.distance_to(want.position) < 2.0
				and (counter.bubble_k <= 0.02 or not Rect2(slip.position, slip.size).intersects(counter._bubble_rect)), "%s" % [slip.position])
		_click(slip, Vector2(12.0, 12.0))   # son coin haut gauche : jamais sur une capsule
		await _wait(0.4)
		_check("un clic sur le petit bleu le range", tray.slip() == null)
	# un trou dans le rang : la nouvelle pousse seulement celle de la première place
	Game.capsule_wait = 0.01
	await _wait(CapsuleTray.FALL + CapsuleTray.SLIDE + 0.4)
	_check("place libre au milieu : la première glisse dedans, la dernière ne bouge pas", tray.capsule_at(1) == c and tray.capsule_at(2) == a
			and tray.count() == 3)
	# ouverte ailleurs (bot, essais) : le rang suit Game
	Game.capsule_wait = 500.0
	Game.open_capsule()
	await _wait(0.1)
	_check("ouverte hors du guichet : le rang suit", tray.count() == 2 and tray.capsule_at(2) == null)
	# bulle de l'âme très basse (une note de service l'a poussée) : le petit bleu descend sur le rang, et un clic sur une
	# capsule qu'il cache l'ouvre quand même
	var real_bubble: Callable = tray.bubble_area
	tray.bubble_area = func() -> Rect2: return Rect2(532.0, 168.0, 223.0, 150.0)
	var hidden := tray.capsule_at(1)
	_click(tray.capsule_at(0))
	await _wait(0.5)
	var low := tray.slip()
	_check("bulle basse : le petit bleu descend sous elle et cache le rang", low != null and hidden != null
			and Rect2(low.position, low.size).intersects(hidden.get_rect()) and low.position.y >= 318.0, "%s" % [low.position if low else Vector2.ZERO])
	if low != null and hidden != null:
		var under := Rect2(low.position, low.size).intersection(hidden.get_rect())   # la partie cachée de la capsule
		_click(low, low.get_transform().affine_inverse() * under.get_center())
		await _wait(0.1)
		_check("un clic sur une capsule cachée par le petit bleu l'ouvre", Game.capsules_waiting == 0 and tray.count() == 0
				and tray.slip() != null and tray.slip() != low)
	tray.bubble_area = real_bubble
	# nuit : capsules teintées comme le décor, petit bleu jamais teinté
	Background.forced_phase = 0.7
	await _wait(0.4)
	_check("de nuit, les capsules prennent la teinte de la pièce", tray._room.modulate.is_equal_approx(Background.room_tint)
			and not Background.room_tint.is_equal_approx(Color.WHITE))
	Background.forced_phase = -1.0
	# mouvement réduit : posée d'emblée, ouverte d'un coup, petit bleu sans envol
	Access.reduced_motion = true
	Game.capsules_waiting = 0
	await _wait(0.1)
	Game.capsule_wait = 0.01
	await _wait(0.1)
	var r := tray.capsule_at(0)
	_check("mouvement réduit : posée d'emblée, ombre comprise", r != null and r.position.is_equal_approx(rest0)
			and r.get("shadow").modulate.a > 0.95)
	_click(r)
	await _wait(0.05)
	_check("mouvement réduit : ouverte, elle disparaît d'un coup", tray.count() == 0 and not is_instance_valid(r))
	var rs := tray.slip()
	_check("mouvement réduit : le petit bleu est posé d'un coup", rs != null and rs.scale == Vector2.ONE and rs.modulate.a == 1.0)
	Access.reduced_motion = false
	# un écran ouvert couvre le guichet : rien ne tombe
	Game.capsule_wait = 0.2
	main._open("Réglages")
	await _wait(0.6)
	_check("écran ouvert : la capsule attend", Game.capsule_hold and Game.capsules_waiting == 0 and Game.capsule_wait > 0.0)
	main._overlays["Réglages"].hide_now()
	await _wait(0.4)
	_check("écran refermé : le compte à rebours reprend", not Game.capsule_hold and (Game.capsules_waiting == 1 or Game.capsule_wait < 0.2))
	# chargement : les capsules posées sont à leur place, sans chute
	Game.capsules_waiting = 2
	main.queue_free()
	await _wait(0.2)
	_check("sans guichet (menu), aucune capsule ne tombe pour rien", Game.capsule_hold)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	tray = (main._counter as Counter)._capsules
	_check("au chargement, les capsules posées attendent à leur place", tray.count() == 2 and tray.capsule_at(0) != null
			and tray.capsule_at(1) != null and tray.capsule_at(0).position.is_equal_approx(rest0))
	Access.reduced_motion = was_reduced
	main.queue_free()
	await _wait(0.2)


## Clic gauche sur `c`, en son milieu ou en `at` (coordonnées de `c`).
func _click(c: Control, at := Vector2(-1.0, -1.0)) -> void:
	if c == null:
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = c.size * 0.5 if at.x < 0.0 else at
	c._gui_input(ev)
