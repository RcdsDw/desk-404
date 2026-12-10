extends Node
## Tableau de la Bourse, l'animation de craie (headless) : quand une valeur d'une colonne change (le chiffre, la flèche,
## le nombre d'âmes), l'ancienne s'efface et la nouvelle se réécrit, au ralenti choisi par l'utilisateur le 10 déc. 2026
## (`BoardLettres.CHALK_SLOW` : un geste dure 1,7 à 2,6 s). Elle se déclenche au changement, laisse la bonne valeur,
## décale deux valeurs qui changent ensemble, ne bloque jamais le clic ; mouvements réduits : un fondu court.
## Les valeurs changent plus vite que le geste : une valeur qui rechange pendant qu'on l'efface s'écrit directement à
## sa dernière valeur ; pendant qu'on l'écrit, la craie finit son signe, se lève, et la case est reprise. Rien ne saute
## (`chalk_ink`), rien ne s'empile, et tout finit sur les bonnes valeurs.
## Le temps du tableau est avancé à la main, par pas d'un soixantième de seconde : le test ne dépend pas de la machine.
## Lancer : godot --headless --path . res://dev/craie_test.tscn

const DT := 1.0 / 60.0

var _fails: int = 0
var _pin: float = 0.0          # le cours de la Bourse est figé à cet instant (sinon il dérive pendant le test)
var _called: Array = []
var _ink: Array[float] = []    # la craie visible dans chaque case à l'image d'avant
var _jump: float = 0.0         # le plus grand saut de craie visible entre deux images
var _jump_at: String = ""
var _watch: bool = true


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _process(_delta: float) -> void:
	Game.play_clock = _pin


func _soul(e: int, dossier: bool = false) -> Dictionary:
	return {"emotion": e, "dossier": dossier, "chosen": false}


## Une image du tableau ; on note de combien la craie visible de chaque case a varié.
func _frame(board: BoardLettres) -> void:
	Game.play_clock = _pin
	board._process(DT)
	for c in 4:
		for line in 2:
			var i := c * 2 + line
			var v := board.chalk_ink(c, line)
			if _watch and _ink.size() == 8 and absf(v - _ink[i]) > _jump:
				_jump = absf(v - _ink[i])
				_jump_at = "colonne %d, ligne %d : %.1f → %.1f px" % [c, line, _ink[i], v]
			if _ink.size() < 8:
				_ink.append(v)
			else:
				_ink[i] = v


func _step(board: BoardLettres, sec: float) -> void:
	for i in int(round(sec / DT)):
		_frame(board)


## Avance jusqu'à la fin des gestes ; renvoie le temps passé (s), -1 s'ils ne finissent pas en `limit` secondes.
func _until_idle(board: BoardLettres, limit: float) -> float:
	var t := 0.0
	while board.chalk_busy():
		if t > limit:
			return -1.0
		_frame(board)
		t += DT
	return t


## Avance jusqu'à ce qu'un geste parte (au plus `limit` secondes).
func _until_busy(board: BoardLettres, limit: float) -> bool:
	var t := 0.0
	while not board.chalk_busy():
		if t > limit:
			return false
		_frame(board)
		t += DT
	return true


func _values(board: BoardLettres) -> String:
	return "%s %s %s %s | « %s » « %s » « %s » « %s »" % [board.shown_value(0), board.shown_value(1), board.shown_value(2),
			board.shown_value(3), board.shown_count(0), board.shown_count(1), board.shown_count(2), board.shown_count(3)]


## Le tableau montre ce que le jeu dit, dans ses huit cases.
func _all_right(board: BoardLettres) -> bool:
	for c in 4:
		var e: int = BoardLettres.COLS[c]
		if board.shown_value(c) != WaitingBoard.mult_text(board.value_mult(e)):
			return false
		if board.shown_count(c) != BoardLettres.count_text(board.count_of(e)):
			return false
	return true


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 1, 1, 0]})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Access.reduced_motion = false
	Game.chain = 0
	Game.last_emotion = -1

	# cours figé à l'instant 0 : Joie ×1, Espoir ×0,5, Regret ×1,5, Fierté ×1 (colonnes 0 à 3)
	var board := BoardLettres.new()
	board.queue = [_soul(0), _soul(1)]
	board.capacity = 2
	add_child(board)
	board.set_process(false)       # le test avance le temps lui-même
	board.soul_called.connect(func(i: int) -> void: _called.append(i))
	_step(board, 0.35)

	# 1) premier affichage
	_check("au premier affichage, tout est posé sans animation", not board.chalk_busy() and not board.animating())
	_check("les valeurs posées sont celles du cours", board.shown_value(0) == "×1" and board.shown_value(1) == "×0,5"
			and board.shown_value(2) == "×1,5" and board.shown_value(3) == "×1", _values(board))
	_check("le nombre d'âmes posé : 1 âme en Joie et en Regret, rien ailleurs", board.shown_count(0) == "1 âme"
			and board.shown_count(1) == "" and board.shown_count(2) == "1 âme" and board.shown_count(3) == "", _values(board))
	_check("la vitesse est celle du film au ralenti : trois fois plus lente que le geste vif",
			is_equal_approx(BoardLettres.CHALK_SLOW, 3.0), "%.2f" % BoardLettres.CHALK_SLOW)

	# 2) une seule valeur change (une deuxième âme de Joie arrive) : l'animation part, dure 1,7 à 2,6 s, laisse la bonne valeur
	board.queue = [_soul(0), _soul(1), _soul(0)]
	board.capacity = 3
	_check("le changement déclenche l'animation", _until_busy(board, 0.3))
	_check("seule la colonne qui change s'anime", board.chalk_busy(0) and not board.chalk_busy(1) and not board.chalk_busy(2)
			and not board.chalk_busy(3))
	_check("le tableau se redessine à chaque image pendant l'animation", board.animating())
	var d := _until_idle(board, 6.0)
	_check("une valeur : le geste dure 1,7 à 2,6 s", d >= 1.7 and d <= 2.6, "%.2f s" % d)
	_check("elle laisse la bonne valeur", board.shown_count(0) == "2 âmes", "« %s »" % board.shown_count(0))
	_step(board, 5.0)
	_check("puis le tableau retrouve son rythme de repos", not board.animating())

	# 3) deux colonnes changent ensemble (l'Affinité : Joie ×1 → ×1,5, Espoir ×0,5 → ×0,8) : décalées, clic libre
	board.love_on = true
	board.chain_from = 0
	_check("l'Affinité déclenche l'animation", _until_busy(board, 0.3))
	_step(board, 3 * DT)
	var p0 := board.chalk_progress(0, 0)
	var p1 := board.chalk_progress(1, 0)
	_check("elles sont décalées (la première est partie, la deuxième attend son tour)", p0 > 0.0 and p0 < 1.0
			and is_zero_approx(p1), "%.2f / %.2f" % [p0, p1])
	_step(board, 0.6)
	_check("les deux colonnes de la famille s'animent, pas les autres", board.chalk_busy(0) and board.chalk_busy(1)
			and not board.chalk_busy(2) and not board.chalk_busy(3))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = board.col_rect(0).get_center() - board.position
	board._gui_input(click)
	_check("un clic pendant l'animation appelle l'âme comme avant", _called == [0], str(_called))
	d = _until_idle(board, 6.0)
	_check("deux valeurs : tout est fini moins de 3,2 s après le changement", d >= 0.0 and d <= 2.6, "%.2f s de plus" % d)
	_check("elles laissent les bonnes valeurs", board.shown_value(0) == "×1,5" and board.shown_value(1) == "×0,8", _values(board))
	_check("les autres n'ont pas bougé", board.shown_value(2) == "×1,5" and board.shown_value(3) == "×1")

	# 4) la valeur rechange pendant que le chiffon l'efface : la craie écrit directement la dernière, en un seul geste
	board.chain_from = -1
	_until_busy(board, 0.3)
	_step(board, 0.3)
	_check("le chiffon est en train de passer sur la première colonne", board.chalk_busy(0)
			and board.chalk_progress(0, 0) > 0.0 and board.chalk_progress(0, 0) < 0.3, "%.2f" % board.chalk_progress(0, 0))
	board.chain_from = 0
	d = _until_idle(board, 8.0)
	_check("rechangée pendant l'effacement : un seul geste, pas deux à la suite", d >= 0.0 and d <= 2.8, "%.2f s" % d)
	_check("et c'est la dernière valeur qui est écrite", board.shown_value(0) == "×1,5" and board.shown_value(1) == "×0,8",
			_values(board))

	# 5) la valeur rechange pendant que la craie l'écrit : elle finit son signe, se lève, et la case est reprise ; la
	# valeur périmée n'est jamais écrite en entier
	board.queue = [_soul(0), _soul(1)]             # Joie : « 2 âmes » → « 1 âme »
	board.capacity = 2
	_until_busy(board, 0.3)
	_step(board, 1.5)
	_check("la craie est en train d'écrire « 1 âme »", board.chalk_busy(0) and board.shown_count(0) == "1 âme"
			and board.chalk_progress(0, 1) > 0.4 and board.chalk_progress(0, 1) < 0.8, "%.2f" % board.chalk_progress(0, 1))
	board.queue = [_soul(0), _soul(1), _soul(0), _soul(0)]       # Joie : « 3 âmes »
	board.capacity = 4
	_step(board, 0.2)
	var cut := board.shown_count(0)
	var stale := false
	var t := 0.0
	while board.chalk_busy() and t < 9.0:
		_frame(board)
		t += DT
		if board.shown_count(0) == "1 âme":
			stale = true
	_check("rechangée pendant l'écriture : la craie s'arrête à la fin d'un signe", cut != "" and cut != "1 âme"
			and "1 âme".begins_with(cut), "« %s »" % cut)
	_check("la valeur périmée n'est jamais écrite en entier", not stale)
	_check("la case reprise finit sur la dernière valeur", t < 9.0 and board.shown_count(0) == "3 âmes", "%.2f s, %s" % [t, _values(board)])

	# 6) une rafale : pendant 30 s, les âmes, l'Affinité et le cours changent toutes les 0,4 s, plus vite que le geste
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var busy_cells := 0
	var frames := 0
	for k in 75:
		var q: Array = []
		for j in rng.randi_range(0, 4):
			q.append(_soul(rng.randi_range(0, 3)))
		board.queue = q
		board.capacity = 4
		board.chain_from = rng.randi_range(-1, 3)
		if k % 5 == 0:
			_pin = rng.randf_range(0.0, 240.0)
		for f in 24:
			_frame(board)
			frames += 1
			for c in 4:
				for line in 2:
					if board.chalk_progress(c, line) < 1.0:
						busy_cells += 1
	_check("pendant la rafale, les gestes tournent", busy_cells > 0, "%.1f cases en cours en moyenne" % (busy_cells / float(frames)))
	d = _until_idle(board, 8.0)
	_check("la rafale finie, rien ne reste empilé : tout est posé en moins de 6 s", d >= 0.0 and d <= 6.0, "%.2f s" % d)
	_step(board, 0.3)
	_check("et le tableau montre les bonnes valeurs dans ses huit cases", not board.chalk_busy() and _all_right(board), _values(board))
	_pin = 0.0
	board.queue = [_soul(0), _soul(1), _soul(0)]
	board.capacity = 3
	board.chain_from = 0
	_step(board, 0.3)
	d = _until_idle(board, 8.0)
	_check("retour au calme", d >= 0.0 and _all_right(board), _values(board))

	# 7) les âmes partent : leur ligne s'efface
	board.queue = [_soul(1)]
	_check("un départ déclenche l'animation", _until_busy(board, 0.3))
	d = _until_idle(board, 6.0)
	_check("la ligne effacée reste vide", d >= 0.0 and board.shown_count(0) == "" and board.shown_count(2) == "1 âme", _values(board))
	_step(board, 5.0)
	_check("rien ne saute : la craie visible ne varie jamais de plus de 3 px d'une image à l'autre", _jump <= 3.0,
			"%.2f px (%s)" % [_jump, _jump_at])

	# 8) mouvements réduits : un fondu court, pas de geste, pas de ralenti
	_watch = false
	Access.reduced_motion = true
	board.chain_from = -1
	_check("mouvements réduits : le changement est quand même signalé", _until_busy(board, 0.3))
	_check("mouvements réduits : pas de geste (ni chiffon ni craie)", not board.chalk_gesture())
	d = _until_idle(board, 3.0)
	_check("mouvements réduits : fondu fini en moins de 0,7 s", d >= 0.0 and d <= 0.7, "%.2f s" % d)
	_check("mouvements réduits : la bonne valeur", board.shown_value(0) == "×1" and board.shown_value(1) == "×0,5", _values(board))
	_step(board, 0.2)
	_check("mouvements réduits : le fondu fini, le tableau est au repos", not board.animating())
	Access.reduced_motion = false
	board.chain_from = 0
	_until_busy(board, 0.3)
	_check("mouvements normaux : le geste est là", board.chalk_gesture())
	_until_idle(board, 6.0)

	# 9) tableau caché (étage pas encore acheté) : rien ne s'anime dans le vide, la valeur est à jour au retour
	board.visible = false
	board.chain_from = -1
	_step(board, 0.3)
	_check("caché : pas d'animation", not board.chalk_busy())
	board.visible = true
	_step(board, 0.3)
	_check("de retour : la valeur est déjà la bonne, sans animation", not board.chalk_busy() and board.shown_value(0) == "×1")

	# 10) la ligne du bas : le nombre d'âmes de l'émotion qui attendent dans la file
	_check("la ligne du bas : « 1 âme », « 2 âmes »", BoardLettres.count_text(1) == "1 âme" and BoardLettres.count_text(2) == "2 âmes")
	_check("aucune âme : pas de ligne", BoardLettres.count_text(0) == "")
	for n in [1, 2, 4]:
		var w := Ui.body.get_string_size(BoardLettres.count_text(n), HORIZONTAL_ALIGNMENT_LEFT, -1, BoardLettres.COUNT_FS).x
		if w > BoardLettres.COL_W - 7.0:
			_check("la ligne tient dans sa colonne", false, "%s : %.1f px" % [BoardLettres.count_text(n), w])

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
