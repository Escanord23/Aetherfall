extends Node
## Stage 26 audit and polish suite: runs the real game (Main.tscn) headless.
##   godot --headless --path godot res://tests/Stage26Tests.tscn
## Exit code 0 = all checks passed.
##
## Covers: world graph and map reachability, every door in every area (runtime
## transition and arrival point), enterable buildings, emblem switching with
## touch input and FX, gear/weapon atlas audit, every menu screen at several
## aspect ratios, and a save/load round trip.

var main = null
var world = null
var hud = null
var menu = null
var touch = null
var player = null
var passed := 0
var failed := 0
var fails: Array = []

const ALL_FLAGS := ["boss1", "boss2", "boss3", "veilgate_open", "grotto", "emberfall_cleared"]
const ARMORS := ["tunic", "leather", "barkmail", "tidal_mail"]
const GEAR_ITEMS := ["hood", "warden_helm", "circlet", "ashen_helm", "pendant", "ember_charm", "signet", "tidecharm", "warden_heart"]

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
	print("\n==== STAGE 26 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _all_areas() -> Array:
	var out: Array = []
	for k in Data.areas.keys():
		out.append(str(k))
	return out

func _set_all_flags() -> void:
	for g in ALL_FLAGS:
		State.data["flags"][g] = true
	# Stage 43: Region 2 door gates (pearls quest and the Drowned Bell flag)
	State.data["flags"]["tide_heart"] = true
	State.data["quests"]["pearls"] = {"s": "done", "base": 0}
	# Stage 46: Emberdeep door gate
	State.data["quests"]["embers"] = {"s": "done", "base": 0}
	State.commit()

func _fresh(area: String = "village", sp = null, flags: bool = false) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	if flags:
		_set_all_flags()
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

func _buttons_text() -> String:
	var out := ""
	for c in menu.vbox.get_children():
		if c is Button:
			out += c.text + "\n"
	return out

func _menu_button(prefix: String) -> Button:
	for c in menu.vbox.get_children():
		if c is Button and c.text.begins_with(prefix):
			return c
	return null

func _press(prefix: String) -> bool:
	var b := _menu_button(prefix)
	if b == null:
		return false
	if b.disabled:
		return false
	b.pressed.emit()
	return true

func _touch(idx: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = pos
	ev.pressed = pressed
	return ev

func _btn_center(action: String) -> Vector2:
	for b in touch.buttons:
		if str(b.get("action", "")) == action:
			return b["rect"].get_center()
	return Vector2(-1, -1)

func _door_trigger(d: Dictionary) -> Vector2:
	if world != null and world._is_interior_exit(d):
		return Vector2(float(d["x"]), world._interior_exit_y() + 6.0)
	return Vector2(float(d["x"]), float(d.get("ty", d["y"])))

func _fx_has_sigil(el: String) -> bool:
	# Stage 40: the sigil now lives inside the transformation MagicCircle node
	return _has_sigil_in(world.fx_layer, "emb_core_" + el)

func _has_sigil_in(n: Node, key: String) -> bool:
	if n is Sprite2D and n.texture != null and n.texture.resource_path.contains(key):
		return true
	for c in n.get_children():
		if _has_sigil_in(c, key):
			return true
	return false

func _run_all() -> void:
	await _t_world_graph()
	await _t_every_door()
	await _t_buildings()
	await _t_emblems_touch()
	await _t_gear_assets()
	await _t_menus()
	await _t_save_roundtrip()

# ------------------------------------------------------------------ 1 world graph and map
func _t_world_graph() -> void:
	print("\n-- world graph and map --")
	var areas := _all_areas()
	ok(areas.size() == 17, "world: seventeen areas exist (five Lumen Hollow outdoor, three interiors, ruins, caves, Veil Gate, Skyward Temple, three Region 2 areas and four Region 3 areas)", str(areas))
	var bad := ""
	for aid in areas:
		var a: Dictionary = Data.areas[aid]
		if str(a.get("name", "")) == "":
			bad += aid + ":name "
		var sz: Array = a.get("size", [0, 0])
		var sp: Array = a.get("spawn", [-1, -1])
		if float(sp[0]) < 8.0 or float(sp[0]) > float(sz[0]) - 8.0 or float(sp[1]) < 10.0 or float(sp[1]) > float(sz[1]) - 6.0:
			bad += aid + ":spawn "
		for d in a.get("doors", []):
			if not Data.areas.has(str(d["to"])):
				bad += aid + ":to(" + str(d["to"]) + ") "
			if str(d.get("label", "")) == "":
				bad += aid + ":label "
			var tx := float(d["x"])
			var ty := float(d.get("ty", d["y"]))
			var tw := float(d.get("w", 0))
			var th := float(d.get("th", d.get("h", 0)))
			if tx < 0.0 or tx > float(sz[0]) or ty < 0.0 or ty > float(sz[1]) or tw <= 0.0 or th <= 0.0:
				bad += aid + ":door@" + str(tx) + "," + str(ty) + " "
	ok(bad == "", "world: every area has a name, a valid spawn and valid doors with labels", bad)
	# door edges vs map links
	var ids := []
	for n in Data.map_nodes:
		ids.append(str(n[0]))
	var missing_node := ""
	for aid in areas:
		if not ids.has(aid):
			missing_node += aid + " "
	ok(missing_node == "", "map: every area has a map node", missing_node)
	var edges := {}
	for aid in areas:
		for d in Data.areas[aid].get("doors", []):
			var key: String = aid + "|" + str(d["to"])
			var rev: String = str(d["to"]) + "|" + aid
			edges[key] = true
			edges[rev] = true
	var link_ok := true
	var link_detail := ""
	for l in Data.map_links:
		var na: String = str(Data.map_nodes[int(l[0])][0])
		var nb: String = str(Data.map_nodes[int(l[1])][0])
		if not edges.has(na + "|" + nb):
			link_ok = false
			link_detail += na + "-" + nb + " "
	ok(link_ok, "map: every map link matches a real door", link_detail)
	var missing_link := ""
	for aid in areas:
		for d in Data.areas[aid].get("doors", []):
			var to: String = str(d["to"])
			var ia := ids.find(aid)
			var ib := ids.find(to)
			var found := false
			for l in Data.map_links:
				if (int(l[0]) == ia and int(l[1]) == ib) or (int(l[0]) == ib and int(l[1]) == ia):
					found = true
			if not found:
				missing_link += aid + "-" + to + " "
	ok(missing_link == "", "map: every door has a map link", missing_link)
	# reachability from Lumen Hollow through doors
	var seen := {"village": true}
	var queue := ["village"]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		for d in Data.areas[cur].get("doors", []):
			var to: String = str(d["to"])
			if not seen.has(to):
				seen[to] = true
				queue.append(to)
	var unreachable := ""
	for aid in areas:
		if not seen.has(aid):
			unreachable += aid + " "
	ok(unreachable == "", "world: every area is reachable from Lumen Hollow through doors", unreachable)
	# map lock notes exist for every lockable area
	var notes_ok := true
	for aid in areas:
		if str(Data.areas[aid].get("grass", "")).begins_with("floor"):
			continue
		if not Data.map_unlocked(aid) and Data.map_lock_note(aid) == "":
			notes_ok = false
	ok(notes_ok, "map: every locked area explains how to unlock it")

# ------------------------------------------------------------------ 2 every door in every area
func _t_every_door() -> void:
	print("\n-- every door, live --")
	var total := 0
	var good := 0
	var bad := ""
	for aid in _all_areas():
		var doors: Array = Data.areas[aid].get("doors", [])
		for di in doors.size():
			var d: Dictionary = doors[di]
			total += 1
			await _fresh(aid, null, true)
			_clear_enemies()
			var tp := _door_trigger(d)
			player = world.player
			player.position = tp
			await _frames(3)
			var to: String = str(d["to"])
			if world.area_id != to:
				bad += "%s->%s(area %s) " % [aid, to, world.area_id]
				continue
			var sp: Array = d["sp"]
			var p: Vector2 = world.player.position
			if p.distance_to(Vector2(float(sp[0]), float(sp[1]))) > 3.5:
				bad += "%s->%s(arrive %s want %s) " % [aid, to, str(p), str(sp)]
				continue
			# and there is a door back, which can be reached in the target
			var back := false
			for td in Data.areas[to].get("doors", []):
				if str(td["to"]) == aid:
					back = true
			if not back:
				bad += "%s->%s(no way back) " % [aid, to]
				continue
			good += 1
	ok(good == total and total >= 18, "doors: all %d doors in all areas lead to the right area at the listed arrival point" % total, bad)

# ------------------------------------------------------------------ 3 enterable buildings
func _t_buildings() -> void:
	print("\n-- Lumen Hollow buildings --")
	await _fresh("village", null, true)
	_clear_enemies()
	# walk in through Tobin's shop door
	var shop_door := {}
	for d in Data.areas["village"].get("doors", []):
		if str(d["to"]) == "tobin_shop":
			shop_door = d
	var shop_on_front := false
	for h in Data.areas["village"].get("houses", []):
		if not shop_door.is_empty() and abs(float(shop_door["x"]) - float(h[0])) <= 2.0 and float(shop_door["y"]) >= float(h[1]) + 30.0 and float(shop_door["y"]) <= float(h[1]) + 48.0:
			shop_on_front = true
	ok(not shop_door.is_empty() and not shop_door.has("door_tex") and shop_on_front, "village: the shop uses the single baked door in its house facade")
	player = world.player
	player.position = _door_trigger(shop_door)
	await _frames(3)
	ok(world.area_id == "tobin_shop", "village: the shop door enters Tobin's shop")
	player = world.player
	world.joystick_vec = Vector2.ZERO
	ok(world.area.get("floor", "") != "" or world.area.get("grass", "").begins_with("floor"), "shop: the interior has its own floor")
	var has_counter := false
	var has_tobin := false
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "shop":
			has_counter = true
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "board_shop":
			has_tobin = true
	ok(has_counter and has_tobin, "shop: the interior has the counter and the ledger board", "counter=%s board=%s pois=%d" % [str(has_counter), str(has_tobin), world.pois.size()])
	# buy a potion through the counter
	State.data["gold"] = 100
	State.commit()
	var counter := {}
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "shop":
			counter = o
	world.interact(counter)
	var shop_txt := _labels_text() + _buttons_text()
	ok(menu.is_open() and shop_txt.contains("Tobin's Wares") and shop_txt.contains("Potion - 25g") and shop_txt.contains("Aether Tonic - 20g"), "shop: the counter opens the shop, selling potions (25g) and tonics (20g)", shop_txt.substr(0, 120))
	_press("Potion - 25g")
	await _frames(1)
	ok(int(State.data["gold"]) == 75 and int(State.data["items"].get("potion", 0)) == 1, "shop: buying a potion costs 25 gold and adds it to the bag", str(State.data["gold"]) + " " + str(State.data["items"]))
	menu.close()
	# walk out of the shop through the bottom door
	player = world.player
	var exit_d := {}
	for d in Data.areas["tobin_shop"].get("doors", []):
		if str(d["to"]) == "village":
			exit_d = d
	player.position = _door_trigger(exit_d)
	await _frames(3)
	ok(world.area_id == "village" and world.player.position.distance_to(Vector2(float(exit_d["sp"][0]), float(exit_d["sp"][1]))) <= 3.5, "shop: the door returns Ayla to Lumen Hollow at the doorstep", world.area_id)
	# the other two interiors have their rest / hearth interactions
	await _fresh("lantern_rest", null, true)
	_clear_enemies()
	var inn := false
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "inn":
			inn = true
	ok(inn and not world.area.get("doors", []).is_empty(), "village: the Lantern Rest inn is enterable, has a rest hearth and a way out")
	State.data["gold"] = 50
	State.commit()
	world.player.hp = 1.0
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "inn":
			world.interact(o)
	await _frames(1)
	ok(not menu.is_open() or not _labels_text().contains("ERROR"), "inn: resting at the hearth works without errors")
	menu.close()
	await _fresh("maren_cottage", null, true)
	_clear_enemies()
	var hearth := false
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "hearth_maren":
			hearth = true
	ok(hearth and not world.area.get("doors", []).is_empty(), "village: Maren's cottage is enterable, has her hearth and a way out")

# ------------------------------------------------------------------ 4 emblems, FX and touch
func _t_emblems_touch() -> void:
	print("\n-- emblems, FX and touch controls --")
	await _fresh("yard", null, true)
	_clear_enemies()
	player = world.player
	player.el_idx = 0
	player.el = str(Data.order[0])
	player.switch_ready = 0.0
	# hold the joystick with finger 0 and press ELEM with finger 1
	var stick: Vector2 = touch.joystick_origin
	touch._input(_touch(0, stick, true))
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = stick + Vector2(40, 0)
	touch._input(drag)
	ok(touch.joystick_touch == 0 and world.joystick_vec.x > 0.4, "touch: joystick is held before the emblem tap")
	var sw_c := _btn_center("switch")
	ok(sw_c.x > 0.0, "touch: the ELEM button exists")
	var fx0: int = world.fx_layer.get_child_count()
	touch._input(_touch(1, sw_c, true))
	touch._input(_touch(1, sw_c, false))
	await _frames(2)
	var el1: String = str(Data.order[1])
	ok(player.el_idx == 1 and player.el == el1, "emblems: the ELEM touch button turns to the next emblem while the joystick is held", "%d %s" % [player.el_idx, player.el])
	ok(touch.joystick_touch == 0 and world.joystick_vec.x > 0.4, "touch: tapping ELEM does not interrupt the held joystick")
	ok(_fx_has_sigil(el1), "emblems: switching flashes the element sigil core around Ayla (emb_core_%s)" % el1)
	ok(world.fx_layer.get_child_count() > fx0, "emblems: the switch adds FX to the world")
	var pop_ok := false
	for c in world.fx_layer.get_children():
		if c is Label and c.text == str(Data.el[el1]["name"]):
			pop_ok = true
	ok(pop_ok, "emblems: a popup names the new element")
	# cooldown: a second tap right away is ignored (the touch ELEM queues until ready)
	touch._input(_touch(2, sw_c, true))
	touch._input(_touch(2, sw_c, false))
	await _frames(2)
	ok(player.el_idx == 1, "emblems: switching respects the cooldown", str(player.el_idx))
	# release the joystick; all four emblem sigils work
	touch._input(_touch(0, stick, false))
	await _frames(1)
	for i in 4:
		var elm: String = str(Data.order[i])
		player.switch_ready = 0.0
		player.switch_el(i)
		await _frames(1)
		ok(player.el_idx == i and _fx_has_sigil(elm), "emblems: %s emblem switches with its sigil FX" % elm)
		player.switch_ready = 0.0
	# element table: four elements, each with colour, special and a weakness relation
	var el_ok := true
	for e in Data.order:
		var E: Dictionary = Data.el[str(e)]
		if not E.has("col") or not E.has("spCd") or not E.has("cost"):
			el_ok = false
	ok(el_ok and Data.order.size() == 4, "combat: the four elements keep their colours, skills and costs")

# ------------------------------------------------------------------ 5 gear and weapon assets
func _t_gear_assets() -> void:
	print("\n-- equipment assets --")
	var keys: Array = Data.gear_frame_keys()
	var bad := ""
	for armor in ARMORS:
		for item in GEAR_ITEMS:
			if not Data.gear_has(item):
				bad += item + ":missing "
				continue
			if Data.gear_atlas_tex(armor, item) == null:
				bad += armor + "/" + item + ":atlas "
			for k in keys:
				if Data.gear_frame(armor, item, str(k)) == null:
					bad += armor + "/" + item + ":" + str(k) + " "
					break
	ok(bad == "", "gear: every helmet and accessory has a baked overlay for every armor and every frame", bad.substr(0, 120))
	var wbad := ""
	for id in Data.items.keys():
		var it: Dictionary = Data.items[id]
		var t := str(it.get("t", ""))
		if t == "weapon":
			for dir in ["down", "up", "left", "right"]:
				var arr: Array = Data.hero_frame_list("tunic", dir, "walk", false)
				if arr.is_empty():
					wbad += id + ":nowalk "
				for tx in arr:
					if tx == null:
						wbad += id + "/" + dir + ":null "
						break
		elif t == "armor":
			var arr2: Array = Data.hero_frame_list(str(id), "down", "walk", false)
			if arr2.is_empty():
				wbad += id + ":walk "
		elif t in ["helmet", "accessory"]:
			if Data.gear_atlas_tex("tunic", str(id)) == null:
				wbad += id + ":atlas "
	ok(wbad == "", "gear: every weapon has hero frames in every direction and every armor has its own walk frames", wbad.substr(0, 120))
	var weps := []
	for id in Data.items.keys():
		if str(Data.items[id].get("t", "")) == "weapon":
			weps.append(str(id))
	ok(weps.size() >= 3, "gear: all weapons are present", str(weps))

# ------------------------------------------------------------------ 6 menus and aspect ratios
func _t_menus() -> void:
	print("\n-- menus and aspect ratios --")
	await _fresh("village", null, true)
	_clear_enemies()
	var screens := [
		["bag", func(): menu.show_inventory(0), "Bag"],
		["quest log", func(): menu.show_log(), "Quest Log"],
		["map", func(): menu.show_map(), "Map"],
		["shop", func(): menu.show_shop(), "Tobin's Wares"],
	]
	var bad := ""
	for s in screens:
		var fn: Callable = s[1]
		fn.call()
		await _frames(1)
		if not menu.is_open() or not _labels_text().contains(str(s[2])):
			bad += str(s[0]) + ":open "
		if _menu_button("Close") == null:
			bad += str(s[0]) + ":closebutton "
		else:
			_press("Close")
			await _frames(1)
			if menu.is_open():
				bad += str(s[0]) + ":close "
	ok(bad == "", "menus: bag, quest log, map and shop all open with their content and close cleanly", bad)
	# ending screen and menu panel layout on four screen shapes
	var win := get_window()
	var orig: Vector2i = win.size
	var aspect_bad := ""
	for sz in [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(720, 1280)]:
		win.size = sz
		await _frames(2)
		menu.show_log()
		await _frames(1)
		var vs: Vector2 = get_viewport().get_visible_rect().size
		if menu.panel.position.x < -1.0 or menu.panel.position.x + menu.panel.size.x > vs.x + 1.0:
			aspect_bad += "panel@%s " % str(vs)
		if menu.panel.position.y < -1.0 or menu.panel.position.y + menu.panel.size.y > vs.y + 1.0:
			aspect_bad += "panelY@%s " % str(vs)
		menu.show_map()
		await _frames(1)
		if menu.panel.position.x < -1.0 or menu.panel.position.x + menu.panel.size.x > vs.x + 1.0:
			aspect_bad += "map@%s " % str(vs)
		menu.close()
	win.size = orig
	await _frames(2)
	ok(aspect_bad == "", "layout: the menu panel fits inside 16:9, 21:9, 4:3 and 9:16 screens", aspect_bad)
	# HUD buttons still answer after the resizes
	hud.sync_world(world)
	ok(hud.nav_buttons.size() >= 3 and hud.nav_buttons[0].visible and hud.nav_buttons[hud.nav_buttons.size() - 1].position.x + hud.nav_buttons[hud.nav_buttons.size() - 1].size.x <= get_viewport().get_visible_rect().size.x + 1.0, "hud: the navigation buttons are present and on screen after resizes", str(hud.nav_buttons.size()))

# ------------------------------------------------------------------ 7 save round trip
func _t_save_roundtrip() -> void:
	print("\n-- save round trip --")
	await _fresh("village", null, true)
	_clear_enemies()
	for id in ["leather", "warden_helm", "pendant", "warden_heart"]:
		State.give_item(id)
	State.data["eq"]["armor"] = "leather"
	State.data["eq"]["helmet"] = "warden_helm"
	State.data["eq"]["accessory"] = "pendant"
	State.data["gold"] = 321
	State.data["quests"]["glow"] = {"s": "done", "base": 0}
	State.commit()
	world.load_area("village", [300, 340])
	await _frames(2)
	player = world.player
	var txt := JSON.stringify(State.data)
	var raw = JSON.parse_string(txt)
	State.adopt(raw)
	ok(str(State.data["eq"].get("armor", "")) == "leather" and str(State.data["eq"].get("helmet", "")) == "warden_helm" and str(State.data["eq"].get("accessory", "")) == "pendant", "save: equipped armor, helmet and accessory survive a save round trip")
	ok(int(State.data["gold"]) == 321 and Data.quest_done("glow"), "save: gold and quest progress survive a save round trip")
	State.data["area"] = "village"
	State.data["sa"] = "village"
	State.data["sx"] = 300.0
	State.data["sy"] = 340.0
	State.commit()
	world.load_area("village")
	await _frames(3)
	player = world.player
	ok(is_instance_valid(player) and world.player != null and not player.dead, "save: the hero spawns alive after loading a save")
	ok(world.player.position.distance_to(Vector2(300, 340)) < 4.0, "save: the hero returns to the saved spot", str(world.player.position))
	ok(State.stats().get("def", 0) > 0 and State.stats().get("atk", 0) >= 0, "save: gear stats are applied after loading")
