class_name Counter
extends Control
## Le guichet : une âme à la fois. Elle décrit l'objet qu'elle a perdu (indices, pas d'image) ;
## le guichetier le retrouve sur un tapis roulant qui défile. Un objet brisé part à l'Atelier.

signal job_sent
signal egg_triggered(id: String, pos: Vector2)

## STORY : un fantôme de dossier raconte son histoire (lecture obligatoire, une seule fois) ; rien ne presse, rien ne s'use.
enum State { ENTERING, WAITING, REPAIRING, LEAVING, STORY }

const STORY_MIN_READ := 0.35     # une phrase affichée depuis moins longtemps n'est pas sautée (double clic)
const STORY_ASIDE := 45.0        # [banc] personne n'écoute le fantôme d'un dossier, le guichet tourne seul : il se pousse sur le côté
const PATIENCE_TIME := 30.0
const SERVE_PAUSE := 0.3           # l'âme servie s'attarde 0,3 × délai, puis part pendant que la suivante entre
const ANGER_FROM := 0.82           # colère : nulle avant le seuil d'inquiétude de la jauge de patience…
const ANGER_RAMP := 20.0           # … 0,3 quand la patience est à bout, puis pleine en 20 s de retard de plus
const GRIND_TIME := 16.0
const WRONG_PENALTY := 0.12      # part de la patience perdue à chaque mauvais objet
const INSIST_PENALTY := 0.15     # part de la patience perdue pour obtenir l'indice précis
const SPIRIT_REST := Vector2(309.0, 95.0)   # pieds en (439, 370) : sous la lampe du guichet, derrière le plateau (y ≥ 388)
## Le tapis de la planche A validée : il traverse la scène, de x 0 à 880 (dessin et géométrie : DecorData, généré par
## dev/styles/v3_src/export_decor.py). BELT_INNER : la case où défilent les objets ; le bouton rond : centre et demi-côté
## de la zone qu'on tient (hold_zone).
const BELT := Rect2(0.0, 567.0, 880.0, 153.0)
const BELT_INNER: Rect2 = DecorData.BELT_CLIP
const BUTTON_CENTER: Vector2 = DecorData.BUTTON_CENTER
const BUTTON_RADIUS: float = DecorData.BUTTON_RADIUS
const ZONE_X := DecorData.ARM_X    # abscisse (écran) devant laquelle le bras attrape l'objet : sous la pince
const ZONE_HALF := 20.0
const ITEM_W := 120.0
const MAX_BELT := 12
const BUBBLE_X := 532.0          # bulle : x 532..756, y ≥ 112, à droite de l'âme : loin de l'horloge (à gauche)
const BUBBLE_Y := 112.0
const BUBBLE_W := 224.0
## Fiche d'âme (disposition de la planche A) : sous l'horloge et le chat noir (jamais recouverts, même fiche pleine), elle
## ne cache que le bas de la fenêtre et du balancier ; bas ≤ 448, au-dessus du tampon Rythme ; bord droit ≤ 344 (penchée).
const CARD_POS := Vector2(18.0, 238.0)
const FLOAT_FS := 30                    # texte qui s'envole (gain, objet brisé…) : corps et liseré crème
const FLOAT_OUTLINE := 8
const NO_CLUE_LINES := [
	"Attends. Tu ne sais même pas encore ce que je cherche.",
	"Écoute-moi d'abord. Après, tu fouilles.",
	"Pas si vite. Je ne t'ai encore rien décrit.",
	"C'est gentil de chercher. Ce serait plus simple en sachant quoi.",
	"Au hasard, c'est courageux. Demande-moi plutôt.",
]
## Temps de lecture d'une bulle (s) : READ_PAD + longueur / READ_CPS (la machine à écrire tape à 42 car./s, on lit plus
## lentement). Plancher des répliques passagères ; au départ, la bulle reste ouverte jusque-là sans retarder l'âme suivante.
const READ_CPS := 18.0
const READ_PAD := 0.6

var spirit: SpiritView
var card: SoulCard
var belt_clip: Control
var hold_zone: Control
var _static_layer: DrawLayer
var _dyn_layer: DrawLayer
var belt_items: Array[ItemView] = []
var lore: Dictionary = {}
var state: State = State.LEAVING
var target_item: int = 0
var dossier_id: int = -1
var is_broken: bool = false
var spirit_emotion: int = 0
var clue_level: int = 0             # 0 rien dit, 1 indice vague, 2 indice précis
var mistakes: int = 0
var patience: float = 0.0
var bubble_k: float = 0.0
var revealed: bool:
	get:
		return clue_level >= 1

var _clue_sd: int = 0
var _clue_text: String = ""
var _bubble_text: String = ""
var _bubble_typer := Typewriter.new()
var _temp_t: float = 0.0
var _wait_time: float = 0.0
var _idle_time: float = 0.0       # temps réel passé à attendre son objet (Flux Tendu), même quand la patience ne s'use pas
var _impatient_fired: bool = false
var _belt_x := PackedFloat32Array()
var _belt_n: int = 0
var _belt_len: float = 900.0
var _belt_v: float = 0.0           # vitesse actuelle du tapis (px/s), vers la vitesse visée
var _belt_phase: float = 0.0
var _hold_mouse: bool = false
## [bande-annonce] La main fantôme de la bande-annonce (Trailer) tient la poire : le tapis avance comme sous la souris.
var demo_hold: bool = false
var _ear_t: float = 0.0
var _arm_tried: bool = false
var _arm_drop: float = 0.0         # 0 bras relevé, 1 bras abaissé
var _mutter_t: float = 8.0
var _arm_grabbing: bool = false
## La prise de la pince (agent pince) : descente, serrage, remontée ; le tapis s'arrête le temps de la prise.
const ItemFlight := preload("res://scripts/ui/item_flight.gd")
var _arm_tw: Tween
var _arm_hold_t: float = 0.0       # > 0 : la pince tient l'objet, le tapis reste arrêté
var _arm_closed: bool = false      # pince refermée (sur l'objet ou dans le vide)
var _arm_dx: float = 0.0           # décalage de la pince pour se placer devant l'objet choisi
var _arm_carry: ItemView = null    # copie de l'objet que la pince tient
var _arm_carry_y0: float = 0.0     # place de cette copie au moment du serrage (posée sur le tapis)
var _arm_carry_x0: float = 0.0
var _arm_dx0: float = 0.0          # décalage et abaissement de la pince au moment du serrage (l'objet la suit de là)
var _arm_drop0: float = 1.0
var _arm_grip: Vector2 = Vector2.ZERO   # point de prise, dans le repère de la copie : l'objet y reste accroché
var _arm_swing: float = 0.0        # angle de l'objet pendu à la pince (rad)
var _arm_sq: Vector2 = Vector2.ONE # tassement de l'objet serré
var _arm_land_t: float = 0.0       # > 0 : l'objet n'est pas encore dans les mains de l'âme (elle l'attend avant de partir)
const ARM_REACH_L := -18.0         # course du chariot de la pince sous son boîtier (px autour de ARM_X)
const ARM_REACH_R := 24.0
var _arm_void: bool = false        # raté dans le vide : elle se referme trop tôt, au-dessus de l'objet
var _arm_aim: Vector3 = Vector3.ZERO   # cible : x et y du point de serrage, y du haut de l'objet (repère du guichet)
var _arm_w: float = -1.0           # ≥ 0 : la pince se place sur sa cible (0 d'où elle part … 1 dessus) et la suit
var _arm_dx_start: float = 0.0     # son décalage au début de la prise
var _arm_ride: ItemView = null     # la copie de l'objet encore posée sur le tapis : elle avance avec lui
var _arm_ride_gx: float = 60.0     # x de son point de prise, dans son repère
var _arm_coast: bool = false       # la pince serre : elle accompagne le tapis avec l'objet
var _arm_fall: ItemView = null     # l'objet qui a glissé de la pince et retombe : il retrouve sa place sur le tapis
var _arm_brake_t: float = 0.0      # freinage du tapis en cours (s restantes), sa durée et la vitesse de départ
var _arm_brake_d: float = 0.0
var _arm_brake_v0: float = 0.0
var _arm_cap_v: float = -1.0       # ≥ 0 : vitesse que le tapis ne dépasse pas tant que la pince suit l'objet
## Le tapis ne change jamais de vitesse d'un coup pour la pince : il ralentit, s'arrête et repart en douceur, jamais plus
## vite que ne le ferait un arrêt de sa vitesse maximale en ARM_EASE s (smoothstep ; tapis_rythme_test le vérifie image
## par image). S'il ralentit pour que le chariot suive l'objet, il tient cette vitesse jusqu'à la remontée.
const ARM_EASE := 0.3
const ARM_BACK := ARM_EASE         # reprise de vitesse après une prise qui l'a ralenti ou arrêté (s)
var _arm_slow_t: float = 0.0       # temps écoulé depuis le début de la prise
var _arm_slow_d: float = 0.0       # durée du ralentissement (0 : le tapis garde sa vitesse)
var _arm_slow_v0: float = 0.0      # vitesse au début de la prise, et vitesse tenue une fois ralenti (px/s)
var _arm_slow_v1: float = 0.0
var _arm_back_t: float = -1.0      # ≥ 0 : le tapis reprend sa vitesse après une prise qui l'a ralenti (temps écoulé)
var _arm_back_v: float = 0.0       # vitesse d'où il repart
var _arm_luck: float = -1.0        # tirage de la fiabilité de la pince pour ce passage de l'objet (-1 : pas encore tiré)
var _arm_dt: float = 1.0 / 60.0    # durée de l'image en cours, celle dont le tapis avance (les plans de la pince s'y calent)
var _arm_from: float = 0.0         # décalage de la pince au début d'un glissement (dérive à la remontée, retour au repos)
var _arm_drift: float = 0.0
var _arm_fg_rod: TextureRect = null    # la tige et la pince au premier plan, devant les objets, pendant la prise
var _arm_fg_claw: TextureRect = null
var _ghost: SpiritView = null      # l'âme qui part (c'est elle qui reçoit l'objet de la pince)
var _shake_tw: Tween = null        # secousse de l'âme en cours (une nouvelle la remplace)
var _fast_t: float = 0.0
var _fast_said: bool = false
var _click_times: Array[float] = []
var _nudge_ms: int = -100000     # dernier retour léger d'un clic sur l'âme hors attente (pas de spam)
var _press_count: int = 0
var _belt_loop_on: bool = false
var _bubble_drawn: bool = false
var _dyn_acc: float = 0.0          # PERF : cadence de la couche dynamique à l'arrêt
var _dyn_holding: bool = false
var _dyn_corner: bool = false      # [coin] le coin du registre replié se voyait au dernier dessin (joints jusqu'à 1280)
var _replie := TapisReplie.new()   # [trappe] registre replié : les objets sur tout le tapis, jusqu'à la trappe des réserves (enfant)
var _decor_acc: float = 0.0        # PERF : cadence du décor animé (plante, mug, chat)
var _was_holding: bool = false
## Bas du mot de service (0 = pas de mot affiché) : la bulle de l'âme se place en dessous, jamais dessus.
var avoid_top: float = 0.0
var _acc_version: int = 0
var _bubble_y: float = BUBBLE_Y
var _decor_layer: DrawLayer
var board: BoardLettres            # tableau de la Bourse et de la salle d'attente, sur la façade (étage Rêves)
var pear_intern: PearIntern        # la main qui tient la poire (Entraînement automatique)
var _cat_zone: Control           # le chat noir du guichet, une fois le chat acheté : on le caresse
var _tint_seen: Color = Color(-1.0, -1.0, -1.0)   # teinte de l'heure et lampe au dernier dessin du devant du décor
var _lamp_seen: float = -1.0
var _tween: Tween
var _break_tw: Tween
var _resuming: bool = false        # l'âme entre pour reprendre une réparation déjà en cours (sauvegarde)
var _repair_extra: float = 1.0     # bonus de la réparation terminée pendant l'entrée de l'âme
var _clue_ms: int = -100000        # dernier indice donné (évite qu'un double clic accidentel coûte la patience)
var _story_lines: Array = []       # récit du fantôme de dossier, phrase par phrase
var _story_i: int = -1             # phrase en cours (-1 : il a salué et attend qu'on l'écoute)
var _story_idle: float = 0.0       # temps écoulé depuis que la phrase est entièrement affichée
var _story_t: float = 0.0          # horloge du petit chevron « suite »
var _story_aside_t: float = 0.0    # [banc] attente sans écoute, guichet automatique (-1 : il se pousse déjà sur le côté)
var bench: StoryBench              # [banc] le fantôme d'un dossier qui patiente sur le côté
var _story_zone: Control           # la bulle devient cliquable pendant le récit
var fold: StoryFold                # [recit] le récit replié pour laisser voir la scène (coin corné ou languette)
var _bubble_rect: Rect2 = Rect2()  # rectangle de la bulle au dernier dessin
var _forgiven: bool = false        # Formulaire de réclamation : la première erreur de cette âme a été classée sans suite
var screen_open: bool = false      # un écran couvre le guichet (écrit par Main) : les capsules attendent
var _capsules: CapsuleTray         # les capsules de remerciement posées sur le guichet (étage Tubes), jusqu'à trois
var _bubble_marks: Array = []      # mots clés de la bulle (Typewriter.mark_ranges, texte sans crochets) : en rouge
var _gauge_k: float = 0.0          # jauge de la poire : 0 relâchée … 1 appuyée (joueur ou stagiaire)
var _gauge_drawn: float = 0.0
var _was_angry: bool = false       # l'âme s'est fâchée pendant l'attente : elle ronchonne, puis remercie du bout des lèvres
var _grumble_t: float = 0.0        # prochain ronchonnement
var _grumble_n: int = 0            # cran du dernier ronchonnement (0 aucun, 1..3)
var _parting_t: float = 0.0        # temps de lecture qui reste au dernier mot de l'âme qui part (sa bulle reste ouverte)
var _tip_combo: Control            # légendes au survol des tampons Rythme, Affinité, Restauré
var _tip_chain: Control
var _tip_buff: Control
var _tips_acc: float = 1.0
# --- [entree] D'où vient l'âme : par la porte de la salle d'attente (11 déc. 2026) ; les essais du 10 déc. sont gardés --
## Une seule valeur à changer. DOOR (par défaut) : elle entre par la porte de la salle d'attente, au mur du fond à droite
## (SoulDoor : la porte s'ouvre sur l'ombre de la file d'attente, l'âme passe le seuil et vient sous la lampe, la porte se
## referme) ; LEFT : l'arrivée d'avant (elle glisse depuis le bord gauche, par-dessus le mur) ; WINDOW : par la fenêtre, à
## travers la vitre ; COUNTER : elle monte de derrière le guichet ; WALL : elle sort du mur du fond. La durée ne change
## pas (0,9 × délai d'âme). Mouvements réduits : l'âme est posée à sa place (par la porte : elle y paraît en fondu, la
## porte ne bouge pas).
enum Entry { LEFT, WINDOW, COUNTER, WALL, DOOR }
static var entry_style: int = Entry.DOOR
## [bande-annonce] La prochaine âme, imposée une seule fois par la bande-annonce (Trailer) : {emotion, perso, seed, item,
## clue_sd}. Vide (toujours, hors bande-annonce) : l'âme est tirée comme d'habitude.
static var staged: Dictionary = {}
const ENTRY_GLASS := Vector2(95.0, 150.0)    # milieu du haut de la vitre, que la fiche de l'âme ne recouvre jamais (y < 238)
const ENTRY_SMALL := 0.4                      # taille de l'âme dans la vitre : elle vient de loin
const ENTRY_BODY := 105.0                     # milieu du corps de l'âme, au-dessus de ses pieds (son pivot)
const ENTRY_HIDE := 14.0                      # derrière le guichet : le haut de la tête part d'autant sous le plateau
const DOOR_SHOW := 0.2                        # par la porte : l'âme paraît sur le seuil au cinquième du trajet…
const DOOR_LIT := 0.5                         # … et y a pris corps à mi-trajet
const DOOR_FADE := 0.35                       # mouvements réduits : elle paraît à sa place en 0,35 s
const DOOR_AWAY := Vector2(-50.0, -150.0)     # l'âme servie s'élève, à l'écart de la porte (celle qui entre en vient)
var _entry_tex: GradientTexture2D             # la trace pâle laissée sur la vitre ou le papier peint
var _entry_fade: Tween                        # mouvements réduits, par la porte : le fondu de l'âme qui paraît
var _door_show: float = DOOR_SHOW             # part du trajet où l'âme paraît sur le seuil (0 : dès le départ, porte ouverte)
# --- [entree] fin -----------------------------------------------------------------------------------------------------
# --- [porte] L'âme suivante n'entre qu'une fois que l'âme servie a fini de parler et s'en va (11 déc. 2026) ------------
## Question de l'utilisateur sur la capture « ouverte, de nuit » : « l'âme est déjà en train de rentrer que l'autre parle
## encore : c'est normal ? ». C'était le cas à chaque service (dev/porte_mesure : la suivante paraissait sur le seuil
## 0,4 à 0,8 s avant la fin du dernier mot ; au plus vite, elle était même jouable sous la lampe pendant qu'il
## s'écrivait). Une seule valeur à changer :
## HURRY (par défaut) : l'âme servie dit son dernier mot et reçoit son objet porte ouverte (l'ombre de tête attend dans la
##   file), puis elle s'en va et la suivante entre, d'autant plus vite qu'elle a attendu : jouable à l'heure, 1,2 × délai
##   après le service. Le dernier mot s'écrit à 60 car./s, plus vite s'il le faut pour être dit à temps (PARTING_LATE).
## WAIT : la même attente, le dernier mot toujours à 60 car./s : le rythme baisse (dev/porte_mesure).
## OVERLAP : l'ancien chevauchement (la suivante entre pendant le dernier mot).
enum Parting { OVERLAP, WAIT, HURRY }
static var parting: int = Parting.HURRY
const PARTING_LATE := 0.3   # le dernier mot est dit au plus tard (SERVE_PAUSE + 0,3) × délai après le service…
const ENTRY_MIN := 0.6      # … l'âme suivante entre alors plus vite, mais jamais en moins de 0,6 × son trajet visible
const TYPE_DELAY := 0.05    # une réplique commence à s'écrire 0,05 s après avoir été dite
var _late: float = 0.0      # l'âme servie est partie d'autant plus tard qu'avant : l'entrée de la suivante l'absorbe
# --- [porte] fin ------------------------------------------------------------------------------------------------------


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_typer.silent = true

	# le devant du décor (guichet, tapis, ce qui porte le bouton) : une image opaque, copiée sans mélange, teintée selon l'heure
	_static_layer = DrawLayer.new(_paint_static)
	_static_layer.size = size_hint()
	_static_layer.material = Background.opaque_material()
	_static_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_static_layer)
	add_child(DecorPieces.new("bas"))   # [decor] le bas des meubles qu'on voit à côté du guichet (DecorPieces)
	# [etages] prototype : les marques des étages posées sur le guichet (aimant, colle, lettres)
	if Background.decor_progress:
		add_child(FloorMarks.new("devant"))
	# [etages] fin
	# [stagiaires] prototype (allumé par défaut) : les stagiaires squelettes devant la façade du guichet
	if OfficeCrew.enabled:
		add_child(OfficeCrew.new("devant"))
	# [stagiaires] fin
	add_child(DossierFolder.new())   # le prochain Dossier Prioritaire : sa chemise kraft sur la pile du petit classeur
	add_child(ClockCat.new())   # [decor] le chat noir qui dort sur le guichet, sous la lampe (sa flaque l'éclaire)
	_decor_layer = DrawLayer.new(_paint_decor)
	_decor_layer.size = size_hint()
	_decor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_decor_layer)
	_dyn_layer = DrawLayer.new(_paint_dynamic)
	_dyn_layer.size = size_hint()
	add_child(_dyn_layer)

	# la Bourse et la salle d'attente : le tableau en toutes lettres, sur la façade (les objets du tapis passent devant son
	# bas). Un clic sur une colonne choisit l'âme qui passera après celle du guichet.
	board = BoardLettres.new()
	board.visible = Game.levels[Game.F_MARKET] >= 1
	add_child(board)
	board.soul_called.connect(func(i: int) -> void: call_waiting(i))
	Game.waiting_changed.connect(_sync_board)
	_sync_board()
	# la main qui tient la poire (par-dessus le bouton : son doigt appuie dessus)
	pear_intern = PearIntern.new()
	pear_intern.visible = Game.equip_level("moteur_auto") > 0
	add_child(pear_intern)

	# [banc] le fantôme d'un dossier qui patiente sur le côté : derrière le plateau, et derrière l'âme du guichet
	bench = StoryBench.new()
	add_child(bench)
	# l'âme se tient derrière le guichet : dessinée avant tout le reste du comptoir (sa bulle, le plateau, les achats)
	spirit = SpiritView.new()
	spirit.show_behind_parent = true
	add_child(spirit)
	spirit.pressed.connect(_on_spirit_pressed)

	card = SoulCard.new()
	card.position = CARD_POS
	add_child(card)

	# Le tapis : un conteneur qui découpe ce qui dépasse, et des objets qui défilent.
	belt_clip = Control.new()
	belt_clip.position = BELT_INNER.position
	belt_clip.size = BELT_INNER.size
	belt_clip.clip_contents = true
	belt_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(belt_clip)
	_belt_x.resize(MAX_BELT)
	for i in MAX_BELT:
		var v := ItemView.new()
		v.set("label_on_hover", true)   # le nom de l'objet n'apparaît qu'au survol
		v.bake_cache = true   # PERF : icône cuite en texture (rendu logiciel / qualité <= 1), 1 quad par objet au lieu de ~15 formes
		v.pivot_offset = Vector2(60.0, 58.0)
		v.pressed.connect(_on_item_pressed.bind(v))
		belt_clip.add_child(v)
		belt_items.append(v)
	add_child(_replie)   # [trappe] registre replié : la découpe des objets et la boucle suivent le registre (TapisReplie)

	# zone du bouton rond (aucun mot écrit dessus ni dessous) : on le maintient pour faire défiler le tapis
	hold_zone = Control.new()
	hold_zone.position = BUTTON_CENTER - Vector2(BUTTON_RADIUS, BUTTON_RADIUS)
	hold_zone.size = Vector2(BUTTON_RADIUS, BUTTON_RADIUS) * 2.0
	hold_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hold_zone.gui_input.connect(_on_hold_input)
	add_child(hold_zone)

	# le chat acheté, c'est le chat noir qui dort sur le guichet : on le caresse (sans l'achat, son clic reste la curiosité
	# du décor, portée par EasterEggs sous le guichet)
	_cat_zone = Control.new()
	var cat_r: Rect2 = DecorData.HOTSPOTS["ghost_cat"]
	_cat_zone.position = cat_r.position
	_cat_zone.size = cat_r.size
	_cat_zone.gui_input.connect(_on_cat_input)
	_cat_zone.visible = Game.equip_level("chat") >= 1
	add_child(_cat_zone)

	# pendant le récit d'un fantôme de dossier, cliquer la bulle fait aussi avancer l'histoire
	_story_zone = Control.new()
	_story_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_story_zone.gui_input.connect(_on_story_zone_input)
	_story_zone.visible = false
	add_child(_story_zone)
	# [recit] le coin corné (ou la languette) qui replie le récit, puis sa forme réduite : juste au-dessus de la bulle
	fold = StoryFold.new()
	add_child(fold)
	# légendes au survol des tampons d'état : zones transparentes posées sur chaque tampon (textes de FlavorData.STAMP_TIPS)
	_tip_combo = _stamp_tip_zone()
	_tip_chain = _stamp_tip_zone()
	_tip_buff = _stamp_tip_zone()

	# les capsules de remerciement (étage Tubes) : elles tombent du tube dans le panier au bout du guichet, jusqu'à trois
	# (CapsuleTray) ; le petit bleu de leur mot évite la bulle
	_capsules = CapsuleTray.new()
	_capsules.bubble_area = func() -> Rect2: return _bubble_rect if bubble_k > 0.02 and _bubble_text != "" else Rect2()
	add_child(_capsules)
	Game.capsule_hold = false

	Access.ensure_loaded()
	Game.repair_finished.connect(_on_repair_finished)
	Game.job_cancelled.connect(_on_job_cancelled)
	Game.equipment_changed.connect(func() -> void:
		_decor_layer.queue_redraw()
		_dyn_layer.queue_redraw()
		_cat_zone.visible = Game.equip_level("chat") >= 1
		_apply_labels())
	_apply_labels()
	add_child(ItemPrefetch.new())   # PERF : les images des objets, chargées en arrière-plan avant leur premier passage
	_spawn(Game.has_job())


func size_hint() -> Vector2:
	return Vector2(880.0, 720.0)


func _on_hold_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hold_mouse = event.pressed
		if event.pressed:
			Audio.sfx("click")
			_press_count += 1
			if _press_count % 12 == 0:
				egg_triggered.emit("belt_button", BUTTON_CENTER + Vector2(40.0, -60.0))


func _is_holding() -> bool:
	# un écran plein navigué au clavier (Ui.kb_busy) garde Espace et → pour lui : le tapis ne doit pas avancer derrière
	return demo_hold or _hold_mouse or (not Ui.kb_busy() and (Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_RIGHT)))


func _process(delta: float) -> void:
	if _hold_mouse and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_hold_mouse = false   # relâchement manqué (fenêtre perdue, écran ouvert pendant l'appui) : le tapis ne reste pas bloqué en marche
	if _acc_version != Access.version:
		_acc_version = Access.version
		_static_layer.queue_redraw()
		_decor_layer.queue_redraw()
	_update_belt(delta)
	board.visible = Game.levels[Game.F_MARKET] >= 1
	board.love_on = Game.levels[Game.F_LOVE] >= 1
	board.chain_from = spirit_emotion if state != State.LEAVING else Game.last_emotion
	board.counter_pending = state != State.LEAVING
	board.capacity = Game.waiting_capacity()
	pear_intern.visible = Game.equip_level("moteur_auto") > 0
	if pear_intern.forced >= 0:
		pear_intern.pressing = pear_intern.forced == 1
	else:
		pear_intern.pressing = Game.stat("belt_auto") > 0.0 and not _is_holding()
	# la bulle s'écrit : l'âme parle (SpiritView.talking, un doux hochement rendu par l'âme ; plus de sursaut à chaque syllabe).
	# [recit] Récit replié : la phrase attend, l'âme se tait (la frappe et sa voix reprennent au dépli).
	var told := not fold.holds()
	if told and _bubble_typer.tick(delta) and bubble_k > 0.02 and _bubble_text != "":
		Audio.voice_type(_bubble_typer.shown)   # sa voix : au plus une syllabe à mesure que la bulle s'écrit
	spirit.talking = told and bubble_k > 0.02 and _bubble_text != "" and not _bubble_typer.done
	if _parting_t > 0.0:
		_parting_t -= delta
		if _parting_t <= 0.0 and (state == State.ENTERING or state == State.LEAVING):
			_hide_bubble()   # le dernier mot de l'âme partie est lu : la bulle se ferme pendant l'entrée de la suivante
	if _temp_t > 0.0:
		_temp_t -= delta
		if _temp_t <= 0.0:
			if _clue_text != "":
				_say(_clue_text, 90.0)
			elif state == State.WAITING:
				_hide_bubble()
	Game.capsule_hold = screen_open   # guichet caché par un écran : la capsule attend qu'on le revoie
	if Game.waiting.size() < Game.waiting_capacity():
		_refill_waiting()
	if state != State.WAITING:
		spirit.anger = 0.0   # écrite à chaque image (setup_soul la remet à 0) : on ne se fâche qu'en attendant son objet
	if state == State.WAITING:
		_wait_time += delta * Game.patience_rate()   # 0 : aucune impatience (dossier 114, la nuit)
		_idle_time += delta
		patience = clampf(_wait_time / PATIENCE_TIME, 0.0, 1.0)
		spirit.patience = patience
		spirit.anger = anger_for(_wait_time / PATIENCE_TIME)
		if spirit.anger > 0.0 and not _was_angry:
			_was_angry = true
			_grumble_t = randf_range(9.0, 11.0)   # premier ronchonnement après la réplique d'impatience
		if patience >= 1.0 and not _impatient_fired:
			_impatient_fired = true
			Game.fire("first_impatient")
			_say_temp(_line("impatient"), 4.0)
		_tick_automation(delta)
	_tick_story_aside(delta)   # [banc]
	_tick_banter(delta)
	# PERF : la couche dynamique (bouton, jauge, pointillés, tampons, bourse) ne change à chaque image que si le tapis bouge ;
	# à l'arrêt (cas courant d'un idle) on la rafraîchit à 10 Hz (tampons d'état, compte à rebours, bourse).
	_dyn_acc += delta
	var holding_now := _is_holding()
	if _belt_v != 0.0 or _arm_drop > 0.0 or holding_now != _dyn_holding or _dyn_acc >= 0.1 or absf(_gauge_k - _gauge_drawn) > 0.002 \
			or Background.corner_shown != _dyn_corner:
		_dyn_acc = 0.0
		_dyn_holding = holding_now
		_dyn_layer.queue_redraw()
	_tips_acc += delta
	if _tips_acc >= 0.1:
		_tips_acc = 0.0
		_sync_stamp_tips()
	# devant du décor : la teinte de l'heure (modulate du plateau, gratuit) et la lampe changent lentement ; vapeur de la
	# tasse : 20 Hz suffisent
	_decor_acc += delta
	var tint := Background.room_tint
	var lamp := Background.lamp_on
	var lit_changed := not tint.is_equal_approx(_tint_seen) or absf(lamp - _lamp_seen) > 0.004
	if lit_changed:
		_tint_seen = tint
		_lamp_seen = lamp
		_static_layer.modulate = tint
	var animated := not Access.reduced_motion and Game.equip_level("mug") > 0
	if lit_changed or (animated and _decor_acc >= 0.05):
		_decor_acc = 0.0
		_decor_layer.queue_redraw()
	_bubble_y = move_toward(_bubble_y, maxf(BUBBLE_Y, avoid_top + 8.0), delta * (2000.0 if Access.reduced_motion else 420.0))
	var bubble_shown := bubble_k > 0.02 and _bubble_text != ""
	if bubble_shown or _bubble_drawn:   # la bulle ne se redessine que quand elle existe ou vient de disparaître
		queue_redraw()
	_bubble_drawn = bubble_shown
	# récit d'un fantôme de dossier : la bulle est cliquable, le chevron « suite » respire
	var in_story := state == State.STORY
	if in_story:
		_story_t += delta
		_story_idle = _story_idle + delta if _bubble_typer.done else 0.0
	# hors récit, la bulle n'est cliquable que pendant la frappe : un clic l'écrit d'un coup ; repliée, plus du tout
	_story_zone.visible = (in_story or not _bubble_typer.done) and bubble_shown and _bubble_rect.size.x > 0.0 and told
	if _story_zone.visible:
		_story_zone.position = _bubble_rect.position
		_story_zone.size = _bubble_rect.size
	fold.sync(in_story and bubble_shown and bubble_k >= 0.9)   # [recit] la prise du geste suit la bulle du récit


func _exit_tree() -> void:
	Game.story_reading = false   # le gel du rythme ne survit pas au guichet (retour au menu en plein récit)
	Game.capsule_hold = true     # sans guichet (menu), aucune capsule ne tombe pour rien
	if Game.waiting_changed.is_connected(_sync_board):
		Game.waiting_changed.disconnect(_sync_board)


## Le tableau de la Bourse relit la salle d'attente (âme arrivée, appelée ou choisie).
func _sync_board() -> void:
	var q: Array = []
	for w: Dictionary in Game.waiting_souls():
		q.append({"emotion": int(w.get("emotion", -1)), "dossier": int(w.get("dossier", -1)) >= 0, "chosen": bool(w.get("chosen", false))})
	board.queue = q
	board.capacity = Game.waiting_capacity()
	board.queue_redraw()


## Le tapis n'avance que si on tient le bouton (ou si l'entraînement automatique tourne).
func _update_belt(delta: float) -> void:
	_arm_dt = delta
	var vmax := Game.belt_max_speed()
	var holding := _is_holding()
	if holding != _was_holding:
		Audio.sfx("belt_start" if holding else "belt_stop")
		_was_holding = holding
	# sans le joueur, l'entraînement automatique : c'est la main du stagiaire qui tient la poire (PearIntern)
	var target := vmax if holding else vmax * minf(Game.stat("belt_auto"), 1.0)
	if _arm_land_t > 0.0:
		_arm_land_t -= delta
	if _arm_hold_t > 0.0:   # le tapis s'arrête un court instant : objet brisé dans la pince, objet qui glisse, mouvements réduits
		_arm_hold_t -= delta
		target = 0.0
		if _arm_brake_t > 0.0:   # objet qui glisse ou qui se brise : un freinage court et doux (pris sur l'arrêt), jamais net
			_arm_brake_t -= delta
			_belt_v = _arm_brake_v0 * (1.0 - smoothstep(0.0, _arm_brake_d, _arm_brake_d - maxf(_arm_brake_t, 0.0)))
			target = _belt_v   # (la vitesse suit la courbe du freinage, sans l'amorti du moteur par-dessus)
		else:
			_belt_v = 0.0
		if _arm_hold_t <= 0.0 and not Access.reduced_motion:
			_arm_back_t = 0.0   # l'arrêt est fini : il repart en douceur, comme après une prise qui l'a ralenti
			_arm_back_v = _belt_v
	elif _arm_cap_v >= 0.0 and (_arm_ride != null or _arm_coast):
		# la pince suit l'objet : le tapis continue ; il ne ralentit que s'il file trop vite pour que le chariot de la pince,
		# qui ne sort pas de son boîtier, accompagne l'objet jusqu'au serrage. Il ralentit alors en douceur, jamais d'un
		# coup (_arm_slow_plan), puis tient cette vitesse jusqu'à la remontée
		_arm_slow_t += delta
		_arm_cap_v = _arm_slow_v1
		if _arm_slow_t < _arm_slow_d:
			_arm_cap_v = lerpf(_arm_slow_v0, _arm_slow_v1, smoothstep(0.0, _arm_slow_d, _arm_slow_t))
		target = minf(target, _arm_cap_v)
		_belt_v = minf(_belt_v, _arm_cap_v)
		# la pince est partie au-devant de l'objet : tant qu'il n'est pas sous son chariot, le tapis l'y amène sans ralentir
		# (poire lâchée juste à ce moment : il s'arrête un instant plus tard, la pince serre bien l'objet en son milieu)
		if _arm_ride != null and is_instance_valid(_arm_ride) and _arm_ride.position.x + _arm_ride_gx > DecorData.ARM_X + ARM_REACH_R:
			target = maxf(target, _belt_v)
	elif _arm_back_t >= 0.0:
		# la prise l'avait ralenti : il reprend sa vitesse en douceur
		_arm_back_t += delta
		if _arm_back_t >= ARM_BACK or _arm_back_v >= target:
			_arm_back_t = -1.0
		else:
			target = lerpf(_arm_back_v, target, smoothstep(0.0, ARM_BACK, _arm_back_t))
			_belt_v = minf(_belt_v, target)
	# la jauge montre l'appui (pas la vitesse) : elle monte vite et en douceur quand on appuie, joueur ou stagiaire (qui
	# appuie en continu : sous lui elle reste pleine), et redescend quand on lâche
	var pressed := holding or (pear_intern != null and pear_intern.visible and pear_intern.pressing)
	var gk := 1.0 if pressed else 0.0
	_gauge_k = gk if Access.reduced_motion or absf(gk - _gauge_k) < 0.01 else _gauge_k + (gk - _gauge_k) * minf(delta * 14.0, 1.0)
	_belt_v += (target - _belt_v) * minf(delta * Game.belt_accel_rate(), 1.0)
	if absf(_belt_v) < 0.5 and target <= 0.0:
		_belt_v = 0.0
	# l'objet que la pince va serrer ne dépasse jamais le bout de la course de son chariot. Les plans de la pince s'y
	# tiennent d'eux-mêmes ; seule une image anormalement longue (machine chargée) le pousserait plus loin : le tapis
	# l'attend alors là, et la pince se referme bien sur son point de prise
	if _arm_ride != null and is_instance_valid(_arm_ride) and delta > 0.0:
		_belt_v = minf(_belt_v, maxf(_arm_ride.position.x + _arm_ride_gx - (DecorData.ARM_X + ARM_REACH_L), 0.0) / delta)
	_belt_phase = fposmod(_belt_phase - _belt_v * delta, DecorData.BELT_STEP)
	Game.belt_distance += _belt_v * delta
	var moving := _belt_v > 6.0
	if Audio.has_method("belt_loop"):
		if moving or _belt_loop_on:
			Audio.belt_loop(moving, clampf(_belt_v / maxf(vmax, 1.0), 0.0, 1.0))
		_belt_loop_on = moving
	for i in _belt_n:
		var x := _belt_x[i] - _belt_v * delta
		if x < -ITEM_W:
			x += _belt_len
		_belt_x[i] = x
		belt_items[i].position = Vector2(x, -4.0)
	if _arm_ride != null or _arm_coast or _arm_fall != null:
		_arm_follow_belt(_belt_v * delta)
	if _arm_fg_claw == null:   # (pendant une prise, la course de la pince appartient à son tween)
		_arm_drop = move_toward(_arm_drop, 0.0, delta * 3.0)


## L'âme bavarde : marmonne en attendant, râle quand le tapis file à toute vitesse.
func _tick_banter(delta: float) -> void:
	if _temp_t > 0.0 or state != State.WAITING:
		return   # ni marmonnement à l'entrée, ni râlerie qui couvre le remerciement pendant le départ
	# âme fâchée : elle ronchonne à peu près toutes les 10 s, d'un cran de plus à chaque fois
	if _was_angry:
		_grumble_t -= delta
		if _grumble_t <= 0.0:
			_grumble_n = mini(_grumble_n + 1, 3)
			_grumble_t = randf_range(9.0, 11.0)
			_say_temp(BanterData.line("grumble%d" % _grumble_n, dossier_id, randi()), 3.4)
			return
	if clue_level == 0 and bubble_k < 0.05:
		_mutter_t -= delta
		if _mutter_t <= 0.0:
			_mutter_t = randf_range(7.0, 12.0)
			_say_temp(BanterData.line("mutter", dossier_id, randi()), 3.4)
	if _belt_v > Game.belt_max_speed() * 0.85 and Game.belt_max_speed() > 140.0:
		_fast_t += delta
		if _fast_t > 1.4 and not _fast_said:
			_fast_said = true
			_say_temp(BanterData.line("fast", dossier_id, randi()), 2.8)
	else:
		_fast_t = 0.0


func _line(kind: String) -> String:
	var sd := randi()
	if dossier_id >= 0:   # fantôme de dossier : pool dédié, sobre
		return BanterData.dossier_line(kind, dossier_id, sd)
	var banter := randf() < 0.5
	match kind:
		"wrong":
			return BanterData.wrong_line(sd) if banter else ClueData.wrong_line(sd)
		"impatient":
			return BanterData.impatient_line(sd) if banter else ClueData.impatient_line(sd)
		"waiting":
			return BanterData.waiting_line(sd) if banter else ClueData.waiting_line(sd)
		_:
			return BanterData.thanks_line(sd) if banter else ClueData.thanks_line(sd)


## Étiqueteuse : les noms d'objet restent affichés sans survol.
func _apply_labels() -> void:
	var on_hover := Game.stat("labels_always") <= 0.0
	for v in belt_items:
		v.set("label_on_hover", on_hover)
		v.set("label_tape", not on_hover)   # le nom de chaque objet écrit sous lui, sur son étiquette kraft


## Caresse du chat noir du guichet (chat acheté) : il ronronne sans se réveiller (Background.pet). La première fois,
## si sa curiosité n'a pas encore été trouvée, c'est elle qui répond : elle reste trouvable après l'achat.
func _on_cat_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Background.pet()
		var gain := Game.pet_cat()
		var r := Rect2(_cat_zone.position, _cat_zone.size)
		if Game.eggs_found.has("ghost_cat"):
			Audio.sfx("purr")
			egg_triggered.emit("pet_cat", r.get_center())
		else:
			egg_triggered.emit("ghost_cat", r.get_center())   # la curiosité ronronne elle-même
		if not gain.is_zero():
			# sous la bulle de la curiosité (EasterEggs, dessinée après le guichet) : le gain ne passe plus par-dessus
			_float_text("{ee} +%s" % gain.format(), Vector2(r.position.x, r.end.y + 60.0), 0)


func _tick_automation(delta: float) -> void:
	# Flux Tendu : une âme non servie est broyée en poussière de nostalgie
	# (temps réel : avec le veilleur de nuit, la patience ne s'use plus, mais une âme non servie est quand même broyée)
	if Game.stat("grind_unclaimed") > 0.0 and maxf(_wait_time, _idle_time) >= GRIND_TIME:
		_grind()
		return
	# Cornet acoustique : l'âme est écoutée toute seule
	var ear := Game.ear_delay()
	if clue_level == 0:
		_ear_t += delta
		if ear > 0.0 and _ear_t >= ear:
			_give_clue(1)
	# Bras de saisie : attrape l'objet attendu quand il passe devant lui, avec une certaine fiabilité. L'issue du passage
	# (prise, objet qui glisse, raté dans le vide) se tire une seule fois, un peu avant la zone : la pince part au moment
	# qui lui convient, et le tapis ne change jamais de vitesse d'un coup (ARM_EASE)
	var acc := Game.arm_accuracy()
	if acc > 0.0 and clue_level >= 1 and _belt_v > 10.0:
		for v in belt_items:
			if not v.visible or v.item_id != target_item:
				continue
			# c'est le milieu de l'objet (son point de prise), pas celui de sa case, qui entre dans la zone
			var cx := belt_clip.position.x + v.position.x + ItemFlight.grip_in(v).x
			if cx < ZONE_X - 140.0 or cx > ZONE_X + 140.0:
				_arm_tried = false
				_arm_luck = -1.0
				break
			# à grande vitesse ou faible cadence, l'objet avance de plus que la zone par image : on élargit pour ne jamais le rater en silence
			var reach := maxf(ZONE_HALF, _belt_v * delta * 0.5)
			var in_zone := absf(cx - ZONE_X) <= reach
			# tapis rapide : une prise réussie part un peu avant la zone (_arm_lead), pour que le tapis n'ait pas à ralentir ;
			# l'objet qui va glisser ou se briser s'arrête sous la pince : le tapis freine en douceur, assez tôt pour cela
			var lead := _arm_lead(delta)
			var stop := _arm_stop_travel()
			if _arm_tried or cx < ZONE_X - reach or cx - ZONE_X > maxf(reach + lead, stop + _belt_v * delta):
				break
			if _arm_luck < 0.0:
				_arm_luck = randf()   # un seul tirage par passage de l'objet
			var ok := _arm_luck < acc
			var slip := not ok and _arm_luck < acc + (1.0 - acc) * 0.5   # raté visible : l'objet glisse, ou dans le vide
			var go := in_zone   # (un raté dans le vide attend la zone : la pince ne va pas au-devant de l'objet)
			var skip := false
			if Access.reduced_motion:
				pass   # pas de course : tout se joue dans la zone, le tapis s'arrête le temps de la prise
			elif slip or (ok and is_broken and Game.levels[Game.F_WORKSHOP] >= 1):
				# il s'arrête au plus près de la pince au repos ; trop tard pour s'arrêter en douceur à portée de son
				# chariot, elle le laisse passer et le prendra au tour suivant
				go = cx - stop <= ZONE_X
				skip = cx - stop < DecorData.ARM_X + ARM_REACH_L + 2.0
			elif ok:
				go = in_zone or (cx > ZONE_X and cx - ZONE_X <= reach + lead)
				# objet déjà au fond de la zone : le tapis ne pourrait pas ralentir en douceur, même chose
				var t := (ItemFlight.ARM_IN + ItemFlight.ARM_DOWN + ItemFlight.ARM_SHUT) * _arm_pace()
				skip = _arm_slow_drop(cx - (DecorData.ARM_X + ARM_REACH_L), t) < 0.0
			if go:
				_arm_tried = true
				_arm_luck = -1.0
				if skip:
					pass
				elif ok:
					_arm_grab(v)
				else:
					_arm_miss(v, slip)
			break


## La pince attrape l'objet attendu (« le câble suit », choisi le 10 déc. 2026) : le tapis continue, le chariot de la
## pince vient à la verticale de l'objet et le suit pendant qu'elle descend ; elle se referme sur lui, le soulève, et
## l'objet file dans les mains de l'âme. Le service a lieu tout de suite, comme avant (économie inchangée). Le tapis ne
## s'arrête un court instant que si l'objet se brise dans la pince (il part à l'Atelier), ou en mouvements réduits.
func _arm_grab(v: ItemView) -> void:
	Game.arm_grabs += 1
	Audio.sfx("grab")
	_arm_void = false
	_arm_aim_at(v)
	var breaks := is_broken and Game.levels[Game.F_WORKSHOP] >= 1
	_arm_hold_t = ItemFlight.ARM_HOLD * _arm_pace() if breaks or Access.reduced_motion else 0.0
	_arm_grabbing = true
	_on_item_pressed(v)   # le don (_give_item) voit _arm_grabbing : la pince emporte l'objet
	_arm_grabbing = false
	if _arm_tw == null:
		_arm_play(null, false, null)   # objet brisé dans la pince (part à l'Atelier) : elle se referme dessus


## Raté de la pince : elle se referme trop tôt, au-dessus de l'objet qui file ; ou l'objet glisse de ses mâchoires et
## retombe sur le tapis, qui freine et attend le temps de la chute. L'âme attend toujours son objet.
func _arm_miss(v: ItemView, slip: bool) -> void:
	_arm_void = not slip
	_arm_aim_at(v)
	if not slip:
		_arm_play(null, false, null)
		return
	_arm_hold_t = ItemFlight.SLIP_HOLD * _arm_pace()
	var c := ItemFlight.make_copy(self, v)
	v.visible = false
	_arm_play(c, true, v)


## Les prises se resserrent quand les âmes s'enchaînent vite : l'objet arrive toujours avant le départ de l'âme.
func _arm_pace() -> float:
	return clampf(maxf(Game.spawn_delay_mult(), 0.2), 0.4, 1.0)


## Tapis rapide : de combien (px) une prise réussie part avant la zone de saisie. La pince va au-devant de l'objet (son
## chariot l'attend au bout droit de sa course) et l'accompagne jusqu'au serrage sans que le tapis ralentisse. 0 tant que
## la course du chariot suffit depuis la zone, et quand le tapis doit s'arrêter sous la pince (objet qui va se briser,
## mouvements réduits). Jamais plus que ce que l'objet parcourt pendant que le chariot vient à lui : il est sous la
## pince avant qu'elle ait fini de descendre.
func _arm_lead(delta: float) -> float:
	if Access.reduced_motion or (is_broken and Game.levels[Game.F_WORKSHOP] >= 1):
		return 0.0
	var k := _arm_pace()
	var t := (ItemFlight.ARM_IN + ItemFlight.ARM_DOWN + ItemFlight.ARM_SHUT) * k
	# ce que l'objet parcourt pendant le geste, avec l'image de marge de _arm_slow_plan et celle de la détection
	var need := _belt_v * (t + 2.0 * minf(delta, 0.1))
	return clampf(need - (ZONE_HALF - ARM_REACH_L), 0.0, ARM_REACH_R - ZONE_HALF + _belt_v * ItemFlight.ARM_IN * k)


## La cible de la pince : le point de prise de l'objet `v` du tapis (ItemFlight.GRIP, tassé sous une étiquette), dans le
## repère du guichet.
func _arm_aim_at(v: ItemView) -> void:
	var g := ItemFlight.grip_in(v)
	var at := belt_clip.position + v.position
	_arm_ride_gx = g.x
	_arm_aim = Vector3(at.x + g.x, at.y + g.y, at.y + g.z)
	_arm_brake_v0 = _belt_v


## Le geste de la pince, « bras de bureau » : son chariot glisse à la verticale de l'objet et le suit, elle descend d'un
## trait jusqu'à son point de prise, serre (l'objet se tasse à peine), remonte (il penche un instant puis se redresse),
## le lâche vers l'âme et revient d'un trait. Le câble et la pince passent DEVANT l'objet. `c` : copie de l'objet à
## prendre (null : elle se referme dans le vide, ou sur un objet qui se brise) ; `slip` : l'objet glisse à mi-course et
## retombe sur le tapis, où `v` le reprend. Mouvements réduits : pas de course (_arm_play_still).
func _arm_play(c: ItemView, slip: bool, v: ItemView) -> void:
	if _arm_tw:
		_arm_tw.kill()
	_arm_let_go()
	_arm_grab_reset()
	_arm_swing = 0.0
	_arm_sq = Vector2.ONE
	_arm_dx_start = _arm_dx
	# jusqu'où elle descend : ses mâchoires se rejoignent au point de serrage de l'objet (raté dans le vide : elle se
	# referme trop tôt, au-dessus de lui)
	var clamp_y := _arm_aim.y
	if c == null and _arm_void:
		clamp_y = _arm_aim.z - 5.0
	var depth := maxf((clamp_y - ItemFlight.JAW - DecorData.ARM_CLAW0) / DecorData.ARM_DROP, 0.25)
	# au premier plan : le câble et la pince passent devant l'objet
	_arm_fg_rod = ItemFlight.arm_piece(self, "bras_tige", Background.room_tint)
	_arm_fg_claw = ItemFlight.arm_piece(self, "bras_pince", Background.room_tint)
	_arm_w = 0.0
	if Access.reduced_motion:
		_arm_play_still(c, slip, v, depth)
		return
	var k := _arm_pace()
	var t_in := ItemFlight.ARM_IN * k
	var t_down := ItemFlight.ARM_DOWN * k
	var t_shut := ItemFlight.ARM_SHUT * k
	var t_up := ItemFlight.ARM_UP * k
	var sq := ItemFlight.ARM_SQUASH
	var wait := 0.0
	if c != null:
		_arm_ride = c   # l'objet reste posé sur le tapis jusqu'au serrage
		# ce qu'il reste de course au chariot vers la gauche avant de sortir de son boîtier
		var room := maxf(c.position.x + _arm_ride_gx - (DecorData.ARM_X + ARM_REACH_L), 0.0)
		if _arm_hold_t > 0.0:
			# l'objet va glisser : le tapis s'arrête en douceur sous la pince, qui serre l'objet arrêté
			wait = _arm_stop_plan(room, t_in + t_down)
		else:
			# le câble suit : le chariot doit pouvoir accompagner l'objet jusqu'à la fin du serrage (à une image près, quelle
			# que soit la cadence) ; si le tapis file trop vite pour ça, il ralentit le temps du geste, en douceur
			_arm_slow_plan(room, t_in + t_down + t_shut)
	elif _arm_hold_t > 0.0 and not _arm_void:
		# l'objet se brise dans la pince : même arrêt en douceur ; la pince vise l'endroit où l'objet s'arrête, dans la
		# course de son chariot
		wait = _arm_stop_plan(maxf(_arm_aim.x - (DecorData.ARM_X + ARM_REACH_L), 0.0), t_in + t_down)
		_arm_aim.x -= _arm_brake_travel(_arm_brake_v0, _arm_brake_d)
	_arm_fg_place()
	var tw := create_tween()
	_arm_tw = tw
	if wait > 0.0:
		tw.tween_interval(wait)   # le tapis freine : elle part juste assez tard pour se refermer sur l'objet arrêté
	# 1. elle vient à la verticale de l'objet (et l'y suit) en descendant
	tw.tween_method(_arm_follow, 0.0, 1.0, t_in).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(_arm_pose, 0.0, depth, t_in + t_down).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# 2. elle serre : ses mâchoires se referment sur l'objet, qui se tasse à peine ; elle accompagne encore le tapis
	tw.tween_callback(_arm_shut.bind(c))
	tw.tween_method(_arm_squash, Vector2.ONE, sq, t_shut).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(_arm_pose, depth, depth, t_shut)
	tw.tween_callback(_arm_lift_start)
	if c != null and slip:
		# l'objet glisse à mi-course et retombe à sa place
		var d_slip := maxf(depth - 0.55, 0.0)
		tw.tween_method(_arm_pose, depth, d_slip, t_up * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(_arm_squash, sq, Vector2.ONE, t_up * 0.6)
		tw.tween_callback(_arm_slip.bind(c, v))
		tw.tween_method(_arm_pose, d_slip, 0.0, 0.14 * k).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		# 3. elle remonte avec l'objet
		tw.tween_method(_arm_pose, depth, 0.0, t_up).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_method(_arm_drift_at, 0.0, 1.0, t_up).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(_arm_squash, sq, Vector2.ONE, minf(t_up, 0.12)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(_arm_swing_at, 0.0, t_up, t_up)
		if c != null:
			# l'âme attend son objet avant de partir (_part_ghost), jusqu'à ce qu'il soit dans ses mains
			_ghost = null   # (l'âme d'avant, si elle s'efface encore, n'est pas celle qui reçoit cet objet)
			_arm_land_t = t_in + t_down + t_shut + t_up + ItemFlight.ARM_FLY * k
			tw.tween_callback(_arm_release.bind(c))
	# 4. retour au repos, d'un trait
	tw.tween_callback(_arm_home_start)
	tw.tween_method(_arm_home_at, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_arm_rest)


## Le tapis pendant que la pince suit l'objet. Il reste `room` px à l'objet avant que le chariot ne bute au bout de sa
## course, pour un geste de `t` s jusqu'à la fin du serrage (plus une image de marge, quelle que soit la cadence).
## Assez lent, le tapis garde sa vitesse (plafonnée à ce que la course permet). Trop rapide, il ralentit en douceur
## (_arm_slow_drop : jamais plus vite que ne le permet ARM_EASE), juste assez pour que tout le trajet tienne dans `room`,
## et tient cette vitesse jusqu'à la remontée. _tick_automation ne lance pas de prise que le tapis ne pourrait pas
## accompagner ainsi ; appelé quand même (objet déjà au fond de la zone), il ralentit le plus doucement que la course
## le permet, au besoin jusqu'à l'arrêt, et _update_belt garde la course du chariot.
func _arm_slow_plan(room: float, t: float) -> void:
	var tt := t + minf(_arm_dt, 0.1)
	var even := room / tt   # la vitesse constante qui tient tout juste dans la course
	_arm_slow_t = 0.0
	_arm_back_t = -1.0
	_arm_slow_d = 0.0
	_arm_slow_v0 = even
	_arm_slow_v1 = even
	if _belt_v > even:
		_arm_slow_v0 = _belt_v
		var drop := _arm_slow_drop(room, t)
		if drop < 0.0:
			# trop tard pour ARM_EASE : la baisse sur tout le geste (parcours v0·tt − baisse·tt/2), sinon l'arrêt sur la course
			drop = 2.0 * (_belt_v * tt - room) / tt
			_arm_slow_d = tt
			if drop > _belt_v:
				drop = _belt_v
				_arm_slow_d = 2.0 * room / _belt_v
		else:
			_arm_slow_d = ARM_EASE * drop / maxf(Game.belt_max_speed(), 1.0)
		_arm_slow_v1 = _belt_v - drop
	_arm_cap_v = _arm_slow_v0


## De combien (px/s) le tapis doit ralentir pour la pince (_arm_slow_plan) : une baisse en douceur, jamais plus raide que
## ARM_EASE ne le permet, puis tenue, pour que l'objet, à `room` px de la butée du chariot, n'y arrive pas avant la fin
## d'un geste de `t` s (plus une image). 0 : il garde sa vitesse ; -1 : impossible en douceur, l'objet est trop au fond.
func _arm_slow_drop(room: float, t: float) -> float:
	var tt := t + minf(_arm_dt, 0.1)
	var over := _belt_v * tt - room
	if over <= 0.0:
		return 0.0
	# une baisse x en c·x s (smoothstep), puis tenue : l'objet parcourt v0·tt − x·(tt − c·x/2), soit `room`
	var c := ARM_EASE / maxf(Game.belt_max_speed(), 1.0)
	var disc := tt * tt - 2.0 * c * over
	if disc < 0.0:
		return -1.0
	var x := (tt - sqrt(disc)) / c
	return x if x <= _belt_v else -1.0


## L'objet va glisser ou se briser : le tapis doit être à l'arrêt quand la pince le serre. Il freine en douceur depuis
## sa vitesse (_arm_brake_v0), jamais plus vite que ne le permet ARM_EASE, et la pince part juste assez tard pour se
## refermer sur l'objet arrêté, `t_close` s après son départ (une image de marge). Renvoie ce qu'elle attend (s) ; le
## tapis reste arrêté d'autant plus longtemps. _tick_automation déclenche tout cela pour que l'objet s'arrête sous la
## pince ; appelé plus tard (moins de `room` px avant la butée du chariot), le freinage est écourté.
func _arm_stop_plan(room: float, t_close: float) -> float:
	_arm_brake_d = ARM_EASE * _arm_brake_v0 / maxf(Game.belt_max_speed(), 1.0)
	if _arm_brake_v0 * _arm_brake_d * 0.5 > room:
		_arm_brake_d = room * 2.0 / maxf(_arm_brake_v0, 1.0)
	_arm_brake_t = _arm_brake_d
	var wait := maxf(_arm_brake_d + minf(_arm_dt, 0.1) - t_close, 0.0)
	_arm_hold_t += wait
	return wait


## Ce que l'objet parcourrait encore si le tapis commençait maintenant à s'arrêter en douceur (_arm_stop_plan).
func _arm_stop_travel() -> float:
	return _arm_brake_travel(_belt_v, ARM_EASE * _belt_v / maxf(Game.belt_max_speed(), 1.0))


## Ce que le tapis parcourt pendant un freinage de `d` s depuis `v0` : le calcul de _update_belt, image par image, à la
## cadence du moment.
func _arm_brake_travel(v0: float, d: float) -> float:
	if d <= 0.0:
		return 0.0
	var dt := clampf(_arm_dt, 0.002, 0.1)
	var left := d
	var dist := 0.0
	while left > 0.0:
		left -= dt
		dist += v0 * (1.0 - smoothstep(0.0, d, d - maxf(left, 0.0))) * dt
	return dist


## Mouvements réduits : pas de course. Le tapis est à l'arrêt (prise, glissade) ; la pince se montre un instant fermée
## sur l'objet, à son point de prise (`depth`), puis il est aussitôt chez l'âme, ou de nouveau à sa place sur le tapis.
func _arm_play_still(c: ItemView, slip: bool, v: ItemView, depth: float) -> void:
	_arm_follow(1.0)
	_arm_pose(depth)
	_arm_shut(c)
	_arm_coast = false
	var tw := create_tween()
	_arm_tw = tw
	tw.tween_interval(maxf(ItemFlight.ARM_SHUT * _arm_pace(), 0.15))
	if c != null and slip:
		tw.tween_callback(_arm_slip.bind(c, v))
	elif c != null:
		tw.tween_callback(_arm_release.bind(c))
	tw.tween_callback(_arm_rest)


## Hauteur de la pince (0 relevée, 1 abaissée de ARM_DROP, davantage pour un objet bas) ; l'objet tenu monte avec elle.
## La couche dynamique se redessine (le bras au repos y est peint) ; la copie de l'objet et les pièces du bras au premier
## plan ne font que bouger.
func _arm_pose(d: float) -> void:
	_arm_drop = d
	if _arm_carry != null and is_instance_valid(_arm_carry):
		_arm_carry_place()
	_arm_fg_place()
	_dyn_layer.queue_redraw()


func _arm_slide(dx: float) -> void:
	_arm_dx = dx
	if _arm_carry != null and is_instance_valid(_arm_carry):
		_arm_carry_place()
	_arm_fg_place()
	_dyn_layer.queue_redraw()


## La pince vient sur sa cible (`w` : 0 d'où elle part, 1 dessus) ; l'objet posé sur le tapis, elle le suit.
func _arm_follow(w: float) -> void:
	_arm_w = w
	_arm_track()


func _arm_track() -> void:
	var tx := _arm_aim.x
	if _arm_ride != null and is_instance_valid(_arm_ride):
		tx = _arm_ride.position.x + _arm_ride_gx
	_arm_slide(lerpf(_arm_dx_start, clampf(tx - DecorData.ARM_X, ARM_REACH_L, ARM_REACH_R), clampf(_arm_w, 0.0, 1.0)))


## Ce qui avance avec le tapis pendant une prise (`step` : son avance de l'image) : l'objet choisi, encore posé dessus,
## et la pince qui le suit ; puis, pendant le serrage, la pince fermée qui accompagne le tapis avec lui ; enfin l'objet
## qui a glissé et retombe.
func _arm_follow_belt(step: float) -> void:
	if _arm_fall != null:
		if is_instance_valid(_arm_fall):
			_arm_fall.position.x -= step
		else:
			_arm_fall = null
	if _arm_ride != null:
		if not is_instance_valid(_arm_ride):
			_arm_ride = null
			return
		_arm_ride.position.x -= step
		if _arm_w >= 0.0:
			_arm_track()
	elif _arm_coast:
		_arm_slide(clampf(_arm_dx - step, ARM_REACH_L, ARM_REACH_R))


## Les mâchoires se referment : sur l'objet `c` (dès lors c'est la pince qui le porte, par son point de prise), ou dans
## le vide.
func _arm_shut(c: ItemView) -> void:
	_arm_closed = true
	if c != null and is_instance_valid(c):
		_arm_ride = null
		_arm_coast = true
		_arm_carry = c
		_arm_carry_y0 = c.position.y
		_arm_carry_x0 = c.position.x
		_arm_dx0 = _arm_dx
		_arm_drop0 = _arm_drop
		_arm_grip = Vector2(DecorData.ARM_X + _arm_dx, DecorData.ARM_CLAW0 + DecorData.ARM_DROP * _arm_drop) - c.position
	_arm_fg_place()
	_dyn_layer.queue_redraw()


## L'objet tenu : il reste accroché au point de prise, quels que soient son balancement et son tassement.
func _arm_carry_place() -> void:
	var c := _arm_carry
	var base := Vector2(_arm_carry_x0 + _arm_dx - _arm_dx0, _arm_carry_y0 - DecorData.ARM_DROP * (_arm_drop0 - _arm_drop))
	var r := _arm_grip - c.pivot_offset
	c.rotation = _arm_swing
	c.scale = _arm_sq
	c.position = base + r - (r * _arm_sq).rotated(_arm_swing)


func _arm_squash(s: Vector2) -> void:
	_arm_sq = s
	if _arm_carry != null and is_instance_valid(_arm_carry):
		_arm_carry_place()


## Elle commence à remonter : elle ne suit plus le tapis. S'il roule encore, la pince garde un reste d'élan qui s'éteint.
func _arm_lift_start() -> void:
	_arm_coast = false
	_arm_w = -1.0
	if _arm_cap_v >= 0.0:
		_arm_back_t = 0.0   # s'il a ralenti pour elle, le tapis reprend sa vitesse en douceur (_update_belt ; rien sinon)
		_arm_back_v = _belt_v
	_arm_cap_v = -1.0
	_arm_from = _arm_dx
	_arm_drift = 0.0
	if _arm_carry != null:
		_arm_drift = maxf(_arm_dx - _belt_v * 0.05, ARM_REACH_L) - _arm_dx
		ItemFlight.hang(_arm_carry, 1.0, ItemFlight.ARM_UP * _arm_pace())   # [etiquettes] son étiquette quitte le tapis et pend sous lui


func _arm_drift_at(u: float) -> void:
	_arm_slide(_arm_from + _arm_drift * u)


## Pendant la remontée (`t` en s), l'objet penche à peine en arrière, puis se redresse.
func _arm_swing_at(t: float) -> void:
	var u := t / 0.05
	_arm_swing = -0.06 * u * exp(1.0 - u)
	if _arm_carry != null and is_instance_valid(_arm_carry):
		_arm_carry_place()
	_arm_fg_place()


## La pince lâche ce qu'elle tient (elle se rouvre).
func _arm_let_go() -> void:
	_arm_carry = null
	_arm_closed = false
	_arm_fg_place()


## En haut de sa course, la pince rouvre : l'objet file dans les mains de l'âme, qui saute de joie en le recevant.
## Mouvements réduits : il est aussitôt chez elle.
func _arm_release(c: ItemView) -> void:
	_arm_let_go()
	if not is_instance_valid(c):
		return
	if Access.reduced_motion:
		ItemFlight.fly(c, _give_target(), _arm_pace())
	else:
		ItemFlight.fly_soft(c, _give_target_live, ItemFlight.ARM_FLY * _arm_pace(), _arm_landed)


## Les mains de l'âme servie, où qu'elle soit (elle a pu commencer à partir).
func _give_target_live() -> Vector2:
	if _ghost != null and is_instance_valid(_ghost):
		return _ghost.position + _ghost.size * Vector2(0.5, 0.62)
	return _give_target()


## L'objet est dans ses mains : c'est maintenant qu'elle saute de joie.
func _arm_landed() -> void:
	_arm_land_t = 0.0
	if _ghost != null and is_instance_valid(_ghost):
		_ghost._hop_t = 0.0
	elif state == State.LEAVING:
		spirit._hop_t = 0.0


## L'objet glisse de la pince et retombe sur le tapis, à sa place : il redevient l'objet du tapis.
func _arm_slip(c: ItemView, v: ItemView) -> void:
	var y0 := _arm_carry_y0
	_arm_let_go()
	if not is_instance_valid(c):
		return
	_arm_fall = c   # si le tapis repart pendant sa chute, l'objet retombe bien à sa place
	var want := v.item_id
	ItemFlight.fall(c, y0, func() -> void:
		# l'âme a pu changer pendant la chute : le tapis a alors été recomposé, on n'y remet rien
		if belt_items.find(v) < _belt_n and v.item_id == want:
			v.visible = true)


func _arm_home_start() -> void:
	_arm_from = _arm_dx


func _arm_home_at(u: float) -> void:
	_arm_slide(_arm_from * (1.0 - u))


## La tige et la pince au premier plan, à la place que le bras occupe (mêmes images, même ancrage que _paint_arm).
func _arm_fg_place() -> void:
	if _arm_fg_claw == null or _arm_fg_rod == null:
		return
	var claw_y := DecorData.ARM_CLAW0 + DecorData.ARM_DROP * _arm_drop
	var arm_x := DecorData.ARM_X + _arm_dx
	_arm_fg_rod.position = Vector2(arm_x, DecorData.ARM_Y0) - _arm_fg_rod.pivot_offset
	_arm_fg_rod.size.y = maxf(claw_y - DecorData.ARM_Y0 + 1.0, 0.0)
	_arm_fg_claw.texture = Background.tex("bras_pince_serree" if _arm_closed else "bras_pince")
	_arm_fg_claw.position = Vector2(arm_x, claw_y) - _arm_fg_claw.pivot_offset
	_arm_fg_claw.rotation = _arm_swing


## Fin (ou abandon) d'une prise : plus rien ne suit le tapis, le bras repasse derrière les objets (_paint_arm).
func _arm_grab_reset() -> void:
	if _arm_fg_rod != null and is_instance_valid(_arm_fg_rod):
		_arm_fg_rod.queue_free()
	if _arm_fg_claw != null and is_instance_valid(_arm_fg_claw):
		_arm_fg_claw.queue_free()
	_arm_fg_rod = null
	_arm_fg_claw = null
	_arm_w = -1.0
	_arm_ride = null
	_arm_coast = false
	_arm_cap_v = -1.0
	_arm_brake_t = 0.0


func _arm_rest() -> void:
	_arm_let_go()
	_arm_grab_reset()
	_arm_swing = 0.0
	_arm_sq = Vector2.ONE
	_arm_dx = 0.0
	_arm_pose(0.0)
	_arm_tw = null


## Le don : l'objet quitte le tapis aussitôt (il y restait jusqu'à l'âme suivante) et vole jusqu'à l'âme. Pris par la
## pince, il est d'abord soulevé par elle.
func _give_item(view: ItemView) -> void:
	var c := ItemFlight.make_copy(self, view)
	view.visible = false
	if _arm_grabbing:
		_arm_play(c, false, view)
	else:
		ItemFlight.fly(c, _give_target(), _arm_pace())


## Où l'objet donné arrive : dans les mains de l'âme, au milieu de son corps.
func _give_target() -> Vector2:
	return spirit.position + spirit.size * Vector2(0.5, 0.62)


# --- Flux d'une âme ----------------------------------------------------------

## Émotion d'une nouvelle âme ; `prev` : celle de l'âme qui passera juste avant (Amours : elle attire sa voisine).
func _pick_emotion(prev: int) -> int:
	if Game.levels[Game.F_LOVE] >= 1 and prev >= 0 and randf() < 0.45:
		return Game.partner_of(prev)
	return randi() % 4


## Tire une âme : son émotion, et si c'est un Dossier Prioritaire. `prev` : émotion de l'âme qui passera juste avant ;
## `ahead` : âmes qui passeront avant elle (la garantie de dossier compte aussi celles-là).
func _draw_soul(prev: int, ahead: int) -> Dictionary:
	var workshop := Game.levels[Game.F_WORKSHOP] >= 1
	var nxt := DossiersData.next_undone(Game.dossiers_done)
	var emo := _pick_emotion(prev)
	var pity := Game.FIRST_DOSSIER_PITY if Game.dossiers_done.is_empty() else Game.DOSSIER_PITY
	if workshop and not nxt.is_empty() and not _dossier_pending(int(nxt["id"])) \
			and (Game.souls_since_dossier + ahead >= pity or randf() < Game.stat("rare_soul_chance")):
		return {"emotion": int(nxt["emotion"]), "dossier": int(nxt["id"])}
	return {"emotion": emo, "dossier": -1}


## Ce dossier est-il déjà en route : en salle d'attente, au guichet, ou à l'Atelier ?
func _dossier_pending(id: int) -> bool:
	for w: Dictionary in Game.waiting:
		if int(w.get("dossier", -1)) == id:
			return true
	if dossier_id == id and _soul_in_progress():
		return true
	if bench != null and bench.dossier == id:
		return true   # [banc] il patiente sur le côté
	return Game.has_job() and int(Game.current_job.get("dossier", -1)) == id


## Une âme est au guichet et n'a pas encore été servie.
func _soul_in_progress() -> bool:
	return state != State.LEAVING


## Salle d'attente (Bureau des Rêves) : complète les places libres avec les âmes qui passeront ensuite.
func _refill_waiting() -> void:
	var cap := Game.waiting_capacity()
	while Game.waiting.size() < cap:
		var prev := Game.last_emotion
		if not Game.waiting.is_empty():
			prev = int(Game.waiting[Game.waiting.size() - 1]["emotion"])
		elif _soul_in_progress():
			prev = spirit_emotion
		var ahead := Game.waiting.size() + (1 if _soul_in_progress() else 0)
		var e := _draw_soul(prev, ahead)
		e["seed"] = randi()
		e["perso"] = _waiting_perso(e)
		Game.waiting_add(e)


## Le personnage d'une âme en attente : celui de son dossier, sinon un de son émotion qui n'attend pas déjà.
func _waiting_perso(e: Dictionary) -> String:
	var did := int(e["dossier"])
	if did >= 0 and SpiritRoster.DOSSIERS.has(did):
		return String(SpiritRoster.DOSSIERS[did])
	var taken: Array = [spirit.character_id] if _soul_in_progress() else []
	for w: Dictionary in Game.waiting:
		taken.append(String(w.get("perso", "")))
	var sd := int(e["seed"])
	var id := SpiritView.pick(int(e["emotion"]), sd)
	for k in 6:
		if not taken.has(id):
			break
		id = SpiritView.pick(int(e["emotion"]), sd + 7919 * (k + 1))
	return id


## Choisit l'âme `i` de la salle d'attente (Game.waiting_souls) : elle passera au guichet dès qu'il sera libre, après un
## Dossier Prioritaire s'il y en a un. Sans choix, la première passe. false si cette âme n'existe pas.
func call_waiting(i: int) -> bool:
	return Game.waiting_choose(i)


func _item_emotion(id: int) -> int:
	if id >= 100:
		return int(DossiersData.by_id(id).get("emotion", 0))
	return int(ItemsData.ITEMS[id]["emotion"])


## Mise en place de l'âme au guichet : les plus larges (DecorData.SOUL_SCALE, mesuré sur leur dessin) sont affichées un peu
## plus petites, autour de leurs pieds, pour tenir entre la fiche et la bulle sans dépasser de leur case ni trop avancer
## devant le classeur. Les autres : taille 1.
func fit_soul() -> void:
	var s := float(DecorData.SOUL_SCALE.get(spirit.character_id, 1.0))
	spirit.pivot_offset = SpiritView.FEET
	spirit.scale = Vector2(s, s)
	spirit.keep_gauge_size(s)   # la jauge de patience garde sa taille même quand l'âme est réduite


func _spawn(resume: bool = false) -> void:
	if _tween:
		_tween.kill()
	dossier_id = -1
	is_broken = false
	_resuming = resume and Game.has_job()
	_repair_extra = 1.0
	var entry: Dictionary = {}
	if resume and Game.has_job():
		var job := Game.current_job
		spirit_emotion = int(job["emotion"])
		target_item = int(job["item_id"])
		dossier_id = int(job["dossier"])
		is_broken = true
	else:
		var workshop := Game.levels[Game.F_WORKSHOP] >= 1
		# l'âme qui passe : celle de la salle d'attente (Bureau des Rêves), sinon tirée à l'instant
		if not staged.is_empty():
			entry = staged   # [bande-annonce] l'âme imposée par la bande-annonce (une seule fois)
			staged = {}
		elif bench.called:
			entry = bench.take()   # [banc] le fantôme qui patientait sur le côté repasse avant tout le monde
		elif Game.waiting_capacity() > 0:
			state = State.LEAVING   # le guichet est libre : la salle d'attente se complète sans compter l'âme partie
			_refill_waiting()
			entry = Game.waiting_take()
		if entry.is_empty():
			entry = _draw_soul(Game.last_emotion, 0)
		spirit_emotion = int(entry["emotion"])
		if int(entry.get("dossier", -1)) >= 0:
			dossier_id = int(entry["dossier"])
			target_item = dossier_id
			is_broken = true
		else:
			var pool := ItemsData.items_for_emotion(spirit_emotion)
			target_item = int(entry["item"]) if entry.has("item") else int(pool.pick_random())
			is_broken = workshop and not entry.has("item") and randf() < Game.BROKEN_CHANCE

	clue_level = 0
	mistakes = 0
	_forgiven = false
	patience = 0.0
	if _parting_t <= 0.0:   # sinon le dernier mot de l'âme qui part reste lisible pendant l'entrée de celle-ci
		bubble_k = 0.0
		_bubble_text = ""
		_bubble_marks = []
	_clue_text = ""
	_temp_t = 0.0
	_clue_sd = randi()
	if entry.has("clue_sd"):
		_clue_sd = int(entry["clue_sd"])   # [bande-annonce] son indice est choisi d'avance
	_wait_time = 0.0
	_idle_time = 0.0
	_impatient_fired = false
	_was_angry = false
	_grumble_n = 0
	_grumble_t = 0.0
	spirit.anger = 0.0
	_ear_t = 0.0
	_arm_tried = false
	_arm_luck = -1.0
	_story_lines = []
	_story_i = -1
	fold.reset()   # [recit] le fantôme suivant repart déplié
	Game.story_reading = false
	spirit.story_mark = false
	spirit.modulate.a = 1.0
	# Le personnage : celui du dossier, sinon un de ceux de l'émotion (jamais un des six derniers montrés). L'âme qui revient
	# chercher son objet réparé à la reprise d'une partie garde son personnage et sa fiche (rangés dans le travail en cours).
	var perso := ""
	var soul_seed := randi()
	if resume and Game.has_job():
		perso = String(Game.current_job.get("perso", ""))
		soul_seed = int(Game.current_job.get("lore_seed", soul_seed))
	elif entry.has("seed"):   # l'âme de la salle d'attente garde le personnage qu'on y a vu
		perso = String(entry.get("perso", ""))
		soul_seed = int(entry["seed"])
	spirit.setup_soul(spirit_emotion, dossier_id, soul_seed, perso)
	fit_soul()
	spirit.position = Vector2(-300.0, SPIRIT_REST.y)
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var t_in := _entry_plan(d)   # [porte] 0,9 × délai, moins le retard de l'âme servie qui finissait de parler
	_entry_place()   # [entree] prototype : un autre point de départ que le bord gauche (rien si entry_style vaut LEFT)
	card.emotion = spirit_emotion
	_make_lore(resume)
	_build_belt(resume and Game.has_job())

	state = State.ENTERING
	_tween = create_tween()
	_tween.tween_property(spirit, "position", SPIRIT_REST, Access.dur(t_in)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_entry_tween(_tween, t_in)   # [entree] prototype : taille, opacité et trace, sur la même durée que le trajet
	bench.hand_over(spirit, _tween, Access.dur(t_in), SPIRIT_REST)   # [banc] revenu du côté : il part de là où il patientait
	if resume and Game.has_job():
		_tween.tween_callback(_enter_repairing)
	else:
		_tween.tween_callback(_arrived)
	if Game.waiting_capacity() > 0:
		_refill_waiting()


# --- [entree] D'où vient l'âme (réglage `entry_style` : par la porte depuis le 11 déc. 2026) --------------------------

## Vrai si l'âme entre autrement que par le bord gauche. Jamais en mouvements réduits : elle est posée à sa place.
func _entry_on() -> bool:
	return entry_style != Entry.LEFT and not Access.reduced_motion and not bench.called   # [banc] il revient du côté


## Le point de départ de l'âme qui entre (appelée par `_spawn`, juste après sa mise en place d'aujourd'hui).
func _entry_place() -> void:
	if _entry_fade:
		_entry_fade.kill()
	if entry_style == Entry.DOOR and Access.reduced_motion and not bench.called:
		spirit.modulate.a = 0.0   # posée à sa place, elle y paraît en fondu (_entry_tween) ; la porte ne bouge pas
		return
	if not _entry_on():
		return
	match entry_style:
		Entry.WINDOW:
			_entry_window_step(0.0, spirit.scale.x)
		Entry.COUNTER:
			spirit.position = SPIRIT_REST + Vector2(0.0, _entry_depth(spirit.scale.x))
			spirit.modulate.a = 0.0
		Entry.WALL:
			spirit.scale *= 0.84
			spirit.position = SPIRIT_REST + Vector2(0.0, -6.0)
			spirit.modulate.a = 0.0
		Entry.DOOR:
			_entry_door_step(0.0, spirit.scale.x)


## Derrière le guichet : de combien l'âme (à l'échelle `s`) descend pour disparaître. Le haut de sa tête ou de sa coiffe
## part juste sous le plateau (`DecorData.CUT`), pour qu'on la voie monter dès le début, quelle que soit sa taille.
func _entry_depth(s: float) -> float:
	var info: Dictionary = SpiritRoster.SOULS[spirit.character_id]
	var lift := maxf(0.0, float(info["lift"]) - SpiritView.BASE_LIFT)
	var tall := ((info["anchor"] as Vector2).y - (info["head"] as Vector2).y + lift) * s
	return tall + DecorData.CUT - (SPIRIT_REST.y + SpiritView.FEET.y) + ENTRY_HIDE


## Ce qui accompagne le trajet de l'âme, ajouté au tween de son entrée sur la même durée `t` : elle grandit, elle
## devient opaque, et laisse une trace pâle là où elle traverse (vitre, papier peint) ; la porte s'ouvre et se referme.
func _entry_tween(tw: Tween, t: float) -> void:
	if entry_style == Entry.DOOR and Access.reduced_motion and not bench.called:
		# à part du tween de l'entrée : l'âme est à sa place, jouable tout de suite, pendant qu'elle paraît
		_entry_fade = spirit.create_tween()
		_entry_fade.tween_property(spirit, "modulate:a", 1.0, DOOR_FADE)
		return
	if not _entry_on():
		return
	var s := float(DecorData.SOUL_SCALE.get(spirit.character_id, 1.0))
	match entry_style:
		Entry.DOOR:
			# ajouté après le trajet d'aujourd'hui dans le même pas du tween : c'est cette courbe qui place l'âme
			tw.parallel().tween_method(_entry_door_step.bind(s), 0.0, 1.0, t)
			SoulDoor.let_in(t, _door_show)
		Entry.WINDOW:
			# ajouté après le trajet d'aujourd'hui dans le même pas du tween : c'est cette courbe qui place l'âme
			tw.parallel().tween_method(_entry_window_step.bind(s), 0.0, 1.0, t)
			_entry_trace(ENTRY_GLASS, Vector2(44.0, 60.0), Vector2(104.0, 142.0), maxf(t * 0.8, 0.3), 0.6)
		Entry.COUNTER:
			tw.parallel().tween_property(spirit, "modulate:a", 1.0, t * 0.15)
		Entry.WALL:
			tw.parallel().tween_property(spirit, "scale", Vector2(s, s), t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			# elle ne paraît qu'au tiers du temps : l'âme qui repart au même endroit s'est déjà écartée et bien effacée
			tw.parallel().tween_property(spirit, "modulate:a", 1.0, t * 0.6).set_delay(t * 0.3)
			_entry_trace(SPIRIT_REST + Vector2(130.0, 175.0), Vector2(150.0, 190.0), Vector2(320.0, 390.0), maxf(t * 1.3, 0.4), 0.7)


## Par la fenêtre, de `u` = 0 (toute petite dans le carreau : elle vient de loin) à 1 (à sa place, à sa taille `s`) :
## elle paraît dans la vitre, la traverse sans hâte, puis descend vers le guichet en grandissant, sur une courbe douce
## qui passe plus bas que la ligne droite : devant le balancier de l'horloge plutôt que devant le chat.
func _entry_window_step(u: float, s: float) -> void:
	var k := u * u * (3.0 - 2.0 * u)   # départ et arrivée en douceur
	var sc := lerpf(ENTRY_SMALL * s, s, k)
	var rest := SPIRIT_REST + SpiritView.FEET - Vector2(0.0, ENTRY_BODY * s)   # milieu du corps, l'âme à sa place
	var ctrl := ENTRY_GLASS.lerp(rest, 0.45) + Vector2(0.0, 26.0)
	var c := ENTRY_GLASS.lerp(ctrl, k).lerp(ctrl.lerp(rest, k), k)
	spirit.scale = Vector2(sc, sc)
	spirit.position = c - SpiritView.FEET + Vector2(0.0, ENTRY_BODY * sc)
	spirit.modulate.a = clampf(u / 0.18, 0.0, 1.0)


## Par la porte de la salle d'attente, de `u` = 0 (sur le seuil, un peu plus petite : elle vient de la file) à 1 (à sa
## place, à sa taille `s`) : elle paraît sur le seuil une fois la porte ouverte (`_door_show` : DOOR_SHOW, ou dès le
## départ si la porte l'est déjà), y prend corps pendant que l'ombre de tête de la file s'efface (en 3/8 de son trajet
## visible, de DOOR_SHOW à DOOR_LIT), et vient sous la lampe en grandissant, départ et arrivée en douceur.
func _entry_door_step(u: float, s: float) -> void:
	var k := smoothstep(_door_show, 1.0, u)
	var sc := lerpf(DoorData.ENTRY_SCALE * s, s, k)
	spirit.scale = Vector2(sc, sc)
	spirit.position = DoorData.ENTRY_FEET.lerp(SPIRIT_REST + SpiritView.FEET, k) - SpiritView.FEET
	var lit := (DOOR_LIT - DOOR_SHOW) / (1.0 - DOOR_SHOW) * (1.0 - _door_show)
	spirit.modulate.a = clampf((u - _door_show) / lit, 0.0, 1.0)


## [porte] L'entrée de l'âme qui arrive (appelée par `_spawn`) : 0,9 × délai `d`, dont DOOR_SHOW à attendre que la
## porte s'ouvre. Si l'âme servie est partie `_late` s plus tard qu'avant (elle finissait de parler, ou attendait son
## objet), l'entrée l'absorbe : l'attente au seuil d'abord (la porte est déjà ouverte), puis le trajet, jamais plus court
## que ENTRY_MIN × son trajet visible. Règle `_door_show` ; renvoie la durée de l'entrée.
func _entry_plan(d: float) -> float:
	var t := 0.9 * d
	var late := _late
	_late = 0.0
	var t_in := maxf(t - late, ENTRY_MIN * (1.0 - DOOR_SHOW) * t)
	_door_show = maxf(DOOR_SHOW * t - late, 0.0) / t_in
	return t_in


## La trace : une tache de lumière pâle, derrière l'âme et devant le mur, qui s'élargit de `from` à `to` et s'efface
## en `t` secondes.
func _entry_trace(center: Vector2, from: Vector2, to: Vector2, t: float, alpha: float) -> void:
	if _entry_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.5, Color(1.0, 1.0, 1.0, 0.45))
		_entry_tex = GradientTexture2D.new()
		_entry_tex.gradient = grad
		_entry_tex.fill = GradientTexture2D.FILL_RADIAL
		_entry_tex.fill_from = Vector2(0.5, 0.5)
		_entry_tex.fill_to = Vector2(1.0, 0.5)
		_entry_tex.width = 96
		_entry_tex.height = 96
	var trace := TextureRect.new()
	trace.name = "EntryTrace"
	trace.texture = _entry_tex
	trace.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trace.stretch_mode = TextureRect.STRETCH_SCALE
	trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trace.show_behind_parent = true
	trace.size = to
	trace.pivot_offset = to * 0.5
	trace.position = center - to * 0.5
	trace.scale = from / to
	trace.modulate = Color(Sketch.WHITE, alpha)
	add_child(trace)
	move_child(trace, spirit.get_index())   # même plan que l'âme, juste derrière elle
	var tw := trace.create_tween()
	tw.tween_property(trace, "scale", Vector2.ONE, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(trace, "modulate:a", 0.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(trace.queue_free)

# --- [entree] fin -----------------------------------------------------------------------------------------------------


## Compose le tapis : l'objet attendu noyé parmi des intrus, de plus en plus ressemblants quand on avance.
func _build_belt(without_target: bool) -> void:
	var n := Game.belt_count()
	var decoys_needed := n - 1
	var similar: Array = []
	var others: Array = []
	for id in ItemsData.ITEMS.size():
		if id == target_item:
			continue
		# Jamais deux objets que le même indice pourrait désigner (ours et marionnette, épingle et plume…).
		if ItemsData.confusable(target_item, id):
			continue
		if _item_emotion(id) == spirit_emotion:
			similar.append(id)
		else:
			others.append(id)
	similar.shuffle()
	others.shuffle()
	var want_similar := mini(roundi(decoys_needed * Game.similar_ratio()), similar.size())
	var picked: Array = similar.slice(0, want_similar)
	var far: Array = others.slice(0, decoys_needed - picked.size())
	# Tri Magnétique : retire quelques intrus sans rapport avec l'émotion (le Recyclage en tire un peu de Poussière)
	var removed := mini(Game.magnet_removal(decoys_needed), far.size())
	picked.append_array(far.slice(removed))
	if not without_target:
		var dust := Game.recycle_intruders(removed)
		if not dust.is_zero():
			_float_text("{pn} +%s" % dust.format(), Vector2(BELT_INNER.position.x + 24.0, BELT_INNER.position.y - 46.0))
	if not without_target:
		picked.append(target_item)
	picked.shuffle()

	_belt_n = picked.size()
	# la boucle du tapis fait au moins la bande visible plus une case : un objet qui repasse à droite y entre caché
	var spacing := maxf(132.0, (BELT_INNER.size.x + ITEM_W) / maxf(_belt_n, 1))
	_belt_len = _belt_n * spacing
	var offset := randf() * spacing
	for i in MAX_BELT:
		var v := belt_items[i]
		v.rotation = 0.0
		if i < _belt_n:
			v.visible = true
			v.item_id = picked[i]
			v.broken = false
			v.special = false
			v.dim = false
			_belt_x[i] = fposmod(offset + i * spacing, _belt_len) - ITEM_W * 0.5
			v.position = Vector2(_belt_x[i], -4.0)
		else:
			v.visible = false
	_replie.built(self)   # [trappe] registre replié : la boucle s'allonge aussitôt (TapisReplie)


## [bande-annonce] Fait tourner la boucle du tapis d'un coup, sans changer l'écart entre les objets, pour que le milieu
## de l'objet `item_id` soit à l'abscisse `x` (écran). Faux s'il n'est pas sur le tapis.
func belt_place(item_id: int, x: float) -> bool:
	for i in _belt_n:
		if belt_items[i].item_id != item_id or not belt_items[i].visible:
			continue
		var shift := x - BELT_INNER.position.x - ITEM_W * 0.5 - _belt_x[i]
		for j in _belt_n:
			_belt_x[j] = fposmod(_belt_x[j] + shift + ITEM_W, _belt_len) - ITEM_W
			belt_items[j].position.x = _belt_x[j]
		return true
	return false


## Génère la fiche de l'âme (ordinaire ou Dossier Prioritaire).
func _make_lore(resume: bool) -> void:
	if dossier_id >= 0:
		var d := DossiersData.by_id(dossier_id)
		lore = {
			"name": d.get("name", "?"), "age": int(d.get("age", 0)), "job": d.get("job", ""),
			"death": SoulsLore.dossier_death(d), "death_label": SoulsLore.dossier_label(d),   # Barnabé : « Plus belle bêtise »
			"item_line": SoulsLore.dossier_item_line(d),   # sans le nom de l'objet : la fiche s'affiche pendant la recherche
			"broken_line": "", "serve_line": d.get("serve_line", ""),
		}
	else:
		lore = SoulsLore.generate(spirit_emotion, target_item, spirit.soul_seed, spirit.character_id)
	# en-tête : le numéro du dossier pour un Dossier Prioritaire (Léo : 31), sinon le numéro de passage
	var number := int(DossiersData.by_id(dossier_id).get("number", 0)) if dossier_id >= 0 else Game.souls_served + 1
	card.show_for(lore, number, dossier_id >= 0, is_broken, resume)


func _arrived() -> void:
	if state != State.ENTERING:
		return   # arrivée périmée : le comptoir est déjà passé à autre chose, on ne rouvre ni l'attente ni un récit par-dessus
	# Dossier prioritaire : le fantôme raconte d'abord son histoire (une seule fois par partie), on cherche son objet ensuite.
	if dossier_id >= 0 and not Game.story_heard(dossier_id):
		var telling := _story_source()
		if not telling.is_empty():
			_begin_story(telling)
			return
	state = State.WAITING
	_mutter_t = randf_range(6.0, 10.0)
	_fast_t = 0.0
	_fast_said = false
	var first_soul: bool = Game.souls_served == 0
	if first_soul:
		_say_temp(BanterData.welcome_line(), 8.0)
	elif _parting_t > 0.2 and _bubble_text != "":
		_temp_t = _parting_t   # le merci de l'âme précédente finit d'être lu : celle qui arrive ne salue pas par-dessus
	else:
		# une âme dessinée sur deux salue à sa façon (BanterData.PERSO_HELLO) ; les fantômes de dossier ont leurs répliques
		var hello := BanterData.hello_for(spirit.character_id, randi()) if dossier_id < 0 and randf() < 0.5 else ""
		_say_temp(hello if hello != "" else BanterData.line("arrival", dossier_id, randi()), 3.0)
	# Scanners d'Aura : l'âme donne spontanément son indice précis, sans rien te coûter
	if randf() < Game.stat("reveal_chance"):
		_give_clue(2)


# --- Récit d'un fantôme de dossier ------------------------------------------------

## Ce que le fantôme d'un dossier raconte au guichet : son récit à la première personne (« telling »), à défaut sa fiche (« story »).
func _story_source() -> Array:
	var d := DossiersData.by_id(dossier_id)
	var lines: Array = d.get("telling", [])
	if lines.is_empty():
		lines = d.get("story", [])
	return lines


## Il salue, un « ? » rouge au-dessus de la tête, et attend qu'on l'écoute. Pendant ce temps rien ne s'use :
## ni sa patience, ni le rythme, ni le bonus de restauration ; le bras ne touche pas à son objet.
func _begin_story(lines: Array) -> void:
	state = State.STORY
	_story_lines = lines
	_story_i = -1
	_story_idle = 0.0
	_story_aside_t = 0.0   # [banc]
	fold.reset()           # [recit] déplié ; son coin se soulève une fois, pour qu'on le remarque
	fold.peek()
	spirit.story_mark = true
	Game.story_reading = true
	_temp_t = 0.0
	_say(BanterData.line("arrival", dossier_id, randi()))
	Game.fire("first_story")


## [banc] Personne n'écoute le fantôme d'un dossier alors que le guichet tourne seul (StoryBench.automation_ready) : au
## bout de STORY_ASIDE s, il dit qu'il patiente, puis se pousse sur le côté (_story_seat) et le guichet reprend. Un clic
## sur lui avant qu'il parte lance son récit comme d'habitude.
func _tick_story_aside(delta: float) -> void:
	if state != State.STORY or _story_i >= 0 or _story_aside_t < 0.0 or not StoryBench.automation_ready():
		return
	_story_aside_t += delta
	if _story_aside_t < STORY_ASIDE:
		return
	_story_aside_t = -1.0
	var line := StoryBench.aside_line(dossier_id, randi())
	_say(line)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(read_secs(line))
	_tween.tween_callback(_story_seat)


## [banc] Il quitte le guichet pour le côté (StoryBench), son récit toujours à écouter ; l'âme suivante entre.
func _story_seat() -> void:
	if state != State.STORY or _story_i >= 0:
		return   # on a commencé à l'écouter entre-temps
	bench.seat(spirit, dossier_id, spirit_emotion)
	spirit.story_mark = false
	spirit.modulate.a = 0.0   # c'est la copie du côté qu'on voit ; _spawn rend l'âme du guichet à l'âme suivante
	Game.story_reading = false
	_story_lines = []
	fold.reset()   # [recit]
	_hide_bubble()
	state = State.LEAVING
	_spawn()


## Un clic sur le fantôme ou sur sa bulle : la phrase en cours s'affiche en entier, puis on passe à la suivante.
func _advance_story() -> void:
	if state != State.STORY:
		return
	if _story_i >= 0:
		if not _bubble_typer.done:
			_bubble_typer.finish()
			_story_idle = 0.0
			return
		if _story_idle < STORY_MIN_READ:
			return   # double clic : la phrase vient de s'afficher, on ne la saute pas
	_story_i += 1
	if _story_i >= _story_lines.size():
		_finish_story()
		return
	_story_idle = 0.0
	_story_t = 0.0
	Audio.sfx("reveal" if _story_i == 0 else "paper")
	_say(String(_story_lines[_story_i]), 36.0)


## L'histoire est dite : elle ne sera plus rejouée, et le fantôme décrit enfin ce qu'il cherche.
func _finish_story() -> void:
	Game.mark_story_heard(dossier_id)
	Game.story_reading = false
	spirit.story_mark = false
	_story_lines = []
	_story_i = -1
	fold.reset()   # [recit]
	state = State.WAITING
	_wait_time = 0.0
	_idle_time = 0.0
	_mutter_t = randf_range(6.0, 10.0)
	_fast_t = 0.0
	_fast_said = false
	_give_clue(2 if randf() < Game.stat("reveal_chance") else 1)


func _on_story_zone_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if state == State.STORY:
			_advance_story()
		elif not _bubble_typer.done:
			_bubble_typer.finish()   # un clic sur la bulle : la réplique s'écrit d'un coup
			Audio.voice_end()


func _enter_repairing() -> void:
	if not Game.has_job():
		# la réparation s'est terminée (ou le prestige a effacé le travail) pendant l'entrée de l'âme : ne pas rester bloqué
		_serve(_repair_extra)   # bonus de la réparation terminée pendant l'entrée (1.0 si rien n'a été restauré)
		return
	state = State.REPAIRING
	clue_level = 2
	card.inspected()
	_say(_line("waiting"))


# --- Paroles de l'âme ----------------------------------------------------------

## `hurried` : [porte] le dernier mot de l'âme servie, dit plus vite qu'à 60 car./s pour être dit à temps : sa voix le
## suit quand même (Audio tait une réplique écrite au-delà de 70 car./s : c'est l'indice qui reprend sa place d'un trait).
func _say(text: String, speed: float = 60.0, hurried: bool = false) -> void:
	# mots clés : `[[mot]]` dans les données ; frappe, voix, longueurs et découpage sur le texte sans crochets
	_bubble_marks = Typewriter.mark_ranges(text)
	text = Typewriter.strip_marks(text)
	_parting_t = 0.0   # une nouvelle réplique remplace le dernier mot de l'âme partie
	if fold.holds():
		fold.set_folded(false)   # [recit] récit replié : une nouvelle réplique rouvre la bulle, pour qu'on la lise
	_bubble_text = text
	_bubble_typer.start(text, TYPE_DELAY, speed, false)
	# sa voix : celle de son personnage s'il en a un, sinon celle de son dossier ou de sa graine (muette si le texte revient d'un trait)
	var who: Variant = spirit.get("character_id")
	Audio.voice_begin(text, minf(speed, 60.0) if hurried else speed, String(who) if (who is String or who is StringName) else "", _clue_sd, dossier_id)
	if Access.reduced_motion:
		bubble_k = 1.0
	elif bubble_k < 0.99:
		create_tween().tween_property(self, "bubble_k", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Réplique passagère (réaction) ; l'indice reprend ensuite sa place. Elle reste au moins le temps d'être lue.
func _say_temp(text: String, secs: float) -> void:
	_temp_t = maxf(secs, read_secs(text))
	_say(text)


## Colère de l'âme (SpiritView.anger) selon son attente `l`, comptée en patiences (1 = 30 s d'usure) : nulle avant le seuil
## d'inquiétude (0,82), elle point jusqu'à 0,3 quand la patience est à bout (1), puis monte jusqu'à 1 en 20 s de retard.
static func anger_for(l: float) -> float:
	if l <= ANGER_FROM:
		return 0.0
	if l < 1.0:
		return 0.3 * smoothstep(ANGER_FROM, 1.0, l)
	return 0.3 + 0.7 * smoothstep(1.0, 1.0 + ANGER_RAMP / PATIENCE_TIME, l)


## Temps qu'il faut pour lire `text` dans la bulle, depuis le début de la frappe.
static func read_secs(text: String) -> float:
	return READ_PAD + Typewriter.strip_marks(text).length() / READ_CPS


func _hide_bubble() -> void:
	Audio.voice_end()   # la bulle se ferme : l'âme se tait
	if Access.reduced_motion:
		bubble_k = 0.0
		return
	create_tween().tween_property(self, "bubble_k", 0.0, 0.25)


func _give_clue(level: int) -> void:
	if Game.stat("skip_vague") > 0.0:
		level = 2   # dossier d'Ines : l'âme trouve ses mots du premier coup, plus d'indice vague
	clue_level = level
	_clue_ms = Time.get_ticks_msec()
	_clue_text = ClueData.clue(target_item, level, _clue_sd + level * 977)
	_temp_t = 0.0
	_say(_clue_text)
	card.inspected()
	Audio.sfx("reveal")


func _on_spirit_pressed() -> void:
	if state == State.STORY:
		if fold.holds():
			fold.set_folded(false)   # [recit] replié : un clic sur lui déplie son récit là où il en était, sans le faire avancer
			return
		_advance_story()
		return
	if state != State.WAITING:
		# retour léger : un petit son doux, et un sursaut seulement si l'âme est posée (pas pendant son entrée/sortie)
		var t_ms := Time.get_ticks_msec()
		if t_ms - _nudge_ms >= 700:
			_nudge_ms = t_ms
			Audio.sfx("hover")
			if state == State.REPAIRING:
				_shake(spirit, SPIRIT_REST.x)
		return
	# trop de clics trop vite : il a des chatouilles
	var now := Time.get_ticks_msec() / 1000.0
	_click_times.append(now)
	while not _click_times.is_empty() and now - _click_times[0] > 2.5:
		_click_times.pop_front()
	if _click_times.size() >= 7:
		_click_times.clear()
		Audio.sfx("giggle")
		Game.tickles += 1
		_say_temp(BanterData.line("tickle", dossier_id, randi()), 3.0)
		return
	if clue_level == 0:
		_give_clue(1)
	elif clue_level == 1:
		if Time.get_ticks_msec() - _clue_ms < 500:
			return   # double clic accidentel : l'indice vague n'a pas pu être lu, on ne facture pas l'insistance
		# insister coûte de la patience : l'âme s'agace d'avoir à se répéter
		_wait_time += PATIENCE_TIME * INSIST_PENALTY
		_give_clue(2)


# --- Choix de l'objet -----------------------------------------------------------

func _on_item_pressed(view: ItemView) -> void:
	if state == State.STORY:
		# on ne fouille pas dans ses affaires avant de l'avoir écouté
		_shake(spirit, SPIRIT_REST.x)
		Audio.sfx("error")
		if _story_i < 0:
			# Barnabé (chien) ne parle pas : il a sa propre réplique, en didascalie
			var nc := BanterData.no_clue_line(dossier_id, randi())
			_say(nc if nc != "" else String(NO_CLUE_LINES.pick_random()))
		return
	if state != State.WAITING:
		return
	if clue_level == 0:
		_shake(spirit, SPIRIT_REST.x)
		Audio.sfx("error")
		_say_temp(String(NO_CLUE_LINES.pick_random()), 2.6)
		return
	if view.item_id != target_item:
		if view.flash > 0.0:
			return   # même mauvais objet cliqué deux fois de suite (double clic) : une seule erreur
		Game.mistakes_total += 1
		_wiggle(view)
		Audio.sfx("error")
		Game.fire("first_wrong")
		_say_temp(_line("wrong"), 3.2)
		if not _forgiven and Game.stat("forgive_first") > 0.0:
			# Formulaire de réclamation : la première erreur de l'âme est classée sans suite (patience, récompense et
			# rythme intacts)
			_forgiven = true
			_float_text("Classé sans suite", Vector2(BELT_INNER.position.x + view.position.x, 500.0))
			return
		mistakes += 1
		_wait_time += PATIENCE_TIME * WRONG_PENALTY
		if Game.stat("combo_guard") <= 0.0:   # dossier de Rosa : une erreur ne fait plus tomber le Rythme
			Game.combo = 0
			Game.combo_timer = 0.0
		return
	if not _arm_grabbing:
		bench.nudge()   # [banc] tu sers toi-même : le fantôme qui patiente sur le côté repasse juste après
	if is_broken and Game.levels[Game.F_WORKSHOP] >= 1:
		_break_and_send(view)
	else:
		_give_item(view)   # l'objet vole jusqu'à l'âme et quitte le tapis (agent pince)
		_serve(1.0, _arm_grabbing)


## L'objet attendu se brise dans les mains du guichetier (rien ne le signalait sur le tapis).
func _break_and_send(view: ItemView) -> void:
	state = State.REPAIRING
	view.broken = true
	card.object_broke()   # la fiche peut maintenant dire comment il s'est brisé
	Audio.sfx("piece")
	_float_text("Il se brise !", Vector2(BELT_INNER.position.x + view.position.x, 500.0))
	if _break_tw:
		_break_tw.kill()
	_break_tw = create_tween()
	_break_tw.tween_interval(0.8)
	_break_tw.tween_callback(func() -> void:
		view.visible = false
		_send_to_workshop())


func _send_to_workshop() -> void:
	var fragments := randi_range(3, 5)
	Audio.sfx("pneu")
	Game.start_job(target_item, fragments, spirit_emotion, dossier_id)
	Game.current_job["perso"] = spirit.character_id   # l'âme qui reviendra chercher l'objet réparé sera la même…
	Game.current_job["lore_seed"] = spirit.soul_seed   # … avec la même fiche (relus par `_spawn` à la reprise)
	_clue_text = ""
	_temp_t = 0.0
	_say(_line("waiting"))
	_float_text("Envoyé à l'Atelier", spirit.position + Vector2(40.0, 40.0))
	job_sent.emit()


## Prestige / cycle cosmique : l'Atelier disparaît avec son objet en cours. L'âme qui attendait la réparation repart,
## et un nouveau fantôme arrive (sinon le comptoir resterait bloqué en réparation, sans aucune réplique).
func _on_job_cancelled() -> void:
	if _break_tw:
		_break_tw.kill()
	if state == State.REPAIRING or (state == State.ENTERING and _resuming):
		_clue_text = ""
		_temp_t = 0.0
		_spawn()


func _on_repair_finished(job: Dictionary, _summary: Dictionary) -> void:
	var extra := 1.0 + 0.5 * int(job["fragments"])
	if int(job["dossier"]) >= 0:
		extra *= 2.0
	if state == State.ENTERING and _resuming:
		_repair_extra = extra   # réparation finie pendant l'entrée de l'âme : _enter_repairing servira avec ce bonus
		return
	if state != State.REPAIRING:
		return
	_serve(extra)


func _serve(extra: float, by_arm: bool = false) -> void:
	state = State.LEAVING
	var reward := Game.serve_soul({
		"emotion": spirit_emotion, "impatient": patience >= 1.0, "extra": extra, "mistakes": mistakes,
		"item": target_item, "by_arm": by_arm, "perso": spirit.character_id,   # perso : commandes « de nuit » du Directeur
	})
	spirit.happy = true
	if by_arm and not Access.reduced_motion:
		spirit._hop_t = SpiritView.HOP_END   # servie par la pince : elle sautera de joie quand l'objet sera dans ses mains
	card.served()
	Game.log_soul({
		"name": lore.get("name", "?"), "job": lore.get("job", ""), "age": lore.get("age", 0),
		"death": lore.get("death", ""), "serve_line": Typewriter.strip_marks(String(lore.get("serve_line", ""))), "dossier": dossier_id >= 0,
		"death_label": lore.get("death_label", "Décès"),   # « Plus belle bêtise » pour une âme animale (lu par le Registre)
	})
	Audio.sfx("pick")
	Audio.sfx("stamp")
	if Game.chain >= 1:
		Audio.sfx("fusion")
	_float_text("{ee} +%s" % reward.format(), spirit.position + Vector2(130.0, 40.0))
	_clue_text = ""
	_temp_t = 0.0
	var quick := mistakes == 0 and _wait_time < 10.0 and randf() < 0.35
	# une seule réplique au départ, pour qu'on ait le temps de la lire : celle sur le bras s'il a servi (elle vaut merci)
	var said := _line("thanks")
	if by_arm:
		said = BanterData.line("grab", dossier_id, randi())
	elif quick:
		said = BanterData.line("praise", dossier_id, randi())
	if _was_angry:   # servie enfin après s'être fâchée : un merci du bout des lèvres
		said = BanterData.line("late_thanks", dossier_id, randi())
	spirit.anger = 0.0
	var cps := _parting_cps(said)   # [porte] dit à temps : la suivante n'entre qu'une fois le dernier mot dit
	_say(said, cps, cps > 60.0)
	_leave(SERVE_PAUSE, read_secs(said), TYPE_DELAY + Typewriter.strip_marks(said).length() / cps)


## [porte] Vitesse de frappe du dernier mot de l'âme servie : 60 car./s, ou plus vite s'il le faut pour qu'il soit dit
## au plus tard (SERVE_PAUSE + PARTING_LATE) × délai après le service, quand elle s'en va et que la suivante passe la
## porte (SERVE_PAUSE × délai en mouvements réduits : la suivante y paraît à sa place, sans trajet à raccourcir).
func _parting_cps(text: String) -> float:
	if parting != Parting.HURRY:
		return 60.0
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var by := (SERVE_PAUSE + (0.0 if Access.reduced_motion else PARTING_LATE)) * d - TYPE_DELAY
	return maxf(60.0, float(Typewriter.strip_marks(text).length()) / maxf(by, 0.02))


func _grind() -> void:
	state = State.LEAVING
	var gain := Game.grind_soul()
	_float_text("{pn} +%s" % gain.format(), spirit.position + Vector2(130.0, 40.0))
	_clue_text = ""
	_hide_bubble()
	_leave(0.2)


## L'âme repart pendant que la suivante entre (chevauchement, 9 déc. 2026 : le jeu à la main doit avoir du rythme). Après
## `pause` × délai d'âme, une copie d'elle s'envole en s'effaçant (`_part_ghost`) et la vue accueille l'âme suivante, qui
## entre en 0,9 × délai : elle est jouable (SERVE_PAUSE + 0,9) = 1,2 × délai après le service (avant : 3,75 × délai + 0,6 s).
## `read` : temps de lecture de sa dernière réplique, compté depuis le service ; sa bulle reste ouverte jusque-là, pendant
## l'entrée de la suivante (qui ne salue pas par-dessus), sauf si une nouvelle réplique la remplace.
## [porte] `said` : quand elle a fini de dire cette réplique, depuis le service. Elle ne part qu'une fois son dernier mot
## dit et son objet dans les mains (la pince le lui apporte) ; la porte reste ouverte, l'ombre de tête de la file attend,
## et l'entrée de la suivante absorbe ce retard (`_entry_plan`) : elle reste jouable 1,2 × délai après le service.
func _leave(pause: float, read: float = 0.0, said: float = 0.0) -> void:
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	_parting_t = read
	var go := pause * d
	if parting != Parting.OVERLAP:
		go = maxf(go, maxf(said, _arm_land_t))
	if entry_style == Entry.DOOR and not bench.called:   # [entree] la porte s'ouvre pendant que l'âme servie s'attarde (pas pour le fantôme du banc)
		SoulDoor.open_door(minf(SoulDoor.OPEN_TIME, pause * d))
	_tween = create_tween()
	_tween.tween_interval(go)
	_tween.tween_callback(func() -> void:
		if parting != Parting.OVERLAP and _parting_t > 0.0 and not _bubble_typer.done:
			_bubble_typer.finish()   # (à une image près : sa frappe et ce tween ne comptent pas le temps du même pas)
		_part_ghost()
		_late = go - pause * d
		_spawn())


## Copie de l'âme qui part : elle monte vers la droite et s'efface, pendant que la vraie vue accueille l'âme suivante
## (quand les âmes entrent par la porte : elle s'en va par la porte de sortie, SoulExit ; DOOR_AWAY n'est plus utilisé).
func _part_ghost() -> void:
	if spirit.character_id == "" or spirit.modulate.a < 0.05:
		return
	var d := maxf(Game.spawn_delay_mult(), 0.2)
	var ghost := SpiritView.new()
	ghost.show_behind_parent = true
	add_child(ghost)
	move_child(ghost, spirit.get_index())   # même plan que l'âme : derrière le guichet
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.setup_soul(spirit_emotion, dossier_id, spirit.soul_seed, spirit.character_id)
	ghost.pivot_offset = spirit.pivot_offset
	ghost.scale = spirit.scale
	ghost.keep_gauge_size(spirit.scale.x)
	ghost.position = spirit.position
	ghost.happy = true
	if parting != Parting.OVERLAP:
		ghost._hop_t = spirit._hop_t   # [porte] son saut de joie continue (partie plus tard, elle l'a commencé au guichet)
	_ghost = ghost
	var tw := ghost.create_tween()
	if _arm_land_t > 0.0 and not Access.reduced_motion:
		# la pince lui apporte son objet : elle l'attend avant de partir, et saute de joie en le recevant (_arm_landed) ;
		# l'âme suivante entre quand même (rythme inchangé)
		ghost._hop_t = SpiritView.HOP_END
		tw.tween_interval(_arm_land_t)
	if entry_style == Entry.DOOR:   # [sortie] elle s'en va par la porte de sortie, au fond du coin à droite (SoulExit)
		SoulExit.leave(ghost, tw, d, bench)
		return
	var away := DOOR_AWAY if entry_style == Entry.DOOR else Vector2(170.0, -140.0)
	tw.tween_property(ghost, "position", SPIRIT_REST + away, Access.dur(0.9 * d)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(ghost, "modulate:a", 0.0, Access.dur(0.9 * d))
	tw.tween_callback(ghost.queue_free)


## Mauvais objet : l'âme fait « non » de la tête, deux allers-retours qui s'éteignent tout seuls en 0,36 s (validé le
## 10 déc. 2026, au lieu de cinq à-coups égaux). Une nouvelle secousse remplace celle en cours.
func _shake(node: Control, base_x: float) -> void:
	if Access.reduced_motion:
		return
	if _shake_tw:
		_shake_tw.kill()
	_shake_tw = create_tween()
	_shake_tw.tween_method(func(t: float) -> void:
		if is_instance_valid(node):
			node.position.x = base_x + 9.0 * sin(TAU * 2.0 * t) * (1.0 - t) * (1.0 - t), 0.0, 1.0, 0.36)


## Le mauvais objet rougit un instant (les objets ne bougent jamais d'eux-mêmes) : flash dessiné par l'ItemView.
func _wiggle(node: ItemView) -> void:
	var tw := create_tween()
	tw.tween_property(node, "flash", 1.0, 0.08)
	tw.tween_property(node, "flash", 0.0, 0.45)


## Texte qui s'envole au-dessus du guichet. Un gain s'écrit « {ee} +12 » : l'icône de la monnaie, puis le montant.
func _float_text(s: String, pos: Vector2, z: int = 10) -> void:
	var tag: Control
	if CurrencyIcons.has_token(s):
		# icône + montant dessinés ensemble, avec le même liseré crème que le texte seul
		tag = Control.new()
		var base := Ui.body.get_ascent(FLOAT_FS)   # même ligne de base qu'un Label posé au même endroit
		tag.draw.connect(func() -> void:
			CurrencyIcons.text(tag, s, Vector2(0.0, base), FLOAT_FS, Sketch.INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, FLOAT_OUTLINE))
	else:
		var label := Label.new()
		label.text = s
		label.add_theme_font_override("font", Ui.body)
		label.add_theme_font_size_override("font_size", FLOAT_FS)
		label.add_theme_color_override("font_color", Sketch.INK)
		label.add_theme_color_override("font_outline_color", Sketch.CREAM)
		label.add_theme_constant_override("outline_size", FLOAT_OUTLINE)
		tag = label
	tag.position = pos
	tag.z_index = 0 if screen_open else z   # un écran couvre le guichet (l'Atelier…) : le texte passe dessous, pas par-dessus
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)
	var tw := create_tween()
	if not Access.reduced_motion:
		tw.tween_property(tag, "position:y", pos.y - 70.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(tag, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.tween_callback(tag.queue_free)


# --- Capsules de remerciement (étage Tubes) -----------------------------------------
# Game décide quand une capsule tombe et ce qu'elle vaut ; CapsuleTray les montre (jusqu'à trois dans le panier au bout
# du guichet), les fait ouvrir d'un clic et déplie leur mot de merci.

const CAPSULE_REST := CapsuleTray.AREA_CENTER   # milieu du panier à capsules plein et de son « ! »
const CAPSULE_ZONE := CapsuleTray.AREA_SIZE     # ce qu'ils couvrent


# --- Dessin -----------------------------------------------------------------------

func _draw() -> void:
	_draw_bubble()


## Le devant du décor, devant l'âme : guichet (plaque « GUICHET 404 » ; le gros tampon et son encreur sont à part,
## DeskStamp, depuis le 12 déc. 2026), tapis et ce qui porte le
## bouton.
## Une seule image opaque (fond_bas, sous DecorData.CUT) ; la teinte de l'heure est celle de la couche (modulate, dans _process).
func _paint_static(ci: CanvasItem) -> void:
	Background.put(ci, "fond_bas", Vector2.ZERO, Color.WHITE)


## Éléments animés (peu de formes) : bouton rond du tapis (image, enfoncé quand on le tient), jauge, joints du tapis, bras,
## tampons d'état.
func _paint_dynamic(ci: CanvasItem) -> void:
	var tint := Background.room_tint
	var intern_holds := pear_intern != null and pear_intern.visible and pear_intern.pressing
	Background.put_at(ci, "bouton_enfonce" if _is_holding() or intern_holds else "bouton", DecorData.BUTTON, tint)
	# jauge d'appui : un arc dans la gorge autour du bouton (sa piste claire est dans le fond), pleine quand on appuie
	_gauge_drawn = _gauge_k
	_paint_gauge(ci, _gauge_k)
	# [coin] le registre replié découvre la suite du tapis jusqu'à la trappe des réserves, au bord droit (coin_tunnel,
	# TrappeData) : ses joints défilent jusqu'au pied de son rideau, d'un seul trait depuis x 0 (ceux d'après passent sous
	# le capot : rien n'est peint sur la trappe)
	_dyn_corner = Background.corner_shown
	if _dyn_corner:
		_paint_belt_seams(ci, tint, DecorData.BELT_X0, 1280.0, TrappeData.SEAM_XL - 2.0)
	else:
		_paint_belt_seams(ci, tint)
	_paint_arm(ci)
	_paint_status(ci)
	# Ni étiquette « Avancer » sous le bouton ni consigne écrite : l'utilisateur les a fait retirer (4 déc. 2026). La
	# première âme explique le guichet dans sa bulle de bienvenue (BanterData.WELCOME).


## Le devant du décor qui change : la flaque de la lampe sur le guichet, puis les achats posés dessus (plante de bureau,
## tasse qui fume). Teintés selon l'heure ; mouvements réduits : rien ne bouge.
func _paint_decor(ci: CanvasItem) -> void:
	var tint := Background.room_tint
	var still := Access.reduced_motion
	var t := Time.get_ticks_msec() / 1000.0
	Background.put(ci, "flaque", Vector2.ZERO, Color(1.0, 1.0, 1.0, Background.lamp_on))
	if Game.equip_level("plante") > 0:
		Background.put_at(ci, "plante_bureau", DecorData.SUCCULENT, tint)
	if Game.equip_level("mug") > 0:
		Background.put_at(ci, "tasse", DecorData.MUG, tint)
		# trois filets de vapeur qui montent en ondulant et s'effacent, l'un après l'autre
		for k in 3:
			var foot: Vector2 = DecorData.STEAM[k]
			var u := 0.4 if still else fposmod(t / 2.6 + k / 3.0, 1.0)
			var sway := 0.0 if still else sin(t * 1.7 + k * 2.1) * 1.2
			Background.put_at(ci, "vapeur", foot + Vector2(sway, -9.0 * u), Color(1.0, 1.0, 1.0, 0.85 * sin(PI * u)))


## Jauge de vitesse : un arc lilas dans la gorge autour du bouton, de bas-gauche à bas-droite par le haut, sur `frac` de
## la course (DecorData.GAUGE : centre, rayon, largeur, angles de départ et de fin, aplatissement du bouton couché).
func _paint_gauge(ci: CanvasItem, frac: float) -> void:
	if frac <= 0.005:
		return
	var g: Array = DecorData.GAUGE
	var c: Vector2 = g[0]
	var rg: float = g[1]
	var w: float = g[2]
	var ky: float = g[5]
	var a0 := deg_to_rad(float(g[3]))
	var a1 := a0 + (deg_to_rad(float(g[4])) - a0) * frac
	var n := maxi(2, ceili(32.0 * frac))
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * rg, sin(a) * rg * ky))
	ci.draw_polyline(pts, Sketch.ACCENT, w, true)
	ci.draw_circle(pts[0], w * 0.5, Sketch.ACCENT)          # bouts arrondis, comme la piste
	ci.draw_circle(pts[n], w * 0.5, Sketch.ACCENT)


## Joints de la bande du tapis : ils fuient vers le point de fuite et défilent avec elle (même calcul que export_decor.py).
## Chacun est peint par tranches (DecorData.BELT_SEAM_BANDS) : la couleur des joints de la planche, mêlée au reflet de la
## bande à cette hauteur, comme s'ils étaient dessous. `tint` : la teinte de l'heure. `x_lo`, `x_hi` : la bande visible
## (le guichet ; ou, registre replié, le tapis vide du coin), toujours sur le même réseau de joints. `xl_max` : les joints
## au-delà (sur BELT_LINE) ne sont pas peints (registre replié : ils passent sous la trappe des réserves).
func _paint_belt_seams(ci: CanvasItem, tint: Color, x_lo: float = DecorData.BELT_X0, x_hi: float = DecorData.BELT_X1, xl_max: float = INF) -> void:
	var v := DecorData.VANISH
	var y0 := DecorData.BELT_SEAM_TOP
	var y1 := DecorData.BELT_SEAM_BOTTOM
	var k := 1.0 / (DecorData.BELT_LINE - v.y)
	var segs := PackedVector2Array()
	var cols := PackedColorArray()
	# les joints qui croisent la bande x_lo..x_hi quelque part entre y0 et y1 (sur BELT_LINE : de xl_lo à xl_hi)
	var f0 := (y0 - v.y) * k
	var f1 := (y1 - v.y) * k
	var xl_lo := v.x + minf((x_lo - v.x) / f0, (x_lo - v.x) / f1)
	var xl_hi := v.x + maxf((x_hi - v.x) / f0, (x_hi - v.x) / f1)
	var i0 := floori((xl_lo - DecorData.BELT_X0 - _belt_phase) / DecorData.BELT_STEP)
	var i1 := ceili((xl_hi - DecorData.BELT_X0 - _belt_phase) / DecorData.BELT_STEP)
	for i in range(i0, i1 + 1):
		var xl := DecorData.BELT_X0 + i * DecorData.BELT_STEP + _belt_phase
		if xl > xl_max:
			continue
		var a := Vector2(v.x + (xl - v.x) * (y0 - v.y) * k, y0)
		var b := Vector2(v.x + (xl - v.x) * (y1 - v.y) * k, y1)
		# rognés à la bande visible
		var lo := 0.0
		var hi := 1.0
		var dx := b.x - a.x
		if absf(dx) < 0.001:
			if a.x < x_lo or a.x > x_hi:
				continue
		else:
			var t0 := (x_lo - a.x) / dx
			var t1 := (x_hi - a.x) / dx
			lo = maxf(lo, minf(t0, t1))
			hi = minf(hi, maxf(t0, t1))
		if lo >= hi:
			continue
		for band: Array in DecorData.BELT_SEAM_BANDS:
			var ta := maxf(lo, (float(band[0]) - y0) / (y1 - y0))
			var tb := minf(hi, (float(band[1]) - y0) / (y1 - y0))
			if ta < tb:
				segs.append(a.lerp(b, ta))
				segs.append(a.lerp(b, tb))
				cols.append((band[2] as Color) * tint)
	if not segs.is_empty():
		ci.draw_multiline_colors(segs, cols, 2.0, true)


## Le bras de saisie (acheté) : boîtier vissé sous la plaque, tige qui s'allonge, pince qui descend et se serre sur l'objet.
func _paint_arm(ci: CanvasItem) -> void:
	if Game.arm_accuracy() <= 0.0:
		return
	var tint := Background.room_tint
	Background.put(ci, "bras_boitier", Vector2.ZERO, tint)
	var claw_y := DecorData.ARM_CLAW0 + DecorData.ARM_DROP * _arm_drop
	var arm_x := DecorData.ARM_X + _arm_dx   # la pince se place devant l'objet choisi
	var rod: Dictionary = DecorData.PIECES["bras_tige"]
	var rod_tex := Background.tex("bras_tige")
	# pendant une prise, la tige et la pince sont au premier plan (_arm_fg_rod, _arm_fg_claw), devant les objets : pas ici
	if rod_tex != null and _arm_fg_claw == null:
		var ro: Vector2 = rod["origin"]
		ci.draw_texture_rect(rod_tex, Rect2(arm_x - ro.x, DecorData.ARM_Y0 - 1.0, (rod["rect"] as Rect2).size.x, claw_y - DecorData.ARM_Y0 + 1.0), false, tint)
	if _arm_fg_claw == null:
		Background.put_at(ci, "bras_pince_serree" if _arm_closed else "bras_pince", Vector2(arm_x, claw_y), tint)
	# repère de la zone de saisie sur le tapis
	ci.draw_line(Vector2(ZONE_X - ZONE_HALF, 676.0), Vector2(ZONE_X - ZONE_HALF, 682.0), Color(Sketch.ACCENT, 0.7), 2.0, true)
	ci.draw_line(Vector2(ZONE_X + ZONE_HALF, 676.0), Vector2(ZONE_X + ZONE_HALF, 682.0), Color(Sketch.ACCENT, 0.7), 2.0, true)


## La bulle de l'âme : son texte s'écrit à mesure qu'elle parle. Elle se place sous le mot de service s'il y en a un.
func _draw_bubble() -> void:
	if bubble_k <= 0.02 or _bubble_text == "":
		return
	var inner := BUBBLE_W - 28.0
	var lines := Typewriter.wrap(Ui.body, _bubble_text, 18, inner)
	var h := 26.0 + lines.size() * 22.0 + 12.0
	var k := bubble_k
	var by := _bubble_y
	var rect := Rect2(BUBBLE_X, by, BUBBLE_W, h)
	var text_a := 1.0
	if state == State.STORY:
		# [recit] la bulle du récit a un coin corné (ou une languette) : elle se replie pour laisser voir la scène
		_bubble_rect = fold.paint(self, rect, k, _story_lines.size(), _story_i)
		text_a = fold.text_alpha()
	else:
		_bubble_rect = rect
		draw_circle(Vector2(BUBBLE_X - 12.0, by + h * 0.6 + 16.0), 6.0 * k, Access.paper(Sketch.CREAM))
		draw_circle(Vector2(BUBBLE_X - 23.0, by + h * 0.6 + 30.0), 4.0 * k, Access.paper(Sketch.CREAM))
		var c := rect.get_center()
		Sketch.rrect(self, Rect2(c - rect.size * 0.5 * k, rect.size * k), 16.0 * k, Access.paper(Sketch.CREAM), Sketch.INK, Access.line_w(2.6), 31.0)
	if k < 0.9 or text_a <= 0.01:
		return
	var left := _bubble_typer.shown
	var start := 0   # position de la ligne dans le texte sans crochets (mots clés au rouge des tampons)
	var y := by + 28.0
	var ink := Color(Access.text_col(Sketch.INK), text_a)
	# un seul rouge dans le jeu (choix du 11 déc. 2026) : celui des tampons, Access.stamp_col
	var red := Color(Access.stamp_col, text_a)
	for ln: String in lines:
		if left > 0:
			Typewriter.draw_marked(self, Ui.body, Vector2(BUBBLE_X + 14.0, y), ln.substr(0, left), start, _bubble_marks, 18, ink, red)
		left -= ln.length() + 1
		start += ln.length() + 1
		y += 22.0
	if state == State.STORY and _story_i >= 0:
		_draw_story_marks(rect, text_a)


## Récit d'un fantôme de dossier : un point par phrase (où on en est) et, la phrase finie, un chevron rouge qui invite à continuer.
## `a` : leur opacité (elles s'effacent avec le texte quand le récit se replie).
func _draw_story_marks(rect: Rect2, a: float = 1.0) -> void:
	var ink := Access.text_col(Sketch.INK)
	var y := rect.end.y - 13.0
	for i in _story_lines.size():
		var p := Vector2(rect.position.x + 18.0 + i * 12.0, y)
		if i <= _story_i:
			draw_circle(p, 3.2, Color(ink, 0.75 * a))
		else:
			draw_arc(p, 3.0, 0.0, TAU, 10, Color(ink, 0.55 * a), 1.3, true)
	if _bubble_typer.done:
		var bob := 0.0 if Access.reduced_motion else sin(_story_t * 4.0) * 2.0
		var c := Vector2(rect.end.x - 20.0, y - 1.0 + bob)
		var red := Color(Access.stamp_col, a)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6.0, -4.0), c + Vector2(6.0, -4.0), c + Vector2(0.0, 5.0)]), red)


## Tampon avec un léger contour clair (plus de plaquette : le contour garde le texte lisible sur le bois).
func _plaque_stamp(ci: CanvasItem, text: String, center: Vector2, fs: int, col: Color, angle: float) -> void:
	var w := Ui.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0
	ci.draw_set_transform(center, angle, Vector2.ONE)
	ci.draw_string_outline(Ui.title, Vector2(-w * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 5, Access.paper(Sketch.CREAM))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Sketch.stamp(ci, text, center, fs, col, angle)


## Rectangle (approximatif, non tourné) occupé par un tampon sur plaquette.
static func stamp_rect(text: String, center: Vector2, fs: int) -> Rect2:
	var w := Ui.title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 26.0
	var h := fs + 18.0
	return Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h))


# Les tampons sur la façade (11 déc.) : Rythme et Restauré entre le bord du plateau (y 448) et le haut de la Bourse
# (488), à droite des signes des mini-jeux (x ≥ 498), jusqu'à la poire (x 800) ; Affinité sous le bord gauche de
# l'enseigne, entre les lettres des Amours (leur dessin s'arrête à x ≈ 218 sous y 523) et la pince du bras tout à gauche
# de sa course (x ≥ 406 ; 12 déc. : la pince au milieu de la plaque), jusqu'au tapis. L'aimant et les lettres des
# marques d'étage gardent la gauche de la façade ; les stagiaires de la façade passent devant les tampons (OfficeCrew).
const COMBO_POS := Vector2(559.0, 466.0)
const CHAIN_POS := Vector2(332.0, 546.0)
const BUFF_POS := Vector2(711.0, 466.0)
const STATUS_FS := 17


## Tampons d'état sur la face du bureau : rythme, affinité, bonus de restauration, au rouge des tampons. La Bourse a son
## tableau (`BoardLettres`).
func _paint_status(ci: CanvasItem) -> void:
	if Game.combo > 1:
		_plaque_stamp(ci, "Rythme ×%d" % Game.combo, COMBO_POS, STATUS_FS, Access.stamp_col, -0.04)
	if Game.chain >= 1:
		_plaque_stamp(ci, _chain_text(), CHAIN_POS, STATUS_FS, Access.stamp_col, 0.03)
	if Game.buff_left > 0.0:
		_plaque_stamp(ci, "Restauré ×%d  %ds" % [int(Game.buff_mult_val), ceili(Game.buff_left)], BUFF_POS, STATUS_FS, Access.stamp_col, 0.03)


## Texte du tampon d'Affinité, virgule décimale à la française (« ×1,5 », « ×1,75 » avec le dossier de Mathis).
func _chain_text() -> String:
	var cm := Game.chain_mult()
	var cm_txt := ("%.1f" % cm) if is_equal_approx(snappedf(cm, 0.1), cm) else ("%.2f" % cm)
	return "Affinité ×" + cm_txt.replace(".", ",")


## Zone transparente posée sur un tampon d'état : sa légende s'affiche au survol (infobulle habillée par le thème).
func _stamp_tip_zone() -> Control:
	var zone := _TipZone.new()
	zone.mouse_filter = Control.MOUSE_FILTER_PASS
	zone.visible = false
	add_child(zone)
	return zone


## Légendes des tampons Rythme, Affinité et Restauré (FlavorData.STAMP_TIPS), avec les vrais chiffres ; à 10 Hz.
func _sync_stamp_tips() -> void:
	_tip_combo.visible = Game.combo > 1
	if _tip_combo.visible:
		var tip := String(FlavorData.STAMP_TIPS["rythme"]) % roundi(Game.stat("combo_window"))
		if Game.stat("combo_guard") <= 0.0:   # dossier de Rosa : une erreur ne fait plus retomber le Rythme
			tip += "\n" + String(FlavorData.STAMP_TIPS["rythme_erreur"])
		_fit_tip(_tip_combo, stamp_rect("Rythme ×%d" % Game.combo, COMBO_POS, STATUS_FS), tip)
	_tip_chain.visible = Game.chain >= 1
	if _tip_chain.visible:
		_fit_tip(_tip_chain, stamp_rect(_chain_text(), CHAIN_POS, STATUS_FS), String(FlavorData.STAMP_TIPS["affinite"]))
	_tip_buff.visible = Game.buff_left > 0.0
	if _tip_buff.visible:
		var buff := "Restauré ×%d  %ds" % [int(Game.buff_mult_val), ceili(Game.buff_left)]
		_fit_tip(_tip_buff, stamp_rect(buff, BUFF_POS, STATUS_FS), String(FlavorData.STAMP_TIPS["restaure"]) % int(Game.buff_mult_val))


func _fit_tip(zone: Control, r: Rect2, tip: String) -> void:
	zone.position = r.position
	zone.size = r.size
	if zone.tooltip_text != tip:
		zone.tooltip_text = tip


## Zone de survol d'un tampon : `tooltip_text` garde la légende entière (tests, lecteur d'écran) ; la bulle la montre en
## lignes courtes (Ui.wrap_tip).
class _TipZone extends Control:
	func _get_tooltip(_at: Vector2) -> String:
		return Ui.wrap_tip(tooltip_text)
