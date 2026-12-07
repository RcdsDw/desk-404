# Desk 404

Idle game chill (Godot 4.7, GDScript typé, 1280×720) : le Bureau des Objets Trouvés de l'Au-Delà. Le joueur est un stagiaire
au guichet 404 : des fantômes décrivent l'objet qu'ils ont perdu, il le retrouve sur un tapis roulant, restaure les objets brisés
à l'Atelier, ouvre des étages de bureaucratie qui produisent seuls, puis se réincarne (prestige).
Architecture et règles partagées : `docs/CONTRAT.md` (à lire avant toute contribution). Narration : `docs/NARRATION.md`.
Performance : `docs/PERF.md`. Accessibilité : `docs/ACCESSIBILITE.md`. Distribution : `docs/DISTRIBUTION.md`.

## 1. Lancer et vérifier
**Rien ne doit s'afficher sur l'écran de l'utilisateur pendant un test** (ses mots : « ne test pas sur mon pc ou en invisible ») : ni
fenêtre, ni son. Lancer le jeu en vrai seulement quand il le demande. Deux moyens de vérifier :
- Logique : `--headless --audio-driver Dummy`. Les erreurs de `_draw` remontent aussi en headless ; la mise en page se mesure
  (`text_fit_test`).
- Image : rendu invisible dans un écran virtuel privé, jamais celui de la session. Xvfb sans installation : `apt-get download xvfb`,
  `dpkg-deb -x xvfb_*.deb root` dans un dossier temporaire, puis, dans une commande à part et en arrière-plan,
  `LD_LIBRARY_PATH=root/usr/lib/x86_64-linux-gnu root/usr/bin/Xvfb :106 -screen 0 1280x720x24 -nolisten tcp` (ne jamais l'arrêter
  dans la commande qui le lance). Godot : `env -u WAYLAND_DISPLAY -u XDG_SESSION_TYPE XDG_RUNTIME_DIR=<dossier privé vide>
  DISPLAY=:106 godot --path <copie> --display-driver x11 --rendering-driver opengl3 --audio-driver Dummy res://dev/<scène>.tscn`.
  Regarder les PNG produits. **Garde-fous** (une fenêtre s'est ouverte chez l'utilisateur le 7 déc. 2026) : Xvfb n'est pas dans le
  PATH, l'appeler par son chemin complet ; ne lancer Godot que si `/tmp/.X11-unix/X106` existe ; `XDG_RUNTIME_DIR` privé, sinon
  Godot se rabat sur le Wayland de la session (libwayland trouve `wayland-0` même sans `WAYLAND_DISPLAY`).
- Binaire Godot : `~/Téléchargements/Godot_v4.7.2-stable_linux.x86_64` sur la machine Linux d'origine (pas dans le PATH). Sur le
  PC Windows de l'utilisateur, aucun binaire n'a été trouvé : sans Godot, on ne peut que relire le code (rien n'est vérifié à l'exécution).
- Importer (cache des `class_name`, obligatoire après avoir ajouté un fichier, un `.wav` ou une scène) : `godot --headless --path . --import`
- Lancer en headless : `godot --headless --path . --quit-after 300`
- Tests : `stdbuf -oL godot --headless --path . res://dev/<nom>.tscn > log` (sortie bufferisée sinon). Les scènes de dev ne
  tournent PAS avec `-s` (les autoloads ne sont pas prêts). Les lancer UN PAR UN, sans autre Godot en parallèle (sinon plantage
  « corrupted size / double free » à cause du cache `.godot/` partagé). Plusieurs agents en même temps : chacun teste sur sa copie
  privée (`rsync -a --exclude .git --exclude .godot --exclude build --exclude dev/styles <dépôt>/ <copie>/`, puis `--import` dans la copie).
- `dev/` (outils de développement, pas du jeu) : `flow_test` (boucle complète : atelier, dossier, prestige, compétence, sauvegarde),
  `narrative_test` (coffre, fins, cycles, règles, sauvegarde, tous les écrans), `text_fit_test` (textes vs cadres, bulles, contrôles UI,
  espaces insécables), `belt_test` (composition du tapis, aucune fuite sur l'objet attendu, bouton, moteur, oreille, bras),
  `clues_test` (indices : variantes, nom jamais cité, aucune phrase partagée ; `belt_test` vérifie aussi que deux objets
  `ItemsData.CONFUSABLE` ne se retrouvent jamais ensemble sur le tapis : toute nouvelle paire d'objets au vocabulaire proche s'y ajoute),
  `looks_test` (dessine toutes les icônes et silhouettes : détecte les échecs de triangulation), `perf_test`, `frame_bench`
  (chronomètre les `_draw` critiques), `audio_test`, `econ_bot` (joueur virtuel optimal, voir §6).
  `story_test` (récit obligatoire des fantômes de dossier : « ? », gel du rythme, un clic par phrase, mémoire, longueur des récits),
  `list_reveal_test` (une ligne qui apparaît dans l'Immeuble ou les Améliorations ne fait pas sursauter la liste),
  `workshop_test` (Atelier : l'image de l'objet brisé n'est figée qu'après des images réellement dessinées), `menu_test`
  (emplacements de sauvegarde, écran titre, pause, récapitulatif), `ui_test` (Améliorations, curiosités, chat, réglages),
  `a11y_test` (contrastes, tailles, chevauchements, daltonisme), `perf_bench` (coût et nombre de tracés de chaque `_draw`).
  `smoke`, `souls`, `shots` et les bancs `fps_*` ouvrent une fenêtre : sous écran virtuel uniquement, ou sur demande explicite.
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
**Style « V3 »** (validé par l'utilisateur le 7 déc. 2026 : « c'est magnifique aussi bien les fantomes que les objets que le
décor »). Âmes, objets, stagiaires squelettes, décor du sous-sol et écrans d'accueil et de pause sont des **images** peintes façon
gouache : sources Python dans `dev/styles/v3_src/` (règles et palette : `dev/styles/DESCRIPTIFS_V3.md`), exportées dans `art/`
(`export_fantomes.py`, `export_objets.py`, `export_squelettes.py`, `export_decor.py`, `ecrans.py`), mipmaps activés par défaut à
l'import. Après un export : `--import`, sinon les nouvelles images sont invisibles. L'interface est dessinée par code avec la palette
V3 de `sketch.gd` : trait propre, ombre violette douce. Ton des textes : humour et une touche de chaleur, jamais triste (§7).
- Palette (constantes de `sketch.gd`) : INK, INK_SOFT, PAPER, PAPER_DARK, CREAM, WOOD*, GOLD, STONE, SAGE, DUST_BLUE, ACCENT, STAMP.
  Couleurs à peine pastel, **aucune couleur vive en dur**. ACCENT (violet) = sélection, boutons actifs, tampons, focus.
  STAMP (rouge passé) = alertes et tampon uniquement, avec parcimonie. Auras d'émotion : `ItemsData.EMOTIONS`. Texte : couleurs
  `Access.ink_col / soft_col / alert_col / accent_col` (contraste élevé compris).
- Polices : Special Elite (titres, tampons, étiquettes ; s'écrivent avec `Typewriter`), Patrick Hand (texte, nombres), Caveat
  (annotations). Texte via `Sketch.text/title/stamp`, jamais `ThemeDB.fallback_font`. Texte qui doit tenir dans un cadre :
  `Sketch.fit_size` / `Sketch.text_fit` (centre et réduit si trop large). Espaces insécables à l'affichage via `Typewriter.nbsp`
  (appelée par `Typewriter.wrap`).
- Dessin de l'interface : `Sketch.shape/rrect/circle/line` : remplissage texturé (grain), trait propre, ombre violette douce.
- Polygone rempli : jamais de points dupliqués consécutifs ni d'auto-intersection (échec de triangulation).
- Âmes (`spirit_view.gd`) : 75 personnages dessinés (60 ordinaires, 15 par émotion, et un par dossier 100..114), deux images
  chacun (yeux de base, état « alt ») dans `art/fantomes/`, répertoire `scripts/art/spirit_roster.gd` ; tout bouge par
  transformations de nœuds (lévitation, clignement, rebond d'une syllabe) ; au guichet, les âmes trop larges sont affichées plus
  petites autour de leurs pieds (`DecorData.SOUL_SCALE`). Objets (`item_view.gd`) : 60 objets + 15 de dossier, une image par état
  (`art/objets/` : posé et brisé en 256 px, grand en 512 px pour l'Atelier). Stagiaires squelettes : `art/atelier/`,
  `intern_art.gd`, `intern_roster.gd`.
- Décor (`background.gd`, `counter.gd`, `ambient_fx.gd`) : le sous-sol en images (`art/decor/`, `scripts/art/decor_data.gd`
  généré par `export_decor.py`), **dans la disposition de la planche validée** (fenêtre, horloge et chat noir à gauche dans le
  carré de soleil, affiche « Perdu ? », classeurs et plante à droite, âme sous la lampe ; l'utilisateur a refusé une version
  inversée). Cycle jour/nuit de 12 minutes vu par la fenêtre (ciels, nuages, soleil couchant, lune, étoiles), la pièce teintée par
  `modulate` (aucun voile plein écran). La lampe du guichet ne s'éteint jamais (elle se balance au clic) ; le chat dort sur
  l'horloge arrêtée à 4h04 et respire ; un seul chat dans le décor (l'amélioration « chat » permet de le caresser).
- Performance du rendu : `Sketch.detail` (2 haute / 1 moyenne / 0 basse, Réglages). Redessiner seulement quand l'état change
  (cadences : comptoir dynamique 10 Hz au repos, ambiance 15 Hz, atelier 30 Hz). Objectif 60 FPS (`max_fps=60`).
- Son : 3 musiques lo-fi en boucle aléatoire avec fondu enchaîné ; `Audio.duck(true)` quand un écran plein est ouvert ; bus
  Master (limiteur) > Music (+ Ambience) / SFX (compresseur doux). Sons doux, graves, niveaux homogènes (≈ -21 à -26 dB RMS), pas
  d'aigus stridents. Anti-empilement : délai minimal et nombre de voix max par son (`MIN_GAP_BY`, `MAX_VOICES_BY`).
- Langue : français, phrases courtes, tutoiement ; ton : humour et une touche de chaleur (charte au §7). **Jamais d'abréviation
  EE / PN / TK / SE dans l'interface.**
- Règles fixées par l'utilisateur, chacune après une version refusée : aucune phrase d'aide qui sonne « IA » ; aucun nom de touche
  dans l'interface (les touches sont listées dans Réglages → Touches, non modifiables) ; pas de plaque blanche derrière un texte (un
  léger liseré clair autour des lettres à la place) ; fantômes variés en taille, tête et couleur, avec du charme, l'air fantomatique,
  chapeaux mous bien posés, jamais pointus ni droits ; couleurs à peine pastel ; décor avec perspective, sans rideaux ni banderole de
  fête ; objets reconnaissables au premier coup d'œil ; 60 images par seconde au moins.
- Monnaies : un **montant** ou un libellé d'interface s'écrit avec l'**icône** de la monnaie (`scripts/art/currency_icons.gd`), pas
  avec son nom. Jetons `{ee}` `{pn}` `{tk}` `{se}` dans un texte passé à `CurrencyIcons.text/text_fit/para`, icône avant le montant
  (« `{ee} 12` », « `{tk} +5` ») ; largeurs avec `CurrencyIcons.width/fit_size/wrap_lines`, jamais `Sketch.fit_size` sur un texte à
  jetons. Le nom complet (« Éclats d'Éther », « Poussière de nostalgie », « Tampons Karmiques », « Sceaux d'Éternité ») reste écrit
  dans les textes narratifs (mots de service, descriptions, bulles) et dans les phrases d'explication, où l'icône suit le nom à sa
  première mention sur l'écran ; partout ailleurs il s'affiche au survol (`CurrencyIcons.tooltip_at` dans `_get_tooltip` ; bandeau de
  la scène principale : `scripts/ui/hud.gd`, « icône + total » puis « +X /s »). Quatre icônes distinctes par la forme (éclat, tas de
  poussière, tampon, sceau), jamais sous 16 px. Pas de parenthèse explicative après un nom de monnaie.

## 3. Règles du jeu
**Boucle** : une âme arrive au guichet, décrit son objet par indices (`ClueData`, 3 niveaux : vague, moyen, précis). Le joueur tient
le bouton rond (ou Espace, ou flèche droite ; aucun mot écrit dessus ni dessous) pour faire défiler le tapis, clique l'objet
décrit. Pas de consigne écrite : la bulle de la toute première âme explique le guichet (`BanterData.WELCOME`). Aucune marque ne doit
distinguer l'objet attendu. Bon objet : récompense en Éclats d'Éther. Mauvais objet : pénalité (récompense réduite, patience perdue).
Une âme qui s'impatiente ne rapporte que la moitié. Parfois l'objet rendu **se brise** (≈ 22 %) : il part à l'Atelier.
**Aucun gain hors ligne** (décision de l'utilisateur : « c'est un jeu qu'on doit jouer ») : le bureau ne rapporte que lorsque le jeu
tourne. `SaveManager.away_seconds` ne sert qu'à la note de retour (`idle_return`), qui constate l'absence sans rien offrir.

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
À sa première venue, le fantôme d'un dossier raconte son histoire avant qu'on cherche son objet : un « ? » rouge au-dessus de la tête
(`SpiritView.story_mark`), état `Counter.State.STORY`, trois bulles (`telling`), un clic sur lui ou sur sa bulle par phrase. Tant qu'il
n'a pas fini, rien ne s'use (patience, rythme, bonus de restauration : `Game.story_reading`) et l'automatisation ne le sert pas : il attend.
Une histoire entendue n'est jamais rejouée (`Game.stories_heard`, sauvegardé, conservé au prestige).

**Prestige** (Bureau du Directeur, dès l'étage Direction acheté) : on perd Éclats d'Éther, étages et objet en cours de réparation ; on
garde Poussière, compétences, améliorations du guichet, dossiers ; on gagne des Tampons Karmiques. Le prestige vide l'Atelier
(`Game.job_cancelled`) et un nouveau fantôme arrive avec sa réplique.

**Premier fantôme** (`souls_served == 0`) : réplique d'accueil `BanterData.WELCOME` qui explique le guichet. Aucune consigne écrite à
l'écran ni étiquette sous le bouton rond : l'utilisateur les a fait retirer deux fois (4 et 7 déc. 2026), ne pas les remettre.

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
  `reward_mult` : tampon double ×1,06^n (n ≤ 8), chat ×1,05^n (n ≤ 3), Gratitude ×1,10^n (n ≤ 5), Heures Supplémentaires ×1,02^n
  (n ≤ 20), dossier 110 ×1,12.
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
  colle diluée −12 % de coût, courrier express / classement alphabétique ×1,10 production, tasse fumante ×1,04 production (n ≤ 4),
  dossier 114 ×1,10 production. Les valeurs exactes sont dans les fichiers de données.
- Réglages de difficulté : `FloorsData.COST_SCALE`, `cost_r` des étages, `Game.belt_count/belt_max_speed/similar_ratio`, `Counter.PATIENCE_TIME`
  (30 s), `Counter.WRONG_PENALTY` (0,12), `Game.MANUAL_PROD_SECONDS` (0,5), `Game.DOSSIER_PITY` (140), `Game.FIRST_DOSSIER_PITY` (40), `Game.TK_BONUS` (0,03).

## 6. Rythme visé et calibrage
Format : **histoire en 4-5 h** (petit jeu chill), puis mode Directeur et cycles cosmiques. Règles : freiner par objectifs, jamais par
délai ; récompenses marquantes à la main ; objectifs intermédiaires à taille humaine (des milliers trop haut, 50 trop bas).
Jalons du joueur virtuel optimal (`dev/econ_bot`, minutes ; un vrai joueur : ×1,4 à ×1,6), mesurés le 7 déc. 2026 après le retrait
des gains hors ligne : 2e étage ≈ 10, Atelier ≈ 24, Tubes 35, Archives 51, Rêves 70, Amours 98, Direction ≈ 139, coffre ouvrable ≈ 142
(2 h 22, soit ≈ 3 h 20-3 h 50 pour un vrai joueur : sous les 4-5 h visées, **durée acceptée telle quelle par l'utilisateur le 7 déc.
2026** : ne pas rallonger sans sa demande). La version précédente (v0.1.7) donnait 10, 25, 40, 56,
76, 109, 148 ; les anciens chiffres de ce fichier (Direction ≈ 173) dataient d'un bot plus ancien. Pour rallonger : `FloorsData.COST_SCALE`.
Le coffre est limité par le 15e dossier (nombre d'âmes servies, ≈ 1 230), l'étage Direction arrivant juste avant.
Non remesuré depuis l'ancien calibrage : Poussière cumulée (≈ 1 400 à 1 h, 9 300 à 2 h, 28 000 à 3 h ; branches 0 à 2 des compétences
≈ 40 000, branche cachée 150 000 pour les cycles) et prestige (le premier ≈ +90 TK ; runs suivantes de 11, 11, 10, 11, 13, 19, 29, 44 min).
À relancer après tout changement de coûts ou de récompenses : `econ_bot` (sur une copie privée).
Achats peu utiles connus : moteur niveaux 5-8 sans bras, chaise, fiches, cornet niveau 3, Intérêts Composés pour un joueur actif,
dossiers 102/106/107/112.

## 7. Narration
Bible : `docs/NARRATION.md` (ton, personnages, motifs, révélation, fins). Le temps n'est jamais chiffré dans les textes ; l'horloge
indique toujours 4h04. Mot que Félix a laissé pour son remplaçant (dossier 404, `dossiers_data.gd` fait foi) : « Sa lampe est à vous,
maintenant. Quelqu'un reprendra la ronde. Merci de veiller. »
Arthur arrive à 14h13 (voulu, motif 14h12). Prénoms interdits (spoiler) : Félicie. Fantômes de dossier : pools de répliques dédiés
(`BanterData.DOSSIER_*`). Aucune âme d'enfant : Léo est un très vieux monsieur revenu à ses neuf ans. `telling` : son récit au guichet,
à la première personne (3 phrases ≤ 165 car.) ; `story` : la fiche à la troisième personne (écran Dossiers). Données : `dossiers_data`,
`souls_lore` (fiches procédurales), `souls_personas` (les 60 personnages dessinés), `memos_data` (notes de service ≤ 170 car., par
déclencheur `Game.fire`, dont `equip_<id>` au premier achat d'un équipement), `ending_data`.

**Charte de ton** (décision de l'utilisateur, 7 déc. 2026 : « un bon ton d'humour et une touche de chaleur, il faut qu'on s'amuse de
lire tout ça ») :
1. On s'amuse à lire : chaque texte fait sourire et laisse une petite chaleur. Rien de triste, lugubre, solennel ni moralisateur. Une
   ligne qui serre la gorge se réécrit pour qu'on soit content pour le personnage.
2. Registre : comédie de bureau dans l'au-delà. Administration absurde (tampons, formulaires, quotas, circulaires), collègues qui sont
   des personnages ; les morts racontent leur fin comme une anecdote de repas de famille dont ils rient les premiers.
3. Mort toujours légère : cause bête et cocasse, sans douleur, sans maladie réelle, sans accident de la route, sans violence, sans
   enfant, sans suicide. Les animaux n'ont pas de cause de décès mais une « plus belle bêtise ».
4. La chaleur passe par un détail concret (une habitude, une manie, un objet), jamais par un adjectif d'émotion. Le personnel du
   bureau s'aime bien, sous les notes de service.
5. Quatre émotions : Joie, Regret, Fierté, Espoir. « Regret » est un petit regret comique, jamais un chagrin.
6. Phrases courtes, concrètes, au présent ; le joueur est tutoyé. Une bonne chute vaut mieux que trois calembours. Jamais
   d'explication de la blague, de question rhétorique, de formule creuse ou « poétique », de triade, de points d'exclamation en série.
7. Le chat noir qui dort sur l'horloge : toujours paisible, en vedette, jamais une blague à ses dépens ; aucun mot, nulle part dans le
   jeu, sur la mort d'un chat ou d'un animal de compagnie ; aucun texte ajouté à son sujet sans l'accord de l'utilisateur. Ses
   répliques au clic restent rares, douces et drôles.
8. Explications (consignes, descriptions d'achat) : ce que ça fait, en peu de mots, chiffre compris, dans la voix du bureau, avec un
   sourire. Pas de touche du clavier, pas de parenthèse d'aide, montants avec les icônes de monnaie (§2).
9. Ne changent pas sans l'accord de l'utilisateur : la trame, les noms arrêtés, les secrets à ne pas révéler avant le coffre
   (`docs/NARRATION.md` §9), l'horloge à 4h04, le temps jamais chiffré.

## 8. Pas encore fait / à vérifier
**Chantier V3 terminé le 7 déc. 2026, publié en v0.2.0** (la v0.1.7 n'avait jamais été publiée). Vérifié ce jour-là sur une copie fraîche :
`--import` sans erreur ; les 20 tests headless passent sans erreur de script (`flow_test`, `narrative_test`, `text_fit_test`, `belt_test`,
`clues_test`, `looks_test`, `story_test`, `list_reveal_test`, `workshop_test`, `menu_test`, `ui_test`, `a11y_test`, `personas_test`,
`spirit_test`, `interns_test`, `voice_test`, `audio_test`, `perf_test`, `frame_bench`, `perf_bench`), 0 problème partout où le test
les compte ; export Linux : les 430 images d'`art/` sont dans le paquet et la scène de jeu s'y charge sans erreur.
Tout `dev/styles/` est hors git (`.git/info/exclude`) : **les sources Python des dessins (`dev/styles/v3_src/`) ne sont pas
versionnées**, à versionner au prochain commit (sans les planches). Brouillons et sauvegarde d'avant V3 : `dev/styles/reprise/`.
- **Décisions de l'utilisateur (7 déc. 2026)** : Félix meurt en voulant attraper un papillon, sans voir le fossé, et tombe dans un
  ravin ; secret du Directeur d'origine (il a gardé exprès le mot de Félicie pour garder un successeur, et l'avoue) ; fin « porte »
  heureuse pour tous, fin « Directeur » douce-amère (Félix ne reverra pas Félicie avant la relève) ; les deux mentions du chat dans
  `ending_data.gd` (scène 14h12, ligne du générique) sont gardées, rien d'autre sur lui ; durée de jeu acceptée.
- **Intégré en attendant l'avis de l'utilisateur** (à défaire s'il refuse) :
  - Histoire : papillon de nuit (4h04, porte de service, terrain vague ; Félix l'attrape intact et le relâche, « Rapport : client
    raccompagné », jusqu'au générique) ; le mot de Félicie dort dans le tube 7 que Quint a déclaré hors service (tampon RETARD EXCUSÉ
    « en réparation ») ; scène 2 au passif pour que le premier « je » de Quint soit celui de l'aveu ; pas de jeudi avec Félicie dans la
    fin « Directeur » (son P.-S. l'explique).
  - Textes : retirées, les 5 répliques du chat de l'horloge qui plaisantaient sur sa mort (règle 7) et les « mon chat » des âmes ; la
    « lampe verte » est devenue la lampe du guichet (la suspension brique du décor) ; le chat roux des âmes ordinaires est gardé.
  - Décor : la lampe ne s'éteint jamais et se balance au clic ; 13 âmes larges affichées plus petites au guichet
    (`DecorData.SOUL_SCALE`, jauge de patience à taille fixe) ; fiche d'âme en (18, 238), sous le chat noir.
  - Chat de bureau tigré retiré (« ça fait deux chats, j'aime pas trop ») : l'amélioration « chat » devient « Permis de caresser »
    (caresser le chat noir de l'horloge : ronron, il se tasse sans se réveiller, aucun texte). Textes sobres, en attente de son avis.
- **Tapis et bureau** : l'utilisateur a d'abord jugé le tapis « moche » et le bureau « un peu vide », puis a gardé les deux tels quels
  (7 déc. 2026 : « laisse-le comme il est », « abandonne le tapis »). La modification du tapis, prête à reprendre, est détaillée dans
  `docs/TAPIS-A-FAIRE.txt`. À proposer plus tard : retirer le petit chat brun qui
  traverse l'écran au mot « chat » (un deuxième chat, caché).
- **Restes connus** :
  - La bulle de l'âme (x 532..756) couvre l'affiche « Perdu ? » quand l'âme parle ; les rangées 2 et 3 du HUD (y 78..126) passent
    devant le haut de la fenêtre et, avec l'état de la colle, devant la tête du chat ; la plante de bureau achetée (84, 427) est sous
    la fiche pendant les visites. `PERF.md` (section Décor) et `DESCRIPTIFS_V3.md` parlent encore du soupirail et du chat de bureau.
  - Première apparition d'un objet : image chargée d'un coup (+24 à 31 ms sur quelques images en rendu logiciel) ; préchargement en
    arrière-plan à envisager (images « posé » ≈ 26 Mo).
  - Rythme des âmes inchangé : en fin de partie, la bulle est coupée quand l'âme suivante entre. Mesuré : attendre la lecture coûte
    43 % d'âmes, un sursis de 1,5 s au plus en coûte 18 %.
  - Une bulle de 4 lignes ou plus passe devant le bas de certaines âmes (queue du renard), comme avant ; la queue de la bulle touche
    les notes de Tobias (d112) ; le mot de service cache l'affiche et le bord de la lampe quand il descend.
  - Curiosités proposées, non codées : papillon de nuit autour de la lampe, un vrai jeudi, sept clics sur les tubes.
  - Écouter les voix en vrai.
- Équilibrage des étages 4-8, des compétences et des cycles cosmiques à confirmer en jeu.
- Animations propres par étage, version mobile, résolutions autres que 16:9.
- Sons `coin` et `plop2` chargés mais jamais joués.
