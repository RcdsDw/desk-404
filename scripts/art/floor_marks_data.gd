class_name FloorMarksData
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/marques_etages.py` : ne pas modifier à la main, relancer l'export.
## Les marques des étages dans la pièce du guichet (prototype du 10 déc. 2026) : une image par étage et par palier,
## au double de la taille du jeu ; leur place dans la scène (pixels du jeu).

const DIR := "res://art/decor/etages/"
## Dessins par marque.
const TIER_COUNT := 4
## Par marque : étage (indice de Game.levels), plan (« fond » : au mur, derrière l'âme ; « devant » : sur le guichet),
## ancre (le point d'où elle grandit à son arrivée), paliers (niveaux de l'étage où elle apparaît, puis grandit :
## réglés par étage, sur des parties mesurées), place de l'image de chaque palier.
const MARKS := {
	"tri": {"index": 1, "plane": "devant", "anchor": Vector2(124, 457), "tiers": [1, 15, 35, 55], "rects": [Rect2(102, 453, 49, 67), Rect2(102, 453, 49, 83), Rect2(88, 453, 75, 83), Rect2(88, 453, 75, 101)]},
	"atelier": {"index": 2, "plane": "devant", "anchor": Vector2(358, 423), "tiers": [1, 15, 30, 50], "rects": [Rect2(344, 383, 34, 45), Rect2(344, 383, 72, 48), Rect2(344, 383, 79, 48), Rect2(344, 371, 79, 60)]},
	"tubes": {"index": 3, "plane": "fond", "anchor": Vector2(880, 57), "tiers": [1, 10, 25, 40], "rects": [Rect2(799, 47, 81, 58), Rect2(642, 20, 238, 85), Rect2(642, 20, 238, 85), Rect2(642, 20, 238, 85)]},
	"archives": {"index": 4, "plane": "fond", "anchor": Vector2(732, 108), "tiers": [1, 10, 20, 35], "rects": [Rect2(667, 66, 130, 55), Rect2(667, 66, 130, 55), Rect2(662, 59, 135, 62), Rect2(662, 59, 135, 110)]},
	"reves": {"index": 5, "plane": "fond", "anchor": Vector2(344, 0), "tiers": [1, 8, 16, 28], "rects": [Rect2(309, -5, 66, 81), Rect2(309, -5, 66, 84), Rect2(308, -5, 72, 95), Rect2(308, -5, 72, 105)]},
	"amours": {"index": 6, "plane": "devant", "anchor": Vector2(232, 480), "tiers": [1, 5, 10, 15], "rects": [Rect2(208, 476, 52, 41), Rect2(199, 476, 69, 48), Rect2(188, 476, 80, 62), Rect2(183, 457, 85, 81)]},
	"direction": {"index": 7, "plane": "fond", "anchor": Vector2(579, 34), "tiers": [1, 3, 6, 10], "rects": [Rect2(557, 32, 53, 69), Rect2(554, 29, 59, 75), Rect2(554, 28, 59, 76), Rect2(526, 28, 106, 76)]},
}
## Le guichet, où se posent les marques « devant » : le bord avant du dessus du plateau (ce qui est posé dessus
## reste au-dessus) et la façade, sous le plateau jusqu'au tapis (ce qui y est accroché reste dedans).
const DESK_EDGE := 431.5
const FACADE := Rect2(57, 448, 766, 107)
## La capsule qui passe dans le second tube : taille de son image, hauteur du tube, trajet (x de départ, x d'arrivée).
const CAPSULE_SIZE := Vector2(22, 10)
const CAPSULE_Y := 37
const CAPSULE_RUN := Vector2(900.0, 668)
## Ce qui passe devant la capsule du second tube (bagues, reflet, boîtier) : place de l'image aux paliers 2 à 4.
const TUBES_FRONT := [Rect2(664, 27, 216, 20), Rect2(664, 22, 216, 30), Rect2(664, 22, 216, 30)]
## Le mobile des Rêves se balance autour de ce point (son attache au plafond).
const MOBILE_PIVOT := Vector2(344, 0)
## La bouche du premier tube : les capsules de remerciement en tombent.
const MOUTH := Vector2(811, 92)
## Lueurs de nuit [centre, rayon, couleur] : la colle astrale, la lune du mobile.
const GLOWS := {"atelier": [Vector2(358.0, 413.0), 34.0, Color(0.76, 0.68, 0.95)], "reves": [Vector2(322.0, 62.0), 40.0, Color(1.0, 0.92, 0.66)]}
