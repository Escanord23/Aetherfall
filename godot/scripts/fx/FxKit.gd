extends RefCounted
## Stage 40 FX kit: shared easing, colour, depth and curve helpers for the
## elemental transformation circle, the special attacks and the sword trail.

# Ground-plane absolute z. Every y-sorted character and object uses
# 500 + foot_line_y (Stage 39), so 499 sits on the floor below all of them
# and above the ground, path, deco and static layers.
const GROUND_ABS_Z := 499.0


static func add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


static func with_a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.5))


static func hex(h: int, a: float = 1.0) -> Color:
	return Color(float((h >> 16) & 255) / 255.0, float((h >> 8) & 255) / 255.0, float(h & 255) / 255.0, a)


static func clamp01(v: float) -> float:
	return clampf(v, 0.0, 1.0)


static func ease_out_cubic(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return 1.0 - pow(1.0 - v, 3.0)


static func ease_in_cubic(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * v * v


static func ease_in_out(v: float) -> float:
	v = clampf(v, 0.0, 1.0)
	return v * v * (3.0 - 2.0 * v)


static func ease_out_back(v: float, s: float = 1.6) -> float:
	v = clampf(v, 0.0, 1.0)
	var u := v - 1.0
	return 1.0 + u * u * ((s + 1.0) * u + s)


# z_index that puts a child of fx_layer at an absolute world z.
static func rel_z(fx_layer: Node2D, abs_z: float) -> int:
	var base: int = int(fx_layer.z_index) if fx_layer != null else 0
	return int(round(abs_z)) - base


# Animation curve from [[x, y], ...] control points (0..1 time). The curve
# allows values slightly above 1 so overshoot easing can be baked in.
static func curve(points: Array) -> Curve:
	var c := Curve.new()
	c.min_value = -0.5
	c.max_value = 2.0
	for p in points:
		c.add_point(Vector2(float(p[0]), float(p[1])))
	return c
