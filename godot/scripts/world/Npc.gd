extends CharacterBody2D
## Npc: wandering villager with a name label and speech bubbles (Stage 18 routines included in a light form).

var world = null
var npc_id := "maren"
var display_name := "Elder Maren"
var spot := Vector2.ZERO
var home := Vector2.ZERO
var sp := 20.0
var leash := 34.0
var hyper := false
var patrol := false
var read_act := false
var work_act := false
var state := "idle"
var next_at := 0.0
var tx := 0.0
var ty := 0.0
var flip := false
var ph := 0.0
var last_x := 0.0
var last_y := 0.0
var stuck := 0.0
var wp := 0
var look_at := 0.0
var bark_at := 0.0
var bark_i := 0
var bub_until := 0.0
var bub_t0 := 0.0
var routine_next := 0.0
var going := false
var hammer_at := 0.0
var sprite: Sprite2D
var shadow: Sprite2D
var label: Label
var bubble: Label
var foot := 37.0

func setup(w, id: String, px: float, py: float, nm: String) -> void:
	world = w
	npc_id = id
	display_name = nm
	home = Vector2(px, py)
	position = home
	spot = Vector2(px, py)
	ph = randf() * TAU
	var cfg: Dictionary = Data.NPC_BASE.get(id, {})
	sp = float(cfg.get("sp", 20.0))
	leash = float(cfg.get("leash", 30.0))
	hyper = bool(cfg.get("hyper", 0))
	patrol = bool(cfg.get("patrol", 0))
	read_act = bool(cfg.get("read", 0))
	work_act = bool(cfg.get("work", 0))
	foot = float(Data.NPC_FOOT.get(id, 37))
	var rt = Data.routines.get(id, null)
	if rt != null and rt.has("spot"):
		spot = Vector2(rt["spot"][0], rt["spot"][1])
	collision_layer = 8
	# Stage 39 correction: villagers collide with walls, Ayla and enemies.
	# Stage 43 polish: villagers no longer collide with Ayla, so they cannot be
	# pushed or dragged along with her; Ayla walks around them instead.
	collision_mask = 2 | 4
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	# The 32x40 art has its feet at position.y + 3 (sprite offset -foot); the
	# collider sits on those feet, not 12 px below them.
	shape.radius = 7.0
	cs.shape = shape
	cs.position = Vector2.ZERO
	add_child(cs)
	shadow = Sprite2D.new()
	shadow.texture = Data.tex("lf_soft")
	shadow.scale = Vector2(0.42, 0.18)
	shadow.modulate = Color(0.06, 0.1, 0.08, 0.5)
	shadow.position = Vector2(0, 0)
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = Data.tex("npc_" + id)
	sprite.centered = false
	sprite.offset = Vector2(-16, -foot)
	add_child(sprite)
	label = Label.new()
	label.text = nm
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	label.position = Vector2(-60, -64)
	label.size = Vector2(120, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	bubble = Label.new()
	bubble.add_theme_font_size_override("font_size", 9)
	bubble.add_theme_color_override("font_color", Color(1.0, 0.89, 0.48))
	bubble.add_theme_stylebox_override("normal", _bubble_style())
	bubble.position = Vector2(-70, -84)
	bubble.size = Vector2(140, 18)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.visible = false
	add_child(bubble)
	next_at = world.now_ms + 600.0 + randf() * 2500.0
	bark_at = world.now_ms + 3000.0
	routine_next = world.now_ms + 8000.0 + randf() * 6000.0
	last_x = px
	last_y = py

func _bubble_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.086, 0.17, 0.93)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb

func say(txt: String, ms: float = 2200.0) -> void:
	bubble.text = txt
	# Stage 45: size the speech bubble to its text so long barks never spill out.
	# Wide text is kept within 208 px and wrapped onto more lines instead of clipping.
	var f: Font = bubble.get_theme_font("font")
	var bw := 150.0
	var bh := 18.0
	if f != null:
		var tw: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9).x + 20.0
		bw = clampf(tw, 64.0, 208.0)
		if tw > 208.0:
			bh = maxf(18.0, f.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, bw - 10.0, 9).y + 8.0)
	bubble.size = Vector2(bw, bh)
	# the Label may grow to its wrapped minimum height; anchor the bottom edge above the name
	bubble.position = Vector2(-bw * 0.5, -66.0 - bubble.size.y)
	bubble.visible = true
	bub_t0 = world.now_ms
	bub_until = world.now_ms + ms

func _pick() -> void:
	var ang := randf() * TAU
	var r := 8.0 + randf() * leash
	tx = clamp(home.x + cos(ang) * r, 20.0, world.area_w - 20.0)
	ty = clamp(home.y + sin(ang) * r * 0.7, 30.0, world.area_h - 30.0)

func step(delta_ms: float) -> void:
	var t: float = world.now_ms
	var p = world.player
	if p == null:
		return
	var dv: Vector2 = p.position - position
	var d := dv.length()
	var dx := dv.x
	var near := d < 74.0
	var mv := false
	var vt := Vector2.ZERO
	var hop := 0.0
	if near and state != "chat":
		state = "chat"
		look_at = t + 600.0
		if t > bark_at and d < 66.0:
			bark_at = t + 16000.0 + randf() * 14000.0
			say(Data.npc_bark(npc_id, bark_i), 2800.0)
			bark_i += 1
	if state == "chat":
		flip = dx < 0.0
		if hyper:
			hop = 1.0
		if not near and t > look_at:
			state = "idle"
			next_at = t + 500.0 + randf() * 1500.0
	elif state == "idle":
		if patrol and int(t / 900.0 + ph) % 3 == 0 and t > look_at:
			flip = not flip
			look_at = t + 880.0
		if work_act and t > hammer_at and randf() < 0.015:
			hammer_at = t + 650.0
			world.sparks(position.x + (-12.0 if flip else 12.0), position.y - 10.0, 0xffb347, 5, 26.0)
		if t > next_at:
			var r := randf()
			if r < 0.5:
				_pick()
				if patrol:
					var pts := [[-1.0, 0.0], [1.0, 0.0], [0.0, 0.6]]
					var q: Array = pts[wp % 3]
					wp += 1
					tx = home.x + q[0] * leash
					ty = home.y + q[1] * leash
				state = "walk"
				stuck = 0.0
				going = false
			elif r < 0.78:
				state = "emote"
				next_at = t + 2000.0
			else:
				next_at = t + 1500.0 + randf() * 3500.0
		elif not going and spot != home and t > routine_next and d > 110.0 and t > next_at + 300.0:
			# Stage 18 routine: walk to the routine spot, play the bubble, then wander back later
			routine_next = t + 14000.0
			tx = spot.x
			ty = spot.y
			going = true
			state = "walk"
			stuck = 0.0
	elif state == "emote":
		if t > next_at:
			state = "idle"
			next_at = t + 800.0 + randf() * 2500.0
	elif state == "walk":
		var ax := tx - position.x
		var ay := ty - position.y
		var l := sqrt(ax * ax + ay * ay)
		if l < 3.0:
			_done_walk(t)
		else:
			vt = Vector2(ax / l, ay / l) * sp
			mv = true
			if abs(vt.x) > 0.1:
				flip = vt.x < 0.0
			if Vector2(position.x - last_x, position.y - last_y).length() < 0.2 * sp * delta_ms / 1000.0:
				stuck += delta_ms
			else:
				stuck = 0.0
			last_x = position.x
			last_y = position.y
			if stuck > 500.0:
				_done_walk(t)
	if mv and abs(vt.x) > 0.1:
		flip = vt.x < 0.0
	velocity = vt
	move_and_slide()
	# Stage 39: villagers stay inside the area like Ayla (and slide along its objects).
	var pb: Rect2 = world.play_bounds
	position.x = clamp(position.x, pb.position.x + 20.0, pb.end.x - 20.0)
	position.y = clamp(position.y, pb.position.y + 30.0, pb.end.y - 30.0)
	z_index = 500 + int(clamp(position.y - 12.0, -3900.0, 3500.0))
	# visuals
	var ts: float = t / 1000.0
	var bob := 0.0
	var sy := 1.0 + sin(ts * 2.2 + ph) * 0.018
	var sx := 1.0 - sin(ts * 2.2 + ph) * 0.008
	var rot := 0.0
	if mv:
		var f: float = min(sp / 22.0, 2.2)
		bob = -abs(sin(ts * 7.0 * f + ph)) * 1.0
		rot = sin(ts * 7.0 * f + ph) * 0.05
		sy = 1.0 + sin(ts * 14.0 * f) * 0.02
	if hop > 0.0:
		bob = -abs(sin(ts * 6.0 + ph)) * 2.5
	if read_act and state == "idle":
		rot = sin(ts * 0.9) * 0.025
	if hammer_at > 0.0 and hammer_at - t < 280.0 and hammer_at > t:
		pass
	if state == "emote":
		bob = -abs(sin(ts * 8.0)) * 0.6
	bob = min(0.0, bob)
	sprite.position = Vector2(0, bob)
	sprite.scale = Vector2(sx, sy)
	sprite.rotation = rot
	sprite.flip_h = not flip   # art faces left by default
	label.position = Vector2(-60, -64 + bob)
	if bub_until > t:
		bubble.visible = true
		var k: float = min(1.0, (t - bub_t0) / 160.0)
		var fade: float = min(1.0, (bub_until - t) / 300.0)
		bubble.modulate.a = fade
		# Stage 45: the bubble position (and its wrapped height) is set in say();
		# never reset it here or long barks sink onto the name label.
	else:
		bubble.visible = false

func _done_walk(t: float) -> void:
	state = "idle"
	if going:
		going = false
		if position.distance_to(spot) < 20.0:
			state = "emote"
			next_at = t + 2600.0
			var rt = Data.routines.get(npc_id, null)
			if rt != null:
				say(str(rt.get("bubble", "")), 2600.0)
	next_at = t + 1200.0 + randf() * 3800.0
