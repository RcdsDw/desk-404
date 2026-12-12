extends Node
## Sauvegarde JSON dans user:// (autoload « SaveManager »).
## Le format est versionné : à chaque évolution, ajouter une étape dans _migrate().

## Chemin de la sauvegarde. Les outils de test le redirigent vers un autre fichier pour ne jamais toucher à la vraie partie.
var save_path: String = "user://save.json"
const SAVE_VERSION := 2
const AUTOSAVE_INTERVAL := 30.0

## Version 2 (boosts revus, 8 déc. 2026) : boosts retirés (ou renommés) et niveaux au-delà du nouveau maximum, remboursés
## dans leur monnaie au prix réellement payé, c'est-à-dire aux coûts d'avant. id -> [cost_base, cost_r, premier niveau
## remboursé (0 : tous)]. Coût du niveau n : cost_base × cost_r^n (arrondi au-dessus pour les règles, payées en Sceaux).
const REFUND_V2_EQUIPMENT := {
	"roulements": [150.0, 3.5, 0], "chaise": [60.0, 2.2, 0], "fiches": [150.0, 3.0, 0], "assurance": [300.0, 3.0, 0],
	"moteur_vitesse": [25.0, 3.0, 4], "oreille": [1500.0, 6.0, 2],
}
const REFUND_V2_SKILLS := {
	"tubes_pneu": [20.0, 2.2, 0], "bras_meca": [25.0, 1.5, 0], "double_tampon": [60.0, 2.0, 0],
	"interets_composes": [40.0, 1.5, 0], "colle_astrale": [6.0, 1.8, 0], "rythme_tampon": [40.0, 2.2, 0],
	"heures_sup": [8.0, 1.3, 5], "cle_perdue": [4000.0, 3.0, 1],
}
const REFUND_V2_RULES := {"ames_patientes": [1.0, 1.6, 0]}

## Ce que la dernière migration a rendu (pour la note de service) : {"ee": float, "pn": float, "se": int}, vide sinon.
var last_refund: Dictionary = {}
const DISPLAY_PATH := "user://display.cfg"
## Où `_save_display_cfg` écrit : DISPLAY_PATH ; les tests le détournent (comme `Access.path`).
var display_path: String = DISPLAY_PATH

## Secondes écoulées depuis la dernière sauvegarde, au dernier chargement. Ne sert qu'à la note de service du retour
## (`idle_return`) : il n'y a aucun gain hors ligne.
var away_seconds: float = 0.0

var slot: int = 0                 # emplacement en cours (0 : aucun, ex. dans les outils de test)
var autosave_enabled: bool = false  # vrai uniquement pendant une partie (pas sur l'écran titre)
var quality: int = 2        # qualité du dessin : 2 haute, 1 moyenne, 0 basse (voir Sketch.detail)
var quality_user: bool = false   # vrai si le joueur a choisi la qualité (sinon : automatique selon le rendu)
var _timer: float = 0.0
var _bake_cfg: Variant = null   # « bake=false » dans display.cfg : interrupteur de secours de la cuisson des couches


func _ready() -> void:
	SaveSlots.migrate_legacy()
	_apply_saved_display()
	_tune_for_renderer()


## Démarre une partie dans un emplacement : nouvelle partie (vierge) ou chargement.
func start_slot(n: int, new_game: bool) -> void:
	slot = n
	save_path = SaveSlots.path(n)
	Game.from_dict({})
	away_seconds = 0.0
	last_refund = {}
	if new_game:
		SaveSlots.delete(n)
	else:
		load_game()
	SaveSlots.set_last_slot(n)
	autosave_enabled = true
	Narrator.reset()


## Quitte la partie en cours en la sauvegardant.
func leave_game() -> void:
	if autosave_enabled:
		save_game()
	autosave_enabled = false


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func cycle_quality() -> void:
	quality = (quality + 2) % 3   # 2 -> 1 -> 0 -> 2
	quality_user = true
	Sketch.apply_quality(quality)
	_save_display_cfg()


func _save_display_cfg() -> void:
	var cfg := ConfigFile.new()
	# on garde les autres sections du fichier (« access » : contraste élevé, mouvements réduits ; Access.save_settings)
	cfg.load(display_path)
	cfg.set_value("display", "fullscreen", is_fullscreen())
	if quality_user:
		cfg.set_value("display", "quality", quality)
	if _bake_cfg != null:
		cfg.set_value("display", "bake", _bake_cfg)
	cfg.save(display_path)


func toggle_fullscreen() -> void:
	var on := not is_fullscreen()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_save_display_cfg()


## Détecte le rendu logiciel (llvmpipe...) et règle qualité, cuisson des couches et mode d'échelle en conséquence.
## Qualité : choix du joueur (display.cfg) s'il existe, sinon moyenne (1) en rendu logiciel, haute (2) sur une vraie carte.
func _tune_for_renderer() -> void:
	Sketch.detect_renderer()
	var soft := Sketch.software_render
	if not quality_user:
		quality = 1 if soft else 2
	Sketch.apply_quality(quality)
	if soft and DisplayServer.get_name() != "headless":
		# rendu interne toujours en 1280x720, même en plein écran (beaucoup moins de pixels à remplir)
		get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	print("[Desk404] Rendu : %s | pilote %s | logiciel=%s | qualité=%d | cuisson=%s" % [
		RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(),
		soft, quality, Sketch.bake_static])


func _apply_saved_display() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DISPLAY_PATH) == OK:
		quality_user = cfg.has_section_key("display", "quality")
		quality = clampi(int(cfg.get_value("display", "quality", 2)), 0, 2)
		if cfg.has_section_key("display", "bake"):
			_bake_cfg = bool(cfg.get_value("display", "bake"))
			Sketch.bake_override = 1 if _bake_cfg else 0
		if bool(cfg.get_value("display", "fullscreen", false)):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _process(delta: float) -> void:
	if not autosave_enabled:
		return
	_timer += delta
	if _timer >= AUTOSAVE_INTERVAL:
		save_game()


func _notification(what: int) -> void:
	if autosave_enabled and (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		save_game()


func save_game() -> void:
	_timer = 0.0
	var data := Game.to_dict()
	data["version"] = SAVE_VERSION
	data["saved_at"] = Time.get_unix_time_from_system()
	# On écrit dans un fichier temporaire puis on renomme : pas de sauvegarde corrompue si crash.
	var tmp_path := save_path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	DirAccess.rename_absolute(tmp_path, save_path)


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary:
		push_warning("Sauvegarde illisible, ignorée.")
		# l'autosauvegarde écraserait le fichier : on en garde une copie pour ne pas perdre définitivement la partie
		DirAccess.copy_absolute(save_path, save_path + ".corrupt")
		return
	var data := _migrate(parsed)
	Game.from_dict(data)
	var saved_at := float(data.get("saved_at", 0.0))
	var elapsed := Time.get_unix_time_from_system() - saved_at
	if saved_at > 0.0 and elapsed > 10.0:   # sans date (sauvegarde ancienne) : pas d'absence de plusieurs décennies
		away_seconds = elapsed


func _migrate(data: Dictionary) -> Dictionary:
	last_refund = {}
	var version := int(data.get("version", 0))
	if version < 2:
		data = migrate_v2(data)
	data["version"] = SAVE_VERSION
	return data


## Version 1 → 2 : rembourse les boosts retirés et les niveaux en trop (voir REFUND_V2_*), puis les retire de la partie.
## Les Éclats et la Poussière rendus s'ajoutent au stock (pas aux cumuls de la vie : ce n'est pas un gain).
func migrate_v2(data: Dictionary) -> Dictionary:
	var ee_back := 0.0
	var pn_back := 0.0
	var se_back := 0
	var equipment: Dictionary = data.get("equipment", {})
	for id: String in REFUND_V2_EQUIPMENT:
		var lvl := int(equipment.get(id, 0))
		var t: Array = REFUND_V2_EQUIPMENT[id]
		for k in range(int(t[2]), lvl):
			ee_back += float(t[0]) * pow(float(t[1]), k)
		if lvl > int(t[2]):
			if int(t[2]) == 0:
				equipment.erase(id)
			else:
				equipment[id] = int(t[2])
	var skills: Dictionary = data.get("skills", {})
	for id: String in REFUND_V2_SKILLS:
		var lvl := int(skills.get(id, 0))
		var t: Array = REFUND_V2_SKILLS[id]
		for k in range(int(t[2]), lvl):
			pn_back += float(t[0]) * pow(float(t[1]), k)
		if lvl > int(t[2]):
			if int(t[2]) == 0:
				skills.erase(id)
			else:
				skills[id] = int(t[2])
	var rules: Dictionary = data.get("rules", {})
	for id: String in REFUND_V2_RULES:
		var lvl := int(rules.get(id, 0))
		var t: Array = REFUND_V2_RULES[id]
		for k in range(int(t[2]), lvl):
			se_back += ceili(float(t[0]) * pow(float(t[1]), k))
		if lvl > int(t[2]):
			rules.erase(id)
	if data.has("equipment"):
		data["equipment"] = equipment
	if data.has("skills"):
		data["skills"] = skills
	if data.has("rules"):
		data["rules"] = rules
	if ee_back > 0.0:
		data["ee"] = BigNum.from_save(data.get("ee")).add(BigNum.from_float(ee_back)).to_save()
	if pn_back > 0.0:
		var pn := BigNum.from_save(data.get("pn")) if data.has("pn") else BigNum.from_float(8.0)
		data["pn"] = pn.add(BigNum.from_float(pn_back)).to_save()
	if se_back > 0:
		data["se"] = int(data.get("se", 0)) + se_back
	if ee_back > 0.0 or pn_back > 0.0 or se_back > 0:
		last_refund = {"ee": ee_back, "pn": pn_back, "se": se_back}
	return data


func delete_save() -> void:
	DirAccess.remove_absolute(save_path)
