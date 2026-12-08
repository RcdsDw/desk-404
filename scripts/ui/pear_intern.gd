class_name PearIntern
extends Control
## La main du stagiaire qui tient la poire, une fois l'Entraînement automatique acheté (choisie par l'utilisateur le
## 8 déc. 2026). Une main d'os sort de derrière le guichet (bord droit de la façade) et tient la poire par son flanc
## gauche : quand elle tient, son doigt appuie sur le bouton ; au repos il est replié. Le voyant de marche reste libre.
## Elle tient dès que le joueur lâche la poire et se repose quand il la prend. Jamais cliquable : la zone de la poire
## reste celle du joueur. Images peintes : `art/poire/` (au double de la taille du jeu).
## Dessinée à 20 images/s au plus (elle respire à peine), et tout de suite quand elle appuie ou relâche.

const DIR := "res://art/poire/"
const PIECES := {
	"main_appuie": Rect2(825.0, 487.0, 30.0, 48.0),
	"main_repos": Rect2(825.0, 499.0, 25.0, 36.0),
}

var pressing: bool = false     # tenu à jour par le guichet (l'entraînement automatique tourne, le joueur ne tient pas)
var forced: int = -1           # captures : -1 suit le guichet, 0 relâche, 1 appuie
var freeze: bool = false       # captures : la pose ne bouge plus
var clock: float = 0.0
var _acc: float = 0.0
var _drawn_pressing: bool = false
var _tex := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(880.0, 720.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for name: String in PIECES:
		var path: String = DIR + name + ".png"
		_tex[name] = load(path) if ResourceLoader.exists(path) else null


func _process(delta: float) -> void:
	if not freeze and not Access.reduced_motion:
		clock += delta
	_acc += delta
	if _acc >= 0.05 or pressing != _drawn_pressing:
		_acc = 0.0
		_drawn_pressing = pressing
		queue_redraw()


func _draw() -> void:
	if pressing:
		_put("main_appuie", 0.0)
	else:
		# au repos, la main respire à peine
		_put("main_repos", 0.0 if Access.reduced_motion else sin(clock * 1.6) * 0.5)


func _put(name: String, dy: float) -> void:
	var t: Texture2D = _tex.get(name)
	if t == null:
		return
	var r: Rect2 = PIECES[name]
	draw_texture_rect(t, Rect2(r.position + Vector2(0.0, dy), r.size), false)
