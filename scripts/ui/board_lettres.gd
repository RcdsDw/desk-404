class_name BoardLettres
extends WaitingBoard
## Le tableau de la Bourse « en toutes lettres », sur la façade du guichet (choisi par l'utilisateur le 8 déc. 2026),
## en quatre colonnes : Joie, Espoir | Regret, Fierté. Dans chaque colonne, de haut en bas : le nom de l'émotion écrit en
## entier, à la couleur de son aura ; ce que rapporte une de ses âmes si on l'appelle maintenant (« ×1,5 » : la Bourse, et
## l'Affinité comprise si elle la continue) avec la flèche de tendance de la Bourse ; le nombre de ses âmes qui attendent
## dans la file (« 2 âmes »). Un clic sur une colonne appelle la première de ses âmes ; une colonne sans âme est éteinte
## (on la lit, on ne la clique pas). La colonne de l'âme appelée reste encadrée jusqu'à son passage. Un Dossier
## Prioritaire qui attend : le « ? » rouge du jeu, au coin de la colonne de son émotion.
## Quatre colonnes plutôt que quatre lignes : la façade n'a que 70 px de haut, et chaque colonne garde une zone de clic de
## 60 × 58 px. Ardoise peinte : `art/bourse/tableau.png` (au double de la taille du jeu, source `d12v2_props.py`).
##
## La craie (demandée le 10 déc. 2026) : quand une valeur change (le chiffre, la flèche, le nombre d'âmes), ce qui a
## changé s'efface d'un coup de chiffon, qui laisse un voile de craie (`art/bourse/voile.png`, source `craie_voile.py`),
## puis se réécrit de gauche à droite, signe après signe, le bout de craie devant, et se pose. Seuls les signes qui
## changent sont repris (« ×1,2 » → « ×1,3 » : le dernier chiffre). Le geste se joue au ralenti (`CHALK_SLOW`, choix de
## l'utilisateur) : 1,8 à 2,5 s. Deux valeurs qui changent ensemble passent l'une après l'autre (`CHALK_STAGGER`).
## Le tableau change plus souvent que le geste ne dure : une case ne retient que la dernière valeur demandée, et une
## valeur qui rechange en plein geste est reprise comme le ferait une main (`_chalk_bend`), sans que rien ne saute.
## Mouvements réduits : un fondu, sans geste ni ralenti. Le clic n'attend jamais l'animation. L'effacement et l'écriture
## masquent le texte en reposant par-dessus un morceau de l'ardoise (`_mask`).

const TABLEAU := "res://art/bourse/tableau.png"
const VOILE := "res://art/bourse/voile.png"
const RECT := Rect2(547.0, 488.0, 251.0, 69.0)
const COL_X0 := 551.5                      # bord gauche de la première colonne, largeur d'une colonne, haut et bas
const COL_W := 60.25
const COL_TOP := 492.5
const COL_BOTTOM := 550.5
const COLS := [0, 3, 1, 2]                 # Joie, Espoir | Regret, Fierté : les familles de l'Affinité côte à côte
const NAME_Y := 507.0                      # lignes de base
const VALUE_Y := 527.5
const COUNT_Y := 547.0
const NAME_FS := 17
const VALUE_FS := 16
const COUNT_FS := 15
const CHALK := Color("#f3eee2")
const STICK := Color("#fffaf0")            # le bâton de craie, un rien plus blanc que son trait
const ARROW_UP := Color("#a9d6b1")         # sauge claire (monte), brique claire (baisse), craie (étale)
const ARROW_DOWN := Color("#eb9c8f")
const ARROW_FLAT := Color("#d9d1c3")
const HOVER_LIGHT := Color("#c9bfe2")      # le lilas du survol, éclairci pour l'ardoise
const NAME_TINT := [0.12, 0.42, 0.34, 0.30]   # chaque aura éclaircie juste assez pour se lire sur l'ardoise

## La vitesse de la craie, seul réglage : le geste, sa poussière, son voile et l'écart entre deux cases se jouent
## `CHALK_SLOW` fois plus lentement que les durées ci-dessous. 3 : le ralenti choisi par l'utilisateur le 10 déc. 2026
## (son film « ralenti ») ; 1 : le geste vif du premier essai.
const CHALK_SLOW := 3.0

# la craie : durées du geste vif, pour une valeur entière (un seul signe va plus vite, voir `_plan`)
const CHALK_ERASE := 0.24                  # le coup de chiffon
const CHALK_PAUSE := 0.04                  # l'ardoise nue, un instant
const CHALK_WRITE := 0.42                  # l'écriture, de gauche à droite
const CHALK_SET := 0.14                    # la craie fraîche se pose
const CHALK_VEIL := 1.5                    # le voile de craie pâlit (compté depuis le coup de chiffon)
const CHALK_DUST := 0.5                    # un grain de poussière tombe et s'éteint
const CHALK_STAGGER := 0.12                # écart entre deux valeurs qui changent ensemble
const CHALK_FADE := 0.2                    # mouvements réduits : fondu sortant, puis entrant (jamais ralenti)
const LINE_UP := 13.5                      # hauteur d'une ligne d'écriture au-dessus et au-dessous de sa ligne de base
const LINE_DOWN := 4.5
const NO_ARROW := 9
const ARROW_FROM := 5.6                    # la flèche, de part et d'autre de son centre
const ARROW_TO := 6.0

static var _tex: Texture2D
static var _veil_tex: Texture2D


## Une case du tableau qui s'écrit à la craie : la valeur ou le nombre d'âmes d'une colonne.
class Cell:
	var key: String = "\n"            # ce que la case montre ou est en train d'écrire ("\n" : rien de posé encore)
	var want: String = "\n"           # ce que le jeu demande (relu dix fois par seconde)
	var lay: Dictionary = {}          # sa mise en page : {"s", "x", "fs", "arrow", "ax"} (+ "xs" une fois mesurée)
	var old: Dictionary = {}          # ce qui est sur l'ardoise au début du geste, et qui s'efface
	var busy: bool = false            # le geste est en cours (attente de son tour, chiffon, craie, pose)
	var gesture: bool = true          # false : mouvements réduits, un fondu
	var cut: bool = false             # la craie s'est arrêtée en chemin (la valeur a rechangé) : la case sera reprise
	var veiled: bool = false          # le coup de chiffon de ce geste a déjà laissé son voile
	var t: float = 0.0                # temps du geste ; négatif : la case attend son tour
	var te: float = 0.0               # durées : chiffon, pause, écriture, pose ; fin du geste
	var tp: float = 0.0
	var tw: float = 0.0
	var ts: float = 0.0
	var total: float = 0.0
	var pre: int = 0                  # signes du début qui ne changent pas
	var arrow_same: bool = true       # la flèche ne change pas
	var ez: Vector2 = Vector2.ZERO    # zone effacée (x de début et de fin) ; vide si x de fin ≤ x de début
	var wz: Vector2 = Vector2.ZERO    # zone réécrite
	var segs: PackedVector2Array = PackedVector2Array()   # signes à écrire, un par un (x de début et de fin)
	var dust_n: int = 0               # grains de poussière déjà lâchés par cette écriture
	# ce que les gestes laissent derrière eux, et qui vit sa vie même si la case est reprise entre-temps :
	var veils: Array[Vector4] = []    # les voiles des coups de chiffon (x de début, x de fin, durée du coup, âge)
	var grains: Array[Vector4] = []   # la poussière qui tombe (x et y de départ, dérive, âge)

var _cells: Array[Cell] = []
var _posed: bool = false           # les cases ont leur première valeur (posée sans animation)
var _poll: float = 0.0
var _chalk_clock: float = 0.0
var _stagger_at: float = 0.0       # la prochaine case qui change ne part pas avant
var _chalk_live: bool = false
var _lit: Array[float] = [1.0, 1.0, 1.0, 1.0]      # éclat de chaque colonne (0,5 sans âme), en fondu
var _lit_to: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _fill_flash: Color = Color(0, 0, 0, 0)         # fonds de la colonne en cours de dessin (repris par `_mask`)
var _fill_hover: Color = Color(0, 0, 0, 0)


func _init() -> void:
	for i in 8:
		_cells.append(Cell.new())
	_load_art()   # à la création du guichet : le tableau qui apparaît à l'achat de la Bourse ne charge rien pendant le jeu


## Les deux images du tableau, chargées une fois pour toute la session.
static func _load_art() -> void:
	if _tex == null and ResourceLoader.exists(TABLEAU):
		_tex = load(TABLEAU)
	if _veil_tex == null and ResourceLoader.exists(VOILE):
		_veil_tex = load(VOILE)


func area() -> Rect2:
	return RECT


func col_rect(c: int) -> Rect2:
	return Rect2(COL_X0 + c * COL_W, COL_TOP, COL_W, COL_BOTTOM - COL_TOP)


## Première âme de l'émotion `e` dans la file (-1 s'il n'y en a pas).
func first_of(e: int) -> int:
	for i in mini(queue.size(), capacity):
		if int(queue[i].get("emotion", -1)) == e:
			return i
	return -1


func count_of(e: int) -> int:
	var n := 0
	for i in mini(queue.size(), capacity):
		if int(queue[i].get("emotion", -1)) == e:
			n += 1
	return n


func _has_flag(e: int, key: String) -> bool:
	for i in mini(queue.size(), capacity):
		if int(queue[i].get("emotion", -1)) == e and bool(queue[i].get(key, false)):
			return true
	return false


## Une colonne appelle la première âme de son émotion : la file reste celle du guichet (`soul_called(index)`).
func _slot_at(scene_p: Vector2) -> int:
	for c in 4:
		if col_rect(c).has_point(scene_p):
			return first_of(COLS[c])
	return -1


## La ligne du bas : combien d'âmes de l'émotion attendent dans la file (« 1 âme », « 2 âmes » ; rien sans âme).
static func count_text(n: int) -> String:
	if n <= 0:
		return ""
	return "%d %s" % [n, "âme" if n == 1 else "âmes"]


# ------------------------------------------------------------------ la craie : ce qui change, et quand
## Une valeur est en train d'être effacée ou réécrite, ou attend son tour (dans la colonne `c`, ou n'importe où).
func chalk_busy(c: int = -1) -> bool:
	for i in 8:
		if _cells[i].busy and (c < 0 or (i >> 1) == c):
			return true
	return false


## Le geste en cours est un vrai geste (chiffon, craie) ; false : rien en cours, ou le fondu des mouvements réduits.
func chalk_gesture() -> bool:
	for cell in _cells:
		if cell.busy and cell.gesture:
			return true
	return false


## Avancement (0 à 1) de la case de la colonne `c` (`line` 0 : la valeur, 1 : le nombre d'âmes) ; 1 quand elle est posée,
## 0 tant qu'elle attend son tour.
func chalk_progress(c: int, line: int) -> float:
	var cell := _cells[c * 2 + line]
	if not cell.busy:
		return 1.0
	return clampf(cell.t / maxf(cell.total, 0.001), 0.0, 1.0)


## La valeur que la colonne `c` montre, ou est en train d'écrire (« ×1,5 »).
func shown_value(c: int) -> String:
	var cell := _cells[c * 2]
	return _target(c, 0)["s"] if cell.key == "\n" else cell.lay["s"]


## La ligne du bas que la colonne `c` montre, ou est en train d'écrire (« 2 âmes », "" si personne n'attend).
func shown_count(c: int) -> String:
	var cell := _cells[c * 2 + 1]
	return _target(c, 1)["s"] if cell.key == "\n" else cell.lay["s"]


## Largeur de craie visible dans la case, en pixels (le texte et sa flèche). Elle ne varie jamais d'un coup, même quand
## la valeur rechange en plein geste : c'est ce que `craie_test` vérifie image par image. Calculée avec les mêmes
## fronts que le dessin (`_wipe_x`, `_write_at`).
func chalk_ink(c: int, line: int) -> float:
	var cell := _cells[c * 2 + line]
	if cell.key == "\n":
		return _ink(_target(c, line), line, -INF, INF)
	if not cell.busy:
		return _ink(cell.lay, line, -INF, INF)
	if cell.t < 0.0:
		return _ink(cell.old, line, -INF, INF)
	if not cell.gesture:
		return lerpf(_ink(cell.old, line, -INF, INF), _ink(cell.lay, line, -INF, INF), clampf(cell.t / maxf(cell.total, 0.001), 0.0, 1.0))
	if cell.t < cell.te:
		# le chiffon a effacé de `ez.x` jusqu'à lui
		return _ink(cell.old, line, -INF, INF) - _ink(cell.old, line, cell.ez.x, minf(_wipe_x(cell), cell.ez.y))
	# la craie n'a pas encore écrit de sa pointe jusqu'à `wz.y`
	var u := clampf((cell.t - cell.te - cell.tp) / cell.tw, 0.0, 1.0) if cell.tw > 0.0 else 1.0
	return _ink(cell.lay, line, -INF, INF) - _ink(cell.lay, line, maxf(_write_at(cell, u).x, cell.wz.x), cell.wz.y)


## Largeur de craie de la mise en page (son texte, sa flèche) entre les abscisses `x0` et `x1`.
func _ink(lay: Dictionary, line: int, x0: float, x1: float) -> float:
	_measure(lay, line)
	var xs: PackedFloat32Array = lay["xs"]
	var w := maxf(minf(xs[xs.size() - 1], x1) - maxf(xs[0], x0), 0.0)
	if int(lay["arrow"]) != NO_ARROW:
		w += maxf(minf(float(lay["ax"]) + ARROW_TO, x1) - maxf(float(lay["ax"]) - ARROW_FROM, x0), 0.0)
	return w


func animating() -> bool:
	return _chalk_live or super.animating()


func _process(delta: float) -> void:
	_chalk_tick(delta)
	super._process(delta)


## Ce que la case doit montrer, en une clé courte (comparée dix fois par seconde).
func _key(c: int, line: int) -> String:
	var e: int = COLS[c]
	if line == 0:
		return "%s|%d" % [mult_text(value_mult(e)), trend(e)]
	return count_text(count_of(e)) + ("|?" if _has_flag(e, "dossier") else "")


## La mise en page de ce que la case doit montrer : le texte `s`, son bord gauche `x`, sa taille `fs`, et pour la valeur
## la flèche de tendance (`arrow` : 1, 0, -1 ; `ax` : son centre).
func _target(c: int, line: int) -> Dictionary:
	var e: int = COLS[c]
	var cx := col_rect(c).get_center().x
	if line == 0:
		var v := mult_text(value_mult(e))
		# largeur comptée comme si tous les chiffres étaient des « 0 » : quand seul un chiffre change, ni le début de
		# la valeur ni la flèche ne bougent d'un pixel (un « 7 » est plus étroit qu'un « 8 »), et la craie ne reprend
		# que ce chiffre
		var same := ""
		for i in v.length():
			same += "0" if v[i] >= "0" and v[i] <= "9" else v[i]
		var w := Ui.title.get_string_size(same, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS).x
		var x0 := cx - (w + 11.0) * 0.5
		return {"s": v, "x": x0, "fs": VALUE_FS, "arrow": trend(e), "ax": x0 + w + 6.5}
	# un dossier parmi elles : le « ? » rouge prend sa place à gauche
	var s := count_text(count_of(e))
	var cw := Ui.body.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_FS).x
	return {"s": s, "x": cx + (8.0 if _has_flag(e, "dossier") else 0.0) - cw * 0.5, "fs": COUNT_FS, "arrow": NO_ARROW, "ax": 0.0}


## Bord gauche de chaque signe de la mise en page (et le bord droit du dernier), pour savoir quoi effacer et écrire.
func _measure(lay: Dictionary, line: int) -> void:
	if lay.has("xs"):
		return
	var f: Font = Ui.title if line == 0 else Ui.body
	var s: String = lay["s"]
	var xs := PackedFloat32Array()
	for i in s.length() + 1:
		xs.append(float(lay["x"]) + (0.0 if i == 0 else f.get_string_size(s.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, int(lay["fs"])).x))
	lay["xs"] = xs


## La mise en page réduite à ses `n` premiers signes (avec sa flèche si `keep_arrow`) : ce qui reste sur l'ardoise
## quand le chiffon est passé sur la suite, ou ce que la craie a eu le temps d'écrire.
static func _cut_lay(lay: Dictionary, n: int, keep_arrow: bool) -> Dictionary:
	var xs: PackedFloat32Array = lay["xs"]
	return {"s": String(lay["s"]).substr(0, n), "x": lay["x"], "fs": lay["fs"],
			"arrow": lay["arrow"] if keep_arrow else NO_ARROW, "ax": lay["ax"], "xs": xs.slice(0, n + 1)}


func _chalk_reset() -> void:
	_posed = false
	_chalk_live = false
	for cell in _cells:
		cell.key = "\n"
		cell.busy = false
		cell.cut = false
		cell.veils.clear()
		cell.grains.clear()


func _chalk_tick(delta: float) -> void:
	if freeze or not is_visible_in_tree():
		# tableau figé (captures) ou caché (étage pas encore acheté) : rien ne s'écrit dans le vide
		if _posed:
			_chalk_reset()
		return
	_chalk_clock += delta
	_poll += delta
	if not _posed or _poll >= 0.1:
		_poll = 0.0
		for c in 4:
			_lit_to[c] = 1.0 if count_of(COLS[c]) > 0 else 0.5
			if not _posed:
				_lit[c] = _lit_to[c]
			for line in 2:
				var cell := _cells[c * 2 + line]
				cell.want = _key(c, line)
				if not _posed:
					cell.key = cell.want
					cell.lay = _target(c, line)
		_posed = true
	var live := false
	for c in 4:
		if not is_equal_approx(_lit[c], _lit_to[c]):
			_lit[c] = move_toward(_lit[c], _lit_to[c], delta * 2.5)
			live = true
	var slow := delta / CHALK_SLOW
	for i in 8:
		var cell := _cells[i]
		if cell.busy:
			cell.t += slow if cell.gesture else delta
			if cell.t >= cell.total:
				cell.busy = false
			elif cell.want != cell.key:
				_chalk_bend(cell, i >> 1, i & 1)
		if not cell.busy and (cell.cut or cell.want != cell.key):
			_chalk_start(cell, i >> 1, i & 1)
		if cell.busy and cell.gesture and cell.t >= 0.0:
			_chalk_trail(cell, i & 1)
		_age(cell.veils, slow, CHALK_VEIL)
		_age(cell.grains, slow, CHALK_DUST)
		if cell.busy or not cell.veils.is_empty() or not cell.grains.is_empty():
			live = true
	_chalk_live = live


## Les voiles et la poussière vieillissent (leur âge est leur quatrième nombre), puis disparaissent.
static func _age(list: Array[Vector4], dt: float, life: float) -> void:
	var j := list.size() - 1
	while j >= 0:
		var v := list[j]
		v.w += dt
		if v.w >= life:
			list.remove_at(j)
		else:
			list[j] = v
		j -= 1


## La case change : elle prend son tour derrière celles qui viennent de partir. Reprise après un arrêt de la craie
## (`cut`) : la main est déjà sur la case, elle repart sans attendre.
func _chalk_start(cell: Cell, c: int, line: int) -> void:
	var resumed := cell.cut
	cell.old = cell.lay
	_plan(cell, c, line)
	cell.t = 0.0
	if not cell.busy or resumed:
		return
	var rate := 1.0 / CHALK_SLOW if cell.gesture else 1.0
	_stagger_at = maxf(_stagger_at, _chalk_clock)
	cell.t = (_chalk_clock - _stagger_at) * rate
	_stagger_at += CHALK_STAGGER / rate


## La valeur rechange alors qu'un geste tient déjà la case. La reprise suit ce que ferait une main :
## - la case attend encore son tour : elle écrira directement la dernière valeur ;
## - le chiffon passe : il finit son passage (rien de la nouvelle valeur n'est encore écrit), puis la craie écrit
##   directement la dernière valeur ; s'il faut effacer plus à gauche, le chiffon repasse d'abord ;
## - la craie écrit : elle finit le signe qu'elle trace, se lève, et la case est reprise à partir de ce qui est écrit
##   (`_chalk_cut`) : la valeur périmée n'est pas écrite jusqu'au bout, sauf s'il ne restait que son dernier signe ;
## - le trait se pose, ou mouvements réduits : le geste finit (moins d'une demi-seconde), et la case repart.
## Dans tous les cas, ce qui est sur l'ardoise à cet instant y reste : rien ne saute. Et une case ne retient que la
## dernière valeur demandée : rien ne s'empile.
func _chalk_bend(cell: Cell, c: int, line: int) -> void:
	if cell.t < 0.0:
		_plan(cell, c, line)
	elif not cell.gesture or cell.cut or cell.t < cell.te:
		return
	elif cell.t < cell.te + cell.tp:
		cell.old = _cut_lay(cell.old, cell.pre, cell.arrow_same)
		_plan(cell, c, line)
		cell.t = 0.0
	elif cell.t < cell.te + cell.tp + cell.tw:
		_chalk_cut(cell)


## La craie s'arrête à la fin du signe qu'elle trace : la case ne garde que ce qui est écrit, le trait se pose, la
## craie se lève. Le geste finit là ; `_chalk_tick` fera repartir la case vers la dernière valeur.
func _chalk_cut(cell: Cell) -> void:
	var sum := 0.0
	for s in cell.segs:
		sum += s.y - s.x + 3.0
	var at := clampf((cell.t - cell.te - cell.tp) / cell.tw, 0.0, 1.0) * sum
	var m := 0
	var part := 0.0
	for s in cell.segs:
		part += s.y - s.x + 3.0
		m += 1
		if at <= part:
			break
	if m >= cell.segs.size():
		return        # elle trace le dernier signe : rien à couper, le geste finit
	# les signes du texte passent avant la flèche : les `m` premiers sont du texte
	cell.lay = _cut_lay(cell.lay, cell.pre + m, cell.arrow_same)
	cell.segs.resize(m)
	cell.wz = Vector2(cell.wz.x, cell.segs[m - 1].y)
	cell.tw *= part / sum
	cell.total = cell.te + cell.tp + cell.tw + cell.ts
	cell.dust_n = mini(cell.dust_n, _dust_count(cell))
	cell.cut = true


## Prépare le geste de la case, de ce qui est sur l'ardoise (`old`) à ce que le jeu demande : ce qui s'efface (à partir
## du premier signe qui change), ce qui s'écrit, et les durées. Ne touche pas au temps de la case.
func _plan(cell: Cell, c: int, line: int) -> void:
	cell.want = _key(c, line)
	cell.key = cell.want
	cell.lay = _target(c, line)
	cell.cut = false
	cell.veiled = false
	cell.dust_n = 0
	_measure(cell.old, line)
	_measure(cell.lay, line)
	var o: Dictionary = cell.old
	var n: Dictionary = cell.lay
	var os: String = o["s"]
	var ns: String = n["s"]
	var oxs: PackedFloat32Array = o["xs"]
	var nxs: PackedFloat32Array = n["xs"]
	var pre := 0
	while pre < mini(os.length(), ns.length()) and os[pre] == ns[pre] and absf(oxs[pre] - nxs[pre]) <= 0.75:
		pre += 1
	cell.pre = pre
	cell.ez = Vector2(oxs[pre], oxs[os.length()]) if pre < os.length() else Vector2.ZERO
	cell.wz = Vector2(nxs[pre], nxs[ns.length()]) if pre < ns.length() else Vector2.ZERO
	cell.segs = PackedVector2Array()
	for i in range(pre, ns.length()):
		cell.segs.append(Vector2(nxs[i], nxs[i + 1]))
	var oa := int(o["arrow"])
	var na := int(n["arrow"])
	cell.arrow_same = oa == na and (oa == NO_ARROW or absf(float(o["ax"]) - float(n["ax"])) <= 0.75)
	if not cell.arrow_same:
		if oa != NO_ARROW:
			cell.ez = _join(cell.ez, Vector2(float(o["ax"]) - ARROW_FROM, float(o["ax"]) + ARROW_TO))
		if na != NO_ARROW:
			cell.wz = _join(cell.wz, Vector2(float(n["ax"]) - ARROW_FROM, float(n["ax"]) + ARROW_TO))
			cell.segs.append(Vector2(float(n["ax"]) - ARROW_FROM, float(n["ax"]) + ARROW_TO))
	var erase := cell.ez.y > cell.ez.x
	var write := cell.wz.y > cell.wz.x
	cell.gesture = not Access.reduced_motion
	if cell.gesture:
		# un seul signe : un geste plus court
		var k := lerpf(0.62, 1.0, clampf(maxf(cell.ez.y - cell.ez.x, cell.wz.y - cell.wz.x) / 26.0, 0.0, 1.0))
		cell.te = CHALK_ERASE * k if erase else 0.0
		cell.tp = CHALK_PAUSE if erase and write else 0.0
		cell.tw = CHALK_WRITE * k if write else 0.0
		cell.ts = CHALK_SET if write else 0.0
		cell.total = cell.te + cell.tp + cell.tw + cell.ts
	else:
		cell.te = CHALK_FADE if erase else 0.0
		cell.tp = 0.0
		cell.tw = CHALK_FADE if write else 0.0
		cell.ts = 0.0
		cell.total = maxf(cell.te, 0.6 * cell.te + cell.tw)
	cell.busy = cell.total > 0.0


## Ce que le geste laisse derrière lui : le voile, dès que le chiffon part ; la poussière, lâchée grain après grain
## pendant que la craie écrit.
func _chalk_trail(cell: Cell, line: int) -> void:
	if cell.te > 0.0 and not cell.veiled:
		cell.veiled = true
		cell.veils.append(Vector4(cell.ez.x, cell.ez.y, cell.te, cell.t))
	var tw := cell.t - cell.te - cell.tp
	if cell.tw <= 0.0 or tw < 0.0:
		return
	var n := _dust_count(cell)
	var u := clampf(tw / cell.tw, 0.0, 1.0)
	var base := VALUE_Y if line == 0 else COUNT_Y
	while cell.dust_n < mini(int(u * n + 0.5), n):
		var uj := (cell.dust_n + 0.5) / float(n)
		var pj := _write_at(cell, uj)
		# chaque case sème sa poussière à sa façon
		var hx := fposmod(sin(float(int(cell.wz.x) + line * 7 + cell.dust_n * 13) * 12.9898) * 43758.5453, 1.0) - 0.5
		cell.grains.append(Vector4(pj.x, base + 1.0 - 9.0 * pj.y, hx, maxf(u - uj, 0.0) * cell.tw))
		cell.dust_n += 1


## Nombre de grains de poussière d'une écriture : plus elle est longue, plus il en tombe.
static func _dust_count(cell: Cell) -> int:
	return mini(2 + int(round((cell.wz.y - cell.wz.x) / 9.0)), 6)


static func _join(a: Vector2, b: Vector2) -> Vector2:
	if a.y <= a.x:
		return b
	return Vector2(minf(a.x, b.x), maxf(a.y, b.y))


## Où en est le chiffon : il part un peu avant la zone, la dépasse un peu, et ralentit en arrivant.
static func _wipe_x(cell: Cell) -> float:
	var u := clampf(cell.t / maxf(cell.te, 0.001), 0.0, 1.0)
	return lerpf(cell.ez.x - 2.0, cell.ez.y + 2.0, 1.0 - (1.0 - u) * (1.0 - u))


## Où en est la pointe de craie à la part `u` (0 à 1) de l'écriture : `x` son abscisse, `y` sa hauteur dans la ligne
## (0 en bas, 1 en haut). Elle trace chaque signe d'un trait, avec un temps d'arrêt entre deux, comme une main.
func _write_at(cell: Cell, u: float) -> Vector2:
	var n := cell.segs.size()
	if n == 0:
		return Vector2(cell.wz.x, 0.5)
	var sum := 0.0
	for s in cell.segs:
		sum += s.y - s.x + 3.0
	var at := clampf(u, 0.0, 1.0) * sum
	for s in cell.segs:
		var share := s.y - s.x + 3.0
		if at <= share:
			var v := smoothstep(0.0, 1.0, at / share)
			return Vector2(lerpf(s.x, s.y, v), sin(PI * v))
		at -= share
	return Vector2(cell.wz.y, 0.0)


# ------------------------------------------------------------------ le dessin
func _draw_board() -> void:
	_load_art()
	if _tex != null:
		draw_texture_rect(_tex, RECT, false)
	var he := hover_emotion()
	var flash_e := int(leaving.get("emotion", -1)) if pick_t < 1.0 else -1
	for c in 4:
		var e: int = COLS[c]
		var r := col_rect(c)
		var cx := r.get_center().x
		var a: float = _lit[c] if _posed else (1.0 if count_of(e) > 0 else 0.5)
		_fill_flash = Color(0, 0, 0, 0)
		_fill_hover = Color(0, 0, 0, 0)
		if e == flash_e:
			# l'âme vient d'être appelée : la colonne s'éclaire puis s'apaise
			var k := 1.0 - pick_t
			_fill_flash = Color(HOVER_LIGHT, 0.32 * k)
			draw_rect(r.grow(-1.5), _fill_flash)
		if e == he or _has_flag(e, "chosen"):
			if e == he:
				_fill_hover = Color(CHALK, 0.07)
				draw_rect(r.grow(-1.5), _fill_hover)
			var pts := Sketch.rrect_pts(r.grow(-2.0), 3.0)
			pts.append(pts[0])
			draw_polyline(pts, HOVER_LIGHT, 1.8, true)
		# le nom, à la couleur de l'aura
		var col: Color = ItemsData.EMOTIONS[e]["color"]
		col = col.lerp(CHALK, NAME_TINT[e])
		_centered(Ui.body, String(ItemsData.EMOTIONS[e]["name"]), cx, NAME_Y, NAME_FS, Color(col, a))
		# ce que rapporte une de ses âmes, et la tendance de la Bourse
		_draw_cell(c, 0, a)
		# combien de ses âmes attendent ; un dossier parmi elles : le « ? » rouge devant le nombre
		_draw_cell(c, 1, 0.78)
		if _has_flag(e, "dossier"):
			_mark(Vector2(r.position.x + 10.0, COUNT_Y - 5.0), 0.42)


## Une case : posée, elle se dessine d'un trait ; pendant le geste, le chiffon efface l'ancienne puis la craie écrit la
## nouvelle (le texte est dessiné en entier, puis caché là où il n'est plus, ou pas encore). Par-dessus : la poussière
## et les voiles que les gestes ont laissés.
func _draw_cell(c: int, line: int, a: float) -> void:
	var cell := _cells[c * 2 + line]
	if cell.key == "\n":
		_draw_lay(_target(c, line), line, a, true)
		return
	var base := VALUE_Y if line == 0 else COUNT_Y
	var top := base - LINE_UP
	var bottom := base + LINE_DOWN
	var t := cell.t
	if not cell.busy:
		_draw_lay(cell.lay, line, a, true)
	elif t < 0.0:
		_draw_lay(cell.old, line, a, true)
	elif not cell.gesture:
		# mouvements réduits : l'ancienne s'éteint, la nouvelle paraît ; ce qui ne change pas ne bouge pas
		if cell.te > 0.0:
			_draw_lay(cell.old, line, a * (1.0 - smoothstep(0.0, cell.te, t)), not cell.arrow_same)
		if cell.tw > 0.0:
			_draw_lay(cell.lay, line, a * smoothstep(0.6 * cell.te, 0.6 * cell.te + cell.tw, t), not cell.arrow_same)
		if cell.pre > 0:
			var f: Font = Ui.title if line == 0 else Ui.body
			draw_string(f, Vector2(float(cell.lay["x"]), base), String(cell.lay["s"]).substr(0, cell.pre),
					HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell.lay["fs"]), Color(CHALK, a))
		if cell.arrow_same and int(cell.lay["arrow"]) != NO_ARROW:
			_arrow(Vector2(float(cell.lay["ax"]), VALUE_Y - 5.5), int(cell.lay["arrow"]), a)
	elif t < cell.te:
		# le coup de chiffon, de gauche à droite
		var xe := _wipe_x(cell)
		_draw_lay(cell.old, line, a, true)
		_mask(c, cell.ez.x - 0.6, minf(xe, cell.ez.y + 0.8), top, bottom, 1.0)
		_mask(c, xe, minf(xe + 1.5, cell.ez.y + 0.8), top, bottom, 0.6)
		_mask(c, xe + 1.5, minf(xe + 3.0, cell.ez.y + 0.8), top, bottom, 0.3)
	else:
		# l'ardoise nue, puis la craie : chaque signe paraît derrière la pointe, le haut du trait un peu en avance
		var tw0 := cell.te + cell.tp
		var u := clampf((t - tw0) / cell.tw, 0.0, 1.0) if cell.tw > 0.0 else 1.0
		var fresh := 1.0 if t < tw0 + cell.tw else clampf(1.0 - (t - tw0 - cell.tw) / maxf(cell.ts, 0.001), 0.0, 1.0)
		_draw_lay(cell.lay, line, a, true)
		if fresh > 0.0 and cell.tw > 0.0:
			_draw_fresh(cell, line, a * 0.34 * fresh)
		if u < 1.0:
			var p := _write_at(cell, u)
			var right := cell.wz.y + 0.8
			var h := (bottom - top) / 3.0
			for b in 3:
				var xb := p.x + 1.3 * (1 - b)
				_mask(c, xb, right, top + h * b, top + h * (b + 1), 1.0)
				_mask(c, xb - 1.4, xb, top + h * b, top + h * (b + 1), 0.5)
		if cell.tw > 0.0:
			_draw_stick(cell, t - tw0, base)
	# la poussière fine qui tombe de la craie en s'éteignant
	for g in cell.grains:
		draw_circle(Vector2(g.x + g.z * (2.0 + 5.0 * g.w), g.y + 6.0 * g.w + 20.0 * g.w * g.w), 0.8,
				Color(CHALK, 0.5 * a * (1.0 - g.w / CHALK_DUST)), true, -1.0, true)
	# les voiles de craie que le chiffon a laissés, qui pâlissent
	if _veil_tex != null:
		var ts := Vector2(_veil_tex.get_size())
		for v in cell.veils:
			var u := clampf(v.w / maxf(v.z, 0.001), 0.0, 1.0)
			var front := lerpf(v.x - 2.0, v.y + 2.0, 1.0 - (1.0 - u) * (1.0 - u))      # jusqu'où le chiffon est passé
			var full := Rect2(v.x - 4.0, top + 1.0, v.y - v.x + 8.0, bottom - top - 2.0)
			var part := clampf((front + 2.0 - full.position.x) / full.size.x, 0.0, 1.0)
			if part > 0.0:
				draw_texture_rect_region(_veil_tex, Rect2(full.position, Vector2(full.size.x * part, full.size.y)),
						Rect2(0.0, 0.0, ts.x * part, ts.y), Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.18, 1.0, v.w / CHALK_VEIL)))


## Le texte de la mise en page, et sa flèche si `with_arrow`.
func _draw_lay(lay: Dictionary, line: int, a: float, with_arrow: bool) -> void:
	if a <= 0.0:
		return
	var s: String = lay["s"]
	if s != "":
		draw_string(Ui.title if line == 0 else Ui.body, Vector2(float(lay["x"]), VALUE_Y if line == 0 else COUNT_Y), s,
				HORIZONTAL_ALIGNMENT_LEFT, -1, int(lay["fs"]), Color(CHALK, a))
	if with_arrow and int(lay["arrow"]) != NO_ARROW:
		_arrow(Vector2(float(lay["ax"]), VALUE_Y - 5.5), int(lay["arrow"]), a)


## La craie fraîche : les signes qui viennent d'être écrits, repassés à peine décalés (le trait est plus gras, puis se pose).
func _draw_fresh(cell: Cell, line: int, a: float) -> void:
	var s: String = cell.lay["s"]
	var xs: PackedFloat32Array = cell.lay["xs"]
	var f: Font = Ui.title if line == 0 else Ui.body
	var base := VALUE_Y if line == 0 else COUNT_Y
	for i in range(cell.pre, s.length()):
		if s[i] != " ":
			draw_string(f, Vector2(xs[i] + 0.45, base - 0.3), s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell.lay["fs"]), Color(CHALK, a))


## Le bout de craie qui écrit (tenu par personne) : il arrive, écrit, puis se lève pendant que le trait se pose.
## `tw` : temps depuis le début de l'écriture.
func _draw_stick(cell: Cell, tw: float, base: float) -> void:
	if tw >= cell.tw + cell.ts:
		return
	var u := clampf(tw / cell.tw, 0.0, 1.0)
	var p := _write_at(cell, u)
	var lift := clampf((tw - cell.tw) / maxf(cell.ts, 0.001), 0.0, 1.0)
	var k := smoothstep(0.0, 0.07, tw) * (1.0 - lift)
	var tip := Vector2(p.x + 0.6, base - 2.0 - 9.0 * p.y) + Vector2(2.5, -3.5) * lift
	var dir := Vector2(0.50, -0.87)
	# un bout de craie court et épais, avec son ombre sur l'ardoise : un objet devant le tableau, pas un signe de plus
	draw_line(tip + Vector2(1.3, 1.7) + dir * 1.0, tip + Vector2(1.3, 1.7) + dir * 8.5, Color(Sketch.SHADOW, 0.30 * k), 3.4, true)
	draw_line(tip, tip + dir * 8.5, Color(STICK, k), 3.4, true)
	draw_line(tip + dir * 0.4, tip + dir * 1.6, Color(CHALK.darkened(0.12), k), 3.4, true)


## Repose un morceau de l'ardoise (de `x0` à `x1`, entre `top` et `bottom`) par-dessus ce qui est écrit : c'est ainsi que
## le chiffon efface et que la craie n'a pas encore écrit. Les fonds de la colonne (appel, survol) sont reposés aussi ;
## son cadre n'est jamais touché.
func _mask(c: int, x0: float, x1: float, top: float, bottom: float, alpha: float) -> void:
	if _tex == null:
		return
	var r := col_rect(c)
	x0 = maxf(x0, r.position.x + 3.2)
	x1 = minf(x1, r.end.x - 3.2)
	if x1 <= x0:
		return
	var dst := Rect2(x0, top, x1 - x0, bottom - top)
	var k := Vector2(_tex.get_size()) / RECT.size
	draw_texture_rect_region(_tex, dst, Rect2((dst.position - RECT.position) * k, dst.size * k), Color(1.0, 1.0, 1.0, alpha), false, false)
	if _fill_flash.a > 0.0:
		draw_rect(dst, Color(_fill_flash, _fill_flash.a * alpha))
	if _fill_hover.a > 0.0:
		draw_rect(dst, Color(_fill_hover, _fill_hover.a * alpha))


func _centered(f: Font, s: String, cx: float, base: float, fs: int, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(cx - w * 0.5, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Flèche de tendance de la Bourse : vers le haut (monte), vers le bas (baisse), à plat (étale).
func _arrow(c: Vector2, t: int, a: float) -> void:
	var col := ARROW_UP if t > 0 else (ARROW_DOWN if t < 0 else ARROW_FLAT)
	col.a = a
	var dir := Vector2(0.0, -1.0) if t > 0 else (Vector2(0.0, 1.0) if t < 0 else Vector2(1.0, 0.0))
	var side := Vector2(-dir.y, dir.x)
	var tip := c + dir * 5.5
	var tail := c - dir * 5.0
	draw_line(tail, tip - dir * 2.0, col, 2.0, true)
	draw_colored_polygon(PackedVector2Array([tip, tip - dir * 4.2 + side * 3.4, tip - dir * 4.2 - side * 3.4]), col)


## Le « ? » rouge des Dossiers Prioritaires (le même qu'au-dessus de leur tête), centré en `c` (scène), à l'échelle `k`.
func _mark(c: Vector2, k: float) -> void:
	var red: Color = Access.alert_col if Access.high_contrast else Sketch.STAMP.darkened(0.22)
	draw_set_transform(c - position, -0.14, Vector2(k, k))
	draw_circle(Vector2.ZERO, 17.0, Access.paper(Sketch.CREAM))
	draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 28, red, 2.6, true)
	draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Color(red, 0.35), 1.0, true)
	var fs := 26
	var w := Ui.title.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(Ui.title, Vector2(-w * 0.5, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, red)
	draw_set_transform(-position)
