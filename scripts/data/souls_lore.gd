class_name SoulsLore
extends RefCounted
## Fiches d'âme ordinaires (voir docs/NARRATION.md §7 et docs/CONTRAT.md).
## Le sexe est tiré d'abord, puis tout est accordé via des jetons :
##   {a|b} -> a (masculin) ou b (féminin), ex. Mort{|e}, {il|elle}, {Il|Elle}
##   {o} -> "la montre"   {O} -> "La montre"   {n} -> "montre"
## Préfixes de cause : "o:" réservé aux âges avancés (78+), "y:" aux jeunes (30-), "m:" aux moins de 65 ans, "a:" aux 50+ (valable aussi pour les lignes d'objet).
## Métiers : "masculin|féminin|groupes|classe d'âge" (féminin vide = épicène ; groupes séparés par des virgules).
## Classes d'âge : y = 19-27, o = 66-96, s = 35-66, f = 30-88 (indépendants), vide = 23-66.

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
		"Mort{|e} au milieu du pétrin, la farine et l'honneur saufs.",
		"Mort{|e} en surveillant la première fournée, sans lâcher le minuteur.",
		"Mort{|e} en goûtant la première fournée du matin. Elle était parfaite : ce fut le détail.",
		"Glissé{|e} sur un sac de farine éventré, le visage blanc et l'esprit tranquille.",
	],
	"ice": [
		"Mort{|e} en rendant la monnaie sur un cornet, trois boules, parfum pistache.",
		"Mort{|e} devant son congélateur, en cherchant le bac de vanille, qui n'était pas à sa place.",
		"Mort{|e} sous le parasol de la charrette, un jour de canicule, le client suivant en vue.",
	],
	"cook": [
		"Mort{|e} en goûtant, par devoir, son dernier plat. Il était excellent : ce fut le détail.",
		"Mort{|e} pendant l'inventaire de la chambre froide, avec la satisfaction du travail compté.",
		"Mort{|e} en tournant la marmite, au moment précis de dire « ça a bien pris ».",
		"Mort{|e} en annonçant « à table ! » avec un entrain que personne n'a pu égaler.",
	],
	"crepe": [
		"Mort{|e} en retournant la crêpe d'un geste trop assuré, devant témoins.",
		"Mort{|e} devant la crêpière, la louche à la main, en disant « la dernière ».",
		"Mort{|e} en comptant les crêpes de la pile : quarante-deux, comme la veille.",
	],
	"butch": [
		"Mort{|e} en rangeant l'étal, la balance parfaitement à zéro.",
		"Mort{|e} en pesant la commande d'une cliente, au gramme près, pour l'honneur.",
		"Mort{|e} en nouant la ficelle d'un rôti, d'un nœud de marin.",
	],
	"cheese": [
		"Mort{|e} dans la cave d'affinage, en discutant avec une meule qui sentait fort.",
		"Mort{|e} en goûtant un fromage « à point ». Le point a été jugé exact.",
		"Mort{|e} en servant la dernière tranche d'un comté de trente-six mois.",
	],
	"wine": [
		"Mort{|e} à la cave, en descendant chercher « juste une bouteille ».",
		"Mort{|e} en goûtant, par devoir, un millésime. La bouteille était à la hauteur.",
		"Mort{|e} en annonçant « ce vin a du caractère » à quelqu'un qui n'avait rien demandé.",
	],
	"waiter": [
		"Mort{|e} en portant six assiettes d'un bras, la septième dans l'autre.",
		"Mort{|e} en servant la table douze, qui était la table treize depuis le début.",
		"Mort{|e} en s'excusant auprès d'un client pour une soupe qu'{il|elle} n'avait pas préparée.",
	],
	"desk": [
		"Mort{|e} avant la fin d'un diaporama de quarante-deux diapositives. La quarantième était la meilleure.",
		"Mort{|e} en demandant « une dernière question ». Il y en a eu douze.",
		"Mort{|e} en appuyant sur « Répondre à tous ». Tout le monde a répondu.",
		"Mort{|e} à son bureau, en confirmant un rendez-vous déjà confirmé.",
		"Mort{|e} le dernier jour avant les congés, la valise déjà bouclée sous le bureau.",
		"Mort{|e} pendant l'entretien d'évaluation. Les objectifs ont été jugés atteints.",
		"Mort{|e} en écrivant « Bien cordialement » pour la dixième fois de la journée.",
		"Mort{|e} en travaillant tard, en voulant « juste finir ce tableau ».",
		"Mort{|e} pendant le pot de départ d'un collègue. L'invité d'honneur a trouvé ça classe.",
		"Mort{|e} en cherchant la salle de réunion, étage 3, porte B, qui n'existait pas.",
		"Enseveli{|e} sous une étagère d'archives. Classé{|e} sans suite, au sens propre.",
		"Mort{|e} en relisant le même courriel pour la douzième fois, sans l'envoyer.",
		"Mort{|e} en attendant l'accusé de réception de sa propre démission.",
		"Mort{|e} en cherchant un trombone dans un tiroir de trois cents trombones.",
	],
	"acct": [
		"Mort{|e} pendant la clôture de l'exercice. Le bilan, lui, était équilibré.",
		"Mort{|e} en cherchant un centime d'écart, qui était dans la colonne d'à côté.",
		"Mort{|e} en vérifiant une dernière fois la somme. Elle était juste, ce qui a surpris tout le monde.",
	],
	"stock": [
		"Mort{|e} en comptant le stock, à un carton près, deux fois de suite.",
		"Mort{|e} en plein inventaire, à la référence 4 120, enfin retrouvée.",
		"Mort{|e} en étiquetant un carton « divers », le onzième du jour.",
	],
	"phone": [
		"Mort{|e} en disant « je vous transfère » à un correspondant déjà transféré quatre fois.",
		"Mort{|e} au milieu d'un « ne quittez pas », fidèle à la consigne.",
		"Mort{|e} en prenant le quarante-troisième appel de la matinée, avec la voix du premier.",
	],
	"canvass": [
		"Mort{|e} en disant « je ne vous prendrai qu'une minute », devant une porte restée close.",
		"Mort{|e} en dépliant une brochure à l'envers, avec toute la conviction du monde.",
		"Mort{|e} en tentant de vendre un abonnement à quelqu'un qui en avait déjà deux.",
	],
	"advice": [
		"Mort{|e} en disant « tout est possible » à un jeune qui ne demandait que l'heure.",
		"Mort{|e} en rangeant les brochures par métier, de A à Z, sans avoir trouvé le sien.",
		"Mort{|e} en reformulant la question d'un élève, qui ne l'avait pas posée.",
	],
	"drive": [
		"Mort{|e} à un rond-point, au troisième tour, sûr{|e} d'avoir la priorité.",
		"Mort{|e} en changeant de voie sans clignotant, avec beaucoup de dignité.",
		"Mort{|e} à un feu rouge, en attendant le vert avec une patience d'exemple.",
		"Mort{|e} en disant « je connais un raccourci » devant un panneau « Impasse ».",
	],
	"deliver": [
		"Mort{|e} en cherchant le 12 bis, qui n'existait pas entre le 12 et le 14.",
		"Mort{|e} devant une sonnette qui ne marchait pas, sans avoir osé frapper.",
		"Mort{|e} en livrant le dernier colis de la tournée. Le destinataire était absent, comme prévu.",
	],
	"rail": [
		"Mort{|e} au terminus, billets validés, ponctuel{|le} jusqu'au bout.",
		"Mort{|e} en vérifiant l'horaire sur un quai, à la minute près, la montre en main.",
		"Mort{|e} en disant « le prochain est dans douze minutes » avec l'assurance d'un tableau d'affichage.",
	],
	"air": [
		"Mort{|e} en cochant, pour la troisième fois, tous les points de la liste de contrôle.",
		"Mort{|e} en s'excusant auprès des passagers d'un retard de vingt minutes, qui en faisait quarante.",
		"Mort{|e} en consultant la météo d'une destination où il pleuvait, comme prévu.",
	],
	"ramp": [
		"Mort{|e} en agitant les bras sur le tarmac, devant un avion qui avait compris.",
		"Mort{|e} en rangeant les valises dans la soute, par ordre de couleur.",
		"Mort{|e} en portant un gilet fluo si visible que personne n'a rien remarqué.",
	],
	"boat": [
		"Mort{|e} à l'écluse, en attendant son tour, avec la patience de l'eau.",
		"Mort{|e} en amarrant la péniche, d'un nœud qu'{il|elle} aurait juré inusable.",
		"Mort{|e} en saluant un pêcheur de la berge, qui ne l'avait pas vu.",
	],
	"wood": [
		"Mort{|e} en mesurant deux fois pour couper une fois. La planche a eu raison tout de même.",
		"Glissé{|e} sur sa propre sciure, qu'{il|elle} comptait balayer demain.",
		"Mort{|e} en rabotant une planche de chêne jusqu'à la perfection, puis un peu au-delà.",
	],
	"build": [
		"Tombé{|e} de l'échelle en expliquant, depuis en bas, comment ne pas tomber de l'échelle.",
		"Mort{|e} en vérifiant que le niveau était droit. Le niveau, pour sa part, ne l'était pas.",
		"Mort{|e} sur un chantier, à l'heure de la dernière pause, le café à la main.",
		"Mort{|e} en rédigeant un devis exact. Le client, lui, ne l'était pas.",
	],
	"elec": [
		"Mort{|e} en disant « je connais ce disjoncteur par cœur ». Il le connaissait aussi.",
		"Mort{|e} en annonçant « il n'y a plus de courant » à une pièce déjà dans le noir.",
		"Mort{|e} devant un tableau électrique dont chaque étiquette disait « divers ».",
	],
	"plumb": [
		"Mort{|e} sous un évier, en disant « ça ne coulera plus ». C'était exact.",
		"Mort{|e} devant une chaudière, en la remerciant d'avoir tenu l'hiver.",
		"Mort{|e} en resserrant un raccord de plus : le dernier, selon les premiers calculs.",
	],
	"lock": [
		"Mort{|e} devant une porte qu'{il|elle} venait d'ouvrir. Le client avait la clé dans la poche.",
		"Mort{|e} en changeant un barillet, pour la énième fois, chez la même voisine.",
		"Mort{|e} en s'enfermant dehors, malgré les cent clés du trousseau.",
	],
	"shoe": [
		"Mort{|e} en cherchant la deuxième chaussure d'une paire, que le client jurait avoir apportée.",
		"Mort{|e} en jurant qu'une paire « ne se déformerait pas ». Les chaussures ont gardé le secret.",
		"Mort{|e} en demandant « Vous chaussez du combien ? » pour la dernière fois.",
	],
	"clock": [
		"Mort{|e} en réglant une pendule, à la seconde exacte où elle s'est mise à sonner.",
		"Mort{|e} en démontant un coucou qui, lui, n'a rien dit.",
		"Mort{|e} en remontant une horloge qui retardait. C'est l'horloge qui avait raison.",
	],
	"forge": [
		"Écrasé{|e} par une enclume de décoration. Le comble : elle n'était pas à vendre.",
		"Mort{|e} en forgeant un fer, au quatrième coup, avec la certitude d'avoir fini.",
		"Mort{|e} en trempant une lame, dans un nuage de vapeur et de satisfaction.",
	],
	"teach": [
		"Mort{|e} sous un tableau noir décroché en pleine leçon sur la gravité.",
		"Mort{|e} à la 214e copie, devant une phrase qui commençait par « Selon moi, la mort… ».",
		"Glissé{|e} sur une craie, avec la dignité que l'on doit à l'enseignement.",
		"Mort{|e} en annonçant « la récré est finie » avec quatre minutes d'avance.",
	],
	"proctor": [
		"Mort{|e} en surveillant un examen, sans lever la tête, avec un air d'exigence.",
		"Mort{|e} en comptant les stylos de la salle, un de plus que les élèves.",
		"Mort{|e} en disant « chut » à un couloir entier, avec un succès relatif.",
	],
	"music": [
		"Mort{|e} juste avant la dernière note, qui est restée en suspens.",
		"Mort{|e} en répétant le même passage pour la quarantième fois. La quarantième était la bonne.",
		"Mort{|e} en accordant son instrument, sans jamais trouver le bon « la ».",
	],
	"stage": [
		"Mort{|e} sur scène, sous les applaudissements. Le public a cru au rappel.",
		"A trébuché sur le câble du micro, au moment exact de la phrase « je suis au sommet ».",
		"Mort{|e} en coulisses, juste avant son entrée, avec un trac de première.",
	],
	"paint": [
		"Mort{|e} dans l'atelier, le pinceau à la main et le chat sur la toile.",
		"Mort{|e} en cherchant le bleu exact, dans le tube qu'{il|elle} tenait déjà.",
		"Mort{|e} en s'éloignant de trois pas pour juger l'ensemble, dans l'ordre et la bonne humeur.",
	],
	"photo": [
		"Mort{|e} en cherchant le bon angle, un pas de plus vers le bord.",
		"Mort{|e} en disant « ne bougez plus » à un sujet qui bougeait déjà.",
		"Mort{|e} en changeant d'objectif, au moment exact où la scène se produisait.",
	],
	"write": [
		"Mort{|e} en cherchant une rime à « mort ». Il y en avait trente-six.",
		"Mort{|e} devant une page blanche, qui n'a pas cligné.",
		"Mort{|e} en biffant un adjectif, le troisième de la phrase, le seul qui comptait.",
	],
	"books": [
		"Mort{|e} en rangeant un livre à sa place, enfin, au rayon du haut.",
		"Mort{|e} en cherchant, dans le rayon des policiers, un titre qui n'existait pas.",
		"Enseveli{|e} sous la pile « à ranger », qui attendait depuis le printemps.",
	],
	"student": [
		"Mort{|e} en révisant l'examen de la veille, une nuit de dimanche à lundi.",
		"Mort{|e} en cherchant une place libre à la bibliothèque universitaire, au troisième étage.",
		"Mort{|e} en rendant un devoir à la dernière minute, avec la photocopie du dernier cours.",
	],
	"garden": [
		"Emporté{|e} par une brouette en pente, juste après avoir dit « elle est sous contrôle ».",
		"Mort{|e} en arrosant, par politesse, un jardin déjà sous la pluie.",
		"Mort{|e} en taillant une haie à l'équerre, pour la symétrie, jusqu'au bout.",
	],
	"farm": [
		"Mort{|e} en regardant le ciel, qui lui a répondu au moment exact de sa prédiction.",
		"Mort{|e} au champ, au troisième rang de légumes, sans avoir perdu le fil.",
		"Mort{|e} au marché, en pesant la dernière botte, au gramme près.",
	],
	"animals": [
		"Mort{|e} en discutant avec une bête, qui n'était pas d'accord.",
		"Mort{|e} en comptant ses bêtes au coucher, une de plus qu'au matin.",
		"Mort{|e} en poursuivant une bête échappée à travers le pré, devant témoins.",
	],
	"bee": [
		"Mort{|e} en comptant les ruches, une de plus que la veille.",
		"Mort{|e} en goûtant le miel de l'année, avec le jugement d'un connaisseur.",
		"Mort{|e} en parlant aux abeilles, qui n'ont fait aucun commentaire.",
	],
	"fish": [
		"Mort{|e} en expliquant comment lancer. Le poisson n'a pas confirmé.",
		"Mort{|e} en racontant la prise de l'année, un peu plus grosse à chaque version.",
		"Mort{|e} sur la berge, en vérifiant l'appât, avec la patience d'un bouchon.",
	],
	"forest": [
		"Mort{|e} en vérifiant une branche « solide ». Elle ne l'était pas.",
		"Mort{|e} en lisant le panneau « Ne pas nourrir les animaux », pour la énième fois.",
		"Mort{|e} en balisant un sentier qui menait, comme prévu, au même sentier.",
	],
	"till": [
		"Mort{|e} derrière la caisse, en rendant la monnaie avec une exactitude proche de l'héroïsme.",
		"Mort{|e} en rendant la monnaie sur dix euros, trois fois de suite, sans une erreur.",
		"Mort{|e} en disant « bonne journée » à un client qui répondait « vous aussi ».",
	],
	"sales": [
		"Enseveli{|e} sous les soldes, au deuxième jour, avant même l'ouverture.",
		"Mort{|e} en rangeant la vitrine, pour la quatrième fois, selon un nouvel ordre.",
		"Mort{|e} en disant « je vous laisse regarder », avec une discrétion qui a duré.",
	],
	"shop": [
		"A glissé sur le sol mouillé, à côté du panneau « Sol glissant ». Il était très lisible.",
		"Mort{|e} en retournant le panneau « Ouvert », avec le sourire du matin.",
		"Mort{|e} en rangeant la boutique à la fermeture, pour la première fois à l'heure.",
	],
	"junk": [
		"Mort{|e} en négociant le prix d'un objet qui n'était pas à vendre.",
		"Mort{|e} en datant un fauteuil de 1890 qui sortait d'un catalogue de 1995.",
		"Mort{|e} devant une pendule « d'époque » fabriquée l'année dernière, avec un grand sourire.",
	],
	"hair": [
		"Mort{|e} en demandant « Vous partez en vacances ? » pour la cinquantième fois.",
		"Mort{|e} en disant « juste les pointes », avec une confiance de professionnel.",
		"Mort{|e} en tendant le miroir derrière la tête d'un client : « Comme ça ? ».",
	],
	"flower": [
		"Mort{|e} au milieu des pivoines, en les comptant pour la dixième fois.",
		"Mort{|e} en composant un bouquet « simple », vingt-sept fleurs plus tard.",
		"Mort{|e} en arrosant un seau de tournesols, qui lui tournaient le dos.",
	],
	"pharm": [
		"Mort{|e} en lisant une notice jusqu'au bout. Elle avait vraiment une suite.",
		"Mort{|e} derrière le comptoir, en rangeant les boîtes dans l'ordre alphabétique inverse.",
		"Mort{|e} en demandant « c'est pour qui ? » à un client qui répondait « pour moi ».",
	],
	"care": [
		"Mort{|e} en cherchant le dossier d'un patient qui s'appelait Martin. Il y en avait onze.",
		"Mort{|e} en disant « ça ne fera presque pas mal » avec une conviction rare.",
		"Mort{|e} en nettoyant la salle de soins, qui n'avait jamais été aussi propre.",
	],
	"porter": [
		"Mort{|e} en cherchant la bonne clé dans un trousseau de cent.",
		"Mort{|e} en rappelant l'ordre des poubelles du mardi, à voix un peu haute.",
		"Mort{|e} en distribuant le courrier du mauvais étage, avec un aplomb parfait.",
	],
	"clean": [
		"Mort{|e} en balayant le couloir pour la deuxième fois, la même poussière.",
		"Mort{|e} en rangeant le chariot, chaque flacon à sa place, comme chaque soir.",
		"Mort{|e} en terminant le dernier carré de la tournée, fier{|e} du brillant.",
	],
	"cop": [
		"Mort{|e} en verbalisant une voiture dont le propriétaire arrivait en courant.",
		"Mort{|e} en réglant la circulation d'un carrefour où personne ne regardait.",
		"Mort{|e} en rédigeant un constat, avec la belle écriture réservée aux constats.",
	],
	"guide": [
		"Mort{|e} en disant « et si vous regardez à votre gauche » devant un mur nu.",
		"Mort{|e} en comptant le groupe, un de plus qu'à l'arrivée.",
		"Mort{|e} en demandant le silence dans une salle où personne ne parlait.",
	],
	"camp": [
		"Mort{|e} en chantant le refrain du feu de camp, pour la sixième fois.",
		"Mort{|e} en distribuant les goûters, parfaitement à l'heure.",
		"Mort{|e} en montant la grande tente, qui comptait un piquet de trop.",
	],
	"pedal": [
		"Mort{|e} en annonçant « terre ! » sur un étang de cinquante mètres.",
		"Mort{|e} à la barre d'un pédalo, au milieu du lac, un dimanche d'affluence.",
		"Mort{|e} en rappelant le règlement du lac à un canard, qui n'a pas signé.",
	],
	"ref": [
		"Mort{|e} en sifflant un hors-jeu que personne d'autre n'avait vu.",
		"Mort{|e} en brandissant un carton jaune, bien droit.",
		"Mort{|e} en tenant le chrono, à la seconde exacte du coup de sifflet final.",
	],
	"coach": [
		"Mort{|e} en criant « On se replace ! » à une équipe qui était à la buvette.",
		"Mort{|e} en dessinant un schéma tactique sur un tableau blanc, qui n'a pas survécu.",
		"Mort{|e} en cherchant la composition d'équipe, qu'{il|elle} avait dans la poche.",
	],
	"pool": [
		"Glissé{|e} au bord du bassin, sous le panneau « Interdit de courir ». Il est resté lisible.",
		"Mort{|e} en sifflant un baigneur, qui a répondu « un peu de calme ».",
		"Mort{|e} en surveillant le grand bain, d'un œil neuf et de l'autre aussi.",
	],
	"dschool": [
		"Mort{|e} en démarrant une leçon, à la troisième phrase : « Ne paniquez pas ».",
		"Mort{|e} en annonçant « tournez à droite » à un élève qui avait compris « droit ».",
		"Mort{|e} en répétant « clignotant » pour la millième fois, avec une patience d'exemple.",
	],
	"petanque": [
		"Mort{|e} à la pétanque, à un point de la victoire, la boule parfaitement centrée.",
		"Mort{|e} en mesurant, mètre en main, un point qui se jouait au centimètre.",
		"Mort{|e} en traçant le cercle, à l'ombre d'un platane.",
	],
	"run": [
		"Mort{|e} à un mètre de la ligne d'arrivée, premi{er|ère} d'une course que personne ne comptait.",
		"Mort{|e} au quatrième tour de piste, en jurant que c'était le dernier échauffement.",
		"Mort{|e} en consultant sa montre de sport, à un kilomètre non indiqué.",
	],
	"bridge": [
		"Mort{|e} au club de bridge, au moment d'annoncer : « Sans atout. »",
		"Mort{|e} en servant le thé du club, tasse par tasse, avec le sourire de la fin d'après-midi.",
		"Mort{|e} en comptant les points de la partie, trois fois, avec trois totaux.",
	],
}

const DEATHS := [
	# Alimentaire
	"Mort{|e} d'une olive, en plein discours sur la modération.",
	"S'est étouffé{|e} avec la dernière frite de la barquette, par politesse envers les autres.",
	"A goûté la soupe pour voir si elle était chaude. Elle l'était.",
	"Mort{|e} au dessert, avant le café. Le serveur a demandé si on pouvait débarrasser.",
	"Étouffé{|e} par un sandwich de gare. Le jambon, innocent, a été relaxé.",
	"Mort{|e} en comptant les raisins de la brioche, au deux cent douzième.",
	"A avalé de travers le dernier cornichon du bocal. Le bocal était hors délai.",
	"Mort{|e} d'une noix de cajou, à la seconde où {il|elle} promettait d'arrêter.",
	"S'est étouffé{|e} en riant d'une blague sur les étouffements. Le public a cru à un numéro.",
	"Mort{|e} au buffet, entre deux petits-fours, avec le sourire de l'assiette pleine.",
	# Domestique
	"Glissé{|e} sur une peau de banane, qu'{il|elle} avait laissée là par ironie.",
	"Écrasé{|e} par la pile de journaux « à lire plus tard ». Plus tard est arrivé.",
	"Tombé{|e} de l'escabeau en rangeant la vaisselle du dessus, celle qu'on n'utilise jamais.",
	"S'est cogné{|e} à la même poutre que depuis trente ans. La poutre a gagné aux points.",
	"Mort{|e} en repliant une housse de couette. La housse a eu le dernier mot.",
	"Pris{|e} au piège entre le canapé-lit et le mur. Le canapé-lit, lui, n'a rien dit.",
	"Mort{|e} d'une porte de placard : {il|elle} avait toujours prévenu qu'elle fermait mal.",
	"Glissé{|e} sur le carrelage fraîchement lavé, le panneau « Attention » posé de l'autre côté.",
	"Mort{|e} en cherchant la télécommande, qu'{il|elle} tenait dans l'autre main.",
	"Enseveli{|e} sous la montagne de linge à repasser, qui attendait son heure.",
	"Mort{|e} en rangeant le grenier. Les cartons « à jeter » l'ont emporté au nombre.",
	# Bricolage
	"Mort{|e} en écoutant la notice : « Lisez attentivement. » Page suivante, trop tard.",
	"Mort{|e} d'une étagère montée à l'envers, avec toute la bibliothèque dessus.",
	"Parti{|e} chercher le tournevis, jamais revenu{|e}. Le tournevis était dans la poche.",
	"Mort{|e} en démontant une prise « pour voir ». On a vu.",
	"Écrasé{|e} par un meuble en kit, après avoir juré avoir tous les boulons. Il en restait onze.",
	"Mort{|e} en perçant le mur d'un trou de trop, au mauvais endroit, devant témoins.",
	"Tombé{|e} du toit en vérifiant la gouttière. La gouttière, elle, ne coulait pas.",
	"A glissé sur un tas de sciure qu'{il|elle} comptait balayer demain.",
	"Mort{|e} en bricolant un dimanche, jour où même les marteaux se reposent.",
	# Technologie
	"Mort{|e} en cherchant du réseau, debout sur une chaise, au sommet de la colline.",
	"Tombé{|e} en reculant pour la photo de groupe, à l'instant précis du « Ouistiti ».",
	"A cliqué sur « Accepter tous les cookies ». Le goûter qui a suivi a été fatal.",
	"Mort{|e} devant un écran qui demandait de prouver qu'{il|elle} n'était pas un robot.",
	"Mort{|e} en essayant de redémarrer la box. Elle, elle a redémarré.",
	"Mort{|e} devant un « Mot de passe incorrect ». C'était le bon : il manquait la majuscule.",
	"Mort{|e} en regardant le dernier épisode d'une série, juste avant le générique de fin.",
	"Mort{|e} sous la notification « Vous avez un nouveau message ». C'était une publicité.",
	"Mort{|e} en attendant la fin d'un téléchargement. Il a abouti deux minutes plus tard.",
	"S'est pris{|e} les pieds dans une rallonge en suivant un tutoriel sur le rangement des câbles.",
	# Transports
	"m:Mort{|e} en trottinette, en doublant un piéton à contre-sens, sûr{|e} de son droit.",
	"Percuté{|e} par un caddie fou sur le parking, vers dix-huit heures.",
	"Mort{|e} sur un quai, en lisant un panneau « Prière de ne pas se pencher ».",
	"Mort{|e} en attendant un train annoncé « à l'heure » depuis trois heures.",
	"Mort{|e} dans un ascenseur en panne, entre deux étages, avec un magazine de 2011.",
	"Mort{|e} au portique de sécurité, en vidant ses poches pour la quatrième fois.",
	"Mort{|e} en voiture, au troisième « Recalcul de l'itinéraire ».",
	"Mort{|e} sur la route de la déchetterie, dont les horaires avaient changé la veille.",
	"Mort{|e} au moment de composter son billet, qu'{il|elle} avait pourtant déjà composté.",
	"Mort{|e} à vélo, en saluant une voisine qui n'avait rien demandé.",
	# Travail (général : aucun lieu ni métier supposé)
	"Mort{|e} un lundi, en disant « ce n'est pas urgent » à propos de tout.",
	"m:Mort{|e} en cherchant ses clés pour aller travailler. Elles étaient dans la serrure.",
	"Mort{|e} en rédigeant la liste de ce qu'{il|elle} ferait « après les vacances ».",
	"Mort{|e} en envoyant « bien reçu » à un message qui ne demandait rien.",
	"Mort{|e} en disant « j'ai une minute » à quelqu'un qui en voulait dix.",
	"Mort{|e} en rédigeant un mot d'excuse pour un retard qui n'avait pas eu lieu.",
	# Sport
	"m:Mort{|e} en s'étirant, avec une souplesse très au-dessus de ses moyens.",
	"m:Mort{|e} en soulevant, avec élan, un haltère qui avait un autre avis.",
	"m:Mort{|e} au badminton, volant au poing, en criant « Faute ! » sur un coup valide.",
	"m:Mort{|e} en nageant le crawl dans un couloir de brasse, malgré les panneaux.",
	"Mort{|e} au sommet d'une colline, en voulant « juste voir la vue ».",
	"m:Mort{|e} en voulant gagner le trophée de la meilleure foulée de la rue.",
	"m:Mort{|e} pendant un cours de step, à la sixième répétition, sous les encouragements.",
	# Météo
	"Emporté{|e} par un parasol de terrasse, un jour où le vent n'avait rien annoncé.",
	"Mort{|e} sous un orage, en jurant que le ciel bluffait.",
	"Glissé{|e} sur une plaque de verglas, quinze secondes après avoir dit « ça se voit bien, ça ».",
	"Mort{|e} d'un coup de chaud, en plein midi, un jour où {il|elle} avait dit « il fait frais ».",
	"Tombé{|e} d'une branche en consultant la météo sur son téléphone. Elle annonçait du soleil.",
	"Mort{|e} dans une giboulée de mars, ayant lu « pluie faible » sur le bulletin.",
	"Mort{|e} en fermant les volets pendant une tempête, avec le courage de ses principes.",
	"Mort{|e} en sortant sans veste le jour de l'annonce « gel tardif ».",
	"Foudroyé{|e} en rentrant le linge, au moment où {il|elle} remerciait enfin le ciel.",
	# Animaux
	"Mort{|e} après avoir marché sur la queue du chat. Le chat est resté très calme. Pas le reste.",
	"Poursuivi{|e} par une oie sur trois cents mètres. L'oie a gagné au sprint.",
	"Mort{|e} en promenant le chien, qui avait pris la direction des opérations.",
	"Mort{|e} en croyant qu'un chien aboyait pour dire bonjour.",
	"Mort{|e} en reculant devant une araignée, juste devant l'escalier.",
	"Mort{|e} en cherchant le chat sur le toit. Le chat dormait dans la voiture, en bas.",
	"Mort{|e} en séparant deux pigeons qui s'expliquaient sur un balcon.",
	"Mort{|e} en nourrissant les canards, jusqu'à la dernière miette.",
	"Terrassé{|e} par un paon, qui défendait sa dignité et son territoire.",
	# Loisirs
	"Mort{|e} en cueillant des champignons qu'{il|elle} croyait connaître.",
	"m:Mort{|e} dans un escape game, sans avoir trouvé le cadenas. Il était sur la porte.",
	"Mort{|e} au cinéma, juste avant le générique. Quelqu'un a dit « chut ».",
	"Mort{|e} au karaoké, sur le dernier mot de la chanson. Le public a applaudi.",
	"Mort{|e} en tricotant l'écharpe la plus longue du canton. Elle faisait deux mètres de trop.",
	"Mort{|e} en jouant aux cartes, avec une main parfaitement banale.",
	"Tombé{|e} de la chaise de jardin en voulant dire « on est très bien, ici ».",
	# Administration
	"Mort{|e} dans la file de la préfecture, ticket 412, le 411 en cours depuis neuf ans.",
	"Mort{|e} en attendant le tampon qui manquait. Le tampon est arrivé à 17 h 03.",
	"Mort{|e} devant la case « Pièces justificatives ». Il en manquait une : la preuve de vie.",
	"Foudroyé{|e} par « Votre appel est important pour nous », au quarante-deuxième tour d'attente.",
	"Mort{|e} en remplissant le champ « Ancienne adresse » d'un changement d'adresse.",
	"Mort{|e} le dernier jour du délai, un quart d'heure avant l'échéance. Le délai a été prolongé.",
	"Mort{|e} avec toutes les pièces, mais en double exemplaire. On en demandait un.",
	"Déclaré{|e} absent{|e} à son propre décès : la convocation est arrivée trop tard.",
	"Mort{|e} en cochant « Autre » sur un formulaire qui n'avait pas prévu d'autres.",
	"Mort{|e} en signant une pétition pour la création d'un guichet supplémentaire.",
	"Mort{|e} en recopiant son numéro de dossier. Le formulaire a refusé le dernier chiffre.",
	"Mort{|e} pendant que le service compétent, parti déjeuner, déjeunait.",
	# Voyage
	"Mort{|e} à la salle 14 d'un musée, sur le chemin de la sortie.",
	"Mort{|e} en voyage organisé, entre deux monuments, à l'heure précise du « temps libre ».",
	"Mort{|e} en croisière, dans la file du buffet, au troisième rang.",
	"Mort{|e} dans un hôtel dont la chambre ressemblait à la photo. Sa seule surprise de la semaine.",
	"Mort{|e} en cherchant ses lunettes de soleil, qu'{il|elle} portait.",
	"Mort{|e} sur une plage, en préparant sa serviette pour le lendemain.",
	"Mort{|e} en pleine visite guidée, entre le deuxième et le troisième siècle.",
	"Mort{|e} sur le ferry, en commandant un dernier café. Le café a été remboursé.",
	"Mort{|e} dans un camping, en repliant une tente qui ne voulait rien savoir.",
	"Mort{|e} en répétant « on est presque arrivés » depuis trois heures.",
	# Médical banal
	"Mort{|e} en salle d'attente, juste avant son tour. Le cabinet a quand même appelé son nom.",
	"Mort{|e} dans la file de la prise de sang. Il restait quatre personnes.",
	"Mort{|e} en attendant le rappel du cabinet, qui avait promis « sous 48 heures ».",
	"Mort{|e} dans l'ascenseur de la clinique, au moment d'appuyer sur « Étage 3 ».",
	"Mort{|e} après un contrôle où tout allait bien. Personne n'en est revenu.",
	# Vieillesse
	"o:Mort{|e} dans son fauteuil, un mardi, entre deux mots croisés. Le dernier était « terminus ».",
	"o:Parti{|e} dans son sommeil, en plein rêve de vacances. Sans impatience.",
	"o:Mort{|e} très âgé{|e}, à peine fatigué{|e} et un peu surpris{|e} par l'heure.",
	"o:Décédé{|e} paisiblement entre la poire et le fromage, dans l'ordre exact.",
	"o:Mort{|e} en s'endormant devant le même film que d'habitude. Le film s'est terminé tout seul.",
	"o:S'est éteint{|e} en douceur, un dimanche, après avoir demandé qui avait gagné aux cartes.",
	"o:Parti{|e} en paix à l'heure de la sieste, le journal ouvert à la page des mots fléchés.",
	"o:Mort{|e} à l'âge où l'on a le droit de tout dire, et de tout oublier.",
	"o:Décédé{|e} de vieillesse, avec quelques années de retard sur son calendrier.",
	"o:Mort{|e} après un testament de huit pages, dont la dernière n'a pas été lue.",
	# Jeunesse
	"y:Mort{|e} en cherchant le selfie « tout à fait naturel » au bord d'un escalier.",
	"y:Mort{|e} en skatant sur la rampe de la mairie, devant la mairie.",
	"y:Mort{|e} en faisant le mur pour rentrer plus tôt.",
	"y:Mort{|e} en voulant faire un double salto sur le trampoline du voisin.",
	"y:Mort{|e} en cherchant son chargeur à un pour cent de batterie, avec dignité.",
	"y:Mort{|e} en essayant un défi de réseau social, dont {il|elle} avait lu le règlement.",
	# Absurde divers
	"Mort{|e} en comptant ses pas, au neuf mille neuf cent quatre-vingt-dix-neuvième.",
	"Mort{|e} d'un décès non conforme au gabarit. Le formulaire a été renvoyé.",
	"Mort{|e} en s'excusant auprès d'un fauteuil qu'{il|elle} venait de bousculer.",
	"Mort{|e} en demandant l'heure à une horloge arrêtée, qui a répondu avec aplomb.",
	"Mort{|e} en se retournant pour voir qui avait dit « attention ».",
	"Mort{|e} en regardant le plafond, pour y compter les fissures. Il y en avait trente-huit.",
	"Mort{|e} en voulant corriger l'enseigne « Boulangerie » dont le deuxième « a » manquait.",
	"Mort{|e} d'avoir toujours raison, à midi pile, devant une assemblée de copropriétaires.",
	"Mort{|e} en promettant de ne pas mourir avant les vacances. Les vacances ont été annulées.",
	"Mort{|e} avec la ferme intention de s'en occuper demain.",
]

## 10 familles : domestique, reproche tendre, ordre pratique, dernière blague, déni, promesse, pardon, nom, question, gratitude.
const LAST_WORDS := [
	[
		"N'oubliez pas de sortir les poubelles.",
		"Le gaz, c'est bien fermé ?",
		"Il reste de la soupe dans le frigo, pour demain.",
		"Qui a touché au thermostat ?",
		"Pensez à arroser le ficus. Il fait semblant de ne pas avoir soif.",
		"J'ai laissé tourner la machine, c'est du blanc.",
		"Les clés sont dans le manteau. L'autre manteau.",
		"Quelqu'un a pris le courrier ?",
	],
	[
		"Je t'avais dit que ça ne tiendrait pas.",
		"Tu vois, je te l'avais bien dit. Pour la dernière fois.",
		"Tu as encore mis la tasse à l'envers.",
		"Tu n'écoutes jamais. Moi non plus, d'ailleurs.",
		"Je me doutais que ça finirait comme ça. Pas aujourd'hui, quand même.",
		"On n'a jamais su plier une housse de couette.",
		"C'est exactement ce que je disais en mars.",
	],
	[
		"Le code du cadenas, c'est ton anniversaire.",
		"Le testament est sous le chat en porcelaine.",
		"Changez le filtre de la hotte, il en a besoin.",
		"Les papiers sont dans la boîte à biscuits. Pas celle-là. L'autre.",
		"Partagez le gâteau. Sans compter.",
		"Mon mot de passe, c'est le nom du chien. Le premier.",
		"Remettez les clés dans le tiroir, pas dans le pot.",
	],
	[
		"Pour une fois, je ne me ferai pas attendre.",
		"Je ne dis pas que c'est l'heure. Je dis que l'horloge est d'accord.",
		"Notez que j'ai tenu plus longtemps que la garantie.",
		"Je pars en avance. Qu'on me le note.",
		"Dites au médecin que j'ai tenu jusqu'au dessert.",
		"Un dernier mot, et je pars. Promis. Un mot encore.",
		"Je vous laisse le mot de la fin. Ça vous fera un début.",
		"Première fois que je suis à l'heure. Je m'en voudrais de rater ça.",
	],
	[
		"Ce n'est rien. Je me repose cinq minutes.",
		"Ça va passer. Ça passe toujours.",
		"Je n'ai pas mal. J'attends juste dans le noir.",
		"Ne vous inquiétez pas, j'ai déjà eu pire. En 1987.",
		"Ce n'est qu'un coup de fatigue. Passez-moi le journal.",
		"Je me relève dans une minute. Deux, au plus tard.",
		"Ne faites pas cette tête. J'ai connu des lundis pires.",
	],
	[
		"Je rentre avant le dîner.",
		"Je reviens tout de suite.",
		"Je vous appelle en arrivant.",
		"Promis, demain je range tout.",
		"J'y pense dès que j'ai fini ça.",
		"Je finis juste le chapitre. Puis j'arrive.",
		"Gardez-moi une place, j'arrive dans dix minutes.",
	],
	[
		"J'aurais dû appeler.",
		"Pardon pour le dimanche de la pluie. Vous saurez lequel.",
		"Je n'aurais pas dû dire ça. Je ne le pensais pas.",
		"Pardonnez-moi d'avoir toujours raison. Ce n'était pas voulu.",
		"Excusez le désordre. Dans la maison, comme ailleurs.",
		"Désolé{|e} pour la table. Et pour le reste.",
		"J'aurais dû venir plus tôt. Je venais.",
	],
	[
		"Camille…",
		"Dis, Paul… tu sais bien.",
		"Marguerite ? C'est toi ?",
		"Où est Jeanne ? Elle était là tout à l'heure.",
		"Louise… j'ai gardé ta place.",
		"Antoine. Appelez Antoine.",
		"Maman ?",
	],
	[
		"Quelqu'un a vu mes lunettes ?",
		"On est quel jour ?",
		"C'est bien le bon train ?",
		"Il est déjà si tard ?",
		"Vous avez de la monnaie pour le café ?",
		"Qui a gagné, finalement ?",
		"Vous croyez qu'il pleuvra demain ?",
		"Vous n'avez pas entendu un bruit ?",
	],
	[
		"Merci pour ce matin.",
		"C'était un bon repas. Remerciez le cuisinier.",
		"C'était bien, tout ça. Merci d'être passé.",
		"Merci d'être venu. Les gens ne viennent plus.",
		"Merci pour la soupe. Vraiment.",
		"C'était une belle journée. Je n'ai rien à ajouter.",
		"Merci de m'avoir écouté, même quand je répétais.",
	],
]
## Familles de dernières paroles favorites par émotion (Joie, Regret, Fierté, Espoir).
const LAST_PREF := [[3, 0, 8, 9], [6, 7, 1, 5], [2, 9, 3, 0], [5, 4, 8, 3]]

## Une liste par objet (index = item_id), ton de l'émotion native de l'objet.
const ITEM_LINES := [
	[ # 0 Balle de tennis (Joie)
		"{Il|Elle} la lançait chaque soir dans la cour. Le chien la rapportait toujours un peu plus loin que le lanceur.",
		"Elle a gagné un set, perdu une vitre et ouvert trois conversations avec le voisin.",
		"La dernière balle d'un match où personne ne comptait les points. Tout le monde riait trop.",
		"Elle rebondissait toujours plus haut que prévu. {Il|Elle} appelait ça l'optimisme du caoutchouc.",
		"Trouvée sous une haie un dimanche d'été. {Il|Elle} l'a gardée « pour le chien ».",
		"Elle servait à tout : jeu, cale de porte, projectile de dernier recours contre le réveil.",
		"{Il|Elle} jouait contre le mur du garage. Le mur gagnait, mais avec élégance.",
		"Elle sentait encore le gazon coupé. {Il|Elle} la sortait du tiroir pour la respirer, en riant.",
		"Une balle, un parc, des cousins : aucun de ces jours n'avait de but, tous avaient de l'élan.",
		"Elle a fini dans les roses de la voisine. {Il|Elle} a plaidé la bonne foi et l'a récupérée à minuit.",
		"On se la passait même au dîner, au grand dam de la soupe.",
	],
	[ # 1 Boîte à musique (Joie)
		"Elle joue un air que {il|elle} ne retrouvait nulle part ailleurs, sauf en tournant la manivelle.",
		"{Il|Elle} la remontait en cuisinant. La soupe a toujours eu un léger air de valse.",
		"Cadeau d'un mariage où tout le monde avait dansé, même les cousins fâchés.",
		"La ballerine tourne un peu de travers. {Il|Elle} trouvait que ça lui donnait du caractère.",
		"{Il|Elle} chantait par-dessus, faux, avec une conviction que la boîte jugeait excessive.",
		"On l'ouvrait à chaque anniversaire. La mélodie s'essoufflait avant les bougies.",
		"Trois notes manquent. {Il|Elle} les chantonnait à la place, avec beaucoup d'assurance.",
		"Posée sur la table de nuit, elle finissait chaque soirée en chanson, bon gré mal gré.",
		"Le couvercle grince en rythme. Un petit orchestre, disait-{il|elle}, qui coûte moins cher.",
		"Elle a survécu à trois déménagements et à un chat curieux. La mélodie, un peu moins bien.",
	],
	[ # 2 Montre à gousset (Regret)
		"{Il|Elle} la remontait chaque matin, avant le café. Dans cet ordre, toujours.",
		"Elle retardait de sept minutes. {Il|Elle} en a perdu davantage à tout vouloir rattraper.",
		"Sur le boîtier, une dédicace à demi effacée. {Il|Elle} ne la lisait plus. {Il|Elle} la savait.",
		"Elle s'est arrêtée un mardi. {Il|Elle} n'a osé ni la faire réparer, ni la jeter.",
		"Héritée, jamais portée à l'heure. {Il|Elle} se promettait de faire mieux que le précédent.",
		"Il lui manquait toujours un quart d'heure : celui de dire les choses à temps.",
		"{Il|Elle} la consultait avant chaque rendez-vous, puis y arrivait quand même en retard.",
		"Le verre est fêlé depuis un jour où {il|elle} a tardé à répondre. Personne n'a revu la suite.",
		"Elle indique l'heure d'un dîner qui devait avoir lieu. {Il|Elle} y pensait en la remontant.",
		"Son tic-tac suivait {lui|elle} aux repas de famille. Depuis, les repas se passent d'horloge.",
	],
	[ # 3 Lettre (Regret)
		"La lettre disait : « Je passe dimanche. » Elle n'a jamais été postée.",
		"Trois brouillons, une enveloppe, un timbre collé. Il manquait seulement l'envoi.",
		"{Il|Elle} l'a écrite un soir de colère, relue le lendemain, puis rangée « pour plus tard ».",
		"Adresse exacte, politesse irréprochable, aveu en post-scriptum. Elle n'a pas bougé.",
		"a:« Pardon de ne pas avoir écrit plus tôt. » Elle était pourtant écrite depuis des années.",
		"La première ligne : « Je ne sais pas comment commencer. » La seconde : « Voilà. »",
		"{Il|Elle} la portait dans la poche du manteau, d'un hiver à l'autre. Le manteau est mieux rangé.",
		"Elle commence par « Cher » et s'arrête là. Le reste est resté dans le stylo.",
		"Une lettre de rupture écrite à l'envers : tout y est tendre. {Il|Elle} n'a pas osé l'envoyer.",
		"Elle demandait des nouvelles. La réponse est arrivée à la maison, un jour trop tard.",
	],
	[ # 4 Médaille (Fierté)
		"a:{Il|Elle} l'a reçue pour trente ans de service. {Il|Elle} l'a laissée dans un tiroir, par modestie.",
		"Médaille du mérite régional, remise un jeudi. {Il|Elle} a dit « ce n'est rien » pendant une heure.",
		"{Il|Elle} la sortait pour la montrer aux visiteurs, en disant qu'elle ne valait pas la peine.",
		"Gagnée à la pétanque du village, après une finale que le village raconte encore.",
		"Remise en public, sous les applaudissements. {Il|Elle} a remercié le micro, puis tout le monde.",
		"{Il|Elle} l'astiquait le dimanche. Le cuivre luisait comme les yeux d'un jury.",
		"Meilleure tarte du canton. {Il|Elle} n'a jamais donné la recette. Jamais.",
		"Elle ne vaut presque rien. {Il|Elle} y tenait plus qu'à son avis sur tout.",
		"Premier prix d'un concours de dessin, à douze ans. Encadrée à côté de la photo de famille.",
		"Obtenue à force de patience. {Il|Elle} la montrait peu, mais regardait toujours qui la regardait.",
	],
	[ # 5 Plume (Fierté)
		"{Il|Elle} signait tout avec, même la liste de courses. Surtout la liste de courses.",
		"Plume d'oie offerte par un maître d'école. {Il|Elle} l'a taillée avec un soin de chirurgien.",
		"a:Pour les lettres importantes seulement. En quarante ans, {il|elle} en a écrit quatre.",
		"Elle a signé un contrat, une carte postale et un mot d'excuse. Le contrat a eu le moins de succès.",
		"Calligraphie irréprochable, ratures nulles. {Il|Elle} refaisait la page plutôt que de barrer.",
		"{Il|Elle} disait que l'encre se méritait. Les doigts bleus étaient son diplôme.",
		"La plume de la première dictée sans faute. {Il|Elle} l'a gardée toute sa vie, avec le zéro suivant.",
		"Trois romans refusés, trois fois recopiés à la main. {Il|Elle} y croyait pour les éditeurs.",
		"{Il|Elle} la tenait comme on tient un sceptre : avec grâce et un peu trop de doigts.",
		"Rangée dans l'écritoire, jamais prêtée. Un jour, {il|elle} a failli. Elle n'a pas bougé.",
	],
	[ # 6 Clé (Espoir)
		"La clé de son premier appartement. {Il|Elle} comptait changer la serrure après la visite.",
		"Aucune porte connue. {Il|Elle} l'a gardée au cas où, comme on garde un plan de secours.",
		"{Il|Elle} en avait fait un double, pour le donner à quelqu'un qui n'est pas encore venu.",
		"Elle ouvre une maison à retaper. {Il|Elle} en parlait comme d'un palais, lézardes comprises.",
		"Clé d'un local qu'{il|elle} comptait transformer en librairie. Les étagères attendaient sagement.",
		"Elle ouvre un garage où dort une moto à remettre en route. « Au printemps », disait-{il|elle}.",
		"{Il|Elle} l'avait laissée sous le pot de fleurs, pour que quelqu'un puisse entrer le jour venu.",
		"Une clé neuve, encore brillante. Aucune serrure n'est encore au courant.",
		"Clé d'une cabane de jardin où {il|elle} préparait un grand projet. Le projet avait des plans.",
		"Elle suivait {lui|elle} de trousseau en trousseau, en attendant la bonne porte.",
	],
	[ # 7 Pousse (Espoir)
		"Une pousse dans un pot de yaourt. {Il|Elle} lui parlait chaque matin. Elle a levé la tête.",
		"{Il|Elle} l'a plantée en mars sous un bocal, en promettant des tomates pour l'été.",
		"{Il|Elle} l'arrosait avec une patience qu'{il|elle} n'avait pour rien d'autre.",
		"Un gland dans un verre d'eau. {Il|Elle} pensait déjà à l'ombre du chêne.",
		"{Il|Elle} plantait pour l'ombre des autres, avec la modestie des jardiniers.",
		"Elle penchait vers la fenêtre. {Il|Elle} tournait le pot, chaque jour, d'un quart de tour.",
		"Un noyau d'avocat, six semaines de patience. Une pousse, enfin, aussi timide que {lui|elle}.",
		"{Il|Elle} a noté sa taille au crayon sur le mur. Un centimètre, un demi-sourire.",
		"Un semis d'une variété introuvable. {Il|Elle} l'avait eu d'un voisin, contre un secret.",
		"Elle sortait d'une fissure du balcon. {Il|Elle} a refusé qu'on l'arrache. « Elle a l'air décidée. »",
	],
]
## Lignes génériques (avec {o}) par émotion : Joie, Regret, Fierté, Espoir.
const ITEM_GENERIC := [
	[
		"{O} sentait le bon temps. {Il|Elle} ne rangeait jamais le bon temps très loin.",
		"{Il|Elle} riait en regardant {o}. Personne n'a su de quoi.",
		"Autour de {o}, trois fous rires, deux disputes oubliées et un dessert.",
		"{Il|Elle} racontait l'histoire de {o} avec la fin changée. Le public réclamait la nouvelle.",
		"{O} ne servait à rien. C'était exactement ce qui lui plaisait.",
		"Chaque fois qu'{il|elle} l'avait en main, quelqu'un se mettait à sourire sans raison.",
		"{O} a fait le tour de la famille. Chacun jure l'avoir gardée plus longtemps.",
		"Avec {o}, un été entier tenait dans une poche, et personne ne le vérifiait.",
	],
	[
		"{Il|Elle} y pensait en secret : {o}, et ce qu'{il|elle} n'avait pas dit avec.",
		"{O} était dans le tiroir de la chambre. Le courage, dans celui d'en dessous.",
		"{Il|Elle} voulait la rendre. Chaque année, c'était pour l'année d'après.",
		"{O} attendait une occasion. L'occasion est passée, discrète, sans carton d'invitation.",
		"{Il|Elle} passait devant {o} sans la regarder. Longtemps. Très attentivement.",
		"{O} est restée là où {il|elle} l'avait posée, par peur de l'avoir mal posée.",
		"On ne la lui a jamais réclamée. {Il|Elle} y a pensé tous les jours, justement.",
		"{O} n'a jamais changé de place. {Il|Elle} a seulement changé d'avis, plusieurs fois.",
	],
	[
		"a:{O}, preuve d'un travail dont {il|elle} ne parlait pas, sauf à ceux qui ne demandaient rien.",
		"{Il|Elle} la montrait en disant « une broutille ». La broutille avait sa vitrine.",
		"{O} prenait la poussière. {Il|Elle} la dépoussiérait chaque dimanche avec une discipline militaire.",
		"a:{O} : trente ans d'efforts résumés en un objet que personne n'avait demandé à voir.",
		"{Il|Elle} y tenait. Pas pour la valeur : pour l'avis de ceux qui l'avaient vue.",
		"{O} trônait sur la cheminée, légèrement trop près du centre.",
		"{Il|Elle} refusait de la vendre, de la prêter, et de la laisser au rang de souvenir.",
		"{O} : on ne la lui avait pas offerte. {Il|Elle} l'avait gagnée, et tenait à ce que ça se sache.",
	],
	[
		"{O} était prête pour demain. {Il|Elle} y croyait fermement, demain aussi.",
		"{Il|Elle} gardait {o} pour plus tard. Plus tard avait des projets.",
		"{O} attendait son heure, sagement, comme sait faire un objet qui n'a rien à perdre.",
		"{Il|Elle} disait toujours « bientôt » en regardant {o}. Bientôt a bon dos.",
		"{O} faisait partie d'un plan en trois étapes. {Il|Elle} en était à la deuxième.",
		"{Il|Elle} avait posé {o} bien en vue, pour ne pas oublier ce qu'{il|elle} comptait faire.",
		"Avec {o}, tout restait possible. {Il|Elle} le notait sur un papier, au cas où.",
		"Un jour, {il|elle} ferait quelque chose de {o}. Ce jour avait déjà une date approximative.",
	],
]

## Pour les objets 8 à 59 (genre et nombre variables) : l'objet n'est jamais sujet ni repris par un pronom ou un adjectif.
const ITEM_GENERIC_X := [
	[
		"{Il|Elle} riait en regardant {o}. Personne n'a su de quoi.",
		"Autour de {o}, trois fous rires, deux disputes oubliées et un dessert.",
		"Avec {o}, un été entier tenait dans une poche, et personne ne le vérifiait.",
		"{Il|Elle} racontait l'histoire de {o} avec la fin changée. Le public réclamait la nouvelle.",
		"Quand {il|elle} sortait {o}, quelqu'un se mettait à sourire sans raison.",
		"Il y avait toujours un rire quelque part près de {o}. {Il|Elle} n'a jamais cherché d'où.",
	],
	[
		"{Il|Elle} y pensait en secret : {o}, et ce qu'{il|elle} n'avait pas dit avec.",
		"Dans le tiroir de la chambre, {o}. Dans celui d'en dessous, le courage.",
		"{Il|Elle} passait devant {o} sans s'arrêter. Longtemps. Très attentivement.",
		"Chaque année, {il|elle} se promettait de rendre {o}. Chaque année, c'était pour l'année d'après.",
		"{Il|Elle} n'a jamais changé {o} de place. {Il|Elle} a seulement changé d'avis, plusieurs fois.",
		"Personne n'a réclamé {o}. {Il|Elle} y a pensé tous les jours, justement.",
	],
	[
		"a:{Il|Elle} avait {o}, preuve d'un travail dont {il|elle} ne parlait pas, sauf à ceux qui ne demandaient rien.",
		"{Il|Elle} montrait {o} en disant « une broutille ». La broutille avait sa vitrine.",
		"{Il|Elle} époussetait {o} chaque dimanche, avec une discipline militaire.",
		"Sur la cheminée, {o}, légèrement trop près du centre.",
		"{Il|Elle} refusait de vendre {o}, d'en rire, et d'en faire un simple souvenir.",
		"Personne ne lui avait offert {o}. {Il|Elle} y tenait, et veillait à ce que ça se sache.",
	],
	[
		"{Il|Elle} gardait {o} pour plus tard. Plus tard avait des projets.",
		"{Il|Elle} disait toujours « bientôt » en regardant {o}. Bientôt a bon dos.",
		"Avec {o}, tout restait possible. {Il|Elle} le notait sur un papier, au cas où.",
		"{Il|Elle} avait posé {o} bien en vue, pour ne pas oublier ce qu'{il|elle} comptait faire.",
		"Un jour, {il|elle} ferait quelque chose de {o}. Ce jour avait déjà une date approximative.",
		"{Il|Elle} avait un plan en trois étapes, et {o} figurait à la deuxième.",
	],
]

const BROKEN_X := [
	"Les morceaux sont là. Le plus dur sera de les convaincre.",
	"Ça s'est brisé sans bruit. Le plus gênant, c'est le silence qui suit.",
	"Un objet brisé reste un objet. Un objet raté, c'est autre chose.",
	"On a vu pire. On l'a même réparé, parfois.",
	"Fêlure déclarée, fierté intacte. L'Atelier prend le relais.",
	"Ce n'est pas cassé, c'est une proposition de deux moitiés.",
	"Rien de grave. Tout est grave, mais rien n'est urgent.",
	"État de l'objet : fatigué. État civil : inchangé.",
	"Dommage, dit le règlement. Merci, répond l'Atelier.",
	"Les morceaux sont rangés par ordre de tristesse. C'est un début.",
	"Il manque un bout. Il manquait peut-être déjà avant.",
	"À recoller avec soin. Un peu de colle, beaucoup de patience.",
	"Cassé en deux. Bonne nouvelle : cela fait deux souvenirs.",
	"Cassé en route, comme la plupart des promesses. Réparable, comme certaines.",
	"On ne jette pas {o}. On l'envoie à l'Atelier, dans une boîte à chaussures.",
	"Je note : cassé. Je n'écris pas par qui. Vous n'avez pas demandé.",
]

const BROKEN := [
	"{O} est cassée. Pas la fin du monde, seulement celle de {o}.",
	"Cassée, mais pas vexée. L'Atelier a l'habitude.",
	"Les morceaux sont là. Le plus dur sera de les convaincre.",
	"Ça s'est brisé sans bruit. Le plus gênant, c'est le silence qui suit.",
	"Un objet brisé reste un objet. Un objet raté, c'est autre chose.",
	"Brisée : cela s'arrange. La colle astrale existe pour ça.",
	"On a vu pire. On l'a même réparé, parfois.",
	"{O} est en morceaux, mais ils y sont tous. C'est déjà une victoire.",
	"Fêlure déclarée, fierté intacte. L'Atelier prend le relais.",
	"Elle a tenu longtemps. Disons qu'elle a tenu, et que ça se voit.",
	"{O}, version deux pièces. Le formulaire en demandait une.",
	"Ce n'est pas cassé, c'est une proposition de deux moitiés.",
	"Je note : brisée. Je n'écris pas par qui. Vous n'avez pas demandé.",
	"Rien de grave. Tout est grave, mais rien n'est urgent.",
	"{O} ne tient plus que par habitude. C'est déjà beaucoup.",
	"État de l'objet : fatigué. État civil : inchangé.",
	"Cassée en route, comme la plupart des promesses. Réparable, comme certaines.",
	"On ne jette pas {o}. On l'envoie à l'Atelier, dans une boîte à chaussures.",
	"Brisée en deux. Bonne nouvelle : cela fait deux souvenirs.",
	"Cassée, certes. Mais c'est à {o} que l'âme tenait, pas à sa forme.",
	"Les morceaux sont rangés par ordre de tristesse. C'est un début.",
	"Dommage, dit le règlement. Merci, répond l'Atelier.",
	"Il manque un bout. Il manquait peut-être déjà avant.",
	"{O} a l'air d'avoir passé une vie. Elle en a passé une.",
	"À recoller avec soin. Un peu de colle, beaucoup de patience.",
	"Elle s'est brisée un jour où personne ne regardait. Comme souvent.",
	"Rien n'est perdu, puisqu'on la tient en morceaux.",
	"Fendue, mais encore là. On ne peut pas en dire autant de tout.",
]

const SERVE := [
	"Dossier classé. Aucune réclamation, ce qui est suspect.",
	"Tampon apposé. L'encre, elle, a un peu hésité.",
	"Objet rendu, formulaire visé, café refroidi. Tout est en ordre.",
	"Servi. Le suivant est déjà en retard sur nous.",
	"Voilà. Rien à signaler, sauf tout.",
	"Circulez. Ou ne circulez pas : nous n'avons pas de consigne.",
	"Reçu. Compris. Archivé dans la mémoire, pas dans les classeurs.",
	"Traitement terminé. Les pourboires ne sont ni acceptés, ni compris.",
	"Pas de merci, pas de problème. On a l'habitude.",
	"Dossier clos. Une ligne a été écrite, ratée, puis relue.",
	"Passez au guichet suivant. Il n'y en a pas. Passez quand même.",
	"Un de moins dans la file. Les files, elles, ne font jamais le deuil.",
	"Objet restitué à l'âme. L'âme reste à la disposition de l'au-delà.",
	"C'est fait. Vous pouvez disposer, au sens large.",
	"Formulaire 38-B validé. Personne ne sait ce qu'est le 38-B.",
	"Bien reçu. L'attente fut longue, mais la vôtre aussi.",
	"Affaire close. Les affaires closes sont les plus bruyantes.",
	"Je tamponne, vous partez. C'est le contrat moral.",
	"Rendu. Le vide laissé sur l'étagère est offert gracieusement.",
	"Une signature, un tampon, un soupir. Dans cet ordre.",
	"Suivant. Ce n'est pas un jugement, c'est une procédure.",
	"Objet rendu dans l'état. L'état précis n'est pas garanti.",
	"Dossier traité en moins de temps qu'il n'en faut pour s'en souvenir.",
	"Tout est en règle. Une règle, quelque part, s'en félicite.",
	"On s'est compris sans un mot. Le règlement s'en réjouit.",
	"Et voilà. Prenez votre temps. Il n'est plus facturé.",
	"Pas d'applaudissements, merci. Les mains, ici, sont occupées.",
	"Rendu avec les compliments de la maison, qui n'en fait jamais.",
	"Le guichet vous remercie. Le guichet ment à peine.",
	"Service terminé. L'au-delà se poursuit normalement.",
	"Classé sous « divers ». Divers, c'est là qu'on met le meilleur.",
	"Un peu de papier, un peu de patience. Le reste n'est pas de mon ressort.",
	"Archivé. Quelqu'un, au sous-sol, sait où. Il ne le dira pas.",
	"Prière de ne pas insister. Le tampon a fait ce qu'il pouvait.",
	"Voilà. Vous pouvez vous reposer. C'est même recommandé.",
	"Les formalités sont accomplies. Les émotions, à votre rythme.",
	"L'âme suivante vous remercie de libérer le siège.",
	"Mission accomplie. On ne dit pas « mission », on dit « petit service ».",
	"Objet rendu. Reçu rendu. Rendu reçu. Voir règlement.",
	"Tout est en ordre. Même le désordre l'est, sur une autre fiche.",
	"Pas de commentaire. Le formulaire n'a pas de case pour.",
	"Dossier terminé. C'est rare qu'ici quelque chose se termine bien.",
	"Un tampon, et la vie reprend. Ou ce qui en tient lieu.",
	"Satisfaction de l'usager : non évaluée. Satisfaction du guichet : modérée.",
	"C'est réglé. Reste le plus difficile : la file derrière.",
	"Pièce jointe : un souvenir. Frais de dossier : zéro.",
	"Vous pouvez partir. Le guichet ne dira pas qu'il regrette.",
	"Délivré. Les délais sont restés dans la fourchette basse : l'éternité.",
	"Ce n'est pas un adieu. C'est un « dossier suivant ».",
	"Prochain. Il y a du monde, et le monde ne fait pas la queue poliment.",
	"Rendu, relu, rassuré. Le troisième n'est pas obligatoire.",
	"Voici votre objet. Il n'est ni plus ni moins perdu qu'avant.",
	"Objet restitué sans incident. Rare, noté, apprécié en sourdine.",
	"On ne retrouve jamais tout. On rend ce qu'on peut.",
	"Pas de chichi. Ici, on tamponne d'abord, on s'émeut ensuite.",
	"Merci d'avoir attendu. Merci aussi de ne pas l'avoir dit.",
	"Dans nos archives, vous êtes rangé entre deux noms que vous aimeriez.",
	"Votre dossier a été traité par quelqu'un qui n'y comprend rien. Mais avec soin.",
	"Signé, tamponné, soupiré. La procédure est à son terme, sans mention spéciale.",
	"Quelque chose manque encore. Ce n'est pas sur la liste, donc ce n'est pas moi.",
	"Un jour, quelqu'un lira cette fiche. Ce jour n'est pas aujourd'hui.",
	"Le formulaire demande de cocher une case. Cochez celle qui vous ressemble.",
	"Aucun retard à signaler. Ou alors un retard raisonnable, ce qui est plus rare.",
	"L'objet est à vous. Le reste de l'éternité aussi, sous réserve de disponibilité.",
	"Fin de la formalité. Début de la suite, à votre convenance.",
	"Beau dossier. Je ne le dis pas aux autres, ils ont déjà assez de papiers.",
	"Pas mal du tout, pour un matin sans café.",
	"Ça roule. Ça ne roule pas, mais c'est tamponné.",
	"L'archive a accusé réception. D'un soupir. Ça compte.",
	"Un point final, c'est bien. Un point-virgule, c'est la vie.",
	"Entre nous : c'est un des meilleurs de la journée. Ne le répétez pas.",
	"Le guichet est ravi. Ce n'est pas une phrase qu'il dit souvent.",
	"Votre numéro a été appelé. Il n'y a jamais eu d'autre numéro.",
	"Rien à déclarer, sauf une bonne nouvelle. Elle est en pièce jointe.",
]
## Remarques selon l'émotion : Joie, Regret, Fierté, Espoir.
const SERVE_EMO := [
	[
		"Ça a fait sourire le guichet. Il va falloir le déclarer.",
		"Un rire est passé. On a eu le temps de le tamponner.",
		"Joyeux dossier. Il y en a peu : on le range en haut de la pile.",
		"Bonne humeur constatée, sans tampon prévu pour ça.",
		"L'âme repart en riant. Cela n'entre dans aucune case. Cochons « autre ».",
		"Le guichet a failli sourire. Rapport rédigé, sourire retiré.",
	],
	[
		"Rendu. Ça ne rattrape rien, mais ça tient la porte.",
		"Pas de commentaire. Ce n'était pas à vous de le dire, ni à moi.",
		"Dossier clos avec douceur. Le règlement n'y est pour rien.",
		"Ce qui n'a pas été dit reste classé. Il y a de la place.",
		"On rend ce qu'on peut. Le reste, on le garde au chaud.",
		"Il était temps. Pas trop tard. Le tampon l'a bien noté.",
	],
	[
		"Mention très bien. Les morts rougissent peu. Là, presque.",
		"Dossier de qualité. Le guichet se tient un peu plus droit.",
		"Le guichet salue. Légèrement, pour ne pas froisser le règlement.",
		"À mettre au crédit du service. Et du client, surtout.",
		"Beau dossier. On le range à hauteur d'yeux.",
		"Sobriété, application, un peu d'orgueil. Le tampon est mérité.",
	],
	[
		"Rendu. Demain reste à l'ordre du jour, sans heure précise.",
		"Dossier ouvert sur l'avenir. Merci de ne pas le fermer trop vite.",
		"Le guichet n'est pas optimiste. Il est simplement ouvert.",
		"Pas de date. Rien n'interdit de s'y préparer.",
		"À suivre. Le formulaire est assez grand pour la suite.",
		"Tout n'est pas encore écrit. C'est la première fois qu'on le tolère.",
	],
]

## Petites histoires : [objet, mort, dernière parole, ligne d'objet] qui se répondent.
const STORIES := [
	[0, "A trébuché sur une balle de tennis, au moment exact où le chien allait la rapporter.", "Va chercher ! Va chercher !", "Le chien l'attend toujours. Elle roule encore, quelque part, juste hors de portée."],
	[0, "Mort{|e} d'un revers de main contre une porte-fenêtre qui avait l'air ouverte.", "Elle était dedans, je le jure.", "La balle du point litigieux. {Il|Elle} jurait qu'elle était dedans. Le voisin aussi, de son côté."],
	[1, "Mort{|e} en fredonnant. La mélodie était fausse depuis des années, personne n'osait le dire.", "Remontez-la : elle joue mieux en fin de course.", "Elle joue un demi-ton trop bas. {Il|Elle} disait que c'était le bon."],
	[1, "Mort{|e} en dansant seul{|e} dans la cuisine, sur un air que personne d'autre ne savait.", "Encore une danse, la dernière, pour de faux.", "Elle joue pour la cuisine vide. Le carrelage, lui, a gardé le rythme."],
	[2, "Mort{|e} en courant après un train qui, lui, avait cinq minutes d'avance.", "Cinq minutes ! J'en avais prévu cinq !", "Avancée de cinq minutes, pour ne rien rater. Le train n'a pas été consulté."],
	[2, "Mort{|e} d'un horaire de tram mal lu : {il|elle} attendait dans le mauvais sens.", "Il est à l'heure, il est à l'heure.", "{Il|Elle} la comparait à l'horloge de la gare. Les deux se faisaient la tête."],
	[3, "Mort{|e} en cherchant un timbre dans le tiroir du bas. Il y en avait onze, tous périmés.", "Je la posterai demain, promis.", "La lettre est prête depuis mars. {Il|Elle} cherchait encore le bon timbre."],
	[3, "Mort{|e} dans la file du bureau de poste, au guichet « Autres opérations ».", "Je voulais juste l'envoyer.", "{Il|Elle} était venu{|e} la poster. C'est la file qui a fini par s'arrêter."],
	[4, "Mort{|e} d'un fou rire pendant son propre discours de remise de médaille.", "Je n'ai pas dit ça comme ça.", "{Il|Elle} y avait remercié tout le monde, sauf soi, par principe."],
	[4, "Mort{|e} en redressant le cadre de la médaille, sur la pointe des pieds, un dimanche.", "Un peu plus à gauche. Non, pas trop.", "Elle est restée un peu de travers au mur. {Il|Elle} disait que c'était l'avis de la médaille."],
	[5, "Mort{|e} en cherchant le mot juste. Il était dans le dictionnaire, page 212, bien rangé.", "Laissez la dernière page ouverte.", "Une plume pour le dernier chapitre. Le brouillon fait trois cents pages, dont deux bonnes."],
	[5, "Mort{|e} en relisant ses brouillons, au quatrième paragraphe, le meilleur.", "Ne touchez pas à la virgule.", "Elle a corrigé trois fois la même virgule. {Il|Elle} a fini par la laisser gagner."],
	[6, "Mort{|e} en s'enfermant dehors, trois fois dans la même journée.", "Demain, je fais un double.", "La clé de l'appartement vide. Le double est prévu pour demain. Il est toujours prévu."],
	[6, "Mort{|e} en soulevant un carton, dans l'appartement acheté la veille. Les cartons ont eu raison.", "Pas la peine d'aider, c'est léger.", "La clé du nouvel appartement. Il n'y a qu'un fauteuil, et {il|elle} l'a essayé."],
	[7, "Mort{|e} en arrosant la pousse sous la pluie, par acquit de conscience.", "Elle va pousser, vous verrez.", "Elle a levé la tête cette semaine. {Il|Elle} l'annonçait comme on annonce une bonne nouvelle."],
	[7, "Mort{|e} en reculant d'un pas pour admirer sa plantation, juste derrière le râteau.", "Elle est belle, hein, vue de loin ?", "Une pousse de rien du tout, plantée en grande pompe. {Il|Elle} y a mis un tuteur dix fois plus haut."],
]


static func generate(emotion: int, item_id: int, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var emo: int = clampi(emotion, 0, 3)
	var it: int = clampi(item_id, 0, OBJ.size() - 1)   # 0..7 : fiches propres à l'objet ; 8..59 : lignes sans accord (ITEM_GENERIC_X, BROKEN_X)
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
	if native and story_roll < 0.15:
		var pool: Array = []
		for s in STORIES:
			if s[0] == it:
				pool.append(s)
		if not pool.is_empty():
			story = pool[rng.randi() % pool.size()]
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
			death = _pick_gated(rng, job_pool, age)
		else:
			death = _pick_gated(rng, DEATHS, age)
		var families: Array = LAST_PREF[emo]
		var fam: int = rng.randi() % LAST_WORDS.size()
		if rng.randf() < 0.65:
			fam = families[rng.randi() % families.size()]
		last_words = _pick(rng, LAST_WORDS[fam])
		if native and rng.randf() < 0.7:
			item_line = _pick_gated(rng, ITEM_LINES[it], age)
		else:
			item_line = _pick_gated(rng, ITEM_GENERIC_X[emo] if it >= 8 else ITEM_GENERIC[emo], age)
	var broken: String = _pick(rng, BROKEN_X if it >= 8 else BROKEN)
	var serve: String = _pick(rng, SERVE)
	if rng.randf() < 0.3:
		serve = _pick(rng, SERVE_EMO[emo])
	return {
		"name": "%s %s" % [first, last],
		"age": age,
		"job": job_f if fem else job_m,
		"death": _fmt(death, fem, it),
		"last_words": _fmt(last_words, fem, it),
		"item_line": _fmt(item_line, fem, it),
		"broken_line": _fmt(broken, fem, it),
		"serve_line": _fmt(serve, fem, it),
	}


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
