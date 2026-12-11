class_name InternRoster
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/export_squelettes.py` : ne pas modifier à la main, relancer l'export.
## Les stagiaires squelettes de l'Atelier (style V3) : des pantins en pièces rigides, images de `res://art/atelier/`
## au double de la taille logique. Toutes les mesures sont en px logiques (écran de 1280 × 720).
## PARTS : par image, sa taille, la position de son pivot dans l'image (pieds, cou, épaule ou coude selon la pièce)
## et `hull`, un polygone convexe qui contient tout ce qui s'y voit (depuis le pivot ; sert aux tests de mise en page).
## INTERNS : par personnage (images `<id>_tete`, `<id>_repos`, `<id>_travail`), son échelle, l'inclinaison de sa tête
## au repos (degrés), sa hauteur des pieds au sommet du crâne (à l'échelle 1), `bored` pour celui qui s'ennuie, et
## `quirk`, son petit geste en attendant (« musique » : la tête bat la mesure, une note s'envole ; "" : aucun).
## Les cinq premiers d'abord, puis les cinq suivants (on ajoute toujours à la fin).
## ROW : qui occupe chaque place de la rangée, une par niveau de l'Atelier : les dix, chacun une fois.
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
	"frileuse_tete": {"size": Vector2(42, 46), "origin": Vector2(21, 41),
		"hull": [Vector2(20, -10.4), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20, -10.4), Vector2(-20, -27), Vector2(-19.6, -27.9), Vector2(-12.6, -34.9), Vector2(-0.3, -40), Vector2(3, -40), Vector2(10.7, -36.8), Vector2(19.6, -27.9), Vector2(20, -27)]},
	"frileuse_repos": {"size": Vector2(34, 52), "origin": Vector2(17, 49),
		"hull": [Vector2(16, -12.9), Vector2(11.1, -1.1), Vector2(9, 1), Vector2(7.8, 1.5), Vector2(-7.8, 1.5), Vector2(-9, 1), Vector2(-11.1, -1.1), Vector2(-16, -12.9), Vector2(-16, -35.7), Vector2(-14, -40.5), Vector2(-8.2, -46.3), Vector2(-5.3, -47.5), Vector2(5.3, -47.5), Vector2(8.2, -46.3), Vector2(14, -40.5), Vector2(16, -35.7)]},
	"frileuse_travail": {"size": Vector2(36, 52), "origin": Vector2(19, 49),
		"hull": [Vector2(16, -12.9), Vector2(11.1, -1.1), Vector2(9, 1), Vector2(7.8, 1.5), Vector2(-7.8, 1.5), Vector2(-9, 1), Vector2(-11.1, -1.1), Vector2(-17.5, -16.5), Vector2(-17.5, -33), Vector2(-14.7, -39.8), Vector2(-8.2, -46.3), Vector2(-5.3, -47.5), Vector2(5.3, -47.5), Vector2(8.2, -46.3), Vector2(13.4, -41.1), Vector2(16, -34.8)]},
	"doyen_tete": {"size": Vector2(43, 44), "origin": Vector2(21, 37),
		"hull": [Vector2(20.5, -10.1), Vector2(18.3, -4.8), Vector2(10.1, 3.4), Vector2(5.1, 5.5), Vector2(-5.1, 5.5), Vector2(-10.1, 3.4), Vector2(-18.3, -4.8), Vector2(-20, -8.9), Vector2(-20, -26.3), Vector2(-18.8, -29.2), Vector2(-16.1, -31.9), Vector2(-8.7, -35), Vector2(8.5, -35), Vector2(17.1, -31.4), Vector2(20.1, -28.4), Vector2(20.5, -27.5)]},
	"doyen_repos": {"size": Vector2(38, 49), "origin": Vector2(18, 45),
		"hull": [Vector2(18.5, 0.5), Vector2(18.1, 1.4), Vector2(17.4, 2.1), Vector2(16.5, 2.5), Vector2(-7.6, 2.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-17, -11.4), Vector2(-17, -34), Vector2(-14.5, -40), Vector2(-12.4, -42.1), Vector2(-7.9, -44), Vector2(7.9, -44), Vector2(12.4, -42.1), Vector2(15.2, -39.3), Vector2(18.5, -31.3)]},
	"doyen_travail": {"size": Vector2(33, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13, -1.7), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-17.5, -12.6), Vector2(-17.5, -33), Vector2(-14.7, -39.8), Vector2(-12.4, -42.1), Vector2(-7.9, -44), Vector2(5.8, -44), Vector2(8.7, -42.8), Vector2(10.3, -41.2), Vector2(13, -34.7)]},
	"jardiniere_tete": {"size": Vector2(54, 42), "origin": Vector2(27, 37),
		"hull": [Vector2(25.5, -23.7), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-19.1, -7.6), Vector2(-25.5, -23), Vector2(-25.5, -24.5), Vector2(-25.5, -24.5), Vector2(-19.4, -30.6), Vector2(-6.4, -36), Vector2(6.4, -36), Vector2(23.7, -28.8), Vector2(25.5, -27), Vector2(25.5, -27)]},
	"jardiniere_repos": {"size": Vector2(57, 61), "origin": Vector2(29, 58),
		"hull": [Vector2(26.5, -16), Vector2(25.4, -13.4), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-27.5, -36.7), Vector2(-27.5, -51.2), Vector2(-25.5, -56), Vector2(-25, -56.5), Vector2(-25, -56.5), Vector2(-14.6, -56.5), Vector2(7.8, -47.2), Vector2(18.7, -36.3), Vector2(26.5, -17.5)]},
	"jardiniere_travail": {"size": Vector2(33, 53), "origin": Vector2(19, 50),
		"hull": [Vector2(13, -1.7), Vector2(12.5, -0.5), Vector2(10.9, 1.1), Vector2(10, 1.5), Vector2(-10, 1.5), Vector2(-10.9, 1.1), Vector2(-12.5, -0.5), Vector2(-17.5, -12.6), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-7.8, -47.2), Vector2(-3.5, -49), Vector2(3.5, -49), Vector2(3.5, -49), Vector2(9.6, -42.9), Vector2(13, -34.7)]},
	"melomane_tete": {"size": Vector2(52, 42), "origin": Vector2(26, 37),
		"hull": [Vector2(25, -11.2), Vector2(23.8, -8.3), Vector2(16.4, -0.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-16.4, -0.9), Vector2(-23.8, -8.3), Vector2(-25, -11.2), Vector2(-25, -15.8), Vector2(-21.3, -24.7), Vector2(-13.8, -32.2), Vector2(-5.9, -35.5), Vector2(5.9, -35.5), Vector2(13.8, -32.2), Vector2(21.3, -24.7), Vector2(25, -15.8)]},
	"melomane_repos": {"size": Vector2(53, 60), "origin": Vector2(29, 57),
		"hull": [Vector2(22.5, -21), Vector2(14, -0.5), Vector2(12.5, 1), Vector2(11.3, 1.5), Vector2(-9.5, 1.5), Vector2(-10.4, 1.1), Vector2(-12, -0.5), Vector2(-27.5, -37.9), Vector2(-27.5, -53.5), Vector2(-27.5, -53.5), Vector2(-25.5, -55.5), Vector2(-25.5, -55.5), Vector2(-19.9, -55.5), Vector2(12.4, -42.1), Vector2(18, -36.5), Vector2(22.5, -25.6)]},
	"melomane_travail": {"size": Vector2(34, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13.5, -4.1), Vector2(12, -0.5), Vector2(10.4, 1.1), Vector2(9.5, 1.5), Vector2(-9.5, 1.5), Vector2(-10.4, 1.1), Vector2(-12, -0.5), Vector2(-17.5, -13.8), Vector2(-17.5, -32.8), Vector2(-14.5, -40), Vector2(-12.4, -42.1), Vector2(-7.9, -44), Vector2(5.8, -44), Vector2(8.7, -42.8), Vector2(10.3, -41.2), Vector2(13.5, -33.5)]},
	"bricoleuse_tete": {"size": Vector2(44, 41), "origin": Vector2(22, 36),
		"hull": [Vector2(20.5, -11.6), Vector2(18.6, -7.1), Vector2(9.6, 1.9), Vector2(5.8, 3.5), Vector2(-5.8, 3.5), Vector2(-9.6, 1.9), Vector2(-18.6, -7.1), Vector2(-20.5, -11.6), Vector2(-20.5, -24.5), Vector2(-19.1, -27.9), Vector2(-14.7, -32.3), Vector2(-8.2, -35), Vector2(8.2, -35), Vector2(14.7, -32.3), Vector2(19.1, -27.9), Vector2(20.5, -24.5)]},
	"bricoleuse_repos": {"size": Vector2(34, 48), "origin": Vector2(17, 45),
		"hull": [Vector2(16, -7), Vector2(13.1, -0.1), Vector2(12.2, 0.8), Vector2(10.5, 1.5), Vector2(-10.5, 1.5), Vector2(-12.2, 0.8), Vector2(-13.1, -0.1), Vector2(-16, -7), Vector2(-16, -36.2), Vector2(-14, -41), Vector2(-12.5, -42.5), Vector2(-8.9, -44), Vector2(8.9, -44), Vector2(12.5, -42.5), Vector2(14, -41), Vector2(16, -36.2)]},
	"bricoleuse_travail": {"size": Vector2(34, 48), "origin": Vector2(19, 45),
		"hull": [Vector2(13.5, -1), Vector2(13.1, -0.1), Vector2(12.2, 0.8), Vector2(10.5, 1.5), Vector2(-10.5, 1.5), Vector2(-12.2, 0.8), Vector2(-13.1, -0.1), Vector2(-17.5, -10.7), Vector2(-17.5, -33.5), Vector2(-14.7, -40.3), Vector2(-12.5, -42.5), Vector2(-8.9, -44), Vector2(6.3, -44), Vector2(8.4, -43.1), Vector2(11, -40.5), Vector2(13.5, -34.5)]},
	"note": {"size": Vector2(13, 16), "origin": Vector2(6, 12),
		"hull": [Vector2(5.5, -4.5), Vector2(3.7, -0.2), Vector2(0.9, 2.6), Vector2(0, 3), Vector2(-3, 3), Vector2(-3.9, 2.6), Vector2(-4.5, 2), Vector2(-4.5, 2), Vector2(-4.5, -1), Vector2(-1.3, -8.7), Vector2(0.5, -10.5), Vector2(0.5, -10.5), Vector2(1.5, -10.5), Vector2(3.2, -9.8), Vector2(4.6, -8.4), Vector2(5.5, -6.3)]},
}

const INTERNS := [
	{"id": "zele", "label": "Le zélé", "scale": 1.0, "tilt": 0.0, "height": 72.5, "bored": false, "quirk": ""},
	{"id": "deleguee", "label": "La déléguée", "scale": 0.97, "tilt": 0.0, "height": 74.5, "bored": false, "quirk": ""},
	{"id": "reveur", "label": "Le rêveur", "scale": 0.95, "tilt": 9.0, "height": 73.0, "bored": true, "quirk": ""},
	{"id": "nouveau", "label": "Le petit nouveau", "scale": 0.88, "tilt": -5.0, "height": 76.5, "bored": false, "quirk": ""},
	{"id": "binocle", "label": "Le binoclard", "scale": 0.93, "tilt": 0.0, "height": 76.0, "bored": false, "quirk": ""},
	{"id": "frileuse", "label": "La frileuse", "scale": 0.88, "tilt": -4.0, "height": 81.5, "bored": false, "quirk": ""},
	{"id": "doyen", "label": "Le doyen", "scale": 0.88, "tilt": 5.0, "height": 77.0, "bored": false, "quirk": ""},
	{"id": "jardiniere", "label": "La jardinière", "scale": 0.92, "tilt": -3.0, "height": 78.0, "bored": false, "quirk": ""},
	{"id": "melomane", "label": "La mélomane", "scale": 0.94, "tilt": -6.0, "height": 77.0, "bored": false, "quirk": "musique"},
	{"id": "bricoleuse", "label": "La bricoleuse", "scale": 0.94, "tilt": -3.0, "height": 77.0, "bored": false, "quirk": ""},
]

const ROW := [0, 6, 1, 7, 2, 9, 3, 8, 4, 5]
