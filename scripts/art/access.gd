class_name Access
extends RefCounted
## Options d'accessibilité globales : contraste élevé et mouvements réduits (persistées dans user://display.cfg).
## Les composants lisent `Access.high_contrast` / `Access.reduced_motion` ; l'écran Réglages appelle
## `Access.set_high_contrast(v)` / `Access.set_reduced_motion(v)` (ils sauvegardent et émettent `changed`).
## Le contraste élevé ne change pas la palette : il durcit le texte (INK pur), éclaircit les fonds de lecture
## et épaissit les contours.

const PATH := "user://display.cfg"
const SECTION := "access"

static var high_contrast: bool = false
static var reduced_motion: bool = false
## Chemin du fichier (les tests le détournent pour ne pas toucher aux vrais réglages).
static var path: String = PATH

static var _loaded: bool = false

## Couleurs de texte « vivantes » (suivent le contraste élevé) : à utiliser pour tout texte de lecture.
## Palette V3 : encre brune, jamais de gris neutre. Mesurées par dev/a11y_test sur chaque fond du jeu (≥ 4,5:1).
## soft_col : texte secondaire (brun plus clair que l'encre) ; alert_col : coût inabordable / alerte (brique sombre) ;
## accent_col : ACCENT assombri pour le texte et l'anneau de focus (ardoise violette).
const SOFT := Color("#564a44")
const ALERT := Color("#6c342e")
const ACCENT_TEXT := Color("#50476f")
static var ink_col: Color = Color("#443b37")
static var soft_col: Color = SOFT
static var alert_col: Color = ALERT
static var accent_col: Color = ACCENT_TEXT
## stamp_col : le rouge des tampons (Sketch.STAMP_INK), pour tous les tampons du jeu, le cercle au stylo de la colonne
## et les bonus écrits en rouge ; plus foncé en contraste élevé.
static var stamp_col: Color = Sketch.STAMP_INK


static func _apply() -> void:
	if high_contrast:
		ink_col = Color("#25201e")
		soft_col = Color("#25201e")
		alert_col = Color("#4e211c")
		accent_col = Color("#332b52")
		stamp_col = Sketch.STAMP_INK.darkened(0.25)
	else:
		ink_col = Color("#443b37")
		soft_col = SOFT
		alert_col = ALERT
		accent_col = ACCENT_TEXT
		stamp_col = Sketch.STAMP_INK


static func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(path) == OK:
		high_contrast = bool(cf.get_value(SECTION, "high_contrast", false))
		reduced_motion = bool(cf.get_value(SECTION, "reduced_motion", false))
	_loaded = true
	_apply()


## Charge une seule fois (appelé par les composants au besoin).
static func ensure_loaded() -> void:
	if not _loaded:
		load_settings()


static func save_settings() -> void:
	var cf := ConfigFile.new()
	# on préserve les autres clés éventuelles du fichier (autres réglages d'affichage)
	cf.load(path)
	cf.set_value(SECTION, "high_contrast", high_contrast)
	cf.set_value(SECTION, "reduced_motion", reduced_motion)
	cf.save(path)


## À brancher sur les cases à cocher de l'écran Réglages (PHASE 2).
static func set_high_contrast(on: bool) -> void:
	high_contrast = on
	_apply()
	save_settings()
	_notify()


static func set_reduced_motion(on: bool) -> void:
	reduced_motion = on
	save_settings()
	_notify()


## Compteur incrémenté à chaque changement de réglage : les composants qui mettent leur rendu en cache
## comparent `Access.version` à leur dernière valeur vue (pas de rappels stockés : rien ne survit aux nœuds).
static var version: int = 0


static func _notify() -> void:
	version += 1


# --- Aides de rendu ------------------------------------------------------------

## Texte courant : INK pur en contraste élevé, sinon la couleur demandée.
static func text_col(c: Color) -> Color:
	return Color(Sketch.INK.darkened(0.45), c.a) if high_contrast else c


## Texte secondaire (INK_SOFT) : jamais plus clair que INK en contraste élevé.
static func soft(c: Color = Sketch.INK_SOFT) -> Color:
	return Sketch.INK.darkened(0.2) if high_contrast else c


## Fond de lecture : plus clair en contraste élevé.
static func paper(c: Color) -> Color:
	return c.lerp(Color.WHITE, 0.45).lerp(Sketch.CREAM, 0.2) if high_contrast else c


## Épaisseur de contour.
static func line_w(w: float) -> float:
	return w * 1.5 if high_contrast else w


## Durée d'animation : 0 si mouvements réduits.
static func dur(seconds: float) -> float:
	return 0.0 if reduced_motion else seconds


# --- Contraste et daltonisme (utilisés par dev/a11y_test.gd) -------------------------

static func _lin(v: float) -> float:
	return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)


static func luminance(c: Color) -> float:
	return 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b)


## Rapport de contraste WCAG entre deux couleurs opaques.
static func ratio(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Composition d'une couleur (alpha) sur un fond opaque.
static func over(fg: Color, bg: Color) -> Color:
	return Color(bg.r + (fg.r - bg.r) * fg.a, bg.g + (fg.g - bg.g) * fg.a, bg.b + (fg.b - bg.b) * fg.a, 1.0)


## Simule un daltonisme : "protan", "deutan" ou "tritan" (matrices de Viénot/Machado, espace linéaire).
static func simulate(c: Color, kind: String) -> Color:
	var r := _lin(c.r)
	var g := _lin(c.g)
	var b := _lin(c.b)
	var m: Array
	match kind:
		"protan":
			m = [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998]
		"deutan":
			m = [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881]
		_:
			m = [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900]
	var nr := clampf(m[0] * r + m[1] * g + m[2] * b, 0.0, 1.0)
	var ng := clampf(m[3] * r + m[4] * g + m[5] * b, 0.0, 1.0)
	var nb := clampf(m[6] * r + m[7] * g + m[8] * b, 0.0, 1.0)
	return Color(_gam(nr), _gam(ng), _gam(nb), c.a)


static func _gam(v: float) -> float:
	return v * 12.92 if v <= 0.0031308 else 1.055 * pow(v, 1.0 / 2.4) - 0.055
