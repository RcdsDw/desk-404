class_name SoulExit
extends Node
## [sortie] L'âme servie s'en va par la porte de sortie (12 déc. 2026, demande de l'utilisateur : « Quand l'âme s'en va,
## j'aimerais [...] qu'elle reparte vers une porte qu'on mettrait sur la droite »). Counter._part_ghost confie sa copie
## (le fantôme, derrière le plateau du guichet) à ce nœud, son enfant, quand les âmes entrent par la porte
## (Counter.Entry.DOOR ; les autres styles d'entrée gardent leur départ). Une fois son objet dans les mains (la pince,
## `_arm_land_t`), elle part aussitôt vers la droite sur une courbe douce, au-dessus du fantôme qui patiente sur le côté
## s'il y en a un (StoryBench, sans le toucher), et rapetisse en s'éloignant vers le mur du fond jusqu'à tenir dans la
## porte (ExitDoorData.HEM : 22 cm au-dessus du seuil). La porte s'ouvre avant son arrivée (ExitDoor.hold_open) ; elle
## passe le seuil : le chambranle passe devant elle (elle ne garde que ce qui est dans l'ouverture, ExitDoorData.KEEP),
## puis elle s'efface dans la lumière en blanchissant ; la porte se referme derrière elle. Registre ouvert : le même
## chemin, elle glisse sous la colonne (rognée au trait de séparation, x SEP_X, sans clignoter). Le rythme ne change pas :
## la suivante entre comme avant (Counter._spawn, aussitôt). Mouvements réduits : elle s'efface à sa place (FADE), la
## porte ne bouge pas. Muette, comme son entrée par la porte des âmes.
## Le masque (chambranle, trait de séparation, lumière) : un ShaderMaterial posé sur le fantôme, que tous ses nœuds
## reprennent (`use_parent_material`) ; il travaille en coordonnées de l'écran (le guichet est à l'origine).

const GO := Vector2(1.0, 0.5)        # jusqu'au seuil : 1 s + 0,5 × délai d'âme (1,5 s au début, 1,2 s au plus vite)
const IN := Vector2(0.4, 0.2)        # passer le seuil et s'effacer dans la lumière : 0,4 s + 0,2 × délai
const FADE := 0.35                   # mouvements réduits : elle s'efface à sa place (comme l'entrée, Counter.DOOR_FADE)
const LIFT := 44.0                   # la courbe du trajet passe jusqu'à 44 px au-dessus de la ligne droite…
const BENCH_GAP := 10.0              # … et au moins 10 px au-dessus du fantôme qui patiente sur le côté (son « ? » compris)
const BENCH_SHRINK := 0.62           # s'il y en a un, elle a sa taille du seuil dès 62 % du trajet (au-dessus de lui)
const FIT := Vector2(0.78, 0.64)     # au seuil, sa silhouette tient dans 78 % de la largeur de l'ouverture, 64 % de sa hauteur
const DEEP := Vector2(-3.0, -14.0)   # dans la lumière, elle s'éloigne encore un peu (vers le haut, à l'écran)…
const DEEP_SCALE := 0.8              # … en rapetissant
const LEAN := 0.06                   # elle se penche un peu dans sa course (rad)
const AHEAD := 0.25                  # la porte est grande ouverte 0,25 s avant son arrivée (elle la voit s'ouvrir en approchant)
const HOLD := 0.25                   # la porte reste ouverte tant qu'elle passe, et encore 0,25 s
const SEP_X := 882.75                # registre ouvert : le trait de séparation de la pièce (Background), elle passe dessous
const LIGHT := Color(1.0, 0.98, 0.93)   # la lumière où elle s'efface (crème, celle de la porte)

const SHADER_CODE := """shader_type canvas_item;
uniform vec4 keep = vec4(-1.0e6, -1.0e6, 1.0e6, 1.0e6);
uniform float outside = 1.0;
uniform float clip_x = 1.0e6;
uniform float light = 0.0;
uniform vec3 light_col : source_color = vec3(1.0);
varying vec2 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float inside = clamp(world.x - keep.x + 0.5, 0.0, 1.0) * clamp(keep.z - world.x + 0.5, 0.0, 1.0)
		* clamp(world.y - keep.y + 0.5, 0.0, 1.0) * clamp(keep.w - world.y + 0.5, 0.0, 1.0);
	float a = mix(outside, 1.0, inside) * clamp(clip_x - world.x + 0.5, 0.0, 1.0);
	COLOR.rgb = mix(COLOR.rgb, light_col, light);
	COLOR.a *= a;
}
"""

static var _shader: Shader

var _ghost: SpiritView
var _bench: StoryBench
var _mat: ShaderMaterial
var _t_go: float = 1.0
var _t_in: float = 0.5
var _p0 := Vector2.ZERO              # les pieds du fantôme (SpiritView.FEET, à l'écran) : au départ, …
var _c1 := Vector2.ZERO              # … les deux points de contrôle de la courbe, …
var _c2 := Vector2.ZERO
var _p1 := Vector2.ZERO              # … sur le seuil, …
var _p2 := Vector2.ZERO              # … dans la lumière
var _s0: float = 1.0
var _s1: float = 0.5
var _s2: float = 0.4
var _shrink_end: float = 1.0
var _begun := false
## Depuis son départ (s), au pas de son tween (tests, captures).
var elapsed: float = 0.0


## Le départ du fantôme `ghost` (copie de l'âme servie, enfant du guichet), à la suite de son tween `tw` (qui attend
## peut-être l'objet de la pince) : `d` est le délai d'âme, `bench` le banc du guichet (son fantôme, s'il patiente).
static func leave(ghost: SpiritView, tw: Tween, d: float, bench: StoryBench) -> void:
	if Access.reduced_motion:
		tw.tween_property(ghost, "modulate:a", 0.0, FADE)
		tw.tween_callback(ghost.queue_free)
		return
	var e := SoulExit.new()
	e.name = "Sortie"
	e._ghost = ghost
	e._bench = bench
	e._t_go = GO.x + GO.y * d
	e._t_in = IN.x + IN.y * d
	ghost.add_child(e)
	tw.tween_callback(e._begin)
	tw.tween_method(e._step, 0.0, 1.0, e._t_go + e._t_in)
	tw.tween_callback(ghost.queue_free)


## Durée de la sortie, de son départ au dernier reflet dans la lumière (délai d'âme `d`).
static func duration(d: float) -> float:
	return GO.x + GO.y * d + IN.x + IN.y * d


static func material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("light_col", LIGHT)
	return m


## Elle part (son objet dans les mains) : le trajet est calculé d'où elle est, à sa taille, le masque posé.
func _begin() -> void:
	var g := _ghost
	_p0 = g.position + SpiritView.FEET
	_s0 = g.scale.x
	# au seuil : sa silhouette tient dans la porte (jamais plus grande que ne la verrait la caméra)
	var info: Dictionary = SpiritRoster.SOULS.get(g.character_id, {})
	var lift := 0.0
	var half_w := 80.0
	var tall := 200.0
	var below := 0.0                 # le bas de la silhouette sous l'ancre (l'ourlet), en px de l'image à l'échelle 1
	if not info.is_empty():
		var anchor: Vector2 = info["anchor"]
		var body: Rect2 = info["body"]
		lift = maxf(0.0, float(info["lift"]) - SpiritView.BASE_LIFT)
		half_w = maxf(anchor.x - body.position.x, body.end.x - anchor.x)
		tall = anchor.y - body.position.y
		below = body.end.y - anchor.y
	var op := ExitDoorData.KEEP
	_s1 = minf(minf(FIT.x * op.size.x / (2.0 * half_w), FIT.y * op.size.y / tall), _s0 * ExitDoorData.HEM_SCALE)
	_p1 = ExitDoorData.HEM + Vector2(0.0, lift * _s1)
	_p2 = _p1 + DEEP
	_s2 = _s1 * DEEP_SCALE
	var h := LIFT / 0.75
	_arc(h, h)
	# le fantôme qui patiente sur le côté : elle rapetisse plus tôt (elle part loin, vers le fond) et la courbe, plus
	# haute au-dessus de lui, passe au-dessus de sa tête et de son « ? », sans le toucher
	var b := _bench_box()
	if b.size.x > 0.0:
		_shrink_end = BENCH_SHRINK
		for _i in 10:
			var worst := 0.0
			for j in range(1, 48):
				var k := float(j) / 48.0
				var f := _bez(k)
				var s := _scale_at(k)
				if f.x + half_w * s < b.position.x - BENCH_GAP or f.x - half_w * s > b.end.x + BENCH_GAP:
					continue
				worst = maxf(worst, f.y + (below - lift) * s + SpiritView.BOB_AMP * s - (b.position.y - BENCH_GAP))
			if worst <= 0.0:
				break
			h += worst / 0.6 + 1.0
			_arc(h * 0.55, h)
	_mat = material()
	g.material = _mat
	for c: Node in g.find_children("*", "CanvasItem", true, false):
		(c as CanvasItem).use_parent_material = true
	_mat.set_shader_parameter("keep", Vector4(op.position.x, op.position.y, op.end.x, op.end.y))
	_begun = true


## La courbe : ses deux points de contrôle, au tiers et aux deux tiers de la ligne droite, relevés de `h1` et `h2`.
func _arc(h1: float, h2: float) -> void:
	_c1 = _p0.lerp(_p1, 1.0 / 3.0) + Vector2(0.0, -h1)
	_c2 = _p0.lerp(_p1, 2.0 / 3.0) + Vector2(0.0, -h2)


func _bez(k: float) -> Vector2:
	var m := 1.0 - k
	return _p0 * (m * m * m) + _c1 * (3.0 * m * m * k) + _c2 * (3.0 * m * k * k) + _p1 * (k * k * k)


## Sa taille le long du trajet : elle rapetisse surtout en approchant du mur du fond (plus tôt si un fantôme patiente
## sur le côté).
func _scale_at(k: float) -> float:
	return lerpf(_s0, _s1, smoothstep(0.1, _shrink_end, k))


## Le fantôme qui patiente sur le côté, à l'écran : sa silhouette et son « ? » (Rect2() s'il n'y en a pas).
func _bench_box() -> Rect2:
	if _bench == null or _bench.dossier < 0 or _bench.ghost == null or not _bench.ghost.visible:
		return Rect2()
	var gh := _bench.ghost
	var r := gh.click_rect()
	if gh.story_mark:
		r = r.merge(Rect2(r.position.x, r.position.y - 46.0, r.size.x, 46.0))   # le « ? » au-dessus de sa tête
	var xf := _bench.get_transform() * gh.get_transform()
	var a := xf * r.position
	var z := xf * r.end
	return Rect2(Vector2(minf(a.x, z.x), minf(a.y, z.y)), (z - a).abs())


## `u` : de 0 (au guichet) à 1 (effacée dans la lumière), au pas du temps.
func _step(u: float) -> void:
	if not _begun:
		return
	var g := _ghost
	var t := u * (_t_go + _t_in)
	elapsed = t
	var feet: Vector2
	var s: float
	if t < _t_go:
		# le trajet : elle part d'un élan (jamais immobile au départ), ralentit à peine en arrivant au seuil
		var a := t / _t_go
		var k := 0.25 * a + 0.75 * (0.5 - 0.5 * cos(PI * a))
		feet = _bez(k)
		s = _scale_at(k)
		g.rotation = LEAN * sin(PI * a)
		g.modulate.a = 1.0
		_mat.set_shader_parameter("outside", 1.0)
		_mat.set_shader_parameter("light", 0.0)
		if _t_go - t <= ExitDoor.OPEN_TIME + AHEAD:
			ExitDoor.hold_open(HOLD)   # grande ouverte avant qu'elle n'arrive
	else:
		# le seuil : le chambranle passe devant elle, elle s'éloigne dans la lumière en blanchissant et s'efface
		var b := minf((t - _t_go) / _t_in, 1.0)
		var e := sin(b * PI * 0.5)
		feet = _p1.lerp(_p2, e)
		s = lerpf(_s1, _s2, e)
		g.rotation = 0.0
		g.modulate.a = 1.0 - smoothstep(0.3, 1.0, b)
		_mat.set_shader_parameter("outside", 1.0 - smoothstep(0.0, 0.3, b))
		_mat.set_shader_parameter("light", 0.85 * smoothstep(0.05, 0.85, b))
		ExitDoor.hold_open(HOLD)
	g.scale = Vector2(s, s)
	g.position = feet - SpiritView.FEET
	_mat.set_shader_parameter("clip_x", 1.0e6 if Background.corner_shown else SEP_X)
