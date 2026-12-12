class_name SpiritView
extends Control
## Une âme au guichet (style V3) : un personnage dessiné de `SpiritRoster` (deux images par âme : yeux de base et état
## « alt »), devant une aura discrète à la couleur de son émotion.
## Tout bouge par transformations de nœuds : lévitation, balancement, respiration, clignement, doux hochement pendant
## qu'elle parle (`talking`), saut de joie (`happy`), trépignement quand la patience s'épuise. Colère (`anger`) : bouffées
## de vapeur, l'âme rosit, trépigne plus fort, et prend son visage fâché s'il est peint (`<id>_fache.png`). La nuit
## (`Background.night_k`), elle luit : un halo doux. Rien n'est redessiné d'une image à l'autre.
## Mouvements réduits (`Access.reduced_motion`) : image fixe, yeux de base (ou visage fâché), ni vapeur ni trépignement.
##
## Repères dans la boîte 260 × 340 : milieu du bas de l'ourlet en `FEET` (130, 275) pour une âme de taille courante ; les
## petites flottent un peu plus haut (jusqu'à y = 253). Les images tiennent dans la boîte en hauteur (la plus haute a la
## tête vers y = 12) ; en largeur, la plus large (l'ours, 254 px halo compris) y tient, mais le coq, dont la queue en
## panache décale l'ourlet vers la gauche de l'image, déborde de 12 px à droite de la boîte. Au guichet, les âmes trop
## larges sont affichées plus petites autour de leurs pieds (`DecorData.SOUL_SCALE`, mesuré par `export_decor.py`,
## appliqué par `Counter.fit_soul`) : plus rien ne déborde sur la fiche, la bulle ni le classeur. L'aura, les signes de
## l'émotion et le « ? » débordent aussi. La jauge d'impatience se pose en `gauge_pos` (sous l'ourlet par défaut) et garde
## sa taille quelle que soit l'échelle de l'âme (`keep_gauge_size`) ; `show_gauge = false` la retire si le comptoir la
## dessine lui-même ; `show_aura = false` retire l'aura et les signes de l'émotion.
##
## Les quinze âmes de dossier ont leur dessin. Un dossier qui n'en aurait pas (ajouté sans export) reçoit une âme
## ordinaire de son émotion.

signal pressed

const BOX := Vector2(260.0, 340.0)
const FEET := Vector2(130.0, 275.0)
const BASE_LIFT := 22.0            # flottement courant sur les planches : au-delà, l'âme est posée plus haut d'autant
const AURA_MARGIN := 72.0          # l'aura déborde d'autant autour de la silhouette
const GAUGE_SIZE := Vector2(100.0, 9.0)
const CLICK_BOTTOM := 282.0        # la consigne du guichet commence à y = 293 : la zone cliquable s'arrête avant
const MARK_GAP := 28.0             # centre du « ? » au-dessus de la tête ou de la coiffe
const MARK_MIN_Y := -58.0          # le « ? » ne sort pas de l'écran au-dessus des âmes les plus hautes
const RECENT_MAX := 6              # une âme ordinaire n'est jamais un des six derniers personnages montrés
const CACHE_MAX := 4
const BOB_AMP := 5.0               # lévitation : 5 px à 1,2 rad/s
const BOB_W := 1.2
const HOP_END := 0.62              # durée du saut de joie (un bond, puis un petit rebond)
const NOD_HZ := 1.7                # hochement en parlant : 1,7 par seconde, lent et régulier
const NOD_IN := 0.3                # il s'installe en 0,3 s et s'éteint en 0,45 s
const NOD_OUT := 0.45
const PULSE_HOLD := 0.3            # `pulse()` (une syllabe) entretient le hochement ce temps-là, sans sursaut
const STOMP_PX := 7.0              # trépignement de la colère à son comble (2,4 px quand la patience s'épuise)
const PUFFS := 6
const PUFF_LIFE := 1.4             # une bouffée de vapeur monte et se dissipe en 1,4 s
const FACE_ON := 0.5               # visage fâché (s'il est peint) au-delà de cette colère, quitté en dessous de FACE_OFF
const FACE_OFF := 0.4
const BLUSH := Color("#e59c94")    # rose passé des joues de la palette V3 (`dev/styles/v3_src/kit.py`)
const GLOW_MARGIN := 104.0         # lueur de la nuit : déborde d'autant autour de la silhouette

static var _recent: Array[String] = []
static var _cache: Dictionary = {}          # id -> [Texture2D base, alt (ou null), fâché (ou null)]
static var _cache_ids: Array[String] = []   # du plus ancien au plus récent
static var _loading: Dictionary = {}        # id -> [chemin base, chemin alt (ou "")]
static var _aura_tex: ImageTexture
static var _glow_tex: ImageTexture
## Chargement des images : -1 automatique (en arrière-plan, sauf en headless), 0 direct, 1 en arrière-plan (mesures).
static var threaded: int = -1

var emotion: int = 0
var character_id: String = ""      # id dans `SpiritRoster.SOULS` ("" tant qu'aucune âme n'est installée)
var dossier_id: int = -1
var soul_seed: int = 0             # graine de l'âme : choix du personnage, rythme des yeux, et fiche (`SoulsLore.generate`)
var gauge_pos: Vector2 = Vector2(80.0, 281.0):
	set(value):
		gauge_pos = value
		if _gauge != null:
			_gauge.position = value - Gauge.PAD
var show_gauge: bool = true:
	set(value):
		show_gauge = value
		_sync_gauge()
var show_aura: bool = true:        # aura et signes de l'émotion autour de l'âme (l'écran titre les retire)
	set(value):
		show_aura = value
		_sync_aura()
var patience: float = 0.0:
	set(value):
		patience = value
		_sync_gauge()
var happy: bool = false:
	set(value):
		if value and not happy and not Access.reduced_motion:
			_hop_t = 0.0   # petit saut de joie
		happy = value
		_sync_gauge()
## Points d'entrée communs du 9 déc. 2026, tenus à jour par le guichet :
## `talking` : vrai tant que la bulle de l'âme s'écrit (elle hoche doucement la tête en parlant) ;
## `anger` : 0 calme … 1 fâchée (attente trop longue : vapeur, joues, trépignement, visage fâché s'il est peint).
var talking: bool = false
var anger: float = 0.0
var story_mark: bool = false:      # fantôme de dossier qui a une histoire à raconter : petit « ? » rouge au-dessus de la tête
	set(value):
		story_mark = value
		_sync_mark()

var _info: Dictionary = {}
var _rig: Node2D                   # pivot au bas de l'ourlet : tout le personnage se transforme autour de lui
var _spr: Sprite2D
var _mark: Mark
var _aura: TextureRect
var _motes: Array[Mote] = []
var _gauge: Gauge
var _tex_base: Texture2D
var _tex_alt: Texture2D
var _waiting_id: String = ""       # personnage dont les images sont en cours de chargement
var _rng := RandomNumberGenerator.new()
var _t: float = 0.0
var _phase: float = 0.0
var _lift: float = 0.0
var _center: Vector2 = Vector2(130.0, 170.0)
var _click: Rect2 = Rect2(30.0, 0.0, 200.0, 282.0)
var _alt_kind: String = ""
var _eye_wait: float = 3.0
var _eye_left: float = 0.0
var _eye_again: bool = false
var _eye_second: bool = false
var _pulse: float = 0.0
var _hop_t: float = HOP_END
var _still: bool = false
var _acc_version: int = -1
var _glow: TextureRect             # lueur de la nuit, derrière l'aura
var _puffs: Array[Puff] = []
var _puff_rng := RandomNumberGenerator.new()   # (à part : la vapeur ne dérange pas le rythme des yeux)
var _puff_wait: float = 0.0
var _puff_i: int = 0
var _tex_fache: Texture2D
var _fache_on: bool = false
var _talk_k: float = 0.0           # 0 … 1 : le hochement s'installe et s'éteint en douceur
var _talk_hold: float = 0.0
var _nod_t: float = 0.0
var _night_shown: float = -1.0
var _flush: float = -1.0


func _init() -> void:
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_glow = TextureRect.new()
	_glow.texture = _glow_texture()
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	add_child(_glow)
	_aura = TextureRect.new()
	_aura.texture = _aura_texture()
	_aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aura.stretch_mode = TextureRect.STRETCH_SCALE
	_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (taille réglée sur la silhouette de chaque âme : `_show_character`)
	add_child(_aura)
	for i in 8:
		var m := Mote.new()
		add_child(m)
		_motes.append(m)
	for i in PUFFS:   # derrière l'âme : la vapeur sort de derrière sa tête
		var p := Puff.new()
		p.visible = false
		add_child(p)
		_puffs.append(p)
	_rig = Node2D.new()
	_rig.position = FEET
	add_child(_rig)
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_rig.add_child(_spr)
	_mark = Mark.new()
	_mark.visible = false
	_rig.add_child(_mark)
	_gauge = Gauge.new()
	_gauge.position = gauge_pos - Gauge.PAD
	_gauge.size = GAUGE_SIZE + Gauge.PAD * 2.0
	_gauge.visible = false
	add_child(_gauge)


# ---------------------------------------------------------------- choix du personnage

## Installe une âme. `dossier` ≥ 0 : le personnage de ce dossier. Sinon un personnage de l'émotion, tiré avec `graine`
## hors des six derniers montrés. `perso` impose un personnage (âme qui revient chercher son objet réparé).
func setup_soul(emo: int, dossier: int = -1, graine: int = 0, perso: String = "") -> void:
	emotion = clampi(emo, 0, 3)
	dossier_id = dossier
	soul_seed = graine
	_rng.seed = graine
	_puff_rng.seed = graine + 1
	_phase = _rng.randf() * TAU
	patience = 0.0
	happy = false
	_pulse = 0.0
	_hop_t = HOP_END
	_still = false
	talking = false
	anger = 0.0
	_talk_k = 0.0
	_talk_hold = 0.0
	_nod_t = 0.0
	_puff_wait = 0.0
	var id := perso if SpiritRoster.SOULS.has(perso) else ""
	if id == "" and dossier >= 0:
		id = String(SpiritRoster.DOSSIERS.get(dossier, ""))
	if id == "":
		id = pick(emotion, graine)   # (aussi pour un dossier sans dessin : une âme ordinaire de son émotion)
	if id == "":
		push_error("SpiritView : aucune âme pour l'émotion %d (répertoire vide : relancer export_fantomes.py)" % emotion)
		return
	_remember(id)
	_show_character(id)
	_set_emotion_look()


## Un personnage de l'émotion, hors des derniers montrés ("" s'il n'en existe aucun).
static func pick(emo: int, graine: int) -> String:
	var pool: Array = SpiritRoster.BY_EMOTION[clampi(emo, 0, 3)]
	if pool.is_empty():
		return ""
	var fresh: Array = []
	for id: String in pool:
		if not _recent.has(id):
			fresh.append(id)
	if fresh.is_empty():
		fresh = pool
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	# la nuit, les âmes de nuit passent plus souvent (Game.soul_weight) ; le jour, tirage inchangé
	var total := 0.0
	for id: String in fresh:
		total += Game.soul_weight(id)
	if total <= fresh.size() + 0.001:
		return String(fresh[rng.randi() % fresh.size()])
	var r := rng.randf() * total
	for id: String in fresh:
		r -= Game.soul_weight(id)
		if r < 0.0:
			return id
	return String(fresh[fresh.size() - 1])


static func _remember(id: String) -> void:
	_recent.erase(id)
	_recent.append(id)
	while _recent.size() > RECENT_MAX:
		_recent.pop_front()


## Oublie les derniers personnages montrés (tests).
static func forget_recent() -> void:
	_recent.clear()


func _show_character(id: String) -> void:
	character_id = id
	_info = SpiritRoster.SOULS[id]
	var anchor: Vector2 = _info["anchor"]
	var head: Vector2 = _info["head"]
	var body: Rect2 = _info["body"]
	_lift = maxf(0.0, float(_info["lift"]) - BASE_LIFT)
	_spr.scale = Vector2.ONE / SpiritRoster.TEX_SCALE
	_spr.position = -anchor
	_alt_kind = String(_info["alt"])
	_eye_left = 0.0
	_eye_again = false
	_eye_second = false
	_eye_wait = _next_eye_wait() * 0.6
	# repères dans la boîte : l'image est posée par son ancre en FEET, remontée de `_lift`
	var origin := FEET - Vector2(0.0, _lift) - anchor
	_mark.position = Vector2(head.x - anchor.x, maxf(head.y - anchor.y - MARK_GAP, MARK_MIN_Y - FEET.y + _lift))
	_center = Vector2(FEET.x, origin.y + body.position.y + body.size.y * 0.5)
	# aura : une ellipse à la mesure de la silhouette (elle déborde de `AURA_MARGIN` tout autour), centrée sur l'âme
	var half_w := maxf(anchor.x - body.position.x, body.end.x - anchor.x)
	_aura.size = Vector2(half_w * 2.0, body.size.y) + Vector2(AURA_MARGIN, AURA_MARGIN) * 2.0
	_aura.pivot_offset = _aura.size * 0.5
	_aura.position = _center - _aura.size * 0.5
	_glow.size = Vector2(half_w * 2.0, body.size.y) + Vector2(GLOW_MARGIN, GLOW_MARGIN) * 2.0
	_glow.pivot_offset = _glow.size * 0.5
	_glow.position = _center - _glow.size * 0.5
	for p in _puffs:
		p.rest()
	_tex_fache = null
	_fache_on = false
	# zone cliquable : la silhouette, un peu élargie, sans sortir de l'image (le coq et sa queue en touchent le bord)
	_click = Rect2(origin + body.position, body.size).grow(6.0).intersection(Rect2(origin, _info["size"] as Vector2))
	if _click.end.y > CLICK_BOTTOM:
		_click.size.y = CLICK_BOTTOM - _click.position.y
	_tex_base = null
	_tex_alt = null
	_spr.texture = null
	if _cache.has(id):
		_apply_textures()
	else:
		_waiting_id = id   # demandées à la prochaine image (`_process`), ou tout de suite par `ensure_loaded`
	_apply_pose(0.0, 0.0, Vector2.ONE)
	_sync_aura()
	_sync_mark()
	_sync_gauge()


func _set_emotion_look() -> void:
	var col: Color = ItemsData.EMOTIONS[emotion]["color"]
	_aura.modulate = col
	_glow.self_modulate = Sketch.WHITE.lerp(col, 0.3)   # lumière pâle, à peine teintée par l'émotion
	for i in _motes.size():
		_motes[i].configure(emotion, col, _rng.randf(), _rng.randf())
	_place_motes()


# ---------------------------------------------------------------- images (chargées à la demande, en arrière-plan)

static func _paths(id: String) -> Array:
	var info: Dictionary = SpiritRoster.SOULS[id]
	var base := SpiritRoster.DIR + id + ".png"
	var alt := SpiritRoster.DIR + id + "_alt.png"
	var fache := SpiritRoster.DIR + id + "_fache.png"   # visage fâché, quand il sera peint
	return [base, alt if String(info["alt"]) != "" and ResourceLoader.exists(alt) else "", fache if ResourceLoader.exists(fache) else ""]


## Vrai si les images se chargent en arrière-plan. Pas en headless : le rendu factice des tests ne supporte pas qu'un
## autre fil crée des textures pendant que le fil principal en crée aussi (« Initializing already initialized RID »).
static func _use_threads() -> bool:
	if threaded < 0:
		threaded = 0 if DisplayServer.get_name() == "headless" else 1
	return threaded == 1


## Lance le chargement des images d'un personnage sans bloquer (sans effet si elles sont déjà là ou en route).
static func request(id: String) -> void:
	_fetch(id, false)


## `direct` : charge tout de suite sur le fil principal (une à deux images sautées) au lieu de l'arrière-plan.
static func _fetch(id: String, direct: bool) -> void:
	if id == "" or _cache.has(id) or _loading.has(id) or not SpiritRoster.SOULS.has(id):
		return
	var paths := _paths(id)
	if not ResourceLoader.exists(paths[0]):
		push_warning("SpiritView : image absente pour « %s » (relancer dev/styles/v3_src/export_fantomes.py puis --import)" % id)
		_store(id, [null, null])
	elif direct or not _use_threads():
		var texs: Array = []
		for p: String in paths:
			texs.append((load(p) as Texture2D) if p != "" else null)
		_store(id, texs)
	else:
		for p: String in paths:
			if p != "":
				ResourceLoader.load_threaded_request(p, "Texture2D")
		_loading[id] = paths


## Range les images dans le cache si elles sont prêtes (`block` : attend la fin du chargement). Vrai si elles y sont.
static func _finish(id: String, block: bool) -> bool:
	if _cache.has(id):
		return true
	if not _loading.has(id):
		return false
	var paths: Array = _loading[id]
	if not block:
		for p: String in paths:
			if p != "" and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
	var texs: Array = []
	for p: String in paths:
		texs.append((ResourceLoader.load_threaded_get(p) as Texture2D) if p != "" else null)
	_loading.erase(id)
	_store(id, texs)
	return true


static func _store(id: String, texs: Array) -> void:
	_cache[id] = texs
	_cache_ids.erase(id)
	_cache_ids.append(id)
	while _cache_ids.size() > CACHE_MAX:
		_cache.erase(_cache_ids.pop_front())


func _apply_textures() -> void:
	var texs: Array = _cache.get(character_id, [null, null])
	_waiting_id = ""
	_tex_base = texs[0]
	_tex_alt = texs[1]
	_tex_fache = texs[2] if texs.size() > 2 else null
	_fache_on = false
	_spr.texture = _tex_base
	if _tex_alt == null:
		_alt_kind = ""
	_sync_aura()
	_sync_mark()


## Demande les images attendues, puis les prend dès qu'elles sont prêtes. `block` : tout de suite, sur le fil principal
## (chargement direct si rien n'est en route, sinon attente du chargement déjà lancé).
func _poll_textures(block: bool) -> void:
	if _waiting_id == "":
		return
	_fetch(_waiting_id, block)
	if _finish(_waiting_id, block):
		_apply_textures()


## Attend la fin du chargement des images (écran titre, tests, captures : l'âme doit être visible tout de suite).
func ensure_loaded() -> void:
	_poll_textures(true)


## Vrai quand l'âme est affichable (images chargées, ou absentes du disque : rien ne viendra de plus).
func is_ready_to_show() -> bool:
	return _waiting_id == ""


## Vrai si l'image du personnage est affichée (faux : pas d'âme installée, image absente ou encore en chargement).
func has_image() -> bool:
	return _tex_base != null


# ---------------------------------------------------------------- animation

## Une syllabe (appelée à chaque son de voix) : plus de sursaut, elle entretient seulement le doux hochement un instant
## (`talking` le tient pendant toute la bulle). Seule, elle donne un petit hochement.
func pulse() -> void:
	if not Access.reduced_motion:
		_talk_hold = PULSE_HOLD


func _process(delta: float) -> void:
	if _waiting_id != "":
		_poll_textures(false)
	elif not _loading.is_empty():
		for id: String in _loading.keys():
			_finish(id, false)   # images demandées puis délaissées (âme remplacée avant leur arrivée) : rangées dès qu'elles sont là
	if _acc_version != Access.version:
		_acc_version = Access.version
		_mark.queue_redraw()
		_gauge.queue_redraw()
		_still = false
	if character_id == "":
		return   # pas encore d'âme installée
	_sync_face()
	_sync_flush()
	_sync_night()
	if Access.reduced_motion:
		if not _still:   # image fixe : pose de repos, yeux de base (ou visage fâché), ni vapeur ni trépignement
			_still = true
			_pulse = 0.0
			_hop_t = HOP_END
			_eye_left = 0.0
			_talk_k = 0.0
			_talk_hold = 0.0
			_nod_t = 0.0
			if _tex_base != null:
				_spr.texture = _tex_fache if _fache_on else _tex_base
			_apply_pose(0.0, 0.0, Vector2.ONE)
			_aura.scale = Vector2.ONE
			_glow.scale = Vector2.ONE
			_mark.scale = Vector2.ONE
			for p in _puffs:
				p.rest()
			_place_motes()
		return
	_still = false
	_t += delta
	var y := sin(_t * BOB_W + _phase) * BOB_AMP                  # lévitation
	var rot := 0.014 * sin(_t * 0.7 + _phase * 1.3)              # léger balancement
	var breath := sin(_t * 1.2 + _phase + 1.0)                   # respiration : s'étire et s'affine à peine
	var sc := Vector2(1.0 - 0.006 * breath, 1.0 + 0.012 * breath)
	# elle parle : doux hochement régulier (la tête descend un peu, le corps suit), qui s'installe et s'éteint en douceur
	_talk_hold = maxf(0.0, _talk_hold - delta)
	var speaking := talking or _talk_hold > 0.0
	_talk_k = move_toward(_talk_k, 1.0 if speaking else 0.0, delta / (NOD_IN if speaking else NOD_OUT))
	if _talk_k > 0.0:
		_nod_t += delta
		var n := smoothstep(0.0, 1.0, _talk_k) * 0.5 * (1.0 - cos(TAU * NOD_HZ * _nod_t))
		sc *= Vector2(1.0 + 0.006 * n, 1.0 - 0.016 * n)
		y += 1.0 * n
	else:
		_nod_t = 0.0
	if _hop_t < HOP_END:                                         # saut de joie : un bond, puis un petit rebond
		_hop_t += delta
		var h := hop_height(_hop_t)
		y -= 15.0 * h
		sc *= Vector2(1.0 - 0.035 * h, 1.0 + 0.05 * h)
	var fret := 0.0 if happy else clampf((patience - 0.82) / 0.18, 0.0, 1.0)
	var fury := 0.0 if happy else clampf(anger, 0.0, 1.0)
	if fret > 0.0 or fury > 0.0:                                 # patience à bout, colère : elle trépigne, plus fort fâchée
		y -= maxf(2.4 * fret, STOMP_PX * fury) * absf(sin(_t * 8.5))
		rot += maxf(0.014 * fret, 0.02 * fury) * sin(_t * 4.25)
	_apply_pose(y, rot, sc)
	_tick_eyes(delta)
	_tick_puffs(delta)
	if show_aura:
		_aura.scale = Vector2.ONE * (1.0 + sin(_t * 1.2) * 0.04)
		_place_motes()
		if _glow.visible:
			_glow.scale = _aura.scale
	if _mark.visible:
		_mark.scale = Vector2.ONE * (1.0 + 0.07 * sin(_t * 2.6))


## Visage fâché (image `<id>_fache.png`, s'il est peint) au-delà de FACE_ON de colère, quitté sous FACE_OFF. Sans image,
## l'âme garde ses yeux : la vapeur, le rose et le trépignement disent la colère.
func _sync_face() -> void:
	var want := _tex_fache != null and not happy and (anger >= FACE_ON or (_fache_on and anger > FACE_OFF))
	if want == _fache_on:
		return
	_fache_on = want
	_spr.texture = _tex_fache if want else _tex_base
	_eye_left = 0.0
	_eye_again = false
	_eye_wait = _next_eye_wait() * 0.5


## Fâchée, elle rosit : l'image se teinte à peine du rose passé des joues (un réglage de couleur, pas un redessin).
func _sync_flush() -> void:
	var f := 0.0 if happy else 0.2 * smoothstep(0.1, 1.0, anger)   # (plus fort, les couleurs pastel deviennent ternes)
	if is_equal_approx(f, _flush):
		return
	_flush = f
	_spr.modulate = Color.WHITE.lerp(BLUSH, f)


## La nuit, les âmes luisent : la lueur (une texture calculée une fois) suit `Background.night_k` par son opacité.
func _sync_night() -> void:
	var a := clampf(Background.night_k, 0.0, 1.0)
	if is_equal_approx(a, _night_shown):
		return
	_night_shown = a
	_glow.modulate.a = a
	_glow.visible = _aura.visible and a > 0.01


## Vapeur de la colère : des bouffées pastel sortent de derrière la tête, de plus en plus souvent ; chacune est dessinée
## une fois, puis monte, grossit et s'efface par sa transformation.
func _tick_puffs(delta: float) -> void:
	var fury := 0.0 if happy else clampf(anger, 0.0, 1.0)
	if fury > 0.05 and _tex_base != null and _waiting_id == "":
		_puff_wait -= delta
		if _puff_wait <= 0.0:
			_puff_wait = lerpf(1.6, 0.3, fury) * _puff_rng.randf_range(0.8, 1.2)
			_spawn_puff()
	else:
		_puff_wait = minf(_puff_wait, 0.25)   # la première bouffée vient vite
	for p in _puffs:
		if not p.active:
			continue
		p.age += delta
		if p.age >= PUFF_LIFE:
			p.rest()
			continue
		var u := p.age / PUFF_LIFE
		var rise := 1.0 - (1.0 - u) * (1.0 - u)
		p.position = p.start + Vector2(p.dir * 18.0 * rise, -42.0 * rise)
		p.scale = Vector2.ONE * p.big * lerpf(0.45, 1.15, rise)
		p.modulate.a = sin(PI * u * 1.25) if u < 0.4 else 1.0 - smoothstep(0.4, 1.0, u)


func _spawn_puff() -> void:
	var p := _puffs[_puff_i]
	_puff_i = (_puff_i + 1) % _puffs.size()
	var head: Vector2 = (_info["head"] as Vector2) - (_info["anchor"] as Vector2)
	p.dir = -1.0 if _puff_i % 2 == 0 else 1.0
	var side := p.dir * _puff_rng.randf_range(16.0, 34.0)
	p.start = _rig.position + Vector2(head.x + side, head.y + 18.0) * _rig.scale
	p.big = _puff_rng.randf_range(0.85, 1.15)
	p.age = 0.0
	p.position = p.start
	p.scale = Vector2.ONE * p.big * 0.45
	p.modulate.a = 0.0
	p.active = true
	p.visible = true   # une fois pour toutes : montrer un nœud caché le redessine, l'opacité nulle non


## Nombre de bouffées de vapeur en train de monter (tests).
func puffs_shown() -> int:
	var n := 0
	for p in _puffs:
		if p.active:
			n += 1
	return n


## Hauteur du saut de joie (0..1) à l'instant `t` : un bond de 0,34 s, puis un rebond plus petit.
static func hop_height(t: float) -> float:
	if t < 0.0 or t >= HOP_END:
		return 0.0
	if t < 0.34:
		return sin(PI * t / 0.34)
	return 0.4 * sin(PI * (t - 0.34) / (HOP_END - 0.34))


func _apply_pose(y: float, rot: float, sc: Vector2) -> void:
	_rig.position = Vector2(FEET.x, FEET.y - _lift + y)
	_rig.rotation = rot
	_rig.scale = sc


func _next_eye_wait() -> float:
	return _rng.randf_range(6.0, 12.0) if _alt_kind == "ouvert" else _rng.randf_range(2.5, 6.0)


## Yeux : « clos » = clignement de 0,12 s toutes les 2,5 à 6 s, parfois double ; « ouvert » = l'âme qui sourit les yeux
## fermés les entrouvre 0,7 s toutes les 6 à 12 s.
func _tick_eyes(delta: float) -> void:
	if _tex_alt == null or _alt_kind == "" or _fache_on:
		return
	if _eye_left > 0.0:
		_eye_left -= delta
		if _eye_left <= 0.0:
			_spr.texture = _tex_base
			if _eye_again:
				_eye_again = false
				_eye_second = true
				_eye_wait = 0.16
			else:
				_eye_wait = _next_eye_wait()
		return
	_eye_wait -= delta
	if _eye_wait <= 0.0:
		_spr.texture = _tex_alt
		if _alt_kind == "ouvert":
			_eye_left = 0.7
		else:
			_eye_left = 0.12
			_eye_again = not _eye_second and _rng.randf() < 0.18
			_eye_second = false


## Vrai pendant que l'état « alt » des yeux est affiché (tests).
func eyes_alt_shown() -> bool:
	return _tex_alt != null and _spr.texture == _tex_alt


## Petits signes de l'émotion autour de l'âme : étincelles qui montent (joie), gouttes qui tombent (regret), losanges
## en orbite lente (fierté), feuilles qui dérivent vers le haut (espoir). Second indice de l'émotion, sans la couleur.
func _place_motes() -> void:
	var c := _center
	for i in _motes.size():
		var m := _motes[i]
		var u: float = fposmod(_t * (0.045 + 0.012 * m.ry) + float(i) / 8.0, 1.0)
		var fade: float = sin(u * PI)
		match emotion:
			0:
				m.position = Vector2(c.x + (m.rx - 0.5) * 260.0, c.y + 130.0 - u * 260.0)
				m.modulate.a = fade
			1:
				m.position = Vector2(c.x + (m.rx - 0.5) * 260.0, c.y - 130.0 + u * 260.0)
				m.modulate.a = fade
			2:
				var a: float = _t * 0.22 + i * TAU / 8.0
				var r: float = 118.0 + 14.0 * sin(_t * 0.6 + i)
				m.position = c + Vector2(cos(a) * r, sin(a) * r * 0.75)
				m.modulate.a = 1.0
			_:
				m.position = Vector2(c.x + (m.rx - 0.5) * 240.0 + sin(_t * 0.7 + i) * 12.0, c.y + 130.0 - u * 260.0)
				m.rotation = -(0.8 + sin(_t * 0.5 + i) * 0.5)
				m.modulate.a = fade


# ---------------------------------------------------------------- « ? », jauge, clic

## Le « ? », l'aura et les signes attendent l'image de l'âme : sans elle (le temps de son chargement, une à deux images),
## ils flotteraient autour du vide.
func _sync_mark() -> void:
	if _mark != null:
		_mark.visible = story_mark and character_id != "" and _waiting_id == ""


func _sync_aura() -> void:
	if _aura == null:
		return
	var on := show_aura and character_id != "" and _waiting_id == ""
	_aura.visible = on
	_glow.visible = on and _night_shown > 0.01   # la lueur de la nuit suit l'aura (l'écran titre la retire aussi)
	for m in _motes:
		m.visible = on


## L'âme est affichée à l'échelle `display_scale` (grandes âmes réduites au guichet) : la jauge, elle, garde sa taille
## et reste centrée au même endroit sous l'ourlet.
func keep_gauge_size(display_scale: float) -> void:
	if _gauge == null:
		return
	_gauge.pivot_offset = _gauge.size * 0.5
	_gauge.scale = Vector2.ONE / maxf(display_scale, 0.05)


func _sync_gauge() -> void:
	if _gauge == null:
		return
	_gauge.visible = show_gauge and character_id != "" and not happy and patience > 0.03
	var px := int(patience * (GAUGE_SIZE.x - 4.0))
	if px != _gauge.px:
		_gauge.px = px
		_gauge.value = patience
		_gauge.queue_redraw()


func _has_point(point: Vector2) -> bool:
	return _click.has_point(point)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


## Zone cliquable de l'âme, dans la boîte (tests).
func click_rect() -> Rect2:
	return _click


## Halo doux en UNE texture blanche, teintée par l'émotion au dessin (un seul quad translucide derrière l'âme).
## Plein sous la silhouette (qui le cache), il s'éteint en douceur dans la marge qui déborde autour d'elle.
static func _aura_texture() -> ImageTexture:
	if _aura_tex != null:
		return _aura_tex
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			var k := 1.0 - smoothstep(0.35, 1.0, d)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.34 * pow(k, 1.5)))
	_aura_tex = ImageTexture.create_from_image(img)
	return _aura_tex


## Lueur de la nuit : UNE texture blanche calculée une fois, plus large et plus douce que l'aura ; la nuit la fait
## apparaître par son opacité (`_sync_night`).
static func _glow_texture() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			var k := 1.0 - smoothstep(0.2, 1.0, d)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.55 * pow(k, 1.8)))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


## Le « ? » rouge, comme un coup de tampon un peu de travers, au-dessus d'un fantôme de dossier qui a une histoire à
## raconter, au rouge des tampons (un seul rouge dans le jeu, 11 déc. 2026). Dessiné une fois ; il respire par son échelle.
class Mark extends Node2D:
	func _init() -> void:
		rotation = -0.14

	func _draw() -> void:
		var red: Color = Access.stamp_col   # sur la crème : dev/a11y_test
		draw_circle(Vector2.ZERO, 17.0, Access.paper(Sketch.CREAM))
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 28, red, 2.6, true)
		draw_arc(Vector2.ZERO, 13.0, 0.0, TAU, 24, Color(red, 0.35), 1.0, true)
		var fs := 26
		var w := Ui.title.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Ui.title, Vector2(-w * 0.5, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, red)


## Jauge d'impatience : redessinée seulement quand elle avance d'un pixel.
class Gauge extends Control:
	const PAD := Vector2(4.0, 4.0)
	var value: float = 0.0
	var px: int = -1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var bar := Rect2(PAD, size - PAD * 2.0)
		Sketch.rrect(self, bar, 4.0, Sketch.CREAM, Sketch.INK, 1.8, 7.0)
		var inner := Rect2(bar.position + Vector2(2.0, 2.0), Vector2((bar.size.x - 4.0) * clampf(value, 0.0, 1.0), bar.size.y - 4.0))
		draw_rect(inner, Sketch.SAGE.lerp(Sketch.GOLD.lerp(Sketch.STAMP, 0.5), value))


## Une bouffée de vapeur de la colère : un petit nuage crème cerné d'un trait brun rosé, dessiné une fois ; il monte,
## grossit et s'efface par sa transformation.
class Puff extends Node2D:
	var active: bool = false
	var age: float = 0.0
	var dir: float = 1.0
	var big: float = 1.0
	var start: Vector2 = Vector2.ZERO

	## Au repos : transparente (elle reste « visible » pour ne pas être redessinée à la bouffée suivante).
	func rest() -> void:
		active = false
		modulate.a = 0.0

	func _draw() -> void:
		var blobs: Array[Vector3] = [Vector3(-8.5, 3.0, 7.0), Vector3(8.5, 2.5, 7.8), Vector3(0.0, -3.5, 10.4)]
		var rim := Color(Sketch.INK_SOFT.lerp(Sketch.STAMP, 0.35), 0.7)
		for b in blobs:
			draw_circle(Vector2(b.x, b.y), b.z + 1.8, rim)
		for b in blobs:
			draw_circle(Vector2(b.x, b.y), b.z, Color(Sketch.WHITE.lerp(SpiritView.BLUSH, 0.12), 0.94))
		draw_circle(Vector2(-2.6, -6.5), 3.2, Color(Sketch.WHITE, 0.8))   # reflet


## Un petit signe d'émotion : dessiné une fois, déplacé ensuite par sa transformation.
class Mote extends Node2D:
	var kind: int = 0
	var col: Color = Color.WHITE
	var rx: float = 0.5
	var ry: float = 0.5

	func configure(k: int, c: Color, x: float, y: float) -> void:
		kind = k
		col = c
		rx = x
		ry = y
		rotation = 0.0
		queue_redraw()

	func _draw() -> void:
		var dark := col.darkened(0.2)
		match kind:
			0:   # étincelle à quatre branches
				var s: float = 3.2 + ry * 2.6
				var t: float = s * 0.26
				draw_colored_polygon(PackedVector2Array([Vector2(0, -s), Vector2(t, -t), Vector2(s, 0), Vector2(t, t), Vector2(0, s), Vector2(-t, t), Vector2(-s, 0), Vector2(-t, -t)]), Color(Sketch.GOLD, 0.7))
			1:   # goutte
				var r: float = 3.0 + ry * 1.5
				draw_circle(Vector2.ZERO, r, Color(dark, 0.5))
				draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.8, -r * 0.5), Vector2(0, -r * 2.3), Vector2(r * 0.8, -r * 0.5)]), Color(dark, 0.5))
			2:   # losange
				var d: float = 4.0 + ry * 2.5
				draw_colored_polygon(PackedVector2Array([Vector2(0, -d * 1.4), Vector2(d, 0), Vector2(0, d * 1.4), Vector2(-d, 0)]), Color(dark, 0.55))
			_:   # feuille
				draw_colored_polygon(PackedVector2Array([Vector2(-6.5, 0), Vector2(0, 2.8), Vector2(6.5, 0), Vector2(0, -2.8)]), Color(dark, 0.55))
