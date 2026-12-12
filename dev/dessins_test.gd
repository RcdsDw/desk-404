extends Node
## Les images du décor qu'on traverse du regard (12 déc. 2026, demande de l'utilisateur : « le chariot qui est à droite
## avec les classeurs […] c'est transparent, on voit à travers »), en headless. Chaque image à transparence de
## art/decor/ (sous-dossiers compris) est lue telle quelle (le PNG, pas la texture importée) ; on y cherche :
##   - un voile : des pixels à demi transparents À L'INTÉRIEUR d'une forme (un carton, un meuble, un cadre par lesquels
##     on verrait ce qui est derrière), hors bord adouci (BORD), au moins SEUIL ;
##   - un jour enfermé : un trou vide qu'on ne rejoint pas depuis le bord de l'image, plus grand que JOUR pixels
##     (JOUR_MEUBLE pour un meuble) : un meuble ouvert par où l'on voit le mur, comme le chariot des Archives avant le
##     12 déc. (4200 pixels). Les jours ouverts (entre deux pieds, sous une étagère) ne sont pas enfermés : ils ne
##     comptent pas.
## Ce qui est fait pour laisser voir (verre, lueurs, ombres douces, vapeur, les ficelles d'un mobile) est permis, avec sa
## raison (PERMIS, JOURS_PERMIS). Mêmes règles, mêmes seuils, mêmes listes que l'outil de revue des dessins
## dev/styles/v3_src/revue_images.py, qui voit en plus les dessins cuits dans les fonds opaques et fait les planches de
## revue à l'œil : changer l'un, c'est changer l'autre. Le détecteur est d'abord essayé sur des images faites exprès.
## Lancer : godot --headless --path . res://dev/dessins_test.tscn

const ROOT := "res://art/decor"
const PLEIN := 250          # alpha à partir duquel un pixel est plein
const VIDE := 24            # alpha en dessous duquel un pixel est vide ; entre les deux, il laisse voir ce qui est derrière
const COUVERT := 128        # alpha à partir duquel un pixel fait la forme (ses trous bouchés)
const BORD := 2             # le bord adouci d'une forme (pixels de l'image, au double) : ni plein ni vide, normalement
const SEUIL := 12           # pixels à demi transparents dans une forme en dessous desquels on ne dit rien (antialiasing)
const JOUR := 400           # le plus grand jour enfermé permis sans raison (pixels au double : 10 × 10 à l'écran)
const JOUR_MEUBLE := 40     # pour un meuble : rien de plus qu'une poussière (3 × 3 à l'écran, où deux traits se croisent)

## Images faites pour laisser voir : verre, lueurs, ombres, vapeur, ciel. Nom de fichier sans extension, ou préfixe
## suivi de « * ».
const PERMIS := {
	"halo_lampe": "lueur de la suspension",
	"flaque": "flaque de lumière sur le guichet",
	"soleil_mur": "carré de soleil sur le mur",
	"vapeur": "vapeur de la tasse",
	"z": "les « z » du chat",
	"vitrage": "la vitre (le ciel se pose dessous)",
	"etoiles_*": "étoiles",
	"nuage_*": "nuages",
	"ciel_*": "ciel",
	"lune": "lune et sa lueur",
	"soleil": "soleil et sa lueur",
	"coin_raccord": "raccord en fondu entre la pièce et le coin",
	"ombre_*": "ombres de la file d'attente",
	"capsule_passe": "capsule qui passe dans le tube (verre)",
	"tubes_devant_*": "reflet sur le verre du tube",
	"chat": "la queue du chat fantôme s'estompe au bout (voulu)",
	"chat_*": "la queue du chat fantôme s'estompe au bout (voulu)",
	"tri_2": "l'intérieur des trombones (fil fin, bord adouci)",
	"tri_3": "l'intérieur des trombones (fil fin, bord adouci)",
	"tri_4": "l'intérieur des trombones (fil fin, bord adouci)",
	"amours_3": "l'ombre douce de l'enveloppe sur la tige de la rose",
	"amours_4": "l'ombre douce de l'enveloppe sur la tige de la rose",
	"archives_4": "le jour fin entre deux boîtes de la seconde planche",
	# la porte de sortie (art/decor/sortie/, agent sortie, 12 déc. 2026)
	"halo": "lueur de la porte de sortie ouverte",
	"cadre": "le seuil de la porte de sortie, adouci au bas de l'image",
}
## Les meubles et les gros objets : rien ne doit se voir au travers (JOUR_MEUBLE). Toutes les pièces du décor qui arrivent
## en cours de partie (DecorPiecesData.PIECES), et les décos d'étage du coin qui en sont.
const MEUBLES := ["horloge", "boite_cles", "cadre_carte", "classeur_petit", "classeur_petit_bas", "plante_classeur",
	"classeur_grand", "cartons", "carton", "affiche", "fontaine", "liege", "paillasson", "portemanteau",
	"coin_archives_1", "coin_tri_1", "coin_accueil_1"]
## Les jours enfermés faits pour laisser voir, plus grands que JOUR.
const JOURS_PERMIS := {
	"vitrage": "la vitre : le ciel se voit au travers",
	"reves_*": "entre deux ficelles du mobile, au-dessus du nuage",
	"cadre": "l'ouverture de la porte de sortie : le battant et la lumière, images à part, se voient au travers",
}

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_detecteur()
	var files: Array[String] = []
	_list(ROOT, files)
	files.sort()
	var seen := 0
	var pieces_vues: Array[String] = []
	for path in files:
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			_check("lisible : " + path, false)
			continue
		var m := _mesure(img)
		if m.is_empty():
			continue                                    # opaque (les fonds) : vu par revue_images.py, dessin par dessin
		seen += 1
		var name := path.trim_prefix(ROOT + "/").get_basename()
		var base := name.get_file()
		var voile := int(m["voile"])
		var jour := int(m["jour"])
		var meuble := MEUBLES.has(base)
		if meuble:
			pieces_vues.append(base)
		if voile >= SEUIL:
			var why := _permis(PERMIS, base)
			if why == "":
				_check("pas de voile dans " + name, false, "%d pixels à demi transparents dans la forme, %s" % [voile, _zone(m["voile_boite"])])
			else:
				print("permis  %s : voile de %d px (%s)" % [name, voile, why])
		if jour > (JOUR_MEUBLE if meuble else JOUR):
			var why := _permis(JOURS_PERMIS, base)
			if why == "":
				_check("pas de jour enfermé dans " + name, false, "un trou de %d pixels, %s" % [jour, _zone(m["jour_boite"])])
			else:
				print("permis  %s : jour de %d px (%s)" % [name, jour, why])
		if base == "coin_archives_1":
			_check("le chariot des Archives est plein : ni voile ni jour enfermé (« on voit à travers »)",
				voile < SEUIL and int(m["jours"]) == 0, "voile %d, jours %d px" % [voile, int(m["jours"])])
	_check("toutes les images à transparence du décor revues", seen >= 80, "%d images, %d ms" % [seen, Time.get_ticks_msec() - t0])
	var missing: Array[String] = []
	for id in DecorPiecesData.PIECES:
		if not MEUBLES.has(String(id)):
			missing.append(String(id))
	_check("chaque pièce du décor est un meuble du garde-fou", missing.is_empty(), ", ".join(missing))
	var absent: Array[String] = []
	for b in MEUBLES:
		if not pieces_vues.has(String(b)):
			absent.append(String(b))
	_check("chaque meuble du garde-fou a son image", absent.is_empty(), ", ".join(absent))
	print("PROBLÈMES: ", _fails)
	get_tree().quit()


## Le détecteur lui-même, sur des images faites exprès (au double, comme les vraies).
func _detecteur() -> void:
	# un carré plein avec, au milieu, un carreau à demi transparent : un voile (on verrait le mur à travers le meuble)
	var img := _carre()
	img.fill_rect(Rect2i(24, 24, 12, 12), Color8(200, 120, 80, 160))
	var m := _mesure(img)
	_check("détecteur : un carreau à demi transparent au milieu d'un meuble est un voile",
		int(m["voile"]) == 144 and int(m["jour"]) == 0, str(m))
	# un trou vide au milieu : un jour enfermé (le chariot ouvert d'avant le 12 déc.)
	img = _carre()
	img.fill_rect(Rect2i(22, 22, 16, 16), Color(0, 0, 0, 0))
	m = _mesure(img)
	_check("détecteur : un trou vide au milieu d'un meuble est un jour enfermé",
		int(m["jour"]) == 256 and int(m["voile"]) == 0, str(m))
	# la même entaille, ouverte jusqu'en bas (entre deux pieds) : rien
	img = _carre()
	img.fill_rect(Rect2i(22, 22, 16, 38), Color(0, 0, 0, 0))
	m = _mesure(img)
	_check("détecteur : une entaille ouverte vers le bord n'est pas un jour", int(m["jour"]) == 0 and int(m["voile"]) == 0, str(m))
	# un bord adouci tout autour (antialiasing, deux pixels) : rien
	img = Image.create_empty(60, 60, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(3, 3, 54, 54), Color8(200, 120, 80, 60))
	img.fill_rect(Rect2i(4, 4, 52, 52), Color8(200, 120, 80, 200))
	img.fill_rect(Rect2i(5, 5, 50, 50), Color8(200, 120, 80, 255))
	m = _mesure(img)
	_check("détecteur : le bord adouci d'un meuble n'est pas un voile", int(m["voile"]) == 0 and int(m["jour"]) == 0, str(m))
	# une image opaque (un fond) : rien à voir
	img = Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color8(90, 90, 90, 255))
	_check("détecteur : une image opaque est laissée aux dessins", _mesure(img).is_empty())


## Un meuble fait exprès : un carré plein de 50 pixels, au milieu d'une image vide de 60.
func _carre() -> Image:
	var img := Image.create_empty(60, 60, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(5, 5, 50, 50), Color8(200, 120, 80, 255))
	return img


func _list(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".png"):
			out.append(dir + "/" + f)
	for sub in DirAccess.get_directories_at(dir):
		_list(dir + "/" + sub, out)


func _permis(table: Dictionary, base: String) -> String:
	for k in table:
		var key := String(k)
		if key == base or (key.ends_with("*") and base.begins_with(key.trim_suffix("*"))):
			return String(table[k])
	return ""


func _zone(r: Rect2i) -> String:
	# au double dans l'image : en pixels de l'écran
	return "x %d..%d, y %d..%d" % [r.position.x / 2, r.end.x / 2, r.position.y / 2, r.end.y / 2]


## Ce qu'on voit au travers d'une image, comme revue_images.py (`enfermes`, `jours`) : {« voile » : les pixels à demi
## transparents dans la forme, loin de tout vide ; « jour » : le plus grand trou vide enfermé ; « jours » : tous ; et la
## boîte de chacun}. La forme : ce qui est au moins à moitié couvert, ses trous bouchés (ce qu'on ne rejoint pas depuis le
## bord, par les côtés). {} si l'image est opaque.
func _mesure(img: Image) -> Dictionary:
	if img.detect_alpha() == Image.ALPHA_NONE:
		return {}
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var used := img.get_used_rect()
	var p := BORD + 1                                  # une marge vide tout autour : le dehors
	var w := used.size.x + 2 * p
	var h := used.size.y + 2 * p
	var n := w * h
	var src := img.get_data()
	var sw := img.get_width()
	var a := PackedByteArray()
	a.resize(n)
	a.fill(0)
	var lo := 255
	for y in used.size.y:
		var s := ((used.position.y + y) * sw + used.position.x) * 4 + 3
		var o := (y + p) * w + p
		for x in used.size.x:
			var v: int = src[s]
			a[o + x] = v
			if v < lo:
				lo = v
			s += 4
	if lo >= PLEIN and used.size == img.get_size():
		return {}
	# le dehors : ce qu'on rejoint depuis le coin de la marge sans traverser la forme (1) ; dans la forme, les trous
	# parcourus seront marqués 2
	var dehors := PackedByteArray()
	dehors.resize(n)
	dehors.fill(0)
	var pile := PackedInt32Array()
	pile.resize(n)
	pile[0] = 0
	dehors[0] = 1
	var top := 1
	while top > 0:
		top -= 1
		var i: int = pile[top]
		var x: int = i % w
		if x > 0 and dehors[i - 1] == 0 and a[i - 1] < COUVERT:
			dehors[i - 1] = 1
			pile[top] = i - 1
			top += 1
		if x < w - 1 and dehors[i + 1] == 0 and a[i + 1] < COUVERT:
			dehors[i + 1] = 1
			pile[top] = i + 1
			top += 1
		if i >= w and dehors[i - w] == 0 and a[i - w] < COUVERT:
			dehors[i - w] = 1
			pile[top] = i - w
			top += 1
		if i + w < n and dehors[i + w] == 0 and a[i + w] < COUVERT:
			dehors[i + w] = 1
			pile[top] = i + w
			top += 1
	var voile := 0
	var vb := Rect2i()
	var jour := 0
	var jours := 0
	var jb := Rect2i()
	for i in n:
		if dehors[i] == 1:
			continue
		var v: int = a[i]
		if v < COUVERT and dehors[i] == 0:
			# un trou : on le parcourt d'un seul tenant (il ne touche jamais la marge, qui est dehors)
			dehors[i] = 2
			pile[0] = i
			top = 1
			var size := 0
			var x0 := w
			var y0 := h
			var x1 := 0
			var y1 := 0
			while top > 0:
				top -= 1
				var j: int = pile[top]
				size += 1
				var jx: int = j % w
				var jy: int = j / w
				x0 = mini(x0, jx)
				x1 = maxi(x1, jx)
				y0 = mini(y0, jy)
				y1 = maxi(y1, jy)
				for k: int in [j - 1, j + 1, j - w, j + w]:
					if dehors[k] == 0 and a[k] < COUVERT:
						dehors[k] = 2
						pile[top] = k
						top += 1
			jours += size
			if size > jour:
				jour = size
				jb = Rect2i(x0 - p + used.position.x, y0 - p + used.position.y, x1 - x0 + 1, y1 - y0 + 1)
		if v >= VIDE and v < PLEIN and _loin_du_vide(a, dehors, i, w):
			var vx: int = i % w - p + used.position.x
			var vy: int = i / w - p + used.position.y
			vb = Rect2i(vx, vy, 1, 1) if voile == 0 else vb.merge(Rect2i(vx, vy, 1, 1))
			voile += 1
	return {"voile": voile, "voile_boite": vb, "jour": jour, "jours": jours, "jour_boite": jb}


## Un pixel de la forme dont tout le voisinage (BORD pixels autour) est dans la forme et loin de tout vide : s'il est à
## demi transparent, ce n'est pas un bord adouci, c'est un voile.
func _loin_du_vide(a: PackedByteArray, dehors: PackedByteArray, i: int, w: int) -> bool:
	for dy in range(-BORD, BORD + 1):
		var r := i + dy * w
		for dx in range(-BORD, BORD + 1):
			var j := r + dx
			if dehors[j] == 1 or a[j] < VIDE:
				return false
	return true
