extends Node
## Vérifie que tous les sons se chargent et que l'API Audio tient (outil de dev).

func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	var names := ["stamp", "pneu", "ting", "paper", "click", "buy", "error", "fusion", "reveal", "piece",
		"type", "type_space", "type_return", "whoosh", "hover"]
	for n in names:
		Audio.sfx(n)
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
	get_tree().quit()
