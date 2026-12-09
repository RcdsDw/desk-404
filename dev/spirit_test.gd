extends Node
## Les âmes dessinées (headless) : répertoire et images, choix du personnage (jamais un des six derniers), repères dans
## la boîte, lévitation, yeux, réactions, mouvements réduits, puis le vrai comptoir (l'âme qui revient chercher son objet
## réparé est la même, « ? » des dossiers, rien n'est redessiné d'une image à l'autre).
## Lancer : godot --headless --path . res://dev/spirit_test.tscn
## Avec un affichage (jamais celui du joueur : un Xvfb privé), mesure aussi le chargement en arrière-plan.

const DT := 1.0 / 60.0

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _note(text: String) -> void:
	print("note   " + text)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Une âme hors de l'arbre, images chargées : on l'anime à la main avec `_run`.
func _soul(id: String, graine: int = 7) -> SpiritView:
	var info: Dictionary = SpiritRoster.SOULS[id]
	var v := SpiritView.new()
	v.setup_soul(int(info["emotion"]), int(info["dossier"]), graine, id)
	v.ensure_loaded()
	return v


func _run(v: SpiritView, secs: float) -> void:
	for i in roundi(secs / DT):
		v._process(DT)


func _first_with_alt(kind: String) -> String:
	for id: String in SpiritRoster.SOULS:
		if String(SpiritRoster.SOULS[id]["alt"]) == kind:
			return id
	return ""


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)
	Access.reduced_motion = false
	_test_roster()
	_test_choice()
	_test_geometry()
	_test_motion()
	_test_talking()
	_test_anger()
	_test_night()
	_test_eyes()
	_test_reduced_motion()
	await _test_counter()
	await _test_loading()
	print("PROBLÈMES: ", _fails)
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


# ---------------------------------------------------------------- 1) répertoire et images

func _test_roster() -> void:
	var souls: Dictionary = SpiritRoster.SOULS
	var per_emo := [0, 0, 0, 0]
	var n_alt := 0
	var n_dossier := 0
	var bad := PackedStringArray()
	for id: String in souls:
		var a: Dictionary = souls[id]
		var emo := int(a["emotion"])
		var dossier := int(a["dossier"])
		var size: Vector2 = a["size"]
		var anchor: Vector2 = a["anchor"]
		var head: Vector2 = a["head"]
		var body: Rect2 = a["body"]
		var frame := Rect2(Vector2.ZERO, size)
		var why := ""
		if emo < 0 or emo > 3:
			why = "émotion %d" % emo
		else:
			why = _image_fault(SpiritRoster.DIR + id + ".png", size)
		var alt := String(a["alt"])
		if why == "" and alt != "":
			n_alt += 1
			if alt != "clos" and alt != "ouvert":
				why = "état alt inconnu « %s »" % alt
			else:
				why = _image_fault(SpiritRoster.DIR + id + "_alt.png", size)
		if why == "" and not frame.has_point(anchor):
			why = "ancre hors de l'image"
		if why == "" and (head.y > anchor.y - 80.0 or absf(head.x - anchor.x) > 60.0):
			why = "haut de la tête mal placé"
		if why == "" and not frame.grow(0.5).encloses(body):
			why = "silhouette hors de l'image"
		if dossier >= 0:
			n_dossier += 1
			if why == "" and (String(SpiritRoster.DOSSIERS.get(dossier, "")) != id or SpiritRoster.BY_EMOTION[emo].has(id)):
				why = "dossier mal répertorié"
		else:
			per_emo[emo] += 1
			if why == "" and not SpiritRoster.BY_EMOTION[emo].has(id):
				why = "absente de BY_EMOTION"
		if why != "":
			bad.append("%s (%s)" % [id, why])
	_check("répertoire : chaque âme a ses images à la bonne taille et des repères cohérents", bad.is_empty() and not souls.is_empty(), ", ".join(bad))
	_check("au moins sept personnages par émotion (sinon « jamais un des six derniers » ne tient pas)", per_emo.min() >= SpiritView.RECENT_MAX + 1,
			"joie %d, regret %d, fierté %d, espoir %d" % per_emo)
	_note("répertoire : %d âmes ordinaires (cible 60), %d de dossier (cible 15), %d avec un état alt des yeux" % [souls.size() - n_dossier, n_dossier, n_alt])


func _image_fault(path: String, size: Vector2) -> String:
	if not ResourceLoader.exists(path):
		return "image absente : " + path.get_file()
	var tex := load(path) as Texture2D
	if tex == null:
		return "image illisible : " + path.get_file()
	if Vector2(tex.get_size()) != size * SpiritRoster.TEX_SCALE:
		return "%s fait %s au lieu de %s" % [path.get_file(), tex.get_size(), size * SpiritRoster.TEX_SCALE]
	return ""


# ---------------------------------------------------------------- 2) choix du personnage

func _test_choice() -> void:
	SpiritView.forget_recent()
	var v := SpiritView.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var last: Array[String] = []
	var seen := {}
	var repeats := 0
	var wrong := 0
	# 600 âmes d'émotions au hasard, puis 60 de suite de chaque émotion (le cas le plus serré)
	for i in 600 + 4 * 60:
		var emo: int = rng.randi() % 4 if i < 600 else (i - 600) / 60
		v.setup_soul(emo, -1, rng.randi())
		var id := v.character_id
		if not SpiritRoster.BY_EMOTION[emo].has(id):
			wrong += 1
		if last.has(id):
			repeats += 1
		last.append(id)
		if last.size() > SpiritView.RECENT_MAX:
			last.pop_front()
		seen[id] = true
	var ordinary := 0
	for pool: Array in SpiritRoster.BY_EMOTION:
		ordinary += pool.size()
	_check("840 âmes : toujours un personnage de l'émotion demandée", wrong == 0, "%d hors émotion" % wrong)
	_check("jamais un des six derniers personnages montrés", repeats == 0, "%d redites" % repeats)
	_check("tous les personnages ordinaires finissent par passer", seen.size() == ordinary, "%d sur %d" % [seen.size(), ordinary])
	_check("même graine, même personnage", SpiritView.pick(1, 12345) == SpiritView.pick(1, 12345) and SpiritView.pick(1, 12345) != "")

	# personnage imposé (l'âme qui revient), y compris s'il vient de passer ; identifiant inconnu : un personnage de l'émotion
	var keep: String = SpiritRoster.BY_EMOTION[3][0]
	v.setup_soul(3, -1, 5, keep)
	v.setup_soul(3, -1, 99, keep)
	_check("personnage imposé conservé, même s'il vient de passer", v.character_id == keep and v.soul_seed == 99, v.character_id)
	v.setup_soul(2, -1, 5, "personnage_disparu")
	_check("identifiant inconnu (ancienne sauvegarde) : un personnage de l'émotion", SpiritRoster.BY_EMOTION[2].has(v.character_id), v.character_id)

	# dossiers : chacun a son âme dessinée, de l'émotion de sa fiche ; un dossier sans dessin (ajouté sans relancer
	# l'export) reçoit une âme ordinaire de son émotion
	var bad := PackedStringArray()
	for d: Dictionary in DossiersData.DOSSIERS:
		var did := int(d["id"])
		v.setup_soul(int(d["emotion"]), did, 9)
		v.ensure_loaded()
		v.story_mark = true
		var want := String(SpiritRoster.DOSSIERS.get(did, ""))
		if want == "":
			bad.append("%d (pas de dessin)" % did)
		elif v.character_id != want or not v.has_image() or not v._mark.visible:
			bad.append("%d (image)" % did)
		elif int(SpiritRoster.SOULS[want]["emotion"]) != int(d["emotion"]):
			bad.append("%d (émotion %d, fiche %d)" % [did, int(SpiritRoster.SOULS[want]["emotion"]), int(d["emotion"])])
		v.story_mark = false
	_check("âmes de dossier : chacune son dessin, de l'émotion de sa fiche, avec son « ? »", bad.is_empty()
			and SpiritRoster.DOSSIERS.size() == DossiersData.DOSSIERS.size(), ", ".join(bad))
	v.setup_soul(1, 999, 4)
	v.ensure_loaded()
	v.story_mark = true
	_check("dossier sans dessin : une âme ordinaire de son émotion, avec son « ? »", SpiritRoster.BY_EMOTION[1].has(v.character_id) and v.has_image()
			and v._mark.visible, v.character_id)
	v.story_mark = false

	# l'écran titre retire l'aura et les signes de l'émotion (`show_aura`), y compris pour l'âme installée ensuite
	v.show_aura = false
	v.setup_soul(0, -1, 3)
	v.ensure_loaded()
	var hidden := not v._aura.visible
	for m in v._motes:
		hidden = hidden and not m.visible
	v.show_aura = true
	var shown := v._aura.visible
	for m in v._motes:
		shown = shown and m.visible
	_check("show_aura : l'aura et les signes de l'émotion se retirent, puis reviennent", hidden and shown)

	# tant que son image n'est pas là, rien ne flotte autour du vide : ni aura, ni signes, ni « ? »
	SpiritView._cache.clear()
	SpiritView._cache_ids.clear()
	v.story_mark = true
	v.setup_soul(1, -1, 11)
	var empty := not v.has_image() and not v._aura.visible and not v._mark.visible and not v._motes[0].visible
	v.ensure_loaded()
	_check("image en chargement : ni aura, ni signes, ni « ? » autour du vide ; ils arrivent avec elle", empty and v.has_image()
			and v._aura.visible and v._mark.visible and v._motes[0].visible, v.character_id)
	v.story_mark = false
	v.free()


# ---------------------------------------------------------------- 3) repères dans la boîte 260 × 340

func _test_geometry() -> void:
	var bad := PackedStringArray()
	var top := 999.0
	var top_id := ""
	var hem_lo := 999.0
	var out_x := 0.0
	var out_id := ""
	for id: String in SpiritRoster.SOULS:
		var a: Dictionary = SpiritRoster.SOULS[id]
		var anchor: Vector2 = a["anchor"]
		var v := _soul(id)
		v.story_mark = true
		v.patience = 0.5
		var feet := SpiritView.FEET - Vector2(0.0, maxf(0.0, float(a["lift"]) - SpiritView.BASE_LIFT))
		var origin := feet - anchor                      # coin haut gauche de l'image dans la boîte
		var head_y := origin.y + (a["head"] as Vector2).y
		var click := v.click_rect()
		var mark := v._rig.position + v._mark.position
		var why := ""
		if not v.has_image():
			why = "pas d'image"
		elif v._rig.position != feet or v._spr.position != -anchor or v._spr.scale != Vector2.ONE / SpiritRoster.TEX_SCALE:
			why = "image mal posée"
		elif feet.x != 130.0 or feet.y > 275.0 or feet.y < 225.0:
			why = "ourlet hors repère (y = %d)" % int(feet.y)
		elif click.size.x < 60.0 or click.size.y < 80.0 or click.end.y > SpiritView.CLICK_BOTTOM + 0.01 or not click.has_point(Vector2(130.0, feet.y - 70.0)):
			why = "zone de clic %s" % click
		elif click.position.x < -12.0 or click.end.x > 272.0 or click.position.y < origin.y - 6.0:
			why = "zone de clic plus large que l'image %s" % click
		elif not v._mark.visible or mark.y > head_y - 14.0 or mark.y < SpiritView.MARK_MIN_Y - 0.01 or absf(mark.x - 130.0) > 60.0:
			why = "« ? » mal posé (y = %d, tête à y = %d)" % [int(mark.y), int(head_y)]
		elif not v._gauge.visible or v._gauge.position + SpiritView.Gauge.PAD != v.gauge_pos:
			why = "jauge absente"
		if why != "":
			bad.append("%s (%s)" % [id, why])
		if head_y < top:
			top = head_y
			top_id = id
		hem_lo = minf(hem_lo, feet.y)
		var ox := maxf(-origin.x, origin.x + (a["size"] as Vector2).x - SpiritView.BOX.x)
		if ox > out_x:
			out_x = ox
			out_id = id
		v.free()
	_check("chaque âme : ourlet centré en x = 130 et posé à y ≤ 275, clic sur la silhouette (≤ y 282), « ? » au-dessus de la tête, jauge", bad.is_empty(), ", ".join(bad))
	_note("la plus haute : %s, tête à y = %d dans la boîte ; ourlets entre y = %d et 275 ; %s" % [top_id, int(top), int(hem_lo),
			"aucune image ne dépasse la boîte en largeur (halo compris)" if out_id == "" else "l'image la plus large (%s) dépasse la boîte de %d px, halo compris" % [out_id, int(ceilf(out_x))]])

	var g := _soul(SpiritRoster.BY_EMOTION[0][0])
	g.patience = 0.5
	var shown := g._gauge.visible
	g.show_gauge = false
	var hidden := not g._gauge.visible
	g.show_gauge = true
	g.gauge_pos = Vector2(40.0, 300.0)
	_check("jauge : `show_gauge` la retire, `gauge_pos` la déplace", shown and hidden and g._gauge.visible and g._gauge.position == Vector2(40.0, 300.0) - SpiritView.Gauge.PAD)
	g.patience = 0.0
	_check("pas de jauge tant que l'âme n'attend pas", not g._gauge.visible)
	g.free()


# ---------------------------------------------------------------- 4) lévitation et réactions

func _test_motion() -> void:
	var id: String = SpiritRoster.BY_EMOTION[1][0]
	var a := _soul(id, 11)
	var rest := SpiritView.FEET.y - a._lift
	var lo := 1e9
	var hi := -1e9
	var rot := 0.0
	var sc_lo := 1e9
	var sc_hi := -1e9
	var prev := 0.0
	var crossings := 0
	for i in 60 * 30:
		a._process(DT)
		var y := a._rig.position.y - rest
		lo = minf(lo, y)
		hi = maxf(hi, y)
		rot = maxf(rot, absf(a._rig.rotation))
		sc_lo = minf(sc_lo, minf(a._rig.scale.x, a._rig.scale.y))
		sc_hi = maxf(sc_hi, maxf(a._rig.scale.x, a._rig.scale.y))
		if i > 0 and prev < 0.0 and y >= 0.0:
			crossings += 1
		prev = y
	var period := 30.0 / maxf(crossings, 1)
	_check("lévitation lente d'environ 5 px", absf(hi - SpiritView.BOB_AMP) < 0.3 and absf(lo + SpiritView.BOB_AMP) < 0.3 and period > 4.0 and period < 7.0,
			"de %.1f à %.1f px, une oscillation en %.1f s" % [lo, hi, period])
	_check("léger balancement et respiration discrète", rot > 0.008 and rot < 0.02 and sc_lo > 0.985 and sc_hi > 1.005 and sc_hi < 1.015,
			"rotation ±%.1f°, échelle de %.3f à %.3f" % [rad_to_deg(rot), sc_lo, sc_hi])
	a.free()

	# réactions : deux âmes identiques avancent ensemble ; seule la première réagit
	var p := _soul(id, 21)
	var q := _soul(id, 21)
	p.patience = 0.5
	q.patience = 0.5
	_run(p, 1.0)
	_run(q, 1.0)
	var same := p._rig.position == q._rig.position and p._rig.scale == q._rig.scale
	p.pulse()
	var peak := 0.0
	var jolt := 0.0
	var prev_d := 0.0
	for i in 60:
		p._process(DT)
		q._process(DT)
		var d := p._rig.scale.y / q._rig.scale.y - 1.0
		jolt = maxf(jolt, absf(d - prev_d))
		prev_d = d
		peak = maxf(peak, absf(d))
	# (l'ancien rebond d'une syllabe sautait de 1,1 % d'une image à l'autre : l'âme semblait trembler en parlant)
	_check("pulse() : plus de sursaut à chaque syllabe, au plus un petit hochement doux, puis plus rien", same and jolt < 0.004 and peak < 0.02
			and p._rig.scale.is_equal_approx(q._rig.scale) and is_equal_approx(p._rig.position.y, q._rig.position.y),
			"écart %.2f %%, au plus %.2f %% d'une image à l'autre" % [peak * 100.0, jolt * 100.0])

	p.happy = true
	var up := 0.0
	for i in 45:
		p._process(DT)
		q._process(DT)
		up = maxf(up, q._rig.position.y - p._rig.position.y)
	_check("happy : petit saut de joie (0,6 s), puis retour", up > 12.0 and up < 17.0 and is_equal_approx(p._rig.position.y, q._rig.position.y), "%.1f px" % up)
	_check("happy : la jauge d'impatience disparaît", not p._gauge.visible and q._gauge.visible)

	p.happy = false
	p.patience = 0.97
	var jit := 0.0
	var jrot := 0.0
	for i in 120:
		p._process(DT)
		q._process(DT)
		jit = maxf(jit, q._rig.position.y - p._rig.position.y)
		jrot = maxf(jrot, absf(p._rig.rotation - q._rig.rotation))
	_check("patience presque épuisée : léger trépignement", jit > 1.0 and jit < 3.0 and jrot > 0.004 and jrot < 0.02, "%.1f px, ±%.1f°" % [jit, rad_to_deg(jrot)])
	p.patience = 0.6
	_run(p, 0.5)
	_run(q, 0.5)
	_check("patience remontée : plus de trépignement", is_equal_approx(p._rig.position.y, q._rig.position.y) and is_equal_approx(p._rig.rotation, q._rig.rotation))
	p.free()
	q.free()


## Elle parle (`talking`) : un doux hochement lent et régulier qui s'installe et s'éteint en douceur.
func _test_talking() -> void:
	var id: String = SpiritRoster.BY_EMOTION[1][0]
	var p := _soul(id, 31)
	var q := _soul(id, 31)
	_run(p, 0.5)
	_run(q, 0.5)
	p.talking = true
	var ds: Array[float] = []
	var dy := 0.0
	for i in 60 * 3:
		p._process(DT)
		q._process(DT)
		ds.append(p._rig.scale.y / q._rig.scale.y - 1.0)
		dy = maxf(dy, p._rig.position.y - q._rig.position.y)
	var dips := 0
	var peak := 0.0
	var jolt := 0.0
	for i in range(1, ds.size() - 1):
		peak = maxf(peak, -ds[i])
		jolt = maxf(jolt, absf(ds[i] - ds[i - 1]))
		if ds[i] < ds[i - 1] and ds[i] <= ds[i + 1] and ds[i] < -0.006:
			dips += 1
	var head_px := peak * float((SpiritRoster.SOULS[id]["anchor"] as Vector2).y - (SpiritRoster.SOULS[id]["head"] as Vector2).y)
	_check("talking : doux hochement de 1,5 à 2 par seconde, tête et corps, petite amplitude", dips >= 4 and dips <= 6 and peak > 0.008 and peak < 0.03
			and dy > 0.5 and dy < 2.0 and head_px > 2.0 and head_px < 6.0, "%d hochements en 3 s, la tête descend de %.1f px, le corps de %.1f px" % [dips, head_px, dy])
	_check("talking : il s'installe en douceur et sans à-coup", absf(ds[1]) < 0.002 and jolt < 0.004, "au plus %.2f %% d'une image à l'autre" % (jolt * 100.0))
	p.talking = false
	var tail := 0.0
	var prev := ds[ds.size() - 1]
	for i in 60:
		p._process(DT)
		q._process(DT)
		var d := p._rig.scale.y / q._rig.scale.y - 1.0
		tail = maxf(tail, absf(d - prev))
		prev = d
	_check("talking faux : le hochement s'éteint en douceur, puis l'âme reprend sa pose", tail < 0.004 and p._rig.scale.is_equal_approx(q._rig.scale)
			and is_equal_approx(p._rig.position.y, q._rig.position.y))
	p.free()
	q.free()


## Colère (`anger` 0..1) : vapeur de plus en plus fréquente, l'âme rosit, trépigne plus fort ; visage fâché s'il est peint.
func _test_anger() -> void:
	var id: String = SpiritRoster.BY_EMOTION[1][0]
	var spawns: Array[int] = []
	var amps: Array[float] = []
	var tints: Array[float] = []
	var from_head := true
	for a: float in [0.0, 0.5, 1.0]:
		var p := _soul(id, 41)
		var q := _soul(id, 41)
		p.anger = a
		var n := 0
		var last := p._puff_i
		var jit := 0.0
		for i in 60 * 8:
			p._process(DT)
			q._process(DT)
			jit = maxf(jit, q._rig.position.y - p._rig.position.y)
			if p._puff_i != last:
				n += 1
				last = p._puff_i
				var started: Vector2 = p._puffs[(p._puff_i + SpiritView.PUFFS - 1) % SpiritView.PUFFS].start
				if started.y > p._center.y or absf(started.x - SpiritView.FEET.x) > 60.0:
					from_head = false
		spawns.append(n)
		amps.append(jit)
		tints.append(p._spr.modulate.g)
		p.free()
		q.free()
	_check("colère : pas de vapeur au calme, des bouffées de plus en plus fréquentes, qui sortent de la tête", spawns[0] == 0 and spawns[1] >= 5
			and spawns[2] > spawns[1] * 2 and from_head, "en 8 s : %d, %d, %d bouffées" % spawns)
	_check("colère : trépignement de plus en plus fort (plus que la patience à bout)", amps[0] < 0.01 and amps[1] > 2.5 and amps[2] > 6.0
			and amps[2] < 8.0, "%.1f, %.1f, %.1f px" % amps)
	_check("colère : l'âme rosit à peine (rose passé), pas au calme", is_equal_approx(tints[0], 1.0) and tints[2] < 0.95 and tints[2] > 0.8
			and tints[1] > tints[2], "vert %.2f, %.2f, %.2f" % tints)

	# visage fâché : pris s'il est peint (image `<id>_fache.png`), quitté quand la colère retombe ou quand l'âme est servie
	var f := _soul(id, 51)
	# depuis le 9 déc. 2026, les 75 âmes ont leur visage fâché peint (art/fantomes/<id>_fache.png)
	var painted := f._tex_fache != null and String(SpiritView._paths(id)[2]) != ""
	f.anger = 1.0
	_run(f, 0.5)
	var takes_face := painted and f._spr.texture == f._tex_fache
	f.anger = 0.0   # retour au calme avant de substituer une image d'essai
	f._process(DT)
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var fake := ImageTexture.create_from_image(img)
	f._tex_fache = fake
	f.anger = 0.6
	f._process(DT)
	var on := f._spr.texture == fake
	f.anger = 0.45
	_run(f, 3.0)
	var held := f._spr.texture == fake
	f.anger = 0.3
	f._process(DT)
	var off := f._spr.texture == f._tex_base
	f.anger = 1.0
	f._process(DT)
	f.happy = true
	f._process(DT)
	var served := f._spr.texture == f._tex_base and is_equal_approx(f._spr.modulate.g, 1.0)
	_check("visage fâché : l'image peinte est chargée et prise à pleine colère", takes_face, "peint : %s" % str(painted))
	_check("visage fâché peint : pris au-delà de 0,5, gardé jusqu'à 0,4, quitté au calme ou servie", on and held and off and served)
	f.free()


## La nuit (`Background.night_k`), les âmes luisent : un halo doux, texture calculée une fois, modulée par la nuit.
func _test_night() -> void:
	var id: String = SpiritRoster.BY_EMOTION[2][0]
	var g := _soul(id, 61)
	var h := _soul(SpiritRoster.BY_EMOTION[0][0], 62)
	Background.night_k = 0.0
	g._process(DT)
	var day := not g._glow.visible
	Background.night_k = 0.5
	g._process(DT)
	var half := g._glow.visible and absf(g._glow.modulate.a - 0.5) < 0.01
	Background.night_k = 1.0
	_run(g, 1.0)
	h._process(DT)
	var night := g._glow.visible and g._glow.modulate.a > 0.99 and g._glow.size.x > g._aura.size.x
	var shared := g._glow.texture == h._glow.texture and g._glow.texture == SpiritView._glow_texture()
	g.show_aura = false
	var hidden := not g._glow.visible
	g.show_aura = true
	_check("nuit : les âmes luisent (halo nul le jour, à moitié au crépuscule, plein la nuit, plus large que l'aura)", day and half and night)
	_check("nuit : une seule texture de lueur pour toutes les âmes ; show_aura la retire aussi", shared and hidden and g._glow.visible)
	Background.night_k = 0.0
	g._process(DT)
	_check("jour revenu : plus de lueur", not g._glow.visible)
	g.free()
	h.free()


# ---------------------------------------------------------------- 5) yeux

## Épisodes où l'état alt des yeux est affiché : [[début, durée], …].
func _eye_episodes(v: SpiritView, secs: float) -> Array:
	var out: Array = []
	var t := 0.0
	var on := false
	var t0 := 0.0
	for i in roundi(secs / DT):
		v._process(DT)
		t += DT
		var alt := v.eyes_alt_shown()
		if alt and not on:
			t0 = t
		elif on and not alt:
			out.append([t0, t - t0])
		on = alt
	return out


func _test_eyes() -> void:
	var clos := _first_with_alt("clos")
	var ouvert := _first_with_alt("ouvert")
	_check("le répertoire a des âmes qui clignent (« clos ») et des âmes qui entrouvrent les yeux (« ouvert »)", clos != "" and ouvert != "", "clos : %s, ouvert : %s" % [clos, ouvert])
	if clos != "":
		var v := _soul(clos, 31)
		var ep := _eye_episodes(v, 600.0)
		var bad := 0
		var doubles := 0
		var triple := false
		var was_double := false
		for i in ep.size():
			var dur: float = ep[i][1]
			if dur < 0.10 or dur > 0.15:
				bad += 1
			if i == 0:
				continue
			var gap: float = ep[i][0] - (ep[i - 1][0] + ep[i - 1][1])
			if gap < 0.3:
				doubles += 1
				if was_double or gap < 0.12:
					triple = true
				was_double = true
			else:
				was_double = false
				if gap < 2.5 - 0.02 or gap > 6.0 + 0.04:
					bad += 1
		var first: float = ep[0][0] if not ep.is_empty() else -1.0
		_check("« clos » (%s) : clignement de 0,12 s toutes les 2,5 à 6 s, parfois double, jamais triple" % clos,
				ep.size() > 90 and bad == 0 and doubles >= 3 and doubles < ep.size() / 3 and not triple and first > 1.4 and first < 3.7,
				"%d clignements en 10 min dont %d doubles, premier à %.1f s, hors gabarit : %d" % [ep.size(), doubles, first, bad])
		_check("clignement : l'image de base revient", not v.eyes_alt_shown() or v._eye_left > 0.0)
		v.free()
	if ouvert != "":
		var w := _soul(ouvert, 32)
		var ep2 := _eye_episodes(w, 600.0)
		var bad2 := 0
		for i in ep2.size():
			var dur2: float = ep2[i][1]
			if dur2 < 0.68 or dur2 > 0.74:
				bad2 += 1
			if i > 0:
				var gap2: float = ep2[i][0] - (ep2[i - 1][0] + ep2[i - 1][1])
				if gap2 < 6.0 - 0.02 or gap2 > 12.0 + 0.04:
					bad2 += 1
		var first2: float = ep2[0][0] if not ep2.is_empty() else -1.0
		_check("« ouvert » (%s) : les yeux s'ouvrent 0,7 s toutes les 6 à 12 s" % ouvert, ep2.size() >= 45 and ep2.size() <= 100 and bad2 == 0 and first2 > 3.5 and first2 < 7.3,
				"%d fois en 10 min, première à %.1f s, hors gabarit : %d" % [ep2.size(), first2, bad2])
		w.free()


# ---------------------------------------------------------------- 6) mouvements réduits

func _test_reduced_motion() -> void:
	var id := _first_with_alt("clos")
	if id == "":
		id = SpiritRoster.BY_EMOTION[0][0]
	Access.reduced_motion = true
	var r := _soul(id, 5)
	r.story_mark = true
	r.patience = 0.99
	r.pulse()
	r.happy = true
	r.happy = false
	r.talking = true
	r.anger = 1.0
	var rest := Vector2(SpiritView.FEET.x, SpiritView.FEET.y - r._lift)
	r._process(DT)
	var mote0: Vector2 = r._motes[0].position
	var moved := false
	var blinked := false
	var steam := 0
	for i in 60 * 30:
		r._process(DT)
		if r._rig.position != rest or r._rig.rotation != 0.0 or r._rig.scale != Vector2.ONE or r._aura.scale != Vector2.ONE \
				or r._mark.scale != Vector2.ONE or r._motes[0].position != mote0:
			moved = true
		if r.eyes_alt_shown() or (r._spr.texture != r._tex_base and r._spr.texture != r._tex_fache):
			blinked = true   # (le visage fâché, image fixe, reste permis)
		steam = maxi(steam, r.puffs_shown())
	_check("mouvements réduits : image fixe pendant 30 s (ni lévitation, ni saut, ni hochement, ni trépignement, même fâchée)", not moved)
	_check("mouvements réduits : yeux de base, jamais l'état alt", not blinked and r._tex_base != null)
	_check("mouvements réduits : pas de vapeur", steam == 0)
	r.talking = false
	r.anger = 0.0

	Access.reduced_motion = false
	_run(r, 1.0)
	_check("mouvements rétablis : l'âme reprend sa lévitation", r._rig.position != rest and r._motes[0].position != mote0)
	# coupure en plein clignement : retour immédiat à l'image de base et à la pose de repos
	var caught := false
	for i in 60 * 20:
		r._process(DT)
		if r.eyes_alt_shown():
			caught = true
			break
	Access.reduced_motion = true
	r._process(DT)
	_check("réglage coché en plein clignement : image de base et pose de repos aussitôt", (caught or r._tex_alt == null) and r._spr.texture == r._tex_base and r._rig.position == rest
			and r._rig.rotation == 0.0 and r._rig.scale == Vector2.ONE)
	Access.reduced_motion = false
	r.free()


# ---------------------------------------------------------------- 7) le vrai comptoir

func _test_counter() -> void:
	SpiritView.forget_recent()
	Engine.time_scale = 6.0
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.souls_served = 60
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var counter: Counter = main._counter
	var sp: SpiritView = counter.spirit
	_check("SpiritView ne dessine rien lui-même (pas de _draw : tout passe par des nœuds)", not _has_script_method(sp, "_draw") and sp.size == SpiritView.BOX)
	# la première image après l'instanciation est longue (×6) : sans cette attente, une machine chargée la voit dépasser le minuteur, qui
	# passe avant la fin du glissement d'entrée
	await get_tree().process_frame
	await _wait(3.0)
	_check("une âme ordinaire est au guichet, image chargée pendant son entrée", counter.state == Counter.State.WAITING and sp.has_image()
			and SpiritRoster.BY_EMOTION[counter.spirit_emotion].has(sp.character_id), "%s, émotion %d" % [sp.character_id, counter.spirit_emotion])
	_check("elle est à sa place : boîte en SPIRIT_REST, ourlet à y ≈ 275 de la boîte", sp.position == Counter.SPIRIT_REST and absf(sp._rig.position.x - 130.0) < 0.01
			and sp._rig.position.y < 281.0 and sp._rig.position.y > 215.0, "ourlet à y = %.0f" % sp._rig.position.y)
	_check("sa fiche est générée avec sa graine et son personnage", not counter.lore.is_empty()
			and counter.lore == SoulsLore.generate(counter.spirit_emotion, counter.target_item, sp.soul_seed, sp.character_id), String(counter.lore.get("name", "")))

	# rien n'est redessiné d'une image à l'autre : le « ? » et les signes une fois, la jauge quand elle avance d'un pixel
	var n := [0, 0, 0, 0]
	sp._mark.draw.connect(func() -> void: n[0] += 1)
	sp._gauge.draw.connect(func() -> void: n[1] += 1)
	for m: Node2D in sp._motes:
		m.draw.connect(func() -> void: n[2] += 1)
	var puff_draws := [0]
	for pf: Node2D in sp._puffs:
		pf.draw.connect(func() -> void: puff_draws[0] += 1)
	get_tree().process_frame.connect(func() -> void: n[3] += 1)
	# fâchée et en pleine nuit pendant la mesure : la vapeur et la lueur ne redessinent rien non plus. Le comptoir écrit
	# la colère à chaque image d'après l'attente : on le met en retard (colère pleine) plutôt que d'écrire sp.anger
	counter._wait_time = Counter.PATIENCE_TIME * 1.8
	var p0 := counter.patience
	var night0 := Background.night_k
	Background.night_k = 1.0
	await _wait(12.0)
	var gauge_px := int((counter.patience - p0) * (SpiritView.GAUGE_SIZE.x - 4.0)) + 2
	# (un redessin d'ensemble reste permis : en rendu logiciel, la cuisson des couches du comptoir en déclenche un)
	_check("aucun redessin par image : le « ? » et les signes restent tels quels, la jauge se redessine à chaque pixel gagné", n[3] > 40 and n[0] <= 1
			and n[2] <= sp._motes.size() and n[1] <= gauge_px, "%d images : « ? » %d, signes %d, jauge %d (elle a avancé de %d px)" % [n[3], n[0], n[2], n[1], gauge_px - 2])
	_check("fâchée, la nuit : chaque bouffée de vapeur n'est dessinée qu'une fois", puff_draws[0] <= SpiritView.PUFFS and sp.puffs_shown() > 0,
			"%d dessins pour %d bouffées" % [puff_draws[0], SpiritView.PUFFS])
	counter._wait_time = 0.0
	sp.anger = 0.0
	Background.night_k = night0
	_check("la jauge suit la patience du comptoir", is_equal_approx(sp.patience, counter.patience) and counter.patience > 0.1 and sp._gauge.visible, "%.2f" % sp.patience)

	# douze âmes de suite au vrai comptoir : jamais un des six derniers personnages
	var last: Array[String] = [sp.character_id]
	var repeats := 0
	for i in 12:
		counter._spawn()
		if last.has(sp.character_id) or not SpiritRoster.BY_EMOTION[counter.spirit_emotion].has(sp.character_id):
			repeats += 1
		last.append(sp.character_id)
		if last.size() > SpiritView.RECENT_MAX:
			last.pop_front()
	_check("douze âmes de suite au comptoir : personnages de leur émotion, jamais un des six derniers", repeats == 0, ", ".join(PackedStringArray(last)))

	# départ pour l'Atelier : le personnage et la graine de la fiche sont rangés dans le travail en cours
	await _wait(3.0)
	var id0 := sp.character_id
	var seed0 := sp.soul_seed
	var lore0: Dictionary = counter.lore.duplicate(true)
	var emo0 := counter.spirit_emotion
	var item0 := counter.target_item
	Game.levels[Game.F_WORKSHOP] = 1
	Game.invalidate()
	counter.state = Counter.State.REPAIRING
	counter._send_to_workshop()
	_check("départ pour l'Atelier : personnage et graine rangés dans Game.current_job", Game.has_job() and String(Game.current_job.get("perso", "")) == id0
			and int(Game.current_job.get("lore_seed", -1)) == seed0 and id0 != "", "%s, graine %d" % [id0, seed0])

	# le guichet est refermé puis rouvert (retour au menu) : l'âme qui attend son objet réparé est la même, avec la même fiche
	main.queue_free()
	await _wait(0.5)
	for i in 3:
		SpiritView._remember(SpiritRoster.BY_EMOTION[emo0][i])   # d'autres âmes sont passées entre-temps
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	counter = main._counter
	sp = counter.spirit
	_check("reprise : la même âme revient chercher son objet (même personnage, même graine)", sp.character_id == id0 and sp.soul_seed == seed0
			and counter.spirit_emotion == emo0 and counter.target_item == item0, "%s, graine %d" % [sp.character_id, sp.soul_seed])
	_check("reprise : même fiche (nom, âge, métier, mort)", counter.lore.get("name") == lore0.get("name") and counter.lore.get("age") == lore0.get("age")
			and counter.lore.get("job") == lore0.get("job") and counter.lore.get("death") == lore0.get("death"), String(counter.lore.get("name", "")))
	await get_tree().process_frame   # (voir plus haut : la première image après l'instanciation)
	await _wait(3.0)
	_check("reprise : elle attend sa réparation, image affichée", counter.state == Counter.State.REPAIRING and sp.has_image())

	# ancienne sauvegarde : le travail en cours n'a ni personnage ni graine
	Game.current_job.erase("perso")
	Game.current_job.erase("lore_seed")
	counter._spawn(true)
	_check("ancienne sauvegarde (sans ces clés) : un personnage de l'émotion, une fiche, aucune erreur", SpiritRoster.BY_EMOTION[emo0].has(sp.character_id)
			and not counter.lore.is_empty(), sp.character_id)

	# aller-retour par la sauvegarde
	Game.current_job["perso"] = id0
	Game.current_job["lore_seed"] = seed0
	var snap: Dictionary = Game.to_dict().duplicate(true)
	var saved: Dictionary = snap.get("current_job", {})
	_check("sauvegarde : le travail en cours emporte le personnage et la graine", String(saved.get("perso", "")) == id0 and int(saved.get("lore_seed", -1)) == seed0)

	# âme de dossier : son image, son « ? » au-dessus de la tête
	Game.current_job = {}
	Game.stories_heard.clear()
	Game.souls_since_dossier = Game.FIRST_DOSSIER_PITY
	counter._spawn()
	await _wait(3.0)
	var did := counter.dossier_id
	_check("le premier dossier arrive avec son « ? »", did == 100 and counter.state == Counter.State.STORY and sp.story_mark and sp.dossier_id == did, "dossier %d" % did)
	var mark_y := sp._rig.position.y + sp._mark.position.y
	var head_y := sp._rig.position.y + (SpiritRoster.SOULS[sp.character_id]["head"] as Vector2).y - (SpiritRoster.SOULS[sp.character_id]["anchor"] as Vector2).y
	_check("âme de dossier : son image, « ? » visible au-dessus de la tête", sp.character_id == String(SpiritRoster.DOSSIERS.get(did, "?")) and sp.has_image()
			and sp._mark.visible and mark_y < head_y - 10.0, "%s, « ? » à y = %.0f, tête à y = %.0f" % [sp.character_id, mark_y, head_y])

	# servie : elle est contente
	counter.state = Counter.State.WAITING
	counter._serve(1.0)
	_check("âme servie : happy, saut de joie lancé", sp.happy and sp._hop_t < SpiritView.HOP_END)
	main.queue_free()
	await _wait(0.5)
	Engine.time_scale = 1.0

	Game.from_dict(snap)
	var back: Dictionary = Game.current_job
	_check("rechargement : le personnage et la graine survivent à Game.from_dict", String(back.get("perso", "")) == id0 and int(back.get("lore_seed", -1)) == seed0,
			"%s, graine %s" % [back.get("perso", "absent"), back.get("lore_seed", "absente")])

	# comme sur le disque : la sauvegarde écrite en JSON puis relue (les nombres y reviennent en flottants), et le guichet rouvert
	var parsed: Variant = JSON.parse_string(JSON.stringify(snap, "\t"))
	Game.from_dict(parsed if parsed is Dictionary else {})
	back = Game.current_job
	_check("sauvegarde écrite puis relue : personnage et graine intacts", String(back.get("perso", "")) == id0 and back.get("lore_seed") is int
			and int(back.get("lore_seed", -1)) == seed0, "%s, graine %s" % [back.get("perso", "absent"), back.get("lore_seed", "absente")])
	for i in 3:
		SpiritView._remember(SpiritRoster.BY_EMOTION[emo0][i])   # d'autres âmes sont passées avant la fermeture du jeu
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	sp = main._counter.spirit
	_check("partie rechargée : la même âme revient chercher son objet réparé (même personnage, même fiche)", sp.character_id == id0 and sp.soul_seed == seed0
			and main._counter.lore.get("name") == lore0.get("name"), "%s, graine %d" % [sp.character_id, sp.soul_seed])
	main.queue_free()
	await _wait(0.5)
	Game.from_dict({})


func _has_script_method(o: Object, method: String) -> bool:
	var s: Script = o.get_script()
	for m: Dictionary in s.get_script_method_list():
		if String(m["name"]) == method:
			return true
	return false


# ---------------------------------------------------------------- 8) temps de chargement

func _test_loading() -> void:
	var ids: Array = SpiritRoster.SOULS.keys()
	var headless := DisplayServer.get_name() == "headless"
	# chargement direct de deux images (fichiers déjà dans le cache du système : c'est le décodage que l'on mesure)
	var worst := 0
	var total := 0
	var count := mini(ids.size(), 20)
	for i in count:
		var t0 := Time.get_ticks_usec()
		for p: String in SpiritView._paths(ids[i]):
			if p != "":
				ResourceLoader.load(p, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
		var us := Time.get_ticks_usec() - t0
		worst = maxi(worst, us)
		total += us
	print("chargement direct des deux images d'une âme (%d âmes, %s) : %.1f ms en moyenne, %.1f ms au pire ; une image dure 16,7 ms" % [
			count, "sans carte graphique" if headless else "avec envoi à la carte graphique", total / 1000.0 / count, worst / 1000.0])
	if headless:
		_check("en headless, le chargement est direct (le rendu factice ne supporte pas l'arrière-plan)", not SpiritView._use_threads())
		return

	# avec un affichage, en arrière-plan : ce qui reste à la charge du fil principal (demander, récupérer, envoyer à la carte)
	var bg_worst := 0
	var bg_total := 0
	var stuck := false
	for i in count:
		var paths: Array = SpiritView._paths(ids[i])
		var t0 := Time.get_ticks_usec()
		for p: String in paths:
			if p != "":
				ResourceLoader.load_threaded_request(p, "Texture2D", false, ResourceLoader.CACHE_MODE_IGNORE)
		var us := Time.get_ticks_usec() - t0
		var waited := 0
		var busy := true
		while busy and waited < 3000:
			OS.delay_msec(1)
			waited += 1
			busy = false
			for p: String in paths:
				if p != "" and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					busy = true
		stuck = stuck or busy
		t0 = Time.get_ticks_usec()
		for p: String in paths:
			if p != "":
				ResourceLoader.load_threaded_get(p)
		RenderingServer.force_sync()
		us += Time.get_ticks_usec() - t0
		bg_worst = maxi(bg_worst, us)
		bg_total += us
	_check("chargement en arrière-plan : il se termine sans l'aide du fil principal", not stuck)

	# et au vrai rythme : l'image arrive quelques images après l'installation de l'âme
	var v := SpiritView.new()
	add_child(v)
	var late := 0
	var halo_alone := 0   # images où l'aura flotte sans l'âme
	var halo_after := true
	for i in mini(ids.size(), 12):
		SpiritView._cache.clear()
		SpiritView._cache_ids.clear()
		var id: String = ids[(i * 5 + 3) % ids.size()]
		var info: Dictionary = SpiritRoster.SOULS[id]
		v.setup_soul(int(info["emotion"]), int(info["dossier"]), 3 + i, id)
		var frames := 0
		while not v.has_image() and frames < 120:
			if v._aura.visible:
				halo_alone += 1
			await get_tree().process_frame
			frames += 1
		late = maxi(late, frames)
		halo_after = halo_after and v._aura.visible
	v.queue_free()
	_check("en arrière-plan, l'aura et les signes arrivent avec l'image, pas avant", halo_alone == 0 and halo_after,
			"%d image(s) d'aura seule" % halo_alone)
	print("chargement en arrière-plan : %.2f ms en moyenne et %.2f ms au pire restent sur le fil principal ; image affichée %d image(s) au plus après l'installation de l'âme" % [
			bg_total / 1000.0 / count, bg_worst / 1000.0, late])
	_check("avec un affichage, le chargement se fait en arrière-plan et l'image arrive en quelques images", SpiritView._use_threads() and late < 30
			and bg_worst < worst, "%d image(s)" % late)
