class_name SoulCard
extends Control
## La fiche de l'âme au guichet : identité à l'arrivée, cause du décès et objet une fois l'âme inspectée,
## remarque manuscrite du guichetier quand elle est servie.

const CARD_W := 320.0
const MAX_H := 206.0             # posée en (24, 160) : le bas reste à y ≤ 366, au-dessus du chat de bureau
const PAD := 14.0
const MIN_FS := 14               # aucun texte de la fiche sous 14 px
const STAMP_FS := 18
const HAND_LH := 0.95             # interligne de la remarque : 0,95 × hauteur de police Caveat ≈ 1,2 × la taille
const STAMP_CENTER := Vector2(CARD_W - 14.0 - 46.0, 20.0)   # coin haut droit : jamais sur la remarque (en bas)

var data: Dictionary = {}
var number: int = 0
var is_dossier: bool = false
var is_broken: bool = false
var emotion: int = -1           # émotion de l'âme : écrite en toutes lettres (la teinte seule ne suffit pas)
var stage: int = 0              # 0 arrivée, 1 inspectée, 2 servie

var _serve_typer := Typewriter.new()
var _tween: Tween
var _stamp_k: float = 0.0       # 0 = pas de tampon, 1 = posé
var _drawn_stamp: float = 0.0   # valeur de `_stamp_k` au dernier dessin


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
	if Access.reduced_motion:
		modulate.a = 1.0
	else:
		modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_interval(0.5)
		_tween.tween_property(self, "modulate:a", 1.0, 0.4)
	queue_redraw()


func inspected() -> void:
	if stage < 1:
		stage = 1
		queue_redraw()


func served() -> void:
	stage = 2
	_serve_typer.start(String(data.get("serve_line", "")), 0.6, 40.0, false)
	queue_redraw()
	# le tampon s'abat : grand puis il se pose
	if Access.reduced_motion:
		_stamp_k = 1.0
		return
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(self, "_stamp_k", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if modulate.a > 0.01:
		# la mise en page de la fiche (découpe du texte, plusieurs passes) coûte cher : redessin seulement quand la remarque
		# s'écrit ou que le tampon s'abat (le fondu passe par `modulate`, sans redessin)
		var typing := not _serve_typer.done
		_serve_typer.tick(delta)
		if typing or not is_equal_approx(_stamp_k, _drawn_stamp):
			_drawn_stamp = _stamp_k
			queue_redraw()


# Blocs de texte [texte, police, taille, couleur] pour une taille de base donnée.
func _blocks(fs: int) -> Array:
	var w := CARD_W - 2.0 * PAD
	var blocks: Array = []
	blocks.append([header_text(), Ui.title, 14, Access.text_col(Sketch.ACCENT.darkened(0.35)) if is_dossier else Access.soft(SOFT), 5.0])
	blocks.append([String(data.get("name", "?")), Ui.body, fs + 6, Access.text_col(Sketch.INK), 1.0])
	blocks.append(["%d ans · %s" % [int(data.get("age", 0)), String(data.get("job", ""))], Ui.body, fs, Access.soft(SOFT), 6.0])
	if stage >= 1:
		blocks.append(["Décès : " + String(data.get("death", "")), Ui.body, fs, Access.text_col(Sketch.INK), 5.0])
		# une fois l'objet rendu, sa ligne cède la place à la remarque du guichetier
		var obj := String(data.get("item_line", ""))
		if is_broken and not String(data.get("broken_line", "")).is_empty():
			obj += " " + String(data["broken_line"])
		if stage < 2 and not obj.is_empty():
			blocks.append([obj, Ui.body, fs, Access.soft(SOFT), 5.0])
	return blocks


## Texte secondaire de la fiche : graphite adouci mais assez sombre pour rester ≥ 4,5:1 sur le papier ombré.
const SOFT := Color("#3f4145")


## En-tête : numéro + émotion en toutes lettres. Une fois servie, forme courte (le tampon occupe le coin).
func header_text() -> String:
	var emo := ""
	if stage >= 2:
		return ("Dossier n° %03d" % number if is_dossier else "Âme n° %06d" % number) + emo
	return ("Dossier prioritaire n° %03d" % number if is_dossier else "Fiche d'âme n° %06d" % number) + emo


func _layout(fs: int) -> float:
	var w := CARD_W - 2.0 * PAD
	var h := PAD + 2.0
	for b: Array in _blocks(fs):
		var f: Font = b[1]
		var lines := Typewriter.wrap(f, b[0], b[2], w)
		h += lines.size() * (f.get_height(b[2]) * 0.92) + float(b[4])
	if stage >= 2:
		var line := String(data.get("serve_line", ""))
		h += Typewriter.wrap(Ui.hand, line, fs + 4, w).size() * (Ui.hand.get_height(fs + 4) * HAND_LH) + 6.0
	return h + 5.0


func _draw() -> void:
	if data.is_empty():
		return
	var fs := 16
	while fs > MIN_FS and _layout(fs) > MAX_H:
		fs -= 1
	var h := _layout(fs)
	var w := CARD_W - 2.0 * PAD

	draw_set_transform(Vector2(CARD_W * 0.5, 0.0), -0.025, Vector2.ONE)
	var card := Rect2(-CARD_W * 0.5, 0.0, CARD_W, h)
	Sketch.rrect(self, card, 5.0, Access.paper(Sketch.CREAM), Sketch.INK_SOFT, Access.line_w(2.0), 17.0)
	# punaise
	draw_circle(Vector2(0.0, 5.0), 4.5, Sketch.STAMP.lerp(Sketch.CREAM, 0.25))
	draw_circle(Vector2(-1.0, 4.0), 1.5, Sketch.CREAM)

	var y := PAD + 2.0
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
			y += Ui.hand.get_height(fs + 4) * HAND_LH
			draw_string(Ui.hand, Vector2(x, y - 4.0), part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4, Access.text_col(Sketch.ACCENT.darkened(0.4)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _stamp_k > 0.0:
			var zoom := lerpf(1.9, 1.0, clampf(_stamp_k, 0.0, 1.0))
			Sketch.stamp(self, "CLASSÉ", STAMP_CENTER, STAMP_FS, Sketch.STAMP.darkened(0.55), -0.2, zoom)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
