extends Node2D
## Stage 40: base class for the redesigned elemental special-attack effects.
## Each special attack is its own script that extends this base
## (InfernoFx, TidalWaveFx, StoneGuardFx, GaleDashFx). An effect builds its own
## sprites once, drives them from its own clock in _process, and frees itself
## when its timeline ends. World adds it under fx_layer and keeps a reference
## until _forget_special_fx().

const FxKit = preload("res://scripts/fx/FxKit.gd")
const GROUND_ABS := 499.0

var world = null
var player = null
var elm := ""
var kind := ""
var face := 0.0
var dir := Vector2.RIGHT
var origin := Vector2.ZERO
var t := 0.0
var done := false
var layer_kind := "special_fx"
var _built := false
var _add_mat: CanvasItemMaterial
var _rng := RandomNumberGenerator.new()

func setup(w, p, f: float, e: String) -> void:
	world = w
	player = p
	elm = e
	face = f
	dir = Vector2(cos(f), sin(f))
	origin = p.position if p != null else Vector2.ZERO
	_rng.seed = hash(e) * 733 + 19

func _ready() -> void:
	_add_mat = FxKit.add_mat()
	# root sits at the ground-plane z; world-layer children are lifted per node
	z_index = FxKit.rel_z(world.fx_layer if world != null else null, GROUND_ABS)
	position = origin
	_build()
	_built = true

func _process(delta: float) -> void:
	if not _built or done:
		return
	t += minf(delta * 1000.0, 60.0)
	_tick(t, minf(delta * 1000.0, 60.0))
	if _finished(t):
		_finish()

func _finish() -> void:
	if done:
		return
	done = true
	if world != null and is_instance_valid(world) and world.has_method("_forget_special_fx"):
		world._forget_special_fx(self)
	queue_free()

func _finished(_tt: float) -> bool:
	return false

func _build() -> void:
	pass

func _tick(_tt: float, _dms: float) -> void:
	pass

# make a sprite child of this effect (root is at absolute z GROUND_ABS)
func _mk(tex_key: String, tint: Color, add: bool = true, centered: bool = true) -> Sprite2D:
	var tex: Texture2D = Data.tex(tex_key)
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = centered
	s.modulate = tint
	if add:
		s.material = _add_mat
	add_child(s)
	return s

# z_index for a child so its absolute world z equals abs_z
func _z_abs(abs_z: float) -> int:
	var p := _fx_layer()
	var root_abs: int = GROUND_ABS
	if p != null:
		root_abs = int(p.z_index) + z_index
	return int(round(abs_z)) - root_abs

# player-layer z: sorted with characters, +dz is in front of Ayla, -dz behind
func _z_player(dz: int = 1) -> int:
	var pz: int = player.z_index if _alive_player() else 500
	return _z_abs(float(pz) + float(dz))

func _fx_layer() -> Node2D:
	if world != null and is_instance_valid(world) and world.fx_layer != null:
		return world.fx_layer
	return null

func _alive_player() -> bool:
	return player != null and is_instance_valid(player) and not player.dead

# world position -> local position under this effect (root sits at origin)
func _loc(wx: float, wy: float) -> Vector2:
	return Vector2(wx, wy) - origin
