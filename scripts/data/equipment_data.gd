class_name EquipmentData
extends RefCounted
## Les améliorations du guichet, achetées en Éclats d'Éther. Coût du niveau n : cost_base * cost_r^n.
## category : "tapis", "guichetier", "bureau" ou "atelier". Effets : même format que les compétences (stats du contrat).
## `unlock_at` : EE cumulés à partir desquels l'amélioration apparaît dans la liste.
## `bonus` (11 déc. 2026) : ce que donne l'amélioration, en une ligne courte lisible d'un coup d'œil ; la bulle de la
## ligne l'écrit en rouge, seul. Les chiffres sont ceux des effets (dev/ui_test). Une liste de lignes quand il y en a
## plusieurs, comme aux étages (le Permis de caresser : la récompense, puis la caresse du chat) ; `bonus_lines` les rend.
## `quip` (12 déc. 2026, facultatif) : la petite phrase du bureau, écrite sur la rangée sous le nom, à l'encre douce
## (UpgradeRow.quip_lines, réglage Ui.tip_quip) : une seule ligne de UpgradeRow.QUIP_W px à 14 px, 45 caractères au plus
## (dev/text_fit_test). Le Permis de caresser n'en a pas : rien de nouveau sur le chat sans l'accord de l'utilisateur.
## `desc` ne s'affiche plus (12 déc. 2026 : « les descriptions sur les améliorations, en ouvert c'est suffisant »), ni
## les anciennes phrases d'ambiance (FlavorData.UPGRADES « flavor »).

const CATEGORIES := [
	{"id": "tapis", "name": "Le tapis"},
	{"id": "guichetier", "name": "Le guichetier"},
	{"id": "bureau", "name": "Le bureau"},
	{"id": "atelier", "name": "L'atelier"},
]

const ITEMS := [
	{"id": "moteur_vitesse", "category": "tapis", "name": "Moteur du tapis",
		"bonus": "Vitesse du tapis +25 % par niveau",
		"quip": "Garanti jusqu'au premier envol.",
		"desc": "Le tapis tenu défile 25 % plus vite par niveau, et il démarre et s'arrête plus vite.",
		"max_level": 4, "cost_base": 25.0, "cost_r": 3.0, "unlock_at": 0.0,
		"effects": [{"stat": "belt_speed_mult", "mode": "mul", "per_level": 1.25}, {"stat": "belt_accel", "mode": "add", "per_level": 1.25}]},
	{"id": "moteur_auto", "category": "tapis", "name": "Entraînement automatique",
		"bonus": "Tapis seul : 20 % de sa vitesse par niveau",
		"quip": "Tu regardes passer : c'est le métier.",
		"desc": "Le tapis avance seul, à 20 % de sa vitesse maximale par niveau. Tu cherches les mains libres.",
		"max_level": 5, "cost_base": 400.0, "cost_r": 4.5, "unlock_at": 120.0,
		"effects": [{"stat": "belt_auto", "mode": "add", "per_level": 0.2}]},
	{"id": "etiqueteuse", "category": "tapis", "name": "Étiqueteuse",
		"bonus": "Noms des objets toujours affichés",
		"quip": "Elle a même étiqueté le stagiaire.",
		"desc": "Le nom de chaque objet reste affiché sur le tapis, sans le survoler.",
		"max_level": 1, "cost_base": 600.0, "cost_r": 1.0, "unlock_at": 200.0,
		"effects": [{"stat": "labels_always", "mode": "add", "per_level": 1.0}]},
	{"id": "oreille", "category": "guichetier", "name": "Cornet acoustique",
		"bonus": "Indice tout seul après 3 s, puis 0,6 s",
		"quip": "Il écoute aux portes, par vocation.",
		"desc": "Écoute l'âme à ta place : l'indice arrive seul après 3 s, puis presque aussitôt.",
		"max_level": 2, "cost_base": 1500.0, "cost_r": 6.0, "unlock_at": 400.0,
		"effects": [{"stat": "ear_level", "mode": "add", "per_level": 1.0}]},
	{"id": "bras", "category": "guichetier", "name": "Bras de saisie",
		"bonus": "Fiable à 45 %, +7,5 points par niveau",
		"quip": "Parapluie ou flamant : il y travaille.",
		"desc": "Attrape l'objet attendu quand il passe devant lui. Plus fiable à chaque niveau.",
		"max_level": 8, "cost_base": 3000.0, "cost_r": 4.2, "unlock_at": 900.0,
		"effects": [{"stat": "arm_level", "mode": "add", "per_level": 1.0}]},
	{"id": "formulaire", "category": "guichetier", "name": "Formulaire de réclamation",
		"bonus": "Première erreur de chaque âme pardonnée",
		"quip": "Toute plainte est classée avec soin.",
		"desc": "La première erreur de chaque âme est classée sans suite : ni patience ni récompense perdues.",
		"max_level": 1, "cost_base": 500.0, "cost_r": 1.0, "unlock_at": 150.0,
		"effects": [{"stat": "forgive_first", "mode": "add", "per_level": 1.0}]},
	{"id": "tampon_double", "category": "guichetier", "name": "Tampon double face",
		"bonus": "Récompense des âmes +6 % par niveau",
		"quip": "Pile : approuvé. Face : approuvé.",
		"desc": "Chaque âme servie à la main rapporte 6 % de plus par niveau.",
		"max_level": 8, "cost_base": 80.0, "cost_r": 3.4, "unlock_at": 40.0,
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.06}]},
	{"id": "encrier", "category": "guichetier", "name": "Encrier à débit rapide",
		"bonus": "Plafond du Rythme +1 par niveau",
		"quip": "Ça tache. C'est un compliment.",
		"desc": "Sers des âmes coup sur coup : le tampon « Rythme » multiplie la récompense. Chaque niveau le laisse monter d'un cran.",
		"max_level": 2, "cost_base": 800.0, "cost_r": 4.5, "unlock_at": 250.0,
		"effects": [{"stat": "combo_max", "mode": "add", "per_level": 1.0}]},
	{"id": "cafetiere", "category": "guichetier", "name": "Machine à café",
		"bonus": "Attente entre deux âmes −6 % par niveau",
		"quip": "Elle gargouille en latin. Le café, ça va.",
		"desc": "Les âmes arrivent 6 % plus vite par niveau : moins d'attente entre deux visites.",
		"max_level": 4, "cost_base": 600.0, "cost_r": 3.6, "unlock_at": 180.0,
		"effects": [{"stat": "spawn_delay_mult", "mode": "mul", "per_level": 0.94}]},
	{"id": "plante", "category": "bureau", "name": "Plante grasse",
		"bonus": "{pn} +10 % par niveau",
		"quip": "Elle pousse aux compliments.",
		"desc": "+10 % de Poussière de nostalgie gagnée par niveau. La Poussière paie les compétences et la colle.",
		"max_level": 3, "cost_base": 50.0, "cost_r": 4.0, "unlock_at": 25.0,
		"effects": [{"stat": "plant_pn", "mode": "add", "per_level": 0.10}]},
	{"id": "mug", "category": "bureau", "name": "Tasse fumante",
		"bonus": "Production +8 % par niveau",
		"quip": "Elle fume au bureau. Nul ne dit rien.",
		"desc": "Tout l'immeuble sent le café : les étages produisent 8 % de plus par niveau.",
		"max_level": 4, "cost_base": 200.0, "cost_r": 3.0, "unlock_at": 100.0,
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.08}]},
	{"id": "chat", "category": "bureau", "name": "Permis de caresser",
		"bonus": ["Récompense des âmes +5 % par niveau", "Caresser le chat rapporte des Éclats d'Éther"],
		"desc": "Chaque âme servie à la main rapporte 5 % de plus par niveau. Caresser le chat de l'horloge rapporte des Éclats d'Éther.",
		"max_level": 3, "cost_base": 3000.0, "cost_r": 5.5, "unlock_at": 700.0,
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.05}]},
	{"id": "colle_rapide", "category": "atelier", "name": "Colle à prise rapide",
		"bonus": "Vitesse de réparation +20 % par niveau",
		"quip": "À peine dit « ça tient », ça tient.",
		"desc": "Les réparations de l'Atelier vont 20 % plus vite par niveau : l'objet et l'âme repartent plus tôt.",
		"max_level": 5, "cost_base": 5000.0, "cost_r": 3.8, "unlock_at": 2500.0,
		"effects": [{"stat": "repair_speed_mult", "mode": "mul", "per_level": 1.2}]},
	{"id": "colle_econome", "category": "atelier", "name": "Colle diluée",
		"bonus": "Coût de la colle −12 % par niveau",
		"quip": "Un peu d'eau, beaucoup de foi.",
		"desc": "La colle consomme 12 % de Poussière de nostalgie en moins par niveau.",
		"max_level": 4, "cost_base": 8000.0, "cost_r": 4.0, "unlock_at": 3500.0,
		"effects": [{"stat": "repair_cost_mult", "mode": "mul", "per_level": 0.88}]},
	{"id": "stagiaire_assembleur", "category": "atelier", "name": "Stagiaire assembleur",
		"bonus": "Un fragment en 12 s, puis 7 s, puis 3,5 s",
		"quip": "Il commence toujours par les bords.",
		"desc": "Pose seul les fragments d'un objet brisé : un toutes les 12 s, puis 7 s, puis 3,5 s. Il attend d'avoir assez de Poussière de nostalgie.",
		"max_level": 3, "cost_base": 20000.0, "cost_r": 7.0, "unlock_at": 5000.0,
		"effects": [{"stat": "auto_assemble", "mode": "add", "per_level": 1.0}]},
]


static func by_id(id: String) -> Dictionary:
	for e: Dictionary in ITEMS:
		if e["id"] == id:
			return e
	return {}


## Les lignes du bonus d'une amélioration (`bonus` : une ligne, ou une liste de lignes) ; vide s'il n'y en a pas.
static func bonus_lines(e: Dictionary) -> PackedStringArray:
	var b: Variant = e.get("bonus", "")
	if b is Array:
		return PackedStringArray(b)
	return PackedStringArray([String(b)]) if String(b) != "" else PackedStringArray()
