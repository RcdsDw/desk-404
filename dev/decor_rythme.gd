extends Node
## Mesure (pas un test) : à quelle minute de jeu le joueur virtuel optimal (`dev/econ_bot`) atteint chaque jalon dont
## dépendent les pièces du décor (âmes servies, premiers achats d'étage, dossiers restaurés, coffre), et à quelle minute
## chaque pièce de DecorPiecesData est gagnée (« piece_<nom> » : sa condition remplie et son meuble déjà gagné ; ce que
## les stagiaires mettent ensuite à la poser ne compte pas). Variables `ECON_*` d'econ_bot (ECON_SEED, ECON_HOURS…).
## Sortie : une ligne « RYTHME » par jalon, en minutes simulées (un joueur réel : × 1,4 à 1,6).

var _bot: Node
var _marks := {}


func _note(key: String) -> void:
	if not _marks.has(key):
		_marks[key] = float(_bot.get("_t")) / 60.0


## Les pièces du décor gagnées à cet instant (dans l'ordre de la table : un meuble avant ce qui se pose dessus).
func _pieces() -> void:
	for id: String in DecorPiecesData.PIECES:
		var after := String((DecorPiecesData.PIECES[id] as Dictionary).get("after", ""))
		if DecorPieces.earned(id) and (after == "" or _marks.has("piece_" + after)):
			_note("piece_" + id)


func _ready() -> void:
	_bot = (load("res://dev/econ_bot.gd") as Script).new()
	Game.soul_served.connect(func(_r: BigNum, _i: Dictionary) -> void:
		for n: int in [1, 2, 3, 5, 8, 10, 15, 20, 25, 30, 40, 50, 60, 75, 90, 100, 125, 150, 175, 200, 250, 300, 350, 400, 500, 600, 700, 800, 1000, 1200, 1500, 2000]:
			if Game.souls_served >= n:
				_note("ames_%d" % n)
		_pieces())
	Game.event_fired.connect(func(key: String) -> void:
		if key.begins_with("floor_") or key.begins_with("ending") or key.begins_with("prestige") or key.begins_with("cosmic"):
			_note(key)
		_pieces())
	Game.dossier_restored.connect(func(_id: int) -> void:
		_note("dossiers_%d" % Game.dossiers_done.size())
		_pieces())
	Game.repair_finished.connect(func(_j: Dictionary, _s: Dictionary) -> void:
		_note("reparations_%d" % Game.jobs_done)
		_pieces())
	add_child(_bot)
	var keys: Array = _marks.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return float(_marks[a]) < float(_marks[b]))
	for k: String in keys:
		print("RYTHME %s %.1f" % [k, float(_marks[k])])
