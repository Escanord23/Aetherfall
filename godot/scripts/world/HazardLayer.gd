extends Node2D
## Draws hazard telegraphs, boss wind-up rings, enemy health bars, spawn portals and door labels.
## World-space overlay above the ground and below the HUD (mirrors the reference `world` graphics layer).

var world = null

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if world == null:
		return
	var t: float = world.now_ms
	# hazards: telegraph ring fills toward the damage moment, then flashes
	for h in world.hazards:
		var x: float = float(h["x"])
		var y: float = float(h["y"])
		var r: float = float(h["r"])
		var t0: float = float(h["t0"])
		var tele: float = float(h["tele"])
		var dmg_dur: float = float(h.get("dmgDur", 170.0))
		var elm := str(h.get("el", "fire"))
		var col: Color = Data.color_of(int(Data.el[elm]["col"]))
		var age := t - t0
		if age < 0.0:
			continue
		if age < tele:
			var k: float = clamp(age / max(1.0, tele), 0.0, 1.0)
			draw_circle(Vector2(x, y), r, Color(col.r, col.g, col.b, 0.10 + 0.14 * k))
			draw_arc(Vector2(x, y), r, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.75), 1.5, true)
			draw_arc(Vector2(x, y), r * k, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.55), 2.0, true)
		elif age < tele + dmg_dur:
			draw_circle(Vector2(x, y), r, Color(col.r, col.g, col.b, 0.45))
			draw_arc(Vector2(x, y), r, 0.0, TAU, 28, Color(1, 1, 1, 0.8), 2.2, true)
		else:
			var k2: float = clamp((age - tele - dmg_dur) / max(1.0, float(h.get("life", 400.0))), 0.0, 1.0)
			draw_arc(Vector2(x, y), r * (0.85 + 0.25 * k2), 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.35 * (1.0 - k2)), 2.0, true)
	# enemies: health bars, wind-up indicators, element markers
	for e in world.enemies:
		if not is_instance_valid(e) or e.dying:
			continue
		var ex: float = e.position.x
		var ey: float = e.position.y
		if e == world.boss:
			continue
		var bw := 44.0 if e.type == "brute" else 28.0
		var by: float = ey - e.r - 12.0
		var bx := ex - bw * 0.5
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, 6), Color(0, 0, 0, 0.72))
		var ew: float = bw * clamp(e.hp / max(1.0, e.max_hp), 0.0, 1.0)
		draw_rect(Rect2(bx, by, ew, 4), Color(1.0, 0.84, 0.29) if e.elite else Color(0.91, 0.27, 0.35))
		draw_rect(Rect2(bx, by, ew, 1.2), Color(1, 1, 1, 0.3))
		draw_circle(Vector2(bx - 4, by + 2), 3.0, Data.color_of(int(Data.el[e.elm]["col"])))
		if e.elite:
			draw_arc(Vector2(ex, ey + 6), e.r + 5.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.29, 0.9), 1.0, true)
		if e.state == "windup":
			var T: Dictionary = Data.types[e.type]
			if T.has("slam"):
				draw_arc(Vector2(ex, ey + 6), float(T["slam"]), 0.0, TAU, 32, Color(1.0, 0.25, 0.25, 0.7), 2.0, true)
			elif T.get("ranged", 0) == 1:
				draw_line(Vector2(ex, ey), Vector2(ex + cos(e.aim) * 70.0, ey + sin(e.aim) * 70.0), Color(1.0, 0.25, 0.25, 0.7), 1.5, true)
			else:
				_draw_countdown(Vector2(ex, ey), e.r + 8.0, t, e.until, e.cd, Color(1.0, 0.4, 0.4, 0.75))
		if t < e.slow_until:
			draw_arc(Vector2(ex, ey + 6), 14.0, 0.0, TAU, 20, Color(Data.color_of(int(Data.el["water"]["col"])), 0.9), 1.0, true)
		if t < e.burn_until:
			draw_circle(Vector2(ex + randf_range(-6.0, 6.0), ey - randf_range(4.0, 12.0)), 2.0, Color(1.0, 0.42, 0.24, 0.8))
	# boss wind-up countdown arcs and core rings (Stage 17 presentation)
	if world.boss != null and is_instance_valid(world.boss) and not world.boss.dying:
		var b = world.boss
		var bxz: float = b.position.x
		var byz: float = b.position.y
		var colb := Color(1.0, 0.6, 0.2, 0.9) if b.type == "ashenwarden" else (Color(0.55, 0.86, 1.0, 0.9) if b.type == "drownedbell" else Color(0.86, 0.55, 1.0, 0.9))
		if b.state == "windup":
			var tmp: float = float(b.until - b.cd) if b.cd > 0.0 else 1.0
			_draw_countdown(Vector2(bxz, byz), b.r + 16.0, t, b.until, b.until, colb, true)
		if b.core_open:
			var pc := fmod(t / 400.0, 1.0)
			draw_arc(Vector2(bxz, byz + 8), 20.0 + pc * 26.0, 0.0, TAU, 24, Color(colb.r, colb.g, colb.b, 0.8 * (1.0 - pc)), 1.8, true)
			draw_circle(Vector2(bxz, byz + 8), 6.0, Color(1, 1, 1, 0.45 + 0.3 * sin(t / 90.0)))
		# warden quench gauge arc
		if b.type == "ashenwarden" and b.wd_quench > 0.0 and b.state != "quench":
			var kq: float = clamp(b.wd_quench / 100.0, 0.0, 1.0)
			draw_arc(Vector2(bxz, byz), b.r + 22.0, -PI * 0.5, -PI * 0.5 + TAU * kq, 40, Color(0.56, 0.91, 1.0, 0.9), 3.0, true)
	# door rectangles and labels
	for d in world.area.get("doors", []):
		var req_ok: bool = (not d.has("req")) or Data.cond_met(d["req"])
		var dc := Color(1.0, 0.95, 0.66, 0.3) if req_ok else Color(1.0, 0.42, 0.42, 0.3)
		draw_rect(Rect2(float(d["x"]) - float(d["w"]) * 0.5, float(d["y"]) - float(d["h"]) * 0.5, float(d["w"]), float(d["h"])), dc)
	if world.world_draw_layer != null:
		pass

func _draw_countdown(pos: Vector2, radius: float, _t: float, _until: float, _cd: float, col: Color, boss: bool = false) -> void:
	# Stage 17: steady outer pulse ring plus a short countdown arc marker (visual only)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)
	draw_arc(pos, radius + 3.0 + pulse * 2.0, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.25 + 0.2 * pulse), 1.4, true)
	var a0 := -PI * 0.5
	draw_arc(pos, radius, a0, a0 + TAU * 0.35, 16, col, 3.0 if boss else 2.0, true)
