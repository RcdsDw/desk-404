class_name FlavorData
extends RefCounted
## Textes d'humour de l'interface (v4). Voir docs/CONTRAT.md.

const UPGRADES := {
	"moteur_vitesse": {
	 "name": "Moteur du tapis nerveux",
	 "desc": "Le tapis tenu défile 25 % plus vite par niveau, mais plafonne tant que le bras de saisie est faible.",
	 "flavor": "Garantie : un an, ou jusqu'au premier objet qui vole."
	},
	"roulements": {
	 "name": "Roulements à billes perdues",
	 "desc": "Le tapis démarre et s'arrête plus vite : moins de temps perdu à chaque départ.",
	 "flavor": "Les billes sont fournies. Les nerfs, non."
	},
	"moteur_auto": {
	 "name": "Pilote automatique du tapis",
	 "desc": "Le tapis avance seul, à 20 % de sa vitesse max par niveau : tu cherches sans rien tenir.",
	 "flavor": "Il avance tout seul. Toi, tu regardes, c'est le métier."
	},
	"etiqueteuse": {
	 "name": "Étiqueteuse compulsive",
	 "desc": "Le nom des objets reste affiché sans survol : plus besoin de les viser un par un.",
	 "flavor": "Elle a étiqueté le chat. Le chat conteste."
	},
	"oreille": {
	 "name": "Cornet acoustique indiscret",
	 "desc": "Écoute l'âme à ta place : l'indice arrive seul après 4 s, puis 2 s, puis presque aussitôt.",
	 "flavor": "« Pardon ? » Ne le lui faites jamais répéter."
	},
	"bras": {
	 "name": "Bras de saisie, mains baladeuses",
	 "desc": "Un bras attrape l'objet attendu quand il passe devant lui. Plus fiable à chaque niveau : moins de clics.",
	 "flavor": "Ne confond presque plus un parapluie avec un flamant."
	},
	"chaise": {
	 "name": "Chaise ergonomique à roulettes",
	 "desc": "Les âmes patientent 3 s de plus par niveau avant de s'agacer : moins de récompense perdue.",
	 "flavor": "Dossier réglable. Remords non réglables."
	},
	"fiches": {
	 "name": "Fiches bristol premium",
	 "desc": "Demander le 2e indice (le précis) coûte 20 % de patience en moins par niveau.",
	 "flavor": "Classées par couleur, puis par humeur, puis par hasard."
	},
	"assurance": {
	 "name": "Assurance Oups Intégrale",
	 "desc": "Une erreur fait perdre moins de récompense : 20 % au départ, 3 points de moins par niveau.",
	 "flavor": "Ne couvre pas : les orages, les vols, l'enthousiasme."
	},
	"tampon_double": {
	 "name": "Tampon double face (recto-verso)",
	 "desc": "Chaque âme servie à la main rapporte 6 % d'Éclats d'Éther de plus par niveau.",
	 "flavor": "Les deux faces disent « Approuvé ». Personne n'a vérifié."
	},
	"encrier": {
	 "name": "Encrier à débit hystérique",
	 "desc": "Servir des âmes d'affilée fait monter un combo de récompense ; chaque niveau relève son plafond de 1.",
	 "flavor": "Cette encre tache. C'est un compliment."
	},
	"cafetiere": {
	 "name": "Machine à café vaguement hantée",
	 "desc": "Les âmes arrivent 6 % plus vite par niveau : moins d'attente entre deux clients.",
	 "flavor": "Elle gargouille en latin. Le café reste correct."
	},
	"plante": {
	 "name": "Plante grasse, vie rangée",
	 "desc": "+5 % de Poussière de nostalgie gagnée par niveau. Cette monnaie paie les compétences et la colle.",
	 "flavor": "Arrosage : jamais. Elle s'en sort, contrairement à nous."
	},
	"mug": {
	 "name": "Tasse fumante (en CDI)",
	 "desc": "Jeu fermé, tu produis +5 points de plus par niveau (20 % de base) : plus d'Éclats d'Éther à ton retour.",
	 "flavor": "Inscription : « Meilleur collègue ». Offerte par lui-même."
	},
	"chat": {
	 "name": "Chat de bureau, titulaire",
	 "desc": "Chaque âme servie à la main rapporte 5 % de plus par niveau. Caresse-le : ça rapporte un peu.",
	 "flavor": "Il ne travaille pas. Il supervise. Les deux sont rémunérés."
	},
	"colle_rapide": {
	 "name": "Colle à prise rapide",
	 "desc": "Les réparations de l'Atelier vont 20 % plus vite par niveau : l'objet et l'âme repartent plus tôt.",
	 "flavor": "Séchage : le temps de dire « ça tient ». Ça tient."
	},
	"colle_econome": {
	 "name": "Colle diluée",
	 "desc": "La colle consomme 12 % de Poussière de nostalgie en moins par niveau : tu en gardes pour les compétences.",
	 "flavor": "Un peu d'eau, un peu de foi. Le stagiaire n'a rien vu."
	},
	"stagiaire_assembleur": {
	 "name": "Stagiaire assembleur",
	 "desc": "Pose seul les fragments d'un objet brisé : un toutes les 12 s, puis 7 s, puis 3,5 s. Attend d'avoir assez de Poussière de nostalgie.",
	 "flavor": "Il n'a pas de mains. Il s'en sort très bien."
	}
}
const FLOORS := [
	{
	 "name": "Guichet d'Accueil, sans accueil",
	 "desc": "Production de base : des fonctionnaires tamponnent des âmes sans lever les yeux, ni le menton."
	},
	{
	 "name": "Tri Magnétique, aimant à intrus",
	 "desc": "Retire du tapis des objets sans rapport avec l'âme : 1 de plus tous les 10 niveaux, jusqu'à 25 % des intrus au maximum."
	},
	{
	 "name": "Atelier de Colle Astrale",
	 "desc": "Des stagiaires squelettes recollent les objets cassés : +1 stagiaire et réparations plus rapides par niveau. Débloque les Dossiers Prioritaires."
	},
	{
	 "name": "Les Tubes Pneumatiques (pshhh)",
	 "desc": "Les âmes arrivent deux fois plus vite (attente divisée par 2). Une capsule s'est perdue, elle va bien."
	},
	{
	 "name": "Archives (très poussiéreuses)",
	 "desc": "Les Éclats d'Éther non dépensés rapportent des intérêts : jusqu'à +100 % de production. Thésauriser, c'est du travail."
	},
	{
	 "name": "Bureau des Rêves Oubliés (Bourse)",
	 "desc": "La valeur des émotions monte et descend : une âme de l'émotion la plus chère rapporte plus. Pas de panique."
	},
	{
	 "name": "Service des Amours Manquées",
	 "desc": "Sers d'affilée deux âmes d'émotions voisines (Joie et Espoir, Regret et Fierté) : récompense multipliée. Cupidon a démissionné."
	},
	{
	 "name": "Bureau de la Direction (moquette)",
	 "desc": "Là où se signent les réincarnations : une fois acheté, tu peux tout recommencer contre des Tampons Karmiques. Fauteuil non inclus."
	}
]
const NAV := {
	"Atelier": "Là où les objets se font réparer et les stagiaires se font oublier.",
	"Compétences": "Apprends des trucs. Oui, au bureau. Non, pas d'attestation.",
	"Dossiers": "Des âmes, des histoires, des biscuits cités. Ça sent le carton.",
	"Registre": "Le grand livre de tout ce que tu as fait. Il te trouve très travailleur.",
	"Direction": "Frappe avant d'entrer. Le thé est froid, c'est volontaire.",
	"Coffre": "Fermé à clé. La clé est dans un tiroir. Le tiroir est fermé.",
	"Cycles": "Recommence tout, en mieux. Comme un lundi, mais cosmique.",
	"Réglages": "Un rouage. Il tourne, il règle, il ne juge pas. Dis-lui merci.",
	"Immeuble": "Huit étages d'ascenseur réticent. Prévois des chaussons.",
	"Améliorations": "Tout ce qu'on peut acheter pour travailler un peu moins dur."
}
const BUY_LINES := [
	"Acheté. Le comptable a pleuré.",
	"Hop. Le budget a eu un petit malaise.",
	"C'est signé. Même l'encre est surprise.",
	"Validé en triple exemplaire, sans avoir lu.",
	"Ça brille. Un stagiaire applaudit mollement.",
	"Paf. Un tampon est tombé par terre de joie.",
	"Le Directeur a levé un sourcil. Un record.",
	"Reçu en trois exemplaires, perdu en deux.",
	"Le tube pneumatique a fait « pshhh » de plaisir.",
	"Un squelette a fait un pouce. L'autre aussi.",
	"Commande passée. L'au-delà ne rembourse pas.",
	"Excellent choix. Ou pas. Trop tard.",
	"Encaissé. Le tiroir-caisse a fredonné.",
	"Un classeur a applaudi. Avec ses tiroirs.",
	"C'est fait. Ça fait du bien et du bruit.",
	"Facture classée sans suite, comme les autres.",
	"Le chat a regardé. Ça compte comme une approbation.",
	"Tampon « Approuvé ». Pour une fois, sans erreur.",
	"Voilà. Le guichet est très légèrement plus chic.",
	"Payé en Éclats. La monnaie qui sent la lavande.",
	"Le formulaire a dit « Merci ». Il n'a jamais fait ça.",
	"Un stagiaire squelette a perdu un os de joie.",
	"Ding ! C'est le bruit du bonheur administratif.",
	"Dépense validée par personne en particulier.",
	"Le coffre-fort du service a toussé poliment.",
	"Même le plafond a hoché la tête.",
	"Ta dépense est enregistrée. Elle est contente.",
	"Un trombone s'est redressé. C'est rare.",
	"Livraison express. Un colis, un soupir, un tampon.",
	"La plante a ouvert un œil. Elle n'a pas d'yeux.",
	"Achat confirmé. Tout le bureau fait semblant de ne pas avoir vu.",
	"Joli. Le budget a juré qu'il n'en parlerait pas.",
	"L'imprimante a craché un reçu et un sourire.",
	"Zut, c'est trop bien. Encore ?",
	"Un huissier fantôme a signé en bas de page.",
	"Le Directeur n'a rien contre. Ni pour. Un exploit.",
	"Plouf. Un petit tas d'Éclats a quitté le navire.",
	"La tasse fume d'un air approbateur.",
	"Mission accomplie, sauf pour le porte-monnaie.",
	"C'est dans la boîte. La boîte est contente.",
	"Le tapis a ronronné. Ou c'était le moteur.",
	"Une capsule pneumatique est partie le dire à tout le monde.",
	"Ça tamponne mieux déjà. On le sent dans les poignets.",
	"Commande en route. Prévoir une éternité de livraison.",
	"Le comptable a mis ses lunettes pour pleurer.",
	"Bravo. Le service des réclamations te salue.",
	"Voilà, c'est acheté. Un tiroir s'est ouvert tout seul.",
	"La lampe a clignoté. C'était un oui.",
	"Un classeur a changé de place pour mieux voir.",
	"Superbe. On l'a mis sur la liste « Plus tard ». Pardon, « Fait ».",
	"Le guichet vient de gagner un point de dignité.",
	"Quelqu'un a crié « Bravo ! » depuis le tube 3.",
	"L'horloge a fait tic. Puis tac. Sommet de la soirée.",
	"Tu as acheté. Les Éclats ont dit « au revoir ».",
	"Notification interne : tu es formidable. Signé : le tapis.",
	"Un parapluie perdu applaudit sur le tapis.",
	"Livré avec un mode d'emploi en latin et en onomatopées.",
	"Tout s'est bien passé. Rien n'a pris feu.",
	"Opération réussie. Le patient n'était pas malade.",
	"Un stagiaire a pris des notes. Illisibles.",
	"Le tampon a dit : « Allez, c'est bon. »",
	"Un autre achat. On finirait par y croire.",
	"C'est acheté, c'est rangé, c'est tamponné.",
	"Bruit de caisse enregistreuse, bruit de fantôme heureux.",
	"Une petite fanfare est passée. Personne ne sait d'où.",
	"L'au-delà a un peu de monnaie à rendre. Il garde.",
	"Pas de réclamation possible. C'est un plaisir.",
	"Ça fait plaisir, ça fait « clac », ça fait du bien.",
	"Le chat a bâillé. Compliment suprême.",
	"On a aussi pris un sac. Il est vide. Il est joli.",
	"Excellente trouvaille. Elle était sous le bureau.",
	"Une âme a dit « merci » de loin. Ça compte.",
	"Le dossier est classé « Satisfaisant ». C'est neuf.",
	"Quelqu'un a laissé une pièce dans le tiroir. C'est toi.",
	"Le guichet frétille. Il ne l'avouera pas.",
	"Hourra, en minuscule. Hourra, quand même.",
	"Un os de stagiaire a claqué dans un tope-là.",
	"La machine à café a gargouillé un « bien joué ».",
	"Dernier recours : tamponner pour fêter ça.",
	"Parfait. Vingt-quatre heures de bonheur garanti. Environ.",
	"Chéquier signé. C'est du pur Éclat, ça.",
	"Les formulaires ont fait la ola. Un par un."
]
const HUD_CAPTIONS := [
	"Éclats d'Éther",
]
const EGGS := {
	"clock": [
	 "Elle indique 4h04. Elle a toujours indiqué 4h04. C'est une pendule très constante.",
	 "Tic. Tac. Tic. Elle fait semblant de vivre.",
	 "Tu regardes l'heure ? Ici, l'heure est un avis, pas un fait.",
	 "Elle a failli avancer de dix minutes. Elle s'est ravisée. Elle tient à son heure.",
	 "Un stagiaire a voulu la remonter avec un os. Elle a refusé, poliment.",
	 "Elle n'avance pas, elle ne retarde pas. Elle a choisi son camp, et c'est 4h04.",
	 "Si tu la fixes, le temps passe. Si tu t'en vas aussi. Choisis ton camp.",
	 "Elle affiche 4h04, encore. C'est ça, la ponctualité."
	],
	"window": [
	 "La lune te regarde. Elle a l'air de s'ennuyer, elle aussi.",
	 "Dehors, la lune. Dedans, toi. Match nul.",
	 "Elle ne bouge pas. C'est une photo. Ou une très lente lune.",
	 "Un hibou est passé. Il a vu les formulaires. Il a rebroussé chemin.",
	 "La vitre est sale. Côté lune. Ça dit tout de la maison.",
	 "Un nuage a fait coucou. Il a été renvoyé en commission.",
	 "On a demandé à la lune de baisser un peu. Elle a dit « non, c'est mon métier ».",
	 "Elle dort quand tu dors. Elle reste là quand tu pars. Ça s'appelle un contrat."
	],
	"lamp": [
	 "Elle se balance. Toute seule. Sans demander l'avis des courants d'air.",
	 "Ça tient avec un fil. Un seul. Le fil est très fier.",
	 "Un papillon de nuit lui a fait la cour. Elle a dit non, elle est mariée au plafond.",
	 "Tu l'as touchée ? Elle fait la timide. Elle oscille.",
	 "Elle éclaire le bureau en public et en privé. Aucune différence.",
	 "Si elle tombe, c'est une expérience. Si elle ne tombe pas, c'est une réussite.",
	 "Elle ne grésille pas. Elle chante bas. Écoute.",
	 "Elle clignote quand on parle d'elle. Tout à fait normal."
	],
	"plant_wall": [
	 "Elle pousse sur le classeur. Elle a trouvé son rayon.",
	 "Elle fait de la photosynthèse avec la lampe. C'est de la triche.",
	 "Quelqu'un lui parle tous les soirs. Elle n'a toujours rien répondu.",
	 "Un trombone s'est caché dedans. Il ne veut pas qu'on le cherche.",
	 "Elle a vu des choses. Elle ne dira rien. Elle est une plante.",
	 "Une feuille est tombée sur un dossier. Le dossier a été classé « végétal ».",
	 "Elle penche vers le chat. Elle est amoureuse, mais pas du bon côté.",
	 "Elle n'a besoin de personne. Elle a besoin de lumière. C'est presque pareil."
	],
	"cabinet_left": [
	 "Il est fermé. Il est plein de papiers. Il a l'air content de lui.",
	 "Tiroir du haut : des dossiers. Tiroir du bas : des dossiers. Tiroir du milieu : un sandwich.",
	 "Il grince. C'est son accent.",
	 "Un dossier a essayé de s'enfuir. Il est revenu, il avait faim.",
	 "« Classé sans suite » : l'étiquette est collée de travers depuis la dernière réorganisation.",
	 "Le classeur de gauche est jaloux de celui de droite. Il est plus rempli.",
	 "Il y a une porte derrière. Elle ne mène nulle part. Elle est très ouverte.",
	 "Il a avalé trois cents formulaires aujourd'hui. Il rote un peu."
	],
	"cabinet_right": [
	 "Le classeur de droite est plus sérieux. Il ne grince pas. Il boude.",
	 "Il contient des dossiers sur des dossiers. Il est un peu méta.",
	 "Tiroir 3 : « Divers ». Tiroir 4 : « Divers 2 ». Tiroir 5 : n'existe pas.",
	 "Il a l'air solide. Il a surtout l'air de ne rien dire.",
	 "Une araignée y a fait ses archives personnelles. Elle est très organisée.",
	 "Il se prend pour une armoire. Il est en métal. On ne lui dit rien.",
	 "Tu tires, il résiste. Tu pousses, il résiste. Il est syndiqué.",
	 "Il a trois tiroirs vides et se sent plein. C'est une belle philosophie."
	],
	"poster": [
	 "« Veuillez patienter. » Ça fait très longtemps. On a pris des notes.",
	 "L'affiche est neuve. Elle est collée là depuis l'ouverture.",
	 "Elle ne dit pas combien de temps. Elle dit juste « patienter ». C'est du courage.",
	 "Quelqu'un a gribouillé « Merci » à côté. C'est une réponse.",
	 "Si tu patientes assez, un deuxième poster apparaît. Il dit : « Encore ».",
	 "On vient de mettre à jour : « Veuillez patienter (version bêta) ».",
	 "Ce poster est en retard pour sa propre patience. Ça arrive.",
	 "Patience terminée. Il reste un petit peu de patience. Elle est sous la chaise."
	],
	"sign": [
	 "GUICHET 404 : page non trouvée. Mais on sait où on est, on y est.",
	 "Erreur 404 : guichet trouvé. Âme en cours de recherche.",
	 "404 : l'objet est introuvable. C'est le but de la maison.",
	 "Si tu cherches un autre guichet, c'est 404. Et le 403 est interdit.",
	 "Ici, on ne cherche pas les erreurs. On les range par ordre alphabétique.",
	 "« 404 » veut dire que ça manque. Alors on s'est mis à ranger ce qui manque.",
	 "Le panneau est tout neuf. Il a déjà eu 404 relectures.",
	 "Ceci n'est pas une erreur. C'est une adresse. C'est très différent, en théorie."
	],
	"stamp": [
	 "Ploc. C'est le bruit de la décision.",
	 "Ploc, ploc. Le deuxième est pour le plaisir.",
	 "Il y a de l'encre dessus. Elle est un peu sèche. Elle a connu des temps meilleurs.",
	 "On l'a utilisé sur un sandwich une fois. Le sandwich est classé.",
	 "Il aime tamponner. Il n'aime pas être tamponné. Contradiction connue.",
	 "Un jour, il s'est tamponné lui-même. Il n'a plus jamais eu le même poignet.",
	 "Ne le lâche pas. Il tamponne tout ce qu'il voit, même ton café.",
	 "Ploc. C'est signé. Tu es très officiel, tout à coup."
	],
	"ee_counter": [
	 "Ça compte. C'est tout ce qu'on lui demande.",
	 "Ça monte. Tu ne vois rien, mais ça monte.",
	 "Si tu cliques dessus, ça ne monte pas plus vite. On a testé.",
	 "Il a une petite fierté : il n'a jamais baissé tout seul.",
	 "Il tremble un peu quand tu dépenses. C'est normal, c'est un compteur.",
	 "Un stagiaire le polit chaque nuit avec un os. Il brille.",
	 "Ce compteur sait des choses sur toi. Tu es du genre à cliquer.",
	 "Il en a vu passer, des Éclats. Il ne se souvient que de toi."
	],
	"building_title": [
	 "Le titre est en gras. L'immeuble est en retard.",
	 "« L'Immeuble » : c'est un nom, un titre et un avertissement.",
	 "Il a un ascenseur. L'ascenseur a un bouton. Le bouton a un avis.",
	 "Huit étages, un titre, zéro plan d'évacuation.",
	 "Le titre vieillit mieux que le plâtre.",
	 "On lui a proposé un autre nom. Il a répondu : « Je suis déjà Immeuble ».",
	 "Il porte fièrement sa majuscule. C'est tout ce qu'il possède.",
	 "Si tu cliques assez, il s'appelle « Le Grand Immeuble ». Pas aujourd'hui."
	],
	"gear": [
	 "Il tourne. Il règle. Il s'en fiche. Un vrai professionnel.",
	 "Un rouage : il tourne rond, dans tous les sens du terme.",
	 "Tu veux régler quoi ? Le volume ? Le temps ? Le chat ? On ne règle pas le chat.",
	 "Il grince. Ça veut dire qu'il est vivant. Ou qu'il a besoin d'huile.",
	 "Réglages : l'art de changer des choses pour rien. Mais avec style.",
	 "Il demande depuis longtemps un petit pot d'huile. On lui offre des clics.",
	 "Un deuxième rouage veut le rejoindre. Il refuse. Il est exclusif.",
	 "Il fait « clic ». C'est tout. C'est assez."
	],
	"pet_cat": [
	 "Prrr. Ça veut dire « oui, continue ».",
	 "Prrrr. Il ronronne comme un petit moteur à pitié.",
	 "Il a fermé les yeux. Il a ouvert une patte. Il réclame un tribut.",
	 "Ronron, ronron. Il dit que tu es le meilleur employé. Il n'en a pas vu d'autre.",
	 "Il t'a mordu doucement. C'est une marque d'affection. Aïe.",
	 "Il se frotte contre le tampon. Il y a de l'encre sur le chat. Le chat est maintenant officiel.",
	 "Un ronron grave comme une ancienne imprimante. Tout le bureau le sent.",
	 "Il s'est endormi. Tu ne bouges plus. C'est l'ordre du jour. C'est la seule tâche."
	],
	"desk_plant": [
	 "Elle tient debout. Sans toi, elle serait par terre. Sans elle, tu serais triste.",
	 "Une plante de bureau, sans histoire, sans plainte. Un modèle.",
	 "Elle a besoin d'eau. Elle le sait. Elle ne dit rien. C'est la dignité.",
	 "Une feuille a jauni : c'est la fin de l'été. Il n'y a pas d'été ici.",
	 "Elle est en pot. Elle ne l'a pas choisi. Elle a tout accepté.",
	 "Elle fait de la photosynthèse avec la lampe. Même sujet que sa cousine, même avis.",
	 "Elle te regarde travailler. Tu ne l'as pas vue. Elle est discrète, c'est sa force.",
	 "Elle pousse d'un millimètre par siècle. Elle est en avance."
	],
	"desk_mug": [
	 "Elle fume. Quelque chose y a infusé. Probablement du temps.",
	 "Elle est chaude. Elle ne refroidit jamais. Ne cherche pas pourquoi.",
	 "Il y a écrit « Meilleur collègue ». Quelqu'un l'a écrit pour lui-même.",
	 "Un petit nuage de vapeur forme un visage. Il a l'air d'avoir une question.",
	 "Tu bois ? Non. Tu regardes. C'est un peu la même chose, mais sans brûlure.",
	 "Ça sent le café, la poussière et un tout petit peu la nostalgie.",
	 "Une cuillère s'y est endormie depuis mardi. Personne n'ose la réveiller.",
	 "Elle est vide. Elle fume encore. C'est ça, l'esprit de l'entreprise."
	],
	"belt_button": [
	 "Clac. Le tapis avance. Il a l'air d'accord.",
	 "Un gros bouton rouge. Rien n'explose. On le regrette un peu.",
	 "Clac, clac. Le tapis rit. Un peu. Pas fort.",
	 "Chaque clic nourrit un stagiaire. Pas du tout vrai, mais c'est mignon.",
	 "Tu aimes ce bouton. Il le sent. Il fait « bip » pour te remercier.",
	 "Il a été inventé pour avancer. Il y met toute son âme. Il en manque, d'âme.",
	 "Le bouton demande à ce qu'on arrête. C'est faux. Il adore.",
	 "Clac. Encore. Clac. On va finir par l'user. Ça lui fait plaisir."
	],
	"konami": [
	 "↑↑↓↓←→←→BA : les squelettes dansent. Un seul ne comprend pas la chorégraphie.",
	 "Trente vies bonus ! Ici, on n'en a qu'une et elle est administrative.",
	 "Le tapis fait la fête. Le Directeur fait semblant de dormir.",
	 "Un stagiaire a trouvé une vie en plus. Il l'a déposée au service des objets trouvés.",
	 "Code de triche détecté. Le tampon se met à vibrer : il pense que tu triches. Il adore.",
	 "Tous les classeurs ouvrent leurs tiroirs et applaudissent. Un seul dossier s'envole.",
	 "Le chat te regarde. Il connaît ce code depuis 1986. Il ne dit rien.",
	 "Félicitations. Tu n'as rien gagné. C'est exactement ça, le Konami."
	],
	"word_chat": [
	 "Miaou ? Quelqu'un a dit « chat » ? Le chat de bureau arrive à pas de velours.",
	 "Tu as tapé « chat ». Ça marche. Le chat a levé une oreille.",
	 "Il t'a entendu. Il fait semblant du contraire.",
	 "Un chat apparaît. Il n'a pas de rendez-vous. Il s'invite.",
	 "Il est monté sur le clavier. Maintenant ça écrit « jjjjjjjjjj ».",
	 "Les chats ne répondent jamais quand on les appelle, sauf s'ils ont décidé de le faire.",
	 "Tu as dit « chat ». Il en a profité pour se faire caresser. Une bonne affaire.",
	 "Il fait ronron. C'est la fin du mot, et le début de la sieste."
	],
	"ghost_cat": [
	 "Il dort. Il a décidé que le monde pouvait se débrouiller sans lui. Il a raison.",
	 "Il a neuf vies et il fait la sieste dans chacune. Une organisation exemplaire.",
	 "Un chat fantôme qui dort : le seul métier où l'on est déjà expert.",
	 "Il dort sur l'horloge. Résultat : l'heure ne bouge plus. Merci, monsieur le chat.",
	 "Il ronronne si fort que les dossiers se rangent tout seuls. Presque.",
	 "Il a ouvert un œil, t'a jugé digne de rester, et s'est rendormi. Honneur rare.",
	 "Meilleur employé du bureau : zéro réclamation, zéro retard, mille siestes.",
	 "Il rêve d'un poisson fantôme, énorme, qui se laisse faire. Il sourit dans son sommeil.",
	 "Tu as dérangé le roi du bureau. Il t'accorde un ronron. Prends-le, c'est rare.",
	 "Il t'a salué d'un battement de moustache. C'est presque un câlin.",
	 "Il a vérifié ses moustaches : toutes en place. La journée peut commencer. Dans six heures.",
	 "Un chat noir qui passe, c'est la poisse. Un chat noir qui dort, c'est un porte-bonheur.",
	 "Il fait la sieste avec tant de talent que l'horloge en est jalouse.",
	 "Il a rendez-vous avec une sieste importante. Il ne la manquerait pour rien au monde.",
	 "Il pétrit l'air en dormant. Il prépare la pâte du paradis des croquettes.",
	 "Son bilan de compétences : dormir, ronronner, surveiller les mouches. Excellent partout.",
	 "Il refuse de se pousser. C'est l'horloge qui s'est adaptée.",
	 "Sa queue pend et indique l'heure à sa façon : « bientôt le déjeuner ».",
	 "Pas de poils, un halo. C'est plus chic, et ça ne laisse rien sur les dossiers.",
	 "Pause café du chat : il dort sur l'horloge. Pause déjeuner du chat : idem.",
	 "Il rêve qu'il chasse des dossiers. Il les attrape tous, il n'en fait rien. Parfait.",
	 "Chat noir, horloge blanche, sieste en noir et blanc. Très chic.",
	 "Écoute bien : il ronronne en 4/4. Un chat qui a le sens du rythme.",
	 "Il a décidé qu'aujourd'hui était un jour à ne rien faire. Comme hier. Et demain.",
	 "Un chat fantôme ne fait aucun bruit, dit-on. Lui fait « prrr » avec beaucoup de discrétion.",
	 "Il a le meilleur poste de l'immeuble : vue sur tout, aucune responsabilité."
	]
}
