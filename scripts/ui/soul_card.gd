class_name SoulCard
extends Control
## La fiche de l'âme au guichet : identité à l'arrivée, cause du décès et objet une fois l'âme inspectée,
## remarque manuscrite du guichetier quand elle est servie.

const CARD_W := 256.0
const MAX_H := 244.0
const PAD := 14.0

var data: Dictionary = {}
var number: int = 0
var is_dossier: bool = false
var is_broken: bool = false
var stage: int = 0              # 0 arrivée, 1 inspectée, 2 servie

var _serve_typer := Typewriter.new()
var _tween: Tween
var _stamp_k: float = 0.0       # 0 = pas de tampon, 1 = posé


func _init() -> void:
	_serve_typer.silent = true
	size = Vector2(CARD_W, MAX_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_for(d: Dictionary, n: int, dossier: bool, broken: bool, inspected: bool = false) -> void:
	data = d
	number = n
	is_dossier = dossier
	is_broken = broken
	stage = 1 if inspected else 0
	_serve_typer.start("", 0.0)
	_stamp_k = 0.0
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_interval(0.5)
	_tween.tween_property(self, "modulate:a", 1.0, 0.4)
	queue_redraw()


func inspected() -> void:
	if stage < 1:
		stage = 1


func served() -> void:
	stage = 2
	_serve_typer.start(String(data.get("serve_line", "")), 0.6, 40.0, false)
	# le tampon s'abat : grand puis il se pose
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(self, "_stamp_k", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if modulate.a > 0.01:
		_serve_typer.tick(delta)
		queue_redraw()


# Blocs de texte [texte, police, taille, couleur] pour une taille de base donnée.
func _blocks(fs: int) -> Array:
	var w := CARD_W - 2.0 * PAD
	var blocks: Array = []
	var header := "Dossier prioritaire n° %03d" % number if is_dossier else "Fiche d'âme n° %06d" % number
	blocks.append([header, Ui.title, 12, Sketch.ACCENT if is_dossier else Sketch.INK_SOFT, 6.0])
	blocks.append([String(data.get("name", "?")), Ui.body, fs + 6, Sketch.INK, 2.0])
	blocks.append(["%d ans · %s" % [int(data.get("age", 0)), String(data.get("job", ""))], Ui.body, fs, Sketch.INK_SOFT, 8.0])
	if stage >= 1:
		blocks.append(["Décès : " + String(data.get("death", "")), Ui.body, fs, Sketch.INK, 6.0])
		# une fois l'objet rendu, sa ligne cède la place à la remarque du guichetier
		var obj := String(data.get("item_line", ""))
		if is_broken and not String(data.get("broken_line", "")).is_empty():
			obj += " " + String(data["broken_line"])
		if stage < 2 and not obj.is_empty():
			blocks.append([obj, Ui.body, fs, Sketch.INK_SOFT, 6.0])
	return blocks


func _layout(fs: int) -> float:
	var w := CARD_W - 2.0 * PAD
	var h := PAD
	for b: Array in _blocks(fs):
		var f: Font = b[1]
		var lines := Typewriter.wrap(f, b[0], b[2], w)
		h += lines.size() * (f.get_height(b[2]) * 0.92) + float(b[4])
	if stage >= 2:
		var line := String(data.get("serve_line", ""))
		h += Typewriter.wrap(Ui.hand, line, fs + 4, w).size() * (Ui.hand.get_height(fs + 4) * 0.9) + 8.0
	return h + PAD * 0.5


func _draw() -> void:
	if data.is_empty():
		return
	var fs := 16
	while fs > 12 and _layout(fs) > MAX_H:
		fs -= 1
	var h := _layout(fs)
	var w := CARD_W - 2.0 * PAD

	draw_set_transform(Vector2(CARD_W * 0.5, 0.0), -0.025, Vector2.ONE)
	var card := Rect2(-CARD_W * 0.5, 0.0, CARD_W, h)
	Sketch.rrect(self, card, 5.0, Sketch.CREAM, Sketch.INK_SOFT, 2.0, 17.0)
	# punaise
	draw_circle(Vector2(0.0, 5.0), 4.5, Sketch.STAMP.lerp(Sketch.CREAM, 0.25))
	draw_circle(Vector2(-1.0, 4.0), 1.5, Sketch.CREAM)

	var y := PAD + 4.0
	var x := -CARD_W * 0.5 + PAD
	for b: Array in _blocks(fs):
		var f: Font = b[1]
		var fsz: int = b[2]
		for ln: String in Typewriter.wrap(f, b[0], fsz, w):
			y += f.get_height(fsz) * 0.92
			draw_string(f, Vector2(x, y - 4.0), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, b[3])
		y += float(b[4])

	if stage >= 2:
		var line := String(data.get("serve_line", ""))
		var lines := Typewriter.wrap(Ui.hand, line, fs + 4, w)
		var left := _serve_typer.shown
		for ln: String in lines:
			if left <= 0:
				break
			var part := ln.substr(0, left)
			left -= ln.length() + 1
			y += Ui.hand.get_height(fs + 4) * 0.9
			draw_string(Ui.hand, Vector2(x, y - 4.0), part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4, Sketch.ACCENT)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _stamp_k > 0.0:
			var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
			Sketch.stamp(self, "CLASSÉ", Vector2(CARD_W * 0.5 + 18.0, h - 34.0), 27, Sketch.STAMP.darkened(0.12), -0.2, zoom)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
