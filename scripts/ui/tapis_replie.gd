class_name TapisReplie
extends Node
## Le tapis quand le registre se replie (agent trappe, 12 déc. 2026 ; l'utilisateur : « quand le menu est replié, les
## objets arrivent sur tout le tapis. Là ils arrivent au milieu, du coup c'est moche »). Enfant du guichet (Counter).
##
## Registre ouvert, rien ne change : les objets sont rognés à x 880 et la boucle du tapis garde les n cases de sa
## composition (Counter._build_belt : même nombre d'objets en vue, même écart, même attente de l'objet attendu).
## Dès qu'il commence à se replier (`Background.corner_shown`) :
##   - la découpe des objets (Counter.belt_clip) suit le bord du registre, jusqu'au rideau de la trappe des réserves
##     (TrappeData.MOUTH_X) : ce qu'il couvrait se découvre à mesure qu'il glisse, rien ne paraît d'un coup ; quand il
##     revient, les objets repassent sous lui de même. Mouvements réduits : elle va jusqu'au rideau tant que le coin se
##     voit (le registre s'efface et reparaît sur place : ce qu'il couvre se voit à travers lui) ;
##   - la boucle s'allonge, au même pas, d'assez de cases pour la bande visible jusqu'au rideau (`want`) : des leurres
##     de plus (mêmes règles que la composition : jamais l'objet attendu ni un objet qu'on pourrait confondre avec lui,
##     jamais deux fois le même, autant de la même émotion), posés tout au bout de la file, encore cachés sous le
##     registre ; ils entrent en scène par la droite comme les autres. Rien d'autre ne bouge.
## Rouvert (tout à fait : `corner_shown` faux), elle raccourcit : une case en trop s'en va quand elle est tout au bout
## de la file, cachée sous le registre, et jamais celle de l'objet attendu (on attend alors qu'un autre objet y passe).
## L'objet que la pince tient ou suit n'est jamais touché : ce n'est qu'une copie (ItemFlight), et l'objet du tapis
## qu'elle a pris est invisible, sur sa case, près d'elle.
## Une âme qui arrive registre replié : ses objets gardent la place qu'ils auraient registre ouvert, comptée depuis la
## pince (l'objet attendu y arrive aussi vite) ; les cases de plus viennent après eux.
## Ce nœud passe après le registre à chaque image (process_priority) : la découpe suit son bord à la même image ; et
## même en pause (le registre glisse encore quand les Réglages le rappellent, ou s'il se repliait à ce moment-là).

const OPEN_CLIP := 880.0        # registre ouvert : la découpe des objets (Counter.BELT_INNER, DecorData.BELT_CLIP)

var base_n: int = 0             # les cases de la boucle registre ouvert (sa composition)
var step: float = 166.0         # leur pas (px)
var builds: int = 0             # compositions vues (les tests reconnaissent ainsi une âme nouvelle)
var _fold: PapierFold = null    # le registre (le nœud « Registre » de la scène principale, voisin du guichet)


func _init() -> void:
	name = "TapisReplie"
	process_priority = 1
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var c := get_parent() as Counter
	if c != null:
		tick(c)


## La boucle vient d'être composée (fin de Counter._build_belt) : registre replié ou qui se replie, on l'allonge
## aussitôt (les objets de la composition gardent leur distance à la pince).
func built(c: Counter) -> void:
	builds += 1
	base_n = c._belt_n
	step = c._belt_len / maxf(base_n, 1)
	_set_clip(c)
	if c._belt_n < want():
		_grow(c, want() - c._belt_n, true)


## Chaque image, après que le tapis a avancé et que le registre a glissé.
func tick(c: Counter) -> void:
	_set_clip(c)
	var w := want()
	if c._belt_n < w:
		_grow(c, w - c._belt_n, false)
	elif c._belt_n > w:
		_shrink(c, c._belt_n - w)


## Le nombre de cases voulu : registre ouvert, celles de la composition ; replié, assez pour toute la bande visible
## jusqu'au rideau, plus une case (un objet qui repasse à droite y entre caché), au même pas.
func want() -> int:
	if not Background.corner_shown or base_n <= 0:
		return base_n
	return clampi(ceili((TrappeData.MOUTH_X + Counter.ITEM_W) / step - 0.001), base_n, Counter.MAX_BELT)


## Le bord droit de la découpe des objets : x 880 registre ouvert, puis le bord du registre (qui glisse), jusqu'au
## rideau de la trappe. Mouvements réduits : le rideau tant que le coin se voit.
func clip_x(c: Counter) -> float:
	if not Background.corner_shown:
		return OPEN_CLIP
	if Access.reduced_motion:
		return TrappeData.MOUTH_X
	if _fold == null or not is_instance_valid(_fold):
		var p := c.get_parent()
		_fold = p.get_node_or_null(^"Registre") as PapierFold if p != null else null
	if _fold == null:
		return TrappeData.MOUTH_X
	return clampf(OPEN_CLIP + _fold.position.x, OPEN_CLIP, TrappeData.MOUTH_X)


func _set_clip(c: Counter) -> void:
	var x := clip_x(c)
	if c.belt_clip.size.x != x:
		c.belt_clip.size = Vector2(x, c.belt_clip.size.y)


## Ajoute `k` cases à la boucle. Sur un tapis qui tourne : tout au bout de la file (à droite de la dernière, au même pas,
## donc encore cachées). À la composition : chaque objet garde sa distance à la pince, les nouvelles cases viennent
## après le dernier.
func _grow(c: Counter, k: int, at_build: bool) -> void:
	var n := c._belt_n
	if n <= 0:
		return
	var ids := _extra_ids(c, k)
	k = mini(ids.size(), Counter.MAX_BELT - n)
	if k <= 0:
		return
	var len0 := c._belt_len
	c._belt_len = len0 + k * step
	if at_build:
		var z := Counter.ZONE_X - Counter.ITEM_W * 0.5   # la case dont le milieu est sous la pince
		var u0 := INF
		for i in n:
			u0 = minf(u0, fposmod(c._belt_x[i] - z, len0))
		for i in n:
			c._belt_x[i] = _x_of(z, fposmod(c._belt_x[i] - z, len0), c._belt_len)
		for j in k:
			c._belt_x[n + j] = _x_of(z, u0 + (n + j) * step, c._belt_len)
	else:
		var x_max := -INF
		for i in n:
			x_max = maxf(x_max, c._belt_x[i])
		for j in k:
			c._belt_x[n + j] = x_max + (j + 1) * step
	for j in k:
		var v := c.belt_items[n + j]
		v.rotation = 0.0
		v.visible = true
		v.item_id = int(ids[j])
		v.broken = false
		v.special = false
		v.dim = false
	c._belt_n = n + k
	for i in c._belt_n:
		c.belt_items[i].position = Vector2(c._belt_x[i], -4.0)


## L'abscisse d'une case à la distance `u` de la pince (le long du tapis), dans une boucle de longueur `length`.
static func _x_of(z: float, u: float, length: float) -> float:
	return fposmod(z + u + Counter.ITEM_W, length) - Counter.ITEM_W


## Retire jusqu'à `k` cases, une à une : celle du bout de la file (la plus à droite), si elle est cachée et n'est pas
## celle de l'objet attendu ; sinon on attend une prochaine image. Rien d'autre ne bouge : le pas reste le même partout.
func _shrink(c: Counter, k: int) -> void:
	for _r in k:
		var n := c._belt_n
		var last := -1
		var x_max := -INF
		for i in n:
			if c._belt_x[i] > x_max:
				x_max = c._belt_x[i]
				last = i
		if last < 0 or x_max < c.belt_clip.size.x:
			return
		var v := c.belt_items[last]
		if v.item_id == c.target_item:
			return
		if last != n - 1:   # la case retirée passe en dernière position : les autres gardent leur objet et leur place
			c.belt_items[last] = c.belt_items[n - 1]
			c.belt_items[n - 1] = v
			var x := c._belt_x[last]
			c._belt_x[last] = c._belt_x[n - 1]
			c._belt_x[n - 1] = x
		v.visible = false
		c._belt_n = n - 1
		c._belt_len -= step


## `k` leurres de plus : ni l'objet attendu, ni un objet qu'on pourrait confondre avec lui, ni un objet déjà sur le
## tapis ; autant de la même émotion que l'âme, en proportion, que parmi les leurres déjà là.
func _extra_ids(c: Counter, k: int) -> Array:
	var on := {}
	var decoys := 0
	var sims := 0
	for i in c._belt_n:
		var id := c.belt_items[i].item_id
		on[id] = true
		if id != c.target_item:
			decoys += 1
			if c._item_emotion(id) == c.spirit_emotion:
				sims += 1
	var similar: Array = []
	var others: Array = []
	for id in ItemsData.ITEMS.size():
		if id == c.target_item or on.has(id) or ItemsData.confusable(c.target_item, id):
			continue
		if c._item_emotion(id) == c.spirit_emotion:
			similar.append(id)
		else:
			others.append(id)
	similar.shuffle()
	others.shuffle()
	var want_sim := mini(roundi(k * float(sims) / maxf(decoys, 1)), similar.size())
	var out: Array = similar.slice(0, want_sim)
	out.append_array(others.slice(0, k - out.size()))
	if out.size() < k:
		out.append_array(similar.slice(want_sim, want_sim + k - out.size()))
	out.shuffle()
	return out
