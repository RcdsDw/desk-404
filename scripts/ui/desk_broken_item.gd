class_name DeskBrokenItem
extends Control
## L'objet brisé qui attend sur le bureau (décision du 11 déc. 2026). Tant qu'un objet attend sa réparation, sa petite
## image brisée (`art/objets/NNN_b.png`) est posée sur le plateau du guichet, devant l'âme qui l'attend ; un clic dessus
## ouvre l'Atelier (signal `pressed`, branché par la scène principale). Il s'en va quand la réparation est faite (il
## reparaît entier le temps de s'effacer, et la prime d'une réparation faite à la main s'envole de lui) ou annulée
## (prestige). À la souris, comme la capsule : au clavier, l'Atelier garde son bouton.
## Enfant du guichet, ajouté après le reste : devant l'âme et le plateau, sous ce qui vole (objets donnés, gains).

signal pressed

## Ligne de sol de l'objet sur le plateau, en son milieu : entre la fiche de l'âme (x ≤ 340) et la pile de papiers
## (x ≥ 420), un peu en avant comme la loupe. Il ne cache ni les papiers, ni la loupe, ni la sonnette, ni l'âme, ni sa
## bulle. (Le prototype des reçus, ReceiptTray, éteint, empilerait les siens au même endroit.)
const SPOT := Vector2(376.0, 422.0)
const SIDE := 56.0          # côté de l'image à l'écran (256 px) : l'objet à l'échelle de la tasse et de la sonnette
const GROUND := 0.86        # ligne de sol dans l'image, en part de sa hauteur (celle du tapis, voir ItemView.ART_CELL)
const ZONE := Vector2(56.0, 46.0)   # zone de clic : l'objet, le bas sur sa ligne de sol (plus 6 px)
const FOOT := Vector2(28.0, 40.0)   # pied de l'objet dans sa zone (milieu de sa ligne de sol)
const DROP := 24.0          # il tombe sur le plateau de si haut (aucune chute en mouvements réduits)
const DROP_DUR := 0.35
const LEAVE_DUR := 0.8      # réparé : il s'efface, entier
const HOVER_TINT := Color(1.1, 1.1, 1.07)   # au survol, comme sur le tapis (ItemView) : il s'éclaircit sur un halo chaud
const HOVER_HALO := Color(1.0, 0.98, 0.9, 0.55)

var item_id: int = -1       # l'objet posé (-1 : rien sur le bureau)
var _tex: Texture2D
var _leaving: bool = false
var _hover: bool = false
var _tw: Tween


func _ready() -> void:
	size = ZONE
	position = _rest()
	pivot_offset = FOOT
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	Game.job_started.connect(_on_job_started)
	Game.repair_finished.connect(_on_repair_finished)
	Game.job_cancelled.connect(_on_job_cancelled)
	_sync()


func _process(_delta: float) -> void:
	_sync()
	var tint := Background.room_tint
	self_modulate = tint * HOVER_TINT if _hover else tint


func _set_hover(on: bool) -> void:
	_hover = on and not _leaving
	queue_redraw()


func _on_job_started(job: Dictionary) -> void:
	_show(int(job.get("item_id", -1)), not Access.reduced_motion)


func _on_repair_finished(_job: Dictionary, summary: Dictionary) -> void:
	_leave(true, summary.get("ee", null))


func _on_job_cancelled() -> void:
	_leave(false)


## Rattrape l'état de Game : une partie chargée avec un objet en cours, un travail effacé sans signal.
func _sync() -> void:
	var want := int(Game.current_job.get("item_id", -1)) if Game.has_job() else -1
	if _leaving or want == item_id:
		return
	if want >= 0:
		_show(want, false)
	else:
		_leave(false)


func _rest() -> Vector2:
	return SPOT - FOOT


## Image de l'objet, brisée ou entière ; null si elle manque.
static func art(id: int, broken: bool) -> Texture2D:
	var path := "%s%03d%s.png" % [ItemView.ART_DIR, id, "_b" if broken else ""]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Pose l'objet `id` sur le bureau ; `drop` : il tombe sur le plateau.
func _show(id: int, drop: bool) -> void:
	if id < 0:
		return
	if _tw:
		_tw.kill()
	item_id = id
	_leaving = false
	_hover = false
	_tex = art(id, true)
	var what := String(RepairData.WORK_TITLE.get(RepairData.variant(id), ""))
	tooltip_text = Ui.wrap_tip("%s, %s" % [RepairData.item_name(id), what])
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	scale = Vector2.ONE
	position = _rest()
	modulate.a = 1.0
	queue_redraw()
	if drop:
		position.y -= DROP
		modulate.a = 0.0
		_tw = create_tween().set_parallel(true)
		_tw.tween_property(self, "position:y", _rest().y, DROP_DUR).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_tw.tween_property(self, "modulate:a", 1.0, 0.1)


## L'objet s'en va. Réparé (`repaired`) : il reparaît entier le temps de s'effacer, et la prime (`prime`, l'Éther d'une
## réparation faite à la main) s'envole de lui. Annulé : il s'efface tel quel.
func _leave(repaired: bool, prime: Variant = null) -> void:
	if item_id < 0 or not visible:
		item_id = -1
		visible = false
		return
	if _tw:
		_tw.kill()
	_leaving = true
	_hover = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if repaired:
		var whole := art(item_id, false)
		if whole != null:
			_tex = whole
	queue_redraw()
	if prime is BigNum and not (prime as BigNum).is_zero():
		_float_prime(prime as BigNum)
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
	counter._float_text(s, Vector2(SPOT.x - w * 0.5, SPOT.y - 76.0))


func _draw() -> void:
	if _tex == null:
		return
	if _hover:
		var c := FOOT - Vector2(0.0, SIDE * 0.3)
		draw_texture_rect(ItemView._glow(), Rect2(c - Vector2(31.0, 27.0), Vector2(62.0, 54.0)), false, HOVER_HALO)
	draw_texture_rect(_tex, Rect2(FOOT - Vector2(SIDE * 0.5, SIDE * GROUND), Vector2(SIDE, SIDE)), false)


func _gui_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		Audio.sfx("click")
		pressed.emit()
