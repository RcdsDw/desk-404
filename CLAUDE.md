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
- Binaire Godot : `~/Téléchargements/Godot_v4.7.2-stable_linux.x86_64` sur la machine Linux d'origine (pas dans le PATH).
  **Sur le PC Windows de l'utilisateur (depuis le 11 déc. 2026)**, tout passe par WSL (Ubuntu 22.04, sans
  sudo) : Godot Linux `~/godot/Godot_v4.7.2-stable_linux.x86_64`, modèles d'export 4.7.2 installés. Racine privée `~/xroot`
  (Xvfb, Mesa, librsvg, Pillow : `source ~/xroot/xenv.sh`). `~/d404/d404.sh sync <copie> [source]` (copie privée
  `~/d404/<copie>` + import), `test <copie> <scène>`, `suite <copie> [scènes]` (sans scène : la suite complète) ; il imprime
  `code / problèmes / échecs / erreurs` (regarder aussi la colonne erreurs : `problèmes=0` peut cacher une erreur de script).
  Captures : `~/d404/xrun.sh <n° d'écran> <commande>` (Xvfb dans des espaces de noms privés, l'écran de l'utilisateur caché).
  Sources de ces outils : `%USERPROFILE%\desk404-wt\outils\`. Depuis PowerShell, écrire la commande WSL dans un `.sh` et lancer
  `wsl.exe -d Ubuntu -- bash /mnt/c/…/x.sh` (les guillemets et `$` passent mal). Un Godot Windows
  (`desk404-wt\outils\godot-win\`) ne sert qu'aux lancements demandés par l'utilisateur (mesure de fluidité).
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
  `story_test` (récit obligatoire des fantômes de dossier : « ? », gel du rythme, un clic par phrase, mémoire, longueur des récits,
  récit replié),
  `list_reveal_test` (une ligne qui apparaît dans l'Immeuble ou les Améliorations ne fait pas sursauter la liste),
  `workshop_test` (Atelier : l'image de l'objet brisé n'est figée qu'après des images réellement dessinées), `menu_test`
  (emplacements de sauvegarde, écran titre, pause, récapitulatif), `ui_test` (Améliorations, curiosités, chat, réglages),
  `a11y_test` (contrastes, tailles, chevauchements, daltonisme), `perf_bench` (coût et nombre de tracés de chaque `_draw`).
  Tests des boosts (8 déc. 2026), un par mécanique : `capsule_test`, `formulaire_test`, `nuit_test`, `registre_test`,
  `mains_douces_test`, `recyclage_test`, `archives_test`, `affinite_test`, `bourse_test`, `salle_attente_test`, `verrou_test`
  (compétences verrouillées sans leur étage), `migration_test` (sauvegarde v0.2.0 → version 2, remboursements), `dossiers_bonus_test`,
  `equipement_test`. Tests du 9 déc. 2026 : `guichet_test` (rythme entre deux âmes, jauge de la poire, colère, mots en rouge,
  légendes des tampons), `pince_test` (les points de prise, la prise sans arrêt du tapis, les ratés, l'envol, 160 prises),
  `papillon_test`, `chat_test` (toilette, caresse),
  `minijeux_test` (formulaires, fiche égarée), `economie_test` (prime de la main, plus de murs, veilleur, âmes de nuit).
  Test du 10 déc. 2026 : `craie_test` (le tableau de la Bourse s'efface et se réécrit à la craie, le clic n'attend pas).
  Tests des prototypes du 10 déc. 2026 : `etages_marques_test`, `entree_test` (la porte des âmes depuis le 11 déc.), puis
  `stagiaires_test` et `recus_test`, rangés dans `dev/`.
  Tests du 11 déc. 2026 : `directeur_test` (commandes du Directeur, chemise du prochain dossier ; bot `directeur_bot`),
  `reparation_main_test` (prime de la réparation à la main, badge, objet brisé sur le bureau), `papier_test` (la colonne
  registre agrafé : aucun tampon d'état, CLASSÉ, le cercle qui se trace ; tous les tampons du
  jeu au rouge des tampons), `tapis_rythme_test` (10 min de jeu à vitesse max en ≈ 80 s : aucun à-coup de plus de 22 px/s
  d'une image à l'autre), `commande_place_test` (le bon et la carte au coin du guichet x 0..170 : ce qui est peint reste
  dans la zone, les punaises dans le bois et sur leur papier, la fiche d'âme la plus haute ne touche ni le bon ni la carte,
  les écarts entre les textes, le trajet des deux primes, l'arrivée image par image, la teinte de nuit relevée, mouvements
  réduits) ; `recus_test` vérifie aussi les marges des reçus (`_room_margins` : 13 px à l'encreur peint, 8 px au bord de
  devant, 4 px au chat qui dort sur le guichet, la case pointillée sur le reçu) et le gros tampon (`_desk_stamp` :
  invitation sans redessin, saut, retour, mouvements réduits) ; `capsule_test` réécrit, `economie_test`
  (paliers, banc), `pince_test` §8 bis (image très longue) et §11 (étiqueteuse ; §11 bis, l'étiquette pendue : noms court
  et long, glissade, raté dans le vide, dons à la main, nuit, mouvements réduits, essai éteint, les 75 objets au plus fort
  du balancement). Outil de mesure : `commandes_rythme` (âmes servies par minute, main et guichet automatique).
  Test de la bande-annonce (11 déc. 2026) : `trailer_test` (elle passe avant une nouvelle partie et jamais au chargement, se
  termine seule en 10 à 15 s, se passe d'un clic, d'une touche ou de « Passer », et ne laisse rien : même état du jeu qu'une
  nouvelle partie sans elle, aucun fichier écrit, décor inchangé).
  Test de la fluidité (11 déc. 2026) : `fluidite_test` (à la création de la scène du jeu, toutes les images que le bureau
  dessinera sont chargées : stagiaires, paliers des marques, décor, battant de la porte, tableau de la Bourse ; vingt
  secondes au pire, de jour puis de nuit, sans rien charger ; un onglet rhabillé en un seul changement de thème ; le
  préchargement des objets éteint en headless).
  Sons et confettis (11 déc. 2026) : `audio_test` vérifie aussi les sons d'interface (chargés au lancement, bus et curseur
  des effets, chaque geste joue le sien) ; `confettis_test` (une première trouvaille lance une gerbe au point trouvé, avec
  son son, qui reste près du point et se libère en 1,5 s ; rien pour une curiosité déjà trouvée ; Konami : les fantômes et
  la gerbe ; mouvement réduit : confettis posés, immobiles, pas redessinés ; palette adoucie). Film des confettis :
  `dev/captures/confettis_film` (hors dépôt, sous écran virtuel avec `--write-movie … --fixed-fps 30`).
  Tests du 12 déc. 2026 : `registre_repli_test` (montage, joueur neuf, geste de jeu, glissement sans redessin, bande
  1232..1280, `corner_shown`, retours par le bord, la languette, un clic, le focus, un raccourci et un écran plein,
  blocages par la souris, un achat tenu, une infobulle, le clavier et la pause, réglage enregistré et relu, mouvements
  réduits, alertes et nuit, sons sans empilement, bande-annonce ; `audio_test` vérifie aussi `registre_replie` et
  `registre_ouvre`) ; `coin_test` (la table des 8 décos du coin, hors de x < 880 et de la bande de la languette ; la trappe
  des réserves ; rien de cliquable ; la pose coin caché ou visible, `wait_for_view`, les tubes liés, mouvements réduits ;
  réincarnation, sauvegarde et rechargement). `fluidite_test` vérifie aussi les images des décos du coin et passe le pire
  cas registre replié. `a11y_test` vérifie qu'un réglage d'affichage (plein écran, qualité) garde le contraste élevé et
  les mouvements réduits dans `display.cfg` ; il mesure le bon, la carte et les reçus sur les pixels mêmes des images
  peintes (`painted_px`) : titre, consigne et compte, EXAUCÉE (seul sur le papier), « Validé » (sur son liseré), la case
  pointillée (3:1), de jour, de nuit, en contraste élevé. Captures sous écran virtuel seulement : `dev/captures/coin_captures`
  (`-- <dossier>` ; elle ne cache plus la colonne depuis le repli), `coin_guichet_shots` (`out=`, `hc=1`, `reduit=1`,
  `moments=jour,nuit`), `rosa_shots` (`out=`, `hc=1`, `moments=`), `etiquette_film` (`--fixed-fps 30`,
  `cas=prise|glisse|vide|main id= phase= x= pendue=0 rm=1`), `papiers_shots` (`out=`, `cas=etats,recus,invite,coup`,
  `hc=1`, `reduit=1`, `moments=jour,nuit`, `images=18`, `propre=<dossier>` : un fond de plateau de remplacement, pour les
  captures seulement).
  Tests du 12 déc. 2026 après-midi (retours de jeu sur la v0.7.0) : `sortie_test` (la porte de sortie au repos ; la sortie
  registre replié et ouvert ; deux âmes à la suite ; registre replié ou rouvert en pleine sortie ; fantôme sur le banc
  servi par la pince ; nuit ; mouvements réduits ; autres styles d'entrée ; bande-annonce) ; `tapis_replie_test` (registre
  replié : le tapis plein jusqu'au rideau de la trappe, en direct et à la composition ; registre ouvert inchangé, même
  attente ; la pince sous des replis répétés, image par image ; mouvements réduits ; pause ; clic sur un objet découvert) ;
  `decor_progressif_test` (la pièce qui se remplit en cours de partie : la table, une partie qui commence presque vide,
  les équipes et leur ordre, les meubles qui attendent leur meuble, rien pendant un mini-jeu, mouvements réduits,
  réincarnation, sauvegarde et ancienne sauvegarde, curiosités, le coin) ; `dessins_test` (garde-fou des images : aucun
  voile semi-transparent dans une forme, aucun jour enfermé dans un meuble ; sa liste `MEUBLES` et ses permissions sont
  celles de `dev/styles/v3_src/revue_images.py` : les tenir ensemble, et y ajouter tout nouveau meuble ; `python3
  revue_images.py --verifier [--planches]` lance la revue). `fluidite_test` compte aussi les images d'`ExitDoor`. Mesures :
  `dev/decor_rythme.tscn` (arrivées des pièces du décor au bot, pas un test), `dev/captures/trappe/attente` (headless,
  `--fixed-fps 60 -- <ouvert|replie> <âmes servies> <âmes mesurées>`). Captures sous écran virtuel : `dev/captures/
  bulles_shots` (bulles, bouton Menu, languette, Tiroirs ; `quoi=liste` : l'onglet Améliorations entier, une prise par
  fenêtre de défilement, `phases=jour,nuit,contraste` ; `survol_y=`), `sortie_captures` (`--fixed-fps 30`, `out=`,
  `nu=<coin nu 2560×1440>`, `cas=jour,nuit,ouvert,banc`, `film=<cas>`, `gros=1`), `trappe/repli_shots` (`-- <dossier>
  <préfixe> [étages]`), `trappe/pince_shots`, `trappe/coin_pose_shots` (`-- <dossier> [préfixe]`), `decor_captures`
  (modes `temps`, `sansbulle`, `guichet`, `pose`, `coin`).
  La suite complète compte 59 scènes, à lancer une par une sur une copie privée (`d404.sh suite <copie>`).
  Banc `porte_mesure` (headless, ≈ 2 min 30 par réglage) : départ de l'âme servie, entrée de la suivante et âmes par minute,
  à la main et en automatique, pour chaque réglage de `Counter.parting`.
  `smoke`, `souls`, `shots` et les bancs `fps_*` ouvrent une fenêtre : sous écran virtuel uniquement, ou sur demande explicite.
  De même `dev/captures/porte_capture` (la porte de nuit, avant et après, à lancer avec `--fixed-fps 25`).
  Fluidité du bureau : `fps_bureau` (60 s, muet, se ferme seul ; `-- off=1` éteint marques, stagiaires et reçus,
  `off=marques|stagiaires|recus` un seul ; `libre=1` sans plafond, `duree=N` ; `replie=1` le registre replié, coin
  visible, sans écouter la souris ; résultat dans la console et dans
  `user://fps_bureau.txt`), `frame_bench` (section « bureau au pire »), `perf_bench` scénario E ; pire cas commun :
  `dev/bureau_pire_cas.gd`. `Performance.TIME_PROCESS` est le plus long traitement de la dernière seconde, pas le temps
  d'une image (les lignes « Image complète » de `perf_bench` et « _process+_draw » de `fps_bench` le lisent pourtant
  ainsi). En GLES3, chaque cercle, arc, polyligne ou polygone est un appel de dessin : regrouper les petits tracés
  identiques (`draw_multiline`, `canvas_item_add_triangle_array`).
  Les pics, nœud par nœud : `pics_bureau` (headless, ou sous écran virtuel ; le pire cas de `fps_bureau`, de jour puis de
  nuit ; `-- duree=40 top=25 marqueurs=1` : pour chaque image, la part des `_process` (repères avant chaque enfant de main,
  du guichet et chaque autoload) et de chaque `_draw` (dessins par image, µs par dessin), les caches d'images qui
  grandissent et les images les plus longues avec leurs causes ; `gpu=1` : sous rendu logiciel, le chemin d'une vraie
  carte ; `servir=S` : une âme servie toutes les S secondes, réparée d'un coup si l'objet se brise). En headless, le jeu
  suit le chemin d'une vraie carte graphique (qualité 2, sans cuisson, redessins à chaque image) : c'est la mesure la plus
  proche du PC du joueur, à cadence de 60 images/s. Captures au pixel près pour un avant/après :
  `dev/captures/fluidite_shots` (bureau au pire de jour et de nuit, colonne, note de service, accueil ; ouvre une fenêtre,
  sous écran virtuel avec `--fixed-fps 60`). Une image du bureau ne doit jamais se charger en jeu : les caches
  (`OfficeCrew.warm`, paliers de `FloorMarks`, pièces de `Background`, battant de `SoulDoor`, images d'`ExitDoor`, `BoardLettres`) se remplissent
  à la création de la scène, et les images des objets en arrière-plan (`ItemPrefetch`, hors headless).
- Tous les tests isolent leur sauvegarde (`SaveManager.save_path = user://test_save.json`) : ne JAMAIS toucher à `user://save.json`.
- Audio : `py tools/make_audio.py [--all]` (Windows : `py`, pas `python`) régénère `audio/*.wav` ; `--all` inclut musiques et
  ambiance (plus de 4 min) ; `--interface` ne refait que les huit sons d'interface du 11 déc. 2026 (§2 « Son »). Puis `--import`.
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
décor »). Âmes, objets, stagiaires squelettes, décor du sous-sol, papiers du guichet (bon de commande, carte de pointage,
reçus, le gros tampon et son encreur) et écrans d'accueil et de pause sont des **images** peintes façon
gouache : sources Python dans `dev/styles/v3_src/` (règles et palette : `dev/styles/DESCRIPTIFS_V3.md`), exportées dans `art/`
(`export_fantomes.py`, `export_objets.py`, `export_squelettes.py`, `export_decor.py`, `ecrans.py`, `papiers.py` → `art/directeur/`,
8 images au double, export identique d'une fois à l'autre, tout le texte reste au jeu, `--apercu <capture> <sortie>` les pose
sur une capture), mipmaps activés par défaut à
l'import. Après un export : `--import`, sinon les nouvelles images sont invisibles. L'interface est dessinée par code avec la palette
V3 de `sketch.gd` : trait propre, ombre violette douce. Ton des textes : humour et une touche de chaleur, jamais triste (§7).
- Palette (constantes de `sketch.gd`) : INK, INK_SOFT, PAPER, PAPER_DARK, CREAM, WOOD*, GOLD, STONE, SAGE, DUST_BLUE, ACCENT, STAMP.
  Couleurs à peine pastel, **aucune couleur vive en dur**. ACCENT (violet) = sélection, boutons actifs, focus.
  STAMP (rouge passé) = pastilles d'alerte, avec parcimonie. **Un seul rouge pour ce qui s'écrit ou se lit en rouge**
  (décision du 11 déc. 2026) : **STAMP_INK** (#8e3329, « le rouge des tampons », en jeu `Access.stamp_col`, assombri en
  contraste élevé) = TOUS les tampons du jeu, le cercle au stylo de la colonne, les bonus des infobulles, les mots en rouge
  des bulles, le « ? » des Dossiers Prioritaires et le « ! » du panier à capsules (plus de rouge plus clair à côté). Restent à
  part : `Access.alert_col` (brique sombre des coûts inabordables et des onglets en alerte) et le flash d'erreur des
  étiquettes d'objets (`ItemView`).
  Auras d'émotion : `ItemsData.EMOTIONS`. Texte : couleurs `Access.ink_col / soft_col / alert_col / accent_col / stamp_col`
  (contraste élevé compris).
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
  généré par `export_decor.py`), **dans la disposition de la planche validée** (fenêtre et horloge à gauche dans le
  carré de soleil, affiche « Perdu ? », classeurs et plante à droite, âme sous la lampe ; l'utilisateur a refusé une version
  inversée). Depuis le 12 déc. 2026, la plupart de ces meubles arrivent en cours de partie (§3 « Décor progressif »).
  Cycle jour/nuit de 12 minutes vu par la fenêtre (ciels, nuages, soleil couchant, lune, étoiles), la pièce teintée par
  `modulate` (aucun voile plein écran). La lampe du guichet ne s'éteint jamais (elle se balance au clic) ; l'horloge est
  arrêtée à 4h04 ; le chat noir dort sur le guichet (depuis le 12 déc. 2026, avant : sur l'horloge) et respire ; un seul
  chat dans le décor (l'amélioration « chat » permet de le caresser).
  Depuis le 8 déc. 2026 :
  - **Tapis** : celui de la planche validée. Bande de caoutchouc `#7b788e`, rail sarcelle à rivets, de x 0 à 880, sans caisson.
  - **Bouton** : une **poire de commande pendue** au bout droit du guichet, choisie par l'utilisateur. Un câble descend du plafond ;
    le voyant devient vert quand on la tient, avec une jauge lilas. La zone tenue fait 80 × 80, décentrée parce que la scène
    s'arrête à x 880.
  - **Bras de saisie** : accroché sous la plaque « GUICHET 404 », au milieu depuis le 12 déc. 2026 (« le grappin aligné au
    milieu du bureau ») : `ARM_X` 440 dans `decor_jeu.py` et `DecorData`, boîtier `bras_boitier` Rect2(418, 530, 52, 29) ;
    la zone de saisie suit (`Counter.ZONE_X := DecorData.ARM_X`). Les styles archivés `DESK404_BRAS=foire|ventouse|main`
    gardent des coordonnées pour x 500.
  - **Déco « sobre » du bureau** : une loupe sous la lampe, un pot à crayons, une carte postale punaisée sur la façade ;
    retirés le 12 déc. 2026 avec la sonnette (le bureau allégé, plus bas).
  - **Variantes non retenues** : les autres places du bouton, les refontes du bras et les déco B et C sont archivées dans
    `dev/styles/explorations_2026-12-08/`. `decor_jeu.py` les garde derrière `DESK404_BOUTON`, `DESK404_BRAS` et `DESK404_DECO`
    (par défaut : poire, actuel, A).
  Depuis le 11 déc. 2026 :
  - **Porte des âmes** (décision de l'utilisateur) : à droite de l'âme, gonds à droite (l'affiche « Perdu ? », punaisée sur
    son battant jusqu'au 12 déc. 2026, est depuis une pièce du décor progressif). Fermée, elle est peinte dans `fond_haut` ;
    ouverte, `SoulDoor` (`scripts/ui/soul_door.gd`, posé par Background juste après le fond) montre la salle d'attente et
    l'ombre de la file (six silhouettes). Dessin : `porte.py`, `export_porte.py` (appelé par `export_decor.py`) →
    `art/decor/porte/`, `scripts/art/door_data.gd`. Porte Rect2(523.5, 149.4, 120, 249.4), zone peinte ouverte
    Rect2(532, 158, 103, 230). Un nouvel export réécrit d'autres images du décor à quelques pixels près : `git checkout`
    dessus. Tout ce qui sera peint dans `fond_haut` au-dessus du guichet entre x 532 et 635 passe dans `devant.png`.
  - **Objets** : liseré crème des six objets sombres (`LISERE` d'`export_objets.py` : 59, 15, 20, 40, 46, 114 ; règle de
    `contraste_tapis.py` : plus de 50 % de la surface plus sombre que la bande de jour). Nouvel objet : `contraste_tapis` →
    `export_objets` → `points_de_prise` → `pince_test`. Étiqueteuse (`ItemView.label_tape`, posé par
    `Counter._apply_labels`) : un seul style depuis le 12 déc. 2026, l'étiquette **kraft** (étiquette à bagage nouée à
    l'objet par une ficelle, nom à l'encre). Le ruban (refusé le 11 déc. : « je n'aime pas les rubans […], surtout la
    couleur »), la craie et le pense-bête sont retirés du code : plus de réglage `ItemView.etiquette` ni de variable
    `DESK404_ETIQUETTE`. Constantes `ETIQ_*`, `KRAFT_*`, `TWINE_*`, et `ItemView.GROUND_Y` (104, ligne de sol de l'objet à
    pleine taille). Dessin partagé avec l'étiquette pendue : `etiquette_lines`, `etiquette_colors`, `etiquette_rect`,
    `kraft_shape`, `paint_kraft`, `twine_points`, `paint_twine` ; sur l'objet : `etiquette_layout()`, `twine_tie()`. Lettres
    jamais réduites (14 px), deux lignes au plus, tout entre y 82 et 125. Contrastes mesurés jusqu'au bout des jambages
    (encre sur kraft 4,77:1, 5,39:1 en contraste élevé) et silhouette sur la bande du tapis (le kraft ou son cerne, pire cas
    jour et nuit : 2,29:1, 2,80:1 en contraste élevé ; minimum du test 2:1) (`a11y_test`). Dossiers scellés : chemises kraft fermées d'un cachet de cire prune (`chemise_scellee.py` →
    `art/dossiers/chemise_0..2.png`, `DossiersView.FOLDER_*`). Contraste d'un texte sur image : mesuré sur les pixels.
  - **Âmes** : celles de Fierté ont des yeux fiers ouverts (`kit.eye_fier`, `fantomes.fiers` ; clignement en « alt » ; seul
    Octave, d103, garde les yeux clos pour sa blague du mal de mer). Tortue : carapace dans le dos (couche « back »,
    plastron « mid »). Rosa (d108), Adèle (d109) et Tobias (d112) ne sont plus des cloches ; sans bras depuis le 11 déc. 2026 :
    bandeau rouge et serviette au cou (choix de l'utilisateur du 11 déc. 2026 ; le casque de boxe est retiré le 12 déc. ;
    après un changement, `export_fantomes.py d108` puis `export_fache.export_fache(<dossier>, ["d108"])` et copier
    `d108_fache.png` ; capture en jeu : `dev/captures/rosa_shots`), col de dentelle et pelote, bandana à notes. Stagiaires : dix
    tenues distinctes depuis le 11 déc. 2026 (les cinq premiers, plus la frileuse, le doyen, la jardinière, la mélomane et
    la bricoleuse ; `squelettes.torse(S, ident)` ; relancer `export_squelettes.py` ET `export_bureau.py` après un
    changement). Atelier : jusqu'à dix (`WorkshopView.MAX_INTERNS`), un ancien puis un nouveau (`InternRoster.ROW`) ; la
    mélomane bat la mesure et une note s'envole de son casque (fixe en mouvements réduits). Bureau : tirés d'un sac (on voit
    les dix avant d'en revoir un).
  - **Écran d'accueil** : plus de sous-titre (la banderole « Objets trouvés de l'au-delà » est retirée, la plaque « OBJETS
    TROUVÉS » au-dessus de la porte reste) ; la salle vit (`TitleLife`, `scripts/ui/title_life.gd`) : lampe qui se balance
    (un clic la balance plus fort), poussière dans sa lumière, ombres derrière la vitre, la file avance de loin en loin
    (`call_next` dans `title_screen.gd`). `TitleLife.style` = "sobre" | "douce" (par défaut) | "vivante",
    `DESK404_ACCUEIL` l'impose au lancement. Mouvements réduits : rien ne bouge.
    Capture d'une âme précise : `counter.spirit.setup_soul(emo, dossier, graine, id)`, `fit_soul()`, `Background.forced_phase`.
  - **Capsule** dessinée ×1,5 (`capsule.py` `SCALE` 1.5, cadre 84×51). **Panier à capsules** (`panier.py`, 11 déc. 2026) :
    deux images au même cadre 72×68, le fond (intérieur, arrière du bord) et le devant (paroi, avant du bord), les
    capsules entre les deux ; styles « osier » (bord en torsade) et « fil » (laiton à claire-voie). Relancer `--import`.
  Depuis le 12 déc. 2026 (retours de jeu de l'utilisateur sur la v0.7.0) :
  - **Le chat** (`ClockCat`, nom gardé) dort sur le guichet, sous la lampe, dès le début (« l'horloge avec le chat, il
    faudrait garder que le chat, le mettre sur le bureau »). Enfant de Counter. Zone `ghost_cat` Rect2(448.5, 384, 98.5,
    50.5). Sa place se règle par `CAT_X`, `CAT_Y`, `CAT_S`, `CAT_FLIP` et `CAT_ZS` de `decor_jeu.py` ; images :
    `python3 export_decor.py --chat`.
  - **Bureau allégé** (« il y a trop d'éléments inutiles sur le bureau ») : plus de loupe, de sonnette, de pot à crayons ni
    de carte postale sur la façade. La pile de formulaires et la chemise du prochain dossier sont sur le petit classeur.
    L'aimant du Tri est à x 274..332. Le tampon et l'encreur sont des images à part (`DeskStamp`, §3 « Bureau »).
  - **Affiche « Perdu ? »** : plus sur le battant de la porte ; c'est une pièce du décor progressif, sur le grand classeur
    (zone `poster` Rect2(680.5, 254.5, 57, 77)).
  - **Aucun meuble ne se voit au travers** (« c'est transparent, on voit à travers ») : le chariot des Archives a un fond
    et deux flancs pleins ; `dessins_test` et `revue_images.py --verifier` cherchent les voiles et les jours enfermés.
- Performance du rendu : `Sketch.detail` (2 haute / 1 moyenne / 0 basse, Réglages). Redessiner seulement quand l'état change
  (cadences : comptoir dynamique 10 Hz au repos, ambiance 15 Hz, atelier 30 Hz). Objectif 60 FPS (`max_fps=60`).
- Son : 3 musiques lo-fi en boucle aléatoire avec fondu enchaîné ; `Audio.duck(true)` quand un écran plein est ouvert ; bus
  Master (limiteur) > Music (+ Ambience) / SFX (compresseur doux). Sons doux, graves, niveaux homogènes (≈ -21 à -26 dB RMS), pas
  d'aigus stridents. Anti-empilement : délai minimal et nombre de voix max par son (`MIN_GAP_BY`, `MAX_VOICES_BY`).
- Sons d'interface (11 déc. 2026) : un même geste, un même son partout, sur le bus des effets (curseur « Effets ») ; courts,
  plus discrets que les sons du jeu (≈ -26 à -31 dB RMS), hauteur un peu variée. Onglet (en haut, en bas, Registre,
  Compétences, Réglages, « Guichet » sans écran ouvert) : `onglet`, un onglet de carton qu'on tourne. Lot d'achat (×1 ×10
  ×100 Max, au clic ou au clavier) : `stylo`, le trait qui l'entoure. Curseur de volume : `cran`, un tic de bois, plus aigu
  vers le haut, un par dixième franchi (`Audio.cran`) ; « Voix des fantômes » fait dire une syllabe au niveau choisi
  (`Audio.voice_sample`). Écran ou feuille qu'on range (écrans, Statistiques, registre des parties, fiche de dossier,
  ouverture, pages de la fin, bande-annonce passées) : `paper`. Âme appelée au tableau de la Bourse : `craie`. Papillon
  attrapé, repris par sa lampe (plus vif) ou envolé dehors (plus grave) : `papillon` (et `ting` au départ, comme la fin
  des autres mini-jeux). Lampe de l'écran titre : `squeak`, comme le décor du bureau. Fragment de l'Atelier reposé
  ailleurs qu'à sa place : `pick`, plus sourd. Pas d'autre son au survol que celui des boutons papier ; rien
  d'automatique à l'écran titre. `registre_replie` et `registre_ouvre` : la colonne de droite qui glisse hors de
  l'écran et revient (carton qui frotte, puis se pose). Tous chargés au lancement (`Audio.SFX_NAMES`) ;
  `Audio.sfx_count` et `Audio.sfx_last` relèvent les lectures (tests).
- Curiosité trouvée, la première fois seulement : carillon `egg`, petit pouf de papiers `confettis` et une gerbe de 40
  confettis de papier (`Confettis` : rondelles de perforatrice et languettes, ocre, vert tendre, bleu poussière, sarcelle,
  lilas et brique mêlés à la crème) tirée du point trouvé, derrière la bulle, 1 à 1,5 s, puis le nœud se libère. Un seul
  nœud, un seul appel de dessin, redessiné pendant la gerbe seulement ; caché avec la bulle quand un écran est ouvert.
  Mouvement réduit : une douzaine de confettis posés, immobiles, qui s'effacent au bout d'une seconde.
- Langue : français, phrases courtes, tutoiement ; ton : humour et une touche de chaleur (charte au §7). **Jamais d'abréviation
  EE / PN / TK / SE dans l'interface.**
- Règles fixées par l'utilisateur, chacune après une version refusée : aucune phrase d'aide qui sonne « IA » ; aucun nom de touche
  dans l'interface (les touches sont listées dans Réglages → Touches, non modifiables) ; pas de plaque blanche derrière un texte (un
  léger liseré clair autour des lettres à la place) ; fantômes variés en taille, tête et couleur, avec du charme, l'air fantomatique,
  chapeaux mous bien posés, jamais pointus ni droits ; pas de bras ajoutés aux âmes de dossier (silhouette, tête, couleur et un
  accessoire porté sans mains) ; couleurs à peine pastel ; décor avec perspective, sans rideaux ni banderole de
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
**Boucle** : une âme arrive au guichet, décrit son objet par indices (`ClueData`, 2 niveaux : vague, précis). Le joueur tient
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
- Tubes : délai entre deux âmes ×0,5, et capsules de remerciement (une minute de production chacune) qui attendent qu'on les
  ouvre, jusqu'à trois dans le panier au bout du guichet ; chacune apporte un mot de merci au Registre (§ « Ajouts du 11 déc. »).
- Archives : +4 % de production par Dossier Prioritaire restauré, un peu plus à chaque niveau.
- Rêves : la Bourse (chaque émotion a son cours, de ×0,5 à ×1,5) et la salle d'attente (deux âmes patientent, on choisit laquelle
  appeler, un dossier passe devant ; sans choix, la première passe). Tableau sur la façade : `BoardLettres` (§8).
- Amours : l'Affinité (+50 % de récompense à chaque âme servie à la suite dans la même famille : Joie ou Espoir, Regret ou Fierté).

**Équipement du guichet** : moteur du tapis (vitesse et démarrage, 4 niveaux), entraînement automatique, étiqueteuse, cornet acoustique
(écoute auto des indices, 2 niveaux), bras de saisie (attrape l'objet attendu, fiabilité croissante), formulaire de réclamation (la
première erreur de chaque âme est classée sans suite), tampon double face, encrier, cafetière, plante grasse (Poussière), tasse fumante
(production), chat, et la catégorie Atelier : colle à prise rapide, colle diluée, stagiaire assembleur (pose seul les fragments, attend
d'avoir assez de Poussière, et que tu refermes l'Atelier : il ne te prend ni la prime de la main ni le bonus Mains Douces).

**Atelier** : un seul travail à la fois. L'objet brisé a 3 à 5 fragments à glisser à leur place (ou au clavier). Une fois assemblé, la colle
agit : elle consomme de la Poussière de nostalgie (`repair_pn_rate`) ; si la Poussière manque, recollage au quart de vitesse sans
consommation. À la fin : gain de Poussière, buff de production (×2 pendant 20 s, ×3 pendant 30 s avec Catharsis). Indicateur « À RÉPARER »
sur le bouton Atelier tant qu'un objet attend : un battement de 0,6 s toutes les 4 s, aucun en mouvements réduits. L'objet brisé
attend aussi **sur le bureau** (`DeskBrokenItem`, une ItemView de 52 px posée sur la ligne de sol `SPOT` (394, 422), à droite
du pot de colle de l'Atelier qui se voit entier, teintée à l'heure de la pièce) : un clic l'ouvre à l'Atelier ; réparé, il reparaît entier et sa prime s'envole (pas par-dessus un écran
ouvert) ; annulé (prestige), il s'efface. Gestes : recoudre = **suivre la déchirure** (une déchirure irrégulière par objet,
qui se referme derrière l'aiguille), défroisser = le fer ; l'or reste sur l'objet recollé. **Réparer à la main paie** : la
prime du mini-jeu (`minigame_reward("reparation", q)`, §5), le stagiaire assembleur ne compte pas.

**Dossiers Prioritaires** : 15 âmes spéciales (fragments de vie, émotion, bonus permanent). Le premier arrive 40 âmes après l'Atelier,
puis un garanti toutes les 125 âmes (`Game.DOSSIER_PITY`, plus une petite chance par âme). La chemise du prochain dossier
(`DossierFolder`, chemise kraft sur la pile de formulaires du petit classeur depuis le 12 déc. 2026, `FRAME` Rect2(758,
268, 84, 30) ; pas de petit classeur, pas de chemise) le laisse voir venir sans rien
dire de qui ni quand : elle se remplit avec les âmes servies (cinq états, de 20 % en 20 % du seuil garanti, puis nouée et
cachetée), s'efface quand le dossier part au guichet et revient vide une fois qu'il est restauré (`art/directeur/
chemise_0..4.png`, source `chemise_dossier.py`). Cinq restaurés débloquent la branche cachée de compétences ;
les 15 restaurés ouvrent le coffre (fin). Après la fin : mode Directeur et cycles cosmiques.
À sa première venue, le fantôme d'un dossier raconte son histoire avant qu'on cherche son objet : un « ? » rouge au-dessus de la tête
(`SpiritView.story_mark`), état `Counter.State.STORY`, trois bulles (`telling`), un clic sur lui ou sur sa bulle par phrase. Tant qu'il
n'a pas fini, rien ne s'use (patience, rythme, bonus de restauration : `Game.story_reading`) et l'automatisation ne le sert pas : il attend.
Une histoire entendue n'est jamais rejouée (`Game.stories_heard`, sauvegardé, conservé au prestige).
**Le banc** (11 déc. 2026, le guichet ne s'arrête plus en silence) : quand le guichet tourne seul (tapis, cornet, bras :
`StoryBench.automation_ready`) et que personne n'écoute le fantôme du dossier pendant `Counter.STORY_ASIDE` (45 s), il dit
qu'il patiente à côté (`StoryBench.LINES`, `LINES_BARNABE`) et se pousse sur le côté (`StoryBench`, pieds en (800, 386), ×0,5,
son « ? » sur la tête) ; le guichet sert les autres. Une âme servie à la main ou un clic sur lui, et il repasse juste après
(du côté, pas par la porte) ; son récit s'écoute toujours à la main. Aucun autre dossier tant qu'il patiente ; une
réincarnation le renvoie ; rien n'est sauvegardé.
**Le récit se replie** (11 déc. 2026, « pour voir ce qu'il y a derrière ») : la bulle du récit a un coin corné (`StoryFold`,
`Counter.fold`). Un clic sur le coin, ou le coin tiré vers le fantôme, la replie en un petit billet à sa place en haut à
gauche (les points du récit dessus) : la porte, l'affiche et le classeur reparaissent. Replié, le récit attend : la phrase ne
s'écrit plus, le fantôme se tait, rien ne s'use (`Game.story_reading` reste vrai). Un clic sur le billet ou sur le fantôme
le déplie là où il en était, sans le faire avancer ; une nouvelle réplique le rouvre ; le fantôme suivant (ou celui qui
revient du banc) arrive déplié. À l'arrivée d'un récit, le coin se soulève une fois (rien en mouvements réduits). Seconde
variante codée, éteinte : `StoryFold.style = Style.TAB` (une languette sous la bulle, qui s'enroule en store) ;
`DESK404_RECIT=coin|languette` l'impose au lancement.

**Prestige** (Bureau du Directeur, dès l'étage Direction acheté) : on perd Éclats d'Éther, étages et objet en cours de réparation ; on
garde Poussière, compétences, améliorations du guichet, dossiers ; on gagne des Tampons Karmiques. Le prestige vide l'Atelier
(`Game.job_cancelled`) et un nouveau fantôme arrive avec sa réplique.

**Premier fantôme** (`souls_served == 0`) : réplique d'accueil `BanterData.WELCOME` qui explique le guichet. Aucune consigne écrite à
l'écran ni étiquette sous le bouton rond : l'utilisateur les a fait retirer deux fois (4 et 7 déc. 2026), ne pas les remettre.

**Ajouts du 9 déc. 2026** (retours de jeu de l'utilisateur, `A-DECIDER.txt` du 9 déc.) :
- **À la main plus qu'en AFK** : la suivante entre pendant que la précédente repart (jouable ≈ 1,2·d s après le service, le merci
  reste lisible) ; l'indice s'écrit à 60 car./s, un clic sur la bulle le finit ; tapis plus vif ; prime de la main (§5).
- **Colère** : passé 0,82 de patience, l'âme se fâche (`Counter.anger_for`, pleine vers 50 s) : visage fâché peint
  (`art/fantomes/<id>_fache.png`, les 75, au-delà de 0,5), vapeur, joues roses, trépignement ; elle ronchonne toutes les ~10 s en
  montant d'un cran (`BanterData` grumble1..3) et remercie du bout des lèvres (`late_thanks`). En parlant, elle hoche doucement la
  tête (`SpiritView.talking`), sans sursaut par syllabe.
- **Mots en rouge** : `[[mot]]` dans les répliques dites au guichet (récits des dossiers surtout), affiché sans crochets au
  rouge des tampons (`Access.stamp_col`, `Typewriter.draw_marked`) ; deux au plus par réplique (`story_test`), jamais hors de la bulle.
- **Pince** (« le câble suit », 10 déc. 2026) : le tapis ne s'arrête plus. Le chariot de la pince vient à la verticale de l'objet
  et le suit ; elle descend jusqu'à son point de prise, le serre, le soulève, et l'objet file dans les mains de l'âme, qui l'attend
  pour sauter de joie (`ItemFlight`). Le câble et la pince passent devant l'objet. Un point de prise par objet : `ItemFlight.GRIP`,
  produit par `dev/styles/v3_src/points_de_prise.py` (à relancer après tout nouvel export des objets ; `pince_test` le vérifie).
  Le tapis ne change jamais de vitesse d'un coup pour la pince (11 déc. 2026) : au plus comme un arrêt en douceur de sa vitesse
  max en `Counter.ARM_EASE` (0,3 s). Il ne ralentit que s'il file trop vite pour la course du chariot (la pince part en
  avance, `_arm_lead`, décision de l'utilisateur, puis ralentissement minimal) ; pour un objet qui va glisser ou se briser, il
  freine en douceur avant le geste et la pince attend un instant. Un objet trop au fond de la zone repasse au tour suivant.
  L'objet suivi ne dépasse jamais le bout de course du chariot, même après une image très longue. En mouvements réduits, pas
  de course : la pince se montre un instant fermée sur l'objet. Ses ratés se voient (elle se referme trop tôt au-dessus de
  l'objet, ou l'objet glisse et retombe à sa place). Un don à la main fait aussi voler l'objet. Étiqueteuse : l'objet du tapis
  est tassé au-dessus de son étiquette (`ItemView.room_k`), sa copie dans la pince aussi, et le point de prise suit
  (`ItemFlight.grip_in`). **L'étiquette reste nouée à l'objet emporté** (essai demandé le 11 déc. 2026, actif par défaut
  depuis le 12 déc. : `HangingTag.enabled` ; faux, elle disparaît comme avant) : `HangingTag`, enfant de la copie
  (`ItemFlight.make_copy`), part exactement comme sur le tapis, pend sous l'objet pendant la remontée
  (`Counter._arm_lift_start` → `ItemFlight.hang`, `HANG_GAP` 10 px sous la ligne de sol, penchée de `HANG_TILT` 0,09 rad),
  se balance à peine (pendule amorti relancé par l'élan de l'objet, `SWING_MAX` 0,14 rad), suit l'objet jusque dans les
  mains de l'âme et s'efface avec lui ; s'il glisse, elle retombe avec lui ; un don à la main l'emporte aussi. Le câble et la
  pince passent toujours devant elle. Pas de teinte de la pièce (comme les étiquettes du tapis). Mouvements réduits : aucun
  balancement. Dessinée une fois ; seule la ficelle se redessine.
- **Jauge de la poire** : elle montre l'appui (joueur ou stagiaire), pas la vitesse ; le stagiaire appuie en continu.
- **Nuit** (§2 pour l'image) : ≈ 4 min sur 12 (`DecorData.KEYS` 0,54–0,82), pièce bleutée, la lampe éclaire, reflet de lune,
  âmes qui luisent, grillons la nuit et oiseaux à l'aube (bus Ambience). Âmes de nuit (hibou, chauve-souris, raton, hérisson) trois
  fois plus fréquentes la nuit (`Game.soul_weight`). `Background.night_k` (0 jour … 1 nuit) et `dawn_k`.
- **Mini-jeux** : réparer selon la matière à l'Atelier (`RepairData` : recoller, recoudre, polir, remonter, défroisser ; même
  déroulé et même gain) ; le papillon de nuit à raccompagner jusqu'à la fenêtre (`Moth`, un par nuit) ; la pile de formulaires à
  tamponner en rythme (Direction, `FormsView`) et la fiche égarée dans les tiroirs alphabétiques (Archives, `ArchiveView`). Leurs
  signes arrivent **au guichet** (11 déc. 2026, `MinigameSigns` : fiche Rect2(382, 449, 56, 33), formulaires
  Rect2(444, 449, 54, 33)) : un toutes les `SIGN_EVERY` (15) âmes servies, les sortes en alternance, jusqu'à `SIGN_MAX` (3) par
  sorte (`Game.minigame_signs`, `take_sign`, signal `minigame_signs_changed`). Gains : `Game.minigame_reward` (§5), qui émet
  `Game.minigame_played`.
- **Chat noir** (`ClockCat`, sur le guichet depuis le 12 déc. 2026) : bouts de pattes arrière blancs ; le mot « chat » tapé lui fait ouvrir ses yeux jaunes et
  faire sa toilette (`Background.cat_groom`). Le petit chat brun qui traversait l'écran est retiré.
- **Interface** : le menu et les Réglages s'ouvrent par-dessus l'écran en cours (l'Atelier reste ouvert dessous) ; cinq curseurs
  de son (Général, Musique, Ambiance, Effets, Voix des fantômes ; bus `Ambience` et `Voices` à eux) ; toutes les infobulles au style
  V3 par le thème (`Ui.install_tooltips`, variante « fiche ») ; légendes au survol des tampons Rythme, Restauré, Affinité
  (`FlavorData.STAMP_TIPS`).

**Ajouts du 11 déc. 2026** (réponses de l'utilisateur aux dix points du 10 déc., codées par dix agents, publiées en v0.5.0) :
- **Capsules qui attendent** : plus de départ ni de `capsule_missed` ; `Game.capsules_waiting` (0..3, sauvegardé), le compte à
  rebours s'arrête à `CAPSULE_WAITING_MAX` (3) et repart à chaque ouverture. `CapsuleTray` (dans Counter) les reçoit dans un
  **panier à capsules** au bout du plateau, sous la bouche du tube (demande du 11 déc. 2026, chantier « panier ») : elle sort
  du tube, tombe tout droit dedans (0,5 s, le « plop » du son `pneu`), bascule à sa place (`POSES`, trois, entassées) et le
  panier tressaille ; un petit « ! » rouge (rouge des tampons) attend au coin droit du bord tant qu'il en reste une ;
  un clic sur le panier ouvre celle du dessus ; le petit bleu se pose à gauche du panier. Mouvements réduits : ni chute, ni
  tressaillement, ni battement. Choisis le 11 déc. 2026 : l'osier (`CapsuleTray.style` « osier » ; « fil », corbeille de
  bureau, reste dans le code) et le « ! » au coin (`CapsuleTray.bang_spot` « coin » ; « dessus » reste). Images `art/capsule/panier_<style>_fond`
  et `_devant` (source `dev/styles/v3_src/panier.py`) ; le panier plein et son « ! » : x 791,5..849, y 330..430,5
  (`Counter.CAPSULE_REST`/`CAPSULE_ZONE`). Chacune apporte un **mot de merci** (`ThanksData`, 40 mots,
  `next_word` ; `Game.thanks_words`) à lire dans le Registre, onglet « Mots de merci » (`RegistryView.TAB_WORDS`,
  `words_unread()`). Carnet complet : `capsule_value` +0,5 (`THANKS_BONUS`), note `thanks_complete`. Capsules, mots et signes
  sont gardés à la réincarnation.
- **Commandes du Directeur** (`Game.orders`, `DirectorOrders` dans `scripts/core/director_orders.gd`, données `OrdersData`) :
  une commande à la fois, sans limite de temps, **au coin gauche du guichet, avec la carte de pointage** (choix de
  l'utilisateur du 11 déc. 2026 : « au coin mais avec la carte de pointage, j'aime pas sur le registre et sur le classeur
  au fond » ; une seule disposition, « en pile », choisie le 12 déc. parmi trois pistes : le bon dessus, la carte dessous ;
  « côte à côte » et « la carte dessus » retirées, comme la « ficelle », les places d'essai, l'agrafée et `DESK404_COIN`).
  Un bon de commande peint (refait le 12 déc. : « les papiers de commande et de tampon à gauche sont moches ») :
  `art/directeur/commande.png`, peint par `dev/styles/v3_src/papiers.py` (double carbone vert d'eau `DirectorOrder.PAPER`
  #e2e9d4, le haut perforé, une punaise de laiton). Le jeu y écrit le titre imprimé « Commande » (vert sombre `PRINT`), la
  consigne (pastille d'aura pour une émotion), le compte « 12 / 40 », la prime avec l'icône de sa monnaie, et dessine la
  barre (lit, remplissage `STUB`, cadre `BAR_LINE`) ; textes à 14 px au moins (`CELLS`, en coordonnées du bon). Place
  (BRIEF-RETOURS-12DEC) : coin x 0..170, y 449..566 (fiche de l'âme au-dessus, dont le bas descend jusqu'à y 449 ; tapis à
  y 567 ; la façade de bois commence à x 56). Le bon `RECT` Rect2(30, 452, 138, 62) (image `FRAME` Rect2(26, 448, 148,
  74)), punaisé dans le bois (`CORNER` (99, 455.5), `EYE`) ; la carte de pointage `CARD` Rect2(44, 518, 116, 46) dessous,
  punaisée en (108, 521.5) (`ReceiptTray.CARD_TACK` ; ReceiptTray la dessine là). Arrivée : il descend de `LIFT` 3 px en
  paraissant, puis frémit autour de sa punaise (`SWING` 0,025), sans jamais toucher la fiche de l'âme. Plan : juste
  sous le premier écran de main, devant la façade et la carte. Teinte : celle de la pièce, relevée la nuit (`tint_of`,
  `NIGHT_LIFT` 0,25 : encre et EXAUCÉE ≥ 4,5:1) ; la carte prend la même. Mouvements réduits : il paraît et s'efface.
  Infobulle : la consigne entière ; un clic relit la note. Onze sortes (sans erreur, émotion, Rythme ×3, Affinité, cours > ×1, de nuit, papillon, capsules,
  réparations, formulaires, fiche). Ne comptent que les actions à la main (âmes hors pince, réparations avec au moins un
  fragment posé à la main, mini-jeux par `Game.minigame_played`, capsules). Arrivée : avec les Tubes, la première après 10
  âmes, puis 45 âmes après chaque commande honorée ET au moins 5 min de jeu après une commande honorée ou retirée
  (`GAP_SECONDS`, décision du 11 déc. 2026 ; temps de jeu : `orders.tick` depuis `Game._process`). Remplie : la barre finit
  de se remplir, le bon est tamponné « EXAUCÉE » au rouge des tampons (`DirectorOrder.STAMP_WORD`, choisi le 11 déc.
  2026, les autres mots sont retirés ; `FS_STAMP` 15 px, penché, sous le titre : la consigne, la barre, le compte et la
  prime s'effacent dessous, EXAUCÉE se lit seul sur le papier), la prime s'envole à sa droite (`PRIME_AT`, `PRIME_RISE`),
  puis il repart. Sauvegarde : clé `"orders"` {active, done, souls_left, wait_left, recent}.
  `Narrator.post_note(from, text)` ; infos de service : `"perso"` ; en mode Directeur, la note est signée « Vous ».
- **Paliers des étages** (§5) : la bulle de l'étage dit le prochain (« Production ×1,3 au niveau 20 », `FloorTier.tip_line`),
  plus rien sur la ligne ; un coup de tampon « PALIER ×1,3 » l'accueille. Garder `class_name FloorTier` (la colonne papier le
  retrouve par son nom).
- **Bulles à bonus** (étages, améliorations, compétences) : le bonus d'abord, une ligne courte par effet, en rouge
  des tampons (`Access.stamp_col`, `Sketch.STAMP_INK`), et le prochain palier d'un étage (`Ui.TipCard` par
  `_make_custom_tooltip`, texte brut `Ui.tip_text`). Les bonus sont dans les données (`bonus` de FloorsData, EquipmentData,
  SkillsData ; « {prod} » = ce que rapporte un niveau). Compétences : `SkillTreeView.tip_mode` « bulle » (par défaut) ou
  « fiche » (la fiche du bas seule).
  **Petites phrases** (12 déc. 2026 : « les descriptions sur les améliorations, en ouvert c'est suffisant. Ou alors met une
  petite phrase drôle ») : étages et compétences, la bulle dit le bonus puis au plus une petite phrase du bureau, sur une
  ligne, à l'encre douce (`quip_lines`, `quip_col`) ; Améliorations, la bulle ne dit que le bonus et la phrase est écrite
  sur la rangée sous le nom (`UpgradeRow.quip_lines`, `QUIP_FS` 14 px, une ligne de `QUIP_W` 192 px ; rangée de 364×100,
  132 avant). Champ `quip` de FloorsData, EquipmentData et SkillsData : 45 caractères au plus, une ligne de 250 px, ni
  chiffre, ni question ou exclamation, ni nom de touche, sans recopier la description (`text_fit_test` 13 b). Pas de
  phrase pour le Permis de caresser : sa bulle a une seconde ligne de bonus, « Caresser le chat rapporte des Éclats
  d'Éther ». Réglage statique `Ui.tip_quip` (vrai par défaut ; faux, ni phrase en bulle ni sur la rangée), lu par
  `Ui.quip_of`. Ne s'affichent plus : les champs `desc` d'EquipmentData et de `FlavorData.UPGRADES`, ni la « flavor » de
  `FlavorData.UPGRADES` ; la fiche du bas des compétences garde leur description.
- **Entrée par la porte** (§2) : `Counter.entry_style = Entry.DOOR` par défaut (LEFT, WINDOW, COUNTER, WALL restent dans le
  code). La porte s'ouvre pendant que l'âme servie s'attarde ; la suivante paraît sur le seuil et prend corps pendant que
  l'ombre de tête de la file s'efface, vient sous la lampe en grandissant, et la porte se referme aux trois quarts du chemin
  (même durée qu'avant, 0,9 × délai) ; l'âme servie s'en va par la porte de sortie (`SoulExit`, voir « La porte de
  sortie des âmes » ; `DOOR_AWAY` ne sert plus). Mouvements réduits : posée à sa place,
  elle paraît en fondu, la porte ne bouge pas. Le fantôme rappelé du banc revient du côté, porte fermée (`bench.called`).
  **Le dernier mot d'abord** (`Counter.parting` = `HURRY`, question de l'utilisateur du 11 déc. 2026 : la suivante entrait
  pendant que l'âme servie parlait encore) : l'âme servie dit son dernier mot et reçoit son objet porte ouverte (l'ombre de
  tête attend dans la file), puis s'en va, et la suivante entre d'autant plus vite (`_entry_plan`, jamais moins de
  `ENTRY_MIN` × son trajet visible) : toujours jouable 1,2 × délai après le service. Le dernier mot s'écrit à 60 car./s, plus
  vite s'il le faut pour être dit au plus tard (SERVE_PAUSE + `PARTING_LATE`) × délai après le service (SERVE_PAUSE × délai
  en mouvements réduits) ; sa voix suit (`_say(…, hurried)`). `WAIT` (frappe normale : 7 à 18 % d'âmes en moins) et
  `OVERLAP` (d'avant) restent dans le code ; mesures : `dev/porte_mesure` (variables `PORTE_VARIANTES`, `PORTE_GRAINES`).
  Dans un test qui met une âme en attente juste après `_spawn()` : `counter._tween.custom_step(60.0)` après `state = WAITING`.
- **Colonne de droite : le registre agrafé** (choisi le 11 déc. 2026) ; les autres propositions (fiches bristol,
  formulaire à cases) et la colonne d'avant sont **retirées du code** (accord de l'utilisateur) ; seul le prototype
  `Ui.tiroirs` (éteint) passe encore avant. Bouton d'achat ocre (trop cher : papier terne,
  encre délavée), onglets en bas (« Guichet » en premier), l'onglet ouvert et le lot choisi entourés au stylo rouge, d'un
  cercle qui se trace à chaque changement (`Papier.pen_k_for`, `lot_k_for` ; d'un coup en mouvements réduits), la colonne
  bleuit la nuit (`NIGHT_SHARE` 0,75). **Aucun tampon d'état** : un seul tampon aux Améliorations, CLASSÉ, au maximum ; à
  l'Immeuble, seul le coup de tampon du palier (FloorTier). Fichiers : `papier.gd` (couleurs, `WORDS`, `tint()`, encres,
  `NAV_ROWS`, stylo), `papier_rows.gd`, `papier_fx.gd`, `papier_column.gd`. Sur un aplat plus soutenu que la crème, écrire
  avec `Papier.ink()` / `btn_ink()`. Bouton Menu (recadré le 12 déc. 2026 : « il mord un peu sur les améliorations ou
  l'immeuble ») : place `Papier.MENU_RECT` (1206, 6, 56×38, zone cliquable et anneau de focus) ; carte `Papier.MENU_CARD`
  (x 1212..1256, y 13..38), sur le bureau, au-dessus du bord de la feuille (y 46), à 10 px de l'onglet Améliorations ;
  même place dans Tiroirs. Contrôlé par `papier_test`.
- **Le registre se replie** (choix de l'utilisateur du 11 déc. 2026 : « la languette avec le repli automatique, languette
  redessinée » ; codé le 12 déc., `scripts/ui/papier_fold.gd`, `PapierFold`). `main.gd` appelle `PapierFold.attach(self)`
  après `_build_nav()` : le nœud « Registre » prend la place de la colonne et adopte ses nœuds (fond PapierColumn, onglets
  du haut et du bas, Menu, lot d'achat, listes) sous « Registre/Colonne » (`sheet`), dans le même ordre : **ils ne sont plus
  des enfants directs de main**. Le repli déplace ce seul nœud (position.x de 0 à `DX` 396), sans rien redessiner ; repli
  0,32 s, retour 0,24 s ; mouvements réduits : un fondu de 0,16 s.
  - Geste de jeu : un clic à gauche de x 880, ou Espace / →, sauf sur un écran plein, la pause, l'intro ou la fin
    (`_covered`). Le repli part `FOLD_DELAY` (0,3 s) plus tard si `blocker()` est vide (réglage, premier achat, écran plein,
    pause, rouvert depuis moins de `MIN_OPEN` 0,8 s, achat tenu, souris sur le registre, infobulle, clavier dans le
    registre). Un repli empêché attend au plus `PENDING_MAX` (1,5 s), puis il faut un nouveau geste.
  - Retour : souris posée `OPEN_DWELL` (0,12 s) au bord (x ≥ 1274) ou sur la languette, un clic sur elle, le focus du
    clavier dans la colonne, les raccourcis 1/2/X, tout écran plein qui s'ouvre (il reste ouvert jusqu'au geste suivant).
  - Armé seulement après le premier achat du Guichet d'Accueil (`armed()` : un joueur neuf découvre d'abord le registre).
    La bande-annonce n'envoie aucun vrai événement : le registre reste ouvert pendant elle.
  - `Background.corner_shown` est écrit par PapierFold seul : vrai dès le début du repli, faux tout rouvert.
  - Sons `registre_replie` et `registre_ouvre`, jamais à moins de 0,35 s l'un de l'autre.
  - La souris est suivie par les événements (`_mouse_pos`) : sans écran, `Viewport.get_mouse_position()` est faux ; les
    tests passent les événements par `get_viewport().push_input(ev, true)`.
  - **Languette** (`scripts/ui/papier_languette.gd`, `PapierLanguette`) : un intercalaire de carton crème dans la bande
    x 1232..1280 (contrat avec le coin), « Registre » écrit debout, agrafe ; pastille brique pour toute alerte d'onglet
    (`_tab_alert`, une amélioration achetable, `_nav_alert`) ; plus de tampon « À RÉPARER » (retiré le 12 déc. 2026,
    « c'est moche ») : l'objet brisé qui attend sur le bureau le dit, `alerts()` ne rend que la pastille ; le battement
    « À RÉPARER » toutes les 4 s vaut pour le seul onglet Atelier. Bleuit la nuit (`Papier.tint()`). Propositions écartées
    (tranche, fiche) : commit f52d0fb.
  - Réglage « Registre toujours ouvert » (`PapierFold.always_open`, section `registre`, clé `toujours_ouvert` de
    `user://settings.cfg`, défaut faux = repli actif ; bouton `OptionsView.REGISTRE_BTN`). Les tests détournent
    `PapierFold.settings_path`. Prototype Tiroirs (éteint) : pas de repli (`attach` rend null).
- **Menu pause réordonné** : « Reprendre » en tête, plus grand ; Sauvegarder, Réglages, Statistiques groupés ; sous un
  pointillé, « Menu principal » et « Quitter le jeu » côte à côte (`pause_menu.gd` : MAIN_*, GROUP_*, SEP_Y, EXIT_*,
  `ARMED_NOTE` ; `menu_test` vérifie la hiérarchie).
- **Bureau** (prototypes du 10 déc. allumés, §8) : les marques des étages (`FloorMarks`, `Background.decor_progress`) sont
  posées par des stagiaires de 56 px (`OfficeCrew`) : une équipe à la fois, les marques gagnées font la queue ; rien pendant
  un récit, un écran ouvert (mini-jeux compris), le papillon, le récapitulatif, l'introduction ou la fin (`quiet`, puis 6 s
  de calme) ; aucune équipe en mouvements réduits (les marques se posent seules) ; pas de lampe quand le papillon est là,
  pas de plante quand le banc est occupé, rien dans la chute des capsules (`capsule_clear`) ; leur plan « devant » vient
  juste après `Counter._dyn_layer` ; redessin à 30 Hz au plus pendant une action, rien au repos. Sons `crew_*` (-24 à
  -26 dB RMS, `make_audio.py --bureau`). Reçus (`ReceiptTray`, refaits le 12 déc. : « on ne comprend pas qu'il faut le
  faire […] elles sont trop serrées ») : reçus peints 46 × 16 (`art/directeur/recu.png`) en éventail au milieu du plateau
  (`PILE_POS` (602, 415), `PILE_STEP` (7, -1,2), zone `ZONE` Rect2(576, 400, 84, 27)), à 13 px au moins de l'encreur,
  8 px du bord de devant (y 431), à droite du chat qui dort sur le guichet. Le signe qu'il y a à tamponner, sans un mot :
  une case pointillée au rouge des tampons (`TARGET`, `TARGET_BOX`) sur le reçu du dessus, fixe (le seul signe en
  mouvements réduits), et le gros tampon qui, de temps en temps, se soulève vers les reçus et tapote le plateau, sans
  bruit (`DeskStamp.waiting`, toutes les `NUDGE_EVERY` 4,5 s, la première 1,2 s après le premier reçu ; jamais en
  mouvements réduits). Un coup (clic sur les reçus, ou sur le tampon tant que des reçus attendent) : le tampon saute sur
  le reçu (`DeskStamp.blow`, contact à 0,16 s : son `stamp`, empreinte, envol), le reçu file vers sa case (`FLY_TIME`
  0,38), le montant monte à gauche du reçu (« +12 »). Le gros tampon et l'encreur (`DeskStamp`,
  `scripts/ui/desk_stamp.gd`, créé par main juste après les reçus, même reçus éteints : le décor ne les peint plus) :
  images à part (`tampon.png`, `tampon_ombre.png`, `encreur.png`), `REST` (732, 414.5), `PAD_FRAME` Rect2(664, 394, 60,
  30), à la teinte de la pièce ; la curiosité `DecorData.HOTSPOTS["stamp"]` ne change pas ; il ne fait que déplacer ses
  images (aucun redessin). Carte de pointage peinte (`carte.png` ; `carte_dessous.png` pour les cartes validées qui
  dépassent derrière, à gauche), punaisée sous le bon (`DirectorOrder.CARD`) : dix cases en deux rangées de cinq
  (`COIN_*`), l'éclat de la prime dans la dernière, une empreinte (`coup.png`) par reçu ; dessinée par `_card_layer`
  (teinte `DirectorOrder.tint_of`). Pleine : les empreintes pâlissent, « Validé » s'abat presque à plat sur les cases,
  cerné d'un liseré du papier clair des cases (`VALID_HALO` #eceef0, `VALID_HALO_W` 4 : pas de plaque), sa prime monte à
  droite de la carte (`gain_pos()`). Les places non choisies (pile « plateau » et « chemise », carte « classeur ») sont
  retirées le 12 déc. Tampons d'état :
  Rythme `COMBO_POS` (559, 466), Affinité `CHAIN_POS` (332, 546), Restauré `BUFF_POS` (711, 466), `STATUS_FS` 17. Tout
  nouvel élément du bureau s'ajoute à `recus_test._layout()` (« rien ne se recouvre »).
- **Le coin du registre replié** (12 déc. 2026, demande de l'utilisateur : « des décos dans le coin découvert par le
  registre replié et d'autres par étage ») : `RoomCorner` (`scripts/ui/room_corner.gd`), enfant de Background, paraît
  quand `Background.corner_shown` est vrai (le registre le met à vrai dès qu'il commence à se replier ; faux : le trait de
  séparation de la pièce revient). La pièce continue jusqu'au bord (`coin_fond`, raccord `coin_raccord` x 856..880 sans
  couture). Au début d'une partie, le coin est nu ; la fontaine, le liège, le paillasson et le portemanteau arrivent en
  cours de partie (« Décor progressif », plus bas ; les trois sièges sont retirés le 12 déc. 2026, ils gênaient la porte
  de sortie). Rien dans la zone de la porte de sortie (x 985..1135, y 135..440), sous la trappe (x ≥ 1150, y ≥ 440) ni
  sous la languette.
  - Décos d'étage : `FloorMarksData.CORNER` (une par étage, huit), plan « coin » de FloorMarks ; OfficeCrew les fait poser
    en nacelle ou à pied (porte `CORNER_DOOR` (1310, 492), hors écran à droite), une équipe à la fois, règles « quiet ».
    À pied, ils passent devant le paillasson, au-dessus du capot de la trappe (haut de son image à y 505) : on les voit
    en entier (avant le 12 déc. 2026, à y 552, on ne voyait que le haut de leur crâne). `coin_test` et
    `decor_progressif_test` vérifient qu'aucun pied ne passe derrière la trappe.
    Elles repartent de zéro à la réincarnation, comme les marques. Coin caché à l'achat : `RoomCorner.wait_for_view`
    (vrai, défaut) la fait attendre dans la file, les autres poses passent devant ; faux, elle paraît d'un coup.
    `FloorMarks.LINKED` : `coin_tubes` suit la marque Tubes de la pièce, sans poseur. Lueurs de nuit : `CORNER_GLOWS`.
    Recomposées le 12 déc. 2026 autour de la porte de sortie : distributeur sur le mur de gauche, chariot à côté de la
    fontaine, objets perdus devant.
  - Tapis : registre ouvert, rien ne change (objets rognés à x 880, la boucle de la composition). La **trappe des
    réserves** (`coin_tunnel`, `TrappeData.RECT` (1035, 505, 245, 187), source `dev/styles/v3_src/trappe.py` ; « il
    faudrait qu'il soit totalement sur la droite », 12 déc. 2026) est un capot arrondi contre le bord droit : plaque
    « RÉSERVE » à gauche de la languette (x < 1232), flanc gauche ouvert vers x 1160 (`FLANK_X`), fermé d'un rideau de
    lanières d'où sortent les objets. Registre replié, ils remplissent tout le tapis (`TapisReplie`, enfant de Counter,
    `process_priority` 1, toujours actif) : la découpe suit le bord du registre qui glisse, jusqu'au rideau
    (`TrappeData.MOUTH_X` 1120,3) ; la boucle s'allonge de leurres au même écart, jusqu'à `clamp(ceil((MOUTH_X + 120) /
    écart), n, 12)` objets (6→8, 8→10, 12→12), posés au bout de la file, cachés. Rouvert, un objet en trop part quand il
    est au bout de la file, caché, jamais l'objet attendu. Une âme qui arrive registre replié : ses objets gardent leur
    distance à la pince. Mouvements réduits : la découpe va au rideau tant que le coin se voit. Counter peint les joints
    de x 0 au pied du rideau (`TrappeData.SEAM_XL`) ; `DecorData.CORNER_BELT_X0` ne sert plus, ni le rect de
    `DecorData.PIECES["coin_tunnel"]` (`TrappeData.place` le remplace) : à nettoyer à la prochaine régénération.
  - Rien de cliquable dans le coin, rien d'important sous la languette (x 1232..1280).
  - Images : `export_decor.py` (via `coin_attente.py`) et `marques_etages.py` (décos et `floor_marks_data.gd`). La
    trappe : `cd dev/styles/v3_src && python3 trappe.py` (n'écrit que `coin_tunnel.png`, affiche les constantes de
    `trappe_data.gd`, à recopier à la main). **Un `export_decor.py` remet l'ancienne trappe** (`coin_attente.tunnel`) :
    relancer `trappe.py` après (`coin_test` le voit).
- **La porte de sortie des âmes** (12 déc. 2026, demande de l'utilisateur : « qu'elle reparte vers une porte qu'on
  mettrait sur la droite, peut-être, derrière le menu ») : `ExitDoor` (`scripts/ui/exit_door.gd`), enfant de `RoomCorner`
  juste après `_fond` (sous les décos du coin, cachée avec lui), dans le mur que le décor du coin garde nu (x 985..1135,
  y 135..440) : Rect2(1000, 149.41, 120, 249.41), même taille et même seuil que la porte des âmes, gonds à gauche, plaque
  « SORTIE » ; ouverte, on ne voit qu'une lumière crème et or. Images `art/decor/sortie/` (halo, lumiere, battant, cadre ;
  `ExitDoorData`), chargées à la création, ainsi que le shader du masque (`_warm_mask`) ; teintée à l'heure (sa lumière à
  40 %) ; muette comme la porte des âmes. Dessin : `porte_sortie.py`, `export_sortie.py` (seul, jamais par
  `export_decor.py` ; `--apercu DIR`, `--essai DIR`).
  - `SoulExit` (`scripts/ui/soul_exit.gd`) : `Counter._part_ghost` (entrée par la porte seulement) lui confie le fantôme
    de l'âme servie, après l'objet de la pince. Courbe vers la droite jusqu'au seuil en 1 + 0,5 × délai (elle rapetisse
    jusqu'à tenir dans l'ouverture : `FIT`, `ExitDoorData.HEM`), puis 0,4 + 0,2 × délai pour passer le seuil et s'effacer
    en blanchissant. La porte est grande ouverte `AHEAD` (0,25 s) avant son arrivée (`ExitDoor.hold_open`) et se referme
    `HOLD` (0,25 s) après, en 0,5 s. Masque : ShaderMaterial sur le fantôme, repris par tous ses nœuds
    (`use_parent_material`), en coordonnées de l'écran ; au seuil il ne garde que `ExitDoorData.KEEP` ; registre ouvert,
    il rogne à x 882,75 (`SEP_X`) : elle glisse sous la colonne. Fantôme de dossier sur le banc : elle passe au-dessus de
    lui et de son « ? ». Mouvements réduits : fondu sur place (0,35 s), porte immobile. Rythme inchangé. Tout nœud ajouté
    à un `SpiritView` après le début de sa sortie échapperait au masque.
- **Décor progressif** (12 déc. 2026, demande de l'utilisateur : « partons du principe qu'on a beaucoup moins d'éléments
  de décoration au début d'une partie et qu'on en rajoute beaucoup au fur et à mesure ») : `DecorPieces`
  (`scripts/ui/decor_pieces.gd`), sur trois plans : « fond » dans Background, « bas » dans Counter, « coin » dans
  RoomCorner (dans sa boîte, avant FloorMarks). Table à régler à la main : `DecorPiecesData.PIECES` (plan, geste `show` :
  porte, nacelle, treuil, debout, pied ; `crew` ; conditions `when` : âmes, étage, dossiers, réparations, fin ; meuble
  `after`). Au début, la pièce ne contient que l'architecture, la lampe, le guichet, le tapis, la trappe, la poire, la
  pince et le chat (et ce que les achats posent : marques d'étage, équipement). Treize pièces arrivent ensuite, de
  l'horloge (3 âmes, ≈ 1 min de jeu) à la carte postale encadrée (8 dossiers ou 800 âmes) ; minutes mesurées au bot dans
  l'en-tête de la table (× 1,5 environ pour un joueur). Elles sont apportées par OfficeCrew, dans la file des marques
  (les gros meubles à bout de bras, à deux ou trois ; au mur en nacelle ; sur un meuble au treuil). Rien avant la
  première âme servie ni pendant un mini-jeu. Les gros meubles du fond attendent que le registre soit ouvert, ceux du
  coin qu'il se voie. En mouvements réduits, la pièce paraît seule ; au-delà de 12 s (`place_timeout`), elle paraît
  aussi. `Game.decor_pieces` est sauvegardé et rien ne repart, ni à la réincarnation ni à un cycle ; une sauvegarde sans
  cette liste retrouve tout d'emblée, sans défilé. `DecorPieces.enabled = false` redonne la pièce pleine d'avant ;
  `demo` donne la pièce nue de la bande-annonce. `HOTSPOTS`, `AMBIENT` et `PROTECTED` ne valent que pour une pièce
  présente. `SUPPORTS` : le coussin lune et le bouquet attendent le paillasson, le chapeau attend le portemanteau.
  L'horloge déclenche `decor_horloge` et la note `start_b`. Images : `pieces_decor.py`, `export_decor.py --pieces`
  (`--coin` refait aussi le fond du coin).
- **Bande-annonce d'une nouvelle partie** (11 déc. 2026, `Trailer`, `scenes/trailer.tscn`) : 10 à 15 s jouées seules dans la
  vraie scène du jeu, sur une partie jetable jamais enregistrée. Une âme entre et dit ce qu'elle a perdu ; une main fantôme
  (`art/bande_annonce/main.png`, source `dev/styles/v3_src/main_fantome.py`) l'écoute, tient la poire, prend l'objet, achète
  le sous-sol ; un stagiaire descend en nacelle accrocher l'horloge dans la pièce nue (depuis le 12 déc. 2026 :
  `DecorPieces.demo`, et `DecorPieces.reset` ne laisse rien derrière). `Trailer.cartons` : deux cartons façon bande-annonce (vrai, par
  défaut : `CARDS`) ou bande-annonce muette ; `Trailer.enabled = false` : la nouvelle partie démarre directement. Un clic,
  une touche ou le bouton « Passer » l'arrêtent. L'écran titre passe par `Trailer.route` ; un chargement va droit au jeu ;
  les scènes qui instancient `main.tscn` ne la voient jamais. À la fin, les mémoires partagées du décor sont remises
  (`_snapshot`), puis `SaveManager.start_slot` et `main.tscn`, exactement comme sans elle. Dans `Counter`, trois crochets
  qui ne servent qu'à elle : `demo_hold` (la main tient la poire), `staged` (l'âme imposée), `belt_place`. Mouvements réduits :
  même déroulé, la main apparaît là où elle agit, sans fondu ni trajet. Test : `trailer_test`.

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
- **Coût d'un étage** : niveau n coûte `base_cost × COST_SCALE × cost_r^n` (`COST_SCALE = 3,5`). Un lot de k niveaux coûte ce montant ×
  `(r^k − 1)/(r − 1)`.

| Étage | base_cost | cost_r | base_prod (/s) |
|---|---|---|---|
| Guichet d'Accueil | 16 | 1,15 | 0,4 |
| Tri Magnétique | 160 | 1,17 | 3 |
| Atelier | 1 900 | 1,18 | 28 |
| Tubes | 36 000 | 1,18 | 250 |
| Archives | 900 K | 1,19 | 2 200 |
| Rêves | 25 M | 1,19 | 19 000 |
| Amours | 560 M | 1,20 | 160 000 |
| Direction | 11 G | 1,20 | 1,4 M |

- **Production d'un étage** : `base_prod × N × 1,3^floor(N/10)` (paliers visibles depuis le 11 déc. 2026, au lieu d'un doublement
  caché tous les 25 niveaux : `FloorsData.TIER_SIZE` 10, `TIER_MULT` 1,3, `Game.tier_mult`). **Production totale** : somme des étages × `extra_mult`, avec
  `extra_mult = (1 + 0,03×TK) × prod_mult × buff de réparation × (1 + all_floors_bonus × (étages possédés − 1)) × (1 + bonus Archives)
  × (1 + Registre) × (1 + night_prod, la nuit)`. Bonus Archives = `dossiers restaurés × (0,04 + 0,0004 × (niveau Archives − 1))`.
  Registre = `returned_item_bonus × objets différents déjà rendus` (Registre des Objets Rendus : 0,005). La nuit = le moment « nuit » du
  décor (`Game.is_night`) ; Heures Supplémentaires : `night_prod` +0,2 par niveau (n ≤ 5).
- **Capsule de remerciement** (étage Tubes) : une toutes les 2 à 4 min ÷ `capsule_rate` (Courrier Express ×1,15^n, n ≤ 5) ; elle
  attend qu'on l'ouvre d'un clic, jusqu'à trois (`CAPSULE_WAITING_MAX`) ; elle vaut `60 s de production × capsule_value`
  (Gratitude +0,5 par niveau, n ≤ 5 ; carnet des mots de merci complet : +0,5, `THANKS_BONUS`). Dossier 112 : une sur quatre
  contient aussi `20 × multiplicateur de Poussière` PN. Rien ne tombe pendant un récit, quand un écran couvre le guichet, en pause.
- **Récompense d'une âme servie** : `(2 × (1 + 0,03×TK) + 0,5 × production) × reward_mult × marché × (1 + chain_step × chaîne) × combo
  × extra × 0,8^erreurs` ; ×0,5 si l'âme s'est impatientée ; dossier 106 : ×1,25 la nuit, pour toute âme (main, bras, stagiaires).
  **Prime de la main** : une âme servie à la main rapporte en plus `HAND_SECONDS` (7) s de production, multipliées par tout sauf le
  Rythme et l'Affinité. Le bras touche les trois quarts du Rythme (`ARM_RHYTHM_SHARE` 0,75).
  `extra` = 1 (objet ordinaire), `1 + 0,5 × fragments` (objet réparé), ×2 de plus pour un dossier. Formulaire de réclamation : la
  première erreur de chaque âme ne compte pas (ni patience ni récompense). Combo : jusqu'à `combo_max` (7 au plus), remis à 0 après une
  erreur (sauf dossier 108) ou `combo_window` s sans âme (15 ; 20 avec le dossier 104). Marché : sinusoïde de ×0,5 à ×1,5 (`market_floor`,
  `market_top` : Clé Perdue, jamais sous ×1 ; dossier 103, jusqu'à ×1,75). Chaîne (Amours) : elle continue avec une âme de la même
  famille (Joie ou Espoir, Regret ou Fierté), plafonnée à `min(2 + floor(Amours/5), 8) + chain_extra` (Âmes Sœurs +1 par niveau, n ≤ 2) ;
  `chain_step` = 0,5 (0,75 avec le dossier 113).
  `reward_mult` : tampon double ×1,06^n (n ≤ 8), chat ×1,05^n (n ≤ 3), dossier 110 ×1,12.
- **Tapis** : `belt_count = min(12, 6 + floor(âmes/60))` ; registre replié : jusqu'à 12 objets au même écart
  (`TapisReplie`, §3). Vitesse max = `90 × 1,25^niveau moteur` (n ≤ 4 ; le bras ne bride plus le
  tapis), démarrage `lerp(6, 16)`. `arm_accuracy = min(0,97, 0,375 + 0,075 × bras)`. Cornet : écoute auto après 3 s, puis 0,6 s au niveau 2.
  `similar_ratio = 0,25 + 0,45 × min(1, âmes/400)`. Tri Magnétique : dossier 102, un intrus de plus ; Recyclage de Poussière :
  `0,25 × niveau × multiplicateur de Poussière` PN par intrus retiré.
  Délai entre âmes : cafetière ×0,94^n × 0,5 (étage Tubes), plancher 0,2 (`counter.gd`) ; la suivante est jouable ≈ 1,2·d s après
  le service. Patience : 30 s × `1 / Game.patience_rate()` (dossier 114 : 0 la nuit, 0,5 le jour, sinon 1).
- **Mini-jeux** : `Game.minigame_reward(kind, q)` = `q × (2 × récompense de base + s × production)`, s = 30 (papillon), 45
  (formulaires, fiche), 40 (réparation) ; q = qualité 0..1. Réparation : versée par `_finish_repair`, q =
  `Game.repair_quality(job)` = `hand / (fragments + slips)` (étapes posées à la main, faux pas ; le stagiaire assembleur ne
  compte pas : seul, q = 0) ; résumé de `repair_finished`, clé `"ee"`. `job_piece_placed(by_hand)` (false = le stagiaire,
  ce qui retire aussi le bonus Mains Douces). Sauvegarde : `current_job.hand`, `current_job.slips` (valeurs par défaut dans
  `from_dict`).
- **Commandes du Directeur** (`DirectorOrders.reward_for`) : objectif tiré dans `OrdersData.KINDS[…]["goal"]` (de 8 à 80
  selon la sorte, plus haut à mesure que les commandes sont honorées) ; prime en Éclats = `secs × objectif` secondes de
  production (hors coup de fouet « Restauré ») + `BASE_SOULS` récompenses de base, soit 3 à 6 min ; en Poussière (réparations,
  fiche) = `pn_repairs × objectif` réparations moyennes ; formulaires (`tk_or_ee`) : 3 % des Tampons déjà gagnés (au moins 1)
  après la première réincarnation, sinon des Éclats.
- **Réparation** : gain de Poussière = `fragments × (4 ordinaire | 8 dossier) × multiplicateur de Poussière × (1 + 0,05 × niveau Atelier)`,
  ×(1 + 0,1 × Mains Douces) si tous les fragments ont été posés à la main sans faux pas. Multiplicateur de Poussière = `pn_gain_mult ×
  (1 + plant_pn × plant_mult)` (plante grasse +0,1 par niveau, ×2 avec le dossier 107). Coût de colle =
  `min(fragments × (1 | 2) × repair_cost_mult, 50 % du gain)` (le gain est toujours ≥ 2× le coût). Durée =
  `max(3, 4 × fragments / ((1 + 0,35 × √niveau Atelier) × repair_speed_mult))` secondes. Fragments : 3 à 5. Net initial ≈ +12 Poussière
  par réparation ordinaire. Stagiaire assembleur : un fragment toutes les 12 / 7 / 3,5 s ; il ne démarre que si la Poussière couvre le coût total,
  et l'Atelier ouvert il attend (`Game.assemble_hold`, posé par WorkshopView ; son compte reprend où il en était à la fermeture).
- **Coût d'une compétence** : `cost_base × cost_r^niveau` (Poussière).
- **Prestige** : `TK gagnés = floor((Éclats de la run / 1e6)^0,35 × tk_gain_mult)`. Cycle cosmique : `SE = floor(√(TK du cycle / 20))`.
- **Amélioration typique** (par niveau) : moteur ×1,25 vitesse (n ≤ 4), tampon double ×1,06, cafetière ×0,94 délai, colle rapide −20 % de
  durée, colle diluée −12 % de coût, classement alphabétique ×1,10 production, tasse fumante ×1,08 production (n ≤ 4), plante grasse
  +10 % de Poussière (n ≤ 3), dossier 114 : +10 % la nuit (`night_prod`), patience figée la nuit et ×2 le jour. Les valeurs exactes sont dans les fichiers de données.
- Réglages de difficulté : `FloorsData.COST_SCALE`, `cost_r` des étages, `Game.belt_count/belt_max_speed/similar_ratio`, `Counter.PATIENCE_TIME`
  (30 s), `Counter.WRONG_PENALTY` (0,12), `Game.MANUAL_PROD_SECONDS` (0,5), `Game.HAND_SECONDS` (7), `Game.DOSSIER_PITY` (125), `Game.FIRST_DOSSIER_PITY` (40), `Game.TK_BONUS` (0,03),
  `Game.CAPSULE_MIN/CAPSULE_MAX` (120/240 s), `Game.CAPSULE_SECONDS` (60), `Game.ARCHIVES_PER_DOSSIER` (0,04),
  `FloorsData.TIER_SIZE/TIER_MULT` (10/1,3), `Game.SIGN_EVERY/SIGN_MAX` (15/3), `Counter.STORY_ASIDE` (45 s), `Counter.ARM_EASE` (0,3 s).

## 6. Rythme visé et calibrage
Format : **histoire en 4-5 h** (petit jeu chill), puis mode Directeur et cycles cosmiques. Règles : freiner par objectifs, jamais par
délai ; récompenses marquantes à la main ; objectifs intermédiaires à taille humaine (des milliers trop haut, 50 trop bas).
Jalons du joueur virtuel optimal (`dev/econ_bot`, minutes ; un vrai joueur : ×1,4 à ×1,6), mesurés le 7 déc. 2026 après le retrait
des gains hors ligne : 2e étage ≈ 10, Atelier ≈ 24, Tubes 35, Archives 51, Rêves 70, Amours 98, Direction ≈ 139, coffre ouvrable ≈ 142
(2 h 22, soit ≈ 3 h 20-3 h 50 pour un vrai joueur : sous les 4-5 h visées, **durée acceptée telle quelle par l'utilisateur le 7 déc.
2026** : ne pas rallonger sans sa demande). La version précédente (v0.1.7) donnait 10, 25, 40, 56,
76, 109, 148 ; les anciens chiffres de ce fichier (Direction ≈ 173) dataient d'un bot plus ancien. Pour rallonger : `FloorsData.COST_SCALE`.
**Remesuré le 8 déc. 2026 après la refonte des boosts** (moyenne de 5 graines, sans choix en salle d'attente) : 10,2 ; 23,2 ; 33,2 ;
51,2 ; 69,6 ; 93,1 ; Direction 140,9 ; coffre 146,6 (de 127,8 à 165,6 selon la graine), tous à ±10 % des jalons du 7 déc. Pour les
tenir, les coûts des étages 4 à 8 ont été remontés (§5) et la pitié des dossiers est passée de 140 à 85 âmes. En choisissant au mieux en
salle d'attente (l'âme choisie rapporte ×2,35 de plus que la première, en moyenne) : Amours 96,4, Direction 133,0, coffre 143,5.
Le coffre est limité par le 15e dossier (nombre d'âmes servies), l'étage Direction arrivant juste avant.
Non remesuré depuis l'ancien calibrage : Poussière cumulée (≈ 1 400 à 1 h, 9 300 à 2 h, 28 000 à 3 h ; branches 0 à 2 des compétences
≈ 40 000, branche cachée 150 000 pour les cycles) et prestige (le premier ≈ +90 TK ; runs suivantes de 11, 11, 10, 11, 13, 19, 29, 44 min).
À relancer après tout changement de coûts ou de récompenses : `econ_bot` (sur une copie privée).
Depuis la refonte du 8 déc. 2026, le bot achète tous les boosts au maximum en 8 h ; seule la Salle d'Attente ne sert à rien à qui ne
choisit pas. Effet de bord : en 8 h, il sert ≈ 3 100 âmes au lieu de 4 100 (moteur limité à 4 niveaux) et peut gagner ≈ 3 700 TK au lieu
de 5 400 : le mode Directeur, après l'histoire, est plus lent qu'avant.

**Remesuré le 9 déc. 2026** (guichet plus rapide, prime de la main, plus de murs ; 4 graines) : Atelier 0,45 h, Tubes 0,55-0,60,
Archives 0,72-0,80, Rêves 1,10-1,15, Amours 1,53-1,73, Direction et coffre 2,12-2,34 h (moyenne 2,23, contre 2,33-2,37 avant).
D'un étage au suivant, le coût monte de ×25 à ×32 (avant : ×89 aux Archives et ×37 à la Direction, les « deux murs » refusés).
Gain à la main ÷ gain en AFK, à progression égale : ×2,2 (0-15 min), ×2,3-2,6 (15-30 min), ×2,8-3,0 (30 min-1 h), ×4,2-4,9
(1-3 h), ×3,6 (3-5 h), ×3,0-3,2 (5-8 h) ; avant, ×1,07 au début (« on en fait 3 4 et après il vaut mieux afk »). En 8 h :
≈ 4 200 âmes, ≈ 4 750 TK possibles (3 700 avant) : le mode Directeur va plus vite (question posée dans `A-DECIDER.txt`).

**Remesuré le 11 déc. 2026** (paliers ×1,3, Amours et Direction moins chères ; 16 parties jouées à la main par le bot, avant
les autres chantiers du jour) : Tri 12,0 ; Atelier 23,9 ; Tubes 30,5 ; Archives 41,6 ; Rêves 55,5 ; Amours 79,8 ;
Direction 115,1 ; coffre 135,9 min (limité par le 15e dossier ; avant, même bot : Amours 97,9, Direction 142,5, coffre 144,3).
Attente avant Amours 35,7 → 24,3 min, avant Direction 44,6 → 35,3. Jeu mixte (le joueur s'absente) : guichet arrêté en
silence 58,5 → 3,1 min (20 min présent / 20 absent), 127,8 → 4,6 (15/30), grâce au banc. Avec les commandes du Directeur
(`directeur_bot`, 8 graines) : coffre 137,6 → 137,2 min, attentes de plus de 10 min sans rien de neuf après les Tubes 3,9 → 0,
la plus longue 6,4 → 4,3 min. Outils : variables `ECON_*` d'`econ_bot`, `dev/econ_runs.py`.
**Après les fusions du 11 déc. 2026** (main de la v0.5.0, `econ_runs.py --seeds 1..16 --mix "" --hours 3`) : Tri 12,0 ;
Atelier 23,9 ; Tubes 29,7 ; Archives 37,9 ; Rêves 52,2 ; Amours 74,6 ; Direction 104,7 ; coffre 128,3 min (de 90,9 à
161,1 selon la graine ; 15e dossier 127,5). La réparation à la main qui paie et les capsules qui attendent raccourcissent
l'histoire d'environ 8 min (−6 %) : ≈ 3 h à 3 h 25 pour un vrai joueur, question posée dans `A-DECIDER.txt`.
**Après les douze chantiers du 11 déc. 2026** (même mesure) : Tri 12,0 ; Atelier 23,9 ; Tubes 29,7 ; Archives 37,5 ;
Rêves 50,0 ; Amours 70,5 ; Direction 100,8 ; coffre 136,4 min (de 99,7 à 168,3 selon la graine). Les 8 min de plus viennent
du stagiaire assembleur qui attend qu'on referme l'Atelier (A-DECIDER 8 b, que le bot applique : `Game.assemble_hold`) :
≈ 3 h 10 à 3 h 40 pour un vrai joueur, dans la durée acceptée le 7 déc.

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
7. Le chat noir qui dort sur le guichet (sur l'horloge jusqu'au 12 déc. 2026 ; ses textes, la fin et le générique disent
   « le guichet » depuis, avec l'accord de l'utilisateur) : toujours paisible, en vedette, jamais une blague à ses dépens ; aucun mot, nulle part dans le
   jeu, sur la mort d'un chat ou d'un animal de compagnie ; aucun texte ajouté à son sujet sans l'accord de l'utilisateur. Ses
   répliques au clic restent rares, douces et drôles.
8. Explications (consignes, descriptions d'achat) : ce que ça fait, en peu de mots, chiffre compris, dans la voix du bureau, avec un
   sourire. Pas de touche du clavier, pas de parenthèse d'aide, montants avec les icônes de monnaie (§2).
9. Ne changent pas sans l'accord de l'utilisateur : la trame, les noms arrêtés, les secrets à ne pas révéler avant le coffre
   (`docs/NARRATION.md` §9), l'horloge à 4h04, le temps jamais chiffré.

## 8. Pas encore fait / à vérifier
**Ce qui reste : `A-FAIRE.txt`, à la racine** (il a remplacé `A-DECIDER.txt` le 11 déc. 2026 quand il n'y a plus rien eu à
décider ; demande du 8 déc. 2026 : un seul .txt de notes, les licences `THIRD_PARTY_LICENSES.txt` et `fonts/*.txt` restent).
Le tenir à jour : retirer un point dès qu'il est fait ou tranché. Une nouvelle question pour l'utilisateur y va aussi ; ses
images éventuelles dans un dossier `A-DECIDER-visuels/` à recréer (un sous-dossier par point, numéroté comme le .txt,
`index.html`, `.gdignore` pour que Godot n'importe rien), qui partent avec leur point (retiré le 11 déc. 2026 ;
l'historique git garde les anciens visuels).
**Chantier V3 terminé le 7 déc. 2026, publié en v0.2.0** (la v0.1.7 n'avait jamais été publiée). Vérifié ce jour-là sur une copie fraîche :
`--import` sans erreur ; les 20 tests headless passent sans erreur de script (`flow_test`, `narrative_test`, `text_fit_test`, `belt_test`,
`clues_test`, `looks_test`, `story_test`, `list_reveal_test`, `workshop_test`, `menu_test`, `ui_test`, `a11y_test`, `personas_test`,
`spirit_test`, `interns_test`, `voice_test`, `audio_test`, `perf_test`, `frame_bench`, `perf_bench`), 0 problème partout où le test
les compte ; export Linux : les 430 images d'`art/` sont dans le paquet et la scène de jeu s'y charge sans erreur.
`dev/styles/` est hors git (`.git/info/exclude`), sauf **les sources Python des dessins (`dev/styles/v3_src/`), suivies depuis le
9 déc. 2026** (sans `svg/`). Brouillons et sauvegarde d'avant V3 : `dev/styles/reprise/`. Planches et captures du 9 déc. :
`dev/styles/planches_2026-12-09/`.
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
- **Décisions du 11 déc. 2026** (réponses de l'utilisateur aux dix points du 10 déc.), **toutes codées le jour même par dix
  agents et publiées en v0.5.0** (§2, §3 « Ajouts du 11 déc. 2026 », §5 ; ce qui reste ouvert : `A-DECIDER.txt`) :
  1. Marques des étages : choisies, elles **repartent de zéro** à la réincarnation (le code actuel). Allumées.
  2. Colonne de droite : **pas Tiroirs** (« tiroir c'est sympa mais je préfère un truc plus style papier avec des tampons ») :
     trois variantes papier et tampons codées, éteintes en attendant son choix (§3). Gardés : **onglets** en bas (« Guichet »
     en premier), la colonne **bleuit la nuit** avec la pièce, bouton d'achat **ocre**, menu pause **réordonné**, infobulles
     **fiche**.
  3. Entrée des âmes : **par une porte ajoutée au décor** (à défaut, par la droite) ; quand elle s'ouvre, on voit l'ombre de la
     file d'attente. Faite, à droite de l'âme (§2, §3).
  4. Stagiaires du bureau : choisis, **56 px** (`size_k` 0.8), rythme **mesuré** (`pace` 1), pot de colle **posé par un
     stagiaire**. Allumés, avec les restes faits (une équipe à la fois, rien pendant un mini-jeu, sons ; §3 « Bureau »).
  5. Atelier : recoudre **B, suivre la déchirure** ; défroisser **A, le fer** (l'actuel) ; l'or **reste** sur l'objet recollé.
  6. Craie : le **ralenti** est gardé (`CHALK_SLOW` = 3). Rien à faire.
  7. Badge « À RÉPARER » : **un battement toutes les 4 s**.
  8. Murs : **a** (paliers visibles tous les 10 niveaux, Amours 560 M, Direction 11 G), **b** (le guichet ne s'arrête plus en
     silence en ton absence) et **c** (commandes du Directeur à la main, prochain dossier visible).
  9. Mini-jeux : **a** (reçus et carte de pointage, allumés), **b** (la capsule attend, jusqu'à trois, un mot à
     collectionner), **c** (réparer à la main verse les 40 s de production, l'objet brisé attend sur le bureau), **d** (les
     signes des mini-jeux au guichet, en alternance, qui s'accumulent).
  10. Dessins : **tous** : c (capsule ×1,5), d (liseré clair des six objets sombres), e (dossiers scellés en chemises kraft
     cachetées), f (étiquettes du tapis : ruban ou kraft, à préciser), g (tortue carapace dans le dos), les âmes de Fierté
     yeux ouverts (14 sur 15 ont les yeux clos), les trois âmes de dossier en cloche, les cinq squelettes à distinguer.
- **Prototypes du 10 déc. 2026** (l'utilisateur : « tout ce qui est codé dans un commit même si c'est pas sur le jeu ») :
  **allumés le 11 déc. 2026** selon ses choix, sauf « Tiroirs ». Chacun tient à un seul réglage statique :
  - marques des étages : `Background.decor_progress = true`. Elles repartent de zéro à la réincarnation ; « restent acquises »
    n'est pas codé. Test : `etages_marques_test` ;
  - stagiaires du bureau : `OfficeCrew.enabled = true`, `size_k` 0.8 (56 px), `pace` 1 (rythme mesuré). Ils ont besoin des
    marques. Test : `stagiaires_test` ;
  - reçus à tamponner et carte de pointage : `ReceiptTray.enabled = true`. Test : `recus_test` ;
  - entrée des âmes : `Counter.entry_style = Entry.DOOR` (§3) ; `LEFT`, `COUNTER`, `WINDOW` et `WALL` restent dans le code.
    Test : `entree_test` ;
  - interfaces « Tiroirs » : `Ui.tiroirs = true`, **éteint** (refusé au profit du papier et des tampons, §3).

  Les cinq gestes refaits de l'Atelier sont actifs : cassures en zigzag remplies d'or qui restent visibles, déchirure
  qui ondule. Les prototypes de gestes (`RepairData.proto`) sont retirés (historique : 6e65639).
- **Faits le 11 déc. 2026 (après-midi), publiés en v0.6.0** : douze chantiers sur les visuels de la v0.5.0 (registre
  agrafé, infobulles « le bonus d'abord », commandes du Directeur espacées de 5 min de jeu au moins, panier à capsules,
  récit repliable, étiquettes kraft, porte des âmes, dix stagiaires, décos du bureau redessinées, écran d'accueil animé,
  reçus devant le tampon et carte au coin du guichet), la bande-annonce d'une nouvelle partie, la fluidité (aucune image
  chargée en jeu) et le tampon EXAUCÉE ; vérifiés sur 52 scènes headless. **Publiés en v0.6.1** le même jour : des sons
  sur les interfaces qui n'en avaient pas, des confettis à la première trouvaille d'une curiosité, l'objet brisé de
  l'Atelier décalé à droite. Le reste des réponses de l'utilisateur du 11 déc. vers 15 h 30 (commande au coin du guichet
  avec la carte de pointage, registre qui se replie tout seul avec une languette redessinée, décos du coin découvert et
  par étage, Rosa au bandeau, un seul rouge, colonnes non choisies retirées) a été commencé dans les branches
  `en-cours/registre`, `en-cours/decor` et `en-cours/reglages`, et fini le 12 déc. (ci-dessous).
- **Faits le 12 déc. 2026, publiés en v0.7.0** : la fin des réponses du 11 déc. vers 15 h 30, par quatre agents sur des
  copies privées (branches `agent/registre`, `agent/coin`, `agent/reglages`, `agent/etiquettes`, parties de
  `chantier/base` = v0.6.1 + `en-cours/registre` + `en-cours/decor`), fusionnées et vérifiées sur les 55 scènes headless :
  le registre qui se replie avec sa languette et le réglage « toujours ouvert » (§3) ; le coin de pièce qu'il découvre,
  habillé, avec une déco par étage et la trappe des réserves sur le tapis (§3) ; la commande du Directeur pendue au coin du
  guichet avec la carte de pointage, seule disposition, EXAUCÉE seul mot, les places non choisies retirées (§3) ; Rosa au
  bandeau (le casque retiré) ; un seul rouge vérifié ; l'étiquette kraft seule, qui reste pendue sous l'objet dans la pince
  (§2, §3 ; réponse « comme recommandé » au point 7, absente d'`A-FAIRE.txt`). Corrigé au passage : changer le plein écran
  ou la qualité effaçait le contraste élevé et les mouvements réduits de `display.cfg` (`SaveManager._save_display_cfg`).
- **Faits le 12 déc. 2026 (après-midi), publiés en v0.8.0** : les retours de jeu de l'utilisateur sur la v0.7.0, par cinq
  agents sur des copies privées (branches `agent/bulles`, `agent/sortie`, `agent/papiers`, `agent/trappe`, `agent/decor`,
  parties de main 965a9aa ; brief commun hors dépôt `desk404-wt/BRIEF-RETOURS-12DEC.md`), fusionnées dans
  `chantier/retours` et vérifiées sur les 59 scènes headless : la petite phrase drôle à la place des descriptions et le
  bouton Menu recadré, sans tampon « À RÉPARER » sur la languette (bulles) ; la porte de sortie des âmes (sortie) ; le bon
  de commande et la carte de pointage peints en gouache et punaisés en pile, les reçus au milieu du plateau avec leur case
  pointillée et le gros tampon qui invite à tamponner (papiers) ; la trappe des réserves au bord droit, le tapis plein
  registre replié, la pince au milieu du bureau (trappe) ; la pièce qui se remplit en cours de partie, le chat sur le
  guichet, le bureau allégé, le coin recomposé, le chariot des Archives plein (décor). Puis ses trois réponses du soir
  (« ok pour le chat, oui change pour le pot non on corrige pour les squelettes ») : les textes du chat disent « le
  guichet » (seul le lieu change, la fin et le générique compris) ; le pot de colle de l'Atelier reste où il est ; les
  stagiaires du coin passent au-dessus de la trappe (`CORNER_DOOR` y 492), visibles en entier.
- **Faits le 11 déc. 2026, publiés en v0.5.0** : les réponses de l'utilisateur aux dix points du 10 déc. (§2 et §3,
  « Ajouts du 11 déc. 2026 » ; §5 ; §6), codées par dix agents sur des copies privées (branches `agent/*` : tapis, bureau,
  atelier, economie, capsule, objets, ames, porte, papier, directeur), fusionnées et vérifiées sur les 49 scènes headless.
  Corrigé à la fusion : le fantôme rappelé du banc n'ouvre plus la porte, l'objet pris par la pince sous l'étiqueteuse ne
  grossit plus d'un coup, les gains passent sous un écran ouvert, le mot du menu pause ne chiffre plus le temps (« Pause
  prévue. C'est écrit sur le formulaire. »), les signes des mini-jeux des lignes d'étage sont retirés (ils sont au guichet).
- **Faits le 10 déc. 2026, publiés en v0.4.1** : choisis par l'utilisateur sur films, parmi les propositions de 18 agents.
  La pince « le câble suit », la craie de la Bourse au ralenti, la secousse amortie de l'âme, le coup de tampon RÉINCARNÉ et
  CYCLE ACCOMPLI, la vague des stagiaires à l'achat d'un étage, les infobulles compactes (variante A). Vérifiés sur 41 scènes
  headless. Les autres propositions (marques des étages, stagiaires dans le bureau, entrée des âmes, Atelier, style des
  interfaces) attendent ses choix : `A-DECIDER.txt`.
- **Faits le 9 déc. 2026, publiés en v0.4.0** : les 17 réponses de l'utilisateur (§3, « Ajouts du 9 déc. 2026 »), par 16
  agents sur des copies privées, fusionnés et vérifiés (40 scènes headless). Doigt de la poire refait (l'index qui appuie, choisi sur
  planche) ; les 75 visages fâchés peints. Choix faits pour lui, à confirmer : `A-DECIDER.txt`.
- **Faits le 8 déc. 2026, publiés en v0.3.0** (commit `f8a9add`, release avec `Desk404.exe` et `Desk404.x86_64`) :
  - Tapis de la planche, poire pendue, bras actuel, déco sobre (voir §2).
  - « Gisèle Péroné » renommée « **La déléguée** », à la demande de l'utilisateur (« mets un truc plus générique »). Le
    changement touche les notes, la fin, le générique, la rangée de l'Atelier et les images `deleguee_*` ; `docs/NARRATION.md`
    est à jour.
  - La réplique « Un gros bouton rond… » devient « Une poire au bout d'un fil… ».
  - Tampon CLASSÉ de la fiche descendu (`SoulCard.STAMP_CENTER` y 34 : il dépassait du haut) ; production par seconde écrite
    « 2.32M/s », sans « + » devant, au HUD et dans les rangées d'étage (demandes de l'utilisateur).
  - **Refonte des boosts** selon `docs/BOOSTS-A-REVOIR.md` §9 : doublons retirés, Bourse et Affinité rendues utiles, capsules des
    Tubes (image `art/capsule/`, source `dev/styles/v3_src/capsule.py`), sauvegarde en version 2 qui rembourse les boosts retirés et
    les niveaux au-delà des nouveaux maximums (note du Service Qualité), 14 nouveaux tests : `run_all` compte 34 scènes, toutes
    passées le 8 déc. Calibrage : §6.
- **Tableau de la Bourse et main de la poire, intégrés le 8 déc. 2026 (v0.3.0)**, choix de l'utilisateur sur planches :
  - Bourse : le « tableau en toutes lettres » (`BoardLettres`, base `WaitingBoard`), une ardoise sur la façade en (547, 488),
    251 × 69 : une colonne par émotion (nom à la couleur de son aura, valeur Bourse × Affinité, flèche de tendance, « 1 âme ») ;
    un clic choisit la première âme de cette émotion (`Game.waiting_choose`), la colonne reste encadrée jusqu'à son passage.
    Image `art/bourse/tableau.png` (découpée de l'atlas de `d12v2_props.py`). Un premier tour à signes et têtes de fantômes
    avait été refusé, « incompréhensible par le joueur ».
    **La craie (10 déc. 2026, demandée par l'utilisateur)** : quand une valeur change (chiffre, flèche, nombre d'âmes), ce
    qui a changé s'efface d'un coup de chiffon (voile `art/bourse/voile.png`, source `craie_voile.py`) puis se réécrit à la
    craie, signe après signe, le bout de craie devant. Vitesse : une seule constante, `BoardLettres.CHALK_SLOW` = 3, le
    ralenti choisi par l'utilisateur le 10 déc. 2026 sur film (un geste : 1,8 à 2,5 s ; deux valeurs ensemble : décalées
    de 0,36 s ; mouvements réduits : un fondu de 0,2 s, jamais ralenti). Seuls les signes qui changent sont repris.
    Le tableau change toutes les 1,5 s en jouant, plus vite que le geste : une case ne retient que la dernière valeur
    demandée ; si elle rechange pendant que le chiffon passe, la craie écrit directement la dernière ; pendant que la
    craie écrit, elle finit son signe, se lève, et la case est reprise (`_chalk_bend`) : rien ne saute, rien ne s'empile.
    Mesuré le 10 déc. 2026 : au ralenti, une valeur donnée est en cours d'écriture 32 % du temps en jeu normal, 42 % en
    jeu rapide (12 % et 18 % avec `CHALK_SLOW` = 1, 22 % et 31 % avec 2). Le clic n'attend jamais l'animation. La ligne
    du bas reste « 1 âme » : le nombre d'âmes de l'émotion dans la file (décidé). Test : `craie_test`, qui avance le temps
    à la main.
  - Poire : la main d'os du premier essai (« remets le petit doigt »), `PearIntern`, images `art/poire/`. Elle appuie dès que
    l'Entraînement automatique tourne et que le joueur ne tient pas la poire.
- Toutes les animations filmées le 8 déc. 2026 (78 sur 85, en GIF) : `dev/styles/animations/ANIMATIONS.md`, hors git. Défauts relevés
  au tournage : la curiosité du bouton de menu ouvre aussi la Pause café (au 6e clic, sa bulle passe sur le voile du menu) ; le tampon
  CYCLE ACCOMPLI chevauche « Gagnés dans ce cycle » ; le « +3 » de la caresse passe sur la bulle ; à l'écran titre, les phrases se
  chevauchent si on clique vite ; après un don, l'objet reste sur le tapis (à vérifier) ; le papillon de nuit et la feuille de papier
  sont déjà codés (`ambient_fx.gd`), le papillon passe derrière l'âme. **Corrigés le 9 déc. 2026** (la nuit, le passage décoratif
  est la feuille : le vrai papillon est le mini-jeu).
- **Restes connus** :
  - La bulle de l'âme (x 532..756) couvre les cartons posés sur les classeurs quand l'âme parle ; les rangées 2 et 3 du HUD
    (y 78..126) passent devant le haut de la fenêtre ; la plante de bureau achetée (84, 427) est sous
    la fiche pendant les visites. `PERF.md` (section Décor) et `DESCRIPTIFS_V3.md` parlent encore du soupirail et du chat de bureau.
  - Première apparition d'un objet : les images « posé » (≈ 26 Mo) se chargent en arrière-plan dès la création du guichet
    (`ItemPrefetch`, 11 déc. 2026 ; pas en headless). Restent chargées au moment voulu, en jeu : l'image brisée et la grande
    image de l'objet qui se brise (non gardées : 6 à 12 ms sous écran virtuel, avec la vue de l'Atelier refaite à chaque
    travail), et la fiche d'âme ou le calque des tampons à l'arrivée d'une âme (2 à 7 ms) : mesurés avec `pics_bureau
    servir=2.5`.
  - Rythme des âmes revu le 9 déc. 2026 : la suivante entre pendant que la précédente repart, et son merci reste lisible.
  - Une bulle de 4 lignes ou plus passe devant le bas de certaines âmes (queue du renard), comme avant ; la queue de la bulle touche
    les notes de Tobias (d112) ; le mot de service cache l'affiche et le bord de la lampe quand il descend.
  - Curiosités proposées, non codées : un vrai jeudi, sept clics sur les tubes (le papillon de nuit est un mini-jeu depuis le 9 déc.).
  - Écouter les voix en vrai.
  - Bureau (11 et 12 déc. 2026), chevauchements passagers laissés tels quels : le petit bleu d'une capsule ouverte peut
    couvrir les reçus ; une capsule tombe devant la plante du classeur (debout, elle passe à côté des boîtes des
    Archives) ; le panier plein (haut
    des capsules, « ! ») passe devant le bas du fantôme qui patiente ; le stagiaire de la plaque passe devant le tampon
    Affinité ; le « ? » du fantôme qui patiente sur le côté chevauche le pot de la plante et un fil vertical le traverse
    (x ≈ 852, placement de `StoryBench`) ; le haut des objets du tapis remonte jusqu'à y ≈ 555-563, juste sous la carte de
    pointage (qui passe devant) ; la marque de l'Atelier (pot de colle) touche l'objet brisé qui attend sur le bureau
    (laissé tel quel, choix de l'utilisateur du 12 déc. 2026 ; `recus_test` le liste sans échec).
  - L'étiquette pendue : la remontée dans la pince est courte (0,16 s, ≈ 23 px), on la voit surtout pendre pendant
    l'envol ; une image derrière la pince ouverte au lâcher. Silhouette du kraft sur la bande du tapis : 2,29:1 (3:1 non
    atteint ; les lettres, elles, à 4,77:1).
  - `fluidite_test` : le pire cas pose 2 décos (dont une dans le coin), pile le seuil `placements >= 2` (3 avant le 12 déc.
    2026 : l'aimant du Tri, à x 274, demande 186 px d'escabeau de plus à l'aller et au retour, sa pose dure 12,5 s).
  - `export_bureau.py` regénère `art/bureau/balai.png`, `marteau.png` et `torse_nouveau.png` un peu autrement que les
    images commitées ; l'export du décor ne reproduit pas `art/decor/fond_bas.png` (2003 px diffèrent de plus de 8
    niveaux, jusqu'à 123, sur x 0..880, y 388..677) : après un export, ne garder que ce qui doit changer.
  - Prototype Tiroirs (éteint) : le bouton « Registre toujours ouvert » des Réglages s'affiche quand même, sans effet.
  - Fluidité du bureau, mesurée le 11 déc. 2026 sur le PC de l'utilisateur (i3-12100F, RTX 3060 Ti, écran 144 Hz, plafond
    60, synchro verticale ; `fps_bureau -- duree=30`, pire cas) : 60,0 images/s en moyenne ; 1 % les plus lentes 54,7
    (59,3 tout éteint) ; pire image 34,5 ms (17,1) ; scripts et dessins 3,46 ms par image (1,80), 30,3 ms au pire (7,1) ;
    724 appels de dessin (641). Cause des à-coups (agent fluidité, 11 déc. 2026, `pics_bureau`) : les images des
    stagiaires se chargeaient au premier dessin de chaque équipe (une image de 12 à 23 ms en headless), celles du décor au
    changement de moment (le ciel de la nuit : 17 à 20 ms) ; à chaque note de service, les dix onglets du bas étaient
    rhabillés en 90 changements de thème (10 à 13 ms). Tout est chargé à la création de la scène (≈ 30 ms de plus sur
    ≈ 0,8 s) et un onglet se rhabille en un seul changement de thème. Même mesure en headless sur la machine des agents
    (i5-10310U, chemin d'une vraie carte, 60 images/s), avant → après : 1 % les plus lentes 57,3 et 58,0 → 59,1 et 58,8
    images/s ; pire image 22,7 et 20,9 → 17,3 et 18,8 ms ; scripts et dessins au pire 22,7 et 20,7 → 16,7 et 14,4 ms
    (moyenne ≈ 4,9 → ≈ 5,0 ms) ; `pics_bureau` : pire image 22 à 28 → 16,7 ms, aucun cache qui grandit pendant la mesure.
    À remesurer sur le PC. Pistes restantes pour la moyenne : la bulle de l'âme (`Counter._draw`, redessinée à chaque
    image tant qu'elle est là, ≈ 0,7 ms en headless) et le tableau de la Bourse (≈ 0,6 ms par image pendant la craie) ;
    un atlas des pièces des stagiaires.
  - `marques_etages.py` réécrit toutes les images des marques à quelques pixels près : faire `git checkout` sur celles qui
    ne devaient pas changer. Une nouvelle image ou un nouveau `.gd` demande son `.import` ou son `.uid`.
  - Textes qui peuvent parler d'une pièce du décor progressif pas encore arrivée (12 déc. 2026, aucun n'est modifié) :
    `FlavorData.BUY_LINES` l. 151, 167, 186, 190 (classeurs, plante, horloge), la curiosité konami (les classeurs), des
    répliques d'âmes tirées au hasard (horloge, plante, affiche : ARRIVAL, MUTTER, FAST, WAITING, GRUMBLE2…), `clues_data`
    « Garde la plante, surtout. ». Les notes de service `random_17` et `dossier_1` viennent trop tard pour poser problème.
- Équilibrage des étages 4-8, des compétences et des cycles cosmiques à confirmer en jeu.
- Animations propres par étage, version mobile, résolutions autres que 16:9.
- Sons `coin` et `plop2` chargés mais jamais joués.
