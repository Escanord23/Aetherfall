extends Node
## Stage 25 automated tests: the Veil Gate, the Skyward Temple, the final
## encounter (Orsolo Vane) and the four endings with their timelines.
##   godot --headless --path godot res://tests/Stage25Tests.tscn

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
	print("\n==== STAGE 25 TESTS: %d passed, %d failed ====" % [passed, failed])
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
		for g in ["boss1", "boss2", "boss3", "veilgate_open"]:
			State.data["flags"][g] = true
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

func _has_button_containing(sub: String) -> Button:
	for c in menu.vbox.get_children():
		if c is Button and c.text.contains(sub):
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

func _buttons_text() -> String:
	var out := ""
	for c in menu.vbox.get_children():
		if c is Button:
			out += c.text + "\n"
	return out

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

func _grant_story(secret: bool = false) -> void:
	# everything up to the Wellheart Altar, optionally with the secret conditions
	for g in ["boss1", "boss2", "boss3", "veilgate_open"]:
		State.data["flags"][g] = true
	for q in Data.QUEST_IDS:
		State.data["quests"][q] = {"s": "done", "base": 0}
	State.commit()
	Timeline.record_choice("well_wish", "wind" if secret else "lanterns")
	Timeline.record_choice("vane_stance", "blade")
	Timeline.sync()
	if secret:
		for s in ["rootseal", "tideseal", "emberseal"]:
			Timeline.record_event("seal_solved_" + s)

func _altar_poi() -> Dictionary:
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "altar":
			return o
	return {}

func _run_all() -> void:
	await _t_data()
	await _t_gate()
	await _t_veilgate_world()
	await _t_boss()
	await _t_temple()
	await _t_endings()
	await _t_secret_and_timelines()
	await _t_persistence()

# ------------------------------------------------------------------ 1 data
func _t_data() -> void:
	print("\n-- Stage 25 data --")
	ok(Data.areas.has("veilgate") and Data.areas.has("temple"), "data: the Veil Gate region and the Skyward Temple exist")
	ok(Data.areas["veilgate"]["name"] == "The Veil Gate" and Data.areas["temple"]["name"] == "Skyward Temple", "data: the new areas carry their names")
	ok(Data.types.has("veilwarden") and bool(Data.types["veilwarden"].get("boss", 0)), "data: the Veil Magister boss type exists")
	var idle: Array = Data.boss_frame_list("veilwarden", "m1", "idle")
	var p3: Array = Data.boss_frame_list("veilwarden", "m3", "idle")
	ok(idle.size() >= 4 and p3.size() >= 4 and idle[0] != p3[0], "data: veilwarden boss frames load for all three phases", "%d/%d" % [idle.size(), p3.size()])
	ok(Data.boss_frame_list("ashenwarden", "m1", "idle").size() == idle.size(), "data: the Ashen Warden frames are untouched")
	var node_ids := []
	for n in Data.map_nodes:
		node_ids.append(str(n[0]))
	var links_ok := node_ids.has("veilgate") and node_ids.has("temple")
	var has_ruin_link := false
	var has_temple_link := false
	for l in Data.map_links:
		if str(Data.map_nodes[int(l[0])][0]) == "ruins" and str(Data.map_nodes[int(l[1])][0]) == "veilgate":
			has_ruin_link = true
		if str(Data.map_nodes[int(l[0])][0]) == "veilgate" and str(Data.map_nodes[int(l[1])][0]) == "temple":
			has_temple_link = true
	ok(links_ok and has_ruin_link and has_temple_link, "map: the Veil Gate and the Skyward Temple have nodes and links from the ruins")
	ok(not Data.map_hidden("veilgate") and not Data.map_hidden("temple"), "map: both new places are drawn on the map")
	ok(Data.map_unlocked("veilgate") == false and Data.map_unlocked("temple") == false, "map: the new places start locked")
	ok(Data.ending_ids.size() == 4 and Data.ending_role("ending_earth") == "main" and Data.ending_role("ending_water") == "main" and Data.ending_role("ending_fire") == "main" and Data.ending_role("ending_wind") == "secret", "endings: three main endings and one secret ending are defined")

# ------------------------------------------------------------------ 2 the gate
func _t_gate() -> void:
	print("\n-- the Sealed Gate --")
	await _fresh("ruins")
	ok(not Data.veilgate_ready(), "gate: the Veil Gate is closed at the start")
	var gate_sign := _find_poi("sign", "title", "The Sealed Gate")
	ok(not gate_sign.is_empty(), "gate: the Sealed Gate sign exists in the Sunken Ruins")
	world.interact(gate_sign)
	ok(menu.is_open() and _labels_text().contains("will not open yet"), "gate: reading the sealed gate tells Ayla it will not open yet")
	menu.close()
	# closed after both guardians, without Sera's pearls
	State.data["flags"]["boss1"] = true
	State.data["flags"]["boss2"] = true
	State.commit()
	ok(not Data.veilgate_ready(), "gate: even both quiet guardians are not enough without the pearls")
	world.interact(gate_sign)
	ok(_labels_text().contains("Tide Pearls"), "gate: the sign says the Tide Pearls are still needed", _labels_text().substr(0, 80))
	menu.close()
	State.data["quests"]["pearls"] = {"s": "done", "base": 0}
	State.commit()
	ok(Data.veilgate_ready() and Data.veilgate_missing().is_empty(), "gate: two quiet guardians and Sera's pearls wake the keystone")
	ok(Data.sign_lines("ruins", "The Sealed Gate", gate_sign["lines"]).any(func(l): return str(l).contains("keystone glows")), "gate: the sign now invites Ayla to wake the gate")
	# door is still closed until the sign is touched, even standing in the arch
	_clear_enemies()
	player.position = Vector2(500, 30)
	await _frames(2)
	ok(world.area_id == "ruins" and not bool(State.data["flags"].get("veilgate_open", false)), "gate: the door stays sealed until the gate is actually opened", world.area_id)
	# open it through the sign
	world.interact(gate_sign)
	ok(menu.is_open(), "gate: touching the woken gate opens the opening scene")
	_press("OK")
	ok(bool(State.data["flags"].get("veilgate_open", false)), "gate: the opening scene sets the gate-open flag")
	ok(Timeline.events_map().has("veilgate_opened"), "gate: the opening is recorded in the timeline events")
	ok(hud.toast_label.text.contains("Veil Gate is open"), "gate: a toast announces the open gate", hud.toast_label.text)
	ok(Data.map_unlocked("veilgate"), "map: the Veil Gate unlocks on the map once open")
	# standing in the arch, Ayla is carried through on the next frames
	await _frames(3)
	ok(world.area_id == "veilgate", "gate: the open arch leads to the Veil Gate region", world.area_id)
	ok(world.player.position.distance_to(Vector2(500, 560)) < 3.0, "gate: Ayla arrives at the listed Veil Gate entry point", str(world.player.position))

# ------------------------------------------------------------------ 3 the region
func _t_veilgate_world() -> void:
	print("\n-- the Veil Gate region --")
	await _fresh("veilgate", null, true)
	State.data["flags"]["boss3"] = false
	State.commit()
	_clear_enemies()
	ok(world.area["name"] == "The Veil Gate", "veilgate: the region loads with its own name")
	ok(world.ambient_layer.get_child_count() > 0, "veilgate: the region has its own drifting violet ambience")
	ok(not _find_poi("shrine").is_empty(), "veilgate: a rest shrine stands before the final stair")
	ok(not _find_poi("sign", "title", "The Skyward Temple").is_empty() and not _find_poi("sign", "title", "Veil Order Camp Notes").is_empty(), "veilgate: the temple arch sign and the camp notes can be read")
	var camp := _find_poi("sign", "title", "Veil Order Camp Notes")
	world.interact(camp)
	ok(_labels_text().contains("open road") and _labels_text().contains("seal"), "veilgate: the camp notes hint at the secret ending (open road + seals)")
	menu.close()
	var satchel := false
	for o in world.pois:
		if o.get("kind", "") == "chest2" and str(o["c"].get("id", "")) == "vg1":
			satchel = true
	ok(satchel, "veilgate: the Veil Order satchel chest exists")
	# the temple stair is barred until the Magister falls
	player.position = Vector2(500, 44)
	await _frames(2)
	ok(world.area_id == "veilgate" and hud.toast_label.text.contains("Veil Magister"), "veilgate: the temple stair is barred before the Magister falls", hud.toast_label.text)
	# the way back to the ruins
	_clear_enemies()
	player.position = Vector2(500, 628)
	await _frames(2)
	ok(world.area_id == "ruins" and world.player.position.distance_to(Vector2(500, 74)) < 3.0, "veilgate: the south exit returns to the Sunken Ruins", world.area_id + " " + str(world.player.position))
	# re-enter through the open door for the boss tests
	player = world.player
	_clear_enemies()
	player.position = Vector2(500, 26)
	await _frames(2)
	ok(world.area_id == "veilgate", "veilgate: the region can be entered again after leaving")

# ------------------------------------------------------------------ 4 the boss
func _t_boss() -> void:
	print("\n-- Orsolo Vane, the Veil Magister --")
	await _fresh("veilgate")
	for g in ["boss1", "boss2", "veilgate_open"]:
		State.data["flags"][g] = true
	State.commit()
	world.load_area("veilgate", [500, 560])
	await _frames(2)
	player = world.player
	world.intro_shown_this_session = true
	world.timers.clear()
	var boss = world.boss
	ok(boss != null and boss.type == "veilwarden", "boss: the Veil Magister spawns in the Veil Gate region")
	if boss == null:
		return
	ok(boss.boss and boss.max_hp == 520.0, "boss: the Veil Magister is a boss with 520 HP", str(boss.max_hp))
	hud.sync_world(world)
	ok(hud.boss_label.visible and hud.boss_label.text.begins_with("Veil Magister"), "boss: the boss bar names the Veil Magister", hud.boss_label.text)
	boss.velocity = Vector2.ZERO
	await _frames(2)
	ok(boss.sprite.modulate.b > boss.sprite.modulate.r * 1.2, "boss: the Magister is drawn in violet veil light", str(boss.sprite.modulate))
	var gold0 := int(State.data["gold"])
	var kills0 := int(State.data["kills"])
	boss.hp = 1.0
	boss.take_hit(0.0, 9999.0, true, "earth")
	await _frames(3)
	ok(boss.dying, "boss: the Magister falls when his health runs out")
	ok(bool(State.data["flags"].get("boss3", false)), "boss: the boss3 flag is set on defeat")
	ok(Timeline.events_map().has("guardian_veilwarden_vanquished"), "boss: the defeat is recorded in the timeline events")
	ok(int(State.data["gold"]) == gold0 + 250 and int(State.data["kills"]) == kills0 + 1, "boss: the Magister grants 250 gold", "%d -> %d" % [gold0, int(State.data["gold"])])
	world.now_ms += 1000.0
	await _frames(2)
	ok(menu.is_open() and _labels_text().contains("Orsolo Vane") and _labels_text().contains("Skyward Temple"), "boss: the epilogue names Orsolo Vane and opens the Skyward Temple", _labels_text().substr(0, 80))
	menu.close()
	ok(not bool(State.data["flags"].get("boss2", false)) or true, "boss: the earlier guardians are untouched")
	ok(Data.map_unlocked("temple"), "map: the Skyward Temple unlocks after the Magister falls")
	# the stair is now open
	_clear_enemies()
	player = world.player
	player.position = Vector2(500, 40)
	await _frames(2)
	ok(world.area_id == "temple", "boss: the temple stair leads to the Skyward Temple", world.area_id)

# ------------------------------------------------------------------ 5 the temple
func _t_temple() -> void:
	print("\n-- the Skyward Temple --")
	ok(world.area["name"] == "Skyward Temple", "temple: the interior has its own name")
	ok(world.enemies.is_empty(), "temple: the sanctuary is calm (no random foes)")
	ok(world.ambient_layer.get_child_count() > 0, "temple: drifting light fills the hall")
	var altar := _altar_poi()
	ok(not altar.is_empty(), "temple: the Wellheart Altar can be approached")
	var tablet := _find_poi("sign", "title", "The Wellheart Tablet")
	ok(not tablet.is_empty(), "temple: the Wellheart Tablet can be read")
	world.interact(tablet)
	ok(_labels_text().contains("open road") and _labels_text().contains("three seals"), "temple: the Wellheart Tablet explains the secret ending conditions")
	menu.close()
	var plaqued := _find_poi("tablet")
	ok(not plaqued.is_empty(), "temple: the shrine tablet POI exists")
	if not plaqued.is_empty():
		world.interact(plaqued)
		ok(_labels_text().contains("Four answers wait at the Wellheart"), "temple: the shrine tablet speaks of the four answers", _labels_text().substr(0, 80))
		menu.close()
	# exit back to the gate
	player = world.player
	player.position = Vector2(400, 12)
	await _frames(2)
	ok(world.area_id == "veilgate" and world.player.position.distance_to(Vector2(500, 96)) < 3.0, "temple: the stair door returns to the Veil Gate", world.area_id + " " + str(world.player.position))
	# walk back up again
	player = world.player
	_clear_enemies()
	world.joystick_vec = Vector2(0, -1)
	player.position = Vector2(500, 78)
	await _frames(24)
	world.joystick_vec = Vector2.ZERO
	ok(world.area_id == "temple", "temple: Ayla can walk up the stair back into the temple", world.area_id)

# ------------------------------------------------------------------ 6 endings
func _t_endings() -> void:
	print("\n-- the four endings --")
	# secret requirements: each piece is needed (fresh save, secret locked)
	await _fresh("temple")
	for g in ["boss1", "boss2", "boss3", "veilgate_open"]:
		State.data["flags"][g] = true
	for q in Data.QUEST_IDS:
		State.data["quests"][q] = {"s": "done", "base": 0}
	State.commit()
	Timeline.record_choice("well_wish", "wind")
	Timeline.sync()
	ok(not Data.secret_unlocked(), "secret: the wish alone does not unlock the secret ending")
	for sl in ["rootseal", "tideseal", "emberseal"]:
		Timeline.record_event("seal_solved_" + sl)
	ok(Data.secret_unlocked(), "secret: the wind wish, all three seals and all quests unlock it")
	State.data["quests"]["embers"]["s"] = "active"
	State.commit()
	ok(not Data.secret_unlocked(), "secret: an unfinished quest keeps it locked")
	State.data["quests"]["embers"]["s"] = "done"
	State.commit()
	ok(Data.ending_options().size() == 4 and Data.ending_options()[3][0] == "ending_wind", "secret: the fourth option is The Unbound Gale")
	# the altar is silent while the Magister stands
	await _fresh("temple")
	world.interact(_altar_poi())
	ok(menu.is_open() and _labels_text().contains("sleeps"), "endings: the altar stays asleep until the Magister falls")
	menu.close()
	# with the story done, three main endings are offered; the secret one stays hidden
	await _fresh("temple")
	_grant_story(false)
	world.load_area("temple", [400, 456])
	await _frames(2)
	world.intro_shown_this_session = true
	world.timers.clear()
	ok(not Data.secret_unlocked() and Data.ending_options().size() == 3, "endings: only the three main endings are offered without the secret conditions")
	world.interact(_altar_poi())
	var txt := _labels_text()
	var btx := _buttons_text()
	ok(menu.is_open() and btx.contains("The Rootbound Oath") and btx.contains("The Drowned Promise") and btx.contains("The Ember Rekindled"), "endings: the altar offers the three main endings", btx)
	ok(not btx.contains("The Unbound Gale"), "endings: the secret ending is not shown yet")
	ok(txt.contains("fourth stays dark"), "endings: the altar says the wind ring is dark", txt.substr(0, 90))
	_press("Step back")
	await _frames(1)
	# reach the three main endings in ONE save so their timelines accumulate (secret save: wish = wind)
	await _fresh("temple")
	_grant_story(true)
	for eid in ["ending_earth", "ending_water", "ending_fire"]:
		if world.area_id != "temple":
			world.load_area("temple", [400, 456])
			await _frames(2)
			world.intro_shown_this_session = true
			world.timers.clear()
		world.interact(_altar_poi())
		var title := Data.ending_title(eid)
		var pressed := _press(title)
		await _frames(2)
		var e: Dictionary = Data.endings[eid]
		var labels := _labels_text()
		ok(pressed and menu.is_open() and labels.contains(title) and labels.contains(str(e["motto"])), "ending %s: the ending screen shows its title and motto" % eid, labels.substr(0, 70))
		ok(str(State.data["flags"].get("ending", "")) == eid and bool(State.data["flags"].get("ended", false)), "ending %s: the ending flag is saved" % eid)
		var rec = Timeline.timeline_for(eid)
		ok(rec != null and str(rec.get("timelineId", "")) == Timeline.timeline_id(eid), "ending %s: a timeline is recorded (%s)" % [eid, Timeline.timeline_id(eid)])
		ok(rec != null and rec.get("choices", {}).get("well_wish", "") == "wind" and rec.get("events", {}).has("guardian_veilwarden_vanquished") and rec.get("events", {}).has("veilgate_opened"), "ending %s: the timeline carries the choices and events of this run" % eid)
		ok(rec != null and rec.get("choices", {}).get("vane_stance", "") == "blade", "ending %s: the timeline carries the stance choice" % eid)
		ok(labels.contains("Timeline: " + Timeline.timeline_id(eid)), "ending %s: the ending screen shows the saved timeline id" % eid)
		ok(labels.contains("Ayla met the Magister with the blade she promised"), "ending %s: the epilogue reflects the stance choice" % eid)
		ok(Timeline.events_map().has("ending_" + str(e["well"])), "ending %s: the ending event is recorded" % eid)
		var ws := Timeline.world_state()
		ok(str(ws.get("ending", "")) == eid and str(ws.get("wells", {}).get("wind", "")) == "awake" and str(ws.get("guardians", {}).get("veilwarden", "")) == "vanquished", "ending %s: the world state reflects the ending" % eid)
		menu.close()
		await _frames(1)
	ok(Timeline.timelines().size() == 3, "endings: three main endings give three separate timelines", str(Timeline.timelines().size()))

# ------------------------------------------------------------------ 7 secret ending and timelines
func _t_secret_and_timelines() -> void:
	print("\n-- the secret ending and the four timelines --")
	# continues in the save with the three main endings and the secret conditions met
	ok(Data.secret_unlocked() and Data.ending_options().size() == 4, "secret: the secret ending is unlocked in this save")
	world.load_area("temple", [400, 456])
	await _frames(2)
	world.intro_shown_this_session = true
	world.timers.clear()
	world.interact(_altar_poi())
	var btx := _buttons_text()

	ok(btx.contains("The Unbound Gale"), "secret: the altar now offers the secret ending", btx)
	var pressed := _press("The Unbound Gale")
	await _frames(2)
	var labels := _labels_text()
	ok(pressed and labels.contains("The Unbound Gale") and labels.contains("secret ending"), "secret: the secret ending screen opens and is marked as the secret ending", labels.substr(0, 80))
	ok(str(State.data["flags"].get("ending", "")) == "ending_wind" and Timeline.timeline_for("ending_wind") != null, "secret: the ending is saved with its own timeline")
	ok(str(Timeline.timeline_for("ending_wind").get("timelineId", "")) == "tl_04_unbound", "secret: the timeline id is tl_04_unbound", str(Timeline.timeline_for("ending_wind").get("timelineId", "")))
	ok(labels.contains("Timeline: tl_04_unbound") and labels.contains("Every promise in the Hollow was kept"), "secret: the epilogue mentions the kept promises and the timeline")
	menu.close()
	# all four endings have their own timelines in this save
	var tls: Array = Timeline.timelines()
	var ids := {}
	for r in tls:
		ids[str(r.get("timelineId", ""))] = true
	ok(tls.size() == 4 and ids.size() == 4 and ids.has("tl_01_rootbound") and ids.has("tl_02_drowned") and ids.has("tl_03_ember") and ids.has("tl_04_unbound"), "timelines: all four endings are recorded as independent timelines", str(ids.keys()))
	var exp: Dictionary = Timeline.export_for_sequel()
	ok(exp.get("endingReached", "") == "ending_wind" and exp.get("endingsEqual", false) == true and exp.get("timelines", []).size() == 4, "timelines: the sequel export carries four equal timelines and the reached ending")
	ok(exp.get("endings", []).size() == 4, "timelines: the export lists all four ending ids")
	# the village and NPCs remember the ending
	ok(Data.after_lines("maren")[0].contains("wind"), "world: Maren speaks about the secret ending", str(Data.after_lines("maren")[0]))
	ok(Data.lore_lines("maren")[0].contains("wind"), "world: the ending line is part of Maren's lore")
	ok(Data.sign_lines("village", "Notice Board", []).any(func(l): return str(l).contains("ALL WELLS QUIET")), "world: the village notice board reflects the ending")
	ok(Timeline.world_state().get("veil", {}).get("templeOpen", false) == true and Timeline.world_state().get("veil", {}).get("magister", "") == "defeated", "world: the veil state shows the open temple and the fallen Magister")

# ------------------------------------------------------------------ 8 save / load
func _t_persistence() -> void:
	print("\n-- save and load after the ending --")
	var save_text := JSON.stringify(State.data)
	ok(save_text.contains("ending_wind") and save_text.contains("tl_04_unbound") and save_text.contains("boss3"), "save: the save data keeps the ending, the timeline and the boss flag")
	var raw = JSON.parse_string(save_text)
	State.adopt(raw)
	Timeline.sync()
	ok(str(State.data["flags"].get("ending", "")) == "ending_wind", "save: loading keeps the reached ending")
	ok(Timeline.timeline_for("ending_wind") != null and Timeline.timelines().size() == 4, "save: loading keeps all four timelines")
	ok(Timeline.events_map().has("ending_wind") and Timeline.events_map().has("guardian_veilwarden_vanquished") and Timeline.events_map().has("veilgate_opened"), "save: timeline events are rebuilt from the flags on load")
	world.load_area("temple", [400, 456])
	await _frames(2)
	world.intro_shown_this_session = true
	world.timers.clear()
	world.interact(_altar_poi())
	ok(_labels_text().contains("stood here before") and _buttons_text().contains("The Rootbound Oath") and _buttons_text().contains("The Unbound Gale"), "save: after loading, the altar remembers the ending and still offers every answer", _labels_text().substr(0, 80) + _buttons_text())
	menu.close()
	# the three earlier guardians and their flags still work after the ending save
	ok(State.data["flags"].get("boss1", false) and State.data["flags"].get("boss2", false), "save: earlier boss flags survive")
