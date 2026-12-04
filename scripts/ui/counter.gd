class_name Counter
extends Control
## Le guichet : une âme à la fois. Elle décrit l'objet qu'elle a perdu (indices, pas d'image) ;
## le guichetier le retrouve sur un tapis roulant qui défile. Un objet brisé part à l'Atelier.

signal job_sent

enum State { ENTERING, WAITING, REPAIRING, LEAVING }

const PATIENCE_TIME := 30.0
const GRIND_TIME := 16.0
const WRONG_PENALTY := 0.12      # part de la patience perdue à chaque mauvais objet
const INSIST_PENALTY := 0.15     # part de la patience perdue pour obtenir l'indice précis
const SPIRIT_REST := Vector2(310.0, 95.0)
const BELT := Rect2(40.0, 548.0, 800.0, 150.0)
const BELT_INNER := Rect2(56.0, 562.0, 768.0, 122.0)
const ITEM_W := 120.0
const MAX_BELT := 12
const BUBBLE_X := 578.0
const BUBBLE_Y := 112.0
const BUBBLE_W := 236.0
const NO_CLUE_LINES := [
	"Laissez-moi vous expliquer, d'abord.",
	"Vous ne savez même pas ce que je cherche.",
	"Écoutez-moi avant de fouiller dans mes affaires.",
]

var spirit: SpiritView
var card: SoulCard
var belt_clip: Control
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
var _auto_t: float = 0.0
var _belt_x := PackedFloat32Array()
var _belt_n: int = 0
var _belt_len: float = 900.0
var _belt_speed: float = 40.0
var _belt_phase: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_typer.silent = true

	spirit = SpiritView.new()
	add_child(spirit)
	spirit.pressed.connect(_on_spirit_pressed)

	card = SoulCard.new()
	card.position = Vector2(24.0, 170.0)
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
		v.pivot_offset = Vector2(60.0, 58.0)
		v.pressed.connect(_on_item_pressed.bind(v))
		belt_clip.add_child(v)
		belt_items.append(v)

	Game.repair_finished.connect(_on_repair_finished)
	_spawn(Game.has_job())


func _process(delta: float) -> void:
	_belt_phase = fposmod(_belt_phase - _belt_speed * delta, 40.0)
	_move_belt(delta)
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
			_say_temp(ClueData.impatient_line(randi()), 4.0)
		_tick_automation(delta)
	queue_redraw()


func _move_belt(delta: float) -> void:
	for i in _belt_n:
		var x := _belt_x[i] - _belt_speed * delta
		if x < -ITEM_W:
			x += _belt_len
		_belt_x[i] = x
		belt_items[i].position = Vector2(x, -4.0)


func _tick_automation(delta: float) -> void:
	# Flux Tendu : une âme non servie est broyée en poussière de nostalgie
	if Game.stat("grind_unclaimed") > 0.0 and _wait_time >= GRIND_TIME + Game.stat("patience_grace"):
		_grind()
		return
	# Bras mécaniques : attrapent l'objet tout seuls, mais lentement
	var level := Game.stat("auto_pick_level")
	if level > 0.0:
		_auto_t += delta
		if _auto_t >= maxf(4.0, 22.0 - 1.6 * level):
			_auto_t = -9999.0
			if clue_level == 0:
				_give_clue(1)
			for v in belt_items:
				if v.visible and v.item_id == target_item:
					_on_item_pressed(v)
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
		if workshop and not nxt.is_empty() and (Game.souls_since_dossier >= Game.DOSSIER_PITY or randf() < Game.stat("rare_soul_chance")):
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
	_auto_t = 0.0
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
	_make_lore(resume)
	_build_belt(resume and Game.has_job())

	var d := maxf(Game.spawn_delay_mult(), 0.2)
	state = State.ENTERING
	_tween = create_tween()
	_tween.tween_property(spirit, "position", SPIRIT_REST, 0.9 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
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
	var spacing := maxf(132.0, 900.0 / maxf(_belt_n, 1))
	_belt_len = _belt_n * spacing
	_belt_speed = Game.belt_speed()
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
	# Scanners d'Aura : l'âme donne spontanément son indice précis, sans rien te coûter
	if randf() < Game.stat("reveal_chance"):
		_give_clue(2)


func _enter_repairing() -> void:
	state = State.REPAIRING
	clue_level = 2
	card.inspected()
	_say(ClueData.waiting_line(randi()))


# --- Paroles de l'âme ----------------------------------------------------------

func _say(text: String, speed: float = 42.0) -> void:
	_bubble_text = text
	_bubble_typer.start(text, 0.05, speed, false)
	if bubble_k < 0.99:
		create_tween().tween_property(self, "bubble_k", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Réplique passagère (réaction) ; l'indice reprend ensuite sa place.
func _say_temp(text: String, secs: float) -> void:
	_temp_t = secs
	_say(text)


func _hide_bubble() -> void:
	create_tween().tween_property(self, "bubble_k", 0.0, 0.25)


func _give_clue(level: int) -> void:
	clue_level = level
	_clue_text = ClueData.clue(target_item, level, _clue_sd + level * 977)
	_temp_t = 0.0
	_say(_clue_text)
	card.inspected()
	Audio.sfx("reveal")


func _on_spirit_pressed() -> void:
	if state != State.WAITING:
		return
	if clue_level == 0:
		_give_clue(1)
	elif clue_level == 1:
		# insister coûte de la patience : l'âme s'agace d'avoir à se répéter
		_wait_time += PATIENCE_TIME * INSIST_PENALTY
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
		mistakes += 1
		_wait_time += PATIENCE_TIME * WRONG_PENALTY
		Game.combo = 0
		Game.combo_timer = 0.0
		_wiggle(view)
		Audio.sfx("error")
		Game.fire("first_wrong")
		_say_temp(ClueData.wrong_line(randi()), 3.2)
		return
	if is_broken:
		_break_and_send(view)
	else:
		_serve(1.0)


## L'objet attendu se brise dans les mains du guichetier (rien ne le signalait sur le tapis).
func _break_and_send(view: ItemView) -> void:
	state = State.REPAIRING
	view.broken = true
	Audio.sfx("piece")
	_float_text("Il se brise !", Vector2(BELT_INNER.position.x + view.position.x, 500.0))
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void:
		view.visible = false
		_send_to_workshop())


func _send_to_workshop() -> void:
	var fragments := randi_range(3, 5)
	Audio.sfx("pneu")
	Game.start_job(target_item, fragments, spirit_emotion, dossier_id)
	_clue_text = ""
	_temp_t = 0.0
	_say(ClueData.waiting_line(randi()))
	_float_text("Envoyé à l'Atelier", spirit.position + Vector2(40.0, 40.0))
	job_sent.emit()


func _on_repair_finished(job: Dictionary, _summary: Dictionary) -> void:
	if state != State.REPAIRING:
		return
	var extra := 1.0 + 0.5 * int(job["fragments"])
	if int(job["dossier"]) >= 0:
		extra *= 2.0
	_serve(extra)


func _serve(extra: float) -> void:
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
	Audio.sfx("stamp")
	if Game.chain >= 1:
		Audio.sfx("fusion")
	_float_text("+%s EE" % reward.format(), spirit.position + Vector2(130.0, 40.0))
	_clue_text = ""
	_temp_t = 0.0
	_say(ClueData.thanks_line(randi()))
	_leave(1.5)


func _grind() -> void:
	state = State.LEAVING
	var gain := Game.grind_soul()
	_float_text("+%s PN" % gain.format(), spirit.position + Vector2(130.0, 40.0))
	_clue_text = ""
	_hide_bubble()
	_leave(0.2)


func _leave(pause: float) -> void:
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	_tween = create_tween()
	_tween.tween_interval(pause * d)
	_tween.tween_callback(_hide_bubble)
	_tween.tween_property(spirit, "position", SPIRIT_REST + Vector2(170.0, -140.0), 0.9 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(spirit, "modulate:a", 0.0, 0.9 * d)
	_tween.tween_interval(0.35 * d + 0.6)  # laisse le temps de lire la remarque du guichetier
	_tween.tween_callback(_spawn)


func _shake(node: Control, base_x: float) -> void:
	var tw := create_tween()
	for dx: float in [10.0, -10.0, 6.0, -6.0, 0.0]:
		tw.tween_property(node, "position:x", base_x + dx, 0.05)


func _wiggle(node: Control) -> void:
	var tw := create_tween()
	for a: float in [0.16, -0.16, 0.09, -0.09, 0.0]:
		tw.tween_property(node, "rotation", a, 0.05)


func _float_text(s: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = s
	label.position = pos
	label.z_index = 10
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Sketch.INK)
	label.add_theme_color_override("font_outline_color", Sketch.CREAM)
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "position:y", pos.y - 70.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.tween_callback(label.queue_free)


# --- Dessin (dessous des enfants) --------------------------------------------

func _draw() -> void:
	_draw_desk()
	_draw_belt()
	_draw_bubble()
	_draw_status()
	var hint := ""
	if state == State.WAITING:
		match clue_level:
			0:
				hint = "Clique sur l'âme : elle dira ce qu'elle cherche"
			1:
				hint = "Choisis l'objet sur le tapis, ou insiste pour un indice précis"
			_:
				hint = "Trouve l'objet sur le tapis"
	elif state == State.REPAIRING:
		hint = "L'âme patiente pendant la réparation…"
	if hint != "":
		Sketch.text(self, hint, Vector2(190.0, 408.0), 21, Color(Sketch.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 500.0)


func _draw_desk() -> void:
	Sketch.rrect(self, Rect2(40.0, 430.0, 800.0, 112.0), 14.0, Sketch.WOOD, Sketch.INK, 3.0, 21.0)
	Sketch.rrect(self, Rect2(30.0, 418.0, 820.0, 26.0), 10.0, Sketch.WOOD_LIGHT, Sketch.INK, 3.0, 22.0)
	Sketch.line(self, Vector2(60.0, 470.0), Vector2(820.0, 470.0), Color(Sketch.WOOD_DARK, 0.6), 2.0, 3.0)
	Sketch.rrect(self, Rect2(340.0, 484.0, 200.0, 42.0), 8.0, Sketch.CREAM, Sketch.INK, 2.5, 23.0)
	Sketch.title(self, "GUICHET 404", Vector2(340.0, 512.0), 21, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, 200.0)
	# tampon et encreur
	Sketch.rrect(self, Rect2(640.0, 410.0, 74.0, 14.0), 5.0, Sketch.STONE.darkened(0.15), Sketch.INK, 2.2, 24.0)
	Sketch.rrect(self, Rect2(744.0, 380.0, 26.0, 40.0), 8.0, Sketch.WOOD_DARK, Sketch.INK, 2.2, 25.0)
	Sketch.rrect(self, Rect2(732.0, 412.0, 50.0, 12.0), 4.0, Sketch.ACCENT.lerp(Sketch.INK, 0.2), Sketch.INK, 2.2, 26.0)


func _draw_belt() -> void:
	Sketch.rrect(self, BELT, 22.0, Sketch.STONE, Sketch.INK, 3.0, 11.0)
	Sketch.rrect(self, BELT_INNER, 16.0, Sketch.STONE.darkened(0.12), Sketch.INK, 1.5, 12.0)
	var dash := Color(Sketch.INK, 0.35)
	for i in 22:
		var x := 56.0 + i * 40.0 + _belt_phase
		if x >= 56.0 and x + 16.0 <= 824.0:
			draw_line(Vector2(x, 572.0), Vector2(x + 16.0, 572.0), dash, 3.0, true)
			draw_line(Vector2(x, 674.0), Vector2(x + 16.0, 674.0), dash, 3.0, true)


## La bulle de l'âme : son texte s'écrit à mesure qu'elle parle.
func _draw_bubble() -> void:
	if bubble_k <= 0.02 or _bubble_text == "":
		return
	var inner := BUBBLE_W - 28.0
	var lines := Typewriter.wrap(Ui.body, _bubble_text, 18, inner)
	var h := 26.0 + lines.size() * 22.0 + 12.0
	var k := bubble_k
	var rect := Rect2(BUBBLE_X, BUBBLE_Y, BUBBLE_W, h)
	draw_circle(Vector2(566.0, BUBBLE_Y + h * 0.6 + 16.0) , 6.0 * k, Sketch.CREAM)
	draw_circle(Vector2(555.0, BUBBLE_Y + h * 0.6 + 30.0), 4.0 * k, Sketch.CREAM)
	var c := rect.get_center()
	Sketch.rrect(self, Rect2(c - rect.size * 0.5 * k, rect.size * k), 16.0 * k, Sketch.CREAM, Sketch.INK, 2.6, 31.0)
	if k < 0.9:
		return
	var left := _bubble_typer.shown
	var y := BUBBLE_Y + 28.0
	for ln: String in lines:
		if left > 0:
			draw_string(Ui.body, Vector2(BUBBLE_X + 14.0, y), ln.substr(0, left), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Sketch.INK)
		left -= ln.length() + 1
		y += 22.0


## Tampons d'état sur la face du bureau : rythme, affinité, bonus de restauration, bourse.
func _draw_status() -> void:
	var y := 506.0
	if Game.combo > 1:
		Sketch.stamp(self, "Rythme ×%d" % Game.combo, Vector2(200.0, y), 20, Sketch.ACCENT, -0.04)
	if Game.chain >= 1:
		Sketch.stamp(self, "Affinité ×%.1f" % (1.0 + 0.5 * Game.chain), Vector2(200.0, y + (30.0 if Game.combo > 1 else 0.0) - 4.0), 20, Sketch.STAMP, 0.03)
	if Game.buff_left > 0.0:
		Sketch.stamp(self, "Restauré ×%d  %ds" % [int(Game.buff_mult_val), ceili(Game.buff_left)], Vector2(690.0, y - 20.0), 18, Sketch.ACCENT, 0.03)
	if Game.levels[Game.F_MARKET] >= 1:
		Sketch.text(self, "Bourse", Vector2(576.0, 530.0), 15, Sketch.INK_SOFT)
		for e in 4:
			var v := Game.market_mult(e)
			var h := 10.0 + (v - 0.5) * 22.0
			var col: Color = ItemsData.EMOTIONS[e]["color"]
			var r := Rect2(640.0 + e * 28.0, 530.0 - h, 18.0, h)
			draw_rect(r, col)
			draw_rect(r, Sketch.INK, false, 1.5)
