extends Node
## Stage 27 combat audit suite. Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/StageCombatAuditTests.tscn
## Exit code 0 = all checks passed. Excluded from APK exports.
##
## Covers: weapon attachment (all weapons, facings, attack frames, squash),
## elemental slash FX geometry / follow / lifetime / colour for every emblem,
## facing and combo step, hit detection against the drawn range, and combat
## feedback (weak, resist, reactions, damage numbers, impact bursts, sounds).

var main = null
var world = null
var hud = null
var menu = null
var touch = null
var player = null
var passed := 0
var failed := 0
var fails: Array = []

const DIRS := [[0.0, "right"], [PI * 0.5, "down"], [PI, "left"], [-PI * 0.5, "up"]]
# weapon id, weapon kind, FX texture key
const WEAPONS := [["blade", "sword", "sword"], ["cinder_edge", "sword", "sword"], ["gale_spear", "spear", "wp_spear"], ["rootscythe", "scythe", "wp_scythe"]]
# neutral (no weakness, no resistance) enemy element for each attacker element
const NEUTRAL := {"fire": "earth", "water": "wind", "earth": "fire", "wind": "water"}
const SLIME_R := 10.0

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
	print("\n==== STAGE 27 COMBAT AUDIT: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "village") -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	State.commit()
	world.joystick_vec = Vector2.ZERO
	world.load_area(area)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.use_pressed = false
	player.joystick_override = Vector2.ZERO
	player.move_input = Vector2.ZERO

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _ready_attack() -> void:
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.hit_stun = 0.0
	player.dodge_until = 0.0
	player.velocity = Vector2.ZERO
	player.sprite.scale = Vector2(0.25, 0.25)
	player.jump_lift = 0.0

func _combo_attack(big: bool) -> void:
	# big=false -> combo 1 (dir +1); big=true -> combo 3 (dir -1)
	player.combo = 2 if big else 0
	player.combo_at = world.now_ms if big else -99999.0
	player.attack()

func tex_key_of(p) -> String:
	var wk: String = p.weapon_kind()
	if wk == "sword":
		return "sword"
	return "wp_" + wk

func _fx(tag: String) -> Array:
	var out: Array = []
	for q in world._fx_anims:
		if str(q.get("tag", "")) == tag:
			out.append(q)
	return out

func _drop_fx() -> void:
	for q in world._fx_anims:
		var n = q["node"]
		if is_instance_valid(n):
			n.queue_free()
	world._fx_anims.clear()
	for q in world._fx_parts:
		var sp = q["node"]
		if is_instance_valid(sp):
			sp.queue_free()
	world._fx_parts.clear()
	# Stage 40: sword trails and special-attack effects live in their own arrays
	for n in world.sword_trails.duplicate():
		if is_instance_valid(n):
			n.queue_free()
	world.sword_trails.clear()
	for n in world.special_fx_nodes.duplicate():
		if is_instance_valid(n):
			n.queue_free()
	world.special_fx_nodes.clear()

func _trails() -> Array:
	var out: Array = []
	for n in world.sword_trails:
		if is_instance_valid(n) and not n.done:
			out.append(n)
	return out

func _col_close(c: Color, hexv: int) -> bool:
	var e: Color = Data.color_of(hexv)
	return abs(c.r - e.r) < 0.02 and abs(c.g - e.g) < 0.02 and abs(c.b - e.b) < 0.02

func _count_text(text: String) -> int:
	var n := 0
	for c in world.fx_layer.get_children():
		if c is Label and c.text == text:
			n += 1
	return n

func _spawn_slime(elm: String, x: float, y: float):
	var e = world.spawn_enemy(elm, "slime", x, y)
	e.stun = world.now_ms + 5000.0
	e.state = "idle"
	e.velocity = Vector2.ZERO
	e.position = Vector2(x, y)
	return e

func _run_all() -> void:
	await _t_slash_geometry()
	await _t_follow_lifetime()
	await _t_weapons_and_frames()
	await _t_hit_matches_animation()
	await _t_feedback()
	await _t_switch_colour()
	await _t_world_cleanup_and_budget()

# ------------------------------------------------------------------ 1 slash FX geometry
func _t_slash_geometry() -> void:
	print("\n-- slash FX geometry: every emblem, facing and combo step --")
	await _fresh()
	_clear_enemies()
	player.position = Vector2(400, 330)
	for ei in 4:
		var elm: String = str(Data.order[ei])
		var E: Dictionary = Data.el[elm]
		var col := int(E["col"])
		var P: Dictionary = world.EMB_FX[elm]
		for di in DIRS.size():
			var f: float = DIRS[di][0]
			var dn: String = DIRS[di][1]
			for big in [false, true]:
				player.el_idx = ei
				player.el = elm
				player.face = f
				_ready_attack()
				_drop_fx()
				var anim0: int = world._fx_anims.size()
				var part0: int = world._fx_parts.size()
				_combo_attack(big)
				var tagline := "%s %s %s" % [elm, dn, "finisher" if big else "hit"]
				var dir: int = 1 if player.combo % 2 == 1 else -1
				var rng: float = float(E["range"]) * (1.3 if big else 1.0)
				var s: float = rng / 124.0
				var sl: Array = _fx("slash")
				var sw: Array = _fx("swing")
				var tr: Array = _trails()
				var is_sword: bool = player.weapon_kind() == "sword"
				var pose: Dictionary = Data.poses["attack"][dn][0]
				var bx: float = player.sprite.scale.x / 0.25
				var by: float = player.sprite.scale.y / 0.25
				var exp_grip: Vector2 = player.position + Vector2((float(pose["x"]) - 16.0) * bx, (float(pose["y"]) - 20.0) * by)
				var exp_layers: int = 3 if elm == "wind" else 4 + (1 if elm == "water" else 0) + (1 if elm == "earth" else 0) + (1 if big else 0)
				ok(sl.size() == exp_layers, tagline + ": reference layer count", str(sl.size()))
				if is_sword:
					ok(tr.size() == 1 and sw.is_empty(), tagline + ": one blade-hugging trail, no detached sword silhouette", "trails=%d swing=%d" % [tr.size(), sw.size()])
				else:
					ok(sw.size() == 1 and tr.is_empty(), tagline + ": one held-weapon swing trail", "trails=%d swing=%d" % [tr.size(), sw.size()])
				var attach_ok := true
				var flip_ok := true
				var body_ok := false
				var max_reach := 0.0
				var detail := ""
				for q in sl:
					var node: Node2D = q["node"]
					var sp: Sprite2D = q["sprite"]
					if node.get_parent() != world.fx_layer:
						attach_ok = false
						detail = "parent"
					if node.position.distance_to(exp_grip) > 0.51 or node.position.distance_to(player.position) > 16.0:
						attach_ok = false
						detail = "pos %s vs grip %s" % [str(node.position), str(exp_grip)]
					if abs(float(q["rot0"]) - (f - dir * 0.4)) > 0.001 or abs(float(q["rot1"]) - (f + dir * 0.3)) > 0.001:
						attach_ok = false
						detail = "rot"
					if abs(sp.offset.x) > 0.01 or abs(sp.offset.y + 128.0) > 0.01:
						attach_ok = false
						detail = "pivot offset %s" % str(sp.offset)
					if abs(node.rotation - float(q["rot0"])) > 0.001:
						attach_ok = false
						detail = "start rotation"
					var reach: float = maxf(float(q["sx0"]), float(q["sx1"])) * 124.0
					max_reach = maxf(max_reach, reach)
					if (float(sp.scale.y) < 0.0) != (dir < 0):
						flip_ok = false
					if elm == "wind":
						if str(q["tex"]) == "fx_slash_thin" and int(q["tint"]) == int(P["acc"]) and abs(float(q["sx0"]) - s * 0.9) < 0.0001:
							body_ok = true
					elif str(q["tex"]) == "fx_slash" and abs(int(q["tint"]) - world._lerp_hex(col, 0xffffff, 0.4)) < 2 and abs(float(q["sx0"]) - s * 0.88) < 0.0001:
						body_ok = true
					var mid_e: float = world._fx_out_cubic(0.5)
					var mid: float = lerp(float(q["rot0"]), float(q["rot1"]), mid_e)
					var tip: Vector2 = node.position + Vector2(cos(mid), sin(mid)) * rng
					if tip.distance_to(player.position) > rng + 16.0:
						attach_ok = false
						detail = "tip too far"
				ok(attach_ok, tagline + ": every layer pivots on the weapon grip and matches the facing", detail)
				ok(flip_ok, tagline + ": negative combo mirrors the sweep")
				ok(body_ok, tagline + ": bright body layer uses the emblem colour and range scale")
				ok(max_reach <= rng * 1.29 and max_reach >= rng * 0.95, tagline + ": slash radius matches the attack range", "reach=%.2f rng=%.2f" % [max_reach, rng])
				var sweep_ok := true
				for q in sl:
					var e_mid: float = world._fx_out_cubic(0.5)
					var mid2: float = lerp(float(q["rot0"]), float(q["rot1"]), e_mid)
					if cos(mid2 - f) < 0.9:
						sweep_ok = false
					if abs(float(q["dur"]) - (150.0 if elm == "wind" else 190.0)) > 0.01:
						sweep_ok = false
				ok(sweep_ok, tagline + ": sweep stays along the facing and lasts one attack animation")
				# swing trail
				if sw.size() == 1:
					var qs: Dictionary = sw[0]
					var sn: Node2D = qs["node"]
					var ssp: Sprite2D = qs["sprite"]
					ok(sn.position.distance_to(exp_grip) < 0.51, tagline + ": swing trail starts at the weapon grip")
					ok(abs(float(qs["rot0"]) - (f - dir * 0.95)) < 0.001 and abs(float(qs["rot1"]) - (f + dir * 0.95)) < 0.001, tagline + ": swing trail sweeps from -0.95 to +0.95 rad across the facing")
					ok(int(qs["tint"]) == col and str(qs["tex"]) == tex_key_of(player), tagline + ": held weapon trail is the weapon art in the emblem colour", str(qs["tex"]))
					ok(abs(float(qs["dur"]) - (90.0 if elm == "wind" else 130.0)) < 0.01, tagline + ": swing trail timing matches the attack")
					if ssp == null:
						flip_ok = false
				if tr.size() == 1:
					var stn: Node2D = tr[0]
					var bright_hex: int = world._lerp_hex(col, 0xffffff, 0.45)
					ok(stn.position.distance_to(exp_grip) < 0.51 and abs(stn.rotation - player.blade_angle()) < 0.001, tagline + ": blade trail starts at the hand and matches the baked blade angle", "pos=%s vs %s rot=%.3f vs %.3f" % [str(stn.position), str(exp_grip), stn.rotation, player.blade_angle()])
					ok(str(tr[0].trail.texture.resource_path).contains("fx_slash_thin") and _col_close(tr[0].trail.modulate, bright_hex), tagline + ": blade trail is a short light arc in the emblem colour")
					var reach: float = tr[0].trail.scale.x * 124.0
					ok(reach <= 31.0 and reach >= 13.0 and tr[0].glint.position.length() <= 12.01, tagline + ": blade trail reach sits on the sword, not oversized", "reach=%.1f glint=%.1f" % [reach, tr[0].glint.position.length()])
					var tz_abs: int = stn.z_index + int(world.fx_layer.z_index)
					var want_dz: int = -1 if dn == "up" else 1
					ok(tz_abs == player.z_index + want_dz, tagline + ": blade trail sorts in the character layer", "z=%d player=%d" % [tz_abs, player.z_index])
				# arc particles
				var parts: Array = world._fx_parts.slice(part0)
				var nmul: float = 1.6 if big else 1.0
				var exp_parts: int = int(round(6.0 * nmul)) if elm == "fire" else (int(round(5.0 * nmul)) if elm == "water" else (4 + int(round(3.0 * nmul)) if elm == "earth" else int(round(4.0 * nmul))))
				ok(parts.size() == exp_parts, tagline + ": arc particle count", str(parts.size()))
				var part_ok := true
				var part_detail := ""
				for q in parts:
					var psp: Sprite2D = q["node"]
					var d: float = psp.position.distance_to(exp_grip)
					if d > rng + 1.5 or d < rng * 0.55:
						part_ok = false
						part_detail = "d=%.1f rng=%.1f" % [d, rng]
				ok(part_ok, tagline + ": arc particles spawn on the weapon arc, not off in the world", part_detail)
				ok(world._fx_anims.size() > anim0 and world._fx_parts.size() > part0, tagline + ": attack adds its FX to the world")

# ------------------------------------------------------------------ 2 follow + lifetime
func _t_follow_lifetime() -> void:
	print("\n-- slash FX tracks the weapon swing and ends with the attack animation --")
	await _fresh()
	_clear_enemies()
	player.position = Vector2(400, 330)
	player.face = 0.0
	player.el_idx = 0
	player.el = "fire"
	_ready_attack()
	_drop_fx()
	_combo_attack(false)
	var t_attack: float = world.now_ms
	var sl: Array = _fx("slash")
	ok(sl.size() == 4, "fire slash spawns four layers", str(sl.size()))
	var nodes: Array = []
	var glued := true
	var first_pos: Vector2 = sl[0]["node"].position
	var moved_with_frame := false
	for q in sl:
		nodes.append(q["node"])
		if abs(float(q["t0"]) - float(q.get("delay", 0.0)) - t_attack) > 0.01:
			glued = false
	ok(glued, "slash layers start on the attack frame (afterimages are offset only by their own delay)")
	var t0_pose: float = sl[0]["t0"]
	for i in 6:
		await _frames(1)
		for q in sl:
			var n: Node2D = q["node"]
			# the 90 ms squash tween moves the grip a fraction of a pixel between physics ticks
			if is_instance_valid(n) and n.visible and n.position.distance_to(player.grip_point()) > 1.0:
				glued = false
		if is_instance_valid(sl[0]["node"]) and sl[0]["node"].position.distance_to(first_pos) > 0.4:
			moved_with_frame = true
	ok(glued, "slash layers stay glued to the weapon grip every frame")
	ok(player.anim_frame >= 1, "attack animation advances while the slash plays", "frame=" + str(player.anim_frame))
	ok(moved_with_frame, "slash pivot follows the hand pose between attack frames")
	ok(player.anim == "attack" and player.attack_anim_until > world.now_ms, "attack animation still active at ~100 ms")
	player.position += Vector2(24, 10)
	await _frames(1)
	var glued2 := true
	for q in sl:
		var n: Node2D = q["node"]
		if is_instance_valid(n) and n.visible and n.position.distance_to(player.grip_point()) > 0.05:
			glued2 = false
	ok(glued2, "slash layers follow Ayla when she moves during the swing")
	await _frames(12)
	var still := 0
	for q in sl:
		if is_instance_valid(q["node"]):
			still += 1
	ok(still == 0 and _fx("slash").is_empty(), "slash layers are freed when the attack animation ends", "still=" + str(still))
	ok(_fx("swing").is_empty() and _trails().is_empty(), "weapon trail is gone after its sweep")
	ok(player.anim != "attack" or world.now_ms > player.attack_anim_until, "attack animation has ended")
	await _frames(42)
	ok(world._fx_parts.is_empty(), "slash particles expire; no FX leak", str(world._fx_parts.size()))
	ok(world._fx_anims.is_empty(), "no FX animation entries leak", str(world._fx_anims.size()))
	ok(t0_pose > 0.0, "attack clock advanced")

# ------------------------------------------------------------------ 3 weapons + all attack frames/dirs
func _t_weapons_and_frames() -> void:
	print("\n-- weapon attachment: every weapon, facing and attack frame --")
	for wi in WEAPONS.size():
		var wid: String = WEAPONS[wi][0]
		var kind: String = WEAPONS[wi][1]
		var tex_key: String = WEAPONS[wi][2]
		var held: bool = kind != "sword"
		await _fresh()
		_clear_enemies()
		State.give_item(wid)
		State.equip(wid)
		player.refresh_gear()
		ok(player.weapon_kind() == kind, wid + ": weapon kind is " + kind, player.weapon_kind())
		ok(player.held_weapon.visible == held, wid + ": held overlay " + ("shown" if held else "hidden (baked sword frames)"))
		if held:
			ok(player.held_weapon.texture != null and player.held_weapon.texture.resource_path.contains(tex_key), wid + ": held weapon texture " + tex_key)
		# attachment across every facing, every attack frame, and the squash pulse
		var attach_ok := true
		var squash_ok := true
		var detail := ""
		for di in DIRS.size():
			var dn: String = DIRS[di][1]
			for fr in 4:
				player.anim = "attack"
				player.anim_dir = dn
				player.anim_frame = fr
				player.sprite.scale = Vector2(0.25, 0.25)
				player.jump_lift = 0.0
				player._update_held_weapon()
				var pose: Dictionary = Data.poses["attack"][dn][fr]
				var exp := Vector2(float(pose["x"]) - 16.0, float(pose["y"]) - 20.0)
				if held and (player.held_weapon.position.distance_to(exp) > 0.001 or abs(player.held_weapon.rotation - float(pose["a"])) > 0.001):
					attach_ok = false
					detail = "%s frame %d: pos %s vs %s, rot %.3f vs %.3f" % [dn, fr, str(player.held_weapon.position), str(exp), player.held_weapon.rotation, float(pose["a"])]
				# shock the pose into the squash pulse used by attack()
				player.sprite.scale = Vector2(0.2875, 0.225)
				player._update_held_weapon()
				var sq := Vector2((float(pose["x"]) - 16.0) * (0.2875 / 0.25), (float(pose["y"]) - 20.0) * (0.225 / 0.25))
				if held and player.held_weapon.position.distance_to(sq) > 0.001:
					squash_ok = false
				if abs(player.grip_point().distance_to(player.position + sq)) > 0.001:
					squash_ok = false
		ok(attach_ok, wid + ": weapon grip and rotation match the pose data for all 4 facings x 4 attack frames", detail)
		ok(squash_ok, wid + ": weapon and hand anchor follow the squash pulse")
		# all four facings: the trail follows this weapon's art, grip and (for the
		# baked sword) the real blade angle of the attack frame
		var swing_ok := true
		var sdetail := ""
		player.position = Vector2(400, 330)
		for di in DIRS.size():
			var f: float = DIRS[di][0]
			var dn: String = str(DIRS[di][1])
			player.face = f
			_ready_attack()
			player.combo = 0
			player.combo_at = -99999.0
			_drop_fx()
			player.attack()
			var pose0: Dictionary = Data.poses["attack"][dn][0]
			var exp_p0: Vector2 = player.position + Vector2((float(pose0["x"]) - 16.0) * (0.2875 / 0.25), (float(pose0["y"]) - 20.0) * (0.225 / 0.25))
			if held:
				var sw: Array = _fx("swing")
				if sw.size() != 1 or not _trails().is_empty():
					swing_ok = false
					sdetail = "no swing"
					continue
				var q: Dictionary = sw[0]
				var sp: Sprite2D = q["sprite"]
				var tex: Texture2D = sp.texture
				if tex == null or not tex.resource_path.contains(tex_key):
					swing_ok = false
					sdetail = "texture"
				if q["node"].position.distance_to(exp_p0) > 0.01:
					swing_ok = false
					sdetail = "pivot %s vs %s" % [str(q["node"].position), str(exp_p0)]
				var ecol := Data.color_of(int(Data.el[player.el]["col"]), 1.0)
				if abs(float(q["a"]) - 0.45) > 0.001 or abs(sp.modulate.r - ecol.r) > 0.02 or abs(sp.modulate.g - ecol.g) > 0.02 or abs(sp.modulate.b - ecol.b) > 0.02:
					swing_ok = false
					sdetail = "alpha %.2f / tint %s" % [float(q["a"]), str(sp.modulate)]
				if abs(float(q["dur"]) - (90.0 if player.el == "wind" else 130.0)) > 0.01:
					swing_ok = false
			else:
				var tr: Array = _trails()
				var sw2: Array = _fx("swing")
				if tr.size() != 1 or not sw2.is_empty():
					swing_ok = false
					sdetail = "no blade trail"
					continue
				var st: Node2D = tr[0]
				if not str(st.trail.texture.resource_path).contains("fx_slash_thin"):
					swing_ok = false
					sdetail = "texture"
				if not _col_close(st.trail.modulate, world._lerp_hex(int(Data.el[player.el]["col"]), 0xffffff, 0.45)):
					swing_ok = false
					sdetail = "tint %s" % str(st.trail.modulate)
				if st.position.distance_to(exp_p0) > 0.01:
					swing_ok = false
					sdetail = "pivot %s vs %s" % [str(st.position), str(exp_p0)]
				if abs(st.rotation - player.blade_angle()) > 0.001:
					swing_ok = false
					sdetail = "blade angle %.3f vs %.3f" % [st.rotation, player.blade_angle()]
				if str(st.get_parent().name) != "Fx":
					swing_ok = false
					sdetail = "parent"
		ok(swing_ok, wid + ": trail uses " + (tex_key if held else "the blade arc") + " in all four facings", sdetail)
		# finisher widens the trail
		player.face = 0.0
		_ready_attack()
		_drop_fx()
		_combo_attack(true)
		var swb: Array = _fx("swing")
		if held and swb.size() == 1:
			var exp_sc: float = 1.4 * 0.8
			ok(abs(float(swb[0]["sx0"]) - exp_sc) < 0.001, wid + ": finisher scales the swing trail x1.4", str(swb[0]["sx0"]))
		elif not held and _trails().size() == 1:
			var trb: Array = _trails()
			ok(abs(trb[0].trail.scale.x - 0.13 * 1.22) < 0.01, wid + ": finisher widens the blade arc", str(trb[0].trail.scale.x))
		else:
			ok(false, wid + ": finisher trail exists")
		# full attack animation plays frames 0..3
		var seen: Dictionary = {}
		player.anim = ""
		player.sprite.scale = Vector2(0.25, 0.25)
		player.set_anim("attack", "right", true)
		for i in 14:
			player._advance_anim(16.67)
			seen[player.anim_frame] = true
		ok(seen.has(0) and seen.has(1) and seen.has(2) and seen.has(3), wid + ": attack animation runs through all 4 frames", str(seen.keys()))
	_drop_fx()

# ------------------------------------------------------------------ 4 hit detection vs drawn range
func _t_hit_matches_animation() -> void:
	print("\n-- attacks hit where the slash is drawn: every emblem and facing --")
	await _fresh()
	_clear_enemies()
	player.position = Vector2(400, 330)
	var all_ok := true
	var fx_ok := true
	var dmg_ok := true
	var detail := ""
	for ei in 4:
		var elm: String = str(Data.order[ei])
		var E: Dictionary = Data.el[elm]
		var rng: float = float(E["range"])
		var neutral_el: String = str(NEUTRAL[elm])
		for di in DIRS.size():
			var f: float = DIRS[di][0]
			var dn: String = DIRS[di][1]
			var dirv := Vector2(cos(f), sin(f))
			player.el_idx = ei
			player.el = elm
			player.face = f
			for e in world.enemies.duplicate():
				world.remove_enemy(e)
			_drop_fx()
			_ready_attack()
			# inside the range edge (front), outside the range edge (front), and behind
			var ein = _spawn_slime(neutral_el, 0, 0)
			var eout = _spawn_slime(neutral_el, 0, 0)
			var eback = _spawn_slime(neutral_el, 0, 0)
			ein.position = player.position + dirv * (rng + SLIME_R - 1.0)
			eout.position = player.position + dirv * (rng + SLIME_R + 2.0)
			eback.position = player.position - dirv * (rng * 0.4)
			ein.hp = ein.max_hp
			eout.hp = eout.max_hp
			eback.hp = eback.max_hp
			player.combo = 0
			player.combo_at = -99999.0
			player.attack()
			var tagname := "%s %s" % [elm, dn]
			if ein.hp >= ein.max_hp or eout.hp < eout.max_hp or eback.hp < eback.max_hp:
				all_ok = false
				detail = "in=%s out=%s back=%s" % [str(ein.hp), str(eout.hp), str(eback.hp)]
			# damage number and impact burst land on the enemy that was hit
			var exp_dmg: int = int(max(1.0, round(10.0 * float(E["dmg"]) * float(player.stat.get("mul", 1.0)))))
			var lost: float = ein.max_hp - ein.hp
			if abs(lost - float(exp_dmg)) > 0.01 or _count_text(str(exp_dmg)) < 1:
				dmg_ok = false
				detail = "lost=%.1f exp=%d" % [lost, exp_dmg]
			var imp: Array = _fx("impact")
			var burst_ok: bool = imp.size() == 1
			if burst_ok:
				var inode: Node2D = imp[0]["node"]
				if inode.position.distance_to(Vector2(ein.position.x, ein.position.y - 6.0)) > 0.01:
					burst_ok = false
					detail = "impact at %s, enemy at %s" % [str(inode.position), str(ein.position)]
			if not burst_ok:
				fx_ok = false
	ok(all_ok, "hitbox: enemy inside the forward range is hit; outside the range and behind are not (all emblems x 4 facings)", detail)
	ok(dmg_ok, "damage: HP loss equals the damage number shown", detail)
	ok(fx_ok, "impact burst appears on the enemy that was hit, at its position", detail)
	# angular edge: the drawn arc spans about +-1 rad; a target at 90 degrees is not hit
	player.el_idx = 0
	player.el = "fire"
	player.face = 0.0
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	_drop_fx()
	_ready_attack()
	var eside = _spawn_slime("earth", 400.0 + 20.0 * cos(1.5), 330.0 + 20.0 * sin(1.5))
	eside.stun = world.now_ms + 5000.0
	player.combo = 0
	player.combo_at = -99999.0
	player.attack()
	ok(eside.hp >= eside.max_hp, "hitbox: a target at 86 degrees from the facing is outside the slash arc", str(eside.hp))
	_clear_enemies()
	_drop_fx()

# ------------------------------------------------------------------ 5 feedback
func _t_feedback() -> void:
	print("\n-- combat feedback: weakness, resistance, reactions, impact bursts, sounds --")
	await _fresh()
	_clear_enemies()
	player.position = Vector2(400, 330)
	player.face = 0.0
	# resist: fire vs fire slime
	var ef = _spawn_slime("fire", 426, 330)
	player.el_idx = 0
	player.el = "fire"
	_ready_attack()
	_drop_fx()
	_combo_attack(false)
	ok(_count_text("RESIST") >= 1, "feedback: fire on a fire slime shows RESIST")
	var pmul: float = float(player.stat.get("mul", 1.0))
	var exp_res: int = int(max(1.0, round(10.0 * 1.5 * pmul * 0.5)))
	ok(_count_text(str(exp_res)) >= 1 and ef.hp >= ef.max_hp - exp_res - 0.01, "feedback: resisted damage is halved and shown", "exp=%d hp=%.1f" % [exp_res, ef.hp])
	ok(ef.hurt_flash_until > world.now_ms and abs(ef.hurt_flash_col.r - 1.8) < 0.01, "feedback: a normal/resisted hit flashes white")
	ok(_fx("impact").size() == 1, "feedback: a normal hit spawns one impact ring")
	# weak: water vs fire slime
	player.switch_ready = 0.0
	player.switch_el(1)
	_ready_attack()
	ef.position = Vector2(426, 330)
	ef.hp = ef.max_hp
	_drop_fx()
	_combo_attack(false)
	ok(_count_text("WEAK!") >= 1, "feedback: water on a fire slime shows WEAK!")
	var exp_weak: int = int(max(1.0, round(10.0 * 1.0 * pmul * 1.75)))
	ok(_count_text(str(exp_weak) + "!") >= 1, "feedback: weak damage is larger and marked with !", "exp=%d!" % exp_weak)
	var wcol: Color = Data.color_of(int(Data.el["water"]["col"])) * 1.8
	ok(abs(ef.hurt_flash_col.r - wcol.r) < 0.01 and abs(ef.hurt_flash_col.g - wcol.g) < 0.01 and abs(ef.hurt_flash_col.b - wcol.b) < 0.01 and abs(ef.hurt_flash_col.b - 1.8) < 0.01, "feedback: a weak hit flashes in the striking element colour", str(ef.hurt_flash_col))
	ok(_fx("impact").size() == 2, "feedback: a strong hit spawns the ring plus a white core flash", str(_fx("impact").size()))
	ok(ef.slow_until > world.now_ms, "feedback: water applies slow")
	# sounds exist for swing, hit, element and reactions
	var snd_ok := Sfx._cache.has("swing") and Sfx._cache.has("hit") and Sfx._cache.has("react")
	for elm in Data.order:
		snd_ok = snd_ok and Sfx._cache.has("elem_" + str(elm))
	ok(snd_ok, "sounds: swing, hit, reaction and all four element sounds are loaded")
	_clear_enemies()
	# reaction VAPORIZE: water on a burning enemy
	var ev = _spawn_slime("earth", 426, 330)
	player.el_idx = 0
	player.el = "fire"
	_ready_attack()
	_drop_fx()
	_combo_attack(false)
	ok(ev.burn_until > world.now_ms, "reaction: fire applies burn")
	player.switch_ready = 0.0
	player.switch_el(1)
	_ready_attack()
	_combo_attack(false)
	ok(_count_text("VAPORIZE!") >= 1, "reaction: water on a burning enemy triggers VAPORIZE!")
	ok(ev.burn_until <= 0.0, "reaction: VAPORIZE consumes the burn")
	var vap_base: float = 10.0 * float(Data.el["water"]["dmg"]) * pmul
	var vap_soft: float = max(1.0, round(vap_base * 0.75)) # water is soft against earth
	var exp_vap: int = int(round(vap_soft * 1.35))
	ok(_count_text(str(exp_vap) + "!") >= 1 or _count_text(str(exp_vap)) >= 1, "reaction: VAPORIZE damage is boosted (x1.35) and shown", "exp=%d" % exp_vap)
	_clear_enemies()
	# reaction MIRED: earth on a slowed enemy
	var em = _spawn_slime("wind", 426, 330)
	player.switch_ready = 0.0
	player.switch_el(1)
	_ready_attack()
	_combo_attack(false)
	ok(em.slow_until > world.now_ms, "reaction: water applies slow before the earth hit")
	player.switch_ready = 0.0
	player.switch_el(2)
	_ready_attack()
	var t_mire: float = world.now_ms
	_combo_attack(false)
	ok(_count_text("MIRED!") >= 1, "reaction: earth on a slowed enemy triggers MIRED!")
	ok(em.slow_until <= 0.0 and em.stun >= t_mire + 899.0, "reaction: MIRED clears the slow and binds the enemy for 900 ms", "stun=%.0f now=%.0f" % [em.stun, t_mire])
	_clear_enemies()
	# reaction WILDFIRE: wind on a burning enemy spreads burn to a neighbour
	var ew1 = _spawn_slime("water", 426, 320)
	var ew2 = _spawn_slime("water", 420, 395)
	player.switch_ready = 0.0
	player.switch_el(0)
	_ready_attack()
	_combo_attack(false)
	ok(ew1.burn_until > world.now_ms and ew2.burn_until <= world.now_ms, "reaction: only the struck enemy burns before WILDFIRE")
	player.switch_ready = 0.0
	player.switch_el(3)
	_ready_attack()
	_combo_attack(false)
	ok(_count_text("WILDFIRE!") >= 1, "reaction: wind on a burning enemy triggers WILDFIRE!")
	ok(ew2.burn_until > world.now_ms and ew2.hp >= ew2.max_hp, "reaction: WILDFIRE spreads burn to a neighbour within 95 px", "burn=%.0f hp=%.1f" % [ew2.burn_until, ew2.hp])
	_clear_enemies()
	_drop_fx()

# ------------------------------------------------------------------ 6 emblem switching
func _t_switch_colour() -> void:
	print("\n-- emblem switching updates the combat effects --")
	await _fresh()
	_clear_enemies()
	player.position = Vector2(400, 330)
	player.face = 0.0
	var seen_cols: Array = []
	var cols_ok := true
	var detail := ""
	for ei in 4:
		var elm: String = str(Data.order[ei])
		var col := int(Data.el[elm]["col"])
		player.switch_ready = 0.0
		player.switch_el(ei)
		_ready_attack()
		_drop_fx()
		_combo_attack(false)
		var sl: Array = _fx("slash")
		var sw: Array = _fx("swing")
		var bright: int = int(world.EMB_FX["wind"]["acc"]) if elm == "wind" else world._lerp_hex(col, 0xffffff, 0.4)
		var has_col := false
		var has_bright := false
		var wrong := false
		for q in sl:
			var tint := int(q["tint"])
			if tint == col:
				has_col = true
			elif abs(tint - bright) <= 1:
				has_bright = true
			elif ei < 4 and (str(q["tex"]) in ["fx_slash", "fx_slash_thin"]):
				# shades / accents of the same element are allowed; other element colours are not
				var other := false
				for oj in 4:
					if oj != ei and int(Data.el[str(Data.order[oj])]["col"]) == tint:
						other = true
				if other:
					wrong = true
					detail = "%s layer has colour %06x" % [elm, tint]
		if not has_col or not has_bright or wrong:
			cols_ok = false
			if detail == "":
				detail = "%s col=%s bright=%s wrong=%s" % [elm, str(has_col), str(has_bright), str(wrong)]
		var tr: Array = _trails()
		if sw.size() == 1 and int(sw[0]["tint"]) != col:
			cols_ok = false
			detail = "%s swing tint %06x != %06x" % [elm, int(sw[0]["tint"]), col]
		elif tr.size() == 1 and not _col_close(tr[0].trail.modulate, world._lerp_hex(col, 0xffffff, 0.45)):
			cols_ok = false
			detail = "%s blade trail tint %s" % [elm, str(tr[0].trail.modulate)]
		seen_cols.append(col)
		# particles carry the element's colour family (fire is warm, water is cool, ...)
		var warm_ok := true
		for q in world._fx_parts:
			var c: Color = q["col"]
			if elm == "fire" and c.r < 0.8:
				warm_ok = false
			if elm == "water" and c.b < 0.8:
				warm_ok = false
		ok(warm_ok, elm + ": slash particles use the element's colour family")
	ok(cols_ok, "switch: each emblem's slash and trail use that emblem's colours", detail)
	ok(seen_cols.size() == 4, "switch: all four emblems attacked in turn")
	# an in-flight slash keeps its colour after switching
	player.switch_ready = 0.0
	player.switch_el(0)
	_ready_attack()
	_drop_fx()
	_combo_attack(false)
	var fire_col := int(Data.el["fire"]["col"])
	var sl0: Array = _fx("slash")
	player.switch_ready = 0.0
	player.switch_el(1)
	await _frames(1)
	var kept := true
	for q in sl0:
		if int(q["tint"]) == int(Data.el["water"]["col"]):
			kept = false
	ok(kept and int(sl0[0]["tint"]) == fire_col, "switch: slashes already in the air keep the colour they were swung with")
	_drop_fx()
	_clear_enemies()

# ------------------------------------------------------------------ 7 cleanup + node budget
func _t_world_cleanup_and_budget() -> void:
	print("\n-- FX cleanup across areas and node budget --")
	await _fresh("village")
	_clear_enemies()
	player.position = Vector2(400, 330)
	player.face = 0.0
	_ready_attack()
	_drop_fx()
	_combo_attack(false)
	var n_anims: int = world._fx_anims.size()
	var n_parts: int = world._fx_parts.size()
	ok(n_anims <= 6 and n_parts <= 12, "budget: one fire attack creates at most 6 sprites and 12 particles", "%d / %d" % [n_anims, n_parts])
	# full combo chain then wait for everything to expire
	await _frames(2)
	for i in 3:
		_ready_attack()
		player.attack()
		await _frames(3)
	player.position = Vector2(400, 330)
	await _frames(70)
	ok(world._fx_anims.is_empty() and world._fx_parts.is_empty(), "budget: a full combo chain leaves no FX behind", "%d / %d" % [world._fx_anims.size(), world._fx_parts.size()])
	# travel: no stale FX from the old area
	player.position = Vector2(400, 330)
	_ready_attack()
	player.attack()
	ok(world._fx_anims.size() > 0, "area: attack FX exists before travel")
	world.load_area("forest")
	world.timers.clear()
	await _frames(2)
	player = world.player
	ok(world._fx_anims.is_empty() and world._fx_parts.is_empty() and world.sword_trails.is_empty() and world.special_fx_nodes.is_empty(), "area: loading another area clears all combat FX", "%d / %d" % [world._fx_anims.size(), world._fx_parts.size()])
	var stray := 0
	for c in world.fx_layer.get_children():
		if c is Node2D and c.get_child_count() > 0 and c.get_child(0) is Sprite2D:
			var tex: Texture2D = c.get_child(0).texture
			if tex != null and (tex.resource_path.contains("fx_slash") or tex.resource_path.contains("sword") or tex.resource_path.contains("emb_")):
				stray += 1
	ok(stray == 0, "area: no slash, trail or particle nodes from the old area survive the load", str(stray))
	# FX still runs after travel
	player.position = Vector2(300, 300)
	_clear_enemies()
	_ready_attack()
	player.attack()
	var p0: Dictionary = Data.poses["attack"]["right"][0]
	var exp_a: Vector2 = player.position + Vector2((float(p0["x"]) - 16.0) * (0.2875 / 0.25), (float(p0["y"]) - 20.0) * (0.225 / 0.25))
	ok(_fx("slash").size() > 0 and _fx("slash")[0]["node"].position.distance_to(exp_a) < 0.51, "area: attacks in the new area spawn the slash on the weapon again", str(_fx("slash")[0]["node"].position) if _fx("slash").size() > 0 else "no slash")
	_drop_fx()
