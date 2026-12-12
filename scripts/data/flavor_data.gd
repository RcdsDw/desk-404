class_name FlavorData
extends RefCounted
## Textes d'humour de l'interface (v4). Voir docs/CONTRAT.md.

const UPGRADES := {
	"moteur_vitesse": {
	 "name": "Moteur du tapis nerveux",
	 "desc": "Le tapis tenu défile 25 % plus vite par niveau, et il démarre et s'arrête plus vite.",
	 "flavor": "Garantie : un an, ou jusqu'au premier objet qui s'envole."
	},
	"moteur_auto": {
	 "name": "Pilote automatique du tapis",
	 "desc": "Le tapis avance seul, à 20 % de sa vitesse maximale par niveau. Tu cherches les mains libres.",
	 "flavor": "Il avance tout seul. Toi, tu regardes passer : c'est le métier."
	},
	"etiqueteuse": {
	 "name": "Étiqueteuse compulsive",
	 "desc": "Le nom de chaque objet reste affiché sur le tapis, sans le survoler.",
	 "flavor": "Elle a étiqueté le stagiaire « stagiaire ». Il l'a mis sur son CV."
	},
	"oreille": {
	 "name": "Cornet acoustique indiscret",
	 "desc": "Écoute l'âme à ta place : l'indice arrive seul après 3 s, puis presque aussitôt.",
	 "flavor": "« Pardon ? » Ne le lui fais jamais répéter."
	},
	"bras": {
	 "name": "Bras de saisie zélé",
	 "desc": "Attrape l'objet attendu quand il passe devant lui. Plus fiable à chaque niveau.",
	 "flavor": "Ne confond presque plus un parapluie avec un flamant."
	},
	"formulaire": {
	 "name": "Formulaire de réclamation",
	 "desc": "La première erreur de chaque âme est classée sans suite : ni patience ni récompense perdues.",
	 "flavor": "Toute réclamation est examinée avec soin, puis rangée avec le même soin."
	},
	"tampon_double": {
	 "name": "Tampon double face",
	 "desc": "Chaque âme servie à la main rapporte 6 % de plus par niveau.",
	 "flavor": "Les deux faces disent « Approuvé ». Personne n'a vérifié."
	},
	"encrier": {
	 "name": "Encrier à débit rapide",
	 "desc": "Sers des âmes coup sur coup : le tampon « Rythme » multiplie la récompense. Chaque niveau le laisse monter d'un cran.",
	 "flavor": "Cette encre tache. C'est un compliment."
	},
	"cafetiere": {
	 "name": "Machine à café vaguement hantée",
	 "desc": "Les âmes arrivent 6 % plus vite par niveau : moins d'attente entre deux visites.",
	 "flavor": "Elle gargouille en latin. Le café reste correct."
	},
	"plante": {
	 "name": "Plante grasse, vie rangée",
	 "desc": "+10 % de Poussière de nostalgie gagnée par niveau. La Poussière paie les compétences et la colle.",
	 "flavor": "Arrosage : jamais. Compliments : tous les matins. Elle pousse aux compliments."
	},
	"mug": {
	 "name": "Tasse fumante, en CDI",
	 "desc": "Tout l'immeuble sent le café : les étages produisent 8 % de plus par niveau.",
	 "flavor": "Inscription : « Meilleur collègue ». Personne ne sait qui l'a offerte à qui."
	},
	"chat": {
	 "name": "Permis de caresser",
	 "desc": "Chaque âme servie à la main rapporte 5 % de plus par niveau. Caresser le chat du guichet rapporte des Éclats d'Éther.",
	 "flavor": "Délivré en trois exemplaires, tamponné deux fois. La Direction n'a pas d'objection."
	},
	"colle_rapide": {
	 "name": "Colle à prise rapide",
	 "desc": "Les réparations de l'Atelier vont 20 % plus vite par niveau : l'objet et l'âme repartent plus tôt.",
	 "flavor": "Séchage : le temps de dire « ça tient ». Ça tient."
	},
	"colle_econome": {
	 "name": "Colle diluée",
	 "desc": "La colle consomme 12 % de Poussière de nostalgie en moins par niveau.",
	 "flavor": "Un peu d'eau, un peu de foi. Le stagiaire n'a rien vu."
	},
	"stagiaire_assembleur": {
	 "name": "Stagiaire assembleur",
	 "desc": "Pose seul les fragments d'un objet brisé : un toutes les 12 s, puis 7 s, puis 3,5 s. Il attend d'avoir assez de Poussière de nostalgie.",
	 "flavor": "Il commence toujours par les bords. Personne ne le lui a appris."
	}
}
const FLOORS := [
	{
	 "name": "Guichet d'Accueil, sans accueil",
	 "desc": "Des stagiaires tamponnent des âmes sans lever les yeux. Chaque niveau rapporte des Éclats d'Éther, même quand tu regardes ailleurs."
	},
	{
	 "name": "Tri Magnétique, aimant à intrus",
	 "desc": "Un aimant retire du tapis les objets sans rapport avec l'âme : un au début, un de plus tous les 10 niveaux, jamais plus du quart des intrus. Il garde les trombones."
	},
	{
	 "name": "Atelier de Colle Astrale",
	 "desc": "Des stagiaires squelettes recollent les objets brisés : un stagiaire de plus et des réparations plus rapides à chaque niveau. C'est ici qu'arrivent les Dossiers Prioritaires."
	},
	{
	 "name": "Les Tubes Pneumatiques, pshhh",
	 "desc": "Les âmes arrivent par tube, deux fois plus vite. Parfois, une capsule de remerciement tombe du plafond et attend qu'on l'ouvre : une minute de production et un mot de merci pour le Registre. Prière de ne pas parler dans le tube."
	},
	{
	 "name": "Archives, rayon poussière",
	 "desc": "Chaque Dossier Prioritaire restauré ajoute de la production, un peu plus à chaque niveau. Honoré Vélin les relit le soir, en mettant le ton."
	},
	{
	 "name": "Bureau des Rêves Oubliés, côté Bourse",
	 "desc": "La Bourse des émotions : leurs cours montent et descendent. En salle d'attente, tu choisis quelle âme appeler. Aucun rêve n'a été vendu."
	},
	{
	 "name": "Service des Amours Manquées",
	 "desc": "Sers d'affilée des âmes de la même famille, Joie ou Espoir, Regret ou Fierté : la récompense est multipliée. Le service fait les présentations."
	},
	{
	 "name": "Bureau de la Direction, moquette",
	 "desc": "On y signe les réincarnations : tu recommences l'immeuble et tu gagnes des Tampons Karmiques, qui augmentent la production pour toujours. Frappe avant d'entrer."
	}
]
## Légendes au survol des tampons du guichet (9 déc. 2026 : « une légende en hover serait bien »). Ce que ça fait, en peu
## de mots, chiffres compris, dans la voix du bureau. Gabarits : %d = secondes ou multiplicateur, lus en jeu (Counter).
const STAMP_TIPS := {
	"rythme": "Rythme : la récompense de chaque âme est multipliée par ce chiffre. Sers la suivante en moins de %d s, il monte d'un cran.",
	"rythme_erreur": "Un mauvais objet, et il retombe à zéro.",
	"affinite": "Affinité : des âmes de la même famille à la suite, Joie et Espoir, ou Regret et Fierté. La récompense grimpe à chacune.",
	"restaure": "Restauré : un objet réparé à l'Atelier multiplie la production par %d. Le tampon fait le compte à rebours.",
}

const NAV := {
	"Atelier": "Les objets brisés y sont recollés par des stagiaires très appliqués. Ils tirent la langue. Ils n'en ont pas.",
	"Compétences": "La formation continue, payée en Poussière de nostalgie. Aucune attestation ne sera délivrée.",
	"Dossiers": "Le classeur des Dossiers Prioritaires : une vie par chemise cartonnée. Ça sent le carton et un peu la lavande.",
	"Registre": "Les notes de service et les âmes accueillies, tenues à jour. Le registre apprécie ton assiduité.",
	"Direction": "Le bureau où se signent les réincarnations. Frappe avant d'entrer. Le thé est froid, c'est volontaire.",
	"Coffre": "Fermé à clé. La clé est dans un tiroir. Le tiroir est fermé.",
	"Cycles": "Recommence tout, en mieux. Comme un lundi, mais cosmique.",
	"Réglages": "Le volume, l'écran et les touches. Rien d'autre ne se règle ici, surtout pas l'horloge.",
	"Immeuble": "Huit étages à ouvrir avec tes Éclats d'Éther. L'ascenseur est réticent : prévois des chaussons.",
	"Améliorations": "Le matériel de bureau : tout ce qui s'achète pour travailler un peu moins dur."
}
const BUY_LINES := [
	"Acheté. Le comptable a souri. Une fois.",
	"Hop. Le budget a eu un petit vertige.",
	"C'est signé. Même l'encre est surprise.",
	"Validé en triple exemplaire, sans avoir lu.",
	"Un stagiaire applaudit. Ça fait clac.",
	"Un tampon est tombé de joie.",
	"Le Directeur a levé un sourcil. Un record.",
	"Reçu en trois exemplaires, perdu en deux.",
	"Le tube a fait « pshhh » de plaisir.",
	"Un squelette lève le pouce. Puis le ramasse.",
	"Commande passée. L'au-delà ne rembourse pas.",
	"Excellent choix. Ou pas. Trop tard.",
	"Encaissé. Le tiroir-caisse fredonne.",
	"Un classeur applaudit des deux tiroirs.",
	"C'est fait. Ça fait du bien et du bruit.",
	"Facture classée à « bonnes nouvelles ».",
	"Le chat a regardé. C'est une approbation.",
	"Tampon « Approuvé ». Sans bavure.",
	"Le guichet est légèrement plus chic.",
	"Payé en Éclats. Ça sent la lavande.",
	"Le formulaire a dit merci. Une première.",
	"Un stagiaire a perdu un os de joie.",
	"Ding. Le bonheur administratif.",
	"Dépense validée par personne en particulier.",
	"Le coffre du service a toussé poliment.",
	"Même le plafond a hoché la tête.",
	"Dépense enregistrée. Elle est contente.",
	"Un trombone s'est redressé. C'est rare.",
	"Livraison express : un colis, un soupir.",
	"La plante a tourné une feuille vers toi.",
	"Tout le bureau fait semblant de n'avoir rien vu.",
	"Le budget a juré de ne rien dire.",
	"L'imprimante crache un reçu et un sourire.",
	"C'est trop bien. Encore.",
	"Un huissier fantôme a signé en bas.",
	"La Direction n'a rien contre. Un exploit.",
	"Plouf. Des Éclats ont quitté le navire.",
	"La tasse fume d'un air approbateur.",
	"Mission accomplie, sauf pour la caisse.",
	"C'est dans la boîte. La boîte est ravie.",
	"Le tapis a ronronné. Ou c'était le moteur.",
	"Capsule est partie le dire à tout l'immeuble.",
	"Ça tamponne déjà mieux.",
	"Livraison prévue : une éternité, environ.",
	"Le comptable a mis ses lunettes pour voir ça.",
	"Le service des réclamations te salue.",
	"Un tiroir s'est ouvert tout seul.",
	"La lampe a clignoté. C'était un oui.",
	"Un classeur s'est poussé pour mieux voir.",
	"Rangé sur la liste « Fait ». Elle est courte.",
	"Le guichet gagne un point de dignité.",
	"Quelqu'un crie bravo depuis le tube 3.",
	"L'horloge a failli faire tic.",
	"Tes Éclats ont dit au revoir poliment.",
	"Mot du tapis : « tu es formidable ».",
	"Un parapluie perdu applaudit.",
	"Mode d'emploi fourni, en onomatopées.",
	"Tout s'est bien passé. Rien n'a pris feu.",
	"Opération réussie. Personne n'était malade.",
	"Un stagiaire prend des notes. Illisibles.",
	"Le tampon a dit : « allez, c'est bon ».",
	"Encore un achat. On finirait par y croire.",
	"Acheté et déjà tamponné.",
	"Bruit de caisse. Bruit de fantôme content.",
	"Une fanfare est passée. D'où, mystère.",
	"L'au-delà garde la monnaie.",
	"Aucune réclamation possible. C'est un plaisir.",
	"Ça fait « clac ». Ça fait du bien.",
	"Le chat a bâillé. Compliment suprême.",
	"On t'a mis un sac. Il est vide. Il est joli.",
	"Belle trouvaille. Elle était sous le bureau.",
	"Une âme a dit merci, de loin.",
	"Classé « satisfaisant ». C'est neuf.",
	"Une pièce traînait dans le tiroir. La tienne.",
	"Le guichet frétille. Il ne l'avouera pas.",
	"Hourra, en minuscules.",
	"Tope-là d'un stagiaire. Ça claque.",
	"La machine à café gargouille « bien joué ».",
	"On tamponne pour fêter ça.",
	"Bonheur garanti. Durée non précisée.",
	"Payé rubis sur l'ongle, en Éclats.",
	"Les formulaires font la ola."
]
const EGGS := {
	"clock": [
	 "Elle indique 4h04. Elle a toujours indiqué 4h04. Une pendule de caractère.",
	 "Tic. Elle a réfléchi. Pas de tac.",
	 "Ici, l'heure est un avis. Le sien est 4h04.",
	 "Elle a failli avancer d'une minute. Elle s'est ravisée : 4h04 lui va très bien.",
	 "Un stagiaire a voulu la remonter. Elle a poliment gardé ses aiguilles pour elle.",
	 "Deux fois par jour, elle donne l'heure exacte. Les deux fois, elle reste modeste.",
	 "Elle ne retarde pas. Elle attend tout le monde à 4h04.",
	 "4h04, encore. La ponctualité, c'est de ne jamais changer d'heure."
	],
	"window": [
	 "Par le soupirail, le jour et la nuit se relaient. Eux, ils ont des horaires.",
	 "Dehors, ça change de couleur. Dedans, il est 4h04. Chacun son métier.",
	 "Le ciel passe sans prendre de ticket. On ferme les yeux.",
	 "Un pigeon a regardé les formulaires. Il a préféré repartir à pied.",
	 "La vitre est propre côté bureau. Côté ciel, ce n'est pas notre service.",
	 "La nuit, une étoile s'arrête au soupirail. Elle lit les notes par-dessus ton épaule.",
	 "On voit passer des chevilles. Elles ont l'air pressées. Nous, non.",
	 "Le soleil a demandé un rendez-vous. On lui a dit de repasser. Il repasse."
	],
	"lamp": [
	 "Elle se balance toute seule, sans demander l'avis des courants d'air.",
	 "Elle tient par un fil. Le fil est très fier.",
	 "Un papillon de nuit lui fait la cour. Elle est déjà mariée au plafond.",
	 "Tu l'as touchée. Elle oscille. C'est sa façon de rougir.",
	 "Personne ne l'éteint. Personne ne sait qui a commencé.",
	 "Elle ne figure pas au budget. Elle éclaire quand même, à ses frais.",
	 "Elle ne grésille pas. Elle chantonne tout bas.",
	 "Elle clignote quand on parle d'elle. Là, par exemple."
	],
	"plant_wall": [
	 "Elle a trouvé le seul rayon de lampe du sous-sol. Elle ne le prête pas.",
	 "Elle fait sa photosynthèse à la lampe du guichet. C'est de la triche, et ça marche.",
	 "Quelqu'un lui parle tous les soirs. Elle écoute très bien.",
	 "Un trombone s'est caché dedans. Il ne veut pas qu'on le cherche.",
	 "Elle a tout vu. Elle ne dira rien : secret végétal.",
	 "Une feuille est tombée sur un dossier. Le dossier a été classé « végétal ».",
	 "La déléguée l'arrose en cachette. La plante fait semblant d'être surprise.",
	 "Elle a une feuille de plus qu'hier. Personne n'ose la féliciter trop fort."
	],
	"cabinet_left": [
	 "Fermé, plein de papiers, content de lui.",
	 "Tiroir du haut : des dossiers. Tiroir du bas : le goûter d'Honoré Vélin, classé à « G ».",
	 "Il grince. C'est son accent.",
	 "Un dossier a tenté de s'enfuir. Il est revenu à l'heure du goûter.",
	 "« Classé sans suite » : l'étiquette est de travers. La suite aussi.",
	 "Il est jaloux du classeur de droite. Ils ne se parlent que par notes.",
	 "Il range par ordre alphabétique. Sauf le K, qu'il garde pour lui.",
	 "Il a avalé trois cents formulaires aujourd'hui. Il digère en silence."
	],
	"cabinet_right": [
	 "Le classeur de droite est plus sérieux. Il ne grince pas : il toussote.",
	 "Il contient des dossiers sur les dossiers. Et un dossier sur ce dossier-là.",
	 "Tiroir 3 : « Divers ». Tiroir 4 : « Divers, suite ». Le tiroir 5 n'existe pas. Il est très demandé.",
	 "Il a l'air solide. Il a surtout l'air de savoir des choses.",
	 "Une araignée y tient ses archives. Son classement est impeccable.",
	 "Il se prend pour une armoire. Personne n'a le cœur de le détromper.",
	 "Tu tires, il résiste. Tu pousses, il résiste. Il est syndiqué.",
	 "Trois tiroirs vides, et il se sent comblé. Un sage."
	],
	"poster": [
	 "« Perdu ? » L'affiche pose la question à tout le monde. Ici, tout le monde répond oui.",
	 "On cherche toujours la clé en pointillés. Elle se plaît bien sur l'affiche.",
	 "Un stagiaire a répondu « non, je travaille ici ». L'affiche n'a pas insisté.",
	 "Les languettes du bas sont toutes là. Personne n'a encore osé appeler.",
	 "Les punaises tiennent bon. Elles ont signé pour la durée du stage.",
	 "Posée bien droite. C'est le mur qui penche.",
	 "Quelqu'un a écrit « merci » au crayon, dans la marge.",
	 "En tout petit, en bas : « l'affiche décline toute responsabilité »."
	],
	"sign": [
	 "GUICHET 404 : page non trouvée. Guichet trouvé, lui. C'est déjà ça.",
	 "Erreur 404 : guichet trouvé. Âme en cours de recherche.",
	 "404 : objet introuvable. C'est la spécialité de la maison.",
	 "Le guichet 403 est interdit. Le 405 n'est pas encore affecté.",
	 "Ici, on ne corrige pas les erreurs. On les range par ordre alphabétique.",
	 "« 404 » veut dire que ça manque. Alors on range ce qui manque.",
	 "La plaque est vissée de travers. Elle penche du côté des gens qui arrivent.",
	 "Ceci n'est pas une erreur. C'est une adresse."
	],
	"stamp": [
	 "Ploc. C'est le bruit de la décision.",
	 "Ploc, ploc. Le deuxième est pour le plaisir.",
	 "L'encre est un peu sèche. Elle a connu de grandes heures.",
	 "Il a servi une fois sur un sandwich. Le sandwich est classé.",
	 "Il adore tamponner. Il déteste les buvards. Chacun ses collègues.",
	 "Il y en a un deuxième dans le tiroir. Celui-là, on n'y touche pas.",
	 "Ne le lâche pas des yeux : il tamponne tout ce qui passe, café compris.",
	 "Ploc. Te voilà très officiel."
	],
	"ee_counter": [
	 "Il compte. C'est tout ce qu'on lui demande, et il le fait avec le sourire.",
	 "Ça monte. Tu ne le vois pas toujours, mais ça monte.",
	 "Cliquer dessus ne le fait pas monter plus vite. On a testé. Longtemps.",
	 "Sa petite fierté : il n'a jamais baissé tout seul.",
	 "Il frissonne quand tu dépenses. Il s'en remet dans la seconde.",
	 "Un stagiaire le fait briller tous les soirs avec sa manche. Il n'a pas de manche.",
	 "Il sait une chose sur toi : tu cliques partout. Il approuve.",
	 "Il en a vu passer, des Éclats. Il dit que les tiens sont les mieux rangés."
	],
	"building_title": [
	 "Huit étages et un ascenseur qui réfléchit avant de monter.",
	 "« Immeuble » : c'est à la fois son nom et son métier. Il cumule.",
	 "L'ascenseur a un bouton. Le bouton a un avis.",
	 "Huit étages, zéro plan d'évacuation. Personne ne compte partir.",
	 "Le titre vieillit mieux que le plâtre.",
	 "On lui a proposé un autre nom. Il a répondu : « Je suis déjà Immeuble ».",
	 "Il porte fièrement sa majuscule. C'est tout ce qu'il possède en propre.",
	 "Le dernier étage a la vue. Elle donne sur un mur, mais c'est la vue."
	],
	"gear": [
	 "Trois traits : c'est le menu. Au menu du jour, une pause.",
	 "Ce bouton arrête tout le bureau. Le bureau l'aime beaucoup.",
	 "Encore une pause. La Direction parle d'un « rythme soutenu de repos ».",
	 "Les trois traits sont trois tiroirs vus de très loin.",
	 "Pause demandée. Article 12 bis : accordée d'office.",
	 "Pendant la pause, personne ne bouge. Les stagiaires gagnent toujours à ce jeu.",
	 "Le menu n'a pas changé depuis l'ouverture. Les habitués apprécient.",
	 "Encore toi. Le bouton commence à te reconnaître."
	],
	"pet_cat": [
	 "Prrr. Ça veut dire « oui, continue ».",
	 "Il ronronne comme un petit moteur bien réglé. Le tapis est jaloux.",
	 "Il a fermé les yeux et tendu le menton. La consigne est claire.",
	 "Ronron. Il te nomme guichet du mois. Il n'en a pas vu d'autre, mais il maintient.",
	 "Il pétrit la pile de formulaires. Les formulaires sont très honorés.",
	 "Il s'est frotté au tampon. Il a de l'encre sur la joue : le voilà officiel.",
	 "Un ronron grave, comme une vieille imprimante en fin de journée.",
	 "Il s'est endormi sur ta main. Tu ne bouges plus. C'est l'ordre du jour."
	],
	"desk_plant": [
	 "Une plante grasse, sans histoire et sans plainte. L'employée modèle.",
	 "Elle n'a pas besoin d'eau. Elle a besoin qu'on lui dise bonjour.",
	 "Elle penche vers la lampe. Elles se sont dit des choses.",
	 "Elle pousse d'un millimètre de temps en temps, pour ne brusquer personne.",
	 "Elle te regarde travailler. Elle a un avis. Elle le garde pour elle.",
	 "Son pot est trop grand. Elle a de l'ambition.",
	 "Elle a fait une fleur, une fois. Tout le bureau en parle encore.",
	 "Elle rapporte de la Poussière de nostalgie. Elle appelle ça du pollen."
	],
	"desk_mug": [
	 "Elle fume. Quelque chose y infuse, depuis un bon moment.",
	 "Elle ne refroidit jamais. Le thé du Directeur aimerait connaître son secret.",
	 "Il y a écrit « Meilleur collègue ». Tout le monde pense que c'est pour lui.",
	 "La vapeur dessine un petit visage. Il a l'air de bonne humeur.",
	 "Tu ne bois pas, tu regardes. C'est aussi chaud, et ça ne tache pas.",
	 "Ça sent le café jusqu'au dernier étage. Les étages travaillent mieux.",
	 "Une cuillère s'y est endormie. Personne n'ose la réveiller.",
	 "Elle est vide et elle fume encore. L'esprit de l'entreprise."
	],
	"belt_button": [
	 "Clac. Le tapis avance. Il a l'air d'accord.",
	 "Une poire au bout d'un fil. Rien n'explose. On le regrette un tout petit peu.",
	 "Clac, clac. Le tapis glousse. Pas fort.",
	 "Chaque appui réveille un rouleau. Les rouleaux font semblant de dormir.",
	 "Tu aimes ce bouton. Il le sent. Il s'enfonce avec plaisir.",
	 "Il a été conçu pour avancer. Il y met tout son cœur de bouton.",
	 "Le bouton te demande d'arrêter. C'est faux. Il adore.",
	 "Clac. À force, il va briller. Il n'attend que ça."
	],
	"konami": [
	 "Le vieux code. Les squelettes dansent. Un seul ne connaît pas la chorégraphie.",
	 "Trente vies bonus. Le bureau n'en demandait qu'une, mais il prend.",
	 "Le tapis fait la fête. Le Directeur fait semblant de n'avoir rien entendu.",
	 "Un stagiaire a trouvé une vie en plus. Il l'a déposée aux objets trouvés.",
	 "Code de triche détecté. Le tampon vibre : il adore qu'on triche.",
	 "Tous les classeurs ouvrent leurs tiroirs et applaudissent.",
	 "Capsule connaissait le code. Elle le tape dans les tubes quand elle s'ennuie.",
	 "Félicitations. Tu n'as rien gagné de plus. C'est la tradition."
	],
	"word_chat": [
	 "Quelqu'un a dit « chat ». Un chat traverse, au cas où ce serait pour lui.",
	 "Tu as tapé « chat ». Ça marche. Une oreille s'est levée.",
	 "Il a entendu. Il fait semblant du contraire, avec talent.",
	 "Un chat traverse. Il n'avait pas rendez-vous. Il n'en prend jamais.",
	 "Il est passé sur le clavier. Maintenant, ça écrit « jjjjjjjj ».",
	 "Un chat ne vient pas quand on l'appelle. Il vient quand il l'a décidé. C'est maintenant.",
	 "Tu as dit « chat ». Il réclame une caresse. Bonne affaire pour tout le monde.",
	 "Ronron. Fin du mot, début de la sieste."
	],
	"ghost_cat": [
	 "Il dort. Il a décidé que le monde pouvait se débrouiller sans lui. Il a raison.",
	 "Il dort sur le guichet. Résultat : l'heure ne bouge plus. Merci, monsieur le chat.",
	 "Il a ouvert un œil, a jugé que tu pouvais rester, et s'est rendormi. Honneur rare.",
	 "Il ronronne si fort que les dossiers se rangent tout seuls. Presque.",
	 "Il te salue d'un battement de moustache. C'est presque un câlin.",
	 "Il rêve d'un poisson énorme qui se laisse faire. Il sourit dans son sommeil.",
	 "Il refuse de se pousser. C'est le guichet qui s'est adapté.",
	 "Meilleur employé du bureau : zéro réclamation, mille siestes.",
	 "Il a rendez-vous avec une sieste importante. Il ne la manquerait pour rien au monde.",
	 "Sa queue, posée devant lui, indique l'heure à sa façon : « bientôt le déjeuner ».",
	 "Il rêve qu'il chasse des dossiers. Il les attrape tous et n'en fait rien.",
	 "Tu as dérangé le roi du bureau. Il t'accorde un ronron. Prends-le, c'est rare.",
	 "Il a vérifié ses moustaches : toutes en place. La journée peut commencer. Dans six heures.",
	 "Un chat noir qui passe, c'est la poisse. Un chat noir qui dort, c'est un porte-bonheur.",
	 "Il fait la sieste avec tant de talent que l'horloge en est jalouse.",
	 "Son bilan de compétences : dormir, ronronner, surveiller les mouches. Excellent partout.",
	 "Pause café du chat : il dort sur le guichet. Pause déjeuner du chat : idem.",
	 "Chat noir, guichet clair, sieste en noir et blanc. Très chic.",
	 "Écoute bien : il ronronne en 4/4. Un chat qui a le sens du rythme.",
	 "Il a décidé qu'aujourd'hui était un jour à ne rien faire. Comme hier. Et demain.",
	 "Il a le meilleur poste de l'immeuble : vue sur tout, aucune responsabilité."
	]
}
