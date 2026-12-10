class_name RepairData
extends RefCounted
## Atelier : la matière de chaque objet décide du geste de réparation. Tri fait à la main, objet par objet.
## tissu → recoudre, métal → polir, mécanisme → remonter, papier → défroisser ; vaisselle, verre et le reste → recoller
## (le jeu à fragments). Même déroulé et même récompense pour toutes : une étape par « fragment » du travail.

const RECOLLER := "recoller"
const RECOUDRE := "recoudre"
const POLIR := "polir"
const REMONTER := "remonter"
const DEFROISSER := "defroisser"
const VARIANTS := [RECOLLER, RECOUDRE, POLIR, REMONTER, DEFROISSER]

## id de l'objet (ItemsData.ITEMS 0..59, objets de dossier 100..114) → variante. Un objet absent se recolle.
const MATTER := {
	0: RECOUDRE,     # Balle de tennis : feutre et couture
	1: REMONTER,     # Boîte à musique
	2: REMONTER,     # Montre à gousset
	3: DEFROISSER,   # Lettre
	4: POLIR,        # Médaille
	5: RECOLLER,     # Plume
	6: POLIR,        # Clé
	7: RECOLLER,     # Pousse (et son pot)
	8: RECOLLER,     # Pot de confiture : verre
	9: RECOLLER,     # Ballon de baudruche
	10: RECOLLER,    # Toupie : bois peint
	11: RECOUDRE,    # Parapluie à pois : toile
	12: POLIR,       # Tire-bouchon
	13: RECOLLER,    # Cadre photo vide : verre et bois
	14: RECOUDRE,    # Écharpe tricotée
	15: RECOLLER,    # Disque rayé
	16: RECOLLER,    # Tasse ébréchée : vaisselle
	17: DEFROISSER,  # Billet de train
	18: POLIR,       # Coupe en étain
	19: DEFROISSER,  # Diplôme roulé
	20: RECOUDRE,    # Chapeau haut-de-forme : feutre
	21: POLIR,       # Épingle de cravate
	22: RECOUDRE,    # Écusson de scout : brodé
	23: RECOLLER,    # Sablier : verre
	24: RECOUDRE,    # Valise cabossée : cuir cousu
	25: DEFROISSER,  # Billet de loterie
	26: RECOLLER,    # Bougie : cire
	27: DEFROISSER,  # Carte au trésor
	28: RECOLLER,    # Cornet de glace
	29: REMONTER,    # Singe à cymbales : jouet à remonter
	30: POLIR,       # Sifflet
	31: DEFROISSER,  # Chapeau de fête : carton
	32: RECOUDRE,    # Marionnette : chiffon
	33: RECOLLER,    # Boule à neige : verre
	34: DEFROISSER,  # Moulin à vent en papier
	35: DEFROISSER,  # Cartes à jouer
	36: RECOLLER,    # Bouquet séché
	37: RECOUDRE,    # Gant dépareillé
	38: REMONTER,    # Réveil arrêté
	39: RECOUDRE,    # Ours en peluche usé
	40: RECOLLER,    # Pipe éteinte : bois
	41: DEFROISSER,  # Journal intime à cadenas
	42: DEFROISSER,  # Boîte de chocolats vide : carton
	43: RECOUDRE,    # Pantoufle trouée
	44: POLIR,       # Épée de duelliste
	45: DEFROISSER,  # Couronne en carton
	46: RECOLLER,    # Monocle : verre
	47: POLIR,       # Chevalière
	48: DEFROISSER,  # Premier roman
	49: POLIR,       # Sceau de cire : manche de laiton
	50: RECOLLER,    # Palette de peintre : bois
	51: POLIR,       # Blason : écu de métal
	52: POLIR,       # Fer à cheval
	53: RECOLLER,    # Trèfle à quatre feuilles
	54: DEFROISSER,  # Étoile en papier
	55: RECOLLER,    # Mappemonde
	56: DEFROISSER,  # Billet d'avion
	57: RECOLLER,    # Nid d'oiseau
	58: RECOLLER,    # Bouteille à la mer : verre
	59: POLIR,       # Ancre
	100: REMONTER,   # Montre à gousset arrêtée à 14h12
	101: RECOLLER,   # Partition déchirée en quatre : quatre morceaux à rassembler
	102: RECOUDRE,   # Balle de tennis mâchouillée
	103: RECOLLER,   # Boussole fêlée : verre
	104: RECOUDRE,   # Cerf-volant : toile
	105: DEFROISSER, # Carnet de poèmes
	106: POLIR,      # Lunette d'astronome : laiton
	107: POLIR,      # Arrosoir cabossé
	108: RECOUDRE,   # Gant de boxe usé : cuir
	109: POLIR,      # Dé à coudre
	110: RECOLLER,   # Nez de clown : mousse
	111: REMONTER,   # Appareil photo à soufflet
	112: POLIR,      # Harmonica
	113: POLIR,      # Bague de mariage
	114: POLIR,      # Lampe de poche
}

## En-tête pendant le geste, sous le nom de l'objet : ce qu'il lui faut, en deux mots (les étapes sont des pastilles).
const WORK_TITLE := {
	RECOLLER: "à recoller",
	RECOUDRE: "à recoudre",
	POLIR: "à polir",
	REMONTER: "à remonter",
	DEFROISSER: "à défroisser",
}
## L'outil que les stagiaires passent sur l'objet pendant les finitions (image de art/atelier/) ; "" : aucun.
const CREW_TOOL := {
	RECOLLER: "outil_pinceau",
	RECOUDRE: "outil_aiguille",
	POLIR: "outil_chiffon",
	REMONTER: "",
	DEFROISSER: "outil_fer",
}
## Ce qui est posé sur l'établi à côté de l'objet (image de art/atelier/) ; "" : rien de plus que le pot de colle.
const BENCH_PROP := {
	RECOLLER: "",
	RECOUDRE: "bobine",
	POLIR: "",
	REMONTER: "burette",
	DEFROISSER: "",
}
## En-tête pendant le travail des stagiaires (après le geste).
const CREW_TITLE := {
	RECOLLER: "Les stagiaires recollent…",
	RECOUDRE: "Les stagiaires font les finitions…",
	POLIR: "Les stagiaires lustrent…",
	REMONTER: "Les stagiaires règlent les rouages…",
	DEFROISSER: "Les stagiaires repassent…",
}
## Titre de la fin, et le tampon qui va avec.
const DONE_TITLE := {
	RECOLLER: "Restauré.",
	RECOUDRE: "Recousu.",
	POLIR: "Poli.",
	REMONTER: "Remonté.",
	DEFROISSER: "Défroissé.",
}
const DONE_STAMP := {
	RECOLLER: "RESTAURÉ",
	RECOUDRE: "RECOUSU",
	POLIR: "POLI",
	REMONTER: "REMONTÉ",
	DEFROISSER: "DÉFROISSÉ",
}


## PROTOTYPES (propositions du 10 déc. au soir, éteints par défaut) : un autre geste pour recoudre ("suivre",
## "repriser") ou pour défroisser ("main", "presse"). "" : les gestes du jeu. Un seul réglage, posé par la scène de film ;
## après le choix de l'auteur, il ne restera que le geste retenu et ce réglage disparaîtra.
static var proto: String = ""


static func variant(item_id: int) -> String:
	return String(MATTER.get(item_id, RECOLLER))


## Le geste qui répare l'objet ; null pour recoller (la vue garde ses fragments).
static func make_gesture(v: String) -> RepairGesture:
	match v:
		RECOUDRE:
			if proto == "suivre":
				return RepairRecoudreSuivre.new()
			if proto == "repriser":
				return RepairRecoudreRepriser.new()
			return RepairRecoudre.new()
		POLIR:
			return RepairPolir.new()
		REMONTER:
			return RepairRemonter.new()
		DEFROISSER:
			if proto == "main":
				return RepairDefroisserMain.new()
			if proto == "presse":
				return RepairDefroisserPresse.new()
			return RepairDefroisser.new()
	return null


## L'outil que les stagiaires passent sur l'objet pendant les finitions (celui du geste en cours, prototypes compris).
static func crew_tool(v: String) -> String:
	if v == DEFROISSER and proto == "main":
		return "main_plate_nue"
	if v == DEFROISSER and proto == "presse":
		return ""
	return String(CREW_TOOL.get(v, ""))
