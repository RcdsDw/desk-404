class_name Ui
extends RefCounted
## Polices et constantes d'interface partagées.
## - title : Special Elite (machine à écrire) — titres, tampons, étiquettes de formulaire.
## - body  : Patrick Hand (écriture manuscrite) — texte courant, nombres, boutons.
## - hand  : Caveat — annotations griffonnées, petites notes.

static var title: Font = load("res://fonts/SpecialElite-Regular.ttf")
static var body: Font = load("res://fonts/PatrickHand-Regular.ttf")
static var hand: Font = load("res://fonts/Caveat.ttf")

## Zone de contenu d'un écran plein (Atelier, Compétences, Dossiers, Options) : Rect2 relatif à l'overlay.
const VIEW_RECT := Rect2(24.0, 84.0, 832.0, 612.0)
