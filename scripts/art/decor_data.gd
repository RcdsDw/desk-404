class_name DecorData
extends RefCounted
## GÉNÉRÉ par `dev/styles/v3_src/export_decor.py` : ne pas modifier à la main, relancer l'export.
## Le décor V3 du guichet (le sous-sol) : images de `res://art/decor/` au double de la taille du jeu, leur place dans la
## scène (pixels du jeu, scène de 880 × 720), la géométrie que le jeu reprend, et le cycle jour/nuit.

const DIR := "res://art/decor/"
const TEX_SCALE := 2.0
const CUT := 388.0                          # le fond est coupé à cette hauteur : fond_haut derrière l'âme, fond_bas devant

## Images : rect = place dans la scène quand l'image est à sa place ; origin = point d'ancrage dans l'image (pièces
## que le jeu déplace) ; pivot = point fixe de la respiration du chat (il dort sur le guichet).
const PIECES := {
	"affiche": {"rect": Rect2(680.0, 254.0, 63.0, 84.0)},
	"boite_cles": {"rect": Rect2(177.0, 147.0, 33.0, 48.0)},
	"bouton": {"rect": Rect2(86.0, 87.0, 28.0, 58.0), "origin": Vector2(14.0, 13.0)},
	"bouton_enfonce": {"rect": Rect2(86.0, 87.0, 28.0, 58.0), "origin": Vector2(14.0, 13.0)},
	"bras_boitier": {"rect": Rect2(418.0, 530.0, 52.0, 29.0)},
	"bras_pince": {"rect": Rect2(84.0, 98.0, 32.0, 26.0), "origin": Vector2(16.0, 2.0)},
	"bras_pince_serree": {"rect": Rect2(84.0, 98.0, 32.0, 26.0), "origin": Vector2(16.0, 2.0)},
	"bras_tige": {"rect": Rect2(96.0, 99.0, 8.0, 42.0), "origin": Vector2(4.0, 1.0)},
	"cadre_carte": {"rect": Rect2(796.0, 109.0, 56.0, 46.0)},
	"carton": {"rect": Rect2(714.0, 220.0, 41.0, 31.0)},
	"cartons": {"rect": Rect2(660.0, 181.0, 57.0, 71.0)},
	"chat": {"rect": Rect2(440.0, 380.0, 115.0, 62.0), "pivot": Vector2(497.0, 425.0)},
	"chat_langue": {"rect": Rect2(440.0, 380.0, 115.0, 62.0)},
	"chat_patte": {"rect": Rect2(440.0, 380.0, 115.0, 62.0)},
	"chat_yeux": {"rect": Rect2(440.0, 380.0, 115.0, 62.0)},
	"ciel_aube": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"ciel_jour": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"ciel_nuit": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"ciel_soir": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"classeur_grand": {"rect": Rect2(652.0, 238.0, 112.0, 196.0)},
	"classeur_petit": {"rect": Rect2(751.0, 278.0, 124.0, 156.0)},
	"classeur_petit_bas": {"rect": Rect2(813.0, 388.0, 62.0, 46.0)},
	"coin_fond": {"rect": Rect2(880.0, 0.0, 400.0, 720.0)},
	"coin_raccord": {"rect": Rect2(856.0, 0.0, 24.0, 388.0)},
	"coin_tunnel": {"rect": Rect2(880.0, 458.0, 119.0, 234.0)},
	"etoiles_a": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"etoiles_b": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"flaque": {"rect": Rect2(279.0, 388.0, 334.0, 46.0)},
	"fond_bas": {"rect": Rect2(0.0, 388.0, 880.0, 332.0)},
	"fond_haut": {"rect": Rect2(0.0, 0.0, 880.0, 388.0)},
	"fontaine": {"rect": Rect2(880.0, 243.0, 79.0, 180.0)},
	"halo_lampe": {"rect": Rect2(281.0, 0.0, 330.0, 235.0)},
	"horloge": {"rect": Rect2(212.0, 122.0, 98.0, 140.0)},
	"lampe": {"rect": Rect2(46.0, 19.0, 108.0, 111.0), "origin": Vector2(54.0, 101.0)},
	"liege": {"rect": Rect2(881.0, 81.0, 97.0, 69.0)},
	"lune": {"rect": Rect2(74.0, 74.0, 52.0, 52.0), "origin": Vector2(26.0, 26.0)},
	"nuage_1": {"rect": Rect2(74.0, 86.0, 52.0, 27.0), "origin": Vector2(26.0, 14.0)},
	"nuage_2": {"rect": Rect2(81.0, 91.0, 38.0, 19.0), "origin": Vector2(19.0, 9.0)},
	"paillasson": {"rect": Rect2(990.0, 441.0, 149.0, 29.0)},
	"plante_bureau": {"rect": Rect2(81.0, 65.0, 46.0, 42.0), "origin": Vector2(19.0, 35.0)},
	"plante_classeur": {"rect": Rect2(808.0, 167.0, 65.0, 128.0)},
	"portemanteau": {"rect": Rect2(1164.0, 189.0, 66.0, 250.0)},
	"soleil": {"rect": Rect2(70.0, 70.0, 60.0, 60.0), "origin": Vector2(30.0, 30.0)},
	"soleil_mur": {"rect": Rect2(198.0, 91.0, 113.0, 182.0)},
	"tasse": {"rect": Rect2(81.0, 74.0, 46.0, 33.0), "origin": Vector2(19.0, 26.0)},
	"vapeur": {"rect": Rect2(96.0, 62.0, 8.0, 38.0), "origin": Vector2(4.0, 38.0)},
	"vitrage": {"rect": Rect2(36.0, 67.0, 117.0, 227.0)},
	"z": {"rect": Rect2(100.0, 92.0, 9.0, 8.0), "origin": Vector2(0.0, 8.0)},
}

# géométrie du décor
const GLASS := Rect2(36.0, 67.0, 117.0, 227.0)              # boîte de la vitre de la fenêtre (mur de gauche) : le ciel s'y dessine
const CAT_PIVOT := Vector2(497.0, 425.0)       # chat du guichet : milieu du corps, sur le plateau
## Les trois « z » du chat (ligne de base à gauche, taille relative au plus grand) : ils montent de l'un à l'autre.
const Z_SPOTS := [Vector3(533.96, 387.16, 0.591), Vector3(541.88, 378.36, 0.773), Vector3(552.44, 367.8, 1.0)]
const LAMP := Vector2(446.0, 64.0)            # milieu du bas de l'abat-jour
const MUG := Vector2(771.0, 421.0)           # tasse : milieu de sa base
const STEAM := [Vector2(768.0, 396.0), Vector2(775.0, 394.0), Vector2(771.5, 397.0)]   # pieds des filets de vapeur
const SUCCULENT := Vector2(84.0, 427.0)       # plante de bureau : milieu du fond du pot
const LAMP_PIVOT := Vector2(446.0, -35.0)     # point d'attache du fil de la suspension : elle se balance autour
## Bouton rond du tapis (on le tient pour le faire défiler), place « poire » : ancrage de son image (« bouton »,
## « bouton_enfonce »), centre et demi-côté de la zone qu'on tient.
const BUTTON := Vector2(852.0, 490.0)
const BUTTON_CENTER := Vector2(840.0, 498.0)
const BUTTON_RADIUS := 40.0
## Jauge de vitesse : la gorge autour du bouton [centre, rayon, largeur, angle de départ, angle de fin (degrés, sens
## horaire, 0 à droite), aplatissement vertical]. Le jeu y peint la vitesse en arc.
const GAUGE := [Vector2(852.0, 490.0), 15.75, 2.4, 135.0, 405.0, 1.0]
## Déco du bureau (variante « Sobre ») : l'élément animé, s'il y en a un [image, ancrage, période (s), amplitude du
## flottement (px)]. Vide : rien ne bouge.
const DECO_ANIM := {}
const ARM_X := 440.0
const ARM_Y0 := 549.0                   # bas du boîtier du bras (la tige en sort)
const ARM_CLAW0 := 550.0                # haut de la pince, bras relevé
const ARM_DROP := 26.0                  # course de la pince
## Le tapis de la planche A : case des objets (Counter.belt_clip), bande visible de BELT_X0 à BELT_X1.
const BELT_CLIP := Rect2(0.0, 555.0, 880.0, 122.0)
## Joints de la bande : ils fuient vers le point de fuite (VANISH) ; leur pas vaut BELT_STEP (22 cm) sur la ligne BELT_LINE.
const VANISH := Vector2(640.0, 140.0)
const BELT_X0 := 0.0
const BELT_X1 := 880.0
const BELT_SEAM_TOP := 586.5
const BELT_SEAM_BOTTOM := 677.16
const BELT_LINE := 650.0
const BELT_STEP := 63.034
## Couleur des joints par tranches, du fond de la bande à l'avant [y haut, y bas, couleur] : celle de la planche, mêlée
## au reflet de la bande à cette hauteur (sur la planche, les joints sont sous le reflet ; en jeu, par-dessus).
const BELT_SEAM_BANDS := [[586.5, 597.83, Color(0.6, 0.58, 0.631, 0.55)], [597.83, 609.17, Color(0.624, 0.608, 0.655, 0.55)], [609.17, 620.5, Color(0.651, 0.639, 0.678, 0.55)], [620.5, 631.83, Color(0.667, 0.655, 0.694, 0.55)], [631.83, 643.16, Color(0.671, 0.659, 0.698, 0.55)], [643.16, 654.5, Color(0.678, 0.667, 0.702, 0.55)], [654.5, 665.83, Color(0.682, 0.671, 0.706, 0.55)], [665.83, 677.16, Color(0.69, 0.678, 0.71, 0.55)]]
## Le coin du registre replié (coin_attente.py) : à droite de la trappe des réserves (coin_tunnel), le tapis vide, où le
## jeu fait défiler les joints jusqu'au bord de l'écran quand le coin se voit.
const CORNER_BELT_X0 := 961.6

## Zones cliquables du décor (curiosités), au plus près de ce qui est dessiné.
const HOTSPOTS := {
	"clock": Rect2(212.5, 122.5, 90.0, 133.0),
	"ghost_cat": Rect2(448.5, 384.0, 98.5, 50.5),
	"window": Rect2(17.0, 54.5, 164.5, 265.5),
	"lamp": Rect2(393.4, 10.0, 105.2, 63.0),
	"plant_wall": Rect2(808.5, 167.5, 58.0, 120.0),
	"cabinet_left": Rect2(655.9, 181.0, 106.2, 207.0),
	"cabinet_right": Rect2(767.4, 299.3, 106.2, 88.7),
	"poster": Rect2(680.5, 254.5, 57.0, 77.0),
	"stamp": Rect2(669.0, 370.0, 74.0, 47.0),
	"sign": Rect2(340.0, 484.0, 200.0, 42.0),
}
## Zones des objets achetés, posés sur le guichet : [achat (Game.equipment), rectangle]. Actives seulement quand l'objet est là.
const DESK_HOTSPOTS := {
	"desk_plant": ["plante", Rect2(68.0, 393.0, 32.0, 34.5)],
	"desk_mug": ["mug", Rect2(758.5, 392.8, 33.0, 32.0)],
}

# les âmes au guichet
## Les âmes trop larges pour la place du guichet sont affichées un peu plus petites (autour de leurs pieds) : à droite
## de la fiche, même pleine, à gauche d'une bulle de trois lignes, dans leur case, et sans trop avancer devant le
## classeur. Mesuré sur leur dessin pour cette mise en place (SOUL_FIT_LAYOUT) : si elle change, ou si les âmes sont
## réexportées, relancer l'export (a11y_test signale un écart).
const SOUL_FIT_LAYOUT := {"rest": Vector2(309.0, 95.0), "feet": Vector2(130.0, 275.0), "box": Vector2(260.0, 340.0), "base_lift": 22.0, "card": Rect2(18.0, 238.0, 320.0, 206.0), "bubble": Rect2(532.0, 112.0, 224.0, 104.0)}
const SOUL_SCALE := {"d106": 0.767, "diva": 0.781, "catcheur": 0.814, "musicienne": 0.834, "elephant": 0.842, "boulanger": 0.894, "chauve_souris": 0.917, "coq": 0.928, "ane": 0.938, "ours": 0.969, "clown": 0.97, "astronaute": 0.994, "hibou": 0.999}

# le cycle jour/nuit
const CYCLE_SECONDS := 720.0
const CYCLE_START := 0.03
## Clés (phase, moment) : on reste sur un moment entre deux clés identiques, on glisse (en douceur) vers le suivant sinon.
const KEYS := [[0.0, "jour"], [0.36, "jour"], [0.42, "soir"], [0.48, "soir"], [0.54, "nuit"], [0.82, "nuit"], [0.88, "aube"], [0.93, "aube"], [1.0, "jour"]]
## Par moment : teinte de la pièce, des nuages (alpha compris), de l'herbe ; carré de soleil (opacité, teinte) ; lampe ; étoiles.
const MOMENTS := {
	"jour": {"room": Color(1.0, 1.0, 1.0), "cloud": Color(1.0, 1.0, 1.0, 0.96), "grass": Color(1.0, 1.0, 1.0), "patch": 1.0, "patch_col": Color(1.0, 1.0, 1.0), "lamp": 0.3, "stars": 0.0},
	"soir": {"room": Color(1.0, 0.9, 0.8), "cloud": Color(1.0, 0.8, 0.74, 0.95), "grass": Color(0.8, 0.66, 0.56), "patch": 0.8, "patch_col": Color(1.0, 0.82, 0.64), "lamp": 0.75, "stars": 0.0},
	"nuit": {"room": Color(0.76, 0.81, 0.97), "cloud": Color(0.38, 0.43, 0.68, 0.5), "grass": Color(0.26, 0.31, 0.52), "patch": 0.0, "patch_col": Color(0.8, 0.85, 1.0), "lamp": 1.0, "stars": 1.0},
	"aube": {"room": Color(0.96, 0.88, 0.92), "cloud": Color(1.0, 0.86, 0.9, 0.92), "grass": Color(0.7, 0.64, 0.76), "patch": 0.45, "patch_col": Color(1.0, 0.8, 0.84), "lamp": 0.55, "stars": 0.25},
}
## Soleil couchant : phases de début et de fin, centre au début, centre à la fin (il passe derrière l'herbe).
const SUN_PATH := [0.32, 0.52, Vector2(80.0, 107.0), Vector2(120.0, 318.0)]
## Lune : phases de début et de fin, x au début et à la fin, y au plus bas, hauteur de l'arc.
const MOON_PATH := [0.49, 0.9, 48.0, 143.0, 197.0, 70.0]
## Nuages : [image, y dans la vitre, vitesse (px/s), x quand le mouvement est réduit].
const CLOUDS := [["nuage_1", 52.0, 2.2, 40.0], ["nuage_2", 118.0, 1.6, 86.0]]
## Carré de soleil : il glisse doucement de l'aube au soir [phase de l'aube, durée (en phase), décalage au début, à la fin].
const PATCH_SLIDE := [0.86, 0.66, Vector2(-4.0, -2.0), Vector2(5.0, 3.0)]
## La nuit, la flaque de lumière chaude de la suspension sur le mur : centre, taille, teinte, force (en pleine nuit).
const LIGHT_POOL := {"center": Vector2(446.0, 200.0), "size": Vector2(640.0, 480.0), "col": Color(1.0, 0.86, 0.62), "strength": 0.5}
## La nuit, le reflet de lune sur le mur (le carré de soleil, pâle) : teinte, opacité en pleine nuit.
const MOON_PATCH := {"col": Color(0.84, 0.9, 1.0), "alpha": 0.3, "offset": Vector2(100.0, 24.0)}
