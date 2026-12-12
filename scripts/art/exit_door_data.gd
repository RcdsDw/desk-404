class_name ExitDoorData
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/export_sortie.py` : ne pas modifier à la main, relancer l'export.
## La porte de sortie des âmes (12 déc. 2026), dans le mur du fond du coin que découvre le registre replié. ExitDoor
## pose les images de `res://art/decor/sortie/` (au double de la taille du jeu ; leur place en pixels du jeu,
## écran de 1280 × 720) : le halo, la lumière, le battant (qu'il fait pivoter), le chambranle par-dessus.

const DIR := "res://art/decor/sortie/"
const FRAME := Rect2(1000.0, 149.41, 120.0, 249.41)    # la porte et son chambranle, à l'écran
const OPENING := Rect2(1007.06, 156.47, 105.88, 242.35)  # son ouverture
const CLIP := Rect2(1008.0, 157.0, 104.0, 241.0)          # le battant est rogné à l'ouverture (calée sur les pixels)
## Ce que garde l'âme qui a passé le seuil : l'ouverture sans son cerne (le chambranle passe devant le reste).
const KEEP := Rect2(1008.06, 157.47, 103.88, 240.35)
## La caméra du décor : le point (X, Y, Z) du monde (cm) est à l'écran en (VX + F × (X − CAM_X) / Z, VY − F × (Y − EYE) / Z).
const VX := 640.0
const VY := 140.0
const F := 600.0
const EYE := 220.0
const CAM_X := 0.0
## Le battant : X de ses gonds (à gauche), plan du mur (Z), largeur et hauteur (cm) ; LEAF_SIDE 1 : fermé, il va
## vers la droite. Il pivote vers l'au-delà jusqu'à OPEN_DEG degrés : passé 58°, le tableau gauche le cache.
const HINGE_X := 312.0
const WALL_Z := 510.0
const LEAF_W := 90.0
const LEAF_H := 206.0
const LEAF_SIDE := 1.0
const OPEN_DEG := 72.0
## Images : place dans l'écran.
const PIECES := {
	"battant": {"rect": Rect2(1008.0, 157.0, 104.0, 241.0)},
	"cadre": {"rect": Rect2(998.0, 148.0, 134.0, 262.0)},
	"halo": {"rect": Rect2(971.0, 142.0, 203.0, 294.0)},
	"lumiere": {"rect": Rect2(1007.0, 156.0, 106.0, 243.0)},
}
## L'âme qui passe le seuil : le bas de son ourlet (écran, au milieu de l'ouverture, 22 cm au-dessus du sol), et
## sa taille là, vue de la caméra (part de sa taille au guichet).
const HEM := Vector2(1061.65, 373.86)
const HEM_SCALE := 0.847
