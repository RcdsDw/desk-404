class_name RepairGesture
extends Node2D
## Base des gestes de réparation de l'Atelier (recoudre, polir, remonter, défroisser ; recoller garde ses fragments).
## n étapes, une par « fragment » du travail : chaque étape faite à la main appelle Game.job_piece_placed(), comme un
## fragment posé, et le stagiaire assembleur en fait une d'office (auto_step). Même déroulé, même récompense.
## Le nœud est posé au coin du carré de l'objet (SQ_ORIGIN de la vue) : coordonnées locales de 0 à `side`.
## Trois couches : l'objet ; ses marques (déchirure, plis, ternissure), qui ne se posent que là où l'objet est peint
## (`repair_mask.gdshader`) ; puis l'outil peint qui suit la souris, le fil, les éclats.
## Mains Douces : un geste qui se promène (plus de SLIP_TRAVEL px) sans rien réparer est un faux pas ; un clic sans
## bouger, jamais. Clavier : flèches = cible suivante ou précédente ; Entrée ou Espace = choisir, puis faire l'étape.

const SLIP_TRAVEL := 140.0
const SPARK_DUR := 0.7
const ART_DIR := "res://art/atelier/"
const MASK_SHADER := preload("res://scripts/ui/repair_mask.gdshader")
## Pivots des images peintes (px d'image ; elles sont au double de leur taille à l'écran), voir export_atelier_outils.py.
const PIVOT := {
	"outil_aiguille": Vector2(4, 104), "outil_chiffon": Vector2(66, 52), "outil_cle": Vector2(86, 44),
	"outil_fer": Vector2(82, 80), "outil_pinceau": Vector2(6, 110), "eclat": Vector2(46, 46),
	"tache_1": Vector2(64, 52), "tache_2": Vector2(62, 54), "vapeur": Vector2(48, 40),
	"rouage": Vector2(62, 62), "rouage_petit": Vector2(40, 40),
	"pot_colle": Vector2(56, 142), "bobine": Vector2(42, 106), "burette": Vector2(56, 108),
	# prototypes du 10 déc. au soir (export_atelier_soir.py)
	"dictionnaire": Vector2(132, 86), "main_plate_nue": Vector2(90, 106), "pli_bosse": Vector2(64, 40),
}
const OBJ_CELL := 128.0 * 2.6   # côté de la grande image de l'objet dans le carré (ItemView.ART_CELL × agrandissement)

var side: float = 270.0
var n: int = 4
var done: int = 0
var prog := PackedFloat32Array()      # avancement de chaque cible, 0..1
var done_at := PackedFloat32Array()   # instant (horloge _now) où la cible a été finie, -1 sinon
var sel: int = -1                     # cible choisie au clavier
var t: float = 0.0                    # horloge des petits mouvements d'attente (figée en mouvements réduits)
var rng := RandomNumberGenerator.new()
var mouse := Vector2.ZERO             # la souris, en coordonnées locales
var mouse_in := false                 # l'outil suit la souris tant qu'elle est sur l'établi
var _now: float = 0.0                 # horloge réelle (durée des éclats, même en mouvements réduits)
var _marks: Node2D                    # marques posées sur l'objet (masquées par sa silhouette)
var _dulls: Node2D                    # ternissure (la peinture de l'objet, éteinte)
var _overlay: Node2D
var _press := false
var _travel := 0.0
var _gain := false
var _last := Vector2.ZERO
var _alpha: Image = null              # la grande image de l'objet : pour poser les marques sur lui
var _parts: Array = []                # petites images qui s'envolent : [nom, position, vitesse, âge, durée, taille]
static var _tex_cache: Dictionary = {}


## Une image peinte de l'Atelier (outil, éclat, tache…), ou null si elle manque.
static func art(art_name: String) -> Texture2D:
	if not _tex_cache.has(art_name):
		var path := ART_DIR + art_name + ".png"
		_tex_cache[art_name] = (load(path) as Texture2D) if ResourceLoader.exists(path) else null
	return _tex_cache[art_name] as Texture2D


## tex : l'image agrandie de l'objet (SubViewport, couleurs prémultipliées, d'où `mat`) ; uv0 : coin du carré dans la
## texture, avant le facteur `ss`. Les `p_done` premières étapes sont déjà faites (réparation reprise).
func setup(p_side: float, tex: Texture2D, uv0: Vector2, ss: float, mat: Material, p_n: int, p_done: int, p_seed: int, p_item: int = -1) -> void:
	side = p_side
	n = maxi(1, p_n)
	rng.seed = p_seed
	prog.resize(n)
	prog.fill(0.0)
	done_at.resize(n)
	done_at.fill(-1.0)
	_load_alpha(p_item)
	var obj := Polygon2D.new()   # l'objet entier, sans plaque : le bois de l'établi se voit autour
	var sq := PackedVector2Array([Vector2.ZERO, Vector2(side, 0.0), Vector2(side, side), Vector2(0.0, side)])
	obj.polygon = sq
	var uvs := PackedVector2Array()
	for p in sq:
		uvs.append((p + uv0) * ss)
	obj.uv = uvs
	obj.texture = tex
	obj.material = mat
	add_child(obj)
	_dulls = _mask_layer(tex, uv0, ss, 1.0)
	_dulls.draw.connect(func() -> void: _paint_dull(_dulls))
	_marks = _mask_layer(tex, uv0, ss, 0.0)
	_marks.draw.connect(func() -> void: _paint_marks(_marks))
	_overlay = Node2D.new()      # au-dessus de l'objet : l'outil, le fil, les éclats
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_overlay.draw.connect(_on_overlay_draw)
	add_child(_overlay)
	_layout()
	for i in mini(p_done, n):
		prog[i] = 1.0
		done += 1
	_progressed(false)


func _mask_layer(tex: Texture2D, uv0: Vector2, ss: float, dull: float) -> Node2D:
	var layer := Node2D.new()
	var sm := ShaderMaterial.new()
	sm.shader = MASK_SHADER
	sm.set_shader_parameter("obj", tex)
	sm.set_shader_parameter("uv0", uv0)
	sm.set_shader_parameter("ss", ss)
	sm.set_shader_parameter("dull", dull)
	layer.material = sm
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(layer)
	return layer


func _on_overlay_draw() -> void:
	_paint(_overlay)
	_draw_parts(_overlay)


# ---------------------------------------------------------------- la silhouette de l'objet

func _load_alpha(item_id: int) -> void:
	_alpha = null
	var path := "res://art/objets/grand/%03d.png" % item_id
	if item_id < 0 or not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	_alpha = img


## Le point local `p` est-il sur l'objet peint ? (Sans image : un disque au centre.)
func on_object(p: Vector2) -> bool:
	var c := Vector2(side, side) * 0.5
	if _alpha == null:
		return p.distance_to(c) <= 78.0
	var uv := (p - c) / OBJ_CELL + Vector2(0.5, 0.5)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return false
	return _alpha.get_pixel(int(uv.x * _alpha.get_width()), int(uv.y * _alpha.get_height())).a > 0.5


## Un point de l'objet, bien dedans (`margin` px de matière autour), à `apart` px au moins des points déjà pris.
func pick_on_object(taken: PackedVector2Array, margin: float, apart: float) -> Vector2:
	var c := Vector2(side, side) * 0.5
	var best := c
	var best_score := -1.0
	for attempt in 90:
		var p := c + Vector2(rng.randf_range(-100.0, 100.0), rng.randf_range(-100.0, 100.0))
		if not on_object(p):
			continue
		var inside := 0.0
		for k in 8:
			if on_object(p + Vector2.from_angle(TAU * float(k) / 8.0) * margin):
				inside += 1.0
		var near := 400.0
		for q in taken:
			near = minf(near, p.distance_to(q))
		var score := inside + minf(near, apart) / apart * 8.0
		if score > best_score:
			best_score = score
			best = p
		if inside >= 8.0 and near >= apart:
			return p
	return best


# ---------------------------------------------------------------- à fournir par chaque variante

func _layout() -> void:
	pass


## Position de la cible i, en coordonnées LOCALES.
func _target(_i: int) -> Vector2:
	return Vector2(side, side) * 0.5


## Marques sur l'objet (couche masquée par sa silhouette) : pas de draw_set_transform ici, le masque lit les sommets.
func _paint_marks(_c: CanvasItem) -> void:
	pass


## Ternissure (couche masquée : dessine la peinture de l'objet, éteinte, là où l'on peint).
func _paint_dull(_c: CanvasItem) -> void:
	pass


## L'outil, le fil, les anneaux : au-dessus de tout.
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


## Appelé après tout changement d'avancement (main, clavier, stagiaire, reprise). `live` : faux à la reprise.
func _progressed(_live: bool) -> void:
	pass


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
	if prog[i] >= 0.999:
		_finish(i, true)
	_progressed(true)
	redraw()


## Appelé une seule fois par cible, quand elle est finie à la main.
func _finish(i: int, by_hand: bool) -> void:
	prog[i] = 1.0
	done_at[i] = _now
	done += 1
	if sel == i:
		sel = -1
	if by_hand:
		Game.job_piece_placed()
		# la note monte d'étape en étape : la dernière sonne comme une fin
		Audio.sfx_pitch("piece", 2.0 * float(done - 1))


## Stagiaire assembleur : Game a déjà compté la pièce, on fait la prochaine étape sans la recompter.
func auto_step() -> void:
	var i := next_target()
	if i >= 0:
		prog[i] = 1.0
		done_at[i] = _now
		done += 1
		if sel == i:
			sel = -1
		_progressed(true)
		redraw()


## Fin de la réparation (ou réparation reprise toute faite) : tout est fait, rien n'est recompté.
func finish_all() -> void:
	for i in n:
		if prog[i] < 1.0:
			prog[i] = 1.0
			done_at[i] = _now
			done += 1
	sel = -1
	_progressed(true)
	redraw()


func tick(delta: float) -> void:
	_now += delta
	if not Access.reduced_motion:
		t += delta
	var k := _parts.size() - 1
	while k >= 0:
		var p: Array = _parts[k]
		p[3] = float(p[3]) + delta
		if not Access.reduced_motion:
			p[1] = (p[1] as Vector2) + (p[2] as Vector2) * delta
		if float(p[3]) >= float(p[4]):
			_parts.remove_at(k)
		k -= 1


func redraw() -> void:
	if _overlay != null:
		_overlay.queue_redraw()
		_marks.queue_redraw()
		_dulls.queue_redraw()


## Main au survol : seulement là où le geste fait quelque chose.
func over(p_view: Vector2) -> bool:
	return not is_complete() and _over(p_view - position)


## La souris a quitté l'établi : l'outil retourne à sa place.
func mouse_left() -> void:
	mouse_in = false
	redraw()


## Souris : la vue passe ses événements tels quels (coordonnées de la vue).
func on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var p := mb.position - position
		mouse = p
		mouse_in = true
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
	elif event is InputEventMouseMotion:
		var q := (event as InputEventMouseMotion).position - position
		mouse = q
		mouse_in = true
		if _press:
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
## L'outil va se poser sur la cible choisie : on voit où l'on est sans souris.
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
			mouse = _target(i)
			add(i, 1.0)
	elif dir != Vector2.ZERO:
		var fwd := dir == Vector2.RIGHT or dir == Vector2.DOWN
		if idx < 0:
			sel = open[0] if fwd else open[open.size() - 1]
		else:
			sel = open[(idx + (1 if fwd else open.size() - 1)) % open.size()]
		Audio.sfx("hover")
	if sel >= 0:
		mouse = _target(sel)
		mouse_in = true
	redraw()


# ---------------------------------------------------------------- dessin commun

## Une image peinte posée sur son pivot (les images sont au double : d'où le 0,5).
func _sprite(c: CanvasItem, art_name: String, at: Vector2, rot: float = 0.0, sc: float = 1.0, col: Color = Color.WHITE) -> void:
	var tex := art(art_name)
	if tex == null:
		return
	c.draw_set_transform(at, rot, Vector2(sc, sc) * 0.5)
	c.draw_texture(tex, -(PIVOT.get(art_name, tex.get_size() * 0.5) as Vector2), col)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## L'outil tenu : son ombre portée sur l'établi (plus près quand on appuie), puis lui.
func _tool(c: CanvasItem, art_name: String, at: Vector2, rot: float = 0.0, lift: float = 1.0) -> void:
	_sprite(c, art_name, at + Vector2(3.0, 6.0) * lift, rot, 1.0, Color(0.29, 0.25, 0.35, 0.3))
	_sprite(c, art_name, at, rot)


## Une image peinte posée sur l'objet, tournée, SANS draw_set_transform (les couches masquées lisent les sommets).
func _quad(c: CanvasItem, art_name: String, at: Vector2, rot: float, sc: float, col: Color) -> void:
	var tex := art(art_name)
	if tex == null:
		return
	var sz := tex.get_size() * 0.5 * sc
	var pv := (PIVOT.get(art_name, tex.get_size() * 0.5) as Vector2) * 0.5 * sc
	var pts := PackedVector2Array()
	for q: Vector2 in [Vector2.ZERO, Vector2(sz.x, 0.0), sz, Vector2(0.0, sz.y)]:
		pts.append(at + (q - pv).rotated(rot))
	c.draw_polygon(pts, PackedColorArray([col, col, col, col]), PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), tex)


## Une petite image qui s'envole (éclat, vapeur). En mouvements réduits elle reste sur place et s'efface.
func puff(art_name: String, at: Vector2, vel: Vector2, life: float, size: float = 1.0) -> void:
	if _parts.size() < 28:
		_parts.append([art_name, at, vel, 0.0, life, size])


func _draw_parts(c: CanvasItem) -> void:
	for p: Array in _parts:
		var k := clampf(float(p[3]) / float(p[4]), 0.0, 1.0)
		var grow := 1.0 if Access.reduced_motion else lerpf(0.75, 1.25, k)
		_sprite(c, String(p[0]), p[1], 0.0, float(p[5]) * grow, Color(1, 1, 1, sin(k * PI) ** 0.7))


## Éclat d'une étape qui vient d'être faite : il surgit, dépasse un peu, puis s'efface (taille figée en mouvements réduits).
func _spark(c: CanvasItem, i: int, at: Vector2) -> void:
	if done_at[i] < 0.0:
		return
	var k := (_now - done_at[i]) / SPARK_DUR
	if k < 0.0 or k >= 1.0:
		return
	var sc := 1.0
	if not Access.reduced_motion:
		var m := clampf(k / 0.3, 0.0, 1.0) - 1.0
		sc = 0.3 + 0.9 * (1.0 + 2.70158 * m * m * m + 1.70158 * m * m)
	_sprite(c, "eclat", at, 0.0, sc, Color(1, 1, 1, clampf((1.0 - k) * 2.2, 0.0, 1.0)))


## Anneau de la cible choisie au clavier (focus violet).
func _focus_ring(c: CanvasItem, at: Vector2, r: float) -> void:
	c.draw_arc(at, r, 0.0, TAU, 32, Color(Sketch.WHITE, 0.8), 5.5, true)
	c.draw_arc(at, r, 0.0, TAU, 32, Sketch.ACCENT.darkened(0.35), 3.2, true)


## Anneau doux de la prochaine cible : il respire (immobile en mouvements réduits).
func _next_ring(c: CanvasItem, at: Vector2, r: float) -> void:
	var k := 0.5 + 0.5 * sin(t * 3.2)
	c.draw_arc(at, r + 2.0 * k, 0.0, TAU, 32, Color(Sketch.WHITE, 0.5), 3.4, true)
	c.draw_arc(at, r + 2.0 * k, 0.0, TAU, 32, Color(Sketch.ACCENT, 0.6 + 0.3 * k), 1.8, true)
