class_name Background
extends Control
## Le décor du guichet (style V3) : le sous-sol, et son cycle jour/nuit. Des images de `res://art/decor/` (au double de la
## taille du jeu ; leur place est dans `DecorData`, table générée par dev/styles/v3_src/export_decor.py), posées en couches :
##   - fond_haut, opaque : murs, sol, cadre de la fenêtre, classeurs, plante, affiche… tout ce qui est derrière l'âme ;
##   - dans la vitre de la fenêtre (mur de gauche) : le ciel de l'heure (quatre ciels fondus l'un dans l'autre), étoiles,
##     soleil couchant, lune, nuages qui dérivent ; puis le vitrage (il cache ce qui dépasse de la vitre en perspective) ;
##   - le carré de soleil sur le mur, l'horloge (arrêtée à 4 h 04), le chat qui dort dessus, respire et rêve en « z »
##     (acheté, on le caresse : il ronronne sans se réveiller) ;
##   - la lampe du guichet, jamais éteinte : une lueur discrète le jour, un halo franc la nuit ; touchée, elle se balance.
## Le devant (guichet, tapis : fond_bas) est posé par Counter, par-dessus l'âme.
## Une journée dure DecorData.CYCLE_SECONDS. La pièce se teinte à peine selon l'heure : la teinte multiplie les images
## (modulate), aucune couche translucide plein écran en plus. Mouvements réduits : le chat ne respire plus, les « z » et les
## nuages restent en place ; le ciel, lui, change quand même.

## Zones interactives (coordonnées écran), lues par EasterEggs : au plus près de ce qui est dessiné.
const HOTSPOTS := DecorData.HOTSPOTS
const PANEL_X := 880.0

## Le cycle, partagé : Counter (le devant du décor), AmbientFx (la poussière) et les tests le lisent.
static var phase: float = DecorData.CYCLE_START
static var room_tint: Color = Color.WHITE
## Intensité de la lampe du guichet (0..1) : jamais nulle, plus forte le soir et la nuit (halo, flaque sur le guichet).
static var lamp_on: float = 0.3
## Phase imposée (tests, captures) : une valeur ≥ 0 fige le cycle à cette phase.
static var forced_phase: float = -1.0

static var _driver: int = 0                 # le Background qui fait avancer l'heure (un seul, même s'il en existe deux)
static var _tex_cache: Dictionary = {}
static var _opaque_mat: ShaderMaterial
static var _swing_t0: float = -100.0        # instant (s) où l'on a touché la lampe
static var _pet_t0: float = -100.0          # instant (s) où l'on a caressé le chat de l'horloge
const PET_TIME := 1.6

## Balancement de la lampe touchée : amplitude (rad), période (s), amortissement (s), durée (s).
const SWING_AMP := 0.09
const SWING_PERIOD := 1.6
const SWING_DAMP := 1.3
const SWING_TIME := 4.5

## (perf_bench) vrai si le décor n'a plus rien de vectoriel à mesurer : il n'est plus fait que d'images.
var _suppress: bool = false
var _t: float = 0.0
var _sky_acc: float = 1.0
var _over_acc: float = 1.0
var _v: Dictionary = {}
var _panel: ColorRect
var _fond: TextureRect
var _sky: Control
var _over: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# panneau de l'interface, à droite : un aplat copié sans mélange
	_panel = ColorRect.new()
	_panel.color = Sketch.PAPER_DARK
	_panel.position = Vector2(PANEL_X, 0.0)
	_panel.size = Vector2(400.0, 720.0)
	_panel.material = opaque_material()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	# tout ce qui est derrière l'âme : une image opaque, elle aussi copiée sans mélange
	_fond = TextureRect.new()
	_fond.texture = tex("fond_haut")
	_fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fond.stretch_mode = TextureRect.STRETCH_SCALE
	_fond.position = rect_of("fond_haut").position
	_fond.size = rect_of("fond_haut").size
	_fond.material = opaque_material()
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fond)
	# la boîte de la vitre de la fenêtre : ce qui s'y dessine ne déborde pas
	_sky = Control.new()
	_sky.position = DecorData.GLASS.position
	_sky.size = DecorData.GLASS.size
	_sky.clip_contents = true
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	# vitrage, carré de soleil, horloge, chat, « z », lampe du guichet, séparateur
	_over = Control.new()
	_over.size = Vector2(1280.0, 720.0)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	_update_values()


func _process(delta: float) -> void:
	_t += delta
	if _driver == 0 or not is_instance_id_valid(_driver):
		_driver = get_instance_id()
	if forced_phase >= 0.0:
		phase = fposmod(forced_phase, 1.0)
	elif _driver == get_instance_id():
		phase = fposmod(phase + delta / DecorData.CYCLE_SECONDS, 1.0)
	# PERF : le ciel bouge lentement (nuages à 2 px/s) : 10 Hz ; le chat et ses « z » : 20 Hz. Sans mouvement : 2 et 4 Hz.
	var still := Access.reduced_motion
	_sky_acc += delta
	_over_acc += delta
	if _sky_acc >= (0.5 if still else 0.1):
		_sky_acc = 0.0
		_update_values()
		_sky.queue_redraw()
	if _over_acc >= (0.25 if still else 0.05) or lamp_swing() != 0.0 or pet_k() > 0.0:
		_over_acc = 0.0
		_over.queue_redraw()


func _update_values() -> void:
	_v = values_at(phase)
	room_tint = _v["room"]
	lamp_on = _v["lamp"]
	if _fond != null:
		_fond.modulate = room_tint


# ---------------------------------------------------------------- le cycle

## Moment de la journée à la phase `p` (0..1) : {"m0": moment de base, "m1": moment suivant, "t": part du suivant}.
static func state_at(p: float) -> Dictionary:
	p = fposmod(p, 1.0)
	var keys: Array = DecorData.KEYS
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if p >= float(a[0]) and p < float(b[0]):
			var t := 0.0
			if String(a[1]) != String(b[1]):
				t = smoothstep(0.0, 1.0, (p - float(a[0])) / (float(b[0]) - float(a[0])))
			return {"m0": String(a[1]), "m1": String(b[1]), "t": t}
	return {"m0": "jour", "m1": "jour", "t": 0.0}


## Valeurs du décor à la phase `p` : teintes (pièce, nuages, herbe, carré de soleil), carré de soleil, lampe, étoiles.
static func values_at(p: float) -> Dictionary:
	var s := state_at(p)
	var a: Dictionary = DecorData.MOMENTS[s["m0"]]
	var b: Dictionary = DecorData.MOMENTS[s["m1"]]
	var t: float = s["t"]
	var out := s.duplicate()
	for k: String in a:
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], t)
		else:
			out[k] = lerpf(float(a[k]), float(b[k]), t)
	return out


## Nom du moment le plus présent à la phase `p` ("jour", "soir", "nuit", "aube").
static func moment_at(p: float) -> String:
	var s := state_at(p)
	return String(s["m1"]) if float(s["t"]) >= 0.5 else String(s["m0"])


# ---------------------------------------------------------------- ce qu'on touche

## Un élément du décor vient d'être touché (EasterEggs) : la lampe se balance (pas si les mouvements sont réduits).
static func poke(id: String) -> void:
	if id == "lamp" and not Access.reduced_motion:
		_swing_t0 = Time.get_ticks_msec() / 1000.0


## Angle (rad) de la lampe en ce moment : 0 au repos.
static func lamp_swing() -> float:
	var s := Time.get_ticks_msec() / 1000.0 - _swing_t0
	if s < 0.0 or s >= SWING_TIME or Access.reduced_motion:
		return 0.0
	return SWING_AMP * exp(-s / SWING_DAMP) * sin(s * TAU / SWING_PERIOD)


# ---------------------------------------------------------------- les images

static func tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		_tex_cache[name] = load(DecorData.DIR + name + ".png")
	return _tex_cache[name]


static func rect_of(name: String) -> Rect2:
	return DecorData.PIECES[name]["rect"]


## Dessine l'image `name` à sa place dans la scène (décalée de `off`), à la taille du jeu.
static func put(ci: CanvasItem, name: String, off: Vector2, col: Color) -> void:
	var t := tex(name)
	if t != null:
		var r := rect_of(name)
		ci.draw_texture_rect(t, Rect2(r.position + off, r.size), false, col)


## Dessine une image mobile : son point d'ancrage (`origin` de DecorData) en `at`, à l'échelle `s`.
static func put_at(ci: CanvasItem, name: String, at: Vector2, col: Color, s: float = 1.0) -> void:
	var t := tex(name)
	if t != null:
		var e: Dictionary = DecorData.PIECES[name]
		var o: Vector2 = e.get("origin", Vector2.ZERO)
		ci.draw_texture_rect(t, Rect2(at - o * s, (e["rect"] as Rect2).size * s), false, col)


## Matériau d'une image opaque : copiée sans mélange (moins cher en rendu logiciel), la teinte (modulate) est gardée.
static func opaque_material() -> ShaderMaterial:
	if _opaque_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nrender_mode blend_disabled;\nvoid fragment() { COLOR.a = 1.0; }"
		_opaque_mat = ShaderMaterial.new()
		_opaque_mat.shader = sh
	return _opaque_mat


# ---------------------------------------------------------------- dessin

## La vitre : ciel de l'heure, étoiles, soleil couchant, lune, nuages, herbe (repère : coin de la vitre).
func _draw_sky() -> void:
	if _v.is_empty():
		return
	var g := DecorData.GLASS
	var o := -g.position
	var still := Access.reduced_motion
	var m0: String = _v["m0"]
	var m1: String = _v["m1"]
	var t: float = _v["t"]
	put(_sky, "ciel_" + m0, o, Color.WHITE)
	if m1 != m0 and t > 0.0:
		put(_sky, "ciel_" + m1, o, Color(1.0, 1.0, 1.0, t))
	var st: float = _v["stars"]
	if st > 0.01:
		var tw := 0.0 if still else sin(_t * 0.9)
		put(_sky, "etoiles_a", o, Color(1.0, 1.0, 1.0, st * (0.85 + 0.15 * tw)))
		put(_sky, "etoiles_b", o, Color(1.0, 1.0, 1.0, st * (0.85 - 0.15 * tw)))
	var sp: Array = DecorData.SUN_PATH
	if phase >= float(sp[0]) and phase <= float(sp[1]):
		var u := (phase - float(sp[0])) / (float(sp[1]) - float(sp[0]))
		put_at(_sky, "soleil", (sp[2] as Vector2).lerp(sp[3], u) + o, Color.WHITE)
	var mp: Array = DecorData.MOON_PATH
	if phase >= float(mp[0]) and phase <= float(mp[1]):
		var u := (phase - float(mp[0])) / (float(mp[1]) - float(mp[0]))
		var c := Vector2(lerpf(float(mp[2]), float(mp[3]), u), float(mp[4]) - float(mp[5]) * sin(PI * u))
		put_at(_sky, "lune", c + o, Color.WHITE)
	var cc: Color = _v["cloud"]
	for cl: Array in DecorData.CLOUDS:
		var x := float(cl[3]) if still else fposmod(float(cl[3]) + 30.0 + _t * float(cl[2]), g.size.x + 60.0) - 30.0
		put_at(_sky, String(cl[0]), Vector2(x, float(cl[1])), cc)


## Le chat de l'horloge vient d'être caressé (Counter, une fois le chat acheté) : il ronronne sans se réveiller.
static func pet() -> void:
	if not Access.reduced_motion:
		_pet_t0 = Time.get_ticks_msec() / 1000.0


## Force de la réaction à la caresse (0 au repos) : monte puis retombe en PET_TIME secondes.
static func pet_k() -> float:
	var s := Time.get_ticks_msec() / 1000.0 - _pet_t0
	if s < 0.0 or s >= PET_TIME or Access.reduced_motion:
		return 0.0
	return sin(PI * s / PET_TIME)


func _draw_over() -> void:
	if _v.is_empty():
		return
	var tint := room_tint
	var still := Access.reduced_motion
	put(_over, "vitrage", Vector2.ZERO, tint)
	# carré de soleil : il glisse doucement de l'aube au soir, se réchauffe, s'efface la nuit
	var patch: float = _v["patch"]
	if patch > 0.01:
		var ps: Array = DecorData.PATCH_SLIDE
		var u := clampf(fposmod(phase - float(ps[0]), 1.0) / float(ps[1]), 0.0, 1.0)
		var pc: Color = (_v["patch_col"] as Color) * tint
		pc.a = patch
		put(_over, "soleil_mur", (ps[2] as Vector2).lerp(ps[3], u), pc)
	put(_over, "horloge", Vector2.ZERO, tint)
	# le chat : il respire, lentement, autour du point où il est couché ; caressé, il se tasse un peu d'aise et ronronne
	# (un frémissement), sans se réveiller
	var br := 0.0 if still else sin(_t * TAU / 4.2)
	var pk := pet_k()
	var piv := DecorData.CAT_PIVOT + Vector2(0.5 * pk * sin(_t * 70.0), 0.0)
	var r := rect_of("chat")
	_over.draw_set_transform(piv, 0.0, Vector2(1.0 + 0.006 * br + 0.025 * pk, 1.0 + 0.022 * br - 0.05 * pk))
	_over.draw_texture_rect(tex("chat"), Rect2(r.position - piv, r.size), false, tint)
	_over.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# ses « z » : ils montent de sa tête vers le soupirail en grandissant (en place si les mouvements sont réduits)
	var zs: Array = DecorData.Z_SPOTS
	for k in 3:
		var p: Vector3 = zs[k]
		var at := Vector2(p.x, p.y)
		var s := p.z
		var a := 0.9
		if not still:
			var u := fposmod(_t / 6.0 + k / 3.0, 1.0)
			var p0: Vector3 = zs[0]
			var p2: Vector3 = zs[2]
			at = Vector2(lerpf(p0.x, p2.x + 4.0, u), lerpf(p0.y, p2.y - 6.0, u))
			s = lerpf(p0.z, 1.05, u)
			a = 0.9 * sin(PI * u)
		put_at(_over, "z", at, Color(tint, a), s)
	# la lampe du guichet : jamais éteinte (de jour, une lueur discrète), son halo respire à peine ;
	# touchée, elle se balance autour de son point d'attache
	var sw := lamp_swing()
	var glow := lamp_on * (1.0 if still else 0.94 + 0.06 * sin(_t * 0.45))
	_over.draw_set_transform(DecorData.LAMP_PIVOT, sw, Vector2.ONE)
	put(_over, "halo_lampe", -DecorData.LAMP_PIVOT, Color(1.0, 1.0, 1.0, glow))
	put_at(_over, "lampe", DecorData.LAMP - DecorData.LAMP_PIVOT, tint.lerp(Color.WHITE, lamp_on))
	_over.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# séparateur entre la scène et le panneau
	Sketch.line(_over, Vector2(884, 0), Vector2(884, 720), Sketch.INK, 2.5, 12.0, 1.4)
	_over.draw_line(Vector2(881, 0), Vector2(881, 720), Color(Sketch.INK, 0.10), 3.0, true)
