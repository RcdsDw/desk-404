class_name RulesData
extends RefCounted
## Règles du jeu modifiables avec les Sceaux d'Éternité (méta-prestige des Cycles Cosmiques).
## Elles survivent à toutes les réincarnations. Coût en SE pour le niveau n : ceil(cost_base * cost_r^n).
## Effets : même format que les compétences (stats du contrat). Deux règles sont codées dans Game :
## « fonds_de_commerce » (niveaux d'étages conservés) et « fanfare » (Éclats d'Éther de départ).

const RULES := [
	{
		"id": "fonds_de_commerce", "name": "Fonds de commerce",
		"desc": "Après une réincarnation, chaque étage garde 2 niveaux par niveau de cette règle. Les stagiaires gardent leur tabouret.",
		"max_level": 5, "cost_base": 1.0, "cost_r": 1.7, "effects": [],
	},
	{
		"id": "fanfare", "name": "Départ en fanfare",
		"desc": "Chaque nouvelle vie commence avec des Éclats d'Éther en caisse : 5 000 au niveau 1, dix fois plus à chaque niveau suivant.",
		"max_level": 5, "cost_base": 1.0, "cost_r": 1.8, "effects": [],
	},
	{
		"id": "ames_patientes", "name": "Âmes patientes",
		"desc": "Les âmes attendent 6 s de plus par niveau avant de s'agacer. On leur a mis des magazines.",
		"max_level": 5, "cost_base": 1.0, "cost_r": 1.6,
		"effects": [{"stat": "patience_grace", "mode": "add", "per_level": 6.0}],
	},
	{
		"id": "tampons_dores", "name": "Tampons dorés",
		"desc": "Les réincarnations rapportent 20 % de Tampons Karmiques de plus par niveau. La dorure est comprise.",
		"max_level": 5, "cost_base": 2.0, "cost_r": 1.9,
		"effects": [{"stat": "tk_gain_mult", "mode": "mul", "per_level": 1.2}],
	},
	{
		"id": "poussiere_abondante", "name": "Poussière abondante",
		"desc": "+25 % de Poussière de nostalgie gagnée par niveau. Le ménage est suspendu jusqu'à nouvel ordre.",
		"max_level": 5, "cost_base": 1.0, "cost_r": 1.7,
		"effects": [{"stat": "pn_gain_mult", "mode": "mul", "per_level": 1.25}],
	},
	{
		"id": "restauration_express", "name": "Colle à séchage rapide",
		"desc": "Les réparations de l'Atelier vont 30 % plus vite par niveau. Elle sèche avant qu'on ait fini la phrase.",
		"max_level": 5, "cost_base": 1.0, "cost_r": 1.7,
		"effects": [{"stat": "repair_speed_mult", "mode": "mul", "per_level": 1.3}],
	},
	{
		"id": "direction_eclairee", "name": "Direction éclairée",
		"desc": "La production de tout l'immeuble est multipliée par 1,5 par niveau. C'est toi, la Direction. Félicite-toi par écrit.",
		"max_level": 10, "cost_base": 3.0, "cost_r": 2.0,
		"effects": [{"stat": "prod_mult", "mode": "mul", "per_level": 1.5}],
	},
]


static func by_id(id: String) -> Dictionary:
	for r: Dictionary in RULES:
		if r["id"] == id:
			return r
	return {}
