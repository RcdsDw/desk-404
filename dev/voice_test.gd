extends Node
## Voix des fantômes (headless) : la voix suit l'écriture de la bulle (rien sur les espaces ni dans les didascalies,
## respiration après la ponctuation, chute en fin de phrase), se tait quand il faut (texte réécrit d'un trait, texte sauté
## d'un clic, bulle fermée, pause, réglage coupé), chaque âme garde la sienne, Barnabé jappe, le réglage est persistant.
## Lancer : godot --headless --audio-driver Dummy --path . res://dev/voice_test.tscn

const LINE := "Bonjour, je cherche quelque chose de rond. Tu l'as vu passer ? Il brillait, autrefois."
const STAGE := "(Il renifle le comptoir, puis la lampe.)"

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _letter(c: String) -> bool:
	return c.to_lower() != c.to_upper() or (c >= "0" and c <= "9")


func _letters(text: String) -> int:
	var n := 0
	for c in text:
		if _letter(c):
			n += 1
	return n


## Écrit `text` image par image, comme la bulle du guichet. Renvoie [sons entendus, date (ms) d'apparition de chaque caractère].
func _speak(text: String, cps: float, who: String, dossier: int = -1) -> Array:
	var typer := Typewriter.new()
	typer.silent = true
	typer.start(text, 0.05, cps, false)
	Audio.voice_begin(text, cps, who, 4242, dossier)
	var heard: Array = []
	var seen := PackedInt64Array()
	seen.resize(text.length())
	while not typer.done:
		await get_tree().process_frame
		var before := typer.shown
		if typer.tick(get_process_delta_time()):
			var ms := Time.get_ticks_msec()
			for i in range(before, typer.shown):
				seen[i] = ms
			if Audio.voice_type(typer.shown):
				heard.append(Audio.voice_last.duplicate())
	return [heard, seen]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # le test continue pendant la pause qu'il déclenche
	SaveManager.save_path = "user://test_save.json"
	Audio.settings_path = "user://test_settings.cfg"   # ne touche pas aux vrais réglages
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Audio.settings_path))
	Audio.voices_on = true
	Game.from_dict({})
	await get_tree().process_frame
	var save: Node = SaveManager
	save.set_process(false)

	await _bank()
	await _profiles()
	await _rhythm()
	await _silences()
	await _dog()
	await _setting()
	await _counter()

	print("PROBLÈMES: ", _fails)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Audio.settings_path))
	save.delete_save()
	get_tree().quit(1 if _fails > 0 else 0)


# 1) les sons sont là
func _bank() -> void:
	var missing: Array = []
	for r in Audio.VOICE_REG.size():
		for v in Audio.VOICE_VOWELS.size():
			if (Audio._voice_bank[r] as Array)[v] == null:
				missing.append("voix_%s_%s" % [Audio.VOICE_REG[r], Audio.VOICE_VOWELS[v]])
	for i in Audio._voice_yaps.size():
		if Audio._voice_yaps[i] == null:
			missing.append("voix_ouaf%d" % (i + 1))
	_check("15 syllabes et 2 jappements chargés", missing.is_empty() and Audio._voice_bank.size() == 3 and Audio._voice_yaps.size() == 2, str(missing))
	var lecteurs := 0
	for p: AudioStreamPlayer in Audio._voice_players:
		if p.bus == "Voices":   # leur propre bus, réglé par le curseur « Voix des fantômes »
			lecteurs += 1
	_check("lecteurs de voix sur le bus Voices (2 syllabes + 1 jappement)", lecteurs == 3 and Audio._voice_players.size() == 3 and AudioServer.get_bus_index("Voices") != -1, "lecteurs=%d" % Audio._voice_players.size())
	_check("anti-empilement déclaré (MIN_GAP_BY, MAX_VOICES_BY)", Audio.MIN_GAP_BY.has("voix") and Audio.MIN_GAP_BY.has("voix_ouaf")
			and int(Audio.MAX_VOICES_BY["voix"]) == 2 and int(Audio.MAX_VOICES_BY["voix_ouaf"]) == 1)
	await get_tree().process_frame


# 2) chaque âme a sa voix : grave et lente pour les grandes, aiguë et vive pour les petites
func _profiles() -> void:
	var a: Dictionary = Audio.voice_profile("ame123")
	var b: Dictionary = Audio.voice_profile("ame123")
	_check("même âme, même voix", a == b, str(a))
	var regs := {}
	var lo := 1e9
	var hi := 0.0
	var pmin := 1e9
	var pmax := 0.0
	var mono := true
	for i in 400:
		var v: Dictionary = Audio.voice_profile("ame%d" % (i * 7919 + 13))
		regs[int(v["reg"])] = true
		lo = minf(lo, float(v["hz"]))
		hi = maxf(hi, float(v["hz"]))
		pmin = minf(pmin, float(v["pitch"]))
		pmax = maxf(pmax, float(v["pitch"]))
		if not is_equal_approx(float(v["gap"]), lerpf(float(Audio.MIN_GAP_BY["voix"]), 0.09, float(v["big"]))) or int(v["step"]) != (2 if float(v["big"]) < 0.5 else 3):
			mono = false
	_check("400 graines : les trois registres servent", regs.size() == 3, str(regs.keys()))
	_check("hauteurs entre 135 et 405 Hz", lo >= 135.0 and hi <= 405.0, "%.0f à %.0f Hz" % [lo, hi])
	_check("lecture proche de la vitesse normale (0,8 à 1,25)", pmin >= 0.8 and pmax <= 1.25, "%.2f à %.2f" % [pmin, pmax])
	_check("grande âme : syllabes plus espacées", mono)
	# personnages dessinés : la taille de la silhouette fixe la voix
	if Audio._voice_size("ours") < 0.0 or Audio._voice_size("souris") < 0.0:
		print("note   SpiritRoster absent ou sans « ours » / « souris » : voix tirées de la graine seulement")
	else:
		var ours: Dictionary = Audio.voice_profile("ours")
		var souris: Dictionary = Audio.voice_profile("souris")
		_check("l'ours parle plus grave que la souris", float(ours["hz"]) < float(souris["hz"]) - 100.0 and int(ours["reg"]) == 0 and int(souris["reg"]) == 2,
				"ours %.0f Hz (registre %s) | souris %.0f Hz (registre %s)" % [float(ours["hz"]), Audio.VOICE_REG[int(ours["reg"])], float(souris["hz"]), Audio.VOICE_REG[int(souris["reg"])]])
		_check("l'ours parle plus lentement que la souris", float(ours["gap"]) > float(souris["gap"]) and int(ours["step"]) == 3 and int(souris["step"]) == 2)
		var souls: Dictionary = Audio._voice_roster
		var count := [0, 0, 0]
		var ordered := true
		for id: String in souls.keys():
			var v: Dictionary = Audio.voice_profile(id)
			count[int(v["reg"])] += 1
			for other: String in souls.keys():
				var w: Dictionary = Audio.voice_profile(other)
				if float(v["big"]) > float(w["big"]) + 0.2 and float(v["hz"]) >= float(w["hz"]):
					ordered = false
		_check("personnages : plus la silhouette est grande, plus la voix est grave", ordered)
		_check("personnages : les trois registres servent", count[0] > 0 and count[1] > 0 and count[2] > 0,
				"%d personnages : %d grandes, %d moyennes, %d petites voix" % [souls.size(), count[0], count[1], count[2]])
	await get_tree().process_frame


# 3) la voix suit l'écriture
func _rhythm() -> void:
	for who: String in ["ours", "ame77", "souris"]:
		var v: Dictionary = Audio.voice_profile(who)
		var res: Array = await _speak(LINE, 42.0, who)
		var heard: Array = res[0]
		var seen: PackedInt64Array = res[1]
		var n := heard.size()
		var letters := _letters(LINE)
		_check("%s : elle babille pendant l'écriture" % who, float(n) >= letters / 8.0 and float(n) <= letters / 2.0,
				"%d syllabes pour %d lettres (1 pour %.1f), registre %s, %.0f Hz" % [n, letters, float(letters) / maxf(n, 1.0), Audio.VOICE_REG[int(v["reg"])], float(v["hz"])])
		var bad_at := ""
		var bad_vowel := ""
		var gap_min := 100000
		var p_lo := 9.0
		var p_hi := 0.0
		for k in n:
			var h: Dictionary = heard[k]
			var at := int(h["at"])
			if not _letter(LINE[at]):
				bad_at += "« %s » " % LINE[at]
			var want := ""
			for j in range(at, mini(at + 3, LINE.length())):
				if Audio.VOICE_LETTERS.has(LINE[j].to_lower()):
					want = Audio.VOICE_VOWELS[int(Audio.VOICE_LETTERS[LINE[j].to_lower()])]
					break
			if want != "" and not String(h["stream"]).ends_with("_" + want):
				bad_vowel += "%s≠%s " % [h["stream"], want]
			if not String(h["stream"]).begins_with("voix_%s_" % Audio.VOICE_REG[int(v["reg"])]):
				bad_vowel += "%s " % h["stream"]
			if k > 0:
				gap_min = mini(gap_min, int(h["ms"]) - int((heard[k - 1] as Dictionary)["ms"]))
			p_lo = minf(p_lo, float(h["pitch"]) / float(v["pitch"]))
			p_hi = maxf(p_hi, float(h["pitch"]) / float(v["pitch"]))
		_check("%s : rien sur les espaces ni la ponctuation" % who, bad_at == "", bad_at)
		_check("%s : la voyelle suit le texte, dans son registre" % who, bad_vowel == "", bad_vowel)
		_check("%s : jamais deux syllabes trop rapprochées" % who, gap_min >= int(float(v["gap"]) * 1000.0) - 1, "écart min %d ms (voix : %d ms)" % [gap_min, int(float(v["gap"]) * 1000.0)])
		_check("%s : légères variations de hauteur" % who, p_lo < 0.99 and p_hi > 1.01 and p_lo >= 0.72 and p_hi <= 1.4, "×%.2f à ×%.2f" % [p_lo, p_hi])
		# respiration et mélodie, signe par signe
		var breath := ""
		var melody := ""
		for p in LINE.length():
			var mark := LINE[p]
			if not (mark in ",.?"):
				continue
			var prev: Dictionary = {}
			var next: Dictionary = {}
			for h: Dictionary in heard:
				if int(h["at"]) < p:
					prev = h
				elif next.is_empty():
					next = h
			var need := 90 if mark == "," else 150
			if not next.is_empty() and int(next["ms"]) - int(seen[p]) < need - 2:
				breath += "« %s » %d ms " % [mark, int(next["ms"]) - int(seen[p])]
			if not prev.is_empty() and p - int(prev["at"]) <= int(v["step"]) + 1:
				var bend := float(prev["bend"])
				if (mark == "." and bend >= 0.0) or (mark == "?" and bend <= 0.0):
					melody += "« %s » %+.1f " % [mark, bend]
		_check("%s : respiration après la ponctuation" % who, breath == "", breath)
		_check("%s : chute en fin de phrase, montée sur la question" % who, melody == "", melody)
	# la dernière syllabe d'une phrase tombe toujours
	var res2: Array = await _speak("Voilà. Merci.", 42.0, "ame77")
	var falls := true
	for h: Dictionary in res2[0]:
		if float(h["bend"]) >= 0.8:
			falls = false
	_check("phrases courtes : la voix ne monte pas", falls and (res2[0] as Array).size() >= 2, "%d syllabes" % (res2[0] as Array).size())


# 4) elle se tait quand il faut
func _silences() -> void:
	var c0 := Audio.voice_count
	await _speak(LINE, 90.0, "ame77")
	_check("texte réécrit d'un trait (90 car./s) : silence", Audio.voice_count == c0, "sons=%d" % (Audio.voice_count - c0))
	Audio.voice_begin(LINE, 42.0, "ame77")
	var said := Audio.voice_type(LINE.length())
	_check("texte arrivé d'un bloc : silence", not said and Audio.voice_count == c0)
	await _speak(STAGE, 42.0, "ame77")
	_check("didascalie entre parenthèses : silence", Audio.voice_count == c0, "sons=%d" % (Audio.voice_count - c0))
	var res: Array = await _speak("Merci ! (Il court. Il ne se retourne pas.)", 42.0, "ame77")
	var inside := false
	for h: Dictionary in res[0]:
		if int(h["at"]) > 7:
			inside = true
	_check("réplique puis didascalie : seule la réplique est dite", (res[0] as Array).size() >= 1 and not inside, "%d syllabe(s)" % (res[0] as Array).size())
	# bulle fermée en cours de phrase
	c0 = Audio.voice_count
	Audio.voice_begin(LINE, 42.0, "ame77")
	Audio.voice_type(1)
	var c1 := Audio.voice_count
	Audio.voice_end()
	await _wait(0.2)
	_check("bulle fermée : plus un son", not Audio.voice_type(8) and not Audio.voice_type(12) and Audio.voice_count == c1 and c1 == c0 + 1)
	# pause
	Audio.voice_begin(LINE, 42.0, "ame77")
	get_tree().paused = true
	await _wait(0.2)
	var in_pause := Audio.voice_type(3)
	get_tree().paused = false
	await _wait(0.2)
	var after_pause := Audio.voice_type(6)
	_check("pause : silence, puis la voix reprend", not in_pause and after_pause and Audio.voice_count == c1 + 1)
	# jamais plus de deux syllabes à la fois
	var most := 0
	var typer := Typewriter.new()
	typer.silent = true
	typer.start(LINE, 0.0, 60.0, false)
	Audio.voice_begin(LINE, 60.0, "souris")
	while not typer.done:
		await get_tree().process_frame
		if typer.tick(get_process_delta_time()):
			Audio.voice_type(typer.shown)
		var playing := 0
		for p: AudioStreamPlayer in Audio._voice_players:
			if p.playing:
				playing += 1
		most = maxi(most, playing)
	_check("jamais plus de deux syllabes à la fois", most <= 2, "max=%d" % most)


# 5) Barnabé (dossier 102) : un chien, il jappe
func _dog() -> void:
	await _wait(0.5)
	var res: Array = await _speak("Ouaf. (Il s'assoit devant le guichet.)", 42.0, "", 102)
	var heard: Array = res[0]
	_check("Barnabé : un seul jappement pour « Ouaf. », rien pour la didascalie", heard.size() == 1 and String((heard[0] as Dictionary)["stream"]) == "voix_ouaf1"
			and String((heard[0] as Dictionary)["key"]) == "voix_ouaf", str(heard))
	await _wait(0.5)
	res = await _speak("Ouaf ? (Il penche la tête.)", 42.0, "", 102)
	heard = res[0]
	_check("Barnabé : « Ouaf ? » reste en l'air", heard.size() == 1 and String((heard[0] as Dictionary)["stream"]) == "voix_ouaf2", str(heard))
	await _wait(0.5)
	res = await _speak(STAGE, 42.0, "", 102)
	_check("Barnabé : didascalie seule, silence", (res[0] as Array).is_empty())
	await _wait(0.5)
	res = await _speak("Je la gardais entre les dents, ronde et jaune, devant les portes de la gare. Mouillée, oui. De pluie, non.", 42.0, "", 102)
	heard = res[0]
	var only_yaps := true
	var gap_min := 100000
	for k in heard.size():
		if String((heard[k] as Dictionary)["key"]) != "voix_ouaf":
			only_yaps = false
		if k > 0:
			gap_min = mini(gap_min, int((heard[k] as Dictionary)["ms"]) - int((heard[k - 1] as Dictionary)["ms"]))
	_check("Barnabé : un jappement par phrase, jamais de babil", only_yaps and heard.size() >= 2 and heard.size() <= 3 and gap_min >= 400, "%d jappements, écart min %d ms" % [heard.size(), gap_min])
	var other: Array = await _speak("Ouaf.", 42.0, "", 101)
	_check("les autres dossiers parlent", (other[0] as Array).size() >= 1 and String(((other[0] as Array)[0] as Dictionary)["key"]) == "voix")


# 6) réglage « Voix des fantômes » : activé par défaut, respecté, persistant
func _setting() -> void:
	Audio.voices_on = false
	Audio._load_settings()   # pas de fichier : la valeur en mémoire ne bouge pas, mais une clé absente vaut « activé »
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", 0.8)
	cfg.save(Audio.settings_path)
	Audio._load_settings()
	_check("activé par défaut", Audio.voices_on)
	Audio.set_voices(false)
	var c0 := Audio.voice_count
	await _speak(LINE, 42.0, "ame77")
	_check("réglage coupé : silence", Audio.voice_count == c0, "sons=%d" % (Audio.voice_count - c0))
	Audio.voices_on = true
	Audio._load_settings()
	_check("réglage persistant (écriture puis relecture)", not Audio.voices_on)
	var view := OptionsView.new()
	add_child(view)
	# la voix est un curseur (comme les volumes) : listé au clavier, sans chevauchement, sous le titre « Partie »
	var vi := -1
	for i in OptionsView.SLIDERS.size():
		if String(OptionsView.SLIDERS[i][0]) == "voices":
			vi = i
	var listed := false
	var overlap := ""
	var list: Array = view._kb_list()
	for a in list.size():
		if String(list[a][0]) == "slider:%d" % vi:
			listed = true
		for b in range(a + 1, list.size()):
			if (list[a][1] as Rect2).intersects(list[b][1] as Rect2):
				overlap += "%s/%s " % [list[a][0], list[b][0]]
	_check("Réglages : curseur des voix accessible au clavier, sans chevauchement", vi >= 0 and listed and overlap == "", overlap)
	_check("Réglages : les curseurs tiennent au-dessus du titre « Partie »", view._slider_rect(OptionsView.SLIDERS.size() - 1).end.y <= 258.0 - 26.0,
			"fin y %d" % int(view._slider_rect(OptionsView.SLIDERS.size() - 1).end.y))
	view._set_from_x(vi, view._slider_rect(vi).end.x)
	_check("Réglages : curseur au bout, les voix reviennent", Audio.voices_on and is_equal_approx(Audio.get_volume("voices"), 1.0))
	view._set_from_x(vi, view._slider_rect(vi).position.x - 4.0)
	_check("Réglages : curseur à 0, les voix se taisent", not Audio.voices_on)
	view._set_from_x(vi, view._slider_rect(vi).get_center().x)
	Audio.voices_on = false
	Audio._load_settings()
	_check("Réglages : le choix est enregistré", Audio.voices_on and absf(Audio.get_volume("voices") - 0.5) < 0.02, "%.2f" % Audio.get_volume("voices"))
	# ancienne sauvegarde de réglages : l'interrupteur « voix : non » devient un curseur à 0
	var old := ConfigFile.new()
	old.set_value("audio", "voices", false)
	old.save(Audio.settings_path)
	Audio._load_settings()
	_check("ancien réglage « voix coupées » : curseur à 0", not Audio.voices_on and Audio.get_volume("voices") == 0.0)
	Audio.set_voices(true)
	view.queue_free()
	await _speak(LINE, 42.0, "ame77")
	_check("réglage rallumé : la voix revient", Audio.voice_count > c0)


# 7) au guichet : la bulle parle
func _counter() -> void:
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas d'introduction
	Game.souls_served = 5                       # pas le long accueil de la toute première âme
	Game.invalidate()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE   # comme en jeu : la scène s'arrête pendant la pause (le test, lui, continue)
	add_child(main)
	var counter: Counter = main._counter
	await _wait(5.0)   # l'âme entre, salue ; sa réplique d'arrivée s'efface
	_check("une âme attend au guichet", counter.state == Counter.State.WAITING, "état=%d" % counter.state)
	counter._mutter_t = 999.0
	counter._temp_t = 0.0
	counter._wait_time = 0.0
	# une réplique : la voix suit, puis se tait
	var c0 := Audio.voice_count
	counter._say(LINE)
	_check("la bulle s'écrit sans bruit de machine", counter._bubble_typer.silent)
	while not counter._bubble_typer.done:
		await get_tree().process_frame
	var n := Audio.voice_count - c0
	_check("guichet : la voix suit l'écriture de la bulle", float(n) >= _letters(LINE) / 8.0 and float(n) <= _letters(LINE) / 2.0, "%d syllabes" % n)
	var who: Variant = counter.spirit.get("character_id")
	var key := String(Audio._voice.get("key", ""))
	if who is String and who != "":
		_check("guichet : la voix est celle du personnage", key == String(who), "%s (%.0f Hz)" % [key, float(Audio._voice["hz"])])
	else:
		_check("guichet : la voix vient de la graine de l'âme", key == "ame%d" % counter._clue_sd, key)
	c0 = Audio.voice_count
	await _wait(0.4)
	_check("guichet : phrase finie, silence", Audio.voice_count == c0)
	# texte sauté d'un clic
	counter._say(LINE)
	await _wait(0.5)
	counter._bubble_typer.finish()
	c0 = Audio.voice_count
	await _wait(0.5)
	_check("guichet : texte sauté d'un clic, silence", Audio.voice_count == c0 and c0 > 0, "sons après le clic=%d" % (Audio.voice_count - c0))
	# l'indice qui reprend sa place (90 car./s)
	counter._say(LINE, 90.0)
	await _wait(1.2)
	_check("guichet : texte réécrit d'un trait, silence", Audio.voice_count == c0 and counter._bubble_typer.done)
	# bulle fermée
	counter._say(LINE)
	await _wait(0.3)
	counter._hide_bubble()
	var c1 := Audio.voice_count
	await _wait(0.6)
	_check("guichet : bulle fermée, silence", Audio.voice_count == c1)
	# pause
	counter._wait_time = 0.0
	counter._say(LINE)
	await _wait(0.4)
	get_tree().paused = true
	c1 = Audio.voice_count
	var shown := counter._bubble_typer.shown
	await _wait(0.6)
	_check("guichet : rien ne joue pendant la pause", Audio.voice_count == c1 and counter._bubble_typer.shown == shown)
	get_tree().paused = false
	await _wait(0.6)
	_check("guichet : la voix reprend après la pause", Audio.voice_count > c1)
	while not counter._bubble_typer.done:
		await get_tree().process_frame
	# réglage coupé
	Audio.set_voices(false)
	c1 = Audio.voice_count
	counter._say(LINE)
	while not counter._bubble_typer.done:
		await get_tree().process_frame
	_check("guichet : réglage coupé, silence", Audio.voice_count == c1)
	Audio.set_voices(true)
	# un écran plein est ouvert : la voix passe derrière
	counter._wait_time = 0.0
	Audio._duck_db = -4.0
	counter._say("Voilà.")
	while not counter._bubble_typer.done:
		await get_tree().process_frame
	_check("écran plein ouvert : la voix baisse", float(Audio.voice_last["db"]) <= Audio.VOICE_DB - 5.4, "%.1f dB" % float(Audio.voice_last["db"]))
	Audio._duck_db = 0.0
	# Barnabé au guichet
	await _wait(0.5)
	var old := counter.dossier_id
	counter.dossier_id = 102
	c1 = Audio.voice_count
	counter._say("Ouaf. (Il cherche quelqu'un des yeux.)")
	while not counter._bubble_typer.done:
		await get_tree().process_frame
	_check("guichet : Barnabé jappe une fois", Audio.voice_count == c1 + 1 and String(Audio.voice_last["key"]) == "voix_ouaf", "sons=%d" % (Audio.voice_count - c1))
	counter.dossier_id = old
	main.queue_free()
	await _wait(0.3)
