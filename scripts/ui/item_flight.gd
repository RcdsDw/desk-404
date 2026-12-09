extends RefCounted
## L'envol d'un objet du tapis jusqu'à l'âme (don à la main ou pince) et les pièces de la prise de la pince.
## L'objet du tapis est caché aussitôt ; une copie (une ItemView, dessinée une seule fois) fait le trajet : seules sa
## position, son échelle, sa rotation et son opacité changent (transformations à la cadence d'affichage, aucun redessin).
## Préchargé par le guichet (pas de class_name).

const FLY := 0.32        # envol jusqu'à l'âme (s) : fini avant qu'elle ne s'en aille
const ARM_DOWN := 0.10   # la pince descend sur l'objet
const ARM_SHUT := 0.06   # elle se referme et serre
const ARM_UP := 0.14     # elle remonte avec l'objet
const ARM_HOLD := 0.40   # le tapis s'arrête le temps de la prise (0,3 à 0,5 s)
const SLIP_HOLD := 0.46  # objet qui glisse : prise, petite remontée, chute sur le tapis
const GROUP := "item_flight"


## Copie de l'objet `v` du tapis, posée exactement par-dessus lui, au premier plan du guichet.
static func make_copy(host: Control, v: ItemView) -> ItemView:
	var c := ItemView.new()
	c.item_id = v.item_id
	c.broken = v.broken
	c.show_label = false   # même rendu que l'objet du tapis (nom au survol seulement), sans étiquette
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.pivot_offset = Vector2(60.0, 58.0)
	c.add_to_group(GROUP)
	host.add_child(c)
	c.global_position = v.global_position
	return c


## La pince fermée, dessinée par-dessus l'objet qu'elle tient (enfant de la copie : elle monte avec lui).
static func claw_on(c: ItemView, claw_at: Vector2, tint: Color) -> TextureRect:
	var e: Dictionary = DecorData.PIECES["bras_pince_serree"]
	var head := TextureRect.new()
	head.texture = Background.tex("bras_pince_serree")
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_SCALE
	head.size = (e["rect"] as Rect2).size
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.self_modulate = tint
	c.add_child(head)
	head.position = claw_at - (e.get("origin", Vector2.ZERO) as Vector2) - c.position
	return head


## L'objet vole en arc doux jusqu'à `to` (les mains de l'âme), rapetisse et s'efface ; `k` (≤ 1) raccourcit l'envol quand
## les âmes s'enchaînent vite. Mouvements réduits : envol direct (l'objet est aussitôt chez l'âme et s'efface).
static func fly(c: ItemView, to: Vector2, k: float) -> void:
	var tw := c.create_tween()
	var dest := to - c.pivot_offset
	if Access.reduced_motion:
		c.position = dest
		c.scale = Vector2(0.7, 0.7)
		tw.tween_property(c, "modulate:a", 0.0, 0.15)
		tw.tween_callback(c.queue_free)
		return
	var from := c.position
	var ctrl := (from + dest) * 0.5 + Vector2(0.0, -minf(150.0, 70.0 + absf(dest.x - from.x) * 0.3))
	var d := FLY * k
	tw.tween_method(func(t: float) -> void:
		var u := 1.0 - t
		c.position = from * (u * u) + ctrl * (2.0 * u * t) + dest * (t * t), 0.0, 1.0, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(c, "scale", Vector2(0.55, 0.55), d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(c, "rotation", -0.2, d)
	tw.parallel().tween_property(c, "modulate:a", 0.0, d * 0.3).set_delay(d * 0.7)
	tw.tween_callback(c.queue_free)


## L'objet glisse de la pince et retombe sur le tapis en `y0`, avec un petit rebond ; `landed` le rend au tapis.
static func fall(c: ItemView, y0: float, landed: Callable) -> void:
	var tw := c.create_tween()
	if Access.reduced_motion:
		c.position.y = y0
		tw.tween_interval(0.05)
	else:
		tw.tween_property(c, "position:y", y0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "position:y", y0 - 5.0, 0.05).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position:y", y0, 0.05).set_ease(Tween.EASE_IN)
	tw.tween_callback(landed)
	tw.tween_callback(c.queue_free)
