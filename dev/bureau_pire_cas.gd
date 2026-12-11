extends Node
## Le pire cas du bureau, pour les mesures de fluidité (`fps_bureau`, `frame_bench`, `perf_bench`) : un nœud à ajouter
## à la scène du jeu (enfant de main), jamais dans le jeu lui-même. Toutes les marques des étages sont à leur dernier
## palier (`state()`) ; une équipe de stagiaires est toujours au travail : la pose d'une marque, chacune à son tour (la
## nacelle à trois au plafond, à deux au mur, l'escabeau devant la façade, celui qui monte de derrière le guichet) ; des
## reçus arrivent sans cesse et sont tamponnés aussitôt (des reçus en vol à chaque instant, la carte validée toutes les
## cinq secondes).

const LEVELS := [60, 60, 60, 60, 60, 60, 60, 60]   # au-delà du dernier palier de chaque marque (le plus haut : Tri, 55)
const RECEIPT_EVERY := 0.5
const STAMP_EVERY := 0.5

var placements: int = 0   # poses de marques lancées
var stamps: int = 0       # reçus tamponnés
var _k: int = 0
var _t_receipt: float = 0.0
var _t_stamp: float = 0.25
var _tray: ReceiptTray


## Une belle partie : les huit étages au-delà du dernier palier de chaque marque, de quoi tout acheter.
static func state() -> Dictionary:
	var done: Array = []
	for i in 12:
		done.append(100 + i)
	return {
		"ee": {"m": 3.2, "e": 40}, "ee_lifetime": {"m": 4.0, "e": 40}, "pn": {"m": 5.0, "e": 6},
		"levels": LEVELS.duplicate(), "souls_served": 400, "jobs_done": 12, "dossiers_done": done,
		"tk": 5, "se": 1, "equipment": {"moteur_vitesse": 3, "oreille": 2, "bras": 2, "formulaire": 1},
		"skills": {}, "buy_amount": 10,
	}


func _ready() -> void:
	for c: Node in get_parent().get_children():
		if c is ReceiptTray:
			_tray = c as ReceiptTray


func _process(delta: float) -> void:
	tick(delta)


## Une image du pire cas : une équipe entre dès que la précédente est sortie (sans le petit calme du jeu), un reçu
## arrive et un autre est tamponné toutes les demi-secondes.
func tick(delta: float) -> void:
	if OfficeCrew.enabled and Background.decor_progress and not OfficeCrew.busy() and OfficeCrew.quiet == "":
		var marks: Array = FloorMarksData.MARKS.keys()
		var m := String(marks[_k % marks.size()])
		_k += 1
		OfficeCrew._start_placement(m, FloorMarks.rect_of(m, FloorMarksData.TIER_COUNT))
		placements += 1
	if _tray == null:
		return
	_t_receipt -= delta
	if _t_receipt <= 0.0:
		_t_receipt += RECEIPT_EVERY
		_tray.add_receipt()
	_t_stamp -= delta
	if _t_stamp <= 0.0:
		_t_stamp += STAMP_EVERY
		if _tray.stamp():
			stamps += 1
