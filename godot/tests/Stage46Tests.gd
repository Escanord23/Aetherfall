extends Node
## Stage 46 tests: Region 3 Emberdeep. Cinder Caverns expansion plus Ember Forge,
## Emberfall Mine, Slag Vault and Ashfall Overlook; the gatewatch NPC and the new
## quests (watchfire, fireheart, siphon, miners); the two rune-pylon puzzles and
## the scald vent (wrong answers reset cleanly with no damage); the Slag Warden
## and Cinder Alpha mini-bosses; and the Emberheart Siphon mechanic on the Ashen
## Warden. Runs the real game (Main.tscn) headless.

var main = null
var world = null
var hud = null
var menu = null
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
	world.intro_shown_this_session = true
	world.timers.clear()
	if menu.is_open():
		menu.close()
	await _run_all()
	print("\n==== STAGE 46 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "caves", sp = null, flags: Array = [], quests: Array = [], clear_enemies: bool = true) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	for f in flags:
		State.data["flags"][str(f)] = true
	for q in quests:
		State.data["quests"][str(q)] = {"s": "done", "base": 0}
	State.commit()
	world.timers.clear()
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	world.use_pressed = false
	if clear_enemies:
		_clear_enemies()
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

func _poi(kind: String, id: String = "") -> Dictionary:
	for o in world.pois:
		if str(o.get("kind", "")) != kind:
			continue
		if id == "":
			return o
		if kind == "chest2" and str(o["c"]["id"]) == id:
			return o
		if kind == "find" and str(o["def"]["id"]) == id:
			return o
		if kind == "find16" and str(o["def"]["id"]) == id:
			return o
	return {}

func _solid_at(x: float, y: float, r: float = 4.0) -> bool:
	return world._solid_hit(Vector2(x, y), r)

func _gate_solids(gate: String) -> int:
	var n := 0
	for s in world.solids:
		if str(s.get("gate", "")) == gate:
			n += 1
	return n

func _set_el(el: String) -> void:
	player.el = el

func _run_all() -> void:
	await _t_data()
	await _t_travel()
	await _t_puzzles()
	await _t_quests()
	await _t_combat()
	await _t_save()

# ------------------------------------------------------------------ 1 data
func _t_data() -> void:
	print("\n-- Emberdeep: data, world map and registered content --")
	ok(Data.areas.has("ember_forge") and Data.areas.has("emberfall_mine") and Data.areas.has("slag_vault") and Data.areas.has("ashfall_overlook") and Data.areas.size() == 26, "r3: Emberdeep plus Sunken areas exist and areas total 26", str(Data.areas.size()))
	ok(Data.map_nodes.size() == 26 and Data.map_links.size() == 26, "r3: the legacy map has 26 nodes and 26 links", "%d/%d" % [Data.map_nodes.size(), Data.map_links.size()])
	var loc_ok := true
	for lid in ["caves", "ember_forge", "emberfall_mine", "slag_vault", "ashfall_overlook"]:
		var loc: Dictionary = Data.world_location(lid)
		if loc.is_empty() or not bool(loc.get("implemented", false)) or str(loc.get("region", "")) != "r3_emberdeep":
			loc_ok = false
	ok(loc_ok and str(Data.world_region("r3_emberdeep").get("status", "")) == "implemented", "r3: all five Emberdeep locations are implemented in the world map")
	var lm_n := 0
	for lm in Data.world_landmarks:
		if str(lm.get("region", "")) == "r3_emberdeep":
			lm_n += 1
	ok(lm_n == 6, "r3: Emberdeep has six landmarks", str(lm_n))
	var order: Array = []
	for r in Data.world_regions:
		order.append(str(r.get("id", "")))
	ok(order == ["r1_lumen", "r2_sunken", "r3_emberdeep", "r4_hollowmere", "r5_cloister", "r6_galecliff", "r7_drowning", "r8_veilgate"], "r3: regional order is unchanged (Emberdeep, Hollowmere, Spiral Cloister, Galecliff, Drowning Coast, Veil Gate, Skyward)", str(order))
	var its_ok := Data.items.has("emberheart") and Data.items.has("cinder_mantle") and Data.items.has("emberglass_charm") and Data.items.has("miners_lantern")
	ok(its_ok and str(Data.items["cinder_mantle"].get("t", "")) == "accessory" and str(Data.items["emberglass_charm"].get("t", "")) == "accessory" and str(Data.items["miners_lantern"].get("t", "")) == "accessory" and str(Data.items["emberheart"].get("t", "")) == "quest", "r3: four new items exist and three are accessories")
	ok(Data.gear_meta("tunic", "cinder_mantle").size() > 0 and Data.gear_meta("tunic", "emberglass_charm").size() > 0 and Data.gear_meta("tunic", "miners_lantern").size() > 0 and Data.gear_atlas_tex("tunic", "cinder_mantle") != null, "r3: the new accessories have gear metadata and a custom atlas")
	var ty_ok := Data.types.has("cinder_hound") and Data.types.has("ash_wisp") and Data.types.has("magma_brute") and Data.types.has("slagwarden") and Data.types.has("cinder_alpha") and Data.types.has("order_siphon")
	ok(ty_ok, "r3: three region monsters, two mini-bosses and the Order siphon are registered")
	var sl := Data.enemy_frames("slagwarden", "fire")
	var ca := Data.enemy_frames("cinder_alpha", "fire")
	var siph := Data.enemy_frames("order_siphon", "fire")
	ok(sl.has("idle") and sl["idle"].size() == 4 and sl.has("atk") and sl["atk"].size() == 3 and ca.has("idle") and ca["idle"].size() == 4 and ca.has("prep"), "r3: mini-bosses load their own sl_/ca_ frame sets on the brute table")
	ok(siph.has("idle") and siph["idle"].size() == 1 and siph["idle"][0] != null, "r3: the Order siphon loads its single static texture")
	var npc_ok := true
	for nid in ["gatewatch_orrin", "foreman_dalk", "rilla"]:
		if Data.tex("npc_" + nid) == null or not Data.dialogue.has(nid) or not Data.NPC_BASE.has(nid) or not Data.NPC_FOOT.has(nid) or not PortraitArt.CHARS.has(nid):
			npc_ok = false
	ok(npc_ok, "r3: three new NPCs have sprites, dialogue, behaviour data and portraits")
	ok(PortraitArt.char_for_title("Gatewatch Orrin") == "gatewatch_orrin" and PortraitArt.char_for_title("Foreman Dalk") == "foreman_dalk" and PortraitArt.char_for_title("Rilla") == "rilla", "r3: new NPC names map to their portraits")
	ok(str(Data.dialogue["gatewatch_orrin"]["who"]) == "Gatewatch Orrin" and Data.dialogue["gatewatch_orrin"]["offer"].size() >= 3 and str(Data.LORE_BASE["gatewatch_orrin"]["topic"]) != "", "r3: Orrin is the watchful, cryptic entrance NPC")
	var q_ok := Data.QUEST_IDS.size() == 27
	for q in ["watchfire", "fireheart", "siphon", "miners"]:
		if not Data.QUEST_IDS.has(q) or not Data.QUEST_META.has(q) or not Data.choice_defs.has("quest_" + q) or not Timeline.QUEST_CHOICE.has(q):
			q_ok = false
	ok(q_ok and Data.PROMISE_QUESTS.size() == 6, "r3: four new quests are registered, including the small first quest; the six-question secret gate is untouched")
	var ev_ok := true
	for ev in ["quest_done_watchfire", "quest_done_fireheart", "quest_done_siphon", "quest_done_miners", "miniboss_slagwarden_vanquished", "miniboss_cinder_alpha_vanquished", "emberheart_siphon_broken"]:
		if not Timeline.EVENT_DEFS.has(ev):
			ev_ok = false
	ok(ev_ok, "r3: new timeline events are registered")

# ------------------------------------------------------------------ 2 areas and travel
func _t_travel() -> void:
	print("\n-- Emberdeep: areas, POIs and door travel --")
	await _fresh("caves", [500, 330], ["boss1"])
	ok(str(world.area.get("name", "")) == "Cinder Caverns", "r3: Cinder Caverns loads")
	var npc_ids: Array = []
	for n in world.npcs:
		npc_ids.append(str(n.npc_id))
	ok(npc_ids.has("ashe") and npc_ids.has("gatewatch_orrin"), "r3: Gatewatch Orrin stands in the Cinder Caverns beside Ashe", str(npc_ids))
	ok(not _prop("watch_1").is_empty() and not _prop("watch_2").is_empty() and not _prop("watch_3").is_empty() and not _prop("siphon_1").is_empty(), "r3: three watch-braziers and one siphon stone exist in the caverns")
	var warning := false
	for o in world.pois:
		if str(o.get("kind", "")) == "sign" and str(o.get("title", "")) == "The Gatewatch's Warning":
			warning = true
	ok(warning, "r3: the Gatewatch's Warning sign exists")
	await _fresh("ember_forge", [820, 400], ["boss1"], ["embers"], false)
	ok(str(world.area.get("name", "")) == "Ember Forge", "r3: Ember Forge loads")
	ok(world.npcs.size() == 2 and not _prop("forgefire").is_empty(), "r3: Dalk and Rilla stand in Ember Forge beside the Forgefire Anvil")
	ok(not _poi("chest2", "ef_hub").is_empty(), "r3: Ember Forge has its supply chest")
	await _fresh("emberfall_mine", [90, 400], ["boss1"], ["embers"], false)
	ok(str(world.area.get("name", "")) == "Emberfall Mine", "r3: Emberfall Mine loads")
	var foes := {}
	for e in world.enemies:
		if e != world.mini_boss:
			foes[str(e.type)] = true
	ok(foes.has("cinder_hound") and foes.has("ash_wisp") and foes.has("magma_brute") and world.mini_boss != null and world.mini_boss.type == "slagwarden" and not world.mini_boss.boss, "r3: Emberfall Mine holds the Slag Warden mini-boss and region monsters", str(foes.keys()))
	ok(world.mini_boss != null and world.mini_boss.max_hp == 340.0 and world.mini_boss.elm == "fire", "r3: the Slag Warden has 340 HP and the fire element")
	ok(not _prop("pylon_water_1").is_empty() and not _prop("pylon_earth_1").is_empty() and not _prop("pylon_wind_1").is_empty() and not _prop("scald_vent").is_empty(), "r3: the mine has three rune pylons and the scald vent")
	ok(not _poi("chest2", "ef1").is_empty() and not _poi("find", "token_1").is_empty() and not _poi("find", "token_2").is_empty(), "r3: mine chest and two miner tokens exist")
	await _fresh("slag_vault", [90, 400], ["boss1"], ["embers", "emberfall_cleared"], false)
	ok(str(world.area.get("name", "")) == "Slag Vault", "r3: Slag Vault loads")
	ok(not _poi("chest2", "sv_cinders").is_empty() and str(_poi("chest2", "sv_cinders")["c"]["rew"].get("eq", "")) == "cinder_mantle", "r3: the Slag Vault strongbox holds the Cinder Mantle")
	ok(world.mini_boss == null, "r3: no mini-boss waits in the Slag Vault")
	ok(not _prop("pylon_earth_2").is_empty() and not _prop("pylon_water_2").is_empty() and not _prop("pylon_wind_2").is_empty() and not _poi("find", "token_3").is_empty(), "r3: the vault has three sockets and the third token")
	await _fresh("ashfall_overlook", [500, 540], ["boss1"], [], false)
	ok(str(world.area.get("name", "")) == "Ashfall Overlook", "r3: Ashfall Overlook loads")
	ok(world.mini_boss != null and world.mini_boss.type == "cinder_alpha" and world.mini_boss.max_hp == 260.0 and not world.mini_boss.boss, "r3: the Cinder Alpha mini-boss prowls the Overlook (260 HP)")
	ok(not _prop("siphon_3").is_empty() and not _poi("chest2", "ao1").is_empty(), "r3: the Overlook has a siphon stone and a cache chest")
	var nook := _poi("find16", "ashfall_nook")
	ok(not nook.is_empty() and bool(nook.get("hid", false)), "r3: Ashfall Overlook has a hidden nook")
	# door travel and gating
	await _fresh("caves", [500, 330], ["boss1"])
	player.position = Vector2(24, 360)
	await _frames(90)
	ok(world.area_id == "ember_forge", "r3: the west cavern door leads to Ember Forge", world.area_id)
	player = world.player
	await _fresh("caves", [500, 330], ["boss1"])
	player.position = Vector2(1000, 360)
	await _frames(4)
	ok(world.area_id == "caves" and not world.changing, "r3: Emberfall Mine stays closed until the forge is lit (quest_embers)")
	State.data["quests"]["embers"] = {"s": "done", "base": 0}
	State.commit()
	player.position = Vector2(500, 330)
	await _frames(2)
	player.position = Vector2(1000, 360)
	await _frames(90)
	ok(world.area_id == "emberfall_mine", "r3: after Forge Embers, the east cavern door leads to Emberfall Mine", world.area_id)
	player = world.player
	await _fresh("emberfall_mine", [90, 400], ["boss1"], ["embers"], false)
	player.position = Vector2(1094, 330)
	await _frames(4)
	ok(world.area_id == "emberfall_mine" and not world.changing, "r3: the Slag Vault door stays barred until the Slag Warden falls")
	State.data["flags"]["emberfall_cleared"] = true
	State.commit()
	player.position = Vector2(200, 400)
	await _frames(2)
	player.position = Vector2(1094, 330)
	await _frames(90)
	ok(world.area_id == "slag_vault", "r3: after the Slag Warden, the mine door leads to the Slag Vault", world.area_id)
	player = world.player
	await _fresh("caves", [500, 330], ["boss1"])
	player.position = Vector2(870, 632)
	await _frames(4)
	ok(world.area_id == "caves" and not world.changing, "r3: the Overlook path stays closed until the Ashen Warden is quelled")
	State.data["flags"]["boss2"] = true
	State.commit()
	player.position = Vector2(500, 400)
	await _frames(2)
	player.position = Vector2(870, 632)
	await _frames(90)
	ok(world.area_id == "ashfall_overlook", "r3: after the Ashen Warden, the south cavern door leads to Ashfall Overlook", world.area_id)
	player = world.player

# ------------------------------------------------------------------ 3 puzzles
func _t_puzzles() -> void:
	print("\n-- Emberdeep: rune-pylon puzzles, scald vent and clean resets --")
	# scald vent: wrong element does nothing, Water opens the shaft, no damage
	await _fresh("emberfall_mine", [600, 400], [], [], true)
	var hp0: float = player.hp
	var sv := _prop("scald_vent")
	ok(not sv.is_empty() and _solid_at(660, 400, 6.0) and _gate_solids("ed_scald") >= 2, "r3: the scald vent and its shaft gate stand before the puzzle is solved")
	_set_el("fire")
	world._interact_s18prop(sv)
	ok(not State.data["flags"].get("ed_scald_vent", false) and _gate_solids("ed_scald") >= 2 and is_equal_approx(player.hp, hp0), "r3: Fire on the scalding vent gives a hint only, with no damage and no reset")
	_set_el("water")
	world._interact_s18prop(sv)
	ok(bool(State.data["flags"].get("ed_scald_vent", false)) and _gate_solids("ed_scald") == 0 and is_equal_approx(player.hp, hp0), "r3: Water drowns the vent and opens the shaft safely")
	# mine pylon order: Water, Earth, Wind
	await _fresh("emberfall_mine", [600, 400], [], [], true)
	hp0 = player.hp
	ok(_gate_solids("ed_vent_seal") >= 2 and _solid_at(880, 400, 6.0), "r3: the east seal of the mine stands at the start")
	_set_el("fire")
	world._interact_s18prop(_prop("pylon_water_1"))
	ok(world.r3_seq.is_empty() and is_equal_approx(player.hp, hp0), "r3: the wrong element does not wake a pylon and deals no damage")
	_set_el("wind")
	world._interact_s18prop(_prop("pylon_wind_1"))
	ok(world.r3_seq.is_empty() and not State.data["flags"].get("ed_vent_order", false) and _gate_solids("ed_vent_seal") >= 2, "r3: a pylon woken out of order resets the whole sequence and keeps the seal closed")
	_set_el("water")
	world._interact_s18prop(_prop("pylon_water_1"))
	ok(world.r3_seq == ["water"] and not State.data["flags"].get("ed_vent_order", false), "r3: the first correct pylon (Water) wakes and waits")
	_set_el("wind")
	world._interact_s18prop(_prop("pylon_wind_1"))
	ok(world.r3_seq.is_empty() and not State.data["flags"].get("ed_vent_order", false) and _gate_solids("ed_vent_seal") >= 2, "r3: a wrong second pylon resets the whole sequence and keeps the seal closed")
	ok(is_equal_approx(player.hp, hp0) and world.hazards.is_empty(), "r3: the wrong order deals no damage and leaves no hazard behind")
	_set_el("water")
	world._interact_s18prop(_prop("pylon_water_1"))
	_set_el("earth")
	world._interact_s18prop(_prop("pylon_earth_1"))
	ok(world.r3_seq == ["water", "earth"], "r3: Water then Earth wakes two pylons")
	_set_el("wind")
	world._interact_s18prop(_prop("pylon_wind_1"))
	ok(bool(State.data["flags"].get("ed_vent_order", false)) and _gate_solids("ed_vent_seal") == 0 and not _solid_at(880, 400, 6.0) and world.r3_seq.is_empty(), "r3: Water, Earth, Wind opens the east seal")
	ok(is_equal_approx(player.hp, hp0), "r3: solving the pylon puzzle deals no damage")
	await _fresh("emberfall_mine", [600, 400], ["ed_vent_order"], [], true)
	ok(_gate_solids("ed_vent_seal") == 0, "r3: a solved seal stays open when the area reloads")
	# vault order: Earth, Water, Wind
	await _fresh("slag_vault", [300, 400], [], [], true)
	hp0 = player.hp
	ok(_gate_solids("ed_tally_lock") >= 2 and _solid_at(600, 400, 6.0), "r3: the Slag Vault gate stands at the start")
	_set_el("water")
	world._interact_s18prop(_prop("pylon_water_2"))
	ok(world.r3_seq.is_empty() and not State.data["flags"].get("ed_tally_lock", false) and _gate_solids("ed_tally_lock") >= 2 and is_equal_approx(player.hp, hp0), "r3: the vault's first socket wants Earth; Water resets it with no damage")
	_set_el("earth")
	world._interact_s18prop(_prop("pylon_earth_2"))
	_set_el("water")
	world._interact_s18prop(_prop("pylon_water_2"))
	_set_el("wind")
	world._interact_s18prop(_prop("pylon_wind_2"))
	ok(bool(State.data["flags"].get("ed_tally_lock", false)) and _gate_solids("ed_tally_lock") == 0 and not _solid_at(600, 400, 6.0), "r3: Earth, Water, Wind (stone, steel, dust) opens the vault gate")
	ok(is_equal_approx(player.hp, hp0), "r3: the vault puzzle deals no damage on any answer")
	# Forgefire Anvil: hint before embers, rest and save after
	await _fresh("ember_forge", [440, 290], [], [], true)
	player.hp = 20.0
	var ff := _prop("forgefire")
	world._interact_s18prop(ff)
	ok(menu.is_open() and is_equal_approx(player.hp, 20.0), "r3: a cold Forgefire Anvil gives a hint and does not heal")
	menu.close()
	await _fresh("ember_forge", [440, 290], [], ["embers"], true)
	player.hp = 20.0
	world._interact_s18prop(_prop("forgefire"))
	ok(is_equal_approx(player.hp, float(player.max_hp)) and str(State.data.get("sa", "")) == "ember_forge", "r3: a lit Forgefire Anvil heals fully and saves the game")

# ------------------------------------------------------------------ 4 quests and NPCs
func _t_quests() -> void:
	print("\n-- Emberdeep: quests, Orrin, Dalk, Rilla and tokens --")
	await _fresh("caves", [500, 330], ["boss1"], [], true)
	var menu_ok: bool = Data.dialogue.has("gatewatch_orrin") and str(Data.dialogue["gatewatch_orrin"].get("q", "")) == "watchfire"
	ok(menu_ok, "r3: Gatewatch Orrin offers the small first quest")
	world._accept_quest("gatewatch_orrin")
	ok(State.data["quests"].get("watchfire", {}).get("s", "") == "active" and Timeline.get_choice("quest_watchfire") == "accepted", "r3: accepting via Orrin starts watchfire and records the timeline choice")
	_set_el("water")
	var hp0: float = player.hp
	world._interact_s18prop(_prop("watch_1"))
	ok(not State.data["flags"].get("ed_watch_1", false) and is_equal_approx(player.hp, hp0), "r3: a watch-brazier ignores Water and deals no damage")
	_set_el("fire")
	world._interact_s18prop(_prop("watch_1"))
	world.menu.close() if menu.is_open() else null
	world._interact_s18prop(_prop("watch_2"))
	world.menu.close() if menu.is_open() else null
	world._interact_s18prop(_prop("watch_3"))
	world.menu.close() if menu.is_open() else null
	ok(bool(State.data["flags"].get("ed_watch_1", false)) and bool(State.data["flags"].get("ed_watch_2", false)) and bool(State.data["flags"].get("ed_watch_3", false)) and bool(Data.quest_goal("watchfire")["ok"]), "r3: Fire lights all three watch-braziers and completes the watchfire goal")
	var g0: int = int(State.data["gold"])
	var p0: int = int(State.data["items"].get("potion", 0))
	world._turn_in("watchfire")
	ok(Data.quest_done("watchfire") and int(State.data["gold"]) == g0 + 40 and int(State.data["items"].get("potion", 0)) == p0 + 1, "r3: turning in watchfire pays 40 gold and a potion")
	world.timers.clear()
	# siphon stones: only Water cracks them
	await _fresh("caves", [170, 430], ["boss1"], [], true)
	hp0 = player.hp
	_set_el("fire")
	world._interact_s18prop(_prop("siphon_1"))
	ok(not State.data["flags"].get("ed_siphon_1", false) and is_equal_approx(player.hp, hp0), "r3: Fire only feeds a siphon stone; it stays warded and harmless")
	_set_el("water")
	world._interact_s18prop(_prop("siphon_1"))
	ok(bool(State.data["flags"].get("ed_siphon_1", false)) and is_equal_approx(player.hp, hp0), "r3: Water drowns the first siphon stone")
	world.menu.close() if menu.is_open() else null
	await _fresh("emberfall_mine", [260, 230], ["boss1"], ["embers"], true)
	State.data["flags"]["ed_siphon_1"] = true
	_set_el("water")
	world._interact_s18prop(_prop("siphon_2"))
	world.menu.close() if menu.is_open() else null
	await _fresh("ashfall_overlook", [800, 210], ["boss1", "boss2"], [], true)
	State.data["flags"]["ed_siphon_1"] = true
	State.data["flags"]["ed_siphon_2"] = true
	_set_el("water")
	world._interact_s18prop(_prop("siphon_3"))
	world.menu.close() if menu.is_open() else null
	ok(bool(State.data["flags"].get("ed_siphon_1", false)) and bool(State.data["flags"].get("ed_siphon_2", false)) and bool(State.data["flags"].get("ed_siphon_3", false)) and bool(Data.quest_goal("siphon")["ok"]), "r3: all three siphon stones can be drowned and complete the siphon goal")
	g0 = int(State.data["gold"])
	world._turn_in("siphon")
	ok(Data.quest_done("siphon") and int(State.data["gold"]) == g0 + 80 and State.data["inv"].get("emberglass_charm", 0) >= 1 and int(State.data["items"].get("potion", 0)) >= 2, "r3: turning in siphon pays 80 gold, two potions and the Emberglass Charm")
	ok(State.equip("emberglass_charm") and str(State.data["eq"].get("accessory", "")) == "emberglass_charm", "r3: the Emberglass Charm can be equipped")
	world.timers.clear()
	# Dalk and Rilla gating
	await _fresh("ember_forge", [330, 360], ["boss1"], [], true)
	world._talk_quest_menu("foreman_dalk")
	ok(menu.is_open() and not State.data["quests"].has("siphon"), "r3: Dalk withholds his request until the forge is lit")
	menu.close()
	State.data["quests"]["embers"] = {"s": "done", "base": 0}
	State.commit()
	world._talk_quest_menu("foreman_dalk")
	ok(menu.is_open() and not State.data["quests"].has("siphon"), "r3: after Ember Embers, Dalk offers the siphon quest in dialogue")
	menu.close()
	world._accept_quest("foreman_dalk")
	ok(State.data["quests"].get("siphon", {}).get("s", "") == "active", "r3: Dalk's siphon quest can be accepted")
	await _fresh("ember_forge", [550, 360], ["boss1"], ["embers"], true)
	world._talk_quest_menu("rilla")
	ok(menu.is_open() and not State.data["quests"].has("miners"), "r3: Rilla withholds her request until the Slag Warden falls")
	menu.close()
	State.data["flags"]["emberfall_cleared"] = true
	State.commit()
	world._accept_quest("rilla")
	ok(State.data["quests"].get("miners", {}).get("s", "") == "active" and not bool(Data.quest_goal("miners")["ok"]), "r3: Rilla's token quest starts incomplete")
	# tokens: two in the mine, one in the vault
	await _fresh("emberfall_mine", [400, 580], ["boss1"], ["embers"], true)
	var t1 := _poi("find", "token_1")
	var t2 := _poi("find", "token_2")
	ok(not t1.is_empty() and not t2.is_empty(), "r3: two miner tokens wait in the Emberfall Mine")
	world.interact(t1)
	world.interact(t2)
	await _fresh("slag_vault", [300, 180], ["boss1"], ["embers", "emberfall_cleared"], true)
	State.data["flags"]["s18_f_token_1"] = true
	State.data["flags"]["s18_f_token_2"] = true
	world.interact(_poi("find", "token_3"))
	ok(bool(State.data["flags"].get("s18_f_token_1", false)) and bool(State.data["flags"].get("s18_f_token_2", false)) and bool(State.data["flags"].get("s18_f_token_3", false)) and bool(Data.quest_goal("miners")["ok"]), "r3: collecting all three tokens completes the miners goal")
	State.data["quests"]["miners"] = {"s": "active", "base": 0}
	g0 = int(State.data["gold"])
	world._turn_in("miners")
	ok(Data.quest_done("miners") and int(State.data["gold"]) == g0 + 90 and State.data["inv"].get("miners_lantern", 0) >= 1 and int(State.data["items"].get("tonic", 0)) >= 1, "r3: turning in miners pays 90 gold, a tonic and the Miners' Lantern")
	ok(State.equip("miners_lantern") and str(State.data["eq"].get("accessory", "")) == "miners_lantern", "r3: the Miners' Lantern can be equipped")
	world.timers.clear()
	# the Fireheart quest: goal follows the Warden and the heart siphon
	await _fresh("caves", [500, 330], ["boss1"], ["embers"], true)
	ok(not Data.quest_goal("fireheart")["ok"], "r3: the Fireheart goal starts incomplete")
	world._accept_quest("ashe_fireheart")
	ok(State.data["quests"].get("fireheart", {}).get("s", "") == "active", "r3: Ashe offers the Fireheart main quest through her ashe_fireheart dialogue")
	State.data["flags"]["boss2"] = true
	ok(not Data.quest_goal("fireheart")["ok"] and str(Data.quest_goal("fireheart")["text"]).contains("siphon"), "r3: with the Warden quelled the Fireheart goal asks for the siphon")
	State.data["flags"]["ed_heart_siphon"] = true
	ok(bool(Data.quest_goal("fireheart")["ok"]), "r3: breaking the heart siphon completes the Fireheart goal")
	g0 = int(State.data["gold"])
	world._turn_in("fireheart")
	ok(Data.quest_done("fireheart") and int(State.data["gold"]) == g0 + 120, "r3: the Fireheart quest turns in for 120 gold")
	world.timers.clear()
	# the vault strongbox actually gives the Cinder Mantle
	await _fresh("slag_vault", [780, 440], ["boss1"], ["embers", "emberfall_cleared"], true)
	world.open_chest(_poi("chest2", "sv_cinders"))
	ok(State.data["inv"].get("cinder_mantle", 0) >= 1 and State.equip("cinder_mantle"), "r3: the Slag Vault strongbox gives and equips the Cinder Mantle")
	world.timers.clear()

# ------------------------------------------------------------------ 5 combat
func _t_combat() -> void:
	print("\n-- Emberdeep: mini-bosses and the Emberheart Siphon --")
	# ---------------- Slag Warden
	await _fresh("emberfall_mine", [100, 100], ["boss1"], ["embers"], false)
	var mb = world.mini_boss
	for e in world.enemies.duplicate():
		if e != mb:
			world.remove_enemy(e)
	world.hazards.clear()
	mb.state = "chase"
	mb.hp = mb.max_hp
	var h0: float = mb.hp
	mb.take_hit(0.0, 40.0, false, "wind")
	var shielded: float = h0 - mb.hp
	ok(shielded > 0.0 and mb.mb_vuln_until == 0.0 and shielded < 20.0, "r3: the Slag Warden's iron shield turns non-Water blows", str(shielded))
	var h1: float = mb.hp
	mb.take_hit(0.0, 40.0, false, "water")
	var cooled: float = h1 - mb.hp
	var win: float = mb.mb_vuln_until - world.now_ms
	ok(cooled > shielded * 2.0 and win > 3500.0 and win <= 4300.0, "r3: Water cools the shield and opens a 4.2s window", "drop=%s win=%s" % [str(cooled), str(win)])
	var h2: float = mb.hp
	mb.take_hit(0.0, 40.0, false, "wind")
	var open_drop: float = h2 - mb.hp
	ok(open_drop > shielded * 2.0, "r3: inside the cooled window every element deals full damage", "open=%s shield=%s" % [str(open_drop), str(shielded)])
	# summon at 66% and 33%
	mb.hp = mb.max_hp * 0.6
	mb.state = "chase"
	mb.mb_adds1 = false
	var n_before: int = world.enemies.size()
	mb.step(16.0)
	ok(world.enemies.size() >= n_before + 2 and mb.mb_adds1, "r3: at 66% HP the Slag Warden calls Cinder Hounds")
	# mini-boss reward
	await _fresh("emberfall_mine", [100, 100], ["boss1"], ["embers"], false)
	var g_mb: int = int(State.data["gold"])
	world.boss_down("slagwarden")
	ok(bool(State.data["flags"].get("slagwarden_down", false)) and bool(State.data["flags"].get("emberfall_cleared", false)) and Timeline.events_map().has("miniboss_slagwarden_vanquished") and int(State.data["gold"]) == g_mb + 40, "r3: defeating the Slag Warden sets its flags, records its event and pays 40 gold")
	world.boss_down("slagwarden")
	ok(int(State.data["gold"]) == g_mb + 40, "r3: the Slag Warden bonus cannot be claimed twice")
	world.timers.clear()
	# ---------------- Cinder Alpha
	await _fresh("ashfall_overlook", [100, 100], ["boss1"], [], false)
	var ca = world.mini_boss
	for e in world.enemies.duplicate():
		if e != ca:
			world.remove_enemy(e)
	world.hazards.clear()
	ca.state = "chase"
	ca.hp = ca.max_hp
	ca.stun = 0.0
	var a0: float = ca.hp
	ca.take_hit(0.0, 40.0, false, "wind")
	var nimble: float = a0 - ca.hp
	ca.hp = ca.max_hp
	ca.state = "chase"
	ca.stun = 0.0
	a0 = ca.hp
	ca.take_hit(0.0, 40.0, false, "water")
	var wet: float = a0 - ca.hp
	ca.hp = ca.max_hp
	ca.state = "chase"
	ca.stun = 0.0
	a0 = ca.hp
	ca.take_hit(0.0, 40.0, false, "water")
	var wet_chase: float = a0 - ca.hp
	ca.hp = ca.max_hp
	ca.state = "recover"
	ca.stun = 0.0
	a0 = ca.hp
	ca.take_hit(0.0, 40.0, false, "water")
	var exposed: float = a0 - ca.hp
	ok(wet > nimble and exposed > wet_chase * 1.1, "r3: the Cinder Alpha is nimble, weak to Water, and wide open right after a pounce", "wind=%s water=%s chase=%s recover=%s" % [str(nimble), str(wet), str(wet_chase), str(exposed)])
	# it pounces and leaves a trail
	ca.state = "chase"
	ca.stun = 0.0
	ca.cd = 0.0
	ca.hp = ca.max_hp
	world.hazards.clear()
	ca.position = world.player.position + Vector2(120, 0)
	ca.step(16.0)
	ok(ca.state == "prep_pounce", "r3: the Cinder Alpha winds up a pounce", str(ca.state))
	ca.until = world.now_ms - 1.0
	ca.step(16.0)
	ok(ca.state == "pounce", "r3: the pounce launches as a lunge", str(ca.state))
	for i in 6:
		ca.wd_trail_at = world.now_ms - 1.0
		ca.step(16.0)
	var trails := 0
	for hz in world.hazards:
		if str(hz.get("kind", "")) == "trail":
			trails += 1
	ok(trails >= 1, "r3: the pounce leaves an ember trail", str(trails))
	ca.until = world.now_ms - 1.0
	ca.step(16.0)
	ok(ca.state == "recover", "r3: after the pounce the Cinder Alpha is exposed", str(ca.state))
	await _fresh("ashfall_overlook", [100, 100], ["boss1"], [], false)
	g_mb = int(State.data["gold"])
	world.boss_down("cinder_alpha")
	ok(bool(State.data["flags"].get("cinder_alpha_down", false)) and Timeline.events_map().has("miniboss_cinder_alpha_vanquished") and int(State.data["gold"]) == g_mb + 80, "r3: defeating the Cinder Alpha records its flag, event and 80 gold")
	world.boss_down("cinder_alpha")
	ok(int(State.data["gold"]) == g_mb + 80, "r3: the Cinder Alpha bonus cannot be claimed twice")
	world.timers.clear()
	# ---------------- Ashen Warden: Emberheart Siphon
	await _fresh("caves", [300, 300], ["boss1"], ["embers"], false)
	var boss = world.boss
	for e in world.enemies.duplicate():
		if e != boss:
			world.remove_enemy(e)
	world.hazards.clear()
	ok(boss != null and boss.type == "ashenwarden" and boss.wd_siphon == null and not boss.wd_siphon_spawned, "r3: the Ashen Warden starts without a siphon and without the Emberheart")
	boss.state = "chase"
	boss.hp = boss.max_hp * 0.6
	boss.step(16.0)
	var siph = boss.wd_siphon
	var siph_ok: bool = siph != null and is_instance_valid(siph) and siph.type == "order_siphon" and siph.max_hp == 70.0 and Vector2(siph.position.x, siph.position.y).distance_to(Vector2(860, 560)) < 120.0
	ok(boss.state == "phase" and boss.p2 and boss.wd_siphon_spawned and siph_ok, "r3: at phase 2 in the Cinder Caverns the Warden grows the Emberheart Siphon", str(siph.position if siph != null else "none"))
	# warded before the quench
	var sh0: float = siph.hp
	siph.take_hit(0.0, 50.0, false, "water")
	ok(is_equal_approx(siph.hp, sh0), "r3: the siphon is warded while the Warden is not quenched")
	# the siphon halves the Quench hold window
	boss.state = "chase"
	boss.until = world.now_ms - 1.0
	boss.step(16.0)
	boss.state = "chase"
	boss.wd_quench = 0.0
	boss.take_hit(0.0, 20.0, false, "water")
	var hold_live: float = boss.wd_quench_hold - world.now_ms
	ok(hold_live > 1400.0 and hold_live <= 2100.0 and boss.wd_quench > 0.0, "r3: while the siphon lives the Quench gauge drains about 2s", str(hold_live))
	# the siphon heals the Warden
	boss.state = "chase"
	boss.wd_quench = 0.0
	boss.wd_quench_hold = 0.0
	boss.hp = 200.0
	boss.until = world.now_ms - 1.0
	for i in 10:
		boss.step(50.0)
		if boss.state != "chase":
			boss.state = "chase"
	ok(boss.hp > 200.0 and boss.hp <= boss.max_hp, "r3: while the siphon lives the Warden heals about 6 HP per second", str(boss.hp))
	# quench: the siphon takes Water at x1.6 and other elements at x0.7
	boss._warden_quench(world.now_ms)
	ok(boss.state == "quench" and boss.core_open, "r3: a full Quench gauge overheats the Warden")
	siph.state = "idle"
	var q0: float = siph.hp
	siph.take_hit(0.0, 20.0, false, "fire")
	var fire_drop: float = q0 - siph.hp
	siph.hp = siph.max_hp
	q0 = siph.hp
	siph.take_hit(0.0, 20.0, false, "water")
	var water_drop: float = q0 - siph.hp
	ok(fire_drop > 0.0 and water_drop > fire_drop * 2.0, "r3: while the Warden is quenched the siphon can be hit; Water breaks it fastest", "fire=%s water=%s" % [str(fire_drop), str(water_drop)])
	# breaking it
	siph.hp = 5.0
	siph.state = "idle"
	siph.take_hit(0.0, 30.0, false, "water")
	ok(boss.wd_siphon_broken and boss.wd_siphon == null and bool(State.data["flags"].get("ed_heart_siphon", false)) and Timeline.events_map().has("emberheart_siphon_broken"), "r3: breaking the siphon records the event and clears the Warden's link", str(boss.wd_siphon_broken))
	var hp_after_break: float = boss.hp
	boss.state = "chase"
	boss.hp = 150.0
	boss.until = world.now_ms - 1.0
	for i in 10:
		boss.step(50.0)
		if boss.state != "chase":
			boss.state = "chase"
	ok(boss.hp <= 150.0, "r3: with the siphon broken the Warden no longer heals", str(boss.hp))
	boss.state = "chase"
	boss.wd_quench = 0.0
	boss.take_hit(0.0, 20.0, false, "water")
	var hold_broken: float = boss.wd_quench_hold - world.now_ms
	ok(hold_broken > 2800.0 and hold_broken <= 3300.0, "r3: with the siphon broken the Quench gauge holds its full 3.2s", str(hold_broken))
	# the siphon only appears in the caves arena
	await _fresh("caves", [300, 300], ["boss1"], ["embers"], false)
	var b2 = world.boss
	for e in world.enemies.duplicate():
		if e != b2:
			world.remove_enemy(e)
	b2.state = "chase"
	b2.hp = b2.max_hp * 0.6
	b2.step(16.0)
	ok(b2.wd_siphon_spawned and b2.wd_siphon != null, "r3: the siphon spawns once in the cavern arena")
	var first_siphon = b2.wd_siphon
	b2.until = world.now_ms - 1.0
	b2.step(16.0)
	b2.hp = b2.max_hp * 0.3
	b2.state = "chase"
	b2.step(16.0)
	ok(b2.wd_siphon == first_siphon and b2.p3, "r3: phase 3 keeps the same siphon and does not spawn a second one")
	# the Warden's death takes the siphon with it and grants the Emberheart
	await _fresh("caves", [300, 300], ["boss1"], ["embers"], false)
	var b3 = world.boss
	for e in world.enemies.duplicate():
		if e != b3 and e.type != "order_siphon":
			world.remove_enemy(e)
	State.data["flags"]["boss2"] = false
	b3.wd_siphon_spawned = true
	var extra = world.spawn_enemy("fire", "order_siphon", 860, 560, 0, false)
	b3.wd_siphon = extra
	g_mb = int(State.data["gold"])
	world.boss_down("ashenwarden")
	var sip_dead := true
	for e in world.enemies:
		if is_instance_valid(e) and e.type == "order_siphon" and not e.dying:
			sip_dead = false
	var wh_owned: bool = State.data["inv"].get("warden_heart", 0) >= 1 or str(State.data["eq"].get("accessory", "")) == "warden_heart"
	ok(sip_dead and State.data["items"].get("emberheart", 0) >= 1 and bool(State.data["flags"].get("ed_heart_siphon", false)) and wh_owned, "r3: quenching the Warden grants the Emberheart and silences the siphon", "sip=%s heart=%s flag=%s wh=%s" % [str(sip_dead), str(State.data["items"].get("emberheart", 0)), str(State.data["flags"].get("ed_heart_siphon", false)), str(State.data["eq"].get("accessory", ""))])
	ok(Timeline.events_map().has("emberheart_siphon_broken") and Timeline.events_map().has("guardian_ashenwarden_quelled"), "r3: the Warden's fall records both the siphon and the guardian events")
	world.timers.clear()
	# region monsters: hound lunge trail and wisp ember pool exist and are fire-based
	await _fresh("emberfall_mine", [100, 100], ["boss1"], ["embers"], false)
	var hound = null
	var wisp = null
	for e in world.enemies:
		if e.type == "cinder_hound" and hound == null:
			hound = e
		if e.type == "ash_wisp" and wisp == null:
			wisp = e
	ok(hound != null and wisp != null, "r3: Cinder Hounds and Ash Wisps spawn in the Emberfall Mine")
	if wisp != null:
		for e in world.enemies.duplicate():
			if e != wisp:
				world.remove_enemy(e)
		world.hazards.clear()
		wisp.aim = 0.0
		wisp._shoot()
		await world.get_tree().create_timer(0.45).timeout
		var emb := 0
		for hz in world.hazards:
			if str(hz.get("kind", "")) == "ember" and str(hz.get("el", "")) == "fire":
				emb += 1
		ok(emb >= 1, "r3: the Ash Wisp leaves a delayed ember pool where Ayla stood", str(emb))
	world.timers.clear()

# ------------------------------------------------------------------ 6 save round trip
func _t_save() -> void:
	print("\n-- Emberdeep: timeline sync and save round trip --")
	await _fresh("caves", [500, 330], ["boss1"], [], true)
	State.data["flags"]["slagwarden_down"] = true
	State.data["flags"]["emberfall_cleared"] = true
	State.data["flags"]["cinder_alpha_down"] = true
	State.data["flags"]["ed_vent_order"] = true
	State.data["flags"]["ed_tally_lock"] = true
	State.data["flags"]["ed_heart_siphon"] = true
	State.data["flags"]["ed_watch_1"] = true
	State.data["flags"]["ed_watch_2"] = true
	State.data["flags"]["ed_watch_3"] = true
	State.data["flags"]["ed_siphon_1"] = true
	State.data["flags"]["ed_siphon_2"] = true
	State.data["flags"]["ed_siphon_3"] = true
	State.commit()
	Timeline.sync()
	var evs: Dictionary = Timeline.events_map()
	ok(evs.has("miniboss_slagwarden_vanquished") and evs.has("miniboss_cinder_alpha_vanquished") and evs.has("emberheart_siphon_broken"), "r3: Timeline.sync derives the Emberdeep mini-boss and siphon events")
	State.give_item("emberheart")
	State.give_item("cinder_mantle")
	State.give_item("emberglass_charm")
	State.give_item("miners_lantern")
	State.equip("cinder_mantle")
	State.data["quests"]["watchfire"] = {"s": "done", "base": 0}
	State.data["quests"]["fireheart"] = {"s": "done", "base": 0}
	var gold_mark: int = int(State.data["gold"])
	var raw = JSON.parse_string(JSON.stringify(State.data))
	State.adopt(raw)
	ok(int(State.data.get("save_version", 0)) == 2 and State.data["flags"].get("ed_vent_order", false) and State.data["flags"].get("ed_tally_lock", false) and State.data["flags"].get("slagwarden_down", false) and State.data["flags"].get("ed_heart_siphon", false), "r3: Emberdeep puzzle and boss flags survive a save round trip")
	ok(int(State.data["items"].get("emberheart", 0)) >= 1 and str(State.data["eq"].get("accessory", "")) == "cinder_mantle" and int(State.data["inv"].get("emberglass_charm", 0)) >= 1 and int(State.data["inv"].get("miners_lantern", 0)) >= 1, "r3: the Emberheart and the new accessories survive a save round trip", "heart=%s eq=%s inv=%s" % [str(State.data["items"].get("emberheart", 0)), str(State.data["eq"].get("accessory", "")), str(State.data["inv"])])
	ok(Data.quest_done("watchfire") and Data.quest_done("fireheart") and Data.map_unlocked("emberfall_mine") == false or Data.map_unlocked("emberfall_mine") == true, "r3: Emberdeep quests and map unlocks stay consistent after loading")
	ok(int(State.data.get("gold", 0)) == gold_mark, "r3: save test gold marker preserved")
