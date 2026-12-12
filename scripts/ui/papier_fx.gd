class_name PapierFx
extends Control
## Les coups de tampon du registre agrafé (la colonne de droite), posés sur une rangée, au rouge des tampons
## (Access.stamp_col). Plus de coup de tampon à chaque achat (11 déc. 2026) : quand on achète le dernier niveau d'une
## amélioration, CLASSÉ s'abat à la place du bouton et y reste (la rangée le reprend tel quel : PapierRows) ; quand un
## étage passe un palier, « PALIER ×… » s'abat sur le nom, sauf si la ligne porte déjà le sien (FloorTier, sur main :
## c'est lui qui le pose). C'est le geste du tampon CLASSÉ de la fiche d'âme (Sketch.stamp_blow) : mouvements réduits,
## il est posé d'un coup. Calque à part (la rangée d'étage, elle, est cuite en texture) : il ne se redessine que pendant
## un coup.

const LAND_T := 0.45    # CLASSÉ : il s'abat (0,2 s), se pose, puis la rangée le garde à sa place
const TIER_T := 1.6     # durée du coup de palier (s)

var _row: Control
var _is_floor: bool = true
var _blows: Array = []   # [mot, centre, taille, angle, instant du coup, durée, reste posé]
var _last_lvl: int = 0
var _clock: float = 0.0
var _row_has_tier: bool = false   # la ligne pose déjà le tampon du palier (FloorTier)


func _init(row: Control = null, is_floor: bool = true) -> void:
	_row = row
	_is_floor = is_floor
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if row != null:
		size = row.size
	set_process(false)


func _ready() -> void:
	if _row is FloorRow:
		_last_lvl = Game.levels[(_row as FloorRow).index]
		Game.floor_bought.connect(_on_floor_bought)
		_row_has_tier = Papier.floor_tier_of(_row) != null
	elif _row is UpgradeRow:
		(_row as UpgradeRow).bought.connect(_on_upgrade_bought)


func _on_floor_bought(i: int) -> void:
	var fr := _row as FloorRow
	if i != fr.index:
		return
	var lvl := Game.levels[i]
	var crossed := floori(lvl / float(FloorsData.TIER_SIZE)) - floori(maxi(_last_lvl, 0) / float(FloorsData.TIER_SIZE))
	if crossed > 0 and not _row_has_tier:
		blow(Papier.tier_word(crossed), PapierRows.TIER_BLOW, 20, TIER_T)
	_last_lvl = lvl


## Vrai si la ligne pose elle-même le tampon du palier (FloorTier) : PapierFx ne le double pas.
func row_has_tier() -> bool:
	return _row_has_tier


## Le dernier niveau d'une amélioration : CLASSÉ s'abat à la place du bouton, là où la rangée le gardera.
func _on_upgrade_bought(id: String) -> void:
	var data := EquipmentData.by_id(id)
	if data.is_empty() or Game.equip_level(id) < int(data["max_level"]):
		return
	blow(Papier.word("max"), UpgradeRow.BTN.get_center(), PapierRows.MAX_FS, LAND_T, PapierRows.MAX_ANGLE, true)
	Audio.sfx("stamp")


## Un coup de tampon `s` centré en `c` (repère de la rangée), qui reste `dur` secondes, penché de `angle`. `lands` : il
## reste posé, sans s'effacer, et la rangée le reprend à la fin du coup (elle est redessinée).
func blow(s: String, c: Vector2, fs: int, dur: float, angle: float = -0.12, lands: bool = false) -> void:
	_blows.append([s, c, fs, angle, _clock, dur, lands])
	set_process(true)
	queue_redraw()
	if lands and is_instance_valid(_row):
		_row.queue_redraw()   # la rangée retire son tampon posé tant que le coup tombe


## Coups en cours (tests).
func active() -> int:
	return _blows.size()


## Vrai pendant un coup qui reste posé (CLASSÉ) : la rangée ne dessine pas encore le sien.
func landing() -> bool:
	for b: Array in _blows:
		if bool(b[6]):
			return true
	return false


## Vrai si la rangée `row` porte un calque PapierFx dont un coup est en train de se poser.
static func landing_on(row: Node) -> bool:
	for n: Node in row.get_children():
		if n is PapierFx:
			return (n as PapierFx).landing()
	return false


func _process(delta: float) -> void:
	_clock += delta
	var alive: Array = []
	var landed := false
	for b: Array in _blows:
		if _clock - float(b[4]) < float(b[5]):
			alive.append(b)
		elif bool(b[6]):
			landed = true
	_blows = alive
	if landed and is_instance_valid(_row):
		_row.queue_redraw()   # la rangée reprend le tampon posé, au même endroit, à la même image
	if _blows.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for b: Array in _blows:
		var age := _clock - float(b[4])
		var left := float(b[5]) - age
		if bool(b[6]):
			left = maxf(left, 1.0)   # il reste posé : pas de fondu de sortie
		Sketch.stamp_blow(self, String(b[0]), b[1], int(b[2]), Access.stamp_col, float(b[3]), age, left)
