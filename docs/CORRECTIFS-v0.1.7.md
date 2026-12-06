# Desk 404 — correctifs de la v0.1.7

Retour de jeu : des indices ambigus (peluche et marionnette sur « petit bonhomme de chiffon », épingle de cravate refusée sur « long avec un petit truc au bout »). Audit de fond mené par quatre revues (indices, gameplay, interface, textes et plaisir de jeu). Tout a été vérifié en `--headless` avec Godot 4.7.2 : `clues_test`, `looks_test`, `belt_test`, `text_fit_test`, `flow_test`, `narrative_test`, `menu_test`, `ui_test`, `a11y_test` → 0 problème. Aucun test n'a ouvert de fenêtre : le rendu visuel et le son n'ont pas été vérifiés à l'œil ni à l'oreille.

## 1. Indices ambigus (le retour du joueur)
- **Cause** : le tapis mêle des intrus de même émotion, et plusieurs objets partageaient les mêmes mots (ours et marionnette « en chiffon », épingle, plume et épée « longues et fines »).
- **Tapis** : nouvelle liste `ItemsData.CONFUSABLE` (42 paires symétriques, objets de dossier inclus) et `ItemsData.confusable(a, b)`. `Counter._build_belt` n'y place jamais l'objet attendu avec un objet confondable.
- **Textes** : environ 130 variantes d'indices réécrites (`clues_data.gd`) avec un trait physique ou d'usage net :
  - Marionnette : bois, fils, poignet. Ours : poil ras, museau, fourrure.
  - Épingle de cravate : perle, nœud de soie, col, chemise. Plume : tube creux, trempée dans l'encre. Épée : longue lame, garde en coquille.
  - Autres paires : billets train / avion / loterie, tasse / coupe, chapeau de fête / couronne, moulin / toupie / cerf-volant, trèfle / pousse, médaille / écusson / blason / chevalière / sceau, gants, réveil / montre.
  - « Tourne-disque » retiré de l'indice du disque rayé (il citait le nom).
- **Tests** : `dev/clues_test` (75 objets, 825 phrases : variantes minimales, nom jamais cité, aucune phrase partagée) et un bloc dans `belt_test` (liste symétrique, aucun objet confondable côte à côte sur 75 cibles × 30 tapis).
- **Restes ambigus connus** : indice précis de la montre arrêtée (dossier 100) proche de la Montre (séparées seulement par le tapis) ; Sceau / Chevalière / Bague de mariage proches par « or, doigt, gravé » ; quelques indices vagues surtout humoristiques (ours, marionnette, pantoufle).

## 2. Bugs de jeu corrigés
- Reprise après sauvegarde : le bonus de réparation (fragments, ×2 dossier) pouvait être perdu, et un prestige à ce moment donnait une récompense gratuite.
- Bouton « Avancer » qui restait bloqué (fenêtre perdue ou écran ouvert pendant l'appui) : le tapis tournait sans fin.
- Bras de saisie : la zone de prise pouvait être sautée à grande vitesse ou à faible cadence ; elle s'adapte maintenant à la vitesse.
- Répliques : le marmonnement d'entrée et « tapis trop rapide » ne couvrent plus le remerciement.
- Double clic : n'est plus facturé comme une insistance, et un même mauvais objet ne compte qu'une erreur.
- Combo : suspendu pendant une réparation (un objet brisé ne tue plus le Rythme sans faute du joueur).
- Changement d'emplacement de sauvegarde : l'état de session (combo, chaîne, buff, cooldown du chat) est remis à zéro.
- Gain hors-ligne : une sauvegarde sans date valide ne produit plus ≈ 56 ans de gains.
- Sauvegarde JSON illisible : copiée en `.corrupt` avant d'être écrasée.
- **Fiches d'âme** : l'objet était borné à 0..7 alors qu'il y a 60 objets ; ≈ 87 % des fiches parlaient de « la pousse ». Étendu à 60 objets, avec deux pools sans accord de genre.
- Clavier **AZERTY** : les raccourcis 1 et 2 (onglets, choix de la fin) lisent la position physique de la touche.

## 3. Interface
- Titre : « Continuer » ne pointe plus vers un emplacement supprimé ; Tab et Entrée n'atteignent plus les boutons cachés derrière le sélecteur.
- Sélecteur d'emplacements : focus clavier à l'ouverture et après suppression, un seul bouton armé à la fois.
- Prestige : le texte annonçait +5 % par Tampon Karmique au lieu de 3 % (lit maintenant la constante).
- Atelier : message du stagiaire assembleur lisible (15 px sur deux lignes). Compétences : noms réduits pour tenir dans la case.
- Pause : le focus revient sur « Reprendre ». Registre : défilement et onglets au clavier, le tapis ignore Espace et → pendant qu'il est ouvert.
- Performance : texte plus découpé à chaque image (fiche d'âme, note de service) ; redessins limités à 4-5 Hz au repos dans une dizaine de vues.

## 4. Textes, plaisir de jeu
- Début de partie : les Éclats d'Éther se dépensent à l'Immeuble ; cliquer sur l'âme l'écoute.
- Explication de la colle dans les deux notes du premier objet réparé ; 13 notes de service d'équipement ajoutées ; une note avec un temps chiffré retirée, deux doublons réécrits ; « ... » remplacé par « … ».

## 5. Non corrigé (à décider)
- **Accessibilité** : achats d'étages et d'améliorations uniquement à la souris (ni clavier ni manette) — gravité haute.
- **Fin** : la touche 2 valide « Le siège » sans confirmation ; le générique n'est pas passable.
- Un objet brisé n'entre dans la sauvegarde qu'après 0,8 s ; un prestige avec un dossier en attente le sert sans restauration.
- Bras de saisie : un raté est silencieux ; l'âme en réparation laisse le guichet à l'arrêt sans consigne (≈ 4,4 s de délai mort par âme avant Tubes).
- Plaisir de jeu (idées sans effet de bord à brancher dans `game.gd` / `counter.gd`) : paliers d'âmes supplémentaires (25, 150, 400, 750, 1 500), de réparations (25, 100), de prestiges et de cycles ; clé `dossier_arrival` ; consigne vers l'Immeuble après la 3e âme ; tirage sans répétition des répliques ; 13 % des accueils commencent par « Bonjour ! ».
- Deux notes se contredisent (« dossier froid : refusé » et « à l'étude »).
- Fond statique de l'Atelier redessiné à 30 Hz (à cuire dans un `DrawLayer`) ; pas d'infobulle sur les monnaies du HUD ; Échap ferme tout le classeur ; `GearButton` est du code mort.
- `econ_bot` non relancé : le calibrage de CLAUDE.md §6 reste à reconfirmer après les corrections de combo et de hors-ligne.
