extends Control
## MapView: the drawn world map of Veyra (Stage 22, extended in Stages 24-25).
## Shows discovered areas, the current area and links between areas.
## Click / tap an unlocked node to travel there. Locked nodes show why.

signal node_chosen(id: String)

var nodes: Array = []
var links: Array = []
var disc: Dictionary = {}
var unlocked: Dictionary = {}
var notes: Dictionary = {}
var current := ""
var hover_id := ""

const AREA_COL := {
	"village": Color(0.95, 0.8, 0.45),
	"forest": Color(0.5, 0.85, 0.5),
	"yard": Color(0.85, 0.72, 0.45),
	"ruins": Color(0.45, 0.72, 1.0),
	"caves": Color(0.95, 0.55, 0.3),
	"veilgate": Color(0.68, 0.55, 0.98),
	"temple": Color(0.82, 0.9, 1.0),
}

func setup(nodes_arr: Array, links_arr: Array, disc_d: Dictionary, current_id: String, unlocked_d: Dictionary = {}, notes_d: Dictionary = {}) -> void:
	nodes = nodes_arr
	links = links_arr
	disc = disc_d
	unlocked = unlocked_d
	notes = notes_d
	current = current_id
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _is_hidden(n: Array) -> bool:
	return n.size() > 5 and int(n[5]) == 1

func _node_at(p: Vector2) -> int:
	for i in nodes.size():
		if _is_hidden(nodes[i]):
			continue
		if p.distance_to(_node_pos(i)) <= 22.0:
			return i
	return -1

func is_open_node(i: int) -> bool:
	var id := str(nodes[i][0])
	return bool(disc.get(id, false)) and bool(unlocked.get(id, true))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var i := _node_at(event.position)
		hover_id = str(nodes[i][0]) if i >= 0 else ""
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var j := _node_at(event.position)
		if j >= 0 and is_open_node(j):
			node_chosen.emit(str(nodes[j][0]))

func _node_pos(i: int) -> Vector2:
	var n: Array = nodes[i]
	var w: float = max(1.0, size.x)
	var h: float = max(1.0, size.y)
	var nx: float = float(n[2]) / 300.0
	var ny: float = float(n[3]) / 180.0
	return Vector2(26.0 + nx * (w - 52.0), 16.0 + ny * (h - 58.0))

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	# parchment-dark backdrop
	draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.08, 0.15, 0.92))
	draw_rect(Rect2(0, 0, w, h), Color(0.45, 0.42, 0.62, 0.55), false, 1.5)
	var font := get_theme_default_font()
	if font == null or nodes.is_empty():
		return
	# links
	for l in links:
		var a: int = int(l[0])
		var b: int = int(l[1])
		if a < 0 or b < 0 or a >= nodes.size() or b >= nodes.size():
			continue
		if _is_hidden(nodes[a]) or _is_hidden(nodes[b]):
			continue
		var pa := _node_pos(a)
		var pb := _node_pos(b)
		var open_ab: bool = bool(disc.get(str(nodes[a][0]), false)) and bool(disc.get(str(nodes[b][0]), false))
		draw_line(pa, pb, Color(0.75, 0.72, 0.95, 0.75) if open_ab else Color(0.4, 0.4, 0.5, 0.4), 2.0, true)
	# nodes
	for i in nodes.size():
		var n: Array = nodes[i]
		if _is_hidden(n):
			continue
		var id := str(n[0])
		var nm := str(n[1])
		var p := _node_pos(i)
		var seen: bool = bool(disc.get(id, false))
		var open_now: bool = bool(unlocked.get(id, true))
		var is_open: bool = seen and open_now
		var col: Color = AREA_COL.get(id, Color(0.8, 0.8, 0.8))
		if not is_open:
			col = Color(0.3, 0.3, 0.36)
		if id == current:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)
			draw_arc(p, 21.0 + pulse * 2.0, 0.0, TAU, 32, Color(1.0, 0.95, 0.7, 0.85), 2.0, true)
		draw_circle(p, 16.0, col.darkened(0.45))
		draw_circle(p, 13.5, col)
		if not is_open:
			draw_arc(p, 9.0, 0.0, TAU, 20, Color(0.12, 0.12, 0.16, 0.9), 2.5, true)
			draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), Color(0.12, 0.12, 0.16, 0.9), 2.5, true)
			draw_line(p + Vector2(6, -6), p + Vector2(-6, 6), Color(0.12, 0.12, 0.16, 0.9), 2.5, true)
		else:
			var letter := nm.substr(0, 1).to_upper()
			draw_string(font, p + Vector2(-24.0, 4.5), letter, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 13, Color(0.08, 0.08, 0.12))
		var label := nm
		if not seen:
			label = nm + " (?)"
		elif not open_now:
			label = nm + " (locked)"
		if id == current:
			label += " - you"
		var lcol := Color(1.0, 0.9, 0.55) if id == current else (Color(1, 1, 1) if is_open else Color(0.62, 0.62, 0.7))
		# Lumen Hollow and the Training Yard share the same map column: put the village
		# label above its node so the two labels never overlap (Stage 22).
		# Stage 26: Skyward Temple sits above The Veil Gate, so its label goes above the
		# node and the Veil Gate label goes below it.
		var ly: float = p.y - 21.0 if id in ["village", "temple"] else p.y + 31.0
		draw_string(font, Vector2(p.x - 70.0, ly), label, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 10, lcol)
	# hovered locked node: show the reason under the map
	if hover_id != "":
		var hn := ""
		for n2 in nodes:
			if str(n2[0]) == hover_id:
				hn = str(n2[1])
		if bool(disc.get(hover_id, false)) and not bool(unlocked.get(hover_id, true)):
			var note := str(notes.get(hover_id, "Locked."))
			draw_string(font, Vector2(8.0, h - 6.0), hn + ": " + note, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 9, Color(1.0, 0.8, 0.6))
