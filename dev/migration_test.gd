extends Node
## Sauvegarde d'avant la révision des boosts (v0.2.0, format 1), tous les boosts au maximum (headless) : les boosts
## retirés ou renommés disparaissent, les niveaux au-delà du nouveau maximum aussi, et tout est rendu au prix payé, dans
## sa monnaie (Éclats, Poussière, Sceaux) ; une note de service le dit 8 s après l'entrée en partie. Le remboursement
## est recalculé ici depuis le catalogue d'avant, sans passer par les tables de SaveManager. Une sauvegarde déjà au
## format 2 ne rend rien.
## Lancer : godot --headless --path . res://dev/migration_test.tscn

## Catalogue de la v0.2.0 (commit ed3b08c) : id -> [niveau max, cost_base, cost_r]. Coût du niveau n : base × r^n
## (arrondi au-dessus pour les règles, payées en Sceaux).
const OLD_EQUIPMENT := {
	"moteur_vitesse": [8, 25.0, 3.0], "roulements": [5, 150.0, 3.5], "moteur_auto": [5, 400.0, 4.5],
	"etiqueteuse": [1, 600.0, 1.0], "oreille": [3, 1500.0, 6.0], "bras": [8, 3000.0, 4.2], "chaise": [6, 60.0, 2.2],
	"fiches": [4, 150.0, 3.0], "assurance": [5, 300.0, 3.0], "tampon_double": [8, 80.0, 3.4],
	"encrier": [2, 800.0, 4.5], "cafetiere": [4, 600.0, 3.6], "plante": [3, 50.0, 4.0], "mug": [4, 200.0, 3.0],
	"chat": [3, 3000.0, 5.5], "colle_rapide": [5, 5000.0, 3.8], "colle_econome": [4, 8000.0, 4.0],
	"stagiaire_assembleur": [3, 20000.0, 7.0],
}
const OLD_SKILLS := {
	"scanner_aura": [5, 5.0, 1.6], "tubes_pneu": [4, 20.0, 2.2], "bras_meca": [10, 25.0, 1.5],
	"courrier_express": [5, 60.0, 1.9], "recyclage_poussiere": [5, 80.0, 1.9], "flux_tendu": [1, 4000.0, 1.0],
	"heures_sup": [20, 8.0, 1.3], "double_tampon": [3, 60.0, 2.0], "interets_composes": [10, 40.0, 1.5],
	"classement_alpha": [5, 50.0, 1.9], "triplicata": [4, 120.0, 2.0], "admin_tentaculaire": [1, 6000.0, 1.0],
	"colle_astrale": [4, 6.0, 1.8], "aimant_souvenirs": [3, 50.0, 2.1], "rythme_tampon": [2, 40.0, 2.2],
	"mains_douces": [5, 45.0, 1.8], "gratitude": [5, 100.0, 1.9], "catharsis": [1, 5000.0, 1.0],
	"registre_oublie": [3, 800.0, 2.5], "guichet_ferme": [4, 1500.0, 2.5], "ligne_directe": [4, 1200.0, 2.4],
	"cle_perdue": [3, 4000.0, 3.0], "numero_404": [1, 25000.0, 1.0],
}
const OLD_RULES := {
	"fonds_de_commerce": [5, 1.0, 1.7], "fanfare": [5, 1.0, 1.8], "ames_patientes": [5, 1.0, 1.6],
	"tampons_dores": [5, 2.0, 1.9], "poussiere_abondante": [5, 1.0, 1.7], "restauration_express": [5, 1.0, 1.7],
	"direction_eclairee": [10, 3.0, 2.0],
}
## Ce qui doit rester (§9) : boosts gardés mais raccourcis.
const KEPT_LEVELS := {"moteur_vitesse": 4, "oreille": 2, "heures_sup": 5, "cle_perdue": 1}
const REMOVED := ["roulements", "chaise", "fiches", "assurance", "tubes_pneu", "bras_meca", "double_tampon",
	"interets_composes", "colle_astrale", "rythme_tampon", "ames_patientes"]

const EE_SAVED := 3.0e7
const PN_SAVED := 5000.0
const SE_SAVED := 4

var _fails: int = 0
var _memos: Array[String] = []
var _fired: Dictionary = {}   # événement -> secondes de jeu après Narrator.reset()
var _clock: float = 0.0       # temps de jeu (celui des minuteries), pas l'horloge murale
var _t0: float = 0.0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _process(delta: float) -> void:
	_clock += delta


func _close(a: float, b: float) -> bool:
	return absf(a - b) <= maxf(absf(b), 1.0) * 1e-9


## Le stock a-t-il grandi de `owed` (à un millionième près) ?
func _grew_by(now: float, saved: float, owed: float) -> bool:
	return absf((now - saved) - owed) <= owed * 1e-6 + saved * 1e-12


## Nouveau maximum d'un boost d'avant (0 : il n'existe plus).
func _new_max(kind: String, id: String) -> int:
	var d: Dictionary = {}
	match kind:
		"equipment":
			d = EquipmentData.by_id(id)
		"skills":
			d = SkillsData.by_id(id)
		"rules":
			d = RulesData.by_id(id)
	return 0 if d.is_empty() else int(d["max_level"])


## Ce que valent les niveaux perdus, au prix d'avant.
func _owed(kind: String, old: Dictionary) -> float:
	var total := 0.0
	for id: String in old:
		var t: Array = old[id]
		for k in range(_new_max(kind, id), int(t[0])):
			var c := float(t[1]) * pow(float(t[2]), k)
			total += ceilf(c) if kind == "rules" else c
	return total


func _maxed(old: Dictionary) -> Dictionary:
	var out := {}
	for id: String in old:
		out[id] = int(old[id][0])
	return out


func _v1_save() -> Dictionary:
	return {
		"version": 1,
		"saved_at": Time.get_unix_time_from_system() - 60.0,
		"ee": BigNum.from_float(EE_SAVED).to_save(), "ee_run": BigNum.from_float(4.0e12).to_save(),
		"ee_lifetime": BigNum.from_float(9.0e13).to_save(), "pn": BigNum.from_float(PN_SAVED).to_save(),
		"tk": 40, "tk_cycle": 12, "se": SE_SAVED, "se_lifetime": 30, "prestige_count": 6, "cosmic_count": 1,
		"equipment": _maxed(OLD_EQUIPMENT), "skills": _maxed(OLD_SKILLS), "rules": _maxed(OLD_RULES),
		"levels": [150, 120, 90, 70, 50, 30, 15, 1],
		"dossiers_done": [100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114],
		"stories_heard": [100, 101, 102], "memos_seen": [], "events_fired": ["start"], "recent_souls": [],
		"eggs_found": [], "ending": "", "current_job": {}, "souls_served": 4100, "jobs_done": 900,
		"souls_since_dossier": 3, "playtime": 30000.0, "mistakes_total": 120, "best_combo": 3, "cat_pets": 40,
		"tickles": 2, "arm_grabs": 2000, "belt_distance": 1.0e6, "buy_amount": 1,
	}


func _write(data: Dictionary) -> void:
	var f := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	await get_tree().process_frame
	SaveManager.set_process(false)
	Narrator.memo_posted.connect(func(m: Dictionary) -> void: _memos.append(String(m["id"])))
	Game.event_fired.connect(func(k: String) -> void: _fired[k] = _clock - _t0)

	# 1) la sauvegarde v0.2.0, tout au maximum
	var ee_owed := _owed("equipment", OLD_EQUIPMENT)
	var pn_owed := _owed("skills", OLD_SKILLS)
	var se_owed := int(_owed("rules", OLD_RULES))
	print("dû : %.1f Éclats, %.2f Poussière, %d Sceaux" % [ee_owed, pn_owed, se_owed])
	SaveManager.away_seconds = 0.0
	_write(_v1_save())
	SaveManager.load_game()
	var gone: Array[String] = []
	for id: String in REMOVED:
		if Game.equipment.has(id) or Game.skills.has(id) or Game.rules.has(id):
			gone.append(id)
	_check("les boosts retirés ont disparu", gone.is_empty(), ", ".join(gone))
	_check("Moteur 4, Cornet 2, Heures Sup 5, Clé Perdue 1", Game.equip_level("moteur_vitesse") == 4
			and Game.equip_level("oreille") == 2 and Game.skill_level("heures_sup") == 5 and Game.skill_level("cle_perdue") == 1,
			"%d %d %d %d" % [Game.equip_level("moteur_vitesse"), Game.equip_level("oreille"), Game.skill_level("heures_sup"),
			Game.skill_level("cle_perdue")])
	var off: Array[String] = []
	for id: String in OLD_EQUIPMENT:
		var want := mini(int(OLD_EQUIPMENT[id][0]), _new_max("equipment", id))
		if Game.equip_level(id) != want:
			off.append("%s %d/%d" % [id, Game.equip_level(id), want])
	for id: String in OLD_SKILLS:
		var want := mini(int(OLD_SKILLS[id][0]), _new_max("skills", id))
		if Game.skill_level(id) != want:
			off.append("%s %d/%d" % [id, Game.skill_level(id), want])
	for id: String in OLD_RULES:
		var want := mini(int(OLD_RULES[id][0]), _new_max("rules", id))
		if int(Game.rules.get(id, 0)) != want:
			off.append("%s %d/%d" % [id, int(Game.rules.get(id, 0)), want])
	_check("les autres boosts gardent leur niveau, sans dépasser le nouveau maximum", off.is_empty(), ", ".join(off))
	_check("Éclats rendus au prix payé", ee_owed > 0.0 and _grew_by(Game.ee.to_float(), EE_SAVED, ee_owed),
			"%.1f pour %.1f" % [Game.ee.to_float() - EE_SAVED, ee_owed])
	_check("Poussière rendue au prix payé", pn_owed > 0.0 and _grew_by(Game.pn.to_float(), PN_SAVED, pn_owed),
			"%.2f pour %.2f" % [Game.pn.to_float() - PN_SAVED, pn_owed])
	_check("Sceaux rendus au prix payé", Game.se == SE_SAVED + se_owed, "%d pour %d" % [Game.se - SE_SAVED, se_owed])
	_check("un remboursement n'est pas un gain (cumuls inchangés)", _close(Game.ee_lifetime.to_float(), 9.0e13)
			and Game.se_lifetime == 30)
	var lr := SaveManager.last_refund
	_check("SaveManager garde ce qui a été rendu", not lr.is_empty() and _close(float(lr["ee"]), ee_owed)
			and _close(float(lr["pn"]), pn_owed) and int(lr["se"]) == se_owed)
	_check("le reste de la partie est intact", Game.levels[Game.F_DIRECTION] == 1 and Game.dossiers_done.size() == 15
			and Game.tk == 40 and Game.souls_served == 4100)
	_check("d'avant les mots de merci : carnet vide, aucune capsule ni aucun signe au guichet", Game.thanks_words.is_empty()
			and Game.capsules_waiting == 0 and Game.minigame_signs.is_empty() and Game.sign_toward == 0 and not Game.thanks_complete())
	_check("commandes du Directeur absentes : aucune en cours, la première bientôt", not Game.orders.has_order()
			and Game.orders.done == 0 and Game.orders.souls_left == DirectorOrders.FIRST_GAP)

	# 2) la note de service, 8 s après l'entrée en partie
	_t0 = _clock
	Narrator.reset()
	_check("la note n'est annoncée qu'une fois (SaveManager l'oublie)", SaveManager.last_refund.is_empty())
	await _wait(7.0)
	_check("pas de note avant 8 s", not _fired.has("boosts_refund"))
	await _wait(1.5)
	_check("la note part au bout de 8 s", _fired.has("boosts_refund") and float(_fired.get("boosts_refund", 0.0)) >= 7.9,
			"%s" % [_fired.get("boosts_refund", "rien")])
	_check("la note du Service Qualité est affichée (ou en file)", "boosts_refund" in _memos
			or Narrator._queue.any(func(m: Dictionary) -> bool: return String(m["id"]) == "boosts_refund"))
	var memo: Dictionary = MemosData.for_trigger("boosts_refund")[0]
	_check("signée du Service Qualité", String(memo["from"]) == "Service Qualité")

	# 3) une sauvegarde au format 2 ne rend rien
	var ee_now := Game.ee.to_float()
	var pn_now := Game.pn.to_float()
	var se_now := Game.se
	Game.thanks_words.assign([0, 7, 12])
	Game.capsules_waiting = 2
	Game.minigame_signs.assign(["formulaires", "fiche"])
	Game.sign_toward = 9
	SaveManager.save_game()
	SaveManager.load_game()
	_check("rechargée au format 2 : rien de plus", SaveManager.last_refund.is_empty() and _close(Game.ee.to_float(), ee_now)
			and _close(Game.pn.to_float(), pn_now) and Game.se == se_now)
	_check("et les niveaux tiennent", Game.equip_level("moteur_vitesse") == 4 and Game.skill_level("heures_sup") == 5
			and not Game.skills.has("tubes_pneu"))
	_check("mots de merci, capsules posées et signes des mini-jeux gardés", Game.thanks_words == [0, 7, 12]
			and Game.capsules_waiting == 2 and Game.minigame_signs == ["formulaires", "fiche"] and Game.sign_toward == 9)

	# 4) une vieille sauvegarde sans boost retiré : rien à rendre, pas de note
	var plain := _v1_save()
	plain["equipment"] = {"bras": 3, "mug": 2}
	plain["skills"] = {"scanner_aura": 2, "heures_sup": 5}
	plain["rules"] = {"fanfare": 1}
	_write(plain)
	SaveManager.load_game()
	_check("format 1 sans rien de retiré : rien rendu", SaveManager.last_refund.is_empty()
			and _close(Game.ee.to_float(), EE_SAVED) and _close(Game.pn.to_float(), PN_SAVED) and Game.se == SE_SAVED)
	_check("et les niveaux restent", Game.equip_level("bras") == 3 and Game.skill_level("heures_sup") == 5)

	print("PROBLÈMES: ", _fails)
	SaveManager.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)
