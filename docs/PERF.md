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
  objets du tapis deviennent 12 quads au lieu de ~150 commandes ; à faire quand le dessin des icônes sera figé.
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
| `item_view.gd` (tapis) | 6 à 12 objets × ~15 formes (contour, hachures, reflets) re-rasterisés à chaque image (≈ 7 ms mesurés plus haut) | ~7 ms logiciel | mode `bake_cache` (activé par `Counter` sur les objets du tapis) : icône cuite UNE fois par (objet, brisé, spécial) via `BakedLayer`, puis 1 quad ; survol/flash/étiquette restent vectoriels et modulent la texture. Inactif sur GPU en qualité 2 (`Sketch.bake_static` faux) et en headless |
| `item_view.gd` `_hatch`/`_arc_hatch` | 3 à 14 `draw_line` par appel (autant de commandes) | ~10 commandes/objet | un seul `draw_multiline` |
| `counter.gd` `_process` | `_dyn_layer.queue_redraw()` à chaque image même à l'arrêt (bouton, jauge, pointillés, tampons, bourse, texte) | ~0,3-0,6 ms script + ~40 commandes/image | redessin par image seulement si le tapis bouge / bras / appui ; sinon 10 Hz |
| `counter.gd` décor | plante/mug/chat redessinés à chaque image (formes `Sketch.shape` + polylignes) | ~0,3 ms + ~25 commandes | 20 Hz (image par image pendant la caresse du chat) |
| `spirit_view.gd` | `_draw` ~150 commandes (corps, polygone à couleurs de sommets + grain, aura, visage) à chaque image sur GPU | ~1-2 ms script GDScript | 30 Hz (20 Hz en logiciel) ; le mouvement le plus rapide (bouche, sin 6t) reste fluide |
| `ambient_fx.gd` | redessin à 60 Hz de ~60 commandes pour des mouvements de 2-6 px/s | ~0,2 ms | 15 Hz |
| `workshop_view.gd` `_process` | fond + fragments + stagiaires redessinés à chaque image sur GPU | ~0,5-1 ms (vue ouverte seulement) | plafonné à 30 Hz |
| `workshop_view.gd` `_make_pieces` | jusqu'à 40 essais de découpe (intersections de polygones) à chaque nouveau travail | quelques ms, ponctuel | mémoïsé par (objet, n) : une fois par session ; jamais par image |

### Vérifié, rien à changer
- `main.gd` : HUD à 10 Hz, `Label.text` identique ignoré par le moteur ; `_sync_notes` par image alloue un petit tableau (négligeable, à regrouper à 10 Hz si un profil le montre).
- `background.gd` : cuit (1 quad en logiciel), aucun `_process`. `floor_row`, vues d'écrans : cadencées et arrêtées si cachées (déjà fait).
- `game.gd` `_process` : `total_prod()` mis en cache par image (≈ 8 `BigNum` : < 0,1 ms). Un tick à pas fixe n'apporte rien : le coût est négligeable et la précision de l'idle ne change pas.
- `project.godot` : `max_fps=60` déjà présent ; V-Sync par défaut du moteur (activé) : ne rien ajouter.
- Dessin des objets (`_hatch`) et des fantômes (hachures d'ourlet `draw_multiline`, 1 commande) : peu coûteux ; le coût vient du nombre de redessins, d'où le cache.
- Pas de pooling nécessaire : les 12 `ItemView` du tapis sont déjà réutilisés ; les textes flottants sont rares.

### Budget par scène (cible 60 FPS ; « script » = GDScript par image, « cmd » = commandes Sketch/draw par image après correctifs, estimation)
| scène | script | cmd (logiciel, qualité 1, cuisson) | cmd (GPU, qualité 2) | pixels : plein-écrans rasterisés |
|---|---|---|---|---|
| Écran titre | < 1 ms | < 30 | < 60 | ≤ 1,3 |
| Comptoir (idle, tapis à l'arrêt) | ≤ 3 ms | ≈ 20 (décor 1 quad, couche statique 1 quad, 6 objets visibles en quads, fantôme à 20 Hz) | ≈ 250 (objets vectoriels, mais redessinés seulement au changement) | ≈ 1,3 (décor + couches cuites + panneau) |
| Comptoir (tapis tenu) | ≤ 4 ms | ≈ 30 (+ pointillés, bouton, jauge par image) | ≈ 280 | ≈ 1,4 |
| Atelier ouvert | ≤ 3 ms | ≈ 50 à 20 Hz | ≈ 120 à 30 Hz | ≈ 1,6 (le calque de vue + le comptoir dessous) |
| Autres écrans (Compétences, Dossiers, Registre, Direction, Coffre, Cycles, Réglages) | ≤ 2 ms | 25-50 (voir tableau plus haut) | 60-370 à 30 Hz | ≈ 1,5 |
Budget global : script ≤ 4 ms + rasterisation ≤ 10 ms en logiciel ; sur GPU l'ensemble tient sous 5 ms. Au-delà de 1,5 plein-écran de pixels par image, la cible 60 FPS n'est plus tenable en logiciel (cf. coût par pixel) : ne pas empiler de nouveaux voiles plein écran.

### Pistes restantes (non faites, par prudence)
- Cuire le fond statique de l'Atelier (bureau, tapis de travail) dans un `DrawLayer(…, true)` séparé des fragments et du texte dynamique.
- Séparer dans `_paint_dynamic` le bouton/le boîtier (rarement changeants) des pointillés du tapis, et mettre en cache `Typewriter.wrap` de la bulle.
- Après le cache des objets : si `Sketch.bake_static` est faux sur un GPU lent (qualité 2 choisie), activer aussi `bake_cache` (condition dans `ItemView._rebuild_bake` : `BakedLayer.available()`).
- Risque à surveiller du cache d'objets : 12 `SubViewport` recréés à chaque nouvelle âme (3 images de repli vectoriel) ; si le journal montre des à-coups au spawn, passer à un cache de textures partagé par (objet, brisé, spécial).
