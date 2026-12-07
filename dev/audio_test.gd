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
	Audio.duck(true)
	await get_tree().create_timer(1.0).timeout
	Audio.duck(false)
	Audio.set_volume("music", 0.3)
	print("volume music: ", Audio.get_volume("music"), " | sfx: ", Audio.get_volume("sfx"))
	var t := Typewriter.new()
	t.start("Le Bureau", 0.0, 50.0)
	var frames := 0
	while not t.done and frames < 200:
		t.tick(0.016)
		frames += 1
	print("typewriter: '", t.shown_text(), "' en ", frames, " images, done=", t.done)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Audio.settings_path))
	var fails := missing.size() + (0 if Audio.voice_count > before else 1) + (0 if t.done else 1)
	print("PROBLÈMES: ", fails)
	get_tree().quit(1 if fails > 0 else 0)
