extends Node
## Scénario de capture (outil de dev, non utilisé par le jeu) : force des états et ouvre chaque écran.

var _main: Node
var _frame: int = 0


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	SaveManager.set_process(false)
	Game.ee_lifetime = BigNum.from_float(1.0)  # évite la carte d'introduction
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	Game.ee = BigNum.from_float(4.0e8)
	Game.ee_run = BigNum.from_float(3.0e9)
	Game.pn = BigNum.from_float(60.0)
	for i in 8:
		Game.levels[i] = [6, 5, 4, 3, 3, 2, 2, 1][i]
	Game.skills = {}
	Game.dossiers_done = [100, 101, 102] as Array[int]
	Game.invalidate()


func _process(_d: float) -> void:
	_frame += 1
	match _frame:
		20:
			Game.start_job(100, 4, 1, 100)
			_main._open("Atelier")
		70:
			for k in 4:
				Game.job_piece_placed()
		120:
			_main._open("Compétences")
		150:
			_main._open("Dossiers")
		180:
			_main._open("Direction")
		210:
			_main._open("Réglages")
		240:
			for o: Overlay in _main._overlays.values():
				o.visible = false
