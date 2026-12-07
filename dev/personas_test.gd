extends Node
## Personnages des fiches d'âme (headless) : les 60 âmes dessinées ont une identité complète (`SoulsPersonas`), elle
## s'accorde avec le catalogue des dessins, chaque fiche générée tient dans son cadre (mêmes mesures que
## `text_fit_test`), aucun nom ni mot réservé n'y figure, et une fiche sans personnage reste celle d'avant.
## Aussi : chaque texte de `SoulsLore` et des personnages tient dans sa place à 14 px (cause et libellé deux lignes, ligne
## d'objet deux, objet brisé une, remarque deux lignes manuscrites) ; une âme humaine prend une cause générale à peu près
## une fois sur trois, cohérente avec son âge, jamais une âme animale ni `enfant` ; rien sur la fiche d'un animal ne parle
## de sa fin ; le dossier de Barnabé (un chien) affiche « Plus belle bêtise ».
## La fiche s'affiche dès le premier indice, pendant la recherche sur le tapis : aucune ligne d'objet ni aucune cause ne
## nomme l'objet (son nom, ni son nom principal), pour les 60 objets, les 4 émotions, les petites histoires et les dossiers.
## Lancer : godot --headless --path . res://dev/personas_test.tscn

const Personas := preload("res://scripts/data/souls_personas.gd")

const KEYS := ["name", "age", "job", "death", "last_words", "item_line", "broken_line", "serve_line", "death_label"]
const LIMITS := {"death": 110, "last_words": 70, "item_line": 110, "broken_line": 90, "serve_line": 90}
## « Décès : » et 110 caractères : la place que le libellé et la cause ne dépassent pas, quel que soit le libellé.
const CAUSE_ROOM := 8 + 110
const JOB_MAX := 40
const NAME_MAX := 26
const SEEDS := 4
## Noms arrêtés par la trame (docs/NARRATION.md §9) : jamais portés par une âme ordinaire, jamais écrits sur sa fiche.
const RESERVED := [
	"félicie", "félix", "tache", "delorme", "anselme", "quint", "gisèle", "péroné", "honoré", "vélin", "capsule",
	"arthur", "pendelton", "elena", "rostova", "barnabé", "octave", "marlin", "léo", "ines", "valcourt", "hugo", "sérieys",
	"mireille", "aubrac", "rosa", "marteau", "lenoir", "adèle", "fontanel", "gaspard", "pimprenelle", "simone", "achard",
	"tobias", "biscotte", "marek", "mathis", "quéré",
]
## Motifs gardés pour le coffre, et ce que la charte de ton écarte d'une cause (douleur, maladie, route, violence).
const BANNED := [
	"veilleur", "veilleuse", "lampe", "lumière", "coffre", "suicide", "maladie", "malade", "hôpital", "cancer", "accident",
	"noyé", "noyée", "étouffé", "étouffée", "écrasé", "écrasée", "brûlé", "brûlée", "sang", "douleur", "blessé", "blessée",
]
const BANNED_BITS := ["404", "4 h 04", "4h04", "14 h 12", "14h12", "!", "’", "...", "  ", "\"", "{", "}"]
## Dans les textes de `SoulsLore` : « 4h04 » seulement dans les causes générales (le motif de l'horloge), et le « ! » est
## permis dans une réplique entre guillemets.
const LORE_BANNED_BITS := ["404", "14 h 12", "14h12", "’", "...", "  ", "\""]
## Part des fiches d'âmes humaines (hors `enfant`) qui prennent une cause générale : un tiers, à quelques points près.
const GENERAL_RANGE := [0.28, 0.39]
## Jamais sur la fiche d'une âme animale : elle ne dit rien de sa fin.
const ANIMAL_BANNED := [
	"mort", "morte", "morts", "mortes", "décès", "décédé", "décédée", "mourir", "mourut", "défunt", "défunte", "vétérinaire",
	"piqûre", "tué", "tuée", "cercueil", "deuil", "enterrement", "tombe", "funérailles", "agonie",
]

var _fails: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("ok     " if ok else "ÉCHEC  ") + label + ("" if detail == "" else " | " + detail))
	if not ok:
		_fails += 1


## Mots d'un texte, en minuscules (lettres accentuées comprises), pour chercher un mot entier.
func _words(s: String) -> Dictionary:
	var out := {}
	var cur := ""
	for c in s.to_lower() + " ":
		if c.to_upper() != c.to_lower():
			cur += c
		elif cur != "":
			out[cur] = true
			cur = ""
	return out


## Premier mot de `list` présent en entier dans `s`, ou "".
func _hit(s: String, list: Array) -> String:
	var w := _words(s)
	for f: String in list:
		if w.has(f):
			return f
	return ""


## Ce qui nommerait un objet : son nom en minuscules et son nom principal (premier mot significatif : « roman » pour
## « Premier roman », « billet » pour « Billet d'avion »).
func _obj_words(name: String) -> Array:
	var low := name.to_lower()
	for w: String in low.replace("'", " ").split(" ", false):
		if not ["le", "la", "les", "l", "un", "une", "d", "premier", "première"].has(w):
			return [low, w]
	return [low]


## Premier mot de `words` présent dans `s` en mot entier, au singulier ou au pluriel (-s, -x), ou "". Une apostrophe ou un
## trait d'union sépare les mots : « l'ancre », « porte-clés » comptent.
func _named(s: String, words: Array) -> String:
	var low := s.to_lower()
	for w: String in words:
		var at := low.find(w)
		while at >= 0:
			var end := at + w.length()
			if end < low.length() and (low[end] == "s" or low[end] == "x"):
				end += 1
			var before_ok := at == 0 or low[at - 1].to_upper() == low[at - 1].to_lower()
			var after_ok := end >= low.length() or low[end].to_upper() == low[end].to_lower()
			if before_ok and after_ok:
				return w
			at = low.find(w, at + 1)
	return ""


## Hauteur de la fiche à la taille réellement dessinée : 16 px, réduite jusqu'à `MIN_FS` tant qu'elle déborde.
func _real_h(card: SoulCard) -> float:
	var fs := 16
	while fs > SoulCard.MIN_FS and card._layout(fs) > SoulCard.MAX_H:
		fs -= 1
	return card._layout(fs)


## Texte sans son préfixe d'âge ("o:", "a:", "m:", "y:").
func _strip(s: String) -> String:
	return s.substr(2) if s.length() > 1 and s.substr(1, 1) == ":" else s


## Le préfixe d'âge permet-il ce texte à cet âge ? (mêmes bornes que `SoulsLore._pick_gated`)
func _gate_ok(s: String, age: int) -> bool:
	if s.length() < 2 or s.substr(1, 1) != ":":
		return true
	match s.substr(0, 1):
		"o":
			return age >= 78
		"a":
			return age >= 50
		"m":
			return age <= 65
		"y":
			return age <= 30
	return true


## Pire forme d'un texte (jetons, préfixe d'âge) sur la fiche : le plus de lignes, pour les objets `items` et les deux
## genres, derrière `prefix`, dans la police `f` à la taille `fs`. Renvoie [lignes, texte].
func _worst(s: String, items: Array, prefix: String, f: Font, fs: int) -> Array:
	var best := [0, ""]
	var inner := SoulCard.CARD_W - 2.0 * SoulCard.PAD
	for it: int in items:
		for fem in [false, true]:
			var t: String = prefix + SoulsLore._fmt(_strip(s), fem, it)
			var n := Typewriter.wrap(f, t, fs, inner).size()
			if n > int(best[0]):
				best = [n, t]
	return best


## Ajoute à `bad` chaque texte de `pool` qui prend plus de `budget` lignes ; renvoie le nombre de textes mesurés.
func _budget(bad: Array, title: String, pool: Array, items: Array, prefix: String, f: Font, fs: int, budget: int) -> int:
	for s: String in pool:
		var w := _worst(s, items, prefix, f, fs)
		if int(w[0]) > budget:
			bad.append("%s : %d lignes (%d au plus) : %s" % [title, int(w[0]), budget, w[1]])
	return pool.size()


func _ready() -> void:
	SaveManager.save_path = "user://test_save.json"
	Game.from_dict({})
	var all: Dictionary = Personas.PERSONAS
	var ids: Array = all.keys()

	# 1) les données : 60 identités complètes, 15 par émotion
	var per_emo := [0, 0, 0, 0]
	var animals := 0
	var data_bad: Array = []
	var seen_names := {}
	var seen_texts := {}
	var chars := {}
	var n_jobs := 0
	var n_deaths := 0
	var longest := 0
	for id: String in ids:
		var p: Dictionary = all[id]
		var emo := int(p.get("emotion", -1))
		if emo < 0 or emo > 3:
			data_bad.append("%s : émotion %d" % [id, emo])
			continue
		per_emo[emo] += 1
		var animal := bool(p.get("animal", false))
		var fem := bool(p.get("fem", false))
		if animal:
			animals += 1
		var age: Array = p.get("age", [])
		if age.size() != 2 or int(age[0]) < 2 or int(age[0]) > int(age[1]):
			data_bad.append("%s : âge %s" % [id, str(age)])
		var jobs: Array = p.get("jobs", [])
		var deaths: Array = p.get("deaths", [])
		var words: Array = p.get("words", [])
		var names: Array = p.get("names", [])
		n_jobs += jobs.size()
		n_deaths += deaths.size()
		if jobs.size() < 2 or jobs.size() > 4:
			data_bad.append("%s : %d métiers (2 à 4 attendus)" % [id, jobs.size()])
		if deaths.size() < 4 or deaths.size() > 6:
			data_bad.append("%s : %d causes (4 à 6 attendues)" % [id, deaths.size()])
		if words.size() < 2 or words.size() > 3:
			data_bad.append("%s : %d paroles (2 ou 3 attendues)" % [id, words.size()])
		if animal and names.size() < 4:
			data_bad.append("%s : %d petits noms (4 au moins pour un animal)" % [id, names.size()])
		var label: String = Personas.label_of(p)
		if label != (Personas.LABEL_ANTIC if animal else Personas.LABEL_DEATH):
			data_bad.append("%s : libellé « %s »" % [id, label])
		for dv: Variant in deaths:
			var d := String(dv)
			longest = maxi(longest, d.length())
			if label.length() + 3 + d.length() > CAUSE_ROOM:
				data_bad.append("%s : cause trop longue (%d car. avec « %s : ») : %s" % [id, label.length() + 3 + d.length(), label, d])
			if not d.ends_with("."):
				data_bad.append("%s : cause sans point final : %s" % [id, d])
			if seen_texts.has(d):
				data_bad.append("%s : cause en double : %s" % [id, d])
			seen_texts[d] = true
			if animal:
				var a := _hit(d, ANIMAL_BANNED)
				if a != "":
					data_bad.append("%s : « %s » sur la fiche d'un animal : %s" % [id, a, d])
			elif d.begins_with("Morte ") != fem or not d.begins_with("Mort"):
				data_bad.append("%s : accord ou début inattendu : %s" % [id, d])
		for jv: Variant in jobs:
			if String(jv).length() > JOB_MAX:
				data_bad.append("%s : métier de %d car. (%d au plus) : %s" % [id, String(jv).length(), JOB_MAX, jv])
		for wv: Variant in words:
			var w := String(wv)
			if w.length() > LIMITS["last_words"]:
				data_bad.append("%s : parole de %d car. : %s" % [id, w.length(), w])
			if animal:
				var a2 := _hit(w, ANIMAL_BANNED)
				if a2 != "":
					data_bad.append("%s : « %s » dans la bouche d'un animal : %s" % [id, a2, w])
		for nv: Variant in names:
			var n := String(nv)
			if seen_names.has(n):
				data_bad.append("%s : nom déjà porté par %s : %s" % [id, seen_names[n], n])
			seen_names[n] = id
			if n.replace("[P]", "Jean-Paul").replace("[N]", "Charpentier").length() > NAME_MAX:
				data_bad.append("%s : nom trop long : %s" % [id, n])
		for sv: Variant in names + jobs + deaths + words:
			var s := String(sv)
			var r := _hit(s, RESERVED)
			if r != "":
				data_bad.append("%s : nom réservé « %s » : %s" % [id, r, s])
			var b := _hit(s, BANNED)
			if b != "":
				data_bad.append("%s : mot écarté « %s » : %s" % [id, b, s])
			for bit: String in BANNED_BITS:
				if s.contains(bit):
					data_bad.append("%s : « %s » dans : %s" % [id, bit, s])
			for c in s:
				chars[c] = true
	for line: String in data_bad:
		print("  ", line)
	_check("60 personnages décrits", ids.size() == 60, "%d" % ids.size())
	_check("15 par émotion", per_emo == [15, 15, 15, 15], "joie %d, regret %d, fierté %d, espoir %d | %d animaux, %d humains" % [per_emo[0], per_emo[1], per_emo[2], per_emo[3], animals, ids.size() - animals])
	_check("identités complètes, longueurs tenues, aucun mot réservé ni écarté", data_bad.is_empty(),
		"%d métiers, %d causes ou bêtises (la plus longue : %d car.), %d noms propres | écarts : %d" % [n_jobs, n_deaths, longest, seen_names.size(), data_bad.size()])
	var missing_glyphs := ""
	for c in Personas.LABEL_DEATH + Personas.LABEL_ANTIC + ":·":
		chars[c] = true
	for c: String in chars:
		if c != " " and not Ui.body.has_char(c.unicode_at(0)):
			missing_glyphs += c
	_check("tous les caractères ont un glyphe dans la police des fiches", missing_glyphs == "", "%d caractères distincts%s" % [chars.size(), "" if missing_glyphs == "" else " | absents : " + missing_glyphs])
	_check("`enfant` : une très vieille personne, pas un enfant", int(all["enfant"]["age"][0]) >= 80 and not bool(all["enfant"]["animal"]),
		"%d à %d ans · %s" % [int(all["enfant"]["age"][0]), int(all["enfant"]["age"][1]), all["enfant"]["jobs"][0]])
	_check("`enfant` ne prend jamais de cause générale (elle ne dirait pas son grand âge)", not bool(all["enfant"].get("general", true)))

	# 1 bis) la place de chaque texte sur la fiche, à 14 px (la taille où elle se replie) : pire objet, deux genres.
	# Cause et libellé deux lignes, ligne d'objet deux, objet brisé une (il suit la ligne d'objet), remarque deux lignes
	# manuscrites : la fiche tient alors toujours dans son cadre.
	var fit_bad: Array = []
	var n_fit := 0
	var fs := SoulCard.MIN_FS
	var o_items: Array = range(8)
	var x_items: Array = range(8, SoulsLore.OBJ.size())
	var death_prefix := Personas.LABEL_DEATH + " : "
	for it in 8:
		n_fit += _budget(fit_bad, "ITEM_LINES[%d]" % it, SoulsLore.ITEM_LINES[it], [it], "", Ui.body, fs, 2)
	for e in 4:
		n_fit += _budget(fit_bad, "ITEM_GENERIC[%d]" % e, SoulsLore.ITEM_GENERIC[e], o_items, "", Ui.body, fs, 2)
		n_fit += _budget(fit_bad, "ITEM_GENERIC_X[%d]" % e, SoulsLore.ITEM_GENERIC_X[e], x_items, "", Ui.body, fs, 2)
		n_fit += _budget(fit_bad, "SERVE_EMO[%d]" % e, SoulsLore.SERVE_EMO[e], [0], "", Ui.hand, fs + 4, 2)
	n_fit += _budget(fit_bad, "BROKEN", SoulsLore.BROKEN, o_items, "", Ui.body, fs, 1)
	n_fit += _budget(fit_bad, "BROKEN_X", SoulsLore.BROKEN_X, x_items, "", Ui.body, fs, 1)
	n_fit += _budget(fit_bad, "SERVE", SoulsLore.SERVE, [0], "", Ui.hand, fs + 4, 2)
	n_fit += _budget(fit_bad, "DEATHS", SoulsLore.DEATHS, [0], death_prefix, Ui.body, fs, 2)
	for tag: String in SoulsLore.JOB_DEATHS:
		n_fit += _budget(fit_bad, "JOB_DEATHS[%s]" % tag, SoulsLore.JOB_DEATHS[tag], [0], death_prefix, Ui.body, fs, 2)
	for st: Array in SoulsLore.STORIES:
		n_fit += _budget(fit_bad, "STORIES[%d], cause" % int(st[0]), [st[1]], [0], death_prefix, Ui.body, fs, 2)
		n_fit += _budget(fit_bad, "STORIES[%d], objet" % int(st[0]), [st[3]], [int(st[0])], "", Ui.body, fs, 2)
	for id: String in ids:
		var p: Dictionary = all[id]
		n_fit += _budget(fit_bad, id, p.get("deaths", []), [0], Personas.label_of(p) + " : ", Ui.body, fs, 2)
	for line: String in fit_bad:
		print("  ", line)
	_check("chaque texte tient dans sa place à %d px (cause 2 lignes, objet 2, objet brisé 1, remarque 2 manuscrites)" % fs,
		fit_bad.is_empty(), "%d textes mesurés au pire objet et aux deux genres | au-delà : %d" % [n_fit, fit_bad.size()])

	# 1 ter) les textes de SoulsLore (âmes génériques, et lignes tirées pour les âmes dessinées) : aucun nom réservé, aucun
	# mot écarté ; « 4h04 » seulement dans les causes générales, où il est le motif de l'horloge
	var pools := {"DEATHS": SoulsLore.DEATHS, "SERVE": SoulsLore.SERVE, "BROKEN": SoulsLore.BROKEN, "BROKEN_X": SoulsLore.BROKEN_X,
		"FIRST_F": SoulsLore.FIRST_F, "FIRST_M": SoulsLore.FIRST_M, "LASTS": SoulsLore.LASTS, "JOBS": SoulsLore.JOBS,
		"DOSSIER_ITEM": SoulsLore.DOSSIER_ITEM}
	for tag: String in SoulsLore.JOB_DEATHS:
		pools["JOB_DEATHS[%s]" % tag] = SoulsLore.JOB_DEATHS[tag]
	for k in SoulsLore.LAST_WORDS.size():
		pools["LAST_WORDS[%d]" % k] = SoulsLore.LAST_WORDS[k]
	for k in 8:
		pools["ITEM_LINES[%d]" % k] = SoulsLore.ITEM_LINES[k]
	for e in 4:
		pools["ITEM_GENERIC[%d]" % e] = SoulsLore.ITEM_GENERIC[e]
		pools["ITEM_GENERIC_X[%d]" % e] = SoulsLore.ITEM_GENERIC_X[e]
		pools["SERVE_EMO[%d]" % e] = SoulsLore.SERVE_EMO[e]
	var story_texts: Array = []
	for st: Array in SoulsLore.STORIES:
		story_texts.append_array([st[1], st[2], st[3]])
	pools["STORIES"] = story_texts
	var lore_bad: Array = []
	var n_lore := 0
	for title: String in pools:
		for sv: Variant in pools[title]:
			var s := String(sv)
			n_lore += 1
			for fem in [false, true]:
				var t := SoulsLore._fmt(_strip(s), fem, 0)
				var hit := _hit(t, RESERVED) + _hit(t, BANNED)
				if hit != "":
					lore_bad.append("%s : « %s » dans : %s" % [title, hit, t])
					break
			for bit: String in LORE_BANNED_BITS:
				if s.contains(bit):
					lore_bad.append("%s : « %s » dans : %s" % [title, bit, s])
			if (s.contains("4h04") or s.contains("4 h 04")) and title != "DEATHS":
				lore_bad.append("%s : « 4h04 » hors des causes générales : %s" % [title, s])
	for line: String in lore_bad:
		print("  ", line)
	_check("textes de SoulsLore : aucun nom réservé ni mot écarté, « 4h04 » seulement dans les causes générales", lore_bad.is_empty(),
		"%d textes | écarts : %d" % [n_lore, lore_bad.size()])

	# 1 quater) la fiche s'affiche dès le premier indice, pendant la recherche sur le tapis : aucune ligne d'objet ne nomme
	# l'objet (son nom, ni son nom principal), pour chacun des 60 objets et chacune des 4 émotions, aux deux genres, et aucune
	# n'insère son nom par un jeton ({o}, {O}, {n}) ; les causes des petites histoires (liées à leur objet) non plus
	var obj_words: Array = []
	for it in SoulsLore.OBJ.size():
		var ow := _obj_words(String(ItemsData.ITEMS[it]["name"]))
		if not ow.has(String(SoulsLore.OBJ_N[it])):
			ow.append(String(SoulsLore.OBJ_N[it]))
		obj_words.append(ow)
	var name_bad: Array = []
	var n_named := 0
	for it in SoulsLore.OBJ.size():
		for e in 4:
			var lines: Array = []
			if it < 8:
				lines.append_array(SoulsLore.ITEM_GENERIC[e])
				if (it >> 1) == e:
					lines.append_array(SoulsLore.ITEM_LINES[it])
					for st: Array in SoulsLore.STORIES:
						if int(st[0]) == it:
							lines.append_array([st[3], st[1]])
			else:
				lines.append_array(SoulsLore.ITEM_GENERIC_X[e])
			for sv: Variant in lines:
				var s := String(sv)
				n_named += 1
				if s.contains("{o}") or s.contains("{O}") or s.contains("{n}"):
					name_bad.append("objet %d, émotion %d : nom inséré par un jeton : %s" % [it, e, s])
					continue
				for fem in [false, true]:
					var t := SoulsLore._fmt(_strip(s), fem, it)
					var said := _named(t, obj_words[it])
					if said != "":
						name_bad.append("objet %d (%s), émotion %d : « %s » dans : %s" % [it, ItemsData.ITEMS[it]["name"], e, said, t])
						break
	for line: String in name_bad:
		print("  ", line)
	_check("aucune ligne d'objet ne nomme l'objet (ni son nom ni son nom principal), pour les 60 objets et les 4 émotions",
		name_bad.is_empty(), "%d lignes vérifiées aux deux genres (propres, génériques, petites histoires et leurs causes) | écarts : %d" % [n_named, name_bad.size()])

	# 2) accord avec les dessins : le catalogue fait foi (émotion, genre, sexe), la liste du jeu en découle
	var cat_path := "res://dev/styles/v3_src/catalogue_ames.py"
	if FileAccess.file_exists(cat_path):
		var re := RegEx.new()
		re.compile("\\(\"(\\w+)\", (JOIE|REGRET|FIERTE|ESPOIR), \"(animal|humain)\", \"(m|f)\", \"([^\"]+)\", \"\\w+\"\\)")
		var emo_of := {"JOIE": 0, "REGRET": 1, "FIERTE": 2, "ESPOIR": 3}
		var cat_bad: Array = []
		var cat_ids := {}
		for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(cat_path)):
			var cid := m.get_string(1)
			cat_ids[cid] = true
			if not all.has(cid):
				cat_bad.append(cid + " : au catalogue, sans personnage")
				continue
			var p: Dictionary = all[cid]
			if int(p["emotion"]) != int(emo_of[m.get_string(2)]) or bool(p["animal"]) != (m.get_string(3) == "animal") or bool(p["fem"]) != (m.get_string(4) == "f"):
				cat_bad.append("%s : catalogue %s/%s/%s, personnage %d/%s/%s" % [cid, m.get_string(2), m.get_string(3), m.get_string(4),
					int(p["emotion"]), "animal" if bool(p["animal"]) else "humain", "f" if bool(p["fem"]) else "m"])
		for id: String in ids:
			if not cat_ids.has(id):
				cat_bad.append(id + " : personnage absent du catalogue")
		for line: String in cat_bad:
			print("  ", line)
		_check("accord avec le catalogue des dessins (ids, émotion, genre, sexe)", cat_bad.is_empty(), "%d âmes ordinaires au catalogue" % cat_ids.size())
	else:
		print("info   catalogue des dessins absent de cette copie (dev/styles) : contrôle sauté")
	var roster_path := "res://scripts/art/spirit_roster.gd"
	if ResourceLoader.exists(roster_path):
		var souls: Dictionary = (load(roster_path) as Script).get_script_constant_map().get("SOULS", {})
		var ro_bad: Array = []
		var drawn := 0
		for rid: String in souls:
			var s: Dictionary = souls[rid]
			if int(s.get("dossier", -1)) >= 0 or String(s.get("kind", "")) == "dossier":
				continue
			drawn += 1
			if not all.has(rid):
				ro_bad.append(rid + " : dessinée, sans personnage")
				continue
			var p: Dictionary = all[rid]
			var sex := String(s.get("sex", ""))
			if int(p["emotion"]) != int(s.get("emotion", -1)) or bool(p["animal"]) != (String(s.get("kind", "")) == "animal") or (sex != "" and bool(p["fem"]) != (sex == "f")):
				ro_bad.append("%s : liste du jeu %d/%s/%s" % [rid, int(s.get("emotion", -1)), s.get("kind", ""), sex])
		for line: String in ro_bad:
			print("  ", line)
		_check("accord avec les âmes déjà exportées dans le jeu (SpiritRoster)", ro_bad.is_empty(), "%d âmes ordinaires exportées sur %d personnages" % [drawn, ids.size()])
	else:
		print("info   SpiritRoster absent : contrôle sauté")

	# 3) génération : chaque personnage, avec chacun des 60 objets, entier ou brisé
	var card := SoulCard.new()
	var gen_bad: Array = []
	# fiches tirées (personnages, puis sans personnage) dont la ligne d'objet ou la cause nomme l'objet
	var gen_named: Array = []
	var n_gen_named := 0
	var len_mine := {}
	var len_drawn := {}
	var cards := 0
	var worst12 := 0.0
	var worst12_who := ""
	var over12 := 0
	var worst_real := 0.0
	var worst_real_who := ""
	var over_real := 0
	var worst_by_label := {Personas.LABEL_DEATH: 0.0, Personas.LABEL_ANTIC: 0.0}
	var name_wraps := 0
	var widest_name := 0.0
	var widest_name_txt := ""
	var distinct_names := {}
	var inner := SoulCard.CARD_W - 2.0 * SoulCard.PAD
	# causes générales et petites histoires, telles qu'affichées pour chaque genre : texte -> source
	var general_of := [{}, {}]
	var story_of := [{}, {}]
	for g in 2:
		for s: String in SoulsLore.DEATHS:
			general_of[g][SoulsLore._fmt(_strip(s), g == 1, 0)] = s
		for st: Array in SoulsLore.STORIES:
			story_of[g][SoulsLore._fmt(String(st[1]), g == 1, int(st[0]))] = st
	var n_human := 0
	var n_general := 0
	var n_story := 0
	for pi in ids.size():
		var id: String = ids[pi]
		var p: Dictionary = all[id]
		var emo := int(p["emotion"])
		var label: String = Personas.label_of(p)
		for item in 60:
			for s in SEEDS:
				var sd := pi * 100003 + item * 7919 + s * 104729 + 13
				var d: Dictionary = SoulsLore.generate(emo, item, sd, id)
				cards += 1
				var where := "%s, objet %d, graine %d" % [id, item, sd]
				var complete := true
				for k: String in KEYS:
					if not d.has(k):
						complete = false
						gen_bad.append("%s : clé « %s » absente" % [where, k])
				if not complete:
					continue
				if s == 0 and SoulsLore.generate(emo, item, sd, id) != d:
					gen_bad.append(where + " : deux tirages différents pour la même graine")
				n_gen_named += 1
				for k: String in ["item_line", "death"]:
					var said := _named(String(d[k]), obj_words[item])
					if said != "":
						gen_named.append("%s : « %s » dans %s : %s" % [where, said, k, d[k]])
				var age := int(d["age"])
				if age < int(p["age"][0]) or age > int(p["age"][1]):
					gen_bad.append("%s : âge %d hors de %s" % [where, age, str(p["age"])])
				if not (p["jobs"] as Array).has(d["job"]):
					gen_bad.append("%s : métier étranger au personnage : %s" % [where, d["job"]])
				# la cause : celle du personnage ; ou, pour une âme humaine (sauf `general: false`), une cause générale permise à
				# son âge (paroles du personnage), ou une petite histoire de son objet (ses paroles et sa ligne d'objet)
				var animal := bool(p["animal"])
				var general_ok := not animal and bool(p.get("general", true))
				var g := 1 if bool(p["fem"]) else 0
				var death := String(d["death"])
				if general_ok:
					n_human += 1
				if (p["deaths"] as Array).has(death):
					if not (p["words"] as Array).has(d["last_words"]):
						gen_bad.append("%s : parole étrangère au personnage : %s" % [where, d["last_words"]])
				elif general_ok and general_of[g].has(death):
					n_general += 1
					if not _gate_ok(String(general_of[g][death]), age):
						gen_bad.append("%s : cause générale interdite à %d ans : %s" % [where, age, death])
					if not (p["words"] as Array).has(d["last_words"]):
						gen_bad.append("%s : parole étrangère au personnage : %s" % [where, d["last_words"]])
				elif general_ok and story_of[g].has(death):
					n_general += 1
					n_story += 1
					var st: Array = story_of[g][death]
					if int(st[0]) != item or (item >> 1) != emo:
						gen_bad.append("%s : petite histoire d'un autre objet ou d'une autre émotion : %s" % [where, death])
					if d["last_words"] != SoulsLore._fmt(String(st[2]), g == 1, item) or d["item_line"] != SoulsLore._fmt(String(st[3]), g == 1, item):
						gen_bad.append("%s : petite histoire sans ses paroles ou sa ligne d'objet : %s" % [where, death])
				else:
					gen_bad.append("%s : cause étrangère au personnage : %s" % [where, death])
				if animal:
					for k: String in ["name", "job", "death", "last_words", "item_line", "broken_line", "serve_line"]:
						var a := _hit(String(d[k]), ANIMAL_BANNED)
						if a != "":
							gen_bad.append("%s : « %s » sur la fiche d'un animal (%s) : %s" % [where, a, k, d[k]])
				if String(d["death_label"]) != label:
					gen_bad.append("%s : libellé « %s »" % [where, d["death_label"]])
				var nm := String(d["name"])
				distinct_names[nm] = true
				if nm.strip_edges() == "" or nm.length() > NAME_MAX:
					gen_bad.append("%s : nom vide ou trop long : « %s »" % [where, nm])
				var r := _hit(nm, RESERVED)
				if r != "":
					gen_bad.append("%s : prénom ou nom réservé « %s » : %s" % [where, r, nm])
				for k: String in ["name", "job", "death", "last_words", "item_line", "broken_line", "serve_line"]:
					var txt := String(d[k])
					if txt.contains("{") or txt.contains("}") or txt.contains("[P]") or txt.contains("[N]"):
						gen_bad.append("%s : jeton non résolu dans « %s » : %s" % [where, k, txt])
				for k: String in LIMITS:
					if String(d[k]).length() > int(LIMITS[k]):
						var bucket: Dictionary = len_mine if (k == "death" or k == "last_words") else len_drawn
						bucket[k] = int(bucket.get(k, 0)) + 1
				var nw := Ui.body.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				if nw > widest_name:
					widest_name = nw
					widest_name_txt = nm
				if Typewriter.wrap(Ui.body, nm, 22, inner).size() > 1:
					name_wraps += 1
				# mêmes mesures que text_fit_test : hauteur à 12 px, fiche inspectée puis servie ; ici objet entier et brisé
				card.data = d
				card.number = cards
				card.is_dossier = false
				card.emotion = emo
				var h12 := 0.0
				var hr := 0.0
				for broken in [false, true]:
					card.is_broken = broken
					for st in [1, 2]:
						card.stage = st
						h12 = maxf(h12, card._layout(12))
						hr = maxf(hr, _real_h(card))
				if h12 > worst12:
					worst12 = h12
					worst12_who = where
				if h12 > SoulCard.MAX_H:
					over12 += 1
				if hr > worst_real:
					worst_real = hr
					worst_real_who = "%s | %s · %d ans · %s | %s" % [where, nm, age, d["job"], d["death"]]
				if hr > SoulCard.MAX_H:
					over_real += 1
				worst_by_label[label] = maxf(float(worst_by_label[label]), hr)
	for i in mini(gen_bad.size(), 30):
		print("  ", gen_bad[i])
	_check("fiches générées conformes au personnage (clés, âge, métier, cause, libellé, jetons, noms)", gen_bad.is_empty(),
		"%d fiches (60 personnages × 60 objets × %d graines), %d noms distincts | écarts : %d" % [cards, SEEDS, distinct_names.size(), gen_bad.size()])
	var share := float(n_general) / maxf(1.0, float(n_human))
	_check("une âme humaine sur trois prend une cause générale, dont quelques petites histoires (jamais un animal ni `enfant`)",
		share >= float(GENERAL_RANGE[0]) and share <= float(GENERAL_RANGE[1]) and n_story > 0,
		"%d fiches humaines (hors `enfant`) : %d causes générales (%.1f %%), dont %d petites histoires" % [n_human, n_general, share * 100.0, n_story])
	_check("longueurs du contrat : cause et paroles des personnages", len_mine.is_empty(), "hors contrat : %s" % str(len_mine))
	_check("longueurs du contrat : lignes tirées (objet, objet brisé, service)", len_drawn.is_empty(), "hors contrat : %s" % str(len_drawn))
	_check("la fiche tient dans son cadre à 12 px (mesure de text_fit_test)", over12 == 0,
		"hauteur max %.1f (limite %.1f) | dépassements : %d | la plus haute : %s" % [worst12, SoulCard.MAX_H, over12, worst12_who])
	_check("la fiche tient dans son cadre à la taille dessinée (16 px, réduite jusqu'à %d)" % SoulCard.MIN_FS, over_real == 0,
		"hauteur max %.1f (limite %.1f) | dépassements : %d | « Décès » %.1f, « Plus belle bêtise » %.1f" % [worst_real, SoulCard.MAX_H, over_real,
			float(worst_by_label[Personas.LABEL_DEATH]), float(worst_by_label[Personas.LABEL_ANTIC])])
	print("info   fiche la plus haute à la taille dessinée : ", worst_real_who)
	_check("le nom tient sur une ligne à 22 px", name_wraps == 0, "le plus large : %.0f px sur %.0f (« %s ») | sur deux lignes : %d" % [widest_name, inner, widest_name_txt, name_wraps])

	# 4) sans personnage, ou avec un identifiant inconnu : la fiche générique, inchangée
	var same := 0
	var gen_over_real := 0
	var gen_worst_real := 0.0
	var generic_bad: Array = []
	for i in 3000:
		var emo := i % 4
		var item := (i / 4) % 60
		var sd := i * 7919 + 13
		var d: Dictionary = SoulsLore.generate(emo, item, sd)
		if d == SoulsLore.generate(emo, item, sd, "") and d == SoulsLore.generate(emo, item, sd, "inconnu"):
			same += 1
		if String(d.get("death_label", "")) != Personas.LABEL_DEATH:
			generic_bad.append("graine %d : libellé « %s »" % [sd, d.get("death_label", "")])
		for k: String in KEYS:
			if not d.has(k):
				generic_bad.append("graine %d : clé « %s » absente" % [sd, k])
		n_gen_named += 1
		for k: String in ["item_line", "death"]:
			var said := _named(String(d.get(k, "")), obj_words[item])
			if said != "":
				gen_named.append("sans personnage, objet %d, graine %d : « %s » dans %s : %s" % [item, sd, said, k, d[k]])
		card.data = d
		card.emotion = emo
		var hr := 0.0
		for broken in [false, true]:
			card.is_broken = broken
			for st in [1, 2]:
				card.stage = st
				hr = maxf(hr, _real_h(card))
		gen_worst_real = maxf(gen_worst_real, hr)
		if hr > SoulCard.MAX_H:
			gen_over_real += 1
	_check("identifiant vide ou inconnu : même fiche que sans personnage", same == 3000 and generic_bad.is_empty(), "%d / 3000 identiques | écarts : %d" % [same, generic_bad.size()])
	print("info   fiches génériques, pour comparaison, à la taille dessinée : hauteur max %.1f | dépassements : %d / 3000" % [gen_worst_real, gen_over_real])
	for i in mini(gen_named.size(), 20):
		print("  ", gen_named[i])
	_check("fiches tirées : ni la ligne d'objet ni la cause ne nomment l'objet (une cause qui le nommerait est retirée)", gen_named.is_empty(),
		"%d fiches (personnages et sans personnage) | écarts : %d" % [n_gen_named, gen_named.size()])

	# 5) lecture du libellé : valeur par défaut quand la fiche n'en porte pas (dossiers, anciennes sauvegardes)
	card.is_broken = false
	card.stage = 1
	card.data = {"name": "Arthur Pendelton", "age": 71, "job": "Horloger", "death": "Cause du dossier.", "item_line": "Objet perdu : voir la déposition.", "broken_line": "", "serve_line": ""}
	var cause_line := String(card._blocks(14)[3][0])
	_check("fiche sans `death_label` : « Décès : »", cause_line == "Décès : Cause du dossier.", cause_line)
	card.data = SoulsLore.generate(1, 2, 4242, "chien")
	cause_line = String(card._blocks(14)[3][0])
	_check("fiche d'une âme animale : « Plus belle bêtise : »", cause_line.begins_with("Plus belle bêtise : ") and not cause_line.contains("Décès"), cause_line)
	card.data = SoulsLore.generate(2, 4, 4242, "cuisinier")
	cause_line = String(card._blocks(14)[3][0])
	_check("fiche d'une âme humaine : « Décès : »", cause_line.begins_with("Décès : ") and not cause_line.contains("bêtise"), cause_line)

	# 5 bis) Dossiers Prioritaires, fiche construite comme au comptoir (`Counter._make_lore`) : Barnabé, un chien, a sa
	# « Plus belle bêtise » sans le « Néant » de l'écran des Dossiers ; les autres gardent « Décès » et leur cause telle quelle.
	# La ligne d'objet ne nomme pas l'objet du dossier, et chaque fiche tient dans son cadre, au premier indice comme servie.
	var dossier_bad: Array = []
	var dossier_worst := 0.0
	var dossier_worst_who := ""
	var dossier_over: Array = []
	for dv: Variant in DossiersData.DOSSIERS:
		var dd: Dictionary = dv
		var lore := {
			"name": dd.get("name", "?"), "age": int(dd.get("age", 0)), "job": dd.get("job", ""),
			"death": SoulsLore.dossier_death(dd), "death_label": SoulsLore.dossier_label(dd),
			"item_line": SoulsLore.dossier_item_line(dd),
			"broken_line": "", "serve_line": dd.get("serve_line", ""),
		}
		var said := _named(String(lore["item_line"]), _obj_words(String(dd.get("item_name", ""))))
		if said != "" or String(lore["item_line"]).strip_edges() == "":
			dossier_bad.append("dossier %d : ligne d'objet vide ou qui nomme l'objet (« %s ») : %s" % [int(dd["id"]), said, lore["item_line"]])
		card.data = lore
		card.is_dossier = true
		card.number = int(dd.get("number", 0))
		card.is_broken = false
		card.stage = 1
		var line := String(card._blocks(14)[3][0])
		if int(dd["id"]) == 102:
			if not line.begins_with("Plus belle bêtise : A rapporté") or line.contains("Néant") or line.contains("Décès"):
				dossier_bad.append("dossier 102 : " + line)
		elif line != "Décès : " + String(dd["death"]):
			dossier_bad.append("dossier %d : %s" % [int(dd["id"]), line])
		var hr := 0.0
		for st in [1, 2]:
			card.stage = st
			hr = maxf(hr, _real_h(card))
		if hr > dossier_worst:
			dossier_worst = hr
			dossier_worst_who = "dossier %d (%s)" % [int(dd["id"]), dd.get("name", "?")]
		if hr > SoulCard.MAX_H:
			dossier_over.append("%d (%s, %.1f)" % [int(dd["id"]), dd.get("name", "?"), hr])
	card.data = {"name": "Barnabé", "age": 9, "job": "Chien de quartier", "death": SoulsLore.dossier_death(DossiersData.by_id(102)),
		"death_label": SoulsLore.dossier_label(DossiersData.by_id(102)), "item_line": "", "broken_line": "", "serve_line": ""}
	card.is_dossier = true
	card.stage = 1
	for line: String in dossier_bad:
		print("  ", line)
	_check("dossier de Barnabé (un chien) : « Plus belle bêtise : », les autres dossiers : « Décès : » et leur cause ; ligne d'objet sans le nom de l'objet",
		dossier_bad.is_empty(), String(card._blocks(14)[3][0]))
	_check("fiches des Dossiers Prioritaires dans leur cadre à la taille dessinée (premier indice et servie)", dossier_over.is_empty(),
		"la plus haute %.1f (%s), limite %.1f | au-delà : %s" % [dossier_worst, dossier_worst_who, SoulCard.MAX_H,
			"aucune" if dossier_over.is_empty() else ", ".join(PackedStringArray(dossier_over))])
	card.free()
	# écran des Dossiers : le titre de la cause de Barnabé, en capitales, a tous ses glyphes dans la police des titres
	var antic_title := SoulsLore.dossier_label(DossiersData.by_id(102)).to_upper()
	var title_missing := ""
	for c: String in antic_title:
		if c != " " and not Ui.title.has_char(c.unicode_at(0)):
			title_missing += c
	_check("écran des Dossiers : « %s » en titre de la cause de Barnabé, police des titres complète" % antic_title,
		antic_title == "PLUS BELLE BÊTISE" and title_missing == "", "absents : " + ("aucun" if title_missing == "" else title_missing))

	# 6) douze fiches en exemple (quatre animaux)
	print("")
	var sample := [["chien", 2], ["tortue", 4], ["hamster", 6], ["chat", 0], ["enfant", 1], ["cuisinier", 5], ["voyante", 7], ["bibliothecaire", 3],
		["pirate", 27], ["diva", 20], ["stagiaire", 19], ["catcheur", 18]]
	for k in sample.size():
		var id: String = sample[k][0]
		var p: Dictionary = all[id]
		var d: Dictionary = SoulsLore.generate(int(p["emotion"]), int(sample[k][1]), 2026 + k * 577, id)
		print("[%s] %s · %d ans · %s" % [id, d["name"], int(d["age"]), d["job"]])
		print("    %s : %s" % [d["death_label"], d["death"]])
		print("    %s" % d["item_line"])
		print("    remarque : %s" % d["serve_line"])
		print("    %s : « %s »" % ["au guichet" if bool(p["animal"]) else "dernières paroles", d["last_words"]])

	print("PROBLÈMES: ", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
