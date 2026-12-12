extends Node
## Test de la fluidité du bureau (agent fluidité, 11 déc. 2026), en headless. Il vérifie :
## 1. à la création de la scène du jeu, tout ce que le bureau peut dessiner plus tard est déjà chargé : les pièces des
##    dix stagiaires et leurs accessoires (`OfficeCrew.warm`), tous les paliers des marques des étages et des décos du
##    coin du registre replié, toutes les images du décor (les ciels des quatre moments compris, le coin et sa trappe),
##    le battant de la porte des âmes, les images de la porte de sortie, le tableau de la Bourse ;
## 2. pendant vingt secondes du bureau au pire (`bureau_pire_cas.gd` : une équipe de stagiaires toujours au travail, des
##    reçus sans cesse ; de jour puis de nuit ; le registre replié, le coin visible et ses décos posées à leur tour),
##    aucune de ces images ne se charge en jeu : aucun cache ne grandit ;
## 3. rhabiller un onglet (`Papier.tab_style`, à chaque alerte des onglets du bas) ne change son thème qu'une fois au lieu
##    de neuf, pour le même habillage ;
## 4. en headless, le préchargement des images des objets (`ItemPrefetch`, enfant du guichet) ne fait rien : les objets
##    s'y chargent à leur premier dessin, comme avant.

const PireCas := preload("res://dev/bureau_pire_cas.gd")
const DAY := 0.25
const NIGHT := 0.75

var _bad := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
	print(("ok    " if ok else "ÉCHEC ") + what)


## Tailles des caches d'images du bureau.
static func _caches() -> Dictionary:
	return {"stagiaires": OfficeCrew._tex.size(), "atelier": InternArt._cache.size(), "marques": FloorMarks._tex.size(),
		"décor": Background._tex_cache.size(), "porte": SoulDoor._tex_cache.size(), "objets": ItemView._art_cache.size(),
		"âmes": SpiritView._cache.size(), "sortie": ExitDoor._tex_cache.size()}   # [sortie] la porte de sortie


func _ready() -> void:
	seed(404)
	OfficeCrew._rng.seed = 404
	SaveManager.save_path = "user://test_save.json"
	SaveManager.autosave_enabled = false
	SaveManager.set_process(false)
	AudioServer.set_bus_mute(maxi(AudioServer.get_bus_index("Master"), 0), true)
	Access.reduced_motion = false
	OfficeCrew.enabled = true
	Background.decor_progress = true
	ReceiptTray.enabled = true
	Background.forced_phase = DAY

	# 1. à la création de la scène, tout est chargé
	_check(OfficeCrew._tex.is_empty() and FloorMarks._tex.is_empty() and Background._tex_cache.is_empty(),
		"avant la scène du jeu : aucune image du bureau en mémoire")
	Game.from_dict(PireCas.state())
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var crew_missing: Array[String] = []
	for part: String in OfficeCrewData.PARTS:
		if OfficeCrew._tex.get(part) == null:
			crew_missing.append(part)
	var atelier: Array[String] = ["ombre", "bras_haut"]
	for e: Dictionary in InternRoster.INTERNS:
		atelier.append(String(e["id"]) + "_tete")
	for part: String in atelier:
		if InternArt._cache.get(part) == null:
			crew_missing.append(part)
	_check(crew_missing.is_empty(), "les %d pièces des stagiaires (corps, dix têtes, accessoires, escabeau, nacelles) sont chargées %s" % [
		OfficeCrewData.PARTS.size() + atelier.size(), "" if crew_missing.is_empty() else str(crew_missing)])
	var marks_missing: Array[String] = []
	var marks_n := 0
	for m: String in FloorMarksData.MARKS.keys() + FloorMarksData.CORNER.keys():   # [coin] les décos du coin aussi
		for t in range(1, (FloorMarks.entry(m)["rects"] as Array).size() + 1):
			var names: Array[String] = ["%s_%d" % [m, t]]
			if m == "tubes" and t >= 2:
				names.append("tubes_devant_%d" % t)
			for n: String in names:
				marks_n += 1
				if FloorMarks._tex.get(n) == null:
					marks_missing.append(n)
	if FloorMarks._tex.get("capsule_passe") == null:
		marks_missing.append("capsule_passe")
	_check(marks_missing.is_empty(), "les %d images des marques des étages et des décos du coin (tous les paliers) sont chargées %s" % [marks_n + 1,
		"" if marks_missing.is_empty() else str(marks_missing)])
	var decor_missing: Array[String] = []
	for n: String in DecorData.PIECES:
		if Background._tex_cache.get(n) == null:
			decor_missing.append(n)
	_check(decor_missing.is_empty(), "les %d images du décor (dont les ciels du soir, de la nuit et de l'aube) sont chargées %s" % [
		DecorData.PIECES.size(), "" if decor_missing.is_empty() else str(decor_missing)])
	_check(SoulDoor._tex_cache.get("battant") != null, "le battant de la porte des âmes est chargé avant sa première ouverture")
	_check(ExitDoor._tex_cache.size() == ExitDoorData.PIECES.size(),
		"[sortie] les %d images de la porte de sortie sont chargées avant sa première ouverture" % ExitDoorData.PIECES.size())
	_check(BoardLettres._tex != null and BoardLettres._veil_tex != null, "les images du tableau de la Bourse sont chargées avant qu'il apparaisse")
	# [papiers, 12 déc.] le bon de commande, la carte de pointage, les reçus, l'empreinte, le gros tampon et son encreur :
	# des images préchargées (preload), en mémoire dès la création de la scène, le tampon posé par main
	var papers_missing: Array[String] = []
	for f: String in ["commande", "carte", "carte_dessous", "recu", "coup", "tampon", "tampon_ombre", "encreur"]:
		if not ResourceLoader.has_cached("res://art/directeur/%s.png" % f):
			papers_missing.append(f)
	_check(papers_missing.is_empty() and main.get_node_or_null("DeskStamp") != null,
		"les 8 images des papiers du guichet (commande, carte, reçus, gros tampon) sont chargées %s" % ["" if papers_missing.is_empty() else str(papers_missing)])

	# 2. vingt secondes au pire : rien ne se charge en jeu ; le registre replié (le coin se voit, ses équipes y travaillent
	# aussi, les joints du tapis vont jusqu'au bord)
	Background.corner_shown = true
	var drv := PireCas.new()
	drv.name = "PireCasBureau"
	main.add_child(drv)
	await get_tree().create_timer(1.0).timeout   # les premières images (âme, tapis, reçus) : pas comptées
	var before := _caches()
	var busy := 0
	var frames := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		if Time.get_ticks_msec() - t0 >= 10000 and Background.forced_phase != NIGHT:
			Background.forced_phase = NIGHT
		await get_tree().process_frame
		frames += 1
		if OfficeCrew.busy():
			busy += 1
	var after := _caches()
	var grew: Array[String] = []
	for k: String in ["stagiaires", "atelier", "marques", "décor", "porte", "sortie"]:
		if int(after[k]) != int(before[k]):
			grew.append("%s %d → %d" % [k, before[k], after[k]])
	# [decor] deux poses au moins : l'aimant du Tri, au milieu de la façade depuis le 12 déc. (x 274), demande 186 px de
	# plus à l'escabeau, à l'aller et au retour ; sa pose dure 12,5 s au lieu de 7,7, la troisième part juste après
	_check(drv.placements >= 2 and drv.corner_placements >= 1 and busy > frames / 2,
		"le pire cas tourne : %d poses de marques (%d dans le coin), une équipe au travail %d %% des images, %d reçus tamponnés" % [
		drv.placements, drv.corner_placements, roundi(100.0 * busy / maxf(frames, 1.0)), drv.stamps])
	_check(grew.is_empty(), "vingt secondes au pire, de jour puis de nuit : aucune image du bureau chargée en jeu %s" % [
		"" if grew.is_empty() else str(grew)])

	# 3. un onglet rhabillé : un seul changement de thème, le même habillage
	var b := Button.new()
	b.text = "Registre"
	add_child(b)
	var changes := [0]
	b.theme_changed.connect(func() -> void: changes[0] += 1)
	Papier.tab_style(b, false, false, true, "Registre")
	var normal := b.get_theme_stylebox("normal") as Papier.BottomTab
	var hover := b.get_theme_stylebox("hover") as Papier.BottomTab
	_check(changes[0] == 1, "rhabiller un onglet : un seul changement de thème (%d)" % changes[0])
	_check(normal != null and hover != null and normal.alert and not normal.open and not normal.lit and hover.lit
		and b.get_theme_color("font_color") == Papier.ink() and b.get_theme_color("font_focus_color") == Papier.ink(),
		"l'habillage posé est le même : fond, survol, alerte, encre des cinq couleurs de texte")
	b.queue_free()

	# 4. le préchargement des objets ne fait rien en headless
	var pre := main.find_children("*", "ItemPrefetch", true, false)
	_check(pre.size() == 1 and not (pre[0] as Node).is_processing() and ItemPrefetch._kept.is_empty() and ItemPrefetch._pending == "",
		"headless : le préchargement des objets est là, éteint (rien de demandé)")

	Background.forced_phase = -1.0
	Background.corner_shown = false
	main.queue_free()
	await get_tree().process_frame
	print("PROBLÈMES: ", _bad)
	SaveManager.delete_save()
	get_tree().quit()
