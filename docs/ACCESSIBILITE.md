# Accessibilité, lisibilité et confort (PHASE 1)

Mesures : `dev/a11y_test.tscn` (headless). Modèle de fond « pire cas réaliste » : grain ×0,85, ombrage jusqu'à 60 % de
la pente, papier global à 6 %. Cibles : 4,5:1 (texte courant), 3:1 (≥ 24 px ou ≥ 19 px gras).
`Access` (`scripts/art/access.gd`) fournit `high_contrast`, `reduced_motion`, `load_settings()`, `save_settings()`,
`set_high_contrast(bool)`, `set_reduced_motion(bool)` (sauvegarde dans `user://display.cfg`), `version` (compteur de changement),
et les outils de calcul (`ratio`, `over`, `simulate` pour protan/deutan/tritan).

## Corrigé dans les fichiers de la PHASE 1
| Problème (avant → après) | Fichier |
|---|---|
| Nom des objets : 13 px INK sur STONE sombre 2,65:1 → plaquette crème, INK 14 px, 7,7:1, 2 lignes max | item_view.gd |
| Tampon CLASSÉ sur la remarque : déplacé dans le coin haut droit de la fiche (18 px, 5,2:1), rectangles vérifiés sur 3000 fiches | soul_card.gd |
| Fiche : INK_SOFT 2,6:1 → #3f4145 5,1:1 ; texte ≥ 14 px (avant 12) ; émotion écrite dans l'en-tête ; fiche élargie à 320 px, bas à y ≤ 368 (ne cache plus chat ni plante) | soul_card.gd, counter.gd |
| Mot de service : recouvrait « Fermer » et l'horloge → x 470..730 ; avec un écran ouvert, rangé à droite (x 1000, y 94) ; la bulle de l'âme se place sous lui | memo_slip.gd, main.gd, counter.gd |
| Bulle de l'âme : cachait l'affiche et l'horloge → x 520..756 | counter.gd |
| Consigne : 21 px INK 75 % sur le mur 4,4:1 → plaquette crème 19 px, 7,7:1, entre le chat et l'encrier | counter.gd |
| « Avancer » 1,3:1 → plaquette, INK 16 px ; tampons Rythme/Affinité/Restauré sur bois 1,4:1 → plaquette crème, 4,6 à 5,1:1 (ne se chevauchent plus) ; Bourse sur plaquette | counter.gd |
| Bourse : couleur seule → initiales J/R/F/E sous les barres | counter.gd |
| HUD : INK_SOFT 2,1:1 → INK 4,9:1 (coin de vignette) | main.gd |
| Onglet « Améliorations ! » STAMP 3,8:1 → rouge foncé 7,7:1 (le « ! » reste le second indice) | main.gd |
| Améliorations : description 2,6:1 → 6,5:1, interligne 15 → 18 px, plus aucune description coupée (ligne 124 px) ; achetable/non achetable : contour 3,2 px / 1,6 px en plus du vert/gris, coût inabordable 5,4:1 | upgrade_row.gd |
| Intro/fin : INK_SOFT 80 % 2,7:1 → 7,3:1 ; Espace/Entrée passent ; fin : touches 1 et 2 pour le choix | intro.gd, ending_view.gd |
| Bulles de curiosité : ne couvrent plus HUD, fiche, onglets, nav, liste d'étages (144 répliques testées) | easter_eggs.gd |
| Lots d'achat 58×30 → 58×32 ; focus clavier visible (Tab) sur boutons et rouage ; infobulles avec la touche | main.gd, gear_button.gd |
| Flash « mauvais objet » : propriété `flash` dessinée par ItemView (le survol ne le coupe plus) ; survol = voile clair | item_view.gd, counter.gd |

Raccourcis : 1 Immeuble, 2 Améliorations, X change le lot d'achat, E Registre, W Atelier, K Compétences, D Dossiers,
R Direction, O Réglages (si l'écran existe) ; la même touche referme l'écran ; Échap : pause (déjà existant). Aucune touche
Konami (flèches, B, A) ni du mot « chat » (C, H, A, T) n'est utilisée. Désactivés pendant l'intro et la fin.

Mouvements réduits (consommés) : fondu/glissement de la fiche, du mot, de la bulle, de l'âme (entrée/sortie), flottement des
textes, balancements du décor du bureau (plante, vapeur, chat), tampon posé d'un coup, rouage fixe, pas de particules ni de
chat qui court (la bulle s'affiche quand même), fondus de l'intro et de la fin. Contraste élevé consommé : fiche, mot, bulles,
plaquettes, lignes d'amélioration, boutons (contours 3 px).

## PHASE 2 : à appliquer dans les fichiers des autres propriétaires
Mesures actuelles (ratio) → valeur proposée. SOFT = `Color("#3f4145")` (≥ 5:1 sur crème ombré, 7:1 sur PAPER).
Remplacer partout `Sketch.INK_SOFT` en texte de lecture par SOFT, et les alphas de texte par des couleurs pleines.

- **options_view.gd** (à faire en priorité) : ajouter deux cases « Contraste élevé » et « Mouvements réduits » appelant
  `Access.set_high_contrast(b)` / `Access.set_reduced_motion(b)` (valeurs initiales : `Access.high_contrast`, `Access.reduced_motion`,
  appeler `Access.load_settings()` au démarrage si besoin ; cibles ≥ 32 px de haut). Pourcentages INK_SOFT 18 px → SOFT.
- **floor_row.gd** : `draw_string/Sketch.title "Étage verrouillé"` `Color(ink, 0.55)` 2,2:1 → SOFT (5,1:1) ; « Requiert… » `Color(ink,0.6)` 2,4:1 → SOFT ;
  nom court (`data["short"]`) INK_SOFT 15 px 2,6:1 → SOFT ; coût inabordable `Sketch.STAMP` 2,0:1 → `Color("#6c342e")` (5,4:1), et contour du bouton 1,6 px quand inabordable / 3,2 px
  quand achetable (même second indice que UpgradeRow) ; fond verrouillé PAPER_DARK.darkened(0.04) OK ; ligne 108 → conserver.
- **item_view.gd** : fait. Reste : « LOTO » 13 px → 14 px, « A 404 » 9 px (décor d'icône) → ≥ 12 px ou supprimer le texte.
- **background.gd** : affiche « Veuillez patienter » 12 px INK_SOFT sur crème 2,6:1 → 14 px, INK ; agrandir l'affiche (66×58 → 84×60, x 770..854) ; les hotspots `poster` doivent suivre.
- **skill_tree_view.gd** : rangée verrouillée `Color(INK_SOFT,0.6)` 2,1:1 et nom verrouillé 0,75 2,5:1 → SOFT (+ trait pointillé ou cadenas en second indice de l'état verrouillé) ; INK_SOFT 15-17 px → SOFT ; `Sketch.STAMP` en texte → `#6c342e`.
- **registry_view.gd** : onglet inactif INK_SOFT sur PAPER_DARK 2,2:1 → INK ; « Dossier prioritaire » 13 px GOLD.darkened(0.25) 2,9:1 → 14 px, `Sketch.ACCENT.darkened(0.4)`.
- **dossiers_view.gd** : 12 px (BONUS OBTENU, CAUSE DU DÉCÈS, FRAGMENTS DE VIE), « Relu… » 13 px → 14 px ; tampon RESTAURÉ 11 px STAMP 2,2:1 → 14 px + plaquette crème, STAMP.darkened(0.55) ; INK_SOFT → SOFT.
- **workshop_view.gd, cosmic_view.gd, equipment_view.gd, vault_view.gd** : INK_SOFT 16-18 px sur PAPER 3,7:1 → SOFT (7,3:1) ; `Sketch.STAMP` texte sur PAPER 3,4:1 → `#6c342e` ; les « manque de PN » gardent un second indice (le texte lui-même).
- **spirit_view.gd** (auras) : Regret/Fierté ΔE 1,4 en deutéranopie, Regret/Espoir 4,9 en tritanopie. Ajouter un second indice indépendant de la teinte : motif ou forme d'aura par émotion (Joie rayons, Regret gouttes, Fierté étoile, Espoir pousse) et/ou éclaircir Fierté/assombrir Regret dans `ItemsData.EMOTIONS` (écart de luminance ≥ 15 L*).
- **overlay.gd** : le titre long (« Le classeur des Dossiers Prioritaires », ≈ 700 px) touche « Fermer » (x 736) → titre 26 px ou raccourci ; désactiver fondu/glissement si `Access.reduced_motion` (`Access.dur(0.25)`) ; focus clavier sur « Fermer » (Entrée).
- **ambient_fx.gd, spirit_view.gd** : respecter `Access.reduced_motion` (pas de balancement/particules).
- **sketch.gd** : `Sketch.stamp` fixe l'alpha du texte à 0,9 : ajouter un paramètre `plate: bool` pour poser une plaquette crème derrière le tampon (le tampon seul manque de contraste hors fond clair).
- **ui_test.gd** : `_main._gear` n'existe plus (remplacé par `_menu_button`/PauseButton) : à adapter par le propriétaire du test.

## Test et limites
Les rapports du test sont des estimations par calcul (pas d'image) : grain et ombrage varient, le contraste réel est entre « pire cas » et le calcul « moyen ».
Faits importants à vérifier à l'écran : voir le rapport final.
