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
		"hull": [Vector2(20, -10.4), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -23.5), Vector2(-20, -23.5), Vector2(-16.3, -27.2), Vector2(-8.3, -30.5), Vector2(8.3, -30.5), Vector2(16.3, -27.2), Vector2(20, -23.5), Vector2(20, -23.5)]},
	"zele_repos": {"size": Vector2(46, 63), "origin": Vector2(17, 60),
		"hull": [Vector2(28, -40.3), Vector2(11.5, -0.5), Vector2(9.9, 1.1), Vector2(9, 1.5), Vector2(-9, 1.5), Vector2(-9.9, 1.1), Vector2(-11.5, -0.5), Vector2(-15.5, -10.2), Vector2(-15.5, -36.4), Vector2(-13.6, -40.9), Vector2(-7.2, -47.3), Vector2(21, -59), Vector2(26, -59), Vector2(26, -59), Vector2(27.3, -57.7), Vector2(28, -56)]},
	"zele_travail": {"size": Vector2(32, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(12, -1.7), Vector2(11.5, -0.5), Vector2(9.9, 1.1), Vector2(9, 1.5), Vector2(-9, 1.5), Vector2(-9.9, 1.1), Vector2(-11.5, -0.5), Vector2(-17.5, -15), Vector2(-17.5, -32.8), Vector2(-14.5, -40), Vector2(-12.4, -42.1), Vector2(-7.9, -44), Vector2(7, -44), Vector2(7, -44), Vector2(10.1, -40.9), Vector2(12, -36.4)]},
	"deleguee_tete": {"size": Vector2(43, 39), "origin": Vector2(20, 34),
		"hull": [Vector2(22, -17.2), Vector2(17.6, -6.6), Vector2(9.2, 1.8), Vector2(5.1, 3.5), Vector2(-5.1, 3.5), Vector2(-9.2, 1.8), Vector2(-17.6, -6.6), Vector2(-19, -9.9), Vector2(-19, -17.6), Vector2(-15.5, -26), Vector2(-13.7, -27.8), Vector2(-1.1, -33), Vector2(4.4, -33), Vector2(19.9, -26.6), Vector2(22, -24.5), Vector2(22, -24.5)]},
	"deleguee_repos": {"size": Vector2(49, 55), "origin": Vector2(22, 52),
		"hull": [Vector2(25.5, -28.3), Vector2(14, -0.5), Vector2(12.4, 1.1), Vector2(11.5, 1.5), Vector2(-11.5, 1.5), Vector2(-12.4, 1.1), Vector2(-14, -0.5), Vector2(-20.5, -16.2), Vector2(-20.5, -35), Vector2(-19.8, -36.7), Vector2(-14.6, -41.9), Vector2(7.3, -51), Vector2(20.9, -51), Vector2(24.5, -49.5), Vector2(25.5, -48.5), Vector2(25.5, -48.5)]},
	"deleguee_travail": {"size": Vector2(35, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(14.5, -1.7), Vector2(14, -0.5), Vector2(12.4, 1.1), Vector2(11.5, 1.5), Vector2(-11.5, 1.5), Vector2(-12.4, 1.1), Vector2(-14, -0.5), Vector2(-18, -10.2), Vector2(-18, -34.6), Vector2(-15.9, -39.6), Vector2(-12.9, -42.6), Vector2(-9.6, -44), Vector2(6.6, -44), Vector2(9, -43), Vector2(11.6, -40.4), Vector2(14.5, -33.5)]},
	"reveur_tete": {"size": Vector2(45, 37), "origin": Vector2(21, 32),
		"hull": [Vector2(23, -17.7), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -18.6), Vector2(-17.9, -23.6), Vector2(-12.9, -28.6), Vector2(-8.3, -30.5), Vector2(18.8, -30.5), Vector2(22.6, -28.9), Vector2(23, -28.5), Vector2(23, -28.5)]},
	"reveur_repos": {"size": Vector2(38, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(18, -11.9), Vector2(13.5, -1), Vector2(11.4, 1.1), Vector2(10.5, 1.5), Vector2(-10.5, 1.5), Vector2(-11.4, 1.1), Vector2(-13.5, -1), Vector2(-17.5, -10.7), Vector2(-17.5, -32.1), Vector2(-13.6, -41.4), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(8.4, -44), Vector2(12.9, -42.1), Vector2(14.9, -40.1), Vector2(18, -32.7)]},
	"reveur_travail": {"size": Vector2(37, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(17, -9.4), Vector2(13.5, -1), Vector2(11.4, 1.1), Vector2(10.5, 1.5), Vector2(-10.5, 1.5), Vector2(-11.4, 1.1), Vector2(-13.5, -1), Vector2(-17.5, -10.7), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-12.9, -42.1), Vector2(-8.4, -44), Vector2(7.9, -44), Vector2(13.2, -41.8), Vector2(14.9, -40.1), Vector2(17, -35.1)]},
	"nouveau_tete": {"size": Vector2(48, 41), "origin": Vector2(24, 36),
		"hull": [Vector2(22.5, -11.9), Vector2(20.8, -7.8), Vector2(10.9, 2.1), Vector2(6.3, 4), Vector2(-6.3, 4), Vector2(-10.9, 2.1), Vector2(-20.8, -7.8), Vector2(-22.5, -11.9), Vector2(-22.5, -21.1), Vector2(-20.1, -26.9), Vector2(-14.9, -32.1), Vector2(-9.1, -34.5), Vector2(9.1, -34.5), Vector2(14.9, -32.1), Vector2(20.1, -26.9), Vector2(22.5, -21.1)]},
	"nouveau_repos": {"size": Vector2(36, 49), "origin": Vector2(16, 46),
		"hull": [Vector2(18.5, -18.4), Vector2(11.5, -1.5), Vector2(9, 1), Vector2(6.6, 2), Vector2(-6.6, 2), Vector2(-9, 1), Vector2(-11.5, -1.5), Vector2(-15, -9.9), Vector2(-15, -38.1), Vector2(-13.6, -41.4), Vector2(-10, -45), Vector2(-10, -45), Vector2(6, -45), Vector2(12.9, -42.1), Vector2(15, -40), Vector2(18.5, -31.5)]},
	"nouveau_travail": {"size": Vector2(39, 49), "origin": Vector2(19, 46),
		"hull": [Vector2(18.5, -18.4), Vector2(11.5, -1.5), Vector2(9, 1), Vector2(6.6, 2), Vector2(-6.6, 2), Vector2(-9, 1), Vector2(-11.5, -1.5), Vector2(-17.5, -16), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-10, -45), Vector2(-10, -45), Vector2(3.4, -45), Vector2(8.7, -42.8), Vector2(17.4, -34.1), Vector2(18.5, -31.5)]},
	"binocle_tete": {"size": Vector2(40, 41), "origin": Vector2(20, 36),
		"hull": [Vector2(18.5, -10.9), Vector2(16.4, -5.9), Vector2(7.7, 2.8), Vector2(4.8, 4), Vector2(-4.8, 4), Vector2(-7.7, 2.8), Vector2(-16.4, -5.9), Vector2(-18.5, -10.9), Vector2(-18.5, -21.9), Vector2(-15.9, -28.1), Vector2(-11.6, -32.4), Vector2(-6.6, -34.5), Vector2(6.6, -34.5), Vector2(11.6, -32.4), Vector2(15.9, -28.1), Vector2(18.5, -21.9)]},
	"binocle_repos": {"size": Vector2(34, 48), "origin": Vector2(17, 45),
		"hull": [Vector2(16, -10.7), Vector2(11.6, -0.1), Vector2(10.7, 0.8), Vector2(9, 1.5), Vector2(-9, 1.5), Vector2(-10.7, 0.8), Vector2(-11.6, -0.1), Vector2(-16, -10.7), Vector2(-16, -35.2), Vector2(-13.6, -40.9), Vector2(-12.3, -42.2), Vector2(-8, -44), Vector2(8, -44), Vector2(12.3, -42.2), Vector2(13.6, -40.9), Vector2(16, -35.2)]},
	"binocle_travail": {"size": Vector2(32, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(12, -1), Vector2(11.6, -0.1), Vector2(10.7, 0.8), Vector2(9, 1.5), Vector2(-9, 1.5), Vector2(-10.7, 0.8), Vector2(-11.6, -0.1), Vector2(-17.5, -14.3), Vector2(-17.5, -33), Vector2(-14.7, -39.8), Vector2(-12.3, -42.2), Vector2(-8, -44), Vector2(8, -44), Vector2(8.9, -43.6), Vector2(10.6, -41.9), Vector2(12, -38.6)]},
}

const INTERNS := [
	{"id": "zele", "label": "Le zélé", "scale": 1.0, "tilt": 0.0, "height": 72.5, "bored": false},
	{"id": "deleguee", "label": "La déléguée", "scale": 0.97, "tilt": 0.0, "height": 74.5, "bored": false},
	{"id": "reveur", "label": "Le rêveur", "scale": 0.95, "tilt": 9.0, "height": 73.0, "bored": true},
	{"id": "nouveau", "label": "Le petit nouveau", "scale": 0.88, "tilt": -5.0, "height": 76.5, "bored": false},
	{"id": "binocle", "label": "Le binoclard", "scale": 0.93, "tilt": 0.0, "height": 76.0, "bored": false},
]

const ROW := [0, 1, 2, 3, 4, 0, 3, 2]
