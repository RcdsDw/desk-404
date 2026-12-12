class_name EndingData
extends RefCounted
## Fin du jeu : la révélation du coffre, le choix, les deux épilogues, le générique.
## Une ligne = une ligne tapée à la machine à écrire (≤ 140 car.). Voir docs/NARRATION.md §5 et §6.

const SCENES := [
	{
		"title": "Le coffre s'allume",
		"lines": [
			"Le coffre du Directeur n'a jamais fait de bruit. Ce soir, il fait celui d'un frigo qui se souvient de quelque chose.",
			"Au fond, une lampe clignote trois fois. Puis elle reste allumée, comme si elle avait eu un doute.",
			"Derrière toi, une porte grince. Tu connais ce grincement. Tu as failli lui dire bonsoir.",
			"L'horloge murale indique 4h04. Elle est fidèle à son poste, ce qui est rare ici.",
		],
	},
	{
		"title": "Le Directeur",
		"lines": [
			"Monsieur Quint entre sans frapper, le chapeau à la main. Il a apporté sa tasse. Il compte donc rester.",
			"Pas de « il a été décidé ». Pas de « conformément ». Il dit : « Bonsoir. » Puis il cherche la suite sur une fiche.",
			"« Une explication vous est due. Il aurait été préférable que ce soit de l'argent. »",
			"Dans le couloir, la déléguée et Vélin passent par hasard. Trois fois. Au plafond, un tube retient son pshhh.",
		],
	},
	{
		"title": "Le dossier du personnel",
		"lines": [
			"Papier gris, trombone rouillé. Sur l'étiquette : « PERSONNEL — NE PAS CONSERVER ». Quelqu'un a ajouté « tant pis ».",
			"« Tache, Félix. 67 ans. Veilleur de nuit, Grand Magasin Delorme. Employé n° 404. »",
			"Une photo agrafée de travers : un homme, un thermos, une lampe de poche. Il sourit au photographe comme à un collègue.",
			"Mention « Anonyme » : l'agence n'a jamais su écrire ton nom. Tu n'as jamais réclamé. Tu trouvais que ça faisait agent secret.",
			"Personne à prévenir : « Tache, Félicie. S'y prendre tôt : elle est toujours en retard. »",
			"Félix. Tu l'essaies à voix basse. Il est à ta taille.",
		],
	},
	{
		"title": "4h04",
		"lines": [
			"Grand Magasin Delorme, 4h04. Un papillon de nuit entre par la porte de service et vient tourner autour de ta lampe de poche.",
			"Tu lui expliques que le magasin est fermé. Il s'en moque. Tu essaies de l'attraper, pour le raccompagner dehors comme un client.",
			"Il file par la porte, traverse le parking, puis le terrain vague. Tu le suis, la main tendue, la lampe braquée sur lui. Pas sur tes pieds.",
			"Le fossé, tu ne l'as pas vu. Le ravin juste derrière, encore moins.",
			"Tu ne sens rien. Au fond, tu ouvres la main : tu l'as eu, intact. Il repart tourner autour de ta lampe. Rapport : client raccompagné.",
		],
	},
	{
		"title": "Le guichet fermé",
		"lines": [
			"4h04, encore. Un sous-sol, un guichet, le store baissé. Un écriteau : « Fermé. Merci de revenir de votre vivant. »",
			"Un veilleur de nuit devant un bâtiment vide. Tu fais ce que tu sais faire : tu cherches l'interrupteur.",
			"Tu allumes la lampe du guichet. Puis tu fais ta ronde, par habitude. Il y a beaucoup de portes.",
			"Des retardataires voient la lumière. Ils entrent. Tu leur avances une chaise et tu promets que quelqu'un va venir.",
			"Personne ne vient. Alors tu passes derrière le guichet. Provisoirement.",
		],
	},
	{
		"title": "La signature",
		"lines": [
			"Au matin, Monsieur Quint te trouve au guichet. Tu as reçu neuf âmes et rangé les stylos par couleur.",
			"Il te montre la porte de sortie. Tu demandes qui allumera pour les suivants. Aucune circulaire ne le prévoit.",
			"Il sort un formulaire : « Stage à durée indéterminée ». Tu demandes s'il y a de quoi faire du thé. Il dit oui très vite.",
			"Tu signes sans lire la ligne 12 : « Le personnel dépose ses souvenirs au coffre. Ils lui sont rendus sur présentation du reçu. »",
			"Le coffre range tout, de ton nom à Félicie. Le reçu aussi : c'était un souvenir comme un autre.",
		],
	},
	{
		"title": "Le mot de Félicie",
		"lines": [
			"Monsieur Quint ouvre le tube n° 7 avec une petite clé. Pshhh. Un pli tombe sur le bureau. Au plafond, Capsule jure qu'elle ne l'a pas lu.",
			"Félicie est passée par ici avant toi. C'est bien la seule fois où elle est arrivée la première.",
			"Un jeudi, à 14h12, elle a laissé au guichet ce mot et une lampe de poche. Puis elle a pris la porte.",
			"« Félix. Merci d'avoir veillé. Je ne suis pas en retard, je suis passée avant. »",
			"« P.-S. Prends ton temps. Pour une fois que c'est moi qui attends. »",
			"L'écriture penche vers la droite. Elle écrivait toujours en courant.",
		],
	},
	{
		"title": "La seconde lampe",
		"lines": [
			"Au fond du coffre, à côté de la tienne, une autre lampe de poche. Même modèle. Même usure sous le pouce.",
			"Félicie perdait toujours la sienne. Tu lui en avais offert une deuxième, pour qu'il en reste une.",
			"Celle-ci, elle ne l'a pas perdue. Elle l'a laissée exprès. Elle était très fière de la nuance.",
			"Tu appuies sur les deux boutons. Deux ronds de lumière sur le mur, côte à côte. Le sien s'allume avec un temps de retard.",
		],
	},
	{
		"title": "L'aveu",
		"lines": [
			"Monsieur Quint regarde ses chaussures. « Ce mot est arrivé avant vous. Le tube 7 a été déclaré hors service. Par moi. »",
			"« Le siège ne peut être quitté tant que personne ne le reprend. On cherche depuis avant la numérotation. Puis vous avez allumé la lampe. »",
			"« Vous l'auriez suivie, et vous auriez eu raison. La porte vous a été montrée. Le mot, non. »",
			"« Je voulais quelqu'un à qui laisser les clés. »",
			"Il cherche un passif pour la suite. Il n'en trouve aucun. Il en est le premier surpris.",
			"« Ce n'est pas une excuse. C'est un motif. »",
			"Il te tend une tasse. Il t'en prépare une chaque matin et n'a jamais osé la descendre. Elle est froide. Tu la bois quand même.",
		],
	},
	{
		"title": "14h12",
		"lines": [
			"Dans le coffre, le tampon RETARD EXCUSÉ. Il n'a jamais été en réparation. « Cela aussi a été décidé. Par moi. »",
			"Tu tamponnes le coin du mot. Pour une fois, elle n'était pas en retard. C'est pour toutes les autres fois.",
			"L'horloge murale, jamais remontée, avance d'un coup. 14h12. Le chat, sur le guichet, ne se réveille même pas. Au fond, la porte s'entrouvre.",
			"Monsieur Quint se lève. Il tient son fauteuil par le dossier, comme on avance une chaise.",
			"« Vous avez l'habitude des clés. La porte vous est ouverte aussi. » Il tamponne ton formulaire : RETARD EXCUSÉ.",
		],
	},
]

const CHOICE := {
	"prompt": "La porte s'ouvre une seconde. Le fauteuil attend, il a l'habitude. Tu ne peux pas tenir les deux.",
	"door": {
		"label": "Traverser la porte",
		"hint": "Félicie t'attend de l'autre côté. Monsieur Quint garde le fauteuil, et quelqu'un d'autre allumera pour les retardataires.",
	},
	"director": {
		"label": "Devenir le Directeur",
		"hint": "Tu gardes la lumière et le fauteuil. Monsieur Quint part enfin prendre son thé. Félicie, tu ne la reverras pas avant la relève.",
	},
}

const EPILOGUE_DOOR := [
	"Vélin ouvre le registre et écrit : « Dossier 404 : retrouvé. » Il ajoute « enfin », puis le rature. C'était un avis.",
	"La déléguée organise un pot de départ. Sans estomac, donc sans buffet. Elle a prévu des chaises et un discours en onze articles.",
	"Capsule récite le mot de Félicie à ceux qui n'étaient pas là. Par cœur. Elle maintient qu'elle ne l'a jamais lu. Pshhh.",
	"Tu refais du thé pour Monsieur Quint. Il le boit chaud. Il dit que c'est une erreur de planning, et il en reprend.",
	"Il garde le fauteuil. Le numéro 405 arrive lundi : il lui descendra sa tasse lui-même. Il s'entraîne déjà dans l'escalier.",
	"14h12. La porte grince comme ta vieille porte de service. Tu passes, une lampe dans chaque poche.",
	"De l'autre côté, Félicie regarde sa montre. « Tu es en retard. » Elle attendait de pouvoir le dire depuis toujours.",
	"Le jeudi, vous repassez prendre le thé. Tu tiens un peu le guichet, pour le plaisir. Félicie arrive après, quand elle arrive.",
]

const EPILOGUE_DIRECTOR := [
	"Monsieur Quint met son chapeau. Il lui va mieux que prévu.",
	"Sur le seuil, il se retourne. « Je vais prendre le thé. Chaud. » Pas de passif. Il a pris un « je » pour la route.",
	"Il traverse. Des pas, une cuillère, puis : « Ah. Tout de même. »",
	"La porte se referme. Félicie est de l'autre côté. Vous vous reverrez à la relève, pas avant.",
	"Son mot reste dans ta poche, plié en quatre. Tu ne le relis pas. Tu sais où il est.",
	"Pour une fois, c'est elle qui attend. Elle y tenait beaucoup. Tu prends ton temps, comme demandé.",
	"Tu t'assois. Le fauteuil est tiède, et un peu grand. Dans le tiroir, en triplicata : « Réincarnation de l'immeuble ». Rien ne presse.",
	"Au sous-sol, une âme prend le numéro 405. Tu lui descends une tasse, chaude. Tu laisses la lumière allumée.",
]

const CREDITS := [
	{"role": "Direction", "name": "Monsieur Anselme Quint (thé enfin chaud)"},
	{"role": "Délégation syndicale des stagiaires squelettes", "name": "La déléguée, article 12 bis"},
	{"role": "Stagiaires squelettes", "name": "Tous, sauf ceux en pause"},
	{"role": "Voix des Tubes Pneumatiques", "name": "Capsule. Pshhh."},
	{"role": "Archives, renvois et rectifications", "name": "Honoré Vélin (cf. note 118)"},
	{"role": "Service Qualité", "name": "Personne n'a voulu signer"},
	{"role": "Service des Doublons", "name": "Service des Doublons"},
	{"role": "Tube n° 7", "name": "Hors service depuis toujours. Remis en service."},
	{"role": "Tampon RETARD EXCUSÉ", "name": "N'a jamais été en réparation"},
	{"role": "Éclairage du guichet", "name": "Une lampe, jamais éteinte"},
	{"role": "Ampoule du guichet", "name": "Ne figure toujours pas au budget"},
	{"role": "Horloge murale", "name": "4h04. Elle y tient."},
	{"role": "Sur le guichet, pendant tout le service", "name": "Le chat"},
	{"role": "Machine à café", "name": "Accepte les âmes, refuse les euros"},
	{"role": "Ont bien voulu attendre", "name": "Arthur Pendelton, Elena Rostova, Barnabé"},
	{"role": "Sans se plaindre, ou presque", "name": "Octave Marlin, Léo, Ines Valcourt"},
	{"role": "Dans l'ordre d'arrivée, à peu près", "name": "Hugo Sérieys, Mireille Aubrac, Rosa « Marteau » Lenoir"},
	{"role": "Avec un ticket", "name": "Adèle Fontanel, Gaspard Pimprenelle, Simone Achard"},
	{"role": "En retard, tous", "name": "Tobias « Biscotte » Marek, Mathis Quéré, Anonyme n° 404"},
	{"role": "Causes de décès", "name": "Fournies par les intéressés, qui en rient encore"},
	{"role": "Plus belle bêtise", "name": "Barnabé. Le sifflet n'a jamais été rendu."},
	{"role": "Papillon de nuit", "name": "Raccompagné jusqu'à la sortie. Il va très bien."},
	{"role": "Prise de son de la porte qui grince", "name": "La porte"},
	{"role": "Pot de départ", "name": "Sans buffet. Avec des chaises."},
	{"role": "Réception des retardataires, de nuit", "name": "Un veilleur"},
	{"role": "En retard, comme toujours", "name": "Félicie Tache"},
	{"role": "Merci d'avoir veillé", "name": "Félix Tache"},
]

const AUTHOR_LINE := "Fin du dossier. La lumière reste allumée. Le thé est chaud."
