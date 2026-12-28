extends "res://scripts/fx/SpecialFxBase.gd"
## Stage 40: Inferno (Fire special).
##
## 1. GATHER (0-150 ms): a small ground ring squeezes inward, a warm charge glow
##    swells at Ayla's feet and ember motes spiral in from the outer edge.
## 2. RELEASE (150 ms): a dark scorch disc, a wreath of 14 ground flames, two
##    shockwave pulses, a bright core flash and 12 flame jets thrown outward
##    along the hit radius (90 px).
## 3. SMOLDER (to 1500 ms): embers rise inside the scorched circle and fade.
## Distinct shape: radial flame wreath + outward jets (not a tinted ring).

const DUR := 1500.0
const GATHER := 150.0
const JETS := 12
const EMBERS := 14
const GATHER_MOTES := 10

var scorch: Sprite2D
var glow: Sprite2D
var wreath: Sprite2D
var ring_a: Sprite2D
var pulse1: Sprite2D
var pulse2: Sprite2D
var core_flash: Sprite2D
var charge: Sprite2D
var gather_ring: Sprite2D
var jets: Array = []
var embers: Array = []
var gather_motes: Array = []
var _main := Color.WHITE
var _acc := Color.WHITE
var _hot := Color.WHITE
var _jet_z := 0
var _ember_z := 0

func _build() -> void:
	kind = "inferno"
	_main = FxKit.hex(0xff6a3d)
	_acc = FxKit.hex(0xffc15a)
	_hot = FxKit.hex(0xfff0c0)
	scorch = _mk("emb_disc", Color(0.09, 0.035, 0.02, 0.0), false)
	scorch.position = Vector2(0, 6)
	glow = _mk("emb_glow", FxKit.with_a(_main, 0.0), true)
	glow.position = Vector2(0, 2)
	wreath = _mk("mfx_flame_ring", FxKit.with_a(_acc, 0.0), true)
	wreath.position = Vector2(0, 5)
	wreath.visible = false
	ring_a = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	ring_a.position = Vector2(0, 4)
	pulse1 = _mk("fx_ring_soft", FxKit.with_a(_acc, 0.0), true)
	pulse1.position = Vector2(0, 4)
	pulse2 = _mk("fx_ring_soft", FxKit.with_a(0xffe8a0, 0.0), true)
	pulse2.position = Vector2(0, 4)
	core_flash = _mk("lf_glow", FxKit.with_a(_hot, 0.0), true)
	core_flash.position = Vector2(0, 0)
	charge = _mk("emb_glow", FxKit.with_a(_acc, 0.0), true)
	charge.position = Vector2(0, 2)
	gather_ring = _mk("fx_ring_soft", FxKit.with_a(_main, 0.0), true)
	gather_ring.position = Vector2(0, 5)
	for n in [ring_a, pulse1, pulse2, core_flash]:
		if n != null:
			n.visible = false
	_jet_z = _z_player(-1)
	_ember_z = _z_player(-1)
	for i in JETS:
		var j := _mk("fx_flame", FxKit.with_a(_main.lerp(_acc, float(i % 3) / 4.0), 0.0), true)
		if j == null:
			continue
		j.visible = false
		j.z_index = _jet_z
		jets.append({"spr": j, "ang": float(i) * TAU / float(JETS) + 0.26, "delay": float(i) * 7.0,
			"col": _main.lerp(_acc, _rng.randf() * 0.8)})
	for i in EMBERS:
		var key := "emb_star" if _rng.randf() < 0.32 else "emb_dot"
		var e := _mk(key, Color(1, 1, 1, 0), true)
		if e == null:
			continue
		e.visible = false
		e.z_index = _ember_z
		var ang := _rng.randf() * TAU
		var rad := 10.0 + _rng.randf() * 72.0
		embers.append({
			"spr": e, "ox": cos(ang) * rad, "oy": sin(ang) * rad * 0.5, "vy": 42.0 + _rng.randf() * 58.0,
			"life": 640.0 + _rng.randf() * 380.0, "age": 0.0, "delay": _rng.randf() * 220.0,
			"sz0": 7.0 + _rng.randf() * 3.5, "sz1": 1.6, "ph": _rng.randf() * TAU,
			"wf": 3.0 + _rng.randf() * 4.0, "col": _main.lerp(_acc, _rng.randf()), "tsz": 32.0,
		})
	for i in GATHER_MOTES:
		var m := _mk("emb_star" if i % 4 == 0 else "emb_dot", FxKit.with_a(_acc, 0.0), true)
		if m == null:
			continue
		m.visible = false
		m.z_index = _ember_z
		gather_motes.append({"spr": m, "ang": float(i) * TAU / float(GATHER_MOTES) + _rng.randf() * 0.3,
			"r0": 52.0 + _rng.randf() * 18.0, "ph": _rng.randf() * 2.0, "tsz": 32.0})

func _tick(tt: float, dms: float) -> void:
	var dt := dms / 1000.0
	# ---------- gather phase
	if tt < GATHER:
		var gk: float = tt / GATHER
		var ge := FxKit.ease_in_cubic(gk)
		charge.visible = true
		wreath.visible = false
		charge.scale = Vector2(0.34 + 0.38 * gk, 0.34 + 0.38 * gk)
		charge.modulate = FxKit.with_a(_acc.lerp(_hot, 0.3), 0.30 + 0.5 * gk)
		gather_ring.visible = true
		var gs: float = 0.64 - 0.46 * ge
		gather_ring.scale = Vector2(gs, gs * 0.5)
		gather_ring.modulate = FxKit.with_a(_main, 0.5 * (0.35 + 0.65 * gk))
		for m in gather_motes:
			var spr: Sprite2D = m["spr"]
			var ang: float = float(m["ang"]) + gk * 1.8 + float(m["ph"])
			var rr: float = lerp(float(m["r0"]), 4.0, ge)
			var sz: float = lerp(2.0, 9.0, gk)
			spr.visible = true
			spr.position = Vector2(cos(ang) * rr, sin(ang) * rr * 0.5 - 6.0)
			spr.scale = Vector2(sz, sz) / float(m["tsz"])
			spr.modulate = FxKit.with_a(_acc.lerp(_hot, gk * 0.5), minf(1.0, gk / 0.16) * (1.0 - FxKit.clamp01((gk - 0.82) / 0.18)))
			spr.rotation = ang
	else:
		charge.visible = false
		gather_ring.visible = false
		for m in gather_motes:
			if m["spr"].visible:
				m["spr"].visible = false
		# ---------- release phase
		var rk: float = tt - GATHER
		# scorch mark
		var sk: float = FxKit.clamp01(rk / 1150.0)
		scorch.visible = sk < 1.0
		if scorch.visible:
			var ss: float = 1.10 + 0.34 * FxKit.ease_out_cubic(FxKit.clamp01(rk / 420.0))
			scorch.scale = Vector2(ss, ss * 0.86)
			scorch.modulate = Color(0.09, 0.035, 0.02, 0.6 * minf(1.0, rk / 100.0) * (1.0 - FxKit.ease_in_out(FxKit.clamp01((sk - 0.45) / 0.55))))
		# warm ground glow
		var gk2: float = FxKit.clamp01(rk / 460.0)
		glow.visible = gk2 < 1.0
		if glow.visible:
			var gsc: float = 1.05 + 0.55 * FxKit.ease_out_cubic(gk2)
			glow.scale = Vector2(gsc, gsc * 0.75)
			glow.modulate = FxKit.with_a(_main, 0.62 * (1.0 - gk2))
		# flame wreath (ring of 14 tongues on the ground)
		var wk: float = FxKit.clamp01(rk / 660.0)
		wreath.visible = wk > 0.0 and wk < 1.0
		if wreath.visible:
			var ws: float = 0.40 + 0.36 * FxKit.ease_out_cubic(wk)
			wreath.scale = Vector2(ws, ws * 0.5)
			wreath.rotation = 0.7 + rk * 0.0011
			wreath.modulate = FxKit.with_a(_acc, 0.94 * minf(1.0, rk / 45.0) * (1.0 - FxKit.ease_in_out(FxKit.clamp01((wk - 0.55) / 0.45))))
		# shockwave 1 (main ring) and two accent pulses
		var k1: float = FxKit.clamp01(rk / 380.0)
		ring_a.visible = k1 < 1.0
		if ring_a.visible:
			var r1: float = lerp(0.34, 1.48, FxKit.ease_out_cubic(k1))
			ring_a.scale = Vector2(r1, r1 * 0.5)
			ring_a.modulate = FxKit.with_a(_main.lerp(_acc, 0.25), 0.95 * (1.0 - k1))
		for p in [[pulse1, 0.0, 420.0, 0.25, 1.30, 0.66], [pulse2, 90.0, 440.0, 0.20, 1.06, 0.5]]:
			var spr2: Sprite2D = p[0]
			var kp: float = (rk - float(p[1])) / float(p[2])
			if kp <= 0.0 or kp >= 1.0:
				spr2.visible = false
			else:
				spr2.visible = true
				var rs: float = BASE_RING * lerp(float(p[3]), float(p[4]), FxKit.ease_out_cubic(kp))
				spr2.scale = Vector2(rs, rs * 0.5)
				spr2.modulate = FxKit.with_a(_acc if spr2 == pulse1 else 0xffe8a0, float(p[5]) * (1.0 - kp))
		# bright core flash at the release point
		var ck: float = FxKit.clamp01(rk / 320.0)
		core_flash.visible = ck < 1.0
		if core_flash.visible:
			var csc: float = 0.9 + 1.3 * FxKit.ease_out_cubic(ck)
			core_flash.scale = Vector2(csc, csc * 0.8)
			core_flash.modulate = FxKit.with_a(_hot, 0.72 * pow(1.0 - ck, 1.4))
		# 12 flame jets thrown outward
		for j in jets:
			var spr3: Sprite2D = j["spr"]
			var jk: float = (rk - float(j["delay"])) / 520.0
			if jk <= 0.0 or jk >= 1.0:
				spr3.visible = false
				continue
			spr3.visible = true
			var je := FxKit.ease_out_cubic(jk)
			var ang2: float = j["ang"]
			var dist: float = 12.0 + 60.0 * je
			spr3.position = Vector2(cos(ang2) * dist, sin(ang2) * dist * 0.55 - 4.0 - 6.0 * sin(PI * jk))
			spr3.rotation = ang2 + PI * 0.5
			var js: float = (0.50 + 0.14 * sin(PI * jk)) * (1.0 - 0.45 * jk)
			spr3.scale = Vector2(js, js * (1.05 - 0.25 * jk))
			var flick: float = 0.82 + 0.18 * sin(rk * 0.045 + ang2 * 3.0)
			spr3.modulate = FxKit.with_a(j["col"], 0.95 * minf(1.0, jk * 9.0) * pow(1.0 - jk, 1.15) * flick)
		# rising embers inside the hit radius
		for e in embers:
			var spr4: Sprite2D = e["spr"]
			var age: float = rk - float(e["delay"])
			if age <= 0.0:
				spr4.visible = false
				continue
			var ek: float = age / float(e["life"])
			if ek >= 1.0:
				spr4.visible = false
				continue
			e["age"] = age
			spr4.visible = true
			var h: float = float(e["vy"]) * age * 0.001
			var wob: float = sin(float(e["ph"]) + age * 0.001 * float(e["wf"])) * 4.0
			spr4.position = Vector2(float(e["ox"]) + wob, float(e["oy"]) - h)
			var esz: float = lerp(float(e["sz0"]), float(e["sz1"]), ek)
			spr4.scale = Vector2(esz, esz) / float(e["tsz"])
			var al: float = 0.95 * minf(1.0, ek / 0.1) * (1.0 - FxKit.clamp01((ek - 0.45) / 0.55))
			al *= 0.62 + 0.38 * sin(age * 0.05 + float(e["ph"]) * 3.0)
			spr4.modulate = FxKit.with_a(e["col"], al)
			spr4.rotation = float(e["ph"]) + age * 0.002

const BASE_RING := 0.46

func _finished(tt: float) -> bool:
	return tt >= DUR
