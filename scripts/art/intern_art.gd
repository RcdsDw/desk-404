class_name InternArt
extends RefCounted
## Les stagiaires squelettes de l'Atelier, en style V3 : des pantins de papier en pièces rigides (images de
## `res://art/atelier/`, mesures dans `InternRoster`, le tout produit par `dev/styles/v3_src/export_squelettes.py`),
## animés par le code. Un pantin = une ombre, un corps (pose « repos » ou « travail »), une tête posée sur le cou et,
## au travail, un bras articulé (épaule, coude) : le pinceau trempe dans le pot, se lève, bat trois fois, recommence.
## Dix stagiaires, chacun une fois dans la rangée (`InternRoster.ROW`). En attendant, celui qui s'ennuie pique du nez
## (son « z » monte) et la mélomane bat la mesure (une note s'envole de son casque).
## Rien n'est dessiné en vecteur : cinq rectangles texturés par stagiaire au plus, sans état à entretenir entre deux images.
## Avec « mouvement réduit » (`Access.reduced_motion`), chaque pose est fixe.
##
## Usage (vue de l'Atelier) : une instance par vue ; `watch()` puis `draw()` pour chaque place de la rangée.
## `pose()` et `bounds()` donnent la géométrie sans rien dessiner (tests).

enum Mood {
	WAIT,    ## établi vide : ils attendent, se balancent ; celui qui s'ennuie pique du nez
	WATCH,   ## on pose les fragments : ils regardent, et sursautent à chaque fragment posé
	WORK,    ## recollage : le pot dans une main, le pinceau dans l'autre
	CHEER,   ## objet réparé : petits sauts de joie
}

const FEET_Y := 602.0        # ligne des pieds dans la vue de l'Atelier (832 × 612)
const SIZE := 0.97           # échelle générale : le plus grand mesure 70 px
const MAX_SPACING := 90.0    # écart entre deux stagiaires, tant que la rangée tient dans ROW_WIDTH
const ROW_WIDTH := 700.0
const TOP_LIMIT := 529.0     # pendant le recollage, rien ne monte plus haut : le texte d'alerte est écrit à y = 522
const GLUE := Color("#a3a7c0")
const KICK_DUR := 0.34       # durée du sursaut (s), suivi d'un petit tassement
const MINI_TILT := [-5.0, 3.0, -2.0, 4.0, -3.0]   # petits crânes des lignes d'étage : chacun penche à sa façon
const BEAT_HZ := 1.6         # la mélomane bat la mesure : temps par seconde (96 à la minute)…
const NOTE_RATE := 0.45      # … et une note s'envole de son casque toutes les 2,2 s
const NOTE_FROM := Vector2(20.0, -24.0)   # d'où part la note : au-dessus de l'écouteur droit, dans le repère de la tête

static var _cache: Dictionary = {}   # nom de pièce -> Texture2D (ou null si l'image manque)

var _placed: int = -1          # fragments en place au dernier dessin
var _kick_at: float = -100.0   # instant (horloge de la vue) du dernier fragment posé


## Image d'une pièce, filtrée avec ses mipmaps quel que soit le réglage de la vue qui la dessine. Null si elle manque.
static func texture(part: String) -> Texture2D:
	if _cache.has(part):
		return _cache[part]
	var out: Texture2D = null
	var path := InternRoster.DIR + part + ".png"
	if ResourceLoader.exists(path):
		var src := load(path) as Texture2D
		if src != null:
			var ct := CanvasTexture.new()
			ct.diffuse_texture = src
			ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			out = ct
	_cache[part] = out
	return out


## Abscisse de la place `i` d'une rangée de `count` stagiaires centrée sur `center`.
static func slot_x(i: int, count: int, center: float) -> float:
	var spacing := minf(MAX_SPACING, ROW_WIDTH / float(maxi(count, 1)))
	return center + (float(i) - float(count - 1) * 0.5) * spacing


## Le personnage qui occupe la place `idx` (entrée de `InternRoster.INTERNS`).
static func who(idx: int) -> Dictionary:
	return InternRoster.INTERNS[InternRoster.ROW[posmod(idx, InternRoster.ROW.size())]]


## Angles du bras qui travaille à la phase `u` (0..1) de son cycle : x = bras, y = avant-bras (degrés), z = 1 quand le
## pinceau est dans le pot, 0 quand il est levé. Il trempe, touille, se lève, puis bat trois fois.
static func arm_angles(u: float) -> Vector3:
	var w := 0.0
	var beat := 0.0
	if u < 0.16:
		w = smoothstep(0.0, 0.16, u)
	elif u < 0.30:
		w = 1.0
	elif u < 0.44:
		w = 1.0 - smoothstep(0.30, 0.44, u)
	else:
		var v := (u - 0.44) / 0.56
		beat = sin(v * TAU * 3.0) * minf(1.0, minf(v, 1.0 - v) * 8.0)
	var a := InternRoster.STROKE.lerp(InternRoster.DIP, w)
	a.x += beat * 5.0
	a.y += beat * InternRoster.BEAT
	if u >= 0.16 and u < 0.30:
		a.y += sin((u - 0.16) / 0.14 * TAU * 2.0) * 5.0
	return Vector3(a.x, a.y, w)


## Le balancement de la tête de celle qui écoute de la musique à l'instant `t` : x = inclinaison (radians, un côté à
## chaque temps), y = de combien elle plonge (px à l'échelle 1, au plus bas sur le temps). Sert aussi dans le bureau.
static func groove(t: float) -> Vector2:
	var s := sin(t * PI * BEAT_HZ)
	return Vector2(s * 0.07, s * s * 1.6)


## À appeler à chaque dessin avec le nombre de fragments en place : un fragment de plus, et la rangée sursaute.
func watch(placed: int, t: float) -> void:
	if _placed >= 0 and placed > _placed:
		_kick_at = t
	_placed = placed


## La pose du stagiaire de la place `idx`, pieds en `feet`, à l'instant `t` : les matrices de ses pièces dans le repère
## de la vue (`shadow`, `body`, `head`, et au travail `upper`, `fore`), ses images (`parts` : [nom, matrice] dans l'ordre
## du dessin), `z` (phase du « z » de celui qui s'ennuie, -1 sinon), `note` (opacité de la note de la mélomane, qui est
## alors la dernière pièce ; -1 sinon) et `drop` (goutte de colle : x, y, opacité). `still` fige la pose (mouvement réduit).
func pose(feet: Vector2, idx: int, mood: Mood, t: float, still: bool) -> Dictionary:
	var me := who(idx)
	var id: String = me["id"]
	var music := String(me.get("quirk", "")) == "musique"
	# ceux qui reviennent dans la rangée sont un peu plus petits que leur premier exemplaire
	var k: float = float(me["scale"]) * SIZE * (1.0 if idx < InternRoster.INTERNS.size() else 0.95)
	var ph := float(idx) * 1.9
	var base_tilt := deg_to_rad(float(me["tilt"]))
	var sway := 0.0       # le corps penche autour des pieds (radians)
	var hop := 0.0        # saut (px)
	var stretch := 1.0    # étirement vertical
	var tilt := base_tilt
	var lift := 0.0       # la tête se décolle du cou (px)
	var arm := Vector3(InternRoster.STROKE.x, InternRoster.STROKE.y, 0.0)
	var z := -1.0
	var note := -1.0      # la note de la mélomane : où elle en est de son envol (0..1), -1 sinon
	var drop := Vector3.ZERO
	match mood:
		Mood.WAIT:
			if bool(me["bored"]):
				z = 0.5
			if music:
				note = 0.5
			if not still:
				sway = sin(t * 1.3 + ph) * 0.04
				if music:
					# elle bat la mesure : la tête penche d'un côté à chaque temps et plonge un peu
					var g := groove(t + ph)
					tilt += g.x
					lift = -g.y
					note = fposmod(t * NOTE_RATE + float(idx) * 0.37, 1.0)
				else:
					tilt += sin(t * 0.9 + ph * 1.7) * 0.05
				if bool(me["bored"]):
					# il pique du nez, lentement, puis se redresse d'un coup
					z = fposmod(t * 0.3 + float(idx) * 0.37, 1.0)
					var nod := smoothstep(0.0, 0.78, z) if z < 0.78 else 1.0 - smoothstep(0.78, 0.9, z)
					tilt += nod * 0.15
					lift = -nod * 1.2
		Mood.WATCH:
			if not still:
				sway = sin(t * 1.3 + ph) * 0.03
				tilt += sin(t * 0.9 + ph * 1.7) * 0.04
				var age := t - _kick_at - float(idx) * 0.045
				if age >= 0.0 and age < KICK_DUR:
					var s := sin(PI * age / KICK_DUR)
					hop = 7.0 * s
					stretch = 1.0 + 0.07 * s
					lift = 1.6 * s
				elif age >= KICK_DUR and age < KICK_DUR + 0.12:
					stretch = 1.0 - 0.05 * sin(PI * (age - KICK_DUR) / 0.12)
		Mood.CHEER:
			if not still:
				var u := fposmod(t * 1.9 - float(idx) * 0.17, 1.0)
				var s := sin(PI * clampf(u / 0.55, 0.0, 1.0))
				hop = 6.5 * s
				stretch = 1.0 + 0.05 * s
				lift = 1.2 * s
				tilt += sin(t * 3.8 + ph) * 0.09
		Mood.WORK:
			tilt = base_tilt * 0.4 + deg_to_rad(5.0)
			if not still:
				# chacun son tempo : le rang ne bat pas en mesure, et celui qui s'ennuie traîne
				var period := (2.3 + 0.35 * float((idx * 3) % 4)) * (1.3 if bool(me["bored"]) else 1.0)
				var u := fposmod(t / period + float(idx) * 0.37, 1.0)
				arm = arm_angles(u)
				var beat := (arm.y - lerpf(InternRoster.STROKE.y, InternRoster.DIP.y, arm.z)) / InternRoster.BEAT
				sway = lerpf(0.03, -0.035, arm.z)
				tilt = base_tilt * 0.4 + deg_to_rad(lerpf(5.0, -7.0, arm.z)) + beat * 0.035 * (1.0 - arm.z)
				hop = absf(beat) * 0.8 * (1.0 - arm.z)
				if u >= 0.44 and u < 0.64:
					drop.z = 1.0 - (u - 0.44) / 0.2
	var body := Transform2D(sway, Vector2(k, k * stretch), 0.0, feet + Vector2(0.0, -hop))
	var head := body * Transform2D(tilt, InternRoster.NECK + Vector2(0.0, -lift))
	var shadow := Transform2D(0.0, Vector2(k, k) * (1.0 - hop * 0.02), 0.0, feet)
	var out := {"who": me, "scale": k, "shadow": shadow, "body": body, "head": head, "z": z, "note": -1.0, "drop": drop}
	var parts: Array = [["ombre", shadow], [id + ("_travail" if mood == Mood.WORK else "_repos"), body], [id + "_tete", head]]
	if note >= 0.0:
		# la note monte de l'écouteur en ondulant, grandit un peu et s'efface ; en mouvement réduit, elle reste à mi-chemin
		var from: Vector2 = head * NOTE_FROM
		var at := from + Vector2(2.0 + 6.0 * note + sin(note * TAU) * 1.5, -3.0 - 18.0 * note)
		var nk := k * (0.85 + 0.25 * note)
		parts.append(["note", Transform2D(sin(note * TAU * 1.5) * 0.2, Vector2(nk, nk), 0.0, at)])
		out["note"] = 1.0 if still else sin(note * PI)
	if mood == Mood.WORK:
		var upper := body * Transform2D(deg_to_rad(arm.x), InternRoster.SHOULDER)
		var fore := upper * Transform2D(deg_to_rad(arm.y), InternRoster.ELBOW)
		out["upper"] = upper
		out["fore"] = fore
		parts.append(["bras_haut", upper])
		parts.append(["avant_bras", fore])
		if drop.z > 0.0:
			# la goutte tombe d'où le pinceau s'est levé
			var up0 := body * Transform2D(deg_to_rad(InternRoster.STROKE.x), InternRoster.SHOULDER)
			var tip: Vector2 = up0 * Transform2D(deg_to_rad(InternRoster.STROKE.y), InternRoster.ELBOW) * InternRoster.BRUSH_TIP
			var q := 1.0 - drop.z
			drop.x = tip.x
			drop.y = tip.y + 2.0 + 16.0 * q * q
			out["drop"] = drop
	out["parts"] = parts
	return out


## Boîte englobante d'une pose, dans le repère de la vue : l'enveloppe convexe de chaque pièce (`hull` de la table),
## passée par sa matrice. L'ombre au sol n'est comptée que si `with_shadow`.
static func bounds(p: Dictionary, with_shadow: bool = false) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for entry: Array in p["parts"]:
		if entry[0] == "ombre" and not with_shadow:
			continue
		var xf: Transform2D = entry[1]
		for v: Vector2 in InternRoster.PARTS[entry[0]]["hull"]:
			var w := xf * v
			lo = lo.min(w)
			hi = hi.max(w)
	return Rect2(lo, hi - lo)


## Dessine le stagiaire de la place `idx` sur `ci`, pieds en `feet`. `t` est l'horloge de la vue (elle ne tourne pas
## avec « mouvement réduit »).
func draw(ci: CanvasItem, feet: Vector2, idx: int, mood: Mood, t: float) -> void:
	var p := pose(feet, idx, mood, t, Access.reduced_motion)
	for entry: Array in p["parts"]:
		_part(ci, entry[0], entry[1], float(p["note"]) if entry[0] == "note" else 1.0)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var k: float = p["scale"]
	var drop: Vector3 = p["drop"]
	if drop.z > 0.0:
		ci.draw_circle(Vector2(drop.x, drop.y), 1.7 * k, Color(GLUE, 0.9 * drop.z))
	var z: float = p["z"]
	if z >= 0.0:
		# le « z » de celui qui s'ennuie : il monte du coin du crâne et s'efface
		var from: Vector2 = (p["head"] as Transform2D) * Vector2(15.0, -27.0)
		var a := 1.0 if Access.reduced_motion else sin(z * PI)
		ci.draw_string(Ui.hand, from + Vector2(3.0 + 9.0 * z, -1.0 - 13.0 * z), "z", HORIZONTAL_ALIGNMENT_LEFT, -1,
				int(15.0 + 7.0 * z), Color(Access.soft_col, a))


## Le petit crâne des lignes d'étage (un par niveau), centré en `p`. `rank` le penche un peu, toujours de la même façon.
static func draw_mini(ci: CanvasItem, p: Vector2, rank: int = 0) -> void:
	var tex := texture("mini_crane")
	if tex == null:
		return
	var info: Dictionary = InternRoster.PARTS["mini_crane"]
	ci.draw_set_transform(p, deg_to_rad(MINI_TILT[posmod(rank, MINI_TILT.size())]), Vector2.ONE)
	ci.draw_texture_rect(tex, Rect2(-(info["origin"] as Vector2), info["size"]), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _part(ci: CanvasItem, part: String, xf: Transform2D, alpha: float = 1.0) -> void:
	var tex := texture(part)
	if tex == null:
		return
	var info: Dictionary = InternRoster.PARTS[part]
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect(tex, Rect2(-(info["origin"] as Vector2), info["size"]), false, Color(1.0, 1.0, 1.0, alpha))
