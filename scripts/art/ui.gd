class_name Ui
extends RefCounted
## Polices et constantes d'interface partagées.
## - title : Special Elite (machine à écrire) — titres, tampons, étiquettes de formulaire.
## - body  : Patrick Hand (écriture manuscrite) — texte courant, nombres, boutons.
## - hand  : Caveat — annotations griffonnées, petites notes.

static var title: Font = load("res://fonts/SpecialElite-Regular.ttf")
static var body: Font = load("res://fonts/PatrickHand-Regular.ttf")
static var hand: Font = load("res://fonts/Caveat.ttf")

## Zone de contenu d'un écran plein (Atelier, Compétences, Dossiers, Options) : Rect2 relatif à l'overlay.
const VIEW_RECT := Rect2(24.0, 84.0, 832.0, 612.0)


# --- Navigation clavier partagée (écrans pleins dessinés à la main : pas de nœuds enfants focalisables) -------
# Principe : la vue prend le focus à l'ouverture (`kb_enable`), garde un index d'élément (-1 = anneau caché) et
# passe chaque touche à `kb_nav` avec la liste de ses rectangles (Rect2() de taille nulle = élément absent).
# Flèches : déplacement vers l'élément le plus proche dans la direction ; Entrée / Espace : activer.
# La première touche ne fait qu'afficher l'anneau (jamais d'action à l'aveugle). Une souris qui clique le cache.

const KB_IGNORED := -2   # `kb_nav` : la touche ne concerne pas la navigation (ne pas la consommer)

## Vue qui détient actuellement le focus clavier (le tapis ignore alors Espace et → : voir Counter._is_holding).
static var kb_owner: Control = null


## Rend une vue navigable au clavier : focus à l'ouverture, `kb_owner` tenu à jour, redessin aux changements de focus.
static func kb_enable(v: Control) -> void:
	v.focus_mode = Control.FOCUS_ALL
	v.focus_entered.connect(func() -> void:
		kb_owner = v
		v.queue_redraw())
	v.focus_exited.connect(func() -> void:
		if kb_owner == v:
			kb_owner = null
		v.queue_redraw())
	v.visibility_changed.connect(func() -> void:
		if v.is_visible_in_tree():
			v.grab_focus.call_deferred())


## true si le clavier est tenu par une vue vivante (et visible).
static func kb_busy() -> bool:
	return kb_owner != null and is_instance_valid(kb_owner) and kb_owner.is_visible_in_tree()


## Direction d'une flèche (écho compris : maintenir une flèche règle un curseur) ; Vector2.ZERO sinon.
static func kb_dir(event: InputEvent) -> Vector2:
	if not (event is InputEventKey):
		return Vector2.ZERO
	if event.is_action_pressed("ui_left", true):
		return Vector2.LEFT
	if event.is_action_pressed("ui_right", true):
		return Vector2.RIGHT
	if event.is_action_pressed("ui_up", true):
		return Vector2.UP
	if event.is_action_pressed("ui_down", true):
		return Vector2.DOWN
	return Vector2.ZERO


## Entrée ou Espace (sans répétition).
static func kb_accept(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select")


## Premier élément présent (-1 s'il n'y en a aucun).
static func kb_first(rects: Array) -> int:
	for i in rects.size():
		if (rects[i] as Rect2).size != Vector2.ZERO:
			return i
	return -1


## Élément voisin dans la direction `dir` : le plus proche vers l'avant, un écart latéral comptant double.
static func kb_step(rects: Array, cur: int, dir: Vector2) -> int:
	if cur < 0 or cur >= rects.size():
		return kb_first(rects)
	var c: Vector2 = (rects[cur] as Rect2).get_center()
	var best := cur
	var best_score := INF
	for i in rects.size():
		var r: Rect2 = rects[i]
		if i == cur or r.size == Vector2.ZERO:
			continue
		var d: Vector2 = r.get_center() - c
		var along := d.dot(dir)
		if along <= 1.0:
			continue
		var score := along + 2.0 * absf(d.dot(dir.orthogonal()))
		if score < best_score:
			best_score = score
			best = i
	return best


## Traite une touche. Renvoie (nouvel index, index activé ou -1) ; (cur, KB_IGNORED) si la touche ne concerne pas
## la navigation. Anneau caché (cur < 0) : la première touche l'affiche sur le premier élément sans rien activer.
static func kb_nav(event: InputEvent, rects: Array, cur: int) -> Vector2i:
	var dir := kb_dir(event)
	var acc := kb_accept(event)
	if dir == Vector2.ZERO and not acc:
		return Vector2i(cur, KB_IGNORED)
	if cur < 0 or cur >= rects.size() or (rects[cur] as Rect2).size == Vector2.ZERO:
		return Vector2i(kb_first(rects), -1)
	if acc:
		return Vector2i(cur, cur)
	return Vector2i(kb_step(rects, cur, dir), -1)


## Anneau de focus (même style que PaperButton) : contour ardoise épais, décollé de l'élément, sans ombre.
static func focus_ring(ci: CanvasItem, r: Rect2, radius: float = 10.0, sd: float = 130.0) -> void:
	Sketch.rrect(ci, r.grow(3.0), radius + 1.0, Sketch.CLEAR, Access.accent_col, 3.0, sd, false)
