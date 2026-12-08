# Les boosts de Desk 404 : liste à revoir

8 déc. 2026. On y trouve tout ce qui augmente un gain ou facilite le jeu, relevé dans les fichiers de données (`equipment_data`, `skills_data`, `floors_data`, `dossiers_data`, `rules_data`, `game.gd`), puis des idées nouvelles. Chaque boost porte un numéro, pour qu'on puisse en parler, et une note sur 10.

**La note** dit si le boost mérite sa place tel qu'il est. Elle tient compte de cinq critères :
- ce qu'il change à la façon de jouer ;
- si on sent son effet ;
- s'il se comprend en une lecture ;
- s'il fait doublon avec un autre ;
- son charme.

Lecture des notes :
- **7 à 10** : à garder ;
- **4 à 6** : à retoucher ;
- **0 à 3** : à retirer ou à fusionner.

« Peu utile » renvoie aux mesures du joueur virtuel (`econ_bot`, CLAUDE.md §6).

## 1. Les tampons de la façade (les boosts du moment)

| # | Boost | Effet | Note | Avis |
|---|---|---|---|---|
| 1 | Rythme | Des âmes servies à moins de 15 s d'écart multiplient la récompense par le cran atteint (×2, ×3… jusqu'à ×7). Il ne monte qu'avec les n° 15, 37 ou 52. | 8 | Garder. Récompense le jeu actif et se lit tout de suite. |
| 2 | Affinité (étage Amours) | Joie puis Espoir, ou Regret puis Fierté : +50 % par cran, jusqu'à ×5. | 5 | Le joueur ne choisit pas l'âme suivante, c'est donc du hasard. Voir N2. |
| 3 | Restauré | Chaque objet réparé double la production pendant 20 s (×3 pendant 30 s avec le n° 40). | 7 | Garder. Belle récompense de l'Atelier. |
| 4 | Bourse (étage Rêves) | Chaque émotion a un cours qui fait varier la récompense de ×0,5 à ×1,5, sur un cycle de 4 min. | 4 | La description dit « mieux vaut servir celle qui monte », mais on ne choisit pas. Voir N2. |

## 2. Les améliorations du guichet (Éclats d'Éther)

| # | Boost | Niv. | Effet | Note | Avis |
|---|---|---|---|---|---|
| 5 | Moteur du tapis | 8 | Tapis tenu 25 % plus rapide par niveau. | 6 | Au-delà du niveau 4, il ne sert à rien sans le bras, et rien ne le montre. Plafonner à 4, ou le lier au bras. |
| 6 | Roulements à billes | 5 | Le tapis démarre et s'arrête plus vite. | 4 | Effet à peine sensible pour 5 niveaux. Un seul niveau, ou fondre dans le n° 5. |
| 7 | Entraînement automatique | 5 | Le tapis avance seul, à 20 % de sa vitesse maximale par niveau. | 8 | Garder. Le cœur de l'idle. |
| 8 | Étiqueteuse | 1 | Le nom des objets reste affiché. | 8 | Garder. Clair, utile, un seul achat. |
| 9 | Cornet acoustique | 3 | L'indice arrive seul après 4 s, puis 2 s, puis presque aussitôt. | 7 | Garder. Le niveau 3 sert peu : 2 niveaux suffiraient. |
| 10 | Bras de saisie | 8 | Attrape l'objet attendu ; plus fiable à chaque niveau, et le tapis peut aller plus vite. | 9 | Garder. L'automatisation qu'on voit travailler. |
| 11 | Chaise ergonomique | 6 | +3 s de patience par niveau. | 3 | Peu utile et invisible. La patience a déjà deux autres boosts (n° 53 et 69). |
| 12 | Fiches cartonnées | 4 | L'indice précis coûte 20 % de patience en moins par niveau. | 3 | Peu utile et abstrait. |
| 13 | Assurance contre les erreurs | 5 | Une erreur coûte 3 points de récompense de moins par niveau (20 % au départ). | 4 | Des points de pénalité, ça ne parle pas. À remplacer par N5. |
| 14 | Tampon double face | 8 | +6 % par niveau pour chaque âme servie à la main. | 6 | C'est l'un des 5 boosts « +% à la main » (n° 14, 19, 29, 39, 61) : en garder 2 ou 3. |
| 15 | Encrier à débit rapide | 2 | Le Rythme monte d'un cran de plus par niveau. | 8 | Garder. Gros effet, visible sur la façade. |
| 16 | Machine à café | 4 | Les âmes arrivent 6 % plus vite par niveau. | 6 | Garder, mais 4 boosts font la même chose (n° 16, 24, 48, 55). |
| 17 | Plante grasse | 3 | +5 % de Poussière par niveau ; la plante apparaît sur le bureau. | 6 | Garder pour le décor. L'effet est faible : on pourrait le doubler. |
| 18 | Tasse fumante | 4 | +4 % de production par niveau ; la tasse apparaît sur le bureau. | 6 | Même remarque que la plante. |
| 19 | Permis de caresser | 3 | +5 % par niveau à la main ; caresser le chat de l'horloge rapporte des Éclats (toutes les 18 s). | 8 | Garder. La seule récompense qui vient d'un geste dans le décor. |
| 20 | Colle à prise rapide | 5 | Réparations 20 % plus rapides par niveau. | 6 | Garder, mais 4 boosts font la même chose (n° 20, 38, 59, 72). |
| 21 | Colle diluée | 4 | La colle consomme 12 % de Poussière en moins par niveau. | 4 | Même effet que le n° 35 : fusionner les deux. |
| 22 | Stagiaire assembleur | 3 | Un squelette pose seul les fragments : un toutes les 12 s, puis 7 s, puis 3,5 s. | 8 | Garder. Il automatise le mini-jeu, et on le voit. |

## 3. Les compétences (Poussière de nostalgie)

| # | Boost | Niv. | Effet | Note | Avis |
|---|---|---|---|---|---|
| | **Logistique & Automatisation** | | | | |
| 23 | Scanners d'Aura | 5 | +10 % de chances par niveau que l'âme donne seule son indice précis. | 6 | Garder. |
| 24 | Tubes Pneumatiques | 4 | −16 % d'attente entre deux âmes par niveau. | 4 | Même nom que l'étage n° 48, qui fait la même chose : à renommer. |
| 25 | Bras Mécaniques | 10 | Le bras attrape plus sûrement. | 5 | 10 niveaux pour un effet qu'on voit peu, qui double les niveaux du n° 10. Passer à 3 ou 5 niveaux. |
| 26 | Courrier Express | 5 | +10 % de production par niveau. | 4 | Identique au n° 32. Lui donner un autre effet. |
| 27 | Recyclage de Poussière | 5 | +10 % de Poussière par niveau. | 4 | Identique au n° 33. Lui donner un autre effet. |
| 28 | Flux Tendu | 1 | Une âme non servie repart seule après 16 s et laisse un peu de Poussière. | 7 | Garder. Aide à laisser tourner le jeu. |
| | **Bureaucratie & Archivage** | | | | |
| 29 | Heures Supplémentaires | 20 | +2 % par niveau à la main. | 4 | 20 niveaux pour +2 % : beaucoup de clics pour peu. Mieux : 5 niveaux de +8 %. |
| 30 | Double Tamponnage | 3 | +5 % de chances par niveau qu'une âme compte double pour les Tampons Karmiques. | 3 | Obscur, invisible, et l'effet n'arrive qu'à la réincarnation. |
| 31 | Intérêts Composés | 10 | +1 % de production par niveau et par minute sans dépense, jusqu'à +100 %. | 3 | Peu utile pour qui joue, et doublon de l'étage n° 49. |
| 32 | Classement Alphabétique | 5 | +10 % de production par niveau. | 6 | Garder : la blague du « sauf le K » est bonne. |
| 33 | Formulaires en Triplicata | 4 | +10 % de Poussière par niveau. | 6 | Garder. |
| 34 | Administration Tentaculaire | 1 | +7 % de production par autre étage possédé. | 7 | Garder. Récompense d'avoir tout l'immeuble. |
| | **Empathie & Restauration** | | | | |
| 35 | Colle Astrale | 4 | La colle coûte 8 % de moins par niveau. | 4 | Même effet que le n° 21 : fusionner. |
| 36 | Aimant à Souvenirs Rares | 3 | Les Dossiers Prioritaires arrivent plus souvent (+26 % par niveau). | 7 | Garder. Fait avancer l'histoire. |
| 37 | Rythme du Tampon | 2 | Le Rythme monte d'un cran de plus par niveau. | 6 | Même effet que le n° 15, mais dans l'autre monnaie : ça passe. |
| 38 | Mains Douces | 5 | Réparations 15 % plus rapides par niveau. | 5 | Jolie blague, mais 4e boost de vitesse de réparation. |
| 39 | Gratitude des Âmes | 5 | +10 % par niveau à la main. | 6 | Garder. |
| 40 | Catharsis | 1 | Restauré passe à ×3 pendant 30 s, au lieu de ×2 pendant 20 s. | 8 | Garder. Fort, et on le sent. |
| | **Branche cachée** | | | | |
| 41 | Registre Oublié | 3 | Production ×1,25 par niveau. | 6 | Un simple multiplicateur ; son charme tient au texte. |
| 42 | Guichet Fermé | 4 | +15 % de Tampons Karmiques par niveau. | 6 | Idem. |
| 43 | Ligne Directe | 4 | +20 % de Poussière par niveau. | 5 | 6e boost de Poussière (n° 17, 27, 33, 43, 56, 71). |
| 44 | Clé Perdue | 3 | Production ×1,5 par niveau. | 6 | Idem n° 41. |
| 45 | Le Numéro 404 | 1 | Production ×2 et Tampons Karmiques ×1,3. | 8 | Garder. Un vrai final de branche. |

## 4. Les étages (leur effet propre)

Rêves Oubliés, c'est la Bourse (n° 4), et Amours Manquées, l'Affinité (n° 2). Le Guichet d'Accueil ne fait que produire.

| # | Étage | Effet | Note | Avis |
|---|---|---|---|---|
| 46 | Tri Magnétique | Retire des intrus du tapis : un, plus un tous les 10 niveaux, au plus le quart des intrus. | 8 | Garder. Change la partie, et se voit. |
| 47 | Atelier de Colle Astrale | Un stagiaire squelette par niveau, des réparations plus rapides, +5 % de Poussière par niveau ; ouvre les dossiers. | 9 | Garder. Le cœur de l'histoire. |
| 48 | Tubes Pneumatiques | L'attente entre deux âmes est divisée par 2. | 7 | Garder. On le sent tout de suite. |
| 49 | Salle des Archives | +1 % de production par minute sans dépense, un peu plus par niveau, jusqu'à +100 %. | 4 | Récompense le fait de ne rien acheter, à rebours d'« un jeu qu'on doit jouer », et ne se voit pas. Par exemple : +X % par dossier restauré, puisque les archives gardent les dossiers. |
| 50 | Bureau de la Direction | Réincarnation : on recommence et on gagne des Tampons Karmiques. | 7 | Garder. Indispensable. |

## 5. Les bonus des Dossiers Prioritaires (permanents)

| # | Âme | Bonus | Note | Avis |
|---|---|---|---|---|
| 51 | Arthur Pendelton, horloger | +15 % de production | 5 | Sans lien avec son métier. Un horloger donnerait du temps : de la patience. |
| 52 | Elena Rostova, pianiste | Rythme +2 crans | 9 | Garder. Énorme, et ça colle au métier. |
| 53 | Barnabé, chien de quartier | +10 s de patience | 3 | Peu utile. Le chien rapporte : un bras plus fiable. |
| 54 | Octave Marlin, marin | +2 % de production par autre étage ouvert | 5 | Sans lien avec son métier. |
| 55 | Léo, vieux monsieur | Les âmes arrivent 8 % plus vite | 6 | Le cerf-volant, le vent : ça passe. |
| 56 | Ines Valcourt, poétesse | +12 % de Poussière | 5 | Une poétesse donnerait les mots : l'indice précis. |
| 57 | Hugo Sérieys, astronome | +5 % de chances d'indice précis offert | 3 | Peu utile. Un astronome irait avec la nuit : voir N4. |
| 58 | Mireille Aubrac, jardinière | +0,5 % de production par minute sans dépense | 2 | Peu utile, et lié au n° 31. Une jardinière doublerait l'effet de la plante (n° 17). |
| 59 | Rosa « Marteau » Lenoir, boxeuse | Réparations 15 % plus rapides | 5 | Sans lien avec son métier. |
| 60 | Adèle Fontanel, couturière | Réparations 10 % moins chères | 6 | Une couturière qui recoud : ça colle. |
| 61 | Gaspard Pimprenelle, clown d'hôpital | +12 % à la main | 6 | Le sourire paie : ça colle. |
| 62 | Simone Achard, photographe | +2 % de chance de Dossier Prioritaire | 6 | Les souvenirs : ça colle. |
| 63 | Tobias « Biscotte » Marek, musicien de rue | +4 % de chance de double tampon | 2 | Peu utile et obscur. Un musicien de rue, ce sont des pourboires : voir N1. |
| 64 | Mathis Quéré, jeune marié | +10 % de Tampons Karmiques | 4 | Un jeune marié irait avec l'Affinité (les amours) : +1 cran. |
| 65 | Anonyme, n° 404, veilleur de nuit | +10 % de production | 5 | Le dernier dossier mériterait un bonus plus marquant, à voir avec la fin. |

## 6. Après la fin : réincarnations et cycles cosmiques

| # | Boost | Niv. | Effet | Note | Avis |
|---|---|---|---|---|---|
| 66 | Tampons Karmiques | — | +3 % de production chacun, pour toujours. | 7 | Garder. |
| 67 | Fonds de commerce | 5 | Après une réincarnation, chaque étage garde 2 niveaux par niveau. | 7 | Garder. Rend les recommencements moins pénibles. |
| 68 | Départ en fanfare | 5 | Chaque vie commence avec 5 000 Éclats, ×10 par niveau. | 7 | Garder. Même rôle. |
| 69 | Âmes patientes | 5 | +6 s de patience par niveau. | 3 | Troisième boost de patience, peu utile. |
| 70 | Tampons dorés | 5 | +20 % de Tampons Karmiques par niveau. | 6 | Garder. |
| 71 | Poussière abondante | 5 | +25 % de Poussière par niveau. | 5 | Simple multiplicateur. |
| 72 | Colle à séchage rapide | 5 | Réparations 30 % plus rapides par niveau. | 5 | Simple multiplicateur. |
| 73 | Direction éclairée | 10 | Production ×1,5 par niveau. | 6 | Le gros multiplicateur de la fin : garder. |

## 7. Idées nouvelles

| # | Idée | Où | Effet | Note | Pourquoi |
|---|---|---|---|---|---|
| N1 | Lettre de remerciement | Étage Tubes | Toutes les 2 à 4 min, une lettre tombe du tube. Si on la clique à temps : ×3 de production pendant 15 s, ou un paquet d'Éclats. | 8 | Récompense le joueur présent, sans gain hors ligne. Un classique des jeux idle, à notre sauce. |
| N2 | Ticket de priorité | Le guichetier | On voit la couleur d'émotion de l'âme suivante ; une fois toutes les 30 s, on peut la faire passer avant. | 8 | Donne enfin un vrai choix à la Bourse (n° 4) et à l'Affinité (n° 2). |
| N3 | Bonus de métier | Dossiers | Chaque bonus de dossier colle au métier de l'âme. L'horloger donne du temps, le chien rapporte, la poétesse donne les mots, l'astronome la prime de nuit, la jardinière double la plante, le jeune marié ajoute un cran d'Affinité… | 8 | Les 15 dossiers deviennent mémorables, et ça règle les 4 bonus peu utiles (n° 53, 57, 58, 63). |
| N4 | Prime de nuit | Le bureau | Pendant la nuit du cycle, vue par la fenêtre, les âmes servies à la main rapportent 25 % de plus. | 7 | Se sert du cycle jour et nuit qu'on voit déjà. |
| N5 | Réclamation acceptée | Le guichetier (remplace le n° 13) | La première erreur de chaque âme est pardonnée : on ne perd ni patience ni récompense. | 7 | Plus clair que des points de pénalité, et plus doux pour un jeu calme. |
| N6 | Registre complet | Le bureau | Chaque objet différent rendu au moins une fois ajoute 0,5 % de production : +37,5 % pour les 75. | 7 | Un objectif de collection, qu'on suit dans le Registre. |
| N7 | Recollage parfait | L'atelier | Des fragments posés à la main sans erreur rapportent 50 % de Poussière en plus. | 7 | Récompense l'adresse dans le mini-jeu de l'Atelier. |
| N8 | Stagiaire d'accueil | Le tapis (habille le n° 7) | Avec l'entraînement automatique, un stagiaire squelette vient tenir la poire à ta place. | 7 | Même effet, mais on le voit ; ça relie les squelettes au guichet. À vérifier en dessin, la poire étant au bord de l'interface. |
| N9 | Loupe d'expert | Le bureau | Chaque âme commence à l'indice moyen : on saute l'indice vague. | 6 | Utile, mais proche des n° 9 et 23. |
| N10 | Poire turbo | Le tapis | Tenir la poire plus de 2 s fait passer le tapis à ×1,5. | 6 | Agréable sous le doigt, mais proche du n° 5. |
| N11 | Service éclair | Le guichetier | Une âme servie moins de 5 s après son arrivée rapporte ×2. | 4 | Pousse à se presser : pas très calme. |

## 8. En résumé, ce que je proposerais

- **Retirer** : les n° 11, 12, 30, 31 et 69.
- **Refaire** les bonus des dossiers peu utiles (n° 53, 57, 58, 63), avec l'idée N3.
- **Fusionner** les n° 21 et 35. Donner un autre effet aux n° 26 et 27. Renommer le n° 24.
- **Retoucher** :
  - les n° 2 et 4, avec l'idée N2 ;
  - les n° 5 et 6 ;
  - le n° 29, en 5 niveaux ;
  - le n° 49.
- **Ajouter d'abord** : N1, N2 et N3.

Avant de retirer quoi que ce soit, deux points :
- les sauvegardes gardent les niveaux achetés : il faudra les rembourser ou les ignorer ;
- l'économie devra être remesurée avec `econ_bot`.

## 9. Liste retenue (8 déc. 2026)

Décision de l'utilisateur : « vire les doublons et fais en sorte qu'elles soient tous utile, la bourse et l'affinité ne l'étaient pas ». Ce qui suit remplace les sections 1 à 8 pour la suite du travail.

**Mis en jeu le 8 déc. 2026, pas encore commité**, sauf l'interface de la salle d'attente, le tableau de la Bourse et le stagiaire qui tient la poire (planches en cours). Les chiffres réellement retenus sont dans `docs/CONTRAT.md` et `CLAUDE.md` §5 et §6. Écarts à cette liste :
- coûts des étages 4 à 8 remontés et pitié des dossiers à 85 âmes, pour tenir les jalons ;
- Ines donne l'indice précis : le jeu n'a que deux niveaux d'indice ;
- le Formulaire garde aussi le Rythme ;
- le bonus d'Hugo ne compte pas les âmes servies par le bras.

Règles générales :
- **Tous les chiffres** se recalibrent avec `econ_bot`, pour que l'histoire garde sa durée (Atelier ≈ 24 min, Direction ≈ 139 min, coffre ≈ 142 min pour le joueur virtuel).
- **Sauvegardes** : un boost retiré, ou des niveaux au-delà du nouveau maximum, sont remboursés dans leur monnaie.
- **Verrouillage** : une compétence qui dépend d'un étage reste verrouillée tant que l'étage n'est pas acheté, avec « Requiert : … » comme les étages.

### Améliorations du guichet (Éclats d'Éther)

- **Retirées** :
  - Roulements à billes (n° 6), fondus dans le Moteur ;
  - Chaise ergonomique (n° 11) ;
  - Fiches cartonnées (n° 12) ;
  - Assurance contre les erreurs (n° 13), remplacée par le Formulaire de réclamation.
- **Moteur du tapis** : 4 niveaux au lieu de 8. Chaque niveau donne aussi le démarrage plus vif des Roulements. Le bras ne bride plus le tapis.
- **Cornet acoustique** : 2 niveaux. L'indice arrive seul après 3 s, puis presque aussitôt.
- **Bras de saisie** : il reprend la fiabilité des Bras Mécaniques. Son texte ne dit plus « le tapis peut aller plus vite ».
- **Plante grasse** : +10 % de Poussière par niveau (au lieu de 5). **Tasse fumante** : +8 % de production par niveau (au lieu de 4).
- **Nouveau, Formulaire de réclamation** (le guichetier, 1 niveau) : la première erreur de chaque âme est classée sans suite, sans perte de patience ni de récompense.
- **Inchangées** : Entraînement automatique, Étiqueteuse, Tampon double face, Encrier, Machine à café, Permis de caresser, Colle à prise rapide, Colle diluée, Stagiaire assembleur.

### Compétences (Poussière de nostalgie)

- **Retirées** :
  - Bras Mécaniques (n° 25), passés dans le Bras de saisie ;
  - Double Tamponnage (n° 30) ;
  - Intérêts Composés (n° 31) ;
  - Colle Astrale (n° 35), doublon de la Colle diluée.

- **Logistique & Automatisation** :
  - Scanners d'Aura : inchangé.
  - **Salle d'Attente**, qui remplace la compétence Tubes Pneumatiques (2 niveaux) : une âme de plus attend son tour par niveau. Il faut le Bureau des Rêves.
  - **Courrier Express** : les capsules de remerciement arrivent 15 % plus souvent par niveau. Il faut l'étage Tubes.
  - **Recyclage de Poussière** : chaque intrus retiré par le Tri Magnétique laisse un peu de Poussière.
  - Flux Tendu : inchangé ; son texte ne parle plus de la chaise.
- **Bureaucratie & Archivage** :
  - **Heures Supplémentaires** (5 niveaux) : la nuit, vue par la fenêtre, les étages produisent 20 % de plus par niveau.
  - **Nouveau, Registre des Objets Rendus** (1 niveau) : +0,5 % de production par objet différent déjà rendu au moins une fois.
  - Classement Alphabétique, Formulaires en Triplicata, Administration Tentaculaire : inchangés.
- **Empathie & Restauration** :
  - **Mains Douces**, la nouvelle racine (5 niveaux) : une réparation dont tous les fragments ont été posés à la main sans faux pas rapporte 10 % de Poussière en plus par niveau.
  - Aimant à Souvenirs Rares : inchangé.
  - **Âmes Sœurs**, qui remplace Rythme du Tampon, doublon de l'Encrier (2 niveaux) : l'Affinité monte d'un cran de plus par niveau. Il faut le Service des Amours.
  - **Gratitude des Âmes** : les capsules de remerciement rapportent 50 % de plus par niveau. Il faut l'étage Tubes.
  - Catharsis : inchangée.
- **Branche cachée** :
  - **Clé Perdue** (1 niveau) : les cours de la Bourse ne descendent plus sous ×1.
  - Les quatre autres nœuds sont inchangés.

### Étages

- **Tubes** : l'attente est toujours divisée par 2. En plus, toutes les 2 à 4 min, une **capsule de remerciement** tombe du plafond avec son « pshhh ». Cliquée dans les 10 s, elle rapporte 60 s de production.
- **Archives** : +4 % de production par Dossier Prioritaire restauré, un peu plus par niveau, au lieu des intérêts sans dépense.
- **Rêves Oubliés** : la Bourse et la **Salle d'attente**. Deux âmes attendent leur tour et on choisit laquelle appeler ; sans choix, la première passe. Un Dossier Prioritaire passe toujours en premier. Le nouveau tableau de la Bourse se montre d'abord sur planche.
- **Amours Manquées** : l'Affinité continue avec une âme de la même famille (Joie ou Espoir, Regret ou Fierté), et non plus seulement en alternance.

### Bonus des dossiers, liés au métier

| Âme | Avant | Après |
|---|---|---|
| Arthur Pendelton, horloger | +15 % de production | Restauré dure 50 % plus longtemps |
| Elena Rostova, pianiste | Rythme +2 crans | Inchangé |
| Barnabé, chien de quartier | +10 s de patience | Le Tri Magnétique retire un intrus de plus (le flair) |
| Octave Marlin, marin | +2 % par autre étage | Les cours de la Bourse montent jusqu'à ×1,75 (il connaît les vagues) |
| Léo, vieux monsieur | Âmes 8 % plus rapides | Le Rythme tient 20 s au lieu de 15 (le cerf-volant reste en l'air) |
| Ines Valcourt, poétesse | +12 % de Poussière | Chaque âme commence à l'indice moyen (les mots) |
| Hugo Sérieys, astronome | +5 % d'indice précis | La nuit, les âmes servies à la main rapportent 25 % de plus |
| Mireille Aubrac, jardinière | +0,5 %/min sans dépense | La Plante grasse donne deux fois plus |
| Rosa « Marteau » Lenoir, boxeuse | Réparations +15 % | Une erreur ne fait plus tomber le Rythme (elle encaisse) |
| Adèle Fontanel, couturière | Réparations −10 % | Inchangé |
| Gaspard Pimprenelle, clown d'hôpital | +12 % à la main | Inchangé |
| Simone Achard, photographe | +2 % de dossiers | Inchangé |
| Tobias « Biscotte » Marek, musicien de rue | +4 % de double tampon | Une capsule sur quatre contient aussi de la Poussière (les pourboires) |
| Mathis Quéré, jeune marié | +10 % de Tampons Karmiques | L'Affinité ajoute 75 % par cran au lieu de 50 % |
| Anonyme, n° 404, veilleur de nuit | +10 % de production | À décider ensemble : c'est lié à la fin |

### Après la fin

Âmes patientes (n° 69) est retirée ; les autres règles restent. Il n'y a donc plus aucun boost de patience : les mesures montrent qu'elle ne bloque pas le jeu.

### Écartées

- N9 Loupe d'expert : doublon des Scanners et du Cornet. L'idée revient sous une autre forme dans le dossier d'Ines.
- N10 Poire turbo : doublon du Moteur.
- N11 Service éclair : pas assez calme.

### À dessiner et montrer avant d'intégrer

- Le nouveau tableau de la Bourse, avec la Salle d'attente.
- Le stagiaire squelette qui tient la poire quand l'entraînement automatique tourne (N8).
