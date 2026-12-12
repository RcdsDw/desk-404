extends Node
## La pince et le don (outil de dev, headless, sauvegarde isolée). Un don à la main fait voler l'objet jusqu'à l'âme et le
## retire aussitôt du tapis. La pince (« le câble suit », geste « bras de bureau ») : le tapis continue, son chariot suit
## l'objet, le câble passe devant lui, les mâchoires se referment SUR l'objet (mesuré sur sa vraie silhouette, l'alpha de
## son image), l'âme attend son objet et saute de joie en le recevant ; ses ratés se voient (fermeture trop tôt au-dessus
## de l'objet, objet qui glisse et retombe à sa place) ; un objet qui se brise arrête le tapis un court instant ; 160
## prises sur 160 tombent sur l'objet (les 75 objets, quatre allures du tapis), et encore après une image anormalement
## longue (machine chargée) ; la nuit ; les mouvements réduits (pas de course). L'économie ne change pas (service au même
## moment). Sous l'étiqueteuse, l'étiquette kraft reste nouée à l'objet emporté et pend sous lui (HangingTag, §11).

const ItemFlight := preload("res://scripts/ui/item_flight.gd")

var problems := 0
var _counter: Counter
var _shapes: Dictionary = {}


func _check(ok: bool, what: String) -> void:
	print(("ok     " if ok else "ÉCHEC  ") + what)
	if not ok:
		problems += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _flights() -> int:
	return get_tree().get_nodes_in_group("item_flight").size()


## Le joueur tient (ou lâche) la poire : le tapis roule à sa vitesse maximale.
func _key(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = pressed
	Input.parse_input_event(ev)


## Réglage du tapis et du rythme des âmes : moteur (0 à 4 : 90 à 220 px/s, poire tenue), cafetière et Tubes.
func _setup(moteur: int, cafetiere: int, tubes: int) -> void:
	Game.equipment = {"moteur_vitesse": moteur, "cafetiere": cafetiere, "bras": 8}
	Game.levels[Game.F_TUBES] = tubes
	Game.levels[Game.F_WORKSHOP] = 0
	Game.invalidate()


## Une âme ordinaire qui attend, indice donné, rien de brisé, pas de récit. Avec `x_mid` : son objet (`id` imposé si ≥ 0)
## est amené sur le tapis avec son milieu à cette abscisse du guichet.
func _fresh_soul(x_mid: float = -1.0, id: int = -1) -> ItemView:
	var counter := _counter
	counter._spawn()
	counter.dossier_id = -1
	counter.is_broken = false
	counter.state = Counter.State.WAITING
	counter._tween.custom_step(60.0)   # [porte] son entrée, quelle qu'elle soit, finit d'un coup (son arrivée, périmée, ne fait rien)
	counter.clue_level = 2
	counter.spirit.position = Counter.SPIRIT_REST
	var v: ItemView = null
	for i in counter._belt_n:
		if counter.belt_items[i].visible and counter.belt_items[i].item_id == counter.target_item:
			v = counter.belt_items[i]
	if v == null or x_mid < 0.0:
		return v
	if id >= 0:
		v.item_id = id
		counter.target_item = id
	var shift := _mid_x(v) - x_mid
	for j in counter._belt_n:
		counter._belt_x[j] = fposmod(counter._belt_x[j] - shift + Counter.ITEM_W, counter._belt_len) - Counter.ITEM_W
		counter.belt_items[j].position.x = counter._belt_x[j]
	return v


## L'abscisse (repère du guichet) du milieu de l'objet `v` du tapis : son point de prise.
func _mid_x(v: ItemView) -> float:
	return _counter.belt_clip.position.x + v.position.x + ItemFlight.grip_of(v.item_id).x


func _at_rest() -> bool:
	var c := _counter
	return not c._arm_closed and absf(c._arm_drop) < 0.05 and absf(c._arm_dx) < 0.01 and c._arm_tw == null \
		and c._arm_hold_t <= 0.0 and c._arm_fg_claw == null and c._arm_ride == null and not c._arm_coast


## Attend que la pince soit au repos, l'objet arrivé et l'âme servie partie (au plus `secs`, en temps du jeu).
func _settle(secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if _at_rest() and _flights() == 0 and _counter.state != Counter.State.LEAVING:
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return false


## La silhouette de l'objet `id` : pour chaque colonne de son image, le premier et le dernier pixel plein (l'ombre au sol,
## plus légère, n'en fait pas partie), et l'abscisse du milieu de la silhouette (repère de l'ItemView).
func _shape(id: int) -> Dictionary:
	if _shapes.has(id):
		return _shapes[id]
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/objets/%03d.png" % id))
	var w := img.get_width()
	var h := img.get_height()
	var tops := PackedInt32Array()
	var bots := PackedInt32Array()
	tops.resize(w)
	bots.resize(w)
	var sx := 0.0
	var n := 0
	for x in w:
		var t := -1
		var b := -1
		for y in h:
			if img.get_pixel(x, y).a > 0.784:
				if t < 0:
					t = y
				b = y
				sx += x
				n += 1
		tops[x] = t
		bots[x] = b
	var s := {"tops": tops, "bots": bots, "k": 128.0 / w, "mid": sx / maxf(n, 1.0) * 128.0 / w - 4.0}
	_shapes[id] = s
	return s


## Le point de serrage (là où les mâchoires se rejoignent) dans le repère de l'objet `c`.
func _clamp_local(c: ItemView) -> Vector2:
	var p := Vector2(DecorData.ARM_X + _counter._arm_dx, DecorData.ARM_CLAW0 + DecorData.ARM_DROP * _counter._arm_drop + ItemFlight.JAW)
	return c.get_global_transform().affine_inverse() * (_counter.get_global_transform() * p)


## Relevé d'un serrage sur l'objet `c` : `ex` écart horizontal au milieu de l'objet (px), `dans` le point de serrage tombe
## dans la silhouette, `haut` sa profondeur sous le haut de l'objet (négatif : au-dessus, dans le vide), `lx` son abscisse.
func _measure(c: ItemView) -> Dictionary:
	return _measure_at(c.item_id, _clamp_local(c))


## Le même relevé pour un point de serrage `l` donné dans le repère de l'objet `id`.
func _measure_at(id: int, l: Vector2) -> Dictionary:
	var s := _shape(id)
	var k: float = s["k"]
	var tops: PackedInt32Array = s["tops"]
	var bots: PackedInt32Array = s["bots"]
	var ix := clampi(roundi((l.x + 4.0) / k), 0, tops.size() - 1)
	var iy := (l.y + 6.0) / k
	var t := tops[ix]
	var b := bots[ix]
	return {
		"ex": l.x - float(s["mid"]), "dans": t >= 0 and iy >= t - 1.0 and iy <= b + 1.0,
		"haut": (iy - t) * k if t >= 0 else -999.0, "lx": l.x,
	}


## Lance la prise (ou le raté `kind` : « vide », « glisse ») de `v` et l'observe image par image jusqu'au serrage.
## `stall_ms` > 0 : la machine se fige ce temps-là juste après le départ (l'image suivante est très longue).
func _play(v: ItemView, kind: String = "prise", stall_ms: int = 0) -> Dictionary:
	var counter := _counter
	var x0 := _mid_x(v)
	var seen := {"shut": false, "m": {}, "v0": counter._belt_v, "v_min": counter._belt_v, "v_shut": -1.0, "moved": 0.0,
		"fg": false, "tint": false, "carried": false, "stopped": false, "frames": 0, "others": 999.0}
	var id := v.item_id
	counter._arm_tried = true   # comme dans le jeu : la pince ne retente pas tant que l'objet est dans sa zone
	# la pince note, en serrant, où elle tient l'objet (repère de l'objet) : le relevé se fait là-dessus, même si le
	# serrage tient tout entier entre deux images
	counter._arm_grip = Vector2.INF
	if kind == "prise":
		counter._arm_grab(v)
	else:
		counter._arm_miss(v, kind == "glisse")
	if stall_ms > 0:
		OS.delay_msec(stall_ms)
	var t := 0.0
	while t < 1.2:
		var claw := counter._arm_fg_claw
		if claw != null:
			seen["fg"] = true
			seen["tint"] = bool(seen["tint"]) or claw.self_modulate.is_equal_approx(Background.room_tint)
		seen["v_min"] = minf(float(seen["v_min"]), counter._belt_v)
		if counter._belt_v == 0.0 and counter._arm_hold_t > 0.0:
			seen["stopped"] = true
		var gripped := counter._arm_grip.is_finite()
		if counter._arm_closed or gripped:
			seen["shut"] = true
			seen["v_shut"] = counter._belt_v
			var claw_x := DecorData.ARM_X + counter._arm_dx
			if gripped:
				seen["carried"] = true
				var l := counter._arm_grip + Vector2(0.0, ItemFlight.JAW)
				var carry := counter._arm_carry
				if carry != null and is_instance_valid(carry):
					# étiqueteuse : la copie est tassée comme l'objet du tapis (room_k < 1) ; relevé ramené à pleine taille
					seen["room"] = carry.room_k()
					var top := Vector2(carry.size.x * 0.5, ItemView._ROOM_TOP)
					l = top + (l - top) / carry.room_k()
				seen["m"] = _measure_at(id, l)
				seen["moved"] = x0 - (counter._arm_carry_x0 + ItemFlight.grip_of(id).x)   # (la copie est dans le repère du guichet)
			else:
				# dans le vide : où se trouve le point de serrage par rapport à l'objet resté sur le tapis
				seen["m"] = _measure(v)
			for i in counter._belt_n:
				var o := counter.belt_items[i]
				if o.visible and o != v:
					seen["others"] = minf(float(seen["others"]), absf(claw_x - (counter.belt_clip.position.x + o.position.x + Counter.ITEM_W * 0.5)))
			break
		await get_tree().process_frame
		t += get_process_delta_time()
		seen["frames"] = int(seen["frames"]) + 1
	return seen


## La prise est bonne : mâchoires refermées dans l'objet, à 3 px au plus de son milieu, câble et pince devant lui.
func _good(seen: Dictionary, tag: String) -> void:
	var m: Dictionary = seen["m"]
	_check(bool(seen["carried"]) and not m.is_empty() and bool(m["dans"]), tag + " : le point de serrage tombe dans l'objet")
	if not m.is_empty():
		_check(absf(float(m["ex"])) <= 3.0, tag + " : à 3 px au plus du milieu de l'objet (%.1f)" % float(m["ex"]))
	_check(bool(seen["fg"]) and bool(seen["tint"]), tag + " : le câble et la pince passent devant l'objet, à la teinte de la pièce")


## Les étiquettes pendues (HangingTag) et leurs ficelles encore dans l'arbre.
func _tag_nodes() -> int:
	var n := 0
	for node in get_tree().root.find_children("*", "", true, false):
		if node is HangingTag or node is HangingTag.Twine:
			n += 1
	return n


## Ce que l'étiquette pendue ne doit jamais couvrir : la fiche de l'âme, sa bulle, sa jauge de patience (rectangles dans
## le repère de l'écran, quand ils sont affichés).
func _guarded() -> Dictionary:
	var c := _counter
	var out := {}
	if c.card.visible and c.card.modulate.a > 0.05:
		out["fiche"] = c.card.get_global_rect()
	if c.bubble_k > 0.02 and c._bubble_text != "" and c._bubble_rect.size.x > 0.0:
		out["bulle"] = c.get_global_transform() * c._bubble_rect
	if c.spirit._gauge.visible:
		out["jauge"] = c.spirit._gauge.get_global_rect()
	return out


## L'étiquette nouée à l'objet d'un geste (`start` : la prise, la glissade ou le don), suivie image par image pendant
## `secs` s au plus, jusqu'à ce que l'objet et la pince soient au repos. Relevés : "tag" (une étiquette était nouée à la
## copie), "first" (à la première image, écart à l'étiquette du tapis, px), "hang" et "swing" (les plus grands), "front"
## (images où elle aurait pu passer devant le câble ou la pince), "jaw" (marge la plus faible sous les mâchoires pendant
## que la pince porte l'objet, px), "far" (le plus grand écart de son œillet au nœud sous l'objet, rapporté à sa
## ficelle), "covers" (ce qu'elle a couvert), "last_hang" et "last_rest" (à sa dernière image : posée comme sur le tapis ?).
func _watch_tag(v: ItemView, start: Callable, secs: float = 2.0) -> Dictionary:
	var counter := _counter
	var vx := v.get_global_transform()
	var belt_poly := PackedVector2Array()
	for p: Vector2 in v.etiquette_layout().get("poly", PackedVector2Array()):
		belt_poly.append(vx * p)
	var r := {"tag": false, "first": INF, "hang": 0.0, "swing": 0.0, "front": 0, "jaw": INF, "far": 0.0, "covers": {},
		"last_hang": -1.0, "last_rest": false, "tilt": 0.0, "cols": {}, "plain": true}
	var before := get_tree().get_nodes_in_group("item_flight")
	start.call()
	var c: ItemView = null
	for n in get_tree().get_nodes_in_group("item_flight"):
		if not before.has(n):
			c = n
	var t := 0.0
	var first := true
	while t < secs:
		if c != null and is_instance_valid(c) and not c.is_queued_for_deletion():
			var tag := HangingTag.of(c)
			if tag != null:
				r["tag"] = true
				var poly := tag.outline_global()
				if first:
					var d := INF
					if poly.size() == belt_poly.size():
						d = 0.0
						for i in poly.size():
							d = maxf(d, poly[i].distance_to(belt_poly[i]))
					r["first"] = d
				r["hang"] = maxf(float(r["hang"]), tag.hang)
				r["swing"] = maxf(float(r["swing"]), absf(tag.swing()))
				# la tête en bas de la pièce : son inclinaison à l'écran (sans balancement) reste celle de l'étiquette pendue
				r["tilt"] = maxf(float(r["tilt"]), absf(c.rotation + tag.rotation - tag.swing() * tag.hang))
				r["last_hang"] = tag.hang
				r["last_rest"] = tag.position.length() < 0.01 and absf(tag.rotation) < 0.0001
				r["cols"] = tag._cols
				# pas de teinte de la pièce (ni sur l'objet, ni sur elle) : seul l'effacement de l'objet la touche
				var m := c.modulate * tag.modulate * tag.self_modulate
				if not (is_equal_approx(m.r, 1.0) and is_equal_approx(m.g, 1.0) and is_equal_approx(m.b, 1.0)):
					r["plain"] = false
				# derrière le câble et la pince : la copie (son étiquette et sa ficelle avec elle) est posée avant eux
				var tw_ok := false
				for n in c.get_children():
					if n is HangingTag.Twine:
						tw_ok = n.show_behind_parent
				if not tw_ok or tag.get_parent() != c:
					r["front"] = int(r["front"]) + 1
				if counter._arm_fg_claw != null and is_instance_valid(counter._arm_fg_claw):
					if c.get_parent() != counter or c.get_index() > counter._arm_fg_claw.get_index() \
							or c.get_index() > counter._arm_fg_rod.get_index():
						r["front"] = int(r["front"]) + 1
				var top := INF
				var box := Rect2(poly[0], Vector2.ZERO)
				for p in poly:
					top = minf(top, p.y)
					box = box.expand(p)
				if counter._arm_carry == c:
					var jaw := counter.get_global_transform() * Vector2(0.0, DecorData.ARM_CLAW0 + DecorData.ARM_DROP * counter._arm_drop + ItemFlight.JAW)
					r["jaw"] = minf(float(r["jaw"]), top - jaw.y)
				var eye := tag.get_global_transform() * tag._eye0
				var tie := c.get_global_transform() * tag._tie
				var reach := ((tag._eye0 - tag._tie).length() + tag._drop) * maxf(absf(c.scale.x), absf(c.scale.y))
				r["far"] = maxf(float(r["far"]), eye.distance_to(tie) - reach)
				var g := _guarded()
				for k: String in g:
					if (g[k] as Rect2).intersects(box):
						r["covers"][k] = int(r["covers"].get(k, 0)) + 1
			first = false
		elif _at_rest() and _flights() == 0:
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	return r


## 11 bis. L'étiquette reste nouée à l'objet que la pince emporte (HangingTag, essai du 12 déc. 2026, actif par défaut) :
## posée d'abord exactement comme sur le tapis (rien ne saute), elle pend sous lui quand il monte, se balance à peine,
## jamais devant le câble ni la pince ni au-dessus des mâchoires, suit l'objet jusque dans les mains de l'âme et
## s'efface avec lui ; s'il glisse, elle retombe avec lui à sa place ; un don à la main l'emporte aussi ; la nuit, mêmes
## couleurs que l'étiquette du tapis (les objets ne prennent pas la teinte de la pièce) ; mouvements réduits : aucun
## balancement ; rien ne reste derrière. Puis, pour les 75 objets, l'étiquette pendue au plus fort du balancement.
func _hanging_tags() -> void:
	var counter := _counter
	var edge := Counter.ZONE_X + Counter.ZONE_HALF - 1.0
	_check(HangingTag.enabled, "étiquette pendue : l'essai est actif par défaut")
	_check(_tag_nodes() == 0, "étiquette pendue : aucune avant le premier geste")
	# prises : un nom court (une ligne), un nom long (deux lignes)
	for id: int in [6, 39]:
		var v := _fresh_soul(edge, id)
		var lines := ItemView.etiquette_lines(String(ItemsData.ITEMS[id]["name"])).size()
		var r := await _watch_tag(v, func() -> void:
			counter._arm_tried = true
			counter._arm_grab(v))
		var what := "étiquette pendue, %s (%d ligne%s)" % [ItemsData.ITEMS[id]["name"], lines, "s" if lines > 1 else ""]
		_check(bool(r["tag"]), what + " : elle reste nouée à l'objet que la pince emporte")
		_check(float(r["first"]) <= 0.5, what + " : au départ, exactement l'étiquette du tapis (écart %.2f px)" % float(r["first"]))
		_check(float(r["hang"]) >= 0.99, what + " : elle quitte le tapis et pend sous l'objet (%.2f)" % float(r["hang"]))
		_check(float(r["swing"]) > 0.005 and float(r["swing"]) <= HangingTag.SWING_MAX + 0.001,
				what + " : elle se balance, à peine (%.3f rad au plus, borne %.2f)" % [float(r["swing"]), HangingTag.SWING_MAX])
		_check(float(r["tilt"]) <= HangingTag.HANG_TILT + 0.02, what + " : elle reste lisible, à peine penchée (%.3f rad)" % float(r["tilt"]))
		_check(int(r["front"]) == 0, what + " : jamais devant le câble ni la pince (%d image(s))" % int(r["front"]))
		_check(float(r["jaw"]) > 0.0 and float(r["jaw"]) < INF, what + " : toujours sous les mâchoires de la pince (marge %.1f px)" % float(r["jaw"]))
		_check(float(r["far"]) <= 1.0, what + " : elle suit l'objet, au bout de sa ficelle (écart %.2f px)" % float(r["far"]))
		_check((r["covers"] as Dictionary).is_empty(), what + " : ne couvre ni la fiche, ni la bulle, ni la jauge %s" % str(r["covers"]))
		_check(await _settle(1.6) and _tag_nodes() == 0, what + " : partie avec l'objet dans les mains de l'âme, rien ne reste")
	# raté : l'objet glisse de la pince et retombe à sa place, son étiquette avec lui (posée comme sur le tapis)
	var vs := _fresh_soul(edge, 41)
	var rs := await _watch_tag(vs, func() -> void:
		counter._arm_tried = true
		counter._arm_miss(vs, true))
	_check(bool(rs["tag"]) and float(rs["hang"]) > 0.2, "étiquette pendue, glissade : elle quitte le tapis avec l'objet (%.2f)" % float(rs["hang"]))
	_check(float(rs["last_hang"]) == 0.0 and bool(rs["last_rest"]), "étiquette pendue, glissade : elle retombe avec lui, posée comme sur le tapis")
	_check(int(rs["front"]) == 0 and float(rs["jaw"]) > 0.0, "étiquette pendue, glissade : jamais devant la pince ni au-dessus des mâchoires (marge %.1f px)" % float(rs["jaw"]))
	_check(await _settle(1.6) and vs.visible and vs.label_tape and _tag_nodes() == 0, "étiquette pendue, glissade : l'objet et son étiquette de nouveau sur le tapis, rien ne reste")
	# raté dans le vide : rien ne quitte le tapis
	var vv := _fresh_soul(edge, 17)
	await _watch_tag(vv, func() -> void:
		counter._arm_tried = true
		counter._arm_miss(vv, false))
	_check(_tag_nodes() == 0 and vv.visible, "étiquette pendue, raté dans le vide : l'étiquette reste sur le tapis avec l'objet")
	await _settle(1.2)
	# don à la main (de loin à gauche, sous la fiche ; de près ; de loin à droite) : l'étiquette part avec l'objet, pendue
	for x: float in [120.0, edge - 40.0, 780.0]:
		var vm := _fresh_soul(x, 34)
		var rm := await _watch_tag(vm, func() -> void: counter._on_item_pressed(vm))
		_check(bool(rm["tag"]) and float(rm["first"]) <= 0.5 and float(rm["hang"]) >= 0.99,
				"étiquette pendue, don à la main (x %.0f) : arrachée au tapis sans saut, elle pend sous l'objet qui vole" % x)
		_check(float(rm["swing"]) <= HangingTag.SWING_MAX + 0.001 and float(rm["far"]) <= 1.0,
				"étiquette pendue, don à la main (x %.0f) : elle le suit, à peine balancée (%.3f rad)" % [x, float(rm["swing"])])
		_check((rm["covers"] as Dictionary).is_empty(), "étiquette pendue, don à la main (x %.0f) : ne couvre ni la fiche, ni la bulle, ni la jauge %s" % [x, str(rm["covers"])])
		_check(await _settle(1.6) and _tag_nodes() == 0, "étiquette pendue, don à la main (x %.0f) : rien ne reste" % x)
	# la nuit : la même étiquette que sur le tapis (ni les objets ni leurs étiquettes ne prennent la teinte de la pièce)
	for n in counter.get_tree().root.find_children("*", "", true, false):
		if n is Background:
			(n as Background).forced_phase = 0.72
	await _wait(0.6)
	var vn := _fresh_soul(edge, 20)
	var rn := await _watch_tag(vn, func() -> void:
		counter._arm_tried = true
		counter._arm_grab(vn))
	_check(Game.is_night() and bool(rn["tag"]) and rn["cols"] == ItemView.etiquette_colors() and bool(rn["plain"]) and float(rn["jaw"]) > 0.0,
			"étiquette pendue, la nuit : même kraft et même encre que l'étiquette du tapis, sous les mâchoires")
	await _settle(1.6)
	for n in counter.get_tree().root.find_children("*", "", true, false):
		if n is Background:
			(n as Background).forced_phase = 0.3
	# mouvements réduits : la pince se montre fermée sur l'objet, il est aussitôt chez l'âme, son étiquette pendue, immobile
	Access.reduced_motion = true
	var vr := _fresh_soul(edge, 39)
	var rr := await _watch_tag(vr, func() -> void:
		counter._arm_tried = true
		counter._arm_grab(vr))
	Access.reduced_motion = false
	_check(bool(rr["tag"]) and float(rr["swing"]) == 0.0 and int(rr["front"]) == 0,
			"étiquette pendue, mouvements réduits : aucun balancement (%.3f rad)" % float(rr["swing"]))
	_check(await _settle(1.2) and _tag_nodes() == 0, "étiquette pendue, mouvements réduits : rien ne reste")
	# l'essai éteint : comme avant, l'étiquette disparaît quand la pince prend l'objet
	HangingTag.enabled = false
	var vo := _fresh_soul(edge, 39)
	var ro := await _watch_tag(vo, func() -> void:
		counter._arm_tried = true
		counter._arm_grab(vo))
	HangingTag.enabled = true
	_check(not bool(ro["tag"]) and _tag_nodes() == 0, "étiquette pendue éteinte (HangingTag.enabled) : l'étiquette disparaît, comme avant")
	await _settle(1.6)
	# les 75 objets, étiquette pendue au plus fort du balancement, d'un côté puis de l'autre : toujours sous le point où les
	# mâchoires se rejoignent, et dans l'écran (objet encore au ras du tapis, au plus bas)
	var worst_jaw := INF
	var worst_id := -1
	var worst_bottom := -INF
	for id: int in ItemFlight.GRIP:
		var iv := ItemView.new()
		iv.item_id = id
		iv.show_label = true
		iv.label_tape = true
		var cp := ItemView.new()
		cp.item_id = id
		cp.room_override = iv.room_k()
		var ht := HangingTag.attach(cp, iv)
		var jaw_y := ItemFlight.grip_in(iv).y
		for pose: Vector2 in [Vector2(0.0, 0.0), Vector2(0.5, -10.0), Vector2(0.5, 10.0), Vector2(1.0, -10.0), Vector2(1.0, 10.0)]:
			ht._phi = pose.y
			ht.hang = pose.x
			for p: Vector2 in ht._shape["poly"]:
				var q := ht.transform * p
				if q.y - jaw_y < worst_jaw:
					worst_jaw = q.y - jaw_y
					worst_id = id
				worst_bottom = maxf(worst_bottom, Counter.BELT_INNER.position.y - 4.0 + q.y + ItemView.KRAFT_DROP.y)
		iv.free()
		cp.free()
	_check(worst_jaw > 2.0, "étiquette pendue, 75 objets : toujours sous les mâchoires, même au plus fort du balancement (marge %.1f px, objet %d)" % [worst_jaw, worst_id])
	_check(worst_bottom <= 720.0, "étiquette pendue, 75 objets : dans l'écran (bas à y = %.0f au plus)" % worst_bottom)


func _ready() -> void:
	Engine.time_scale = 1.0
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	SaveManager.set_process(false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(0.4)
	_counter = main._counter
	var counter := _counter
	Game.levels[Game.F_WORKSHOP] = 0
	Game.invalidate()

	# 0. Chaque objet du jeu a son point de prise, et ce point est dans sa silhouette, à son milieu
	var ids: Array = ItemFlight.GRIP.keys()
	ids.sort()
	var files := 0
	var off := 0
	for f: String in DirAccess.get_files_at("res://art/objets"):
		if f.length() == 7 and f.ends_with(".png") and f.left(3).is_valid_int():   # « NNN.png » (pas la version brisée)
			files += 1
			var id := int(f.left(3))
			if not ItemFlight.GRIP.has(id):
				off += 1
				continue
			var s := _shape(id)
			var g := ItemFlight.grip_of(id)
			var tops: PackedInt32Array = s["tops"]
			var bots: PackedInt32Array = s["bots"]
			var ix := clampi(roundi((g.x + 4.0) / float(s["k"])), 0, tops.size() - 1)
			var iy := (g.y + 6.0) / float(s["k"])
			if tops[ix] < 0 or iy < tops[ix] - 1.0 or iy > bots[ix] + 1.0 or absf(g.x - float(s["mid"])) > 3.0:
				off += 1
	_check(files == ids.size() and files >= 75, "points de prise : un par objet (%d objets, %d points)" % [files, ids.size()])
	_check(off == 0, "points de prise : chacun est dans la silhouette de son objet, à 3 px au plus de son milieu (%d à côté)" % off)

	# 1. Don à la main : l'objet quitte le tapis aussitôt et vole jusqu'à l'âme ; service au même moment qu'avant
	var v := _fresh_soul()
	var served := Game.souls_served
	var given_id := v.item_id
	counter._on_item_pressed(v)
	_check(Game.souls_served == served + 1 and counter.state == Counter.State.LEAVING, "don à la main : âme servie tout de suite")
	_check(not v.visible, "don à la main : l'objet n'est plus sur le tapis")
	_check(_flights() == 1, "don à la main : l'objet vole vers l'âme")
	_check(counter.spirit._hop_t < SpiritView.HOP_END, "don à la main : l'âme saute de joie tout de suite")
	await _wait(0.45)
	_check(_flights() == 0, "don à la main : envol fini en moins de 0,45 s")
	# (la vue peut déjà resservir au tapis de l'âme suivante, qui entre plus tôt depuis le 9 déc. 2026 : on vérifie l'objet)
	_check(not v.visible or v.item_id != given_id, "don à la main : l'objet n'est pas revenu sur le tapis")
	_check(ItemFlight.FLY <= 0.35, "envol de 0,35 s au plus (%.2f)" % ItemFlight.FLY)

	# 2. La pince prend : le tapis continue, elle suit l'objet, se referme sur lui, le soulève ; l'âme l'attend
	_setup(2, 0, 0)
	_key(true)   # le joueur tient la poire jusqu'à la fin (sauf mention) : tapis à 140 px/s
	await _wait(1.0)
	var edge := Counter.ZONE_X + Counter.ZONE_HALF - 1.0   # l'objet entre dans la zone de saisie
	v = _fresh_soul(edge, 40)   # la pipe : son milieu est à 12 px de celui de sa case
	served = Game.souls_served
	var seen: Dictionary = await _play(v)
	_check(Game.souls_served == served + 1, "pince : âme servie au même moment qu'avant")
	_good(seen, "pince")
	_check(float(seen["v_min"]) > 100.0 and not bool(seen["stopped"]), "pince : le tapis ne s'arrête pas (%.0f px/s au plus bas)" % float(seen["v_min"]))
	_check(float(seen["moved"]) > 5.0, "pince : l'objet a avancé avec le tapis, la pince l'a suivi (%.1f px)" % float(seen["moved"]))
	_check(not v.visible and _flights() == 1, "pince : l'objet est dans la pince, plus sur le tapis")
	_check(counter.spirit._hop_t >= SpiritView.HOP_END, "pince : l'âme ne saute pas encore, elle attend son objet")
	# l'âme qui part attend son objet sans bouger, et saute de joie quand il est dans ses mains
	var hop_seen := false
	var hop_gap := 999.0
	var hop_move := 999.0
	var t := 0.0
	while t < 1.6 and not hop_seen:
		await get_tree().process_frame
		t += get_process_delta_time()
		var gh := counter._ghost
		if gh != null and is_instance_valid(gh) and gh._hop_t < SpiritView.HOP_END:
			hop_seen = true
			hop_move = gh.position.distance_to(Counter.SPIRIT_REST)
			for c: ItemView in get_tree().get_nodes_in_group("item_flight"):
				hop_gap = (c.position + c.pivot_offset).distance_to(gh.position + gh.size * Vector2(0.5, 0.62))
	_check(hop_seen, "pince : l'âme saute de joie en recevant son objet")
	_check(hop_gap <= 8.0, "pince : à ce moment l'objet est dans ses mains (à %.1f px)" % hop_gap)
	_check(hop_move <= 1.0, "pince : elle l'a attendu sans partir (%.1f px)" % hop_move)
	_check(await _settle(1.6), "pince : objet arrivé, pince relevée, rouverte, repassée derrière les objets")
	_check(counter._belt_v > 100.0, "pince : poire toujours tenue, le tapis n'a pas attendu")

	# 3. Raté : la pince se referme trop tôt, au-dessus de l'objet, qui poursuit sa route (le billet : un objet bas)
	v = _fresh_soul(edge, 17)
	served = Game.souls_served
	seen = await _play(v, "vide")
	var mv: Dictionary = seen["m"]
	_check(bool(seen["shut"]) and not bool(seen["carried"]), "raté : la pince se referme sans rien tenir")
	_check(float(mv["haut"]) < 0.0, "raté : elle se referme au-dessus de l'objet (%.0f px trop haut)" % -float(mv["haut"]))
	_check(not bool(seen["stopped"]) and float(seen["v_min"]) > 100.0, "raté : le tapis ne s'arrête pas")
	_check(v.visible and _flights() == 0, "raté : l'objet reste sur le tapis")
	_check(await _settle(1.2), "raté : la pince se relève")
	_check(Game.souls_served == served and counter.state == Counter.State.WAITING, "raté : âme non servie, elle attend toujours")

	# 4. Raté : l'objet glisse de la pince et retombe sur le tapis, à sa place ; le tapis freine et attend
	v = _fresh_soul(edge)
	served = Game.souls_served
	seen = await _play(v, "glisse")
	_good(seen, "glisse")
	_check(float(seen["v_shut"]) == 0.0, "glisse : le tapis est à l'arrêt quand la pince serre")
	_check(float(seen["moved"]) > 3.0, "glisse : le tapis a freiné (l'objet a encore avancé de %.1f px), pas d'arrêt sec" % float(seen["moved"]))
	var gap := 999.0
	t = 0.0
	while t < 1.4:
		await get_tree().process_frame
		t += get_process_delta_time()
		for c: ItemView in get_tree().get_nodes_in_group("item_flight"):
			gap = absf(c.global_position.x - v.global_position.x)
	_check(v.visible and _flights() == 0, "glisse : l'objet est retombé sur le tapis")
	_check(gap <= 1.0, "glisse : il retombe à sa place (écart %.2f px)" % gap)
	_check(Game.souls_served == served and counter.state == Counter.State.WAITING, "glisse : âme non servie, objet toujours attendu")
	_check(_at_rest(), "glisse : pince au repos")

	# 5. L'objet se brise dans la pince (Atelier ouvert) : le tapis s'arrête un court instant, elle se referme dessus
	Game.levels[Game.F_WORKSHOP] = 1
	Game.invalidate()
	v = _fresh_soul(edge)
	counter.is_broken = true
	served = Game.souls_served
	seen = await _play(v)
	_check(counter.state == Counter.State.REPAIRING and Game.souls_served == served, "objet brisé : il part à l'Atelier, l'âme n'est pas servie")
	_check(bool(seen["shut"]) and not bool(seen["carried"]) and _flights() == 0, "objet brisé : la pince se referme dessus sans l'emporter")
	_check(bool(seen["stopped"]) and float(seen["v_shut"]) == 0.0, "objet brisé : le tapis s'arrête un court instant")
	if counter._break_tw:
		counter._break_tw.kill()   # (le test ne va pas jusqu'à l'Atelier)
	_setup(2, 0, 0)
	_check(await _settle(1.4), "objet brisé : pince au repos")

	# 6. Tapis au plus vite, âmes encore lentes : il ralentit juste ce qu'il faut pour que le chariot suive jusqu'au bout
	_setup(4, 0, 0)
	await _wait(1.0)
	v = _fresh_soul(edge)
	seen = await _play(v)
	_good(seen, "tapis au plus vite")
	_check(float(seen["v_shut"]) > 100.0 and float(seen["v_shut"]) < float(seen["v0"]) * 0.85,
		"tapis au plus vite : il ralentit sans s'arrêter (%.0f → %.0f px/s)" % [float(seen["v0"]), float(seen["v_shut"])])
	await _settle(1.6)
	await _wait(0.5)
	_check(counter._belt_v > float(seen["v0"]) * 0.9, "tapis au plus vite : il a repris sa vitesse (%.0f px/s)" % counter._belt_v)

	# 7. Le joueur clique l'objet pendant que la pince descend : rien de plus (âme déjà servie, objet déjà parti)
	_setup(2, 0, 0)
	await _wait(0.6)
	v = _fresh_soul(edge)
	served = Game.souls_served
	counter._arm_tried = true
	counter._arm_grab(v)
	await get_tree().process_frame
	await get_tree().process_frame
	counter._on_item_pressed(v)
	_check(Game.souls_served == served + 1 and _flights() == 1, "clic pendant la descente : une seule âme servie, un seul objet en route")
	_check(await _settle(1.6), "clic pendant la descente : pince au repos, objet arrivé")

	# 8. 160 prises : les 75 objets, quatre allures du tapis ; à chaque fois la pince se referme SUR l'objet
	Engine.time_scale = 4.0   # (les pas restent courts : sans fenêtre, les images s'enchaînent sans attendre)
	var total := 0
	var inside := 0
	var worst := 0.0
	var worst_id := -1
	var slide := 0.0
	var late := 0
	for regime: Array in [[0, 0, 0], [2, 2, 0], [4, 4, 1], [4, 0, 0]]:
		_setup(regime[0], regime[1], regime[2])
		await _wait(1.2)
		for i in 40:
			var id: int = ids[total % ids.size()]
			# trois prises sur quatre à l'entrée de la zone (là où le jeu les déclenche), une sur quatre plus loin dedans
			var x := edge
			if i % 4 == 3:
				x = Counter.ZONE_X - Counter.ZONE_HALF + 2.0 + 36.0 * float(i) / 40.0
			var vi := _fresh_soul(x, id)
			var si: Dictionary = await _play(vi)
			var mi: Dictionary = si["m"]
			total += 1
			if bool(si["carried"]) and not mi.is_empty():
				if bool(mi["dans"]):
					inside += 1
				if not bool(mi["dans"]) or absf(float(mi["ex"])) > 3.0:
					print("       à côté : objet %d, entré en x = %.0f, tapis %.0f px/s, écart %.1f px, %.1f px sous son haut" % [
						id, x, float(si["v0"]), float(mi["ex"]), float(mi["haut"])])
				if absf(float(mi["ex"])) > worst:
					worst = absf(float(mi["ex"]))
					worst_id = id
				# tant qu'elle serre, l'objet ne glisse pas sous elle
				var ci := counter._arm_carry
				while counter._arm_coast and ci != null and is_instance_valid(ci):
					slide = maxf(slide, absf(_clamp_local(ci).x - float(mi["lx"])))
					await get_tree().process_frame
			if not await _settle(3.0):
				late += 1
	Engine.time_scale = 1.0
	_check(total == 160 and inside == total, "160 prises : le point de serrage tombe dans l'objet à chaque fois (%d sur %d)" % [inside, total])
	_check(worst <= 3.0, "160 prises : à 3 px au plus du milieu de l'objet (pire : %.1f px, objet %d)" % [worst, worst_id])
	_check(slide <= 0.5, "160 prises : l'objet ne glisse pas sous la pince pendant le serrage (pire : %.2f px)" % slide)
	_check(late == 0, "160 prises : la pince est revenue au repos après chacune (%d en retard)" % late)

	# 8 bis. Une image anormalement longue juste après le départ (machine chargée ; mesuré le 11 déc. 2026 : jusqu'à 1 s de
	# jeu d'un coup, la pince serrait alors jusqu'à 100 px à côté) : la pince arrive au serrage d'un coup, mais le tapis
	# n'emmène jamais l'objet au-delà de la course du chariot. Elle le serre en son milieu, à l'entrée de la zone comme au fond
	_setup(4, 0, 0)
	await _wait(1.0)
	var stall_worst := 0.0
	for x_st: float in [edge, Counter.ZONE_X - 8.0]:
		var vs := _fresh_soul(x_st, 40)
		var ss: Dictionary = await _play(vs, "prise", 600)
		var ms: Dictionary = ss["m"]
		stall_worst = maxf(stall_worst, absf(float(ms["ex"])) if bool(ss["carried"]) and not ms.is_empty() else 999.0)
		await _settle(2.0)
	_check(stall_worst <= 3.0, "image très longue pendant la prise : la pince serre quand même l'objet en son milieu (%.1f px au pire)" % stall_worst)

	# 9. La nuit : la pince et son câble, au premier plan, prennent la teinte de la pièce
	_setup(2, 0, 0)
	for n in main.find_children("*", "", true, false):
		if n is Background:
			(n as Background).forced_phase = 0.72
	await _wait(0.6)
	v = _fresh_soul(edge)
	seen = await _play(v)
	_check(Game.is_night() and not Background.room_tint.is_equal_approx(Color.WHITE), "nuit : la pièce est teintée")
	_good(seen, "nuit")
	for n in main.find_children("*", "", true, false):
		if n is Background:
			(n as Background).forced_phase = 0.3
	await _settle(1.6)

	# 10. Mouvements réduits : pas de course. Le tapis s'arrête, la pince se montre fermée sur l'objet, il est chez l'âme
	Access.reduced_motion = true
	v = _fresh_soul(edge)
	served = Game.souls_served
	seen = await _play(v)
	_check(Game.souls_served == served + 1, "mouvements réduits : âme servie par la pince")
	_check(int(seen["frames"]) == 0, "mouvements réduits : pas de course, la pince est fermée sur l'objet d'emblée")
	_good(seen, "mouvements réduits")
	_check(float(seen["moved"]) == 0.0 and counter._arm_hold_t > 0.0, "mouvements réduits : rien ne suit rien, le tapis s'arrête un court instant")
	_check(counter.spirit._hop_t >= SpiritView.HOP_END, "mouvements réduits : pas de saut de joie")
	await _wait(0.45)
	_check(_flights() == 0, "mouvements réduits : l'objet est aussitôt chez l'âme")
	_check(await _settle(1.2), "mouvements réduits : pince au repos")
	# raté dans le vide et glissade, sans course non plus
	v = _fresh_soul(edge)
	served = Game.souls_served
	seen = await _play(v, "vide")
	_check(int(seen["frames"]) == 0 and not bool(seen["carried"]), "mouvements réduits, raté : elle se montre fermée au-dessus de l'objet")
	_check(await _settle(1.2) and v.visible and Game.souls_served == served, "mouvements réduits, raté : l'objet reste, l'âme attend")
	v = _fresh_soul(edge)
	seen = await _play(v, "glisse")
	_check(int(seen["frames"]) == 0 and bool(seen["carried"]), "mouvements réduits, glisse : elle se montre fermée sur l'objet")
	_check(await _settle(1.4) and v.visible and Game.souls_served == served, "mouvements réduits, glisse : l'objet est de nouveau sur le tapis, l'âme attend")
	# don à la main : envol direct
	v = _fresh_soul()
	counter._on_item_pressed(v)
	_check(not v.visible, "mouvements réduits, don à la main : l'objet quitte le tapis")
	await _wait(0.25)
	_check(_flights() == 0, "mouvements réduits, don à la main : envol court")
	Access.reduced_motion = false

	# 11. Étiqueteuse : l'objet du tapis est tassé au-dessus de son étiquette ; sa copie dans la pince garde la même taille
	# (elle ne grossit pas d'un coup) et la pince le serre toujours en son milieu
	Game.equipment["etiqueteuse"] = 1
	Game.invalidate()
	counter._apply_labels()
	v = _fresh_soul(edge, 40)
	var rk := v.room_k()
	seen = await _play(v)
	_check(rk < 1.0 and is_equal_approx(float(seen.get("room", -1.0)), rk),
			"étiqueteuse : la copie dans la pince garde le tassement de l'objet du tapis (%.2f / %.2f)" % [float(seen.get("room", -1.0)), rk])
	_good(seen, "étiqueteuse")
	await _settle(1.6)
	await _hanging_tags()
	Game.equipment.erase("etiqueteuse")
	Game.invalidate()
	counter._apply_labels()
	_key(false)

	print("PROBLÈMES: ", problems)
	# on laisse l'âme servie finir de partir : quitter pendant son départ (tweens de _leave) fuit à la sortie, comme dans la base
	await _wait(4.0)
	get_tree().quit()
