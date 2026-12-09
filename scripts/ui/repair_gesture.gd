class_name RepairGesture
extends Node2D
## Base des gestes de réparation de l'Atelier (recoudre, polir, remonter, défroisser ; recoller garde ses fragments).
## n étapes, une par « fragment » du travail : chaque étape faite à la main appelle Game.job_piece_placed(), comme un
## fragment posé, et le stagiaire assembleur en fait une d'office (auto_step). Même déroulé, même récompense.
## Le nœud est posé au coin du carré de l'objet (SQ_ORIGIN de la vue) : coordonnées locales de 0 à `side`.
## Mains Douces : un geste qui se promène (plus de SLIP_TRAVEL px) sans rien réparer est un faux pas ; un clic sans
## bouger, jamais. Clavier : flèches = cible suivante ou précédente ; Entrée ou Espace = choisir, puis faire l'étape.

const SLIP_TRAVEL := 140.0
const SPARK_DUR := 0.8

var side: float = 270.0
var n: int = 4
var done: int = 0
var prog := PackedFloat32Array()      # avancement de chaque cible, 0..1
var done_at := PackedFloat32Array()   # instant (horloge _now) où la cible a été finie, -1 sinon
var sel: int = -1                     # cible choisie au clavier
var t: float = 0.0                    # horloge des petits mouvements d'attente (figée en mouvements réduits)
var rng := RandomNumberGenerator.new()
var _now: float = 0.0                 # horloge réelle (durée des éclats, même en mouvements réduits)
var _overlay: Node2D
var _press := false
var _travel := 0.0
var _gain := false
var _last := Vector2.ZERO


## tex : l'image agrandie de l'objet (SubViewport, couleurs prémultipliées, d'où `mat`) ; uv0 : coin du carré dans la
## texture, avant le facteur `ss`. Les `p_done` premières étapes sont déjà faites (réparation reprise).
func setup(p_side: float, tex: Texture2D, uv0: Vector2, ss: float, mat: Material, p_n: int, p_done: int, p_seed: int) -> void:
	side = p_side
	n = maxi(1, p_n)
	rng.seed = p_seed
	prog.resize(n)
	prog.fill(0.0)
	done_at.resize(n)
	done_at.fill(-1.0)
	var art := Polygon2D.new()   # l'objet entier, sans plaque : le bois de l'établi se voit autour
	var sq := PackedVector2Array([Vector2.ZERO, Vector2(side, 0.0), Vector2(side, side), Vector2(0.0, side)])
	art.polygon = sq
	var uvs := PackedVector2Array()
	for p in sq:
		uvs.append((p + uv0) * ss)
	art.uv = uvs
	art.texture = tex
	art.material = mat
	add_child(art)
	_overlay = Node2D.new()      # au-dessus de l'objet : les marques du geste
	_overlay.draw.connect(_on_overlay_draw)
	add_child(_overlay)
	_layout()
	for i in mini(p_done, n):
		_finish(i, false)
		done_at[i] = -1.0


func _on_overlay_draw() -> void:
	_paint(_overlay)


# ---------------------------------------------------------------- à fournir par chaque variante

func _layout() -> void:
	pass


## Position de la cible i, en coordonnées LOCALES.
func _target(_i: int) -> Vector2:
	return Vector2(side, side) * 0.5


func _paint(_c: CanvasItem) -> void:
	pass


func _on_press(_p: Vector2) -> void:
	pass


func _on_drag(_a: Vector2, _b: Vector2) -> void:
	pass


func _over(_p: Vector2) -> bool:
	return false


## Vrai si les étapes se font dans l'ordre (une couture se coud point après point).
func _in_order() -> bool:
	return false


# ---------------------------------------------------------------- commun

## Position de la cible i dans la vue (pour la vue et les tests).
func target_pos(i: int) -> Vector2:
	return position + _target(i)


func next_target() -> int:
	for i in n:
		if prog[i] < 1.0:
			return i
	return -1


func is_complete() -> bool:
	return done >= n


## Avance la cible i à la main ; l'étape finie compte une pièce (Game.job_piece_placed).
func add(i: int, amount: float) -> void:
	if i < 0 or i >= n or prog[i] >= 1.0 or amount <= 0.0:
		return
	if _in_order() and i != next_target():
		return
	_gain = true
	prog[i] = minf(1.0, prog[i] + amount)
	if prog[i] >= 1.0:
		_finish(i, true)
	redraw()


## Appelé une seule fois par cible : par `add` quand elle atteint 1, ou par `setup` pour une réparation reprise.
func _finish(i: int, by_hand: bool) -> void:
	prog[i] = 1.0
	done_at[i] = _now
	done += 1
	if sel == i:
		sel = -1
	if by_hand:
		Game.job_piece_placed()
		Audio.sfx("piece")


## Stagiaire assembleur : Game a déjà compté la pièce, on fait la prochaine étape sans la recompter.
func auto_step() -> void:
	var i := next_target()
	if i >= 0:
		prog[i] = 1.0
		done_at[i] = _now
		done += 1
		if sel == i:
			sel = -1
		redraw()


## Fin de la réparation (ou réparation reprise toute faite) : tout est fait, rien n'est recompté.
func finish_all() -> void:
	for i in n:
		if prog[i] < 1.0:
			prog[i] = 1.0
			done_at[i] = _now
			done += 1
	sel = -1
	redraw()


func tick(delta: float) -> void:
	_now += delta
	if not Access.reduced_motion:
		t += delta


func redraw() -> void:
	if _overlay != null:
		_overlay.queue_redraw()


## Main au survol : seulement là où le geste fait quelque chose.
func over(p_view: Vector2) -> bool:
	return not is_complete() and _over(p_view - position)


## Souris : la vue passe ses événements tels quels (coordonnées de la vue).
func on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var p := mb.position - position
		if mb.pressed:
			sel = -1   # la souris reprend la main
			_press = true
			_travel = 0.0
			_gain = false
			_last = p
			_on_press(p)
		elif _press:
			_press = false
			if _travel > SLIP_TRAVEL and not _gain and not is_complete():
				Game.job_slip()   # Mains Douces : le geste s'est promené sans rien réparer
		redraw()
	elif event is InputEventMouseMotion and _press:
		var q := (event as InputEventMouseMotion).position - position
		_travel += q.distance_to(_last)
		_on_drag(_last, q)
		_last = q
		redraw()


## Cibles ouvertes au clavier (dans l'ordre pour une couture : seulement la suivante).
func _open_targets() -> Array[int]:
	var out: Array[int] = []
	for i in n:
		if prog[i] < 1.0:
			out.append(i)
			if _in_order():
				break
	return out


## Clavier, comme les fragments : Entrée choisit la première cible, puis fait l'étape ; les flèches changent de cible.
func on_key(dir: Vector2, acc: bool) -> void:
	var open := _open_targets()
	if open.is_empty():
		sel = -1
		return
	var idx := open.find(sel)
	if acc:
		if idx < 0:
			sel = open[0]
			Audio.sfx("hover")
		else:
			var i := sel
			sel = -1
			add(i, 1.0)
	elif dir != Vector2.ZERO:
		var fwd := dir == Vector2.RIGHT or dir == Vector2.DOWN
		if idx < 0:
			sel = open[0] if fwd else open[open.size() - 1]
		else:
			sel = open[(idx + (1 if fwd else open.size() - 1)) % open.size()]
		Audio.sfx("hover")
	redraw()


## Éclat doré d'une étape qui vient d'être faite (forme figée en mouvements réduits : seule l'opacité baisse).
func _spark(c: CanvasItem, i: int, at: Vector2) -> void:
	if done_at[i] < 0.0:
		return
	var k := (_now - done_at[i]) / SPARK_DUR
	if k < 0.0 or k >= 1.0:
		return
	var r := 7.0 + (0.0 if Access.reduced_motion else 8.0 * k)
	var col := Color(Sketch.GOLD, 0.9 * (1.0 - k))
	c.draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), col, 1.8)
	c.draw_line(at + Vector2(0, -r), at + Vector2(0, r), col, 1.8)
	var d := r * 0.5
	c.draw_line(at + Vector2(-d, -d), at + Vector2(d, d), Color(col, col.a * 0.6), 1.2)
	c.draw_line(at + Vector2(-d, d), at + Vector2(d, -d), Color(col, col.a * 0.6), 1.2)


## Anneau de la cible choisie au clavier (focus violet).
func _focus_ring(c: CanvasItem, at: Vector2, r: float) -> void:
	c.draw_arc(at, r, 0.0, TAU, 32, Sketch.ACCENT.darkened(0.35), 3.5, true)


## Anneau doux de la prochaine cible : il respire (immobile en mouvements réduits).
func _next_ring(c: CanvasItem, at: Vector2, r: float) -> void:
	var k := 0.5 + 0.5 * sin(t * 3.2)
	c.draw_arc(at, r + 2.0 * k, 0.0, TAU, 32, Color(Sketch.ACCENT, 0.45 + 0.25 * k), 2.0, true)
