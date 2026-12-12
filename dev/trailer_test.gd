extends Node
## Bande-annonce d'une nouvelle partie (Trailer, 11 déc. 2026). Elle passe avant une nouvelle partie et seulement là ;
## elle se joue toute seule dans la vraie scène du jeu (une âme servie, un étage acheté), se termine seule en 10 à 15 s,
## se passe d'un clic, d'une touche ou du bouton « Passer », et ne laisse rien : ensuite la partie démarre exactement
## comme sans elle (même état du jeu, aucun fichier écrit, l'intro et la première âme comme avant). Variante sans
## texte, mouvements réduits. Headless, fichiers de test isolés.

const TITLE := "res://scenes/title.tscn"

var _fails := 0
var _served := 0
var _bought: Array[int] = []
var _ref: Dictionary = {}        # l'état d'une nouvelle partie démarrée comme avant la bande-annonce
var _done: Array = []            # [skipped] reçu par `finished`
var _end_state: Dictionary = {}  # l'état du jeu et les fichiers au moment même où `finished` est émis
var _end_files: Dictionary = {}


func _check(name: String, cond: bool, detail: String = "") -> void:
	if not cond:
		_fails += 1
	print(("ok    " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


## Clic gauche (appui puis relâche) en `pos`, envoyé par la fenêtre comme un vrai clic.
func _click(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		get_viewport().push_input(ev, true)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		get_viewport().push_input(ev)


## L'état sauvegardable du jeu, sans le temps de jeu (il dépend de l'horloge).
func _state() -> Dictionary:
	var d := Game.to_dict()
	d.erase("playtime")
	return d


## Les fichiers de user:// (nom -> taille).
func _files() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("user://"):
		out[f] = FileAccess.open("user://" + f, FileAccess.READ).get_length()
	return out


## Les petites mémoires partagées du décor, que la bande-annonce ne doit pas changer.
func _statics() -> Dictionary:
	return {
		"phase": Background.phase, "forced": Background.forced_phase, "journal": OfficeCrew.journal.duplicate(),
		"heard": OfficeCrew.heard.duplicate(), "last": OfficeCrew._last, "rng": OfficeCrew._rng.state,
		"recent": SpiritView._recent.duplicate(), "groom": ClockCat._groom_t0, "staged": Counter.staged.duplicate(),
		"entry": Counter.entry_style,
	}


func _scene_is(path: String) -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == path


## Attend (au plus `limit` s) que la scène courante soit `path`.
func _wait_scene(path: String, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if _scene_is(path):
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return _scene_is(path)


func _find(root: Node, cls: String) -> Node:
	if root.get_class() == cls or (root.get_script() != null and (root.get_script() as Script).get_global_name() == cls):
		return root
	for c in root.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null


func _ready() -> void:
	SaveSlots.prefix = "test_trailer"
	SaveManager.save_path = "user://test_trailer_0.json"
	for n in range(1, 4):
		SaveSlots.delete(n)
	Game.soul_served.connect(func(_r: BigNum, _i: Dictionary) -> void: _served += 1)
	Game.floor_bought.connect(func(i: int) -> void: _bought.append(i))
	_run.call_deferred()


func _run() -> void:
	# la scène de test cède sa place de scène courante : les changements de scène (titre → bande-annonce → partie)
	# remplacent un nœud vide, pas le test
	var stage := Node.new()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage

	# --- la référence : une nouvelle partie démarrée comme avant (état du jeu, fichiers écrits)
	SaveManager.start_slot(2, true)
	_ref = _state()
	SaveManager.autosave_enabled = false

	await _route()
	await _from_title()
	var statics0 := _statics()
	await _full_run(true, false)
	await _full_run(false, false)
	await _full_run(true, true)
	await _skip("clic sur le premier carton", 0.5, "click")
	await _skip("touche pendant que la main tient la poire", -1.0, "key")
	await _skip("bouton « Passer » à la fin", 11.0, "button")
	await _skip("clic, puis Échap, Tab, Espace pendant que le papier revient", 6.0, "mash")
	var st := _statics()
	_check("décor : rien de changé par les bandes-annonces (heure, stagiaires, âmes récentes, chat, âme imposée)",
		st == statics0, str(st) if st != statics0 else "")

	SaveManager.autosave_enabled = false
	for n in range(1, 4):
		SaveSlots.delete(n)
	print("PROBLÈMES: ", _fails)
	get_tree().quit()


## Le chemin depuis l'écran titre : nouvelle partie → la bande-annonce ; chargement → la partie, directement.
func _route() -> void:
	SaveManager.start_slot(3, true)
	Game.souls_served = 7
	SaveManager.save_game()
	SaveManager.autosave_enabled = false
	Game.from_dict({})
	var files0 := _files()
	var scene := Trailer.route(2, true)
	_check("nouvelle partie : la bande-annonce passe d'abord", scene == Trailer.SCENE, scene)
	_check("nouvelle partie : la partie n'est pas encore démarrée (rien d'écrit, sauvegarde automatique coupée)",
		not SaveManager.autosave_enabled and _files() == files0)
	scene = Trailer.route(3, false)
	_check("chargement : la partie directement, sans bande-annonce", scene == Trailer.GAME_SCENE, scene)
	_check("chargement : la partie de l'emplacement est chargée", SaveManager.slot == 3 and Game.souls_served == 7 and SaveManager.autosave_enabled,
		"emplacement %d, %d âmes" % [SaveManager.slot, Game.souls_served])
	SaveManager.autosave_enabled = false
	Trailer.enabled = false
	scene = Trailer.route(2, true)
	_check("bande-annonce éteinte : une nouvelle partie démarre directement, comme avant", scene == Trailer.GAME_SCENE and SaveManager.slot == 2 and _state() == _ref)
	Trailer.enabled = true
	SaveManager.autosave_enabled = false


## De bout en bout : écran titre → nouvelle partie → bande-annonce → un clic → la partie, avec son intro ;
## puis « Continuer » sur une partie existante : directement la partie.
func _from_title() -> void:
	get_tree().change_scene_to_file(TITLE)
	_check("écran titre chargé", await _wait_scene(TITLE, 3.0))
	var title := get_tree().current_scene
	title._start(2, true)
	_check("nouvelle partie depuis le titre : la bande-annonce se lance", await _wait_scene(Trailer.SCENE, 3.0))
	await _wait(3.0)
	var trailer := get_tree().current_scene
	var playing := _scene_is(Trailer.SCENE)
	var counter := _find(trailer, "Counter") as Counter
	_check("elle se joue dans la vraie scène du jeu (guichet, tapis, âme)", playing and counter != null and counter.spirit.visible)
	_check("pendant la bande-annonce : rien ne s'enregistre", playing and not SaveManager.autosave_enabled)
	_click(Vector2(640.0, 360.0))
	_check("un clic n'importe où : la partie commence", playing and await _wait_scene(Trailer.GAME_SCENE, 2.0))
	var main := get_tree().current_scene
	await _wait(0.3)
	_check("la partie démarre comme avant : l'intro est là", _find(main, "Intro") != null)
	_check("la partie démarre comme avant : même état du jeu qu'une nouvelle partie", _state() == _ref)
	_check("la partie démarre comme avant : emplacement 2, sauvegarde automatique en marche, aucun fichier écrit",
		SaveManager.slot == 2 and SaveManager.autosave_enabled and SaveManager.save_path == SaveSlots.path(2) and not SaveSlots.exists(2))
	SaveManager.autosave_enabled = false
	# chargement d'une partie existante (« Continuer ») : jamais de bande-annonce
	get_tree().change_scene_to_file(TITLE)
	await _wait_scene(TITLE, 3.0)
	get_tree().current_scene._start(3, false)
	var went := await _wait_scene(Trailer.GAME_SCENE, 3.0)
	_check("chargement depuis le titre : directement la partie, sans bande-annonce", went and Game.souls_served == 7)
	SaveManager.autosave_enabled = false
	get_tree().unload_current_scene()
	await _wait(0.2)


## Une bande-annonce, ajoutée à la main (sans changement de scène) ; on attend sa fin, au plus `limit` s.
func _play(limit: float, on_frame: Callable = Callable()) -> Dictionary:
	Trailer.route(2, true)
	var t: Trailer = load(Trailer.SCENE).instantiate()
	t.go_to_game = false
	_done.clear()
	t.finished.connect(func(skipped: bool) -> void:
		_done.append(skipped)
		_end_state = _state()
		_end_files = _files())
	_served = 0
	_bought.clear()
	add_child(t)
	var start := Time.get_ticks_msec()
	while _done.is_empty() and (Time.get_ticks_msec() - start) / 1000.0 < limit:
		if on_frame.is_valid() and is_instance_valid(t):
			on_frame.call(t, (Time.get_ticks_msec() - start) / 1000.0)
		await get_tree().process_frame
	var out := {"time": (Time.get_ticks_msec() - start) / 1000.0, "ended": not _done.is_empty(), "skipped": _done[0] if not _done.is_empty() else null, "node": t}
	await _wait(0.2)
	return out


## Jouée jusqu'au bout : avec ou sans cartons, en mouvements réduits ou non.
func _full_run(cards: bool, calm: bool) -> void:
	var tag := ("cartons" if cards else "sans texte") + (", mouvements réduits" if calm else "")
	Trailer.cartons = cards
	Access.reduced_motion = calm
	var files0 := _files()
	_lines.clear()
	_seen.clear()
	_glides = 0
	_last_hand = Vector2.INF
	_watering = 0.0
	_clock_seen = false
	_clock_early = false
	_hang_started = false
	var res := await _play(20.0, _watch_frame)
	var dur: float = res["time"]
	_check("[%s] se termine seule, en 10 à 15 s" % tag, bool(res["ended"]) and res["skipped"] == false and dur >= 9.5 and dur <= 15.5, "%.1f s" % dur)
	_check("[%s] on y voit une âme servie et un étage acheté (le sous-sol)" % tag, _served == 1 and _bought.size() == 1 and _bought[0] == 0,
		"%d âme(s), étages %s" % [_served, _bought])
	if cards:
		var want: Array = []
		for card: Array in Trailer.CARDS:
			want.append_array(card)
		_check("[%s] les lignes des cartons, toutes, dans l'ordre" % tag, _lines == want and want.size() >= 2, str(_lines))
		var slow := []
		for line: String in _lines:
			if float(_seen[line]) < line.length() / 20.0:   # on lit une vingtaine de lettres par seconde
				slow.append("%s (%.1f s)" % [line, float(_seen[line])])
		_check("[%s] chaque ligne reste à l'écran le temps d'être lue" % tag, slow.is_empty(), str(slow))
	else:
		_check("[%s] aucun texte de carton" % tag, _lines.is_empty(), str(_lines))
	if calm:
		_check("[%s] la main ne glisse jamais d'un point à l'autre : elle apparaît où elle agit" % tag, _glides == 0, "%d pas" % _glides)
	else:
		_check("[%s] la main se déplace d'un geste à l'autre" % tag, _glides > 20, "%d pas" % _glides)
		_check("[%s] un stagiaire arrive : on le voit accrocher l'horloge avant que le papier ne revienne" % tag,
			_watering >= 0.5, "%.2f s" % _watering)
		_check("[%s] l'horloge paraît au mur avant que le papier ne revienne" % tag, _clock_seen, "")
	_check("[%s] la pièce de démonstration commence nue : pas d'horloge au mur au départ" % tag, not _clock_early, "")
	_check("[%s] la nouvelle partie ne garde rien de la démonstration (aucune pièce du décor)" % tag,
		Game.decor_pieces.is_empty() and not DecorPieces.demo, str(Game.decor_pieces))
	_after(tag, files0, res)
	Access.reduced_motion = false
	Trailer.cartons = true


var _lines: Array = []
var _seen: Dictionary = {}       # ligne de carton -> temps passé à l'écran, papier opaque (s)
var _glides: int = 0
var _last_hand := Vector2.INF
var _watering: float = 0.0       # temps pendant lequel on voit le stagiaire accrocher l'horloge, papier ouvert (s)
var _clock_seen: bool = false     # l'horloge a paru au mur, papier ouvert
var _clock_early: bool = false    # l'horloge était au mur avant que le stagiaire ne l'accroche
var _hang_started: bool = false   # le stagiaire de l'horloge est entré


## À chaque image d'une bande-annonce jouée jusqu'au bout : les lignes des cartons montrées (et combien de temps), les
## petits pas de la main (elle glisse d'un point à l'autre), et le stagiaire qui accroche l'horloge ([decor] 12 déc.
## 2026 : la pièce de démonstration est nue, c'est la première pièce du décor qu'il apporte).
func _watch_frame(t: Trailer, _s: float) -> void:
	for s: Dictionary in OfficeCrew._shows:
		if String(s.get("name", "")) == "piece:horloge":
			_hang_started = true
			if t._paper_k < 0.99:
				var keys: Array = (s["nacelle"] as Dictionary)["keys"]
				var at_clock := float(keys[1][0]) + 0.15   # la nacelle est arrivée, il cloue (OfficeCrew._nacelle_show)
				if float(s["clock"]) >= at_clock and float(s["clock"]) <= float(keys[2][0]):
					_watering += get_process_delta_time()
	if Game.decor_pieces.has("horloge"):
		if not _hang_started and not Access.reduced_motion:
			_clock_early = true
		if t._paper_k < 0.99:
			_clock_seen = true
	for line: String in t._card_lines:
		if not _lines.has(line):
			_lines.append(line)
			_seen[line] = 0.0
		if t._paper_k >= 0.99:
			_seen[line] = float(_seen[line]) + get_process_delta_time()
	if t._hand.visible and t._hand.modulate.a > 0.05:
		var d: float = t._hand.position.distance_to(_last_hand) if _last_hand != Vector2.INF else 0.0
		if d > 0.5 and d < 60.0:
			_glides += 1
		_last_hand = t._hand.position
	else:
		_last_hand = Vector2.INF


## Passée en cours de route : au temps `at` (s), ou (at < 0) pendant que la main tient la poire.
func _skip(tag: String, at: float, how: String) -> void:
	var files0 := _files()
	_skip_tag = tag
	_skip_at = at
	_skip_how = how
	_skip_fired = false
	_mash = []
	var res := await _play(20.0, _skip_frame)
	_check("[%s] passée : elle s'arrête tout de suite" % tag, _skip_fired and bool(res["ended"]) and res["skipped"] == true
		and float(res["time"]) - _fired_at < 1.0, "%.1f s, passée à %.1f s" % [float(res["time"]), _fired_at])
	_check("[%s] le tapis et la voix se taisent" % tag, not Audio._belt_active and not Audio._voice_live)
	_check("[%s] le jeu de démonstration n'entend plus rien : pas de pause" % tag, not get_tree().paused)
	get_tree().paused = false
	_after(tag, files0, res)


var _skip_tag: String = ""
var _skip_at: float = 0.0
var _skip_how: String = ""
var _skip_fired: bool = false
var _fired_at: float = 0.0
var _mash: Array = []            # touches tapées ensuite, une par image (« mash »)


## À chaque image d'une bande-annonce qu'on va passer : le moment venu, un clic, une touche ou le bouton.
func _skip_frame(t: Trailer, s: float) -> void:
	if _skip_fired:
		if not _mash.is_empty():
			_key(_mash.pop_front())   # une touche par image, pendant que le papier revient (on tape sur tout)
		return
	var counter := _find(t, "Counter") as Counter
	var now := s >= _skip_at if _skip_at >= 0.0 else (counter != null and counter.demo_hold)
	if not now:
		return
	_skip_fired = true
	_fired_at = s
	if _skip_how == "click":
		_click(Vector2(500.0, 300.0))
	elif _skip_how == "mash":
		_click(Vector2(500.0, 300.0))
		_mash = [KEY_ESCAPE, KEY_TAB, KEY_SPACE]
	elif _skip_how == "key":
		_key(KEY_ESCAPE)
	else:
		var b: Control = t._skip_button
		var r := b.get_global_rect()
		_check("[%s] le bouton « Passer » : petit, dans le coin bas droit de l'écran" % _skip_tag,
			b.visible and r.size.x <= 160.0 and r.size.y <= 48.0 and r.end.x > 1100.0 and r.end.y > 640.0, str(r))
		_click(r.get_center())


## Ce qui doit être vrai après chaque bande-annonce : la nouvelle partie démarre comme avant, rien n'est écrit, plus
## rien de la bande-annonce ne traîne.
func _after(tag: String, files0: Dictionary, res: Dictionary) -> void:
	var st := _end_state
	_check("[%s] ensuite : même état du jeu qu'une nouvelle partie démarrée sans elle" % tag, st == _ref,
		"" if st == _ref else "écart : %s" % str(_diff(st, _ref)))
	_check("[%s] ensuite : emplacement 2 démarré, sauvegarde automatique en marche" % tag,
		SaveManager.slot == 2 and SaveManager.autosave_enabled and SaveManager.save_path == SaveSlots.path(2))
	var files := _end_files
	_check("[%s] aucun fichier écrit ni effacé" % tag, files == files0 and _files() == files0, str(files) if files != files0 else "")
	_check("[%s] la bande-annonce et sa partie de démonstration ont disparu" % tag, not is_instance_valid(res["node"]) and get_child_count() == 0)
	_check("[%s] plus d'âme imposée au guichet" % tag, Counter.staged.is_empty())
	SaveManager.autosave_enabled = false


func _diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in a:
		if not b.has(k) or str(a[k]) != str(b[k]):
			out.append(k)
	return out
