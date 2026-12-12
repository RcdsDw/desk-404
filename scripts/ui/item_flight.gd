extends RefCounted
## L'envol d'un objet du tapis jusqu'à l'âme (don à la main ou pince) et les pièces de la prise de la pince.
## L'objet du tapis est caché aussitôt ; une copie (une ItemView, dessinée une seule fois) fait le trajet : seules sa
## position, son échelle, sa rotation et son opacité changent (transformations à la cadence d'affichage, aucun redessin ;
## sous l'étiqueteuse, seule la ficelle de l'étiquette qui pend se redessine quand elle bouge : HangingTag).
## Préchargé par le guichet (pas de class_name).

const FLY := 0.32        # envol jusqu'à l'âme (s), don à la main : fini avant qu'elle ne s'en aille
## Le geste de la pince, « bras de bureau » (choisi le 10 déc. 2026), en secondes × rythme des âmes (Counter._arm_pace).
const ARM_IN := 0.08     # son chariot glisse à la verticale de l'objet (elle descend déjà)
const ARM_DOWN := 0.11   # elle finit de descendre sur lui, d'un trait
const ARM_SHUT := 0.05   # elle se referme et serre : l'objet se tasse à peine
const ARM_UP := 0.16     # elle remonte avec l'objet, qui penche un instant puis se redresse
const ARM_FLY := 0.28    # lâché en haut, l'objet file dans les mains de l'âme, qui l'attend
const ARM_SQUASH := Vector2(1.03, 0.97)   # tassement de l'objet serré
const ARM_HOLD := 0.40   # arrêt du tapis quand l'objet se brise dans la pince, ou en mouvements réduits (0,3 à 0,5 s)
const SLIP_HOLD := 0.46  # objet qui glisse : le tapis freine et attend, le temps de la prise, de la remontée et de la chute
const JAW := 20.0        # de l'ancrage de la pince (son haut) au point où ses mâchoires se rejoignent
const GROUP := "item_flight"

## Points de prise, objet par objet, dans le repère de l'ItemView : (x du milieu de l'objet, y du point de serrage,
## y du haut de l'objet à cet x). La pince vise ce point : son câble tombe sur l'objet, ses mâchoires se referment dessus,
## il pend par son milieu. Produit par dev/styles/v3_src/points_de_prise.py (à relancer après un nouvel export des objets).
const GRIP := {
	0: Vector3i(60, 57, 33), 1: Vector3i(58, 42, 12), 2: Vector3i(52, 22, 14), 3: Vector3i(60, 62, 42),
	4: Vector3i(60, 23, 12), 5: Vector3i(61, 36, 21), 6: Vector3i(60, 29, 14), 7: Vector3i(60, 48, 22),
	8: Vector3i(60, 50, 24), 9: Vector3i(60, 34, 12), 10: Vector3i(58, 60, 40), 11: Vector3i(62, 38, 22),
	12: Vector3i(58, 22, 12), 13: Vector3i(57, 43, 14), 14: Vector3i(60, 64, 47), 15: Vector3i(60, 28, 13),
	16: Vector3i(56, 61, 39), 17: Vector3i(60, 65, 48), 18: Vector3i(60, 48, 20), 19: Vector3i(60, 67, 48),
	20: Vector3i(63, 46, 16), 21: Vector3i(65, 46, 40), 22: Vector3i(58, 50, 26), 23: Vector3i(60, 23, 12),
	24: Vector3i(60, 32, 22), 25: Vector3i(54, 43, 14), 26: Vector3i(57, 25, 15), 27: Vector3i(59, 56, 34),
	28: Vector3i(60, 22, 15), 29: Vector3i(60, 42, 13), 30: Vector3i(58, 68, 52), 31: Vector3i(56, 49, 22),
	32: Vector3i(60, 27, 17), 33: Vector3i(60, 42, 12), 34: Vector3i(60, 42, 26), 35: Vector3i(60, 56, 37),
	36: Vector3i(58, 38, 12), 37: Vector3i(56, 42, 12), 38: Vector3i(60, 41, 13), 39: Vector3i(60, 44, 16),
	40: Vector3i(71, 68, 52), 41: Vector3i(58, 43, 14), 42: Vector3i(62, 40, 12), 43: Vector3i(60, 75, 60),
	44: Vector3i(50, 74, 64), 45: Vector3i(60, 66, 48), 46: Vector3i(59, 42, 32), 47: Vector3i(60, 28, 12),
	48: Vector3i(60, 43, 14), 49: Vector3i(54, 76, 66), 50: Vector3i(55, 65, 48), 51: Vector3i(61, 42, 12),
	52: Vector3i(60, 94, 84), 53: Vector3i(60, 43, 18), 54: Vector3i(62, 28, 18), 55: Vector3i(60, 22, 12),
	56: Vector3i(60, 69, 54), 57: Vector3i(60, 70, 54), 58: Vector3i(56, 66, 59), 59: Vector3i(64, 42, 12),
	100: Vector3i(59, 48, 20), 101: Vector3i(60, 25, 14), 102: Vector3i(60, 59, 36), 103: Vector3i(60, 21, 12),
	104: Vector3i(62, 42, 21), 105: Vector3i(58, 60, 40), 106: Vector3i(60, 48, 36), 107: Vector3i(52, 67, 49),
	108: Vector3i(61, 42, 12), 109: Vector3i(60, 62, 42), 110: Vector3i(50, 64, 44), 111: Vector3i(52, 51, 34),
	112: Vector3i(60, 79, 69), 113: Vector3i(58, 43, 31), 114: Vector3i(58, 81, 71),
}


## Point de prise de l'objet `id` (repère de l'ItemView) ; un objet sans mesure est pris par le haut de sa case.
static func grip_of(id: int) -> Vector3:
	var g: Vector3i = GRIP.get(id, Vector3i(60, 42, 14))
	return Vector3(g)


## Point de prise de l'objet `v` tel qu'il est dessiné : tassé vers le haut de sa case sous une étiquette toujours affichée
## (étiqueteuse, `ItemView.room_k`), son milieu et son point de serrage le sont aussi.
static func grip_in(v: ItemView) -> Vector3:
	var g := grip_of(v.item_id)
	var mid := v.room_point(Vector2(g.x, g.y))
	return Vector3(mid.x, mid.y, v.room_point(Vector2(g.x, g.z)).y)


## Une pièce du bras (tige ou pince) posée AU PREMIER PLAN du guichet, devant les objets du tapis : pendant une prise,
## le câble et la pince passent devant l'objet (dessinés par le guichet, ils passeraient derrière lui).
static func arm_piece(host: Control, piece: String, tint: Color) -> TextureRect:
	var e: Dictionary = DecorData.PIECES[piece]
	var t := TextureRect.new()
	t.texture = Background.tex(piece)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = (e["rect"] as Rect2).size
	t.pivot_offset = e.get("origin", Vector2.ZERO) as Vector2
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.self_modulate = tint
	host.add_child(t)
	return t


## Copie de l'objet `v` du tapis, posée exactement par-dessus lui, au premier plan du guichet. Sous l'étiqueteuse, son
## étiquette lui reste nouée, à la même place (HangingTag, enfant de la copie : elle part et s'efface avec elle).
static func make_copy(host: Control, v: ItemView) -> ItemView:
	var c := ItemView.new()
	c.item_id = v.item_id
	c.broken = v.broken
	c.show_label = false   # même rendu que l'objet du tapis (nom au survol seulement) ; son étiquette est à part
	c.room_override = v.room_k()   # étiqueteuse : l'objet du tapis est tassé, sa copie aussi (elle ne grossit pas d'un coup)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.pivot_offset = Vector2(60.0, 58.0)
	c.add_to_group(GROUP)
	host.add_child(c)
	c.global_position = v.global_position
	HangingTag.attach(c, v)
	return c


## L'étiquette nouée à la copie `c` quitte le tapis et pend sous l'objet (`to` 1), ou s'y repose (0), en `d` s : rien
## sans étiquette.
static func hang(c: ItemView, to: float, d: float, delay: float = 0.0) -> void:
	var t := HangingTag.of(c)
	if t != null:
		t.hang_to(to, d, delay)


## L'objet vole en arc doux jusqu'à `to` (les mains de l'âme), rapetisse et s'efface ; `k` (≤ 1) raccourcit l'envol quand
## les âmes s'enchaînent vite. Son étiquette, arrachée au tapis, pend sous lui et le suit. Mouvements réduits : envol
## direct (l'objet est aussitôt chez l'âme, son étiquette pendue, et s'efface).
static func fly(c: ItemView, to: Vector2, k: float) -> void:
	var tw := c.create_tween()
	var dest := to - c.pivot_offset
	if Access.reduced_motion:
		c.position = dest
		c.scale = Vector2(0.7, 0.7)
		hang(c, 1.0, 0.0)
		tw.tween_property(c, "modulate:a", 0.0, 0.15)
		tw.tween_callback(c.queue_free)
		return
	var from := c.position
	var ctrl := (from + dest) * 0.5 + Vector2(0.0, -minf(150.0, 70.0 + absf(dest.x - from.x) * 0.3))
	var d := FLY * k
	hang(c, 1.0, d * 0.4)
	tw.tween_method(func(t: float) -> void:
		var u := 1.0 - t
		c.position = from * (u * u) + ctrl * (2.0 * u * t) + dest * (t * t), 0.0, 1.0, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(c, "scale", Vector2(0.55, 0.55), d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(c, "rotation", -0.2, d)
	tw.parallel().tween_property(c, "modulate:a", 0.0, d * 0.3).set_delay(d * 0.7)
	tw.tween_callback(c.queue_free)


## L'objet lâché par la pince : il part vite, bien droit, et ralentit en arrivant DANS les mains de l'âme (`target` les
## suit, même si elle bouge) en `d` secondes ; `landed` est appelé à l'arrivée (elle saute de joie), puis l'objet se tasse
## dans ses mains et s'efface.
static func fly_soft(c: ItemView, target: Callable, d: float, landed: Callable) -> void:
	var tw := c.create_tween()
	var from := c.position
	hang(c, 1.0, d * 0.3)   # (elle pend déjà depuis la remontée : rien ne change, sauf si l'objet est lâché plus tôt)
	tw.tween_method(func(t: float) -> void:
		var dest: Vector2 = (target.call() as Vector2) - c.pivot_offset
		var ctrl := (from + dest) * 0.5 + Vector2(0.0, -44.0)
		var u := 1.0 - t
		c.position = from * (u * u) + ctrl * (2.0 * u * t) + dest * (t * t), 0.0, 1.0, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "scale", Vector2(0.66, 0.66), d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(c, "rotation", 0.0, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(landed)
	tw.tween_method(func(_t: float) -> void:
		c.position = (target.call() as Vector2) - c.pivot_offset, 0.0, 1.0, 0.16)
	tw.parallel().tween_property(c, "scale", Vector2(0.56, 0.56), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate:a", 0.0, 0.10).set_delay(0.06)
	tw.tween_callback(c.queue_free)


## L'objet glisse de la pince et retombe sur le tapis en `y0`, avec un petit rebond ; `landed` le rend au tapis. Son
## étiquette retombe avec lui et se repose à sa place (celle de l'objet du tapis qui le remplace).
static func fall(c: ItemView, y0: float, landed: Callable) -> void:
	var tw := c.create_tween()
	if Access.reduced_motion:
		c.position.y = y0
		hang(c, 0.0, 0.0)
		tw.tween_interval(0.05)
	else:
		hang(c, 0.0, 0.12)
		tw.tween_property(c, "position:y", y0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "position:y", y0 - 5.0, 0.05).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position:y", y0, 0.05).set_ease(Tween.EASE_IN)
	tw.tween_callback(landed)
	tw.tween_callback(c.queue_free)
