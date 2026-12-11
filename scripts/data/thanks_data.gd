class_name ThanksData
extends RefCounted
## Les mots de merci des capsules (étage Tubes, 11 déc. 2026) : chaque capsule ouverte contient, en plus de sa valeur, le
## mot d'une âme servie. Le premier ouvert est toujours le mot 0 (il dit qu'on les collectionne), les suivants sont tirés
## parmi ceux qui manquent : une capsule, un mot nouveau, jusqu'au carnet complet (Game.thanks_words). Ensuite, les
## capsules rapportent des mots déjà collés. On les relit au Registre, onglet « Mots de merci » (RegistryView).
## Carnet complet : chaque capsule vaut une demi-minute de production de plus (Game.THANKS_BONUS) et Capsule l'annonce
## (note de service « thanks_complete »).
## Charte (CLAUDE.md §7) : un sourire et un détail concret, tutoiement, aucun accord de genre pour le joueur, rien sur la
## mort (ni d'une âme ni d'un animal), le temps jamais chiffré, aucun nom de la trame, aucun « ! ». Texte ≤ 76 caractères,
## signature ≤ 28 (vérifiés par capsule_test et text_fit_test).

const TEXT_MAX := 76
const FROM_MAX := 28

## {"text": le mot, "from": qui le signe}. L'ordre est celui du carnet (le mot 0 en premier) : ne pas le changer, les
## sauvegardes rangent des indices.
const WORDS := [
	{"text": "Il paraît que tu collectionnes les mercis. Voici le premier, roulé serré.", "from": "Odette, première de la file"},
	{"text": "Mon parapluie est rentré. Il ne pleut jamais ici. Je l'ouvre quand même.", "from": "Rosine, prévoyante"},
	{"text": "Avec mon monocle, je vois la moitié de l'au-delà très nettement.", "from": "Albert, distingué d'un œil"},
	{"text": "Ma pantoufle a retrouvé son trou. Mon gros orteil te dit merci.", "from": "Henri, frileux des pieds"},
	{"text": "Merci pour la confiture. Une cuillère par politesse, puis le pot.", "from": "Germaine, gourmande"},
	{"text": "Mon diplôme est enfin encadré. Je ne sais toujours pas en quoi.", "from": "Gérard, diplômé"},
	{"text": "Ma coupe brille. J'ai oublié pour quoi. Mais je l'ai gagnée.", "from": "Josiane, championne"},
	{"text": "J'ai relu mon premier roman. Le méchant, c'est moi. Il est très réussi.", "from": "Hortense, romancière"},
	{"text": "Le jeu de cartes est complet. Je perds à la belote, mais honnêtement.", "from": "Raymond, mauvais joueur"},
	{"text": "Mon journal intime est rentré, cadenas fermé. Merci de ne pas l'avoir lu.", "from": "Solange, discrète"},
	{"text": "Ma marionnette te dit merci. Je n'ai pas bougé les lèvres.", "from": "Tonton Flonflon, clown"},
	{"text": "La croix de ma carte au trésor est sur ton guichet. Je reviendrai creuser.", "from": "Capitaine Bigorneau"},
	{"text": "Le fer à cheval est rentré. Je n'ai plus perdu une seule partie de belote.", "from": "Lucien, superstitieux"},
	{"text": "Mon haut-de-forme est rentré. Je dépasse enfin mon frère d'une tête.", "from": "Marcel, petit mais digne"},
	{"text": "Ma chevalière est au doigt. Je salue tout le monde de la main, exprès.", "from": "Edmond, un peu vaniteux"},
	{"text": "Mon singe à cymbales joue de nouveau. Les voisins tapent la mesure au mur.", "from": "René, mélomane"},
	{"text": "Je secoue ma boule à neige chaque matin. Il neige chez moi sur commande.", "from": "Paulette, reine de l'hiver"},
	{"text": "Mon billet d'avion est rentré. Je vole déjà, mais j'aime avoir le billet.", "from": "Yvonne, voyageuse"},
	{"text": "L'ancre est rentrée. Je ne dérive plus pendant la sieste.", "from": "Jean-Yves, marin"},
	{"text": "J'ai relu le message de ma bouteille à la mer. C'était une liste de courses.", "from": "Marinette, navigatrice"},
	{"text": "Ma tasse ébréchée est rentrée. Je bois du côté qui ne pique pas.", "from": "Lucette, qui ne jette rien"},
	{"text": "Le cadre photo est accroché. Toujours vide, mais très bien encadré.", "from": "André, encadreur"},
	{"text": "Ma valise est défaite. Je reste un peu, l'ambiance est bonne ici.", "from": "Monique, en vacances"},
	{"text": "Avec ma plume, j'écris enfin ce merci. Les fautes sont d'époque.", "from": "Augustine, institutrice"},
	{"text": "Mon écusson de scout est cousu. Toujours prêt. Pour quoi, on verra.", "from": "Roger, ancien chef scout"},
	{"text": "Ma pipe est rentrée, éteinte. Je la mâchonne en réfléchissant, c'est pareil.", "from": "Maurice, penseur"},
	{"text": "La boîte de chocolats est vide. Je soupçonne tout le monde, sauf toi.", "from": "Berthe, enquêtrice"},
	{"text": "Mon épée est rentrée. Je provoque les nuages en duel. Ils se dérobent.", "from": "Sire Godefroy, chevalier"},
	{"text": "Mon blason est cousu sur mon drap. Les autres fantômes s'inclinent.", "from": "Eugénie, baronne"},
	{"text": "Merci. J'ai mis du temps à écrire ce mot. Je suis content de l'avoir fini.", "from": "Éclair, escargot"},
	{"text": "Je t'écris d'une seule traite. Une très longue traite. Merci.", "from": "Presto, paresseux"},
	{"text": "Hou. Pardon : merci. L'habitude.", "from": "Socrate, hibou"},
	{"text": "Je mets mon plus beau costume pour t'écrire. Je n'en ai qu'un.", "from": "Smoking, pingouin"},
	{"text": "Je te voyais de très loin, au-dessus de toute la file. Merci.", "from": "Échasse, girafe"},
	{"text": "Merci. Je n'oublierai pas. C'est un peu ma spécialité.", "from": "Petit-Pois, éléphant"},
	{"text": "Je t'écris à l'aube, forcément. Bonjour, et merci.", "from": "Chantecler, coq"},
	{"text": "J'ai lavé ce mot avant de l'envoyer. Deux fois. Merci.", "from": "Bandit, raton laveur"},
	{"text": "Je n'ai craché sur personne dans la file. C'est mon cadeau. Merci.", "from": "Poncho, lama"},
	{"text": "Je t'aurais bien fait la bise, mais je pique. Merci quand même.", "from": "Cactus, hérisson"},
	{"text": "Merci. Coin.", "from": "Coin-Coin, canard"},
]


static func count() -> int:
	return WORDS.size()


## Le mot `i` ({} hors du carnet).
static func word(i: int) -> Dictionary:
	if i < 0 or i >= WORDS.size():
		return {}
	return WORDS[i]


## Le mot suivant pour un carnet qui contient `have` : le mot 0 d'abord, puis un mot qui manque, tiré avec `roll` (0..1) ;
## carnet complet : un mot déjà collé. -1 si le carnet est vide de mots (jamais).
static func next_word(have: Array, roll: float) -> int:
	if WORDS.is_empty():
		return -1
	if not have.has(0):
		return 0
	var missing: Array[int] = []
	for i in WORDS.size():
		if not have.has(i):
			missing.append(i)
	var pool: Array = missing if not missing.is_empty() else range(WORDS.size())
	return int(pool[mini(int(roll * pool.size()), pool.size() - 1)])
