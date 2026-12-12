extends Node
## Le tapis registre replié (TapisReplie et la trappe des réserves au bord droit, agent trappe, 12 déc. 2026), dans la
## vraie scène principale, en headless :
## 1. replié : les objets sur tout le tapis, de x 0 au rideau de la trappe (TrappeData.MOUTH_X), au même pas que registre
##    ouvert, de 3 à 12 objets (Tri Magnétique compris) ; composition intacte (l'objet attendu une fois, intrus uniques,
##    aucun objet confondable, aucune marque, autant d'intrus de son émotion) ; repli pendant une âme : les objets déjà
##    là ne bougent pas, les nouveaux viennent au bout de la file ; âme qui arrive registre replié : ses objets gardent
##    leur distance à la pince, les nouveaux viennent après ;
## 2. ouvert : rien ne change (mêmes compositions, même nombre d'objets en vue, même pas, même boucle, avant tout repli
##    et après des replis) ; l'attente moyenne de l'objet attendu (sa distance à la pince le long du tapis, à la vitesse
##    du tapis), mesurée sur 2 000 âmes par réglage : ouvert, ouvert après des replis, replié (premier passage) ;
## 3. des replis et des retours répétés (inversés en plein glissement) pendant que la pince prend l'objet : image par
##    image, rien ne paraît ni ne disparaît dans la partie visible du tapis (hors de la découpe ou sous le registre, on ne
##    voit rien), tous les objets avancent ensemble, l'objet attendu reste sur sa case, la pince finit sa prise ;
## 4. mouvements réduits : la découpe est au rideau dès que le coin se voit, à la même image, et la boucle allongée ;
## 5. jeu en pause pendant un repli (le registre glisse encore) : la découpe le suit quand même ;
## 6. registre replié : un objet découvert (entre x 880 et le rideau) se prend d'un clic ; un objet dans la trappe, non.
## Lancer : godot --headless --path . res://dev/tapis_replie_test.tscn

const ItemFlight := preload("res://scripts/ui/item_flight.gd")
const SETTINGS := "user://test_settings_tapis_replie.cfg"
const TOL := 0.5                 # px : l'arrondi d'une image

var _bad := 0
var _main: Control
var _fold: PapierFold
var _c: Counter
# l'image d'avant, pour l'audit image par image
var _prev := {}                  # vue -> [objet, x, en vue]
var _prev_r := 880.0
var _prev_builds := -1
var _target_view: ItemView = null
var _issues: Array[String] = []
var _frames_seen := 0
var _spacing_worst := 0.0


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "ÉCHEC ") + what)
	if not ok:
		_bad += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	PapierFold.settings_path = SETTINGS
	PapierFold.reload_settings()
	var was_motion := Access.reduced_motion
	Access.reduced_motion = false
	seed(1212)
	Game.from_dict({"souls_served": 1, "ee": "5.0|3", "ee_lifetime": "5.0|3", "events_fired": ["start"]})
	Game.levels[0] = 1   # le Guichet d'Accueil acheté : le registre se replie
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(3)
	SaveManager.set_process(false)
	Narrator.set_process(false)
	for ch in _main.get_children():
		if ch is PapierFold:
			_fold = ch
	_c = _main._counter
	_check(_fold != null and _c != null and _c._replie != null and _c._replie.get_parent() == _c,
		"la scène principale : le registre qui se replie, le guichet et son tapis replié (enfant du guichet)")
	if _fold == null or _c == null:
		get_tree().quit(1)
		return
	await _audit_control()
	await _geometry()
	await _open_unchanged()
	await _claw_under_folds()
	await _reduced_motion()
	await _paused_fold()
	await _click_uncovered()

	_c.demo_hold = false
	Access.reduced_motion = was_motion
	_fold._set_target(0.0)
	await _frames(5)
	PapierFold.settings_path = "user://settings.cfg"
	PapierFold.reload_settings()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	SaveManager.delete_save()
	print("PROBLÈMES: %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


# ---------------------------------------------------------------- outils

## Replie (ou rouvre) le registre et attend qu'il le soit tout à fait (plus une image : tout s'est posé).
func _fold_now() -> void:
	_fold._set_target(1.0)
	var t0 := Time.get_ticks_msec()
	while not _fold.is_folded() and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	await get_tree().process_frame


func _open_now() -> void:
	_fold._set_target(0.0)
	var t0 := Time.get_ticks_msec()
	while not _fold.is_open() and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	await get_tree().process_frame


## Une âme au hasard (objet ordinaire) : le tapis est composé pour elle.
func _soul_on_belt() -> void:
	_c.target_item = randi() % ItemsData.ITEMS.size()
	_c.spirit_emotion = int(ItemsData.ITEMS[_c.target_item]["emotion"])
	_c.dossier_id = -1
	_c.is_broken = false
	_c._build_belt(false)


## Une âme ordinaire qui attend, indice donné, rien de brisé ; son objet amené sur le tapis, son milieu à `x_mid`.
func _fresh_soul(x_mid: float) -> ItemView:
	_c._spawn()
	_c.dossier_id = -1
	_c.is_broken = false
	_c.state = Counter.State.WAITING
	_c._tween.custom_step(60.0)
	_c.clue_level = 2
	_c.spirit.position = Counter.SPIRIT_REST
	var v := _find_target()
	if v == null:
		return null
	var shift := _c.belt_clip.position.x + v.position.x + ItemFlight.grip_in(v).x - x_mid
	for j in _c._belt_n:
		_c._belt_x[j] = fposmod(_c._belt_x[j] - shift + Counter.ITEM_W, _c._belt_len) - Counter.ITEM_W
		_c.belt_items[j].position.x = _c._belt_x[j]
	return v


func _find_target() -> ItemView:
	var out: ItemView = null
	for i in _c._belt_n:
		if _c.belt_items[i].item_id == _c.target_item:
			out = _c.belt_items[i]
	return out


func _at_rest() -> bool:
	return not _c._arm_closed and absf(_c._arm_drop) < 0.05 and absf(_c._arm_dx) < 0.01 and _c._arm_tw == null \
		and _c._arm_hold_t <= 0.0 and _c._arm_fg_claw == null and _c._arm_ride == null and not _c._arm_coast


func _flights() -> int:
	return get_tree().get_nodes_in_group("item_flight").size()


## Le plus grand écart au pas de la boucle (entre voisins, par-dessus la reprise, longueur de la boucle), en px.
func _spacing_err() -> float:
	var n := _c._belt_n
	if n <= 0:
		return 0.0
	var xs: Array[float] = []
	for i in n:
		xs.append(_c._belt_x[i])
	xs.sort()
	var s := _c._replie.step
	var worst := absf(_c._belt_len - n * s)
	for i in range(1, n):
		worst = maxf(worst, absf(xs[i] - xs[i - 1] - s))
	return maxf(worst, absf(xs[0] + _c._belt_len - xs[n - 1] - s))


## Ce qui ne va pas dans la composition ("" : rien).
func _composition_err() -> String:
	var ids := {}
	var targets := 0
	for i in _c._belt_n:
		var v := _c.belt_items[i]
		if not v.visible:
			return "un objet caché sur le tapis"
		if ids.has(v.item_id):
			return "deux fois l'objet %d" % v.item_id
		ids[v.item_id] = true
		if v.item_id == _c.target_item:
			targets += 1
		elif ItemsData.confusable(_c.target_item, v.item_id):
			return "objet %d confondable avec l'objet attendu" % v.item_id
		if v.broken or v.special or v.dim:
			return "une marque sur l'objet %d" % v.item_id
	return "" if targets == 1 else "l'objet attendu %d fois" % targets


## Registre replié, ce qui ne va pas dans la géométrie du tapis ("" : rien) : découpe au rideau, pas égal, boucle juste
## assez longue, et des objets sur toute la bande visible (jamais plus d'un pas sans objet, ni à gauche ni au rideau ; à
## gauche, comme registre ouvert, la composition peut laisser la première case libre jusqu'à x -60 : Counter._build_belt
## pose les cases de x -60 au bout de la boucle, inchangé).
func _folded_err() -> String:
	var n := _c._belt_n
	var s := _c._replie.step
	var mouth := TrappeData.MOUTH_X
	if absf(_c.belt_clip.size.x - mouth) > 0.01:
		return "découpe à x %.1f" % _c.belt_clip.size.x
	if _spacing_err() > 0.05:
		return "pas inégal (%.2f px)" % _spacing_err()
	if _c._belt_len < mouth + Counter.ITEM_W - 0.01 and n < Counter.MAX_BELT:
		return "boucle trop courte (%.0f px)" % _c._belt_len
	if n > _c._replie.base_n and (n - 1) * s >= mouth + Counter.ITEM_W:
		return "une case de trop (%d)" % n
	var seen: Array[float] = []
	for i in n:
		var x := _c._belt_x[i]
		if x + Counter.ITEM_W > 0.0 and x < mouth:
			seen.append(x)
	seen.sort()
	if seen.is_empty() or seen[0] > s - Counter.ITEM_W * 0.5 + 0.01 or seen[seen.size() - 1] < mouth - s - 0.01:
		return "bande visible pas remplie (%s)" % str(seen)
	return ""


# ---------------------------------------------------------------- l'audit image par image

## La partie visible du tapis : de x 0 au bord de la découpe, et pas sous la feuille du registre quand elle est opaque
## (le trait de son bord est à Papier.EDGE_X + son glissement).
func _window() -> float:
	var r := _c.belt_clip.size.x
	if _fold.sheet.modulate.a >= 0.999:
		r = minf(r, Papier.EDGE_X - 1.25 + _fold.position.x)
	return r


## [objet, x, en vue, affiché] de chaque case de la boucle.
func _snap(r: float) -> Dictionary:
	var out := {}
	for i in _c._belt_n:
		var v := _c.belt_items[i]
		var x := _c._belt_x[i]
		out[v] = [v.item_id, x, v.visible and x + Counter.ITEM_W > TOL and x < r - TOL, v.visible]
	return out


func _audit_reset() -> void:
	_prev_r = _window()
	_prev = _snap(_prev_r)
	_prev_builds = _c._replie.builds
	_target_view = _find_target()


func _issue(s: String) -> void:
	if _issues.size() < 12:
		print("      ", s)
	_issues.append(s)


## Compare l'image qui vient d'être montrée à la précédente : tous les objets avancent du même pas (ou font le tour de la
## boucle) ; un objet n'entre dans la partie visible que par un bord (le rideau ou le registre à droite) ; il n'en sort
## que par un bord, ou dans la pince ; l'objet attendu reste sur sa case.
func _audit(tag: String) -> void:
	var r := _window()
	var cur := _snap(r)
	_frames_seen += 1
	_spacing_worst = maxf(_spacing_worst, _spacing_err())
	if _c._replie.builds != _prev_builds:   # une âme nouvelle : tout le tapis est recomposé (comme toujours)
		_prev = cur
		_prev_r = r
		_prev_builds = _c._replie.builds
		_target_view = _find_target()
		return
	# l'avance de cette image : la même pour tous (sauf la reprise de la boucle)
	var mv := NAN
	for v: ItemView in cur:
		var was: Array = _prev.get(v, [])
		if not was.is_empty() and int(was[0]) == int((cur[v] as Array)[0]):
			var d := float(was[1]) - float((cur[v] as Array)[1])
			if d > -0.5 and d < 200.0:
				mv = d
				break
	var mv0 := 0.0 if is_nan(mv) else mv
	for v: ItemView in cur:
		var now: Array = cur[v]
		var was: Array = _prev.get(v, [])
		# reprise de la boucle : l'objet passé sous x -120 revient au bout de la file
		var wrapped := not was.is_empty() and float(was[1]) - mv0 < -Counter.ITEM_W and float(now[1]) > float(was[1])
		if not was.is_empty() and not is_nan(mv) and not wrapped and absf(float(was[1]) - float(now[1]) - mv) > 0.05:
			_issue("%s : l'objet %d saute de %.1f px (le tapis avance de %.1f)" % [tag, int(now[0]), float(now[1]) - float(was[1]), mv])
		if not bool(now[2]):
			continue
		if was.is_empty():
			# case ajoutée à cette image : elle entre par la droite, cachée à l'image d'avant
			if float(now[1]) + mv0 < _prev_r - TOL:
				_issue("%s : l'objet %d paraît à x %.0f (bord visible %.0f, avant %.0f)" % [tag, int(now[0]), float(now[1]), r, _prev_r])
		elif not bool(was[2]):
			# il entre : par la droite (il était affiché, caché sous le registre ou dans la trappe), par la reprise de la
			# boucle (au bout de la file), ou c'est l'objet attendu que la pince a laissé glisser, qui retrouve sa place
			var from_right := bool(was[3]) and float(was[1]) >= _prev_r - TOL and int(was[0]) == int(now[0])
			var wrap_in := wrapped and bool(was[3]) and int(was[0]) == int(now[0])
			var back := v == _target_view and not bool(was[3])
			if not (from_right or wrap_in or back):
				_issue("%s : l'objet %d paraît à x %.0f (bord visible %.0f ; avant : x %.0f, bord %.0f, affiché %s)" % [
					tag, int(now[0]), float(now[1]), r, float(was[1]), _prev_r, str(was[3])])
		elif int(was[0]) != int(now[0]):
			_issue("%s : l'objet en vue à x %.0f change (%d → %d)" % [tag, float(now[1]), int(was[0]), int(now[0])])
	for v: ItemView in _prev:
		var was: Array = _prev[v]
		if not bool(was[2]):
			continue
		var now: Array = cur.get(v, [])
		if not now.is_empty() and bool(now[2]) and int(now[0]) == int(was[0]):
			continue
		# il quitte la partie visible : par la gauche (ou il fait le tour de la boucle), par la droite (le registre qui
		# revient le couvre), ou c'est l'objet attendu, emporté (par la pince ou la main). Une case retirée de la boucle
		# à cette image : jugée là où le tapis l'aurait menée
		var x_now := float(now[1]) if not now.is_empty() else float(was[1]) - mv0
		var gone_left := x_now + Counter.ITEM_W <= TOL + 0.01 or float(was[1]) - mv0 < -Counter.ITEM_W \
			or (not now.is_empty() and float(now[1]) > float(was[1]))
		var covered := x_now >= r - TOL - 0.01
		var taken := v == _target_view and not v.visible
		if not (gone_left or covered or taken):
			_issue("%s : l'objet %d disparaît de x %.0f (bord visible %.0f, avant %.0f)" % [tag, int(was[0]), float(was[1]), r, _prev_r])
	if _target_view != null and _find_target() != _target_view:
		_issue("%s : l'objet attendu n'est plus sur sa case" % tag)
	for p: ItemView in [_c._arm_ride, _c._arm_carry]:
		if p != null and is_instance_valid(p) and (_c.belt_items.has(p) or p.get_parent() == _c.belt_clip):
			_issue("%s : l'objet de la pince est un objet du tapis" % tag)
	_prev = cur
	_prev_r = r


# ---------------------------------------------------------------- 0. l'audit lui-même

## L'audit voit bien un objet qui s'efface, qui change ou qui saute en pleine vue (sinon ses « 0 écarts » ne diraient rien).
func _audit_control() -> void:
	print("--- 0. l'audit image par image voit ce qu'il doit voir")
	_soul_on_belt()
	await _frames(2)
	var victim := -1
	for i in _c._belt_n:
		if _c._belt_x[i] > 150.0 and _c._belt_x[i] < 650.0 and _c.belt_items[i].item_id != _c.target_item:
			victim = i
	if victim < 0:
		_check(false, "l'audit : un objet en vue au milieu du tapis")
		return
	var seen: Array[int] = []
	for k in 3:
		_audit_reset()
		_issues.clear()
		var v := _c.belt_items[victim]
		var id0 := v.item_id
		match k:
			0: v.visible = false
			1: v.item_id = (id0 + 1) % ItemsData.ITEMS.size()
			2: _c._belt_x[victim] += 40.0
		await _frames(1)
		_audit("contrôle")
		seen.append(_issues.size())
		v.visible = true
		v.item_id = id0
		if k == 2:
			_c._belt_x[victim] -= 40.0
	_issues.clear()
	_check(seen[0] > 0 and seen[1] > 0 and seen[2] > 0, "un objet qui s'efface, qui change ou qui saute en pleine vue est relevé (%s)" % str(seen))
	_soul_on_belt()


# ---------------------------------------------------------------- 1. replié : tout le tapis

func _geometry() -> void:
	print("--- 1. registre replié : les objets sur tout le tapis, au même pas")
	_check(_fold.is_open() and not Background.corner_shown and is_equal_approx(_c.belt_clip.size.x, 880.0),
		"au départ : registre ouvert, objets rognés à x 880")
	var live_bad: Array[String] = []
	var build_bad: Array[String] = []
	var dist_bad := 0
	var counts := {}
	var sim_base := 0
	var dec_base := 0
	var sim_extra := 0
	var dec_extra := 0
	for souls: int in [0, 60, 120, 180, 240, 360]:
		for magnet: int in [0, 12]:
			Game.souls_served = souls
			Game.levels[Game.F_SORT] = magnet
			Game.invalidate()
			# a) repli pendant une âme : les objets déjà là ne bougent pas, les nouveaux viennent au bout de la file
			await _open_now()
			_soul_on_belt()
			var n0 := _c._belt_n
			var before := {}
			for i in n0:
				before[_c.belt_items[i]] = [_c.belt_items[i].item_id, _c._belt_x[i]]
			var x_max := -INF
			for i in n0:
				x_max = maxf(x_max, _c._belt_x[i])
			await _fold_now()
			var e := _folded_err()
			if e == "":
				e = _composition_err()
			for v: ItemView in before:
				var i := _c.belt_items.find(v)
				if i < 0 or i >= _c._belt_n or v.item_id != int(before[v][0]) or absf(_c._belt_x[i] - float(before[v][1])) > 0.01:
					e = "un objet déjà là a bougé ou changé"
			for i in range(n0, _c._belt_n):
				if _c._belt_x[i] < x_max:
					e = "une case nouvelle n'est pas au bout de la file"
			if e != "":
				live_bad.append("%d âmes, tri %d : %s" % [souls, magnet, e])
			# b) des âmes qui arrivent registre replié
			for r in 30:
				_soul_on_belt()
				var e2 := _folded_err()
				if e2 == "":
					e2 = _composition_err()
				if e2 != "":
					build_bad.append("%d âmes, tri %d : %s" % [souls, magnet, e2])
				var nb := _c._replie.base_n
				var z := Counter.ZONE_X - Counter.ITEM_W * 0.5
				for i in _c._belt_n:
					var u := fposmod(_c._belt_x[i] - z, _c._belt_len)
					if (i < nb and u >= nb * _c._replie.step - 0.01) or (i >= nb and u < nb * _c._replie.step - 0.01):
						dist_bad += 1
					var id := _c.belt_items[i].item_id
					if id == _c.target_item:
						continue
					var same := _c._item_emotion(id) == _c.spirit_emotion
					if i < nb:
						dec_base += 1
						sim_base += int(same)
					else:
						dec_extra += 1
						sim_extra += int(same)
				counts["%d→%d" % [nb, _c._belt_n]] = true
	_check(live_bad.is_empty(), "repli pendant une âme : découpe au rideau (x %.1f), même pas, bande remplie jusqu'au rideau, les objets déjà là n'ont pas bougé, les nouveaux au bout de la file %s" % [
		TrappeData.MOUTH_X, "" if live_bad.is_empty() else str(live_bad.slice(0, 4))])
	_check(build_bad.is_empty(), "360 âmes arrivées registre replié : même pas, bande remplie de x 0 au rideau, composition intacte %s" % [
		"" if build_bad.is_empty() else str(build_bad.slice(0, 4))])
	var ks := counts.keys()
	ks.sort()
	print("      objets (registre ouvert → replié) : ", ks)
	_check(dist_bad == 0, "âme arrivée registre replié : ses objets gardent leur distance à la pince, les nouveaux viennent après eux (%d écarts)" % dist_bad)
	var share_b := float(sim_base) / maxf(dec_base, 1)
	var share_e := float(sim_extra) / maxf(dec_extra, 1)
	_check(dec_extra > 100 and absf(share_e - share_b) <= 0.12,
		"les intrus de plus : autant de la même émotion que l'âme (%.0f %% contre %.0f %% parmi les autres, %d intrus de plus)" % [share_e * 100.0, share_b * 100.0, dec_extra])
	Game.levels[Game.F_SORT] = 0
	Game.invalidate()


# ---------------------------------------------------------------- 2. ouvert : rien ne change ; l'attente

## Compose `runs` tapis (âmes au hasard) sans laisser passer d'image ; moyennes : objets, pas, boucle, objets en vue
## (cases qui touchent la bande x 0..découpe), distance de l'objet attendu à la pince le long du tapis (px).
func _compose(runs: int) -> Dictionary:
	var acc := {"n": 0.0, "s": 0.0, "len": 0.0, "seen": 0.0, "d": 0.0, "sig": 0}
	var sig := 0
	for r in runs:
		_soul_on_belt()
		var clip := _c.belt_clip.size.x
		var seen := 0
		for i in _c._belt_n:
			var v := _c.belt_items[i]
			var x := _c._belt_x[i]
			if x + Counter.ITEM_W > 0.0 and x < clip:
				seen += 1
			if v.item_id == _c.target_item:
				var cx := _c.belt_clip.position.x + x + ItemFlight.grip_in(v).x
				acc["d"] += fposmod(cx - Counter.ZONE_X, _c._belt_len)
			if r < 50:
				sig = (sig * 31 + v.item_id * 7 + int(x * 10.0)) % 1000000007
		acc["n"] += _c._belt_n
		acc["s"] += _c._belt_len / _c._belt_n
		acc["len"] += _c._belt_len
		acc["seen"] += seen
	for k: String in ["n", "s", "len", "seen", "d"]:
		acc[k] = float(acc[k]) / runs
	acc["sig"] = sig
	return acc


func _open_unchanged() -> void:
	print("--- 2. registre ouvert : rien ne change ; l'attente de l'objet attendu")
	var v := Game.belt_max_speed()
	for cfg: Array in [[0, 0], [120, 0], [360, 0], [360, 12]]:
		Game.souls_served = int(cfg[0])
		Game.levels[Game.F_SORT] = int(cfg[1])
		Game.invalidate()
		await _open_now()
		seed(4040 + int(cfg[0]) + int(cfg[1]))
		var a := _compose(2000)
		await _fold_now()
		var f := _compose(2000)
		await _open_now()
		seed(4040 + int(cfg[0]) + int(cfg[1]))
		var b := _compose(2000)
		var tag := "%d âmes servies%s" % [int(cfg[0]), ", Tri Magnétique 12" if int(cfg[1]) > 0 else ""]
		print("      %s — ouvert : %.2f objets, pas %.1f px, boucle %.0f px, %.2f en vue ; attente moyenne %.2f s (%.0f px à %.0f px/s)" % [
			tag, a["n"], a["s"], a["len"], a["seen"], float(a["d"]) / v, a["d"], v])
		print("      %s — replié : %.2f objets, pas %.1f px, boucle %.0f px, %.2f en vue ; attente moyenne au premier passage %.2f s, puis un tour en %.2f s (ouvert : %.2f s)" % [
			tag, f["n"], f["s"], f["len"], f["seen"], float(f["d"]) / v, float(f["len"]) / v, float(a["len"]) / v])
		_check(a["sig"] == b["sig"] and is_equal_approx(a["n"], b["n"]) and is_equal_approx(a["s"], b["s"]) and is_equal_approx(a["len"], b["len"])
			and is_equal_approx(a["seen"], b["seen"]) and is_equal_approx(a["d"], b["d"]),
			"%s : registre rouvert après un repli, les mêmes tapis qu'avant tout repli (mêmes objets aux mêmes places, %.2f en vue, attente %.2f s)" % [
				tag, b["seen"], float(b["d"]) / v])
		var half := float(a["len"]) * 0.5
		_check(absf(float(a["d"]) / half - 1.0) <= 0.05, "%s : ouvert, l'attente moyenne est celle d'une demi-boucle (%.0f px pour %.0f, %+.1f %%)" % [
			tag, a["d"], half, (float(a["d"]) / half - 1.0) * 100.0])
		_check(is_equal_approx(f["s"], a["s"]) and absf(float(f["d"]) / float(a["d"]) - 1.0) <= 0.05,
			"%s : replié, même pas (%.1f px) et même attente au premier passage (%+.1f %%)" % [
				tag, f["s"], (float(f["d"]) / float(a["d"]) - 1.0) * 100.0])
	Game.levels[Game.F_SORT] = 0
	Game.invalidate()


# ---------------------------------------------------------------- 3. la pince, sous des replis répétés

func _claw_under_folds() -> void:
	print("--- 3. replis et retours répétés pendant que la pince prend l'objet")
	Game.souls_served = 120
	Game.equipment = {"moteur_vitesse": 2, "bras": 8}
	Game.invalidate()
	_c.demo_hold = true
	await _frames(30)
	_issues.clear()
	_frames_seen = 0
	_spacing_worst = 0.0
	var done := 0
	var runs: Array = [[0.05, true], [0.11, false], [0.17, true], [0.23, false], [0.31, true], [0.08, false], [0.37, false], [0.13, true]]
	var toggles := 0
	var reversals := 0
	for run: Array in runs:
		var period: float = run[0]
		if bool(run[1]):
			await _fold_now()
		else:
			await _open_now()
		var v := _fresh_soul(Counter.ZONE_X + 240.0)
		if v == null:
			_check(false, "la pince : l'objet attendu est sur le tapis")
			continue
		_audit_reset()
		var served0 := Game.souls_served
		var t := 0.0
		var next := period
		var finished := false
		while t < 8.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			_audit("pince, replis toutes les %.2f s" % period)
			if _c._arm_luck < 0.0:
				_c._arm_luck = 0.0   # la pince ne rate pas : ses ratés ne sont pas l'objet de cet essai
			if Game.souls_served == served0 and t >= next:
				var mid := _fold.progress() > 0.0 and _fold.progress() < 1.0
				_fold._set_target(0.0 if _fold.target >= 1.0 else 1.0)
				toggles += 1
				reversals += int(mid)
				next += period
			if Game.souls_served > served0 and _at_rest() and _flights() == 0:
				finished = true
				break
		done += int(finished)
	_check(done == runs.size(), "la pince finit chaque prise et l'âme est servie (%d sur %d), sous %d replis ou retours (%d inversés en plein glissement)" % [
		done, runs.size(), toggles, reversals])
	_check(_issues.is_empty(), "image par image (%d images) : rien ne paraît ni ne disparaît dans la partie visible du tapis, tous les objets avancent ensemble, l'objet attendu reste sur sa case, l'objet de la pince n'est pas un objet du tapis (%d écarts)" % [
		_frames_seen, _issues.size()])
	_check(_spacing_worst <= 0.05, "le pas de la boucle reste le même partout (pire écart %.3f px)" % _spacing_worst)
	# rouvert pour de bon : la boucle retrouve la composition de l'âme (n cases), sans rien couper en vue
	await _open_now()
	var t2 := 0.0
	while _c._belt_n != _c._replie.base_n and t2 < 6.0:
		await get_tree().process_frame
		t2 += get_process_delta_time()
	_check(_c._belt_n == _c._replie.base_n and is_equal_approx(_c._belt_len, _c._replie.base_n * _c._replie.step)
		and is_equal_approx(_c.belt_clip.size.x, 880.0),
		"rouvert : la boucle retrouve ses %d cases (%.0f px) et la découpe x 880 (en %.1f s)" % [_c._replie.base_n, _c._belt_len, t2])
	_c.demo_hold = false


# ---------------------------------------------------------------- 4. mouvements réduits

func _reduced_motion() -> void:
	print("--- 4. mouvements réduits")
	Access.reduced_motion = true
	await _open_now()
	_c.demo_hold = true
	var v := _fresh_soul(Counter.ZONE_X + 500.0)
	_audit_reset()
	_issues.clear()
	_frames_seen = 0
	var clip_bad := 0
	var n_bad := 0
	var between := 0
	var shown := 0
	var t := 0.0
	var next := 0.15
	var gaps: Array[float] = [0.07, 0.2, 0.4, 0.11]
	var k := 0
	while t < 3.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		_audit("mouvements réduits")
		if _c._arm_luck < 0.0:
			_c._arm_luck = 0.0
		if Background.corner_shown:
			shown += 1
			if absf(_c.belt_clip.size.x - TrappeData.MOUTH_X) > 0.01:
				clip_bad += 1
			if _c._belt_n != _c._replie.want():
				n_bad += 1
		if _fold.position.x > 0.5 and _fold.position.x < PapierFold.DX - 0.5:
			between += 1
		if t >= next:
			_fold._set_target(0.0 if _fold.target >= 1.0 else 1.0)
			next += gaps[k % gaps.size()]
			k += 1
	_check(v != null and shown > 0 and clip_bad == 0 and n_bad == 0,
		"le coin se voit (%d images) : la découpe est au rideau et la boucle allongée à chacune, dès la première (%d, %d écarts)" % [shown, clip_bad, n_bad])
	_check(between == 0, "le registre ne glisse pas (aucune position intermédiaire)")
	_check(_issues.is_empty(), "%d replis et retours, %d images : rien ne paraît ni ne disparaît dans la partie visible du tapis (%d écarts)" % [
		k, _frames_seen, _issues.size()])
	_c.demo_hold = false
	await _open_now()
	Access.reduced_motion = false


# ---------------------------------------------------------------- 5. pause pendant un repli

func _paused_fold() -> void:
	print("--- 5. pause pendant un repli")
	await _open_now()
	_fold._set_target(1.0)
	await _frames(2)
	get_tree().paused = true
	var bad := 0
	var frames := 0
	var t0 := Time.get_ticks_msec()
	while not _fold.is_folded() and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
		frames += 1
		var want_clip := clampf(880.0 + _fold.position.x, 880.0, TrappeData.MOUTH_X)
		if absf(_c.belt_clip.size.x - want_clip) > 0.01 or _c._belt_n != _c._replie.want():
			bad += 1
	await get_tree().process_frame
	var end_ok := absf(_c.belt_clip.size.x - TrappeData.MOUTH_X) < 0.01 and _c._belt_n == _c._replie.want()
	get_tree().paused = false
	_check(_fold.is_folded() and frames > 2 and bad == 0 and end_ok,
		"jeu en pause pendant le repli (le registre glisse encore) : la découpe suit son bord, la boucle est déjà allongée (%d images, %d écarts)" % [frames, bad])
	await _open_now()


# ---------------------------------------------------------------- 6. un clic sur un objet découvert

## Un clic à la fenêtre du jeu, aux coordonnées du jeu (comme registre_repli_test).
func _click(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv, true)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		get_viewport().push_input(ev, true)


## Registre replié : un objet entre x 880 et le rideau se prend d'un clic, comme ailleurs sur le tapis (ni le registre ni
## la trappe, derrière le tapis, ne le couvrent) ; un objet tout entier dans la trappe, lui, ne se prend pas.
func _click_uncovered() -> void:
	print("--- 6. un clic sur un objet découvert")
	await _fold_now()
	_c.demo_hold = false
	_c._belt_v = 0.0
	_soul_on_belt()
	await _frames(2)
	var got := {}
	for mid: float in [1000.0, TrappeData.MOUTH_X + Counter.ITEM_W * 0.5 + 4.0]:
		var v: ItemView = null
		for i in _c._belt_n:
			if _c.belt_items[i].visible and _c.belt_items[i].item_id != _c.target_item:
				v = _c.belt_items[i]
				break
		if v == null:
			_check(false, "un objet du tapis à prendre")
			return
		# toute la boucle tournée pour que le milieu de cet objet soit à x `mid`
		var shift := _c.belt_clip.global_position.x + v.position.x + Counter.ITEM_W * 0.5 - mid
		for j in _c._belt_n:
			_c._belt_x[j] = fposmod(_c._belt_x[j] - shift + Counter.ITEM_W, _c._belt_len) - Counter.ITEM_W
			_c.belt_items[j].position.x = _c._belt_x[j]
		await _frames(1)
		var hits := [0]
		var cb := func() -> void: hits[0] += 1
		v.pressed.connect(cb)
		_click(Vector2(mid, _c.belt_clip.global_position.y + 60.0))
		await _frames(1)
		v.pressed.disconnect(cb)
		got[mid] = hits[0]
	var mids: Array = got.keys()
	_check(int(got[mids[0]]) == 1 and int(got[mids[1]]) == 0,
		"registre replié : un objet découvert (son milieu à x %.0f, entre 880 et le rideau) se prend d'un clic, comme ailleurs ; un objet tout entier dans la trappe (milieu à x %.0f) ne se prend pas (%d et %d clics reçus)" % [
			mids[0], mids[1], got[mids[0]], got[mids[1]]])
	await _open_now()
