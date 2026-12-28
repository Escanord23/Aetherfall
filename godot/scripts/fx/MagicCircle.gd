extends Node2D
## Stage 40: elemental transformation magic circle (restored and expanded).
##
## World.element_switch_fx() adds one circle under fx_layer whenever Ayla
## changes emblem. World keeps the live circle and calls retarget() on repeated
## switches, so effects cross-fade instead of stacking or getting stuck.
##
## Art layers (all tinted per element at runtime):
##   mfx_border   circular magical border with ticks and cardinal marks (slow spin)
##   mfx_runes    12 ancient runes spinning fast during activation (negative spin)
##   mfx_core     hexagram, spokes and centre star (counter spin)
##   emb_core_<e> the element sigil in the middle
##   emb_ring     ground pulses (element-specific count and delays)
##   lf_glow / fx_pillar / fx_ring_soft  transformation aura around Ayla
##   mote pool    rising / orbiting elemental energy (fixed size, reused)
##
## Timeline: appear (0-200 ms) -> activate/peak (200-520 ms) -> settle (520-900)
## -> fade (900-1500 ms) -> free. The circle follows Ayla's ground point and
## sorts on the ground plane (absolute z 499, below every y-sorted character).

const FxKit = preload("res://scripts/fx/FxKit.gd")

const DUR := 1500.0
const APPEAR := 200.0
const PEAK := 520.0
const SETTLE := 900.0
const GROUND_OFFSET := 16.6
const BASE := 0.46      # 256 px art -> ~118 px wide circle
const FLAT := 0.5       # ground ellipse squash
const MAX_MOTES := 12
const MOTES := {
	"fire": 12,
	"water": 10,
	"earth": 11,
	"wind": 11,
}
# main ring colour, accent/energy colour, glow colour (hex) per element
const STYLE := {
	"fire": {"main": 0xff6a3d, "acc": 0xffc15a, "glow": 0xff9a3d},
	"water": {"main": 0x4aa8ff, "acc": 0x8ff0ff, "glow": 0x6ec6ff},
	"earth": {"main": 0xc8a15a, "acc": 0x8fdc5c, "glow": 0xb6d36a},
	"wind": {"main": 0x8fe8e0, "acc": 0xe6ffff, "glow": 0xaef4ee},
}
# ground pulse rings: [delay_ms, r0, r1, alpha, dur_ms]
const PULSES := {
	"fire": [[0.0, 0.55, 1.40, 0.55, 460.0], [90.0, 0.35, 1.15, 0.45, 420.0]],
	"water": [[0.0, 0.55, 1.35, 0.50, 520.0], [140.0, 0.30, 1.10, 0.45, 620.0], [320.0, 0.30, 1.00, 0.35, 620.0]],
	"earth": [[0.0, 0.45, 1.25, 0.60, 480.0], [80.0, 0.30, 0.95, 0.45, 420.0]],
	"wind": [[0.0, 0.55, 1.35, 0.50, 520.0], [120.0, 0.30, 1.00, 0.30, 520.0]],
}

var world = null
var player = null
var el := "fire"
var t := 0.0
var done := false
var layer_kind := "magic_circle"

var _to_main := Color.WHITE
var _to_acc := Color.WHITE
var _to_glow := Color.WHITE
var _cur_main := Color.WHITE
var _cur_acc := Color.WHITE
var _cur_glow := Color.WHITE
var _from_main := Color.WHITE
var _from_acc := Color.WHITE
var _from_glow := Color.WHITE
var _blend := 1.0

var shade: Sprite2D
var glow: Sprite2D
var border: Sprite2D
var flash: Sprite2D
var runes: Sprite2D
var core: Sprite2D
var sigil: Sprite2D
var pulses: Array = []
var pillar: Sprite2D
var aura: Sprite2D
var body_glow: Sprite2D
var motes: Array = []
var _mote_i := 0
var _emit_left := 0
var _emit_at := 0.0
var _rot_b := 0.0
var _rot_r := 0.0
var _rot_c := 0.0
var _add_mat: CanvasItemMaterial
var _alpha_curves := {}
var _rng := RandomNumberGenerator.new()

func setup(w, p, elm: String) -> void:
	world = w
	player = p
	el = elm if STYLE.has(elm) else "fire"
	_rng.seed = 4099 + hash(el)
	_set_target(el)
	_cur_main = _to_main
	_cur_acc = _to_acc
	_cur_glow = _to_glow
	_from_main = _cur_main
	_from_acc = _cur_acc
	_from_glow = _cur_glow
	_blend = 1.0
	_alpha_curves = {
		"appear": FxKit.curve([[0.0, 0.0], [0.45, 0.9], [1.0, 1.0]]),
		"fade": FxKit.curve([[0.0, 1.0], [0.35, 0.86], [0.7, 0.45], [1.0, 0.0]]),
		"flash": FxKit.curve([[0.0, 0.0], [0.28, 1.0], [0.6, 0.55], [1.0, 0.0]]),
		"pillar": FxKit.curve([[0.0, 0.0], [0.18, 1.0], [0.55, 0.72], [1.0, 0.0]]),
	}

func _set_target(elm: String) -> void:
	var st: Dictionary = STYLE.get(elm, STYLE["fire"])
	_to_main = FxKit.hex(int(st["main"]))
	_to_acc = FxKit.hex(int(st["acc"]))
	_to_glow = FxKit.hex(int(st["glow"]))

func is_alive() -> bool:
	return not done

func _ready() -> void:
	_add_mat = FxKit.add_mat()
	# sorted on the ground plane, below every y-sorted character
	z_index = FxKit.rel_z(world.fx_layer if world != null else null, FxKit.GROUND_ABS_Z)
	_build()
	_emit_left = int(MOTES.get(el, 12))
	_emit_at = 30.0

func _mk(key: String, tint: Color, add: bool) -> Sprite2D:
	var tex: Texture2D = Data.tex(key)
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.modulate = tint
	if add:
		s.material = _add_mat
	add_child(s)
	return s

func _build() -> void:
	shade = _mk("emb_disc", Color(0.0, 0.0, 0.0, 0.0), false)
	glow = _mk("emb_glow", FxKit.with_a(_cur_glow, 0.0), true)
	border = _mk("mfx_border", FxKit.with_a(_cur_main, 0.0), true)
	flash = _mk("mfx_border", FxKit.with_a(_cur_acc.lightened(0.5), 0.0), true)
	runes = _mk("mfx_runes", FxKit.with_a(_cur_acc, 0.0), true)
	core = _mk("mfx_core", FxKit.with_a(_cur_main.lightened(0.35), 0.0), true)
	sigil = _mk("emb_core_" + el, FxKit.with_a(_cur_acc, 0.0), true)
	for i in 4:
		var p := _mk("emb_ring", FxKit.with_a(_cur_acc, 0.0), true)
		if p != null:
			p.visible = false
		pulses.append(p)
	# transformation aura around Ayla, drawn in the character depth layer
	pillar = _mk("fx_pillar", Color.WHITE, true)
	aura = _mk("fx_ring_soft", Color.WHITE, true)
	body_glow = _mk("emb_glow", Color.WHITE, true)
	for n in [pillar, aura, body_glow]:
		if n != null:
			n.visible = false
	if pillar != null:
		pillar.centered = false
		pillar.offset = Vector2(-32.0, -128.0)
	# mote pool: fixed size, reused for every switch and retarget
	for i in MAX_MOTES:
		var m := _mk("emb_dot", Color(1, 1, 1, 0), true)
		if m == null:
			continue
		m.visible = false
		motes.append({
			"spr": m, "active": false, "age": 0.0, "life": 600.0, "ox": 0.0, "oy": 0.0, "h": 0.0,
			"vy": 40.0, "wob": 0.0, "wf": 1.0, "ph": 0.0, "sz0": 7.0, "sz1": 2.0, "a0": 0.9,
			"fl": 0, "orbit": false, "ang": 0.0, "w": 0.0, "rad": 20.0, "rad1": 8.0, "col": Color.WHITE,
			"tsz": 32.0, "vr": 0.0,
		})

func retarget(elm: String) -> void:
	if done:
		return
	# continue from what is on screen right now: the colour cross-fades, so
	# rapid switching never pops and never creates a second circle.
	_from_main = _cur_main
	_from_acc = _cur_acc
	_from_glow = _cur_glow
	el = elm if STYLE.has(elm) else "fire"
	_set_target(el)
	_blend = 0.0
	t = 0.0
	if sigil != null:
		sigil.texture = Data.tex("emb_core_" + el)
	for m in motes:
		m["active"] = false
		if m["spr"] != null:
			m["spr"].visible = false
	_mote_i = 0
	_emit_left = int(MOTES.get(el, 12))
	_emit_at = 30.0

# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	if done or player == null or not is_instance_valid(player):
		return
	if not is_inside_tree() or player.dead:
		_finish()
		return
	var dms: float = minf(delta * 1000.0, 60.0)
	t += dms
	var dt := dms / 1000.0
	# follow Ayla's ground point (shadow centre of the hero frame)
	position = player.position + Vector2(0.0, GROUND_OFFSET)
	# colour cross-fade after a retarget
	if _blend < 1.0:
		_blend = minf(1.0, _blend + dms / 220.0)
		var b := FxKit.ease_out_cubic(_blend)
		_cur_main = _from_main.lerp(_to_main, b)
		_cur_acc = _from_acc.lerp(_to_acc, b)
		_cur_glow = _from_glow.lerp(_to_glow, b)
	_pose(dt)
	_tick_motes(dms)
	if t >= DUR:
		_finish()

func _pose(dt: float) -> void:
	var s := 1.0
	var a := 1.0
	if t < APPEAR:
		var k: float = t / APPEAR
		s = 0.40 + 0.60 * FxKit.ease_out_cubic(k)
		a = float(_alpha_curves["appear"].sample(k))
	elif t < PEAK:
		s = 1.0 + 0.14 * FxKit.ease_out_cubic((t - APPEAR) / (PEAK - APPEAR))
	elif t < SETTLE:
		s = 1.14 - 0.10 * FxKit.ease_in_out((t - PEAK) / (SETTLE - PEAK))
	else:
		var kf: float = FxKit.clamp01((t - SETTLE) / (DUR - SETTLE))
		s = 1.04 - 0.04 * kf
		a = float(_alpha_curves["fade"].sample(kf))
	var act: float = FxKit.clamp01((t - 60.0) / 300.0)
	var boost: float = exp(-t / 320.0)
	var flash_k: float = float(_alpha_curves["flash"].sample(FxKit.clamp01((t - 110.0) / 460.0)))
	# rotation: symbols spin up on activation, then drift slowly
	_rot_b += dt * (0.35 + 1.3 * boost)
	_rot_r += dt * (0.85 + 4.4 * boost)
	_rot_c -= dt * (0.5 + 5.2 * boost)
	var bs: float = BASE * s
	if border != null:
		border.scale = Vector2(bs, bs * FLAT)
		border.rotation = _rot_b
		border.modulate = FxKit.with_a(_cur_main, a * 0.96)
	if flash != null:
		flash.scale = Vector2(bs * 1.015, bs * 1.015 * FLAT)
		flash.rotation = _rot_b
		flash.modulate = FxKit.with_a(_cur_acc.lerp(Color.WHITE, 0.45), a * flash_k)
	if runes != null:
		runes.scale = Vector2(bs * 0.985, bs * 0.985 * FLAT)
		runes.rotation = -_rot_r
		runes.modulate = FxKit.with_a(_cur_acc, a * (0.80 + 0.20 * act))
	if core != null:
		var cs: float = bs * 0.92 * (0.86 + 0.14 * FxKit.ease_out_cubic(act))
		core.scale = Vector2(cs, cs * FLAT)
		core.rotation = _rot_c
		core.modulate = FxKit.with_a(_cur_main.lerp(_cur_acc, 0.35).lightened(0.2), a * act * 0.92)
	if sigil != null:
		var ss: float = bs * 0.62 * (0.55 + 0.45 * FxKit.ease_out_cubic(FxKit.clamp01((t - 80.0) / 300.0)))
		sigil.scale = Vector2(ss, ss * FLAT)
		sigil.rotation = _rot_c * 0.6
		sigil.modulate = FxKit.with_a(_cur_acc, a * act * (0.78 + 0.22 * sin(t / 85.0)))
	if glow != null:
		var gs: float = 1.05 * (0.9 + 0.2 * s)
		glow.scale = Vector2(gs, gs * FLAT)
		glow.modulate = FxKit.with_a(_cur_glow, a * (0.20 + 0.34 * act + 0.30 * boost * act))
	if shade != null:
		shade.scale = Vector2(0.96 * s, 0.96 * s * FLAT)
		shade.modulate = Color(0.0, 0.0, 0.0, a * (0.16 + 0.24 * act))
	# ground pulses (element-specific)
	var cfg: Array = PULSES.get(el, PULSES["fire"])
	for i in pulses.size():
		var p: Sprite2D = pulses[i]
		if p == null:
			continue
		if i >= cfg.size():
			p.visible = false
			continue
		var pc: Array = cfg[i]
		var kp: float = (t - float(pc[0])) / float(pc[4])
		if kp <= 0.0 or kp >= 1.0:
			p.visible = false
			continue
		p.visible = true
		var e := FxKit.ease_out_cubic(kp)
		var rs: float = BASE * lerp(float(pc[1]), float(pc[2]), e)
		p.scale = Vector2(rs, rs * FLAT)
		p.modulate = FxKit.with_a(_cur_acc.lerp(_cur_main, 0.3), a * float(pc[3]) * (1.0 - kp))
	# ---- transformation effect around Ayla (character depth layer)
	var root_abs: int = int(world.fx_layer.z_index) + z_index
	var front_rel: int = player.z_index + 1 - root_abs
	for n in [pillar, aura, body_glow]:
		if n != null:
			n.z_index = front_rel
	if pillar != null:
		var pk: float = FxKit.clamp01((t - 90.0) / 620.0)
		pillar.visible = pk > 0.0 and pk < 1.0
		if pillar.visible:
			var pe := FxKit.ease_out_cubic(pk)
			pillar.position = Vector2(0.0, -8.0)
			pillar.scale = Vector2(0.62 + 0.34 * pe, 0.55 + 0.35 * pe)
			pillar.modulate = FxKit.with_a(_cur_acc.lerp(_cur_main, 0.25), a * float(_alpha_curves["pillar"].sample(pk)) * 0.72)
	if aura != null:
		var ak: float = FxKit.clamp01(t / 480.0)
		aura.visible = ak < 1.0
		if aura.visible:
			aura.position = Vector2(0.0, -GROUND_OFFSET)
			var asc_: float = 0.30 + 0.85 * FxKit.ease_out_cubic(ak)
			aura.scale = Vector2(asc_, asc_)
			aura.modulate = FxKit.with_a(_cur_acc, a * (1.0 - ak) * 0.76)
	if body_glow != null:
		var bk: float = FxKit.clamp01(t / 420.0)
		body_glow.visible = bk < 1.0
		if body_glow.visible:
			body_glow.position = Vector2(0.0, -GROUND_OFFSET)
			var bsc: float = 0.55 + 0.75 * FxKit.ease_out_cubic(bk)
			body_glow.scale = Vector2(bsc, bsc)
			body_glow.modulate = FxKit.with_a(_cur_main.lerp(Color.WHITE, 0.25), a * (1.0 - bk) * (0.55 + 0.3 * boost))
	# emit energy motes in a short burst
	if _emit_left > 0 and t >= _emit_at and t < 620.0:
		var guard := 3
		while _emit_left > 0 and t >= _emit_at and guard > 0:
			_emit_mote()
			_emit_left -= 1
			_emit_at += 20.0
			guard -= 1

func _emit_mote() -> void:
	if motes.is_empty():
		return
	var m: Dictionary = motes[_mote_i % motes.size()]
	_mote_i += 1
	var spr: Sprite2D = m["spr"]
	if spr == null:
		return
	var rnd := _rng.randf()
	var key := "emb_dot"
	var add := true
	var col := _cur_main
	var sz0 := 7.0
	var sz1 := 2.0
	var life := 800.0
	var vy := 55.0
	var wob := 5.0
	var wf := 3.5
	var a0 := 0.92
	var fl := 1
	var orbit := false
	var vr := 0.0
	match el:
		"fire":
			if rnd < 0.6:
				life = 800.0 + _rng.randf() * 450.0
				vy = 46.0 + _rng.randf() * 48.0
				wob = 4.0 + _rng.randf() * 5.0
				wf = 3.0 + _rng.randf() * 3.0
				sz0 = 8.0 + _rng.randf() * 3.0
				sz1 = 2.5
				col = _cur_main.lerp(_cur_acc, _rng.randf())
			else:
				key = "emb_star"
				life = 340.0 + _rng.randf() * 240.0
				vy = 95.0 + _rng.randf() * 60.0
				wob = 2.0
				wf = 9.0
				sz0 = 7.0 + _rng.randf() * 3.0
				sz1 = 1.5
				col = _cur_acc
				vr = (_rng.randf() - 0.5) * 8.0
		"water":
			if rnd < 0.6:
				key = "emb_bubble"
				add = false
				life = 1000.0 + _rng.randf() * 400.0
				vy = 22.0 + _rng.randf() * 26.0
				wob = 4.0 + _rng.randf() * 4.0
				wf = 2.5 + _rng.randf() * 2.0
				sz0 = 7.0 + _rng.randf() * 4.0
				sz1 = 9.0 + _rng.randf() * 3.0
				col = _cur_acc
				a0 = 0.85
				fl = 0
			else:
				life = 520.0
				vy = 120.0 + _rng.randf() * 40.0
				wob = 1.0
				wf = 4.0
				sz0 = 6.0
				sz1 = 3.0
				col = _cur_main.lerp(_cur_acc, 0.5)
				a0 = 0.9
				fl = 0
		"earth":
			if rnd < 0.55:
				key = "emb_leaf"
				add = false
				life = 1100.0 + _rng.randf() * 500.0
				vy = 20.0 + _rng.randf() * 24.0
				wob = 7.0 + _rng.randf() * 7.0
				wf = 2.0 + _rng.randf() * 2.0
				sz0 = 9.0 + _rng.randf() * 4.0
				sz1 = 7.0
				col = _cur_acc.lerp(FxKit.hex(0xc9ec6a), _rng.randf())
				a0 = 0.95
				fl = 0
				vr = (_rng.randf() - 0.5) * 4.0
			else:
				key = "emb_diamond"
				add = false
				life = 800.0 + _rng.randf() * 400.0
				vy = 30.0 + _rng.randf() * 30.0
				wob = 3.0
				wf = 4.0
				sz0 = 4.0 + _rng.randf() * 3.0
				sz1 = 1.5
				col = _cur_main.lerp(Color.WHITE, 0.25)
				a0 = 0.9
				fl = 0
				vr = (_rng.randf() - 0.5) * 3.0
		_:
			orbit = rnd < 0.5
			if orbit:
				key = "emb_streak"
				life = 700.0 + _rng.randf() * 300.0
				vy = 30.0 + _rng.randf() * 25.0
				sz0 = 22.0
				sz1 = 14.0
				col = _cur_acc
				a0 = 0.8
				fl = 0
			else:
				key = "emb_star"
				life = 600.0 + _rng.randf() * 350.0
				vy = 40.0 + _rng.randf() * 35.0
				wob = 6.0
				wf = 4.0
				sz0 = 7.0 + _rng.randf() * 3.0
				sz1 = 2.0
				col = _cur_acc.lerp(_cur_main, 0.4)
				a0 = 0.9
				fl = 0
	var tex: Texture2D = Data.tex(key)
	if tex == null:
		return
	spr.texture = tex
	spr.material = _add_mat if add else null
	spr.visible = true
	var ang := _rng.randf() * TAU
	var rad := (0.22 + 0.6 * _rng.randf()) * 36.0
	m["active"] = true
	m["age"] = 0.0
	m["life"] = life
	m["ox"] = cos(ang) * rad
	m["oy"] = sin(ang) * rad * FLAT
	m["h"] = 0.0
	m["vy"] = vy
	m["wob"] = wob
	m["wf"] = wf
	m["ph"] = _rng.randf() * TAU
	m["sz0"] = sz0
	m["sz1"] = sz1
	m["a0"] = a0
	m["fl"] = fl
	m["orbit"] = orbit
	m["ang"] = ang
	m["w"] = 3.2 + _rng.randf() * 1.6
	m["rad"] = rad
	m["rad1"] = rad * 0.35
	m["col"] = col
	m["tsz"] = float(tex.get_width())
	m["vr"] = vr

func _tick_motes(dms: float) -> void:
	var dt := dms / 1000.0
	# motes sit on the character depth layer so they pass behind Ayla from above
	# and in front of her from below, and fade with the circle
	var root_abs: int = int(world.fx_layer.z_index) + z_index
	var mz: int = max(1, player.z_index - root_abs)
	for m in motes:
		var spr: Sprite2D = m["spr"]
		if spr == null:
			continue
		if not m["active"]:
			continue
		m["age"] = float(m["age"]) + dms
		var k: float = float(m["age"]) / float(m["life"])
		if k >= 1.0:
			m["active"] = false
			spr.visible = false
			continue
		var lx := 0.0
		var ly := 0.0
		var h: float = float(m["h"]) + float(m["vy"]) * dt
		m["h"] = h
		var rot := float(m["spr"].rotation) + float(m["vr"]) * dt
		if bool(m["orbit"]):
			var ang: float = float(m["ang"]) + float(m["w"]) * dt
			m["ang"] = ang
			var rr: float = lerp(float(m["rad"]), float(m["rad1"]), k)
			lx = cos(ang) * rr
			ly = sin(ang) * rr * FLAT - 14.0
			rot = ang + PI * 0.5
		else:
			lx = float(m["ox"]) + sin(float(m["ph"]) + float(m["age"]) * 0.001 * float(m["wf"])) * float(m["wob"])
			ly = float(m["oy"])
		var al: float = float(m["a0"]) * minf(1.0, k / 0.12) * (1.0 - maxf(0.0, k - 0.45) / 0.55)
		if int(m["fl"]) != 0:
			al *= 0.65 + 0.35 * sin(float(m["age"]) * 0.05 + float(m["ph"]) * 3.0)
		var sz: float = lerp(float(m["sz0"]), float(m["sz1"]), k)
		spr.position = Vector2(lx, ly - h)
		spr.rotation = rot
		spr.scale = Vector2(sz, sz) / float(m["tsz"])
		spr.modulate = FxKit.with_a(m["col"], al)
		spr.z_index = mz

func _finish() -> void:
	if done:
		return
	done = true
	if world != null and is_instance_valid(world) and world.get("magic_circle") == self:
		world.magic_circle = null
	queue_free()
