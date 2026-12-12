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
	var pb := _papier_checks()   # le registre agrafé (la colonne de droite)
	print("registre agrafé : ", "tous OK" if pb == 0 else "%d problème(s)" % pb)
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
	# 1) (plus de consigne ni d'étiquette « Avancer » au guichet : retirées à la demande de l'utilisateur)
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
	# coûts : icône des Éclats + montant (largeur mesurée icône comprise), sans réduction de la police, pires nombres
	for worst in ["{ee} 888Qa", "{ee} 8.88e45", "{ee} 888Dc"]:
		var fs := CurrencyIcons.fit_size(worst, 17, FloorRow.BTN.size.x - 16.0)
		if fs < 17:
			bad += 1
			print("DÉBORD coût d'étage réduit (", fs, " px): ", worst)
		var ufs := CurrencyIcons.fit_size(worst, 18, UpgradeRow.BTN.size.x - 16.0)
		if ufs < 18:
			bad += 1
			print("DÉBORD coût d'amélioration réduit (", ufs, " px): ", worst)
	var worst_prod := "Niv. 888  ·  {ee} 8.88e45/s"
	if CurrencyIcons.width(worst_prod, 17) > 196.0:
		bad += 1
		print("DÉBORD ligne de production d'étage: ", worst_prod)
	# 3) améliorations : nom + petite phrase + interligne tiennent dans la ligne (12 déc. 2026 : plus de description, la
	#    rangée raccourcie) ; la petite phrase sur UNE ligne de UpgradeRow.QUIP_W px, avant le bouton ; bouton ≥ 32 px
	var widest_row_quip := 0.0
	for e: Dictionary in EquipmentData.ITEMS:
		var row := UpgradeRow.new()
		row.setup(String(e["id"]))
		var ql := row.quip_lines()
		var h := 26.0 + row._name_lines.size() * UpgradeRow.LINE + 2.0 + ql.size() * UpgradeRow.LINE
		if h > UpgradeRow.ROW_SIZE.y - 8.0:
			bad += 1
			print("DÉBORD amélioration ", e["id"], ": ", snappedf(h, 1.0), " px pour ", UpgradeRow.ROW_SIZE.y - 8.0)
		var qw := body.get_string_size(Typewriter.nbsp(String(e.get("quip", ""))), HORIZONTAL_ALIGNMENT_LEFT, -1, UpgradeRow.QUIP_FS).x
		widest_row_quip = maxf(widest_row_quip, qw)
		if ql.size() > 1 or qw > UpgradeRow.QUIP_W or 14.0 + qw > UpgradeRow.BTN.position.x - 4.0:
			bad += 1
			print("DÉBORD petite phrase de la rangée %s : %d ligne(s), %.0f px (une ligne de %.0f)" % [e["id"], ql.size(), qw, UpgradeRow.QUIP_W])
		row.free()
	print("petites phrases des rangées d'amélioration : la plus large %.0f px (une ligne de %.0f, %d px)" % [widest_row_quip, UpgradeRow.QUIP_W, UpgradeRow.QUIP_FS])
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
	# en-tête : « En stock » + icône de la Poussière + montant (pire nombre) tiennent dans la zone réservée à droite
	var stock_w := title.get_string_size(SkillTreeView.STOCK_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 14.0 + CurrencyIcons.width("{pn} 8.88e45", SkillTreeView.STOCK_FS)
	if stock_w > SkillTreeView.STOCK_W:
		bad += 1
		print("DÉBORD stock de poussière (", snappedf(stock_w, 1.0), " px > ", SkillTreeView.STOCK_W, ")")
	# case : « Niv. 88/88 » à gauche et « icône + coût » à droite ne se touchent pas (marges de 10 px, 8 px entre les deux)
	var cell_w := 10.0 + body.get_string_size("Niv. 88/88", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 8.0 + CurrencyIcons.width("{pn} 8.88e45", 15) + 10.0
	if cell_w > SkillTreeView.CELL_W:
		bad += 1
		print("DÉBORD coût de compétence (", snappedf(cell_w, 1.0), " px > ", SkillTreeView.CELL_W, ")")
	# 5) HUD (icône + montant, « X/s » à côté du total) : pires nombres. La ligne du total s'arrête avant la lampe (x 394),
	#    les rangées avant le mot de service (Hud.MAX_RIGHT) ; le « /s » ne touche jamais le total.
	var lamp_x := 394.0
	for total in ["8.88e45", "888Qa", "888Dc", "88.8Qa"]:
		var right := Hud.total_right(total, "8.88e45/s")
		if right > lamp_x - 8.0:
			bad += 1
			print("DÉBORD HUD total + production (", snappedf(right, 1.0), " px > ", lamp_x - 8.0, "): ", total)
		var number_end := Hud.number_x() + title.get_string_size(total, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.TOTAL_FS).x
		if Hud.rate_x(total) < number_end + 8.0:
			bad += 1
			print("CHEVAUCHEMENT HUD : « /s » collé au total ", total)
	if Hud.number_x() - Hud.X < Hud.TOTAL_ICON * float(CurrencyIcons.ASPECT[CurrencyIcons.EE]) + 6.0:
		bad += 1
		print("CHEVAUCHEMENT HUD : le total touche son icône")
	for glue in [Hud.glue_text("888Qa"), Hud.glue_text("")]:
		var pn_right := Hud.pn_right("8.88e45", glue)
		if pn_right > Hud.MAX_RIGHT:
			bad += 1
			print("DÉBORD HUD rangée Poussière (", snappedf(pn_right, 1.0), " px > ", Hud.MAX_RIGHT, ")")
	var meta_right := Hud.meta_right("88888888", "88888")
	if meta_right > Hud.MAX_RIGHT:
		bad += 1
		print("DÉBORD HUD rangée Tampons / Sceaux (", snappedf(meta_right, 1.0), " px > ", Hud.MAX_RIGHT, ")")
	# icônes en ligne : jamais sous la taille lisible, et un écart d'au moins 4 px avec le montant qui suit
	for fs in [13, 15, 17, 18, 22, 26, 30, 50]:
		if CurrencyIcons.icon_size(fs) < CurrencyIcons.MIN_SIZE or CurrencyIcons.icon_size(fs, title) < CurrencyIcons.MIN_SIZE:
			bad += 1
			print("ICÔNE trop petite à ", fs, " px")
		for id: String in CurrencyIcons.IDS:
			var icon_w := roundf(CurrencyIcons.icon_size(fs) * float(CurrencyIcons.ASPECT[id]))
			var with_gap := CurrencyIcons.width("{%s} 8" % id, fs) - body.get_string_size("8", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if with_gap < icon_w + 4.0:
				bad += 1
				print("CHEVAUCHEMENT icône ", id, " et montant à ", fs, " px")
	# une icône reste soudée au nom qui la précède et au montant qui la suit (jamais seule en début ou en fin de ligne)
	for ln: String in CurrencyIcons.wrap_lines("un deux trois Tampons Karmiques {tk} : quatre cinq {ee} 12 six sept huit {pn} neuf", 18, 150.0):
		if ln.begins_with("{") or ln.ends_with("}"):
			bad += 1
			print("COUPURE autour d'une icône: ", ln)
	# 6) navigation : les onglets du registre agrafé sont mesurés dans `_papier_checks`
	# 7) atelier (icône de la Poussière en ligne, largeurs mesurées icônes comprises) : le message du stagiaire assembleur
	#    tient en 2 lignes à 15 px, ceux de la colle et de la colle sèche sur une ligne sans descendre sous 14 px
	var wait_msg := WorkshopView.WAIT_TEXT % ["8.88e45", "8.88e45"]
	if CurrencyIcons.wrap_lines(wait_msg, 15, WorkshopView.VIEW_SIZE.x - 48.0).size() > 2:
		bad += 1
		print("DÉBORD message du stagiaire assembleur (> 2 lignes)")
	for msg: Array in [[WorkshopView.GLUE_TEXT % ["8.88e45", "8.88e45"], 16, 48.0], [WorkshopView.SLOW_TEXT, 17, 40.0]]:
		if CurrencyIcons.fit_size(String(msg[0]), int(msg[1]), WorkshopView.VIEW_SIZE.x - float(msg[2])) < 14:
			bad += 1
			print("DÉBORD message d'atelier (<14 px): ", String(msg[0]).substr(0, 40))
	# 7 bis) Direction, Cycles, Réglages, récapitulatif, mots de service : textes à icônes dans leurs cadres
	var tk_pct := roundi(Game.TK_BONUS * 100.0)
	if CurrencyIcons.wrap_lines(PrestigeView.INTRO_TEXT % tk_pct, 18, 800.0).size() > 2:
		bad += 1
		print("DÉBORD Direction : l'explication dépasse 2 lignes (elle toucherait les cadres)")
	for s: String in [PrestigeView.RUN_TEXT % "8.88e45", PrestigeView.OWNED_TEXT % [88888888, 1777778.76], PrestigeView.GAIN_TEXT % [88888888, 3555556.52]]:
		if CurrencyIcons.width(s, 24) > Ui.VIEW_RECT.size.x:
			bad += 1
			print("DÉBORD Direction (bilan): ", s)
	if CurrencyIcons.width(CosmicView.CYCLE_TEXT % [88888888, 88888], 18) > CosmicView.CYCLE_BTN.position.x - 12.0:
		bad += 1
		print("DÉBORD Cycles : la ligne des gains touche le bouton du cycle")
	if CurrencyIcons.width(CosmicView.STOCK_TEXT % 88888, 24) > CosmicView.CYCLE_BTN.position.x - 12.0:
		bad += 1
		print("DÉBORD Cycles : le stock de Sceaux touche le bouton du cycle")
	for note: String in [CosmicView.NOTE_RESET, CosmicView.NOTE_FIRST]:
		if CurrencyIcons.width(note, 16) > Ui.VIEW_RECT.size.x:
			bad += 1
			print("DÉBORD Cycles (note): ", note.substr(0, 40))
	if CurrencyIcons.fit_size("{se} 88888", 18, 138.0 - 14.0) < 18:
		bad += 1
		print("DÉBORD Cycles : coût d'une règle réduit")
	for s: String in ["Gains cumulés : {ee} 8.88e45", "Bonus de production : {tk} 88888888  (×1777778.76)"]:
		if 420.0 + CurrencyIcons.width(s, 19) > Ui.VIEW_RECT.size.x:
			bad += 1
			print("DÉBORD Réglages (dossier de service): ", s)
	if CurrencyIcons.width("{ee} 8.88e45", 22, title) > 200.0:
		bad += 1
		print("DÉBORD récapitulatif : la valeur des gains sort de sa colonne (200 px)")
	for toast: String in ["Réincarnation signée : {tk} +88888888.", "Cycle accompli : {se} +88888. L'immeuble repart de zéro."]:
		for ln: String in CurrencyIcons.wrap_lines(toast, MemoSlip.FS, MemoSlip.W - 2.0 * MemoSlip.PAD):
			if CurrencyIcons.width(ln, MemoSlip.FS) > MemoSlip.W - 2.0 * MemoSlip.PAD:
				bad += 1
				print("DÉBORD mot de service (annonce): ", ln)
	if CurrencyIcons.width("{ee} +8.88e45", Counter.FLOAT_FS) > 200.0:
		bad += 1
		print("DÉBORD gain flottant trop large")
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
	# 10) mots de merci des capsules : trois lignes au plus sur le petit bleu du guichet, deux au carnet du Registre ;
	#     signatures sans descendre sous 12 px (au carnet, à côté de « nouveau ») ; en-tête du petit bleu (gain et compte
	#     du carnet) sur une ligne pour un gain courant ; phrases d'en-tête du carnet à gauche du tampon
	var slip_lines := 0
	for i in ThanksData.count():
		var w := ThanksData.word(i)
		var from := "— %s" % w["from"]
		slip_lines = maxi(slip_lines, CapsuleTray.word_lines(String(w["text"])).size())
		if CapsuleTray.word_lines(String(w["text"])).size() > 3:
			bad += 1
			print("DÉBORD mot de merci (petit bleu, > 3 lignes): ", i)
		if Typewriter.wrap(Ui.hand, String(w["text"]), RegistryView.WORD_FS, RegistryView.WORD_W - 28.0).size() > 2:
			bad += 1
			print("DÉBORD mot de merci (carnet, > 2 lignes): ", i)
		var fw := body.get_string_size(from, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if fw > RegistryView.WORD_W - 28.0 - 70.0 or fw > CapsuleTray.SLIP_W - 2.0 * CapsuleTray.SLIP_PAD:
			bad += 1
			print("DÉBORD signature de mot de merci: ", from)
	if not CapsuleTray.head_fits("{ee} +888.88Qa", "%d sur %d" % [ThanksData.count(), ThanksData.count()]):
		bad += 1
		print("DÉBORD en-tête du petit bleu (gain et compte du carnet)")
	var stamp_left := Ui.VIEW_RECT.size.x - 124.0 - (title.get_string_size(RegistryView.WORDS_STAMP, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0) * 0.5
	for head: String in RegistryView.WORDS_HEADS:
		if body.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > stamp_left - 12.0:
			bad += 1
			print("DÉBORD en-tête du carnet (sous le tampon): ", head)
	print("mots de merci: %d, petit bleu %d ligne(s) au plus, tampon du carnet à x=%.0f" % [ThanksData.count(), slip_lines, stamp_left])
	# 11) étiqueteuse (objets du tapis et de dossier), l'étiquette kraft : lettres de 14 px au moins, jamais réduites, deux
	#     lignes au plus, chaque ligne dans la largeur de texte de l'étiquette (KRAFT_WRAP), aucun mot perdu ; la même
	#     étiquette pend sous l'objet dans la pince (HangingTag : même dessin, mêmes lignes). La place de l'étiquette sur le
	#     tapis : a11y_test ; dans la pince : pince_test
	var etiq_names: Array = []
	for it: Dictionary in ItemsData.ITEMS:
		etiq_names.append(String(it["name"]))
	for d: Dictionary in DossiersData.DOSSIERS:
		etiq_names.append(Typewriter.strip_marks(String(d["item_name"])))
	var etiq_wide := 0.0
	var etiq_two := 0
	for nm: String in etiq_names:
		var tl := ItemView.etiquette_lines(nm)
		var wide := 0.0
		for ln: String in tl:
			wide = maxf(wide, body.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, ItemView.LABEL_FS).x)
		etiq_wide = maxf(etiq_wide, wide)
		if tl.size() == 2:
			etiq_two += 1
		if tl.size() > 2 or wide > ItemView.KRAFT_WRAP or " ".join(tl) != Typewriter.nbsp(nm):
			bad += 1
			print("DÉBORD étiqueteuse : %s → %s" % [nm, tl])
	if ItemView.LABEL_FS < 14:
		bad += 1
		print("ÉTIQUETEUSE : lettres sous 14 px")
	print("étiqueteuse (kraft) : %d noms, %d sur deux lignes, texte le plus large %.1f px (≤ %.0f), lettres %d px" % [etiq_names.size(), etiq_two, etiq_wide, ItemView.KRAFT_WRAP, ItemView.LABEL_FS])
	# 12) dossiers scellés : le numéro tapé (pire numéro) et la note au crayon tiennent dans la zone unie de la chemise kraft
	#     (124 px de large, laissés sans fibre ni ficelle par chemise_scellee.py)
	var widest_num := 0.0
	for d: Dictionary in DossiersData.DOSSIERS:
		widest_num = maxf(widest_num, title.get_string_size("Dossier #%03d" % int(d["number"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	var note_w := Ui.hand.get_string_size(DossiersView.FOLDER_NOTE, HORIZONTAL_ALIGNMENT_LEFT, -1, DossiersView.FOLDER_NOTE_FS).x
	if widest_num > 124.0 or note_w > 124.0:
		bad += 1
		print("DÉBORD dossier scellé : numéro %.1f px, note %.1f px (zone de 124 px)" % [widest_num, note_w])
	print("dossiers scellés: numéro tapé %.1f px, note au crayon %.1f px (zone unie de 124 px)" % [widest_num, note_w])
	# 13) infobulles (11 déc. 2026, « qu'on puisse le lire en un seul coup d'œil ») : chaque bonus tient sur UNE ligne de
	#     la bulle (Ui.TIP_FONT_SIZE, Ui.TIP_WIDTH), pires nombres compris ; celui d'une compétence tient aussi sur une ligne
	#     de la fiche du bas de l'arbre, à 16 px sans réduction
	var tip_lines: Array[String] = [FloorTier.tip_line(888)]
	for f: Dictionary in FloorsData.FLOORS:
		for b: String in f.get("bonus", []):
			for worst: String in ["8.88e45", "88.8Qa"]:
				tip_lines.append(b.replace("{prod}", worst))
	for e: Dictionary in EquipmentData.ITEMS:
		var eb := EquipmentData.bonus_lines(e)   # une ligne, ou plusieurs (le Permis de caresser)
		if eb.is_empty():
			tip_lines.append("")
		for b: String in eb:
			tip_lines.append(b)
	for n: Dictionary in SkillsData.NODES:
		var nb_bonus := String(n.get("bonus", ""))
		tip_lines.append(nb_bonus)
		if CurrencyIcons.width(Typewriter.nbsp(nb_bonus), SkillTreeView.FICHE_FS) > SkillTreeView.PANEL.size.x - 32.0:
			bad += 1
			print("DÉBORD bonus de compétence dans la fiche du bas: ", n["id"])
	var widest_bonus := 0.0
	for s: String in tip_lines:
		var bw := CurrencyIcons.width(Typewriter.nbsp(s), Ui.TIP_FONT_SIZE)
		widest_bonus = maxf(widest_bonus, bw)
		if s == "" or bw > Ui.TIP_WIDTH:
			bad += 1
			print("DÉBORD bonus d'infobulle (une ligne de %d px) : « %s » %.0f px" % [int(Ui.TIP_WIDTH), s, bw])
	print("bonus d'infobulle : %d lignes, la plus large %.0f px (≤ %d)" % [tip_lines.size(), widest_bonus, int(Ui.TIP_WIDTH)])
	# 13 b) la petite phrase sous le bonus (12 déc. 2026, champ `quip`) : une seule ligne de la bulle, 45 caractères au
	#     plus ; ni chiffre ni jeton de monnaie (elle ne redit pas le bonus, le temps n'est jamais chiffré), ni question
	#     ni exclamation, ni nom de touche ; elle ne recopie pas la description ; le Permis de caresser n'en a pas (rien
	#     de nouveau sur le chat sans l'accord de l'utilisateur)
	var quips: Array = []   # [qui, phrase, description]
	for f: Dictionary in FloorsData.FLOORS:
		quips.append([String(f["name"]), String(f.get("quip", "")), String(f["desc"])])
	for e: Dictionary in EquipmentData.ITEMS:
		quips.append([String(e["id"]), String(e.get("quip", "")), String(e["desc"])])
	for n: Dictionary in SkillsData.NODES:
		quips.append([String(n["id"]), String(n.get("quip", "")), String(n["desc"])])
	var digit := RegEx.create_from_string("[0-9]")
	var widest_quip := 0.0
	var n_quips := 0
	for q: Array in quips:
		var who := String(q[0])
		var s := String(q[1])
		if who == "chat":
			if s != "":
				bad += 1
				print("PHRASE sur le chat sans accord : « %s »" % s)
			continue
		if s == "":
			continue
		n_quips += 1
		var qw := CurrencyIcons.width(Typewriter.nbsp(s), Ui.TIP_FONT_SIZE)
		widest_quip = maxf(widest_quip, qw)
		var lines := CurrencyIcons.wrap_lines(s, Ui.TIP_FONT_SIZE, Ui.TIP_WIDTH)
		if qw > Ui.TIP_WIDTH or lines.size() != 1 or s.length() > 45:
			bad += 1
			print("DÉBORD petite phrase (%s) : « %s » %.0f px, %d car., %d ligne(s)" % [who, s, qw, s.length(), lines.size()])
		var low := s.to_lower()
		var bad_word := ""
		for w: String in ["touche", "espace", "échap", "entrée", "clavier", "clic"]:
			if w in low:
				bad_word = w
		if digit.search(s) != null or "{" in s or "?" in s or "!" in s or bad_word != "" or s in String(q[2]):
			bad += 1
			print("PHRASE hors charte (%s) : « %s » %s" % [who, s, bad_word])
	print("petites phrases des bulles : %d, la plus large %.0f px (≤ %d, une ligne)" % [n_quips, widest_quip, int(Ui.TIP_WIDTH)])
	print("contrôles UI: ", "tous OK" if bad == 0 else "%d problème(s)" % bad)


## Le registre agrafé : les textes du bouton d'achat (pires nombres, sans réduction), les deux tampons de la colonne
## (CLASSÉ au maximum, le palier franchi) dans leur place, la place de l'annotation du prochain palier laissée libre, la
## production devant le bouton, les onglets du bas (libellé dans l'onglet, cible ≥ 32 px, dans la colonne, sans
## chevauchement, « Guichet » en premier) et le lot d'achat. Puis le mot du tampon de la commande du Directeur (EXAUCÉE),
## dans l'étiquette, sous son titre.
func _papier_checks() -> int:
	var bad := 0
	var body := Ui.body
	var row := Rect2(Vector2.ZERO, FloorRow.ROW_SIZE)
	# l'annotation du prochain palier (FloorTier) : le nom court de chaque étage finit avant elle, les stagiaires
	# commencent après (un crâne fait 18 px de large, centré sur sa place)
	for f: Dictionary in FloorsData.FLOORS:
		if PapierRows.NAME_X + body.get_string_size(String(f["short"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > PapierRows.TIER_NOTE.position.x - 4.0:
			bad += 1
			print("CHEVAUCHEMENT papier : le nom court « %s » touche l'annotation du palier" % f["short"])
	if PapierRows.SKULL_X - 10.0 < PapierRows.TIER_NOTE.end.x + 4.0:
		bad += 1
		print("CHEVAUCHEMENT papier : les stagiaires touchent l'annotation du palier")
	var fb := PapierRows.text_box(FloorRow.BTN)
	var ub := PapierRows.text_box(UpgradeRow.BTN)
	for worst in ["{ee} 888Qa", "{ee} 8.88e45", "{ee} 888Dc"]:
		if CurrencyIcons.fit_size(worst, 17, fb.size.x - 6.0) < 17 or CurrencyIcons.fit_size(worst, 18, ub.size.x - 6.0) < 18:
			bad += 1
			print("DÉBORD registre : coût réduit dans le bouton : %s" % worst)
	for lab in ["Acheter ×100", "Max ×888"]:
		if Sketch.fit_size(body, lab, 17, fb.size.x - 6.0) < 17:
			bad += 1
			print("DÉBORD registre : « %s » réduit dans le bouton d'étage" % lab)
	var checks := {
		"tampon CLASSÉ (au maximum)": [Papier.stamp_rect(Papier.word("max"), UpgradeRow.BTN.get_center(), PapierRows.MAX_FS), UpgradeRow.BTN.grow(2.0)],
		"coup de tampon du palier": [Papier.stamp_rect(Papier.tier_word(1), PapierRows.TIER_BLOW, 20), row],
		"coup de tampon de plusieurs paliers": [Papier.stamp_rect(Papier.tier_word(88), PapierRows.TIER_BLOW, 20), row],
	}
	for k: String in checks:
		var pair: Array = checks[k]
		if not (pair[1] as Rect2).encloses(pair[0] as Rect2):
			bad += 1
			print("DÉBORD registre : %s %s hors de %s" % [k, pair[0], pair[1]])
	# la production (pire nombre) s'arrête avant le bouton ; le niveau avant la production
	if PapierRows.PROD_X + CurrencyIcons.width("{ee} 8.88e45/s", 17) > FloorRow.BTN.position.x - 4.0:
		bad += 1
		print("DÉBORD registre : la production touche le bouton")
	if PapierRows.NAME_X + body.get_string_size("Niv. 888", HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > PapierRows.PROD_X - 6.0:
		bad += 1
		print("DÉBORD registre : « Niv. 888 » touche la production")
	# onglets du bas
	var rects := Papier.nav_rects()
	var zone := Rect2(Papier.X0, 598.0, 1280.0 - Papier.X0, 122.0)
	var guichet: Rect2 = rects["Guichet"]
	for k: String in rects:
		var r: Rect2 = rects[k]
		var tw := body.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, Papier.NAV_FS).x
		var room := r.size.x - 8.0
		if tw > room or r.size.x < 32.0 or r.size.y < 32.0 or not zone.encloses(r):
			bad += 1
			print("DÉBORD registre : onglet « %s » %s (libellé %.0f px pour %.0f)" % [k, r, tw, room])
		if r.position.y < guichet.position.y or (is_equal_approx(r.position.y, guichet.position.y) and r.position.x < guichet.position.x):
			bad += 1
			print("ORDRE registre : « %s » passe avant « Guichet »" % k)
		for k2: String in rects:
			if k2 < k and r.intersects(rects[k2] as Rect2):
				bad += 1
				print("CHEVAUCHEMENT registre : onglets « %s » et « %s »" % [k, k2])
	# lot d'achat : cases dans la colonne et avant le bouton Menu
	var lots := ["×1", "×10", "×100", "Max"]
	for k in 4:
		var ar := Papier.amount_rect(k)
		var lw := body.get_string_size(String(lots[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		if ar.end.x > 1206.0 or ar.size.y < 32.0 or lw > ar.size.x - 8.0:
			bad += 1
			print("DÉBORD registre : case de lot « %s » %s" % [lots[k], ar])
	# le tampon d'une commande remplie (EXAUCÉE, DirectorOrder.FS_STAMP, penché) : dans le bon du coin du guichet, sous son titre
	# (DirectorOrder.stamp_extent : le cadre du tampon une fois penché)
	var tag := Rect2(Vector2.ZERO, DirectorOrder.RECT.size)
	var title: Rect2 = DirectorOrder.CELLS["title"]
	var st := DirectorOrder.stamp_extent(DirectorOrder.STAMP_WORD)
	if not tag.encloses(st) or st.position.y < title.end.y - 1.0:
		bad += 1
		print("DÉBORD commande : le tampon « %s » %s sort de l'étiquette %s ou touche le titre" % [DirectorOrder.STAMP_WORD, st, tag])
	print("tampon de la commande « %s » (penché) : %.0f × %.0f px, étiquette de %.0f × %.0f" % [DirectorOrder.STAMP_WORD,
			st.size.x, st.size.y, tag.size.x, tag.size.y])
	return bad
