extends Node
func _ready() -> void:
	for i in 14:
		var d := SoulsLore.generate(i % 4, [0, 2, 4, 6][i % 4] + (i / 4) % 2, 1000 + i * 31)
		print("%s, %d ans, %s | %s | « %s » | %s | %s" % [d["name"], d["age"], d["job"], d["death"], d["last_words"], d["item_line"], d["serve_line"]])
	get_tree().quit()
