class_name SaveSlots
extends RefCounted
## Trois emplacements de sauvegarde (user://save_1.json …). Fonctions statiques : lecture rapide des résumés pour l'écran titre.

const COUNT := 3
const LEGACY_PATH := "user://save.json"

## Préfixe des fichiers : les outils de test le changent pour ne jamais toucher aux vraies parties.
static var prefix: String = "save"


static func path(n: int) -> String:
	return "user://%s_%d.json" % [prefix, n]


static func meta_path() -> String:
	return "user://%s_slots.cfg" % prefix


static func exists(n: int) -> bool:
	return FileAccess.file_exists(path(n))


static func delete(n: int) -> void:
	if exists(n):
		DirAccess.remove_absolute(path(n))
	if last_slot() == n:
		set_last_slot(0)


## Résumé affichable d'un emplacement : {exists, saved_at, playtime, souls, ee, ending, dossiers}.
static func summary(n: int) -> Dictionary:
	var out := {"exists": false, "saved_at": 0.0, "playtime": 0.0, "souls": 0, "ee": "0", "ending": "", "dossiers": 0}
	if not exists(n):
		return out
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(n)))
	if not parsed is Dictionary:
		return out
	var d: Dictionary = parsed
	out["exists"] = true
	out["saved_at"] = float(d.get("saved_at", 0.0))
	out["playtime"] = float(d.get("playtime", 0.0))
	out["souls"] = int(d.get("souls_served", 0))
	out["ee"] = BigNum.from_save(d.get("ee_lifetime")).format()
	out["ending"] = String(d.get("ending", ""))
	out["dossiers"] = (d.get("dossiers_done", []) as Array).size()
	return out


static func last_slot() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(meta_path()) != OK:
		return 0
	var n := int(cfg.get_value("slots", "last", 0))
	return n if n >= 1 and n <= COUNT and exists(n) else 0


static func set_last_slot(n: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("slots", "last", n)
	cfg.save(meta_path())


static func first_free() -> int:
	for n in range(1, COUNT + 1):
		if not exists(n):
			return n
	return 0


## Reprend l'ancienne sauvegarde unique (user://save.json) comme emplacement 1, une seule fois.
static func migrate_legacy() -> void:
	if prefix == "save" and FileAccess.file_exists(LEGACY_PATH) and not exists(1):
		DirAccess.rename_absolute(LEGACY_PATH, path(1))
		set_last_slot(1)


static func format_playtime(secs: float) -> String:
	var s := int(secs)
	return "%d h %02d min" % [s / 3600, (s % 3600) / 60]


static func format_date(unix: float) -> String:
	if unix <= 0.0:
		return "—"
	var dt := Time.get_datetime_dict_from_unix_time(int(unix))
	return "%02d/%02d/%d" % [dt["day"], dt["month"], dt["year"]]
