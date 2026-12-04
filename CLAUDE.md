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
- `dev/` : outils de développement, pas du jeu : `flow_test` (boucle complète), `narrative_test` (coffre, fins, cycles cosmiques, règles, sauvegarde, tous les écrans dessinés), `text_fit_test` (textes générés vs cadres), `audio_test`. Lancer avec `stdbuf -oL godot --headless --path . res://dev/<nom>.tscn > log` (sortie bufferisée sinon). `smoke` et `souls` ouvrent une fenêtre : ne pas les lancer. `tools/make_audio.py` régénère `audio/*.wav` (Python standard).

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

## Narration
Bible : `docs/NARRATION.md` (ton humour noir + tendresse, personnages, motifs, révélation, fins). Données : `dossiers_data`, `souls_lore` (fiches d'âme procédurales), `memos_data` (notes de service par déclencheur), `ending_data` (coffre, fins, générique). `Narrator` (autoload) transforme les jalons `Game.fire(clé)` en notes de service.

## Pas encore fait
Équilibrage des étages 4-8 / compétences / cycles cosmiques, démo Steam, animations propres par étage, version mobile, résolutions autres que 16:9.
