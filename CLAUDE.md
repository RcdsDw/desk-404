# Desk 404

Idle game chill (Godot 4.7, GDScript typé, 1280×720) : le Bureau des Objets Trouvés de l'Au-Delà. GDD d'origine fourni par
l'utilisateur ; l'architecture et les règles partagées sont dans `docs/CONTRAT.md` (à lire avant toute contribution).

## Lancer / vérifier
**Ne JAMAIS ouvrir de fenêtre sur le PC de l'utilisateur** (pas de `--write-movie`, pas de capture, pas de fenêtre hors-champ) : uniquement `--headless`. Les erreurs de `_draw` remontent aussi en headless ; la mise en page se vérifie par mesure de texte (`dev/text_fit_test`).
- Binaire Godot : `~/Téléchargements/Godot_v4.7.2-stable_linux.x86_64` (pas dans le PATH).
- Importer (génère le cache des `class_name`, obligatoire après avoir ajouté un fichier) : `godot --headless --path . --import`
- Lancer en headless (détecte les erreurs de script) : `godot --headless --path . --quit-after 300`
- Test de bout en bout (atelier, dossier, prestige, compétence, sauvegarde) : `godot --headless --path . res://dev/flow_test.tscn`.
  Ces scènes de dev ne tournent PAS avec `-s` (les autoloads ne sont pas prêts).
- `dev/` : outils de développement, pas du jeu : `flow_test` (boucle complète), `narrative_test` (coffre, fins, cycles cosmiques, règles, sauvegarde, tous les écrans dessinés), `text_fit_test` (textes générés vs cadres, bulles d'indices), `belt_test` (composition du tapis, aucune fuite sur l'objet attendu, bouton à maintenir, moteur, oreille, bras), `looks_test` (dessine toutes les icônes et silhouettes : détecte les erreurs de triangulation), `perf_test` (coût CPU des hachures), `audio_test`. Tous isolent leur sauvegarde (`SaveManager.save_path = user://test_save.json`) : ne JAMAIS toucher à `user://save.json` dans un test. Lancer avec `stdbuf -oL godot --headless --path . res://dev/<nom>.tscn > log` (sortie bufferisée sinon). `smoke`, `souls` et `shots` ouvrent une fenêtre : ne les lancer que sur demande explicite de l'utilisateur (`shots` enregistre des captures PNG de plusieurs états du jeu). `tools/make_audio.py` régénère `audio/*.wav` (Python standard).

## Principes
- Titres importants en Special Elite : s'écrivent avec `Typewriter` (sons `type`, `type_space`, `type_return`). Musique : 3 morceaux lo-fi en boucle aléatoire avec fondu enchaîné ; `Audio.duck(true)` quand un écran plein est ouvert. Les .wav se régénèrent avec `python3 tools/make_audio.py` (puis `--import`).
- Tout est dessiné par code (`scripts/art/sketch.gd`) : traits tremblés déterministes, palette désaturée (INK, PAPER, ACCENT violet
  ronéo, STAMP rouge passé en touche). Polices : Special Elite (titres), Patrick Hand (texte), Caveat (annotations), dans `fonts/`.
- Les calculs de nombres utilisent `BigNum` (mantisse + exposant), jamais de `float` pour les ressources.
- Sauvegarde JSON versionnée (`user://save.json`, voir `save_manager.gd`) ; les nouveaux champs doivent avoir une valeur par défaut
  dans `Game.from_dict` pour ne pas casser les anciennes sauvegardes.
- Dessin d'un polygone rempli : jamais de points dupliqués ni d'auto-intersection (échec de triangulation).
- Équilibrage : seules les courbes des étages 1-3 ont été vérifiées à la main ; les étages 4-8, la bourse, l'affinité et les coûts
  de compétences sont des premières valeurs à ajuster après essais en jeu.

## Distribution
`./tools/build.sh windows|linux|all` exporte dans `build/` (modèles d'export 4.7.2 déjà installés sur la machine ; sinon `./tools/build.sh --install-templates`). Démarrage du jeu : `scenes/title.tscn` (écran titre : 3 emplacements de sauvegarde), puis `scenes/main.tscn`. Échap = menu pause. Détails : `docs/DISTRIBUTION.md`. Les tests `dev/*` sautent l'écran titre : ils instancient `main.tscn` directement.
**Plantage « corrupted size / double free » à la sortie des tests** : observé seulement quand plusieurs processus Godot tournent en même temps sur le projet (cache `.godot/` partagé, par exemple pendant qu'un agent lance `--import`) ; non reproductible sur 11 lancements isolés. Lancer les tests un par un, sans autre Godot en parallèle.

## Rendu crayonné et performances
`Sketch.shape/rrect/circle` font tout seuls : remplissage texturé (grain), contour en 3 passes, hachures d'ombre (mises en cache), reflets de bord et ombre portée sur les grandes formes. `Sketch.detail` (2 haute / 1 moyenne / 0 basse, réglable dans Réglages) limite le coût ; le décor fixe se dessine UNE fois (`DrawLayer`), jamais à chaque image. Une très petite forme ne doit pas trembler plus que sa taille (sinon : échec de triangulation) : c'est borné dans `shape()`.

## Boucle de jeu et difficulté
Le tapis n'avance que si on tient le bouton « Avancer » (ou Espace / flèche droite). Équipement acheté en EE (`EquipmentData`) : moteur (vitesse), roulements, entraînement automatique, cornet acoustique (écoute auto), bras de saisie (attrape l'objet attendu devant lui, fiabilité croissante).

Le fantôme décrit son objet par indices (`ClueData`), le joueur le retrouve sur un tapis qui défile (6 à 12 objets sur 28 + 15 de dossier). Aucune marque ne doit distinguer l'objet attendu. Réglages de difficulté : `FloorsData.COST_SCALE` (6) et les `cost_r` des étages, `Game.belt_count/belt_speed/similar_ratio`, `Counter.PATIENCE_TIME`, pénalités d'erreur (`WRONG_PENALTY`, récompense ×0,8 par erreur), `Game.DOSSIER_PITY`. Format visé : **histoire en 4-5 h** (petit jeu chill), puis mode Directeur / cycles cosmiques pour les curieux. Calibrage fait avec `dev/econ_bot.tscn` (joueur virtuel optimal, 8 h simulées avec les vraies formules ; à relancer après tout changement de coûts ou de récompenses) : 2e étage ≈ 11 min, Atelier ≈ 23 min, Tubes 40 min, Archives 57 min, Rêves 1 h 18, Amours 1 h 56, Direction ≈ 2 h 55 (un vrai joueur : ×1,4 à ×1,6, soit ~4-4,5 h). Dossiers : un toutes les ~140 âmes (le premier 40 âmes après l'Atelier) : les 15 sont faits vers 3-3,5 h ; le coffre s'ouvre ensuite.

## Narration
Bible : `docs/NARRATION.md` (ton humour noir + tendresse, personnages, motifs, révélation, fins). Données : `dossiers_data`, `souls_lore` (fiches d'âme procédurales), `memos_data` (notes de service par déclencheur), `ending_data` (coffre, fins, générique). `Narrator` (autoload) transforme les jalons `Game.fire(clé)` en notes de service.

## Pas encore fait
Équilibrage des étages 4-8 / compétences / cycles cosmiques, animations propres par étage, version mobile, résolutions autres que 16:9.
