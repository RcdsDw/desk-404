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
const SV_FRAMES := 4                       # images réellement dessinées avant de figer le rendu de l'icône agrandie
const MAX_INTERNS := 8
# L'établi commence sous l'en-tête (trois lignes de texte, lignes de base 30, 50 et 70) : rien ne s'écrit sur le bois.
const MAT_RECT := Rect2(206.0, 100.0, 420.0, 334.0)
const BENCH_RECT := Rect2(24.0, 80.0, 784.0, 396.0)
const SCATTER_RECT := Rect2(8.0, 80.0, 816.0, 390.0)
const BAR_RECT := Rect2(150.0, 484.0, 532.0, 24.0)
# Messages de l'établi. Les montants de Poussière portent l'icône ({pn}) ; la phrase sans montant garde le nom, suivi de l'icône.
const WAIT_TEXT := "Le stagiaire assembleur attend : il lui faut {pn} %s pour la colle (tu as {pn} %s). Pose les fragments toi-même ou sers d'autres âmes."
const GLUE_TEXT := "Réparation en cours : la colle consomme {pn} −%s /s. À la fin : {pn} +%s."
## En-tête quand la Poussière manque (même règle que `Game._repair_funded`) : la colle ne consomme plus rien et recolle
## DRY_SLOWDOWN fois moins vite. SLOW_TEXT, sous la barre, dit pourquoi et comment en sortir.
const DRY_TEXT := "Colle à sec : elle ne te coûte plus rien, mais elle prend son temps. À la fin : {pn} +%s."
const DRY_SLOWDOWN := 4.0   # Game._tick_repair : recollage au quart de vitesse sans Poussière
const SLOW_TEXT :="Pas assez de Poussière de nostalgie {pn} : la colle sèche, recollage au ralenti (4× plus lent). Sers des âmes pour en gagner."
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
	var edge_a: float = 0.45
	## Le morceau de l'image agrandie, rien d'autre : sans fond, le bois de l'établi se voit autour de l'objet (pas de plaque
	## claire). Le trait de crayon du bord dit jusqu'où va le fragment, puis s'efface une fois posé.
	var art: Polygon2D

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
var _hits: Array = []       # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol
## L'image agrandie sort d'un SubViewport transparent : ses couleurs sont déjà multipliées par l'alpha. Les fragments la
## dessinent avec ce mélange, sinon les bords doux de l'objet et le halo d'un objet de dossier ressortiraient assombris.
static var _art_mat: CanvasItemMaterial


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


func _on_repair_finished(job: Dictionary, _summary: Dictionary) -> void:
	if _state != State.WORK or (_frags.is_empty() and _gesture == null):
		_rebuild(job, true)
	if _gesture != null:
		_gesture.finish_all()
	for f in _frags:
		if not f.placed:
			_set_placed(f, false)
	_state = State.DONE
	_fx_t = 0.0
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
		_gesture.setup(SQ, _tex, UV0, float(SV_SS), _art_mat, _n, done_count, 4111 + _item_id * 613)
		_frags_root.add_child(_gesture)
		_state = State.WORK
		return
	# découpe déterministe
	var polys := _make_pieces(_item_id, _n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337 + _item_id * 7919
	var start := rng.randf() * TAU
	var shift := rng.randi_range(1, _n - 1)
	var center := SQ_ORIGIN + Vector2(SQ, SQ) * 0.5
	for i in polys.size():
		var f := Frag.new()
		f.poly = polys[i]
		f.slot = SQ_ORIGIN
		var cen := Vector2.ZERO
		var bb_min := Vector2(INF, INF)
		var bb_max := Vector2(-INF, -INF)
		for p in f.poly:
			cen += p
			bb_min = bb_min.min(p)
			bb_max = bb_max.max(p)
		f.centroid = cen / float(f.poly.size())
		f.art = Polygon2D.new()
		f.art.polygon = f.poly
		var uvs := PackedVector2Array()
		for p in f.poly:
			uvs.append((p + UV0) * float(SV_SS))
		f.art.uv = uvs
		f.art.texture = _tex
		f.art.material = _art_mat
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
	_state = State.WORK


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
			_frags_root.move_child(f, -1)
			return


func _release() -> void:
	if _drag == null:
		return
	var f := _drag
	_drag = null
	f.near = false
	if f.position.distance_to(f.slot) <= SNAP_DIST:
		_set_placed(f, true)
	elif f.position.distance_to(_grab_from) > SLIP_DIST:
		Game.job_slip()   # Mains Douces : fragment lâché hors de sa place (un simple clic sans le bouger ne compte pas)


func _set_placed(f: Frag, notify: bool) -> void:
	if f.placed:
		return
	f.placed = true
	f.near = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(f, "position", f.slot, 0.16).from(f.slot + Vector2(0.0, -7.0)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "edge_a", 0.0, 0.5)
	f.position = f.slot
	if notify:
		Game.job_piece_placed()
		Audio.sfx("piece")


# ---------------------------------------------------------------- boucle

func _process(delta: float) -> void:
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


func _animate_done() -> void:
	var k := clampf(_fx_t / 0.6, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var r := -0.08 * (1.0 - e)
	var s := 1.0 + 0.05 * sin(PI * k)
	var c := SQ_ORIGIN + Vector2(SQ, SQ) * 0.5
	_frags_root.rotation = r
	_frags_root.scale = Vector2(s, s)
	_frags_root.position = c - (c * s).rotated(r)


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

	match _state:
		State.EMPTY:
			_draw_empty(interns)
		State.WORK:
			_draw_work(interns)
		State.DONE:
			Sketch.text(self, String(RepairData.DONE_TITLE.get(_variant, "Restauré.")), Vector2(24.0, 30.0), 20, Sketch.INK)
			Sketch.text(self, "L'objet est prêt à retourner à son propriétaire.", Vector2(24.0, 50.0), 16, Access.soft_col)
			_draw_interns(interns, false)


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
			draw_texture_rect_region(_tex, Rect2(SQ_ORIGIN, Vector2(SQ, SQ)), Rect2(UV0 * float(SV_SS), Vector2(SQ, SQ) * float(SV_SS)), Color(1, 1, 1, 0.16))
			Sketch.rrect(self, Rect2(SQ_ORIGIN, Vector2(SQ, SQ)), 6.0, Sketch.CLEAR, Color(Sketch.ACCENT, 0.3), 1.6, 16.0)
		Sketch.text(self, String(RepairData.WORK_TITLE.get(_variant, RepairData.WORK_TITLE[RepairData.RECOLLER])) % [placed_n, _n], Vector2(24.0, 30.0), 20, Sketch.INK)
		if Game.auto_assemble_blocked():
			var wait_txt := WAIT_TEXT % [Game.repair_pn_cost(job).format(), Game.pn.format()]
			# deux lignes à 15 px au plus, plutôt qu'une seule réduite à 12 px (illisible avec de grands nombres) ; elles prennent
			# la place de la consigne (le message dit déjà de poser les fragments soi-même) et restent au-dessus de l'établi
			CurrencyIcons.para(self, wait_txt, Vector2(24.0, 50.0), 15, VIEW_SIZE.x - 48.0, Access.alert_col, 0.0, null, _hits)
		elif _gesture == null:
			# les touches sont listées dans Réglages → Touches, jamais ici ; un geste se comprend sans phrase
			Sketch.text(self, "Fais glisser chaque fragment sur son emplacement.", Vector2(24.0, 50.0), 16, Access.soft_col)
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
	if _state == State.WORK and Game.has_job():
		var job: Dictionary = Game.current_job
		if bool(job.get("assembled", false)) and float(job.get("progress", 0.0)) < 1.0:
			_draw_glue()
	elif _state == State.DONE:
		_draw_sparkles()


func _draw_glue() -> void:
	for k in 7:
		var t := fposmod(_time * 0.45 + float(k) / 7.0, 1.0)
		var x := SQ_ORIGIN.x + 20.0 + (Sketch.noise(3.0, k) + 0.5) * (SQ - 40.0)
		var y := SQ_ORIGIN.y - 30.0 + t * (SQ + 40.0)
		var a := sin(t * PI)
		var col := Color(GLUE, 0.8 * a)
		_fx.draw_circle(Vector2(x, y), 3.2, col)
		_fx.draw_colored_polygon(PackedVector2Array([Vector2(x - 2.6, y - 1.0), Vector2(x, y - 8.0), Vector2(x + 2.6, y - 1.0)]), col)
	# petits éclats autour des fissures
	for k in 4:
		var s := fposmod(_time * 0.8 + float(k) * 0.37, 1.0)
		var p := SQ_ORIGIN + Vector2((Sketch.noise(8.0, k) + 0.5) * SQ, (Sketch.noise(9.0, k) + 0.5) * SQ)
		_star(p, 4.0 + 3.0 * s, Color(Sketch.GOLD, 0.6 * sin(s * PI)))


func _draw_sparkles() -> void:
	var t := _fx_t
	for k in 9:
		var ph := fposmod((t - 0.3) / 1.2 + float(k) / 9.0, 1.0)
		if t < 0.3 or t > DONE_DUR - 0.4:
			continue
		var p := SQ_ORIGIN + Vector2((Sketch.noise(5.0, k) + 0.5) * SQ, (Sketch.noise(6.0, k) + 0.5) * SQ)
		_star(p, 5.0 + 6.0 * sin(ph * PI), Color(Sketch.GOLD, 0.85 * sin(ph * PI)))
	if t > 0.9:
		var a := clampf((t - 0.9) / 0.3, 0.0, 1.0) * clampf((DONE_DUR - t) / 0.5, 0.0, 1.0)
		if a > 0.05:
			Sketch.stamp(_fx, String(RepairData.DONE_STAMP.get(_variant, "RESTAURÉ")), Vector2(560.0, 118.0), 20, Color(Access.alert_col, a), -0.12)


func _star(p: Vector2, r: float, col: Color) -> void:
	if col.a <= 0.02 or r < 1.0:
		return
	_fx.draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), col, 1.6)
	_fx.draw_line(p + Vector2(0, -r), p + Vector2(0, r), col, 1.6)
	var d := r * 0.5
	_fx.draw_line(p + Vector2(-d, -d), p + Vector2(d, d), Color(col, col.a * 0.6), 1.2)
	_fx.draw_line(p + Vector2(-d, d), p + Vector2(d, -d), Color(col, col.a * 0.6), 1.2)
