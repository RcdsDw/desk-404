class_name Typewriter
extends RefCounted
## Écriture lettre par lettre avec le son d'une machine à écrire.
## Usage : start("texte", délai) puis tick(delta) à chaque image ; lire `shown_text()`.

var text: String = ""
var cps: float = 24.0          # caractères par seconde
var bell: bool = true          # petit « ting » de fin de ligne
var shown: int = 0
var done: bool = true
var silent: bool = false       # true : pas de bruit de frappe (écriture manuscrite)

var _t: float = 0.0


func start(new_text: String, delay: float = 0.0, speed: float = 24.0, ring_bell: bool = true) -> void:
	text = new_text
	cps = speed
	bell = ring_bell
	shown = 0
	done = text.is_empty()
	_t = -delay * cps


func finish() -> void:
	shown = text.length()
	done = true


func shown_text() -> String:
	return text.substr(0, shown)


## Avance le temps ; renvoie true si au moins un caractère est apparu.
func tick(delta: float) -> bool:
	if done:
		return false
	_t += delta * cps
	var target := mini(maxi(int(_t), 0), text.length())
	var progressed := target > shown
	while shown < target:
		var ch := text[shown]
		shown += 1
		if silent:
			continue
		if ch == " ":
			Audio.sfx("type_space")
		elif ch != "\n":
			Audio.sfx("type")
	if shown >= text.length():
		done = true
		if bell and progressed:
			Audio.sfx("type_return")
	return progressed


## Découpe un texte en lignes de largeur maximale `width` (pour dessiner du texte tapé sans que les mots sautent).
static func wrap(font: Font, s: String, font_size: int, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for para in s.split("\n"):
		var cur := ""
		for word in para.split(" "):
			var test := word if cur.is_empty() else cur + " " + word
			if cur.is_empty() or font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
				cur = test
			else:
				lines.append(cur)
				cur = word
		lines.append(cur)
	return lines
