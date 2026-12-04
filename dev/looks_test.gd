extends Node
## Dessine toutes les icônes et toutes les silhouettes pour faire remonter les erreurs de triangulation (headless).

func _ready() -> void:
	Sketch.detail = 2
	var ids: Array = range(ItemsData.ITEMS.size())
	for d: Dictionary in DossiersData.DOSSIERS:
		ids.append(int(d["id"]))
	var n := 0
	for id in ids:
		for variant in 3:
			var v := ItemView.new()
			v.item_id = id
			v.broken = variant == 1
			v.set("special", variant == 2)
			add_child(v)
			n += 1
	var sp := 0
	for body in SpiritView.BODY_COUNT:
		for eyes in SpiritView.EYE_COUNT:
			for acc in SpiritView.ACCESSORY_COUNT:
				var s := SpiritView.new()
				s.setup((body + eyes + acc) % 4, body, eyes, acc, float(body * 31 + eyes * 7 + acc))
				s.special = (acc % 3 == 0)
				s.happy = (eyes % 2 == 0)
				s.patience = 1.0 if acc % 4 == 0 else 0.3
				add_child(s)
				sp += 1
	for f in 4:
		await get_tree().process_frame
	print("icônes dessinées: ", n, " | silhouettes: ", sp)
	get_tree().quit()
