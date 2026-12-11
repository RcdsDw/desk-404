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


## Souris simulée (coordonnées du jeu) : bouton gauche appuyé ou relâché, déplacement bouton tenu ou non.
func _mouse_button(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)


func _mouse_move(pos: Vector2, held: bool) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_mouse_move(pos, false)
	_mouse_button(pos, true)
	_mouse_button(pos, false)


## Glisser de `a` à `b`, bouton tenu, en quelques pas.
func _drag(a: Vector2, b: Vector2) -> void:
	_mouse_move(a, false)
	_mouse_button(a, true)
	for i in range(1, 9):
		_mouse_move(a.lerp(b, i / 8.0), true)
		await get_tree().process_frame
	_mouse_button(b, false)


## La bulle de l'âme telle que le guichet la pose (même calcul que le test des récits, §9) : x 532..756, haute selon
## son texte.
func _bubble_of(counter: Counter) -> Rect2:
	var n := Typewriter.wrap(Ui.body, counter._bubble_text, 18, Counter.BUBBLE_W - 28.0).size()
	return Rect2(Counter.BUBBLE_X, counter._bubble_y, Counter.BUBBLE_W, 26.0 + n * 22.0 + 12.0)


## Où prendre le récit pour le replier : le coin corné, en haut à droite de la bulle ; la languette, qui pend sous le
## milieu de la bulle.
func _grip_open(style: int, b: Rect2) -> Vector2:
	if style == StoryFold.Style.TAB:
		return Vector2(b.get_center().x, b.end.y + 10.0)
	return Vector2(b.end.x - 5.0, b.position.y + 5.0)


## Où prendre le récit replié pour le déplier : le petit billet plié, au départ de la bulle (en haut à gauche) ; la
## languette, qui pend sous le rouleau (14 px) en haut de la bulle.
func _grip_folded(style: int, b: Rect2) -> Vector2:
	if style == StoryFold.Style.TAB:
		return Vector2(b.get_center().x, b.position.y + 14.0 + 10.0)
	return Vector2(b.position.x + 22.0, b.position.y + 16.0)


## 7 bis) Le récit se replie (« rétracter l'histoire du fantôme en cours pour voir ce qu'il y a derrière ») : un geste de
## papier, sans bouton ni mot. Replié, il laisse voir la porte et son affiche, reste là en petit, et attend : la phrase ne
## s'écrit plus, le fantôme se tait, rien ne s'use ; un clic sur lui ou sur sa forme réduite le déplie où il en était.
## Le fantôme suivant repart déplié.
func _fold_checks(counter: Counter, style: int) -> void:
	StoryFold.style = style
	var tag := "[%s] " % ["coin", "languette"][style]
	Game.stories_heard.clear()
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	await _wait(3.0)
	_check(tag + "nouveau récit, déplié", counter.state == Counter.State.STORY and not counter.fold.folded, "état=%d" % counter.state)
	var b := _bubble_of(counter)
	_check(tag + "la bulle est à sa place (sous la lampe, y=112)", is_equal_approx(b.position.y, Counter.BUBBLE_Y), "%s" % b)

	# au salut (avant d'écouter) : on replie, puis on fouille le tapis : il le dit, et sa bulle se rouvre pour qu'on le lise
	_tap(_grip_open(style, b))
	await _wait(1.0)
	_check(tag + "replié dès le salut", counter.fold.folded and counter._story_i == -1)
	var target: ItemView = null
	for v in counter.belt_items:
		if v.visible and v.item_id != counter.target_item:
			target = v
	counter._on_item_pressed(target)
	await _wait(1.0)
	_check(tag + "il demande qu'on l'écoute : la bulle se rouvre", not counter.fold.folded and counter._bubble_text in Counter.NO_CLUE_LINES, counter._bubble_text)

	# première phrase, en cours de frappe : on la replie
	counter._on_spirit_pressed()
	await _wait(0.4)
	b = _bubble_of(counter)
	var shown0: int = counter._bubble_typer.shown
	_check(tag + "phrase 1 en cours de frappe", counter._story_i == 0 and shown0 > 0 and not counter._bubble_typer.done, "%d car." % shown0)
	_check(tag + "la bulle du récit prend le clic (zone ≥ 32 px)", counter._story_zone.visible)
	_tap(_grip_open(style, b))
	await _wait(1.0)
	_check(tag + "un clic sur la prise replie le récit", counter.fold.folded)
	var paused: int = counter._bubble_typer.shown
	_check(tag + "la phrase n'est ni sautée ni finie en douce", counter._story_i == 0 and not counter._bubble_typer.done, "%d car." % paused)
	await _wait(4.0)
	_check(tag + "replié, l'histoire attend : la phrase ne s'écrit plus", counter._bubble_typer.shown == paused, "%d → %d car." % [paused, counter._bubble_typer.shown])
	_check(tag + "replié, le fantôme se tait", not counter.spirit.talking)
	_check(tag + "replié, toujours en récit : rien ne s'use", counter.state == Counter.State.STORY and Game.story_reading and counter.spirit.story_mark)
	var small: Rect2 = counter._bubble_rect
	var poster: Rect2 = DecorData.HOTSPOTS["poster"]
	_check(tag + "replié, il reste en petit (l'histoire est là)", counter.bubble_k > 0.9 and small.size.x >= 32.0 and small.size.y >= 12.0, "%s" % small)
	_check(tag + "replié, il laisse voir la porte et son affiche", not small.intersects(poster) and not small.intersects(DoorData.FRAME), "%s" % small)
	_check(tag + "replié, la bulle ne prend plus le clic", not counter._story_zone.visible)
	_check(tag + "prise du récit replié ≥ 32 × 32", counter.fold.visible and counter.fold.size.x >= 32.0 and counter.fold.size.y >= 32.0, "%s" % counter.fold.size)
	_tap(poster.get_center())   # ce qu'il y a derrière : l'affiche, pas la suite du récit
	await _wait(0.5)
	_check(tag + "un clic derrière ne fait pas avancer le récit", counter._story_i == 0 and counter.fold.folded)

	# un clic sur le fantôme le déplie, sans passer à la suite ; la phrase reprend où elle en était
	counter._on_spirit_pressed()
	await _wait(1.0)
	_check(tag + "un clic sur le fantôme déplie le récit", not counter.fold.folded and counter._story_i == 0)
	_check(tag + "déplié, la phrase reprend où elle en était", counter._bubble_typer.shown > paused, "%d → %d car." % [paused, counter._bubble_typer.shown])
	await _wait(8.0)

	# replier puis déplier par la forme réduite (clic), puis par glissement
	_tap(_grip_open(style, b))
	await _wait(1.0)
	_tap(_grip_folded(style, b))
	await _wait(1.0)
	_check(tag + "un clic sur la forme réduite déplie le récit", not counter.fold.folded and counter._story_i == 0)
	var pull := Vector2(-140.0, 10.0) if style == StoryFold.Style.CORNER else Vector2(0.0, -(b.size.y - 10.0))
	await _drag(_grip_open(style, b), _grip_open(style, b) + pull)
	await _wait(1.0)
	_check(tag + "on le replie aussi en le tirant", counter.fold.folded)
	await _drag(_grip_folded(style, b), _grip_folded(style, b) - pull)
	await _wait(1.0)
	_check(tag + "on le déplie aussi en le tirant", not counter.fold.folded and counter._story_i == 0)
	await _drag(_grip_open(style, b), _grip_open(style, b) + pull * 0.15)
	await _wait(1.0)
	_check(tag + "un petit glissement ne le replie pas", not counter.fold.folded)

	# mouvements réduits : il se replie d'un coup
	Access.reduced_motion = true
	_tap(_grip_open(style, b))
	await get_tree().process_frame
	_check(tag + "mouvements réduits : replié d'un coup", counter.fold.folded and is_equal_approx(counter.fold.k, 1.0), "k=%.2f" % counter.fold.k)
	Access.reduced_motion = false

	# le fantôme suivant repart déplié
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	await _wait(3.0)
	_check(tag + "le fantôme suivant repart déplié", counter.state == Counter.State.STORY and not counter.fold.folded and is_zero_approx(counter.fold.k))


## La prise se remarque sans mot : à l'arrivée d'un récit, le coin se soulève une fois puis retombe ; rien en
## mouvements réduits. Renvoie le plus haut soulèvement vu pendant `secs` s après l'arrivée du fantôme.
func _peek_max(counter: Counter, secs: float) -> float:
	Game.stories_heard.clear()
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	var top := 0.0
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 * Engine.time_scale < secs:
		top = maxf(top, counter.fold.lift)
		await get_tree().process_frame
	return top


func _peek_checks(counter: Counter) -> void:
	var top := await _peek_max(counter, 4.0)
	_check("récit : à son arrivée, le coin se soulève une fois", top > 0.5 and counter.state == Counter.State.STORY, "soulèvement max %.2f" % top)
	_check("récit : puis il retombe", is_zero_approx(counter.fold.lift), "%.2f" % counter.fold.lift)
	Access.reduced_motion = true
	top = await _peek_max(counter, 4.0)
	Access.reduced_motion = false
	_check("récit : mouvements réduits, le coin ne bouge pas", is_zero_approx(top), "soulèvement max %.2f" % top)


## 7 ter) Replié au salut, guichet automatique : au bout de Counter.STORY_ASIDE s, le fantôme dit qu'il patiente à côté
## (sa bulle se rouvre pour qu'on le lise), puis va sur le banc ; rappelé, il revient déplié.
func _fold_bench(counter: Counter) -> void:
	Game.stories_heard.clear()
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	await _wait(3.0)
	Game.equipment = {"moteur_auto": 2, "oreille": 2, "bras": 8}
	Game.invalidate()
	var b := _bubble_of(counter)
	_tap(_grip_open(StoryFold.Style.CORNER, b))
	await _wait(1.0)
	_check("[banc] replié au salut", counter.fold.folded and counter._story_i == -1)
	await _wait(Counter.STORY_ASIDE + 1.0)
	var lines: Array = StoryBench.LINES + StoryBench.LINES_BARNABE
	_check("[banc] il dit qu'il patiente : sa bulle se rouvre", not counter.fold.folded and counter._bubble_text in lines, counter._bubble_text)
	await _wait(8.0)
	_check("[banc] il patiente sur le côté", counter.bench.dossier == 100 and counter.state != Counter.State.STORY)
	counter.bench._on_pressed()   # rappelé : il repasse juste après l'âme en cours
	Game.equipment = {}
	Game.invalidate()
	Game.souls_since_dossier = 0   # c'est le banc qui le rend, pas la garantie des dossiers
	counter._spawn()
	await _wait(3.0)
	_check("[banc] rappelé, il revient raconter, déplié", counter.dossier_id == 100 and counter.state == Counter.State.STORY and not counter.fold.folded)


## 7 quater) Le texte ne s'écrit que sur le papier à plat : dès que la bulle se plie ou s'enroule, il s'efface, sans
## jamais déborder du papier qui rétrécit (bulles de 1 à 12 lignes, les deux variantes, tout le long du pli, aussi
## quand on le tient à mi-chemin en glissant).
func _ink_checks() -> void:
	var fold := StoryFold.new()
	var worst := ""
	for style: int in [StoryFold.Style.CORNER, StoryFold.Style.TAB]:
		StoryFold.style = style
		for n in range(1, 13):
			var full := Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 26.0 + n * 22.0 + 12.0)
			# ce que le guichet écrit dans la bulle (Counter._draw_bubble) : les lignes, à 14 px des bords, puis les
			# points du récit et le chevron rouge (il monte et descend de 2 px), jusqu'à 7 px du bas
			var ink := Rect2(full.position.x + 14.0, full.position.y + 10.0, full.size.x - 28.0, full.size.y - 17.0)
			for i in 201:
				fold.k = i / 200.0
				var a := fold.text_alpha()
				if worst == "" and a > 0.02 and not StoryFold.paper_at(full, fold.k).encloses(ink):
					worst = "[%s] %d ligne(s), pli %.3f : texte à %.0f %% hors du papier" % [["coin", "languette"][style], n, fold.k, a * 100.0]
	fold.free()
	StoryFold.style = StoryFold.Style.CORNER
	_check("récit : le texte ne s'écrit que sur le papier à plat, jamais hors de la bulle qui se plie", worst == "", worst)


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

	# 7 bis) le récit se replie pour laisser voir la scène (demande du 11 déc. 2026), dans chacune des variantes du geste
	main._slip.visible = false   # le mot de service du premier récit : la bulle reste à sa place, sous la lampe
	await _peek_checks(counter)
	for style: int in [StoryFold.Style.CORNER, StoryFold.Style.TAB]:
		await _fold_checks(counter, style)
	StoryFold.style = StoryFold.Style.CORNER
	await _fold_bench(counter)
	_ink_checks()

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

	# 10) le « ? » se lit sur le fond crème : il est au rouge des tampons (un seul rouge dans le jeu, 11 déc. 2026), comme
	# `SpiritView.Mark` le dessine
	var red: Color = Access.stamp_col
	var cr := Access.ratio(red, Sketch.CREAM)
	_check("contraste du « ? » (rouge des tampons) sur crème ≥ 4,5:1", cr >= 4.5, "%.2f:1" % cr)

	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
