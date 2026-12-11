extends Node
## Teste l'onglet Améliorations, les curiosités (easter eggs), le chat de bureau et le rouage (headless, sauvegarde isolée).

func _key(code: int, unicode: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.unicode = unicode
	ev.pressed = true
	_main._eggs._unhandled_key_input(ev)


var _main: Node


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	Game.ee_lifetime = BigNum.from_float(1.0)   # pas de carte d'introduction (elle bloque la pause)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.3).timeout
	var ok := true

	# --- améliorations : apparition progressive
	_main._refresh_upgrades()
	var n0 := 0
	for r in _main._upgrade_rows:
		if r.visible:
			n0 += 1
	Game.ee_lifetime = BigNum.from_float(1.0e5)
	Game.ee = BigNum.from_float(5.0e4)
	_main._refresh_upgrades()
	var n1 := 0
	for r in _main._upgrade_rows:
		if r.visible:
			n1 += 1
	print("améliorations visibles: début=", n0, " → après 100K EE cumulés=", n1, " (sur ", _main._upgrade_rows.size(), ")")
	# plus de bulle « conseil » à la première amélioration abordable : les phrases d'aide ont été retirées (demande de l'utilisateur)
	print("aucune phrase d'aide à la première amélioration abordable: ", not ("tip_upgrades" in Game.events_fired))

	# --- achats et effets des nouvelles stats
	var before := Game.stat("reward_mult")
	print("achat tampon_double: ", Game.buy_equip("tampon_double"), " | récompense ×", snappedf(before, 0.01), " → ×", snappedf(Game.stat("reward_mult"), 0.01), " (attendu 1.06 : +6 % par niveau)")
	Game.buy_equip("formulaire")
	print("formulaire de réclamation: première erreur pardonnée=", Game.stat("forgive_first") > 0.0, " (attendu true)")
	Game.buy_equip("etiqueteuse")
	_main._counter._apply_labels()
	print("étiqueteuse: noms toujours visibles=", Game.stat("labels_always") > 0.0, " | label_on_hover sur un objet=", _main._counter.belt_items[0].get("label_on_hover"), " | étiquette sous l'objet=", _main._counter.belt_items[0].get("label_tape"), " (attendus : false, true)")
	var penalty_reward: BigNum = Game.base_soul_reward()
	print("récompense d'une âme avec les améliorations: ", penalty_reward.format())

	# --- chat de bureau
	print("caresse sans chat: ", Game.pet_cat().format(), " (attendu 0)")
	Game.ee = BigNum.from_float(1.0e6)
	Game.buy_equip("chat")
	var gain := Game.pet_cat()
	print("caresse avec chat: +", gain.format(), " EE | seconde caresse immédiate: ", Game.pet_cat().format(), " (délai de récupération)")

	# --- curiosités : première trouvaille récompensée, répliques qui s'enchaînent
	var ee_before := Game.ee
	_main._eggs.trigger("clock", Vector2(810, 80))
	var gained_egg := Game.ee.cmp(ee_before) > 0
	var first_line: String = _main._eggs._bubble_text
	_main._eggs.trigger("clock", Vector2(810, 80))
	print("curiosité 'clock': récompense à la 1re fois=", gained_egg, " | répliques différentes: ", first_line != _main._eggs._bubble_text, " | trouvées: ", Game.eggs_found.size())
	_main._eggs.trigger("clock", Vector2(810, 80))
	print("2e fois: pas de nouvelle récompense: ", Game.eggs_found.count("clock") == 1)

	# --- code Konami et mot « chat »
	for k in [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]:
		_key(k)
	print("Konami: particules=", _main._eggs._particles.size(), " | trouvé=", Game.egg_found("konami"))
	for ch in "chat":
		_key(KEY_C, ch.unicode_at(0))
	# le chat qui traversait l'écran est retiré : « chat » réveille le chat noir de l'horloge (Background.cat_groom)
	print("mot 'chat': plus de chat qui court=", not ("_cat_x" in _main._eggs), " | trouvé=", Game.egg_found("word_chat"))
	await get_tree().create_timer(1.0).timeout

	# --- onglets et rouage
	_main._select_tab("Améliorations")
	print("onglet Améliorations: liste affichée=", _main._upgrade_scroll.visible, " | liste des étages masquée=", not _main._floor_scroll.visible)
	_main._select_tab("Immeuble")
	_main._menu_button.pressed.emit()
	print("bouton Menu: menu pause ouvert=", _main._pause.visible)
	_main._pause.close()
	# sauvegarde aller-retour des nouveautés
	SaveManager.save_game()
	var eggs := Game.eggs_found.size()
	var equip := Game.equipment.duplicate()
	Game.from_dict({})
	SaveManager.load_game()
	print("rechargé: curiosités=", Game.eggs_found.size(), "/", eggs, " | améliorations conservées=", Game.equipment == equip)
	SaveManager.delete_save()
	get_tree().quit()
