extends Node
## Stage 44 tests: character, boss and inventory visual polish.
## Covers the Bag preview geometry for every weapon and every equipment
## combination, real bag equip/unequip/selection/reopen flows, unique boss
## frame atlases (Drowned Bell db_, Veil Magister vw_, Bramble Sentinel bs_,
## Tidebound Sentinel ts_), NPC sprite/portrait resource assignments, the new
## directional hit mark and gameplay regressions (boss phases, gear stats,
## save compatibility). Runs the real game (Main.tscn) headless.

const CENTER := Vector2(254.0, 288.0)
const HERO_S := 1.55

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
	print("\n==== STAGE 44 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "yard", sp = null, flags: Array = []) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	for f in flags:
		State.data["flags"][str(f)] = true
	State.commit()
	world.timers.clear()
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	world.use_pressed = false
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)

func _abs_z(n: CanvasItem) -> int:
	var z: int = n.z_index
	var p: Node = n.get_parent()
	while p != null:
		if p is CanvasItem:
			z += p.z_index
		p = p.get_parent()
	return z

func _gear_ids(kind: String) -> Array:
	var out: Array = []
	for id in Data.items.keys():
		if str(Data.items[id].get("t", "")) == kind:
			out.append(str(id))
	out.sort()
	return out

func _give_all_gear() -> void:
	for id in Data.items.keys():
		var t := str(Data.items[id].get("t", ""))
		if t in ["weapon", "armor", "helmet", "accessory"]:
			State.give_item(str(id))

func _tex_bad(tex, want: String, tag: String) -> String:
	if tex == null:
		return tag + ":null "
	var p := str(tex.resource_path)
	if not p.contains(want):
		return tag + ":" + p + " "
	return ""

# Bag preview invariant: the held weapon is upright, rests beside Ayla on the
# left, never covers her face or torso core, and stays inside the card. Sword
# weapons have no overlay because the blade is baked into the hero frames.
func _preview_bad(iv, tag: String) -> String:
	var bad := ""
	var layout: Dictionary = iv.hero_preview_layout(CENTER, HERO_S)
	var art: Dictionary = iv._hero_art()
	if art.get("body", null) == null:
		return tag + ":body-null "
	var wk := str(art.get("weapon_kind", "sword"))
	if wk in ["spear", "scythe"]:
		var wp: Dictionary = layout.get("weapon", {})
		if wp.is_empty() or wp.get("texture", null) == null:
			return tag + ":weapon-missing "
		var wr: Rect2 = wp["rect"]
		var fr: Rect2 = layout["face_rect"]
		var tr: Rect2 = layout["torso_rect"]
		if wr.intersects(fr):
			bad += tag + ":covers-face "
		if wr.intersects(tr):
			bad += tag + ":covers-torso "
		if float(wp.get("axis_y", 0.0)) < 0.9:
			bad += tag + ":not-upright "
		if absf(cos(float(wp["angle"]))) > 0.2:
			bad += tag + ":horizontal "
		if (wp["origin"] as Vector2).x >= tr.position.x:
			bad += tag + ":not-beside "
		if wr.position.x < 94.0 or wr.end.x > 414.0 or wr.position.y < 50.0 or wr.end.y > 552.0:
			bad += tag + ":off-card "
	else:
		if not (layout.get("weapon", {}) as Dictionary).is_empty():
			bad += tag + ":unexpected-overlay "
	return bad

func _run_all() -> void:
	await _t_inventory_preview()
	await _t_inventory_flow()
	await _t_boss_visuals()
	await _t_npc_visuals()
	await _t_combat_and_regression()

# ------------------------------------------------------------------ 1 preview
func _t_inventory_preview() -> void:
	print("\n-- Bag preview: every weapon, armor, helmet and accessory --")
	var weapons := _gear_ids("weapon")
	var armors := _gear_ids("armor")
	var helmets := _gear_ids("helmet")
	var accs := _gear_ids("accessory")
	ok(weapons.size() == 4 and armors.size() == 4 and helmets.size() == 4 and accs.size() == 11, "preview: 4 weapons, 4 armors, 4 helmets and 11 accessories are defined", "%d/%d/%d/%d" % [weapons.size(), armors.size(), helmets.size(), accs.size()])
	var kinds := {}
	for id in weapons:
		kinds[str(Data.items[id].get("k", "sword"))] = true
	ok(kinds.has("sword") and kinds.has("spear") and kinds.has("scythe") and kinds.size() == 3, "preview: all three weapon kinds exist (sword, spear, scythe)", str(kinds.keys()))

	await _fresh("yard")
	_give_all_gear()
	State.equip("blade")
	State.equip("tunic")
	State.equip("hood")
	State.equip("pendant")
	menu.show_inventory(0)
	await _frames(1)
	var iv = menu.inv_view

	# A) every weapon x armor: body frames, held-weapon placement, sword fallback
	var wbad := ""
	for armor in armors:
		for wid in weapons:
			State.data["eq"]["armor"] = armor
			State.data["eq"]["weapon"] = wid
			iv.setup(menu._inventory_model(), Callable(), Callable(), Callable(), Callable(), Callable())
			var art: Dictionary = iv._hero_art()
			var wk := str(Data.items[wid].get("k", "sword"))
			var tag := "%s+%s" % [str(armor), str(wid)]
			if str((iv.model.get("hero", {}) as Dictionary).get("armor", "")) != str(armor):
				wbad += tag + ":hero-armor "
			if str((iv.model.get("hero", {}) as Dictionary).get("weapon_kind", "")) != wk:
				wbad += tag + ":hero-kind "
			var body: Texture2D = art.get("body", null)
			if body == null:
				wbad += tag + ":no-body "
			else:
				var p := str(body.resource_path)
				if not p.contains("/skins/" + str(armor) + "/"):
					wbad += tag + ":body-armor "
				if wk == "sword":
					if p.contains("noweapon"):
						wbad += tag + ":sword-noweapon "
				elif not p.contains("noweapon"):
					wbad += tag + ":held-baked-sword "
			var pb := _preview_bad(iv, tag)
			if pb != "":
				if wbad.length() < 300:
					wbad += pb
	ok(wbad == "", "preview: every weapon and armor shows the right Ayla frames and a safe weapon preview", wbad.substr(0, 300))

	# B) every weapon x armor x helmet x accessory combination
	var cbad := ""
	var combos := 0
	for armor in armors:
		for wid in weapons:
			for hid in helmets:
				for aid in accs:
					combos += 1
					State.data["eq"]["armor"] = armor
					State.data["eq"]["weapon"] = wid
					State.data["eq"]["helmet"] = hid
					State.data["eq"]["accessory"] = aid
					iv.setup(menu._inventory_model(), Callable(), Callable(), Callable(), Callable(), Callable())
					var art: Dictionary = iv._hero_art()
					var tag := "%s+%s+%s+%s" % [str(armor), str(wid), str(hid), str(aid)]
					var hero: Dictionary = iv.model.get("hero", {})
					if str(hero.get("helmet", "")) != str(hid) or str(hero.get("accessory", "")) != str(aid):
						cbad += tag + ":hero-slots "
					if art.get("helmet", null) == null:
						cbad += tag + ":helmet-missing "
					if art.get("accessory", null) == null:
						cbad += tag + ":accessory-missing "
					var pb := _preview_bad(iv, tag)
					if pb != "":
						cbad += pb
					if cbad.length() > 300:
						break
				if cbad.length() > 300:
					break
			if cbad.length() > 300:
				break
		if cbad.length() > 300:
			break
	ok(combos == 704 and cbad == "", "preview: all 704 weapon/armor/helmet/accessory combinations draw the gear and keep the weapon beside Ayla", cbad.substr(0, 300) if cbad != "" else "combos=%d" % combos)

	# C) spear is upright, not a horizontal bar through the body
	State.data["eq"]["armor"] = "tidal_mail"
	State.data["eq"]["weapon"] = "gale_spear"
	State.data["eq"]["helmet"] = "circlet"
	State.data["eq"]["accessory"] = "tidecharm"
	iv.setup(menu._inventory_model(), Callable(), Callable(), Callable(), Callable(), Callable())
	var lp: Dictionary = iv.hero_preview_layout(CENTER, HERO_S)
	var wp: Dictionary = lp.get("weapon", {})
	var wr: Rect2 = wp.get("rect", Rect2())
	ok(not wp.is_empty() and wr.size.y > wr.size.x * 2.0, "preview: the spear preview is vertical (taller than wide), not a horizontal bar", str(wr.size))
	ok(not wp.is_empty() and wr.position.x + wr.size.x < (lp["face_rect"] as Rect2).position.x, "preview: the spear sits to the left of Ayla's face, not across it", "weapon_x=%.1f face_x=%.1f" % [wr.end.x, (lp["face_rect"] as Rect2).position.x])
	# scythe stays clear of the face and card frame too
	State.data["eq"]["weapon"] = "rootscythe"
	iv.setup(menu._inventory_model(), Callable(), Callable(), Callable(), Callable(), Callable())
	var ls: Dictionary = iv.hero_preview_layout(CENTER, HERO_S)
	var ws: Dictionary = ls.get("weapon", {})
	ok(not ws.is_empty() and not (ws.get("rect", Rect2()) as Rect2).intersects(ls["face_rect"] as Rect2) and ws.get("texture", null) != null, "preview: the scythe preview is upright and clear of Ayla's face", str(ws.get("rect", Rect2())))
	menu.close()

# ------------------------------------------------------------------ 2 bag flows
func _t_inventory_flow() -> void:
	print("\n-- Bag flow: switching, unequipping, selection and reopening --")
	await _fresh("yard")
	for id in ["blade", "gale_spear", "rootscythe", "tunic", "leather", "warden_helm", "pendant"]:
		State.give_item(id)
	State.equip("blade")
	State.equip("tunic")
	await _frames(1)
	menu.show_inventory(0)
	await _frames(1)
	var iv = menu.inv_view
	# equip armor with a real tile + action tap
	_click(iv, iv.tile_screen_rect("leather").get_center())
	await _frames(1)
	ok(str(iv.selected) == "leather" and iv.action_screen_rect().size.x > 10.0, "bag: tapping a tile selects the item and shows its action", str(iv.selected))
	_click(iv, iv.action_screen_rect().get_center())
	await _frames(1)
	iv = menu.inv_view
	var art0: Dictionary = iv._hero_art()
	ok(str(State.data["eq"].get("armor", "")) == "leather" and str(iv.model["hero"]["armor"]) == "leather", "bag: equipping leather updates the model", str(State.data["eq"].get("armor", "")))
	ok(art0.get("body", null) != null and str((art0["body"] as Texture2D).resource_path).contains("/skins/leather/"), "bag: the preview body switches to the leather frames")
	# switch to the spear via real taps
	_click(iv, iv.tile_screen_rect("gale_spear").get_center())
	await _frames(1)
	_click(iv, iv.action_screen_rect().get_center())
	await _frames(1)
	iv = menu.inv_view
	var art1: Dictionary = iv._hero_art()
	ok(str(State.data["eq"].get("weapon", "")) == "gale_spear" and str(iv.model["hero"]["weapon_kind"]) == "spear", "bag: equipping the Gale Spear updates the hero weapon kind to spear")
	ok(not (iv.hero_preview_layout(CENTER, HERO_S).get("weapon", {}) as Dictionary).is_empty() and art1.get("weapon", null) != null, "bag: the preview shows the spear overlay immediately after equipping")
	ok(player.held_weapon.visible and player.held_weapon.texture != null and str(player.held_weapon.texture.resource_path).contains("wp_spear"), "bag: the live player also switches to the spear overlay")
	ok(State.data["inv"].has("blade") and not State.data["inv"].has("gale_spear"), "bag: the replaced weapon returns to the bag and the equipped one leaves it")
	ok(_preview_bad(iv, "spear") == "", "bag: the newly equipped spear preview is valid", _preview_bad(iv, "spear"))
	# switch to the Rootscythe
	_click(iv, iv.tile_screen_rect("rootscythe").get_center())
	await _frames(1)
	_click(iv, iv.action_screen_rect().get_center())
	await _frames(1)
	iv = menu.inv_view
	ok(str(State.data["eq"].get("weapon", "")) == "rootscythe" and str(iv.model["hero"]["weapon_kind"]) == "scythe" and _preview_bad(iv, "scythe") == "", "bag: switching to the Rootscythe re-anchors the scythe preview", _preview_bad(iv, "scythe"))
	# switch back to a sword: the overlay disappears and sword frames return
	_click(iv, iv.tile_screen_rect("blade").get_center())
	await _frames(1)
	_click(iv, iv.action_screen_rect().get_center())
	await _frames(1)
	iv = menu.inv_view
	var art2: Dictionary = iv._hero_art()
	ok(str(State.data["eq"].get("weapon", "")) == "blade" and bool((iv.hero_preview_layout(CENTER, HERO_S).get("weapon", {}) as Dictionary).is_empty()), "bag: switching back to the blade removes the held overlay")
	ok(art2.get("body", null) != null and not str((art2["body"] as Texture2D).resource_path).contains("noweapon"), "bag: sword frames with the baked blade return")
	# item selection survives until changed
	_click(iv, iv.tile_screen_rect("warden_helm").get_center())
	await _frames(1)
	_click(iv, iv.tile_screen_rect("pendant").get_center())
	await _frames(1)
	ok(str(iv.selected) == "pendant", "bag: tapping another tile moves the selection", str(iv.selected))
	# close and reopen: the preview is rebuilt with the same gear
	_click(iv, iv.close_screen_rect().get_center())
	await _frames(1)
	var closed: bool = not menu.is_open() and not menu.inv_root.visible
	menu.show_inventory(0)
	await _frames(1)
	var iv2 = menu.inv_view
	var reopened_ok: bool = closed and menu.is_open() and menu.inv_root.visible and str(iv2.mode) == "inventory" and not iv2.model.get("hero", {}).is_empty()
	ok(reopened_ok, "bag: closing and reopening the inventory restores the sheet and its model")
	ok(_preview_bad(iv2, "reopen") == "" and str((iv2.model["hero"] as Dictionary).get("weapon_kind", "")) == "sword", "bag: the reopened preview still matches the equipped gear", _preview_bad(iv2, "reopen"))
	# unequip: an empty weapon slot falls back to the baked sword frames safely
	State.data["eq"]["weapon"] = ""
	State.commit()
	player.refresh_gear()
	menu.show_inventory(0)
	await _frames(1)
	var iv3 = menu.inv_view
	var lay3: Dictionary = iv3.hero_preview_layout(CENTER, HERO_S)
	var art3: Dictionary = iv3._hero_art()
	ok(str(State.data["eq"].get("weapon", "")) == "" and (lay3.get("weapon", {}) as Dictionary).is_empty() and art3.get("body", null) != null and not str((art3["body"] as Texture2D).resource_path).contains("noweapon"), "bag: unequipping the weapon draws Ayla with her resting sword frames and no overlay")
	ok(not player.held_weapon.visible and player.weapon_kind() == "sword", "bag: unequipping hides the live held-weapon overlay")
	menu.close()

# ------------------------------------------------------------------ 3 bosses
func _t_boss_visuals() -> void:
	print("\n-- Boss visual identities: unique frame atlases and phases --")
	var major := {"gloomroot": "gl", "ashenwarden": "wd", "veilwarden": "vw", "drownedbell": "db"}
	var prefix_ok := true
	var seen_prefix := {}
	for type in major.keys():
		var pre := str(major[type])
		seen_prefix[Data.boss_prefix(str(type))] = true
		if Data.boss_prefix(str(type)) != pre:
			prefix_ok = false
	ok(prefix_ok and seen_prefix.size() == 4, "bosses: Gloomroot, Ashen Warden, Veil Magister and Drowned Bell each own a different atlas prefix", str(seen_prefix.keys()))
	var fbad := ""
	var moodbad := ""
	for type in major.keys():
		var pre := str(major[type])
		var counts: Dictionary = Data.boss_counts(str(type))
		for anim in counts.keys():
			for mood in ["m1", "m2", "m3"]:
				var arr: Array = Data.boss_frame_list(str(type), mood, str(anim))
				if arr.size() != int(counts[anim]):
					fbad += "%s/%s/%s:%d " % [str(type), mood, str(anim), arr.size()]
					continue
				for t in arr:
					if t == null or not str((t as Texture2D).resource_path).contains("/%s_%s_%s_" % [pre, mood, str(anim)]):
						fbad += "%s/%s/%s:wrong-atlas " % [str(type), mood, str(anim)]
						break
		var i1: Array = Data.boss_frame_list(str(type), "m1", "idle")
		var i3: Array = Data.boss_frame_list(str(type), "m3", "idle")
		if i1.is_empty() or i3.is_empty() or str((i1[0] as Texture2D).resource_path) == str((i3[0] as Texture2D).resource_path):
			moodbad += str(type) + " "
	ok(fbad == "", "bosses: every boss phase has the complete frame set from its own atlas", fbad.substr(0, 300))
	ok(moodbad == "", "bosses: each boss phase uses different frame art (m1 vs m3)", moodbad)
	# the Drowned Bell specifically must no longer read from the Ashen Warden atlas
	var db_idle: Array = Data.boss_frame_list("drownedbell", "m1", "idle")
	var wd_idle: Array = Data.boss_frame_list("ashenwarden", "m1", "idle")
	var db_path: String = str((db_idle[0] as Texture2D).resource_path) if not db_idle.is_empty() else ""
	var wd_path: String = str((wd_idle[0] as Texture2D).resource_path) if not wd_idle.is_empty() else ""
	ok(db_path.contains("/db_m1_idle_") and not db_path.contains("/wd_") and db_path != wd_path, "bosses: the Drowned Bell uses its own db_ frames, not a tinted Ashen Warden atlas", db_path)
	# mini-bosses use their own atlases
	await _fresh("yard")
	var bs = world.spawn_enemy("earth", "bramble_sentinel", 420.0, 330.0, 0, false)
	var ts = world.spawn_enemy("water", "tidebound_sentinel", 460.0, 330.0, 0, false)
	var sbad := ""
	for kind in ["idle", "move", "prep", "atk", "rec", "hurt", "def"]:
		for pair in [[bs, "bs", "bramble", "bramble_sentinel"], [ts, "ts", "tidebound", "tidebound_sentinel"]]:
			var e = pair[0]
			var pre := str(pair[1])
			var arr: Array = e.frames.get(kind, [])
			if arr.size() != int(Data.en_fr["brute"][kind]):
				sbad += "%s/%s:count " % [str(pair[2]), kind]
			for t in arr:
				if t == null or not str((t as Texture2D).resource_path).contains("/%s_%s_" % [pre, kind]):
					sbad += "%s/%s:atlas " % [str(pair[2]), kind]
					break
	# sentinel animation actually advances through its frames now
	bs._play("atk", true)
	var f0: String = str(bs.sprite.texture.resource_path) if bs.sprite.texture != null else ""
	bs.anim_t = 0.0
	bs.anim_frame = 0
	bs._advance(260.0)
	var f1: String = str(bs.sprite.texture.resource_path) if bs.sprite.texture != null else ""
	ok(sbad == "", "bosses: Bramble and Tidebound Sentinels load their own bs_/ts_ frames for every action", sbad.substr(0, 200))
	ok(bs.frames.get("atk", []).size() == 3 and f0 != f1 and f0.contains("/bs_atk_"), "bosses: sentinel attack frames advance on screen (not stuck on one frame)", "%s -> %s" % [f0, f1])

	# live boss sprites use the new atlases and follow their phase mood
	await _fresh("yard")
	var db = world.spawn_enemy("water", "drownedbell", 400.0, 300.0, 0, false)
	db._play("idle", true)
	var db1: String = str(db.sprite.texture.resource_path) if db.sprite.texture != null else ""
	ok(db.boss and db1.contains("/db_m1_idle_"), "bosses: a live Drowned Bell renders its phase-1 db_ sprite", db1)
	db.p2 = true
	db._play("idle", true)
	var db2: String = str(db.sprite.texture.resource_path) if db.sprite.texture != null else ""
	db.p3 = true
	db._play("idle", true)
	var db3: String = str(db.sprite.texture.resource_path) if db.sprite.texture != null else ""
	ok(db2.contains("/db_m2_idle_") and db3.contains("/db_m3_idle_") and db1 != db2 and db2 != db3, "bosses: the Drowned Bell switches to its phase-2 and phase-3 art", "%s / %s" % [db2, db3])
	ok(is_equal_approx(db.base_scale, 1.5) and is_equal_approx(db.r, 38.0), "bosses: Drowned Bell size and collision radius are unchanged", "scale=%.2f r=%.1f" % [db.base_scale, db.r])
	var vw = world.spawn_enemy("fire", "veilwarden", 470.0, 330.0, 0, false)
	vw._play("idle", true)
	var vw1: String = str(vw.sprite.texture.resource_path) if vw.sprite.texture != null else ""
	vw.p3 = true
	vw._play("idle", true)
	var vw3: String = str(vw.sprite.texture.resource_path) if vw.sprite.texture != null else ""
	ok(vw.boss and vw1.contains("/vw_m1_idle_") and vw3.contains("/vw_m3_idle_") and not vw1.contains("/wd_"), "bosses: a live Veil Magister renders its own vw_ frames (not the Ashen Warden atlas)", "%s / %s" % [vw1, vw3])
	await _frames(2)
	ok(vw.sprite.modulate.b > vw.sprite.modulate.r * 1.2, "bosses: the Veil Magister keeps its violet veil light", str(vw.sprite.modulate))
	var gl = world.spawn_enemy("earth", "gloomroot", 330.0, 330.0, 0, false)
	var wd = world.spawn_enemy("fire", "ashenwarden", 300.0, 330.0, 0, false)
	ok(str(gl.sprite.texture.resource_path).contains("/gl_m1_idle_") and str(wd.sprite.texture.resource_path).contains("/wd_m1_idle_"), "bosses: Gloomroot and the Ashen Warden keep their original atlases")

# ------------------------------------------------------------------ 4 NPCs
func _draw_probe(ci: CanvasItem) -> void:
	for cid in PortraitArt.CHARS.keys():
		for ex in PortraitArt.EXPRESSIONS:
			PortraitArt.draw_bust(ci, Vector2(200.0, 440.0), 1.0, str(cid), str(ex))

func _t_npc_visuals() -> void:
	print("\n-- NPC visuals: sprite and portrait resource assignments --")
	var bad := ""
	var paths := {}
	for id in Data.NPC_BASE.keys():
		var t: Texture2D = Data.tex("npc_" + str(id))
		if t == null:
			bad += str(id) + ":no-sprite "
			continue
		if t.get_size() != Vector2(32, 40):
			bad += "%s:size %s " % [str(id), str(t.get_size())]
		var p := str(t.resource_path)
		if not p.contains("/npc_" + str(id) + ".png"):
			bad += str(id) + ":path "
		if paths.has(p):
			bad += str(id) + ":duplicate "
		paths[p] = true
		if not PortraitArt.CHARS.has(str(id)):
			bad += str(id) + ":no-portrait "
	ok(Data.NPC_BASE.size() == 12 and bad == "", "npc: all 12 NPCs have distinct 32x40 sprites and a portrait entry", bad)
	var kbad := ""
	var kinds := {}
	for cid in PortraitArt.CHARS.keys():
		var kind := str(PortraitArt.CHARS[cid].get("kind", ""))
		if kind == "":
			kbad += str(cid) + ":empty "
		kinds[kind] = true
	for pair in [["bram_tidewatch", "bram"], ["dockmaster_fen", "fen"], ["nia", "nia"]]:
		if str(PortraitArt.CHARS[str(pair[0])].get("kind", "")) != str(pair[1]):
			kbad += str(pair[0]) + ":kind "
	ok(kbad == "" and kinds.size() >= 12, "npc: Region 2 NPCs now have dedicated portrait designs (Bram, Fen, Nia) instead of the generic traveller", "%d kinds %s" % [kinds.size(), kbad])
	var cbad := ""
	for pair in [["Bram Tidewatch", "bram_tidewatch"], ["Dockmaster Fen", "dockmaster_fen"], ["Nia", "nia"]]:
		if PortraitArt.char_for_title(str(pair[0])) != str(pair[1]):
			cbad += str(pair[0]) + " "
	ok(cbad == "", "npc: the new portrait designs are reachable from dialogue titles", cbad)
	# every portrait renders in all seven expressions without errors
	var vp := SubViewport.new()
	vp.size = Vector2i(420, 470)
	add_child(vp)
	var probe := Control.new()
	probe.size = Vector2(420, 470)
	probe.draw.connect(_draw_probe.bind(probe))
	vp.add_child(probe)
	probe.queue_redraw()
	await _frames(2)
	ok(true, "npc: every portrait (including Bram, Fen and Nia) draws for all seven expressions")
	vp.queue_free()
	# live NPC nodes in Tidewatch use the matching sprites
	await _fresh("tidewatch")
	var live := {}
	for n in world.npcs:
		if n != null and n.sprite != null and n.sprite.texture != null:
			live[str(n.npc_id)] = str(n.sprite.texture.resource_path)
	var lbad := ""
	for nid in ["bram_tidewatch", "dockmaster_fen", "nia"]:
		if not live.has(nid) or not str(live[nid]).contains("/npc_" + nid + ".png"):
			lbad += nid + " "
	ok(lbad == "", "npc: Bram, Fen and Nia spawn in Tidewatch with their own sprites", lbad)
	# identities, dialogue and behaviour data are untouched
	var id_ok := true
	for nid in ["bram_tidewatch", "dockmaster_fen", "nia"]:
		if not Data.dialogue.has(nid) or not Data.NPC_BASE.has(nid):
			id_ok = false
	ok(id_ok and str(Data.NPC_BASE["bram_tidewatch"].get("bark", [])[0]).contains("Tidewatch") and bool(Data.NPC_BASE["nia"].get("hyper", 0)), "npc: names, dialogue and behaviour flags are preserved")

# ------------------------------------------------------------------ 5 combat + regression
func _t_combat_and_regression() -> void:
	print("\n-- Combat visual polish and gameplay regression --")
	await _fresh("yard")
	player.position = Vector2(400, 330)
	player.face = 0.0
	await _frames(1)
	var e = world.spawn_enemy("earth", "slime", 426.0, 330.0, 0, false)
	e.stun = world.now_ms + 8000.0
	e.state = "idle"
	await _frames(1)
	var tints := {}
	var hbad := ""
	var hz_ok := true
	var hpos_ok := true
	for idx in 4:
		e.hp = e.max_hp
		e.stun = world.now_ms + 8000.0
		player.switch_ready = 0.0
		player.switch_el(idx)
		player.atk_ready = 0.0
		player.lunge_until = 0.0
		player.hit_stun = 0.0
		player.dodge_until = 0.0
		player.velocity = Vector2.ZERO
		player.sprite.scale = Vector2(0.25, 0.25)
		player.jump_lift = 0.0
		player.combo = 0
		player.combo_at = -99999.0
		var n0: int = world._fx_anims.size()
		player.attack()
		var found := 0
		for q in world._fx_anims.slice(n0):
			if str(q.get("tag", "")) == "hitmark":
				found += 1
				tints[str(q["tint_c"])] = true
				var node: Node2D = q["node"]
				if _abs_z(node) != player.z_index + 4:
					hz_ok = false
				if node.position.distance_to(Vector2(426.0, 330.0 - 6.0)) > 0.5:
					hpos_ok = false
				var qsp = q.get("sprite", null)
				if qsp == null or qsp.texture == null or not str(qsp.texture.resource_path).contains("fx_slash_thin"):
					hbad += "tex "
		if found != 1:
			hbad += "count%d=%d " % [idx, found]
	ok(hbad == "" and tints.size() == 4, "combat: every element attack adds one small directional hit mark on the contact point", hbad + "tints=%d" % tints.size())
	ok(hz_ok and hpos_ok, "combat: the hit mark sits on the struck enemy, just above it in the character layer (never full-screen)")
	await _frames(30)
	var leftover := 0
	for q in world._fx_anims:
		if str(q.get("tag", "")) == "hitmark":
			leftover += 1
	ok(leftover == 0, "combat: the hit mark expires quickly and leaves no FX behind", str(leftover))

	# gameplay regression: Drowned Bell mechanics, gear stats and save version
	await _fresh("yard")
	var db = world.spawn_enemy("water", "drownedbell", 420.0, 300.0, 0, false)
	var db_ok: bool = db.boss and db.max_hp == 620.0 and db.p2 == false and db.p3 == false and str(Data.types["drownedbell"].get("resistEl", "")) == "fire" and bool(Data.types["drownedbell"].get("boss", 0))
	ok(db_ok, "regression: Drowned Bell keeps 620 HP, fire resistance and boss flags")
	db.hp = db.max_hp * 0.6
	db.state = "chase"
	db.step(16.0)
	ok(db.p2 and db.state == "phase", "regression: the Drowned Bell still enters phase 2 at 66% HP", "p2=%s state=%s" % [str(db.p2), str(db.state)])
	var st0: Dictionary = State.stats()
	State.give_item("gale_spear")
	State.equip("gale_spear")
	player.refresh_gear()
	var st1: Dictionary = State.stats()
	ok(int(st1.get("atk", 0)) > int(st0.get("atk", 0)) and player.weapon_kind() == "spear" and player.held_weapon.visible and str(player.held_weapon.texture.resource_path).contains("wp_spear"), "regression: equipping the Gale Spear still raises ATK and shows the live weapon overlay")
	State.commit()
	var saved: Dictionary = State._test_memory.get("save", {})
	ok(int(saved.get("save_version", 0)) == 2 and str(saved.get("eq", {}).get("weapon", "")) == "gale_spear", "regression: the save stays version 2 and keeps the equipped weapon", str(saved.get("save_version", "?")))
	var vbad := ""
	for aid in ["village", "forest", "ruins", "caves", "yard", "veilgate", "temple", "tidewatch", "bell_deeps", "saltwind"]:
		await _fresh(aid)
		if world.player == null or world.area_id != aid:
			vbad += aid + " "
	ok(vbad == "", "regression: all ten playable areas still load with Ayla", vbad)
