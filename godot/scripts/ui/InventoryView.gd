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

const TINTS := {
	"blade": Color("c9d2de"), "cinder_edge": Color("ff8a4a"), "gale_spear": Color("8fd8d0"), "rootscythe": Color("9a7a3c"),
	"tunic": Color("3f5f9e"), "leather": Color("a06a3c"), "barkmail": Color("6b7a3a"), "tidal_mail": Color("3f8fa8"),
	"hood": Color("5d6f8e"), "warden_helm": Color("9a9ca6"), "circlet": Color("f0c04a"), "ashen_helm": Color("7a5560"),
	"pendant": Color("e0a84a"), "ember_charm": Color("ff7a2a"), "signet": Color("5fd06a"), "tidecharm": Color("5aa8d8"),
	"warden_heart": Color("ff8a3a"), "potion": Color("e0453a"), "tonic": Color("6a8cff"), "tidepearl": Color("e8eef8"),
	"emberstone": Color("ff9a3c"), "glowleaf": Color("7fd85a"), "shard": Color("b06cff"),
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
var _action_rect := Rect2(920.0, 537.0, 72.0, 30.0)
var _action_visible: bool = false
var _shop_rect := Rect2(100.0, 564.0, 100.0, 68.0)
var _inv_tab_rect := Rect2(244.0, 564.0, 112.0, 68.0)
var _close_rect := Rect2(1060.0, 28.0, 44.0, 44.0)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func setup(m: Dictionary, equip_cb: Callable, use_cb: Callable, close_cb: Callable, shop_cb: Callable) -> void:
	model = m
	mode = str(model.get("mode", "inventory"))
	_gold = int(model.get("gold", 0))
	on_equip = equip_cb
	on_use = use_cb
	on_close = close_cb
	on_shop = shop_cb
	var entries: Array = model.get("grid", [])
	var still := false
	for e in entries:
		var ed: Dictionary = e
		if str(ed.get("id", "")) == selected:
			still = true
	if not still:
		selected = ""
	_sync_tiles()
	queue_redraw()

func _sync_tiles() -> void:
	_tile_rects.clear()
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

func _fit() -> void:
	var w: float = maxf(size.x, 1.0)
	var h: float = maxf(size.y, 1.0)
	_scale = minf(w / DW, h / DH)
	_off = Vector2((w - DW * _scale) * 0.5, (h - DH * _scale) * 0.5)

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2(-1.0, -1.0)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
	if pos.x < 0.0:
		return
	accept_event()
	_fit()
	var d: Vector2 = (pos - _off) / _scale
	if _action_visible and _action_rect.has_point(d):
		_do_action()
		return
	if _close_rect.has_point(d):
		if on_close.is_valid():
			on_close.call()
		return
	if _shop_rect.has_point(d):
		if mode != "shop" and on_shop.is_valid():
			on_shop.call()
		return
	if _inv_tab_rect.has_point(d):
		if mode == "shop" and on_shop.is_valid():
			on_shop.call()
		return
	for t in _tile_rects:
		var tr: Dictionary = t
		var r: Rect2 = tr["rect"]
		if r.has_point(d):
			selected = str(tr["id"])
			queue_redraw()
			return

func _selected_entry() -> Dictionary:
	for e in model.get("grid", []):
		var ed: Dictionary = e
		if str(ed.get("id", "")) == selected:
			return ed
	return {}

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
	draw_set_transform(_off, 0.0, Vector2(_scale, _scale))
	_draw_sheet()
	_draw_left_card()
	_draw_right()
	_draw_tabs()
	_draw_close()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
func _draw_shop_card() -> void:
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
	if mode == "shop":
		_draw_shop_card()
		return
	_rr(Rect2(74, 30, 360, 540), Color(0.12, 0.11, 0.13), 12, Color(0.05, 0.04, 0.05), 3)
	_rr(Rect2(80, 36, 348, 528), IRON, 9, Color(0.05, 0.04, 0.05), 2)
	draw_rect(Rect2(86, 42, 336, 3), _ta(IRON_HL, 0.55))
	draw_rect(Rect2(86, 42, 3, 512), _ta(IRON_L, 0.5))
	draw_rect(Rect2(86, 552, 336, 3), _ta(IRON_D, 0.9))
	draw_rect(Rect2(419, 42, 3, 512), _ta(IRON_D, 0.9))
	# cream paper inside the frame
	_rr(Rect2(94, 50, 320, 502), CREAM, 3, CREAM_D, 2)
	draw_rect(Rect2(96, 52, 316, 8), Color(0.42, 0.31, 0.18, 0.16))
	draw_rect(Rect2(96, 52, 8, 498), Color(0.42, 0.31, 0.18, 0.16))
	draw_rect(Rect2(96, 542, 316, 8), Color(1.0, 0.95, 0.82, 0.25))
	# five tab icons across the top
	for i in 5:
		_draw_tab_icon(i, Vector2(132.0 + i * 58.0, 84.0), 11.0)
	draw_line(Vector2(108, 106), Vector2(400, 106), _ta(PARCH_D, 0.75), 2.0, true)
	# connector lines behind the silhouette
	for i in 4:
		var cy: float = 171.0 + i * 66.0
		_connector(Vector2(152.0, cy), Vector2(198.0, cy), Vector2(220.0, 286.0))
		_connector(Vector2(356.0, cy), Vector2(310.0, cy), Vector2(288.0, 286.0))
	_draw_silhouette(254.0)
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
	_rr(Rect2(544, 522, 462, 60), Color(0.20, 0.155, 0.115, 0.9), 6, Color(0.45, 0.35, 0.22, 0.9), 2)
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

# ------------------------------------------------------------------ bottom tabs
func _draw_tabs() -> void:
	_txtc(150.0, 624.0, "Shop", 15, INK, true)
	_txtc(300.0, 624.0, "Inventory", 15, INK, true)
	var sc := Vector2(150.0, 590.0)
	if mode == "shop":
		draw_circle(sc, 34.0, _ta(ORANGE, 0.16))
		draw_circle(sc, 27.0, _ta(ORANGE, 0.22))
	_draw_stall(sc, 25.0)
	var ic := Vector2(300.0, 591.0)
	if mode != "shop":
		draw_circle(ic, 34.0, _ta(ORANGE, 0.16))
		draw_circle(ic, 27.0, _ta(ORANGE, 0.22))
	_draw_satchel(ic, 25.0)
	if mode == "shop":
		draw_line(Vector2(112, 630), Vector2(188, 630), _ta(ORANGE, 0.9), 3.0, true)
	else:
		draw_line(Vector2(262, 630), Vector2(338, 630), _ta(ORANGE, 0.9), 3.0, true)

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
