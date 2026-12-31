extends Node
## Stage 39 automated collision and walkability tests. Runs the real game headless:
##   godot --headless --path godot res://tests/Stage39CollisionTests.tscn
## Exit code 0 = all checks passed.
##
## Covers: walking into walls (houses, interior walls, fences, solid props),
## trees in all four directions and behind the canopy, water and lava, rocks and
## diagonal sliding around them, entering houses through doors, interiors and
## their exit doorways, gated (closed) doors, area boundaries, enemy and NPC
## collision with world objects and boundaries, a flood-fill walkability audit of
## every area (spawns, doors, POIs) and the same checks in landscape and portrait.

var main = null
var world = null
var hud = null
var menu = null
var touch = null
var player = null
var passed := 0
var failed := 0
var fails: Array = []

func _ready() -> void:
	State.use_memory = true
	State.reset_hard()
	await get_tree().process_frame
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(3)
	world = main.world
	hud = main.hud
	menu = main.menu
	touch = main.touch
	world.intro_shown_this_session = true
	world.timers.clear()
	if menu.is_open():
		menu.close()
	await _run_all()
	print("\n==== STAGE 39 COLLISION TESTS: %d passed, %d failed ====" % [passed, failed])
	for f in fails:
		print("  FAILED: " + str(f))
	await _frames(2)
	get_tree().quit(0 if failed == 0 else 1)

# ------------------------------------------------------------------ helpers
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  " + name)
	else:
		failed += 1
		var line := name + (" :: " + detail if detail != "" else "")
		fails.append(line)
		print("FAIL  " + line)

func _fresh(area: String = "village", sp = null, flags: bool = false, keep_foes: bool = false, park_npcs: bool = true) -> void:
	if menu.is_open():
		menu.close()
	if menu.dlg != null:
		menu.dlg.hide_now()
	State.data = State.default_data()
	State._migrate()
	if flags:
		for g in ["boss1", "boss2", "boss3", "veilgate_open", "grotto", "emberfall_cleared", "ed_scald_vent", "ed_vent_order", "ed_tally_lock"]:
			State.data["flags"][g] = true
		# Stage 46: open the Emberdeep door and puzzle gates for the walkability audit
		State.data["quests"]["embers"] = {"s": "done", "base": 0}
		State.data["quests"]["pearls"] = {"s": "done", "base": 0}
	State.commit()
	world.joystick_vec = Vector2.ZERO
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	if not keep_foes:
		# Walk tests need a quiet room: the area's own foes would knock Ayla away.
		for e in world.enemies.duplicate():
			world.remove_enemy(e)
	if park_npcs:
		# Walk tests need clear lanes: villagers also collide with Ayla now.
		for n in world.npcs:
			n.state = "idle"
			n.position = Vector2(-600, -600)
			n.home = Vector2(-600, -600)
			n.spot = Vector2(-600, -600)
			n.next_at = 1e15
			n.routine_next = 1e15
			n.look_at = 1e15
	await _frames(2)
	player = world.player
	world.use_pressed = false
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO

func _cur():
	if not is_instance_valid(player) or player != world.player:
		player = world.player
	return player

func _place(x: float, y: float) -> void:
	var p = _cur()
	p.position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	world.joystick_vec = Vector2.ZERO
	await _frames(1)

# Hold a joystick direction for n physics frames, then release.
func _walk(dir: Vector2, frames: int) -> void:
	world.joystick_vec = dir.normalized()
	for i in frames:
		await get_tree().physics_frame
	world.joystick_vec = Vector2.ZERO
	var p = world.player
	if is_instance_valid(p):
		p.velocity = Vector2.ZERO
	await _frames(1)

# Walk until the area changes to target (or the frame budget runs out), then release.
func _walk_until_area(target: String, dir: Vector2, max_frames: int) -> void:
	world.joystick_vec = dir.normalized()
	for i in max_frames:
		await get_tree().physics_frame
		if world.area_id == target:
			break
	world.joystick_vec = Vector2.ZERO
	var p = world.player
	if is_instance_valid(p):
		p.velocity = Vector2.ZERO
	await _frames(2)

# The player's collision body: 14x12 at position + (0, 9). The shape is shrunk
# by 0.4 px so a body resting against a collider does not count as inside it.
func _player_hits(pos: Vector2) -> bool:
	var sh := 0.4
	var r := Rect2(pos.x - 7.0 + sh, pos.y + 3.0 + sh, 14.0 - 2.0 * sh, 12.0 - 2.0 * sh)
	for s: Dictionary in world.solids:
		var sp: Vector2 = s["pos"]
		if str(s["shape"]) == "circle":
			var rad: float = float(s["r"])
			var cx: float = clamp(sp.x, r.position.x, r.end.x)
			var cy: float = clamp(sp.y, r.position.y, r.end.y)
			if Vector2(cx, cy).distance_to(sp) < rad:
				return true
		else:
			var half: Vector2 = s["size"] * 0.5
			if r.position.x < sp.x + half.x and r.end.x > sp.x - half.x and r.position.y < sp.y + half.y and r.end.y > sp.y - half.y:
				return true
	return false

func _in_bounds(pos: Vector2) -> bool:
	var pb: Rect2 = world.play_bounds
	return pos.x >= pb.position.x + 7.9 and pos.x <= pb.end.x - 7.9 and pos.y >= pb.position.y + 9.9 and pos.y <= pb.end.y - 5.9

func _count(kind: String) -> int:
	var n := 0
	for s: Dictionary in world.solids:
		if str(s.get("kind", "")) == kind:
			n += 1
	return n

func _solids_of(kind: String) -> Array:
	var out: Array = []
	for s: Dictionary in world.solids:
		if str(s.get("kind", "")) == kind:
			out.append(s)
	return out

func _door_trigger(d: Dictionary) -> Rect2:
	var tdy := float(d.get("ty", d["y"]))
	var tdh := float(d.get("th", d["h"]))
	if world._is_interior_exit(d):
		tdy = world._interior_exit_y() + 6.0
		tdh = 44.0
	return Rect2(float(d["x"]) - float(d["w"]) * 0.5, tdy - tdh * 0.5, float(d["w"]), tdh)

# Flood fill of every position Ayla can stand at (4 px grid) using the area's
# solid records and the same bounds clamp Player.step uses.
func _flood() -> Dictionary:
	var pb: Rect2 = world.play_bounds
	var step := 4.0
	var x0: float = pb.position.x + 8.0
	var y0: float = pb.position.y + 10.0
	var cols: int = int(floor((pb.end.x - 8.0 - x0) / step)) + 1
	var rows: int = int(floor((pb.end.y - 6.0 - y0) / step)) + 1
	var free := PackedByteArray()
	free.resize(cols * rows)
	for r in rows:
		for c in cols:
			if not _player_hits(Vector2(x0 + c * step, y0 + r * step)):
				free[r * cols + c] = 1
	var sc: int = clampi(int(round((player.position.x - x0) / step)), 0, cols - 1)
	var sr: int = clampi(int(round((player.position.y - y0) / step)), 0, rows - 1)
	var start := -1
	for rad in 8:
		if start >= 0:
			break
		for dr in range(-rad, rad + 1):
			if start >= 0:
				break
			for dc in range(-rad, rad + 1):
				var rr: int = sr + dr
				var cc: int = sc + dc
				if rr >= 0 and rr < rows and cc >= 0 and cc < cols and free[rr * cols + cc] == 1:
					start = rr * cols + cc
					break
	var vis := PackedByteArray()
	vis.resize(cols * rows)
	var q := PackedInt32Array()
	if start >= 0:
		vis[start] = 1
		q.append(start)
	var head := 0
	while head < q.size():
		var cur: int = q[head]
		head += 1
		var cx: int = cur % cols
		var cy: int = int(floor(float(cur) / float(cols)))
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var nx: int = cx + int(d[0])
			var ny: int = cy + int(d[1])
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			var ni: int = ny * cols + nx
			if vis[ni] == 1 or free[ni] == 0:
				continue
			vis[ni] = 1
			q.append(ni)
	var pts: Array = []
	for r in rows:
		for c in cols:
			if vis[r * cols + c] == 1:
				pts.append(Vector2(x0 + c * step, y0 + r * step))
	return {"pts": pts, "count": q.size()}

func _reach_near(pts: Array, target: Vector2, tol: float) -> bool:
	for p: Vector2 in pts:
		if p.distance_to(target) <= tol:
			return true
	return false

func _reach_in_rect(pts: Array, rect: Rect2) -> bool:
	for p: Vector2 in pts:
		if rect.has_point(p):
			return true
	return false

func _best_tree() -> Vector2:
	# The random tree with the widest clearance from every other collider.
	var best := Vector2.ZERO
	var best_d := -1.0
	for tp: Vector2 in world.tree_points:
		var c := tp + Vector2(0, 16)
		var dmin := 999.0
		for s: Dictionary in world.solids:
			if str(s.get("kind", "")) == "tree" and (s["pos"] as Vector2).distance_to(c) < 0.5:
				continue
			dmin = min(dmin, (s["pos"] as Vector2).distance_to(c))
		if dmin > best_d:
			best_d = dmin
			best = tp
	return best

# ------------------------------------------------------------------ run
func _run_all() -> void:
	await _t_all_areas()
	await _t_walls_and_houses()
	await _t_trees()
	await _t_water_and_lava()
	await _t_rocks_and_props()
	await _t_doors()
	await _t_boundaries()
	await _t_enemy_and_npc()
	await _t_diagonal()
	await _t_sort_order()
	await _t_object_sort()
	await _t_layouts()

# ------------------------------------------------------------------ 1 every area
func _t_all_areas() -> void:
	print("\n-- every area: collider inventory and walkability --")
	var ids: Array = Data.areas.keys()
	var inv_ok := true
	var inv_detail := ""
	var spawn_ok := true
	var spawn_detail := ""
	var walk_ok := true
	var walk_detail := ""
	for aid: String in ids:
		# Stage 46: gates and gated doors are opened so the whole walkable floor can be checked.
		await _fresh(aid, null, true, true, false)
		if world.solids.is_empty():
			inv_ok = false
			inv_detail += "%s:no-solids " % aid
		# every static body in the Statics layer has a matching record, layer 2 and a proper shape
		var body_n: int = world.statics.get_child_count()
		if body_n != world.solids.size():
			inv_ok = false
			inv_detail += "%s:bodies=%d records=%d " % [aid, body_n, world.solids.size()]
		for c in world.statics.get_children():
			if c is StaticBody2D:
				if c.collision_layer != 2 or c.get_child_count() != 1 or not (c.get_child(0) is CollisionShape2D):
					inv_ok = false
					inv_detail += "%s:bad-static " % aid
				var sh = c.get_child(0).shape
				if not (sh is RectangleShape2D or sh is CircleShape2D):
					inv_ok = false
					inv_detail += "%s:bad-shape " % aid
		# records lie inside or on the area bounds (interiors include the screen extension)
		var pb: Rect2 = world.play_bounds
		for s: Dictionary in world.solids:
			var sp: Vector2 = s["pos"]
			if str(s["shape"]) == "rect":
				var half: Vector2 = s["size"] * 0.5
				if sp.x - half.x < pb.position.x - 2.0 or sp.x + half.x > pb.end.x + 2.0 or sp.y - half.y < pb.position.y - 2.0 or sp.y + half.y > pb.end.y + 2.0:
					inv_ok = false
					inv_detail += "%s:%s-outside " % [aid, str(s.get("kind", "?"))]
			# shape caps: no oversized boxes
			var k := str(s.get("kind", ""))
			if k == "tree" and (str(s["shape"]) != "circle" or float(s["r"]) > 8.0):
				inv_ok = false
				inv_detail += "%s:tree-shape " % aid
			if k == "house" and (float(s["size"].x) > 92.0 or float(s["size"].y) > 56.0):
				inv_ok = false
				inv_detail += "%s:house-box " % aid
			if k == "water" and (str(s["shape"]) != "circle" or float(s["r"]) > 34.0):
				inv_ok = false
				inv_detail += "%s:water-shape " % aid
			if k == "lamp" and float(s["r"]) > 6.0:
				inv_ok = false
				inv_detail += "%s:lamp-shape " % aid
		# spawn is free and inside the bounds
		if _player_hits(world.spawn) or not _in_bounds(world.spawn):
			spawn_ok = false
			spawn_detail += "%s:spawn@%s " % [aid, str(world.spawn)]
		# every tree point has one trunk collider
		if _count("tree") != world.tree_points.size():
			inv_ok = false
			inv_detail += "%s:trees=%d/%d " % [aid, _count("tree"), world.tree_points.size()]
		# enemies and NPCs do not start inside solids
		for e in world.enemies:
			if is_instance_valid(e) and world._solid_hit(e.position + Vector2(0, 6.0), 2.0):
				spawn_ok = false
				spawn_detail += "%s:enemy-in-solid " % aid
		for n in world.npcs:
			if is_instance_valid(n) and world._solid_hit(n.position, 2.0):
				spawn_ok = false
				spawn_detail += "%s:npc-in-solid " % aid
		# flood fill from the spawn: every door trigger and every interaction point is reachable
		var f: Dictionary = _flood()
		var pts: Array = f["pts"]
		if pts.is_empty():
			walk_ok = false
			walk_detail += "%s:spawn-trapped " % aid
		for d: Dictionary in world.area.get("doors", []):
			if not _reach_in_rect(pts, _door_trigger(d)):
				walk_ok = false
				walk_detail += "%s:door-to-%s " % [aid, str(d["to"])]
		for o: Dictionary in world.pois:
			var kind := str(o.get("kind", ""))
			if kind in ["find", "find16", "item"]:
				continue
			var target := Vector2(float(o["x"]), float(o["y"]))
			if o.has("npc") and o["npc"] != null and is_instance_valid(o["npc"]):
				target = o["npc"].position
			if not _reach_near(pts, target, 42.0):
				walk_ok = false
				walk_detail += "%s:poi-%s@%s " % [aid, kind, str(target)]
	ok(inv_ok, "areas: every area builds aligned Rect/Circle colliders on layer 2 with no oversized boxes", inv_detail)
	ok(spawn_ok, "areas: all spawns, enemies and NPCs start on free ground inside the bounds", spawn_detail)
	ok(walk_ok, "areas: flood fill from the spawn reaches every door trigger and every POI in all %d areas" % ids.size(), walk_detail)

	# per-area solid inventories match the scenery that was placed
	await _fresh("village")
	var v_ok: bool = _count("house") == 9 and _count("water") == 3 and _count("well") == 1 and _count("stall") == 1 and _count("garden") == 2 and _count("lamp") == 4
	v_ok = v_ok and world.tree_points.size() >= 3 and _count("tree") == world.tree_points.size()
	# each house: roof, upper wall and side walls are solid; only the front doorway slot is free
	var hdoor_ok := true
	var hd := ""
	for h in world.area.get("houses", []):
		var hx: float = float(h[0])
		var hy: float = float(h[1])
		if not _player_hits(Vector2(hx, hy - 30.0)):
			hdoor_ok = false
			hd += "roof "
		if not _player_hits(Vector2(hx - 28.0, hy + 28.0)) or not _player_hits(Vector2(hx + 28.0, hy + 28.0)) or not _player_hits(Vector2(hx, hy + 10.0)):
			hdoor_ok = false
			hd += "wall "
		if _player_hits(Vector2(hx, hy + 28.0)):
			hdoor_ok = false
			hd += "door-slot-blocked@%s " % str(h)
	ok(v_ok, "village: 3 houses (roof, walls and side boxes), pond water, well, stall, both gardens, 4 lamps and every tree are solid", "h=%d w=%d well=%d stall=%d garden=%d lamp=%d tree=%d" % [_count("house"), _count("water"), _count("well"), _count("stall"), _count("garden"), _count("lamp"), _count("tree")])
	ok(hdoor_ok, "village houses: roof, walls and chimney are solid; only the 20 px front doorway slot is free", hd)
	await _fresh("forest")
	ok(_count("log") == 1 and _count("tree") == world.tree_points.size() and world.tree_points.size() >= 15, "forest: fallen log and all tree trunks are solid", "log=%d tree=%d/%d" % [_count("log"), _count("tree"), world.tree_points.size()])
	await _fresh("ruins")
	ok(_count("water") == 4 and _count("prop") == 8, "ruins: both pools (4 water circles), 7 pillars and the brazier are solid", "water=%d prop=%d" % [_count("water"), _count("prop")])
	await _fresh("caves")
	ok(_count("prop") == 6 and _count("lava") >= 2 and _count("r3prop") == 1, "caves: 6 rocks, the siphon stone and the lava pools are solid", "prop=%d lava=%d r3=%d" % [_count("prop"), _count("lava"), _count("r3prop")])
	await _fresh("yard")
	ok(_count("fence") == 1 and _count("dummy") == 3 and _count("bell") == 1 and _count("prop") == 1, "yard: fence, bell, 3 dummies and the weapon rack are solid", "fence=%d dummy=%d bell=%d prop=%d" % [_count("fence"), _count("dummy"), _count("bell"), _count("prop")])
	await _fresh("veilgate")
	ok(_count("prop") == 8, "veilgate: 4 menhirs, 2 gateposts and 2 braziers are solid", "prop=%d" % _count("prop"))
	await _fresh("temple")
	var dais_free: bool = not _player_hits(Vector2(400, 140)) and not _player_hits(Vector2(400, 118))
	ok(_count("wall") == 4 and _count("prop") == 6 and dais_free, "temple: walls, 4 pillars and 2 braziers are solid; the dais and rune ring stay walkable", "wall=%d prop=%d dais_free=%s" % [_count("wall"), _count("prop"), str(dais_free)])
	for iid in ["tobin_shop", "lantern_rest", "maren_cottage"]:
		await _fresh(iid)
		var need := 0
		for q in world.area.get("props", []):
			if world.PROP_SOLID.has(str(q[0])):
				need += 1
		var have := 0
		for s: Dictionary in world.solids:
			if str(s.get("kind", "")) == "prop":
				have += 1
		ok(_count("wall") == 4 and have == need and need > 0, "%s: 4 interior walls and all %d solid furniture pieces have colliders" % [iid, need], "wall=%d props=%d/%d" % [_count("wall"), have, need])

# ------------------------------------------------------------------ 2 walls and houses
func _t_walls_and_houses() -> void:
	print("\n-- walking into walls and buildings --")
	# village house at (620, 130): whole footprint solid (x 574..666, roof y 94..150,
	# side walls y 147..169) with one 20 px doorway slot at x 610..630, y 147..169.
	await _fresh("village", [540, 160])
	var roof_solid: bool = _player_hits(Vector2(620, 110)) and _player_hits(Vector2(580, 100)) and _player_hits(Vector2(660, 100)) and _player_hits(Vector2(620, 145))
	ok(roof_solid, "house: roof, chimney and upper walls are solid, so Ayla can no longer stand on the roof")
	await _place(540, 160)
	await _walk(Vector2(1, 0), 30)
	var lx: float = player.position.x
	ok(lx >= 559.0 and lx <= 572.0 and not _player_hits(player.position), "house: walking right into the left wall stops Ayla at the wall", "x=%.1f" % lx)
	await _place(700, 160)
	await _walk(Vector2(-1, 0), 34)
	var rx: float = player.position.x
	ok(rx >= 667.0 and rx <= 679.0 and not _player_hits(player.position), "house: walking left into the right wall stops Ayla at the wall", "x=%.1f" % rx)
	await _place(620, 60)
	await _walk(Vector2(0, 1), 30)
	var ty: float = player.position.y
	ok(ty >= 72.0 and ty <= 85.0 and not _player_hits(player.position), "house: walking down into the back roof stops Ayla at the roof edge", "y=%.1f" % ty)
	await _place(592, 205)
	await _walk(Vector2(0, -1), 30)
	var by: float = player.position.y
	ok(by >= 160.0 and by <= 171.0 and not _player_hits(player.position), "house: walking up into the front wall (beside the door) stops Ayla", "y=%.1f" % by)

	# interior walls: tobin_shop dynamic bands (top 36, bottom 24, sides 16).
	# The room fills the viewport, so expectations come from play_bounds.
	await _fresh("tobin_shop", [320, 300])
	var pb_i: Rect2 = world.play_bounds
	await _place(470, pb_i.end.y - 60.0)
	await _walk(Vector2(0, 1), 26)
	var iy: float = player.position.y
	var want_b: float = pb_i.end.y - 24.0 - 15.0
	ok(abs(iy - want_b) <= 7.0 and not _player_hits(player.position), "interior: the bottom wall stops Ayla", "y=%.1f want=%.1f" % [iy, want_b])
	await _place(470, pb_i.position.y + 66.0)
	await _walk(Vector2(0, -1), 26)
	var iy2: float = player.position.y
	var want_t: float = pb_i.position.y + 36.0 - 3.0
	ok(abs(iy2 - want_t) <= 7.0 and not _player_hits(player.position), "interior: the top wall stops Ayla", "y=%.1f want=%.1f" % [iy2, want_t])
	await _place(pb_i.position.x + 80.0, 200)
	await _walk(Vector2(-1, 0), 34)
	var ix: float = player.position.x
	var want_l: float = pb_i.position.x + 16.0 + 7.0
	ok(abs(ix - want_l) <= 7.0 and not _player_hits(player.position), "interior: the left wall stops Ayla", "x=%.1f want=%.1f" % [ix, want_l])
	await _place(pb_i.end.x - 80.0, 200)
	await _walk(Vector2(1, 0), 34)
	var ix2: float = player.position.x
	var want_r: float = pb_i.end.x - 16.0 - 7.0
	ok(abs(ix2 - want_r) <= 7.0 and not _player_hits(player.position), "interior: the right wall stops Ayla", "x=%.1f want=%.1f" % [ix2, want_r])

	# fence and stall and fallen log and rubble
	await _fresh("yard", [400, 110])
	await _walk(Vector2(0, -1), 40)
	var fy: float = player.position.y
	ok(fy >= 61.0 and fy <= 78.0 and not _player_hits(player.position), "yard: the fence blocks the straight path from the gate", "y=%.1f" % fy)
	await _fresh("village", [520, 280])
	await _walk(Vector2(0, -1), 30)
	var sy: float = player.position.y
	ok(sy >= 215.0 and sy <= 226.0 and not _player_hits(player.position), "village: the market stall blocks Ayla", "y=%.1f" % sy)
	await _fresh("forest", [770, 690])
	await _walk(Vector2(0, -1), 30)
	var ly: float = player.position.y
	ok(ly >= 662.0 and ly <= 674.0 and not _player_hits(player.position), "forest: the fallen log blocks Ayla", "y=%.1f" % ly)
	# walking behind a building: the lane above the roof is free; the roof itself is not
	await _fresh("village", [540, 70])
	await _place(540, 70)
	await _walk(Vector2(1, 0), 60)
	var bx: float = player.position.x
	ok(bx > 680.0 and abs(player.position.y - 70.0) < 2.0 and not _player_hits(player.position), "house: Ayla can walk in the lane behind the building above the roof", "x=%.1f y=%.1f" % [bx, player.position.y])

# ------------------------------------------------------------------ 3 trees
func _t_trees() -> void:
	print("\n-- trees: four directions, canopy, diagonal --")
	await _fresh("forest", [70, 360])
	var tp: Vector2 = _best_tree()
	ok(tp != Vector2.ZERO and world.tree_points.size() >= 15, "trees: forest has random tree points to test", "n=%d" % world.tree_points.size())
	# The trunk circle sits at tp + (0, 16) with radius 7; the body centre is pos + (0, 9).
	# Horizontal approaches keep the body centred on the trunk line (pos.y = tp.y + 7).
	await _place(tp.x - 30.0, tp.y + 7.0)
	await _walk(Vector2(1, 0), 24)
	var x1: float = player.position.x
	ok(x1 >= tp.x - 21.0 and x1 <= tp.x - 11.0 and not _player_hits(player.position), "tree: trunk blocks from the left", "dx=%.1f" % (x1 - tp.x))
	await _place(tp.x + 30.0, tp.y + 7.0)
	await _walk(Vector2(-1, 0), 24)
	var x2: float = player.position.x
	ok(x2 <= tp.x + 21.0 and x2 >= tp.x + 11.0 and not _player_hits(player.position), "tree: trunk blocks from the right", "dx=%.1f" % (x2 - tp.x))
	await _place(tp.x, tp.y + 46.0)
	await _walk(Vector2(0, -1), 24)
	var y1: float = player.position.y
	ok(y1 >= tp.y + 19.0 and y1 <= tp.y + 27.0 and not _player_hits(player.position), "tree: trunk blocks from below", "dy=%.1f" % (y1 - tp.y))
	await _place(tp.x, tp.y - 14.0)
	await _walk(Vector2(0, 1), 24)
	var y2: float = player.position.y
	ok(y2 <= tp.y - 4.0 and y2 >= tp.y - 12.0 and not _player_hits(player.position), "tree: trunk blocks from above (after passing the canopy)", "dy=%.1f" % (y2 - tp.y))
	# Clearance between the trunk surface (radius 7) and the edge of the body in each stop.
	var gl: float = (tp.x - x1) - 7.0 - 7.0
	var gr: float = (x2 - tp.x) - 7.0 - 7.0
	var gu: float = (tp.y + 16.0 - 7.0) - (y2 + 15.0)
	var gd: float = (y1 + 3.0) - (tp.y + 16.0 + 7.0)
	var consistent: bool = abs(gl - gr) < 2.0 and abs(gu - gd) < 2.0 and abs(gl - gu) < 2.0
	ok(consistent, "tree: trunk collision distance is the same in all four movement directions", "gaps L=%.1f R=%.1f U=%.1f D=%.1f" % [gl, gr, gu, gd])
	# behind the canopy: pass left to right above the trunk circle
	await _place(tp.x - 30.0, tp.y - 8.0)
	await _walk(Vector2(1, 0), 34)
	ok(player.position.x > tp.x + 20.0 and not _player_hits(player.position), "tree: Ayla can walk behind the canopy above the trunk", "x-t=%.1f" % (player.position.x - tp.x))
	# diagonal around the trunk
	await _place(tp.x - 28.0, tp.y + 4.0)
	var pen := false
	world.joystick_vec = Vector2(1, 1).normalized()
	for i in 44:
		await get_tree().physics_frame
		if _player_hits(player.position):
			pen = true
	world.joystick_vec = Vector2.ZERO
	var moved: float = player.position.distance_to(Vector2(tp.x - 28.0, tp.y + 4.0))
	player.velocity = Vector2.ZERO
	ok(not pen and moved > 20.0, "tree: diagonal movement slides around the trunk without entering it", "moved=%.1f pen=%s" % [moved, str(pen)])

# ------------------------------------------------------------------ 4 water and lava
func _t_water_and_lava() -> void:
	print("\n-- water, pools and lava --")
	await _fresh("village", [520, 412])
	await _place(520, 412)
	await _walk(Vector2(1, 0), 60)
	var wx: float = player.position.x
	ok(wx >= 552.0 and wx <= 574.0 and not _player_hits(player.position), "village pond: walking right from the west bank stops at the water edge", "x=%.1f" % wx)
	await _place(640, 320)
	await _walk(Vector2(0, 1), 60)
	var wy: float = player.position.y
	ok(wy >= 350.0 and wy <= 368.0 and not _player_hits(player.position), "village pond: walking down from the north bank stops at the water edge", "y=%.1f" % wy)
	# try to cross diagonally over the pond
	await _place(540, 440)
	world.joystick_vec = Vector2(1, -0.4).normalized()
	var wet := false
	for i in 80:
		await get_tree().physics_frame
		var c: Vector2 = player.position + Vector2(0, 9)
		if Vector2(clamp(c.x, 611.0, 669.0), 412.0).distance_to(c) < 33.0:
			wet = true
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	ok(not wet and player.position.x < 640.0, "village pond: Ayla cannot cross the water even on a diagonal", "x=%.1f" % player.position.x)

	await _fresh("ruins", [690, 117])
	await _place(690, 117)
	await _walk(Vector2(1, 0), 26)
	var px: float = player.position.x
	ok(px >= 702.0 and px <= 713.0 and not _player_hits(player.position), "ruins: the north pool blocks from the west", "x=%.1f" % px)
	await _fresh("ruins", [290, 600])
	await _walk(Vector2(0, -1), 34)
	var py: float = player.position.y
	ok(py >= 561.0 and py <= 578.0 and not _player_hits(player.position), "ruins: the south pool blocks from below", "y=%.1f" % py)

	await _fresh("caves", [500, 80])
	var lava: Array = _solids_of("lava")
	ok(lava.size() >= 2, "caves: lava pools have solid colliders", "n=%d" % lava.size())
	if not lava.is_empty():
		var lv: Dictionary = lava[0]
		var lp: Vector2 = lv["pos"]
		var start := Vector2(lp.x, lp.y + 46.0)
		if _player_hits(start):
			start = Vector2(lp.x + 46.0, lp.y)
		await _place(start.x, start.y)
		await _walk((lp - start).normalized(), 34)
		var lbody: Vector2 = player.position + Vector2(0, 9)
		var dist: float = lbody.distance_to(Vector2(lp.x, lp.y))
		ok(not _player_hits(player.position) and dist >= 11.0, "caves: Ayla cannot walk into a lava pool", "dist=%.1f" % dist)

# ------------------------------------------------------------------ 5 rocks, props, diagonal
func _t_rocks_and_props() -> void:
	print("\n-- rocks, solid props and diagonal movement --")
	await _fresh("caves", [190, 182])
	var rock_ok := true
	var rd := ""
	# rock at (250, 180): solid circle centre (250, 182) radius 12
	var tests := [
		[Vector2(190, 182), Vector2(1, 0), 26, "x", 224.0, 233.0],
		[Vector2(310, 182), Vector2(-1, 0), 26, "x", 267.0, 276.0],
		[Vector2(250, 150), Vector2(0, 1), 22, "y", 149.0, 157.0],
		[Vector2(250, 215), Vector2(0, -1), 22, "y", 189.0, 197.0],
	]
	for t in tests:
		await _place(t[0].x, t[0].y)
		await _walk(t[1], int(t[2]))
		var v: float = player.position.x if str(t[3]) == "x" else player.position.y
		if v < float(t[4]) or v > float(t[5]) or _player_hits(player.position):
			rock_ok = false
			rd += "%s=%.1f " % [str(t[1]), v]
	ok(rock_ok, "rock: collision is aligned and equal from left, right, top and bottom", rd)
	# slide diagonally around the rock
	await _place(216, 204)
	var rpen := false
	world.joystick_vec = Vector2(1, -1).normalized()
	var last_pos: Vector2 = player.position
	var last_move := 0.0
	for i in 56:
		await get_tree().physics_frame
		if _player_hits(player.position):
			rpen = true
		if i >= 48:
			last_move = max(last_move, player.position.distance_to(last_pos))
		last_pos = player.position
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	var rmov: float = player.position.distance_to(Vector2(216, 204))
	ok(not rpen and rmov > 25.0 and last_move > 0.2, "rock: diagonal input slides around the rock and does not stick", "moved=%.1f tail=%.2f pen=%s" % [rmov, last_move, str(rpen)])
	# solid props in the yard and village
	await _fresh("yard", [250, 250])
	await _place(250, 250)
	await _walk(Vector2(1, 0), 30)
	ok(player.position.x <= 296.0 and not _player_hits(player.position), "yard: the training dummy blocks Ayla (or slides her around its edge)", "x=%.1f" % player.position.x)
	await _fresh("village", [62, 320])
	await _place(62, 320)
	await _walk(Vector2(0, -1), 30)
	var wy: float = player.position.y
	ok(wy >= 272.0 and wy <= 287.0 and not _player_hits(player.position), "village: the Aether Well blocks from below (roof, frame and stone base)", "y=%.1f" % wy)
	await _place(10, 251)
	await _walk(Vector2(1, 0), 20)
	var wlx: float = player.position.x
	ok(wlx >= 22.0 and wlx <= 35.0 and not _player_hits(player.position), "village: the Aether Well blocks from the side", "x=%.1f" % wlx)
	await _place(62, 190)
	await _walk(Vector2(0, 1), 20)
	var wty: float = player.position.y
	ok(wty >= 195.0 and wty <= 209.0 and not _player_hits(player.position), "village: the Aether Well roof blocks from above", "y=%.1f" % wty)
	# market stall: solid counter, roof and posts (x 483..557, y 159..221)
	var stall_solid: bool = _player_hits(Vector2(520, 170)) and _player_hits(Vector2(520, 210)) and _player_hits(Vector2(492, 190)) and _player_hits(Vector2(548, 190))
	ok(stall_solid, "village: the market stall roof, counter and posts are all solid, so Ayla can no longer stand on it")
	await _fresh("village", [450, 190])
	await _place(450, 190)
	await _walk(Vector2(1, 0), 26)
	var stx: float = player.position.x
	ok(stx >= 467.0 and stx <= 480.0 and not _player_hits(player.position), "village: the market stall blocks from the left", "x=%.1f" % stx)
	await _fresh("village", [520, 120])
	await _place(520, 120)
	await _walk(Vector2(0, 1), 30)
	var sty: float = player.position.y
	ok(sty >= 136.0 and sty <= 150.0 and not _player_hits(player.position), "village: the market stall roof blocks from above", "y=%.1f" % sty)
	await _fresh("village", [492, 250])
	await _place(492, 250)
	await _walk(Vector2(0, -1), 24)
	ok(player.position.y >= 228.0 and player.position.y <= 240.0 and not _player_hits(player.position), "village: the market clutter (barrels, crates, baskets) is solid", "y=%.1f" % player.position.y)
	await _fresh("village", [280, 400])
	await _place(280, 400)
	await _walk(Vector2(0, 1), 30)
	ok(player.position.y >= 420.0 and player.position.y <= 433.0 and not _player_hits(player.position), "village: the vegetable garden bed blocks Ayla", "y=%.1f" % player.position.y)
	await _fresh("village", [690, 249])
	await _place(690, 249)
	await _walk(Vector2(1, 0), 26)
	ok(player.position.x <= 718.0 and player.position.x >= 707.0 and not _player_hits(player.position), "village: a lamp post is solid", "x=%.1f" % player.position.x)
	await _fresh("temple", [240, 213])
	await _place(240, 213)
	await _walk(Vector2(-1, 0), 30)
	ok(player.position.x <= 202.0 and player.position.x >= 190.0 and not _player_hits(player.position), "temple: a stone pillar is solid", "x=%.1f" % player.position.x)

# ------------------------------------------------------------------ 6 doors
func _t_doors() -> void:
	print("\n-- doors: houses, open doorways and closed gates --")
	# enter each village house by walking up into its door marker
	var house_routes := [["tobin_shop", 620.0, 205.0], ["maren_cottage", 200.0, 220.0], ["lantern_rest", 170.0, 450.0]]
	for hr in house_routes:
		await _fresh("village", [float(hr[1]), float(hr[2])])
		await _place(float(hr[1]), float(hr[2]))
		world.joystick_vec = Vector2(0, -1)
		for i in 30:
			await get_tree().physics_frame
			if world.area_id != "village":
				break
		world.joystick_vec = Vector2.ZERO
		await _frames(2)
		ok(world.area_id == str(hr[0]), "house door: walking into the doorway enters %s" % str(hr[0]), "area=%s" % world.area_id)
	# POI interaction also enters (no collider covers the door step)
	await _fresh("village", [200, 220])
	var door_poi = null
	for o: Dictionary in world.pois:
		if str(o.get("kind", "")) == "door" and str(o["door"]["to"]) == "maren_cottage":
			door_poi = o
			break
	if door_poi != null:
		player.position = Vector2(float(door_poi["x"]), float(door_poi["y"]) + 20.0)
		await _frames(1)
		world.interact(door_poi)
		await _frames(3)
	ok(door_poi != null and world.area_id == "maren_cottage", "house door: the Enter prompt opens the cottage", "area=%s" % world.area_id)

	# open interior doorway: walk down to the exit
	await _fresh("tobin_shop", [320, 300])
	var exit_pb: Rect2 = world.play_bounds
	await _place(320, exit_pb.end.y - 60.0)
	await _walk_until_area("village", Vector2(0, 1), 44)
	ok(world.area_id == "village", "interior doorway: the bottom exit is open and returns to the village", "area=%s" % world.area_id)
	# temple arch is open once the boss flag is set
	await _fresh("temple", [400, 100], true)
	await _place(400, 100)
	await _walk_until_area("veilgate", Vector2(0, -1), 44)
	ok(world.area_id == "veilgate", "temple doorway: the top arch leads to the Veil Gate when open", "area=%s" % world.area_id)

	# closed gates deny travel, open gates allow it
	var gates := [
		["ruins", Vector2(500, 30), "veilgate", "veilgate_open"],
		["forest", Vector2(1262, 262), "ruins", "boss1"],
		["forest", Vector2(640, 705), "caves", "boss1"],
		["veilgate", Vector2(500, 40), "temple", "boss3"],
	]
	for g in gates:
		await _fresh(str(g[0]), [float(g[1].x), float(g[1].y) - 40.0], false)
		await _place(g[1].x, g[1].y)
		await _frames(3)
		var closed_ok: bool = world.area_id == str(g[0]) and not world.changing
		await _fresh(str(g[0]), [float(g[1].x), float(g[1].y) - 40.0], true)
		await _place(g[1].x, g[1].y)
		await _frames(4)
		var open_ok: bool = world.area_id == str(g[2])
		ok(closed_ok and open_ok, "gate %s -> %s: closed blocks, open (%s) travels" % [str(g[0]), str(g[2]), str(g[3])], "closed=%s open=%s area=%s" % [str(closed_ok), str(open_ok), world.area_id])

# ------------------------------------------------------------------ 7 boundaries
func _t_boundaries() -> void:
	print("\n-- map boundaries --")
	await _fresh("village", [30, 300])
	await _place(30, 300)
	await _walk(Vector2(-1, 0), 30)
	var lx: float = player.position.x
	ok(lx >= 7.5 and lx <= 10.5 and _in_bounds(player.position), "boundary: west edge stops Ayla in the village", "x=%.1f" % lx)
	await _place(770, 340)
	await _walk(Vector2(1, 0), 30)
	var rx: float = player.position.x
	ok(rx >= 789.0 and rx <= 793.0 and _in_bounds(player.position), "boundary: east edge stops Ayla in the village (away from the Whisperwood gate)", "x=%.1f" % rx)
	await _place(300, 30)
	await _walk(Vector2(0, -1), 30)
	var ty: float = player.position.y
	ok(ty >= 9.0 and ty <= 11.5 and _in_bounds(player.position), "boundary: north edge stops Ayla in the village", "y=%.1f" % ty)
	await _place(330, 490)
	await _walk(Vector2(0, 1), 30)
	var by: float = player.position.y
	ok(by >= 512.0 and by <= 515.0 and _in_bounds(player.position), "boundary: south edge stops Ayla in the village", "y=%.1f" % by)
	await _fresh("forest", [40, 300])
	await _place(40, 300)
	await _walk(Vector2(-1, 0), 30)
	ok(player.position.x >= 7.5 and player.position.x <= 10.5 and _in_bounds(player.position), "boundary: west edge stops Ayla in the forest (away from the Lumen Hollow gate)", "x=%.1f" % player.position.x)
	await _place(1220, 262)
	await _walk(Vector2(1, 0), 40)
	ok(player.position.x >= 1270.0 and player.position.x <= 1273.5, "boundary: east edge stops Ayla in the forest", "x=%.1f" % player.position.x)
	# enemy at the edge is pulled back inside the bounds by its step
	await _fresh("village", [400, 330])
	var e = world.spawn_enemy("earth", "slime", 300, 300)
	e.position = Vector2(-40, 300)
	e.velocity = Vector2(-160, 0)
	e.stun = world.now_ms + 1000.0
	await _frames(3)
	ok(e.position.x >= 8.0 and _in_bounds(e.position), "boundary: an enemy pushed past the west edge is clamped inside", "x=%.1f" % e.position.x)
	e.position = Vector2(840, 300)
	e.velocity = Vector2(160, 0)
	await _frames(3)
	ok(e.position.x <= 792.0 and _in_bounds(e.position), "boundary: an enemy pushed past the east edge is clamped inside", "x=%.1f" % e.position.x)
	e.position = Vector2(300, 520)
	e.velocity = Vector2(0, 160)
	await _frames(3)
	ok(e.position.y <= 514.0, "boundary: an enemy pushed past the south edge is clamped inside", "y=%.1f" % e.position.y)
	# NPC at the edge: its stroll target is clamped to the area inside walkable bounds
	var npc = world.npcs[0]
	npc.state = "walk"
	npc.position = Vector2(4, 300)
	npc.tx = -30.0
	npc.ty = 300.0
	npc.stuck = 0.0
	await _frames(4)
	ok(npc.position.x >= 19.5, "boundary: a villager walking to the west edge stays inside", "x=%.1f" % npc.position.x)
	npc.position = Vector2(800, 300)
	npc.tx = 900.0
	npc.ty = 300.0
	npc.stuck = 0.0
	await _frames(4)
	ok(npc.position.x <= 780.5, "boundary: a villager walking to the east edge stays inside", "x=%.1f" % npc.position.x)

# ------------------------------------------------------------------ 8 enemy and NPC obstacles
func _t_enemy_and_npc() -> void:
	print("\n-- enemy and NPC collision with world obstacles --")
	# enemy chasing Ayla across the pond bank and behind a house
	await _fresh("village", [700, 155])
	player.position = Vector2(700, 155)
	var e = world.spawn_enemy("earth", "slime", 550, 155)
	await _frames(1)
	e.stun = 0.0
	e.state = "chase"
	var epen := false
	for i in 100:
		await get_tree().physics_frame
		if is_instance_valid(e) and world._solid_hit(e.position + Vector2(0, 6.0), 1.0):
			epen = true
	ok(not epen and is_instance_valid(e), "enemy: chasing through a house never enters the wall collider", "enemy@%s player@%s" % [str(e.position) if is_instance_valid(e) else "gone", str(player.position)])
	# enemy chasing across the pond cannot enter the water
	await _fresh("village", [760, 412])
	player.position = Vector2(760, 412)
	var ew = world.spawn_enemy("earth", "slime", 530, 412)
	await _frames(1)
	ew.stun = 0.0
	ew.state = "chase"
	var wpen := false
	for i in 110:
		await get_tree().physics_frame
		if is_instance_valid(ew) and world._solid_hit(ew.position + Vector2(0, 6.0), 2.0):
			wpen = true
	ok(not wpen and is_instance_valid(ew), "enemy: chasing across the village pond never enters the water", "enemy@%s" % (str(ew.position) if is_instance_valid(ew) else "gone"))
	# NPC walking at a house wall
	await _fresh("village", [740, 420])
	player.position = Vector2(740, 420)
	var npc = world.npcs[0]
	npc.position = Vector2(110, 174)
	npc.state = "walk"
	npc.tx = 210.0
	npc.ty = 174.0
	npc.stuck = 0.0
	npc.last_x = npc.position.x
	npc.last_y = npc.position.y
	var npen := false
	for i in 120:
		await get_tree().physics_frame
		if world._solid_hit(npc.position, 4.0):
			npen = true
	ok(not npen and npc.position.x <= 240.0 and npc.position.x >= 100.0, "npc: a villager walking at a house wall never enters it", "npc@%s" % str(npc.position))
	await _t_npc_collision()

# ------------------------------------------------------------------ 8b NPC character collision
func _npc_gap(npc_pos: Vector2) -> float:
	var sh := 0.4
	var r := Rect2(player.position.x - 7.0 + sh, player.position.y + 3.0 + sh, 14.0 - 2.0 * sh, 12.0 - 2.0 * sh)
	var q := Vector2(clamp(npc_pos.x, r.position.x, r.end.x), clamp(npc_pos.y, r.position.y, r.end.y))
	return q.distance_to(npc_pos)

func _t_npc_collision() -> void:
	# Ayla is blocked by a villager (collider circle r7 on the feet) on every side.
	await _fresh("village", [400, 230])
	var npc = world.npcs[0]
	npc.position = Vector2(400, 300)
	npc.home = npc.position
	npc.spot = npc.position
	npc.state = "idle"
	npc.next_at = 1e15
	npc.look_at = 1e15
	var res := true
	var det := ""
	for probe in [
		[Vector2(360, 300), Vector2(1, 0), "x", 386.0],
		[Vector2(440, 300), Vector2(-1, 0), "x", 414.0],
		[Vector2(400, 268), Vector2(0, 1), "y", 278.0],
		[Vector2(400, 334), Vector2(0, -1), "y", 304.0],
	]:
		await _place(probe[0].x, probe[0].y)
		await _walk(probe[1], 26)
		var v: float = player.position.x if str(probe[2]) == "x" else player.position.y
		if abs(v - float(probe[3])) > 7.0 or _npc_gap(npc.position) < 6.8:
			res = false
			det += "%s=%.1f want %.1f gap=%.1f " % [str(probe[1]), v, float(probe[3]), _npc_gap(npc.position)]
	ok(res, "npc: Ayla is blocked by a villager from the left, right, front and back", det)
	# diagonal slide around the villager
	await _place(360, 270)
	var npen := false
	world.joystick_vec = Vector2(1, 1).normalized()
	for i in 46:
		await get_tree().physics_frame
		if _npc_gap(npc.position) < 6.7:
			npen = true
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	var nmv: float = player.position.distance_to(Vector2(360, 270))
	ok(not npen and nmv > 15.0, "npc: diagonal input slides around a villager without entering her", "moved=%.1f gap=%.1f" % [nmv, _npc_gap(npc.position)])
	# an enemy chasing Ayla stops at a villager instead of walking through her
	await _fresh("village", [600, 300])
	player.position = Vector2(600, 300)
	var npc2 = world.npcs[0]
	npc2.position = Vector2(450, 300)
	npc2.home = npc2.position
	npc2.spot = npc2.position
	npc2.state = "idle"
	npc2.next_at = 1e15
	npc2.look_at = 1e15
	var e2 = world.spawn_enemy("earth", "slime", 380, 300)
	await _frames(1)
	e2.stun = 0.0
	e2.state = "chase"
	var min_d := 999.0
	for i in 120:
		await get_tree().physics_frame
		if is_instance_valid(e2):
			min_d = min(min_d, e2.position.distance_to(npc2.position))
	ok(min_d >= 14.0 and is_instance_valid(e2), "enemy: a chasing enemy stops at a villager and never overlaps her", "min=%.1f enemy@%s" % [min_d, str(e2.position) if is_instance_valid(e2) else "gone"])

# ------------------------------------------------------------------ 9 diagonal movement
func _t_diagonal() -> void:
	print("\n-- diagonal movement around obstacles --")
	await _fresh("village", [561, 140])
	var start := Vector2(561, 140)
	await _place(start.x, start.y)
	var pen := false
	world.joystick_vec = Vector2(1, 1).normalized()
	for i in 56:
		await get_tree().physics_frame
		if _player_hits(player.position):
			pen = true
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	var moved: float = player.position.distance_to(start)
	ok(not pen and moved > 30.0 and not _player_hits(player.position), "diagonal: Ayla slides around a house corner without sticking", "moved=%.1f pos=%s" % [moved, str(player.position)])
	# diagonal through the yard fence gap: from the gate side, up-left slips around the fence end
	await _fresh("yard", [400, 110])
	var st2 := Vector2(400, 110)
	await _place(st2.x, st2.y)
	pen = false
	world.joystick_vec = Vector2(-1, -1).normalized()
	for i in 46:
		await get_tree().physics_frame
		if _player_hits(player.position):
			pen = true
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	ok(not pen and player.position.y < 62.0 and player.position.x < 368.0, "diagonal: Ayla passes the fence end on a diagonal", "pos=%s" % str(player.position))
	# interior: diagonal into the room corner stays clean and in bounds
	await _fresh("tobin_shop", [320, 290])
	world.joystick_vec = Vector2(1, 1).normalized()
	pen = false
	for i in 40:
		await get_tree().physics_frame
		if _player_hits(player.position) or not _in_bounds(player.position):
			pen = true
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	ok(not pen, "diagonal: pushing into an interior corner never penetrates the walls or leaves the bounds", "pos=%s" % str(player.position))

# ------------------------------------------------------------------ 9b draw order
func _t_sort_order() -> void:
	print("\n-- draw order (foot-line sort) --")
	await _fresh("village", [540, 70])
	await _place(540, 70)
	var house_z := 500 + int(130.0 + 39.0 - 15.0)
	ok(player.z_index == 500 + int(player.position.y), "sort: Ayla's z follows her foot line with the shared 500 offset", "z=%d y=%.1f" % [player.z_index, player.position.y])
	ok(world.ents.y_sort_enabled, "sort: the entity layer keeps y-sort enabled")
	await _walk(Vector2(1, 0), 60)
	ok(player.z_index < house_z, "sort: Ayla in the lane behind the roof draws behind the house", "pz=%d hz=%d y=%.1f" % [player.z_index, house_z, player.position.y])
	await _place(620, 190)
	await _frames(1)
	ok(player.z_index > house_z and not _player_hits(player.position), "sort: Ayla at the front door step draws in front of the house", "pz=%d hz=%d" % [player.z_index, house_z])
	# tree: behind the canopy vs in front of the trunk
	var tp: Vector2 = world.tree_points[0]
	var tree_z := 500 + int(tp.y + 24.0 - 15.0)
	await _place(tp.x, tp.y - 8.0)
	await _frames(1)
	var behind_z: int = player.z_index
	await _place(tp.x, tp.y + 30.0)
	await _frames(1)
	var front_z: int = player.z_index
	ok(behind_z < tree_z and front_z > tree_z, "sort: Ayla behind the canopy draws behind the tree; below the trunk she draws in front", "behind=%d tree=%d front=%d tree@%s" % [behind_z, tree_z, front_z, str(tp)])

# ------------------------------------------------------------------ 9c object sort
func _poi_sprite(kind: String, id_key: String = "", id_val: String = "") -> Array:
	for o: Dictionary in world.pois:
		if str(o.get("kind", "")) != kind:
			continue
		if id_key != "" and str(o.get(id_key, "")) != id_val:
			continue
		var sp = o.get("sprite")
		if sp != null and is_instance_valid(sp):
			return [o, sp]
	return []

func _t_object_sort() -> void:
	print("\n-- draw order (chests, pickups, glints, door markers) --")
	# Every interactive sprite must use the same foot-line key as the scenery:
	# it sits in a wrapper whose z is SORT_Z plus its foot line.
	var bad := ""
	var checked := 0
	for aid in ["village", "forest", "ruins", "caves", "tobin_shop", "veilgate"]:
		await _fresh(aid)
		for o: Dictionary in world.pois:
			var sp = o.get("sprite")
			if sp == null or not is_instance_valid(sp):
				continue
			var wrap = sp.get_parent()
			if wrap == null or wrap == world.ents:
				bad += "%s:%s:no-wrap " % [aid, str(o.get("kind", ""))]
				continue
			var want: int = 500 + int(wrap.position.y)
			if wrap.z_index != want or wrap.z_index <= 500 or sp.z_index != 0:
				bad += "%s:%s:z=%d want=%d " % [aid, str(o.get("kind", "")), wrap.z_index, want]
			checked += 1
	ok(bad == "" and checked >= 12, "sort: chests, pickups, glints and the vines use a foot-line wrapper key", "checked=%d %s" % [checked, bad])
	# Ayla above an object draws behind it; below it she draws in front.
	# Village chest v1, ruins pearl p1 and the ruins Veil Gate arch door marker.
	await _fresh("village")
	var ch := _poi_sprite("chest2")
	if ch.size() == 2:
		var cx: float = float(ch[0]["x"])
		var cw = ch[1].get_parent()
		await _place(cx, cw.position.y - 12.0)
		var cz: int = cw.z_index
		var c_behind: bool = player.z_index < cz
		await _place(cx, cw.position.y + 12.0)
		ok(c_behind and player.z_index > cz, "sort: Ayla behind a chest draws behind it; below it she draws in front", "chest@%.1f pz=%d cz=%d" % [cw.position.y, player.z_index, cz])
	else:
		ok(false, "sort: Ayla behind a chest draws behind it; below it she draws in front", "no village chest")
	await _fresh("ruins")
	var pk := _poi_sprite("item", "item", "tidepearl")
	if pk.size() == 2:
		var px: float = float(pk[0]["x"]) + 40.0
		var pw = pk[1].get_parent()
		await _place(px, pw.position.y - 12.0)
		var pz: int = pw.z_index
		var p_behind: bool = player.z_index < pz and not bool(pk[0].get("gone", false))
		await _place(px, pw.position.y + 12.0)
		ok(p_behind and not bool(pk[0].get("gone", false)) and player.z_index > pz, "sort: Ayla behind a pickup draws behind it; below it she draws in front", "pickup@%.1f pz=%d wz=%d gone=%s" % [pw.position.y, player.z_index, pz, str(pk[0].get("gone", false))])
	else:
		ok(false, "sort: Ayla behind a pickup draws behind it; below it she draws in front", "no ruins pickup")
	var door_wrap = null
	for c in world.ents.get_children():
		if c.get_child_count() == 1 and c.get_child(0) is Sprite2D and c.get_child(0).texture != null and str(c.get_child(0).texture.resource_path).contains("door_arch"):
			door_wrap = c
			break
	if door_wrap != null:
		await _place(500.0, door_wrap.position.y - 12.0)
		var dz: int = door_wrap.z_index
		var d_behind: bool = player.z_index < dz
		await _place(500.0, door_wrap.position.y + 12.0)
		ok(d_behind and player.z_index > dz, "sort: Ayla above the gate arch draws behind the door marker; below it she draws in front", "door@%.1f pz=%d dz=%d" % [door_wrap.position.y, player.z_index, dz])
	else:
		ok(false, "sort: Ayla above the gate arch draws behind the door marker; below it she draws in front", "no arch door sprite")

# ------------------------------------------------------------------ 10 layouts
func _t_layouts() -> void:
	print("\n-- landscape and portrait layouts --")
	var win := get_window()
	var orig: Vector2i = win.size
	for sz in [Vector2i(1280, 720), Vector2i(720, 1280)]:
		var portrait: bool = sz.y > sz.x
		var tag := "portrait" if portrait else "landscape"
		win.size = sz
		await _frames(4)
		# outdoor: boundary clamps and house wall collision
		await _fresh("village", [30, 300])
		await _place(30, 300)
		await _walk(Vector2(-1, 0), 30)
		var lx: float = player.position.x
		await _place(560, 150)
		await _walk(Vector2(1, 0), 30)
		var hx: float = player.position.x
		var o1: bool = lx >= 7.5 and lx <= 10.5 and hx >= 564.0 and hx <= 576.0 and not _player_hits(player.position)
		await _fresh("forest", [70, 360])
		var tp: Vector2 = _best_tree()
		await _place(tp.x - 30.0, tp.y + 7.0)
		await _walk(Vector2(1, 0), 24)
		var tx: float = player.position.x
		ok(o1 and tx >= tp.x - 21.0 and tx <= tp.x - 11.0 and not _player_hits(player.position), "layout %s: boundaries, house walls and tree trunks collide the same way" % tag, "lx=%.1f hx=%.1f tx=%.1f" % [lx, hx, tx])
		# interior: the room fills the screen, walls bound it and the exit still opens
		await _fresh("tobin_shop", [320, 300])
		var pb: Rect2 = world.play_bounds
		var ext_ok: bool = (pb.size.x >= 640.0 or pb.size.y >= 360.0) and world.interior
		await _place(320, pb.end.y - 60.0)
		await _walk_until_area("village", Vector2(0, 1), 50)
		var exited: bool = world.area_id == "village"
		ok(ext_ok and exited, "layout %s: interior walls scale with the screen and the exit doorway still works" % tag, "bounds=%s area=%s" % [str(pb), world.area_id])
		# temple arch in this layout
		await _fresh("temple", [400, 100], true)
		await _place(400, 100)
		await _walk_until_area("veilgate", Vector2(0, -1), 50)
		ok(world.area_id == "veilgate", "layout %s: the temple arch doorway is reachable" % tag, "area=%s" % world.area_id)
		# wall collision on all four sides of an interior at this aspect ratio
		await _fresh("maren_cottage", [320, 300])
		var sides_ok := true
		var sd := ""
		var pb2: Rect2 = world.play_bounds
		for probe in [
			[Vector2(200, pb2.end.y - 60.0), Vector2(0, 1), "y", pb2.end.y - 24.0 - 15.0],
			[Vector2(320, pb2.position.y + 66.0), Vector2(0, -1), "y", pb2.position.y + 36.0 - 3.0],
			[Vector2(pb2.position.x + 40.0, 240), Vector2(-1, 0), "x", pb2.position.x + 16.0 + 7.0],
			[Vector2(pb2.end.x - 40.0, 240), Vector2(1, 0), "x", pb2.end.x - 16.0 - 7.0],
		]:
			var st: Vector2 = probe[0]
			if _player_hits(st):
				sides_ok = false
				sd += "start-blocked@%s " % str(st)
				continue
			await _place(st.x, st.y)
			await _walk(probe[1], 26)
			var v: float = player.position.x if str(probe[2]) == "x" else player.position.y
			if abs(v - float(probe[3])) > 9.0 or _player_hits(player.position):
				sides_ok = false
				sd += "%s=%.1f want %.1f " % [str(probe[1]), v, float(probe[3])]
		ok(sides_ok, "layout %s: all four interior walls stop Ayla at the room edge" % tag, sd)
	win.size = orig
	await _frames(4)
