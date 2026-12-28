extends "res://scripts/fx/SpecialFxBase.gd"
## Stage 40: Gale Dash (Wind special).
##
## 1. LAUNCH (0-260 ms): a flattened swirl (mfx_swirl) spins up under Ayla, a
##    launch ring opens, and backward gust streaks rip away from the dash line.
## 2. DASH: wind streaks are emitted along the whole dash, a bright Line2D
##    ribbon records the exact path Ayla travelled (the movement trail), and
##    the player's afterimages follow underneath (Player.step).
## 3. IMPACT (dash end): a closing ring, a small swirl and a fan of streaks
##    burst forward from where the dash stopped. Hits on enemies add their own
##    wind ring (World.gale_impact_fx).
## Distinct shape: linear streaks and a trail ribbon along the dash direction.

const DUR_CAP := 1500.0
const STREAKS := 26
const PERP_MIN := 52.0

var _main := Color.WHITE
var _acc := Color.WHITE
var launch_ring: Sprite2D
var launch_swirl: Sprite2D
var trail: Line2D
var impact_ring: Sprite2D
var impact_swirl: Sprite2D
var streak_pool: Array = []
var _dash_end_t := -1.0
var _end_pos := Vector2.ZERO
var _was_dashing := false
var _next_emit := 0.0
var _trail_pts: Array = []
var _fade_t := 0.0
var _impact_spawned := false
var _s_z := 0
var _dust: Array = []

func _build() -> void:
	kind = "gale_dash"
	_main = FxKit.hex(0x8fe8e0)
	_acc = FxKit.hex(0xe6ffff)
	_s_z = _z_player(1)
	launch_ring = _mk("fx_ring_soft", FxKit.with_a(_acc, 0.0), true)
	launch_ring.position = Vector2(0, 6)
	launch_swirl = _mk("mfx_swirl", FxKit.with_a(_main, 0.0), true)
	launch_swirl.position = Vector2(0, 4)
	impact_ring = _mk("fx_ring_soft", FxKit.with_a(_acc, 0.0), true)
	impact_swirl = _mk("mfx_swirl", FxKit.with_a(_acc, 0.0), true)
	impact_ring.visible = false
	impact_swirl.visible = false
	# movement trail ribbon (follows the ground/body line of the dash)
	trail = Line2D.new()
	trail.width = 10.0
	trail.default_color = FxKit.with_a(_main.lerp(_acc, 0.4), 0.55)
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.material = _add_mat
	trail.z_index = _z_abs(500.0 + origin.y - 1.0)
	add_child(trail)
	# streak pool (emb_streak, additive): launch gusts, dash streaks, impact fan
	for i in STREAKS:
		var s := _mk("emb_streak", Color(1, 1, 1, 0), true)
		if s == null:
			continue
		s.visible = false
		s.z_index = _s_z
		streak_pool.append({"spr": s, "active": false, "age": 0.0, "life": 300.0,
			"x": 0.0, "y": 0.0, "vx": 0.0, "vy": 0.0, "drag": 2.6, "rot": 0.0,
			"sz0": 30.0, "sz1": 46.0, "col": _acc, "a0": 0.8, "tsz": 64.0})
	# dust puffs at the launch and stop points
	for i in 6:
		var d := _mk("emb_dot", Color(1, 1, 1, 0), false)
		if d == null:
			continue
		d.visible = false
		_dust.append({"spr": d, "active": false, "age": 0.0, "life": 360.0, "x": 0.0, "y": 0.0,
			"vx": 0.0, "vy": 0.0, "sz0": 7.0, "sz1": 14.0, "col": FxKit.hex(0xcfd8d2), "tsz": 32.0})
	# launch gust streaks thrown back from the start point
	for i in 8:
		var lat: float = (_rng.randf() - 0.5) * 24.0
		var perp := Vector2(-dir.y, dir.x)
		var back: float = 4.0 + _rng.randf() * 8.0
		var spd: float = 60.0 + _rng.randf() * 70.0
		_spawn_streak(Vector2(0, 6.0) - dir * back + perp * lat,
			-dir * spd + perp * ((_rng.randf() - 0.5) * 18.0),
			290.0 + _rng.randf() * 140.0, 28.0, 46.0, 0.78)
	for i in 4:
		_spawn_dust(Vector2((_rng.randf() - 0.5) * 12.0, 12.0 - _rng.randf() * 6.0),
			-dir * (14.0 + _rng.randf() * 16.0) + Vector2((_rng.randf() - 0.5) * 20.0, -8.0))

func _spawn_streak(pos: Vector2, vel: Vector2, life: float, sz0: float, sz1: float, a0: float) -> void:
	for q in streak_pool:
		if q["active"]:
			continue
		q["active"] = true
		q["age"] = 0.0
		q["life"] = life
		q["x"] = pos.x
		q["y"] = pos.y
		q["vx"] = vel.x
		q["vy"] = vel.y
		q["rot"] = vel.angle()
		q["sz0"] = sz0
		q["sz1"] = sz1
		q["a0"] = a0
		q["col"] = _acc if _rng.randf() < 0.45 else _main
		q["drag"] = 2.8
		q["spr"].modulate = FxKit.with_a(q["col"], 0.0)
		return

func _spawn_dust(pos: Vector2, vel: Vector2) -> void:
	for q in _dust:
		if q["active"]:
			continue
		q["active"] = true
		q["age"] = 0.0
		q["life"] = 360.0
		q["x"] = pos.x
		q["y"] = pos.y
		q["vx"] = vel.x
		q["vy"] = vel.y
		return

func _tick(tt: float, dms: float) -> void:
	var dt := dms / 1000.0
	var perp := Vector2(-dir.y, dir.x)
	# ---------- launch flourish (first 320 ms)
	var lk: float = FxKit.clamp01(tt / 280.0)
	launch_ring.visible = lk < 1.0
	if launch_ring.visible:
		var lr: float = lerp(0.24, 0.86, FxKit.ease_out_cubic(lk))
		launch_ring.scale = Vector2(lr, lr * 0.5)
		launch_ring.modulate = FxKit.with_a(_acc, 0.82 * (1.0 - lk))
	var sk: float = FxKit.clamp01(tt / 330.0)
	launch_swirl.visible = sk < 1.0
	if launch_swirl.visible:
		var ss: float = lerp(0.28, 0.70, FxKit.ease_out_cubic(sk))
		launch_swirl.scale = Vector2(ss, ss * 0.5)
		launch_swirl.rotation = sk * 2.6
		launch_swirl.modulate = FxKit.with_a(_main, 0.78 * (1.0 - FxKit.ease_in_out(sk)))
	# ---------- dash tracking
	var dashing: bool = _alive_player() and world.now_ms < player.dodge_until
	if dashing:
		_was_dashing = true
		# emit wind streaks along the whole dash
		if tt >= _next_emit:
			_next_emit = tt + 26.0
			var ppos: Vector2 = _loc(player.position.x, player.position.y)
			for k in 2:
				var lat: float = (_rng.randf() - 0.5) * 26.0
				var back: float = _rng.randf() * 10.0
				var spd: float = 30.0 + _rng.randf() * 55.0
				_spawn_streak(ppos + Vector2(0, 7.0) - dir * back + perp * lat,
					-dir * spd + perp * ((_rng.randf() - 0.5) * 14.0),
					230.0 + _rng.randf() * 110.0, 32.0, 50.0, 0.75)
			if _rng.randf() < 0.5:
				_spawn_dust(ppos + Vector2((_rng.randf() - 0.5) * 10.0, 12.0), -dir * 16.0 + Vector2(0, -6.0))
		# record the movement trail
		var tp: Vector2 = _loc(player.position.x, player.position.y + 8.0)
		if _trail_pts.is_empty() or tp.distance_to(_trail_pts[_trail_pts.size() - 1]) > 3.0:
			_trail_pts.append(tp)
			if _trail_pts.size() > 10:
				_trail_pts.pop_front()
			trail.points = PackedVector2Array(_trail_pts)
			trail.z_index = _z_abs(float(player.z_index) - 1.0)
			trail.default_color = FxKit.with_a(_main.lerp(_acc, 0.4), 0.55)
	elif _was_dashing and _dash_end_t < 0.0:
		_dash_end_t = tt
		_end_pos = _loc(player.position.x, player.position.y) if _alive_player() else _loc(origin.x, origin.y)
		_impact_spawned = true
		# ---------- stop-point impact: ring, swirl, forward fan, dust
		if impact_ring != null:
			impact_ring.position = _end_pos + Vector2(0, 6.0)
			impact_ring.visible = true
		if impact_swirl != null:
			impact_swirl.position = _end_pos + Vector2(0, 4.0)
			impact_swirl.visible = true
		for i in 10:
			var a: float = face + (_rng.randf() - 0.5) * 1.1
			var spd2: float = 110.0 + _rng.randf() * 95.0
			_spawn_streak(_end_pos + Vector2(0, 6.0) + Vector2(cos(a), sin(a)) * 6.0,
				Vector2(cos(a), sin(a)) * spd2, 220.0 + _rng.randf() * 130.0, 30.0, 50.0, 0.8)
		for i in 3:
			_spawn_dust(_end_pos + Vector2((_rng.randf() - 0.5) * 14.0, 12.0),
				Vector2((_rng.randf() - 0.5) * 30.0, -10.0) - dir * 14.0)
	# after the dash ends the trail ribbon fades out
	if _dash_end_t >= 0.0:
		_fade_t += dms
		var fk: float = FxKit.clamp01(_fade_t / 320.0)
		if trail != null:
			trail.default_color = FxKit.with_a(_main.lerp(_acc, 0.4), 0.55 * (1.0 - fk))
		if fk >= 1.0 and trail != null:
			trail.visible = false
	# impact visuals (ring + swirl fade over 300 ms)
	if _impact_spawned and _dash_end_t >= 0.0:
		var ik: float = FxKit.clamp01(_fade_t / 300.0)
		if impact_ring != null:
			impact_ring.visible = ik < 1.0
			if impact_ring.visible:
				var ir: float = lerp(0.22, 0.82, FxKit.ease_out_cubic(ik))
				impact_ring.scale = Vector2(ir, ir * 0.5)
				impact_ring.modulate = FxKit.with_a(_acc, 0.78 * (1.0 - ik))
		if impact_swirl != null:
			impact_swirl.visible = ik < 1.0
			if impact_swirl.visible:
				var isc: float = lerp(0.22, 0.62, FxKit.ease_out_cubic(ik))
				impact_swirl.scale = Vector2(isc, isc * 0.5)
				impact_swirl.rotation = 0.4 + ik * 2.2
				impact_swirl.modulate = FxKit.with_a(_acc, 0.66 * (1.0 - ik))
	# ---------- streaks
	for q in streak_pool:
		var spr: Sprite2D = q["spr"]
		if not q["active"]:
			if spr.visible:
				spr.visible = false
			continue
		q["age"] = float(q["age"]) + dms
		var k: float = float(q["age"]) / float(q["life"])
		if k >= 1.0:
			q["active"] = false
			spr.visible = false
			continue
		var dr: float = exp(-float(q["drag"]) * dt)
		q["vx"] = float(q["vx"]) * dr
		q["vy"] = float(q["vy"]) * dr
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		spr.visible = true
		spr.position = Vector2(q["x"], q["y"])
		spr.rotation = float(q["rot"])
		var sz: float = lerp(float(q["sz0"]), float(q["sz1"]), k)
		spr.scale = Vector2(sz, sz) / float(q["tsz"])
		spr.modulate = FxKit.with_a(q["col"], float(q["a0"]) * minf(1.0, k / 0.12) * pow(1.0 - k, 1.15))
	# ---------- dust
	for q in _dust:
		var spr2: Sprite2D = q["spr"]
		if not q["active"]:
			if spr2.visible:
				spr2.visible = false
			continue
		q["age"] = float(q["age"]) + dms
		var k2: float = float(q["age"]) / float(q["life"])
		if k2 >= 1.0:
			q["active"] = false
			spr2.visible = false
			continue
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		spr2.visible = true
		spr2.position = Vector2(q["x"], q["y"])
		var sz2: float = lerp(float(q["sz0"]), float(q["sz1"]), k2)
		spr2.scale = Vector2(sz2, sz2) / float(q["tsz"])
		spr2.modulate = FxKit.with_a(q["col"], 0.42 * (1.0 - k2))

func _finished(tt: float) -> bool:
	if tt >= DUR_CAP:
		return true
	if _dash_end_t >= 0.0 and _fade_t >= 380.0 and tt > 700.0:
		return true
	if _dash_end_t < 0.0 and tt > 900.0:
		return true
	return false
