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
	"tri": {"index": 1, "plane": "devant", "anchor": Vector2(302, 452), "tiers": [1, 15, 35, 55], "rects": [Rect2(285, 449, 38, 52), Rect2(285, 449, 38, 65), Rect2(274, 449, 58, 65), Rect2(274, 449, 58, 79)]},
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

## Le coin de la pièce que découvre le registre replié (coin_attente.py, 11 déc. 2026) : à chaque étage acheté, une
## déco de plus dans le coin d'attente (plan « coin », de x = 880 au bord droit). Par déco : étage, ancre, paliers,
## place de l'image de chaque palier, et comment les stagiaires la posent : « nacelle » (au mur ou au plafond : `at`,
## le milieu du dessus de la planche) ou « pied » (ils entrent par la droite, devant le paillasson : `at`, les pieds de
## celui qui pose), tournés vers `face` (1 : la droite), leur geste (`pose`), combien ils sont (`crew`). Du fond vers
## l'avant : le jeu les pose dans cet ordre, les unes sur les autres.
const CORNER := {
	"coin_tubes": {"index": 3, "plane": "coin", "anchor": Vector2(880, 57), "tiers": [1, 10], "rects": [Rect2(880, 22, 198, 52), Rect2(880, 22, 198, 52)], "show": "nacelle", "at": Vector2(986, 84), "face": 1.0, "pose": "hammer", "crew": 3},
	"coin_accueil": {"index": 0, "plane": "coin", "anchor": Vector2(953, 196), "tiers": [1], "rects": [Rect2(932, 177, 51, 63)], "show": "nacelle", "at": Vector2(953, 262), "face": -1.0, "pose": "screw", "crew": 1},
	"coin_atelier": {"index": 2, "plane": "coin", "anchor": Vector2(906, 152), "tiers": [1], "rects": [Rect2(880, 156, 61, 71)], "show": "nacelle", "at": Vector2(909, 224), "face": 1.0, "pose": "hammer", "crew": 1},
	"coin_archives": {"index": 4, "plane": "coin", "anchor": Vector2(962, 414), "tiers": [1], "rects": [Rect2(931, 307, 54, 112)], "show": "pied", "at": Vector2(1000, 436), "face": -1.0, "pose": "screw", "crew": 2},
	"coin_direction": {"index": 7, "plane": "coin", "anchor": Vector2(1190, 182), "tiers": [1], "rects": [Rect2(1161, 166, 58, 129)], "show": "nacelle", "at": Vector2(1165, 232), "face": 1.0, "pose": "polish", "crew": 1},
	"coin_reves": {"index": 5, "plane": "coin", "anchor": Vector2(1105, 452), "tiers": [1], "rects": [Rect2(1069, 442, 64, 26)], "show": "pied", "at": Vector2(1126, 478), "face": -1.0, "pose": "reach", "crew": 1},
	"coin_amours": {"index": 6, "plane": "coin", "anchor": Vector2(1056, 456), "tiers": [1], "rects": [Rect2(1015, 440, 68, 37)], "show": "pied", "at": Vector2(1042, 478), "face": -1.0, "pose": "reach", "crew": 1},
	"coin_tri": {"index": 1, "plane": "coin", "anchor": Vector2(950, 491), "tiers": [1], "rects": [Rect2(896, 378, 122, 119)], "show": "pied", "at": Vector2(1004, 502), "face": -1.0, "pose": "hammer", "crew": 2},
}
## Lueurs de nuit des décos du coin [centre, rayon, couleur] : le voyant du distributeur, le coussin lune.
const CORNER_GLOWS := {"coin_accueil": [Vector2(959.4, 191.0), 16.0, Color(1.00, 0.85, 0.55)], "coin_reves": [Vector2(1097.2, 453.0), 26.0, Color(1.00, 0.92, 0.66)]}
## À pied, dans le coin : les stagiaires entrent et sortent par la droite (x), devant le paillasson, au-dessus de la
## trappe (y) : on les voit en entier.
const CORNER_DOOR := Vector2(1310, 492)
