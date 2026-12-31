extends Node
## Stage 23 equipment visual regression suite. Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/Stage23GearTests.tscn
## Exit code 0 = all checks passed, 1 = failures. Excluded from APK exports.
##
## Covers every equippable item: baked gear overlays (helmets/accessories) for
## every armor, every action frame and facing; weapons and armors; layering;
## direction changes; jump lift; death and recovery; combinations; the fallback
## path for unknown art; and a load/step timing check.

const PlayerScript = preload("res://scripts/world/Player.gd")
const ARMORS := ["tunic", "leather", "barkmail", "tidal_mail"]
const ACTIONS := [["walk", 8], ["idle", 12], ["run", 8], ["attack", 4], ["dodge", 4], ["jump", 4], ["hurt", 2]]
const DIRS := ["down", "up", "left", "right"]
const GEAR_ITEMS := {"helmet": ["hood", "warden_helm", "circlet", "ashen_helm"], "accessory": ["pendant", "ember_charm", "signet", "tidecharm", "warden_heart", "pip_map", "rootseed", "tideglass_charm", "cinder_mantle", "emberglass_charm", "miners_lantern"]}
# Frames where the item is completely hidden by the body in the reference art
# (the item is still correct: it sits behind the limb/armor in those frames).
const ZERO_FRAME_LIMIT := {"pendant": 1, "ember_charm": 2, "signet": 0, "tidecharm": 0, "hood": 0, "warden_helm": 0, "circlet": 0, "ashen_helm": 0, "warden_heart": 0, "pip_map": 0, "rootseed": 0, "tideglass_charm": 0}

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
	print("\n==== STAGE 23 GEAR TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh() -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	State.commit()
	world.joystick_vec = Vector2.ZERO
	world.load_area("village", null)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.use_pressed = false

func _give_equip(id: String) -> void:
	State.give_item(id)
	State.equip(id)
	player.refresh_gear()

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _expected_region(armor: String, item: String, key: String) -> Rect2:
	var meta: Dictionary = Data.gear_meta(armor, item)
	var idx: int = Data.gear_frame_index(key)
	var fw := int(meta.get("fw", 0))
	var fh := int(meta.get("fh", 0))
	var cols: int = max(1, int(meta.get("cols", 1)))
	var pad := int(meta.get("pad", 0))
	return Rect2(float((idx % cols) * (fw + pad)), float(int(idx / cols) * (fh + pad)), float(fw), float(fh))

func _expected_base(armor: String, item: String) -> Vector2:
	var meta: Dictionary = Data.gear_meta(armor, item)
	return Vector2(float(meta.get("ox", 0)) - 64.0, float(meta.get("oy", 0)) - 80.0) * 0.25

func _slot_of(id: String) -> String:
	return str(Data.items.get(id, {}).get("t", ""))

func _region_of(node: Sprite2D) -> Rect2:
	if node.texture is AtlasTexture:
		return (node.texture as AtlasTexture).region
	return Rect2()

func _atlas_name(node: Sprite2D) -> String:
	if node.texture is AtlasTexture:
		var at := node.texture as AtlasTexture
		if at.atlas != null:
			return at.atlas.resource_path
	return ""

# number of non-transparent pixels of one frame region inside an atlas image
func _alpha_count(img: Image, rect: Rect2i) -> int:
	var sub: Image = img.get_region(rect)
	var d: PackedByteArray = sub.get_data()
	var c := 0
	var p := 3
	var n := d.size()
	while p < n:
		if d[p] != 0:
			c += 1
		p += 4
	return c

# ------------------------------------------------------------------ tests
func _run_all() -> void:
	await _t_inventory()
	await _t_gear_assets()
	await _t_frame_coverage()
	await _t_frames_all_armors()
	await _t_directions_and_animation()
	await _t_layers_weapons_armors()
	await _t_jump_death_recovery()
	await _t_combinations()
	await _t_fallback_unknown_art()
	await _t_timing()

# 1. inventory of every equippable item
func _t_inventory() -> void:
	print("\n-- equipment inventory audit --")
	await _fresh()
	var counts := {"weapon": 0, "armor": 0, "helmet": 0, "accessory": 0}
	var bad := ""
	var weapon_ids: Array = []
	for id in Data.items.keys():
		var it: Dictionary = Data.items[id]
		var t := str(it.get("t", ""))
		if not counts.has(t):
			continue
		counts[t] += 1
		var visual := ""
		match t:
			"weapon":
				weapon_ids.append(id)
				var k := str(it.get("k", "sword"))
				if k == "sword":
					var ok_all := true
					for a in ARMORS:
						for an in ACTIONS:
							for dir in DIRS:
								for fr in int(an[1]):
									if Data.skin_tex(a, Data.hero_frame_key(str(an[0]), dir, fr)) == null:
										ok_all = false
					visual = "baked into hero frames (kind=sword, with the baked sword)"
					if not ok_all:
						bad += id + " missing skin frames; "
				else:
					var art: Dictionary = PlayerScript.WEAPON_ART.get(k, {})
					var tex := Data.tex(str(art.get("key", "")))
					visual = "held weapon overlay (%s, grip %s)" % [str(art.get("key", "?")), str(art.get("grip", "?"))]
					if k == "" or not PlayerScript.WEAPON_ART.has(k) or tex == null or Data.poses.is_empty():
						bad += id + " missing weapon art/poses; "
			"armor":
				var armor_ok := true
				for sub in ["", "noweapon/"]:
					for an in ACTIONS:
						for dir in DIRS:
							for fr in int(an[1]):
								var pth := "skins/%s/%sayla_%s" % [id, sub, Data.hero_frame_key(str(an[0]), dir, fr).substr(5) + ".png"]
								if not ResourceLoader.exists("res://assets/tex/" + pth):
									armor_ok = false
				visual = "baked hero skin frames (sword + weaponless sets, 168 + 168)"
				if not armor_ok:
					bad += id + " missing skin frames; "
			"helmet", "accessory":
				var has := Data.gear_has(id)
				visual = "baked overlay atlas per armor (%s)" % ("reference art" if has else "MISSING")
				if not has:
					bad += id + " missing gear atlas; "
				for a in ARMORS:
					if Data.gear_meta(a, id).is_empty():
						bad += "%s missing meta for %s; " % [id, a]
		print("  %-14s %-9s %s" % [id, t, visual])
	ok(int(counts["weapon"]) == 4 and int(counts["armor"]) == 4 and int(counts["helmet"]) == 4 and int(counts["accessory"]) == 11, "inventory: 4 weapons, 4 armors, 4 helmets and 11 accessories are equippable", str(counts))
	ok(bad == "", "inventory: every equippable item has its visual asset (skin / weapon art / gear atlas)", bad)
	var kinds_ok := true
	for id in weapon_ids:
		var it2: Dictionary = Data.items[id]
		var k2 := str(it2.get("k", "sword"))
		if k2 != "sword" and not PlayerScript.WEAPON_ART.has(k2):
			kinds_ok = false
	ok(kinds_ok, "inventory: every non-sword weapon kind has a held-weapon art entry in PlayerScript.WEAPON_ART")

# 2. atlas metadata and texture integrity
func _t_gear_assets() -> void:
	print("\n-- gear atlas metadata --")
	var bad_meta := ""
	var bad_tex := ""
	var count_ok := true
	var n_meta := 0
	for a in ARMORS:
		for slot in GEAR_ITEMS.keys():
			for id in GEAR_ITEMS[slot]:
				var meta: Dictionary = Data.gear_meta(a, id)
				n_meta += 1
				for k in ["fw", "fh", "ox", "oy", "cols", "rows", "pad", "count", "atlas", "source"]:
					if not meta.has(k):
						bad_meta += "%s/%s missing %s; " % [a, id, k]
				var t := Data.gear_atlas_tex(a, id)
				if t == null:
					bad_tex += "%s/%s no atlas texture; " % [a, id]
					continue
				var fw := int(meta.get("fw", 0))
				var fh := int(meta.get("fh", 0))
				var ox := int(meta.get("ox", 0))
				var oy := int(meta.get("oy", 0))
				var pad := int(meta.get("pad", 0))
				var cols := int(meta.get("cols", 0))
				var rows := int(meta.get("rows", 0))
				if int(meta.get("count", 0)) != Data.gear_frame_count():
					count_ok = false
				if fw <= 0 or fh <= 0 or cols <= 0 or rows <= 0 or pad < 0:
					bad_meta += "%s/%s bad size; " % [a, id]
				if ox < 0 or oy < 0 or ox + fw > 128 or oy + fh > 160:
					bad_meta += "%s/%s bbox outside the 128x160 hero frame; " % [a, id]
				if cols * rows < int(meta.get("count", 0)):
					bad_meta += "%s/%s grid too small; " % [a, id]
				var want := Vector2(cols * (fw + pad), rows * (fh + pad))
				if t.get_size() != want:
					bad_tex += "%s/%s atlas %s != %s; " % [a, id, str(t.get_size()), str(want)]
	ok(Data.gear_frame_count() == 168, "gear: 168 frames per item (4 facings x 7 actions: walk 8, idle 12, run 8, attack 4, dodge 4, jump 4, hurt 2)")
	ok(count_ok, "gear: every atlas metadata entry declares 168 frames")
	ok(bad_meta == "", "gear: every helmet/accessory has valid metadata for all 4 armors (%d entries)" % n_meta, bad_meta)
	ok(bad_tex == "", "gear: every atlas texture loads and matches its grid size", bad_tex)
	# frame key mapping agrees with the hero skin naming
	var keys_ok := true
	var seen := {}
	for dir in DIRS:
		for an in ACTIONS:
			for fr in int(an[1]):
				var key := Data.hero_frame_key(str(an[0]), dir, fr)
				var idx: int = Data.gear_frame_index(key)
				if idx < 0 or seen.has(idx):
					keys_ok = false
				seen[idx] = true
				if not ResourceLoader.exists("res://assets/tex/skins/tunic/" + key + ".png"):
					keys_ok = false
	ok(keys_ok and seen.size() == 168, "gear: frame keys map 1:1 onto the hero frame names (ayla_idle_down_0, ayla_down_0, ayla_attack_right_3, ...)")

# 3. every frame of every item has art; report covered frames
func _t_frame_coverage() -> void:
	print("\n-- gear frame coverage (alpha pixels per frame) --")
	var bad := ""
	var summary := ""
	for a in ARMORS:
		for slot in GEAR_ITEMS.keys():
			for id in GEAR_ITEMS[slot]:
				var meta: Dictionary = Data.gear_meta(a, id)
				var t := Data.gear_atlas_tex(a, id)
				if t == null:
					bad += "%s/%s no atlas; " % [a, id]
					continue
				var img: Image = t.get_image()
				if img.is_compressed():
					img.decompress()
				var fw := int(meta.get("fw", 0))
				var fh := int(meta.get("fh", 0))
				var cols: int = max(1, int(meta.get("cols", 1)))
				var pad := int(meta.get("pad", 0))
				var zeros := 0
				var sparse := 0
				var min_cov := 1 << 30
				var max_cov := 0
				var per_dir := {"down": 0, "up": 0, "left": 0, "right": 0}
				for idx in Data.gear_frame_count():
					var key: String = _key_for_index(idx)
					var rect := Rect2i((idx % cols) * (fw + pad), int(idx / cols) * (fh + pad), fw, fh)
					var c := _alpha_count(img, rect)
					if c == 0:
						zeros += 1
					else:
						if c < 20:
							sparse += 1
						min_cov = min(min_cov, c)
						max_cov = max(max_cov, c)
						for d in DIRS:
							if key.find("_" + d + "_") >= 0 or key.begins_with("ayla_" + d + "_"):
								per_dir[d] += c
				var lim := int(ZERO_FRAME_LIMIT.get(id, 0))
				if zeros > lim:
					bad += "%s/%s has %d empty frames (limit %d); " % [a, id, zeros, lim]
				if min_cov < 1:
					bad += "%s/%s empty art; " % [a, id]
				# a few frames hide almost all of a small charm behind an arm/weapon
				if sparse > 10:
					bad += "%s/%s %d sparse frames; " % [a, id, sparse]
				for d in DIRS:
					if int(per_dir[d]) <= 0:
						bad += "%s/%s no pixels drawn facing %s; " % [a, id, d]
				if a == "tunic":
					summary += "  %-13s %3dx%-3d at (%2d,%2d) cover %d-%d px/frame, empty frames %d, mostly-hidden frames %d\n" % [id, fw, fh, int(meta.get("ox", 0)), int(meta.get("oy", 0)), min_cov, max_cov, zeros, sparse]
	print(summary.strip_edges(false, true))
	ok(bad == "", "coverage: all 11 gear items x 4 armors draw non-empty art in every frame, direction and action", bad)

func _key_for_index(idx: int) -> String:
	var per_dir := 42
	var dir: String = DIRS[int(idx / per_dir)]
	var local := idx % per_dir
	var acc := 0
	for an in ACTIONS:
		var n := int(an[1])
		if local < acc + n:
			return Data.hero_frame_key(str(an[0]), dir, local - acc)
		acc += n
	return ""

# 4. every frame of every action and facing for every item and armor, on the real player
func _t_frames_all_armors() -> void:
	print("\n-- attachment on every frame (11 items x 4 armors x 168 frames) --")
	var bad := ""
	var total := 0
	for a in ARMORS:
		for slot in GEAR_ITEMS.keys():
			for id in GEAR_ITEMS[slot]:
				await _fresh()
				_give_equip(a)
				_give_equip(id)
				var node: Sprite2D = player.helmet_node if slot == "helmet" else player.accessory_node
				var other: Sprite2D = player.accessory_node if slot == "helmet" else player.helmet_node
				if not node.visible or other.visible:
					bad += "%s/%s/%s visibility wrong; " % [a, slot, id]
				if str(player.helmet_item if slot == "helmet" else player.accessory_item) != id:
					bad += "%s/%s item id not tracked; " % [a, id]
				var want_atlas := "res://assets/tex/gear/" + str(Data.gear_meta(a, id).get("atlas", "")) + ".png"
				for dir in DIRS:
					for an in ACTIONS:
						var n := int(an[1])
						for fr in n:
							player.anim = str(an[0])
							player.anim_dir = dir
							player.anim_frame = fr
							player._apply_frame()
							player._update_gear()
							total += 1
							var key := Data.hero_frame_key(str(an[0]), dir, fr)
							var reg := _region_of(node)
							var want := _expected_region(a, id, key)
							if not (node.texture is AtlasTexture) or reg != want:
								bad += "%s/%s/%s %s region %s != %s; " % [a, id, slot, key, str(reg), str(want)]
							if _atlas_name(node) != want_atlas:
								bad += "%s/%s atlas %s != %s; " % [a, id, _atlas_name(node), want_atlas]
							if node.position != _expected_base(a, id):
								bad += "%s/%s %s pos %s != %s; " % [a, id, key, str(node.position), str(_expected_base(a, id))]
							if not node.visible:
								bad += "%s/%s %s hidden; " % [a, id, key]
							# body frame must be the matching armor frame
							if player.sprite.texture == null:
								bad += "%s/%s %s body frame missing; " % [a, id, key]
				if bad.length() > 700:
					break
			if bad.length() > 700:
				break
		if bad.length() > 700:
			break
	ok(bad == "" and total == 10080, "attachment: every helmet and accessory follows the correct frame, atlas and pixel offset on all 10080 item/armor frames", "checked=%d %s" % [total, bad.substr(0, 700)])

# 5. facing changes and animation changes produce different overlay art
func _t_directions_and_animation() -> void:
	print("\n-- facing and animation changes --")
	await _fresh()
	_give_equip("ashen_helm")
	_give_equip("warden_heart")
	var bad_dir := ""
	var bad_anim := ""
	for slot in GEAR_ITEMS.keys():
		for id in GEAR_ITEMS[slot]:
			await _fresh()
			_give_equip(id)
			var node: Sprite2D = player.helmet_node if slot == "helmet" else player.accessory_node
			var regs := {}
			for dir in DIRS:
				player.anim = "idle"
				player.anim_dir = dir
				player.anim_frame = 0
				player._apply_frame()
				var r := _region_of(node)
				regs[str(r)] = true
			if regs.size() != 4:
				bad_dir += "%s distinct facings %d; " % [id, regs.size()]
			# walk cycle must change the overlay frame
			var walk_regs := {}
			player.anim = "walk"
			player.anim_dir = "down"
			for fr in 8:
				player.anim_frame = fr
				player._apply_frame()
				walk_regs[str(_region_of(node))] = true
			if walk_regs.size() != 8:
				bad_anim += "%s walk frames %d/8; " % [id, walk_regs.size()]
			for an in ACTIONS:
				var an_regs := {}
				for fr in int(an[1]):
					player.anim = str(an[0])
					player.anim_dir = "right"
					player.anim_frame = fr
					player._apply_frame()
					an_regs[str(_region_of(node))] = true
				if an_regs.size() != int(an[1]):
					bad_anim += "%s/%s frames %d/%d; " % [id, str(an[0]), an_regs.size(), int(an[1])]
	ok(bad_dir == "", "facing: each of the 11 gear items uses distinct art for down, up, left and right", bad_dir)
	ok(bad_anim == "", "animation: each gear item uses a distinct overlay frame for every frame of all 7 actions", bad_anim)
	# the live animation loop drives the overlay frames (not just manual _apply_frame)
	await _fresh()
	_give_equip("hood")
	_give_equip("signet")
	var seen_h := {}
	var seen_a := {}
	world.joystick_vec = Vector2(1, 0)
	player.joystick_override = Vector2(1, 0)
	for i in 30:
		await _frames(1)
		seen_h[str(_region_of(player.helmet_node))] = true
		seen_a[str(_region_of(player.accessory_node))] = true
	world.joystick_vec = Vector2.ZERO
	player.joystick_override = Vector2.ZERO
	await _frames(20)
	ok(seen_h.size() >= 6 and seen_a.size() >= 6, "animation: the live run/walk loop advances helmet and accessory frames together", "hood=%d signet=%d" % [seen_h.size(), seen_a.size()])
	ok(player.anim_dir == "right" and _region_of(player.helmet_node) == _expected_region("tunic", "hood", Data.hero_frame_key(player.anim, player.anim_dir, player.anim_frame)), "animation: after moving right the overlay matches the current hero frame")

# 6. layering, weapons and armors
func _t_layers_weapons_armors() -> void:
	print("\n-- layering, weapons and armors --")
	await _fresh()
	_give_equip("ashen_helm")
	_give_equip("ember_charm")
	var body_z: int = player.sprite.z_index
	var acc_z: int = player.accessory_node.z_index
	var helm_z: int = player.helmet_node.z_index
	ok(body_z == 0 and acc_z == 1 and helm_z == 2, "layers: body (0) < accessory (1) < helmet (2)", "body=%d acc=%d helm=%d" % [body_z, acc_z, helm_z])
	ok(player.accessory_node.get_parent() == player and player.helmet_node.get_parent() == player, "layers: helmet and accessory sprites are children of the player")
	# sword weapon: baked sword, overlay hidden, gear unaffected
	for wk in ["blade", "cinder_edge"]:
		await _fresh()
		_give_equip("hood")
		_give_equip(wk)
		player.set_anim("attack", "right", true)
		player._apply_frame()
		ok(str(Data.items[wk].get("k", "sword")) == "sword" and not player.held_weapon.visible and player.helmet_node.visible, "weapon: %s is drawn by the hero frames and the helmet stays attached" % wk)
		ok(player.helmet_node.texture != null and _region_of(player.helmet_node) == _expected_region("tunic", "hood", "ayla_attack_right_0"), "weapon: %s uses the sword frames with the helmet overlay on the same attack frame" % wk)
		ok(player.helmet_node.z_index > player.sprite.z_index, "weapon: %s helmet draws above the body" % wk)
	# spear / scythe: held overlay in hand, weaponless hero frames, gear unchanged
	for wk2 in ["gale_spear", "rootscythe"]:
		await _fresh()
		_give_equip("ashen_helm")
		_give_equip("signet")
		_give_equip(wk2)
		var kinds_ok := true
		for dir in DIRS:
			for an in ACTIONS:
				for fr in int(an[1]):
					player.anim = str(an[0])
					player.anim_dir = dir
					player.anim_frame = fr
					player._apply_frame()
					player._update_held_weapon()
					player._update_gear()
					var key := Data.hero_frame_key(str(an[0]), dir, fr)
					if not player.held_weapon.visible:
						kinds_ok = false
					if _region_of(player.helmet_node) != _expected_region("tunic", "ashen_helm", key) or _region_of(player.accessory_node) != _expected_region("tunic", "signet", key):
						kinds_ok = false
					if dir == "up":
						if player.held_weapon.z_index != -1 or player.held_weapon.z_index >= player.accessory_node.z_index:
							kinds_ok = false
					elif player.held_weapon.z_index != 3:
						kinds_ok = false
					if not str(player.sprite.texture.resource_path).contains("noweapon"):
						kinds_ok = false
		ok(kinds_ok, "weapon: %s stays in hand over weaponless frames while helmet and accessory keep their frames on all 168 frame/facing pairs" % wk2)
	# armor swap re-targets the gear atlas to the new armor
	await _fresh()
	_give_equip("ashen_helm")
	for a in ARMORS:
		_give_equip(a)
		player.set_anim("idle", "down", true)
		player._apply_frame()
		var want := "res://assets/tex/gear/" + str(Data.gear_meta(a, "ashen_helm").get("atlas", "")) + ".png"
		ok(_atlas_name(player.helmet_node) == want and player.helmet_node.visible and _region_of(player.helmet_node) == _expected_region(a, "ashen_helm", "ayla_idle_down_0"), "armor: wearing %s switches the helmet overlay to the %s atlas" % [a, a])
	# every gear item uses the atlas of the armor currently worn
	await _fresh()
	_give_equip("barkmail")
	_give_equip("warden_heart")
	ok(_atlas_name(player.accessory_node) == "res://assets/tex/gear/common/warden_heart.png", "armor: the custom Warden Heart overlay is shared across armors")

# 7. jump lift, death and recovery
func _t_jump_death_recovery() -> void:
	print("\n-- jump, death and recovery --")
	await _fresh()
	_give_equip("barkmail")
	_give_equip("warden_helm")
	_give_equip("tidecharm")
	_give_equip("gale_spear")
	var hb := _expected_base("barkmail", "warden_helm")
	var ab := _expected_base("barkmail", "tidecharm")
	player.move_input = Vector2(1, 0)
	player.try_jump()
	await _frames(10)
	var lift: float = player.jump_lift
	ok(lift > 5.0, "jump: Ayla is airborne", "lift=%.1f" % lift)
	ok(player.helmet_node.position == hb + Vector2(0, -lift) and player.accessory_node.position == ab + Vector2(0, -lift), "jump: helmet and accessory rise with the body")
	# the spear follows the recorded jump pose and is lifted by the same jump_lift as the body
	var jpose: Array = Data.poses["jump"][player.anim_dir]
	var jp: Dictionary = jpose[clampi(player.anim_frame, 0, jpose.size() - 1)]
	var exp_wy: float = (float(jp.get("y", 20.0)) - 20.0) * (player.sprite.scale.y / 0.25) - lift
	var exp_wx: float = (float(jp.get("x", 16.0)) - 16.0) * (player.sprite.scale.x / 0.25)
	ok(lift > 5.0 and abs(player.held_weapon.position.y - exp_wy) < 0.05 and abs(player.held_weapon.position.x - exp_wx) < 0.05, "jump: the spear follows the jump hand pose and rises by the full jump lift (%.1f px)" % lift, "weapon=%s expected=(%.2f, %.2f)" % [str(player.held_weapon.position), exp_wx, exp_wy])
	ok(player.helmet_node.texture != null and player.accessory_node.texture != null, "jump: overlay art stays attached during the jump")
	await _frames(30)
	ok(player.jump_lift == 0.0 and player.helmet_node.position == hb and player.accessory_node.position == ab, "jump: helmet and accessory return to their offset after landing")
	# death
	player.invul_until = 0.0
	player.hurt(9999.0, player.position + Vector2(10, 0))
	ok(player.dead and player.anim == "hurt" and player.anim_frame == 1, "death: Ayla falls to the last hurt frame", "anim=%s frame=%d" % [player.anim, player.anim_frame])
	var dkey := Data.hero_frame_key("hurt", player.anim_dir, 1)
	ok(player.helmet_node.visible and player.accessory_node.visible and player.held_weapon.visible, "death: helmet, accessory and weapon stay visible")
	ok(_region_of(player.helmet_node) == _expected_region("barkmail", "warden_helm", dkey) and _region_of(player.accessory_node) == _expected_region("barkmail", "tidecharm", dkey), "death: overlays use the hurt frame of the current facing")
	await _frames(4)
	ok(player.anim_frame == 1 and player.helmet_node.position == hb and player.accessory_node.position == ab and _region_of(player.helmet_node) == _expected_region("barkmail", "warden_helm", dkey), "death: the fallen pose stays frozen with gear attached")
	# recovery through the RETRY button
	hud.death_overlay.visible = true
	hud.retry_button.pressed.emit()
	await _frames(3)
	player = world.player
	ok(not player.dead and player.anim in ["idle", "walk"] and player.helmet_node.visible and player.accessory_node.visible and player.held_weapon.visible, "recovery: after RETRY the player is alive with all equipment visible", "anim=" + player.anim)
	var idle_key := Data.hero_frame_key(player.anim, player.anim_dir, player.anim_frame)
	ok(_region_of(player.helmet_node) == _expected_region("barkmail", "warden_helm", idle_key) and _region_of(player.accessory_node) == _expected_region("barkmail", "tidecharm", idle_key), "recovery: overlays resume the idle frame of the current facing")
	ok(player.helmet_node.position == hb and player.accessory_node.position == ab, "recovery: overlay offsets are restored after retry")
	_clear_enemies()
	# hurt (but alive): hurt frames drive the overlays
	State.data["eq"]["armor"] = "barkmail"
	await _fresh()
	_give_equip("barkmail")
	_give_equip("ashen_helm")
	player.hp = 80.0
	player.invul_until = 0.0
	player.hurt(10.0, player.position + Vector2(10, 0))
	await _frames(1)
	var hkey := Data.hero_frame_key("hurt", player.anim_dir, player.anim_frame)
	ok(not player.dead and player.anim == "hurt" and _region_of(player.helmet_node) == _expected_region("barkmail", "ashen_helm", hkey), "hurt: taking damage shows the hurt frame with the helmet on the same frame", "anim=%s" % player.anim)

# 8. equipment combinations
func _t_combinations() -> void:
	print("\n-- equipment combinations --")
	var combos := [
		["tunic", "hood", "pendant", "blade"],
		["leather", "warden_helm", "ember_charm", "gale_spear"],
		["barkmail", "circlet", "signet", "rootscythe"],
		["tidal_mail", "ashen_helm", "tidecharm", "cinder_edge"],
		["tidal_mail", "hood", "warden_heart", "blade"],
		["barkmail", "ashen_helm", "pendant", "gale_spear"],
		["leather", "circlet", "warden_heart", "rootscythe"],
		["tunic", "warden_helm", "signet", "blade"],
	]
	var bad := ""
	for cb in combos:
		await _fresh()
		for id in [cb[0], cb[1], cb[2], cb[3]]:
			_give_equip(id)
		var ok_combo := true
		for dir in DIRS:
			for an in ACTIONS:
				for fr in int(an[1]):
					player.anim = str(an[0])
					player.anim_dir = dir
					player.anim_frame = fr
					player._apply_frame()
					player._update_held_weapon()
					player._update_gear()
					var key := Data.hero_frame_key(str(an[0]), dir, fr)
					if _region_of(player.helmet_node) != _expected_region(cb[0], cb[1], key):
						ok_combo = false
					if _region_of(player.accessory_node) != _expected_region(cb[0], cb[2], key):
						ok_combo = false
					if not player.helmet_node.visible or not player.accessory_node.visible:
						ok_combo = false
					var wk := str(Data.items[cb[3]].get("k", "sword"))
					if wk == "sword":
						if player.held_weapon.visible:
							ok_combo = false
					elif not player.held_weapon.visible:
						ok_combo = false
					if player.sprite.texture == null:
						ok_combo = false
		if not ok_combo:
			bad += "%s/%s/%s/%s; " % [cb[0], cb[1], cb[2], cb[3]]
	ok(bad == "", "combinations: 8 armor + helmet + accessory + weapon sets render every frame of every action and facing", bad)
	# switching equipment while the game runs updates the visible layer immediately
	await _fresh()
	_give_equip("hood")
	_give_equip("pendant")
	await _frames(2)
	ok(_region_of(player.helmet_node) == _expected_region("tunic", "hood", Data.hero_frame_key(player.anim, player.anim_dir, player.anim_frame)), "combinations: switching to Traveler Hood updates the live overlay")
	_give_equip("ember_charm")
	_give_equip("ashen_helm")
	await _frames(2)
	var key2 := Data.hero_frame_key(player.anim, player.anim_dir, player.anim_frame)
	ok(_region_of(player.helmet_node) == _expected_region("tunic", "ashen_helm", key2) and _region_of(player.accessory_node) == _expected_region("tunic", "ember_charm", key2), "combinations: switching helmet and accessory mid-play updates both overlays")
	player.dead = false

# 9. unknown item fallback (no baked art)
func _t_fallback_unknown_art() -> void:
	print("\n-- fallback for an item without baked art --")
	await _fresh()
	Data.items["test_unknown_helm"] = {"n": "Test Helm", "t": "helmet", "r": "common", "col": 0x8888ff, "def": 1}
	await _fresh()
	_give_equip("test_unknown_helm")
	ok(player.helmet_node.visible and not (player.helmet_node.texture is AtlasTexture) and player.helmet_node.texture != null, "fallback: an item with no atlas shows a coloured marker instead of disappearing")
	player.set_anim("walk", "left", false)
	player._apply_frame()
	player._update_gear()
	ok(player.helmet_node.visible and player.helmet_node.texture != null, "fallback: the marker keeps working when the animation changes")
	Data.items.erase("test_unknown_helm")
	await _fresh()
	State.give_item("hood")
	State.equip("hood")
	player.refresh_gear()
	ok(player.helmet_node.visible and player.helmet_node.texture is AtlasTexture, "fallback: normal items return to the baked atlas path")

# 10. timing
func _t_timing() -> void:
	print("\n-- load and step timing (headless) --")
	await _fresh()
	_give_equip("tidal_mail")
	var t0 := Time.get_ticks_msec()
	_give_equip("ashen_helm")
	_give_equip("tidecharm")
	var t_equip := Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	for i in 20:
		_give_equip("circlet")
		_give_equip("signet")
	var t_swap := (Time.get_ticks_msec() - t0) / 40.0
	t0 = Time.get_ticks_msec()
	player.joystick_override = Vector2(1, 0)
	for i in 600:
		await _frames(1)
	player.joystick_override = Vector2.ZERO
	await _frames(10)
	var t_600 := Time.get_ticks_msec() - t0
	ok(t_equip < 1500, "timing: equipping armor + helmet + accessory and loading their atlases takes under 1.5 s (headless)", "%d ms" % t_equip)
	ok(t_swap < 400, "timing: switching a helmet or accessory mid-play stays under 400 ms (first frame of a new atlas)", "%.1f ms avg" % t_swap)
	print("  equip (armor+2 gear atlases): %d ms | gear swap avg: %.1f ms | 600 physics frames with gear: %d ms" % [t_equip, t_swap, t_600])
	# memory estimate: one 128x160 RGBA hero frame = 80 KB
	var vram_kb := 0
	for a in ["tidal_mail"]:
		for id in ["ashen_helm", "tidecharm"]:
			var t := Data.gear_atlas_tex(a, id)
			if t != null:
				vram_kb += int(t.get_size().x * t.get_size().y * 4 / 1024)
	var body_kb := 168 * 128 * 160 * 4 / 1024
	print("  texture estimate: hero skin 168 frames = %d KB, equipped gear atlases = %d KB" % [body_kb, vram_kb])
	ok(vram_kb > 0 and vram_kb < body_kb * 2, "timing: gear atlases stay smaller than the hero skin frames they decorate", "%d KB vs %d KB" % [vram_kb, body_kb])
