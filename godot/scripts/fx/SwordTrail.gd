extends Node2D
## Stage 40: sword attack trail that hugs the real blade.
##
## Replaces the old detached sword silhouette (an oversized emblem-tinted sword
## sprite spinning around the hand). Every frame this reads Ayla's current
## attack frame:
##   - the hand point comes from Player.grip_point() (pose data + squash + jump),
##   - the blade angle comes from Player.blade_angle(), the same angle the baked
##     hero art draws the sword at for that facing and attack frame.
## A short crescent of light is pivoted on the hand along the blade angle and a
## small glint sits on the blade tip, so the effect follows the actual swing.
## It is sorted in the character layer: in front of Ayla except when she faces
## up, and it frees itself when the attack animation moves on.

const FxKit = preload("res://scripts/fx/FxKit.gd")
const DUR := 150.0
const BLADE_REACH := 0.16

var world = null
var player = null
var elm := "fire"
var big := false
var dir := 1
var t := 0.0
var done := false
var layer_kind := "sword_trail"
var trail: Sprite2D
var glint: Sprite2D
var col := Color.WHITE
var bright := Color.WHITE
var add_mat: CanvasItemMaterial

func setup(w, p, elm_: String, big_: bool, dir_: int) -> void:
	world = w
	player = p
	elm = elm_
	big = big_
	dir = dir_
	var c:Color = Data.color_of(int(Data.el[elm]["col"])) if Data.el.has(elm) else Color.WHITE
	col = c
	bright = c.lerp(Color.WHITE, 0.45)

func _ready() -> void:
	add_mat = FxKit.add_mat()
	trail = Sprite2D.new()
	var tex: Texture2D = Data.tex("fx_slash_thin")
	trail.texture = tex
	trail.centered = false
	# fx_slash_thin: arc centre is the left edge, middle row
	trail.offset = Vector2(0.0, -128.0)
	trail.material = add_mat
	add_child(trail)
	glint = Sprite2D.new()
	glint.texture = Data.tex("emb_star")
	glint.material = add_mat
	add_child(glint)
	z_index = _z_now()
	update_pose()

func _z_now() -> int:
	if world == null or world.fx_layer == null or player == null or not is_instance_valid(player):
		return 0
	var dz: int = -1 if player.anim_dir == "up" else 1
	return player.z_index + dz - int(world.fx_layer.z_index)

func update_pose() -> void:
	if player == null or not is_instance_valid(player):
		return
	position = player.grip_point()
	var ang: float = player.blade_angle()
	rotation = ang
	z_index = _z_now()
	# crescent reaches just past the 12 px blade; thickness stays thin so it
	# reads as a light trail, not a solid object
	var k: float = FxKit.clamp01(t / DUR)
	var e := FxKit.ease_out_cubic(k)
	var sx: float = lerp(0.13, 0.20, e) * (1.22 if big else 1.0)
	var sy: float = (0.30 if big else 0.24) * (1.0 - 0.35 * k)
	var a: float = (0.62 if not big else 0.74) * minf(1.0, k * 9.0) * pow(1.0 - k, 1.1)
	trail.scale = Vector2(sx, sy)
	trail.modulate = FxKit.with_a(bright, a)
	if glint != null:
		var tip: Vector2 = Vector2(cos(ang), sin(ang)) * PlayerScript.BLADE_LEN
		glint.position = tip
		var gs: float = (0.34 if not big else 0.44) * (0.75 + 0.25 * sin(k * PI * 3.0))
		glint.scale = Vector2(gs, gs)
		glint.rotation = k * 1.4
		glint.modulate = FxKit.with_a(bright.lerp(Color.WHITE, 0.5), (0.9 if not big else 1.0) * minf(1.0, k * 8.0) * pow(1.0 - k, 1.2))

const PlayerScript = preload("res://scripts/world/Player.gd")

func _process(delta: float) -> void:
	if done:
		return
	if player == null or not is_instance_valid(player) or player.dead:
		_finish()
		return
	t += minf(delta * 1000.0, 50.0)
	if t >= DUR or player.anim != "attack":
		_finish()
		return
	update_pose()

func _finish() -> void:
	if done:
		return
	done = true
	if world != null and is_instance_valid(world) and world.has_method("_forget_sword_trail"):
		world._forget_sword_trail(self)
	queue_free()
