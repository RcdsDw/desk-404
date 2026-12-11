# Performance de Desk 404

## Cause principale (confirmée par le journal du client, pas par un banc de pixels)
Sur la machine du client, Godot tourne en RENDU LOGICIEL : le journal dit `Using Device: Mesa - llvmpipe`. C'est le processeur
(et non la carte graphique Intel) qui dessine chaque pixel, et il re-rasterise TOUTES les commandes de dessin de la scène à chaque
image, même celles d'un `_draw` « statique ». Le coût dépend donc du nombre de primitives et de pixels par image. Remarque : le
fichier `user://display.cfg` du client contenait déjà `quality=0` (« Basse ») et le jeu restait peu fluide : les primitives
Sketch ne sont pas seules en cause, les gros aplats plein écran (grain de papier, vignette, halos, auras de fantômes, mur en
dégradé) comptent beaucoup. Le banc headless ne mesure pas les pixels : tout ce qui suit réduit à la fois les commandes ET les
surfaces rasterisées, mais le gain réel en FPS doit être confirmé chez le client (F3).

## Mise à jour 4 déc. : cause du « Couches cuites : non » et mesures réelles
- **Cause** : `SaveManager` n'appelait plus `Sketch.detect_renderer()` (la détection avait disparu lors de la refonte des emplacements de
  sauvegarde) : qualité 2, cuisson coupée, même sous llvmpipe. Rétabli dans `SaveManager._tune_for_renderer()` (qualité 1 + cuisson + échelle
  « viewport » en rendu logiciel, sauf qualité choisie par le joueur). Le journal affiche `[Desk404] Rendu : ... logiciel=true | qualité | cuisson`.
- **Mesure réelle avec pixels** (sans toucher à l'écran) : Xvfb + llvmpipe. Xvfb n'étant pas installé : `apt-get download xvfb`, `dpkg -x` dans un
  dossier temporaire, puis `Xvfb :99 -screen 0 1280x720x24 &` et `DISPLAY=:99 godot --path . --display-driver x11 --rendering-driver opengl3
  res://dev/fps_bench.tscn` (`-- quality=2 bake=0 soft=0` = ancien comportement). `dev/fps_floor.tscn` mesure le plancher, `dev/fps_probe.tscn` les draw calls par nœud.
- **Coût d'un pixel en logiciel** : image vide ≈ 6,5 ms ; chaque plein écran empilé coûte 4 (opaque, sans mélange) à 9 ms (texture mélangée). Pour 60 FPS il faut
  environ 1,3 écran de pixels par image : fusionner les couches statiques et réduire leur rect à leur contenu reste le chantier suivant.
- **Fait** : `BakedLayer.opaque` (le décor est copié sans mélange), `FloorRow` cuit en texture (`DrawLayer` + `_paint_row`).
- **FPS (Xvfb, machine un peu chargée)** : début 11,8 → 37 ; belle partie 10,6 → 43 ; Atelier 7,5 → 22 ; Registre 9 → 31 ; Réglages 8 → 27.
- **Reste** : objets du tapis (≈ 7 ms), liste d'améliorations, couches du comptoir à rétrécir, fusion des couches statiques (zone propre à l'agent art pour les objets).

## Comment savoir si le jeu utilise la carte graphique (non-spécialistes)
1. Lancer le jeu puis appuyer sur F3 (cadre en haut à gauche, à ajouter à la scène par le lead : `add_child(FpsOverlay.new())`).
   La ligne « GPU : » donne le nom de la carte utilisée. Si elle contient `llvmpipe`, `softpipe` ou `swrast`, le cadre affiche en
   rouge « RENDU LOGICIEL » : le jeu calcule tout avec le processeur, il sera lent.
2. Sans le jeu : ouvrir le journal (`~/.local/share/godot/app_userdata/Desk 404/logs/godot.log`) et chercher la ligne
   « Using Device ». `Mesa Intel(R) UHD Graphics` = carte graphique OK ; `llvmpipe` = rendu logiciel.
3. Si c'est du logiciel : (a) lancer `./run.sh` : il essaie d'abord Wayland natif (`--display-driver wayland`) puis X11 et
   affiche le renderer trouvé ; XWayland n'a souvent pas l'accélération, Wayland natif utilise EGL et le pilote `iris` ;
   (b) vérifier les paquets : `sudo apt install mesa-vulkan-drivers libgl1-mesa-dri libegl1 libgles2 mesa-utils`, puis
   `glxinfo -B | grep -i renderer` et `eglinfo -B` (paquet `mesa-utils-bin`) : ils doivent citer « Intel » et non llvmpipe ;
   (c) forcer le pilote : `godot --path . --rendering-driver opengl3` (ou `opengl3_es`) ; vérifier aussi qu'aucune variable
   `LIBGL_ALWAYS_SOFTWARE=1` n'est définie (`env | grep -i soft`) et que l'utilisateur est dans le groupe `render`/`video`
   (`groups`) ; (d) le jeu détecte le rendu logiciel tout seul et se met en qualité réduite (voir plus bas), mais un vrai accès
   au GPU reste la meilleure solution.

## Ce qui a été fait (PHASE 1 et 2)
- Détection au démarrage (`SaveManager._tune_for_renderer`, `Sketch.detect_renderer`) : adaptateur `llvmpipe/softpipe/swrast` =>
  qualité 1 (sauf choix explicite du joueur dans `display.cfg`), mode d'échelle « viewport » (rendu interne toujours en 1280x720,
  même en plein écran 1080p : 2,25x moins de pixels que `canvas_items`), couches statiques cuites en texture, redessins des vues
  limités à 30 Hz. Le journal affiche `[Desk404] Rendu LOGICIEL détecté ...` et, toujours, `[Desk404] Rendu : <GPU> | pilote ...`.
  Sur un vrai GPU rien ne change (qualité 2 inchangée, mode d'échelle `canvas_items` conservé).
- `Sketch.shape` par paliers : détail 2 inchangé ; détail 1 = un aplat grainé (1 commande), un seul contour, pas d'ombre portée,
  pas de hachures, pas de dégradé de sommets ; détail 0 = aplat uni + un contour sans anticrénelage. `Sketch.line` : 2e trait seulement
  au détail 2. Une seule boucle de boîte englobante.
- Cuisson des couches statiques (`DrawLayer(painter, true)` et `BakedLayer`) : voir « Interrupteurs » ci-dessous. Utilisé par : cadre des
  écrans (Overlay), décor `Background`. À activer par le lead sur `Counter._static_layer` et `_decor_layer` (voir recommandations).
- Redessins : `FloorRow` ne se redessine plus que si son contenu change (signature texte/état toutes les 0,2 s) ou pendant une
  animation ; vues d'écrans (Compétences, Dossiers, Registre, Direction, Coffre, Cycles, Réglages, Équipement, Atelier) : ne
  tournent plus quand elles sont cachées, `Sketch.redraw_tick` (30 Hz en logiciel) ; `MemoSlip` : mise en page mise en cache, redessin
  seulement quand une lettre apparaît ; `SpiritView` : aura en UNE texture au détail <= 1 (6 grands disques translucides avant),
  cadencé ; `AmbientFx` : cadencé ; `Background` : cuit en texture.
- `project.godot` : `run/max_fps=60`, physique à 20 Hz (aucune physique dans le jeu).
- Outils : `FpsOverlay` (F3), `run.sh`, `dev/perf_bench.tscn`, compteur `Sketch.stats_on`.

## Interrupteurs
- `Sketch.bake_static` (bool) : cuisson des couches statiques. Automatique : actif si rendu logiciel OU qualité <= 1. Forcer :
  variable d'environnement `DESK404_BAKE=0` (couper) ou `1` (forcer), ou `bake=false` / `bake=true` dans `user://display.cfg`
  section `[display]`. Cette fonction n'a pas pu être vérifiée visuellement (aucune fenêtre ouverte) : si un décor apparaît vide,
  flou ou trop sombre chez le client, lancer avec `DESK404_BAKE=0` (retour au dessin vectoriel, aucun autre effet).
- Protections : le dessin vectoriel reste affiché tant que la texture n'est pas prête (3 images) ; la 1re cuisson est relue et
  vérifiée (image entièrement transparente => cuisson coupée pour tout le jeu + avertissement dans le journal) ; la texture est
  mélangée en alpha prémultiplié (sinon les bords translucides foncent) et filtrée en linéaire ; rendu cuit à l'échelle de la fenêtre
  (jusqu'à x2) en mode `canvas_items`. Limite : rien n'est cuit hors du rectangle de la couche.
- `Sketch.detail` (0/1/2) : réglage « Qualité du dessin ». `Sketch.stats_on = true` : compteur de commandes (`Sketch.stat_total`, `stat_nodes`).
- Détail des couches cuites : `Sketch.bake_detail()` = 2 en rendu logiciel (la richesse est gratuite, dessinée une seule fois),
  sinon le détail courant ; qualité 0 choisie par le joueur : respectée.

## Mesures (headless, `dev/perf_bench.tscn`)
Commande : `stdbuf -oL godot --headless --path . res://dev/perf_bench.tscn -- detail=2 [soft=1] > log`
(`detail=0|1|2`, `soft=1` simule la détection de rendu logiciel : qualité auto 1 + couches cuites ; `reps=N`). Le banc instancie
`main.tscn` dans 11 états (début, belle partie à 8 étages et 12 objets sur le tapis, fantôme avec accessoires, 9 écrans ouverts),
puis, nœud par nœud (`_process` coupés), redessine UN nœud et chronomètre son `_draw` (µs, moyenne sur 12 essais), compte les
commandes émises par `Sketch` (formes, polygones, polylignes, multilignes, textes) et les objets alloués. Le rendu étant factice en
headless, les PIXELS ne sont pas mesurés : le nombre de commandes par image est l'indicateur du coût de rasterisation sous llvmpipe.
Limites : les dessins directs `draw_*` hors `Sketch` ne sont pas comptés ; « Σ `_draw` » = somme d'une passe de tous les nœuds
visibles (pas un coût par image, les couches statiques ne se redessinent pas) ; le code des autres agents a évolué pendant la session,
donc l'« avant » est le mode `detail=2` (= comportement d'avant : 3 passes de contour, ombres, hachures, dégradés) mesuré sur le même code.
Le crash « double free » à la sortie des scènes de test headless existe aussi sur l'instantané pris avant mes modifications (il vient
d'ailleurs, pas de ce travail).

| scénario | détail 2 (avant) : Σ `_draw` µs / commandes par image | détail 1 + cuisson (auto logiciel) : Σ `_draw` µs / commandes par image | gain commandes/image |
|---|---|---|---:|
| A. Début de partie | 12032 / 30 | 4408 / 12 | -60 % |
| B. Belle partie (8 étages, tapis à 12 objets) | 21341 / 43 | 10643 / 22 | -49 % |
| C. Fantôme à accessoires + dossier | 25864 / 45 | 10542 / 19 | -58 % |
| D. Écran « Atelier » ouvert | 27647 / 367 | 10423 / 53 | -86 % |
| D. Écran « Compétences » ouvert | 29813 / 204 | 10432 / 37 | -82 % |
| D. Écran « Dossiers » ouvert | 46896 / 321 | 13812 / 47 | -85 % |
| D. Écran « Registre » ouvert | 28468 / 66 | 10281 / 25 | -62 % |
| D. Écran « Direction » ouvert | 34268 / 82 | 9492 / 27 | -67 % |
| D. Écran « Coffre » ouvert | 27959 / 148 | 11923 / 32 | -78 % |
| D. Écran « Cycles » ouvert | 28980 / 204 | 13632 / 36 | -82 % |
| D. Écran « Réglages » ouvert | 23321 / 137 | 9550 / 31 | -77 % |

Lecture : en rendu logiciel le jeu passe de 20-45 commandes de dessin Sketch par image (hors décor) à 12-27 pour l'écran principal et
de 66-367 à 25-53 quand un écran est ouvert (redessins cadencés + un seul contour + plus de hachures/ombres/dégradés). Le coût CPU d'une
passe complète des `_draw` GDScript tombe de 21-47 ms à 9-14 ms. Hors de ces tableaux : le décor `Background` (≈ 250 commandes plein
écran rasterisées à CHAQUE image avant) devient 1 quad une fois cuit ; l'aura du fantôme passe de 6 disques de 340 px translucides à 1 quad.
Pires coupables avant mesure (µs par `_draw`, détail 2) : `Background` 3,5-7,4 ms (statique, 1 fois), 12 `ItemView` du tapis 0,5-1,5 ms
chacun (13 formes × 4 passes), `FloorRow` 1,1-1,5 ms chacune (12 formes, redessinée 15 Hz sans changement : maintenant seulement sur
changement), `DrawLayer:_paint_static` du guichet 1,3-1,8 ms. Détail 0 (réglage du client avant) : 4-15 ms Σ `_draw`, 12-170 commandes/image.

## Recommandations restant à appliquer (fichiers que je ne possède pas)
`scripts/main.gd` (lead)
- `_ready` : `add_child(FpsOverlay.new())` (F3).
- `_add_paper_effects` : si `Sketch.software_render` (ou `Sketch.detail <= 1`), ne pas créer le grain de papier ni la vignette : deux
  plein-écrans 1280x720 translucides, parmi les plus gros coûts en pixels sous llvmpipe. Variante : les rendre via un seul
  `BakedLayer` de la vignette, ou un grain à 25 % d'opacité.
- `_process` : `Game.ee.format()`, `total_prod().format()`, `pn.format()` à chaque image : à limiter à 10 Hz (compteurs `_acc`) ;
  `_update_rows()` et `_update_nav()` aussi (ne rien changer si les valeurs sont identiques).
- Les `Control` plein écran superflus : vérifier `mouse_filter = IGNORE` et `visible = false` sur ce qui est caché (un `Control`
  caché ne coûte rien, un `modulate.a = 0` coûte encore une passe).
`scripts/ui/counter.gd`
- `_static_layer = DrawLayer.new(_paint_static, true)` : le bureau, le tapis et le boîtier sont statiques : cuits en 1 quad.
  `equipment_changed` fait déjà `queue_redraw()` (= nouvelle cuisson, le vectoriel revient 3 images).
- `_decor_layer` : redessinée à CHAQUE image dès qu'on a plante/mug/chat (`_process`) : ne `queue_redraw()` que quand quelque chose
  change (squish du chat > 0, vapeur du mug) ou via `Sketch.redraw_tick(_decor_layer, delta)`.
- `_process` : `_dyn_layer.queue_redraw()` et `queue_redraw()` (bulle) à chaque image : redessiner la bulle seulement quand le texte
  tapé avance ou que `bubble_k` bouge ; séparer dans `_paint_dynamic` le bouton/le boîtier (changent rarement) des pointillés du
  tapis (changent avec `_belt_phase`) : ne redessiner le bouton que sur appui/relâchement.
- `Typewriter.wrap` / `get_string_size` de la bulle : mettre le résultat en cache par texte (comme `MemoSlip`).
- `belt_clip.clip_contents = true` : une coupe (scissor) par image, acceptable ; ne pas ajouter d'autres `clip_contents`.
`scripts/ui/item_view.gd` (accessibilité)
- Les 12 `ItemView` du tapis ne doivent se redessiner que si leur état change : les setters (`item_id`, `broken`, `special`,
  `flash`, `show_label`, `label_on_hover`) appellent `queue_redraw()` même si la valeur est identique : ajouter `if value == x:
  return`. Le défilement doit passer UNIQUEMENT par `position` (jamais par un redraw). `flash` : ne `queue_redraw()` que si la
  valeur change réellement et seulement pendant l'animation. Mesure : 12 objets x 0,5-1,5 ms et 8-13 formes x 4 passes chacun.
- Idée PHASE 3 (gain fort) : un cache de textures par (`item_id`, `broken`, `special`) cuit via `BakedLayer`/SubViewport, les 12
  objets du tapis deviennent 12 quads au lieu de ~150 commandes ; à faire quand le dessin des icônes sera figé. **Fait
  autrement depuis le style V3** : chaque objet est une image (1 quad), sans cuisson ; voir « Objets » en fin de fichier.
- Mettre en cache `get_string_size`/mise en page de l'étiquette par `item_id`.

## Fichiers modifiés / créés
`scripts/art/sketch.gd`, `scripts/ui/draw_layer.gd`, `scripts/ui/baked_layer.gd` (nouveau), `scripts/ui/fps_overlay.gd` (nouveau),
`scripts/autoload/save_manager.gd`, `project.godot`, `scripts/ui/{floor_row,overlay,memo_slip,skill_tree_view,dossiers_view,workshop_view,
registry_view,vault_view,cosmic_view,prestige_view,options_view,equipment_view,spirit_view,background,ambient_fx}.gd`, `run.sh`,
`dev/perf_bench.{gd,tscn}`, `docs/PERF.md`. Correctif au passage : `Sketch.shape` ne provoque plus d'échec de triangulation (60 erreurs
dans `looks_test` avant, 0 maintenant : pas d'adoucissement des coins sur les petites formes, tremblement borné par la plus courte arête).
Tests : `looks_test`, `text_fit_test`, `narrative_test` sans erreur ; `belt_test` « PROBLÈMES: 0 », `flow_test` sans erreur de script.

## Audit performance du 5 déc. (analyse statique, rien n'a pu être mesuré : à confirmer avec F3 et `dev/frame_bench`)
Banc maison : `stdbuf -oL godot --headless --path . res://dev/frame_bench.tscn -- reps=30 detail=1 > log` (µs par `_draw` des nœuds critiques et des
objets du tapis ; `perf_bench` reste le banc de commandes). Règle d'or : 60 FPS = 16,6 ms ; en rendu logiciel, le script doit rester sous ~4 ms
par image, le reste est pour la rasterisation (cf. coût d'un plein écran, plus haut).

### Goulots trouvés et correctifs appliqués
| fichier | goulot | coût estimé | correctif |
|---|---|---|---|
| `workshop_view.gd` `_rebuild` | SubViewport de l'icône agrandie en `UPDATE_ALWAYS` : re-rendu CHAQUE image tant qu'un travail existe, même vue fermée (icône ×2,6 = 13+ formes à 4 passes) | élevé en logiciel (un viewport complet par image), 1-3 ms GPU | figé en `UPDATE_DISABLED` après 4 images (`_sv_age`) : l'icône ne change pas |
| `item_view.gd` (tapis) | 6 à 12 objets × ~15 formes (contour, hachures, reflets) re-rasterisés à chaque image (≈ 7 ms mesurés plus haut) | ~7 ms logiciel | mode `bake_cache` (activé par `Counter` sur les objets du tapis) : icône cuite UNE fois par (objet, brisé, spécial) via `BakedLayer`, puis 1 quad ; survol/flash/étiquette restent vectoriels et modulent la texture. Inactif sur GPU en qualité 2 (`Sketch.bake_static` faux) et en headless. **Obsolète depuis le style V3** : plus de dessin par code ni de cuisson, un objet est une image (1 quad), voir « Objets » en fin de fichier |
| `item_view.gd` `_hatch`/`_arc_hatch` | 3 à 14 `draw_line` par appel (autant de commandes) | ~10 commandes/objet | un seul `draw_multiline`. **Obsolète** : supprimés avec le dessin par code |
| `counter.gd` `_process` | `_dyn_layer.queue_redraw()` à chaque image même à l'arrêt (bouton, jauge, pointillés, tampons, bourse, texte) | ~0,3-0,6 ms script + ~40 commandes/image | redessin par image seulement si le tapis bouge / bras / appui ; sinon 10 Hz |
| `counter.gd` décor | plante/mug/chat redessinés à chaque image (formes `Sketch.shape` + polylignes) | ~0,3 ms + ~25 commandes | 20 Hz (image par image pendant la caresse du chat). **Obsolète depuis le décor V3** : ce sont des images (≤ 7 quads), toujours à 20 Hz et seulement si la tasse ou le chat sont achetés, voir « Décor » en fin de fichier |
| `spirit_view.gd` | `_draw` ~150 commandes (corps, polygone à couleurs de sommets + grain, aura, visage) à chaque image sur GPU | ~1-2 ms script GDScript | 30 Hz (20 Hz en logiciel) ; le mouvement le plus rapide (bouche, sin 6t) reste fluide. **Obsolète depuis le style V3** : plus aucun `_draw`, voir « Fantômes » en fin de fichier |
| `ambient_fx.gd` | redessin à 60 Hz de ~60 commandes pour des mouvements de 2-6 px/s | ~0,2 ms | 15 Hz |
| `workshop_view.gd` `_process` | fond + fragments + stagiaires redessinés à chaque image sur GPU | ~0,5-1 ms (vue ouverte seulement) | plafonné à 30 Hz |
| `workshop_view.gd` `_make_pieces` | jusqu'à 40 essais de découpe (intersections de polygones) à chaque nouveau travail | quelques ms, ponctuel | mémoïsé par (objet, n) : une fois par session ; jamais par image |

### Vérifié, rien à changer
- `main.gd` : HUD à 10 Hz, `Label.text` identique ignoré par le moteur ; `_sync_notes` par image alloue un petit tableau (négligeable, à regrouper à 10 Hz si un profil le montre).
- `background.gd` : cuit (1 quad en logiciel), aucun `_process` (**obsolète depuis le décor V3** : des images, et un `_process` cadencé pour le cycle jour/nuit, voir « Décor » en fin de fichier). `floor_row`, vues d'écrans : cadencées et arrêtées si cachées (déjà fait).
- `game.gd` `_process` : `total_prod()` mis en cache par image (≈ 8 `BigNum` : < 0,1 ms). Un tick à pas fixe n'apporte rien : le coût est négligeable et la précision de l'idle ne change pas.
- `project.godot` : `max_fps=60` déjà présent ; V-Sync par défaut du moteur (activé) : ne rien ajouter.
- Dessin des objets (`_hatch`) et des fantômes (hachures d'ourlet `draw_multiline`, 1 commande) : peu coûteux ; le coût vient du nombre de redessins, d'où le cache.
- Pas de pooling nécessaire : les 12 `ItemView` du tapis sont déjà réutilisés ; les textes flottants sont rares.

### Budget par scène (cible 60 FPS ; « script » = GDScript par image, « cmd » = commandes Sketch/draw par image après correctifs, estimation)
| scène | script | cmd (logiciel, qualité 1, cuisson) | cmd (GPU, qualité 2) | pixels : plein-écrans rasterisés |
|---|---|---|---|---|
| Écran titre | < 1 ms | < 30 | < 60 | ≤ 1,3 |
| Comptoir (idle, tapis à l'arrêt) | ≤ 3 ms | ≈ 20 (décor 1 quad, couche statique 1 quad, 6 objets visibles en quads, fantôme : 1 image + 1 aura, sans redessin) | ≈ 250 (objets vectoriels, mais redessinés seulement au changement) | ≈ 1,3 (décor + couches cuites + panneau) |
| Comptoir (tapis tenu) | ≤ 4 ms | ≈ 30 (+ pointillés, bouton, jauge par image) | ≈ 280 | ≈ 1,4 |
| Atelier ouvert | ≤ 3 ms | ≈ 50 à 20 Hz | ≈ 120 à 30 Hz | ≈ 1,6 (le calque de vue + le comptoir dessous) |
| Autres écrans (Compétences, Dossiers, Registre, Direction, Coffre, Cycles, Réglages) | ≤ 2 ms | 25-50 (voir tableau plus haut) | 60-370 à 30 Hz | ≈ 1,5 |
Budget global : script ≤ 4 ms + rasterisation ≤ 10 ms en logiciel ; sur GPU l'ensemble tient sous 5 ms. Au-delà de 1,5 plein-écran de pixels par image, la cible 60 FPS n'est plus tenable en logiciel (cf. coût par pixel) : ne pas empiler de nouveaux voiles plein écran.

### Pistes restantes (non faites, par prudence)
- Cuire le fond statique de l'Atelier (bureau, tapis de travail) dans un `DrawLayer(…, true)` séparé des fragments et du texte dynamique.
- Séparer dans `_paint_dynamic` le bouton/le boîtier (rarement changeants) des pointillés du tapis, et mettre en cache `Typewriter.wrap` de la bulle.
- Après le cache des objets : si `Sketch.bake_static` est faux sur un GPU lent (qualité 2 choisie), activer aussi `bake_cache` (condition dans `ItemView._rebuild_bake` : `BakedLayer.available()`). **Sans objet** : les objets sont des images, voir « Objets ».
- Risque à surveiller du cache d'objets : 12 `SubViewport` recréés à chaque nouvelle âme (3 images de repli vectoriel) ; si le journal montre des à-coups au spawn, passer à un cache de textures partagé par (objet, brisé, spécial). **Sans objet** : plus de `SubViewport` ni de repli, un cache d'images partagé (voir « Objets »).

## Fantômes (âmes dessinées, style V3), mesures du 7 déc.
Les 75 âmes (60 ordinaires, 15 de dossier) sont des images : deux PNG par âme (`art/fantomes/<id>.png` et `<id>_alt.png`, l'état
« alt » des yeux), au double de la taille logique, produites par `dev/styles/v3_src/export_fantomes.py` avec leur table
`scripts/art/spirit_roster.gd`. Il n'y a plus de dessin par code : `spirit_legacy.gd` est supprimé.

- **Coût par image** : `SpiritView` n'a pas de `_draw`. Lévitation, balancement, respiration, saut, clignement : des
  transformations de nœuds (un `Sprite2D`, une aura en UNE texture de 96 px étirée, 8 petits signes dessinés une fois). Seule la
  jauge se redessine, quand elle gagne un pixel. `perf_bench` : le scénario C (grande âme, aura, signes, jauge, « ? ») coûte
  autant que le B sans elle ; `frame_bench` mesure 1 µs pour la notification de dessin de `SpiritView`. Le « ? » est
  dessiné une fois et respire par son échelle.
- **Chargement** : à l'arrivée d'une âme, ses deux images sont demandées en arrière-plan (`ResourceLoader.load_threaded_request`)
  et posées dès qu'elles sont prêtes, pendant le glissement d'entrée. Mesuré sous Xvfb (llvmpipe, deux passes) : 0,4 ms en
  moyenne et 0,8 à 1 ms au pire restent sur le fil principal ; l'image est affichée 2 à 3 images au plus après
  l'installation de l'âme, bien avant la fin du glissement (0,9 s, 0,18 s au plus rapide). L'aura, les signes et le « ? »
  attendent l'image : en mouvements réduits, sans glissement, l'âme apparaît d'un bloc quelques images après avoir pris sa
  place. En headless
  (tests), le chargement est direct (le rendu factice refuse les textures créées par un autre fil) : 10 à 14 ms en moyenne
  pour les deux images d'une âme, 13 à 17 ms au pire (jusqu'à 19 et 37 ms quand la machine est chargée). `ensure_loaded()`
  force ce chargement direct là où l'âme doit être visible tout de suite (écran titre, captures).
- **Mémoire** : import sans perte, avec mipmaps (RGBA8 en mémoire vidéo). Une âme (deux images) : 2,1 Mo en moyenne, 3,05 Mo
  au plus (l'ours, 508 × 562 px), 1,3 Mo au moins (Léo). Le cache garde les 4 dernières âmes (`CACHE_MAX`) : 8,3 Mo en
  moyenne, 11,6 Mo au pire ; une âme sortie du cache est libérée dès qu'elle n'est plus à l'écran. Sur disque : 17,2 Mo de
  PNG (150 fichiers), 22,3 Mo une fois importés (`.godot/imported`).
- **À surveiller** : une âme ordinaire ne revient jamais parmi les six dernières montrées (`RECENT_MAX` 6 > `CACHE_MAX` 4) :
  elle n'est presque jamais déjà dans le cache, chaque arrivée relit ses deux images, et c'est le chargement en arrière-plan
  qui rend cela indolore. Ne pas le remplacer par un chargement direct au guichet (10 à 17 ms d'un coup : une image sautée).
  Si un jour les âmes doivent se suivre sans glissement, précharger la suivante avec `SpiritView.request(id)`.

## Objets (images V3), mesures du 7 déc.
Les 75 objets (60 ordinaires, 15 de dossier) sont des images : trois PNG par objet, produits par
`dev/styles/v3_src/export_objets.py` : `art/objets/<id>.png` (posé) et `<id>_b.png` (brisé) en 256 px, `grand/<id>.png`
en 512 px pour l'Atelier. `item_view.gd` ne dessine plus rien par code et ne cuit plus rien (`bake_cache` reste, sans
effet, parce que `Counter` le règle). Les estimations « objets vectoriels » du budget par scène plus haut datent d'avant :
un objet est 1 quad, en logiciel comme sur GPU.

- **Coût par image** : un objet, c'est son image (1 quad), plus le halo en UNE texture de 64 px partagée (survol, flash
  d'erreur, objet de dossier) et l'étiquette quand elle est montrée ; rien ne se redessine tant que l'état ne change pas.
  `frame_bench` (headless, détail 1) : 0 à 1 µs par `_draw` d'`ItemView`, 2 µs pour une passe sur tout le tapis (avant :
  0,5 à 1,5 ms par objet). Banc isolé sous Xvfb (llvmpipe, 12 objets sur un fond uni, trois passes) : 13 draw calls et
  26 primitives en tout, surcoût de 2,2 à 4,2 ms par image pour les 12 objets ; autant qu'avec l'ancienne cuisson (1 quad
  par objet), sans son coût à chaque nouvelle âme, et loin des ≈ 7 ms du dessin par code non cuit. Comptoir entier
  (10 objets visibles) : 26 à 27 ms par image tapis à l'arrêt, 26 à 31 ms tapis qui défile.
- **Machine pas calme** pendant ces mesures : charge 3,9 au départ, jusqu'à 10,7 (8 cœurs, d'autres Godot et des
  compilations en parallèle). Le fond seul a peu varié (11,4 à 11,7 ms), le surcoût des objets beaucoup : ces chiffres
  donnent un ordre de grandeur, à refaire sur machine calme avant d'en tirer plus.
- **Chargement** : direct (`load`), à la première apparition de chaque image, puis plus jamais pour les images posées.
  Banc isolé, 12 objets jamais vus d'un coup : +24 à 31 ms répartis sur les 8 images suivantes, pire image 50 à 56 ms ;
  déjà vus : rien de mesurable (−14 à +2,5 ms, du bruit). Au comptoir, une nouvelle âme (distribution + 8 images) :
  212 ms en moyenne sur les 10 premières, 203 à 208 ms ensuite, soit à peu près le prix de 8 images ordinaires ; pire
  image 39 à 48 ms, sous le pire du tapis à l'arrêt (54 à 56 ms). Les premières apparitions coûtent donc 4 à 10 ms de
  plus par âme, réparties, et seulement tant que tous les objets n'ont pas été vus une fois.
- **Mémoire** : import sans perte, avec mipmaps (RGBA8 en mémoire vidéo) : 349 Ko par image de 256 px, 1,4 Mo par image
  agrandie, 16 Ko pour le halo. Les images posées restent en cache toute la session dès qu'elles ont été vues (26 Mo au
  plus pour les 75) ; les brisées et les agrandies ne restent que tant qu'un objet les montre. Sur disque : 13,5 Mo de
  PNG (225 fichiers), 15,8 Mo une fois importés.
- **À surveiller** : ce premier chargement était synchrone. Depuis le 11 déc., `ItemPrefetch` (enfant du guichet) charge
  en arrière-plan, une à une, les 75 images posées dès la création du guichet (`ResourceLoader.load_threaded_request`,
  comme `SpiritView`) et les garde ; rien en headless (le rendu factice refuse les textures créées par un autre fil) : les
  objets s'y chargent à leur premier dessin. Les images brisées et agrandies restent chargées au moment où l'objet se
  brise (voir « Bureau au pire » plus bas). Une image absente est signalée une fois (`push_error`) ; brisée ou agrandie
  absente, l'image posée la remplace.

## Décor (le sous-sol V3 et son cycle jour/nuit), mesures du 7 déc.
Le décor est fait d'images : 32 PNG dans `art/decor/`, au double de la taille du jeu, produites par
`dev/styles/v3_src/export_decor.py` avec leur table `scripts/art/decor_data.gd` (places, zones cliquables, cycle, échelle
des âmes trop larges au guichet). `Background`, `Counter` (sa partie décor) et `AmbientFx` ne dessinent plus le décor par code.

- **Couches** : derrière l'âme (`Background`), `fond_haut` opaque (1 quad, matériau sans mélange
  `Background.opaque_material()`, teinte de l'heure par `modulate`) ; la vitre du soupirail (≤ 9 petits quads : un ou deux
  ciels fondus, étoiles, soleil ou lune, deux nuages, herbe), redessinée à 10 Hz (2 Hz en mouvements réduits) ; le dessus
  (≤ 9 quads : vitrage, carré de soleil, horloge, chat qui respire, trois « z », halo et lampe du guichet), à 20 Hz (4 Hz en
  mouvements réduits), et à chaque image pendant le balancement de la lampe (4,5 s au plus). Devant l'âme (`Counter`) :
  `fond_bas` opaque (1 quad, teinte par `modulate` : rien n'est redessiné quand l'heure change) ; les achats (flaque de la
  lampe, plante, chat de bureau, tasse et trois filets de vapeur : ≤ 7 quads), à 20 Hz seulement si la tasse ou le chat sont
  là, à chaque image pendant la caresse ; bouton rond, bras (3 quads) et joints du tapis (1 `draw_multiline`) avec le reste de
  `_paint_dynamic`. `AmbientFx` : 25 grains de poussière à 15 Hz, rien d'autre.
- **Pixels** : les deux fonds opaques couvrent la zone de jeu une seule fois (880 × 720, sans mélange) ; aucune couche
  translucide plein écran (la teinte de l'heure est un `modulate`, gratuit). Le plus grand quad translucide est le halo de
  la lampe (330 × 235 px, 0,08 plein écran) ; tout le reste est petit.
- **FPS réels** (`dev/fps_bench` sous Xvfb, llvmpipe, qualité 1, cuisson, `max_fps` 0 ; machine pas calme, charge 2,6 à
  4,8 sur 8 cœurs) : le jour, début de partie 67,6 FPS (14,8 ms par image, pire 22 ms), belle partie 68,6 FPS (14,6 ms,
  pire 52 ms). La nuit (phase imposée 0,74 : lampe à fond, halo, étoiles, lune, poussière la plus visible) : 68,0 et
  72,0 FPS (14,7 et 13,9 ms, pire 16 à 17 ms). Le cycle ne coûte rien de mesurable. Les écrans ouverts (Atelier, Registre,
  Réglages : 21 à 34 FPS dans les deux passes) ne dépendent pas du décor.
- **Mémoire** : import sans perte, avec mipmaps (filtre linéaire avec mipmaps : rien ne scintille quand la fenêtre est plus
  petite que 1280 × 720). En mémoire vidéo, 17,9 Mo au plus (RGBA8 et mipmaps) : les deux fonds 6,9 et 5,9 Mo, le halo
  1,6 Mo, chacune des autres images moins de 0,5 Mo ; chargées une fois pour la session (`Background._tex_cache`). Sur
  disque : 3,1 Mo de PNG, 4,1 Mo une fois importés.
- **À surveiller** : ne pas remplacer la teinte de l'heure par un voile plein écran (une couche translucide de plus = 0,7 plein
  écran rasterisé de plus en logiciel) ; ne pas redessiner `fond_haut`/`fond_bas` (une teinte qui change passe par
  `modulate`). Si la vitre ou le dessus devaient s'animer plus vite, garder la cadence : 20 Hz suffisent à des mouvements de
  quelques pixels par seconde.

## Bureau au pire : les à-coups, mesures du 11 déc.
Sur le PC du joueur (`fps_bureau -- duree=30`), le bureau au pire tenait 60 images/s en moyenne mais avec des à-coups :
1 % les plus lentes 54,7 images/s, pire image 34,5 ms, scripts et dessins 30,3 ms au pire (7,1 ms tout éteint). Le
traceur `dev/pics_bureau` (pour chaque image : `_process` par nœud, `_draw` par nœud, caches d'images qui grandissent)
en a donné les causes, toutes côté processeur :

- **Des images chargées pendant le jeu**, à leur premier dessin : les pièces d'un stagiaire ou d'un accessoire pas encore
  vu (une image de 12 à 23 ms en headless, 4,4 ms sous Xvfb), le ciel du moment suivant (la nuit : 17 à 20 ms), un palier
  neuf d'une marque d'étage, le battant de la porte des âmes, le tableau de la Bourse. Tout est maintenant chargé dans les
  `_ready`, pendant la création de la scène qui fige déjà l'écran (≈ 0,8 s) : ≈ 30 ms de plus.
- **Le rhabillage des onglets du bas** à chaque alerte (une note de service allume le Registre) : dix onglets × neuf
  surcharges de thème, le bouton refaisant son thème et son texte à chacune (une image de 10 à 13 ms). `Papier.tab_style`
  groupe ses surcharges (`begin_bulk_theme_override`) : un seul changement par onglet.

Mesure de référence pour le PC : `fps_bureau` **en headless** suit le chemin d'une vraie carte (qualité 2, sans cuisson,
redessins à chaque image), à 60 images/s ; sous Xvfb, le rendu logiciel (25 à 32 ms par image) cache tout. Avant → après,
mêmes conditions (i5-10310U, deux lancements chacun) : 1 % les plus lentes 57,3 et 58,0 → 59,1 et 58,8 images/s ; pire
image 22,7 et 20,9 → 17,3 et 18,8 ms ; scripts et dessins au pire 22,7 et 20,7 → 16,7 et 14,4 ms ; en moyenne ≈ 4,9 ms
avant comme après. `fluidite_test` garde ces acquis (rien ne se charge pendant vingt secondes au pire ; un onglet rhabillé
en un seul changement de thème).

Restent, en servant des âmes à la chaîne (`pics_bureau servir=2.5`, sous Xvfb) : l'objet qui se brise (son image brisée
et sa grande image ne sont pas gardées, la vue de l'Atelier est refaite à chaque travail : 9 à 12 ms), la fiche d'âme et
le calque des tampons à l'arrivée d'une âme (2 à 7 ms), la note de service (≈ 5,5 ms en headless). Pour la moyenne : la
bulle de l'âme redessinée à chaque image tant qu'elle est là (≈ 0,7 ms en headless), le tableau de la Bourse pendant la
craie (≈ 0,6 ms).
