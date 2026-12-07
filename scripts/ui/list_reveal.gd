class_name ListReveal
extends RefCounted
## Apparition / disparition douce d'une ligne dans une liste défilante (immeuble, améliorations).
## Avant : `visible = true` décalait d'un coup toutes les lignes voisines (« sursaut »), et une ligne cachée
## sous la fenêtre de défilement faisait glisser ce que le joueur regardait. Maintenant la hauteur de la ligne
## grandit (ou rétrécit) en 0,25 s, et si la ligne est AU-DESSUS de ce qui est affiché, le défilement compense
## pour que le contenu visible ne bouge pas.

const SECONDS := 0.25
const SEP := 8   # séparation des VBoxContainer des listes


static func _above(c: Control, scroll: ScrollContainer, full_h: float) -> bool:
	return scroll.scroll_vertical > 0 and c.position.y + full_h * 0.5 < float(scroll.scroll_vertical)


## Décale le défilement APRÈS la mise en page de l'image (la plage du défilement a alors grandi).
static func _nudge(scroll: ScrollContainer, delta: int) -> void:
	if delta != 0:
		(func() -> void: scroll.scroll_vertical += delta).call_deferred()


## Cible d'affichage d'une ligne (vrai tant qu'elle est visible ou en train d'apparaître).
static func is_shown(c: Control) -> bool:
	return bool(c.get_meta("lr_shown", c.visible))


static func set_shown(c: Control, shown: bool, scroll: ScrollContainer = null) -> void:
	if not c.has_meta("lr_full_h"):
		c.set_meta("lr_full_h", c.custom_minimum_size.y)
		c.set_meta("lr_shown", c.visible)
	if is_shown(c) == shown:
		return
	c.set_meta("lr_shown", shown)
	var full_h: float = c.get_meta("lr_full_h")
	if c.has_meta("lr_tween"):
		var old: Tween = c.get_meta("lr_tween")
		if old != null and old.is_valid():
			old.kill()
	var instant := scroll == null or not scroll.is_visible_in_tree() or not c.is_inside_tree() or Access.reduced_motion or full_h <= 0.0
	if instant:
		if scroll != null and scroll.is_visible_in_tree() and _above(c, scroll, full_h):
			_nudge(scroll, (int(round(full_h)) + SEP) * (1 if shown else -1))
		_finish(c, shown, full_h, null)
		return
	var from: float = c.custom_minimum_size.y if c.visible else 0.0
	if shown and not c.visible:
		from = 0.0
	if not c.visible and _above(c, scroll, full_h):
		_nudge(scroll, SEP)   # une ligne visible de plus = un séparateur de plus au-dessus
	c.visible = true
	c.clip_contents = true
	c.custom_minimum_size.y = from
	var target := full_h if shown else 0.0
	var tw := c.create_tween()
	c.set_meta("lr_tween", tw)
	tw.tween_method(func(h: float) -> void: _step(c, scroll, h, full_h), from, target, Access.dur(SECONDS)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _finish(c, shown, full_h, scroll))


static func _step(c: Control, scroll: ScrollContainer, h: float, full_h: float) -> void:
	var dh := h - c.custom_minimum_size.y
	c.custom_minimum_size.y = h
	c.modulate.a = clampf(h / full_h, 0.0, 1.0)
	# ligne au-dessus de la partie affichée : le défilement suit pour que le reste ne glisse pas
	if _above(c, scroll, full_h):
		_nudge(scroll, int(round(dh)))


static func _finish(c: Control, shown: bool, full_h: float, scroll: ScrollContainer) -> void:
	if not shown and scroll != null and c.visible and _above(c, scroll, full_h):
		_nudge(scroll, -SEP)   # la ligne repliée retire aussi son séparateur
	c.visible = shown
	c.custom_minimum_size.y = full_h
	c.modulate.a = 1.0
	c.clip_contents = false
