# Distribution de Desk 404 (.exe et plateformes)

## Produire l'exécutable
1. **Une seule fois** : installer les modèles d'export de Godot 4.7.2.
   - Dans l'éditeur : *Éditeur → Gérer les modèles d'exportation → Télécharger et installer*, ou
   - en terminal : `./tools/build.sh --install-templates` (télécharge ≈ 1 Go).
2. Exporter : `./tools/build.sh windows` (ou `linux`, ou `all`).
3. Résultat : `build/windows/Desk404.exe` (un seul fichier, les ressources sont intégrées) et
   `build/linux/Desk404.x86_64`. Le dossier `build/` n'est pas versionné.

Les presets sont dans `export_presets.cfg` (Windows Desktop x86_64 et Linux). `dev/`, `tools/` et `docs/` ne
sont pas inclus dans l'export.

## Où sont les sauvegardes
Le jeu écrit dans un dossier à son nom (`config/custom_user_dir_name = "Desk404"`) :
- Windows : `%APPDATA%\Desk404\` — Linux : `~/.local/share/Desk404/`.
- 3 emplacements : `save_1.json`, `save_2.json`, `save_3.json` (+ `slots.cfg`, `display.cfg`, `settings.cfg`).

## Icône et informations de l'exécutable : fait
`icon.ico` (7 tailles de 16 à 256 px, tirées de `icon.svg`) est incorporée à `Desk404.exe` avec le nom du produit et la
version (Godot 4.7 modifie les ressources de l'exe tout seul : ni `rcedit` ni Wine nécessaires). Pour changer l'icône :
modifier `icon.svg`, régénérer `icon.ico` (voir `CLAUDE.md`), puis `./tools/build.sh windows`.

## Signature du code et Steam : mis de côté
Décision : pas de signature du code ni de sortie sur Steam pour l'instant. L'`.exe` n'est donc pas signé : Windows
SmartScreen affichera « Windows a protégé votre ordinateur » (cliquer « Informations complémentaires » puis
« Exécuter quand même »). Les outils et guides correspondants ont été retirés du dépôt ; ils existent dans l'historique
git si on y revient.

## Licences
`THIRD_PARTY_LICENSES.txt` (Godot, polices Patrick Hand / Caveat / Special Elite) doit être livré avec le jeu : joins-le
à l'archive du jeu. Les textes de licence des polices sont aussi dans `fonts/`.

## Autres points avant de publier
- **Rendu** : le projet utilise *GL Compatibility* (OpenGL 3.3) : il tourne sur toute carte même ancienne.
  La touche **F3** affichera les images par seconde et le GPU utilisé.
- **Version** : `config/version` dans `project.godot` et `file_version` dans `export_presets.cfg`.
- **Plateformes** : itch.io (outil `butler`) ou un envoi direct de l'archive.

## Tests avant une version
Toute la batterie tourne sans fenêtre : `godot --headless --path . res://dev/<test>.tscn` (voir CLAUDE.md :
`menu_test`, `belt_test`, `flow_test`, `narrative_test`, `ui_test`, `text_fit_test`, `looks_test`).
