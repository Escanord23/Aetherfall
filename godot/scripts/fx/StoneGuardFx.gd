extends "res://scripts/fx/SpecialFxBase.gd"
## Stage 40: Stone Guard (Earth special).
##
## 1. CAST (0-650 ms): two ground shockwave rings (ochre + green accent), a
##    ring of dust puffs, nine stone shards thrown up and outward under gravity,
##    and a few leaves lifted from the ground.
## 2. LAYERED PROTECTION (while the shield is up, up to 4 s): three visible
##    stone layers orbit and wrap Ayla -
##      - an ochre ground rune ring (mfx_border) under her feet,
##      - a translucent stone dome (fx_dome) with a rotating hex shell
##        (mfx_guard_shell) in green-ochre,
##      - four chiselled stone slabs (mfx_stone_plate) circling her body,
##        sorted behind her on the far half and in front on the near half,
##      - rising green-ochre motes.
## 3. BREAK / EXPIRE: when the shield absorbs its last point the dome bursts
##    into shards and a closing ring; when it simply times out it fades out.
## The layer flickers in the last 800 ms, like the shield warning in the game.

const CAST_DUR := 640.0
const MAX_T := 5900.0

var _main := Color.WHITE
var _acc := Color.WHITE
var _stone := Color.WHITE
var _stone_dark := Color.WHITE
var ring1: Sprite2D
var ring2: Sprite2D
var cast_glow: Sprite2D
var cast_dust: Array = []
var cast_shards: Array = []
var cast_leaves: Array = []
var dome: Sprite2D
var shell: Sprite2D
var rune_ring: Sprite2D
var plates: Array = []
var motes: Array = []
var _dome_t := 0.0
var _had_shield := false
var _end_t := -1.0
var _broke := false
var _break_shards: Array = []
var _break_ring: Sprite2D

func _build() -> void:
	kind = "stone_guard"
	_main = FxKit.hex(0xc8a15a)
	_acc = FxKit.hex(0x8fdc5c)
	_stone = FxKit.hex(0xd9bc84)
	_stone_dark = FxKit.hex(0x8a6f45)
	# ---- cast burst at the cast spot
	ring1 = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	ring1.position = Vector2(0, 4)
	ring2 = _mk("fx_ring_soft", FxKit.with_a(_acc, 0.0), true)
	ring2.position = Vector2(0, 4)
	cast_glow = _mk("emb_glow", FxKit.with_a(_acc, 0.0), true)
	cast_glow.position = Vector2(0, 2)
	ring1.visible = false
	ring2.visible = false
	cast_glow.visible = false
	for i in 10:
		var p := _mk("emb_dot", Color(1, 1, 1, 0), false)
		if p == null:
			continue
		p.visible = false
		var ang: float = float(i) / 10.0 * TAU + _rng.randf() * 0.3
		var spd: float = 42.0 + _rng.randf() * 22.0
		cast_dust.append({"spr": p, "x": cos(ang) * 8.0, "y": sin(ang) * 8.0 * 0.5 + 5.0,
			"vx": cos(ang) * spd, "vy": sin(ang) * spd * 0.5, "life": 520.0, "age": 0.0,
			"sz0": 9.0, "sz1": 20.0, "col": FxKit.hex(0xc8b48a), "tsz": 32.0})
	for i in 9:
		var key := "emb_leaf" if i >= 4 else "emb_diamond"
		var s := _mk(key, Color(1, 1, 1, 0), false)
		if s == null:
			continue
		s.visible = false
		s.z_index = _z_player(1)
		var ang2: float = _rng.randf() * TAU
		var sp: float = 60.0 + _rng.randf() * 50.0
		if key == "emb_diamond":
			cast_shards.append({"spr": s, "x": cos(ang2) * 6.0, "y": sin(ang2) * 4.0 - 4.0,
				"vx": cos(ang2) * sp, "vy": sin(ang2) * sp * 0.55 - (74.0 + _rng.randf() * 36.0),
				"ay": 520.0, "rot": _rng.randf() * TAU, "vr": (_rng.randf() - 0.5) * 10.0,
				"life": 430.0 + _rng.randf() * 100.0, "age": 0.0, "sz0": 7.0 + _rng.randf() * 3.0, "sz1": 6.0,
				"col": _main.lerp(_stone_dark, _rng.randf() * 0.7), "tsz": 16.0})
		else:
			cast_leaves.append({"spr": s, "x": (_rng.randf() - 0.5) * 40.0, "y": (_rng.randf() - 0.5) * 20.0 + 2.0,
				"vx": (_rng.randf() - 0.5) * 40.0, "vy": -(30.0 + _rng.randf() * 20.0),
				"rot": _rng.randf() * TAU, "vr": (_rng.randf() - 0.5) * 4.0,
				"life": 900.0 + _rng.randf() * 300.0, "age": 0.0, "sz0": 10.0, "sz1": 8.0, "ph": _rng.randf() * TAU,
				"col": _acc.lerp(FxKit.hex(0xc9ec6a), _rng.randf()), "tsz": 32.0})
	# ---- layered protection (follows Ayla)
	dome = _mk("fx_dome", FxKit.with_a(_main, 0.0), true)
	dome.visible = false
	dome.z_index = _z_player(1)
	shell = _mk("mfx_guard_shell", FxKit.with_a(_acc.lerp(_main, 0.35), 0.0), true)
	shell.visible = false
	shell.z_index = _z_player(1)
	rune_ring = _mk("mfx_border", FxKit.with_a(_main, 0.0), true)
	rune_ring.visible = false
	for i in 4:
		var pl := _mk("mfx_stone_plate", Color.WHITE, false)
		if pl == null:
			continue
		pl.visible = false
		pl.modulate = _stone.lerp(_stone_dark, float(i % 2) * 0.45)
		plates.append({"spr": pl, "base": float(i) * TAU / 4.0, "delay": float(i) * 70.0})
	for i in 6:
		var key2 := "emb_leaf" if i % 2 == 0 else "emb_diamond"
		var m := _mk(key2, Color(1, 1, 1, 0), false)
		if m == null:
			continue
		m.visible = false
		motes.append({"spr": m, "phase": float(i) * TAU / 6.0, "sp": 1.5 + _rng.randf() * 0.6,
			"rad": 20.0 + _rng.randf() * 10.0, "off": _rng.randf() * 620.0,
			"col": _acc.lerp(_main, _rng.randf() * 0.6), "tsz": float(m.texture.get_width())})
	_break_ring = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	_break_ring.visible = false

func _shield_on() -> bool:
	return _alive_player() and player.shield_hp > 0.0 and world.now_ms < player.shield_until

func _spawn_break_shards() -> void:
	for i in 10:
		var s := _mk("emb_diamond", Color(1, 1, 1, 0), false)
		if s == null:
			continue
		s.z_index = _z_player(1)
		var ang: float = float(i) / 10.0 * TAU
		var sp: float = 70.0 + _rng.randf() * 40.0
		_break_shards.append({"spr": s, "x": cos(ang) * 22.0, "y": sin(ang) * 12.0 - 8.0,
			"vx": cos(ang) * sp, "vy": sin(ang) * sp * 0.6 - 46.0, "ay": 380.0,
			"rot": ang, "vr": (_rng.randf() - 0.5) * 10.0, "life": 460.0, "age": 0.0,
			"sz0": 7.0, "sz1": 5.0, "col": _main.lerp(_stone_dark, _rng.randf() * 0.5), "tsz": 16.0})

func _tick(tt: float, dms: float) -> void:
	var dt := dms / 1000.0
	# ---------------- cast burst (fixed at cast spot)
	var ck: float = FxKit.clamp01(tt / 360.0)
	ring1.visible = ck < 1.0
	if ring1.visible:
		var r1: float = lerp(0.22, 1.25, FxKit.ease_out_cubic(ck))
		ring1.scale = Vector2(r1, r1 * 0.5)
		ring1.modulate = FxKit.with_a(_main, 0.85 * (1.0 - ck))
	var ck2: float = (tt - 80.0) / 380.0
	ring2.visible = ck2 > 0.0 and ck2 < 1.0
	if ring2.visible:
		var r2: float = lerp(0.16, 0.96, FxKit.ease_out_cubic(ck2))
		ring2.scale = Vector2(r2, r2 * 0.5)
		ring2.modulate = FxKit.with_a(_acc, 0.55 * (1.0 - ck2))
	var gk: float = FxKit.clamp01(tt / 420.0)
	cast_glow.visible = gk < 1.0
	if cast_glow.visible:
		var gs: float = 0.7 + 0.5 * FxKit.ease_out_cubic(gk)
		cast_glow.scale = Vector2(gs, gs * 0.7)
		cast_glow.modulate = FxKit.with_a(_acc.lerp(_main, 0.4), 0.5 * (1.0 - gk))
	_tick_parts(cast_dust, tt, dt, 2.0)
	_tick_ballistic(cast_shards, tt, dt)
	_tick_ballistic(cast_leaves, tt, dt, true)
	# ---------------- shield state
	var on := _shield_on()
	if on:
		_had_shield = true
		if _end_t < 0.0:
			_dome_t += dms
	elif _had_shield and _end_t < 0.0:
		_end_t = tt
		_broke = _alive_player() and player.shield_hp <= 0.0
		if _broke:
			_spawn_break_shards()
			if _break_ring != null:
				_break_ring.position = _loc(player.position.x, player.position.y + 2.0)
	# after the shield ends the layers fade over 280 ms
	var ending: bool = _end_t >= 0.0
	var fade: float = 1.0
	if ending:
		fade = FxKit.clamp01(1.0 - (tt - _end_t) / 280.0)
	# break effects
	if ending and _broke:
		_tick_ballistic(_break_shards, tt - _end_t, dt)
		if _break_ring != null:
			var bk: float = FxKit.clamp01((tt - _end_t) / 280.0)
			_break_ring.visible = bk < 1.0
			if _break_ring.visible:
				var br: float = lerp(0.28, 0.72, FxKit.ease_out_cubic(bk))
				_break_ring.scale = Vector2(br, br * 0.55)
				_break_ring.modulate = FxKit.with_a(_main, 0.7 * (1.0 - bk))
	else:
		for s in _break_shards:
			s["spr"].visible = false
		if _break_ring != null:
			_break_ring.visible = false
	# ---------------- layered protection following Ayla
	var show_layers: bool = (_had_shield and (_end_t < 0.0 or fade > 0.0)) and _alive_player()
	var px: float = player.position.x if _alive_player() else origin.x
	var py: float = player.position.y if _alive_player() else origin.y
	var plocal := _loc(px, py)
	# dome + shell appear with an overshoot
	var appear_k: float = FxKit.clamp01(_dome_t / 190.0)
	var sc: float = 0.5 + 0.5 * FxKit.ease_out_back(appear_k, 1.4)
	if shell != null:
		shell.visible = show_layers and appear_k > 0.0
		if shell.visible:
			var shs: float = 0.32 * lerp(0.7, 1.0, FxKit.ease_out_cubic(appear_k))
			shell.position = plocal + Vector2(0, -2.0)
			shell.scale = Vector2(shs, shs)
			shell.rotation = _dome_t * 0.00055
			var sa: float = 0.42 * (0.75 + 0.25 * sin(_dome_t / 310.0))
			shell.modulate = FxKit.with_a(_acc.lerp(_main, 0.35), sa * fade)
	if dome != null:
		dome.visible = show_layers and appear_k > 0.0
		if dome.visible:
			var ds: float = 0.5 * sc
			dome.position = plocal + Vector2(0, 2.0)
			dome.scale = Vector2(ds, ds)
			dome.rotation = _dome_t * 0.00035
			var da: float = 0.52 * (0.82 + 0.18 * sin(_dome_t / 260.0))
			if on and (player.shield_until - world.now_ms) < 800.0 and int(world.now_ms / 90.0) % 2 == 0:
				da *= 0.4
			dome.modulate = FxKit.with_a(_main, da * fade)
	# ground rune ring under the feet
	if rune_ring != null:
		rune_ring.visible = show_layers and appear_k > 0.0
		if rune_ring.visible:
			rune_ring.position = _loc(px, py + 16.0)
			var rs: float = 0.40 * (0.6 + 0.4 * FxKit.ease_out_cubic(appear_k))
			rune_ring.scale = Vector2(rs, rs * 0.5)
			rune_ring.rotation = _dome_t * 0.0004
			rune_ring.modulate = FxKit.with_a(_main, 0.34 * (0.8 + 0.2 * sin(_dome_t / 240.0)) * fade)
	# orbiting stone slabs around her body
	for i in plates.size():
		var pl: Dictionary = plates[i]
		var spr: Sprite2D = pl["spr"]
		var pk: float = FxKit.clamp01((_dome_t - float(pl["delay"])) / 220.0)
		if not show_layers or pk <= 0.0:
			spr.visible = false
			continue
		spr.visible = true
		var ang: float = float(pl["base"]) + _dome_t * 0.0022
		var ox: float = cos(ang) * 34.0
		var oy: float = sin(ang) * 17.0 - 9.0 + sin(_dome_t / 180.0 + float(i)) * 1.5
		spr.position = plocal + Vector2(ox, oy)
		spr.rotation = ang + PI * 0.5 + 0.25
		var ps: float = 0.72 * FxKit.ease_out_back(pk, 1.8)
		spr.scale = Vector2(ps, ps)
		spr.modulate = FxKit.with_a(_stone.lerp(_stone_dark, float(i % 2) * 0.45), fade)
		# far half draws behind Ayla, near half in front
		spr.z_index = _z_player(-1 if oy < -9.0 else 2)
	# rising green-ochre motes
	for m in motes:
		var spr2: Sprite2D = m["spr"]
		if not show_layers:
			spr2.visible = false
			continue
		var cyc: float = fmod(_dome_t + float(m["off"]), 620.0) / 620.0
		var ang2: float = float(m["phase"]) + (_dome_t + float(m["off"])) * 0.001 * float(m["sp"])
		var rad: float = float(m["rad"]) * (1.0 - 0.35 * cyc)
		spr2.visible = true
		spr2.position = plocal + Vector2(cos(ang2) * rad, sin(ang2) * rad * 0.4 + 14.0 - cyc * 48.0)
		var msz: float = lerp(6.0, 3.0, cyc)
		spr2.scale = Vector2(msz, msz) / float(m["tsz"])
		spr2.modulate = FxKit.with_a(m["col"], 0.85 * sin(PI * cyc) * fade)
		spr2.z_index = _z_player(1)
		spr2.rotation = ang2 + cyc * 2.0

func _tick_parts(parts: Array, tt: float, dt: float, drag: float) -> void:
	for q in parts:
		var spr: Sprite2D = q["spr"]
		q["age"] = float(q["age"]) + dt * 1000.0
		var k: float = float(q["age"]) / float(q["life"])
		if k >= 1.0 or tt < 0.0:
			spr.visible = false
			continue
		var dr: float = exp(-drag * dt)
		q["vx"] = float(q["vx"]) * dr
		q["vy"] = float(q["vy"]) * dr
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		spr.visible = true
		spr.position = Vector2(float(q["x"]), float(q["y"]))
		var sz: float = lerp(float(q["sz0"]), float(q["sz1"]), k)
		spr.scale = Vector2(sz, sz) / float(q["tsz"])
		spr.modulate = FxKit.with_a(q["col"], 0.5 * minf(1.0, k / 0.12) * (1.0 - FxKit.clamp01((k - 0.45) / 0.55)))

func _tick_ballistic(parts: Array, tt: float, dt: float, leaf: bool = false) -> void:
	for q in parts:
		var spr: Sprite2D = q["spr"]
		var age: float = tt - (float(q["delay"]) if q.has("delay") else 0.0)
		if age <= 0.0:
			spr.visible = false
			continue
		q["age"] = age
		var k: float = age / float(q["life"])
		if k >= 1.0:
			spr.visible = false
			continue
		var dr: float = 0.8 if not leaf else 0.5
		if not leaf:
			q["vx"] = float(q["vx"]) - float(q["vx"]) * dr * dt
			q["vy"] = float(q["vy"]) - float(q["vy"]) * dr * dt + float(q["ay"]) * dt
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		q["rot"] = float(q["rot"]) + float(q["vr"]) * dt
		spr.visible = true
		var wob: float = sin(age * 0.006 + float(q.get("ph", 0.0))) * 6.0 if leaf else 0.0
		spr.position = Vector2(float(q["x"]) + wob, float(q["y"]))
		spr.rotation = float(q["rot"])
		var sz: float = lerp(float(q["sz0"]), float(q["sz1"]), k)
		spr.scale = Vector2(sz, sz) / float(q["tsz"])
		spr.modulate = FxKit.with_a(q["col"], minf(1.0, age / 60.0) * (1.0 - FxKit.clamp01((k - 0.72) / 0.28)))

func _finished(tt: float) -> bool:
	if tt >= MAX_T:
		return true
	if tt >= CAST_DUR and _had_shield and _end_t >= 0.0 and (tt - _end_t) >= 420.0:
		return true
	if tt >= CAST_DUR and not _had_shield and tt > 1200.0:
		return true
	return false
