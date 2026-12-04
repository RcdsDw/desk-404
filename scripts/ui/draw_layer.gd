class_name DrawLayer
extends Control
## Couche de dessin pilotée par une fonction : `painter.call(self)` est appelée à chaque redessin.
## Pour le décor statique (bureau, tapis), on ne redessine qu'une fois : le dessin crayonné coûte cher.
##
## Option `bake` (couche statique) : quand `Sketch.bake_static` est actif (rendu logiciel ou qualité <= 1), la couche est « cuite » :
## dessinée UNE fois dans un SubViewport transparent (UPDATE_ONCE), puis affichée comme un seul quad texturé. Les centaines de
## primitives vectorielles ne sont plus rasterisées à chaque image. Garanties :
##  - le dessin vectoriel reste affiché tant que la texture n'est pas prête (3 images au moins) : jamais de trou ;
##  - `queue_redraw()` sur la couche = invalidation : le vectoriel revient et une nouvelle cuisson démarre ;
##  - contrôle automatique de la 1re cuisson (lecture de l'image : toute transparente => cuisson coupée pour tout le jeu) ;
##  - hors du rect (0,0,size) rien n'est cuit : ne pas dessiner de débordement dans une couche cuite.
## Interrupteur : Sketch.bake_static (DESK404_BAKE=0 pour couper chez le client). Voir docs/PERF.md.

var painter: Callable = Callable()
var bake: bool = false

var _vp: SubViewport
var _inner: _BakePainter
var _tex: TextureRect
var _state: int = 0          # 0 vectoriel ; 1 attend le dessin interne ; 2 attend le rendu ; 3 texture affichée
var _frames: int = 0
var _finalizing: bool = false

static var _mat: CanvasItemMaterial


class _BakePainter extends Control:
	var fn: Callable = Callable()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if fn.is_valid():
			var old := Sketch.detail
			Sketch.detail = Sketch.bake_detail()
			fn.call(self)
			Sketch.detail = old


func _init(p: Callable = Callable(), baked: bool = false) -> void:
	painter = p
	bake = baked
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _ready() -> void:
	queue_redraw()


func _can_bake() -> bool:
	if not bake or not Sketch.bake_static or size.x < 8.0 or size.y < 8.0:
		return false
	return Sketch.bake_in_headless or DisplayServer.get_name() != "headless"


func _paint(ci: CanvasItem) -> void:
	if not painter.is_valid():
		return
	if bake and Sketch.bake_static:
		var old := Sketch.detail
		Sketch.detail = Sketch.bake_detail()
		painter.call(ci)
		Sketch.detail = old
	else:
		painter.call(ci)


func _draw() -> void:
	if _finalizing:
		_finalizing = false
		return   # la texture cuite est affichée : on ne laisse aucune commande vectorielle
	if not _can_bake():
		if _state != 0:
			_drop_bake()
		_paint(self)
		return
	_paint(self)       # vectoriel visible pendant la cuisson (et lors d'une invalidation)
	_start_bake.call_deferred()


func _start_bake() -> void:
	if not is_inside_tree() or not _can_bake():
		return
	if _vp == null:
		_make_nodes()
	var s := 1.0
	var vp := get_viewport()
	if vp != null:
		s = clampf(snappedf(vp.get_final_transform().get_scale().x, 0.5), 1.0, 2.0)
	var isize := Vector2i(ceili(size.x), ceili(size.y))
	_vp.size = Vector2i((Vector2(isize) * s).ceil())
	_vp.size_2d_override = isize
	_vp.size_2d_override_stretch = s > 1.01
	_inner.size = Vector2(isize)
	_inner.fn = painter
	_inner.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_tex.visible = false
	_tex.size = size
	_state = 1
	_frames = 0
	set_process(true)


func _make_nodes() -> void:
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_inner = _BakePainter.new()
	_vp.add_child(_inner)
	add_child(_vp)
	if _mat == null:
		_mat = CanvasItemMaterial.new()
		_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA   # un viewport transparent produit de l'alpha prémultiplié
	_tex = TextureRect.new()
	_tex.texture = _vp.get_texture()
	_tex.material = _mat
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.visible = false
	add_child(_tex)


func _process(_delta: float) -> void:
	_frames += 1
	if _state == 1 and _frames >= 1:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_state = 2
		_frames = 0
	elif _state == 2 and _frames >= 2:
		if not _verify():
			Sketch.bake_static = false
			push_warning("DrawLayer : la cuisson de texture ne produit rien sur ce pilote, désactivée (retour au dessin vectoriel).")
			_drop_bake()
			queue_redraw()
			return
		_tex.visible = true
		_state = 3
		_finalizing = true
		set_process(false)
		queue_redraw()


func _verify() -> bool:
	return BakedLayer.verify(_vp)


func _drop_bake() -> void:
	_state = 0
	_finalizing = false
	set_process(false)
	if _tex != null:
		_tex.visible = false
