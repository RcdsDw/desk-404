extends Node
## Le Narrateur (autoload « Narrator ») : transforme les jalons du jeu (Game.event_fired) en notes de service,
## et en glisse d'ambiance de temps en temps. L'UI affiche la note via le signal memo_posted.

signal memo_posted(memo: Dictionary)

const RANDOM_MIN := 300.0
const RANDOM_MAX := 540.0
const START_DELAY := 18.0
const MIN_GAP := 20.0          # secondes minimum entre deux notes (évite l'empilement)

var _random_timer: float = 360.0
var _gap: float = 0.0
var _queue: Array[Dictionary] = []


func _ready() -> void:
	Game.event_fired.connect(_on_event)
	_random_timer = randf_range(RANDOM_MIN * 0.5, RANDOM_MAX * 0.5)   # les notes démarrent avec reset(), à l'entrée en partie


## Nouvelle partie ou chargement : on repart d'une file vide.
func reset() -> void:
	_queue.clear()
	_gap = 0.0
	_random_timer = randf_range(RANDOM_MIN * 0.5, RANDOM_MAX * 0.5)
	if SaveManager.away_seconds > 3600.0:
		Game.fire("idle_return", true)
	if not SaveManager.last_refund.is_empty():   # sauvegarde d'avant la révision des boosts : ce qui a été remboursé
		SaveManager.last_refund = {}
		get_tree().create_timer(8.0).timeout.connect(func() -> void: Game.fire("boosts_refund"))
	if not "start" in Game.events_fired:
		get_tree().create_timer(START_DELAY).timeout.connect(func() -> void: Game.fire("start"))


func _process(delta: float) -> void:
	_gap = maxf(_gap - delta, 0.0)
	if SaveManager.autosave_enabled:   # pas de notes d'ambiance sur l'écran titre
		_random_timer -= delta
	if _random_timer <= 0.0:
		_random_timer = randf_range(RANDOM_MIN, RANDOM_MAX)
		_on_event("random")
	if _gap <= 0.0 and not _queue.is_empty():
		_post(_queue.pop_front())


func _on_event(key: String) -> void:
	var memo := _pick(key)
	if memo.is_empty():
		return
	if _gap > 0.0:
		_queue.append(memo)
		return
	_post(memo)


## Une note hors catalogue (commande du Directeur) : même file et même écart que les autres ; sans id, elle n'entre pas
## au Registre.
func post_note(from_text: String, text: String) -> void:
	var memo := {"id": "", "trigger": "", "from": from_text, "text": text}
	if _gap > 0.0:
		_queue.append(memo)
		return
	_post(memo)


func _post(memo: Dictionary) -> void:
	_gap = MIN_GAP
	var id := String(memo["id"])
	if id != "" and not id in Game.memos_seen:
		Game.memos_seen.append(id)
	memo_posted.emit(memo)


## Une note non vue pour ce déclencheur (au hasard parmi les non vues) ; pour « random », on recycle quand tout a été vu.
func _pick(key: String) -> Dictionary:
	var pool := MemosData.for_trigger(key)
	if pool.is_empty():
		return {}
	var unseen := pool.filter(func(m: Dictionary) -> bool: return not String(m["id"]) in Game.memos_seen)
	if not unseen.is_empty():
		return unseen.pick_random()
	if key == "random":
		return pool.pick_random()
	return {}
