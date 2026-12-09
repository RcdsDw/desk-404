extends Node
## Récit obligatoire des fantômes de dossier (headless) : le fantôme arrive avec son « ? », rien ne s'use pendant qu'il
## attend, on ne peut pas servir son objet avant de l'avoir écouté, un clic par phrase, histoire jamais rejouée.
## Lancer : godot --headless --path . res://dev/story_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Même phrase, une fois les doubles crochets des mots clés retirés.
func _same(a: String, b: String) -> bool:
	return Typewriter.strip_marks(a) == Typewriter.strip_marks(b)


## Mots clés d'une réplique : crochets bien appariés, 2 au plus, jamais vides. Renvoie "" si tout va bien.
func _marks_problem(s: String) -> String:
	if s.count(Typewriter.MARK_OPEN) != s.count(Typewriter.MARK_CLOSE):
		return "crochets mal appariés"
	var ranges: Array = Typewriter.mark_ranges(s)
	if ranges.size() != s.count(Typewriter.MARK_OPEN):
		return "crochets mal placés"
	if ranges.size() > 2:
		return "plus de 2 mots clés"
	for r: Array in ranges:
		if int(r[1]) <= int(r[0]):
			return "mot clé vide"
	if "[" in Typewriter.strip_marks(s) or "]" in Typewriter.strip_marks(s):
		return "crochet orphelin"
	return ""


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)
	Engine.time_scale = 6.0
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_WORKSHOP] = 1
	Game.souls_served = 60
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY   # le prochain fantôme est le premier dossier
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	# la première image après l'instanciation est longue (×6) : sur une machine chargée, le minuteur passerait avant la fin
	# du glissement d'entrée de l'âme (les minuteurs passent avant les tweens)
	await get_tree().process_frame
	await _wait(3.0)

	# 1) arrivée : état STORY, « ? » affiché, il a salué et il attend
	_check("le fantôme du dossier 100 arrive", counter.dossier_id == 100, "dossier=%d" % counter.dossier_id)
	_check("état STORY à l'arrivée", counter.state == Counter.State.STORY, "état=%d" % counter.state)
	_check("« ? » rouge affiché", counter.spirit.story_mark)
	_check("il salue en attendant", counter._bubble_text != "" and counter._story_i == -1, counter._bubble_text)
	_check("rythme gelé (drapeau de session)", Game.story_reading)

	# 2) rien ne s'use pendant qu'il attend (30 s de jeu), et le guichet automatisé (moteur, cornet, bras) ne le sert pas à notre place
	Game.combo = 3
	Game.combo_timer = 2.0
	Game.buff_left = 5.0
	Game.buff_mult_val = 2.0
	Game.equipment["moteur_auto"] = 2
	Game.equipment["oreille"] = 2
	Game.equipment["bras"] = 8
	Game.invalidate()
	var served0: int = Game.souls_served
	await _wait(30.0)
	_check("le rythme ne retombe pas", Game.combo == 3 and is_equal_approx(Game.combo_timer, 2.0), "combo=%d timer=%.2f" % [Game.combo, Game.combo_timer])
	_check("le bonus de restauration ne s'écoule pas", is_equal_approx(Game.buff_left, 5.0), "buff_left=%.2f" % Game.buff_left)
	_check("la patience ne bouge pas", counter.patience == 0.0 and counter._wait_time == 0.0, "patience=%.2f attente=%.2f" % [counter.patience, counter._wait_time])
	_check("toujours en récit après 30 s", counter.state == Counter.State.STORY)
	_check("le tapis automatique tourne, mais ni le cornet ni le bras ne le servent", counter._belt_v > 10.0 and counter.clue_level == 0 and counter._story_i == -1
			and Game.souls_served == served0 and not Game.has_job(), "vitesse=%.0f indice=%d servies=%d" % [counter._belt_v, counter.clue_level, Game.souls_served])
	Game.equipment = {}
	Game.invalidate()

	# 3) on ne sert pas son objet avant de l'avoir écouté
	var target: ItemView = null
	for v in counter.belt_items:
		if v.visible and v.item_id == counter.target_item:
			target = v
	_check("son objet est sur le tapis", target != null)
	if target != null:
		counter._on_item_pressed(target)
		_check("objet refusé avant le récit", counter.state == Counter.State.STORY and not Game.has_job())
		_check("il demande à être écouté", counter._bubble_text in Counter.NO_CLUE_LINES, counter._bubble_text)

	# 4) un clic par phrase
	var telling: Array = counter._story_source()
	_check("le récit a trois phrases", telling.size() == 3, "phrases=%d" % telling.size())
	counter._on_spirit_pressed()
	# comparaison sans les crochets des mots clés (le guichet peut ranger la phrase avec ou sans eux)
	_check("1er clic : première phrase", counter._story_i == 0 and _same(counter._bubble_text, String(telling[0])))
	counter._on_spirit_pressed()
	_check("clic pendant la frappe : la phrase s'affiche en entier", counter._story_i == 0 and counter._bubble_typer.done)
	counter._on_spirit_pressed()
	_check("double clic : la phrase n'est pas sautée", counter._story_i == 0)
	for i in range(1, telling.size()):
		await _wait(1.0)
		counter._on_spirit_pressed()
		_check("phrase %d" % (i + 1), counter._story_i == i and _same(counter._bubble_text, String(telling[i])), counter._bubble_text)
		await _wait(8.0)   # le temps que la phrase s'écrive
		_check("phrase %d écrite en entier" % (i + 1), counter._bubble_typer.done)
	_check("toujours pas servi pendant le récit", counter.state == Counter.State.STORY and not Game.story_heard(100))

	# 5) fin du récit : il décrit son objet, tout reprend
	await _wait(1.0)
	counter._on_spirit_pressed()
	_check("fin du récit : état WAITING", counter.state == Counter.State.WAITING, "état=%d" % counter.state)
	_check("il donne son indice", counter.clue_level >= 1 and counter._clue_text != "", counter._clue_text)
	_check("histoire mémorisée", Game.story_heard(100))
	_check("« ? » retiré, rythme dégelé", not counter.spirit.story_mark and not Game.story_reading)
	Game.combo_timer = 2.0
	await _wait(1.0)
	_check("le rythme s'écoule de nouveau", Game.combo_timer < 2.0, "timer=%.2f" % Game.combo_timer)

	# 6) sauvegarde aller-retour
	var snap: Dictionary = Game.to_dict().duplicate(true)   # copie : to_dict renvoie les tableaux vivants
	_check("sauvegardé", 100 in snap.get("stories_heard", []))

	# 7) le même fantôme revient (broyé, prestige...) : il ne raconte pas deux fois
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	await _wait(3.0)
	_check("le même dossier revient", counter.dossier_id == 100)
	_check("pas de second récit", counter.state == Counter.State.WAITING and not counter.spirit.story_mark and not Game.story_reading, "état=%d" % counter.state)

	# 8) retour au menu en plein récit : le gel ne survit pas au guichet
	Game.stories_heard.clear()
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	await _wait(3.0)
	_check("nouveau récit en cours", counter.state == Counter.State.STORY and Game.story_reading)
	main.queue_free()
	await _wait(0.5)
	_check("guichet fermé : rythme dégelé", not Game.story_reading)
	Game.from_dict(snap)
	_check("rechargé : histoire toujours connue", Game.story_heard(100) and not Game.story_reading)

	# 9) données : chaque dossier a un récit de trois phrases qui tiennent dans la bulle (bas au-dessus du tampon du bureau)
	var body: Font = Ui.body
	var worst := 0.0
	var longest := 0
	for d: Dictionary in DossiersData.DOSSIERS:
		var lines: Array = d.get("telling", [])
		_check("dossier %d : récit de 3 phrases" % int(d["id"]), lines.size() == 3, "phrases=%d" % lines.size())
		for ln: Variant in lines:
			var raw := String(ln)
			var txt := Typewriter.strip_marks(raw)   # longueurs et découpage sans les crochets des mots clés
			longest = maxi(longest, txt.length())
			var bottom := Counter.BUBBLE_Y + 26.0 + Typewriter.wrap(body, txt, 18, Counter.BUBBLE_W - 28.0).size() * 22.0 + 12.0
			worst = maxf(worst, bottom)
			if txt.strip_edges() == "" or bottom > 376.0 or txt.length() > 165:
				_check("dossier %d : phrase trop longue ou vide" % int(d["id"]), false, "%d car., bas à y=%d : %s" % [txt.length(), int(bottom), txt])
			var mp := _marks_problem(raw)
			if mp != "":
				_check("dossier %d : mots clés du récit" % int(d["id"]), false, mp + " : " + raw)
		# les mots clés ne vont que dans la bulle du guichet : rien dans la fiche, le registre ni la révélation
		for key in ["story", "death", "epitaph", "serve_line", "restored_line", "post_reveal", "item_name", "name", "job"]:
			var v: Variant = d.get(key, "")
			for s: Variant in (v if v is Array else [v]):
				if Typewriter.MARK_OPEN in String(s) or Typewriter.MARK_CLOSE in String(s):
					_check("dossier %d : pas de mot clé hors de la bulle (%s)" % [int(d["id"]), key], false, String(s))
	print("récits : phrase la plus longue ", longest, " car. | bulle la plus basse : y=", int(worst), " (limite 376)")

	# 9 bis) répliques des fantômes de dossier : mots clés bien formés, aucun dans les pools communs (titre, âmes ordinaires),
	# grognements et merci tardif fournis (8 répliques par pool commun), jamais de prénom interdit
	var marked := 0
	for did in range(100, 115):
		for kind in BanterData.DOSSIER_POOLS:
			var special: Dictionary = BanterData.DOSSIER_SPECIAL.get(did, {})
			for s: Variant in special.get(kind, BanterData.DOSSIER_POOLS[kind]):
				var mp := _marks_problem(String(s))
				if mp != "":
					_check("dossier %d, %s : mots clés" % [did, kind], false, mp + " : " + String(s))
				if Typewriter.MARK_OPEN in String(s):
					marked += 1
				if "Félicie" in String(s) or "Félix" in String(s):
					_check("dossier %d, %s : prénom interdit" % [did, kind], false, String(s))
	var commons := {"ARRIVAL": BanterData.ARRIVAL, "MUTTER": BanterData.MUTTER, "FAST": BanterData.FAST, "GRAB": BanterData.GRAB,
		"TICKLE": BanterData.TICKLE, "PRAISE": BanterData.PRAISE, "WRONG": BanterData.WRONG, "IMPATIENT": BanterData.IMPATIENT,
		"WAITING": BanterData.WAITING, "THANKS": BanterData.THANKS, "GRUMBLE1": BanterData.GRUMBLE1, "GRUMBLE2": BanterData.GRUMBLE2,
		"GRUMBLE3": BanterData.GRUMBLE3, "LATE_THANKS": BanterData.LATE_THANKS}
	for pool_name: String in commons:
		for s: Variant in commons[pool_name]:
			if Typewriter.MARK_OPEN in String(s) or Typewriter.MARK_CLOSE in String(s):
				_check("pool commun %s : pas de mot clé" % pool_name, false, String(s))
	for pool_name: String in ["GRUMBLE1", "GRUMBLE2", "GRUMBLE3", "LATE_THANKS"]:
		_check("pool %s : 8 répliques au moins" % pool_name, (commons[pool_name] as Array).size() >= 8, "%d" % (commons[pool_name] as Array).size())
	for kind in ["grumble1", "grumble2", "grumble3", "late_thanks"]:
		_check("pool de dossier %s : 8 répliques au moins" % kind, (BanterData.DOSSIER_POOLS[kind] as Array).size() >= 8)
		# Barnabé ne parle qu'en « Ouaf » et en didascalies, même quand il boude
		var barnabe := BanterData.line(kind, 102, 7)
		_check("BanterData.line(%s) répond, âme ordinaire et dossier" % kind,
			BanterData.line(kind, -1, 7) != "" and BanterData.line(kind, 104, 7) != ""
			and (barnabe.begins_with("Ouaf") or barnabe.begins_with("(")), barnabe)
	print("répliques de dossier avec mot clé : ", marked)

	# 10) le « ? » se lit sur le fond crème
	var red: Color = Sketch.STAMP.darkened(0.22)   # même teinte que `SpiritView.Mark`
	var cr := Access.ratio(red, Sketch.CREAM)
	_check("contraste du « ? » sur crème ≥ 4,5:1", cr >= 4.5, "%.2f:1" % cr)

	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
