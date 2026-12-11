class_name StoryBench
extends Control
## Le fantôme d'un dossier qui patiente sur le côté (11 déc. 2026, point 8 b). Quand le guichet tourne seul (la main du
## stagiaire tient la poire, le cornet écoute, le bras attrape) et que personne n'écoute son récit pendant
## Counter.STORY_ASIDE s, il dit qu'il patiente, se pousse devant les classeurs avec son « ? », plus petit, et laisse
## passer les autres : le guichet ne reste plus arrêté en ton absence. Son récit s'écoute toujours à la main, la première
## fois (règle du §3) : un clic sur lui, ou une âme que tu sers toi-même, et il repasse au guichet juste après l'âme en
## cours, en revenant de là où il patientait. Un seul à la fois : tant qu'il attend, aucun autre dossier n'arrive.
## Posé par Counter, derrière le plateau du guichet (show_behind_parent). Rien n'est sauvegardé : à la reprise d'une
## partie, le dossier revient par la garantie habituelle (son compteur a continué de monter).

signal called_back                      # il a été appelé : il passera juste après l'âme en cours

const FEET := Vector2(800.0, 386.0)     # ses pieds : derrière le plateau, devant le classeur de droite
const SCALE := 0.5                      # en retrait, deux fois plus petit qu'au guichet
const CALLED_SHIFT := -24.0             # appelé, il se rapproche un peu du guichet
const SEAT_T := 1.1                     # trajet vers le côté
const BARNABE := 102                    # le chien du dossier 102 ne parle pas : ses répliques sont des didascalies
const LINES := [
	"Ça tourne tout seul, ici. Je patiente à côté. Fais-moi signe.",
	"Je laisse passer les autres. Mon histoire attendra, elle a l'habitude.",
	"Je me mets près des classeurs. Appelle-moi quand tu as un moment.",
	"Je reste dans le coin. Mon histoire ne part pas sans toi.",
	"Je patiente sur le côté. Je relis mon histoire en attendant.",
]
const LINES_BARNABE := [
	"(Il va s'asseoir près des classeurs, très droit. Il attend qu'on l'appelle.)",
	"Ouaf. (Il se couche à côté, la truffe tournée vers toi.)",
]

var dossier: int = -1                   # dossier du fantôme qui patiente (-1 : personne)
var called: bool = false                # il passera au guichet juste après l'âme en cours
var ghost: SpiritView = null
var _emotion: int = 0
var _handing: bool = false              # take() vient de le rendre au guichet : hand_over() le fait revenir
var _tw: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true


func _ready() -> void:
	# réincarnation, cycle cosmique : l'immeuble repart de zéro, il s'en va (son dossier reviendra par la garantie)
	Game.job_cancelled.connect(clear)


## Le guichet tourne-t-il seul ? (la main du stagiaire sur la poire, le cornet, le bras)
static func automation_ready() -> bool:
	return Game.stat("belt_auto") > 0.0 and Game.ear_delay() >= 0.0 and Game.arm_accuracy() > 0.0


## Ce qu'il dit en se poussant sur le côté.
static func aside_line(dossier_id: int, sd: int) -> String:
	var pool: Array = LINES_BARNABE if dossier_id == BARNABE else LINES
	return String(pool[posmod(sd, pool.size())])


## Il quitte le guichet : une copie de `from` (même personnage, même fiche) glisse vers le côté en rapetissant.
func seat(from: SpiritView, dossier_id: int, emotion: int) -> void:
	dossier = dossier_id
	called = false
	_handing = false
	_emotion = emotion
	if ghost == null:
		ghost = SpiritView.new()
		ghost.pressed.connect(_on_pressed)
		add_child(ghost)
	ghost.visible = true
	ghost.process_mode = Node.PROCESS_MODE_INHERIT
	ghost.setup_soul(emotion, dossier_id, from.soul_seed, from.character_id)
	ghost.show_gauge = false
	ghost.patience = 0.0
	ghost.story_mark = true
	ghost.modulate.a = 1.0
	ghost.pivot_offset = SpiritView.FEET
	ghost.position = from.position
	ghost.scale = from.scale
	var s := SCALE * float(DecorData.SOUL_SCALE.get(ghost.character_id, 1.0))
	_move(FEET - SpiritView.FEET, Vector2(s, s), SEAT_T)


## Il revient : son âme, à poser au guichet (même forme qu'une âme de la salle d'attente). {} si personne n'attend.
func take() -> Dictionary:
	if dossier < 0 or ghost == null:
		return {}
	_handing = true
	return {"emotion": _emotion, "dossier": dossier, "perso": ghost.character_id, "seed": ghost.soul_seed}


## Juste après take(), quand le guichet prépare l'entrée de l'âme : elle part d'ici (même place, même taille) et
## rejoint `rest` à sa taille du guichet pendant le trajet `tw` de l'entrée. Ajouté en dernier au tween : c'est ce
## trajet qui la place, quel que soit le style d'entrée du guichet. Sans take() juste avant : rien.
func hand_over(spirit: SpiritView, tw: Tween, dur: float, rest: Vector2) -> void:
	if not _handing:
		return
	_handing = false
	if ghost != null and ghost.visible:
		var s := float(DecorData.SOUL_SCALE.get(spirit.character_id, 1.0))
		spirit.position = ghost.position
		spirit.scale = ghost.scale
		tw.parallel().tween_method(_return_step.bind(spirit, ghost.position, ghost.scale, rest, Vector2(s, s)), 0.0, 1.0, dur)
	clear()


## Le trajet du retour, de `u` = 0 (sur le côté) à 1 (au guichet, à sa taille) : vite au départ, en douceur à l'arrivée,
## comme l'entrée d'une âme.
func _return_step(u: float, spirit: SpiritView, p0: Vector2, s0: Vector2, p1: Vector2, s1: Vector2) -> void:
	var k := sin(u * PI * 0.5)
	spirit.position = p0.lerp(p1, k)
	spirit.scale = s0.lerp(s1, k)


## Plus personne sur le côté.
func clear() -> void:
	if _tw:
		_tw.kill()
	dossier = -1
	called = false
	_handing = false
	if ghost != null:
		ghost.visible = false
		ghost.story_mark = false
		ghost.process_mode = Node.PROCESS_MODE_DISABLED   # caché : il ne s'anime pas pour rien (60 images/s)


## Une âme servie à la main : tu es là, il repasse juste après.
func nudge() -> void:
	if dossier >= 0 and not called:
		_call()


func _on_pressed() -> void:
	if dossier < 0:
		return
	Audio.sfx("click")
	if not called:
		_call()


func _call() -> void:
	called = true
	if not Access.reduced_motion:
		ghost._hop_t = 0.0   # un petit bond : il a compris
	_move(FEET - SpiritView.FEET + Vector2(CALLED_SHIFT, 0.0), ghost.scale, 0.35)
	called_back.emit()


func _move(pos: Vector2, sc: Vector2, t: float) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(ghost, "position", pos, Access.dur(t)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.parallel().tween_property(ghost, "scale", sc, Access.dur(t)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
