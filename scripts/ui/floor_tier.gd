class_name FloorTier
extends Control
## Paliers d'un étage (11 déc. 2026, au lieu du doublement caché tous les 25 niveaux) : tous les FloorsData.TIER_SIZE
## niveaux, la production de l'étage est multipliée par FloorsData.TIER_MULT. Sur la ligne d'étage, une annotation dit le
## prochain palier et ce qu'il donne (« ×1,3 au niv. 20 ») ; quand on l'atteint, un coup de tampon violet s'abat sur le nom
## de la pièce. Posé par FloorRow, par-dessus son dessin cuit : il ne couvre que son annotation (sa bulle d'aide au
## survol, les clics passent à la ligne), le tampon déborde sur le nom sans prendre la souris.

const TEXT_RIGHT := 210.0               # l'annotation finit juste avant la colonne du bouton d'achat
const BASE_Y := 26.0                    # sur la ligne du nom court de l'étage (« 1er étage »)
const FS := 18
const MIN_FS := 13
const STAMP_AT := Vector2(112.0, 58.0)  # coup de tampon : sur le nom de la pièce (coordonnées de la ligne)
const STAMP_FS := 19
const STAMP_T := 1.7                    # temps à l'écran : il s'abat en 0,2 s, reste, s'efface sur les 0,4 dernières s

var index: int = 0
var _level: int = -1      # niveau vu au dernier achat (un palier franchi en achetant fait tomber le tampon)
var _key: String = ""
var _text: String = ""
var _fs: int = FS
var _acc: float = 0.0
var _stamp_left: float = 0.0
var _stamp_text: String = ""


func _init(i: int = 0) -> void:
	index = i
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	_level = Game.levels[index]
	Game.floor_bought.connect(_on_bought)
	_refresh()


## « 1,3 » : le multiplicateur d'un palier, à la française.
static func mult_text(m: float = FloorsData.TIER_MULT) -> String:
	var s := ("%.2f" % m).rstrip("0").rstrip(".")
	return s.replace(".", ",")


## L'annotation d'un étage à `n` niveaux : le prochain palier et ce qu'il donne.
static func hint_for(n: int) -> String:
	return "×%s au niv. %d" % [mult_text(), FloorsData.next_tier(n)]


## Bulle d'aide de l'annotation.
static func tip_for(n: int) -> String:
	return "Au niveau %d, la production de l'étage est multipliée par %s. Un palier tous les %d niveaux : le tampon est déjà encré." % [
		FloorsData.next_tier(n), mult_text(), FloorsData.TIER_SIZE]


func _on_bought(i: int) -> void:
	if i != index:
		return
	var n := Game.levels[index]
	var crossed := floori(n / float(FloorsData.TIER_SIZE)) - floori(maxi(_level, 0) / float(FloorsData.TIER_SIZE))
	_level = n
	if crossed > 0:
		_stamp_text = "PALIER ×%s" % mult_text() if crossed == 1 else "%d PALIERS" % crossed
		_stamp_left = STAMP_T
		Audio.sfx("stamp")
	_refresh()


func _process(delta: float) -> void:
	if _stamp_left > 0.0:
		_stamp_left = maxf(_stamp_left - delta, 0.0)
		queue_redraw()
	_acc += delta
	if _acc >= 0.2:
		_acc = 0.0
		_refresh()


## Relit le niveau (achat, réincarnation, chargement, contraste) : texte, taille de la zone, bulle d'aide.
func _refresh() -> void:
	# la pancarte d'un mini-jeu (Archives, Direction) se pose au même endroit : l'annotation lui laisse la place
	var on: bool = Game.is_unlocked(index) and not (get_parent() != null and get_parent().get("sign_ready") == true)
	var n := Game.levels[index]
	_level = n   # un niveau changé sans achat (réincarnation, chargement) ne fait jamais tomber de tampon
	var key := "%s|%d|%d" % [on, n, Access.version]
	if key == _key:
		return
	_key = key
	_text = hint_for(n) if on else ""
	_fs = Sketch.fit_size(Ui.hand, _text, FS, 92.0, MIN_FS) if _text != "" else FS
	var w := Ui.hand.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x if _text != "" else 0.0
	position = Vector2(TEXT_RIGHT - w, BASE_Y - _fs)
	size = Vector2(w, _fs + 6.0)
	tooltip_text = Ui.wrap_tip(tip_for(n)) if on else ""
	visible = on or _stamp_left > 0.0
	queue_redraw()


func _draw() -> void:
	if _text != "":
		draw_string(Ui.hand, Vector2(0.0, _fs), _text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _fs, Access.accent_col)
	if _stamp_left > 0.0:
		Sketch.stamp_blow(self, _stamp_text, STAMP_AT - position, STAMP_FS, Access.accent_col, -0.08, STAMP_T - _stamp_left, _stamp_left)
