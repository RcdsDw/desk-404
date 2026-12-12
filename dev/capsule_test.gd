extends Node
## Capsules de remerciement (étage Tubes, headless) : rien sans l'étage ; la première tombe 45 s après l'achat, les
## suivantes toutes les 2 à 4 min (plus souvent avec Courrier Express) ; elle vaut une minute de production (plus avec
## Gratitude, et une demi-minute de plus une fois le carnet complet), une sur quatre contient aussi de la Poussière avec le
## dossier de Tobias. Elle ne repart plus : jusqu'à trois attendent, et tant qu'elles y sont toutes les trois rien ne tombe.
## Chacune apporte un mot de merci, nouveau jusqu'au carnet complet (Registre). Rien ne tombe pendant un récit, sous un
## écran ouvert, en pause ni hors ligne. Au guichet (CapsuleTray, le panier à capsules du 11 déc. 2026) : le panier est
## posé au bout du plateau, sous la bouche du tube, sans rien cacher ; la capsule sort du tube, tombe dedans et s'entasse
## sur les autres sans dépasser de la paroi ; un « ! » rouge au-dessus tant qu'il en contient une ; un clic sur le panier
## ouvre celle du dessus et déplie le mot (petit bleu), qui évite la bulle de l'âme ; la nuit ; mouvements réduits.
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


# 6) le panier au guichet : ses images (deux styles), sa place au bout du plateau sous la bouche du tube, à droite de la
# tasse ; les trois capsules qui s'y entassent sans dépasser de la paroi ; le « ! » au-dessus ; rien de ce qui doit
# rester visible n'est caché. Les mesures viennent des pixels des images (panier, capsule), pas des constantes du code.
func _test_layout() -> void:
	var cap_tex: Texture2D = load(CapsuleTray.TEX) if ResourceLoader.exists(CapsuleTray.TEX) else null
	_check("l'image de la capsule existe", cap_tex != null)
	if cap_tex == null:
		return
	var used_cap := cap_tex.get_image().get_used_rect().size / DecorData.TEX_SCALE
	_check("une fois et demie l'ancienne (38 × 17) : 57 × 25 environ", absf(used_cap.x - 57.0) <= 2.0 and absf(used_cap.y - 25.5) <= 2.0,
			"%.0f × %.0f" % [used_cap.x, used_cap.y])
	for st: String in CapsuleTray.STYLES:
		var ok := true
		var size := Vector2.ZERO
		for part: String in ["fond", "devant"]:
			var p := CapsuleTray.basket_tex(part, st)
			var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
			ok = ok and t != null and p.contains(st) and p.contains(part)
			if t != null:
				ok = ok and (size == Vector2.ZERO or size == t.get_size())
				size = t.get_size()
		_check("panier « %s » : son fond et son devant, même cadre, au double du jeu" % st,
				ok and size == CapsuleTray.FRAME * DecorData.TEX_SCALE, "%s" % [size])
	_check("style inconnu : le panier d'osier", CapsuleTray.basket_tex("fond", "bidule") == CapsuleTray.basket_tex("fond", "osier"))
	# ce que le panier couvre vraiment à l'écran : ses pixels pleins (l'intérieur et le bord du fond, la paroi et le bord du
	# devant ; l'ombre pâle au sol n'en est pas). Le panier d'osier : les deux styles ont la même forme (panier.py).
	var back := (load(CapsuleTray.basket_tex("fond", "osier")) as Texture2D).get_image()
	var front := (load(CapsuleTray.basket_tex("devant", "osier")) as Texture2D).get_image()
	var basket := _basket_rect(back, front)
	var rim_y := _rim_row(back, front)   # la ligne du bord : là où le panier est le plus large
	print("  panier à l'écran : %s, bord à y %.0f" % [basket, rim_y])
	var mug: Rect2 = (DecorData.DESK_HOTSPOTS["desk_mug"] as Array)[1]
	_check("à droite de la tasse, sans la toucher", basket.position.x >= mug.end.x, "%.1f ≥ %.1f" % [basket.position.x, mug.end.x])
	# le bord droit du plateau est en biais : de (812, 389) au fond à (841, 430) devant (mesuré sur capture, au double)
	var foot_ok := true
	for x in range(int(basket.position.x), int(basket.end.x) + 1):
		for y in range(int(basket.end.y) - 4, int(basket.end.y)):
			if _in_basket(back, front, Vector2(x, y)):
				foot_ok = foot_ok and y <= 431 and float(x) <= 812.0 + (float(y) - 389.0) * 29.0 / 41.0
	_check("posé sur le plateau : son pied ne dépasse ni le bord avant ni le bout en biais", foot_ok and basket.end.y > 389.0)
	_check("sous la bouche du tube", absf(basket.get_center().x - FloorMarksData.MOUTH.x) <= 12.0,
			"milieu x %.0f, bouche x %.0f" % [basket.get_center().x, FloorMarksData.MOUTH.x])
	# les trois capsules : chacune dépasse du bord (on la voit), aucune ne passe à travers la paroi sous le bord ; la troisième
	# s'entasse plus haut que les deux autres
	var cap_img := cap_tex.get_image()
	_check("trois places dans le panier", CapsuleTray.POSES.size() == Game.CAPSULE_WAITING_MAX)
	var tops: Array[float] = []
	var boxes: Array[Rect2] = []
	var through: Array[String] = []
	var cap_pts: Array[Vector2] = []
	for k in CapsuleTray.POSES.size():
		var pts := _capsule_pixels(cap_img, CapsuleTray.pose_center(k), CapsuleTray.pose_angle(k))
		var box := Rect2(pts[0], Vector2.ZERO)
		var out := 0
		for p: Vector2 in pts:
			box = box.expand(p)
			if p.y > rim_y + 2.0 and not _in_basket(back, front, p):
				out += 1
		boxes.append(box)
		cap_pts.append_array(pts)
		tops.append(box.position.y)
		if out > 0:
			through.append("capsule %d : %d points" % [k, out])
		_check("la boîte de la place %d (CapsuleTray.pose_box) couvre son dessin" % k, CapsuleTray.pose_box(k).grow(0.5).encloses(box),
				"%s / %s" % [CapsuleTray.pose_box(k), box])
	_check("aucune capsule ne passe à travers la paroi, sous le bord", through.is_empty(), ", ".join(through))
	_check("chacune dépasse du bord : on la voit dans le panier", tops.max() < basket.position.y - 6.0, "%s" % [tops])
	_check("la troisième s'entasse sur les deux autres, plus haut", tops[2] < minf(tops[0], tops[1]), "%s" % [tops])
	_check("elles ne sont pas l'une sur l'autre : trois poses distinctes", CapsuleTray.pose_center(0).distance_to(CapsuleTray.pose_center(1)) > 4.0
			and absf(CapsuleTray.pose_angle(0) - CapsuleTray.pose_angle(1)) > 0.2)
	# la chute : de la bouche du tube, tout droit, dans la colonne que les stagiaires laissent libre
	var half_w := used_cap.y * 0.5
	_check("elle tombe tout droit de la bouche, dans la colonne laissée aux capsules (OfficeCrew.CAPSULE_X)",
			FloorMarksData.MOUTH.x - half_w >= OfficeCrew.CAPSULE_X.x and FloorMarksData.MOUTH.x + half_w <= OfficeCrew.CAPSULE_X.y)
	# le « ! » : au-dessus du bord, sur aucune capsule (ses pixels), aux deux places proposées
	var spot0 := CapsuleTray.bang_spot
	for spot: String in CapsuleTray.BANG_SPOTS:
		CapsuleTray.bang_spot = spot
		var br := CapsuleTray.bang_rect()
		var on_cap := 0
		for p: Vector2 in cap_pts:
			if br.has_point(p):
				on_cap += 1
		_check("« ! » (%s) : au-dessus du bord du panier, sans cacher de capsule" % spot, br.end.y <= rim_y and br.get_center().x >= basket.position.x
				and br.get_center().x <= basket.end.x and on_cap == 0, "%s, %d points de capsule dessous" % [br, on_cap])
	CapsuleTray.bang_spot = spot0
	var bang := CapsuleTray.bang_rect()
	_check("le « ! » est du rouge des tampons, comme les mots en rouge des récits (un seul rouge)",
			CapsuleTray.bang_color() == Access.stamp_col)
	# rien de ce qui doit rester visible n'est caché par le panier, ses capsules ou son « ! »
	var all := basket
	for b: Rect2 in boxes:
		all = all.merge(b)
	all = all.merge(bang)
	print("  le panier, ses trois capsules et son « ! » : %s" % [all])
	_check("CapsuleTray.footprint() couvre le panier, ses trois capsules et le « ! »", CapsuleTray.footprint().grow(0.5).encloses(all),
			"%s / %s" % [CapsuleTray.footprint(), all])
	var area := Rect2(Counter.CAPSULE_REST - Counter.CAPSULE_ZONE * 0.5, Counter.CAPSULE_ZONE)
	var area_ok := area.end.x <= 849.0 and area.position.x >= (DecorData.DESK_HOTSPOTS["desk_mug"][1] as Rect2).end.x   # le fil : x 849
	for spot: String in CapsuleTray.BANG_SPOTS:
		CapsuleTray.bang_spot = spot
		area_ok = area_ok and area.grow(0.5).encloses(CapsuleTray.footprint())
	CapsuleTray.bang_spot = spot0
	_check("Counter.CAPSULE_REST et CAPSULE_ZONE : le panier, ses capsules et son « ! » (à ses deux places), entre la tasse et le fil",
			area_ok, "%s" % [area])
	var guard := _guarded()
	var hits: Array[String] = []
	for name: String in guard:
		if all.intersects(guard[name]):
			hits.append("%s %s" % [name, guard[name]])
	_check("le panier, ses capsules et son « ! » ne cachent rien (%d éléments)" % guard.size(), hits.is_empty(), ", ".join(hits))
	# à trancher (rapport) : ce qui est derrière le plateau et que le panier recouvre forcément en partie
	var ghost := Rect2(StoryBench.FEET - SpiritView.FEET * StoryBench.SCALE, SpiritView.BOX * StoryBench.SCALE)
	for pair: Array in [["la commande du Directeur", DirectorOrder.rect_of()], ["le fantôme qui patiente (sa plus grande boîte)", ghost]]:
		var r: Rect2 = pair[1]
		if all.intersects(r):
			var o := all.intersection(r)
			print("  À TRANCHER : %s %s passe derrière le panier ou ses capsules : %.0f × %.0f px" % [pair[0], r, o.size.x, o.size.y])
	# le petit bleu : à gauche du panier, qu'il ne cache jamais (ni ses capsules ni son « ! ») ; hors de la bulle quand elle
	# est haute, sous elle quand elle descend, sans descendre sous le plateau
	var slip_hits: Array[String] = []
	var hi := Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 120.0)
	for h in [CapsuleTray.slip_height(1), CapsuleTray.slip_height(3)]:
		for bubble in [Rect2(), hi, Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 150.0), Rect2(Counter.BUBBLE_X, 180.0, Counter.BUBBLE_W, 200.0)]:
			var s := CapsuleTray.slip_rect(h, bubble)
			if s.intersects(CapsuleTray.footprint()):
				slip_hits.append("petit bleu/le panier")
			for name: String in ["la poire", "le tapis", "la Bourse", "la plaque GUICHET 404", "la fiche d'âme"]:
				if s.intersects(guard[name]):
					slip_hits.append("petit bleu/" + name)
			if s.end.x > 880.0 or s.position.y < 0.0:
				slip_hits.append("petit bleu hors du guichet")
	_check("le petit bleu ne cache ni le panier, ni la poire, ni le tapis, ni la Bourse, ni la plaque, ni la fiche", slip_hits.is_empty(),
			", ".join(slip_hits))
	var s1 := CapsuleTray.slip_rect(CapsuleTray.slip_height(3), hi)
	_check("petit bleu : à gauche du panier, hors de la bulle quand elle est haute, la tasse visible", s1.end.x <= basket.position.x
			and not s1.intersects(hi) and not s1.intersects(guard["la tasse"]), "%s" % [s1])
	var low := Rect2(Counter.BUBBLE_X, 160.0, Counter.BUBBLE_W, 170.0)
	var s2 := CapsuleTray.slip_rect(CapsuleTray.slip_height(2), low)
	_check("petit bleu : sous la bulle quand elle descend jusqu'à lui", not s2.intersects(low) and s2.end.y <= CapsuleTray.SLIP_LOW, "%s" % [s2])


## Ce que le panier ne doit pas cacher (rectangles à l'écran) : l'âme, sa bulle et sa fiche, le tapis et la poire, la
## façade, les achats et le décor du plateau, les reçus et la carte, les tampons d'état, les signes des mini-jeux, la
## chemise du prochain dossier, l'objet brisé, la porte et son affiche, et toutes les marques des étages (chaque palier).
func _guarded() -> Dictionary:
	var fs := Counter.STATUS_FS
	var fp := ReceiptTray.footprint()
	var g := {
		"l'âme et sa jauge": Rect2(309.0, 95.0, 260.0, 292.0),
		"la bulle (quatre lignes)": Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 126.0),
		"la fiche d'âme": DecorData.SOUL_FIT_LAYOUT["card"],
		"le tapis": DecorData.BELT_CLIP,
		"la poire": Rect2(DecorData.BUTTON_CENTER - Vector2.ONE * DecorData.BUTTON_RADIUS, Vector2.ONE * DecorData.BUTTON_RADIUS * 2.0),
		"le fil de la poire": Rect2(849.0, 0.0, 6.0, 460.0),
		"la Bourse": BoardLettres.RECT,
		"la plaque GUICHET 404": Rect2(340.0, 484.0, 200.0, 42.0),
		"la tasse": (DecorData.DESK_HOTSPOTS["desk_mug"] as Array)[1],
		"le tampon du bureau": DecorData.HOTSPOTS["stamp"],
		"le pot à crayons": Rect2(624.0, 340.0, 30.0, 74.0),
		"la sonnette": Rect2(563.0, 386.0, 45.0, 29.5),
		"la pile de reçus": fp["pile"],
		"la zone des reçus": fp["zone"],
		"la carte de pointage": fp["carte"],
		"le tampon Rythme": Counter.stamp_rect("Rythme ×5", Counter.COMBO_POS, fs),
		"le tampon Affinité": Counter.stamp_rect("Affinité ×7,75", Counter.CHAIN_POS, fs),
		"le tampon Restauré": Counter.stamp_rect("Restauré ×3  45s", Counter.BUFF_POS, fs),
		"le signe de la fiche égarée": MinigameSigns.rect_of("fiche"),
		"le signe des formulaires": MinigameSigns.rect_of("formulaires"),
		"la chemise du prochain dossier": DossierFolder.FRAME,
		"l'objet brisé qui attend": Rect2(DeskBrokenItem.SPOT - Vector2(28.0, 48.0), Vector2(56.0, 60.0)),
		"la porte de la salle d'attente": DoorData.FRAME,
		"l'affiche « Perdu ? »": DecorData.HOTSPOTS["poster"],
	}
	for m: String in FloorMarksData.MARKS:
		for t in range(1, FloorMarksData.TIER_COUNT + 1):
			var r := FloorMarks.rect_of(m, t)
			if r.size == Vector2.ZERO:   # aucune marque vivante (pas de scène) : la place de son dessin, telle quelle
				r = ((FloorMarksData.MARKS[m] as Dictionary)["rects"] as Array)[t - 1]
			var path := FloorMarksData.DIR + "%s_%d.png" % [m, t]
			var img: Image = (load(path) as Texture2D).get_image() if ResourceLoader.exists(path) else null
			if img != null and not img.is_empty():
				var u := img.get_used_rect()
				var k := r.size / Vector2(img.get_size())
				r = Rect2(r.position + Vector2(u.position) * k, Vector2(u.size) * k)
			g["la marque « %s » (palier %d)" % [m, t]] = r
	return g


## Vrai si le point `p` de l'écran est dans le panier d'après ses images : son intérieur ou son bord (fond), sa paroi ou
## son bord (devant). L'ombre au sol, pâle, n'en est pas.
func _in_basket(back: Image, front: Image, p: Vector2) -> bool:
	var q := (p - (CapsuleTray.BASE - CapsuleTray.FRAME_BASE)) * DecorData.TEX_SCALE
	var x := int(floorf(q.x))
	var y := int(floorf(q.y))
	if x < 0 or y < 0 or x >= back.get_width() or y >= back.get_height():
		return false
	return back.get_pixel(x, y).a > 0.8 or front.get_pixel(x, y).a > 0.5


## Le rectangle du panier à l'écran (pixels pleins de ses images).
func _basket_rect(back: Image, front: Image) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for y in back.get_height():
		for x in back.get_width():
			if back.get_pixel(x, y).a > 0.8 or front.get_pixel(x, y).a > 0.5:
				lo = lo.min(Vector2(x, y))
				hi = hi.max(Vector2(x + 1, y + 1))
	var org := CapsuleTray.BASE - CapsuleTray.FRAME_BASE
	return Rect2(org + lo / DecorData.TEX_SCALE, (hi - lo) / DecorData.TEX_SCALE)


## La ligne du bord à l'écran : la rangée où le panier est le plus large (le milieu de l'ellipse du bord).
func _rim_row(back: Image, front: Image) -> float:
	var best := 0
	var row := 0
	for y in back.get_height():
		var n := 0
		for x in back.get_width():
			if back.get_pixel(x, y).a > 0.8 or front.get_pixel(x, y).a > 0.5:
				n += 1
		if n > best:
			best = n
			row = y
	return (CapsuleTray.BASE - CapsuleTray.FRAME_BASE).y + (row + 0.5) / DecorData.TEX_SCALE


## Les pixels pleins de la capsule (image `img`) posée milieu en `center` et tournée de `angle`, à l'écran.
func _capsule_pixels(img: Image, center: Vector2, angle: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > 0.5:
				var local := Vector2(x + 0.5, y + 0.5) / DecorData.TEX_SCALE - CapsuleTray.PIVOT
				out.append(center + local.rotated(angle))
	return out


# 7) au guichet : le panier vide ; la capsule sort du tube, tombe tout droit dans le panier, bascule à sa place, le panier
# tressaille, le « ! » paraît ; elles s'entassent ; un clic sur le panier ouvre celle du dessus ; petit bleu ; nuit ;
# mouvements réduits ; écran ouvert ; chargement ; les deux styles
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
	_check("le panier est au guichet, vide, sans « ! », et rien à cliquer", tray != null and tray.count() == 0
			and not tray.bang_shown() and not tray.zone_active())
	_check("le panier : son fond, puis les capsules, puis son devant", tray._back.get_parent() == tray._caps.get_parent()
			and tray._caps.get_parent() == tray._front.get_parent() and tray._back.get_index() < tray._caps.get_index()
			and tray._caps.get_index() < tray._front.get_index())
	_check("le panier d'osier par défaut", CapsuleTray.style == "osier" and tray._back.texture != null
			and tray._back.texture.resource_path == CapsuleTray.basket_tex("fond", "osier"))
	# ce qu'on voit à chaque image pendant les essais : le tressaillement du panier, le battement du « ! », la chute
	var seen := {"squash": 0.0, "beat": 1.0, "fall_x": 0.0, "fall": false}
	var watch := func() -> void:
		if not is_instance_valid(tray):
			return
		seen["squash"] = maxf(float(seen["squash"]), absf(tray._basket.scale.y - 1.0))
		if tray.bang_shown():
			seen["beat"] = maxf(float(seen["beat"]), tray._bang.scale.x)
		for k in tray.count():
			var cap := tray.capsule_at(k)
			if tray.is_falling(cap):
				seen["fall"] = true
				seen["fall_x"] = maxf(float(seen["fall_x"]), absf(tray.center_of(cap).x - FloorMarksData.MOUTH.x))
	get_tree().process_frame.connect(watch)
	# elle sort de la bouche du tube et tombe tout droit
	Game.capsule_wait = 0.01
	await _wait(0.07)
	var a := tray.capsule_at(0)
	var y0 := tray.center_of(a).y if a != null else 0.0
	_check("elle sort de la bouche du tube, au plafond", a != null and tray.is_falling(a) and absf(tray.center_of(a).x - FloorMarksData.MOUTH.x) <= 1.0
			and y0 < FloorMarksData.MOUTH.y + 40.0, "%s" % [tray.center_of(a) if a else Vector2.ZERO])
	_check("pas de « ! » tant qu'elle n'est pas dedans", not tray.bang_shown())
	await _wait(0.15)
	_check("elle tombe", a != null and tray.center_of(a).y > y0 + 30.0, "%.0f → %.0f" % [y0, tray.center_of(a).y if a else 0.0])
	await _wait(CapsuleTray.T_LAND + CapsuleTray.TIP + 0.3)
	_check("tout droit, sous la bouche, jusqu'au panier", bool(seen["fall"]) and float(seen["fall_x"]) <= 1.0, "écart %.1f px" % float(seen["fall_x"]))
	_check("elle est dans le panier, à sa place", a != null and not tray.is_falling(a) and tray.center_of(a).distance_to(CapsuleTray.pose_center(0)) < 0.6
			and absf(a.rotation - CapsuleTray.pose_angle(0)) < 0.01, "%s" % [tray.center_of(a) if a else Vector2.ZERO])
	_check("le panier a tressailli quand elle est tombée dedans", float(seen["squash"]) > 0.02, "%.3f" % float(seen["squash"]))
	_check("et il est revenu à sa forme", tray._basket.scale.is_equal_approx(Vector2.ONE))
	_check("le « ! » rouge est là", tray.bang_shown())
	_check("le panier se clique", tray.zone_active() and tray.zone().get_global_rect().has_point(CapsuleTray.BASE + Vector2(0.0, -12.0)))
	# elles s'entassent
	Game.capsule_wait = 0.01
	await _wait(CapsuleTray.T_LAND + CapsuleTray.TIP + 0.4)
	var b := tray.capsule_at(1)
	_check("la deuxième tombe dedans, à la deuxième place ; la première ne bouge pas", b != null and b != a and tray.count() == 2
			and tray.center_of(b).distance_to(CapsuleTray.pose_center(1)) < 0.6 and tray.center_of(a).distance_to(CapsuleTray.pose_center(0)) < 0.6)
	Game.capsule_wait = 0.01
	await _wait(CapsuleTray.T_LAND + CapsuleTray.TIP + 0.4)
	var c := tray.capsule_at(2)
	_check("la troisième s'entasse sur les deux autres", c != null and tray.count() == 3 and tray.capsule_at(0) == a and tray.capsule_at(1) == b
			and tray.center_of(c).distance_to(CapsuleTray.pose_center(2)) < 0.6)
	Game.capsule_wait = 0.01
	await _wait(0.3)
	_check("pas de quatrième", tray.count() == 3 and Game.capsules_waiting == 3)
	Game.capsule_wait = 500.0   # la suivante attendra : rien ne tombe pendant les essais qui suivent
	# un clic sur le panier ouvre celle du dessus : les autres ne bougent pas ; le mot se déplie
	var ee0 := Game.ee.to_float()
	var words0 := Game.thanks_words.size()
	_click(tray.zone())
	_check("un clic sur le panier ouvre la capsule du dessus et rapporte", Game.capsules_waiting == 2 and Game.ee.to_float() > ee0
			and tray.count() == 2 and tray.capsule_at(0) == a and tray.capsule_at(1) == b)
	_check("son mot est collé au carnet", Game.thanks_words.size() == words0 + 1)
	_check("le petit bleu se déplie", tray.slip() != null)
	_check("le « ! » reste : il en reste deux", tray.bang_shown())
	await _wait(0.6)
	_check("les deux autres n'ont pas bougé", tray.center_of(a).distance_to(CapsuleTray.pose_center(0)) < 0.6
			and tray.center_of(b).distance_to(CapsuleTray.pose_center(1)) < 0.6)
	_check("la capsule ouverte est partie", not is_instance_valid(c) or not c.visible or c.modulate.a < 0.05)
	var slip := tray.slip()
	if slip != null:
		var want := CapsuleTray.slip_rect(slip.size.y, counter._bubble_rect if counter.bubble_k > 0.02 and counter._bubble_text != "" else Rect2())
		_check("petit bleu à sa place, hors de la bulle", slip.position.distance_to(want.position) < 2.0
				and (counter.bubble_k <= 0.02 or not Rect2(slip.position, slip.size).intersects(counter._bubble_rect)), "%s" % [slip.position])
		_click(slip, Vector2(12.0, 12.0))   # son coin haut gauche : jamais sur le panier
		await _wait(0.4)
		_check("un clic sur le petit bleu le range", tray.slip() == null)
	# ouverte ailleurs (bot, essais) : le panier suit Game
	Game.open_capsule()
	await _wait(0.1)
	_check("ouverte hors du guichet : le panier suit", tray.count() == 1 and tray.capsule_at(0) == a and tray.bang_shown())
	# bulle de l'âme très basse (une note de service l'a poussée) : le petit bleu descend sous elle, toujours à gauche du
	# panier ; on ouvre la suivante pendant qu'on lit, son mot prend la place
	Game.capsule_wait = 0.01
	await _wait(CapsuleTray.T_LAND + CapsuleTray.TIP + 0.4)
	Game.capsule_wait = 500.0
	var real_bubble: Callable = tray.bubble_area
	var low_bubble := Rect2(532.0, 168.0, 223.0, 170.0)
	tray.bubble_area = func() -> Rect2: return low_bubble
	_click(tray.zone())
	await _wait(0.5)
	var low := tray.slip()
	var low_r := Rect2(low.position, low.size) if low != null else Rect2()
	_check("bulle basse : le petit bleu descend sous elle (ou au plus bas), à gauche du panier", low != null and tray.count() == 1
			and (low_r.position.y >= low_bubble.end.y or is_equal_approx(low_r.end.y, CapsuleTray.SLIP_LOW))
			and low_r.end.x <= CapsuleTray.BODY.position.x and not low_r.intersects(tray.zone().get_global_rect()), "%s" % [low_r])
	_click(tray.zone())
	await _wait(0.1)
	_check("on ouvre la suivante pendant qu'on lit : son mot prend la place", Game.capsules_waiting == 0 and tray.count() == 0
			and tray.slip() != null and tray.slip() != low)
	tray.bubble_area = real_bubble
	await _wait(0.3)
	_check("panier vide : plus de « ! », plus rien à cliquer", not tray.bang_shown() and not tray.zone_active())
	_check("le « ! » a battu pendant qu'il attendait", float(seen["beat"]) > 1.05, "%.2f" % float(seen["beat"]))
	# nuit : le panier et ses capsules bleuissent avec la pièce ; le « ! » et le petit bleu restent lisibles (jamais teintés)
	Game.capsules_waiting = 1
	Background.forced_phase = 0.7
	await _wait(0.4)
	_check("de nuit, le panier et ses capsules prennent la teinte de la pièce", tray._room.modulate.is_equal_approx(Background.room_tint)
			and not Background.room_tint.is_equal_approx(Color.WHITE) and tray._basket.get_parent() == tray._room)
	_check("de nuit, le « ! » n'est pas teint", tray.bang_shown() and not tray._room.is_ancestor_of(tray._bang)
			and tray._bang.modulate == Color.WHITE)
	Background.forced_phase = -1.0
	# mouvement réduit : posée d'emblée à sa place, ni tressaillement ni battement, ouverte d'un coup, petit bleu sans envol
	Access.reduced_motion = true
	Game.capsules_waiting = 0
	await _wait(0.1)
	seen["squash"] = 0.0
	seen["beat"] = 1.0
	seen["fall"] = false
	Game.capsule_wait = 0.01
	await _wait(0.1)
	var r := tray.capsule_at(0)
	_check("mouvement réduit : posée d'emblée à sa place, « ! » compris", r != null and not tray.is_falling(r)
			and tray.center_of(r).distance_to(CapsuleTray.pose_center(0)) < 0.6 and tray.bang_shown())
	await _wait(CapsuleTray.BEAT_EVERY + 0.3)
	_check("mouvement réduit : pas de chute, le panier ne tressaille pas, le « ! » ne bat pas", not bool(seen["fall"])
			and float(seen["squash"]) == 0.0 and float(seen["beat"]) == 1.0)
	_click(tray.zone())
	await _wait(0.05)
	_check("mouvement réduit : ouverte, elle disparaît d'un coup, et le « ! » aussi", tray.count() == 0 and not is_instance_valid(r)
			and not tray.bang_shown())
	var rs := tray.slip()
	_check("mouvement réduit : le petit bleu est posé d'un coup", rs != null and rs.scale == Vector2.ONE and rs.modulate.a == 1.0)
	Access.reduced_motion = false
	get_tree().process_frame.disconnect(watch)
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
	_check("au chargement, les capsules attendent dans le panier, à leur place, avec le « ! »", tray.count() == 2
			and tray.capsule_at(0) != null and tray.capsule_at(1) != null and not tray.is_falling(tray.capsule_at(1))
			and tray.center_of(tray.capsule_at(0)).distance_to(CapsuleTray.pose_center(0)) < 0.6
			and tray.center_of(tray.capsule_at(1)).distance_to(CapsuleTray.pose_center(1)) < 0.6 and tray.bang_shown())
	main.queue_free()
	await _wait(0.2)
	# l'autre style (réglage statique) : la corbeille de bureau en fil
	CapsuleTray.style = "fil"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.3)
	tray = (main._counter as Counter)._capsules
	_check("style « fil » : la corbeille de fil, fond et devant", tray._back.texture.resource_path == CapsuleTray.basket_tex("fond", "fil")
			and tray._front.texture.resource_path == CapsuleTray.basket_tex("devant", "fil") and tray.count() == 2)
	CapsuleTray.style = "osier"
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
