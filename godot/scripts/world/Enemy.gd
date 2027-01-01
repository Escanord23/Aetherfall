extends CharacterBody2D
## Enemy: regular monsters (Stage 17 identities) and the two guardians
## (Gloomroot: Stage 14, Ashen Warden: Stage 15, both with Stage 17 presentation rules).

const TAU_F := TAU
const GL_WIND := {"sweep": 660.0, "slam": 820.0, "fan": 600.0, "erupt": 760.0, "bloom": 840.0}
const GL_NAMES := {"sweep": "ROOT SWEEP", "slam": "GUARDIAN SLAM", "fan": "THORN FAN", "erupt": "ROOT ERUPTION", "bloom": "GLOOM BLOOM"}
const WD_WIND := {"slam": 760.0, "fan": 680.0, "rain": 820.0, "rush": 760.0, "cataclysm": 1120.0}
const WD_NAMES := {"slam": "MAGMA SLAM", "fan": "EMBER FAN", "rain": "CINDER RAIN", "rush": "FURNACE RUSH", "cataclysm": "MOLTEN CATACLYSM"}
const WD_VENTS := [[330.0, 380.0], [670.0, 380.0], [340.0, 570.0], [660.0, 570.0]]
# Stage 43: Drowned Bell boss (Bell Deeps)
const BELL_WIND := {"toll": 760.0, "slam": 700.0, "ripple": 640.0, "tide": 780.0}
const BELL_NAMES := {"toll": "DROWNED TOLL", "slam": "TIDAL SLAM", "ripple": "RIPPLE FAN", "tide": "TIDE RAIN"}

var world = null
var type := "slime"
var elm := "fire"
var elite := false
var base_scale := 1.0
var r := 10.0
var hp := 30.0
var max_hp := 30.0
var spd := 45.0
var dmg := 15.0
var touch := 5.0
var boss := false
var state := "idle"
var until := 0.0
var cd := 0.0
var aim := 0.0
var dir := 1
var stun := 0.0
var burn_until := 0.0
var burn_tick := 0.0
var slow_until := 0.0
var gale_id := 0
var dying := false
var die_at := 0.0
var fade_at := 0.0
var seen := false
var face_x := 1
var atk := ""
var hurt_flash_until := 0.0
var hurt_flash_col := Color(1.8, 1.8, 1.8)
var hit_until := 0.0
var next_wander := 0.0
var wander_v := Vector2.ZERO
var ph := 0.0
var feint_until := 0.0
var feint_cd := 0.0
var feint_dir := Vector2.ZERO
var hop_prev := false
# Stage 42: signature monster timers and Bramble Sentinel phase flags.
var sig_regen_at := 0.0
var mb_adds1 := false
var mb_adds2 := false
# Stage 43: Tidebound Sentinel shell window and Drowned Bell phase state.
var mb_vuln_until := 0.0
var bell_jars_spawned := false
var bell_armor_broken := false
var bell_pix := 0
var bell_last := ""

# bosses
var p2 := false
var p3 := false
var core_open := false
var gl_pix := 0
var gl_last_pat := ""
var gl_pat_done := 0
var gl_next_burrow := 0.0
var gl_atk_at := 0.0
var gl_sweep_hit := false
var burrow_to := Vector2.ZERO
var wd_pix := 0
var wd_last_atk := ""
var wd_quench := 0.0
var wd_quench_hold := 0.0
var wd_cat_countdown := 0
var wd_vent_at := 0.0
var wd_dash_aim := 0.0
var wd_rush_hit := false
var wd_trail_at := 0.0
var wd_dust_at := 0.0
var wd_last_time := 0.0
var wd_exposed := false
var wd_shots_fired := false
# Stage 46: Emberheart Siphon state on the Ashen Warden, and the Order siphon unit.
var wd_siphon = null
var wd_siphon_spawned := false
var wd_siphon_broken := false

# visuals
var sprite: Sprite2D
var shadow: Sprite2D
var frames: Dictionary = {}
var anim_kind := ""
var anim_frame := 0
var anim_t := 0.0
var anim_ms := 200.0
var anim_loop := true
var mod_tint := Color.WHITE
var _boss_tex_warned := false

func setup(w, t: String, e: String, px: float, py: float, wave_n: int = 0, is_elite: bool = false) -> void:
	world = w
	type = t
	elm = e
	var T: Dictionary = Data.types[t]
	boss = bool(T.get("boss", 0))
	var wv: float = max(0, wave_n - 1)
	elite = is_elite
	var base := 1.0
	if elite:
		base = 1.2
	if type == "ashenwarden" or type == "veilwarden":
		base = 1.35
	base_scale = base
	r = float(T.get("r", 10)) * (1.35 if type == "ashenwarden" else base)
	if type == "gloomroot":
		r = 29.0
		base_scale = 1.0
	elif type == "ashenwarden" or type == "veilwarden":
		r = 36.0
		base_scale = 1.35
	elif type == "bramble_sentinel":
		base_scale = 1.45
	elif type == "slagwarden":
		base_scale = 1.55
		r = 26.0
	elif type == "cinder_alpha":
		base_scale = 1.45
		r = 24.0
	elif type == "order_siphon":
		base_scale = 1.0
		r = 13.0
	elif type == "tidebound_sentinel":
		base_scale = 1.35
		r = 26.0
	elif type == "drownedbell":
		base_scale = 1.5
		r = 38.0
	if boss:
		hp = float(T["hp"])
		max_hp = hp
		spd = float(T["spd"])
		dmg = float(T["dmg"])
		touch = float(T["touch"])
	else:
		hp = round(float(T["hp"]) * (1.0 + 0.12 * wv) * (1.6 if elite else 1.0))
		max_hp = hp
		spd = float(T["spd"]) * (1.0 + 0.02 * wv) * (1.15 if elite else 1.0)
		dmg = round(float(T["dmg"]) * (1.0 + 0.08 * wv) * (1.25 if elite else 1.0))
		touch = round(float(T["touch"]) * (1.0 + 0.08 * wv) * (1.25 if elite else 1.0))
	position = Vector2(px, py)
	dir = 1 if randf() < 0.5 else -1
	ph = randf() * TAU_F
	cd = world.now_ms + 700.0
	frames = Data.enemy_frames(type, elm)
	_setup_nodes()
	if boss:
		world.boss_spawned(self)

func _setup_nodes() -> void:
	collision_layer = 4
	collision_mask = 2 | 8
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = min(r, 32.0)
	cs.shape = shape
	cs.position = Vector2(0, 6 if boss else (4.0 if float(Data.types[type].get("tex", 32)) <= 32 else 12.0) * base_scale)
	add_child(cs)
	shadow = Sprite2D.new()
	shadow.texture = Data.tex("lf_soft")
	shadow.modulate = Color(0.03, 0.06, 0.05, 0.5)
	shadow.scale = Vector2(r * 0.11, r * 0.05) if not boss else Vector2(r * 0.09, r * 0.035)
	shadow.position = Vector2(0, 10 if not boss else 14)
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.scale = Vector2(base_scale, base_scale) if not boss else Vector2(base_scale, base_scale)
	if boss:
		sprite.z_index = 10
	add_child(sprite)
	_play("idle", true)

func _now() -> float:
	return world.now_ms

func _mood() -> String:
	if not boss:
		return ""
	return "m3" if p3 else ("m2" if p2 else "m1")

func _anim_list(kind: String) -> Array:
	if boss:
		if kind == "idle" or kind == "move":
			# bosses use move while walking and idle when still
			pass
		return Data.boss_frame_list(type, _mood(), kind)
	var d: Array = frames.get(kind, [])
	return d

func _play(kind: String, force: bool = false) -> void:
	if not boss and frames.has(kind):
		if kind == anim_kind and not force:
			return
		anim_kind = kind
		anim_frame = 0
		anim_t = 0.0
		var fr: Dictionary = Data.enemy_counts(type)
		var rt: Dictionary = Data.enemy_rates(type)
		anim_ms = 1000.0 / max(0.1, float(rt.get(kind, 5.0)))
		anim_loop = kind in ["idle", "move", "run", "walk"]
		_apply_frame()
		return
	if boss:
		if kind == anim_kind and not force:
			return
		anim_kind = kind
		anim_frame = 0
		anim_t = 0.0
		var frs: Dictionary = Data.boss_counts(type)
		var rates: Dictionary = Data.boss_rates(type)
		var k := kind
		if (type == "ashenwarden") and not frs.has(k):
			if k == "move": k = "move"
			elif k == "idle": k = "idle"
		if not frs.has(k):
			return
		anim_ms = 1000.0 / max(0.1, float(rates.get(k, 5.0)))
		anim_loop = k in ["idle", "move"]
		anim_kind = kind
		_apply_frame()

func _apply_frame() -> void:
	var arr: Array = []
	if boss:
		var k := anim_kind
		var frs: Dictionary = Data.boss_counts(type)
		if not frs.has(k):
			k = "idle"
		if frs.has(k):
			arr = Data.boss_frame_list(type, _mood(), k)
		if arr.is_empty():
			# Fallback for platforms where boss frames failed to load.
			if not _boss_tex_warned:
				_boss_tex_warned = true
				push_warning("Enemy._apply_frame: boss frames empty for type '%s' mood '%s' anim '%s'; attempting fallback" % [type, _mood(), anim_kind])
			var fallback := Data.boss_prefix(type) + "_m1_idle_0"
			var tf := Data.tex(fallback)
			if tf != null:
				arr = [tf]
	else:
		if frames.has(anim_kind):
			arr = frames[anim_kind]
	if arr.is_empty():
		return
	sprite.texture = arr[clampi(anim_frame, 0, arr.size() - 1)]

func _advance(delta_ms: float, ts: float = 1.0) -> void:
	anim_t += delta_ms * ts
	if anim_ms <= 0.0:
		return
	var step := anim_t / anim_ms
	var arr_n := 1
	if boss:
		var k := anim_kind
		var frs: Dictionary = Data.boss_counts(type)
		arr_n = int(frs.get(k, 1))
	else:
		arr_n = int(Data.enemy_counts(type).get(anim_kind, 1))
	if anim_loop:
		anim_frame = int(floor(step)) % max(1, arr_n)
	else:
		anim_frame = int(min(float(arr_n - 1), floor(step)))
	_apply_frame()

func _stop() -> void:
	velocity = Vector2.ZERO

func _go(ang: float, sp: float) -> void:
	velocity = Vector2(cos(ang), sin(ang)) * sp

func _dist_to_player() -> Array:
	var p: Node2D = world.player
	var v: Vector2 = p.position - position
	return [v.length(), v.angle()]

func _vulnerable(t: float) -> bool:
	var p = world.player
	if p == null or p.dead:
		return false
	return t > p.invul_until and t >= p.dodge_until and not (t < p.jump_until and p.jump_lift > 8.0)

func _tele(ang: float, dist: float) -> Vector2:
	return Vector2(clamp(position.x + cos(ang) * dist, 26.0, world.area_w - 26.0), clamp(position.y + 8.0 + sin(ang) * dist, 26.0, world.area_h - 26.0))

# ================================================================== update
func step(delta_ms: float) -> void:
	var t := _now()
	if dying:
		_advance(delta_ms)
		if t >= die_at and fade_at == 0.0:
			fade_at = t + 180.0
		if fade_at > 0.0:
			sprite.modulate.a = clamp((fade_at - t) / 180.0, 0.0, 1.0)
			if t >= fade_at:
				world.remove_enemy(self)
		return
	# burning
	if t < burn_until and t >= burn_tick:
		burn_tick = t + 500.0
		world.popup(position.x, position.y - 12, "3", "#ff9a4a", 11)
		world.sparks(position.x, position.y, int(Data.el["fire"]["col"]), 3, 14)
		_apply_damage(3.0, t)
		if dying:
			return
	# flash (Stage 27: weak hits flash in the striking element colour, like the reference)
	if t < hurt_flash_until:
		mod_tint = hurt_flash_col
	else:
		mod_tint = Color.WHITE
	if state == "windup":
		mod_tint = mod_tint * Color(1.25, 0.72, 0.68)
	# Stage 25: the Veil Magister wears the Warden's frame in violet veil light.
	# Stage 44: its unique vw_ frames keep the violet veil tint that the tests and
	# the encounter read as "veil light".
	if type == "veilwarden":
		mod_tint = mod_tint * Color(0.78, 0.66, 1.32)
	# Stage 42: regional palettes on the shared reference frames.
	# Stage 44: drownedbell, bramble_sentinel and tidebound_sentinel now own their
	# colour palettes in their own frame sets (db_/bs_/ts_).
	match type:
		"thornling": mod_tint = mod_tint * Color(0.72, 0.86, 0.62)
		"mossback": mod_tint = mod_tint * Color(0.6, 0.86, 0.58)
		"gloom_moth": mod_tint = mod_tint * Color(0.86, 0.95, 1.0)
		"drowned_echo": mod_tint = mod_tint * Color(0.74, 0.86, 1.0)
		"bell_jelly": mod_tint = mod_tint * Color(0.62, 0.88, 0.96)
		"reef_dasher": mod_tint = mod_tint * Color(0.7, 0.9, 0.95)
		"salt_brute": mod_tint = mod_tint * Color(0.76, 0.82, 0.9)
		"cinder_hound": mod_tint = mod_tint * Color(1.0, 0.62, 0.42)
		"ash_wisp": mod_tint = mod_tint * Color(1.0, 0.56, 0.36)
		"magma_brute": mod_tint = mod_tint * Color(1.0, 0.68, 0.5)
	sprite.modulate = Color(mod_tint.r, mod_tint.g, mod_tint.b, sprite.modulate.a)
	if type == "bramble_sentinel":
		_sentinel_step(delta_ms, t)
	elif type == "tidebound_sentinel":
		_tide_sentinel_step(delta_ms, t)
	elif type == "slagwarden":
		_slag_step(delta_ms, t)
	elif type == "cinder_alpha":
		_alpha_step(delta_ms, t)
	elif type == "order_siphon":
		_siphon_step(delta_ms)
	elif type == "bell_jar":
		_stop()
		_play("idle")
		_advance(delta_ms)
	elif boss:
		if type == "gloomroot":
			_gloom_step(delta_ms, t)
		elif type == "drownedbell":
			_bell_step(delta_ms, t)
		elif type == "tideking":
			_king_step(delta_ms, t)
		else:
			_warden_step(delta_ms, t)
	else:
		_normal_step(delta_ms, t)
	# facing
	if anim_kind in ["move", "run", "walk"] and abs(velocity.x) > 3.0:
		face_x = -1 if velocity.x < 0 else 1
	elif state in ["windup", "prep"]:
		face_x = -1 if cos(aim) < 0 else 1
	sprite.flip_h = face_x < 0
	move_and_slide()
	# Stage 39: enemies share the world boundary with Ayla, so knockback, lunges and
	# dashes can never push them out of the area.
	var pb: Rect2 = world.play_bounds
	var bm: float = min(float(r), 32.0) + 2.0
	position.x = clamp(position.x, pb.position.x + bm, pb.end.x - bm)
	position.y = clamp(position.y, pb.position.y + bm, pb.end.y - bm)
	z_index = 500 + int(clamp(position.y, -3900.0, 3500.0))

func _normal_step(delta_ms: float, t: float) -> void:
	var T: Dictionary = Data.types[type]
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var p = world.player
	var spd_now := spd * (0.5 if t < slow_until else 1.0) * (1.1 if elm == "wind" else 1.0)
	# Stage 42 signature: Mossback regrows while it stands in the grass. Fire stops it.
	if type == "mossback" and hp < max_hp and t > burn_until and t >= sig_regen_at:
		sig_regen_at = t + 700.0
		hp = min(max_hp, hp + 4.0)
		world.sparks(position.x, position.y - 4.0, 0x8fdc5c, 3, 12.0)
	if t < stun:
		velocity = velocity.move_toward(Vector2.ZERO, 0.4 * delta_ms)
		_play("hurt")
		_advance(delta_ms)
		return
	var vuln := _vulnerable(t)
	match state:
		"idle":
			if p != null and not p.dead and d < float(T["detect"]):
				state = "chase"
				if not seen:
					seen = true
					world.popup(position.x, position.y - r - 14, "!", "#ffd54a", 14)
				cd = max(cd, t + 400.0)
			if t > next_wander:
				var w := randf() < 0.5
				var ang := randf() * TAU_F
				wander_v = Vector2(cos(ang), sin(ang)) * 20.0 if w else Vector2.ZERO
				next_wander = t + randf_range(800.0, 1800.0)
			velocity = wander_v
			_play("idle" if velocity.length() <= 4.0 else "move")
		"chase":
			if d > float(T["detect"]) + 80.0:
				state = "idle"
			elif T.get("ranged", 0) == 1:
				if d < float(T["keepMin"]):
					_go(a + PI, spd_now)
				elif d > float(T["keepMax"]):
					_go(a, spd_now)
				else:
					_go(a + dir * PI * 0.5, spd_now * 0.6)
				if t > cd and d < float(T["keepMax"]) + 40.0 and p != null and not p.dead:
					state = "windup"
					until = t + float(T["wind"])
					aim = a
					_stop()
					Sfx.play("warn")
			else:
				if type == "slime":
					# Stage 17: hop-settle pursuit, 620 ms cycle
					var hop := int(t / 310.0 + ph) % 2 == 0
					if hop and not hop_prev:
						world.sparks(position.x, position.y + r, 0xd8c8a0, 2, 14)
					hop_prev = hop
					_go(a, spd_now * (1.35 if hop else 0.12))
				elif type == "dasher":
					# Stage 17: orbit wide, feint sideways, then commit
					if t > feint_cd and d < 210.0 and d > 105.0 and t > cd - 100000.0:
						feint_until = t + 180.0
						feint_cd = t + 1500.0
						feint_dir = Vector2(cos(a + dir * PI * 0.5), sin(a + dir * PI * 0.5))
					if t < feint_until:
						velocity = feint_dir * spd_now * 1.6
					elif d < 150.0:
						_go(a + dir * 1.1, spd_now)
					else:
						_go(a, spd_now)
				elif type == "brute":
					_go(a, spd_now)
				else:
					_go(a, spd_now)
				if d < float(T.get("trig", 999999.0)) and t > cd and p != null and not p.dead:
					state = "windup"
					until = t + float(T["wind"])
					aim = a
					_stop()
					Sfx.play("warn")
					world.popup(position.x, position.y - r - 14, "!", "#ff4040", 18)
				elif d < r + 8.0 and vuln:
					world.hurt_player(p, position, touch)
			_play("run" if (velocity.length() > spd * 0.9 and type != "brute") else "move", false)
		"windup":
			_stop()
			if t < until - 150.0:
				aim = a
			if t >= until:
				if T.get("ranged", 0) == 1:
					_shoot()
					state = "recover"
					until = t + float(T["rec"])
					cd = t + float(T["fireCd"]) + randf() * 400.0
				elif T.has("slam"):
					_slam(t, float(T["slam"]), dmg)
					# Stage 42 signature: Thornling grows a short thorn ring around its slam.
					if type == "thornling":
						world.add_hazard({"t0": t, "x": position.x, "y": position.y + 8.0, "tele": 460.0, "r": 64.0, "dmg": round(dmg * 0.45), "el": "earth", "life": 360.0, "kind": "root"})
						world.popup(position.x, position.y - r - 20.0, "THORN RING", "#a8e06a", 11)
					state = "recover"
					until = t + float(T["rec"])
				else:
					state = "lunge"
					until = t + float(T["ms"])
					velocity = Vector2(cos(aim), sin(aim)) * float(T["lspd"])
					world.sparks(position.x, position.y + r, 0xd8c8a0, 3, 16)
					if type == "reef_dasher":
						world.add_hazard({"t0": t, "x": position.x, "y": position.y + 6.0, "tele": 260.0, "r": 30.0, "dmg": round(dmg * 0.45), "el": "water", "life": 320.0, "kind": "wave"})
						world.popup(position.x, position.y - r - 14.0, "REEF DASH", "#9fe8ff", 11)
					elif type == "cinder_hound":
						world.add_hazard({"t0": t, "x": position.x, "y": position.y + 6.0, "tele": 260.0, "r": 28.0, "dmg": round(dmg * 0.45), "el": "fire", "life": 320.0, "kind": "trail"})
						world.popup(position.x, position.y - r - 14.0, "EMBER LUNGE", "#ffb36a", 11)
					elif type == "bell_jelly":
						world.ring_fx(position.x, position.y + 6.0, 0x9fe8ff, 48, false)
						world.popup(position.x, position.y - r - 14.0, "BELL RING", "#9fe8ff", 11)
			_play("prep")
		"lunge":
			if d < r + 12.0 and vuln:
				world.hurt_player(p, position, dmg)
			if type == "bell_jelly" and d < 58.0 and p != null and not p.dead and vuln:
				p.slow_until = max(p.slow_until, t + 1600.0)
				world.ring_fx(position.x, position.y + 6.0, 0x9fe8ff, 48, true)
			if t >= until:
				state = "recover"
				until = t + float(T["rec"])
				_stop()
			_play("atk")
		"recover":
			_stop()
			if t >= until:
				if T.get("ranged", 0) == 1:
					cd = max(cd, t + 400.0)
				if type == "dasher" or (T.get("ranged", 0) == 1 and d < 95.0):
					state = "retreat"
					until = t + 420.0
				else:
					state = "chase"
					until = t + 500.0
					cd = max(cd, t + 400.0)
			_play("rec")
		"retreat":
			_go(a + PI, spd_now * 1.2)
			if t >= until:
				state = "chase"
			_play("move")
		_:
			state = "chase"
	_advance(delta_ms, clamp(velocity.length() / max(1.0, float(T["spd"])), 0.55, 1.35) if state in ["chase", "retreat"] else 1.0)

# ================================================================== Stage 42: Bramble Sentinel
# Mini-boss of Whisperwood: a root construct that guards the old Earth path. It
# slams in a line, then opens a thorn ring; at 2/3 and 1/3 HP it calls Thornlings.
# Wind (Wind > Earth) is its weakness; it uses the shared brute reference frames.
func _sentinel_summon(n: int) -> void:
	if world == null:
		return
	var a0 := randf() * TAU_F
	for i in n:
		var ang := a0 + i * TAU_F / float(max(1, n))
		world.spawn_enemy("earth", "thornling", position.x + cos(ang) * 54.0, position.y + sin(ang) * 40.0, 0, false)
	world.popup(position.x, position.y - 58.0, "THORNLINGS!", "#a8e06a", 13)
	world.ring_fx(position.x, position.y + 6.0, 0x8fdc5c, 56, false)
	Sfx.play("surge")

func _sentinel_step(delta_ms: float, t: float) -> void:
	var T: Dictionary = Data.types[type]
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var p = world.player
	var spd_now := spd * (0.5 if t < slow_until else 1.0)
	if not mb_adds1 and hp <= max_hp * 0.66:
		mb_adds1 = true
		_sentinel_summon(2)
	if not mb_adds2 and hp <= max_hp * 0.33:
		mb_adds2 = true
		_sentinel_summon(2)
	if t < stun:
		velocity = velocity.move_toward(Vector2.ZERO, 0.35 * delta_ms)
		_play("hurt")
		_advance(delta_ms)
		return
	var vuln := _vulnerable(t)
	match state:
		"idle", "chase":
			if p == null or p.dead or d > float(T["detect"]) + 80.0:
				_stop()
				_play("idle")
				_advance(delta_ms)
				return
			if t >= cd:
				if d < 170.0:
					state = "prep_slam"
					until = t + 560.0
					aim = a
					cd = t + 2300.0
					_stop()
					world.popup(position.x, position.y - r - 16.0, "ROOT SLAM", "#ffd27a", 12)
					Sfx.play("warn")
				elif d < 250.0:
					state = "prep_ring"
					until = t + 700.0
					cd = t + 2600.0
					_stop()
					world.popup(position.x, position.y - r - 16.0, "THORN RING", "#ff8a6a", 12)
					Sfx.play("warn")
				else:
					_go(a, spd_now)
					_play("move")
			else:
				_go(a, spd_now)
				if d < r + 10.0 and vuln:
					world.hurt_player(p, position, touch)
				_play("move")
		"prep_slam":
			_stop()
			if t < until - 140.0:
				aim = a
			if t >= until:
				# a line of root spikes along the aimed direction
				for i in 4:
					var dist := 34.0 + i * 34.0
					world.add_hazard({"t0": t + 40.0 + i * 30.0, "x": position.x + cos(aim) * dist, "y": position.y + 8.0 + sin(aim) * dist, "tele": 420.0, "r": 26.0, "dmg": round(dmg * 0.7), "el": "earth", "life": 380.0, "kind": "root"})
				world.ring_fx(position.x, position.y + 6.0, 0x8fdc5c, 38, true)
				world.shake(140.0, 0.006)
				Sfx.play("hit")
				state = "recover"
				until = t + 880.0
				_play("atk")
			_play("prep")
		"prep_ring":
			_stop()
			if t >= until:
				world.ring_fx(position.x, position.y + 6.0, 0xffb36a, 92, true)
				world.sparks(position.x, position.y + 6.0, 0x8fdc5c, 16, 40.0)
				world.shake(160.0, 0.007)
				if p != null and position.distance_to(p.position) < 92.0 + 8.0 and vuln:
					world.hurt_player(p, position, round(dmg * 1.1))
				state = "recover"
				until = t + 980.0
				_play("atk")
			_play("prep")
		"recover":
			_stop()
			if t >= until:
				state = "chase"
			_play("rec")
		_:
			state = "chase"
	_advance(delta_ms)

# ================================================================== Stage 43: Tidebound Sentinel
# Mini-boss of Bell Deeps: a bronze water-warden. Earth cracks its shell and opens
# a 3.6s vulnerable window; at 2/3 and 1/3 HP it calls Bell Jellies.
func _tide_summon(n: int) -> void:
	if world == null:
		return
	var a0 := randf() * TAU_F
	for i in n:
		var ang := a0 + i * TAU_F / float(max(1, n))
		world.spawn_enemy("water", "bell_jelly", clamp(position.x + cos(ang) * 58.0, 40.0, world.area_w - 40.0), clamp(position.y + sin(ang) * 44.0, 40.0, world.area_h - 40.0), 0, false)
	world.popup(position.x, position.y - r - 24.0, "BELL JELLIES!", "#9fe8ff", 13)
	world.ring_fx(position.x, position.y + 6.0, 0x9fe8ff, 58, false)
	Sfx.play("surge")

func _tide_sentinel_step(delta_ms: float, t: float) -> void:
	var T: Dictionary = Data.types[type]
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var p = world.player
	var spd_now := spd * (0.5 if t < slow_until else 1.0)
	if not mb_adds1 and hp <= max_hp * 0.66:
		mb_adds1 = true
		_tide_summon(2)
	if not mb_adds2 and hp <= max_hp * 0.33:
		mb_adds2 = true
		_tide_summon(2)
	if t < stun:
		velocity = velocity.move_toward(Vector2.ZERO, 0.35 * delta_ms)
		_play("hurt")
		_advance(delta_ms)
		return
	var vuln := _vulnerable(t)
	match state:
		"idle", "chase":
			if p == null or p.dead or d > float(T["detect"]) + 80.0:
				_stop()
				_play("idle")
				_advance(delta_ms)
				return
			if t >= cd:
				if d < 170.0:
					state = "prep_slam"
					until = t + 560.0
					aim = a
					cd = t + 2300.0
					_stop()
					world.popup(position.x, position.y - r - 16.0, "TIDE SLAM", "#ffd27a", 12)
					Sfx.play("warn")
				elif d < 250.0:
					state = "prep_ring"
					until = t + 700.0
					cd = t + 2600.0
					_stop()
					world.popup(position.x, position.y - r - 16.0, "TIDE RING", "#9fe8ff", 12)
					Sfx.play("warn")
				else:
					_go(a, spd_now)
					_play("move")
			else:
				_go(a, spd_now)
				if d < r + 10.0 and vuln:
					world.hurt_player(p, position, touch)
				_play("move")
		"prep_slam":
			_stop()
			if t < until - 140.0:
				aim = a
			if t >= until:
				for i in 4:
					var dist := 34.0 + i * 34.0
					world.add_hazard({"t0": t + 40.0 + i * 30.0, "x": position.x + cos(aim) * dist, "y": position.y + 8.0 + sin(aim) * dist, "tele": 420.0, "r": 26.0, "dmg": round(dmg * 0.7), "el": "water", "life": 380.0, "kind": "wave"})
				world.ring_fx(position.x, position.y + 6.0, 0x9fe8ff, 38, true)
				world.shake(140.0, 0.006)
				Sfx.play("hit")
				state = "recover"
				until = t + 880.0
				_play("atk")
			_play("prep")
		"prep_ring":
			_stop()
			if t >= until:
				world.ring_fx(position.x, position.y + 6.0, 0x9fe8ff, 96, true)
				world.sparks(position.x, position.y + 6.0, 0x7fd8ff, 16, 40.0)
				world.shake(160.0, 0.007)
				if p != null and position.distance_to(p.position) < 96.0 + 8.0 and vuln:
					world.hurt_player(p, position, round(dmg * 1.1))
				state = "recover"
				until = t + 980.0
				_play("atk")
			_play("prep")
		"recover":
			_stop()
			if t >= until:
				state = "chase"
			_play("rec")
		_:
			state = "chase"
	_advance(delta_ms)

# ================================================================== Stage 46: Emberdeep mini-bosses
# The Slag Warden (Emberfall Mine) is an armored furnace golem. Its iron shield turns
# every blow except Water; Water cools the shield for 4.2 s and opens it to every element.
func _mb_summon(n: int, kind: String = "cinder_hound") -> void:
	if world == null:
		return
	for i in n:
		var ang := randf() * TAU_F
		world.spawn_enemy("fire", kind, clamp(position.x + cos(ang) * 46.0, 40.0, world.area_w - 40.0), clamp(position.y + sin(ang) * 34.0, 40.0, world.area_h - 40.0), 0, false)
	world.popup(position.x, position.y - r - 30.0, "CINDER HOUNDS!", "#ffb36a", 13)
	world.ring_fx(position.x, position.y + 6.0, 0xff8a3a, 58, false)
	Sfx.play("surge")

func _slag_step(delta_ms: float, t: float) -> void:
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var p = world.player
	var spd_now := spd * (0.5 if t < slow_until else 1.0)
	if not mb_adds1 and hp <= max_hp * 0.66:
		mb_adds1 = true
		_mb_summon(2)
	if not mb_adds2 and hp <= max_hp * 0.33:
		mb_adds2 = true
		_mb_summon(2)
	if t < stun:
		velocity = velocity.move_toward(Vector2.ZERO, 0.35 * delta_ms)
		_play("hurt")
		_advance(delta_ms)
		return
	var vuln := _vulnerable(t)
	var opn := t < mb_vuln_until
	match state:
		"idle", "chase":
			if p == null or p.dead or d > 340.0:
				_stop()
				_play("idle")
				_advance(delta_ms)
				return
			state = "chase"
			if d > 72.0:
				_go(a, spd_now * (0.7 if opn else 1.0))
			else:
				_go(a + PI * 0.5 * dir, spd_now * 0.4)
			if d < r + 10.0 and vuln:
				world.hurt_player(p, position, touch)
			if t >= cd and d < 190.0 and p != null and not p.dead:
				state = "prep_slam"
				until = t + 640.0
				aim = a
				cd = t + 2300.0
				_stop()
				world.popup(position.x, position.y - r - 18.0, "VENT BURST", "#ffb36a", 12)
				Sfx.play("warn")
			_play("move")
		"prep_slam":
			_stop()
			if t < until - 140.0:
				aim = a
			if t >= until:
				var cx := position.x + cos(aim) * 70.0
				var cy := position.y + 8.0 + sin(aim) * 70.0
				for k in 3:
					var ang := aim + (k - 1) * 0.9
					world.add_hazard({"t0": t + 60.0 + k * 90.0, "x": clamp(cx + cos(ang) * 34.0, 26.0, world.area_w - 26.0), "y": clamp(cy + sin(ang) * 34.0, 26.0, world.area_h - 26.0), "tele": 720.0, "r": 30.0, "dmg": round(dmg * 0.55), "el": "fire", "life": 460.0, "kind": "vent"})
				world.ring_fx(cx, cy, 0xff8a3a, 42, true)
				world.shake(160.0, 0.006)
				Sfx.play("hit")
				state = "recover"
				until = t + 820.0
			_play("prep")
		"recover":
			_stop()
			if t >= until:
				state = "chase"
				cd = max(cd, t + 300.0)
			_play("rec")
		_:
			state = "chase"
	_advance(delta_ms)

# The Cinder Alpha (Ashfall Overlook) is a huge ember hound. It pounces in a line
# and leaves a fire trail; after every pounce it is exposed for a moment.
func _alpha_step(delta_ms: float, t: float) -> void:
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var p = world.player
	var spd_now := spd * (0.5 if t < slow_until else 1.0)
	if not mb_adds1 and hp <= max_hp * 0.5:
		mb_adds1 = true
		_mb_summon(2)
	if t < stun:
		velocity = velocity.move_toward(Vector2.ZERO, 0.35 * delta_ms)
		_play("hurt")
		_advance(delta_ms)
		return
	var vuln := _vulnerable(t)
	match state:
		"idle", "chase":
			if p == null or p.dead or d > 360.0:
				_stop()
				_play("idle")
				_advance(delta_ms)
				return
			state = "chase"
			if t >= cd and d < 240.0 and p != null and not p.dead:
				state = "prep_pounce"
				until = t + 520.0
				aim = a
				wd_rush_hit = false
				_stop()
				world.popup(position.x, position.y - r - 18.0, "EMBER POUNCE", "#ffb36a", 12)
				Sfx.play("warn")
			else:
				if d > 90.0:
					_go(a, spd_now)
				else:
					_go(a + PI * 0.6 * dir, spd_now * 0.8)
				if d < r + 10.0 and vuln:
					world.hurt_player(p, position, touch)
			_play("move")
		"prep_pounce":
			_stop()
			if t < until - 150.0:
				aim = a
			if t >= until:
				state = "pounce"
				until = t + 460.0
				wd_dash_aim = aim
				wd_trail_at = t
				velocity = Vector2(cos(aim), sin(aim)) * 430.0
				world.shake(110.0, 0.004)
				Sfx.elem("fire")
			_play("prep")
		"pounce":
			velocity = Vector2(cos(wd_dash_aim), sin(wd_dash_aim)) * 430.0
			if t > wd_trail_at:
				wd_trail_at = t + 70.0
				world.add_hazard({"t0": t, "x": position.x, "y": position.y + 8.0, "tele": 260.0, "dmgDur": 150.0, "r": 24.0, "dmg": round(dmg * 0.4), "el": "fire", "life": 640.0, "kind": "trail"})
			if d < r + 16.0 and vuln and not wd_rush_hit:
				wd_rush_hit = true
				world.hurt_player(p, position, round(dmg * 0.9))
			if t >= until:
				_stop()
				state = "recover"
				until = t + 950.0
				cd = t + 2500.0
				world.popup(position.x, position.y - r - 24.0, "EXPOSED!", "#ffe0a0", 13)
			_play("atk")
		"recover":
			_stop()
			if t >= until:
				state = "chase"
			_play("rec")
		_:
			state = "chase"
	_advance(delta_ms)

# The Order siphon that the Ashen Warden grows in phase 2. It is warded except while
# the Warden is quenched; then Water breaks it fastest.
func _siphon_step(delta_ms: float) -> void:
	_stop()
	_play("idle")
	_advance(delta_ms)

func _siphon_live() -> bool:
	return wd_siphon != null and is_instance_valid(wd_siphon) and not wd_siphon.dying

func _siphon_break() -> void:
	var wd = world.boss
	if wd != null and is_instance_valid(wd):
		wd.wd_siphon_broken = true
		wd.wd_siphon = null
	if not State.data["flags"].get("ed_heart_siphon", false):
		State.data["flags"]["ed_heart_siphon"] = true
		Timeline.record_event("emberheart_siphon_broken")
	State.commit()
	world.popup(position.x, position.y - 46.0, "SIPHON BROKEN!", "#9fe8ff", 15)
	world.flash(Color(0.47, 0.75, 1.0), 0.22)
	world.shake(220.0, 0.006)
	world.toast("The heart siphon shatters. The Warden has nothing left to drink.")
	Sfx.play("surge")

# ================================================================== Stage 43: Drowned Bell
# Major boss of Bell Deeps. Fire is resisted; Earth cracks its bronze shell.
# Phase 2 calls three Chorus jars (bell_jar) that shield it until silenced;
# phase 3 adds echo rings and Tidal Slams.
func _bell_haz(t0: float, x: float, y: float, extra: Dictionary) -> void:
	var h := {"t0": t0, "x": clamp(x, 26.0, world.area_w - 26.0), "y": clamp(y, 26.0, world.area_h - 26.0), "tele": 700.0, "life": 520.0, "r": 34.0, "dmg": round(dmg * 0.42), "el": "water", "kind": "bell", "bell": true}
	for k in extra.keys():
		h[k] = extra[k]
	world.add_hazard(h)

func _bell_pick(d: float) -> String:
	var list: Array
	if p3:
		list = ["toll", "slam", "ripple", "tide", "toll", "ripple"] if d < 150.0 else ["ripple", "tide", "slam", "toll", "ripple", "tide"]
	elif p2:
		list = ["toll", "slam", "ripple", "tide", "slam", "toll"] if d < 150.0 else ["ripple", "tide", "toll", "slam", "ripple", "tide"]
	else:
		list = ["slam", "toll", "ripple", "tide", "slam"] if d < 140.0 else ["ripple", "tide", "slam", "toll", "ripple"]
	var n := str(list[bell_pix % list.size()])
	bell_pix += 1
	if n == bell_last:
		n = str(list[bell_pix % list.size()])
		bell_pix += 1
	bell_last = n
	return n

func _bell_phase(t: float, n: int) -> void:
	state = "phase"
	until = t + (1500.0 if n == 3 else 1300.0)
	atk = ""
	core_open = false
	_stop()
	if n == 2 and not p2:
		p2 = true
	elif n == 3 and not p3:
		p3 = true
	world.clear_hazards("bell")
	var fx_col := 0xbfeaff if n == 3 else 0x6fb8f0
	world.ring_fx(position.x, position.y + 8.0, fx_col, 170.0 + n * 20.0, true)
	world.ring_fx(position.x, position.y + 8.0, 0xffffff, 104, false)
	world.shake(520.0 if n == 3 else 360.0, 0.014 if n == 3 else 0.009)
	world.flash(Color(0.55, 0.8, 1.0), 0.3)
	world.popup(position.x, position.y - 100.0, "THE DEEP ANSWERS!" if n == 3 else "THE CHORUS RISES!", "#dff6ff" if n == 3 else "#9fe8ff", 19)
	world.sparks(position.x, position.y + 4.0, fx_col, 30, 62)
	world.sparks(position.x, position.y + 4.0, 0xffffff, 18, 44)
	Sfx.play("surge")
	world.toast("Phase 3: the Bell tolls with the full tide. Earth cracks its bronze shell." if n == 3 else "Phase 2: the Chorus jars shield the Bell. Silence all three to break its armor!")
	if n == 2 and not bell_jars_spawned:
		bell_jars_spawned = true
		var spots := [[-72.0, -16.0], [72.0, -16.0], [0.0, 44.0]]
		for s in spots:
			var jx: float = clamp(position.x + float(s[0]), 42.0, world.area_w - 42.0)
			var jy: float = clamp(position.y + float(s[1]), 42.0, world.area_h - 42.0)
			world.spawn_enemy("water", "bell_jar", jx, jy, 0, false)
		world.popup(position.x, position.y - 74.0, "CHORUS JARS!", "#bfeaff", 13)
	var cnt := 12 if n == 3 else 8
	var rr := 150.0 if n == 3 else 120.0
	for i in cnt:
		var ang := i * TAU_F / cnt + (0.2 if n == 3 else 0.0)
		_bell_haz(t + (1250.0 if n == 3 else 1000.0), position.x + cos(ang) * rr, position.y + 8.0 + sin(ang) * rr, {"tele": 720.0, "r": 32.0, "dmg": round(dmg * 0.45), "life": 520.0})

func _bell_recover(t: float, which: String) -> void:
	state = "recover"
	core_open = which in ["toll", "slam"]
	until = t + (900.0 if p3 else (1000.0 if p2 else 1100.0))
	cd = until + (650.0 if p3 else (800.0 if p2 else 1100.0))
	if core_open:
		world.popup(position.x, position.y - 96.0, "CORE OPEN!", "#dff6ff", 14)
		world.ring_fx(position.x, position.y + 8.0, 0x9fe8ff, 54, false)
		Sfx.play("react")

func _bell_execute(t: float, p) -> void:
	core_open = false
	match atk:
		"toll":
			state = "slam"
			until = t + 420.0
			_stop()
			var R := 140.0 if p3 else (128.0 if p2 else 118.0)
			world.ring_fx(position.x, position.y + 8.0, 0x9fe8ff, int(R), true)
			world.ring_fx(position.x, position.y + 8.0, 0xffffff, int(R * 0.55), false)
			world.shake(220.0 if p3 else 170.0, 0.009 if p3 else 0.007)
			Sfx.play("hit")
			if p != null and Vector2(position.x, position.y + 8.0).distance_to(p.position) < R + 6.0 and _vulnerable(t):
				world.hurt_player(p, position, round(dmg * 0.85))
			var echoes := 3 if p3 else (2 if p2 else 0)
			for k in range(1, echoes + 1):
				for i in 8:
					var ang := i * TAU_F / 8.0 + k * 0.35
					var rr := 54.0 + k * 58.0
					_bell_haz(t + 180.0 + k * 300.0 + i * 18.0, position.x + cos(ang) * rr, position.y + 8.0 + sin(ang) * rr, {"tele": 560.0, "r": 30.0, "dmg": round(dmg * 0.38), "life": 520.0})
			world.sparks(position.x, position.y + 16.0, 0x9fe8ff, 12, 40)
		"slam":
			state = "slam"
			until = t + 380.0
			_stop()
			var ix := position.x + cos(aim) * 42.0
			var iy := position.y + 10.0 + sin(aim) * 42.0
			var RS := 96.0
			world.ring_fx(ix, iy, 0x6fb8f0, int(RS), true)
			world.ring_fx(ix, iy, 0xdff6ff, int(RS * 0.55), false)
			world.shake(200.0 if p3 else 160.0, 0.008 if p3 else 0.006)
			Sfx.play("hit")
			if p != null and Vector2(ix, iy).distance_to(p.position) < RS + 6.0 and _vulnerable(t):
				world.hurt_player(p, position, round(dmg * 0.85))
			var rows: Array = [90.0, 150.0, 210.0, 270.0] if p3 else ([95.0, 165.0, 235.0] if p2 else [95.0, 165.0])
			for k in rows.size():
				for j in range(-1, 2):
					var ang2 := aim + j * (0.42 if p3 else 0.38)
					_bell_haz(t + 160.0 + k * 230.0 + j * 20.0, ix + cos(ang2) * rows[k], iy + sin(ang2) * rows[k], {"tele": 520.0 + k * 80.0, "r": 32.0, "dmg": round(dmg * 0.42), "life": 620.0})
			world.sparks(ix, iy, 0x9fe8ff, 12, 40)
		"ripple":
			state = "fan"
			until = t + 360.0
			_stop()
			var n := 9 if p3 else (7 if p2 else 5)
			var spread := 1.25 if p3 else (1.05 if p2 else 0.85)
			var sdmg: float = round(dmg * 0.42)
			var ox := position.x + cos(aim) * 30.0
			var oy := position.y + 6.0 + sin(aim) * 30.0
			for i in n:
				var ang3: float = aim + (i - (n - 1) * 0.5) * (spread / max(1, n - 1))
				world.spawn_shot(ox, oy, ang3, 155.0 + (10.0 if p2 else 0.0) + (10.0 if p3 else 0.0), 2300.0, sdmg, "water", {"boss": 1, "slow": 1})
			world.sparks(ox, oy, 0x9fe8ff, 10, 34)
			Sfx.elem("water")
		_:
			state = "tide"
			until = t + 520.0
			_stop()
			var n2 := 15 if p3 else (12 if p2 else 9)
			for i in n2:
				var px := 0.0
				var py := 0.0
				if p != null and i < n2 - 3:
					px = p.position.x + randf_range(-120.0, 120.0)
					py = p.position.y + randf_range(-90.0, 90.0)
				else:
					px = position.x + randf_range(-230.0, 230.0)
					py = position.y + randf_range(-160.0, 160.0)
				_bell_haz(t + 140.0 + i * 55.0, px, py, {"tele": 820.0, "r": 34.0, "dmg": round(dmg * 0.4), "life": 520.0})
			world.shake(140.0, 0.004)
			Sfx.play("cast")
			world.popup(position.x, position.y - 100.0, "TIDE RAIN", "#bfeaff", 15)

func _bell_step(delta_ms: float, t: float) -> void:
	var T: Dictionary = Data.types[type]
	var p = world.player
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var hp_r := hp / max_hp
	if not p2 and hp_r <= 0.66:
		_bell_phase(t, 2)
		_advance(delta_ms)
		return
	if p2 and not p3 and hp_r <= 0.33:
		_bell_phase(t, 3)
		_advance(delta_ms)
		return
	spd = float(T["spd"]) * (1.15 if p2 else 1.0) * (1.2 if p3 else 1.0)
	var vuln := _vulnerable(t)
	match state:
		"phase":
			_stop()
			core_open = false
			if t >= until:
				state = "chase"
				cd = t + 720.0
				world.ring_fx(position.x, position.y + 8.0, 0xbfeaff if p3 else 0x6fb8f0, 120, true)
				world.sparks(position.x, position.y + 4.0, 0xbfeaff if p3 else 0x6fb8f0, 18, 46)
			_play("phase")
		"chase":
			core_open = false
			if d > 105.0:
				_go(a, spd)
			elif d < 74.0:
				_go(a + PI, spd * 0.45)
			else:
				_go(a + PI * 0.5 * dir, spd * 0.35)
			if d < r + 12.0 and vuln:
				world.hurt_player(p, position, touch)
			if t > cd and p != null and not p.dead:
				atk = _bell_pick(d)
				aim = a
				state = "windup"
				var pace := 0.9 if p3 else (0.95 if p2 else 1.0)
				until = t + float(BELL_WIND.get(atk, 720.0)) * pace
				_stop()
				Sfx.play("warn")
				world.boss_cast(self, BELL_NAMES.get(atk, "DROWNED STRIKE"), "#dff6ff" if p3 else ("#9fe8ff" if p2 else "#8fd8ff"))
			_play("move")
		"windup":
			_stop()
			core_open = false
			if t < until - 170.0:
				aim = a
			if t >= until:
				_bell_execute(t, p)
			var wa := "slam" if atk in ["toll", "slam"] else ("fan" if atk == "ripple" else "rain")
			_play("prep_" + wa)
		"slam", "fan", "rain":
			_stop()
			core_open = atk in ["toll", "slam"]
			if t >= until:
				_bell_recover(t, atk)
			_play("slam" if atk in ["toll", "slam"] else ("fan" if atk == "ripple" else "rain"))
		"recover":
			_stop()
			if t >= until:
				core_open = false
				if hp <= 0.0:
					return
				state = "chase"
				cd = t + (650.0 if p3 else (800.0 if p2 else 1100.0))
			_play("rec")
		_:
			state = "chase"
	_advance(delta_ms, 1.0)

func _shoot() -> void:
	var sp := 200.0 if elm == "wind" else 150.0
	if type == "ash_wisp":
		# Stage 46: the wisp spits an ember bolt and leaves a delayed ember pool where Ayla stood.
		var tx := position.x
		var ty := position.y
		var p0 = world.player
		if p0 != null:
			tx = p0.position.x
			ty = p0.position.y
		world.spawn_shot(position.x, position.y, aim, sp, 1700.0, dmg, elm, {})
		world.schedule(320.0, func():
			if not is_instance_valid(self) or dying or world == null:
				return
			world.add_hazard({"t0": _now(), "x": clamp(tx, 26.0, world.area_w - 26.0), "y": clamp(ty, 26.0, world.area_h - 26.0), "tele": 620.0, "r": 26.0, "dmg": round(dmg * 0.6), "el": "fire", "life": 420.0, "kind": "ember"})
			world.popup(tx, ty - 22.0, "EMBER POOL", "#ffb36a", 11)
		)
		Sfx.elem(elm)
		return
	if type == "drowned_echo":
		# Stage 43: the echo bolt repeats where Ayla stood when the cast began.
		var tx := position.x
		var ty := position.y - 20.0
		if world.player != null:
			tx = world.player.position.x
			ty = world.player.position.y + 6.0
		world.popup(position.x, position.y - r - 14.0, "ECHO...", "#9fe8ff", 11)
		world.schedule(420.0, func():
			if not is_instance_valid(self) or dying or world == null:
				return
			var ang2 := atan2(ty - (position.y + 6.0), tx - position.x)
			world.spawn_shot(position.x, position.y, ang2, sp * 0.8, 2200.0, dmg, elm, {"slow": 1800.0})
			world.ring_fx(position.x, position.y, 0x9fe8ff, 20, false)
			Sfx.elem(elm)
		)
		return
	if type == "gloom_moth":
		# Stage 42 signature: Gloom Moth fires a small fan of pollen rings.
		for off in [-0.32, 0.0, 0.32]:
			world.spawn_shot(position.x, position.y, aim + float(off), sp * 0.9, 1700.0, dmg, elm, {})
		Sfx.elem(elm)
		return
	world.spawn_shot(position.x, position.y, aim, sp, 1800.0, dmg, elm, {})
	Sfx.elem(elm)

func _slam(t: float, radius: float, amount: float) -> void:
	world.ring_fx(position.x, position.y + 4, int(Data.el[elm]["col"]), int(radius), true)
	world.shake(120.0, 0.005)
	Sfx.play("hit")
	var p = world.player
	if p != null and position.distance_to(p.position) < radius + 8.0 and _vulnerable(t):
		world.hurt_player(p, position, amount)

# ================================================================== taking damage
func take_hit(a: float, raw_dmg: float, big: bool, el_hit: String, opts: Dictionary = {}) -> void:
	if dying:
		return
	var t := _now()
	var T: Dictionary = Data.types[type]
	if boss:
		if type == "gloomroot":
			if state == "burrow" or state == "emerge":
				if t > world.boss_msg_at:
					world.boss_msg_at = t + 380.0
					world.popup(position.x, position.y - 58, "BURROWED", "#bfa8d8", 11)
				return
			if state == "phase":
				# phase transition is invulnerable (Stage 17)
				if t > world.boss_msg_at:
					world.boss_msg_at = t + 500.0
					world.popup(position.x, position.y - 72, "IMMOVABLE", "#e0a0ff", 12)
				return
			var open := core_open
			var dmg_mul := (1.25 if el_hit == "wind" else 1.05) if open else 0.55
			_apply_hit_core(a, raw_dmg * dmg_mul, big, el_hit, opts, open, t, 0.3)
			if dying:
				return
			if open and state != "phase":
				stun = min(max(stun, t + (90.0 if el_hit == "wind" else 65.0)), t + 420.0)
				if t > world.core_msg_at:
					world.core_msg_at = t + 700.0
					world.popup(position.x, position.y - 86, "CORE STRUCK!" if el_hit == "wind" else "CORE HIT!", "#f0d0ff", 12)
				world.ring_fx(position.x, position.y + 12, 0xaef0c8 if el_hit == "wind" else 0xd28aff, 26, false)
			else:
				stun = 0.0
			return
		elif type == "drownedbell":
			if state == "phase":
				if t > world.boss_msg_at:
					world.boss_msg_at = t + 500.0
					world.popup(position.x, position.y - 96, "IMMOVABLE", "#ffd27a", 12)
				return
			# Stage 43: in phase 2 the Chorus jars shield the Bell until all three are silent.
			var chorus_live := 0
			for o2 in world.enemies:
				if is_instance_valid(o2) and o2 != self and o2.type == "bell_jar" and not o2.dying:
					chorus_live += 1
			if p2 and not p3 and chorus_live > 0:
				if t > world.boss_msg_at:
					world.boss_msg_at = t + 450.0
					world.popup(position.x, position.y - 96, "CHORUS ARMOR", "#bfeaff", 12)
				_apply_hit_core(a, raw_dmg * 0.2, big, el_hit, opts, false, t, 0.15)
				return
			if p2 and not p3 and chorus_live == 0:
				bell_armor_broken = true
			var bmul := 1.0
			if el_hit == "earth":
				bmul = 1.35
			elif el_hit == "fire":
				bmul = 0.5
			elif core_open or state == "recover":
				bmul = 1.15
			_apply_hit_core(a, raw_dmg * bmul, big, el_hit, opts, core_open, t, 0.2)
			return
		else:
			if state == "phase":
				if t > world.boss_msg_at:
					world.boss_msg_at = t + 500.0
					world.popup(position.x, position.y - 84, "IMMOVABLE", "#ffd27a", 12)
				return
			var open2 := core_open
			var quench := state == "quench"
			var mul := (1.35 if quench else 1.25) if el_hit == "water" else 1.1 if open2 else 1.0
			if open2:
				mul = (1.35 if quench else 1.25) if el_hit == "water" else 1.1
			_apply_hit_core(a, raw_dmg * mul, big, el_hit, opts, open2, t, 0.25)
			if dying:
				return
			stun = 0.0
			if state != "quench":
				if el_hit == "water":
					wd_quench = min(100.0, wd_quench + (22.0 if open2 else 16.0) + (4.0 if big else 0.0))
					wd_quench_hold = t + (2000.0 if _siphon_live() else 3200.0)
					if t > world.quench_msg_at and wd_quench < 100.0:
						world.quench_msg_at = t + 450.0
						world.popup(position.x + randf_range(-18.0, 18.0), position.y - 78, "QUENCH %d%%" % round(wd_quench), "#9fe8ff", 11)
					world.ring_fx(position.x, position.y + 8, 0x8fe0ff, 28, false)
				if open2:
					if t > world.core_msg_at:
						world.core_msg_at = t + 650.0
						world.popup(position.x, position.y - 96, "CORE FLOODED!" if el_hit == "water" else "CORE STRUCK!", "#fff0c0", 12)
					world.ring_fx(position.x, position.y + 8, 0x8fe0ff if el_hit == "water" else 0xffb347, 34, false)
			return
	# Stage 46: the Order siphon is warded except while the Warden is quenched.
	if type == "order_siphon":
		var wd0 = world.boss
		var can_break: bool = wd0 != null and is_instance_valid(wd0) and wd0.type == "ashenwarden" and not wd0.dying and wd0.state == "quench"
		if not can_break:
			if t > world.boss_msg_at:
				world.boss_msg_at = t + 450.0
				world.popup(position.x, position.y - 34.0, "WARDED - QUENCH THE WARDEN", "#c9a8ff", 11)
			return
		_apply_hit_core(a, raw_dmg * (1.6 if el_hit == "water" else 0.7), big, el_hit, opts, true, t, 0.4)
		if dying:
			_siphon_break()
		return
	# Stage 46: the Slag Warden's iron shield turns blows until Water cools it.
	if type == "slagwarden":
		if t < mb_vuln_until:
			if el_hit == "water":
				mb_vuln_until = t + 4200.0
			_apply_hit_core(a, raw_dmg * (1.35 if el_hit == "water" else 1.15), big, el_hit, opts, true, t, 0.5)
		elif el_hit == "water":
			mb_vuln_until = t + 4200.0
			_apply_hit_core(a, raw_dmg * 1.35, big, el_hit, opts, true, t, 0.5)
			if not dying:
				world.popup(position.x, position.y - r - 26.0, "SHIELD COOLED!", "#9fe8ff", 14)
				world.ring_fx(position.x, position.y + 8.0, 0x8fe0ff, 66, true)
				Sfx.play("react")
				world.toast("Water cools the iron shield. Strike now while the plates are brittle!")
		else:
			if t > world.boss_msg_at:
				world.boss_msg_at = t + 420.0
				world.popup(position.x, position.y - r - 22.0, "IRON SHIELD", "#c9c2b0", 11)
			_apply_hit_core(a, raw_dmg * 0.3, big, el_hit, opts, false, t, 0.3)
		return
	# Stage 46: the Cinder Alpha is exposed just after each pounce.
	if type == "cinder_alpha":
		var amul := 1.0
		if state == "recover":
			amul = 1.35
		elif el_hit == "water":
			amul = 1.15
		else:
			amul = 0.7
			if t > world.boss_msg_at:
				world.boss_msg_at = t + 500.0
				world.popup(position.x, position.y - r - 22.0, "NIMBLE", "#ffb36a", 11)
		_apply_hit_core(a, raw_dmg * amul, big, el_hit, opts, true, t, 0.45)
		return
	# Stage 43: the Tidebound Sentinel's shell only breaks to Earth; it then stays open for 3.6s.
	if type == "tidebound_sentinel":
		if t < mb_vuln_until:
			_apply_hit_core(a, raw_dmg * 1.15, big, el_hit, opts, true, t, 1.0)
		elif el_hit == "earth":
			mb_vuln_until = t + 3600.0
			_apply_hit_core(a, raw_dmg * 1.25, big, el_hit, opts, true, t, 0.6)
			world.popup(position.x, position.y - r - 24.0, "SHELL BROKEN!", "#c8f08a", 14)
			world.ring_fx(position.x, position.y + 8.0, 0x9fe8ff, 64, true)
			Sfx.play("react")
		else:
			if t > world.boss_msg_at:
				world.boss_msg_at = t + 420.0
				world.popup(position.x, position.y - r - 22.0, "SHELL ARMOR", "#9fb8c8", 11)
			_apply_hit_core(a, raw_dmg * 0.35, big, el_hit, opts, false, t, 0.35)
		return
	_apply_hit_core(a, raw_dmg, big, el_hit, opts, true, t, 1.0)

func _apply_hit_core(a: float, raw_dmg: float, big: bool, el_hit: String, opts: Dictionary, full: bool, t: float, kb_boss_mul: float) -> void:
	var T: Dictionary = Data.types[type]
	var p = world.player
	var dmg := raw_dmg * float(p.stat.get("mul", 1.0)) if p != null else raw_dmg
	var weak: bool = Data.beats.get(el_hit, "") == elm
	var resist: bool = el_hit == elm
	var soft: bool = Data.beats.get(elm, "") == el_hit
	var C := int(Data.el[el_hit]["col"])
	if weak:
		dmg *= float(T.get("weakMult", 1.75))
	elif resist:
		dmg *= Data.resist_mult
	elif str(T.get("resistEl", "")) == el_hit:
		dmg *= 0.5
	elif soft:
		dmg *= 0.75
	else:
		dmg *= float(T.get("armor", 1.0))
	dmg = max(1.0, round(dmg))
	# chained elements react with the status left by the previous hit (reference Aetherflow)
	var reaction := ""
	if not resist:
		if el_hit == "water" and t < burn_until:
			reaction = "VAPORIZE"
			dmg = round(dmg * 1.35)
			burn_until = 0.0
		elif el_hit == "earth" and t < slow_until:
			reaction = "MIRED"
			slow_until = 0.0
		elif el_hit == "wind" and t < burn_until:
			reaction = "WILDFIRE"
	# Stage 27: finish the hit feedback (numbers, sparks, impact burst) before the
	# kill resolves, like the reference; a killing blow still shows its feedback.
	hp -= dmg
	var big_or_weak := big or weak
	var kb := float(opts.get("kb", 320.0 if big else 220.0)) * (1.25 if weak else (0.6 if resist else 1.0)) * float(T.get("kbMul", 1.0)) * (0.6 if elm == "earth" else 1.0)
	if boss:
		kb *= kb_boss_mul
	if not boss or state != "phase":
		stun = max(stun, t + max(80.0, (350.0 if big else 220.0) + (200.0 if el_hit == "earth" else 0.0) + (150.0 if weak else 0.0) - (100.0 if resist else 0.0)))
	if reaction == "MIRED":
		stun = max(stun, t + 900.0) # roots bind the target in place
	velocity = Vector2(cos(a), sin(a)) * kb
	hurt_flash_until = t + 90.0
	hurt_flash_col = Data.color_of(C) * 1.8 if weak else Color(1.8, 1.8, 1.8)
	if el_hit == "fire" and not resist:
		burn_until = t + 1500.0
		burn_tick = min(burn_tick, t + 500.0) if burn_until > t else t + 500.0
		if burn_tick <= t:
			burn_tick = t + 500.0
	if el_hit == "water" and not resist:
		slow_until = t + float(opts.get("slow", 2500.0 if weak else 1500.0))
	if reaction == "VAPORIZE":
		world.popup(position.x, position.y - 54.0, "VAPORIZE!", "#bfeaff", 14)
		world.ring_fx(position.x, position.y, 0x9fe8ff, 38, true)
		world.sparks(position.x, position.y, 0xdff8ff, 10, 34.0)
		Sfx.play("react")
	elif reaction == "MIRED":
		world.popup(position.x, position.y - 54.0, "MIRED!", "#a8e06a", 14)
		world.ring_fx(position.x, position.y, 0x8fdc5c, 34, false)
		world.sparks(position.x, position.y, 0x8fdc5c, 8, 26.0)
		Sfx.play("react")
	elif reaction == "WILDFIRE":
		world.popup(position.x, position.y - 54.0, "WILDFIRE!", "#ffb35a", 14)
		world.ring_fx(position.x, position.y, 0xff8a3a, 36, true)
		for o2: Node in world.enemies:
			if is_instance_valid(o2) and o2 != self and not o2.dying and position.distance_to(o2.position) < 95.0:
				o2.burn_until = t + 1800.0
				o2.burn_tick = t + 500.0
		Sfx.play("react")
	world.sparks(position.x, position.y, C, (10 if big else 6) + (8 if weak else 0), 40.0 if weak else 30.0)
	world.elem_impact(position.x, position.y, el_hit, 1.4 if big_or_weak else 1.0, a)
	world.popup(position.x, position.y - 14, str(int(dmg)) + ("!" if big_or_weak else ""), "#ffffff" if weak else "#ffe27a", 18 if big_or_weak else 14)
	if weak:
		world.popup(position.x, position.y - 34, "WEAK!", Data.el[el_hit]["css"], 13)
		world.ring_fx(position.x, position.y, C, 34, false)
	elif resist or soft:
		world.popup(position.x, position.y - 34, "RESIST", "#aaaaaa", 11 if resist else 9)
	elif float(T.get("armor", 1.0)) < 1.0:
		world.popup(position.x, position.y - 34, "ARMORED", "#aaaaaa", 9)
	Sfx.play("hit")
	if weak or big:
		world.shake(100.0, 0.004)
	if not boss and (state == "windup" or state == "lunge") and type != "brute":
		state = "chase"
		cd = t + 700.0
	if hp <= 0.0:
		_die()

func _apply_damage(dmg: float, _t: float) -> void:
	hp -= dmg
	if hp <= 0.0:
		_die()

func _die() -> void:
	if dying:
		return
	dying = true
	hp = 0.0
	state = "def"
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	_set_def_anim()
	var frs: Dictionary = Data.enemy_counts(type)
	var rate: Dictionary = Data.enemy_rates(type)
	var frames_n := 3.0
	if boss:
		var f: Dictionary = Data.boss_counts(type)
		frames_n = float(f.get("def", 6))
		rate = Data.boss_rates(type)
	else:
		frames_n = float(frs.get("def", 3))
	die_at = _now() + max(60.0, frames_n / max(0.1, float(rate.get("def", 8.0))) * 1000.0 - 160.0)
	world.on_enemy_killed(self)

func _set_def_anim() -> void:
	anim_kind = "def"
	anim_frame = 0
	anim_t = 0.0
	var rate := 8.0
	if boss:
		rate = float(Data.boss_rates(type).get("def", 6.0))
	else:
		rate = float(Data.enemy_rates(type).get("def", 8.0))
	anim_ms = 1000.0 / max(0.1, rate)
	_apply_frame()

# ================================================================== GLOOMROOT
func _gloom_step(delta_ms: float, t: float) -> void:
	var T: Dictionary = Data.types[type]
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var p = world.player
	var hp_r := hp / max_hp
	if not (state in ["phase", "burrow", "emerge"]):
		if not p2 and hp_r <= 0.64:
			_gloom_phase(t, 2)
		elif p2 and not p3 and hp_r <= 0.32:
			_gloom_phase(t, 3)
	spd = float(T["spd"]) * (1.25 if p2 else 1.0) * (1.28 if p3 else 1.0)
	var vuln := _vulnerable(t)
	match state:
		"idle":
			core_open = false
			_stop()
			if p != null and not p.dead and d < float(T["detect"]):
				state = "chase"
				cd = t + 900.0
				world.toast("The Gloomroot awakens. Wind cuts rot! Strike its core when it opens.")
				world.ring_fx(position.x, position.y, 0x9b59d0, 120, true)
				Sfx.play("warn")
			_play("idle")
		"phase":
			_stop()
			core_open = true
			if t >= until:
				core_open = false
				state = "chase"
				cd = t + 720.0
				gl_pat_done = 0
				var c := 0xff7ae0 if p3 else 0xd28aff
				world.ring_fx(position.x, position.y, c, 110, true)
				world.sparks(position.x, position.y, c, 18, 46)
			_play("phase")
		"chase":
			core_open = false
			if d > 340.0 and t > gl_next_burrow:
				gl_next_burrow = t + 5200.0
				_gloom_burrow(t)
			else:
				if d > 100.0:
					_go(a, spd)
				elif d < 64.0:
					_go(a + PI, spd * 0.5)
				else:
					_go(a + PI * 0.5 * dir, spd * 0.45)
				if d < r + 8.0 and vuln:
					world.hurt_player(p, position, touch)
				if t > cd and p != null and not p.dead:
					atk = _gloom_pick(d)
					aim = a
					state = "windup"
					until = t + float(GL_WIND.get(atk, 680.0))
					gl_sweep_hit = false
					_stop()
					Sfx.play("warn")
					world.boss_cast(self, GL_NAMES.get(atk, "ROOT STRIKE"), "#ff8ae6" if p3 else "#d98cff")
			_play("move")
		"windup":
			_stop()
			core_open = false
			if t < until - 200.0:
				aim = a
			if t >= until:
				_gloom_execute(t)
			_play("prep_" + str(atk))
		"sweep":
			_stop()
			var k: float = clamp((t - gl_atk_at) / 380.0, 0.0, 1.0)
			if not gl_sweep_hit and k >= 0.22 and k <= 0.78 and p != null and not p.dead:
				var oy := position.y + 8.0
				var dv: Vector2 = p.position - Vector2(position.x, oy)
				var pd := dv.length()
				var R := 148.0 if p3 else (138.0 if p2 else 128.0)
				var half := 1.42 if p3 else (1.32 if p2 else 1.2)
				var diff: float = abs(wrapf(dv.angle() - aim, -PI, PI))
				if pd < R + 8.0 and diff < half and vuln:
					gl_sweep_hit = true
					world.hurt_player(p, position, round(dmg * 0.85))
			if t >= until:
				if p2 and p != null:
					var R2 := 108.0 if p3 else 100.0
					var half2 := 1.3 if p3 else 1.12
					var n := 5 if p3 else 3
					for i in n:
						var ang: float = aim + (i - (n - 1) * 0.5) * (half2 * 1.5 / max(1.0, n - 1.0))
						var pt := _tele(ang, R2)
						world.add_hazard({"t0": t + 60.0 + i * 55.0, "x": pt.x, "y": pt.y, "tele": 430.0, "r": 25.0, "dmg": round(dmg * 0.4), "el": "earth", "life": 380.0, "kind": "root"})
				_gloom_recover(t, "sweep")
			_play("sweep")
		"slam", "fan", "erupt", "bloom":
			_stop()
			if t >= until:
				_gloom_recover(t, atk)
			_play(atk)
		"recover":
			_stop()
			core_open = true
			if t >= until:
				core_open = false
				if hp <= 0.0:
					return
				if gl_pat_done >= (2 if p3 else 3):
					gl_pat_done = 0
					gl_next_burrow = t + 4500.0
					_gloom_burrow(t)
				else:
					state = "chase"
					cd = t + (760.0 if p3 else (980.0 if p2 else 1350.0))
			_play("rec")
		"burrow":
			_stop()
			core_open = false
			if t >= until:
				position = burrow_to
				_stop()
				var em := 620.0 if p3 else 760.0
				state = "emerge"
				until = t + em
				world.add_hazard({"t0": t, "x": position.x, "y": position.y + 8.0, "tele": em - 90.0, "dmgDur": 200.0, "life": 300.0, "r": 56.0, "dmg": round(dmg * 0.5), "el": "earth", "kind": "emerge"})
				world.sparks(position.x, position.y + 26, 0x9b7a52, 8, 30.0)
				Sfx.play("cast")
			_play("burrow")
		"emerge":
			_stop()
			core_open = false
			if t >= until:
				_stop()
				state = "recover"
				until = t + (720.0 if p3 else 900.0)
				core_open = true
				cd = until + (760.0 if p3 else (980.0 if p2 else 1300.0))
				gl_pat_done = 0
				world.ring_fx(position.x, position.y, 0xd28aff, 72, false)
				world.popup(position.x, position.y - 66, "CORE EXPOSED!", "#e6a8ff", 14)
				Sfx.play("react")
			_play("emerge")
		_:
			state = "chase"
	_advance(delta_ms, 1.0 if state != "move" else clamp(velocity.length() / max(1.0, spd), 0.6, 1.4))

func _gloom_pick(d: float) -> String:
	var list: Array
	if p3:
		list = ["sweep", "slam", "bloom", "erupt"] if d < 125.0 else (["erupt", "bloom", "fan", "sweep"] if d < 250.0 else ["bloom", "erupt", "fan"])
	elif p2:
		list = ["sweep", "slam", "fan", "erupt"] if d < 125.0 else ["erupt", "fan", "erupt", "sweep"]
	else:
		list = ["sweep", "slam", "sweep", "erupt"] if d < 120.0 else ["erupt", "fan", "erupt"]
	var n := str(list[gl_pix % list.size()])
	gl_pix += 1
	if n == gl_last_pat:
		n = str(list[gl_pix % list.size()])
		gl_pix += 1
	gl_last_pat = n
	return n

func _gloom_phase(t: float, n: int) -> void:
	state = "phase"
	until = t + 1100.0
	atk = ""
	core_open = true
	gl_pat_done = 0
	gl_sweep_hit = true
	_stop()
	if n == 2 and not p2:
		p2 = true
	elif n == 3 and not p3:
		p3 = true
	var fx_col := 0xff7ae0 if n == 3 else 0xd28aff
	world.ring_fx(position.x, position.y, fx_col, 150, true)
	world.ring_fx(position.x, position.y, 0xf0d0ff, 92, false)
	world.shake(380.0, 0.01)
	world.flash(Color(0.6, 0.3, 0.86), 0.25)
	world.popup(position.x, position.y - 72, "HEART OF ROT!" if n == 3 else "THE GROVE ROTS!", "#ff9ae8" if n == 3 else "#e0a0ff", 18)
	world.sparks(position.x, position.y, fx_col, 26, 54)
	Sfx.play("surge")
	world.toast("Phase 3: the Heart of Rot! New root bloom attacks. Strike the core when it opens." if n == 3 else "Phase 2: the roots turn aggressive. Strike the core when it opens after each attack.")
	world.clear_hazards("earth")
	var cnt := 8 if n == 3 else 6
	var rr := 128.0 if n == 3 else 100.0
	for i in cnt:
		var ang := i * TAU_F / cnt + (0.25 if n == 3 else 0.0)
		world.add_hazard({"t0": t + 720.0 + i * 30.0, "x": position.x + cos(ang) * rr, "y": position.y + 8.0 + sin(ang) * rr, "tele": 600.0, "r": 32.0, "dmg": round(dmg * 0.5), "el": "earth", "life": 520.0, "kind": "root"})

func _gloom_execute(t: float) -> void:
	gl_atk_at = t
	core_open = false
	gl_sweep_hit = false
	var p = world.player
	match atk:
		"sweep":
			state = "sweep"
			until = t + 380.0
			_stop()
			Sfx.elem("earth")
			world.shake(90.0, 0.003)
			world.sparks(position.x + cos(aim) * 34.0, position.y + 8.0 + sin(aim) * 34.0, 0xd28aff, 7, 28)
		"slam":
			state = "slam"
			until = t + 360.0
			_stop()
			var R := 88.0
			world.ring_fx(position.x, position.y + 8, int(Data.el["earth"]["col"]), int(R), true)
			world.shake(160.0 if p2 else 130.0, 0.006)
			Sfx.play("hit")
			if p != null and Vector2(position.x, position.y + 8.0).distance_to(p.position) < R + 6.0 and _vulnerable(t):
				world.hurt_player(p, position, dmg)
			var waves := 3 if p3 else (2 if p2 else 1)
			for k in range(1, waves + 1):
				for j in range(-1, 2):
					var ang := aim + j * (0.5 if p3 else (0.46 if p2 else 0.4))
					var dist := 56.0 + k * 52.0
					var pt := _tele_fixed(position.x, position.y + 8.0, ang, dist)
					world.add_hazard({"t0": t + 160.0 + k * 310.0, "x": pt.x, "y": pt.y, "tele": 520.0 + k * 150.0, "r": 28.0 if p3 else 31.0, "dmg": round(dmg * 0.46), "el": "earth", "life": 470.0, "kind": "root"})
			world.sparks(position.x, position.y + 18, 0xc8a15a, 12, 40)
		"fan":
			state = "fan"
			until = t + 300.0
			_stop()
			var n := 9 if p3 else (7 if p2 else 5)
			var spread := 1.25 if p3 else (1.05 if p2 else 0.85)
			var sp := 148.0 if p3 else (138.0 if p2 else 128.0)
			var sdmg: float = round(dmg * (0.5 if p3 else (0.48 if p2 else 0.46)))
			var ox := position.x + cos(aim) * 18.0
			var oy := position.y + 6.0 + sin(aim) * 14.0
			for i in n:
				var ang2: float = aim + (i - (n - 1) * 0.5) * (spread / max(1, n - 1))
				world.spawn_shot(ox, oy, ang2, sp, 2400.0, sdmg, "earth", {"boss": 1})
			world.sparks(ox, oy, 0xd98cff, 10, 34)
			Sfx.elem("earth")
		"erupt":
			state = "erupt"
			until = t + 380.0
			_stop()
			var ds := 0.6 if p3 else 0.58
			if p != null:
				world.add_hazard({"t0": t, "x": p.position.x, "y": p.position.y, "tele": 660.0, "r": 38.0, "dmg": round(dmg * ds), "el": "earth", "life": 560.0, "kind": "root"})
			var off := gl_pix * 0.37
			for i in 6:
				var ang3 := i * TAU_F / 6.0 + off
				world.add_hazard({"t0": t + 120.0 + i * 60.0, "x": position.x + cos(ang3) * 96.0, "y": position.y + 8.0 + sin(ang3) * 96.0, "tele": 680.0, "r": 30.0, "dmg": round(dmg * ds * 0.85), "el": "earth", "life": 520.0, "kind": "root"})
			if p2 and p != null:
				var qs := [[-64.0, -20.0], [64.0, 20.0], [0.0, 60.0]]
				for i in qs.size():
					world.add_hazard({"t0": t + 400.0 + i * 100.0, "x": p.position.x + qs[i][0], "y": p.position.y + qs[i][1], "tele": 660.0, "r": 32.0, "dmg": round(dmg * ds * 0.85), "el": "earth", "life": 520.0, "kind": "root"})
			if p3:
				for i in 8:
					var ang4 := i * TAU_F / 8.0 + off + 0.4
					world.add_hazard({"t0": t + 600.0 + i * 35.0, "x": position.x + cos(ang4) * 160.0, "y": position.y + 8.0 + sin(ang4) * 160.0, "tele": 680.0, "r": 32.0, "dmg": round(dmg * ds * 0.8), "el": "earth", "life": 520.0, "kind": "root"})
			world.sparks(position.x, position.y, int(Data.el["earth"]["col"]), 18, 46)
			world.sparks(position.x, position.y, 0xd28aff, 8, 32)
			world.shake(160.0, 0.0045)
		_:
			state = "bloom"
			until = t + 460.0
			_stop()
			if p != null:
				world.add_hazard({"t0": t + 100.0, "x": p.position.x, "y": p.position.y, "tele": 660.0, "r": 38.0, "dmg": round(dmg * 0.58), "el": "earth", "life": 560.0, "kind": "root"})
			var radii := [72.0, 124.0, 176.0]
			for ring in radii.size():
				for i in 6:
					var ang5 := i * TAU_F / 6.0 + ring * 0.55 + 0.2
					world.add_hazard({"t0": t + ring * 300.0 + i * 42.0, "x": position.x + cos(ang5) * radii[ring], "y": position.y + 8.0 + sin(ang5) * radii[ring], "tele": 640.0, "r": 30.0, "dmg": round(dmg * 0.5), "el": "earth", "life": 480.0, "kind": "root"})
			world.ring_fx(position.x, position.y, 0xff8ae8, 120, false)
			world.ring_fx(position.x, position.y, 0xd28aff, 190, false)
			world.sparks(position.x, position.y, 0xff9af2, 22, 54)
			world.shake(220.0, 0.006)

func _tele_fixed(ox: float, oy: float, ang: float, dist: float) -> Vector2:
	return Vector2(clamp(ox + cos(ang) * dist, 26.0, world.area_w - 26.0), clamp(oy + sin(ang) * dist, 26.0, world.area_h - 26.0))

func _gloom_recover(t: float, which: String) -> void:
	state = "recover"
	core_open = true
	gl_sweep_hit = true
	var dur := 0.0
	if p3:
		dur = 700.0 if which == "bloom" else (680.0 if which == "slam" else 660.0)
	elif p2:
		dur = 820.0 if which == "slam" else 800.0
	else:
		dur = 980.0 if which == "slam" else (1000.0 if which == "erupt" else 900.0)
	until = t + dur
	cd = until + (760.0 if p3 else (980.0 if p2 else 1350.0))
	gl_pat_done += 1
	world.popup(position.x, position.y - 68, "CORE EXPOSED!", "#e6a8ff", 13)
	world.ring_fx(position.x, position.y, 0xd28aff, 46, false)
	Sfx.play("react")

func _gloom_burrow(t: float) -> void:
	state = "burrow"
	until = t + 700.0
	_stop()
	# emerge point: 140-175 px from the player, not on a tree
	var p = world.player
	var base := randf() * TAU_F
	var chosen := Vector2(clamp(position.x + 150.0, 110.0, world.area_w - 110.0), clamp(position.y, 150.0, world.area_h - 100.0))
	if p != null:
		for k in 16:
			var ang := base + k * 1.9
			var dist := 140.0 + randf() * 35.0
			var x: float = clamp(p.position.x + cos(ang) * dist, 110.0, world.area_w - 110.0)
			var y: float = clamp(p.position.y + sin(ang) * dist * 0.85, 150.0, world.area_h - 100.0)
			if Vector2(x, y).distance_to(p.position) < 115.0:
				continue
			var blocked := false
			for tr in world.tree_points:
				if Vector2(x, y).distance_to(tr) < 58.0:
					blocked = true
					break
			if not blocked:
				chosen = Vector2(x, y)
				break
	burrow_to = chosen
	world.sparks(position.x, position.y + 26, 0x9b7a52, 7, 28.0)
	Sfx.play("cast")

# ================================================================== ASHEN WARDEN
func _warden_step(delta_ms: float, t: float) -> void:
	var T: Dictionary = Data.types[type]
	var p = world.player
	var pr := _dist_to_player()
	var d: float = pr[0]
	var a: float = pr[1]
	var dt: float = clamp(delta_ms, 0.0, 50.0)
	wd_last_time = t
	if state != "quench" and wd_quench > 0.0 and t > wd_quench_hold:
		wd_quench = max(0.0, wd_quench - 0.0024 * dt * 3.0)
	# Stage 46: while the Emberheart Siphon lives, the Warden drinks it and heals.
	if _siphon_live() and hp > 0.0 and hp < max_hp and not (state in ["phase", "quench"]):
		hp = min(max_hp, hp + 0.006 * dt)
	var hp_r := hp / max_hp
	if not (state in ["phase", "quench"]):
		if not p2 and hp_r <= 0.66:
			_warden_phase(t, 2)
			return
		if p2 and not p3 and hp_r <= 0.33:
			_warden_phase(t, 3)
			return
	if wd_quench >= 100.0 and not (state in ["phase", "quench", "cataclysm"]):
		_warden_quench(t)
		return
	if p2 and not (state in ["phase", "quench", "idle"]) and t > wd_vent_at:
		wd_vent_at = t + (5000.0 if p3 else 6500.0)
		var vents: Array = WD_VENTS.duplicate()
		if p != null:
			vents.sort_custom(func(v1, v2): return Vector2(v1[0], v1[1]).distance_to(p.position) < Vector2(v2[0], v2[1]).distance_to(p.position))
		var count := 2 if p3 else 1
		for i in count:
			var v: Array = vents[i % vents.size()]
			world.add_hazard({"t0": t + 80.0, "x": v[0], "y": v[1], "tele": 980.0, "r": 42.0, "dmg": round(dmg * 0.4), "el": "fire", "life": 520.0, "kind": "vent", "wd": "vent"})
	spd = float(T["spd"]) * (1.22 if p2 else 1.0) * (1.25 if p3 else 1.0)
	var vuln := _vulnerable(t)
	match state:
		"idle":
			core_open = false
			_stop()
			if p != null and not p.dead and d < float(T["detect"]):
				state = "chase"
				cd = t + 900.0
				wd_vent_at = t + 6000.0
				world.toast("The Ashen Warden awakens. Water cools its flame - fill the Quench gauge to overheat it.")
				world.ring_fx(position.x, position.y + 8, 0xff7a2a, 150, true)
				Sfx.play("warn")
			_play("idle")
		"phase":
			_stop()
			core_open = false
			if t >= until:
				state = "chase"
				cd = t + 700.0
				wd_vent_at = t + 3600.0
				wd_cat_countdown = 0
				var c := 0xffd27a if p3 else 0xff8a3a
				world.ring_fx(position.x, position.y + 8, c, 120, true)
				world.sparks(position.x, position.y + 4, c, 18, 46)
			_play("phase")
		"quench":
			_stop()
			core_open = true
			if t >= until:
				core_open = false
				wd_exposed = false
				wd_quench = 0.0
				wd_quench_hold = 0.0
				if hp <= 0.0:
					return
				state = "chase"
				cd = t + 900.0
				wd_vent_at = max(wd_vent_at, t + 2800.0)
				world.ring_fx(position.x, position.y + 8, 0xffb347, 80, false)
			_play("stagger")
		"chase":
			core_open = false
			wd_exposed = false
			if d > 95.0:
				_go(a, spd)
			elif d < 68.0:
				_go(a + PI, spd * 0.45)
			else:
				_go(a + PI * 0.5 * dir, spd * 0.35)
			if d < r + 12.0 and vuln:
				world.hurt_player(p, position, touch)
			if t > cd and p != null and not p.dead:
				atk = _warden_pick(d)
				aim = a
				state = "windup"
				var pace := 0.92 if p3 else (0.96 if p2 else 1.0)
				until = t + float(WD_WIND.get(atk, 760.0)) * pace
				wd_rush_hit = false
				_stop()
				Sfx.play("warn")
				world.boss_cast(self, WD_NAMES.get(atk, "ASHEN STRIKE"), "#ffe0a0" if p3 else ("#ff9a4a" if p2 else "#ffb36a"))
			_play("move")
		"windup":
			_stop()
			core_open = false
			if t < until - 170.0:
				aim = a
			if t >= until:
				_warden_execute(t, p)
			_play("prep_" + str(atk))
		"slam", "fan", "rain":
			_stop()
			if t >= until:
				_warden_recover(t, atk)
			_play(atk)
		"rush":
			var sp := 450.0 if p3 else (410.0 if p2 else 370.0)
			velocity = Vector2(cos(wd_dash_aim), sin(wd_dash_aim)) * sp
			if t > wd_trail_at and p2:
				wd_trail_at = t + 90.0
				var tx := position.x - cos(wd_dash_aim) * 34.0
				var ty := position.y + 8.0 - sin(wd_dash_aim) * 34.0
				world.add_hazard({"t0": t, "x": tx, "y": ty, "tele": 0.0, "dmgDur": 160.0, "r": 26.0, "dmg": round(dmg * 0.34), "el": "fire", "life": 780.0 if p3 else 620.0, "kind": "trail", "wd": "trail"})
			if not wd_rush_hit and p != null and d < r + 22.0 and vuln:
				wd_rush_hit = true
				world.hurt_player(p, position, round(dmg * 0.95))
			if t > wd_dust_at:
				wd_dust_at = t + 80.0
				world.sparks(position.x - cos(wd_dash_aim) * 20.0, position.y + 18.0, 0xff8a2a, 3, 26.0)
			if t >= until:
				_stop()
				_warden_recover(t, "rush")
			_play("rush")
		"cataclysm":
			_stop()
			if t >= until:
				_warden_recover(t, "cataclysm")
			_play("cataclysm")
		"recover":
			_stop()
			if t >= until:
				core_open = false
				wd_exposed = false
				if hp <= 0.0:
					return
				state = "chase"
				cd = t + (700.0 if p3 else (900.0 if p2 else 1250.0))
			_play("rec")
		_:
			state = "chase"
	_advance(delta_ms, 1.0)

func _warden_pick(d: float) -> String:
	var list: Array
	if p3:
		if wd_cat_countdown <= 0:
			wd_cat_countdown = 3
			wd_last_atk = "cataclysm"
			return "cataclysm"
		wd_cat_countdown -= 1
		list = ["slam", "fan", "rush", "rain", "slam", "fan"] if d < 130.0 else (["fan", "rush", "rain", "slam", "fan", "rush"] if d < 240.0 else ["rush", "rain", "fan", "slam", "rush", "fan"])
	elif p2:
		list = ["slam", "fan", "rush", "rain", "slam", "fan"] if d < 130.0 else (["fan", "slam", "rush", "rain", "fan", "slam"] if d < 240.0 else ["rush", "rain", "fan", "slam", "rush", "fan"])
	else:
		list = ["slam", "fan", "rain", "rush", "slam", "fan"] if d < 130.0 else (["fan", "rain", "slam", "rush", "fan", "rain"] if d < 230.0 else ["rush", "rain", "fan", "slam", "rush", "rain"])
	var n := str(list[wd_pix % list.size()])
	wd_pix += 1
	if n == wd_last_atk:
		n = str(list[wd_pix % list.size()])
		wd_pix += 1
	wd_last_atk = n
	return n

func _warden_phase(t: float, n: int) -> void:
	state = "phase"
	until = t + (1700.0 if n == 3 else 1400.0)
	atk = ""
	core_open = false
	wd_quench = 0.0
	wd_cat_countdown = 0
	_stop()
	if n == 2 and not p2:
		p2 = true
	elif n == 3 and not p3:
		p3 = true
	# Stage 46: in the Cinder Caverns arena the Warden grows an Emberheart Siphon at phase 2.
	if n == 2 and world.area_id == "caves" and not wd_siphon_spawned:
		wd_siphon_spawned = true
		wd_siphon_broken = false
		wd_siphon = world.spawn_enemy("fire", "order_siphon", 860.0, 560.0, 0, false)
		if wd_siphon != null:
			world.popup(860.0, 560.0 - 40.0, "EMBERHEART SIPHON", "#c9a8ff", 14)
			world.toast("An Order siphon rises beside the arena. It feeds on the Warden's heart: quench the Warden, then break it!")
	world.clear_hazards("wd")
	var fx_col := 0xffd27a if n == 3 else 0xff8a3a
	world.ring_fx(position.x, position.y + 8, fx_col, 170.0 + n * 20.0, true)
	world.ring_fx(position.x, position.y + 8, 0xfff0c0, 104, false)
	world.shake(520.0 if n == 3 else 360.0, 0.014 if n == 3 else 0.009)
	world.flash(Color(1.0, 0.75, 0.35) if n == 3 else Color(0.85, 0.45, 0.15), 0.3)
	world.popup(position.x, position.y - 100, "MOLTEN ASCENDANT!" if n == 3 else "FORGE STOKED!", "#ffe0a0" if n == 3 else "#ffb36a", 19)
	world.sparks(position.x, position.y + 4, fx_col, 30, 62)
	world.sparks(position.x, position.y + 4, 0xfff0c0, 18, 44)
	Sfx.play("surge")
	world.toast("Phase 3: the Warden becomes Molten Ascendant. Water still quenches its core." if n == 3 else "Phase 2: the forge is stoked. Watch the vents and the Warden's combos.")
	var cnt := 12 if n == 3 else 8
	var rr := 150.0 if n == 3 else 120.0
	for i in cnt:
		var ang := i * TAU_F / cnt + (0.2 if n == 3 else 0.0)
		_warden_haz(t + (1250.0 if n == 3 else 1000.0), position.x + cos(ang) * rr, position.y + 8.0 + sin(ang) * rr, {"tele": 720.0, "r": 32.0, "dmg": round(dmg * 0.45), "life": 520.0, "wd": "ring"})

func _warden_quench(t: float) -> void:
	_stop()
	state = "quench"
	until = t + (3600.0 if p3 else (3900.0 if p2 else 4200.0))
	atk = ""
	core_open = true
	wd_quench = 100.0
	wd_exposed = true
	world.ring_fx(position.x, position.y + 8, 0x8fe0ff, 150, true)
	world.ring_fx(position.x, position.y + 8, 0xffffff, 100, false)
	world.shake(260.0, 0.007)
	world.flash(Color(0.47, 0.75, 1.0), 0.25)
	world.popup(position.x, position.y - 100, "QUENCHED!", "#9fe8ff", 19)
	world.popup(position.x, position.y - 74, "CORE EXPOSED", "#ffffff", 13)
	world.toast("Quenched! The Warden overheats and its core is exposed. Strike now!")
	world.sparks(position.x, position.y + 2, 0x9fe8ff, 24, 52)
	world.sparks(position.x, position.y + 2, 0xffffff, 14, 38)
	Sfx.play("react")
	Sfx.play("surge")

func _warden_haz(t0: float, x: float, y: float, extra: Dictionary) -> void:
	var h := {"t0": t0, "x": clamp(x, 26.0, world.area_w - 26.0), "y": clamp(y, 26.0, world.area_h - 26.0), "tele": 700.0, "life": 520.0, "r": 34.0, "dmg": round(dmg * 0.42), "el": "fire", "kind": "wd", "wd": "slam"}
	for k in extra.keys():
		h[k] = extra[k]
	world.add_hazard(h)

func _warden_execute(t: float, p) -> void:
	core_open = false
	match atk:
		"slam":
			state = "slam"
			until = t + 360.0
			_stop()
			var ix := position.x + cos(aim) * 38.0
			var iy := position.y + 10.0 + sin(aim) * 38.0
			var R := 98.0
			world.ring_fx(ix, iy, 0xff7a2a, int(R), true)
			world.ring_fx(ix, iy, 0xfff0c0, int(R * 0.55), false)
			world.shake(220.0 if p3 else 170.0, 0.009 if p3 else 0.007)
			Sfx.play("hit")
			if p != null and Vector2(ix, iy).distance_to(p.position) < R + 6.0 and _vulnerable(t):
				world.hurt_player(p, position, round(dmg * 0.9))
			world.sparks(ix, iy, 0xffb347, 12, 40)
			var rows: Array = [90.0, 150.0, 210.0, 270.0] if p3 else ([95.0, 165.0, 235.0] if p2 else [95.0, 165.0])
			for k in rows.size():
				for j in range(-1, 2):
					var ang := aim + j * (0.42 if p3 else 0.38)
					_warden_haz(t + 160.0 + k * 230.0 + j * 20.0, ix + cos(ang) * rows[k], iy + sin(ang) * rows[k], {"tele": 520.0 + k * 80.0, "r": 32.0, "dmg": round(dmg * 0.42), "life": 760.0 if p2 else 520.0, "wd": "slam"})
		"fan":
			state = "fan"
			until = t + 360.0
			_stop()
			var n := 9 if p3 else (7 if p2 else 5)
			var spread := 1.25 if p3 else (1.05 if p2 else 0.85)
			var sdmg: float = round(dmg * 0.45)
			var ox := position.x + cos(aim) * 30.0
			var oy := position.y + 6.0 + sin(aim) * 30.0
			for i in n:
				var ang2: float = aim + (i - (n - 1) * 0.5) * (spread / max(1, n - 1))
				world.spawn_shot(ox, oy, ang2, 168.0, 2200.0, sdmg, "fire", {"boss": 1})
			world.sparks(ox, oy, 0xff8a3a, 10, 34)
			Sfx.elem("fire")
		"rain":
			state = "rain"
			until = t + 520.0
			_stop()
			var n2 := 16 if p3 else (13 if p2 else 10)
			for i in n2:
				var px := 0.0
				var py := 0.0
				if p != null and i < n2 - 3:
					px = p.position.x + randf_range(-120.0, 120.0)
					py = p.position.y + randf_range(-90.0, 90.0)
				else:
					px = position.x + randf_range(-230.0, 230.0)
					py = position.y + randf_range(-160.0, 160.0)
				_warden_haz(t + 140.0 + i * 55.0, px, py, {"tele": 820.0, "r": 34.0, "dmg": round(dmg * 0.42), "life": 520.0, "wd": "rain"})
			world.shake(140.0, 0.004)
			Sfx.play("cast")
		"rush":
			state = "rush"
			until = t + 620.0
			wd_dash_aim = aim
			wd_rush_hit = false
			wd_trail_at = t
			wd_dust_at = t
			var sp := 450.0 if p3 else (410.0 if p2 else 370.0)
			velocity = Vector2(cos(aim), sin(aim)) * sp
			world.shake(130.0, 0.005)
			Sfx.elem("fire")
			world.popup(position.x, position.y - 100, "FURNACE RUSH", "#ffb36a", 13)
			world.sparks(position.x, position.y + 20, 0xff8a2a, 12, 40)
		_:
			state = "cataclysm"
			until = t + 1500.0
			_stop()
			world.popup(position.x, position.y - 108, "MOLTEN CATACLYSM", "#ffe0a0", 16)
			world.shake(420.0, 0.01)
			Sfx.play("surge")
			var rings := 4 if p3 else 3
			for ring in rings:
				var rr := 74.0 + ring * 68.0
				var cnt := 8 if ring < rings - 1 else 12
				for i in cnt:
					var ang3 := i * TAU_F / cnt + ring * 0.4
					_warden_haz(t + 300.0 + ring * 240.0 + i * 18.0, position.x + cos(ang3) * rr, position.y + 8.0 + sin(ang3) * rr, {"tele": 700.0, "r": 34.0, "dmg": round(dmg * 0.5), "life": 560.0, "wd": "cat"})
			if p != null:
				_warden_haz(t + 240.0, p.position.x, p.position.y, {"tele": 760.0, "r": 40.0, "dmg": round(dmg * 0.55), "life": 540.0, "wd": "cat"})

func _warden_recover(t: float, which: String) -> void:
	state = "recover"
	var open := which == "rush" or which == "cataclysm"
	core_open = open
	wd_exposed = open
	var dur := 0.0
	if which == "cataclysm":
		dur = 2100.0 if p3 else 2300.0
	elif which == "rush":
		dur = 900.0 if p3 else (980.0 if p2 else 1100.0)
	else:
		dur = 760.0 if p3 else (820.0 if p2 else 920.0)
	until = t + dur
	cd = until + (700.0 if p3 else (900.0 if p2 else 1250.0))
	if open:
		world.popup(position.x, position.y - 96, "CORE EXPOSED!", "#ffd27a", 14)
		world.ring_fx(position.x, position.y + 8, 0xffb347, 54, false)
		Sfx.play("react")

func _king_step(delta_ms: float, t: float) -> void:
	_warden_step(delta_ms, t)
