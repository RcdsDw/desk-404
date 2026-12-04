extends Node
## Plancher de FPS du rendu logiciel sous Xvfb : scène vide, 1 aplat plein écran, 1 texture plein écran, N petits quads.

func _ready() -> void:
	Engine.max_fps = 0
	await _m("scène vide", func() -> Node: return Node2D.new())
	var img := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.8, 0.7, 1.0))
	var tex := ImageTexture.create_from_image(img)
	await _m("texture 1280x720 blend normal", func() -> Node:
		var t := TextureRect.new(); t.texture = tex; t.size = Vector2(1280, 720); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE; return t)
	await _m("texture 1280x720 blend DISABLED", func() -> Node:
		var t := TextureRect.new(); t.texture = tex; t.size = Vector2(1280, 720); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE
		t.material = _opaque(); return t)
	await _m("2x texture 1280x720 DISABLED", func() -> Node:
		var r := Node2D.new()
		for i in 2:
			var t := TextureRect.new(); t.texture = tex; t.size = Vector2(1280, 720); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE
			t.material = _opaque(); r.add_child(t)
		return r)
	await _m("texture 880x350 normal", func() -> Node:
		var t := TextureRect.new(); t.texture = tex; t.size = Vector2(880, 350); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_SCALE; return t)
	get_tree().quit()


func _opaque() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode blend_disabled;\nvoid fragment() { COLOR = texture(TEXTURE, UV); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _m(name: String, mk: Callable) -> void:
	var n: Node = mk.call()
	add_child(n)
	for i in 20:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
	var ms := float(Time.get_ticks_usec() - t0) / 60000.0
	print("[floor] %-32s %.1f ms/image (%.0f FPS)" % [name, ms, 1000.0 / ms])
	n.queue_free()
	await get_tree().process_frame
