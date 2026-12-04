class_name ItemsData
extends RefCounted
## Émotions (couleur d'aura) et objets perdus associés.

const EMOTIONS := [
	{"name": "Joie", "color": Color("#cdbb84")},
	{"name": "Regret", "color": Color("#8fa3b5")},
	{"name": "Fierté", "color": Color("#a396b3")},
	{"name": "Espoir", "color": Color("#93aa95")},
]

## L'index de l'objet sert aussi à choisir son dessin dans ItemView.
const ITEMS := [
	{"name": "Balle de tennis", "emotion": 0},
	{"name": "Boîte à musique", "emotion": 0},
	{"name": "Montre à gousset", "emotion": 1},
	{"name": "Lettre", "emotion": 1},
	{"name": "Médaille", "emotion": 2},
	{"name": "Plume", "emotion": 2},
	{"name": "Clé", "emotion": 3},
	{"name": "Pousse", "emotion": 3},
]


static func items_for_emotion(emotion: int) -> Array:
	var out := []
	for i in ITEMS.size():
		if ITEMS[i]["emotion"] == emotion:
			out.append(i)
	return out
