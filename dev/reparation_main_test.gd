extends Node
## L'Atelier, décisions du 11 déc. 2026 (headless) :
## - réparer à la main paie : à la fin, la prime du mini-jeu, Game.minigame_reward("reparation", q), soit 40 s de
##   production (et deux gains d'âme) pour q = 1 ; q = étapes faites à la main / (étapes + faux pas) ; ce que pose le
##   stagiaire assembleur n'y compte pas (seul, il ne touche rien) ; une ancienne sauvegarde garde un compte juste ;
## - le tampon « À RÉPARER » bat une fois toutes les 4 s, dès qu'il paraît, et jamais en mouvements réduits.
## Lancer : godot --headless --path . res://dev/reparation_main_test.tscn

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Écart relatif entre deux montants.
static func _gap(a: BigNum, b: BigNum) -> float:
	return absf(a.to_float() - b.to_float()) / maxf(absf(b.to_float()), 1e-9)


## Une tasse en 4 étapes : `hand` faites à la main, les autres par le stagiaire assembleur, et `slips` faux pas ; puis
## la fin de la réparation. Renvoie q, la prime attendue (au taux du moment), l'Éther versé et le résumé de la fin.
func _repair(hand: int, slips: int) -> Dictionary:
	Game.current_job = {}
	Game.start_job(16, 4, 0, -1)
	for k in slips:
		Game.job_slip()
	for k in 4:
		Game.job_piece_placed(k < hand)
	var q := Game.repair_quality(Game.current_job)
	var expect := Game.base_soul_reward().mul_f(2.0 * q).add(Game.total_prod().mul_f(40.0 * q))
	var ee0 := Game.ee.copy()
	var got: Array = []
	var cb := func(_j: Dictionary, s: Dictionary) -> void: got.append(s)
	Game.repair_finished.connect(cb)
	Game._finish_repair()
	Game.repair_finished.disconnect(cb)
	return {"q": q, "expect": expect, "paid": Game.ee.sub(ee0), "sum": got[0] if got.size() == 1 else {}}


## Suit l'échelle du tampon pendant `dur` s : instants où un battement commence, échelle la plus grande, et la plus grande
## entre deux battements (de 0,75 s à 3,85 s après le début du dernier).
func _watch_badge(badge: Control, dur: float) -> Dictionary:
	var t := 0.0
	var starts: Array[float] = []
	var top := 1.0
	var calm := 1.0
	var up := false
	while t < dur:
		await get_tree().process_frame
		t += get_process_delta_time()
		var s := badge.scale.x
		if s > 1.002 and not up:
			starts.append(t)
		up = s > 1.002
		top = maxf(top, s)
		if not starts.is_empty() and t - starts[-1] > 0.75 and t - starts[-1] < 3.85:
			calm = maxf(calm, s)
	return {"starts": starts, "top": top, "calm": calm}


## Attend que le tampon paraisse (au plus 1 s).
func _until_shown(badge: Control) -> bool:
	for i in 100:
		if badge.is_visible_in_tree():
			return true
		await _wait(0.01)
	return false


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Game.levels[Game.F_COUNTER] = 10   # une production, pour que les 40 s comptent
	Game.levels[Game.F_WORKSHOP] = 1
	Game.invalidate()
	_check("une production en cours", Game.total_prod().to_float() > 0.0, Game.total_prod().format())

	# 1) la prime : tout à la main, sans faux pas = 40 s de production et deux gains d'âme
	var r := _repair(4, 0)
	_check("tout à la main, sans faux pas : q = 1", is_equal_approx(float(r["q"]), 1.0), "%.3f" % float(r["q"]))
	var full: BigNum = Game.minigame_reward("reparation", 0.0)["ee"]   # q = 0 : ne verse rien, ne sert qu'à vérifier
	_check("q = 0 ne verse rien", full.is_zero())
	_check("la prime versée vaut 40 s de production et deux gains d'âme", _gap(r["paid"], r["expect"]) < 1e-6,
			"%s pour %s" % [(r["paid"] as BigNum).format(), (r["expect"] as BigNum).format()])
	var sum: Dictionary = r["sum"]
	_check("le résumé de la fin porte la prime (pour l'Atelier et le bureau)", sum.get("ee") is BigNum
			and _gap(sum["ee"], r["paid"]) < 1e-9)
	r = _repair(2, 0)
	_check("moitié à la main, moitié par le stagiaire : q = 0,5, prime à moitié", is_equal_approx(float(r["q"]), 0.5)
			and _gap(r["paid"], r["expect"]) < 1e-6, "q=%.3f, %s" % [float(r["q"]), (r["paid"] as BigNum).format()])
	r = _repair(0, 0)
	_check("le stagiaire seul : rien", float(r["q"]) == 0.0 and (r["paid"] as BigNum).is_zero()
			and (r["sum"] as Dictionary).get("ee") is BigNum and ((r["sum"] as Dictionary)["ee"] as BigNum).is_zero())
	r = _repair(4, 4)
	_check("tout à la main mais quatre faux pas : q = 0,5", is_equal_approx(float(r["q"]), 0.5)
			and _gap(r["paid"], r["expect"]) < 1e-6, "q=%.3f" % float(r["q"]))
	r = _repair(4, 400)
	_check("faux pas sans fin : la prime tend vers zéro sans jamais être négative", float(r["q"]) > 0.0 and float(r["q"]) < 0.01)
	_check("qualité d'un travail vide : 0", Game.repair_quality({}) == 0.0)

	# 2) une sauvegarde d'avant (ni « hand » ni « slips ») : un travail propre a tout posé à la main
	Game.current_job = {}
	Game.start_job(16, 4, 0, -1)
	Game.job_piece_placed()
	Game.job_piece_placed()
	var d := Game.to_dict()
	var job: Dictionary = (d["current_job"] as Dictionary).duplicate()
	job.erase("hand")
	job.erase("slips")
	d["current_job"] = job
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check("ancienne sauvegarde, travail propre : ses étapes comptent à la main",
			int(Game.current_job.get("hand", -1)) == 2 and int(Game.current_job.get("slips", -1)) == 0)
	job["clean"] = false
	d["current_job"] = job
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check("ancienne sauvegarde, travail taché : rien ne compte à la main (pas de prime offerte)",
			int(Game.current_job.get("hand", -1)) == 0)
	Game.current_job["hand"] = 3
	Game.current_job["slips"] = 2
	Game.from_dict(JSON.parse_string(JSON.stringify(Game.to_dict())))
	_check("sauvegarde : les étapes à la main et les faux pas sont gardés",
			int(Game.current_job.get("hand", -1)) == 3 and int(Game.current_job.get("slips", -1)) == 2)
	Game.current_job = {}

	# 3) le tampon « À RÉPARER » : un battement toutes les 4 s
	Game.from_dict({})
	Game.levels[Game.F_WORKSHOP] = 1
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.jobs_done = 3                          # l'Atelier ne s'ouvre pas tout seul
	Game.invalidate()
	var rm := Access.reduced_motion
	Access.reduced_motion = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	var badge: Control = main._atelier_badge
	_check("tampon « À RÉPARER » trouvé, caché sans objet à réparer", badge != null and not badge.is_visible_in_tree())
	if badge == null:
		get_tree().quit(1)
		return
	Game.start_job(16, 4, 0, -1)
	_check("un objet attend : le tampon paraît", await _until_shown(badge))
	var w := await _watch_badge(badge, 0.8)
	_check("il bat dès qu'il paraît", float(w["top"]) > 1.02, "max %.3f" % float(w["top"]))
	main._open("Atelier")
	await _wait(0.4)
	_check("l'Atelier ouvert : le tampon s'efface", not badge.is_visible_in_tree())
	# mesuré au retour, à images régulières (l'arrivée de l'objet prépare l'Atelier : une image plus longue que les
	# autres peut y avaler le début du premier battement)
	(main._overlays["Atelier"] as Overlay).close()
	_check("l'Atelier refermé : il revient", await _until_shown(badge))
	w = await _watch_badge(badge, 4.7)
	var st: Array = w["starts"]
	_check("revenu, il bat tout de suite (il reprend au début)", st.size() >= 1 and float(st[0]) < 0.25, str(st))
	_check("puis une fois toutes les 4 s", st.size() == 2 and absf(float(st[1]) - float(st[0]) - 4.0) < 0.15, str(st))
	_check("un vrai battement, au repos entre deux", float(w["top"]) > 1.05 and float(w["calm"]) <= 1.0005,
			"max %.3f, entre deux %.4f" % [float(w["top"]), float(w["calm"])])
	Access.reduced_motion = true
	main._open("Atelier")
	await _wait(0.4)
	(main._overlays["Atelier"] as Overlay).close()
	await _until_shown(badge)
	w = await _watch_badge(badge, 4.6)
	_check("mouvements réduits : il ne bat jamais", float(w["top"]) <= 1.0005, "max %.4f" % float(w["top"]))
	Access.reduced_motion = false
	w = await _watch_badge(badge, 4.2)
	_check("mouvements réduits décochés en cours de partie : il rebat", float(w["top"]) > 1.05, "max %.3f" % float(w["top"]))
	Access.reduced_motion = rm

	Game.current_job = {}
	Game.job_cancelled.emit()
	main.queue_free()
	await _wait(0.2)
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
