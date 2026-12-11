class_name FloorsData
extends RefCounted
## Les étages de l'immeuble. Ordre = ordre de déblocage (le premier est le sous-sol).
## Coût du niveau n : base_cost * cost_r^n.  Production : base_prod * N * 2^floor(N / 25).
## Les effets spéciaux de chaque étage sont codés dans Game (indices F_*).

const TIER_SIZE := 25
const COST_SCALE := 3.5   # réglage global de la difficulté : multiplie tous les coûts d'achat (voir la simulation dans CLAUDE.md)

const FLOORS := [
	{
		"short": "Sous-sol",
		"name": "Le Guichet d'Accueil",
		"desc": "Des stagiaires tamponnent des âmes sans lever les yeux. Chaque niveau rapporte des Éclats d'Éther, même quand tu regardes ailleurs.",
		"base_cost": 16.0,
		"cost_r": 1.15,
		"base_prod": 0.4,
	},
	{
		"short": "Rez-de-chaussée",
		"name": "Le Tri Magnétique",
		"desc": "Un aimant retire du tapis les objets sans rapport avec l'âme : un au début, un de plus tous les 10 niveaux, jamais plus du quart des intrus. Il garde les trombones.",
		"base_cost": 160.0,
		"cost_r": 1.17,
		"base_prod": 3.0,
	},
	{
		"short": "1er étage",
		"name": "L'Atelier de Colle Astrale",
		"desc": "Des stagiaires squelettes recollent les objets brisés : un stagiaire de plus et des réparations plus rapides à chaque niveau. Les Dossiers Prioritaires commencent à arriver.",
		"base_cost": 1900.0,
		"cost_r": 1.18,
		"base_prod": 28.0,
	},
	{
		"short": "2e étage",
		"name": "Les Tubes Pneumatiques",
		"desc": "Les âmes arrivent par tube : l'attente entre deux visites est divisée par 2. De temps en temps, une capsule de remerciement tombe du plafond et attend qu'on l'ouvre : une minute de production, et un mot de merci pour le Registre. Prière de ne pas parler dans le tube.",
		"base_cost": 36000.0,
		"cost_r": 1.18,
		"base_prod": 250.0,
	},
	{
		"short": "3e étage",
		"name": "La Salle des Archives",
		"desc": "Chaque Dossier Prioritaire restauré ajoute 4 % de production, un peu plus à chaque niveau. Honoré Vélin les relit le soir, en mettant le ton.",
		"base_cost": 900000.0,
		"cost_r": 1.19,
		"base_prod": 2200.0,
	},
	{
		"short": "4e étage",
		"name": "Le Bureau des Rêves Oubliés",
		"desc": "La Bourse des émotions : chaque émotion a son cours, qui fait varier la récompense de ×0,5 à ×1,5. Deux âmes patientent en salle d'attente : tu choisis laquelle appeler, un Dossier Prioritaire passe toujours devant. Aucun rêve n'a été vendu.",
		"base_cost": 25000000.0,
		"cost_r": 1.19,
		"base_prod": 19000.0,
	},
	{
		"short": "5e étage",
		"name": "Le Service des Amours Manquées",
		"desc": "Sers à la suite des âmes de la même famille, Joie ou Espoir, Regret ou Fierté : le tampon « Affinité » ajoute 50 % à la récompense à chaque fois. Le service fait les présentations.",
		"base_cost": 780000000.0,
		"cost_r": 1.20,
		"base_prod": 160000.0,
	},
	{
		"short": "Dernier étage",
		"name": "Le Bureau de la Direction",
		"desc": "On y signe les réincarnations : tu recommences l'immeuble et tu gagnes des Tampons Karmiques, +3 % de production chacun, pour toujours. Frappe avant d'entrer.",
		"base_cost": 25000000000.0,
		"cost_r": 1.20,
		"base_prod": 1400000.0,
	},
]
