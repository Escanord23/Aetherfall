extends "res://scripts/fx/SpecialFxBase.gd"
## Stage 40: Tidal Wave (Water special).
##
## 1. GATHER (0-160 ms): bubbles and droplets spiral into Ayla's forward hand,
##    a small ripple spreads under her feet.
## 2. SURGE (160-650 ms): three layered directional wave crests (deep water,
##    main swell, white foam edge) travel along the facing out to the 130 px
##    cone, with a ground water sheet, two travelling ripples, a spray of
##    bubbles and droplets inside the cone, and a splash ring at the front.
## 3. EBB (to 1050 ms): foam and the front splash fade out.
## Distinct shape: a forward-moving wave wall and cone spray (not a radial ring).

const DUR := 1050.0
const GATHER := 160.0
const REACH := 108.0
const GATHER_MOTES := 8
const SPRAY := 22

var _main := Color.WHITE
var _acc := Color.WHITE
var _deep := Color.WHITE
var feet_ripple: Sprite2D
var hand_glow: Sprite2D
var sheet: Sprite2D
var crest_main: Sprite2D
var crest_foam: Sprite2D
var crest_deep: Sprite2D
var ripple1: Sprite2D
var ripple2: Sprite2D
var splash1: Sprite2D
var splash2: Sprite2D
var gather_motes: Array = []
var spray: Array = []
var _crest_z := 0
var _spray_z := 0

func _build() -> void:
	kind = "tidal_wave"
	_main = FxKit.hex(0x4aa8ff)
	_acc = FxKit.hex(0x8ff0ff)
	_deep = FxKit.hex(0x2f6fd0)
	_crest_z = _z_player(1)
	_spray_z = _z_player(1)
	feet_ripple = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	feet_ripple.position = Vector2(0, 6)
	hand_glow = _mk("lf_glow", FxKit.with_a(_acc, 0.0), true)
	# ground water sheet (flattened crest rushing along the floor)
	sheet = _mk("mfx_wave_crest", FxKit.with_a(_deep.lerp(_main, 0.4), 0.0), false, false)
	sheet.offset = Vector2(-8.0, -64.0)
	sheet.rotation = face
	sheet.z_index = 0
	# three layered crests: main swell, foam edge, deep under-swell
	crest_deep = _make_crest(_deep, -1.0)
	crest_main = _make_crest(_main, 0.0)
	crest_foam = _make_crest(_acc.lerp(Color.WHITE, 0.55), 1.0)
	ripple1 = _mk("fx_ring_soft", FxKit.with_a(_acc, 0.0), true)
	ripple1.position = Vector2(0, 5)
	ripple2 = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	ripple2.position = Vector2(0, 5)
	splash1 = _mk("fx_ring_soft", FxKit.with_a(_acc, 0.0), true)
	splash1.position = Vector2(0, 2)
	splash2 = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	splash2.position = Vector2(0, 2)
	for n in [sheet, crest_main, crest_foam, crest_deep, ripple1, ripple2, splash1, splash2]:
		if n != null:
			n.visible = false
	for i in GATHER_MOTES:
		var key := "emb_bubble" if i % 2 == 0 else "emb_dot"
		var m := _mk(key, Color(1, 1, 1, 0), key != "emb_bubble")
		if m == null:
			continue
		m.visible = false
		m.z_index = _spray_z
		gather_motes.append({"spr": m, "ang": _rng.randf() * TAU, "rad": 18.0 + _rng.randf() * 16.0,
			"tsz": float(m.texture.get_width()), "add": key != "emb_bubble"})
	for i in SPRAY:
		var bub := _rng.randf() < 0.36
		var key2 := "emb_bubble" if bub else "emb_dot"
		var s := _mk(key2, Color(1, 1, 1, 0), not bub)
		if s == null:
			continue
		s.visible = false
		s.z_index = _spray_z
		var lat: float = (_rng.randf() - 0.5) * 30.0
		var spd: float = 80.0 + _rng.randf() * 90.0
		var fwd: float = 12.0 + _rng.randf() * 26.0
		var start := dir * fwd + Vector2(-dir.y, dir.x) * lat + Vector2(0, -6.0 + _rng.randf() * 10.0)
		var vel := dir * spd + Vector2(-dir.y, dir.x) * ((_rng.randf() - 0.5) * 46.0) + Vector2(0, -10.0 + _rng.randf() * 18.0)
		spray.append({
			"spr": s, "bubble": bub, "delay": _rng.randf() * 230.0, "age": 0.0,
			"x": start.x, "y": start.y, "vx": vel.x, "vy": vel.y,
			"life": 360.0 + _rng.randf() * 210.0, "drag": 2.3,
			"sz0": (8.0 if bub else 6.0) + _rng.randf() * 3.0, "sz1": 9.0 if bub else 2.0,
			"col": _acc if bub else (_main.lerp(Color.WHITE, 0.55) if i % 2 == 0 else _acc),
			"tsz": float(s.texture.get_width()),
		})

func _make_crest(col: Color, yoff: float) -> Sprite2D:
	var s := _mk("mfx_wave_crest", FxKit.with_a(col, 0.0), true, false)
	if s == null:
		return null
	s.offset = Vector2(-8.0, -64.0 + yoff * 10.0)
	s.rotation = face
	s.z_index = _crest_z
	s.visible = false
	return s

func _tick(tt: float, dms: float) -> void:
	var dt := dms / 1000.0
	if tt < GATHER:
		var gk: float = tt / GATHER
		feet_ripple.visible = true
		var fr: float = 0.34 + 0.26 * FxKit.ease_out_cubic(gk)
		feet_ripple.scale = Vector2(fr, fr * 0.5)
		feet_ripple.modulate = FxKit.with_a(_main, 0.6 * sin(PI * gk))
		var hand_w: Vector2 = player.position + dir * 12.0 + Vector2(0, -8.0) if _alive_player() else origin + dir * 12.0 + Vector2(0, -8.0)
		var hand := _loc(hand_w.x, hand_w.y)
		hand_glow.visible = true
		hand_glow.position = hand
		var hsc: float = 0.36 + 0.32 * gk
		hand_glow.scale = Vector2(hsc, hsc)
		hand_glow.modulate = FxKit.with_a(_acc, 0.35 + 0.45 * gk)
		var ge := FxKit.ease_in_cubic(gk)
		for m in gather_motes:
			var spr: Sprite2D = m["spr"]
			var ang: float = float(m["ang"]) + gk * 2.2
			var rr: float = lerp(float(m["rad"]), 2.0, ge)
			var sz: float = lerp(3.0, 9.0, gk) if bool(m["add"]) else lerp(7.0, 4.0, gk)
			spr.visible = true
			spr.position = hand + Vector2(cos(ang) * rr, sin(ang) * rr * 0.8)
			spr.scale = Vector2(sz, sz) / float(m["tsz"])
			spr.modulate = FxKit.with_a(_acc.lerp(_main, 0.4), minf(1.0, gk / 0.16) * (1.0 - FxKit.clamp01((gk - 0.84) / 0.16)))
		return
	# ---------- surge
	feet_ripple.visible = false
	for m in gather_motes:
		if m["spr"].visible:
			m["spr"].visible = false
	var hk: float = FxKit.clamp01((tt - GATHER) / 180.0)
	hand_glow.visible = hk < 1.0
	if hand_glow.visible:
		hand_glow.position = _loc(origin.x + dir.x * 30.0, origin.y + dir.y * 30.0 - 8.0)
		var hs: float = 0.68 + 0.5 * FxKit.ease_out_cubic(hk)
		hand_glow.scale = Vector2(hs, hs)
		hand_glow.modulate = FxKit.with_a(_acc, 0.8 * (1.0 - hk))
	var rk: float = tt - GATHER
	var perp := Vector2(-dir.y, dir.x)
	# ground water sheet
	var sk: float = FxKit.clamp01(rk / 560.0)
	sheet.visible = sk < 1.0
	if sheet.visible:
		var se := FxKit.ease_out_cubic(sk)
		var sdist: float = lerp(8.0, 96.0, se)
		sheet.position = dir * sdist
		sheet.scale = Vector2(lerp(0.46, 0.76, se), lerp(0.30, 0.48, se))
		sheet.modulate = FxKit.with_a(_deep.lerp(_main, 0.45), 0.5 * minf(1.0, rk / 70.0) * pow(1.0 - sk, 1.15))
	# three layered crests travelling forward
	var crests := [[crest_main, 0.0, 430.0, 6.0, REACH, 0.40, 0.66, 0.92, 0.0, _main],
		[crest_foam, 70.0, 400.0, 4.0, REACH + 8.0, 0.34, 0.58, 0.82, -0.9, _acc.lerp(Color.WHITE, 0.55)],
		[crest_deep, 130.0, 470.0, 8.0, REACH - 10.0, 0.46, 0.74, 0.72, 1.0, _deep]]
	for c in crests:
		var spr: Sprite2D = c[0]
		if spr == null:
			continue
		var ck: float = (rk - float(c[1])) / float(c[2])
		if ck <= 0.0 or ck >= 1.0:
			spr.visible = false
			continue
		spr.visible = true
		var ce := FxKit.ease_out_cubic(ck)
		var dist: float = lerp(float(c[3]), float(c[4]), ce)
		spr.position = dir * dist + perp * float(c[8]) + Vector2(0, -4.0)
		var sx: float = lerp(float(c[5]), float(c[6]), ce)
		spr.scale = Vector2(sx, sx * 0.9)
		var ca: float = float(c[7]) * minf(1.0, ck * 6.0) * (1.0 - FxKit.ease_in_out(FxKit.clamp01((ck - 0.58) / 0.42)))
		spr.modulate = FxKit.with_a(c[9], ca)
	# travelling ground ripples
	for r in [[ripple1, 40.0, 78.0, 0.62], [ripple2, 150.0, 104.0, 0.42]]:
		var spr2: Sprite2D = r[0]
		var kp: float = (rk - float(r[1])) / 460.0
		if kp <= 0.0 or kp >= 1.0:
			spr2.visible = false
			continue
		spr2.visible = true
		var re := FxKit.ease_out_cubic(kp)
		spr2.position = dir * lerp(16.0, float(r[2]), re) + Vector2(0, 5.0)
		var rs: float = lerp(0.32, 0.95, re)
		spr2.scale = Vector2(rs, rs * 0.5)
		spr2.modulate = FxKit.with_a(spr2.modulate, float(r[3]) * (1.0 - kp))
	# spray bubbles and droplets inside the cone
	for s in spray:
		var spr3: Sprite2D = s["spr"]
		var age: float = rk - float(s["delay"])
		if age <= 0.0:
			spr3.visible = false
			continue
		var k: float = age / float(s["life"])
		if k >= 1.0:
			spr3.visible = false
			continue
		s["age"] = age
		var dr: float = exp(-float(s["drag"]) * dt)
		s["vx"] = float(s["vx"]) * dr
		s["vy"] = float(s["vy"]) * dr - (16.0 if bool(s["bubble"]) else 0.0) * dt
		s["x"] = float(s["x"]) + float(s["vx"]) * dt
		s["y"] = float(s["y"]) + float(s["vy"]) * dt
		spr3.visible = true
		spr3.position = Vector2(float(s["x"]), float(s["y"]))
		var sz: float = lerp(float(s["sz0"]), float(s["sz1"]), k)
		spr3.scale = Vector2(sz, sz) / float(s["tsz"])
		spr3.modulate = FxKit.with_a(s["col"], 0.92 * minf(1.0, k / 0.12) * (1.0 - FxKit.ease_in_out(FxKit.clamp01((k - 0.5) / 0.5))))
	# front splash where the crest breaks (hits the front of the cone)
	for sp in [[splash1, 400.0, 280.0, 0.20, 0.80, 0.72], [splash2, 470.0, 300.0, 0.15, 0.62, 0.5]]:
		var spr4: Sprite2D = sp[0]
		var sk2: float = (rk - float(sp[1])) / float(sp[2])
		if sk2 <= 0.0 or sk2 >= 1.0:
			spr4.visible = false
			continue
		spr4.visible = true
		spr4.position = dir * 112.0 + Vector2(0, 2.0)
		var s2: float = lerp(float(sp[3]), float(sp[4]), FxKit.ease_out_cubic(sk2))
		spr4.scale = Vector2(s2, s2 * 0.55)
		spr4.modulate = FxKit.with_a(spr4.modulate, float(sp[5]) * (1.0 - sk2))

func _finished(tt: float) -> bool:
	return tt >= DUR
