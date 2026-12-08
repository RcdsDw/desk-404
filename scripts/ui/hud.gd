class_name Hud
extends Control
## Bandeau des monnaies de la scène principale (en haut à gauche) : « icône + montant » pour chaque monnaie, production
## écrite en petit à côté du total (« +12 /s »), état de la colle de l'Atelier après la Poussière.
## Aucun nom de monnaie n'y est écrit : le nom complet s'affiche au survol de l'icône ou du montant (infobulle native de
## Godot, portée par un petit Control transparent par monnaie, qui l'annonce aussi aux lecteurs d'écran avec le montant).
## Rien n'est redessiné tant que les textes ne changent pas.

signal total_clicked   # clic gauche sur le total d'Éclats ou sa production (curiosité « ee_counter »)

const X := 32.0                 # bord gauche des icônes
const TOTAL_FS := 50            # total d'Éclats (Special Elite)
const TOTAL_BASE := 66.0        # ligne de base du total
const TOTAL_ICON := 40.0
const RATE_FS := 20             # « +12 /s », sur la même ligne de base que le total
const RATE_GAP := 14.0
const ROW_FS := 18              # Poussière, Tampons, Sceaux (Patrick Hand)
const ROW_BASE := 94.0          # ligne de base de la première rangée sous le total
const ROW_PITCH := 26.0
const META_GAP := 22.0          # écart entre Tampons et Sceaux
const MAX_RIGHT := 466.0        # le mot de service commence à x 470
const BOTTOM := 126.0           # bas du bandeau quand les deux rangées sont affichées (la fiche d'âme commence à y 156)
## Léger liseré crème autour des chiffres et des icônes (3 px de chaque côté, aucune plaque) : le bandeau est posé sur le
## mur peint du décor, plus sombre au coin et la nuit ; le texte se lit contre ce liseré (≥ 7:1), quel que soit le mur.
const HALO := 6

var _total: String = "0"
var _rate: String = ""
var _pn: String = ""
var _glue: String = ""
var _tk: String = ""
var _se: String = ""
var _key: String = ""
var _tips: Dictionary = {}       # "ee" | "rate" | "pn" | "tk" | "se" -> Control transparent qui porte l'infobulle
var _pop: float = 1.0:           # petit gonflement du total quand une âme est servie
	set(value):
		_pop = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(MAX_RIGHT, BOTTOM + 4.0)
	_add_tip("ee", CurrencyIcons.name_of(CurrencyIcons.EE), true)
	_add_tip("rate", "%s par seconde" % CurrencyIcons.name_of(CurrencyIcons.EE), true)
	_add_tip("pn", CurrencyIcons.name_of(CurrencyIcons.PN), false)
	_add_tip("tk", CurrencyIcons.name_of(CurrencyIcons.TK), false)
	_add_tip("se", CurrencyIcons.name_of(CurrencyIcons.SE), false)


func _ready() -> void:
	refresh()


func _add_tip(key: String, tip: String, clickable: bool) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.tooltip_text = tip
	c.visible = false
	if clickable:
		c.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				total_clicked.emit())
	add_child(c)
	_tips[key] = c


## Relit l'état du jeu (à appeler à 10 Hz) ; ne redessine que si un texte affiché a changé.
func refresh() -> void:
	var total := Game.ee.format()
	var rate := "%s/s" % Game.total_prod().format()   # « 2.32M/s » : pas de « + » devant (demande de l'utilisateur, 8 déc.)
	var pn := ""
	var glue := ""
	if Game.levels[Game.F_WORKSHOP] >= 1:
		pn = Game.pn.format()
		if Game.has_job() and bool(Game.current_job.get("assembled", false)):
			var per_s := Game.repair_pn_rate()
			glue = glue_text(BigNum.from_float(per_s).format() if per_s > 0.0 else "")
	var tk := str(Game.tk) if Game.tk > 0 else ""
	var se := str(Game.se) if Game.se > 0 else ""
	var key := "|".join(PackedStringArray([total, rate, pn, glue, tk, se, str(Access.version)]))
	if key == _key:
		return
	_key = key
	_total = total
	_rate = rate
	_pn = pn
	_glue = glue
	_tk = tk
	_se = se
	_place_tips()
	queue_redraw()


## Le total gonfle un instant (âme servie). Sans effet en mouvements réduits.
func pop() -> void:
	if Access.reduced_motion:
		return
	var tw := create_tween()
	tw.tween_property(self, "_pop", 1.06, 0.07)
	tw.tween_property(self, "_pop", 1.0, 0.22).set_trans(Tween.TRANS_SINE)


# --- Mise en page (statique : les tests mesurent les pires cas sans instancier la scène) ---------------

## État de la colle affiché après la Poussière : débit consommé, ou colle à sec si `per_second` est vide.
static func glue_text(per_second: String) -> String:
	return "   ·   colle : −%s /s" % per_second if per_second != "" else "   ·   colle à sec : ralenti"


## Largeur de `s` si chaque chiffre avait la largeur du plus large : ce qui suit le total ne tremble pas quand il défile.
static func steady_width(s: String, font_size: int, f: Font) -> float:
	var wide := "0"
	var wide_w := 0.0
	for d in "0123456789":
		var dw := f.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if dw > wide_w:
			wide_w = dw
			wide = d
	var t := ""
	for ch in s:
		t += wide if (ch >= "0" and ch <= "9") else ch
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## x du premier chiffre du total (après l'icône et son écart).
static func number_x() -> float:
	return X + CurrencyIcons.width("{ee} ", TOTAL_FS, Ui.title, TOTAL_ICON)


## x où commence « +12 /s ».
static func rate_x(total: String) -> float:
	return number_x() + steady_width(total, TOTAL_FS, Ui.title) + RATE_GAP


## Bord droit de la ligne du total.
static func total_right(total: String, rate: String) -> float:
	return rate_x(total) + Ui.body.get_string_size(rate, HORIZONTAL_ALIGNMENT_LEFT, -1, RATE_FS).x


## Bord droit de la rangée Poussière (avec l'état de la colle).
static func pn_right(pn: String, glue: String) -> float:
	return X + 2.0 + CurrencyIcons.width("{pn} " + pn + glue, ROW_FS)


## Bord droit de la rangée Tampons / Sceaux.
static func meta_right(tk: String, se: String) -> float:
	var x := X + 2.0
	if tk != "":
		x += CurrencyIcons.width("{tk} " + tk, ROW_FS)
	if se != "":
		x += (META_GAP if tk != "" else 0.0) + CurrencyIcons.width("{se} " + se, ROW_FS)
	return x


func _meta_base() -> float:
	return ROW_BASE + (ROW_PITCH if _pn != "" else 0.0)


## Pose les zones d'infobulle sur « icône + montant » de chaque monnaie affichée.
func _place_tips() -> void:
	var row_h := CurrencyIcons.icon_size(ROW_FS) + 6.0
	_set_tip("ee", Rect2(X - 2.0, TOTAL_BASE - TOTAL_ICON, number_x() - X + Ui.title.get_string_size(_total, HORIZONTAL_ALIGNMENT_LEFT, -1, TOTAL_FS).x + 4.0, TOTAL_ICON + 6.0))
	_set_tip("rate", Rect2(rate_x(_total) - 3.0, TOTAL_BASE - RATE_FS, total_right(_total, _rate) - rate_x(_total) + 6.0, RATE_FS + 8.0))
	_set_tip("pn", Rect2(X - 1.0, ROW_BASE - row_h + 5.0, CurrencyIcons.width("{pn} " + _pn, ROW_FS) + 6.0, row_h) if _pn != "" else Rect2())
	var x := X + 2.0
	var base := _meta_base()
	if _tk != "":
		var w := CurrencyIcons.width("{tk} " + _tk, ROW_FS)
		_set_tip("tk", Rect2(x - 3.0, base - row_h + 5.0, w + 6.0, row_h))
		x += w + META_GAP
	else:
		_set_tip("tk", Rect2())
	_set_tip("se", Rect2(x - 3.0, base - row_h + 5.0, CurrencyIcons.width("{se} " + _se, ROW_FS) + 6.0, row_h) if _se != "" else Rect2())
	# lecteurs d'écran : chaque zone annonce le nom de la monnaie et son montant (aucun nom n'est écrit dans le bandeau)
	var amounts := {"ee": _total, "rate": _rate, "pn": _pn, "tk": _tk, "se": _se}
	for key: String in amounts:
		var c: Control = _tips[key]
		c.accessibility_name = "%s : %s" % [c.tooltip_text, amounts[key]]


func _set_tip(key: String, r: Rect2) -> void:
	var c: Control = _tips[key]
	c.visible = r.size != Vector2.ZERO
	c.position = r.position
	c.size = r.size


func _draw() -> void:
	var ink: Color = Access.ink_col
	var halo := Access.paper(Sketch.CREAM)
	# total : icône + nombre, gonflés ensemble autour du pied de l'icône
	var pivot := Vector2(X, TOTAL_BASE + 10.0)
	draw_set_transform(pivot, 0.0, Vector2(_pop, _pop))
	CurrencyIcons.text(self, "{ee} " + _total, Vector2(X, TOTAL_BASE) - pivot, TOTAL_FS, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Ui.title, null, TOTAL_ICON, HALO, halo)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string_outline(Ui.body, Vector2(rate_x(_total), TOTAL_BASE), _rate, HORIZONTAL_ALIGNMENT_LEFT, -1.0, RATE_FS, HALO, halo)
	Sketch.text(self, _rate, Vector2(rate_x(_total), TOTAL_BASE), RATE_FS, ink)
	if _pn != "":
		CurrencyIcons.text(self, "{pn} " + _pn + _glue, Vector2(X + 2.0, ROW_BASE), ROW_FS, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, HALO, halo)
	var x := X + 2.0
	var base := _meta_base()
	if _tk != "":
		x += CurrencyIcons.text(self, "{tk} " + _tk, Vector2(x, base), ROW_FS, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, HALO, halo) + META_GAP
	if _se != "":
		CurrencyIcons.text(self, "{se} " + _se, Vector2(x, base), ROW_FS, ink, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, HALO, halo)
