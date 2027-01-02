extends Node2D
## World: builds and runs one area. Mirrors the Phaser `Game` scene (base + stages 14-20):
## entities, doors, POIs, hazards, projectiles, waves, boss arena rules and area travel.

signal travel_requested(to: String, sp: Array)
signal area_loaded(area_id: String)
signal game_over()
signal prompt_changed(text: String)

const PLAYER_SCRIPT := preload("res://scripts/world/Player.gd")
const ENEMY_SCRIPT := preload("res://scripts/world/Enemy.gd")
# Stage 42: Lumen Hollow village lantern posts (Fire wakes them).
const LANTERN_POSTS := [[110, 340], [310, 130], [410, 460]]
const NPC_SCRIPT := preload("res://scripts/world/Npc.gd")
const HAZARD_SCRIPT := preload("res://scripts/world/HazardLayer.gd")
# Stage 40: reusable effect scripts (transformation circle, four special attacks,
# sword trail). Each script sorts itself into the world depth layers.
const FX_KIT := preload("res://scripts/fx/FxKit.gd")
const MAGIC_CIRCLE_SCRIPT := preload("res://scripts/fx/MagicCircle.gd")
const INFERNO_FX_SCRIPT := preload("res://scripts/fx/InfernoFx.gd")
const TIDAL_FX_SCRIPT := preload("res://scripts/fx/TidalWaveFx.gd")
const STONE_GUARD_FX_SCRIPT := preload("res://scripts/fx/StoneGuardFx.gd")
const GALE_DASH_FX_SCRIPT := preload("res://scripts/fx/GaleDashFx.gd")
const SWORD_TRAIL_SCRIPT := preload("res://scripts/fx/SwordTrail.gd")

# layers
var ground_layer: Node2D
var path_layer: Node2D
var deco_layer: Node2D
var statics: Node2D
var ents: Node2D
var ambient_layer: Node2D
var shot_layer: Node2D
var fx_layer: Node2D
var hazard_layer: Node2D
var cam: Camera2D
var fade_rect: ColorRect

# state
var main = null
var menu = null
var hud = null
var area_id := "village"
var area: Dictionary = {}
var area_w := 800.0
var area_h := 520.0
# Interiors (walled areas) fill the whole screen: the room is scaled to fit and,
# on screens wider or taller than the room, the floor and walls extend to the
# screen edges. `room_ext` is that extra margin and `play_bounds` is the walkable rect.
var interior := false
var hall := false
var room_ext := Vector2.ZERO
var play_bounds := Rect2(0, 0, 800, 520)
var now_ms := 0.0
var player = null
var enemies: Array = []
var npcs: Array = []
var pois: Array = []
var shots: Array = []
var hazards: Array = []
var boss = null
var mini_boss = null
var wave := 1
var wave_busy := false
var wave_next := 0.0
var changing := false
var joystick_vec := Vector2.ZERO
var tree_points: Array = []
var near = null
var last_interact_ms := 0.0
var door_msg := 0.0
var boss_msg_at := 0.0
var core_msg_at := 0.0
var quench_msg_at := 0.0
var timers: Array = []
var spawn := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var intro_shown_this_session := false
var upgrade_fx: Array = []
var fence_points: Array = []
# Stage 46: Emberdeep element puzzles, gates and interactive prop sprites.
var r3_seq: Array = []
var r3_sprites: Dictionary = {}
var gate_sprites: Dictionary = {}
const R3_ORDERS := {"emberfall_mine": ["water", "earth", "wind"], "slag_vault": ["earth", "water", "wind"]}
const R3_PYLONS := {"emberfall_mine": ["pylon_water_1", "pylon_earth_1", "pylon_wind_1"], "slag_vault": ["pylon_earth_2", "pylon_water_2", "pylon_wind_2"]}
const R3_ELEM_COL := {"water": 0x6fc8ff, "earth": 0x9fe08a, "wind": 0xf0f6ff}
const R3_WATCH := ["ed_watch_1", "ed_watch_2", "ed_watch_3"]
const R3_SIPHON := ["ed_siphon_1", "ed_siphon_2", "ed_siphon_3"]
# Stage 39: every static collider added for this area, as plain records. Used for
# spawn checks, layout-aware walkability checks and the collision tests.
# Record: {"shape": "rect"|"circle", "pos": Vector2, "kind": String, ...}.
var solids: Array = []
var _dummy_sprites: Array = []

# Combat FX (Stage 27): analytic sprite animations and particles ported from the
# reference fxAnim / fxPart pools. Each entry is advanced from the world clock in
# _update_fx(), so follow effects stay glued to Ayla and nothing can leak.
const EMB_FX := {
	"fire": {"acc": 0xffc15a},
	"water": {"acc": 0x8ff0ff},
	"earth": {"acc": 0x8fdc5c},
	"wind": {"acc": 0xeafff5},
}
const EMB_TSZ := {"emb_dot": 32.0, "emb_star": 32.0, "emb_bubble": 24.0, "emb_leaf": 32.0, "emb_diamond": 16.0, "emb_streak": 64.0, "fx_flame": 40.0, "fx_plus": 24.0}
var _fx_anims: Array = []
var _fx_parts: Array = []
var _fx_last_ms := 0.0
# Stage 40: live transformation circle (at most one), special-attack effects and
# sword trails. All are children of fx_layer; area loads clear them.
var magic_circle = null
var special_fx_nodes: Array = []
var sword_trails: Array = []

# control flags written by the HUD / Main
var ui_open := false
var use_pressed := false
var world_draw_layer = null
var ui_key_held: Dictionary = {}

func _ready() -> void:
	_ensure_layers()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_view_resized):
		vp.size_changed.connect(_on_view_resized)

func _on_view_resized() -> void:
	# Rebuild a walled interior so it keeps filling the screen after a rotation or resize.
	if interior and player != null and not changing:
		load_area(area_id, [player.position.x, player.position.y])
	elif not interior and player != null and not changing and not area.is_empty():
		# Stage 45: outdoor areas refit the camera when the screen shape changes.
		_fit_camera(player.position)

# Stage 45: camera framing for outdoor areas on any aspect ratio. On tall
# viewports that are taller than the map, zoom in so the map fills the screen
# height (no dark bars above and below); the camera pans across the map.
func _fit_camera(focus: Vector2) -> void:
	if cam == null or area.is_empty():
		return
	var vw: float = max(1.0, get_viewport_rect().size.x)
	var vh: float = max(1.0, get_viewport_rect().size.y)
	var z: float = 1.0
	if vh > area_h:
		z = vh / area_h
	cam.zoom = Vector2(z, z)
	var vis := Vector2(vw / z, vh / z)
	if area_w <= vis.x:
		cam.limit_left = int(floor(area_w * 0.5 - vis.x * 0.5))
		cam.limit_right = int(ceil(area_w * 0.5 + vis.x * 0.5))
	else:
		cam.limit_left = 0
		cam.limit_right = int(area_w)
	if area_h <= vis.y:
		cam.limit_top = int(floor(area_h * 0.5 - vis.y * 0.5))
		cam.limit_bottom = int(ceil(area_h * 0.5 + vis.y * 0.5))
	else:
		cam.limit_top = 0
		cam.limit_bottom = int(area_h)
	cam.position = focus
	cam.reset_smoothing()

func _ensure_layers() -> void:
	if ground_layer != null:
		return
	ground_layer = _layer("Ground", -100)
	path_layer = _layer("Paths", -95)
	deco_layer = _layer("Deco", -90)
	statics = _layer("Statics", -80)
	ents = Node2D.new()
	ents.name = "Ents"
	ents.y_sort_enabled = true
	add_child(ents)
	ambient_layer = _layer("Ambient", 40)
	shot_layer = _layer("Shots", 50)
	hazard_layer = Node2D.new()
	hazard_layer.name = "Hazards"
	hazard_layer.z_index = 60
	hazard_layer.set_script(HAZARD_SCRIPT)
	hazard_layer.world = self
	add_child(hazard_layer)
	fx_layer = _layer("Fx", 100)
	cam = Camera2D.new()
	cam.name = "Camera"
	add_child(cam)
	cam.make_current()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0

func _layer(nm: String, z: int) -> Node2D:
	var n := Node2D.new()
	n.name = nm
	n.z_index = z
	add_child(n)
	return n

func _clear_layer(layer: Node) -> void:
	if layer == null:
		return
	for c in layer.get_children():
		layer.remove_child(c)
		c.queue_free()

# ================================================================== area loading
func load_area(id: String, spawn_override = null) -> void:
	_ensure_layers()
	changing = false
	area_id = id
	if not Data.areas.has(id):
		id = "village"
		area_id = id
	area = Data.areas[id]
	area_w = float(area["size"][0])
	area_h = float(area["size"][1])
	State.data["area"] = id
	State.mark_disc(id)
	for l in [ground_layer, path_layer, deco_layer, statics, ents, ambient_layer, shot_layer, fx_layer]:
		_clear_layer(l)
	for c in hazard_layer.get_children():
		hazard_layer.remove_child(c)
		c.queue_free()
	enemies.clear()
	npcs.clear()
	pois.clear()
	shots.clear()
	hazards.clear()
	timers.clear()
	upgrade_fx.clear()
	_dummy_sprites.clear()
	_fx_anims.clear()
	_fx_parts.clear()
	magic_circle = null
	special_fx_nodes.clear()
	sword_trails.clear()
	boss = null
	mini_boss = null
	near = null
	wave_busy = false
	wave_next = 0.0
	boss_msg_at = 0.0
	core_msg_at = 0.0
	quench_msg_at = 0.0
	door_msg = 0.0
	wave = 1 if not area.get("arena", false) else 0
	rng.seed = hash(id) * 7919 + 17
	tree_points.clear()
	solids.clear()
	r3_seq.clear()
	r3_sprites.clear()
	gate_sprites.clear()
	if spawn_override != null:
		spawn = Vector2(float(spawn_override[0]), float(spawn_override[1]))
	elif str(State.data.get("sa", "")) == id:
		spawn = Vector2(float(State.data.get("sx", area["spawn"][0])), float(State.data.get("sy", area["spawn"][1])))
	else:
		spawn = Vector2(float(area["spawn"][0]), float(area["spawn"][1]))
	# camera bounds and the interior full-screen presentation
	var vw: float = max(1.0, get_viewport_rect().size.x)
	var vh: float = max(1.0, get_viewport_rect().size.y)
	interior = area.has("walls")
	# A hall (the Skyward Temple) has an arch door in its top wall: keep the north wall
	# where the art places it and only extend the sides on wide screens.
	hall = false
	if interior:
		for d0: Dictionary in area.get("doors", []):
			if float(d0.get("ty", d0.get("y", 999))) < 60.0:
				hall = true
				break
	room_ext = Vector2.ZERO
	play_bounds = Rect2(0, 0, area_w, area_h)
	if interior:
		# Fit the whole room, then extend the floor and walls to the screen edges.
		var z: float = min(vw / area_w, vh / area_h)
		if z <= 0.01:
			z = 1.0
		var vis := Vector2(vw / z, vh / z)
		room_ext = Vector2(max(0.0, (vis.x - area_w) * 0.5), 0.0 if hall else max(0.0, (vis.y - area_h) * 0.5))
		play_bounds = Rect2(-room_ext.x, -room_ext.y, area_w + room_ext.x * 2.0, area_h + room_ext.y * 2.0)
		cam.zoom = Vector2(z, z)
		cam.limit_left = int(floor(area_w * 0.5 - vis.x * 0.5))
		cam.limit_right = int(ceil(area_w * 0.5 + vis.x * 0.5))
		cam.limit_top = int(floor(area_h * 0.5 - vis.y * 0.5))
		cam.limit_bottom = int(ceil(area_h * 0.5 + vis.y * 0.5))
		cam.position = Vector2(area_w * 0.5, area_h * 0.5)
	else:
		_fit_camera(spawn)
	_build_ground()
	_build_area()
	_spawn_player()
	_spawn_foes_and_boss()
	_build_dressing()
	_build_ambient()
	if not (State.data.get("visited", {}) is Dictionary):
		State.data["visited"] = {}
	State.data["visited"][area_id] = true
	area_loaded.emit(area_id)
	if hud != null:
		hud.show_area_name(str(area.get("name", "")))
	_fade_in()
	# fresh-game prologue (same as reference: shown until first quest progress exists)
	if id == "village" and not intro_shown_this_session and menu != null:
		var g: Dictionary = State.data
		if g["quests"].is_empty() and not g["flags"].get("boss1", false) and int(g["kills"]) == 0:
			intro_shown_this_session = true
			schedule(600.0, func(): menu.say("Prologue - Chapter 1: The First Flicker", Data.PROLOGUE))

func _fade_in() -> void:
	if not is_inside_tree():
		return
	var cl := get_node_or_null("FadeLayer") as CanvasLayer
	if cl == null:
		cl = CanvasLayer.new()
		cl.name = "FadeLayer"
		cl.layer = 5
		add_child(cl)
		fade_rect = ColorRect.new()
		fade_rect.color = Color(0.05, 0.06, 0.1, 0.0)
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.add_child(fade_rect)
	if fade_rect != null:
		fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		fade_rect.color.a = 0.85
		var tw := create_tween()
		tw.tween_property(fade_rect, "color:a", 0.0, 0.22)

func reload_area() -> void:
	State.data["area"] = area_id
	State.data["sa"] = area_id
	State.data["sx"] = spawn.x
	State.data["sy"] = spawn.y
	load_area(area_id, [spawn.x, spawn.y])

func _build_ground() -> void:
	# Stage 26 visual fix: dark surround behind walled rooms so the margins outside the
	# room read as a shadowed frame, not empty canvas.
	if area.has("walls"):
		var bd := ColorRect.new()
		bd.color = Color(0.04, 0.045, 0.08, 1.0)
		bd.position = Vector2(-2400, -2400)
		bd.size = Vector2(area_w + 4800, area_h + 4800)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bd.z_index = -5
		ground_layer.add_child(bd)
	var grass := str(area.get("grass", "grass"))
	var gtex := Data.tex(grass)
	var floor_rect := Rect2(-room_ext.x, -room_ext.y, area_w + room_ext.x * 2.0, area_h + room_ext.y * 2.0)
	if gtex != null:
		var g := Sprite2D.new()
		g.texture = gtex
		g.centered = false
		g.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		g.region_enabled = true
		g.region_rect = Rect2(0, 0, floor_rect.size.x, floor_rect.size.y)
		g.position = floor_rect.position
		ground_layer.add_child(g)
	for q in area.get("paths", []):
		var ptex := Data.tex(str(area.get("path_tex", "grass_y")))
		if ptex == null:
			continue
		var p := Sprite2D.new()
		p.texture = ptex
		p.centered = false
		p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		p.region_enabled = true
		p.region_rect = Rect2(0, 0, float(q[2]), float(q[3]))
		p.position = Vector2(float(q[0]) - float(q[2]) * 0.5, float(q[1]) - float(q[3]) * 0.5)
		p.modulate = Color(1, 1, 1, 0.8)
		path_layer.add_child(p)
	# Stage 29: woven rugs for the interiors: [texture, centre x, centre y, w, h]
	for rg in area.get("rugs", []):
		var rtex := Data.tex(str(rg[0]))
		if rtex == null:
			continue
		var rs := Sprite2D.new()
		rs.texture = rtex
		rs.centered = true
		rs.position = Vector2(float(rg[1]), float(rg[2]))
		if rg.size() > 3:
			rs.scale = Vector2(float(rg[3]) / float(rtex.get_width()), float(rg[4]) / float(rtex.get_height()))
		path_layer.add_child(rs)
	if area.has("tint"):
		var tint := ColorRect.new()
		tint.color = Data.color_of(int(area["tint"][0]), float(area["tint"][1]))
		tint.position = floor_rect.position
		tint.size = floor_rect.size
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tint.z_index = 0
		ground_layer.add_child(tint)
	# Stage 24: interior wall bands (tiled texture + solid collider)
	if area.has("walls"):
		var wtex := Data.tex(str(area.get("wall_tex", "wall_wood")))
		if interior:
			# Dynamic boundary at the screen edges: top, bottom, left and right bands.
			var x0 := -room_ext.x
			var y0 := -room_ext.y
			var fw := area_w + room_ext.x * 2.0
			var fh := area_h + room_ext.y * 2.0
			var top_h := 32.0 if hall else 34.0
			var bot_h := 12.0 if hall else 24.0
			var side_w := 12.0 if hall else 16.0
			_add_wall_band(wtex, Rect2(x0, y0, fw, top_h))
			_add_wall_band(wtex, Rect2(x0, y0 + fh - bot_h, fw, bot_h))
			_add_wall_band(wtex, Rect2(x0, y0 + top_h, side_w, fh - top_h - bot_h))
			_add_wall_band(wtex, Rect2(x0 + fw - side_w, y0 + top_h, side_w, fh - top_h - bot_h))
		else:
			for r in area["walls"]:
				var wx := float(r[0])
				var wy := float(r[1])
				var ww := float(r[2])
				var wh := float(r[3])
				_add_wall_band(wtex, Rect2(wx - ww * 0.5, wy - wh * 0.5, ww, wh))

func _add_wall_band(wtex: Texture2D, r: Rect2) -> void:
	if wtex != null:
		var ws := Sprite2D.new()
		ws.texture = wtex
		ws.centered = false
		ws.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ws.region_enabled = true
		ws.region_rect = Rect2(0, 0, r.size.x, r.size.y)
		ws.position = r.position
		deco_layer.add_child(ws)
	_add_static_rect(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5, r.size.x, r.size.y, {"kind": "wall"})

func _is_interior_exit(d: Dictionary) -> bool:
	# The exit door of a walled interior sits on the bottom wall of the screen.
	# (Walled areas can also have arch doors in a top wall, e.g. the Skyward Temple.)
	if not interior or str(d.get("to", "")) == "":
		return false
	if Data.areas.get(str(d["to"]), {}).has("walls"):
		return false
	return float(d.get("ty", d.get("y", 0))) > area_h - 60.0

func _interior_exit_y() -> float:
	return area_h + room_ext.y - 26.0

func _keep_points() -> Array:
	var keep: Array = [spawn]
	for d: Dictionary in area.get("doors", []):
		keep.append(Vector2(float(d["x"]), float(d["y"])))
	for n in area.get("npcs", []):
		keep.append(Vector2(float(n[1]), float(n[2])))
	for h in area.get("houses", []):
		keep.append(Vector2(float(h[0]), float(h[1])))
	if area.has("shrine"):
		keep.append(Vector2(float(area["shrine"][0]), float(area["shrine"][1])))
	if area.has("vines"):
		keep.append(Vector2(float(area["vines"][0]), float(area["vines"][1])))
	if area.has("boss"):
		keep.append(Vector2(float(area["boss"][0]), float(area["boss"][1])))
	for l in area.get("leaves", []):
		keep.append(Vector2(float(l[1]), float(l[2])))
	for l in area.get("pickups", []):
		keep.append(Vector2(float(l[2]), float(l[3])))
	for c in area.get("chests", []):
		keep.append(Vector2(float(c["x"]), float(c["y"])))
	for s in area.get("signs", []) + area.get("r3_signs", []):
		keep.append(Vector2(float(s["x"]), float(s["y"])))
	for n in area.get("r3_npcs", []):
		keep.append(Vector2(float(n[1]), float(n[2])))
	for c in area.get("r3_chests", []):
		keep.append(Vector2(float(c["x"]), float(c["y"])))
	for pr in area.get("r3_props", []):
		keep.append(Vector2(float(pr["x"]), float(pr["y"])))
	for pr in area.get("sr_props", []):
		keep.append(Vector2(float(pr["x"]), float(pr["y"])))
	for sg in area.get("sr_signs", []):
		keep.append(Vector2(float(sg["x"]), float(sg["y"])))
	for c in area.get("sr_chests", []):
		keep.append(Vector2(float(c["x"]), float(c["y"])))
	for n in area.get("sr_npcs", []):
		keep.append(Vector2(float(n[1]), float(n[2])))
	for q in area.get("props", []):
		keep.append(Vector2(float(q[1]), float(q[2])))
	for f in area.get("r1_foes", []):
		keep.append(Vector2(float(f[2]), float(f[3])))
	for c in area.get("clearings", []):
		keep.append(Vector2(float(c[0]), float(c[1])))
	if area.has("miniboss"):
		keep.append(Vector2(float(area["miniboss"]["x"]), float(area["miniboss"]["y"])))
	return keep

func _blocked_tree_rects() -> Array:
	# Stage 20 entrance cleanup: keep random trees out of paths, doors, cottage fronts, the
	# well green, pond bank, shrine square and the yard pennant spots.
	var rects: Array = []
	if area_id == "village":
		rects = [
			[400, 0, 130, 70], [0, 262, 70, 90], [400, 420, 110, 100],      # doors
			[400, 262, 120, 52], [400, 400, 52, 200],                        # paths
			[200, 150, 110, 96], [620, 130, 110, 96], [170, 380, 110, 96],   # cottage fronts
			[62, 262, 150, 110], [640, 410, 170, 100], [400, 278, 130, 90],  # well green, pond bank, shrine
			[72, 238, 80, 70], [500, 190, 100, 80],
			[620, 174, 80, 44], [170, 424, 80, 44], [200, 194, 80, 44]  # Stage 24 house doors
		]
	elif area_id == "yard":
		rects = [[352, 150, 50, 44], [448, 150, 50, 44], [322, 150, 50, 44], [478, 150, 50, 44], [400, 0, 130, 70]]
	elif area_id == "tidewatch":
		rects = [[560, 520, 124, 112], [480, 150, 130, 110], [424, 186, 50, 50], [520, 500, 70, 70]]
	elif area_id == "saltwind":
		rects = [[780, 120, 96, 86], [140, 180, 64, 64]]
	return rects

func _in_rects(px: float, py: float, rects: Array) -> bool:
	for r in rects:
		if abs(px - float(r[0])) < float(r[2]) * 0.5 and abs(py - float(r[1])) < float(r[3]) * 0.5:
			return true
	return false

func _add_static_shape(x: float, y: float, shape: Shape2D, meta: Dictionary = {}) -> StaticBody2D:
	var sb := StaticBody2D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape2D.new()
	cs.shape = shape
	sb.position = Vector2(x, y)
	sb.add_child(cs)
	statics.add_child(sb)
	var rec: Dictionary = meta.duplicate()
	rec["pos"] = Vector2(x, y)
	if shape is RectangleShape2D:
		rec["shape"] = "rect"
		rec["size"] = (shape as RectangleShape2D).size
	else:
		rec["shape"] = "circle"
		rec["r"] = (shape as CircleShape2D).radius
	rec["body"] = sb
	solids.append(rec)
	return sb

func _add_static_rect(x: float, y: float, w: float, h: float, meta: Dictionary = {}) -> StaticBody2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h)
	return _add_static_shape(x, y, shape, meta)

func _add_static_circle(x: float, y: float, r: float, meta: Dictionary = {}) -> StaticBody2D:
	var shape := CircleShape2D.new()
	shape.radius = r
	return _add_static_shape(x, y, shape, meta)

# Solid-object table for sprites placed from area data and dressing.
# [shape, a, b, y offset]: rect uses a=width b=height; circle uses a=radius.
# Shapes follow the visible base of each sprite, never the full art bounds.
const PROP_SOLID := {
	"pillar": ["rect", 16.0, 14.0, 17.0], "rock": ["circle", 12.0, 0.0, 2.0],
	# Stage 24 interior furniture
	"s16_rack": ["rect", 34.0, 12.0, 12.0], "s16_bench": ["rect", 26.0, 12.0, 4.0], "s16_planter": ["rect", 24.0, 12.0, 4.0],
	"s16_brazier": ["circle", 8.0, 0.0, 14.0], "s18_barrel": ["circle", 8.0, 0.0, 5.0], "s18_crate": ["rect", 22.0, 16.0, 4.0], "s18_basket": ["circle", 6.0, 0.0, 1.0],
	# Stage 25 Veil Gate and temple props
	"s16_menhir": ["rect", 34.0, 18.0, 33.0], "s16_gatepost": ["rect", 12.0, 12.0, 15.0],
	# Stage 29 interior furniture and decoration (base aligned to the art bottom)
	"in_bookshelf": ["rect", 54.0, 26.0, 33.0], "in_potionshelf": ["rect", 54.0, 26.0, 33.0],
	"in_bed_red": ["rect", 50.0, 34.0, 28.0], "in_bed_green": ["rect", 50.0, 34.0, 28.0],
	"in_fireplace": ["rect", 96.0, 24.0, 34.0], "in_hearth_cottage": ["rect", 76.0, 22.0, 30.0],
	"in_counter_shop": ["rect", 168.0, 28.0, 16.0], "in_ledger_desk": ["rect", 50.0, 18.0, 14.0],
	"in_rack": ["rect", 38.0, 14.0, 29.0], "in_sacks": ["rect", 32.0, 16.0, 11.0],
	"in_table": ["rect", 38.0, 16.0, 16.0], "in_chair": ["rect", 16.0, 10.0, 11.0], "in_chair_teal": ["rect", 16.0, 10.0, 11.0],
	"in_armchair": ["rect", 34.0, 16.0, 13.0], "in_armchair_red": ["rect", 34.0, 16.0, 13.0],
	"in_wardrobe": ["rect", 54.0, 28.0, 33.0], "in_dresser": ["rect", 58.0, 18.0, 15.0],
	"in_plant_fern": ["circle", 9.0, 0.0, 19.0], "in_plant_flowers": ["circle", 6.0, 0.0, 12.0],
	"in_herb_rack": ["rect", 40.0, 14.0, 22.0], "in_clock": ["rect", 20.0, 10.0, 32.0],
	"s16_mosslamp": ["circle", 6.0, 0.0, 17.0],
}

func _add_prop_solid(key: String, x: float, y: float, kind: String = "prop") -> void:
	var cfg = PROP_SOLID.get(key, null)
	if cfg == null:
		return
	var cy := y + float(cfg[3])
	if str(cfg[0]) == "circle":
		_add_static_circle(x, cy, float(cfg[1]), {"kind": kind, "key": key})
	else:
		_add_static_rect(x, cy, float(cfg[1]), float(cfg[2]), {"kind": kind, "key": key})

# True when a circle at pos with the given radius overlaps a static collider.
func _solid_hit(pos: Vector2, radius: float) -> bool:
	for s: Dictionary in solids:
		var sp: Vector2 = s["pos"]
		if str(s["shape"]) == "circle":
			if pos.distance_to(sp) < float(s["r"]) + radius:
				return true
		else:
			var half: Vector2 = s["size"] * 0.5
			var cx: float = clamp(pos.x, sp.x - half.x, sp.x + half.x)
			var cy: float = clamp(pos.y, sp.y - half.y, sp.y + half.y)
			if Vector2(cx, cy).distance_to(pos) < radius:
				return true
	return false

# Stage 39 correction: render order for world objects. Ayla and every solid
# object are sorted by their foot line: the player uses position.y, an object
# uses its sprite bottom minus 15 px (the player's foot offset in its body).
# This lets Ayla pass behind a trunk or roof and still draw in front when she
# stands below it. SORT_Z keeps the keys above the ground/deco layers.
const SORT_Z := 500

func _sort_z(bottom_y: float) -> int:
	return SORT_Z + int(bottom_y - 15.0)

# Shared by scenery, chests, pickups, glints, vines, sealstones and door markers:
# each one gets a wrapper at its foot line so Ayla sorts against it the same way.
func _add_sorted_sprite(key: String, x: float, y: float) -> Sprite2D:
	var t := Data.tex(key)
	if t == null:
		return null
	var half := t.get_height() * 0.5
	var base_y := y + half
	var wrap := Node2D.new()
	wrap.position = Vector2(x, base_y - 15.0)
	wrap.z_index = _sort_z(base_y)
	ents.add_child(wrap)
	var s := Sprite2D.new()
	s.texture = t
	s.position = Vector2(0.0, -(half - 15.0))
	wrap.add_child(s)
	return s

func _add_sprite(layer: Node, key: String, x: float, y: float, offset_centered: bool = true) -> Sprite2D:
	var t := Data.tex(key)
	if t == null:
		return null
	var s := Sprite2D.new()
	s.texture = t
	s.centered = offset_centered
	s.position = Vector2(x, y)
	layer.add_child(s)
	return s

func _label(layer: Node, x: float, y: float, text: String, size: int = 8, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	l.position = Vector2(x - 100, y - 8)
	l.size = Vector2(200, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(l)
	return l

func _build_area() -> void:
	var keep := _keep_points()
	# trees
	var blocked := _blocked_tree_rects()
	for i in int(area.get("trees", 0)):
		var x := 0.0
		var y := 0.0
		var bad := true
		var tries_t := 0
		# Region 2 retries so the cleaner shore rules (no trees on paths or near props) keep the tree count.
		var max_tries := 40 if area_id in ["tidewatch", "bell_deeps", "saltwind"] else 1
		while bad and tries_t < max_tries:
			tries_t += 1
			x = rng.randf_range(40.0, area_w - 40.0)
			y = rng.randf_range(50.0, area_h - 20.0)
			bad = false
			for q in keep:
				if Vector2(x, y).distance_to(q) < 80.0:
					bad = true
					break
			if not bad and area_id == "village":
				# Stage 42: keep random trees off the lantern posts.
				for lp in LANTERN_POSTS:
					if Vector2(x, y).distance_to(Vector2(float(lp[0]), float(lp[1]))) < 36.0:
						bad = true
						break
			if not bad and area_id in ["tidewatch", "bell_deeps", "saltwind"]:
				# Stage 43 visual pass: no tree trunks on the paths (a tree blocked the Saltwind road).
				var foot := Vector2(x, y + 16.0)
				for pr in area.get("paths", []):
					var prect := Rect2(float(pr[0]) - float(pr[2]) * 0.5, float(pr[1]) - float(pr[3]) * 0.5, float(pr[2]), float(pr[3])).grow(26.0)
					if prect.has_point(foot):
						bad = true
						break
			if _in_rects(x, y, blocked):
				bad = true
		if bad:
			continue
		tree_points.append(Vector2(x, y))
		var ts := _add_sorted_sprite("tree", x, y)
		if ts != null:
			# Stage 39: a circle on the trunk base, not a box around the canopy.
			# Ayla can walk behind the canopy above the trunk.
			_add_static_circle(x, y + 16.0, 7.0, {"kind": "tree"})
	# houses
	var hsel := ["house_0", "house_1", "house_2"]
	if Data.tex("s16_house_0") != null:
		hsel = ["s16_house_0", "s16_house_1", "s16_house_2"]
	var hi := 0
	for h in area.get("houses", []):
		var hx := float(h[0])
		var hy := float(h[1])
		_add_sorted_sprite(hsel[hi % 3], hx, hy)
		hi += 1
		# Stage 39 correction: the whole house is solid (roof, walls, chimney).
		# The 96x78 sprite spans x hx±48, y hy-39..hy+39. Three boxes leave only a
		# 20 px doorway slot at the front centre, wide enough for Ayla's 14 px body.
		_add_static_rect(hx, hy - 8.0, 92.0, 56.0, {"kind": "house"})
		_add_static_rect(hx - 28.0, hy + 28.0, 36.0, 22.0, {"kind": "house"})
		_add_static_rect(hx + 28.0, hy + 28.0, 36.0, 22.0, {"kind": "house"})
	# props
	for q in area.get("props", []):
		var px := float(q[1])
		var py := float(q[2])
		_add_sorted_sprite(str(q[0]), px, py)
		_add_prop_solid(str(q[0]), px, py)
	# random deco (flowers, mushrooms, puddles, lava)
	for dc in area.get("deco", []):
		var key := str(dc[0])
		if Data.tex(key) == null:
			continue
		for i in int(dc[1]):
			var dx := rng.randf_range(30.0, area_w - 30.0)
			var dy := rng.randf_range(30.0, area_h - 30.0)
			var bad2 := false
			for q in keep:
				if Vector2(dx, dy).distance_to(q) < 50.0:
					bad2 = true
					break
			if bad2:
				continue
			var s := _add_sprite(deco_layer, key, dx, dy)
			if s != null and key == "lava":
				s.set_meta("lava", true)
				# Stage 39: lava pools are solid; keep them clear of other colliders.
				if _solid_hit(Vector2(dx, dy), 18.0):
					s.queue_free()
				else:
					_add_static_circle(dx - 9.0, dy + 2.0, 10.0, {"kind": "lava"})
					_add_static_circle(dx + 9.0, dy + 2.0, 10.0, {"kind": "lava"})
	# shrine (plus Stage 18 accent ornaments and tablet)
	if area.has("shrine"):
		var sx := float(area["shrine"][0])
		var sy := float(area["shrine"][1])
		_add_sorted_sprite("shrine", sx, sy)
		if Data.tex("s16_shrine") != null:
			var acc := {"village": 0x9fe8ff, "forest": 0xa8f0c0, "ruins": 0x8fdcff, "caves": 0xffb36a}
			var sh2 := _add_sorted_sprite("s16_shrine", sx, sy - 2.0)
			if sh2 != null:
				sh2.modulate = Color(1, 1, 1, 0.0)
			var glow := _add_sprite(fx_layer, "lf_glow", sx, sy - 14.0)
			if glow != null:
				glow.modulate = Data.color_of(int(acc.get(area_id, 0x9fe8ff)), 0.35)
				glow.scale = Vector2(0.9, 0.9)
		if area_id != "yard":
			var tkey := "s18_plaque"
			var tb := _add_sorted_sprite(tkey, sx + 34.0, sy + 14.0)
			if tb != null:
				tb.z_index = 0
			pois.append({"kind": "tablet", "x": sx + 34.0, "y": sy + 20.0, "label": "Read the shrine tablet", "title": str(Data.plaques.get(area_id, {}).get("title", "Shrine Tablet"))})
		pois.append({"kind": "shrine", "x": sx, "y": sy + 10.0, "label": "Aether Shrine: save and rest"})
	# signs
	for sg in area.get("signs", []) + area.get("r3_signs", []) + area.get("sr_signs", []):
		var sx2 := float(sg["x"])
		var sy2 := float(sg["y"])
		_add_sorted_sprite(str(sg.get("tex", "board")), sx2, sy2)
		pois.append({"kind": "sign", "x": sx2, "y": sy2 + 12.0, "title": str(sg["label"]), "lines": sg["lines"], "label": "Read: " + str(sg["label"])})
	# leaves (Glowleaves)
	for l in area.get("leaves", []):
		if State.data["taken"].has(l[0]):
			continue
		var sp := _add_sorted_sprite("leaf", float(l[1]), float(l[2]))
		if sp != null:
			sp.set_meta("bob", true)
			_bob(sp)
		pois.append({"kind": "item", "id": str(l[0]), "item": "glowleaf", "x": float(l[1]), "y": float(l[2]), "sprite": sp, "auto": 20.0})
	# vines / grotto chest
	if area.has("vines"):
		var vx := float(area["vines"][0])
		var vy := float(area["vines"][1])
		if not State.data["flags"].get("grotto", false):
			if State.data["flags"].get("vines", false):
				var ch := _add_sorted_sprite("chest", vx, vy)
				pois.append({"kind": "grotto", "x": vx, "y": vy, "sprite": ch, "label": "Open the hidden chest"})
			else:
				var vs := _add_sorted_sprite("vines", vx, vy)
				pois.append({"kind": "vines", "x": vx, "y": vy, "sprite": vs, "label": "Tangled vines"})
	# pickups (Tide Pearls / Emberstones)
	for l in area.get("pickups", []):
		if State.data["taken"].has(l[0]):
			continue
		var pkey := "pearl" if str(l[1]) == "tidepearl" else "ember_stone"
		var ps := _add_sorted_sprite(pkey, float(l[2]), float(l[3]))
		if ps != null:
			_bob(ps)
		pois.append({"kind": "item", "id": str(l[0]), "item": str(l[1]), "x": float(l[2]), "y": float(l[3]), "sprite": ps, "auto": 20.0})
	# chests
	for c in area.get("chests", []) + area.get("r3_chests", []) + area.get("sr_chests", []):
		if State.data["opened"].get(str(c["id"]), false):
			continue
		var cs := _add_sorted_sprite("chest", float(c["x"]), float(c["y"]))
		if cs != null:
			if c.has("lock"):
				cs.modulate = Color(0.42, 0.42, 0.55)
			if c.get("hidden", 0) == 1:
				cs.modulate.a = 0.2
		pois.append({"kind": "chest2", "c": c, "x": float(c["x"]), "y": float(c["y"]), "sprite": cs, "hid": bool(c.get("hidden", 0) == 1), "shown": false, "label": "Sealed cache" if c.has("lock") else "Open chest"})
	# npcs
	for n in area.get("npcs", []) + area.get("r3_npcs", []) + area.get("sr_npcs", []):
		var npc = NPC_SCRIPT.new()
		npc.setup(self, str(n[0]), float(n[1]), float(n[2]), str(n[3]))
		ents.add_child(npc)
		npcs.append(npc)
		pois.append({"kind": "npc", "id": str(n[0]), "x": float(n[1]), "y": float(n[2]), "npc": npc, "label": "Talk to " + str(n[3])})
	# stage 18 seals, finds, interactive props
	_build_s18_pois()
	# stage 16 finds (hidden collectibles)
	_build_s16_pois()

func _bob(sp: Sprite2D) -> void:
	# Bob around the sprite's rest position inside its sort wrapper.
	var rest := sp.position.y
	var tw := sp.create_tween().set_loops()
	tw.tween_property(sp, "position:y", rest - 3.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "position:y", rest, 0.7).set_trans(Tween.TRANS_SINE)

func _build_s18_pois() -> void:
	var sd = Data.seals.get(area_id, null)
	if sd != null:
		var seal_sprite := _add_sorted_sprite("s18_sealstone", float(sd["x"]), float(sd["y"]) - 6.0)
		if seal_sprite != null:
			seal_sprite.modulate = Color(1, 1, 1, 0.35 if State.data["flags"].get("s18_seal_" + str(sd["id"]), false) else 1.0)
		pois.append({"kind": "seal", "def": sd, "x": float(sd["x"]), "y": float(sd["y"]), "sprite": seal_sprite, "label": str(sd["label"])})
	for fd in Data.finds.get(area_id, []):
		if State.data["flags"].get("s18_f_" + str(fd["id"]), false):
			continue
		var fs := _add_sorted_sprite("s16_glint", float(fd["x"]), float(fd["y"]))
		if fs != null:
			fs.modulate.a = 0.25
		# Stage 42: Pip's three lost things are hidden nooks until Ayla comes close.
		var nook_hid: bool = str(fd["id"]) in ["button_tin"]
		pois.append({"kind": "find", "def": fd, "x": float(fd["x"]), "y": float(fd["y"]), "sprite": fs, "hid": nook_hid, "shown": not nook_hid, "label": str(fd["label"])})
	# interactive environment props
	var props: Array = []
	match area_id:
		"village":
			props = [
				{"id": "market", "x": 520.0, "y": 252.0, "label": "Browse the market goods"},
				{"id": "garden", "x": 268.0, "y": 480.0, "label": "Inspect the vegetable garden"},
				{"id": "herbs", "x": 716.0, "y": 126.0, "label": "Inspect the herb garden"},
			]
			for li in LANTERN_POSTS.size():
				props.append({"id": "lantern_post_%d" % (li + 1), "x": float(LANTERN_POSTS[li][0]), "y": float(LANTERN_POSTS[li][1]) - 16.0, "label": "Light the lantern post"})
		"forest":
			props = [
				{"id": "mush", "x": 360.0, "y": 462.0, "label": "Brush the glowing mushrooms"},
				{"id": "mush", "x": 880.0, "y": 616.0, "label": "Brush the glowing mushrooms"},
				{"id": "log", "x": 770.0, "y": 664.0, "label": "Knock on the fallen log"},
			]
		"ruins":
			props = [
				{"id": "pool", "x": 740.0, "y": 133.0, "label": "Touch the still pool"},
				{"id": "pool", "x": 290.0, "y": 563.0, "label": "Touch the still pool"},
				{"id": "brazier", "x": 560.0, "y": 96.0, "label": "Touch the blue brazier"},
				{"id": "tide_crate_1", "x": 820.0, "y": 300.0, "label": "Open the marked crate"},
				{"id": "small_bell_1", "x": 600.0, "y": 430.0, "label": "Still the small bell"},
				{"id": "small_bell_2", "x": 420.0, "y": 300.0, "label": "Still the small bell"},
			]
		"caves":
			props = [
				{"id": "vent", "x": 640.0, "y": 246.0, "label": "Approach the steam vent"},
			]
		"tobin_shop":
			props = [
				{"id": "shop", "x": 280.0, "y": 142.0, "label": "Browse Tobin's wares"},
				{"id": "board_shop", "x": 430.0, "y": 102.0, "label": "Inspect Tobin's ledger"},
			]
		"lantern_rest":
			props = [
				{"id": "inn", "x": 320.0, "y": 146.0, "label": "Rest by the hearth (5 gold)"},
			]
		"maren_cottage":
			props = [
				{"id": "hearth_maren", "x": 500.0, "y": 190.0, "label": "Warm your hands at Maren's lantern"},
			]
		"temple":
			props = [
				{"id": "altar", "x": 400.0, "y": 104.0, "label": "Approach the Wellheart Altar"},
			]
			pois.append({"kind": "tablet", "x": 592.0, "y": 148.0, "label": "Read the shrine tablet", "title": str(Data.plaques.get("temple", {}).get("title", "Shrine Tablet"))})
		"yard":
			props = [
				{"id": "bell", "x": 470.0, "y": 108.0, "label": "Ring the yard bell"},
				{"id": "dummy", "x": 300.0, "y": 250.0, "label": "Strike the training dummy"},
				{"id": "dummy", "x": 500.0, "y": 250.0, "label": "Strike the training dummy"},
				{"id": "dummy", "x": 300.0, "y": 380.0, "label": "Strike the training dummy"},
			]
		"tidewatch":
			props = [
				{"id": "tide_crate_2", "x": 350.0, "y": 530.0, "label": "Open the marked crate"},
				{"id": "tidewatch_beacon", "x": 900.0, "y": 444.0, "label": "Relight the Tidewatch beacon"},
				{"id": "tidewatch_bunkhouse", "x": 560.0, "y": 562.0, "label": "Inspect the bunkhouse"},
				{"id": "tidewatch_dock", "x": 480.0, "y": 150.0, "label": "Inspect the ferry dock"},
			]
		"bell_deeps":
			props = [
				{"id": "small_bell_3", "x": 300.0, "y": 262.0, "label": "Still the small bell"},
				{"id": "small_bell_4", "x": 700.0, "y": 262.0, "label": "Still the small bell"},
				{"id": "bell_deeps_cistern", "x": 400.0, "y": 486.0, "label": "Touch the cistern water"},
			]
		"saltwind":
			props = [
				{"id": "tide_crate_3", "x": 650.0, "y": 162.0, "label": "Open the marked crate"},
				{"id": "saltwind_tidepool", "x": 520.0, "y": 220.0, "label": "Touch the tide pool"},
			]
	for pr in props:
		pois.append({"kind": "s18prop", "prop": pr, "x": float(pr["x"]), "y": float(pr["y"]), "label": str(pr["label"])})
	# Stage 46: Emberdeep interactive props (braziers, siphons, pylons, vents, forge).
	for pr in area.get("r3_props", []):
		pois.append({"kind": "s18prop", "prop": pr, "x": float(pr["x"]), "y": float(pr["y"]), "label": str(pr.get("label", ""))})
	# Stage 47: Sunken Ruins interactive props.
	for pr in area.get("sr_props", []):
		pois.append({"kind": "s18prop", "prop": pr, "x": float(pr["x"]), "y": float(pr["y"]), "label": str(pr.get("label", ""))})

func _build_s16_pois() -> void:
	for fd in Data.finds16.get(area_id, []):
		if State.data["flags"].get("s16_" + str(fd["id"]), false):
			continue
		var fs := _add_sorted_sprite("s16_glint", float(fd["x"]), float(fd["y"]))
		if fs != null:
			fs.modulate.a = 0.14
		var nook_hid16: bool = str(fd["id"]) in ["village_nook", "yard_nook", "saltwind_pearl_cave", "ashfall_nook"]
		pois.append({"kind": "find16", "def": fd, "x": float(fd["x"]), "y": float(fd["y"]), "sprite": fs, "hid": nook_hid16, "shown": not nook_hid16, "label": str(fd["label"])})

func _build_dressing() -> void:
	# Stage 29: wall-mounted decoration for the interiors (windows, paintings, shelves, lanterns)
	for wd in area.get("wall_deco", []):
		_add_sprite(deco_layer, str(wd[0]), float(wd[1]), float(wd[2]))
	# village specials (Aetherflow expansion): well green, Aether Well, pond, market stall, lamps, fence
	var fl: Dictionary = State.data["flags"]
	if area_id == "village":
		_add_sprite(deco_layer, "af_plaza", 120, 300)
		_add_sorted_sprite("af_well", 62, 250)
		# Stage 39 correction: roof, frame and stone base of the well are all solid
		# (the 56x64 sprite spans x 34..90, y 218..282).
		_add_static_rect(62, 251, 52, 62, {"kind": "well"})
		pois.append({"kind": "aetherwell", "x": 62.0, "y": 287.0, "label": "Aether Well: make a wish" if Timeline.get_choice("well_wish") == "" else ("Aether Well: make an offering (10 gold)" if fl.get("wellBlessing", false) else "Aether Well: make a wish")})
		# Stage 39: the pond is deep water. Three overlapping circles fill the oval
		# water surface (about 124x66 inside the 150x92 sprite) and leave the bank walkable.
		_add_sprite(deco_layer, "af_pond", 640, 410)
		for cx in [611.0, 640.0, 669.0]:
			_add_static_circle(cx, 412.0, 33.0, {"kind": "water"})
		_add_sorted_sprite("af_stall", 520, 190)
		# Stage 39 correction: counter, roof and posts block as one body (78x64 art).
		_add_static_rect(520, 190, 74, 62, {"kind": "stall"})
		for lp in [[332, 232], [726, 232], [280, 360], [560, 360]]:
			_add_sorted_sprite("af_lamp", float(lp[0]), float(lp[1]))
			_add_static_circle(float(lp[0]), float(lp[1]) + 17.0, 5.0, {"kind": "lamp"})
		# lantern string beads above the central path
		for i in 9:
			var tt := i / 8.0
			var bx := 332.0 + tt * 394.0
			var by := 206.0 + sin(tt * PI) * 12.0
			var bead := _add_sprite(fx_layer, "spark", bx, by)
			if bead != null:
				bead.scale = Vector2(1.7, 1.7)
				bead.modulate = Data.color_of([0xffd27a, 0xff9a7a, 0x9fe8ff, 0xffe6a8][i % 4], 0.92)
		# Stage 18 dressing: gardens, market clutter, blossoms, petals
		# Garden beds: the art was drawn 22 px above the data point; the bed itself
		# spans 72x44, so the collider follows the visible bed, not the data point.
		_add_sorted_sprite("s18_garden_g" if (fl.get("boss1", false) or fl.get("garden_tilled", false)) else "s18_garden", 268, 450)
		_add_static_rect(268, 457, 66, 30, {"kind": "garden"})
		_add_sorted_sprite("s18_herb_g" if (fl.get("boss1", false) or fl.get("garden_watered", false)) else "s18_herb", 716, 96)
		_add_static_rect(716, 103, 66, 30, {"kind": "garden"})
		if fl.get("garden_tilled", false):
			for gp in [[704, 96], [728, 98], [716, 88]]:
				_add_sprite(deco_layer, "s20_bloom", float(gp[0]), float(gp[1]))
		# Stage 42: three lantern posts on the green. Fire wakes them and they stay lit.
		for li in LANTERN_POSTS.size():
			var lx: float = float(LANTERN_POSTS[li][0])
			var ly: float = float(LANTERN_POSTS[li][1])
			var lit: bool = fl.get("lantern_post_%d" % (li + 1), false)
			var post := _add_sorted_sprite("af_lamp", lx, ly)
			if post != null and not lit:
				post.modulate = Color(0.72, 0.78, 0.86, 0.95)
			_add_static_circle(lx, ly + 17.0, 5.0, {"kind": "lantern_post"})
			if lit:
				var pgl := _add_sprite(fx_layer, "lf_glow", lx, ly - 6.0)
				if pgl != null:
					pgl.modulate = Color(1.0, 0.8, 0.42, 0.5)
					pgl.scale = Vector2(0.9, 0.9)
		for q in [["s18_barrel", 492, 224], ["s18_crate", 548, 232], ["s18_basket", 506, 214], ["s18_basket", 552, 216]]:
			_add_sorted_sprite(q[0], float(q[1]), float(q[2]))
			_add_prop_solid(str(q[0]), float(q[1]), float(q[2]))
		if fl.get("boss1", false):
			for bp in [[220, 440], [640, 300], [330, 110]]:
				_add_sprite(deco_layer, "s18_blossom", float(bp[0]), float(bp[1]))
			for sp in [[420, 470], [700, 430], [160, 340], [470, 320]]:
				_add_sprite(deco_layer, "s20_bloom", float(sp[0]), float(sp[1]))
		if fl.get("boss2", false):
			for lp in [[620, 380], [660, 430], [700, 452]]:
				_add_sprite(deco_layer, "s20_lily", float(lp[0]), float(lp[1]))
			for rp in [[600, 400], [680, 420], [650, 380]]:
				var rf := _add_sprite(fx_layer, "s20_lamp", float(rp[0]), float(rp[1]))
				if rf != null:
					rf.modulate = Color(1, 0.9, 0.6, 0.6)
		if fl.get("boss1", false) and fl.get("boss2", false):
			var bun := _add_sprite(fx_layer, "s20_bunting", 400, 250)
			if bun != null:
				bun.modulate = Color(1, 0.85, 0.5, 0.95)
		if State.data.get("quests", {}).get("glow", {}).get("s", "") == "done":
			for lp2 in [[360, 220], [440, 220], [500, 220]]:
				var sb2 := _add_sprite(fx_layer, "s18_bell", float(lp2[0]), float(lp2[1]))
				if sb2 != null:
					sb2.modulate = Color(1, 0.85, 0.5, 0.8)
	elif area_id == "yard":
		_add_sorted_sprite("s16_fence", 400, 60)
		_add_static_rect(400, 61, 64, 12, {"kind": "fence"})
		_add_sorted_sprite("s18_bell", 470, 98)
		_add_static_circle(470, 111, 6.0, {"kind": "bell"})
		for dp in [[300, 250], [500, 250], [300, 380]]:
			_add_sorted_sprite("s16_dummy", float(dp[0]), float(dp[1]))
			_add_static_rect(float(dp[0]), float(dp[1]) + 20.0, 20, 12, {"kind": "dummy"})
		for i in 6:
			var pen := _add_sprite(deco_layer, "s20_bunting", 220.0 + i * 72.0, 44.0)
			if pen != null:
				pen.scale = Vector2(0.7, 0.7)
				pen.modulate.a = 0.9
		if State.data.get("quests", {}).get("trial", {}).get("s", "") == "done":
			for pp in [[352, 150], [448, 150]]:
				var pn := _add_sprite(deco_layer, "s20_bunting", float(pp[0]), float(pp[1]))
				if pn != null:
					pn.modulate = Color(1.0, 0.82, 0.48)
		if fl.get("boss2", false):
			for pp in [[322, 150], [478, 150]]:
				var pn2 := _add_sprite(deco_layer, "s20_bunting", float(pp[0]), float(pp[1]))
				if pn2 != null:
					pn2.modulate = Color(0.72, 0.29, 0.24)
		_add_sorted_sprite("s16_rack", 350, 300)
		_add_prop_solid("s16_rack", 350, 300)
	elif area_id == "forest":
		_add_sorted_sprite("s16_fallenlog", 770, 655)
		_add_static_rect(770, 660, 76, 22, {"kind": "log"})
		_add_sprite(deco_layer, "s16_glowshroom", 360, 455)
		_add_sprite(deco_layer, "s16_glowshroom", 880, 610)
		if fl.get("boss1", false):
			for fp in [[1000, 470], [1050, 540], [960, 560], [1020, 500]]:
				_add_sprite(deco_layer, "s20_bloom", float(fp[0]), float(fp[1]))
			var halo := _add_sprite(fx_layer, "lf_glow", 1000, 528)
			if halo != null:
				halo.modulate = Color(0.55, 0.95, 0.6, 0.35)
				halo.scale = Vector2(1.6, 1.0)
		# Stage 42: the Bramble Sentinel's clearing in the east wood.
		if fl.get("bramble_down", false):
			for mp in [[1010, 420], [1072, 430], [1044, 368], [1002, 388]]:
				_add_sprite(deco_layer, "s20_bloom", float(mp[0]), float(mp[1]))
			var mhalo := _add_sprite(fx_layer, "lf_glow", 1040, 400)
			if mhalo != null:
				mhalo.modulate = Color(0.62, 0.92, 0.52, 0.3)
				mhalo.scale = Vector2(1.1, 0.8)
		else:
			for rp2 in [[1012, 430], [1070, 428], [1040, 372]]:
				_add_sprite(deco_layer, "s16_ruinspire", float(rp2[0]), float(rp2[1]) + 6.0)
	elif area_id == "tidewatch":
		# Stage 43 visual pass: a shore bunkhouse below the road and the ferry dock landing at the north path.
		_add_sorted_sprite("s16_house_1", 560, 520)
		_add_static_rect(560, 512, 92, 56, {"kind": "house"})
		_add_static_rect(532, 548, 36, 22, {"kind": "house"})
		_add_static_rect(588, 548, 36, 22, {"kind": "house"})
		var bunk_lit: bool = Data.quest_done("tidewatch")
		var hglow := _add_sprite(fx_layer, "lf_glow", 560, 505)
		if hglow != null:
			hglow.modulate = Color(1.0, 0.82, 0.5, 0.36 if bunk_lit else 0.16)
			hglow.scale = Vector2(1.5, 0.9)
		for dl in [[440, 150], [520, 150]]:
			_add_sorted_sprite("af_lamp", float(dl[0]), float(dl[1]))
			_add_static_circle(float(dl[0]), float(dl[1]) + 17.0, 5.0, {"kind": "lamp"})
			var dgl := _add_sprite(fx_layer, "lf_glow", float(dl[0]), float(dl[1]) - 4.0)
			if dgl != null:
				dgl.modulate = Color(1.0, 0.82, 0.5, 0.32)
				dgl.scale = Vector2(0.8, 0.8)
		if fl.get("tidewatch_beacon", false):
			_add_sprite(deco_layer, "s20_lamp", 900, 446)
			var bglow := _add_sprite(fx_layer, "lf_glow", 900, 452)
			if bglow != null:
				bglow.modulate = Color(1.0, 0.8, 0.42, 0.42)
				bglow.scale = Vector2(1.6, 1.4)
		if Data.quest_done("tidewatch"):
			for cp in [[300, 160], [850, 250]]:
				_add_sprite(deco_layer, "s20_lily", float(cp[0]), float(cp[1]))
	elif area_id == "bell_deeps":
		# Stage 43 visual pass: the cistern pool beside the stair (the prompt had no water under it).
		_add_sprite(deco_layer, "s16_pool", 400, 468)
		var cpool := _add_sprite(fx_layer, "lf_glow", 400, 462)
		if cpool != null:
			cpool.modulate = Color(0.5, 0.82, 1.0, 0.26)
			cpool.scale = Vector2(1.2, 0.8)
		if fl.get("tide_heart", false):
			_add_sprite(deco_layer, "s20_lily", 500, 572)
			var cglow := _add_sprite(fx_layer, "lf_glow", 500, 540)
			if cglow != null:
				cglow.modulate = Color(0.55, 0.85, 1.0, 0.32)
				cglow.scale = Vector2(1.5, 1.0)
	elif area_id == "saltwind":
		# Stage 43 visual pass: a shallow tide pool under the north rock and a rune glint on the locked vault.
		_add_sprite(deco_layer, "s16_pool", 520, 216)
		var tpool := _add_sprite(fx_layer, "lf_glow", 520, 210)
		if tpool != null:
			tpool.modulate = Color(0.5, 0.86, 1.0, 0.24)
			tpool.scale = Vector2(1.3, 0.8)
		if fl.get("opened", {}).get("sw_vault", false):
			var vglow := _add_sprite(fx_layer, "lf_glow", 780, 112)
			if vglow != null:
				vglow.modulate = Color(0.5, 0.86, 1.0, 0.4)
				vglow.scale = Vector2(1.3, 1.0)
		else:
			var lglow := _add_sprite(fx_layer, "lf_glow", 780, 112)
			if lglow != null:
				lglow.modulate = Color(0.45, 0.78, 1.0, 0.34)
				lglow.scale = Vector2(0.9, 0.8)
	elif area_id == "ruins":
		_add_sprite(deco_layer, "s16_pool", 740, 125)
		_add_sprite(deco_layer, "s16_pool", 290, 555)
		# Stage 39: both ruin pools are deep water (the sprite water is about 50x20).
		for pc2 in [[727.0, 126.0], [753.0, 126.0], [277.0, 556.0], [303.0, 556.0]]:
			_add_static_circle(float(pc2[0]), float(pc2[1]), 11.0, {"kind": "water"})
		_add_sorted_sprite("s16_brazier", 560, 96)
		_add_prop_solid("s16_brazier", 560, 96)
		for pp in [[300, 150], [380, 150], [620, 150], [700, 150], [250, 520], [760, 500], [500, 440]]:
			_add_sprite(deco_layer, "s16_ruinspire", float(pp[0]), float(pp[1]) - 14.0)
		if State.data.get("quests", {}).get("pearls", {}).get("s", "") == "done":
			_add_sprite(fx_layer, "s20_lamp", 500, 140)
		if fl.get("boss2", false):
			for lp in [[700, 118], [780, 135], [260, 548], [320, 560]]:
				_add_sprite(deco_layer, "s20_lily", float(lp[0]), float(lp[1]))
	elif area_id == "caves":
		for rp in [[250, 180], [760, 200], [300, 470], [700, 460], [520, 560], [880, 380]]:
			_add_sprite(deco_layer, "rock", float(rp[0]), float(rp[1]) - 10.0)
		_add_sprite(deco_layer, "s18_vent", 640, 240)
		if State.data.get("quests", {}).get("embers", {}).get("s", "") == "done":
			_add_sprite(fx_layer, "s20_flame", 385, 236)
		if fl.get("boss2", false):
			var glow := _add_sprite(fx_layer, "lf_glow", 500, 120)
			if glow != null:
				glow.modulate = Color(1.0, 0.65, 0.35, 0.45)
				glow.scale = Vector2(1.4, 1.0)
	elif area_id == "temple":
		for pp in [[180, 200], [620, 200], [180, 420], [620, 420]]:
			var rr := _add_sprite(deco_layer, "s16_rune_ring", float(pp[0]), float(pp[1]) - 18.0)
			if rr != null:
				rr.modulate = Color(1, 1, 1, 0.25)
		for bp in [[250, 112], [550, 112]]:
			var bg := _add_sprite(fx_layer, "lf_glow", float(bp[0]), float(bp[1]) - 12.0)
			if bg != null:
				bg.modulate = Color(0.75, 0.85, 1.0, 0.4)
				bg.scale = Vector2(0.9, 0.9)
		var halo2 := _add_sprite(fx_layer, "lf_glow", 400, 110)
		if halo2 != null:
			halo2.modulate = Color(0.85, 0.9, 1.0, 0.35)
			halo2.scale = Vector2(1.8, 1.1)
	elif area_id == "veilgate":
		for bp in [[404, 190], [596, 190]]:
			var vg2 := _add_sprite(fx_layer, "lf_glow", float(bp[0]), float(bp[1]) - 10.0)
			if vg2 != null:
				vg2.modulate = Color(0.7, 0.55, 1.0, 0.4)
				vg2.scale = Vector2(0.9, 0.9)
		var vh := _add_sprite(fx_layer, "lf_glow", 500, 118)
		if vh != null:
			vh.modulate = Color(0.66, 0.52, 1.0, 0.35)
			vh.scale = Vector2(1.8, 1.1)
	# Stage 46: Emberdeep props, the Forgefire Anvil and the element gates.
	if area_id in ["ember_forge", "emberfall_mine", "slag_vault", "ashfall_overlook", "caves"]:
		_build_r3_dressing(fl)
	# Stage 24/28: door markers. House fronts already draw their own door in the
	# house art, so only real doorway art (interior exits, arches) gets a door sprite.
	for d: Dictionary in area.get("doors", []):
		if not d.has("door_tex"):
			continue
		if area_id == "village" and Data.areas.get(str(d["to"]), {}).has("walls"):
			continue
		var marker_y := _interior_exit_y() if _is_interior_exit(d) else float(d["y"]) - 6.0
		_add_sorted_sprite(str(d["door_tex"]), float(d["x"]), marker_y)
	if area_id == "lantern_rest":
		var hg := _add_sprite(fx_layer, "lf_glow", 320, 112)
		if hg != null:
			hg.modulate = Color(1.0, 0.7, 0.38, 0.42)
			hg.scale = Vector2(2.0, 1.15)
		for lp in [[252, 50], [390, 50]]:
			var lgl := _add_sprite(fx_layer, "lf_glow", float(lp[0]), float(lp[1]))
			if lgl != null:
				lgl.modulate = Color(1.0, 0.82, 0.5, 0.26)
				lgl.scale = Vector2(0.8, 0.8)
	if area_id == "maren_cottage":
		var mg2 := _add_sprite(fx_layer, "lf_glow", 556, 138)
		if mg2 != null:
			mg2.modulate = Color(1.0, 0.78, 0.46, 0.36)
			mg2.scale = Vector2(1.5, 1.0)
		var ml2 := _add_sprite(fx_layer, "lf_glow", 490, 136)
		if ml2 != null:
			ml2.modulate = Color(1.0, 0.86, 0.56, 0.3)
			ml2.scale = Vector2(0.8, 0.8)
		for lp in [[430, 56], [352, 50]]:
			var lgl2 := _add_sprite(fx_layer, "lf_glow", float(lp[0]), float(lp[1]))
			if lgl2 != null:
				lgl2.modulate = Color(1.0, 0.84, 0.52, 0.22)
				lgl2.scale = Vector2(0.7, 0.7)
	if area_id == "tobin_shop":
		var sg2 := _add_sprite(fx_layer, "lf_glow", 280, 108)
		if sg2 != null:
			sg2.modulate = Color(1.0, 0.85, 0.55, 0.28)
			sg2.scale = Vector2(1.6, 0.8)
		for lp in [[352, 50], [440, 50]]:
			var lgl3 := _add_sprite(fx_layer, "lf_glow", float(lp[0]), float(lp[1]))
			if lgl3 != null:
				lgl3.modulate = Color(1.0, 0.86, 0.54, 0.24)
				lgl3.scale = Vector2(0.75, 0.75)
	# stage 16 mark (training post inspection)
	if area_id == "yard":
		pois.append({"kind": "sign", "x": 120.0, "y": 188.0, "title": "Training Yard", "lines": ["Hask's training posts are patched and re-patched.", "The straw still smells of last season's harvest."], "label": "Inspect the training post"})
	# door labels and interactable house entrances
	for d: Dictionary in area.get("doors", []):
		var ok: bool = (not d.has("req")) or Data.cond_met(d["req"])
		var dx := float(d["x"])
		var dy := float(d["y"])
		if _is_interior_exit(d):
			dy = _interior_exit_y()
		var lx := dx + 34.0 if dx < 20.0 else (dx - 34.0 if dx > area_w - 20.0 else dx)
		var ly := dy - 30.0 if d.has("door_tex") else (dy - 14.0 if dy > area_h - 20.0 else (dy + 14.0 if dy < 20.0 else dy))
		if d.has("label_y"):
			ly = float(d["label_y"])
		if d.has("label_x"):
			lx = float(d["label_x"])
		if _is_interior_exit(d):
			lx = dx - 88.0
			ly = dy + 2.0
		_label(deco_layer, lx, ly, ("X " if not ok else "> ") + str(d["label"]), 8, Color(1.0, 0.85, 0.85) if not ok else Color(1.0, 0.96, 0.8))
		if area_id == "village" and Data.areas.get(str(d["to"]), {}).has("walls"):
			pois.append({"kind": "door", "door": d, "x": dx, "y": dy + 6.0, "label": "Enter " + str(d["label"])})
			# a soft warm glow marks the single main entrance on each house front
			var eg := _add_sprite(fx_layer, "lf_glow", dx, float(d["y"]) - 10.0)
			if eg != null:
				eg.modulate = Color(1.0, 0.82, 0.45, 0.22)
				eg.scale = Vector2(0.55, 0.45)

# ================================================================== Stage 46: Emberdeep gates and props
func _build_r3_dressing(fl: Dictionary) -> void:
	for pr in area.get("r3_props", []):
		var pid := str(pr["id"])
		var px := float(pr["x"])
		var py := float(pr["y"])
		if pid.begins_with("watch_"):
			var lit: bool = fl.get("ed_" + pid, false)
			var ws := _add_sorted_sprite("s16_brazier", px, py)
			r3_sprites[pid] = ws
			if ws != null and not lit:
				ws.modulate = Color(0.55, 0.56, 0.62, 0.95)
			if lit:
				var wgl := _add_sprite(fx_layer, "lf_glow", px, py - 10.0)
				if wgl != null:
					wgl.modulate = Color(1.0, 0.62, 0.28, 0.5)
					wgl.scale = Vector2(0.9, 0.9)
		elif pid.begins_with("siphon_"):
			var broken: bool = fl.get("ed_" + pid, false)
			var ss := _add_sorted_sprite("ed_siphon_broken" if broken else "ed_siphon", px, py)
			r3_sprites[pid] = ss
			_add_static_circle(px, py + 4.0, 10.0, {"kind": "r3prop", "key": "ed_siphon"})
			if not broken:
				var sgl := _add_sprite(fx_layer, "lf_glow", px, py - 12.0)
				if sgl != null:
					sgl.modulate = Color(0.62, 0.42, 1.0, 0.4)
					sgl.scale = Vector2(0.7, 0.9)
		elif pid.begins_with("pylon_"):
			var pel := _r3_el(pid)
			var ps := _add_sorted_sprite("ed_rune_pylon", px, py)
			r3_sprites[pid] = ps
			if ps != null:
				ps.modulate = Data.color_of(int(R3_ELEM_COL.get(pel, 0xffffff)), 0.4)
			_add_static_circle(px, py + 4.0, 11.0, {"kind": "r3prop", "key": "ed_rune_pylon"})
		elif pid == "scald_vent":
			var vopen: bool = fl.get("ed_scald_vent", false)
			var vs := _add_sorted_sprite("ed_scald_vent", px, py)
			r3_sprites[pid] = vs
			if vs != null and vopen:
				vs.modulate = Color(0.5, 0.72, 0.9, 0.7)
			if not vopen:
				_add_gate(px, 0.0, area_h, py, 120.0, "ed_scald")
		elif pid == "forgefire":
			var fg := _add_sorted_sprite("ed_forge", 440.0, 190.0)
			_add_static_rect(440.0, 190.0, 100.0, 56.0, {"kind": "r3prop", "key": "ed_forge"})
			var warm: bool = Data.quest_done("embers")
			var fgl := _add_sprite(fx_layer, "lf_glow", 440.0, 168.0)
			if fgl != null:
				fgl.modulate = Color(1.0, 0.62, 0.28, 0.5 if warm else 0.12)
				fgl.scale = Vector2(1.6, 0.9)
			if warm:
				_add_sprite(fx_layer, "s20_flame", 440.0, 170.0)
	# element gates: built only while their puzzle is unsolved
	if area_id == "emberfall_mine" and not fl.get("ed_vent_order", false):
		_add_gate(880.0, 0.0, area_h, 400.0, 120.0, "ed_vent_seal")
		_add_gate_sprite("ed_gate_seal", 880.0, 400.0, "ed_vent_seal")
	elif area_id == "slag_vault" and not fl.get("ed_tally_lock", false):
		_add_gate(600.0, 0.0, area_h, 400.0, 120.0, "ed_tally_lock")
		_add_gate_sprite("ed_gate_seal", 600.0, 400.0, "ed_tally_lock")

func _r3_el(pid: String) -> String:
	if pid.contains("water"):
		return "water"
	if pid.contains("earth"):
		return "earth"
	if pid.contains("wind"):
		return "wind"
	return ""

# A gate is a full-height wall across the shaft with one gap. Every piece carries
# its gate id so _open_gate can remove exactly that gate and nothing else.
func _add_gate(x: float, y_top: float, y_bot: float, gap_y: float, gap_h: float, gate: String) -> void:
	var top_h: float = max(0.0, gap_y - gap_h * 0.5 - y_top)
	var bot_h: float = max(0.0, y_bot - (gap_y + gap_h * 0.5))
	if top_h > 1.0:
		_add_static_rect(x, y_top + top_h * 0.5, 84.0, top_h, {"kind": "gate", "gate": gate})
	if bot_h > 1.0:
		_add_static_rect(x, gap_y + gap_h * 0.5 + bot_h * 0.5, 84.0, bot_h, {"kind": "gate", "gate": gate})
	_add_static_rect(x, gap_y, 84.0, gap_h, {"kind": "gate", "gate": gate, "gap": true})

func _add_gate_sprite(key: String, x: float, y: float, gate: String) -> void:
	var s := _add_sorted_sprite(key, x, y)
	if s == null:
		return
	if not gate_sprites.has(gate):
		gate_sprites[gate] = []
	gate_sprites[gate].append(s)

func _open_gate(gate: String) -> void:
	for i in range(solids.size() - 1, -1, -1):
		var rec: Dictionary = solids[i]
		if str(rec.get("gate", "")) != gate:
			continue
		var b = rec.get("body", null)
		if b != null and is_instance_valid(b):
			b.queue_free()
		solids.remove_at(i)
	if gate_sprites.has(gate):
		for s in gate_sprites[gate]:
			if s != null and is_instance_valid(s):
				s.queue_free()
		gate_sprites.erase(gate)

func _dim_pylons() -> void:
	for pid in R3_PYLONS.get(area_id, []):
		var sp = r3_sprites.get(pid, null)
		if sp != null and is_instance_valid(sp):
			sp.modulate = Data.color_of(int(R3_ELEM_COL.get(_r3_el(pid), 0xffffff)), 0.4)

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.world = self
	player.position = spawn
	ents.add_child(player)
	player.z_index = 0
	player.position = spawn
	queue_prompt()

func _spawn_foes_and_boss() -> void:
	for f in area.get("foes", []):
		spawn_enemy(str(f[1]), str(f[0]), float(f[2]), float(f[3]), 0, false)
	var fl: Dictionary = State.data["flags"]
	# Stage 42: Region 1 signature monsters and the Bramble Sentinel mini-boss.
	for f in area.get("r1_foes", []):
		spawn_enemy(str(f[1]), str(f[0]), float(f[2]), float(f[3]), 0, false)
	if area.has("miniboss"):
		var mb: Dictionary = area["miniboss"]
		if not fl.get(str(mb.get("flag", "bramble_down")), false):
			mini_boss = spawn_enemy(str(mb.get("el", "earth")), str(mb.get("type", "bramble_sentinel")), float(mb["x"]), float(mb["y"]), 0, false)
			if mini_boss != null and hud != null:
				hud.set_boss(mini_boss)
	if area.has("boss"):
		var flag_name := str(area.get("bossFlag", "boss1"))
		if not fl.get(flag_name, false):
			var btype := "ashenwarden" if flag_name == "boss2" else "gloomroot"
			var bel := "fire" if flag_name == "boss2" else "earth"
			# Stage 25: an area may name its own guardian (the Veil Magister at the Veil Gate)
			btype = str(area.get("bossType", btype))
			bel = str(area.get("bossEl", bel))
			boss = spawn_enemy(bel, btype, float(area["boss"][0]), float(area["boss"][1]), 0, false)

func spawn_enemy(elm: String, type: String, px = null, py = null, wave_n: int = 0, elite: bool = false):
	if elm == "":
		elm = str(Data.order[rng.randi() % 4])
	if type == "":
		type = str(Data.type_keys[rng.randi() % Data.type_keys.size()])
	var x := 0.0
	var y := 0.0
	if px == null or py == null:
		var tries := 0
		while tries < 60:
			tries += 1
			x = rng.randf_range(60.0, area_w - 60.0)
			y = rng.randf_range(60.0, area_h - 60.0)
			if _solid_hit(Vector2(x, y + 6.0), 8.0):
				continue
			if player == null or Vector2(x, y).distance_to(player.position) >= 200.0:
				break
	else:
		x = float(px)
		y = float(py)
		if _solid_hit(Vector2(x, y + 6.0), 8.0):
			# Stage 39: never spawn inside a solid object.
			var tries2 := 0
			while tries2 < 60:
				tries2 += 1
				x = rng.randf_range(60.0, area_w - 60.0)
				y = rng.randf_range(60.0, area_h - 60.0)
				if _solid_hit(Vector2(x, y + 6.0), 8.0):
					continue
				if Vector2(x, y).distance_to(Vector2(float(px), float(py))) < 40.0:
					continue
				break
	var e = ENEMY_SCRIPT.new()
	ents.add_child(e)
	e.setup(self, type, elm, x, y, wave_n, elite)
	enemies.append(e)
	return e

func start_wave() -> void:
	wave += 1
	wave_busy = false
	var n: int = min(3 + wave, 8)
	for i in n:
		var elm := str(Data.order[(i + wave) % 4])
		var tp := str(Data.type_keys[i]) if i < 4 else ""
		var is_elite: bool = wave >= 3 and rng.randf() < min(0.15 * (wave - 2), 0.5)
		spawn_enemy(elm, tp, null, null, wave, is_elite)
	if hud != null:
		hud.show_wave_banner("WAVE " + str(wave))

func remove_enemy(e) -> void:
	enemies.erase(e)
	if boss == e:
		boss = null
	if mini_boss == e:
		mini_boss = null
	if is_instance_valid(e):
		if e.get_parent() != null:
			e.get_parent().remove_child(e)
		e.queue_free()

# ================================================================== helpers used by entities
func toast(msg: String) -> void:
	if hud != null:
		hud.toast(msg)

func popup(x: float, y: float, text: String, color: String, size: int = 14) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(color))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.position = Vector2(x - 80, y - 10)
	l.size = Vector2(160, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fx_layer.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", y - 38.0, 0.65)
	tw.tween_property(l, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(l.queue_free)

func sparks(x: float, y: float, color_hex: int, n: int, speed: float) -> void:
	var t := Data.tex("spark")
	if t == null:
		return
	var count := mini(n, 8)
	for i in count:
		var s := Sprite2D.new()
		s.texture = t
		s.position = Vector2(x, y)
		s.modulate = Data.color_of(color_hex)
		s.z_index = 5
		fx_layer.add_child(s)
		var a := randf() * TAU
		var d := speed * (0.5 + randf() * 0.7)
		var tw := s.create_tween()
		tw.set_parallel(true)
		tw.tween_property(s, "position", Vector2(x + cos(a) * d, y + sin(a) * d), 0.28)
		tw.tween_property(s, "modulate:a", 0.0, 0.28)
		tw.tween_property(s, "scale", Vector2(0.2, 0.2), 0.28)
		tw.chain().tween_callback(s.queue_free)

func ring_fx(x: float, y: float, color_hex: int, radius: int, fill: bool = false) -> void:
	var t := Data.tex("fx_ring_soft")
	if t == null:
		return
	var s := Sprite2D.new()
	s.texture = t
	s.position = Vector2(x, y)
	s.modulate = Data.color_of(color_hex, 1.0 if fill else 0.8)
	var sc: float = clamp(float(radius) / 52.0, 0.15, 4.0)
	s.scale = Vector2(sc * 0.25, sc * 0.25)
	fx_layer.add_child(s)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(sc, sc), 0.38)
	tw.tween_property(s, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(s.queue_free)

func shake(ms: float, amt: float) -> void:
	shake_until = max(shake_until, now_ms + ms)
	shake_amp = max(shake_amp, amt)
	shake_dur = max(80.0, ms)

var shake_until := 0.0
var shake_amp := 0.0
var shake_dur := 100.0

func flash(col: Color, strength: float = 0.25) -> void:
	if hud != null:
		hud.flash(col, strength)

func boss_cast(e, label: String, color: String) -> void:
	if hud != null:
		hud.show_cast(e.position, label, color)

func boss_spawned(e) -> void:
	if hud != null:
		hud.set_boss(e)

func element_switch_fx(elm: String) -> void:
	# Stage 40: restore the detailing magic circle under Ayla. One live circle
	# is kept; a repeated switch retargets and cross-fades it, so circles never
	# overlap or stick, and the old pop / ring / sigil flash are now part of the
	# circle's appear -> activate -> fade timeline.
	if player == null or fx_layer == null:
		return
	if magic_circle != null and is_instance_valid(magic_circle) and magic_circle.is_alive():
		magic_circle.retarget(elm)
		return
	var c = MAGIC_CIRCLE_SCRIPT.new()
	c.setup(self, player, elm)
	magic_circle = c
	fx_layer.add_child(c)

# ------------------------------------------------------------------ combat FX engine
func _fx_out_cubic(v: float) -> float:
	return 1.0 - pow(1.0 - v, 3.0)

func _lerp_hex(a: int, b: int, t: float) -> int:
	var out := 0
	for sh in [16, 8, 0]:
		var x: float = float((a >> sh) & 255)
		var y: float = float((b >> sh) & 255)
		out |= (int(round(x + (y - x) * t)) & 255) << sh
	return out

func _fx_add_material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

# Stage 40 depth modes for combat FX (so attacks sort with the characters):
#   ""        -> depth relative to fx_layer (legacy behaviour)
#   "ground"  -> absolute z 499, on the floor below every y-sorted character
#   "player"  -> absolute z = Ayla's z + dz (in front of her, or behind for dz < 0)
func _fx_z_for(mode: String, depth: int, dz: int) -> int:
	if mode == "ground":
		return int(round(FX_KIT.GROUND_ABS_Z)) - int(fx_layer.z_index)
	if mode == "player":
		var pz: int = player.z_index if player != null else 500
		return pz + dz - int(fx_layer.z_index)
	return depth

# World position an FX entry follows. "h" = the weapon grip in Ayla's hand,
# "c" = Ayla's centre, "f" = her ground spot (+16.6 px, like the reference).
func _fx_follow(q: Dictionary) -> Vector2:
	var fol := str(q.get("fol", ""))
	var ox := float(q.get("ox", 0.0))
	var oy := float(q.get("oy", 0.0))
	if player != null and fol == "h":
		return player.grip_point() + Vector2(ox, oy)
	if player != null and fol == "c":
		return player.position + Vector2(ox, oy)
	if player != null and fol == "f":
		return Vector2(player.position.x + ox, player.position.y + 16.6 + oy)
	return Vector2(float(q.get("x", 0.0)) + ox, float(q.get("y", 0.0)) + oy)

# One animated sprite (reference fxAnim). Returns the root Node2D (pivot), whose
# first child is the sprite. Options: tex, tint, add, depth, fol, x, y, ox, oy,
# rot0, rot1, sx0, sx1, sy0, sy1, sq, a, dur, delay, fin, fp, ogx, ogy, flip_y, fade.
func fx_anim(o: Dictionary) -> Node2D:
	var tex: Texture2D = Data.tex(str(o.get("tex", "")))
	if tex == null:
		return null
	var node := Node2D.new()
	node.z_index = int(o.get("depth", 0))
	fx_layer.add_child(node)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.offset = Vector2(-float(o.get("ogx", 0.5)) * float(tex.get_width()), -float(o.get("ogy", 0.5)) * float(tex.get_height()))
	if bool(o.get("add", false)):
		sp.material = _fx_add_material()
	node.add_child(sp)
	var q := o.duplicate()
	q["node"] = node
	q["sprite"] = sp
	q["flip"] = -1.0 if bool(o.get("flip_y", false)) else 1.0
	q["t0"] = now_ms + float(o.get("delay", 0.0))
	q["dur"] = max(1.0, float(o.get("dur", 200.0)))
	q["rot0"] = float(o.get("rot0", 0.0))
	q["rot1"] = float(o.get("rot1", q["rot0"]))
	q["sx0"] = float(o.get("sx0", 1.0))
	q["sx1"] = float(o.get("sx1", q["sx0"]))
	q["sy0"] = float(o.get("sy0", q["sx0"]))
	q["sy1"] = float(o.get("sy1", q["sy0"]))
	q["sq"] = float(o.get("sq", 1.0))
	q["a"] = float(o.get("a", 1.0))
	q["fin"] = max(0.0001, float(o.get("fin", 0.1)))
	q["fp"] = float(o.get("fp", 1.0))
	q["fade"] = bool(o.get("fade", true))
	q["z_mode"] = str(o.get("z_mode", ""))
	q["dz"] = int(o.get("dz", 0))
	q["tint_c"] = Data.color_of(int(o.get("tint", 0xffffff)), float(q["a"]))
	_fx_anims.append(q)
	var delayed: bool = float(o.get("delay", 0.0)) > 0.0
	if delayed:
		# never leave a waiting layer at the world origin or at a zero rotation
		node.position = _fx_follow(q)
		node.rotation = float(q["rot0"])
		sp.scale = Vector2(float(q["sx0"]), float(q["sy0"]) * float(q["sq"]) * float(q["flip"]))
	_pose_fx_anim(q, 0.0, not delayed)
	return node

func _pose_fx_anim(q: Dictionary, k: float, visible_now: bool = true) -> void:
	var node: Node2D = q["node"]
	var sp: Sprite2D = q["sprite"]
	if not is_instance_valid(node) or not is_instance_valid(sp):
		return
	node.z_index = _fx_z_for(str(q.get("z_mode", "")), int(q.get("depth", 0)), int(q.get("dz", 0)))
	node.visible = visible_now
	if not visible_now:
		return
	node.position = _fx_follow(q)
	var e := _fx_out_cubic(k)
	node.rotation = lerp(float(q["rot0"]), float(q["rot1"]), e)
	var sx: float = lerp(float(q["sx0"]), float(q["sx1"]), e)
	var sy: float = lerp(float(q["sy0"]), float(q["sy1"]), e) * float(q["sq"]) * float(q["flip"])
	sp.scale = Vector2(sx, sy)
	var col: Color = q["tint_c"]
	if bool(q["fade"]):
		col.a = float(q["a"]) * clampf(k / float(q["fin"]), 0.0, 1.0) * pow(1.0 - k, float(q["fp"]))
	sp.modulate = col

# One particle (reference fxPart): free world-space with drag/gravity, or "fol" to
# rise from Ayla's ground spot.
func fx_part(o: Dictionary) -> void:
	var key := str(o.get("tex", "emb_dot"))
	var tex: Texture2D = Data.tex(key)
	if tex == null:
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.z_index = int(o.get("dep", 0))
	if bool(o.get("add", true)):
		sp.material = _fx_add_material()
	fx_layer.add_child(sp)
	var q := {
		"node": sp, "tsz": float(EMB_TSZ.get(key, 32.0)), "age": 0.0,
		"life": max(1.0, float(o.get("life", 300.0))), "fol": str(o.get("fol", "")),
		"x": float(o.get("x", 0.0)), "y": float(o.get("y", 0.0)),
		"vx": float(o.get("vx", 0.0)), "vy": float(o.get("vy", 0.0)),
		"ay": float(o.get("ay", 0.0)), "drag": float(o.get("drag", 0.0)),
		"ox": float(o.get("ox", 0.0)), "oy": float(o.get("oy", 0.0)), "h": float(o.get("h", 0.0)),
		"wob": float(o.get("wob", 0.0)), "wf": float(o.get("wf", 0.0)), "ph": randf() * TAU,
		"rot": float(o.get("rot", 0.0)), "vr": float(o.get("vr", 0.0)), "ao": o.get("ao", null),
		"a0": float(o.get("a0", 1.0)), "fl": int(o.get("fl", 0)),
		"sz0": float(o.get("sz0", 6.0)), "sz1": float(o.get("sz1", 1.0)),
		"col": Data.color_of(int(o.get("col", 0xffffff)), 1.0),
		"dep": int(o.get("dep", 0)), "z_mode": str(o.get("z_mode", "")), "dz": int(o.get("dz", 0)),
	}
	_fx_parts.append(q)
	_update_fx_part(q, 0.0)

func _update_fx_part(q: Dictionary, dms: float) -> void:
	var sp: Sprite2D = q["node"]
	if not is_instance_valid(sp):
		return
	var dt := dms / 1000.0
	q["age"] = float(q["age"]) + dms
	var k: float = float(q["age"]) / float(q["life"])
	if k >= 1.0:
		sp.queue_free()
		return
	var x := 0.0
	var y := 0.0
	if str(q["fol"]) != "" and player != null:
		q["vy"] = float(q["vy"]) - float(q["vy"]) * float(q["drag"]) * dt
		q["h"] = float(q["h"]) + float(q["vy"]) * dt
		x = player.position.x + float(q["ox"]) + sin(float(q["ph"]) + float(q["age"]) * 0.001 * float(q["wf"])) * float(q["wob"])
		y = player.position.y + 16.6 + float(q["oy"]) - float(q["h"])
	else:
		q["vx"] = float(q["vx"]) - float(q["vx"]) * float(q["drag"]) * dt
		q["vy"] = float(q["vy"]) - float(q["vy"]) * float(q["drag"]) * dt
		q["vy"] = float(q["vy"]) + float(q["ay"]) * dt
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		x = float(q["x"])
		y = float(q["y"])
		if q["ao"] != null:
			q["rot"] = atan2(float(q["vy"]), float(q["vx"])) + float(q["ao"])
	q["rot"] = float(q["rot"]) + float(q["vr"]) * dt
	var al: float = float(q["a0"]) * min(1.0, k / 0.12) * (1.0 - (k - 0.45) / 0.55 if k > 0.45 else 1.0)
	if int(q["fl"]) != 0:
		al *= 0.65 + 0.35 * sin(float(q["age"]) * 0.05 + float(q["ph"]) * 3.0)
	var sz: float = float(q["sz0"]) + (float(q["sz1"]) - float(q["sz0"])) * k
	var col: Color = q["col"]
	col.a = max(0.0, al)
	sp.position = Vector2(x, y)
	sp.rotation = float(q["rot"])
	sp.scale = Vector2(sz, sz) / float(q["tsz"])
	sp.modulate = col
	sp.z_index = _fx_z_for(str(q["z_mode"]), int(q["dep"]), int(q["dz"]))

# Elemental slash sweep (reference slashFx): layered crescents centred on the weapon
# grip, sweeping along the facing direction, plus per-element particles on the arc.
func slash_fx(elm: String, f: float, rng: float, big: bool, dir: int) -> void:
	if player == null or not Data.el.has(elm):
		return
	var E: Dictionary = Data.el[elm]
	var P: Dictionary = EMB_FX.get(elm, {"acc": int(E["col"])})
	var s: float = rng / 124.0
	var bright: int = _lerp_hex(int(E["col"]), 0xffffff, 0.4)
	# Stage 40 layering: the slash sorts with the characters, in front of Ayla
	# except when she swings upward (the arc then passes behind her).
	var z_dz: int = -1 if Data.dir_name(f) == "up" else 1
	var base := {"tag": "slash", "fol": "h", "depth": 0, "z_mode": "player", "dz": z_dz, "dur": 150.0 if elm == "wind" else 190.0, "rot0": f - dir * 0.4, "rot1": f + dir * 0.3, "flip_y": dir < 0, "ogx": 0.0, "ogy": 0.5, "fin": 0.12, "fp": 1.4}
	if elm == "wind":
		# fine, fast, double-edged cut
		_slash_layer(base, {"tex": "fx_slash_thin", "tint": int(P["acc"]), "add": true, "sx0": s * 0.9, "sx1": s * 1.05, "a": 0.95})
		_slash_layer(base, {"tex": "fx_slash_thin", "tint": int(E["col"]), "add": true, "sx0": s * 0.8, "sx1": s * 0.95, "a": 0.8, "delay": 14.0})
		_slash_layer(base, {"tex": "fx_slash_thin", "tint": int(E["col"]), "add": true, "sx0": s * 0.9, "sx1": s * 1.05, "a": 0.5, "delay": 34.0})
	else:
		_slash_layer(base, {"tex": "fx_slash", "tint": int(E["col"]), "add": true, "sx0": s, "sx1": s * 1.12, "a": 0.8 if big else 0.55}) # soft glow
		_slash_layer(base, {"tex": "fx_slash", "tint": bright, "sx0": s * 0.88, "sx1": s * 1.04, "a": 0.92}) # bright body
		_slash_layer(base, {"tex": "fx_slash", "tint": int(E["col"]), "sx0": s * 0.88, "sx1": s * 1.04, "a": 0.38, "delay": 24.0}) # afterimages
		_slash_layer(base, {"tex": "fx_slash", "tint": int(E["col"]), "sx0": s * 0.88, "sx1": s * 1.04, "a": 0.2, "delay": 48.0})
		if elm == "water":
			_slash_layer(base, {"tex": "fx_slash_thin", "tint": 0xffffff, "add": true, "sx0": s * 0.93, "sx1": s * 1.06, "a": 0.9, "delay": 6.0}) # white foam edge
		if elm == "earth":
			_slash_layer(base, {"tex": "fx_slash", "tint": _lerp_hex(int(E["col"]), 0x000000, 0.35), "sx0": s * 0.72, "sx1": s * 0.9, "a": 0.5, "delay": 10.0}) # heavy inner echo
		if big:
			_slash_layer(base, {"tex": "fx_slash", "tint": bright, "add": true, "sx0": s * 1.12, "sx1": s * 1.28, "a": 0.4, "delay": 16.0}) # finisher flare
	# element particles on the arc around the weapon grip
	var gp: Vector2 = player.grip_point()
	var n: float = 1.6 if big else 1.0
	if elm == "fire":
		for i in int(round(6.0 * n)):
			var q := _arc_pt(gp, f, dir, rng, randf(), 0.9 + 0.1 * randf())
			var th: float = q[2]
			var tg: float = th + dir * PI * 0.5
			var sp: float = 40.0 + randf() * 60.0
			fx_part({"tex": "emb_star" if randf() < 0.35 else "emb_dot", "x": q[0], "y": q[1], "vx": cos(tg) * sp + cos(th) * 20.0, "vy": sin(tg) * sp + sin(th) * 20.0 - 18.0, "drag": 2.2, "life": 380.0 + randf() * 260.0, "sz0": 7.0 + randf() * 3.0, "sz1": 1.5, "col": _lerp_hex(int(E["col"]), int(P["acc"]), randf()), "a0": 0.95, "fl": 1, "dep": 5, "z_mode": "player", "dz": z_dz})
	elif elm == "water":
		for i in int(round(5.0 * n)):
			var q := _arc_pt(gp, f, dir, rng, randf(), 0.9 + 0.1 * randf())
			var th: float = q[2]
			var sp: float = 60.0 + randf() * 50.0
			var bub: bool = randf() < 0.3
			fx_part({"tex": "emb_bubble" if bub else "emb_dot", "add": not bub, "x": q[0], "y": q[1], "vx": cos(th) * sp, "vy": sin(th) * sp, "drag": 2.5, "life": 320.0 + randf() * 160.0, "sz0": 8.0 if bub else 6.0, "sz1": 9.0 if bub else 2.0, "col": _lerp_hex(int(E["col"]), int(P["acc"]), 0.6), "a0": 0.9, "dep": 5, "z_mode": "player", "dz": z_dz})
	elif elm == "earth":
		for i in 4:
			var q := _arc_pt(gp, f, dir, rng, 0.6 + 0.4 * randf(), 0.85 + 0.15 * randf())
			var th: float = q[2]
			fx_part({"tex": "emb_dot", "add": false, "x": q[0], "y": q[1], "vx": cos(th) * (20.0 + randf() * 20.0), "vy": sin(th) * (20.0 + randf() * 20.0), "drag": 2.0, "life": 420.0 + randf() * 180.0, "sz0": 8.0, "sz1": 18.0, "col": _lerp_hex(int(E["col"]), 0xffffff, 0.1), "a0": 0.45, "dep": 4, "z_mode": "player", "dz": z_dz})
		for i in int(round(3.0 * n)):
			var q := _arc_pt(gp, f, dir, rng, 0.6 + 0.4 * randf(), 0.9 + 0.1 * randf())
			var th: float = q[2]
			var sp: float = 80.0 + randf() * 40.0
			fx_part({"tex": "emb_diamond", "add": false, "x": q[0], "y": q[1], "vx": cos(th) * sp, "vy": sin(th) * sp, "drag": 3.0, "vr": (randf() - 0.5) * 10.0, "life": 300.0 + randf() * 150.0, "sz0": 7.0, "sz1": 4.0, "col": _lerp_hex(int(E["col"]), 0x3a2a14, randf() * 0.6), "a0": 1.0, "dep": 5, "z_mode": "player", "dz": z_dz})
	else:
		# wind: streaks shoot along the swing direction
		for i in int(round(4.0 * n)):
			var q := _arc_pt(gp, f, dir, rng, randf(), 0.7 + 0.3 * randf())
			var sp: float = 110.0 + randf() * 80.0
			fx_part({"tex": "emb_streak", "x": q[0], "y": q[1], "vx": cos(f) * sp, "vy": sin(f) * sp, "drag": 3.0, "ao": 0.0, "life": 220.0 + randf() * 100.0, "sz0": 26.0, "sz1": 40.0, "col": int(P["acc"]) if randf() < 0.5 else int(E["col"]), "a0": 0.8, "dep": 5, "z_mode": "player", "dz": z_dz})

func _slash_layer(base: Dictionary, o: Dictionary) -> void:
	var q := base.duplicate()
	for k in o.keys():
		q[k] = o[k]
	fx_anim(q)

func _arc_pt(origin: Vector2, f: float, dir: int, rng: float, u: float, rf: float) -> Array:
	var th: float = f + dir * (-0.5 + 1.3 * u)
	return [origin.x + cos(th) * rng * rf, origin.y + sin(th) * rng * rf, th]

# Weapon swing trail (reference attack drawing): the weapon silhouette tinted with the
# emblem colour sweeps through the swing, pivoting on the weapon grip.
func swing_fx(elm: String, f: float, big: bool, dir: int) -> void:
	if player == null or not Data.el.has(elm):
		return
	var wk: String = player.weapon_kind()
	if wk == "sword":
		# Stage 40: no detached sword silhouette any more. The baked sword gets a
		# short crescent of light that follows the real blade angle frame by frame
		# (see SwordTrail.gd).
		var tr = SWORD_TRAIL_SCRIPT.new()
		tr.setup(self, player, elm, big, dir)
		fx_layer.add_child(tr)
		sword_trails.append(tr)
		return
	# spear / scythe: faint weapon silhouette sweep, pivoting on the weapon grip.
	# It is drawn in the character layer (in front of Ayla unless she faces up).
	var held: bool = true
	var key := "sword"
	var ogx := 0.1
	var ogy := 0.5
	var art: Dictionary = PLAYER_SCRIPT.WEAPON_ART.get(wk, {})
	key = str(art.get("key", "wp_" + wk))
	var tex: Texture2D = Data.tex(key)
	if tex != null:
		var grip: Vector2 = art.get("grip", Vector2(tex.get_width() * 0.33, tex.get_height() * 0.5))
		ogx = grip.x / float(tex.get_width())
		ogy = grip.y / float(tex.get_height())
	var sc: float = (1.4 if big else 1.0) * 0.8
	var z_dz: int = -1 if Data.dir_name(f) == "up" else 1
	fx_anim({"tag": "swing", "tex": key, "tint": int(Data.el[elm]["col"]), "a": 0.45, "fol": "h", "depth": 0, "z_mode": "player", "dz": z_dz, "dur": 90.0 if elm == "wind" else 130.0, "rot0": f - 0.95 * dir, "rot1": f + 0.95 * dir, "ogx": ogx, "ogy": ogy, "sx0": sc, "sx1": sc, "sy0": sc, "sy1": sc, "fin": 0.0001, "fp": 1.0, "fade": false})

# Small elemental hit burst (reference elemImpact), kept below the damage numbers.
func elem_impact(x: float, y: float, elm: String, power: float = 1.0, ang: float = 0.0) -> void:
	if not Data.el.has(elm):
		elm = "fire"
	var E: Dictionary = Data.el[elm]
	var col := int(E["col"])
	var strong: bool = power > 1.1
	fx_anim({"tag": "impact", "tex": "fx_ring_soft", "tint": col, "add": elm != "earth", "depth": 8, "z_mode": "player", "dz": 3, "x": x, "y": y - 6.0, "sx0": 0.07, "sx1": 0.24 if elm == "earth" else 0.2, "a": 0.55 if elm == "earth" else 0.65, "dur": 170.0, "fin": 0.14, "fp": 1.4})
	if strong:
		# Strong hits get one extra white core flash for weight.
		fx_anim({"tag": "impact", "tex": "fx_ring_soft", "tint": 0xffffff, "add": true, "depth": 9, "z_mode": "player", "dz": 3, "x": x, "y": y - 6.0, "sx0": 0.05, "sx1": 0.16, "a": 0.42, "dur": 120.0, "fin": 0.4, "fp": 1.4})
	match elm:
		"fire":
			for i in 4 + (2 if strong else 0):
				var a: float = ang + (randf() - 0.5) * 2.4
				var v: float = 34.0 + randf() * 34.0
				fx_part({"tex": "emb_star" if i < 1 else "emb_dot", "x": x + cos(a) * 4.0, "y": y - 6.0 + sin(a) * 4.0, "vx": cos(a) * v, "vy": sin(a) * v - 22.0, "drag": 2.3, "life": 240.0 + randf() * 140.0, "sz0": 11.0 if i < 1 else 6.5, "sz1": 1.2, "col": 0xffb347 if i % 2 == 1 else 0xff6a2a, "a0": 0.9, "fl": 1, "dep": 7, "z_mode": "player", "dz": 3})
		"water":
			for i in 4 + (1 if strong else 0):
				var a: float = ang + (randf() - 0.5) * 2.2
				var v: float = 30.0 + randf() * 32.0
				if i < 2:
					fx_part({"tex": "emb_bubble", "add": false, "x": x + cos(a) * 4.0, "y": y - 6.0 + sin(a) * 4.0, "vx": cos(a) * v * 0.5, "vy": sin(a) * v * 0.5 - 18.0, "drag": 1.6, "life": 300.0 + randf() * 120.0, "sz0": 5.0, "sz1": 7.5, "col": 0xbfeaff, "a0": 0.8, "dep": 7, "z_mode": "player", "dz": 3})
				else:
					fx_part({"tex": "emb_dot", "x": x + cos(a) * 4.0, "y": y - 6.0 + sin(a) * 4.0, "vx": cos(a) * v, "vy": sin(a) * v, "drag": 2.5, "life": 220.0 + randf() * 110.0, "sz0": 6.0, "sz1": 1.5, "col": 0x8fe0ff if i % 2 == 1 else 0x4aa8ff, "a0": 0.9, "dep": 7, "z_mode": "player", "dz": 3})
		"earth":
			for i in 4 + (2 if strong else 0):
				var a: float = ang + (randf() - 0.5) * 2.6
				var v: float = 44.0 + randf() * 34.0
				if i < 2:
					fx_part({"tex": "emb_dot", "add": false, "x": x + cos(a) * 4.0, "y": y + sin(a) * 2.0, "vx": cos(a) * 16.0, "vy": sin(a) * 10.0 - 8.0, "drag": 2.2, "life": 300.0 + randf() * 110.0, "sz0": 8.0, "sz1": 16.0, "col": 0xb8a37a, "a0": 0.42, "dep": 6, "z_mode": "player", "dz": 3})
				else:
					fx_part({"tex": "emb_diamond", "add": false, "x": x, "y": y - 6.0, "vx": cos(a) * v, "vy": sin(a) * v - 26.0, "ay": 300.0, "drag": 0.8, "vr": (randf() - 0.5) * 10.0, "life": 280.0 + randf() * 130.0, "sz0": 5.5, "sz1": 3.0, "col": 0xa08a5e if i % 2 == 1 else 0x6f5d3d, "a0": 1.0, "dep": 7, "z_mode": "player", "dz": 3})
		_:
			for i in 3 + (1 if strong else 0):
				var a: float = ang + (1.0 if i % 2 == 1 else -1.0) * (0.5 + randf() * 0.25) + (randf() - 0.5) * 0.2
				var v: float = 70.0 + randf() * 36.0
				fx_part({"tex": "emb_streak", "x": x, "y": y - 6.0, "vx": cos(a) * v, "vy": sin(a) * v, "drag": 3.4, "ao": 0.0, "life": 160.0 + randf() * 80.0, "sz0": 15.0, "sz1": 25.0, "col": 0xeafff5 if i % 2 == 1 else 0x8fe8d0, "a0": 0.72, "dep": 7, "z_mode": "player", "dz": 3})
	# Stage 44: directional hit mark. A short bright crescent sweeps along the
	# blow on the contact point (in the character layer, just above the enemy), so
	# the strike direction reads clearly. It is small and short-lived, so it never
	# covers the fighter, the enemy outline or the damage numbers.
	fx_anim({"tag": "hitmark", "tex": "fx_slash_thin", "tint": _lerp_hex(col, 0xffffff, 0.5), "add": true,
		"depth": 9, "z_mode": "player", "dz": 4, "x": x, "y": y - 6.0, "ogx": 0.0, "ogy": 0.5,
		"rot0": ang - 0.55, "rot1": ang + 0.35, "sx0": 0.28 if strong else 0.2, "sx1": 0.46 if strong else 0.34,
		"a": 0.8 if strong else 0.6, "dur": 110.0, "fin": 0.18, "fp": 1.6})

func special_fx(elm: String, f: float) -> void:
	# Stage 40: every special attack is its own effect script, with its own
	# shape, timeline, particles and impact feedback.
	if player == null or not Data.el.has(elm) or fx_layer == null:
		return
	var script = null
	match elm:
		"fire": script = INFERNO_FX_SCRIPT
		"water": script = TIDAL_FX_SCRIPT
		"earth": script = STONE_GUARD_FX_SCRIPT
		"wind": script = GALE_DASH_FX_SCRIPT
	if script == null:
		return
	var node = script.new()
	node.setup(self, player, f, elm)
	fx_layer.add_child(node)
	special_fx_nodes.append(node)

func _forget_special_fx(node) -> void:
	special_fx_nodes.erase(node)

func _forget_sword_trail(node) -> void:
	sword_trails.erase(node)

func spawn_afterimage(pos: Vector2, texture: Texture2D, color_hex: int, alpha: float) -> void:
	if texture == null:
		return
	var s := Sprite2D.new()
	s.texture = texture
	s.position = pos
	s.scale = Vector2(0.25, 0.25)
	s.modulate = Data.color_of(color_hex, alpha)
	fx_layer.add_child(s)
	# Stage 40: afterimages sort with the characters, just behind Ayla
	var pz: int = player.z_index if player != null else 500
	s.z_index = pz - 1 - int(fx_layer.z_index)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(s.queue_free)

func enemy_near(pos: Vector2, extra: float) -> bool:
	for e: Node in enemies:
		if is_instance_valid(e) and not e.dying and pos.distance_to(e.position) < e.r + extra:
			return true
	return false

func shot_near(pos: Vector2, radius: float) -> bool:
	for s: Dictionary in shots:
		if pos.distance_to(Vector2(s["x"], s["y"])) < radius:
			return true
	return false

func surge_stun(pos: Vector2, radius: float, until_ms: float) -> void:
	for e: Node in enemies:
		if not is_instance_valid(e) or e.dying:
			continue
		if pos.distance_to(e.position) >= radius:
			continue
		if e.type == "gloomroot" and e.state in ["burrow", "emerge", "phase"]:
			continue
		e.stun = max(e.stun, until_ms)
		if e.type == "gloomroot":
			e.core_open = true
		if not e.boss:
			e.velocity = Vector2.ZERO
		if e.burn_until > now_ms:
			e.burn_until += 350.0

func player_attack_hit(pos: Vector2, face: float, rng: float, dmg: float, big: bool, elm: String) -> void:
	for e: Node in enemies.duplicate():
		if not is_instance_valid(e) or e.dying:
			continue
		var d: float = pos.distance_to(e.position) - float(e.r)
		var a: float = (e.position - pos).angle()
		if d < rng and abs(wrapf(a - face, -PI, PI)) < 1.0 + e.r / 40.0:
			e.take_hit(a, dmg, big, elm, {})
	for s: Dictionary in shots.duplicate():
		var sp := Vector2(s["x"], s["y"])
		if pos.distance_to(sp) < rng and abs(wrapf((sp - pos).angle() - face, -PI, PI)) < 1.0:
			end_shot(s, "cut")

func player_area_hit(x: float, y: float, radius: float, dmg: float, elm: String, kb: float, big: bool) -> void:
	for e: Node in enemies.duplicate():
		if not is_instance_valid(e) or e.dying:
			continue
		var a: float = (e.position - Vector2(x, y)).angle()
		if Vector2(x, y).distance_to(e.position) - e.r < radius:
			e.take_hit(a, dmg, big, elm, {"kb": kb})

func player_cone_hit(pos: Vector2, face: float, rng: float, half: float, dmg: float, elm: String, kb: float, slow: float) -> void:
	for e: Node in enemies.duplicate():
		if not is_instance_valid(e) or e.dying:
			continue
		var dv: Vector2 = e.position - pos
		var a := dv.angle()
		if dv.length() - e.r < rng and abs(wrapf(a - face, -PI, PI)) < half:
			e.take_hit(a, dmg, false, elm, {"kb": kb, "slow": slow})

func gale_hit(p, gale_id: int, radius: float, dmg: float, t: float) -> void:
	for e: Node in enemies.duplicate():
		if is_instance_valid(e) and not e.dying and e.gale_id != gale_id and p.position.distance_to(e.position) < radius:
			e.gale_id = gale_id
			e.take_hit((e.position - p.position).angle(), dmg, false, "wind", {"kb": 280.0})
			# Stage 40: Gale Dash impact feedback where the dash clips an enemy
			gale_impact_fx(e.position.x, e.position.y - 6.0, e.z_index + 1)

# Small wind impact burst (ring + four radial streaks) on enemies hit by Gale Dash.
func gale_impact_fx(x: float, y: float, abs_z: int) -> void:
	if fx_layer == null:
		return
	var ring_tex: Texture2D = Data.tex("fx_ring_soft")
	if ring_tex == null:
		return
	var rel: int = abs_z - int(fx_layer.z_index)
	var s := Sprite2D.new()
	s.texture = ring_tex
	s.position = Vector2(x, y)
	s.modulate = Data.color_of(0xe6ffff, 0.85)
	s.material = _fx_add_material()
	s.z_index = rel
	s.scale = Vector2(0.10, 0.10)
	fx_layer.add_child(s)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(0.42, 0.42), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(s.queue_free)
	var stex: Texture2D = Data.tex("emb_streak")
	if stex == null:
		return
	var base: float = randf() * TAU
	for i in 4:
		var a: float = base + float(i) * TAU / 4.0
		var st := Sprite2D.new()
		st.texture = stex
		st.position = Vector2(x, y)
		st.rotation = a
		st.scale = Vector2(0.34, 0.34)
		st.modulate = Data.color_of(0xe6ffff, 0.8)
		st.material = _fx_add_material()
		st.z_index = rel
		fx_layer.add_child(st)
		var tw2 := st.create_tween()
		tw2.set_parallel(true)
		tw2.tween_property(st, "position", Vector2(x, y) + Vector2(cos(a), sin(a)) * 24.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw2.tween_property(st, "modulate:a", 0.0, 0.2)
		tw2.chain().tween_callback(st.queue_free)

func hurt_player(p, from_pos, dmg: float) -> void:
	if p != null:
		p.hurt(dmg, from_pos)

# ================================================================== projectiles
func spawn_shot(x: float, y: float, ang: float, sp: float, life: float, dmg: float, elm: String, extra: Dictionary = {}) -> void:
	var key := "shot_fire_a"
	match elm:
		"water": key = "shot_water"
		"earth": key = "shot_earth"
		"wind": key = "shot_wind"
		"fire": key = "shot_fire_a" if rng.randf() < 0.5 else "shot_fire_b"
	var s := {"x": x, "y": y, "vx": cos(ang) * sp, "vy": sin(ang) * sp, "life": life, "dmg": dmg, "el": elm, "ang": ang, "boss": extra.get("boss", 0), "node": null}
	var t := Data.tex(key)
	var img := Sprite2D.new()
	if t != null:
		img.texture = t
		img.scale = Vector2(0.95, 0.95) if elm != "wind" else Vector2(0.85, 0.85)
	img.position = Vector2(x, y)
	img.rotation = ang
	shot_layer.add_child(img)
	s["node"] = img
	shots.append(s)
	ring_fx(x, y, int(Data.el[elm]["col"]), 10, false)

func end_shot(s: Dictionary, kind: String) -> void:
	shots.erase(s)
	if s.get("node") != null and is_instance_valid(s["node"]):
		s["node"].queue_free()
	sparks(float(s["x"]), float(s["y"]), int(Data.el[s["el"]]["col"]), 3, 16.0)

func _update_shots(delta_ms: float, t: float) -> void:
	var p = player
	for s: Dictionary in shots.duplicate():
		var dts := delta_ms / 1000.0
		s["x"] = float(s["x"]) + float(s["vx"]) * dts
		s["y"] = float(s["y"]) + float(s["vy"]) * dts
		s["life"] = float(s["life"]) - delta_ms
		if s.get("node") != null and is_instance_valid(s["node"]):
			s["node"].position = Vector2(float(s["x"]), float(s["y"]))
		var dead := float(s["life"]) <= 0.0
		if float(s["x"]) < -40.0 or float(s["x"]) > area_w + 40.0 or float(s["y"]) < -40.0 or float(s["y"]) > area_h + 40.0:
			dead = true
		if not dead and p != null and not p.dead:
			var dx: float = float(s["x"]) - p.position.x
			var dy: float = float(s["y"]) - p.position.y - 6.0
			if dx * dx + dy * dy < 170.0 and t > p.invul_until and t >= p.dodge_until:
				p.take_projectile(s)
				if not shots.has(s):
					continue
		if dead:
			end_shot(s, "expire")

# ================================================================== hazards
func add_hazard(o: Dictionary) -> void:
	var h := {"t0": now_ms, "tele": 640.0, "dmgDur": 170.0, "life": 620.0, "r": 34.0, "dmg": 14.0, "el": "earth", "hit": false, "kind": "root"}
	for k in o.keys():
		h[k] = o[k]
	hazards.append(h)

func clear_hazards(tag: String) -> void:
	var out: Array = []
	for h: Dictionary in hazards:
		if tag == "earth" and h.get("el", "") == "earth" and not h.has("wd"):
			continue
		if tag == "wd" and h.has("wd"):
			continue
		if tag == "bell" and h.has("bell"):
			continue
		if tag == "all":
			continue
		out.append(h)
	hazards = out

func _update_hazards(t: float) -> void:
	var p = player
	if p == null:
		return
	for i: int in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		var age := t - float(h["t0"])
		var tele := float(h["tele"])
		if age > tele + float(h["life"]):
			hazards.remove_at(i)
			continue
		if age >= tele and not h["hit"] and age < tele + float(h.get("dmgDur", 170.0)):
			if p.dead:
				continue
			var can: bool = t > p.invul_until and t >= p.dodge_until and not (t < p.jump_until and p.jump_lift > 8.0)
			if can and Vector2(float(h["x"]), float(h["y"])).distance_to(p.position) < float(h["r"]) + 5.0:
				h["hit"] = true
				p.hurt(float(h["dmg"]), Vector2(float(h["x"]), float(h["y"])))

# ================================================================== kills / boss rewards
func drop_item() -> void:
	var pool: Array = []
	for id in Data.items.keys():
		var it: Dictionary = Data.items[id]
		if it.get("drop", 0) == 1 and not State.data["inv"].get(id, 0):
			pool.append(id)
	if pool.is_empty():
		return
	var pick: String = pool[rng.randi() % pool.size()]
	State.give_item(pick)
	toast("Found: " + str(Data.items[pick]["n"]) + " (" + str(Data.rar[Data.items[pick]["r"]]["n"]) + ")")

func on_enemy_killed(e) -> void:
	# Stage 46: a siphon that dies with its Warden (after boss2 is set) gives no reward.
	if e.type == "order_siphon" and State.data["flags"].get("boss2", false):
		return
	var boss_kind: bool = e.boss
	if rng.randf() < (0.25 if e.elite else 0.05):
		drop_item()
	var gold_gain := 3
	var xp_gain := 6
	if e.type == "gloomroot":
		gold_gain = 100
		xp_gain = 90
	elif e.type == "ashenwarden":
		gold_gain = 180
		xp_gain = 140
	elif e.type == "veilwarden":
		gold_gain = 250
		xp_gain = 210
	elif e.type == "bramble_sentinel":
		gold_gain = 45
		xp_gain = 55
	elif e.type == "tidebound_sentinel":
		gold_gain = 60
		xp_gain = 80
	elif e.type == "drownedbell":
		gold_gain = 220
		xp_gain = 180
	elif e.type == "bell_jar":
		xp_gain = 8
	elif e.type == "drowned_echo":
		gold_gain = 4
		xp_gain = 10
	elif e.type == "bell_jelly":
		gold_gain = 4
		xp_gain = 9
	elif e.type == "slagwarden":
		gold_gain = 55
		xp_gain = 75
	elif e.type == "cinder_alpha":
		gold_gain = 50
		xp_gain = 70
	elif e.type == "coral_warden":
		gold_gain = 60
		xp_gain = 80
	elif e.type == "abyssal_gatekeeper":
		gold_gain = 70
		xp_gain = 90
	elif e.type == "hollow_treant":
		gold_gain = 60
		xp_gain = 80
	elif e.type == "emerald_sentinel":
		gold_gain = 70
		xp_gain = 90
	elif e.type == "verdant_warden":
		gold_gain = 200
		xp_gain = 220
	elif e.type in ["corrupted_forest_creature", "forest_spirit"]:
		gold_gain = 4
		xp_gain = 9
	elif e.type in ["ancient_root_guardian", "ruin_protector"]:
		gold_gain = 7
		xp_gain = 16
	elif e.type == "tideking":
		gold_gain = 200
		xp_gain = 220
	elif e.type == "order_siphon":
		gold_gain = 0
		xp_gain = 10
	elif e.type == "cinder_hound" or e.type == "ash_wisp":
		gold_gain = 4
		xp_gain = 9
	elif e.type == "magma_brute":
		gold_gain = 8
		xp_gain = 16
	elif e.type == "reef_dasher":
		gold_gain = 3
		xp_gain = 7
	elif e.type == "salt_brute":
		gold_gain = 7
		xp_gain = 16
	elif e.type == "thornling":
		gold_gain = 5
		xp_gain = 12
	elif e.type == "mossback":
		xp_gain = 9
	elif e.type == "gloom_moth":
		xp_gain = 8
	elif e.type == "brute":
		xp_gain = 14
	elif e.elite:
		gold_gain = 8
		xp_gain = 10
	State.data["kills"] = int(State.data["kills"]) + 1
	State.data["gold"] = int(State.data["gold"]) + gold_gain
	State.commit()
	_award_xp(xp_gain, e.position)
	var col := int(Data.el[e.elm]["col"])
	sparks(e.position.x, e.position.y, col, 34 if boss_kind else (24 if e.type == "brute" else 14), 45.0)
	Sfx.play("die")
	if boss_kind or e.type == "brute" or e.elite or e.type == "bramble_sentinel":
		shake(240.0 if boss_kind else (150.0 if e.type == "bramble_sentinel" else 120.0), 0.007 if boss_kind else 0.006)
	if e.type in ["gloomroot", "ashenwarden", "veilwarden", "drownedbell"]:
		boss_down(e.type)
	elif e.type in ["bramble_sentinel", "tidebound_sentinel", "slagwarden", "cinder_alpha", "coral_warden", "abyssal_gatekeeper", "tideking", "hollow_treant", "emerald_sentinel", "verdant_warden"]:
		boss_down(e.type)

func boss_down(kind: String) -> void:
	# Stage 46: the Slag Warden guards the vault road in the Emberfall Mine.
	if kind == "slagwarden":
		if State.data["flags"].get("slagwarden_down", false):
			return
		State.data["flags"]["slagwarden_down"] = true
		State.data["flags"]["emberfall_cleared"] = true
		State.add_gold(40)
		Timeline.record_event("miniboss_slagwarden_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Slag Warden cools. +40 gold")
			if menu != null:
				menu.say("Slag Warden", ["The great furnace chest hisses, and the iron plates cool from orange to grey. The shield that turned every blow aside sinks to the floor with it.", "The vault road is open. Rilla and the crew can work the deep again. +40 gold."], Callable(), "serious", "Slag Warden"))
		var sw := Vector2(990, 420)
		if player != null:
			sw = player.position
		popup(sw.x, sw.y - 76.0, "SLAG WARDEN COOLED", "#ffd0a0", 18)
		flash(Color(1.0, 0.7, 0.4), 0.28)
		Sfx.play("surge")
		return
	# Stage 46: the Cinder Alpha prowls the Ashfall Overlook.
	if kind == "cinder_alpha":
		if State.data["flags"].get("cinder_alpha_down", false):
			return
		State.data["flags"]["cinder_alpha_down"] = true
		State.add_gold(80)
		Timeline.record_event("miniboss_cinder_alpha_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Cinder Alpha is calmed. +80 gold")
			if menu != null:
				menu.say("Cinder Alpha", ["The great hound's ember mane dims to a soft rust-red. It circles once, then lies down at the rim of the Overlook like a dog before a hearth.", "From here you can see every fire in Emberdeep, and the cold Forge far to the north. +80 gold."], Callable(), "serious", "Cinder Alpha"))
		var aw := Vector2(500, 300)
		if player != null:
			aw = player.position
		popup(aw.x, aw.y - 76.0, "CINDER ALPHA CALMED", "#ffd0a0", 18)
		flash(Color(1.0, 0.7, 0.4), 0.28)
		Sfx.play("surge")
		return
	# Stage 47: Coral Warden mini-boss.
	if kind == "coral_warden":
		if State.data["flags"].get("coral_warden_down", false):
			return
		State.data["flags"]["coral_warden_down"] = true
		State.add_gold(60)
		Timeline.record_event("miniboss_coral_warden_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Coral Warden breaks apart. +60 gold")
			if menu != null:
				menu.say("Coral Warden", ["The living coral shell splits and the light inside it gutters out.", "The path deeper into the Sanctum opens. +60 gold."], Callable(), "serious", "Coral Warden"))
		var cw := Vector2(500, 300)
		if player != null:
			cw = player.position
		popup(cw.x, cw.y - 76.0, "CORAL WARDEN BROKEN", "#9fe8ff", 18)
		flash(Color(0.5, 0.85, 0.95), 0.28)
		Sfx.play("surge")
		return
	# Stage 47: Abyssal Gatekeeper mini-boss.
	if kind == "abyssal_gatekeeper":
		if State.data["flags"].get("abyssal_gatekeeper_down", false):
			return
		State.data["flags"]["abyssal_gatekeeper_down"] = true
		State.add_gold(70)
		Timeline.record_event("miniboss_abyssal_gatekeeper_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Abyssal Gatekeeper falls. +70 gold")
			if menu != null:
				menu.say("Abyssal Gatekeeper", ["The gate of black water opens at last.", "The Sanctum Core lies beyond. +70 gold."], Callable(), "serious", "Abyssal Gatekeeper"))
		var ag := Vector2(500, 300)
		if player != null:
			ag = player.position
		popup(ag.x, ag.y - 76.0, "GATEKEEPER FALLEN", "#9fe8ff", 18)
		flash(Color(0.4, 0.7, 0.95), 0.28)
		Sfx.play("surge")
		return
	# Stage 48: Hollow Treant mini-boss.
	if kind == "hollow_treant":
		if State.data["flags"].get("hollow_treant_down", false):
			return
		State.data["flags"]["hollow_treant_down"] = true
		State.data["flags"]["grove_inscriptions"] = true
		State.data["flags"]["catacombs_cleared"] = true
		State.data["flags"]["thorn_hunt_done"] = true
		State.add_gold(60)
		Timeline.record_event("miniboss_hollow_treant_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Hollow Treant is calmed. +60 gold")
			if menu != null:
				menu.say("Hollow Treant", ["The corrupted guardian settles. The grove breathes easier. +60 gold."]))
		var ht := Vector2(500, 300)
		if player != null:
			ht = player.position
		popup(ht.x, ht.y - 76.0, "HOLLOW TREANT CALMED", "#9fe8a0", 18)
		flash(Color(0.5, 0.9, 0.5), 0.28)
		Sfx.play("surge")
		return
	# Stage 48: Emerald Sentinel mini-boss.
	if kind == "emerald_sentinel":
		if State.data["flags"].get("emerald_sentinel_down", false):
			return
		State.data["flags"]["emerald_sentinel_down"] = true
		State.data["flags"]["moss_knowledge"] = true
		State.data["flags"]["briar_defended"] = true
		State.data["flags"]["council_resolved"] = true
		State.add_gold(70)
		Timeline.record_event("miniboss_emerald_sentinel_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Emerald Sentinel falls. +70 gold")
			if menu != null:
				menu.say("Emerald Sentinel", ["The citadel guardian crumbles. The way opens. +70 gold."]))
		var es := Vector2(500, 300)
		if player != null:
			es = player.position
		popup(es.x, es.y - 76.0, "EMERALD SENTINEL FALLEN", "#9fe8a0", 18)
		flash(Color(0.3, 0.85, 0.4), 0.28)
		Sfx.play("surge")
		return
	# Stage 48: Verdant Warden main boss.
	if kind == "verdant_warden":
		if State.data["flags"].get("verdant_warden_down", false):
			return
		State.data["flags"]["verdant_warden_down"] = true
		State.data["flags"]["world_tree_awakened"] = true
		State.give_item("verdant_crown")
		State.add_gold(200)
		Timeline.record_event("guardian_verdant_warden_quelled")
		Timeline.record_event("world_tree_awakened")
		State.commit()
		schedule(900.0, func():
			toast("The Verdant Warden is quelled. +200 gold")
			if menu != null:
				menu.say("Verdant Warden", ["The guardian of the World Tree is calmed. The roots settle. +200 gold."]))
		var vw := Vector2(500, 300)
		if player != null:
			vw = player.position
		popup(vw.x, vw.y - 86.0, "VERDANT WARDEN QUELLED", "#9fe8a0", 19)
		flash(Color(0.4, 0.9, 0.5), 0.3)
		Sfx.play("surge")
		return
	# Stage 47: Drowned Sovereign main boss.
	if kind == "tideking":
		if State.data["flags"].get("tideking_down", false):
			return
		State.data["flags"]["tideking_down"] = true
		State.give_item("sovereign_crown")
		State.add_gold(200)
		Timeline.record_event("guardian_tideking_quelled")
		State.commit()
		schedule(900.0, func():
			toast("The Drowned Sovereign is quelled. +200 gold")
			if menu != null:
				menu.say("The Drowned Sovereign", ["The crown of black water sinks into the still pool.", "Nerathis is free of the wrong tide. +200 gold."], Callable(), "serious", "The Drowned Sovereign"))
		var tk := Vector2(500, 300)
		if player != null:
			tk = player.position
		popup(tk.x, tk.y - 86.0, "DROWNED SOVEREIGN QUELLED", "#bfeaff", 19)
		flash(Color(0.5, 0.8, 1.0), 0.3)
		Sfx.play("surge")
		return
	# Stage 43: the Tidebound Sentinel guards the stair down into Bell Deeps.
	if kind == "tidebound_sentinel":
		if State.data["flags"].get("tidebound_down", false):
			return
		State.data["flags"]["tidebound_down"] = true
		State.add_gold(60)
		Timeline.record_event("miniboss_tidebound_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Tidebound Sentinel is laid to rest. +60 gold")
			if menu != null:
				menu.say("Tidebound Sentinel", ["The Sentinel's bronze shell cracks along its rune seam. The tide inside it sighs out and is still.", "It was a warden of the Water Well once. Earth gave it the rest it was owed. +60 gold."], Callable(), "serious", "Tidebound Sentinel"))
		var sp1 := Vector2(500, 300)
		if player != null:
			sp1 = player.position
		popup(sp1.x, sp1.y - 76.0, "TIDEBOUND SENTINEL RESTORED", "#9fe8ff", 18)
		flash(Color(0.5, 0.78, 0.95), 0.28)
		Sfx.play("surge")
		return
	# Stage 43: the Drowned Bell waits at the bottom of Bell Deeps.
	if kind == "drownedbell":
		if State.data["flags"].get("tide_heart", false):
			return
		State.data["flags"]["tide_heart"] = true
		State.give_item("tidal_heart")
		Timeline.record_event("guardian_drowned_bell_quelled")
		State.commit()
		schedule(900.0, func():
			toast("The Drowned Bell is quelled. +220 gold")
			if menu != null:
				menu.say("The Drowned Bell", ["The great bronze bell shudders once, and the note that has rung under the city for a thousand years thins into silence.", "From the still water at its foot rises the Tidal Heart, warm as a pulse. +220 gold.", "Sera waits at the top of Bell Deeps. Tidewatch can begin again."], Callable(), "serious", "The Drowned Bell"))
		var bp := Vector2(500, 540)
		if player != null:
			bp = player.position
		popup(bp.x, bp.y - 86.0, "DROWNED BELL QUELLED", "#bfeaff", 19)
		flash(Color(0.5, 0.8, 1.0), 0.3)
		Sfx.play("surge")
		return
	# Stage 42: the Bramble Sentinel mini-boss guards the east clearing of Whisperwood.
	if kind == "bramble_sentinel":
		if State.data["flags"].get("bramble_down", false):
			return
		State.data["flags"]["bramble_down"] = true
		State.give_item("rootseed")
		State.add_gold(80)
		Timeline.record_event("miniboss_bramble_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Bramble Sentinel rests. +80 gold")
			if menu != null:
				menu.say("Bramble Sentinel", ["The roots loosen and the thorned crown sinks into the loam. For a heartbeat it looks like a warden at peace.", "Among the roots: the Rootseed Charm. +80 gold.", "Elder Maren will want to hear of this."], Callable(), "serious", "Bramble Sentinel"))
		var sp0 := Vector2(1040, 400)
		if player != null:
			sp0 = player.position
		popup(sp0.x, sp0.y - 76.0, "BRAMBLE SENTINEL RESTORED", "#c8f08a", 18)
		flash(Color(0.62, 0.86, 0.5), 0.28)
		Sfx.play("surge")
		return
	# Stage 25: the Veil Magister (Orsolo Vane) guards the stair to the Skyward Temple
	if kind == "veilwarden":
		if State.data["flags"].get("boss3", false):
			return
		State.data["flags"]["boss3"] = true
		Timeline.record_event("guardian_veilwarden_vanquished")
		State.commit()
		schedule(900.0, func():
			toast("The Veil Magister is defeated. The Skyward Temple stair opens. +250 gold")
			if menu != null:
				menu.say("Orsolo Vane", Data.VEIL_EPILOGUE, Callable(), "sad"))
		var vp := Vector2(500, 260)
		if player != null:
			vp = player.position
		popup(vp.x, vp.y - 76.0, "VEIL MAGISTER DEFEATED", "#d9c2ff", 18)
		flash(Color(0.62, 0.5, 0.95), 0.3)
		Sfx.play("surge")
		return
	if kind == "ashenwarden":
		if State.data["flags"].get("boss2", false):
			return
		State.data["flags"]["boss2"] = true
		State.give_item("emberheart")
		# Stage 46: the Emberheart Siphon dies with its Warden, and the quest completes.
		for o in enemies.duplicate():
			if is_instance_valid(o) and o.type == "order_siphon" and not o.dying:
				o.hp = 0.0
				o._die()
		if not State.data["flags"].get("ed_heart_siphon", false):
			State.data["flags"]["ed_heart_siphon"] = true
			Timeline.record_event("emberheart_siphon_broken")
		State.give_item("warden_heart")
		# Stage 22: the Warden Heart is real equipment now (+10% damage, +15 HP, +2 DEF) and is worn at once.
		if State.equip("warden_heart") and player != null:
			player.refresh_gear()
			player.hp = min(float(player.max_hp), player.hp + 15.0)
		Timeline.record_event("guardian_ashenwarden_quelled")
		State.commit()
		schedule(900.0, func():
			toast("The Ashen Warden is quelled. +180 gold")
			if menu != null:
				menu.say("The Ashen Warden", Data.WARDEN_EPILOGUE, Callable(), "serious"))
		var pp := Vector2(400, 260)
		if player != null:
			pp = player.position
		popup(pp.x, pp.y - 76.0, "ASHEN WARDEN QUELLED", "#ffd0a0", 18)
		flash(Color(1.0, 0.7, 0.35), 0.3)
		return
	if State.data["flags"].get("boss1", false):
		return
	State.data["flags"]["boss1"] = true
	State.data["items"]["shard"] = 1
	State.give_item("rootscythe")
	Timeline.record_event("guardian_gloomroot_cleansed")
	State.commit()
	schedule(900.0, func():
		if menu != null:
			menu.say("", ["The Gloomroot shudders and the rot drains from its bark. A violet spiral eye flares in the wood, then fades.", "You found the Earthheart Shard: +10% damage to all attacks. (+100 gold)", "The Gloomroot also left a Rootscythe. Open BAG (B) to equip it."], Callable(), "", "The Gloomroot Cleansed"))
	var pp2 := Vector2(400, 260)
	if player != null:
		pp2 = player.position
	popup(pp2.x, pp2.y - 76.0, "GLOOMROOT CLEANSED", "#e6d6ff", 18)
	flash(Color(0.6, 0.43, 0.86), 0.3)
	Sfx.play("surge")

func e_pos_or_player(e) -> float:
	if e != null and is_instance_valid(e):
		return e.position.x
	if player != null:
		return player.position.x
	return 0.0

func on_player_died() -> void:
	game_over.emit()
	if hud != null:
		hud.show_death()

func _award_xp(n: int, pos: Vector2) -> void:
	if n <= 0:
		return
	var before := State.level_for_xp(int(State.data.get("xp", 0)))
	var levels := State.add_xp(n)
	if levels > 0 and player != null:
		player.refresh_gear()
		player.hp = min(float(player.max_hp), player.hp + float(player.max_hp) * 0.25)
		popup(pos.x, pos.y - 30.0, "LEVEL UP!  Lv " + str(before + levels), "#ffe27a", 18)
		ring_fx(player.position.x, player.position.y, 0xffe27a, 70, true)
		sparks(player.position.x, player.position.y, 0xffe27a, 16, 44)
		toast("Level " + str(before + levels) + "! Max HP and damage increased.")
		Sfx.play("surge")

func schedule(delay_ms: float, fn: Callable) -> void:
	timers.append({"at": now_ms + delay_ms, "fn": fn})

func _run_timers(t: float) -> void:
	if timers.is_empty():
		return
	var due: Array = []
	var rest: Array = []
	for tm: Dictionary in timers:
		if t >= float(tm["at"]):
			due.append(tm)
		else:
			rest.append(tm)
	timers = rest
	for tm: Dictionary in due:
		(tm["fn"] as Callable).call()

# ================================================================== interactions
func queue_prompt() -> void:
	var txt := ""
	if near != null and player != null and not player.dead:
		var o: Dictionary = near
		txt = "F / USE: " + str(o.get("label", ""))
	prompt_changed.emit(txt)
	if hud != null:
		hud.set_prompt(txt)

func _poi_pos(o: Dictionary) -> Vector2:
	if o.has("npc") and o["npc"] != null and is_instance_valid(o["npc"]):
		return o["npc"].position
	return Vector2(float(o["x"]), float(o["y"]))

func check_world() -> void:
	if player == null or player.dead or changing:
		if near != null:
			near = null
			queue_prompt()
		return
	var ppos: Vector2 = player.position
	var best = null
	var bd := 42.0
	for o: Dictionary in pois:
		if o.get("gone", false):
			continue
		var q := _poi_pos(o)
		var d := ppos.distance_to(q)
		if o.has("auto"):
			if d < float(o["auto"]):
				_collect_poi(o)
			continue
		if o["kind"] in ["find", "chest2", "find16"] and o.get("hid", false) and not o.get("shown", false):
			# Stage 42: Pip's Map makes hidden nooks glimmer from farther away.
			var reveal_r := 190.0 if (Data.nook_map_owned() and o["kind"] in ["find", "find16"]) else 80.0
			if d < reveal_r:
				o["shown"] = true
				if o.get("sprite") != null and is_instance_valid(o["sprite"]):
					o["sprite"].modulate.a = 1.0
				sparks(q.x, q.y, 0xffd54a, 10, 24.0)
				toast("Something glimmers nearby...")
			continue
		if d < bd:
			bd = d
			best = o
	if best != near:
		near = best
		queue_prompt()
	# doors
	for d: Dictionary in area.get("doors", []):
		# Stage 25: an optional trigger band ("ty"/"th") lets a door drawn inside a boundary wall
		# still be reached by walking (used by the Skyward Temple stair arch).
		# Interiors: the exit sits on the bottom wall of the screen (dynamic with aspect ratio).
		var tdy := float(d.get("ty", d["y"]))
		var tdh := float(d.get("th", d["h"]))
		if _is_interior_exit(d):
			tdy = _interior_exit_y() + 6.0
			tdh = 44.0
		if abs(ppos.x - float(d["x"])) < float(d["w"]) * 0.5 and abs(ppos.y - tdy) < tdh * 0.5:
			if d.has("req") and not Data.cond_met(d["req"]):
				if now_ms > door_msg:
					door_msg = now_ms + 2500.0
					toast(str(d.get("deny", "The way is blocked.")))
			else:
				begin_travel(str(d["to"]), d["sp"])
			break

func _collect_poi(o: Dictionary) -> void:
	o["gone"] = true
	if o.get("sprite") != null and is_instance_valid(o["sprite"]):
		o["sprite"].queue_free()
		o["sprite"] = null
	pois.erase(o)
	State.data["taken"].append(o["id"])
	var item := str(o.get("item", "glowleaf"))
	State.data["items"][item] = int(State.data["items"].get(item, 0)) + 1
	State.commit()
	toast(str(Data.items[item]["n"]) + " collected (" + str(int(State.data["items"][item])) + ")")
	Sfx.play("swap")
	sparks(player.position.x, player.position.y, 0xffd54a, 6, 20.0)

func begin_travel(to: String, sp: Array) -> void:
	if changing:
		return
	changing = true
	State.data["area"] = to
	State.data["sa"] = to
	State.data["sx"] = float(sp[0])
	State.data["sy"] = float(sp[1])
	State.data["carry"] = player.hp if player != null else 0
	State.commit()
	travel_requested.emit(to, sp)
	if main == null:
		# headless / no Main: switch immediately
		load_area(to, sp)

func interact_near() -> void:
	# Stage 43 polish: debounce so a single press cannot fire the same prompt twice.
	if now_ms - last_interact_ms < 350.0:
		return
	if near != null and not ui_open and player != null and not player.dead:
		last_interact_ms = now_ms
		interact(near)

func interact(o: Dictionary) -> void:
	if not o.has("kind"):
		return
	match str(o["kind"]):
		"npc": talk(str(o["id"]))
		"door":
			var dd: Dictionary = o["door"]
			if dd.has("req") and not Data.cond_met(dd["req"]):
				toast(str(dd.get("deny", "The way is blocked.")))
			else:
				begin_travel(str(dd["to"]), dd["sp"])
		"sign":
			if area_id == "ruins" and str(o["title"]) == "The Sealed Gate":
				_interact_veilgate_sign(o)
				return
			var lines: Array = Data.sign_lines(area_id, str(o["title"]), o["lines"])
			if menu != null:
				menu.say(str(o["title"]), lines)
		"tablet":
			if menu != null:
				menu.say(str(o["title"]), Data.plaque_lines(area_id, Data.plaques.get(area_id, {})))
		"chest2": open_chest(o)
		"shrine":
			State.data["sa"] = area_id
			State.data["sx"] = o["x"]
			State.data["sy"] = float(o["y"]) + 26.0
			player.hp = float(player.max_hp)
			player.energy = float(Data.cfg.get("energyMax", 100))
			State.data["flags"]["s18_rests"] = int(State.data["flags"].get("s18_rests", 0)) + 1
			State.commit()
			ring_fx(float(o["x"]), float(o["y"]) - 10.0, 0x7fe8ff, 40, true)
			toast("Progress saved. Fully rested.")
			Sfx.play("react")
		"vines":
			if player.el == "fire":
				State.data["flags"]["vines"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), int(Data.el["fire"]["col"]), 18, 40.0)
				if o.get("sprite") != null and is_instance_valid(o["sprite"]):
					o["sprite"].queue_free()
				o["gone"] = true
				pois.erase(o)
				var ch := _add_sorted_sprite("chest", float(o["x"]), float(o["y"]))
				var np := {"kind": "grotto", "x": o["x"], "y": o["y"], "sprite": ch, "label": "Open the hidden chest"}
				pois.append(np)
				near = np
				queue_prompt()
				toast("The vines burn away...")
				Sfx.play("cast")
			else:
				toast("Thick vines. Perhaps fire would clear them.")
				Sfx.play("deny")
		"grotto":
			o["gone"] = true
			if o.get("sprite") != null and is_instance_valid(o["sprite"]):
				o["sprite"].queue_free()
			pois.erase(o)
			State.data["flags"]["grotto"] = true
			State.add_gold(120)
			State.give_item("circlet")
			Timeline.record_event("grotto_opened")
			State.commit()
			_award_xp(30, Vector2(float(o["x"]), float(o["y"])))
			if menu != null:
				menu.say("Hidden Grotto", ["Behind the vines: a dry nook and a chest left by an earlier Wellkeeper. +120 gold, and the legendary Dawnglass Circlet!", "A note inside: \"The wells drink what the heart gives. Take care what you give them.\""])
		"aetherwell": _interact_well(o)
		"find": _interact_find(o)
		"find16": _interact_find16(o)
		"seal": _interact_seal(o)
		"s18prop": _interact_s18prop(o)

func open_chest(o: Dictionary) -> void:
	var c: Dictionary = o["c"]
	if c.has("lock") and player.el != str(c["lock"]["el"]):
		toast(str(c["lock"]["hint"]))
		Sfx.play("deny")
		return
	o["gone"] = true
	if o.get("sprite") != null and is_instance_valid(o["sprite"]):
		o["sprite"].queue_free()
	pois.erase(o)
	State.data["opened"][str(c["id"])] = 1
	# Stage 47: chests in Oldwater and the Sanctum yield sea-iron for Brannoch.
	if area_id == "oldwater" and str(c["id"]) == "sr_ow_chest":
		State.data["flags"]["sr_sea_iron_1"] = true
	if area_id == "drowned_sanctum" and str(c["id"]) == "sr_ds_chest":
		State.data["flags"]["sr_sea_iron_2"] = true
	if area_id == "sanctum_deep" and str(c["id"]) == "sr_sd_chest":
		State.data["flags"]["sr_sea_iron_3"] = true
	# Stage 47: the Hidden Quarter chest marks the third stashed cache.
	if area_id == "hidden_quarter" and str(c["id"]).begins_with("sr_"):
		State.data["flags"]["sr_smuggle_3"] = true
	var r: Dictionary = c["rew"]
	var got: Array = []
	if r.has("gold"):
		State.data["gold"] = int(State.data["gold"]) + int(r["gold"])
		got.append(str(int(r["gold"])) + " gold")
	for k in r.get("items", {}).keys():
		State.data["items"][k] = int(State.data["items"].get(k, 0)) + int(r["items"][k])
		got.append(str(int(r["items"][k])) + "x " + str(Data.items[k]["n"]))
	if r.has("eq"):
		State.give_item(str(r["eq"]))
		got.append(str(Data.items[r["eq"]]["n"]) + " (" + str(Data.rar[Data.items[r["eq"]]["r"]]["n"]) + ")")
	State.commit()
	ring_fx(float(o["x"]), float(o["y"]), int(Data.el[str(c["lock"]["el"])]["col"]) if c.has("lock") else 0xffd54a, 34, false)
	sparks(float(o["x"]), float(o["y"]), 0xffd54a, 14, 36.0)
	Sfx.play("swap")
	if menu != null:
		menu.say(str(c["name"]), ["You found: " + ", ".join(got) + "." + (" " + str(c["note"]) if c.has("note") else "")])

func _interact_well(o: Dictionary) -> void:
	if Timeline.get_choice("well_wish") == "":
		var opts: Array = []
		for k in Data.wishes.keys():
			opts.append([Data.wishes[k]["label"], func(): _pick_wish(k, o)])
		if menu != null:
			menu.choose("The Aether Well", "The old stones hum as you lean over the bucket. A wish rises in you before you can stop it. What do you ask of the Well?", opts, true, "serious")
		return
	_well_blessing(o)

func _pick_wish(k: String, o: Dictionary) -> void:
	Timeline.record_choice("well_wish", k, {"area": area_id})
	ring_fx(player.position.x, player.position.y, int(Data.wishes[k]["accent"]), 44, true)
	if menu != null:
		menu.say("The Aether Well", [str(Data.wishes[k]["reply"])], func(): _well_blessing(o))

func _well_blessing(o: Dictionary) -> void:
	# the existing Aether Well flow runs after the wish card (Stage 19 hook)
	if not State.data["flags"].get("wellBlessing", false):
		State.data["flags"]["wellBlessing"] = true
		player.refresh_gear()
		player.hp = float(player.max_hp)
		player.energy = float(Data.cfg.get("energyMax", 100))
		Timeline.record_event("well_blessing")
		State.commit()
		ring_fx(float(o["x"]), float(o["y"]) - 8.0, 0x7fe8ff, 62, true)
		sparks(float(o["x"]), float(o["y"]) - 8.0, 0xbfeaff, 22, 48.0)
		popup(player.position.x, player.position.y - 32.0, "MAX HP +15", "#bff4ff", 15)
		Sfx.play("surge")
		o["label"] = "Aether Well: make an offering (10 gold)"
		queue_prompt()
		if menu != null:
			menu.say("The Aether Well", ["The old stones know your name. A ribbon of blue light rises from the bucket and settles in your chest.", "Wellkeeper's Blessing: your maximum HP rises by 15. The well will refill you for a coin whenever you return."])
	elif int(State.data["gold"]) < 10:
		toast("The well is quiet. It asks for an offering of 10 gold.")
		Sfx.play("deny")
	else:
		State.data["gold"] = int(State.data["gold"]) - 10
		player.hp = min(float(player.max_hp), player.hp + 40.0)
		player.energy = float(Data.cfg.get("energyMax", 100))
		State.commit()
		ring_fx(float(o["x"]), float(o["y"]) - 8.0, 0x7fe8ff, 48, true)
		sparks(float(o["x"]), float(o["y"]) - 8.0, 0xbfeaff, 14, 36.0)
		popup(player.position.x, player.position.y - 30.0, "+40 HP  +ENERGY", "#bff4ff", 13)
		Sfx.play("swap")

func _interact_find(o: Dictionary) -> void:
	var d: Dictionary = o["def"]
	o["gone"] = true
	if o.get("sprite") != null and is_instance_valid(o["sprite"]):
		o["sprite"].queue_free()
	pois.erase(o)
	State.data["flags"]["s18_f_" + str(d["id"])] = true
	State.data["gold"] = int(State.data["gold"]) + int(d["rew"]["gold"])
	for k in d["rew"].get("items", {}).keys():
		State.data["items"][k] = int(State.data["items"].get(k, 0)) + int(d["rew"]["items"][k])
	State.commit()
	_award_xp(12, Vector2(float(o["x"]), float(o["y"])))
	sparks(float(o["x"]), float(o["y"]), 0xffd54a, 12, 30.0)
	Sfx.play("swap")
	if menu != null:
		menu.say(str(d["title"]), d["lines"])

func _interact_find16(o: Dictionary) -> void:
	var d: Dictionary = o["def"]
	o["gone"] = true
	if o.get("sprite") != null and is_instance_valid(o["sprite"]):
		o["sprite"].queue_free()
	pois.erase(o)
	State.data["flags"]["s16_" + str(d["id"])] = true
	State.data["gold"] = int(State.data["gold"]) + int(d["rew"]["gold"])
	for k in d["rew"].get("items", {}).keys():
		State.data["items"][k] = int(State.data["items"].get(k, 0)) + int(d["rew"]["items"][k])
	State.commit()
	_award_xp(10, Vector2(float(o["x"]), float(o["y"])))
	sparks(float(o["x"]), float(o["y"]), 0xffd54a, 14, 34.0)
	Sfx.play("swap")
	if menu != null:
		menu.say(str(d["name"]), d["lines"] + ["You found: " + str(int(d["rew"]["gold"])) + " gold" + (", " + str(d["rew"]["items"].values()[0]) + "x " + str(Data.items.get(d["rew"]["items"].keys()[0], {}).get("n", "")) if d["rew"].has("items") else "") + "."])

func _interact_seal(o: Dictionary) -> void:
	var d: Dictionary = o["def"]
	var key := "s18_seal_" + str(d["id"])
	if State.data["flags"].get(key, false):
		if menu != null:
			menu.say(str(d["title"]), ["The rune has gone dark and quiet. Whatever waited inside has already been carried away."])
		return
	if player.el != str(d["el"]):
		popup(float(o["x"]), float(o["y"]) - 34.0, "SEAL RESISTS", "#aaaaaa", 12)
		toast(str(d["hint"]))
		Sfx.play("deny")
		return
	State.data["flags"][key] = true
	State.data["gold"] = int(State.data["gold"]) + int(d["rew"]["gold"])
	for k in d["rew"].get("items", {}).keys():
		State.data["items"][k] = int(State.data["items"].get(k, 0)) + int(d["rew"]["items"][k])
	State.commit()
	Timeline.record_event("seal_solved_" + str(d["id"]))
	_award_xp(20, Vector2(float(o["x"]), float(o["y"])))
	if o.get("sprite") != null and is_instance_valid(o["sprite"]):
		o["sprite"].modulate = Color(1, 1, 1, 0.35)
	o["label"] = str(d["title"]) + " (opened)"
	ring_fx(float(o["x"]), float(o["y"]), int(Data.el[str(d["el"])]["col"]), 34, true)
	sparks(float(o["x"]), float(o["y"]), int(Data.el[str(d["el"])]["col"]), 14, 36.0)
	Sfx.play("react")
	if menu != null:
		menu.say(str(d["title"]), d["lines"])

# ================================================================== Stage 25: Veil Gate and endings
func _interact_veilgate_sign(o: Dictionary) -> void:
	if State.data["flags"].get("veilgate_open", false):
		if menu != null:
			menu.say("The Sealed Gate", Data.sign_lines("ruins", "The Sealed Gate", o["lines"]))
		return
	if not Data.veilgate_ready():
		if menu != null:
			menu.say("The Sealed Gate", Data.sign_lines("ruins", "The Sealed Gate", o["lines"]))
		Sfx.play("deny")
		return
	if menu != null:
		menu.say("The Sealed Gate", [
			"The three pearls' song settles into the keystone. The spiral scratches of the Veil Order dim, one by one.",
			"The great gate grinds open. Beyond it: a violet dusk, four standing stones and a stair that climbs into cloud.",
		], func(): _open_veilgate())

func _open_veilgate() -> void:
	if State.data["flags"].get("veilgate_open", false):
		return
	State.data["flags"]["veilgate_open"] = true
	Timeline.record_event("veilgate_opened")
	State.commit()
	ring_fx(500.0, 40.0, 0x9a8cf0, 90, true)
	sparks(500.0, 48.0, 0xbfb0ff, 22, 54.0)
	shake(260.0, 0.006)
	flash(Color(0.55, 0.45, 0.9), 0.3)
	Sfx.play("surge")
	toast("The Veil Gate is open. The sealed arch in the ruins now leads beyond.")

func _interact_altar(o: Dictionary) -> void:
	if not State.data["flags"].get("boss3", false):
		if menu != null:
			menu.say("The Wellheart Altar", ["The altar sleeps. The Veil Magister still bars the stair below."])
		return
	var opts: Array = []
	for pair in Data.ending_options():
		var eid := str(pair[0])
		opts.append([str(pair[1]), func(): _reach_ending(eid)])
	opts.append(["Step back", func(): pass])
	var intro := "Four rings of light turn around the altar: Earth, Water, Fire and Wind. The Wellheart waits for the answer only Ayla can give."
	if State.data["flags"].get("ended", false):
		intro += " You have stood here before (" + str(Data.endings.get(str(State.data["flags"].get("ending", "")), {}).get("title", "")) + "). The altar opens again; every answer is its own timeline."
	elif not Data.secret_unlocked():
		intro += " Three rings burn steady. The fourth stays dark; the wind keeps its own counsel."
	if menu != null:
		menu.choose("The Wellheart Altar", intro, opts, false)

func _reach_ending(ending_id: String) -> void:
	if not Data.endings.has(ending_id):
		return
	var e: Dictionary = Data.endings[ending_id]
	var rec: Dictionary = Timeline.begin_timeline(ending_id)
	State.data["flags"]["ending"] = ending_id
	State.data["flags"]["ended"] = true
	State.commit()
	Timeline.record_event("ending_" + str(e["well"]))
	State.commit()
	var col := int(e.get("accent", 0xffffff))
	if player != null:
		ring_fx(player.position.x, player.position.y, col, 110, true)
		sparks(player.position.x, player.position.y, col, 26, 60.0)
	flash(Data.color_of(col), 0.35)
	shake(300.0, 0.006)
	Sfx.play("surge")
	if menu != null:
		menu.show_ending(ending_id, rec)

func _interact_s18prop(o: Dictionary) -> void:
	var pr: Dictionary = o["prop"]
	var pid := str(pr["id"])
	var fl: Dictionary = State.data["flags"]
	match pid:
		"market":
			var it: Dictionary = Data.items.get("potion", {})
			var lines: Array = ["Crates of apples, baskets of thread and a barrel of Tobin's lantern oil. " + ("Business is good: Glowleaf lanterns hang over every stall." if Data.quest_done("glow") else "Tobin has saved you the good ones.")]
			if fl.get("boss1", false):
				lines.append("With the forest road open, Tobin is already talking about hiring a second cart.")
			if menu != null:
				menu.say("Market Stall", lines)
		"garden", "herbs":
			# Stage 42: Maren's herb bed wakes with Water, then Earth.
			var gq = State.data["quests"].get("garden", null)
			var g_active: bool = gq is Dictionary and gq.get("s", "") == "active"
			if pid == "herbs" and g_active:
				if player != null and player.el == "water" and not fl.get("garden_watered", false):
					fl["garden_watered"] = true
					State.commit()
					sparks(float(o["x"]), float(o["y"]) - 22.0, 0x7fd8ff, 14, 26.0)
					Sfx.play("react")
					if menu != null:
						menu.say("Herb Garden", ["You cup a little Water into the dry bed. The soil darkens and the roots drink deep.", "Now wake the soil with a touch of Earth."])
					return
				if player != null and player.el == "earth" and fl.get("garden_watered", false) and not fl.get("garden_tilled", false):
					fl["garden_tilled"] = true
					State.commit()
					sparks(float(o["x"]), float(o["y"]) - 22.0, 0x9fe8a0, 18, 30.0)
					ring_fx(float(o["x"]), float(o["y"]) - 20.0, 0x9fe8a0, 34, true)
					Sfx.play("surge")
					if menu != null:
						menu.say("Herb Garden", ["You press your palm to the wet soil and let Earth answer. Green shoots push up all at once, and the whole bed smells of mint and warm loam.", "Maren's garden is awake. Return to Maren."])
					return
				var hint_lines: Array = ["The herb bed is dry and sleepy." if not fl.get("garden_watered", false) else "The wet soil is ready to be woken."]
				hint_lines.append("Switch to Water and touch the bed." if not fl.get("garden_watered", false) else "Switch to Earth and wake the soil.")
				if menu != null:
					menu.say("Herb Garden", hint_lines)
				return
			var grown: bool = fl.get("boss1", false) or fl.get("garden_tilled", false)
			var lines2: Array = ["Rows of vegetables thrive in the dark soil. The earth feels awake again." if grown else "Small green shoots push out of the dark soil. The bed is waiting for the forest to breathe.", ("The Gloomroot's fall has brought the whole garden into leaf." if fl.get("boss1", false) else ("Maren's herbs are thriving, and the bees have already found them." if fl.get("garden_tilled", false) else "The roots run deep toward Whisperwood."))]
			if menu != null:
				menu.say("Vegetable Garden" if pid == "garden" else "Herb Garden", lines2)
		"lantern_post_1", "lantern_post_2", "lantern_post_3":
			var key2 := pid
			if fl.get(key2, false):
				if menu != null:
					menu.say("Lantern Post", ["The lantern burns warm and steady. Its light reaches across the green."])
				return
			if player != null and player.el == "fire":
				fl[key2] = true
				State.add_gold(5)
				State.commit()
				sparks(float(o["x"]), float(o["y"]) - 6.0, 0xffb45a, 14, 26.0)
				ring_fx(float(o["x"]), float(o["y"]) - 6.0, 0xffc46a, 22, true)
				Sfx.play("react")
				var lit_all: bool = fl.get("lantern_post_1", false) and fl.get("lantern_post_2", false) and fl.get("lantern_post_3", false)
				var plines: Array = ["A small flame catches the wick. The lantern post glows and pushes the dusk back a step. (+5 gold)"]
				if lit_all and not fl.get("lantern_posts_lit", false):
					fl["lantern_posts_lit"] = true
					State.add_gold(20)
					State.commit()
					plines.append("All three lantern posts burn across the Hollow. The green feels like a hearth. (+20 gold)")
					toast("All three lantern posts are lit. The Hollow glows.")
				if menu != null:
					menu.say("Lantern Post", plines)
			else:
				if menu != null:
					menu.say("Lantern Post", ["The old lantern is cold and unlit. A spark of Fire would wake it."])
		"mush":
			sparks(float(o["x"]), float(o["y"]) - 8.0, 0x9fe8a0, 10, 26.0)
			toast("Glowing spores drift into the air.")
			Sfx.play("react")
		"log":
			toast("The hollow log answers with a soft knock.")
			Sfx.play("cast")
		"pool":
			match player.el:
				"water":
					ring_fx(float(o["x"]), float(o["y"]), 0x9fe8ff, 34, true)
					toast("The pool ripples in bright rings.")
				"fire":
					sparks(float(o["x"]), float(o["y"]), 0xdff8ff, 8, 22.0)
					toast("Steam hisses off the still water.")
				"wind":
					ring_fx(float(o["x"]) - 8.0, float(o["y"]), 0xdff8ff, 26, false)
					ring_fx(float(o["x"]) + 8.0, float(o["y"]), 0xdff8ff, 26, false)
					toast("A double ripple crosses the pool.")
				_:
					sparks(float(o["x"]), float(o["y"]), 0xc8a15a, 8, 18.0)
					toast("Silt swirls up from the bottom.")
			Sfx.play("react")
		"brazier":
			if player.el == "fire":
				sparks(float(o["x"]), float(o["y"]) - 12.0, 0xffb36a, 12, 30.0)
				toast("The blue flame flares toward you.", )
			else:
				toast("The blue flame bends toward your " + str(Data.el[player.el]["name"]) + ".")
			Sfx.play("react")
		"watch_1", "watch_2", "watch_3":
			var wkey := "ed_" + pid
			if fl.get(wkey, false):
				if menu != null:
					menu.say("Watch-Brazier", ["The brazier burns warm and steady. Its light holds the dark back a few steps."])
				return
			if player != null and player.el == "fire":
				fl[wkey] = true
				State.commit()
				var wsp = r3_sprites.get(pid, null)
				if wsp != null and is_instance_valid(wsp):
					wsp.modulate = Color(1, 1, 1, 1)
				var wg := _add_sprite(fx_layer, "lf_glow", float(o["x"]), float(o["y"]) - 10.0)
				if wg != null:
					wg.modulate = Color(1.0, 0.62, 0.28, 0.5)
					wg.scale = Vector2(0.9, 0.9)
				sparks(float(o["x"]), float(o["y"]) - 6.0, 0xffb45a, 14, 28.0)
				ring_fx(float(o["x"]), float(o["y"]) - 6.0, 0xffc46a, 24, true)
				Sfx.play("react")
				var lit_n := 0
				for k in R3_WATCH:
					if fl.get(k, false):
						lit_n += 1
				if lit_n >= 3:
					popup(float(o["x"]), float(o["y"]) - 44.0, "THE WATCH IS KEPT", "#ffe0a0", 14)
					toast("All three watch-braziers burn. Gatewatch Orrin will want to see this.")
					flash(Color(1.0, 0.78, 0.42), 0.16)
					Sfx.play("surge")
				else:
					toast("The watch-brazier catches. %d of 3 are lit." % lit_n)
				if menu != null:
					menu.say("Watch-Brazier", ["You touch a spark of Fire to the cold coals. The brazier catches and throws orange light across the cavern wall."])
			else:
				toast("The watch-brazier is cold and black. A spark of Fire would wake it.")
				Sfx.play("deny")
		"siphon_1", "siphon_2", "siphon_3":
			var skey := "ed_" + pid
			if fl.get(skey, false):
				if menu != null:
					menu.say("Order Siphon Stone", ["The siphon stone is split and dark. No hum comes from it now."])
				return
			if player != null and player.el == "water":
				fl[skey] = true
				State.commit()
				var ssp = r3_sprites.get(pid, null)
				if ssp != null and is_instance_valid(ssp):
					ssp.texture = Data.tex("ed_siphon_broken")
				sparks(float(o["x"]), float(o["y"]) - 16.0, 0x9fe8ff, 16, 34.0)
				ring_fx(float(o["x"]), float(o["y"]) - 14.0, 0x8fe0ff, 34, true)
				popup(float(o["x"]), float(o["y"]) - 48.0, "SIPHON DROWNED", "#9fe8ff", 13)
				Sfx.play("react")
				if menu != null:
					menu.say("Order Siphon Stone", ["You let a thread of Water run over the humming stone. The violet glow gutters out with a thin hiss, and the stone splits down its seam."])
			else:
				var pel := str(player.el) if player != null else "fire"
				toast("The stone drinks your %s and hums louder. Only Water can crack its ward." % str(Data.el[pel]["name"]))
				Sfx.play("deny")
		"scald_vent":
			if fl.get("ed_scald_vent", false):
				if menu != null:
					menu.say("Scald Vent", ["The vent is quiet now. Cool water drips through the grate, and the shaft is safe to cross."])
				return
			if player != null and player.el == "water":
				fl["ed_scald_vent"] = true
				State.commit()
				_open_gate("ed_scald")
				var vsp = r3_sprites.get("scald_vent", null)
				if vsp != null and is_instance_valid(vsp):
					vsp.modulate = Color(0.5, 0.72, 0.9, 0.7)
				ring_fx(float(o["x"]), float(o["y"]), 0xdff8ff, 44, true)
				popup(float(o["x"]), float(o["y"]) - 48.0, "VENT DROWNED", "#9fe8ff", 14)
				toast("Steam hisses and dies. The scalding vent falls quiet and the shaft opens.")
				Sfx.play("surge")
			else:
				toast("The scalding vent roars with dry heat. Water would cool it.")
				Sfx.play("deny")
		"pylon_water_1", "pylon_earth_1", "pylon_wind_1", "pylon_earth_2", "pylon_water_2", "pylon_wind_2":
			_pylon_use(o)
		"forgefire":
			if Data.quest_done("embers"):
				State.data["sa"] = area_id
				State.data["sx"] = 440.0
				State.data["sy"] = 300.0
				if player != null:
					player.hp = float(player.max_hp)
					player.energy = float(Data.cfg.get("energyMax", 100))
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]) - 10.0, 0xffb36a, 44, true)
				toast("Warm at the Forgefire Anvil. Progress saved. Fully rested.")
				Sfx.play("react")
			elif menu != null:
				menu.say("Forgefire Anvil", ["The forge is cold and grey. The anvil still holds the shape of a hundred hammers.", "Ashe, in the caverns above, is waiting for three Emberstones to wake it. The crew will come back when the fire does."])
		"vent":
			if player.el == "water":
				ring_fx(float(o["x"]), float(o["y"]), 0xdff8ff, 40, true)
				toast("A cloud of steam rolls off the vent.")
			elif player.el == "fire":
				sparks(float(o["x"]), float(o["y"]) - 8.0, 0xffb36a, 14, 36.0)
				toast("The vent flares warm.")
			else:
				toast("Warm steam hisses through the grate.")
			Sfx.play("react")
		"altar":
			_interact_altar(o)
		"shop":
			if menu != null:
				menu.show_shop()
		"board_shop":
			if menu != null:
				menu.say("Tobin's Ledger", ["Orders for lantern oil, three crates of tonic, and a growing column of IOUs from Warden Hask.", "Beside it, in Tobin's round hand: \"If a Wellkeeper comes in, it is on the house. Do not tell them." + "\"" if not Data.quest_done("glow") else "Beside it, in Tobin's round hand: \"Paid in full by a friend with Glowleaves.\""])
		"hearth_maren":
			sparks(float(o["x"]), float(o["y"]) - 8.0, 0xffd27a, 8, 20.0)
			toast("Maren's lantern burns steady and warm.")
			Sfx.play("react")
		"inn":
			if int(State.data["gold"]) < 5:
				toast("The innkeeper laughs kindly: \"Five gold, or a good story.\"")
				Sfx.play("deny")
			else:
				State.data["gold"] = int(State.data["gold"]) - 5
				State.data["sa"] = area_id
				State.data["sx"] = 320.0
				State.data["sy"] = 272.0
				player.hp = float(player.max_hp)
				player.energy = float(Data.cfg.get("energyMax", 100))
				State.data["flags"]["inn_rests"] = int(State.data["flags"].get("inn_rests", 0)) + 1
				State.commit()
				ring_fx(320.0, 86.0, 0xffc46a, 46, true)
				sparks(320.0, 86.0, 0xffc46a, 16, 36.0)
				toast("You rest by the hearth. Fully healed. Progress saved.")
				Sfx.play("react")
		"bell":
			sparks(float(o["x"]), float(o["y"]) - 16.0, 0xffe4a0, 8, 22.0)
			ring_fx(float(o["x"]), float(o["y"]), 0xffe4a0, 42, false)
			if Data.quest_done("trial") or fl.get("boss2", false):
				toast("The yard bell rings clear and steady. Hask would approve.")
			else:
				toast("The yard bell rings across the arena.")
			Sfx.play("swap")
		"dummy":
			sparks(float(o["x"]), float(o["y"]) - 6.0, 0xd8c8a0, 6, 22.0)
			toast("The dummy wobbles and sheds straw.")
			Sfx.play("hit")
		"tide_crate_1", "tide_crate_2", "tide_crate_3":
			if fl.get(pid, false):
				toast("This marked crate is already recovered.")
				return
			fl[pid] = true
			State.add_gold(15)
			State.commit()
			sparks(float(o["x"]), float(o["y"]) - 6.0, 0xffd27a, 12, 26.0)
			ring_fx(float(o["x"]), float(o["y"]) - 6.0, 0xffd27a, 26, false)
			Sfx.play("swap")
			var crates := 0
			for ck in ["tide_crate_1", "tide_crate_2", "tide_crate_3"]:
				if fl.get(ck, false):
					crates += 1
			if menu != null:
				menu.say("Marked Crate", ["Bram's chalk mark flakes off the lid. Inside: salvage tools, oilcloth and 15 gold tucked in a tin.", "Salvage crates recovered: %d/3." % crates])
		"tidewatch_beacon":
			if fl.get("tidewatch_beacon", false):
				if menu != null:
					menu.say("Tidewatch Beacon", ["The beacon burns strong and steady. From here you can see the whole landing, and the far shore beyond."])
				return
			if player != null and player.el == "fire":
				fl["tidewatch_beacon"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), 0xffb45a, 20, 38.0)
				ring_fx(float(o["x"]), float(o["y"]), 0xffc46a, 46, true)
				Sfx.play("surge")
				toast("The Tidewatch beacon blazes to life.")
				if menu != null:
					menu.say("Tidewatch Beacon", ["A spark of Fire catches the old oil lamp. The beam sweeps out over the water, gold and steady.", "Ships will see Tidewatch from the far shore tonight."])
			else:
				if menu != null:
					menu.say("Tidewatch Beacon", ["The beacon tower is cold and dark, its oil lamp long dry. A spark of Fire would wake it."])
		"small_bell_1", "small_bell_2", "small_bell_3", "small_bell_4":
			if fl.get(pid, false):
				toast("The small bell is silent.")
				return
			fl[pid] = true
			State.commit()
			sparks(float(o["x"]), float(o["y"]) - 8.0, 0x9fe8ff, 12, 24.0)
			ring_fx(float(o["x"]), float(o["y"]) - 4.0, 0x9fe8ff, 30, false)
			Sfx.play("react")
			var bells_n := 0
			for bk in ["small_bell_1", "small_bell_2", "small_bell_3", "small_bell_4"]:
				if fl.get(bk, false):
					bells_n += 1
			toast("Small bell stilled (%d/4)." % bells_n)
		"bell_deeps_cistern":
			if menu != null:
				var cl: Array = []
				if fl.get("tide_heart", false):
					cl = ["The cistern water lies still as a mirror. For once, nothing rings beneath the city.", "Far above, the stair climbs back to the Sunken Ruins."]
				else:
					cl = ["The cistern water trembles with a slow, deep tolling. Something bronze waits below.", "The Tidebound Sentinel keeps the stair down. Earth cracks its shell; the Drowned Bell waits at the bottom."]
				menu.say("Cistern Water", cl)
		"tidewatch_dock":
			if menu != null:
				var dl: Array = []
				if fl.get("tide_heart", false):
					dl = ["Fen's ferry boat rests at the dock, ropes slack. The water is calm enough for the run to Saltmere soon.", "Fen is checking the hull and humming an old tide song."]
				else:
					dl = ["Fen's ferry boat knocks against the dock. The dockmaster keeps glancing toward the ruins, where the water still tolls.", "No crossing to Saltmere while the Drowned Bell rings."]
				menu.say("Ferry Dock", dl)
		"tidewatch_bunkhouse":
			if menu != null:
				var bl: Array = []
				if Data.quest_done("tidewatch"):
					bl = ["The bunkhouse has a new roof and clean bunks. A kettle steams over a small stove.", "A slate by the door reads: WELLKEEPER - BERTH 1, ALWAYS READY."]
				else:
					bl = ["The old bunkhouse leans on its beams. Bram has tarps ready, but he will not open it until the landing has its feet under it again.", "Three lost crates and a lit beacon would go a long way."]
				menu.say("Bunkhouse", bl)
		"saltwind_tidepool":
			if player != null and player.el == "water":
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8ff, 34, true)
				toast("The tide pool rings in bright circles.")
			elif player != null and player.el == "fire":
				sparks(float(o["x"]), float(o["y"]), 0xdff8ff, 8, 22.0)
				toast("Steam curls off the shallow water.")
			else:
				toast("Warm shallows ripple over the pale sand.")
			Sfx.play("react")
		"plot_1", "plot_2", "plot_3":
			if fl.get(pid, false):
				if menu != null:
					menu.say("Flooded Field", ["The salt crust is broken and the field drains back through the old furrows."])
				return
			if player != null and player.el == "earth":
				fl[pid] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]) - 4.0, 0x9fe8a0, 14, 26.0)
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8a0, 30, true)
				Sfx.play("react")
				var drained := 0
				for pk in ["plot_1", "plot_2", "plot_3"]:
					if fl.get(pk, false):
						drained += 1
				if menu != null:
					menu.say("Flooded Field", ["You break the salt crust with Earth. The sea drains back through the old furrows.", "Fields drained: %d/3." % drained])
			else:
				toast("The field is flooded with salt. Earth would break the crust.")
				Sfx.play("deny")
		"tide_1", "tide_2", "tide_3":
			if fl.get(pid, false):
				if menu != null:
					menu.say("Restless Tide Pool", ["The pool lies still and quiet."])
				return
			if player != null and player.el == "water":
				fl[pid] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8ff, 34, true)
				sparks(float(o["x"]), float(o["y"]), 0x9fe8ff, 12, 24.0)
				Sfx.play("react")
				var calmed := 0
				for tk in ["tide_1", "tide_2", "tide_3"]:
					if fl.get(tk, false):
						calmed += 1
				toast("The tide pool settles. (%d/3)" % calmed)
				if menu != null:
					menu.say("Restless Tide Pool", ["You calm the restless water with a thread of Water.", "Pools calmed: %d/3." % calmed])
			else:
				toast("The pool spits at your element. Water would calm it.")
				Sfx.play("deny")
		"mem_1":
			if fl.get("mem_1", false):
				if menu != null:
					menu.say("Wave Stone", ["The wave stone hums with the old water."])
				return
			if player != null and player.el == "water":
				fl["mem_1"] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8ff, 34, true)
				Sfx.play("react")
				toast("The wave stone wakes.")
				if menu != null:
					menu.say("Wave Stone", ["Water remembers water. The stone wakes and the old pattern holds."])
			else:
				toast("The wave stone remembers water. Touch it with Water.")
				Sfx.play("deny")
		"mem_2":
			if fl.get("mem_2", false):
				if menu != null:
					menu.say("Root Stone", ["The root stone is awake and steady."])
				return
			if player != null and player.el == "earth":
				fl["mem_2"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), 0x9fe8a0, 14, 26.0)
				Sfx.play("react")
				toast("The root stone wakes.")
				if menu != null:
					menu.say("Root Stone", ["Earth remembers earth. The stone wakes and the old pattern holds."])
			else:
				toast("The root stone remembers earth. Touch it with Earth.")
				Sfx.play("deny")
		"mem_3":
			if fl.get("mem_3", false):
				if menu != null:
					menu.say("Gale Stone", ["The gale stone breathes with the old wind."])
				return
			if player != null and player.el == "wind":
				fl["mem_3"] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0xeafff5, 30, false)
				Sfx.play("react")
				toast("The gale stone wakes.")
				if menu != null:
					menu.say("Gale Stone", ["Wind remembers wind. The stone wakes and the old pattern holds."])
			else:
				toast("The gale stone remembers wind. Touch it with Wind.")
				Sfx.play("deny")
		"basin_water":
			if fl.get("basin_water", false):
				if menu != null:
					menu.say("Wave Basin", ["The wave basin is full."])
				return
			if player != null and player.el == "water":
				fl["basin_water"] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8ff, 40, true)
				Sfx.play("react")
				toast("The wave basin drinks the water.")
				if fl.get("basin_water", false) and fl.get("basin_earth", false) and fl.get("basin_wind", false):
					fl["sr_upper_open"] = true
					State.commit()
					popup(float(o["x"]), float(o["y"]) - 48.0, "HALL DRAINED", "#9fe8ff", 15)
					toast("All three basins are full. The sanctum tide gate opens.")
					flash(Color(0.5, 0.85, 1.0), 0.2)
					Sfx.play("surge")
			else:
				toast("The wave basin drinks only water. Touch it with Water.")
				Sfx.play("deny")
		"basin_earth":
			if fl.get("basin_earth", false):
				if menu != null:
					menu.say("Root Basin", ["The root basin is full."])
				return
			if player != null and player.el == "earth":
				fl["basin_earth"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), 0x9fe8a0, 16, 30.0)
				Sfx.play("react")
				toast("The root basin drinks the earth.")
				if fl.get("basin_water", false) and fl.get("basin_earth", false) and fl.get("basin_wind", false):
					fl["sr_upper_open"] = true
					State.commit()
					popup(float(o["x"]), float(o["y"]) - 48.0, "HALL DRAINED", "#9fe8ff", 15)
					toast("All three basins are full. The sanctum tide gate opens.")
					flash(Color(0.5, 0.85, 1.0), 0.2)
					Sfx.play("surge")
			else:
				toast("The root basin drinks only earth. Touch it with Earth.")
				Sfx.play("deny")
		"basin_wind":
			if fl.get("basin_wind", false):
				if menu != null:
					menu.say("Mist Basin", ["The mist basin is full."])
				return
			if player != null and player.el == "wind":
				fl["basin_wind"] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0xeafff5, 34, false)
				Sfx.play("react")
				toast("The mist basin drinks the wind.")
				if fl.get("basin_water", false) and fl.get("basin_earth", false) and fl.get("basin_wind", false):
					fl["sr_upper_open"] = true
					State.commit()
					popup(float(o["x"]), float(o["y"]) - 48.0, "HALL DRAINED", "#9fe8ff", 15)
					toast("All three basins are full. The sanctum tide gate opens.")
					flash(Color(0.5, 0.85, 1.0), 0.2)
					Sfx.play("surge")
			else:
				toast("The mist basin drinks only wind. Touch it with Wind.")
				Sfx.play("deny")
		"rune_water":
			if fl.get("rune_water", false):
				if menu != null: menu.say("Wave Rune", ["The wave rune is already awake."])
				return
			if player != null and player.el == "water":
				fl["rune_water"] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8ff, 30, true)
				Sfx.play("react")
				toast("The wave rune wakes.")
				if fl.get("rune_water", false) and fl.get("rune_earth", false) and fl.get("rune_wind", false):
					fl["sr_deep_open"] = true
					State.commit()
					popup(float(o["x"]), float(o["y"]) - 46.0, "CURRENTS WOKEN", "#bfeaff", 15)
					toast("The three rightful currents wake. The core stair opens.")
					flash(Color(0.5, 0.8, 1.0), 0.2)
					Sfx.play("surge")
			else:
				toast("The wave rune remembers water. Touch it with Water.")
				Sfx.play("deny")
		"rune_earth":
			if fl.get("rune_earth", false):
				if menu != null: menu.say("Root Rune", ["The root rune is already awake."])
				return
			if player != null and player.el == "earth":
				fl["rune_earth"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), 0x9fe8a0, 14, 26.0)
				Sfx.play("react")
				toast("The root rune wakes.")
				if fl.get("rune_water", false) and fl.get("rune_earth", false) and fl.get("rune_wind", false):
					fl["sr_deep_open"] = true
					State.commit()
					popup(float(o["x"]), float(o["y"]) - 46.0, "CURRENTS WOKEN", "#bfeaff", 15)
					toast("The three rightful currents wake. The core stair opens.")
					flash(Color(0.5, 0.8, 1.0), 0.2)
					Sfx.play("surge")
			else:
				toast("The root rune remembers earth. Touch it with Earth.")
				Sfx.play("deny")
		"rune_wind":
			if fl.get("rune_wind", false):
				if menu != null: menu.say("Gale Rune", ["The gale rune is already awake."])
				return
			if player != null and player.el == "wind":
				fl["rune_wind"] = true
				State.commit()
				ring_fx(float(o["x"]), float(o["y"]), 0xeafff5, 30, false)
				Sfx.play("react")
				toast("The gale rune wakes.")
				if fl.get("rune_water", false) and fl.get("rune_earth", false) and fl.get("rune_wind", false):
					fl["sr_deep_open"] = true
					State.commit()
					popup(float(o["x"]), float(o["y"]) - 46.0, "CURRENTS WOKEN", "#bfeaff", 15)
					toast("The three rightful currents wake. The core stair opens.")
					flash(Color(0.5, 0.8, 1.0), 0.2)
					Sfx.play("surge")
			else:
				toast("The gale rune remembers wind. Touch it with Wind.")
				Sfx.play("deny")
		"rune_fire":
			if fl.get("rune_fire", false):
				if menu != null: menu.say("Ember Rune", ["The ember rune burns and the hall groans."])
				return
			if player != null and player.el == "fire":
				fl["rune_fire"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), 0xffb45a, 16, 30.0)
				Sfx.play("react")
				toast("The ember rune burns. The hall turns over.")
			else:
				toast("The ember rune waits for fire.")
				Sfx.play("deny")
		"crack":
			if fl.get("sr_hidden_open", false):
				if menu != null:
					menu.say("Cracked Sea-Wall", ["The sea-wall is broken. The Hidden Quarter lies beyond."])
				return
			if player != null and player.el == "earth":
				fl["crack"] = true
				fl["sr_hidden_open"] = true
				State.commit()
				sparks(float(o["x"]), float(o["y"]), 0x9fe8a0, 18, 32.0)
				ring_fx(float(o["x"]), float(o["y"]), 0x9fe8a0, 36, true)
				popup(float(o["x"]), float(o["y"]) - 46.0, "SEA-WALL CRACKED", "#9fe8ff", 15)
				toast("The cracked sea-wall gives. The Hidden Quarter opens.")
				flash(Color(0.5, 0.85, 1.0), 0.2)
				Sfx.play("surge")
				if menu != null:
					menu.say("Cracked Sea-Wall", ["Earth splits the old sea-wall. A narrow stair spirals down into the Hidden Quarter."])
			else:
				toast("The sea-wall is cracked but stubborn. Earth would break it.")
				Sfx.play("deny")
		"harbor_clue":
			if not fl.get("harbor_clue", false):
				fl["harbor_clue"] = true
				fl["sr_clue_harbor"] = true
				State.commit()
			if State.data.get("quests", {}).get("sr_market", {}).get("s", "") == "active" and not fl.get("sr_wg_harbor", false):
				fl["sr_wg_harbor"] = true
				State.data["items"]["waterglass"] = int(State.data["items"].get("waterglass", 0)) + 1
				State.commit()
				toast("You pry a shard of waterglass from the old stone. (+1 waterglass)")
			if menu != null:
				menu.say("Harbor Ledger", ["The ledger lists every ship that left Nerathis the night the Tidewarden vanished. One entry is missing, and the tide mark beside it is wrong.", "Clue found. Captain Orla will want to hear this."])
		"library_table":
			if not fl.get("library_table", false):
				fl["library_table"] = true
				fl["sr_clue_thal"] = true
				State.commit()
			if State.data.get("quests", {}).get("sr_market", {}).get("s", "") == "active" and not fl.get("sr_wg_library", false):
				fl["sr_wg_library"] = true
				State.data["items"]["waterglass"] = int(State.data["items"].get("waterglass", 0)) + 1
				State.commit()
				toast("A shard of waterglass glints between the pages. (+1 waterglass)")
			if menu != null:
				menu.say("Tide Chronicle", ["The chronicle of old Nerathis lies open on the table. The scribes wrote of three wells and a crown that never came back from the deep.", "Archivist Thal nods: read it well, Wellkeeper."])
		"market_shop":
			if not fl.get("market_shop", false):
				fl["market_shop"] = true
				fl["sr_clue_mira"] = true
				State.commit()
			if State.data.get("quests", {}).get("sr_market", {}).get("s", "") == "active" and not fl.get("sr_wg_market", false):
				fl["sr_wg_market"] = true
				State.data["items"]["waterglass"] = int(State.data["items"].get("waterglass", 0)) + 1
				State.commit()
				toast("Mira presses a shard of waterglass into your hand. (+1 waterglass)")
			if menu != null:
				menu.say("Mira's Market Stall", ["Mira's stall smells of salt and lamp oil. She remembers the Tidewarden's last walk to the fountain, pale as a pearl.", "Clue found. Tell Captain Orla what you learned."])
		"council_oath":
			if menu != null:
				menu.say("Council Oath", ["The Council of Nerathis swears to keep the market fair, the harbor open and the old stair quiet.", "Chancellor Vessa watches you read it and says nothing."])
		"nerathis_library":
			if menu != null:
				menu.say("Library of Tides", ["Shelves of salt-stained books and pressed sea-flowers. Archivist Thal keeps the chronicle open for any who ask."])
		"smith_forge":
			if Data.quest_done("sr_smith"):
				if menu != null: menu.say("Brannoch's Forge", ["The forge is warm and the guard's armor is shod. Bring me work, or bring me news."])
				return
			if menu != null:
				menu.say("Brannoch's Forge", ["The forge breathes again thanks to the new tide-vent, but the old sea-iron stock is gone.", "Three pieces: one in Oldwater, two in the Drowned Sanctum. Do not touch sea-iron barehanded."])
		"inn_nera":
			if int(State.data["gold"]) < 5:
				toast("The innkeeper laughs kindly: \"Five gold, or a good story.\"")
				Sfx.play("deny")
			else:
				State.data["gold"] = int(State.data["gold"]) - 5
				State.data["sa"] = area_id
				State.data["sx"] = 1208.0
				State.data["sy"] = 630.0
				player.hp = float(player.max_hp)
				player.energy = float(Data.cfg.get("energyMax", 100))
				State.commit()
				ring_fx(1208.0, 600.0, 0xffc46a, 46, true)
				sparks(1208.0, 600.0, 0xffc46a, 16, 36.0)
				toast("You rest at the Drowned Lamp. Fully healed. Progress saved.")
				Sfx.play("react")
		"pearl_shop":
			if menu != null:
				menu.say("Pearlhaven Wares", ["Pearls, salt-cured fish and a few fair bargains. Pearlhaven runs on trust and good scales."])
		"pearl_auction":
			if State.data.get("quests", {}).get("sr_pearls", {}).get("s", "") == "active" and not fl.get("sr_pearl_auction", false):
				fl["sr_pearl_auction"] = true
				State.data["items"]["tidepearl"] = int(State.data["items"].get("tidepearl", 0)) + 1
				State.commit()
				toast("A black pearl rolls out of the sealed lot. (+1 tide pearl)")
			if menu != null:
				menu.say("Sealed Pearl Lot", ["The lot holds a single black pearl that throws no light at all. Broker Jessa will pay well for it."])
		"hq_shop":
			if not fl.get("hq_shop", false):
				fl["hq_shop"] = true
				fl["sr_smuggle_1"] = true
				State.commit()
			if menu != null:
				menu.say("Hidden Quarter Stall", ["The quarter shares what it keeps. No prices, no ledgers, no questions."])
		"hq_lantern":
			if not fl.get("hq_lantern", false):
				fl["hq_lantern"] = true
				fl["sr_smuggle_2"] = true
				State.commit()
			if menu != null:
				menu.say("Tide-Lantern", ["The lantern burns with a slow blue light. It shows the old stairs under the harbor wall."])
		_:
			pass

# Stage 46: the rune-pylon puzzles. A correct press wakes that pylon; a wrong press
# dims every pylon and clears the sequence. Nothing hurts Ayla and nothing else resets.
func _pylon_use(o: Dictionary) -> void:
	var pr: Dictionary = o["prop"]
	var pid := str(pr["id"])
	var fl: Dictionary = State.data["flags"]
	var solved_flag := "ed_vent_order" if pid.ends_with("_1") else "ed_tally_lock"
	if fl.get(solved_flag, false):
		if menu != null:
			menu.say("Rune Pylon", ["The pylon glows steady. Its rune has done its work and the seal is open."])
		return
	var el := _r3_el(pid)
	var pel := str(player.el) if player != null else ""
	if pel != el:
		toast("The %s pylon does not answer your %s. Answer it with %s." % [str(Data.el[el]["name"]), str(Data.el.get(pel, {"name": "touch"})["name"]), str(Data.el[el]["name"])])
		Sfx.play("deny")
		return
	var want: Array = R3_ORDERS.get(area_id, [])
	r3_seq.append(el)
	var ok := r3_seq.size() <= want.size()
	if ok:
		for i in r3_seq.size():
			if str(r3_seq[i]) != str(want[i]):
				ok = false
	if not ok:
		r3_seq.clear()
		_dim_pylons()
		popup(float(o["x"]), float(o["y"]) - 46.0, "WRONG ORDER - RESET", "#ffd0a0", 13)
		toast("The runes dim and wake again. Read the tally, then start over.")
		Sfx.play("deny")
		return
	var col := int(R3_ELEM_COL.get(el, 0xffffff))
	var sp = r3_sprites.get(pid, null)
	if sp != null and is_instance_valid(sp):
		sp.modulate = Data.color_of(col, 1.0)
	sparks(float(o["x"]), float(o["y"]) - 16.0, col, 12, 26.0)
	ring_fx(float(o["x"]), float(o["y"]) - 10.0, col, 26, true)
	Sfx.play("react")
	if r3_seq.size() < want.size():
		toast("The %s rune wakes (%d/%d)." % [str(Data.el[el]["name"]), r3_seq.size(), want.size()])
		return
	fl[solved_flag] = true
	r3_seq.clear()
	State.commit()
	if area_id == "emberfall_mine":
		_open_gate("ed_vent_seal")
		popup(float(o["x"]), float(o["y"]) - 46.0, "EAST SEAL OPEN", "#ffe0a0", 15)
		toast("Cool the breath, break the stone, sweep the dust. The east seal grinds open.")
	else:
		_open_gate("ed_tally_lock")
		popup(float(o["x"]), float(o["y"]) - 46.0, "VAULT GATE OPEN", "#ffe0a0", 15)
		toast("Stone, steel, dust. The vault gate grinds open.")
	flash(Color(1.0, 0.78, 0.42), 0.18)
	shake(160.0, 0.005)
	Sfx.play("surge")

# ================================================================== NPC talk / quests
func talk(id: String) -> void:
	var S: Dictionary = Data.dialogue.get(id, {})
	if S.is_empty():
		return
	if id == "maren" and Data.quest_done("flicker") and Timeline.get_choice("vane_stance") == "" and not State.data["flags"].get("s19_vane_done", false):
		_open_vane_talk()
		return
	if id == "tobin":
		if menu != null:
			menu.choose("Tobin the Peddler", "Fresh potions, fine lanterns, questionable gossip!", [
				["Browse wares", func(): if menu != null: menu.show_shop()],
				["Any work for me?", func(): _talk_quest_menu(id)],
				["Heard anything?", func(): if menu != null: menu.say("Tobin", Data.lore_lines("tobin"))],
				["Bye", func(): pass],
			])
	else:
		var topic := str(Data.LORE_BASE.get(id, {}).get("topic", "the road"))
		var fl2: Dictionary = State.data["flags"]
		var opts2: Array = []
		if str(S.get("q", "")) != "":
			opts2.append(["Quests", func(): _talk_quest_menu(id)])
		# Stage 43: Region 2 quest topics for Sera once the pearls and the Bell are settled.
		if id == "sera":
			if Data.quest_done("pearls") and not Data.quest_done("waterheart"):
				opts2.append(["Ask about the Drowned Bell", func(): _talk_quest_menu("sera_waterheart")])
			if bool(fl2.get("tide_heart", false)) and not Data.quest_done("bells"):
				opts2.append(["Ask about the small bells", func(): _talk_quest_menu("sera_bells")])
		# Stage 46: Ashe's main Emberdeep quest opens once the forge is lit.
		if id == "ashe" and Data.quest_done("embers") and not Data.quest_done("fireheart"):
			opts2.append(["Ask about the Warden's heart", func(): _talk_quest_menu("ashe_fireheart")])
		# Stage 42: Region 1 story and side topics (the original topics stay first).
		if id == "maren" and Data.quest_done("flicker") and fl2.get("s19_vane_done", false) and Timeline.get_choice("vane_stance") != "":
			opts2.append(["Ask about the old promise", func(): _open_promises_topic()])
		if id == "maren" and fl2.get("boss1", false):
			opts2.append(["Ask about her garden", func(): _talk_quest_menu("maren_garden")])
		if id == "pip" and not Data.quest_done("secret") and not State.data["quests"].has("secret"):
			pass
		if id == "pip" and not Data.quest_done("nooks"):
			opts2.append(["Ask about lost things", func(): _talk_quest_menu("pip_nooks")])
		opts2.append(["Ask about " + topic, func(): if menu != null: menu.say(str(S["who"]), Data.lore_lines(id))])
		opts2.append(["Bye", func(): pass])
		if menu != null:
			menu.choose(str(S["who"]), "What would you like to talk about?", opts2)

func _open_vane_talk() -> void:
	State.data["flags"]["s19_vane_done"] = true
	State.commit()
	var lines := ["The spiral eye on the Gloomroot was no accident. Orsolo Vane means to drain every Well to open the Veil Gate.", "When the Order comes for the Water and the Fire, he may come himself. Ayla... when you face him, what will you hold to?"]
	if menu != null:
		menu.say("Elder Maren", lines, func(): _vane_choose(), "serious")

func _vane_choose() -> void:
	var opts: Array = []
	for k in Data.stances.keys():
		opts.append([Data.stances[k]["label"], func(): _pick_stance(k)])
	if menu != null:
		menu.choose("Elder Maren", "What will you hold to when you face Orsolo Vane?", opts, true, "worried")

func _pick_stance(k: String) -> void:
	Timeline.record_choice("vane_stance", k, {"area": area_id})
	if menu != null:
		menu.say("Elder Maren", [str(Data.stances[k]["reply"])], func(): _talk_quest_menu("maren"), "happy" if k == "words" else "serious")

# Stage 42: Maren's main interlude "Promises of the Hollow".
func _open_promises_topic() -> void:
	_talk_quest_menu("maren_promises")

func _maren_trust_choose() -> void:
	if menu == null:
		return
	menu.choose("Elder Maren", "What will you make of the old promise, Ayla?", [
		["Forgive her. The past is not yours to carry.", func(): _pick_maren_trust("forgive")],
		["Carry it together. Ask her to stand with you.", func(): _pick_maren_trust("together")],
		["You should have trusted the Hollow. I will not forget.", func(): _pick_maren_trust("harsh")],
	], true, "serious")

func _pick_maren_trust(k: String) -> void:
	Timeline.record_choice("maren_trust", k, {"area": area_id})
	State.commit()
	var replies := {
		"forgive": "Forgive... I did not expect that word today. Thank you, Ayla. I will try to deserve it.",
		"together": "Together, then. The old order asked one Wellkeeper to carry the world. You ask for a hand. That is wiser.",
		"harsh": "You are right to be angry. The Hollow paid for our fear. Carry that anger where it does good.",
	}
	var ex := "happy" if k == "forgive" else ("serious" if k == "harsh" else "happy")
	if menu != null:
		menu.say("Elder Maren", [str(replies.get(k, ""))], func(): _promises_finish(), ex)

func _promises_finish() -> void:
	if Data.quest_goal("promises")["ok"] and State.data["quests"].get("promises", {}).get("s", "") == "active":
		_turn_in("promises")

# Stage 38: the expression each quest giver wears in the cinematic dialogue.
const QUEST_EXPR := {"maren": "serious", "tobin": "happy", "pip": "happy", "hask": "serious", "sera": "worried", "ashe": "worried", "ayla": "serious",
	"sera_waterheart": "worried", "sera_bells": "worried", "bram_tidewatch": "serious", "dockmaster_fen": "serious",
	"gatewatch_orrin": "serious", "foreman_dalk": "serious", "rilla": "neutral", "ashe_fireheart": "worried"}

func _talk_quest_menu(id: String) -> void:
	var S: Dictionary = Data.dialogue.get(id, {})
	var q := str(S["q"])
	var st = State.data["quests"].get(q, null)
	var Q: Dictionary = Data.quest_meta(q)
	var ex := str(QUEST_EXPR.get(id, ""))
	if q == "" or S.is_empty():
		if menu != null:
			menu.say(str(S.get("who", "")), Data.after_lines(id))
		return
	# Stage 43: Bram only asks for help once the Drowned Bell is quiet.
	if id == "bram_tidewatch" and st == null and not State.data["flags"].get("tide_heart", false):
		if menu != null:
			menu.say(str(S["who"]), ["The bell under the ruins still tolls. No one rebuilds a landing while the water is angry.", "Quiet the Drowned Bell first, and I will have a proper job for you."], Callable(), "worried")
		return
	# Stage 46: Dalk needs a lit forge; Rilla needs the vault road cleared.
	if id == "foreman_dalk" and st == null and not Data.quest_done("embers"):
		if menu != null:
			menu.say(str(S["who"]), ["The forge is cold and the crew is scattered. Light it first, then come and complain to me."], Callable(), "worried")
		return
	if id == "rilla" and st == null and not State.data["flags"].get("emberfall_cleared", false):
		if menu != null:
			menu.say(str(S["who"]), ["No use hunting tokens while the Slag Warden holds the vault road. Drop it first, then I will tell you what the crew lost."], Callable(), "worried")
		return
	if st == null:
		if menu != null:
			menu.say(str(S["who"]), S["offer"], func(): _quest_choose(id), ex)
	elif st is Dictionary and st.get("s", "") == "active" and not bool(Data.quest_goal(q)["ok"]):
		if menu != null:
			menu.say(str(S["who"]), S["active"], Callable(), "worried")
	elif st is Dictionary and st.get("s", "") == "active":
		if menu != null:
			menu.say(str(S["who"]), S["done"], func(): _turn_in(q), "happy")
	else:
		if menu != null:
			menu.say(str(S["who"]), Data.after_lines(id))

func _quest_choose(id: String) -> void:
	var S: Dictionary = Data.dialogue.get(id, {})
	var q := str(S["q"])
	if menu != null:
		menu.choose(str(S["who"]), str(S["ask"]), [
			["Accept", func(): _accept_quest(id)],
			["Later", func(): _defer_quest(id)],
		], true, str(QUEST_EXPR.get(id, "")))

func _accept_quest(id: String) -> void:
	var S: Dictionary = Data.dialogue.get(id, {})
	var q := str(S["q"])
	var already: bool = State.data["quests"].has(q)
	Timeline.record_choice("quest_" + q, "accepted", {"area": area_id})
	if not already:
		State.data["quests"][q] = {"s": "active", "base": int(State.data["kills"])}
		State.commit()
		toast("New quest: " + str(Data.quest_meta(q)["n"]))
		Sfx.play("react")
	if q == "promises":
		_promises_finish() if Timeline.get_choice("maren_trust") != "" else _maren_trust_choose()

func _defer_quest(id: String) -> void:
	var S: Dictionary = Data.dialogue.get(id, {})
	var q := str(S["q"])
	Timeline.record_choice("quest_" + q, "deferred", {"area": area_id})

func _turn_in(id: String) -> void:
	if Data.quest_done(id):
		return
	var Q: Dictionary = Data.quest_meta(id)
	var rew: Dictionary = Q.get("rew", {})
	if Q.has("take"):
		for k in Q["take"].keys():
			State.data["items"][k] = int(State.data["items"].get(k, 0)) - int(Q["take"][k])
			if int(State.data["items"][k]) <= 0:
				State.data["items"].erase(k)
	State.data["gold"] = int(State.data["gold"]) + int(rew.get("gold", 0))
	if rew.has("eq"):
		State.give_item(str(rew["eq"]))
	if rew.has("item"):
		State.data["items"][rew["item"]] = int(State.data["items"].get(rew["item"], 0)) + int(rew.get("cnt", 1))
	if State.data["quests"].has(id):
		State.data["quests"][id]["s"] = "done"
	else:
		State.data["quests"][id] = {"s": "done", "base": 0}
	State.commit()
	Timeline.record_event("quest_done_" + id)
	_award_xp(60, player.position if player != null else Vector2.ZERO)
	toast("Quest complete: " + str(Q["n"]) + "  +" + str(int(rew.get("gold", 0))) + " gold")
	Sfx.play("surge")
	if id == "flicker":
		schedule(900.0, func():
			if menu != null:
				menu.say("Chapter 1 complete", Data.FAREWELL_EARTH, Callable(), "", "Chapter 1 Complete"))
	elif id == "nooks":
		schedule(500.0, func():
			if menu != null:
				menu.say("Pip", ["The map is finished! Every hidden nook in the Hollow is on it. Keep a copy: hidden things will glimmer from farther away now."], Callable(), "happy"))
	elif id == "garden":
		schedule(500.0, func():
			if menu != null:
				menu.say("Elder Maren", ["The herb bed is awake, and you carry my old hearth pendant now. It keeps a body warm."], Callable(), "happy"))
	elif id == "promises":
		schedule(500.0, func():
			if menu != null:
				menu.say("Elder Maren", ["That is the promise you carry. Not ours, and not his. Yours."], Callable(), "happy"))
	elif id == "waterheart":
		schedule(500.0, func():
			if menu != null:
				menu.say("Archivist Sera", ["The Tidal Heart is yours, and the Tidecaller Crest with it. The water in your blood answers it - your Tidal Wave gains one more crest.", "The Drowned Bell is quiet. Come to Tidewatch when you are ready; a landing is waiting to be rebuilt."], Callable(), "happy"))
	elif id == "tidewatch":
		schedule(500.0, func():
			if menu != null:
				menu.say("Bram Tidewatch", ["Crates found and the beacon lit. Tidewatch has its feet under it again. The bunkhouse is open and the shop is stocked.", "Take the compass and the potions. You always have a berth here, Wellkeeper."], Callable(), "happy"))
	elif id == "locket":
		schedule(500.0, func():
			if menu != null:
				menu.say("Dockmaster Fen", ["The locket stays with me now. Take the old record to Sera - she is collecting the names of the drowned.", "Some things should not be forgotten."], Callable(), "happy"))
	elif id == "bells":
		schedule(500.0, func():
			if menu != null:
				menu.say("Archivist Sera", ["Four small bells, all silent. The ruins are quiet enough to hear rain on the old gate now.", "Take the Hushed Bell and the tonics. The city can rest."], Callable(), "happy"))
	elif id == "watchfire":
		schedule(500.0, func():
			if menu != null:
				menu.say("Gatewatch Orrin", ["Three braziers, three flames. I had forgotten how far the light reaches.", "The count is done. Take this, and keep your lantern low."], Callable(), "serious"))
	elif id == "fireheart":
		schedule(500.0, func():
			if menu != null:
				menu.say("Ashe the Forgekeeper", ["The Fireheart beats steady in your hand. The Fire Well answered you the day you took it back.", "And the Order's siphon is silent. Whatever comes next, it comes in the light."], Callable(), "happy"))
	elif id == "siphon":
		schedule(500.0, func():
			if menu != null:
				menu.say("Foreman Dalk", ["Three stones drowned and the deep is quiet at last. I can hear my own hammer again.", "Take the Emberglass Charm. You have a place at this forge, Wellkeeper."], Callable(), "happy"))
	elif id == "miners":
		schedule(500.0, func():
			if menu != null:
				menu.say("Rilla", ["All three tokens, and one of them from past the vault gate. The crew will talk about you for a season.", "Take the Miners' Lantern. It throws light on everything, even the things that hide."], Callable(), "happy"))

# ================================================================== frame update
func _physics_process(delta: float) -> void:
	var dms := delta * 1000.0
	now_ms += dms
	_ensure_layers()
	# camera follow / shake
	if player != null and not interior:
		cam.position = player.position
	elif interior:
		cam.position = Vector2(area_w * 0.5, area_h * 0.5)
	if now_ms < shake_until:
		var k := (shake_until - now_ms) / shake_dur
		cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amp * 80.0 * k
	else:
		cam.offset = Vector2.ZERO
		shake_amp = 0.0
	_handle_ui_hotkeys()
	var blocked: bool = ui_open
	if blocked:
		if player != null:
			player.velocity = Vector2.ZERO
		_update_fx()
		return
	_run_timers(now_ms)
	if player == null:
		return
	# controls -> player
	_apply_keyboard_input()
	if use_pressed:
		use_pressed = false
		if near != null and now_ms - last_interact_ms >= 350.0:
			last_interact_ms = now_ms
			interact(near)
	player.joystick_override = joystick_vec
	player.step(dms)
	if player.dead:
		_update_fx()
		check_world_waves()
		return
	check_world()
	# npcs
	for n: Node in npcs:
		if is_instance_valid(n):
			n.step(dms)
	# enemies
	for e: Node in enemies.duplicate():
		if is_instance_valid(e):
			e.step(dms)
	_separate_enemies(dms)
	_update_shots(dms, now_ms)
	_update_hazards(now_ms)
	_update_fx()
	check_world_waves()
	if hud != null:
		hud.sync_world(self)

func check_world_waves() -> void:
	if wave_busy and now_ms >= wave_next:
		if not player.dead:
			start_wave()
		else:
			wave_busy = false
	if area.get("arena", false) and not wave_busy:
		var any_alive := false
		for e: Node in enemies:
			if is_instance_valid(e) and not e.dying:
				any_alive = true
				break
		if not any_alive and not changing:
			wave_busy = true
			wave_next = now_ms + 1800.0

func _separate_enemies(delta_ms: float) -> void:
	# Stage 17: light pack separation so monsters never collapse into one blob
	var alive: Array = []
	for e: Node in enemies:
		if is_instance_valid(e) and not e.dying:
			alive.append(e)
	for i: int in alive.size():
		for j in range(i + 1, alive.size()):
			var a = alive[i]
			var b = alive[j]
			var dv: Vector2 = b.position - a.position
			var dd := dv.length()
			var min_d: float = float(a.r) + float(b.r)
			if dd > 0.01 and dd < min_d:
				var push: Vector2 = dv / dd * (min_d - dd) * 0.5
				if not a.boss:
					a.position -= push
				if not b.boss:
					b.position += push

func _handle_ui_hotkeys() -> void:
	if menu == null:
		return
	var keys := {"bag": KEY_B, "log": KEY_I, "map": KEY_M, "close": KEY_ESCAPE}
	var acts := {"bag": "menu_bag", "log": "menu_log", "map": "menu_map"}
	for key_name in keys.keys():
		var code: int = int(keys[key_name])
		var down := Input.is_key_pressed(code) or (acts.has(key_name) and Input.is_action_pressed(str(acts[key_name])))
		var was: bool = bool(ui_key_held.get(key_name, false))
		ui_key_held[key_name] = down
		if not down or was:
			continue
		match str(key_name):
			"close":
				if menu.is_open():
					menu.close()
			"bag":
				if menu.is_open():
					menu.close()
				menu.show_inventory()
			"log":
				if menu.is_open():
					menu.close()
				menu.show_log()
			"map":
				if menu.is_open():
					menu.close()
				menu.show_map()

func _apply_keyboard_input() -> void:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("move_right"):
		v.x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("move_left"):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("move_down"):
		v.y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("move_up"):
		v.y -= 1.0
	if v.length() > 1.0:
		v = v.normalized()
	player.move_input = v if joystick_vec.length() < 0.1 else joystick_vec
	if menu != null and menu.is_open():
		return
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J) or Input.is_action_pressed("attack"):
		player.queued["attack"] = true
	if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_K) or Input.is_action_pressed("dodge"):
		player.queued["dodge"] = true
	if Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_C) or Input.is_action_pressed("jump"):
		player.queued["jump"] = true
	if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_L) or Input.is_action_pressed("special"):
		player.queued["special"] = true
	if Input.is_key_pressed(KEY_Q) or Input.is_action_just_pressed("switch"):
		player.queued["switch"] = (player.el_idx + 1) % 4
	if Input.is_key_pressed(KEY_1):
		player.queued["switch"] = 0
	if Input.is_key_pressed(KEY_2):
		player.queued["switch"] = 1
	if Input.is_key_pressed(KEY_3):
		player.queued["switch"] = 2
	if Input.is_key_pressed(KEY_4):
		player.queued["switch"] = 3
	if Input.is_key_pressed(KEY_H) or Input.is_action_pressed("heal"):
		if not player.queued.get("heal_held", false):
			player.use_potion()
		player.queued["heal_held"] = true
	else:
		player.queued["heal_held"] = false
	if Input.is_key_pressed(KEY_T) or Input.is_action_pressed("tonic"):
		if not player.queued.get("tonic_held", false):
			player.use_tonic()
		player.queued["tonic_held"] = true
	else:
		player.queued["tonic_held"] = false
	if Input.is_key_pressed(KEY_F) or Input.is_action_pressed("interact"):
		if not player.queued.get("use_held", false):
			use_pressed = true
		player.queued["use_held"] = true
	else:
		player.queued["use_held"] = false
	if Input.is_key_pressed(KEY_R) and player.dead:
		retry()

func retry() -> void:
	State.data["carry"] = 0
	load_area(area_id, [spawn.x, spawn.y])

func _update_fx() -> void:
	var dms: float = clampf(now_ms - _fx_last_ms, 0.0, 50.0)
	_fx_last_ms = now_ms
	# sprite animations
	for i in range(_fx_anims.size() - 1, -1, -1):
		var q: Dictionary = _fx_anims[i]
		var age: float = now_ms - float(q["t0"])
		var node = q["node"]
		if not is_instance_valid(node):
			_fx_anims.remove_at(i)
			continue
		if age < 0.0:
			node.z_index = _fx_z_for(str(q.get("z_mode", "")), int(q.get("depth", 0)), int(q.get("dz", 0)))
			continue
		var k: float = age / float(q["dur"])
		if k >= 1.0:
			node.queue_free()
			_fx_anims.remove_at(i)
			continue
		_pose_fx_anim(q, k)
	# particles
	for i in range(_fx_parts.size() - 1, -1, -1):
		var q2: Dictionary = _fx_parts[i]
		var sp = q2["node"]
		if not is_instance_valid(sp):
			_fx_parts.remove_at(i)
			continue
		_update_fx_part(q2, dms)
		if float(q2["age"]) >= float(q2["life"]):
			_fx_parts.remove_at(i)

# ================================================================== ambience (Stage 22)
func _build_ambient() -> void:
	# Lightweight drifting particles built from existing art: fireflies, motes, embers, leaves.
	match area_id:
		"village":
			_add_particles("lf_glow", 14, 6.0, Color(1.0, 0.85, 0.5, 0.5), Vector2(0.0, -10.0), 0.07, 0.15, 16.0)
			_add_particles("lf_leaf", 6, 8.0, Color(0.85, 0.9, 0.6, 0.55), Vector2(14.0, 10.0), 0.16, 0.24, 10.0)
			for lp in [[332, 232], [726, 232], [280, 360], [560, 360]]:
				var gl := _add_sprite(deco_layer, "lf_glow", float(lp[0]), float(lp[1]) - 18.0)
				if gl != null:
					gl.modulate = Color(1.0, 0.8, 0.45, 0.22)
					gl.scale = Vector2(0.8, 0.8)
		"forest":
			_add_particles("spark", 20, 4.5, Color(0.72, 1.0, 0.55, 0.8), Vector2(0.0, -6.0), 0.12, 0.22, 18.0)
			_add_particles("lf_leaf", 10, 7.5, Color(0.55, 0.85, 0.5, 0.6), Vector2(18.0, 12.0), 0.2, 0.3, 10.0)
			for mp in [[360, 455], [880, 610]]:
				var mg := _add_sprite(deco_layer, "lf_glow", float(mp[0]), float(mp[1]) - 6.0)
				if mg != null:
					mg.modulate = Color(0.55, 0.95, 0.6, 0.22)
					mg.scale = Vector2(0.9, 0.6)
		"ruins":
			_add_particles("lf_glow", 18, 7.0, Color(0.55, 0.8, 1.0, 0.42), Vector2(8.0, -3.0), 0.1, 0.22, 12.0)
			for pp in [[740, 125], [290, 555]]:
				var pg := _add_sprite(deco_layer, "lf_glow", float(pp[0]), float(pp[1]))
				if pg != null:
					pg.modulate = Color(0.5, 0.8, 1.0, 0.22)
					pg.scale = Vector2(1.6, 0.7)
		"caves":
			_add_particles("spark", 22, 4.0, Color(1.0, 0.55, 0.25, 0.85), Vector2(0.0, -26.0), 0.14, 0.26, 22.0)
			_add_particles("lf_glow", 8, 6.0, Color(1.0, 0.5, 0.25, 0.25), Vector2(0.0, -12.0), 0.12, 0.22, 10.0)
		"ember_forge":
			_add_particles("spark", 16, 4.0, Color(1.0, 0.6, 0.28, 0.8), Vector2(0.0, -22.0), 0.12, 0.22, 18.0)
			_add_particles("lf_glow", 8, 6.0, Color(1.0, 0.55, 0.28, 0.28), Vector2(0.0, -10.0), 0.1, 0.2, 10.0)
		"emberfall_mine":
			_add_particles("spark", 18, 4.2, Color(1.0, 0.55, 0.25, 0.8), Vector2(0.0, -24.0), 0.12, 0.24, 20.0)
			_add_particles("lf_glow", 8, 6.0, Color(1.0, 0.5, 0.25, 0.24), Vector2(2.0, -10.0), 0.1, 0.2, 10.0)
		"slag_vault":
			_add_particles("spark", 12, 4.4, Color(1.0, 0.52, 0.28, 0.75), Vector2(0.0, -20.0), 0.12, 0.22, 16.0)
			_add_particles("lf_glow", 10, 6.5, Color(0.72, 0.5, 1.0, 0.22), Vector2(0.0, -8.0), 0.1, 0.2, 10.0)
		"ashfall_overlook":
			_add_particles("spark", 20, 4.6, Color(1.0, 0.6, 0.3, 0.8), Vector2(10.0, -18.0), 0.12, 0.24, 22.0)
			_add_particles("lf_glow", 10, 6.5, Color(1.0, 0.6, 0.32, 0.24), Vector2(6.0, -10.0), 0.1, 0.2, 12.0)
		"temple":
			_add_particles("lf_glow", 20, 7.0, Color(0.8, 0.88, 1.0, 0.45), Vector2(0.0, -10.0), 0.08, 0.18, 14.0)
			_add_particles("spark", 10, 5.0, Color(0.9, 0.95, 1.0, 0.7), Vector2(0.0, -8.0), 0.1, 0.2, 12.0)
		"veilgate":
			_add_particles("lf_glow", 22, 7.0, Color(0.7, 0.55, 1.0, 0.45), Vector2(6.0, -8.0), 0.1, 0.2, 14.0)
			_add_particles("spark", 12, 5.0, Color(0.82, 0.7, 1.0, 0.7), Vector2(-4.0, -10.0), 0.1, 0.2, 14.0)
		"tobin_shop":
			_add_particles("lf_glow", 8, 7.0, Color(1.0, 0.9, 0.64, 0.30), Vector2(0.0, -6.0), 0.07, 0.14, 10.0)
		"lantern_rest":
			_add_particles("spark", 10, 3.4, Color(1.0, 0.66, 0.30, 0.8), Vector2(0.0, -20.0), 0.10, 0.20, 14.0)
			_add_particles("lf_glow", 8, 6.0, Color(1.0, 0.78, 0.46, 0.32), Vector2(0.0, -8.0), 0.07, 0.15, 11.0)
		"maren_cottage":
			_add_particles("lf_glow", 10, 7.0, Color(1.0, 0.88, 0.56, 0.32), Vector2(0.0, -7.0), 0.07, 0.15, 10.0)
			_add_particles("spark", 6, 4.0, Color(0.86, 1.0, 0.64, 0.7), Vector2(6.0, -12.0), 0.09, 0.17, 10.0)
		"yard":
			_add_particles("lf_petal", 8, 7.0, Color(0.95, 0.85, 0.55, 0.6), Vector2(22.0, 8.0), 0.16, 0.26, 9.0)
			for tp in [[300, 250], [500, 250], [300, 380], [470, 98]]:
				var tg := _add_sprite(deco_layer, "lf_glow", float(tp[0]), float(tp[1]) - 20.0)
				if tg != null:
					tg.modulate = Color(1.0, 0.82, 0.5, 0.18)
					tg.scale = Vector2(0.7, 0.7)
		"tidewatch":
			_add_particles("lf_glow", 14, 6.0, Color(1.0, 0.82, 0.5, 0.4), Vector2(6.0, -8.0), 0.08, 0.18, 12.0)
			for tl in [[900, 446], [420, 288], [520, 500]]:
				var tgl := _add_sprite(deco_layer, "lf_glow", float(tl[0]), float(tl[1]) - 10.0)
				if tgl != null:
					tgl.modulate = Color(1.0, 0.82, 0.5, 0.2)
					tgl.scale = Vector2(0.8, 0.7)
		"bell_deeps":
			_add_particles("lf_glow", 20, 7.0, Color(0.55, 0.82, 1.0, 0.45), Vector2(6.0, -6.0), 0.1, 0.22, 12.0)
			_add_particles("spark", 10, 5.0, Color(0.7, 0.9, 1.0, 0.6), Vector2(0.0, -10.0), 0.1, 0.2, 12.0)
			for bd in [[500, 540], [300, 260], [700, 260]]:
				var bgl := _add_sprite(deco_layer, "lf_glow", float(bd[0]), float(bd[1]) - 8.0)
				if bgl != null:
					bgl.modulate = Color(0.5, 0.8, 1.0, 0.24)
					bgl.scale = Vector2(1.2, 0.8)
		"saltwind":
			_add_particles("lf_glow", 12, 6.0, Color(0.6, 0.9, 1.0, 0.4), Vector2(8.0, -4.0), 0.08, 0.18, 10.0)
			_add_particles("lf_leaf", 4, 7.5, Color(0.7, 0.85, 0.6, 0.5), Vector2(16.0, 8.0), 0.18, 0.26, 9.0)
			var sgl := _add_sprite(deco_layer, "lf_glow", 520, 214)
			if sgl != null:
				sgl.modulate = Color(0.55, 0.86, 1.0, 0.24)
				sgl.scale = Vector2(1.4, 0.7)

func _add_particles(key: String, amount: int, lifetime: float, col: Color, drift: Vector2, s_min: float, s_max: float, speed: float) -> void:
	var t := Data.tex(key)
	if t == null:
		return
	var cp := CPUParticles2D.new()
	cp.name = "Ambient_" + key
	cp.texture = t
	cp.amount = amount
	cp.lifetime = lifetime
	cp.preprocess = lifetime
	cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cp.emission_rect_extents = Vector2(play_bounds.size.x * 0.5, play_bounds.size.y * 0.5)
	cp.position = play_bounds.position + play_bounds.size * 0.5
	cp.direction = drift.normalized() if drift.length() > 0.01 else Vector2.UP
	cp.spread = 140.0
	cp.gravity = Vector2(drift.x * 0.35, drift.y * 0.35)
	cp.initial_velocity_min = speed * 0.4
	cp.initial_velocity_max = speed
	cp.scale_amount_min = s_min
	cp.scale_amount_max = s_max
	cp.color = col
	cp.local_coords = false
	ambient_layer.add_child(cp)
