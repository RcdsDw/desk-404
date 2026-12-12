class_name OfficeCrew
extends Control
## PROTOTYPE (10 déc. 2026 ; allumé par défaut depuis le 11 déc. : `OfficeCrew.enabled`, à régler AVANT de créer la
## scène du jeu ; taille 56 px, `size_k` 0,8 ; rythme mesuré, `pace` 1).
## Les stagiaires squelettes dans le bureau du guichet : les mêmes pantins de papier que ceux de l'Atelier (têtes, bras
## et ombre de `art/atelier/`), démontés pour marcher et travailler (`art/bureau/`, table `OfficeCrewData`, source
## dev/styles/v3_src/export_bureau.py), plus petits (`size_k`), animés par le code.
##   - La vie du bureau : de temps en temps, un stagiaire vient faire une petite chose (arroser la plante, balayer devant
##     le guichet, épousseter l'horloge, resserrer le tuyau, astiquer la lampe ou la plaque). Plus il y a de petits
##     crânes dans l'Immeuble (`crew_count`), plus c'est fréquent et varié (`interval`, `AMBIENT`).
##   - La pose des marques des étages (`FloorMarks.placer`, si `Background.decor_progress`) : un à trois stagiaires
##     viennent poser ou construire la marque, qui n'apparaît qu'une fois posée. Les marques à poser font la queue
##     (`_queue`) ; tant qu'elles attendent, leur garde-fou est retenu (`FloorMarks.hold`).
##   - Une seule équipe à la fois, dans toute la pièce : la suivante entre quand la précédente est sortie.
##   - Les dix stagiaires viennent chacun leur tour (`_pick` : un sac qu'on vide, puis qu'on remplit) : on les voit tous
##     avant d'en revoir un. La mélomane bat la mesure quand elle attend (`quirk_tilt`).
##   - Rien pendant un mini-jeu (`quiet`) : formulaires, fiche égarée, papillon guidé, tout écran ouvert par-dessus le
##     guichet (Atelier, Dossiers, Réglages…), récit d'un dossier, récapitulatif, introduction, fin du jeu. Personne
##     n'entre ; l'équipe déjà là laisse tout et s'en va par où elle est venue (`_dismiss`) ; une marque pas encore
##     posée retourne en tête de la file. Après, quelques secondes de calme (`CALM_TIME`) avant que la vie reprenne.
##     Pas de lampe à astiquer quand le papillon de nuit tourne autour.
##   - Rien dans la chute des capsules (`CAPSULE_X`) : une nacelle n'y descend pas si une capsule doit tomber avant
##     qu'elle soit remontée, et si une capsule tombe quand même, l'équipe remonte. Pas de plante à arroser quand le
##     fantôme d'un dossier patiente juste dessous (StoryBench). Le stagiaire de la plaque passe devant les tampons.
##   - Quelques sons discrets (ils sont nombreux à l'écran) : coups de marteau (trois au plus), chiffon, plumeau ou
##     balai, arrosoir, la marque posée, un petit cliquetis d'os quand ils sont contents (`crew_*`, tools/make_audio.py).
## D'où ils viennent : en hauteur, ils descendent des étages par le plafond, sur une nacelle ; au guichet, ils arrivent
## par la gauche et longent la façade ; pour le pot de colle, posé sur le plateau, un stagiaire monte de derrière le
## guichet (tout ce qui est sous `DecorData.CUT` est caché par le meuble). Rien ne passe devant l'âme, sa bulle, sa
## fiche, le tapis ni la poire ; seul le pot de colle se pose tout près de l'âme, entre elle et la fiche.
## Deux plans, comme les marques : « fond » (au mur, derrière l'âme : enfant de Background) et « devant » (la façade du
## guichet : enfant de Counter). Un troisième, « coin » (enfant de RoomCorner) : les décos d'étage du coin que découvre
## le registre replié, posées en nacelle (au mur) ou à pied (ils entrent par la droite, devant le paillasson) ; tant que le
## coin est caché, leur déco attend dans la file (`in_view`) et les autres passent devant.
## [decor] (12 déc. 2026) Les pièces du décor qui arrivent en cours de partie (DecorPieces, table DecorPiecesData) font
## la même file que les marques (`place_piece`) : accrochées au mur depuis la nacelle, descendues au bout de deux cordes
## sur un meuble (« treuil »), portées sur le crâne à deux ou trois derrière le guichet (« porte » : les gros meubles,
## qui sortent de derrière le registre, seulement quand il est ouvert), tenues à bout de bras par un stagiaire qui monte
## de derrière le guichet (« debout »). La pièce portée est l'image même de la pièce, qui suit ses porteurs
## (DecorPieces.lift). Pas d'horloge à épousseter ni de plante à arroser tant qu'elles ne sont pas là. Dans le coin du
## registre replié : la fontaine et le portemanteau entrent sur deux crânes par la droite, devant le paillasson (dessinés par
## ce plan pendant qu'on les porte : ils passent devant les décos des étages), le tableau de liège en nacelle, le
## paillasson à pied, au balai.
## Rien n'est dessiné tant que personne n'est là ; pendant une action, quelques dizaines de
## rectangles texturés par image. La nuit, la pièce les teinte. Mouvements réduits : aucune action, les marques se
## posent seules.

## Vitesse de marche (px/s), balancement (allers-retours par seconde), montée à l'escabeau, course de la nacelle.
const WALK := 84.0
const WALK_HZ := 2.1
const CLIMB := 46.0
const HOIST := 120.0
const FLOOR_Y := 571.0     # le pied de la façade du guichet : les stagiaires y marchent, devant le guichet
const DOOR_X := -26.0      # ils entrent et sortent par la gauche
const TOP_Y := -34.0       # la nacelle attend au-dessus du plafond
const SLOT := 44.0         # écart entre deux stagiaires sur la nacelle, à la taille de l'Atelier (× size_k)
## Les petites actions de la vie du bureau : [nom, nombre de petits crânes à partir duquel elle peut arriver].
const AMBIENT := [["plante", 1], ["balai", 5], ["horloge", 10], ["tuyau", 15], ["lampe", 22], ["plaque", 30]]
## Entre deux actions (s) : au tout début, et avec tous les crânes de l'Immeuble (40).
const GAP_FIRST := 110.0
const GAP_FULL := 26.0
const CREW_FULL := 40
## Calme après un mini-jeu, un écran ou un récit, avant que la vie du bureau reprenne (s) ; écart entre deux équipes.
const CALM_TIME := 6.0
const TEAM_GAP := 0.8
## La colonne où tombent les capsules de remerciement (étage Tubes), de la bouche du tuyau au rang du guichet
## (CapsuleTray) : une nacelle n'y descend pas si une capsule doit tomber avant qu'elle soit remontée (marge comprise).
const CAPSULE_X := Vector2(767.0, 825.0)
const CAPSULE_MARGIN := 1.5
## [coin] L'outil en main pour chaque geste, dans le coin découvert par le registre replié (rien pour visser ou poser).
const CORNER_TOOLS := {"hammer": "marteau", "polish": "chiffon", "dust": "plumeau"}
## [decor] Les gros meubles portés derrière le guichet : les pieds des porteurs (cachés par le guichet : on voit leurs
## crânes et leurs bras levés), le dessous du meuble au-dessus de leurs pieds (posé sur leurs crânes), leur pas, et
## l'écart entre deux porteurs. Ils sortent de derrière le registre, à droite de x = 880.
const CARRY_Y := 404.0
const CARRY_LIFT := 60.0
const CARRY_WALK := 0.7
const CARRY_GAP := 36.0
## [decor] Le treuil : la pièce pend d'abord à HANG px sous la planche, puis les cordes filent à ROPE_SPEED px/s.
const HANG := 14.0
const ROPE_SPEED := 40.0
## [decor] Le stagiaire qui monte de derrière le guichet, une pièce sur le crâne : le dessous de la pièce au-dessus de
## ses pieds, et le petit coup qui la plaque à sa place.
const STAND_LIFT := 58.0
const STAND_PUSH := 8.0
## [decor] Les gros meubles du coin découvert par le registre replié (la fontaine, le portemanteau) : les porteurs
## quittent leur passage devant le paillasson à droite de CORNER_LANE_X (plus à gauche, la caisse des objets perdus
## cache le sol), s'arrêtent à CORNER_FRONT px devant le bas de son image et le posent en CORNER_DROP s ; en chemin,
## le bas de l'image est à CORNER_LIFT px au-dessus de leurs pieds (son ombre au sol comprise : le meuble sur les crânes).
const CORNER_LANE_X := 1024.0
const CORNER_FRONT := 6.0
const CORNER_DROP := 0.5
const CORNER_LIFT := 54.0

## Le seul réglage : allumé ou éteint.
static var enabled: bool = true
## Taille des stagiaires dans la pièce (1 = ceux de l'Atelier, 70 px).
static var size_k: float = 0.8
## Rythme de la vie du bureau (1 = le rythme mesuré ; 2 = deux fois plus souvent).
static var pace: float = 1.0
## Journal des actions jouées (tests, captures) : [nom, nombre de stagiaires].
static var journal: Array = []
## Les derniers sons joués (tests) : noms des effets.
static var heard: Array[String] = []
## Pourquoi les stagiaires se tiennent tranquilles en ce moment (vide : rien ne les retient). Revu 4 fois par seconde
## par le plan du mur (`_scan_quiet`) ; un test peut le poser lui-même.
static var quiet: String = ""

static var _planes: Dictionary = {}      # plan -> OfficeCrew vivant
static var _shows: Array = []            # l'action en cours (une seule équipe à la fois)
static var _queue: Array = []            # les marques qui attendent leur équipe : {mark, rect} ([decor] ou {piece}), dans l'ordre
static var _calm: float = 0.0            # calme restant avant qu'une équipe puisse entrer (s)
static var _moth_out: bool = false       # le papillon de nuit est là (autour de la lampe ou guidé)
static var _bench_busy: bool = false     # le fantôme d'un dossier patiente devant les classeurs (StoryBench)
static var _next_in: float = 24.0        # délai avant la prochaine petite action (s)
static var _last: String = ""
static var _tex: Dictionary = {}
static var _rng := RandomNumberGenerator.new()
static var _bag: Array = []              # les stagiaires pas encore venus depuis que le sac a été rempli (`_pick`)
static var _last_who: int = -1           # le dernier venu : il ne revient pas tout de suite quand le sac se remplit

var plane: String = "fond"
var _drawn: bool = false
var _scan_t: float = 0.0
var _rd_acc: float = 0.0
var _grounded: bool = false   # l'action dessinée se fait à pied sur le sol du coin (ombre toujours là)


func _init(p: String = "fond") -> void:
	plane = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# rien ne déborde sur la colonne de droite ; le coin découvert par le registre replié va jusqu'au bord de l'écran
	size = Vector2(1280.0 if p == "coin" else 880.0, 720.0)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	_planes[plane] = self
	if plane == "fond":
		_shows.clear()
		_queue.clear()
		_calm = 0.0
		quiet = ""
		_moth_out = false
		_bench_busy = false
		_next_in = 24.0
		FloorMarks.placer = OfficeCrew.place_mark
		Game.capsule_dropped.connect(_on_capsule_dropped)
		warm()
	else:
		_front_of_status.call_deferred()


## Charge d'avance toutes les pièces des pantins (sans effet une fois faites : le cache est statique). Sans cela, une
## équipe qui entre avec un stagiaire ou un accessoire pas encore vu charge ses images pendant son premier dessin : une
## image de 4 à 23 ms de plus. Fait à la création de la scène du jeu, qui fige déjà l'écran (≈ 0,8 s) : ≈ 15 ms de plus.
static func warm() -> void:
	for part: String in OfficeCrewData.PARTS:
		_texture(part)
	_texture("ombre")
	_texture("bras_haut")
	for e: Dictionary in InternRoster.INTERNS:
		_texture(String(e["id"]) + "_tete")


## Plan « devant » : juste devant le calque des tampons d'état du guichet (`Counter._dyn_layer` : tampons, bras, bouton),
## pour que le stagiaire qui astique la plaque passe devant le tampon d'Affinité posé sous l'enseigne. Toujours derrière
## le tableau de la Bourse, l'âme, sa fiche, les objets du tapis et la poire, ajoutés après. (Différé : le guichet crée
## ce calque après nous.)
func _front_of_status() -> void:
	var counter := get_parent() as Counter
	if counter != null and is_instance_valid(counter._dyn_layer) and counter._dyn_layer.get_parent() == counter:
		counter.move_child(self, counter._dyn_layer.get_index())


func _exit_tree() -> void:
	if _planes.get(plane) == self:
		_planes.erase(plane)
		if plane == "fond":
			_shows.clear()
			_queue.clear()
			FloorMarks.placer = Callable()


# ---------------------------------------------------------------- le rythme

## Les stagiaires qu'on a : les petits crânes des lignes de l'Immeuble (cinq au plus par étage).
static func crew_count() -> int:
	var n := 0
	for l: int in Game.levels:
		n += mini(l, 5)
	return n


## Temps moyen entre deux petites actions (s) avec `crew` petits crânes.
static func interval(crew: int) -> float:
	var k := clampf(float(crew - 1) / float(CREW_FULL - 1), 0.0, 1.0)
	return lerpf(GAP_FIRST, GAP_FULL, k) / maxf(pace, 0.01)


## Les petites actions possibles avec `crew` petits crânes.
static func unlocked(crew: int) -> Array[String]:
	var out: Array[String] = []
	for a: Array in AMBIENT:
		if crew >= int(a[1]):
			out.append(String(a[0]))
	return out


## Vrai tant qu'une action (petite action ou pose d'une marque) est en cours.
static func busy() -> bool:
	return not _shows.is_empty()


func _process(delta: float) -> void:
	if plane == "fond":
		_scan_t -= delta
		if _scan_t <= 0.0:
			_scan_t = 0.25
			_scan_quiet()
		_direct(delta)
	var on := false
	for s: Dictionary in _shows:
		if String(s["plane"]) == plane:
			on = true
	# PERF : les pantins se redessinent à 30 Hz au plus pendant une action, comme ceux de l'Atelier ; rien au repos
	if on:
		_rd_acc += delta
		if _rd_acc >= maxf(Sketch.redraw_interval, 0.033) or not _drawn:
			_rd_acc = 0.0
			modulate = Background.room_tint
			_carry_cargo()   # [decor] la pièce portée suit ses porteurs, à la cadence de leur dessin
			queue_redraw()
	elif _drawn:
		queue_redraw()


## Ce qui retient les stagiaires (voir `quiet`) : un récit de dossier, un écran ouvert par-dessus le guichet (dont les
## mini-jeux des formulaires et de la fiche égarée), le papillon guidé ou qui s'envole, le récapitulatif, l'introduction,
## la fin du jeu. Le plan du mur est dans Background, lui-même dans la scène du jeu : on regarde ses voisins.
func _scan_quiet() -> void:
	var why := "un récit de dossier" if Game.story_reading else ""
	var moth := false
	var bench := false
	var room := get_parent()
	var scene := room.get_parent() if room != null else null
	if scene != null:
		for c: Node in scene.get_children():
			if c is Counter:
				if (c as Counter).screen_open:
					why = "un écran ouvert"
				var b := (c as Counter).bench
				bench = b != null and b.dossier >= 0
			elif c is Moth:
				var m := c as Moth
				moth = m.is_active()
				if m.is_following() or m.state_name() == "LEAVING":
					why = "le papillon"
			elif c is RecapView:
				if (c as CanvasItem).visible:
					why = "le récapitulatif"
			elif c is EndingView or c is Intro:
				why = "la fin du jeu" if c is EndingView else "l'introduction"
	quiet = why
	_moth_out = moth
	_bench_busy = bench


## Fait avancer l'action en cours, puis décide de la suivante : d'abord les marques qui attendent d'être posées (dans
## l'ordre), puis les petites actions. Une seule équipe à la fois, et rien ne commence tant que les stagiaires se
## tiennent tranquilles (`quiet`) ni pendant le calme qui suit ; si le calme s'impose pendant une action, l'équipe s'en va.
static func _direct(delta: float) -> void:
	var i := 0
	while i < _shows.size():
		var s: Dictionary = _shows[i]
		s["clock"] = float(s["clock"]) + delta
		for cue: Array in s["cues"]:
			if not bool(cue[2]) and float(s["clock"]) >= float(cue[0]):
				cue[2] = true
				(cue[1] as Callable).call()
		if float(s["clock"]) >= float(s["dur"]):
			_shows.remove_at(i)
			_calm = maxf(_calm, TEAM_GAP)
			if s.has("piece") and not bool(s.get("placed", false)):
				DecorPieces.drop(String(s["piece"]))   # [decor] repartie sans la poser : la pièce attend l'équipe suivante
		else:
			i += 1
	_hold_marks()
	if Access.reduced_motion:
		_release_all()
		return
	if quiet != "":
		_calm = CALM_TIME
		for s: Dictionary in _shows:
			if not bool(s.get("leaving", false)):
				_dismiss(s)
		return
	if _bench_busy:
		# le fantôme d'un dossier vient patienter devant les classeurs : la plante est juste au-dessus, on la laisse
		for s: Dictionary in _shows:
			if String(s.get("name", "")) == "plante" and not bool(s.get("leaving", false)):
				_dismiss(s)
	if not _shows.is_empty():
		return
	if _calm > 0.0:
		_calm -= delta
		return
	var qi := 0
	while qi < _queue.size():
		var q: Dictionary = _queue[qi]
		if q.has("piece"):
			# [decor] une pièce du décor : la même file, les mêmes règles
			var id := String(q["piece"])
			if not DecorPieces.waiting(id):   # un chargement l'a posée entre-temps
				_queue.remove_at(qi)
				continue
			if not piece_in_view(id):
				if String(DecorPieces.entry(id)["plane"]) == "coin" and not RoomCorner.wait_for_view:
					_queue.remove_at(qi)
					DecorPieces.placed(id, false)
				else:
					qi += 1   # le coin est caché, ou un gros meuble attend que le registre soit ouvert
				continue
			_queue.remove_at(qi)
			var crew_show := _piece_show(id, false)
			if crew_show.is_empty():
				DecorPieces.placed(id)
				continue
			if in_capsule_column(crew_show) and not capsule_clear(float(crew_show["dur"])):
				_queue.insert(qi, q)
				_calm = 0.25
				return
			_begin("piece:" + id, crew_show)
			return
		var m := String(q["mark"])
		if not FloorMarks.waiting(m):   # une réincarnation a pu la retirer entre-temps
			_queue.remove_at(qi)
			continue
		if not in_view(m):
			# [coin] le coin est caché (registre ouvert) : sa déco attend qu'il se découvre, les autres passent devant
			if RoomCorner.wait_for_view:
				qi += 1
			else:
				_queue.remove_at(qi)
				FloorMarks.placed(m, false)
			continue
		_queue.remove_at(qi)
		# elle a pu gagner un palier en attendant : l'équipe vient poser le dessin le plus récent
		var tier := FloorMarks.tier_of(m, int(Game.levels[int(FloorMarks.entry(m)["index"])]))
		var team := _placement_show(m, FloorMarks.rect_of(m, tier) if tier >= 1 else (q["rect"] as Rect2))
		if in_capsule_column(team) and not capsule_clear(float(team["dur"])):
			_queue.insert(qi, q)   # une capsule va tomber dans la colonne de la nacelle : la marque attend son passage
			_calm = 0.25           # (et on regarde de nouveau dans un quart de seconde, pas à chaque image)
			return
		_begin(m, team)
		return
	_next_in -= delta
	if _next_in > 0.0:
		return
	var crew := crew_count()
	_next_in = interval(crew) * _rng.randf_range(0.8, 1.25)
	var pool := unlocked(crew)
	if _moth_out:
		pool.erase("lampe")   # le papillon de nuit tourne autour : on ne vient pas l'astiquer
	if _bench_busy:
		pool.erase("plante")   # le fantôme qui patiente est juste sous la plante
	if pool.size() > 1:
		pool.erase(_last)
	while not pool.is_empty():
		var pick: String = pool.pop_at(_rng.randi() % pool.size())
		var s := _ambient_show(pick)
		if s.is_empty() or (in_capsule_column(s) and not capsule_clear(float(s["dur"]))):
			continue   # une capsule va tomber par là : une autre petite action
		_begin(pick, s)
		return


## [coin] Vrai si l'équipe de la marque `mark` peut venir la poser maintenant : toujours dans la pièce du guichet ; dans
## le coin découvert par le registre replié, seulement quand il se voit (`Background.corner_shown`).
static func in_view(mark: String) -> bool:
	return String(FloorMarks.entry(mark).get("plane", "")) != "coin" or Background.corner_shown


## [decor] Vrai si l'équipe de la pièce `id` peut venir maintenant : celles du coin quand il se voit ; les gros meubles
## portés derrière le guichet quand il ne se voit pas (ils sortent de derrière le registre ouvert) ; rien sur le petit
## classeur ni sur sa plante quand le fantôme d'un dossier patiente devant (StoryBench).
static func piece_in_view(id: String) -> bool:
	var e := DecorPieces.entry(id)
	if String(e.get("plane", "")) == "coin":
		return Background.corner_shown
	if String(e.get("show", "")) == "porte" and Background.corner_shown:
		return false
	var r := DecorPieces.rect_of(id)
	return not (_bench_busy and r.end.x > 770.0 and r.end.y > 280.0)


## Vrai si l'action `s` passe en nacelle dans la colonne où tombent les capsules (planche, bras et outil compris).
static func in_capsule_column(s: Dictionary) -> bool:
	if not s.has("nacelle"):
		return false
	var nc: Dictionary = s["nacelle"]
	var half := float([55.0, 95.0, 135.0][int(nc["n"]) - 1]) * 0.5 * size_k + 14.0
	var x := float(nc["x"])
	return x + half > CAPSULE_X.x and x - half < CAPSULE_X.y


## Vrai si aucune capsule ne tombera pendant les `dur` secondes qui viennent : pas d'étage Tubes, compte à rebours pas
## encore tiré (il le sera à deux minutes au moins), trois capsules qui attendent déjà (il s'arrête), ou assez loin.
static func capsule_clear(dur: float) -> bool:
	if Game.levels[Game.F_TUBES] < 1 or Game.capsule_wait < 0.0 or Game.capsules_waiting >= Game.CAPSULE_WAITING_MAX:
		return true
	return Game.capsule_wait > dur + CAPSULE_MARGIN


## Une capsule tombe quand même (le compte à rebours repart quand on en ouvre une) : l'équipe en nacelle qui est dans sa
## colonne lui laisse la place, la marque qu'elle posait retourne en tête de la file.
func _on_capsule_dropped() -> void:
	for s: Dictionary in _shows:
		if not bool(s.get("leaving", false)) and in_capsule_column(s):
			_dismiss(s)


## Fait entrer l'équipe `s` (une petite action ou la pose de la marque `name`).
static func _begin(name: String, s: Dictionary) -> void:
	s["name"] = name
	if not s.has("mark") and not s.has("piece"):
		_last = name
	journal.append([name, (s["actors"] as Array).size()])
	_shows.append(s)


## Les marques confiées aux stagiaires (en file ou en cours de pose) attendent leur équipe : leur garde-fou repart.
static func _hold_marks() -> void:
	for q: Dictionary in _queue:
		if q.has("piece"):
			DecorPieces.hold(String(q["piece"]))   # [decor]
		else:
			FloorMarks.hold(String(q["mark"]))
	for s: Dictionary in _shows:
		if s.has("mark") and not bool(s.get("placed", false)):
			FloorMarks.hold(String(s["mark"]))
		if s.has("piece") and not bool(s.get("placed", false)):
			DecorPieces.hold(String(s["piece"]))   # [decor]


## Mouvements réduits : plus personne ne bouge. L'action en cours s'arrête net, les marques qu'on posait ou qui
## attendaient apparaissent tout de suite.
static func _release_all() -> void:
	for s: Dictionary in _shows:
		if s.has("mark") and not bool(s.get("placed", false)):
			FloorMarks.placed(String(s["mark"]), false)
		if s.has("piece") and not bool(s.get("placed", false)):
			DecorPieces.placed(String(s["piece"]), false)   # [decor]
	_shows.clear()
	for q: Dictionary in _queue:
		if q.has("piece"):
			DecorPieces.placed(String(q["piece"]), false)   # [decor]
		else:
			FloorMarks.placed(String(q["mark"]), false)
	_queue.clear()


## Joue tout de suite la petite action `name` (voir AMBIENT). Faux si elle n'existe pas ou si son plan n'est pas là.
static func play(name: String) -> bool:
	var s := _ambient_show(name)
	if s.is_empty():
		return false
	_begin(name, s)
	return true


## La petite action `name`, prête à entrer ({} si elle n'existe pas ou si son plan n'est pas là).
static func _ambient_show(name: String) -> Dictionary:
	if DecorPiecesData.AMBIENT.has(name) and not DecorPieces.shown(String(DecorPiecesData.AMBIENT[name])):
		return {}   # [decor] pas d'horloge à épousseter ni de plante à arroser tant qu'elles ne sont pas là
	var who: int = _pick(1)[0]
	var s := {}
	match name:
		"plante":
			# [decor] la plante est au fond à droite du petit classeur depuis le 12 déc. 2026 (la chemise devant elle)
			s = _nacelle_show(807.0, 252.0, [who], "water", 3.2, "arrosoir", 1.0, 0.0)
		"horloge":
			# à droite de l'horloge : la nacelle descend doucement
			s = _nacelle_show(331.0, 228.0, [who], "dust", 2.8, "plumeau", -1.0, 0.0, 78.0)
		"tuyau":
			s = _nacelle_show(788.0, 66.0, [who], "hammer", 2.3, "marteau", 1.0, 0.0)
		"lampe":
			# au bord droit de l'abat-jour : la main et le chiffon restent visibles, juste devant le bord
			s = _nacelle_show(523.0, 100.0, [who], "polish", 2.8, "chiffon", -1.0, 0.0)
		"balai":
			s = _sweep_show(who)
		"plaque":
			# au bord gauche de la plaque : son crâne ne cache pas les lettres
			s = _ladder_show(352.0, 24.0, [who], "polish", 2.8, "chiffon", false)
	if s.is_empty() or not _planes.has(String(s["plane"])):
		return {}
	return s


# ---------------------------------------------------------------- la pose des marques (FloorMarks.placer)

## Une marque gagne un palier : des stagiaires viendront la poser. Elle prend sa place dans la file (une seule équipe à
## la fois, rien pendant un mini-jeu) ; `_direct` fait entrer son équipe dès que la pièce est libre et calme.
static func place_mark(mark: String, _floor_index: int, _tier: int, rect: Rect2) -> void:
	var e := FloorMarks.entry(mark)
	if not enabled or not _planes.has(String(e["plane"])):
		FloorMarks.placed(mark)
		return
	for q: Dictionary in _queue:
		if String(q.get("mark", "")) == mark:
			q["rect"] = rect
			return
	_queue.append({"mark": mark, "rect": rect})


## [decor] Une pièce du décor est gagnée (DecorPieces) : elle prend sa place dans la file. Faux si personne ne peut la
## poser (stagiaires éteints, plan absent) : elle apparaît alors d'elle-même.
static func place_piece(id: String) -> bool:
	var e := DecorPieces.entry(id)
	if not enabled or e.is_empty() or not _planes.has("fond") or not _planes.has(String(e["plane"])):
		return false
	for q: Dictionary in _queue:
		if String(q.get("piece", "")) == id:
			return true
	_queue.append({"piece": id})
	return true


## [decor] La bande-annonce : l'équipe de la pièce `id` entre tout de suite, sans passer par la file (`quick` : la
## nacelle descend plus vite et le geste est plus court). Faux si elle ne peut pas venir.
static func place_now(id: String, quick: bool = false) -> bool:
	var s := _piece_show(id, quick)
	if s.is_empty():
		return false
	DecorPieces.expect(id)
	_begin("piece:" + id, s)
	return true


## [decor] L'équipe qui posera la pièce `id`, prête à entrer ({} si son plan n'est pas là). Le geste vient de la table
## (DecorPiecesData : « show », « crew », « at », « pose », « face ») ; la pièce n'apparaît qu'une fois posée.
static func _piece_show(id: String, quick: bool) -> Dictionary:
	var e := DecorPieces.entry(id)
	if e.is_empty() or not _planes.has(String(e["plane"])):
		return {}
	var crew := _pick(clampi(int(e.get("crew", 1)), 1, 3))
	var at: Vector2 = e.get("at", Vector2.ZERO)
	var pose := String(e.get("pose", "hammer"))
	var face := float(e.get("face", 1.0))
	var prop := String(e.get("prop", CORNER_TOOLS.get(pose, "")))
	var s := {}
	match String(e.get("show", "nacelle")):
		"porte":
			s = _corner_carry_show(id, crew) if String(e["plane"]) == "coin" else _carry_show(id, crew)
		"treuil":
			s = _hoist_show(id, crew, at)
		"debout":
			s = _stand_show(id, int(crew[0]), face)
		"pied":
			s = _walk_show(at, crew, pose, 2.0, prop, face)
		_:
			s = _nacelle_show(at.x, at.y, crew, pose, 1.0 if quick else 2.4, prop, face, 13.0, HOIST * (1.7 if quick else 1.0))
	if s.is_empty():
		return {}
	s["plane"] = String(e["plane"])
	s["piece"] = id
	var pop := not s.has("cargo")   # ce qu'on accroche grandit à sa place ; ce qu'on porte est posé net
	var done := func() -> void:
		s["placed"] = true
		DecorPieces.placed(id, pop)
		OfficeCrew._sound("crew_set")
	(s["cues"] as Array).append([float(s["cue_t"]), done, false])
	return s


## L'équipe d'une marque entre, pour poser le dessin qui va en `rect`. Au plafond et au mur, ils descendent en nacelle ;
## sur la façade du guichet, ils arrivent par la gauche avec l'escabeau ; sur le plateau, un seul monte de derrière le
## guichet. La marque n'apparaît qu'au moment où elle est posée.
static func _start_placement(mark: String, rect: Rect2) -> void:
	_begin(mark, _placement_show(mark, rect))


## L'équipe qui posera `mark` en `rect`, prête à entrer.
static func _placement_show(mark: String, rect: Rect2) -> Dictionary:
	var e := FloorMarks.entry(mark)
	var pl := String(e["plane"])
	var n := 1 if rect.size.x <= 70.0 else (2 if rect.size.x <= 140.0 else 3)
	if pl == "coin":
		n = clampi(int(e.get("crew", 1)), 1, 2)   # [coin] l'équipe que la table donne à chaque déco
	var crew := _pick(n)
	var s := {}
	if pl == "coin":
		s = _corner_show(e, crew)
	elif pl == "fond":
		# au mur comme au plafond : la nacelle s'arrête devant la marque, un stagiaire cloue, les autres tiennent
		var x := clampf(rect.get_center().x, 300.0 + float(n) * 16.0, 866.0 - float(n) * 16.0)
		var y := clampf(rect.end.y + 8.0, 84.0, 122.0)
		if x > 510.0 and x < 770.0:
			y = minf(y, 108.0)   # jamais derrière la bulle de l'âme
		s = _nacelle_show(x, y, crew, "hammer", 2.4, "marteau", 1.0, 13.0)
	else:
		n = mini(n, 2)
		crew.resize(n)
		if rect.position.y < DecorData.CUT:
			# sur le plateau (le pot de colle) : il monte de derrière le guichet, juste à gauche de la marque
			s = _popup_show(clampf(rect.position.x + 2.0, 350.0, 372.0), int(crew[0]), 1.5)
		else:
			# sur la façade (l'aimant, les lettres) : l'escabeau se pose au bord gauche de la marque, il monte jusqu'où
			# il faut, et il cloue
			var reach := 72.5 * size_k + 6.0
			var up := clampf(FLOOR_Y - (rect.position.y + rect.size.y * 0.3) - reach, 0.0, 75.0 * size_k)
			s = _ladder_show(maxf(rect.position.x + 10.0, 66.0), up, crew, "hammer", 1.5, "marteau", true)
	s["mark"] = mark
	s["rect"] = rect
	var done := func() -> void:
		s["placed"] = true
		FloorMarks.placed(mark)
		OfficeCrew._sound("crew_set")
	(s["cues"] as Array).append([float(s["cue_t"]), done, false])
	return s


## Un petit son de l'équipe (bus SFX, anti-empilement par Audio.MIN_GAP_BY et MAX_VOICES_BY).
static func _sound(name: String) -> void:
	heard.append(name)
	if heard.size() > 64:
		heard.remove_at(0)
	Audio.sfx(name)


## Les sons d'une action, posés comme des repères dans son temps : trois coups de marteau au plus, deux coups de chiffon,
## de plumeau ou de balai, un filet d'eau ; un cliquetis d'os quand ils sont contents (`cheer_t`).
static func _sound_cues(s: Dictionary, pose: String, t_work: float, work: float) -> void:
	var cues: Array = s["cues"]
	match pose:
		"hammer":
			for k in 3:
				var at := t_work + 0.48 * (float(k) + 0.74)   # l'instant où le marteau touche (voir `_puppet`)
				if at < t_work + work:
					cues.append([at, OfficeCrew._sound.bind("crew_tap"), false])
		"dust", "polish", "sweep":
			for k in 2:
				var at := t_work + 0.1 + 1.2 * float(k)
				if at < t_work + work:
					cues.append([at, OfficeCrew._sound.bind("crew_brush"), false])
		"water":
			cues.append([t_work + 0.5, OfficeCrew._sound.bind("crew_water"), false])
	if s.has("cheer_t"):
		cues.append([float(s["cheer_t"]), OfficeCrew._sound.bind("crew_bones"), false])


## L'équipe laisse ce qu'elle faisait et s'en va par où elle est venue (un mini-jeu commence, un écran s'ouvre, un
## récit…). Rien de ce qui restait à faire n'arrive, ni coup de marteau ni son ; une marque pas encore posée retourne en
## tête de la file.
static func _dismiss(s: Dictionary) -> void:
	s["leaving"] = true
	var t := float(s["clock"])
	s["cues"] = []
	if s.has("mark") and not bool(s.get("placed", false)):
		_queue.push_front({"mark": s["mark"], "rect": s["rect"]})
	if s.has("piece") and not bool(s.get("placed", false)):
		_queue.push_front({"piece": s["piece"]})   # [decor] la pièce repart avec eux et attend l'équipe suivante
	var door := Vector2(DOOR_X, FLOOR_Y)
	var actors: Array = s["actors"]
	var end := t
	match String(s["kind"]):
		"nacelle":
			# la nacelle remonte d'où elle est ; on s'y tient, outil en main
			var nc: Dictionary = s["nacelle"]
			var y := _nacelle_y(nc, t)
			var top := float(nc.get("top", TOP_Y))   # [decor] (treuil : plus haut, la pièce pend dessous)
			end = t + maxf(0.05, (y - top) / HOIST)
			nc["keys"] = [[t, y], [end, top]]
			for a: Dictionary in actors:
				var now := _cut(a, t)
				_stay(a, end - t, "ride", String(now[2]), float(now[3]))
			if s.has("cargo") and not bool(s.get("placed", false)):
				# [decor] treuil : les cordes remontent la pièce sous la planche pendant que la nacelle remonte
				var c: Dictionary = s["cargo"]
				c["drop"] = [t, end, _cargo_rel(c, t).y, float((c["rel0"] as Vector2).y)]
		"carry":
			# [decor] les porteurs se relèvent s'ils posaient, et repartent à droite, le meuble sur la tête
			var lead: Vector2 = _cut(actors[0], t)[0]
			var walk_y := float(s["walk_y"])
			var dx := float(s["exit_x"]) - lead.x
			for a: Dictionary in actors:
				var now := _cut(a, t)
				var p: Vector2 = now[0]
				var prop := String(now[2])
				if p.y > walk_y + 0.5:
					_go(a, Vector2(p.x, walk_y), "climb", prop, CLIMB * 1.5, -1.0)
				_go(a, Vector2(p.x + dx, walk_y), "head_walk" if prop == "charge" else "walk", prop, WALK * CARRY_WALK)
		"ladder":
			var l: Dictionary = s["ladder"]
			var a: Dictionary = actors[0]
			if t < float(l["t_take"]):
				var now := _cut(a, t)
				if t < float(l["t_set"]):
					l["t_set"] = INF   # il arrivait, l'escabeau sur la tête : demi-tour
					_go(a, door, "head_walk", "escabeau")
				else:
					var p: Vector2 = now[0]
					if p.y < FLOOR_Y - 0.5:
						_go(a, Vector2(p.x, FLOOR_Y), "climb", "", CLIMB * 1.4, 1.0)
					elif p.distance_to(l["pos"]) > 0.5:
						_go(a, l["pos"], "walk", "", WALK * 0.5)
					_stay(a, 0.25, "ride")
					l["t_take"] = float(a["t"])
					_go(a, door, "head_walk", "escabeau")
			if actors.size() > 1:
				var b: Dictionary = actors[1]
				if String(_cut(b, t)[1]) == "none":
					_stay(b, 0.01, "none")   # il n'était pas encore entré
				else:
					_go(b, door, "carry", "carton")
		"popup":
			_cut(actors[0], t)
			_go(actors[0], s["low"], "climb", "", CLIMB * 1.5, 1.0)
		"sweep":
			var a: Dictionary = actors[0]
			if t < float(((a["segs"] as Array)[0] as Array)[1]):   # il arrivait encore : demi-tour, il balaiera une autre fois
				_cut(a, t)
				_go(a, door, "walk", "balai")
		"walk":
			# [coin] à pied dans le coin : chacun repart vers la droite, d'où il est venu, en repassant devant le paillasson
			var right: Vector2 = s["door"]
			# [decor] un meuble pas encore posé repart avec ses porteurs, de nouveau sur leurs crânes ; ils repassent à
			# droite de la caisse des objets perdus (`lane_x`)
			var loaded := s.has("cargo") and not bool(s.get("placed", false))
			if loaded:
				var c: Dictionary = s["cargo"]
				c["drop"] = [t, t + 0.3, _cargo_rel(c, t).y, float(c["high"])]
			var lane_x := float(s.get("lane_x", -INF))
			for a: Dictionary in actors:
				var now := _cut(a, t)
				if String(now[1]) == "none":
					_stay(a, 0.01, "none")   # il n'était pas encore entré
					continue
				var p: Vector2 = now[0]
				var prop := "charge" if loaded else String(now[2])
				var gait := "carry" if prop == "carton" else ("head_walk" if prop == "charge" else "walk")
				var speed := WALK * CARRY_WALK if loaded else WALK
				var ax := lane_x + float(a.get("dx", 0.0))
				if p.x < ax - 0.5:
					_go(a, Vector2(ax, p.y), gait, prop, speed)
					p = a["p"]
				if absf(p.y - right.y) > 0.5:
					_go(a, Vector2(p.x, right.y), gait, prop, speed)
				_go(a, right, gait, prop, speed)
	for a: Dictionary in actors:
		end = maxf(end, float(a["t"]))
	s["dur"] = end


## Coupe la suite de l'acteur `a` à l'instant `t` : il reste où il en est. Renvoie [pieds, pose, accessoire, sens].
static func _cut(a: Dictionary, t: float) -> Array:
	var keep: Array = []
	var segs: Array = a["segs"]
	var now: Array = [a["p"], "ride", "", 1.0]
	if not segs.is_empty():
		var g0: Array = segs[0]
		now = [g0[2], g0[4], g0[5], g0[6]]
	for g: Array in segs:
		if float(g[1]) <= t:
			keep.append(g)
			now = [g[3], g[4], g[5], g[6]]
		elif float(g[0]) < t:
			var p: Vector2 = (g[2] as Vector2).lerp(g[3], (t - float(g[0])) / (float(g[1]) - float(g[0])))
			keep.append([g[0], t, g[2], p, g[4], g[5], g[6]])
			now = [p, g[4], g[5], g[6]]
		else:
			break
	a["segs"] = keep
	a["t"] = t
	a["p"] = now[0]
	return now


## La hauteur de la planche de la nacelle à l'instant `t` (mêmes clés et même lissage que `_draw_nacelle`).
static func _nacelle_y(nc: Dictionary, t: float) -> float:
	var keys: Array = nc["keys"]
	var y := float(keys[keys.size() - 1][1])
	for i in keys.size() - 1:
		if t >= float(keys[i][0]) and t < float(keys[i + 1][0]):
			var u := (t - float(keys[i][0])) / maxf(0.001, float(keys[i + 1][0]) - float(keys[i][0]))
			return lerpf(float(keys[i][1]), float(keys[i + 1][1]), u * u * (3.0 - 2.0 * u))
	if t < float(keys[0][0]):
		return float(keys[0][1])
	return y


## `n` stagiaires différents (InternRoster.INTERNS), tirés d'un sac : chacun des dix vient une fois avant qu'on en revoie
## un (on les voit vite tous), et le dernier venu ne revient pas tout de suite quand le sac se remplit.
static func _pick(n: int) -> Array:
	var out: Array = []
	while out.size() < n:
		var free: Array = _bag.filter(func(w: int) -> bool: return not out.has(w))
		if free.is_empty():
			_bag = range(InternRoster.INTERNS.size())
			var last := _last_who
			free = _bag.filter(func(w: int) -> bool: return not out.has(w) and w != last)
			if free.is_empty():
				break
		var who: int = free[_rng.randi() % free.size()]
		_bag.erase(who)
		out.append(who)
		_last_who = who
	return out


# ---------------------------------------------------------------- les chorégraphies

## Un acteur : qui il est, et la suite de ses segments [début, fin, de, à, pose, accessoire, sens].
static func _actor(who: int, start: Vector2) -> Dictionary:
	return {"who": who, "segs": [], "t": 0.0, "p": start}


static func _go(a: Dictionary, to: Vector2, pose: String, prop: String = "", speed: float = WALK, face: float = 0.0) -> void:
	var from: Vector2 = a["p"]
	var d := maxf(0.05, from.distance_to(to) / speed)
	var f := face if face != 0.0 else (-1.0 if to.x < from.x else 1.0)
	(a["segs"] as Array).append([float(a["t"]), float(a["t"]) + d, from, to, pose, prop, f])
	a["t"] = float(a["t"]) + d
	a["p"] = to


static func _stay(a: Dictionary, d: float, pose: String, prop: String = "", face: float = 1.0) -> void:
	(a["segs"] as Array).append([float(a["t"]), float(a["t"]) + d, a["p"], a["p"], pose, prop, face])
	a["t"] = float(a["t"]) + d


static func _until(a: Dictionary, t: float, pose: String, prop: String = "", face: float = 1.0) -> void:
	if t > float(a["t"]):
		_stay(a, t - float(a["t"]), pose, prop, face)


## En nacelle (plan « fond ») : elle descend du plafond jusqu'à `y` (dessus de la planche) autour de `x`, les stagiaires
## `crew` travaillent `work` secondes dans la pose `pose`, la nacelle recule de `back` px, ils sont contents, ils remontent.
static func _nacelle_show(x: float, y: float, crew: Array, pose: String, work: float, prop: String, face: float,
		back: float, speed: float = HOIST, top: float = TOP_Y) -> Dictionary:
	var n := crew.size()
	var down := (y - top) / speed
	var t_work := down + 0.15
	var t_done := t_work + work
	var t_back := t_done + (0.35 if back > 0.0 else 0.0)
	var t_up := t_back + (1.15 if back > 0.0 else 0.5)
	var dur := t_up + (y + back - top) / HOIST
	var keys := [[0.0, top], [down, y], [t_done, y], [t_back, y + back], [t_up, y + back], [dur, top]]
	var actors: Array = []
	for i in n:
		var a := _actor(int(crew[i]), Vector2((float(i) - float(n - 1) * 0.5) * SLOT * size_k, 0.0))
		# à plusieurs : un seul marteau, les autres tiennent ou vissent
		var mine := pose if (i == n - 1 or pose != "hammer") else "screw"
		var f := face if i == n - 1 or n == 1 else -face
		var held := prop if mine == pose else ""   # il garde son outil à la main du début à la fin
		_stay(a, t_work, "ride", held, f)
		_stay(a, work, mine, held, f)
		if back > 0.0:
			_stay(a, t_back - t_done + 0.1, "ride", held, f)
			_stay(a, t_up - t_back - 0.1, "cheer", held, f)
		_until(a, dur, "ride", held, f)
		actors.append(a)
	var s := {"kind": "nacelle", "plane": "fond", "clock": 0.0, "dur": dur, "actors": actors, "cues": [], "cue_t": t_done,
		"nacelle": {"x": x, "n": n, "keys": keys, "top": top}}
	if back > 0.0:
		s["cheer_t"] = t_back + 0.1
	_sound_cues(s, pose, t_work, work)
	return s


## À l'escabeau (plan « devant ») : le premier stagiaire arrive par la gauche, l'escabeau sur la tête, le pose en `x`,
## monte de `up` px, travaille `work` secondes, redescend, recule d'un pas, est content, reprend l'escabeau et repart.
## Le second, s'il y en a un, suit avec un carton, le tend à bout de bras pendant le travail, puis repart avec.
static func _ladder_show(x: float, up: float, crew: Array, pose: String, work: float, prop: String, party: bool) -> Dictionary:
	var foot := Vector2(x, FLOOR_Y)
	var a := _actor(int(crew[0]), Vector2(DOOR_X, FLOOR_Y))
	_go(a, foot, "head_walk", "escabeau")
	var t_set := float(a["t"])
	_stay(a, 0.3, "ride")
	_go(a, foot + Vector2(0.0, -up), "climb", "", CLIMB, 1.0)
	var t_work := float(a["t"])
	_stay(a, work, pose, prop)
	var t_done := float(a["t"])
	_go(a, foot, "climb", "", CLIMB * 1.4, 1.0)
	var t_cheer := -1.0
	if party:
		_go(a, foot + Vector2(-17.0, 0.0), "walk", "", WALK * 0.5, 1.0)   # un pas en arrière, sans se retourner
		t_cheer = float(a["t"])
		_stay(a, 1.05, "cheer")
		_go(a, foot, "walk", "", WALK * 0.5)
	_stay(a, 0.25, "ride")
	var t_take := float(a["t"])
	_go(a, Vector2(DOOR_X, FLOOR_Y), "head_walk", "escabeau")
	var actors: Array = [a]
	if crew.size() > 1:
		var b := _actor(int(crew[1]), Vector2(DOOR_X, FLOOR_Y))
		_stay(b, 0.55, "none")
		_go(b, foot + Vector2(-52.0, 0.0), "carry", "carton")
		_until(b, t_work, "hold", "carton")
		_stay(b, work, "reach", "carton")
		_until(b, t_done + 0.55, "hold", "carton")
		_stay(b, 1.05, "cheer", "carton")
		_until(b, t_take - 0.3, "hold", "carton")
		_go(b, Vector2(DOOR_X, FLOOR_Y), "carry", "carton")
		actors.append(b)
	var dur := 0.0
	for c: Dictionary in actors:
		dur = maxf(dur, float(c["t"]))
	var s := {"kind": "ladder", "plane": "devant", "clock": 0.0, "dur": dur, "actors": actors, "cues": [], "cue_t": t_done,
		"ladder": {"pos": foot, "t_set": t_set, "t_take": t_take}}
	if t_cheer >= 0.0:
		s["cheer_t"] = t_cheer
	_sound_cues(s, pose, t_work, work)
	return s


## De derrière le guichet (plan « fond » : tout ce qui est sous DecorData.CUT est caché par le guichet) : il monte en
## `x`, pose à bout de bras pendant `work` secondes, est content, redescend. Le passage proposé par l'agent « entree ».
static func _popup_show(x: float, who: int, work: float) -> Dictionary:
	var h := 72.5 * size_k
	var low := Vector2(x, DecorData.CUT + h + 8.0)
	var high := Vector2(x, DecorData.CUT + h * 0.28)
	var a := _actor(who, low)
	_go(a, high, "climb", "", CLIMB * 1.5, 1.0)
	_stay(a, work, "screw")
	var t_done := float(a["t"])
	_stay(a, 0.3, "ride")
	var t_cheer := float(a["t"])
	_stay(a, 1.05, "cheer")
	_go(a, low, "climb", "", CLIMB * 1.5, 1.0)
	var s := {"kind": "popup", "plane": "fond", "clock": 0.0, "dur": float(a["t"]), "actors": [a], "cues": [], "cue_t": t_done,
		"low": low, "cheer_t": t_cheer}
	_sound_cues(s, "screw", 0.0, 0.0)
	return s


## Un coup de balai devant le guichet : il arrive par la gauche, le balai sur l'épaule, puis balaie en repartant.
static func _sweep_show(who: int) -> Dictionary:
	var a := _actor(who, Vector2(DOOR_X, FLOOR_Y))
	_go(a, Vector2(176.0, FLOOR_Y), "walk", "balai")
	_stay(a, 0.35, "ride", "balai", -1.0)
	var t_sweep := float(a["t"])
	_go(a, Vector2(DOOR_X, FLOOR_Y), "sweep", "balai", 36.0)
	var s := {"kind": "sweep", "plane": "devant", "clock": 0.0, "dur": float(a["t"]), "actors": [a], "cues": [], "cue_t": 0.0}
	_sound_cues(s, "sweep", t_sweep, float(a["t"]) - t_sweep)
	return s


## [coin] L'équipe d'une déco du coin découvert par le registre replié (une fiche de `FloorMarksData.CORNER`) : en
## nacelle pour ce qui va au mur (elle descend du plafond du coin ; `at` : le milieu du dessus de sa planche), à pied
## pour ce qui se pose par terre ou sur un siège (`at` : les pieds de celui qui pose). Geste `pose`, tourné vers `face`.
static func _corner_show(e: Dictionary, crew: Array) -> Dictionary:
	var at: Vector2 = e["at"]
	var pose := String(e.get("pose", "hammer"))
	var face := float(e.get("face", 1.0))
	var prop := String(CORNER_TOOLS.get(pose, ""))
	if String(e.get("show", "")) == "nacelle":
		var s := _nacelle_show(at.x, at.y, crew, pose, 2.4, prop, face, 13.0)
		s["plane"] = "coin"
		return s
	return _walk_show(at, crew, pose, 2.0, prop, face)


## [coin] À pied, dans le coin : il entre par la droite (`FloorMarksData.CORNER_DOOR`, hors de l'écran, sous la languette
## du registre replié), passe devant le paillasson, au-dessus de la trappe (on le voit en entier), puis va jusqu'à
## `at` ; il travaille `work` secondes tourné vers `face`, recule
## d'un pas sans se retourner, est content, et repart par où il est venu. Le second, s'il y en a un, suit avec un carton
## qu'il tend pendant le travail, un peu en retrait.
static func _walk_show(at: Vector2, crew: Array, pose: String, work: float, prop: String, face: float) -> Dictionary:
	var door: Vector2 = FloorMarksData.CORNER_DOOR
	var a := _actor(int(crew[0]), door)
	_go(a, Vector2(at.x, door.y), "walk", prop)
	if absf(at.y - door.y) > 0.5:
		_go(a, at, "walk", prop)
	_stay(a, 0.25, "ride", prop, face)
	var t_work := float(a["t"])
	_stay(a, work, pose, prop, face)
	var t_done := float(a["t"])
	var back := at + Vector2(-face * 14.0, 0.0)
	_go(a, back, "walk", prop, WALK * 0.5, face)
	var t_cheer := float(a["t"])
	_stay(a, 1.05, "cheer", prop, face)
	if absf(back.y - door.y) > 0.5:
		_go(a, Vector2(back.x, door.y), "walk", prop)
	_go(a, door, "walk", prop)
	var actors: Array = [a]
	if crew.size() > 1:
		var spot := at + Vector2(-face * 46.0, 0.0)
		var b := _actor(int(crew[1]), door)
		_stay(b, 0.55, "none")
		_go(b, Vector2(spot.x, door.y), "carry", "carton")
		if absf(spot.y - door.y) > 0.5:
			_go(b, spot, "carry", "carton")
		_until(b, t_work, "hold", "carton", face)
		_stay(b, work, "reach", "carton", face)
		_until(b, t_cheer, "hold", "carton", face)
		_stay(b, 1.05, "cheer", "carton", face)
		if absf(spot.y - door.y) > 0.5:
			_go(b, Vector2(spot.x, door.y), "carry", "carton")
		_go(b, door, "carry", "carton")
		actors.append(b)
	var dur := 0.0
	for c: Dictionary in actors:
		dur = maxf(dur, float(c["t"]))
	var s := {"kind": "walk", "plane": "coin", "clock": 0.0, "dur": dur, "actors": actors, "cues": [], "cue_t": t_done,
		"cheer_t": t_cheer, "door": door}
	_sound_cues(s, pose, t_work, work)
	return s


# ---------------------------------------------------------------- [decor] les pièces du décor qu'on apporte

## [decor] Portée sur le crâne, à deux ou trois (un gros meuble) : ils sortent de derrière le registre (à droite de
## x = 880), le meuble sur la tête, longent le mur derrière le guichet (on voit leurs crânes et leurs bras levés), le
## descendent à sa place en s'accroupissant derrière le guichet, se relèvent, sont contents et repartent à droite.
static func _carry_show(id: String, crew: Array) -> Dictionary:
	var r := DecorPieces.rect_of(id)
	var n := crew.size()
	var half := float(n - 1) * 0.5 * CARRY_GAP
	var start := 880.0 + maxf(r.size.x * 0.5, half + 22.0) + 4.0   # tout le monde caché derrière le registre
	var dest := r.get_center().x
	var drop := r.end.y - (CARRY_Y - CARRY_LIFT)   # de combien ils descendent pour la poser
	var actors: Array = []
	var t_set := 0.0
	var t_cheer := 0.0
	for i in n:
		var dx := float(i) * CARRY_GAP - half
		var a := _actor(int(crew[i]), Vector2(start + dx, CARRY_Y))
		_go(a, Vector2(dest + dx, CARRY_Y), "head_walk", "charge", WALK * CARRY_WALK)
		_stay(a, 0.25, "hold", "charge", -1.0)
		_go(a, Vector2(dest + dx, CARRY_Y + drop), "climb", "charge", CLIMB, -1.0)
		t_set = float(a["t"])
		_stay(a, 0.2, "ride", "", -1.0)
		_go(a, Vector2(dest + dx, CARRY_Y), "climb", "", CLIMB * 1.5, -1.0)
		t_cheer = float(a["t"])
		_stay(a, 1.05, "cheer", "", -1.0)
		_go(a, Vector2(start + dx, CARRY_Y), "walk", "")
		actors.append(a)
	var lead := Vector2(dest - half, CARRY_Y + drop)   # les pieds du premier porteur quand le meuble est posé
	var s := {"kind": "carry", "plane": "fond", "clock": 0.0, "dur": float((actors[0] as Dictionary)["t"]), "actors": actors,
		"cues": [], "cue_t": t_set, "cheer_t": t_cheer, "walk_y": CARRY_Y, "exit_x": start - half,
		"cargo": {"on": "actor", "rel": r.position - lead}}
	_sound_cues(s, "carry", 0.0, 0.0)
	return s


## [decor] Portée sur le crâne, à deux ou trois, dans le coin découvert par le registre replié (la fontaine, le
## portemanteau) : ils entrent par la droite devant le paillasson (FloorMarksData.CORNER_DOOR), le meuble sur la tête,
## tournent vers le fond à droite de la caisse des objets perdus (CORNER_LANE_X), vont jusque devant sa place, le posent en
## baissant les bras, sont contents sur place (un pas en arrière mettrait ceux de la fontaine sur la caisse) et
## repartent par où ils sont venus. Le meuble porté passe devant les décos des étages du coin (c'est ce plan qui le
## dessine, `_draw_cargo`) ; posé, il retourne derrière elles.
static func _corner_carry_show(id: String, crew: Array) -> Dictionary:
	var r := DecorPieces.rect_of(id)
	var n := crew.size()
	var half := float(n - 1) * 0.5 * CARRY_GAP
	var door: Vector2 = FloorMarksData.CORNER_DOOR
	var dest := Vector2(r.get_center().x, r.end.y + CORNER_FRONT)   # les pieds du milieu de l'équipe, le meuble posé
	var turn := maxf(dest.x, CORNER_LANE_X)                         # où ils quittent leur passage pour aller vers le fond
	var slow := WALK * CARRY_WALK
	var high := -CORNER_LIFT - r.size.y                             # le meuble sur leurs crânes
	var actors: Array = []
	var t_lift := 0.0
	var t_set := 0.0
	var t_cheer := 0.0
	for i in n:
		var dx := float(i) * CARRY_GAP - half
		var a := _actor(int(crew[i]), door + Vector2(dx + half, 0.0))
		a["dx"] = dx
		_go(a, Vector2(turn + dx, door.y), "head_walk", "charge", slow)
		_go(a, Vector2(turn + dx, dest.y), "head_walk", "charge", slow, -1.0)
		if turn > dest.x + 0.5:
			_go(a, Vector2(dest.x + dx, dest.y), "head_walk", "charge", slow)
		_stay(a, 0.25, "hold", "charge", -1.0)
		t_lift = float(a["t"])
		_stay(a, CORNER_DROP, "hold", "", -1.0)
		t_set = float(a["t"])
		_stay(a, 0.3, "ride", "", -1.0)
		t_cheer = float(a["t"])
		_stay(a, 1.05, "cheer", "", -1.0)
		if turn > dest.x + 0.5:
			_go(a, Vector2(turn + dx, dest.y), "walk", "")
		_go(a, Vector2(turn + dx, door.y), "walk", "", WALK, 1.0)
		_go(a, door + Vector2(dx + half, 0.0), "walk", "")
		actors.append(a)
	var dur := 0.0
	for c: Dictionary in actors:
		dur = maxf(dur, float(c["t"]))
	var rel := r.position - Vector2(dest.x - half, dest.y)   # depuis les pieds du premier porteur, le meuble posé
	var s := {"kind": "walk", "plane": "coin", "clock": 0.0, "dur": dur, "actors": actors, "cues": [], "cue_t": t_set,
		"cheer_t": t_cheer, "door": door, "lane_x": turn,
		"cargo": {"on": "actor", "rel": rel, "high": high, "drop": [t_lift, t_set, high, rel.y], "drawn": true}}
	_sound_cues(s, "carry", 0.0, 0.0)
	return s


## [decor] Descendue au bout de deux cordes (sur un meuble) : la nacelle descend du plafond, la pièce pendue dessous,
## s'arrête en `at` (le milieu du dessus de sa planche) ; les stagiaires font filer les cordes jusqu'à ce que la pièce
## soit posée, les cordes remontent, la nacelle recule un peu, ils sont contents, elle remonte.
static func _hoist_show(id: String, crew: Array, at: Vector2) -> Dictionary:
	var r := DecorPieces.rect_of(id)
	var e := DecorPieces.entry(id)
	var rel0 := Vector2(r.position.x - at.x, HANG)   # la pièce sous la planche, au départ
	var rel1 := r.position - at                       # à sa place
	var lower := maxf(0.3, (rel1.y - rel0.y) / ROPE_SPEED)
	var top := TOP_Y - HANG - r.size.y - 6.0          # elle part d'assez haut pour que la pièce pendue ne se voie pas
	var s := _nacelle_show(at.x, at.y, crew, "screw", lower + 0.7, "", float(e.get("face", 1.0)), 13.0, HOIST, top)
	var t_work := float((((s["nacelle"] as Dictionary)["keys"] as Array)[1] as Array)[0]) + 0.15
	var t_set := t_work + lower
	s["cue_t"] = t_set
	s["cargo"] = {"on": "plank", "rel": rel0, "rel0": rel0, "drop": [t_work, t_set, rel0.y, rel1.y],
		"hook": float(e.get("hook", 0.0)), "retract": [t_set + 0.2, t_set + 0.7]}
	return s


## [decor] À bout de bras (l'affiche sur le grand classeur) : un stagiaire monte de derrière le guichet juste dessous, la
## pièce sur le crâne, la plaque à sa place d'un petit coup, baisse les bras, est content et redescend.
static func _stand_show(id: String, who: int, face: float) -> Dictionary:
	var r := DecorPieces.rect_of(id)
	var x := r.get_center().x
	var high := r.end.y + STAND_LIFT                          # ses pieds quand la pièce est à sa place
	var low := DecorData.CUT + r.size.y + STAND_LIFT + 8.0    # caché derrière le guichet, la pièce aussi
	var a := _actor(who, Vector2(x, low))
	_go(a, Vector2(x, high + STAND_PUSH), "climb", "charge", CLIMB * 1.5, face)
	_stay(a, 0.3, "hold", "charge", face)
	_go(a, Vector2(x, high), "climb", "charge", 24.0, face)
	var t_done := float(a["t"])
	_stay(a, 0.35, "ride", "", face)
	var t_cheer := float(a["t"])
	_stay(a, 1.05, "cheer", "", face)
	_go(a, Vector2(x, low), "climb", "", CLIMB * 1.5, face)
	var s := {"kind": "popup", "plane": "fond", "clock": 0.0, "dur": float(a["t"]), "actors": [a], "cues": [], "cue_t": t_done,
		"low": Vector2(x, low), "cheer_t": t_cheer, "cargo": {"on": "actor", "rel": r.position - Vector2(x, high)}}
	_sound_cues(s, "screw", 0.0, 0.0)
	return s


## [decor] La place de la pièce portée (le coin haut gauche de son image) par rapport à ce qui la porte (les pieds du
## premier porteur, ou le milieu du dessus de la planche), à l'instant `t`.
static func _cargo_rel(c: Dictionary, t: float) -> Vector2:
	var rel: Vector2 = c["rel"]
	if c.has("drop"):
		var d: Array = c["drop"]
		var u := clampf((t - float(d[0])) / maxf(0.001, float(d[1]) - float(d[0])), 0.0, 1.0)
		rel.y = lerpf(float(d[2]), float(d[3]), u * u * (3.0 - 2.0 * u))
	return rel


## [decor] Le décalage, depuis sa place, de la pièce que porte l'équipe `s` à l'instant `t` (Vector2.INF : posée).
static func _cargo_offset(s: Dictionary, t: float) -> Vector2:
	if bool(s.get("placed", false)):
		return Vector2.INF
	var c: Dictionary = s["cargo"]
	var base := Vector2.ZERO
	if String(c["on"]) == "plank":
		var nc: Dictionary = s["nacelle"]
		base = Vector2(float(nc["x"]), _nacelle_y(nc, t))
	else:
		base = _feet_at((s["actors"] as Array)[0], t)
	return base + _cargo_rel(c, t) - DecorPieces.rect_of(String(s["piece"])).position


## [decor] Les pieds de l'acteur `a` à l'instant `t`.
static func _feet_at(a: Dictionary, t: float) -> Vector2:
	var segs: Array = a["segs"]
	if segs.is_empty():
		return a["p"]
	for g: Array in segs:
		if t < float(g[1]):
			if t <= float(g[0]):
				return g[2]
			return (g[2] as Vector2).lerp(g[3], (t - float(g[0])) / maxf(0.001, float(g[1]) - float(g[0])))
	return (segs[segs.size() - 1] as Array)[3]


## [decor] Les pièces portées par les équipes de ce plan suivent leurs porteurs (à chaque dessin).
func _carry_cargo() -> void:
	for s: Dictionary in _shows:
		if String(s["plane"]) == plane and s.has("cargo") and s.has("piece"):
			if bool((s["cargo"] as Dictionary).get("drawn", false)):
				continue   # dans le coin, c'est ce plan qui la dessine (`_draw_cargo`)
			var off := _cargo_offset(s, float(s["clock"]))
			if off != Vector2.INF:
				DecorPieces.lift(String(s["piece"]), off)


# ---------------------------------------------------------------- le dessin

static func _texture(part: String) -> Texture2D:
	if not OfficeCrewData.PARTS.has(part):
		return InternArt.texture(part)
	if _tex.has(part):
		return _tex[part]
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load(OfficeCrewData.DIR + part + ".png") as Texture2D
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tex[part] = ct
	return ct


func _part(part: String, xf: Transform2D, alpha: float = 1.0) -> void:
	var tex := _texture(part)
	if tex == null:
		return
	var info: Dictionary = OfficeCrewData.PARTS[part] if OfficeCrewData.PARTS.has(part) else InternRoster.PARTS[part]
	draw_set_transform_matrix(xf)
	draw_texture_rect(tex, Rect2(-(info["origin"] as Vector2), info["size"]), false, Color(1.0, 1.0, 1.0, alpha))


func _draw() -> void:
	_drawn = false
	for s: Dictionary in _shows:
		if String(s["plane"]) != plane:
			continue
		_drawn = true
		var t: float = s["clock"]
		var base := Vector2.ZERO
		if s.has("nacelle"):
			base = _draw_nacelle(s["nacelle"], t)
			if s.has("cargo") and s.has("piece") and String((s["cargo"] as Dictionary)["on"]) == "plank":
				_draw_ropes(s, t)   # [decor] treuil : les cordes de la pièce qui pend sous la planche
		if s.has("cargo") and bool((s["cargo"] as Dictionary).get("drawn", false)):
			_draw_cargo(s, t)   # [decor] le meuble porté dans le coin, derrière ses porteurs
		var carried := true
		_grounded = String(s["kind"]) == "walk"   # [coin] à pied sur le carrelage du coin : leur ombre les suit partout
		if s.has("ladder"):
			var l: Dictionary = s["ladder"]
			carried = t < float(l["t_set"]) or t >= float(l["t_take"])
			if not carried:
				_part("escabeau", Transform2D(0.0, Vector2(size_k, size_k), 0.0, l["pos"]))
		for a: Dictionary in s["actors"]:
			for g: Array in a["segs"]:
				if t >= float(g[0]) and t < float(g[1]):
					var u := (t - float(g[0])) / (float(g[1]) - float(g[0]))
					var feet: Vector2 = base + (g[2] as Vector2).lerp(g[3], u)
					var prop := String(g[5])
					if prop == "escabeau" and not carried:
						prop = ""
					_puppet(int(a["who"]), feet, String(g[4]), t - float(g[0]), float(g[1]) - float(g[0]), prop, float(g[6]),
							(g[2] as Vector2).distance_squared_to(g[3]) > 1.0)
					break
	draw_set_transform_matrix(Transform2D.IDENTITY)


## [decor] Le meuble que porte l'équipe `s` dans le coin, à l'instant `t` : dessiné ici, derrière ses porteurs et devant
## les décos des étages du coin (qu'il croise en chemin) ; rien une fois posé (DecorPieces le montre à sa place).
func _draw_cargo(s: Dictionary, t: float) -> void:
	var off := _cargo_offset(s, t)
	if off == Vector2.INF:
		return
	var r := DecorPieces.rect_of(String(s["piece"]))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(Background.tex(String(s["piece"])), Rect2(r.position + off, r.size), false)


## La nacelle à l'instant `t` : ses cordes jusqu'au plafond, sa planche. Renvoie le milieu du dessus de la planche.
func _draw_nacelle(nc: Dictionary, t: float) -> Vector2:
	var keys: Array = nc["keys"]
	var y := float(keys[keys.size() - 1][1])
	var swing := 0.0
	for i in keys.size() - 1:
		if t >= float(keys[i][0]) and t < float(keys[i + 1][0]):
			var u := (t - float(keys[i][0])) / maxf(0.001, float(keys[i + 1][0]) - float(keys[i][0]))
			y = lerpf(float(keys[i][1]), float(keys[i + 1][1]), u * u * (3.0 - 2.0 * u))
			if float(keys[i][1]) != float(keys[i + 1][1]):
				swing = sin(t * 2.3) * 1.2 * sin(PI * u)   # elle pend à ses cordes : elle ondule un peu en route
			break
	var n: int = nc["n"]
	var k := size_k
	# quand elle s'arrête, elle se balance encore un instant
	for i in range(1, keys.size() - 1):
		var since := t - float(keys[i][0])
		if since >= 0.0 and since < 1.4 and float(keys[i - 1][1]) != float(keys[i][1]) and float(keys[i][1]) == float(keys[i + 1][1]):
			swing = 2.2 * exp(-3.0 * since) * sin(since * 7.0)
	var p := Vector2(float(nc["x"]) + swing, y)
	var half: float = (float([55.0, 95.0, 135.0][n - 1]) * 0.5 - 4.5) * k
	for sg: float in [-1.0, 1.0]:
		var top := p.y - 12.0 * k
		while top > -4.0:
			top -= OfficeCrewData.ROPE_LEN * k
			_part("corde", Transform2D(0.0, Vector2(k, k), 0.0, Vector2(p.x + sg * half, top)))
	_part("nacelle_%d" % n, Transform2D(0.0, Vector2(k, k), 0.0, p))
	return p


## [decor] Les deux cordes du treuil, de sous la planche à la pièce qui pend (attachées à `hook` de sa hauteur) ; la
## pièce posée, elles remontent.
func _draw_ropes(s: Dictionary, t: float) -> void:
	var c: Dictionary = s["cargo"]
	var nc: Dictionary = s["nacelle"]
	var r := DecorPieces.rect_of(String(s["piece"]))
	var y_plank := _nacelle_y(nc, t)
	var rel := _cargo_rel(c, t)
	var hook := float(c["hook"]) * r.size.y
	var end_y := y_plank + rel.y + hook
	if bool(s.get("placed", false)):
		var rt: Array = c["retract"]
		var u := clampf((t - float(rt[0])) / maxf(0.001, float(rt[1]) - float(rt[0])), 0.0, 1.0)
		if u >= 1.0:
			return
		end_y = lerpf(r.position.y + hook, y_plank + 6.0, u * u * (3.0 - 2.0 * u))
	var cx := float(nc["x"]) + rel.x + r.size.x * 0.5
	var dx := minf(r.size.x * 0.3, 16.0)
	for sg: float in [-1.0, 1.0]:
		_rope(Vector2(cx + sg * dx, y_plank + 5.0), end_y)


## [decor] Une corde droite de `from` jusqu'à la hauteur `to_y` : des tronçons de la corde de la nacelle, le dernier coupé.
func _rope(from: Vector2, to_y: float) -> void:
	if to_y - from.y < 1.0:
		return
	var tex := _texture("corde")
	var sz: Vector2 = (OfficeCrewData.PARTS["corde"]["size"] as Vector2) * size_k
	var px := tex.get_size()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var y := from.y
	while y < to_y - 0.5:
		var seg := minf(sz.y, to_y - y)
		draw_texture_rect_region(tex, Rect2(from.x - sz.x * 0.5, y, sz.x, seg), Rect2(0.0, 0.0, px.x, px.y * seg / sz.y))
		y += seg


## Un stagiaire : `who` (InternRoster.INTERNS), pieds en `feet`, dans la pose `pose` depuis `u` secondes (sur `d`),
## avec l'accessoire `prop`, tourné vers la droite (`face` = 1) ou la gauche (-1). `moving` : il se déplace.
func _puppet(who: int, feet: Vector2, pose: String, u: float, d: float, prop: String, face: float, moving: bool) -> void:
	if pose == "none":
		return
	var me: Dictionary = InternRoster.INTERNS[who]
	var id: String = me["id"]
	var k := size_k * float(me["scale"])
	var sway := 0.0
	var hop := 0.0
	var tilt := deg_to_rad(float(me["tilt"]))
	var leg_r := 0.0                 # jambes : degrés vers l'extérieur
	var leg_l := 0.0
	var ar := Vector2(8.0, 8.0)      # bras droit de l'image (bras, avant-bras) : degrés vers l'extérieur
	var al := Vector2(8.0, 8.0)
	var prop_rot := 0.0
	var prop_at := "r"               # « r » : main droite ; « belly » : devant soi ; « top » : sur la tête ; « both » : à deux mains
	var prop_pos := Vector2.ZERO
	var prop_flip := 1.0
	var shadow := true
	var ph := u * WALK_HZ * TAU
	var step := sin(ph)
	match pose:
		"ride":
			sway = 0.02 * sin(u * 2.1 + float(who))
			ar = Vector2(16.0, 10.0)
			al = Vector2(16.0, 10.0)
		"walk", "carry", "head_walk":
			sway = 0.06 * step
			hop = 1.6 * absf(cos(ph))
			leg_l = 19.0 * maxf(0.0, step)
			leg_r = 19.0 * maxf(0.0, -step)
			ar = Vector2(11.0 - 8.0 * step, 10.0)
			al = Vector2(11.0 + 8.0 * step, 10.0)
			tilt -= 0.5 * sway
		"climb":
			shadow = false
			var c := sin(u * TAU * 2.4)
			ar = Vector2(140.0 + 24.0 * c, -35.0)
			al = Vector2(140.0 - 24.0 * c, -35.0)
			leg_l = 15.0 * maxf(0.0, c)
			leg_r = 15.0 * maxf(0.0, -c)
			sway = 0.035 * c
		"cheer":
			var cy := fposmod(u * 1.9, 1.0)
			var s := sin(PI * clampf(cy / 0.55, 0.0, 1.0))
			hop = 6.5 * s
			# les bras sont courts : levés sur les côtés, pour qu'on voie les mains de part et d'autre du crâne
			ar = Vector2(112.0 + 26.0 * s, 4.0)
			al = Vector2(112.0 + 26.0 * s, 4.0)
			tilt += 0.09 * sin(u * 7.6 + float(who))
		"hammer":
			shadow = not moving and feet.y > FLOOR_Y - 1.0
			# il arme (lent), frappe (vite), reste un instant sur le clou
			var cy := fposmod(u / 0.48, 1.0)
			var w := 0.0
			if cy < 0.6:
				w = 1.0 - pow(1.0 - cy / 0.6, 2.0)
			elif cy < 0.74:
				w = 1.0 - pow((cy - 0.6) / 0.14, 2.0)
			ar = Vector2(60.0 + 35.0 * w, 40.0 + 10.0 * w)
			prop_rot = deg_to_rad(20.0 - 70.0 * w)
			sway = -0.035 * w
			tilt += 0.05 * w
		"screw":
			shadow = false
			var c := sin(u * 9.0 + float(who))
			ar = Vector2(128.0, 12.0 + 22.0 * c)
			al = Vector2(128.0, 12.0 - 22.0 * c)
			hop = 1.4 * absf(sin(u * 4.5))
			tilt -= 0.08
		"dust":
			shadow = false
			var c := sin(u * 9.5)
			ar = Vector2(122.0 + 13.0 * c, -8.0 + 13.0 * sin(u * 9.5 + 1.2))
			prop_rot = deg_to_rad(34.0 + 22.0 * c)
			sway = 0.02 * c
		"water":
			shadow = false
			var pour := smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(d - 0.5, d, u))
			ar = Vector2(60.0 + 6.0 * pour, 28.0)
			prop_rot = deg_to_rad(34.0 * pour)
			prop_flip = -1.0
			sway = 0.03 * pour
			tilt += 0.07 * pour
		"polish":
			shadow = feet.y > FLOOR_Y - 1.0
			ar = Vector2(132.0 + 12.0 * sin(u * 8.0), -14.0 + 14.0 * cos(u * 8.0))
			sway = 0.02 * sin(u * 8.0)
		"sweep":
			var c := sin(u * TAU * 1.5)
			sway = 0.04 * c
			leg_l = 12.0 * maxf(0.0, step)
			leg_r = 12.0 * maxf(0.0, -step)
			ar = Vector2(22.0, -80.0 + 8.0 * c)
			al = Vector2(22.0, -80.0 - 8.0 * c)
			prop_at = "both"
			prop_rot = deg_to_rad(-14.0 + 13.0 * c)
			prop_pos = Vector2(5.0 + 5.0 * c, -31.0)
		"hold":
			ar = Vector2(25.0, -75.0)
			al = Vector2(25.0, -75.0)
		"reach":
			ar = Vector2(156.0, -8.0)
			al = Vector2(156.0, -8.0)
			hop = 0.8 * absf(sin(u * 5.0))
	tilt += quirk_tilt(me, pose, u)
	if _grounded:
		shadow = true
	match prop:
		"carton":
			if pose == "reach" or pose == "cheer":
				prop_at = "top"
				prop_pos = Vector2(0.0, -72.0)
			else:
				prop_at = "belly"
				prop_pos = Vector2(0.0, -21.0)
				ar = Vector2(25.0, -75.0)
				al = Vector2(25.0, -75.0)
		"escabeau":
			# couché sur le crâne, les deux mains levées pour le tenir
			prop_at = "top"
			prop_rot = PI * 0.5
			prop_pos = Vector2(-37.5, -90.0)
			ar = Vector2(150.0, -15.0)
			al = Vector2(150.0, -15.0)
		"charge":
			# [decor] une pièce du décor posée sur le crâne (c'est DecorPieces qui la dessine) : les deux mains levées
			# pour la tenir ; rien d'autre à dessiner
			ar = Vector2(150.0, -15.0)
			al = Vector2(150.0, -15.0)
			prop = ""
		"arrosoir":
			prop_flip = -1.0   # le bec du côté où il regarde
		"balai":
			if pose != "sweep":
				# sur l'épaule
				ar = Vector2(30.0, 95.0)
				prop_rot = deg_to_rad(28.0)
	var body := Transform2D(sway, Vector2(k * face, k), 0.0, feet + Vector2(0.0, -hop * k))
	var hip := OfficeCrewData.HIP
	var sh := InternRoster.SHOULDER
	var up_r := Transform2D(deg_to_rad(-ar.x), sh)
	var fore_r := up_r * Transform2D(deg_to_rad(-ar.y), InternRoster.ELBOW)
	var up_l := Transform2D(deg_to_rad(al.x), Vector2(-sh.x, sh.y))
	var fore_l := up_l * Transform2D(deg_to_rad(al.y), InternRoster.ELBOW)
	var hand_r: Vector2 = fore_r * OfficeCrewData.HAND
	if prop_at == "r":
		prop_pos = hand_r
	var prop_xf := body * Transform2D(prop_rot, Vector2(prop_flip, 1.0), 0.0, prop_pos)
	if shadow:
		_part("ombre", Transform2D(0.0, Vector2(k, k) * (1.0 - hop * 0.02), 0.0, feet))
	_part("jambe_g", body * Transform2D(deg_to_rad(leg_l), Vector2(-hip.x, hip.y)))
	_part("jambe_d", body * Transform2D(deg_to_rad(-leg_r), hip))
	_part("torse_" + id, body)
	if prop != "" and (prop_at == "belly" or prop_at == "both"):
		_part(prop, prop_xf)
	_part("bras_brassard" if id == "deleguee" else "bras_haut", body * up_l)
	_part("avant_bras_nu", body * fore_l)
	_part("bras_haut", body * up_r)
	_part("avant_bras_nu", body * fore_r)
	_part(id + "_tete", body * Transform2D(tilt, InternRoster.NECK))
	if prop != "" and (prop_at == "r" or prop_at == "top"):
		_part(prop, prop_xf)
	_effects(pose, u, d, body, prop_xf, hand_r, k)


## Le petit geste d'un stagiaire qui attend dans le bureau (sur la nacelle, ou en tenant l'escabeau) : la mélomane bat la
## mesure, la tête penche d'un côté à chaque temps (radians, `InternArt.groove`). 0 pour les autres, et dès qu'on travaille.
static func quirk_tilt(me: Dictionary, pose: String, u: float) -> float:
	if String(me.get("quirk", "")) != "musique" or (pose != "ride" and pose != "hold"):
		return 0.0
	return InternArt.groove(u).x


## Les petits effets d'une pose : poussière du marteau, du plumeau et du balai, gouttes de l'arrosoir, éclats du chiffon.
func _effects(pose: String, u: float, d: float, body: Transform2D, prop_xf: Transform2D, hand: Vector2, k: float) -> void:
	match pose:
		"hammer":
			var cy := fposmod(u / 0.48, 1.0)
			if cy >= 0.74:
				var q := (cy - 0.74) / 0.26
				var hit: Vector2 = prop_xf * Vector2(6.0, -17.5)
				_part("pouf", Transform2D(0.0, Vector2(k, k) * (0.45 + 0.5 * q), 0.0, hit + Vector2(3.0, -4.0 * q)), 0.9 * (1.0 - q))
		"dust":
			for i in 2:
				var q := fposmod(u * 1.1 + float(i) * 0.5, 1.0)
				var tip: Vector2 = prop_xf * Vector2(0.0, -20.0)
				_part("pouf", Transform2D(0.0, Vector2(k, k) * (0.3 + 0.35 * q), 0.0, tip + Vector2(-6.0 * q * signf(body.x.x), 7.0 * q)),
						0.7 * sin(PI * q))
		"water":
			var pour := smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(d - 0.5, d, u))
			if pour > 0.85:
				var spout: Vector2 = prop_xf * OfficeCrewData.SPOUT
				for i in 3:
					var q := fposmod(u * 1.7 + float(i) / 3.0, 1.0)
					_part("goutte", Transform2D(0.0, Vector2(k, k), 0.0, spout + Vector2(2.0 * signf(body.x.x) * q, 3.0 + 24.0 * q * q)),
							1.0 - q * q)
		"polish":
			var at: Vector2 = body * hand
			for i in 2:
				var q := fposmod(u * 0.9 + float(i) * 0.5, 1.0)
				var off := Vector2(9.0 + 7.0 * float(i), -9.0 + 13.0 * float(i)) * k * Vector2(signf(body.x.x), 1.0)
				_part("eclat", Transform2D(q * 0.8, Vector2(k, k) * (0.5 + 0.7 * sin(PI * q)), 0.0, at + off), sin(PI * q))
		"sweep":
			for i in 2:
				var q := fposmod(u * 1.5 + float(i) * 0.5, 1.0)
				var low: Vector2 = prop_xf * Vector2(0.0, 33.0)
				_part("pouf", Transform2D(0.0, Vector2(k, k) * (0.3 + 0.4 * q), 0.0, low + Vector2(-9.0 * q, -3.0 - 5.0 * q)), 0.65 * (1.0 - q))
