extends Node
## Stagiaires squelettes de l'Atelier (headless) : les images du style V3 existent et ont la taille annoncée par la table,
## les dix sont tous différents (les cinq premiers tels qu'ils étaient) et ont chacun leur place dans la rangée, la rangée
## tient sous l'établi sans jamais monter jusqu'aux textes de la barre de recollage ni se chevaucher, un fragment posé
## fait sursauter la rangée, la mélomane bat la mesure en attendant, et « mouvement réduit » fige les poses.
## Lancer : godot --headless --path . res://dev/interns_test.tscn

const MOODS := [InternArt.Mood.WAIT, InternArt.Mood.WATCH, InternArt.Mood.WORK, InternArt.Mood.CHEER]
const MOOD_NAMES := ["attente", "fragments", "recollage", "fête"]
## Les cinq premiers stagiaires, tels qu'ils ont été validés : on n'y touche pas.
const FIRST_FIVE := [
	{"id": "zele", "label": "Le zélé", "scale": 1.0, "tilt": 0.0, "height": 72.5, "bored": false},
	{"id": "deleguee", "label": "La déléguée", "scale": 0.97, "tilt": 0.0, "height": 74.5, "bored": false},
	{"id": "reveur", "label": "Le rêveur", "scale": 0.95, "tilt": 9.0, "height": 73.0, "bored": true},
	{"id": "nouveau", "label": "Le petit nouveau", "scale": 0.88, "tilt": -5.0, "height": 76.5, "bored": false},
	{"id": "binocle", "label": "Le binoclard", "scale": 0.93, "tilt": 0.0, "height": 76.0, "bored": false},
]

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _same(a: Dictionary, b: Dictionary) -> bool:
	if a["parts"].size() != b["parts"].size() or a["z"] != b["z"] or a["drop"] != b["drop"] or a["note"] != b["note"]:
		return false
	for i in a["parts"].size():
		if a["parts"][i][0] != b["parts"][i][0] or not (a["parts"][i][1] as Transform2D).is_equal_approx(b["parts"][i][1]):
			return false
	return true


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)
	var was_reduced := Access.reduced_motion
	Access.reduced_motion = false

	_test_images()
	_test_row()
	_test_layout()
	_test_motion()
	await _test_view()

	Access.reduced_motion = was_reduced
	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


# 1) chaque pièce de la table a son image, à la taille annoncée, et une enveloppe qui tient dans l'image
func _test_images() -> void:
	var missing: Array = []
	var wrong: Array = []
	var loose: Array = []
	for part: String in InternRoster.PARTS:
		var info: Dictionary = InternRoster.PARTS[part]
		var tex := InternArt.texture(part)
		if tex == null:
			missing.append(part)
			continue
		if tex.get_size() != (info["size"] as Vector2) * InternRoster.TEX_SCALE:
			wrong.append("%s %s" % [part, tex.get_size()])
		var box := Rect2(-(info["origin"] as Vector2), info["size"]).grow(0.6)
		for v: Vector2 in info["hull"]:
			if not box.has_point(v):
				loose.append(part)
				break
	_check("toutes les images de art/atelier/ se chargent", missing.is_empty(), ", ".join(missing))
	_check("chaque image a la taille de la table (× %d)" % int(InternRoster.TEX_SCALE), wrong.is_empty(), ", ".join(wrong))
	_check("chaque enveloppe tient dans son image", loose.is_empty(), ", ".join(loose))
	var incomplete: Array = []
	for me: Dictionary in InternRoster.INTERNS:
		for suffix: String in ["_tete", "_repos", "_travail"]:
			if not InternRoster.PARTS.has(String(me["id"]) + suffix):
				incomplete.append(String(me["id"]) + suffix)
	_check("chaque stagiaire a sa tête et ses deux corps", incomplete.is_empty(), ", ".join(incomplete))


# 2) les dix et la rangée : dix stagiaires différents, les cinq premiers inchangés, l'Atelier les accueille tous, chacun
#    a sa place (une seule), anciens et nouveaux alternent, une seule déléguée, pas deux voisins identiques
func _test_row() -> void:
	var ids := {}
	for me: Dictionary in InternRoster.INTERNS:
		ids[String(me["id"])] = true
	_check("dix stagiaires, tous différents", InternRoster.INTERNS.size() == 10 and ids.size() == 10,
			"%d stagiaires, %d noms" % [InternRoster.INTERNS.size(), ids.size()])
	var changed: Array = []
	for i in FIRST_FIVE.size():
		var me: Dictionary = InternRoster.INTERNS[i] if i < InternRoster.INTERNS.size() else {}
		for key: String in FIRST_FIVE[i]:
			if not me.has(key) or me[key] != FIRST_FIVE[i][key]:
				changed.append("%s.%s" % [FIRST_FIVE[i]["id"], key])
	_check("les cinq premiers sont restés tels quels (ordre, nom, échelle, tête, hauteur)", changed.is_empty(), ", ".join(changed))
	_check("l'Atelier les accueille tous (un par niveau)", WorkshopView.MAX_INTERNS == InternRoster.INTERNS.size(),
			"%d au plus pour %d" % [WorkshopView.MAX_INTERNS, InternRoster.INTERNS.size()])
	var row: Array = InternRoster.ROW
	_check("la rangée couvre le nombre maximal de stagiaires", row.size() >= WorkshopView.MAX_INTERNS,
			"%d places pour %d" % [row.size(), WorkshopView.MAX_INTERNS])
	var first: Array = row.slice(0, WorkshopView.MAX_INTERNS)
	first.sort()
	_check("chacun a sa place dans la rangée, une seule", first == range(InternRoster.INTERNS.size()), "%s" % [row])
	var mixed := true
	for i in row.size():
		if (int(row[i]) >= FIRST_FIVE.size()) != (i % 2 == 1):
			mixed = false
	_check("un ancien, un nouveau : dès le deuxième niveau, on en voit un nouveau", mixed, "%s" % [row])
	var deleguee := 0
	var twins := 0
	for i in row.size():
		if String(InternRoster.INTERNS[row[i]]["id"]) == "deleguee":
			deleguee += 1
		if i > 0 and row[i] == row[i - 1]:
			twins += 1
	_check("la déléguée n'apparaît qu'une fois", deleguee == 1, "%d fois" % deleguee)
	_check("jamais deux fois le même stagiaire côte à côte", twins == 0, "%d paires" % twins)
	var bored := 0
	var music := 0
	for me: Dictionary in InternRoster.INTERNS:
		if bool(me["bored"]):
			bored += 1
		if String(me.get("quirk", "")) == "musique":
			music += 1
	_check("un stagiaire s'ennuie", bored == 1, "%d" % bored)
	_check("une stagiaire écoute de la musique", music == 1, "%d" % music)


# 3) mise en page : sur toute l'animation, la rangée reste sous l'établi, dans la vue, sous les textes de la barre
#    pendant le recollage, et deux voisins ne se touchent pas
func _test_layout() -> void:
	var crew := InternArt.new()
	crew.watch(0, 0.0)
	crew.watch(1, 2.0)   # un fragment posé à t = 2 s : le sursaut est dans la fenêtre balayée
	var view := Rect2(Vector2.ZERO, WorkshopView.VIEW_SIZE)
	for count: int in [1, 4, WorkshopView.MAX_INTERNS]:
		for m in MOODS.size():
			var mood: InternArt.Mood = MOODS[m]
			var top := INF
			var bottom := -INF
			var left := INF
			var right := -INF
			var gap := INF
			var t := 0.0
			while t < 16.0:
				var prev_end := -INF
				for i in count:
					var feet := Vector2(InternArt.slot_x(i, count, view.size.x * 0.5), InternArt.FEET_Y)
					var p := crew.pose(feet, i, mood, t, false)
					var b := InternArt.bounds(p)
					var full := InternArt.bounds(p, true)
					top = minf(top, b.position.y)
					bottom = maxf(bottom, full.end.y)
					left = minf(left, full.position.x)
					right = maxf(right, full.end.x)
					if i > 0:
						gap = minf(gap, b.position.x - prev_end)
					prev_end = b.end.x
				t += 1.0 / 30.0
			var label := "%d stagiaire(s), %s" % [count, MOOD_NAMES[m]]
			var limit := InternArt.TOP_LIMIT if mood == InternArt.Mood.WORK else WorkshopView.BENCH_RECT.end.y + 2.0
			_check(label + " : sous " + ("les textes de la barre" if mood == InternArt.Mood.WORK else "l'établi"), top >= limit,
					"haut %.1f, limite %.1f" % [top, limit])
			_check(label + " : dans le cadre de la vue", left >= 6.0 and right <= view.size.x - 6.0 and bottom <= view.size.y - 4.0,
					"x %.1f à %.1f, bas %.1f" % [left, right, bottom])
			if count > 1:
				_check(label + " : les voisins ne se touchent pas", gap >= 2.0, "écart minimal %.1f px" % gap)


# 4) animation : ça bouge, un fragment posé fait sursauter, le pinceau atteint le pot, et « mouvement réduit » fige tout
func _test_motion() -> void:
	var crew := InternArt.new()
	var feet := Vector2(416.0, InternArt.FEET_Y)
	for m in MOODS.size():
		var a := crew.pose(feet, 0, MOODS[m], 1.0, false)
		var b := crew.pose(feet, 0, MOODS[m], 1.37, false)
		_check("%s : la pose change avec le temps" % MOOD_NAMES[m], not _same(a, b))
		var sa := crew.pose(feet, 0, MOODS[m], 1.0, true)
		var sb := crew.pose(feet, 0, MOODS[m], 7.77, true)
		_check("%s : pose fixe en mouvement réduit" % MOOD_NAMES[m], _same(sa, sb))
		_check("%s : pose fixe droite, pieds au sol" % MOOD_NAMES[m],
				(sa["body"] as Transform2D).origin.is_equal_approx(feet) and is_zero_approx((sa["body"] as Transform2D).get_rotation()))
	# le sursaut
	crew.watch(0, 0.0)
	var calm := crew.pose(feet, 0, InternArt.Mood.WATCH, 3.0 + InternArt.KICK_DUR * 0.5, false)
	crew.watch(1, 3.0)
	var kick := crew.pose(feet, 0, InternArt.Mood.WATCH, 3.0 + InternArt.KICK_DUR * 0.5, false)
	var late := crew.pose(feet, 0, InternArt.Mood.WATCH, 3.0 + 2.0, false)
	_check("un fragment posé fait sursauter le stagiaire", (kick["body"] as Transform2D).origin.y < (calm["body"] as Transform2D).origin.y - 4.0,
			"pieds à %.1f au lieu de %.1f" % [(kick["body"] as Transform2D).origin.y, (calm["body"] as Transform2D).origin.y])
	_check("il retombe ensuite", is_equal_approx((late["body"] as Transform2D).origin.y, feet.y))
	crew.watch(0, 5.0)
	crew.watch(0, 6.0)
	var none := crew.pose(feet, 0, InternArt.Mood.WATCH, 6.1, false)
	_check("un nouvel objet (compte remis à zéro) ne fait pas sursauter", is_equal_approx((none["body"] as Transform2D).origin.y, feet.y))
	var still_kick := crew.pose(feet, 0, InternArt.Mood.WATCH, 3.0 + InternArt.KICK_DUR * 0.5, true)
	_check("pas de sursaut en mouvement réduit", is_equal_approx((still_kick["body"] as Transform2D).origin.y, feet.y))
	# le pinceau : dans le pot au creux du cycle, dressé sur le côté ensuite
	var dip := InternArt.arm_angles(0.23)
	var up := InternArt.arm_angles(0.44)
	_check("le bras trempe puis se lève", is_equal_approx(dip.z, 1.0) and is_zero_approx(up.z)
			and is_equal_approx(up.x, InternRoster.STROKE.x) and is_equal_approx(up.y, InternRoster.STROKE.y))
	var body := Transform2D(0.0, feet)
	var tips: Array = []
	for ang: Vector2 in [InternRoster.DIP, InternRoster.STROKE]:
		var upper := body * Transform2D(deg_to_rad(ang.x), InternRoster.SHOULDER)
		tips.append(upper * Transform2D(deg_to_rad(ang.y), InternRoster.ELBOW) * InternRoster.BRUSH_TIP - feet)
	# le pot : son ouverture est à gauche du corps, entre 28 et 36 px au-dessus des pieds
	_check("le pinceau trempé touche la colle du pot", tips[0].x > -14.0 and tips[0].x < -2.0 and tips[0].y > -36.0 and tips[0].y < -28.0,
			"bout du pinceau %s" % [tips[0]])
	_check("le pinceau levé est dressé sur le côté, sous le sommet du crâne", tips[1].x > 16.0 and tips[1].y < -38.0 and tips[1].y > -60.0,
			"bout du pinceau %s" % [tips[1]])
	# celui qui s'ennuie : son « z » ne s'affiche qu'en attente
	var bored_idx := -1
	for i in InternRoster.ROW.size():
		if bool(InternArt.who(i)["bored"]):
			bored_idx = i
			break
	_check("celui qui s'ennuie a sa place dans la rangée", bored_idx >= 0)
	if bored_idx >= 0:
		_check("son « z » monte quand il attend", float(crew.pose(feet, bored_idx, InternArt.Mood.WAIT, 1.0, false)["z"]) >= 0.0
				and float(crew.pose(feet, bored_idx, InternArt.Mood.WORK, 1.0, false)["z"]) < 0.0
				and float(crew.pose(feet, 0, InternArt.Mood.WAIT, 1.0, false)["z"]) < 0.0)
	# la mélomane : en attendant, sa tête bat la mesure (elle plonge à chaque temps) et une note s'envole de son casque ;
	# rien de tout ça au travail, ni chez les autres ; en mouvement réduit, la note reste posée, la tête ne bouge plus
	var music_idx := -1
	for i in InternRoster.ROW.size():
		if String(InternArt.who(i).get("quirk", "")) == "musique":
			music_idx = i
			break
	_check("la mélomane a sa place dans la rangée", music_idx >= 0)
	if music_idx >= 0:
		var dips := {}
		var notes := {}
		for i: int in [0, music_idx]:
			var lows := 0
			var shown := 0
			var ys: Array = []
			var t := 0.0
			while t < 5.0:
				var p := crew.pose(feet, i, InternArt.Mood.WAIT, t, false)
				ys.append((p["head"] as Transform2D).origin.y)
				if float(p["note"]) > 0.05:
					shown += 1
				t += 1.0 / 60.0
			for j in range(1, ys.size() - 1):
				if ys[j] > ys[j - 1] and ys[j] >= ys[j + 1]:
					lows += 1
			dips[i] = lows
			notes[i] = shown
		_check("la mélomane bat la mesure : sa tête plonge à chaque temps (le zélé non)", int(dips[music_idx]) >= 6 and int(dips[0]) <= 3,
				"%d plongeons en 5 s, le zélé %d" % [dips[music_idx], dips[0]])
		_check("une note s'envole de son casque quand elle attend (pas chez le zélé)", int(notes[music_idx]) > 60 and int(notes[0]) == 0,
				"note visible sur %d images en 5 s, le zélé %d" % [notes[music_idx], notes[0]])
		var busy := true
		for mood: InternArt.Mood in [InternArt.Mood.WATCH, InternArt.Mood.WORK, InternArt.Mood.CHEER]:
			if float(crew.pose(feet, music_idx, mood, 1.3, false)["note"]) >= 0.0:
				busy = false
		_check("pas de note quand elle regarde, recolle ou fête", busy)
		var sa := crew.pose(feet, music_idx, InternArt.Mood.WAIT, 1.0, true)
		var sb := crew.pose(feet, music_idx, InternArt.Mood.WAIT, 7.77, true)
		_check("mouvement réduit : sa pose est fixe et sa note reste affichée", _same(sa, sb) and is_equal_approx(float(sa["note"]), 1.0))


# 5) dans le jeu : la vue de l'Atelier dessine la rangée, un fragment posé la fait sursauter, les lignes d'étage ont leurs crânes
func _test_view() -> void:
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.levels[Game.F_WORKSHOP] = 0
	Game.jobs_done = 3                          # pas la première réparation : l'Atelier ne s'ouvre pas tout seul
	Game.pn = BigNum.from_float(500.0)
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	var view: WorkshopView = null
	for c in main._overlays["Atelier"].get_children():
		if c is WorkshopView:
			view = c
	_check("vue de l'Atelier trouvée", view != null)
	if view == null:
		return
	main._open("Atelier")
	await _wait(0.4)
	_check("aucun stagiaire : la rangée n'est pas dessinée", view._crew == null)
	for n: int in [1, 4, WorkshopView.MAX_INTERNS + 3]:
		Game.levels[Game.F_WORKSHOP] = n
		Game.invalidate()
		await _wait(0.4)
		_check("%d niveau(x) d'Atelier : la rangée est dessinée" % n, view._crew != null and view.is_visible_in_tree())
	# un objet brisé : on pose un fragment, la rangée sursaute
	Game.start_job(16, 4, 0, -1)   # la tasse ébréchée se recolle (RepairData) : la clé (6) se polit depuis le 9 déc. 2026
	await _wait(0.5)
	_check("fragments créés", view._frags.size() == 4, "fragments=%d" % view._frags.size())
	var before: float = view._crew._kick_at
	Game.job_piece_placed(false)             # comme le stagiaire assembleur : Game compte la pièce, puis la vue la pose
	view._on_piece_auto(Game.current_job)
	await _wait(0.2)
	_check("un fragment posé dans la vue fait sursauter la rangée", view._crew._kick_at > before and view._crew._placed == 1,
			"sursaut à %.2f, %d en place" % [view._crew._kick_at, view._crew._placed])
	# tout est posé : recollage (sans assez de Poussière : le texte d'alerte s'affiche au-dessus de la rangée)
	Game.pn = BigNum.from_float(0.0)
	for f in view._frags:
		if not f.placed:
			view._set_placed(f, true)
	await _wait(0.4)
	_check("recollage en cours, rangée toujours dessinée", bool(Game.current_job.get("assembled", false)) and view._crew._placed == 4,
			"assemblé=%s, %d en place" % [Game.current_job.get("assembled", false), view._crew._placed])
	# mouvement réduit : l'horloge de la vue s'arrête, les poses aussi
	Access.reduced_motion = true
	await _wait(0.2)
	var t0: float = view._time
	await _wait(0.3)
	_check("mouvement réduit : l'horloge de la vue ne tourne plus", is_equal_approx(view._time, t0))
	Access.reduced_motion = false
	Game.current_job = {}
	Game.job_cancelled.emit()
	await _wait(0.2)
	_check("le petit crâne des lignes d'étage a son image", InternArt.texture("mini_crane") != null)
	main.queue_free()
	await _wait(0.1)
