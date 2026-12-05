class_name SkillsData
extends RefCounted
## Arbre de compétences : 4 branches, nœuds placés sur une grille (col 0..2, row 0..4).
## Coût en PN du prochain niveau : cost_base × cost_r ^ niveau_actuel.

const BRANCHES := [
	{"name": "Logistique & Automatisation", "desc": "Le travail se fait presque sans toi : âmes plus rapides, bras mécaniques, production en hausse."},
	{"name": "Bureaucratie & Archivage", "desc": "Le bureau rapporte même quand tu n'y es pas : gains hors-ligne, intérêts, production passive."},
	{"name": "Empathie & Restauration", "desc": "Réparer moins cher et plus vite, attirer les objets rares, mieux payer chaque âme."},
	{"name": "Branche cachée", "desc": "Un guichet que personne n'a jamais vu ouvert. De gros bonus, pour qui sait le trouver."},
]

const NODES := [
	# --- Branche 0 : Logistique & Automatisation ---
	{"id": "scanner_aura", "branch": 0, "name": "Scanners d'Aura",
		"desc": "Par niveau : +10 % de chances que l'âme donne seule son indice précis, sans te coûter de patience.",
		"max_level": 5, "cost_base": 5.0, "cost_r": 1.6, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "reveal_chance", "mode": "add", "per_level": 0.1}]},
	{"id": "tubes_pneu", "branch": 0, "name": "Tubes Pneumatiques",
		"desc": "Les âmes arrivent plus vite : 16 % d'attente en moins par niveau (moitié moins au niveau 4).",
		"max_level": 4, "cost_base": 20.0, "cost_r": 2.2, "requires": ["scanner_aura"], "pos": Vector2(0, 1),
		"effects": [{"stat": "spawn_delay_mult", "mode": "mul", "per_level": 0.840896}]},
	{"id": "bras_meca", "branch": 0, "name": "Bras Mécaniques",
		"desc": "Rend le Bras de saisie (acheté en Éclats d'Éther, onglet Améliorations) plus fiable à chaque niveau.",
		"max_level": 10, "cost_base": 25.0, "cost_r": 1.5, "requires": ["scanner_aura"], "pos": Vector2(1, 1),
		"effects": [{"stat": "auto_pick_level", "mode": "add", "per_level": 1.0}]},
	{"id": "courrier_express", "branch": 0, "name": "Courrier Express",
		"desc": "Production passive (Éclats d'Éther par seconde) +12 % par niveau.",
		"max_level": 5, "cost_base": 60.0, "cost_r": 1.9, "requires": ["bras_meca"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.12}]},
	{"id": "recyclage_poussiere", "branch": 0, "name": "Recyclage de Poussière",
		"desc": "+10 % de Poussière de nostalgie gagnée par niveau.",
		"max_level": 5, "cost_base": 80.0, "cost_r": 1.9, "requires": ["bras_meca"], "pos": Vector2(2, 2),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "flux_tendu", "branch": 0, "name": "Flux Tendu",
		"desc": "Une âme que tu ne sers pas au bout de 10 s est broyée : tu gagnes quand même un peu de Poussière de nostalgie.",
		"max_level": 1, "cost_base": 4000.0, "cost_r": 1.0, "requires": ["tubes_pneu", "recyclage_poussiere"], "pos": Vector2(1, 3),
		"effects": [{"stat": "grind_unclaimed", "mode": "add", "per_level": 1.0}]},

	# --- Branche 1 : Bureaucratie & Archivage ---
	{"id": "heures_sup", "branch": 1, "name": "Heures Supplémentaires",
		"desc": "Fenêtre fermée, tu gagnes +5 points d'Éclats par niveau (20 % au départ, jusqu'à 120 % au niveau 20).",
		"max_level": 20, "cost_base": 8.0, "cost_r": 1.3, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "offline_eff", "mode": "add", "per_level": 0.05}]},
	{"id": "double_tampon", "branch": 1, "name": "Double Tamponnage",
		"desc": "+5 % de chances par niveau qu'une âme compte double pour les Tampons Karmiques (réincarnation).",
		"max_level": 3, "cost_base": 60.0, "cost_r": 2.0, "requires": ["heures_sup"], "pos": Vector2(0, 1),
		"effects": [{"stat": "double_stamp_chance", "mode": "add", "per_level": 0.05}]},
	{"id": "interets_composes", "branch": 1, "name": "Intérêts Composés",
		"desc": "+1 % de production par niveau pour chaque minute sans dépenser d'Éclats d'Éther (plafond : +100 %).",
		"max_level": 10, "cost_base": 40.0, "cost_r": 1.5, "requires": ["heures_sup"], "pos": Vector2(1, 1),
		"effects": [{"stat": "compound_rate", "mode": "add", "per_level": 0.01}]},
	{"id": "classement_alpha", "branch": 1, "name": "Classement Alphabétique",
		"desc": "Production passive (Éclats d'Éther par seconde) +12 % par niveau.",
		"max_level": 5, "cost_base": 50.0, "cost_r": 1.9, "requires": ["heures_sup"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.12}]},
	{"id": "triplicata", "branch": 1, "name": "Formulaires en Triplicata",
		"desc": "+10 % de Poussière de nostalgie gagnée par niveau.",
		"max_level": 4, "cost_base": 120.0, "cost_r": 2.0, "requires": ["interets_composes"], "pos": Vector2(2, 2),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "admin_tentaculaire", "branch": 1, "name": "Administration Tentaculaire",
		"desc": "Chaque étage produit +10 % pour chaque AUTRE étage que tu as acheté.",
		"max_level": 1, "cost_base": 6000.0, "cost_r": 1.0, "requires": ["interets_composes", "double_tampon"], "pos": Vector2(1, 3),
		"effects": [{"stat": "all_floors_bonus", "mode": "add", "per_level": 0.10}]},

	# --- Branche 2 : Empathie & Restauration ---
	{"id": "colle_astrale", "branch": 2, "name": "Colle Astrale",
		"desc": "La colle coûte 8 % de Poussière de nostalgie en moins par niveau (30 % de moins au niveau 4).",
		"max_level": 4, "cost_base": 6.0, "cost_r": 1.8, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "repair_cost_mult", "mode": "mul", "per_level": 0.914691}]},
	{"id": "aimant_souvenirs", "branch": 2, "name": "Aimant à Souvenirs Rares",
		"desc": "Les Dossiers Prioritaires arrivent plus souvent : +26 % par niveau (deux fois plus au niveau 3).",
		"max_level": 3, "cost_base": 50.0, "cost_r": 2.1, "requires": ["colle_astrale"], "pos": Vector2(0, 1),
		"effects": [{"stat": "rare_soul_chance", "mode": "mul", "per_level": 1.259921}]},
	{"id": "rythme_tampon", "branch": 2, "name": "Rythme du Tampon",
		"desc": "Le combo (âmes servies d'affilée) peut monter 1 cran plus haut par niveau.",
		"max_level": 3, "cost_base": 40.0, "cost_r": 2.2, "requires": ["colle_astrale"], "pos": Vector2(1, 1),
		"effects": [{"stat": "combo_max", "mode": "add", "per_level": 1.0}]},
	{"id": "mains_douces", "branch": 2, "name": "Mains Douces",
		"desc": "Les réparations de l'Atelier vont 15 % plus vite par niveau.",
		"max_level": 5, "cost_base": 45.0, "cost_r": 1.8, "requires": ["colle_astrale"], "pos": Vector2(2, 1),
		"effects": [{"stat": "repair_speed_mult", "mode": "mul", "per_level": 1.15}]},
	{"id": "gratitude", "branch": 2, "name": "Gratitude des Âmes",
		"desc": "Chaque âme servie à la main rapporte 10 % de plus par niveau.",
		"max_level": 5, "cost_base": 100.0, "cost_r": 1.9, "requires": ["rythme_tampon"], "pos": Vector2(1, 2),
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "catharsis", "branch": 2, "name": "Catharsis",
		"desc": "Chaque objet réparé triple ta production d'Éclats pendant 30 s.",
		"max_level": 1, "cost_base": 5000.0, "cost_r": 1.0, "requires": ["gratitude", "aimant_souvenirs"], "pos": Vector2(1, 3),
		"effects": [{"stat": "catharsis", "mode": "add", "per_level": 1.0}]},

	# --- Branche 3 : cachée (le Numéro 404) ---
	{"id": "registre_oublie", "branch": 3, "name": "Registre Oublié",
		"desc": "Un registre sans date. Production passive ×1,25 par niveau.",
		"max_level": 3, "cost_base": 800.0, "cost_r": 2.5, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.25}]},
	{"id": "guichet_ferme", "branch": 3, "name": "Guichet Fermé",
		"desc": "Personne ne répond, mais le tampon est posé : +15 % de Tampons Karmiques (réincarnation) par niveau.",
		"max_level": 4, "cost_base": 1500.0, "cost_r": 2.5, "requires": ["registre_oublie"], "pos": Vector2(0, 1),
		"effects": [{"stat": "tk_gain_mult", "mode": "mul", "per_level": 1.15}]},
	{"id": "ligne_directe", "branch": 3, "name": "Ligne Directe",
		"desc": "Un téléphone sonne dans un tiroir. +20 % de Poussière de nostalgie par niveau.",
		"max_level": 4, "cost_base": 1200.0, "cost_r": 2.4, "requires": ["registre_oublie"], "pos": Vector2(1, 1),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.2}]},
	{"id": "cle_perdue", "branch": 3, "name": "Clé Perdue",
		"desc": "Elle ouvre un classeur qui n'existe pas. Production passive ×1,5 par niveau.",
		"max_level": 3, "cost_base": 4000.0, "cost_r": 3.0, "requires": ["registre_oublie"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.5}]},
	{"id": "numero_404", "branch": 3, "name": "Le Numéro 404",
		"desc": "Le dossier qui n'existe pas existe quand même. Production ×2 et Tampons Karmiques ×1,3.",
		"max_level": 1, "cost_base": 25000.0, "cost_r": 1.0, "requires": ["ligne_directe", "guichet_ferme"], "pos": Vector2(1, 2),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 2.0}, {"stat": "tk_gain_mult", "mode": "mul", "per_level": 1.3}]},
]

static var _index: Dictionary = {}


static func by_id(id: String) -> Dictionary:
	if _index.is_empty():
		for n: Dictionary in NODES:
			_index[n["id"]] = n
	return _index.get(id, {})


static func nodes_of_branch(b: int) -> Array:
	var out: Array = []
	for n: Dictionary in NODES:
		if int(n["branch"]) == b:
			out.append(n)
	return out
