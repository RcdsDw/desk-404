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
	get_tree().quit()
