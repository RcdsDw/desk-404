class_name FloorsData
extends RefCounted
## Les étages de l'immeuble. Ordre = ordre de déblocage (le premier est le sous-sol).
## Coût du niveau n : base_cost * cost_r^n.  Production : base_prod * N * 2^floor(N / 25).
## Les effets spéciaux de chaque étage sont codés dans Game (indices F_*).

const TIER_SIZE := 25
const COST_SCALE := 1.5   # réglage global de la difficulté : multiplie tous les coûts d'achat (voir la simulation dans CLAUDE.md)

const FLOORS := [
	{
		"short": "Sous-sol",
		"name": "Le Guichet d'Accueil",
		"desc": "Production de base : des fonctionnaires fatigués tamponnent des âmes et rapportent des Éclats d'Éther.",
		"base_cost": 16.0,
		"cost_r": 1.15,
		"base_prod": 0.4,
	},
	{
		"short": "Rez-de-chaussée",
		"name": "Le Tri Magnétique",
		"desc": "Retire du tapis des objets qui n'ont rien à voir avec l'âme : un seul au début, un de plus tous les 10 niveaux (25 % des intrus au maximum).",
		"base_cost": 160.0,
		"cost_r": 1.17,
		"base_prod": 3.0,
	},
	{
		"short": "1er étage",
		"name": "L'Atelier de Colle Astrale",
		"desc": "Des stagiaires recollent les objets brisés : +1 stagiaire et réparations plus rapides par niveau. Débloque les Dossiers Prioritaires.",
		"base_cost": 1900.0,
		"cost_r": 1.18,
		"base_prod": 28.0,
	},
	{
		"short": "2e étage",
		"name": "Les Tubes Pneumatiques",
		"desc": "Les âmes arrivent deux fois plus vite : l'attente entre deux clients est divisée par 2.",
		"base_cost": 26000.0,
		"cost_r": 1.18,
		"base_prod": 250.0,
	},
	{
		"short": "3e étage",
		"name": "La Salle des Archives",
		"desc": "Les Éclats d'Éther que tu ne dépenses pas rapportent des intérêts : la production monte avec le temps, jusqu'à +100 %.",
		"base_cost": 440000.0,
		"cost_r": 1.19,
		"base_prod": 2200.0,
	},
	{
		"short": "4e étage",
		"name": "Le Bureau des Rêves Oubliés",
		"desc": "Une bourse des émotions : leur valeur monte et descend. Une âme de l'émotion la plus chère rapporte plus.",
		"base_cost": 10000000.0,
		"cost_r": 1.19,
		"base_prod": 19000.0,
	},
	{
		"short": "5e étage",
		"name": "Le Service des Amours Manquées",
		"desc": "Sers d'affilée deux âmes d'émotions voisines (Joie et Espoir, Regret et Fierté) : la récompense est multipliée.",
		"base_cost": 250000000.0,
		"cost_r": 1.20,
		"base_prod": 160000.0,
	},
	{
		"short": "Dernier étage",
		"name": "Le Bureau de la Direction",
		"desc": "Là où se signent les réincarnations. Une fois acheté, tu peux tout recommencer pour gagner des Tampons Karmiques (bonus permanent).",
		"base_cost": 8500000000.0,
		"cost_r": 1.20,
		"base_prod": 1400000.0,
	},
]
