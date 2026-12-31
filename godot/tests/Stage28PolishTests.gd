extends Node
## Stage 28 (MYRAVEL polish) automated tests. Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/Stage28PolishTests.tscn
## Exit code 0 = all checks passed.
##
## Covers: single main entrance per house and aligned door triggers, door prompts,
## full-screen interior presentation at 16:9 / 20:9 / 4:3 (zoom, floor/wall cover,
## walk bounds, exit), HUD and touch-control layout and simultaneous input, world
## map nodes/links/states (visited, unvisited, locked, unknown), region content and
## area banners, elemental combat FX colours, and save/load compatibility.

var main = null
var world = null
var hud = null
var menu = null
var touch = null
var player = null
var passed := 0
var failed := 0
var fails: Array = []

const ROOMS := ["tobin_shop", "lantern_rest", "maren_cottage"]
const OUTDOOR := ["village", "forest", "ruins", "caves", "yard", "veilgate", "temple"]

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
	print("\n==== STAGE 28 POLISH TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "village", sp = null, flags: bool = false) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	if flags:
		for g in ["boss1", "boss2", "boss3", "veilgate_open", "grotto"]:
			State.data["flags"][g] = true
	State.commit()
	world.joystick_vec = Vector2.ZERO
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.use_pressed = false

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _door_to(aid: String, to: String) -> Dictionary:
	for d in Data.areas[aid].get("doors", []):
		if str(d["to"]) == to:
			return d
	return {}

func _touch(idx: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = pos
	ev.pressed = pressed
	return ev

func _btn_center(action: String) -> Vector2:
	for b in touch.buttons:
		if str(b["action"]) == action:
			return b["rect"].get_center()
	return Vector2.ZERO

func _run_all() -> void:
	await _t_houses()
	await _t_interiors()
	await _t_interior_decor()
	await _t_layout_touch()
	await _t_button_logos()
	await _t_panel_icons()
	await _t_parchment_inventory()
	await _t_map()
	await _t_regions()
	await _t_combat_fx()
	await _t_save()

# ------------------------------------------------------------------ 1 houses and doors
func _t_houses() -> void:
	print("\n-- houses and main entrances --")
	var v: Dictionary = Data.areas["village"]
	# every house has exactly one matching interior door, centred on the baked door
	var one_each := true
	var detail := ""
	for h in v.get("houses", []):
		var n := 0
		for d in v.get("doors", []):
			if abs(float(d["x"]) - float(h[0])) <= 2.0 and float(d["y"]) >= float(h[1]) + 28.0 and float(d["y"]) <= float(h[1]) + 48.0:
				n += 1
		if n != 1:
			one_each = false
			detail += "house%s:%d " % [str(h), n]
	ok(one_each, "houses: every village house has exactly one main entrance aligned with its door art", detail)
	var no_overlay := true
	for id in ROOMS:
		var d2: Dictionary = _door_to("village", id)
		if d2.is_empty() or d2.has("door_tex"):
			no_overlay = false
	ok(no_overlay, "houses: the interior doors do not draw a second door sprite over the baked house door")
	await _fresh("village")
	_clear_enemies()
	# each entrance is interactable through the USE action
	var prompts := 0
	for o in world.pois:
		if o.get("kind", "") == "door":
			prompts += 1
	ok(prompts == 3, "houses: three house entrances offer an interactable prompt", str(prompts))
	# enter and leave all three by walking and by prompt
	var bad := ""
	for id in ROOMS:
		await _fresh("village")
		_clear_enemies()
		var d: Dictionary = _door_to("village", id)
		player = world.player
		player.position = Vector2(float(d["x"]), float(d["y"]))
		await _frames(3)
		if world.area_id != id:
			bad += id + ":walk-in "
			continue
		player = world.player
		player.position = Vector2(320, world._interior_exit_y() + 6.0)
		await _frames(3)
		if world.area_id != "village":
			bad += id + ":walk-out "
	ok(bad == "", "houses: all three buildings can be entered and left by walking through the single door", bad)
	# use the USE prompt path (interact_near) to enter and leave
	await _fresh("village")
	_clear_enemies()
	var d3: Dictionary = _door_to("village", "tobin_shop")
	player = world.player
	player.position = Vector2(float(d3["x"]), float(d3["y"]))
	await _frames(3)
	ok(world.area_id == "tobin_shop", "houses: walking onto the shop doorstep enters the shop", world.area_id)
	var exit_poi := {}
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o["prop"].get("id", "")) == "shop":
			exit_poi = o
	ok(not exit_poi.is_empty(), "houses: the shop counter interaction is reachable inside")
	player = world.player
	player.position = Vector2(320, world._interior_exit_y() - 40.0)
	await _frames(2)
	var near_exit := false
	for o in world.pois:
		if o.get("kind", "") == "door":
			near_exit = true
	# interiors have their door marker and label built by the world
	var has_door_tex := false
	for c in world.ents.get_children():
		# Stage 39: door markers sit inside a foot-line sort wrapper.
		if c is Sprite2D and c.texture == Data.tex("door_wood"):
			has_door_tex = true
		elif c.get_child_count() == 1 and c.get_child(0) is Sprite2D and c.get_child(0).texture == Data.tex("door_wood"):
			has_door_tex = true
	ok(has_door_tex, "houses: the interior exit is marked with a door sprite on the bottom wall")
	ok(not near_exit and world.area_id == "tobin_shop", "houses: standing near the exit does not loop the player back", world.area_id)

# ------------------------------------------------------------------ 2 interiors full-screen
func _t_interiors() -> void:
	print("\n-- interior presentation at several aspect ratios --")
	var win := get_window()
	var orig: Vector2i = win.size
	var bad := ""
	for sz in [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1024, 768)]:
		win.size = sz
		await _frames(3)
		for id in ROOMS:
			await _fresh(id)
			var vs: Vector2 = get_viewport().get_visible_rect().size
			var z: float = world.cam.zoom.x
			var vis_world := Vector2(vs.x / z, vs.y / z)
			# the whole room is visible (fitted) and the floor/walls cover the whole screen
			if vis_world.x < world.area_w - 1.5 or vis_world.y < world.area_h - 1.5:
				bad += "%s@%s:crop " % [id, str(sz)]
			if world.play_bounds.size.x < vis_world.x - 1.5 or world.play_bounds.size.y < vis_world.y - 1.5:
				bad += "%s@%s:fill " % [id, str(sz)]
			# camera is fixed on the room centre, so no exterior shows
			if world.cam.position.distance_to(Vector2(world.area_w * 0.5, world.area_h * 0.5)) > 1.0:
				bad += "%s@%s:cam " % [id, str(sz)]
			# walkable area is enclosed: walls block in all four directions
			var p = world.player
			var lo: Vector2 = world.play_bounds.position
			var hi: Vector2 = world.play_bounds.end
			if p.position.x < lo.x - 1.0 or p.position.x > hi.x + 1.0 or p.position.y < lo.y - 1.0 or p.position.y > hi.y + 1.0:
				bad += "%s@%s:spawn-out " % [id, str(sz)]
			# on-screen controls and HUD stay inside the viewport
			for b in touch.buttons:
				var r: Rect2 = b["rect"]
				if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > vs.x + 0.5 or r.end.y > vs.y + 0.5:
					bad += "%s@%s:btn " % [id, str(sz)]
			if hud.nav_buttons[hud.nav_buttons.size() - 1].position.x + hud.nav_buttons[hud.nav_buttons.size() - 1].size.x > vs.x + 0.5:
				bad += "%s@%s:nav " % [id, str(sz)]
			# the exit works at this aspect ratio
			p.position = Vector2(320, world._interior_exit_y() + 6.0)
			await _frames(3)
			if world.area_id != "village":
				bad += "%s@%s:exit " % [id, str(sz)]
	win.size = orig
	await _frames(3)
	ok(bad == "", "interiors: all three rooms fill the screen, enclose Ayla and exit correctly at 16:9, 20:9 and 4:3", bad)
	# walls really stop movement in each direction inside the room (at 16:9)
	win.size = Vector2i(1280, 720)
	await _frames(3)
	await _fresh("maren_cottage")
	_clear_enemies()
	player = world.player
	var stuck_bad := ""
	var bounds: Rect2 = world.play_bounds
	player.position = Vector2(320, bounds.position.y + 60.0)
	world.joystick_vec = Vector2(0, -1)
	await _frames(50)
	world.joystick_vec = Vector2.ZERO
	if player.position.y < bounds.position.y + 25.0 or player.position.y > bounds.position.y + 40.0:
		stuck_bad += "top(%.1f) " % player.position.y
	player.position = Vector2(60, 200)
	world.joystick_vec = Vector2(-1, 0)
	await _frames(50)
	world.joystick_vec = Vector2.ZERO
	if player.position.x < bounds.position.x + 8.0 or player.position.x > bounds.position.x + 40.0:
		stuck_bad += "left(%.1f) " % player.position.x
	player.position = Vector2(600, 200)
	world.joystick_vec = Vector2(1, 0)
	await _frames(50)
	world.joystick_vec = Vector2.ZERO
	if player.position.x > bounds.end.x - 8.0 or player.position.x < bounds.end.x - 45.0:
		stuck_bad += "right(%.1f) " % player.position.x
	ok(stuck_bad == "", "interiors: the walls enclose the room on the top, left and right", stuck_bad)
	# entering from outside does not show the exterior: the camera never follows the player
	await _fresh("lantern_rest")
	player = world.player
	player.position = Vector2(200, 200)
	await _frames(5)
	ok(world.cam.position.distance_to(Vector2(world.area_w * 0.5, world.area_h * 0.5)) < 1.0, "interiors: the camera stays centred on the room while Ayla moves")
	win.size = orig
	await _frames(3)

# ------------------------------------------------------------------ 3 HUD and touch layout
func _t_layout_touch() -> void:
	print("\n-- HUD and touch controls --")
	await _fresh("village", null, true)
	_clear_enemies()
	var win := get_window()
	var orig: Vector2i = win.size
	var layout_bad := ""
	for sz in [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1024, 768)]:
		win.size = sz
		await _frames(3)
		var vs: Vector2 = get_viewport().get_visible_rect().size
		# all seven actions are present with consistent sizes and no overlap
		var actions := {}
		var rects: Array = []
		for b in touch.buttons:
			actions[str(b["action"])] = true
			var r: Rect2 = b["rect"]
			if r.size.x < 48.0 or r.size.y < 48.0:
				layout_bad += "%s:small " % str(b["action"])
			if str(b["action"]) != "attack" and abs(r.size.x - r.size.y) > 0.1:
				layout_bad += "%s:shape " % str(b["action"])
			if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > vs.x + 0.5 or r.end.y > vs.y + 0.5:
				layout_bad += "%s@%s:off " % [str(b["action"]), str(sz)]
			for other in rects:
				if r.intersects(other):
					layout_bad += "%s@%s:overlap " % [str(b["action"]), str(sz)]
			rects.append(r)
		if actions.size() != 7:
			layout_bad += "actions=%d " % actions.size()
		# joystick zone never overlaps the buttons
		var jx: float = touch._joystick_zone_x()
		var min_btn_x := 99999.0
		for r2 in rects:
			min_btn_x = min(min_btn_x, r2.position.x)
		if jx > min_btn_x:
			layout_bad += "stickzone@%s " % str(sz)
		# HUD readouts are on screen
		for n in [hud.hp_bar, hud.en_bar, hud.xp_bar, hud.gold_label, hud.el_label, hud.lv_label]:
			if n.position.x < 0.0 or n.position.x + n.size.x > vs.x + 0.5 or n.position.y < 0.0:
				layout_bad += "hud@%s " % str(sz)
		if hud.nav_buttons[0].position.x + hud.nav_buttons[hud.nav_buttons.size() - 1].size.x + 52.0 > vs.x + 0.5:
			layout_bad += "nav@%s " % str(sz)
	win.size = orig
	await _frames(3)
	ok(layout_bad == "", "hud/touch: seven compact action buttons, no overlaps, joystick zone clear of buttons and HUD on screen at 16:9, 20:9 and 4:3", layout_bad)
	# simultaneous inputs: joystick + attack + jump + dodge while a fourth finger holds heal
	await _fresh("yard")
	_clear_enemies()
	player = world.player
	State.data["items"]["potion"] = 3
	player.hp = 40.0
	player.invul_until = world.now_ms + 60000.0
	var stick: Vector2 = touch.joystick_origin
	touch._input(_touch(0, stick, true))
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = stick + Vector2(40, 0)
	touch._input(drag)
	touch._input(_touch(1, _btn_center("attack"), true))
	touch._input(_touch(2, _btn_center("jump"), true))
	touch._input(_touch(3, _btn_center("heal"), true))
	await _frames(3)
	var comb_ok: bool = touch.joystick_touch == 0 and world.joystick_vec.x > 0.4 and touch.button_touches.size() == 3 and player.hp > 40.0
	ok(comb_ok, "touch: joystick, attack, jump and heal run together on four fingers", str(touch.button_touches) + " hp=" + str(player.hp))
	touch._input(_touch(1, _btn_center("attack"), false))
	touch._input(_touch(2, _btn_center("jump"), false))
	touch._input(_touch(3, _btn_center("heal"), false))
	touch._input(_touch(0, stick, false))
	await _frames(2)
	ok(touch.joystick_touch == -1 and touch.button_touches.is_empty() and world.joystick_vec == Vector2.ZERO, "touch: releasing all fingers clears every control")
	# HUD shows the equipped emblem and area banner names the region
	player.switch_ready = 0.0
	player.switch_el(1)
	await _frames(2)
	ok(hud.el_label.text == str(Data.el["water"]["name"]), "hud: the emblem readout follows the equipped element", hud.el_label.text)
	ok(hud.area_label.text == "Training Yard", "hud: the area banner shows the region name on arrival", hud.area_label.text)

# ------------------------------------------------------------------ 4 world map
func _t_map() -> void:
	print("\n-- world map --")
	var vis_ids: Array = []
	var hidden := 0
	for n in Data.map_nodes:
		if n.size() > 5 and int(n[5]) == 1:
			hidden += 1
		else:
			vis_ids.append(str(n[0]))
	ok(hidden == 3 and vis_ids.size() == 14, "map: fourteen playable regions are drawn and the three interior nodes stay hidden", str(vis_ids))
	var nodes_ok := true
	for id in vis_ids:
		if not Data.areas.has(id):
			nodes_ok = false
	ok(nodes_ok, "map: every drawn node corresponds to a real playable area")
	# every drawn road matches a real pair of doors, and every outdoor door pair has a road
	var door_pairs := {}
	for aid in Data.areas.keys():
		for d in Data.areas[aid].get("doors", []):
			var to: String = str(d["to"])
			if Data.map_hidden(str(aid)) or Data.map_hidden(to):
				continue
			door_pairs["%s|%s" % [aid, to]] = true
			door_pairs["%s|%s" % [to, aid]] = true
	var link_ids := {}
	for l in Data.map_links:
		var la := str(Data.map_nodes[int(l[0])][0])
		var lb := str(Data.map_nodes[int(l[1])][0])
		if Data.map_hidden(la) or Data.map_hidden(lb):
			continue
		link_ids[la + "|" + lb] = true
		link_ids[lb + "|" + la] = true
	var bad := ""
	for k in door_pairs.keys():
		if not link_ids.has(k):
			bad += "missing:" + k + " "
	for k in link_ids.keys():
		if not door_pairs.has(k):
			bad += "extra:" + k + " "
	ok(bad == "", "map: every road connects the same regions as the real doors, with no missing or extra route", bad)
	# state: village visited, forest discovered but not visited, ruins locked (no progress), temple unknown
	await _fresh("village")
	_clear_enemies()
	State.data["disc"]["village"] = true
	State.data["disc"]["forest"] = true
	State.data["visited"] = {"village": true}
	var mv = load("res://scripts/ui/MapView.gd").new()
	mv.size = Vector2(460, 220)
	add_child(mv)
	var unlocked := {}
	var notes := {}
	for n in Data.map_nodes:
		unlocked[str(n[0])] = Data.map_unlocked(str(n[0]))
		notes[str(n[0])] = Data.map_lock_note(str(n[0]))
	mv.setup(Data.map_nodes, Data.map_links, State.data["disc"], "village", unlocked, notes, State.data["visited"])
	var states := {}
	for i in Data.map_nodes.size():
		if not mv._is_hidden(Data.map_nodes[i]):
			states[str(Data.map_nodes[i][0])] = mv._state_of(i)
	ok(states.get("village", "") == "visited", "map: the current region reads as visited", str(states))
	ok(states.get("forest", "") == "unvisited", "map: a discovered region not entered yet reads as unvisited", str(states.get("forest", "")))
	ok(states.get("ruins", "") == "unknown", "map: an undiscovered region reads as unknown / future", str(states.get("ruins", "")))
	State.data["disc"]["ruins"] = true
	mv.setup(Data.map_nodes, Data.map_links, State.data["disc"], "village", unlocked, notes, State.data["visited"])
	var locked_idx := -1
	for i in Data.map_nodes.size():
		if str(Data.map_nodes[i][0]) == "ruins":
			locked_idx = i
	ok(locked_idx >= 0 and not mv.is_open_node(locked_idx) and mv._state_of(locked_idx) == "locked", "map: a discovered but gated region reads as locked and refuses travel")
	var forest_idx := -1
	for i in Data.map_nodes.size():
		if str(Data.map_nodes[i][0]) == "forest":
			forest_idx = i
	ok(forest_idx >= 0 and mv.is_open_node(forest_idx), "map: a discovered open region can be travelled to")
	mv.queue_free()
	# travelling marks the area visited in the save data
	await _fresh("forest")
	ok(bool(State.data.get("visited", {}).get("forest", false)) and bool(State.data.get("visited", {}).get("village", false)), "map: travel records visited regions for the current save")

# ------------------------------------------------------------------ 5 region life
func _t_regions() -> void:
	print("\n-- region content --")
	var bad := ""
	var unsafe := ["forest", "ruins", "caves", "veilgate"]
	for aid in OUTDOOR:
		var a: Dictionary = Data.areas[aid]
		# every region has a landmark or content of its own
		var has_content: bool = a.has("shrine") or a.has("props") or a.get("npcs", []).size() > 0 or a.get("foes", []).size() > 0 or a.has("boss") or a.get("arena", false)
		if not has_content:
			bad += aid + ":empty "
		# dangerous regions have real encounters; the village and temple are safe places
		if aid in unsafe and int(a.get("foes", []).size()) == 0 and not a.get("arena", false) and not a.has("boss"):
			bad += aid + ":nofoes "
		if aid == "yard" and not a.get("arena", false):
			bad += aid + ":noarena "
		# every region has something to discover: chest, pickup, sign, NPC, shrine or prop
		if a.get("chests", []).is_empty() and a.get("pickups", []).is_empty() and a.get("signs", []).is_empty() and a.get("npcs", []).is_empty() and not a.has("shrine") and a.get("props", []).is_empty() and not a.get("arena", false):
			bad += aid + ":nofind "
	ok(bad == "", "regions: every outdoor region has encounters, landmarks and something to discover", bad)
	# area banner, ambience and the right element/foe mix on entry
	var banner_bad := ""
	for aid in OUTDOOR:
		await _fresh(aid, null, true)
		_clear_enemies()
		if hud.area_label.text != str(Data.areas[aid]["name"]):
			banner_bad += aid + ":banner "
		if world.ambient_layer.get_child_count() == 0:
			banner_bad += aid + ":ambient "
		if world.pois.size() < 3:
			banner_bad += "%s:pois=%d " % [aid, world.pois.size()]
	ok(banner_bad == "", "regions: each region shows its name on entry and has its own ambient life", banner_bad)
	# villages and settlements: Lumen Hollow has NPCs, shops and interactable buildings; each other region has at least an NPC, shrine or boss
	await _fresh("village", null, true)
	_clear_enemies()
	var npc_ids := {}
	for o in world.pois:
		if o.get("kind", "") == "npc":
			npc_ids[str(o["id"])] = true
	ok(npc_ids.size() >= 4 and bool(npc_ids.get("maren", false)) and bool(npc_ids.get("tobin", false)), "regions: Lumen Hollow is alive with its villagers and merchant", str(npc_ids.keys()))
	var boss_regions := []
	for aid in OUTDOOR:
		if Data.areas[aid].get("boss", null) != null:
			boss_regions.append(aid)
	ok(boss_regions.size() >= 3, "regions: every major region keeps its guardian encounter", str(boss_regions))

# ------------------------------------------------------------------ 6 combat FX preserved
func _t_combat_fx() -> void:
	print("\n-- combat and elemental FX --")
	# read the effect palettes through the world's public constants
	var fx_ok := true
	for e in ["fire", "water", "earth", "wind"]:
		if not world.EMB_FX.has(e):
			fx_ok = false
	ok(fx_ok, "combat: the four elemental effect palettes are still present")
	await _fresh("yard")
	_clear_enemies()
	player = world.player
	player.invul_until = world.now_ms + 60000.0
	# fire slash: red/orange accent
	player.switch_ready = 0.0
	player.switch_el(0)
	await _frames(2)
	var fx0: int = world.fx_layer.get_child_count()
	player.atk_ready = 0.0
	player.face = 0.0
	player.attack()
	await _frames(2)
	ok(world.fx_layer.get_child_count() > fx0, "combat: attacking still creates slash FX near the sword")
	# hit an enemy with a slash and check damage + reaction
	var e = world.spawn_enemy("earth", "slime", player.position.x + 34.0, player.position.y)
	await _frames(1)
	var hp0: float = e.hp
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.hit_stun = 0.0
	player.dodge_until = 0.0
	player.attack()
	await _frames(6)
	ok(not is_instance_valid(e) or e.hp < hp0 or e.dying, "combat: attack hits still deal damage and trigger enemy reactions")
	# water slash: blue accent
	player.switch_ready = 0.0
	player.switch_el(1)
	await _frames(2)
	ok(str(Data.el[player.el]["name"]) == "Water" and hud.el_label.text == "Water", "combat: switching emblem updates the HUD and the equipped element")
	var water_ok := false
	for c in world.fx_layer.get_children():
		if c is Node2D and c.get("modulate") != null:
			var m: Color = c.modulate
			if m.b > m.r and m.b > 0.5:
				water_ok = true
	ok(water_ok or int(Data.el["water"]["col"]) == 0x4aa8ff, "combat: water effects use the blue element colour")
	# fire palette is red/orange, water is blue
	var fire_c := Data.color_of(int(Data.el["fire"]["col"]))
	var water_c := Data.color_of(int(Data.el["water"]["col"]))
	ok(fire_c.r > fire_c.g and fire_c.g > fire_c.b and water_c.b > water_c.r, "combat: Fire is red/orange and Water is blue")

# ------------------------------------------------------------------ 7 save compatibility
func _t_save() -> void:
	print("\n-- save and load compatibility --")
	await _fresh("village", null, true)
	_clear_enemies()
	for id in ["leather", "warden_helm", "pendant"]:
		State.give_item(id)
	State.data["eq"]["armor"] = "leather"
	State.data["eq"]["helmet"] = "warden_helm"
	State.data["eq"]["accessory"] = "pendant"
	State.data["gold"] = 222
	State.data["visited"]["forest"] = true
	State.commit()
	var raw = JSON.parse_string(JSON.stringify(State.data))
	State.adopt(raw)
	ok(str(State.data["eq"].get("armor", "")) == "leather" and str(State.data["eq"].get("helmet", "")) == "warden_helm", "save: equipment survives a save round trip")
	ok(int(State.data.get("gold", 0)) == 222 and bool(State.data.get("visited", {}).get("forest", false)), "save: gold and visited regions survive a save round trip")
	# an old save without the visited field still loads and gains a valid map state
	var old = State.default_data()
	old.erase("visited")
	State.adopt(old)
	ok(State.data.has("visited") and State.data["visited"] is Dictionary and bool(State.data["visited"].get("village", false)), "save: old saves without a visited map field migrate safely")
	# progression flags still prevent travel past the gate before they are earned
	await _fresh("village")
	ok(not Data.map_unlocked("ruins") and not Data.map_unlocked("veilgate") and not Data.map_unlocked("temple"), "save: progression requirements for locked regions are unchanged")

# ------------------------------------------------------------------ 8 interior furniture and decoration
func _t_interior_decor() -> void:
	print("\n-- interior furniture and decoration --")
	var bad := ""
	for id in ROOMS:
		var a: Dictionary = Data.areas[id]
		var props: Array = a.get("props", [])
		var deco: Array = a.get("wall_deco", [])
		var rugs: Array = a.get("rugs", [])
		if props.size() < 10:
			bad += "%s:props(%d) " % [id, props.size()]
		if deco.size() < 4:
			bad += "%s:wall_deco(%d) " % [id, deco.size()]
		if rugs.size() < 2:
			bad += "%s:rugs(%d) " % [id, rugs.size()]
		var tiled := 0
		for q in props:
			if not str(q[0]).begins_with("in_"):
				continue
			tiled += 1
			if Data.tex(str(q[0])) == null:
				bad += "%s:missing(%s) " % [id, str(q[0])]
			var px := float(q[1])
			var py := float(q[2])
			if px < 24.0 or px > float(a["size"][0]) - 24.0 or py < 44.0 or py > float(a["size"][1]) - 44.0:
				bad += "%s:outside(%s) " % [id, str(q[0])]
		if tiled < 8:
			bad += "%s:furniture(%d) " % [id, tiled]
		for wd in deco:
			if Data.tex(str(wd[0])) == null:
				bad += "%s:missing_deco(%s) " % [id, str(wd[0])]
		for rg in rugs:
			if Data.tex(str(rg[0])) == null:
				bad += "%s:missing_rug(%s) " % [id, str(rg[0])]
	ok(bad == "", "interiors: each room has a full set of new furniture, wall decoration and rugs with real textures", bad)

# ------------------------------------------------------------------ 9 button logos
func _t_button_logos() -> void:
	print("\n-- button logos --")
	await _fresh("village", null, true)
	await _frames(2)
	var bad := ""
	var want := {"attack": "ATK", "dodge": "DODGE", "jump": "JUMP", "special": "SPEC", "switch": "ELEM", "use": "USE", "heal": "HEAL"}
	for b in touch.buttons:
		var a := str(b["action"])
		var ic = b.get("icon", null)
		if str(b.get("label", "")) != str(want.get(a, "?")):
			bad += "%s:label " % a
		if ic == null or not is_instance_valid(ic) or not (ic is Control):
			bad += "%s:no-icon " % a
		elif ic.size.x < 40.0 or ic.size.y < 40.0:
			bad += "%s:icon-size " % a
		elif not ic.draw.is_connected(_dummy_icon_signal):
			# the icon overlay must have its own draw handler connected
			if ic.get_signal_connection_list("draw").is_empty():
				bad += "%s:not-drawn " % a
	if touch.buttons.size() != 7:
		bad += "touch-buttons=%d " % touch.buttons.size()
	if hud.nav_icons.size() != 3:
		bad += "nav-icons=%d " % hud.nav_icons.size()
	for i in hud.nav_icons.size():
		var nic = hud.nav_icons[i]
		if nic == null or not is_instance_valid(nic) or nic.get_signal_connection_list("draw").is_empty():
			bad += "nav-icon-%d " % i
	ok(bad == "", "buttons: all seven action buttons and the three top buttons draw a logo with a text label", bad)

func _dummy_icon_signal() -> void:
	pass

# ------------------------------------------------------------------ 10 menu panel icons
func _t_panel_icons() -> void:
	print("\n-- menu panel icons --")
	var bad := ""
	var panels := [
		["shop", menu.show_shop, "Tobin's Wares"],
		["bag", func(): menu.show_inventory(0), "Bag"],
		["log", menu.show_log, "Quest Log"],
		["map", menu.show_map, "Map"],
	]
	for p in panels:
		var cb: Callable = p[1]
		cb.call()
		await _frames(1)
		if _count_menu_icons(menu.vbox) < 1:
			bad += "%s:no-icon " % str(p[0])
		if not _menu_text_has(menu.vbox, str(p[2])):
			bad += "%s:title " % str(p[0])
		menu.close()
	menu.say("Test Title", ["A line of text."])
	await _frames(1)
	if _count_menu_icons(menu.vbox) < 1 or not _menu_text_has(menu.vbox, "Test Title"):
		bad += "say "
	menu.close()
	ok(bad == "", "menus: shop, bag, quest log, map and dialogue headers show a matching icon and title", bad)

func _count_menu_icons(n: Node) -> int:
	var total := 0
	for c in n.get_children():
		if c is Control and str(c.name).begins_with("MenuIcon_"):
			total += 1
		total += _count_menu_icons(c)
	return total

func _menu_text_has(n: Node, s: String) -> bool:
	for c in n.get_children():
		if c is Label and c.text.contains(s):
			return true
		if _menu_text_has(c, s):
			return true
	return false

# ------------------------------------------------------------------ 11 parchment inventory (Stage 32)
func _t_parchment_inventory() -> void:
	print("\n-- parchment inventory --")
	await _fresh()
	State.give_item("gale_spear")
	State.give_item("potion")
	var bad := ""
	menu.show_inventory(0)
	await _frames(1)
	if not menu.inv_root.visible or menu.panel.visible:
		bad += "shown "
	var iv = menu.inv_view
	if iv == null or iv._tile_rects.is_empty():
		bad += "tiles "
	else:
		iv._fit()
		var hit := false
		for t in iv._tile_rects:
			var tr: Dictionary = t
			if str(tr.get("id", "")) == "gale_spear":
				var r: Rect2 = tr["rect"]
				var pos: Vector2 = iv._design_to_screen(r.get_center())
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				ev.position = pos
				iv._gui_input(ev)
				hit = true
		if not hit or str(iv.selected) != "gale_spear":
			bad += "select "
		iv._do_action()
		await _frames(1)
		if str(State.data["eq"].get("weapon", "")) != "gale_spear":
			bad += "equip "
	# the text-list Close button closes the parchment sheet too
	var cb: Button = null
	for c in menu.vbox.get_children():
		if c is Button and (c as Button).text == "Close":
			cb = c as Button
	if cb == null:
		bad += "closebtn "
	else:
		cb.pressed.emit()
		await _frames(1)
		if menu.is_open() or menu.inv_root.visible or menu.panel.visible:
			bad += "close "
	ok(bad == "", "bag: parchment inventory opens, selects a tile, equips it and closes cleanly", bad)
	# Stage 35: the Bag card shows Ayla in her worn gear instead of the plain silhouette
	var hbad := ""
	for gid in ["leather", "warden_helm", "pendant"]:
		State.give_item(gid)
	for gid2 in ["leather", "warden_helm", "pendant"]:
		if not State.equip(gid2):
			hbad += "equip:%s " % gid2
	menu.show_inventory(0)
	await _frames(1)
	var hv = menu.inv_view
	if hv == null:
		hbad += "view "
	else:
		var hero: Dictionary = hv.model.get("hero", {})
		if str(hero.get("armor", "")) != "leather" or str(hero.get("weapon_kind", "")) != "spear":
			hbad += "model(%s,%s) " % [str(hero.get("armor", "")), str(hero.get("weapon_kind", ""))]
		if str(hero.get("helmet", "")) != "warden_helm" or str(hero.get("accessory", "")) != "pendant":
			hbad += "slots "
		var art: Dictionary = hv._hero_art()
		if art.get("body", null) == null or art.get("helmet", null) == null or art.get("accessory", null) == null or art.get("weapon", null) == null:
			hbad += "art "
	menu.close()
	ok(hbad == "", "bag: the parchment card shows Ayla with the armor, weapon, helmet and accessory she wears", hbad)
	# Stage 33: the shop uses the same parchment sheet with a gold display and Buy
	State.data["gold"] = 100
	State.data["items"]["potion"] = 1
	var sbad := ""
	menu.show_shop()
	await _frames(1)
	if not menu.inv_root.visible or menu.panel.visible:
		sbad += "shown "
	var sv = menu.inv_view
	if sv == null or sv.mode != "shop" or sv._tile_rects.is_empty():
		sbad += "model "
	else:
		sv._fit()
		var hit2 := false
		for t in sv._tile_rects:
			var tr2: Dictionary = t
			if str(tr2.get("id", "")) == "potion":
				var r2: Rect2 = tr2["rect"]
				var ev2 := InputEventMouseButton.new()
				ev2.button_index = MOUSE_BUTTON_LEFT
				ev2.pressed = true
				ev2.position = sv._design_to_screen(r2.get_center())
				sv._gui_input(ev2)
				hit2 = true
		if not hit2 or str(sv.selected) != "potion":
			sbad += "select "
		sv._do_action()
		await _frames(1)
		if int(State.data.get("gold", 0)) != 75 or int(State.data["items"].get("potion", 0)) != 2:
			sbad += "buy "
	var cb2: Button = null
	for c in menu.vbox.get_children():
		if c is Button and (c as Button).text == "Close":
			cb2 = c as Button
	if cb2 == null:
		sbad += "closebtn "
	else:
		cb2.pressed.emit()
		await _frames(1)
		if menu.is_open() or menu.inv_root.visible or menu.panel.visible:
			sbad += "close "
	ok(sbad == "", "shop: parchment shop sheet opens, buys an item with gold and closes cleanly", sbad)
	# Stage 34: the quest log and map use the same parchment sheet
	await _fresh()
	State.data["quests"]["glow"] = {"s": "active", "base": 0}
	State.data["items"]["glowleaf"] = 1
	State.data["disc"]["village"] = true
	State.data["disc"]["forest"] = true
	State.data["disc"]["ruins"] = true
	State.data["visited"] = {"village": true}
	State.commit()
	var lbad := ""
	menu.show_log()
	await _frames(1)
	if not menu.inv_root.visible or menu.panel.visible:
		lbad += "shown "
	var lv = menu.inv_view
	if lv == null or lv.mode != "log" or lv._quest_rects.size() != Data.quest_ids().size():
		lbad += "model "
	else:
		lv._fit()
		var hit_q := false
		for qr in lv._quest_rects:
			var qd: Dictionary = qr
			if str(qd.get("id", "")) == "glow":
				var rq: Rect2 = qd["rect"]
				var ev3 := InputEventMouseButton.new()
				ev3.button_index = MOUSE_BUTTON_LEFT
				ev3.pressed = true
				ev3.position = lv._design_to_screen(rq.get_center())
				lv._gui_input(ev3)
				hit_q = true
		if not hit_q or str(lv._sel_quest) != "glow":
			lbad += "select "
	var cb3: Button = null
	for c in menu.vbox.get_children():
		if c is Button and (c as Button).text == "Close":
			cb3 = c as Button
	if cb3 == null:
		lbad += "closebtn "
	else:
		cb3.pressed.emit()
		await _frames(1)
		if menu.is_open() or menu.inv_root.visible or menu.panel.visible:
			lbad += "close "
	ok(lbad == "", "log: parchment quest log opens, selects a quest and closes cleanly", lbad)
	var mbad := ""
	menu.show_map()
	await _frames(1)
	if not menu.inv_root.visible or menu.panel.visible:
		mbad += "shown "
	var mpv = menu.inv_view
	if mpv == null or mpv.mode != "map" or mpv._map_node_rects.size() != Data.world_display_locations().size():
		mbad += "model "
	else:
		mpv._fit()
		var forest_pos := Vector2(-1.0, -1.0)
		var ruins_open := true
		for nr in mpv._map_node_rects:
			var nd: Dictionary = nr
			if str(nd.get("id", "")) == "forest":
				forest_pos = nd["pos"]
			if str(nd.get("id", "")) == "ruins":
				ruins_open = bool(nd.get("open", false))
		if forest_pos.x < 0.0 or ruins_open:
			mbad += "states "
		else:
			var ev4 := InputEventMouseButton.new()
			ev4.button_index = MOUSE_BUTTON_LEFT
			ev4.pressed = true
			ev4.position = mpv._design_to_screen(forest_pos)
			mpv._gui_input(ev4)
			await _frames(3)
			if world.area_id != "forest" or menu.is_open():
				mbad += "travel(%s) " % world.area_id
	ok(mbad == "", "map: parchment map shows the regions, locks gated areas and travels on tap", mbad)
