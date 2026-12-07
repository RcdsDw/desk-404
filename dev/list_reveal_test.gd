extends Node
## Verrouille « la liste ne sursaute plus » : un étage ou une amélioration qui apparaît (ou disparaît) AU-DESSUS de la
## partie affichée ne doit pas déplacer ce que le joueur regarde (tolérance 6 px), et la ligne doit finir à sa taille pleine.

var _main: Node
var _ok := true


func _check(name: String, cond: bool, detail: String = "") -> void:
	print(("OK   " if cond else "ÉCHEC ") + name + ((" : " + detail) if detail != "" else ""))
	if not cond:
		_ok = false


## Lance `change`, échantillonne la position écran de `anchor` pendant 0,6 s, renvoie l'écart maximal.
func _drift(anchor: Control, change: Callable) -> float:
	var y0 := anchor.global_position.y
	change.call()
	var worst := 0.0
	for _i in 40:
		await get_tree().process_frame
		worst = maxf(worst, absf(anchor.global_position.y - y0))
	await get_tree().create_timer(0.5).timeout
	worst = maxf(worst, absf(anchor.global_position.y - y0))
	return worst


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.4).timeout

	# --- immeuble : un nouvel étage apparaît en haut alors qu'on a défilé vers le bas
	for i in 5:
		Game.levels[i] = 1
	Game.invalidate()
	await get_tree().create_timer(0.8).timeout
	var fs: ScrollContainer = _main._floor_scroll
	fs.scroll_vertical = 150
	await get_tree().process_frame
	await get_tree().process_frame
	var anchor: Control = _main._rows[1]
	var top_before := fs.scroll_vertical
	var d := await _drift(anchor, func() -> void:
		Game.levels[5] = 1
		Game.invalidate())
	_check("immeuble : nouvel étage au-dessus, la liste ne bouge pas", d <= 6.0, "écart max %.1f px" % d)
	var nr: Control = _main._rows[6]
	_check("immeuble : le nouvel étage finit à pleine taille", nr.visible and is_equal_approx(nr.custom_minimum_size.y, FloorRow.ROW_SIZE.y) and nr.modulate.a > 0.99, "h=%.0f" % nr.custom_minimum_size.y)
	_check("immeuble : défilement conservé en sens visuel", fs.scroll_vertical >= top_before, "%d -> %d" % [top_before, fs.scroll_vertical])

	# --- améliorations : une ligne apparaît et l'introduction disparaît au-dessus de la partie affichée
	Game.ee_lifetime = BigNum.from_float(2.0e4)
	_main._select_tab("Améliorations")
	await get_tree().create_timer(0.8).timeout
	var us: ScrollContainer = _main._upgrade_scroll
	var last: Control = null
	for r in _main._upgrade_rows:
		if r.visible:
			last = r
	_check("améliorations : au moins une ligne visible", last != null)
	Game.ee_lifetime = BigNum.from_float(1.0e9)
	await get_tree().create_timer(0.8).timeout
	us.scroll_vertical = maxi(us.scroll_vertical, 200)
	await get_tree().process_frame
	await get_tree().process_frame
	var anchor2: Control = null
	for r in _main._upgrade_rows:
		if r.visible and r.global_position.y > us.global_position.y + 100.0:
			anchor2 = r
			break
	if anchor2 != null:
		var d2 := await _drift(anchor2, func() -> void:
			Game.equipment["moteur_vitesse"] = 1   # premier achat : l'introduction se replie
			Game.ee_lifetime = BigNum.from_float(1.0e15))
		_check("améliorations : intro qui se replie + lignes qui arrivent, la liste ne bouge pas", d2 <= 6.0, "écart max %.1f px" % d2)
	else:
		_check("améliorations : ancre trouvée", false)
	var intro: Control = _main._upgrade_intro
	_check("améliorations : l'introduction est bien repliée", not intro.visible and is_equal_approx(intro.custom_minimum_size.y, intro.get_meta("lr_full_h")))

	print("RÉSUMÉ: ", "OK" if _ok else "ÉCHEC")
	get_tree().quit(0 if _ok else 1)
