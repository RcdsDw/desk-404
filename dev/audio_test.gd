extends Node
## Vérifie que tous les sons se chargent et que l'API Audio tient (outil de dev).

func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Audio.settings_path = "user://test_settings.cfg"   # les volumes réglés ici ne touchent pas aux vrais réglages
	Game.from_dict({})
	var missing: Array = []
	for n: String in Audio.SFX_NAMES:
		if not Audio._sfx.has(n):
			missing.append(n)
	for r in Audio.VOICE_REG.size():
		for v in Audio.VOICE_VOWELS.size():
			if (Audio._voice_bank[r] as Array)[v] == null:
				missing.append("voix_%s_%s" % [Audio.VOICE_REG[r], Audio.VOICE_VOWELS[v]])
	for i in Audio._voice_yaps.size():
		if Audio._voice_yaps[i] == null:
			missing.append("voix_ouaf%d" % (i + 1))
	print("sons chargés : ", Audio._sfx.size(), " effets, ", Audio.VOICE_REG.size() * Audio.VOICE_VOWELS.size(), " syllabes, ",
		Audio._voice_yaps.size(), " jappements | manquants : ", missing)
	var names := ["stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal", "piece",
		"type", "type_space", "type_return", "whoosh", "hover"]
	for n in names:
		Audio.sfx(n)
	# voix des fantômes : une réplique dite d'un bout à l'autre, deux caractères par image
	var line := "Bonjour, je cherche un objet rond."
	Audio.voices_on = true
	Audio.voice_begin(line, 42.0, "ame1")
	var before := Audio.voice_count
	for i in range(2, line.length() + 2, 2):
		Audio.voice_type(i)
		await get_tree().process_frame
		await get_tree().process_frame
	print("voix : ", Audio.voice_count - before, " syllabes pour ", line.length(), " caractères | dernière : ", Audio.voice_last)
	for i in 30:
		Audio.sfx("type")
		await get_tree().process_frame
	Audio.start_music()
	# le cycle s'entend : pleine nuit pendant l'attente (pas de décor ici : la valeur posée reste), les grillons montent
	var night0 := Background.night_k
	var phase0 := Background.phase
	Background.night_k = 1.0
	Audio.duck(true)
	await get_tree().create_timer(1.0).timeout
	Audio.duck(false)
	Audio.set_volume("music", 0.3)
	print("volume music: ", Audio.get_volume("music"), " | sfx: ", Audio.get_volume("sfx"))
	var cyc_fails := 0
	var crick: AudioStreamPlayer = Audio._cycle_players[0]
	print("grillons, la nuit : son %s, bus %s, force %.2f, %.1f dB" % [crick.stream != null, crick.bus, Audio._cycle_k[0], crick.volume_db])
	if crick.stream == null or crick.bus != "Ambience" or Audio._cycle_k[0] < 0.3:
		cyc_fails += 1
	# puis l'aube (une phase du cycle où le décor est tout à l'aube) : les oiseaux montent, les grillons s'en vont
	Background.night_k = 0.0
	for k in 1000:
		Background.phase = k / 1000.0
		if Audio.dawn_part() >= 0.99:
			break
	var crick_k: float = Audio._cycle_k[0]
	await get_tree().create_timer(1.0).timeout
	var bird: AudioStreamPlayer = Audio._cycle_players[1]
	print("oiseaux, à l'aube (phase %.3f) : son %s, bus %s, force %.2f, %.1f dB | grillons : force %.2f" % [Background.phase,
		bird.stream != null, bird.bus, Audio._cycle_k[1], bird.volume_db, Audio._cycle_k[0]])
	if bird.stream == null or bird.bus != "Ambience" or Audio._cycle_k[1] < 0.3 or Audio._cycle_k[0] >= crick_k:
		cyc_fails += 1
	Background.night_k = night0
	Background.phase = phase0
	var t := Typewriter.new()
	t.start("Le Bureau", 0.0, 50.0)
	var frames := 0
	while not t.done and frames < 200:
		t.tick(0.016)
		frames += 1
	print("typewriter: '", t.shown_text(), "' en ", frames, " images, done=", t.done)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Audio.settings_path))
	var fails := missing.size() + (0 if Audio.voice_count > before else 1) + (0 if t.done else 1) + cyc_fails
	print("PROBLÈMES: ", fails)
	get_tree().quit(1 if fails > 0 else 0)
