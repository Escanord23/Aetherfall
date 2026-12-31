extends Node
## Stage 24 automated tests: world connectivity, enterable buildings and the
## world map. Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/Stage24Tests.tscn
## Exit code 0 = all checks passed, 1 = failures. Excluded from APK exports.

var main = null
var world = null
var hud = null
var menu = null
var touch = null
var player = null
var passed := 0
var failed := 0
var fails: Array = []

const INTERIORS := ["tobin_shop", "lantern_rest", "maren_cottage"]
# flags that open gated doors (a test may grant them to walk every route)
const ALL_GATES := ["boss1", "boss2", "boss3", "veilgate_open", "grotto", "emberfall_cleared"]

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
	print("\n==== STAGE 24 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "village", sp = null, gates: bool = false) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	if gates:
		for g in ALL_GATES:
			State.data["flags"][g] = true
		# Stage 43: Region 2 door gates (pearls quest and the Drowned Bell flag)
		State.data["flags"]["tide_heart"] = true
		State.data["quests"]["pearls"] = {"s": "done", "base": 0}
		# Stage 46: Emberdeep door gates (forge lit, Slag Warden down)
		State.data["quests"]["embers"] = {"s": "done", "base": 0}
	State.commit()
	world.joystick_vec = Vector2.ZERO
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.use_pressed = false

func _menu_button(prefix: String) -> Button:
	for c in menu.vbox.get_children():
		if c is Button and c.text.begins_with(prefix):
			return c
	return null

func _press(prefix: String) -> bool:
	var b := _menu_button(prefix)
	if b == null:
		return false
	b.pressed.emit()
	return true

func _labels_text() -> String:
	var texts: Array = []
	_gather_menu_labels(menu.vbox, texts)
	return "\n".join(texts) + "\n"

func _gather_menu_labels(n: Node, texts: Array) -> void:
	for c in n.get_children():
		if c is Label:
			texts.append(c.text)
		if c.get_child_count() > 0:
			_gather_menu_labels(c, texts)

func _find_poi(kind: String, extra_key: String = "", extra_val: String = "") -> Dictionary:
	for o in world.pois:
		if o.get("kind", "") == kind:
			if extra_key == "" or str(o.get(extra_key, "")) == extra_val:
				return o
	return {}

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _run_all() -> void:
	await _t_data()
	await _t_village_doors()
	await _t_every_door_both_ways()
	await _t_spawn_safety()
	await _t_interiors()
	await _t_inn_and_journal()
	await _t_map()
	await _t_save_load()

# ------------------------------------------------------------------ 1 data
func _t_data() -> void:
	print("\n-- world data --")
	ok(Data.areas.size() >= 8, "world: Lumen Hollow, Whisperwood, Sunken Ruins, Cinder Caverns, Training Yard and the three Hollow interiors exist", str(Data.areas.size()))
	var bad := ""
	for aid in Data.areas.keys():
		var a: Dictionary = Data.areas[aid]
		if not (a.get("spawn", []) is Array and a["spawn"].size() == 2):
			bad += aid + ":spawn "
		if not Data.map_nodes.any(func(n): return str(n[0]) == aid):
			bad += aid + ":mapnode "
		for d in a.get("doors", []):
			if not Data.areas.has(str(d["to"])):
				bad += aid + ":door->" + str(d["to"]) + " "
			if not Data.map_nodes.any(func(n): return str(n[0]) == str(d["to"])):
				bad += aid + ":door-mapnode " + str(d["to"]) + " "
		if a.has("grass") and Data.tex(str(a["grass"])) == null:
			bad += aid + ":floor-tex "
		if a.has("wall_tex") and Data.tex(str(a["wall_tex"])) == null:
			bad += aid + ":wall-tex "
	ok(bad == "", "world: every area has a spawn, map node, floor art and doors that resolve", bad)
	var ids := []
	for n in Data.map_nodes:
		ids.append(str(n[0]))
	var links_ok := true
	for l in Data.map_links:
		if int(l[0]) < 0 or int(l[1]) < 0 or int(l[0]) >= Data.map_nodes.size() or int(l[1]) >= Data.map_nodes.size():
			links_ok = false
	ok(links_ok and ids.size() == Data.areas.size(), "map: one node per area and every link index is valid", str(ids.size()))

# ------------------------------------------------------------------ 2 village doors
func _t_village_doors() -> void:
	print("\n-- Lumen Hollow buildings --")
	await _fresh("village")
	var v: Dictionary = Data.areas["village"]
	var found := {}
	for d in v.get("doors", []):
		found[str(d["to"])] = d
	var okd := true
	for id in INTERIORS:
		if not found.has(id):
			okd = false
		elif found[id].has("door_tex"):
			# a second door sprite over the baked house door made houses look like they had two doors
			okd = false
		else:
			# the trigger sits centred on the house front, just in front of the baked door
			var d0: Dictionary = found[id]
			var on_front := false
			for h in v.get("houses", []):
				if abs(float(d0["x"]) - float(h[0])) <= 2.0 and float(d0["y"]) >= float(h[1]) + 30.0 and float(d0["y"]) <= float(h[1]) + 48.0:
					on_front = true
			if not on_front:
				okd = false
	ok(okd, "village: Tobin's shop, the Lantern Rest and Maren's cottage each use the single baked door on their house front")
	var all_doors := true
	for d in v.get("doors", []):
		if not Data.areas.has(str(d["to"])):
			all_doors = false
	ok(all_doors and v["doors"].size() == 5, "village: two road gates and three house doors lead to real areas", str(v["doors"].size()))
	# no extra door sprite is drawn over the house fronts (that was the second, larger door)
	var markers := 0
	for c in world.ents.get_children():
		if c is Sprite2D and c.texture == Data.tex("door_wood"):
			markers += 1
	ok(markers == 0, "village: no second wooden door sprite is drawn over the three house fronts", str(markers))
	# each house door can be used with the USE action and by walking
	var door_pois := 0
	for o in world.pois:
		if o.get("kind", "") == "door":
			door_pois += 1
	ok(door_pois == 3, "village: each house entrance has an interactable door prompt", str(door_pois))
	# each interior door sits on its house front, near the house
	var near_ok := true
	for id in INTERIORS:
		var d2: Dictionary = found.get(id, {})
		var best := 9999.0
		for h in v.get("houses", []):
			var dd: float = Vector2(float(d2.get("x", -999)), float(d2.get("y", -999))).distance_to(Vector2(float(h[0]), float(h[1])))
			best = min(best, dd)
		if best > 46.0:
			near_ok = false
	ok(near_ok, "village: each house door is within 46 px of its house")

# ------------------------------------------------------------------ 3 every door, both ways
func _t_every_door_both_ways() -> void:
	print("\n-- every door, both ways --")
	var total := 0
	var travel_fail := ""
	var return_fail := ""
	for aid in Data.areas.keys():
		var a: Dictionary = Data.areas[aid]
		for d in a.get("doors", []):
			total += 1
			await _fresh(str(aid), [float(a["spawn"][0]), float(a["spawn"][1])], true)
			_clear_enemies()
			player.invul_until = world.now_ms + 60000.0
			if world._is_interior_exit(d):
				player.position = Vector2(float(d["x"]), world._interior_exit_y() + 6.0)
			else:
				player.position = Vector2(float(d["x"]), float(d["y"]))
			await _frames(2)
			var to := str(d["to"])
			if world.area_id != to:
				travel_fail += "%s->%s " % [aid, to]
				continue
			player = world.player
			_clear_enemies()
			var sp := Vector2(float(d["sp"][0]), float(d["sp"][1]))
			if player.position.distance_to(sp) > 2.0:
				travel_fail += "%s->%s:sp " % [aid, to]
			# walk straight back: find the target door that returns to the source
			var back := {}
			for td in Data.areas[to].get("doors", []):
				if str(td["to"]) == str(aid) and (back.is_empty() or Vector2(float(td["x"]), float(td["y"])).distance_to(sp) < Vector2(float(back["x"]), float(back["y"])).distance_to(sp)):
					back = td
			if back.is_empty():
				return_fail += "%s<-%s:missing " % [aid, to]
				continue
			player.invul_until = world.now_ms + 60000.0
			if world._is_interior_exit(back):
				player.position = Vector2(float(back["x"]), world._interior_exit_y() + 6.0)
			else:
				player.position = Vector2(float(back["x"]), float(back["y"]))
			await _frames(2)
			if world.area_id != str(aid):
				return_fail += "%s<-%s " % [aid, to]
			elif world.player.position.distance_to(Vector2(float(back["sp"][0]), float(back["sp"][1]))) > 2.0:
				return_fail += "%s<-%s:sp " % [aid, to]
	ok(travel_fail == "", "doors: all %d doors load their target area at the listed spawn point" % total, travel_fail)
	ok(return_fail == "", "doors: every door has a working way back that lands at the right spawn", return_fail)

# ------------------------------------------------------------------ 4 spawn safety
func _t_spawn_safety() -> void:
	print("\n-- spawn and boundary safety --")
	var bad := ""
	for aid in Data.areas.keys():
		var a: Dictionary = Data.areas[aid]
		# the area spawn
		var pts: Array = [[a["spawn"], aid]]
		# every door's entry point belongs to the target area
		for dd in a.get("doors", []):
			pts.append([dd["sp"], str(dd["to"])])
			if float(dd["x"]) < 0.0 or float(dd["y"]) < 0.0 or float(dd["x"]) > float(a["size"][0]) or float(dd["y"]) > float(a["size"][1]):
				bad += "%s door->%s outside area " % [aid, dd["to"]]
		for pair in pts:
			var sp = pair[0]
			var where: String = str(pair[1])
			var ta: Dictionary = Data.areas[where]
			var w: float = float(ta["size"][0])
			var h: float = float(ta["size"][1])
			if float(sp[0]) < 8.0 or float(sp[0]) > w - 8.0 or float(sp[1]) < 10.0 or float(sp[1]) > h - 6.0:
				bad += "%s(%s,%s) " % [where, sp[0], sp[1]]
			for td in ta.get("doors", []):
				if abs(float(sp[0]) - float(td["x"])) < float(td["w"]) * 0.5 and abs(float(sp[1]) - float(td["y"])) < float(td["h"]) * 0.5:
					bad += "%s inside door->%s " % [where, td["to"]]
	ok(bad == "", "spawns: every spawn and entry point is inside its area and never inside a door", bad)
	# the player can walk away from every spawn (not trapped in a wall or prop)
	var stuck := ""
	for aid in Data.areas.keys():
		for d in Data.areas[aid].get("doors", []):
			await _fresh(str(aid), [float(d["x"]), float(d["y"])], true)
			await _fresh(str(d["to"]), [float(d["sp"][0]), float(d["sp"][1])], true)
			_clear_enemies()
			player.invul_until = world.now_ms + 60000.0
			var p0: Vector2 = player.position
			var moved := 0.0
			for dir in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
				world.joystick_vec = dir
				await _frames(5)
				if world.area_id != str(d["to"]):
					break
				moved = max(moved, player.position.distance_to(p0))
			world.joystick_vec = Vector2.ZERO
			if moved < 6.0 and world.area_id == str(d["to"]):
				stuck += "%s@%s " % [d["to"], str(d["sp"])]
	ok(stuck == "", "spawns: Ayla can walk in at least one direction after every arrival", stuck)
	# interior walls stop the player
	await _fresh("tobin_shop")
	world.joystick_vec = Vector2(0, -1)
	var wall_y: float = world.play_bounds.position.y
	player.position = Vector2(320, wall_y + 90.0)
	await _frames(60)
	world.joystick_vec = Vector2.ZERO
	ok(player.position.y >= wall_y + 27.0 and player.position.y <= wall_y + 34.0, "interiors: the top wall stops Ayla from leaving the room", str(player.position.y))

# ------------------------------------------------------------------ 5 interiors
func _t_interiors() -> void:
	print("\n-- enterable buildings --")
	# enter Tobin's shop through the village door
	await _fresh("village")
	var d := {}
	for dd in Data.areas["village"]["doors"]:
		if str(dd["to"]) == "tobin_shop":
			d = dd
	_clear_enemies()
	player.position = Vector2(float(d["x"]), float(d["y"]))
	await _frames(2)
	ok(world.area_id == "tobin_shop", "shop: walking onto Tobin's house door enters the trading post", world.area_id)
	player = world.player
	ok(world.area["name"] == "Tobin's Trading Post", "shop: the interior has its own name")
	ok(world.enemies.is_empty() and world.ambient_layer.get_child_count() > 0, "shop: the interior is calm and has interior ambience")
	var has_shop := false
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "shop":
			has_shop = true
	ok(has_shop, "shop: a counter interaction is present")
	# buy a potion inside the shop
	State.data["gold"] = 100
	State.commit()
	var sp := {}
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "shop":
			sp = o
	world.interact(sp)
	ok(menu.is_open() and _labels_text().contains("Tobin's Wares"), "shop: the counter opens Tobin's wares screen", _labels_text().substr(0, 60))
	var bought := false
	for c in menu.vbox.get_children():
		if c is Button and c.text.contains("Potion"):
			c.pressed.emit()
			bought = true
			break
	ok(bought and int(State.data["items"].get("potion", 0)) == 1 and int(State.data["gold"]) < 100, "shop: buying a potion costs gold and adds the item", "gold %d potions %d" % [int(State.data["gold"]), int(State.data["items"].get("potion", 0))])
	menu.close()
	# hidden stash in the shop
	var chest := {}
	for o in world.pois:
		if o.get("kind", "") == "chest2" and str(o["c"].get("id", "")) == "ts1":
			chest = o
	ok(not chest.is_empty(), "shop: the hidden shop stash exists")
	player.position = Vector2(540, 304)
	await _frames(3)
	player.position = Vector2(590, 304)
	await _frames(3)
	ok(chest.get("shown", false), "shop: the hidden stash glimmers when Ayla comes close")
	chest["shown"] = true
	world.interact(chest)
	ok(bool(State.data["opened"].get("ts1", false)) and int(State.data["gold"]) > 0, "shop: opening the stash gives its reward")
	menu.close()
	await _frames(2)
	# exit back to the village
	player = world.player
	player.position = Vector2(320, world._interior_exit_y() + 6.0)
	await _frames(2)
	ok(world.area_id == "village" and world.player.position.distance_to(Vector2(620, 188)) < 3.0, "shop: the exit returns Ayla to the front of Tobin's house", world.area_id + " " + str(world.player.position))
	# cottage journal
	await _fresh("maren_cottage", null, true)
	var journal := _find_poi("sign", "title", "Maren's Journal")
	ok(not journal.is_empty(), "cottage: Maren's journal can be read")
	world.interact(journal)
	ok(menu.is_open() and _labels_text().contains("Veil Gate"), "cottage: the journal tells of the Veil Gate and the old way", _labels_text().substr(0, 60))
	menu.close()
	# Maren's lantern POI
	var lamp_ok := false
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "hearth_maren":
			lamp_ok = true
	ok(lamp_ok, "cottage: the lantern interaction is present")
	# every interior can be entered from the village and exited again by walking
	var loop_ok := true
	for id in INTERIORS:
		await _fresh("village")
		_clear_enemies()
		var dd := {}
		for x in Data.areas["village"]["doors"]:
			if str(x["to"]) == id:
				dd = x
		player.position = Vector2(float(dd["x"]), float(dd["y"]))
		await _frames(2)
		if world.area_id != id:
			loop_ok = false
			continue
		player = world.player
		player.position = Vector2(320, world._interior_exit_y() + 6.0)
		await _frames(2)
		if world.area_id != "village":
			loop_ok = false
	ok(loop_ok, "interiors: all three buildings can be entered and left by walking through their doors")

# ------------------------------------------------------------------ 6 inn and journal
func _t_inn_and_journal() -> void:
	print("\n-- Lantern Rest and journal --")
	await _fresh("lantern_rest", null, true)
	var inn := {}
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "inn":
			inn = o
	ok(not inn.is_empty(), "inn: a hearth rest interaction is present")
	# not enough gold
	State.data["gold"] = 2
	State.commit()
	world.interact(inn)
	ok(int(State.data["gold"]) == 2 and hud.toast_label.text.contains("Five gold"), "inn: without 5 gold the innkeeper explains the price", hud.toast_label.text)
	# enough gold: heal, save, pay
	State.data["gold"] = 20
	State.commit()
	player.hp = 10.0
	world.interact(inn)
	ok(int(State.data["gold"]) == 15 and player.hp == player.max_hp and int(State.data["flags"].get("inn_rests", 0)) == 1, "inn: resting costs 5 gold, heals fully and stores the rest point", "gold %d hp %.0f" % [int(State.data["gold"]), player.hp])
	ok(str(State.data.get("sa", "")) == "lantern_rest" and abs(float(State.data.get("sx", 0.0)) - 320.0) < 1.0 and abs(float(State.data.get("sy", 0.0)) - 272.0) < 1.0, "inn: the rest point is saved as the respawn position", "%s (%s,%s)" % [str(State.data.get("sa", "")), str(State.data.get("sx", "")), str(State.data.get("sy", ""))])
	# ledger sign
	var ledger := _find_poi("sign", "title", "Lantern Rest Ledger")
	ok(not ledger.is_empty(), "inn: the guest ledger can be read")
	world.interact(ledger)
	ok(menu.is_open() and _labels_text().contains("Wellkeeper"), "inn: the ledger mentions the Wellkeeper's bed by the hearth")
	menu.close()

# ------------------------------------------------------------------ 7 map
func _t_map() -> void:
	print("\n-- world map --")
	var node_ids := []
	for n in Data.map_nodes:
		node_ids.append(str(n[0]))
	var vis_ok := true
	for id in INTERIORS:
		if not Data.map_hidden(id):
			vis_ok = false
	for id in ["village", "forest", "ruins", "caves", "yard"]:
		if Data.map_hidden(id):
			vis_ok = false
	ok(vis_ok, "map: interior nodes stay off the drawn map, world areas are shown")
	# locked nodes: discovered but not unlocked cannot be travelled to
	State.data["disc"]["village"] = true
	State.data["disc"]["forest"] = true
	State.data["disc"]["ruins"] = true
	State.data["disc"]["caves"] = true
	State.data["flags"].erase("boss1")
	State.commit()
	menu.show_map()
	await _frames(1)
	var mv: Control = null
	for c in menu.vbox.get_children():
		if c.has_method("is_open_node"):
			mv = c
	ok(mv != null, "map: the map view is built in the Map screen")
	var i_ruins := node_ids.find("ruins")
	var i_forest := node_ids.find("forest")
	ok(not mv.is_open_node(i_ruins) and mv.is_open_node(i_forest), "map: the Sunken Ruins stay locked until the Gloomroot falls")
	var before: String = str(world.area_id)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = mv._node_pos(i_ruins)
	mv._gui_input(click)
	await _frames(2)
	ok(world.area_id == before, "map: clicking a locked node does not travel", world.area_id)
	menu.close()
	State.data["flags"]["boss1"] = true
	State.commit()
	ok(Data.map_unlocked("ruins") and Data.map_unlocked("caves"), "map: the ruins and caverns open after the Gloomroot falls")
	ok(Data.map_unlocked("village") and Data.map_unlocked("forest") and Data.map_unlocked("yard"), "map: the starting areas are always open")
	menu.show_map()
	await _frames(1)
	mv = null
	for c in menu.vbox.get_children():
		if c.has_method("is_open_node"):
			mv = c
	ok(mv != null and mv.is_open_node(i_ruins), "map: an unlocked, discovered node becomes selectable")
	click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = mv._node_pos(i_ruins)
	mv._gui_input(click)
	await _frames(2)
	ok(world.area_id == "ruins", "map: clicking an unlocked node travels there", world.area_id)
	# links only join drawn nodes
	var bad_links := 0
	for l in Data.map_links:
		if Data.map_hidden(node_ids[int(l[0])]) or Data.map_hidden(node_ids[int(l[1])]):
			bad_links += 1
	ok(bad_links == 3, "map: links to interiors are kept for the world graph but not drawn", str(bad_links))

# ------------------------------------------------------------------ 8 save/load
func _t_save_load() -> void:
	print("\n-- save and load after travel --")
	await _fresh("village")
	_clear_enemies()
	var d := {}
	for dd in Data.areas["village"]["doors"]:
		if str(dd["to"]) == "lantern_rest":
			d = dd
	player.position = Vector2(float(d["x"]), float(d["y"]))
	await _frames(2)
	ok(world.area_id == "lantern_rest", "save: travel to the Lantern Rest works")
	player = world.player
	var save_text := JSON.stringify(State.data)
	ok(save_text.contains("lantern_rest"), "save: the save data records the interior as the current area")
	# reload the save like a fresh boot
	var raw = JSON.parse_string(save_text)
	State.adopt(raw)
	world.load_area(str(State.data.get("sa", "village")), [float(State.data.get("sx", 210.0)), float(State.data.get("sy", 252.0))])
	await _frames(2)
	ok(world.area_id == "lantern_rest" and world.player != null and not world.player.dead, "save: loading the save returns to the same interior with Ayla alive", world.area_id)
	ok(world.pois.any(func(o): return o.get("kind", "") == "s18prop"), "save: interior interactions are rebuilt after loading")
	# data keeps the map node list stable after reload
	var rebuilt := {}
	for n in Data.map_nodes:
		rebuilt[str(n[0])] = true
	ok(rebuilt.has("lantern_rest") and rebuilt.has("tobin_shop") and rebuilt.has("maren_cottage"), "save: map nodes survive a reload")
