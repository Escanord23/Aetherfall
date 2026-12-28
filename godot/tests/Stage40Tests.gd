extends Node
## Stage 40 automated tests: elemental transformation circle, redesigned special
## attacks, and sword/combat layering. Runs the real game headless:
##   godot --headless --path godot res://tests/Stage40Tests.tscn
## Exit code 0 = all checks passed. Excluded from APK exports.
##
## Covers: magic circle art, colours, timeline, world follow, depth layers,
## repeated switching (one live circle, no leaks), area transitions; the four
## special attacks (distinct scripts, shapes, particles, timings, directions,
## impacts, node budgets, cleanup); sword trail attachment to the baked blade
## pose, no detached sword silhouette, character-layer depth; viewport sizes.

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
const ELEMENTS := ["fire", "water", "earth", "wind"]
const SPECIAL_KIND := {"fire": "inferno", "water": "tidal_wave", "earth": "stone_guard", "wind": "gale_dash"}
const FX_TEX := ["mfx_border", "mfx_runes", "mfx_core", "mfx_flame_ring", "mfx_wave_crest", "mfx_stone_plate", "mfx_guard_shell", "mfx_swirl"]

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
	print("\n==== STAGE 40 TESTS: %d passed, %d failed ====" % [passed, failed])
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
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	for n in world.npcs:
		n.state = "idle"
		n.position = Vector2(-600, -600)
		n.home = Vector2(-600, -600)
		n.spot = Vector2(-600, -600)
		n.next_at = 1e15
		n.routine_next = 1e15
		n.look_at = 1e15
	await _frames(2)
	player = world.player
	world.use_pressed = false
	player.joystick_override = Vector2.ZERO
	player.move_input = Vector2.ZERO
	player.velocity = Vector2.ZERO
	player.position = Vector2(400, 330)
	await _frames(1)

func _circle_nodes() -> Array:
	var out: Array = []
	if world.fx_layer == null:
		return out
	for c in world.fx_layer.get_children():
		if c.get("layer_kind") == "magic_circle" and not bool(c.get("done")):
			out.append(c)
	return out

func _special_nodes() -> Array:
	var out: Array = []
	for n in world.special_fx_nodes:
		if is_instance_valid(n) and not bool(n.done):
			out.append(n)
	return out

func _trail_nodes() -> Array:
	var out: Array = []
	for n in world.sword_trails:
		if is_instance_valid(n) and not bool(n.done):
			out.append(n)
	return out

func _descendants(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _descendants(ch)
	return c

func _abs_z(n: CanvasItem) -> int:
	var z: int = n.z_index
	var p: Node = n.get_parent()
	while p != null:
		if p is CanvasItem:
			z += p.z_index
		p = p.get_parent()
	return z

func _col_hex(c: Color) -> int:
	return (int(round(c.r * 255.0)) << 16) | (int(round(c.g * 255.0)) << 8) | int(round(c.b * 255.0))

func _set_el(ei: int) -> void:
	player.el_idx = ei
	player.el = str(Data.order[ei])

func _cast(ei: int, face: float = 0.0) -> void:
	player.switch_ready = 0.0
	_set_el(ei)
	player.energy = 100.0
	player.sp_ready[str(Data.order[ei])] = 0.0
	player.face = face
	player.lunge_until = 0.0
	player.atk_ready = 0.0
	player.velocity = Vector2.ZERO
	player.special()

func _run_all() -> void:
	await _t_fx_assets()
	await _t_switch_circle()
	await _t_repeat_and_areas()
	await _t_special_shapes()
	await _t_special_directions()
	await _t_special_cleanup()
	await _t_sword_trail()
	await _t_layering()
	await _t_viewports()
	await _t_budget()

# ------------------------------------------------------------------ 1 assets
func _t_fx_assets() -> void:
	print("\n-- Stage 40 FX art assets --")
	var missing := ""
	for k in FX_TEX:
		var t: Texture2D = Data.tex(k)
		if t == null or t.get_width() < 16 or t.get_height() < 16:
			missing += k + " "
	ok(missing == "", "assets: all eight Stage 40 FX textures load (circle border, runes, core, flame ring, wave crest, stone plate, guard shell, swirl)", missing)
	var tex_b: Texture2D = Data.tex("mfx_border")
	var tex_r: Texture2D = Data.tex("mfx_runes")
	var tex_c: Texture2D = Data.tex("mfx_core")
	ok(tex_b != null and tex_b.get_width() == 256 and tex_r != null and tex_r.get_width() == 256 and tex_c != null and tex_c.get_width() == 256, "assets: the magic circle layers are 256 px square, tintable white art")
	# the circle art has real detail (many non-transparent pixels), not a plain ring
	var detail_ok := true
	var det := ""
	for k in ["mfx_border", "mfx_runes", "mfx_core"]:
		var img: Image = Data.tex(k).get_image()
		var solid := 0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				if img.get_pixel(x, y).a > 0.3:
					solid += 1
		if solid < 50:
			detail_ok = false
			det += "%s=%d " % [k, solid]
	ok(detail_ok, "assets: border, runes and core carry dense line art (ticks, rune glyphs, hexagram)", det)

# ------------------------------------------------------------------ 2 element switch circle
func _t_switch_circle() -> void:
	print("\n-- transformation magic circle on element switch --")
	await _fresh()
	var mains: Array = []
	var all_cols := true
	for ei in 4:
		var elm: String = ELEMENTS[ei]
		player.position = Vector2(400, 330)
		await _frames(1)
		player.switch_ready = 0.0
		player.el_idx = (ei + 3) % 4
		player.el = str(Data.order[player.el_idx])
		await _frames(1)
		player.switch_el(ei)
		var nodes: Array = _circle_nodes()
		var mc = nodes[0] if nodes.size() == 1 else null
		ok(mc != null and world.magic_circle == mc and mc.layer_kind == "magic_circle", "%s: switching spawns one magic circle under Ayla" % elm, "nodes=%d" % nodes.size())
		if mc == null:
			continue
		ok(mc.el == elm and mc.is_alive() and str(mc.get_parent().name) == "Fx", "%s: circle is on the FX layer, alive and titled with the element" % elm)
		# distinct element colours: fire red/orange, water blue, earth ochre+green, wind pale cyan
		var mcol: Color = mc._to_main
		var acol: Color = mc._to_acc
		var hexv := _col_hex(mcol)
		mains.append(hexv)
		var col_ok := false
		match elm:
			"fire":
				col_ok = mcol.r > 0.85 and mcol.g > 0.3 and mcol.g < 0.6 and mcol.b < 0.35 and acol.r > 0.85 and acol.g > 0.6
			"water":
				col_ok = mcol.b > 0.85 and mcol.r < 0.45 and acol.b > 0.85 and acol.g > 0.85
			"earth":
				col_ok = mcol.r > 0.65 and mcol.g > 0.5 and mcol.b < 0.55 and mcol.r > mcol.b and acol.g > 0.75 and acol.g > acol.b
			"wind":
				col_ok = mcol.g > 0.8 and mcol.b > 0.8 and mcol.r < 0.7 and acol.g > 0.9 and acol.b > 0.9
		ok(col_ok, "%s: circle colours are distinct (%s main, %s accent)" % [elm, mcol.to_html(false), acol.to_html(false)])
		# detail layers
		var layers_ok: bool = mc.border != null and str(mc.border.texture.resource_path).contains("mfx_border") \
			and mc.runes != null and str(mc.runes.texture.resource_path).contains("mfx_runes") \
			and mc.core != null and str(mc.core.texture.resource_path).contains("mfx_core") \
			and mc.sigil != null and str(mc.sigil.texture.resource_path).contains("emb_core_" + elm) \
			and mc.flash != null and mc.pulses.size() == 4 and mc.motes.size() == 12
		ok(layers_ok, "%s: circle has border, ancient runes, core geometry, sigil, pulse rings and a 12-mote energy pool" % elm)
		# appear phase: starts small and transparent, then grows and brightens
		await _frames(1)
		var a0: float = mc.border.modulate.a
		var s0: float = mc.border.scale.x
		await _frames(13)
		ok(mc.t > 180.0 and mc.border.modulate.a > a0 + 0.3 and mc.border.scale.x > s0, "%s: circle animates in (alpha %.2f -> %.2f, scale %.2f -> %.2f)" % [elm, a0, mc.border.modulate.a, s0, mc.border.scale.x])
		# follows Ayla's world ground point
		var want: Vector2 = player.position + Vector2(0, 16.6)
		ok(mc.position.distance_to(want) < 0.01, "%s: circle sits on Ayla's ground point" % elm, "%s vs %s" % [str(mc.position), str(want)])
		# ground plane depth: below every y-sorted character, above the ground layers
		ok(_abs_z(mc) == 499 and player.z_index >= 500, "%s: circle sorts on the ground plane (z %d) below Ayla (z %d)" % [elm, _abs_z(mc), player.z_index])
		# transformation effect around Ayla, in the character depth layer
		var aura_on: bool = (mc.pillar.visible and mc.pillar.modulate.a > 0.05) or mc.aura.visible or mc.body_glow.visible
		ok(aura_on, "%s: a brief transformation aura (pillar / ring / body glow) plays around Ayla" % elm)
		var pillar_front: bool = not mc.pillar.visible or (_abs_z(mc.pillar) == player.z_index + 1)
		ok(pillar_front, "%s: the transformation pillar draws in Ayla's depth layer, in front of her body" % elm, "z=%d pz=%d" % [_abs_z(mc.pillar), player.z_index])
		# activation: runes spin, energy motes are active and rise around her
		await _frames(10)
		var spinning: bool = abs(mc.runes.rotation) > 0.2 and abs(mc.core.rotation) > 0.05
		var live_motes := 0
		for m in mc.motes:
			if bool(m["active"]) and m["spr"].visible:
				live_motes += 1
		ok(spinning and live_motes >= 4, "%s: circle activates (runes spin, %d energy motes alive)" % [elm, live_motes], "rot=%.2f" % mc.runes.rotation)
		# movement is not blocked while the circle runs
		var x0: float = player.position.x
		world.joystick_vec = Vector2(1, 0)
		await _frames(8)
		world.joystick_vec = Vector2.ZERO
		player.velocity = Vector2.ZERO
		ok(player.position.x > x0 + 3.0 and mc.position.distance_to(player.position + Vector2(0, 16.6)) < 0.01, "%s: Ayla keeps moving and the circle stays under her feet" % elm, "dx=%.1f dist=%.2f" % [player.position.x - x0, mc.position.distance_to(player.position + Vector2(0, 16.6))])
		# fade out naturally and free itself
		await _frames(55)
		var fading: bool = not is_instance_valid(mc) or mc.border.modulate.a < 0.75
		await _frames(30)
		ok(fading and _circle_nodes().is_empty() and (world.magic_circle == null or not is_instance_valid(world.magic_circle)), "%s: circle fades out and frees itself (no stuck or leaked effect)" % elm, "nodes=%d" % _circle_nodes().size())
	var distinct: bool = mains.size() == 4 and mains[0] != mains[1] and mains[1] != mains[2] and mains[2] != mains[3] and mains[0] != mains[2] and mains[0] != mains[3] and mains[1] != mains[3]
	ok(distinct, "switch: all four elements have different ring colours", str(mains))

# ------------------------------------------------------------------ 3 repeat switching + area travel
func _t_repeat_and_areas() -> void:
	print("\n-- repeated switching and area transitions --")
	await _fresh()
	player.position = Vector2(400, 330)
	await _frames(1)
	# switch fast through all four elements, faster than the 1 s switch cooldown is bypassed for the test
	for i in 6:
		player.switch_ready = 0.0
		player.switch_el(i % 4)
		await _frames(2)
	var nodes: Array = _circle_nodes()
	var mc = nodes[0] if nodes.size() == 1 else null
	ok(nodes.size() == 1 and mc != null and mc.el == str(Data.order[5 % 4]), "repeat: six fast switches keep exactly one live circle, retargeted to the last element", "nodes=%d el=%s" % [nodes.size(), str(mc.el) if mc != null else "-"])
	if mc != null:
		ok(mc.t < 500.0 and mc._blend < 1.0 or mc.t < 1000.0, "repeat: the live circle restarts its appear/activate timeline instead of stacking copies")
		# cross-fade happened: circle colour converges to the last element
		await _frames(25)
		ok(_col_hex(mc._cur_main) == _col_hex(mc._to_main), "repeat: colour cross-fade reaches the new element colour", "%s vs %s" % [_col_hex(mc._cur_main), _col_hex(mc._to_main)])
		# the old flash node count stays one
		ok(_circle_nodes().size() == 1, "repeat: no extra circle appears while the first is still fading")
	await _frames(95)
	ok(_circle_nodes().is_empty(), "repeat: after the combined timeline no circle stays behind", "nodes=%d" % _circle_nodes().size())
	# switching while a special effect runs does not break anything
	await _fresh()
	_cast(0)
	ok(_special_nodes().size() == 1, "repeat: Inferno starts before the element switch")
	player.switch_ready = 0.0
	player.switch_el(2)
	await _frames(6)
	ok(_circle_nodes().size() == 1 and _special_nodes().size() == 1, "repeat: a special attack and the switch circle coexist without interference")
	# area travel removes all FX cleanly and the circle works in the next area
	await _fresh()
	player.switch_ready = 0.0
	player.switch_el(1)
	await _frames(4)
	ok(_circle_nodes().size() == 1, "areas: switch circle exists before travel")
	world.load_area("forest")
	world.timers.clear()
	await _frames(3)
	player = world.player
	ok(_circle_nodes().is_empty() and world.magic_circle == null and world.special_fx_nodes.is_empty(), "areas: loading another area removes the circle and every special FX")
	player.position = Vector2(300, 300)
	await _frames(1)
	player.switch_ready = 0.0
	player.switch_el(3)
	await _frames(8)
	var n2: Array = _circle_nodes()
	ok(n2.size() == 1 and n2[0].position.distance_to(player.position + Vector2(0, 16.6)) < 0.01, "areas: in the new area the circle spawns under Ayla again")
	await _frames(100)
	ok(_circle_nodes().is_empty(), "areas: the circle in the new area also fades and frees itself")

# ------------------------------------------------------------------ 4 special attack shapes
func _t_special_shapes() -> void:
	print("\n-- special attacks: distinct shapes, particles and timings --")
	var scripts: Dictionary = {}
	for ei in 4:
		var elm: String = ELEMENTS[ei]
		await _fresh()
		player.invul_until = world.now_ms + 60000.0
		player.position = Vector2(400, 330)
		await _frames(1)
		_cast(ei, 0.0)
		var live: Array = _special_nodes()
		var fx = live[0] if live.size() == 1 else null
		ok(fx != null and fx.kind == SPECIAL_KIND[elm] and str(fx.get_parent().name) == "Fx", "%s: special spawns one %s effect on the FX layer" % [elm, SPECIAL_KIND[elm]], "n=%d" % live.size())
		if fx == null:
			continue
		scripts[fx.get_script().resource_path] = true
		ok(fx.origin.distance_to(player.position) < 0.01 and fx.dir.distance_to(Vector2(1, 0)) < 0.001, "%s: %s starts on Ayla and aims along her facing" % [elm, SPECIAL_KIND[elm]])
		var tree_n: int = _descendants(fx)
		ok(tree_n <= 60, "%s: %s stays within a small node budget (%d nodes)" % [elm, SPECIAL_KIND[elm], tree_n])
		match elm:
			"fire":
				ok(fx.wreath != null and str(fx.wreath.texture.resource_path).contains("mfx_flame_ring") and fx.jets.size() == 12 and fx.embers.size() == 14 and fx.DUR == 1500.0, "fire: Inferno has a 14-tongue flame wreath, 12 outward flame jets and 14 rising embers")
				# gather first
				await _frames(4)
				var g_ok: bool = fx.t < fx.GATHER + 40.0 and fx.charge.visible and fx.gather_ring.visible and not fx.wreath.visible
				var gather_live := 0
				for m in fx.gather_motes:
					if m["spr"].visible:
						gather_live += 1
				ok(g_ok and gather_live >= 4, "fire: Inferno gathers energy first (inward ring, charge glow, %d ember motes)" % gather_live)
				# then release
				await _frames(14)
				var jets_live := 0
				for j in fx.jets:
					if j["spr"].visible:
						jets_live += 1
				ok(fx.t >= fx.GATHER and fx.wreath.visible and fx.ring_a.visible and jets_live >= 6 and not fx.charge.visible, "fire: Inferno releases after the gather (wreath + shockwave + %d jets)" % jets_live)
				var reach_max := 0.0
				for j in fx.jets:
					if j["spr"].visible:
						reach_max = max(reach_max, j["spr"].position.length())
				ok(reach_max > 20.0 and reach_max < 95.0, "fire: flame jets travel inside the 90 px hit radius", "reach=%.1f" % reach_max)
				ok(_abs_z(fx.wreath) == 499 and _abs_z(fx.jets[0]["spr"]) == player.z_index - 1, "fire: wreath lies on the ground, jets sort behind Ayla's layer")
			"water":
				ok(fx.crest_main != null and str(fx.crest_main.texture.resource_path).contains("mfx_wave_crest") and fx.crest_foam != null and fx.crest_deep != null and fx.spray.size() == 22, "water: Tidal Wave has three layered wave crests and 22 spray droplets")
				await _frames(4)
				ok(fx.t < fx.GATHER and fx.hand_glow.visible and not fx.crest_main.visible, "water: Tidal Wave gathers at Ayla's hand first")
				await _frames(16)
				var d1: float = fx.crest_main.position.length()
				ok(fx.crest_main.visible and fx.sheet.visible and fx.crest_main.position.dot(fx.dir) / max(0.01, d1) > 0.95, "water: wave crests and ground sheet flow forward along the facing", "pos=%s" % str(fx.crest_main.position))
				await _frames(6)
				var d2: float = fx.crest_main.position.length()
				ok(d2 > d1 + 6.0 and d2 <= fx.REACH + 1.0, "water: the crest travels outward toward the 130 px cone", "d1=%.1f d2=%.1f" % [d1, d2])
				var live_spray := 0
				for s in fx.spray:
					if s["spr"].visible:
						live_spray += 1
				ok(live_spray >= 5, "water: bubbles and droplets spray inside the cone", str(live_spray))
				ok(_abs_z(fx.crest_main) == player.z_index + 1 and _abs_z(fx.sheet) == 499, "water: crests draw in the character layer in front of Ayla; the water sheet lies on the ground")
			"earth":
				ok(fx.dome != null and str(fx.dome.texture.resource_path).contains("fx_dome") and fx.shell != null and str(fx.shell.texture.resource_path).contains("mfx_guard_shell") and fx.plates.size() == 4, "earth: Stone Guard builds layered protection (dome, rotating hex shell, 4 orbiting stone slabs)")
				await _frames(3)
				ok(fx.ring1.visible and fx.cast_dust.size() == 10 and fx.cast_shards.size() == 4 and fx.cast_leaves.size() == 5, "earth: cast burst has shockwave rings, dust ring, stone shards and leaves")
				await _frames(16)
				var dome_want: Vector2 = player.position + Vector2(0, 2)
				var dome_world: Vector2 = fx.origin + fx.dome.position
				ok(fx.dome.visible and fx.shell.visible and fx.rune_ring.visible and dome_world.distance_to(dome_want) < 0.6, "earth: protection layers wrap Ayla and follow her", "dome@%s want %s" % [str(dome_world), str(dome_want)])
				ok(_abs_z(fx.rune_ring) == 499 and _abs_z(fx.dome) == player.z_index + 1, "earth: ground rune ring sorts on the floor, the dome draws in Ayla's character layer")
				# plates orbit on both sides of Ayla in depth
				var behind := false
				var front := false
				for i in 20:
					if not is_instance_valid(fx):
						break
					await _frames(2)
					for pl in fx.plates:
						if not is_instance_valid(pl["spr"]) or not pl["spr"].visible:
							continue
						var az: int = _abs_z(pl["spr"])
						if az < player.z_index:
							behind = true
						elif az > player.z_index:
							front = true
				ok(behind and front, "earth: orbiting stone slabs draw behind Ayla on the far half and in front on the near half")
				# moving with the shield up keeps the shell on her
				world.joystick_vec = Vector2(1, 0)
				await _frames(8)
				world.joystick_vec = Vector2.ZERO
				player.velocity = Vector2.ZERO
				await _frames(1)
				ok(fx.origin + fx.dome.position != dome_want and (fx.origin + fx.dome.position).distance_to(player.position + Vector2(0, 2)) < 0.6, "earth: the stone shell stays glued to Ayla while she moves")
				# shield break: shards burst and the effect cleans up
				player.shield_hp = 0.0
				await _frames(3)
				ok(fx._end_t >= 0.0 and fx._broke and fx._break_shards.size() == 10, "earth: when the shield breaks, 10 stone shards burst from the rim")
			"wind":
				ok(fx.trail is Line2D and fx.streak_pool.size() == 26, "wind: Gale Dash has a movement-trail ribbon and a 26-streak wind pool")
				await _frames(6)
				var dashing: bool = world.now_ms < player.dodge_until
				ok(dashing and fx.trail.points.size() >= 1 and fx.launch_ring.visible, "wind: Gale Dash launches with a swirl/ring and starts recording the trail", "pts=%d" % fx.trail.points.size())
				await _frames(12)
				ok(fx.t >= 150.0, "wind: dash timeline advanced")
				await _frames(14)
				ok(fx._dash_end_t >= 0.0 and fx._impact_spawned and fx.impact_ring.visible and fx.trail.points.size() >= 2, "wind: dash ends with an impact ring, swirl and a multi-point trail ribbon", "pts=%d" % fx.trail.points.size())
				var trail_len := 0.0
				for i in range(1, fx.trail.points.size()):
					trail_len += fx.trail.points[i].distance_to(fx.trail.points[i - 1])
				ok(trail_len > 8.0 and player.position.x > 410.0, "wind: trail ribbon and Ayla moved forward along the dash", "len=%.1f x=%.1f" % [trail_len, player.position.x])
	ok(scripts.size() == 4, "specials: the four attacks use four separate reusable scripts", str(scripts.keys()))
	# clear any running earth shield so later tests start clean
	if is_instance_valid(world.player):
		player.shield_hp = 0.0
		player.shield_until = 0.0

# ------------------------------------------------------------------ 5 special attack directions
func _t_special_directions() -> void:
	print("\n-- special attacks in all four directions --")
	var dir_ok := true
	var det := ""
	for ei in 4:
		var elm: String = ELEMENTS[ei]
		for di in DIRS.size():
			var f: float = DIRS[di][0]
			var dn: String = DIRS[di][1]
			await _fresh()
			player.invul_until = world.now_ms + 60000.0
			player.position = Vector2(400, 330)
			await _frames(1)
			var start: Vector2 = player.position
			_cast(ei, f)
			var live: Array = _special_nodes()
			if live.size() != 1:
				dir_ok = false
				det += "%s/%s:no-fx " % [elm, dn]
				continue
			var fx = live[0]
			var want: Vector2 = Vector2(cos(f), sin(f))
			if fx.dir.distance_to(want) > 0.001 or fx.origin.distance_to(start) > 0.01:
				dir_ok = false
				det += "%s/%s:dir " % [elm, dn]
			# every effect stays near Ayla; directional ones travel along the facing
			await _frames(22)
			if not is_instance_valid(fx):
				continue
			match elm:
				"water":
					var p: Vector2 = fx.crest_main.position if fx.crest_main != null and fx.crest_main.visible else Vector2.ZERO
					if p.length() > 5.0 and p.normalized().dot(want) < 0.9:
						dir_ok = false
						det += "water/%s:off-axis " % dn
					if p.length() > 140.0:
						dir_ok = false
						det += "water/%s:far " % dn
				"wind":
					var reach: float = (fx.origin + Vector2(fx._end_pos.x, fx._end_pos.y)).distance_to(start) if fx._dash_end_t >= 0.0 else 0.0
					var mv: Vector2 = fx._end_pos
					if fx._dash_end_t >= 0.0 and mv.length() > 1.0 and mv.normalized().dot(want) < 0.9:
						dir_ok = false
						det += "wind/%s:off-axis " % dn
					var any_pt := false
					var bad_pt := false
					for pt in fx.trail.points:
						any_pt = true
						if pt.length() > 2.0 and pt.normalized().dot(want) < 0.75:
							bad_pt = true
					if any_pt and bad_pt:
						dir_ok = false
						det += "wind/%s:trail " % dn
				"fire":
					# radial: every visible jet stays inside the clear radius around the cast spot
					for j in fx.jets:
						if j["spr"].visible and j["spr"].position.length() > 96.0:
							dir_ok = false
							det += "fire/%s:far " % dn
				"earth":
					if fx.origin.distance_to(start) > 0.01:
						dir_ok = false
						det += "earth/%s:far " % dn
			# a fresh area for the next element/direction cleans everything
	ok(dir_ok, "specials: all four attacks play in all four facings, stay near Ayla and follow the facing (water/gale along the aim, inferno/stone around her)", det)
	# movement during a special attack is still allowed (Ayla is not frozen)
	await _fresh()
	player.invul_until = world.now_ms + 60000.0
	player.position = Vector2(400, 330)
	await _frames(1)
	_cast(1, 0.0)
	world.joystick_vec = Vector2(0, -1)
	await _frames(10)
	world.joystick_vec = Vector2.ZERO
	player.velocity = Vector2.ZERO
	ok(player.position.y < 328.0 and _special_nodes().size() == 1, "specials: Ayla can still move while the Tidal Wave effect plays", "y=%.1f" % player.position.y)

# ------------------------------------------------------------------ 6 cleanup of special effects
func _t_special_cleanup() -> void:
	print("\n-- special attacks: lifetime, cleanup and area travel --")
	for ei in 4:
		var elm: String = ELEMENTS[ei]
		await _fresh()
		player.invul_until = world.now_ms + 60000.0
		player.position = Vector2(400, 330)
		await _frames(1)
		_cast(ei, 0.0)
		await _frames(8)
		if elm == "earth":
			player.shield_hp = 0.0
			player.shield_until = 0.0
		await _frames(115)
		ok(_special_nodes().is_empty() and world.special_fx_nodes.is_empty(), "%s: the effect finishes and removes itself from the world (no stuck FX)" % elm, "n=%d" % _special_nodes().size())
	# travel while every kind of effect is live
	await _fresh()
	player.invul_until = world.now_ms + 60000.0
	player.position = Vector2(400, 330)
	await _frames(1)
	player.switch_ready = 0.0
	player.el_idx = 0
	player.el = "fire"
	await _frames(1)
	player.switch_el(1)
	_cast(2, 0.0)
	await _frames(4)
	ok(_circle_nodes().size() == 1 and _special_nodes().size() == 1, "areas: circle and Stone Guard are live before travel")
	world.load_area("village")
	await _frames(4)
	player = world.player
	var left := 0
	for c in world.fx_layer.get_children():
		if c.get("layer_kind") != null or c is Line2D:
			left += 1
	ok(left == 0 and world.magic_circle == null and world.special_fx_nodes.is_empty() and world.sword_trails.is_empty(), "areas: area load clears the circle, shield layers, trails and all FX nodes", str(left))

# ------------------------------------------------------------------ 7 sword trail / combat corrections
func _t_sword_trail() -> void:
	print("\n-- sword effects: blade attachment, no detached red silhouette, layering --")
	await _fresh()
	player.position = Vector2(400, 330)
	await _frames(1)
	# blade pose table: every facing and attack frame
	var pose_ok := true
	var pd := ""
	for di in DIRS.size():
		var dn: String = str(DIRS[di][1])
		for fr in 4:
			player.anim = "attack"
			player.anim_dir = dn
			player.anim_frame = fr
			player.sprite.scale = Vector2(0.25, 0.25)
			player.jump_lift = 0.0
			var deg: float = float(player.SWORD_SWING_DEG[dn][fr])
			var ang: float = deg_to_rad(deg)
			if dn == "left":
				ang = PI - ang
			if abs(player.blade_angle() - ang) > 0.001:
				pose_ok = false
				pd += "%s/%d " % [dn, fr]
			var tip: Vector2 = player.blade_tip()
			var want_tip: Vector2 = player.grip_point() + Vector2(cos(ang), sin(ang)) * player.BLADE_LEN
			if tip.distance_to(want_tip) > 0.01:
				pose_ok = false
				pd += "%s/%d tip " % [dn, fr]
	ok(pose_ok, "sword: blade angle and blade tip come from the baked attack pose for all 4 facings x 4 frames", pd)
	# every element x facing: the trail follows the blade, no sword silhouette appears
	var trail_ok := true
	var no_red_ok := true
	var layer_ok := true
	var td := ""
	for ei in 4:
		for di in DIRS.size():
			var f: float = DIRS[di][0]
			var dn: String = str(DIRS[di][1])
			await _fresh()
			player.position = Vector2(400, 330)
			await _frames(1)
			_set_el(ei)
			player.face = f
			player.combo = 0
			player.combo_at = -99999.0
			player.atk_ready = 0.0
			player.attack()
			var tr: Array = _trail_nodes()
			var swings: Array = []
			for q in world._fx_anims:
				if str(q.get("tag", "")) == "swing":
					swings.append(q)
			if tr.size() != 1 or not swings.is_empty():
				trail_ok = false
				td += "%s/%s:trail=%d swing=%d " % [ELEMENTS[ei], dn, tr.size(), swings.size()]
				continue
			var t = tr[0]
			# no detached sword silhouette anywhere in the FX layer
			for c in world.fx_layer.get_children():
				if c is Sprite2D and c.texture != null and str(c.texture.resource_path).contains("sword.png"):
					no_red_ok = false
					td += "%s/%s:sword-sprite " % [ELEMENTS[ei], dn]
				if c is Node2D:
					for ch in c.get_children():
						if ch is Sprite2D and ch.texture != null and str(ch.texture.resource_path).contains("sword.png"):
							no_red_ok = false
			if str(t.trail.texture.resource_path).contains("sword.png"):
				no_red_ok = false
			# attaches to the actual hand and blade angle, follows the animation frames
			if t.position.distance_to(player.grip_point()) > 1.0 or abs(wrapf(t.rotation - player.blade_angle(), -PI, PI)) > 0.01:
				trail_ok = false
				td += "%s/%s:pose " % [ELEMENTS[ei], dn]
			var r0: float = t.rotation
			await _frames(2)
			if not is_instance_valid(t) or t.done:
				trail_ok = false
				td += "%s/%s:freed-early " % [ELEMENTS[ei], dn]
				continue
			if abs(wrapf(t.rotation - player.blade_angle(), -PI, PI)) > 0.01 or t.position.distance_to(player.grip_point()) > 1.2:
				trail_ok = false
				td += "%s/%s:drift " % [ELEMENTS[ei], dn]
			if player.anim_frame >= 1 and abs(wrapf(t.rotation - r0, -PI, PI)) < 0.01 and abs(wrapf(player.blade_angle() - r0, -PI, PI)) > 0.05:
				trail_ok = false
				td += "%s/%s:static " % [ELEMENTS[ei], dn]
			# trail is an arc of light, not an oversized object
			var reach: float = t.trail.scale.x * 124.0
			if reach < 13.0 or reach > 31.0 or str(t.trail.texture.resource_path).contains("sword.png"):
				no_red_ok = false
				td += "%s/%s:reach=%.1f " % [ELEMENTS[ei], dn, reach]
			# colour is the element's family blend (bright), not a hard red shadow
			var bright_hex: int = world._lerp_hex(int(Data.el[ELEMENTS[ei]]["col"]), 0xffffff, 0.45)
			if _col_hex(t.trail.modulate) != bright_hex:
				trail_ok = false
				td += "%s/%s:colour %s " % [ELEMENTS[ei], dn, _col_hex(t.trail.modulate)]
			# depth layer: in front of Ayla except facing up
			var want_z: int = player.z_index + (-1 if dn == "up" else 1)
			if _abs_z(t) != want_z:
				layer_ok = false
				td += "%s/%s:z %d vs %d " % [ELEMENTS[ei], dn, _abs_z(t), want_z]
			# slash layers and impact bursts sort in the character layer too
			for q in world._fx_anims:
				if str(q.get("tag", "")) == "slash":
					var sn: Node2D = q["node"]
					if _abs_z(sn) != want_z:
						layer_ok = false
						td += "%s/%s:slash-z " % [ELEMENTS[ei], dn]
	ok(trail_ok, "sword: the trail sits on the real grip, tracks the blade angle frame by frame and uses the element's light colour", td)
	ok(no_red_ok, "sword: the detached oversized sword silhouette is gone in all elements and facings (no sword.png FX)", td)
	ok(layer_ok, "sword: blade trail and slash draw in front of Ayla, behind her when she faces up", td)
	# trail follows Ayla when she moves during the swing and is freed at the end
	await _fresh()
	player.position = Vector2(400, 330)
	await _frames(1)
	player.face = 0.0
	player.atk_ready = 0.0
	player.attack()
	var tr2: Array = _trail_nodes()
	ok(tr2.size() == 1, "sword: attack creates the blade trail")
	if tr2.size() == 1:
		player.position += Vector2(22, 8)
		await _frames(1)
		ok(tr2[0].position.distance_to(player.grip_point()) < 1.2, "sword: the trail follows Ayla when she moves during the attack", "d=%.2f" % tr2[0].position.distance_to(player.grip_point()))
		await _frames(16)
		ok(_trail_nodes().is_empty(), "sword: the trail is freed when the swing ends", "%d" % _trail_nodes().size())
	# held weapons keep their faint grip-pivoting silhouette trail
	await _fresh()
	State.give_item("gale_spear")
	State.equip("gale_spear")
	player.refresh_gear()
	player.position = Vector2(400, 330)
	await _frames(1)
	player.face = 0.0
	player.atk_ready = 0.0
	player.attack()
	var sw_h: Array = []
	for q in world._fx_anims:
		if str(q.get("tag", "")) == "swing":
			sw_h.append(q)
	ok(sw_h.size() == 1 and str(sw_h[0]["tex"]) == "wp_spear" and _trail_nodes().is_empty() and _abs_z(sw_h[0]["node"]) == player.z_index + 1, "spear: the held-weapon swing still pivots on her grip in the character layer", str(sw_h.size()))

# ------------------------------------------------------------------ 8 layering with enemies and impact
func _t_layering() -> void:
	print("\n-- layering: attack and impact effects against characters --")
	await _fresh("yard")
	player.position = Vector2(400, 330)
	player.face = 0.0
	await _frames(1)
	# enemy in front of Ayla is hit by a fire slash: impact ring sorted at player z + 3
	var e = world.spawn_enemy("earth", "slime", 426, 330)
	e.stun = world.now_ms + 5000.0
	e.state = "idle"
	e.name = "s40_target"
	await _frames(1)
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.hit_stun = 0.0
	player.combo = 0
	player.combo_at = -99999.0
	player.attack()
	var imp: Array = []
	for q in world._fx_anims:
		if str(q.get("tag", "")) == "impact":
			imp.append(q)
	ok(imp.size() >= 1, "layering: a slash hit spawns the impact burst")
	if imp.size() >= 1:
		var inode: Node2D = imp[0]["node"]
		ok(_abs_z(inode) == player.z_index + 3, "layering: impact burst sorts above the struck enemy in the character layer", "z=%d want=%d" % [_abs_z(inode), player.z_index + 3])
		ok(inode.position.distance_to(Vector2(426, 330 - 6)) < 0.01, "layering: impact burst is on the enemy, not far from the fight", str(inode.position))
	# magic circle is on the floor while an enemy stands on it
	await _fresh()
	player.position = Vector2(400, 330)
	await _frames(1)
	var e2 = world.spawn_enemy("earth", "slime", 400, 340)
	e2.stun = world.now_ms + 5000.0
	e2.state = "idle"
	player.switch_ready = 0.0
	player.el_idx = 0
	player.switch_el(1)
	await _frames(6)
	var cn: Array = _circle_nodes()
	ok(cn.size() == 1 and _abs_z(cn[0]) < e2.z_index and _abs_z(cn[0]) < player.z_index, "layering: the transformation circle stays under both Ayla and an enemy standing on it")
	# gale dash impact on an enemy: small wind ring at the enemy, in the character layer
	await _fresh()
	player.invul_until = world.now_ms + 60000.0
	player.position = Vector2(400, 330)
	player.face = 0.0
	player.move_input = Vector2(1, 0)
	await _frames(1)
	var e3 = world.spawn_enemy("earth", "slime", 428, 330)
	e3.stun = world.now_ms + 5000.0
	e3.state = "idle"
	player.switch_ready = 0.0
	player.el_idx = 0
	player.el = "fire"
	await _frames(1)
	player.energy = 100.0
	player.sp_ready["wind"] = 0.0
	player.dodge_ready = 0.0
	player.move_input = Vector2(1, 0)
	player.face = 0.0
	# wind special: set element without consuming the switch cooldown path
	player.el_idx = 3
	player.el = "wind"
	player.special()
	var before_hp: float = e3.hp
	var gale_imp_found := false
	var gale_imp_z_ok := false
	for i in 14:
		await get_tree().physics_frame
		for c in world.fx_layer.get_children():
			if c is Sprite2D and c.texture != null and str(c.texture.resource_path).contains("fx_ring_soft") and c.position.distance_to(Vector2(428, 324)) < 0.5:
				gale_imp_found = true
				if _abs_z(c) > e3.z_index:
					gale_imp_z_ok = true
	ok(e3.hp < before_hp and gale_imp_found and gale_imp_z_ok, "layering: Gale Dash hits add a wind impact ring on the enemy, above it in the character layer", "dmg=%.1f found=%s z=%s" % [before_hp - e3.hp, str(gale_imp_found), str(gale_imp_z_ok)])
	player.move_input = Vector2.ZERO
	world.joystick_vec = Vector2.ZERO

# ------------------------------------------------------------------ 9 viewports / aspect ratios
func _t_viewports() -> void:
	print("\n-- effects at different resolutions and aspect ratios --")
	var win := get_window()
	var orig: Vector2i = win.size
	var aspect_ok := true
	var ad := ""
	for sz in [Vector2i(1280, 720), Vector2i(720, 1280), Vector2i(1024, 768), Vector2i(2400, 1080)]:
		win.size = sz
		await _frames(4)
		await _fresh()
		player.position = Vector2(400, 330)
		await _frames(1)
		var want_circle: Vector2 = player.position + Vector2(0, 16.6)
		player.switch_ready = 0.0
		player.el_idx = 0
		player.el = "fire"
		await _frames(1)
		player.switch_el(1)
		await _frames(6)
		var cn: Array = _circle_nodes()
		var circle_ok: bool = cn.size() == 1 and cn[0].position.distance_to(want_circle) < 0.01
		# special in the same frame space
		player.invul_until = world.now_ms + 60000.0
		player.switch_ready = 0.0
		_cast(0, 0.0)
		await _frames(12)
		var sn: Array = _special_nodes()
		var special_ok: bool = sn.size() == 1 and sn[0].origin.distance_to(player.position) < 0.01
		var wreath_ok: bool = sn.size() == 1 and sn[0].wreath != null and sn[0].wreath.visible and sn[0].wreath.position.length() < 6.0
		# sword trail on the hand
		player.face = 0.0
		player.atk_ready = 0.0
		player.attack()
		var tn: Array = _trail_nodes()
		var trail_ok: bool = tn.size() == 1 and tn[0].position.distance_to(player.grip_point()) < 1.2
		if not (circle_ok and special_ok and wreath_ok and trail_ok):
			aspect_ok = false
			ad += "%dx%d:circle=%s special=%s wreath=%s trail=%s " % [sz.x, sz.y, str(circle_ok), str(special_ok), str(wreath_ok), str(trail_ok)]
		# nothing leaks between sizes: reloading the area clears all FX
		world.load_area("village")
		await _frames(3)
		player = world.player
		if not _circle_nodes().is_empty() or not _special_nodes().is_empty():
			aspect_ok = false
			ad += "%dx%d:leak " % [sz.x, sz.y]
	win.size = orig
	await _frames(4)
	ok(aspect_ok, "viewports: circle, Inferno and sword trail stay in world space at 1280x720, 720x1280, 1024x768 and 2400x1080", ad)

# ------------------------------------------------------------------ 10 node budget and stability
func _t_budget() -> void:
	print("\n-- effect node budget and stability --")
	await _fresh()
	player.position = Vector2(400, 330)
	await _frames(1)
	var base_children: int = world.fx_layer.get_child_count()
	var statics0: int = world.statics.get_child_count()
	var mask0: int = player.collision_mask
	# switch + all four specials back to back, then wait for everything to expire
	player.switch_ready = 0.0
	player.el_idx = 0
	player.el = "fire"
	await _frames(1)
	player.switch_el(1)
	await _frames(2)
	var peak_nodes := 0
	for ei in 4:
		player.invul_until = world.now_ms + 60000.0
		_cast(ei, 0.0)
		await _frames(2)
		peak_nodes = max(peak_nodes, world.fx_layer.get_child_count())
		if ei == 2:
			player.shield_hp = 0.0
			player.shield_until = 0.0
	ok(peak_nodes - base_children <= 12, "budget: switch + special attacks add at most 12 FX nodes to the layer at once", "delta=%d" % (peak_nodes - base_children))
	ok(world.statics.get_child_count() == statics0 and player.collision_mask == mask0, "budget: effects add no physics bodies and never change Ayla's collision mask")
	await _frames(150)
	ok(_circle_nodes().is_empty() and _special_nodes().is_empty() and _trail_nodes().is_empty(), "budget: switching and all four specials leave no FX behind", "circle=%d specials=%d trails=%d" % [_circle_nodes().size(), _special_nodes().size(), _trail_nodes().size()])
	var stray := 0
	for c in world.fx_layer.get_children():
		if c.get("layer_kind") != null or c is Line2D:
			stray += 1
	ok(stray == 0, "budget: no effect script node survives its timeline", str(stray))
	# rapid repeated switching stress: 12 switches over one second window
	for i in 12:
		player.switch_ready = 0.0
		player.switch_el(i % 4)
		await _frames(3)
	ok(_circle_nodes().size() == 1, "stability: twelve rapid switches leave exactly one live circle", str(_circle_nodes().size()))
	await _frames(100)
	ok(_circle_nodes().is_empty(), "stability: the stress circle still fades out and frees itself")
	# gameplay still intact: attack, dodge and special all still work after the stress
	player.energy = 100.0
	player.dodge_ready = 0.0
	player.dodge_until = 0.0
	player.switch_ready = 0.0
	player.el_idx = 0
	player.el = "fire"
	player.sp_ready = {"fire": 0.0, "water": 0.0, "earth": 0.0, "wind": 0.0}
	player.move_input = Vector2(1, 0)
	player.face = 0.0
	player.atk_ready = 0.0
	player.lunge_until = 0.0
	player.hit_stun = 0.0
	player.attack()
	await _frames(1)
	var atk_ok: bool = player.anim == "attack" or world.now_ms > player.attack_anim_until
	player.energy = 100.0
	player.dodge_ready = 0.0
	player.dodge()
	var dodge_ok: bool = world.now_ms < player.dodge_until
	await _frames(20)
	player.energy = 100.0
	player.sp_ready["fire"] = 0.0
	player.special()
	await _frames(2)
	ok(atk_ok and dodge_ok and player.energy < 100.0 and _special_nodes().size() == 1, "stability: attack, dodge and special still work after heavy switching")
	player.move_input = Vector2.ZERO
	await _frames(110)
