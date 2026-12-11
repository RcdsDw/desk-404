extends Node
## Autoload `Audio` : SFX, musique, ambiance, volumes persistés.

const SETTINGS_PATH := "user://settings.cfg"
const POOL_SIZE := 12
## Anti-empilement : délai minimal (s) entre deux départs du même son, et nombre max de voix simultanées par son.
const MIN_GAP := 0.045
const MIN_GAP_BY: Dictionary = {"type": 0.02, "type_space": 0.02, "type_return": 0.05, "hover": 0.08, "click": 0.06,
	"paper": 0.12, "stamp": 0.08, "belt_start": 0.2, "belt_stop": 0.2, "purr": 0.4, "buy": 0.05, "error": 0.15,
	"voix": 0.06, "voix_ouaf": 0.4,
	"crew_tap": 0.3, "crew_set": 0.5, "crew_bones": 1.0, "crew_brush": 0.6, "crew_water": 1.0,   # stagiaires du bureau
	"onglet": 0.05, "stylo": 0.12, "cran": 0.03, "craie": 0.15, "papillon": 0.25, "confettis": 0.4,   # interface
	"registre_replie": 0.2, "registre_ouvre": 0.2}
const MAX_VOICES := 3
const MAX_VOICES_BY: Dictionary = {"type": 4, "type1": 4, "type2": 4, "type3": 4, "hover": 1, "purr": 1, "error": 2,
	"paper": 2, "stamp": 2, "belt_start": 1, "belt_stop": 1, "voix": 2, "voix_ouaf": 1,
	"crew_tap": 1, "crew_set": 1, "crew_bones": 1, "crew_brush": 1, "crew_water": 1,
	"onglet": 2, "stylo": 1, "cran": 2, "craie": 1, "papillon": 1, "confettis": 1, "registre_replie": 1, "registre_ouvre": 1}
## Hauteur aléatoire (± fraction) par son ; 0 = identique à chaque fois.
const SPREAD_BY: Dictionary = {"type": 0.03, "hover": 0.02, "click": 0.03, "error": 0.015, "ting": 0.02,
	"fusion": 0.015, "type_return": 0.015, "belt_start": 0.0, "belt_stop": 0.0,
	"onglet": 0.05, "stylo": 0.03, "cran": 0.0, "craie": 0.05, "papillon": 0.06, "confettis": 0.03,
	"registre_replie": 0.02, "registre_ouvre": 0.02}
const AMBIENCE_DB := -12.0
## Le cycle du décor s'entend : grillons la nuit, oiseaux à l'aube (audio/grillons.wav, audio/oiseaux.wav, faits par
## tools/make_audio.py --cycle). Deux boucles sur le bus Ambience, discrètes ; leur force suit Background.night_k et la
## part d'aube du décor (dawn_part), en fondu linéaire ; coupées quand on ne les entend plus, muettes sans l'ambiance.
const CYCLE_SOUNDS: Array[String] = ["grillons", "oiseaux"]
const CYCLE_DB: Array[float] = [-21.0, -22.0]   # volume quand le moment est plein (pleine nuit, pleine aube)
const CYCLE_FADE := 0.5                         # la force ne bouge pas de plus de 0,5 par seconde (fondu de 2 s au plus)
const SFX_NAMES: Array[String] = [
	"stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal", "piece",
	"type1", "type2", "type3", "type_space", "type_return", "whoosh", "hover",
	"pick", "grab", "belt_start", "belt_stop", "purr", "egg", "giggle", "coin", "squeak", "plop2",
	"crew_tap", "crew_set", "crew_bones", "crew_brush", "crew_water",
	# interface (11 déc. 2026, `make_audio.py --interface`) : un geste, un son, partout. « onglet » : tout onglet qu'on
	# change (colonne, Compétences, Registre, Réglages) ; « stylo » : le lot d'achat qu'on entoure ; « cran » : les
	# curseurs de volume (hauteur selon la valeur, `cran`) ; « craie » : une âme appelée au tableau de la Bourse ;
	# « papillon » : le papillon de nuit pris, puis envolé ; « confettis » : une curiosité trouvée ; « registre_replie » et
	# « registre_ouvre » : la colonne du registre qui glisse hors de l'écran et qui revient.
	"onglet", "stylo", "cran", "craie", "papillon", "confettis", "registre_replie", "registre_ouvre",
]
const MUSIC_NAMES: Array[String] = ["music1", "music2", "music3"]
const CROSSFADE := 4.0
## Voix des fantômes : petites syllabes sans mots (audio/voix_*.wav, tools/make_audio.py), dites pendant qu'une bulle s'écrit.
## Trois registres (grande, moyenne, petite âme) de cinq voyelles, et deux jappements pour le chien.
const VOICE_REG: Array[String] = ["g", "m", "p"]
const VOICE_HZ: Array[float] = [150.0, 225.0, 335.0]   # hauteur de base de chaque registre
const VOICE_VOWELS: Array[String] = ["a", "e", "i", "o", "u"]
const VOICE_LETTERS: Dictionary = {"a": 0, "à": 0, "â": 0, "e": 1, "é": 1, "è": 1, "ê": 1, "ë": 1, "œ": 1,
	"i": 2, "î": 2, "ï": 2, "y": 2, "o": 3, "ô": 3, "u": 4, "ù": 4, "û": 4, "ü": 4}
const VOICE_DB := -4.0          # la voix passe sous la musique
const VOICE_MAX_CPS := 70.0     # au-delà, le texte est réécrit d'un trait (l'indice qui reprend sa place) : pas de voix
const VOICE_JUMP := 6           # plus de caractères arrivés d'un coup (à-coup) : pas de voix non plus
const VOICE_YAP_DOSSIERS: Array[int] = [102]   # Barnabé est un chien : il jappe
const VOICE_ROSTER := "res://scripts/art/spirit_roster.gd"   # taille des personnages dessinés (facultatif)

var _sfx: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _players: Array[AudioStreamPlayer] = []
var _cur: int = 0
var _tracks: Array[AudioStream] = []
var _last_track: int = -1
var _last_type: int = -1
var _fading: bool = false
var _music_on: bool = false
var _ambience_player: AudioStreamPlayer
var _duck_db: float = 0.0
var _belt_player: AudioStreamPlayer
var _belt_active: bool = false
var _belt_speed: float = 0.0
var _duck_tween: Tween
## Curseurs des Réglages (0..1). « voices » : voix des fantômes ; « ambience » : pluie, vent, bruits de la pièce.
## L'ambiance avait le niveau de la musique (son bus passait par Music) : même valeur par défaut, même rendu.
var _volumes: Dictionary = {"master": 0.8, "sfx": 0.8, "music": 0.6, "voices": 1.0, "ambience": 0.6}
var _last_play: Dictionary = {}    # clé -> date (ms) du dernier départ
var _started: Dictionary = {}      # lecteur (instance id) -> date (ms) de départ
var _ambience_tween: Tween
var _cycle_players: Array[AudioStreamPlayer] = []   # grillons, oiseaux (dans l'ordre de CYCLE_SOUNDS)
var _cycle_k: Array[float] = [0.0, 0.0]             # force entendue de chacun (0..1)
var _cycle_missing: Array[bool] = [false, false]    # son absent : on ne le cherche plus
var _bus_names: Dictionary = {"master": "Master", "sfx": "SFX", "music": "Music", "voices": "Voices", "ambience": "Ambience"}
## Clé du fichier de réglages quand elle diffère du nom du curseur (« voices » y est l'ancien interrupteur oui / non).
const _CFG_KEYS := {"voices": "voices_volume"}
## Chemin des réglages (les tests le détournent pour ne pas toucher aux vrais).
var settings_path: String = SETTINGS_PATH
var voices_on: bool = true           # voix des fantômes audibles (curseur « Voix des fantômes » au-dessus de 0)
var voice_count: int = 0             # sons de voix joués depuis le lancement (outils de dev)
var voice_last: Dictionary = {}      # le dernier : son, hauteur, niveau (outils de dev)
var sfx_count: Dictionary = {}       # effets réellement lancés depuis le lancement, par nom (outils de dev, tests)
var sfx_last: Dictionary = {}        # le dernier : nom, hauteur, bus (outils de dev, tests)
var _voice_bank: Array = []          # par registre, les cinq voyelles
var _voice_yaps: Array[AudioStream] = []
var _voice_players: Array[AudioStreamPlayer] = []
var _voice_next: int = 0
var _voice_roster: Dictionary = {}   # SpiritRoster.SOULS, lu à la première voix
var _voice_roster_read: bool = false
var _voice: Dictionary = {}          # l'âme qui parle : registre, hauteur, cadence, mélodie
var _voice_text: String = ""
var _voice_live: bool = false        # la réplique en cours se dit à voix haute
var _voice_yap: bool = false
var _voice_pos: int = 0              # caractères déjà entendus
var _voice_due: int = 0              # lettres écrites depuis la dernière syllabe
var _voice_want: bool = false        # une syllabe attend son tour
var _voice_word: bool = false        # au milieu d'un mot
var _voice_fresh: bool = true        # début de phrase
var _voice_depth: int = 0            # parenthèses ouvertes : une didascalie s'écrit mais ne se dit pas
var _voice_hold: int = 0             # respiration : pas de syllabe avant cette date (ms)

func _ready() -> void:
	_ensure_bus("SFX")
	_ensure_bus("Music")
	_ensure_bus("Ambience")  # son propre curseur (avant : routé vers Music) ; il suit toujours le ducking (`_set_duck`)
	AudioServer.set_bus_send(AudioServer.get_bus_index("Ambience"), "Master")
	_ensure_bus("Voices")    # voix des fantômes : leur propre curseur
	_setup_effects()
	_load_settings()
	for key: String in _volumes.keys():
		_apply_volume(key)
	for sfx_name in SFX_NAMES:
		var stream: AudioStream = _load_stream("res://audio/%s.wav" % sfx_name)
		if stream != null:
			_sfx[sfx_name] = stream
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_setup_voices()
	for i in 2:
		var mp := AudioStreamPlayer.new()
		mp.bus = "Music"
		mp.volume_db = -60.0
		add_child(mp)
		_players.append(mp)
	for track_name in MUSIC_NAMES:
		var ms: AudioStream = _load_stream("res://audio/%s.wav" % track_name)
		if ms != null:
			if ms is AudioStreamWAV:
				(ms as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
			_tracks.append(ms)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "Ambience"
	_ambience_player.volume_db = AMBIENCE_DB
	add_child(_ambience_player)
	for i in CYCLE_SOUNDS.size():
		var cp := AudioStreamPlayer.new()
		cp.bus = "Ambience"
		cp.volume_db = -80.0
		add_child(cp)
		_cycle_players.append(cp)
	if Game.has_signal("dossier_restored"):
		Game.dossier_restored.connect(_on_dossier_restored)
	_belt_player = AudioStreamPlayer.new()
	_belt_player.bus = "SFX"
	_belt_player.volume_db = -60.0
	add_child(_belt_player)
	set_process(true)

func _ensure_bus(bus_name: String, send: String = "Master") -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send)

## Compresseur doux sur SFX (égalise les sons forts/faibles) et limiteur sur le maître (jamais de saturation).
func _setup_effects() -> void:
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if sfx_idx != -1 and AudioServer.get_bus_effect_count(sfx_idx) == 0:
		var comp := AudioEffectCompressor.new()
		comp.threshold = -16.0
		comp.ratio = 3.0
		comp.attack_us = 15000.0
		comp.release_ms = 220.0
		comp.gain = 1.0
		AudioServer.add_bus_effect(sfx_idx, comp)
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx != -1 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var lim: AudioEffect
		if ClassDB.class_exists("AudioEffectHardLimiter"):
			lim = ClassDB.instantiate("AudioEffectHardLimiter") as AudioEffect
			lim.set("ceiling_db", -1.0)
			lim.set("release", 0.1)
		else:
			lim = AudioEffectLimiter.new()
			lim.set("ceiling_db", -1.0)
		AudioServer.add_bus_effect(master_idx, lim)

func _on_dossier_restored(_id: int) -> void:
	# Le « ting » de réparation joue déjà ; on y ajoute l'accord de fusion, un peu plus tard et plus grave.
	get_tree().create_timer(0.55).timeout.connect(func() -> void: _play_sfx("fusion", -2.0))

func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("Audio : fichier manquant %s" % path)
		return null
	var res: Resource = load(path)
	if res == null or not (res is AudioStream):
		push_warning("Audio : impossible de charger %s" % path)
		return null
	return res as AudioStream

func _loop_stream(path: String) -> AudioStream:
	var stream: AudioStream = _load_stream(path)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		# fin de boucle en échantillons, d'après la durée : `data` est compressé (QOA) à l'import, sa taille ne compte
		# pas les échantillons (l'ancien `data.size() >> 1` faisait boucler l'ambiance sur ses ~4 premières secondes)
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
	return stream

func sfx(sfx_name: String) -> void:
	_play_sfx(sfx_name, 0.0)

func sfx_pitch(sfx_name: String, semitones: float) -> void:
	_play_sfx(sfx_name, semitones)

func _play_sfx(sfx_name: String, semitones: float) -> void:
	var key: String = sfx_name
	var spread: float = float(SPREAD_BY.get(sfx_name, 0.04))
	var now: int = Time.get_ticks_msec()
	# Anti-empilement : même son déclenché trop vite (rafale de clics, de frappes...) = ignoré.
	if float(now - int(_last_play.get(sfx_name, -100000))) < float(MIN_GAP_BY.get(sfx_name, MIN_GAP)) * 1000.0:
		return
	if sfx_name == "type":
		var i: int = randi() % 3
		if i == _last_type:
			i = (i + 1 + randi() % 2) % 3
		_last_type = i
		key = "type%d" % (i + 1)
	if not _sfx.has(key):
		return
	# Voix : plafond par son ; si le pool est plein, on vole la voix la plus ancienne.
	var same: int = 0
	var player: AudioStreamPlayer = null
	var oldest: AudioStreamPlayer = _pool[0]
	for p in _pool:
		if p.playing:
			if p.stream == _sfx[key]:
				same += 1
			if int(_started.get(p.get_instance_id(), 0)) < int(_started.get(oldest.get_instance_id(), 0)):
				oldest = p
		elif player == null:
			player = p
	if same >= int(MAX_VOICES_BY.get(sfx_name, MAX_VOICES)):
		return
	if player == null:
		player = oldest
	_last_play[sfx_name] = now
	_started[player.get_instance_id()] = now
	player.stream = _sfx[key]
	player.pitch_scale = randf_range(1.0 - spread, 1.0 + spread) * pow(2.0, semitones / 12.0)
	player.play()
	sfx_count[sfx_name] = int(sfx_count.get(sfx_name, 0)) + 1
	sfx_last = {"name": sfx_name, "pitch": player.pitch_scale, "bus": player.bus}


## Le cran d'un curseur de volume réglé à `v` (0..1) : plus aigu vers le haut, de -5 à +7 demi-tons.
func cran(v: float) -> void:
	_play_sfx("cran", lerpf(-5.0, 7.0, clampf(v, 0.0, 1.0)))


## Essai du curseur « Voix des fantômes » : une syllabe, sur le bus des voix, au niveau réglé (rien si elles sont coupées).
func voice_sample() -> void:
	if not voices_on or _voice_bank.is_empty() or _voice_players.is_empty():
		return
	var now := Time.get_ticks_msec()
	if float(now - int(_last_play.get("voix", -100000))) < 120.0:
		return
	var bank: Array = _voice_bank[1]   # registre moyen
	_voice_next = (_voice_next + 1) % int(MAX_VOICES_BY["voix"])
	# au niveau d'une âme au guichet : les Réglages ouverts baissent la musique, pas l'essai de la voix
	_voice_play(_voice_players[_voice_next], bank[randi() % bank.size()] as AudioStream, "voix", randf_range(0.97, 1.05),
		-_duck_db * 1.5, now, 0, 0.0)

func start_music() -> void:
	if _players.is_empty() or _music_on:
		return
	_music_on = true
	if _ambience_player.stream == null:
		_ambience_player.stream = _loop_stream("res://audio/ambience.wav")
	if _ambience_player.stream != null and not _ambience_player.playing:
		_ambience_player.volume_db = -50.0
		_ambience_player.play()
		if _ambience_tween != null and _ambience_tween.is_valid():
			_ambience_tween.kill()
		_ambience_tween = create_tween()
		_ambience_tween.tween_property(_ambience_player, "volume_db", AMBIENCE_DB, 4.0)
	if _tracks.is_empty():
		return
	_play_next(2.0)

func _pick_track() -> int:
	if _tracks.size() == 1:
		return 0
	var i: int = randi() % _tracks.size()
	while i == _last_track:
		i = randi() % _tracks.size()
	return i

func _play_next(fade_time: float) -> void:
	var old: AudioStreamPlayer = _players[_cur]
	_cur = 1 - _cur
	var nw: AudioStreamPlayer = _players[_cur]
	_last_track = _pick_track()
	nw.stream = _tracks[_last_track]
	nw.volume_db = -60.0
	nw.play()
	_fading = true
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(nw, "volume_db", 0.0, fade_time)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, fade_time)
		tw.chain().tween_callback(old.stop)
	tw.chain().tween_callback(func() -> void: _fading = false)

func belt_loop(active: bool, speed01: float) -> void:
	_belt_active = active
	_belt_speed = clampf(speed01, 0.0, 1.0)

func _belt_tick(delta: float) -> void:
	if _belt_player.stream == null:
		if not _belt_active:
			return
		_belt_player.stream = _loop_stream("res://audio/belt_loop.wav")
		if _belt_player.stream == null:
			_belt_active = false
			return
	var k: float = 1.0 - exp(-8.0 * delta)
	if _belt_active:
		if not _belt_player.playing:
			_belt_player.volume_db = -60.0
			_belt_player.play()
		_belt_player.volume_db = lerpf(_belt_player.volume_db, lerpf(-32.0, -19.0, _belt_speed), k)
		_belt_player.pitch_scale = lerpf(_belt_player.pitch_scale, lerpf(0.85, 1.1, _belt_speed), k)
	elif _belt_player.playing:
		_belt_player.volume_db = lerpf(_belt_player.volume_db, -60.0, 1.0 - exp(-12.0 * delta))
		if _belt_player.volume_db < -50.0:
			_belt_player.stop()

## Force voulue du son du cycle `i` (0..1) : les grillons suivent la nuit, les oiseaux l'aube ; rien sans l'ambiance.
func cycle_target(i: int) -> float:
	if not _music_on:
		return 0.0
	return clampf(Background.night_k if i == 0 else dawn_part(), 0.0, 1.0)

## Part d'aube (0..1) au moment présent du décor, tirée de ses moments (Background.state_at), comme night_k l'est de la nuit.
func dawn_part() -> float:
	var s := Background.state_at(Background.phase)
	var t: float = s["t"]
	return (1.0 - t if String(s["m0"]) == "aube" else 0.0) + (t if String(s["m1"]) == "aube" else 0.0)

## Boucle d'un son du cycle. La fin de boucle vient de la durée du son (juste aussi quand l'import le compresse).
func _cycle_loop(path: String) -> AudioStream:
	var stream: AudioStream = _load_stream(path)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(roundf(wav.get_length() * float(wav.mix_rate)))
	return stream

## Grillons et oiseaux : chaque image, leur force glisse vers celle du moment (quelques opérations, rien de plus).
func _cycle_tick(delta: float) -> void:
	for i in _cycle_players.size():
		var p: AudioStreamPlayer = _cycle_players[i]
		_cycle_k[i] = move_toward(_cycle_k[i], cycle_target(i), CYCLE_FADE * delta)
		if _cycle_k[i] <= 0.001:
			if p.playing:
				p.stop()
			continue
		if p.stream == null:
			if _cycle_missing[i]:
				continue
			p.stream = _cycle_loop("res://audio/%s.wav" % CYCLE_SOUNDS[i])
			if p.stream == null:
				_cycle_missing[i] = true
				continue
		p.volume_db = CYCLE_DB[i] + linear_to_db(_cycle_k[i])
		if not p.playing:
			p.play(randf() * p.stream.get_length())   # pas toujours le même début

func _process(delta: float) -> void:
	_belt_tick(delta)
	_cycle_tick(delta)
	if not _music_on or _fading:
		return
	var p: AudioStreamPlayer = _players[_cur]
	if p.stream == null or not p.playing:
		_play_next(CROSSFADE)
		return
	if p.stream.get_length() - p.get_playback_position() <= CROSSFADE:
		_play_next(CROSSFADE)

func duck(on: bool) -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck_db, -4.0 if on else 0.0, 0.4 if on else 0.6)

func _set_duck(db: float) -> void:
	_duck_db = db
	_apply_volume("music")
	_apply_volume("ambience")

func set_volume(bus: String, value: float) -> void:
	if not _volumes.has(bus):
		return
	_volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_volume(bus)
	_save_settings()

func get_volume(bus: String) -> float:
	return _volumes.get(bus, 1.0)

func _apply_volume(bus: String) -> void:
	var idx: int = AudioServer.get_bus_index(_bus_names[bus])
	if idx == -1:
		return
	var v: float = _volumes[bus]
	if bus == "voices":
		voices_on = v > 0.0
		if not voices_on:   # curseur à 0 : la phrase en cours se tait aussitôt
			_voice_live = false
			for p in _voice_players:
				p.stop()
	AudioServer.set_bus_mute(idx, v <= 0.0)
	var db: float = linear_to_db(maxf(v, 0.0001))
	if bus == "music" or bus == "ambience":
		db += _duck_db
	AudioServer.set_bus_volume_db(idx, db)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	for key: String in _volumes.keys():
		var ck: String = _CFG_KEYS.get(key, key)
		if cfg.has_section_key("audio", ck):
			_volumes[key] = clampf(float(cfg.get_value("audio", ck)), 0.0, 1.0)
	# ancien réglage (interrupteur oui / non, sans curseur) : voix coupées → curseur à 0, voix actives → valeur par défaut
	if not cfg.has_section_key("audio", "voices_volume") and cfg.has_section_key("audio", "voices"):
		_volumes["voices"] = 1.0 if bool(cfg.get_value("audio", "voices")) else 0.0
	voices_on = float(_volumes["voices"]) > 0.0
	for key: String in _volumes.keys():
		_apply_volume(key)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)  # conserve les autres sections
	for key: String in _volumes.keys():
		cfg.set_value("audio", _CFG_KEYS.get(key, key), _volumes[key])
	cfg.set_value("audio", "voices", voices_on)   # l'ancien interrupteur, gardé pour les versions précédentes
	cfg.save(settings_path)

# --- Voix des fantômes ---------------------------------------------------------
# Pendant qu'une bulle s'écrit, l'âme babille : une syllabe tous les deux ou trois caractères, rien sur les espaces ni
# dans les didascalies entre parenthèses, une respiration après la ponctuation, une petite chute en fin de phrase.
# Le guichet appelle `voice_begin` quand une réplique commence, `voice_type` à mesure qu'elle s'écrit, `voice_end`
# quand la bulle se ferme. Rien ne joue si le réglage est coupé, si le texte arrive d'un bloc, ni pendant la pause.

func _setup_voices() -> void:
	for reg in VOICE_REG:
		var vowels: Array[AudioStream] = []
		for vow in VOICE_VOWELS:
			vowels.append(_load_stream("res://audio/voix_%s_%s.wav" % [reg, vow]))
		_voice_bank.append(vowels)
	for i in 2:
		_voice_yaps.append(_load_stream("res://audio/voix_ouaf%d.wav" % (i + 1)))
	# anti-empilement par construction : deux lecteurs pour les syllabes (à tour de rôle), un pour le jappement
	for i in int(MAX_VOICES_BY["voix"]) + int(MAX_VOICES_BY["voix_ouaf"]):
		var p := AudioStreamPlayer.new()
		p.bus = "Voices"   # leur propre curseur (Réglages → « Voix des fantômes »)
		p.volume_db = VOICE_DB
		add_child(p)
		_voice_players.append(p)

## Voix des fantômes coupées ou rallumées (persistant) : le curseur passe à 0, ou revient à sa valeur par défaut.
func set_voices(on: bool) -> void:
	if not on:
		_volumes["voices"] = 0.0
	elif float(_volumes["voices"]) <= 0.0:
		_volumes["voices"] = 1.0
	_apply_volume("voices")
	voices_on = on
	_save_settings()

## Hachage stable (FNV-1a, 32 bits) : la voix d'un personnage ne change ni d'une partie ni d'une version à l'autre.
func _voice_hash(key: String) -> int:
	var h := 2166136261
	for b in key.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h

## Taille du personnage (0 petite âme … 1 grande âme) d'après sa silhouette dans SpiritRoster ; -1 s'il est inconnu.
func _voice_size(key: String) -> float:
	if not _voice_roster_read:
		_voice_roster_read = true
		if ResourceLoader.exists(VOICE_ROSTER):
			var roster := load(VOICE_ROSTER) as Script
			var souls: Variant = roster.get_script_constant_map().get("SOULS") if roster != null else null
			if souls is Dictionary:
				_voice_roster = souls
	var soul: Variant = _voice_roster.get(key)
	if not (soul is Dictionary):
		return -1.0
	var body: Variant = (soul as Dictionary).get("body")
	if not (body is Rect2):
		return -1.0
	var r: Rect2 = body
	return clampf((sqrt(r.size.x * r.size.y) - 150.0) / 62.0, 0.0, 1.0)

## Voix d'une âme, toujours la même pour la même clé (personnage, dossier ou graine).
## Grande âme : grave et lente. Petite âme : aiguë et vive.
func voice_profile(key: String) -> Dictionary:
	var h := _voice_hash(key)
	var big := _voice_size(key)
	if big < 0.0:
		big = float(h & 0xFFFF) / 65535.0
	# de 380 Hz (toute petite) à 145 Hz (très grande), à un demi-ton près selon le personnage
	var hz := 380.0 * pow(145.0 / 380.0, big) * pow(2.0, (float((h >> 16) & 0xFF) / 255.0 * 2.0 - 1.0) / 12.0)
	var reg := 0 if hz < sqrt(VOICE_HZ[0] * VOICE_HZ[1]) else (1 if hz < sqrt(VOICE_HZ[1] * VOICE_HZ[2]) else 2)
	return {
		"key": key, "big": big, "reg": reg, "hz": hz, "pitch": hz / VOICE_HZ[reg],
		"gap": lerpf(float(MIN_GAP_BY["voix"]), 0.09, big),        # écart minimal entre deux syllabes (s)
		"step": 2 if big < 0.5 else 3,                              # lettres par syllabe, au plus vite
		"melody": 0.6 + 0.9 * float((h >> 24) & 0xFF) / 255.0,      # variation d'une syllabe à l'autre (demi-tons)
	}

## Une âme commence une réplique écrite à `cps` caractères par seconde. `who` : son personnage (`SpiritView.character_id`) ;
## s'il est vide, la voix vient du dossier (fantôme de dossier) ou de la graine de l'âme.
func voice_begin(text: String, cps: float, who: String = "", soul_seed: int = 0, dossier: int = -1) -> void:
	_voice_text = text
	_voice_pos = 0
	_voice_due = 0
	_voice_want = false
	_voice_word = false
	_voice_fresh = true
	_voice_depth = 0
	_voice_hold = 0
	_voice_live = voices_on and cps <= VOICE_MAX_CPS and not text.is_empty()
	if not _voice_live:
		return
	var key := who if who != "" else ("dossier%d" % dossier if dossier >= 0 else "ame%d" % soul_seed)
	if String(_voice.get("key", "")) != key:
		_voice = voice_profile(key)
	_voice_yap = dossier in VOICE_YAP_DOSSIERS

## La bulle se ferme : l'âme se tait.
func voice_end() -> void:
	_voice_live = false

## L'écriture a atteint le caractère `shown` : l'âme dit au plus une syllabe. Renvoie true si elle vient d'en dire une.
func voice_type(shown: int) -> bool:
	var from := _voice_pos
	_voice_pos = clampi(shown, from, _voice_text.length())
	if not _voice_live:
		return false
	var mute := not voices_on or get_tree().paused or _voice_pos - from > VOICE_JUMP
	var now := Time.get_ticks_msec()
	var spoke := false
	for i in range(from, _voice_pos):
		var c := _voice_text[i]
		if c == "(":
			_voice_depth += 1
			_voice_word = false
		elif c == ")":
			_voice_depth = maxi(_voice_depth - 1, 0)
			_voice_word = false
		elif _voice_depth > 0:
			pass   # didascalie : elle s'écrit, l'âme ne la dit pas
		elif _voice_letter(c):
			if not _voice_word:
				_voice_word = true
				_voice_want = true   # un mot commence par une syllabe
			_voice_due += 1
			if _voice_due >= int(_voice["step"]):
				_voice_want = true
			if _voice_want and not spoke and not mute and now >= _voice_hold and _voice_say(i, now):
				spoke = true
				_voice_want = false
				_voice_due = 0
				_voice_fresh = false
		else:
			_voice_word = false
			if c in ".!?…":
				_voice_hold = now + 150   # respiration en fin de phrase
				_voice_fresh = true
			elif c in ",;:—–":
				_voice_hold = now + 90
	return spoke

func _voice_letter(c: String) -> bool:
	return c.to_lower() != c.to_upper() or (c >= "0" and c <= "9")

## Ce qui reste à dire avant la prochaine ponctuation, à partir du caractère `i` : [nombre de lettres, signe].
## Au-delà de `cap` lettres on s'arrête (signe vide) ; la fin du texte vaut une fin de phrase.
func _voice_ahead(i: int, cap: int) -> Array:
	var left := 0
	var depth := 0
	for j in range(i, _voice_text.length()):
		var c := _voice_text[j]
		if c == "(":
			depth += 1
		elif c == ")":
			depth = maxi(depth - 1, 0)
		elif depth > 0:
			continue
		elif c in ",;:.!?…":
			return [left, c]
		elif _voice_letter(c):
			left += 1
			if left > cap:
				return [left, ""]
	return [left, "."]

func _voice_say(i: int, now: int) -> bool:
	if _voice_yap:
		# le chien ne parle pas : un petit jappement doux au début de chaque phrase
		if not _voice_fresh or float(now - int(_last_play.get("voix_ouaf", -100000))) < float(MIN_GAP_BY["voix_ouaf"]) * 1000.0:
			return false
		var asks := String(_voice_ahead(i, 12)[1]) == "?"
		return _voice_play(_voice_players[_voice_players.size() - 1], _voice_yaps[1 if asks else 0], "voix_ouaf",
			randf_range(0.97, 1.03), 1.0, now, i, 0.0)
	if float(now - int(_last_play.get("voix", -100000))) < maxf(float(_voice["gap"]), float(MIN_GAP_BY["voix"])) * 1000.0:
		return false
	# la voyelle suit le texte : la première des lettres qui viennent
	var vow := -1
	for j in range(i, mini(i + 3, _voice_text.length())):
		var lc := _voice_text[j].to_lower()
		if VOICE_LETTERS.has(lc):
			vow = int(VOICE_LETTERS[lc])
			break
	if vow < 0:
		vow = randi() % VOICE_VOWELS.size()
	# mélodie : légères variations, un peu plus haut en début de phrase, petite chute sur la dernière syllabe
	# (la voix monte pour une question et reste en l'air avant une virgule)
	var step := int(_voice["step"])
	var ahead := _voice_ahead(i, 2 * step + 2)
	var left := int(ahead[0])
	var bend := 0.8 if _voice_fresh else 0.0   # en demi-tons
	if left <= 2 * step + 2:
		var k := 1.0 if left <= step + 1 else 0.4
		match String(ahead[1]):
			"?":
				bend += 2.4 * k
			",", ";", ":":
				bend += 0.9 * k
			"!":
				bend -= 1.2 * k
			_:
				bend -= 2.2 * k
	var semis := bend + (randf() - randf()) * float(_voice["melody"])
	_voice_next = (_voice_next + 1) % int(MAX_VOICES_BY["voix"])
	var bank: Array = _voice_bank[int(_voice["reg"])]
	return _voice_play(_voice_players[_voice_next], bank[vow] as AudioStream, "voix",
		clampf(float(_voice["pitch"]) * pow(2.0, semis / 12.0), 0.72, 1.35), randf_range(-1.5, 0.5), now, i, bend)

func _voice_play(player: AudioStreamPlayer, stream: AudioStream, key: String, pitch: float, gain_db: float, now: int,
		at: int, bend: float) -> bool:
	if stream == null:
		return false
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = VOICE_DB + gain_db + _duck_db * 1.5   # un écran plein est ouvert : l'âme parle derrière la feuille
	player.play()
	_last_play[key] = now
	voice_count += 1
	voice_last = {"key": key, "stream": stream.resource_path.get_file().get_basename(), "pitch": pitch,
		"db": player.volume_db, "at": at, "bend": bend, "ms": now}
	return true
