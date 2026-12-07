class_name ItemsData
extends RefCounted
## Émotions (couleur d'aura) et objets perdus associés.

const EMOTIONS := [
	{"name": "Joie", "color": Color("#ddb05c")},
	{"name": "Regret", "color": Color("#7397c0")},
	{"name": "Fierté", "color": Color("#a99bc4")},
	{"name": "Espoir", "color": Color("#8dbb97")},
]

## L'index de l'objet sert aussi à choisir son dessin dans ItemView (ids 0..59 ; les objets de dossier sont 100..114).
## 15 objets par émotion : Joie (0), Regret (1), Fierté (2), Espoir (3).
const ITEMS := [
	{"name": "Balle de tennis", "emotion": 0},        # 0
	{"name": "Boîte à musique", "emotion": 0},        # 1
	{"name": "Montre à gousset", "emotion": 1},       # 2
	{"name": "Lettre", "emotion": 1},                 # 3
	{"name": "Médaille", "emotion": 2},               # 4
	{"name": "Plume", "emotion": 2},                  # 5
	{"name": "Clé", "emotion": 3},                    # 6
	{"name": "Pousse", "emotion": 3},                 # 7
	{"name": "Pot de confiture", "emotion": 0},       # 8
	{"name": "Ballon de baudruche", "emotion": 0},    # 9
	{"name": "Toupie", "emotion": 0},                 # 10
	{"name": "Parapluie à pois", "emotion": 0},       # 11
	{"name": "Tire-bouchon", "emotion": 0},           # 12
	{"name": "Cadre photo vide", "emotion": 1},       # 13
	{"name": "Écharpe tricotée", "emotion": 1},       # 14
	{"name": "Disque rayé", "emotion": 1},            # 15
	{"name": "Tasse ébréchée", "emotion": 1},         # 16
	{"name": "Billet de train", "emotion": 1},        # 17
	{"name": "Coupe en étain", "emotion": 2},         # 18
	{"name": "Diplôme roulé", "emotion": 2},          # 19
	{"name": "Chapeau haut-de-forme", "emotion": 2},  # 20
	{"name": "Épingle de cravate", "emotion": 2},     # 21
	{"name": "Écusson de scout", "emotion": 2},       # 22
	{"name": "Sablier", "emotion": 3},                # 23
	{"name": "Valise cabossée", "emotion": 3},        # 24
	{"name": "Billet de loterie", "emotion": 3},      # 25
	{"name": "Bougie", "emotion": 3},                 # 26
	{"name": "Carte au trésor", "emotion": 3},        # 27
	{"name": "Cornet de glace", "emotion": 0},        # 28
	{"name": "Singe à cymbales", "emotion": 0},       # 29
	{"name": "Sifflet", "emotion": 0},                # 30
	{"name": "Chapeau de fête", "emotion": 0},        # 31
	{"name": "Marionnette", "emotion": 0},            # 32
	{"name": "Boule à neige", "emotion": 0},          # 33
	{"name": "Moulin à vent en papier", "emotion": 0},# 34
	{"name": "Cartes à jouer", "emotion": 0},         # 35
	{"name": "Bouquet séché", "emotion": 1},          # 36
	{"name": "Gant dépareillé", "emotion": 1},        # 37
	{"name": "Réveil arrêté", "emotion": 1},          # 38
	{"name": "Ours en peluche usé", "emotion": 1},    # 39
	{"name": "Pipe éteinte", "emotion": 1},           # 40
	{"name": "Journal intime à cadenas", "emotion": 1},# 41
	{"name": "Boîte de chocolats vide", "emotion": 1},# 42
	{"name": "Pantoufle trouée", "emotion": 1},       # 43
	{"name": "Épée de duelliste", "emotion": 2},      # 44
	{"name": "Couronne en carton", "emotion": 2},     # 45
	{"name": "Monocle", "emotion": 2},                # 46
	{"name": "Chevalière", "emotion": 2},             # 47
	{"name": "Premier roman", "emotion": 2},          # 48
	{"name": "Sceau de cire", "emotion": 2},          # 49
	{"name": "Palette de peintre", "emotion": 2},     # 50
	{"name": "Blason", "emotion": 2},                 # 51
	{"name": "Fer à cheval", "emotion": 3},           # 52
	{"name": "Trèfle à quatre feuilles", "emotion": 3},# 53
	{"name": "Étoile en papier", "emotion": 3},       # 54
	{"name": "Mappemonde", "emotion": 3},             # 55
	{"name": "Billet d'avion", "emotion": 3},         # 56
	{"name": "Nid d'oiseau", "emotion": 3},           # 57
	{"name": "Bouteille à la mer", "emotion": 3},     # 58
	{"name": "Ancre", "emotion": 3},                  # 59
]



## Objets qui restent proches en apparence ou en description, même après réécriture des indices. Symétrique :
## si A contient B, B contient A. Sert à retirer ces objets du tapis quand l'un d'eux est la cible (ids 0..59 et 100..114).
const CONFUSABLE := {
	0: [9, 102],            # Balle de tennis : Ballon, Balle mâchouillée
	1: [29],                # Boîte à musique : Singe à cymbales (jouets à remonter)
	2: [38, 100],           # Montre à gousset : Réveil arrêté, Montre arrêtée
	3: [49],                # Lettre : Sceau de cire (cachet rouge sur un courrier)
	4: [22],                # Médaille : Écusson de scout
	5: [21, 44],            # Plume : Épingle, Épée (longs et fins)
	6: [21, 41],            # Clé : Épingle, Journal intime (petite clé, tige)
	7: [53],                # Pousse : Trèfle (petites plantes vertes)
	8: [28],                # Pot de confiture : Cornet de glace (sucré, collant)
	9: [0, 104],            # Ballon : Balle de tennis, Cerf-volant (tous deux au bout d'un fil)
	10: [34],              # Toupie : Moulin à vent (ça tourne)
	13: [111],              # Cadre photo vide : Appareil photo
	14: [37],               # Écharpe : Gant dépareillé (laine, hiver)
	16: [18],               # Tasse ébréchée : Coupe en étain (récipient à anses)
	17: [25, 56],           # Billet de train : Billet de loterie, Billet d'avion
	18: [16, 20],           # Coupe : Tasse, Chapeau haut-de-forme
	20: [18],
	21: [5, 6, 34, 44, 47, 49, 109],  # Épingle de cravate : tout ce qui est long, pointu ou bijou
	22: [4, 51],            # Écusson : Médaille, Blason
	24: [56],               # Valise : Billet d'avion (départ)
	25: [17, 56],
	26: [114],              # Bougie : Lampe de poche
	27: [55],               # Carte au trésor : Mappemonde
	28: [8],
	29: [1],
	30: [112],              # Sifflet : Harmonica (on souffle)
	31: [45],               # Chapeau de fête : Couronne en carton
	32: [39],               # Marionnette : Ours en peluche (bonhomme de chiffon)
	33: [55],               # Boule à neige : Mappemonde (globes)
	34: [10, 21, 104],      # Moulin à vent : Toupie, Épingle, Cerf-volant
	37: [14, 108],          # Gant dépareillé : Écharpe, Gant de boxe
	38: [2, 100],
	39: [32],
	41: [6, 105],           # Journal intime : Clé, Carnet de poèmes
	44: [5, 21],
	45: [31],
	47: [21, 49, 113],      # Chevalière : Épingle, Sceau, Bague de mariage
	49: [21, 47, 3],
	51: [22],
	52: [53, 59],           # Fer à cheval : Trèfle, Ancre (métal courbe, chance)
	53: [7, 52, 54],        # Trèfle : Pousse, Fer à cheval, Étoile en papier
	54: [53],
	55: [27, 33],
	56: [17, 24, 25],
	59: [52],
	100: [2, 38],           # Montre arrêtée (dossier) : Montre à gousset, Réveil arrêté
	102: [0],               # Balle mâchouillée (dossier) : Balle de tennis
	104: [34, 9],           # Cerf-volant : Moulin à vent, Ballon (au bout d'un fil)
	105: [41],              # Carnet de poèmes : Journal intime
	108: [37],              # Gant de boxe : Gant dépareillé
	109: [21],              # Dé à coudre : Épingle (aiguilles, pointes)
	111: [13],              # Appareil photo : Cadre photo vide
	112: [30],              # Harmonica : Sifflet
	113: [47],              # Bague de mariage : Chevalière
	114: [26],              # Lampe de poche : Bougie
}


## Vrai si les deux objets peuvent se confondre à partir d'un indice (à garder hors du tapis l'un de l'autre).
static func confusable(a: int, b: int) -> bool:
	if a == b:
		return false
	return CONFUSABLE.has(a) and b in CONFUSABLE[a]


static func items_for_emotion(emotion: int) -> Array:
	var out := []
	for i in ITEMS.size():
		if ITEMS[i]["emotion"] == emotion:
			out.append(i)
	return out
