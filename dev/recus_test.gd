extends Node
## Vérifie en headless la logique du prototype « reçus à tamponner et carte de pointage » (`ReceiptTray`), et qu'il
## est éteint par défaut : la scène du jeu ne crée la pile de reçus que si `ReceiptTray.enabled` est vrai.

var _bad: int = 0


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "ÉCHEC ") + what)
	if not ok:
		_bad += 1


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.levels[0] = 10
	Game.invalidate()
	var tray := ReceiptTray.new()
	add_child(tray)
	_check(tray.pile == 0 and not tray.stamp(), "pile vide : le tampon ne fait rien")
	Game.soul_served.emit(BigNum.zero(), {})
	_check(tray.pile == 1, "une âme servie laisse un reçu")
	for i in 8:
		tray.add_receipt()
	_check(tray.pile == 5, "la pile s'arrête à cinq reçus")
	Game.soul_served.emit(BigNum.zero(), {})
	_check(tray.pile == 5, "pile pleine : une âme servie n'ajoute ni ne retire rien")
	# gain d'un reçu : exactement Game.minigame_reward("recu", 1)
	var attendu: String = Game.base_soul_reward().mul_f(2.0).add(Game.total_prod().mul_f(3.0)).format()
	Access.reduced_motion = true
	_check(tray.stamp(), "un clic tamponne le reçu du dessus")
	_check((tray.last_reward["ee"] as BigNum).format() == attendu, "gain d'un reçu = 2 × base + 3 s de production (%s)" % attendu)
	_check(tray.pile == 4 and tray.card == 1, "le reçu tamponné remplit une case de la carte")
	for i in 9:
		tray.add_receipt()
		tray.stamp()
	_check(tray.cards_done == 1 and tray.card == 0, "dix cases : la carte est validée, une carte neuve la remplace")
	# avec les mouvements : le reçu vole, puis se pose
	Access.reduced_motion = false
	tray.add_receipt()
	var c0: int = tray.card
	tray.stamp()
	_check(tray._fly.size() == 1, "mouvements normaux : le reçu vole vers la carte")
	tray._process(0.5)
	_check(tray._fly.is_empty() and tray.card == c0 + 1, "le reçu se pose, la case est remplie")
	for i in 400:
		tray._process(0.05)
	_check(tray._drop == 0.0 and tray._gains.is_empty() and tray._full_t == 0.0, "au repos, plus rien ne s'anime (aucun redessin)")
	tray.queue_free()
	# éteint par défaut : la scène du jeu n'a pas de pile de reçus ; allumé : elle est posée sur le bureau
	_check(not ReceiptTray.enabled, "le prototype est éteint par défaut")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(main.get_node_or_null("ReceiptTray") == null, "éteint : aucune pile de reçus dans la scène du jeu")
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	ReceiptTray.enabled = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(main.get_node_or_null("ReceiptTray") is ReceiptTray, "allumé : la pile de reçus est dans la scène du jeu")
	main.queue_free()
	ReceiptTray.enabled = false
	await get_tree().process_frame
	print("PROBLÈMES: %d" % _bad)
	get_tree().quit()
