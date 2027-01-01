extends Node
## Stage 48 tests: Verdant Kingdom region registration and basic integration.

var main = null
var world = null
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
	world.intro_shown_this_session = true
	world.timers.clear()
	await _run_all()
	print("\n==== STAGE 48 TESTS: %d passed, %d failed ====" % [passed, failed])
	for f in fails:
		print("  FAILED: " + str(f))
	await _frames(2)
	get_tree().quit(0 if failed == 0 else 1)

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

func _run_all() -> void:
	ok(Data.areas.size() == 33, "stage48: 33 areas registered", str(Data.areas.size()))
	ok(Data.QUEST_IDS.size() == 35, "stage48: 35 quests registered", str(Data.QUEST_IDS.size()))
	ok(Data.NPC_BASE.has("king_aerandor"), "stage48: Verdant Kingdom NPCs registered")
	ok(Data.areas.has("aeloria") and Data.areas.has("emerald_citadel"), "stage48: key areas exist")
	ok(Data.types.has("verdant_warden"), "stage48: boss type registered")