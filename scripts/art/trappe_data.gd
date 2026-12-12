class_name TrappeData
extends RefCounted
## La trappe des réserves au bord droit du coin (agent trappe, 12 déc. 2026 ; l'utilisateur : « il faudrait qu'elle soit
## totalement sur la droite et que du coup quand le menu est replié, les objets arrivent sur tout le tapis »).
## Valeurs données par `dev/styles/v3_src/trappe.py` (qui dessine `art/decor/coin_tunnel.png`), recopiées à la main :
## relancer le script après tout changement du dessin et recopier ce qu'il affiche.
##   RECT         la place de l'image `coin_tunnel` à l'écran : RoomCorner la pose là (et non à la place que DecorData,
##                généré par export_decor.py, garde pour l'ancienne trappe à x 880) ;
##   MOUTH_X      où les objets (leur sol à y 655) traversent le rideau de son flanc ouvert : registre replié, la découpe
##                des objets du tapis va jusque-là (TapisReplie), au lieu de x 880 ;
##   SEAM_XL      l'abscisse, sur DecorData.BELT_LINE, du pied du rideau : les joints du coin à sa gauche se voient en
##                entier, ceux de droite passent sous le capot ;
##   FLANK_X      l'arête avant du flanc ouvert (le coin haut gauche de la face avant) ;
##   PLATE_RIGHT  le bord droit de la plaque « RÉSERVE », ombre comprise : à gauche de la languette (x 1232).

const RECT := Rect2(1035.0, 505.0, 245.0, 187.0)
const MOUTH_X := 1120.3
const SEAM_XL := 1115.6
const FLANK_X := 1161.5
const PLATE_RIGHT := 1227.7


## Pose l'image de la trappe à sa place (RoomCorner, à sa création).
static func place(r: Control) -> void:
	r.position = RECT.position
	r.size = RECT.size
