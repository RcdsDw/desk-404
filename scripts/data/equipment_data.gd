class_name EquipmentData
extends RefCounted
## Les améliorations du guichet, achetées en Éclats d'Éther. Coût du niveau n : cost_base * cost_r^n.
## category : "tapis", "guichetier", "bureau" ou "atelier". Effets : même format que les compétences (stats du contrat).
## `unlock_at` : EE cumulés à partir desquels l'amélioration apparaît dans la liste.

const CATEGORIES := [
	{"id": "tapis", "name": "Le tapis"},
	{"id": "guichetier", "name": "Le guichetier"},
	{"id": "bureau", "name": "Le bureau"},
	{"id": "atelier", "name": "L'atelier"},
]

const ITEMS := [
	{"id": "moteur_vitesse", "category": "tapis", "name": "Moteur du tapis",
		"desc": "Le tapis tenu défile 25 % plus vite par niveau. Un bras de saisie trop lent le bride.",
		"max_level": 8, "cost_base": 25.0, "cost_r": 3.0, "unlock_at": 0.0,
		"effects": [{"stat": "belt_speed_mult", "mode": "mul", "per_level": 1.25}]},
	{"id": "roulements", "category": "tapis", "name": "Roulements à billes",
		"desc": "Le tapis démarre et s'arrête plus vite : moins d'attente à chaque départ.",
		"max_level": 5, "cost_base": 150.0, "cost_r": 3.5, "unlock_at": 30.0,
		"effects": [{"stat": "belt_accel", "mode": "add", "per_level": 1.0}]},
	{"id": "moteur_auto", "category": "tapis", "name": "Entraînement automatique",
		"desc": "Le tapis avance seul, à 20 % de sa vitesse maximale par niveau. Tu cherches les mains libres.",
		"max_level": 5, "cost_base": 400.0, "cost_r": 4.5, "unlock_at": 120.0,
		"effects": [{"stat": "belt_auto", "mode": "add", "per_level": 0.2}]},
	{"id": "etiqueteuse", "category": "tapis", "name": "Étiqueteuse",
		"desc": "Le nom de chaque objet reste affiché sur le tapis, sans le survoler.",
		"max_level": 1, "cost_base": 600.0, "cost_r": 1.0, "unlock_at": 200.0,
		"effects": [{"stat": "labels_always", "mode": "add", "per_level": 1.0}]},
	{"id": "oreille", "category": "guichetier", "name": "Cornet acoustique",
		"desc": "Écoute l'âme à ta place : l'indice arrive seul après 4 s, puis 2 s, puis presque aussitôt.",
		"max_level": 3, "cost_base": 1500.0, "cost_r": 6.0, "unlock_at": 400.0,
		"effects": [{"stat": "ear_level", "mode": "add", "per_level": 1.0}]},
	{"id": "bras", "category": "guichetier", "name": "Bras de saisie",
		"desc": "Attrape l'objet attendu quand il passe devant lui. Plus fiable à chaque niveau, et le tapis peut aller plus vite.",
		"max_level": 8, "cost_base": 3000.0, "cost_r": 4.2, "unlock_at": 900.0,
		"effects": [{"stat": "arm_level", "mode": "add", "per_level": 1.0}]},
	{"id": "chaise", "category": "guichetier", "name": "Chaise ergonomique",
		"desc": "Les âmes patientent 3 s de plus par niveau avant de s'agacer.",
		"max_level": 6, "cost_base": 60.0, "cost_r": 2.2, "unlock_at": 20.0,
		"effects": [{"stat": "patience_grace", "mode": "add", "per_level": 3.0}]},
	{"id": "fiches", "category": "guichetier", "name": "Fiches cartonnées",
		"desc": "Demander l'indice précis coûte 20 % de patience en moins par niveau.",
		"max_level": 4, "cost_base": 150.0, "cost_r": 3.0, "unlock_at": 60.0,
		"effects": [{"stat": "insist_mult", "mode": "mul", "per_level": 0.8}]},
	{"id": "assurance", "category": "guichetier", "name": "Assurance contre les erreurs",
		"desc": "Une erreur fait perdre moins de récompense : 20 % au départ, 3 points de moins par niveau.",
		"max_level": 5, "cost_base": 300.0, "cost_r": 3.0, "unlock_at": 150.0,
		"effects": [{"stat": "mistake_penalty", "mode": "add", "per_level": -0.03}]},
	{"id": "tampon_double", "category": "guichetier", "name": "Tampon double face",
		"desc": "Chaque âme servie à la main rapporte 6 % de plus par niveau.",
		"max_level": 8, "cost_base": 80.0, "cost_r": 3.4, "unlock_at": 40.0,
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.06}]},
	{"id": "encrier", "category": "guichetier", "name": "Encrier à débit rapide",
		"desc": "Sers des âmes coup sur coup : le tampon « Rythme » multiplie la récompense. Chaque niveau le laisse monter d'un cran.",
		"max_level": 2, "cost_base": 800.0, "cost_r": 4.5, "unlock_at": 250.0,
		"effects": [{"stat": "combo_max", "mode": "add", "per_level": 1.0}]},
	{"id": "cafetiere", "category": "guichetier", "name": "Machine à café",
		"desc": "Les âmes arrivent 6 % plus vite par niveau : moins d'attente entre deux visites.",
		"max_level": 4, "cost_base": 600.0, "cost_r": 3.6, "unlock_at": 180.0,
		"effects": [{"stat": "spawn_delay_mult", "mode": "mul", "per_level": 0.94}]},
	{"id": "plante", "category": "bureau", "name": "Plante grasse",
		"desc": "+5 % de Poussière de nostalgie gagnée par niveau. La Poussière paie les compétences et la colle.",
		"max_level": 3, "cost_base": 50.0, "cost_r": 4.0, "unlock_at": 25.0,
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.05}]},
	{"id": "mug", "category": "bureau", "name": "Tasse fumante",
		"desc": "Tout l'immeuble sent le café : les étages produisent 4 % de plus par niveau.",
		"max_level": 4, "cost_base": 200.0, "cost_r": 3.0, "unlock_at": 100.0,
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.04}]},
	{"id": "chat", "category": "bureau", "name": "Permis de caresser",
		"desc": "Chaque âme servie à la main rapporte 5 % de plus par niveau. Caresser le chat de l'horloge rapporte des Éclats d'Éther.",
		"max_level": 3, "cost_base": 3000.0, "cost_r": 5.5, "unlock_at": 700.0,
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.05}]},
	{"id": "colle_rapide", "category": "atelier", "name": "Colle à prise rapide",
		"desc": "Les réparations de l'Atelier vont 20 % plus vite par niveau : l'objet et l'âme repartent plus tôt.",
		"max_level": 5, "cost_base": 5000.0, "cost_r": 3.8, "unlock_at": 2500.0,
		"effects": [{"stat": "repair_speed_mult", "mode": "mul", "per_level": 1.2}]},
	{"id": "colle_econome", "category": "atelier", "name": "Colle diluée",
		"desc": "La colle consomme 12 % de Poussière de nostalgie en moins par niveau.",
		"max_level": 4, "cost_base": 8000.0, "cost_r": 4.0, "unlock_at": 3500.0,
		"effects": [{"stat": "repair_cost_mult", "mode": "mul", "per_level": 0.88}]},
	{"id": "stagiaire_assembleur", "category": "atelier", "name": "Stagiaire assembleur",
		"desc": "Pose seul les fragments d'un objet brisé : un toutes les 12 s, puis 7 s, puis 3,5 s. Il attend d'avoir assez de Poussière de nostalgie.",
		"max_level": 3, "cost_base": 20000.0, "cost_r": 7.0, "unlock_at": 5000.0,
		"effects": [{"stat": "auto_assemble", "mode": "add", "per_level": 1.0}]},
]


static func by_id(id: String) -> Dictionary:
	for e: Dictionary in ITEMS:
		if e["id"] == id:
			return e
	return {}
