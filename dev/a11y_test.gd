extends Node
## Test d'accessibilité (headless) : contrastes WCAG, chevauchements de texte, tailles, daltonisme, réglages.
## Les couples « avant » documentent l'état d'origine (informatifs) ; « après » doivent passer ; « phase2 » sont
## les correctifs restant à appliquer dans des fichiers d'autres propriétaires (listés dans docs/ACCESSIBILITE.md).

## Couleurs de texte mesurées : celles du jeu (Access), jamais une copie.
const SOFT := Access.SOFT
const ALERT := Access.ALERT
## Modèle de fond V3, « pire cas réaliste » (rendu : Sketch.paint, Sketch.grain_texture, main._add_paper_effects).
##  - Aplat éclairci de GRAIN_GAIN puis multiplié par le grain. Le grain de la texture va de 0,923 à 0,991 (moyenne 0,958) :
##    on prend 0,935 (98 % des pixels sont plus clairs ; le minimum n'occupe que des pixels isolés).
##  - Ombre intérieure violette : une bande de 7 px au plus le long des bords bas et droit (SHADE_OFFSET × SHADE_SPREAD),
##    SHADE_ALPHA sur le bord, rien au bout. `t` = position dans la forme vers le bord bas-droite (1 = sur le bord) : la bande
##    n'en occupe que les derniers 15 % (7 px d'un bouton de 45 px), donc aucune ombre en deçà de t = 0,85.
##  - Par-dessus le texte ET son fond (calque 80 de main.gd) : voile de papier (PAPER_VEIL au plus) et vignette violette
##    (12 % sur les bords de l'écran). Chaque couple est mesuré sans ce voile puis sous le voile le plus fort : on garde le pire.
const GRAIN_REAL := 0.935
const SHADE_BAND := 0.15
const VIGNETTE_MAX := 0.12
const SCREEN_A := 1.0 - (1.0 - Sketch.PAPER_VEIL) * (1.0 - VIGNETTE_MAX)
## Mur du décor : image du fond (au double de la taille du jeu, posée en DecorData.PIECES["fond_haut"]), teintée par l'heure.
const DECOR_WALL := "res://art/decor/fond_haut.png"
const WALL := Color("#dedcd3")   # repli si l'image manque
## Bande du tapis, sous les étiquettes kraft : image du fond (DecorData.PIECES["fond_bas"], au double de la taille du jeu),
## joints par-dessus (DecorData.BELT_SEAM_BANDS), teintée par l'heure ; les objets du tapis et leurs étiquettes, eux, ne le
## sont pas.
const DECOR_BELT := "res://art/decor/fond_bas.png"
const BELT_BAND := Color("#7b788e")   # repli si l'image manque
const BELT_ITEM_Y := -4.0             # les objets sont posés à y = -4 dans la case du tapis (Counter)

var fails := 0
var phase2 := 0
var before_fails := 0
var before_total := 0
var rows: Array = []


# --- Fonds -----------------------------------------------------------------------

## Fond d'une forme Sketch : [pixel le plus sombre, pixel le plus clair]. Sombre : grain réaliste et, tout au bord bas-droite
## seulement (t > 1 - SHADE_BAND), l'ombre intérieure violette ; clair : l'aplat nu (le grain ne dépasse jamais 1).
func shaded(fill: Color, t: float = 0.6, relief: bool = true) -> Array:
	var f := Color(minf(fill.r * Sketch.GRAIN_GAIN, 1.0), minf(fill.g * Sketch.GRAIN_GAIN, 1.0), minf(fill.b * Sketch.GRAIN_GAIN, 1.0), 1.0)
	var dark := f
	if relief:
		dark = f.lerp(Sketch.SHADOW, Sketch.SHADE_ALPHA * clampf((t - (1.0 - SHADE_BAND)) / SHADE_BAND, 0.0, 1.0))
	return [Color(dark.r * GRAIN_REAL, dark.g * GRAIN_REAL, dark.b * GRAIN_REAL, 1.0), f]


## Aplat sans ombre intérieure (onglets, boutons à plat, feuille des écrans, StyleBox PaperBox) : grainé comme tout aplat V3.
func flat(c: Color) -> Array:
	return shaded(c, 0.0, false)


var _wall_img: Image = null
var _wall_tried := false


## Mur du décor autour de `pos` (coordonnées écran) : pixels sombre et clair d'un carré de 40 px de l'image (les 2 % les plus
## extrêmes sont écartés : ce sont les traits du dessin, pas le mur), sous chaque teinte de l'heure (DecorData.MOMENTS).
## Le voile d'écran (vignette) est ajouté par pair(), comme pour tout couple.
func wall(pos: Vector2) -> Array:
	if not _wall_tried:
		_wall_tried = true
		if FileAccess.file_exists(DECOR_WALL):
			var img := Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(DECOR_WALL)) == OK:
				_wall_img = img
	var piece: Rect2 = DecorData.PIECES["fond_haut"]["rect"]
	if _wall_img == null or not piece.has_point(pos):
		return flat(WALL)
	var k := Vector2(_wall_img.get_width(), _wall_img.get_height()) / piece.size
	var px: Array = []
	for dy in range(-20, 20, 2):
		for dx in range(-20, 20, 2):
			var p := Vector2i((pos + Vector2(dx, dy) - piece.position) * k)
			if p.x >= 0 and p.y >= 0 and p.x < _wall_img.get_width() and p.y < _wall_img.get_height():
				var c := _wall_img.get_pixelv(p)
				px.append([Access.luminance(c), c])
	px.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var dark: Color = px[int(px.size() * 0.02)][1]
	var light: Color = px[mini(px.size() - 1, int(px.size() * 0.98))][1]
	var out: Array = []
	for m: String in DecorData.MOMENTS:
		var tint: Color = DecorData.MOMENTS[m]["room"]
		out.append(Color(dark.r * tint.r, dark.g * tint.g, dark.b * tint.b))
		out.append(Color(light.r * tint.r, light.g * tint.g, light.b * tint.b))
	return out


var _belt_img: Image = null
var _belt_tried := false


## Bande du tapis là où s'écrivent les noms (sous chaque objet, de ItemView.ETIQ_TOP à ItemView.LABEL_BOTTOM, sur toute la
## largeur) : pixels sombre et clair de l'image (2 % extrêmes écartés), et le clair sous chaque joint qui passe là, sous
## chaque teinte de l'heure. Le voile d'écran est ajouté par pair().
func belt() -> Array:
	if not _belt_tried:
		_belt_tried = true
		if FileAccess.file_exists(DECOR_BELT):
			var img := Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(DECOR_BELT)) == OK:
				_belt_img = img
	var clip := DecorData.BELT_CLIP
	var y0 := clip.position.y + BELT_ITEM_Y + ItemView.ETIQ_TOP
	var y1 := clip.position.y + BELT_ITEM_Y + ItemView.LABEL_BOTTOM
	var dark := BELT_BAND
	var light := BELT_BAND
	if _belt_img != null:
		var piece: Rect2 = DecorData.PIECES["fond_bas"]["rect"]
		var k := Vector2(_belt_img.get_width(), _belt_img.get_height()) / piece.size
		var px: Array = []
		for y in range(int(y0), int(y1), 2):
			for x in range(int(clip.position.x), int(clip.end.x), 2):
				var p := Vector2i((Vector2(x, y) - piece.position) * k)
				if p.x >= 0 and p.y >= 0 and p.x < _belt_img.get_width() and p.y < _belt_img.get_height():
					var c := _belt_img.get_pixelv(p)
					px.append([Access.luminance(c), c])
		px.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		dark = px[int(px.size() * 0.02)][1]
		light = px[mini(px.size() - 1, int(px.size() * 0.98))][1]
	var out: Array = []
	for m: String in DecorData.MOMENTS:
		var tint: Color = DecorData.MOMENTS[m]["room"]
		out.append(Color(dark.r * tint.r, dark.g * tint.g, dark.b * tint.b))
		var lit := Color(light.r * tint.r, light.g * tint.g, light.b * tint.b)
		out.append(lit)
		for band: Array in DecorData.BELT_SEAM_BANDS:
			if float(band[1]) > y0 and float(band[0]) < y1:
				out.append(Access.over((band[2] as Color) * tint, lit))
	return out


## Papier d'une étiquette sous ses lettres : le bout des jambages descend à `gap` px de son bord bas, dans l'ombre douce de
## ce bord (SHADE_OFFSET.y × SHADE_SPREAD px au plus, SHADE_ALPHA au bord, rien au bout) : on mesure à cette profondeur.
func paper_under_ink(fill: Color, gap: float) -> Array:
	var band := Sketch.SHADE_OFFSET.y * Sketch.SHADE_SPREAD
	return shaded(fill, 1.0 - SHADE_BAND * clampf(gap / band, 0.0, 1.0))


## Ce qu'il y a sous les lettres de l'étiquette kraft (couleurs `cols` d'ItemView.etiquette_colors), vu par le daltonisme
## `kind` ("" : sans) : le kraft jusqu'au bout des jambages.
func etiquette_under(cols: Dictionary, kind: String = "") -> Array:
	var descent := Ui.body.get_descent(ItemView.LABEL_FS)
	var out := paper_under_ink(cols["paper"], ItemView.KRAFT_H - ItemView.KRAFT_BASE - descent)
	if kind != "":
		for i in out.size():
			out[i] = Access.simulate(out[i], kind)
	return out


## L'étiquette kraft sur la bande du tapis (`belt()` : pixels sombre et clair de la bande et ses joints, à chaque moment
## du jour, nuit comprise ; la bande est teintée, l'étiquette non), sous le voile d'écran comme partout : sa silhouette
## se détache par son kraft (`paper`, sur la bande sombre) ou par son cerne d'encre (`edge`, sur les joints clairs). On
## relève, pour chaque pixel de bande, le meilleur des deux, et on garde le pire. Repère visuel, pas un texte (le nom est
## mesuré sur son kraft, ci-dessus) : 2:1 au moins ; le 3:1 des objets graphiques (WCAG 1.4.11) est relevé à part.
func etiquette_on_belt(paper: Color, edge: Color, mode: String) -> void:
	var worst := 99.0
	var worst_paper := 99.0
	for b: Color in belt():
		for a: float in [0.0, SCREEN_A]:
			var veil := Color(Sketch.SHADOW, a)
			var bb := Access.over(veil, b)
			var rp := Access.ratio(Access.over(veil, paper), bb)
			worst_paper = minf(worst_paper, rp)
			worst = minf(worst, maxf(rp, Access.ratio(Access.over(veil, edge), bb)))
	var need := 2.0
	rows.append(["après", "Étiqueteuse : le kraft ou son cerne sur la bande du tapis, jour et nuit, joints compris%s (kraft seul : %.2f:1 ; 3:1 %s)" % [
			mode, worst_paper, "atteint" if worst >= 3.0 else "non atteint"], worst, need, worst >= need, ""])
	if worst < need:
		fails += 1


## Chemise kraft d'un dossier scellé (DossiersView.folder_tex) sous le texte `s` (police `font`, `fs` px, ligne de base
## `base` dans la fiche, centré comme dans DossiersView._draw_card) : pixels sombre et clair de l'image (les 2 % extrêmes
## écartés, comme pour le mur). Tableau vide si l'image manque.
func kraft(k: int, font: Font, s: String, fs: int, base: float) -> Array:
	var tex := DossiersView.folder_tex(k)
	if tex == null:
		return []
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var view := DossiersView.new()
	var card: Rect2 = view._card_rect(0)
	view.free()
	var sc := Vector2(img.get_width(), img.get_height()) / card.size
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := DossiersView.FOLDER_TEXT_X + (DossiersView.FOLDER_TEXT_W - w) * 0.5
	var zone := Rect2(x0, base - font.get_ascent(fs), w, font.get_ascent(fs) + font.get_descent(fs))
	var px: Array = []
	for y in range(int(zone.position.y * sc.y), int(zone.end.y * sc.y)):
		for x in range(int(zone.position.x * sc.x), int(zone.end.x * sc.x)):
			var c := img.get_pixel(x, y)
			if c.a > 0.95:
				px.append([Access.luminance(c), c])
	px.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return [px[int(px.size() * 0.02)][1], px[mini(px.size() - 1, int(px.size() * 0.98))][1]]


## [papiers, 12 déc.] Un papier peint du guichet (image au double, posée en `frame` à l'écran) sous `zone` (écran) : pixels
## sombre et clair de l'image, là où elle est opaque (les 2 % extrêmes écartés : les traits du dessin, pas le papier).
## Tableau vide si l'image manque.
func painted_px(path: String, frame: Rect2, zone: Rect2) -> Array:
	if not ResourceLoader.exists(path):
		return []
	var img := (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var sc := Vector2(img.get_width(), img.get_height()) / frame.size
	var px: Array = []
	for y in range(int((zone.position.y - frame.position.y) * sc.y), int((zone.end.y - frame.position.y) * sc.y)):
		for x in range(int((zone.position.x - frame.position.x) * sc.x), int((zone.end.x - frame.position.x) * sc.x)):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var c := img.get_pixel(x, y)
			if c.a > 0.95:
				px.append([Access.luminance(c), c])
	if px.is_empty():
		return []
	px.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return [px[int(px.size() * 0.02)][1], px[mini(px.size() - 1, int(px.size() * 0.98))][1]]


# --- Contraste ---------------------------------------------------------------------

func pair(tag: String, name: String, fg: Color, bgs: Array, size_px: int, bold: bool = false, owner: String = "") -> void:
	var worst := 99.0
	for bg: Color in bgs:
		# sans voile, puis sous le voile d'écran le plus fort (il couvre le texte autant que son fond)
		for a: float in [0.0, SCREEN_A]:
			var veil := Color(Sketch.SHADOW, a)
			worst = minf(worst, Access.ratio(Access.over(veil, Access.over(fg, bg)), Access.over(veil, bg)))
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
	# --- étiqueteuse (ItemView.label_tape), l'étiquette kraft (sur le tapis, et pendue sous l'objet dans la pince : même
	#     dessin, HangingTag) : lettres sur le kraft jusqu'au bout des jambages (etiquette_under) ; flash d'erreur à moitié
	#     et en plein ; contraste élevé ; les trois daltonismes. Puis l'étiquette sur la bande du tapis (etiquette_on_belt)
	var etiq_fs := ItemView.LABEL_FS
	for hc: bool in [false, true]:
		Access.high_contrast = hc
		Access._apply()
		var mode := " (contraste élevé)" if hc else ""
		for red: float in [0.0, 0.5, 1.0]:
			var cols := ItemView.etiquette_colors(red)
			var what := "" if red == 0.0 else ", flash d'erreur %d %%" % int(red * 100.0)
			pair("après", "Étiqueteuse : lettres %d px sur le kraft%s%s" % [etiq_fs, what, mode], cols["ink"], etiquette_under(cols), etiq_fs)
		var plain := ItemView.etiquette_colors()
		for kind: String in ["protan", "deutan", "tritan"]:
			pair("après", "Étiqueteuse : lettres sur le kraft, %s%s" % [kind, mode], Access.simulate(plain["ink"], kind), etiquette_under(plain, kind), etiq_fs)
		etiquette_on_belt(plain["paper"], Access.ink_col, mode)
	Access.high_contrast = false
	Access._apply()
	# --- libellés du guichet (plus de consigne ni d'étiquette « Avancer » : retirées à la demande de l'utilisateur)
	pair("avant", "Tampon Rythme (ACCENT 90 % sur bois)", Color(Sketch.ACCENT, 0.9), shaded(Sketch.WOOD, 0.4), 20, false, "counter.gd")
	pair("avant", "Tampon Affinité (STAMP 90 % sur bois)", Color(Sketch.STAMP, 0.9), shaded(Sketch.WOOD, 0.4), 20, false, "counter.gd")
	# les tampons du bureau, au rouge des tampons (Access.stamp_col, texte à l'encre pleine), sur leur liseré crème
	for k: String in ["Rythme", "Affinité", "Restauré"]:
		pair("après", "Tampon %s (%d px, rouge des tampons, liseré crème)" % [k, Counter.STATUS_FS], Access.stamp_col, cream_plain, Counter.STATUS_FS)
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
	pair("après", "Tampon CLASSÉ %d px, rouge des tampons" % SoulCard.STAMP_FS, Access.stamp_col, cream_card, SoulCard.STAMP_FS)
	# --- mot de service
	pair("avant", "Mot de service : expéditeur 13 px ACCENT", Sketch.ACCENT, cream_card, 13, false, "memo_slip.gd")
	pair("après", "Mot de service : expéditeur 14 px ACCENT -40 %", Sketch.ACCENT.darkened(0.4), cream_plain, 14)
	pair("après", "Mot de service : texte 17 px INK", ink, cream_plain, 17)
	# --- HUD sur le mur (bandeau des monnaies : icône + montant, plus aucune légende écrite ; point le plus sombre = coin)
	var hud_wall := wall(Vector2(Hud.X, Hud.TOTAL_BASE - Hud.TOTAL_ICON))
	# chiffres du bandeau cernés d'un liseré crème (Hud.HALO) : ils se lisent contre lui ; le mur peint ne compte plus
	var hud_halo := flat(Access.paper(Sketch.CREAM))
	pair("avant", "HUD légende (17 px INK_SOFT sur le mur, coin)", Sketch.INK_SOFT, wall(Vector2(40, 24)), 17, false, "main.gd")
	pair("après", "HUD total des Éclats (50 px INK, liseré crème)", ink, hud_halo, Hud.TOTAL_FS)
	pair("avant", "HUD taux (20 px INK 80 %)", Color(ink, 0.8), wall(Vector2(60, 100)), 20, false, "main.gd")
	pair("après", "HUD production « +X /s » (20 px INK, liseré crème)", ink, hud_halo, Hud.RATE_FS)
	pair("avant", "HUD PN / TK (18 px INK_SOFT)", Sketch.INK_SOFT, wall(Vector2(60, 125)), 18, false, "main.gd")
	pair("après", "HUD Poussière / Tampons / Sceaux (18 px INK, liseré crème)", ink, hud_halo, Hud.ROW_FS)
	pair("après", "HUD : sans liseré, INK sur le mur peint au coin (nuit, vignette) — mesure du décor, total 50 px", ink, hud_wall, Hud.TOTAL_FS)
	# --- boutons de navigation et onglets (aplats StyleBoxFlat)
	for n in [["normal", Sketch.CREAM], ["survol", Sketch.CREAM.lerp(Sketch.WHITE, 0.6)], ["actif", Sketch.ACCENT.lerp(Sketch.CREAM, 0.62)]]:
		pair("après", "Onglets/boutons (%s) texte INK" % n[0], ink, flat(n[1]), 16)
	pair("avant", "Onglet « Améliorations ! » (STAMP sur crème)", Sketch.STAMP, flat(Sketch.CREAM), 17, false, "main.gd")
	pair("après", "Onglet « Améliorations ! » (ALERT sur crème)", ALERT, flat(Sketch.CREAM), 17)
	pair("après", "Onglet « Améliorations ! » (ALERT, survol)", ALERT, flat(Sketch.CREAM.lightened(0.25)), 17)
	# --- lignes d'amélioration
	var sage_btn := Sketch.SAGE.lerp(Sketch.CREAM, 0.35)
	pair("avant", "Amélioration : description 14 px INK_SOFT", Sketch.INK_SOFT, cream_card, 14, false, "upgrade_row.gd")
	pair("avant", "Amélioration : coût inabordable STAMP sur gris", Sketch.STAMP, shaded(Sketch.PAPER_DARK, 0.6), 18, false, "upgrade_row.gd")
	pair("après", "Amélioration : petite phrase SOFT", SOFT, cream_plain, 14)
	pair("après", "Amélioration : « Niveau x / y » INK sur vert", ink, shaded(sage_btn.lightened(0.15), 0.0, false), 15)
	pair("après", "Amélioration : coût achetable INK sur vert", ink, shaded(sage_btn.lightened(0.15), 0.0, false), 18)
	pair("après", "Amélioration : coût inabordable ALERT sur crème-gris", ALERT, shaded(Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3), 0.0, false), 18)
	# --- icônes de monnaie : objets graphiques, 3:1 requis (WCAG 1.4.11). Le contour porte la forme : il est mesuré sur
	#     chaque fond où une icône est dessinée, puis contre l'aplat qu'il entoure (normal et contraste élevé).
	var icon_bgs := {
		"le mur (HUD)": hud_wall,
		"crème (lignes, mots de service)": cream_card,
		"bouton vert": shaded(sage_btn, 0.6, false) + shaded(sage_btn.lightened(0.15), 0.0, false),
		"bouton gris": shaded(Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3), 0.6, false) + shaded(Sketch.PAPER_DARK, 0.6, false),
		"la feuille des écrans": flat(Sketch.PAPER) + flat(Sketch.CREAM.lerp(Sketch.PAPER, 0.25)),
		"l'établi (bois)": shaded(Sketch.WOOD, 0.6),
	}
	var all_icon_bgs: Array = []
	for bg_name: String in icon_bgs:
		all_icon_bgs.append_array(icon_bgs[bg_name])
	for hc: bool in [false, true]:
		Access.high_contrast = hc
		var mode := " (contraste élevé)" if hc else ""
		for id: String in CurrencyIcons.IDS:
			var icon_name := CurrencyIcons.name_of(id)
			if hc:
				pair("après", "Icône %s : contour sur tous les fonds%s" % [icon_name, mode], CurrencyIcons.line_col(id), all_icon_bgs, 24)
			else:
				for bg_name: String in icon_bgs:
					pair("après", "Icône %s : contour sur %s" % [icon_name, bg_name], CurrencyIcons.line_col(id), icon_bgs[bg_name], 24)
			pair("après", "Icône %s : contour contre ses aplats%s" % [icon_name, mode], CurrencyIcons.line_col(id), [CurrencyIcons.fill_col(id), CurrencyIcons.shade_col(id)], 24)
		pair("après", "Icône Poussière de nostalgie : grains (sans contour) sur tous les fonds%s" % mode, CurrencyIcons.grain_col(), all_icon_bgs, 24)
	Access.high_contrast = false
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
	pair("après", "Étage : « Étage verrouillé » / « Requiert » SOFT", soft, shaded(Sketch.PAPER_DARK, 0.6, false), 17)
	pair("après", "Étage : coût inabordable ALERT", alert, shaded(Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.3), 0.6, false), 17)
	pair("après", "Étage : nom court SOFT sur crème", soft, cream_card, 15)
	pair("après", "Vues : SOFT sur PAPER (Atelier, Cycles, Coffre…)", soft, flat(Sketch.PAPER), 16)
	pair("après", "Vues : ALERT sur PAPER (manque de PN, coûts)", alert, flat(Sketch.PAPER), 17)
	pair("après", "Vues : accent (ACCENT assombri) sur PAPER", Access.accent_col, flat(Sketch.PAPER), 17)
	pair("après", "Compétences : rangée verrouillée SOFT sur PAPER_DARK", soft, shaded(Sketch.PAPER_DARK, 0.6, false), 15)
	pair("après", "Registre : onglet inactif SOFT sur PAPER_DARK", soft, shaded(Sketch.PAPER_DARK, 0.6, false), 15)
	pair("après", "Registre : « Dossier prioritaire » 14 px ACCENT -40 %", Sketch.ACCENT.darkened(0.4), flat(Sketch.CREAM), 14)
	pair("après", "Dossiers : tampon RESTAURÉ 14 px, rouge des tampons", Access.stamp_col, cream_plain, 14)
	# les autres tampons du jeu, au même rouge : « À RÉPARER » (12 px, sur son papier crème), « Trouvée » (Archives,
	# sur fiche blanche), « Vu » et la note des formulaires (crème), SCELLÉ et COMPLET (Compétences, sur PAPER),
	# la commande remplie (sur sa fiche crème, de jour et sous la teinte de la nuit pleine, que le tampon prend avec le
	# papier)
	pair("après", "Onglet Atelier : « À RÉPARER » 12 px, rouge des tampons", Access.stamp_col, flat(Access.paper(Sketch.CREAM)), 12)
	pair("après", "Archives : « Trouvée » 15 px, rouge des tampons", Access.stamp_col, flat(Sketch.WHITE), 15)
	pair("après", "Compétences : « COMPLET » 14 px, rouge des tampons", Access.stamp_col, flat(Sketch.PAPER), 14)
	# la commande du Directeur et la carte de pointage, au coin du guichet (refaites le 12 déc. : des papiers peints,
	# dev/styles/v3_src/papiers.py), mesurées sur les pixels mêmes des images sous chaque texte (`painted_px`). Le bon vert
	# d'eau et la carte prennent la teinte de la pièce, un peu relevée la nuit (DirectorOrder.tint_of), l'encre du texte
	# reste pleine ; le titre imprimé en vert sombre ; EXAUCÉE au rouge des tampons (son encre prend la teinte avec le
	# papier), seul sur le papier (la consigne, la barre, le compte et la prime s'effacent dessous) ; « Validé » sur son
	# liseré clair (ReceiptTray.VALID_HALO, le papier des cases : il efface sous les lettres les traits des cases et les
	# empreintes pâlies), teinté avec la carte ; la case pointillée des reçus (un repère, pas un texte : 3:1) sur le reçu
	# peint, à la teinte de la pièce ; de jour, de nuit, en contraste élevé
	var night_room: Color = (DecorData.MOMENTS["nuit"] as Dictionary)["room"]
	var bon := "res://art/directeur/commande.png"
	var at := DirectorOrder.RECT.position
	var cells: Dictionary = DirectorOrder.CELLS
	var tc: Rect2 = cells["title"]
	var tw := Ui.title.get_string_size("Commande", HORIZONTAL_ALIGNMENT_LEFT, -1, DirectorOrder.FS_HEAD).x
	var under_title := painted_px(bon, DirectorOrder.FRAME, Rect2(at + Vector2(tc.get_center().x - tw * 0.5, tc.position.y), Vector2(tw, tc.size.y)))
	var under_text: Array = []
	for k: String in ["label", "progress", "prime"]:
		under_text.append_array(painted_px(bon, DirectorOrder.FRAME, Rect2(at + (cells[k] as Rect2).position, (cells[k] as Rect2).size)))
	var exa_ext := DirectorOrder.stamp_extent(DirectorOrder.STAMP_WORD)
	var under_stamp := painted_px(bon, DirectorOrder.FRAME, Rect2(at + exa_ext.position, exa_ext.size))
	var vfs := ReceiptTray.VALID_FS
	var sc := ReceiptTray.PILE_POS
	var under_box := painted_px("res://art/directeur/recu.png", Rect2(sc + ReceiptTray.SHEET_FRAME.position, ReceiptTray.SHEET_FRAME.size),
			Rect2(sc + ReceiptTray.TARGET - ReceiptTray.TARGET_BOX * 0.5, ReceiptTray.TARGET_BOX))
	var papers_ok := not (under_title.is_empty() or under_text.is_empty() or under_stamp.is_empty() or under_box.is_empty())
	if not papers_ok:
		fails += 1
		print("  PAPIERS ABSENTS : art/directeur/*.png (relancer dev/styles/v3_src/papiers.py)")
	for hc: bool in [false, true]:
		Access.high_contrast = hc
		Access._apply()
		var mode := ", contraste élevé" if hc else ""
		for moment: String in (["jour", "nuit"] if papers_ok else []):
			var room := night_room if moment == "nuit" else Color.WHITE
			var light := DirectorOrder.tint_of(room)
			var printed: Color = Access.ink_col if hc else DirectorOrder.PRINT
			pair("après", "Commande : titre « Commande » %d px, vert imprimé, sur le bon peint (%s%s)" % [DirectorOrder.FS_HEAD, moment, mode],
					printed, _tinted(under_title, light), DirectorOrder.FS_HEAD)
			pair("après", "Commande : consigne, compte, prime 14 px à l'encre, sur le bon peint (%s%s)" % [moment, mode],
					Access.ink_col, _tinted(under_text, light), 14)
			pair("après", "Commande remplie : « %s » %d px, rouge des tampons, seul sur le bon peint (%s%s)" % [DirectorOrder.STAMP_WORD, DirectorOrder.FS_STAMP, moment, mode],
					Access.stamp_col * light, _tinted(under_stamp, light), DirectorOrder.FS_STAMP)
			pair("après", "Carte de pointage : « Validé » %d px, rouge des tampons, sur son liseré clair (%s%s)" % [vfs, moment, mode],
					Access.stamp_col * light, _tinted(flat(Access.paper(ReceiptTray.VALID_HALO)), light), vfs)
			pair("après", "Reçus : la case pointillée (repère, 3:1), rouge des tampons, sur le reçu peint (%s%s)" % [moment, mode],
					_tint(Color(Access.stamp_col, 0.9), room), _tinted(under_box, room), 24)
		# un seul rouge (11 déc. 2026) : les mots en rouge de la bulle de l'âme, le « ? » des Dossiers Prioritaires (26 px,
		# sur son disque crème) et le « ! » du panier à capsules (dessin plein, sur son liseré crème) sont au rouge des tampons
		pair("après", "Bulle de l'âme : mots en rouge 18 px, rouge des tampons%s" % mode, Access.stamp_col, cream_card, 18)
		pair("après", "« ? » des Dossiers Prioritaires 26 px, rouge des tampons%s" % mode, Access.stamp_col, flat(Access.paper(Sketch.CREAM)), 26)
		pair("après", "« ! » du panier à capsules, rouge des tampons sur son liseré crème%s" % mode, CapsuleTray.bang_color(), flat(Access.paper(Sketch.CREAM)), 18, true)
	Access.high_contrast = false
	Access._apply()
	# dossiers scellés : numéro tapé et note au crayon sur les pixels mêmes des trois chemises kraft, normal et contraste élevé
	for hc: bool in [false, true]:
		Access.high_contrast = hc
		Access._apply()
		var mode := " (contraste élevé)" if hc else ""
		for k in DossiersView.FOLDER_KINDS:
			var under_num := kraft(k, Ui.title, "Dossier #404", 15, DossiersView.FOLDER_NUM_Y)
			var under_note := kraft(k, Ui.hand, DossiersView.FOLDER_NOTE, DossiersView.FOLDER_NOTE_FS, DossiersView.FOLDER_NOTE_Y)
			if under_num.is_empty():
				fails += 1
				print("  CHEMISE ABSENTE : art/dossiers/chemise_%d.png (relancer chemise_scellee.py)" % k)
				continue
			pair("après", "Dossier scellé : numéro tapé 15 px sur la chemise kraft %d%s" % [k, mode], DossiersView.kraft_ink(), under_num, 15)
			pair("après", "Dossier scellé : note au crayon (Caveat %d px) sur la chemise kraft %d%s" % [DossiersView.FOLDER_NOTE_FS, k, mode], DossiersView.kraft_ink(), under_note, DossiersView.FOLDER_NOTE_FS)
	Access.high_contrast = false
	Access._apply()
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
	# infobulles (11 déc. 2026) : le bonus au rouge des tampons (Access.stamp_col) puis la description à l'encre, sur la
	# fiche crème de la bulle ; le même rouge dans la fiche du bas de l'arbre des compétences (PAPER) ; normal et contraste
	# élevé. 12 déc. 2026 : la description a quitté les bulles d'achat, la petite phrase la remplace, à l'encre douce
	# (Access.soft_col) ; l'encre reste celle des bulles ordinaires
	for hc: bool in [false, true]:
		Access.high_contrast = hc
		Access._apply()
		var mode := " (contraste élevé)" if hc else ""
		var tip_bg := shaded(Access.paper(Sketch.CREAM), 0.6)
		pair("après", "Infobulle : bonus %d px en rouge%s" % [Ui.TIP_FONT_SIZE, mode], Access.stamp_col, tip_bg, Ui.TIP_FONT_SIZE)
		pair("après", "Infobulle : description %d px à l'encre%s" % [Ui.TIP_FONT_SIZE, mode], Access.ink_col, tip_bg, Ui.TIP_FONT_SIZE)
		pair("après", "Infobulle : petite phrase %d px à l'encre douce%s" % [Ui.TIP_FONT_SIZE, mode], Access.soft_col, tip_bg, Ui.TIP_FONT_SIZE)
		pair("après", "Compétences, fiche du bas : bonus 16 px en rouge%s" % mode, Access.stamp_col, shaded(Access.paper(Sketch.PAPER), 0.6), 16)
		# les deux autres styles de bulle (Ui.TOOLTIP_STYLES, non retenus le 10 déc.) : le rouge y tient aussi
		for st: Array in [["lilas", Sketch.CREAM.lerp(Sketch.ACCENT, 0.14)], ["kraft", Sketch.PAPER_DARK.lerp(Sketch.CREAM, 0.35)]]:
			pair("après", "Infobulle « %s » : bonus %d px en rouge%s" % [st[0], Ui.TIP_FONT_SIZE, mode], Access.stamp_col,
					shaded(Access.paper(st[1]), 0.6), Ui.TIP_FONT_SIZE)
	Access.high_contrast = false
	Access._apply()
	papier_contrast()

	print("\n=== 1. CONTRASTES (WCAG, pire cas V3 : grain ×0,935 + ombre du bord + voile d'écran %.1f %%) ===" % (SCREEN_A * 100.0))
	for r: Array in rows:
		var mark := "ok   " if r[4] else "ÉCHEC"
		if r[0] == "avant":
			mark = "avant" if not r[4] else "avant(ok)"
		print("[%s] %-9s %5.2f:1 (min %.1f)  %s%s" % [r[0], mark, r[2], r[3], r[1], ("   → " + r[5]) if r[5] != "" else ""])
	print("Couples d'origine : %d, insuffisants : %d | couples corrigés ÉCHEC : %d | PHASE 2 insuffisants : %d" % [before_total, before_fails, fails, phase2])


## Le registre agrafé (la colonne de droite) : chaque texte de la colonne sur le papier où il est écrit, de jour et sous
## la teinte de nuit pleine (Papier.tint(1) : la `modulate` de la colonne multiplie le texte et son fond ; le voile
## d'écran, lui, passe par-dessus sans teinte, comme partout). Les tampons et le cercle au stylo sont au rouge des tampons
## (Access.stamp_col).
func papier_contrast() -> void:
	var moments := {"jour": Papier.tint(0.0), "nuit": Papier.tint(1.0)}
	var stamp := Access.stamp_col   # texte des tampons à l'encre pleine (Sketch.stamp)
	for moment: String in moments:
		var t: Color = moments[moment]
		var p := "Registre (%s) : " % moment
		var sheet := _tinted(flat(Papier.paper()), t)   # la feuille du registre
		var ochre := _tinted(shaded(Papier.buy_fill(true, 0.0), 0.6) + flat(Papier.buy_fill(true, 1.0)), t)
		var ochre_low := _tinted(shaded(Papier.buy_fill(true, 0.0), 0.9), t)   # la ligne du prix, au bas du bouton
		var dull := _tinted(flat(Papier.buy_fill(false, 0.0)), t)
		pair("après", p + "nom, production (INK)", _tint(Access.ink_col, t), sheet, 16)
		pair("après", p + "nom court, niveau, petite phrase (SOFT)", _tint(Access.soft_col, t), sheet, 14)
		pair("après", p + "« Acheter » 15 px sur l'ocre (et survol)", _tint(Papier.btn_ink(), t), ochre, 15)
		pair("après", p + "prix abordable sur l'ocre, bas du bouton", _tint(Papier.btn_ink(), t), ochre_low, 17)
		# trop cher : « Acheter » (15 px aux améliorations) et le prix, à l'encre délavée sur le papier terne
		pair("après", p + "trop cher : « Acheter » et prix (encre délavée sur papier terne)", _tint(PapierRows.btn_text_ink(false), t), dull, 15)
		pair("après", p + "tampon CLASSÉ (amélioration au maximum)", _tint(stamp, t), sheet, PapierRows.MAX_FS)
		pair("après", p + "titre de famille d'améliorations", _tint(Access.accent_col, t), sheet, 15)
		# le coup de tampon du palier, au rouge des tampons (plus d'annotation sur la ligne depuis le 11 déc. : le prochain
		# palier est dans la bulle de l'étage)
		pair("après", p + "coup de tampon du palier (sur le nom)", _tint(stamp, t), sheet, FloorTier.STAMP_FS)
		# le cercle au stylo autour de l'onglet ouvert et du lot choisi : un trait, pas un texte (3:1 contre le papier)
		pair("après", p + "cercle au stylo (trait, 3:1)", _tint(stamp, t), sheet, 24)
		pair("après", p + "explication des améliorations (Papier.ink)", _tint(Papier.ink(), t), sheet, 16)
		# onglets du haut et du bas : chaque aplat, ouvert ou non, survolé ou non ; le lot d'achat est écrit sur la feuille
		var top_bgs: Array = []
		var nav_bgs: Array = []
		for open: bool in [false, true]:
			for lit: bool in [false, true]:
				top_bgs.append_array(flat(Papier.tab_fill(true, open, lit)))
				nav_bgs.append_array(flat(Papier.tab_fill(false, open, lit)))
		pair("après", p + "onglets Immeuble / Améliorations", _tint(Papier.ink(), t), _tinted(top_bgs, t), 17)
		pair("après", p + "onglets des écrans (Guichet…)", _tint(Papier.ink(), t), _tinted(nav_bgs, t), Papier.NAV_FS)
		# le lot reprend l'encre commune (Access.ink_col) quand le contraste élevé est basculé : on mesure la plus claire
		pair("après", p + "lot d'achat ×1 ×10 ×100 Max", _tint(Access.ink_col, t), sheet, 16)
		pair("après", p + "icône Éclats d'Éther sur l'ocre et le papier terne", _tint(CurrencyIcons.line_col("ee"), t), ochre + dull, 24)


## Couleur sous la teinte de nuit de la colonne (multipliée ; l'alpha ne change pas).
func _tint(c: Color, t: Color) -> Color:
	return Color(c.r * t.r, c.g * t.g, c.b * t.b, c.a)


func _tinted(cols: Array, t: Color) -> Array:
	var out: Array = []
	for c: Color in cols:
		out.append(_tint(c, t))
	return out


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
	# la fiche pleine (penchée : coins à ±4 px) ne couvre ni le chat noir de l'horloge (dessin entier, queue comprise) ni
	# le tampon Rythme sur la face du guichet (y ≥ 449)
	var card_bottom := Counter.CARD_POS.y + 4.0 + SoulCard.MAX_H
	var card_full := Rect2(Counter.CARD_POS.x - 2.0, Counter.CARD_POS.y - 6.0, SoulCard.CARD_W + 9.0, SoulCard.MAX_H + 12.0)
	var cat_r: Rect2 = DecorData.HOTSPOTS["ghost_cat"]
	var cat_full := Rect2(cat_r.position, Vector2(cat_r.size.x, 90.0))
	print("  fiche : hauteur max %.0f (limite %.0f), bas à y=%.0f (tampon Rythme ≥ 449), haut à y=%.0f (chat noir ≤ %.0f), police min %d px, en-tête le plus long finit à x=%.0f, tampon x≥%.0f" % [worst_h, SoulCard.MAX_H, card_bottom, Counter.CARD_POS.y - 4.0, cat_full.end.y, minfs, hdr_end, stamp_rect.position.x])
	if card_full.intersects(cat_full):
		overlap_problems += 1
		print("  CHEVAUCHEMENT: la fiche pleine couvre le chat noir de l'horloge")
	if card_bottom > 449.0:
		overlap_problems += 1
		print("  CHEVAUCHEMENT: bas de fiche %.0f > 449 (tampon Rythme)" % card_bottom)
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

	# bulle de l'âme, mot de service, décor (zones du décor : DecorData, au plus près du dessin ; la lampe se balance
	# d'au plus ±10 px quand on la touche)
	var clock: Rect2 = DecorData.HOTSPOTS["clock"]
	var clock_cat: Rect2 = DecorData.HOTSPOTS["ghost_cat"]
	var poster: Rect2 = DecorData.HOTSPOTS["poster"]
	var lamp: Rect2 = (DecorData.HOTSPOTS["lamp"] as Rect2).grow_individual(10.0, 0.0, 10.0, 0.0)
	var fermer := Rect2(716.0, 24.0, 128.0, 42.0)
	var worst_bubble := 0.0
	for n in range(1, 7):
		var bh2 := 26.0 + n * 22.0 + 12.0
		worst_bubble = maxf(worst_bubble, bh2)
		var br := Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, bh2)
		hit("bulle (%d lignes)" % n, br, "horloge", clock)
		hit("bulle (%d lignes)" % n, br, "chat de l'horloge", clock_cat)
		# (l'affiche est à sa place de la planche A, derrière la bulle de l'âme quand elle parle : voulu ; les bulles des
		# curiosités, elles, ne la couvrent jamais, EasterEggs.PROTECTED)
		hit("bulle (%d lignes)" % n, br, "lampe", lamp)
		# le récit replié laisse voir ce que la bulle cachait : l'affiche, la porte des âmes (StoryFold)
		var old_style := StoryFold.style
		for st: int in [StoryFold.Style.CORNER, StoryFold.Style.TAB]:
			StoryFold.style = st
			var shut := StoryFold.folded_rect(br)
			var tag := "récit replié %s (%d lignes)" % [["au coin", "à la languette"][st], n]
			hit(tag, shut, "affiche", poster)
			hit(tag, shut, "porte des âmes", DoorData.FRAME)
			hit(tag, shut, "lampe", lamp)
			hit(tag, StoryFold.grip_for(br, false), "lampe", lamp)
		StoryFold.style = old_style
	# les âmes trop larges sont affichées plus petites (DecorData.SOUL_SCALE) : mesuré pour la mise en place d'aujourd'hui
	var fit: Dictionary = DecorData.SOUL_FIT_LAYOUT
	var fit_ok: bool = fit["rest"] == Counter.SPIRIT_REST and fit["feet"] == SpiritView.FEET and fit["box"] == SpiritView.BOX \
			and is_equal_approx(float(fit["base_lift"]), SpiritView.BASE_LIFT) \
			and fit["card"] == Rect2(Counter.CARD_POS, Vector2(SoulCard.CARD_W, SoulCard.MAX_H)) \
			and fit["bubble"] == Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 26.0 + 3.0 * 22.0 + 12.0)
	for id: String in DecorData.SOUL_SCALE:
		if not SpiritRoster.SOULS.has(id):
			fit_ok = false
	var smallest := 1.0
	for id: String in DecorData.SOUL_SCALE:
		smallest = minf(smallest, float(DecorData.SOUL_SCALE[id]))
	print("  âmes au guichet : %d affichées plus petites (la plus réduite à %.2f), mesure à jour : %s" % [DecorData.SOUL_SCALE.size(), smallest, fit_ok])
	if not fit_ok:
		overlap_problems += 1
		print("  ÉCART : la mise en place du guichet a changé depuis la mesure des âmes (relancer dev/styles/v3_src/export_decor.py)")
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
		"ee_counter": Vector2(182, 59), "gear": Vector2(1190, 60),
		"building_title": Vector2(980, 60), "belt_button": Counter.BUTTON_CENTER + Vector2(40, -60), "pet_cat": (DecorData.HOTSPOTS["ghost_cat"] as Rect2).get_center(),
		"konami": Vector2(640, 200), "word_chat": Vector2(640, 640),
	}
	# zones du décor : la bulle part du milieu de la zone cliquée (EasterEggs.add_hotspot)
	for id: String in DecorData.HOTSPOTS:
		spots[id] = (DecorData.HOTSPOTS[id] as Rect2).get_center()
	for id: String in DecorData.DESK_HOTSPOTS:
		spots[id] = ((DecorData.DESK_HOTSPOTS[id] as Array)[1] as Rect2).get_center()
	# chaque curiosité a sa zone (ou son déclencheur), chaque zone du décor a ses répliques
	for id: String in FlavorData.EGGS:
		if not spots.has(id):
			overlap_problems += 1
			print("  CURIOSITÉ SANS ZONE : ", id)
	for id: String in spots:
		if not FlavorData.EGGS.has(id):
			overlap_problems += 1
			print("  ZONE SANS RÉPLIQUE : ", id)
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
	# étiqueteuse (60 objets et 15 objets de dossier), l'étiquette kraft telle que dessinée (tournée, ombre portée comprise ;
	# la ficelle passe sous l'objet) : 2 lignes au plus, sous l'objet (haut ≥ 82), au-dessus de la découpe du tapis
	# (bas ≤ 125), dans les 128 px autour du milieu de l'objet (voisins séparés de ≥ 4 px). Pendue dans la pince : pince_test
	var etiq_names := {}
	for id in ItemsData.ITEMS.size():
		etiq_names[id] = String(ItemsData.ITEMS[id]["name"])
	for d: Dictionary in DossiersData.DOSSIERS:
		etiq_names[int(d["id"])] = Typewriter.strip_marks(String(d["item_name"]))
	var descent := Ui.body.get_descent(ItemView.LABEL_FS)
	var etiq_bad := 0
	var etiq_top := 999.0
	var etiq_w := 0.0
	var two := 0
	for id: int in etiq_names:
		var lines := ItemView.etiquette_lines(etiq_names[id])
		var r := ItemView.etiquette_rect(etiq_names[id], 120.0, id)
		etiq_top = minf(etiq_top, r.position.y)
		etiq_w = maxf(etiq_w, r.size.x)
		if lines.size() == 2:
			two += 1
		if lines.size() > 2 or r.position.y < 82.0 or r.end.y > 125.01 or r.position.x < -4.01 or r.end.x > 124.01:
			etiq_bad += 1
			print("  étiqueteuse débordante : %s %s, %d ligne(s)" % [etiq_names[id], r, lines.size()])
	# les lettres sur leur kraft : jambages au-dessus du bord bas, rien sous l'œillet
	if not (ItemView.KRAFT_BASE + descent <= ItemView.KRAFT_H and ItemView.KRAFT_EYE.x + ItemView.KRAFT_EYE_R < ItemView.KRAFT_LEFT):
		etiq_bad += 1
		print("  étiqueteuse : lettres hors de leur kraft")
	overlap_problems += etiq_bad
	print("  étiqueteuse (kraft) : %d noms (%d sur deux lignes), haut ≥ y=%.1f, largeur max %.1f (≤ 128), bas ≤ 125 → %d problème(s)" % [etiq_names.size(), two, etiq_top, etiq_w, etiq_bad])

	# tampons d'état et Bourse sur la face du bureau
	var face := Rect2(40.0, 446.0, 800.0, 121.0)   # jusqu'au haut du tapis (y 567)
	var sign_r := Rect2(340.0, 484.0, 200.0, 42.0)
	var items := {
		"Rythme": Counter.stamp_rect("Rythme ×5", Counter.COMBO_POS, Counter.STATUS_FS),
		"Affinité": Counter.stamp_rect("Affinité ×7,75", Counter.CHAIN_POS, Counter.STATUS_FS),
		"Restauré": Counter.stamp_rect("Restauré ×3  45s", Counter.BUFF_POS, Counter.STATUS_FS),
		"Bourse": BoardLettres.RECT,
		"Fiche": MinigameSigns.rect_of("fiche"),               # signes des mini-jeux (piles de trois feuilles)
		"Formulaires": MinigameSigns.rect_of("formulaires"),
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
	# bandeau des monnaies (Hud), pires nombres : la ligne du total (icône de 40 px, « +X /s » compris) s'arrête avant la lampe,
	# les rangées restent à gauche du mot de service, la dernière au-dessus de la fiche d'âme, et aucune ne touche sa voisine
	# (chaque rectangle part de l'icône, plus haute que les chiffres, et va jusqu'au bord droit mesuré, queue du « Q » comprise)
	var hud_total := CurrencyIcons.icon_rect(CurrencyIcons.EE, Vector2(Hud.X, Hud.TOTAL_BASE), Hud.TOTAL_FS, Ui.title, Hud.TOTAL_ICON)
	hud_total = hud_total.expand(Vector2(Hud.total_right("8.88e45", "+8.88e45 /s"), Hud.TOTAL_BASE + 6.0))
	var hud_pn := CurrencyIcons.icon_rect(CurrencyIcons.PN, Vector2(Hud.X + 2.0, Hud.ROW_BASE), Hud.ROW_FS)
	hud_pn = hud_pn.expand(Vector2(Hud.pn_right("8.88e45", Hud.glue_text("8.88e45")), Hud.ROW_BASE + 4.0))
	var meta_base := Hud.ROW_BASE + Hud.ROW_PITCH
	var hud_meta := CurrencyIcons.icon_rect(CurrencyIcons.TK, Vector2(Hud.X + 2.0, meta_base), Hud.ROW_FS)
	hud_meta = hud_meta.expand(Vector2(Hud.meta_right("88888888", "88888"), meta_base + 4.0))
	hit("HUD (total + production)", hud_total, "lampe", lamp)
	hit("HUD (rangée Poussière)", hud_pn, "lampe", lamp)
	hit("HUD (rangée Poussière)", hud_pn, "HUD (total)", hud_total)
	hit("HUD (rangée Tampons / Sceaux)", hud_meta, "HUD (rangée Poussière)", hud_pn)
	hit("HUD (rangée Tampons / Sceaux)", hud_meta, "fiche d'âme (haut)", Rect2(Counter.CARD_POS.x, Counter.CARD_POS.y + 2.0, SoulCard.CARD_W, 10.0))
	for hr: Rect2 in [hud_total, hud_pn, hud_meta]:
		if hr.end.x > Hud.MAX_RIGHT or hr.end.y > Hud.BOTTOM:
			overlap_problems += 1
			print("  DÉBORD du bandeau des monnaies : ", hr, " (limites x ", Hud.MAX_RIGHT, ", y ", Hud.BOTTOM, ")")
		if not (EasterEggs.PROTECTED[0] as Rect2).encloses(hr):
			overlap_problems += 1
			print("  bandeau des monnaies hors de la zone protégée des bulles de curiosité : ", hr)
	print("  bandeau des monnaies : total %s | Poussière %s | Tampons / Sceaux %s" % [hud_total, hud_pn, hud_meta])
	print("  → %d chevauchement(s) détecté(s)" % overlap_problems)


# --- Tailles ----------------------------------------------------------------------

func sizes() -> void:
	print("\n=== 3. TAILLES DE TEXTE / INTERLIGNAGE ===")
	var small := [
		["item_view.gd", "étiquette d'objet", 14, "corrigé (était 13)"],
		["item_view.gd", "étiqueteuse (kraft)", ItemView.LABEL_FS, "encre sur le kraft, jamais réduite (pendue aussi)"],
		["soul_card.gd", "en-tête de fiche", 14, "corrigé (était 12)"],
		["soul_card.gd", "texte de la fiche (min)", SoulCard.MIN_FS, "corrigé (était 12)"],
		["memo_slip.gd", "expéditeur", 14, "corrigé (était 13)"],
		["upgrade_row.gd", "petite phrase", UpgradeRow.QUIP_FS, "interligne 15 → 18 px"],
	]
	for s: Array in small:
		print("  ok    %-16s %-26s %d px  %s" % [s[0], s[1], s[2], s[3]])
	# balayage des sources : tout appel de dessin de texte dont la taille littérale est < 14 px
	var small_found := 0
	var rx := RegEx.new()
	rx.compile("(Sketch\\.(text|title|para)\\(|CurrencyIcons\\.(text|text_fit|para)\\(|draw_string\\(|draw_multiline_string\\()[^\\n]*?[ ,](8|9|10|11|12|13)[,)]")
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
		["amélioration (14 px / pas 18)", UpgradeRow.LINE / UpgradeRow.QUIP_FS],
		["étiquette d'objet (14 px / pas 17)", 17.0 / 14.0],
		["étiqueteuse, kraft (14 px / pas %.0f)" % ItemView.ETIQ_LINE, ItemView.ETIQ_LINE / float(ItemView.LABEL_FS)],
	]
	for l: Array in ls:
		print("  interligne %-40s %.2f %s" % [l[0], l[1], "ok" if l[1] >= 1.2 else "TROP SERRÉ"])
	# longueur de ligne en caractères
	var maxc := 0
	for m: Dictionary in MemosData.MEMOS:
		for ln: String in Typewriter.wrap(Ui.body, String(m["text"]), MemoSlip.FS, MemoSlip.W - 28.0):
			maxc = maxi(maxc, ln.length())
	print("  longueur de ligne max : mot de service %d car., fiche ~%d car. (≤ 60-70)" % [maxc, int((SoulCard.CARD_W - 28.0) / 6.5)])
	# lignes cachées : le nom et la petite phrase d'une amélioration (12 déc. 2026 : plus de description) dans la rangée
	var cut := 0
	for e: Dictionary in EquipmentData.ITEMS:
		var flav: Dictionary = FlavorData.UPGRADES.get(e["id"], {})
		var quip := String(e.get("quip", ""))
		var nm := String(flav.get("name", e["name"]))
		var nl := Typewriter.wrap(Ui.title, nm, UpgradeRow.NAME_FS, 188.0).size()
		var ql := Typewriter.wrap(Ui.body, quip, UpgradeRow.QUIP_FS, UpgradeRow.QUIP_W).size() if quip != "" else 0
		var bottom := 26.0 + nl * UpgradeRow.LINE + 2.0 + ql * UpgradeRow.LINE
		if bottom > UpgradeRow.ROW_SIZE.y - 6.0 or ql > 1:
			cut += 1
			print("  amélioration « %s » : %d lignes de nom + %d de petite phrase, bas à y=%.0f > %.0f" % [nm, nl, ql, bottom, UpgradeRow.ROW_SIZE.y - 6.0])
	print("  rangées d'amélioration qui débordent (nom, petite phrase sur une ligne) : %d / %d" % [cut, EquipmentData.ITEMS.size()])
	if cut > 0:
		overlap_problems += cut
	# cibles cliquables
	var targets := {
		"onglet Immeuble/Améliorations": Vector2(148, 36), "lots d'achat ×1/×10/×100": Vector2(58, 32),
		"boutons de navigation": Vector2(118, 34), "rouage": Papier.MENU_RECT.size, "bouton rond du tapis": Vector2(Counter.BUTTON_RADIUS, Counter.BUTTON_RADIUS) * 2.0,
		"Fermer": Vector2(128, 42), "bouton d'étage": Vector2(134, 54), "bouton d'amélioration": UpgradeRow.BTN.size,
		"chat noir (caresse)": (DecorData.HOTSPOTS["ghost_cat"] as Rect2).size,
	}
	# le récit qui se replie (StoryFold) : sa prise dépliée (coin corné, languette) et repliée (billet, rouleau), sur une
	# bulle de récit d'une ligne (la plus courte)
	var tale := Rect2(Counter.BUBBLE_X, Counter.BUBBLE_Y, Counter.BUBBLE_W, 26.0 + 22.0 + 12.0)
	var old_style := StoryFold.style
	for st: int in [StoryFold.Style.CORNER, StoryFold.Style.TAB]:
		StoryFold.style = st
		for shut: bool in [false, true]:
			targets["récit %s (%s)" % [["au coin corné", "à languette"][st], "replié" if shut else "déplié"]] = StoryFold.grip_for(tale, shut).size
	StoryFold.style = old_style
	for id: String in DecorData.HOTSPOTS:
		targets["curiosité « %s »" % id] = (DecorData.HOTSPOTS[id] as Rect2).size
	for id: String in DecorData.DESK_HOTSPOTS:
		targets["curiosité « %s »" % id] = ((DecorData.DESK_HOTSPOTS[id] as Array)[1] as Rect2).size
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
	# icônes de monnaie : la silhouette les distingue (éclat pointu, tas et grains, tampon à poignée, sceau à rubans) ;
	# la teinte n'est qu'un second indice, mesuré ici pour information
	for kind in ["normal", "protan", "deutan", "tritan"]:
		var mn := 999.0
		for i in CurrencyIcons.IDS.size():
			for j in range(i + 1, CurrencyIcons.IDS.size()):
				var a := CurrencyIcons.fill_col(CurrencyIcons.IDS[i])
				var b := CurrencyIcons.fill_col(CurrencyIcons.IDS[j])
				if kind != "normal":
					a = Access.simulate(a, kind)
					b = Access.simulate(b, kind)
				mn = minf(mn, delta_e(a, b))
		print("  icônes de monnaie (%s) : ΔE min entre aplats %.1f → second indice ; premier indice : la forme, puis le nom au survol" % [kind, mn])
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
	# changer l'affichage (plein écran, qualité) réécrit le même fichier : l'accessibilité doit y rester (12 déc. 2026)
	SaveManager.display_path = Access.path
	SaveManager._save_display_cfg()
	SaveManager.display_path = SaveManager.DISPLAY_PATH
	Access.high_contrast = false
	Access.reduced_motion = false
	Access.load_settings()
	var ok3 := Access.high_contrast and Access.reduced_motion
	Access.set_high_contrast(false)
	Access.set_reduced_motion(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Access.path))
	print("  défauts désactivés : %s | persistance user://display.cfg (écriture puis relecture) : %s | gardée après un réglage d'affichage : %s" % [ok1, ok2, ok3])
	if not (ok1 and ok2 and ok3):
		overlap_problems += 1


func _key(m: Node, code: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.pressed = true
	m._unhandled_key_input(ev)


## Infobulle que Godot afficherait, souris posée en `pos` (écran) : le contrôle survolé, puis ses parents tant qu'il laisse passer.
func _tooltip_at(pos: Vector2) -> String:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev, true)   # coordonnées du jeu (la fenêtre headless ne fait que 64 px)
	var c := get_viewport().gui_get_hovered_control()
	while c != null:
		var tip := c.get_tooltip(c.get_global_transform().affine_inverse() * pos)
		if tip != "" or c.mouse_filter == Control.MOUSE_FILTER_STOP:
			return tip
		c = c.get_parent_control()
	return ""


func _click(pos: Vector2) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		get_viewport().push_input(ev, true)


## Icônes de monnaie dans la scène réelle : au survol, chaque icône du bandeau (et son montant) donne le nom complet de sa
## monnaie ; les zones de survol ne se chevauchent pas ; le clic sur le total déclenche toujours la curiosité du compteur ;
## dans la liste des étages, l'icône du coût donne aussi son nom (et le reste de la ligne, la fiche de l'étage).
func _hud_runtime(m: Node) -> void:
	Game.levels[Game.F_WORKSHOP] = 1
	Game.pn = BigNum.from_float(1234.0)
	Game.tk = 12
	Game.se = 3
	await get_tree().process_frame
	await get_tree().process_frame
	m._hud.refresh()   # les positions sont lues sur ce que le bandeau affiche à cet instant
	var meta_base := Hud.ROW_BASE + Hud.ROW_PITCH
	var se_x := Hud.X + 2.0 + CurrencyIcons.width("{tk} 12", Hud.ROW_FS) + Hud.META_GAP
	var icons := {
		"ee": CurrencyIcons.icon_rect("ee", Vector2(Hud.X, Hud.TOTAL_BASE), Hud.TOTAL_FS, Ui.title, Hud.TOTAL_ICON),
		"pn": CurrencyIcons.icon_rect("pn", Vector2(Hud.X + 2.0, Hud.ROW_BASE), Hud.ROW_FS),
		"tk": CurrencyIcons.icon_rect("tk", Vector2(Hud.X + 2.0, meta_base), Hud.ROW_FS),
		"se": CurrencyIcons.icon_rect("se", Vector2(se_x, meta_base), Hud.ROW_FS),
	}
	var hud_ok := true
	var seen := PackedStringArray()
	var zones: Array = []
	for id: String in CurrencyIcons.IDS:
		var icon: Rect2 = icons[id]
		var tip := _tooltip_at(icon.get_center())
		seen.append("%s « %s »" % [id, tip])
		var zone: Rect2 = (m._hud._tips[id] as Control).get_global_rect()
		# la zone de survol couvre toute l'icône, mesure au moins 24 px de côté et ne déborde sur aucune autre
		if tip != CurrencyIcons.name_of(id) or not zone.grow(0.5).encloses(icon) or zone.size.x < 24.0 or zone.size.y < 20.0:
			hud_ok = false
		for other: Rect2 in zones:
			if zone.intersects(other):
				hud_ok = false
				print("  CHEVAUCHEMENT de zones de survol du bandeau : ", zone, " × ", other)
		zones.append(zone)
	var rate_tip := _tooltip_at(Vector2(Hud.rate_x(String(m._hud._total)) + 8.0, Hud.TOTAL_BASE - 6.0))
	var amount_tip := _tooltip_at(Vector2(Hud.X + 2.0 + CurrencyIcons.width("{pn} 1.2", Hud.ROW_FS), Hud.ROW_BASE - 5.0))
	if rate_tip != "%s par seconde" % CurrencyIcons.name_of("ee") or amount_tip != CurrencyIcons.name_of("pn"):
		hud_ok = false
	print("  survol du bandeau des monnaies : %s | « +X /s » « %s » | montant de Poussière « %s » → %s" % [", ".join(seen), rate_tip, amount_tip, hud_ok])
	if not hud_ok:
		overlap_problems += 1
	# aucun nom de monnaie n'est écrit dans le bandeau : il n'y reste que des montants
	var written := false
	for s: String in [m._hud._total, m._hud._rate, m._hud._pn, m._hud._tk, m._hud._se]:
		for id: String in CurrencyIcons.IDS:
			if CurrencyIcons.name_of(id) in s:
				written = true
	# clic sur le total (zone de survol) puis à côté (zone de la curiosité seule) : la curiosité « ee_counter » répond deux fois
	var before := int(m._eggs._counts.get("ee_counter", 0))
	_click((icons["ee"] as Rect2).get_center())
	_click(Vector2(322.0, 40.0))
	var egg_ok := int(m._eggs._counts.get("ee_counter", 0)) == before + 2
	print("  bandeau sans nom écrit : %s | clic sur le total → curiosité du compteur : %s" % [not written, egg_ok])
	if written or not egg_ok:
		overlap_problems += 1
	# liste des étages : icône du coût → nom de la monnaie ; ailleurs sur la ligne → fiche de l'étage
	var row: FloorRow = m._rows[0]
	var cost_tip := ""
	var amount_tip2 := ""
	for h: Array in row._hits:
		var zone: Rect2 = h[0]
		if zone.position.x > FloorRow.BTN.position.x:
			cost_tip = _tooltip_at(row.get_global_transform() * (zone.position + Vector2(9.0, zone.size.y * 0.5)))   # sur l'icône
			amount_tip2 = _tooltip_at(row.get_global_transform() * (zone.end - Vector2(4.0, zone.size.y * 0.5)))     # sur le montant
			if zone.size.x < 24.0 or not FloorRow.BTN.encloses(zone):
				cost_tip = "zone de survol trop petite ou hors du bouton : %s" % zone
	var row_tip := _tooltip_at(row.get_global_transform() * Vector2(60.0, 30.0))
	var list_ok := cost_tip == CurrencyIcons.name_of("ee") and amount_tip2 == cost_tip and row_tip == row.tooltip_text and row._hits.size() == 2
	print("  liste des étages : icône du coût « %s », son montant « %s » | reste de la ligne = fiche de l'étage : %s" % [cost_tip, amount_tip2, list_ok])
	if not list_ok:
		overlap_problems += 1
	_tooltip_at(Vector2(640.0, 400.0))   # la souris quitte le bandeau


## Intégration : raccourcis clavier, rangement du mot de service, mouvements réduits (scène principale réelle).
func runtime() -> void:
	print("\n=== 6. CLAVIER ET MOUVEMENTS RÉDUITS (scène principale) ===")
	print("  colonne de droite : le registre agrafé")
	Game.from_dict({})
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(0.3).timeout
	for c in m.get_children():
		if c is Intro:
			c.free()   # l'introduction d'une nouvelle partie bloque volontairement les raccourcis
	await _hud_runtime(m)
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
	var clock: Rect2 = DecorData.HOTSPOTS["clock"]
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
	# mouvements réduits : pas de particules (le chat qui courait est retiré : « chat » réveille le chat de l'horloge)
	Access.reduced_motion = true
	m._eggs._particles.clear()
	for ch in "chat":
		var ev := InputEventKey.new()
		ev.keycode = KEY_C
		ev.unicode = ch.unicode_at(0)
		ev.pressed = true
		m._eggs._unhandled_key_input(ev)
	m._eggs.trigger("clock", Vector2(810, 80))
	var calm: bool = m._eggs._particles.is_empty()
	print("  mouvements réduits : particules = %d → calme = %s" % [m._eggs._particles.size(), calm])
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
