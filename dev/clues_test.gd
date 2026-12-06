extends Node
## Vérifie les indices des fantômes : toutes les tables existent, assez de variantes, le nom de l'objet n'est jamais
## cité, aucune phrase n'est partagée entre deux objets (outil de dev, headless, ne touche à aucune sauvegarde).

const MIN_L1 := 6
const MIN_L2 := 5


func _ready() -> void:
	var problems := 0
	var seen := {}
	var ids: Array = range(ItemsData.ITEMS.size())
	ids.append_array(range(100, 115))
	for id in ids:
		var name_words := _name_words(id)
		for level in [1, 2]:
			var table: Dictionary = ClueData.L1 if level == 1 else ClueData.L2
			if not table.has(id):
				print("objet %d : table L%d absente" % [id, level])
				problems += 1
				continue
			var lines: Array = table[id]
			if lines.size() < (MIN_L1 if level == 1 else MIN_L2):
				print("objet %d : seulement %d variantes en L%d" % [id, lines.size(), level])
				problems += 1
			for line in lines:
				var s := String(line)
				if s.strip_edges() == "" or s.length() > 230:
					print("objet %d L%d : texte vide ou trop long (%d)" % [id, level, s.length()])
					problems += 1
				var low := s.to_lower()
				for w in name_words:
					# Le dossier 114 cite volontairement la phrase du Directeur (« Sa lampe est à vous »).
					if id == 114 and w == "lampe":
						continue
					if low.contains(w):
						print("objet %d L%d cite son nom « %s » : %s" % [id, level, w, s])
						problems += 1
				if seen.has(s) and seen[s] != id:
					print("phrase partagée entre %d et %d : %s" % [seen[s], id, s])
					problems += 1
				seen[s] = id
	print("objets contrôlés: %d | phrases: %d" % [ids.size(), seen.size()])
	print("PROBLÈMES: ", problems)
	get_tree().quit()


## Mots du nom de l'objet qui ne doivent pas apparaître dans ses indices (mots de plus de 4 lettres, hors articles).
func _name_words(id: int) -> Array:
	var raw := ""
	if id < ItemsData.ITEMS.size():
		raw = String(ItemsData.ITEMS[id]["name"])
	else:
		var d := DossiersData.by_id(id)
		raw = String(d.get("item_name", ""))
	# Seul le mot principal du nom est interdit (« montre », « épingle »…) : matières et usages restent permis.
	var out: Array = []
	for w in raw.to_lower().replace("'", " ").replace("-", " ").split(" "):
		if w.length() >= 5:
			out.append(w)
			break
	return out
