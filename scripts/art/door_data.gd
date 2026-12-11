class_name DoorData
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/export_porte.py` (lancé par export_decor.py) : ne pas modifier à la main.
## La porte de la salle d'attente, dans le mur du fond, à droite de l'âme (11 déc. 2026). Fermée, elle est peinte
## dans fond_haut ; ouverte, SoulDoor pose dans son ouverture les images de `res://art/decor/porte/` (au double
## de la taille du jeu ; leur place dans la scène en pixels du jeu, scène de 880 × 720).

const DIR := "res://art/decor/porte/"
const FRAME := Rect2(523.5, 149.4, 120.0, 249.4)      # la porte et son chambranle, à l'écran (sous y = 388, le guichet passe devant)
const OPENING := Rect2(530.6, 156.5, 105.9, 242.4)    # son ouverture
const CLIP := Rect2(532.0, 158.0, 103.0, 230.0)          # ce que la porte ouverte recouvre : l'ouverture sans son cerne, jusqu'au guichet
## La caméra du décor : le point (X, Y, Z) du monde (cm) est à l'écran en (VX + F × (X − CAM_X) / Z, VY − F × (Y − EYE) / Z).
const VX := 640.0
const VY := 140.0
const F := 600.0
const EYE := 220.0
const CAM_X := 0.0
## Le battant : X de ses gonds, plan du mur (Z), largeur et hauteur (cm) ; LEAF_SIDE : -1, il s'ouvre vers la gauche
## (gonds à droite), 1 vers la droite. Il pivote vers la salle d'attente, jusqu'à OPEN_DEG degrés.
const HINGE_X := -3.0
const WALL_Z := 510.0
const LEAF_W := 90.0
const LEAF_H := 206.0
const LEAF_SIDE := -1.0
const OPEN_DEG := 72.0
## Images : rect = place dans la scène ; origin = milieu du bas de l'ourlet dans l'image (ombres de la file).
const PIECES := {
	"battant": {"rect": Rect2(531.0, 157.0, 105.0, 241.0)},
	"couloir": {"rect": Rect2(532.0, 158.0, 103.0, 230.0)},
	"devant": {"rect": Rect2(532.0, 361.0, 103.0, 27.0)},
	"ombre_1": {"rect": Rect2(60.0, 87.0, 100.0, 140.0), "origin": Vector2(50.0, 138.0)},
	"ombre_2": {"rect": Rect2(73.0, 134.0, 74.0, 93.0), "origin": Vector2(37.0, 91.0)},
	"ombre_3": {"rect": Rect2(66.0, 73.0, 88.0, 154.0), "origin": Vector2(44.0, 152.0)},
	"ombre_4": {"rect": Rect2(57.0, 102.0, 106.0, 125.0), "origin": Vector2(53.0, 123.0)},
	"ombre_5": {"rect": Rect2(66.0, 72.0, 88.0, 155.0), "origin": Vector2(44.0, 153.0)},
	"ombre_6": {"rect": Rect2(54.0, 116.0, 112.0, 111.0), "origin": Vector2(56.0, 109.0)},
}
const SHADOWS := 6                     # ombres de la file : ombre_1 … ombre_6
## Les places de la file, de la plus proche à la plus lointaine : [bas de l'ourlet (écran), échelle de l'image, opacité].
const SLOTS := [[Vector2(549.65, 311.43), 0.878, 0.58], [Vector2(596.24, 279.53), 0.714, 0.42], [Vector2(566.59, 251.11), 0.569, 0.3], [Vector2(592.0, 230.23), 0.462, 0.22], [Vector2(575.06, 214.53), 0.382, 0.16]]
## L'âme qui entre : ses pieds sur le seuil (écran), sa taille là (part de sa taille au guichet).
const ENTRY_FEET := Vector2(575.06, 337.01)
const ENTRY_SCALE := 0.857
