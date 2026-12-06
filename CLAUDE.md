# Desk 404

Idle game chill (Godot 4.7, GDScript typé, 1280×720) : le Bureau des Objets Trouvés de l'Au-Delà. Le joueur est un stagiaire
au guichet 404 : des fantômes décrivent l'objet qu'ils ont perdu, il le retrouve sur un tapis roulant, restaure les objets brisés
à l'Atelier, ouvre des étages de bureaucratie qui produisent seuls, puis se réincarne (prestige).
Architecture et règles partagées : `docs/CONTRAT.md` (à lire avant toute contribution). Narration : `docs/NARRATION.md`.
Performance : `docs/PERF.md`. Accessibilité : `docs/ACCESSIBILITE.md`. Distribution : `docs/DISTRIBUTION.md`.

## 1. Lancer et vérifier
**Ne JAMAIS ouvrir de fenêtre sur le PC de l'utilisateur** (pas de `--write-movie`, pas de capture, pas de fenêtre hors-champ) :
uniquement `--headless`. Les erreurs de `_draw` remontent aussi en headless ; la mise en page se vérifie par mesure de texte.
- Binaire Godot : `~/Téléchargements/Godot_v4.7.2-stable_linux.x86_64` sur la machine Linux d'origine (pas dans le PATH). Sur le
  PC Windows de l'utilisateur, aucun binaire n'a été trouvé : sans Godot, on ne peut que relire le code (rien n'est vérifié à l'exécution).
- Importer (cache des `class_name`, obligatoire après avoir ajouté un fichier, un `.wav` ou une scène) : `godot --headless --path . --import`
- Lancer en headless : `godot --headless --path . --quit-after 300`
- Tests : `stdbuf -oL godot --headless --path . res://dev/<nom>.tscn > log` (sortie bufferisée sinon). Les scènes de dev ne
  tournent PAS avec `-s` (les autoloads ne sont pas prêts). Les lancer UN PAR UN, sans autre Godot en parallèle (sinon plantage
  « corrupted size / double free » à cause du cache `.godot/` partagé).
- `dev/` (outils de développement, pas du jeu) : `flow_test` (boucle complète : atelier, dossier, prestige, compétence, sauvegarde),
  `narrative_test` (coffre, fins, cycles, règles, sauvegarde, tous les écrans), `text_fit_test` (textes vs cadres, bulles, contrôles UI,
  espaces insécables), `belt_test` (composition du tapis, aucune fuite sur l'objet attendu, bouton, moteur, oreille, bras),
  `clues_test` (indices : variantes, nom jamais cité, aucune phrase partagée ; `belt_test` vérifie aussi que deux objets
  `ItemsData.CONFUSABLE` ne se retrouvent jamais ensemble sur le tapis : toute nouvelle paire d'objets au vocabulaire proche s'y ajoute),
  `looks_test` (dessine toutes les icônes et silhouettes : détecte les échecs de triangulation), `perf_test`, `frame_bench`
  (chronomètre les `_draw` critiques), `audio_test`, `econ_bot` (joueur virtuel optimal, voir §6).
  `smoke`, `souls` et `shots` ouvrent une fenêtre : seulement sur demande explicite.
- Tous les tests isolent leur sauvegarde (`SaveManager.save_path = user://test_save.json`) : ne JAMAIS toucher à `user://save.json`.
- Audio : `py tools/make_audio.py [--all]` (Windows : `py`, pas `python`) régénère `audio/*.wav` ; `--all` inclut musiques et
  ambiance (plus de 4 min). Puis `--import`.
- Build : `./tools/build.sh windows|linux|all` (modèles d'export 4.7.2 ; sinon `--install-templates`). Démarrage : `scenes/title.tscn`
  (3 emplacements de sauvegarde) puis `scenes/main.tscn`. Les tests instancient `main.tscn` directement.
- **Édition par des agents** : jamais de `sed`/regex/remplacement scripté en masse sur un fichier du jeu (un tel remplacement a déjà
  corrompu quatre fichiers : `g` devenu `a`, `(` devenu `P`). Utiliser des Edit ciblés, relire le passage juste avant, ne jamais réécrire
  un fichier entier d'après une copie ancienne.
- **Release** : joindre les exécutables **nus, sans zip**, sous les noms fixes `Desk404.exe` et `Desk404.x86_64` (le `.pck` est
  intégré, `embed_pck=true`). Les liens du README (`releases/latest/download/Desk404.exe`) en dépendent : ne jamais mettre la version
  dans le nom, ne pas remplacer par des zips. Le token GitHub est fourni par l'utilisateur pour l'envoi, jamais stocké.

## 2. Direction artistique
Tout est dessiné par code (`scripts/art/sketch.gd`), aucune image importée : **dessin au crayon désaturé**, ambiance bureaucratie
mélancolique de l'au-delà, humour noir et tendresse.
- Palette (constantes de `sketch.gd`) : INK, INK_SOFT, PAPER, PAPER_DARK, CREAM, WOOD*, GOLD, STONE, SAGE, DUST_BLUE, ACCENT, STAMP.
  Aplats désaturés (~30-45 %), **aucune couleur vive en dur**. ACCENT (violet ronéo) = sélection, boutons actifs, tampons, focus.
  STAMP (rouge passé) = alertes et tampon uniquement, avec parcimonie. Auras d'émotion : `ItemsData.EMOTIONS`.
- Polices : Special Elite (titres, tampons, étiquettes ; s'écrivent avec `Typewriter`), Patrick Hand (texte, nombres), Caveat
  (annotations). Texte via `Sketch.text/title/stamp`, jamais `ThemeDB.fallback_font`. Texte qui doit tenir dans un cadre :
  `Sketch.fit_size` / `Sketch.text_fit` (centre et réduit si trop large). Espaces insécables à l'affichage via `Typewriter.nbsp`
  (appelée par `Typewriter.wrap`).
- Dessin : `Sketch.shape/rrect/circle/line` : remplissage texturé (grain), contour en 3 passes tremblées déterministes, hachures
  d'ombre en cache, reflets de bord. Pas de dégradés décoratifs, pas d'ombres molles, pas de coins parfaitement droits sur les formulaires.
- Polygone rempli : jamais de points dupliqués consécutifs ni d'auto-intersection (échec de triangulation). Une très petite forme ne
  doit pas trembler plus que sa taille (borné dans `shape()`).
- Fantômes (`spirit_view.gd`) : corps symétriques, ourlet à festons réguliers, visages lisibles, flottement lent (1,2 rad/s, 5 px).
  Objets (`item_view.gd`) : 28 objets + 15 de dossier, silhouettes reconnaissables à petite taille, hachures homogènes (`_hatch`, `_arc_hatch`).
- Performance du rendu : `Sketch.detail` (2 haute / 1 moyenne / 0 basse, Réglages). Le décor fixe se dessine UNE fois (`DrawLayer`,
  `BakedLayer`). Redessiner seulement quand l'état change (cadences : comptoir dynamique 10 Hz au repos, fantôme 30 Hz, ambiance 15 Hz,
  atelier 30 Hz). Les objets du tapis sont cuits en texture en rendu logiciel. Objectif 60 FPS (`max_fps=60`).
- Son : 3 musiques lo-fi en boucle aléatoire avec fondu enchaîné ; `Audio.duck(true)` quand un écran plein est ouvert ; bus
  Master (limiteur) > Music (+ Ambience) / SFX (compresseur doux). Sons doux, graves, niveaux homogènes (≈ -21 à -26 dB RMS), pas
  d'aigus stridents. Anti-empilement : délai minimal et nombre de voix max par son (`MIN_GAP_BY`, `MAX_VOICES_BY`).
- Langue : français, ton sobre, phrases courtes, tutoiement. **Jamais d'abréviation EE / PN / TK dans l'interface** : écrire
  « Éclats d'Éther », « Poussière de nostalgie », « Tampons Karmiques ». Pas de parenthèse explicative après un nom de monnaie.

## 3. Règles du jeu
**Boucle** : une âme arrive au guichet, décrit son objet par indices (`ClueData`, 3 niveaux : vague, moyen, précis). Le joueur tient
« Avancer » (bouton rond, Espace ou flèche droite) pour faire défiler le tapis, clique l'objet décrit. Aucune marque ne doit
distinguer l'objet attendu. Bon objet : récompense en Éclats d'Éther. Mauvais objet : pénalité (récompense réduite, patience perdue).
Une âme qui s'impatiente ne rapporte que la moitié. Parfois l'objet rendu **se brise** (≈ 22 %) : il part à l'Atelier.

**Monnaies**
- Éclats d'Éther : monnaie courante, achète les étages et les améliorations du guichet (`EquipmentData`).
- Poussière de nostalgie : gagnée en réparant, achète les compétences (`SkillsData`) et sert de colle pendant la réparation.
- Tampons Karmiques : gagnés au prestige (Bureau du Directeur), +3 % de production chacun (`Game.TK_BONUS`).
- Sceaux (SE) : cycles cosmiques, après plusieurs prestiges.

**Étages** (production passive) : Guichet d'Accueil, Tri Magnétique, Atelier de Colle Astrale, Tubes Pneumatiques, Salle des Archives,
Bureau des Rêves Oubliés, Service des Amours Manquées, Bureau de la Direction. Chaque étage a un rôle propre :
- Tri Magnétique : retire des intrus du tapis (1 + 1 tous les 10 niveaux, plafonné à 25 % des intrus).
- Atelier : un stagiaire squelette par niveau (répare plus vite, plus de Poussière par réparation). Sans Atelier, un objet brisé est servi normalement.
- Tubes : délai entre deux âmes ×0,5. Archives : bonus d'intérêts composés (temps sans dépense). Amours : chaîne de bonnes réponses.

**Équipement du guichet** : moteur du tapis (vitesse), roulements, entraînement automatique, étiqueteuse, cornet acoustique (écoute auto
des indices), bras de saisie (attrape l'objet attendu, fiabilité croissante), tampon double face, encrier, cafetière, chat, et la
catégorie Atelier : colle à prise rapide, colle diluée, stagiaire assembleur (pose seul les fragments, attend d'avoir assez de Poussière).

**Atelier** : un seul travail à la fois. L'objet brisé a 3 à 5 fragments à glisser à leur place (ou au clavier). Une fois assemblé, la colle
agit : elle consomme de la Poussière de nostalgie (`repair_pn_rate`) ; si la Poussière manque, recollage au quart de vitesse sans
consommation. À la fin : gain de Poussière, buff de production (×2 pendant 20 s, ×3 pendant 30 s avec Catharsis). Indicateur « À RÉPARER »
sur le bouton Atelier tant qu'un objet attend.

**Dossiers Prioritaires** : 15 âmes spéciales (fragments de vie, émotion, bonus permanent). Le premier arrive 40 âmes après l'Atelier,
puis un garanti toutes les 140 âmes (plus une petite chance par âme). Cinq restaurés débloquent la branche cachée de compétences ;
les 15 restaurés ouvrent le coffre (fin). Après la fin : mode Directeur et cycles cosmiques.

**Prestige** (Bureau du Directeur, dès l'étage Direction acheté) : on perd Éclats d'Éther, étages et objet en cours de réparation ; on
garde Poussière, compétences, améliorations du guichet, dossiers ; on gagne des Tampons Karmiques. Le prestige vide l'Atelier
(`Game.job_cancelled`) et un nouveau fantôme arrive avec sa réplique.

**Premier fantôme** (`souls_served == 0`) : réplique d'accueil `BanterData.WELCOME` qui explique le jeu ; la consigne des 3 premières âmes
est dessinée par `counter.gd` (`_paint_guidance`).

## 4. Architecture
Autoloads : `Game` (état, économie, sauvegarde), `Audio`, `Narrator` (jalons `Game.fire(clé)` → notes de service), `SaveManager`.
Propriétaires de fichiers, API de `Game`, liste des stats autorisées (`prod_mult`, `reward_mult`, `repair_speed_mult`, `repair_cost_mult`,
`pn_gain_mult`, `tk_gain_mult`, `auto_assemble`, …) : `docs/CONTRAT.md`.
- Vues plein écran : `DossiersView`, `SkillTreeView`, `WorkshopView`, etc., `Control` de 832×612 (`Ui.VIEW_RECT`) dans un `Overlay`.
- Ressources : `BigNum` (mantisse + exposant), **jamais de `float`** pour une ressource.
- Sauvegarde JSON versionnée (`user://save.json`, `save_manager.gd`) ; tout nouveau champ a une valeur par défaut dans
  `Game.from_dict`, sinon les anciennes sauvegardes cassent.
- Données : `floors_data`, `equipment_data`, `skills_data`, `dossiers_data`, `items_data`, `clues_data`, `banter_data`, `souls_lore`,
  `memos_data`, `ending_data`, `flavor_data` (textes d'interface), `rules_data`.
- Accessibilité : mouvements réduits (`Access.reduced_motion`), navigation clavier (focus violet), Échap = fermer l'écran puis menu pause.

## 5. Formules de l'économie
Notation : n = niveau, N = nombre de niveaux possédés d'un étage, TK = Tampons Karmiques.
- **Coût d'un étage** : niveau n coûte `base_cost × COST_SCALE × cost_r^n` (`COST_SCALE = 1,5`). Un lot de k niveaux coûte ce montant ×
  `(r^k − 1)/(r − 1)`.

| Étage | base_cost | cost_r | base_prod (/s) |
|---|---|---|---|
| Guichet d'Accueil | 16 | 1,15 | 0,4 |
| Tri Magnétique | 160 | 1,17 | 3 |
| Atelier | 1 900 | 1,18 | 28 |
| Tubes | 26 000 | 1,18 | 250 |
| Archives | 440 000 | 1,19 | 2 200 |
| Rêves | 10 M | 1,19 | 19 000 |
| Amours | 250 M | 1,20 | 160 000 |
| Direction | 8,5 G | 1,20 | 1,4 M |

- **Production d'un étage** : `base_prod × N × 2^floor(N/25)`. **Production totale** : somme des étages × `extra_mult`, avec
  `extra_mult = (1 + 0,03×TK) × prod_mult × (1 + bonus Archives) × buff de réparation × (1 + all_floors_bonus × (étages possédés − 1))`.
  Bonus Archives = `min(1, secondes sans dépense / 60 × taux)`, taux = `compound_rate + 0,01 + 0,0025 × (niveau Archives − 1)` ; toute
  dépense (étage ou amélioration) remet le compteur à 0.
- **Récompense d'une âme servie** : `(2 × (1 + 0,03×TK) + 0,5 × production) × reward_mult × marché × (1 + 0,5 × chaîne) × combo × extra
  × (1 − pénalité)^erreurs` ; ×0,5 si l'âme s'est impatientée. `extra` = 1 (objet ordinaire), `1 + 0,5 × fragments` (objet réparé), ×2 de
  plus pour un dossier. Pénalité d'erreur : 20 % de base, −3 points par niveau d'assurance. Combo : jusqu'à `combo_max` (7 au plus), remis
  à 0 après une erreur ou 15 s sans âme. Chaîne plafonnée à `min(2 + floor(Amours/5), 8)`.
  `reward_mult` : tampon double ×1,06^n (n ≤ 8), chat ×1,05^n (n ≤ 3), Gratitude ×1,10^n (n ≤ 5), dossier 110 ×1,12.
- **Tapis** : `belt_count = min(12, 6 + floor(âmes/60))`. Vitesse max = `min(60 × 1,25^niveau moteur, min(165 + 55 × niveau bras, 420))` :
  le moteur au-delà du niveau 4 est sans effet tant que le bras ne suit pas. `arm_accuracy = min(0,97, 0,30 + 0,08 × bras + 0,04 × entraînement auto)`.
  Cornet : écoute auto après 4 / 2 / 0,6 s selon le niveau. `similar_ratio = 0,25 + 0,45 × min(1, âmes/400)`.
  Délai entre âmes : cafetière ×0,94^n × compétence Tubes ×0,8409^n × dossier 104 ×0,92 × 0,5 (étage Tubes), plancher 0,2 (`counter.gd`).
- **Réparation** : gain de Poussière = `fragments × (4 ordinaire | 8 dossier) × pn_gain_mult × (1 + 0,05 × niveau Atelier)`. Coût de colle =
  `min(fragments × (1 | 2) × repair_cost_mult, 50 % du gain)` (le gain est toujours ≥ 2× le coût). Durée =
  `max(3, 4 × fragments / ((1 + 0,35 × √niveau Atelier) × repair_speed_mult))` secondes. Fragments : 3 à 5. Net initial ≈ +12 Poussière
  par réparation ordinaire. Stagiaire assembleur : un fragment toutes les 12 / 7 / 3,5 s ; il ne démarre que si la Poussière couvre le coût total.
- **Coût d'une compétence** : `cost_base × cost_r^niveau` (Poussière).
- **Prestige** : `TK gagnés = floor((Éclats de la run / 1e6)^0,35 × tk_gain_mult)`. Cycle cosmique : `SE = floor(√(TK du cycle / 20))`.
- **Amélioration typique** (par niveau) : moteur ×1,25 vitesse, tampon double ×1,06, cafetière ×0,94 délai, colle rapide −20 % de durée,
  colle diluée −12 % de coût, courrier express / classement alphabétique ×1,10 production. Les valeurs exactes sont dans les fichiers de données.
- Réglages de difficulté : `FloorsData.COST_SCALE`, `cost_r` des étages, `Game.belt_count/belt_max_speed/similar_ratio`, `Counter.PATIENCE_TIME`
  (30 s), `Counter.WRONG_PENALTY` (0,12), `Game.MANUAL_PROD_SECONDS` (0,5), `Game.DOSSIER_PITY` (140), `Game.FIRST_DOSSIER_PITY` (40), `Game.TK_BONUS` (0,03).

## 6. Rythme visé et calibrage
Format : **histoire en 4-5 h** (petit jeu chill), puis mode Directeur et cycles cosmiques. Règles : freiner par objectifs, jamais par
délai ; récompenses marquantes à la main ; objectifs intermédiaires à taille humaine (des milliers trop haut, 50 trop bas).
Jalons du joueur virtuel optimal (`dev/econ_bot`, minutes ; un vrai joueur : ×1,4 à ×1,6) : 2e étage ≈ 10, Atelier ≈ 24, Tubes 40,
Archives 57, Rêves 80, Amours 115, Direction ≈ 173 (≈ 2 h 53), coffre ouvrable ≈ 176 (soit ≈ 4 h 15-4 h 40 pour un vrai joueur).
Les 15 dossiers sont limités par le nombre d'âmes servies (≈ 1 230 âmes), pas par les Éclats. Poussière cumulée : ≈ 1 400 à 1 h,
9 300 à 2 h, 28 000 à 3 h ; les branches 0 à 2 des compétences (≈ 40 000) se terminent vers 3 h 45, la branche cachée (150 000) sert aux cycles.
Prestige : le premier rapporte ≈ +90 TK ; les runs suivantes durent 11, 11, 10, 11, 13, 19, 29, 44 min. À relancer après tout changement
de coûts ou de récompenses : `econ_bot` (non recompilé depuis sa dernière mise à jour : une erreur de typage éventuelle est dans `_start_job` ou `_soul_period`).
Achats peu utiles connus : moteur niveaux 5-8 sans bras, chaise, fiches, cornet niveau 3, tasse (doublon d'Heures Sup),
Intérêts Composés pour un joueur actif, dossiers 102/106/107/112.

## 7. Narration
Bible : `docs/NARRATION.md` (ton, personnages, motifs, révélation, fins). Le temps n'est jamais chiffré dans les textes ; l'horloge
indique toujours 4h04. Mot du Directeur (dossier 404) : « Sa lampe est à vous, maintenant. Quelqu'un reprendra la ronde. Merci de veiller. »
Arthur arrive à 14h13 (voulu, motif 14h12). Prénoms interdits (spoiler) : Félicie. Fantômes de dossier : pools de répliques dédiés
(`BanterData.DOSSIER_*`), Léo n'a jamais de blague. Données : `dossiers_data`, `souls_lore` (fiches procédurales), `memos_data`
(notes de service ≤ 170 car., par déclencheur `Game.fire`, dont `equip_<id>` au premier achat d'un équipement), `ending_data`.

## 8. Pas encore fait / à vérifier
- Rien de la dernière série de modifications n'a été exécuté dans Godot : lancer `--import`, puis `looks_test`, `belt_test`, `flow_test`,
  `text_fit_test`, `narrative_test`, `frame_bench`, `econ_bot`, un par un. Vérifier à l'oreille les sons (`hover`, `whoosh`, rafales de clics).
- Équilibrage des étages 4-8, des compétences et des cycles cosmiques à confirmer en jeu.
- Animations propres par étage, version mobile, résolutions autres que 16:9.
- Sons `coin` et `plop2` chargés mais jamais joués.
