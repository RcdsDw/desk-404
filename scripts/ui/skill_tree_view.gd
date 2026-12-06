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

const TAB_LABELS: Array[String] = ["Logistique", "Bureaucratie", "Empathie", "Branche cachée"]

# stat -> [libellé, type]. Types : pct (add affiché en %), num, mul, flag
const STAT_INFO := {
	"reveal_chance": ["de chances de révéler l'objet", "pct"],
	"auto_pick_level": ["niveau de bras mécanique", "num"],
	"spawn_delay_mult": ["sur le délai entre deux âmes", "mul"],
	"grind_unclaimed": ["Flux Tendu", "flag"],
	"offline_eff": ["d'efficacité hors-ligne", "pct"],
	"compound_rate": ["de production par minute sans dépense", "pct"],
	"double_stamp_chance": ["de chances de double tampon", "pct"],
	"all_floors_bonus": ["de production par autre étage", "pct"],
	"repair_cost_mult": ["sur le coût des réparations", "mul"],
	"combo_max": ["au plafond du combo", "num"],
	"rare_soul_chance": ["sur la chance de Dossier Prioritaire", "mul"],
	"catharsis": ["Catharsis", "flag"],
	"prod_mult": ["sur la production", "mul"],
	"reward_mult": ["sur la récompense des âmes", "mul"],
	"repair_speed_mult": ["sur la vitesse de réparation", "mul"],
	"pn_gain_mult": ["sur la Poussière gagnée", "mul"],
	"tk_gain_mult": ["sur les Tampons Karmiques", "mul"],
}

var _branch: int = 0
var _hover_id: String = ""
var _hover_tab: int = -1
var _kb: int = -1            # élément sous le clavier dans `_kb_list()` (onglets d'abord, puis cases de la branche)
var _redraw_acc: float = 0.0
var _kb_keys: bool = false   # true : on navigue au clavier (anneau visible, fiche de la case sous le clavier)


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
				Audio.sfx("click")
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
				Audio.sfx("click")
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


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	Sketch.rrect(self, Rect2(4.0, 4.0, size.x - 8.0, size.y - 8.0), 10.0, Sketch.CREAM, Sketch.INK_SOFT, 2.0, 3.0)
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
				kr = kr.grow(3.0)   # case : un cran au-delà du halo « achetable » (grow 4)
			Ui.focus_ring(self, kr, 8.0, 90.0 + _kb)


func _draw_header() -> void:
	Sketch.title(self, "Poussière de nostalgie en stock", Vector2(MARGIN + 6.0, 36.0), 18, Access.soft_col)
	# largeur 420 (le titre à gauche s'arrête vers x 360) et réduction si le nombre est très grand : jamais de débord à droite
	var stock := Game.pn.format() + " Poussière de nostalgie"
	var stock_fs := Sketch.fit_size(Ui.body, stock, 26, 420.0)
	Sketch.text(self, stock, Vector2(size.x - MARGIN - 6.0 - 420.0, 38.0), stock_fs, Sketch.INK, HORIZONTAL_ALIGNMENT_RIGHT, 420.0)


func _draw_tabs() -> void:
	for i in SkillsData.BRANCHES.size():
		var r := _tab_rect(i)
		var active := i == _branch
		var sealed := not Game.branch_unlocked(i)
		var fill := Sketch.CREAM if active else Sketch.PAPER_DARK
		var stroke := Sketch.ACCENT if active else Sketch.STONE
		if i == _hover_tab and not active:
			fill = Sketch.PAPER
		Sketch.rrect(self, r, 6.0, fill, stroke, 2.6 if active else 1.8, 10.0 + i, false)
		var label := "Scellé" if sealed else TAB_LABELS[i]
		var col := Sketch.INK if active else Access.soft_col
		if sealed:
			col = Access.soft_col
		Sketch.text_fit(self, label, r.get_center().x, r.position.y + 23.0, 15, r.size.x - 14.0, col, Ui.title)


func _draw_branch_title() -> void:
	var b: Dictionary = SkillsData.BRANCHES[_branch]
	Sketch.title(self, String(b["name"]), Vector2(MARGIN + 6.0, 112.0), 17, Sketch.INK)
	Sketch.text(self, String(b["desc"]), Vector2(MARGIN + 6.0, 132.0), 15, Access.soft_col)
	Sketch.line(self, Vector2(MARGIN + 6.0, 118.0), Vector2(size.x - MARGIN - 6.0, 118.0), Color(Sketch.INK_SOFT, 0.35), 1.2, 4.0, 0.8)


func _draw_sealed() -> void:
	var c := Vector2(size.x * 0.5, 270.0)
	Sketch.stamp(self, "SCELLÉ", c, 30, Color(Sketch.STONE, 0.9), -0.06)
	Sketch.text(self, "Dossier scellé : restaure 5 dossiers prioritaires", c + Vector2(-300.0, 70.0), 20, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
	var done := mini(Game.dossiers_done.size(), SEAL_COUNT)
	Sketch.text(self, "%d / %d restaurés" % [done, SEAL_COUNT], c + Vector2(-300.0, 98.0), 16, Access.soft_col, HORIZONTAL_ALIGNMENT_CENTER, 600.0)


func _draw_links() -> void:
	for n: Dictionary in SkillsData.nodes_of_branch(_branch):
		var child := _cell_rect(n)
		var reqs: Array = n["requires"]
		for k in reqs.size():
			var parent_node: Dictionary = SkillsData.by_id(String(reqs[k]))
			if parent_node.is_empty():
				continue
			var parent := _cell_rect(parent_node)
			var a := Vector2(parent.position.x + parent.size.x * 0.5, parent.end.y)
			var b := Vector2(child.position.x + child.size.x * 0.5, child.position.y)
			var done := Game.skill_level(String(reqs[k])) >= 1
			var col := Color(Sketch.INK, 0.75) if done else Color(Sketch.STONE, 0.8)
			var mid_y := b.y - 6.0
			var sd := 20.0 + float(k)
			if absf(a.x - b.x) < 1.0:
				Sketch.line(self, a, b, col, 2.0, sd, 0.8)
			else:
				Sketch.line(self, a, Vector2(a.x, mid_y), col, 2.0, sd, 0.8)
				Sketch.line(self, Vector2(a.x, mid_y), Vector2(b.x, mid_y), col, 2.0, sd + 3.0, 0.8)
				Sketch.line(self, Vector2(b.x, mid_y), b, col, 2.0, sd + 5.0, 0.4)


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
	var name_col := Sketch.INK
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

	if buyable:
		Sketch.rrect(self, r.grow(4.0), 8.0, Sketch.CLEAR, Color(Sketch.ACCENT, 0.7), 2.0, sd + 1.0)
		stroke = Sketch.ACCENT
		w = 3.0
	Sketch.rrect(self, r, 6.0, fill, stroke, w, sd, false)

	var node_name := String(n["name"])
	Sketch.text(self, node_name, Vector2(r.position.x + 10.0, r.position.y + 22.0), Sketch.fit_size(Ui.body, node_name, 17, r.size.x - 20.0, 13), name_col)
	Sketch.text(self, "Niv. %d/%d" % [lvl, max_lvl], Vector2(r.position.x + 10.0, r.position.y + 44.0), 15, sub_col)
	if maxed:
		Sketch.stamp(self, "COMPLET", Vector2(r.end.x - 52.0, r.end.y - 16.0), 14, Access.accent_col, -0.07)
	else:
		var cost_col := sub_col
		if avail and not buyable:
			cost_col = Access.soft_col
		elif buyable:
			cost_col = Access.accent_col
		Sketch.text(self, Game.skill_cost(id).format() + " Poussière", Vector2(r.position.x, r.position.y + 44.0), 15, cost_col, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 10.0)


func _draw_panel() -> void:
	Sketch.rrect(self, PANEL, 8.0, Sketch.PAPER, Sketch.INK_SOFT, 1.8, 77.0)
	var x := PANEL.position.x + 16.0
	var y := PANEL.position.y
	if _hover_id == "" or not Game.branch_unlocked(_branch):
		var intro: Array[String] = [
			"Les compétences s'achètent avec la Poussière de nostalgie, gagnée en réparant des objets à l'Atelier.",
			"Chaque niveau acheté améliore ton bureau pour toujours, même après une réincarnation.",
			"Survole une case (ou choisis-la avec les flèches) pour lire sa fiche. Clic gauche ou Entrée : acheter un niveau.",
		]
		for k in intro.size():
			Sketch.text(self, intro[k], Vector2(x, y + 36.0 + 28.0 * k), Sketch.fit_size(Ui.body, intro[k], 17, PANEL.size.x - 32.0), Access.soft_col)
		return
	var n: Dictionary = SkillsData.by_id(_hover_id)
	if n.is_empty():
		return
	var lvl := Game.skill_level(_hover_id)
	var max_lvl := int(n["max_level"])
	Sketch.title(self, String(n["name"]), Vector2(x, y + 26.0), 17, Sketch.INK)
	# chaque ligne se réduit (jusqu'à 13 px) plutôt que de déborder du cadre (764 px utiles)
	var desc := String(n["desc"])
	Sketch.text(self, desc, Vector2(x, y + 50.0), Sketch.fit_size(Ui.body, desc, 16, PANEL.size.x - 32.0, 13), Sketch.INK)
	var eff := "Effet actuel : " + _effects_text(n, lvl)
	Sketch.text(self, eff, Vector2(x, y + 74.0), Sketch.fit_size(Ui.body, eff, 16, PANEL.size.x - 32.0, 13), Access.soft_col)
	var last := ""
	if lvl >= max_lvl:
		last = "Niveau maximum atteint."
	elif not Game.skill_available(_hover_id):
		last = "Verrouillé. Requiert : " + _requires_text(n)
	else:
		last = "Prochain niveau : %s Poussière de nostalgie" % Game.skill_cost(_hover_id).format()
		if not Game.can_buy_skill(_hover_id):
			last += ". Pas assez de Poussière."
	Sketch.text(self, last, Vector2(x, y + 98.0), 16, Access.accent_col if Game.can_buy_skill(_hover_id) else Access.soft_col)


func _requires_text(n: Dictionary) -> String:
	var names: Array[String] = []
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
			parts.append("×%.2f %s" % [pow(v, lvl), label])
		elif kind == "pct":
			parts.append("+%.0f %% %s" % [v * lvl * 100.0, label])
		else:
			parts.append("+%.0f %s" % [v * lvl, label])
	return ", ".join(parts)
