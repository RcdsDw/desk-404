extends Node
## La porte de sortie (ExitDoor) et l'âme servie qui s'en va par elle (SoulExit), 12 déc. 2026 (agent sortie), en
## headless, dans la vraie scène du jeu :
##  - la porte : ses images chargées à la création de la scène ; enfant du coin (RoomCorner), juste après son fond (sous
##    ses décos) ; dans le mur nu que le décor lui garde (x 985..1135, y 135..440), de la taille de la porte des âmes, au
##    même seuil ; cachée avec le coin (registre ouvert) ; fermée au repos, rien n'est redessiné ; teintée à l'heure ;
##  - registre replié : l'âme servie part de sa place vers la droite, sans revenir en arrière, en rapetissant ; devant le
##    décor, sous le registre ; la porte, fermée quand elle part, est grande ouverte avant son arrivée et pendant qu'elle
##    passe le seuil ; sa silhouette tient dans l'ouverture ; le chambranle passe devant elle (le masque) ; elle s'efface
##    dans la lumière ; jamais effacée en route ; la porte se referme derrière elle, puis plus rien n'est redessiné ; le
##    rythme ne change pas (la suivante jouable 1,2 × délai après le service) ;
##  - registre ouvert : le même chemin, rognée au trait de séparation (elle glisse sous la colonne) ;
##  - deux âmes à la suite (rythme maximal) : la porte reste ouverte de l'une à l'autre ;
##  - le registre qui se replie, ou qui revient, pendant qu'elle s'en va ;
##  - un fantôme de dossier sur le banc (service par la pince) : elle passe au-dessus de lui et de son « ? » ;
##  - la nuit ; mouvements réduits (elle s'efface à sa place, la porte ne bouge pas ; allumés en pleine sortie) ;
##  - les autres styles d'entrée gardent leur départ ;
##  - bande-annonce : l'âme servie s'en va par la porte de sortie, la bande-annonce finit comme avant, rien ne reste.
## Lancer : godot --headless --path . res://dev/sortie_test.tscn

const SETTINGS := "user://test_settings_sortie.cfg"
const WALL := Rect2(985.0, 135.0, 150.0, 305.0)   # le mur que le décor du coin garde nu pour la porte (contrat)

var _fails: int = 0
## La plus longue image depuis la dernière remise à zéro (une machine chargée fait des images longues).
var _worst_dt: float = 0.0
var _main: Node
var _counter: Counter
var _fold: PapierFold


## Ce qu'on relève d'une âme qui s'en va, image par image (`_sample`).
class Track:
	var gh: SpiritView
	var ex: SoulExit
	var done := false            # le fantôme a disparu
	var begun := false
	var start := Vector2.ZERO    # le départ de son trajet (ses pieds)…
	var first := Vector2.ZERO    # … et ses pieds à la première image de la sortie
	var s0 := 0.0
	var ajar0 := -1.0            # la porte quand elle part
	var ahead := -1.0            # la porte commence à s'ouvrir : tant de secondes avant son arrivée au seuil
	var ajar_in := -1.0          # la porte quand elle arrive au seuil…
	var min_ajar_in := 1.0       # … et la moins ouverte pendant qu'elle le passe
	var body_in := Rect2()       # sa silhouette au seuil
	var s_in := 0.0
	var back := 0                # images où elle revient vers la gauche
	var blink := false           # effacée, même un peu, avant le seuil
	var top := INF               # le plus haut de sa silhouette (y de l'écran)
	var x_max := -INF            # le plus à droite de sa silhouette
	var bench_hit := false       # sa silhouette a touché le fantôme du banc ou son « ? »
	var bench_gap := INF         # la plus petite marge au-dessus de lui, quand elle passe au-dessus (px)
	var clip_bad := 0            # images où le rognage ne suit pas le registre
	var clip_seen := {}          # rognages vus (SoulExit.SEP_X : registre ouvert ; 1e6 : coin découvert)
	var masked := false          # le masque posé sur elle et repris par tous ses nœuds, gardant l'ouverture
	var outside_end := 1.0
	var light_end := 0.0
	var alpha_end := 1.0
	var prev_x := -INF
	var prev_corner := false


func _process(delta: float) -> void:
	_worst_dt = maxf(_worst_dt, delta)


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _until(cond: Callable, max_s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > int(max_s * 1000.0):
			return false
		await get_tree().process_frame
	return true


# ---------------------------------------------------------------- la scène

## Une partie en cours (le Guichet d'Accueil acheté : le registre peut se replier) ; `equip` : l'équipement du guichet,
## `tubes` : l'étage des tubes (le rythme). Une âme au guichet, la porte des âmes refermée ; le registre replié si
## `folded`. Vrai si tout est prêt.
func _open_main(folded: bool, equip: Dictionary = {}, tubes: int = 0) -> bool:
	Game.from_dict({"levels": [10, 5, 0, tubes, 0, 0, 0, 0], "souls_served": 30,
		"ee_lifetime": BigNum.from_float(50.0).to_save(), "events_fired": ["start", "floor_0"]})
	Game.equipment = equip.duplicate()
	Game.invalidate()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_counter = _main._counter
	_fold = null
	for c: Node in _main.get_children():
		if c is PapierFold:
			_fold = c
	var ok := await _until(func() -> bool: return _counter.state == Counter.State.WAITING, 20.0)
	await _wait(1.6)   # la porte des âmes, ouverte pour la première âme, s'est refermée
	if folded and _fold != null:
		_fold._set_target(1.0)
		ok = ok and await _until(_fold.is_folded, 3.0)
	return ok and _fold != null and ExitDoor.current != null and Background.corner_shown == folded


func _close_main() -> void:
	if _main != null and is_instance_valid(_main):
		_main.queue_free()
	await _wait(0.2)
	_main = null


## Sert l'âme au guichet (le bon objet), sans casse ; `arm` : la pince la sert (le fantôme du banc reste assis).
func _serve(arm: bool = false) -> void:
	_counter._give_clue(1)
	for i in _counter._belt_n:
		var v: ItemView = _counter.belt_items[i]
		if v.item_id == _counter.target_item:
			_counter.is_broken = false
			if arm:
				_counter._arm_grab(v)
			else:
				_counter._on_item_pressed(v)
			return


## Le fantôme de l'âme servie, dès qu'elle s'en va (un autre que `prev`) ; null s'il ne vient pas.
func _next_ghost(prev: SpiritView, limit: float = 6.0) -> SpiritView:
	var ok := await _until(func() -> bool:
		var g: Variant = _counter._ghost
		return g != null and is_instance_valid(g) and g != prev, limit)
	return _counter._ghost if ok else null


## La silhouette d'une âme à l'écran (son dessin, sans halo), à sa place, à sa taille.
func _body(gh: SpiritView) -> Rect2:
	var info: Dictionary = SpiritRoster.SOULS[gh.character_id]
	var anchor: Vector2 = info["anchor"]
	var body: Rect2 = info["body"]
	var lift := maxf(0.0, float(info["lift"]) - SpiritView.BASE_LIFT)
	return gh.get_global_transform() * Rect2(SpiritView.FEET - Vector2(0.0, lift) - anchor + body.position, body.size)


## Le fantôme du banc à l'écran : sa silhouette (avec sa respiration) et son « ? » (qui respire aussi).
func _bench_box(bench: StoryBench) -> Rect2:
	var gh := bench.ghost
	var k := gh.get_global_transform().get_scale().y
	var r := _body(gh).grow(SpiritView.BOB_AMP * k)
	if gh.story_mark:   # le « ? » : un rond de 17 px (à l'échelle de l'âme), qui respire jusqu'à 7 % de plus
		var xf := gh._mark.get_global_transform()
		var rad := 17.0 * 1.07 * xf.get_scale().y + 1.0
		r = r.merge(Rect2(xf.origin - Vector2(rad, rad), Vector2(rad, rad) * 2.0).grow(SpiritView.BOB_AMP * k))
	return r


## Le masque de la sortie est posé sur le fantôme, repris par tous ses nœuds, et garde l'ouverture de la porte.
func _masked(gh: SpiritView, ex: SoulExit) -> bool:
	if gh.material != ex._mat or ex._mat == null:
		return false
	for c: Node in gh.find_children("*", "CanvasItem", true, false):
		if not (c as CanvasItem).use_parent_material:
			return false
	var k: Vector4 = ex._mat.get_shader_parameter("keep")
	var op := ExitDoorData.KEEP
	return k.is_equal_approx(Vector4(op.position.x, op.position.y, op.end.x, op.end.y))


## L'âme qui s'en va : devant le décor de la pièce et du coin (la porte, ses décos, la trappe), sous le registre.
func _layers_ok(gh: SpiritView, door: ExitDoor) -> bool:
	var corner := door.get_parent() as RoomCorner
	return corner != null and _fold.is_greater_than(_counter) and gh.is_greater_than(door) \
		and gh.is_greater_than(corner._tunnel) and _fold.is_greater_than(gh) and gh.z_index == 0 and door.z_index == 0 \
		and not gh.top_level


# ---------------------------------------------------------------- le suivi d'une sortie

## Une image de la sortie `tr` ; `bench_box` : le fantôme du banc à l'écran (Rect2() : personne).
func _sample(tr: Track, bench_box: Rect2) -> void:
	if tr.done:
		return
	if not is_instance_valid(tr.gh) or tr.gh.is_queued_for_deletion():
		tr.done = true
		return
	if tr.ex == null:
		tr.ex = tr.gh.get_node_or_null("Sortie") as SoulExit
	if tr.ex == null or not tr.ex._begun:
		return
	var gh := tr.gh
	var ex := tr.ex
	var door := ExitDoor.current
	var feet := gh.position + SpiritView.FEET
	var body := _body(gh)
	if not tr.begun:
		tr.begun = true
		tr.start = ex._p0
		tr.first = feet
		tr.s0 = gh.scale.x
		tr.ajar0 = door.ajar
		tr.masked = _masked(gh, ex)
		tr.prev_x = feet.x
		tr.prev_corner = Background.corner_shown
	tr.top = minf(tr.top, body.position.y)
	tr.x_max = maxf(tr.x_max, body.end.x)
	# le rognage suit le registre (à une image près : il le lit à son pas)
	var clip := float(ex._mat.get_shader_parameter("clip_x"))
	tr.clip_seen[clip] = true
	var want := 1.0e6 if Background.corner_shown else SoulExit.SEP_X
	var was := 1.0e6 if tr.prev_corner else SoulExit.SEP_X
	if not is_equal_approx(clip, want) and not is_equal_approx(clip, was):
		tr.clip_bad += 1
	tr.prev_corner = Background.corner_shown
	if ex.elapsed < ex._t_go:
		if gh.modulate.a < 0.999 or not gh.visible:
			tr.blink = true
		if feet.x < tr.prev_x - 0.01:
			tr.back += 1
		tr.prev_x = feet.x
		if door.ajar > 0.0 and tr.ahead < 0.0:
			tr.ahead = ex._t_go - ex.elapsed
		if bench_box.size.x > 0.0:
			var low := Rect2(body.position, body.size + Vector2(0.0, SpiritView.BOB_AMP * gh.scale.y))
			if low.intersects(bench_box):
				tr.bench_hit = true
			if low.end.x > bench_box.position.x and low.position.x < bench_box.end.x:
				tr.bench_gap = minf(tr.bench_gap, bench_box.position.y - low.end.y)
	else:
		if tr.ajar_in < 0.0:
			tr.ajar_in = door.ajar
			tr.body_in = body
			tr.s_in = gh.scale.x
		tr.min_ajar_in = minf(tr.min_ajar_in, door.ajar)
		tr.outside_end = float(ex._mat.get_shader_parameter("outside"))
		tr.light_end = float(ex._mat.get_shader_parameter("light"))
		tr.alpha_end = gh.modulate.a


## Suit les sorties `tracks` jusqu'à ce que leurs fantômes aient tous disparu (au plus `limit` s) ; `each` est appelé à
## chaque image.
func _follow(tracks: Array, bench_box: Rect2 = Rect2(), each: Callable = Callable(), limit: float = 8.0) -> void:
	var t := 0.0
	while t < limit:
		var all_done := true
		for tr: Track in tracks:
			_sample(tr, bench_box)
			all_done = all_done and tr.done
		if each.is_valid():
			each.call()
		if all_done:
			return
		await get_tree().process_frame
		t += get_process_delta_time()


func _track(gh: SpiritView) -> Track:
	var tr := Track.new()
	tr.gh = gh
	return tr


## Les vérifications d'une sortie suivie de bout en bout, seule ; `shown` : le coin découvert (registre replié).
func _report(tag: String, tr: Track, shown: bool) -> void:
	var rest := Counter.SPIRIT_REST + SpiritView.FEET
	var op := ExitDoorData.OPENING
	_check(tag + " : elle part de sa place au guichet, sans à-coup", tr.begun and tr.start.distance_to(rest) < 0.5
		and tr.first.distance_to(rest) < 4.0, "départ %s, première image %s, sa place %s" % [tr.start, tr.first, rest])
	_check(tag + " : vers la droite, sans revenir en arrière, jusqu'à la porte", tr.back == 0
		and op.has_point(tr.body_in.get_center()), "%d pas en arrière, au seuil %s" % [tr.back, tr.body_in])
	_check(tag + " : en rapetissant (elle s'éloigne vers le mur du fond)", tr.s_in > 0.0 and tr.s_in < 0.75 * tr.s0,
		"taille %.2f → %.2f" % [tr.s0, tr.s_in])
	_check(tag + " : au seuil, sa silhouette tient dans l'ouverture", op.grow(1.0).encloses(tr.body_in), str(tr.body_in))
	_check(tag + " : toujours à l'écran, jamais effacée avant le seuil (pas de clignotement)", tr.top >= 0.0 and not tr.blink,
		"haut à y %.0f" % tr.top)
	_check(tag + " : la porte, fermée quand elle part, s'ouvre en la voyant venir : grande ouverte avant son arrivée",
		tr.ajar0 == 0.0 and tr.ahead >= ExitDoor.OPEN_TIME + 0.1 and tr.ahead <= 1.0,
		"fermée à %.2f, s'ouvre %.2f s avant" % [tr.ajar0, tr.ahead])
	_check(tag + " : grande ouverte pendant qu'elle passe le seuil", tr.ajar_in >= 0.99 and tr.min_ajar_in >= 0.99,
		"%.2f" % tr.min_ajar_in)
	_check(tag + " : le chambranle passe devant elle (le masque ne garde que l'ouverture)", tr.masked and tr.outside_end < 0.01,
		"masque %s, dehors %.2f" % [tr.masked, tr.outside_end])
	_check(tag + " : elle s'efface dans la lumière, en blanchissant", tr.done and tr.light_end > 0.5 and tr.alpha_end < 0.05,
		"lumière %.2f, opacité %.2f" % [tr.light_end, tr.alpha_end])
	if shown:
		_check(tag + " : rien ne la rogne (le coin est découvert)", tr.clip_bad == 0 and tr.clip_seen.keys() == [1.0e6],
			str(tr.clip_seen.keys()))
	else:
		_check(tag + " : rognée au trait de séparation, elle glisse sous la colonne", tr.clip_bad == 0
			and tr.clip_seen.keys() == [SoulExit.SEP_X] and tr.x_max > SoulExit.SEP_X + 100.0,
			"%s, jusqu'à x %.0f" % [tr.clip_seen.keys(), tr.x_max])


## Après la dernière âme : la porte se referme (tenue HOLD, puis CLOSE_TIME), puis plus rien n'est redessiné.
func _door_closes(tag: String, door: ExitDoor) -> void:
	_worst_dt = 0.0
	var t := 0.0
	while door.ajar > 0.0 and t < 3.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var want := SoulExit.HOLD + ExitDoor.CLOSE_TIME
	_check(tag + " : la porte se referme derrière elle (%.2f s)" % want, door.ajar == 0.0 and t <= want + 0.1 + 2.0 * _worst_dt
		and not door._light.visible and not door._halo.visible and not door.is_held(),
		"%.2f s (image la plus longue %.3f s)" % [t, _worst_dt])
	var draws := [0]
	var count := func() -> void: draws[0] += 1
	door._leaf.draw.connect(count)
	await _wait(0.5)
	door._leaf.draw.disconnect(count)
	_check(tag + " : fermée, plus rien n'est redessiné", draws[0] == 0, "%d dessins" % draws[0])


# ---------------------------------------------------------------- les cas

## 1) La porte, au repos.
func _door_at_rest() -> void:
	var tag := "la porte"
	ExitDoor._tex_cache.clear()
	Game.from_dict({"levels": [10, 5, 0, 0, 0, 0, 0, 0], "souls_served": 30,
		"ee_lifetime": BigNum.from_float(50.0).to_save(), "events_fired": ["start", "floor_0"]})
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	var door := ExitDoor.current
	var bad: Array[String] = []
	for n: String in ExitDoorData.PIECES:
		var tex: Texture2D = ExitDoor._tex_cache.get(n)
		var r: Rect2 = ExitDoorData.PIECES[n]["rect"]
		if tex == null or tex.get_size().distance_to(r.size * 2.0) > 2.0:
			bad.append(n)
	_check(tag + " : ses %d images sont chargées à la création de la scène (au double du jeu)" % ExitDoorData.PIECES.size(),
		bad.is_empty(), str(bad))
	_check(tag + " : une seule, dans la scène", door != null and _main.find_children("*", "ExitDoor", true, false).size() == 1)
	var corner := door.get_parent() as RoomCorner
	_check(tag + " : dans le coin (RoomCorner), juste après son fond : sous ses décos et ses stagiaires", corner != null
		and door.get_index() == corner._fond.get_index() + 1)
	_check(tag + " : dans le mur nu que le décor du coin lui garde (x 985..1135, y 135..440)",
		WALL.encloses(ExitDoorData.FRAME) and WALL.encloses(ExitDoorData.PIECES["cadre"]["rect"]), str(ExitDoorData.FRAME))
	_check(tag + " : de la taille de la porte des âmes, au même seuil",
		ExitDoorData.FRAME.size.distance_to(DoorData.FRAME.size) < 0.1 and absf(ExitDoorData.FRAME.end.y - DoorData.FRAME.end.y) < 0.1,
		"%s / %s" % [ExitDoorData.FRAME, DoorData.FRAME])
	_counter = _main._counter
	for c: Node in _main.get_children():
		if c is PapierFold:
			_fold = c
	await _until(func() -> bool: return _counter.state == Counter.State.WAITING, 20.0)
	await _wait(1.6)
	_check(tag + " : registre ouvert, elle est cachée avec le coin", not Background.corner_shown and not door.is_visible_in_tree())
	_fold._set_target(1.0)
	await _until(_fold.is_folded, 3.0)
	_check(tag + " : registre replié, elle se voit", Background.corner_shown and door.is_visible_in_tree())
	await _wait(0.2)
	_check(tag + " : fermée au repos (le battant posé, ni lumière ni halo)", door.ajar == 0.0 and not door._light.visible
		and not door._halo.visible and not door.is_held())
	var draws := [0]
	var count := func() -> void: draws[0] += 1
	door._leaf.draw.connect(count)
	await _wait(0.5)
	door._leaf.draw.disconnect(count)
	_check(tag + " : fermée, rien n'est redessiné", draws[0] == 0, "%d dessins" % draws[0])
	var tint := Background.room_tint
	_check(tag + " : de jour, teintée comme la pièce ; sa lumière ne prend que 40 % de la teinte",
		door._frame.modulate.is_equal_approx(tint) and door._leaf.modulate.is_equal_approx(tint)
		and door._light.modulate.is_equal_approx(tint.lerp(Color.WHITE, ExitDoor.LIGHT_KEEP)), str(tint))
	await _close_main()


## 2) Registre replié, de jour, à la main.
func _exit_folded() -> void:
	var tag := "registre replié"
	_check(tag + " : une âme au guichet, le coin découvert", await _open_main(true))
	var door := ExitDoor.current
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	_worst_dt = 0.0
	_serve()
	var leave_tw: Tween = _counter._tween
	var gh := await _next_ghost(null)
	_check(tag + " : servie, sa copie s'en va par la porte de sortie (SoulExit)", gh != null and gh.get_node_or_null("Sortie") is SoulExit)
	if gh == null:
		await _close_main()
		return
	_check(tag + " : devant le décor de la pièce et du coin, sous le registre", _layers_ok(gh, door))
	var tr := _track(gh)
	var took := [-1.0]
	var left := [false]
	var each := func() -> void:
		if _counter.state != Counter.State.WAITING:
			left[0] = true
		elif left[0] and took[0] < 0.0:
			took[0] = leave_tw.get_total_elapsed_time() + _counter._tween.get_total_elapsed_time()
	await _follow([tr], Rect2(), each)
	_report(tag, tr, true)
	_check(tag + " : le rythme ne change pas, la suivante est jouable 1,2 × délai après le service", took[0] >= 1.2 * d - 0.001
		and took[0] < 1.2 * d + 0.05 + 2.0 * _worst_dt, "%.3f s pour %.2f s (image la plus longue %.3f s)" % [took[0], 1.2 * d, _worst_dt])
	await _door_closes(tag, door)
	await _close_main()


## 3) Registre ouvert : le même chemin, sous la colonne.
func _exit_open() -> void:
	var tag := "registre ouvert"
	_check(tag + " : une âme au guichet, le coin caché", await _open_main(false))
	var door := ExitDoor.current
	_serve()
	var gh := await _next_ghost(null)
	if gh == null:
		_check(tag + " : servie, sa copie s'en va", false)
		await _close_main()
		return
	_check(tag + " : devant le décor, sous le registre", _layers_ok(gh, door))
	var tr := _track(gh)
	await _follow([tr])
	_report(tag, tr, false)
	_check(tag + " : la porte, cachée, s'est ouverte pour elle quand même", not door.is_visible_in_tree() and tr.ajar_in >= 0.99)
	await _door_closes(tag, door)
	await _close_main()


## 4) Deux âmes à la suite, au rythme maximal (à la main) : la porte reste ouverte de l'une à l'autre.
func _two_in_a_row() -> void:
	var tag := "deux âmes à la suite (rythme maximal)"
	_check(tag + " : une âme au guichet", await _open_main(true, {"cafetiere": 4}, 1))
	var door := ExitDoor.current
	_serve()
	var g1 := await _next_ghost(null)
	var playable := await _until(func() -> bool: return _counter.state == Counter.State.WAITING, 3.0)
	_serve()
	var g2 := await _next_ghost(g1)
	_check(tag + " : la seconde est servie pendant que la première s'en va", playable and g1 != null and g2 != null
		and is_instance_valid(g1))
	if g1 == null or g2 == null:
		await _close_main()
		return
	var t1 := _track(g1)
	var t2 := _track(g2)
	var door_min := [1.0]
	var each := func() -> void:
		if t1.ajar_in >= 0.0 and not t2.done:   # de l'arrivée de la première au départ de la seconde
			door_min[0] = minf(door_min[0], door.ajar)
	await _follow([t1, t2], Rect2(), each)
	var op := ExitDoorData.OPENING.grow(1.0)
	_check(tag + " : l'une puis l'autre passent la porte et s'effacent dans la lumière", t1.done and t2.done
		and op.encloses(t1.body_in) and op.encloses(t2.body_in) and t1.light_end > 0.5 and t2.light_end > 0.5)
	_check(tag + " : la porte reste grande ouverte de l'arrivée de la première au départ de la seconde", door_min[0] >= 0.99,
		"%.2f" % door_min[0])
	await _door_closes(tag, door)
	await _close_main()


## 5) Le registre se replie pendant qu'elle s'en va (elle était rognée), ou revient (elle ne l'était pas).
func _fold_during(fold: bool) -> void:
	var tag := "registre replié en pleine sortie" if fold else "registre rouvert en pleine sortie"
	_check(tag + " : une âme au guichet", await _open_main(not fold))
	var door := ExitDoor.current
	_serve()
	var gh := await _next_ghost(null)
	if gh == null:
		_check(tag + " : servie, sa copie s'en va", false)
		await _close_main()
		return
	var tr := _track(gh)
	var moved := [false]
	var each := func() -> void:
		if not moved[0] and tr.ex != null and tr.ex._begun and tr.ex.elapsed >= (0.3 if fold else 0.5) * tr.ex._t_go:
			moved[0] = true
			_fold._set_target(1.0 if fold else 0.0)
	await _follow([tr], Rect2(), each)
	_check(tag + " : elle va quand même jusqu'à la porte, grande ouverte, et s'efface dans la lumière", moved[0] and tr.done
		and ExitDoorData.OPENING.grow(1.0).encloses(tr.body_in) and tr.ajar_in >= 0.99 and tr.light_end > 0.5)
	_check(tag + " : rognée tant que le registre la couvre, plus du tout le coin découvert, jamais effacée en route",
		tr.clip_bad == 0 and tr.clip_seen.has(SoulExit.SEP_X) and tr.clip_seen.has(1.0e6) and not tr.blink,
		"%s, %d images de travers" % [tr.clip_seen.keys(), tr.clip_bad])
	if fold:
		_check(tag + " : le registre replié, la porte se voit", _fold.is_folded() and door.is_visible_in_tree())
	else:
		_check(tag + " : le registre ouvert, la porte est cachée avec le coin", _fold.is_open() and not door.is_visible_in_tree())
	await _door_closes(tag, door)
	await _close_main()


## 6) Un fantôme de dossier attend sur le banc ; la pince sert l'âme (servie à la main, il serait appelé au guichet).
func _bench() -> void:
	var tag := "un fantôme de dossier sur le banc"
	_check(tag + " : une âme au guichet, la pince", await _open_main(true, {"bras": 2}))
	var bench := _counter.bench
	var tmp := SpiritView.new()
	_counter.add_child(tmp)
	var dossier := 103
	var emo := int(DossiersData.by_id(dossier).get("emotion", 0))
	tmp.setup_soul(emo, dossier, 5)
	tmp.position = Counter.SPIRIT_REST
	tmp.pivot_offset = SpiritView.FEET
	bench.seat(tmp, dossier, emo)
	tmp.queue_free()
	await _wait(StoryBench.SEAT_T + 0.4)
	var seated := bench.dossier == dossier and bench.ghost != null and bench.ghost.visible
	_check(tag + " : il est assis, son « ? » au-dessus de la tête", seated and bench.ghost.story_mark)
	if not seated:
		await _close_main()
		return
	var box := _bench_box(bench)
	_serve(true)
	var gh := await _next_ghost(null, 8.0)
	if gh == null:
		_check(tag + " : servie par la pince, sa copie s'en va", false)
		await _close_main()
		return
	var tr := _track(gh)
	await _follow([tr], box)
	_check(tag + " : servie par la pince, elle s'en va par la porte de sortie", tr.begun and tr.done
		and ExitDoorData.OPENING.grow(1.0).encloses(tr.body_in) and tr.ajar_in >= 0.99 and tr.light_end > 0.5)
	_check(tag + " : elle passe au-dessus de lui et de son « ? », sans les toucher", not tr.bench_hit and tr.bench_gap > 0.0
		and tr.bench_gap < INF, "marge %.0f px (lui : %s)" % [tr.bench_gap, box])
	_check(tag + " : toujours à l'écran", tr.top >= 0.0, "haut à y %.0f" % tr.top)
	_check(tag + " : il est toujours assis", bench.dossier == dossier and bench.ghost != null and bench.ghost.visible)
	await _close_main()


## 7) La nuit : la porte prend la teinte de la pièce, sa lumière brille ; puis le jour revient.
func _night() -> void:
	var tag := "la nuit"
	Background.forced_phase = 0.75
	_check(tag + " : une âme au guichet, registre replié", await _open_main(true))
	await _wait(0.3)
	var door := ExitDoor.current
	var tint := Background.room_tint
	var lit := tint.lerp(Color.WHITE, ExitDoor.LIGHT_KEEP)
	_check(tag + " : la porte prend la teinte de la pièce", tint.get_luminance() < 0.9 and door._frame.modulate.is_equal_approx(tint)
		and door._leaf.modulate.is_equal_approx(tint), str(tint))
	_check(tag + " : sa lumière la prend à peine : elle brille", door._light.modulate.is_equal_approx(lit)
		and lit.get_luminance() > tint.get_luminance() + 0.05, "%s / %s" % [lit, tint])
	_serve()
	var gh := await _next_ghost(null)
	if gh == null:
		_check(tag + " : servie, sa copie s'en va", false)
	else:
		var tr := _track(gh)
		await _follow([tr])
		_check(tag + " : elle s'en va par la porte, grande ouverte, et s'efface dans la lumière", tr.done and tr.ajar_in >= 0.99
			and ExitDoorData.OPENING.grow(1.0).encloses(tr.body_in) and tr.light_end > 0.5)
		await _door_closes(tag, door)
	Background.forced_phase = 0.25
	await _wait(0.3)
	_check("le jour revient : la porte suit la teinte de la pièce", Background.room_tint.get_luminance() > tint.get_luminance()
		and door._frame.modulate.is_equal_approx(Background.room_tint), str(Background.room_tint))
	Background.forced_phase = -1.0
	await _close_main()


## 8) Mouvements réduits : elle s'efface à sa place, la porte ne bouge pas ; puis allumés en pleine sortie.
func _calm() -> void:
	var tag := "mouvements réduits"
	Access.reduced_motion = true
	_check(tag + " : une âme au guichet, registre replié", await _open_main(true))
	var door := ExitDoor.current
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	_worst_dt = 0.0
	_serve()
	var leave_tw: Tween = _counter._tween
	var gh := await _next_ghost(null)
	if gh == null:
		_check(tag + " : servie, sa copie s'en va", false)
	else:
		var went := leave_tw.get_total_elapsed_time()
		var pos0 := gh.position
		var s0 := gh.scale
		var has_exit := gh.get_node_or_null("Sortie") != null
		var moved := false
		var door_moved := false
		var t := 0.0
		while is_instance_valid(gh) and not gh.is_queued_for_deletion() and t < 2.0:
			moved = moved or gh.position.distance_to(pos0) > 0.01 or not gh.scale.is_equal_approx(s0)
			door_moved = door_moved or door.ajar != 0.0 or door.is_held()
			await get_tree().process_frame
			t += get_process_delta_time()
		_check(tag + " : elle s'efface à sa place, sans bouger (pas de sortie par la porte)", not has_exit and not moved
			and t <= SoulExit.FADE + 0.1 + 2.0 * _worst_dt, "%.2f s" % t)
		_check(tag + " : à l'heure, 0,3 × délai après le service, comme avant", went < 0.3 * d + 0.05 + _worst_dt, "%.3f s" % went)
		for i in 30:
			door_moved = door_moved or door.ajar != 0.0 or door.is_held()
			await get_tree().process_frame
		_check(tag + " : la porte ne bouge pas", not door_moved)
	# allumés en pleine sortie, la porte s'ouvrant : elle se ferme d'un coup, l'âme finit de s'en aller
	Access.reduced_motion = false
	await _until(func() -> bool: return _counter.state == Counter.State.WAITING, 5.0)
	_serve()
	var g2 := await _next_ghost(null)
	if g2 == null:
		_check(tag + " allumés en pleine sortie : servie, sa copie s'en va", false)
	else:
		var tr := _track(g2)
		var switched := [false]
		var each := func() -> void:
			if not switched[0] and tr.begun and door.ajar > 0.5:
				switched[0] = true
				Access.reduced_motion = true
		await _follow([tr], Rect2(), each)
		await get_tree().process_frame
		_check(tag + " allumés en pleine sortie : la porte se ferme d'un coup, l'âme finit de s'en aller", switched[0]
			and tr.done and door.ajar == 0.0 and not door._light.visible and not door.is_held())
	Access.reduced_motion = false
	await _close_main()


## 9) Les autres styles d'entrée gardent le départ d'avant (elle s'élève à droite en s'effaçant).
func _other_style() -> void:
	var tag := "entrée par la fenêtre"
	Counter.entry_style = Counter.Entry.WINDOW
	_check(tag + " : une âme au guichet", await _open_main(true))
	var door := ExitDoor.current
	_serve()
	var gh := await _next_ghost(null)
	if gh == null:
		_check(tag + " : servie, sa copie s'en va", false)
	else:
		var p0 := gh.position
		var has_exit := gh.get_node_or_null("Sortie") != null
		var door_moved := false
		var top := p0.y
		var right := p0.x
		var t := 0.0
		while is_instance_valid(gh) and not gh.is_queued_for_deletion() and t < 3.0:
			top = minf(top, gh.position.y)
			right = maxf(right, gh.position.x)
			door_moved = door_moved or door.ajar != 0.0
			await get_tree().process_frame
			t += get_process_delta_time()
		_check(tag + " : l'âme servie garde son départ (elle s'élève à droite en s'effaçant), la porte de sortie ne bouge pas",
			not has_exit and not door_moved and top < p0.y - 50.0 and right > p0.x + 50.0 and t < 3.0,
			"%.0f px plus haut, %.0f px à droite, %.2f s" % [p0.y - top, right - p0.x, t])
	Counter.entry_style = Counter.Entry.DOOR
	await _close_main()


## 10) La bande-annonce : l'âme servie s'en va par la porte de sortie (le registre y reste ouvert), elle finit comme avant.
func _trailer() -> void:
	var tag := "bande-annonce"
	SaveSlots.prefix = "test_sortie"
	Trailer.cartons = true
	Trailer.route(2, true)
	var trailer: Trailer = load(Trailer.SCENE).instantiate()
	trailer.go_to_game = false
	var done: Array = []
	var tr: Track = null
	trailer.finished.connect(func(skipped: bool) -> void: done.append(skipped))
	add_child(trailer)
	var start := Time.get_ticks_msec()
	while done.is_empty() and Time.get_ticks_msec() - start < 20000:
		if tr == null and trailer._counter != null:
			var g: Variant = trailer._counter._ghost
			if g != null and is_instance_valid(g):
				tr = _track(g)
		if tr != null:
			_sample(tr, Rect2())
		await get_tree().process_frame
	var dur := (Time.get_ticks_msec() - start) / 1000.0
	_check(tag + " : l'âme servie s'en va par la porte de sortie (registre ouvert : elle glisse sous la colonne)", tr != null
		and tr.begun and tr.back == 0 and not tr.blink and tr.clip_seen.keys() == [SoulExit.SEP_X] and tr.ajar_in >= 0.99
		and tr.light_end > 0.5, "" if tr == null else "%s, porte %.2f" % [tr.clip_seen.keys(), tr.ajar_in])
	_check(tag + " : elle est partie avant la fin de la bande-annonce", tr != null and tr.done)   # (relevé à l'image d'avant la fin)
	_check(tag + " : la bande-annonce se termine seule, en 10 à 15 s", done.size() == 1 and done[0] == false
		and dur >= 9.5 and dur <= 15.5, "%.1f s" % dur)
	await _wait(0.3)
	_check(tag + " : rien ne reste (la porte est partie avec la scène de démonstration)", ExitDoor.current == null)
	SaveManager.autosave_enabled = false
	for n in range(1, 4):
		SaveSlots.delete(n)
	SaveSlots.prefix = "save"
	SaveManager.save_path = "user://test_save.json"


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	PapierFold.settings_path = SETTINGS
	PapierFold.reload_settings()
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Narrator.set_process(false)   # (aucune note de service ne vient rouvrir le registre)
	Access.reduced_motion = false
	Background.forced_phase = 0.25
	_check("les âmes entrent par la porte (par défaut), et se dépêchent de partir", Counter.entry_style == Counter.Entry.DOOR
		and Counter.parting == Counter.Parting.HURRY)

	await _door_at_rest()
	await _exit_folded()
	await _exit_open()
	await _two_in_a_row()
	await _fold_during(true)
	await _fold_during(false)
	await _bench()
	await _night()
	Background.forced_phase = 0.25
	await _calm()
	await _other_style()
	Background.forced_phase = -1.0
	await _trailer()

	Narrator.set_process(true)
	PapierFold.settings_path = "user://settings.cfg"
	PapierFold.reload_settings()
	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
