extends Node
## Rythme des commandes du Directeur au vrai guichet (headless) : combien d'âmes le guichet sert seul, sans joueur, par
## minute de jeu, à trois moments de la partie, donc combien de temps passent les `DirectorOrders.GAP_SOULS` âmes entre
## une commande honorée et la suivante. Le joueur actif (main et bras, commandes remplies) est mesuré par
## `directeur_bot.gd` ; ici, c'est le guichet automatique, jusqu'à « à fond » (toutes les améliorations du guichet au
## maximum, tapis à 12 objets, Tri Magnétique au plus haut).
##   debut  : Tubes tout juste ouverts, une amélioration de chaque (bras niveau 1 : 45 % de prises) ;
##   milieu : bras 4, tapis automatique 3, cornet 2 ;
##   fond   : tout au maximum (bras 8 : 97 %, tapis automatique 5 : pleine vitesse, cornet 2, café 4).
## joueur=main : une « main parfaite » sert chaque âme deux secondes après qu'elle s'est posée (ni recherche sur le
## tapis, ni réparation) : la borne haute de ce qu'un joueur peut servir.
## Muet, sauvegarde isolée, temps de jeu accéléré (`Engine.time_scale`). Se ferme seule.
## Lancer : godot --headless --path . res://dev/commandes_rythme.tscn [-- duree=240 vitesse=4 etapes=debut,milieu,fond
##          joueur=main]

const SAVE := "user://commandes_rythme_save.json"
const WARMUP := 8.0   # secondes de jeu avant de compter (la première âme entre, le tapis se remplit)

const STAGES := {
	"debut": {"levels": [20, 12, 6, 1, 0, 0, 0, 0], "souls_served": 230,
		"equipment": {"moteur_vitesse": 1, "moteur_auto": 1, "oreille": 1, "bras": 1, "cafetiere": 1, "formulaire": 1,
			"etiqueteuse": 1, "stagiaire_assembleur": 1, "colle_rapide": 1}},
	"milieu": {"levels": [40, 30, 20, 15, 10, 5, 0, 0], "souls_served": 620,
		"equipment": {"moteur_vitesse": 3, "moteur_auto": 3, "oreille": 2, "bras": 4, "cafetiere": 3, "formulaire": 1,
			"etiqueteuse": 1, "encrier": 2, "stagiaire_assembleur": 2, "colle_rapide": 3}},
	"fond": {"levels": [60, 60, 60, 60, 60, 60, 60, 60], "souls_served": 1100,
		"equipment": {"moteur_vitesse": 4, "moteur_auto": 5, "oreille": 2, "bras": 8, "cafetiere": 4, "formulaire": 1,
			"etiqueteuse": 1, "encrier": 2, "stagiaire_assembleur": 3, "colle_rapide": 5, "colle_econome": 4}},
}

const REACTION := 2.0   # main parfaite : secondes entre l'âme posée et l'objet donné

var _arm: int = 0
var _hand: int = 0
var _counting: bool = false
var _perfect: bool = false


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var duration := maxf(float(args.get("duree", "240")), 10.0)
	var speed := clampf(float(args.get("vitesse", "4")), 1.0, 8.0)
	var stages := String(args.get("etapes", "debut,milieu,fond")).split(",")
	_perfect = String(args.get("joueur", "")) == "main"
	get_tree().create_timer((WARMUP + duration) / speed * stages.size() + 60.0, true, false, true).timeout.connect(get_tree().quit)
	SaveManager.save_path = SAVE
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	Narrator.set_process(false)
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Game.soul_served.connect(_on_soul)
	print("=== commandes_rythme : %.0f s de jeu par étape, vitesse ×%.0f, %s" % [duration, speed,
		"main parfaite (%.0f s par âme posée)" % REACTION if _perfect else "guichet seul, sans joueur"])
	for stage: String in stages:
		if not STAGES.has(stage):
			continue
		await _measure(stage, duration, speed)
	Engine.time_scale = 1.0
	SaveManager.delete_save()
	get_tree().quit()


func _on_soul(_r: BigNum, info: Dictionary) -> void:
	if not _counting:
		return
	if bool(info.get("by_arm", false)):
		_arm += 1
	else:
		_hand += 1


func _measure(stage: String, duration: float, speed: float) -> void:
	var st: Dictionary = (STAGES[stage] as Dictionary).duplicate(true)
	st["ee"] = "1|30"
	st["ee_lifetime"] = "1|31"
	st["pn"] = "1|6"
	st["dossiers_done"] = [100]   # seuil du prochain dossier à 125 âmes : aucun récit pendant la mesure
	st["events_fired"] = ["start", "floor_3", "first_job"]
	Game.from_dict(st)
	Game.souls_since_dossier = 0
	Game.story_reading = false
	Game.capsule_hold = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	Engine.time_scale = speed
	await _game_wait(WARMUP)
	_arm = 0
	_hand = 0
	var story := 0.0
	var states := {}
	var counter: Counter = main._counter
	var waited := 0.0
	_counting = true
	var t := 0.0
	while t < duration:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		var dt := float(Time.get_ticks_usec() - t0) / 1.0e6 * speed
		t += dt
		if Game.story_reading:
			story += dt
		var s := String(Counter.State.keys()[counter.state])
		states[s] = float(states.get(s, 0.0)) + dt
		# main parfaite : l'âme est servie à la main REACTION secondes après qu'elle s'est posée (ni recherche sur le
		# tapis, ni réparation) : la borne haute du rythme d'un joueur
		if _perfect and counter.state == Counter.State.WAITING:
			waited += dt
			if waited >= REACTION:
				waited = 0.0
				counter._serve(1.0)
		else:
			waited = 0.0
	_counting = false
	Engine.time_scale = 1.0
	var per_min := float(_arm + _hand) / (t / 60.0)
	var gap_min := float(DirectorOrders.GAP_SOULS) / maxf(per_min, 0.001)
	print("%-7s : %d âmes en %.1f min de jeu (bras %d, autres %d) : %.1f âmes/min, une toutes les %.1f s ; %d âmes en %.1f min%s" % [
		stage, _arm + _hand, t / 60.0, _arm, _hand, per_min, 60.0 / maxf(per_min, 0.001), DirectorOrders.GAP_SOULS, gap_min,
		(" (récit %.0f s)" % story) if story > 0.0 else ""])
	var parts: Array[String] = []
	for s: String in states:
		parts.append("%s %.0f %%" % [s, 100.0 * float(states[s]) / maxf(t, 0.001)])
	print("          guichet : %s" % ", ".join(parts))
	print("MESURE %s" % JSON.stringify({"etape": stage, "ames": _arm + _hand, "minutes": snappedf(t / 60.0, 0.01),
		"ames_min": snappedf(per_min, 0.01), "gap_min": snappedf(gap_min, 0.01)}))
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Attend `sec` secondes de jeu (temps accéléré compris).
func _game_wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, false).timeout
