class_name ItemPrefetch
extends Node
## Les images « posé » des objets (`art/objets/NNN.png`), chargées en arrière-plan dès que le guichet existe, une à la
## fois. Sans cela, un objet que le tapis montre pour la première fois charge son image pendant son premier dessin
## (≈ 1 à 2 ms par image ici, davantage sur un disque lent ; une âme qui arrive en amène jusqu'à neuf nouvelles d'un
## coup). Rien ne change à l'écran : la même image, chargée plus tôt ; ItemView la retrouve en mémoire (un `load` d'une
## image déjà chargée : ≈ 0,04 ms). Elles restent chargées toute la session (≈ 26 Mo, ce que le cache d'ItemView
## atteint de toute façon une fois tous les objets vus).
## En headless (tests) : rien n'est préchargé (le rendu factice ne charge pas en arrière-plan) ; les objets se chargent
## à leur premier dessin, comme avant. Enfant du guichet (Counter).

static var _kept: Dictionary = {}   # chemin -> Texture2D : gardées pour toute la session
static var _next: int = 0           # le prochain objet à demander (ItemsData.ITEMS)
static var _pending: String = ""    # la demande en cours ("" : aucune)


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or (_next >= ItemsData.ITEMS.size() and _pending == ""):
		set_process(false)


func _process(_delta: float) -> void:
	if _pending != "":
		var st := ResourceLoader.load_threaded_get_status(_pending)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_kept[_pending] = ResourceLoader.load_threaded_get(_pending)
		_pending = ""   # (échec : l'objet se chargera à son premier dessin, comme avant)
	while _next < ItemsData.ITEMS.size():
		var path := "%s%03d.png" % [ItemView.ART_DIR, _next]
		_next += 1
		if _kept.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.has_cached(path):
			_kept[path] = load(path)   # déjà là (dessinée) : on la garde, sans rien recharger
			continue
		if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			_pending = path
			return
	set_process(false)
