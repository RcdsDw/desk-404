class_name SkillTreeView
extends Control
## Arbre de compétences dessiné comme un organigramme sur feuille crème. Une branche affichée à la fois (onglets).

const MARGIN := 18.0
const TAB_Y := 52.0
const TAB_H := 34.0
const TAB_W := 190.0
const TAB_GAP := 12.0
const GRID_X := 56.0
const GRID_Y := 142.0
const CELL_W := 220.0
const CELL_H := 54.0
const PITCH_X := 250.0
const PITCH_Y := 66.0
const PANEL := Rect2(18.0, 474.0, 796.0, 128.0)
const SEAL_COUNT := 5
const STOCK_LABEL := "En stock"   # en-tête : libellé, puis icône + montant de Poussière
const STOCK_FS := 26
const STOCK_W := 420.0
## Fiche du bas : taille du bonus (en rouge), de la description et du prix.
const FICHE_FS := 16

## Survol d'une case (11 déc. 2026, « mets le bonus écrit en rouge sur le hover ; que ça donne aussi bien sur l'immeuble
## que les améliorations que les compétences »). Deux variantes, à choisir :
##  « bulle » : la case a la même bulle que les étages et les améliorations (bonus en rouge, puis petite phrase, depuis
##             le 12 déc. 2026) ; la fiche du bas garde tout le détail (description, effet actuel, prix), et sert seule
##             au clavier ;
##  « fiche » : pas de bulle, la fiche du bas suffit (même ordre : bonus en rouge, puis description).
const TIP_MODES: Array[String] = ["bulle", "fiche"]
static var tip_mode: String = "bulle"

const TAB_LABELS: Array[String] = ["Logistique", "Bureaucratie", "Empathie", "Branche cachée"]

# stat -> [libellé, type]. Types : pct (add affiché en %), num, mul, flag
const STAT_INFO := {
	"reveal_chance": ["de chances d'indice précis offert", "pct"],
	"spawn_delay_mult": ["sur le délai entre deux âmes", "mul"],
	"grind_unclaimed": ["Flux Tendu", "flag"],
	"waiting_slots": ["en salle d'attente", "num"],
	"capsule_rate": ["sur la fréquence des capsules", "mul"],
	"capsule_value": ["de valeur des capsules", "pct_extra"],
	"recycle_pn": ["de Poussière par intrus retiré", "dec"],
	"night_prod": ["de production la nuit", "pct"],
	"returned_item_bonus": ["de production par objet rendu", "pct_fine"],
	"clean_repair_bonus": ["de Poussière par réparation sans faux pas", "pct"],
	"chain_extra": ["au plafond de l'Affinité", "num"],
	"market_floor": ["Cours plancher à ×1", "flag"],
	"all_floors_bonus": ["de production par autre étage", "pct"],
	"repair_cost_mult": ["sur le coût des réparations", "mul"],
	"combo_max": ["au plafond du Rythme", "num"],
	"rare_soul_chance": ["sur la chance de Dossier Prioritaire", "mul"],
	"catharsis": ["Catharsis", "flag"],
	"prod_mult": ["sur la production", "mul"],
	"reward_mult": ["sur la récompense des âmes", "mul"],
	"repair_speed_mult": ["sur la vitesse de réparation", "mul"],
	"pn_gain_mult": ["sur la Poussière de nostalgie gagnée", "mul"],
	"tk_gain_mult": ["sur les Tampons Karmiques", "mul"],
}

var _branch: int = 0
var _hover_id: String = ""
var _hover_tab: int = -1
var _kb: int = -1            # élément sous le clavier dans `_kb_list()` (onglets d'abord, puis cases de la branche)
var _redraw_acc: float = 0.0
var _kb_keys: bool = false   # true : on navigue au clavier (anneau visible, fiche de la case sous le clavier)
var _hits: Array = []        # [Rect2, id] des icônes de monnaie dessinées : leur nom s'affiche au survol
var _tip_id: String = ""     # case de la dernière bulle demandée (`_get_tooltip`, variante « bulle »)


func _ready() -> void:
	custom_minimum_size = Ui.VIEW_RECT.size
	size = Ui.VIEW_RECT.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.kb_enable(self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# l'arbre ne bouge pas : 5 Hz suffisent pour suivre la Poussière gagnée (souris et clavier redessinent aussitôt)
	_redraw_acc += delta
	if _redraw_acc >= 0.2:
		_redraw_acc = 0.0
		Sketch.redraw_tick(self, delta)


# ---------------------------------------------------------------- géométrie

func _tab_rect(i: int) -> Rect2:
	return Rect2(MARGIN + 6.0 + i * (TAB_W + TAB_GAP), TAB_Y, TAB_W, TAB_H)


func _cell_rect(n: Dictionary) -> Rect2:
	var p: Vector2 = n["pos"]
	return Rect2(GRID_X + p.x * PITCH_X, GRID_Y + p.y * PITCH_Y, CELL_W, CELL_H)


func _node_at(pt: Vector2) -> String:
	if not Game.branch_unlocked(_branch):
		return ""
	for n: Dictionary in SkillsData.nodes_of_branch(_branch):
		if _cell_rect(n).has_point(pt):
			return String(n["id"])
	return ""


func _tab_at(pt: Vector2) -> int:
	for i in SkillsData.BRANCHES.size():
		if _tab_rect(i).has_point(pt):
			return i
	return -1


# ---------------------------------------------------------------- clavier

## Éléments navigables : [id, rect] ; id = "tab:<i>" ou "node:<id>" (cases de la branche affichée, si elle est débloquée).
func _kb_list() -> Array:
	var out: Array = []
	for i in SkillsData.BRANCHES.size():
		out.append(["tab:%d" % i, _tab_rect(i)])
	if Game.branch_unlocked(_branch):
		for n: Dictionary in SkillsData.nodes_of_branch(_branch):
			out.append(["node:" + String(n["id"]), _cell_rect(n)])
	return out


## Id de la case sous le clavier ("" si l'anneau est caché ou sur un onglet).
func _kb_node_id() -> String:
	if not _kb_keys:
		return ""
	var list := _kb_list()
	if _kb < 0 or _kb >= list.size():
		return ""
	var id := String(list[_kb][0])
	return id.substr(5) if id.begins_with("node:") else ""


func _on_key(event: InputEvent) -> void:
	var list := _kb_list()
	var rects: Array = []
	for it: Array in list:
		rects.append(it[1])
	var res := Ui.kb_nav(event, rects, _kb if _kb_keys else -1)
	if res.y == Ui.KB_IGNORED:
		return
	accept_event()
	_kb_keys = true
	_kb = res.x
	_hover_id = ""   # la fiche en bas suit le clavier, plus la dernière case survolée
	if res.y >= 0:
		var id := String(list[res.y][0])
		if id.begins_with("tab:"):
			var t := int(id.substr(4))
			if t != _branch:
				_branch = t
				Audio.sfx("onglet")
		else:
			Audio.sfx("buy" if Game.buy_skill(id.substr(5)) else "error")
	queue_redraw()


# ---------------------------------------------------------------- souris

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_on_key(event)
		return
	if event is InputEventMouseButton and event.pressed:
		_kb_keys = false   # la souris reprend la main : l'anneau de focus disparaît
		queue_redraw()
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var prev_hover := _hover_id
		var prev_tab := _hover_tab
		_hover_id = _node_at(mm.position)
		_hover_tab = _tab_at(mm.position)
		if _hover_id != prev_hover or _hover_tab != prev_tab:
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
			return
		var t := _tab_at(mb.position)
		if t >= 0:
			if t != _branch:
				_branch = t
				_hover_id = ""
				Audio.sfx("onglet")
			return
		var id := _node_at(mb.position)
		if id == "":
			return
		if Game.buy_skill(id):
			Audio.sfx("buy")
		else:
			Audio.sfx("error")


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover_id = ""
		_hover_tab = -1


## Sur une icône de monnaie : son nom. Sur une case (variante « bulle ») : son bonus, puis sa petite phrase.
func _get_tooltip(at_position: Vector2) -> String:
	var currency := CurrencyIcons.tooltip_at(_hits, at_position)
	if currency != "":
		_tip_id = ""
		return currency
	_tip_id = _node_at(at_position) if tip_mode == "bulle" else ""
	return _tip_of(_tip_id) if _tip_id != "" else ""


## La bulle d'une case dessinée : le bonus en rouge, puis la petite phrase (Ui.TipCard) ; la description reste dans la
## fiche du bas. Le nom d'une monnaie garde la bulle ordinaire.
func _make_custom_tooltip(for_text: String) -> Object:
	if _tip_id == "" or for_text != _tip_of(_tip_id):
		return null
	var n: Dictionary = SkillsData.by_id(_tip_id)
	return Ui.TipCard.new(PackedStringArray([String(n.get("bonus", ""))]), Ui.quip_of(n))


func _tip_of(id: String) -> String:
	var n: Dictionary = SkillsData.by_id(id)
	return Ui.tip_text(PackedStringArray([String(n.get("bonus", ""))]), Ui.quip_of(n))


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	_hits.clear()
	Sketch.rrect(self, Rect2(4.0, 4.0, size.x - 8.0, size.y - 8.0), 10.0, Access.paper(Sketch.CREAM), Sketch.INK_SOFT, Access.line_w(2.0), 3.0)
	_draw_header()
	_draw_tabs()
	if Game.branch_unlocked(_branch):
		_draw_branch_title()
		_draw_links()
		for n: Dictionary in SkillsData.nodes_of_branch(_branch):
			_draw_node(n)
	else:
		_draw_sealed()
	# fiche du bas : la case survolée, sinon celle qui a le focus clavier (le détail s'affiche aussi au focus)
	var mouse_id := _hover_id
	if _hover_id == "":
		_hover_id = _kb_node_id()
	_draw_panel()
	_hover_id = mouse_id
	if _kb_keys and has_focus():
		var list := _kb_list()
		if _kb >= 0 and _kb < list.size():
			var kr: Rect2 = list[_kb][1]
			if _kb >= SkillsData.BRANCHES.size():
				kr = kr.grow(3.0)   # case : l'anneau entoure le cerne sans le toucher
			Ui.focus_ring(self, kr, 8.0, 90.0 + _kb)


func _draw_header() -> void:
	# stock : icône + montant à droite, précédés de leur libellé (le nom de la monnaie est dans la fiche du bas et au survol)
	var right := size.x - MARGIN - 6.0
	var stock_w := CurrencyIcons.text(self, "{pn} " + Game.pn.format(), Vector2(right - STOCK_W, 38.0), STOCK_FS, Access.ink_col, HORIZONTAL_ALIGNMENT_RIGHT, STOCK_W, null, _hits)
	Sketch.title(self, STOCK_LABEL, Vector2(right - stock_w - 14.0 - 200.0, 36.0), 18, Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, 200.0)


func _draw_tabs() -> void:
	for i in SkillsData.BRANCHES.size():
		var r := _tab_rect(i)
		var active := i == _branch
		var sealed := not Game.branch_unlocked(i)
		var fill := Sketch.CREAM if active else Sketch.PAPER_DARK
		# onglets : même dessin que ceux du Registre et des Réglages (actif : crème, cerne lilas ; inactif : creux, cerne délavé)
		var stroke := Sketch.ACCENT if active else Sketch.INK_SOFT
		if i == _hover_tab and not active:
			fill = Sketch.PAPER
		Sketch.rrect(self, r, 6.0, Access.paper(fill) if active else fill, stroke, Access.line_w(2.6 if active else 1.6), 10.0 + i, false)
		var label := "Scellé" if sealed else TAB_LABELS[i]
		var col := Access.ink_col if active else Access.soft_col
		if sealed:
			col = Access.soft_col
		Sketch.text_fit(self, label, r.get_center().x, r.position.y + 23.0, 15, r.size.x - 14.0, col, Ui.title)


func _draw_branch_title() -> void:
	var b: Dictionary = SkillsData.BRANCHES[_branch]
	Sketch.title(self, String(b["name"]), Vector2(MARGIN + 6.0, 112.0), 17, Access.ink_col)
	Sketch.text(self, String(b["desc"]), Vector2(MARGIN + 6.0, 132.0), 15, Access.soft_col)
	Sketch.line(self, Vector2(MARGIN + 6.0, 118.0), Vector2(size.x - MARGIN - 6.0, 118.0), Color(Sketch.INK_SOFT, 0.35), 1.2, 4.0, 0.8)


func _draw_sealed() -> void:
	var c := Vector2(size.x * 0.5, 270.0)
	Sketch.stamp(self, "SCELLÉ", c, 30, Access.stamp_col, -0.06)
	Sketch.text(self, "Branche scellée jusqu'au cinquième Dossier Prioritaire.", c + Vector2(-300.0, 70.0), 20, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	var done := mini(Game.dossiers_done.size(), SEAL_COUNT)
	Sketch.text(self, "%d / %d restaurés" % [done, SEAL_COUNT], c + Vector2(-300.0, 98.0), 16, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, 600.0)


## Liens de l'organigramme : un seul trait opaque par lien (encre délavée s'il est acquis, pierre sinon), tracé d'un coup
## pour que les coudes ne se doublent pas. Même colonne : trait vertical ; même rangée : trait horizontal d'un bord à
## l'autre ; colonne voisine sous une autre case : le lien passe par la gouttière entre les colonnes (par la rangée, il
## soulignerait cette case et semblerait partir d'elle) ; sinon, par la gouttière au-dessus de l'enfant.
func _draw_links() -> void:
	var lw := Access.line_w(2.0)
	var nodes := SkillsData.nodes_of_branch(_branch)
	for n: Dictionary in nodes:
		var child := _cell_rect(n)
		var cp: Vector2 = n["pos"]
		var reqs: Array = n["requires"]
		for k in reqs.size():
			var parent_node: Dictionary = SkillsData.by_id(String(reqs[k]))
			if parent_node.is_empty():
				continue
			var parent := _cell_rect(parent_node)
			var pp: Vector2 = parent_node["pos"]
			var col := Sketch.INK_SOFT if Game.skill_level(String(reqs[k])) >= 1 else Sketch.STONE
			var right := cp.x > pp.x
			var pts := PackedVector2Array()
			if is_equal_approx(pp.x, cp.x):
				pts.append(Vector2(parent.get_center().x, parent.end.y))
				pts.append(Vector2(child.get_center().x, child.position.y))
			elif is_equal_approx(pp.y, cp.y):
				pts.append(Vector2(parent.end.x if right else parent.position.x, parent.get_center().y))
				pts.append(Vector2(child.position.x if right else child.end.x, child.get_center().y))
			elif absf(cp.x - pp.x) < 1.5 and _cell_taken(nodes, cp + Vector2(0.0, -1.0), pp):
				var side_a := parent.end.x if right else parent.position.x
				var gap_x := side_a + (PITCH_X - CELL_W) * (0.5 if right else -0.5)
				pts.append(Vector2(side_a, parent.get_center().y))
				pts.append(Vector2(gap_x, parent.get_center().y))
				pts.append(Vector2(gap_x, child.get_center().y))
				pts.append(Vector2(child.position.x if right else child.end.x, child.get_center().y))
			else:
				var mid_y := child.position.y - (PITCH_Y - CELL_H) * 0.5
				pts.append(Vector2(parent.get_center().x, parent.end.y))
				pts.append(Vector2(parent.get_center().x, mid_y))
				pts.append(Vector2(child.get_center().x, mid_y))
				pts.append(Vector2(child.get_center().x, child.position.y))
			draw_polyline(pts, col, lw, true)


## Une case de la branche occupe-t-elle la position `at` (autre que `except`) ?
func _cell_taken(nodes: Array, at: Vector2, except: Vector2) -> bool:
	if at.is_equal_approx(except):
		return false
	for m: Dictionary in nodes:
		if (m["pos"] as Vector2).is_equal_approx(at):
			return true
	return false


func _draw_node(n: Dictionary) -> void:
	var id := String(n["id"])
	var r := _cell_rect(n)
	var lvl := Game.skill_level(id)
	var max_lvl := int(n["max_level"])
	var maxed := lvl >= max_lvl
	var avail := Game.skill_available(id)
	var buyable := Game.can_buy_skill(id)
	var hovered := id == _hover_id
	var sd := 30.0 + float(id.hash() % 50)

	var fill := Sketch.CREAM
	var stroke := Sketch.INK
	var w := 2.5
	var name_col := Access.ink_col
	var sub_col: Color = Access.soft_col
	if not avail:
		fill = Sketch.PAPER_DARK
		stroke = Sketch.STONE
		w = 1.8
		name_col = Access.soft_col
		sub_col = Access.soft_col
	elif maxed:
		fill = Sketch.PAPER
	if hovered and avail and not maxed:
		fill = fill.lightened(0.25)

	# achetable : UN seul cerne lilas, plus épais (le coût passe aussi en lilas : la couleur ne porte pas seule l'info)
	if buyable:
		stroke = Sketch.ACCENT
		w = 3.0
	# case ouverte : en relief (ombre douce en bas à droite) ; verrouillée : à plat, comme un bouton éteint
	Sketch.rrect(self, r, 6.0, Access.paper(fill) if avail else fill, stroke, Access.line_w(w), sd, avail)

	var node_name := String(n["name"])
	Sketch.text(self, node_name, Vector2(r.position.x + 10.0, r.position.y + 22.0), Sketch.fit_size(Ui.body, node_name, 17, r.size.x - 20.0, 13), name_col)
	Sketch.text(self, "Niv. %d/%d" % [lvl, max_lvl], Vector2(r.position.x + 10.0, r.position.y + 44.0), 15, sub_col)
	var floor_missing := Game.skill_floor_missing(id)
	if maxed:
		Sketch.stamp(self, "COMPLET", Vector2(r.end.x - 52.0, r.end.y - 16.0), 14, Access.stamp_col, -0.07)
	elif floor_missing >= 0 and Game.branch_unlocked(int(n["branch"])):
		# compétence d'un étage pas encore acheté : comme un étage verrouillé, « Requiert : … » à la place du coût
		var req := "Requiert : %s" % String(FloorsData.FLOORS[floor_missing]["short"])
		Sketch.text(self, req, Vector2(r.position.x, r.position.y + 44.0), Sketch.fit_size(Ui.body, req, 15, r.size.x - 90.0, 12), Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 10.0)
	else:
		var cost_col := sub_col
		if avail and not buyable:
			cost_col = Access.soft_col
		elif buyable:
			cost_col = Access.accent_col
		CurrencyIcons.text(self, "{pn} " + Game.skill_cost(id).format(), Vector2(r.position.x, r.position.y + 44.0), 15, cost_col, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 10.0, null, _hits)


func _draw_panel() -> void:
	Sketch.rrect(self, PANEL, 8.0, Access.paper(Sketch.PAPER), Sketch.INK_SOFT, Access.line_w(1.8), 77.0)
	var x := PANEL.position.x + 16.0
	var y := PANEL.position.y
	if _hover_id == "" or not Game.branch_unlocked(_branch):
		# phrase d'explication : le nom reste écrit, suivi de son icône (c'est elle qui figure sur chaque case)
		var intro: Array[String] = [
			"Les compétences se paient en Poussière de nostalgie {pn}, gagnée en réparant des objets à l'Atelier.",
			"Ce qui est appris reste appris, même après une réincarnation. C'est écrit quelque part.",
			"Un clic, un niveau. Le Bureau ne rembourse pas, il encourage.",
		]
		for k in intro.size():
			CurrencyIcons.text(self, intro[k], Vector2(x, y + 36.0 + 28.0 * k), CurrencyIcons.fit_size(intro[k], 17, PANEL.size.x - 32.0), Access.soft_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)
		return
	var n: Dictionary = SkillsData.by_id(_hover_id)
	if n.is_empty():
		return
	var w := PANEL.size.x - 32.0   # 764 px utiles
	var node_name := String(n["name"])
	Sketch.title(self, node_name, Vector2(x, y + 26.0), 17, Access.ink_col)
	# l'effet actuel, à droite du nom
	var eff := Typewriter.nbsp("Effet actuel : " + _effects_text(n, Game.skill_level(_hover_id)))
	var eff_w := w - Ui.title.get_string_size(node_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x - 24.0
	Sketch.text(self, eff, Vector2(x, y + 26.0), Sketch.fit_size(Ui.body, eff, 15, eff_w, 12), Access.soft_col, HORIZONTAL_ALIGNMENT_RIGHT, w)
	# puis le bonus en rouge, la description, le prix ; chaque ligne se réduit (jusqu'à 13 px) plutôt que de déborder
	var lines := fiche_lines(_hover_id)
	for k in lines.size():
		var s := Typewriter.nbsp(String(lines[k][0]))
		CurrencyIcons.text(self, s, Vector2(x, y + 50.0 + 24.0 * k), CurrencyIcons.fit_size(s, FICHE_FS, w, 13), lines[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, null, _hits)


## Lignes de la fiche du bas pour la case `id`, sous son nom (l'effet actuel est à droite du nom) : [texte, couleur].
## Le bonus d'abord, court, en rouge ; puis la description, à l'encre ; puis le prix ou l'état de la case.
func fiche_lines(id: String) -> Array:
	var n: Dictionary = SkillsData.by_id(id)
	if n.is_empty():
		return []
	var last := ""
	var last_col: Color = Access.soft_col
	if Game.skill_level(id) >= int(n["max_level"]):
		last = "Niveau maximum. Tu peux poser le crayon."
	elif not Game.skill_available(id):
		last = "Verrouillé. Requiert : " + _requires_text(n)
	else:
		last = "Prochain niveau : {pn} %s" % Game.skill_cost(id).format()
		if Game.can_buy_skill(id):
			last_col = Access.accent_col
		else:
			last += ". Encore quelques réparations à faire."
	return [[String(n.get("bonus", "")), Access.stamp_col], [String(n["desc"]), Access.ink_col], [last, last_col]]


func _requires_text(n: Dictionary) -> String:
	var names: Array[String] = []
	var f := Game.skill_floor_missing(String(n["id"]))
	if f >= 0:
		names.append("%s (%s)" % [String(FloorsData.FLOORS[f]["name"]), String(FloorsData.FLOORS[f]["short"])])
	for rid in n["requires"]:
		if Game.skill_level(String(rid)) < 1:
			var rn: Dictionary = SkillsData.by_id(String(rid))
			if not rn.is_empty():
				names.append(String(rn["name"]))
	return ", ".join(names) if not names.is_empty() else "une branche débloquée"


func _effects_text(n: Dictionary, lvl: int) -> String:
	if lvl <= 0:
		return "aucun"
	var parts: Array[String] = []
	for e: Dictionary in n["effects"]:
		var stat := String(e["stat"])
		var info: Array = STAT_INFO.get(stat, [stat, "num"])
		var v := float(e["per_level"])
		var kind := String(info[1])
		var label := String(info[0])
		if kind == "flag":
			parts.append(label + " actif")
		elif String(e["mode"]) == "mul":
			parts.append(("×%.2f %s" % [pow(v, lvl), label]).replace(".", ","))
		elif kind == "pct" or kind == "pct_extra":
			parts.append("+%.0f %% %s" % [v * lvl * 100.0, label])
		elif kind == "pct_fine":
			parts.append(("+%.1f %% %s" % [v * lvl * 100.0, label]).replace(".", ","))
		elif kind == "dec":
			parts.append(("+%.2f %s" % [v * lvl, label]).replace(".", ","))
		else:
			parts.append("+%.0f %s" % [v * lvl, label])
	return ", ".join(parts)
