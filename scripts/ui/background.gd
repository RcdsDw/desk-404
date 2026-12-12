class_name Background
extends Control
## Le décor du guichet (style V3) : le sous-sol, et son cycle jour/nuit. Des images de `res://art/decor/` (au double de la
## taille du jeu ; leur place est dans `DecorData`, table générée par dev/styles/v3_src/export_decor.py), posées en couches :
##   - fond_haut, opaque : la pièce nue, ce qui ne bouge jamais derrière l'âme (murs, sol, cadre de la fenêtre, porte) ;
##   - le carré de soleil sur le mur ; puis les pièces du décor qui arrivent en cours de partie (DecorPieces, 12 déc.
##     2026 : l'horloge arrêtée à 4 h 04, les classeurs, les cartons, la plante, l'affiche…) ;
##   - dans la vitre de la fenêtre (mur de gauche) : le ciel de l'heure (quatre ciels fondus l'un dans l'autre), étoiles,
##     soleil couchant, lune, nuages qui dérivent ; puis le vitrage (il cache ce qui dépasse de la vitre en perspective) ;
##   - la lampe du guichet, jamais éteinte : une lueur discrète le jour, un halo franc la nuit ; touchée, elle se balance.
## Le devant (guichet, tapis : fond_bas) est posé par Counter, par-dessus l'âme, avec le chat noir qui dort sur le guichet
## ([decor] 12 déc. 2026 : ClockCat, enfant de Counter ; il dormait sur l'horloge). À droite de x = 880, le coin de la
## pièce que découvre le registre replié (RoomCorner, `corner_shown`).
## Une journée dure DecorData.CYCLE_SECONDS. La pièce se teinte à peine selon l'heure : la teinte multiplie les images
## (modulate), aucune couche translucide plein écran en plus. Mouvements réduits : les nuages restent en place ; le ciel,
## lui, change quand même.

## Zones interactives (coordonnées écran), lues par EasterEggs : au plus près de ce qui est dessiné.
const HOTSPOTS := DecorData.HOTSPOTS
const PANEL_X := 880.0

## Le cycle, partagé : Counter (le devant du décor), AmbientFx (la poussière) et les tests le lisent.
static var phase: float = DecorData.CYCLE_START
static var room_tint: Color = Color.WHITE
## Intensité de la lampe du guichet (0..1) : jamais nulle, plus forte le soir et la nuit (halo, flaque sur le guichet).
static var lamp_on: float = 0.3
## Part de nuit dans le moment présent (0 plein jour … 1 pleine nuit), lue par les âmes (lueur, âmes de nuit) et le décor.
static var night_k: float = 0.0
## Part d'aube dans le moment présent (0 … 1 en pleine aube) : les oiseaux (Audio) la suivent.
static var dawn_k: float = 0.0
## Phase imposée (tests, captures) : une valeur ≥ 0 fige le cycle à cette phase.
static var forced_phase: float = -1.0
## [etages] PROTOTYPE (10 déc. 2026, allumé par défaut depuis le 11 déc.) : chaque étage acheté laisse sa marque dans la
## pièce (voir FloorMarks) ; elles repartent de zéro à la réincarnation. À régler AVANT de créer la scène du jeu.
static var decor_progress: bool = true
## [coin] Le coin de la pièce que découvre le registre replié se voit (RoomCorner) : à mettre à vrai dès que le registre
## commence à se replier, à faux quand il est de nouveau ouvert. Faux : le coin n'est pas dessiné, le trait de séparation
## de la pièce est là, les décos d'étages du coin apparaissent d'un coup ; vrai : plus de trait, la pièce continue
## jusqu'au bord de l'écran et les stagiaires viennent poser les décos du coin.
static var corner_shown: bool = false

static var _driver: int = 0                 # le Background qui fait avancer l'heure (un seul, même s'il en existe deux)
static var _tex_cache: Dictionary = {}
static var _opaque_mat: ShaderMaterial
static var _swing_t0: float = -100.0        # instant (s) où l'on a touché la lampe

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
var _corner: RoomCorner
var _sky: Control
var _over: Control
# le ciel : des images posées une fois, qu'on déplace ou teinte (aucun redessin) ; le fondu entre deux ciels
var _sky0: TextureRect
var _sky1: TextureRect
var _sky_m0: String = ""
var _sky_m1: String = ""
var _stars: Array[TextureRect] = []
var _sun: TextureRect
var _moon: TextureRect
var _clouds: Array[TextureRect] = []
# la nuit : flaque de lumière chaude de la suspension (ajoutée) et reflet de lune sur le mur
var _pool: TextureRect
var _moon_patch: TextureRect
var _patch: TextureRect   # [decor] le carré de soleil sur le mur, derrière les pièces du décor (l'horloge)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# panneau de l'interface, à droite : un aplat copié sans mélange
	_panel = ColorRect.new()
	_panel.color = Ui.CABINET if Ui.tiroirs else Sketch.PAPER_DARK   # prototype « Tiroirs » : le bleu des classeurs de la pièce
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
	# [coin] le coin de la pièce que découvre le registre replié (de x 880 au bord droit), par-dessus le panneau
	_corner = RoomCorner.new()
	add_child(_corner)
	# [coin] fin
	# [porte] la porte de la salle d'attente : peinte fermée dans le fond ; ouverte, la salle d'attente et l'ombre de sa
	# file (SoulDoor), juste après le fond (la lumière de la nuit passe dessus comme sur le mur)
	add_child(SoulDoor.new())
	# [porte] fin
	# [decor] le carré de soleil sur le mur, puis les pièces du décor qui arrivent en cours de partie (DecorPieces),
	# derrière les marques des étages et les stagiaires (qui les apportent)
	_patch = _piece(self, "soleil_mur", rect_of("soleil_mur").position)
	_patch.visible = false
	add_child(DecorPieces.new("fond"))
	# [decor] fin
	# [etages] prototype : les marques des étages au mur (tubes, étagère, mobile, portrait), derrière l'âme
	if decor_progress:
		add_child(FloorMarks.new("fond"))
	# [etages] fin
	# [stagiaires] prototype (allumé par défaut) : les stagiaires squelettes au mur et au plafond, devant les marques et
	# les pièces du décor qu'ils apportent, derrière l'âme et la lampe
	if OfficeCrew.enabled:
		add_child(OfficeCrew.new("fond"))
	# [stagiaires] fin
	# la nuit, le reflet de lune sur le mur : le carré de soleil, pâle et bleuté
	_moon_patch = _piece(self, "soleil_mur", rect_of("soleil_mur").position)
	_moon_patch.visible = false
	# la nuit, la suspension éclaire la pièce : une flaque de lumière chaude, fondue sur le mur (elle réchauffe et
	# éclaircit le bleu de la nuit autour d'elle ; le reste de la pièce reste bleu)
	var lp: Dictionary = DecorData.LIGHT_POOL
	var lc: Color = lp["col"]
	var grad := Gradient.new()
	grad.set_color(0, Color(lc, 1.0))
	grad.set_color(1, Color(lc, 0.0))
	grad.add_point(0.45, Color(lc, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_pool = TextureRect.new()
	_pool.texture = gt
	_pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pool.stretch_mode = TextureRect.STRETCH_SCALE
	_pool.size = lp["size"]
	_pool.position = (lp["center"] as Vector2) - _pool.size * 0.5
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.visible = false
	add_child(_pool)
	# la boîte de la vitre de la fenêtre : ce qui s'y pose ne déborde pas. Ses images sont des nœuds qu'on déplace ou
	# qu'on teinte à chaque image : le ciel est fluide à la cadence de l'écran, sans être redessiné.
	_sky = Control.new()
	_sky.position = DecorData.GLASS.position
	_sky.size = DecorData.GLASS.size
	_sky.clip_contents = true
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	var o := -DecorData.GLASS.position
	_sky0 = _piece(_sky, "ciel_jour", rect_of("ciel_jour").position + o)
	_sky1 = _piece(_sky, "ciel_jour", rect_of("ciel_jour").position + o)
	for n: String in ["etoiles_a", "etoiles_b"]:
		_stars.append(_piece(_sky, n, rect_of(n).position + o))
	_sun = _piece(_sky, "soleil", Vector2.ZERO)
	_moon = _piece(_sky, "lune", Vector2.ZERO)
	for cl: Array in DecorData.CLOUDS:
		_clouds.append(_piece(_sky, String(cl[0]), Vector2.ZERO))
	# vitrage, lampe du guichet, séparateur
	_over = Control.new()
	_over.size = Vector2(1280.0, 720.0)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	# ([decor] le chat noir, ses « z », sa toilette : il dort sur le guichet depuis le 12 déc. 2026, ClockCat dans Counter)
	# toutes les images du décor chargées d'avance (création de la scène, qui fige déjà l'écran) : le ciel du moment
	# suivant, la pince qui se ferme, le bouton enfoncé… ne chargent rien pendant le jeu (le ciel du soir ou de la
	# nuit : une image de 6 à 20 ms de plus)
	for name: String in DecorData.PIECES:
		tex(name)
	_update_values()


func _process(delta: float) -> void:
	_t += delta
	if _driver == 0 or not is_instance_id_valid(_driver):
		_driver = get_instance_id()
	if forced_phase >= 0.0:
		phase = fposmod(forced_phase, 1.0)
	elif _driver == get_instance_id():
		phase = fposmod(phase + delta / DecorData.CYCLE_SECONDS, 1.0)
	# PERF : les teintes de l'heure changent lentement : 10 Hz (2 Hz sans mouvement). Le ciel (nuages, soleil, lune,
	# étoiles) n'est jamais redessiné : ses nœuds bougent à chaque image, fluides.
	var still := Access.reduced_motion
	_sky_acc += delta
	_over_acc += delta
	if _sky_acc >= (0.5 if still else 0.1):
		_sky_acc = 0.0
		_update_values()
	_place_sky()
	if _over_acc >= (0.25 if still else 0.05) or lamp_swing() != 0.0 or pet_k() > 0.0:
		_over_acc = 0.0
		_over.queue_redraw()


func _update_values() -> void:
	_v = values_at(phase)
	room_tint = _v["room"]
	lamp_on = _v["lamp"]
	night_k = moment_part(_v, "nuit")
	dawn_k = moment_part(_v, "aube")
	if _fond == null:
		return
	_fond.modulate = room_tint
	_corner.set_tint(room_tint)
	# la flaque de la suspension : franche la nuit, à peine le soir, rien le jour
	var lk := clampf((lamp_on - 0.3) / 0.7, 0.0, 1.0)
	_pool.visible = lk > 0.01
	_pool.modulate = Color(1.0, 1.0, 1.0, float(DecorData.LIGHT_POOL["strength"]) * lk * lk)
	# [decor] carré de soleil : il glisse doucement de l'aube au soir, se réchauffe, s'efface la nuit
	var patch: float = _v["patch"]
	_patch.visible = patch > 0.01
	if _patch.visible:
		var sl: Array = DecorData.PATCH_SLIDE
		var su := clampf(fposmod(phase - float(sl[0]), 1.0) / float(sl[1]), 0.0, 1.0)
		var pc: Color = (_v["patch_col"] as Color) * room_tint
		pc.a = patch
		_patch.modulate = pc
		_patch.position = rect_of("soleil_mur").position + (sl[2] as Vector2).lerp(sl[3], su)
	# le reflet de lune : tant que la lune est dans la vitre, plus net en pleine nuit ; il glisse avec elle
	var mp: Array = DecorData.MOON_PATH
	var mu := clampf((phase - float(mp[0])) / (float(mp[1]) - float(mp[0])), 0.0, 1.0)
	var mk := night_k * clampf(minf(mu, 1.0 - mu) / 0.12, 0.0, 1.0)
	_moon_patch.visible = mk > 0.01
	_moon_patch.modulate = Color(DecorData.MOON_PATCH["col"], float(DecorData.MOON_PATCH["alpha"]) * mk)
	var ps: Array = DecorData.PATCH_SLIDE
	_moon_patch.position = rect_of("soleil_mur").position + (DecorData.MOON_PATCH["offset"] as Vector2) \
		+ (ps[3] as Vector2).lerp(ps[2], mu)
	# le ciel : fondu entre deux ciels (texture changée seulement au passage d'un moment), nuages teintés
	var m0: String = _v["m0"]
	var m1: String = _v["m1"]
	if m0 != _sky_m0:
		_sky_m0 = m0
		_sky0.texture = tex("ciel_" + m0)
	if m1 != _sky_m1:
		_sky_m1 = m1
		_sky1.texture = tex("ciel_" + m1)
	var t: float = _v["t"]
	_sky1.visible = m1 != m0 and t > 0.0
	_sky1.modulate = Color(1.0, 1.0, 1.0, t)
	for c in _clouds:
		c.modulate = _v["cloud"]


## Part du moment `m` ("nuit", "aube"…) dans les valeurs `v` (values_at) : 1 en plein moment, 0 s'il n'y est pas.
static func moment_part(v: Dictionary, m: String) -> float:
	var t: float = v["t"]
	return (1.0 - t if String(v["m0"]) == m else 0.0) + (t if String(v["m1"]) == m else 0.0)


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

## Une image du décor posée comme nœud (TextureRect) dans `parent`, en `pos`, à la taille du jeu.
func _piece(parent: Control, name: String, pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = rect_of(name).size
	r.position = pos
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


## Pose une image mobile (`origin` de DecorData en `at`, repère de son parent).
static func _place(r: TextureRect, name: String, at: Vector2) -> void:
	var e: Dictionary = DecorData.PIECES[name]
	r.position = at - (e.get("origin", Vector2.ZERO) as Vector2)


## La vitre, à chaque image : étoiles qui scintillent, soleil couchant, lune, nuages (repère : coin de la vitre). Rien
## n'est redessiné : on déplace et on teinte des images déjà posées (fluide, quelques affectations).
func _place_sky() -> void:
	if _v.is_empty() or _sky0 == null:
		return
	var g := DecorData.GLASS
	var o := -g.position
	var still := Access.reduced_motion
	var st: float = _v["stars"]
	var tw := 0.0 if still else sin(_t * 0.9)
	for k in 2:
		_stars[k].visible = st > 0.01
		_stars[k].modulate = Color(1.0, 1.0, 1.0, st * (0.85 + (0.15 if k == 0 else -0.15) * tw))
	var sp: Array = DecorData.SUN_PATH
	_sun.visible = phase >= float(sp[0]) and phase <= float(sp[1])
	if _sun.visible:
		var u := (phase - float(sp[0])) / (float(sp[1]) - float(sp[0]))
		_place(_sun, "soleil", (sp[2] as Vector2).lerp(sp[3], u) + o)
	var mp: Array = DecorData.MOON_PATH
	_moon.visible = phase >= float(mp[0]) and phase <= float(mp[1])
	if _moon.visible:
		var u := (phase - float(mp[0])) / (float(mp[1]) - float(mp[0]))
		var c := Vector2(lerpf(float(mp[2]), float(mp[3]), u), float(mp[4]) - float(mp[5]) * sin(PI * u))
		_place(_moon, "lune", c + o)
	var i := 0
	for cl: Array in DecorData.CLOUDS:
		var x := float(cl[3]) if still else fposmod(float(cl[3]) + 30.0 + _t * float(cl[2]), g.size.x + 60.0) - 30.0
		_place(_clouds[i], String(cl[0]), Vector2(x, float(cl[1])))
		i += 1


## Le chat du guichet vient d'être caressé (Counter, une fois le chat acheté) : il ronronne sans se réveiller.
## On a tapé « chat » (EasterEggs) : le chat noir du guichet ouvre ses yeux jaunes, fait sa toilette, puis se rendort.
## (Point d'entrée commun ; l'animation est celle du chat : ClockCat, qui dort sur le guichet depuis le 12 déc. 2026.)
static func cat_groom() -> void:
	ClockCat.groom()


static func pet() -> void:
	ClockCat.pet()


## Force de la réaction à la caresse (0 au repos) : monte puis retombe (ClockCat.PET_TIME secondes).
static func pet_k() -> float:
	return ClockCat.pet_k()


func _draw_over() -> void:
	if _v.is_empty():
		return
	var tint := room_tint
	var still := Access.reduced_motion
	put(_over, "vitrage", Vector2.ZERO, tint)
	# (le carré de soleil et l'horloge : des nœuds posés plus bas, `_patch` et DecorPieces ; le chat : sur le guichet,
	# ClockCat dans Counter)
	# la lampe du guichet : jamais éteinte (de jour, une lueur discrète), son halo respire à peine ;
	# touchée, elle se balance autour de son point d'attache
	var sw := lamp_swing()
	var glow := lamp_on * (1.0 if still else 0.94 + 0.06 * sin(_t * 0.45))
	_over.draw_set_transform(DecorData.LAMP_PIVOT, sw, Vector2.ONE)
	put(_over, "halo_lampe", -DecorData.LAMP_PIVOT, Color(1.0, 1.0, 1.0, glow))
	put_at(_over, "lampe", DecorData.LAMP - DecorData.LAMP_PIVOT, tint.lerp(Color.WHITE, lamp_on))
	_over.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# séparateur entre la scène et le panneau (le registre replié, la pièce continue : pas de trait)
	if not corner_shown:
		Sketch.line(_over, Vector2(884, 0), Vector2(884, 720), Sketch.INK, 2.5, 12.0, 1.4)
		_over.draw_line(Vector2(881, 0), Vector2(881, 720), Color(Sketch.INK, 0.10), 3.0, true)
