class_name SkillsData
extends RefCounted
## Arbre de compétences : 4 branches, nœuds placés sur une grille (col 0..2, row 0..4).
## Coût en PN du prochain niveau : cost_base × cost_r ^ niveau_actuel.

const BRANCHES := [
	{"name": "Logistique & Automatisation", "desc": "Moins tu en fais, mieux ça tourne : les âmes arrivent plus vite et le bras travaille pour toi."},
	{"name": "Bureaucratie & Archivage", "desc": "La paperasse au service du rendement : des âmes mieux payées et des étages qui produisent plus."},
	{"name": "Empathie & Restauration", "desc": "L'art de recoller sans se ruiner, et de voir repartir chaque âme un peu plus contente."},
	{"name": "Branche cachée", "desc": "Un guichet que personne n'a jamais vu ouvert. Il rapporte gros, à qui ne pose pas trop de questions."},
]

const NODES := [
	# --- Branche 0 : Logistique & Automatisation ---
	{"id": "scanner_aura", "branch": 0, "name": "Scanners d'Aura",
		"desc": "+10 % de chances par niveau que l'âme donne d'elle-même son indice précis, sans y laisser de patience.",
		"max_level": 5, "cost_base": 5.0, "cost_r": 1.6, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "reveal_chance", "mode": "add", "per_level": 0.1}]},
	{"id": "tubes_pneu", "branch": 0, "name": "Tubes Pneumatiques",
		"desc": "Les âmes arrivent plus vite : 16 % d'attente en moins par niveau, moitié moins au niveau 4. Capsule appuie sur le champignon.",
		"max_level": 4, "cost_base": 20.0, "cost_r": 2.2, "requires": ["scanner_aura"], "pos": Vector2(0, 1),
		"effects": [{"stat": "spawn_delay_mult", "mode": "mul", "per_level": 0.840896}]},
	{"id": "bras_meca", "branch": 0, "name": "Bras Mécaniques",
		"desc": "Le Bras de saisie des Améliorations attrape plus sûrement à chaque niveau. Il faut d'abord l'avoir acheté.",
		"max_level": 10, "cost_base": 25.0, "cost_r": 1.5, "requires": ["scanner_aura"], "pos": Vector2(1, 1),
		"effects": [{"stat": "auto_pick_level", "mode": "add", "per_level": 1.0}]},
	{"id": "courrier_express", "branch": 0, "name": "Courrier Express",
		"desc": "Les étages produisent 10 % d'Éclats d'Éther de plus par niveau. Le courrier part avant d'être écrit.",
		"max_level": 5, "cost_base": 60.0, "cost_r": 1.9, "requires": ["bras_meca"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.10}]},
	{"id": "recyclage_poussiere", "branch": 0, "name": "Recyclage de Poussière",
		"desc": "+10 % de Poussière de nostalgie gagnée par niveau. Ici, on ne passe plus le balai : on récolte.",
		"max_level": 5, "cost_base": 80.0, "cost_r": 1.9, "requires": ["bras_meca"], "pos": Vector2(2, 2),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "flux_tendu", "branch": 0, "name": "Flux Tendu",
		"desc": "Une âme non servie repart seule après 16 s, plus le temps gagné par la chaise, et laisse un peu de Poussière de nostalgie.",
		"max_level": 1, "cost_base": 4000.0, "cost_r": 1.0, "requires": ["tubes_pneu", "recyclage_poussiere"], "pos": Vector2(1, 3),
		"effects": [{"stat": "grind_unclaimed", "mode": "add", "per_level": 1.0}]},

	# --- Branche 1 : Bureaucratie & Archivage ---
	{"id": "heures_sup", "branch": 1, "name": "Heures Supplémentaires",
		"desc": "Chaque âme servie à la main rapporte 2 % de plus par niveau. Les heures sont supplémentaires, le sourire aussi.",
		"max_level": 20, "cost_base": 8.0, "cost_r": 1.3, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.02}]},
	{"id": "double_tampon", "branch": 1, "name": "Double Tamponnage",
		"desc": "+5 % de chances par niveau qu'une âme compte double dans le calcul des Tampons Karmiques, à la réincarnation.",
		"max_level": 3, "cost_base": 60.0, "cost_r": 2.0, "requires": ["heures_sup"], "pos": Vector2(0, 1),
		"effects": [{"stat": "double_stamp_chance", "mode": "add", "per_level": 0.05}]},
	{"id": "interets_composes", "branch": 1, "name": "Intérêts Composés",
		"desc": "+1 % de production par niveau pour chaque minute passée sans dépenser d'Éclats d'Éther, jusqu'à +100 %.",
		"max_level": 10, "cost_base": 40.0, "cost_r": 1.5, "requires": ["heures_sup"], "pos": Vector2(1, 1),
		"effects": [{"stat": "compound_rate", "mode": "add", "per_level": 0.01}]},
	{"id": "classement_alpha", "branch": 1, "name": "Classement Alphabétique",
		"desc": "Les étages produisent 10 % d'Éclats d'Éther de plus par niveau. Tout est rangé de A à Z, sauf le K.",
		"max_level": 5, "cost_base": 50.0, "cost_r": 1.9, "requires": ["heures_sup"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.10}]},
	{"id": "triplicata", "branch": 1, "name": "Formulaires en Triplicata",
		"desc": "+10 % de Poussière de nostalgie gagnée par niveau. Le troisième exemplaire prend toujours la poussière.",
		"max_level": 4, "cost_base": 120.0, "cost_r": 2.0, "requires": ["interets_composes"], "pos": Vector2(2, 2),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "admin_tentaculaire", "branch": 1, "name": "Administration Tentaculaire",
		"desc": "Chaque étage produit 7 % de plus pour chaque autre étage que tu possèdes. Tout le monde se met en copie.",
		"max_level": 1, "cost_base": 6000.0, "cost_r": 1.0, "requires": ["interets_composes", "double_tampon"], "pos": Vector2(1, 3),
		"effects": [{"stat": "all_floors_bonus", "mode": "add", "per_level": 0.07}]},

	# --- Branche 2 : Empathie & Restauration ---
	{"id": "colle_astrale", "branch": 2, "name": "Colle Astrale",
		"desc": "La colle coûte 8 % de Poussière de nostalgie en moins par niveau, soit 30 % de moins au niveau 4.",
		"max_level": 4, "cost_base": 6.0, "cost_r": 1.8, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "repair_cost_mult", "mode": "mul", "per_level": 0.914691}]},
	{"id": "aimant_souvenirs", "branch": 2, "name": "Aimant à Souvenirs Rares",
		"desc": "Les Dossiers Prioritaires arrivent plus souvent : +26 % par niveau, deux fois plus au niveau 3.",
		"max_level": 3, "cost_base": 50.0, "cost_r": 2.1, "requires": ["colle_astrale"], "pos": Vector2(0, 1),
		"effects": [{"stat": "rare_soul_chance", "mode": "mul", "per_level": 1.259921}]},
	{"id": "rythme_tampon", "branch": 2, "name": "Rythme du Tampon",
		"desc": "Le tampon « Rythme », celui des âmes servies coup sur coup, peut monter d'un cran de plus par niveau.",
		"max_level": 2, "cost_base": 40.0, "cost_r": 2.2, "requires": ["colle_astrale"], "pos": Vector2(1, 1),
		"effects": [{"stat": "combo_max", "mode": "add", "per_level": 1.0}]},
	{"id": "mains_douces", "branch": 2, "name": "Mains Douces",
		"desc": "Les réparations de l'Atelier vont 15 % plus vite par niveau. Les stagiaires soufflent sur la colle, à tour de rôle.",
		"max_level": 5, "cost_base": 45.0, "cost_r": 1.8, "requires": ["colle_astrale"], "pos": Vector2(2, 1),
		"effects": [{"stat": "repair_speed_mult", "mode": "mul", "per_level": 1.15}]},
	{"id": "gratitude", "branch": 2, "name": "Gratitude des Âmes",
		"desc": "Chaque âme servie à la main rapporte 10 % de plus par niveau. Certaines glissent un merci en pourboire.",
		"max_level": 5, "cost_base": 100.0, "cost_r": 1.9, "requires": ["rythme_tampon"], "pos": Vector2(1, 2),
		"effects": [{"stat": "reward_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "catharsis", "branch": 2, "name": "Catharsis",
		"desc": "Chaque objet réparé triple la production pendant 30 s, au lieu de la doubler pendant 20 s. L'Atelier fait la ola.",
		"max_level": 1, "cost_base": 5000.0, "cost_r": 1.0, "requires": ["gratitude", "aimant_souvenirs"], "pos": Vector2(1, 3),
		"effects": [{"stat": "catharsis", "mode": "add", "per_level": 1.0}]},

	# --- Branche 3 : cachée (le Numéro 404) ---
	{"id": "registre_oublie", "branch": 3, "name": "Registre Oublié",
		"desc": "Un registre sans date, tenu par on ne sait qui. La production des étages est multipliée par 1,25 par niveau.",
		"max_level": 3, "cost_base": 800.0, "cost_r": 2.5, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.25}]},
	{"id": "guichet_ferme", "branch": 3, "name": "Guichet Fermé",
		"desc": "Personne derrière la vitre, mais la lampe est allumée : +15 % de Tampons Karmiques à chaque réincarnation, par niveau.",
		"max_level": 4, "cost_base": 1500.0, "cost_r": 2.5, "requires": ["registre_oublie"], "pos": Vector2(0, 1),
		"effects": [{"stat": "tk_gain_mult", "mode": "mul", "per_level": 1.15}]},
	{"id": "ligne_directe", "branch": 3, "name": "Ligne Directe",
		"desc": "Un téléphone sonne dans un tiroir. Personne ne décroche, par politesse. +20 % de Poussière de nostalgie par niveau.",
		"max_level": 4, "cost_base": 1200.0, "cost_r": 2.4, "requires": ["registre_oublie"], "pos": Vector2(1, 1),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.2}]},
	{"id": "cle_perdue", "branch": 3, "name": "Clé Perdue",
		"desc": "Elle ouvre un classeur qui n'existe pas. Il est très bien rangé. La production des étages est multipliée par 1,5 par niveau.",
		"max_level": 3, "cost_base": 4000.0, "cost_r": 3.0, "requires": ["registre_oublie"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.5}]},
	{"id": "numero_404", "branch": 3, "name": "Le Numéro 404",
		"desc": "Le dossier qui n'existe pas existe quand même. La production est doublée et les Tampons Karmiques multipliés par 1,3.",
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
