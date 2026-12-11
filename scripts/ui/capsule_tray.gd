class_name CapsuleTray
extends Control
## Les capsules de remerciement (étage Tubes) posées sur le guichet (11 déc. 2026). Game décide quand une capsule tombe,
## ce qu'elle vaut et le mot de merci qu'elle apporte (ThanksData) ; ce plateau les montre, les fait ouvrir d'un clic et
## déplie le mot sur un petit bleu le temps de le lire. Enfant de Counter, posé en (0, 0) : ses coordonnées sont celles
## de l'écran.
##
## Une capsule ne repart plus : jusqu'à trois attendent en rang au bord avant du plateau, à droite (SLOTS). Celle qui tombe
## se pose toujours à la première place, sous le tube ; si elle est prise, les capsules qui la suivent glissent d'une
## place vers la gauche quand elle touche le plateau (la nouvelle pousse les autres). Une capsule ouverte libère sa place,
## les autres ne bougent pas. Mouvements réduits : ni chute ni glissade, chacune apparaît à sa place.

const TEX := "res://art/capsule/capsule.png"
const SHADOW_TEX := "res://art/capsule/ombre.png"
const PIVOT := Vector2(42.0, 22.5)   # milieu de la capsule dans son image, en pixels du jeu (capsule.py : CX, CY)
## Milieux des trois places (et de leur capsule), de droite à gauche. La première est au bout du plateau, dont le bord
## droit est en biais (le dôme de laiton s'arrête avant) ; les deux autres devant la tasse, le tampon et l'encreur. Le bas
## des capsules touche le bord avant du plateau (y 431).
const SLOTS := [Vector2(796.0, 418.0), Vector2(738.0, 418.0), Vector2(680.0, 418.0)]
const TILTS := [0.0, 0.05, -0.03]    # petit écart d'inclinaison de chaque place (radians, en plus de celle du dessin)
const ZONE := Vector2(58.0, 40.0)    # zone de clic d'une capsule (dessin 57 × 25) : les trois se touchent sans se chevaucher
const ROW_CENTER := Vector2(738.0, 418.0)   # le rang entier (les trois zones) : x 651..825, y 398..438
const ROW_SIZE := Vector2(174.0, 40.0)
const FALL := 0.75                   # elle tombe tout droit du plafond
const LAND := 0.36                   # part de la chute où elle touche le plateau la première fois (rebond)
const SLIDE := 0.24                  # les capsules poussées glissent d'une place

## Le petit bleu : le mot de merci, déplié au-dessus des capsules, à droite de la pièce (sur les classeurs).
const SLIP_W := 256.0
const SLIP_RIGHT := 849.0            # bord droit : avant la ficelle de la poire (x 851)
const SLIP_BOTTOM := 402.0           # bas : au-dessus des capsules
const SLIP_LOW := 447.0              # au plus bas, quand il évite la bulle de l'âme : le bas du bord avant du plateau
const SLIP_PAD := 13.0
const GAIN_BASE := 24.0              # ligne de base de l'en-tête (le gain, et « 17 sur 40 » pour un mot nouveau)
const GAIN_FS := 17
const NOTE_FS := 19
const WORD_FS := 21                  # le mot, à la main (Caveat)
const WORD_LH := 21.0
const FROM_FS := 16                  # la signature (Patrick Hand), réduite si besoin jusqu'à 12
const READ_BASE := 2.4               # il reste READ_BASE s + READ_PER_CHAR s par caractère du mot, puis s'efface
const READ_PER_CHAR := 0.05

## Rectangle de la bulle de l'âme (Rect2() quand elle est cachée), fourni par Counter : le petit bleu l'évite.
var bubble_area: Callable = Callable()
var _slots: Array = []               # une capsule (_Capsule) ou null par place
var _room: Control                   # capsules et ombres : teintées par l'heure, comme le décor
var _shadows: Control
var _caps: Control
var _tex: Texture2D
var _shadow_tex: Texture2D
var _tint_seen := Color(0.0, 0.0, 0.0, 0.0)
var _slip: _Slip


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX):
		_tex = load(TEX) as Texture2D
	if ResourceLoader.exists(SHADOW_TEX):
		_shadow_tex = load(SHADOW_TEX) as Texture2D
	_room = _layer(self)
	_shadows = _layer(_room)   # les ombres sous toutes les capsules
	_caps = _layer(_room)
	_slots.resize(SLOTS.size())
	Game.capsule_dropped.connect(_on_dropped)
	_sync()   # les capsules déjà posées (partie chargée) : à leur place, sans chute


func _layer(parent: Control) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _process(delta: float) -> void:
	var tint := Background.room_tint
	if not tint.is_equal_approx(_tint_seen):
		_tint_seen = tint
		_room.modulate = tint
	if count() != clampi(Game.capsules_waiting, 0, SLOTS.size()):
		_sync()
	for c: _Capsule in _caps.get_children():
		c.shadow.position.x = c.position.x + c.image.position.x   # l'ombre suit la capsule qui glisse (pas sa chute)
	# le petit bleu suit la bulle de l'âme quand elle bouge (une note de service arrive et la pousse vers le bas)
	var s := slip() as _Slip
	if s != null:
		var bubble: Rect2 = bubble_area.call() if bubble_area.is_valid() else Rect2()
		var y := slip_rect(s.size.y, bubble).position.y
		s.rest.y = y if Access.reduced_motion else move_toward(s.rest.y, y, delta * 600.0)


## Capsules posées sur le guichet (celles qui s'effacent après ouverture ne comptent plus).
func count() -> int:
	var n := 0
	for c: Variant in _slots:
		if c != null:
			n += 1
	return n


## La capsule de la place `slot` (null si la place est libre).
func capsule_at(slot: int) -> Control:
	return _slots[slot] if slot >= 0 and slot < _slots.size() else null


## Zone de clic de la place `slot`, en coordonnées de l'écran.
static func slot_rect(slot: int) -> Rect2:
	return Rect2((SLOTS[slot] as Vector2) - ZONE * 0.5, ZONE)


## Le petit bleu affiché (null s'il n'y en a pas, ou s'il s'efface).
func slip() -> Control:
	return _slip if _slip != null and is_instance_valid(_slip) and not _slip.gone else null


func _on_dropped() -> void:
	Audio.sfx("pneu")   # « pshhh »
	_drop(not Access.reduced_motion)


## Une capsule arrive à la première place ; si elle est prise, le rang qui la suit glisse d'une place vers la gauche.
func _drop(fall: bool) -> void:
	if _slots[0] != null:
		var last := 0
		while last + 1 < _slots.size() and _slots[last + 1] != null:
			last += 1
		if last + 1 >= _slots.size():
			_sync()   # rang plein (Game n'en fait jamais tomber une quatrième)
			return
		for i in range(last, -1, -1):
			_slots[i + 1] = _slots[i]
			_slide(_slots[i + 1], i + 1, FALL * LAND - 0.05 if fall else 0.0)
		_slots[0] = null
	var c := _new_capsule()
	_slots[0] = c
	_place(c, 0, fall)


## Rattrape Game.capsules_waiting sans animation : partie chargée, ou capsule ouverte ailleurs (essais, bot d'économie).
func _sync() -> void:
	var want := clampi(Game.capsules_waiting, 0, _slots.size())
	for i in range(_slots.size() - 1, -1, -1):   # en trop : on retire celles de gauche
		if count() > want and _slots[i] != null:
			_remove(_slots[i], 0.0)
			_slots[i] = null
	for i in _slots.size():                        # en manque : on en pose à droite
		if count() < want and _slots[i] == null:
			_slots[i] = _new_capsule()
			_place(_slots[i], i, false)


func _new_capsule() -> _Capsule:
	var c := _Capsule.new()
	c.size = ZONE
	c.image = _image(_tex)
	c.add_child(c.image)
	c.shadow = _image(_shadow_tex)
	_shadows.add_child(c.shadow)
	c.pressed.connect(_on_pressed)
	_caps.add_child(c)
	return c


## Image de la capsule ou de son ombre (même cadre, au double de la taille du jeu), le milieu de la capsule au milieu de
## la zone de clic.
func _image(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = tex.get_size() / DecorData.TEX_SCALE if tex != null else Vector2(84.0, 51.0)
	r.position = ZONE * 0.5 - PIVOT
	r.pivot_offset = PIVOT
	return r


static func _rest(slot: int) -> Vector2:
	return (SLOTS[slot] as Vector2) - ZONE * 0.5


## Pose la capsule `c` à la place `slot` : elle tombe du plafond (`fall`) ou y apparaît directement. Son ombre sur le
## plateau n'apparaît qu'une fois la capsule posée.
func _place(c: _Capsule, slot: int, fall: bool) -> void:
	var rest := _rest(slot)
	c.image.rotation = float(TILTS[slot])
	c.shadow.position = rest + c.image.position
	if not fall:
		c.position = rest
		c.shadow.modulate.a = 1.0
		return
	var from := Vector2(rest.x, -ZONE.y)
	# [etages] prototype : la capsule sort de la bouche du tube pneumatique peint au plafond
	if Background.decor_progress:
		from = FloorMarksData.MOUTH - ZONE * 0.5
	# [etages] fin
	c.position = from
	c.shadow.modulate.a = 0.0
	c.tw = c.create_tween()
	c.tw.tween_property(c, "position:y", rest.y, FALL).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	c.tw.parallel().tween_property(c, "position:x", rest.x, FALL * LAND).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	c.tw.parallel().tween_property(c.shadow, "modulate:a", 1.0, 0.12).set_delay(FALL * LAND)


## La capsule `c` glisse à la place `slot` (poussée par une nouvelle), après `delay` s.
func _slide(c: _Capsule, slot: int, delay: float) -> void:
	var rest := _rest(slot)
	if c.tw:
		c.tw.kill()
	c.shadow.modulate.a = 1.0
	if Access.reduced_motion:
		c.position = rest
		c.image.rotation = float(TILTS[slot])
		return
	c.tw = c.create_tween()
	c.tw.tween_property(c, "position", rest, SLIDE).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	c.tw.parallel().tween_property(c.image, "rotation", float(TILTS[slot]), SLIDE).set_delay(delay)


func _remove(c: _Capsule, secs: float) -> void:
	if c.tw:
		c.tw.kill()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Access.reduced_motion or secs <= 0.0:
		c.shadow.queue_free()
		c.queue_free()
		return
	c.tw = c.create_tween()
	c.tw.tween_property(c, "modulate:a", 0.0, secs)
	c.tw.parallel().tween_property(c.shadow, "modulate:a", 0.0, secs)
	c.tw.tween_callback(func() -> void:
		c.shadow.queue_free()
		c.queue_free())


func _on_pressed(c: Control) -> void:
	var i := _slots.find(c)
	if i < 0:
		return
	var got := Game.open_capsule()
	if got.is_empty():
		return
	Audio.sfx("paper")
	_slots[i] = null
	_remove(c as _Capsule, 0.18)
	_show_slip(got, c.position + ZONE * 0.5)


# --- Le petit bleu ---------------------------------------------------------------

## Déplie le mot de merci de la capsule ouverte (`got` : Game.open_capsule) : il sort de la capsule (`from`) et se pose
## au-dessus du rang, avec le gain en en-tête. Le précédent s'efface.
func _show_slip(got: Dictionary, from: Vector2) -> void:
	var word := ThanksData.word(int(got.get("word", -1)))
	if word.is_empty():
		return
	if _slip != null and is_instance_valid(_slip):
		_slip.dismiss(0.12)
	var gain := "{ee} +%s" % (got["ee"] as BigNum).format()
	var dust: BigNum = got["pn"]
	if not dust.is_zero():
		gain += "   {pn} +%s" % dust.format()
	var note := "%d sur %d" % [Game.thanks_words.size(), ThanksData.count()] if bool(got.get("new", false)) else ""
	_slip = _Slip.new()
	_slip.setup(word, gain, note)
	_slip.clicked.connect(_on_slip_clicked)
	add_child(_slip)   # après les capsules, hors de la teinte de l'heure : il se lit comme la bulle
	var bubble: Rect2 = bubble_area.call() if bubble_area.is_valid() else Rect2()
	_slip.appear(slip_rect(_slip.size.y, bubble).position, from)


## Un clic sur le petit bleu (`at` : coordonnées du plateau). Quand il cache le rang (la bulle de l'âme l'a fait
## descendre), un clic sur une capsule qu'il couvre l'ouvre quand même et son mot prend la place ; ailleurs, il le range.
func _on_slip_clicked(at: Vector2) -> void:
	for c: _Capsule in _caps.get_children():
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_rect().has_point(at):
			_on_pressed(c)
			return
	var s := slip() as _Slip
	if s != null:
		s.dismiss(0.2)


## Hauteur du petit bleu pour un mot de `n` lignes.
static func slip_height(n: int) -> float:
	return GAIN_BASE + 26.0 + (maxi(n, 1) - 1) * WORD_LH + 23.0 + 11.0


## Où se pose le petit bleu de hauteur `h` : au-dessus des capsules, à droite. Si la bulle de l'âme (`bubble`) descend
## jusque-là, il se pose sous elle (il cache alors les capsules un instant, qui s'ouvrent quand même d'un clic à travers
## lui), sans descendre sous le bord avant du plateau.
static func slip_rect(h: float, bubble: Rect2) -> Rect2:
	var r := Rect2(SLIP_RIGHT - SLIP_W, SLIP_BOTTOM - h, SLIP_W, h)
	if bubble.size != Vector2.ZERO and bubble.grow(4.0).intersects(r):
		r.position.y = minf(bubble.end.y + 6.0, SLIP_LOW - h)
	return r


## Les lignes du mot `text` sur le petit bleu.
static func word_lines(text: String) -> PackedStringArray:
	return Typewriter.wrap(Ui.hand, text, WORD_FS, SLIP_W - 2.0 * SLIP_PAD)


## L'en-tête du petit bleu tient sur sa ligne : le gain à gauche, le compte du carnet (« 17 sur 40 ») à droite.
static func head_fits(gain: String, note: String) -> bool:
	var w := CurrencyIcons.width(gain, GAIN_FS)
	if note != "":
		w += Ui.hand.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FS).x + 12.0
	return w <= SLIP_W - 2.0 * SLIP_PAD


## Le bleu pâle des pneumatiques : le petit bleu au guichet, et ceux collés au carnet du Registre.
static func slip_paper() -> Color:
	return Sketch.DUST_BLUE.lightened(0.78).lerp(Sketch.CREAM, 0.25)


## Une capsule posée : sa zone de clic, son image et son ombre (dans le calque des ombres).
class _Capsule extends Control:
	signal pressed(c: Control)
	var image: TextureRect
	var shadow: TextureRect
	var tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit(self)


## Le petit bleu d'une capsule ouverte : papier bleu pâle, le gain en en-tête (et « 17 sur 40 » si le mot est nouveau au
## carnet), le mot écrit à la main, la signature à droite. Un clic le range tout de suite (CapsuleTray._on_slip_clicked).
class _Slip extends Control:
	signal clicked(at: Vector2)   # où, en coordonnées du plateau
	var word: Dictionary = {}
	var gain: String = ""
	var note: String = ""
	var lines: PackedStringArray = PackedStringArray()
	var from_text: String = ""
	var from_fs: int = CapsuleTray.FROM_FS
	var gone: bool = false
	var rest := Vector2.ZERO   # sa place (coin haut gauche) : CapsuleTray la descend si la bulle de l'âme descend
	var _from := Vector2.ZERO  # décalage du départ (la capsule ouverte), effacé à mesure qu'il sort (_k : 0 → 1)
	var _k: float = 1.0
	var _tw: Tween

	func setup(w: Dictionary, g: String, n: String) -> void:
		word = w
		gain = g
		note = n
		lines = CapsuleTray.word_lines(String(w["text"]))
		from_text = "— %s" % w["from"]
		var inner := CapsuleTray.SLIP_W - 2.0 * CapsuleTray.SLIP_PAD
		from_fs = Sketch.fit_size(Ui.body, from_text, CapsuleTray.FROM_FS, inner, 12)
		if not CapsuleTray.head_fits(gain, note):
			note = ""   # gain énorme (Poussière comprise) : le compte du carnet cède la place
		size = Vector2(CapsuleTray.SLIP_W, CapsuleTray.slip_height(lines.size()))
		pivot_offset = Vector2(size.x * 0.5, size.y)   # il sort de la capsule par le bas
		mouse_filter = Control.MOUSE_FILTER_STOP

	## Se pose en `at` (coin haut gauche) en sortant de `from`, reste le temps de lire, puis s'efface.
	func appear(at: Vector2, from: Vector2) -> void:
		var hold := CapsuleTray.READ_BASE + CapsuleTray.READ_PER_CHAR * String(word["text"]).length()
		rest = at
		position = at
		_tw = create_tween()
		if not Access.reduced_motion:
			_from = from - pivot_offset - at   # le bas du papier part du milieu de la capsule
			_k = 0.0
			scale = Vector2(0.3, 0.3)
			modulate.a = 0.0
			_tw.tween_property(self, "_k", 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tw.parallel().tween_property(self, "modulate:a", 1.0, 0.12)
		_tw.tween_interval(hold)
		_tw.tween_callback(dismiss.bind(0.35))

	func _process(_delta: float) -> void:
		position = rest + _from * (1.0 - _k)

	func dismiss(secs: float) -> void:
		if gone:
			return
		gone = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _tw:
			_tw.kill()
		if Access.reduced_motion or secs <= 0.0:
			queue_free()
			return
		_tw = create_tween()
		_tw.tween_property(self, "modulate:a", 0.0, secs)
		_tw.tween_callback(queue_free)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			clicked.emit(get_transform() * (event as InputEventMouseButton).position)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var pad := CapsuleTray.SLIP_PAD
		var inner := size.x - 2.0 * pad
		Sketch.rrect(self, Rect2(r.position + Vector2(3.0, 4.0), r.size), 6.0, Color(Sketch.SHADOW, 0.16), Sketch.CLEAR, 0.0, 70.0, false)
		Sketch.rrect(self, r, 6.0, Access.paper(CapsuleTray.slip_paper()), Sketch.INK, Access.line_w(2.0), 71.0)
		var gb := CapsuleTray.GAIN_BASE
		CurrencyIcons.text(self, gain, Vector2(pad, gb), CapsuleTray.GAIN_FS, Access.ink_col)
		if note != "":
			draw_string(Ui.hand, Vector2(pad, gb), note, HORIZONTAL_ALIGNMENT_RIGHT, inner, CapsuleTray.NOTE_FS, Access.soft_col)
		Sketch.line(self, Vector2(pad, gb + 8.0), Vector2(size.x - pad, gb + 8.0), Color(Sketch.DUST_BLUE, 0.5), 1.2)
		var y := gb + 26.0
		for ln: String in lines:
			draw_string(Ui.hand, Vector2(pad, y), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, CapsuleTray.WORD_FS, Access.ink_col)
			y += CapsuleTray.WORD_LH
		Sketch.text(self, from_text, Vector2(pad, y + 2.0), from_fs, Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, inner)
