extends Node
## Autoload `Audio` : SFX, musique, ambiance, volumes persistés.

const SETTINGS_PATH := "user://settings.cfg"
const POOL_SIZE := 12
## Anti-empilement : délai minimal (s) entre deux départs du même son, et nombre max de voix simultanées par son.
const MIN_GAP := 0.045
const MIN_GAP_BY: Dictionary = {"type": 0.02, "type_space": 0.02, "type_return": 0.05, "hover": 0.08, "click": 0.06,
	"paper": 0.12, "stamp": 0.08, "belt_start": 0.2, "belt_stop": 0.2, "purr": 0.4, "buy": 0.05, "error": 0.15}
const MAX_VOICES := 3
const MAX_VOICES_BY: Dictionary = {"type": 4, "type1": 4, "type2": 4, "type3": 4, "hover": 1, "purr": 1, "error": 2,
	"paper": 2, "stamp": 2, "belt_start": 1, "belt_stop": 1}
## Hauteur aléatoire (± fraction) par son ; 0 = identique à chaque fois.
const SPREAD_BY: Dictionary = {"type": 0.03, "hover": 0.02, "click": 0.03, "error": 0.015, "ting": 0.02,
	"fusion": 0.015, "type_return": 0.015, "belt_start": 0.0, "belt_stop": 0.0}
const AMBIENCE_DB := -12.0
const SFX_NAMES: Array[String] = [
	"stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal", "piece",
	"type1", "type2", "type3", "type_space", "type_return", "whoosh", "hover",
	"pick", "grab", "belt_start", "belt_stop", "purr", "egg", "giggle", "coin", "squeak", "plop2",
]
const MUSIC_NAMES: Array[String] = ["music1", "music2", "music3"]
const CROSSFADE := 4.0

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
var _volumes: Dictionary = {"master": 0.8, "sfx": 0.8, "music": 0.6}
var _last_play: Dictionary = {}    # clé -> date (ms) du dernier départ
var _started: Dictionary = {}      # lecteur (instance id) -> date (ms) de départ
var _ambience_tween: Tween
var _bus_names: Dictionary = {"master": "Master", "sfx": "SFX", "music": "Music"}

func _ready() -> void:
	_ensure_bus("SFX")
	_ensure_bus("Music")
	_ensure_bus("Ambience", "Music")  # suit le curseur Musique et le ducking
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
		wav.loop_end = wav.data.size() >> 1  # mono 16 bits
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

func _process(delta: float) -> void:
	_belt_tick(delta)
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
	AudioServer.set_bus_mute(idx, v <= 0.0)
	var db: float = linear_to_db(maxf(v, 0.0001))
	if bus == "music":
		db += _duck_db
	AudioServer.set_bus_volume_db(idx, db)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for key: String in _volumes.keys():
		_volumes[key] = clampf(float(cfg.get_value("audio", key, _volumes[key])), 0.0, 1.0)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)  # conserve les autres sections
	for key: String in _volumes.keys():
		cfg.set_value("audio", key, _volumes[key])
	cfg.save(SETTINGS_PATH)
