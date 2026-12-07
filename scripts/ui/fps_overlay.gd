class_name FpsOverlay
extends CanvasLayer
## Diagnostic de performance : F3 affiche / masque un petit cadre (FPS, temps d'image, carte graphique, pilote, nombre
## de draw calls et de primitives, qualité du dessin). Avertit en rouge quand le rendu est LOGICIEL (llvmpipe) :
## dans ce cas le jeu travaille avec le processeur et non avec la carte graphique (voir docs/PERF.md).
## À ajouter une fois à la scène principale : `add_child(FpsOverlay.new())`. Lancer avec `-- --fps` l'affiche d'emblée.

const REFRESH := 0.5

var _panel: Control
var _label: Label
var _warn: Label
var _acc: float = 0.0
var _frames: int = 0
var _worst: float = 0.0
var _slow: int = 0


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_panel = Control.new()
	_panel.position = Vector2(8.0, 8.0)
	_panel.size = Vector2(440.0, 176.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var bg := ColorRect.new()
	bg.color = Color(Sketch.SLATE.darkened(0.3), 0.92)   # ardoise sombre de la palette V3 (jamais de noir pur ni de gris neutre)
	bg.size = _panel.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(bg)
	_label = Label.new()
	_label.position = Vector2(8.0, 4.0)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Sketch.CREAM)   # ≈ 10:1 sur l'ardoise
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)
	_warn = Label.new()
	_warn.position = Vector2(8.0, 4.0)
	_warn.add_theme_font_size_override("font_size", 15)
	_warn.add_theme_color_override("font_color", Sketch.STAMP.lerp(Sketch.CREAM, 0.5))   # brique claire : ≈ 6:1 sur l'ardoise
	_warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_warn)
	_panel.visible = "--fps" in OS.get_cmdline_user_args() or "--fps" in OS.get_cmdline_args()
	set_process(_panel.visible)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_panel.visible = not _panel.visible
		set_process(_panel.visible)
		_acc = 0.0
		_frames = 0
		_worst = 0.0
		_slow = 0
		_refresh()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_acc += delta
	_frames += 1
	_worst = maxf(_worst, delta)
	if delta > 0.0215:
		_slow += 1
	if _acc >= REFRESH:
		_refresh()
		_acc = 0.0
		_frames = 0
		_worst = 0.0


func _refresh() -> void:
	var fps := float(_frames) / maxf(_acc, 0.001) if _frames > 0 else float(Engine.get_frames_per_second())
	var soft := Sketch.is_software_renderer()
	var lines := PackedStringArray()
	lines.append("")
	if soft:
		lines.append("")
	lines.append("%.0f FPS   image moy. %.1f ms   pire %.1f ms   (%d images > 21 ms)" % [fps, 1000.0 / maxf(fps, 1.0), _worst * 1000.0, _slow])
	lines.append("GPU : %s" % RenderingServer.get_video_adapter_name())
	lines.append("Pilote : %s / %s   Affichage : %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_current_rendering_method(), DisplayServer.get_name()])
	lines.append("Draw calls : %d   primitives : %d   objets : %d" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	lines.append("Qualité du dessin : %s   Couches cuites : %s" % [["basse (0)", "moyenne (1)", "haute (2)"][clampi(Sketch.detail, 0, 2)], "oui" if Sketch.bake_static else "non"])
	var win := get_tree().root
	lines.append("Fenêtre %dx%d   rendu %dx%d   mode d'échelle %d" % [win.size.x, win.size.y, int(win.get_visible_rect().size.x), int(win.get_visible_rect().size.y), win.content_scale_mode])
	lines.append("F3 : masquer   F11 : plein écran")
	_label.text = "\n".join(lines)
	_warn.text = "RENDU LOGICIEL : le jeu n'utilise pas la carte graphique !" if soft else ""
	_panel.size.y = 20.0 * lines.size() + 8.0
	(_panel.get_child(0) as ColorRect).size = _panel.size
