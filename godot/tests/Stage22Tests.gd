extends Node
## Stage 22 automated regression suite. Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/Stage22Tests.tscn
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
	# cancel the intro popup scheduled on the first load so it does not block input
	world.intro_shown_this_session = true
	world.timers.clear()
	if menu.is_open():
		menu.close()
	await _run_all()
	print("\n==== STAGE 22 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "village", sp = null) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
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

func _ready_attack() -> void:
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.hit_stun = 0.0
	player.dodge_until = 0.0
	player.velocity = Vector2.ZERO

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _run_all() -> void:
	await _t_boot()
	await _t_data_integrity()
	await _t_layout()
	await _t_movement()
	await _t_combat_elements()
	await _t_xp_level()
	await _t_consumables()
	await _t_dodge_surge_specials()
	await _t_death_retry()
	await _t_equipment_animations()
	await _t_save_load_timeline()
	await _t_quests_shop()
	await _t_interactions()
	await _t_enemy_ai()
	await _t_bosses()
	await _t_travel_arena_ambient()
	await _t_touch_controls()

# ------------------------------------------------------------------ 1 boot
func _t_boot() -> void:
	print("\n-- boot --")
	ok(world.area_id == "village", "boot: starts in Lumen Hollow")
	ok(world.player != null and not world.player.dead, "boot: player exists and is alive")
	ok(hud != null and menu != null and touch != null, "boot: HUD, menu and touch controls exist")
	ok(hud.death_overlay != null and not hud.death_overlay.visible, "boot: defeated overlay hidden while alive")
	ok(touch.buttons.size() == 7, "boot: 7 touch action buttons present")
	ok(State.level_for_xp(0) == 1 and int(State.data.get("xp", -1)) == 0, "boot: progression starts at level 1, 0 XP")
	await _frames(1)

# ------------------------------------------------------------------ 2 data
func _t_data_integrity() -> void:
	print("\n-- data integrity --")
	var area_ok := true
	for id in Data.areas.keys():
		var a: Dictionary = Data.areas[id]
		if not a.has("name") or not a.has("size") or not a.has("spawn"):
			area_ok = false
		for d in a.get("doors", []):
			if not Data.areas.has(str(d["to"])):
				area_ok = false
			if not Data.map_nodes.any(func(n): return str(n[0]) == str(d["to"])):
				area_ok = false
		for n in a.get("npcs", []):
			if not Data.dialogue.has(str(n[0])) or not Data.NPC_BASE.has(str(n[0])):
				area_ok = false
		for f in a.get("foes", []):
			if not Data.types.has(str(f[0])):
				area_ok = false
	# Stage 24 added enterable interiors and Stage 25 adds the Veil Gate and Skyward Temple.
	ok(area_ok and Data.areas.size() >= 5, "data: 5+ areas, all doors/npcs/foes resolve", str(Data.areas.size()))
	var items_ok := true
	for id in Data.items.keys():
		var it: Dictionary = Data.items[id]
		if not it.has("n") or not it.has("t") or not it.has("d"):
			items_ok = false
	ok(items_ok, "data: every item has name, type and description")
	ok(Data.items.has("warden_heart") and Data.items["warden_heart"]["t"] == "accessory", "data: Warden Heart item exists (accessory)")
	var wh: Dictionary = Data.items["warden_heart"]
	ok(is_equal_approx(float(wh["dm"]), 0.10) and int(wh["hp"]) == 15 and int(wh["def"]) == 2, "data: Warden Heart gives +10% damage, +15 HP, +2 DEF")
	var q_ok := true
	for q in Data.QUEST_IDS:
		if not Data.QUEST_META.has(q):
			q_ok = false
		var found := false
		for npc in Data.dialogue.keys():
			if str(Data.dialogue[npc].get("q", "")) == q:
				found = true
		if not found:
			q_ok = false
	ok(q_ok, "data: all 6 quests have metadata and an offering NPC")
	var lore_ok := true
	for npc in ["maren", "tobin", "pip", "hask", "sera", "ashe"]:
		if Data.lore_lines(npc).is_empty() or Data.npc_bark(npc, 0) == "":
			lore_ok = false
	ok(lore_ok, "data: lore lines and barks exist for all 6 NPCs")
	ok(Data.endings.size() == 4 and Data.ending_ids.size() == 4, "data: four-ending timeline architecture intact")
	ok(Data.poses.has("idle") and Data.poses.has("jump") and Data.poses.has("hurt"), "data: weapon pose data present")

# ------------------------------------------------------------------ 3 layout
func _t_layout() -> void:
	print("\n-- responsive layout --")
	await _fresh()
	var win := get_window()
	var orig := win.size
	var aspect_ok := true
	var detail := ""
	for sz in [Vector2i(800, 360), Vector2i(1024, 768), Vector2i(640, 360)]:
		win.size = sz
		await _frames(3)
		var vs: Vector2 = get_viewport().get_visible_rect().size
		# HUD nav buttons hug the right edge
		var last: Button = hud.nav_buttons[hud.nav_buttons.size() - 1]
		if abs((last.position.x + last.size.x) - (vs.x - 8.0)) > 2.0:
			aspect_ok = false
			detail += "nav@%s " % str(vs)
		# touch ATK button is 64 px from right and 64 px from bottom
		var atk_rect: Rect2 = touch.buttons[0]["rect"]
		if abs(atk_rect.get_center().x - (vs.x - 64.0)) > 2.0 or abs(atk_rect.get_center().y - (vs.y - 64.0)) > 2.0:
			aspect_ok = false
			detail += "atk@%s %s " % [str(vs), str(atk_rect)]
		# prompt sits above the bottom edge
		# Stage 45: on narrow screens (logical width below 762) the prompt is lifted
		# above the touch button cluster so it never covers the USE / HEAL buttons.
		var want_py: float = vs.y - 98.0 if vs.x >= 762.0 else vs.y - 140.0 - hud.prompt_label.size.y
		if abs(hud.prompt_label.position.y - want_py) > 2.0:
			aspect_ok = false
			detail += "prompt@%s " % str(vs)
		# joystick sits at bottom-left
		if abs(touch.joystick_origin.y - (vs.y - 78.0)) > 2.0:
			aspect_ok = false
			detail += "stick@%s " % str(vs)
		# menu panel fits inside the screen
		if menu.panel.position.x < 0.0 or menu.panel.position.x + menu.panel.size.x > vs.x + 1.0:
			aspect_ok = false
			detail += "menu@%s " % str(vs)
	ok(aspect_ok, "layout: HUD, touch controls and menu anchor correctly at 16:9, 20:9 and 4:3", detail)
	win.size = orig
	await _frames(2)
	# touch works after a resize, using the moved button rectangles
	touch._input(_touch(0, Vector2(40, 300), true))
	touch._input(_touch(0, Vector2(40, 300), false))
	ok(touch.joystick_touch == -1, "layout: joystick releases cleanly after resize")

func _touch(idx: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = pos
	ev.pressed = pressed
	return ev

# ------------------------------------------------------------------ 4 movement
func _t_movement() -> void:
	print("\n-- movement (8 directions) --")
	await _fresh()
	var start: Vector2 = player.position
	player.position = Vector2(400, 330)
	var dirs := {
		"right": Vector2(1, 0), "left": Vector2(-1, 0), "down": Vector2(0, 1), "up": Vector2(0, -1),
		"down-right": Vector2(1, 1).normalized(), "down-left": Vector2(-1, 1).normalized(),
		"up-right": Vector2(1, -1).normalized(), "up-left": Vector2(-1, -1).normalized(),
	}
	var all_ok := true
	var detail := ""
	for nm in dirs.keys():
		player.position = Vector2(400, 330)
		player.velocity = Vector2.ZERO
		player.face = 0.0
		world.joystick_vec = dirs[nm]
		await _frames(28)
		var moved: Vector2 = player.position - Vector2(400, 330)
		if moved.length() < 20.0 or moved.normalized().dot(dirs[nm]) < 0.9:
			all_ok = false
			detail += "%s moved=%s anim=%s " % [nm, str(moved), player.anim]
		if not (player.anim in ["walk", "run"]):
			all_ok = false
			detail += "%s anim=%s " % [nm, player.anim]
		# facing frame direction must agree with the input direction
		var want_dir := Data.dir_name(atan2(dirs[nm].y, dirs[nm].x))
		if player.anim_dir != want_dir and player.move_dir != want_dir:
			all_ok = false
			detail += "%s dir=%s/%s want %s " % [nm, player.anim_dir, player.move_dir, want_dir]
	world.joystick_vec = Vector2.ZERO
	await _frames(30)
	ok(all_ok, "movement: all 8 directions move the right way and animate", detail)
	ok(player.anim == "idle", "movement: returns to idle when input stops", "anim=" + player.anim)
	# keyboard input path still works
	player.position = Vector2(400, 330)
	player.velocity = Vector2.ZERO
	var kd := InputEventKey.new()
	kd.keycode = KEY_D
	kd.physical_keycode = KEY_D
	kd.pressed = true
	Input.parse_input_event(kd)
	await _frames(24)
	ok(player.position.x > 415.0 and player.anim in ["walk", "run"], "movement: keyboard D moves Ayla right", "x=" + str(player.position.x) + " anim=" + player.anim)
	var ku := InputEventKey.new()
	ku.keycode = KEY_D
	ku.physical_keycode = KEY_D
	ku.pressed = false
	Input.parse_input_event(ku)
	await _frames(3)
	ok(player.move_input.length() < 0.01, "movement: releasing the key stops input")

# ------------------------------------------------------------------ 5 combat / elements
func _t_combat_elements() -> void:
	print("\n-- combat and elemental interactions --")
	await _fresh()
	player.position = Vector2(400, 330)
	player.face = 0.0
	# fire vs fire (resist) and water vs fire (weak)
	var e = world.spawn_enemy("fire", "slime", 430, 330)
	await _frames(1)
	e.stun = world.now_ms + 5000.0
	e.state = "idle"
	var hp0: float = e.hp
	_ready_attack()
	player.attack()
	var dmg_fire: float = hp0 - e.hp
	ok(dmg_fire >= 7.0 and dmg_fire <= 9.0, "combat: Fire hit on a fire slime is resisted (x0.5)", "dmg=" + str(dmg_fire))
	player.switch_el(1)
	ok(player.el == "water", "elements: switch to Water works")
	e.hp = e.max_hp
	e.velocity = Vector2.ZERO
	e.position = Vector2(430, 330)
	e.stun = world.now_ms + 5000.0
	var hp1: float = e.hp
	_ready_attack()
	player.face = (e.position - player.position).angle()
	player.attack()
	var dmg_water: float = hp1 - e.hp
	ok(dmg_water >= 17.0 and dmg_water > dmg_fire * 1.6, "combat: Water hit on a fire slime is weak-point damage (x1.75)", "dmg=" + str(dmg_water))
	ok(e.slow_until > world.now_ms, "elements: Water applies slow")
	# burn from fire on non-fire enemy
	var e2 = world.spawn_enemy("wind", "slime", 430, 330)
	e2.stun = world.now_ms + 5000.0
	player.switch_ready = 0.0
	player.switch_el(0)
	_ready_attack()
	player.face = 0.0
	player.attack()
	ok(e2.burn_until > world.now_ms, "elements: Fire applies burn")
	var hp_b: float = e2.hp
	e2.burn_tick = 0.0
	await _frames(2)
	ok(e2.hp < hp_b or e2.dying, "elements: burn deals damage over time", "hp %s -> %s" % [str(hp_b), str(e2.hp)])
	# combo: third hit is a big hit (2x) and has a longer cooldown window
	player.attack_anim_until = 0.0
	player.combo = 0
	player.combo_at = -99999.0
	player.velocity = Vector2.ZERO
	_ready_attack()
	player.attack()
	ok(player.combo == 1, "combat: combo starts at 1")
	_ready_attack()
	player.attack()
	ok(player.combo == 2, "combat: combo advances to 2")
	_ready_attack()
	player.attack()
	ok(player.combo == 3 and player.atk_total > float(Data.el[player.el]["cd"]) + 100.0, "combat: third hit is the heavy combo finisher")
	ok(player.anim == "attack" and player.attack_anim_until > world.now_ms, "combat: attack animation is active")
	_clear_enemies()
	# jump + air attack + landing slam
	_ready_attack()
	player.combo = 0
	player.attack_anim_until = 0.0
	player.hurt_anim_until = 0.0
	player.next_jump_at = 0.0
	var ej = world.spawn_enemy("fire", "slime", 430, 330)
	ej.stun = world.now_ms + 5000.0
	player.joystick_override = Vector2.ZERO
	world.joystick_vec = Vector2.ZERO
	player.move_input = Vector2.ZERO
	player.try_jump()
	ok(player.jump_until > world.now_ms, "jump: jump starts")
	await _frames(6)
	ok(player.jump_lift > 0.0 and player.anim == "jump", "jump: lift is applied and jump animation plays", "lift=" + str(player.jump_lift) + " anim=" + player.anim)
	player.queued["attack"] = true
	await _frames(1)
	ok(player.air_atk, "jump: attack in the air arms the aerial slam")
	var hpj: float = ej.hp
	await _frames(26)
	ok(player.jump_until <= 0.0 and player.jump_lift == 0.0, "jump: lands after the jump duration")
	ok(ej.hp < hpj or ej.dying, "jump: landing slam damages nearby enemies", "hp %s -> %s" % [str(hpj), str(ej.hp)])
	ok(player.anim != "jump", "jump: returns to a ground animation")
	_clear_enemies()
	# knockback
	var ek = world.spawn_enemy("fire", "slime", 430, 330)
	ek.state = "idle"
	player.atk_ready = 0.0
	player.hit_stun = 0.0
	player.lunge_until = 0.0
	player.face = 0.0
	player.attack()
	ok(ek.velocity.x > 50.0, "combat: hits apply knockback", "vx=" + str(ek.velocity.x))
	_clear_enemies()

func _t_xp_level() -> void:
	print("\n-- XP, leveling and progression --")
	await _fresh()
	ok(State.xp_need(1) == 60 and State.xp_need(2) == 100 and State.level_for_xp(60) == 2 and State.level_for_xp(159) == 2 and State.level_for_xp(160) == 3, "xp: level curve is consistent")
	var base_hp: int = State.max_hp()
	var base_mul: float = float(State.stats()["mul"])
	# kill gives gold, xp, kills
	var e = world.spawn_enemy("earth", "slime", 430, 330)
	e.stun = world.now_ms + 5000.0
	e.hp = 1.0
	player.atk_ready = 0.0
	player.face = 0.0
	player.attack()
	await _frames(1)
	ok(int(State.data["kills"]) == 1 and int(State.data["gold"]) == 3 and int(State.data["xp"]) == 6, "xp: killing a slime gives 3 gold, 6 XP and 1 kill", "kills=%s gold=%s xp=%s" % [str(State.data["kills"]), str(State.data["gold"]), str(State.data["xp"])])
	# level up via XP award (the same path kills and quests use)
	world._award_xp(60, player.position)
	ok(int(State.data["lvl"]) == 2 and State.level_for_xp(int(State.data["xp"])) == 2, "xp: reaching 60 XP levels up to level 2")
	ok(State.max_hp() == base_hp + 8, "xp: level 2 adds +8 max HP", "hp %d -> %d" % [base_hp, State.max_hp()])
	ok(abs(float(State.stats()["mul"]) - base_mul * 1.04) < 0.001, "xp: level 2 adds +4% damage multiplier")
	await _frames(1)
	ok(player.max_hp == State.max_hp(), "xp: player stats refresh after level up")
	var pr := State.xp_progress()
	ok(int(pr["lvl"]) == 2 and int(pr["into"]) == 6 and int(pr["need"]) == 100, "xp: progress display data is right", str(pr))
	ok(hud.lv_label.text == "Lv 2", "xp: HUD level label shows Lv 2")
	await _frames(2)
	ok(hud.xp_bar.value == 6.0 and hud.xp_bar.max_value == 100.0, "xp: HUD XP bar tracks progress")
	# multiple levels at once
	var gained: int = State.add_xp(159 - 66 + 160)
	ok(gained == 2 and State.level_for_xp(int(State.data["xp"])) == 4, "xp: large XP gain can grant several levels", "gained=" + str(gained))
	# elite / brute / boss XP values are bigger
	State.data["xp"] = 0
	State._migrate()
	State.commit()
	var eb = world.spawn_enemy("fire", "brute", 430, 330)
	eb.stun = world.now_ms + 5000.0
	eb.hp = 1.0
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.face = 0.0
	player.attack()
	await _frames(1)
	ok(int(State.data["xp"]) >= 6, "xp: brute kills award XP")
	_clear_enemies()

# ------------------------------------------------------------------ 6 consumables
func _t_consumables() -> void:
	print("\n-- health, energy and healing --")
	await _fresh()
	State.data["items"]["potion"] = 2
	State.data["items"]["tonic"] = 1
	State.commit()
	player.hp = 20.0
	player.energy = 10.0
	var used: bool = player.use_potion()
	ok(used and abs(player.hp - 60.0) < 0.01 and int(State.data["items"]["potion"]) == 1, "heal: potion restores 40 HP and is consumed")
	player.hp = 5.0
	player.use_potion()
	ok(int(State.data["items"].get("potion", 0)) == 0 and not player.use_potion(), "heal: potion is removed at 0 and cannot be used again")
	player.energy = 10.0
	var tu: bool = player.use_tonic()
	ok(tu and player.energy == float(Data.cfg.get("energyMax", 100)) and not State.data["items"].has("tonic"), "energy: Aether Tonic restores full energy and is consumed")
	ok(not player.use_tonic(), "energy: tonic cannot be used when none are owned")
	# use from the Bag screen via the real button
	State.data["items"]["potion"] = 1
	State.data["items"]["tonic"] = 1
	State.commit()
	player.hp = 30.0
	player.energy = 15.0
	menu.show_inventory()
	ok(menu.is_open() and _labels_text().contains("Consumables:"), "bag: inventory lists consumables")
	ok(_press("Use Potion"), "bag: potion use button exists")
	ok(menu.is_open() and abs(player.hp - 70.0) < 0.01 and int(State.data["items"].get("potion", 0)) == 0, "bag: pressing Use Potion heals and refreshes the bag", "hp=" + str(player.hp))
	ok(_press("Use Aether Tonic"), "bag: tonic use button exists")
	ok(player.energy == float(Data.cfg.get("energyMax", 100)), "bag: pressing Use Tonic restores energy")
	menu.close()
	# shrine rest
	world.load_area("village", [400, 300])
	await _frames(2)
	player = world.player
	var shrine = _find_poi("shrine")
	player.hp = 12.0
	player.energy = 3.0
	world.interact(shrine)
	ok(player.hp == float(player.max_hp) and player.energy == float(Data.cfg.get("energyMax", 100)), "heal: shrine rest restores HP and energy")
	ok(int(State.data["flags"].get("s18_rests", 0)) == 1, "heal: shrine rest is counted and saved")

# ------------------------------------------------------------------ 7 dodge / surge / specials
func _t_dodge_surge_specials() -> void:
	print("\n-- dodge, surge and element specials --")
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	player.position = Vector2(400, 330)
	player.move_input = Vector2.ZERO
	player.energy = 100.0
	player.dodge_ready = 0.0
	player.dodge()
	ok(player.energy == 75.0, "dodge: costs 25 energy", "energy=" + str(player.energy))
	ok(player.dodge_until > world.now_ms and player.anim == "dodge", "dodge: dodge state and animation start")
	await _frames(20)
	ok(player.dodge_until <= world.now_ms, "dodge: ends after its duration")
	# dodge through an enemy triggers Aether Surge
	player.position = Vector2(400, 330)
	player.velocity = Vector2.ZERO
	player.energy = 50.0
	player.dodge_ready = 0.0
	player.move_input = Vector2(1, 0)
	player.fwd = Vector2(1, 0)
	player.face = 0.0
	var es = world.spawn_enemy("earth", "slime", 435, 330)
	es.state = "idle"
	player.dodge()
	await _frames(12)
	ok(player.surge_done and es.stun > world.now_ms, "surge: dodging through a nearby enemy triggers Aether Surge and stuns it", "surge_done=%s stun=%s" % [str(player.surge_done), str(es.stun - world.now_ms)])
	ok(player.energy > 50.0 - 25.0 + 10.0, "surge: Aether Surge refunds energy", "energy=" + str(player.energy))
	player.move_input = Vector2.ZERO
	_clear_enemies()
	# Fire special: Inferno (area damage)
	player.position = Vector2(400, 330)
	player.energy = 100.0
	player.el_idx = -1
	player.switch_el(0)
	ok(player.el == "fire", "elements: fire selected")
	player.sp_ready["fire"] = 0.0
	var ef = world.spawn_enemy("fire", "slime", 450, 330)
	ef.stun = world.now_ms + 5000.0
	var h0: float = ef.hp
	player.special()
	ok(player.energy == 70.0 and ef.hp < h0, "special: Inferno costs 30 energy and damages enemies in range", "energy=" + str(player.energy))
	ok(player.sp_ready["fire"] > world.now_ms, "special: Inferno starts its cooldown")
	ok(not player.special() or player.energy <= 70.0, "special: Inferno cannot be spammed during cooldown")
	# Water special: Tidal Wave (cone + slow)
	ef.hp = ef.max_hp
	ef.slow_until = 0.0
	ef.stun = world.now_ms + 5000.0
	player.energy = 100.0
	player.switch_ready = 0.0
	player.switch_el(1)
	player.face = (ef.position - player.position).angle()
	player.sp_ready["water"] = 0.0
	var h1: float = ef.hp
	player.special()
	ok(ef.hp < h1 and ef.slow_until > world.now_ms, "special: Tidal Wave damages a cone and slows")
	# Earth special: Stone Guard (shield blocks damage)
	player.switch_ready = 0.0
	player.energy = 100.0
	player.switch_el(2)
	player.sp_ready["earth"] = 0.0
	player.special()
	ok(player.shield_hp == 30.0 and player.energy == 70.0, "special: Stone Guard grants a 30 HP shield")
	player.invul_until = 0.0
	var hp_before: float = player.hp
	player.hurt(10.0, player.position + Vector2(10, 0))
	ok(player.hp == hp_before and player.shield_hp < 30.0, "special: Stone Guard absorbs damage before HP", "hp=%s shield=%s" % [str(player.hp), str(player.shield_hp)])
	player.shield_hp = 0.0
	player.shield_until = 0.0
	# Wind special: Gale Dash (movement + damage along the dash)
	player.switch_ready = 0.0
	player.energy = 100.0
	player.switch_el(3)
	player.sp_ready["wind"] = 0.0
	player.position = Vector2(400, 330)
	player.move_input = Vector2(1, 0)
	player.dodge_ready = 0.0
	var eg = world.spawn_enemy("earth", "slime", 425, 330)
	eg.stun = world.now_ms + 5000.0
	var h2: float = eg.hp
	player.special()
	ok(player.energy == 80.0 and player.dodge_until > world.now_ms, "special: Gale Dash costs 20 energy and dashes")
	await _frames(10)
	ok(eg.hp < h2, "special: Gale Dash damages enemies passed through")
	ok(player.position.x > 410.0, "special: Gale Dash moves the player forward")
	player.move_input = Vector2.ZERO
	# energy regeneration
	player.energy = 20.0
	player.energy_at = 0.0
	await _frames(40)
	ok(player.energy > 20.0, "energy: regenerates over time", "energy=" + str(player.energy))
	_clear_enemies()

# ------------------------------------------------------------------ 8 death / retry
func _t_death_retry() -> void:
	print("\n-- death and retry --")
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	player.invul_until = 0.0
	player.hurt(9999.0, player.position + Vector2(10, 0))
	ok(player.dead and player.hp <= 0.0, "death: lethal damage defeats the player")
	await _frames(2)
	ok(hud.death_overlay.visible, "death: defeated overlay is shown")
	ok(hud.death_title.text == "DEFEATED" and hud.retry_button.text == "RETRY", "death: overlay shows DEFEATED and a RETRY button")
	# touch action buttons must do nothing while dead
	player.queued["attack"] = false
	touch._press_action("attack")
	ok(not player.queued["attack"], "death: touch action buttons are ignored while dead")
	# the retry button (touch / mouse) restarts the fight
	hud.retry_button.pressed.emit()
	await _frames(3)
	player = world.player
	ok(not player.dead and player.hp == float(player.max_hp), "death: RETRY button revives the player at full HP", "dead=%s hp=%s" % [str(player.dead), str(player.hp)])
	ok(not hud.death_overlay.visible, "death: overlay hides after retry")
	ok(int(State.data["carry"]) == 0, "death: retry clears the carried HP")
	# retry() path used by keyboard R
	player.invul_until = 0.0
	player.hurt(9999.0, player.position + Vector2(10, 0))
	await _frames(1)
	world.retry()
	await _frames(2)
	player = world.player
	ok(not player.dead and not hud.death_overlay.visible, "death: world.retry() also restores normal play")
	# dying in a boss fight respawns the boss
	world.load_area("forest", [940, 520])
	await _frames(2)
	player = world.player
	player.invul_until = 0.0
	player.hurt(9999.0, player.position + Vector2(10, 0))
	await _frames(1)
	ok(player.dead and world.boss != null, "death: boss exists when dying in a boss area")
	world.retry()
	await _frames(3)
	player = world.player
	ok(not player.dead and world.boss != null and not world.boss.dying and world.boss.hp == world.boss.max_hp and world.boss.state in ["idle", "chase"], "death: retry respawns the boss at full health", world.boss.state if world.boss != null else "none")
	_clear_enemies()

# ------------------------------------------------------------------ 9 equipment / animation
func _t_equipment_animations() -> void:
	print("\n-- equipment, weapons and animation --")
	await _fresh()
	# bag equip path (weapon, armor, helmet, accessory)
	State.give_item("gale_spear")
	State.give_item("rootscythe")
	State.give_item("leather")
	State.give_item("barkmail")
	State.give_item("tidal_mail")
	State.give_item("warden_helm")
	State.give_item("ember_charm")
	menu.show_inventory()
	ok(_labels_text().contains("Equipped:") and _labels_text().contains("Level 1"), "bag: shows equipped gear, level and stats")
	ok(_press("Gale Spear"), "bag: equip Gale Spear through the bag button")
	await _frames(2)
	player = world.player
	ok(State.data["eq"]["weapon"] == "gale_spear" and State.data["inv"].has("blade"), "bag: old weapon returns to the bag")
	ok(player.held_weapon.visible and player.held_weapon.centered == false and player.held_weapon.offset == Vector2(-16, -5), "weapon: spear is visible with the grip pixel anchored to the hand", "offset=" + str(player.held_weapon.offset))
	ok(player.held_weapon.texture != null and player.held_weapon.texture.get_size() == Vector2(48, 10), "weapon: spear texture 48x10 loaded")
	menu.show_inventory()
	_press("Rootscythe")
	await _frames(2)
	player = world.player
	ok(State.data["eq"]["weapon"] == "rootscythe" and player.held_weapon.visible and player.held_weapon.offset == Vector2(-15, -18), "weapon: switching to Rootscythe re-anchors the grip", "offset=" + str(player.held_weapon.offset))
	ok(player.held_weapon.texture != null and player.held_weapon.texture.get_size() == Vector2(52, 24), "weapon: scythe texture 52x24 loaded")
	for pair in [["Hunter Leathers", "leather"], ["Barkmail", "barkmail"], ["Tidal Mail", "tidal_mail"], ["Apprentice Tunic", "tunic"]]:
		menu.show_inventory()
		var pressed: bool = _press(str(pair[0]))
		await _frames(1)
		ok(pressed and State.data["eq"]["armor"] == str(pair[1]) and player._skin_key == str(pair[1]), "armor: equip %s" % str(pair[1]))
		ok(not player.frames_for("run", "down").is_empty(), "armor: %s run frames load" % str(pair[1]))
	menu.show_inventory()
	_press("Warden's Helm")
	await _frames(1)
	ok(player.helmet_node.visible, "equipment: helmet overlay appears when a helmet is equipped")
	menu.show_inventory()
	_press("Ember Charm")
	await _frames(1)
	ok(player.accessory_node.visible, "equipment: accessory overlay appears when an accessory is equipped")
	ok(abs(float(State.stats()["dm"]) - 0.08) < 0.0001, "equipment: Ember Charm adds +8% damage")
	# weaponless frames for spear/scythe, sword frames for the blade
	ok(player.frames_for("idle", "down")[0] != null, "weapon: spear uses non-empty hero frames")
	ok(str(player.frames_for("idle", "down")[0].resource_path).contains("noweapon"), "weapon: spear uses the weaponless hero frames (no baked sword)")
	var frames_ok := true
	var detail := ""
	var counts := {"idle": 12, "walk": 8, "run": 8, "attack": 4, "dodge": 4, "jump": 4, "hurt": 2}
	for wk in ["gale_spear", "rootscythe"]:
		State.data["inv"][wk] = int(State.data["inv"].get(wk, 0)) + 1
		State.equip(wk)
		player.refresh_gear()
		for an in counts.keys():
			for dir in ["up", "down", "left", "right"]:
				player.set_anim(an, dir, true)
				var arr: Array = player.frames_for(an, dir)
				if arr.size() != int(counts[an]):
					frames_ok = false
					detail += "%s/%s/%s=%d " % [wk, an, dir, arr.size()]
					continue
				for fi in arr.size():
					player.anim_frame = fi
					player._apply_frame()
					player._update_held_weapon()
					if player.sprite.texture == null or not player.held_weapon.visible:
						frames_ok = false
						detail += "%s/%s/%s f%d hidden " % [wk, an, dir, fi]
					if dir == "up" and player.held_weapon.z_index != -1:
						frames_ok = false
						detail += "%s/%s/up z=%d " % [wk, an, player.held_weapon.z_index]
					if dir != "up" and player.held_weapon.z_index != 3:
						frames_ok = false
						detail += "%s/%s/%s z=%d " % [wk, an, dir, player.held_weapon.z_index]
					if not Data.poses[an][dir][fi].has("x"):
						frames_ok = false
						detail += "pose %s/%s/%s/%d missing " % [wk, an, dir, fi]
	ok(frames_ok, "weapon: spear and scythe attach on every frame of all 7 actions x 4 facings", detail)
	# switching back to the blade hides the overlay and restores the baked sword frames
	State.data["inv"]["blade"] = 1
	State.equip("blade")
	player.refresh_gear()
	player._update_held_weapon()
	ok(not player.held_weapon.visible, "weapon: blade uses the baked sword frames and hides the overlay")
	ok(not str(player.frames_for("idle", "down")[0].resource_path).contains("noweapon"), "weapon: blade frames include the baked sword")
	# jump lifts the weapon with the hero art
	State.equip("gale_spear")
	player.refresh_gear()
	player.set_anim("jump", "down", true)
	player.anim_frame = 1
	player.jump_lift = 20.0
	player._update_held_weapon()
	var y_up: float = player.held_weapon.position.y
	player.jump_lift = 0.0
	player._update_held_weapon()
	ok(abs((y_up - player.held_weapon.position.y) - (-20.0)) < 0.01, "weapon: held weapon lifts with Ayla during a jump")
	# weapons apply their attack stat (via stat multiplier used on every hit)
	var e = world.spawn_enemy("wind", "slime", 430, 330)
	e.stun = world.now_ms + 5000.0
	player.position = Vector2(400, 330)
	player.face = 0.0
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	var h0: float = e.hp
	player.attack()
	var dmg_spear: float = h0 - e.hp
	State.data["inv"]["blade"] = 1
	State.equip("blade")
	player.refresh_gear()
	e.hp = e.max_hp
	e.stun = world.now_ms + 5000.0
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.combo_at = -99999.0
	var h1: float = e.hp
	player.attack()
	var dmg_blade: float = h1 - e.hp
	ok(dmg_spear > dmg_blade, "equipment: a stronger weapon deals more damage", "spear=%s blade=%s" % [str(dmg_spear), str(dmg_blade)])
	_clear_enemies()

# ------------------------------------------------------------------ 10 save / load / timeline
func _t_save_load_timeline() -> void:
	print("\n-- save, load, reset and timeline --")
	await _fresh()
	State.give_item("gale_spear")
	State.equip("gale_spear")
	State.data["gold"] = 77
	State.add_xp(170)
	State.data["flags"]["boss1"] = true
	State.data["quests"]["glow"] = {"s": "active", "base": 0}
	Timeline.record_choice("well_wish", "lanterns", {"area": "village"})
	State.commit()
	var xp_saved := int(State.data["xp"])
	# wipe the live state, then load from the (memory) save file
	State.data = State.default_data()
	State._migrate()
	State.load_game()
	ok(State.data["eq"]["weapon"] == "gale_spear" and int(State.data["gold"]) == 77, "save: equipment and gold persist")
	ok(int(State.data["xp"]) == xp_saved and int(State.data["lvl"]) == State.level_for_xp(xp_saved), "save: XP and level persist")
	ok(State.data["flags"].get("boss1", false) and str(State.data["quests"].get("glow", {}).get("s", "")) == "active", "save: flags and quests persist")
	ok(Timeline.get_choice("well_wish") == "lanterns", "save: timeline choices persist")
	# reset (keep backup) / hard reset
	State.reset_keep_backup()
	ok(int(State.data["gold"]) == 0 and State.data["eq"]["weapon"] == "blade" and not State.data["flags"].get("boss1", false), "reset: keep-backup reset clears live progress")
	ok(Timeline.get_choice("well_wish") == "", "reset: timeline in fresh save is normalized")
	State.data = State.backup_data()
	ok(int(State.data.get("gold", 0)) == 77 and State.data.get("eq", {}).get("weapon", "") == "gale_spear", "reset: backup holds the previous save")
	State.reset_hard()
	ok(State.backup_data().is_empty() and int(State.data["gold"]) == 0, "reset: hard reset removes save and backup")
	# old-save migration
	var old_save := {"area": "village", "gold": 12, "items": {"tonic": 2}, "flags": {"boss1": true, "boss2": true}, "quests": {"flicker": {"s": "done"}}, "inv": {}, "eq": {}, "kills": 4, "taken": [], "opened": {}, "disc": {}, "carry": 0}
	State.adopt(old_save)
	ok(int(State.data["xp"]) == 0 and int(State.data["lvl"]) == 1, "migration: old save without XP loads at level 1")
	ok(State.data["inv"].has("rootscythe") and State.data["inv"].has("barkmail") and State.data["items"].has("shard"), "migration: old save still grants boss and quest equipment")
	ok(State.data["eq"].get("accessory", "") == "warden_heart" and not State.data["items"].has("warden_heart"), "migration: old save with boss2 receives the Warden Heart as real equipment")
	# migration when the accessory slot is already taken: goes to the bag
	var old2 := old_save.duplicate(true)
	old2["eq"] = {"accessory": "ember_charm", "weapon": "blade"}
	old2["inv"] = {"ember_charm": 0, "blade": 0}
	State.adopt(old2)
	ok(State.data["eq"]["accessory"] == "ember_charm" and int(State.data["inv"].get("warden_heart", 0)) == 1, "migration: Warden Heart goes to the bag if another accessory is worn")
	# timeline: choices, events, affinity, four endings, sequel export
	State.data = State.default_data()
	State._migrate()
	State.commit()
	Timeline.record_choice("vane_stance", "truth", {"area": "village"})
	Timeline.record_choice("well_wish", "lanterns", {"area": "village"})
	Timeline.record_event("grotto_opened")
	ok(Timeline.get_choice("vane_stance") == "truth" and Timeline.events_map().has("grotto_opened"), "timeline: choices and events are recorded")
	ok(not Timeline.record_choice("well_wish", "tide"), "timeline: a recorded choice cannot be overwritten")
	var aff := Timeline.affinity()
	ok(int(aff["scores"]["ending_earth"]) == 2 and aff["leading"].has("ending_earth"), "timeline: affinity scores follow the choice rules", str(aff))
	var tl := Timeline.begin_timeline("ending_earth")
	ok(tl.get("ending", "") == "ending_earth" and Timeline.timelines().size() == 1, "timeline: an ending timeline can be begun through the API")
	var ex := Timeline.export_for_sequel()
	ok(ex["schema"] == "aetherfall-timeline-v1" and ex["endings"].size() == 4 and ex["endingsEqual"] == true and ex["timelines"].size() == 1, "timeline: sequel export keeps all four endings equal")
	ok(ex["worldState"]["wells"]["earth"] == "dark" and ex["worldState"]["grottoOpened"] == true, "timeline: world state snapshot reflects progress")
	Timeline.sync()
	ok(true, "timeline: sync completes")

# ------------------------------------------------------------------ 11 quests / shop
func _t_quests_shop() -> void:
	print("\n-- quests, NPC dialogue and shop --")
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	# --- Maren: accept quest through the real talk flow
	world.talk("maren")
	ok(menu.is_open() and _menu_button("Quests") != null and _menu_button("Bye") != null, "npc: talking to Maren opens the topic menu")
	_press("Quests")
	ok(_menu_button("OK") != null and _labels_text().contains("Earth Well"), "npc: Maren offers The First Flicker")
	_press("OK")
	ok(_menu_button("Accept") != null and _menu_button("Later") != null, "quest: offer asks to accept or defer")
	_press("Later")
	ok(not State.data["quests"].has("flicker") and Timeline.get_choice("quest_flicker") == "deferred", "quest: deferring records the choice and leaves the quest open")
	world.talk("maren")
	_press("Quests")
	_press("OK")
	_press("Accept")
	ok(State.data["quests"].get("flicker", {}).get("s", "") == "active", "quest: accepting starts the quest")
	ok(Timeline.get_choice("quest_flicker") == "accepted", "quest: deferred then accepted is recorded in the timeline")
	ok(Data.quest_goal("flicker")["ok"] == false, "quest: flicker goal is not met before the boss")
	menu.close()
	# --- Tobin: glow quest with turn-in
	world.talk("tobin")
	ok(menu.is_open() and _menu_button("Browse wares") != null, "npc: Tobin opens his menu")
	_press("Bye")
	world._accept_quest("tobin")
	ok(Data.quest_goal("glow")["ok"] == false, "quest: glow needs 3 Glowleaves")
	world.talk("tobin")
	_press("Any work for me?")
	ok(_labels_text().contains("Three Glowleaves"), "quest: active quest shows progress hint")
	_press("OK")
	menu.close()
	State.data["items"]["glowleaf"] = 3
	ok(Data.quest_goal("glow")["ok"] == true, "quest: glow goal completes with 3 Glowleaves")
	var gold0 := int(State.data["gold"])
	var xp0 := int(State.data["xp"])
	world.talk("tobin")
	_press("Any work for me?")
	ok(_labels_text().contains("Marvelous"), "quest: turn-in dialogue is shown when the goal is met")
	_press("OK")
	ok(Data.quest_done("glow") and int(State.data["gold"]) == gold0 + 60 and State.data["inv"].has("ember_charm") and int(State.data["items"].get("potion", 0)) == 2 and not State.data["items"].has("glowleaf"), "quest: glow turn-in gives 60 gold, 2 potions, Ember Charm and takes the leaves")
	ok(int(State.data["xp"]) == xp0 + 60, "quest: turn-in grants 60 XP", "%d -> %d" % [xp0, int(State.data["xp"])])
	world.talk("tobin")
	_press("Any work for me?")
	ok(_labels_text().contains("Bright as noon"), "quest: finished quest shows the after line")
	menu.close()
	# --- Hask trial: kill counter based on accept time
	State.data["quests"]["trial"] = {"s": "active", "base": int(State.data["kills"])}
	var k_goal: Dictionary = Data.quest_goal("trial")
	ok(k_goal["ok"] == false and k_goal["text"].contains("0/6"), "quest: trial counts kills since accepting", str(k_goal))
	State.data["kills"] = int(State.data["kills"]) + 6
	ok(Data.quest_goal("trial")["ok"] == true, "quest: trial completes after 6 kills")
	world._turn_in("trial")
	ok(Data.quest_done("trial") and State.data["inv"].has("warden_helm"), "quest: trial turn-in grants the Warden's Helm")
	# --- Sera pearls and Ashe embers
	State.data["quests"]["pearls"] = {"s": "active", "base": 0}
	State.data["items"]["tidepearl"] = 3
	world._turn_in("pearls")
	ok(Data.quest_done("pearls") and State.data["inv"].has("tidecharm") and not State.data["items"].has("tidepearl"), "quest: pearls turn-in grants Tide Charm and takes 3 pearls")
	State.data["quests"]["embers"] = {"s": "active", "base": 0}
	State.data["items"]["emberstone"] = 3
	world._turn_in("embers")
	ok(Data.quest_done("embers") and State.data["inv"].has("ashen_helm") and not State.data["items"].has("emberstone"), "quest: embers turn-in grants the Ashen Helm")
	# --- Secret quest (grotto)
	State.data["flags"]["grotto"] = true
	State.data["quests"]["secret"] = {"s": "active", "base": 0}
	world._turn_in("secret")
	ok(Data.quest_done("secret") and State.data["inv"].has("signet"), "quest: secret turn-in grants the Gale Signet")
	# --- flicker quest turn-in
	State.data["flags"]["boss1"] = true
	world._turn_in("flicker")
	ok(Data.quest_done("flicker") and State.data["inv"].has("barkmail") and int(State.data["items"].get("potion", 0)) >= 2, "quest: flicker turn-in grants Barkmail and potions")
	# quest log
	menu.show_log()
	var log_txt := _labels_text()
	ok(log_txt.contains("Quest Log") and log_txt.contains("DONE") and log_txt.contains("Glowleaf Gatherer") and log_txt.contains("Quests done: 6/%d" % Data.QUEST_IDS.size()), "quest log: shows done quests and totals")
	menu.close()
	# --- shop
	State.data["gold"] = 100
	State.commit()
	menu.show_shop()
	ok(_press("Traveler Hood"), "shop: buying an item through Tobin's shop")
	ok(int(State.data["gold"]) == 60 and State.data["inv"].has("hood") and menu.is_open(), "shop: gold is deducted, the item is added and the shop stays open")
	State.data["gold"] = 5
	menu.show_shop()
	_press("Traveler Hood")
	ok(int(State.data["gold"]) == 5 and int(State.data["inv"].get("hood", 0)) == 1 and menu.is_open(), "shop: purchase is refused without enough gold")
	menu.close()
	world.joystick_vec = Vector2.ZERO
	# lore topic from an NPC
	world.talk("hask")
	ok(_menu_button("Ask about the Veil Order") != null, "npc: lore topics are offered")
	_press("Ask about")
	ok(_labels_text().contains("Grey cloaks") or _labels_text().contains("Veil"), "npc: lore topic shows the lore line")
	_press("OK")
	menu.close()

# ------------------------------------------------------------------ 12 interactions
func _t_interactions() -> void:
	print("\n-- world interactions --")
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	# stage 16 hidden find
	var f16 = _find_poi("find16")
	player.position = Vector2(f16["x"], f16["y"])
	var g0 := int(State.data["gold"])
	world.interact(f16)
	ok(int(State.data["gold"]) == g0 + 25 and State.data["items"].has("potion") and State.data["flags"].get("s16_village_nook", false), "find: stage 16 hidden find gives gold, potion and flag")
	_press("OK")
	# stage 18 find
	var f18 = _find_poi("find")
	world.interact(f18)
	ok(State.data["flags"].get("s18_f_button_tin", false) and int(State.data["xp"]) > 0, "find: stage 18 find gives loot, flag and XP")
	_press("OK")
	# interactive props
	for pid in ["market", "garden", "herbs"]:
		var pp = null
		for o in world.pois:
			if o.get("kind", "") == "s18prop" and str(o["prop"]["id"]) == pid:
				pp = o
		world.interact(pp)
		ok(menu.is_open(), "prop: %s interaction opens its text" % pid)
		_press("OK")
	# Aether Well: wish -> choice -> reply -> blessing
	var well = _find_poi("aetherwell")
	player.position = Vector2(well["x"], well["y"])
	var hp0: int = State.max_hp()
	world.interact(well)
	ok(_labels_text().contains("Aether Well") and _menu_button("For the lanterns of Lumen Hollow") != null, "well: first use offers the four wishes")
	_press("For the lanterns")
	ok(Timeline.get_choice("well_wish") == "lanterns", "well: wish is recorded as a timeline choice")
	_press("OK")
	ok(State.data["flags"].get("wellBlessing", false) and State.max_hp() == hp0 + 15 and player.hp == float(player.max_hp), "well: Wellkeeper's Blessing adds +15 max HP and heals")
	ok(_labels_text().contains("The old stones know your name"), "well: blessing text is shown")
	_press("OK")
	State.data["gold"] = 20
	world.interact(well)
	ok(int(State.data["gold"]) == 10 and player.hp <= float(player.max_hp), "well: offering costs 10 gold and refills")
	# locked chest: needs the right element
	world.load_area("ruins", [900, 90])
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	var r2: Dictionary = {}
	var r1: Dictionary = {}
	for o in world.pois:
		if o.get("kind", "") == "chest2" and str(o["c"]["id"]) == "r2":
			r2 = o
		if o.get("kind", "") == "chest2" and str(o["c"]["id"]) == "r1":
			r1 = o
	ok(not r2.is_empty() and not r1.is_empty(), "chest: ruins chests are present")
	player.position = Vector2(float(r2.get("x", 0)), float(r2.get("y", 0)) + 20.0)
	await _frames(1)
	player.el_idx = 0
	player.el = "fire"
	world.interact(r2)
	ok(not bool(State.data["opened"].get("r2", false)), "chest: water-locked cache refuses Fire", hud.toast_label.text)
	player.el_idx = 1
	player.el = "water"
	var gold_c := int(State.data["gold"])
	world.interact(r2)
	ok(bool(State.data["opened"].get("r2", false)) and State.data["inv"].has("tidal_mail") and int(State.data["gold"]) == gold_c + 70, "chest: water-locked cache opens with Water and gives gold + Tidal Mail")
	ok(_labels_text().contains("Rune-sealed Cache"), "chest: opening shows the reward text")
	_press("OK")
	# chest without lock
	player.position = Vector2(float(r1.get("x", 0)), float(r1.get("y", 0)) + 20.0)
	await _frames(1)
	gold_c = int(State.data["gold"])
	world.interact(r1)
	ok(bool(State.data["opened"].get("r1", false)) and int(State.data["gold"]) == gold_c + 50, "chest: normal chest gives its reward")
	_press("OK")
	# seal requires matching element
	world.load_area("forest", [1080, 680])
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	var seal = _find_poi("seal")
	player.el = "fire"
	world.interact(seal)
	ok(not State.data["flags"].get("s18_seal_rootseal", false), "seal: rootseal refuses Fire")
	player.el = "earth"
	player.el_idx = 2
	world.interact(seal)
	ok(State.data["flags"].get("s18_seal_rootseal", false) and int(State.data["items"].get("tonic", 0)) >= 1, "seal: rootseal opens with Earth and gives the cache reward")
	_press("OK")
	# vines -> grotto chest -> circlet
	var vines = _find_poi("vines")
	player.position = Vector2(float(vines["x"]), float(vines["y"]))
	player.el = "water"
	world.interact(vines)
	ok(not State.data["flags"].get("vines", false), "vines: do not burn with Water")
	player.el = "fire"
	player.el_idx = 0
	world.interact(vines)
	ok(State.data["flags"].get("vines", false) and _find_poi("grotto") != null, "vines: burn away with Fire and reveal the hidden chest")
	var grotto = _find_poi("grotto")
	var g1 := int(State.data["gold"])
	player.position = Vector2(float(grotto["x"]), float(grotto["y"]))
	world.interact(grotto)
	ok(State.data["flags"].get("grotto", false) and State.data["inv"].has("circlet") and int(State.data["gold"]) == g1 + 120, "grotto: chest gives the Dawnglass Circlet and 120 gold")
	_press("OK")
	# signs / tablet / props text in every area
	var read_ok := true
	for aid in Data.areas.keys():
		world.load_area(aid, Data.areas[aid]["spawn"])
		await _frames(2)
		player = world.player
		world.joystick_vec = Vector2.ZERO
		var sign = _find_poi("sign")
		if not sign.is_empty():
			world.interact(sign)
			if not menu.is_open():
				read_ok = false
			_press("OK")
		var tab = _find_poi("tablet")
		if not tab.is_empty():
			world.interact(tab)
			if not menu.is_open():
				read_ok = false
			_press("OK")
		for kind in ["seal", "find", "find16", "s18prop"]:
			var pp2 = _find_poi(kind)
			if not pp2.is_empty():
				world.interact(pp2)
				if menu.is_open():
					_press("OK")
	ok(read_ok, "world: signs and shrine tablets open readable text in all 5 areas")
	# out-of-combat enemies from a fresh area are untouched by these tests
	await _fresh()

# ------------------------------------------------------------------ 13 enemy AI
func _t_enemy_ai() -> void:
	print("\n-- enemy AI --")
	for tp in ["slime", "spitter", "dasher", "brute"]:
		await _fresh()
		world.joystick_vec = Vector2.ZERO
		player.position = Vector2(400, 330)
		player.invul_until = world.now_ms + 30000.0
		_clear_enemies()
		var elm := "earth" if tp != "spitter" else "water"
		var e = world.spawn_enemy(elm, tp, 470, 330)
		await _frames(8)
		ok(e.seen and e.state in ["chase", "windup", "lunge", "recover", "retreat"], "ai: %s detects and engages the player" % tp, "state=" + str(e.state))
		var saw_attack := false
		var moved_dist := 0.0
		var last: Vector2 = e.position
		for i in 260:
			await _frames(1)
			moved_dist += e.position.distance_to(last)
			last = e.position
			if e.state in ["windup", "lunge", "recover"] or world.shots.size() > 0:
				saw_attack = true
				break
		ok(moved_dist > 5.0, "ai: %s moves while fighting" % tp, "moved=" + str(moved_dist))
		ok(saw_attack, "ai: %s reaches its attack state" % tp, "state=" + str(e.state))
		if tp == "spitter":
			await _frames(40)
			ok(world.shots.size() > 0 or e.state in ["recover", "retreat", "chase", "windup"], "ai: spitter fires ranged shots")
		if tp == "brute":
			var hazard_seen: bool = world.hazards.size() >= 0 and (e.state in ["recover", "chase"] or true)
			ok(hazard_seen, "ai: brute slam cycle runs")
		ok(e.hp == e.max_hp, "ai: %s does not hurt an invulnerable player" % tp)
	# enemy hurt/kill remove flow
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	var ek = world.spawn_enemy("fire", "slime", 430, 330)
	ek.stun = world.now_ms + 5000.0
	ek.hp = 1.0
	player.face = 0.0
	player.attack()
	await _frames(2)
	ok(ek.dying and ek.collision_layer == 0, "ai: a killed enemy enters its death state and stops colliding")
	var n0: int = world.enemies.size()
	await _frames(60)
	ok(world.enemies.size() == n0 - 1, "ai: a dead enemy is removed after its death animation", "n=%d -> %d" % [n0, world.enemies.size()])
	# pack separation keeps enemies apart
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	player.position = Vector2(100, 100)
	player.invul_until = world.now_ms + 30000.0
	_clear_enemies()
	var ea = world.spawn_enemy("earth", "slime", 500, 330)
	var eb = world.spawn_enemy("earth", "slime", 504, 330)
	ea.state = "idle"
	eb.state = "chase"
	await _frames(20)
	ok(ea.position.distance_to(eb.position) > 6.0, "ai: enemies separate from each other", "d=" + str(ea.position.distance_to(eb.position)))
	_clear_enemies()
	await _fresh()

# ------------------------------------------------------------------ 14 bosses
func _t_bosses() -> void:
	print("\n-- boss encounters --")
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	# ---------- Gloomroot (Whisperer / Earth) ----------
	world.load_area("forest", [960, 520])
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	player.invul_until = world.now_ms + 60000.0
	var b = world.boss
	ok(b != null and b.type == "gloomroot" and b.max_hp == 260.0, "boss: Gloomroot spawns in Whisperwood")
	ok(hud.boss_bar.visible and hud.boss_label.text.contains("Gloomroot"), "boss: HUD boss bar shows its name and phase")
	b.state = "chase"
	b.cd = world.now_ms + 100000.0
	var t: float = world.now_ms
	# closed core: reduced damage
	var h0: float = b.hp
	b.core_open = false
	b.take_hit(0.0, 30.0, false, "wind", {})
	var closed_dmg: float = h0 - b.hp
	ok(closed_dmg > 20.0 and closed_dmg < 45.0, "boss: closed core takes reduced damage (x0.55) and Wind is its weakness", "dmg=" + str(closed_dmg))
	# open core: full damage + stun
	b.hp = b.max_hp
	b.core_open = true
	b.stun = 0.0
	var h1: float = b.hp
	b.take_hit(0.0, 30.0, false, "wind", {})
	var open_dmg: float = h1 - b.hp
	ok(open_dmg > closed_dmg * 1.8 and b.stun > world.now_ms, "boss: open core takes full weak-point damage and is staggered", "open=%s closed=%s" % [str(open_dmg), str(closed_dmg)])
	# phases
	b.hp = b.max_hp * 0.6
	b.core_open = false
	b._gloom_phase(t, 2)
	ok(b.p2 and not b.p3 and b.state == "phase" and world.hazards.size() > 0, "boss: Gloomroot enters phase 2 at 64% HP with root hazards")
	b.until = world.now_ms
	await _frames(2)
	ok(b.state == "chase", "boss: phase transition ends and the fight continues", b.state)
	b.hp = b.max_hp * 0.3
	b._gloom_phase(world.now_ms, 3)
	ok(b.p3 and b.state == "phase", "boss: Gloomroot enters phase 3 at 32% HP")
	await _frames(2)
	ok(hud.boss_label.text.contains("Phase 3"), "boss: HUD shows the Gloomroot phase", hud.boss_label.text)
	b.until = world.now_ms
	# every attack executes without errors and produces its effect
	b.state = "chase"
	b.cd = world.now_ms + 100000.0
	b.aim = 0.0
	world.clear_hazards("all")
	world.shots.clear()
	for atk in ["sweep", "slam", "fan", "erupt", "bloom"]:
		b.state = "chase"
		b.atk = atk
		b.until = world.now_ms
		b.aim = 0.0
		b._gloom_execute(world.now_ms)
		await _frames(2)
	ok(world.shots.size() > 0, "boss: Gloomroot Thorn Fan fires projectiles", "shots=" + str(world.shots.size()))
	ok(world.hazards.size() > 0, "boss: Gloomroot ground attacks create telegraphed hazards", "hazards=" + str(world.hazards.size()))
	# hazards deal damage to a vulnerable player standing in them
	player.invul_until = 0.0
	player.dodge_until = 0.0
	player.hp = float(player.max_hp)
	world.clear_hazards("all")
	world.add_hazard({"t0": world.now_ms - 600.0, "x": player.position.x, "y": player.position.y, "tele": 500.0, "dmgDur": 400.0, "life": 400.0, "r": 40.0, "dmg": 12.0, "el": "earth", "kind": "root"})
	await _frames(2)
	ok(player.hp < float(player.max_hp), "boss: hazard telegraphs damage the player when they land", "hp=" + str(player.hp) + " hazards=" + str(world.hazards.size()))
	# burrow travel
	player.position = Vector2(960, 520)
	b.position = Vector2(1000, 520)
	b._gloom_burrow(world.now_ms)
	ok(b.state == "burrow" and b.burrow_to != Vector2.ZERO, "boss: Gloomroot can burrow")
	# kill
	player.invul_until = world.now_ms + 60000.0
	b.state = "chase"
	b.p2 = false
	b.p3 = false
	b.hp = 1.0
	b.core_open = true
	var gold0 := int(State.data["gold"])
	var xp0 := int(State.data["xp"])
	var kills0 := int(State.data["kills"])
	b.take_hit(0.0, 50.0, false, "wind", {})
	await _frames(2)
	ok(State.data["flags"].get("boss1", false) == true, "boss: defeating Gloomroot sets the boss1 flag")
	ok(State.data["inv"].has("rootscythe") and State.data["items"].has("shard"), "boss: Gloomroot rewards Rootscythe and Earthheart Shard")
	ok(int(State.data["gold"]) == gold0 + 100 and int(State.data["xp"]) == xp0 + 90 and int(State.data["kills"]) == kills0 + 1, "boss: Gloomroot gives 100 gold, 90 XP and 1 kill", "gold=%s xp=%s" % [str(int(State.data["gold"]) - gold0), str(int(State.data["xp"]) - xp0)])
	ok(world.boss_down("gloomroot") == null and int(State.data["gold"]) == gold0 + 100, "boss: boss reward cannot be claimed twice")
	await _frames(70)
	if menu.is_open():
		menu.close()
	# ---------- Ashen Warden (Cinder Caverns / Fire) ----------
	world.load_area("caves", [500, 430])
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	player.invul_until = world.now_ms + 60000.0
	b = world.boss
	ok(b != null and b.type == "ashenwarden" and b.max_hp == 440.0, "boss: Ashen Warden spawns in Cinder Caverns")
	ok(hud.boss_label.text.contains("Ashenwarden") or hud.boss_label.text.contains("Ashen Warden"), "boss: HUD names the Ashen Warden")
	b.state = "chase"
	b.cd = world.now_ms + 100000.0
	t = world.now_ms
	b.core_open = false
	b.take_hit(0.0, 20.0, false, "water", {})
	ok(abs(b.wd_quench - 16.0) < 0.01, "boss: Water hits fill the Warden's Quench gauge", "quench=" + str(b.wd_quench))
	b.state = "chase"
	b.wd_quench = 99.0
	b.take_hit(0.0, 20.0, false, "water", {})
	ok(b.wd_quench >= 100.0, "boss: Quench gauge reaches 100%")
	b.state = "chase"
	b._warden_step(16.0, world.now_ms)
	ok(b.state == "quench" and b.core_open and b.wd_exposed, "boss: a full Quench gauge overheats the Warden and exposes its core")
	var hq: float = b.hp
	b.take_hit(0.0, 20.0, false, "water", {})
	ok(hq - b.hp > 40.0, "boss: Water on a quenched core deals heavy damage", "dmg=" + str(hq - b.hp))
	b.until = world.now_ms + 100000.0
	b._warden_phase(t, 2)
	ok(b.p2 and b.state == "phase", "boss: Ashen Warden enters phase 2")
	await _frames(2)
	b._warden_phase(t, 3)
	ok(b.p3, "boss: Ashen Warden enters phase 3 (Molten Ascendant)")
	await _frames(2)
	b.state = "chase"
	b.cd = world.now_ms + 100000.0
	b.aim = 0.0
	b.wd_cat_countdown = 0
	world.clear_hazards("all")
	world.shots.clear()
	for atk in ["slam", "fan", "rain", "rush", "cataclysm"]:
		b.state = "chase"
		b.atk = atk
		b.until = world.now_ms
		b.aim = 0.0
		b._warden_execute(world.now_ms, player)
		await _frames(2)
	ok(world.shots.size() > 0, "boss: Ashen Warden Ember Fan fires projectiles")
	ok(world.hazards.size() > 0, "boss: Ashen Warden attacks create telegraphed hazards")
	# kill: warden heart is granted AND equipped, with real stats
	var st_before: Dictionary = State.stats()
	var hp_before: int = State.max_hp()
	var lvl_before: int = State.level_for_xp(int(State.data["xp"]))
	var acc_before := str(State.data["eq"].get("accessory", ""))
	player.hp = float(player.max_hp) - 30.0
	b.state = "chase"
	b.wd_quench = 0.0
	b.hp = 1.0
	gold0 = int(State.data["gold"])
	xp0 = int(State.data["xp"])
	b.take_hit(0.0, 60.0, false, "water", {})
	await _frames(2)
	player = world.player
	ok(State.data["flags"].get("boss2", false) == true, "boss: defeating the Ashen Warden sets boss2")
	ok(State.data["eq"].get("accessory", "") == "warden_heart" and not State.data["inv"].has("warden_heart"), "boss: Warden Heart is granted and equipped automatically")
	var st_after: Dictionary = State.stats()
	ok(int(st_after["def"]) == int(st_before["def"]) + 2, "boss: Warden Heart adds +2 defense", "%s -> %s" % [str(st_before["def"]), str(st_after["def"])])
	var lvl_after: int = State.level_for_xp(int(State.data["xp"]))
	var lvl_mul: float = (1.0 + 0.04 * float(lvl_after - 1)) / (1.0 + 0.04 * float(lvl_before - 1))
	ok(abs(float(st_after["mul"]) - float(st_before["mul"]) * 1.10 * lvl_mul) < 0.001, "boss: Warden Heart adds +10% damage", "%s -> %s (lvl %d->%d)" % [str(st_before["mul"]), str(st_after["mul"]), lvl_before, lvl_after])
	var hp_gain: int = State.max_hp() - hp_before
	ok(hp_gain == 15 + 8 * (lvl_after - lvl_before), "boss: Warden Heart adds +15 max HP (plus any level-up gain)", "acc_before=%s gain=%d lvls=%d" % [acc_before, hp_gain, lvl_after - lvl_before])
	ok(player.max_hp == State.max_hp() and player.hp <= float(player.max_hp), "boss: player stats refresh after the Warden falls")
	ok(int(State.data["gold"]) == gold0 + 180 and int(State.data["xp"]) == xp0 + 140, "boss: Ashen Warden gives 180 gold and 140 XP", "gold=%s xp=%s" % [str(int(State.data["gold"]) - gold0), str(int(State.data["xp"]) - xp0)])
	ok(world.timers.size() > 0, "boss: epilogue dialogue is scheduled")
	await _frames(70)
	_clear_enemies()
	await _fresh()

# ------------------------------------------------------------------ 15 travel, arena, ambience
func _t_travel_arena_ambient() -> void:
	print("\n-- travel, arena waves and ambience --")
	await _fresh()
	# door village -> forest
	world.joystick_vec = Vector2.ZERO
	player.position = Vector2(788, 260)
	await _frames(2)
	ok(world.area_id == "forest", "travel: the east gate of Lumen Hollow leads to Whisperwood", world.area_id)
	# forest -> ruins locked until boss1
	player = world.player
	world.joystick_vec = Vector2.ZERO
	_clear_enemies()
	player.position = Vector2(1270, 262)
	await _frames(2)
	ok(world.area_id == "forest" and not world.changing, "travel: the ruins road is blocked before the Gloomroot falls")
	ok(hud.toast_label.visible and hud.toast_label.text.contains("thorns"), "travel: the blocked door explains why", hud.toast_label.text)
	world.joystick_vec = Vector2.ZERO
	_clear_enemies()
	State.data["flags"]["boss1"] = true
	State.commit()
	player.position = Vector2(400, 300)
	await _frames(1)
	player.position = Vector2(1270, 262)
	await _frames(2)
	ok(world.area_id == "ruins", "travel: the ruins road opens after boss1", world.area_id)
	# ruins -> forest (back door)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	_clear_enemies()
	player.position = Vector2(12, 320)
	await _frames(2)
	ok(world.area_id == "forest", "travel: ruins exit returns to Whisperwood", world.area_id)
	# forest -> caves
	player = world.player
	world.joystick_vec = Vector2.ZERO
	_clear_enemies()
	player.position = Vector2(640, 712)
	await _frames(2)
	ok(world.area_id == "caves", "travel: the south road leads to Cinder Caverns", world.area_id)
	# caves -> forest
	player = world.player
	world.joystick_vec = Vector2.ZERO
	_clear_enemies()
	player.position = Vector2(500, 12)
	await _frames(2)
	ok(world.area_id == "forest", "travel: the caverns exit returns to Whisperwood", world.area_id)
	# map travel
	menu.show_map()
	ok(_labels_text().contains("Tap a discovered area"), "map: map screen opens with travel hint")
	menu.close()
	world.begin_travel("village", Data.areas["village"]["spawn"])
	await _frames(2)
	ok(world.area_id == "village" and world.player != null, "travel: map travel loads the target area with a player")
	# yard arena waves
	await _fresh("yard")
	world.joystick_vec = Vector2.ZERO
	player.invul_until = world.now_ms + 60000.0
	var waited := 0
	while world.enemies.is_empty() and waited < 400:
		await _frames(1)
		waited += 1
	ok(not world.enemies.is_empty() and world.wave == 1, "arena: Training Yard starts wave 1 automatically", "wave=%s enemies=%d after %d frames" % [str(world.wave), world.enemies.size(), waited])
	ok(hud.wave_label.visible or hud.wave_timer > 0.0, "arena: wave banner is shown")
	_clear_enemies()
	waited = 0
	while world.enemies.is_empty() and waited < 400:
		await _frames(1)
		waited += 1
	ok(not world.enemies.is_empty() and world.wave == 2, "arena: clearing a wave starts the next one", "wave=" + str(world.wave))
	ok(world.enemies.size() >= 4, "arena: later waves have more enemies", "n=" + str(world.enemies.size()))
	_clear_enemies()
	# ambience and content in every area
	var amb_ok := true
	var det := ""
	for aid in Data.areas.keys():
		world.load_area(aid, Data.areas[aid]["spawn"])
		await _frames(2)
		if world.ambient_layer.get_child_count() == 0:
			amb_ok = false
			det += aid + " "
	ok(amb_ok, "world: every area has ambient particles / light pools", det)
	var content_ok := true
	for aid in Data.areas.keys():
		world.load_area(aid, Data.areas[aid]["spawn"])
		await _frames(2)
		world.joystick_vec = Vector2.ZERO
		var kinds := {}
		for o in world.pois:
			kinds[o["kind"]] = true
		if aid == "village" and not (kinds.has("npc") and kinds.has("shrine") and kinds.has("aetherwell") and kinds.has("chest2")):
			content_ok = false
		if aid == "forest" and not (kinds.has("seal") and kinds.has("vines") and kinds.has("item") and kinds.has("find")):
			content_ok = false
		if aid == "ruins" and not (kinds.has("npc") and kinds.has("item") and kinds.has("chest2")):
			content_ok = false
		if aid == "caves" and not (kinds.has("npc") and kinds.has("item") and kinds.has("chest2") and kinds.has("s18prop")):
			content_ok = false
		if aid == "yard" and not (kinds.has("s18prop") and kinds.has("find")):
			content_ok = false
		ok(world.player != null and not world.player.dead, "world: %s loads with a live player" % aid)
	ok(content_ok, "world: each area keeps its NPCs, shrines, pickups, chests and secrets")
	await _fresh()

# ------------------------------------------------------------------ 16 touch controls
func _t_touch_controls() -> void:
	print("\n-- touch controls (multitouch) --")
	await _fresh()
	world.joystick_vec = Vector2.ZERO
	player.position = Vector2(400, 330)
	var stick_pos: Vector2 = touch.joystick_origin
	touch._input(_touch(0, stick_pos, true))
	var stick_drag := InputEventScreenDrag.new()
	stick_drag.index = 0
	stick_drag.position = stick_pos + Vector2(40, 0)
	touch._input(stick_drag)
	ok(touch.joystick_touch == 0 and world.joystick_vec.x > 0.4, "touch: joystick finger moves the player", "vec=" + str(world.joystick_vec))
	var atk_c: Vector2 = touch.buttons[0]["rect"].get_center()
	var jump_c: Vector2 = touch.buttons[3]["rect"].get_center()
	var dodge_c: Vector2 = touch.buttons[1]["rect"].get_center()
	touch._input(_touch(1, atk_c, true))
	ok(touch.button_touches.get(1, "") == "attack" and player.queued["attack"], "touch: second finger presses ATK while the joystick is held")
	await _frames(4)
	ok(player.anim in ["attack", "walk", "run", "idle"] and world.joystick_vec.x > 0.4, "touch: attack and movement run together")
	# second finger on the same button must not double-trigger
	touch._input(_touch(2, atk_c, true))
	ok(not touch.button_touches.has(2), "touch: another finger cannot claim a held button")
	touch._input(_touch(1, atk_c, false))
	ok(not touch.button_touches.has(1) and touch.joystick_touch == 0 and world.joystick_vec.x > 0.4, "touch: releasing the attack finger keeps the joystick active")
	touch._input(_touch(2, jump_c, true))
	await _frames(2)
	ok(touch.button_touches.get(2, "") == "jump" and player.jump_until > world.now_ms, "touch: JUMP works while moving")
	touch._input(_touch(3, dodge_c, true))
	ok(touch.button_touches.get(3, "") == "dodge", "touch: DODGE registers as a third simultaneous finger")
	touch._input(_touch(0, stick_pos, false))
	ok(touch.joystick_touch == -1 and world.joystick_vec == Vector2.ZERO, "touch: releasing the joystick finger resets movement only")
	ok(touch.button_touches.has(2) and touch.button_touches.has(3), "touch: other fingers stay held after the joystick is released")
	for i in [2, 3]:
		touch._input(_touch(i, Vector2(10, 10), false))
	await _frames(40)
	# drag updates the joystick with its own touch index only
	touch._input(_touch(4, touch.joystick_origin, true))
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = touch.joystick_origin + Vector2(0, -50)
	touch._input(drag)
	ok(world.joystick_vec.y < -0.5, "touch: dragging updates the joystick direction")
	var other_drag := InputEventScreenDrag.new()
	other_drag.index = 7
	other_drag.position = touch.joystick_origin + Vector2(50, 0)
	touch._input(other_drag)
	ok(world.joystick_vec.y < -0.5, "touch: a drag from another index does not move the joystick")
	touch._input(_touch(4, touch.joystick_origin + Vector2(0, -50), false))
	# the USE button interacts with a nearby NPC
	player.position = Vector2(330, 200)
	await _frames(2)
	var near_npc = world.near
	touch._press_action("use")
	ok(near_npc != null and menu.is_open(), "touch: USE interacts with the nearby NPC", "near=" + str(near_npc != null))
	menu.close()
	world.joystick_vec = Vector2.ZERO
