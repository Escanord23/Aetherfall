extends CanvasLayer
## Touch controls: virtual joystick on the left, action buttons on the right.
## All coordinates use the 640x360 game viewport so every control stays on screen.

var world = null
var joystick_origin := Vector2(76, 282)
var 	joystick_radius := 56.0
var joystick_touch := -1
var joystick_vec := Vector2.ZERO

func _ready() -> void:
	layer = 15
	_build()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# joystick base
	var base := ColorRect.new()
	base.color = Color(1, 1, 1, 0.22)
	base.position = joystick_origin - Vector2(joystick_radius, joystick_radius)
	base.size = Vector2(joystick_radius * 2, joystick_radius * 2)
	root.add_child(base)
	# action buttons (center x, center y, size, label, action)
	var btns := [
		[580.0, 300.0, 72.0, "ATK", "attack"],
		[504.0, 320.0, 56.0, "DODGE", "dodge"],
		[580.0, 232.0, 56.0, "SPEC", "special"],
		[504.0, 254.0, 56.0, "JUMP", "jump"],
		[580.0, 164.0, 56.0, "ELEM", "switch"],
		[432.0, 292.0, 56.0, "USE", "use"],
		[432.0, 228.0, 56.0, "HEAL", "heal"],
	]
	for b in btns:
		var btn := Button.new()
		btn.text = str(b[3])
		btn.position = Vector2(float(b[0]) - float(b[2]) * 0.5, float(b[1]) - float(b[2]) * 0.5)
		btn.size = Vector2(float(b[2]), float(b[2]))
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 10)
		var action: String = str(b[4])
		btn.pressed.connect(func(): _press_action(action))
		root.add_child(btn)

func _press_action(action: String) -> void:
	if world == null or world.player == null:
		return
	if world.ui_open:
		return
	match action:
		"attack": world.player.queued["attack"] = true
		"dodge": world.player.queued["dodge"] = true
		"special": world.player.queued["special"] = true
		"jump": world.player.queued["jump"] = true
		"switch": world.player.queued["switch"] = (world.player.el_idx + 1) % 4
		"heal": world.player.use_potion()
		"use":
			if world.near != null:
				world.interact_near()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if joystick_touch == -1 and event.position.x < 260.0:
				joystick_touch = event.index
				joystick_origin = event.position
				_update_joystick(event.position)
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_vec = Vector2.ZERO
				joystick_origin = Vector2(76, 282)
				if world != null:
					world.joystick_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			_update_joystick(event.position)

func _update_joystick(pos: Vector2) -> void:
	var v := (pos - joystick_origin)
	if v.length() > joystick_radius:
		v = v.normalized() * joystick_radius
	joystick_vec = v / joystick_radius
	if world != null:
		world.joystick_vec = joystick_vec
