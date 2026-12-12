class_name DecorPiecesData
extends RefCounted
## Le décor qui arrive en cours de partie (12 déc. 2026, demande de l'utilisateur : « on a beaucoup moins d'éléments de
## décoration au début d'une partie et on en rajoute beaucoup au fur et à mesure »). TABLE À RÉGLER À LA MAIN.
## Au début d'une partie, la pièce est presque vide : l'architecture (murs, sol, fenêtre, porte des âmes fermée), la lampe
## du guichet, le guichet et sa plaque, le tapis, la trappe, la poire et la pince, le chat ; ce que le jeu pose au fil des
## achats (étages, équipement). Tout le reste arrive ici, pièce par pièce : les stagiaires l'apportent (OfficeCrew, la même
## file que les marques des étages, une équipe à la fois, rien pendant un mini-jeu ni avant la première âme servie).
## Une pièce arrivée ne repart plus : ni la réincarnation ni un cycle ne la retirent (Game.decor_pieces, sauvegardé ;
## les conditions portent sur des compteurs qui ne baissent jamais).
##
## Une pièce par entrée ; la clé est aussi le nom de son image (`art/decor/<clé>.png`, sa place dans DecorData.PIECES ;
## dessin : dev/styles/v3_src/pieces_decor.py). L'ordre des entrées est l'ordre où elles s'empilent, du fond vers
## l'avant (ce qui se pose sur un meuble vient après lui).
##   "plane"  « fond » : la pièce du guichet, derrière l'âme (Background) ; « coin » : le coin du registre replié
##            (RoomCorner : ses pièces attendent qu'il se voie pour que leur équipe vienne).
##   "show"   comment elle arrive :
##            « porte »   portée à deux ou trois, à bout de bras (les gros meubles) : derrière le guichet, de la droite
##                        (seulement registre ouvert : ils sortent de derrière lui), ou devant le paillasson dans le coin ;
##            « nacelle » accrochée au mur depuis la nacelle, qui descend du plafond (`at` : milieu du dessus de la
##                        planche ; `pose`, `face` : le geste et le sens) ;
##            « treuil »  descendue au bout de deux cordes sous la nacelle, sur un meuble (`at` : là où la planche s'arrête) ;
##            « debout »  un stagiaire monte de derrière le guichet et la pose à bout de bras (`at` : ses pieds) ;
##            « pied »    (coin) posée à pied (`at` : les pieds de celui qui pose ; `prop` : l'outil, s'il n'est pas
##                        celui du geste).
##   "crew"   le nombre de stagiaires (1 à 3).
##   "when"   ce qui la fait venir, une seule condition suffit : ["ames", n] (âmes servies, toutes vies comprises),
##            ["etage", i] (l'étage i acheté au moins une fois), ["dossiers", n] (dossiers restaurés),
##            ["reparations", n] (objets réparés à l'Atelier), ["fin"] (le coffre ouvert, la fin de l'histoire).
##   "after"  (facultatif) la pièce qui doit être là avant elle (le meuble où elle se pose) : elle attend.
##   "label"  ce que c'est (tests, captures).
## Arrivées mesurées au bot (dev/decor_rythme, quatre graines, 12 déc. 2026), en minutes de bot (pour un joueur, × 1,5
## environ) : horloge 0,6 ; petit classeur 1,7 ; grand classeur 3,2 ; plante 5,0 ; cartons 7,3 ; fontaine 8,4 (posée
## quand le coin se voit) ; affiche 9,6 ; boîte à clés 14,3 ; liège 17,8 ; petit carton 23,6 ; paillasson 34 à 40 ;
## portemanteau 54 à 85 ; carte postale 73 à 111. La fin de l'histoire n'arrive pas en 156 minutes de bot.

const PIECES := {
	# --- la pièce du guichet (plan « fond »)
	"horloge": {"plane": "fond", "show": "nacelle", "crew": 1, "at": Vector2(331.0, 228.0), "pose": "hammer", "face": -1.0,
		"when": [["ames", 3]], "label": "l'horloge, arrêtée à 4 h 04"},
	"boite_cles": {"plane": "fond", "show": "nacelle", "crew": 1, "at": Vector2(172.0, 216.0), "pose": "screw", "face": 1.0,
		"when": [["ames", 120]], "label": "la boîte à clés (un crochet vide)"},
	"cadre_carte": {"plane": "fond", "show": "nacelle", "crew": 1, "at": Vector2(779.0, 166.0), "pose": "hammer", "face": 1.0,
		"when": [["dossiers", 8], ["ames", 800]], "label": "la carte postale encadrée"},
	"classeur_petit": {"plane": "fond", "show": "porte", "crew": 2,
		"when": [["ames", 12]], "label": "le petit classeur et sa pile de formulaires"},
	"plante_classeur": {"plane": "fond", "show": "treuil", "crew": 1, "at": Vector2(837.0, 119.0),
		"when": [["ames", 40]], "after": "classeur_petit", "label": "la plante aux longues feuilles"},
	"classeur_grand": {"plane": "fond", "show": "porte", "crew": 3,
		"when": [["ames", 25]], "label": "le grand classeur"},
	"cartons": {"plane": "fond", "show": "treuil", "crew": 2, "at": Vector2(688.0, 106.0),
		"when": [["ames", 60]], "after": "classeur_grand", "label": "deux cartons d'archives"},
	"carton": {"plane": "fond", "show": "treuil", "crew": 1, "at": Vector2(735.0, 106.0),
		"when": [["ames", 200]], "after": "cartons", "label": "le petit carton"},
	"affiche": {"plane": "fond", "show": "debout", "crew": 1, "at": Vector2(758.0, 378.0), "pose": "reach", "face": -1.0,
		"when": [["ames", 80]], "after": "classeur_grand", "label": "l'affiche « Perdu ? » (la fiche perdue)"},
	# --- le coin du registre replié (plan « coin ») : rien dans la zone nue de la porte de sortie (x 985 à 1135, jusqu'à
	# y 440), ni sous la trappe (x ≥ 1150, y ≥ 440) ; dessin : coin_attente.py
	"fontaine": {"plane": "coin", "show": "porte", "crew": 2,
		"when": [["ames", 70]], "label": "la fontaine à eau"},
	"liege": {"plane": "coin", "show": "nacelle", "crew": 1, "at": Vector2(929.0, 160.0), "pose": "hammer", "face": 1.0,
		"when": [["ames", 150]], "label": "le tableau de liège et ses papiers punaisés"},
	"paillasson": {"plane": "coin", "show": "pied", "crew": 1, "at": Vector2(1066.0, 478.0), "pose": "sweep", "face": -1.0,
		"prop": "balai", "when": [["etage", 4], ["ames", 300]], "label": "le paillasson devant la porte de sortie"},
	"portemanteau": {"plane": "coin", "show": "porte", "crew": 2,
		"when": [["dossiers", 6], ["ames", 600]], "label": "le portemanteau et son manteau"},
}

## Les curiosités du décor (zones de DecorData.HOTSPOTS) qui sont sur une pièce : elles ne répondent que quand la pièce
## est là (EasterEggs).
const HOTSPOTS := {"clock": "horloge", "plant_wall": "plante_classeur", "cabinet_left": "classeur_grand",
	"cabinet_right": "classeur_petit", "poster": "affiche"}
## Le texte d'une pièce que les bulles des curiosités ne couvrent jamais, quand elle est là : pièce -> zone de
## DecorData.HOTSPOTS.
const PROTECTED := {"affiche": "poster"}
## Les petites actions des stagiaires (OfficeCrew.AMBIENT) qui vont à une pièce : pas de pièce, pas d'action.
const AMBIENT := {"plante": "plante_classeur", "horloge": "horloge"}
## Les décos d'étage du coin posées sur une pièce (FloorMarksData.CORNER) : elles attendent que la pièce soit là, puis
## leur équipe vient (FloorMarks). Déco -> pièce.
const SUPPORTS := {"coin_direction": "portemanteau", "coin_reves": "paillasson", "coin_amours": "paillasson"}
