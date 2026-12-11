class_name DeskBrokenItem
extends Control
## L'objet brisé qui attend sur le bureau (décision du 11 déc. 2026). Tant qu'un objet attend sa réparation, son icône
## brisée (une ItemView, comme sur le tapis : `art/objets/NNN_b.png`) est posée sur le plateau du guichet, devant l'âme
## qui l'attend ; un clic dessus ouvre l'Atelier (signal `pressed`, branché par la scène principale). Il s'en va quand la
## réparation est faite (il reparaît entier le temps de s'effacer, et la prime d'une réparation faite à la main s'envole
## de lui) ou annulée (prestige). À la souris, comme la capsule : au clavier, l'Atelier garde son bouton.
## Enfant du guichet, ajouté après le reste : devant l'âme et le plateau, sous ce qui vole (objets donnés, gains). Il suit
## les signaux de Game ; un objet déjà en cours (partie chargée) est posé dès sa création.

signal pressed

## Ligne de sol de l'objet sur le plateau, en son milieu : entre le pot de colle de l'Atelier (marque de l'étage, x ≤ 371
## avec son pinceau) et la pile de papiers (x ≥ 420), un peu en avant comme la loupe. Décalé de 18 px vers la droite le
## 11 déc. 2026 (A-DECIDER 10 : « on le décale un peu à droite oui ») : le pot de colle se voit entier à ses quatre
## paliers, quel que soit l'objet (le plus large déborde de 23,8 px sur 56 de son milieu) ; tasse, bobine et vase de
## l'Atelier restent derrière lui. Il ne cache ni les papiers, ni la chemise du prochain dossier, ni la loupe, ni la
## sonnette, ni l'âme, ni sa bulle, ni le remplissage de sa jauge (les plus hauts effleurent son trait du bas). (Les reçus,
## ReceiptTray, sont en éventail sur le devant du plateau, x 583..647.) C'est l'origine du nœud : l'objet y tombe, y
## rebondit et s'y gonfle.
const SPOT := Vector2(394.0, 422.0)
## Côté de l'image à l'écran : l'objet à l'échelle de la tasse et de la sonnette (56 px avant le 11 déc. 2026 ; 52 pour
## tenir entre le pot de colle et les papiers).
const SIDE := 52.0
## Ligne de sol de l'icône (ItemView), en son milieu : sa case d'image est centrée en (60, 58), le sol tombe à y = 104.
const VIEW_FOOT := Vector2(60.0, 104.0)
const FLOAT_RISE := 76.0    # la prime part de si haut au-dessus de la ligne de sol : juste au-dessus de l'objet
const DROP := 24.0          # il tombe sur le plateau de si haut (aucune chute en mouvements réduits)
const DROP_DUR := 0.35
const LEAVE_DUR := 0.8      # réparé : il s'efface, entier

var item_id: int = -1       # l'objet posé (-1 : rien sur le bureau)
var _view: ItemView         # son icône : l'image, le survol (halo et éclat du tapis) et le clic
var _leaving: bool = false
var _tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # seule l'icône se clique
	position = SPOT
	visible = false
	_view = ItemView.new()
	_view.show_label = false
	_view.scale = Vector2.ONE * (SIDE / ItemView.ART_CELL)
	_view.position = -VIEW_FOOT * _view.scale
	_view.pressed.connect(_on_pressed)
	add_child(_view)
	Game.job_started.connect(_on_job_started)
	Game.repair_finished.connect(_on_repair_finished)
	Game.job_cancelled.connect(_on_job_cancelled)
	if Game.has_job():   # une partie chargée avec un objet en cours : il est déjà là, posé
		_show(int(Game.current_job.get("item_id", -1)), false)


func _process(_delta: float) -> void:
	_view.self_modulate = Background.room_tint   # à l'heure de la pièce, comme le plateau


func _on_job_started(job: Dictionary) -> void:
	_show(int(job.get("item_id", -1)), not Access.reduced_motion)


func _on_repair_finished(_job: Dictionary, summary: Dictionary) -> void:
	_leave(true, summary.get("ee", null))


func _on_job_cancelled() -> void:
	_leave(false)


func _on_pressed() -> void:
	Audio.sfx("click")
	pressed.emit()


## Pose l'objet `id` sur le bureau ; `drop` : il tombe sur le plateau.
func _show(id: int, drop: bool) -> void:
	if id < 0:
		return
	if _tw:
		_tw.kill()
	item_id = id
	_leaving = false
	_view.item_id = id
	_view.broken = true
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	var what := String(RepairData.WORK_TITLE.get(RepairData.variant(id), ""))
	_view.tooltip_text = Ui.wrap_tip("%s, %s" % [RepairData.item_name(id), what])
	visible = true
	scale = Vector2.ONE
	position = SPOT
	modulate.a = 1.0
	if drop:
		position.y -= DROP
		modulate.a = 0.0
		_tw = create_tween().set_parallel(true)
		_tw.tween_property(self, "position:y", SPOT.y, DROP_DUR).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_tw.tween_property(self, "modulate:a", 1.0, 0.1)


## L'objet s'en va, une fois. Réparé (`repaired`) : il reparaît entier le temps de s'effacer, et la prime (`prime`,
## l'Éther d'une réparation faite à la main) s'envole de lui. Annulé : il s'efface tel quel.
func _leave(repaired: bool, prime: BigNum = null) -> void:
	if item_id < 0 or _leaving:
		return
	if _tw:
		_tw.kill()
	_leaving = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE   # plus de survol ni de clic en partant
	_view.broken = not repaired
	if prime != null and not prime.is_zero():
		_float_prime(prime)
	_tw = create_tween()
	if repaired and not Access.reduced_motion:
		_tw.tween_property(self, "scale", Vector2.ONE * 1.12, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE)
	_tw.tween_property(self, "modulate:a", 0.0, LEAVE_DUR if repaired else 0.35).set_delay(0.25 if repaired else 0.0)
	_tw.tween_callback(func() -> void:
		visible = false
		item_id = -1
		_leaving = false)


## La prime s'envole de l'objet, comme les autres gains du guichet (même texte, même liseré, même montée). Pas quand un
## écran est ouvert : le texte passerait par-dessus (et l'Atelier montre déjà la prime dans sa fin).
func _float_prime(prime: BigNum) -> void:
	var counter := get_parent() as Counter
	if counter == null or counter.screen_open:
		return
	var s := "{ee} +" + prime.format()
	var w := CurrencyIcons.width(s, Counter.FLOAT_FS)
	counter._float_text(s, Vector2(SPOT.x - w * 0.5, SPOT.y - FLOAT_RISE))
