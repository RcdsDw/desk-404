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


## Mots clés en rouge (fantômes de dossier, 9 déc. 2026) : dans les données, un mot clé s'écrit entre doubles crochets,
## « [[le tube 7]] ». À l'affichage, les crochets disparaissent et le mot s'écrit en rouge (Counter._draw_bubble). Toute
## longueur, tout découpage et toute frappe se font sur le texte SANS crochets (`strip_marks`).
const MARK_OPEN := "[["
const MARK_CLOSE := "]]"


## Le texte tel qu'il s'affiche : sans les doubles crochets des mots clés.
static func strip_marks(s: String) -> String:
	if not MARK_OPEN in s:
		return s
	return s.replace(MARK_OPEN, "").replace(MARK_CLOSE, "")


## Les mots clés de `s`, en positions du texte SANS crochets : [[début, fin], …] (fin exclue).
static func mark_ranges(s: String) -> Array:
	var out: Array = []
	var plain := 0          # position dans le texte sans crochets
	var i := 0
	var open_at := -1
	while i < s.length():
		if s.substr(i, 2) == MARK_OPEN and open_at < 0:
			open_at = plain
			i += 2
		elif s.substr(i, 2) == MARK_CLOSE and open_at >= 0:
			out.append([open_at, plain])
			open_at = -1
			i += 2
		else:
			plain += 1
			i += 1
	return out


## Vrai si la position `i` (texte sans crochets) tombe dans un mot clé de `ranges` (mark_ranges).
static func is_marked(i: int, ranges: Array) -> bool:
	for r: Array in ranges:
		if i >= int(r[0]) and i < int(r[1]):
			return true
	return false


## Dessine une ligne `s` déjà découpée, qui commence à la position `start` du texte sans crochets : les mots clés
## (`ranges`, de mark_ranges) en `mark_col` (rouge passé), le reste en `col`. Sans mot clé : un seul draw_string.
static func draw_marked(ci: CanvasItem, font: Font, pos: Vector2, s: String, start: int, ranges: Array, fs: int, col: Color, mark_col: Color) -> void:
	if ranges.is_empty():
		ci.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		return
	var x := pos.x
	var i := 0
	while i < s.length():
		var marked := is_marked(start + i, ranges)
		var j := i + 1
		while j < s.length() and is_marked(start + j, ranges) == marked:
			j += 1
		var part := s.substr(i, j - i)
		ci.draw_string(font, Vector2(x, pos.y), part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, mark_col if marked else col)
		x += font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		i = j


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
