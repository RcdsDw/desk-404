extends Node
## Dessine toutes les icônes et installe toutes les âmes pour faire remonter les erreurs de triangulation et les images
## absentes (headless).

func _ready() -> void:
	Sketch.detail = 2
	var ids: Array = range(ItemsData.ITEMS.size())
	for d: Dictionary in DossiersData.DOSSIERS:
		ids.append(int(d["id"]))
	# objets : chacun est une image (posé, brisé, agrandi pour l'Atelier). Image absente ou mal exportée : erreur.
	var art_bad := PackedStringArray()
	for id in ids:
		for f: Array in [["%03d.png", 256], ["%03d_b.png", 256], ["grand/%03d.png", 512]]:
			var path: String = ItemView.ART_DIR + String(f[0]) % id
			var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
			if tex == null:
				art_bad.append("%s (absente)" % path.trim_prefix(ItemView.ART_DIR))
			elif tex.get_width() != int(f[1]) or tex.get_height() != int(f[1]):
				art_bad.append("%s (%dx%d au lieu de %d)" % [path.trim_prefix(ItemView.ART_DIR), tex.get_width(), tex.get_height(), int(f[1])])
	if not art_bad.is_empty():
		push_error("looks_test : images d'objets à refaire avec dev/styles/v3_src/export_objets.py : %s" % ", ".join(art_bad))
	var n := 0
	for id in ids:
		for variant in 4:
			var v := ItemView.new()
			v.item_id = id
			v.broken = variant == 1
			v.set("special", variant == 2)
			v.large = variant == 3
			add_child(v)
			n += 1
	# âmes : chaque personnage du répertoire (dossiers compris), en attente (jauge), avec son « ? », puis content
	var sp := 0
	var sp_missing := PackedStringArray()
	for sid: String in SpiritRoster.SOULS:
		for variant in 3:
			var s := SpiritView.new()
			s.setup_soul(int(SpiritRoster.SOULS[sid]["emotion"]), int(SpiritRoster.SOULS[sid]["dossier"]), sp * 31 + 7, sid)
			s.ensure_loaded()
			s.story_mark = variant == 1
			s.happy = variant == 2
			s.patience = 1.0 if variant == 0 else 0.3
			add_child(s)
			if not s.has_image():
				sp_missing.append(sid)
			sp += 1
	for d: Dictionary in DossiersData.DOSSIERS:
		if not SpiritRoster.DOSSIERS.has(int(d["id"])):
			sp_missing.append("dossier %d (pas de dessin)" % int(d["id"]))
	if not sp_missing.is_empty():
		push_error("looks_test : images d'âmes absentes : %s" % ", ".join(sp_missing))
	# icônes de monnaie : chaque forme aux tailles de l'interface (16 à 40 px), nette puis en fondu avec liseré (gain flottant)
	var coin_sizes: Array[float] = [16.0, 17.0, 19.0, 22.0, 27.0, 40.0]
	var coins := DrawLayer.new(func(ci: CanvasItem) -> void:
		var x := 24.0
		for id: String in CurrencyIcons.IDS:
			for sz: float in coin_sizes:
				CurrencyIcons.draw(ci, id, Vector2(x, 30.0), sz)
				CurrencyIcons.draw(ci, id, Vector2(x, 80.0), sz, 0.6, 4.0)
				x += sz + 10.0
		CurrencyIcons.text(ci, "{ee} 12  {pn} 3  {tk} +1  {se} 2", Vector2(24.0, 130.0), 30, Sketch.INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, null, 0.0, 8))
	coins.size = Vector2(1280.0, 150.0)
	add_child(coins)
	for f in 4:
		await get_tree().process_frame
	print("icônes dessinées: ", n, " | âmes (3 états): ", sp," | icônes de monnaie: ", CurrencyIcons.IDS.size() * coin_sizes.size() * 2 + 4)
	get_tree().quit()
