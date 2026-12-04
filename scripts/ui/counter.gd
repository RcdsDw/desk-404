class_name Counter
extends Control
## Le guichet : une âme à la fois. On l'inspecte (clic), puis on lui rend son objet sur le tapis.
## Un objet brisé part à l'Atelier ; l'âme patiente (sans s'impatienter) jusqu'à la réparation.

signal job_sent

enum State { ENTERING, WAITING, REPAIRING, LEAVING }

const PATIENCE_TIME := 18.0
const GRIND_TIME := 10.0
const SPIRIT_REST := Vector2(310.0, 95.0)
const BUBBLE_CENTER := Vector2(680.0, 165.0)
const BELT := Rect2(40.0, 548.0, 800.0, 150.0)
const BELT_CENTERS := [155.0, 345.0, 535.0, 725.0]

var spirit: SpiritView
var bubble_item: ItemView
var card: SoulCard
var lore: Dictionary = {}
var belt_items: Array[ItemView] = []
var state: State = State.LEAVING
var target_item: int = 0
var dossier_id: int = -1
var is_broken: bool = false
var spirit_emotion: int = 0
var revealed: bool = false
var patience: float = 0.0
var bubble_k: float = 0.0

var _wait_time: float = 0.0
var _impatient_fired: bool = false
var _auto_t: float = 0.0
var _belt_phase: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	spirit = SpiritView.new()
	add_child(spirit)
	spirit.pressed.connect(_on_spirit_pressed)

	card = SoulCard.new()
	card.position = Vector2(24.0, 170.0)
	add_child(card)

	bubble_item = ItemView.new()
	bubble_item.show_label = false
	bubble_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_item.pivot_offset = Vector2(60.0, 58.0)
	bubble_item.position = BUBBLE_CENTER - Vector2(60.0, 58.0)
	bubble_item.visible = false
	add_child(bubble_item)

	for i in 4:
		var v := ItemView.new()
		v.position = Vector2(BELT_CENTERS[i] - 60.0, 548.0)
		v.pressed.connect(_on_item_pressed.bind(v))
		add_child(v)
		belt_items.append(v)

	Game.repair_finished.connect(_on_repair_finished)
	_spawn(Game.has_job())


func _process(delta: float) -> void:
	_belt_phase = fmod(_belt_phase + delta * 30.0, 40.0)
	if state == State.WAITING:
		_wait_time += delta
		var grace := Game.stat("patience_grace")
		patience = clampf((_wait_time - grace) / PATIENCE_TIME, 0.0, 1.0)
		spirit.patience = patience
		if patience >= 1.0 and not _impatient_fired:
			_impatient_fired = true
			Game.fire("first_impatient")
		_tick_automation(delta)
	bubble_item.scale = Vector2.ONE * bubble_k
	bubble_item.visible = bubble_k > 0.02
	queue_redraw()


func _tick_automation(delta: float) -> void:
	# Flux Tendu : une âme non servie est broyée en poussière de nostalgie
	if Game.stat("grind_unclaimed") > 0.0 and _wait_time >= GRIND_TIME + Game.stat("patience_grace"):
		_grind()
		return
	# Bras mécaniques : rendent l'objet tout seuls
	var level := Game.stat("auto_pick_level")
	if level > 0.0:
		_auto_t += delta
		if _auto_t >= maxf(2.0, 12.0 - level):
			_auto_t = -9999.0
			if not revealed:
				_on_spirit_pressed()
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
		if workshop and not nxt.is_empty() and randf() < Game.stat("rare_soul_chance"):
			dossier_id = int(nxt["id"])
			spirit_emotion = int(nxt["emotion"])
			target_item = dossier_id
			is_broken = true
		else:
			var pool := ItemsData.items_for_emotion(spirit_emotion)
			target_item = int(pool.pick_random())
			is_broken = workshop and randf() < Game.BROKEN_CHANCE

	revealed = false
	patience = 0.0
	bubble_k = 0.0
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
	_make_lore(resume)
	spirit.position = Vector2(-300.0, SPIRIT_REST.y)

	var ids: Array = [target_item]
	var others: Array = range(ItemsData.ITEMS.size())
	others.erase(target_item)
	others.shuffle()
	ids.append_array(others.slice(0, 3))
	ids.shuffle()
	var sorting := Game.levels[Game.F_SORT] >= 1  # Tri Magnétique : les objets hors-émotion s'estompent
	for i in 4:
		var v := belt_items[i]
		var id: int = ids[i]
		v.visible = true
		v.item_id = id
		v.dim = sorting and _item_emotion(id) != spirit_emotion
		v.broken = is_broken and id == target_item
		v.special = dossier_id >= 0 and id == target_item
		v.position.x = BELT_CENTERS[i] - 60.0

	var d := maxf(Game.spawn_delay_mult(), 0.2)
	_tween = create_tween()
	_tween.tween_property(spirit, "position", SPIRIT_REST, 0.9 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if resume and Game.has_job():
		state = State.ENTERING
		_tween.tween_callback(_enter_repairing)
		return
	state = State.ENTERING
	_tween.tween_callback(_arrived)


## Génère la fiche de l'âme (ordinaire ou Dossier Prioritaire) et l'affiche sur la fiche du guichet.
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
	if randf() < Game.stat("reveal_chance"):
		_on_spirit_pressed()


func _enter_repairing() -> void:
	state = State.REPAIRING
	revealed = true
	card.inspected()
	bubble_item.item_id = target_item
	bubble_item.broken = true
	_pop_bubble()
	for v in belt_items:
		if v.item_id == target_item:
			v.visible = false


func _pop_bubble() -> void:
	var tw := create_tween()
	tw.tween_property(self, "bubble_k", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_spirit_pressed() -> void:
	if state != State.WAITING or revealed:
		return
	revealed = true
	card.inspected()
	bubble_item.item_id = target_item
	bubble_item.broken = is_broken
	bubble_item.special = dossier_id >= 0
	Audio.sfx("reveal")
	_pop_bubble()


func _on_item_pressed(view: ItemView) -> void:
	if state != State.WAITING:
		return
	if not revealed:
		_shake(spirit, SPIRIT_REST.x)
		Audio.sfx("error")
		return
	if view.item_id != target_item:
		_shake(view, view.position.x)
		Audio.sfx("error")
		Game.fire("first_wrong")
		return
	if is_broken:
		_send_to_workshop(view)
	else:
		_serve(1.0)


func _send_to_workshop(view: ItemView) -> void:
	state = State.REPAIRING
	view.visible = false
	var fragments := randi_range(3, 5)
	Audio.sfx("pneu")
	Game.start_job(target_item, fragments, spirit_emotion, dossier_id)
	_float_text("Envoyé à l'Atelier", spirit.position + Vector2(40.0, 40.0))
	job_sent.emit()


func _on_repair_finished(job: Dictionary, _summary: Dictionary) -> void:
	if state != State.REPAIRING:
		return
	var extra := 1.0 + 0.5 * int(job["fragments"])
	if int(job["dossier"]) >= 0:
		extra *= 2.0
	bubble_item.broken = false
	_serve(extra)


func _serve(extra: float) -> void:
	state = State.LEAVING
	var reward := Game.serve_soul({
		"emotion": spirit_emotion, "impatient": patience >= 1.0, "extra": extra,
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
	_leave(0.7)


func _grind() -> void:
	state = State.LEAVING
	var gain := Game.grind_soul()
	_float_text("+%s PN" % gain.format(), spirit.position + Vector2(130.0, 40.0))
	_leave(0.2)


func _leave(pause: float) -> void:
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var tw := create_tween()
	tw.tween_property(self, "bubble_k", 0.0, 0.25)
	_tween = create_tween()
	_tween.tween_interval(pause * d)
	_tween.tween_property(spirit, "position", SPIRIT_REST + Vector2(170.0, -140.0), 0.9 * d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(spirit, "modulate:a", 0.0, 0.9 * d)
	_tween.tween_interval(0.35 * d + 0.6)  # laisse le temps de lire la remarque du guichetier
	_tween.tween_callback(_spawn)


func _shake(node: Control, base_x: float) -> void:
	var tw := create_tween()
	for dx: float in [10.0, -10.0, 6.0, -6.0, 0.0]:
		tw.tween_property(node, "position:x", base_x + dx, 0.05)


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
		hint = "Clique sur l'âme pour l'inspecter" if not revealed else "Trouve son objet sur le tapis"
		if revealed and is_broken:
			hint = "Objet brisé : envoie-le à l'Atelier"
	elif state == State.REPAIRING:
		hint = "L'âme patiente pendant la réparation…"
	if hint != "":
		Sketch.text(self, hint, Vector2(240.0, 408.0), 22, Color(Sketch.INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 400.0)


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
	Sketch.rrect(self, Rect2(56.0, 562.0, 768.0, 122.0), 16.0, Sketch.STONE.darkened(0.12), Sketch.INK, 1.5, 12.0)
	var dash := Color(Sketch.INK, 0.35)
	for i in 22:
		var x := 56.0 + i * 40.0 + _belt_phase
		if x >= 56.0 and x + 16.0 <= 824.0:
			draw_line(Vector2(x, 572.0), Vector2(x + 16.0, 572.0), dash, 3.0, true)
			draw_line(Vector2(x, 674.0), Vector2(x + 16.0, 674.0), dash, 3.0, true)


func _draw_bubble() -> void:
	if bubble_k <= 0.02:
		return
	var k := bubble_k
	draw_circle(Vector2(590.0, 245.0), 6.0 * k, Sketch.CREAM)
	draw_circle(Vector2(616.0, 222.0), 10.0 * k, Sketch.CREAM)
	Sketch.shape(self, Sketch.ellipse_pts(BUBBLE_CENTER, 92.0 * k, 78.0 * k, 26), Sketch.CREAM, Sketch.INK, 2.6, 31.0)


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
