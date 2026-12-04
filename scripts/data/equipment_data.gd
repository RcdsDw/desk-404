class_name EquipmentData
extends RefCounted
## Les améliorations du guichet, achetées en Éclats d'Éther. Coût du niveau n : cost_base * cost_r^n.
## category : "tapis", "guichetier" ou "bureau". Effets : même format que les compétences (stats du contrat).
## `unlock_at` : EE cumulés à partir desquels l'amélioration apparaît dans la liste.

const CATEGORIES := [
	{"id": "tapis", "name": "Le tapis"},
	{"id": "guichetier", "name": "Le guichetier"},
	{"id": "bureau", "name": "Le bureau"},
]

const ITEMS := [
	{"id": "moteur_vitesse", "category": "tapis", "name": "Moteur du tapis",
		"desc": "Le tapis tenu avance 35 % plus vite par niveau.",
		"max_level": 8, "cost_base": 25.0, "cost_r": 2.5, "unlock_at": 0.0,
		"effects": [{"stat": "belt_speed_mult", "mode": "mul", "per_level": 1.35}]},
	{"id": "roulements", "category": "tapis", "name": "Roulements à billes",
		"desc": "Le tapis démarre et s'arrête plus vite.",
		"max_level": 5, "cost_base": 90.0, "cost_r": 3.0, "unlock_at": 30.0,
		"effects": [{"stat": "belt_accel", "mode": "add", "per_level": 1.0}]},
	{"id": "moteur_auto", "category": "tapis", "name": "Entraînement automatique",
		"desc": "Le tapis avance seul : +20 % de sa vitesse par niveau.",
		"max_level": 5, "cost_base": 250.0, "cost_r": 3.8, "unlock_at": 120.0,
		"effects": [{"stat": "belt_auto", "mode": "add", "per_level": 0.2}]},
	{"id": "etiqueteuse", "category": "tapis", "name": "Étiqueteuse",
		"desc": "Le nom des objets reste affiché sans survol.",
		"max_level": 1, "cost_base": 400.0, "cost_r": 1.0, "unlock_at": 200.0,
		"effects": [{"stat": "labels_always", "mode": "add", "per_level": 1.0}]},
	{"id": "oreille", "category": "guichetier", "name": "Cornet acoustique",
		"desc": "L'âme est écoutée automatiquement : après 4 s, puis 2 s, puis presque aussitôt.",
		"max_level": 3, "cost_base": 700.0, "cost_r": 5.0, "unlock_at": 400.0,
		"effects": [{"stat": "ear_level", "mode": "add", "per_level": 1.0}]},
	{"id": "bras", "category": "guichetier", "name": "Bras de saisie",
		"desc": "Attrape l'objet attendu quand il passe devant lui. Plus fiable à chaque niveau.",
		"max_level": 8, "cost_base": 1800.0, "cost_r": 3.4, "unlock_at": 900.0,
		"effects": [{"stat": "arm_level", "mode": "add", "per_level": 1.0}]},
	{"id": "chaise", "category": "guichetier", "name": "Chaise ergonomique",
		"desc": "Les âmes s'agacent 3 s plus tard par niveau.",
		"max_level": 6, "cost_base": 60.0, "cost_r": 2.2, "unlock_at": 20.0,
		"effects": [{"stat": "patience_grace", "mode": "add", "per_level": 3.0}]},
	{"id": "fiches", "category": "guichetier", "name": "Fiches cartonnées",
		"desc": "Demander un indice précis coûte 20 % de patience en moins par niveau.",
		"max_level": 4, "cost_base": 150.0, "cost_r": 3.0, "unlock_at": 60.0,
		"effects": [{"stat": "insist_mult", "mode": "mul", "per_level": 0.8}]},
	{"id": "assurance", "category": "guichetier", "name": "Assurance contre les erreurs",
		"desc": "Un mauvais objet coûte 3 points de récompense en moins par niveau (20 % au départ).",
		"max_level": 5, "cost_base": 300.0, "cost_r": 3.0, "unlock_at": 150.0,
		"effects": [{"stat": "mistake_penalty", "mode": "add", "per_level": -0.03}]},
	{"id": "tampon_double", "category": "guichetier", "name": "Tampon double face",
		"desc": "La récompense de chaque âme est multipliée par 1,1 par niveau.",
		"max_level": 8, "cost_base": 80.0, "cost_r": 3.0, "unlock_at": 40.0,
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "encrier", "category": "guichetier", "name": "Encrier à débit rapide",
		"desc": "Le combo de tampons monte d'un cran de plus par niveau.",
		"max_level": 4, "cost_base": 500.0, "cost_r": 4.0, "unlock_at": 250.0,
		"effects": [{"stat": "combo_max", "mode": "add", "per_level": 1.0}]},
	{"id": "cafetiere", "category": "guichetier", "name": "Machine à café",
		"desc": "Les âmes arrivent 10 % plus vite par niveau.",
		"max_level": 5, "cost_base": 350.0, "cost_r": 3.0, "unlock_at": 180.0,
		"effects": [{"stat": "spawn_delay_mult", "mode": "mul", "per_level": 0.9}]},
	{"id": "plante", "category": "bureau", "name": "Plante grasse",
		"desc": "+5 % de Poussière de Nostalgie par niveau. Elle ne dit rien, elle compte.",
		"max_level": 3, "cost_base": 50.0, "cost_r": 4.0, "unlock_at": 25.0,
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.05}]},
	{"id": "mug", "category": "bureau", "name": "Tasse fumante",
		"desc": "+5 % d'efficacité hors-ligne par niveau.",
		"max_level": 4, "cost_base": 200.0, "cost_r": 3.0, "unlock_at": 100.0,
		"effects": [{"stat": "offline_eff", "mode": "add", "per_level": 0.05}]},
	{"id": "chat", "category": "bureau", "name": "Chat de bureau",
		"desc": "Récompense ×1,05 par niveau. À caresser (ça rapporte, un peu).",
		"max_level": 3, "cost_base": 1500.0, "cost_r": 5.0, "unlock_at": 700.0,
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.05}]},
]


static func by_id(id: String) -> Dictionary:
	for e: Dictionary in ITEMS:
		if e["id"] == id:
			return e
	return {}
