extends Node
## Captures du chantier « bulles » (12 déc. 2026) : les bulles des achats (un étage, une amélioration, une compétence),
## le haut du registre (le bouton Menu, de jour, de nuit, en contraste élevé, avec l'anneau de focus), la languette du
## registre replié quand un objet attend l'Atelier, et le prototype « Tiroirs » (éteint) pour vérifier qu'il tient.
## OUVRE UNE FENÊTRE : sous écran virtuel uniquement (`~/d404/xrun.sh`).
## Arguments (après `--`) : out=<dossier> quoi=bulles,menu,languette,tiroirs,liste tag=<préfixe des fichiers>.
## Les bulles sont les vraies infobulles du jeu : la souris est posée sur la ligne (événements passés à la fenêtre) et
## Godot ouvre la bulle après son délai. `quip=0|1` : le réglage `Ui.tip_quip` (sans effet sur une version qui ne l'a pas).
## `amelioration=<id>` (défaut mug) et `competence=<id>` (défaut registre_objets) : les bulles prises ; `survol_y=<px>`
## (défaut 30, sur le nom) : la hauteur du survol dans la rangée de l'amélioration.
## `liste` : l'onglet Améliorations entier, une prise par fenêtre de défilement (liste_<phase>_<n>_<défilement>.png, à
## recoller) ; `phases=jour,nuit,contraste` (défaut : les trois).

var _main: Control
var _fold: Node
var _out := "/tmp/"
var _tag := ""
var _what := "bulles,menu,languette"


func _arg(key: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out + _tag + name + ".png")
	print("capture: ", _tag + name)


func _state() -> Dictionary:
	return {
		"ee": "4.2|5", "ee_lifetime": "9.0|6", "ee_run": "9.0|6", "pn": "3.0|3",
		"levels": [14, 9, 6, 3, 0, 0, 0, 0], "souls_served": 260, "jobs_done": 9,
		"events_fired": ["start", "floor_0", "floor_1", "floor_2", "floor_3"],
		"equipment": {"moteur_vitesse": 2, "oreille": 1, "plante": 1, "mug": 1, "cafetiere": 1}, "buy_amount": 1,
		"skills": {"heures_sup": 2, "classement_alpha": 1, "mains_douces": 1},
	}


func _ready() -> void:
	_out = _arg("out", "/tmp/")
	if not _out.ends_with("/"):
		_out += "/"
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = _arg("tag", "")
	if _tag != "" and not _tag.ends_with("_"):
		_tag += "_"
	_what = _arg("quoi", _what)
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	Access.path = "user://test_display_bulles.cfg"
	Access.high_contrast = false
	Access.reduced_motion = false
	Access._apply()
	var fold_script: GDScript = load("res://scripts/ui/papier_fold.gd")
	fold_script.set("settings_path", "user://test_settings_bulles.cfg")
	fold_script.call("reload_settings")
	if "tiroirs" in _what.split(","):
		Ui.tiroirs = true
	var quip := _arg("quip", "")
	if quip != "":
		(load("res://scripts/art/ui.gd") as GDScript).set("tip_quip", quip == "1")
	print("Ui.tip_quip = ", (load("res://scripts/art/ui.gd") as GDScript).get("tip_quip"))
	Game.from_dict(_state())
	Background.forced_phase = 0.2
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	for c in _main.get_children():
		if c.get_script() == fold_script:
			_fold = c
	await _wait(2.0)
	_mouse(Vector2(420.0, 300.0))
	await _wait(0.3)
	OfficeCrew._next_in = 1.0e9   # pas de petites actions pendant les captures
	var parts := _what.split(",")
	if "tiroirs" in parts:
		await _tiroirs()
	if "bulles" in parts:
		await _bubbles()
	if "menu" in parts:
		await _menu()
	if "languette" in parts:
		await _languette()
	if "liste" in parts:
		await _liste()
	get_tree().quit()


## La souris posée en `p` (coordonnées du jeu), par un vrai événement passé à la fenêtre.
func _mouse(p: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = p
	mm.global_position = p
	get_viewport().push_input(mm, true)


## Pose la souris sur `p`, attend que Godot ouvre l'infobulle, et dit si elle est là.
func _hover(p: Vector2) -> bool:
	_mouse(p + Vector2(-6.0, 0.0))
	await _wait(0.15)
	_mouse(p)
	for k in 30:
		await _wait(0.1)
		if _tooltip_up():
			await _wait(0.25)
			return true
	return false


func _tooltip_up() -> bool:
	var h := get_viewport().gui_get_hovered_control()
	if h == null:
		return false
	for c: Node in h.get_children(true):
		if c is Window and (c as Window).visible and (c as Window).theme_type_variation == &"TooltipPanel":
			return true
	return false


func _away() -> void:
	_mouse(Vector2(420.0, 300.0))
	await _wait(0.4)


# ---------------------------------------------------------------- les bulles

func _bubbles() -> void:
	print("--- bulles")
	Game.set_process(false)   # rien ne bouge dans la colonne pendant les prises
	# un étage : les Tubes Pneumatiques (deux bonus, le palier, et la plus longue description)
	var row: Control = _main._rows[3]
	var ok := await _hover(row.global_position + Vector2(70.0, 40.0))
	print("  bulle de l'étage : ", ok)
	await _shot("bulle_etage")
	await _away()
	# une amélioration (la Tasse fumante, par défaut)
	var up_id := _arg("amelioration", "mug")
	_main._select_tab("Améliorations", true)
	await _wait(0.4)
	var up: Control = null
	for r: Control in _main._upgrade_rows:
		if String(r.get("id")) == up_id:
			up = r
	(_main._upgrade_scroll as ScrollContainer).ensure_control_visible(up)
	await _wait(0.4)
	ok = await _hover(up.global_position + Vector2(70.0, float(_arg("survol_y", "30"))))
	print("  bulle de l'amélioration : ", ok)
	await _shot("bulle_amelioration")
	await _away()
	_main._select_tab("Immeuble", true)
	await _wait(0.3)
	# une compétence (le Registre des Objets Rendus, par défaut), dans sa branche
	var n: Dictionary = SkillsData.by_id(_arg("competence", "registre_objets"))
	_main._open("Compétences")
	await _wait(0.8)
	var view: Control = (_main._overlays["Compétences"] as Node).find_children("*", "SkillTreeView", true, false)[0]
	view.set("_branch", int(n["branch"]))
	view.queue_redraw()
	await _wait(0.3)
	var cell: Rect2 = view.call("_cell_rect", n)
	ok = await _hover(view.global_position + cell.position + Vector2(50.0, 22.0))
	print("  bulle de la compétence : ", ok)
	await _shot("bulle_competence")
	await _away()
	(_main._overlays["Compétences"] as Node).call("hide_now")
	await _wait(0.4)
	Game.set_process(true)


# ---------------------------------------------------------------- le bouton Menu

func _hc(on: bool) -> void:
	Access.set_high_contrast(on)
	await _wait(0.5)


func _menu() -> void:
	print("--- haut du registre")
	Game.ee = BigNum.make(4.2, 5)   # une amélioration achetable : la pastille sur l'onglet fermé
	await _wait(0.6)
	for m: Array in [["jour", 0.2, false], ["nuit", 0.68, false], ["contraste", 0.2, true]]:
		Background.forced_phase = float(m[1])
		await _hc(bool(m[2]))
		await _wait(0.8)
		await _shot("menu_%s" % m[0])
		var b: Control = _main._menu_button
		b.grab_focus()
		await _wait(0.3)
		await _shot("menu_%s_focus" % m[0])
		b.release_focus()
		await _wait(0.2)
		# sous l'onglet Améliorations ouvert
		_main._select_tab("Améliorations", true)
		await _wait(0.4)
		await _shot("menu_%s_ameliorations" % m[0])
		_main._select_tab("Immeuble", true)
		await _wait(0.3)
	await _hc(false)
	Background.forced_phase = 0.2
	await _wait(0.5)


# ---------------------------------------------------------------- la languette

func _fold_now() -> void:
	_fold.call("game_gesture", false)
	_fold.set("_gesture_t", float(_fold.get("_clock")) - 0.31)
	await _wait(0.9)
	print("  replié : ", _fold.call("is_folded"))


func _languette() -> void:
	print("--- languette")
	if _fold == null:
		return
	if not Game.has_job():
		Game.start_job(15, 3, 0, -1)   # un objet brisé attend l'Atelier : il attend aussi sur le bureau
	await _wait(0.6)
	for m: Array in [["jour", 0.2], ["nuit", 0.68]]:
		Background.forced_phase = float(m[1])
		await _wait(0.8)
		await _fold_now()
		(_fold.get("tab") as Node).call("refresh")
		await _wait(0.4)
		await _shot("languette_reparer_%s" % m[0])
		_fold.call("reveal")
		await _wait(0.8)
	Background.forced_phase = 0.2


# ---------------------------------------------------------------- le prototype « Tiroirs » (éteint)

func _tiroirs() -> void:
	print("--- prototype Tiroirs")
	await _wait(0.5)
	await _shot("tiroirs_haut")
	_main._menu_button.grab_focus()
	await _wait(0.3)
	await _shot("tiroirs_haut_focus")
	_main._menu_button.release_focus()


# ---------------------------------------------------------------- l'onglet Améliorations entier

## La liste des Améliorations de haut en bas : une prise par fenêtre de défilement, le défilement réel dans le nom du
## fichier (le montage recolle les morceaux). Toutes les catégories (l'Atelier compris), une amélioration au maximum
## (l'Étiqueteuse), des achetables et des trop chères (4 000 Éclats en caisse).
func _liste() -> void:
	print("--- liste des améliorations")
	Game.set_process(false)   # la caisse ne bouge pas d'une prise à l'autre
	Game.equipment["etiqueteuse"] = 1
	Game.ee = BigNum.from_float(4000.0)
	_main._select_tab("Améliorations", true)
	await _wait(0.8)
	var sc: ScrollContainer = _main._upgrade_scroll
	var phases := _arg("phases", "jour,nuit,contraste").split(",")
	for m: Array in [["jour", 0.2, false], ["nuit", 0.68, false], ["contraste", 0.2, true]]:
		if not String(m[0]) in phases:
			continue
		Background.forced_phase = float(m[1])
		await _hc(bool(m[2]))
		await _wait(0.8)
		var bar := sc.get_v_scroll_bar()
		var top := 0
		var k := 0
		while true:
			sc.scroll_vertical = top
			await _wait(0.4)
			await _shot("liste_%s_%d_%d" % [m[0], k, sc.scroll_vertical])
			var vmax := int(bar.max_value - bar.page)
			if sc.scroll_vertical >= vmax or k > 8:
				break
			top = mini(top + int(sc.size.y), vmax)
			k += 1
		print("  %s : %d prises, liste de %d px" % [m[0], k + 1, int(bar.max_value)])
		sc.scroll_vertical = 0
	await _hc(false)
	Background.forced_phase = 0.2
	_main._select_tab("Immeuble", true)
	await _wait(0.3)
	Game.set_process(true)
