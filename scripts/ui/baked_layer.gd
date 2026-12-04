class_name BakedLayer
extends Control
## Cuit un nœud de dessin (Control qui se dessine lui-même) dans une texture : le nœud « art » est créé par `factory`, vit dans un
## SubViewport transparent rendu UNE fois (UPDATE_ONCE), puis la couche s'affiche comme un seul quad texturé.
## Le propriétaire dessine lui-même en vectoriel (repli) et arrête de le faire quand `baked` est émis ; si `failed` est émis,
## il continue en vectoriel. Ne fait rien si `Sketch.bake_static` est faux (ou en headless, sauf `Sketch.bake_in_headless`).
## Exemple : Background (mur, bureau) : voir background.gd. Pour un `painter(ci)` simple, utiliser DrawLayer(..., true).

signal baked
signal failed

var factory: Callable = Callable()
## Vrai si l'art est entièrement opaque (aucun pixel transparent) : la texture est alors copiée sans mélange (moins cher en rendu logiciel).
var opaque: bool = false

var _vp: SubViewport
var _tex: TextureRect
var _state: int = 0   # 0 inactif, 1 attend le dessin du nœud, 2 attend le rendu, 3 prêt
var _frames: int = 0

static var _mat: CanvasItemMaterial
static var _mat_opaque: ShaderMaterial
static var _check_ok: bool = false


func _init(f: Callable = Callable(), sz: Vector2 = Vector2.ZERO) -> void:
	factory = f
	size = sz
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func available() -> bool:
	return Sketch.bake_static and (Sketch.bake_in_headless or DisplayServer.get_name() != "headless")


func _ready() -> void:
	if not available() or not factory.is_valid() or size.x < 8.0 or size.y < 8.0:
		failed.emit()
		return
	var s := 1.0
	var vp := get_viewport()
	if vp != null:
		s = clampf(snappedf(vp.get_final_transform().get_scale().x, 0.5), 1.0, 2.0)
	var isize := Vector2i(ceili(size.x), ceili(size.y))
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.size = Vector2i((Vector2(isize) * s).ceil())
	_vp.size_2d_override = isize
	_vp.size_2d_override_stretch = s > 1.01
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var art: Node = factory.call()
	_vp.add_child(art)
	add_child(_vp)
	if _mat == null:
		_mat = CanvasItemMaterial.new()
		_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_tex = TextureRect.new()
	_tex.texture = _vp.get_texture()
	_tex.material = _opaque_material() if opaque else _mat
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.size = size
	_tex.visible = false
	add_child(_tex)
	_state = 1
	_frames = 0


func _process(_delta: float) -> void:
	if _state == 0 or _state == 3:
		return
	_frames += 1
	if _state == 1 and _frames >= 1:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_state = 2
		_frames = 0
	elif _state == 2 and _frames >= 2:
		if not verify(_vp):
			Sketch.bake_static = false
			push_warning("BakedLayer : la cuisson de texture ne produit rien sur ce pilote, désactivée (dessin vectoriel conservé).")
			_state = 0
			_vp.queue_free()
			_tex.queue_free()
			failed.emit()
			return
		_tex.visible = true
		_state = 3
		baked.emit()


static func _opaque_material() -> ShaderMaterial:
	if _mat_opaque == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nrender_mode blend_disabled;\nvoid fragment() { COLOR = vec4(texture(TEXTURE, UV).rgb, 1.0); }"
		_mat_opaque = ShaderMaterial.new()
		_mat_opaque.shader = sh
	return _mat_opaque


## Contrôle de la 1re cuisson du jeu : l'image doit contenir des pixels (sinon le pilote ne gère pas ce chemin).
static func verify(vp: SubViewport) -> bool:
	if _check_ok or DisplayServer.get_name() == "headless":
		return true
	var img: Image = vp.get_texture().get_image()
	if img == null or img.is_empty():
		return true
	if img.is_invisible():
		return false
	_check_ok = true
	return true
