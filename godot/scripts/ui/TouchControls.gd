extends CanvasLayer
## Touch controls: drawn virtual joystick on the left, compact action buttons on
## the right. All coordinates use the visible viewport so every control stays on
## screen on any aspect ratio. The joystick is anchored to the bottom-left corner
## and the buttons to the bottom-right corner.
##
## True multitouch: each finger is tracked by its touch index. The joystick and
## the action buttons never share a touch, and releasing one finger does not
## cancel another active control. The joystick is drawn (rings + knob) and the
## buttons share one size, style, spacing and press feedback.

var world = null
var joystick_origin := Vector2(76, 282)
var joystick_radius := 52.0
var joystick_touch := -1
var joystick_vec := Vector2.ZERO

# [distance from right edge, distance from bottom edge, size, label, action]
# ATK sits at (W-64, H-64) and the stick at (76, H-78): the Stage 22 anchors.
var _button_defs := [
	[64.0, 64.0, 68.0, "ATK", "attack"],
	[140.0, 46.0, 56.0, "DODGE", "dodge"],
	[64.0, 130.0, 56.0, "SPEC", "special"],
	[140.0, 110.0, 56.0, "JUMP", "jump"],
	[64.0, 194.0, 56.0, "ELEM", "switch"],
	[208.0, 110.0, 56.0, "USE", "use"],
	[208.0, 46.0, 56.0, "HEAL", "heal"],
]

const ACTION_COL := {
	"attack": Color(0.78, 0.27, 0.22),
	"dodge": Color(0.22, 0.47, 0.74),
	"jump": Color(0.20, 0.58, 0.52),
	"special": Color(0.50, 0.30, 0.74),
	"switch": Color(0.62, 0.46, 0.18),
	"heal": Color(0.20, 0.56, 0.32),
	"use": Color(0.55, 0.40, 0.18),
}

# each entry: {rect: Rect2, action: String, node: Button}
var buttons: Array = []
# touch index -> action (action buttons currently held)
var button_touches: Dictionary = {}
# desktop mouse held action button (for mouse testing), separate from touch
var mouse_held_action := ""
var _base: Control
var _root: Control
var _view := Vector2(640, 360)
var _elem_label := ""

func _ready() -> void:
	layer = 15
	_build()
	_layout()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout):
		vp.size_changed.connect(_layout)

func _button_styles(col: Color) -> Array:
	var out: Array = []
	for st in [["normal", 0.86], ["hover", 0.94], ["pressed", 1.0]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col.r * float(st[1]), col.g * float(st[1]), col.b * float(st[1]), 0.9)
		sb.border_color = Color(col.r + 0.25, col.g + 0.25, col.b + 0.25, 0.95).clamp()
		sb.set_border_width_all(2 if str(st[0]) == "pressed" else 1)
		sb.set_corner_radius_all(12)
		out.append(sb)
	return out

func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# joystick base (drawn each frame from _base.draw)
	_base = Control.new()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.draw.connect(_draw_joystick)
	_root.add_child(_base)
	# action buttons (visuals; input handled manually for multitouch)
	for b in _button_defs:
		var btn := Button.new()
		btn.text = str(b[3])
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.clip_text = false
		btn.add_theme_font_size_override("font_size", 11 if str(b[4]) == "attack" else 9)
		btn.add_theme_color_override("font_color", Color(1, 1, 1, 0.96))
		btn.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		btn.add_theme_constant_override("outline_size", 3)
		var action: String = str(b[4])
		var styles := _button_styles(ACTION_COL.get(action, Color(0.4, 0.4, 0.5)))
		btn.add_theme_stylebox_override("normal", styles[0])
		btn.add_theme_stylebox_override("hover", styles[1])
		btn.add_theme_stylebox_override("pressed", styles[2])
		buttons.append({"rect": Rect2(), "action": action, "node": btn})
		_root.add_child(btn)

func _draw_joystick() -> void:
	if _base == null:
		return
	var c := Vector2(joystick_radius, joystick_radius)
	# outer base disc and rim
	_base.draw_circle(c, joystick_radius + 4.0, Color(0.04, 0.05, 0.1, 0.42))
	_base.draw_circle(c, joystick_radius, Color(0.16, 0.18, 0.28, 0.42))
	_base.draw_arc(c, joystick_radius - 1.0, 0.0, TAU, 40, Color(0.85, 0.88, 1.0, 0.55), 2.0, true)
	# direction hint ticks
	for i in 4:
		var a := i * PI * 0.5
		_base.draw_line(c + Vector2(cos(a), sin(a)) * (joystick_radius - 9.0), c + Vector2(cos(a), sin(a)) * (joystick_radius - 3.0), Color(0.9, 0.92, 1.0, 0.4), 2.0, true)
	# knob follows the finger
	var kv := joystick_vec * joystick_radius * 0.62
	_base.draw_circle(c + kv + Vector2(0, 2), 22.0, Color(0.0, 0.0, 0.0, 0.35))
	_base.draw_circle(c + kv, 21.0, Color(0.30, 0.36, 0.52, 0.95))
	_base.draw_arc(c + kv, 20.0, 0.0, TAU, 28, Color(0.92, 0.95, 1.0, 0.85), 2.0, true)
	if joystick_vec.length() > 0.1:
		_base.draw_circle(c + kv, 7.0, Color(0.85, 0.92, 1.0, 0.9))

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
		btn.pivot_offset = rect.size * 0.5
	if joystick_touch == -1:
		joystick_origin = Vector2(76.0, H - 78.0)
		joystick_vec = Vector2.ZERO
		if world != null:
			world.joystick_vec = Vector2.ZERO
	_base.position = joystick_origin - Vector2(joystick_radius + 4.0, joystick_radius + 4.0)
	_base.size = Vector2((joystick_radius + 4.0) * 2.0, (joystick_radius + 4.0) * 2.0)
	_base.queue_redraw()

func _process(_delta: float) -> void:
	# keep the ELEM button labelled with the current element
	if world == null or world.player == null:
		return
	var nm := str(Data.el[world.player.el]["name"]) if Data.el.has(world.player.el) else ""
	if nm != _elem_label:
		_elem_label = nm
		for b in buttons:
			if str(b["action"]) == "switch" and is_instance_valid(b["node"]):
				var btn: Button = b["node"]
				btn.text = "ELEM\n" + nm
				btn.add_theme_font_size_override("font_size", 8 if nm != "" else 9)
				var col: Color = Data.color_of(int(Data.el[world.player.el]["col"])) if Data.el.has(world.player.el) else Color(0.62, 0.46, 0.18)
				var styles := _button_styles(Color(col.r * 0.55, col.g * 0.55, col.b * 0.55))
				btn.add_theme_stylebox_override("normal", styles[0])
				btn.add_theme_stylebox_override("hover", styles[1])
				btn.add_theme_stylebox_override("pressed", styles[2])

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
			# pressed: brighten and sink slightly for clear touch feedback
			btn.modulate = Color(1.25, 1.25, 1.25, 1.0) if pressed else Color(1, 1, 1, 1)
			btn.scale = Vector2(0.94, 0.94) if pressed else Vector2(1, 1)

func _joystick_zone_x() -> float:
	return min(270.0, _view.x * 0.42)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# Joystick: only claim touches that start in the left zone, and only
			# when no joystick touch is already active.
			if joystick_touch == -1 and event.position.x < _joystick_zone_x() and event.position.y > _view.y * 0.30:
				joystick_touch = event.index
				joystick_origin = event.position
				_base.position = joystick_origin - Vector2(joystick_radius + 4.0, joystick_radius + 4.0)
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
				_base.position = joystick_origin - Vector2(joystick_radius + 4.0, joystick_radius + 4.0)
				_base.queue_redraw()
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
	if _base != null:
		_base.queue_redraw()
