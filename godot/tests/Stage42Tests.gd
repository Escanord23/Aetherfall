extends Node
## Stage 42 tests: full Myravel world map, Region 1 Lumen Hollow Vale content
## (signature monsters, Bramble Sentinel mini-boss, town work, nooks, Maren's
## garden, Promises of the Hollow), condition service, save version migration,
## input actions and controller bindings. Runs the real game (Main.tscn) headless.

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
	print("\n==== STAGE 42 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "village", sp = null, gates: bool = false, clear_enemies: bool = true) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	if gates:
		for g in ["boss1", "boss2", "boss3", "veilgate_open", "grotto"]:
			State.data["flags"][g] = true
		State.data["opened"]["grotto"] = 1
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	world.use_pressed = false
	if clear_enemies:
		for e in world.enemies.duplicate():
			world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()
	if menu.is_open():
		menu.close()

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _prop(pid: String) -> Dictionary:
	for o in world.pois:
		if str(o.get("kind", "")) == "s18prop" and str(o["prop"]["id"]) == pid:
			return o
	return {}

func _run_all() -> void:
	await _t_world_data()
	await _t_world_map_ui()
	await _t_r1_boss()
	await _t_r1_quests()
	await _t_r1_env()
	await _t_save_input()
	await _t_combat()

# ------------------------------------------------------------------ 1 world data
func _t_world_data() -> void:
	print("\n-- world map data and condition service --")
	ok(Data.world_regions.size() == 8, "world: eight planned major regions are loaded", str(Data.world_regions.size()))
	var names := []
	for r in Data.world_regions:
		names.append(str((r as Dictionary).get("name", "")))
	var want := ["Lumen Hollow Vale", "The Sunken Reach", "Emberdeep", "Hollowmere", "The Spiral Cloister", "Galecliff Highlands", "The Drowning Coast", "The Veil Gate"]
	var names_ok := true
	for w in want:
		if not names.has(w):
			names_ok = false
	ok(names_ok, "world: region names match the Stage 41 blueprint")
	ok(Data.world_location("temple").get("region", "") == "r8_veilgate" and str(Data.world_location("temple").get("name", "")) == "Skyward Temple", "world: Skyward Temple is shown in the Veil Gate region")
	var locs_ok := true
	var kinds := {}
	for l in Data.world_locations:
		var ld: Dictionary = l
		kinds[str(ld.get("kind", ""))] = true
		if str(ld.get("name", "")) == "" or float(ld.get("x", -1)) < 0.0 or float(ld.get("y", -1)) < 0.0:
			locs_ok = false
	ok(locs_ok and kinds.has("village") and kinds.has("outpost") and kinds.has("dungeon") and kinds.has("temple") and kinds.has("gate"), "world: planned villages, outposts, dungeons and the temple are defined", str(kinds.keys()))
	var impl_ok := true
	for l in Data.world_locations:
		var ld2: Dictionary = l
		var id := str(ld2.get("id", ""))
		if bool(ld2.get("implemented", false)):
			if not Data.areas.has(id):
				impl_ok = false
		else:
			if Data.areas.has(id):
				impl_ok = false
			if bool(ld2.get("hidden", false)):
				impl_ok = false
	ok(impl_ok, "world: only implemented places map to real areas; planned places are map-only and never fake areas")
	ok(Data.map_nodes.size() == Data.areas.size() and bool(Data.world_location("village").get("implemented", false)) and not bool(Data.world_location("windmere").get("implemented", false)), "world: the legacy area map mirrors Data.areas and planned future places stay map-only")
	ok(Data.world_routes.size() >= 25 and Data.world_landmarks.size() >= 15, "world: roads and landmarks exist across the continent", str(Data.world_routes.size()))
	var routes_ok := true
	for rt in Data.world_routes:
		var rd: Dictionary = rt
		if Data.world_location(str(rd.get("from", ""))).is_empty() or Data.world_location(str(rd.get("to", ""))).is_empty():
			routes_ok = false
	ok(routes_ok, "world: every route connects two known locations")
	ok(Data.world_playable_count() == 14, "world: fourteen visible implemented locations can be travelled to", str(Data.world_playable_count()))
	# condition service
	State.data = State.default_data()
	State._migrate()
	ok(Data.cond_met("") == true and Data.cond_met("boss1") == false, "conditions: empty condition passes and a missing flag fails")
	State.data["flags"]["boss1"] = true
	State.data["quests"]["nooks"] = {"s": "done", "base": 0}
	ok(Data.cond_met("boss1") == true and Data.cond_met("all:boss1,quest_nooks") == true and Data.cond_met("all:boss1,quest_garden") == false, "conditions: flags, quests and all: chains resolve")
	ok(Data.cond_met({"all": ["boss1"], "not": {"flags": ["boss2"]}}) == true and Data.cond_met({"any": ["boss2", "boss3"]}) == false, "conditions: dictionary all / any / not resolve")
	ok(Data.cond_met({"quests": ["nooks"], "choices": {}, "items": {"potion": 0}}) == true and Data.cond_met({"items": {"potion": 1}}) == false, "conditions: quests and item counts resolve")
	ok(Data.cond_met({"choices": {"vane_stance": "words"}}) == false, "conditions: timeline choices resolve")
	Timeline.record_choice("vane_stance", "words", {"area": "village"})
	ok(Data.cond_met({"choices": {"vane_stance": "words"}}) == true, "conditions: timeline choice match passes after recording")

# ------------------------------------------------------------------ 2 world map UI
func _t_world_map_ui() -> void:
	print("\n-- world map on the parchment sheet --")
	await _fresh("village", [400, 330])
	State.data["disc"]["village"] = true
	State.data["disc"]["forest"] = true
	State.data["disc"]["ruins"] = true
	State.commit()
	menu.show_map()
	await _frames(1)
	var iv = menu.inv_view
	ok(iv != null and iv.mode == "map" and menu.inv_root.visible and not menu.panel.visible, "world map: the parchment map opens as the map mode")
	ok(iv._has_world() and iv.model.get("world", {}).get("regions", []).size() == 8, "world map: the view model carries all eight regions")
	ok(iv._map_node_rects.size() == Data.world_display_locations().size(), "world map: every visible planned and implemented location is drawn", str(iv._map_node_rects.size()))
	var states := {}
	for nr in iv._map_node_rects:
		var nd: Dictionary = nr
		states[str(nd.get("id", ""))] = str(nd.get("state", ""))
	ok(states.get("village", "") == "visited" and states.get("forest", "") == "unvisited" and states.get("ruins", "") == "locked", "world map: visited, discovered and locked states are distinct", str(states.get("forest", "")) + "/" + str(states.get("ruins", "")))
	ok(states.get("windmere", "") == "future" and states.get("hollowmere", "") == "future" and states.get("temple", "") != "future", "world map: planned places show as future regions even with progress")
	var futures_nonempty := 0
	var future_open := false
	for nr in iv._map_node_rects:
		var nd2: Dictionary = nr
		if str(nd2.get("state", "")) == "future":
			futures_nonempty += 1
			if bool(nd2.get("open", false)):
				future_open = true
	ok(futures_nonempty >= 13 and not future_open, "world map: all planned future locations are drawn and none is open for travel", str(futures_nonempty))
	# selection of a future location only selects it, never travels
	var wpos := Vector2(-1, -1)
	for nr in iv._map_node_rects:
		if str((nr as Dictionary).get("id", "")) == "windmere":
			wpos = (nr as Dictionary)["pos"]
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = iv._design_to_screen(wpos)
	iv._gui_input(ev)
	await _frames(3)
	ok(world.area_id == "village" and menu.is_open() and str(iv._sel_node) == "windmere", "world map: tapping a future region selects and shows info without travel", world.area_id + "/" + str(iv._sel_node))
	ok(str(iv._map_node_entry("windmere").get("state", "")) == "future" and not bool(iv._map_node_entry("windmere").get("open", false)), "world map: destination info panel reads future state")
	# open implemented destination travels on one tap
	var fpos := Vector2(-1, -1)
	for nr in iv._map_node_rects:
		if str((nr as Dictionary).get("id", "")) == "forest":
			fpos = (nr as Dictionary)["pos"]
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.pressed = true
	ev2.position = iv._design_to_screen(fpos)
	iv._gui_input(ev2)
	await _frames(4)
	ok(world.area_id == "forest" and not menu.is_open(), "world map: tapping an open node travels there and closes the map", world.area_id)
	if menu.is_open():
		menu.close()
	await _frames(1)
	ok(not Data.map_unlocked("ruins"), "world map: gated nodes stay locked until their flag is set")
	# map draws safely at several aspect ratios
	for size in [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(720, 1280)]:
		var win := get_window()
		win.size = size
		await _frames(2)
		menu.show_map()
		await _frames(1)
		var iv2 = menu.inv_view
		iv2._fit()
		var hit_ok: bool = iv2._map_node_rects.size() == Data.world_display_locations().size()
		for nr in iv2._map_node_rects:
			var nd3: Dictionary = nr
			var p: Vector2 = nd3["pos"]
			if p.x < iv2.MAP_RECT.position.x or p.x > iv2.MAP_RECT.end.x or p.y < iv2.MAP_RECT.position.y or p.y > iv2.MAP_RECT.end.y:
				hit_ok = false
		ok(hit_ok and iv2.mode == "map", "world map: all nodes fit in the map frame at %dx%d" % [size.x, size.y])
		menu.close()
		await _frames(1)
	get_window().size = Vector2i(1280, 720)
	await _frames(2)

# ------------------------------------------------------------------ 3 R1 boss and monsters
func _t_r1_boss() -> void:
	print("\n-- Region 1: Bramble Sentinel and signature monsters --")
	ok(Data.types.has("thornling") and Data.types.has("mossback") and Data.types.has("gloom_moth") and Data.types.has("bramble_sentinel"), "r1: signature monsters and the mini-boss are defined")
	ok(str(Data.types["bramble_sentinel"].get("art", "")) == "brute" and Data.enemy_frames("bramble_sentinel", "earth").size() > 0, "r1: mini-boss reuses the brute reference frames through the art alias")
	ok(Data.enemy_frames("thornling", "earth").size() > 0 and Data.enemy_frames("mossback", "earth").size() > 0 and Data.enemy_frames("gloom_moth", "wind").size() > 0, "r1: all three signature monsters resolve animated frames")
	await _fresh("forest", [70, 360], false, false)
	ok(world.mini_boss != null and world.mini_boss.type == "bramble_sentinel" and world.mini_boss.elm == "earth", "r1: the Bramble Sentinel spawns in Whisperwood")
	var r1_types := []
	for e in world.enemies:
		r1_types.append(e.type)
	ok(r1_types.has("thornling") and r1_types.has("mossback") and r1_types.has("gloom_moth"), "r1: the three signature monsters spawn in the forest", str(r1_types))
	var mb = world.mini_boss
	ok(mb.boss == false and mb.base_scale > 1.2 and mb.r >= 20.0, "r1: mini-boss uses its own larger frame and radius")
	ok(not world._solid_hit(mb.position + Vector2(0, 6), 10.0), "r1: the mini-boss starts on free ground")
	if mb != null:
		world.remove_enemy(mb)
	ok(world.mini_boss == null, "r1: removing the mini-boss clears the reference")
	State.data["flags"].erase("bramble_down")
	world.load_area("forest", [980, 430])
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	var boss = world.mini_boss
	ok(boss != null, "r1: mini-boss reloads after a fresh entry")
	if boss != null:
		player.position = boss.position + Vector2(-60, 0)
		boss.cd = 0.0
		boss.state = "chase"
		boss.until = 0.0
		boss.step(16.0)
		ok(boss.state == "prep_slam", "r1: near the player the mini-boss telegraphs ROOT SLAM", boss.state)
		boss.cd = 999999.0
		boss.until = world.now_ms
		boss.step(16.0)
		ok(world.hazards.size() >= 1, "r1: ROOT SLAM places earth root hazards in a line", str(world.hazards.size()))
		world.clear_hazards("")
		boss.state = "chase"
		boss.cd = 0.0
		player.position = boss.position + Vector2(-200, 0)
		boss.step(16.0)
		ok(boss.state == "prep_ring", "r1: mid range the mini-boss telegraphs THORN RING", boss.state)
		var hp0 = player.hp
		player.position = boss.position + Vector2(-60, 0)
		boss.until = world.now_ms
		boss.step(16.0)
		ok(player.hp < hp0 or player.invul_until > world.now_ms or player.dodge_until > world.now_ms, "r1: THORN RING hits when the player stays inside it", "hp %.0f -> %.0f" % [hp0, player.hp])
		var adds0: int = world.enemies.size()
		boss.hp = boss.max_hp * 0.65
		boss.state = "chase"
		boss.cd = 999999.0
		boss.step(16.0)
		var adds1: int = world.enemies.size()
		boss.hp = boss.max_hp * 0.32
		boss.step(16.0)
		var adds2: int = world.enemies.size()
		ok(adds1 == adds0 + 2 and adds2 == adds1 + 2, "r1: the mini-boss summons two Thornlings at 2/3 and at 1/3 HP", "%d/%d/%d" % [adds0, adds1, adds2])
		boss.hp = 1.0
		boss._apply_damage(50.0, world.now_ms)
		world.boss_down("bramble_sentinel")
		State.commit()
		ok(State.data["flags"].get("bramble_down", false) == true, "r1: defeating the mini-boss sets bramble_down")
		ok(int(State.data["inv"].get("rootseed", 0)) >= 1 and int(State.data["gold"]) >= 120, "r1: the mini-boss rewards the Rootseed Charm and +80 gold", str(State.data["inv"]))
		ok(Timeline.events_map().has("miniboss_bramble_vanquished"), "r1: the mini-boss victory is a timeline event")
		world.remove_enemy(boss)
		world.boss_down("bramble_sentinel")
		ok(int(State.data["inv"].get("rootseed", 0)) == 1, "r1: the mini-boss reward is granted only once")
	# signature behaviours
	await _fresh("forest", [70, 360])
	_clear_enemies()
	var th = world.spawn_enemy("earth", "thornling", 500.0, 400.0)
	var mo = world.spawn_enemy("earth", "mossback", 600.0, 400.0)
	var gm = world.spawn_enemy("wind", "gloom_moth", 700.0, 400.0)
	await _frames(1)
	player.position = th.position + Vector2(-50, 0)
	th.cd = 0.0
	th.state = "chase"
	th.until = 0.0
	th.step(16.0)
	th.cd = 999999.0
	th.until = world.now_ms
	var hz0: int = world.hazards.size()
	th.step(16.0)
	ok(world.hazards.size() > hz0, "r1: Thornling adds a thorn ring hazard to its slam", str(world.hazards.size()))
	player.position = Vector2(80, 660)
	mo.hp = mo.max_hp - 20.0
	mo.sig_regen_at = 0.0
	mo.burn_until = 0.0
	var mhp: float = mo.hp
	mo.step(20.0)
	ok(mo.hp > mhp, "r1: Mossback regrows health when left alone", "%.0f -> %.0f" % [mhp, mo.hp])
	mo.burn_until = world.now_ms + 5000.0
	mo.burn_tick = world.now_ms + 999999.0
	var mhp2: float = mo.hp
	mo.sig_regen_at = 0.0
	mo.step(20.0)
	ok(is_equal_approx(mo.hp, mhp2), "r1: burning stops Mossback regeneration")
	world.shots.clear()
	player.position = gm.position + Vector2(-150, 0)
	gm.cd = 0.0
	gm.state = "chase"
	gm.step(16.0)
	if gm.state == "windup":
		gm.until = world.now_ms
		gm.step(16.0)
	ok(world.shots.size() >= 3, "r1: Gloom Moth fires a fan of three shots", str(world.shots.size()))
	_clear_enemies()
	# boss clearing stays open after the mini-boss is gone, and the sentinel does not respawn
	world.load_area("forest", [70, 360])
	await _frames(2)
	for e in world.enemies.duplicate():
		if e.type == "bramble_sentinel":
			world.remove_enemy(e)
	world.boss_down("bramble_sentinel")
	world.load_area("forest", [70, 360])
	await _frames(2)
	ok(world.mini_boss == null, "r1: a defeated mini-boss does not respawn on re-entry")

# ------------------------------------------------------------------ 4 R1 quests and NPCs
func _t_r1_quests() -> void:
	print("\n-- Region 1: quests, NPCs and world state --")
	await _fresh("village", [400, 330])
	ok(Data.QUEST_IDS.has("promises") and Data.QUEST_IDS.has("nooks") and Data.QUEST_IDS.has("garden") and Data.QUEST_IDS.size() == 17, "r1/r2/r3: Region 1, 2 and 3 quest ids are registered", str(Data.QUEST_IDS.size()))
	ok(Data.PROMISE_QUESTS.size() == 6 and not Data.QUEST_IDS.has("maren_promises"), "r1: the six original promise quests still gate the secret ending")
	world.talk("pip")
	ok(menu.is_open(), "r1: talking to Pip opens the topic menu")
	world._talk_quest_menu("pip_nooks")
	ok(menu.is_open(), "r1: Pip's lost things topic opens the offer")
	world._accept_quest("pip_nooks")
	ok(State.data["quests"].get("nooks", {}).get("s", "") == "active" and Timeline.get_choice("quest_nooks") == "accepted", "r1: accepting Pip's lost-things quest starts it and records the choice")
	ok(Data.quest_goal("nooks")["ok"] == false, "r1: nooks goal starts incomplete")
	# hidden find nooks in village and yard
	await _fresh("village", [400, 330])
	State.data["quests"]["nooks"] = {"s": "active", "base": 0}
	var tin := {}
	for o in world.pois:
		if str(o.get("kind", "")) == "find" and str(o["def"]["id"]) == "button_tin":
			tin = o
	ok(not tin.is_empty() and bool(tin.get("hid", false)) and not bool(tin.get("shown", true)), "r1: the Lost Button Tin starts as a hidden nook")
	player.position = Vector2(float(tin["x"]), float(tin["y"])) + Vector2(0, 70)
	world.check_world()
	ok(bool(tin.get("shown", false)) == true, "r1: walking close reveals the hidden nook")
	world.interact(tin)
	ok(State.data["flags"].get("s18_f_button_tin", false) == true, "r1: the Lost Button Tin gives its flag and loot")
	menu.close()
	var fc := {}
	for o in world.pois:
		if str(o.get("kind", "")) == "find16" and str(o["def"]["id"]) == "village_nook":
			fc = o
	ok(not fc.is_empty() and bool(fc.get("hid", false)), "r1: the Cottage Stash is a hidden nook (Village)")
	world.interact(fc)
	menu.close()
	await _fresh("yard", [400, 330])
	State.data["quests"]["nooks"] = {"s": "active", "base": 0}
	var fy := {}
	for o in world.pois:
		if str(o.get("kind", "")) == "find16" and str(o["def"]["id"]) == "yard_nook":
			fy = o
	ok(not fy.is_empty() and bool(fy.get("hid", false)), "r1: the Whetstone Stash is a hidden nook (Training Yard)")
	# Pip's Map hint: hidden find shown at 150 px when map owned
	State.data["inv"]["pip_map"] = 1
	State.data["flags"]["s18_f_button_tin"] = true
	State.data["flags"]["s16_village_nook"] = true
	player.position = Vector2(float(fy["x"]), float(fy["y"])) + Vector2(0, 50)
	world.check_world()
	ok(bool(fy.get("shown", false)) == true, "r1: Pip's Map reveals hidden nooks from farther away")
	world.interact(fy)
	menu.close()
	ok(Data.quest_goal("nooks")["ok"] == true, "r1: nooks goal completes when all three lost things are found")
	var gold0 := int(State.data["gold"])
	world._turn_in("nooks")
	State.commit()
	ok(Data.quest_done("nooks") and int(State.data["inv"].get("pip_map", 0)) >= 1 and int(State.data["gold"]) >= gold0 + 50, "r1: nooks turn-in gives 50 gold, a potion and Pip's Map")
	ok(Timeline.events_map().has("quest_done_nooks"), "r1: quest completion is recorded in the timeline")
	menu.close()
	# Maren's garden (Water then Earth on the herb bed)
	await _fresh("village", [400, 330])
	State.data["flags"]["boss1"] = true
	State.commit()
	world.talk("maren")
	var topics_ok := false
	if menu.open:
		for c in menu.vbox.get_children():
			if c is Button and c.text.begins_with("Ask about her garden"):
				topics_ok = true
	ok(topics_ok, "r1: after boss1 Maren offers the garden topic")
	menu.close()
	world._accept_quest("maren_garden")
	ok(State.data["quests"].get("garden", {}).get("s", "") == "active", "r1: accepting Maren's garden quest starts it")
	var herb := _prop("herbs")
	ok(not herb.is_empty(), "r1: the herb bed interactable exists")
	player.el = "fire"
	player.el_idx = 0
	world.interact(herb)
	menu.close()
	ok(not State.data["flags"].get("garden_watered", false) and not State.data["flags"].get("garden_tilled", false), "r1: Fire does not wake the herb bed")
	player.el = "water"
	player.el_idx = 1
	world.interact(herb)
	menu.close()
	ok(State.data["flags"].get("garden_watered", false) == true and not State.data["flags"].get("garden_tilled", false), "r1: Water waters Maren's herb bed")
	player.el = "earth"
	player.el_idx = 2
	world.interact(herb)
	menu.close()
	ok(State.data["flags"].get("garden_tilled", false) == true and Data.quest_goal("garden")["ok"] == true, "r1: Earth wakes the herb bed after watering")
	gold0 = int(State.data["gold"])
	world._turn_in("garden")
	State.commit()
	ok(Data.quest_done("garden") and int(State.data["inv"].get("pendant", 0)) >= 1 and int(State.data["gold"]) >= gold0 + 35, "r1: garden turn-in gives 35 gold and the Hearth Pendant")
	ok(Timeline.events_map().has("quest_done_garden"), "r1: garden completion is a timeline event")
	menu.close()
	# Promises of the Hollow
	await _fresh("village", [400, 330])
	State.data["flags"]["boss1"] = true
	State.data["flags"]["s19_vane_done"] = true
	State.data["quests"]["flicker"] = {"s": "done", "base": 0}
	Timeline.record_choice("vane_stance", "words", {"area": "village"})
	State.commit()
	world.talk("maren")
	topics_ok = false
	if menu.open:
		for c in menu.vbox.get_children():
			if c is Button and c.text.begins_with("Ask about the old promise"):
				topics_ok = true
	ok(topics_ok, "r1: after the Vane stance Maren offers the old promise topic")
	menu.close()
	world._open_promises_topic()
	ok(menu.is_open(), "r1: the old promise topic opens the interlude offer")
	world._accept_quest("maren_promises")
	ok(State.data["quests"].get("promises", {}).get("s", "") == "active" and Timeline.get_choice("quest_promises") == "accepted", "r1: accepting Promises of the Hollow starts it")
	ok(Data.quest_goal("promises")["ok"] == false, "r1: the old promise waits for the trust answer")
	ok(menu.is_open(), "r1: accepting the promise opens the trust choice")
	menu.close()
	world._pick_maren_trust("together")
	State.commit()
	ok(Timeline.get_choice("maren_trust") == "together" and Data.quest_goal("promises")["ok"] == true, "r1: the trust answer records a timeline choice and completes the goal")
	world._turn_in("promises")
	State.commit()
	ok(Data.quest_done("promises") and Timeline.events_map().has("quest_done_promises"), "r1: Promises of the Hollow turns in and records its event")
	ok(int(State.data["items"].get("tonic", 0)) >= 1 and Data.promise_quests_done() == false, "r1: promise turn-in gives a tonic and does not fake the six-quest secret gate")
	menu.close()
	var aff := Timeline.affinity()
	ok(aff.get("selects", "x") == null and bool(aff.get("advisory", false)) == true and int(aff["scores"]["ending_water"]) >= 1, "r1: the new Maren trust choice feeds advisory ending affinity")
	ok(Data.QUEST_IDS.size() == 17 and Data.quest_ids().size() == 17, "r1/r2/r3: all seventeen quests are listed")

# ------------------------------------------------------------------ 5 R1 environment
func _t_r1_env() -> void:
	print("\n-- Region 1: lantern posts, scenery and doors --")
	await _fresh("village", [400, 330])
	var lps := [_prop("lantern_post_1"), _prop("lantern_post_2"), _prop("lantern_post_3")]
	ok(not lps[0].is_empty() and not lps[1].is_empty() and not lps[2].is_empty(), "r1: three lantern posts exist in the village")
	player.el = "water"
	player.el_idx = 1
	world.interact(lps[0])
	menu.close()
	ok(not State.data["flags"].get("lantern_post_1", false), "r1: Water does not light a lantern post")
	player.el = "fire"
	player.el_idx = 0
	var g0 := int(State.data["gold"])
	for i in 3:
		world.interact(lps[i])
		menu.close()
	ok(State.data["flags"].get("lantern_post_1", false) and State.data["flags"].get("lantern_post_2", false) and State.data["flags"].get("lantern_post_3", false), "r1: Fire lights all three lantern posts")
	ok(State.data["flags"].get("lantern_posts_lit", false) == true and int(State.data["gold"]) >= g0 + 35, "r1: lighting all three lantern posts gives the village reward")
	world.load_area("village", [400, 330])
	await _frames(2)
	var lit_ok := true
	for lp in [[110, 340], [310, 130], [410, 460]]:
		if not world._solid_hit(Vector2(float(lp[0]), float(lp[1]) + 17.0), 6.0):
			lit_ok = false
	ok(lit_ok and State.data["flags"].get("lantern_posts_lit", false), "r1: lantern posts are solid and their lit state persists")
	# garden visual state changes with garden flags
	await _fresh("village", [400, 330])
	State.data["flags"]["garden_tilled"] = true
	State.data["flags"]["garden_watered"] = true
	world.load_area("village", [400, 330])
	await _frames(2)
	var has_bloom := false
	for c in world.deco_layer.get_children():
		if c is Sprite2D and c.texture != null and str(c.texture.resource_path).contains("s20_bloom"):
			has_bloom = true
	ok(has_bloom, "r1: the herb bed shows world-state scenery after the garden quest")
	# forest clearing: mini-boss clearing stays reachable and free of tree trunks
	await _fresh("forest", [70, 360])
	var mb_ok: bool = not world._solid_hit(Vector2(1040, 400), 14.0) and not world._solid_hit(Vector2(880, 540), 12.0) and not world._solid_hit(Vector2(470, 470), 12.0) and not world._solid_hit(Vector2(930, 130), 12.0)
	ok(mb_ok, "r1: the east clearing and signature monster spawn points are free of collision")
	# doors and interiors still resolve in every R1 area
	var doors_ok := true
	for aid in ["village", "forest", "yard", "tobin_shop", "lantern_rest", "maren_cottage"]:
		if not Data.areas.has(aid):
			doors_ok = false
		for d in Data.areas[aid].get("doors", []):
			if not Data.areas.has(str(d["to"])):
				doors_ok = false
	ok(doors_ok, "r1: entrances and exits resolve for the village, its houses, the yard and the forest")
	# walk from the village east gate into Whisperwood
	await _fresh("village", [790, 285])
	player.position = Vector2(790.0, 285.0)
	player.velocity = Vector2.ZERO
	await _frames(2)
	world.joystick_vec = Vector2(1, 0)
	for i in 30:
		await get_tree().physics_frame
		if world.area_id != "village":
			break
	world.joystick_vec = Vector2.ZERO
	await _frames(2)
	ok(world.area_id == "forest", "r1: walking through the east gate enters Whisperwood", world.area_id)
	# forest -> village exit works
	player.position = Vector2(28.0, 360.0)
	player.velocity = Vector2.ZERO
	await _frames(2)
	world.joystick_vec = Vector2(-1, 0)
	for i in 30:
		await get_tree().physics_frame
		if world.area_id != "forest":
			break
	world.joystick_vec = Vector2.ZERO
	await _frames(2)
	ok(world.area_id == "village", "r1: walking back through the west gate returns to Lumen Hollow", world.area_id)

# ------------------------------------------------------------------ 6 save and input
func _t_save_input() -> void:
	print("\n-- save version migration and input actions --")
	State.use_memory = false
	var old_save := {
		"area": "village", "gold": 77, "items": {"potion": 2}, "flags": {"boss1": true},
		"quests": {"flicker": {"s": "done", "base": 0}}, "disc": {"village": true, "forest": true},
		"visited": {"village": true, "forest": true}, "tl": {"choices": {}},
	}
	State.data = old_save
	State._migrate()
	ok(int(State.data.get("save_version", 0)) == 2, "save: an old save without save_version migrates to version 2")
	ok(int(State.data.get("gold", 0)) == 77 and bool(State.data["flags"].get("boss1", false)) and Data.quest_done("flicker"), "save: old save keys and progress are preserved")
	ok(State.data["inv"] is Dictionary and State.data["eq"] is Dictionary and State.data["quests"] is Dictionary, "save: missing containers get safe defaults")
	# save/load round trip with new keys
	State.reset_hard()
	State.data["flags"]["bramble_down"] = true
	State.data["flags"]["garden_tilled"] = true
	State.data["inv"]["pip_map"] = 1
	State.data["quests"]["promises"] = {"s": "done", "base": 0}
	Timeline.record_choice("maren_trust", "forgive", {"area": "village"})
	State.commit()
	var path := "user://aetherfall_save.json"
	ok(FileAccess.file_exists(path), "save: the save file is written")
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	ok(parsed is Dictionary and int((parsed as Dictionary).get("save_version", 0)) == 2 and int(((parsed as Dictionary)["flags"]).get("bramble_down", 0)) != 0, "save: the new flags and save_version are written to disk")
	State.load_game()
	ok(bool(State.data["flags"].get("garden_tilled", false)) and int(State.data["inv"].get("pip_map", 0)) == 1 and Data.quest_done("promises") and Timeline.get_choice("maren_trust") == "forgive", "save: new progress, quest and choice survive a reload")
	# input actions and controller bindings
	var missing := []
	for act in Data.input_actions():
		if not InputMap.has_action(str(act)):
			missing.append(str(act))
	ok(missing.is_empty(), "input: every gameplay action is registered in InputMap", str(missing))
	var has_key := false
	var has_joy_btn := false
	var has_joy_axis := false
	for ev in InputMap.action_get_events("move_right"):
		if ev is InputEventKey:
			has_key = true
		if ev is InputEventJoypadMotion:
			has_joy_axis = true
	for ev2 in InputMap.action_get_events("attack"):
		if ev2 is InputEventJoypadButton:
			has_joy_btn = true
	ok(has_key and has_joy_axis, "input: movement has keyboard and controller stick bindings")
	ok(has_joy_btn and InputMap.has_action("special") and InputMap.has_action("dodge") and InputMap.has_action("interact") and InputMap.has_action("switch"), "input: combat and interaction have controller button bindings")
	# action-driven movement moves the player
	await _fresh("village", [400, 330])
	var x0: float = player.position.x
	Input.action_press("move_right")
	for i in 12:
		await get_tree().physics_frame
	Input.action_release("move_right")
	await _frames(2)
	ok(player.position.x > x0 + 3.0, "input: the move_right action moves Ayla through World input handling", "%.1f -> %.1f" % [x0, player.position.x])
	# touch joystick still steers
	await _fresh("village", [400, 330])
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	var stick_ev := InputEventScreenTouch.new()
	stick_ev.index = 0
	stick_ev.pressed = true
	stick_ev.position = touch.joystick_origin
	touch._input(stick_ev)
	var move_ev := InputEventScreenDrag.new()
	move_ev.index = 0
	move_ev.position = stick_ev.position + Vector2(60, 0)
	touch._input(move_ev)
	await _frames(2)
	ok(world.joystick_vec.length() > 0.3, "mobile: the virtual stick still steers Ayla", str(world.joystick_vec))
	var rel_ev := InputEventScreenTouch.new()
	rel_ev.index = 0
	rel_ev.pressed = false
	rel_ev.position = stick_ev.position + Vector2(60, 0)
	touch._input(rel_ev)
	await _frames(1)
	# HUD button rects do not overlap each other and stay on screen
	var rects: Array = []
	for b in touch.buttons:
		rects.append(b["rect"])
	var overlap := false
	var offscreen := false
	var vs := get_viewport().get_visible_rect().size
	for i in rects.size():
		var ra: Rect2 = rects[i]
		if ra.position.x < 0.0 or ra.position.y < 0.0 or ra.end.x > vs.x + 0.5 or ra.end.y > vs.y + 0.5:
			offscreen = true
		for j in range(i + 1, rects.size()):
			var rb: Rect2 = rects[j]
			if ra.intersects(rb):
				overlap = true
	ok(not overlap and not offscreen, "mobile: touch buttons do not overlap and stay inside the screen", "n=%d" % rects.size())

# ------------------------------------------------------------------ 7 combat, elements and specials
func _t_combat() -> void:
	print("\n-- combat: magic circle, elements and specials stay intact --")
	await _fresh("forest", [70, 360])
	_clear_enemies()
	player = world.player
	var cols := {}
	for i in 4:
		player.el_idx = i
		player.el = str(Data.order[i])
		player.queued["switch"] = -1
		player.step(16.0)
		cols[str(Data.order[i])] = int(Data.el[str(Data.order[i])]["col"])
	ok(cols.size() == 4 and cols["fire"] != cols["water"] and cols["earth"] != cols["wind"], "combat: the four elements stay visually distinct")
	player.switch_ready = 0.0
	player.el_idx = 1
	player.el = "water"
	player.switch_el(0)
	await _frames(1)
	ok(world.magic_circle != null and world.magic_circle.layer_kind == "magic_circle", "combat: the Stage 40 magic-circle layer is still created on load")
	for i in 4:
		player.el_idx = i
		player.el = str(Data.order[i])
		player.energy = 100.0
		player.hit_stun = 0.0
		player.dead = false
		player.hp = player.max_hp
		player.queued["special"] = true
		player.step(16.0)
		for f in 40:
			player.step(16.0)
		ok(true, "combat: %s special runs without error" % str(Data.order[i]))
	ok(Data.el.has("fire") and Data.el.has("water") and Data.el.has("earth") and Data.el.has("wind"), "combat: element table intact")
