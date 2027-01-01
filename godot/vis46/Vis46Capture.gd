extends Node
## Stage 46 documentation capture harness. Not part of the game: it drives the real
## Main.tscn to a set of Emberdeep situations and waits for a browser to acknowledge
## each one, so an external screenshot tool can take a picture of every state.

var main = null
var world = null
var hud = null
var menu = null
var player = null
var cur := ""

func _ready() -> void:
	State.use_memory = true
	State.reset_hard()
	await get_tree().process_frame
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	world = main.world
	hud = main.hud
	menu = main.menu
	world.intro_shown_this_session = true
	world.timers.clear()
	if menu.is_open():
		menu.close()
	await _run()

func _web() -> bool:
	return OS.has_feature("web")

func _js(expr: String):
	if not _web():
		return null
	return JavaScriptBridge.eval(expr, true)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _fresh(area: String, sp, flags: Array = [], quests: Array = [], clear_enemies: bool = true) -> void:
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
		for e in world.enemies.duplicate():
			world.remove_enemy(e)
		world.shots.clear()
		world.hazards.clear()
	if menu.is_open():
		menu.close()

func _prop(pid: String) -> Dictionary:
	for o in world.pois:
		if str(o.get("kind", "")) == "s18prop" and str(o["prop"]["id"]) == pid:
			return o
	return {}

func _hold(ms: int) -> void:
	if not _web():
		return
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < ms:
		await get_tree().process_frame

func _shot(tag: String, settle: int = 45) -> void:
	cur = tag
	await _frames(settle)
	if _web():
		JavaScriptBridge.eval("window.__vis = '%s'" % tag)
	await _hold(3200)

func _run() -> void:
	# 01 Cinder Caverns hub: Gatewatch Orrin (wary, cryptic) and the unlit braziers.
	await _fresh("caves", [672, 318], ["boss1", "boss2"], [], true)
	await _shot("01_cinder_caverns_orrin")

	# 02 Ember Forge hub: Dalk, Rilla, the Forgefire Anvil and the Miners' Board.
	await _fresh("ember_forge", [440, 330], ["boss1", "emberfall_cleared"], ["embers"], true)
	await _shot("02_ember_forge_hub")

	# 03 Emberfall Mine entry: the tally sign and the first pylon row.
	await _fresh("emberfall_mine", [640, 380], ["boss1"], ["embers"], true)
	await _shot("03_emberfall_mine_entry")

	# 04 Mine pylons: a wrong order dims every pylon with a clean reset (no damage).
	await _fresh("emberfall_mine", [660, 400], ["boss1"], ["embers"], true)
	player.el = "wind"
	world._interact_s18prop(_prop("pylon_wind_1"))
	await _shot("04_mine_pylon_wrong_order_reset", 14)

	# 05 Slag Vault: the three rune sockets and the vault gate.
	await _fresh("slag_vault", [520, 400], ["boss1", "emberfall_cleared"], ["embers"], true)
	await _shot("05_slag_vault_sockets")

	# 06 Slag Warden mini-boss in Emberfall Mine.
	main.touch.visible = false
	await _fresh("emberfall_mine", [100, 390], ["boss1"], ["embers"], false)
	world.hazards.clear()
	if world.mini_boss != null:
		var mb_pos: Vector2 = world.mini_boss.position
		player.position = Vector2(mb_pos.x - 80.0, mb_pos.y + 40.0)
		player.hp = player.max_hp
	await _shot("06_slagwarden_fight", 55)

	# 07 Cinder Alpha mini-boss at Ashfall Overlook.
	await _fresh("ashfall_overlook", [500, 500], ["boss1", "boss2"], [], false)
	world.hazards.clear()
	if world.mini_boss != null:
		var ma_pos: Vector2 = world.mini_boss.position
		player.position = Vector2(ma_pos.x - 140.0, ma_pos.y + 70.0)
		player.hp = player.max_hp
	await _shot("07_cinder_alpha_fight", 55)

	# 08 Ashen Warden, phase 2, with the Emberheart Siphon in the Cinder Caverns.
	await _fresh("caves", [300, 300], ["boss1"], ["embers"], false)
	var boss = world.boss
	for e in world.enemies.duplicate():
		if e != boss:
			world.remove_enemy(e)
	world.hazards.clear()
	if boss != null:
		boss.state = "chase"
		boss.hp = boss.max_hp * 0.6
		boss.step(16.0)
		player.position = Vector2(700.0, 540.0)
		player.hp = player.max_hp
	await _shot("08_ashen_warden_siphon_phase2", 70)

	main.touch.visible = true
	# 09 World map with Emberdeep implemented.
	await _fresh("caves", [500, 330], ["boss1", "boss2", "emberfall_cleared", "slagwarden_down"], ["embers"], true)
	world.menu.show_map()
	await _shot("09_world_map", 30)

	# 10 Orrin's offer: the small first quest in a cinematic dialogue.
	await _fresh("caves", [672, 318], ["boss1"], [], true)
	world._talk_quest_menu("gatewatch_orrin")
	await _shot("10_orrin_dialogue", 150)

	# 11 Forge board sign: the clue text in the world.
	await _fresh("ember_forge", [690, 360], ["boss1"], ["embers"], true)
	for o in world.pois:
		if str(o.get("kind", "")) == "sign" and str(o.get("title", "")) == "Miners' Board":
			world.interact(o)
			break
	await _shot("11_forge_sign", 150)

	if _web():
		JavaScriptBridge.eval("window.__vis = 'done'")
	await _frames(5)
	if not _web():
		get_tree().quit(0)
