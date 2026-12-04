class_name ItemsData
extends RefCounted
## Émotions (couleur d'aura) et objets perdus associés.

const EMOTIONS := [
	{"name": "Joie", "color": Color("#cdbb84")},
	{"name": "Regret", "color": Color("#8fa3b5")},
	{"name": "Fierté", "color": Color("#a396b3")},
	{"name": "Espoir", "color": Color("#93aa95")},
]

## L'index de l'objet sert aussi à choisir son dessin dans ItemView (ids 0..27 ; les objets de dossier sont 100..114).
## 7 objets par émotion : Joie (0), Regret (1), Fierté (2), Espoir (3).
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
]


static func items_for_emotion(emotion: int) -> Array:
	var out := []
	for i in ITEMS.size():
		if ITEMS[i]["emotion"] == emotion:
			out.append(i)
	return out
