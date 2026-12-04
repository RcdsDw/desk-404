extends Node
## Sauvegarde JSON dans user:// (autoload « SaveManager »).
## Le format est versionné : à chaque évolution, ajouter une étape dans _migrate().

## Chemin de la sauvegarde. Les outils de test le redirigent vers un autre fichier pour ne jamais toucher à la vraie partie.
var save_path: String = "user://save.json"
const SAVE_VERSION := 1
const AUTOSAVE_INTERVAL := 30.0
const DISPLAY_PATH := "user://display.cfg"

## Gain hors-ligne calculé au dernier chargement (lu par l'UI pour l'afficher).
var offline_gain: BigNum = BigNum.zero()
var offline_seconds: float = 0.0

var _timer: float = 0.0


func _ready() -> void:
	load_game()
	_apply_saved_display()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func toggle_fullscreen() -> void:
	var on := not is_fullscreen()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	var cfg := ConfigFile.new()
	cfg.set_value("display", "fullscreen", on)
	cfg.save(DISPLAY_PATH)


func _apply_saved_display() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(DISPLAY_PATH) == OK and bool(cfg.get_value("display", "fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= AUTOSAVE_INTERVAL:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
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
		return
	var data := _migrate(parsed)
	Game.from_dict(data)
	var elapsed := Time.get_unix_time_from_system() - float(data.get("saved_at", 0.0))
	if elapsed > 10.0:
		offline_seconds = elapsed
		offline_gain = Game.apply_offline(elapsed)


func _migrate(data: Dictionary) -> Dictionary:
	# var version := int(data.get("version", 0))
	# if version < 2: ... (futures migrations)
	return data


func delete_save() -> void:
	DirAccess.remove_absolute(save_path)
