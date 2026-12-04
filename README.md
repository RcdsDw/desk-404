<p align="center">
  <img src="icon.svg" alt="Un fantôme derrière son guichet" width="120">
</p>

<h1 align="center">DESK 404</h1>
<p align="center"><em>Le Bureau des Objets Trouvés de l'Au-Delà</em></p>
<p align="center">
  Un petit jeu <strong>idle</strong>, <strong>chill</strong> et <strong>dessiné au crayon</strong>, à l'humour noir tendre.<br>
  Environ 4 à 5 heures d'histoire. Zéro violence. Beaucoup de thé froid.
</p>

---

## Le pitch

Tu es le **Numéro 404**.

Tu ne te souviens de rien, pas même de ton nom. Ça tombe bien : le poste ne demandait pas de références.
Tu viens d'être embauché pour un **stage à durée indéterminée** (la durée n'a jamais été précisée, et il vaut mieux
ne pas poser la question) au guichet du sous-sol d'une administration de l'au-delà : poussiéreuse, sous-financée,
et très attachée à ses tampons.

Ici, les morts perdent des choses. Pas des clés ni des lunettes : **l'objet qui comptait pour eux**. Avant de passer
de l'autre côté, chacun doit repasser par ton guichet pour le récupérer. Il ne te le montre pas, il te le **décrit**,
avec une mauvaise foi remarquable, un certain sens de la digression et un sens de l'humour que la mort n'a
pas entamé. À toi de le reconnaître parmi des dizaines d'objets qui défilent sur un tapis roulant.

Et puis il y a ce **coffre**, tout au fond du bureau du Directeur.
On n'en dira rien. C'est un coffre. Il est fermé. Pour l'instant.

## Ce qu'on y fait

- **Écouter** des fantômes râler, mentir, se souvenir et raconter n'importe quoi sur leur vie, leur mort et leur
  objet perdu. Il y en a *beaucoup*, et ils ne se ressemblent pas.
- **Faire avancer le tapis** en maintenant un bouton, puis automatiser tout ça : moteur, cornet acoustique, bras
  mécanique… jusqu'à ce que le guichet ait presque l'air de tourner tout seul. (Presque.)
- **Recoller les objets brisés** à l'Atelier, avec une équipe de stagiaires squelettes qui ne se plaignent jamais,
  par principe : ils n'ont plus de quoi.
- **Agrandir l'immeuble** étage après étage, jusqu'au bureau de la Direction.
- **Lire des dossiers** : quinze vies racontées par petites touches. D'abord on sourit. Ensuite, un peu moins.
  Et puis on sourit quand même.
- **Fouiller le décor.** Certaines choses réagissent quand on les touche. Certaines choses ronronnent.

Le tout sous une musique douce, avec des sons faits pour être *satisfaisants* : croquants, ronds, un brin
squishy. Le jeu entier a été pensé pour **faire du bien au moral**.

## Installer le jeu

### Windows (le plus simple)

1. Récupère `Desk404.exe`. Le jeu tient en **un seul fichier** : pas d'installateur, pas de dossier à décompresser.
   *(Quand une version est publiée, elle se trouve dans l'onglet **Releases** de ce dépôt. Sinon, fabrique-la
   toi-même : voir plus bas.)*
2. Double-clique dessus.
3. Si Windows affiche « *Windows a protégé votre ordinateur* » : c'est normal, l'exécutable n'est pas signé
   (une signature coûte plus cher qu'un stage). Clique sur **Informations complémentaires**, puis **Exécuter quand
   même**. Le jeu ne fait rien de louche : il dessine, il joue de la musique, et c'est tout.

### Linux

```bash
chmod +x Desk404.x86_64
./Desk404.x86_64
```

### Depuis les sources

Tu as besoin de [**Godot 4.7.2**](https://godotengine.org/download) (la version standard, pas besoin de .NET).

```bash
git clone https://github.com/RcdsDw/desk-404.git
cd desk-404
godot --path .          # ou ouvre le dossier dans Godot et appuie sur F5
```

Sur Linux, **`./run.sh`** choisit le meilleur mode d'affichage disponible (Wayland natif en priorité, ce qui évite
parfois un rendu logiciel lent) et t'indique le moteur de rendu trouvé.

### Fabriquer l'exécutable soi-même

```bash
./tools/build.sh --install-templates   # une seule fois : modèles d'export Godot (≈ 1 Go)
./tools/build.sh windows               # → build/windows/Desk404.exe
./tools/build.sh linux                 # → build/linux/Desk404.x86_64
```

Détails dans [`docs/DISTRIBUTION.md`](docs/DISTRIBUTION.md).

### Configuration

Peu exigeante : un processeur double cœur, 2 Go de mémoire et une carte compatible OpenGL 3.3 suffisent. Le jeu
reconnaît tout seul un affichage sans carte graphique et allège ses dessins en conséquence.

## Comment jouer

Tout se fait à la souris. Quelques raccourcis pour les pressés :

| Touche | Action |
|---|---|
| **Espace** ou **→** (maintenu) | Faire avancer le tapis |
| **Échap** | Menu pause (ou fermer l'écran ouvert) |
| **1** / **2** | Onglets Immeuble / Améliorations |
| **X** | Changer le lot d'achat (×1, ×10, ×100) |
| **E**, **W**, **K**, **D**, **R**, **O** | Registre, Atelier, Compétences, Dossiers, Direction, Réglages |
| **F11** | Plein écran |
| **F3** | Afficher les images par seconde |

Au début : clique sur le fantôme pour l'écouter, maintiens le bouton rond pour faire défiler le tapis, et clique
sur l'objet qui correspond. Si tu as un doute, insiste auprès du fantôme pour un indice plus précis (il s'agace,
mais il répond). Le reste, tu le découvriras en achetant des choses, ce qui est le principe d'un idle.

**Sauvegardes** : trois emplacements, enregistrés automatiquement (et quand tu quittes). Windows :
`%APPDATA%\Desk404\`, Linux : `~/.local/share/Desk404/`.

**Accessibilité** : mode **contraste élevé** et **mouvements réduits** dans les paramètres, textes de lecture
d'au moins 14 px, raccourcis clavier pour l'essentiel.

## Pour les curieux

- Moteur : **Godot 4.7** (GDScript). Tout est **dessiné par code** (style crayon : grain, hachures, reliefs), la
  musique et les sons sont **synthétisés par code** (`tools/make_audio.py`). Aucune image importée.
- La batterie de tests tourne **sans fenêtre** : `godot --headless --path . res://dev/narrative_test.tscn`
  (voir [`CLAUDE.md`](CLAUDE.md) pour la liste).
- Documentation : [`docs/NARRATION.md`](docs/NARRATION.md) (attention, **spoilers à tous les étages**),
  [`docs/CONTRAT.md`](docs/CONTRAT.md), [`docs/PERF.md`](docs/PERF.md), [`docs/ACCESSIBILITE.md`](docs/ACCESSIBILITE.md).
- Licences des composants tiers (Godot, polices) : [`THIRD_PARTY_LICENSES.txt`](THIRD_PARTY_LICENSES.txt).

---

<p align="center"><sub>
  Aucun fantôme n'a été maltraité pendant la fabrication de ce jeu.<br>
  Un ou deux ont été légèrement contredits.
</sub></p>
