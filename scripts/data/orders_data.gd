class_name OrdersData
extends RefCounted
## Les commandes du Directeur (point 8 c des murs de progression, décision de l'utilisateur du 11 déc. 2026).
##
## De temps en temps, la Direction envoie par tube une commande à remplir À LA MAIN : le bras mécanique, la pince et
## les stagiaires ne la font pas avancer. Une seule à la fois, un objectif à taille humaine, aucune heure limite (on freine
## par objectifs, jamais par délai) ; la prime tombe dès que c'est fait. La logique est dans `DirectorOrders`, la fiche
## épinglée au classeur dans `DirectorOrder`.
##
## Chaque sorte de commande :
##   kind    identifiant (sauvegardé)
##   goal    [au début, plus tard] : l'objectif grandit un peu avec les commandes honorées (`DirectorOrders.goal_for`)
##   unit    ce qu'on compte, sous le nombre de la fiche (« 12 / 40 âmes ») ; "" : rien
##   label   le titre court de la fiche ({emo} : le nom de l'émotion demandée)
##   rule    la consigne complète, pour l'infobulle ({n} : l'objectif, {emo} : l'émotion)
##   pay     "ee" (secondes de production, `secs` par unité + un fond de base), "pn" (`pn_repairs` réparations moyennes
##           par unité) ou "tk_or_ee" (Tampons Karmiques après la première réincarnation, sinon des Éclats)
##   notes   la note de service à l'arrivée (voix de la Direction : tournures impersonnelles, jamais de « je »), la prime
##           est ajoutée à la fin (« Prime : {ee} 1,2 M. ») ; {n} et {emo} comme `rule`
## Les conditions (étage acheté, nuit…) sont dans `DirectorOrders.eligible`.

const KINDS := [
	{"kind": "sans_faute", "goal": [40, 80], "unit": "âmes", "label": "Sans erreur", "pay": "ee", "secs": 4.0,
		"rule": "servir à la main {n} âmes sans une erreur",
		"notes": [
			"Commande : {n} âmes servies à la main, sans erreur. Une âme servie avec une erreur ne compte pas. Elle n'est pas reprochée non plus.",
			"Il est demandé {n} services impeccables, à la main. Le bras mécanique est prié de regarder. Et de prendre des notes.",
		]},
	{"kind": "emotion", "goal": [25, 50], "unit": "âmes", "label": "{emo}", "pay": "ee", "secs": 8.0,
		"rule": "servir à la main {n} âmes {de_emo}",
		"notes": [
			"Le stock {de_emo} est bas. Il est commandé {n} âmes {de_emo}, servies à la main. Le bras n'est pas habilité à ressentir.",
			"Commande : {n} âmes {de_emo}, servies à la main. Pourquoi celles-là ? La question a été posée. Elle a été classée.",
		]},
	{"kind": "rythme", "goal": [30, 60], "unit": "âmes", "label": "Rythme ×3", "pay": "ee", "secs": 5.0,
		"rule": "servir à la main {n} âmes au Rythme ×3 ou plus",
		"notes": [
			"Il est demandé {n} âmes servies à la main, au Rythme ×3 ou plus. La Direction apprécie la cadence. Son thé aussi : il refroidit au bon rythme.",
			"La cadence du guichet est observée. {n} âmes servies à la main au Rythme ×3 ou plus seraient bien vues. Être bien vu n'est pas rien, ici.",
		]},
	{"kind": "affinite", "goal": [20, 40], "unit": "âmes", "label": "Affinité", "pay": "ee", "secs": 8.0,
		"rule": "servir à la main {n} âmes sous le tampon d'Affinité",
		"notes": [
			"Commande : {n} âmes servies à la main sous le tampon d'Affinité. Une Joie puis un Espoir, par exemple. La Direction trouve ça joli. Elle ne le dira pas.",
			"Les âmes qui vont bien ensemble passent mieux ensemble. Il en est demandé {n}, servies à la main, sous le tampon d'Affinité.",
		]},
	{"kind": "bourse", "goal": [25, 50], "unit": "âmes", "label": "Cours > ×1", "pay": "ee", "secs": 7.0,
		"rule": "servir à la main {n} âmes quand leur cours dépasse ×1 au tableau de la Bourse",
		"notes": [
			"Commande : {n} âmes servies à la main quand leur cours dépasse ×1 au tableau. Acheter bas, servir haut. La Direction a lu un livre.",
			"La Bourse des émotions est d'humeur. Il est demandé {n} âmes servies à la main quand leur cours dépasse ×1. Les autres attendront. Elles savent faire.",
		]},
	{"kind": "nuit", "goal": [8, 15], "unit": "âmes", "label": "De nuit", "pay": "ee", "secs": 25.0,
		"rule": "servir à la main {n} âmes de nuit : hibou, chauve-souris, raton ou hérisson",
		"notes": [
			"Les âmes de nuit se plaignent d'être servies par le bras. Il en est demandé {n}, à la main : hibou, chauve-souris, raton ou hérisson.",
			"Commande de nuit : {n} âmes nocturnes servies à la main. Hibou, chauve-souris, raton, hérisson. Ils passent surtout la nuit. Par habitude.",
		]},
	{"kind": "papillon", "goal": [1, 1], "unit": "", "label": "Papillon", "pay": "ee", "secs": 240.0,
		"rule": "raccompagner le papillon de nuit de la lampe jusqu'à la fenêtre",
		"notes": [
			"Le papillon de nuit tourne autour de la lampe. Il est demandé de le raccompagner jusqu'à la fenêtre. Avec tact : il croit que la lampe l'aime.",
			"Un papillon de nuit a été signalé autour de la lampe, sans badge. Il est prié de sortir par la fenêtre. Un accompagnement est demandé.",
		]},
	{"kind": "capsules", "goal": [3, 3], "unit": "ouvertes", "label": "Capsules", "pay": "ee", "secs": 80.0,
		"rule": "ouvrir {n} capsules de remerciement tombées sur le guichet",
		"notes": [
			"Les capsules de remerciement s'entassent au tri postal. Il est demandé d'en ouvrir {n}. Un merci qu'on n'ouvre pas finit par se vexer.",
			"Commande : {n} capsules ouvertes. Les âmes y glissent des mercis. La Direction en reçoit peu. Elle se renseigne.",
		]},
	{"kind": "reparation", "goal": [6, 12], "unit": "propres", "label": "Réparations", "pay": "pn", "pn_repairs": 1.5,
		"rule": "réparer {n} objets proprement : chaque fragment posé à la main, sans faux pas",
		"notes": [
			"L'Atelier signale des recollages au petit bonheur. Il est demandé {n} réparations propres : chaque fragment posé à la main, sans faux pas.",
			"Commande : {n} objets réparés à la main, sans un fragment de travers. Le stagiaire assembleur est prié de garder les mains dans les poches.",
		]},
	{"kind": "formulaires", "goal": [2, 2], "unit": "piles", "label": "Formulaires", "pay": "tk_or_ee", "secs": 150.0,
		"rule": "tamponner {n} piles de formulaires avec soin, au Bureau de la Direction",
		"notes": [
			"Deux piles de formulaires attendent au Bureau de la Direction. Elles sont à tamponner avec soin. Le tampon a été nettoyé pour l'occasion.",
			"Commande : deux piles de formulaires tamponnées droit. Les formulaires tamponnés de travers sont acceptés. Mais ils le savent.",
		]},
	{"kind": "fiche", "goal": [2, 2], "unit": "fiches", "label": "Archives", "pay": "pn", "pn_repairs": 4.0,
		"rule": "retrouver {n} fiches égarées dans les tiroirs des Archives",
		"notes": [
			"Deux fiches se sont égarées aux Archives. Il est demandé de les retrouver. Elles ne sont pas perdues : elles réfléchissent.",
			"Commande : retrouver deux fiches égarées dans les tiroirs des Archives. Les tiroirs ont été prévenus. Ils font comme si de rien n'était.",
		]},
]

## La toute première commande (dès que les tubes marchent) : toujours « sans erreur », avec cette note-là.
const FIRST_KIND := "sans_faute"
const FIRST_NOTE := "Les tubes marchent : première commande. {n} âmes servies à la main, sans erreur. Rien ne presse : elle attend, épinglée au classeur."

const SENDER := "La Direction"
const SENDER_DIRECTOR := "Vous"    # après la fin « Directeur », c'est toi qui écris les notes de la Direction


static func by_kind(kind: String) -> Dictionary:
	for k: Dictionary in KINDS:
		if String(k["kind"]) == kind:
			return k
	return {}


## Remplit {n}, {emo} (« Espoir ») et {de_emo} (« d'Espoir », « de Joie ») ; les jetons de monnaie {ee} {pn} {tk} restent
## pour `CurrencyIcons`.
static func fill(s: String, goal: int, emotion: int) -> String:
	var emo := String(ItemsData.EMOTIONS[emotion]["name"]) if emotion >= 0 and emotion < ItemsData.EMOTIONS.size() else ""
	var de_emo := ("d'" if emo.begins_with("E") or emo.begins_with("É") else "de ") + emo
	return s.replace("{n}", str(goal)).replace("{de_emo}", de_emo).replace("{emo}", emo)
