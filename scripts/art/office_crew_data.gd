class_name OfficeCrewData
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/export_bureau.py` : ne pas modifier à la main, relancer l'export.
## Les stagiaires squelettes dans le bureau du guichet : pièces du pantin qui marche et accessoires, images de
## `res://art/bureau/` au double de la taille logique, à l'échelle des stagiaires de l'Atelier (le jeu les réduit).
## PARTS : par image, sa taille et la position de son pivot dans l'image, en px logiques.

const DIR := "res://art/bureau/"
const HIP := Vector2(3.7, -19.25)   # la hanche droite de l'image, depuis le milieu des pieds (la gauche : x opposé)
const HAND := Vector2(0, 7)   # la main, depuis le coude, avant-bras à 0°
const SPOUT := Vector2(-17.5, 0.5)   # arrosoir : le bout du bec, depuis le poing
const STEPS := [15.0, 30.0, 45.0, 60.0, 75.0]   # escabeau : hauteur des marches puis de la tablette, depuis le sol
const ROPE_LEN := 64.0   # longueur d'un tronçon de corde

const PARTS := {
	"jambe_g": {"size": Vector2(15, 27), "origin": Vector2(10, 5)},
	"jambe_d": {"size": Vector2(15, 27), "origin": Vector2(5, 5)},
	"bras_brassard": {"size": Vector2(12, 18), "origin": Vector2(6, 6)},
	"torse_zele": {"size": Vector2(24, 30), "origin": Vector2(12, 45)},
	"torse_deleguee": {"size": Vector2(26, 30), "origin": Vector2(13, 45)},
	"torse_reveur": {"size": Vector2(32, 30), "origin": Vector2(14, 45)},
	"torse_nouveau": {"size": Vector2(32, 31), "origin": Vector2(12, 46)},
	"torse_binocle": {"size": Vector2(26, 30), "origin": Vector2(13, 45)},
	"marteau": {"size": Vector2(16, 29), "origin": Vector2(8, 23)},
	"plumeau": {"size": Vector2(18, 33), "origin": Vector2(9, 28)},
	"arrosoir": {"size": Vector2(31, 23), "origin": Vector2(21, 3)},
	"balai": {"size": Vector2(18, 58), "origin": Vector2(9, 20)},
	"chiffon": {"size": Vector2(14, 12), "origin": Vector2(7, 6)},
	"carton": {"size": Vector2(28, 21), "origin": Vector2(14, 19)},
	"escabeau": {"size": Vector2(38, 79), "origin": Vector2(19, 77)},
	"nacelle_1": {"size": Vector2(60, 24), "origin": Vector2(30, 17)},
	"nacelle_2": {"size": Vector2(100, 24), "origin": Vector2(50, 17)},
	"nacelle_3": {"size": Vector2(140, 24), "origin": Vector2(70, 17)},
	"corde": {"size": Vector2(8, 66), "origin": Vector2(4, 1)},
	"pouf": {"size": Vector2(20, 16), "origin": Vector2(10, 8)},
	"eclat": {"size": Vector2(10, 12), "origin": Vector2(5, 6)},
	"goutte": {"size": Vector2(8, 8), "origin": Vector2(4, 4)},
	"avant_bras_nu": {"size": Vector2(12, 18), "origin": Vector2(6, 5)},
	"torse_frileuse": {"size": Vector2(34, 34), "origin": Vector2(17, 49)},
	"torse_doyen": {"size": Vector2(24, 30), "origin": Vector2(12, 45)},
	"torse_jardiniere": {"size": Vector2(28, 38), "origin": Vector2(14, 50)},
	"torse_melomane": {"size": Vector2(27, 30), "origin": Vector2(12, 45)},
	"torse_bricoleuse": {"size": Vector2(29, 30), "origin": Vector2(14, 45)},
}
