extends Node
## Compétences d'étage et fiches de l'arbre (headless) : une compétence liée à un étage (champ « floor ») reste
## verrouillée et ne s'achète pas tant que l'étage n'est pas acheté, et l'arbre écrit ce qui manque (« Requiert : … ») ;
## chaque stat des compétences a son libellé ; toutes les stats des boosts existent (une stat inconnue serait ignorée).
## Lancer : godot --headless --path . res://dev/verrou_test.tscn

## Compétence -> étage dont elle a besoin (docs/BOOSTS-A-REVOIR.md §9).
const EXPECTED := {
	"salle_attente": 5, "courrier_express": 3, "recyclage_poussiere": 1,
	"ames_soeurs": 6, "gratitude": 3, "cle_perdue": 5,
}

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


## Guichet au niveau 10, aucun autre étage.
func _counter_only() -> void:
	for i in Game.levels.size():
		Game.levels[i] = 10 if i == Game.F_COUNTER else 0


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({"levels": [10, 0, 0, 0, 0, 0, 0, 0], "dossiers_done": [100, 101, 102, 103, 104]})
	await get_tree().process_frame
	SaveManager.set_process(false)
	var view := SkillTreeView.new()
	var body := Ui.body

	# 1) les verrous d'étage
	var floored := {}
	for n: Dictionary in SkillsData.NODES:
		if n.has("floor"):
			floored[String(n["id"])] = int(n["floor"])
	_check("les compétences d'étage sont celles prévues", floored == EXPECTED, "%s" % [floored])
	for id: String in floored:
		var n: Dictionary = SkillsData.by_id(id)
		var f: int = floored[id]
		var fname := String(FloorsData.FLOORS[f]["name"])
		Game.skills = {}
		for rid in n["requires"]:
			Game.skills[String(rid)] = 1   # prérequis remplis : seul l'étage manque
		_counter_only()
		Game.pn = BigNum.from_float(1.0e9)
		Game.invalidate()
		var locked := Game.skill_floor_missing(id) == f and not Game.skill_available(id) and not Game.can_buy_skill(id)
		var bought := Game.buy_skill(id)
		_check("%s : verrouillée sans %s" % [id, fname], locked and not bought and Game.skill_level(id) == 0
				and is_equal_approx(Game.pn.to_float(), 1.0e9))
		var req := view._requires_text(n)
		_check("%s : la fiche dit ce qui manque" % id, fname in req, req)
		var line := "Verrouillé. Requiert : " + req
		var line_w := body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_check("%s : la ligne tient dans la fiche" % id, line_w <= SkillTreeView.PANEL.size.x - 32.0, "%.0f px" % line_w)
		# la case : « Requiert : <étage> » à droite, sans chevaucher « Niv. 0/n » (même réglage que _draw_node)
		var cell := "Requiert : %s" % String(FloorsData.FLOORS[f]["short"])
		var fs := Sketch.fit_size(body, cell, 15, SkillTreeView.CELL_W - 90.0, 12)
		var cell_w := body.get_string_size(cell, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var niv_w := body.get_string_size("Niv. 0/%d" % int(n["max_level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_check("%s : « %s » tient dans la case" % [id, cell], cell_w + niv_w + 8.0 <= SkillTreeView.CELL_W - 20.0,
				"%.0f + %.0f px à %d px" % [cell_w, niv_w, fs])
		Game.levels[f] = 1
		Game.invalidate()
		_check("%s : l'étage acheté, elle s'achète" % id, Game.skill_floor_missing(id) == -1 and Game.buy_skill(id)
				and Game.skill_level(id) == 1)
		_check("%s : la fiche ne parle plus de l'étage" % id, not fname in view._requires_text(n))
	_counter_only()
	Game.skills = {}
	Game.invalidate()
	var free_ok := true
	for n: Dictionary in SkillsData.NODES:
		if not n.has("floor") and Game.skill_floor_missing(String(n["id"])) != -1:
			free_ok = false
	_check("les autres compétences n'attendent aucun étage", free_ok)
	Game.dossiers_done = [] as Array[int]
	Game.invalidate()
	Game.levels[Game.F_MARKET] = 1
	Game.skills["registre_oublie"] = 1
	Game.invalidate()
	_check("branche cachée fermée : Clé Perdue reste verrouillée, même avec son étage",
			Game.skill_floor_missing("cle_perdue") == -1 and not Game.skill_available("cle_perdue"))
	_counter_only()
	Game.skills = {}
	Game.invalidate()

	# 2) les fiches : chaque stat des compétences a son libellé, aucun nom de code à l'écran
	var raw: Array[String] = []
	for n: Dictionary in SkillsData.NODES:
		for e: Dictionary in n["effects"]:
			if not SkillTreeView.STAT_INFO.has(String(e["stat"])):
				raw.append(String(e["stat"]))
		var eff := view._effects_text(n, int(n["max_level"]))
		if "_" in eff:
			raw.append(eff)
	_check("chaque effet de compétence a son libellé", raw.is_empty(), ", ".join(raw))
	_check("Salle d'Attente 2 : « +2 en salle d'attente »",
			view._effects_text(SkillsData.by_id("salle_attente"), 2) == "+2 en salle d'attente",
			view._effects_text(SkillsData.by_id("salle_attente"), 2))
	_check("Recyclage 3 : « +0,75 de Poussière par intrus retiré »",
			view._effects_text(SkillsData.by_id("recyclage_poussiere"), 3) == "+0,75 de Poussière par intrus retiré",
			view._effects_text(SkillsData.by_id("recyclage_poussiere"), 3))
	_check("Registre : « +0,5 % de production par objet rendu »",
			view._effects_text(SkillsData.by_id("registre_objets"), 1) == "+0,5 % de production par objet rendu",
			view._effects_text(SkillsData.by_id("registre_objets"), 1))
	_check("Gratitude 2 : « +100 % de valeur des capsules »",
			view._effects_text(SkillsData.by_id("gratitude"), 2) == "+100 % de valeur des capsules",
			view._effects_text(SkillsData.by_id("gratitude"), 2))

	# 3) toutes les stats des boosts existent (Game.stat ignore une clé inconnue : le boost ne ferait rien)
	var unknown: Array[String] = []
	for n: Dictionary in SkillsData.NODES:
		for e: Dictionary in n["effects"]:
			if not Game.STAT_DEFAULTS.has(String(e["stat"])):
				unknown.append("%s/%s" % [n["id"], e["stat"]])
	for n: Dictionary in EquipmentData.ITEMS:
		for e: Dictionary in n["effects"]:
			if not Game.STAT_DEFAULTS.has(String(e["stat"])):
				unknown.append("%s/%s" % [n["id"], e["stat"]])
	for n: Dictionary in RulesData.RULES:
		for e: Dictionary in n["effects"]:
			if not Game.STAT_DEFAULTS.has(String(e["stat"])):
				unknown.append("%s/%s" % [n["id"], e["stat"]])
	for d: Dictionary in DossiersData.DOSSIERS:
		if not Game.STAT_DEFAULTS.has(String(d["bonus"]["stat"])):
			unknown.append("dossier %d/%s" % [d["id"], d["bonus"]["stat"]])
	_check("toutes les stats des boosts existent", unknown.is_empty(), ", ".join(unknown))
	view.free()

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
