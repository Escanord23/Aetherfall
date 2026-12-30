extends Control
## Stage 32: parchment inventory sheet in the style of a classic fantasy
## "Objects & equipment" screen. Drawn fully in vector art.
## Left card: hero silhouette, four equipment slots and a ribbon with name + level,
## plus a small quick-item grid. Right side: item tiles in dark metal frames,
## a detail strip with an Equip / Use button, and Shop / Inventory tabs.
## Taps are handled here; Menu.gd keeps the text list in menu.vbox in sync for
## the tests and for accessibility.

const DW := 1120.0
const DH := 640.0

const PARCH := Color(0.776, 0.667, 0.478)
const PARCH_D := Color(0.639, 0.533, 0.369)
const PARCH_DD := Color(0.353, 0.278, 0.192)
const CREAM := Color(0.925, 0.855, 0.702)
const CREAM_D := Color(0.804, 0.722, 0.553)
const INK := Color(0.235, 0.173, 0.106)
const INK_SOFT := Color(0.408, 0.318, 0.204)
const IRON_D := Color(0.102, 0.094, 0.110)
const IRON := Color(0.231, 0.227, 0.259)
const IRON_L := Color(0.510, 0.518, 0.565)
const IRON_HL := Color(0.729, 0.745, 0.800)
const TILE_BG := Color(0.196, 0.153, 0.118)
const SIL := Color(0.267, 0.180, 0.114)
const GOLD := Color(0.945, 0.769, 0.310)
const ORANGE := Color(0.855, 0.353, 0.145)
const ORANGE_L := Color(0.957, 0.494, 0.227)
const GLOW := Color(0.655, 0.580, 0.420)

# tile geometry in design units
const COLS := 5
const ROWS := 4
const TILE := 86.0
const GAP := 8.0
const GRID_X := 544.0
const GRID_Y := 130.0

# Stage 34: parchment map frame and bottom tab bar (design units)
const MAP_FRAME := Rect2(544.0, 126.0, 462.0, 386.0)
const MAP_RECT := Rect2(554.0, 136.0, 442.0, 366.0)
const TAB_MODES := ["shop", "inventory", "log", "map"]
const TAB_LABELS := ["Shop", "Inventory", "Log", "Map"]
const TAB_X0 := 140.0
const TAB_STEP := 160.0

const MAP_AREA_COL := {
	"village": Color(0.88, 0.70, 0.36),
	"forest": Color(0.52, 0.72, 0.40),
	"yard": Color(0.82, 0.66, 0.40),
	"ruins": Color(0.50, 0.66, 0.80),
	"caves": Color(0.84, 0.50, 0.30),
	"veilgate": Color(0.64, 0.54, 0.80),
	"temple": Color(0.78, 0.84, 0.90),
}

const TINTS := {
	"blade": Color("c9d2de"), "cinder_edge": Color("ff8a4a"), "gale_spear": Color("8fd8d0"), "rootscythe": Color("9a7a3c"),
	"tunic": Color("3f5f9e"), "leather": Color("a06a3c"), "barkmail": Color("6b7a3a"), "tidal_mail": Color("3f8fa8"),
	"hood": Color("5d6f8e"), "warden_helm": Color("9a9ca6"), "circlet": Color("f0c04a"), "ashen_helm": Color("7a5560"),
	"pendant": Color("e0a84a"), "ember_charm": Color("ff7a2a"), "signet": Color("5fd06a"), "tidecharm": Color("5aa8d8"),
	"warden_heart": Color("ff8a3a"), "potion": Color("e0453a"), "tonic": Color("6a8cff"), "tidepearl": Color("e8eef8"),
	"emberstone": Color("ff9a3c"), "glowleaf": Color("7fd85a"), "shard": Color("b06cff"),
	# Stage 42: Region 1 new gear.
	"pip_map": Color("e8d8a8"), "rootseed": Color("7fae4a"),
}

var model: Dictionary = {}
var on_equip: Callable
var on_use: Callable
var on_close: Callable
var on_shop: Callable
var selected: String = ""
var mode: String = "inventory"
var _action_enabled: bool = true
var _gold: int = 0
var _scale: float = 1.0
var _off: Vector2 = Vector2.ZERO
var _tile_rects: Array = []
var _quest_rects: Array = []
var _map_node_rects: Array = []
var _sel_quest: String = ""
var _sel_node: String = ""
var _hover_node: String = ""
var _nav_cb: Callable
var _travel_cb: Callable

# Stage 35: Ayla in the Bag card. Same frame space as the world sprite
# (128x160, origin at 64,80) and the same held-weapon table as Player.gd.
const HERO_KEY := "ayla_idle_down_0"
const HERO_WEAPON_PX := 3.2
const HELD_ART := {
	"spear": {"key": "wp_spear", "grip": Vector2(16, 5)},
	# The scythe blade is long; draw it a little smaller in the card so it stays
	# clear of the card frame and the slot tiles while the grip stays in her hand.
	"scythe": {"key": "wp_scythe", "grip": Vector2(15, 18), "card_scale": 0.75},
}
# Stage 44: Bag preview placement of held weapons. Each weapon is drawn resting
# upright BESIDE Ayla (never horizontally across her body) and offset just
# outside her face and torso, with the grip still next to her left hand. The
# hero frame is 4x the 32x40 pose space (same mapping as Player._grip_local).
const HERO_POSE_SCALE := 4.0
const PREVIEW_HELD := {
	"spear": {"key": "wp_spear", "grip": Vector2(16, 5), "rest_angle": -1.5707963, "card_scale": 0.82, "offset": Vector2(-10.0, 2.0)},
	"scythe": {"key": "wp_scythe", "grip": Vector2(15, 18), "rest_angle": -1.5707963, "card_scale": 0.72, "offset": Vector2(-10.0, 0.0)},
}
var _action_rect := Rect2(920.0, 537.0, 72.0, 30.0)
var _action_visible: bool = false
var _close_rect := Rect2(1060.0, 28.0, 44.0, 44.0)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func setup(m: Dictionary, equip_cb: Callable, use_cb: Callable, close_cb: Callable, shop_cb: Callable, nav_cb: Callable = Callable(), travel_cb: Callable = Callable()) -> void:
	model = m
	mode = str(model.get("mode", "inventory"))
	_gold = int(model.get("gold", 0))
	on_equip = equip_cb
	on_use = use_cb
	on_close = close_cb
	on_shop = shop_cb
	_nav_cb = nav_cb
	_travel_cb = travel_cb
	_hover_node = ""
	if mode == "log" or mode == "map":
		selected = ""
	else:
		var entries: Array = model.get("grid", [])
		var still := false
		for e in entries:
			var ed: Dictionary = e
			if str(ed.get("id", "")) == selected:
				still = true
		if not still:
			selected = ""
	if mode == "log":
		var still_q := false
		for e in model.get("grid", []):
			if str((e as Dictionary).get("id", "")) == _sel_quest:
				still_q = true
		if not still_q:
			_sel_quest = ""
	if mode == "map":
		var still_n := false
		for n in model.get("nodes", []):
			var nd: Array = n
			if str(nd[0]) == _sel_node and not _is_hidden_node(nd):
				still_n = true
		if not still_n:
			_sel_node = ""
	_sync_tiles()
	_sync_quests()
	_sync_map_nodes()
	queue_redraw()

func _sync_tiles() -> void:
	_tile_rects.clear()
	if mode == "log" or mode == "map":
		return
	var entries: Array = model.get("grid", [])
	var n: int = mini(entries.size(), COLS * ROWS)
	for i in n:
		var ed: Dictionary = entries[i]
		var col := i % COLS
		var row := int(i / COLS)
		_tile_rects.append({
			"id": str(ed.get("id", "")),
			"rect": Rect2(GRID_X + col * (TILE + GAP), GRID_Y + row * (TILE + GAP), TILE, TILE),
		})

func _sync_quests() -> void:
	_quest_rects.clear()
	if mode != "log":
		return
	var entries: Array = model.get("grid", [])
	for i in entries.size():
		var ed: Dictionary = entries[i]
		_quest_rects.append({"id": str(ed.get("id", "")), "rect": Rect2(544.0, 128.0 + i * 65.0, 462.0, 58.0)})

func _is_hidden_node(n: Array) -> bool:
	return n.size() > 5 and int(n[5]) == 1

# Stage 42: full Myravel world map constants. World coordinates are 1000 x 820.
const MAP_WORLD_W := 1000.0
const MAP_WORLD_H := 820.0
const MAP_REGION_LABEL := {
	"r1_lumen": [332, 612], "r2_sunken": [792, 195], "r3_emberdeep": [632, 560],
	"r4_hollowmere": [146, 342], "r5_cloister": [124, 246], "r6_galecliff": [452, 32],
	"r7_drowning": [258, 772], "r8_veilgate": [942, 402],
}
var _map_region_rects: Array = []

func _has_world() -> bool:
	var w = model.get("world", null)
	return w is Dictionary and not (w as Dictionary).is_empty()

func _mmap_pos(nx: float, ny: float) -> Vector2:
	if _has_world():
		var ww: float = float(MAP_WORLD_W)
		var wh: float = float(MAP_WORLD_H)
		return Vector2(MAP_RECT.position.x + 7.0 + (nx / ww) * (MAP_RECT.size.x - 14.0), MAP_RECT.position.y + 7.0 + (ny / wh) * (MAP_RECT.size.y - 14.0))
	return Vector2(MAP_RECT.position.x + 26.0 + (nx / 300.0) * (MAP_RECT.size.x - 52.0), MAP_RECT.position.y + 20.0 + (ny / 180.0) * (MAP_RECT.size.y - 40.0))

func _map_state_of(id: String) -> String:
	var disc: Dictionary = model.get("disc", {})
	if _has_world():
		var loc: Dictionary = Data.world_location(id)
		if loc.is_empty() or bool(loc.get("hidden", false)):
			return "unknown"
		if not bool(loc.get("implemented", false)):
			# Planned locations are always shown as future places; they never open travel.
			return "future"
		if not bool(disc.get(id, false)) and id != str(model.get("current", "")):
			return "unknown"
		if not Data.map_unlocked(id):
			return "locked"
		var vis0: Dictionary = model.get("visited", {})
		if bool(vis0.get(id, false)) or id == str(model.get("current", "")):
			return "visited"
		return "unvisited"
	if not bool(disc.get(id, false)):
		return "unknown"
	var unlock: Dictionary = model.get("unlocked", {})
	if not bool(unlock.get(id, true)):
		return "locked"
	var vis: Dictionary = model.get("visited", {})
	if bool(vis.get(id, false)) or id == str(model.get("current", "")):
		return "visited"
	return "unvisited"

func _sync_map_nodes() -> void:
	_map_node_rects.clear()
	if mode != "map":
		return
	if _has_world():
		var w: Dictionary = model["world"]
		for l in w.get("locations", []):
			var ld: Dictionary = l
			if bool(ld.get("hidden", false)):
				continue
			var lid := str(ld.get("id", ""))
			var st0 := _map_state_of(lid)
			_map_node_rects.append({
				"id": lid, "name": str(ld.get("name", lid)), "state": st0,
				"pos": _mmap_pos(float(ld.get("x", 0)), float(ld.get("y", 0))),
				"open": st0 == "visited" or st0 == "unvisited",
				"kind": str(ld.get("kind", "area")), "region": str(ld.get("region", "")),
				"implemented": bool(ld.get("implemented", false)),
			})
		return
	var nodes: Array = model.get("nodes", [])
	for n in nodes:
		var nd: Array = n
		if _is_hidden_node(nd):
			continue
		var id := str(nd[0])
		var st := _map_state_of(id)
		_map_node_rects.append({
			"id": id, "name": str(nd[1]), "state": st,
			"pos": _mmap_pos(float(nd[2]), float(nd[3])),
			"open": st == "visited" or st == "unvisited",
		})

func _map_node_at(d: Vector2) -> String:
	var rad: float = 16.0 if _has_world() else 24.0
	for nr in _map_node_rects:
		var nd: Dictionary = nr
		var p: Vector2 = nd["pos"]
		if p.distance_to(d) <= rad:
			return str(nd.get("id", ""))
	return ""

func _map_node_entry(id: String) -> Dictionary:
	for nr in _map_node_rects:
		var nd: Dictionary = nr
		if str(nd.get("id", "")) == id:
			return nd
	return {}

# Stage 38: tall / narrow screens. Instead of shrinking the whole 1120x640 sheet
# until the text is tiny, the sheet reflows: the hero card becomes a compact
# header, the item area keeps the full width below it, and the four tabs sit in
# their own strip at the bottom. Landscape screens keep the original layout.
var _tall := false
var _card_s := 1.0
var _card_off := Vector2.ZERO
var _right_s := 1.0
var _right_off := Vector2.ZERO
var _tab_s := 1.0
var _tab_off := Vector2.ZERO
var _close_screen := Rect2()

func _fit() -> void:
	var w: float = maxf(size.x, 1.0)
	var h: float = maxf(size.y, 1.0)
	_tall = w < h * 1.08
	if not _tall:
		_scale = minf(w / DW, h / DH)
		_off = Vector2((w - DW * _scale) * 0.5, (h - DH * _scale) * 0.5)
		_close_screen = Rect2()
		return
	_tab_s = minf(w / 700.0, 1.6)
	_tab_off = Vector2((w - 632.0 * _tab_s) * 0.5 - 64.0 * _tab_s, h - 76.0 * _tab_s - 2.0 - 562.0 * _tab_s)
	var avail_h: float = h - 76.0 * _tab_s - 10.0
	_card_s = minf(w * 0.92 / 400.0, avail_h * 0.36 / 560.0)
	_card_off = Vector2((w - 400.0 * _card_s) * 0.5 - 60.0 * _card_s, 4.0 - 20.0 * _card_s)
	var card_bottom: float = 4.0 + 560.0 * _card_s
	var r_avail: float = maxf(avail_h - (card_bottom - 4.0) - 6.0, 80.0)
	_right_s = minf(w * 0.97 / 580.0, r_avail / 590.0)
	_right_off = Vector2((w - 580.0 * _right_s) * 0.5 - 520.0 * _right_s, card_bottom + 6.0 - 20.0 * _right_s)
	_close_screen = Rect2(w - 44.0, 2.0, 40.0, 40.0)

func tall_layout() -> bool:
	_fit()
	return _tall

func right_scale() -> float:
	_fit()
	return _right_s if _tall else _scale

func _design_to_screen(d: Vector2) -> Vector2:
	if _tall:
		return _right_off + d * _right_s
	return _off + d * _scale

func _screen_to_right(pos: Vector2) -> Vector2:
	if _tall:
		return (pos - _right_off) / _right_s
	return (pos - _off) / _scale

func tile_screen_rect(id: String) -> Rect2:
	_fit()
	for t in _tile_rects:
		var td: Dictionary = t
		if str(td.get("id", "")) == id:
			var r: Rect2 = td["rect"]
			return Rect2(_design_to_screen(r.position), r.size * right_scale())
	return Rect2()

func action_screen_rect() -> Rect2:
	_fit()
	return Rect2(_design_to_screen(_action_rect.position), _action_rect.size * right_scale())

func close_screen_rect() -> Rect2:
	_fit()
	if _tall:
		return _close_screen
	return Rect2(_design_to_screen(_close_rect.position), _close_rect.size * _scale)

func tab_screen_rect(i: int) -> Rect2:
	_fit()
	var r := Rect2(TAB_X0 + i * TAB_STEP - 76.0, 562.0, 152.0, 76.0)
	if _tall:
		return Rect2(_tab_off + r.position * _tab_s, r.size * _tab_s)
	return Rect2(_off + r.position * _scale, r.size * _scale)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if mode == "map":
			_fit()
			var d0: Vector2 = _screen_to_right(event.position)
			var h := _map_node_at(d0)
			if h != _hover_node:
				_hover_node = h
				queue_redraw()
		return
	var pos := Vector2(-1.0, -1.0)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
	if pos.x < 0.0:
		return
	accept_event()
	_fit()
	if _tall:
		_tall_click(pos)
		return
	var d: Vector2 = (pos - _off) / _scale
	# bottom tab bar: Shop, Inventory, Log, Map
	for i in TAB_MODES.size():
		var tr0 := Rect2(TAB_X0 + i * TAB_STEP - 76.0, 562.0, 152.0, 76.0)
		if tr0.has_point(d):
			var tm := str(TAB_MODES[i])
			if tm != mode:
				_go_mode(tm)
			return
	if mode == "log":
		if _close_rect.has_point(d):
			if on_close.is_valid():
				on_close.call()
			return
		for qr in _quest_rects:
			var qd: Dictionary = qr
			var rq: Rect2 = qd["rect"]
			if rq.has_point(d):
				_sel_quest = str(qd["id"])
				queue_redraw()
				return
		return
	if mode == "map":
		if _close_rect.has_point(d):
			if on_close.is_valid():
				on_close.call()
			return
		var hit := _map_node_at(d)
		if hit != "":
			_sel_node = hit
			queue_redraw()
			var ne := _map_node_entry(hit)
			if bool(ne.get("open", false)) and _travel_cb.is_valid():
				_travel_cb.call(hit)
		return
	if _action_ready() and _action_rect.has_point(d):
		_do_action()
		return
	if _close_rect.has_point(d):
		if on_close.is_valid():
			on_close.call()
		return
	for t in _tile_rects:
		var tr: Dictionary = t
		var r: Rect2 = tr["rect"]
		if r.has_point(d):
			selected = str(tr["id"])
			queue_redraw()
			return

func _tall_click(pos: Vector2) -> void:
	if _close_screen.has_point(pos):
		if on_close.is_valid():
			on_close.call()
		return
	var td: Vector2 = (pos - _tab_off) / _tab_s
	for i in TAB_MODES.size():
		if Rect2(TAB_X0 + i * TAB_STEP - 76.0, 562.0, 152.0, 76.0).has_point(td):
			var tm := str(TAB_MODES[i])
			if tm != mode:
				_go_mode(tm)
			return
	var d: Vector2 = (pos - _right_off) / _right_s
	if mode == "log":
		for qr in _quest_rects:
			var qd: Dictionary = qr
			var rq: Rect2 = qd["rect"]
			if rq.has_point(d):
				_sel_quest = str(qd["id"])
				queue_redraw()
				return
		return
	if mode == "map":
		var hit := _map_node_at(d)
		if hit != "":
			_sel_node = hit
			queue_redraw()
			var ne := _map_node_entry(hit)
			if bool(ne.get("open", false)) and _travel_cb.is_valid():
				_travel_cb.call(hit)
		return
	if _action_ready() and _action_rect.has_point(d):
		_do_action()
		return
	if _close_rect.has_point(d):
		if on_close.is_valid():
			on_close.call()
		return
	for t in _tile_rects:
		var tr: Dictionary = t
		var r: Rect2 = tr["rect"]
		if r.has_point(d):
			selected = str(tr["id"])
			queue_redraw()
			return

func _go_mode(m: String) -> void:
	if _nav_cb.is_valid():
		_nav_cb.call(m)
		return
	if m == "shop" and on_shop.is_valid():
		on_shop.call()

func _selected_quest() -> Dictionary:
	for e in model.get("grid", []):
		var ed: Dictionary = e
		if str(ed.get("id", "")) == _sel_quest:
			return ed
	return {}

func _selected_entry() -> Dictionary:
	for e in model.get("grid", []):
		var ed: Dictionary = e
		if str(ed.get("id", "")) == selected:
			return ed
	return {}

# Whether the detail strip has an action (Equip / Use / Buy) for the current
# selection. Kept independent of painting so taps work on the first frame.
func _action_ready() -> bool:
	if mode == "log" or mode == "map":
		return false
	var sel := _selected_entry()
	if sel.is_empty():
		return false
	if mode == "shop":
		return not bool(sel.get("owned", false))
	return str(sel.get("type", "")) in ["weapon", "armor", "helmet", "accessory", "consumable"]

func _do_action() -> void:
	var ed := _selected_entry()
	if ed.is_empty():
		return
	if mode == "shop":
		if bool(ed.get("owned", false)) or _gold < int(ed.get("price", 0)):
			return
		if on_equip.is_valid():
			on_equip.call(str(ed.get("id", "")))
		return
	var t := str(ed.get("type", ""))
	if t in ["weapon", "armor", "helmet", "accessory"]:
		if on_equip.is_valid():
			on_equip.call(str(ed.get("id", "")))
	elif t == "consumable":
		if on_use.is_valid():
			on_use.call(str(ed.get("id", "")))

# ------------------------------------------------------------------ paint helpers
func _rr(r: Rect2, fill: Color, rad: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(rad)
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	draw_style_box(sb, r)

func _pp(pts: Array) -> PackedVector2Array:
	var arr := PackedVector2Array()
	for p in pts:
		var v: Vector2 = p
		arr.append(v)
	return arr

func _poly(pts: Array, col: Color) -> void:
	draw_colored_polygon(_pp(pts), col)

func _tc(c: Color, f: float) -> Color:
	return Color(clampf(c.r + f, 0.0, 1.0), clampf(c.g + f, 0.0, 1.0), clampf(c.b + f, 0.0, 1.0), c.a)

func _ta(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

func _txt(pos: Vector2, s: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, bold: bool = false) -> void:
	var f: Font = get_theme_default_font()
	draw_string(f, pos, s, align, width, sz, col)
	if bold:
		draw_string(f, pos + Vector2(0.7, 0.0), s, align, width, sz, col)

func _txtc(cx: float, baseline: float, s: String, sz: int, col: Color, bold: bool = false) -> void:
	var f: Font = get_theme_default_font()
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, sz).x
	_txt(Vector2(cx - w * 0.5, baseline), s, sz, col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, bold)

func _draw() -> void:
	_fit()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.045, 0.84))
	if _tall:
		_draw_tall()
		return
	draw_set_transform(_off, 0.0, Vector2(_scale, _scale))
	_draw_sheet()
	match mode:
		"shop":
			_draw_shop_card()
			_draw_right()
		"log":
			_draw_log_left()
			_draw_log_right()
		"map":
			_draw_map_left()
			_draw_map_right()
		_:
			_draw_left_card()
			_draw_right()
	_draw_tabs()
	_draw_close()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Stage 38: responsive tall-screen layout (compact hero card, full-width item
# area below it, bottom tab strip), drawn with the same artwork as landscape.
func _draw_tall() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PARCH)
	draw_rect(Rect2(6, 6, size.x - 12, size.y - 12), Color(0.35, 0.25, 0.15, 0.10))
	_rr(Rect2(6, 6, size.x - 12, size.y - 12), Color(0, 0, 0, 0), 6, Color(0.43, 0.33, 0.21, 0.55), 2)
	draw_set_transform(_card_off, 0.0, Vector2(_card_s, _card_s))
	match mode:
		"shop":
			_draw_shop_card()
		"log":
			_draw_log_left()
		"map":
			_draw_map_left()
		_:
			_draw_left_card()
	# the right-area backdrop is in screen space: reset the card transform first
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var rp := Rect2(_right_off + Vector2(520.0, 20.0) * _right_s, Vector2(580.0, 590.0) * _right_s)
	_rr(rp.grow(4.0), Color(0.68, 0.58, 0.42, 0.55), 8, PARCH_D, 2)
	draw_set_transform(_right_off, 0.0, Vector2(_right_s, _right_s))
	match mode:
		"shop":
			_draw_right()
		"log":
			_draw_log_right()
		"map":
			_draw_map_right()
		_:
			_draw_right()
	draw_set_transform(_tab_off, 0.0, Vector2(_tab_s, _tab_s))
	_draw_tabs()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var cc := Vector2(size.x - 24.0, 22.0)
	draw_circle(cc, 17.0, Color(0.12, 0.11, 0.13))
	draw_arc(cc, 17.0, 0.0, TAU, 24, Color(0.52, 0.50, 0.56), 2.0, true)
	draw_line(cc + Vector2(-6, -6), cc + Vector2(6, 6), Color(0.94, 0.88, 0.74), 3.0, true)
	draw_line(cc + Vector2(6, -6), cc + Vector2(-6, 6), Color(0.94, 0.88, 0.74), 3.0, true)

func _draw_sheet() -> void:
	_rr(Rect2(0, 0, DW, DH), PARCH, 6, Color(0.16, 0.13, 0.10), 6)
	draw_rect(Rect2(10, 10, DW - 20, 46), Color(0.95, 0.86, 0.68, 0.16))
	draw_rect(Rect2(10, DH - 56, DW - 20, 46), Color(0.35, 0.25, 0.15, 0.14))
	draw_rect(Rect2(10, 10, 70, DH - 20), Color(0.35, 0.25, 0.15, 0.12))
	draw_rect(Rect2(DW - 80, 10, 70, DH - 20), Color(0.35, 0.25, 0.15, 0.12))
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	for i in 220:
		var x: float = rng.randf_range(16.0, DW - 16.0)
		var y: float = rng.randf_range(16.0, DH - 16.0)
		var c: Color = Color(0.35, 0.25, 0.15, rng.randf_range(0.03, 0.08)) if i % 2 == 0 else Color(0.98, 0.92, 0.78, rng.randf_range(0.03, 0.07))
		var w: float = rng.randf_range(1.0, 3.0)
		draw_rect(Rect2(x, y, w, w), c)
	for i in 9:
		var bx: float = rng.randf_range(120.0, DW - 120.0)
		var by: float = rng.randf_range(80.0, DH - 80.0)
		var br: float = rng.randf_range(30.0, 80.0)
		draw_circle(Vector2(bx, by), br, Color(0.42, 0.31, 0.18, 0.035))
	_rr(Rect2(10, 10, DW - 20, DH - 20), Color(0, 0, 0, 0), 4, Color(0.43, 0.33, 0.21, 0.45), 2)

func _draw_close() -> void:
	draw_circle(Vector2(1082, 50), 19.0, Color(0.12, 0.11, 0.13))
	draw_arc(Vector2(1082, 50), 19.0, 0.0, TAU, 24, Color(0.52, 0.50, 0.56), 2.0, true)
	draw_line(Vector2(1075, 43), Vector2(1089, 57), Color(0.94, 0.88, 0.74), 3.0, true)
	draw_line(Vector2(1089, 43), Vector2(1075, 57), Color(0.94, 0.88, 0.74), 3.0, true)

# ------------------------------------------------------------------ left card
func _draw_card_frame() -> void:
	_rr(Rect2(74, 30, 360, 540), Color(0.12, 0.11, 0.13), 12, Color(0.05, 0.04, 0.05), 3)
	_rr(Rect2(80, 36, 348, 528), IRON, 9, Color(0.05, 0.04, 0.05), 2)
	draw_rect(Rect2(86, 42, 336, 3), _ta(IRON_HL, 0.55))
	draw_rect(Rect2(86, 42, 3, 512), _ta(IRON_L, 0.5))
	draw_rect(Rect2(86, 552, 336, 3), _ta(IRON_D, 0.9))
	draw_rect(Rect2(419, 42, 3, 512), _ta(IRON_D, 0.9))
	_rr(Rect2(94, 50, 320, 502), CREAM, 3, CREAM_D, 2)
	draw_rect(Rect2(96, 52, 316, 8), Color(0.42, 0.31, 0.18, 0.16))
	draw_rect(Rect2(96, 52, 8, 498), Color(0.42, 0.31, 0.18, 0.16))
	draw_rect(Rect2(96, 542, 316, 8), Color(1.0, 0.95, 0.82, 0.25))
	for i in 5:
		_draw_tab_icon(i, Vector2(132.0 + i * 58.0, 84.0), 11.0)
	draw_line(Vector2(108, 106), Vector2(400, 106), _ta(PARCH_D, 0.75), 2.0, true)

func _draw_shop_card() -> void:
	_draw_card_frame()
	# big market stall emblem with a warm halo and a few floating coins
	var sc := Vector2(254.0, 292.0)
	draw_circle(sc, 100.0, _ta(ORANGE, 0.08))
	draw_circle(sc, 76.0, _ta(ORANGE, 0.10))
	_draw_stall(sc, 74.0)
	for coin in [Vector2(132.0, 214.0), Vector2(376.0, 232.0), Vector2(372.0, 356.0), Vector2(126.0, 344.0)]:
		var cp: Vector2 = coin
		draw_circle(cp, 10.0, Color(0.72, 0.54, 0.2))
		draw_circle(cp, 8.0, GOLD)
		draw_arc(cp, 5.0, 0.0, TAU, 10, _ta(GOLD, 0.45), 1.2, true)
		draw_circle(cp + Vector2(-3.0, -3.0), 2.0, Color(1, 0.96, 0.76, 0.9))
	_draw_ribbon()
	# gold display panel
	var r := Rect2(110, 478, 290, 64)
	_rr(r, Color(0.20, 0.155, 0.115, 0.92), 6, Color(0.45, 0.35, 0.22, 0.9), 2)
	var gc := Vector2(148.0, 510.0)
	draw_circle(gc, 22.0, Color(0.72, 0.54, 0.2))
	draw_circle(gc, 18.0, GOLD)
	draw_arc(gc, 12.5, 0.0, TAU, 18, Color(0.72, 0.54, 0.2), 2.0, true)
	draw_arc(gc, 17.0, deg_to_rad(200), deg_to_rad(280), 8, Color(1.0, 0.95, 0.74), 2.0, true)
	_txt(Vector2(182, 502), "YOUR GOLD", 10, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_txt(Vector2(182, 531), str(_gold) + "g", 28, Color(0.99, 0.86, 0.5), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

func _draw_left_card() -> void:
	_draw_card_frame()
	# connector lines behind Ayla
	for i in 4:
		var cy: float = 171.0 + i * 66.0
		_connector(Vector2(152.0, cy), Vector2(198.0, cy), Vector2(220.0, 286.0))
		_connector(Vector2(356.0, cy), Vector2(310.0, cy), Vector2(288.0, 286.0))
	# Stage 35: show Ayla with the gear she wears instead of the plain silhouette.
	_draw_hero(Vector2(254.0, 288.0), 1.55)
	# equipment slots (left) and stat tiles (right)
	var slots: Array = model.get("slots", [])
	var stats: Dictionary = model.get("stats", {})
	var stat_kinds := ["atk", "def", "hp", "regen"]
	var stat_labels := [
		"ATK " + str(int(stats.get("atk", 0))),
		"DEF " + str(int(stats.get("def", 0))),
		"HP " + str(int(stats.get("hp", 100))),
		"REGEN x%.2f" % float(stats.get("regen", 1.0)),
	]
	for i in 4:
		var ly: float = 148.0 + i * 66.0
		var lr := Rect2(106.0, ly, 46.0, 46.0)
		if i < slots.size():
			var se: Dictionary = slots[i]
			_draw_slot_tile(lr, se)
			_txtc(lr.get_center().x, lr.end.y + 13.0, str(se.get("slot_label", "")).to_upper(), 9, INK_SOFT, true)
		var rr := Rect2(356.0, ly, 46.0, 46.0)
		_draw_stat_tile(rr, str(stat_kinds[i]))
		_txtc(rr.get_center().x, rr.end.y + 13.0, str(stat_labels[i]), 9, INK_SOFT, true)
	# orange ribbon with the hero name and level
	_draw_ribbon()
	# quick item slots (consumables, materials, quest items)
	var quick: Array = model.get("quick", [])
	for i in 8:
		var qc := i % 4
		var qr := int(i / 4)
		var r := Rect2(110.0 + qc * 74.0, 478.0 + qr * 36.0, 66.0, 30.0)
		_rr(r, CREAM_D, 4, PARCH_D, 2)
		_rr(r.grow(-3.0), Color(0.86, 0.78, 0.62), 2)
		if i < quick.size():
			var qe: Dictionary = quick[i]
			_draw_item_icon(qe, Vector2(r.position.x + 17.0, r.get_center().y), 10.0)
			_txt(Vector2(r.position.x + 31.0, r.get_center().y + 4.0), "x" + str(int(qe.get("count", 1))), 11, INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

# ------------------------------------------------------------------ Ayla and worn gear (Stage 35)
# Returns the textures for the hero pose used in the Bag: body (armor skin),
# equipped accessory and helmet overlays, and the held weapon for spear/scythe.
func _hero_art() -> Dictionary:
	var hero: Dictionary = model.get("hero", {})
	var armor := str(hero.get("armor", "tunic"))
	var wk := str(hero.get("weapon_kind", "sword"))
	var out := {
		"armor": armor, "weapon_kind": wk, "key": HERO_KEY,
		"body": Data.skin_tex(armor, HERO_KEY, wk != "sword"),
		"helmet": null, "helmet_meta": {}, "accessory": null, "accessory_meta": {},
		"weapon": null, "weapon_grip": Vector2.ZERO, "weapon_scale": 1.0,
	}
	for slot in ["helmet", "accessory"]:
		var item := str(hero.get(slot, ""))
		if item == "" or not Data.items.has(item):
			continue
		var meta: Dictionary = Data.gear_meta(armor, item)
		if not meta.is_empty():
			out[slot] = Data.gear_frame(armor, item, HERO_KEY)
			out[slot + "_meta"] = meta
	if wk != "sword":
		var art: Dictionary = HELD_ART.get(wk, {})
		if not art.is_empty():
			out["weapon"] = Data.tex(str(art["key"]))
			out["weapon_grip"] = art["grip"]
			out["weapon_scale"] = float(art.get("card_scale", 1.0))
	return out

func _hero_pose() -> Dictionary:
	if Data.poses.has("idle"):
		var dirs: Dictionary = Data.poses["idle"]
		if dirs.has("down"):
			var arr: Array = dirs["down"]
			if not arr.is_empty():
				return arr[0]
	return {}

func _draw_hero(center: Vector2, s: float) -> void:
	var art := _hero_art()
	var body: Texture2D = art.get("body", null)
	if body == null:
		_draw_silhouette(center.x)
		return
	draw_circle(center + Vector2(0.0, 6.0), 86.0, _ta(ORANGE, 0.07))
	draw_circle(center + Vector2(0.0, 6.0), 64.0, _ta(ORANGE, 0.08))
	# body, then accessory and helmet overlays (same order as the world player)
	draw_texture_rect(body, Rect2(center - Vector2(64.0, 80.0) * s, Vector2(128.0, 160.0) * s), false)
	_draw_hero_gear(art, "accessory", center, s)
	_draw_hero_gear(art, "helmet", center, s)
	_draw_hero_weapon(art, center, s)

func _draw_hero_gear(art: Dictionary, slot: String, center: Vector2, s: float) -> void:
	var tex: Texture2D = art.get(slot, null)
	var meta: Dictionary = art.get(slot + "_meta", {})
	if tex == null or meta.is_empty():
		return
	var base := Vector2(float(meta.get("ox", 0)) - 64.0, float(meta.get("oy", 0)) - 80.0)
	var sz := Vector2(float(meta.get("fw", 0)), float(meta.get("fh", 0)))
	draw_texture_rect(tex, Rect2(center + base * s, sz * s), false)

# Stage 44: hand position in the Bag card, using the real Player mapping
# (pose space 32x40 -> hero frame 128x160 is a x4 scale on both axes).
func _hero_hand_pos(center: Vector2, s: float) -> Vector2:
	var pose := _hero_pose()
	var dx: float = (float(pose.get("x", 16.0)) - 16.0) * HERO_POSE_SCALE
	var dy: float = (float(pose.get("y", 20.0)) - 20.0) * HERO_POSE_SCALE
	return center + Vector2(dx, dy) * s

# Pure geometry for the held weapon preview (design units of the card). Returns
# {} for sword-class weapons (their blade is part of the hero frames).
func _weapon_preview_for(art: Dictionary, center: Vector2, s: float) -> Dictionary:
	var tex: Texture2D = art.get("weapon", null)
	if tex == null:
		return {}
	var wk := str(art.get("weapon_kind", ""))
	var cfg: Dictionary = PREVIEW_HELD.get(wk, {})
	if cfg.is_empty():
		return {}
	var grip: Vector2 = cfg.get("grip", Vector2.ZERO)
	var scale_mul := float(cfg.get("card_scale", 1.0))
	var ang := float(cfg.get("rest_angle", -PI * 0.5))
	var origin: Vector2 = _hero_hand_pos(center, s) + (cfg.get("offset", Vector2.ZERO) as Vector2) * s
	var px: float = HERO_WEAPON_PX * scale_mul * s
	var sz := tex.get_size()
	var minp := Vector2(INF, INF)
	var maxp := Vector2(-INF, -INF)
	for corner in [Vector2(0.0, 0.0), Vector2(sz.x, 0.0), Vector2(0.0, sz.y), Vector2(sz.x, sz.y)]:
		var local: Vector2 = ((corner as Vector2) - grip) * px
		var p: Vector2 = origin + local.rotated(ang)
		minp.x = minf(minp.x, p.x)
		minp.y = minf(minp.y, p.y)
		maxp.x = maxf(maxp.x, p.x)
		maxp.y = maxf(maxp.y, p.y)
	return {
		"kind": wk, "texture": tex, "origin": origin, "angle": ang, "grip": grip,
		"scale": scale_mul, "pixel_scale": px, "size": sz,
		"rect": Rect2(minp, maxp - minp), "axis_y": absf(sin(ang)),
	}

func weapon_preview(center: Vector2, s: float) -> Dictionary:
	return _weapon_preview_for(_hero_art(), center, s)

# Body/face/torso rectangles plus the held weapon preview, all in card design
# units. Used by Stage 44 tests to verify that no weapon covers the face or torso.
func hero_preview_layout(center: Vector2, s: float) -> Dictionary:
	var art := _hero_art()
	return {
		"center": center, "scale": s,
		"body_rect": Rect2(center + Vector2(-41.0, -77.0) * s, Vector2(87.0, 154.0) * s),
		"face_rect": Rect2(center + Vector2(-24.0, -80.0) * s, Vector2(48.0, 50.0) * s),
		"torso_rect": Rect2(center + Vector2(-18.0, -30.0) * s, Vector2(36.0, 85.0) * s),
		"weapon": _weapon_preview_for(art, center, s),
	}

func _draw_hero_weapon(art: Dictionary, center: Vector2, s: float) -> void:
	var prev := _weapon_preview_for(art, center, s)
	if prev.is_empty():
		return
	# Transform is absolute: rebuild the current card transform around the grip.
	# Tall screens draw the card with its own transform (_card_off/_card_s).
	var base_off: Vector2 = _card_off if _tall else _off
	var base_s: float = _card_s if _tall else _scale
	var wp: float = float(prev["pixel_scale"]) * base_s
	draw_set_transform(base_off + (prev["origin"] as Vector2) * base_s, float(prev["angle"]), Vector2(wp, wp))
	draw_texture(prev["texture"], -(prev["grip"] as Vector2))
	draw_set_transform(base_off, 0.0, Vector2(base_s, base_s))

func _connector(a: Vector2, b: Vector2, tgt: Vector2) -> void:
	draw_polyline(_pp([a, b, Vector2(b.x, tgt.y), tgt]), _ta(PARCH_D, 0.85), 2.0, true)

func _draw_slot_tile(r: Rect2, se: Dictionary) -> void:
	_rr(r, CREAM_D, 5, PARCH_D, 2)
	_rr(r.grow(-4.0), Color(0.85, 0.76, 0.59), 3)
	var c := r.get_center()
	if bool(se.get("filled", false)):
		var rc: Color = se.get("rar_col", Color(0.75, 0.75, 0.8))
		draw_circle(c, 19.0, _ta(rc, 0.22))
		_draw_item_icon(se, c, 15.0)
	else:
		_draw_slot_glyph(str(se.get("slot", "")), c, 11.0, Color(0.70, 0.58, 0.41))

func _draw_stat_tile(r: Rect2, kind: String) -> void:
	_rr(r, CREAM_D, 5, PARCH_D, 2)
	_rr(r.grow(-4.0), Color(0.85, 0.76, 0.59), 3)
	_draw_slot_glyph(kind, r.get_center(), 11.0, Color(0.56, 0.42, 0.26))

func _draw_ribbon() -> void:
	var s := str(model.get("ribbon", ""))
	if s == "":
		s = str(model.get("name", "Ayla")).to_upper() + "  -  " + str(model.get("level_text", "Level 1")).to_upper()
	s = s.to_upper()
	var rb := [Vector2(108, 444), Vector2(122, 430), Vector2(386, 430), Vector2(400, 444), Vector2(391, 449), Vector2(401, 454), Vector2(388, 468), Vector2(122, 468), Vector2(109, 454), Vector2(119, 449)]
	_poly(rb, ORANGE)
	draw_polyline(_pp(rb), Color(0.40, 0.15, 0.07), 2.0, true)
	draw_line(Vector2(124, 434), Vector2(384, 434), _ta(ORANGE_L, 0.85), 2.0, true)
	draw_line(Vector2(124, 464), Vector2(384, 464), Color(0.52, 0.19, 0.08, 0.9), 2.0, true)
	_txtc(254.0, 456.0, s, 17, Color(0.22, 0.10, 0.04), true)

func _draw_silhouette(cx: float) -> void:
	var c := SIL
	draw_circle(Vector2(cx, 156.0), 21.0, c)
	draw_rect(Rect2(cx - 7.0, 170.0, 14.0, 16.0), c)
	_poly([Vector2(cx - 40.0, 204.0), Vector2(cx - 28.0, 188.0), Vector2(cx - 9.0, 183.0), Vector2(cx + 9.0, 183.0), Vector2(cx + 28.0, 188.0), Vector2(cx + 40.0, 204.0), Vector2(cx + 34.0, 240.0), Vector2(cx + 26.0, 270.0), Vector2(cx + 33.0, 302.0), Vector2(cx - 33.0, 302.0), Vector2(cx - 26.0, 270.0), Vector2(cx - 34.0, 240.0)], c)
	draw_circle(Vector2(cx, 300.0), 23.0, c)
	for side: float in [-1.0, 1.0]:
		# arms: shoulder -> elbow -> hand
		var sh := Vector2(cx + side * 38.0, 206.0)
		var el := Vector2(cx + side * 55.0, 256.0)
		var hd := Vector2(cx + side * 50.0, 292.0)
		draw_line(sh, el, c, 15.0, true)
		draw_circle(el, 7.5, c)
		draw_line(el, hd, c, 12.0, true)
		draw_circle(hd, 7.0, c)
		# legs: hip -> knee -> ankle + foot
		var hp := Vector2(cx + side * 14.0, 306.0)
		var kn := Vector2(cx + side * 17.0, 362.0)
		var an := Vector2(cx + side * 15.0, 412.0)
		draw_line(hp, kn, c, 18.0, true)
		draw_circle(kn, 8.0, c)
		draw_line(kn, an, c, 12.0, true)
		draw_circle(an, 6.0, c)
		draw_circle(Vector2(cx + side * 19.0, 420.0), 8.0, c)

func _draw_tab_icon(i: int, c: Vector2, r: float) -> void:
	match i:
		0:
			draw_line(c + Vector2(-r, r * 0.8), c + Vector2(r * 0.85, -r * 0.85), Color(0.5, 0.53, 0.6), maxf(2.0, r * 0.2), true)
			draw_line(c + Vector2(r, r * 0.8), c + Vector2(-r * 0.85, -r * 0.85), Color(0.5, 0.53, 0.6), maxf(2.0, r * 0.2), true)
			draw_line(c + Vector2(-r * 0.75, r * 0.35), c + Vector2(-r * 0.25, r * 0.85), GOLD, maxf(1.6, r * 0.14), true)
			draw_line(c + Vector2(r * 0.75, r * 0.35), c + Vector2(r * 0.25, r * 0.85), GOLD, maxf(1.6, r * 0.14), true)
		1:
			_poly([c + Vector2(-r, -r * 0.42), c + Vector2(0, -r * 0.66), c + Vector2(r, -r * 0.42), c + Vector2(r, r * 0.74), c + Vector2(0, r * 0.56), c + Vector2(-r, r * 0.74)], Color(0.4, 0.27, 0.15))
			_poly([c + Vector2(-r * 0.86, -r * 0.42), c + Vector2(-r * 0.05, -r * 0.62), c + Vector2(-r * 0.05, r * 0.58), c + Vector2(-r * 0.86, r * 0.76)], Color(0.98, 0.94, 0.82))
			_poly([c + Vector2(r * 0.86, -r * 0.42), c + Vector2(r * 0.05, -r * 0.62), c + Vector2(r * 0.05, r * 0.58), c + Vector2(r * 0.86, r * 0.76)], Color(0.92, 0.87, 0.74))
			draw_line(c + Vector2(0, -r * 0.64), c + Vector2(0, r * 0.62), Color(0.4, 0.27, 0.15), maxf(1.6, r * 0.14), true)
			for k in 3:
				var yy: float = -r * 0.2 + k * r * 0.26
				draw_line(c + Vector2(-r * 0.68, yy - r * 0.08), c + Vector2(-r * 0.22, yy), Color(0.5, 0.38, 0.24), maxf(1.2, r * 0.09), true)
				draw_line(c + Vector2(r * 0.22, yy), c + Vector2(r * 0.68, yy - r * 0.08), Color(0.5, 0.38, 0.24), maxf(1.2, r * 0.09), true)
		2:
			_poly([c + Vector2(-r * 0.75, -r * 0.8), c + Vector2(r * 0.75, -r * 0.8), c + Vector2(r * 0.72, r * 0.05), c + Vector2(0, r * 0.95), c + Vector2(-r * 0.72, r * 0.05)], Color(0.42, 0.44, 0.5))
			_poly([c + Vector2(-r * 0.45, -r * 0.55), c + Vector2(r * 0.45, -r * 0.55), c + Vector2(r * 0.4, 0.0), c + Vector2(0, r * 0.6), c + Vector2(-r * 0.4, 0.0)], Color(0.66, 0.68, 0.74))
			draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.55), GOLD, maxf(1.6, r * 0.14), true)
		3:
			_poly([c + Vector2(-r * 0.55, -r * 0.85), c + Vector2(r * 0.05, -r * 0.85), c + Vector2(r * 0.05, r * 0.15), c + Vector2(r * 0.9, r * 0.35), c + Vector2(r * 0.9, r * 0.8), c + Vector2(-r * 0.55, r * 0.8)], Color(0.62, 0.44, 0.26))
			draw_line(c + Vector2(-r * 0.55, r * 0.62), c + Vector2(r * 0.9, r * 0.62), Color(0.3, 0.2, 0.11), maxf(2.0, r * 0.16), true)
			draw_line(c + Vector2(-r * 0.5, -r * 0.5), c + Vector2(0.0, -r * 0.5), Color(0.82, 0.63, 0.4), maxf(1.4, r * 0.12), true)
		_: 
			draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.95), Color(0.46, 0.31, 0.18), maxf(2.4, r * 0.2), true)
			_poly([c + Vector2(-r * 0.9, -r * 0.72), c + Vector2(r * 0.62, -r * 0.72), c + Vector2(r * 0.95, -r * 0.38), c + Vector2(r * 0.62, -r * 0.04), c + Vector2(-r * 0.9, -r * 0.04)], Color(0.72, 0.52, 0.3))
			draw_line(c + Vector2(-r * 0.6, -r * 0.38), c + Vector2(r * 0.45, -r * 0.38), Color(0.42, 0.28, 0.15), maxf(1.4, r * 0.12), true)

# ------------------------------------------------------------------ right side
func _draw_right() -> void:
	_txt(Vector2(546, 90), str(model.get("title", "Objects & equipment")), 34, INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_txt(Vector2(548, 112), str(model.get("hint", "Tap an item, then Equip or Use.")), 13, INK_SOFT)
	var entries: Array = model.get("grid", [])
	var slots_n: int = COLS * ROWS
	for i in slots_n:
		var col := i % COLS
		var row := int(i / COLS)
		var r := Rect2(GRID_X + col * (TILE + GAP), GRID_Y + row * (TILE + GAP), TILE, TILE)
		if i < entries.size():
			var ed: Dictionary = entries[i]
			_draw_tile(r, ed, str(ed.get("id", "")) == selected)
		else:
			_draw_tile(r, {}, false)
	_draw_detail_strip()

func _draw_tile(r: Rect2, entry: Dictionary, sel: bool) -> void:
	_rr(r, Color(0.05, 0.045, 0.055), 7)
	_rr(r.grow(-2.0), Color(0.24, 0.24, 0.28), 6, Color(0.10, 0.10, 0.12), 2)
	draw_line(Vector2(r.position.x + 5.0, r.position.y + 4.0), Vector2(r.end.x - 6.0, r.position.y + 4.0), _ta(IRON_HL, 0.85), 2.0)
	draw_line(Vector2(r.position.x + 4.0, r.position.y + 5.0), Vector2(r.position.x + 4.0, r.end.y - 6.0), _ta(IRON_HL, 0.7), 2.0)
	draw_line(Vector2(r.position.x + 5.0, r.end.y - 5.0), Vector2(r.end.x - 5.0, r.end.y - 5.0), Color(0.08, 0.08, 0.10, 0.9), 2.0)
	draw_line(Vector2(r.end.x - 5.0, r.position.y + 5.0), Vector2(r.end.x - 5.0, r.end.y - 5.0), Color(0.08, 0.08, 0.10, 0.9), 2.0)
	for corner in [Vector2(r.position.x + 7.0, r.position.y + 7.0), Vector2(r.end.x - 7.0, r.position.y + 7.0), Vector2(r.position.x + 7.0, r.end.y - 7.0), Vector2(r.end.x - 7.0, r.end.y - 7.0)]:
		var cv: Vector2 = corner
		draw_circle(cv, 2.0, Color(0.56, 0.58, 0.66))
	var inner := r.grow(-10.0)
	_rr(inner, TILE_BG, 3)
	draw_rect(Rect2(inner.position.x + 2.0, inner.position.y + 2.0, inner.size.x - 4.0, inner.size.y * 0.42), Color(0.36, 0.28, 0.20, 0.5))
	_rr(inner, Color(0, 0, 0, 0), 3, Color(0.06, 0.05, 0.04, 0.9), 2)
	var c := r.get_center()
	if entry.is_empty():
		draw_circle(c, 20.0, Color(0.12, 0.09, 0.07, 0.55))
	else:
		var rar: Color = entry.get("rar_col", Color(0.75, 0.75, 0.8))
		draw_circle(c, 33.0, _ta(rar, 0.12))
		draw_circle(c, 24.0, _ta(rar, 0.15))
		_draw_item_icon(entry, c, 27.0)
		var cnt := int(entry.get("count", 1))
		if cnt > 1:
			var bc := Vector2(r.end.x - 16.0, r.end.y - 15.0)
			draw_circle(bc, 12.0, Color(0.07, 0.06, 0.07))
			draw_arc(bc, 12.0, 0.0, TAU, 16, Color(0.48, 0.48, 0.55), 1.5, true)
			_txtc(bc.x, bc.y + 4.0, "x" + str(cnt), 11, Color(0.94, 0.88, 0.74), true)
	if entry.has("price") and not bool(entry.get("owned", false)):
		var pc := Vector2(c.x, r.end.y - 24.0)
		_rr(Rect2(pc.x - 27.0, pc.y - 10.0, 54.0, 20.0), Color(0.08, 0.07, 0.07, 0.92), 9, Color(0.48, 0.42, 0.3), 1)
		draw_circle(Vector2(pc.x - 16.0, pc.y), 5.5, GOLD)
		draw_circle(Vector2(pc.x - 16.0, pc.y), 3.5, _tc(GOLD, -0.18))
		_txtc(pc.x + 6.0, pc.y + 5.0, str(int(entry.get("price", 0))) + "g", 12, Color(0.98, 0.88, 0.62), true)
	if bool(entry.get("owned", false)):
		_rr(inner, Color(0.05, 0.04, 0.05, 0.55), 3)
		_rr(Rect2(c.x - 28.0, c.y - 10.0, 56.0, 20.0), Color(0.85, 0.66, 0.25), 4, Color(0.3, 0.22, 0.08), 2)
		_txtc(c.x, c.y + 5.0, "OWNED", 11, Color(0.18, 0.11, 0.04), true)
	if sel:
		_rr(r.grow(2.0), Color(0, 0, 0, 0), 8, _ta(GOLD, 0.35), 2)
		_rr(r.grow(-1.0), Color(0, 0, 0, 0), 6, GOLD, 3)

func _draw_detail_strip() -> void:
	_draw_strip_panel()
	_action_visible = false
	var sel := _selected_entry()
	if sel.is_empty():
		_txt(Vector2(566, 557), "Select an item to see its details.", 14, Color(0.80, 0.72, 0.55))
		return
	_draw_item_icon(sel, Vector2(578, 552), 17.0)
	_txt(Vector2(604, 548), str(sel.get("name", "")), 16, Color(0.97, 0.90, 0.76), HORIZONTAL_ALIGNMENT_LEFT, 300.0, true)
	var extra := str(sel.get("stat", ""))
	if extra == "":
		extra = str(sel.get("desc", ""))
	var line2: String = str(sel.get("rar_name", ""))
	if extra != "":
		line2 += "  -  " + extra
	if mode == "shop":
		line2 += "  -  " + str(int(sel.get("price", 0))) + "g"
	_txt(Vector2(604, 568), line2, 11, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, 310.0)
	var t := str(sel.get("type", ""))
	if mode == "shop":
		var price := int(sel.get("price", 0))
		_action_enabled = false
		if bool(sel.get("owned", false)):
			_txtc(_action_rect.position.x + _action_rect.size.x * 0.5, _action_rect.position.y + 20.0, "Owned", 14, Color(0.94, 0.8, 0.45), true)
		else:
			_action_visible = true
			_action_enabled = _gold >= price
			_draw_action_button("Buy", _action_enabled)
		return
	_action_enabled = true
	if t in ["weapon", "armor", "helmet", "accessory"]:
		_action_visible = true
		_draw_action_button("Equip", true)
	elif t == "consumable":
		_action_visible = true
		_draw_action_button("Use", true)

func _draw_action_button(label: String, enabled: bool) -> void:
	var fill: Color = Color(0.84, 0.37, 0.16) if enabled else Color(0.34, 0.30, 0.26)
	var edge: Color = Color(0.30, 0.12, 0.05) if enabled else Color(0.16, 0.14, 0.12)
	var ink: Color = Color(0.20, 0.09, 0.03) if enabled else Color(0.62, 0.57, 0.5)
	_rr(_action_rect, fill, 5, edge, 2)
	if enabled:
		draw_rect(Rect2(_action_rect.position.x + 4.0, _action_rect.position.y + 2.0, _action_rect.size.x - 8.0, 2.0), Color(1.0, 0.62, 0.34, 0.7))
	_txtc(_action_rect.position.x + _action_rect.size.x * 0.5, _action_rect.position.y + 21.0, label, 15, ink, true)

# ------------------------------------------------------------------ log and map sheets (Stage 34)
func _draw_strip_panel() -> void:
	_rr(Rect2(544, 522, 462, 60), Color(0.20, 0.155, 0.115, 0.9), 6, Color(0.45, 0.35, 0.22, 0.9), 2)

func _draw_info_panel(label: String, big: String, small_label: String, small_val: String, big_size: int = 28) -> void:
	var r := Rect2(110, 478, 290, 64)
	_rr(r, Color(0.20, 0.155, 0.115, 0.92), 6, Color(0.45, 0.35, 0.22, 0.9), 2)
	_txt(Vector2(132, 502), label, 10, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_txt(Vector2(132, 531), big, big_size, Color(0.99, 0.86, 0.5), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	if small_label != "":
		_txt(Vector2(316, 502), small_label, 10, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
		_txt(Vector2(316, 529), small_val, 18, Color(0.97, 0.90, 0.76), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

# ------------------------------------------------------------------ journey: book and compass emblems
func _draw_journal(c: Vector2, r: float) -> void:
	var cover := Color(0.38, 0.25, 0.14)
	var page := Color(0.98, 0.94, 0.82)
	var page_d := Color(0.88, 0.81, 0.66)
	var ink := Color(0.38, 0.28, 0.17)
	_poly([c + Vector2(-r * 0.86, -r * 0.5), c + Vector2(-r * 0.06, -r * 0.62), c + Vector2(-r * 0.06, r * 0.66), c + Vector2(-r * 0.86, r * 0.58)], cover)
	_poly([c + Vector2(r * 0.86, -r * 0.5), c + Vector2(r * 0.06, -r * 0.62), c + Vector2(r * 0.06, r * 0.66), c + Vector2(r * 0.86, r * 0.58)], cover)
	_poly([c + Vector2(-r * 0.78, -r * 0.44), c + Vector2(-r * 0.08, -r * 0.55), c + Vector2(-r * 0.08, r * 0.54), c + Vector2(-r * 0.78, r * 0.47)], page_d)
	_poly([c + Vector2(r * 0.78, -r * 0.44), c + Vector2(r * 0.08, -r * 0.55), c + Vector2(r * 0.08, r * 0.54), c + Vector2(r * 0.78, r * 0.47)], page)
	draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.64), Color(0.28, 0.18, 0.10), maxf(2.4, r * 0.13), true)
	for k in 4:
		var y: float = -r * 0.22 + k * r * 0.2
		draw_line(c + Vector2(-r * 0.66, y - r * 0.02), c + Vector2(-r * 0.2, y - r * 0.06), ink, maxf(1.2, r * 0.055), true)
		draw_line(c + Vector2(r * 0.2, y - r * 0.06), c + Vector2(r * 0.66, y - r * 0.02), ink, maxf(1.2, r * 0.055), true)
	_poly([c + Vector2(-r * 0.24, r * 0.55), c + Vector2(-r * 0.02, r * 0.52), c + Vector2(-r * 0.02, r * 1.0), c + Vector2(-r * 0.13, r * 0.88), c + Vector2(-r * 0.24, r * 1.0)], ORANGE)
	var q0 := c + Vector2(r * 0.52, r * 0.42)
	var q1 := c + Vector2(r * 1.0, -r * 0.88)
	draw_line(q0, q1, Color(0.30, 0.20, 0.12), maxf(2.0, r * 0.11), true)
	_poly([q1, q1 + Vector2(-r * 0.34, r * 0.42), q1 + Vector2(-r * 0.12, r * 0.52), q1 + Vector2(r * 0.08, r * 0.36)], Color(0.96, 0.92, 0.82))
	draw_line(q1, q1 + Vector2(-r * 0.12, r * 0.52), Color(0.62, 0.54, 0.4), maxf(1.2, r * 0.06), true)
	draw_circle(q0, maxf(1.8, r * 0.09), Color(0.20, 0.14, 0.09))

func _draw_compass(c: Vector2, r: float) -> void:
	var rim := Color(0.42, 0.30, 0.18)
	var face := Color(0.94, 0.87, 0.71)
	var ink := Color(0.30, 0.21, 0.12)
	draw_circle(c, r * 1.06, Color(0.08, 0.07, 0.08))
	draw_circle(c, r * 0.98, rim)
	draw_circle(c, r * 0.9, face)
	draw_arc(c, r * 0.9, 0.0, TAU, 32, ink, 2.0, true)
	draw_arc(c, r * 0.74, 0.0, TAU, 32, _ta(ink, 0.35), 1.2, true)
	for k in 16:
		var a: float = k * TAU / 16.0
		var d := Vector2(cos(a), sin(a))
		var w: float = 2.2 if k % 4 == 0 else 1.2
		draw_line(c + d * r * 0.77, c + d * r * 0.87, _ta(ink, 0.85 if k % 4 == 0 else 0.5), w, true)
	for a2 in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var d2 := Vector2(cos(a2), sin(a2))
		var n2 := Vector2(-d2.y, d2.x)
		_poly([c + n2 * r * 0.1, c + d2 * r * 0.52, c - n2 * r * 0.1], Color(0.68, 0.54, 0.36))
	for i in 4:
		var a3: float = -PI * 0.5 + i * PI * 0.5
		var d3 := Vector2(cos(a3), sin(a3))
		var n3 := Vector2(-d3.y, d3.x)
		var tip := c + d3 * r * 0.82
		var light: Color = ORANGE_L if i == 0 else Color(0.98, 0.94, 0.82)
		var dark: Color = ORANGE if i == 0 else Color(0.62, 0.50, 0.34)
		_poly([c, c - n3 * r * 0.13, tip], light)
		_poly([c, tip, c + n3 * r * 0.13], dark)
	draw_circle(c, r * 0.15, ink)
	draw_circle(c, r * 0.08, GOLD)
	_txtc(c.x, c.y - r * 1.1, "N", 14, ink, true)
	for k2 in 4:
		var a4: float = k2 * PI * 0.5
		var d4 := Vector2(cos(a4), sin(a4))
		draw_circle(c + d4 * r * 0.99, r * 0.09, GOLD)

# ------------------------------------------------------------------ quest log sheet
func _draw_log_left() -> void:
	_draw_card_frame()
	var c := Vector2(254.0, 278.0)
	draw_circle(c, 100.0, _ta(ORANGE, 0.08))
	draw_circle(c, 76.0, _ta(ORANGE, 0.10))
	_draw_journal(c, 68.0)
	_draw_ribbon()
	_draw_info_panel("QUESTS DONE", str(int(model.get("quests_done", 0))) + " / " + str(int(model.get("quests_total", 0))), "XP", str(model.get("xp_text", "0/0")))

func _draw_log_right() -> void:
	_txt(Vector2(546, 90), str(model.get("title", "Quest Log")), 34, INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_txt(Vector2(548, 112), str(model.get("hint", "Tap a quest to see its details.")), 13, INK_SOFT)
	var entries: Array = model.get("grid", [])
	for i in _quest_rects.size():
		var qd: Dictionary = _quest_rects[i]
		var ed: Dictionary = entries[i]
		var rq: Rect2 = qd["rect"]
		_draw_quest_row(rq, ed, str(ed.get("id", "")) == _sel_quest)
	_draw_log_strip()

func _draw_quest_row(r: Rect2, q: Dictionary, sel: bool) -> void:
	_rr(r, Color(0.05, 0.045, 0.055), 7)
	_rr(r.grow(-2.0), Color(0.24, 0.24, 0.28), 6, Color(0.10, 0.10, 0.12), 2)
	draw_line(Vector2(r.position.x + 5.0, r.position.y + 4.0), Vector2(r.end.x - 6.0, r.position.y + 4.0), _ta(IRON_HL, 0.85), 2.0)
	draw_line(Vector2(r.position.x + 4.0, r.position.y + 5.0), Vector2(r.position.x + 4.0, r.end.y - 6.0), _ta(IRON_HL, 0.7), 2.0)
	draw_line(Vector2(r.position.x + 5.0, r.end.y - 5.0), Vector2(r.end.x - 5.0, r.end.y - 5.0), Color(0.08, 0.08, 0.10, 0.9), 2.0)
	draw_line(Vector2(r.end.x - 5.0, r.position.y + 5.0), Vector2(r.end.x - 5.0, r.end.y - 5.0), Color(0.08, 0.08, 0.10, 0.9), 2.0)
	for corner in [Vector2(r.position.x + 7.0, r.position.y + 7.0), Vector2(r.end.x - 7.0, r.position.y + 7.0), Vector2(r.position.x + 7.0, r.end.y - 7.0), Vector2(r.end.x - 7.0, r.end.y - 7.0)]:
		var cv: Vector2 = corner
		draw_circle(cv, 2.0, Color(0.56, 0.58, 0.66))
	var inner := r.grow(-10.0)
	_rr(inner, TILE_BG, 3)
	draw_rect(Rect2(inner.position.x + 2.0, inner.position.y + 2.0, inner.size.x - 4.0, inner.size.y * 0.42), Color(0.36, 0.28, 0.20, 0.5))
	_rr(inner, Color(0, 0, 0, 0), 3, Color(0.06, 0.05, 0.04, 0.9), 2)
	var st := str(q.get("state", "none"))
	var bc := Vector2(r.position.x + 42.0, r.get_center().y)
	var ring := Color(0.44, 0.44, 0.50)
	var fillb := Color(0.16, 0.15, 0.17)
	if st == "done":
		ring = GOLD
		fillb = Color(0.22, 0.42, 0.28)
	elif st == "active":
		ring = ORANGE_L
		fillb = Color(0.42, 0.24, 0.12)
	draw_circle(bc, 15.0, Color(0.07, 0.06, 0.07))
	draw_circle(bc, 13.0, fillb)
	draw_arc(bc, 13.0, 0.0, TAU, 20, ring, 2.0, true)
	if st == "done":
		draw_line(bc + Vector2(-5.5, 0.5), bc + Vector2(-1.5, 4.5), Color(0.96, 0.90, 0.72), 2.4, true)
		draw_line(bc + Vector2(-1.5, 4.5), bc + Vector2(6.0, -4.5), Color(0.96, 0.90, 0.72), 2.4, true)
	elif st == "active":
		_poly([bc + Vector2(0, -6), bc + Vector2(6, 0), bc + Vector2(0, 6), bc + Vector2(-6, 0)], ORANGE_L)
	else:
		draw_line(bc + Vector2(-5, 0), bc + Vector2(5, 0), Color(0.62, 0.62, 0.68), 2.2, true)
	var name_col := Color(0.97, 0.90, 0.76) if st != "none" else Color(0.80, 0.74, 0.62)
	if st == "done":
		name_col = Color(0.98, 0.88, 0.62)
	_txt(Vector2(r.position.x + 68.0, r.position.y + 26.0), str(q.get("name", "")), 16, name_col, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	var sc := Color(0.62, 0.60, 0.58)
	var stx := "Not accepted"
	if st == "done":
		sc = GOLD
		stx = "DONE"
	elif st == "active":
		sc = ORANGE_L
		stx = str(q.get("state_text", "Active"))
	_txt(Vector2(r.position.x + 68.0, r.position.y + 45.0), str(q.get("type", "")) + "  -  " + stx, 11, sc, HORIZONTAL_ALIGNMENT_LEFT, 330.0)
	if sel:
		_rr(r.grow(2.0), Color(0, 0, 0, 0), 8, _ta(GOLD, 0.35), 2)
		_rr(r.grow(-1.0), Color(0, 0, 0, 0), 6, GOLD, 3)

func _draw_log_strip() -> void:
	_draw_strip_panel()
	var q := _selected_quest()
	if q.is_empty():
		var ended := str(model.get("ending_title", ""))
		if ended != "":
			_txt(Vector2(566, 548), "Ending reached: " + ended, 14, Color(0.97, 0.86, 0.55), HORIZONTAL_ALIGNMENT_LEFT, 420.0, true)
			_txt(Vector2(566, 568), "Timelines recorded: " + str(int(model.get("timelines", 0))), 11, Color(0.86, 0.78, 0.62))
		else:
			_txt(Vector2(566, 548), "No ending yet.", 14, Color(0.80, 0.72, 0.55), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
			_txt(Vector2(566, 568), "The four answers wait at the Wellheart Altar.", 11, Color(0.86, 0.78, 0.62))
		return
	_txt(Vector2(566, 548), str(q.get("name", "")), 15, Color(0.97, 0.90, 0.76), HORIZONTAL_ALIGNMENT_LEFT, 200.0, true)
	var rew := str(q.get("reward", ""))
	if rew != "":
		_txt(Vector2(770, 548), "Reward: " + rew, 10, Color(0.94, 0.80, 0.45), HORIZONTAL_ALIGNMENT_RIGHT, 222.0)
	_txt(Vector2(566, 568), str(q.get("desc", "")), 11, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, 424.0)

# ------------------------------------------------------------------ map sheet
func _draw_map_left() -> void:
	_draw_card_frame()
	var c := Vector2(254.0, 278.0)
	draw_circle(c, 104.0, _ta(ORANGE, 0.08))
	draw_circle(c, 80.0, _ta(ORANGE, 0.10))
	_draw_compass(c, 70.0)
	_draw_ribbon()
	var cur := str(model.get("current", ""))
	var cur_name := "Veyra"
	if _has_world():
		var wl: Dictionary = Data.world_location(cur)
		if not wl.is_empty():
			cur_name = str(wl.get("name", cur))
	else:
		for n in model.get("nodes", []):
			if str((n as Array)[0]) == cur:
				cur_name = str((n as Array)[1])
	_draw_info_panel("YOU ARE IN", cur_name, "FOUND", str(int(model.get("regions_found", 0))) + " / " + str(int(model.get("regions_total", 0))), 22)

func _draw_map_right() -> void:
	_txt(Vector2(546, 88), str(model.get("title", "Map")), 32, INK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_txt(Vector2(548, 110), str(model.get("hint", "Tap a discovered area to travel there.")), 11, INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, 454.0)
	_draw_map_frame()
	_draw_map_strip()

func _mmap_pts(arr: Array) -> Array:
	var out: Array = []
	for q in arr:
		if q is Vector2:
			out.append(_mmap_pos(q.x, q.y))
		else:
			out.append(_mmap_pos(float(q[0]), float(q[1])))
	return out

func _draw_map_frame() -> void:
	_rr(MAP_FRAME, Color(0.05, 0.045, 0.055), 7)
	_rr(MAP_FRAME.grow(-2.0), Color(0.24, 0.24, 0.28), 6, Color(0.10, 0.10, 0.12), 2)
	draw_line(Vector2(MAP_FRAME.position.x + 5.0, MAP_FRAME.position.y + 4.0), Vector2(MAP_FRAME.end.x - 6.0, MAP_FRAME.position.y + 4.0), _ta(IRON_HL, 0.85), 2.0)
	draw_line(Vector2(MAP_FRAME.position.x + 4.0, MAP_FRAME.position.y + 5.0), Vector2(MAP_FRAME.position.x + 4.0, MAP_FRAME.end.y - 6.0), _ta(IRON_HL, 0.7), 2.0)
	draw_line(Vector2(MAP_FRAME.position.x + 5.0, MAP_FRAME.end.y - 5.0), Vector2(MAP_FRAME.end.x - 5.0, MAP_FRAME.end.y - 5.0), Color(0.08, 0.08, 0.10, 0.9), 2.0)
	draw_line(Vector2(MAP_FRAME.end.x - 5.0, MAP_FRAME.position.y + 5.0), Vector2(MAP_FRAME.end.x - 5.0, MAP_FRAME.end.y - 5.0), Color(0.08, 0.08, 0.10, 0.9), 2.0)
	for corner in [Vector2(MAP_FRAME.position.x + 7.0, MAP_FRAME.position.y + 7.0), Vector2(MAP_FRAME.end.x - 7.0, MAP_FRAME.position.y + 7.0), Vector2(MAP_FRAME.position.x + 7.0, MAP_FRAME.end.y - 7.0), Vector2(MAP_FRAME.end.x - 7.0, MAP_FRAME.end.y - 7.0)]:
		var cv: Vector2 = corner
		draw_circle(cv, 4.0, Color(0.56, 0.58, 0.66))
	_draw_map_art()
	_draw_map_roads()
	_draw_map_nodes()

func _ell_poly(c: Vector2, rx: float, ry: float, n: int = 22) -> Array:
	var pts: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _draw_tree_blob(p: Vector2, r: float, ink: Color) -> void:
	draw_circle(p, r, Color(0.36, 0.49, 0.31, 0.95))
	draw_circle(p + Vector2(-r * 0.18, -r * 0.24), r * 0.72, Color(0.45, 0.59, 0.37, 0.98))
	draw_circle(p + Vector2(r * 0.16, -r * 0.42), r * 0.4, Color(0.56, 0.69, 0.43, 0.98))
	draw_arc(p, r, PI * 0.1, PI * 0.9, 8, _ta(ink, 0.35), 1.0, true)

func _draw_mtn(p: Vector2, r: float, base: Color, snow: bool, ink: Color) -> void:
	var tri := [p + Vector2(-r, r * 0.72), p + Vector2(0, -r), p + Vector2(r, r * 0.72)]
	_poly(tri, base)
	if snow:
		_poly([p + Vector2(-r * 0.34, -r * 0.32), p + Vector2(0, -r), p + Vector2(r * 0.34, -r * 0.32)], Color(0.95, 0.93, 0.86))
	draw_polyline(_pp([tri[0], tri[1], tri[2], tri[0]]), ink, 1.2, true)

func _draw_map_landmark(icon: String, p: Vector2) -> void:
	var dk := Color(0.30, 0.22, 0.14, 0.9)
	var lt := Color(0.93, 0.86, 0.68, 0.95)
	match icon:
		"well":
			draw_circle(p, 4.0, dk); draw_circle(p, 2.2, Color(0.42, 0.66, 0.78))
		"stone":
			draw_rect(Rect2(p.x - 2.4, p.y - 3.6, 4.8, 7.2), dk); draw_rect(Rect2(p.x - 1.0, p.y - 2.0, 2.0, 4.0), lt)
		"stump":
			draw_circle(p, 3.4, Color(0.42, 0.32, 0.20)); draw_circle(p, 1.7, Color(0.66, 0.52, 0.34))
		"arch", "gate":
			draw_arc(p + Vector2(0, 1.0), 4.0, PI, TAU, 8, dk, 2.0, true)
			draw_line(p + Vector2(-4.0, 1.0), p + Vector2(-4.0, 4.0), dk, 2.0, true)
			draw_line(p + Vector2(4.0, 1.0), p + Vector2(4.0, 4.0), dk, 2.0, true)
		"bell":
			_poly([p + Vector2(0, -4.6), p + Vector2(3.4, 2.4), p + Vector2(-3.4, 2.4)], Color(0.72, 0.56, 0.24))
			draw_circle(p + Vector2(0, 3.2), 1.2, dk)
		"pool":
			draw_circle(p, 3.8, Color(0.36, 0.56, 0.68)); draw_circle(p, 2.2, Color(0.62, 0.82, 0.86))
		"forge", "camp":
			_poly([p + Vector2(-4.2, 3.2), p + Vector2(0, -4.0), p + Vector2(4.2, 3.2)], Color(0.78, 0.42, 0.24))
			draw_line(p + Vector2(0, -4.0), p + Vector2(0, 3.2), dk, 1.0, true)
		"lava":
			draw_circle(p, 3.6, Color(0.86, 0.42, 0.20, 0.9)); draw_circle(p, 1.6, Color(1.0, 0.78, 0.34))
		"bridge":
			draw_line(p + Vector2(-5.0, 1.5), p + Vector2(5.0, 1.5), dk, 2.0, true)
			draw_line(p + Vector2(-5.0, -1.5), p + Vector2(5.0, -1.5), Color(0.62, 0.46, 0.26), 2.4, true)
		"tower":
			draw_rect(Rect2(p.x - 2.6, p.y - 2.0, 5.2, 6.2), dk)
			_poly([p + Vector2(-3.6, -2.0), p + Vector2(0, -6.2), p + Vector2(3.6, -2.0)], Color(0.52, 0.44, 0.62))
		"hall":
			draw_rect(Rect2(p.x - 4.6, p.y - 1.4, 9.2, 5.0), dk)
			_poly([p + Vector2(-5.4, -1.4), p + Vector2(0, -5.0), p + Vector2(5.4, -1.4)], Color(0.62, 0.50, 0.36))
		"kite":
			_poly([p + Vector2(0, -5.4), p + Vector2(3.4, 0), p + Vector2(0, 5.0), p + Vector2(-3.4, 0)], Color(0.86, 0.74, 0.38))
			draw_line(p + Vector2(0, 2.6), p + Vector2(2.6, 5.6), dk, 1.0, true)
		"peak":
			_draw_mtn(p, 5.0, Color(0.56, 0.58, 0.64), true, dk)
		"tree":
			draw_rect(Rect2(p.x - 1.0, p.y, 2.0, 4.6), dk)
			draw_circle(p + Vector2(0, -1.6), 3.8, Color(0.42, 0.62, 0.36))
			draw_circle(p + Vector2(-0.8, -0.6), 2.2, Color(0.86, 0.54, 0.60))
		"altar":
			draw_rect(Rect2(p.x - 3.4, p.y, 6.8, 3.0), dk)
			draw_rect(Rect2(p.x - 1.4, p.y - 4.6, 2.8, 4.8), Color(0.86, 0.88, 0.94))
			draw_circle(p + Vector2(0, -5.2), 1.5, Color(0.96, 0.92, 0.70))
		_:
			draw_circle(p, 2.4, dk)

func _draw_map_art() -> void:
	var mr := MAP_RECT
	var ink := Color(0.32, 0.24, 0.15)
	_map_region_rects.clear()
	_rr(mr, Color(0.58, 0.69, 0.70), 4)
	draw_rect(Rect2(mr.position.x + 4.0, mr.position.y + 4.0, mr.size.x - 8.0, 9.0), Color(0.42, 0.31, 0.18, 0.10))
	# sea waves around the continent
	for wp in [[36, 110], [80, 60], [960, 90], [975, 640], [900, 780], [320, 815], [720, 812], [26, 640], [500, 24], [640, 30]]:
		var p := _mmap_pos(float(wp[0]), float(wp[1]))
		draw_arc(p, 5.0, PI * 1.1, PI * 1.9, 8, _ta(Color(0.22, 0.38, 0.44), 0.55), 1.4, true)
	# continent outline (world coordinates)
	var land_pts := [[44, 186], [96, 118], [214, 104], [330, 58], [470, 22], [624, 38], [762, 94], [892, 144], [982, 232], [998, 332], [968, 430], [996, 520], [948, 640], [900, 722], [820, 798], [700, 814], [600, 804], [470, 786], [300, 808], [160, 804], [58, 780], [12, 688], [34, 600], [16, 470], [46, 360]]
	var lp := _mmap_pts(land_pts)
	_poly(lp, Color(0.83, 0.77, 0.58))
	draw_polyline(_pp(lp + [lp[0]]), ink, 1.8, true)
	# --- Region 5: The Spiral Cloister crag (north-west)
	var c5 := _mmap_pos(105, 262)
	_poly(_ell_poly(c5, 44, 36), Color(0.52, 0.48, 0.60, 0.50))
	_draw_mtn(_mmap_pos(76, 252), 13.0, Color(0.48, 0.44, 0.56), false, ink)
	_draw_mtn(_mmap_pos(102, 238), 15.0, Color(0.52, 0.47, 0.60), true, ink)
	_draw_mtn(_mmap_pos(130, 262), 11.0, Color(0.46, 0.42, 0.54), false, ink)
	draw_arc(_mmap_pos(92, 274), 8.0, 0.4, 5.2, 10, Color(0.42, 0.32, 0.58, 0.8), 1.6, true)
	# --- Region 4: Hollowmere marsh (west)
	var c4 := _mmap_pos(150, 460)
	_poly(_ell_poly(c4, 62, 62), Color(0.54, 0.63, 0.45, 0.55))
	draw_circle(_mmap_pos(128, 430), 11.0, Color(0.42, 0.58, 0.68))
	draw_circle(_mmap_pos(128, 430) + Vector2(-2, -2), 7.5, Color(0.62, 0.78, 0.82))
	draw_circle(_mmap_pos(92, 520), 8.0, Color(0.42, 0.58, 0.68))
	draw_circle(_mmap_pos(92, 520) + Vector2(-1.5, -1.5), 5.4, Color(0.62, 0.78, 0.82))
	for rp in [[176, 470], [188, 486], [170, 500], [160, 520], [192, 440], [118, 552], [104, 470]]:
		var rq := _mmap_pos(float(rp[0]), float(rp[1]))
		draw_line(rq + Vector2(0, 3.0), rq + Vector2(0, -3.0), Color(0.34, 0.46, 0.30, 0.85), 1.2, true)
		draw_line(rq + Vector2(0, 1.0), rq + Vector2(2.2, -1.6), Color(0.34, 0.46, 0.30, 0.85), 1.1, true)
		draw_line(rq + Vector2(0, 1.0), rq + Vector2(-2.2, -1.6), Color(0.34, 0.46, 0.30, 0.85), 1.1, true)
	# --- Region 6: Galecliff Highlands (north)
	var c6 := _mmap_pos(470, 100)
	_poly(_ell_poly(c6, 78, 38), Color(0.56, 0.66, 0.69, 0.48))
	_draw_mtn(_mmap_pos(408, 96), 12.0, Color(0.56, 0.56, 0.58), true, ink)
	_draw_mtn(_mmap_pos(452, 82), 15.0, Color(0.60, 0.60, 0.62), true, ink)
	_draw_mtn(_mmap_pos(548, 96), 14.0, Color(0.54, 0.55, 0.60), true, ink)
	_draw_mtn(_mmap_pos(506, 122), 10.0, Color(0.58, 0.58, 0.62), false, ink)
	for wl in [[420, 132], [520, 52], [580, 148], [360, 86]]:
		var wq := _mmap_pos(float(wl[0]), float(wl[1]))
		draw_arc(wq, 5.0, 0.2, 2.6, 8, _ta(Color(0.36, 0.50, 0.58), 0.7), 1.2, true)
		draw_arc(wq + Vector2(5.0, 2.0), 4.0, 0.4, 2.8, 8, _ta(Color(0.36, 0.50, 0.58), 0.6), 1.1, true)
	# --- Region 8: The Veil Gate plateau (east)
	var c8 := _mmap_pos(924, 318)
	_poly(_ell_poly(c8, 40, 86), Color(0.55, 0.50, 0.64, 0.52))
	for cl in [[902, 148], [928, 136], [952, 150], [880, 180]]:
		var cq := _mmap_pos(float(cl[0]), float(cl[1]))
		draw_circle(cq, 7.0, Color(0.95, 0.94, 0.96, 0.7))
		draw_circle(cq + Vector2(6.0, 1.5), 5.0, Color(0.95, 0.94, 0.96, 0.6))
	for cl2 in [[900, 368], [944, 356], [962, 496], [872, 512]]:
		var cq2 := _mmap_pos(float(cl2[0]), float(cl2[1]))
		draw_arc(cq2, 6.0, PI * 0.1, PI * 0.9, 8, _ta(Color(0.40, 0.34, 0.54), 0.55), 1.2, true)
	# --- Region 2: The Sunken Reach (north-east coast)
	var c2 := _mmap_pos(770, 268)
	_poly(_ell_poly(c2, 58, 48), Color(0.50, 0.67, 0.76, 0.50))
	draw_circle(_mmap_pos(760, 246), 17.0, Color(0.40, 0.56, 0.68))
	draw_circle(_mmap_pos(760, 246) + Vector2(-3, -2), 12.0, Color(0.58, 0.74, 0.80))
	draw_arc(_mmap_pos(760, 246), 7.0, PI * 1.1, PI * 1.9, 8, Color(0.88, 0.94, 0.94, 0.75), 1.3, true)
	for dq in [[716, 300], [736, 330], [780, 360], [820, 286], [850, 350], [690, 220]]:
		var dp := _mmap_pos(float(dq[0]), float(dq[1]))
		draw_line(dp + Vector2(-2.6, 2.6), dp + Vector2(-2.6, -2.6), _ta(ink, 0.7), 1.6, true)
		draw_line(dp + Vector2(2.6, 2.6), dp + Vector2(2.6, -2.6), _ta(ink, 0.7), 1.6, true)
		draw_line(dp + Vector2(-3.6, -2.6), dp + Vector2(3.6, -2.6), _ta(ink, 0.7), 1.4, true)
	# river from the highlands down through the vale into the Sunken Reach and the sea
	var river_pts := [[540, 70], [612, 138], [682, 196], [744, 232], [792, 252], [856, 286], [922, 300], [986, 330]]
	var rv := _pp(_mmap_pts(river_pts))
	draw_polyline(rv, Color(0.36, 0.52, 0.60), 5.5, true)
	draw_polyline(rv, Color(0.60, 0.76, 0.80), 2.6, true)
	# --- Region 1: Lumen Hollow Vale (south-west)
	var c1 := _mmap_pos(330, 548)
	_poly(_ell_poly(c1, 86, 70), Color(0.54, 0.68, 0.42, 0.55))
	for tp in [[246, 470], [292, 500], [372, 468], [430, 366], [470, 322], [404, 322], [330, 620], [226, 556], [300, 430], [452, 442], [364, 404], [266, 660], [180, 600]]:
		_draw_tree_blob(_mmap_pos(float(tp[0]), float(tp[1])), 6.0, ink)
	draw_circle(_mmap_pos(606, 412), 9.0, Color(0.42, 0.58, 0.68))
	draw_circle(_mmap_pos(606, 412) + Vector2(-1.5, -1.5), 6.0, Color(0.62, 0.78, 0.82))
	# --- Region 3: Emberdeep (south-east of the vale)
	var c3 := _mmap_pos(630, 620)
	_poly(_ell_poly(c3, 64, 62), Color(0.52, 0.40, 0.34, 0.58))
	_draw_mtn(_mmap_pos(612, 592), 13.0, Color(0.40, 0.31, 0.30), false, ink)
	draw_circle(_mmap_pos(614, 586), 2.6, Color(0.95, 0.55, 0.24, 0.9))
	for lv in [[560, 640], [592, 660], [640, 690], [684, 652], [712, 704], [664, 742], [536, 700], [588, 730]]:
		var lq := _mmap_pos(float(lv[0]), float(lv[1]))
		draw_circle(lq, 5.0, Color(0.88, 0.46, 0.22, 0.35))
		draw_circle(lq, 2.4, Color(0.96, 0.60, 0.26, 0.9))
	var lava_line := _pp(_mmap_pts([[548, 628], [594, 668], [648, 684], [692, 668], [724, 712]]))
	draw_polyline(lava_line, Color(0.86, 0.44, 0.20, 0.75), 2.0, true)
	# --- Region 7: The Drowning Coast (far south-west shore)
	var c7 := _mmap_pos(182, 722)
	_poly(_ell_poly(c7, 64, 38), Color(0.80, 0.74, 0.56, 0.60))
	for sh in [[70, 690], [92, 730], [118, 772], [210, 790], [262, 760], [292, 720], [230, 668]]:
		var sq := _mmap_pos(float(sh[0]), float(sh[1]))
		draw_arc(sq, 5.0, PI * 1.05, PI * 1.95, 8, Color(0.92, 0.96, 0.94, 0.75), 1.3, true)
		draw_arc(sq + Vector2(4.0, 2.0), 4.0, PI * 1.05, PI * 1.95, 8, _ta(Color(0.30, 0.46, 0.52), 0.55), 1.1, true)
	# --- landmarks (small icons, all regions)
	if _has_world():
		var w: Dictionary = model["world"]
		for lm in w.get("landmarks", []):
			var lmd: Dictionary = lm
			_draw_map_landmark(str(lmd.get("icon", "")), _mmap_pos(float(lmd.get("x", 0)), float(lmd.get("y", 0))))
		# region names
		for rg in w.get("regions", []):
			var rd: Dictionary = rg
			var rid := str(rd.get("id", ""))
			if not MAP_REGION_LABEL.has(rid):
				continue
			var lw: Array = MAP_REGION_LABEL[rid]
			var rname := str(rd.get("name", "")).to_upper()
			var rp2 := _mmap_pos(float(lw[0]), float(lw[1]))
			var f: Font = get_theme_default_font()
			var tw: float = f.get_string_size(rname, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9).x
			_map_region_rects.append(Rect2(rp2.x - tw * 0.5, rp2.y - 10.0, tw, 13.0))
			_txtc(rp2.x + 0.6, rp2.y + 0.6, rname, 9, _ta(Color(0.96, 0.92, 0.80), 0.75), true)
			_txtc(rp2.x, rp2.y, rname, 9, Color(0.30, 0.22, 0.13), true)
	_rr(mr, Color(0, 0, 0, 0), 4, _ta(ink, 0.9), 2)

func _draw_map_roads() -> void:
	if not _has_world():
		# legacy map model fallback
		var nodes: Array = model.get("nodes", [])
		var links: Array = model.get("links", [])
		for l in links:
			var ld: Array = l
			var a: int = int(ld[0])
			var b: int = int(ld[1])
			if a < 0 or b < 0 or a >= nodes.size() or b >= nodes.size():
				continue
			var na: Array = nodes[a]
			var nb: Array = nodes[b]
			if _is_hidden_node(na) or _is_hidden_node(nb):
				continue
			var pa := _mmap_pos(float(na[2]), float(na[3]))
			var pb := _mmap_pos(float(nb[2]), float(nb[3]))
			var sa := _map_state_of(str(na[0]))
			var sb := _map_state_of(str(nb[0]))
			if (sa == "visited" or sa == "unvisited") and (sb == "visited" or sb == "unvisited"):
				draw_line(pa, pb, Color(0.36, 0.27, 0.17, 0.95), 6.5, true)
				draw_line(pa, pb, Color(0.80, 0.68, 0.44, 0.98), 3.6, true)
			else:
				draw_dashed_line(pa, pb, Color(0.42, 0.38, 0.34, 0.45), 2.2, 5.0, true)
		return
	var w: Dictionary = model["world"]
	var locs: Dictionary = {}
	for l in w.get("locations", []):
		locs[str((l as Dictionary).get("id", ""))] = l
	for r in w.get("routes", []):
		var rt: Dictionary = r
		var a_id := str(rt.get("from", ""))
		var b_id := str(rt.get("to", ""))
		if not locs.has(a_id) or not locs.has(b_id):
			continue
		var la: Dictionary = locs[a_id]
		var lb: Dictionary = locs[b_id]
		if bool(la.get("hidden", false)) or bool(lb.get("hidden", false)):
			continue
		var pa2 := _mmap_pos(float(la.get("x", 0)), float(la.get("y", 0)))
		var pb2 := _mmap_pos(float(lb.get("x", 0)), float(lb.get("y", 0)))
		var sa2 := _map_state_of(a_id)
		var sb2 := _map_state_of(b_id)
		var kind := str(rt.get("kind", "road"))
		var sea: bool = kind in ["boat", "ferry"]
		var open_ab: bool = (sa2 == "visited" or sa2 == "unvisited") and (sb2 == "visited" or sb2 == "unvisited")
		if open_ab:
			if sea:
				draw_dashed_line(pa2, pb2, Color(0.28, 0.46, 0.58, 0.95), 2.6, 5.0, true)
			else:
				draw_line(pa2, pb2, Color(0.38, 0.28, 0.17, 0.9), 4.6, true)
				draw_line(pa2, pb2, Color(0.82, 0.70, 0.46, 0.98), 2.4, true)
		else:
			var far: bool = sa2 == "future" or sb2 == "future"
			var col: Color = Color(0.30, 0.48, 0.60, 0.66) if sea else (Color(0.48, 0.38, 0.26, 0.62) if far else Color(0.42, 0.38, 0.34, 0.55))
			draw_dashed_line(pa2, pb2, col, 1.6 if far else 2.0, 4.5, true)
		if sea:
			var mid := (pa2 + pb2) * 0.5
			_poly([mid + Vector2(0, -5.0), mid + Vector2(3.4, 3.0), mid + Vector2(-3.4, 3.0)], Color(0.92, 0.88, 0.74, 0.95))
			draw_line(mid + Vector2(0, -5.0), mid + Vector2(0, 3.6), Color(0.30, 0.24, 0.16, 0.9), 1.0, true)

func _rect_hits_point(r: Rect2, p: Vector2, rad: float) -> bool:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return q.distance_to(p) < rad

func _label_fits(r: Rect2, placed: Array, node_pos: Array, self_pos: Vector2) -> bool:
	for pr in placed:
		if (pr as Rect2).intersects(r):
			return false
	for np in node_pos:
		var q: Vector2 = np
		if q.distance_to(self_pos) < 1.0:
			continue
		if _rect_hits_point(r, q, 10.5):
			return false
	return true

func _draw_map_glyph_scaled(kind: String, p: Vector2, ink: Color, k: float) -> void:
	# kinds reused from the original map ids: village, forest, ruins, caves, gate, temple
	match kind:
		"village":
			draw_rect(Rect2(p.x - 5.0 * k, p.y - 1.0 * k, 10.0 * k, 6.5 * k), ink, true)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6.8 * k, -1.0 * k), p + Vector2(0, -6.8 * k), p + Vector2(6.8 * k, -1.0 * k)]), ink)
			draw_rect(Rect2(p.x - 1.2, p.y + 1.8 * k, 2.4, 3.6 * k), Color(0.92, 0.76, 0.42), true)
		"forest":
			draw_rect(Rect2(p.x - 1.2, p.y + 1.6 * k, 2.4, 5.2 * k), ink, true)
			draw_circle(p + Vector2(0, -3.4 * k), 5.2 * k, ink)
			draw_circle(p + Vector2(-3.4 * k, 0), 3.8 * k, ink)
			draw_circle(p + Vector2(3.4 * k, 0), 3.8 * k, ink)
		"ruins":
			for cx in [-5, 0, 5]:
				draw_rect(Rect2(p.x + float(cx) * k - 1.3, p.y - 4.4 * k, 2.6, 8.8 * k), ink, true)
			draw_rect(Rect2(p.x - 6.8 * k, p.y - 6.0 * k, 13.6 * k, 2.2), ink, true)
			draw_rect(Rect2(p.x - 6.8 * k, p.y + 3.6 * k, 13.6 * k, 2.2), ink, true)
		"caves":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6.8 * k, 4.4 * k), p + Vector2(-0.8 * k, -6.0 * k), p + Vector2(6.8 * k, 4.4 * k)]), ink)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-2.8 * k, 4.4 * k), p + Vector2(0, -1.2 * k), p + Vector2(2.8 * k, 4.4 * k)]), Color(0.88, 0.52, 0.28))
		"gate", "veilgate":
			draw_rect(Rect2(p.x - 6.0 * k, p.y - 3.4 * k, 2.8 * k, 8.6 * k), ink, true)
			draw_rect(Rect2(p.x + 3.2 * k, p.y - 3.4 * k, 2.8 * k, 8.6 * k), ink, true)
			draw_arc(p + Vector2(0, -2.6 * k), 4.6 * k, PI, TAU, 10, ink, 2.4 * k, true)
		"temple":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6.8 * k, 5.2 * k), p + Vector2(-4.2 * k, 0), p + Vector2(-2.6 * k, 0), p + Vector2(0, -6.0 * k), p + Vector2(2.6 * k, 0), p + Vector2(4.2 * k, 0), p + Vector2(6.8 * k, 5.2 * k)]), ink)
			draw_circle(p + Vector2(0, -0.9 * k), 1.4 * k, Color(0.92, 0.94, 0.98))
		"outpost":
			draw_rect(Rect2(p.x - 2.2 * k, p.y - 1.6 * k, 4.4 * k, 6.8 * k), ink, true)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3.2 * k, -1.6 * k), p + Vector2(0, -6.2 * k), p + Vector2(3.2 * k, -1.6 * k)]), ink)
			draw_line(p + Vector2(0, -6.2 * k), p + Vector2(3.4 * k, -8.2 * k), ink, 1.4, true)
		"area", "yard":
			draw_line(p + Vector2(-4.4 * k, 4.4 * k), p + Vector2(4.4 * k, -4.4 * k), ink, 2.2, true)
			draw_line(p + Vector2(-4.4 * k, -4.4 * k), p + Vector2(4.4 * k, 4.4 * k), ink, 2.2, true)
		_:
			draw_circle(p, 3.2 * k, ink)

func _draw_map_glyph(id: String, p: Vector2, ink: Color) -> void:
	match id:
		"village":
			draw_rect(Rect2(p.x - 6.0, p.y - 1.0, 12.0, 7.5), ink, true)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -1), p + Vector2(0, -8), p + Vector2(8, -1)]), ink)
			draw_rect(Rect2(p.x - 1.5, p.y + 2.0, 3.0, 4.5), Color(0.88, 0.70, 0.36), true)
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
			draw_colored_polygon(PackedVector2Array([p + Vector2(-3.5, 5), p + Vector2(0, -1.5), p + Vector2(3.5, 5)]), Color(0.80, 0.46, 0.26))
			draw_circle(p + Vector2(0, 2.5), 1.6, Color(1.0, 0.78, 0.4, 0.95))
		"veilgate":
			draw_rect(Rect2(p.x - 7.0, p.y - 4.0, 3.2, 10.0), ink, true)
			draw_rect(Rect2(p.x + 3.8, p.y - 4.0, 3.2, 10.0), ink, true)
			draw_arc(p + Vector2(0, -3.0), 5.4, PI, TAU, 10, ink, 2.8, true)
		"temple":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 6), p + Vector2(-5, 0), p + Vector2(-3, 0), p + Vector2(0, -7), p + Vector2(3, 0), p + Vector2(5, 0), p + Vector2(8, 6)]), ink)
			draw_circle(p + Vector2(0, -1.0), 1.7, Color(0.92, 0.94, 0.98))
		_:
			draw_circle(p, 3.5, ink)

func _draw_map_nodes() -> void:
	var cur := str(model.get("current", ""))
	var world_mode: bool = _has_world()
	var placed: Array = []
	for rr in _map_region_rects:
		placed.append(rr)
	var node_positions: Array = []
	for nr in _map_node_rects:
		node_positions.append((nr as Dictionary)["pos"])
	# pass 1: node markers
	for nr in _map_node_rects:
		var nd: Dictionary = nr
		var id := str(nd.get("id", ""))
		var p: Vector2 = nd["pos"]
		var st := str(nd.get("state", "unknown"))
		var kind := str(nd.get("kind", id))
		var col: Color = MAP_AREA_COL.get(kind, MAP_AREA_COL.get(id, Color(0.72, 0.62, 0.42)))
		var rg := Data.world_region(str(nd.get("region", "")))
		if not rg.is_empty():
			col = Color(str(rg.get("color", "#b89a5e")))
		if id == cur:
			draw_arc(p, 15.5, 0.0, TAU, 28, _ta(GOLD, 0.95), 2.6, true)
			draw_arc(p, 18.5, 0.0, TAU, 28, _ta(GOLD, 0.35), 1.6, true)
		if id == _hover_node or id == _sel_node:
			draw_arc(p, 14.5, 0.0, TAU, 24, _ta(CREAM, 0.95), 2.0, true)
		if world_mode:
			if st == "future":
				draw_circle(p + Vector2(0.0, 1.6), 8.2, Color(0.10, 0.07, 0.05, 0.25))
				draw_circle(p, 8.2, Color(0.89, 0.83, 0.67))
				draw_arc(p, 8.2, 0.0, TAU, 20, _ta(Color(0.36, 0.28, 0.18), 0.9), 1.4, true)
				draw_circle(p, 3.3, col.darkened(0.12))
			elif st == "unknown":
				draw_circle(p + Vector2(0.0, 1.6), 9.6, Color(0.10, 0.07, 0.05, 0.28))
				draw_circle(p, 9.6, Color(0.50, 0.48, 0.44))
				draw_arc(p, 9.6, 0.0, TAU, 20, _ta(Color(0.24, 0.20, 0.16), 0.85), 1.3, true)
				_txtc(p.x, p.y + 3.8, "?", 11, Color(0.94, 0.90, 0.80), true)
			elif st == "locked":
				draw_circle(p + Vector2(0.0, 1.6), 10.4, Color(0.10, 0.07, 0.05, 0.30))
				draw_circle(p, 10.4, Color(0.58, 0.55, 0.50))
				draw_arc(p, 10.4, 0.0, TAU, 20, _ta(Color(0.26, 0.22, 0.18), 0.85), 1.3, true)
				draw_rect(Rect2(p.x - 3.6, p.y - 0.6, 7.2, 5.6), Color(0.16, 0.14, 0.16, 0.95), true)
				draw_arc(p + Vector2(0, -0.8), 2.6, PI, TAU, 8, Color(0.16, 0.14, 0.16, 0.95), 1.6, true)
			else:
				draw_circle(p + Vector2(0.0, 1.8), 11.0, Color(0.10, 0.07, 0.05, 0.32))
				draw_circle(p, 11.0, Color(0.22, 0.17, 0.12))
				draw_circle(p, 9.0, col.lightened(0.08))
				draw_circle(p + Vector2(-2.2, -2.8), 4.6, _ta(Color(1, 1, 1), 0.15))
				_draw_map_glyph_scaled(kind, p, Color(0.14, 0.11, 0.08), 0.72)
				if st == "visited" and id != cur:
					var tb := p + Vector2(8.0, -7.5)
					draw_circle(tb, 4.4, Color(0.20, 0.46, 0.28))
					draw_arc(tb, 4.4, 0.0, TAU, 12, Color(0.96, 0.90, 0.72), 1.1, true)
					draw_line(tb + Vector2(-1.9, 0.1), tb + Vector2(-0.6, 1.6), Color(0.98, 0.94, 0.82), 1.4, true)
					draw_line(tb + Vector2(-0.6, 1.6), tb + Vector2(2.1, -1.6), Color(0.98, 0.94, 0.82), 1.4, true)
		else:
			draw_circle(p + Vector2(0.0, 2.5), 17.0, Color(0.10, 0.07, 0.05, 0.35))
			draw_circle(p, 16.5, Color(0.20, 0.16, 0.12))
			draw_circle(p, 14.0, col)
			if st == "unknown":
				_txtc(p.x, p.y + 5.0, "?", 15, Color(0.94, 0.90, 0.80), true)
			elif st == "locked":
				draw_rect(Rect2(p.x - 5.5, p.y - 1.0, 11.0, 8.5), Color(0.13, 0.12, 0.16, 0.95), true)
				draw_arc(p + Vector2(0, -1.0), 4.0, PI, TAU, 10, Color(0.13, 0.12, 0.16, 0.95), 2.2, true)
			else:
				_draw_map_glyph(id, p, Color(0.14, 0.11, 0.08))
	# pass 2: labels, most important first, with collision avoidance
	var order: Array = []
	for nr in _map_node_rects:
		var nd2: Dictionary = nr
		var nid := str(nd2.get("id", ""))
		var s2 := str(nd2.get("state", "unknown"))
		var pr := 5
		if nid == _sel_node or nid == _hover_node or nid == cur:
			pr = 0
		elif s2 == "visited" or s2 == "unvisited":
			pr = 1
		elif s2 == "future":
			pr = 2
		elif s2 == "locked":
			pr = 3
		order.append({"nd": nd2, "pr": pr})
	order.sort_custom(func(a, b): return int(a["pr"]) < int(b["pr"]))
	for item in order:
		var nd3: Dictionary = item["nd"]
		var id2 := str(nd3.get("id", ""))
		var p2: Vector2 = nd3["pos"]
		var st2 := str(nd3.get("state", "unknown"))
		var forced: bool = id2 == _sel_node or id2 == _hover_node or id2 == cur or st2 == "visited" or st2 == "unvisited"
		var label := str(nd3.get("name", id2))
		if not world_mode:
			if st2 == "unknown":
				label += " (?)"
			elif st2 == "locked":
				label += " (locked)"
			if id2 == cur:
				label += " - you"
		var fs := 9 if world_mode else 11
		var f: Font = get_theme_default_font()
		var tw: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
		var rects_try: Array = [
			Rect2(p2.x - tw * 0.5 - 1.5, p2.y - 15.5 - fs, tw + 3.0, fs + 3.0),
			Rect2(p2.x - tw * 0.5 - 1.5, p2.y + 8.0, tw + 3.0, fs + 3.0),
			Rect2(p2.x + 13.0, p2.y - fs * 0.5 - 1.0, tw + 3.0, fs + 3.0),
			Rect2(p2.x - 13.0 - tw - 3.0, p2.y - fs * 0.5 - 1.0, tw + 3.0, fs + 3.0),
		]
		var chosen := Rect2()
		var found_slot := false
		for rtry in rects_try:
			var r0: Rect2 = rtry
			if not MAP_RECT.grow(-2.0).encloses(r0):
				continue
			if _label_fits(r0, placed, node_positions, p2):
				chosen = r0
				found_slot = true
				break
		if not found_slot:
			if not forced:
				continue
			chosen = rects_try[0]
		placed.append(chosen)
		var ly: float = chosen.position.y + fs + 0.2
		var lx: float = chosen.position.x + chosen.size.x * 0.5
		var lcol: Color = Color(0.24, 0.17, 0.09)
		if st2 == "future":
			lcol = Color(0.36, 0.29, 0.20)
		elif st2 == "locked":
			lcol = Color(0.42, 0.38, 0.34)
		elif st2 == "unknown":
			lcol = Color(0.40, 0.38, 0.35)
		if id2 == cur:
			lcol = Color(0.46, 0.24, 0.05)
		_txtc(lx + 0.6, ly + 0.6, label, fs, _ta(CREAM, 0.82), world_mode == false or forced)
		_txtc(lx, ly, label, fs, lcol, world_mode == false or forced)

func _fit_strip_text(s: String, max_chars: int) -> String:
	if s.length() <= max_chars:
		return s
	return s.substr(0, max_chars - 2).strip_edges() + ".."

func _draw_map_strip() -> void:
	_draw_strip_panel()
	var id := _hover_node if _hover_node != "" else _sel_node
	if id != "":
		var nd := _map_node_entry(id)
		if not nd.is_empty():
			var nm := str(nd.get("name", id))
			var st := str(nd.get("state", "unknown"))
			var state_txt := "Undiscovered"
			var scol := Color(0.66, 0.64, 0.60)
			if st == "visited":
				state_txt = "Visited"
				scol = GOLD
			elif st == "unvisited":
				state_txt = "Not visited"
				scol = Color(0.62, 0.78, 0.92)
			elif st == "locked":
				state_txt = "Locked"
				scol = Color(0.74, 0.58, 0.58)
			elif st == "future":
				state_txt = "Future region"
				scol = Color(0.80, 0.72, 0.52)
			var wl: Dictionary = Data.world_location(id) if _has_world() else {}
			var line := "Tap to travel there."
			if st == "locked":
				line = str((model.get("notes", {}) as Dictionary).get(id, "Locked."))
			elif st == "future":
				var rg: Dictionary = Data.world_region(str(wl.get("region", "")))
				var ch_txt := "Chapter " + str(wl.get("chapter", rg.get("chapters", "?")))
				line = "%s - %s. %s" % [str(rg.get("name", "Myravel")), ch_txt, str(wl.get("desc", "A future part of the journey."))]
				line = _fit_strip_text(line, 74)
			elif st == "unknown":
				line = "Not discovered yet. Explore to reveal this place."
			elif not wl.is_empty():
				var rg2: Dictionary = Data.world_region(str(wl.get("region", "")))
				line = "%s - Chapter %s. Tap to travel there." % [str(rg2.get("name", "Myravel")), str(wl.get("chapter", "?"))]
			_txt(Vector2(566, 552), nm, 15, Color(0.97, 0.90, 0.76), HORIZONTAL_ALIGNMENT_LEFT, 280.0, true)
			_txt(Vector2(846, 552), state_txt, 12, scol, HORIZONTAL_ALIGNMENT_RIGHT, 140.0, true)
			_txt(Vector2(566, 570), line, 10, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, 426.0)
			return
	_txt(Vector2(566, 550), "The world of Myravel", 14, Color(0.80, 0.72, 0.55), HORIZONTAL_ALIGNMENT_LEFT, 420.0, true)
	_txt(Vector2(566, 570), "Gold ring: you. Padlock: locked. Hollow ring: future region. Check: visited.", 10, Color(0.86, 0.78, 0.62), HORIZONTAL_ALIGNMENT_LEFT, 426.0)

# ------------------------------------------------------------------ bottom tabs
func _draw_tabs() -> void:
	for i in TAB_MODES.size():
		var cx: float = TAB_X0 + i * TAB_STEP
		var m := str(TAB_MODES[i])
		var active: bool = m == mode
		var c := Vector2(cx, 590.0)
		if active:
			draw_circle(c, 30.0, _ta(ORANGE, 0.16))
			draw_circle(c, 24.0, _ta(ORANGE, 0.22))
		match i:
			0:
				_draw_stall(c, 22.0)
			1:
				_draw_satchel(c, 22.0)
			2:
				_draw_book_tab(c, 20.0)
			_:
				_draw_compass_icon(c, 20.0)
		_txtc(cx, 624.0, str(TAB_LABELS[i]), 15, INK, true)
		if active:
			draw_line(Vector2(cx - 38.0, 630.0), Vector2(cx + 38.0, 630.0), _ta(ORANGE, 0.9), 3.0, true)

func _draw_book_tab(c: Vector2, r: float) -> void:
	_poly([c + Vector2(-r * 0.9, -r * 0.55), c + Vector2(0, -r * 0.72), c + Vector2(0, r * 0.66), c + Vector2(-r * 0.9, r * 0.5)], Color(0.98, 0.94, 0.82))
	_poly([c + Vector2(r * 0.9, -r * 0.55), c + Vector2(0, -r * 0.72), c + Vector2(0, r * 0.66), c + Vector2(r * 0.9, r * 0.5)], Color(0.92, 0.87, 0.74))
	draw_polyline(_pp([c + Vector2(-r * 0.9, r * 0.5), c + Vector2(-r * 0.9, -r * 0.55), c + Vector2(0, -r * 0.72), c + Vector2(r * 0.9, -r * 0.55), c + Vector2(r * 0.9, r * 0.5)]), Color(0.42, 0.28, 0.15), maxf(2.0, r * 0.16), true)
	draw_line(c + Vector2(0, -r * 0.7), c + Vector2(0, r * 0.64), Color(0.42, 0.28, 0.15), maxf(1.8, r * 0.14), true)
	for k in 3:
		var yy: float = -r * 0.3 + k * r * 0.26
		draw_line(c + Vector2(-r * 0.68, yy - r * 0.04), c + Vector2(-r * 0.2, yy - r * 0.1), Color(0.5, 0.38, 0.24), maxf(1.2, r * 0.09), true)
		draw_line(c + Vector2(r * 0.2, yy - r * 0.1), c + Vector2(r * 0.68, yy - r * 0.04), Color(0.5, 0.38, 0.24), maxf(1.2, r * 0.09), true)
	_poly([c + Vector2(-r * 0.26, r * 0.5), c + Vector2(-r * 0.02, r * 0.46), c + Vector2(-r * 0.02, r * 0.98), c + Vector2(-r * 0.14, r * 0.84), c + Vector2(-r * 0.26, r * 0.98)], ORANGE)

func _draw_compass_icon(c: Vector2, r: float) -> void:
	draw_circle(c, r * 0.94, Color(0.42, 0.30, 0.18))
	draw_circle(c, r * 0.8, Color(0.94, 0.87, 0.71))
	for a in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		_poly([c + n * r * 0.09, c + d * r * 0.55, c - n * r * 0.09], Color(0.62, 0.48, 0.30))
	for i in 4:
		var a2: float = -PI * 0.5 + i * PI * 0.5
		var d2 := Vector2(cos(a2), sin(a2))
		var n2 := Vector2(-d2.y, d2.x)
		var tip := c + d2 * r * 0.78
		_poly([c, c - n2 * r * 0.12, tip], ORANGE_L if i == 0 else Color(0.98, 0.92, 0.78))
		_poly([c, tip, c + n2 * r * 0.12], ORANGE if i == 0 else Color(0.52, 0.39, 0.24))
	draw_circle(c, r * 0.12, Color(0.30, 0.21, 0.12))

func _draw_stall(c: Vector2, r: float) -> void:
	var wood := Color(0.42, 0.27, 0.15)
	var wood_l := Color(0.58, 0.40, 0.22)
	draw_line(c + Vector2(-r * 0.62, -r * 0.1), c + Vector2(-r * 0.62, r * 0.72), wood, maxf(2.4, r * 0.12), true)
	draw_line(c + Vector2(r * 0.62, -r * 0.1), c + Vector2(r * 0.62, r * 0.72), wood, maxf(2.4, r * 0.12), true)
	draw_rect(Rect2(c.x - r * 0.78, c.y + r * 0.32, r * 1.56, r * 0.4), wood_l)
	draw_rect(Rect2(c.x - r * 0.78, c.y + r * 0.32, r * 1.56, r * 0.1), Color(0.72, 0.52, 0.3))
	draw_rect(Rect2(c.x - r * 0.78, c.y + r * 0.64, r * 1.56, r * 0.1), Color(0.26, 0.16, 0.09))
	draw_circle(c + Vector2(-r * 0.42, r * 0.22), r * 0.14, Color(0.86, 0.28, 0.22))
	draw_rect(Rect2(c.x - r * 0.47, c.y + r * 0.02, r * 0.1, r * 0.12), Color(0.78, 0.86, 0.93))
	draw_rect(Rect2(c.x + r * 0.24, c.y + r * 0.06, r * 0.34, r * 0.28), Color(0.36, 0.24, 0.15))
	draw_rect(Rect2(c.x + r * 0.24, c.y + r * 0.14, r * 0.34, r * 0.06), Color(0.6, 0.56, 0.5))
	draw_circle(c + Vector2(r * 0.41, r * 0.2), r * 0.1, Color(0.86, 0.72, 0.34))
	for k in 5:
		var x0: float = c.x - r * 0.86 + k * r * 0.344
		var col: Color = Color(0.78, 0.26, 0.2) if k % 2 == 0 else Color(0.93, 0.86, 0.7)
		_poly([Vector2(x0, c.y - r * 0.62), Vector2(x0 + r * 0.344, c.y - r * 0.62), Vector2(x0 + r * 0.344 + r * 0.08, c.y - r * 0.18), Vector2(x0 + r * 0.08, c.y - r * 0.18)], col)
	_poly([Vector2(c.x - r * 0.92, c.y - r * 0.72), Vector2(c.x + r * 0.92, c.y - r * 0.72), Vector2(c.x + r * 0.86, c.y - r * 0.58), Vector2(c.x - r * 0.86, c.y - r * 0.58)], Color(0.36, 0.24, 0.15))
	draw_rect(Rect2(c.x - r * 0.92, c.y - r * 0.78, r * 1.84, r * 0.1), Color(0.46, 0.31, 0.18))

func _draw_satchel(c: Vector2, r: float) -> void:
	var body := Color(0.66, 0.40, 0.20)
	var body_l := Color(0.83, 0.56, 0.30)
	var dk := Color(0.34, 0.20, 0.10)
	draw_line(c + Vector2(r * 0.3, -r * 0.55), c + Vector2(r * 0.62, -r * 0.88), Color(0.93, 0.86, 0.7), maxf(3.2, r * 0.2), true)
	draw_circle(c + Vector2(r * 0.64, -r * 0.9), r * 0.13, Color(0.98, 0.94, 0.82))
	draw_arc(c + Vector2(-r * 0.05, -r * 0.22), r * 0.52, deg_to_rad(195), deg_to_rad(345), 14, dk, maxf(2.4, r * 0.13), true)
	_rr(Rect2(c.x - r * 0.72, c.y - r * 0.3, r * 1.44, r * 1.12), body, int(r * 0.22), dk, 2)
	_rr(Rect2(c.x - r * 0.66, c.y - r * 0.24, r * 0.7, r * 0.9), _ta(body_l, 0.5), int(r * 0.18))
	_poly([c + Vector2(-r * 0.72, -r * 0.22), c + Vector2(r * 0.72, -r * 0.22), c + Vector2(r * 0.56, r * 0.28), c + Vector2(0, r * 0.42), c + Vector2(-r * 0.56, r * 0.28)], body_l)
	draw_polyline(_pp([c + Vector2(-r * 0.72, -r * 0.22), c + Vector2(r * 0.72, -r * 0.22), c + Vector2(r * 0.56, r * 0.28), c + Vector2(0, r * 0.42), c + Vector2(-r * 0.56, r * 0.28)]), dk, maxf(1.8, r * 0.08), true)
	draw_circle(c + Vector2(0, r * 0.28), r * 0.17, GOLD)
	draw_circle(c + Vector2(0, r * 0.28), r * 0.09, dk)

# ------------------------------------------------------------------ item icons
func _tint_of(id: String) -> Color:
	if TINTS.has(id):
		var c: Color = TINTS[id]
		return c
	return Color(0.78, 0.66, 0.44)

func _draw_item_icon(entry: Dictionary, c: Vector2, r: float) -> void:
	var id := str(entry.get("id", ""))
	var t := str(entry.get("type", ""))
	var sub := str(entry.get("sub", ""))
	var tint := _tint_of(id)
	if t == "weapon":
		if sub == "spear":
			_icon_spear(c, r, tint)
		elif sub == "scythe":
			_icon_scythe(c, r, tint)
		else:
			_icon_sword(c, r, tint, id == "cinder_edge")
	elif t == "armor":
		_icon_armor(id, c, r, tint)
	elif t == "helmet":
		if id == "hood":
			_icon_hood(c, r, tint)
		elif id == "circlet":
			_icon_circlet(c, r, tint)
		else:
			_icon_helm(c, r, tint, id == "ashen_helm")
	elif t == "accessory":
		if id == "pendant":
			_icon_pendant(c, r, tint)
		elif id == "ember_charm":
			_icon_flame(c, r, tint)
		elif id == "signet":
			_icon_ring(c, r, tint)
		elif id == "tidecharm":
			_icon_medallion(c, r, tint)
		else:
			_icon_heart(c, r, tint)
	else:
		match id:
			"potion":
				_icon_flask(c, r, tint, false)
			"tonic":
				_icon_flask(c, r, tint, true)
			"tidepearl":
				_icon_pearl(c, r, tint)
			"emberstone":
				_icon_gem(c, r, tint)
			"glowleaf":
				_icon_leaf(c, r, tint)
			"shard":
				_icon_shard(c, r, tint)
			_:
				_icon_bundle(c, r, tint)

func _icon_sword(c: Vector2, r: float, tint: Color, hot: bool) -> void:
	var d := Vector2(0.707, -0.707)
	var p := Vector2(0.707, 0.707)
	var base := c - d * r * 0.18
	var tip := c + d * r * 1.02
	var hw := r * 0.16
	if hot:
		draw_circle(c + d * r * 0.35, r * 0.6, Color(1.0, 0.5, 0.2, 0.18))
	_poly([base + p * hw, tip, base - p * hw], _tc(tint, 0.22))
	draw_line(base + p * hw * 0.25, tip - d * r * 0.06, Color(1, 1, 1, 0.7), maxf(1.2, r * 0.06), true)
	draw_line(base + p * hw, tip, _tc(tint, -0.3), maxf(1.2, r * 0.07), true)
	var gcol: Color = Color(0.96, 0.6, 0.28) if hot else GOLD
	draw_line(base - p * r * 0.38, base + p * r * 0.38, gcol, maxf(2.0, r * 0.17), true)
	draw_line(base - d * r * 0.14, base - d * r * 0.66, Color(0.36, 0.23, 0.14), maxf(2.2, r * 0.16), true)
	draw_line(base - d * r * 0.2 - p * r * 0.04, base - d * r * 0.6 - p * r * 0.04, Color(0.6, 0.42, 0.26), maxf(1.0, r * 0.05), true)
	draw_circle(base - d * r * 0.73, maxf(1.6, r * 0.12), gcol)

func _icon_spear(c: Vector2, r: float, tint: Color) -> void:
	var d := Vector2(0.707, -0.707)
	var p := Vector2(0.707, 0.707)
	var a := c - d * r * 1.02
	var b := c + d * r * 0.4
	draw_line(a, b, Color(0.5, 0.33, 0.2), maxf(2.4, r * 0.13), true)
	draw_line(a + p * r * 0.03, b + p * r * 0.03, Color(0.72, 0.52, 0.32), maxf(1.0, r * 0.05), true)
	var base := c + d * r * 0.34
	var tip := c + d * r * 1.12
	var mid := c + d * r * 0.62
	_poly([base, mid + p * r * 0.24, tip, mid - p * r * 0.24], _tc(tint, 0.22))
	draw_line(mid + p * r * 0.24, tip, _tc(tint, -0.32), maxf(1.2, r * 0.07), true)
	draw_line(base, tip, Color(1, 1, 1, 0.55), maxf(1.0, r * 0.05), true)
	_poly([base, base - d * r * 0.2 + p * r * 0.3, base - p * r * 0.08], _tc(tint, 0.05))
	_poly([base, base - d * r * 0.2 - p * r * 0.3, base + p * r * 0.08], _tc(tint, -0.05))
	draw_line(base - p * r * 0.3, base + p * r * 0.3, ORANGE, maxf(2.0, r * 0.14), true)

func _icon_scythe(c: Vector2, r: float, tint: Color) -> void:
	var d := Vector2(0.707, -0.707)
	draw_line(c - d * r * 0.98, c + d * r * 0.62, Color(0.46, 0.3, 0.18), maxf(2.4, r * 0.13), true)
	draw_circle(c + d * r * 0.62, maxf(1.6, r * 0.11), GOLD)
	var ac := c + Vector2(r * 0.06, -r * 0.28)
	draw_arc(ac, r * 0.62, deg_to_rad(-25), deg_to_rad(150), 18, tint, maxf(3.2, r * 0.19), true)
	draw_arc(ac, r * 0.6, deg_to_rad(5), deg_to_rad(135), 14, _tc(tint, 0.35), maxf(1.4, r * 0.07), true)
	draw_arc(ac, r * 0.58, deg_to_rad(20), deg_to_rad(120), 12, _tc(tint, -0.32), maxf(1.0, r * 0.05), true)
	draw_circle(c + Vector2(r * 0.5, -r * 0.85), maxf(1.2, r * 0.07), Color(0.72, 0.92, 0.5, 0.9))

func _icon_armor(id: String, c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.22)
	var dk := _tc(tint, -0.3)
	if id == "barkmail":
		draw_circle(c + Vector2(0, -r * 0.72), r * 0.3, Color(0.96, 0.9, 0.62, 0.25))
	var pts := [Vector2(c.x - r * 0.58, c.y - r * 0.55), Vector2(c.x - r * 0.22, c.y - r * 0.72), Vector2(c.x, c.y - r * 0.56), Vector2(c.x + r * 0.22, c.y - r * 0.72), Vector2(c.x + r * 0.58, c.y - r * 0.55), Vector2(c.x + r * 0.52, c.y + r * 0.02), Vector2(c.x + r * 0.44, c.y + r * 0.68), Vector2(c.x - r * 0.44, c.y + r * 0.68), Vector2(c.x - r * 0.52, c.y + r * 0.02)]
	_poly(pts, tint)
	_poly([Vector2(c.x - r * 0.3, c.y - r * 0.5), Vector2(c.x + r * 0.04, c.y - r * 0.42), Vector2(c.x + r * 0.04, c.y + r * 0.28), Vector2(c.x - r * 0.32, c.y + r * 0.28)], l)
	draw_polyline(_pp([pts[0], pts[1], pts[2], pts[3], pts[4]]), dk, maxf(1.2, r * 0.09), true)
	draw_line(Vector2(c.x - r * 0.22, c.y - r * 0.58), Vector2(c.x, c.y - r * 0.3), dk, maxf(1.2, r * 0.1), true)
	draw_line(Vector2(c.x + r * 0.22, c.y - r * 0.58), Vector2(c.x, c.y - r * 0.3), dk, maxf(1.2, r * 0.1), true)
	if id == "leather":
		draw_line(Vector2(c.x - r * 0.42, c.y - r * 0.46), Vector2(c.x + r * 0.36, c.y + r * 0.3), Color(0.35, 0.22, 0.12), maxf(1.4, r * 0.12), true)
		for k in 3:
			draw_circle(Vector2(c.x - r * 0.2 + k * r * 0.25, c.y - r * 0.2 + k * r * 0.19), maxf(1.0, r * 0.045), GOLD)
	elif id == "barkmail":
		for k in 3:
			var x: float = c.x - r * 0.28 + k * r * 0.26
			draw_line(Vector2(x, c.y - r * 0.42), Vector2(x + r * 0.04, c.y + r * 0.28), Color(0.25, 0.26, 0.12), maxf(1.2, r * 0.08), true)
		_poly([Vector2(c.x + r * 0.16, c.y - r * 0.62), Vector2(c.x + r * 0.44, c.y - r * 0.86), Vector2(c.x + r * 0.34, c.y - r * 0.52)], Color(0.46, 0.66, 0.3))
		_poly([Vector2(c.x - r * 0.2, c.y - r * 0.7), Vector2(c.x - r * 0.42, c.y - r * 0.9), Vector2(c.x - r * 0.42, c.y - r * 0.58)], Color(0.4, 0.58, 0.26))
	elif id == "tidal_mail":
		for row in 3:
			for k in 3:
				draw_arc(Vector2(c.x - r * 0.26 + k * r * 0.26, c.y - r * 0.24 + row * r * 0.2), r * 0.12, 0.2, PI - 0.2, 6, _tc(tint, 0.32), maxf(1.0, r * 0.065), true)
			draw_circle(c + Vector2(r * 0.2, -r * 0.36), maxf(1.2, r * 0.07), Color(0.86, 0.97, 1.0, 0.85))
	draw_rect(Rect2(c.x - r * 0.46, c.y + r * 0.32, r * 0.92, r * 0.15), Color(0.28, 0.18, 0.11))
	draw_circle(Vector2(c.x, c.y + r * 0.39), maxf(1.6, r * 0.1), GOLD)

func _icon_helm(c: Vector2, r: float, tint: Color, ashen: bool) -> void:
	var l := _tc(tint, 0.24)
	var dk := _tc(tint, -0.32)
	draw_circle(c + Vector2(0, -r * 0.1), r * 0.56, tint)
	draw_rect(Rect2(c.x - r * 0.52, c.y - r * 0.12, r * 1.04, r * 0.62), tint)
	draw_circle(Vector2(c.x - r * 0.36, c.y + r * 0.42), r * 0.18, tint)
	draw_circle(Vector2(c.x + r * 0.36, c.y + r * 0.42), r * 0.18, tint)
	draw_line(Vector2(c.x - r * 0.5, c.y + r * 0.54), Vector2(c.x + r * 0.5, c.y + r * 0.54), dk, maxf(1.8, r * 0.09), true)
	draw_arc(c + Vector2(0, -r * 0.1), r * 0.44, deg_to_rad(200), deg_to_rad(262), 8, l, maxf(1.8, r * 0.1), true)
	draw_rect(Rect2(c.x - r * 0.38, c.y + r * 0.02, r * 0.34, r * 0.13), Color(0.08, 0.07, 0.09))
	draw_rect(Rect2(c.x + r * 0.04, c.y + r * 0.02, r * 0.34, r * 0.13), Color(0.08, 0.07, 0.09))
	if ashen:
		draw_rect(Rect2(c.x - r * 0.32, c.y + r * 0.055, r * 0.22, r * 0.055), Color(1.0, 0.56, 0.2))
		draw_rect(Rect2(c.x + r * 0.1, c.y + r * 0.055, r * 0.22, r * 0.055), Color(1.0, 0.56, 0.2))
		draw_line(Vector2(c.x - r * 0.42, c.y - r * 0.4), Vector2(c.x - r * 0.72, c.y - r * 0.78), dk, maxf(2.0, r * 0.13), true)
		draw_line(Vector2(c.x + r * 0.42, c.y - r * 0.4), Vector2(c.x + r * 0.72, c.y - r * 0.78), dk, maxf(2.0, r * 0.13), true)
	draw_rect(Rect2(c.x - r * 0.07, c.y - r * 0.4, r * 0.14, r * 0.86), dk)
	draw_line(Vector2(c.x, c.y - r * 0.72), Vector2(c.x, c.y - r * 0.32), l, maxf(1.4, r * 0.08), true)

func _icon_hood(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.22)
	var dk := _tc(tint, -0.34)
	var pts := [Vector2(c.x, c.y - r * 0.9), Vector2(c.x + r * 0.42, c.y - r * 0.5), Vector2(c.x + r * 0.62, c.y + r * 0.1), Vector2(c.x + r * 0.5, c.y + r * 0.64), Vector2(c.x + r * 0.2, c.y + r * 0.42), Vector2(c.x, c.y + r * 0.56), Vector2(c.x - r * 0.2, c.y + r * 0.42), Vector2(c.x - r * 0.5, c.y + r * 0.64), Vector2(c.x - r * 0.62, c.y + r * 0.1), Vector2(c.x - r * 0.42, c.y - r * 0.5)]
	_poly(pts, tint)
	draw_polyline(_pp(pts), dk, maxf(1.4, r * 0.09), true)
	draw_circle(Vector2(c.x, c.y + r * 0.06), r * 0.32, Color(0.15, 0.11, 0.09))
	draw_arc(Vector2(c.x, c.y + r * 0.06), r * 0.36, deg_to_rad(200), deg_to_rad(340), 10, l, maxf(1.4, r * 0.07), true)
	draw_line(Vector2(c.x - r * 0.36, c.y - r * 0.42), Vector2(c.x - r * 0.06, c.y - r * 0.78), l, maxf(1.4, r * 0.08), true)
	draw_line(Vector2(c.x + r * 0.36, c.y + r * 0.42), Vector2(c.x + r * 0.46, c.y + r * 0.58), dk, maxf(1.2, r * 0.07), true)

func _icon_circlet(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.38)
	var dk := _tc(tint, -0.36)
	draw_circle(c + Vector2(0, -r * 0.42), r * 0.78, Color(1.0, 0.86, 0.4, 0.18))
	draw_arc(c + Vector2(0, r * 0.15), r * 0.56, deg_to_rad(195), deg_to_rad(345), 16, dk, maxf(2.6, r * 0.17), true)
	draw_arc(c + Vector2(0, r * 0.15), r * 0.56, deg_to_rad(15), deg_to_rad(165), 16, tint, maxf(3.0, r * 0.2), true)
	draw_arc(c + Vector2(0, r * 0.15), r * 0.5, deg_to_rad(55), deg_to_rad(125), 8, l, maxf(1.4, r * 0.07), true)
	var gc := c + Vector2(0, -r * 0.4)
	_poly([gc + Vector2(0, -r * 0.26), gc + Vector2(r * 0.22, 0), gc + Vector2(0, r * 0.26), gc + Vector2(-r * 0.22, 0)], Color(0.55, 0.9, 1.0))
	draw_circle(gc, r * 0.08, Color(1, 1, 1, 0.95))
	draw_line(gc + Vector2(-r * 0.36, -r * 0.14), gc + Vector2(-r * 0.62, -r * 0.36), l, maxf(1.6, r * 0.09), true)
	draw_line(gc + Vector2(r * 0.36, -r * 0.14), gc + Vector2(r * 0.62, -r * 0.36), l, maxf(1.6, r * 0.09), true)
	draw_circle(c + Vector2(r * 0.56, -r * 0.66), maxf(1.2, r * 0.07), Color(1, 0.96, 0.7, 0.9))

func _icon_pendant(c: Vector2, r: float, tint: Color) -> void:
	draw_arc(c + Vector2(0, -r * 0.55), r * 0.58, deg_to_rad(25), deg_to_rad(155), 14, Color(0.8, 0.62, 0.3), maxf(1.6, r * 0.1), true)
	var pc := c + Vector2(0, r * 0.3)
	draw_circle(pc, r * 0.38, tint)
	_poly([pc + Vector2(-r * 0.3, -r * 0.1), pc + Vector2(0, -r * 0.5), pc + Vector2(r * 0.3, -r * 0.1)], tint)
	draw_circle(pc + Vector2(-r * 0.13, -r * 0.08), r * 0.12, Color(1, 1, 1, 0.7))
	draw_arc(pc, r * 0.38, deg_to_rad(-20), deg_to_rad(120), 10, _tc(tint, -0.36), maxf(1.4, r * 0.09), true)
	draw_circle(Vector2(c.x, c.y - r * 0.04), r * 0.1, GOLD)

func _icon_flame(c: Vector2, r: float, tint: Color) -> void:
	var ox := c.x
	var oy := c.y
	draw_circle(Vector2(ox, oy + r * 0.1), r * 0.78, Color(1.0, 0.55, 0.2, 0.16))
	_poly([Vector2(ox, oy - r * 0.85), Vector2(ox + r * 0.4, oy - r * 0.15), Vector2(ox + r * 0.12, oy - r * 0.28), Vector2(ox + r * 0.38, oy + r * 0.3), Vector2(ox + r * 0.2, oy + r * 0.66), Vector2(ox - r * 0.2, oy + r * 0.66), Vector2(ox - r * 0.4, oy + r * 0.3), Vector2(ox - r * 0.3, oy - r * 0.12), Vector2(ox - r * 0.1, oy - r * 0.34)], tint)
	draw_circle(Vector2(ox, oy + r * 0.38), r * 0.36, tint)
	_poly([Vector2(ox + r * 0.06, oy - r * 0.22), Vector2(ox + r * 0.24, oy + r * 0.24), Vector2(ox + r * 0.1, oy + r * 0.6), Vector2(ox - r * 0.12, oy + r * 0.6), Vector2(ox - r * 0.22, oy + r * 0.26), Vector2(ox - r * 0.06, oy - r * 0.05)], Color(1.0, 0.82, 0.34))
	draw_circle(Vector2(ox, oy + r * 0.36), r * 0.16, Color(1.0, 0.96, 0.72))
	draw_arc(Vector2(ox, oy - r * 0.74), r * 0.14, 0, TAU, 10, GOLD, maxf(1.6, r * 0.09), true)
	draw_circle(Vector2(ox + r * 0.58, oy - r * 0.5), maxf(1.2, r * 0.07), Color(1.0, 0.8, 0.4))
	draw_circle(Vector2(ox - r * 0.6, oy - r * 0.28), maxf(1.2, r * 0.06), Color(1.0, 0.7, 0.3))

func _icon_ring(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.34)
	var dk := _tc(tint, -0.36)
	draw_arc(c + Vector2(0, r * 0.22), r * 0.46, 0.0, TAU, 22, dk, maxf(3.6, r * 0.24), true)
	draw_arc(c + Vector2(0, r * 0.22), r * 0.46, 0.0, TAU, 22, tint, maxf(2.2, r * 0.15), true)
	draw_arc(c + Vector2(0, r * 0.22), r * 0.46, deg_to_rad(190), deg_to_rad(300), 10, l, maxf(1.4, r * 0.07), true)
	var gc := c + Vector2(0, -r * 0.42)
	draw_circle(gc, r * 0.3, GOLD)
	draw_circle(gc, r * 0.19, Color(0.26, 0.48, 0.3))
	draw_line(gc + Vector2(-r * 0.3, 0), gc + Vector2(r * 0.3, 0), Color(1, 0.93, 0.6), maxf(1.4, r * 0.07), true)
	draw_line(gc + Vector2(0, -r * 0.3), gc + Vector2(0, r * 0.3), Color(1, 0.93, 0.6), maxf(1.4, r * 0.07), true)

func _icon_medallion(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.32)
	var dk := _tc(tint, -0.36)
	draw_arc(Vector2(c.x, c.y - r * 0.82), r * 0.17, 0.0, TAU, 10, GOLD, maxf(1.6, r * 0.09), true)
	draw_line(Vector2(c.x, c.y - r * 0.64), Vector2(c.x, c.y - r * 0.46), GOLD, maxf(1.6, r * 0.1), true)
	draw_circle(c + Vector2(0, r * 0.1), r * 0.58, dk)
	draw_circle(c + Vector2(0, r * 0.1), r * 0.5, tint)
	for k in 2:
		var y: float = c.y - r * 0.08 + k * r * 0.24
		draw_arc(Vector2(c.x, y), r * 0.28, deg_to_rad(200), deg_to_rad(340), 10, l, maxf(1.4, r * 0.08), true)
	draw_circle(c + Vector2(-r * 0.17, c.y - r * 0.08), r * 0.1, Color(1, 1, 1, 0.65))

func _icon_heart(c: Vector2, r: float, tint: Color) -> void:
	var red := Color(0.98, 0.42, 0.22)
	draw_circle(c + Vector2(0, r * 0.05), r * 0.8, Color(1.0, 0.55, 0.2, 0.18))
	draw_circle(c + Vector2(-r * 0.26, -r * 0.22), r * 0.34, red)
	draw_circle(c + Vector2(r * 0.26, -r * 0.22), r * 0.34, red)
	_poly([Vector2(c.x - r * 0.56, c.y - r * 0.02), Vector2(c.x + r * 0.56, c.y - r * 0.02), Vector2(c.x, c.y + r * 0.68)], red)
	draw_circle(c + Vector2(0, r * 0.06), r * 0.27, Color(1.0, 0.82, 0.38))
	draw_circle(c + Vector2(0, r * 0.06), r * 0.13, Color(1.0, 0.96, 0.74))
	draw_circle(c + Vector2(-r * 0.28, -r * 0.3), r * 0.08, Color(1, 0.75, 0.55, 0.8))
	draw_arc(c + Vector2(0, r * 0.02), r * 0.64, deg_to_rad(30), deg_to_rad(150), 12, GOLD, maxf(1.6, r * 0.09), true)

func _icon_flask(c: Vector2, r: float, tint: Color, tall: bool) -> void:
	var glass := Color(0.80, 0.88, 0.95, 0.96)
	var l := _tc(tint, 0.38)
	var dk := _tc(tint, -0.34)
	draw_circle(c + Vector2(0, r * 0.14), r * 0.92, _ta(tint, 0.14))
	if tall:
		_rr(Rect2(c.x - r * 0.38, c.y - r * 0.36, r * 0.76, r * 1.14), Color(0.22, 0.2, 0.26, 0.9), int(r * 0.2), glass, maxf(1.4, r * 0.08))
		_rr(Rect2(c.x - r * 0.3, c.y + r * 0.02, r * 0.6, r * 0.7), tint, int(r * 0.14))
		draw_circle(c + Vector2(r * 0.1, c.y + r * 0.3), r * 0.07, l)
		draw_circle(c + Vector2(-r * 0.1, c.y + r * 0.14), r * 0.05, l)
		draw_rect(Rect2(c.x - r * 0.26, c.y + r * 0.34, r * 0.52, r * 0.16), Color(0.93, 0.86, 0.7))
		draw_line(c + Vector2(-r * 0.22, c.y - r * 0.26), c + Vector2(-r * 0.22, c.y + r * 0.62), Color(1, 1, 1, 0.65), maxf(1.2, r * 0.07), true)
		draw_rect(Rect2(c.x - r * 0.16, c.y - r * 0.58, r * 0.32, r * 0.26), glass)
		draw_rect(Rect2(c.x - r * 0.19, c.y - r * 0.78, r * 0.38, r * 0.24), Color(0.55, 0.36, 0.2))
		draw_circle(c + Vector2(r * 0.56, c.y - r * 0.36), maxf(1.2, r * 0.07), Color(1, 1, 1, 0.8))
	else:
		draw_circle(c + Vector2(0, r * 0.22), r * 0.58, Color(0.22, 0.2, 0.26, 0.9))
		draw_circle(c + Vector2(0, r * 0.24), r * 0.48, tint)
		draw_circle(c + Vector2(0, r * 0.16), r * 0.38, _ta(l, 0.3))
		draw_arc(c + Vector2(0, r * 0.22), r * 0.58, 0.0, TAU, 22, glass, maxf(1.6, r * 0.09), true)
		draw_rect(Rect2(c.x - r * 0.14, c.y - r * 0.46, r * 0.28, r * 0.34), glass)
		draw_rect(Rect2(c.x - r * 0.18, c.y - r * 0.72, r * 0.36, r * 0.28), Color(0.55, 0.36, 0.2))
		draw_circle(c + Vector2(-r * 0.24, c.y + r * 0.04), r * 0.1, Color(1, 1, 1, 0.72))
		draw_circle(c + Vector2(r * 0.16, c.y + r * 0.36), r * 0.07, l)
		draw_circle(c + Vector2(-r * 0.04, c.y + r * 0.5), r * 0.05, l)
		draw_arc(c + Vector2(0, r * 0.22), r * 0.5, deg_to_rad(100), deg_to_rad(150), 6, dk, maxf(1.0, r * 0.06), true)

func _icon_pearl(c: Vector2, r: float, tint: Color) -> void:
	draw_circle(c, r * 0.82, Color(0.8, 0.86, 0.98, 0.22))
	draw_circle(c, r * 0.52, Color(0.55, 0.6, 0.8))
	draw_circle(c, r * 0.47, tint)
	draw_circle(c + Vector2(-r * 0.16, -r * 0.16), r * 0.18, Color(1, 1, 1, 0.9))
	draw_arc(c, r * 0.47, deg_to_rad(20), deg_to_rad(110), 10, Color(0.55, 0.6, 0.8), maxf(1.2, r * 0.07), true)
	draw_arc(c + Vector2(r * 0.32, -r * 0.42), r * 0.12, 0.0, TAU, 8, GOLD, maxf(1.4, r * 0.08), true)

func _icon_gem(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.36)
	var dk := _tc(tint, -0.3)
	draw_circle(c, r * 0.86, _ta(tint, 0.16))
	_poly([Vector2(c.x, c.y - r * 0.78), Vector2(c.x + r * 0.56, c.y - r * 0.3), Vector2(c.x + r * 0.56, c.y + r * 0.3), Vector2(c.x, c.y + r * 0.78), Vector2(c.x - r * 0.56, c.y + r * 0.3), Vector2(c.x - r * 0.56, c.y - r * 0.3)], tint)
	_poly([Vector2(c.x, c.y - r * 0.78), Vector2(c.x + r * 0.56, c.y - r * 0.3), Vector2(c.x, c.y - r * 0.05), Vector2(c.x - r * 0.56, c.y - r * 0.3)], l)
	_poly([Vector2(c.x, c.y - r * 0.05), Vector2(c.x + r * 0.56, c.y + r * 0.3), Vector2(c.x, c.y + r * 0.78), Vector2(c.x - r * 0.56, c.y + r * 0.3)], _ta(dk, 0.55))
	draw_line(Vector2(c.x, c.y - r * 0.78), Vector2(c.x, c.y - r * 0.05), Color(1, 0.92, 0.6, 0.55), maxf(1.2, r * 0.06), true)
	draw_line(Vector2(c.x - r * 0.56, c.y - r * 0.3), Vector2(c.x + r * 0.56, c.y - r * 0.3), Color(1, 0.92, 0.6, 0.5), maxf(1.2, r * 0.06), true)
	draw_circle(Vector2(c.x - r * 0.22, c.y - r * 0.4), maxf(1.4, r * 0.09), Color(1, 1, 1, 0.88))
	draw_circle(Vector2(c.x + r * 0.66, c.y - r * 0.56), maxf(1.2, r * 0.07), Color(1, 0.9, 0.55))

func _icon_leaf(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.3)
	var dk := _tc(tint, -0.34)
	draw_circle(c, r * 0.86, _ta(tint, 0.14))
	_poly([Vector2(c.x - r * 0.66, c.y + r * 0.6), Vector2(c.x - r * 0.52, c.y - r * 0.04), Vector2(c.x - r * 0.1, c.y - r * 0.52), Vector2(c.x + r * 0.42, c.y - r * 0.7), Vector2(c.x + r * 0.56, c.y - r * 0.1), Vector2(c.x + r * 0.24, c.y + r * 0.42), Vector2(c.x - r * 0.22, c.y + r * 0.62)], tint)
	draw_line(Vector2(c.x - r * 0.7, c.y + r * 0.68), Vector2(c.x + r * 0.36, c.y - r * 0.6), l, maxf(1.6, r * 0.1), true)
	for k in 3:
		var t: float = 0.3 + k * 0.2
		var p0 := Vector2(c.x - r * 0.7, c.y + r * 0.68).lerp(Vector2(c.x + r * 0.36, c.y - r * 0.6), t)
		draw_line(p0, p0 + Vector2(-r * 0.3, -r * 0.06), dk, maxf(1.0, r * 0.055), true)
		draw_line(p0, p0 + Vector2(r * 0.2, r * 0.24), dk, maxf(1.0, r * 0.055), true)
	draw_circle(Vector2(c.x - r * 0.2, c.y - r * 0.02), maxf(1.2, r * 0.07), Color(1, 1, 1, 0.5))
	draw_circle(Vector2(c.x + r * 0.62, c.y - r * 0.5), maxf(1.2, r * 0.07), Color(0.9, 1.0, 0.7, 0.85))

func _icon_shard(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.34)
	var dk := _tc(tint, -0.36)
	draw_circle(c, r * 0.86, _ta(tint, 0.2))
	_poly([Vector2(c.x, c.y - r * 0.88), Vector2(c.x + r * 0.42, c.y - r * 0.2), Vector2(c.x + r * 0.28, c.y + r * 0.4), Vector2(c.x, c.y + r * 0.8), Vector2(c.x - r * 0.34, c.y + r * 0.36), Vector2(c.x - r * 0.46, c.y - r * 0.24)], tint)
	_poly([Vector2(c.x, c.y - r * 0.88), Vector2(c.x + r * 0.42, c.y - r * 0.2), Vector2(c.x + r * 0.05, c.y - r * 0.1), Vector2(c.x - r * 0.2, c.y - r * 0.34)], l)
	draw_line(Vector2(c.x, c.y - r * 0.88), Vector2(c.x + r * 0.05, c.y - r * 0.1), dk, maxf(1.2, r * 0.07), true)
	draw_line(Vector2(c.x - r * 0.46, c.y - r * 0.24), Vector2(c.x + r * 0.05, c.y - r * 0.1), dk, maxf(1.2, r * 0.07), true)
	draw_line(Vector2(c.x + r * 0.05, c.y - r * 0.1), Vector2(c.x, c.y + r * 0.8), dk, maxf(1.2, r * 0.07), true)
	draw_circle(Vector2(c.x - r * 0.2, c.y - r * 0.5), maxf(1.4, r * 0.08), Color(1, 1, 1, 0.85))
	draw_circle(Vector2(c.x + r * 0.62, c.y + r * 0.36), maxf(1.2, r * 0.07), Color(0.85, 0.7, 1.0, 0.9))

func _icon_bundle(c: Vector2, r: float, tint: Color) -> void:
	var l := _tc(tint, 0.22)
	draw_line(Vector2(c.x, c.y - r * 0.72), Vector2(c.x, c.y - r * 0.4), Color(0.9, 0.8, 0.55), maxf(1.8, r * 0.11), true)
	draw_circle(c + Vector2(0, r * 0.12), r * 0.58, tint)
	draw_rect(Rect2(c.x - r * 0.4, c.y - r * 0.5, r * 0.8, r * 0.34), tint)
	draw_line(Vector2(c.x - r * 0.34, c.y - r * 0.34), Vector2(c.x + r * 0.34, c.y - r * 0.34), l, maxf(1.8, r * 0.11), true)
	draw_circle(Vector2(c.x, c.y + r * 0.05), r * 0.14, l)

# ------------------------------------------------------------------ empty slot glyphs
func _draw_slot_glyph(kind: String, c: Vector2, r: float, col: Color) -> void:
	match kind:
		"weapon":
			var d := Vector2(0.707, -0.707)
			var p := Vector2(0.707, 0.707)
			draw_line(c - d * r * 0.8, c + d * r * 0.9, col, maxf(2.0, r * 0.2), true)
			draw_line(c - d * r * 0.25 - p * r * 0.45, c - d * r * 0.25 + p * r * 0.45, col, maxf(2.0, r * 0.2), true)
			draw_circle(c - d * r * 0.82, maxf(1.4, r * 0.13), col)
		"armor":
			_poly([c + Vector2(-r * 0.7, -r * 0.5), c + Vector2(-r * 0.2, -r * 0.75), c + Vector2(0, -r * 0.5), c + Vector2(r * 0.2, -r * 0.75), c + Vector2(r * 0.7, -r * 0.5), c + Vector2(r * 0.6, r * 0.7), c + Vector2(-r * 0.6, r * 0.7)], col)
			_poly([c + Vector2(-r * 0.25, -r * 0.5), c + Vector2(0, -r * 0.3), c + Vector2(r * 0.25, -r * 0.5)], Color(0.925, 0.855, 0.702))
		"helmet":
			draw_circle(c + Vector2(0, -r * 0.1), r * 0.6, col)
			draw_rect(Rect2(c.x - r * 0.55, c.y - r * 0.1, r * 1.1, r * 0.52), col)
			draw_rect(Rect2(c.x - r * 0.34, c.y + r * 0.02, r * 0.68, r * 0.13), Color(0.925, 0.855, 0.702))
		"accessory":
			draw_arc(c + Vector2(0, r * 0.12), r * 0.5, 0.0, TAU, 18, col, maxf(2.2, r * 0.24), true)
			draw_circle(c + Vector2(0, -r * 0.62), r * 0.22, col)
		"atk":
			draw_line(c + Vector2(-r * 0.72, r * 0.72), c + Vector2(r * 0.72, -r * 0.72), col, maxf(2.0, r * 0.2), true)
			draw_line(c + Vector2(r * 0.72, r * 0.72), c + Vector2(-r * 0.72, -r * 0.72), col, maxf(2.0, r * 0.2), true)
			draw_circle(c + Vector2(-r * 0.5, r * 0.5), maxf(1.4, r * 0.14), col)
			draw_circle(c + Vector2(r * 0.5, r * 0.5), maxf(1.4, r * 0.14), col)
		"def":
			_poly([c + Vector2(-r * 0.62, -r * 0.6), c + Vector2(r * 0.62, -r * 0.6), c + Vector2(r * 0.62, r * 0.1), c + Vector2(0, r * 0.78), c + Vector2(-r * 0.62, r * 0.1)], col)
			draw_line(c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.5), Color(0.86, 0.78, 0.62), maxf(1.4, r * 0.12), true)
		"hp":
			draw_circle(c + Vector2(-r * 0.28, -r * 0.18), r * 0.34, col)
			draw_circle(c + Vector2(r * 0.28, -r * 0.18), r * 0.34, col)
			_poly([c + Vector2(-r * 0.6, 0.0), c + Vector2(r * 0.6, 0.0), c + Vector2(0, r * 0.68)], col)
		"regen":
			_poly([c + Vector2(r * 0.15, -r * 0.78), c + Vector2(-r * 0.45, r * 0.05), c + Vector2(-r * 0.05, r * 0.05), c + Vector2(-r * 0.18, r * 0.78), c + Vector2(r * 0.45, -r * 0.12), c + Vector2(r * 0.05, -r * 0.12)], col)
		_:
			draw_circle(c, r * 0.5, col)
