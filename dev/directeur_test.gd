extends Node
## Commandes du Directeur et prochain dossier visible (point 8 c des murs de progression), en headless :
## une commande arrive (après les Tubes, au bout de quelques âmes, guichet visible, jamais pendant un récit), se remplit à
## la main et pas en automatique (bras, stagiaires), paie sa prime, survit à une sauvegarde, une seule à la fois ; chaque
## sorte compte ce qu'elle doit ; les textes tiennent (note ≤ 170 signes, fiche, pas de « je ») ; une réincarnation la
## retire. Au guichet : la fiche à sa place (au coin du guichet, avec la carte de pointage), tamponnée puis repartie ; la chemise du prochain dossier, ses cinq
## états, absente quand le dossier est parti.
## Lancer : godot --headless --path . res://dev/directeur_test.tscn

var _fails: int = 0
var _memos: Array[Dictionary] = []
var _arrived: int = 0
var _completed: Array = []


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Narrator.set_process(false)   # la file des notes ne se vide pas toute seule : on lit ce qui y entre
	Narrator.memo_posted.connect(func(m: Dictionary) -> void: _memos.append(m))
	Game.orders.arrived.connect(func(_o: Dictionary) -> void: _arrived += 1)
	Game.orders.completed.connect(func(o: Dictionary, paid: Dictionary) -> void: _completed.append([o, paid]))
	_test_texts()
	_test_arrival()
	_test_hand_only()
	_test_pause()
	_test_save()
	_test_kinds()
	_test_pick()
	_test_withdraw()
	await _test_screen()
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


## Une partie au milieu du jeu : étages jusqu'aux Tubes (ou plus), de quoi produire.
func _mid_game(levels: Array = [20, 10, 8, 4, 0, 0, 0, 0]) -> void:
	Game.from_dict({"levels": levels, "ee": BigNum.from_float(1.0e6).to_save(),
			"ee_lifetime": BigNum.from_float(1.0e7).to_save(), "events_fired": ["start", "floor_3"]})
	Game.story_reading = false
	Game.capsule_hold = false
	Narrator._queue.clear()
	Narrator._gap = 0.0
	_memos.clear()


## Longueur lue d'une note : une icône de monnaie ({ee}…) compte pour un signe.
func _shown_length(text: String) -> int:
	var s := text
	for tok: String in CurrencyIcons.TOKENS:
		s = s.replace(tok, "◆")
	return s.length()


func _hand(extra: Dictionary = {}) -> Dictionary:
	var info := {"emotion": 0, "impatient": false, "extra": 1.0, "mistakes": 0, "item": -1, "by_arm": false, "perso": ""}
	info.merge(extra, true)
	return info


# 1) les textes : notes courtes, voix de la Direction, fiche lisible
func _test_texts() -> void:
	_mid_game()
	var long_notes: Array[String] = []
	var je: Array[String] = []
	var unfit: Array[String] = []
	var max_len := 0
	var big := {"ee": BigNum.from_float(9.99e35), "pn": BigNum.zero(), "tk": 0}   # « 999Dc » : le plus long des montants
	for spec: Dictionary in OrdersData.KINDS:
		var kind := String(spec["kind"])
		var notes: Array = spec["notes"]
		for v in notes.size():
			for emo in ([0, 1, 2, 3] if kind == "emotion" else [-1]):
				var order := {"kind": kind, "goal": int(spec["goal"][1]), "count": 0, "emotion": emo, "variant": v,
						"ee": big["ee"], "pn": big["pn"], "tk": 0}
				var text := DirectorOrders.note_text(order)
				var n := _shown_length(text)
				max_len = maxi(max_len, n)
				if n > 170:
					long_notes.append("%s/%d (%d)" % [kind, v, n])
				var low := " " + text.to_lower().replace(",", " ").replace(".", " ").replace("'", "' ") + " "
				if " je " in low or " j' " in low or " moi " in low:
					je.append("%s/%d" % [kind, v])
				if not ("Prime :" in text and CurrencyIcons.has_token(text)):
					unfit.append("%s/%d sans prime" % [kind, v])
				# les cases de l'étiquette du coin (commande_place_test vérifie aussi la barre, le tampon, la carte)
				var cells: Dictionary = DirectorOrder.CELLS
				var label := DirectorOrders.label_text(order)
				var dot := DirectorOrder.DOT_W if emo >= 0 else 0.0
				if Ui.body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > (cells["label"] as Rect2).size.x - dot:
					unfit.append("titre « %s »" % label)
				order["count"] = int(spec["goal"][1])
				var prog := DirectorOrder.progress_for(order)
				if Ui.body.get_string_size(prog, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > (cells["progress"] as Rect2).size.x:
					unfit.append("compte « %s »" % prog)
				if DirectorOrders.tooltip_text(order).is_empty() or "{" in DirectorOrders.tooltip_text(order):
					unfit.append("infobulle %s" % kind)
	var first := _shown_length(DirectorOrders.note_text({"kind": "sans_faute", "goal": 80, "first": true, "ee": big["ee"], "pn": big["pn"], "tk": 0}))
	_check("notes de commande : 170 signes au plus, prime comprise (une icône compte pour un signe)", long_notes.is_empty()
			and first <= 170, "la plus longue : %d ; %s" % [maxi(max_len, first), ", ".join(long_notes)])
	_check("la Direction ne dit jamais « je »", je.is_empty(), ", ".join(je))
	_check("fiche : titre, compte et prime tiennent ; infobulle en toutes lettres", unfit.is_empty(), ", ".join(unfit))
	var prime := DirectorOrders.prime_text({"ee": BigNum.from_float(1.0e15), "pn": BigNum.zero(), "tk": 0})
	_check("la prime tient sur la fiche à 14 px, icône comprise",
			CurrencyIcons.width(prime, 14) <= (DirectorOrder.CELLS["prime"] as Rect2).size.x, prime)
	_check("« d'Espoir », « de Joie »", OrdersData.fill("{de_emo}", 1, 3) == "d'Espoir" and OrdersData.fill("{de_emo}", 1, 0) == "de Joie")


# 2) l'arrivée : après les Tubes, au bout de quelques âmes, au calme
func _test_arrival() -> void:
	Game.from_dict({"ee": BigNum.from_float(1.0e12).to_save()})
	Game.capsule_hold = false
	Game.story_reading = false
	_arrived = 0
	_check("sauvegarde neuve : aucune commande, la première au bout de 10 âmes, sans pause", not Game.orders.has_order()
			and Game.orders.souls_left == DirectorOrders.FIRST_GAP and Game.orders.done == 0 and Game.orders.wait_left == 0.0)
	for i in 30:
		Game.serve_soul(_hand())
	_check("avant les Tubes : rien, même après des âmes servies", not Game.orders.unlocked() and not Game.orders.try_issue(true)
			and Game.orders.souls_left == DirectorOrders.FIRST_GAP)
	for i in 4:
		Game.buy(i, 1)
	_check("les Tubes ouvrent les commandes", Game.orders.unlocked())
	_check("pas tout de suite", not Game.orders.try_issue(true))
	for i in DirectorOrders.FIRST_GAP:
		Game.serve_soul(_hand({"by_arm": i % 2 == 0}))   # le bras fait aussi passer le temps des commandes
	_check("10 âmes plus tard, c'est son tour", Game.orders.souls_left == 0)
	_check("pas sous un écran ouvert", not Game.orders.try_issue(false) and _arrived == 0)
	Game.story_reading = true
	_check("pas pendant un récit", not Game.orders.try_issue(true) and _arrived == 0)
	Game.story_reading = false
	Narrator._gap = 0.0
	_memos.clear()
	_check("guichet visible, pas de récit : elle arrive", Game.orders.try_issue(true) and _arrived == 1 and Game.orders.has_order())
	var o := Game.orders.active
	_check("la première : « sans erreur », avec sa note de bienvenue", String(o["kind"]) == "sans_faute" and bool(o["first"]))
	_check("la note de service part, signée de la Direction, prime comprise", _memos.size() == 1
			and String(_memos[0]["from"]) == "La Direction" and "Prime :" in String(_memos[0]["text"]),
			"%s" % [_memos])
	_check("hors catalogue : elle n'entre pas au Registre", not "" in Game.memos_seen)
	_check("une seule à la fois", not Game.orders.try_issue(true) and _arrived == 1)
	Game.orders.souls_left = 0
	_check("même si son tour revient", not Game.orders.try_issue(true) and _arrived == 1)


# 3) à la main seulement
func _test_hand_only() -> void:
	var o := Game.orders.active
	var goal := int(o["goal"])
	Game.serve_soul(_hand({"by_arm": true}))
	_check("servie par le bras : ne compte pas", int(Game.orders.active["count"]) == 0)
	Game.serve_soul(_hand({"mistakes": 1}))
	_check("à la main avec une erreur : ne compte pas (sans erreur)", int(Game.orders.active["count"]) == 0)
	Game.serve_soul(_hand())
	_check("à la main, sans erreur : compte", int(Game.orders.active["count"]) == 1)
	Game.orders.active["count"] = goal - 1
	var ee0 := Game.ee
	var promised: BigNum = Game.orders.active["ee"]
	_completed.clear()
	var reward := Game.serve_soul(_hand())
	_check("la dernière âme la remplit", _completed.size() == 1 and not Game.orders.has_order())
	var paid: BigNum = _completed[0][1]["ee"] if _completed.size() == 1 else BigNum.zero()
	_check("prime versée : au moins la prime promise", paid.gte(promised) and not paid.is_zero()
			and Game.ee.gte(ee0.add(reward).add(promised).mul_f(0.999)), "%s promis, %s versé" % [promised.format(), paid.format()])
	_check("une commande honorée ; la suivante au bout de 45 âmes et de la pause", Game.orders.done == 1
			and Game.orders.souls_left == DirectorOrders.GAP_SOULS and Game.orders.wait_left == DirectorOrders.GAP_SECONDS)
	_check("une prime vaut quelques minutes de production",
			paid.to_float() >= Game.total_prod().to_float() * 60.0 and paid.to_float() <= Game.total_prod().to_float() * 900.0 + 1.0e4,
			"%.0f s" % (paid.to_float() / maxf(Game.total_prod().to_float(), 1e-9)))
	var spec := OrdersData.by_kind("sans_faute")
	var calm: BigNum = DirectorOrders.reward_for(spec, 40)["ee"]
	Game.buff_mult_val = 3.0   # juste après une réparation : production ×3 quelques secondes
	Game._prod_frame = -1
	var boosted: BigNum = DirectorOrders.reward_for(spec, 40)["ee"]
	Game.buff_mult_val = 1.0
	Game._prod_frame = -1
	_check("le coup de fouet « Restauré » ne gonfle pas la prime", absf(boosted.to_float() / calm.to_float() - 1.0) < 0.001,
			"%s au calme, %s pendant le coup de fouet" % [calm.format(), boosted.format()])


# 3 b) jamais toutes les minutes : entre deux commandes, une pause en temps de jeu, en plus des 45 âmes
func _test_pause() -> void:
	_order("sans_faute", 1)
	_arrived = 0
	Game.serve_soul(_hand())
	_check("honorée : la pause commence", not Game.orders.has_order() and Game.orders.wait_left == DirectorOrders.GAP_SECONDS)
	for i in DirectorOrders.GAP_SOULS:
		Game.serve_soul(_hand({"by_arm": true}))
	_check("les 45 âmes servies d'un trait : pas encore", Game.orders.souls_left == 0 and not Game.orders.try_issue(true)
			and _arrived == 0)
	Game.orders.tick(DirectorOrders.GAP_SECONDS - 1.0)
	_check("une seconde avant la fin de la pause : toujours rien", not Game.orders.try_issue(true) and _arrived == 0,
			"%.1f s" % Game.orders.wait_left)
	var left := Game.orders.wait_left
	Game._process(0.5)
	_check("le temps de jeu la fait passer", is_equal_approx(Game.orders.wait_left, left - 0.5), "%.2f s" % Game.orders.wait_left)
	Game.orders.tick(1.0)
	_check("pause finie, âmes servies : elle arrive", Game.orders.wait_left == 0.0 and Game.orders.try_issue(true) and _arrived == 1)
	# l'inverse : la pause est finie, mais les âmes ne sont pas servies
	Game.orders.active["count"] = int(Game.orders.active["goal"]) - 1
	Game.orders._advance()
	Game.orders.tick(DirectorOrders.GAP_SECONDS * 3.0)
	_check("pause finie sans les âmes : rien", Game.orders.wait_left == 0.0 and Game.orders.souls_left == DirectorOrders.GAP_SOULS
			and not Game.orders.try_issue(true) and _arrived == 1)
	for i in DirectorOrders.GAP_SOULS:
		Game.serve_soul(_hand())
	_check("les deux : elle arrive", Game.orders.try_issue(true) and _arrived == 2)
	Game.orders.tick(DirectorOrders.GAP_SECONDS)
	_check("une commande en cours ne remet pas de pause", Game.orders.wait_left == 0.0)
	_check("une pause de 4 à 6 min de jeu", DirectorOrders.GAP_SECONDS >= 240.0 and DirectorOrders.GAP_SECONDS <= 360.0,
			"%.0f s" % DirectorOrders.GAP_SECONDS)


# 4) sauvegarde et rechargement, valeurs par défaut
func _test_save() -> void:
	_mid_game()
	seed(5)
	Game.orders.done = 4
	Game.orders.issue("emotion")
	Game.orders.active["emotion"] = 2
	Game.orders.active["count"] = 3
	var before := Game.orders.active.duplicate()
	Game.orders.souls_left = 0
	SaveManager.save_game()
	Game.from_dict({})
	_check("partie neuve : plus de commande", not Game.orders.has_order() and Game.orders.done == 0)
	SaveManager.load_game()
	var a := Game.orders.active
	_check("rechargée : la même commande, au même compte", not a.is_empty() and String(a["kind"]) == "emotion"
			and int(a["goal"]) == int(before["goal"]) and int(a["count"]) == 3 and int(a["emotion"]) == 2
			and int(a["variant"]) == int(before["variant"]), "%s" % [a])
	_check("et la même prime", (a["ee"] as BigNum).format() == (before["ee"] as BigNum).format())
	_check("et le reste de l'état", Game.orders.done == 4 and Game.orders.recent.has("emotion"))
	Game.orders.active = {}
	Game.orders.souls_left = 7
	Game.orders.wait_left = 123.5
	SaveManager.save_game()
	Game.from_dict({})
	_check("partie neuve : pas de pause", Game.orders.wait_left == 0.0)
	SaveManager.load_game()
	_check("rechargée en pleine pause : la même pause, les mêmes âmes", is_equal_approx(Game.orders.wait_left, 123.5)
			and Game.orders.souls_left == 7, "%.1f s, %d âmes" % [Game.orders.wait_left, Game.orders.souls_left])
	Game.from_dict({"orders": {"active": {}, "done": 3, "souls_left": 12, "recent": []}})
	_check("sauvegarde d'avant la pause : pas de pause, ses âmes gardées", Game.orders.wait_left == 0.0
			and Game.orders.souls_left == 12 and Game.orders.done == 3)
	Game.from_dict({"levels": [5, 0, 0, 0, 0, 0, 0, 0], "events_fired": ["start"]})
	_check("ancienne sauvegarde sans « orders » : valeurs par défaut", not Game.orders.has_order()
			and Game.orders.done == 0 and Game.orders.souls_left == DirectorOrders.FIRST_GAP and Game.orders.recent.is_empty()
			and Game.orders.wait_left == 0.0)
	Game.from_dict({"orders": {"active": {"kind": "inconnue", "goal": 3}, "done": -2, "souls_left": 9999, "recent": ["x", "nuit"],
			"wait_left": 99999}})
	_check("champs faux ou inconnus : ignorés, bornés", not Game.orders.has_order() and Game.orders.done == 0
			and Game.orders.souls_left == DirectorOrders.GAP_SOULS and Game.orders.recent.size() == 1
			and Game.orders.recent[0] == "nuit" and Game.orders.wait_left == DirectorOrders.GAP_SECONDS)
	Game.from_dict({"orders": {"wait_left": -4.0}})
	_check("pause négative : zéro", Game.orders.wait_left == 0.0)


## Pose une commande `kind` neuve (objectif `goal`) dans une partie au milieu du jeu.
func _order(kind: String, goal: int = 3, levels: Array = [20, 10, 8, 4, 2, 2, 2, 1]) -> void:
	_mid_game(levels)
	Game.orders.issue(kind)
	Game.orders.active["goal"] = goal


func _count() -> int:
	return int(Game.orders.active.get("count", -1))


# 5) ce que chaque sorte compte
func _test_kinds() -> void:
	_order("emotion")
	Game.orders.active["emotion"] = 3
	Game.serve_soul(_hand({"emotion": 1}))
	Game.serve_soul(_hand({"emotion": 3, "by_arm": true}))
	Game.serve_soul(_hand({"emotion": 3, "mistakes": 2}))
	_check("émotion : seule l'émotion demandée, à la main, compte (même avec des erreurs)", _count() == 1)

	_order("rythme")
	_check("rythme : ×3 ou plus", Game.orders.counts_soul("rythme", {"combo": 3}) and not Game.orders.counts_soul("rythme", {"combo": 2}))
	_order("affinite")
	_check("affinité : sous le tampon d'Affinité", Game.orders.counts_soul("affinite", {"chain": 1})
			and not Game.orders.counts_soul("affinite", {"chain": 0}))

	_order("bourse")
	Game.play_clock = Game.MARKET_PERIOD * 0.25   # Joie au plus haut, Fierté au plus bas
	Game.serve_soul(_hand({"emotion": 0}))
	Game.serve_soul(_hand({"emotion": 2}))
	_check("bourse : quand le cours dépasse ×1", _count() == 1, "Joie ×%.2f, Fierté ×%.2f" % [Game.market_mult(0), Game.market_mult(2)])

	_order("nuit")
	Game.serve_soul(_hand({"perso": "hibou"}))
	Game.serve_soul(_hand({"perso": "raton", "by_arm": true}))
	Game.serve_soul(_hand({"perso": "koala"}))
	_check("nuit : une âme de nuit, à la main", _count() == 1)

	_order("capsules")
	Game.capsules_waiting = 1   # (les capsules attendent sur le guichet depuis le 11 déc. : plus de capsule_live)
	Game.open_capsule()
	_check("capsules : une capsule ouverte", _count() == 1)

	_order("reparation")
	Game.pn = BigNum.from_float(1000.0)
	Game.start_job(1, 3, 0, -1)
	Game.job_slip()   # un faux pas : c'est fait à la main quand même
	for i in 3:
		Game.job_piece_placed()
	Game._tick_repair(1000.0)
	_check("réparation : à la main, faux pas compris", _count() == 1)
	Game.equipment["stagiaire_assembleur"] = 3   # un fragment toutes les 3,5 s
	Game.invalidate()
	Game.start_job(2, 3, 0, -1)
	for i in 3:
		Game._tick_repair(3.6)   # le stagiaire pose tout, seul
	var alone := Game.has_job() and bool(Game.current_job.get("assembled", false))
	Game._tick_repair(1000.0)
	_check("réparation : le stagiaire assembleur seul ne compte pas", alone and not Game.has_job() and _count() == 1)
	Game.start_job(3, 3, 0, -1)
	Game._tick_repair(3.6)
	Game.job_piece_placed()
	Game.job_piece_placed()
	Game._tick_repair(1000.0)
	_check("réparation : le stagiaire aide, un fragment posé à la main suffit", _count() == 2)
	Game.equipment.erase("stagiaire_assembleur")
	Game.invalidate()

	_order("formulaires")
	Game.minigame_reward("formulaires", 0.2)
	Game.minigame_reward("fiche", 1.0)
	Game.minigame_reward("recu", 1.0)
	Game.minigame_reward("formulaires", 0.8)
	_check("formulaires : une pile tamponnée avec soin", _count() == 1)

	_order("fiche")
	Game.minigame_reward("fiche", 0.2)
	_check("archives : une fiche retrouvée", _count() == 1)

	_order("papillon", 1)
	_completed.clear()
	Game.minigame_reward("papillon", 0.4)
	_check("papillon : raccompagné, la commande est honorée", _completed.size() == 1 and not Game.orders.has_order())

	# primes : Poussière, Tampons après la première réincarnation
	_mid_game([20, 10, 8, 4, 2, 2, 2, 1])
	var pn := DirectorOrders.reward_for(OrdersData.by_kind("reparation"), 8)
	_check("réparations : une prime en Poussière", not (pn["pn"] as BigNum).is_zero() and (pn["ee"] as BigNum).is_zero())
	Game.prestige_count = 1
	Game.tk = 200
	var tk := DirectorOrders.reward_for(OrdersData.by_kind("formulaires"), 2)
	_check("formulaires après une réincarnation : des Tampons Karmiques (3 %)", int(tk["tk"]) == 6, "%d" % int(tk["tk"]))
	Game.orders.issue("formulaires")
	Game.orders.active["count"] = 1
	var tk0 := Game.tk
	Game.minigame_reward("formulaires", 1.0)
	_check("et ils sont versés", Game.tk == tk0 + 6 and Game.tk_cycle >= 6)


# 6) le tirage : jamais une commande impossible ni la même deux fois de suite
func _test_pick() -> void:
	_mid_game([20, 10, 8, 4, 0, 0, 0, 0])
	var bad: Array[String] = []
	var seen := {}
	for i in 300:
		Game.orders.recent.assign(["nuit", "emotion"])
		var k := Game.orders._pick_kind()
		seen[k] = true
		if k in ["nuit", "emotion", "affinite", "bourse", "formulaires", "fiche"]:
			bad.append(k)
	_check("sans Amours, Rêves, Archives ni Direction : jamais leurs commandes ; jamais les deux dernières", bad.is_empty(),
			", ".join(bad))
	_check("et de la variété", seen.size() >= 4, "%s" % [seen.keys()])
	var off: Array[String] = []
	for spec: Dictionary in OrdersData.KINDS:
		for d in [0, 3, 8, 20]:
			Game.orders.done = d
			var g := Game.orders.goal_for(spec)
			if g < int(spec["goal"][0]) or g > int(spec["goal"][1]) or (g >= 20 and g % 5 != 0):
				off.append("%s %d" % [spec["kind"], g])
	_check("objectifs dans leur fourchette, ronds au-delà de 20", off.is_empty(), ", ".join(off))


# 7) une réincarnation retire la commande, sans prime
func _test_withdraw() -> void:
	_order("sans_faute", 50)
	Game.orders.active["count"] = 49
	var ee0 := Game.ee
	Game.prestiged.emit(3)
	_check("réincarnation : commande retirée, sans prime", not Game.orders.has_order() and Game.ee.format() == ee0.format()
			and Game.orders.souls_left == DirectorOrders.FIRST_GAP)
	_check("et la pause avant la suivante", Game.orders.wait_left == DirectorOrders.GAP_SECONDS)


# 8) au guichet : la fiche épinglée, la chemise du prochain dossier
func _test_screen() -> void:
	seed(2)   # les âmes tirées au guichet : jamais un Dossier Prioritaire par hasard (son récit gèlerait tout)
	_mid_game([20, 10, 8, 4, 2, 0, 0, 0])
	Game.dossiers_done = [100]
	Game.souls_since_dossier = 0
	Game.ee_lifetime = BigNum.from_float(1.0e7)
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.5)
	var slip: DirectorOrder = null
	for c in main.get_children():
		if c is DirectorOrder:
			slip = c
	var counter: Counter = main._counter
	# la place de la fiche : au coin du guichet, pendue à son clou au-dessus de la carte de pointage (vérifiée en détail par
	# commande_place_test)
	var home := DirectorOrder.RECT
	_check("la fiche est au coin du guichet, devant sa façade", slip != null and slip.get_index() > counter.get_index())
	_check("hors d'une vraie partie, aucune commande n'arrive", not Game.orders.has_order() and not slip.visible)
	Game.orders.souls_left = 0
	DirectorOrder.force_live = true
	Game.story_reading = true
	slip._process(0.016)
	_check("pendant un récit, rien n'arrive", not Game.orders.has_order())
	Game.capsule_hold = true
	Game.story_reading = false
	slip._process(0.016)
	_check("sous un écran ouvert non plus", not Game.orders.has_order())
	Game.capsule_hold = false
	Narrator._gap = 0.0
	_memos.clear()
	await _wait(0.1)
	_check("elle arrive", Game.orders.has_order() and slip.visible)
	_check("elle descend sur son clou, d'un rien plus haut", slip.position.y < home.position.y - 0.5, "y %.1f" % slip.position.y)
	await _wait(DirectorOrder.DROP_TIME + 0.2)
	var r := Rect2(slip.position, slip.size)
	_check("posée à sa place", r.is_equal_approx(home) and slip.scale.is_equal_approx(Vector2.ONE), "%s" % [r])
	_check("au coin du guichet, entre la fiche de l'âme, l'aimant du Tri et le tapis",
			r.position.x >= 0.0 and r.end.x <= 88.0 and r.position.y >= 451.0 and r.end.y <= 567.0, "%s" % [r])
	_check("infobulle : la consigne en toutes lettres", "Commande de la Direction" in slip.tooltip_text and not "{" in slip.tooltip_text)
	var asked: Array = []
	slip.read_requested.connect(func(f: String, t: String) -> void: asked.append([f, t]))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	slip._gui_input(click)
	_check("un clic relit la note", asked.size() == 1 and String(asked[0][1]) == DirectorOrders.note_text(Game.orders.active))
	Game.orders.active["count"] = int(Game.orders.active["goal"]) - 1
	var kind := String(Game.orders.active["kind"])
	match kind:
		"capsules":
			Game.capsules_waiting = 1
			Game.open_capsule()
		"reparation":
			Game.orders._on_repair_finished({"fragments": 3}, {"clean": true})
		"papillon", "fiche", "formulaires":
			Game.minigame_reward(kind, 1.0)
		_:
			Game.orders._advance()
	await _wait(0.4)
	_check("remplie : la fiche est tamponnée « %s »" % DirectorOrder.STAMP_WORD, slip._honored and slip._stamp_k > 0.9 and slip.visible, kind)
	await _wait(DirectorOrder.HOLD_DONE + 0.8)
	_check("puis elle repart", not slip.visible)

	# la chemise du prochain dossier
	var folder: DossierFolder = null
	for c in counter.get_children():
		if c is DossierFolder:
			folder = c
	_check("la chemise est posée sur le guichet", folder != null)
	var sizes := {}
	for i in DossierFolder.STATES:
		var t: Texture2D = folder._tex[i]
		if t != null:
			sizes[t.get_size()] = true
	_check("ses cinq images existent, toutes au même cadre (double du jeu)", folder._tex.all(func(t: Texture2D) -> bool: return t != null)
			and sizes.size() == 1 and sizes.keys()[0] == DossierFolder.FRAME.size * DecorData.TEX_SCALE, "%s" % [sizes.keys()])
	# [decor] sa pile de formulaires est sur le petit classeur, qui arrive en cours de partie : pas de classeur, pas de chemise
	Game.souls_since_dossier = 60
	Game.decor_pieces.erase("classeur_petit")
	_check("sans le petit classeur : pas de chemise", DossierFolder.wanted_state(counter) == -1)
	Game.decor_pieces.append("classeur_petit")
	var states := []
	for n in [0, 30, 60, 90, 110, 200]:
		Game.souls_since_dossier = n
		states.append(DossierFolder.wanted_state(counter))
	_check("elle se remplit avec les âmes servies (seuil 125), cachetée sur la fin", str(states) == str([0, 1, 2, 3, 4, 4]),
			"%s" % [states])
	Game.dossiers_done = []
	Game.souls_since_dossier = 20
	_check("avant le premier dossier, sur le seuil de 40", DossierFolder.wanted_state(counter) == 2)
	Game.waiting.append({"uid": 999, "emotion": 1, "dossier": 100, "perso": "", "seed": 1})
	_check("le dossier attend en salle d'attente : la chemise n'est plus là", DossierFolder.wanted_state(counter) == -1)
	Game.waiting.clear()
	Game.levels[Game.F_WORKSHOP] = 0
	_check("sans Atelier : pas de chemise", DossierFolder.wanted_state(counter) == -1)
	Game.levels[Game.F_WORKSHOP] = 8
	Game.dossiers_done.assign(DossiersData.DOSSIERS.map(func(d: Dictionary) -> int: return int(d["id"])))
	_check("les quinze dossiers restaurés : plus de chemise", DossierFolder.wanted_state(counter) == -1)
	Game.dossiers_done = [100]
	Game.souls_since_dossier = 112
	await _wait(0.6)
	_check("à l'écran : l'état voulu, avec son infobulle", folder.shown_state == DossierFolder.wanted_state(counter)
			and folder.tooltip_text.begins_with("Le prochain Dossier Prioritaire"), "%d" % folder.shown_state)
	var tips: Array[String] = []
	for s in DossierFolder.STATES:
		var tip := DossierFolder.tip_for(s)
		if tip.is_empty() or tip.length() > 170:
			tips.append("%d" % s)
		for digit in "0123456789":
			if digit in tip:
				tips.append("chiffre dans %d" % s)
	_check("infobulles : sans chiffre, sans rien dire du dossier", tips.is_empty(), ", ".join(tips))
	DirectorOrder.force_live = false
	Access.reduced_motion = was_reduced
	main.queue_free()
	await get_tree().process_frame
