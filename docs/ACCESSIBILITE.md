# Accessibilité, lisibilité et confort (PHASE 1)

Mesures : `dev/a11y_test.tscn` (headless). Modèle de fond V3 « pire cas réaliste » (voir « Contrastes V3 » plus bas) :
aplat grainé ×0,935, ombre intérieure seulement tout au bord bas-droite, puis voile d'écran violet de 15,5 % (vignette + papier)
posé sur le texte comme sur son fond. Cibles : 4,5:1 (texte courant), 3:1 (≥ 24 px ou ≥ 19 px gras).
`Access` (`scripts/art/access.gd`) fournit `high_contrast`, `reduced_motion`, `load_settings()`, `save_settings()`,
`set_high_contrast(bool)`, `set_reduced_motion(bool)` (sauvegarde dans `user://display.cfg`), `version` (compteur de changement),
et les outils de calcul (`ratio`, `over`, `simulate` pour protan/deutan/tritan).

## Corrigé dans les fichiers de la PHASE 1
| Problème (avant → après) | Fichier |
|---|---|
| Nom des objets : 13 px INK sur STONE sombre 2,65:1 → plaquette crème, INK 14 px, 7,7:1, 2 lignes max | item_view.gd |
| Tampon CLASSÉ sur la remarque : déplacé dans le coin haut droit de la fiche (18 px, 5,2:1), rectangles vérifiés sur 3000 fiches | soul_card.gd |
| Fiche : INK_SOFT 2,6:1 → soft_col (#564a44 en V3) 5,7:1 ; texte ≥ 14 px (avant 12) ; émotion écrite dans l'en-tête ; fiche élargie à 320 px, bas à y ≤ 368 (ne cache plus chat ni plante) | soul_card.gd, counter.gd |
| Mot de service : recouvrait « Fermer » et l'horloge → x 470..730 ; avec un écran ouvert, rangé à droite (x 1000, y 94) ; la bulle de l'âme se place sous lui | memo_slip.gd, main.gd, counter.gd |
| Bulle de l'âme : cachait l'affiche et l'horloge → x 520..756 | counter.gd |
| Consigne : 21 px INK 75 % sur le mur 4,4:1 → plaquette crème 19 px, 7,7:1, entre le chat et l'encrier. **Retirée le 7 déc. 2026** : l'utilisateur ne veut aucune consigne écrite au guichet (la bulle de la première âme suffit) | counter.gd |
| « Avancer » 1,3:1 → plaquette, INK 16 px (**étiquette retirée le 7 déc. 2026** : l'utilisateur ne veut aucun mot sous le bouton rond) ; tampons Rythme/Affinité/Restauré sur bois 1,4:1 → plaquette crème, 4,6 à 5,1:1 (ne se chevauchent plus), puis liseré crème et couleurs `Access.accent_col` / `alert_col` (plus de plaquette) ; Bourse sur plaquette | counter.gd |
| Bourse : couleur seule → initiales J/R/F/E sous les barres | counter.gd |
| HUD : INK_SOFT 2,1:1 → INK 4,9:1 (coin de vignette) ; décor V3 (mur peint sarcelle, plus sombre au coin et la nuit : 3,8:1) → léger liseré crème de 3 px autour des chiffres et des icônes, 7,0:1 | main.gd, hud.gd |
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
Couleurs de texte « vivantes » dans `Access` : `ink_col` (#443b37), `soft_col` (#564a44), `alert_col` (#6c342e),
`accent_col` (#50476f), toutes brunes ou violettes (palette V3, jamais de gris neutre) ; elles basculent en contraste élevé. Toutes les vues ci-dessous les utilisent pour leur texte.
- floor_row.gd : INK 55-60 % (2,0:1) → soft_col ; coût inabordable STAMP 2,0:1 → alert_col sur fond clair (≥ 4,5:1) ; contour 3,2 / 1,6 px (achetable / non) ; plus de rebond en mouvements réduits.
- skill_tree_view.gd, registry_view.gd, dossiers_view.gd, workshop_view.gd, cosmic_view.gd, vault_view.gd, prestige_view.gd, options_view.gd : INK_SOFT et alphas de texte → soft_col, STAMP → alert_col, ACCENT → accent_col ; tailles 11-13 px → 14 px (BONUS OBTENU, CAUSE DU DÉCÈS, FRAGMENTS DE VIE, « Relu… », COMPLET, RESTAURÉ 16 px, « Dossier prioritaire ») ; le tampon RESTAURÉ des cartes ne touche plus le métier ; fonds de rangées sans ombrage (contraste mesuré fiable) ; Atelier : pas de balancement en mouvements réduits.
- overlay.gd : titre réduit automatiquement (30 → 22 px, ≤ 660 px) pour ne jamais toucher « Fermer » ; bouton agrandi (128×42) avec la touche « Échap » indiquée ; fondu/glissement coupés en mouvements réduits ; contour épaissi en contraste élevé.
- background.gd : affiche « Veuillez patienter » 12 px → 14 px INK, affiche agrandie à 84×64 (x 770..854), hotspot et zone protégée des bulles mis à jour.
- spirit_view.gd (refait en style V3 le 7 déc. : les âmes sont des images dessinées) : l'étiquette d'émotion sous l'âme n'existe plus ; l'émotion se lit à la **forme** des huit petits signes autour de l'âme (étincelles pour la Joie, gouttes pour le Regret, losanges pour la Fierté, feuilles pour l'Espoir), la teinte de l'aura n'est qu'un second indice ; « ? » des dossiers en rouge foncé, 4,8:1 sur la crème (`dev/story_test`), couleur d'alerte en contraste élevé ; jauge d'impatience sous l'ourlet, au-dessus de la consigne, qui se lit à sa longueur. Mouvements réduits : image fixe (pose de repos, yeux de base : ni lévitation, ni clignement, ni rebond, ni saut de joie), signes de l'émotion immobiles, « ? » sans respiration. ambient_fx.gd : pas de passage de mouche/papillon en mouvements réduits.
- paper_button.gd (écran titre, pause, parties) : texte désactivé en soft_col, contour fin quand désactivé, pas de décalage au survol en mouvements réduits ; title_screen.gd : charge `Access`, fondus coupés, étiquettes avec la police du jeu.
- equipment_view.gd supprimé (plus aucune référence).
- Audités sans changement nécessaire : pause_menu.gd, recap_view.gd, slot_picker.gd, pause_button.gd (textes ≥ 14 px, INK ou accent_col, ≥ 4,5:1).
Restent volontairement : « A 404 » 9 px sur l'icône du ticket (décor graphique d'objet, pas du texte de lecture) ; les fonds de grain/ombrage varient, contrastes mesurés par calcul uniquement.

## Clavier dans les écrans pleins (audit UI/UX)
Mini-système partagé dans `Ui` (`scripts/art/ui.gd`) : `kb_enable(vue)` (focus à l'ouverture), `kb_nav(event, rects, cur)` (flèches = voisin le plus proche, Entrée/Espace = activer ; la 1re touche n'affiche que l'anneau), `focus_ring` (contour violet foncé 3 px, comme `PaperButton`). Branché sur Réglages (← → règlent un volume), Compétences (la fiche du bas suit le focus), Direction, Dossiers (↑ ↓ défilent le détail), Coffre, Cycles et Atelier (flèches = fragment libre suivant, Entrée = le poser ; `Game.job_piece_placed` une seule fois via `_set_placed(f, true)`). Tant qu'une vue a le focus, le tapis ignore Espace et → (`Ui.kb_busy()`). Un clic souris cache l'anneau.

## Icônes de monnaie
Les montants ne portent plus le nom de leur monnaie mais son icône (`scripts/art/currency_icons.gd`, jetons `{ee}` `{pn}` `{tk}` `{se}`).
- Reconnaissables par la **forme**, la teinte n'est qu'un second indice (ΔE ≥ 18 entre aplats sous protanopie, deutéranopie et tritanopie) : éclat pointu à facette, tas de poussière surmonté de trois grains, tampon à poignée, sceau festonné à deux rubans.
- Jamais dessinées sous 16 px ; hauteur accordée au texte (chiffres + 4 à 7 px), centrées sur la hauteur des chiffres, écart fixe d'au moins 4 px avant le montant. Une icône n'est jamais séparée par un retour à la ligne du nom qui la précède ni du montant qui la suit.
- Contraste d'objet graphique (WCAG 1.4.11, 3:1) mesuré par `dev/a11y_test` : contour sur chaque fond où une icône apparaît (mur peint, crème, boutons vert et gris, feuille des écrans, bois de l'établi : 3,3:1 au pire) et contre chacun de ses aplats (facette de l'éclat éclaircie d'un cinquième vers la crème : 3,2:1) ; grains de la Poussière de la couleur du trait ; contour en encre pure en contraste élevé.
- Le nom complet reste accessible : infobulle native au survol de l'icône **ou de son montant** (bandeau de la scène principale : un `Control` transparent par monnaie dans `scripts/ui/hud.gd`, qui porte aussi le nom et le montant pour les lecteurs d'écran ; listes et écrans : `_get_tooltip` + `CurrencyIcons.tooltip_at`), et il est écrit, suivi de l'icône, dans la phrase d'explication de chaque écran (Améliorations, Compétences, Atelier, Direction, Cycles). Les textes narratifs gardent les noms en toutes lettres.
- Bandeau : « icône + total » puis « +X /s » ; pires nombres mesurés (`dev/text_fit_test`, `dev/a11y_test`) : la ligne du total s'arrête à x 370, avant la lampe (x 394) ; les rangées Poussière / Tampons / Sceaux restent au-dessus de la fiche d'âme ; les zones de survol ne se chevauchent pas ; le clic sur le total déclenche toujours la curiosité du compteur.
- Limite : sur les gains flottants, les annonces (mot de service) et l'introduction de l'onglet Améliorations, l'icône n'a pas d'infobulle (texte éphémère ou couche de dessin sans survol) ; le nom y est soit écrit juste avant, soit disponible sur le bandeau.

## Voix des fantômes
Pendant que la bulle s'écrit, l'âme babille : de petites syllabes incompréhensibles, graves et douces (≈ −25 dB RMS, rien au-dessus de
4 kHz), espacées d'au moins 60 à 90 ms, muettes sur les espaces et dans les didascalies. Ce son n'apporte aucune information : tout est
écrit dans la bulle. Réglage « Voix des fantômes » (Réglages, activé par défaut, enregistré dans `user://settings.cfg`) pour le couper
sans toucher au reste des effets sonores.

## Contrastes V3 (7 déc.)
Modèle de fond de `dev/a11y_test` refait d'après le rendu V3 (`Sketch.paint`, `Sketch.grain_texture`, `main._add_paper_effects`) :
- aplat éclairci de ×1,045 puis multiplié par le grain ; le grain de la texture va de 0,923 à 0,991 (moyenne 0,958), le modèle
  prend 0,935 (98 % des pixels sont plus clairs) ;
- ombre intérieure violette : une bande de 7 px au plus le long des bords bas et droit (30 % sur le bord, rien au bout), où aucun
  texte ne descend (marges intérieures plus larges) : elle ne compte qu'au-delà de 85 % de la position vers le bord ;
- voile d'écran (calque 80, par-dessus le texte ET son fond) : papier violet ≤ 4 % et vignette violette ≤ 12 % sur les bords ;
  chaque couple est mesuré sans voile et sous le voile le plus fort (15,5 %), on garde le pire ;
- mur du décor : pixels de l'image `art/decor/fond_haut.png` autour du point mesuré (2 % extrêmes écartés), sous les quatre
  teintes de l'heure (jour, soir, nuit, aube).

Résultats (7 déc.) : 83 couples « après » sur 86 passent, au plus juste : texte secondaire sur gris clair 4,6:1, onglet ou lot actif
4,7:1 (fond lilas éclairci : `ACCENT.lerp(CREAM, 0.62)`, comme les PaperButton), étage verrouillé 4,6:1 (fond PAPER_DARK).
Restent 3 couples insuffisants, dans counter.gd (tampons du bureau, texte à 90 % sur leur liseré crème) : « Rythme » et
« Restauré » `ACCENT.darkened(0.3)` 4,1:1 → `ACCENT.darkened(0.37)` ou `Access.accent_col` (4,6:1) ; « Affinité »
`STAMP.darkened(0.4)` 4,4:1 → `STAMP.darkened(0.42)` (4,6:1) ou `Access.alert_col` (5,2:1). Contraste élevé vérifié à
l'écran sur l'Immeuble, les Compétences et les Réglages : texte plus sombre, fonds de lecture plus clairs, cernes ×1,5.

## Test et limites
Les rapports du test sont des estimations par calcul (pas d'image) : grain et voile varient d'un pixel à l'autre, le contraste
réel est entre le « pire cas » du modèle et le calcul « moyen » (mesuré sur capture : fond de fiche ≥ 0,78 de luminance, soit
≥ 7:1 pour le texte secondaire au milieu de l'écran).
Faits importants à vérifier à l'écran : voir le rapport final.
