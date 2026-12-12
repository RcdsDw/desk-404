class_name DossierFolder
extends Control
## Le prochain Dossier Prioritaire, visible avant qu'il arrive : une chemise de carton kraft posée sur la pile de
## formulaires du petit classeur ([decor] depuis le 12 déc. 2026 : la pile a quitté le guichet, le chat dort à sa place ;
## pas de petit classeur, pas de chemise). Elle se remplit à mesure que les âmes sont servies (une feuille glissée de
## plus, puis deux, trois ; presque pleine, elle est nouée et cachetée de cire), sans rien dire de qui sera dedans ni
## quand : ni nom, ni numéro, ni chiffre.
## Quand le dossier part au guichet (son âme est en salle d'attente, au guichet ou à l'Atelier), la chemise s'efface ; elle
## revient vide une fois le dossier restauré. Rien avant l'Atelier (il faut l'Atelier pour qu'un dossier arrive), rien
## quand les quinze dossiers sont restaurés.
##
## Remplissage : k = âmes servies depuis le dernier dossier / seuil garanti (`Game.FIRST_DOSSIER_PITY` pour le premier,
## `Game.DOSSIER_PITY` ensuite), en cinq états : < 20 %, < 40 %, < 60 %, < 80 %, puis cachetée. Un dossier peut aussi
## arriver plus tôt, par chance (`rare_soul_chance`) : la chemise part alors à moitié pleine.
## Images : art/directeur/chemise_0..4.png (source dev/styles/v3_src/chemise_dossier.py), au double de la taille du jeu,
## toutes dans le même cadre `FRAME`. Enfant de `Counter`, posée juste après le devant du décor : les objets, la fiche
## d'âme et le tapis passent devant ; teintée selon l'heure. Fondu (pas de mouvement) entre deux états ; mouvements
## réduits : changement net.

const FRAME := Rect2(758.0, 268.0, 84.0, 30.0)      # cadre des images, en pixels du jeu
const HIT := Rect2(764.0, 269.0, 70.0, 32.0)        # zone de survol (infobulle) : la chemise et ses feuilles
const TEX := "res://art/directeur/chemise_%d.png"
const STATES := 5
const FADE := 0.35

var shown_state: int = -1         # état affiché (-1 : chemise absente)
var _from_state: int = -1         # état d'avant, pendant le fondu
var _fade: float = 1.0            # 0 → 1 : fondu de `_from_state` vers `shown_state`
var _tex: Array[Texture2D] = []
var _tint_seen: Color = Color(0, 0, 0, 0)
var _acc: float = 1.0


func _init() -> void:
	position = HIT.position
	size = HIT.size
	mouse_filter = Control.MOUSE_FILTER_PASS
	for i in STATES:
		var path := TEX % i
		_tex.append(load(path) as Texture2D if ResourceLoader.exists(path) else null)


## État voulu maintenant : -1 (pas de chemise) ou 0..4.
static func wanted_state(counter: Node) -> int:
	if Game.levels[Game.F_WORKSHOP] < 1:
		return -1
	if not DecorPieces.shown("classeur_petit"):
		return -1   # [decor] sa pile de formulaires est sur le petit classeur, qui arrive en cours de partie
	var nxt := DossiersData.next_undone(Game.dossiers_done)
	if nxt.is_empty():
		return -1
	if counter != null and counter.has_method("_dossier_pending") and bool(counter.call("_dossier_pending", int(nxt["id"]))):
		return -1   # le dossier est parti au guichet : sa chemise avec lui
	var pity := Game.FIRST_DOSSIER_PITY if Game.dossiers_done.is_empty() else Game.DOSSIER_PITY
	var k := clampf(float(Game.souls_since_dossier) / float(maxi(pity, 1)), 0.0, 1.0)
	return mini(floori(k * 5.0), STATES - 1)


func _process(delta: float) -> void:
	# l'état ne change qu'à une âme servie ou appelée : 5 fois par seconde suffisent
	_acc += delta
	if _acc >= 0.2:
		_acc = 0.0
		var want := wanted_state(get_parent())
		if want != shown_state:
			_from_state = shown_state
			shown_state = want
			_fade = 1.0 if Access.reduced_motion else 0.0
			tooltip_text = Ui.wrap_tip(tip_for(shown_state))
			mouse_filter = Control.MOUSE_FILTER_PASS if shown_state >= 0 else Control.MOUSE_FILTER_IGNORE
			queue_redraw()
	var redraw := false
	if _fade < 1.0:
		_fade = minf(_fade + delta / FADE, 1.0)
		redraw = true
	var tint := Background.room_tint
	if not tint.is_equal_approx(_tint_seen):
		_tint_seen = tint
		redraw = true
	if redraw:
		queue_redraw()


## Infobulle : ce que c'est, et ce qui la remplit ; jamais quand ni qui.
static func tip_for(state: int) -> String:
	match state:
		0:
			return "Le prochain Dossier Prioritaire. La chemise est vide : chaque âme servie y glisse une feuille."
		1, 2, 3:
			return "Le prochain Dossier Prioritaire se remplit. Chaque âme servie y glisse une feuille."
		4:
			return "Le prochain Dossier Prioritaire est presque complet. Il a déjà été cacheté, par optimisme."
	return ""


func _draw() -> void:
	var tint := Background.room_tint
	var at := Rect2(FRAME.position - position, FRAME.size)
	if _from_state >= 0 and _fade < 1.0 and _tex[_from_state] != null:
		draw_texture_rect(_tex[_from_state], at, false, Color(tint, 1.0 - _fade))
	if shown_state >= 0 and _tex[shown_state] != null:
		draw_texture_rect(_tex[shown_state], at, false, Color(tint, _fade))
