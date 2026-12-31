extends Node
## Stage 43 tests: Region 2 The Sunken Reach. Tidewatch Landing, Bell Deeps and
## Saltwind Shallows; Tidebound Sentinel mini-boss; Drowned Bell boss (phases,
## Chorus jars, fire resist and earth shell); Region 2 quests (waterheart,
## tidewatch, locket, bells), NPCs, interactables, regions monsters, the
## Tidecaller Crest water special, timeline events and save compatibility.
## Runs the real game (Main.tscn) headless.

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
	print("\n==== STAGE 43 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "tidewatch", sp = null, flags: Array = [], quests: Array = [], clear_enemies: bool = true) -> void:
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

func _goto(area: String, sp = null, clear_enemies: bool = true) -> void:
	if menu.is_open():
		menu.close()
	world.timers.clear()
	world.load_area(area, sp)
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
		if kind == "find16" and str(o["def"]["id"]) == id:
			return o
	return {}

func _only_boss() -> void:
	for e in world.enemies.duplicate():
		if e != world.boss:
			world.remove_enemy(e)

func _run_all() -> void:
	await _t_data()
	await _t_travel()
	await _t_quests()
	await _t_combat()

# ------------------------------------------------------------------ 1 data
func _t_data() -> void:
	print("\n-- Region 2: data, world map and registered content --")
	ok(Data.areas.has("tidewatch") and Data.areas.has("bell_deeps") and Data.areas.has("saltwind") and Data.areas.size() == 17, "r2: three Region 2 areas exist and areas total 17", str(Data.areas.size()))
	ok(Data.map_nodes.size() == 17 and Data.map_links.size() == 16, "r2: legacy map has 17 nodes and 16 links matching all doors", "%d/%d" % [Data.map_nodes.size(), Data.map_links.size()])
	var reg: Dictionary = Data.world_region("r2_sunken")
	ok(str(reg.get("status", "")) == "implemented", "r2: The Sunken Reach is marked implemented on the world map")
	var loc_ok := true
	for lid in ["ruins", "tidewatch", "bell_deeps", "saltwind"]:
		if not bool(Data.world_location(lid).get("implemented", false)):
			loc_ok = false
	ok(loc_ok and Data.world_playable_count() == 14, "r2: four Region 2 locations are implemented; fourteen visible places are playable", str(Data.world_playable_count()))
	var lm_names: Array = []
	var r2_lm := 0
	for lm in Data.world_landmarks:
		lm_names.append(str(lm.get("name", "")))
		if str(lm.get("region", "")) == "r2_sunken":
			r2_lm += 1
	ok(lm_names.has("Broken Span") and lm_names.has("Saltwind Shallows") and lm_names.has("Tidewatch Beacon") and r2_lm == 6, "r2: three new landmarks bring the region to six", str(r2_lm))
	# doors and gates
	var ruins_doors := {}
	for d in Data.areas["ruins"].get("doors", []):
		ruins_doors[str(d["to"])] = d
	ok(ruins_doors.has("tidewatch") and ruins_doors.has("bell_deeps") and str(ruins_doors["bell_deeps"].get("req", "")) == "quest_pearls", "r2: ruins link to Tidewatch and to Bell Deeps (gated by quest_pearls)")
	var tw_doors := {}
	for d in Data.areas["tidewatch"].get("doors", []):
		tw_doors[str(d["to"])] = d
	ok(tw_doors.has("ruins") and tw_doors.has("saltwind") and str(tw_doors["saltwind"].get("req", "")) == "tide_heart", "r2: Tidewatch links back to ruins and gates Saltwind behind tide_heart")
	var sb_ok := false
	for d in Data.areas["bell_deeps"].get("doors", []):
		if str(d["to"]) == "ruins":
			sb_ok = true
	ok(sb_ok, "r2: Bell Deeps returns to the Sunken Ruins")
	# condition service and map locks
	State.data = State.default_data()
	State._migrate()
	ok(not Data.cond_met("quest_pearls") and not Data.map_unlocked("bell_deeps") and not Data.map_unlocked("saltwind"), "r2: Bell Deeps and Saltwind start locked")
	ok(Data.map_lock_note("bell_deeps") != "" and Data.map_lock_note("saltwind") != "", "r2: locked Region 2 places explain their requirement")
	State.data["quests"]["pearls"] = {"s": "done", "base": 0}
	ok(Data.cond_met("quest_pearls") and Data.map_unlocked("bell_deeps") and not Data.map_unlocked("saltwind"), "r2: three Tide Pearls unlock Bell Deeps but not Saltwind")
	State.data["flags"]["tide_heart"] = true
	ok(Data.map_unlocked("saltwind"), "r2: the Drowned Bell flag unlocks Saltwind")
	# items and gear
	var its_ok := true
	for iid in ["tidal_heart", "tidecaller_crest", "tidewatch_compass", "drowned_record", "hushed_bell", "tideglass_charm"]:
		if not Data.items.has(iid):
			its_ok = false
	ok(its_ok and str(Data.items["tideglass_charm"].get("t", "")) == "accessory", "r2: six new items exist and Tideglass Charm is an accessory")
	ok(Data.tex("gear/common/tideglass_charm") != null and Data.gear_has("tideglass_charm") and Data.gear_meta("barkmail", "tideglass_charm").size() > 0, "r2: Tideglass Charm has gear art for every armor")
	# enemies, frames and texture assets
	var en_ok := true
	for eid in ["drowned_echo", "bell_jelly", "reef_dasher", "salt_brute", "tidebound_sentinel", "drownedbell", "bell_jar"]:
		if not Data.types.has(eid):
			en_ok = false
	ok(en_ok, "r2: all Region 2 enemy types are registered")
	ok(Data.enemy_frames("drowned_echo", "water").size() > 0 and Data.enemy_frames("tidebound_sentinel", "water").size() > 0 and Data.enemy_frames("bell_jar", "water").size() > 0, "r2: regular and mini-boss enemy frames load")
	ok(Data.boss_frame_list("drownedbell", "m1", "idle").size() > 0 and Data.boss_frame_list("drownedbell", "m3", "def").size() > 0, "r2: Drowned Bell boss frames load from the wd atlas")
	var npc_tx := true
	for nid in ["bram_tidewatch", "dockmaster_fen", "nia"]:
		if Data.tex("npc_" + nid) == null or not Data.dialogue.has(nid) or not Data.NPC_BASE.has(nid):
			npc_tx = false
	ok(npc_tx, "r2: three new NPCs have sprites, dialogue and behaviour data")
	ok(PortraitArt.char_for_title("Bram Tidewatch") == "bram_tidewatch" and PortraitArt.char_for_title("Dockmaster Fen") == "dockmaster_fen" and PortraitArt.char_for_title("Nia") == "nia" and PortraitArt.CHARS.has("bram_tidewatch") and PortraitArt.CHARS.has("nia"), "r2: new NPCs map to portrait entries")
	# quests and timeline registrations
	var q_ok := Data.QUEST_IDS.size() == 17
	for qid in ["waterheart", "tidewatch", "locket", "bells"]:
		if not Data.QUEST_IDS.has(qid) or Data.quest_meta(qid).is_empty() or not Data.choice_defs.has("quest_" + qid):
			q_ok = false
	ok(q_ok and Data.PROMISE_QUESTS.size() == 6, "r2: four Region 2 quests registered; the six promise quests still gate the secret ending")
	var ev_ok := true
	for ev in ["quest_done_waterheart", "quest_done_tidewatch", "quest_done_locket", "quest_done_bells", "miniboss_tidebound_vanquished", "guardian_drowned_bell_quelled"]:
		if not Timeline.EVENT_DEFS.has(ev):
			ev_ok = false
	ok(ev_ok and str(Timeline.QUEST_CHOICE.get("waterheart", "")) == "quest_waterheart" and str(Timeline.QUEST_CHOICE.get("bells", "")) == "quest_bells", "r2: new timeline events and quest choices are registered")
	ok(str(Data.affinity_rules.get("quest_waterheart", {}).get("accepted", "")) == "ending_water", "r2: accepting the Drowned Bell quest feeds advisory water affinity")

# ------------------------------------------------------------------ 2 areas and travel
func _t_travel() -> void:
	print("\n-- Region 2: areas, POIs and door travel --")
	await _fresh("tidewatch", [400, 330], ["boss1", "boss2", "tide_heart"])
	ok(str(world.area.get("name", "")) == "Tidewatch Landing", "r2: Tidewatch Landing loads")
	var npc_ids: Array = []
	for n in world.npcs:
		npc_ids.append(str(n.npc_id))
	ok(npc_ids.has("bram_tidewatch") and npc_ids.has("dockmaster_fen") and npc_ids.has("nia") and world.npcs.size() == 3, "r2: Bram, Fen and Nia stand in Tidewatch", str(npc_ids))
	var po_ok := not _prop("tide_crate_2").is_empty() and not _prop("tidewatch_beacon").is_empty() and not _prop("tidewatch_bunkhouse").is_empty() and not _prop("tidewatch_dock").is_empty()
	ok(po_ok, "r2: Tidewatch crate, beacon, bunkhouse and dock points exist")
	ok(not _poi("chest2", "tw1").is_empty(), "r2: Tidewatch has its salvage chest")
	var tw_sign := false
	for o in world.pois:
		if str(o.get("kind", "")) == "sign" and str(o.get("title", "")) == "Tidewatch Salvage Board":
			tw_sign = true
	ok(tw_sign, "r2: Tidewatch salvage board sign exists")
	await _fresh("bell_deeps", [500, 300], ["boss1", "boss2"], ["pearls"], false)
	ok(str(world.area.get("name", "")) == "Bell Deeps", "r2: Bell Deeps loads")
	ok(world.mini_boss != null and world.mini_boss.type == "tidebound_sentinel", "r2: Tidebound Sentinel guards Bell Deeps")
	ok(world.boss != null and world.boss.type == "drownedbell" and world.boss.boss and world.boss.elm == "water", "r2: Drowned Bell boss spawns at the cistern")
	var foe_types := {}
	var foe_count := 0
	for e in world.enemies:
		if e != world.mini_boss and e != world.boss:
			foe_types[str(e.type)] = true
			foe_count += 1
	ok(foe_types.has("drowned_echo") and foe_types.has("bell_jelly") and foe_count == 6, "r2: Bell Deeps has six regular foes including echoes and bell jellies", "%d %s" % [foe_count, str(foe_types.keys())])
	ok(not _prop("small_bell_3").is_empty() and not _prop("small_bell_4").is_empty() and not _prop("bell_deeps_cistern").is_empty(), "r2: Bell Deeps bells and cistern points exist")
	ok(not _poi("chest2", "bd1").is_empty(), "r2: Bell Deeps cistern chest exists")
	await _fresh("saltwind", [300, 360], ["boss1", "boss2", "tide_heart"], [], false)
	ok(str(world.area.get("name", "")) == "Saltwind Shallows", "r2: Saltwind Shallows loads")
	var sfoes := {}
	for e in world.enemies:
		sfoes[str(e.type)] = true
	ok(sfoes.has("reef_dasher") and sfoes.has("bell_jelly") and sfoes.has("salt_brute") and sfoes.has("drowned_echo") and sfoes.size() == 4, "r2: Saltwind has all four new region monsters", str(sfoes.keys()))
	await _fresh("saltwind", [300, 360], ["boss1", "boss2", "tide_heart"], [], false)
	var vault := _poi("chest2", "sw_vault")
	ok(not vault.is_empty() and vault["c"].has("lock") and str(vault["c"]["lock"]["el"]) == "water" and str(vault["c"]["rew"].get("eq", "")) == "tideglass_charm", "r2: Tide Observers' Vault is a Water-locked chest holding Tideglass Charm")
	var f16 := _poi("find16", "saltwind_pearl_cave")
	ok(not f16.is_empty() and bool(f16.get("hid", false)), "r2: Saltwind pearl caves are a hidden find")
	ok(not _prop("tide_crate_3").is_empty() and not _prop("saltwind_tidepool").is_empty(), "r2: Saltwind crate and tide pool points exist")
	# door gating: ruins -> bell_deeps needs quest_pearls; ruins -> tidewatch is open
	await _fresh("ruins", [400, 330])
	player.position = Vector2(500, 644)
	await _frames(4)
	ok(world.area_id == "ruins" and not world.changing, "r2: Bell Deeps stair refuses entry before the pearls are delivered")
	State.data["quests"]["pearls"] = {"s": "done", "base": 0}
	State.commit()
	player.position = Vector2(400, 330)
	await _frames(2)
	player.position = Vector2(500, 644)
	await _frames(90)
	ok(world.area_id == "bell_deeps", "r2: with the pearls delivered, the ruins stair leads to Bell Deeps", str(world.area_id))
	await _fresh("ruins", [400, 330], ["boss1"])
	player.position = Vector2(985, 380)
	await _frames(90)
	ok(world.area_id == "tidewatch", "r2: the east ruins door leads to Tidewatch Landing", str(world.area_id))
	player = world.player
	# tidewatch -> saltwind gated by tide_heart
	await _fresh("tidewatch", [400, 330], ["boss1", "boss2"])
	player.position = Vector2(985, 520)
	await _frames(4)
	ok(world.area_id == "tidewatch" and not world.changing, "r2: Saltwind shallows stay closed before the Drowned Bell is quiet")
	State.data["flags"]["tide_heart"] = true
	State.commit()
	player.position = Vector2(400, 330)
	await _frames(2)
	player.position = Vector2(985, 520)
	await _frames(90)
	ok(world.area_id == "saltwind", "r2: after the Drowned Bell, Tidewatch opens the way to Saltwind", str(world.area_id))
	player = world.player

# ------------------------------------------------------------------ 3 quests
func _t_quests() -> void:
	print("\n-- Region 2: quests, NPCs and interactables --")
	# Tidewatch crate and beacon
	await _fresh("tidewatch", [400, 330], ["boss1", "boss2", "tide_heart"])
	var g0: int = int(State.data["gold"])
	var pc := _prop("tide_crate_2")
	world._interact_s18prop(pc)
	menu.close()
	ok(bool(State.data["flags"].get("tide_crate_2", false)) and int(State.data["gold"]) == g0 + 15, "r2: opening a marked crate sets its flag and gives 15 gold")
	var g1: int = int(State.data["gold"])
	world._interact_s18prop(pc)
	menu.close()
	ok(int(State.data["gold"]) == g1, "r2: a marked crate cannot be looted twice")
	var pb := _prop("tidewatch_beacon")
	player.el = "water"
	world._interact_s18prop(pb)
	menu.close()
	ok(not bool(State.data["flags"].get("tidewatch_beacon", false)), "r2: the beacon stays cold for a non-Fire element")
	player.el = "fire"
	world._interact_s18prop(pb)
	ok(bool(State.data["flags"].get("tidewatch_beacon", false)) and menu.is_open(), "r2: Fire relights the Tidewatch beacon")
	menu.close()
	# Water special without the crest
	await _fresh("village", [400, 330])
	ok(not Data.has_water_crest() and player.water_cone_specs().size() == 1, "r2: Tidal Wave has one crest before the Tidecaller Crest")
	# Sera: The Drowned Bell main quest
	await _fresh("ruins", [400, 330], ["boss1", "boss2"], ["pearls"])
	world.talk("sera")
	ok(menu.is_open(), "r2: Sera's topic menu opens once the pearls are done")
	menu.close()
	world._talk_quest_menu("sera_waterheart")
	ok(menu.is_open(), "r2: Sera offers The Drowned Bell after the pearls")
	world._accept_quest("sera_waterheart")
	menu.close()
	ok(State.data["quests"].get("waterheart", {}).get("s", "") == "active" and Timeline.get_choice("quest_waterheart") == "accepted", "r2: accepting waterheart starts it and records the timeline choice")
	ok(Data.quest_goal("waterheart")["ok"] == false, "r2: waterheart goal starts incomplete")
	State.data["flags"]["tide_heart"] = true
	ok(Data.quest_goal("waterheart")["ok"] == true, "r2: quelling the Drowned Bell completes the waterheart goal")
	var gold_before: int = int(State.data["gold"])
	world._turn_in("waterheart")
	menu.close()
	ok(Data.quest_done("waterheart") and Timeline.events_map().has("quest_done_waterheart"), "r2: waterheart turns in and records its event")
	ok(int(State.data["gold"]) == gold_before + 200 and int(State.data["items"].get("tidal_heart", 0)) == 1 and int(State.data["items"].get("tidecaller_crest", 0)) == 1, "r2: waterheart rewards 200 gold, Tidal Heart and Tidecaller Crest")
	ok(Data.has_water_crest() and player.water_cone_specs().size() == 2, "r2: the Tidecaller Crest adds one extra Tidal Wave crest")
	ok(int(Timeline.affinity()["scores"].get("ending_water", 0)) >= 1, "r2: waterheart raises water affinity")
	# Sera: small bells side quest (continue the same save)
	world._talk_quest_menu("sera_bells")
	ok(menu.is_open(), "r2: Sera offers the small bells topic after the Bell is quiet")
	world._accept_quest("sera_bells")
	menu.close()
	ok(State.data["quests"].get("bells", {}).get("s", "") == "active" and Data.quest_goal("bells")["ok"] == false, "r2: bells quest starts and its goal is incomplete")
	for bid in ["small_bell_1", "small_bell_2"]:
		var ob := _prop(bid)
		if not ob.is_empty():
			world._interact_s18prop(ob)
	ok(bool(State.data["flags"].get("small_bell_1", false)) and bool(State.data["flags"].get("small_bell_2", false)), "r2: two small bells in the ruins can be stilled")
	await _goto("bell_deeps", [500, 300], false)
	for bid in ["small_bell_3", "small_bell_4"]:
		var ob2 := _prop(bid)
		if not ob2.is_empty():
			world._interact_s18prop(ob2)
	ok(bool(State.data["flags"].get("small_bell_3", false)) and bool(State.data["flags"].get("small_bell_4", false)) and Data.quest_goal("bells")["ok"] == true, "r2: two small bells in Bell Deeps complete the bells goal")
	var tonic0: int = int(State.data["items"].get("tonic", 0))
	world._turn_in("bells")
	menu.close()
	ok(Data.quest_done("bells") and Timeline.events_map().has("quest_done_bells") and int(State.data["items"].get("hushed_bell", 0)) == 1 and int(State.data["items"].get("tonic", 0)) == tonic0 + 2, "r2: bells rewards the Hushed Bell and two tonics")
	# Fen: locket quest
	await _fresh("tidewatch", [400, 330])
	world.talk("dockmaster_fen")
	ok(menu.is_open(), "r2: Dockmaster Fen's topic menu opens")
	menu.close()
	world._talk_quest_menu("dockmaster_fen")
	ok(menu.is_open(), "r2: Fen offers the Tideworn Locket quest")
	world._accept_quest("dockmaster_fen")
	menu.close()
	ok(State.data["quests"].get("locket", {}).get("s", "") == "active" and Data.quest_goal("locket")["ok"] == false, "r2: locket quest starts incomplete")
	State.data["flags"]["s18_f_tide_locket"] = true
	ok(Data.quest_goal("locket")["ok"] == true, "r2: finding the Tideworn Locket completes the locket goal")
	var lg: int = int(State.data["gold"])
	world._turn_in("locket")
	menu.close()
	ok(Data.quest_done("locket") and Timeline.events_map().has("quest_done_locket") and int(State.data["gold"]) == lg + 40 and int(State.data["items"].get("drowned_record", 0)) == 1, "r2: locket rewards 40 gold and the Drowned Family Record")
	# Nia is a talkable non-quest NPC
	world.talk("nia")
	ok(menu.is_open(), "r2: Nia can be talked to")
	menu.close()
	world._talk_quest_menu("nia")
	ok(menu.is_open(), "r2: a quest-less NPC topic is safe")
	menu.close()
	# Bram: Tidewatch Rising gated behind the Drowned Bell
	await _fresh("tidewatch", [400, 330], ["boss1", "boss2"])
	world.talk("bram_tidewatch")
	ok(menu.is_open(), "r2: Bram's topic menu opens before the Bell")
	menu.close()
	world._talk_quest_menu("bram_tidewatch")
	ok(menu.is_open() and not State.data["quests"].has("tidewatch"), "r2: Bram withholds his request before the Drowned Bell is quiet")
	menu.close()
	State.data["flags"]["tide_heart"] = true
	State.commit()
	world._talk_quest_menu("bram_tidewatch")
	world._accept_quest("bram_tidewatch")
	menu.close()
	ok(State.data["quests"].get("tidewatch", {}).get("s", "") == "active" and Timeline.get_choice("quest_tidewatch") == "accepted", "r2: after the Bell, Bram offers and starts Tidewatch Rising")
	State.data["flags"]["tide_crate_1"] = true
	world._interact_s18prop(_prop("tide_crate_2"))
	menu.close()
	State.data["gold"] = 0
	await _goto("saltwind", [300, 360], false)
	world._interact_s18prop(_prop("tide_crate_3"))
	menu.close()
	ok(Data.quest_goal("tidewatch")["ok"] == false, "r2: three crates without the beacon are not enough")
	await _goto("tidewatch", [400, 330], false)
	player.el = "fire"
	world._interact_s18prop(_prop("tidewatch_beacon"))
	menu.close()
	ok(Data.quest_goal("tidewatch")["ok"] == true, "r2: three crates and a lit beacon complete Tidewatch Rising")
	var tg: int = int(State.data["gold"])
	var tp: int = int(State.data["items"].get("potion", 0))
	world._turn_in("tidewatch")
	menu.close()
	ok(Data.quest_done("tidewatch") and Timeline.events_map().has("quest_done_tidewatch") and int(State.data["gold"]) == tg + 70 and int(State.data["items"].get("tidewatch_compass", 0)) == 1 and int(State.data["items"].get("potion", 0)) == tp + 2, "r2: Tidewatch Rising rewards 70 gold, two potions and the compass")
	# vault chest gives the accessory and equips as gear
	await _fresh("saltwind", [300, 360], ["boss1", "boss2", "tide_heart"])
	await _frames(2)
	_clear_enemies()
	var vc := _poi("chest2", "sw_vault")
	player.el = "fire"
	world.open_chest(vc)
	menu.close()
	ok(not State.data["opened"].has("sw_vault"), "r2: the vault refuses a non-Water element")
	vc = _poi("chest2", "sw_vault")
	player.el = "water"
	world.open_chest(vc)
	menu.close()
	ok(bool(State.data["opened"].get("sw_vault", false)) and int(State.data["inv"].get("tideglass_charm", 0)) == 1, "r2: Water opens the vault and grants Tideglass Charm")
	ok(State.equip("tideglass_charm") and str(State.data["eq"].get("accessory", "")) == "tideglass_charm", "r2: Tideglass Charm can be equipped")
	player.refresh_gear()
	# hidden find in Saltwind
	var f16 := _poi("find16", "saltwind_pearl_cave")
	if not f16.is_empty():
		world._interact_find16(f16)
	ok(bool(State.data["flags"].get("s16_saltwind_pearl_cave", false)), "r2: the Saltwind pearl caves hidden find pays out")
	# timeline sync and save round trip
	State.give_item("hushed_bell")
	State.give_item("tidecaller_crest")
	State.data["quests"]["tidewatch"] = {"s": "done", "base": 0}
	State.data["flags"]["tidebound_down"] = true
	State.data["flags"]["tide_heart"] = true
	Timeline.sync()
	var evs := Timeline.events_map()
	ok(evs.has("miniboss_tidebound_vanquished") and evs.has("guardian_drowned_bell_quelled") and evs.has("quest_done_tidewatch"), "r2: Timeline.sync derives the new Region 2 events")
	State.commit()
	var gold_save: int = int(State.data["gold"])
	var raw = JSON.parse_string(JSON.stringify(State.data))
	State.adopt(raw)
	ok(int(State.data.get("save_version", 0)) == 2 and State.data["flags"].get("tide_heart", false) and int(State.data["items"].get("hushed_bell", 0)) >= 1 and Data.has_water_crest() and str(State.data["eq"].get("accessory", "")) == "tideglass_charm", "r2: Region 2 progress, items, crest and gear survive a save round trip")
	ok(int(State.data.get("gold", 0)) == gold_save, "r2: save test gold marker preserved")

# ------------------------------------------------------------------ 4 combat
func _t_combat() -> void:
	print("\n-- Region 2: combat, mini-boss and Drowned Bell --")
	# ---------------- Tidebound Sentinel
	await _fresh("bell_deeps", [100, 100], ["boss1", "boss2"], ["pearls"], false)
	var mb = world.mini_boss
	ok(mb != null and mb.type == "tidebound_sentinel" and not mb.boss, "r2: Tidebound Sentinel is a mini-boss (not a major boss)")
	for e in world.enemies.duplicate():
		if e != mb:
			world.remove_enemy(e)
	world.hazards.clear()
	mb.state = "chase"
	mb.hp = mb.max_hp
	var mh0: float = mb.hp
	mb.take_hit(0.0, 40.0, false, "wind")
	var shell_drop: float = mh0 - mb.hp
	ok(shell_drop > 0.0 and mb.mb_vuln_until == 0.0, "r2: the Sentinel's shell reduces non-Earth damage", str(shell_drop))
	var mh1: float = mb.hp
	mb.take_hit(0.0, 40.0, false, "earth")
	var earth_drop: float = mh1 - mb.hp
	var win_left: float = mb.mb_vuln_until - world.now_ms
	ok(earth_drop > shell_drop * 2.0 and win_left > 3000.0 and win_left <= 3700.0, "r2: Earth cracks the shell and opens a 3.6s vulnerable window", "drop=%s win=%s" % [str(earth_drop), str(win_left)])
	var mh2: float = mb.hp
	mb.take_hit(0.0, 40.0, false, "wind")
	var open_drop: float = mh2 - mb.hp
	ok(open_drop > shell_drop * 2.0, "r2: inside the open window all elements deal full damage", "open=%s shell=%s" % [str(open_drop), str(shell_drop)])
	# Sentinel mini-boss reward
	await _fresh("bell_deeps", [100, 100], ["boss1", "boss2"], ["pearls"], false)
	var g_mb: int = int(State.data["gold"])
	world.boss_down("tidebound_sentinel")
	ok(bool(State.data["flags"].get("tidebound_down", false)) and Timeline.events_map().has("miniboss_tidebound_vanquished") and int(State.data["gold"]) == g_mb + 60, "r2: defeating the Tidebound Sentinel records its flag, event and bonus gold")
	world.boss_down("tidebound_sentinel")
	ok(int(State.data["gold"]) == g_mb + 60, "r2: the Tidebound Sentinel bonus cannot be claimed twice")
	# ---------------- Drowned Bell: stats, resists and phases
	await _fresh("bell_deeps", [100, 100], ["boss1", "boss2"], ["pearls"], false)
	var boss = world.boss
	_only_boss()
	ok(boss != null and boss.type == "drownedbell" and boss.boss and boss.max_hp == 620.0 and boss.p2 == false and boss.p3 == false, "r2: the Drowned Bell spawns with 620 HP at phase 1")
	boss.state = "chase"
	boss.core_open = false
	boss.hp = boss.max_hp
	var b0: float = boss.hp
	boss.take_hit(0.0, 20.0, false, "wind")
	var wind_drop: float = b0 - boss.hp
	boss.hp = boss.max_hp
	b0 = boss.hp
	boss.take_hit(0.0, 20.0, false, "earth")
	var earth_b_drop: float = b0 - boss.hp
	boss.hp = boss.max_hp
	b0 = boss.hp
	boss.take_hit(0.0, 20.0, false, "fire")
	var fire_drop: float = b0 - boss.hp
	ok(earth_b_drop > wind_drop * 1.5, "r2: Earth is the Bell's weakness", "earth=%s wind=%s" % [str(earth_b_drop), str(wind_drop)])
	ok(fire_drop < wind_drop * 0.85, "r2: the Drowned Bell resists Fire", "fire=%s wind=%s" % [str(fire_drop), str(wind_drop)])
	# phase 2 transition and Chorus jars
	boss.hp = boss.max_hp * 0.65
	boss.state = "chase"
	boss.step(16.0)
	var jars: Array = []
	for e in world.enemies:
		if is_instance_valid(e) and e.type == "bell_jar" and not e.dying:
			jars.append(e)
	ok(boss.p2 and not boss.p3 and boss.state == "phase" and boss.bell_jars_spawned and jars.size() == 3, "r2: at 66% HP the Bell enters phase 2 and calls three Chorus jars", str(jars.size()))
	var ph_hp: float = boss.hp
	boss.take_hit(0.0, 80.0, false, "earth")
	ok(is_equal_approx(boss.hp, ph_hp), "r2: the Bell is immovable during its phase transition")
	# finish phase -> chorus armor
	boss.until = world.now_ms - 1.0
	boss.step(16.0)
	ok(boss.state == "chase", "r2: after the phase transition the Bell returns to the fight")
	boss.hp = boss.max_hp * 0.6
	boss.state = "chase"
	boss.core_open = false
	var ca: float = boss.hp
	boss.take_hit(0.0, 60.0, false, "wind")
	var armor_drop: float = ca - boss.hp
	for j in jars:
		if is_instance_valid(j) and not j.dying:
			j.take_hit(0.0, 999.0, true, "wind")
	boss.hp = boss.max_hp * 0.6
	boss.state = "chase"
	boss.core_open = false
	var cb: float = boss.hp
	boss.take_hit(0.0, 60.0, false, "wind")
	var chorus_drop: float = cb - boss.hp
	ok(armor_drop < chorus_drop * 0.5 and boss.bell_armor_broken, "r2: silencing the Chorus jars breaks the Bell's Chorus armor", "armor=%s open=%s" % [str(armor_drop), str(chorus_drop)])
	# phase 3 transition
	boss.hp = boss.max_hp * 0.32
	boss.state = "chase"
	boss.step(16.0)
	ok(boss.p2 and boss.p3 and boss.state == "phase", "r2: at 33% HP the Bell enters phase 3")
	boss.until = world.now_ms - 1.0
	boss.step(16.0)
	ok(boss.state == "chase", "r2: phase 3 returns to the fight")
	# attacks: toll, slam, ripple and tide
	player.position = Vector2(100, 100)
	boss.position = Vector2(500, 540)
	boss.state = "chase"
	boss.aim = 0.0
	world.hazards.clear()
	boss.atk = "toll"
	boss._bell_execute(world.now_ms, player)
	var toll_haz: int = world.hazards.size()
	ok(boss.state == "slam" and toll_haz > 0, "r2: Drowned Toll rings a bell shockwave and echo hazards", str(toll_haz))
	world.hazards.clear()
	boss.state = "chase"
	boss.atk = "slam"
	boss._bell_execute(world.now_ms, player)
	ok(boss.state == "slam" and world.hazards.size() > 0, "r2: Tidal Slam sends rows of water hazards")
	world.hazards.clear()
	world.shots.clear()
	boss.state = "chase"
	boss.atk = "ripple"
	boss._bell_execute(world.now_ms, player)
	ok(boss.state == "fan" and world.shots.size() >= 9, "r2: Ripple Fan fires a wide fan of slowing water shots", str(world.shots.size()))
	world.hazards.clear()
	boss.state = "chase"
	boss.atk = "tide"
	boss._bell_execute(world.now_ms, player)
	ok(boss.state == "tide" and world.hazards.size() >= 15, "r2: Tide Rain floods the arena in phase 3", str(world.hazards.size()))
	# boss death reward path
	await _fresh("bell_deeps", [100, 100], ["boss1", "boss2"], ["pearls"], false)
	var db = world.boss
	_only_boss()
	State.data["gold"] = 0
	db.hp = 1.0
	db._die()
	ok(bool(State.data["flags"].get("tide_heart", false)) and Timeline.events_map().has("guardian_drowned_bell_quelled") and int(State.data["items"].get("tidal_heart", 0)) == 1 and int(State.data["gold"]) == 220, "r2: the Drowned Bell's death grants 220 gold, Tidal Heart, flag and event", "gold=%s" % str(State.data["gold"]))
	world.boss_down("drownedbell")
	ok(int(State.data["gold"]) == 220, "r2: Drowned Bell rewards cannot be claimed twice")
	# ---------------- regular monster signatures
	await _fresh("bell_deeps", [300, 200], ["boss1", "boss2"], ["pearls"])
	world.timers.clear()
	var echo = world.spawn_enemy("water", "drowned_echo", 600.0, 300.0, 0, false)
	world.shots.clear()
	echo._shoot()
	var immediate: int = world.shots.size()
	world._run_timers(world.now_ms + 500.0)
	ok(immediate == 0 and world.shots.size() >= 1, "r2: Drowned Echo delays its echo bolt before firing", "immediate=%d after=%d" % [immediate, world.shots.size()])
	world.shots.clear()
	# Bell Jelly slows on its bell ring lunge
	var jelly = world.spawn_enemy("water", "bell_jelly", player.position.x + 20.0, player.position.y, 0, false)
	player.invul_until = 0.0
	player.dodge_until = 0.0
	player.jump_until = 0.0
	player.jump_lift = 0.0
	player.slow_until = 0.0
	jelly.state = "lunge"
	jelly.until = world.now_ms + 1000.0
	jelly.aim = 0.0
	jelly.velocity = Vector2.ZERO
	jelly.step(16.0)
	ok(player.slow_until > world.now_ms + 1000.0, "r2: Bell Jelly's ring slows Ayla when it lunges close", str(player.slow_until - world.now_ms))
	# Reef Dasher drops a wave hazard when it lunges
	await _fresh("saltwind", [300, 360], ["boss1", "boss2", "tide_heart"])
	var dash = world.spawn_enemy("water", "reef_dasher", player.position.x + 60.0, player.position.y, 0, false)
	dash.state = "windup"
	dash.aim = 0.0
	dash.until = world.now_ms - 1.0
	dash.cd = 0.0
	world.hazards.clear()
	dash.step(16.0)
	var has_wave := false
	for h in world.hazards:
		if str(h.get("kind", "")) == "wave":
			has_wave = true
	ok(dash.state == "lunge" and has_wave, "r2: Reef Dasher leaves a wave hazard as it lunges")
	# Salt Brute uses slam data and art
	var brute = world.spawn_enemy("water", "salt_brute", player.position.x + 100.0, player.position.y, 0, false)
	ok(brute.max_hp == 95.0 and Data.types["salt_brute"].has("slam") and not brute.frames.is_empty(), "r2: Salt Brute spawns with brute slam data and frames")
	# Bell Jar is stationary
	await _fresh("bell_deeps", [300, 400], ["boss1", "boss2"], ["pearls"])
	var jar = world.spawn_enemy("water", "bell_jar", 300.0, 300.0, 0, false)
	var jp: Vector2 = jar.position
	for i in 3:
		jar.step(100.0)
	ok(jar.position.distance_to(jp) < 0.01 and jar.velocity.length() < 0.01, "r2: a Bell Jar stays still")
