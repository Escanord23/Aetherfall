extends CanvasLayer
## Touch controls: virtual joystick on the left, action buttons on the right.
## All coordinates use the 640x360 game viewport so every control stays on screen.
## True multitouch: each finger is tracked by its touch index. The joystick and
## action buttons never share a touch, and releasing one finger does not cancel
## another active control.

var world = null
var joystick_origin := Vector2(76, 282)
var joystick_radius := 56.0
var joystick_touch := -1
var joystick_vec := Vector2.ZERO

# button definitions: [cx, cy, size, label, action]
var _button_defs := [
	[576.0, 296.0, 76.0, "ATK", "attack"],
	[496.0, 320.0, 60.0, "DODGE", "dodge"],
	[576.0, 224.0, 60.0, "SPEC", "special"],
	[496.0, 248.0, 60.0, "JUMP", "jump"],
	[576.0, 152.0, 60.0, "ELEM", "switch"],
	[424.0, 292.0, 60.0, "USE", "use"],
	[424.0, 224.0, 60.0, "HEAL", "heal"],
]
# each entry: {rect: Rect2, action: String, node: Button}
var buttons: Array = []
# touch index -> action (action buttons currently held)
var button_touches: Dictionary = {}
# desktop mouse held action button (for mouse testing), separate from touch
var mouse_held_action := ""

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
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)
	# action buttons (visuals kept identical; input handled manually for multitouch)
	for b in _button_defs:
		var btn := Button.new()
		btn.text = str(b[3])
		var sz := float(b[2])
		btn.position = Vector2(float(b[0]) - sz * 0.5, float(b[1]) - sz * 0.5)
		btn.size = Vector2(sz, sz)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 10)
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var action: String = str(b[4])
		var rect := Rect2(Vector2(float(b[0]) - sz * 0.5, float(b[1]) - sz * 0.5), Vector2(sz, sz))
		buttons.append({"rect": rect, "action": action, "node": btn})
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

func _set_button_visual(action: String, pressed: bool) -> void:
	for b in buttons:
		if str(b["action"]) == action and is_instance_valid(b["node"]):
			var btn: Button = b["node"]
			if pressed:
				btn.modulate = Color(0.7, 1.0, 0.7, 1.0)
			else:
				btn.modulate = Color(1, 1, 1, 1)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# Joystick: only claim touches that start in the left zone, and only
			# when no joystick touch is already active.
			if joystick_touch == -1 and event.position.x < 260.0:
				joystick_touch = event.index
				joystick_origin = event.position
				_update_joystick(event.position)
			else:
				# Action buttons: find the button whose rect contains the touch.
				# Do not let a button already held by another finger re-trigger.
				for b in buttons:
					var rect: Rect2 = b["rect"]
					if not rect.has_point(event.position):
						continue
					var action: String = str(b["action"])
					if button_touches.values().has(action):
						break
					button_touches[event.index] = action
					_press_action(action)
					_set_button_visual(action, true)
					break
		else:
			# Release handling is per touch index: one finger releasing must not
			# affect any other active control.
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_vec = Vector2.ZERO
				joystick_origin = Vector2(76, 282)
				if world != null:
					world.joystick_vec = Vector2.ZERO
			if button_touches.has(event.index):
				var action: String = str(button_touches[event.index])
				button_touches.erase(event.index)
				_set_button_visual(action, false)
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			_update_joystick(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				for b in buttons:
					var rect: Rect2 = b["rect"]
					if not rect.has_point(event.position):
						continue
					var action: String = str(b["action"])
					mouse_held_action = action
					_press_action(action)
					_set_button_visual(action, true)
					break
			else:
				if mouse_held_action != "":
					_set_button_visual(mouse_held_action, false)
					mouse_held_action = ""

func _update_joystick(pos: Vector2) -> void:
	var v := (pos - joystick_origin)
	if v.length() > joystick_radius:
		v = v.normalized() * joystick_radius
	joystick_vec = v / joystick_radius
	if world != null:
		world.joystick_vec = joystick_vec