extends Control
## MapView: the drawn world map of Veyra.
## Visually: coast and sea, a river and lake, forests, mountains, fields, roads,
## bridges and landmark-style node icons for each playable area.
## Functionally: every drawn node is a real playable area, roads match real doors,
## hidden interior nodes are not drawn, and tapped nodes travel only when the
## area is discovered and unlocked. States: current, visited, unvisited (found
## but not entered yet), locked (found, progression blocks it) and unknown
## (not yet discovered / future region).

signal node_chosen(id: String)

var nodes: Array = []
var links: Array = []
var disc: Dictionary = {}
var visited: Dictionary = {}
var unlocked: Dictionary = {}
var notes: Dictionary = {}
var current := ""
var hover_id := ""

const AREA_COL := {
	"village": Color(0.95, 0.8, 0.45),
	"forest": Color(0.5, 0.85, 0.5),
	"yard": Color(0.88, 0.74, 0.45),
	"ruins": Color(0.45, 0.72, 1.0),
	"caves": Color(0.95, 0.55, 0.3),
	"veilgate": Color(0.68, 0.55, 0.98),
	"temple": Color(0.82, 0.9, 1.0),
}

func setup(nodes_arr: Array, links_arr: Array, disc_d: Dictionary, current_id: String, unlocked_d: Dictionary = {}, notes_d: Dictionary = {}, visited_d: Dictionary = {}) -> void:
	nodes = nodes_arr
	links = links_arr
	disc = disc_d
	visited = visited_d
	unlocked = unlocked_d
	notes = notes_d
	current = current_id
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _is_hidden(n: Array) -> bool:
	return n.size() > 5 and int(n[5]) == 1

func _node_pos(i: int) -> Vector2:
	var n: Array = nodes[i]
	return _map_pos(float(n[2]), float(n[3]))

func _map_rect() -> Rect2:
	# The map art sits above a reserved footer strip (note line + legend).
	return Rect2(8.0, 8.0, max(1.0, size.x - 16.0), max(40.0, size.y - 44.0))

func _map_pos(nx: float, ny: float) -> Vector2:
	var r := _map_rect()
	return Vector2(r.position.x + 26.0 + (nx / 300.0) * max(1.0, r.size.x - 52.0), r.position.y + 18.0 + (ny / 180.0) * max(1.0, r.size.y - 44.0))

func _node_at(p: Vector2) -> int:
	for i in nodes.size():
		if _is_hidden(nodes[i]):
			continue
		if p.distance_to(_node_pos(i)) <= 24.0:
			return i
	return -1

func _state_of(i: int) -> String:
	var id := str(nodes[i][0])
	if not bool(disc.get(id, false)):
		return "unknown"
	if not bool(unlocked.get(id, true)):
		return "locked"
	if bool(visited.get(id, false)) or id == current:
		return "visited"
	return "unvisited"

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

# ------------------------------------------------------------------ terrain art
func _terrain() -> void:
	var w: float = size.x
	var h: float = size.y
	# parchment-dark backdrop
	draw_rect(Rect2(0, 0, w, h), Color(0.06, 0.09, 0.14, 0.96))
	# land plate
	var land := PackedVector2Array([
		_map_pos(0, 6), _map_pos(120, 0), _map_pos(262, 0), _map_pos(284, 26),
		_map_pos(286, 88), _map_pos(268, 128), _map_pos(238, 156), _map_pos(190, 168),
		_map_pos(120, 178), _map_pos(30, 180), _map_pos(0, 172)])
	draw_colored_polygon(land, Color(0.16, 0.25, 0.18, 1.0))
	# coast / sea on the right and bottom-right
	var sea := PackedVector2Array([
		_map_pos(284, 0), _map_pos(300, 0), _map_pos(300, 180), _map_pos(214, 180),
		_map_pos(236, 168), _map_pos(262, 146), _map_pos(280, 112), _map_pos(286, 70)])
	draw_colored_polygon(sea, Color(0.10, 0.26, 0.42, 1.0))
	draw_polyline(PackedVector2Array([_map_pos(284, 26), _map_pos(286, 70), _map_pos(280, 112),
		_map_pos(262, 146), _map_pos(236, 168), _map_pos(214, 180)]), Color(0.55, 0.8, 0.95, 0.55), 1.5, true)
	# waves
	for wp in [[291, 40], [292, 88], [282, 130], [256, 160], [232, 172], [270, 62], [287, 154]]:
		var p := _map_pos(float(wp[0]), float(wp[1]))
		draw_arc(p, 4.0, PI * 1.1, PI * 1.9, 8, Color(0.65, 0.85, 1.0, 0.5), 1.2, true)
	# fields around Lumen Hollow and the Training Yard
	for fp in [[52, 100, 26, 20], [48, 150, 24, 18]]:
		var c := _map_pos(float(fp[0]), float(fp[1]))
		draw_rect(Rect2(c.x - float(fp[2]) * 0.5, c.y - float(fp[3]) * 0.5, float(fp[2]), float(fp[3])), Color(0.38, 0.42, 0.22, 0.75), true)
		draw_rect(Rect2(c.x - float(fp[2]) * 0.5, c.y - float(fp[3]) * 0.5, float(fp[2]), float(fp[3])), Color(0.6, 0.62, 0.35, 0.5), false, 1.0)
	# forest canopy around Whisperwood
	var forest_pts := [[126, 52], [142, 44], [162, 50], [180, 68], [118, 82], [136, 96], [166, 94], [188, 88], [150, 70], [108, 66], [198, 74]]
	for fp in forest_pts:
		var p := _map_pos(float(fp[0]), float(fp[1]))
		draw_circle(p, 13.0, Color(0.12, 0.33, 0.16, 0.95))
		draw_circle(p + Vector2(-2, -3), 9.0, Color(0.18, 0.45, 0.22, 0.95))
		draw_circle(p + Vector2(2, -5), 5.0, Color(0.26, 0.56, 0.28, 0.9))
	# river from the northern hills through the lake by the ruins to the sea
	var river := PackedVector2Array([_map_pos(166, 0), _map_pos(172, 34), _map_pos(190, 64),
		_map_pos(206, 84), _map_pos(224, 98), _map_pos(246, 104), _map_pos(266, 112), _map_pos(284, 118)])
	draw_polyline(river, Color(0.13, 0.34, 0.55, 1.0), 4.0, true)
	draw_polyline(river, Color(0.35, 0.62, 0.85, 0.8), 1.6, true)
	# lake by the Sunken Ruins and the Veil Gate
	var lake_c := _map_pos(224, 100)
	draw_circle(lake_c, 13.0, Color(0.13, 0.34, 0.55, 1.0))
	draw_circle(lake_c + Vector2(-2, -1), 10.0, Color(0.22, 0.48, 0.72, 0.95))
	draw_arc(lake_c, 6.0, PI * 1.1, PI * 1.9, 8, Color(0.7, 0.88, 1.0, 0.6), 1.2, true)
	# mountains behind the Ruins and Cinder Caverns
	for mt in [[150, 34, 15], [176, 40, 13], [138, 44, 11], [146, 126, 14], [170, 132, 12], [232, 62, 12], [246, 76, 10], [208, 150, 11]]:
		var c := _map_pos(float(mt[0]), float(mt[1]))
		var r := float(mt[2])
		var tri := PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(0, -r), c + Vector2(r, r * 0.7)])
		draw_colored_polygon(tri, Color(0.36, 0.34, 0.38, 0.95))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, -r * 0.35), c + Vector2(0, -r), c + Vector2(r * 0.35, -r * 0.35)]), Color(0.86, 0.9, 0.95, 0.9))
		draw_polyline(PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(0, -r), c + Vector2(r, r * 0.7)]), Color(0.16, 0.15, 0.18, 0.9), 1.2, true)
	# lava glow in the Caverns
	var lava := _map_pos(206, 140)
	draw_circle(lava, 9.0, Color(0.75, 0.28, 0.12, 0.55))
	draw_circle(lava, 4.5, Color(1.0, 0.62, 0.25, 0.85))
	# clouds / mist above the temple
	for cp in [[250, 20], [286, 28], [262, 12]]:
		draw_circle(_map_pos(float(cp[0]), float(cp[1])), 10.0, Color(0.75, 0.8, 0.95, 0.28))

func _draw_roads() -> void:
	for l in links:
		var a: int = int(l[0])
		var b: int = int(l[1])
		if a < 0 or b < 0 or a >= nodes.size() or b >= nodes.size():
			continue
		if _is_hidden(nodes[a]) or _is_hidden(nodes[b]):
			continue
		var pa := _node_pos(a)
		var pb := _node_pos(b)
		var sa := _state_of(a)
		var sb := _state_of(b)
		var known: bool = sa != "unknown" and sb != "unknown"
		var open_ab: bool = bool(disc.get(str(nodes[a][0]), false)) and bool(disc.get(str(nodes[b][0]), false)) and bool(unlocked.get(str(nodes[a][0]), true)) and bool(unlocked.get(str(nodes[b][0]), true))
		# road shoulder then the road itself; locked or unknown routes are dimmed
		if open_ab:
			draw_line(pa, pb, Color(0.30, 0.25, 0.17, 0.95), 6.0, true)
			draw_line(pa, pb, Color(0.78, 0.68, 0.46, 0.98), 3.2, true)
			draw_dashed_line(pa, pb, Color(0.95, 0.9, 0.72, 0.75), 1.2, 6.0, true)
		else:
			var col := Color(0.52, 0.5, 0.56, 0.65) if known else Color(0.4, 0.4, 0.46, 0.32)
			draw_dashed_line(pa, pb, col, 2.2, 5.0, true)
		# a small bridge where a road crosses water (Ruins to the Veil Gate over the river)
		var ia := str(nodes[a][0])
		var ib := str(nodes[b][0])
		if (ia == "ruins" and ib == "veilgate") or (ia == "veilgate" and ib == "ruins"):
			var mid := (pa + pb) * 0.5
			var dir := (pb - pa).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			var quad := PackedVector2Array([mid - dir * 8.0 - nrm * 5.0, mid + dir * 8.0 - nrm * 5.0,
				mid + dir * 8.0 + nrm * 5.0, mid - dir * 8.0 + nrm * 5.0])
			draw_colored_polygon(quad, Color(0.52, 0.38, 0.24, 1.0))
			for k in 3:
				var off := -5.0 + k * 5.0
				draw_line(mid + dir * off - nrm * 5.0, mid + dir * off + nrm * 5.0, Color(0.28, 0.2, 0.12, 0.9), 1.4, true)

func _draw_node_icon(id: String, p: Vector2, col: Color, dark: bool) -> void:
	var ink := Color(0.09, 0.08, 0.12, 0.9) if not dark else Color(0.5, 0.5, 0.58, 0.8)
	match id:
		"village":
			draw_rect(Rect2(p.x - 6.0, p.y - 1.0, 12.0, 7.5), ink, true)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -1), p + Vector2(0, -8), p + Vector2(8, -1)]), ink)
			draw_rect(Rect2(p.x - 1.5, p.y + 2.0, 3.0, 4.5), col.darkened(0.35), true)
		"yard":
			draw_line(p + Vector2(-6, 6), p + Vector2(6, -6), ink, 2.4, true)
			draw_line(p + Vector2(-6, -6), p + Vector2(6, 6), ink, 2.4, true)
			draw_circle(p + Vector2(-5, 5), 2.0, ink)
			draw_circle(p + Vector2(5, 5), 2.0, ink)
		"forest":
			draw_rect(Rect2(p.x - 1.5, p.y + 2.0, 3.0, 6.0), ink, true)
			draw_circle(p + Vector2(0, -4), 6.0, ink)
			draw_circle(p + Vector2(-4, 0), 4.5, ink)
			draw_circle(p + Vector2(4, 0), 4.5, ink)
		"ruins":
			for cx in [-6, 0, 6]:
				draw_rect(Rect2(p.x + float(cx) - 1.6, p.y - 5.0, 3.2, 10.0), ink, true)
			draw_rect(Rect2(p.x - 8.0, p.y - 7.0, 16.0, 2.6), ink, true)
			draw_rect(Rect2(p.x - 8.0, p.y + 4.0, 16.0, 2.6), ink, true)
		"caves":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 5), p + Vector2(-1, -7), p + Vector2(8, 5)]), ink)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3.5, 5), p + Vector2(0, -1.5), p + Vector2(3.5, 5)]), col.darkened(0.2))
			draw_circle(p + Vector2(0, 2.5), 1.6, Color(1.0, 0.7, 0.3, 0.95))
		"veilgate":
			draw_rect(Rect2(p.x - 7.0, p.y - 4.0, 3.2, 10.0), ink, true)
			draw_rect(Rect2(p.x + 3.8, p.y - 4.0, 3.2, 10.0), ink, true)
			draw_arc(p + Vector2(0, -3.0), 5.4, PI, TAU, 10, ink, 2.8, true)
		"temple":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 6), p + Vector2(-5, 0), p + Vector2(-3, 0), p + Vector2(0, -7), p + Vector2(3, 0), p + Vector2(5, 0), p + Vector2(8, 6)]), ink)
			draw_circle(p + Vector2(0, -1.0), 1.7, col.lightened(0.2))
		_:
			draw_circle(p, 3.5, ink)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	_terrain()
	var font := get_theme_default_font()
	if font == null or nodes.is_empty():
		draw_rect(Rect2(0, 0, w, h), Color(0.45, 0.42, 0.62, 0.55), false, 1.5)
		return
	_draw_roads()
	# nodes
	for i in nodes.size():
		var n: Array = nodes[i]
		if _is_hidden(n):
			continue
		var id := str(n[0])
		var nm := str(n[1])
		var p := _node_pos(i)
		var st := _state_of(i)
		var is_open: bool = st == "visited" or st == "unvisited"
		var col: Color = AREA_COL.get(id, Color(0.8, 0.8, 0.8))
		var ring_col := Color(0.08, 0.08, 0.12, 0.95)
		if st == "unknown":
			col = Color(0.26, 0.28, 0.34)
			ring_col = Color(0.4, 0.42, 0.5, 0.8)
		elif st == "locked":
			col = Color(0.42, 0.43, 0.5)
			ring_col = Color(0.3, 0.24, 0.26, 0.95)
		if id == current:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)
			draw_arc(p, 23.0 + pulse * 2.5, 0.0, TAU, 36, Color(1.0, 0.95, 0.7, 0.85), 2.2, true)
		# drop shadow, ring, body
		draw_circle(p + Vector2(0, 2.5), 18.0, Color(0.0, 0.0, 0.0, 0.35))
		draw_circle(p, 18.0, ring_col)
		draw_circle(p, 15.5, col.darkened(0.38) if is_open else col.darkened(0.2))
		draw_circle(p, 13.5, col)
		if st == "unknown":
			draw_string(font, p + Vector2(-24.0, 5.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 14, Color(0.72, 0.75, 0.85))
		elif st == "locked":
			# padlock
			draw_rect(Rect2(p.x - 5.5, p.y - 1.0, 11.0, 8.5), Color(0.13, 0.12, 0.16, 0.95), true)
			draw_arc(p + Vector2(0, -1.0), 4.0, PI, TAU, 10, Color(0.13, 0.12, 0.16, 0.95), 2.2, true)
			draw_circle(p + Vector2(0, 3.0), 1.6, col.lightened(0.25))
		else:
			_draw_node_icon(id, p, col, false)
			if st == "visited" and id != current:
				# small "visited" tick badge
				draw_circle(p + Vector2(13.0, -12.0), 5.0, Color(0.16, 0.5, 0.3, 1.0))
				draw_line(p + Vector2(10.6, -12.0), p + Vector2(12.4, -9.8), Color(1, 1, 1), 1.6, true)
				draw_line(p + Vector2(12.4, -9.8), p + Vector2(15.6, -14.2), Color(1, 1, 1), 1.6, true)
		# label
		var label := nm
		if st == "unknown":
			label = nm + " (?)"
		elif st == "locked":
			label = nm + " (locked)"
		if id == current:
			label += " - you"
		var lcol := Color(1.0, 0.9, 0.55) if id == current else (Color(1, 1, 1) if is_open else Color(0.66, 0.66, 0.74))
		var ly: float = p.y - 25.0 if id in ["village", "forest", "ruins", "temple"] else p.y + 32.0
		if id == "caves":
			ly = p.y + 32.0
		if id == "veilgate":
			ly = p.y - 25.0
		if id == "yard":
			ly = p.y + 32.0
		draw_string(font, Vector2(p.x - 78.0, ly), label, HORIZONTAL_ALIGNMENT_CENTER, 156.0, 10, lcol)
	# hovered node note
	if hover_id != "":
		var hn := ""
		for n2 in nodes:
			if str(n2[0]) == hover_id:
				hn = str(n2[1])
		var line := ""
		if bool(disc.get(hover_id, false)) and not bool(unlocked.get(hover_id, true)):
			line = hn + ": " + str(notes.get(hover_id, "Locked."))
		elif bool(disc.get(hover_id, false)):
			line = hn + "  -  tap to travel"
		else:
			line = hn + ": undiscovered region"
		draw_string(font, Vector2(10.0, h - 26.0), line, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 9, Color(1.0, 0.86, 0.62))
	elif current != "":
		var cn := ""
		for n3 in nodes:
			if str(n3[0]) == current:
				cn = str(n3[1])
		draw_string(font, Vector2(10.0, h - 26.0), "You are in " + cn + ". Tap a discovered area to travel.", HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 9, Color(0.8, 0.85, 1.0))
	# legend
	var ly2 := h - 10.0
	var lx := 10.0
	draw_line(Vector2(8.0, h - 39.0), Vector2(w - 8.0, h - 39.0), Color(0.45, 0.42, 0.62, 0.45), 1.0)
	for item in [["You", Color(1.0, 0.92, 0.6)], ["Visited", Color(0.5, 0.85, 0.55)], ["Unvisited", Color(0.45, 0.72, 1.0)], ["Locked", Color(0.5, 0.5, 0.58)], ["Unknown", Color(0.28, 0.3, 0.36)]]:
		draw_circle(Vector2(lx + 4.0, ly2 - 3.0), 4.0, item[1])
		draw_string(font, Vector2(lx + 11.0, ly2), str(item[0]), HORIZONTAL_ALIGNMENT_LEFT, 60.0, 8, Color(0.86, 0.88, 0.96))
		lx += 11.0 + font.get_string_size(str(item[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 9.0
	draw_rect(Rect2(0, 0, w, h), Color(0.45, 0.42, 0.62, 0.6), false, 1.5)
