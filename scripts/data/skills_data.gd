class_name SkillsData
extends RefCounted
## Arbre de compétences : 4 branches, nœuds placés sur une grille (col 0..2, row 0..4).
## Coût en PN du prochain niveau : cost_base × cost_r ^ niveau_actuel.
## `floor` (facultatif) : indice de l'étage (Game.F_*) dont la compétence a besoin ; elle reste verrouillée tant qu'il
## n'est pas acheté.
## `bonus` (11 déc. 2026) : ce que donne la compétence, en une ligne courte lisible d'un coup d'œil, écrite en rouge
## (bulle de la case, fiche du bas) avant `desc`. Les chiffres sont ceux des effets (dev/ui_test).
## `quip` (12 déc. 2026, facultatif) : la petite phrase du bureau sous le bonus, dans la bulle de la case (Ui.quip_of,
## réglage Ui.tip_quip) ; une seule ligne, 45 caractères au plus (dev/text_fit_test). La fiche du bas garde `desc` :
## la phrase ne la redit pas.

const BRANCHES := [
	{"name": "Logistique & Automatisation", "desc": "Moins tu en fais, mieux ça tourne : le courrier arrive, la poussière se recycle, les âmes patientent."},
	{"name": "Bureaucratie & Archivage", "desc": "La paperasse au service du rendement : des étages qui produisent plus, surtout la nuit."},
	{"name": "Empathie & Restauration", "desc": "L'art de recoller sans se ruiner, et de voir repartir chaque âme un peu plus contente."},
	{"name": "Branche cachée", "desc": "Un guichet que personne n'a jamais vu ouvert. Il rapporte gros, à qui ne pose pas trop de questions."},
]

const NODES := [
	# --- Branche 0 : Logistique & Automatisation ---
	{"id": "scanner_aura", "branch": 0, "name": "Scanners d'Aura",
		"bonus": "Indice précis offert : +10 % par niveau",
		"quip": "Pas besoin d'enlever ses chaussures.",
		"desc": "L'âme donne d'elle-même son indice précis, sans y laisser de patience.",
		"max_level": 5, "cost_base": 5.0, "cost_r": 1.6, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "reveal_chance", "mode": "add", "per_level": 0.1}]},
	{"id": "salle_attente", "branch": 0, "name": "Salle d'Attente",
		"bonus": "+1 âme en salle d'attente par niveau",
		"quip": "Les magazines n'ont pas de date.",
		"desc": "Plus de monde parmi qui choisir.",
		"max_level": 2, "cost_base": 400.0, "cost_r": 3.0, "requires": ["scanner_aura"], "floor": 5, "pos": Vector2(0, 1),
		"effects": [{"stat": "waiting_slots", "mode": "add", "per_level": 1.0}]},
	{"id": "courrier_express", "branch": 0, "name": "Courrier Express",
		"bonus": "Fréquence des capsules +15 % par niveau",
		"quip": "Capsule lit plus vite. Pshhh.",
		"desc": "Les capsules de remerciement arrivent plus souvent. Le courrier part avant d'être écrit.",
		"max_level": 5, "cost_base": 60.0, "cost_r": 1.9, "requires": ["scanner_aura"], "floor": 3, "pos": Vector2(1, 1),
		"effects": [{"stat": "capsule_rate", "mode": "mul", "per_level": 1.15}]},
	{"id": "recyclage_poussiere", "branch": 0, "name": "Recyclage de Poussière",
		"bonus": "{pn} +0,25 par intrus retiré, par niveau",
		"quip": "Le balai est en reconversion.",
		"desc": "Chaque intrus retiré du tapis par le Tri Magnétique laisse un peu de Poussière de nostalgie. On ne balaie plus : on récolte.",
		"max_level": 5, "cost_base": 30.0, "cost_r": 1.9, "requires": ["scanner_aura"], "floor": 1, "pos": Vector2(2, 1),
		"effects": [{"stat": "recycle_pn", "mode": "add", "per_level": 0.25}]},
	{"id": "flux_tendu", "branch": 0, "name": "Flux Tendu",
		"bonus": "Âme non servie après 16 s : {pn} +1",
		"quip": "Elle repart, mais laisse un pourboire.",
		"desc": "Une âme non servie repart seule, et laisse un peu de Poussière de nostalgie.",
		"max_level": 1, "cost_base": 4000.0, "cost_r": 1.0, "requires": ["courrier_express", "recyclage_poussiere"], "pos": Vector2(1, 3),
		"effects": [{"stat": "grind_unclaimed", "mode": "add", "per_level": 1.0}]},

	# --- Branche 1 : Bureaucratie & Archivage ---
	{"id": "heures_sup", "branch": 1, "name": "Heures Supplémentaires",
		"bonus": "Production +20 % la nuit, par niveau",
		"quip": "Récupérables un jour férié. Il n'y en a pas.",
		"desc": "La nuit, vue par la fenêtre, les étages tournent encore. Le sourire reste en heures normales.",
		"max_level": 5, "cost_base": 8.0, "cost_r": 2.2, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "night_prod", "mode": "add", "per_level": 0.2}]},
	{"id": "registre_objets", "branch": 1, "name": "Registre des Objets Rendus",
		"bonus": "+0,5 % de production par objet rendu",
		"quip": "La gomme du Registre n'a jamais servi.",
		"desc": "Chaque objet différent déjà rendu au moins une fois compte. Le Registre coche, il ne juge pas.",
		"max_level": 1, "cost_base": 150.0, "cost_r": 1.0, "requires": ["heures_sup"], "pos": Vector2(1, 1),
		"effects": [{"stat": "returned_item_bonus", "mode": "add", "per_level": 0.005}]},
	{"id": "classement_alpha", "branch": 1, "name": "Classement Alphabétique",
		"bonus": "Production +10 % par niveau",
		"quip": "Le K fait appel.",
		"desc": "Tout est rangé de A à Z, sauf le K.",
		"max_level": 5, "cost_base": 50.0, "cost_r": 1.9, "requires": ["heures_sup"], "pos": Vector2(2, 1),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.10}]},
	{"id": "triplicata", "branch": 1, "name": "Formulaires en Triplicata",
		"bonus": "{pn} +10 % par niveau",
		"quip": "Le quatrième exemplaire est à l'étude.",
		"desc": "Le troisième exemplaire prend toujours la poussière.",
		"max_level": 4, "cost_base": 120.0, "cost_r": 2.0, "requires": ["classement_alpha"], "pos": Vector2(2, 2),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.1}]},
	{"id": "admin_tentaculaire", "branch": 1, "name": "Administration Tentaculaire",
		"bonus": "+7 % de production par autre étage",
		"quip": "Même l'ascenseur reçoit les notes.",
		"desc": "Chaque étage que tu possèdes donne un coup de main aux autres. Tout le monde se met en copie.",
		"max_level": 1, "cost_base": 6000.0, "cost_r": 1.0, "requires": ["registre_objets", "triplicata"], "pos": Vector2(1, 3),
		"effects": [{"stat": "all_floors_bonus", "mode": "add", "per_level": 0.07}]},

	# --- Branche 2 : Empathie & Restauration ---
	{"id": "mains_douces", "branch": 2, "name": "Mains Douces",
		"bonus": "Sans faux pas : {pn} +10 % par niveau",
		"quip": "L'Atelier sent la crème pour les mains.",
		"desc": "Une réparation dont tu as posé tous les fragments toi-même, sans faux pas, rapporte plus de Poussière.",
		"max_level": 5, "cost_base": 6.0, "cost_r": 1.9, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "clean_repair_bonus", "mode": "add", "per_level": 0.1}]},
	{"id": "aimant_souvenirs", "branch": 2, "name": "Aimant à Souvenirs Rares",
		"bonus": "Dossiers Prioritaires +26 % par niveau",
		"quip": "Honoré Vélin commande des chemises.",
		"desc": "Les Dossiers Prioritaires arrivent plus souvent : deux fois plus au niveau 3.",
		"max_level": 3, "cost_base": 50.0, "cost_r": 2.1, "requires": ["mains_douces"], "pos": Vector2(0, 1),
		"effects": [{"stat": "rare_soul_chance", "mode": "mul", "per_level": 1.259921}]},
	{"id": "ames_soeurs", "branch": 2, "name": "Âmes Sœurs",
		"bonus": "Plafond de l'Affinité +1 par niveau",
		"quip": "La déléguée a déjà réservé la salle.",
		"desc": "Le tampon « Affinité » monte plus haut. Le service fait les présentations, toi les témoins.",
		"max_level": 2, "cost_base": 500.0, "cost_r": 3.0, "requires": ["mains_douces"], "floor": 6, "pos": Vector2(1, 1),
		"effects": [{"stat": "chain_extra", "mode": "add", "per_level": 1.0}]},
	{"id": "gratitude", "branch": 2, "name": "Gratitude des Âmes",
		"bonus": "Valeur des capsules +50 % par niveau",
		"quip": "Certains mercis sont soulignés deux fois.",
		"desc": "Les capsules de remerciement rapportent plus. Certaines âmes y glissent un merci de plus.",
		"max_level": 5, "cost_base": 100.0, "cost_r": 1.9, "requires": ["mains_douces"], "floor": 3, "pos": Vector2(2, 1),
		"effects": [{"stat": "capsule_value", "mode": "add", "per_level": 0.5}]},
	{"id": "catharsis", "branch": 2, "name": "Catharsis",
		"bonus": "Objet réparé : production ×3 pendant 30 s",
		"quip": "Les stagiaires se mouchent sans nez.",
		"desc": "D'habitude, un objet réparé double la production pendant 20 s. L'Atelier fait la ola.",
		"max_level": 1, "cost_base": 5000.0, "cost_r": 1.0, "requires": ["gratitude", "aimant_souvenirs"], "pos": Vector2(1, 3),
		"effects": [{"stat": "catharsis", "mode": "add", "per_level": 1.0}]},

	# --- Branche 3 : cachée (le Numéro 404) ---
	{"id": "registre_oublie", "branch": 3, "name": "Registre Oublié",
		"bonus": "Production +25 % par niveau",
		"quip": "Personne n'y écrit. Il est à jour.",
		"desc": "Un registre sans date, tenu par on ne sait qui.",
		"max_level": 3, "cost_base": 800.0, "cost_r": 2.5, "requires": [], "pos": Vector2(0, 0),
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.25}]},
	{"id": "guichet_ferme", "branch": 3, "name": "Guichet Fermé",
		"bonus": "{tk} gagnés +15 % par niveau",
		"quip": "La pancarte dit « Fermé ». Elle exagère.",
		"desc": "Personne derrière la vitre, mais la lampe est allumée.",
		"max_level": 4, "cost_base": 1500.0, "cost_r": 2.5, "requires": ["registre_oublie"], "pos": Vector2(0, 1),
		"effects": [{"stat": "tk_gain_mult", "mode": "mul", "per_level": 1.15}]},
	{"id": "ligne_directe", "branch": 3, "name": "Ligne Directe",
		"bonus": "{pn} +20 % par niveau",
		"quip": "Le tiroir prend les messages.",
		"desc": "Un téléphone sonne dans un tiroir. Personne ne décroche, par politesse.",
		"max_level": 4, "cost_base": 1200.0, "cost_r": 2.4, "requires": ["registre_oublie"], "pos": Vector2(1, 1),
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.2}]},
	{"id": "cle_perdue", "branch": 3, "name": "Clé Perdue",
		"bonus": "Cours de la Bourse jamais sous ×1",
		"quip": "Rapportée deux fois aux objets trouvés.",
		"desc": "Elle ouvre un classeur qui n'existe pas.",
		"max_level": 1, "cost_base": 4000.0, "cost_r": 1.0, "requires": ["registre_oublie"], "floor": 5, "pos": Vector2(2, 1),
		"effects": [{"stat": "market_floor", "mode": "add", "per_level": 0.5}]},
	{"id": "numero_404", "branch": 3, "name": "Le Numéro 404",
		"bonus": "Production ×2 et {tk} ×1,3",
		"quip": "Introuvable. C'est son état normal.",
		"desc": "Le dossier qui n'existe pas existe quand même.",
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
