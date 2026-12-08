class_name InternRoster
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/export_squelettes.py` : ne pas modifier à la main, relancer l'export.
## Les stagiaires squelettes de l'Atelier (style V3) : des pantins en pièces rigides, images de `res://art/atelier/`
## au double de la taille logique. Toutes les mesures sont en px logiques (écran de 1280 × 720).
## PARTS : par image, sa taille, la position de son pivot dans l'image (pieds, cou, épaule ou coude selon la pièce)
## et `hull`, un polygone convexe qui contient tout ce qui s'y voit (depuis le pivot ; sert aux tests de mise en page).
## INTERNS : par personnage (images `<id>_tete`, `<id>_repos`, `<id>_travail`), son échelle, l'inclinaison de sa tête
## au repos (degrés), sa hauteur des pieds au sommet du crâne (à l'échelle 1), et `bored` pour celui qui s'ennuie.
## ROW : qui occupe chaque place de la rangée (la déléguée n'y est qu'une fois).
## Angles du bras en degrés : 0 = pendant vers le bas, positif = sens horaire à l'écran.

const DIR := "res://art/atelier/"
const TEX_SCALE := 2.0
const NECK := Vector2(0, -42)   # pivot de la tête, depuis le milieu des pieds
const SHOULDER := Vector2(10, -38.5)   # pivot du bras qui travaille, depuis le milieu des pieds
const ELBOW := Vector2(0, 7.5)   # le coude, depuis l'épaule, bras à 0°
const BRUSH_TIP := Vector2(12.8, 9.26)   # le bout du pinceau, depuis le coude, avant-bras à 0°
const DIP := Vector2(10, 140)   # (bras, avant-bras) : le pinceau touche la colle du pot
const STROKE := Vector2(-22, -63)   # (bras, avant-bras) : le pinceau dressé sur le côté
const BEAT := 18.0   # battement de l'avant-bras autour de STROKE

const PARTS := {
	"ombre": {"size": Vector2(31, 12), "origin": Vector2(14, 6),
		"hull": [Vector2(12, 1), Vector2(12, 1), Vector2(11, 2), Vector2(8.6, 3), Vector2(-5.6, 3), Vector2(-8, 2), Vector2(-9, 1), Vector2(-9, 1), Vector2(-9, -0.5), Vector2(-9, -0.5), Vector2(-8, -1.5), Vector2(-5.6, -2.5), Vector2(8.6, -2.5), Vector2(11, -1.5), Vector2(12, -0.5), Vector2(12, -0.5)]},
	"bras_haut": {"size": Vector2(12, 18), "origin": Vector2(6, 6),
		"hull": [Vector2(4.5, 5.9), Vector2(3, 9.5), Vector2(2, 10.5), Vector2(0.8, 11), Vector2(-0.8, 11), Vector2(-2, 10.5), Vector2(-3, 9.5), Vector2(-4.5, 5.9), Vector2(-4.5, -0.8), Vector2(-3.6, -2.9), Vector2(-2.9, -3.6), Vector2(-0.8, -4.5), Vector2(0.8, -4.5), Vector2(2.9, -3.6), Vector2(3.6, -2.9), Vector2(4.5, -0.8)]},
	"avant_bras": {"size": Vector2(21, 18), "origin": Vector2(6, 5),
		"hull": [Vector2(13.5, 10), Vector2(13.5, 10), Vector2(12, 11.5), Vector2(12, 11.5), Vector2(-0.8, 11.5), Vector2(-2.9, 10.6), Vector2(-4.6, 8.9), Vector2(-5, 8), Vector2(-5, 1.4), Vector2(-3.6, -1.9), Vector2(-1.9, -3.6), Vector2(-1, -4), Vector2(1, -4), Vector2(2.7, -3.3), Vector2(13.1, 7.1), Vector2(13.5, 8)]},
	"mini_crane": {"size": Vector2(20, 21), "origin": Vector2(10, 11.5),
		"hull": [Vector2(9, 0.3), Vector2(7.1, 4.9), Vector2(3.9, 8.1), Vector2(3, 8.5), Vector2(-3, 8.5), Vector2(-4.7, 7.8), Vector2(-6.7, 5.8), Vector2(-9, 0.3), Vector2(-9, -4.8), Vector2(-8.1, -6.9), Vector2(-5.9, -9.1), Vector2(-3.8, -10), Vector2(3.8, -10), Vector2(5.9, -9.1), Vector2(8.1, -6.9), Vector2(9, -4.8)]},
	"zele_tete": {"size": Vector2(42, 37), "origin": Vector2(21, 32),
		"hull": [Vector2(20, -10.4), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -18.6), Vector2(-17.9, -23.6), Vector2(-12.9, -28.6), Vector2(-8.3, -30.5), Vector2(8.3, -30.5), Vector2(12.9, -28.6), Vector2(17.9, -23.6), Vector2(20, -18.6)]},
	"zele_repos": {"size": Vector2(36, 48), "origin": Vector2(18, 45),
		"hull": [Vector2(16.5, -10.2), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-16.5, -10.2), Vector2(-16.5, -34.5), Vector2(-13.6, -41.4), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(8.4, -44), Vector2(12.9, -42.1), Vector2(13.6, -41.4), Vector2(16.5, -34.5)]},
	"zele_travail": {"size": Vector2(33, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13, -1.7), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-17.5, -12.6), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(7, -44), Vector2(7.9, -43.6), Vector2(10.3, -41.2), Vector2(13, -34.7)]},
	"deleguee_tete": {"size": Vector2(42, 37), "origin": Vector2(21, 32),
		"hull": [Vector2(20, -10.4), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -18.6), Vector2(-17.9, -23.6), Vector2(-12.9, -28.6), Vector2(-8.3, -30.5), Vector2(8.3, -30.5), Vector2(12.9, -28.6), Vector2(17.9, -23.6), Vector2(20, -18.6)]},
	"deleguee_repos": {"size": Vector2(47, 55), "origin": Vector2(21, 52),
		"hull": [Vector2(25, -30.7), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-19.5, -17.4), Vector2(-19.5, -34.5), Vector2(-18.1, -37.9), Vector2(-14.6, -41.4), Vector2(8.5, -51), Vector2(20.4, -51), Vector2(24, -49.5), Vector2(25, -48.5), Vector2(25, -48.5)]},
	"deleguee_travail": {"size": Vector2(33, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13, -1.7), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-17.5, -12.6), Vector2(-17.5, -35.8), Vector2(-16.3, -38.7), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(5.8, -44), Vector2(8.7, -42.8), Vector2(10.3, -41.2), Vector2(13, -34.7)]},
	"reveur_tete": {"size": Vector2(45, 37), "origin": Vector2(21, 32),
		"hull": [Vector2(23, -17.7), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -18.6), Vector2(-17.9, -23.6), Vector2(-12.9, -28.6), Vector2(-8.3, -30.5), Vector2(18.8, -30.5), Vector2(22.6, -28.9), Vector2(23, -28.5), Vector2(23, -28.5)]},
	"reveur_repos": {"size": Vector2(36, 48), "origin": Vector2(18, 45),
		"hull": [Vector2(17, -10.2), Vector2(13, -0.5), Vector2(11.7, 0.8), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-11.7, 0.8), Vector2(-13, -0.5), Vector2(-17, -10.2), Vector2(-17, -33.3), Vector2(-13.6, -41.4), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(8.4, -44), Vector2(12.9, -42.1), Vector2(13.6, -41.4), Vector2(17, -33.3)]},
	"reveur_travail": {"size": Vector2(33, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13, -0.5), Vector2(13, -0.5), Vector2(11.7, 0.8), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-11.7, 0.8), Vector2(-13, -0.5), Vector2(-17.5, -11.4), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(5.8, -44), Vector2(8.7, -42.8), Vector2(10.3, -41.2), Vector2(13, -34.7)]},
	"nouveau_tete": {"size": Vector2(42, 37), "origin": Vector2(21, 32),
		"hull": [Vector2(20, -10.4), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -18.6), Vector2(-17.9, -23.6), Vector2(-12.9, -28.6), Vector2(-8.3, -30.5), Vector2(8.3, -30.5), Vector2(12.9, -28.6), Vector2(17.9, -23.6), Vector2(20, -18.6)]},
	"nouveau_repos": {"size": Vector2(32, 48), "origin": Vector2(16, 45),
		"hull": [Vector2(15, -8.2), Vector2(11.6, -0.1), Vector2(10.7, 0.8), Vector2(9, 1.5), Vector2(-9, 1.5), Vector2(-10.7, 0.8), Vector2(-11.6, -0.1), Vector2(-15, -8.2), Vector2(-15, -38.1), Vector2(-13.6, -41.4), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(8.4, -44), Vector2(12.9, -42.1), Vector2(13.6, -41.4), Vector2(15, -38.1)]},
	"nouveau_travail": {"size": Vector2(32, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(12, -1), Vector2(11.6, -0.1), Vector2(10.7, 0.8), Vector2(9, 1.5), Vector2(-9, 1.5), Vector2(-10.7, 0.8), Vector2(-11.6, -0.1), Vector2(-17.5, -14.3), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(5.8, -44), Vector2(8.7, -42.8), Vector2(10.3, -41.2), Vector2(12, -37.1)]},
	"binocle_tete": {"size": Vector2(42, 37), "origin": Vector2(21, 32),
		"hull": [Vector2(20, -10.4), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -18.6), Vector2(-17.9, -23.6), Vector2(-12.9, -28.6), Vector2(-8.3, -30.5), Vector2(8.3, -30.5), Vector2(12.9, -28.6), Vector2(17.9, -23.6), Vector2(20, -18.6)]},
	"binocle_repos": {"size": Vector2(34, 48), "origin": Vector2(17, 45),
		"hull": [Vector2(16, -8.9), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-16, -8.9), Vector2(-16, -35.7), Vector2(-13.6, -41.4), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(8.4, -44), Vector2(12.9, -42.1), Vector2(13.6, -41.4), Vector2(16, -35.7)]},
	"binocle_travail": {"size": Vector2(33, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13, -1.7), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-17.5, -12.6), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(5.8, -44), Vector2(8.7, -42.8), Vector2(10.3, -41.2), Vector2(13, -34.7)]},
}

const INTERNS := [
	{"id": "zele", "label": "Le zélé", "scale": 1.0, "tilt": 0.0, "height": 72.5, "bored": false},
	{"id": "deleguee", "label": "La déléguée", "scale": 0.97, "tilt": 0.0, "height": 72.5, "bored": false},
	{"id": "reveur", "label": "Le rêveur", "scale": 0.95, "tilt": 9.0, "height": 73.0, "bored": true},
	{"id": "nouveau", "label": "Le petit nouveau", "scale": 0.88, "tilt": -5.0, "height": 72.5, "bored": false},
	{"id": "binocle", "label": "Le binoclard", "scale": 0.93, "tilt": 0.0, "height": 72.5, "bored": false},
]

const ROW := [0, 1, 2, 3, 4, 0, 3, 2]
