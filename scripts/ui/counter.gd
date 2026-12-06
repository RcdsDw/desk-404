class_name Counter
extends Control
## Le guichet : une âme à la fois. Elle décrit l'objet qu'elle a perdu (indices, pas d'image) ;
## le guichetier le retrouve sur un tapis roulant qui défile. Un objet brisé part à l'Atelier.

signal job_sent
signal egg_triggered(id: String, pos: Vector2)

enum State { ENTERING, WAITING, REPAIRING, LEAVING }

const PATIENCE_TIME := 30.0
const GRIND_TIME := 16.0
const WRONG_PENALTY := 0.12      # part de la patience perdue à chaque mauvais objet
const INSIST_PENALTY := 0.15     # part de la patience perdue pour obtenir l'indice précis
const SPIRIT_REST := Vector2(310.0, 95.0)
const BELT := Rect2(40.0, 548.0, 800.0, 150.0)
const BELT_INNER := Rect2(176.0, 562.0, 648.0, 122.0)
const HOUSING := Rect2(52.0, 556.0, 116.0, 134.0)
const BUTTON_CENTER := Vector2(110.0, 623.0)
const BUTTON_RADIUS := 40.0
const ZONE_X := 500.0              # abscisse (écran) devant laquelle le bras attrape l'objet
const ZONE_HALF := 20.0
const ITEM_W := 120.0
const MAX_BELT := 12
const BUBBLE_X := 520.0          # bulle : x 520..756, donc ni l'horloge (x ≥ 770) ni l'affiche (x ≥ 776) ne sont recouvertes
const BUBBLE_Y := 112.0
const BUBBLE_W := 236.0
const CARD_POS := Vector2(24.0, 162.0)   # fiche d'âme : bas ≤ 366, au-dessus du chat (oreilles à y = 372)
const HINT_FS := 19
const AVANCER_PLAQUE := Rect2(62.0, 666.0, 104.0, 21.0)
const HINT_Y := 412.0                    # ligne de base de la consigne (plaquette y 388..416)
const HINT_MAX_W := 416.0                # x 217..633 : entre la queue du chat (≤ 212) et l'encrier (≥ 640)
const NO_CLUE_LINES := [
	"Laissez-moi vous expliquer, d'abord.",
	"Vous ne savez même pas ce que je cherche.",
	"Écoutez-moi avant de fouiller dans mes affaires.",
]

var spirit: SpiritView
var card: SoulCard
var belt_clip: Control
var hold_zone: Control
var _static_layer: DrawLayer
var _dyn_layer: DrawLayer
var belt_items: Array[ItemView] = []
var lore: Dictionary = {}
var state: State = State.LEAVING
var target_item: int = 0
var dossier_id: int = -1
var is_broken: bool = false
var spirit_emotion: int = 0
var clue_level: int = 0             # 0 rien dit, 1 indice vague, 2 indice précis
var mistakes: int = 0
var patience: float = 0.0
var bubble_k: float = 0.0
var revealed: bool:
	get:
		return clue_level >= 1

var _clue_sd: int = 0
var _clue_text: String = ""
var _bubble_text: String = ""
var _bubble_typer := Typewriter.new()
var _temp_t: float = 0.0
var _wait_time: float = 0.0
var _impatient_fired: bool = false
var _belt_x := PackedFloat32Array()
var _belt_n: int = 0
var _belt_len: float = 900.0
var _belt_v: float = 0.0           # vitesse actuelle du tapis (px/s), vers la vitesse visée
var _belt_phase: float = 0.0
var _hold_mouse: bool = false
var _moved_once: bool = false
var _ear_t: float = 0.0
var _arm_tried: bool = false
var _arm_drop: float = 0.0         # 0 bras relevé, 1 bras abaissé
var _mutter_t: float = 8.0
var _arm_grabbing: bool = false
var _fast_t: float = 0.0
var _fast_said: bool = false
var _click_times: Array[float] = []
var _nudge_ms: int = -100000     # dernier retour léger d'un clic sur l'âme hors attente (pas de spam)
var _press_count: int = 0
var _belt_loop_on: bool = false
var _bubble_drawn: bool = false
var _dyn_acc: float = 0.0          # PERF : cadence de la couche dynamique à l'arrêt
var _dyn_holding: bool = false
var _decor_acc: float = 0.0        # PERF : cadence du décor animé (plante, mug, chat)
var _was_holding: bool = false
## Bas du mot de service (0 = pas de mot affiché) : la bulle de l'âme se place en dessous, jamais dessus.
var avoid_top: float = 0.0
var _acc_version: int = 0
var _bubble_y: float = BUBBLE_Y
var _decor_layer: DrawLayer
var _cat_zone: Control
var _cat_squish: float = 0.0       # petit écrasement du chat quand on le caresse
var _tween: Tween
var _break_tw: Tween
var _resuming: bool = false        # l'âme entre pour reprendre une réparation déjà en cours (sauvegarde)
var _repair_extra: float = 1.0     # bonus de la réparation terminée pendant l'entrée de l'âme
var _clue_ms: int = -100000        # dernier indice donné (évite qu'un double clic accidentel coûte la patience)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_typer.silent = true

	_static_layer = DrawLayer.new(_paint_static, true)   # couche fixe : cuite en texture quand le rendu est logiciel
	_static_layer.size = size_hint()
	add_child(_static_layer)
	_decor_layer = DrawLayer.new(_paint_decor)
	_decor_layer.size = size_hint()
	add_child(_decor_layer)
	_dyn_layer = DrawLayer.new(_paint_dynamic)
	_dyn_layer.size = size_hint()
	add_child(_dyn_layer)

	spirit = SpiritView.new()
	add_child(spirit)
	spirit.pressed.connect(_on_spirit_pressed)

	card = SoulCard.new()
	card.position = CARD_POS
	add_child(card)

	# Le tapis : un conteneur qui découpe ce qui dépasse, et des objets qui défilent.
	belt_clip = Control.new()
	belt_clip.position = BELT_INNER.position
	belt_clip.size = BELT_INNER.size
	belt_clip.clip_contents = true
	belt_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(belt_clip)
	_belt_x.resize(MAX_BELT)
	for i in MAX_BELT:
		var v := ItemView.new()
		v.set("label_on_hover", true)   # le nom de l'objet n'apparaît qu'au survol
		v.bake_cache = true   # PERF : icône cuite en texture (rendu logiciel / qualité <= 1), 1 quad par objet au lieu de ~15 formes
		v.pivot_offset = Vector2(60.0, 58.0)
		v.pressed.connect(_on_item_pressed.bind(v))
		belt_clip.add_child(v)
		belt_items.append(v)

	# zone du bouton « Avancer » : on le maintient pour faire défiler le tapis
	hold_zone = Control.new()
	hold_zone.position = BUTTON_CENTER - Vector2(BUTTON_RADIUS, BUTTON_RADIUS)
	hold_zone.size = Vector2(BUTTON_RADIUS, BUTTON_RADIUS) * 2.0
	hold_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hold_zone.gui_input.connect(_on_hold_input)
	add_child(hold_zone)

	# le chat de bureau se caresse
	_cat_zone = Control.new()
	_cat_zone.tooltip_text = "Le chat de bureau. Il aime qu'on le caresse."
	_cat_zone.position = Vector2(100.0, 362.0)
	_cat_zone.size = Vector2(112.0, 60.0)
	_cat_zone.gui_input.connect(_on_cat_input)
	_cat_zone.visible = Game.equip_level("chat") >= 1
	add_child(_cat_zone)

	Access.ensure_loaded()
	Game.repair_finished.connect(_on_repair_finished)
	Game.job_cancelled.connect(_on_job_cancelled)
	Game.equipment_changed.connect(func() -> void:
		_static_layer.queue_redraw()
		_cat_zone.visible = Game.equip_level("chat") >= 1
		_apply_labels())
	_apply_labels()
	_spawn(Game.has_job())


func size_hint() -> Vector2:
	return Vector2(880.0, 720.0)


func _on_hold_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hold_mouse = event.pressed
		if event.pressed:
			Audio.sfx("click")
			_press_count += 1
			if _press_count % 12 == 0:
				egg_triggered.emit("belt_button", BUTTON_CENTER + Vector2(40.0, -60.0))


func _is_holding() -> bool:
	# un écran plein navigué au clavier (Ui.kb_busy) garde Espace et → pour lui : le tapis ne doit pas avancer derrière
	return _hold_mouse or (not Ui.kb_busy() and (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_RIGHT)))


func _process(delta: float) -> void:
	if _hold_mouse and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_hold_mouse = false   # relâchement manqué (fenêtre perdue, écran ouvert pendant l'appui) : le tapis ne reste pas bloqué en marche
	if _acc_version != Access.version:
		_acc_version = Access.version
		_static_layer.queue_redraw()
		_decor_layer.queue_redraw()
	_update_belt(delta)
	_bubble_typer.tick(delta)
	if _temp_t > 0.0:
		_temp_t -= delta
		if _temp_t <= 0.0:
			if _clue_text != "":
				_say(_clue_text, 90.0)
			elif state == State.WAITING:
				_hide_bubble()
	if state == State.WAITING:
		_wait_time += delta
		var grace := Game.stat("patience_grace")
		patience = clampf((_wait_time - grace) / PATIENCE_TIME, 0.0, 1.0)
		spirit.patience = patience
		if patience >= 1.0 and not _impatient_fired:
			_impatient_fired = true
			Game.fire("first_impatient")
			_say_temp(_line("impatient"), 4.0)
		_tick_automation(delta)
	_tick_banter(delta)
	# PERF : la couche dynamique (bouton, jauge, pointillés, tampons, bourse) ne change à chaque image que si le tapis bouge ;
	# à l'arrêt (cas courant d'un idle) on la rafraîchit à 10 Hz (tampons d'état, compte à rebours, bourse).
	_dyn_acc += delta
	var holding_now := _is_holding()
	if _belt_v != 0.0 or _arm_drop > 0.0 or holding_now != _dyn_holding or _dyn_acc >= 0.1:
		_dyn_acc = 0.0
		_dyn_holding = holding_now
		_dyn_layer.queue_redraw()
	# décor animé lentement (balancement, vapeur, respiration) : 20 Hz suffisent ; image par image seulement pendant la caresse du chat
	_decor_acc += delta
	if not Access.reduced_motion and (Game.equip_level("plante") > 0 or Game.equip_level("mug") > 0 or Game.equip_level("chat") > 0) \
			and (_decor_acc >= 0.05 or _cat_squish > 0.0):
		_decor_acc = 0.0
		_decor_layer.queue_redraw()
	_bubble_y = move_toward(_bubble_y, maxf(BUBBLE_Y, avoid_top + 8.0), delta * (2000.0 if Access.reduced_motion else 420.0))
	_cat_squish = move_toward(_cat_squish, 0.0, delta * 4.0)
	var bubble_shown := bubble_k > 0.02 and _bubble_text != ""
	if bubble_shown or _bubble_drawn:   # la bulle ne se redessine que quand elle existe ou vient de disparaître
		queue_redraw()
	_bubble_drawn = bubble_shown


## Le tapis n'avance que si on tient le bouton (ou si l'entraînement automatique tourne).
func _update_belt(delta: float) -> void:
	var vmax := Game.belt_max_speed()
	var holding := _is_holding()
	if holding != _was_holding:
		Audio.sfx("belt_start" if holding else "belt_stop")
		_was_holding = holding
	var target := vmax if holding else vmax * minf(Game.stat("belt_auto"), 1.0)
	if target > 0.0:
		_moved_once = true
	_belt_v += (target - _belt_v) * minf(delta * Game.belt_accel_rate(), 1.0)
	if absf(_belt_v) < 0.5 and target <= 0.0:
		_belt_v = 0.0
	_belt_phase = fposmod(_belt_phase - _belt_v * delta, 40.0)
	Game.belt_distance += _belt_v * delta
	var moving := _belt_v > 6.0
	if Audio.has_method("belt_loop"):
		if moving or _belt_loop_on:
			Audio.belt_loop(moving, clampf(_belt_v / maxf(vmax, 1.0), 0.0, 1.0))
		_belt_loop_on = moving
	for i in _belt_n:
		var x := _belt_x[i] - _belt_v * delta
		if x < -ITEM_W:
			x += _belt_len
		_belt_x[i] = x
		belt_items[i].position = Vector2(x, -4.0)
	_arm_drop = move_toward(_arm_drop, 0.0, delta * 3.0)


## L'âme bavarde : marmonne en attendant, râle quand le tapis file à toute vitesse.
func _tick_banter(delta: float) -> void:
	if _temp_t > 0.0 or state != State.WAITING:
		return   # ni marmonnement à l'entrée, ni râlerie qui couvre le remerciement pendant le départ
	if clue_level == 0 and bubble_k < 0.05:
		_mutter_t -= delta
		if _mutter_t <= 0.0:
			_mutter_t = randf_range(7.0, 12.0)
			_say_temp(BanterData.line("mutter", dossier_id, randi()), 3.4)
	if _belt_v > Game.belt_max_speed() * 0.85 and Game.belt_max_speed() > 140.0:
		_fast_t += delta
		if _fast_t > 1.4 and not _fast_said:
			_fast_said = true
			_say_temp(BanterData.line("fast", dossier_id, randi()), 2.8)
	else:
		_fast_t = 0.0


func _line(kind: String) -> String:
	var sd := randi()
	if dossier_id >= 0:   # fantôme de dossier : pool dédié, sobre
		return BanterData.dossier_line(kind, dossier_id, sd)
	var banter := randf() < 0.5
	match kind:
		"wrong":
			return BanterData.wrong_line(sd) if banter else ClueData.wrong_line(sd)
		"impatient":
			return BanterData.impatient_line(sd) if banter else ClueData.impatient_line(sd)
		"waiting":
			return BanterData.waiting_line(sd) if banter else ClueData.waiting_line(sd)
		_:
			return BanterData.thanks_line(sd) if banter else ClueData.thanks_line(sd)


## Étiqueteuse : les noms d'objet restent affichés sans survol.
func _apply_labels() -> void:
	var on_hover := Game.stat("labels_always") <= 0.0
	for v in belt_items:
		v.set("label_on_hover", on_hover)


func _on_cat_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cat_squish = 1.0
		Audio.sfx("purr")
		var gain := Game.pet_cat()
		egg_triggered.emit("pet_cat", Vector2(150.0, 350.0))
		if not gain.is_zero():
			_float_text("+%s Éclats d'Éther" % gain.format(), Vector2(120.0, 330.0))


func _tick_automation(delta: float) -> void:
	# Flux Tendu : une âme non servie est broyée en poussière de nostalgie
	if Game.stat("grind_unclaimed") > 0.0 and _wait_time >= GRIND_TIME + Game.stat("patience_grace"):
		_grind()
		return
	# Cornet acoustique : l'âme est écoutée toute seule
	var ear := Game.ear_delay()
	if clue_level == 0:
		_ear_t += delta
		if ear > 0.0 and _ear_t >= ear:
			_give_clue(1)
	# Bras de saisie : attrape l'objet attendu quand il passe devant lui, avec une certaine fiabilité
	var acc := Game.arm_accuracy()
	if acc > 0.0 and clue_level >= 1 and _belt_v > 10.0:
		for v in belt_items:
			if not v.visible or v.item_id != target_item:
				continue
			var cx := belt_clip.position.x + v.position.x + ITEM_W * 0.5
			# à grande vitesse ou faible cadence, l'objet avance de plus que la zone par image : on élargit pour ne jamais le rater en silence
			var reach := maxf(ZONE_HALF, _belt_v * delta * 0.5)
			if absf(cx - ZONE_X) <= reach and not _arm_tried:
				_arm_tried = true
				if randf() < acc:
					_arm_drop = 1.0
					Game.arm_grabs += 1
					Audio.sfx("grab")
					_arm_grabbing = true
					_on_item_pressed(v)
					_arm_grabbing = false
			elif cx < ZONE_X - 140.0 or cx > ZONE_X + 140.0:
				_arm_tried = false
			break


# --- Flux d'une âme ----------------------------------------------------------

func _pick_emotion() -> int:
	if Game.levels[Game.F_LOVE] >= 1 and Game.last_emotion >= 0 and randf() < 0.45:
		return Game.partner_of(Game.last_emotion)
	return randi() % 4


func _item_emotion(id: int) -> int:
	if id >= 100:
		return int(DossiersData.by_id(id).get("emotion", 0))
	return int(ItemsData.ITEMS[id]["emotion"])


func _spawn(resume: bool = false) -> void:
	if _tween:
		_tween.kill()
	dossier_id = -1
	is_broken = false
	_resuming = resume and Game.has_job()
	_repair_extra = 1.0
	if resume and Game.has_job():
		var job := Game.current_job
		spirit_emotion = int(job["emotion"])
		target_item = int(job["item_id"])
		dossier_id = int(job["dossier"])
		is_broken = true
	else:
		var workshop := Game.levels[Game.F_WORKSHOP] >= 1
		var nxt := DossiersData.next_undone(Game.dossiers_done)
		spirit_emotion = _pick_emotion()
		if workshop and not nxt.is_empty() and (Game.souls_since_dossier >= (Game.FIRST_DOSSIER_PITY if Game.dossiers_done.is_empty() else Game.DOSSIER_PITY) or randf() < Game.stat("rare_soul_chance")):
			dossier_id = int(nxt["id"])
			spirit_emotion = int(nxt["emotion"])
			target_item = dossier_id
			is_broken = true
		else:
			var pool := ItemsData.items_for_emotion(spirit_emotion)
			target_item = int(pool.pick_random())
			is_broken = workshop and randf() < Game.BROKEN_CHANCE

	clue_level = 0
	mistakes = 0
	patience = 0.0
	bubble_k = 0.0
	_bubble_text = ""
	_clue_text = ""
	_temp_t = 0.0
	_clue_sd = randi()
	_wait_time = 0.0
	_impatient_fired = false
	_ear_t = 0.0
	_arm_tried = false
	spirit.modulate.a = 1.0
	var look := SpiritView.dossier_look(dossier_id) if dossier_id >= 0 else {}
	if look.is_empty():
		look = {
			"body": randi() % SpiritView.BODY_COUNT,
			"eyes": randi() % SpiritView.EYE_COUNT,
			"accessory": randi() % SpiritView.ACCESSORY_COUNT,
		}
	spirit.setup(spirit_emotion, look["body"], look["eyes"], look["accessory"], randf() * 100.0)
	spirit.special = dossier_id >= 0
	spirit.position = Vector2(-300.0, SPIRIT_REST.y)
	card.emotion = spirit_emotion
	_make_lore(resume)
	_build_belt(resume and Game.has_job())

	var d := maxf(Game.spawn_delay_mult(), 0.2)
	state = State.ENTERING
	_tween = create_tween()
	_tween.tween_property(spirit, "position", SPIRIT_REST, Access.dur(0.9 * d)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if resume and Game.has_job():
		_tween.tween_callback(_enter_repairing)
	else:
		_tween.tween_callback(_arrived)


## Compose le tapis : l'objet attendu noyé parmi des intrus, de plus en plus ressemblants quand on avance.
func _build_belt(without_target: bool) -> void:
	var n := Game.belt_count()
	var decoys_needed := n - 1
	var similar: Array = []
	var others: Array = []
	for id in ItemsData.ITEMS.size():
		if id == target_item:
			continue
		# Jamais deux objets que le même indice pourrait désigner (ours et marionnette, épingle et plume…).
		if ItemsData.confusable(target_item, id):
			continue
		if _item_emotion(id) == spirit_emotion:
			similar.append(id)
		else:
			others.append(id)
	similar.shuffle()
	others.shuffle()
	var want_similar := mini(roundi(decoys_needed * Game.similar_ratio()), similar.size())
	var picked: Array = similar.slice(0, want_similar)
	var far: Array = others.slice(0, decoys_needed - picked.size())
	# Tri Magnétique : retire quelques intrus sans rapport avec l'émotion
	var removed := mini(Game.magnet_removal(decoys_needed), far.size())
	picked.append_array(far.slice(removed))
	if not without_target:
		picked.append(target_item)
	picked.shuffle()

	_belt_n = picked.size()
	var spacing := maxf(132.0, 800.0 / maxf(_belt_n, 1))
	_belt_len = _belt_n * spacing
	var offset := randf() * spacing
	for i in MAX_BELT:
		var v := belt_items[i]
		v.rotation = 0.0
		if i < _belt_n:
			v.visible = true
			v.item_id = picked[i]
			v.broken = false
			v.special = false
			v.dim = false
			_belt_x[i] = fposmod(offset + i * spacing, _belt_len) - ITEM_W * 0.5
			v.position = Vector2(_belt_x[i], -4.0)
		else:
			v.visible = false


## Génère la fiche de l'âme (ordinaire ou Dossier Prioritaire).
func _make_lore(resume: bool) -> void:
	if dossier_id >= 0:
		var d := DossiersData.by_id(dossier_id)
		lore = {
			"name": d.get("name", "?"), "age": int(d.get("age", 0)), "job": d.get("job", ""),
			"death": d.get("death", ""),
			"item_line": "Objet perdu : %s." % String(d.get("item_name", "")).to_lower(),
			"broken_line": "", "serve_line": d.get("serve_line", ""),
		}
	else:
		lore = SoulsLore.generate(spirit_emotion, target_item, randi())
	card.show_for(lore, Game.souls_served + 1, dossier_id >= 0, is_broken, resume)


func _arrived() -> void:
	state = State.WAITING
	_mutter_t = randf_range(6.0, 10.0)
	_fast_t = 0.0
	_fast_said = false
	var first_soul: bool = Game.souls_served == 0
	if first_soul:
		_say_temp(BanterData.welcome_line(), 8.0)
	else:
		_say_temp(BanterData.line("arrival", dossier_id, randi()), 3.0)
	# Scanners d'Aura : l'âme donne spontanément son indice précis, sans rien te coûter
	if randf() < Game.stat("reveal_chance"):
		_give_clue(2)


func _enter_repairing() -> void:
	if not Game.has_job():
		# la réparation s'est terminée (ou le prestige a effacé le travail) pendant l'entrée de l'âme : ne pas rester bloqué
		_serve(_repair_extra)   # bonus de la réparation terminée pendant l'entrée (1.0 si rien n'a été restauré)
		return
	state = State.REPAIRING
	clue_level = 2
	card.inspected()
	_say(_line("waiting"))


# --- Paroles de l'âme ----------------------------------------------------------

func _say(text: String, speed: float = 42.0) -> void:
	_bubble_text = text
	_bubble_typer.start(text, 0.05, speed, false)
	if Access.reduced_motion:
		bubble_k = 1.0
	elif bubble_k < 0.99:
		create_tween().tween_property(self, "bubble_k", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Réplique passagère (réaction) ; l'indice reprend ensuite sa place.
func _say_temp(text: String, secs: float) -> void:
	_temp_t = secs
	_say(text)


func _hide_bubble() -> void:
	if Access.reduced_motion:
		bubble_k = 0.0
		return
	create_tween().tween_property(self, "bubble_k", 0.0, 0.25)


func _give_clue(level: int) -> void:
	clue_level = level
	_clue_ms = Time.get_ticks_msec()
	_clue_text = ClueData.clue(target_item, level, _clue_sd + level * 977)
	_temp_t = 0.0
	_say(_clue_text)
	card.inspected()
	Audio.sfx("reveal")


func _on_spirit_pressed() -> void:
	if state != State.WAITING:
		# retour léger : un petit son doux, et un sursaut seulement si l'âme est posée (pas pendant son entrée/sortie)
		var t_ms := Time.get_ticks_msec()
		if t_ms - _nudge_ms >= 700:
			_nudge_ms = t_ms
			Audio.sfx("hover")
			if state == State.REPAIRING:
				_shake(spirit, SPIRIT_REST.x)
		return
	# trop de clics trop vite : il a des chatouilles
	var now := Time.get_ticks_msec() / 1000.0
	_click_times.append(now)
	while not _click_times.is_empty() and now - _click_times[0] > 2.5:
		_click_times.pop_front()
	if _click_times.size() >= 7:
		_click_times.clear()
		Audio.sfx("giggle")
		Game.tickles += 1
		_say_temp(BanterData.line("tickle", dossier_id, randi()), 3.0)
		return
	if clue_level == 0:
		_give_clue(1)
	elif clue_level == 1:
		if Time.get_ticks_msec() - _clue_ms < 500:
			return   # double clic accidentel : l'indice vague n'a pas pu être lu, on ne facture pas l'insistance
		# insister coûte de la patience : l'âme s'agace d'avoir à se répéter
		_wait_time += PATIENCE_TIME * INSIST_PENALTY * Game.stat("insist_mult")
		_give_clue(2)


# --- Choix de l'objet -----------------------------------------------------------

func _on_item_pressed(view: ItemView) -> void:
	if state != State.WAITING:
		return
	if clue_level == 0:
		_shake(spirit, SPIRIT_REST.x)
		Audio.sfx("error")
		_say_temp(String(NO_CLUE_LINES.pick_random()), 2.6)
		return
	if view.item_id != target_item:
		if view.flash > 0.0:
			return   # même mauvais objet cliqué deux fois de suite (double clic) : une seule erreur
		mistakes += 1
		Game.mistakes_total += 1
		_wait_time += PATIENCE_TIME * WRONG_PENALTY
		Game.combo = 0
		Game.combo_timer = 0.0
		_wiggle(view)
		Audio.sfx("error")
		Game.fire("first_wrong")
		_say_temp(_line("wrong"), 3.2)
		return
	if is_broken and Game.levels[Game.F_WORKSHOP] >= 1:
		_break_and_send(view)
	else:
		_serve(1.0, _arm_grabbing)


## L'objet attendu se brise dans les mains du guichetier (rien ne le signalait sur le tapis).
func _break_and_send(view: ItemView) -> void:
	state = State.REPAIRING
	view.broken = true
	Audio.sfx("piece")
	_float_text("Il se brise !", Vector2(BELT_INNER.position.x + view.position.x, 500.0))
	if _break_tw:
		_break_tw.kill()
	_break_tw = create_tween()
	_break_tw.tween_interval(0.8)
	_break_tw.tween_callback(func() -> void:
		view.visible = false
		_send_to_workshop())


func _send_to_workshop() -> void:
	var fragments := randi_range(3, 5)
	Audio.sfx("pneu")
	Game.start_job(target_item, fragments, spirit_emotion, dossier_id)
	_clue_text = ""
	_temp_t = 0.0
	_say(_line("waiting"))
	_float_text("Envoyé à l'Atelier", spirit.position + Vector2(40.0, 40.0))
	job_sent.emit()


## Prestige / cycle cosmique : l'Atelier disparaît avec son objet en cours. L'âme qui attendait la réparation repart,
## et un nouveau fantôme arrive (sinon le comptoir resterait bloqué en réparation, sans aucune réplique).
func _on_job_cancelled() -> void:
	if _break_tw:
		_break_tw.kill()
	if state == State.REPAIRING or (state == State.ENTERING and _resuming):
		_clue_text = ""
		_temp_t = 0.0
		_spawn()


func _on_repair_finished(job: Dictionary, _summary: Dictionary) -> void:
	var extra := 1.0 + 0.5 * int(job["fragments"])
	if int(job["dossier"]) >= 0:
		extra *= 2.0
	if state == State.ENTERING and _resuming:
		_repair_extra = extra   # réparation finie pendant l'entrée de l'âme : _enter_repairing servira avec ce bonus
		return
	if state != State.REPAIRING:
		return
	_serve(extra)


func _serve(extra: float, by_arm: bool = false) -> void:
	state = State.LEAVING
	var reward := Game.serve_soul({
		"emotion": spirit_emotion, "impatient": patience >= 1.0, "extra": extra, "mistakes": mistakes,
	})
	spirit.happy = true
	card.served()
	Game.log_soul({
		"name": lore.get("name", "?"), "job": lore.get("job", ""), "age": lore.get("age", 0),
		"death": lore.get("death", ""), "serve_line": lore.get("serve_line", ""), "dossier": dossier_id >= 0,
	})
	Audio.sfx("pick")
	Audio.sfx("stamp")
	if Game.chain >= 1:
		Audio.sfx("fusion")
	_float_text("+%s Éclats d'Éther" % reward.format(), spirit.position + Vector2(130.0, 40.0))
	_clue_text = ""
	_temp_t = 0.0
	var quick := mistakes == 0 and _wait_time < 10.0 and randf() < 0.35
	if by_arm:
		_say(BanterData.line("grab", dossier_id, randi()))
		get_tree().create_timer(1.3).timeout.connect(func() -> void:
			if state == State.LEAVING:
				_say(_line("thanks")))
	else:
		_say(BanterData.line("praise", dossier_id, randi()) if quick else _line("thanks"))
	_leave(1.6)


func _grind() -> void:
	state = State.LEAVING
	var gain := Game.grind_soul()
	_float_text("+%s Poussière de nostalgie" % gain.format(), spirit.position + Vector2(130.0, 40.0))
	_clue_text = ""
	_hide_bubble()
	_leave(0.2)


func _leave(pause: float) -> void:
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	_tween = create_tween()
	_tween.tween_interval(pause * d)
	_tween.tween_callback(_hide_bubble)
	_tween.tween_property(spirit, "position", SPIRIT_REST + Vector2(170.0, -140.0), Access.dur(0.9 * d)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(spirit, "modulate:a", 0.0, Access.dur(0.9 * d))
	_tween.tween_interval(0.35 * d + 0.6)  # laisse le temps de lire la remarque du guichetier
	_tween.tween_callback(_spawn)


func _shake(node: Control, base_x: float) -> void:
	if Access.reduced_motion:
		return
	var tw := create_tween()
	for dx: float in [10.0, -10.0, 6.0, -6.0, 0.0]:
		tw.tween_property(node, "position:x", base_x + dx, 0.05)


## Le mauvais objet rougit un instant (les objets ne bougent jamais d'eux-mêmes) : flash dessiné par l'ItemView.
func _wiggle(node: ItemView) -> void:
	var tw := create_tween()
	tw.tween_property(node, "flash", 1.0, 0.08)
	tw.tween_property(node, "flash", 0.0, 0.45)


func _float_text(s: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = s
	label.position = pos
	label.z_index = 10
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", Ui.body)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Sketch.INK)
	label.add_theme_color_override("font_outline_color", Sketch.CREAM)
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	var tw := create_tween()
	if not Access.reduced_motion:
		tw.tween_property(label, "position:y", pos.y - 70.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.tween_callback(label.queue_free)


# --- Dessin -----------------------------------------------------------------------

func _draw() -> void:
	_draw_bubble()


## Décor fixe (dessiné une seule fois) : bureau, tapis, boîtier du bouton.
func _paint_static(ci: CanvasItem) -> void:
	Sketch.rrect(ci, Rect2(40.0, 430.0, 800.0, 112.0), 14.0, Sketch.WOOD, Sketch.INK, 3.0, 21.0)
	Sketch.rrect(ci, Rect2(30.0, 418.0, 820.0, 26.0), 10.0, Sketch.WOOD_LIGHT, Sketch.INK, 3.0, 22.0)
	# veinage du bois
	for k in 7:
		var y := 452.0 + k * 11.0
		Sketch.line(ci, Vector2(64.0 + Sketch.noise(3.0, k) * 18.0, y), Vector2(816.0 - Sketch.noise(4.0, k) * 22.0, y + Sketch.noise(5.0, k) * 3.0), Color(Sketch.WOOD_DARK, 0.30), 1.4, 30.0 + k, 1.6)
	Sketch.rrect(ci, Rect2(340.0, 484.0, 200.0, 42.0), 8.0, Sketch.CREAM, Sketch.INK, 2.5, 23.0)
	Sketch.title(ci, "GUICHET 404", Vector2(340.0, 512.0), 21, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, 200.0)
	# tampon et encreur
	Sketch.rrect(ci, Rect2(640.0, 410.0, 74.0, 14.0), 5.0, Sketch.STONE.darkened(0.15), Sketch.INK, 2.2, 24.0)
	Sketch.rrect(ci, Rect2(744.0, 380.0, 26.0, 40.0), 8.0, Sketch.WOOD_DARK, Sketch.INK, 2.2, 25.0)
	Sketch.rrect(ci, Rect2(732.0, 412.0, 50.0, 12.0), 4.0, Sketch.ACCENT.lerp(Sketch.INK, 0.2), Sketch.INK, 2.2, 26.0)
	# tapis : cadre, piste, boîtier du moteur
	Sketch.rrect(ci, BELT, 22.0, Sketch.STONE, Sketch.INK, 3.0, 11.0)
	Sketch.rrect(ci, BELT_INNER, 14.0, Sketch.STONE.darkened(0.12), Sketch.INK, 1.5, 12.0)
	Sketch.rrect(ci, HOUSING, 16.0, Sketch.STONE.darkened(0.06), Sketch.INK, 2.4, 13.0)
	for k in 4:
		var by := HOUSING.position.y + 14.0 + k * 36.0
		for sx in [HOUSING.position.x + 12.0, HOUSING.end.x - 12.0]:
			ci.draw_circle(Vector2(sx, by), 2.4, Color(Sketch.INK, 0.55))


## Éléments animés (peu de formes) : bouton, pointillés du tapis, bras, tampons d'état, consigne.
func _paint_dynamic(ci: CanvasItem) -> void:
	var holding := _is_holding()
	var c := BUTTON_CENTER + Vector2(0.0, 4.0 if holding else 0.0)
	Sketch.circle(ci, BUTTON_CENTER + Vector2(0.0, 6.0), BUTTON_RADIUS + 2.0, Color(Sketch.INK, 0.35), Sketch.CLEAR, 0.0, 41.0)
	var face := Sketch.ACCENT.lerp(Sketch.CREAM, 0.55 if holding else 0.25)
	Sketch.circle(ci, c, BUTTON_RADIUS, face, Sketch.INK, 3.0, 42.0)
	# flèche « avancer » (vers la gauche : les objets défilent vers le moteur)
	var arrow := PackedVector2Array([c + Vector2(-18.0, 0.0), c + Vector2(2.0, -14.0), c + Vector2(2.0, -5.0), c + Vector2(18.0, -5.0), c + Vector2(18.0, 5.0), c + Vector2(2.0, 5.0), c + Vector2(2.0, 14.0)])
	ci.draw_colored_polygon(arrow, Color(Sketch.INK, 0.8))
	# jauge de vitesse
	var frac := clampf(_belt_v / maxf(Game.belt_max_speed(), 1.0), 0.0, 1.0)
	ci.draw_rect(Rect2(HOUSING.position.x + 14.0, HOUSING.position.y + 8.0, HOUSING.size.x - 28.0, 6.0), Color(Sketch.INK, 0.25))
	ci.draw_rect(Rect2(HOUSING.position.x + 14.0, HOUSING.position.y + 8.0, (HOUSING.size.x - 28.0) * frac, 6.0), Sketch.ACCENT)

	# pointillés qui défilent avec le tapis
	var dash := Color(Sketch.INK, 0.35)
	var x0 := BELT_INNER.position.x
	for i in 20:
		var x := x0 + i * 40.0 + _belt_phase
		if x >= x0 and x + 16.0 <= BELT_INNER.end.x:
			ci.draw_line(Vector2(x, 572.0), Vector2(x + 16.0, 572.0), dash, 3.0, true)
			ci.draw_line(Vector2(x, 674.0), Vector2(x + 16.0, 674.0), dash, 3.0, true)

	_paint_arm(ci)
	_paint_status(ci)
	_paint_guidance(ci)


## Étiquette « Avancer » sous le bouton rond, et consigne des trois premières âmes (quoi faire maintenant).
## Sans cela, la première minute n'explique ni qu'il faut cliquer sur l'âme, ni que le tapis ne bouge qu'en tenant le bouton.
func _paint_guidance(ci: CanvasItem) -> void:
	Sketch.rrect(ci, AVANCER_PLAQUE, 5.0, Access.paper(Sketch.CREAM), Sketch.INK_SOFT, Access.line_w(1.4), 33.0, false)
	Sketch.text_fit(ci, "Avancer", AVANCER_PLAQUE.get_center().x, AVANCER_PLAQUE.end.y - 5.0, 16, AVANCER_PLAQUE.size.x - 10.0, Access.text_col(Sketch.INK))
	var hint := _hint_text()
	if hint == "":
		return
	var inner := HINT_MAX_W - 24.0
	var fs := Sketch.fit_size(Ui.body, hint, HINT_FS, inner)
	var w := Ui.body.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24.0
	var r := Rect2(217.0 + (HINT_MAX_W - w) * 0.5, 388.0, w, 28.0)
	Sketch.rrect(ci, r, 8.0, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.0), 34.0, false)
	Sketch.text(ci, hint, Vector2(r.position.x + 12.0, 408.0), fs, Access.text_col(Sketch.INK))


## Texte de la consigne selon l'avancée de la première minute (vide dès la 4e âme servie).
func _hint_text() -> String:
	if Game.souls_served >= 3 or state != State.WAITING:
		return ""
	if clue_level == 0:
		return "Clique sur l'âme pour l'écouter."
	if not _moved_once:
		return "Tiens le bouton rond (ou Espace) : le tapis défile."
	return "Clique sur l'objet qu'elle décrit."


## Les objets de bureau achetés : plante, tasse qui fume, chat qui respire.
func _paint_decor(ci: CanvasItem) -> void:
	var t := 0.0 if Access.reduced_motion else Time.get_ticks_msec() / 1000.0
	if Game.equip_level("plante") > 0:
		var sway := sin(t * 1.1) * 2.5
		for k in 4:
			var ang := -0.9 + k * 0.6 + sway * 0.03
			var leaf := Transform2D(ang, Vector2(84.0, 398.0)) * Sketch.ellipse_pts(Vector2(0.0, -15.0), 5.5, 15.0, 10)
			Sketch.shape(ci, leaf, Sketch.SAGE.darkened(0.05 * k), Sketch.INK, 1.8, 50.0 + k, 0.3)
		Sketch.rrect(ci, Rect2(70.0, 396.0, 28.0, 24.0), 5.0, Sketch.WOOD_DARK.lightened(0.1), Sketch.INK, 2.0, 55.0)
	if Game.equip_level("mug") > 0:
		Sketch.rrect(ci, Rect2(792.0, 398.0, 26.0, 22.0), 6.0, Sketch.CREAM, Sketch.INK, 2.0, 56.0)
		ci.draw_arc(Vector2(819.0, 409.0), 6.0, -1.3, 1.3, 8, Color(Sketch.INK, 0.8), 2.4, true)
		for k in 3:
			var pts := PackedVector2Array()
			for s in 7:
				var yy := 392.0 - s * 6.0
				pts.append(Vector2(800.0 + k * 7.0 + sin(t * 1.6 + s * 0.8 + k) * 2.4, yy))
			ci.draw_polyline(pts, Color(1.0, 1.0, 0.96, 0.4 - k * 0.07), 2.0, true)
	if Game.equip_level("chat") > 0:
		var breathe := 1.0 + 0.045 * sin(t * 1.5)
		var squish := 1.0 - 0.18 * _cat_squish
		var body := Sketch.ellipse_pts(Vector2(150.0, 402.0 + (1.0 - squish) * 20.0), 40.0 * (2.0 - squish), 19.0 * breathe * squish, 18)
		Sketch.shape(ci, body, Sketch.WOOD.darkened(0.1).lerp(Sketch.STONE, 0.4), Sketch.INK, 2.2, 60.0, 0.4)
		Sketch.shape(ci, Sketch.ellipse_pts(Vector2(118.0, 392.0 + (1.0 - squish) * 14.0), 14.0, 12.0, 12), Sketch.WOOD.darkened(0.1).lerp(Sketch.STONE, 0.4), Sketch.INK, 2.0, 61.0, 0.3)
		for ex in [-8.0, 8.0]:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(118.0 + ex - 5.0, 384.0), Vector2(118.0 + ex, 372.0), Vector2(118.0 + ex + 5.0, 384.0)]), Sketch.WOOD.darkened(0.2).lerp(Sketch.STONE, 0.4))
		ci.draw_arc(Vector2(114.0, 392.0), 3.0, 0.1, PI - 0.1, 6, Color(Sketch.INK, 0.8), 1.8, true)
		ci.draw_arc(Vector2(124.0, 392.0), 3.0, 0.1, PI - 0.1, 6, Color(Sketch.INK, 0.8), 1.8, true)
		ci.draw_polyline(PackedVector2Array([Vector2(188.0, 408.0), Vector2(204.0, 404.0 + sin(t * 1.2) * 3.0), Vector2(212.0, 392.0)]), Color(Sketch.INK, 0.7), 4.0, true)


func _paint_arm(ci: CanvasItem) -> void:
	if Game.arm_accuracy() <= 0.0:
		return
	# rail fixé sous le bureau, bras qui descend pour attraper l'objet
	ci.draw_line(Vector2(ZONE_X - 36.0, 543.0), Vector2(ZONE_X + 36.0, 543.0), Color(Sketch.INK, 0.8), 4.0, true)
	var drop := 8.0 + 22.0 * _arm_drop
	ci.draw_line(Vector2(ZONE_X, 543.0), Vector2(ZONE_X, 543.0 + drop), Color(Sketch.INK, 0.85), 4.0, true)
	var claw_y := 543.0 + drop
	ci.draw_polyline(PackedVector2Array([Vector2(ZONE_X - 12.0, claw_y + 12.0), Vector2(ZONE_X - 7.0, claw_y), Vector2(ZONE_X + 7.0, claw_y), Vector2(ZONE_X + 12.0, claw_y + 12.0)]), Color(Sketch.INK, 0.9), 3.5, true)
	# repère de la zone de saisie sur le tapis
	ci.draw_line(Vector2(ZONE_X - ZONE_HALF, 676.0), Vector2(ZONE_X - ZONE_HALF, 682.0), Color(Sketch.ACCENT, 0.7), 2.0, true)
	ci.draw_line(Vector2(ZONE_X + ZONE_HALF, 676.0), Vector2(ZONE_X + ZONE_HALF, 682.0), Color(Sketch.ACCENT, 0.7), 2.0, true)


## La bulle de l'âme : son texte s'écrit à mesure qu'elle parle. Elle se place sous le mot de service s'il y en a un.
func _draw_bubble() -> void:
	if bubble_k <= 0.02 or _bubble_text == "":
		return
	var inner := BUBBLE_W - 28.0
	var lines := Typewriter.wrap(Ui.body, _bubble_text, 18, inner)
	var h := 26.0 + lines.size() * 22.0 + 12.0
	var k := bubble_k
	var by := _bubble_y
	var rect := Rect2(BUBBLE_X, by, BUBBLE_W, h)
	draw_circle(Vector2(BUBBLE_X - 12.0, by + h * 0.6 + 16.0), 6.0 * k, Access.paper(Sketch.CREAM))
	draw_circle(Vector2(BUBBLE_X - 23.0, by + h * 0.6 + 30.0), 4.0 * k, Access.paper(Sketch.CREAM))
	var c := rect.get_center()
	Sketch.rrect(self, Rect2(c - rect.size * 0.5 * k, rect.size * k), 16.0 * k, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.6), 31.0)
	if k < 0.9:
		return
	var left := _bubble_typer.shown
	var y := by + 28.0
	for ln: String in lines:
		if left > 0:
			draw_string(Ui.body, Vector2(BUBBLE_X + 14.0, y), ln.substr(0, left), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Access.text_col(Sketch.INK))
		left -= ln.length() + 1
		y += 22.0


## Tampon avec un léger contour clair (plus de plaquette : le contour garde le texte lisible sur le bois).
func _plaque_stamp(ci: CanvasItem, text: String, center: Vector2, fs: int, col: Color, angle: float) -> void:
	var w := Ui.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
	ci.draw_set_transform(center, angle, Vector2.ONE)
	ci.draw_string_outline(Ui.title, Vector2(-w * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 5, Access.paper(Sketch.CREAM))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Sketch.stamp(ci, text, center, fs, col, angle)


## Rectangle (approximatif, non tourné) occupé par un tampon sur plaquette.
static func stamp_rect(text: String, center: Vector2, fs: int) -> Rect2:
	var w := Ui.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 26.0
	var h := fs + 18.0
	return Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h))


const COMBO_POS := Vector2(200.0, 468.0)
const CHAIN_POS := Vector2(200.0, 510.0)
const BUFF_POS := Vector2(690.0, 468.0)
const MARKET_RECT := Rect2(556.0, 490.0, 196.0, 50.0)
const EMOTION_INITIALS := ["J", "R", "F", "E"]


## Tampons d'état sur la face du bureau : rythme, affinité, bonus de restauration, bourse.
func _paint_status(ci: CanvasItem) -> void:
	if Game.combo > 1:
		_plaque_stamp(ci, "Rythme ×%d" % Game.combo, COMBO_POS, 20, Sketch.ACCENT.darkened(0.3), -0.04)
	if Game.chain >= 1:
		_plaque_stamp(ci, "Affinité ×%.1f" % (1.0 + 0.5 * Game.chain), CHAIN_POS, 20, Sketch.STAMP.darkened(0.4), 0.03)
	if Game.buff_left > 0.0:
		_plaque_stamp(ci, "Restauré ×%d  %ds" % [int(Game.buff_mult_val), ceili(Game.buff_left)], BUFF_POS, 18, Sketch.ACCENT.darkened(0.3), 0.03)
	if Game.levels[Game.F_MARKET] >= 1:
		var m := MARKET_RECT
		Sketch.rrect(ci, m, 8.0, Access.paper(Sketch.CREAM), Sketch.INK_SOFT, Access.line_w(1.6), 30.0, false)
		Sketch.text(ci, "Bourse", Vector2(m.position.x + 8.0, m.position.y + 30.0), 16, Access.text_col(Sketch.INK))
		for e in 4:
			var v := Game.market_mult(e)
			var bh := clampf(6.0 + (v - 0.5) * 18.0, 6.0, 24.0)
			var col: Color = ItemsData.EMOTIONS[e]["color"]
			var bx := m.position.x + 78.0 + e * 28.0
			var r := Rect2(bx, m.position.y + 28.0 - bh, 18.0, bh)
			ci.draw_rect(r, col)
			ci.draw_rect(r, Sketch.INK, false, 1.5)
			# initiale sous la barre : la couleur ne porte jamais seule l'information (Joie, Regret, Fierté, Espoir)
			Sketch.text(ci, String(EMOTION_INITIALS[e]), Vector2(bx - 3.0, m.position.y + 44.0), 15, Access.text_col(Sketch.INK), HORIZONTAL_ALIGNMENT_CENTER, 24.0)
