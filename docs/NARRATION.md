# NARRATION — Desk 404 (B.O.T.A.)

Bible de référence pour les trois rédacteurs. Tout texte joueur est en français. Cette bible prime sur le ton actuel de `dossiers_data.gd` (tendre, presque sans humour) : les dossiers existants seront réécrits avec du rire en amont du serrement de gorge. Les chiffres entre parenthèses (≤ N car.) viennent de `docs/CONTRAT.md`.

---

## 1. Ton et règles d'écriture

**Voix.** Phrases courtes. Présent. Ironie sèche. Une phrase qui bascule, et on s'arrête. Le B.O.T.A. parle comme un formulaire qui aurait du cœur et refuserait de l'admettre. Jamais de grande phrase sur la mort : on ne dit pas « l'éternité », on dit « le guichet 3 est fermé jusqu'à nouvel ordre ».

### Les 8 règles (faire / ne pas faire)

1. **FAIRE** rire de la machine administrative (tampon, quota, circulaire, case à cocher). **NE PAS** rire de l'âme quand c'est la tendresse qui compte.
2. **FAIRE** des causes de décès banales ou bêtes, présentées avec le sérieux d'un procès-verbal. **NE PAS** de gore, de souffrance détaillée, de chair.
3. **FAIRE** un détail concret et petit (une heure, une habitude, un objet, une marque de biscuit). **NE PAS** d'abstraction (« une vie bien remplie », « un destin tragique »).
4. **FAIRE** l'euphémisme RH (« cessation d'activité », « départ non planifié », « ancien collaborateur de la vie »). **NE PAS** l'argot cru ni l'insulte.
5. **FAIRE** basculer en une phrase : la blague se tient droite, puis la dernière proposition la plie. **NE PAS** expliquer la bascule.
6. **FAIRE** répondre les motifs (lumière, 4h04, 14h12, doubles, tampons) sans jamais les souligner. **NE PAS** dire « comme tu l'as peut-être remarqué ».
7. **FAIRE** des moments émouvants sobres : pas d'adjectif d'émotion, pas de point d'exclamation, pas de « larme ». **NE PAS** de violons, de « bouleversant », de morale finale.
8. **FAIRE** rester Numéro 404 discret : une pensée de 1 à 2 phrases maximum. **NE PAS** lui faire expliquer ce qu'il ressent.

Interdits absolus : politique réelle, religion réelle tournée en dérision, mort d'enfant en spectacle (Léo : jamais de blague sur sa mort, seulement sur le goûter), suicide romantisé, blague sur un handicap, un deuil récent présenté comme drôle.

### Échelle de gravité d'une blague

| Niveau | Cible | Exemple | Où |
|---|---|---|---|
| 1 | Cause banale ou bête | mort d'une olive | partout |
| 2 | Absurde administratif | « décès non conforme au gabarit » | partout |
| 3 | L'ironie du sort | tué par ce qu'il vendait | fiches, notes |
| 4 | Le B.O.T.A. lui-même (cynisme institutionnel) | un quota d'adieux | notes, Directeur |
| 5 | Souffrance réelle | **interdit** | jamais |

Règle : plus l'âme est touchante, plus la blague descend de niveau ou se déplace sur l'administration. Une âme Regret ne dépasse jamais le niveau 2 sur sa propre mort.

### Comment on prépare un moment poignant

1. **Poser** un détail anodin en riant (la montre, le goûter, la tomate).
2. **Laisser dormir** : deux ou trois textes plus tard, un autre personnage le mentionne par hasard.
3. **Retourner** : le même détail, une ligne, sans commentaire, dans un autre contexte.
4. **Couper** tout de suite : pas de phrase de sortie. Une note de service sèche suit, volontairement.
La blague gagne le droit au silence qui vient après.

### 6 blagues réussies sur des causes de décès

1. « Mort d'une olive, en plein discours sur la modération. »
2. « A glissé sur le paillasson « Bienvenue ». Il n'a jamais autant mérité son nom. »
3. « Décédé en attendant la fin d'une mise à jour. Elle a abouti trois minutes après. »
4. « Mort en réunion. On a quand même terminé l'ordre du jour. »
5. « Tombé de son balcon en saluant le voisin qu'il détestait. Politesse jusqu'au bout. »
6. « A vérifié si la scie était branchée. Elle l'était. »

### 6 notes de service

1. « Rappel : les âmes ne sont pas « en retard », elles sont « en différé de trépas ». Merci de ne plus écrire « mort-vivant ». — La Direction »
2. « Le thé du Directeur est froid depuis jeudi. Il ne s'agit pas d'un incident. — A. Q. »
3. « Les stagiaires squelettes ne sont pas « à la bonne ». Elles sont « à l'ossature du service ». — G. Péroné »
4. « Capsule 14 perdue. Capsule 14 retrouvée. Capsule 14 ne veut pas en parler. — Tube 3 »
5. « Voir note 118, qui renvoie à la note 40, annulée par la note 118. — H. Vélin, Archives »
6. « L'ampoule du guichet ne figure pas au budget. Merci de ne pas la signaler. — La Direction »

### 3 fragments poignants (modèles de sobriété)

1. « Sur le formulaire, à « personne à prévenir », il a écrit le prénom de son voisin. Le voisin a fait chauffer le café, ce matin-là. »
2. « Elle a laissé la fenêtre entrouverte, au cas où le chat reviendrait. Le chat est mort en 2009. »
3. « Dans sa poche, un billet de cinéma pour deux, daté du lendemain. »

---

## 2. Distribution

### Numéro 404 (le joueur)
Silencieux. Seules sorties : `restored_line` (pensée sobre ≤ 150 car.) et quelques lignes de la révélation. Jamais de nom, jamais d'accord de genre avant la révélation (on écrit « tu » ou on tourne la phrase). Après : il s'appelle Félix.

### Le Directeur : Monsieur Anselme Quint
Plus ancien que la numérotation. Seul à avoir un bureau avec fenêtre, qui donne sur un mur. Mince, costume gris, chapeau qu'il ne porte jamais ; une tasse de thé qu'il ne boit pas (« il refroidit au bon rythme »).
- **Voix** : euphémismes RH, voix passive (« il a été décidé »), jamais « je » sauf une fois, dans le coffre. Passif-agressif poli : « Je n'ai rien contre l'initiative. Je n'ai rien non plus pour. » Il signe « La Direction » ; ses initiales « A. Q. » n'apparaissent que sur les notes intimes.
- **Ce qu'il cache** : (1) il ne peut pas franchir la porte tant qu'aucun successeur n'a repris le siège ; (2) il a retenu pendant des années un mot de Félicie Tache, l'épouse de Félix, parce que Félix l'aurait lu et serait parti. Ce n'est pas un méchant. C'est un homme seul qui a cru qu'un successeur valait un secret. Il le sait.
- Comique : la politesse avec laquelle il avoue des choses terribles.

### Gisèle Péroné, déléguée syndicale des stagiaires squelettes
Squelette, claquement de dents quand elle s'énerve, un petit brassard rouge posé sur l'humérus. Habite l'Atelier.
- **Voix** : tract. Articles, alinéas, « camarades désossés », majuscules sur le mot qui compte. Cite des droits qui n'existent pas (« article 12 bis du statut des défunts »). Sous la rhétorique : elle sait tous les prénoms. Elle refuse de dire « mort » : « terminé ».
- Signe les **notes de syndicat** : revendications absurdes (droit au dossier froid, deuxième pause pour ceux qui n'ont plus de poumons) qui finissent toujours par une attention minuscule (« les piles de la lampe du guichet : j'ai payé. Ne dites rien. »).
- Indice : elle sait où dort la lampe du fond mais est liée par « le secret de la profession ».

### Capsule, la voix des Tubes Pneumatiques
On ne la voit pas. Style télégramme, sans articles, finit par « pshhh ». Lit chaque capsule « par erreur » avant de la livrer. Curieuse, un peu sentimentale, qui le nie.
- **Voix** : « Capsule arrive. Odeur de lavande. Pas mon problème. Pshhh. » Compte tout (« 4 312 capsules aujourd'hui, 4 311 lues »).
- Signe les **notes de tube** : incidents, objets perdus dans le réseau, commentaires qui n'ont pas été demandés.
- Indice : le tube n°7 est « hors service ». Il ne l'a jamais été : il garde une capsule coincée depuis des années, dont Capsule ne dit rien.

### Honoré Vélin, l'archiviste
Vieil homme-registre : une grande barbe de poussière, un pince-nez, des fiches dans les manches. Répond exactement à la question posée, jamais plus.
- **Voix** : renvois (« voir aussi », « cf. note 118 »), précisions inutiles, honnêteté littérale. Il ne ment jamais : il dit « ce n'est pas à ce stade communicable ».
- Signe les **notes d'archives** : références croisées, rectifications, catalogue d'erreurs (« Le dossier 404 est introuvable. C'est son état normal. »).
- Indice : il possède le registre du personnel, sous scellé. Il ne l'a jamais ouvert, par principe.

---

## 3. Motifs récurrents (tous se répondent dans le coffre)

| Motif | Où il apparaît avant le coffre | Ce qu'il devient |
|---|---|---|
| **La lumière laissée allumée** | Dossier 404 ; note « l'ampoule du guichet ne figure pas au budget » ; skill « Guichet Fermé » ; la lampe verte du guichet, jamais éteinte, même hors-ligne ; épitaphes (« il a trouvé la lumière ») | Félix l'a allumée à son arrivée, et l'allume pour les retardataires. Félicie en a laissé une pour lui. |
| **4h04** | Horloge murale, jamais remontée ; Péroné (« l'heure de pause ») ; fiches ordinaires (« mort à 4h04 » exceptionnellement fréquent, 1 sur 40) | Heure de la mort de Félix et de son arrivée au guichet fermé. L'heure des retards. |
| **14h12** | Montre d'Arthur ; note « le départ de 14h12 » ; tampon de la porte « sortie du personnel : 14h12 » | Heure où la porte s'ouvre une seconde par jour. Arthur l'a manquée. Félicie l'a prise. Voulu : Arthur arrive à 14h13 (une minute après le motif 14h12, la porte vient de se refermer), ne pas « corriger » en 14h12. |
| **Les objets en double** | Notes du Service Doublons ; objets ordinaires avec deux exemplaires ; deux tampons dans le tiroir du guichet | La seconde lampe de poche, éteinte, dans le coffre : celle de Félicie. |
| **Les tampons** | Tampon « NUMÉRO 404 » usé ; tampon « RETARD EXCUSÉ » « en réparation depuis toujours » | Le seul tampon que le Directeur n'a jamais laissé utiliser. Le coffre en tient la clé : c'est lui qui absout. |
| **« Merci »** | Dossiers 110, 112, 114 (« merci de veiller ») ; note de Péroné | Mot de Félicie : « Merci d'avoir veillé. » |
| **Le tube n°7** | Notes de Capsule (« hors service »), skill « Ligne Directe » | La capsule coincée contient le mot de Félicie. Le Directeur a verrouillé le tube. |
| **La porte qui grince** | Dossier 404 (« chaque porte qui grinçait ») ; bruitage du sous-sol | La porte du coffre grince de la même façon. |
| **Le thé froid** | Notes du Directeur | Il le prépare pour Félix depuis son arrivée. Jamais bu. |
| **« Retard »** | Toutes les notes sur l'impatience | Tous les dossiers sont des âmes arrivées en retard, la nuit, par la lumière. |

---

## 4. Arc en 5 actes

### Acte 1 : Les premières minutes (`start`, `souls_10`…`souls_100`, `floor_0`)
**Découverte** : tu es au guichet, stagiaire à durée indéterminée, sans passé. Les âmes défilent. Tout le monde parle d'un « 404 » en riant sans y toucher.
**Indices** : l'horloge à 4h04 ; l'ampoule verte ; le tiroir qui coince ; la lampe qui reste allumée hors-ligne.
**Ton** : comédie pure, niveau 1-3. Une seule note douce, bien cachée, à `souls_100`.

### Acte 2 : L'ouverture de l'Atelier (`floor_2`, `first_job`, `dossier_1`)
**Découverte** : les squelettes, Péroné, les premiers Dossiers Prioritaires. Le premier objet restauré, la montre d'Arthur, arrête le temps un instant.
**Indices** : Péroné connaît ton prénom mais pas pourquoi elle l'a oublié ; le Directeur envoie « félicitations non contractuelles » ; première mention de « la lampe du fond ».
**Ton** : rire dominant, premier serrement de gorge isolé.

### Acte 3 : Dossiers 1 à 5 et la branche cachée (`dossier_1`…`dossier_5`, `hidden_branch`, `floor_3`, `floor_4`)
**Découverte** : la branche cachée s'ouvre au 5e dossier. Registre Oublié, Guichet Fermé, Ligne Directe, Clé Perdue, Le Numéro 404 : « quelqu'un tient encore le registre ». Capsule et Vélin deviennent des personnages.
**Indices** : tube 7 ; registre sous scellé ; l'archive refuse de dire pourquoi le 404 est « introuvable ».
**Ton** : l'humour reste en tête, l'étrangeté s'installe. Une note du Directeur dérape : « Il est entendu que personne n'a rien demandé ».

### Acte 4 : Dossiers 6 à 14 (`dossier_6`…`dossier_14`, `floor_5`, `floor_6`, `floor_7`, `prestige_*`)
**Découverte** : chaque dossier restauré aborde le même point par un côté : ces âmes sont toutes arrivées de nuit, tard. Le joueur suspecte qu'on les attendait. Le Directeur devient plus bavard puis plus silencieux. Le Bureau de la Direction s'ouvre : on voit enfin le coffre.
**Indices** : tampon « RETARD EXCUSÉ » en panne ; deuxième tampon dans le tiroir ; Péroné paie les piles ; Capsule murmure « capsule 7 toujours en route ».
**Ton** : humour noir à son maximum au début de l'acte (cadence de cadences), gorge serrée à répétition à la fin ; les notes deviennent plus courtes.

### Acte 5 : Dossier 15 et le coffre (`dossier_15`, `vault_ready`, `ending_*`)
**Découverte** : le dernier dossier est la lampe de poche du veilleur, numéro 404. En la réparant, la montée du jeu s'arrête ; le coffre s'allume.
**Ton** : plus aucune blague pendant la révélation, sauf une dernière, du Directeur, qui tombe à plat sur le seul silence du jeu. Puis le choix.

---

## 5. La révélation

### Qui était Numéro 404
**Félix Tache**, 67 ans, veilleur de nuit au Grand Magasin Delorme, en CDI de société de gardiennage. Employé n°404 (c'est le numéro de son badge ; l'agence avait mal orthographié son nom, d'où « Anonyme »). Veuf de **Félicie**, toujours en retard, partie six ans avant lui.

**Pourquoi il est là**. Il est mort à 4h04, d'un malaise en changeant une ampoule dans un escalier : à 4h04, il arrive au guichet du B.O.T.A. fermé, lumière éteinte, personne. Il a allumé la lampe. Puis il a refusé la porte : il laissait une lumière pour les retardataires, et il voulait continuer, et peut-être Félicie arriverait. Il a signé le « stage à durée indéterminée ». Le règlement du personnel exige l'oubli (« le personnel ne conserve pas de vie, cela nuit au rendement ») ; il a signé aussi cette ligne : on ne peut pas veiller si l'on sait qui l'on attend.

**Le secret du Directeur**. Félicie avait déjà traversé. À 14h12, elle a laissé au guichet un mot et une seconde lampe, puis elle est passée, confiante. Le Directeur a retenu le mot : Félix l'aurait suivie, et il n'aurait plus eu de successeur.

**Le contenu du coffre** : (1) le dossier du personnel de Félix ; (2) la seconde lampe de poche, éteinte (l'objet en double) ; (3) le mot de Félicie ; (4) le tampon RETARD EXCUSÉ ; (5) la clé de la porte.

**Cohérence avec le dossier n°404 existant** : le texte (« Sa lampe est à vous, maintenant. Quelqu'un reprendra la ronde. Merci de veiller. », texte de `dossiers_data.gd`, qui fait foi) est le mot qu'Félix a lui-même laissé pour son remplaçant, avant de s'oublier. Il parlait de lui à la troisième personne pour que le formulaire passe. Le remplaçant, c'est lui, après amnésie.

**Pourquoi le joueur voudra revoir les dossiers** : tous les 14 autres sont arrivés de nuit, en retard, et ont trouvé le guichet éclairé. Une ligne ajoutée à chaque fiche après la révélation : « Reçu(e) au guichet par É. Tache, veilleur. Lumière allumée. » (champ suggéré `post_reveal`).

### Déroulé (10 scènes pour `EndingData.SCENES`)
1. **Le coffre s'allume** : la lampe, au fond, se met à clignoter et la porte grince.
2. **Le Directeur entre**, chapeau à la main, sans une formule administrative pour la première fois.
3. **Le dossier du personnel** : « Tache, Félix. 67 ans. Veilleur de nuit. Employé n°404. »
4. **4h04** : il est mort en changeant une ampoule, dans un escalier, et il a été retrouvé à six heures.
5. **Le guichet fermé** : il est arrivé la nuit, personne, il a allumé la lampe et n'a plus jamais eu envie de l'éteindre.
6. **La signature** : il a refusé la porte, signé le stage, signé l'oubli, pour pouvoir veiller sans attendre.
7. **Le mot de Félicie** : « Merci d'avoir veillé. Je ne suis pas en retard, je suis passée avant. » Tamponné RETARD EXCUSÉ.
8. **La seconde lampe** : l'objet en double, éteinte, à côté de la sienne.
9. **L'aveu du Directeur** : « Je voulais quelqu'un à qui laisser les clés. Ce n'est pas une excuse. C'est un motif. »
10. **Le choix** : la porte s'entrouvre à 14h12 pile ; le fauteuil du Directeur est vide.

---

## 6. Les deux fins

### TRAVERSER LA PORTE
**Épilogue** : le tampon RETARD EXCUSÉ marque enfin le formulaire de Félix. Péroné organise un pot (sans estomac, donc sans buffet). Capsule libère le tube 7 et la capsule 7 arrive, enfin. Vélin ouvre le registre et note : « Dossier 404 : retrouvé. » Le Directeur reste, seul, au siège, et éteint sa lampe de bureau pour la première fois. **Ce qu'on traverse** : l'au-delà administratif, l'oubli volontaire, et le droit d'être attendu plutôt que d'attendre. Générique : un clin d'œil de formulaire.
**Dernier plan** :
> Derrière la porte, quelqu'un a laissé la lumière allumée.
> Tu n'es pas en retard. Tu es attendu.

### DEVENIR LE DIRECTEUR
**Ce que ça coûte** : le siège, la fenêtre sur un mur, et la porte pour toujours, jusqu'à la relève. Tu ne reverras pas Félicie. Tu gardes son mot dans ta poche.
**Le Directeur actuel** : il franchit la porte, enfin, en disant une phrase sans passif : « Je vais prendre le thé. Chaud. »
**Les Cycles Cosmiques** : chaque Directeur doit un jour réincarner l'immeuble : les étages sont refaits, les dossiers redeviennent des objets, un nouveau Numéro 405 prend le guichet. L'immeuble est lui-même une âme : il se réincarne pour qu'il y ait toujours une lumière allumée au sous-sol.
**Ton du mode infini** : doux-amer, drôle, circulaire. Les notes de la Direction sont désormais écrites par toi : passives-agressives, avec une tendresse mal dissimulée. Le coffre se referme chaque cycle sur une lampe et une place vide.
**Dernier plan** :
> Au sous-sol, une âme prend le numéro 405.
> Tu laisses la lumière allumée.

---

## 7. Fiches d'âme ordinaires

### Catégories de causes de décès (blague-type)

1. **Alimentaire** : « Étouffé par une olive pendant un discours sur la modération. »
2. **Domestique** : « Glissé sur une peau de banane, qu'il avait lui-même laissée par ironie. »
3. **Bricolage** : « A vérifié si la scie était branchée. »
4. **Technologie** : « Mort en attendant la fin d'une mise à jour. Elle a abouti trois minutes après. »
5. **Transports** : « Rattrapé par le bus qu'il avait pourtant couru pour ne pas rater. »
6. **Travail / réunion** : « Mort en réunion. On a terminé l'ordre du jour. »
7. **Sport** : « Cœur lâché au 4e km de son premier semi-marathon, en sautant le ravitaillement. »
8. **Météo** : « Foudroyé le jour où il avait pris un parapluie, par précaution. »
9. **Animaux** : « Terrassé par un cygne, qu'il croyait connaître. »
10. **Loisirs / hobbies** : « Chute de l'échelle du jardin en voulant tailler le dernier rosier. »
11. **Administration** : « Mort pendant qu'un guichet voisin lui répondait « ce n'est pas ici ». »
12. **Voyage** : « Décédé à l'aéroport, en retard de deux heures, comme prévu. »
13. **Médical banal** : « Quinte de toux au mauvais moment, dans le mauvais ascenseur. »
14. **Vieillesse** : « Décédé de vieillesse, avec cinq ans de retard sur son planning. »

### 10 familles de dernières paroles (≤ 70 car.)
1. **Banalités domestiques** : « N'oubliez pas de sortir les poubelles. »
2. **Reproche tendre** : « Je t'avais dit que ça ne tiendrait pas. »
3. **Ordre pratique** : « Le code du coffre, c'est ton anniversaire. »
4. **Dernière blague** : « Pour une fois, je ne me ferai pas attendre. »
5. **Déni** : « Ce n'est rien. Je me repose cinq minutes. »
6. **Promesse** : « Je rentre avant le dîner. »
7. **Demande de pardon** : « J'aurais dû appeler. »
8. **Le nom de quelqu'un** : « Camille… »
9. **Question** : « Quelqu'un a vu mes lunettes ? »
10. **Gratitude sobre** : « Merci pour ce matin. »

### Accorder humour et émotion

| Émotion | Registre du rire | Où placer le poignant | Interdit |
|---|---|---|---|
| **Joie** | Rire franc, cause burlesque (niveau 1-2) | Dans `item_line`, un détail tendre en une demi-phrase | Enchaîner deux blagues sur la même fiche |
| **Regret** | Ironie sèche, absurde administratif ; la mort reste niveau 1-2 | `last_words` et `broken_line` : le geste manqué, sans commentaire | Blaguer sur la faute ou le geste manqué |
| **Fierté** | Humour d'orgueil piqué (« il y tenait ») | `serve_line` : le guichetier reconnaît la valeur en sourdine | Se moquer de la fierté |
| **Espoir** | Ironie douce, optimisme absurde | `item_line` : l'attente, formulée comme un projet | Rendre l'espoir naïf ou ridicule |

### 5 exemples complets

**1. Joie, objet 0 (Balle de tennis)**
- name : Josette Marchand, age : 74, job : Gardienne d'immeuble
- death : « Mort d'un rire, en voyant le chien du 3e rapporter le courrier à la mauvaise porte. »
- last_words : « Il a encore tout mélangé, ce vieux filou ! »
- item_line : « Elle la lançait chaque soir dans la cour. Le chien la rapportait toujours un peu plus loin que le lanceur. »
- broken_line : « Même fendue, elle rebondit dans ma mémoire. »
- serve_line : « Le chien du 3e est passé il y a dix minutes. Il vous salue. »

**2. Regret, objet 3 (Lettre)**
- name : Lucien Duhamel, age : 58, job : Comptable
- death : « Mort en vérifiant une dernière fois ses comptes. Il avait raison, il l'a su trop tard. »
- last_words : « J'aurais dû appeler. »
- item_line : « La lettre disait : « Je passe dimanche. » Elle n'a jamais été postée. »
- broken_line : « Il ne l'a jamais finie. Elle ne s'est pas rendue plus loin. »
- serve_line : « Timbre : collé. Adresse : exacte. Reste à poster. »

**3. Fierté, objet 4 (Médaille)**
- name : Hélène Brossard, age : 81, job : Directrice d'école
- death : « Décédée de vieillesse, avec cinq ans de retard sur son planning. »
- last_words : « Silence au fond de la classe. »
- item_line : « Elle l'a reçue pour trente ans de service. Elle l'a laissée dans un tiroir, par modestie. »
- broken_line : « C'est trois décennies de dictées qui font du bruit en tombant. »
- serve_line : « Mention très bien. Elle a rougi. Les morts rougissent peu. »

**4. Espoir, objet 6 (Clé)**
- name : Mourad Benali, age : 33, job : Serrurier stagiaire
- death : « Coincé dans une porte qu'il venait lui-même de réparer, fierté intacte. »
- last_words : « Ça s'ouvrira demain, j'ai le temps. »
- item_line : « La clé de son premier appartement. Il comptait en changer la serrure après la visite. »
- broken_line : « Une clé cassée ouvre encore quelque chose, au pire une discussion. »
- serve_line : « Ça tourne. Le menuisier du 2e aurait tout de même fait mieux. »

**5. Regret, objet 2 (Montre à gousset)**
- name : Roger Delahaye, age : 69, job : Contrôleur de train
- death : « Écrasé par l'horaire : il a passé la nuit à vérifier les retards. Le train de 4h04 était à l'heure. »
- last_words : « Je descends à la prochaine. »
- item_line : « Il remontait la montre chaque matin, avant le café. Dans cet ordre, toujours. »
- broken_line : « Elle s'est arrêtée à l'heure où il ne regardait plus. »
- serve_line : « Heure exacte. Retard : aucun. Pour une fois. »

---

## 8. Notes de service (`MemosData`) par déclencheur

### Évolution du ton
- **Début (`start` à `souls_100`)** : comédie pure, notes générales du Service Qualité ou de la Direction. Rien de personnel.
- **Milieu (`floor_*`, `dossier_1` à `dossier_5`)** : arrivée des voix (Péroné, Capsule, Vélin). Les notes sont encore drôles mais une phrase de plus commence à glisser.
- **Avancé (`dossier_6` à `dossier_14`, `prestige_*`)** : notes plus courtes, plus fragiles ; le rire devient sourire en coin ; la Direction se tait par moments.
- **Coffre (`vault_ready`, `ending_*`)** : une seule note, nue.
- **Cosmic** : notes écrites par le joueur-Directeur, hautaines et tendres.

### 3 exemples par registre (≤ 170 car.)

**Accueil** (`start`, `idle_return`, `souls_10`)
- « Bienvenue, stagiaire. Le stage est à durée indéterminée. Le café est à durée déterminée. — La Direction »
- « Vous étiez absent. Le guichet l'a noté. L'ampoule, non. — Service Qualité »
- « 10 âmes servies. Ce n'est pas un exploit. C'est un début de statistique. — La Direction »

**Quotas** (`souls_50` à `souls_2500`)
- « 100 âmes. La Direction se réjouit sans en avoir l'air. — A. Q. »
- « 500 âmes servies. Une pensée pour les 499 dossiers que personne n'a relus. — H. Vélin »
- « 1000 âmes. Merci pour l'effort. L'effort a été noté. Il sera oublié. — La Direction »

**Incidents** (`first_impatient`, `first_wrong`, `combo`, `chain`, `market`)
- « Une âme s'est agacée. Elle a le droit. Nous, pas. — Service Qualité »
- « Mauvais objet rendu. L'âme n'a pas protesté. C'est plus inquiétant. — G. Péroné »
- « Capsule 22 : « combo ». Définition demandée. Pshhh. — Tube 3 »

**Étages** (`floor_0` à `floor_7`)
- « Le Tri Magnétique est ouvert. Il trie. On le regrette déjà. — La Direction »
- « Tubes pneumatiques ouverts. Veuillez ne pas parler dans le tube. Il écoute. — Capsule »
- « Le Bureau de la Direction est ouvert. Le coffre, non. Ceci n'est pas une contradiction. — A. Q. »

**Atelier et dossiers** (`first_job`, `repairs_*`, `dossier_n`, `hidden_branch`, `first_skill`)
- « Objet brisé reçu. Les stagiaires jurent qu'ils ne l'ont pas fait tomber. Ils sont squelettes, pas menteurs. — G. Péroné »
- « Dossier 3 restauré. Voir note 118. Voir aussi note 40. — H. Vélin »
- « Un registre vient de s'ouvrir. Quelqu'un tient donc encore le registre. Ce n'est pas moi. — H. Vélin »

**Prestige** (`prestige_1`, `prestige_3`, `prestige_10`)
- « Réincarnation de l'immeuble : formulaire en triplicata. Le troisième exemplaire est pour vous. — La Direction »
- « Les Tampons Karmiques valent ce que vous leur donnez. Les nôtres valent peu. — Service Qualité »
- « Troisième réincarnation. L'immeuble ne se souvient de rien. Vous non plus. — A. Q. »

**Fin** (`vault_ready`, `ending_door`, `ending_director`, `cosmic_*`)
- « Le dossier 404 a été retrouvé. Quelqu'un voudra bien éteindre en sortant. Ou pas. — La Direction »
- « Ouverture du coffre. Merci de ne pas applaudir, c'est un lieu de silence. — H. Vélin »
- « Cycle n°1 achevé. Le nouveau stagiaire arrive. Veuillez laisser la lumière allumée. — Vous »

**Ambiance** (`random`, en prévoir beaucoup)
- « La machine à café accepte les âmes. Elle refuse les euros. Elle est plus proche de nous. — Service Qualité »
- « Interdiction de faire la queue pour la queue. — La Direction »
- « Pshhh. Capsule 1 000 000 : vide. J'ai relu deux fois. — Tube 3 »

---

## 9. Cohérence : contraintes pour tous les rédacteurs

### Noms propres arrêtés
- **Joueur** : Numéro 404 → **Félix Tache** (révélé seulement dans le coffre).
- **Directeur** : Monsieur **Anselme Quint** (signe « La Direction » ou « A. Q. »).
- **Colleagues** : **Gisèle Péroné** (déléguée), **Capsule** (voix des tubes, signe « Tube 3 »), **Honoré Vélin** (archiviste).
- **Épouse** : **Félicie Tache**. **Lieu de travail** : le **Grand Magasin Delorme**. **Agence** : gardiennage (ne jamais la nommer).
- **Service interne** : Service Qualité (notes générales), Service des Doublons.
- **Noms des lieux** : Guichet d'Accueil (sous-sol), Tri Magnétique, Atelier de Colle Astrale, Tubes Pneumatiques, Salle des Archives, Bureau des Rêves Oubliés, Service des Amours Manquées, Bureau de la Direction. Ne jamais les renommer.
- **Dossiers** : 15 existants, numéros et noms inchangés (Arthur Pendelton n°12, Elena Rostova n°47, Barnabé n°108, Octave Marlin n°215, Léo n°31, Ines Valcourt n°163, Hugo Sérieys n°77, Mireille Aubrac n°294, Rosa « Marteau » Lenoir n°58, Adèle Fontanel n°186, Gaspard Pimprenelle n°340, Simone Achard n°23, Tobias « Biscotte » Marek n°402, Mathis Quéré n°91, Anonyme n°404).

### Chronologie
- Félicie meurt (6 ans avant Félix), traverse un jeudi à **14h12**, laisse son mot et sa lampe.
- Félix meurt à **4h04**, arrive au guichet fermé, allume la lampe, refuse la porte, signe le stage et l'oubli.
- Le temps au B.O.T.A. n'est jamais chiffré : « depuis 4h04 ». Pas d'année, pas de date de calendrier.
- Les dossiers : les 14 autres sont arrivés de nuit, en retard, après Félix.

### Chiffres et formats
- **404** : numéro du badge de Félix et du dossier. **4h04** : horloge, heure de mort. **14h12** : montre, porte, Félicie.
- Numéro 404 n'a pas de genre exprimé avant la révélation (formules neutres).
- Respecter les limites de caractères du contrat (death ≤ 110, last_words ≤ 70, serve_line ≤ 90, restored_line ≤ 150, mémos ≤ 170).

### Ce qui ne doit JAMAIS être révélé avant le coffre
1. Le nom de Félix Tache, et son métier réel avant le dossier 404.
2. Que « Anonyme » et le joueur sont la même personne.
3. L'existence de Félicie (jamais de « Félicie », jamais d'épouse veuve dans une fiche ordinaire ; un « Félicie » ordinaire est interdit comme prénom d'âme).
4. Que le stage est volontaire et que la porte peut être franchie.
5. Que le Directeur retient un mot, que le tube 7 est bloqué à dessein, que le tampon RETARD EXCUSÉ existe et fonctionne.
6. Le fait que le Directeur ne peut pas lui-même franchir la porte.
7. Les liens entre les 14 dossiers et la lumière (seul le dossier 404 la mentionne explicitement).
Tout indice reste ambigu et drôle d'abord : le joueur doit sourire au motif avant de le comprendre.


## Note de nommage (décision de l'auteur)
Numéro 404 s'appelait **Félix Tache** (« Tache » est un anagramme de « Teach » ; Félix, c'est aussi le chat). Sa femme s'appelle **Félicie** (de *felis*, le chat : « l'heureuse »). Toute mention précédente d'« Émile Vasseur » / « Colette » dans les notes de ce document désigne désormais Félix Tache / Félicie.
