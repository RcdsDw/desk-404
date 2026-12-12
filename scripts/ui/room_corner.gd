class_name RoomCorner
extends Control
## Le coin de la pièce que découvre le registre replié (11 déc. 2026, A-DECIDER 4 : « Oui, avec l'habillage du nouveau
## coin ») : la pièce du guichet continue de x = 880 au bord droit de l'écran, et ce coin est le coin d'attente du
## sous-sol. Enfant de Background, juste après le fond du décor : derrière l'âme et tout le reste.
##   - fixe : une image opaque (`coin_fond` de DecorData : mur rayé, lambris, carrelage, le tuyau qui tourne au coin, le
##     tapis roulant, et le coin d'attente : trois sièges, un tableau de liège, une fontaine à eau, un portemanteau, un
##     petit tapis) et son raccord fondu sur le décor (`coin_raccord`, x 856..880 : aucune couture ne se voit) ;
##   - à chaque étage acheté, une déco de plus (FloorMarks, plan « coin », table `FloorMarksData.CORNER`), posée par les
##     stagiaires (OfficeCrew, plan « coin ») quand le coin se voit (`wait_for_view`) ;
##   - par-dessus, la trappe des réserves (`coin_tunnel`, au bord droit : TrappeData.RECT ; 12 déc., agent trappe) : un
##     capot posé sur le tapis, d'où sortent les objets, par le rideau de son flanc gauche. Registre replié, ils
##     remplissent tout le tapis jusqu'à ce rideau (TapisReplie : la découpe des objets va jusqu'à TrappeData.MOUTH_X, la
##     boucle du tapis s'allonge) ; Counter y fait défiler les joints jusqu'au pied du rideau (TrappeData.SEAM_XL).
## Rien n'est redessiné : des images posées comme des nœuds, teintées à l'heure de la pièce par Background. Rien
## d'important sous la languette du registre replié (x 1232..1280 : un bout de mur, de tapis, un pied du portemanteau),
## rien de cliquable dans tout le coin ; aucune information de jeu n'est seulement ici (le coin est caché quand le
## registre est ouvert).
##
## POINT D'ACCROCHE pour le registre replié : `Background.corner_shown`. Faux (par défaut) : le registre est ouvert, il
## couvre le coin ; on ne le dessine pas, le trait de séparation de la pièce est là et les décos du coin apparaissent
## d'un coup. Vrai : le coin se voit (le mettre à vrai dès que le registre commence à se replier, à faux quand il est de
## nouveau ouvert) ; plus de trait de séparation, les stagiaires viennent poser les décos du coin.

const X0 := 880.0

## Une déco d'étage gagnée coin caché (on achète registre ouvert : presque toujours) attend qu'il se découvre, et son
## stagiaire vient alors la poser. Faux : elle paraît d'un coup, sans personne. Chargement, réincarnation, mouvements
## réduits : posées net dans les deux cas.
static var wait_for_view: bool = true

var _fond: TextureRect
var _raccord: TextureRect
var _tunnel: TextureRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280.0, 720.0)
	_raccord = _image("coin_raccord")
	_fond = _image("coin_fond")
	_fond.material = Background.opaque_material()
	add_child(ExitDoor.new())   # [sortie] la porte de sortie des âmes, sur le mur du fond (scripts/ui/exit_door.gd)
	# les décos des étages et leurs poseurs : rognés au bord gauche du coin (à gauche, c'est le décor du jeu)
	var box := Control.new()
	box.position = Vector2(X0, 0.0)
	box.size = Vector2(1280.0 - X0, 720.0)
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	# [decor] les meubles du coin qui arrivent en cours de partie (DecorPieces), derrière les décos d'étage
	var pieces := DecorPieces.new("coin")
	pieces.position = Vector2(-X0, 0.0)
	box.add_child(pieces)
	if Background.decor_progress:
		var marks := FloorMarks.new("coin")
		marks.position = Vector2(-X0, 0.0)
		box.add_child(marks)
	if OfficeCrew.enabled:
		var crew := OfficeCrew.new("coin")
		crew.position = Vector2(-X0, 0.0)
		box.add_child(crew)
	_tunnel = _image("coin_tunnel")   # devant les décos et les stagiaires : ils sont derrière le tapis
	TrappeData.place(_tunnel)   # [trappe] au bord droit (12 déc.) : les objets sortent de son rideau, à TrappeData.MOUTH_X
	visible = Background.corner_shown
	set_tint(Background.room_tint)


func _process(_delta: float) -> void:
	if visible != Background.corner_shown:
		visible = Background.corner_shown


## La teinte de l'heure (Background, à chaque mise à jour de la sienne) : le fond du coin, son raccord, la trappe.
func set_tint(c: Color) -> void:
	_fond.modulate = c
	_raccord.modulate = c
	_tunnel.modulate = c


func _image(name: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Background.tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = Background.rect_of(name).position
	r.size = Background.rect_of(name).size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r
