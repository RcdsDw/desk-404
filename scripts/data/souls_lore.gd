class_name SoulsLore
extends RefCounted
## Fiches d'âme ordinaires (voir docs/NARRATION.md §7 et docs/CONTRAT.md).
## Le sexe est tiré d'abord, puis tout est accordé via des jetons :
##   {a|b} -> a (masculin) ou b (féminin), ex. Mort{|e}, {il|elle}, {Il|Elle}
##   {o} -> "la montre"   {O} -> "La montre"   {n} -> "montre"
## Jamais de {o}, {O} ni {n} dans une ligne d'objet ou une cause : la fiche les montre dès le premier indice, pendant la
## recherche sur le tapis, et le nom donnerait la réponse. L'objet y passe par un pronom (objets 0 à 7, tous féminins) ou par
## une désignation vague (« son trésor », « la chose », « sa trouvaille »). Vérifié par `dev/personas_test`.
## Préfixes de cause : "o:" réservé aux âges avancés (78+), "y:" aux jeunes (30-), "m:" aux moins de 65 ans, "a:" aux 50+ (valable aussi pour les lignes d'objet).
## Métiers : "masculin|féminin|groupes|classe d'âge" (féminin vide = épicène ; groupes séparés par des virgules).
## Classes d'âge : y = 19-27, o = 66-96, s = 35-66, f = 30-88 (indépendants), vide = 23-66.
## Place sur la fiche, mesurée à 14 px par `dev/personas_test` : la cause avec son libellé, deux lignes ; la ligne d'objet,
## deux ; l'objet brisé, une seule ; la remarque de service, deux lignes manuscrites. Au-delà, la fiche déborde.

const OBJ := [
	"la balle", "la boîte à musique", "la montre", "la lettre",
	"la médaille", "la plume", "la clé", "la pousse",
	# 8 à 59 : les autres objets ordinaires (même ordre que ItemsData.ITEMS). Leurs fiches n'emploient que des lignes sans accord sur l'objet.
	"le pot de confiture", "le ballon de baudruche", "la toupie", "le parapluie à pois", "le tire-bouchon", "le cadre photo vide",
	"l'écharpe tricotée", "le disque rayé", "la tasse ébréchée", "le billet de train", "la coupe en étain", "le diplôme roulé",
	"le chapeau haut-de-forme", "l'épingle de cravate", "l'écusson de scout", "le sablier", "la valise cabossée", "le billet de loterie",
	"la bougie", "la carte au trésor", "le cornet de glace", "le singe à cymbales", "le sifflet", "le chapeau de fête",
	"la marionnette", "la boule à neige", "le moulin à vent en papier", "les cartes à jouer", "le bouquet séché", "le gant dépareillé",
	"le réveil arrêté", "l'ours en peluche usé", "la pipe éteinte", "le journal intime à cadenas", "la boîte de chocolats vide", "la pantoufle trouée",
	"l'épée de duelliste", "la couronne en carton", "le monocle", "la chevalière", "le premier roman", "le sceau de cire",
	"la palette de peintre", "le blason", "le fer à cheval", "le trèfle à quatre feuilles", "l'étoile en papier", "la mappemonde",
	"le billet d'avion", "le nid d'oiseau", "la bouteille à la mer", "l'ancre",
]
const OBJ_N := [
	"balle", "boîte à musique", "montre", "lettre",
	"médaille", "plume", "clé", "pousse",
	"pot de confiture", "ballon de baudruche", "toupie", "parapluie à pois", "tire-bouchon", "cadre photo vide",
	"écharpe tricotée", "disque rayé", "tasse ébréchée", "billet de train", "coupe en étain", "diplôme roulé",
	"chapeau haut-de-forme", "épingle de cravate", "écusson de scout", "sablier", "valise cabossée", "billet de loterie",
	"bougie", "carte au trésor", "cornet de glace", "singe à cymbales", "sifflet", "chapeau de fête",
	"marionnette", "boule à neige", "moulin à vent en papier", "cartes à jouer", "bouquet séché", "gant dépareillé",
	"réveil arrêté", "ours en peluche usé", "pipe éteinte", "journal intime à cadenas", "boîte de chocolats vide", "pantoufle trouée",
	"épée de duelliste", "couronne en carton", "monocle", "chevalière", "premier roman", "sceau de cire",
	"palette de peintre", "blason", "fer à cheval", "trèfle à quatre feuilles", "étoile en papier", "mappemonde",
	"billet d'avion", "nid d'oiseau", "bouteille à la mer", "ancre",
]

const FIRST_F := [
	"Josette", "Yvonne", "Odile", "Mélanie", "Ghislaine", "Paulette", "Noémie", "Fatou", "Aïcha", "Leïla",
	"Samia", "Nadia", "Yasmine", "Carmen", "Lucia", "Marta", "Ingrid", "Greta", "Anya", "Katarina",
	"Olga", "Irina", "Svetlana", "Mei", "Akiko", "Yuki", "Sakura", "Priya", "Anjali", "Divya",
	"Amara", "Zainab", "Ngozi", "Thérèse", "Berthe", "Lucette", "Marguerite", "Huguette", "Georgette", "Denise",
	"Monique", "Nicole", "Chantal", "Sylvie", "Sandrine", "Nathalie", "Stéphanie", "Laetitia", "Aurélie", "Camille",
	"Margaux", "Chloé", "Manon", "Jade", "Louise", "Alice", "Juliette", "Capucine", "Solène", "Élodie",
	"Agathe", "Blanche", "Clémence", "Eugénie", "Fanny", "Gabrielle", "Héloïse", "Isabelle", "Jacqueline", "Lucienne",
	"Madeleine", "Ninon", "Ophélie", "Pénélope", "Quitterie", "Rolande", "Sabine", "Tatiana", "Ursule", "Violette",
	"Wanda", "Yolande", "Zélie", "Bérénice", "Cécile", "Delphine", "Edwige", "Francine", "Gwenaëlle", "Hortense",
	"Irène", "Justine", "Katia", "Lina", "Maëlle", "Nelly", "Océane", "Pauline", "Rita", "Sofia",
]
const FIRST_M := [
	"Marcel", "Gaston", "Basile", "Lucien", "Roger", "Mourad", "Raymond", "Fernand", "Armand", "Lionel",
	"Jean-Paul", "Pierre", "Jacques", "André", "Albert", "Maurice", "Henri", "Édouard", "Théodore", "Casimir",
	"Ernest", "Fabien", "Gérard", "Hervé", "Jérôme", "Kévin", "Ludovic", "Nicolas", "Olivier", "Patrick",
	"Quentin", "Rémi", "Sébastien", "Thibault", "Valentin", "Yannick", "Zacharie", "Abdel", "Karim", "Youssef",
	"Omar", "Idriss", "Samir", "Rachid", "Amadou", "Moussa", "Kofi", "Chinedu", "Tomasz", "Piotr",
	"Dmitri", "Ivan", "Boris", "Stefan", "Luca", "Matteo", "Paolo", "Giuseppe", "Enzo", "Carlos",
	"Javier", "Diego", "Luis", "Hiro", "Kenji", "Takeshi", "Wei", "Arjun", "Ravi", "Anil",
	"Sven", "Lars", "Henrik", "Mikael", "Bastien", "Cyril", "Damien", "Eliott", "Fabrice", "Grégoire",
	"Hippolyte", "Isidore", "Jules", "Kléber", "Maxime", "Noël", "Oscar", "Prosper", "Raphaël", "Silvère",
	"Tristan", "Ulysse", "Vincent", "Wilfrid", "Xavier", "Yves", "Augustin", "Bertrand", "Clément", "Denis",
	"Étienne", "Florian",
]
const LASTS := [
	"Dupré", "Lemaire", "Faure", "Bastide", "Morel", "Girard", "Roussel", "Fournier", "Mercier", "Blanchard",
	"Gauthier", "Chevalier", "Perrin", "Lambert", "Masson", "Bonnet", "Rousseau", "Muller", "Lefèvre", "Leroy",
	"Moreau", "Laurent", "Michel", "Garnier", "Dupuis", "Boyer", "Renard", "Collin", "Charpentier", "Lopez",
	"Garcia", "Martinez", "Rossi", "Ferrari", "Esposito", "Bianchi", "Kowalski", "Nowak", "Novak", "Petrov",
	"Ivanov", "Schmidt", "Weber", "Fischer", "Becker", "Hoffmann", "Jansen", "De Smet", "Peeters", "Van Damme",
	"Haddad", "Mansouri", "Belkacem", "Traoré", "Diallo", "Camara", "Diop", "Sow", "Koné", "Okafor",
	"Nakamura", "Tanaka", "Watanabe", "Sato", "Chen", "Wang", "Nguyen", "Tran", "Patel", "Sharma",
	"Kumar", "Singh", "Andersen", "Larsen", "Svensson", "Lindgren", "O'Brien", "Murphy", "MacLeod", "Campbell",
	"Thompson", "Clarke", "Pereira", "Silva", "Costa", "Almeida", "Oliveira", "Carvalho", "Papadakis", "Stavrou",
	"Larcher", "Pasquier", "Rochefort", "Beaumont", "Chabert", "Delmas", "Fabre", "Gaillard", "Hamon", "Imbert",
	"Joly", "Klein", "Lacombe", "Maillard", "Navarro", "Pichon", "Rolland", "Sauvage", "Tessier", "Urbain",
	"Vidal", "Weiss", "Zimmer", "Aubert", "Barbier", "Cordier", "Dumont", "Granger", "Hébert", "Jacquet",
	"Lacroix", "Marty", "Brun", "Colin", "Deschamps", "Guérin", "Leclerc", "Meunier", "Noiret", "Pagès",
	"Roux", "Sabatier", "Thibaudet", "Vallet", "Berthier",
]

const JOBS := [
	"Boulanger|Boulangère|bake|", "Pâtissier|Pâtissière|bake|", "Apprenti boulanger|Apprentie boulangère|bake|y",
	"Cuisinier|Cuisinière|cook|", "Cantinier|Cantinière|cook|", "Traiteur||cook|", "Crêpier|Crêpière|crepe|",
	"Boucher|Bouchère|butch|", "Fromager|Fromagère|cheese|", "Sommelier|Sommelière|wine|",
	"Marchand de glaces|Marchande de glaces|ice|", "Serveur intérimaire|Serveuse intérimaire|waiter|y",
	"Comptable||desk,acct|", "Secrétaire||desk|", "Assureur|Assureuse|desk|", "Notaire||desk|s",
	"Agent immobilier|Agente immobilière|desk|", "Employé de bureau|Employée de bureau|desk|",
	"Conseiller financier|Conseillère financière|desk|s", "Gestionnaire de stock||stock|", "Standardiste||phone|",
	"Démarcheur|Démarcheuse|canvass|", "Contrôleur de gestion|Contrôleuse de gestion|desk,acct|s",
	"Ingénieur qualité|Ingénieure qualité|desk|s", "Technicien informatique|Technicienne informatique|desk|",
	"Greffier|Greffière|desk|s", "Stagiaire en communication||desk|y", "Jeune diplômé|Jeune diplômée|desk|y",
	"Conseiller d'orientation|Conseillère d'orientation|advice|s",
	"Contrôleur de train|Contrôleuse de train|rail|", "Cheminot|Cheminote|rail|", "Chauffeur de bus|Chauffeuse de bus|drive|",
	"Chauffeur de taxi|Chauffeuse de taxi|drive|", "Routier|Routière|drive|", "Pilote de ligne||air|s",
	"Livreur|Livreuse|deliver|", "Livreur à vélo|Livreuse à vélo|deliver|y", "Facteur|Factrice|deliver|",
	"Batelier|Batelière|boat|", "Aiguilleur|Aiguilleuse||", "Agent de piste||ramp|",
	"Menuisier|Menuisière|wood|", "Ébéniste||wood|", "Serrurier|Serrurière|lock|", "Apprenti serrurier|Apprentie serrurière|lock|y",
	"Plombier-chauffagiste|Plombière-chauffagiste|plumb|", "Électricien|Électricienne|elec|",
	"Couvreur|Couvreuse|build|", "Maçon|Maçonne|build|", "Peintre en bâtiment||build|", "Carreleur|Carreleuse|build|",
	"Vitrier|Vitrière|build|", "Cordonnier|Cordonnière|shoe|", "Horloger|Horlogère|clock|", "Forgeron|Forgeronne|forge|",
	"Instituteur|Institutrice|teach|", "Professeur de maths|Professeure de maths|teach|s",
	"Directeur d'école|Directrice d'école|teach|s", "Surveillant|Surveillante|proctor|", "Bibliothécaire||books|",
	"Professeur de musique|Professeure de musique|music|",
	"Étudiant en droit|Étudiante en droit|student|y", "Étudiant en lettres|Étudiante en lettres|student|y",
	"Doctorant|Doctorante|student|y",
	"Jardinier|Jardinière|garden|f", "Paysagiste||garden|", "Apiculteur|Apicultrice|bee|f", "Pêcheur|Pêcheuse|fish|f",
	"Vigneron|Vigneronne|wine|", "Berger|Bergère|animals|", "Garde forestier|Garde forestière|forest|",
	"Agriculteur|Agricultrice|farm,animals|", "Éleveur de poules|Éleveuse de poules|animals|", "Maraîcher|Maraîchère|farm|",
	"Musicien|Musicienne|music,stage|f", "Chanteur lyrique|Chanteuse lyrique|music,stage|", "Accordéoniste||music,stage|f",
	"Comédien|Comédienne|stage|", "Clown||stage|", "Magicien|Magicienne|stage|",
	"Peintre||paint|f", "Illustrateur|Illustratrice|paint|", "Photographe||photo|", "Écrivain|Écrivaine|write|f",
	"Poète|Poétesse|write|f",
	"Libraire||books|", "Caissier|Caissière|till,sales,shop|", "Buraliste||till,shop|", "Pompiste||till|",
	"Vendeur de chaussures|Vendeuse de chaussures|sales,shop,shoe|", "Opticien|Opticienne|sales,shop|",
	"Pharmacien|Pharmacienne|pharm,shop|", "Fleuriste||flower,shop|", "Coiffeur|Coiffeuse|hair,shop|",
	"Antiquaire||junk|f", "Brocanteur|Brocanteuse|junk|f", "Gardien d'immeuble|Gardienne d'immeuble|porter|",
	"Concierge||porter|",
	"Arbitre||ref|", "Entraîneur de football|Entraîneuse de football|coach|", "Maître-nageur|Maître-nageuse|pool|",
	"Moniteur d'auto-école|Monitrice d'auto-école|dschool|", "Joueur de pétanque|Joueuse de pétanque|petanque|f",
	"Coureur de fond|Coureuse de fond|run|y",
	"Infirmier|Infirmière|care|", "Dentiste||care|", "Vétérinaire||care|", "Agent d'entretien|Agente d'entretien|clean|",
	"Policier municipal|Policière municipale|cop|", "Guide de musée||guide|", "Animateur de colonie|Animatrice de colonie|camp|y",
	"Capitaine de pédalo||pedal|", "Bénévole au club de bridge||bridge|o",
	"Retraité|Retraitée||o", "Ancien instituteur|Ancienne institutrice||o", "Ancien cheminot|Ancienne cheminote||o",
	"Grand-père de huit petits-enfants|Grand-mère de huit petits-enfants||o", "Rentier|Rentière||o",
	"Sans emploi, par conviction|||",
]

## Causes propres à un groupe de métiers (étiquettes). Un métier peut cumuler plusieurs groupes ("a,b") ;
## sans étiquette, il ne tire que dans le pool général (aucun lieu ni outil supposé). Tirées dans 40 % des cas.
const JOB_DEATHS := {
	"bake": [
		"Mort{|e} dans le pétrin, expression que ses collègues emploient désormais avec prudence.",
		"Mort{|e} en goûtant un croissant « pour vérifier ». C'était le onzième contrôle de la matinée.",
		"Mort{|e} de fierté devant une brioche parfaite. La brioche est retombée juste après.",
		"A glissé sur un sac de farine. Tout{|e} blanc{|he}, {il|elle} a fait fantôme avec un peu d'avance.",
	],
	"ice": [
		"Mort{|e} en posant une quatrième boule sur un cornet prévu pour trois. La physique a tranché.",
		"Mort{|e} en demandant « cornet ou petit pot ? » à un client qui hésite depuis le début de l'été.",
		"Mort{|e} au trente-deuxième parfum goûté « pour vérifier ». Le trente-troisième était vanille.",
	],
	"cook": [
		"Mort{|e} en refusant de donner sa recette. Elle tenait sur un ticket de caisse, dans sa poche.",
		"Mort{|e} en soufflant sur un soufflé pour l'encourager. Le soufflé est retombé le premier.",
		"Mort{|e} en annonçant « chaud devant ! » dans une cuisine où {il|elle} était seul{|e}.",
		"Mort{|e} en criant « à table ! » pour la quatrième fois. Tout le monde est enfin venu.",
	],
	"crepe": [
		"Mort{|e} en faisant sauter une crêpe. Elle n'est jamais retombée, et ça l'intrigue encore.",
		"Mort{|e} en ratant la première crêpe, comme tout le monde. {Il|Elle} l'a seulement pris plus à cœur.",
		"Mort{|e} en demandant « sucre ou confiture ? ». On a répondu « les deux », {il|elle} n'était pas prêt{|e}.",
	],
	"butch": [
		"Mort{|e} en demandant « et avec ceci ? ». La cliente réfléchit encore.",
		"Mort{|e} en disant « il y en a un peu plus, je vous le laisse ? ». Pour une fois, on a répondu non.",
		"Mort{|e} ficelé{|e} avec le rôti, par excès d'application. Le rôti, lui, était impeccable.",
	],
	"cheese": [
		"Mort{|e} en ouvrant un fromage « bien fait ». Le fromage était prêt, pas {lui|elle}.",
		"Mort{|e} en expliquant la différence entre deux comtés à un client venu pour du râpé.",
		"Mort{|e} en poursuivant une meule échappée de la cave. Elle voulait voir du pays.",
	],
	"wine": [
		"Mort{|e} à la cave, en hésitant entre deux bouteilles. Les invités ont fini à l'eau.",
		"Mort{|e} en trouvant au vin « une note de fruits rouges ». C'était du jus de raisin.",
		"Mort{|e} en disant d'un vin qu'il avait « du caractère ». Le vin l'a mal pris.",
	],
	"waiter": [
		"Mort{|e} en portant sept assiettes d'un seul bras. Les six premières sont arrivées à bon port.",
		"Mort{|e} en cherchant la table douze. Le restaurant en comptait onze.",
		"Mort{|e} en demandant « tout se passe bien ? » à une table qui avait la bouche pleine.",
	],
	"desk": [
		"Mort{|e} d'ennui à la diapositive 41 d'un diaporama qui en comptait 42. La dernière était la bonne.",
		"Mort{|e} en fin de réunion, quand quelqu'un a dit « juste une dernière question ». Il y en avait douze.",
		"Mort{|e} en appuyant sur « Répondre à tous ». Tout le monde a répondu.",
		"Mort{|e} dans une réunion qui aurait pu être un courriel. Le courriel est parti le lendemain.",
		"Mort{|e} en rédigeant son message d'absence. Il est d'une exactitude rare.",
		"Mort{|e} pendant son entretien annuel. Le compte rendu indique : « objectifs partiellement atteints ».",
		"Mort{|e} en hésitant entre « Cordialement » et « Bien cordialement ». Le courriel est parti sans formule.",
		"Mort{|e} devant l'imprimante, au septième « bourrage papier ». Il n'y avait pas de papier.",
		"Mort{|e} à son propre pot de départ, pendant le discours. Tout le monde a trouvé la sortie réussie.",
		"Mort{|e} en cherchant la salle « Orchidée », réservée de dix à onze. Elle n'a jamais existé.",
		"Mort{|e} en rangeant le dossier de trop sur l'étagère des archives. Affaire classée.",
		"Mort{|e} en écrivant « comme convenu » à propos d'une chose que personne n'avait convenue.",
		"Mort{|e} en attendant l'accusé de réception de sa propre démission.",
		"Mort{|e} à la machine à café, derrière un collègue qui lisait toutes les options.",
	],
	"acct": [
		"Mort{|e} pendant la clôture de l'exercice. Le bilan, lui, était équilibré.",
		"Mort{|e} de joie en retrouvant le centime qui manquait depuis mars.",
		"Mort{|e} en arrondissant à l'entier supérieur, pour la première fois de sa carrière.",
	],
	"stock": [
		"Mort{|e} en comptant le stock. {Il|Elle} en était à 4 119 quand quelqu'un a dit « bonjour ».",
		"Enseveli{|e} sous une palette de papier bulle. La chute a été jugée confortable.",
		"Mort{|e} en ouvrant un carton marqué « fragile », pour vérifier. Ça l'était.",
	],
	"phone": [
		"Mort{|e} en transférant un appel qu'on venait de lui transférer. L'appel tourne encore.",
		"Mort{|e} au milieu d'un « ne quittez pas ». Le correspondant n'a pas quitté.",
		"Mort{|e} bercé{|e} par sa propre musique d'attente : Les Quatre Saisons, version flûte, en boucle.",
	],
	"canvass": [
		"Mort{|e} en disant « je ne vous prends qu'une minute ». Pour une fois, c'était exact.",
		"Mort{|e} en sonnant chez un confrère. Chacun a vendu un abonnement à l'autre.",
		"Mort{|e} de surprise : quelqu'un a répondu « entrez donc, ça m'intéresse ».",
	],
	"advice": [
		"Mort{|e} en disant « tout est possible » à un jeune qui ne demandait que l'heure.",
		"Mort{|e} en passant son propre test d'orientation. Résultat : « {dresseur|dresseuse} d'otaries ».",
		"Mort{|e} en demandant « et toi, tu te vois où dans dix ans ? ». L'élève a répondu « ici ».",
	],
	"drive": [
		"Mort{|e} en disant « je connais un raccourci ». Le raccourci est toujours en cours.",
		"Mort{|e} en réussissant un créneau du premier coup. Personne ne regardait : c'est ça qui l'a achevé{|e}.",
		"Mort{|e} de honte en demandant son chemin. {Il|Elle} avait toujours dit « je connais la route ».",
		"Mort{|e} au lavage automatique, fenêtre ouverte. {Il|Elle} est arrivé{|e} ici impeccable.",
	],
	"deliver": [
		"Mort{|e} en cherchant le 12 bis. La rue passait du 12 au 14 sans un mot d'excuse.",
		"Mort{|e} en trouvant enfin un destinataire chez lui. L'avis de passage était déjà rempli.",
		"Mort{|e} au sixième étage sans ascenseur. Le colis était pour le rez-de-chaussée.",
	],
	"rail": [
		"Mort{|e} au terminus, tous billets contrôlés. Ponctuel{|le} jusqu'au bout.",
		"Mort{|e} en annonçant un train à l'heure. Le choc a été le même pour tout le quai.",
		"Mort{|e} en demandant son billet à un monsieur qui fouille encore sa troisième poche.",
	],
	"air": [
		"Mort{|e} en vacances, sur un transat. {Il|Elle} venait d'annoncer la température au sol.",
		"Mort{|e} à un dîner de famille, en disant « ici votre commandant de bord ». On voulait juste le sel.",
		"Mort{|e} en cherchant sa voiture au parking P3. Atterrir dans le brouillard lui semblait plus simple.",
	],
	"ramp": [
		"Mort{|e} en faisant de grands signes à un ami sur la plage. Un avion de tourisme a demandé à atterrir.",
		"Mort{|e} en cherchant à qui était la valise noire à roulettes. Il y en avait deux cents.",
		"Mort{|e} dans un gilet fluo. Personne n'a rien remarqué, ce qui pose question sur le gilet.",
	],
	"boat": [
		"Mort{|e} en doublant un pédalo, à la vitesse d'une péniche. La manœuvre a pris l'après-midi.",
		"Mort{|e} en faisant un nœud « qui ne lâche jamais ». La péniche est à Rotterdam.",
		"Mort{|e} en criant « ohé ! » sous un pont, pour l'écho. L'écho a répondu « quoi ? ».",
	],
	"wood": [
		"Mort{|e} en mesurant deux fois avant de couper. Il manquait quand même un centimètre.",
		"Glissé{|e} sur sa propre sciure, qu'{il|elle} comptait balayer demain.",
		"Mort{|e} en rabotant une porte qui frottait. Elle ne frotte plus, elle tient dans une poche.",
	],
	"build": [
		"Mort{|e} en expliquant à l'apprenti comment tenir l'échelle. L'apprenti la tient encore.",
		"Mort{|e} en annonçant « fini vendredi ». Le client demande toujours de quel vendredi il s'agissait.",
		"Mort{|e} dans un coin de la pièce, après avoir peint tout le sol autour. {Il|Elle} attendait que ça sèche.",
		"Mort{|e} de stupeur : le chantier d'à côté a fini dans les délais.",
	],
	"elec": [
		"Mort{|e} en cherchant quel interrupteur commande quoi. Il en reste deux dont personne ne sait rien.",
		"Mort{|e} dans le noir, en cherchant le disjoncteur à tâtons. C'était le placard à balais.",
		"Mort{|e} devant un tableau électrique dont chaque étiquette disait « divers ».",
	],
	"plumb": [
		"Mort{|e} sous un évier, en disant « ça ne coulera plus ». C'était exact.",
		"Mort{|e} en promettant de passer « entre huit heures et midi ». Il était midi moins une.",
		"Mort{|e} en trouvant la fuite du premier coup. Personne n'était là pour le voir.",
	],
	"lock": [
		"Mort{|e} après une heure sur une serrure. Le client venait de retrouver la clé dans sa poche.",
		"Mort{|e} d'avoir poussé toute une matinée une porte où il était écrit « Tirez ».",
		"Enfermé{|e} dehors, ses outils dedans. Le confrère appelé a pris tout son temps, par principe.",
	],
	"shoe": [
		"Mort{|e} en cherchant la chaussure gauche. Le client était venu avec deux droites.",
		"Mort{|e} en disant « elles vont se faire ». Elles ne se sont jamais faites.",
		"Mort{|e} à genoux devant un client qui jurait chausser du 41. C'était un 44 optimiste.",
	],
	"clock": [
		"Mort{|e} à midi pile, dans une boutique de cent douze pendules. Personne n'a rien entendu d'autre.",
		"Surpris{|e} par un coucou qu'{il|elle} venait de réparer. La réparation était donc réussie.",
		"Mort{|e} de honte, en retard à son propre rendez-vous. Pour {un horloger|une horlogère}, ça ne pardonne pas.",
	],
	"forge": [
		"Mort{|e} en battant le fer tant qu'il était chaud. Le fer a refroidi le premier.",
		"Mort{|e} en récitant « c'est en forgeant qu'on devient forgeron » à quelqu'un qui voulait une clé.",
		"Mort{|e} en forgeant une épée pour un client qui a finalement pris un coupe-papier.",
	],
	"teach": [
		"Mort{|e} en pleine leçon sur la gravité. La craie est tombée la première, comme prévu au programme.",
		"Mort{|e} à la 214e copie, qui commençait comme les autres par « De tout temps, les hommes… ».",
		"Mort{|e} en disant « je ne commence pas tant qu'il y a du bruit ». Il y a encore du bruit.",
		"Mort{|e} de honte : le téléphone confisqué le matin a sonné dans sa poche, en plein conseil de classe.",
	],
	"proctor": [
		"Mort{|e} d'ennui à l'épreuve de philo. Les élèves ont rendu copie blanche, par solidarité.",
		"Mort{|e} en surveillant la cour, sifflet aux lèvres. {Il|Elle} n'a jamais eu besoin de siffler.",
		"Mort{|e} en lisant une antisèche confisquée. Elle était très bien faite, {il|elle} a tout appris.",
	],
	"music": [
		"Mort{|e} en tenant la dernière note. Le public s'est levé d'un bloc : il y avait un dernier métro.",
		"Mort{|e} au quarantième essai du même passage. Le voisin du dessous le chante désormais.",
		"Mort{|e} en jouant à un mariage la chanson que les mariés avaient interdite. La piste était pleine.",
	],
	"stage": [
		"Mort{|e} sur scène. Le public a applaudi, puis réclamé un rappel.",
		"Mort{|e} de trac au lever du rideau. La critique a salué « une immobilité bouleversante ».",
		"Mort{|e} en sortant par le décor. La porte était peinte, {il|elle} le savait depuis les répétitions.",
	],
	"paint": [
		"Mort{|e} en reculant pour juger l'ensemble. Le pot de peinture attendait au troisième pas.",
		"Mort{|e} en cherchant le tube de bleu. {Il|Elle} était assis{|e} dessus depuis le matin.",
		"A trempé son pinceau dans le café, puis bu l'eau des pinceaux. Le tableau, lui, est très réussi.",
	],
	"photo": [
		"Mort{|e} à la soixantième photo de groupe. Sur chacune, quelqu'un fermait les yeux.",
		"Mort{|e} en disant « ne bougez plus ». Tout le monde a obéi, {lui le premier|elle la première}.",
		"Mort{|e} en criant « le petit oiseau va sortir ». Il est sorti, et il a demandé un tirage.",
	],
	"write": [
		"Mort{|e} en cherchant une rime à « quatorze ». Il n'y en a pas, on le lui avait dit.",
		"Mort{|e} devant la page blanche, après un long duel. La page n'a pas cligné.",
		"m:Mort{|e} en dédicace, devant une file d'une personne. C'était sa mère, elle en a pris deux.",
	],
	"books": [
		"Mort{|e} en rangeant un livre au rayon « Développement personnel ». Titre : « Vivre cent ans ».",
		"Mort{|e} en cherchant « un livre bleu, avec un chien dessus » pour une cliente sûre d'elle.",
		"Mort{|e} en rangeant la pile des retours. Le livre du dessus avait onze ans de retard.",
	],
	"student": [
		"Mort{|e} en révisant toute la nuit le mauvais chapitre. Le bon tenait en deux pages.",
		"Mort{|e} en rendant un devoir en avance. Le professeur cherche encore où est le piège.",
		"Mort{|e} en surlignant tout le manuel. Le fluo a tenu jusqu'à la page 300.",
	],
	"garden": [
		"Emporté{|e} par une brouette en pente, juste après avoir dit « elle est sous contrôle ».",
		"Mort{|e} d'émotion devant sa première tomate mûre. Elle pesait onze grammes.",
		"Mort{|e} en égalisant la haie, un côté puis l'autre. Elle arrive maintenant aux chevilles.",
	],
	"farm": [
		"Mort{|e} en annonçant « il ne pleuvra pas ». Le ciel a attendu la fin de la phrase.",
		"Mort{|e} en roulant sa citrouille jusqu'à la balance du concours. Premier prix quand même.",
		"Mort{|e} sur son tracteur, à huit à l'heure. Les quarante voitures derrière ont attendu poliment.",
	],
	"animals": [
		"Mort{|e} en comptant ses bêtes au coucher. Le compte était bon, c'est ce qui l'a surpris{|e}.",
		"Mort{|e} en courant après une bête échappée. Elle est rentrée toute seule, avant {lui|elle}.",
		"Mort{|e} en donnant un prénom à chacune de ses bêtes. À la troisième Marguerite, {il|elle} a perdu le fil.",
	],
	"bee": [
		"Mort{|e} en comptant ses abeilles une par une. À 40 000, l'une d'elles a bougé.",
		"Mort{|e} en expliquant aux abeilles le plan de la saison. Elles avaient déjà le leur.",
		"Mort{|e} en tenue complète, voile fermé, gants serrés. {Il|Elle} allait juste chercher le pain.",
	],
	"fish": [
		"Mort{|e} après six heures sans une touche. Le poisson a mordu pendant le constat.",
		"Mort{|e} en racontant sa truite de l'été. À la dixième version, elle ne tenait plus dans le salon.",
		"Mort{|e} en chuchotant « ça mord » pour ne pas faire fuir le poisson. Personne d'autre n'a entendu.",
	],
	"forest": [
		"Mort{|e} en s'asseyant sur une branche « solide comme un chêne ». C'était du bouleau.",
		"Mort{|e} adossé{|e} au plus vieux chêne de sa forêt, pour une pause. Le chêne a gardé la place.",
		"Mort{|e} en imitant le brame du cerf pour des touristes. Un cerf a répondu, il avait des remarques.",
	],
	"till": [
		"Mort{|e} en attendant qu'un client trouve l'appoint. Il lui manquait deux centimes, il les cherche.",
		"Mort{|e} en ouvrant un rouleau de pièces contre le tiroir-caisse. Le rouleau a tenu plus longtemps.",
		"Mort{|e} en passant onze fois le même article devant la caisse. Au douzième essai, il a compté double.",
	],
	"sales": [
		"Mort{|e} le premier jour des soldes, en disant « il n'y en aura pas pour tout le monde ».",
		"Mort{|e} en vitrine, en plein changement de décor. Les passants ont trouvé le mannequin très réussi.",
		"Mort{|e} en disant « ça vous va très bien » à un client qui n'avait encore rien essayé.",
	],
	"shop": [
		"A glissé sur le sol mouillé, en installant le panneau « Sol glissant ».",
		"Mort{|e} en accrochant « De retour dans cinq minutes ». La pancarte n'y croit plus.",
		"Mort{|e} en baissant le rideau de fer. Un client s'est glissé dessous pour « juste un renseignement ».",
	],
	"junk": [
		"Mort{|e} en marchandant, par réflexe, le prix de son propre stand.",
		"Mort{|e} en datant un fauteuil « vers 1890 ». L'étiquette, dessous, disait 1995.",
		"Mort{|e} en s'asseyant sur une chaise « d'époque ». L'époque était révolue.",
	],
	"hair": [
		"Mort{|e} en demandant « vous partez en vacances ? ». Pour la première fois, on lui a tout raconté.",
		"Mort{|e} en coupant « juste les pointes ». La cliente en a compté quinze centimètres.",
		"Mort{|e} en montrant la nuque au miroir. Le client a dit « très bien » sans ses lunettes.",
	],
	"flower": [
		"Mort{|e} un 14 février au soir, face à quarante maris qui voulaient « un truc bien ».",
		"Mort{|e} en composant un bouquet « tout simple ». Il a fallu ouvrir les deux battants pour le sortir.",
		"Mort{|e} en parlant à ses tournesols. Ils lui tournaient le dos, c'était l'heure du soleil.",
	],
	"pharm": [
		"Mort{|e} en essayant de replier une notice dans ses plis d'origine. Personne n'y est jamais arrivé.",
		"Mort{|e} en déchiffrant une ordonnance. C'était une liste de courses, {il|elle} a tout préparé quand même.",
		"Mort{|e} en vendant un dentifrice « pas trop à la menthe ». Il y en avait trente, tous à la menthe.",
	],
	"care": [
		"Mort{|e} en cherchant le dossier d'un patient qui s'appelait Martin. Il y en avait onze.",
		"Mort{|e} dans sa salle d'attente, sur un magazine de 2009. {Il|Elle} voulait connaître la fin.",
		"Mort{|e} en disant « détendez-vous » d'une voix très douce. Ça a marché sur {lui|elle} en premier.",
	],
	"porter": [
		"Mort{|e} en essayant les cent clés du trousseau. C'était la centième, comme toujours.",
		"Mort{|e} en apprenant que le troisième gauche fréquentait le cinquième droite. {Il|Elle} n'avait rien vu.",
		"Mort{|e} en affichant un mot dans l'ascenseur. Quelqu'un avait déjà corrigé les fautes du précédent.",
	],
	"clean": [
		"Mort{|e} en lavant le sol jusqu'à la porte. Quelqu'un est entré : « je fais juste un pas ».",
		"Mort{|e} en passant l'aspirateur, en chantant. Tout l'étage reprenait le refrain, {il|elle} ne l'a jamais su.",
		"Mort{|e} en faisant briller une vitre au point de ne plus la voir. {Il|Elle} l'a retrouvée en sortant.",
	],
	"cop": [
		"Mort{|e} en verbalisant une voiture mal garée. C'était la sienne, {il|elle} a tenu à payer.",
		"Mort{|e} en réglant la circulation d'un carrefour désert. Les gestes étaient impeccables.",
		"Mort{|e} en poursuivant un voleur de géraniums sur trois rues. C'était une chèvre, elle court encore.",
	],
	"guide": [
		"Mort{|e} en disant « à votre gauche ». Tout le groupe a regardé à droite, comme chaque jour.",
		"Mort{|e} en recomptant son groupe. Il y avait un visiteur de plus qu'à l'entrée.",
		"Mort{|e} salle 9, en répondant à « et il vaut combien, celui-là ? » pour la millième fois.",
	],
	"camp": [
		"Mort{|e} au quatre-vingtième kilomètre à pied. Ça use, ça use : la chanson avait prévenu.",
		"Mort{|e} en préparant une histoire de fantôme pour la veillée. {Il|Elle} a très bien réussi la fin.",
		"Mort{|e} en montant une tente « deux secondes ». C'est le repliage qui a pris le reste.",
	],
	"pedal": [
		"Mort{|e} en annonçant « terre ! » sur un étang de cinquante mètres.",
		"Resté{|e} à bord jusqu'au bout, en capitaine. Le pédalo touchait le fond, à quarante centimètres.",
		"Mort{|e} en rappelant le règlement du lac à un canard, qui n'a pas signé.",
	],
	"ref": [
		"Mort{|e} en sifflant la fin du match. Les deux équipes ont demandé la vidéo.",
		"Mort{|e} en sortant un carton rouge. C'était sa carte de fidélité de la boulangerie.",
		"Mort{|e} en expliquant le hors-jeu à table, avec la salière et les verres. Personne n'a compris.",
	],
	"coach": [
		"Mort{|e} en criant « On se replace ! » à une équipe qui était à la buvette.",
		"Mort{|e} en dessinant un 4-4-2 au tableau. Ils étaient neuf, dont deux gardiens.",
		"Mort{|e} de joie sur un but de son équipe. C'était contre son camp, on ne le lui a pas dit.",
	],
	"pool": [
		"A glissé au bord du bassin, en courant dire à quelqu'un de ne pas courir.",
		"Mort{|e} en remettant à l'eau un baigneur qui sortait juste chercher sa serviette.",
		"Mort{|e} en gonflant à la bouche le crocodile du grand bain. Il faisait quatre mètres.",
	],
	"dschool": [
		"Mort{|e} dans son canapé, devant un film de poursuite, le pied sur un frein imaginaire.",
		"Mort{|e} d'ennui au quarantième créneau du même élève. Le trente-neuvième était presque bon.",
		"m:Mort{|e} en disant « et le clignotant ? » à sa mère, qui {le|la} déposait gentiment à la gare.",
	],
	"petanque": [
		"Mort{|e} à douze partout, en plein tir. La boule a fait carreau : les copains ont compté le point.",
		"Mort{|e} en mesurant un point à la ficelle, pour la quatrième fois. Les deux boules avaient raison.",
		"Mort{|e} en demandant « tu tires ou tu pointes ? » à un partenaire parti chercher les glaçons.",
	],
	"run": [
		"Mort{|e} en renouant ses lacets sur la ligne de départ, pour la troisième fois. Le peloton était arrivé.",
		"Mort{|e} en arrêtant sa montre de sport. Elle a répondu : « récupération conseillée : 96 heures ».",
		"Mort{|e} de dépit : {il|elle} a rattrapé le bus à la course, et c'était le mauvais.",
	],
	"bridge": [
		"Mort{|e} en faisant le mort au bridge, avec une application que le club cite en exemple.",
		"Mort{|e} en reprochant à son partenaire une levée de 1987. {Il|Elle} avait gardé la feuille de marque.",
		"Mort{|e} en comptant les points de la partie, trois fois, avec trois totaux.",
	],
}

## Causes générales : ni lieu ni métier supposés, car les âmes humaines dessinées y puisent aussi (une fois sur trois).
## Les quatre « Mort{|e} à 4h04 » portent le motif de l'horloge (docs/NARRATION.md).
const DEATHS := [
	# Alimentaire
	"Mort{|e} d'une olive, en plein discours sur la modération.",
	"Mort{|e} en prenant la dernière frite. Toute la table attendait de voir qui oserait.",
	"Mort{|e} en goûtant la soupe « juste pour le sel ». À l'arrivée des invités, la marmite était vide.",
	"Mort{|e} au dessert, avant le café. Le serveur a demandé si on pouvait débarrasser.",
	"Vaincu{|e} par un sandwich de gare. Le jambon a été entendu, puis relâché.",
	"Mort{|e} en cherchant la fève. C'était une tarte aux pommes.",
	"Mort{|e} en ouvrant un bocal de cornichons. Le couvercle a cédé une seconde après, par politesse.",
	"Mort{|e} en reprenant de la raclette « une dernière fois ». C'était la septième dernière fois.",
	"Mort{|e} de rire à sa propre blague. Le reste de la table attend toujours la chute.",
	"Mort{|e} au buffet à volonté, à la quatrième assiette. Le restaurant a tenu parole.",
	"Mort{|e} en attendant que le beurre ramollisse. Le beurre a tenu plus longtemps.",
	# Domestique
	"A glissé sur une peau de banane. {Il|Elle} trouve ça un peu gros, mais c'est au dossier.",
	"Mort{|e} en attaquant la pile de journaux « à lire plus tard ». Plus tard est arrivé.",
	"Mort{|e} en rangeant la belle vaisselle, celle qu'on ne sort jamais. Elle n'est toujours pas sortie.",
	"Mort{|e} en saluant la poutre du salon, comme chaque matin. La poutre n'a jamais répondu.",
	"Mort{|e} en mettant une housse de couette. {Il|Elle} avait trouvé trois coins sur quatre.",
	"Mort{|e} en dépliant le canapé-lit. L'invité a fini à l'hôtel, par délicatesse.",
	"Mort{|e} en cherchant le couvercle d'une boîte en plastique. Aucune n'avait le sien.",
	"Mort{|e} en cherchant la chaussette qui manquait. La machine à laver garde le silence.",
	"Mort{|e} dans le canapé, entre deux coussins, à la recherche de la télécommande. Elle y est aussi.",
	"Enseveli{|e} sous le linge à repasser. La pile datait de l'ancien fer.",
	"Mort{|e} en triant le grenier. {Il|Elle} a tout gardé, y compris le carton marqué « à jeter ».",
	"Mort{|e} en réglant l'heure du four. Elle clignote toujours, par égard.",
	"Mort{|e} devant un emballage « ouverture facile ». Les ciseaux étaient dedans.",
	"Mort{|e} en apprenant que son ficus était en plastique. {Il|Elle} l'arrosait tous les dimanches.",
	# Bricolage
	"Mort{|e} en lisant enfin la notice. Première ligne : « Ne jamais procéder ainsi ».",
	"Mort{|e} en admirant l'étagère posée « sans cheville, ça tiendra ». Elle tient encore.",
	"Parti{|e} chercher le tournevis, jamais revenu{|e}. Le tournevis était dans la poche.",
	"Mort{|e} en démontant le grille-pain « pour voir ». Il reste une vis, personne ne sait d'où.",
	"Mort{|e} en montant une armoire en kit. Elle est superbe, la porte donne sur le mur.",
	"Mort{|e} en perçant chez le voisin, par le mur du salon. Les deux ont été très surpris.",
	"Mort{|e} en accrochant un tableau droit du premier coup. {Il|Elle} n'a pas survécu à la surprise.",
	"Mort{|e} en disant « j'en ai pour dix minutes ». Les travaux en sont à leur troisième été.",
	"Mort{|e} au rayon vis du magasin de bricolage. Il y en avait neuf cents sortes, il en fallait une.",
	# Technologie
	"Mort{|e} en cherchant du réseau, debout sur une chaise, le bras tendu. Une barre, puis plus rien.",
	"Mort{|e} en réglant le retardateur pour la photo de famille. {Il|Elle} est dessus, un peu flou{|e}.",
	"A cliqué sur « Accepter tous les cookies ». Il y en avait quatre cents, {il|elle} a tenu parole.",
	"Mort{|e} en cochant les feux de circulation pour prouver qu'{il|elle} n'était pas un robot. Recalé{|e}.",
	"Mort{|e} en essayant de redémarrer la box. Elle, elle a redémarré.",
	"Mort{|e} au cinquième « mot de passe incorrect ». C'était le bon, avec la majuscule de l'an dernier.",
	"Mort{|e} en regardant « juste un épisode ». C'était la saison quatre, il faisait jour.",
	"Mort{|e} en lisant les conditions générales jusqu'au bout. Une première : on manque de recul.",
	"Mort{|e} pendant une mise à jour, à 99 %. Elle a abouti juste après, comme toujours.",
	"S'est pris{|e} les pieds dans une rallonge en suivant un tutoriel sur le rangement des câbles.",
	# Transports
	"m:Mort{|e} en trottinette de location, à l'arrêt. {Il|Elle} cherchait depuis une heure comment la déverrouiller.",
	"Mort{|e} en courant après un caddie parti seul dans la pente du parking. Il tirait à gauche.",
	"Mort{|e} en montant en voiture 18. Le train s'arrêtait à la 12, il y a eu de la marche.",
	"Mort{|e} en attendant un train annoncé « à l'heure » depuis trois heures.",
	"Mort{|e} dans l'ascenseur, à court de conversation avec le voisin du dessus. Il restait quatre étages.",
	"Mort{|e} au portique de l'aéroport, qui sonnait toujours. C'était la boucle de ceinture, depuis le début.",
	"Mort{|e} de politesse dans le métro : {il|elle} a laissé monter tout le monde, puis repartir la rame.",
	"Mort{|e} devant la grille de la déchetterie, la voiture pleine. Les horaires avaient changé la veille.",
	"Mort{|e} en compostant son billet dans le mauvais sens. La machine a exigé les trois autres.",
	"Mort{|e} sur un vélo d'appartement, en pleine descente imaginaire. {Il|Elle} a levé les bras trop tôt.",
	# Travail (général : aucun lieu ni métier supposé)
	"Mort{|e} un lundi matin, comme tout le monde. Sauf que {lui|elle}, c'était pour de bon.",
	"m:Mort{|e} en arrivant en avance au travail. Le choc a été rude pour toute l'équipe.",
	"Mort{|e} en écrivant une liste de choses à faire. La première ligne était « faire une liste ».",
	"Mort{|e} en visio, micro coupé. {Il|Elle} a parlé vingt minutes, c'était paraît-il remarquable.",
	"Mort{|e} en répondant « oui, j'ai deux minutes ». L'autre en avait prévu quatre-vingts.",
	"Mort{|e} à la photocopieuse, en attendant derrière quelqu'un qui reliait un mémoire.",
	# Sport
	"m:Mort{|e} en touchant ses pieds, jambes tendues, pour la première fois. {Il|Elle} n'est jamais remonté{|e}.",
	"m:Mort{|e} à la salle de sport, le jour de l'inscription. L'abonnement court encore onze mois.",
	"m:Mort{|e} au badminton, en attendant que le volant redescende. Le gymnase est haut.",
	"m:Mort{|e} au yoga, pendant la relaxation finale. Le professeur a salué un lâcher-prise exemplaire.",
	"Mort{|e} en haut de la colline, devant le panneau « point de vue ». Il y avait du brouillard.",
	"m:Mort{|e} de honte au ping-pong, 21 à 2, contre sa grand-mère, qui jouait de la main gauche.",
	"m:Mort{|e} au cours de zumba, à contretemps depuis le début. Le groupe a fini par {le|la} suivre.",
	# Météo
	"Emporté{|e} par son parapluie un jour de grand vent. Aux dernières nouvelles, {il|elle} survolait la mairie.",
	"Mort{|e} en disant « ça va se lever » pour le sixième jour de suite. Le ciel a fini par se vexer.",
	"A glissé sur le verglas en prévenant tout le monde qu'il y avait du verglas.",
	"Mort{|e} à Brest, en attendant une éclaircie pour étendre le linge.",
	"Mort{|e} en regardant la météo à la télévision pour savoir s'il pleuvait. La fenêtre était juste derrière.",
	"Mort{|e} en ouvrant son parapluie à l'intérieur, pour vérifier la superstition. Elle est vérifiée.",
	"Mort{|e} en roulant un bonhomme de neige plus grand que {lui|elle}. Il attend toujours sa tête.",
	"Mort{|e} un 30 avril, en se découvrant d'un fil. Il restait un jour, le dicton est formel.",
	"Foudroyé{|e} en disant « la foudre ne tombe jamais deux fois au même endroit ». C'était la première.",
	# Animaux
	"Mort{|e} en poursuivant un moustique à trois heures du matin, debout sur le lit. Le moustique va bien.",
	"Poursuivi{|e} par une oie sur trois cents mètres. L'oie a gagné au sprint.",
	"Mort{|e} de vexation sur le port : une mouette est repartie avec son cornet de frites, serviette comprise.",
	"Mort{|e} en imitant le coq sous sa fenêtre, pour se venger. Le coq a trouvé l'imitation moyenne.",
	"Mort{|e} de peur devant une araignée. L'araignée, de son côté, a fait un malaise.",
	"Mort{|e} en attendant qu'un escargot traverse l'allée, pour ne pas le déranger. {Il|Elle} avait le temps.",
	"Mort{|e} en séparant deux pigeons qui s'expliquaient sur un balcon.",
	"Mort{|e} en nourrissant les canards. Le pain fini, ils ont demandé à voir le responsable.",
	"Mort{|e} en faisant la roue devant un paon, pour voir. Le paon a trouvé ça court.",
	"Mort{|e} en demandant à un cygne de prendre la pose. Le cygne ne donne pas d'interviews.",
	# Loisirs
	"Mort{|e} en refusant de dire où était son coin à champignons. Le secret est très bien gardé.",
	"m:Mort{|e} dans un escape game. La porte n'était pas fermée, {il|elle} a cherché le code jusqu'au bout.",
	"Mort{|e} au cinéma, juste avant le générique. Quelqu'un a dit « chut ».",
	"Mort{|e} au karaoké, sur la note la plus haute. Le bar a cru que c'était dans la chanson.",
	"Mort{|e} en tricotant une écharpe sans savoir comment on arrête. Elle fait le tour du pâté de maisons.",
	"Mort{|e} au Monopoly, à la quatrième heure, en prison, sans regrets. La partie continue.",
	"Mort{|e} dans un transat qui s'est replié au moment exact du « on est bien, là ».",
	"Mort{|e} au loto de la salle des fêtes, à un numéro du jambon. Le 17 est sorti juste après.",
	"Mort{|e} devant un puzzle de cinq mille pièces de ciel bleu. Il en restait quatre mille neuf cents.",
	# Administration
	"Mort{|e} dans la file de la préfecture, ticket 412, le 411 en cours depuis neuf ans.",
	"Mort{|e} en attendant le dernier tampon. Il est arrivé à 17 h 03, le guichet fermait à 17 heures.",
	"Mort{|e} devant la case « Pièces justificatives ». Il en manquait une : la preuve de vie.",
	"Mort{|e} au téléphone, pendant « votre temps d'attente est estimé à deux minutes ». La neuvième fois.",
	"Mort{|e} en dépassant de la case. Le formulaire a été refusé, le décès aussi, dans un premier temps.",
	"Mort{|e} le dernier jour du délai, un quart d'heure avant l'échéance. Le délai a été prolongé.",
	"Mort{|e} avec un dossier complet du premier coup. Le guichet n'avait pas de procédure pour ça.",
	"Déclaré{|e} absent{|e} à son propre décès : la convocation est arrivée trop tard.",
	"Mort{|e} en cochant « Autre : précisez ». {Il|Elle} a précisé sur quatre pages.",
	"Mort{|e} au guichet 4, après le 1, le 2 et le 3. Le 4 l'a renvoyé{|e} au 1.",
	"Mort{|e} au photomaton, à la septième photo refusée pour « sourire ». {Il|Elle} n'y pouvait rien.",
	"Mort{|e} entre midi et deux. Le service compétent en a pris note à quatorze heures cinq.",
	"Mort{|e} par erreur, à la place d'un homonyme. Le service s'excuse, l'homonyme remercie.",
	"Mort{|e} un jour férié. {Il|Elle} demande encore à quel guichet on récupère la journée.",
	"Mort{|e} après quatre heures de file, en apprenant que la démarche se faisait aussi en ligne.",
	# Voyage
	"Mort{|e} au musée, en suivant les flèches « Sortie ». Elles passaient par la boutique, deux fois.",
	"Mort{|e} en voyage organisé, pendant le « quartier libre ». Il durait onze minutes, {il|elle} a voulu en profiter.",
	"Mort{|e} en croisière, en réservant un transat avec sa serviette, à cinq heures du matin. Il y avait la queue.",
	"Mort{|e} de surprise : la chambre d'hôtel ressemblait à la photo.",
	"Mort{|e} en parlant très fort pour se faire comprendre à l'étranger. Le serveur venait de Rodez.",
	"Mort{|e} en secouant sa serviette de plage face au vent. Toute la rangée de derrière s'en souvient.",
	"Mort{|e} en pleine visite guidée, entre le deuxième et le troisième siècle.",
	"Mort{|e} sur le ferry, en saluant la côte de la main pendant toute la traversée. C'était un pétrolier.",
	"Mort{|e} au camping, en saluant chaque tente sur le chemin des douches. Six cents emplacements.",
	"Mort{|e} en répondant « on est presque arrivés » pour la centième fois. Il restait quatre cents kilomètres.",
	"Mort{|e} en écrivant quarante cartes postales identiques. Il faisait beau partout.",
	"Mort{|e} à l'aéroport, trois heures en avance. Le vol avait quatre heures de retard.",
	# Petites vexations
	"Mort{|e} de honte après avoir fait « coucou » à quelqu'un qui saluait la personne de derrière.",
	"Mort{|e} de curiosité, l'oreille contre la porte, juste avant le passage intéressant.",
	"Mort{|e} d'impatience devant un micro-ondes, à trois secondes de la fin.",
	"Mort{|e} d'un éternuement retenu par politesse, en plein concert, pendant le passage calme.",
	"Mort{|e} de sa belle mort. {Il|Elle} tient beaucoup au « belle ».",
	"Mort{|e} d'avoir eu raison trop tôt. La preuve est arrivée le lendemain, par courrier.",
	"Mort{|e} de rire en relisant ses bonnes résolutions de janvier.",
	"Mort{|e} en retenant son souffle pour fermer un jean d'il y a dix ans. Le jean a tenu.",
	"Mort{|e} de honte : au serveur qui lui souhaitait « bon appétit », {il|elle} a répondu « vous aussi ».",
	"Mort{|e} en tenant la porte à quelqu'un qui était encore très loin. {Il|Elle} a attendu, c'était gentil.",
	"Mort{|e} de trac avant de laisser un message sur un répondeur. Le bip a été le plus fort.",
	# Vieillesse
	"o:Mort{|e} en finissant sa grille de mots croisés. Dernier mot, huit lettres : « terminus ».",
	"o:Mort{|e} pendant une sieste si réussie qu'{il|elle} n'a pas voulu l'interrompre.",
	"o:Mort{|e} en gagnant au Scrabble avec « whisky » sur une case triple. Personne n'a contesté.",
	"o:Mort{|e} entre la poire et le fromage. {Il|Elle} a toujours eu le sens du moment.",
	"o:Mort{|e} devant son feuilleton de l'après-midi. {Il|Elle} demande encore si les deux se sont mariés.",
	"o:Mort{|e} en trichant à la belote, pour la première fois sans se faire prendre.",
	"o:Mort{|e} en racontant pour la centième fois l'histoire du sanglier. Il pesait désormais deux tonnes.",
	"o:Mort{|e} en disant enfin ce qu'{il|elle} pensait de la blanquette de sa belle-sœur. Depuis le temps.",
	"o:Mort{|e} de vieillesse, avec quelques années de retard sur ses propres prévisions.",
	"o:Mort{|e} de joie en battant son petit-fils aux échecs. Le petit avait quarante ans et {le|la} laissait gagner.",
	"o:Mort{|e} en dansant le twist au mariage de sa petite-fille. Les jeunes ont demandé une pause avant {lui|elle}.",
	"o:Mort{|e} en soufflant toutes ses bougies d'un coup. {Il|Elle} y est arrivé{|e}, on a applaudi.",
	# Jeunesse
	"y:Mort{|e} en attendant la réponse à « on fait quoi ce soir ? ». Les trois petits points clignotent encore.",
	"y:Mort{|e} de honte : sa mère a commenté sa photo de profil. Avec des cœurs.",
	"y:Mort{|e} en faisant le mur pour rentrer plus tôt que prévu. Personne n'a voulu y croire.",
	"y:Mort{|e} en montant un meuble sans notice, « à l'instinct ». C'était une chaise, c'est devenu un débat.",
	"y:Mort{|e} à un pour cent de batterie, loin de toute prise. Le téléphone a tenu une minute de plus.",
	"y:Mort{|e} en inaugurant son premier appartement : des pâtes cuites sans eau, « pour gagner du temps ».",
	# Absurde divers
	"Mort{|e} à 9 999 pas. Sa montre refuse de valider la journée.",
	"Mort{|e} d'un décès non conforme au gabarit. Le formulaire a été renvoyé.",
	"Mort{|e} en s'excusant auprès d'un fauteuil qu'{il|elle} venait de bousculer. Deux fois, dans le doute.",
	"Mort{|e} en demandant l'heure à une horloge arrêtée, qui a répondu avec aplomb.",
	"Mort{|e} en se retournant pour voir qui avait dit « attention ».",
	"Mort{|e} en comptant les moutons pour s'endormir. Au trois centième, l'un d'eux a refusé de sauter.",
	"Mort{|e} en corrigeant au feutre la faute du panneau « Ralentire ». La mairie a rajouté un « s ».",
	"Mort{|e} d'ennui en assemblée de copropriétaires. Le vote sur les boîtes aux lettres a été reporté.",
	"Mort{|e} par politesse : on lui a dit « après vous », {il|elle} n'a pas voulu vexer.",
	"Mort{|e} avec la ferme intention de s'en occuper demain.",
	"A cassé sa pipe. {Il|Elle} ne fumait pas : c'est ce qui a surpris tout le monde.",
	"Mort{|e} en entrant dans la cuisine, sans plus savoir pourquoi. Ici non plus, ça ne lui revient pas.",
	"Mort{|e} en attendant le bon moment. C'était celui d'avant.",
	"Mort{|e} à 4h04, réveillé{|e} par un réveil réglé sur 4h05. {Il|Elle} en veut encore à cette minute.",
	"Mort{|e} à 4h04, en se levant boire un verre d'eau. {Il|Elle} n'avait même pas soif.",
	"Mort{|e} à 4h04, en allant vérifier que la porte du frigo était bien fermée. Elle l'était.",
	"Mort{|e} à 4h04, d'un faux numéro. {Il|Elle} a quand même pris le message.",
]

## 10 familles (docs/NARRATION.md §7) : consigne domestique, reproche tendre, ordre pratique, dernière blague, déni, promesse,
## aveu, un prénom, question, merci avec un détail.
const LAST_WORDS := [
	[
		"Sortez les poubelles. Les jaunes, on est mardi.",
		"Quelqu'un a éteint sous les pâtes ?",
		"Il reste du gratin. Ne le laissez pas à Gilbert.",
		"Qui a touché au thermostat ?",
		"Arrosez le basilic. Il fait semblant d'aller bien.",
		"J'ai une machine qui tourne. C'est du blanc, étendez vite.",
		"Les clés sont dans le manteau. L'autre manteau.",
		"Le pain est dans le sac. Le sac est dans la voiture.",
	],
	[
		"Je t'avais dit que ça ne tiendrait pas.",
		"Je te l'avais bien dit. Note-le, je ne pourrai plus.",
		"Tu as encore rangé le beurre au mauvais étage.",
		"Tu n'écoutes jamais. Moi non plus, d'ailleurs.",
		"Je savais que ça finirait comme ça. Pas un jeudi, quand même.",
		"C'était à gauche. Je le dis depuis le début du voyage.",
		"C'est exactement ce que je disais en mars.",
	],
	[
		"Le code, c'est ton anniversaire. Je me trompe à chaque fois.",
		"La recette est derrière le calendrier des pompiers.",
		"Rapportez les livres à la bibliothèque. Avec mes excuses.",
		"Les papiers sont dans la boîte à biscuits. Pas celle-là. L'autre.",
		"Coupez le gâteau en parts égales. Je vous regarde.",
		"Mon mot de passe, c'est « motdepasse ». Avec un 1.",
		"Rendez le moule à tarte à la voisine. Depuis le temps.",
	],
	[
		"Pour une fois, je ne me ferai pas attendre.",
		"Ne touchez à rien, je reviens hanter.",
		"Notez que j'ai tenu plus longtemps que la garantie.",
		"Je pars sans payer l'addition. Enfin.",
		"Je vous préviens, je n'ai pas fini ma phrase.",
		"Un dernier mot et je pars. Bon, deux.",
		"Si on demande, j'ai eu une fin héroïque.",
		"Gardez mon siège, on ne sait jamais.",
	],
	[
		"Ce n'est rien. Je me repose cinq minutes.",
		"Ça va très bien. Je m'allonge par curiosité.",
		"Je ne dors pas, je réfléchis les yeux fermés.",
		"Ne vous inquiétez pas, j'ai déjà eu pire. En 1987.",
		"Un petit coup de mou. Passez-moi le programme télé.",
		"Je me relève dans une minute. Deux, au plus tard.",
		"Ne faites pas cette tête. J'ai connu des lundis pires.",
	],
	[
		"Promis, demain je me mets au sport.",
		"Je reviens, je vais juste voir où ça mène.",
		"Je vous écris en arrivant. S'il y a du réseau.",
		"Promis, lundi je range le garage.",
		"Je rends la perceuse au voisin dès que possible.",
		"Je finis juste le chapitre. Puis j'arrive.",
		"La prochaine fois, c'est moi qui invite.",
	],
	[
		"Pardon pour le dernier carré de chocolat. C'était moi.",
		"C'est moi qui ai rayé la voiture. En 2003. Voilà.",
		"J'aurais dû reprendre du dessert.",
		"Pardonnez-moi d'avoir toujours raison. Ce n'était pas voulu.",
		"Excusez le désordre. Je comptais ranger ce week-end.",
		"Désolé{|e} pour le pull. Il a rétréci tout seul.",
		"J'avoue : la plante, c'est moi qui l'ai trop arrosée.",
	],
	[
		"Ginette… c'est toi qui as fini les cornichons ?",
		"Paul. Rends-moi mon tournevis, Paul.",
		"Odette, cette fois je te laisse gagner.",
		"Jeanne ! Viens voir, je fais un truc incroyable.",
		"Suzanne, ne touche pas à ma grille, je la finirai.",
		"Appelez Antoine. Il me doit vingt euros.",
		"Bernard, j'avais raison pour le raccourci.",
	],
	[
		"Quelqu'un a vu mes lunettes ?",
		"On est bien jeudi ? J'ai piscine.",
		"C'est normal, ce bruit ?",
		"Il reste du café ?",
		"Vous avez la monnaie sur vingt euros ?",
		"Qui a gagné, finalement ?",
		"Il fera beau, là-bas ? Je n'ai pris qu'un pull.",
		"Qui a fini le dernier yaourt ?",
	],
	[
		"Merci pour ce matin. Les croissants, surtout.",
		"Excellent repas. Dites au chef que je reviendrai.",
		"C'était bien, tout ça. On recommence quand ?",
		"Merci d'être venus. Reprenez des chips en partant.",
		"Merci pour la soupe. J'en ai repris deux fois, exprès.",
		"Belle journée. Rien à redire, pour une fois.",
		"Merci de m'avoir écouté{|e}. Surtout la troisième fois.",
	],
]
## Familles de dernières paroles favorites par émotion (Joie, Regret, Fierté, Espoir).
const LAST_PREF := [[3, 0, 8, 9], [6, 7, 1, 5], [2, 9, 3, 0], [5, 4, 8, 3]]

## Une liste par objet (index = item_id), ton de l'émotion native de l'objet.
const ITEM_LINES := [
	[ # 0 Balle de tennis (Joie)
		"{Il|Elle} la lançait au chien tous les soirs. Le chien la rapportait au voisin, qui lançait mieux.",
		"Elle a cassé une vitre chez le voisin. Les deux familles déjeunent ensemble depuis.",
		"Souvenir d'un match où personne ne comptait les points. {Il|Elle} assure quand même avoir gagné.",
		"{Il|Elle} jonglait avec, à table, pour faire rire. Record : quatre secondes et un vase.",
		"Trouvée sous une haie. {Il|Elle} l'a gardée « pour le chien », et n'a jamais eu de chien.",
		"Elle calait la porte du garage. Les jours de fête, on la libérait pour une partie.",
		"{Il|Elle} jouait contre le mur du garage. Le mur menait largement, sans jamais se vanter.",
		"Elle a passé un été sur le toit du gymnase. {Il|Elle} lui faisait signe en passant.",
		"Avec les cousins, on jouait jusqu'à la nuit. La règle changeait dès qu'{il|elle} perdait.",
		"Elle tombait toujours dans les roses de la voisine. {Il|Elle} allait la reprendre à minuit, en chaussettes.",
		"On se la lançait même à table. La soupe a fini par apprendre à esquiver.",
	],
	[ # 1 Boîte à musique (Joie)
		"Elle joue un air dont {il|elle} n'a jamais su le titre. {Il|Elle} l'appelait « l'air de la maison ».",
		"{Il|Elle} la remontait en cuisinant. La soupe a toujours eu un léger air de valse.",
		"Cadeau d'un mariage où tout le monde a dansé, même l'oncle qui « ne danse pas ».",
		"{Il|Elle} dansait sur son air dans le salon, rideaux ouverts. Les voisins d'en face notaient sur dix.",
		"{Il|Elle} chantait par-dessus, faux, avec une conviction que la mécanique jugeait excessive.",
		"On la remontait à chaque anniversaire. Elle s'arrêtait toujours avant la fin, pour le suspense.",
		"Trois notes manquent. {Il|Elle} les chantonnait à la place, avec beaucoup d'assurance.",
		"{Il|Elle} s'en servait de réveil. Toute la maison se levait de bonne humeur, sauf le dimanche.",
		"{Il|Elle} l'appelait « mon orchestre ». Onze notes, et jamais une grève.",
		"Elle a fait trois déménagements sur ses genoux. Les cartons de vaisselle voyageaient derrière.",
	],
	[ # 2 Montre à gousset (Regret)
		"{Il|Elle} la remontait chaque matin avant le café. Le jour où {il|elle} a inversé, tout est parti de travers.",
		"Elle retardait de sept minutes. {Il|Elle} le savait, et arrivait quand même sept minutes en retard.",
		"{Il|Elle} regrette de l'avoir laissée à l'heure d'été toute l'année. Six mois sur douze, c'était faux.",
		"{Il|Elle} la consultait pendant les discours de son beau-frère. Son seul regret : ne jamais l'avoir fait sonner.",
		"Héritée d'un grand-oncle toujours en retard. {Il|Elle} a repris l'objet et la tradition.",
		"{Il|Elle} l'a oubliée le jour du permis. L'examinateur a noté « ponctualité : à revoir ».",
		"{Il|Elle} disait « j'arrive dans cinq minutes » en la regardant. Les aiguilles ne confirmaient jamais.",
		"Elle a chronométré tous ses œufs à la coque. {Il|Elle} regrette surtout celui du 14 juillet, trop cuit.",
		"{Il|Elle} l'avait prêtée « pour la soirée » à un cousin. D'après le cousin, la soirée n'est pas finie.",
		"{Il|Elle} n'a jamais osé dire qu'{il|elle} ne savait pas la remonter. Quelqu'un s'en chargeait, par gentillesse.",
	],
	[ # 3 Lettre (Regret)
		"Une réclamation à la mairie, très ferme, au sujet des pigeons. {Il|Elle} regrette de l'avoir signée « bisous ».",
		"{Il|Elle} l'a postée sans timbre. Le destinataire a payé la taxe et le lui rappelle à chaque Noël.",
		"Écrite un soir de colère. {Il|Elle} y traitait son frère de « courgette », et l'a postée quand même.",
		"Quatre pages pour refuser une invitation. {Il|Elle} y est allé{|e} quand même, par politesse.",
		"a:Une réponse à sa correspondante anglaise, en retard de quarante ans. Elle commence par « Hello ».",
		"La première ligne : « Je ne sais pas comment commencer. » La seconde : « Voilà. »",
		"Elle a fait trois hivers dans la poche du manteau. {Il|Elle} attendait un facteur de confiance.",
		"Elle commence par « Cher » et s'arrête là. {Il|Elle} hésitait encore sur le prénom.",
		"Écrite au Père Noël, retrouvée dans un tiroir. {Il|Elle} regrette de ne pas avoir demandé le vélo.",
		"{Il|Elle} y avait glissé un billet pour un filleul. Mauvaise enveloppe : c'est parti aux impôts.",
	],
	[ # 4 Médaille (Fierté)
		"a:Reçue pour trente ans de service. {Il|Elle} la rangeait dans un tiroir, qu'{il|elle} laissait entrouvert.",
		"Remise un jeudi, pour le mérite régional. {Il|Elle} a dit « ce n'est rien » pendant une heure.",
		"{Il|Elle} la montrait à chaque visiteur, releveur de compteur compris. « Oh, ça ? Une bricole. »",
		"Gagnée à la pétanque, sur un tir que le village raconte encore. {Il|Elle} aussi, surtout.",
		"Remise en public, sous les applaudissements. {Il|Elle} a remercié le micro, puis tout le monde.",
		"{Il|Elle} l'astiquait le dimanche, en racontant la finale. Le récit gagnait une minute par semaine.",
		"Meilleure tarte du canton. {Il|Elle} n'a jamais donné la recette. Jamais.",
		"Elle ne vaut rien chez le bijoutier. {Il|Elle} a demandé une contre-expertise.",
		"Premier prix de dessin de l'école. {Il|Elle} le mentionnait encore sur son CV, rubrique « distinctions ».",
		"Deuxième place sur deux inscrits. {Il|Elle} disait « vice-champion{|ne} », ce qui est exact.",
	],
	[ # 5 Plume (Fierté)
		"{Il|Elle} signait tout avec, même la liste de courses. Surtout la liste de courses.",
		"Reçue à l'école pour « la plus belle écriture de la classe ». {Il|Elle} le rappelait sur chaque carte postale.",
		"a:Pour les lettres importantes seulement. En quarante ans, {il|elle} en a écrit quatre.",
		"Elle a signé un seul contrat et beaucoup de mots d'excuse. Les mots d'excuse étaient mieux écrits.",
		"Jamais une rature. Pour une faute dans une grille de mots croisés, {il|elle} rachetait le journal.",
		"{Il|Elle} avait de l'encre plein les doigts et appelait ça « les mains du métier ». Quel métier, mystère.",
		"Celle de la première dictée sans faute. {Il|Elle} l'a gardée toute sa vie, avec le zéro suivant.",
		"{Il|Elle} a écrit avec à un éditeur : « Vous avez tort. » L'éditeur a encadré la lettre.",
		"{Il|Elle} la tenait comme on tient un sceptre : avec grâce et un peu trop de doigts.",
		"Jamais prêtée. Sauf une fois, à un notaire : {il|elle} n'a pas lâché sa main des yeux.",
	],
	[ # 6 Clé (Espoir)
		"Elle ouvre un studio de neuf mètres carrés. {Il|Elle} y voyait déjà la bibliothèque et le piano.",
		"Elle n'ouvre aucune porte connue. {Il|Elle} l'essayait sur toutes les serrures, on ne sait jamais.",
		"{Il|Elle} la cachait sous le paillasson, pour les amis. Tout l'immeuble était au courant, amis compris.",
		"Celle d'une maison à retaper. {Il|Elle} en parlait comme d'un palais, lézardes comprises.",
		"Pour une future librairie. {Il|Elle} avait déjà choisi le fauteuil des clients qui lisent sans acheter.",
		"Elle ouvre un garage où dort une moto à réparer. « Au printemps », disait-{il|elle}, sans préciser lequel.",
		"Celle d'un antivol. Le vélo a été volé : {il|elle} la gardait pour le jour où il reviendrait.",
		"Elle ouvrait la boîte aux lettres deux fois par jour, au cas où on lui écrirait de loin.",
		"Elle ferme une cabane où {il|elle} préparait « un grand projet ». Pour l'instant, des plans de la cabane.",
		"Elle a changé six fois d'anneau. {Il|Elle} disait qu'un jour, elle trouverait sa serrure.",
	],
	[ # 7 Pousse (Espoir)
		"{Il|Elle} lui parlait chaque matin, des nouvelles du quartier surtout. Elle a poussé vers la fenêtre.",
		"Plantée en mars. {Il|Elle} avait déjà invité les voisins à la récolte, pour août, vinaigrette comprise.",
		"{Il|Elle} n'avait de patience que pour elle. Le micro-ondes, par exemple, se faisait houspiller.",
		"Le hamac était déjà acheté. L'arbre faisait quatre centimètres.",
		"{Il|Elle} la mesurait tous les dimanches, à la règle d'écolier. Les jours sans progrès, {il|elle} arrondissait.",
		"{Il|Elle} tournait le pot d'un quart de tour par jour, « pour qu'elle voie du pays ».",
		"{Il|Elle} lui avait donné un prénom, gardé secret. « Elle choisira quand elle sera grande. »",
		"{Il|Elle} notait sa taille au crayon sur le mur de la cuisine. Elle rattrapait le grille-pain.",
		"Obtenue d'un voisin contre la recette du far breton. Les deux pensent avoir fait une affaire.",
		"Elle sortait d'une fissure du balcon. {Il|Elle} a refusé qu'on l'arrache. « Elle a l'air décidée. »",
	],
]
## Lignes génériques des objets 0 à 7 (tous féminins singuliers) par émotion : Joie, Regret, Fierté, Espoir. L'objet n'y
## est jamais nommé : un pronom (« la », « l' »), ou une désignation vague (« son trésor », « la chose », « sa trouvaille »).
const ITEM_GENERIC := [
	[
		"Son trésor était de toutes les fêtes. {Il|Elle} lui gardait une chaise, « par habitude ».",
		"La chose a déclenché le plus long fou rire de la famille. Il a repris au dessert.",
		"{Il|Elle} en racontait l'histoire avec une fin nouvelle chaque fois. La famille votait.",
		"Son trésor ne servait à rien. C'était exactement ce qui lui plaisait.",
		"La chose a fait le tour de la famille. Chacun jure l'avoir gardée plus longtemps.",
		"Avec son trésor en main, {il|elle} riait trop fort. Les voisins fermaient la fenêtre, puis la rouvraient.",
		"{Il|Elle} la prêtait à tout le monde, et la redemandait avant le dessert.",
		"Son trésor a gagné un concours que personne n'avait organisé. {Il|Elle} a quand même fait un discours.",
	],
	[
		"{Il|Elle} regrette de l'avoir appelée « ce machin » devant celui qui la lui offrait.",
		"{Il|Elle} l'a laissée dans un bus, un jeudi. Le chauffeur l'a rapportée, avec un sermon.",
		"{Il|Elle} devait la rendre à sa sœur. {Il|Elle} lui en a offert une autre, en moins bien.",
		"La chose n'a jamais changé de place. {Il|Elle} a seulement changé d'avis, plusieurs fois.",
		"{Il|Elle} a dit « je la range et j'arrive ». Le dîner a refroidi.",
		"{Il|Elle} n'a jamais avoué l'avoir fait tomber dans la soupe. Personne n'a rien remarqué au goût.",
		"{Il|Elle} l'a oubliée chez un ami et n'a pas osé la réclamer. L'ami n'osait pas la rendre.",
		"{Il|Elle} l'a promise à deux neveux à la fois. Les repas de famille s'en souviennent.",
	],
	[
		"a:La preuve d'un travail dont {il|elle} ne parlait pas, sauf à ceux qui ne demandaient rien.",
		"{Il|Elle} disait « oh, cette vieille chose » en la caressant. Personne n'était dupe.",
		"{Il|Elle} la dépoussiérait avant chaque visite, et la visite avant de la laisser approcher.",
		"a:Son trésor lui a valu trois lignes dans le bulletin municipal. {Il|Elle} les citait de mémoire.",
		"{Il|Elle} la présentait avant sa propre famille. La famille avait fini par s'y faire.",
		"Son trésor trônait sur la cheminée, légèrement trop près du centre.",
		"{Il|Elle} tenait un cahier des gens à qui {il|elle} l'avait montrée. Le facteur y figure onze fois.",
		"On ne la lui a pas offerte : {il|elle} l'a gagnée. {Il|Elle} tenait à la nuance, et aux majuscules.",
	],
	[
		"{Il|Elle} la gardait pour « le bon moment ». {Il|Elle} en a refusé plusieurs, par exigence.",
		"Son trésor devait changer sa vie dès lundi. Chaque lundi, c'était confirmé.",
		"{Il|Elle} l'a montrée à une voyante. La voyante a vu « du mouvement », {il|elle} a acheté des valises.",
		"{Il|Elle} disait « tu verras » à son trésor. À voix haute, devant les invités.",
		"La chose était la pièce maîtresse de son projet. Le projet tenait sur un ticket de métro.",
		"{Il|Elle} avait réservé un taxi pour le jour où son trésor servirait enfin. Le taxi a fini par rappeler.",
		"Avec son trésor, {il|elle} attendait un signe. Il en est passé trois, {il|elle} voulait être sûr{|e}.",
		"Un jour, {il|elle} en ferait quelque chose. Ce jour avait déjà une date approximative.",
	],
]

## Pour les objets 8 à 59 (genre et nombre variables) : l'objet n'est jamais nommé ni repris par un pronom accordé (sauf
## « en » et « y ») : il passe par une désignation qui porte son propre genre (« son trésor », « la chose », « sa trouvaille »,
## « sa merveille »). Deux lignes au plus à 14 px.
const ITEM_GENERIC_X := [
	[
		"{Il|Elle} a gagné sa babiole à la kermesse, au lancer d'anneaux. {Il|Elle} visait le jambon.",
		"{Il|Elle} appelait la chose « Gérard ». Gérard partait en vacances avec la famille.",
		"{Il|Elle} prêtait son trésor aux voisins pour les fêtes. Il y avait une liste d'attente.",
		"{Il|Elle} emportait la chose en pique-nique, entre le melon et le pâté. Pour l'ambiance.",
		"{Il|Elle} photographiait son trésor partout. L'album s'appelle « Vacances à Palavas ».",
		"{Il|Elle} montrait sa trouvaille au facteur chaque matin. Le facteur restait pour le café.",
		"À Pâques, {il|elle} cachait son trésor à la place des œufs. Les neveux préféraient.",
		"{Il|Elle} avait inventé une danse pour la chose. Deux pas et un clin d'œil.",
		"{Il|Elle} en a fait une chanson. Le boulanger la sifflait en rendant la monnaie.",
		"Les jours de pluie, {il|elle} sortait son trésor et décrétait dimanche. Ça marchait.",
		"{Il|Elle} a fait coudre une housse sur mesure pour la chose. La couturière en parle encore.",
		"Avec son trésor, {il|elle} entrait dans les fêtes sans invitation. On lui gardait du gâteau.",
	],
	[
		"{Il|Elle} a vendu son trésor au vide-grenier, puis a suivi l'acheteur tout l'après-midi.",
		"{Il|Elle} a rangé la chose en lieu sûr. Si sûr qu'{il|elle} cherche encore le lieu.",
		"{Il|Elle} a montré sa trouvaille à sa belle-mère. Son avis tenait en un mot : « Tiens. »",
		"{Il|Elle} disait avoir rapporté la chose de Venise. C'était la brocante de Brive.",
		"{Il|Elle} a emballé la chose pour un anniversaire. Au dernier moment : des chaussettes.",
		"{Il|Elle} a misé sa trouvaille à la belote, avec trois as en main. Et pas un atout.",
		"{Il|Elle} a mis la chose au grenier, carton « Divers 2 ». Le « Divers 1 » a disparu aussi.",
		"{Il|Elle} a prêté son trésor à un neveu « cinq minutes ». Le neveu a grandi, il joue encore avec.",
		"{Il|Elle} a confié son trésor à un cousin qui déménageait « juste à côté ». À Montréal.",
		"{Il|Elle} a échangé la chose contre un grille-pain. Il ne grillait que d'un côté.",
		"{Il|Elle} a oublié son trésor dans un hôtel à Quimper. {Il|Elle} y retournait chaque été.",
		"a:{Il|Elle} a gardé la chose trente ans dans son emballage. Le plastique est comme neuf.",
	],
	[
		"{Il|Elle} exposait son trésor sur un coussin de velours. On s'essuyait les pieds deux fois.",
		"{Il|Elle} a fait assurer sa merveille pour une somme que l'assureur relit à voix basse.",
		"{Il|Elle} montrait sa merveille d'un air modeste, en attendant qu'on insiste. On insistait.",
		"{Il|Elle} a refusé de vendre son trésor à un antiquaire. L'antiquaire n'avait rien proposé.",
		"{Il|Elle} parlait d'une « pièce unique » en montrant la chose. Le catalogue en avait quarante.",
		"a:Dans son discours de départ à la retraite, {il|elle} a cité son trésor avant la famille.",
		"{Il|Elle} a fait poser une étagère rien que pour la chose. Le menuisier a eu la visite commentée.",
		"{Il|Elle} a fait expertiser son trésor. « Valeur sentimentale. » {Il|Elle} a demandé le montant.",
		"{Il|Elle} a posé avec son trésor pour la photo de mariage. Le conjoint est un peu coupé.",
		"{Il|Elle} a fait une conférence sur la chose. Salle comble : {il|elle} avait invité la famille.",
		"{Il|Elle} nettoyait son trésor au coton-tige, le dimanche. La famille disait « la cérémonie ».",
		"{Il|Elle} a fait passer son trésor dans la gazette locale. {Il|Elle} en a acheté vingt.",
	],
	[
		"{Il|Elle} a fait graver une plaque pour son trésor. La date est restée en blanc, exprès.",
		"{Il|Elle} avait prévu une place pour la chose dans sa future maison. Restait la maison.",
		"{Il|Elle} emportait son trésor au tirage du loto. Le gros lot n'était plus très loin.",
		"Pour montrer sa trouvaille à la télé, {il|elle} a écrit onze lettres. La douzième était prête.",
		"{Il|Elle} avait ouvert un livret d'épargne au nom de la chose. Il y avait déjà onze euros.",
		"{Il|Elle} comptait faire le tour du monde avec son trésor. Départ prévu après la sieste.",
		"Chaque premier janvier, {il|elle} trinquait avec la chose. L'année serait la bonne.",
		"{Il|Elle} prenait des cours de peinture pour peindre la chose. Le premier tableau avançait.",
		"{Il|Elle} sortait son trésor à chaque vide-grenier. Un connaisseur finirait par passer.",
		"{Il|Elle} avait commandé un écrin pour la chose. L'ébéniste avançait d'une planche par an.",
		"{Il|Elle} voulait proposer son trésor au Louvre. La lettre faisait déjà trois pages.",
		"{Il|Elle} gardait son trésor pour un premier rendez-vous. Le rendez-vous prenait son temps.",
	],
]

## Remarque d'objet brisé, objets 8 à 59 : aucun accord sur l'objet, aucune ligne reprise de BROKEN. Elle suit la ligne
## d'objet sur la fiche : une seule ligne à 14 px, sinon la fiche déborde (voir `dev/personas_test`).
const BROKEN_X := [
	"Casse constatée. L'Atelier dit « chic, un puzzle ».",
	"Trois morceaux et un éclat timide. Tout le monde est là.",
	"Un éclat a sauté au plafond. On attend qu'il redescende.",
	"En pièces détachées, sans notice. L'Atelier improvise.",
	"Petite casse. L'âme demande si ça se voit. Un peu.",
	"Les morceaux arrivent en file indienne. Ils ont l'habitude.",
	"Réparable, dit l'Atelier. L'Atelier le dit même du lundi.",
	"Casse notée au registre, à l'encre violette, pour le moral.",
	"Les morceaux ont un nom. Le plus grand s'appelle Roger.",
	"Un morceau manque. Le Service des Doublons enquête.",
	"Les squelettes de l'Atelier s'ennuyaient. Plus maintenant.",
	"En morceaux, dans une boîte à chaussures. Taille 42.",
	"Tous les morceaux sont là, et un en trop.",
	"Les squelettes ont mis leur tablier du dimanche.",
	"Casse légère. L'âme a dit « c'est rien » trois fois.",
	"Quelques éclats en moins. L'Atelier en a en stock.",
	"En miettes, mais des miettes de qualité.",
	"Un peu de colle astrale, et il n'y paraîtra plus.",
	"Casse enregistrée. L'Atelier ouvre plus tôt, exprès.",
	"Rien de perdu. Un bouton de manchette en prime.",
	"Les squelettes s'y connaissent, en morceaux.",
	"Casse sans gravité. Le formulaire, lui, fait quatre pages.",
]

## Remarque d'objet brisé, objets 0 à 7 (tous féminins singuliers) : une seule ligne à 14 px, comme BROKEN_X.
const BROKEN := [
	"Cassée net. Les squelettes de l'Atelier adorent ça.",
	"Arrivée en trois morceaux, tous très polis.",
	"Fendue. L'âme jure que c'était déjà comme ça.",
	"Brisée en deux. L'Atelier a déjà chauffé la colle.",
	"Cassée, mais avec élégance : en parts égales.",
	"En morceaux. Un squelette s'est porté volontaire.",
	"Fêlée de haut en bas. L'Atelier dit « du travail fin ».",
	"Brisée pendant le transport. Les Tubes nient tout.",
	"Il manque un éclat. Il est sûrement dans le formulaire.",
	"Cassée. L'Atelier ne fait pas de devis, que de la colle.",
	"Un peu cassée, dit l'âme, les bras très écartés.",
	"Cassée en arrivant. C'est le dépaysement, paraît-il.",
	"Fêlée. La colle astrale sent la vanille, elle adore.",
	"Elle s'est fendue au tampon. Le tampon s'en veut.",
	"Cassée. Le guichet offre la réparation et un café.",
	"Brisée, mais tous les morceaux ont répondu à l'appel.",
	"Fendue. L'Atelier promet de ne pas toucher au caractère.",
	"Cassée en deux. Les moitiés tiennent à rester ensemble.",
	"En miettes. L'Atelier a déjà recollé un nuage, une fois.",
	"Brisée. On a pris le formulaire jaune, il est plus gai.",
	"Cassée. Les morceaux voyagent dans du papier de soie.",
	"Elle a cédé au guichet. Le guichet présente ses excuses.",
	"Cassée. Elle part à l'Atelier en tube, bien calée.",
	"Brisée net. L'Atelier sort la colle des grands jours.",
	"Elle est tombée du tapis. Le tapis nie tout.",
	"Fêlée, mais pas vexée. Elle en a vu d'autres.",
	"Un morceau a filé sous le guichet. Il boude.",
	"Cassée. Le carton disait « fragile », en tout petit.",
]

## Remarque manuscrite du guichet quand l'âme est servie : deux lignes au plus en écriture manuscrite. Aucun mot sur la mort
## (elle finit aussi sur la fiche d'un animal) ; le guichet n'a pas de genre (ni « ravi », ni « désolé ») ; ni Atelier ni
## squelettes : la remarque s'affiche dès la première âme.
const SERVE := [
	"Dossier classé. L'âme a dit merci au tampon, ce qui est rare.",
	"Rendu en main propre. {Il|Elle} est reparti{|e} en serrant le paquet très fort.",
	"Tamponné du premier coup. L'encre était de bonne humeur.",
	"Affaire réglée. Le suivant attend déjà, son ticket bien droit.",
	"Classé sous « Bonnes nouvelles ». Le classeur était presque vide, ça lui fait du bien.",
	"{Il|Elle} a demandé s'il fallait signer. Non, mais {il|elle} a signé quand même.",
	"Objet rendu, café encore chaud. Journée exceptionnelle.",
	"L'âme est repartie en sifflotant. Le règlement ne l'interdit pas, on a vérifié.",
	"Service rendu. {Il|Elle} a laissé un bonbon sur le comptoir, à la menthe.",
	"Le Service Qualité veut qu'on note la satisfaction. Noté : très.",
	"Formulaire 38-B validé. Personne ne sait ce qu'est le 38-B, mais il est validé.",
	"{Il|Elle} a serré la main du guichet, puis celle du tampon.",
	"Dossier bouclé avant la pause. La pause remercie.",
	"{Il|Elle} est reparti{|e} par la mauvaise sortie, en saluant. Personne n'a osé corriger.",
	"Archivé au rayon « Retrouvailles ». C'est le rayon le mieux rangé.",
	"{Il|Elle} a fait deux courbettes. Le guichet en a rendu deux, par équité.",
	"Le tampon a claqué net. Même la Direction a dû l'entendre, à l'étage.",
	"Le Service des Doublons n'a rien à redire. Il cherche encore pourquoi.",
	"Suivant. Ce n'est pas un ordre, c'est une invitation.",
	"{Il|Elle} a trouvé la file très agréable. C'est faux, mais c'est gentil.",
	"Dossier traité avec soin, et un trombone neuf. Rien n'est trop beau.",
	"L'archiviste a dit « enfin un dossier propre ». Il ne le dit jamais.",
	"Rendu avec le sourire. Le sourire n'est pas réglementaire, il est toléré.",
	"{Il|Elle} a demandé un reçu, pour le principe. Le reçu est très réussi.",
	"Tout est en ordre. Même le trombone a l'air content.",
	"{Il|Elle} est revenu{|e} trois fois dire merci. La file a fini par répondre « de rien ».",
	"Service terminé. Le sous-sol sent un peu moins le carton.",
	"Validé. Le tampon a fait « clac » avec conviction.",
	"Aucune réclamation. Le registre des réclamations prend la poussière, il adore ça.",
	"{Il|Elle} a demandé si on pouvait se revoir. Le règlement dit non. Le guichet dit peut-être.",
	"Il reste du café pour le suivant, ce qui tient de l'exploit.",
	"Dossier rangé dans le bon tiroir, du premier coup. On va l'encadrer.",
	"Signé, tamponné. L'âme a gardé le stylo. On en commande un autre.",
	"{Il|Elle} a dit « c'est exactement ça ». Le guichet a rosi.",
	"Satisfaction de l'usager : grande. Satisfaction du guichet : pareille.",
	"Case « Autre remarque » : {il|elle} y a dessiné une fleur.",
	"{Il|Elle} a promis d'écrire. L'adresse du bureau tient sur quatre lignes.",
	"Traitement express. La Direction demande comment on a fait. Secret de guichet.",
	"Âme servie, file avancée d'une place. Tout le monde a fait un pas, ensemble.",
	"Pourboire laissé : un bouton et une pastille. Acceptés tous les deux.",
	"Dossier bouclé. L'agrafeuse a tenu bon jusqu'au bout.",
	"{Il|Elle} a dit « vous êtes un ange ». Ce n'est pas le service, mais merci.",
	"Le guichet a reçu un clin d'œil. Il ne sait pas quoi en faire, il le garde.",
	"{Il|Elle} a fait au revoir à toute la file, une âme après l'autre.",
	"Rendu à l'heure. L'heure n'est pas précisée, mais c'était la bonne.",
	"Classement : vert. Vert veut dire « reparti content ». On n'a pas d'autre couleur.",
	"{Il|Elle} a demandé où était la sortie. Partout, en principe.",
	"Pile des dossiers réussis : un de plus. La pile penche, c'est bon signe.",
	"Le tampon voulait un deuxième passage. On l'a retenu.",
	"Tout s'est bien passé. Le Service Qualité enquête, par habitude.",
	"Fiche rangée entre deux dossiers très sympathiques. Elle s'y plaira.",
	"{Il|Elle} a vérifié deux fois, puis remercié trois fois.",
	"{Il|Elle} est reparti{|e} en racontant l'histoire à toute la file.",
	"Dossier classé. Le classeur s'est refermé avec un petit soupir d'aise.",
	"La file a avancé d'un coup. Record noté au tableau, à la craie.",
	"Service rendu. Le Service des Doublons en voudrait un deuxième, pour comparer.",
	"{Il|Elle} a pris une pastille, puis une deuxième, pour la route.",
	"Case « Satisfait » cochée si fort qu'elle a un trou.",
	"Le registre a une ligne de plus. Elle est droite, c'est déjà ça.",
	"La Direction, consultée, a répondu « très bien » sans lever la tête.",
	"Tout est rentré dans l'ordre. L'ordre était content de revoir tout le monde.",
	"Bonne pioche. {Il|Elle} est reparti{|e} en vérifiant que tout y était.",
	"Il a fallu trois tampons. Le premier était timide.",
	"Dossier sans faute. La relectrice de l'étage a pu souffler.",
	"Objets rendus ni repris ni échangés. Le guichet plaisante, évidemment.",
	"{Il|Elle} a demandé s'il y avait un livre d'or. Il y en a un, depuis tout à l'heure.",
	"La file a fait une haie d'honneur, sans le faire exprès.",
	"Fiche partie aux Archives. L'archiviste la rangera à hauteur d'yeux.",
	"Rien à signaler, sauf un « merci » très bien articulé.",
	"Classé. Le dossier suivant a de la concurrence.",
	"Service terminé. Le café a refroidi, pour la bonne cause.",
	"{Il|Elle} a dit « à bientôt ». Pas de case pour ça : on l'a noté dans la marge.",
	"{Il|Elle} a demandé si on faisait aussi les doubles de clés. Pas encore.",
	"Délai de traitement : raisonnable. Le guichet n'en revient pas.",
]
## Remarques selon l'émotion : Joie, Regret, Fierté, Espoir (tirées trois fois sur dix). Mêmes règles que SERVE.
const SERVE_EMO := [
	[
		"Fou rire au guichet. On l'a classé avec le dossier, entre deux pages.",
		"{Il|Elle} riait encore en partant. La file a ri aussi, sans savoir pourquoi.",
		"Dossier rangé en haut de la pile, pour l'exemple. Il y a des confettis dedans.",
		"Bonne humeur constatée. Le tampon prévu pour ça servait pour la première fois.",
		"Le guichet a souri. Le Service Qualité demande une copie du sourire.",
		"{Il|Elle} a chantonné tout le long. Le guichet connaît le refrain, maintenant.",
	],
	[
		"Un petit regret déposé au guichet. Il sera traité avec les objets trouvés.",
		"Regret rangé au rayon « Pas grave ». C'est le plus grand rayon du sous-sol.",
		"{Il|Elle} a présenté ses excuses à l'objet. L'objet les a acceptées, d'après nos fiches.",
		"{Il|Elle} a soupiré « enfin ». Le soupir est classé avec le reste.",
		"Regret de petite taille, format poche. {Il|Elle} est reparti{|e} sans.",
		"Les mots pas dits sont rangés dans une enveloppe kraft. On les rendra sur demande.",
	],
	[
		"Dossier de qualité. Le guichet se tient un peu plus droit.",
		"Tampon posé bien droit. {Il|Elle} a vérifié à la règle.",
		"{Il|Elle} a demandé une copie du dossier, pour l'encadrer. Accordé.",
		"Mention très bien. {Il|Elle} a fait semblant de ne pas la voir, puis l'a relue deux fois.",
		"Beau dossier. On le range devant, pour le voir en passant.",
		"{Il|Elle} a corrigé une faute du formulaire. Avec raison, et un certain plaisir.",
	],
	[
		"Dossier ouvert sur la suite. Merci de ne pas le refermer trop vite.",
		"À suivre. Le formulaire a une page de plus, au cas où.",
		"{Il|Elle} est reparti{|e} en faisant des projets. Le guichet en a fait un aussi : la pause.",
		"Le guichet ne promet rien. Il garde la place au chaud, c'est déjà beaucoup.",
		"{Il|Elle} a laissé son adresse « pour la prochaine fois ». Classée avec soin.",
		"{Il|Elle} a demandé ce qui venait après. La suite, a dit le guichet. C'est vrai.",
	],
]

## Petites histoires : [objet, cause, dernière parole, ligne d'objet] qui se répondent (objets 0 à 7, émotion native).
## Tirées pour une fiche générique, et pour une âme humaine dessinée quand elle prend une cause générale.
## Cause : deux lignes au plus à 14 px avec « Décès : » ; ligne d'objet : deux lignes au plus. Ni la cause ni la ligne
## d'objet ne nomment l'objet : la fiche les montre dès le premier indice (la parole, elle, ne s'affiche pas).
const STORIES := [
	[0, "Mort{|e} au millième lancer de la soirée. Le chien en demandait un mille et unième.", "Une dernière, et on rentre.", "Le chien la rapportait chaque soir, trempée, avec l'air de dire « encore »."],
	[0, "Mort{|e} en contestant un point. Dehors d'un millimètre, d'après {lui|elle}, et d'après personne d'autre.", "Elle était dehors. Je maintiens.", "Au cœur du point contesté. Le débat a duré plus longtemps que le match, et en mieux."],
	[1, "Mort{|e} en fredonnant son air préféré un demi-ton trop bas, comme l'original.", "Remontez-la, elle joue mieux en fin de course.", "Elle joue un demi-ton trop bas. {Il|Elle} disait que c'était le bon."],
	[1, "Mort{|e} en apprenant la valse à toute une noce, dans la cuisine. La noce a suivi jusqu'au matin.", "Un, deux, trois, et on tourne.", "Elle joue une valse de onze mesures. La noce l'a dansée en boucle, cuisine comprise."],
	[2, "Mort{|e} sur un banc de la gare, en avance de cinq minutes. Le train, lui, en avait six.", "J'avais prévu large, pourtant.", "Avancée de cinq minutes, pour ne rien rater. Le train n'a jamais été consulté."],
	[2, "Mort{|e} en se mettant à l'heure de la gare. L'horloge avait tort depuis des années.", "C'est elle qui retarde, pas moi.", "{Il|Elle} la comparait à l'horloge de la gare. Les deux se faisaient la tête."],
	[3, "Mort{|e} en cherchant un timbre dans le tiroir du bas. Il y en avait onze, tous périmés.", "Je la posterai demain, promis.", "Prête depuis mars. {Il|Elle} cherchait encore le bon timbre."],
	[3, "Mort{|e} dans la file de la poste, au guichet « Autres opérations ». C'était le bon, en plus.", "C'est juste pour un timbre.", "Des excuses à sa sœur, sur quatre pages, pour un pull rétréci. La sœur ne l'avait pas remarqué."],
	[4, "Mort{|e} pendant son discours de remerciement, au quarantième merci. Il en restait trois.", "Et merci à la boulangère, qui se reconnaîtra.", "Gagnée le jour du discours historique. On y remerciait jusqu'à la boulangère."],
	[4, "Mort{|e} en astiquant son trésor pour la cent unième fois. Il brillait depuis la centième.", "Elle n'est pas encore tout à fait propre.", "Elle brille tellement qu'on s'y recoiffe. Les voisins passaient exprès, avec un peigne."],
	[5, "Mort{|e} en cherchant le mot juste. Il était dans le dictionnaire, page 212, bien rangé.", "Le mot juste, c'était « exquis ». Notez-le.", "Gardée pour le dernier chapitre. Le brouillon fait trois cents pages, dont deux bonnes."],
	[5, "Mort{|e} en relisant son meilleur paragraphe pour la vingtième fois. Il était toujours aussi bon.", "Ne touchez pas à la virgule.", "Elle a corrigé trois fois la même virgule. {Il|Elle} a fini par la laisser gagner."],
	[6, "Mort{|e} en s'enfermant dehors, trois fois dans la même journée.", "Demain, je fais un double.", "Toujours à l'intérieur quand {il|elle} était dehors. Le double était prévu pour demain."],
	[6, "Mort{|e} le jour de l'emménagement, en cherchant le carton « Cuisine ». Il était marqué « Divers ».", "Pas la peine d'aider, je sais où tout est.", "Elle ouvre le nouvel appartement. Il n'y a qu'un fauteuil, et {il|elle} l'a essayé."],
	[7, "Mort{|e} en lisant à son pot de fleurs un livre sur les grands arbres. Pour le motiver.", "Regarde bien. Toi aussi, un jour.", "Elle a gagné deux centimètres pendant la lecture. {Il|Elle} a tenu à finir le chapitre."],
	[7, "Mort{|e} en annonçant sa future forêt à tout le quartier. Pour l'instant, un pot et un panneau.", "Ici, il y aura de l'ombre.", "Quatre centimètres et un panneau « Forêt ». {Il|Elle} y a mis un banc, pour les promeneurs."],
]


## Fiche générique dont l'objet porte l'émotion de l'âme : part des petites histoires (`STORIES`).
const STORY_SHARE := 0.15
## Âme humaine dessinée : part des causes tirées du pool général (`DEATHS`) au lieu de celles du personnage, pour varier
## les fiches d'un même dessin. Parmi elles, quand l'objet porte l'émotion de l'âme, part des petites histoires.
const GENERAL_SHARE := 1.0 / 3.0
const GENERAL_STORY_SHARE := 0.5


## `perso` : identifiant du personnage dessiné (`SpiritView.character_id`, ex. "cuisinier", "chien"). Connu de
## `SoulsPersonas` : le nom, le sexe, l'âge et le métier sont ceux du personnage, la cause aussi (sauf une fois sur trois
## pour une âme humaine : voir `_generate_persona`). Vide ou inconnu : fiche générique.
## `death_label` : libellé de la ligne de cause sur la fiche (« Décès » ; « Plus belle bêtise » pour une âme animale).
static func generate(emotion: int, item_id: int, sd: int, perso: String = "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var emo: int = clampi(emotion, 0, 3)
	var it: int = clampi(item_id, 0, OBJ.size() - 1)   # 0..7 : fiches propres à l'objet ; 8..59 : lignes sans accord (ITEM_GENERIC_X, BROKEN_X)
	if Personas.has(perso):
		return _generate_persona(rng, emo, it, Personas.of(perso))
	var fem: bool = rng.randi() % 2 == 0
	var first: String = _pick(rng, FIRST_F if fem else FIRST_M)
	var last: String = _pick(rng, LASTS)
	var job: PackedStringArray = _pick(rng, JOBS).split("|")
	var job_m: String = job[0]
	var job_f: String = job[1] if job[1] != "" else job[0]
	var tag: String = job[2]
	var age: int = _age(rng, job[3])
	# Les items 2k et 2k+1 portent l'émotion native k : objet et ton restent alors cohérents.
	var native: bool = it < 8 and (it >> 1) == emo
	var story: Array = []
	var story_roll: float = rng.randf()
	if native and story_roll < STORY_SHARE:
		story = _pick_story(rng, it)
	var death: String
	var last_words: String
	var item_line: String
	if not story.is_empty():
		death = story[1]
		last_words = story[2]
		item_line = story[3]
	else:
		var job_pool: Array = []
		for g in tag.split(","):
			if JOB_DEATHS.has(g):
				job_pool.append_array(JOB_DEATHS[g])
		if not job_pool.is_empty() and rng.randf() < 0.4:
			death = _cause(rng, job_pool, age, it)
		else:
			death = _cause(rng, DEATHS, age, it)
		last_words = _last_words(rng, emo)
		item_line = _item_line(rng, emo, it, age)
	var broken: String = _pick(rng, BROKEN_X if it >= 8 else BROKEN)
	var serve: String = _serve_line(rng, emo)
	return {
		"name": "%s %s" % [first, last],
		"age": age,
		"job": job_f if fem else job_m,
		"death": _fmt(death, fem, it),
		"last_words": _fmt(last_words, fem, it),
		"item_line": _fmt(item_line, fem, it),
		"broken_line": _fmt(broken, fem, it),
		"serve_line": _fmt(serve, fem, it),
		"death_label": Personas.LABEL_DEATH,
	}


## Identité des âmes dessinées. Chargée par chemin : la classe reste connue d'un projet qui n'a pas été réimporté.
const Personas := preload("res://scripts/data/souls_personas.gd")


## Fiche d'une âme dessinée : nom, sexe, âge, métier, cause et paroles viennent de son personnage ; la ligne d'objet, la
## ligne d'objet brisé et la remarque de service sont tirées comme pour une fiche générique. Une âme humaine sur trois
## (`GENERAL_SHARE`) prend une cause du pool général (`DEATHS`, filtrée par son âge) ; si l'objet porte son émotion, c'est
## une fois sur deux une petite histoire (`STORIES`), qui apporte aussi ses paroles et sa ligne d'objet. Une âme animale
## garde toujours ses bêtises, et `"general": false` garde un personnage humain sur ses propres causes.
static func _generate_persona(rng: RandomNumberGenerator, emo: int, it: int, p: Dictionary) -> Dictionary:
	var fem: bool = bool(p.get("fem", false))
	var animal: bool = bool(p.get("animal", false))
	var first: String = _pick(rng, FIRST_F if fem else FIRST_M)
	var last: String = _pick(rng, LASTS)
	var full_name: String = "%s %s" % [first, last]
	var names: Array = p.get("names", [])
	if not names.is_empty():
		# nom de scène ou petit nom ; [P] et [N] reprennent le prénom et le nom tirés
		full_name = _pick(rng, names).replace("[P]", first).replace("[N]", last)
	var ages: Array = p.get("age", [23, 66])
	var age: int = rng.randi_range(int(ages[0]), int(ages[1]))
	var job: String = _pick(rng, p.get("jobs", [""]))
	var death: String = _cause(rng, p.get("deaths", [""]), -1, it)
	# Une âme animale n'a jamais de dernières paroles : sans les siennes (ce qu'elle dit au guichet), la ligne reste vide.
	var last_words: String = ""
	var words: Array = p.get("words", [])
	if not words.is_empty():
		last_words = _pick(rng, words)
	elif not animal:
		last_words = _last_words(rng, emo)
	var item_line: String = _item_line(rng, emo, it, age)
	if not animal and bool(p.get("general", true)) and rng.randf() < GENERAL_SHARE:
		var story: Array = []
		if it < 8 and (it >> 1) == emo and rng.randf() < GENERAL_STORY_SHARE:
			story = _pick_story(rng, it)
		if story.is_empty():
			death = _cause(rng, DEATHS, age, it)
		else:
			death = story[1]
			last_words = story[2]
			item_line = story[3]
	var broken: String = _pick(rng, BROKEN_X if it >= 8 else BROKEN)
	var serve: String = _serve_line(rng, emo)
	return {
		"name": full_name,
		"age": age,
		"job": _fmt(job, fem, it),
		"death": _fmt(death, fem, it),
		"last_words": _fmt(last_words, fem, it),
		"item_line": _fmt(item_line, fem, it),
		"broken_line": _fmt(broken, fem, it),
		"serve_line": _fmt(serve, fem, it),
		"death_label": Personas.label_of(p),
	}


## Fiche d'un Dossier Prioritaire (construite par le comptoir) : libellé de la ligne de cause, « Décès » sauf si le dossier
## porte le sien (`death_label` : « Plus belle bêtise » pour Barnabé, le chien du dossier 102).
static func dossier_label(d: Dictionary) -> String:
	return String(d.get("death_label", Personas.LABEL_DEATH))


## Cause du dossier pour la fiche. Avec un libellé à lui, le texte qui le précède dans `death` (« Néant. Plus belle
## bêtise : », que garde l'écran des Dossiers sous « Cause du décès ») est retiré, et la suite prend une majuscule.
static func dossier_death(d: Dictionary) -> String:
	var death := String(d.get("death", ""))
	var label := dossier_label(d)
	var at := death.find(label + " : ")
	if label != Personas.LABEL_DEATH and at >= 0:
		death = death.substr(at + label.length() + 3)
		death = death.substr(0, 1).to_upper() + death.substr(1)
	return death


## Ligne d'objet d'une fiche de Dossier Prioritaire. La fiche la montre dès le premier indice, pendant la recherche : elle
## ne nomme donc pas l'objet (le fantôme l'a dit dans son récit ; l'écran des Dossiers, lui, le nomme une fois l'âme servie).
const DOSSIER_ITEM := [
	"Objet perdu : décrit de vive voix.",
	"Objet perdu : voir la déposition.",
	"Objet perdu : « vous verrez bien ».",
]


static func dossier_item_line(d: Dictionary) -> String:
	return DOSSIER_ITEM[int(d.get("id", 0)) % DOSSIER_ITEM.size()]


## Cause tirée de `pool` (filtrée selon l'âge si `age` >= 0) qui ne nomme pas l'objet `it` : la fiche montre la cause dès le
## premier indice, et le nom de l'objet y donnerait la réponse. Quelques essais, puis la dernière tirée.
static func _cause(rng: RandomNumberGenerator, pool: Array, age: int, it: int) -> String:
	var s := ""
	for _t in 8:
		s = _pick_gated(rng, pool, age) if age >= 0 else _pick(rng, pool)
		if not names_item(s, it):
			return s
	return s


## Vrai si `s` nomme l'objet `it` : son nom (`OBJ_N`) ou son nom principal (le premier mot, « roman » pour le premier
## roman), en mot entier, au singulier ou au pluriel (« clés » dans « porte-clés » compte).
static func names_item(s: String, it: int) -> bool:
	var low := s.to_lower()
	var words: PackedStringArray = String(OBJ_N[it]).split(" ")
	var main: String = words[1] if words[0] == "premier" and words.size() > 1 else words[0]
	for w: String in [String(OBJ_N[it]), main]:
		var at := low.find(w)
		while at >= 0:
			var end := at + w.length()
			if end < low.length() and (low[end] == "s" or low[end] == "x"):
				end += 1
			if (at == 0 or not _is_letter(low[at - 1])) and (end >= low.length() or not _is_letter(low[end])):
				return true
			at = low.find(w, at + 1)
	return false


static func _is_letter(c: String) -> bool:
	return c.to_upper() != c.to_lower()


## Une petite histoire de l'objet `it` (objets 0 à 7), ou un tableau vide s'il n'en a pas.
static func _pick_story(rng: RandomNumberGenerator, it: int) -> Array:
	var pool: Array = []
	for s: Array in STORIES:
		if int(s[0]) == it:
			pool.append(s)
	if pool.is_empty():
		return []
	return pool[rng.randi() % pool.size()]


## Dernières paroles : le plus souvent d'une famille favorite de l'émotion (`LAST_PREF`), sinon de n'importe laquelle.
static func _last_words(rng: RandomNumberGenerator, emo: int) -> String:
	var families: Array = LAST_PREF[emo]
	var fam: int = rng.randi() % LAST_WORDS.size()
	if rng.randf() < 0.65:
		fam = families[rng.randi() % families.size()]
	return _pick(rng, LAST_WORDS[fam])


## Ligne d'objet : propre à l'objet quand il porte l'émotion de l'âme (items 2k et 2k+1 pour l'émotion k), sinon générique.
static func _item_line(rng: RandomNumberGenerator, emo: int, it: int, age: int) -> String:
	var native: bool = it < 8 and (it >> 1) == emo
	if native and rng.randf() < 0.7:
		return _pick_gated(rng, ITEM_LINES[it], age)
	return _pick_gated(rng, ITEM_GENERIC_X[emo] if it >= 8 else ITEM_GENERIC[emo], age)


## Remarque du guichetier : générale, ou propre à l'émotion trois fois sur dix.
static func _serve_line(rng: RandomNumberGenerator, emo: int) -> String:
	var serve: String = _pick(rng, SERVE)
	if rng.randf() < 0.3:
		serve = _pick(rng, SERVE_EMO[emo])
	return serve


static func _pick(rng: RandomNumberGenerator, arr: Array) -> String:
	return arr[rng.randi() % arr.size()]


static func _age(rng: RandomNumberGenerator, cls: String) -> int:
	match cls:
		"y":
			return rng.randi_range(19, 27)
		"o":
			return rng.randi_range(66, 96)
		"s":
			return (rng.randi_range(35, 66) + rng.randi_range(35, 66)) / 2
		"f":
			return (rng.randi_range(30, 88) + rng.randi_range(30, 88)) / 2
	return rng.randi_range(23, 66)


## Tire une chaîne compatible avec l'âge (préfixes "o:" 78+, "a:" 50+, "m:" 65-, "y:" 30-).
static func _pick_gated(rng: RandomNumberGenerator, pool: Array, age: int) -> String:
	for _t in 16:
		var s: String = _pick(rng, pool)
		var ok := true
		if s.begins_with("o:"):
			ok = age >= 78
		elif s.begins_with("a:"):
			ok = age >= 50
		elif s.begins_with("m:"):
			ok = age <= 65
		elif s.begins_with("y:"):
			ok = age <= 30
		if ok:
			return s.substr(2) if s.substr(1, 1) == ":" else s
	for c in pool:
		var t: String = c
		if t.substr(1, 1) != ":":
			return t
	return "Mort{|e} en pleine formalité, avec toutes les pièces."


## Résout les jetons {a|b} (accord), {o}, {O}, {n}.
static func _fmt(s: String, fem: bool, item_id: int) -> String:
	var out := ""
	var i := 0
	while i < s.length():
		var j: int = s.find("}", i) if s[i] == "{" else -1
		if j < 0:
			out += s[i]
			i += 1
			continue
		out += _token(s.substr(i + 1, j - i - 1), fem, item_id)
		i = j + 1
	return out


static func _token(tok: String, fem: bool, item_id: int) -> String:
	match tok:
		"o":
			return OBJ[item_id]
		"O":
			var o: String = OBJ[item_id]
			return o.substr(0, 1).to_upper() + o.substr(1)
		"n":
			return OBJ_N[item_id]
	var parts: PackedStringArray = tok.split("|")
	if parts.size() < 2:
		return tok
	return parts[1] if fem else parts[0]
