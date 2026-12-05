extends Node
## Mesure que les textes générés tiennent dans leurs cadres, avec les vraies polices (outil de dev, headless).

func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	# 1) fiches d'âme : hauteur de la fiche à la plus petite taille (étape « servie », contenu maximal)
	var card := SoulCard.new()
	var worst := 0.0
	var over := 0
	var viol := {}
	var N := 3000
	var names := {}
	for i in N:
		var emo := i % 4
		var item := (i / 4) % 8
		var d := SoulsLore.generate(emo, item, i * 7919 + 13)
		names[d["name"]] = true
		var limits := {"death": 110, "last_words": 70, "item_line": 110, "broken_line": 90, "serve_line": 90}
		for k: String in limits:
			if String(d[k]).length() > limits[k]:
				viol[k] = int(viol.get(k, 0)) + 1
		card.show_for(d, i, false, i % 3 == 0)
		card.data = d
		var h := 0.0
		for st in [1, 2]:
			card.stage = st
			h = maxf(h, card._layout(12))
		worst = maxf(worst, h)
		if h > SoulCard.MAX_H:
			over += 1
	print("fiches: ", N, " | noms distincts: ", names.size(), " | hauteur max à 12 px: ", snappedf(worst, 0.1), " (limite ", SoulCard.MAX_H, ") | dépassements: ", over)
	print("longueurs hors contrat: ", viol)

	# 2) dossiers : longueurs du contrat
	var dv := {}
	for d: Dictionary in DossiersData.DOSSIERS:
		var lim := {"death": 110, "epitaph": 80, "serve_line": 90, "restored_line": 150, "post_reveal": 140}
		for k: String in lim:
			if not d.has(k):
				dv["absent_" + k] = int(dv.get("absent_" + k, 0)) + 1
			elif String(d[k]).length() > lim[k]:
				dv[k] = int(dv.get(k, 0)) + 1
	print("dossiers: ", DossiersData.DOSSIERS.size(), " | écarts: ", dv)

	# 3) révélation : hauteur max d'une scène (titre 30 px + lignes 22 px, largeur 920)
	var max_h := 0.0
	var max_scene := ""
	for sc: Dictionary in EndingData.SCENES:
		var h := 150.0
		if String(sc.get("title", "")) != "":
			h += Typewriter.wrap(Ui.title, sc["title"], 30, EndingView.TEXT_W).size() * Ui.title.get_height(30) * 0.98 + 26.0
		for line: String in sc["lines"]:
			h += Typewriter.wrap(Ui.title, line, 22, EndingView.TEXT_W).size() * Ui.title.get_height(22) * 0.98 + 16.0
		if h > max_h:
			max_h = h
			max_scene = String(sc.get("title", ""))
	print("scènes: ", EndingData.SCENES.size(), " | plus haute: « ", max_scene, " » → bas à y=", snappedf(max_h, 1.0), " (écran 720, indice « clic » à 690)")
	var ep := 150.0
	for line: String in EndingData.EPILOGUE_DOOR:
		ep += Typewriter.wrap(Ui.title, line, 22, EndingView.TEXT_W).size() * Ui.title.get_height(22) * 0.98 + 16.0
	var ep2 := 150.0
	for line: String in EndingData.EPILOGUE_DIRECTOR:
		ep2 += Typewriter.wrap(Ui.title, line, 22, EndingView.TEXT_W).size() * Ui.title.get_height(22) * 0.98 + 16.0
	print("épilogues: porte y=", snappedf(ep, 1.0), " | directeur y=", snappedf(ep2, 1.0))
	var long_label := 0
	for key in ["door", "director"]:
		var c: Dictionary = EndingData.CHOICE[key]
		var hint_lines := Typewriter.wrap(Ui.body, c["hint"], 19, 440.0 - 48.0).size()
		print("choix ", key, ": ", c["label"], " | hint sur ", hint_lines, " lignes (cadre 150 px : max 3)")
		if Ui.title.get_string_size(c["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x > 392.0:
			long_label += 1
	print("libellés de choix trop larges: ", long_label)
	print("générique: ", EndingData.CREDITS.size(), " entrées")

	# 4) notes de service : hauteur du mot (largeur 292)
	var slip_max := 0.0
	var memos_n := 0
	for m: Dictionary in MemosData.MEMOS:
		memos_n += 1
		var h := 14.0 + 22.0 + Typewriter.wrap(Ui.body, m["text"], 17, MemoSlip.W - 28.0).size() * 21.0 + 14.0
		slip_max = maxf(slip_max, h)
	print("notes: ", memos_n, " | mot le plus haut: ", snappedf(slip_max, 1.0), " px (descend jusqu'à y=", snappedf(slip_max + 6.0, 1.0), ")")
	# 5) bulles de l'âme : hauteur max (largeur 208 px, 18 px) ; elle part de y=112
	var bubble_max := 0.0
	var ids: Array = range(ItemsData.ITEMS.size())
	for d: Dictionary in DossiersData.DOSSIERS:
		ids.append(int(d["id"]))
	var empty_clues := 0
	for id in ids:
		for lvl in [1, 2]:
			for sd in 12:
				var txt := ClueData.clue(id, lvl, sd * 101)
				if txt == "":
					empty_clues += 1
				var h := 26.0 + Typewriter.wrap(Ui.body, txt, 18, Counter.BUBBLE_W - 28.0).size() * 22.0 + 12.0
				bubble_max = maxf(bubble_max, h)
	for sd in 80:
		for txt in [ClueData.wrong_line(sd), ClueData.impatient_line(sd), ClueData.waiting_line(sd), ClueData.thanks_line(sd)]:
			bubble_max = maxf(bubble_max, 26.0 + Typewriter.wrap(Ui.body, txt, 18, Counter.BUBBLE_W - 28.0).size() * 22.0 + 12.0)
	print("bulle la plus haute: ", snappedf(bubble_max, 1.0), " px → bas à y=", snappedf(Counter.BUBBLE_Y + bubble_max, 1.0), " (bureau à 418) | indices vides: ", empty_clues)
	_ui_checks()
	get_tree().quit()


## Contrôles de mise en page de l'interface (audit UI/UX) : chaque ligne imprime « OK » ou « DÉBORD ».
func _ui_checks() -> void:
	var bad := 0
	# abréviations interdites dans les textes joueur : mot entier en majuscules (ponctuation et fins de phrase comprises)
	var abbr := RegEx.create_from_string("(^|[^A-Za-zÀ-ÿ])(EE|PN|TK|SE)($|[^A-Za-zÀ-ÿ])")
	var body := Ui.body
	var title := Ui.title
	# 0) espaces insécables à l'affichage (données intactes) + bulles des fantômes de dossier
	var nb := Typewriter.nbsp("Vraiment ? Oui : « non » ; fin !")
	if nb != "Vraiment ? Oui : « non » ; fin !":
		bad += 1
		print("NBSP: résultat inattendu: ", nb.replace(" ", "~"))
	for s in ["Un mot ? Un autre : « fin » !", "Merci ; au revoir : à bientôt !"]:
		for ln: String in Typewriter.wrap(body, s, 18, 70.0):
			if ln.begins_with("?") or ln.begins_with("!") or ln.begins_with(":") or ln.begins_with(";") or ln.begins_with("»"):
				bad += 1
				print("NBSP: ligne commençant par un signe: ", ln)
	for k in MemosData.MEMOS:
		if " " in String(k["text"]):
			bad += 1
			print("NBSP dans les données (doit rester à l'affichage): ", k["id"])
			break
	for did in range(100, 115):
		for kind in BanterData.DOSSIER_POOLS:
			for sd in 8:
				var dl := BanterData.dossier_line(kind, did, sd)
				if dl == "" or Counter.BUBBLE_Y + 26.0 + Typewriter.wrap(body, dl, 18, Counter.BUBBLE_W - 28.0).size() * 22.0 + 12.0 > 418.0:
					bad += 1
					print("DÉBORD bulle de dossier ", did, " ", kind, ": ", dl)
	# 1) consigne du guichet : tient dans la plaquette entre le chat et l'encrier à la taille normale
	for hint in ["Clique sur l'âme pour l'écouter.", "Tiens le bouton rond (ou Espace) : le tapis défile.", "Clique sur l'objet qu'elle décrit."]:
		var w := body.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, Counter.HINT_FS).x
		if w > Counter.HINT_MAX_W - 24.0:
			bad += 1
			print("DÉBORD consigne: ", hint, " ", snappedf(w, 1.0))
	var avancer := body.get_string_size("Avancer", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	if avancer > Counter.AVANCER_PLAQUE.size.x - 10.0:
		bad += 1
		print("DÉBORD plaquette Avancer: ", avancer)
	# 2) étages : nom sur 2 lignes max dans 196 px (Special Elite 16), texte « Niv. … +…/s » et coût dans le bouton, pires nombres
	for f: Dictionary in FloorsData.FLOORS:
		var lines := Typewriter.wrap(title, String(f["name"]), 16, 196.0)
		if lines.size() > 2:
			bad += 1
			print("DÉBORD nom d'étage (>2 lignes): ", f["name"])
		var req := "Requiert : %s niv. 1" % f["short"]
		if body.get_string_size(req, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 340.0:
			bad += 1
			print("DÉBORD « Requiert » : ", req)
	for worst in ["888Qa Éclats d'Éther", "8.88e45 Éclats d'Éther", "888Dc Éclats d'Éther"]:
		var fs := Sketch.fit_size(body, worst, 17, FloorRow.BTN.size.x - 16.0)
		if fs < 13:
			bad += 1
			print("DÉBORD coût d'étage trop réduit (", fs, " px): ", worst)
	var worst_prod := "Niv. 888  ·  +8.88e45/s"
	if body.get_string_size(worst_prod, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 196.0:
		bad += 1
		print("DÉBORD ligne de production d'étage: ", worst_prod)
	# 3) améliorations : nom + description + interligne tiennent dans la ligne (124 px) ; bouton ≥ 32 px
	for e: Dictionary in EquipmentData.ITEMS:
		var row := UpgradeRow.new()
		row.setup(String(e["id"]))
		var h := 26.0 + row._name_lines.size() * UpgradeRow.LINE + 2.0 + row._desc_lines.size() * UpgradeRow.LINE
		if h > UpgradeRow.ROW_SIZE.y - 8.0:
			bad += 1
			print("DÉBORD amélioration ", e["id"], ": ", snappedf(h, 1.0), " px pour ", UpgradeRow.ROW_SIZE.y - 8.0)
		row.free()
	if UpgradeRow.BTN.size.y < 32.0 or FloorRow.BTN.size.y < 32.0:
		bad += 1
		print("ZONE CLIQUABLE < 32 px (achat)")
	# 4) compétences : noms ≤ 200 px (cellule 220), descriptions sans réduction sous 13 px, stock de poussière
	for n: Dictionary in SkillsData.NODES:
		if body.get_string_size(String(n["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > SkillTreeView.CELL_W - 20.0:
			bad += 1
			print("DÉBORD nom de compétence: ", n["name"])
		var d := String(n["desc"])
		if Sketch.fit_size(body, d, 16, SkillTreeView.PANEL.size.x - 32.0, 10) < 13:
			bad += 1
			print("DÉBORD description de compétence (<13 px): ", n["id"])
	var stock := "888Dc Poussière de nostalgie"
	if Sketch.fit_size(body, stock, 26, 420.0) < 20:
		bad += 1
		print("DÉBORD stock de poussière trop réduit")
	# 5) HUD : les lignes du compteur restent à gauche du mot de service (x 470)
	for s in ["888Qa Éclats d'Éther par seconde", "Poussière de nostalgie : 888Qa   ·   colle : −888Qa par seconde", "Tampons Karmiques : 88   ·   Sceaux d'Éternité : 88"]:
		var fs := 20 if "Éclats" in s else (18 if "Poussière" in s else 17)
		var w := body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 34.0
		if w > 466.0:
			bad += 1
			print("DÉBORD HUD (", snappedf(w, 1.0), " px > 466): ", s)
	# 6) navigation : libellés (avec pastille) dans les boutons 118×34
	for lab in ["Atelier •", "Compétences", "Dossiers", "Registre •", "Direction", "Coffre •", "Cycles", "Améliorations !", "Immeuble"]:
		var bw := 148.0 if lab in ["Améliorations !", "Immeuble"] else 118.0   # boutons de nav 118×34, onglets 148
		if body.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if bw > 140.0 else 16).x > bw - 16.0:
			bad += 1
			print("DÉBORD bouton: ", lab)
	# 7) atelier : message du stagiaire assembleur et de la colle sèche (une seule ligne, pas sous 12 px)
	for msg in ["Le stagiaire assembleur attend : il lui faut 888Qa Poussière de nostalgie pour la colle (tu en as 888Qa). Pose les fragments toi-même ou sers d'autres âmes.",
			"Pas assez de Poussière de nostalgie : la colle sèche, recollage au ralenti (4× plus lent). Sers des âmes pour en gagner."]:
		if Sketch.fit_size(body, msg, 16, WorkshopView.VIEW_SIZE.x - 48.0, 8) < 12:
			bad += 1
			print("DÉBORD message d'atelier (<12 px): ", msg.substr(0, 40))
	# 8) vocabulaire : aucune abréviation EE / PN / TK / SE dans les textes joueur des données
	for d: Dictionary in RulesData.RULES:
		for k in ["name", "desc"]:
			if abbr.search(String(d[k])) != null:
				bad += 1
				print("ABRÉVIATION dans la règle ", d["id"], ": ", d[k])
	for e: Dictionary in EquipmentData.ITEMS:
		if abbr.search(String(e.get("desc", ""))) != null:
			bad += 1
			print("ABRÉVIATION dans l'amélioration ", e["id"])
	# 9) cycles cosmiques : description de règle en 2 lignes max (16 px, largeur DESC_W), 7 rangées dans la vue
	for d: Dictionary in RulesData.RULES:
		if Typewriter.wrap(body, String(d["desc"]), CosmicView.DESC_FS, CosmicView.DESC_W).size() > 2:
			bad += 1
			print("DÉBORD description de règle (>2 lignes): ", d["id"])
	var cosmic_bottom := CosmicView.ROW_TOP + RulesData.RULES.size() * (CosmicView.ROW_H + CosmicView.ROW_GAP) - CosmicView.ROW_GAP
	if cosmic_bottom > Ui.VIEW_RECT.size.y - 8.0:
		bad += 1
		print("DÉBORD rangées de règles: bas à y=", cosmic_bottom)
	print("contrôles UI: ", "tous OK" if bad == 0 else "%d problème(s)" % bad)
