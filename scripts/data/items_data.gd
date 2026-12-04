class_name ItemsData
extends RefCounted
## Émotions (couleur d'aura) et objets perdus associés.

const EMOTIONS := [
	{"name": "Joie", "color": Color("#cdbb84")},
	{"name": "Regret", "color": Color("#8fa3b5")},
	{"name": "Fierté", "color": Color("#a396b3")},
	{"name": "Espoir", "color": Color("#93aa95")},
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



static func items_for_emotion(emotion: int) -> Array:
	var out := []
	for i in ITEMS.size():
		if ITEMS[i]["emotion"] == emotion:
			out.append(i)
	return out
