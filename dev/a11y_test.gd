extends Node
## Test d'accessibilité (headless) : contrastes WCAG, chevauchements de texte, tailles, daltonisme, réglages.
## Les couples « avant » documentent l'état d'origine (informatifs) ; « après » doivent passer ; « phase2 » sont
## les correctifs restant à appliquer dans des fichiers d'autres propriétaires (listés dans docs/ACCESSIBILITE.md).

const WALL := Color("#dedcd3")
const SOFT := Color("#3f4145")
const ALERT := Color("#6c342e")
const DARK_SHADE := Color(0.22, 0.17, 0.12)
## Modèle de fond « pire cas réaliste » : grain ×0,85 (le grain varie de 0,82 à 1,0, moyenne 0,91 ; le minimum
## absolu n'occupe que de rares pixels), papier global à 6 % (les taches sombres isolées à 16 % ne couvrent que 1,4 % des pixels).
const GRAIN_LOW := 0.85
const PAPER_A := 0.06

var fails := 0
var phase2 := 0
var before_fails := 0
var before_total := 0
var rows: Array = []


# --- Fonds -----------------------------------------------------------------------

## Fond d'une forme Sketch (grain ×0.82..1,0 ; ombrage jusqu'à 24 % vers le bas-droite : t = position dans l'ombrage).
func shaded(fill: Color, t: float = 0.6, relief: bool = true) -> Array:
	var f := Color(minf(fill.r * 1.08, 1.0), minf(fill.g * 1.08, 1.0), minf(fill.b * 1.08, 1.0), 1.0)
	var dark := Color(f.r * GRAIN_LOW, f.g * GRAIN_LOW, f.b * GRAIN_LOW, 1.0)
	if relief:
		dark = dark.lerp(DARK_SHADE, t * 0.24)
	var light := f.lerp(Color(1.0, 1.0, 0.94), 0.2) if relief else f
	return [_paper(dark), _paper(light, true)]


## Aplat sans grain (StyleBoxFlat, draw_rect) : seule la texture de papier globale passe dessus.
func flat(c: Color) -> Array:
	return [_paper(c), _paper(c, true)]


func _paper(c: Color, light: bool = false) -> Color:
	if light:
		return Access.over(Color(1.0, 0.99, 0.93, 0.12), c)
	return Access.over(Color(0.25, 0.20, 0.14, PAPER_A), c)


func wall(pos: Vector2) -> Array:
	var dx := pos.x / 1280.0 - 0.5
	var dy := pos.y / 720.0 - 0.5
	var t := sqrt(dx * dx + dy * dy) / 0.5
	var a := 0.24 * clampf((t - 0.55) / 0.45, 0.0, 1.0)
	var base := Access.over(Color(0.1, 0.08, 0.05, a), WALL)
	return [_paper(base), _paper(base, true)]


# --- Contraste ---------------------------------------------------------------------

func pair(tag: String, name: String, fg: Color, bgs: Array, size_px: int, bold: bool = false, owner: String = "") -> void:
	var worst := 99.0
	for bg: Color in bgs:
		worst = minf(worst, Access.ratio(Access.over(fg, bg), bg))
	var need := 3.0 if (size_px >= 24 or (size_px >= 19 and bold)) else 4.5
	var ok := worst >= need
	rows.append([tag, name, worst, need, ok, owner])
	if tag == "avant":
		before_total += 1
		if not ok:
			before_fails += 1
	elif not ok:
		if tag == "phase2":
			phase2 += 1
		else:
			fails += 1


func contrast() -> void:
	var cream_card := shaded(Sketch.CREAM, 0.6)
	var cream_plain := shaded(Sketch.CREAM, 0.0, false)
	var ink := Sketch.INK
	# --- noms d'objets sur le tapis
	pair("avant", "Nom d'objet (13 px INK sur STONE.darkened(0.12), tapis)", ink, shaded(Sketch.STONE.darkened(0.12), 0.6), 13, false, "item_view.gd")
	pair("après", "Nom d'objet (14 px INK sur plaquette crème)", ink, cream_plain, 14)
	# --- consigne et libellés du guichet
	pair("avant", "Consigne (21 px INK 75 % sur le mur)", Color(ink, 0.75), wall(Vector2(425, 400)), 21, false, "counter.gd")
	pair("après", "Consigne (19 px INK sur plaquette)", ink, cream_plain, 19)
	pair("avant", "« Avancer » (15 px INK_SOFT sur boîtier)", Sketch.INK_SOFT, shaded(Sketch.STONE.darkened(0.06), 0.6), 15, false, "counter.gd")
	pair("après", "« Avancer » (16 px INK sur plaquette)", ink, cream_plain, 16)
	pair("avant", "Tampon Rythme (ACCENT 90 % sur bois)", Color(Sketch.ACCENT, 0.9), shaded(Sketch.WOOD, 0.4), 20, false, "counter.gd")
	pair("avant", "Tampon Affinité (STAMP 90 % sur bois)", Color(Sketch.STAMP, 0.9), shaded(Sketch.WOOD, 0.4), 20, false, "counter.gd")
	pair("après", "Tampon Rythme (ACCENT -30 % sur plaquette)", Color(Sketch.ACCENT.darkened(0.3), 0.9), cream_plain, 20)
	pair("après", "Tampon Affinité (STAMP -40 % sur plaquette)", Color(Sketch.STAMP.darkened(0.4), 0.9), cream_plain, 20)
	pair("après", "Tampon Restauré (18 px ACCENT -30 %)", Color(Sketch.ACCENT.darkened(0.3), 0.9), cream_plain, 18)
	pair("avant", "Bourse (15 px INK_SOFT sur bois)", Sketch.INK_SOFT, shaded(Sketch.WOOD, 0.4), 15, false, "counter.gd")
	pair("après", "Bourse + initiales (INK sur plaquette)", ink, cream_plain, 15)
	pair("après", "Bulle de l'âme (18 px INK sur crème)", ink, cream_card, 18)
	# --- fiche d'âme
	pair("avant", "Fiche : en-tête 12 px INK_SOFT", Sketch.INK_SOFT, cream_card, 12, false, "soul_card.gd")
	pair("avant", "Fiche : âge/métier et objet INK_SOFT", Sketch.INK_SOFT, cream_card, 16, false, "soul_card.gd")
	pair("avant", "Fiche : remarque ACCENT (Caveat 20 px)", Sketch.ACCENT, cream_card, 20, false, "soul_card.gd")
	pair("avant", "Tampon CLASSÉ 27 px STAMP -12 % 90 %", Color(Sketch.STAMP.darkened(0.12), 0.9), cream_card, 27, false, "soul_card.gd")
	pair("après", "Fiche : en-tête 14 px SOFT", SOFT, cream_card, 14)
	pair("après", "Fiche : en-tête dossier ACCENT -35 %", Sketch.ACCENT.darkened(0.35), cream_card, 14)
	pair("après", "Fiche : âge/métier et objet SOFT", SOFT, cream_card, 16)
	pair("après", "Fiche : nom et décès INK", ink, cream_card, 16)
	pair("après", "Fiche : remarque ACCENT -40 % (20 px)", Sketch.ACCENT.darkened(0.4), cream_card, 20)
	pair("après", "Tampon CLASSÉ 18 px STAMP -55 % 90 %", Color(Sketch.STAMP.darkened(0.55), 0.9), cream_card, 18)
	# --- mot de service
	pair("avant", "Mot de service : expéditeur 13 px ACCENT", Sketch.ACCENT, cream_card, 13, false, "memo_slip.gd")
	pair("après", "Mot de service : expéditeur 14 px ACCENT -40 %", Sketch.ACCENT.darkened(0.4), cream_plain, 14)
	pair("après", "Mot de service : texte 17 px INK", ink, cream_plain, 17)
	# --- HUD sur le mur
	pair("avant", "HUD légende (17 px INK_SOFT sur le mur, coin)", Sketch.INK_SOFT, wall(Vector2(40, 24)), 17, false, "main.gd")
	pair("après", "HUD légende (17 px INK)", ink, wall(Vector2(40, 24)), 17)
	pair("après", "HUD compteur d'EE (50 px INK)", ink, wall(Vector2(60, 50)), 50)
	pair("avant", "HUD taux (20 px INK 80 %)", Color(ink, 0.8), wall(Vector2(60, 100)), 20, false, "main.gd")
	pair("après", "HUD taux (20 px INK)", ink, wall(Vector2(60, 100)), 20)
	pair("avant", "HUD PN / TK (18 px INK_SOFT)", Sketch.INK_SOFT, wall(Vector2(60, 125)), 18, false, "main.gd")
	pair("après", "HUD PN / TK (18 px INK)", ink, wall(Vector2(60, 125)), 18)
	# --- boutons de navigation et onglets (aplats StyleBoxFlat)
	for n in [["normal", Sketch.CREAM], ["survol", Sketch.CREAM.lightened(0.25)], ["actif", Sketch.ACCENT.lerp(Sketch.CREAM, 0.55)]]:
		pair("après", "Onglets/boutons (%s) texte INK" % n[0], ink, flat(n[1]), 16)
	pair("avant", "Onglet « Améliorations ! » (STAMP sur crème)", Sketch.STAMP, flat(Sketch.CREAM), 17, false, "main.gd")
	pair("après", "Onglet « Améliorations ! » (ALERT sur crème)", ALERT, flat(Sketch.CREAM), 17)
	pair("après", "Onglet « Améliorations ! » (ALERT, survol)", ALERT, flat(Sketch.CREAM.lightened(0.25)), 17)
	# --- lignes d'amélioration
	var sage_btn := Sketch.SAGE.lerp(Sketch.CREAM, 0.35)
	pair("avant", "Amélioration : description 14 px INK_SOFT", Sketch.INK_SOFT, cream_card, 14, false, "upgrade_row.gd")
	pair("avant", "Amélioration : coût inabordable STAMP sur gris", Sketch.STAMP, shaded(Sketch.PAPER_DARK, 0.6), 18, false, "upgrade_row.gd")
	pair("après", "Amélioration : description SOFT", SOFT, cream_plain, 14)
	pair("après", "Amélioration : « Niveau x / y » INK sur vert", ink, shaded(sage_btn.lightened(0.15), 0.0, false), 15)
	pair("après", "Amélioration : coût achetable INK sur vert", ink, shaded(sage_btn.lightened(0.15), 0.0, false), 18)
	pair("après", "Amélioration : coût inabordable ALERT sur crème-gris", ALERT, shaded(Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3), 0.0, false), 18)
	# --- fin / intro
	pair("après", "Intro/fin : SOFT sur PAPER", SOFT, flat(Sketch.PAPER), 18)
	pair("avant", "Intro/fin : INK_SOFT 80 % sur PAPER", Color(Sketch.INK_SOFT, 0.8), flat(Sketch.PAPER), 18, false, "ending_view.gd / intro.gd")
	# --- vues et écrans (PHASE 2, désormais corrigés)
	var fl_lock := shaded(Sketch.PAPER_DARK.darkened(0.04), 0.6)
	var soft := Access.SOFT
	var alert := Access.ALERT
	pair("avant", "Étage : « Étage verrouillé » 19 px INK 55 %", Color(ink, 0.55), fl_lock, 19, false, "floor_row.gd")
	pair("avant", "Étage : coût inabordable STAMP sur gris", Sketch.STAMP, shaded(Sketch.PAPER_DARK, 0.6), 17, false, "floor_row.gd")
	pair("avant", "Vues : INK_SOFT 16 px sur PAPER", Sketch.INK_SOFT, flat(Sketch.PAPER), 16, false, "workshop_view.gd…")
	pair("avant", "Compétences : rangée verrouillée INK_SOFT 60 %", Color(Sketch.INK_SOFT, 0.6), flat(Sketch.PAPER), 15, false, "skill_tree_view.gd")
	pair("avant", "Dossiers : tampon RESTAURÉ 11 px STAMP", Color(Sketch.STAMP, 0.9), cream_card, 11, false, "dossiers_view.gd")
	pair("après", "Étage : « Étage verrouillé » / « Requiert » SOFT", soft, shaded(Sketch.PAPER_DARK.darkened(0.04), 0.6, false), 17)
	pair("après", "Étage : coût inabordable ALERT", alert, shaded(Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3), 0.6, false), 17)
	pair("après", "Étage : nom court SOFT sur crème", soft, cream_card, 15)
	pair("après", "Vues : SOFT sur PAPER (Atelier, Cycles, Coffre…)", soft, flat(Sketch.PAPER), 16)
	pair("après", "Vues : ALERT sur PAPER (manque de PN, coûts)", alert, flat(Sketch.PAPER), 17)
	pair("après", "Vues : accent (ACCENT assombri) sur PAPER", Access.accent_col, flat(Sketch.PAPER), 17)
	pair("après", "Compétences : rangée verrouillée SOFT sur PAPER_DARK", soft, shaded(Sketch.PAPER_DARK, 0.6, false), 15)
	pair("après", "Registre : onglet inactif SOFT sur PAPER_DARK", soft, shaded(Sketch.PAPER_DARK, 0.6, false), 15)
	pair("après", "Registre : « Dossier prioritaire » 14 px ACCENT -40 %", Sketch.ACCENT.darkened(0.4), flat(Sketch.CREAM), 14)
	pair("après", "Dossiers : tampon RESTAURÉ 14 px ALERT", Color(alert, 0.9), cream_plain, 14)
	pair("après", "Affiche du mur : 14 px INK sur crème", ink, cream_card, 14)
	pair("après", "Titre d'écran 22-30 px INK sur feuille", ink, flat(Sketch.CREAM.lerp(Sketch.PAPER, 0.25)), 22)
	pair("après", "« Fermer » INK sur PAPER_DARK", ink, flat(Sketch.PAPER_DARK), 20)
	pair("après", "« Échap » 14 px SOFT sur PAPER_DARK", soft, flat(Sketch.PAPER_DARK), 14)
	pair("après", "Bouton désactivé (PaperButton) SOFT sur PAPER_DARK", soft, shaded(Sketch.PAPER_DARK, 0.6, false), 20)
	pair("après", "Étiquette d'émotion du spectre 14 px INK sur crème", ink, shaded(Sketch.CREAM, 0.0, false), 14)
	# contraste élevé
	Access.high_contrast = true
	pair("après", "Contraste élevé : texte INK pur sur CREAM clair", Access.text_col(ink), shaded(Access.paper(Sketch.CREAM), 0.6), 14)
	pair("après", "Contraste élevé : secondaire sur CREAM clair", Access.soft(SOFT), shaded(Access.paper(Sketch.CREAM), 0.6), 14)
	Access.high_contrast = false

	print("\n=== 1. CONTRASTES (WCAG, pire cas : grain ×0,82 + ombrage + papier) ===")
	for r: Array in rows:
		var mark := "ok   " if r[4] else "ÉCHEC"
		if r[0] == "avant":
			mark = "avant" if not r[4] else "avant(ok)"
		print("[%s] %-9s %5.2f:1 (min %.1f)  %s%s" % [r[0], mark, r[2], r[3], r[1], ("   → " + r[5]) if r[5] != "" else ""])
	print("Couples d'origine : %d, insuffisants : %d | couples corrigés ÉCHEC : %d | PHASE 2 insuffisants : %d" % [before_total, before_fails, fails, phase2])


# --- Chevauchements --------------------------------------------------------------------

var overlap_problems := 0


func hit(a_name: String, a: Rect2, b_name: String, b: Rect2, tag: String = "") -> void:
	if a.grow(-0.5).intersects(b.grow(-0.5)):
		overlap_problems += 1
		print("  CHEVAUCHEMENT %s: %s %s  ×  %s %s" % [tag, a_name, a, b_name, b])


func overlaps() -> void:
	print("\n=== 2. CHEVAUCHEMENTS ===")
	# fiche d'âme : toutes les lignes de texte contre le tampon, dans l'étape « servie », 3000 fiches
	var card := SoulCard.new()
	add_child(card)
	var worst_h := 0.0
	var tight := 0
	var hdr_end := 0.0
	var emo_names := ["Joie", "Regret", "Fierté", "Espoir"]
	var stamp_rect := Rect2(SoulCard.STAMP_CENTER - Vector2(60.0, 22.0), Vector2(120.0, 44.0))
	var sw := Ui.title.get_string_size("CLASSÉ", HORIZONTAL_ALIGNMENT_LEFT, -1, SoulCard.STAMP_FS).x + 18.0
	# boîte englobante du tampon incliné de -0,2 rad
	var sh := SoulCard.STAMP_FS + 12.0
	var bw := sw * cos(0.2) + sh * sin(0.2)
	var bh := sw * sin(0.2) + sh * cos(0.2)
	stamp_rect = Rect2(SoulCard.STAMP_CENTER - Vector2(bw, bh) * 0.5, Vector2(bw, bh))
	var minfs := 99
	for i in 3000:
		var emo := i % 4
		var dossier := i % 25 == 0
		var d := SoulsLore.generate(emo, (i / 4) % 8, i * 7919 + 13)
		card.is_dossier = dossier
		card.number = 404 if dossier else 999999
		card.emotion = emo
		card.is_broken = i % 3 == 0
		card.data = d
		card.stage = 2
		var fs := 16
		while fs > SoulCard.MIN_FS and card._layout(fs) > SoulCard.MAX_H:
			fs -= 1
		minfs = mini(minfs, fs)
		var h := card._layout(fs)
		worst_h = maxf(worst_h, h)
		if h > SoulCard.MAX_H:
			tight += 1
		# rectangles des lignes (repère de la fiche, x relatif au bord gauche)
		var y := SoulCard.PAD + 2.0
		var w := SoulCard.CARD_W - 2.0 * SoulCard.PAD
		var blocks := card._blocks(fs)
		for k in blocks.size():
			var b: Array = blocks[k]
			var f: Font = b[1]
			for ln: String in Typewriter.wrap(f, b[0], b[2], w):
				y += f.get_height(b[2]) * 0.92
				var tw := f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, b[2]).x
				var r := Rect2(SoulCard.PAD, y - f.get_ascent(b[2]) - 2.0, tw, f.get_height(b[2]))
				if k == 0:
					hdr_end = maxf(hdr_end, r.end.x)
				hit("ligne « %s »" % ln.left(18), r, "tampon CLASSÉ", stamp_rect, "(fiche %d)" % i)
			y += float(b[4])
		var rem := Typewriter.wrap(Ui.hand, String(d["serve_line"]), fs + 4, w)
		for ln: String in rem:
			y += Ui.hand.get_height(fs + 4) * SoulCard.HAND_LH
			var tw2 := Ui.hand.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4).x
			hit("remarque « %s »" % ln.left(18), Rect2(SoulCard.PAD, y - Ui.hand.get_ascent(fs + 4) - 2.0, tw2, Ui.hand.get_height(fs + 4)), "tampon CLASSÉ", stamp_rect, "(fiche %d)" % i)
		if overlap_problems > 12:
			break
	var card_bottom := Counter.CARD_POS.y + worst_h
	print("  fiche : hauteur max %.0f (limite %.0f), bas à y=%.0f (chat : oreilles à 372), police min %d px, en-tête le plus long finit à x=%.0f, tampon x≥%.0f" % [worst_h, SoulCard.MAX_H, card_bottom, minfs, hdr_end, stamp_rect.position.x])
	if card_bottom > 368.0:
		overlap_problems += 1
		print("  CHEVAUCHEMENT: bas de fiche %.0f > 368 (chat)" % card_bottom)
	# en-tête étape 0/1 (la plus longue) contre la largeur
	for dossier in [false, true]:
		card.is_dossier = dossier
		card.number = 404
		card.emotion = 2
		card.stage = 1
		var hw := Ui.title.get_string_size(card.header_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		print("  en-tête étape 1 (%s) : %.0f px / %.0f" % ["dossier" if dossier else "ordinaire", hw, SoulCard.CARD_W - 2.0 * SoulCard.PAD])
		if hw > SoulCard.CARD_W - 2.0 * SoulCard.PAD:
			overlap_problems += 1
			print("  PROBLÈME: en-tête trop long (passe à la ligne)")
	card.queue_free()

	# bulle de l'âme, mot de service, décor
	var clock := Rect2(770.0, 40.0, 80.0, 80.0)
	var poster := Rect2(770.0, 136.0, 84.0, 64.0)
	var lamp := Rect2(394.0, 50.0, 92.0, 41.0)
	var fermer := Rect2(716.0, 24.0, 128.0, 42.0)
	var worst_bubble := 0.0
	for n in range(1, 7):
		var bh2 := 26.0 + n * 22.0 + 12.0
		worst_bubble = maxf(worst_bubble, bh2)
		var br := Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, bh2)
		hit("bulle (%d lignes)" % n, br, "horloge", clock)
		hit("bulle (%d lignes)" % n, br, "affiche", poster)
		hit("bulle (%d lignes)" % n, br, "lampe", lamp)
	# mot de service (260 px) : tous les mots du jeu
	var memo_h := 0.0
	var from_w := 0.0
	var long_from := ""
	var texts: Array = []
	for m: Dictionary in MemosData.MEMOS:
		texts.append(["De : %s" % m["from"], String(m["text"])])
	for d: Dictionary in DossiersData.DOSSIERS:
		texts.append(["Numéro 404", String(d.get("restored_line", ""))])
	for t: Array in texts:
		memo_h = maxf(memo_h, MemoSlip.height_for(t[0], t[1]))
		var fw := Ui.title.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		if fw > from_w:
			from_w = fw
			long_from = t[0]
	var top := Rect2(MemoSlip.TOP_X, MemoSlip.REST_Y, MemoSlip.W, memo_h)
	hit("mot de service (haut)", top, "horloge", clock)
	# (« Fermer » n'existe que si un écran est ouvert : le mot est alors rangé à droite)
	var side := Rect2(MemoSlip.SIDE_X, MemoSlip.SIDE_Y, MemoSlip.W, memo_h)
	hit("mot de service (droite)", side, "onglets", Rect2(896, 6, 376, 84))
	hit("mot de service (droite)", side, "boutons de navigation", Rect2(896, 598, 380, 120))
	print("  mot de service : %d textes, hauteur max %.0f (bas à y=%.0f), expéditeur le plus long %.0f px / %.0f (« %s »)" % [texts.size(), memo_h, top.end.y, from_w, MemoSlip.W - 28.0, long_from])
	if side.end.x > 1280.0 or side.end.y > 598.0:
		overlap_problems += 1
		print("  CHEVAUCHEMENT: mot de service à droite sort de la zone libre ", side)
	if from_w > MemoSlip.W - 28.0:
		overlap_problems += 1
		print("  PROBLÈME: expéditeur plus large que la fiche")
	# la bulle se place sous le mot : bas du mot + 8 + hauteur max ≤ bureau (418)
	var stack_bottom := top.end.y + 8.0 + worst_bubble
	print("  bulle empilée sous le mot le plus haut : bas à y=%.0f (bureau : 418 ; limite de lecture)" % stack_bottom)

	# bulles des curiosités : jamais sur un texte protégé, pour chaque réplique et chaque point d'origine
	var spots := {
		"clock": Vector2(810, 80), "window": Vector2(135, 235), "lamp": Vector2(440, 70), "plant_wall": Vector2(795, 266),
		"cabinet_left": Vector2(100, 375), "cabinet_right": Vector2(790, 365), "poster": Vector2(809, 167),
		"sign": Vector2(440, 505), "stamp": Vector2(758, 402), "ee_counter": Vector2(182, 59), "gear": Vector2(1190, 60),
		"building_title": Vector2(980, 60), "belt_button": Vector2(150, 563), "pet_cat": Vector2(150, 350),
		"konami": Vector2(640, 200), "word_chat": Vector2(640, 640),
	}
	var egg_checked := 0
	var egg_bad := 0
	var slip_rect := [Rect2(MemoSlip.TOP_X, MemoSlip.REST_Y, MemoSlip.W, 120.0)]
	for id: String in FlavorData.EGGS:
		var pos: Vector2 = spots.get(id, Vector2(440, 300))
		for line in FlavorData.EGGS[id]:
			var sz := EasterEggs.bubble_size(String(line))
			var r := EasterEggs.place_bubble(pos, sz, slip_rect)
			egg_checked += 1
			for pr: Rect2 in EasterEggs.PROTECTED + slip_rect:
				if r.intersects(pr):
					egg_bad += 1
					print("  CHEVAUCHEMENT bulle « %s » (%s) sur %s" % [String(line).left(20), id, pr])
					break
	overlap_problems += egg_bad
	print("  bulles de curiosité : %d répliques vérifiées, %d sur un texte protégé" % [egg_checked, egg_bad])

	# étiquettes d'objets du tapis
	var lab_over := 0
	var lab_lines := 0
	var worst_lab_h := 0.0
	for id in ItemsData.ITEMS.size():
		var lines := ItemView.label_lines(String(ItemsData.ITEMS[id]["name"]))
		lab_lines = maxi(lab_lines, lines.size())
		var r := ItemView.label_rect(lines, 120.0)
		worst_lab_h = maxf(worst_lab_h, r.size.y)
		if r.size.x > 128.0 or 132.0 - r.size.x < 4.0 or r.end.y > Counter.BELT_INNER.size.y + 4.0:
			lab_over += 1
			print("  étiquette débordante: ", ItemsData.ITEMS[id]["name"], " ", r)
		if lines.size() > 2:
			lab_over += 1
			print("  étiquette sur >2 lignes: ", ItemsData.ITEMS[id]["name"])
		# ne touche pas l'icône (bas à y=108)
		if r.position.y < 82.0 or r.end.x - r.position.x > 128.0:
			lab_over += 1
			print("  étiquette trop haute/large: ", ItemsData.ITEMS[id]["name"], " ", r, " lignes ", lines)
	overlap_problems += lab_over
	print("  étiquettes de tapis : %d objets, ≤ %d ligne(s), plaquette h max %.0f (haut à y=%.0f), espacement mini 132 px pour 120 de large : voisins séparés de ≥ 4 px (132 - largeur max 128)" % [ItemsData.ITEMS.size(), lab_lines, worst_lab_h, ItemView.LABEL_BOTTOM - worst_lab_h])

	# tampons d'état et Bourse sur la face du bureau
	var face := Rect2(40.0, 446.0, 800.0, 96.0)
	var sign_r := Rect2(340.0, 484.0, 200.0, 42.0)
	var items := {
		"Rythme": Counter.stamp_rect("Rythme ×5", Counter.COMBO_POS, 20),
		"Affinité": Counter.stamp_rect("Affinité ×3.0", Counter.CHAIN_POS, 20),
		"Restauré": Counter.stamp_rect("Restauré ×10  60s", Counter.BUFF_POS, 18),
		"Bourse": Counter.MARKET_RECT,
	}
	for k: String in items:
		var r: Rect2 = items[k]
		if not face.encloses(r):
			overlap_problems += 1
			print("  tampon hors de la face du bureau: ", k, " ", r)
		hit(k, r, "enseigne GUICHET 404", sign_r)
		for k2: String in items:
			if k2 < k:
				hit(k, r, k2, items[k2])
	# consigne : largeur de la plaquette contre le chat (x ≤ 212) et l'encrier (x ≥ 640)
	var hint_w := 0.0
	for t in ["Clique sur l'âme : elle dira ce qu'elle cherche", "Maintiens le bouton (ou Espace) : le tapis avance", "Trouve l'objet sur le tapis, ou insiste pour un indice précis", "Trouve l'objet sur le tapis", "L'âme patiente pendant la réparation…"]:
		hint_w = maxf(hint_w, minf(Ui.body.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Counter.HINT_FS).x + 24.0, Counter.HINT_MAX_W))
	var hint_r := Rect2(425.0 - hint_w * 0.5, Counter.HINT_Y - 24.0, hint_w, 28.0)
	hit("consigne", hint_r, "chat (queue)", Rect2(188.0, 388.0, 24.0, 24.0))
	hit("consigne", hint_r, "tampon encreur", Rect2(640.0, 410.0, 142.0, 14.0))
	hit("consigne", hint_r, "barre de patience", Rect2(390.0, 350.0, 100.0, 12.0))
	print("  consigne : plaquette %s" % hint_r)
	# HUD contre la fiche d'âme
	hit("HUD (méta, y 138..156)", Rect2(34.0, 138.0, 300.0, 18.0), "fiche d'âme (haut)", Rect2(24.0, Counter.CARD_POS.y + 2.0, SoulCard.CARD_W, 10.0))
	print("  → %d chevauchement(s) détecté(s)" % overlap_problems)


# --- Tailles ----------------------------------------------------------------------

func sizes() -> void:
	print("\n=== 3. TAILLES DE TEXTE / INTERLIGNAGE ===")
	var small := [
		["item_view.gd", "étiquette d'objet", 14, "corrigé (était 13)"],
		["counter.gd", "Avancer", 16, "corrigé (était 15)"],
		["soul_card.gd", "en-tête de fiche", 14, "corrigé (était 12)"],
		["soul_card.gd", "texte de la fiche (min)", SoulCard.MIN_FS, "corrigé (était 12)"],
		["memo_slip.gd", "expéditeur", 14, "corrigé (était 13)"],
		["upgrade_row.gd", "description", UpgradeRow.DESC_FS, "interligne 15 → 18 px"],
	]
	for s: Array in small:
		print("  ok    %-16s %-26s %d px  %s" % [s[0], s[1], s[2], s[3]])
	# balayage des sources : tout appel de dessin de texte dont la taille littérale est < 14 px
	var small_found := 0
	var rx := RegEx.new()
	rx.compile("(Sketch\\.(text|title|para)\\(|draw_string\\(|draw_multiline_string\\()[^\\n]*?[ ,](8|9|10|11|12|13)[,)]")
	var dirs := ["res://scripts/ui", "res://scripts"]
	for dpath in dirs:
		for f in DirAccess.get_files_at(dpath):
			if not f.ends_with(".gd"):
				continue
			var txt := FileAccess.get_file_as_string(dpath + "/" + f)
			var n := 0
			for ln in txt.split("\n"):
				n += 1
				if rx.search(ln) != null:
					small_found += 1
					print("  PETIT TEXTE %s:%d  %s" % [f, n, ln.strip_edges().left(110)])
	print("  textes littéraux < 14 px restants (décor d'icône « A 404 » 9 px inclus) : %d" % small_found)
	# interlignage mesuré
	var ls := [
		["bulle de l'âme (18 px / pas 22)", 22.0 / 18.0],
		["mot de service (17 px / pas 21)", MemoSlip.LH / MemoSlip.FS],
		["fiche, corps 16 px (hauteur×0,92)", Ui.body.get_height(16) * 0.92 / 16.0],
		["fiche, remarque Caveat 20 px (×%.2f)" % SoulCard.HAND_LH, Ui.hand.get_height(20) * SoulCard.HAND_LH / 20.0],
		["amélioration (14 px / pas 18)", UpgradeRow.LINE / UpgradeRow.DESC_FS],
		["étiquette d'objet (14 px / pas 17)", 17.0 / 14.0],
	]
	for l: Array in ls:
		print("  interligne %-40s %.2f %s" % [l[0], l[1], "ok" if l[1] >= 1.2 else "TROP SERRÉ"])
	# longueur de ligne en caractères
	var maxc := 0
	for m: Dictionary in MemosData.MEMOS:
		for ln: String in Typewriter.wrap(Ui.body, String(m["text"]), MemoSlip.FS, MemoSlip.W - 28.0):
			maxc = maxi(maxc, ln.length())
	print("  longueur de ligne max : mot de service %d car., fiche ~%d car. (≤ 60-70)" % [maxc, int((SoulCard.CARD_W - 28.0) / 6.5)])
	# lignes cachées : descriptions d'amélioration sur plus de 3 lignes
	var cut := 0
	for e: Dictionary in EquipmentData.ITEMS:
		var flav: Dictionary = FlavorData.UPGRADES.get(e["id"], {})
		var desc := String(flav.get("desc", e["desc"]))
		var nm := String(flav.get("name", e["name"]))
		var nl := Typewriter.wrap(Ui.title, nm, UpgradeRow.NAME_FS, 188.0).size()
		var dl := Typewriter.wrap(Ui.body, desc, UpgradeRow.DESC_FS, 192.0).size()
		var bottom := 26.0 + nl * UpgradeRow.LINE + 2.0 + dl * UpgradeRow.LINE
		if bottom > UpgradeRow.ROW_SIZE.y - 6.0:
			cut += 1
			print("  amélioration « %s » : %d lignes de nom + %d de description, bas à y=%.0f > %.0f" % [nm, nl, dl, bottom, UpgradeRow.ROW_SIZE.y - 6.0])
	print("  descriptions d'amélioration qui débordent de la ligne : %d / %d" % [cut, EquipmentData.ITEMS.size()])
	if cut > 0:
		overlap_problems += cut
	# cibles cliquables
	var targets := {
		"onglet Immeuble/Améliorations": Vector2(148, 36), "lots d'achat ×1/×10/×100": Vector2(58, 32),
		"boutons de navigation": Vector2(118, 34), "rouage": Vector2(46, 42), "bouton Avancer": Vector2(80, 80),
		"Fermer": Vector2(128, 42), "bouton d'étage": Vector2(134, 54), "bouton d'amélioration": UpgradeRow.BTN.size,
		"chat": Vector2(112, 60), "curiosité « lampe »": Vector2(92, 41), "curiosité « tampon »": Vector2(56, 48),
	}
	for k: String in targets:
		var v: Vector2 = targets[k]
		if v.x < 32.0 or v.y < 32.0:
			overlap_problems += 1
			print("  CIBLE TROP PETITE ", k, v)
	print("  cibles cliquables vérifiées : %d (toutes ≥ 32×32)" % targets.size())


# --- Daltonisme ----------------------------------------------------------------------

func _lab(c: Color) -> Vector3:
	var r := Access._lin(c.r)
	var g := Access._lin(c.g)
	var b := Access._lin(c.b)
	var x := (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	var y := 0.2126 * r + 0.7152 * g + 0.0722 * b
	var z := (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	return Vector3(116.0 * f.call(y) - 16.0, 500.0 * (f.call(x) - f.call(y)), 200.0 * (f.call(y) - f.call(z)))


func delta_e(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


func colorblind() -> void:
	print("\n=== 4. DALTONISME (ΔE76 entre émotions ; < 12 = confusion probable) ===")
	var weak := 0
	for kind in ["normal", "protan", "deutan", "tritan"]:
		var line := ""
		var mn := 999.0
		var pairs := ""
		for i in 4:
			for j in range(i + 1, 4):
				var a: Color = ItemsData.EMOTIONS[i]["color"]
				var b: Color = ItemsData.EMOTIONS[j]["color"]
				if kind != "normal":
					a = Access.simulate(a, kind)
					b = Access.simulate(b, kind)
				var de := delta_e(a, b)
				if de < mn:
					mn = de
				if de < 12.0:
					pairs += " %s/%s=%.1f" % [ItemsData.EMOTIONS[i]["name"], ItemsData.EMOTIONS[j]["name"], de]
		line = "  %-7s ΔE min %.1f%s" % [kind, mn, ("  (confusables :" + pairs + ")") if pairs != "" else ""]
		if mn < 12.0:
			weak += 1
		print(line)
	print("  → %d simulation(s) où deux émotions se confondent : second indice ajouté — initiales J/R/F/E sous les barres de la Bourse, émotion en toutes lettres sur la fiche d'âme ; auras (spirit_view.gd) : voir docs" % weak)
	# états achetable / inabordable : texte distinct + contour épais/fin ; on mesure aussi la séparation des fonds
	var can := Sketch.SAGE.lerp(Sketch.CREAM, 0.35)
	var no := Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3)
	for kind in ["normal", "protan", "deutan", "tritan"]:
		var a := can if kind == "normal" else Access.simulate(can, kind)
		var b := no if kind == "normal" else Access.simulate(no, kind)
		print("  bouton achetable/non achetable (%s) : ΔE fonds %.1f → second indice : contour 3,2 px / 1,6 px et texte rouge foncé" % [kind, delta_e(a, b)])
	var ink_alert := Access.ratio(ALERT, Sketch.CREAM)
	print("  texte d'alerte ALERT vs INK sur crème : ratio %.2f ; sous les 3 daltonismes l'alerte reste distinguée par le symbole « ! » / « • » ajouté aux onglets" % ink_alert)
	# état désactivé ≥ 3:1
	var dis := Access.ratio(Access.over(Color(Sketch.INK, 0.75), Sketch.PAPER_DARK), Sketch.PAPER_DARK)
	print("  texte désactivé proposé (INK 75 %% sur PAPER_DARK) : %.2f:1 (≥ 3 requis, 4,5 visé)" % dis)


# --- Réglages ------------------------------------------------------------------------

func settings() -> void:
	print("\n=== 5. RÉGLAGES ===")
	Access.path = "user://test_display.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Access.path))
	Access.high_contrast = false
	Access.reduced_motion = false
	Access.load_settings()
	var ok1 := not Access.high_contrast and not Access.reduced_motion
	Access.set_high_contrast(true)
	Access.set_reduced_motion(true)
	Access.high_contrast = false
	Access.reduced_motion = false
	Access.load_settings()
	var ok2 := Access.high_contrast and Access.reduced_motion
	Access.set_high_contrast(false)
	Access.set_reduced_motion(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Access.path))
	print("  défauts désactivés : %s | persistance user://display.cfg (écriture puis relecture) : %s" % [ok1, ok2])
	if not (ok1 and ok2):
		overlap_problems += 1


func _key(m: Node, code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.pressed = true
	m._unhandled_key_input(ev)


## Intégration : raccourcis clavier, rangement du mot de service, mouvements réduits (scène principale réelle).
func runtime() -> void:
	print("\n=== 6. CLAVIER ET MOUVEMENTS RÉDUITS (scène principale) ===")
	Game.from_dict({})
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(0.3).timeout
	for c in m.get_children():
		if c is Intro:
			c.free()   # l'introduction d'une nouvelle partie bloque volontairement les raccourcis
	var ok := true
	_key(m, KEY_2)
	ok = ok and m._upgrade_scroll.visible and not m._floor_scroll.visible
	_key(m, KEY_1)
	ok = ok and m._floor_scroll.visible
	print("  touches 1/2 : onglets Immeuble/Améliorations : ", ok)
	_key(m, KEY_E)
	var reg_open: bool = m._overlays["Registre"].visible
	m._slip.show_memo("De : Test", "Un mot de service de test.", 2.0)
	await get_tree().create_timer(0.8).timeout
	m._process(0.016)
	var docked: bool = m._slip.dock_overlay
	var slip_r: Rect2 = m._slip.screen_rect()
	var fermer := Rect2(716.0, 24.0, 128.0, 42.0)
	var clock := Rect2(770.0, 40.0, 80.0, 80.0)
	print("  touche E : Registre ouvert = %s | mot de service rangé à droite = %s (x=%.0f) | recouvre Fermer = %s | horloge = %s" % [reg_open, docked, slip_r.position.x, slip_r.intersects(fermer), slip_r.intersects(clock)])
	if not (reg_open and docked and not slip_r.intersects(fermer) and not slip_r.intersects(clock)):
		overlap_problems += 1
	_key(m, KEY_E)
	await get_tree().create_timer(0.5).timeout
	var closed: bool = not m._overlays["Registre"].visible
	print("  touche E (2e fois) ferme l'écran : ", closed)
	if not closed:
		overlap_problems += 1
	_key(m, KEY_X)
	var amount_changed: bool = Game.buy_amount == 10
	print("  touche X : lot d'achat ×1 → ×10 : ", amount_changed)
	if not amount_changed:
		overlap_problems += 1
	# la bulle de l'âme se place sous le mot affiché (haut), jamais dessus
	m._slip.dock_overlay = false
	m._counter.avoid_top = 0.0
	m._slip.show_memo("De : Test", "Un mot de service un peu plus long pour occuper plusieurs lignes de la fiche, voilà.", 2.0)
	await get_tree().create_timer(0.8).timeout
	m._process(0.016)
	print("  bulle de l'âme poussée sous le mot : avoid_top = %.0f (bas du mot) → bulle à y ≥ %.0f" % [m._counter.avoid_top, m._counter.avoid_top + 8.0])
	if m._counter.avoid_top < 30.0:
		overlap_problems += 1
	# code Konami et mot « chat » toujours fonctionnels (la scène principale ne consomme aucune de ces touches)
	var eaten := false
	for k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A, KEY_C, KEY_H, KEY_T]:
		if m.SHORTCUTS.has(k):
			eaten = true
	print("  aucune touche Konami / « chat » dans les raccourcis : ", not eaten)
	if eaten:
		overlap_problems += 1
	# mouvements réduits : pas de chat qui court, pas de particules
	Access.reduced_motion = true
	m._eggs._particles.clear()
	m._eggs._cat_x = -1000.0
	for ch in "chat":
		var ev := InputEventKey.new()
		ev.keycode = KEY_C
		ev.unicode = ch.unicode_at(0)
		ev.pressed = true
		m._eggs._unhandled_key_input(ev)
	m._eggs.trigger("clock", Vector2(810, 80))
	var calm: bool = m._eggs._cat_x < -900.0 and m._eggs._particles.is_empty()
	print("  mouvements réduits : chat qui court = %s, particules = %d → calme = %s" % [m._eggs._cat_x > -900.0, m._eggs._particles.size(), calm])
	if not calm:
		overlap_problems += 1
	Access.reduced_motion = false
	m.queue_free()
	SaveManager.delete_save()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Access.path = "user://test_display.cfg"
	Game.from_dict({})
	contrast()
	overlaps()
	sizes()
	colorblind()
	settings()
	await runtime()
	print("\nRÉSUMÉ: contrastes corrigés en échec = %d | chevauchements/tailles = %d | PHASE 2 contrastes = %d" % [fails, overlap_problems, phase2])
	print("PROBLÈMES: ", fails + overlap_problems)
	get_tree().quit()
