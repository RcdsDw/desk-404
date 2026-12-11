class_name PapierFx
extends Control
## Les coups de tampon de la colonne « papier » (Ui.papier), posés sur une rangée : à l'achat, le tampon de la variante
## s'abat sur le bouton (PAYÉ, ACCORDÉ, VISÉ ; SOLDÉ, COMPLET, CLASSÉ pour la dernière amélioration) ; quand un
## étage passe un palier, « PALIER ×2 » s'abat sur la ligne. C'est le geste du tampon CLASSÉ de la fiche d'âme
## (Sketch.stamp_blow) : mouvements réduits, il est posé d'un coup. Calque à part (la rangée d'étage, elle, est cuite en
## texture) : il ne se redessine que pendant un coup.

const PAID_T := 0.9     # durée d'un coup d'achat (s)
const TIER_T := 1.6     # durée du coup de palier (s)
const FS := 24          # coup d'achat : un grand tampon (24 px, grand texte au sens WCAG : il se lit sur l'ocre, même la nuit)

var _row: Control
var _is_floor: bool = true
var _blows: Array = []   # [mot, centre, taille, angle, instant du coup, durée]
var _last_lvl: int = 0
var _clock: float = 0.0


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
	elif _row is UpgradeRow:
		(_row as UpgradeRow).bought.connect(_on_upgrade_bought)


func _on_floor_bought(i: int) -> void:
	var fr := _row as FloorRow
	if i != fr.index:
		return
	var lvl := Game.levels[i]
	blow(Papier.word("paid"), FloorRow.BTN.get_center(), FS, PAID_T)
	if Game.tier_mult(lvl) > Game.tier_mult(_last_lvl):
		blow("%s ×%d" % [Papier.word("tier"), int(Game.tier_mult(lvl))], PapierRows.TIER_BLOW, 20, TIER_T)
	_last_lvl = lvl


func _on_upgrade_bought(id: String) -> void:
	var data := EquipmentData.by_id(id)
	var maxed := not data.is_empty() and Game.equip_level(id) >= int(data["max_level"])
	blow(Papier.word("max" if maxed else "paid"), UpgradeRow.BTN.get_center(), 20 if maxed else FS, PAID_T)


## Un coup de tampon `s` centré en `c` (repère de la rangée), qui reste `dur` secondes.
func blow(s: String, c: Vector2, fs: int, dur: float) -> void:
	_blows.append([s, c, fs, -0.12, _clock, dur])
	set_process(true)
	queue_redraw()


## Coups en cours (tests).
func active() -> int:
	return _blows.size()


func _process(delta: float) -> void:
	_clock += delta
	var alive: Array = []
	for b: Array in _blows:
		if _clock - float(b[4]) < float(b[5]):
			alive.append(b)
	_blows = alive
	if _blows.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for b: Array in _blows:
		var age := _clock - float(b[4])
		Sketch.stamp_blow(self, String(b[0]), b[1], int(b[2]), Papier.stamp_ink(), float(b[3]), age, float(b[5]) - age)
