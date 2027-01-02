extends Node
## Stage 48 tests: Verdant Kingdom region registration, quest goals, NPC dialogue,
## choice definitions, World Tree flags and boss progression.
## Runs the real game (Main.tscn) headless.

var main = null
var world = null
var menu = null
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
	menu = main.menu
	world.intro_shown_this_session = true
	world.timers.clear()
	if menu.is_open():
		menu.close()
	await _run_all()
	print("\n==== STAGE 48 TESTS: %d passed, %d failed ====" % [passed, failed])
	for f in fails:
		print("  FAILED: " + str(f))
	await _frames(2)
	get_tree().quit(0 if failed == 0 else 1)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _reset_state() -> void:
	State.data = State.default_data()
	State._migrate()
	State.commit()

func ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  " + name)
	else:
		failed += 1
		var line := name + (" :: " + detail if detail != "" else "")
		fails.append(line)
		print("FAIL  " + line)

func _run_all() -> void:
	await _t_counts()
	await _t_quest_goals()
	await _t_npc_dialogue()
	await _t_choice_defs()
	await _t_affinity()
	await _t_boss_progression()
	await _t_world_tree_flags()
	await _t_timeline()

# ------------------------------------------------------------------ counts
func _t_counts() -> void:
	print("\n-- Stage 48: registration counts --")
	ok(Data.areas.size() == 33, "stage48: 33 areas registered", str(Data.areas.size()))
	ok(Data.QUEST_IDS.size() == 35, "stage48: 35 quests registered", str(Data.QUEST_IDS.size()))
	ok(Data.NPC_BASE.has("king_aerandor"), "stage48: Verdant Kingdom NPCs registered")
	ok(Data.areas.has("aeloria") and Data.areas.has("emerald_citadel"), "stage48: key areas exist")
	ok(Data.types.has("verdant_warden"), "stage48: boss type registered")
	var npc_ok := true
	for nid in ["king_aerandor", "elyndra", "lord_vaelthor", "greenwood_captain", "thorn_leader", "moss_scholar", "briar_commander", "grove_keeper"]:
		if not Data.NPC_BASE.has(nid) or not Data.dialogue.has(nid):
			npc_ok = false
	ok(npc_ok, "stage48: all eight Verdant NPCs have behaviour and dialogue")
	var area_ok := true
	for aid in ["aeloria", "thornhollow", "mossreach", "briarwatch", "forgotten_grove", "rootbound_catacombs", "emerald_citadel"]:
		if not Data.areas.has(aid):
			area_ok = false
	ok(area_ok, "stage48: all seven Verdant areas exist")
	var type_ok := true
	for tid in ["corrupted_forest_creature", "ancient_root_guardian", "forest_spirit", "ruin_protector", "hollow_treant", "emerald_sentinel", "verdant_warden"]:
		if not Data.types.has(tid):
			type_ok = false
	ok(type_ok, "stage48: all Verdant enemy types registered")

# ------------------------------------------------------------------ quest goals
func _t_quest_goals() -> void:
	print("\n-- Stage 48: quest goals --")
	var qids := ["vk_main", "vk_politics", "vk_grove", "vk_catacombs", "vk_thorn", "vk_moss", "vk_briar", "vk_citadel"]
	var all_ok := true
	for q in qids:
		var g = Data.quest_goal(q)
		if not (g is Dictionary) or not g.has("text") or not g.has("ok"):
			all_ok = false
	ok(all_ok, "stage48: every vk quest has a goal with text and ok", str(all_ok))
	# default incomplete
	ok(not bool(Data.quest_goal("vk_politics")["ok"]), "stage48: vk_politics goal starts incomplete")
	ok(not bool(Data.quest_goal("vk_grove")["ok"]), "stage48: vk_grove goal starts incomplete")
	ok(not bool(Data.quest_goal("vk_catacombs")["ok"]), "stage48: vk_catacombs goal starts incomplete")
	ok(not bool(Data.quest_goal("vk_thorn")["ok"]), "stage48: vk_thorn goal starts incomplete")
	ok(not bool(Data.quest_goal("vk_moss")["ok"]), "stage48: vk_moss goal starts incomplete")
	ok(not bool(Data.quest_goal("vk_briar")["ok"]), "stage48: vk_briar goal starts incomplete")
	# flags flip goals
	State.data["flags"]["council_resolved"] = true
	ok(bool(Data.quest_goal("vk_politics")["ok"]), "stage48: council_resolved completes vk_politics")
	State.data["flags"]["grove_inscriptions"] = true
	ok(bool(Data.quest_goal("vk_grove")["ok"]), "stage48: grove_inscriptions completes vk_grove")
	State.data["flags"]["catacombs_cleared"] = true
	ok(bool(Data.quest_goal("vk_catacombs")["ok"]), "stage48: catacombs_cleared completes vk_catacombs")
	State.data["flags"]["thorn_hunt_done"] = true
	ok(bool(Data.quest_goal("vk_thorn")["ok"]), "stage48: thorn_hunt_done completes vk_thorn")
	State.data["flags"]["moss_knowledge"] = true
	ok(bool(Data.quest_goal("vk_moss")["ok"]), "stage48: moss_knowledge completes vk_moss")
	State.data["flags"]["briar_defended"] = true
	ok(bool(Data.quest_goal("vk_briar")["ok"]), "stage48: briar_defended completes vk_briar")
	State.data["flags"]["verdant_warden_down"] = true
	ok(bool(Data.quest_goal("vk_main")["ok"]) and bool(Data.quest_goal("vk_citadel")["ok"]), "stage48: verdant_warden_down completes vk_main and vk_citadel")

# ------------------------------------------------------------------ NPC dialogue
func _t_npc_dialogue() -> void:
	print("\n-- Stage 48: NPC dialogue --")
	var npcs := {
		"king_aerandor": "vk_main",
		"elyndra": "vk_citadel",
		"lord_vaelthor": "vk_politics",
		"greenwood_captain": "vk_catacombs",
		"thorn_leader": "vk_thorn",
		"moss_scholar": "vk_moss",
		"briar_commander": "vk_briar",
		"grove_keeper": "vk_grove",
	}
	var ok_all := true
	for nid in npcs.keys():
		var d = Data.dialogue.get(nid, {})
		if not (d is Dictionary) or str(d.get("who", "")) == "" or str(d.get("q", "")) != str(npcs[nid]):
			ok_all = false
	ok(ok_all, "stage48: all eight NPCs have dialogue with who and quest link", str(ok_all))
	for nid in npcs.keys():
		var d = Data.dialogue[nid]
		ok(d.get("offer", []).size() >= 1 and d.get("active", []).size() >= 1 and d.get("done", []).size() >= 1, "stage48: " + nid + " has offer/active/done lines")
	# lore base
	var lore_ok := true
	for nid in npcs.keys():
		if not Data.LORE_BASE.has(nid):
			lore_ok = false
	ok(lore_ok, "stage48: all eight NPCs have lore base")

# ------------------------------------------------------------------ choice defs
func _t_choice_defs() -> void:
	print("\n-- Stage 48: choice definitions --")
	var all_ok := true
	for q in ["vk_main", "vk_politics", "vk_grove", "vk_catacombs", "vk_thorn", "vk_moss", "vk_briar", "vk_citadel"]:
		var cid: String = "quest_" + q
		if not Data.choice_defs.has(cid):
			all_ok = false
		else:
			var cd = Data.choice_defs[cid]
			if not (cd.get("options", []) as Array).has("accepted"):
				all_ok = false
	ok(all_ok, "stage48: all vk quests have choice_defs with accepted option", str(all_ok))
	# timeline quest choice mapping
	var tl_ok := true
	for q in ["vk_main", "vk_politics", "vk_grove", "vk_catacombs", "vk_thorn", "vk_moss", "vk_briar", "vk_citadel"]:
		if str(Timeline.QUEST_CHOICE.get(q, "")) != "quest_" + q:
			tl_ok = false
	ok(tl_ok, "stage48: Timeline quest choice mapping covers all vk quests")

# ------------------------------------------------------------------ affinity
func _t_affinity() -> void:
	print("\n-- Stage 48: affinity rules --")
	var all_ok := true
	for q in ["vk_main", "vk_politics", "vk_grove", "vk_catacombs", "vk_thorn", "vk_moss", "vk_briar", "vk_citadel"]:
		var cid: String = "quest_" + q
		if not Data.affinity_rules.has(cid):
			all_ok = false
		elif str(Data.affinity_rules[cid].get("accepted", "")) != "ending_earth":
			all_ok = false
	ok(all_ok, "stage48: all vk quests feed ending_earth affinity on accept")

# ------------------------------------------------------------------ boss progression
func _t_boss_progression() -> void:
	print("\n-- Stage 48: boss progression --")
	# Hollow Treant
	_reset_state()
	var g0: int = int(State.data["gold"])
	world.boss_down("hollow_treant")
	ok(bool(State.data["flags"].get("hollow_treant_down", false)), "stage48: hollow_treant sets its down flag")
	ok(bool(State.data["flags"].get("grove_inscriptions", false)) and bool(State.data["flags"].get("catacombs_cleared", false)) and bool(State.data["flags"].get("thorn_hunt_done", false)), "stage48: Hollow Treant sets grove/catacombs/thorn flags")
	ok(int(State.data["gold"]) == g0 + 60, "stage48: Hollow Treant pays 60 gold", str(State.data["gold"]))
	ok(Timeline.events_map().has("miniboss_hollow_treant_vanquished"), "stage48: Hollow Treant records its event")
	world.boss_down("hollow_treant")
	ok(int(State.data["gold"]) == g0 + 60, "stage48: Hollow Treant bonus cannot be claimed twice")
	# Emerald Sentinel
	_reset_state()
	g0 = int(State.data["gold"])
	world.boss_down("emerald_sentinel")
	ok(bool(State.data["flags"].get("emerald_sentinel_down", false)), "stage48: emerald_sentinel sets its down flag")
	ok(bool(State.data["flags"].get("moss_knowledge", false)) and bool(State.data["flags"].get("briar_defended", false)) and bool(State.data["flags"].get("council_resolved", false)), "stage48: Emerald Sentinel sets moss/briar/council flags")
	ok(int(State.data["gold"]) == g0 + 70, "stage48: Emerald Sentinel pays 70 gold", str(State.data["gold"]))
	ok(Timeline.events_map().has("miniboss_emerald_sentinel_vanquished"), "stage48: Emerald Sentinel records its event")
	world.boss_down("emerald_sentinel")
	ok(int(State.data["gold"]) == g0 + 70, "stage48: Emerald Sentinel bonus cannot be claimed twice")
	# Verdant Warden
	_reset_state()
	g0 = int(State.data["gold"])
	world.boss_down("verdant_warden")
	ok(bool(State.data["flags"].get("verdant_warden_down", false)), "stage48: verdant_warden sets its down flag")
	ok(bool(State.data["flags"].get("world_tree_awakened", false)), "stage48: Verdant Warden awakens the World Tree")
	ok(int(State.data["items"].get("verdant_crown", 0)) >= 1 or int(State.data["inv"].get("verdant_crown", 0)) >= 1, "stage48: Verdant Warden grants the Verdant Crown")
	ok(int(State.data["gold"]) == g0 + 200, "stage48: Verdant Warden pays 200 gold", str(State.data["gold"]))
	ok(Timeline.events_map().has("guardian_verdant_warden_quelled"), "stage48: Verdant Warden records its event")
	ok(Timeline.events_map().has("world_tree_awakened"), "stage48: World Tree awakening recorded")
	world.boss_down("verdant_warden")
	ok(int(State.data["gold"]) == g0 + 200, "stage48: Verdant Warden bonus cannot be claimed twice")

# ------------------------------------------------------------------ world tree flags
func _t_world_tree_flags() -> void:
	print("\n-- Stage 48: World Tree flags --")
	_reset_state()
	ok(not bool(State.data["flags"].get("world_tree_awakened", false)), "stage48: World Tree starts dormant")
	State.data["flags"]["verdant_warden_down"] = true
	State.commit()
	# goal reflects
	ok(bool(Data.quest_goal("vk_main")["ok"]) and bool(Data.quest_goal("vk_citadel")["ok"]), "stage48: World Tree flag drives vk_main/vk_citadel goals")
	# aeloria has World Tree sign
	var a = Data.areas.get("aeloria", {})
	var has_wt_sign := false
	for s in a.get("signs", []):
		if str(s.get("label", "")) == "World Tree":
			has_wt_sign = true
	ok(has_wt_sign, "stage48: Aeloria has the World Tree sign")
	# aeloria doors include village
	var door_ok := false
	for d in a.get("doors", []):
		if str(d.get("to", "")) == "village":
			door_ok = true
	ok(door_ok, "stage48: Aeloria links back to the village")

# ------------------------------------------------------------------ timeline sync
func _t_timeline() -> void:
	print("\n-- Stage 48: timeline sync --")
	State.data = State.default_data()
	State._migrate()
	State.data["flags"]["hollow_treant_down"] = true
	State.data["flags"]["emerald_sentinel_down"] = true
	State.data["flags"]["verdant_warden_down"] = true
	State.data["flags"]["world_tree_awakened"] = true
	State.commit()
	Timeline.sync()
	var evs = Timeline.events_map()
	ok(evs.has("miniboss_hollow_treant_vanquished") and evs.has("miniboss_emerald_sentinel_vanquished") and evs.has("guardian_verdant_warden_quelled") and evs.has("world_tree_awakened"), "stage48: Timeline.sync derives Verdant boss and World Tree events")
	# save round trip
	State.give_item("verdant_crown")
	State.data["quests"]["vk_citadel"] = {"s": "done", "base": 0}
	var raw = JSON.parse_string(JSON.stringify(State.data))
	State.adopt(raw)
	ok(int(State.data.get("save_version", 0)) == 2 and bool(State.data["flags"].get("world_tree_awakened", false)) and int(State.data.get("inv", {}).get("verdant_crown", 0)) + int(State.data.get("items", {}).get("verdant_crown", 0)) >= 1, "stage48: World Tree flag and crown survive a save round trip")
