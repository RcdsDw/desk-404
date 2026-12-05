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


## Typographie française, à l'AFFICHAGE seulement (les données restent avec des espaces ordinaires) : espace insécable
## U+00A0 avant « ; : ? ! » et à l'intérieur des « guillemets », pour qu'un signe ne passe jamais seul en début de ligne.
## U+00A0 et non U+202F : Patrick Hand, Special Elite et Caveat contiennent U+00A0 mais pas U+202F (vérifié dans leur table cmap).
static func nbsp(s: String) -> String:
	if not " " in s:
		return s
	var out := s
	for mark: String in [";", ":", "?", "!"]:
		out = out.replace(" " + mark, " " + mark)
	return out.replace("« ", "« ").replace(" »", " »")


## Découpe un texte en lignes de largeur maximale `width` (pour dessiner du texte tapé sans que les mots sautent).
## Passe par nbsp() : chemin commun des bulles, fiches, notes et écrans.
static func wrap(font: Font, s: String, font_size: int, width: float) -> PackedStringArray:
	s = nbsp(s)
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
