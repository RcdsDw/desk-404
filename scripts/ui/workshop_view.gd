class_name WorkshopView
extends Control
## Atelier de Restauration : l'objet brisé est remis en place fragment par fragment sur l'établi,
## puis les Stagiaires Squelettes recollent (la progression vient de Game.current_job.progress).

enum State { EMPTY, WORK, DONE }

const VIEW_SIZE := Vector2(832.0, 612.0)
const SCALE := 2.6                         # agrandissement de l'icône
const SQ := 270.0                          # côté du carré reconstitué
const SQ_ORIGIN := Vector2(281.0, 140.0)   # coin haut-gauche de l'emplacement
const VP_SIZE := Vector2i(312, 338)        # 120x130 * 2.6
const SV_SS := 2                           # l'icône agrandie est rendue au double : nette quand la fenêtre est agrandie
const UV0 := Vector2(21.0, 15.8)           # coin du carré dans la texture (centre icône = 60*2.6, 58*2.6), avant SV_SS
const SNAP_DIST := 18.0
const SLIP_DIST := 8.0                       # un fragment déplacé de plus que ça puis lâché hors de sa place : faux pas
const DONE_DUR := 3.0
const STAMP_AT := 0.45                     # le tampon de fin part à cet instant de la fin…
const STAMP_LAND := 0.2                    # …et se pose en 0,2 s, comme CLASSÉ
const POP_DUR := 0.6                       # éclat d'un morceau posé
const SV_FRAMES := 4                      # images réellement dessinées avant de figer le rendu de l'icône agrandie
const MAX_INTERNS := 10                    # un stagiaire par niveau de l'Atelier : les dix (InternRoster), chacun une fois
# L'établi commence sous l'en-tête (trois lignes de texte, lignes de base 30, 50 et 70) : rien ne s'écrit sur le bois.
const MAT_RECT := Rect2(206.0, 100.0, 420.0, 334.0)
const BENCH_RECT := Rect2(24.0, 80.0, 784.0, 396.0)
const SCATTER_RECT := Rect2(8.0, 80.0, 816.0, 390.0)
const BAR_RECT := Rect2(150.0, 484.0, 532.0, 24.0)
# Messages de l'établi. Les montants de Poussière portent l'icône ({pn}) ; la phrase sans montant garde le nom, suivi de l'icône.
# Pendant une réparation, le guichet attend avec l'âme (aucune autre à servir) : la Poussière vient des réparations finies.
const WAIT_TEXT := "Le stagiaire assembleur attend : il lui faut {pn} %s pour la colle (tu as {pn} %s). Répare-le toi-même : la colle fera avec."
const GLUE_TEXT := "Réparation en cours : la colle consomme {pn} −%s /s. À la fin : {pn} +%s."
## En-tête quand la Poussière manque (même règle que `Game._repair_funded`) : la colle ne consomme plus rien et recolle
## DRY_SLOWDOWN fois moins vite. SLOW_TEXT, sous la barre, dit pourquoi et comment en sortir.
const DRY_TEXT := "Colle à sec : elle ne te coûte plus rien, mais elle prend son temps. À la fin : {pn} +%s."
const DRY_SLOWDOWN := 4.0   # Game._tick_repair : recollage au quart de vitesse sans Poussière
const SLOW_TEXT :="Pas assez de Poussière de nostalgie {pn} : la colle sèche, recollage au ralenti (4× plus lent). La réparation finie t'en rapportera."
const GLUE := Color("#a3a7c0")
const MASK_R := 104.0          # rayon de la zone occupée par l'objet dans le carré (px)
const MIN_AREA_FRAC := 0.5     # aire minimale d'un fragment, en fraction de la part moyenne (SQ² / n)
const MIN_VISIBLE_FRAC := 0.55 # aire d'objet minimale par fragment, en fraction de la part moyenne de la zone objet
const MIN_COMPACT := 0.035     # aire / périmètre² minimal (rejette les lamelles ; carré = 0,0625)

class Frag extends Node2D:
	var poly: PackedVector2Array = PackedVector2Array()
	var slot: Vector2 = Vector2.ZERO
	var centroid: Vector2 = Vector2.ZERO
	var placed: bool = false
	var near: bool = false
	var selected: bool = false   # fragment choisi au clavier (anneau de focus)
	var held: bool = false       # tenu à la souris : il se soulève (son ombre s'éloigne)
	var edge_a: float = 0.0
	## Le morceau de l'image agrandie, rien d'autre : sans fond, le bois de l'établi se voit autour de l'objet (pas de plaque
	## claire). Au repos, pas de cadre au crayon autour du morceau : sa peinture et son ombre suffisent. Le contour ne
	## s'allume (violet) que lorsque le morceau est près de sa place, ou choisi au clavier.
	var art: Polygon2D

	## L'ombre du morceau sur l'établi : le même morceau d'image, assombri et décalé (elle a donc la forme de l'objet, pas
	## celle du polygone). Elle s'éloigne quand on tient le morceau, disparaît quand il est posé.
	var shadow: Polygon2D

	func sync_shadow() -> void:
		if shadow != null:
			shadow.visible = not placed
			shadow.position = Vector2(9.0, 13.0) if held else Vector2(4.0, 6.0)

	func _draw() -> void:
		var loop := poly.duplicate()
		loop.append(poly[0])
		var col := Color(Sketch.ACCENT, 0.9) if near else Color(Sketch.INK_SOFT, edge_a)
		if edge_a > 0.01 or near:
			draw_polyline(loop, col, 2.0, true)
		if selected and not placed:
			draw_polyline(loop, Sketch.ACCENT.darkened(0.35), 4.5, true)


var _state: State = State.EMPTY
var _time: float = 0.0
var _fx_t: float = 0.0
var _item_id: int = -1
var _n: int = 0
var _sv: SubViewport
var _tex: Texture2D
var _frags_root: Node2D
var _fx: Control
var _rd_acc: float = 0.0
var _sv_age: int = 0
var _was_shown: bool = false
var _frags: Array[Frag] = []
var _drag: Frag = null
var _grab_off: Vector2 = Vector2.ZERO
var _grab_from: Vector2 = Vector2.ZERO   # où était le fragment saisi (Mains Douces : un faux pas, c'est le lâcher ailleurs)
var _kb_frag: Frag = null   # fragment choisi au clavier (alternative au glisser-déposer)
## Variante de réparation selon la matière de l'objet (RepairData) : recoller garde les fragments, les autres ont un geste.
var _variant: String = RepairData.RECOLLER
var _gesture: RepairGesture = null
## Recoller : les lignes de cassure entre les morceaux, dans le repère du carré (elles serpentent, voir `_organic`), et
## les fines fêlures qui en partent. Pendant que la colle agit, l'or les remplit (l'avancée se lit sur l'objet) et il y
## reste : l'objet repart avec ses cicatrices dorées. Dessinées sur `_seams`, qui ne peint que là où l'objet est peint
## (repair_mask.gdshader).
var _seam_paths: Array = []   # une PackedVector2Array par cassure
var _twigs: Array = []        # fêlures : [n° de cassure, distance le long de la cassure, PackedVector2Array]
var _seams: Node2D = null
var _shine: Polygon2D = null   # le reflet qui traverse l'objet réparé
var _pops: Array = []          # éclats d'un morceau posé : [position, instant]
var _clock: float = 0.0        # horloge réelle (éclats, tampon), même en mouvements réduits
var _done_gain: String = ""    # Poussière gagnée par la réparation qui vient de finir
var _done_prime: String = ""   # et sa prime d'Éther si elle a été faite à la main (mini-jeu de l'Atelier)
var _stamped: bool = false     # le tampon de fin a claqué (son joué une fois)
var _hits: Array = []       # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol
## L'image agrandie sort d'un SubViewport transparent : ses couleurs sont déjà multipliées par l'alpha. Les fragments la
## dessinent avec ce mélange, sinon les bords doux de l'objet et le halo d'un objet de dossier ressortiraient assombris.
static var _art_mat: CanvasItemMaterial
static var _shine_mat: CanvasItemMaterial


func _init() -> void:
	custom_minimum_size = VIEW_SIZE
	size = VIEW_SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)


func _ready() -> void:
	_frags_root = Node2D.new()
	add_child(_frags_root)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.size = VIEW_SIZE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	Game.job_started.connect(_on_job_started)
	Game.repair_finished.connect(_on_repair_finished)
	Game.job_cancelled.connect(_clear)
	Game.job_piece_auto.connect(_on_piece_auto)
	mouse_exited.connect(_on_mouse_left)
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	if Game.has_job():
		_rebuild(Game.current_job, false)


# ---------------------------------------------------------------- état

func _on_job_started(job: Dictionary) -> void:
	_rebuild(job, false)


## Le stagiaire assembleur pose un fragment (Game a déjà compté la pièce) : on place le premier fragment libre.
func _on_piece_auto(_job: Dictionary) -> void:
	if _state != State.WORK:
		return
	if _gesture != null:
		_gesture.auto_step()
		Audio.sfx("piece")
		return
	for f in _frags:
		if is_instance_valid(f) and not f.placed and f != _drag:
			_set_placed(f, false)
			Audio.sfx("piece")
			return
	# seul le fragment tenu à la souris reste : on le pose (Game l'a déjà compté), sinon la vue resterait en retard sur le compte
	if _drag != null and is_instance_valid(_drag) and not _drag.placed:
		var held := _drag
		_drag = null
		held.near = false
		_set_placed(held, false)
		Audio.sfx("piece")


func _exit_tree() -> void:
	Game.assemble_hold = false   # la vue s'en va (fin de partie, retour au titre) : le stagiaire assembleur n'attend plus


## La souris quitte l'établi : l'outil du geste retourne à sa place.
func _on_mouse_left() -> void:
	if _gesture != null and is_instance_valid(_gesture):
		_gesture.mouse_left()


func _on_repair_finished(job: Dictionary, summary: Dictionary) -> void:
	if _state != State.WORK or (_frags.is_empty() and _gesture == null):
		_rebuild(job, true)
	if _gesture != null:
		_gesture.finish_all()
	for f in _frags:
		if not f.placed:
			_set_placed(f, false)
	_state = State.DONE
	_fx_t = 0.0
	_stamped = false
	var gain: BigNum = summary.get("pn", null)
	_done_gain = "" if gain == null else "{pn} +" + gain.format()
	var prime: BigNum = summary.get("ee", null)
	_done_prime = "" if prime == null or prime.is_zero() else "{ee} +" + prime.format()
	_make_shine()
	Audio.sfx("ting")


func _clear() -> void:
	_drag = null
	_kb_frag = null
	for f in _frags:
		if is_instance_valid(f):
			f.queue_free()
	_frags.clear()
	if _gesture != null and is_instance_valid(_gesture):
		_gesture.queue_free()
	_gesture = null
	_variant = RepairData.RECOLLER
	if _seams != null and is_instance_valid(_seams):
		_seams.queue_free()
	_seams = null
	_seam_paths = []
	_twigs = []
	if _shine != null and is_instance_valid(_shine):
		_shine.queue_free()
	_shine = null
	_pops.clear()
	if _sv != null and is_instance_valid(_sv):
		_sv.queue_free()
	_sv = null
	_tex = null
	if _frags_root != null:
		_frags_root.position = Vector2.ZERO
		_frags_root.rotation = 0.0
		_frags_root.scale = Vector2.ONE
	_item_id = -1
	_n = 0
	_state = State.EMPTY


func _rebuild(job: Dictionary, all_placed: bool) -> void:
	if _frags_root == null:
		return
	_clear()
	if job.is_empty():
		return
	_item_id = int(job.get("item_id", 0))
	_n = clampi(int(job.get("fragments", 4)), 3, 5)
	var done_count: int = _n if all_placed else clampi(int(job.get("placed", 0)), 0, _n)
	# rendu de l'icône agrandie dans un SubViewport transparent, au double de sa taille à l'écran (SV_SS)
	_sv = SubViewport.new()
	_sv.size = VP_SIZE * SV_SS
	_sv.size_2d_override = VP_SIZE
	_sv.size_2d_override_stretch = true
	_sv.transparent_bg = true
	_sv.disable_3d = true
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sv_age = 0
	var iv := ItemView.new()
	iv.item_id = _item_id
	iv.large = true   # l'objet seul, centré, dans son image la plus fine
	iv.show_label = false
	iv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iv.set("special", int(job.get("dossier", -1)) >= 0)
	iv.scale = Vector2(SCALE, SCALE)
	_sv.add_child(iv)
	add_child(_sv)
	_tex = _sv.get_texture()
	if _art_mat == null:
		_art_mat = CanvasItemMaterial.new()
		_art_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	# tissu, métal, mécanisme, papier : un geste sur l'objet entier, une étape par fragment du travail
	_variant = RepairData.variant(_item_id)
	_gesture = RepairData.make_gesture(_variant)
	if _gesture != null:
		_gesture.position = SQ_ORIGIN
		_gesture.setup(SQ, _tex, UV0, float(SV_SS), _art_mat, _n, done_count, 4111 + _item_id * 613, _item_id)
		_frags_root.add_child(_gesture)
		_state = State.WORK
		return
	# découpe déterministe, puis cassure organique des traits de coupe (la même pour les deux morceaux voisins)
	var polys := _make_pieces(_item_id, _n)
	var shapes := _organic(polys, _item_id)
	var jagged: Array = shapes["polys"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337 + _item_id * 7919
	var start := rng.randf() * TAU
	var shift := rng.randi_range(1, _n - 1)
	var center := SQ_ORIGIN + Vector2(SQ, SQ) * 0.5
	for i in polys.size():
		var f := Frag.new()
		f.poly = jagged[i]
		f.slot = SQ_ORIGIN
		var cen := Vector2.ZERO
		var bb_min := Vector2(INF, INF)
		var bb_max := Vector2(-INF, -INF)
		for p in polys[i]:   # le centre et l'encombrement se lisent sur la découpe droite (les dents n'y changent rien)
			cen += p
			bb_min = bb_min.min(p)
			bb_max = bb_max.max(p)
		f.centroid = cen / float(polys[i].size())
		f.art = Polygon2D.new()
		f.art.polygon = f.poly
		var uvs := PackedVector2Array()
		for p in f.poly:
			uvs.append((p + UV0) * float(SV_SS))
		f.art.uv = uvs
		f.art.texture = _tex
		f.art.material = _art_mat
		f.shadow = Polygon2D.new()
		f.shadow.polygon = f.poly
		f.shadow.uv = uvs
		f.shadow.texture = _tex
		f.shadow.material = _art_mat
		f.shadow.color = Color(0.29 * 0.3, 0.25 * 0.3, 0.35 * 0.3, 0.3)   # couleurs prémultipliées : teinte d'ombre × opacité
		f.add_child(f.shadow)
		f.add_child(f.art)
		# position éparpillée autour de l'établi
		var a := start + TAU * float((i + shift) % _n) / float(_n) + rng.randf_range(-0.25, 0.25)
		var target := center + Vector2(cos(a) * 300.0, sin(a) * 175.0)
		var pos := target - f.centroid
		pos.x = clampf(pos.x, SCATTER_RECT.position.x - bb_min.x, maxf(SCATTER_RECT.position.x - bb_min.x, SCATTER_RECT.end.x - bb_max.x))
		pos.y = clampf(pos.y, SCATTER_RECT.position.y - bb_min.y, maxf(SCATTER_RECT.position.y - bb_min.y, SCATTER_RECT.end.y - bb_max.y))
		f.position = pos
		_frags_root.add_child(f)
		_frags.append(f)
		if i < done_count:
			f.position = f.slot
			f.placed = true
			f.edge_a = 0.0
		f.sync_shadow()
	# les lignes de cassure et leurs fêlures : c'est elles que l'or remplira
	_seam_paths = shapes["paths"]
	_twigs = shapes["twigs"]
	_seams = Node2D.new()
	_seams.position = SQ_ORIGIN
	var sm := ShaderMaterial.new()
	sm.shader = RepairGesture.MASK_SHADER
	sm.set_shader_parameter("obj", _tex)
	sm.set_shader_parameter("uv0", UV0)
	sm.set_shader_parameter("ss", float(SV_SS))
	sm.set_shader_parameter("dull", 0.0)
	_seams.material = sm
	_seams.draw.connect(_draw_seams)
	_frags_root.add_child(_seams)
	_state = State.WORK


## Les cassures de l'objet recollé : fêlures sombres une fois les morceaux en place, que l'or remplit à mesure que la
## colle agit (une cassure après l'autre, ses petites fêlures au passage). À la fin l'or reste : c'est sa cicatrice.
func _draw_seams() -> void:
	if _seam_paths.is_empty():
		return
	var progress := 1.0
	if _state == State.DONE:
		progress = 1.0
	elif Game.has_job() and bool(Game.current_job.get("assembled", false)):
		progress = clampf(float(Game.current_job.get("progress", 0.0)), 0.0, 1.0)
	else:
		return
	var lens := PackedFloat32Array()
	var total := 0.0
	for path: PackedVector2Array in _seam_paths:
		var ln := 0.0
		for k in path.size() - 1:
			ln += path[k].distance_to(path[k + 1])
		lens.append(ln)
		total += ln
	var gold := Sketch.GOLD.lightened(0.12)
	var filled := PackedFloat32Array()   # longueur dorée de chaque cassure
	var gold_left := total * progress
	for i in _seam_paths.size():
		var path: PackedVector2Array = _seam_paths[i]
		_seams.draw_polyline(path, Color(Sketch.SHADOW, 0.6), 2.0, true)
		var got := clampf(gold_left, 0.0, lens[i])
		filled.append(got)
		gold_left -= lens[i]
		if got > 0.5:
			var part := _polyline_head(path, got)
			if part.size() >= 2:
				_seams.draw_polyline(part, Color(Sketch.INK, 0.42), 4.8, true)
				_seams.draw_polyline(part, gold, 3.0, true)
				var hi := PackedVector2Array()
				for q in part:
					hi.append(q + Vector2(-0.5, -0.7))
				_seams.draw_polyline(hi, Color(Sketch.WHITE, 0.4), 1.0, true)
	for tw: Array in _twigs:
		var pts: PackedVector2Array = tw[2]
		_seams.draw_polyline(pts, Color(Sketch.SHADOW, 0.5), 1.3, true)
		if filled[int(tw[0])] >= float(tw[1]):
			_seams.draw_polyline(pts, Color(Sketch.INK, 0.4), 3.2, true)
			_seams.draw_polyline(pts, gold, 1.8, true)
			_seams.draw_circle(pts[0], 2.6, gold)   # une petite goutte d'or là où la fêlure quitte la cassure


## Le début d'une ligne brisée, sur `length` px.
static func _polyline_head(path: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if path.is_empty():
		return out
	out.append(path[0])
	var left := length
	for k in path.size() - 1:
		var seg := path[k].distance_to(path[k + 1])
		if seg <= left:
			out.append(path[k + 1])
			left -= seg
		else:
			if seg > 0.01 and left > 0.01:
				out.append(path[k].lerp(path[k + 1], left / seg))
			break
	return out


# ---------------------------------------------------------------- cassure organique

const CRACK_STEP := 6.0     # un point de cassure tous les 6 px le long du trait de coupe
const CRACK_AMP := 7.0      # écart maximal de la cassure à son trait droit (px)
const CRACK_TAPER := 16.0   # la cassure rejoint son trait droit sur cette longueur, à ses deux bouts

static var _organic_cache: Dictionary = {}   # PERF : par (objet, nombre de morceaux), comme la découpe


## Rend la découpe organique. Chaque trait de coupe droit devient une cassure qui serpente et se hérisse de petites
## dents ; les deux morceaux voisins lisent la MÊME ligne (ils s'emboîtent toujours), y compris quand un trait vient
## buter sur un autre. Renvoie {"polys": les morceaux, "paths": les lignes de cassure (pour l'or), "twigs": de fines
## fêlures qui partent de ces lignes, "organic": faux si l'on a dû garder la découpe droite}. Déterministe par objet.
static func _organic(polys: Array[PackedVector2Array], item_id: int) -> Dictionary:
	var key := item_id * 8 + polys.size()
	if _organic_cache.has(key):
		return _organic_cache[key]
	# 1) les traits de coupe : les arêtes hors bord, regroupées par droite (un trait peut border plusieurs morceaux)
	var cuts: Array = []   # [u, nrm, décalage, s0, s1, écarts (un par point), k du premier point]
	for poly in polys:
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k + 1) % poly.size()]
			if _on_border(a, b):
				continue
			var ci := _cut_of(cuts, a, b)
			if ci < 0:
				var u := (b - a).normalized()
				if u.x < -0.000001 or (absf(u.x) <= 0.000001 and u.y < 0.0):
					u = -u
				var nr := u.orthogonal()
				cuts.append([u, nr, a.dot(nr), minf(a.dot(u), b.dot(u)), maxf(a.dot(u), b.dot(u)), PackedFloat32Array(), 0])
			else:
				var cu: Vector2 = cuts[ci][0]
				cuts[ci][3] = minf(float(cuts[ci][3]), minf(a.dot(cu), b.dot(cu)))
				cuts[ci][4] = maxf(float(cuts[ci][4]), maxf(a.dot(cu), b.dot(cu)))
	# 2) l'écart de chaque cassure à son trait : une onde lente tirée au sort, plus de petites dents ; nul aux deux bouts
	var rng := RandomNumberGenerator.new()
	for ci in cuts.size():
		rng.seed = 90001 + item_id * 7717 + ci * 131
		var s0: float = cuts[ci][3]
		var s1: float = cuts[ci][4]
		var k0 := int(floorf(s0 / CRACK_STEP)) - 1
		var k1 := int(ceilf(s1 / CRACK_STEP)) + 1
		var gaps := PackedFloat32Array()
		var node_a := rng.randf_range(-1.0, 1.0)
		var node_b := rng.randf_range(-1.0, 1.0)
		for k in range(k0, k1 + 1):
			var j := k - k0
			if j > 0 and j % 5 == 0:
				node_a = node_b
				node_b = rng.randf_range(-1.0, 1.0)
			var f := float(j % 5) / 5.0
			var slow := lerpf(node_a, node_b, f * f * (3.0 - 2.0 * f))
			var s := float(k) * CRACK_STEP
			var w := clampf((minf(s - s0, s1 - s) - CRACK_STEP) / CRACK_TAPER, 0.0, 1.0)
			var g := CRACK_AMP * (0.72 * slow + 0.28 * rng.randf_range(-1.0, 1.0)) * w
			if w > 0.0:
				# jamais plus de 40 % de la place libre jusqu'au bord ou jusqu'à une autre cassure : deux lignes
				# voisines ne se croisent pas, même quand elles partent en biseau l'une de l'autre
				var p := (cuts[ci][0] as Vector2) * s + (cuts[ci][1] as Vector2) * float(cuts[ci][2])
				var room := minf(minf(p.x, p.y), minf(SQ - p.x, SQ - p.y))
				for cj in cuts.size():
					if cj != ci:
						var o: Array = cuts[cj]
						var qa := (o[0] as Vector2) * float(o[3]) + (o[1] as Vector2) * float(o[2])
						var qb := (o[0] as Vector2) * float(o[4]) + (o[1] as Vector2) * float(o[2])
						room = minf(room, p.distance_to(Geometry2D.get_closest_point_to_segment(p, qa, qb)))
				g = clampf(g, -0.4 * maxf(room, 0.0), 0.4 * maxf(room, 0.0))
			gaps.append(g)
		cuts[ci][5] = gaps
		cuts[ci][6] = k0
	# 3) les morceaux : chaque arête de coupe suit sa cassure
	var out_polys: Array = []
	var ok := true
	for poly in polys:
		var np := PackedVector2Array()
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k + 1) % poly.size()]
			var a2 := _crack_point(cuts, a)
			np.append(a2)
			var ci := -1 if _on_border(a, b) else _cut_of(cuts, a, b)
			if ci >= 0:
				np.append_array(_crack_between(cuts[ci], a2, _crack_point(cuts, b)))
		if Geometry2D.triangulate_polygon(np).is_empty():
			ok = false
		out_polys.append(np)
	var paths: Array = []
	var twigs: Array = []
	if ok:
		for ci in cuts.size():
			var c: Array = cuts[ci]
			var u: Vector2 = c[0]
			var nr: Vector2 = c[1]
			var pa := u * float(c[3]) + nr * float(c[2])
			var pb := u * float(c[4]) + nr * float(c[2])
			var pa2 := _crack_point(cuts, pa)
			var pb2 := _crack_point(cuts, pb)
			var path := PackedVector2Array([pa2])
			path.append_array(_crack_between(c, pa2, pb2))
			path.append(pb2)
			paths.append(path)
			# une à trois fêlures fines partent de la cassure, de biais, et se brisent une fois en route
			rng.seed = 5501 + item_id * 3323 + ci * 97
			var want := 1 + int(float(c[4]) - float(c[3]) > 110.0) + int(float(c[4]) - float(c[3]) > 200.0)
			if path.size() < 7:
				want = 0
			for t in want:
				var at := clampi(int(float(path.size()) * (float(t) + rng.randf_range(0.3, 0.7)) / float(want)), 2, path.size() - 3)
				var dir := u.rotated(rng.randf_range(0.6, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
				var ln := rng.randf_range(12.0, 26.0)
				var mid := path[at] + dir * ln * 0.5 + dir.orthogonal() * rng.randf_range(-3.0, 3.0)
				var tip := mid + dir.rotated(rng.randf_range(-0.6, 0.6)) * ln * 0.5
				var along := 0.0
				for q in at:
					along += path[q].distance_to(path[q + 1])
				twigs.append([ci, along, PackedVector2Array([path[at], mid, tip])])
	else:
		# repli (jamais vu sur les objets du jeu, vérifié par workshop_test) : la découpe droite, sans fêlures
		out_polys = []
		for poly in polys:
			out_polys.append(poly)
		for c: Array in cuts:
			paths.append(PackedVector2Array([(c[0] as Vector2) * float(c[3]) + (c[1] as Vector2) * float(c[2]), (c[0] as Vector2) * float(c[4]) + (c[1] as Vector2) * float(c[2])]))
	var res := {"polys": out_polys, "paths": paths, "twigs": twigs, "organic": ok}
	_organic_cache[key] = res
	return res


static func _on_border(a: Vector2, b: Vector2) -> bool:
	return (absf(a.x - b.x) < 0.5 and (a.x < 0.5 or a.x > SQ - 0.5)) or (absf(a.y - b.y) < 0.5 and (a.y < 0.5 or a.y > SQ - 0.5))


## Le trait de coupe qui porte l'arête a-b (-1 : aucun encore).
static func _cut_of(cuts: Array, a: Vector2, b: Vector2) -> int:
	var d := (b - a).normalized()
	for ci in cuts.size():
		var u: Vector2 = cuts[ci][0]
		var nr: Vector2 = cuts[ci][1]
		if absf(u.dot(d)) > 0.9995 and absf(a.dot(nr) - float(cuts[ci][2])) < 0.6 and absf(b.dot(nr) - float(cuts[ci][2])) < 0.6:
			return ci
	return -1


## Écart de la cassure `c` à son trait, à l'abscisse s : linéaire entre ses points (tous les voisins lisent la même ligne).
static func _crack_gap(c: Array, s: float) -> float:
	var gaps: PackedFloat32Array = c[5]
	var v := s / CRACK_STEP - float(c[6])
	var j := int(floorf(v))
	if j < 0 or j + 1 >= gaps.size():
		return 0.0
	return lerpf(gaps[j], gaps[j + 1], v - float(j))


## Un sommet de la découpe, déplacé par toutes les cassures qui passent par lui.
static func _crack_point(cuts: Array, p: Vector2) -> Vector2:
	var out := p
	for c: Array in cuts:
		var u: Vector2 = c[0]
		var nr: Vector2 = c[1]
		var s := p.dot(u)
		if absf(p.dot(nr) - float(c[2])) < 0.6 and s > float(c[3]) - 0.6 and s < float(c[4]) + 0.6:
			out += nr * _crack_gap(c, s)
	return out


## Les points de la cassure `c` strictement entre a et b (dans ce sens). a et b sont les bouts DÉJÀ déplacés de l'arête :
## quand un bout bute sur une autre cassure, il a glissé avec elle, et la ligne ne doit pas le dépasser.
static func _crack_between(c: Array, a: Vector2, b: Vector2) -> PackedVector2Array:
	var u: Vector2 = c[0]
	var nr: Vector2 = c[1]
	var gaps: PackedFloat32Array = c[5]
	var sa := a.dot(u)
	var sb := b.dot(u)
	var out := PackedVector2Array()
	var k_lo := int(floorf(minf(sa, sb) / CRACK_STEP))
	var k_hi := int(ceilf(maxf(sa, sb) / CRACK_STEP))
	for k in range(k_lo, k_hi + 1):
		var s := float(k) * CRACK_STEP
		if s <= minf(sa, sb) + 0.75 or s >= maxf(sa, sb) - 0.75:
			continue
		var j := k - int(c[6])
		var g := gaps[j] if j >= 0 and j < gaps.size() else 0.0
		var g_prev := gaps[j - 1] if j >= 1 and j - 1 < gaps.size() else 0.0
		var g_next := gaps[j + 1] if j >= -1 and j + 1 < gaps.size() else 0.0
		if g == 0.0 and g_prev == 0.0 and g_next == 0.0:
			continue   # un point aligné avec ses voisins n'apporte rien (et gêne la triangulation)
		out.append(u * s + nr * (float(c[2]) + g))
	if sa > sb:
		out.reverse()
	return out


# ---------------------------------------------------------------- découpe

static func _poly_area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5


## Garde la partie du polygone convexe située du côté `nrm` de la droite passant par `c`.
static func _clip(p: PackedVector2Array, c: Vector2, nrm: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cnt := p.size()
	for i in cnt:
		var a := p[i]
		var b := p[(i + 1) % cnt]
		var da := (a - c).dot(nrm)
		var db := (b - c).dot(nrm)
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var t := da / (da - db)
			out.append(a.lerp(b, t))
	# retire les doublons consécutifs
	var clean := PackedVector2Array()
	for q in out:
		if clean.is_empty() or clean[clean.size() - 1].distance_to(q) > 0.5:
			clean.append(q)
	while clean.size() > 1 and clean[0].distance_to(clean[clean.size() - 1]) <= 0.5:
		clean.remove_at(clean.size() - 1)
	return clean


## Zone où se trouve réellement l'objet (l'icône occupe ~±42 px × 2,6 autour du centre du carré) :
## un fragment qui n'y touche presque pas serait vide ou ne contiendrait que quelques pixels.
static func _object_mask() -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := Vector2(SQ, SQ) * 0.5
	for i in 24:
		var a := TAU * float(i) / 24.0
		out.append(c + Vector2(cos(a), sin(a)) * MASK_R)
	return out


static func _visible_area(p: PackedVector2Array) -> float:
	var s := 0.0
	for q in Geometry2D.intersect_polygons(p, _object_mask()):
		s += _poly_area(q)
	return s


## Un fragment est valable s'il est assez grand, compact (pas de lamelle), sans arête minuscule
## (donc sans points quasi dupliqués) et s'il recouvre assez de surface de l'objet.
static func _piece_ok(p: PackedVector2Array, n: int) -> bool:
	if p.size() < 3:
		return false
	var area := _poly_area(p)
	if area < SQ * SQ / float(n) * MIN_AREA_FRAC:
		return false
	var per := 0.0
	for i in p.size():
		var e := p[i].distance_to(p[(i + 1) % p.size()])
		if e < 3.0:
			return false
		per += e
	if area / (per * per) < MIN_COMPACT:
		return false
	var mask_area := PI * MASK_R * MASK_R
	return _visible_area(p) >= mask_area / float(n) * MIN_VISIBLE_FRAC


static var _pieces_cache: Dictionary = {}   # PERF : découpe déterministe par (objet, n) : calculée une seule fois par session


static func _make_pieces(item_id: int, n: int) -> Array[PackedVector2Array]:
	var key := item_id * 8 + n
	if _pieces_cache.has(key):
		return _pieces_cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 + item_id * 104729
	var found: Array[PackedVector2Array] = []
	for _attempt in 40:
		var res := _try_split(rng, n)
		if not res.is_empty():
			found = res
			break
	if found.is_empty():
		found = _wedges(rng, n)
	_pieces_cache[key] = found
	return found


## Un essai de découpe aléatoire équilibrée ; renvoie un tableau vide si un fragment est trop petit ou trop vide.
static func _try_split(rng: RandomNumberGenerator, n: int) -> Array[PackedVector2Array]:
	var fail: Array[PackedVector2Array] = []
	var polys: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 0), Vector2(SQ, 0), Vector2(SQ, SQ), Vector2(0, SQ)])]
	var min_area := SQ * SQ / float(n) * MIN_AREA_FRAC
	while polys.size() < n:
		var idx := 0
		var best := -1.0
		for i in polys.size():
			var ar := _poly_area(polys[i])
			if ar > best:
				best = ar
				idx = i
		var p := polys[idx]
		var avg := Vector2.ZERO
		for q in p:
			avg += q
		avg /= float(p.size())
		var done := false
		for _try in 24:
			var c := avg + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 22.0
			var nrm := Vector2.from_angle(rng.randf() * PI)
			var a := _clip(p, c, nrm)
			var b := _clip(p, c, -nrm)
			if a.size() < 3 or b.size() < 3:
				continue
			var aa := _poly_area(a)
			var ab := _poly_area(b)
			if aa < min_area or ab < min_area or minf(aa, ab) / (aa + ab) < 0.3:
				continue
			polys[idx] = a
			polys.append(b)
			done = true
			break
		if not done:
			return fail
	for p2 in polys:
		if not _piece_ok(p2, n):
			return fail
	return polys


## Repli garanti : n parts en secteurs autour du centre (chacune contient le cœur de l'objet).
static func _wedges(rng: RandomNumberGenerator, n: int) -> Array[PackedVector2Array]:
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(SQ, 0), Vector2(SQ, SQ), Vector2(0, SQ)])
	var c := Vector2(SQ, SQ) * 0.5 + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0))
	var start := rng.randf() * TAU
	var out: Array[PackedVector2Array] = []
	for i in n:
		var a0 := start + TAU * float(i) / float(n)
		var a1 := start + TAU * float(i + 1) / float(n)
		var w := _clip(sq, c, Vector2.from_angle(a0 + PI * 0.5))
		w = _clip(w, c, Vector2.from_angle(a1 - PI * 0.5))
		out.append(w)
	return out


# ---------------------------------------------------------------- interaction

## Fragments encore à poser (valides, hors celui tenu à la souris), dans l'ordre de la découpe.
func _free_frags() -> Array[Frag]:
	var out: Array[Frag] = []
	for f in _frags:
		if is_instance_valid(f) and not f.placed and f != _drag:
			out.append(f)
	return out


func _kb_select(f: Frag) -> void:
	if _kb_frag != null and is_instance_valid(_kb_frag):
		_kb_frag.selected = false
	_kb_frag = f
	if f != null:
		f.selected = true
		_frags_root.move_child(f, -1)   # au-dessus des autres : bien visible même s'ils se chevauchent
		Audio.sfx("hover")


## Clavier, alternative au glisser-déposer : flèches = fragment libre suivant / précédent ; Entrée ou Espace = le poser
## à son emplacement (sans fragment choisi, Entrée choisit le premier). `_set_placed(f, true)` compte la pièce UNE fois.
func _on_key(event: InputEvent) -> void:
	var dir := Ui.kb_dir(event)
	var acc := Ui.kb_accept(event)
	if dir == Vector2.ZERO and not acc:
		return
	accept_event()
	if _gesture != null:
		_gesture.on_key(dir, acc)
		return
	if _drag != null:
		return   # un fragment est tenu à la souris
	var open_frags := _free_frags()
	if open_frags.is_empty():
		_kb_select(null)
		return
	var idx := open_frags.find(_kb_frag) if _kb_frag != null else -1
	if acc:
		if idx < 0:
			_kb_select(open_frags[0])
		else:
			var f := open_frags[idx]
			_kb_select(null)
			_set_placed(f, true)
		return
	var fwd := dir == Vector2.RIGHT or dir == Vector2.DOWN
	if idx < 0:
		_kb_select(open_frags[0] if fwd else open_frags[open_frags.size() - 1])
	else:
		_kb_select(open_frags[(idx + (1 if fwd else open_frags.size() - 1)) % open_frags.size()])


func _gui_input(event: InputEvent) -> void:
	if _state != State.WORK:
		return
	if event is InputEventKey:
		_on_key(event)
		return
	if _gesture != null:
		_gesture.on_input(event)
		if event is InputEventMouseMotion:
			var over := _gesture.over((event as InputEventMouseMotion).position)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over else Control.CURSOR_ARROW
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_kb_select(null)   # la souris reprend la main
			_grab(mb.position)
		else:
			_release()
	elif event is InputEventMouseMotion and _drag != null:
		var mm := event as InputEventMouseMotion
		var pos := mm.position - _grab_off
		var wc := pos + _drag.centroid
		wc.x = clampf(wc.x, 30.0, VIEW_SIZE.x - 30.0)
		wc.y = clampf(wc.y, 66.0, 470.0)
		_drag.position = wc - _drag.centroid
		_drag.near = _drag.position.distance_to(_drag.slot) <= SNAP_DIST
	elif event is InputEventMouseMotion:
		# retour visuel au survol : la main n'apparaît que sur un fragment qu'on peut saisir
		var over := false
		var hp := (event as InputEventMouseMotion).position
		for f in _frags:
			if is_instance_valid(f) and not f.placed and Geometry2D.is_point_in_polygon(hp - f.position, f.poly):
				over = true
				break
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over else Control.CURSOR_ARROW


func _grab(mpos: Vector2) -> void:
	var kids := _frags_root.get_children()
	for i in range(kids.size() - 1, -1, -1):
		var f := kids[i] as Frag
		if f == null or f.placed:
			continue
		if Geometry2D.is_point_in_polygon(mpos - f.position, f.poly):
			_drag = f
			_grab_off = mpos - f.position
			_grab_from = f.position
			f.held = true
			f.sync_shadow()
			_frags_root.move_child(f, -1)
			if _seams != null:
				_frags_root.move_child(_seams, -1)   # les joints restent au-dessus des morceaux
			Audio.sfx("pick")
			return


func _release() -> void:
	if _drag == null:
		return
	var f := _drag
	_drag = null
	f.near = false
	f.held = false
	f.sync_shadow()
	if f.position.distance_to(f.slot) <= SNAP_DIST:
		_set_placed(f, true)
	elif f.position.distance_to(_grab_from) > SLIP_DIST:
		Game.job_slip()   # Mains Douces : fragment lâché hors de sa place (un simple clic sans le bouger ne compte pas)
		Audio.sfx_pitch("pick", -4.0)   # reposé sur la table, pas à sa place : le même son qu'à la prise, plus sourd


func _set_placed(f: Frag, notify: bool) -> void:
	if f.placed:
		return
	f.placed = true
	f.near = false
	f.held = false
	f.sync_shadow()
	var tw := create_tween().set_parallel(true)
	if not Access.reduced_motion:
		# le morceau tombe à sa place et s'y cale (en mouvements réduits il y est, sans rebond)
		tw.tween_property(f, "position", f.slot, 0.16).from(f.slot + Vector2(0.0, -7.0)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "edge_a", 0.0, 0.5)
	f.position = f.slot
	_pops.append([f.slot + f.centroid, _clock])
	if notify:
		Game.job_piece_placed()
		# la note monte de morceau en morceau : le dernier sonne comme une fin
		Audio.sfx_pitch("piece", 2.0 * float(maxi(0, _placed_count() - 1)))


# ---------------------------------------------------------------- boucle

func _process(delta: float) -> void:
	_clock += delta
	if not Access.reduced_motion:
		_time += delta
	if _gesture != null:
		_gesture.tick(delta)
	if _state == State.DONE:
		_fx_t += delta
		_animate_done()
		if _fx_t >= DONE_DUR:
			_clear()
	elif Game.has_job():
		if _state == State.EMPTY or (_frags.is_empty() and _gesture == null):
			_rebuild(Game.current_job, false)
	elif _state == State.WORK:
		_clear()
	# PERF : l'icône agrandie ne change pas, on la fige une fois dessinée (voir `_on_frame_drawn`). À chaque réouverture de la
	# vue, on la redessine : les réglages d'affichage ont pu changer entre-temps.
	var shown := is_visible_in_tree()
	Game.assemble_hold = shown   # l'Atelier ouvert, c'est toi qui répares : le stagiaire assembleur attend que tu le refermes
	if shown and not _was_shown and _sv != null and is_instance_valid(_sv):
		_sv_age = 0
		_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_was_shown = shown
	if not is_visible_in_tree():
		return
	_rd_acc += delta
	# plafonné à 30 Hz (fond + fragments + stagiaires) ; 20 Hz en rendu logiciel ; 4 Hz quand rien ne bouge (établi vide, aucun stagiaire)
	var idle := _state == State.EMPTY and Game.intern_count() <= 0
	if _rd_acc >= (0.25 if idle else maxf(Sketch.redraw_interval, 0.033)):
		_rd_acc = 0.0
		for f in _frags:
			f.queue_redraw()
		if _gesture != null:
			_gesture.redraw()
		if _seams != null:
			_seams.queue_redraw()
		while not _pops.is_empty() and _clock - float(_pops[0][1]) > POP_DUR:
			_pops.pop_front()
		_fx.queue_redraw()
		queue_redraw()


## Fige le rendu de l'icône agrandie après SV_FRAMES images RÉELLEMENT dessinées. Une fenêtre en arrière-plan ou réduite
## (Wayland) ne dessine plus rien alors que `_process` tourne toujours : compter les tours de `_process` figeait une texture
## vide, et l'objet restait invisible pendant toute la réparation quand il s'était brisé jeu en arrière-plan.
func _on_frame_drawn() -> void:
	if _sv == null or not is_instance_valid(_sv) or _sv_age >= SV_FRAMES:
		return
	_sv_age += 1
	if _sv_age >= SV_FRAMES:
		_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED


## L'objet réparé : il se gonfle un peu puis se repose (0,5 s), un reflet le traverse (0,1 à 0,8 s), puis le tampon
## s'abat (STAMP_AT). En mouvements réduits : rien ne bouge, ni l'objet ni le reflet ; le tampon apparaît sur place.
func _animate_done() -> void:
	if _fx_t >= STAMP_AT + STAMP_LAND and not _stamped:
		_stamped = true
		Audio.sfx("stamp")
	if Access.reduced_motion:
		_frags_root.rotation = 0.0
		_frags_root.scale = Vector2.ONE
		_frags_root.position = Vector2.ZERO
		if _shine != null:
			_shine.visible = false
		return
	var k := clampf(_fx_t / 0.5, 0.0, 1.0)
	var s := 1.0 + 0.045 * sin(PI * k)
	var c := SQ_ORIGIN + Vector2(SQ, SQ) * 0.5
	_frags_root.rotation = 0.0
	_frags_root.scale = Vector2(s, s)
	_frags_root.position = c - c * s
	if _shine != null:
		var u := clampf((_fx_t - 0.1) / 0.7, 0.0, 1.0)
		_shine.visible = u > 0.0 and u < 1.0
		if _shine.visible:
			# une bande en biais qui glisse de gauche à droite, limitée au carré de l'objet
			var x := lerpf(-70.0, SQ + 70.0, u * u * (3.0 - 2.0 * u))
			var band := PackedVector2Array([Vector2(x - 26.0, SQ), Vector2(x + 20.0, SQ), Vector2(x + 90.0, 0.0), Vector2(x + 44.0, 0.0)])
			var sq := PackedVector2Array([Vector2.ZERO, Vector2(SQ, 0.0), Vector2(SQ, SQ), Vector2(0.0, SQ)])
			var cut := Geometry2D.intersect_polygons(band, sq)
			if cut.is_empty():
				_shine.visible = false
			else:
				var poly: PackedVector2Array = cut[0]
				var uvs := PackedVector2Array()
				for p in poly:
					uvs.append((p + UV0) * float(SV_SS))
				_shine.polygon = poly
				_shine.uv = uvs


## Le reflet de l'objet réparé : l'image de l'objet elle-même, ajoutée en lumière dans une bande (il ne déborde donc
## jamais de l'objet).
func _make_shine() -> void:
	if _shine != null and is_instance_valid(_shine):
		_shine.queue_free()
	_shine = null
	if _tex == null:
		return
	_shine = Polygon2D.new()
	_shine.position = SQ_ORIGIN
	_shine.texture = _tex
	_shine.color = Color(1.0, 0.96, 0.82, 0.55)
	if _shine_mat == null:
		_shine_mat = CanvasItemMaterial.new()
		_shine_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine.material = _shine_mat
	_shine.visible = false
	_frags_root.add_child(_shine)


## Étapes faites : fragments posés, ou étapes du geste.
func _placed_count() -> int:
	if _gesture != null and is_instance_valid(_gesture):
		return _gesture.done
	var c := 0
	for f in _frags:
		if is_instance_valid(f) and f.placed:
			c += 1
	return c


func _all_placed() -> bool:
	for f in _frags:
		if not f.placed:
			return false
	return not _frags.is_empty()


# ---------------------------------------------------------------- dessin

## Nom de la monnaie dont l'icône est sous la souris.
func _get_tooltip(at_position: Vector2) -> String:
	return CurrencyIcons.tooltip_at(_hits, at_position)


func _draw() -> void:
	_hits.clear()
	# fond : plan de travail
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Sketch.PAPER_DARK)
	Sketch.rrect(self, Rect2(3, 3, VIEW_SIZE.x - 6, VIEW_SIZE.y - 6), 10.0, Sketch.CLEAR, Sketch.INK_SOFT, 2.0, 3.0)
	Sketch.rrect(self, BENCH_RECT, 12.0, Sketch.WOOD, Sketch.INK, 2.5, 5.0)
	for k in 6:
		var y := BENCH_RECT.position.y + 40.0 + k * 62.0
		Sketch.line(self, Vector2(BENCH_RECT.position.x + 18.0, y), Vector2(BENCH_RECT.end.x - 18.0, y + (k % 2) * 4.0), Color(Sketch.WOOD_DARK, 0.45), 1.6, 20.0 + k, 1.6)
	Sketch.rrect(self, Rect2(BENCH_RECT.position.x, BENCH_RECT.end.y - 22.0, BENCH_RECT.size.x, 22.0), 6.0, Sketch.WOOD_DARK, Sketch.INK, 2.2, 9.0)
	# tapis / feuille de travail
	Sketch.rrect(self, MAT_RECT, 6.0, Sketch.PAPER, Sketch.INK_SOFT, 2.0, 11.0)
	Sketch.rrect(self, Rect2(MAT_RECT.position + Vector2(10, 10), MAT_RECT.size - Vector2(20, 20)), 4.0, Sketch.CLEAR, Color(Sketch.STONE, 0.6), 1.4, 12.0)

	# stock de Poussière : icône + montant (le nom s'affiche au survol)
	CurrencyIcons.text(self, "{pn} " + Game.pn.format(), Vector2(VIEW_SIZE.x - 424.0, 30.0), 18, Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, 400.0, null, _hits)
	var interns := clampi(Game.intern_count(), 0, MAX_INTERNS)
	# sur le bois, de part et d'autre de la feuille : le pot de colle et ce qu'il faut pour la matière en cours. Tant que
	# des morceaux sont éparpillés sur l'établi, le pot attend (un morceau se poserait dessus) : il sort quand on colle.
	if not _pieces_loose():
		_prop("pot_colle", Vector2(MAT_RECT.position.x - 78.0, MAT_RECT.end.y - 18.0))
	if _state != State.EMPTY:
		_prop(String(RepairData.BENCH_PROP.get(_variant, "")), Vector2(MAT_RECT.end.x + 74.0, MAT_RECT.end.y - 22.0))

	match _state:
		State.EMPTY:
			_draw_empty(interns)
		State.WORK:
			_draw_work(interns)
		State.DONE:
			Sketch.text(self, String(RepairData.DONE_TITLE.get(_variant, "Restauré.")), Vector2(24.0, 30.0), 20, Sketch.INK)
			if Game.buff_left > 0.0:
				Sketch.text(self, "Production ×%d pendant %d s" % [int(Game.buff_mult_val), ceili(Game.buff_left)], Vector2(24.0, 50.0), 16, Access.soft_col)
			_draw_interns(interns, false)


## Un accessoire peint posé sur l'établi (pivot : le milieu de sa base).
func _prop(art_name: String, at: Vector2) -> void:
	if art_name == "":
		return
	var tex := RepairGesture.art(art_name)
	if tex == null:
		return
	var pv: Vector2 = RepairGesture.PIVOT.get(art_name, tex.get_size() * 0.5)
	draw_texture_rect(tex, Rect2(at - pv * 0.5, tex.get_size() * 0.5), false)


## Vrai tant que des morceaux à recoller sont éparpillés sur l'établi (le pot de colle attend alors hors du bois).
func _pieces_loose() -> bool:
	return _state == State.WORK and _gesture == null and not bool(Game.current_job.get("assembled", false))


## Nom de l'objet en cours (objets ordinaires et objets de dossier).
func _item_name() -> String:
	return RepairData.item_name(_item_id)


## Les étapes du geste, en pastilles : dorées quand elles sont faites.
func _draw_pips(at: Vector2, made: int, total: int) -> void:
	for k in total:
		var c := at + Vector2(float(k) * 20.0, 0.0)
		draw_circle(c, 7.0, Sketch.INK)
		draw_circle(c, 5.2, Sketch.GOLD if k < made else Sketch.CREAM)
		if k < made:
			draw_circle(c + Vector2(-1.6, -1.8), 1.6, Color(Sketch.WHITE, 0.8))


func _draw_empty(interns: int) -> void:
	Sketch.rrect(self, Rect2(SQ_ORIGIN, Vector2(SQ, SQ)), 6.0, Sketch.CLEAR, Color(Sketch.STONE, 0.7), 1.6, 15.0)
	Sketch.title(self, "Aucun objet brisé.", Vector2(MAT_RECT.position.x, 232.0), 20, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, MAT_RECT.size.x)
	draw_multiline_string(Ui.body, Vector2(MAT_RECT.position.x + 50.0, 266.0), "Parfois l'objet que tu rends se brise dans tes mains : il arrive ici, en morceaux, pour être recollé.", HORIZONTAL_ALIGNMENT_CENTER, MAT_RECT.size.x - 100.0, 18, -1, Access.soft_col)
	Sketch.text(self, "Stagiaires en attente : %d" % interns, Vector2(24.0, 30.0), 18, Access.soft_col)
	_draw_interns(interns, false)


func _draw_work(interns: int) -> void:
	var job: Dictionary = Game.current_job
	if job.is_empty():
		return
	var placed_n := _placed_count()
	var assembled: bool = bool(job.get("assembled", false))
	var progress: float = clampf(float(job.get("progress", 0.0)), 0.0, 1.0)
	# emplacement fantôme (fragments seulement : un geste montre l'objet entier)
	if not assembled:
		if _tex != null and _gesture == null:
			# la silhouette de l'objet entier, pâle : c'est là que vont les morceaux (pas de cadre, pas de consigne)
			draw_texture_rect_region(_tex, Rect2(SQ_ORIGIN, Vector2(SQ, SQ)), Rect2(UV0 * float(SV_SS), Vector2(SQ, SQ) * float(SV_SS)), Color(1, 1, 1, 0.2))
		# en-tête : le nom de l'objet, puis ce qu'il lui faut en deux mots et les étapes en pastilles. Aucune phrase d'aide,
		# aucune touche (elles sont dans Réglages → Touches) : le geste se lit sur l'objet.
		Sketch.text(self, _item_name(), Vector2(24.0, 30.0), 20, Sketch.INK)
		if Game.auto_assemble_blocked():
			var wait_txt := WAIT_TEXT % [Game.repair_pn_cost(job).format(), Game.pn.format()]
			# deux lignes à 15 px au plus, plutôt qu'une seule réduite à 12 px (illisible avec de grands nombres) ; elles
			# restent au-dessus de l'établi
			CurrencyIcons.para(self, wait_txt, Vector2(24.0, 50.0), 15, VIEW_SIZE.x - 48.0, Access.alert_col, 0.0, null, _hits)
		else:
			var what := String(RepairData.WORK_TITLE.get(_variant, RepairData.WORK_TITLE[RepairData.RECOLLER]))
			Sketch.text(self, what, Vector2(24.0, 52.0), 16, Access.soft_col)
			var tw := Ui.body.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			_draw_pips(Vector2(24.0 + tw + 20.0, 46.0), placed_n, _n)
		_draw_interns(interns, false)
		return
	# recollage en cours : l'en-tête et le temps restant suivent l'état réel de la colle (voir glue_funded)
	var funded := glue_funded(job)
	var remain_s: float = Game.repair_duration(job) * (1.0 - progress) * (1.0 if funded else DRY_SLOWDOWN)
	Sketch.text(self, String(RepairData.CREW_TITLE.get(_variant, "Les stagiaires recollent…")), Vector2(24.0, 30.0), 20, Sketch.INK)
	Sketch.text(self, "Reste environ %s" % _fmt_time(remain_s), Vector2(24.0, 50.0), 16, Access.soft_col)
	var glue_txt := glue_header(job)
	CurrencyIcons.text(self, glue_txt, Vector2(24.0, 70.0), CurrencyIcons.fit_size(glue_txt, 16, VIEW_SIZE.x - 48.0), Access.accent_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)
	# barre façon tampon encreur
	Sketch.rrect(self, BAR_RECT, 6.0, Sketch.CREAM, Sketch.INK, 2.2, 21.0)
	var inner := Rect2(BAR_RECT.position + Vector2(5, 5), Vector2((BAR_RECT.size.x - 10.0) * progress, BAR_RECT.size.y - 10.0))
	if inner.size.x >= 8.0:
		Sketch.rrect(self, inner, 3.0, Color(Sketch.ACCENT, 0.55), Sketch.CLEAR, 0.0, 22.0)
		var x := inner.position.x + 10.0
		while x < inner.end.x - 2.0:
			draw_line(Vector2(x, inner.position.y + 2.0), Vector2(x, inner.end.y - 2.0), Color(Sketch.ACCENT, 0.35), 1.0)
			x += 14.0
	Sketch.title(self, "%d %%" % int(progress * 100.0), Vector2(BAR_RECT.position.x, BAR_RECT.position.y + 17.0), 14, Sketch.INK, HORIZONTAL_ALIGNMENT_CENTER, BAR_RECT.size.x)
	if not funded:
		CurrencyIcons.text_fit(self, SLOW_TEXT, VIEW_SIZE.x * 0.5, 522.0, 17, VIEW_SIZE.x - 40.0, Access.alert_col, null, _hits)
	_draw_interns(interns, true)


## La Poussière suffit-elle pour finir le recollage ? Même règle que `Game._repair_funded` : sinon la colle sèche, ne
## consomme plus rien et recolle DRY_SLOWDOWN fois moins vite.
static func glue_funded(job: Dictionary) -> bool:
	var progress: float = clampf(float(job.get("progress", 0.0)), 0.0, 1.0)
	return progress >= 1.0 or Game.pn.gte(Game.repair_pn_cost(job).mul_f(1.0 - progress))


## Troisième ligne de l'en-tête pendant le recollage : ce que la colle consomme, ou la colle à sec.
static func glue_header(job: Dictionary) -> String:
	var gain := Game.repair_pn_gain(job).format()
	if not glue_funded(job):
		return DRY_TEXT % gain
	var rate: float = Game.repair_pn_cost(job).to_float() / maxf(Game.repair_duration(job), 0.1)
	return GLUE_TEXT % [BigNum.from_float(rate).format(), gain]


func _fmt_time(s: float) -> String:
	var secs := maxi(0, int(ceilf(s)))
	if secs >= 60:
		return "%d min %02d s" % [secs / 60, secs % 60]
	return "%d s" % secs


# ---------------------------------------------------------------- stagiaires

var _crew: InternArt = null   # les pantins de la rangée (créés au premier dessin)


## Un stagiaire squelette par niveau de l'Atelier (MAX_INTERNS au plus), en rang sous l'établi : des pantins du style V3
## (images de `res://art/atelier/`, voir InternArt). Ils attendent, sursautent quand un fragment est posé, recollent le
## pinceau à la main, et fêtent l'objet réparé. Rien ne monte jusqu'aux textes de la barre de recollage.
func _draw_interns(count: int, working: bool) -> void:
	if count <= 0:
		return
	if _crew == null:
		_crew = InternArt.new()
	_crew.watch(_placed_count(), _time)
	var mood := InternArt.Mood.WAIT
	if working:
		mood = InternArt.Mood.WORK
	elif _state == State.WORK:
		mood = InternArt.Mood.WATCH
	elif _state == State.DONE:
		mood = InternArt.Mood.CHEER
	for i in count:
		_draw_intern(Vector2(InternArt.slot_x(i, count, VIEW_SIZE.x * 0.5), InternArt.FEET_Y), i, mood)


func _draw_intern(feet: Vector2, idx: int, mood: InternArt.Mood) -> void:
	_crew.draw(self, feet, idx, mood, _time)


# ---------------------------------------------------------------- effets (au-dessus des fragments)

func _draw_fx() -> void:
	_draw_pops()
	if _state == State.WORK and Game.has_job():
		var job: Dictionary = Game.current_job
		if bool(job.get("assembled", false)) and float(job.get("progress", 0.0)) < 1.0:
			_draw_glue()
	elif _state == State.DONE:
		_draw_sparkles()


## Une image peinte de l'Atelier sur la couche des effets, posée sur son pivot (les images sont au double : d'où le 0,5).
func _fx_sprite(art_name: String, at: Vector2, rot: float, sc: float, col: Color) -> void:
	var tex := RepairGesture.art(art_name)
	if tex == null:
		return
	_fx.draw_set_transform(at, rot, Vector2(sc, sc) * 0.5)
	_fx.draw_texture(tex, -(RepairGesture.PIVOT.get(art_name, tex.get_size() * 0.5) as Vector2), col)
	_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Éclat d'un morceau qui vient de se poser : il surgit, dépasse un peu, s'efface (taille figée en mouvements réduits).
func _draw_pops() -> void:
	for p: Array in _pops:
		var k := clampf((_clock - float(p[1])) / POP_DUR, 0.0, 1.0)
		var sc := 1.0
		if not Access.reduced_motion:
			var m := clampf(k / 0.3, 0.0, 1.0) - 1.0
			sc = 0.3 + 0.9 * (1.0 + 2.70158 * m * m * m + 1.70158 * m * m)
		_fx_sprite("eclat", p[0], 0.0, sc, Color(1, 1, 1, clampf((1.0 - k) * 2.2, 0.0, 1.0)))


## Les finitions des stagiaires : leur outil va et vient sur l'objet (posé au coin en mouvements réduits), et de
## petits éclats naissent là où il passe.
func _draw_glue() -> void:
	var c := SQ_ORIGIN + Vector2(SQ, SQ) * 0.5
	var tool_name := String(RepairData.CREW_TOOL.get(_variant, ""))
	if tool_name != "":
		var at := c + Vector2(62.0, 48.0)
		if not Access.reduced_motion:
			at = c + Vector2(cos(_time * 1.5) * 64.0, sin(_time * 2.3) * 42.0)
		_fx_sprite(tool_name, at + Vector2(3.0, 6.0), 0.0, 1.0, Color(0.29, 0.25, 0.35, 0.3))
		_fx_sprite(tool_name, at, 0.0, 1.0, Color.WHITE)
	for k in 3:
		var s := fposmod(_time * 0.7 + float(k) * 0.37, 1.0)
		var p := c + Vector2(Sketch.noise(8.0, k) * SQ * 0.5, Sketch.noise(9.0, k) * SQ * 0.5)
		_fx_sprite("eclat", p, 0.0, 0.35 + 0.3 * sin(s * PI), Color(1, 1, 1, 0.8 * sin(s * PI)))


## La fin : des éclats autour de l'objet, le tampon qui s'abat sur lui comme CLASSÉ (grand et penché, posé en 0,2 s en
## dépassant un peu), et la Poussière gagnée qui monte vers le compteur, avec dessous la prime d'Éther d'une réparation
## faite à la main. En mouvements réduits : mêmes informations,
## sur place (le tampon et le gain apparaissent sans bouger).
func _draw_sparkles() -> void:
	var t := _fx_t
	var out := clampf((DONE_DUR - t) / 0.4, 0.0, 1.0)
	if t >= 0.25 and t <= DONE_DUR - 0.4:
		for k in 6:
			var ph := fposmod((t - 0.25) / 1.3 + float(k) / 6.0, 1.0)
			var ang := TAU * float(k) / 6.0 + 0.4
			var p := SQ_ORIGIN + Vector2(SQ, SQ) * 0.5 + Vector2(cos(ang) * 132.0, sin(ang) * 112.0)
			# en mouvements réduits l'éclat ne grossit pas : il s'allume et s'éteint sur place
			var sc := 0.85 if Access.reduced_motion else 0.5 + 0.5 * sin(ph * PI)
			_fx_sprite("eclat", p, 0.0, sc, Color(1, 1, 1, 0.9 * sin(ph * PI)))
	if t >= STAMP_AT:
		var age := t - STAMP_AT
		var word := String(RepairData.DONE_STAMP.get(_variant, "RESTAURÉ"))
		var center := SQ_ORIGIN + Vector2(SQ - 52.0, SQ - 40.0)
		var k := clampf(age / STAMP_LAND, 0.0, 1.0)
		var zoom := 1.0
		var tilt := -0.12
		if not Access.reduced_motion:
			var m := k - 1.0
			zoom = lerpf(1.9, 1.0, 1.0 + 2.70158 * m * m * m + 1.70158 * m * m)
			tilt = -0.12 - 0.10 * (1.0 - k)
		var a := out * clampf(age / (0.15 if Access.reduced_motion else 0.06), 0.0, 1.0)
		if a > 0.02:
			_stamp_plate(word, center, 30, a, tilt, zoom)
	# la Poussière gagnée, puis la prime d'Éther d'une réparation faite à la main, juste dessous
	for row: Array in [[_done_gain, 0.9, 0.0], [_done_prime, 1.25, 34.0]]:
		var t0 := float(row[1])
		if String(row[0]) == "" or t < t0:
			continue
		var g := clampf((t - t0) / 1.2, 0.0, 1.0)
		var rise := 0.0 if Access.reduced_motion else 30.0 * (1.0 - (1.0 - g) * (1.0 - g))
		var ga := clampf((t - t0) / 0.2, 0.0, 1.0) * out
		CurrencyIcons.text(_fx, String(row[0]), Vector2(SQ_ORIGIN.x, SQ_ORIGIN.y + 8.0 + float(row[2]) - rise), 24,
				Color(Access.accent_col, ga), HORIZONTAL_ALIGNMENT_CENTER, SQ, Ui.title, null, 0.0, 5, Color(Sketch.CREAM, ga))


## Le tampon de fin : un cadre et un mot à l'encre de tampon, posés sur l'objet. Aucune plaque derrière : un liseré clair
## autour du cadre et des lettres suffit à les lire sur l'objet.
func _stamp_plate(word: String, center: Vector2, fs: int, a: float, tilt: float, zoom: float) -> void:
	var w := Ui.title.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22.0
	var h := fs + 14.0
	var col := Color(Access.stamp_col, 0.92 * a)
	_fx.draw_set_transform(center, tilt, Vector2(zoom, zoom))
	Sketch.rrect(_fx, Rect2(-w * 0.5, -h * 0.5, w, h), 5.0, Sketch.CLEAR, Color(Sketch.CREAM, 0.7 * a), 6.0, 61.0)
	Sketch.rrect(_fx, Rect2(-w * 0.5, -h * 0.5, w, h), 5.0, Sketch.CLEAR, col, 3.0, 61.0)
	_fx.draw_string_outline(Ui.title, Vector2(-w * 0.5, fs * 0.36), word, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 4, Color(Sketch.CREAM, 0.7 * a))
	_fx.draw_string(Ui.title, Vector2(-w * 0.5, fs * 0.36), word, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)
	_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
