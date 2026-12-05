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

## PHASE 2 : appliqué
Couleurs de texte « vivantes » dans `Access` : `ink_col`, `soft_col` (#3f4145), `alert_col` (#6c342e), `accent_col` (#4f4a73) ;
elles basculent en contraste élevé. Toutes les vues ci-dessous les utilisent pour leur texte.
- floor_row.gd : INK 55-60 % (2,0:1) → soft_col ; coût inabordable STAMP 2,0:1 → alert_col sur fond clair (≥ 4,5:1) ; contour 3,2 / 1,6 px (achetable / non) ; plus de rebond en mouvements réduits.
- skill_tree_view.gd, registry_view.gd, dossiers_view.gd, workshop_view.gd, cosmic_view.gd, vault_view.gd, prestige_view.gd, options_view.gd : INK_SOFT et alphas de texte → soft_col, STAMP → alert_col, ACCENT → accent_col ; tailles 11-13 px → 14 px (BONUS OBTENU, CAUSE DU DÉCÈS, FRAGMENTS DE VIE, « Relu… », COMPLET, RESTAURÉ 16 px, « Dossier prioritaire ») ; le tampon RESTAURÉ des cartes ne touche plus le métier ; fonds de rangées sans ombrage (contraste mesuré fiable) ; Atelier : pas de balancement en mouvements réduits.
- overlay.gd : titre réduit automatiquement (30 → 22 px, ≤ 660 px) pour ne jamais toucher « Fermer » ; bouton agrandi (128×42) avec la touche « Échap » indiquée ; fondu/glissement coupés en mouvements réduits ; contour épaissi en contraste élevé.
- background.gd : affiche « Veuillez patienter » 12 px → 14 px INK, affiche agrandie à 84×64 (x 770..854), hotspot et zone protégée des bulles mis à jour.
- spirit_view.gd : étiquette d'émotion en toutes lettres sous le spectre (14 px, 1 texte + 1 aplat), jauge d'impatience remontée pour ne pas passer sous la consigne ; ne flotte plus en mouvements réduits. ambient_fx.gd : pas de passage de mouche/papillon en mouvements réduits.
- paper_button.gd (écran titre, pause, parties) : texte désactivé en soft_col, contour fin quand désactivé, pas de décalage au survol en mouvements réduits ; title_screen.gd : charge `Access`, fondus coupés, étiquettes avec la police du jeu.
- equipment_view.gd supprimé (plus aucune référence).
- Audités sans changement nécessaire : pause_menu.gd, recap_view.gd, slot_picker.gd, pause_button.gd (textes ≥ 14 px, INK ou accent_col, ≥ 4,5:1).
Restent volontairement : « A 404 » 9 px sur l'icône du ticket (décor graphique d'objet, pas du texte de lecture) ; les fonds de grain/ombrage varient, contrastes mesurés par calcul uniquement.

## Clavier dans les écrans pleins (audit UI/UX)
Mini-système partagé dans `Ui` (`scripts/art/ui.gd`) : `kb_enable(vue)` (focus à l'ouverture), `kb_nav(event, rects, cur)` (flèches = voisin le plus proche, Entrée/Espace = activer ; la 1re touche n'affiche que l'anneau), `focus_ring` (contour violet foncé 3 px, comme `PaperButton`). Branché sur Réglages (← → règlent un volume), Compétences (la fiche du bas suit le focus), Direction, Dossiers (↑ ↓ défilent le détail), Coffre, Cycles et Atelier (flèches = fragment libre suivant, Entrée = le poser ; `Game.job_piece_placed` une seule fois via `_set_placed(f, true)`). Tant qu'une vue a le focus, le tapis ignore Espace et → (`Ui.kb_busy()`). Un clic souris cache l'anneau.

## Test et limites
Les rapports du test sont des estimations par calcul (pas d'image) : grain et ombrage varient, le contraste réel est entre « pire cas » et le calcul « moyen ».
Faits importants à vérifier à l'écran : voir le rapport final.
