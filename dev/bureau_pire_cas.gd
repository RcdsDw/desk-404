extends Node
## Le pire cas du bureau, pour les mesures de fluidité (`fps_bureau`, `frame_bench`, `perf_bench`) : un nœud à ajouter
## à la scène du jeu (enfant de main), jamais dans le jeu lui-même. Toutes les marques des étages sont à leur dernier
## palier (`state()`) ; une équipe de stagiaires est toujours au travail : la pose d'une marque, chacune à son tour (la
## nacelle à trois au plafond, à deux au mur, l'escabeau devant la façade, celui qui monte de derrière le guichet ; le
## registre replié (`Background.corner_shown`), les décos du coin aussi ; marques éteintes, leurs petites actions l'une
## après l'autre) ; des reçus arrivent sans cesse et sont tamponnés
## aussitôt (des reçus en vol à chaque instant, la carte validée toutes les cinq secondes). Ce que main pose aussi sur le
## guichet depuis le 11 déc. est là, au plus chargé : trois capsules qui attendent, un objet brisé sur le plateau (un
## autre dès qu'il est réparé), les signes des deux mini-jeux, une commande du Directeur, le fantôme du prochain dossier
## qui patiente devant les classeurs (tant qu'il est là, aucun autre dossier n'arrive : pas de récit qui arrêterait les
## stagiaires en pleine mesure) ; la chemise du prochain dossier et la porte des âmes viennent d'elles-mêmes.

const LEVELS := [60, 60, 60, 60, 60, 60, 60, 60]   # au-delà du dernier palier de chaque marque (le plus haut : Tri, 55)
const RECEIPT_EVERY := 0.5
const STAMP_EVERY := 0.5

var placements: int = 0   # poses de marques lancées
var corner_placements: int = 0   # … dont les décos du coin du registre replié
var stamps: int = 0       # reçus tamponnés
var _k: int = 0
var _t_receipt: float = 0.0
var _t_stamp: float = 0.25
var _tray: ReceiptTray
var _counter: Counter
var _bench_t: float = 1.5   # le fantôme vient patienter quand la première âme est là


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
		elif c is Counter:
			_counter = c as Counter
	Game.capsules_waiting = Game.CAPSULE_WAITING_MAX
	Game.minigame_signs.assign(["fiche", "formulaires", "fiche", "formulaires", "fiche", "formulaires"])
	Game.minigame_signs_changed.emit()
	Game.orders.issue()


func _process(delta: float) -> void:
	tick(delta)


## Une image du pire cas : une équipe entre dès que la précédente est sortie (sans le petit calme du jeu), un reçu
## arrive et un autre est tamponné toutes les demi-secondes.
func tick(delta: float) -> void:
	if not Game.has_job():
		Game.start_job(15, 3, 0, -1)   # un objet brisé attend sur le plateau
	if _bench_t > 0.0:
		_bench_t -= delta
		if _bench_t <= 0.0:
			_seat_ghost()
	if OfficeCrew.enabled and not OfficeCrew.busy() and OfficeCrew.quiet == "":
		if Background.decor_progress:
			var marks: Array = FloorMarksData.MARKS.keys()
			if Background.corner_shown:
				# [coin] le registre replié : une déco du coin après chaque marque de la pièce (sauf la suite des tubes,
				# posée avec eux)
				var room := marks.duplicate()
				marks.clear()
				var corner: Array = FloorMarksData.CORNER.keys().filter(func(c: String) -> bool: return not FloorMarks.LINKED.has(c))
				for i in maxi(room.size(), corner.size()):
					if i < room.size():
						marks.append(room[i])
					if i < corner.size():
						marks.append(corner[i])
			var m := String(marks[_k % marks.size()])
			OfficeCrew._start_placement(m, FloorMarks.rect_of(m, (FloorMarks.entry(m)["rects"] as Array).size()))
			placements += 1
			if FloorMarksData.CORNER.has(m):
				corner_placements += 1
		else:
			# marques éteintes (fps_bureau off=marques) : leurs petites actions, l'une après l'autre (sauf la plante,
			# le fantôme patiente dessous)
			var a: Array = OfficeCrew.AMBIENT[1 + _k % (OfficeCrew.AMBIENT.size() - 1)]
			OfficeCrew.play(String(a[0]))
		_k += 1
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


## Le fantôme du prochain dossier vient patienter devant les classeurs (StoryBench) : tant qu'il y est, aucun autre
## dossier n'arrive, donc aucun récit ne retient les stagiaires pendant la mesure.
func _seat_ghost() -> void:
	var nxt := DossiersData.next_undone(Game.dossiers_done)
	if _counter == null or _counter.bench == null or _counter.spirit == null or nxt.is_empty() or _counter.bench.dossier >= 0:
		return
	_counter.bench.seat(_counter.spirit, int(nxt["id"]), int(nxt["emotion"]))
