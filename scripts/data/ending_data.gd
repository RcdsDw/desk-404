class_name EndingData
extends RefCounted
## Fin du jeu : la révélation du coffre, le choix, les deux épilogues, le générique.
## Une ligne = une ligne tapée à la machine à écrire (≤ 140 car.). Voir docs/NARRATION.md §5 et §6.

const SCENES := [
	{
		"title": "Le coffre s'allume",
		"lines": [
			"Le coffre du Directeur n'a jamais fait de bruit. Ce soir, il fait celui d'un frigo qui se souvient.",
			"Au fond, la lampe clignote trois fois. Puis elle reste allumée, comme si elle avait eu un doute.",
			"Derrière toi, une porte grince. Tu connais ce grincement. Tu ne sais pas d'où.",
			"L'horloge murale indique 4h04. Elle est fidèle à son poste, ce qui est rare ici.",
		],
	},
	{
		"title": "Le Directeur",
		"lines": [
			"Monsieur Quint entre sans frapper. Son chapeau est dans sa main. Il le tient comme on tient un billet.",
			"Pas de « il a été décidé ». Pas de « conformément ». Il dit : « Bonsoir. »",
			"Sa tasse est restée sur le bureau. Elle refroidit au bon rythme. Ce soir, elle est en avance.",
			"« Je vous dois une explication. J'aurais préféré vous devoir de l'argent. »",
		],
	},
	{
		"title": "Le dossier du personnel",
		"lines": [
			"Papier gris, trombone rouillé. Sur l'étiquette : « PERSONNEL — NE PAS CONSERVER ». Quelqu'un a ajouté « tant pis ».",
			"« Tache, Félix. 67 ans. Veilleur de nuit. Employé n° 404. »",
			"Une photo agrafée de travers : un homme, un thermos, une lampe de poche. Il sourit au photographe comme à un collègue.",
			"Mention « Anonyme » : faute de frappe de l'agence. Il n'a jamais demandé la correction.",
			"Félix. Tu le dis tout bas. Il va.",
		],
	},
	{
		"title": "4h04",
		"lines": [
			"Grand Magasin Delorme. Escalier de service. Au troisième palier, une ampoule grillée.",
			"Tu l'as changée toi-même. Personne ne te l'avait demandé.",
			"Un malaise, sans bruit. L'ampoule neuve, elle, fonctionnait.",
			"Retrouvé à six heures. Le collègue du matin a éteint l'escalier avant d'appeler. Par habitude.",
		],
	},
	{
		"title": "Le guichet fermé",
		"lines": [
			"4h04, encore. Un sous-sol. Un guichet, store baissé. Personne.",
			"Tu as cherché l'interrupteur. Ça t'a occupé les mains.",
			"Tu as allumé la petite lampe, la verte. Elle a tenu.",
			"Quelqu'un arriverait bien, en retard, dans le noir. Tu n'as plus voulu l'éteindre.",
		],
	},
	{
		"title": "La signature",
		"lines": [
			"Derrière le guichet, une porte entrouverte. Tu l'as regardée un moment.",
			"Le stage à durée indéterminée tenait sur une page. Tu as signé en bas, à gauche, là où l'on signe.",
			"« Le personnel ne conserve pas de vie. Cela nuit au rendement. » Tu as signé cette ligne aussi.",
			"On ne peut pas veiller si l'on sait qui l'on attend.",
			"Tu savais. Tu as signé quand même.",
		],
	},
	{
		"title": "Le mot de Félicie",
		"lines": [
			"Le Directeur sort une enveloppe pliée en quatre. Il la pose sur le bureau sans la lâcher tout de suite.",
			"Déposée au guichet un jeudi, à 14h12. Jamais remise.",
			"« Félix. Merci d'avoir veillé. Je ne suis pas en retard, je suis passée avant. »",
			"L'écriture penche vers la droite. Elle écrivait toujours en courant.",
			"Dans le coffre, le tampon : RETARD EXCUSÉ. Il n'a jamais été en réparation.",
			"Tu tamponnes le coin du mot. Un bruit sec, minuscule. Le papier ne bouge pas.",
		],
	},
	{
		"title": "La seconde lampe",
		"lines": [
			"Au fond du coffre, à côté de la tienne, une autre lampe de poche. Même modèle. Même usure sous le pouce.",
			"Félicie perdait toujours la sienne. Tu lui en avais offert une deuxième, pour qu'il en reste une.",
			"Elle l'a laissée au guichet, avec le mot. Éteinte. Les piles sont neuves.",
			"Tu appuies sur le bouton. Deux ronds de lumière sur le mur, côte à côte. Ils se chevauchent un peu.",
		],
	},
	{
		"title": "L'aveu",
		"lines": [
			"« Je voulais quelqu'un à qui laisser les clés. »",
			"« Je note que le courrier a six ans de retard. Le Service Qualité le jugera acceptable. »",
			"Il attend. Personne ne rit. Il hoche la tête, comme si c'était la réponse prévue.",
			"« Ce n'est pas une excuse. C'est un motif. »",
			"Sur le bureau, le thé. Il l'a refait chaque matin depuis ton arrivée. Tu n'y as jamais touché.",
		],
	},
	{
		"title": "14h12",
		"lines": [
			"Un trait de lumière fend le mur du fond. La porte. Elle est entrouverte.",
			"L'horloge, qui n'a jamais été remontée, avance d'un coup. 14h12.",
			"Le fauteuil du Directeur est vide. Son chapeau est posé sur l'accoudoir.",
			"Le mot de Félicie est dans ta poche. Tu ne te souviens pas de l'y avoir mis.",
		],
	},
]

const CHOICE := {
	"prompt": "La porte s'ouvre une seconde. Le siège attend. Tu ne peux pas tenir les deux.",
	"door": {
		"label": "Traverser la porte",
		"hint": "Tu passes enfin. Tu laisses le guichet, tes collègues, et un vieil homme seul dans un fauteuil.",
	},
	"director": {
		"label": "Devenir le Directeur",
		"hint": "Tu gardes la lumière et le siège. La porte reste fermée, et tu ne reverras pas Félicie.",
	},
}

const EPILOGUE_DOOR := [
	"Le tampon tombe sur ton formulaire, en bas à droite. RETARD EXCUSÉ. Le bruit est exactement celui qu'on espérait.",
	"Péroné a organisé un pot. Sans estomac, donc sans buffet. Les piles de la lampe, elle les a payées d'avance. Ne dites rien.",
	"Capsule libère le tube 7. Un pshhh très long. Capsule 7 arrive, enfin : un double du mot. Félicie avait pensé à tout.",
	"Vélin ouvre le registre, scellé jusque-là par principe. Il écrit : « Dossier 404 : retrouvé. » Il note aussi l'heure.",
	"Monsieur Quint reste au siège. Il éteint sa lampe de bureau, pour la première fois. Il boit le thé. Il est froid. Il le boit quand même.",
	"La porte grince, comme celle d'un escalier de service. Tu passes.",
	"Derrière la porte, quelqu'un a laissé la lumière allumée.",
	"Tu n'es pas en retard. Tu es attendu.",
]

const EPILOGUE_DIRECTOR := [
	"Monsieur Quint met son chapeau, pour la première fois. Il lui va mieux que prévu.",
	"Sur le seuil, il se retourne. « Je vais prendre le thé. Chaud. » Pas de passif. Il a pris un « je » pour la route.",
	"Il traverse. La porte ne grince plus pour lui. Tu entends ses pas, puis plus rien, puis une cuillère.",
	"Tu t'assois. Le fauteuil est tiède, et un peu grand. La fenêtre donne sur un mur. Tu la laisses ouverte quand même.",
	"Le mot de Félicie reste dans ta poche, plié en quatre. Tu ne le relis pas. Tu sais où il est.",
	"Un jour, l'immeuble se refera, étage par étage. Les dossiers redeviendront des objets. Le coffre gardera une lampe et une place vide.",
	"Au sous-sol, une âme prend le numéro 405.",
	"Tu laisses la lumière allumée.",
]

const CREDITS := [
	{"role": "Direction du recueil des objets", "name": "Monsieur Anselme Quint (thé non compris)"},
	{"role": "Délégation syndicale des stagiaires squelettes", "name": "Gisèle Péroné, article 12 bis"},
	{"role": "Stagiaires squelettes", "name": "Tous, sauf ceux en pause"},
	{"role": "Voix des Tubes Pneumatiques", "name": "Capsule. Pshhh."},
	{"role": "Archives, renvois et rectifications", "name": "Honoré Vélin (cf. note 118)"},
	{"role": "Service Qualité", "name": "Personne n'a voulu signer"},
	{"role": "Service des Doublons", "name": "Service des Doublons"},
	{"role": "Tube n° 7", "name": "Hors service depuis toujours. Remis en service."},
	{"role": "Éclairage du guichet", "name": "Une lampe verte, jamais éteinte"},
	{"role": "Horloge murale", "name": "4h04, jamais remontée"},
	{"role": "Machine à café", "name": "Accepte les âmes, refuse les euros"},
	{"role": "Ampoule du guichet", "name": "Ne figure pas au budget"},
	{"role": "Tampon RETARD EXCUSÉ", "name": "Réparé"},
	{"role": "Ont bien voulu attendre", "name": "Arthur Pendelton, Elena Rostova, Barnabé"},
	{"role": "Sans se plaindre", "name": "Octave Marlin, Léo, Ines Valcourt"},
	{"role": "Dans l'ordre d'arrivée, ou presque", "name": "Hugo Sérieys, Mireille Aubrac, Rosa « Marteau » Lenoir"},
	{"role": "Avec un ticket", "name": "Adèle Fontanel, Gaspard Pimprenelle, Simone Achard"},
	{"role": "En retard, tous, de nuit", "name": "Tobias « Biscotte » Marek, Mathis Quéré, Anonyme n° 404"},
	{"role": "Causes de décès", "name": "Fournies par les intéressés"},
	{"role": "Accompagnement des retardataires", "name": "Aucun retardataire n'a été pressé"},
	{"role": "Prise de son de la porte qui grince", "name": "La porte"},
	{"role": "Pot de départ", "name": "Sans buffet. Avec des chaises."},
	{"role": "Responsable des objets perdus", "name": "Tout le monde. Voir aussi : personne."},
	{"role": "Réception des retardataires, de nuit", "name": "Un veilleur"},
	{"role": "Merci d'avoir veillé", "name": "Félix Tache"},
]

const AUTHOR_LINE := "Un jeu à lire ici. Merci d'avoir attendu. La lumière est restée allumée."
