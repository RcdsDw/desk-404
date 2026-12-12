extends Node
## Le registre qui se replie (PapierFold) et sa languette (PapierLanguette), 12 déc. 2026 (A-FAIRE §1).
## Dans la vraie scène principale, avec de vrais événements (souris et clavier passés par Input) :
##  - montage : la colonne entière sous un seul nœud, ouverte exactement à sa place ;
##  - joueur neuf : rien ne se replie avant le premier achat du Guichet d'Accueil ;
##  - un geste de jeu dans la pièce le replie, FOLD_DELAY plus tard ; il glisse (le nœud se déplace, le fond de la
##    colonne n'est pas redessiné) ; la languette reste dans la bande x 1232..1280 ;
##  - Background.corner_shown : vrai dès le début du repli, faux une fois tout rouvert, remis à faux si la scène part ;
##  - il revient : souris au bord droit, souris sur la languette, clic sur elle, focus du clavier, raccourci 1, écran
##    plein ; pas de retour pour un passage éclair au bord ;
##  - jamais pendant un achat (bouton tenu), une infobulle, la souris sur le registre, le clavier dans le registre, la
##    pause ; un repli empêché attend un peu, puis se fait ;
##  - réglage « Registre toujours ouvert » : enregistré, relu, les autres sections du fichier gardées ; le bouton des
##    Réglages ;
##  - mouvements réduits : aucune position intermédiaire, un fondu ;
##  - alertes sur la languette (la pastille seule : plus de tampon « À RÉPARER » depuis le 12 déc. 2026, un objet à
##    réparer allume la pastille), teinte de nuit ;
##  - sons « registre_replie » / « registre_ouvre », jamais empilés ;
##  - bande-annonce : la main fantôme achète le sous-sol dans le registre, qui reste ouvert tout du long.
## Lancer : godot --headless --path . res://dev/registre_repli_test.tscn

const ROOM := Vector2(600.0, 520.0)       # le devant du guichet : un clic ici est un geste de jeu
const ON_REG := Vector2(1000.0, 300.0)    # sur le registre ouvert (le texte d'une rangée)
const SETTINGS := "user://test_settings_registre.cfg"

var _bad: int = 0
var _main: Control
var _fold: PapierFold


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "ÉCHEC ") + what)
	if not ok:
		_bad += 1


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Attend que `cond` soit vrai, au plus `timeout` secondes.
func _until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > int(timeout * 1000.0):
			return false
		await get_tree().process_frame
	return true


## Un événement passé à la fenêtre du jeu, aux coordonnées du jeu (sans écran, la fenêtre n'a pas sa vraie taille :
## Input.parse_input_event les mettrait à l'échelle).
func _send(ev: InputEvent) -> void:
	get_viewport().push_input(ev, true)


func _mouse(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	_send(ev)


func _press(at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = at
	ev.global_position = at
	_send(ev)


func _click(at: Vector2) -> void:
	_mouse(at)
	_press(at, true)
	_press(at, false)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		_send(ev)


## Replie le registre par un vrai geste de jeu ; vrai s'il est replié.
func _fold_by_click() -> bool:
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	_click(ROOM)
	return await _until(_fold.is_folded, 2.0)


func _sfx(n: String) -> int:
	return int(Audio.sfx_count.get(n, 0))


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	PapierFold.settings_path = SETTINGS
	var was_motion := Access.reduced_motion
	Access.reduced_motion = false
	Background.forced_phase = 0.2
	_settings()
	await _game()
	await _trailer()
	Access.reduced_motion = was_motion
	Background.forced_phase = -1.0
	PapierFold.settings_path = "user://settings.cfg"
	PapierFold.reload_settings()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	SaveManager.delete_save()
	print("PROBLÈMES: %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


# ---------------------------------------------------------------- le réglage, seul

func _settings() -> void:
	print("--- réglage « Registre toujours ouvert »")
	PapierFold.reload_settings()
	_check(not PapierFold.always_open, "par défaut (aucun fichier) : le repli est actif")
	var cf := ConfigFile.new()
	cf.set_value("volumes", "master", 0.5)
	cf.save(SETTINGS)
	PapierFold.set_always_open(true)
	PapierFold.always_open = false
	PapierFold.reload_settings()
	_check(PapierFold.always_open, "« toujours ouvert » enregistré, puis relu")
	var back := ConfigFile.new()
	back.load(SETTINGS)
	_check(is_equal_approx(float(back.get_value("volumes", "master", -1.0)), 0.5), "les autres réglages du fichier sont gardés")
	var ov := OptionsView.new()
	var ids: Array = []
	for it: Array in ov._kb_list():
		ids.append(it[0])
	_check(ids.has("registre"), "les Réglages ont le bouton, et le clavier l'atteint")
	ov._press("registre")
	PapierFold.reload_settings()
	_check(not PapierFold.always_open, "le bouton des Réglages le remet à « non », enregistré")
	var r := OptionsView.REGISTRE_BTN
	_check(r.end.y <= Ui.VIEW_RECT.size.y and not r.intersects(OptionsView.MOTION_BTN) and not r.intersects(OptionsView.CONTRAST_BTN)
			and OptionsView.CONTRAST_BTN.position.y >= 292.0 + 4.0 * 30.0 + 8.0,
			"le bouton tient dans l'écran des Réglages, sous le dossier de service (fin y %d)" % int(r.end.y))
	var label := "Registre toujours ouvert : non"
	var w := Ui.body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_check(w <= r.size.x - 20.0, "son libellé tient à 20 px (%d px)" % int(w))
	ov.free()


# ---------------------------------------------------------------- en jeu

func _state() -> Dictionary:
	# une partie commencée (pas d'introduction) mais aucun étage acheté : le joueur découvre encore le registre
	return {"souls_served": 1, "ee": "5.0|3", "ee_lifetime": "5.0|3", "events_fired": ["start"]}


func _game() -> void:
	Game.from_dict(_state())
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(3)
	SaveManager.set_process(false)
	Narrator.set_process(false)
	for c in _main.get_children():
		if c is PapierFold:
			_fold = c
	_check(_fold != null, "la scène principale a son registre qui se replie")
	if _fold == null:
		return
	await _mount()
	await _first_purchase()
	await _fold_gesture()
	await _returns()
	await _blockers()
	await _screens()
	await _always_open()
	await _reduced_motion()
	await _alerts()
	await _sounds()
	await _leave()


func _mount() -> void:
	print("--- montage")
	var col: Node = _main._tiroirs_back
	var nodes: Array = [col, _main._floor_scroll, _main._upgrade_scroll, _main._menu_button]
	nodes.append_array((_main._nav as Dictionary).values())
	nodes.append_array((_main._tab_buttons as Dictionary).values())
	nodes.append_array(_main._amount_buttons)
	var inside := true
	for n: Node in nodes:
		if not _fold.sheet.is_ancestor_of(n):
			inside = false
			print("      hors du registre : ", n.name)
	_check(inside, "la colonne entière (fond, onglets, Menu, lot, listes) est sous le nœud qui glisse")
	_check(_fold.is_open() and _fold.position == Vector2.ZERO and _fold.sheet.position == Vector2.ZERO,
			"ouvert : tout est à sa place d'avant")
	_check(not _fold.tab.visible and not Background.corner_shown, "ouvert : ni languette, ni coin montré")
	_mouse(ROOM)
	await _frames(2)
	_check(_fold._mouse_pos.distance_to(ROOM) < 1.0, "la souris de test est bien vue (%s)" % _fold._mouse_pos)


func _first_purchase() -> void:
	print("--- joueur neuf")
	_check(not PapierFold.armed(), "aucun étage acheté : le repli n'est pas armé")
	_click(ROOM)
	await _wait(PapierFold.FOLD_DELAY + PapierFold.OUT_T + 0.3)
	_check(_fold.is_open() and not Background.corner_shown, "un geste dans la pièce avant le premier achat : il reste ouvert")
	_check(Game.buy(0, 1), "premier achat du Guichet d'Accueil")
	_check(PapierFold.armed(), "après le premier achat, le repli est armé")


func _fold_gesture() -> void:
	print("--- le geste de jeu")
	var draws := [0]
	var col: CanvasItem = _main._tiroirs_back
	var count := func() -> void: draws[0] += 1
	col.draw.connect(count)
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	_click(ROOM)
	await _wait(PapierFold.FOLD_DELAY * 0.5)
	_check(_fold.is_open() and not Background.corner_shown, "pas tout de suite : le temps de voir si le geste ouvre un écran")
	var started := await _until(func() -> bool: return _fold.target >= 1.0, 1.0)
	_check(started, "FOLD_DELAY après le geste, il commence à se replier")
	_check(Background.corner_shown and _fold.progress() < 1.0, "corner_shown est vrai dès le début du repli (avancement %.2f)" % _fold.progress())
	var mid := false
	var t0 := Time.get_ticks_msec()
	while not _fold.is_folded() and Time.get_ticks_msec() - t0 < 2000:
		if _fold.position.x > 1.0 and _fold.position.x < PapierFold.DX - 1.0:
			mid = true
		await get_tree().process_frame
	_check(mid, "il glisse (des positions entre ouvert et replié)")
	_check(_fold.is_folded() and is_equal_approx(_fold.position.x, PapierFold.DX), "replié : le bord du registre au bord droit de l'écran")
	_check(_fold.sheet.position == Vector2.ZERO, "c'est le nœud qui glisse : la colonne n'est pas déplacée dedans")
	_check(draws[0] == 0, "le fond de la colonne n'est pas redessiné pendant le glissement (%d)" % draws[0])
	col.draw.disconnect(count)
	_check(_fold.tab.visible and is_equal_approx(_fold.tab.global_position.x, 1280.0 - PapierLanguette.W),
			"la languette est là, à x %d" % int(_fold.tab.global_position.x))
	var in_band := true
	for r: Rect2 in _fold.tab.hot_rects():
		var g := Rect2(r.position + _fold.tab.global_position, r.size)
		if g.position.x < 1232.0 or g.end.x > 1280.0:
			in_band = false
	_check(in_band, "la languette tient dans la bande x 1232..1280")
	_check(Background.corner_shown, "replié : le coin est montré")


func _returns() -> void:
	print("--- il revient")
	# un passage éclair au bord ne suffit pas
	_mouse(Vector2(1278.0, 600.0))
	await _frames(1)
	_mouse(ROOM)
	await _wait(0.3)
	_check(_fold.is_folded(), "la souris qui passe au bord sans s'y poser : il reste replié")
	# la souris posée au bord droit de l'écran
	_mouse(Vector2(1278.0, 600.0))
	var back := await _until(_fold.is_open, 1.5)
	_check(back, "la souris posée au bord droit : il revient")
	_check(not Background.corner_shown and not _fold.tab.visible, "tout rouvert : corner_shown faux, plus de languette")
	_mouse(ROOM)
	# la souris sur la languette
	_check(await _fold_by_click(), "replié de nouveau")
	var tab_c := _fold.tab.global_position + PapierLanguette.tab_rect().get_center()
	_mouse(tab_c)
	_check(await _until(_fold.is_open, 1.5), "la souris posée sur la languette : il revient")
	_mouse(ROOM)
	# un clic sur la languette : aussitôt
	_check(await _fold_by_click(), "replié de nouveau")
	_press(tab_c, true)
	_press(tab_c, false)
	await _frames(2)
	_check(_fold.target <= 0.0, "un clic sur la languette : il revient aussitôt")
	_mouse(ROOM)
	# le focus du clavier qui entre dans le registre
	_check(await _fold_by_click(), "replié de nouveau")
	(_main._nav["Guichet"] as Control).grab_focus()
	await _frames(2)
	_check(_fold.target <= 0.0, "le focus du clavier entre dans le registre : il revient")
	await _until(_fold.is_open, 1.0)
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	_key(KEY_SPACE)
	await _wait(PapierFold.FOLD_DELAY + 0.2)
	_check(_fold.is_open() and _fold.blocker() == "clavier dans le registre", "Espace avec le clavier dans le registre : il reste (« %s »)" % _fold.blocker())
	_check(await _fold_by_click(), "un clic dans la pièce le replie quand même")
	_check(get_viewport().gui_get_focus_owner() == null, "replié par la souris : le registre lâche le clavier")
	# raccourci 1 (onglet Immeuble)
	_key(KEY_1)
	await _frames(2)
	_check(_fold.target <= 0.0, "raccourci 1 : il revient")
	await _until(_fold.is_open, 1.0)


func _blockers() -> void:
	print("--- jamais pendant un achat ou une infobulle")
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	# la souris part sur le registre juste après le geste
	_click(ROOM)
	_mouse(ON_REG)
	await _wait(PapierFold.FOLD_DELAY + 0.25)
	_check(_fold.is_open(), "la souris sur le registre : il reste (« %s »)" % _fold.blocker())
	_mouse(ROOM)
	_check(await _until(_fold.is_folded, 1.5), "elle en repart avant PENDING_MAX : le repli attendu se fait")
	_mouse(Vector2(1278.0, 600.0))
	await _until(_fold.is_open, 1.5)
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	# un achat tenu : bouton pris sur le registre, glissé dans la pièce, et Espace
	_mouse(ON_REG)
	_press(ON_REG, true)
	_mouse(ROOM)
	_key(KEY_SPACE)
	await _wait(PapierFold.FOLD_DELAY + 0.25)
	_check(_fold.is_open() and _fold.blocker() == "achat tenu", "un bouton tenu, pris sur le registre : il reste (« %s »)" % _fold.blocker())
	_press(ROOM, false)
	await _until(func() -> bool: return _fold.target >= 1.0 or _fold._gesture_t < 0.0, 2.0)
	_mouse(Vector2(1278.0, 600.0))
	await _until(_fold.is_open, 1.5)
	_mouse(ROOM)
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	# une infobulle ouverte dans la pièce
	var hint := Control.new()
	hint.position = Vector2(60.0, 600.0)
	hint.size = Vector2(80.0, 60.0)
	hint.tooltip_text = "Un objet perdu."
	_main.add_child(hint)
	await _frames(1)
	_mouse(hint.position + Vector2(40.0, 30.0))
	_mouse(hint.position + Vector2(41.0, 30.0))
	var tip := await _until(_fold.tooltip_open, 3.0)
	_check(tip, "une infobulle s'ouvre (vue par le repli)")
	_key(KEY_SPACE)
	await _wait(PapierFold.FOLD_DELAY + 0.25)
	_check(_fold.is_open(), "une infobulle ouverte : il reste (« %s »)" % _fold.blocker())
	await _wait(PapierFold.PENDING_MAX)
	_check(_fold.is_open() and _fold._gesture_t < 0.0, "infobulle toujours ouverte après PENDING_MAX : le geste est oublié")
	hint.queue_free()
	_mouse(ROOM)
	await _wait(0.4)
	_check(_fold.is_open(), "l'infobulle partie : pas de repli tardif")
	# la pause : un clic sur le menu pause n'est pas un geste dans la pièce
	get_tree().paused = true
	_click(ROOM)
	await _wait(PapierFold.FOLD_DELAY + 0.25)
	_check(_fold.is_open() and _fold._gesture_t < 0.0, "en pause, un clic à gauche ne compte pas (« %s »)" % _fold.blocker())
	get_tree().paused = false
	await _wait(0.4)
	_check(_fold.is_open(), "la pause finie : toujours ouvert")


func _screens() -> void:
	print("--- écrans pleins")
	_check(await _fold_by_click(), "replié")
	_main._open("Réglages")
	var ov: Overlay = _main._overlays["Réglages"]
	_check(await _until(func() -> bool: return _fold.target <= 0.0, 0.5), "un écran plein s'ouvre (Réglages) : il revient, ses onglets du bas disent où l'on est")
	_click(Vector2(40.0, 700.0))   # un clic dans l'écran, sur sa marge (pas dans la pièce)
	await _wait(PapierFold.FOLD_DELAY + 0.25)
	_check(_fold.target <= 0.0 and _fold._gesture_t < 0.0, "un clic dans l'écran ouvert : ce n'est pas un geste de jeu")
	ov.close()
	await _until(func() -> bool: return not ov.visible, 2.0)
	await _wait(0.3)
	_check(_fold.is_open(), "l'écran refermé : il reste ouvert jusqu'au geste suivant")
	_check(await _fold_by_click(), "le geste suivant le replie")
	_mouse(Vector2(1278.0, 600.0))
	await _until(_fold.is_open, 1.5)
	_mouse(ROOM)


func _always_open() -> void:
	print("--- « toujours ouvert » en jeu")
	_check(await _fold_by_click(), "replié")
	PapierFold.set_always_open(true)
	_check(await _until(_fold.is_open, 1.0), "« toujours ouvert » : il revient")
	await _wait(PapierFold.MIN_OPEN)
	_click(ROOM)
	await _wait(PapierFold.FOLD_DELAY + PapierFold.OUT_T + 0.2)
	_check(_fold.is_open() and not Background.corner_shown, "« toujours ouvert » : un geste ne le replie plus")
	PapierFold.set_always_open(false)


func _reduced_motion() -> void:
	print("--- mouvements réduits")
	Access.reduced_motion = true
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	var between := false
	var faded := false
	_click(ROOM)
	var t0 := Time.get_ticks_msec()
	while not _fold.is_folded() and Time.get_ticks_msec() - t0 < 2000:
		var x := _fold.position.x
		if x > 0.5 and x < PapierFold.DX - 0.5:
			between = true
		if _fold.sheet.modulate.a < 0.99 and _fold.sheet.modulate.a > 0.01:
			faded = true
		await get_tree().process_frame
	_check(_fold.is_folded(), "mouvements réduits : il se replie")
	_check(not between, "aucun glissement : jamais de position intermédiaire")
	_check(faded, "un fondu court à la place")
	_check(is_equal_approx(_fold.sheet.modulate.a, 1.0), "replié, la colonne retrouve son opacité (hors de l'écran)")
	_mouse(Vector2(1278.0, 600.0))
	_check(await _until(_fold.is_open, 1.0), "mouvements réduits : il revient")
	_mouse(ROOM)
	Access.reduced_motion = false


func _alerts() -> void:
	print("--- alertes et nuit sur la languette")
	Game.levels[Game.F_WORKSHOP] = 1   # l'Atelier existe : son tampon « À RÉPARER » paraît sur son onglet
	Game.ee = BigNum.zero()
	Game.set_process(false)   # la production arrêtée : rien ne devient achetable pendant la mesure
	_main._registry_seen = Game.memos_seen.size()
	RegistryView.words_seen = Game.thanks_words.size()
	await _wait(0.5)
	_check(await _fold_by_click(), "replié")
	_fold.tab.refresh()
	var a := _fold.tab.alerts()
	_check(not bool(a["pastille"]), "calme : pas de pastille (%s)" % a)
	# un objet brisé attend l'Atelier (rien d'achetable) : la pastille, et rien d'autre sur la languette (12 déc. 2026 :
	# plus de tampon « À RÉPARER » à cheval sur son bas ; l'objet qui attend sur le bureau le dit déjà)
	Game.start_job(15, 3, 0, -1)
	await _wait(0.5)
	_fold.tab.refresh()
	a = _fold.tab.alerts()
	_check(bool(a["pastille"]), "un objet à l'Atelier : la pastille brique")
	_check(not a.has("reparer") and _fold.tab.get_child_count() == 0, "un objet à l'Atelier : plus de tampon « À RÉPARER » sur la languette")
	_check(_fold.tab.hot_rects() == [PapierLanguette.tab_rect()], "la languette seule sous la souris (plus de tampon dessous)")
	var atelier_badge: Control = _main._atelier_badge
	_check(atelier_badge != null and atelier_badge.visible, "le tampon « À RÉPARER » de l'onglet Atelier, lui, reste (registre ouvert)")
	var drawn: Array = await _languette_drawn()
	_check(bool(drawn[0]) and (drawn[1] as Array).is_empty(), "la languette redessinée, pastille allumée : aucun tampon (%s)" % [drawn[1]])
	Game.ee = BigNum.make(1.0, 9)
	await _wait(0.5)
	_fold.tab.refresh()
	a = _fold.tab.alerts()
	_check(bool(a["pastille"]), "une amélioration achetable, un objet à l'Atelier : la pastille")
	_check(PapierLanguette.LABEL == "Registre" and not (load("res://scripts/ui/papier_languette.gd") as GDScript).get_script_constant_map().has("FIX"),
			"la languette ne dit que « Registre »")
	Background.forced_phase = 0.68
	await _wait(0.6)
	var m := _fold.tab.modulate
	var t := Papier.tint()
	_check(not t.is_equal_approx(Color.WHITE) and Color(m.r, m.g, m.b).is_equal_approx(Color(t.r, t.g, t.b)),
			"la nuit, la languette bleuit avec la colonne")
	Background.forced_phase = 0.2
	Game.current_job = {}
	Game.ee = BigNum.make(5.0, 3)
	Game.set_process(true)
	_mouse(Vector2(1278.0, 600.0))
	await _until(_fold.is_open, 1.5)
	_mouse(ROOM)


## La languette redessinée, ses traits relevés (Sketch.stats_on, sans écran) : [elle a bien dessiné, les mots des
## tampons qu'elle a dessinés].
func _languette_drawn() -> Array:
	var was := Sketch.stats_on
	Sketch.stats_reset()
	Sketch.stats_on = true
	_fold.tab.queue_redraw()
	await _frames(2)
	var id := _fold.tab.get_instance_id()
	var words: Array[String] = []
	for e: Array in Sketch.stamp_log:
		if int(e[0]) == id:
			words.append(String(e[1]))
	var out: Array = [Sketch.stat_nodes.has(id), words]
	Sketch.stats_on = was
	Sketch.stats_reset()
	return out


func _sounds() -> void:
	print("--- sons")
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	await _wait(PapierFold.SOUND_GAP)
	var f0 := _sfx("registre_replie")
	var o0 := _sfx("registre_ouvre")
	_check(await _fold_by_click(), "replié")
	_check(_sfx("registre_replie") == f0 + 1, "le repli : « registre_replie », une fois")
	await _wait(PapierFold.SOUND_GAP)
	_mouse(Vector2(1278.0, 600.0))
	await _until(_fold.is_open, 1.5)
	_check(_sfx("registre_ouvre") == o0 + 1, "le retour : « registre_ouvre », une fois")
	_mouse(ROOM)
	# va-et-vient forcé : jamais deux sons plus rapprochés que SOUND_GAP
	await _until(func() -> bool: return _fold._open_t >= PapierFold.MIN_OPEN, 2.0)
	await _wait(PapierFold.SOUND_GAP)
	var n0 := _sfx("registre_replie") + _sfx("registre_ouvre")
	_click(ROOM)
	await _until(func() -> bool: return _fold.target >= 1.0, 1.0)
	_fold.reveal()
	await _frames(2)
	_check(_sfx("registre_replie") + _sfx("registre_ouvre") == n0 + 1, "un retour aussitôt après le repli : un seul son, pas deux empilés")
	await _until(_fold.is_open, 1.0)


func _leave() -> void:
	print("--- la scène part pendant qu'il est replié")
	_check(await _fold_by_click(), "replié")
	_check(Background.corner_shown, "coin montré")
	_main.queue_free()
	await _frames(2)
	_check(not Background.corner_shown, "la scène partie : corner_shown remis à faux")


# ---------------------------------------------------------------- la bande-annonce

func _trailer() -> void:
	print("--- bande-annonce")
	Game.from_dict({})
	var t: Trailer = load(Trailer.SCENE).instantiate()
	t.go_to_game = false
	var done := [false]
	t.finished.connect(func(_s: bool) -> void: done[0] = true)
	add_child(t)
	await _frames(2)
	var fold: PapierFold = null
	for c in t._main.get_children():
		if c is PapierFold:
			fold = c
	_check(fold != null, "la partie de démonstration a son registre")
	var moved := false
	var corner := false
	var tapped := false
	var row_seen := true
	var t0 := Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - t0 < 30000:
		if is_instance_valid(fold) and fold.is_inside_tree():
			if fold.progress() > 0.0 or fold.target > 0.0:
				moved = true
			if Background.corner_shown:
				corner = true
			if t._step >= 0 and t._step < t._plan.size() and t._plan[t._step][0] == Trailer.Step.TAP_FLOOR:
				tapped = true
				var row: Control = t._floor_row()
				if row == null or not row.is_visible_in_tree() or row.get_global_rect().position.x < PapierFold.EDGE_X \
						or row.get_global_rect().end.x > 1280.0 + 1.0:
					row_seen = false
		await get_tree().process_frame
	_check(done[0], "la bande-annonce se termine")
	_check(tapped, "la main fantôme arrive à l'achat du sous-sol")
	_check(row_seen, "au moment de l'achat, la rangée du sous-sol est dans le registre ouvert")
	_check(not moved, "le registre reste ouvert toute la bande-annonce")
	_check(not corner, "le coin n'est jamais montré pendant la bande-annonce")
