class_name FloorTier
extends Control
## Paliers d'un étage (11 déc. 2026, au lieu du doublement caché tous les 25 niveaux) : tous les FloorsData.TIER_SIZE
## niveaux, la production de l'étage est multipliée par FloorsData.TIER_MULT. Le prochain palier et ce qu'il donne sont
## dans la bulle de l'étage, avec ses autres bonus (`tip_line`, FloorRow.tip_bonus) : plus rien d'écrit sur la ligne
## (11 déc. 2026, « ne mets pas ×1,3 au niveau 10 sur l'immeuble, tu le laisses dans le hover »). Quand on atteint un
## palier en achetant, un coup de tampon rouge s'abat sur le nom de la pièce. Posé par FloorRow, par-dessus son dessin
## cuit : il ne prend jamais la souris et ne se montre que le temps du tampon.

const STAMP_AT := Vector2(112.0, 58.0)  # coup de tampon : sur le nom de la pièce (coordonnées de la ligne)
const STAMP_FS := 19
const STAMP_T := 1.7                    # temps à l'écran : il s'abat en 0,2 s, reste, s'efface sur les 0,4 dernières s

var index: int = 0
var _level: int = -1      # niveau vu au dernier achat (un palier franchi en achetant fait tomber le tampon)
var _acc: float = 0.0
var _stamp_left: float = 0.0
var _stamp_text: String = ""


func _init(i: int = 0) -> void:
	index = i
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	_level = Game.levels[index]
	Game.floor_bought.connect(_on_bought)
	_refresh()


## « 1,3 » : le multiplicateur d'un palier, à la française.
static func mult_text(m: float = FloorsData.TIER_MULT) -> String:
	var s := ("%.2f" % m).rstrip("0").rstrip(".")
	return s.replace(".", ",")


## Le prochain palier d'un étage à `n` niveaux et ce qu'il donne, en une ligne de bonus pour sa bulle.
static func tip_line(n: int) -> String:
	return "Production ×%s au niveau %d" % [mult_text(), FloorsData.next_tier(n)]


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
		if _stamp_left <= 0.0:
			_refresh()   # le tampon s'est effacé : on se cache
		queue_redraw()
	_acc += delta
	if _acc >= 0.2:
		_acc = 0.0
		_refresh()


## Relit le niveau (achat, réincarnation, chargement) : un niveau changé sans achat ne fait jamais tomber de tampon.
## Visible le temps du coup de tampon seulement.
func _refresh() -> void:
	_level = Game.levels[index]
	visible = _stamp_left > 0.0


func _draw() -> void:
	if _stamp_left > 0.0:
		Sketch.stamp_blow(self, _stamp_text, STAMP_AT - position, STAMP_FS, Access.stamp_col, -0.08, STAMP_T - _stamp_left, _stamp_left)
