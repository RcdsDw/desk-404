class_name FloorsData
extends RefCounted
## Les étages de l'immeuble. Ordre = ordre de déblocage (le premier est le sous-sol).
## Coût du niveau n : base_cost * cost_r^n.  Production : base_prod * N * 2^floor(N / 25).
## Les effets spéciaux de chaque étage sont codés dans Game (indices F_*).

const TIER_SIZE := 25

const FLOORS := [
	{
		"short": "Sous-sol",
		"name": "Le Guichet d'Accueil",
		"desc": "Traitement de base des âmes. Des fonctionnaires fatigués tamponnent sans lever les yeux.",
		"base_cost": 10.0,
		"cost_r": 1.10,
		"base_prod": 0.4,
	},
	{
		"short": "Rez-de-chaussée",
		"name": "Le Tri Magnétique",
		"desc": "Trie les objets par aura : sur le tapis, les objets qui ne correspondent pas à l'émotion de l'âme s'estompent.",
		"base_cost": 120.0,
		"cost_r": 1.12,
		"base_prod": 3.0,
	},
	{
		"short": "1er étage",
		"name": "L'Atelier de Colle Astrale",
		"desc": "Des stagiaires squelettes recollent les objets brisés. Chaque niveau ajoute un stagiaire et accélère les réparations. Débloque aussi les Dossiers Prioritaires.",
		"base_cost": 1400.0,
		"cost_r": 1.13,
		"base_prod": 28.0,
	},
	{
		"short": "2e étage",
		"name": "Les Tubes Pneumatiques",
		"desc": "Les dossiers voyagent en un souffle : le délai entre deux âmes est réduit de moitié.",
		"base_cost": 16000.0,
		"cost_r": 1.13,
		"base_prod": 250.0,
	},
	{
		"short": "3e étage",
		"name": "La Salle des Archives",
		"desc": "Les Éclats d'Éther non dépensés produisent des intérêts composés : jusqu'à +100 % de production.",
		"base_cost": 190000.0,
		"cost_r": 1.14,
		"base_prod": 2200.0,
	},
	{
		"short": "4e étage",
		"name": "Le Bureau des Rêves Oubliés",
		"desc": "Une bourse où la valeur des émotions fluctue : sers l'émotion qui cote le plus haut.",
		"base_cost": 2400000.0,
		"cost_r": 1.14,
		"base_prod": 19000.0,
	},
	{
		"short": "5e étage",
		"name": "Le Service des Amours Manquées",
		"desc": "Sers de suite deux âmes d'émotions compatibles (Joie et Espoir, Regret et Fierté) pour enchaîner un multiplicateur d'affinité.",
		"base_cost": 32000000.0,
		"cost_r": 1.15,
		"base_prod": 160000.0,
	},
	{
		"short": "Dernier étage",
		"name": "Le Bureau de la Direction",
		"desc": "Là où se signent les réincarnations. Une fois acheté, la Direction te permet de réincarner l'immeuble contre des Tampons Karmiques.",
		"base_cost": 500000000.0,
		"cost_r": 1.15,
		"base_prod": 1400000.0,
	},
]
