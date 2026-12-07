class_name PaperBox
extends StyleBox
## Fond des boutons standard (onglets, lots d'achat, navigation) au style V3 : le même dessin que `Sketch.rrect`
## (aplat grainé, ombre douce à droite et en bas, cerne brun au trait propre), là où un StyleBoxFlat resterait plat.
## Le bouton qui le porte doit répéter ses textures (`texture_repeat`) pour que le grain se prolonge.

var fill: Color = Sketch.CREAM
var line: Color = Sketch.INK
var width: float = 2.0
var radius: float = 9.0
## false : bouton enfoncé (à plat, sans ombre).
var relief: bool = true


func _init(col: Color = Sketch.CREAM, with_relief: bool = true) -> void:
	fill = col
	relief = with_relief
	set_content_margin_all(4.0)


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var w := Access.line_w(width)
	var r := rect.grow(-w * 0.5)
	Sketch.paint(to_canvas_item, Sketch.rrect_pts(r, radius, 4 if radius >= 8.0 else 2), fill, line, w, true, relief)
