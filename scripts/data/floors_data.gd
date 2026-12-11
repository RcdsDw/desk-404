class_name FloorsData
extends RefCounted
## Les étages de l'immeuble. Ordre = ordre de déblocage (le premier est le sous-sol).
## Coût du niveau n : base_cost * cost_r^n.  Production : base_prod * N * TIER_MULT^floor(N / TIER_SIZE).
## Les effets spéciaux de chaque étage sont codés dans Game (indices F_*).

## Paliers (11 déc. 2026, au lieu d'un doublement caché tous les 25 niveaux) : tous les TIER_SIZE niveaux, la production de
## l'étage est multipliée par TIER_MULT. La bulle de l'étage dit le prochain palier (FloorTier.tip_line) et un coup de
## tampon l'accueille sur la ligne.
const TIER_SIZE := 10
const TIER_MULT := 1.3
const COST_SCALE := 3.5   # réglage global de la difficulté : multiplie tous les coûts d'achat (voir la simulation dans CLAUDE.md)


## Niveau du prochain palier d'un étage qui a `n` niveaux.
static func next_tier(n: int) -> int:
	return (floori(n / float(TIER_SIZE)) + 1) * TIER_SIZE


## Vrai si le niveau `n` est un palier.
static func is_tier(n: int) -> bool:
	return n > 0 and n % TIER_SIZE == 0

## `bonus` (11 déc. 2026) : ce que donne l'étage, une ligne courte par effet, lisible d'un coup d'œil ; la bulle de
## l'étage l'écrit en rouge, puis le prochain palier, puis `desc` (la description, pour qui aime l'histoire).
## « {prod} » : ce que rapporte un niveau aujourd'hui (FloorRow.tip_bonus).
const FLOORS := [
	{
		"short": "Sous-sol",
		"name": "Le Guichet d'Accueil",
		"bonus": ["{ee} {prod}/s par niveau"],
		"desc": "Des stagiaires tamponnent des âmes sans lever les yeux. Chaque niveau rapporte des Éclats d'Éther, même quand tu regardes ailleurs.",
		"base_cost": 16.0,
		"cost_r": 1.15,
		"base_prod": 0.4,
	},
	{
		"short": "Rez-de-chaussée",
		"name": "Le Tri Magnétique",
		"bonus": ["1 intrus retiré, +1 tous les 10 niveaux"],
		"desc": "Un aimant retire du tapis les objets sans rapport avec l'âme, jamais plus du quart des intrus. Il garde les trombones.",
		"base_cost": 160.0,
		"cost_r": 1.17,
		"base_prod": 3.0,
	},
	{
		"short": "1er étage",
		"name": "L'Atelier de Colle Astrale",
		"bonus": ["Un stagiaire de plus par niveau", "Réparations : {pn} +5 % par niveau"],
		"desc": "Des stagiaires squelettes recollent les objets brisés, et plus ils sont nombreux, plus ça va vite. Les Dossiers Prioritaires commencent à arriver.",
		"base_cost": 1900.0,
		"cost_r": 1.18,
		"base_prod": 28.0,
	},
	{
		"short": "2e étage",
		"name": "Les Tubes Pneumatiques",
		"bonus": ["Attente entre deux âmes −50 %", "Capsule : 1 min de production"],
		"desc": "Les âmes arrivent par tube. De temps en temps, une capsule de remerciement tombe du plafond et attend qu'on l'ouvre, avec un mot de merci pour le Registre. Prière de ne pas parler dans le tube.",
		"base_cost": 36000.0,
		"cost_r": 1.18,
		"base_prod": 250.0,
	},
	{
		"short": "3e étage",
		"name": "La Salle des Archives",
		"bonus": ["+4 % de production par Dossier restauré"],
		"desc": "Chaque Dossier Prioritaire restauré compte un peu plus à chaque niveau. Honoré Vélin les relit le soir, en mettant le ton.",
		"base_cost": 900000.0,
		"cost_r": 1.19,
		"base_prod": 2200.0,
	},
	{
		"short": "4e étage",
		"name": "Le Bureau des Rêves Oubliés",
		"bonus": ["Bourse : récompense ×0,5 à ×1,5", "Salle d'attente : 2 âmes au choix"],
		"desc": "La Bourse des émotions : chaque émotion a son cours. En salle d'attente, tu choisis quelle âme appeler ; un Dossier Prioritaire passe toujours devant. Aucun rêve n'a été vendu.",
		"base_cost": 25000000.0,
		"cost_r": 1.19,
		"base_prod": 19000.0,
	},
	{
		"short": "5e étage",
		"name": "Le Service des Amours Manquées",
		"bonus": ["Affinité : +50 % de récompense par âme", "Plafond de l'Affinité +1 tous les 5 niveaux"],
		"desc": "Sers à la suite des âmes de la même famille, Joie ou Espoir, Regret ou Fierté : le tampon « Affinité » monte à chaque fois. Le service fait les présentations.",
		"base_cost": 560000000.0,
		"cost_r": 1.20,
		"base_prod": 160000.0,
	},
	{
		"short": "Dernier étage",
		"name": "Le Bureau de la Direction",
		"bonus": ["Réincarnation : +3 % de production par {tk}"],
		"desc": "On y signe les réincarnations : tu recommences l'immeuble et tu gagnes des Tampons Karmiques, pour toujours. Frappe avant d'entrer.",
		"base_cost": 11000000000.0,
		"cost_r": 1.20,
		"base_prod": 1400000.0,
	},
]
