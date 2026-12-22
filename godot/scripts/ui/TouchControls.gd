extends CanvasLayer
## Touch controls: virtual joystick on the left, action buttons on the right.
## All coordinates use the visible viewport so every control stays on screen on
## any aspect ratio. Buttons are anchored to the bottom-right corner and the
## joystick to the bottom-left corner. True multitouch: each finger is tracked
## by its touch index. The joystick and action buttons never share a touch, and
## releasing one finger does not cancel another active control.

var world = null
var joystick_origin := Vector2(76, 282)
var joystick_radius := 56.0
var joystick_touch := -1
var joystick_vec := Vector2.ZERO

# button definitions: [distance from right edge, distance from bottom edge, size, label, action]
# (for the 640x360 base viewport these give the Stage 21 positions)
var _button_defs := [
	[64.0, 64.0, 76.0, "ATK", "attack"],
	[144.0, 40.0, 60.0, "DODGE", "dodge"],
	[64.0, 136.0, 60.0, "SPEC", "special"],
	[144.0, 112.0, 60.0, "JUMP", "jump"],
	[64.0, 208.0, 60.0, "ELEM", "switch"],
	[216.0, 68.0, 60.0, "USE", "use"],
	[216.0, 136.0, 60.0, "HEAL", "heal"],
]
# each entry: {rect: Rect2, action: String, node: Button}
var buttons: Array = []
# touch index -> action (action buttons currently held)
var button_touches: Dictionary = {}
# desktop mouse held action button (for mouse testing), separate from touch
var mouse_held_action := ""
var _base: ColorRect
var _root: Control
var _view := Vector2(640, 360)

func _ready() -> void:
	layer = 15
	_build()
	_layout()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout):
		vp.size_changed.connect(_layout)

func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# joystick base
	_base = ColorRect.new()
	_base.color = Color(1, 1, 1, 0.2)
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_base)
	# action buttons (visuals; input handled manually for multitouch)
	for b in _button_defs:
		var btn := Button.new()
		btn.text = str(b[3])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 10)
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var action: String = str(b[4])
		buttons.append({"rect": Rect2(), "action": action, "node": btn})
		_root.add_child(btn)

func _layout() -> void:
	if _root == null:
		return
	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.x > 1.0 and vs.y > 1.0:
			_view = vs
	var W := _view.x
	var H := _view.y
	_root.size = Vector2(W, H)
	for i in buttons.size():
		var b: Array = _button_defs[i]
		var sz := float(b[2])
		var cx: float = W - float(b[0])
		var cy: float = H - float(b[1])
		var rect := Rect2(Vector2(cx - sz * 0.5, cy - sz * 0.5), Vector2(sz, sz))
		buttons[i]["rect"] = rect
		var btn: Button = buttons[i]["node"]
		btn.position = rect.position
		btn.size = rect.size
	if joystick_touch == -1:
		joystick_origin = Vector2(76.0, H - 78.0)
		joystick_vec = Vector2.ZERO
		if world != null:
			world.joystick_vec = Vector2.ZERO
	_base.position = joystick_origin - Vector2(joystick_radius, joystick_radius)
	_base.size = Vector2(joystick_radius * 2, joystick_radius * 2)

func _press_action(action: String) -> void:
	if world == null or world.player == null:
		return
	if world.ui_open or world.player.dead:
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

func _joystick_zone_x() -> float:
	return min(270.0, _view.x * 0.42)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# Joystick: only claim touches that start in the left zone, and only
			# when no joystick touch is already active.
			if joystick_touch == -1 and event.position.x < _joystick_zone_x() and event.position.y > _view.y * 0.35:
				joystick_touch = event.index
				joystick_origin = event.position
				_base.position = joystick_origin - Vector2(joystick_radius, joystick_radius)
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
				joystick_origin = Vector2(76.0, _view.y - 78.0)
				_base.position = joystick_origin - Vector2(joystick_radius, joystick_radius)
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
				if world != null and (world.ui_open or (world.player != null and world.player.dead)):
					return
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
