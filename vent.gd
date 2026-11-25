extends Area2D

# An updraft: an invisible column of rising air over a patch of ground (or a pit), shown by dust drifting up it. While any part of the car
# is inside, it is pushed up by `strength` (px/s2; Earth's gravity is 980, so the difference is what lifts you). The push is full
# near the bottom and fades out toward the top, so a car rises into the column and then hovers just under the top, where the push
# equals gravity. Leave the column and gravity takes over again. The column is `width` wide and reaches from `bottom` (px below the
# node) up to `top` (px above it). track.gd places it from a piece's `vents` list and sets those with `setup`.

@export var strength := 1700.0                      # px/s2 pushing up (Earth's gravity: 980)

const DUST := 46                                    # how many dust specks drift up the column

var width := 200.0
var top := 420.0                                    # px above the node
var bottom := 300.0                                 # px below the node
var _t := 0.0
var _seed: Array[Vector3] = []                      # per speck: (x share, speed, phase)

func setup(column_width: float, height_above: float, depth_below: float) -> void:
	width = column_width
	top = height_above
	bottom = depth_below
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, top + bottom)
	shape.shape = rect
	shape.position = Vector2(0.0, (bottom - top) / 2.0)
	add_child(shape)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(width * 7.0 + top)
	for i in DUST:
		_seed.append(Vector3(rng.randf(), rng.randf_range(0.12, 0.3), rng.randf()))

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is RigidBody2D and body.get_parent().has_method("collect") and not body.get_parent().controls_dead():
			var depth := clampf((to_local(body.global_position).y + top) / (top + bottom), 0.0, 1.0)   # 0 at the top, 1 at the bottom
			var lift := strength * (1.0 - smoothstep(0.55, 0.95, 1.0 - depth))                         # full low down, nothing at the top
			body.apply_central_force(Vector2(0.0, -body.mass * lift))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var height := top + bottom
	var warm := Color(1.0, 0.7, 0.4)
	# a faint glow in the column: strongest at the bottom and in the middle, clear at the top and the sides
	var half := width / 2.0
	var low := Color(warm, 0.14)
	var clear := Color(warm, 0.0)
	draw_polygon(PackedVector2Array([Vector2(-half, -top), Vector2(0.0, -top), Vector2(0.0, bottom), Vector2(-half, bottom)]),
			PackedColorArray([clear, clear, low, clear]))
	draw_polygon(PackedVector2Array([Vector2(0.0, -top), Vector2(half, -top), Vector2(half, bottom), Vector2(0.0, bottom)]),
			PackedColorArray([clear, clear, clear, low]))
	for s in _seed:
		var life := fposmod(_t * s.y + s.z, 1.0)               # 0 at the bottom, 1 at the top
		var at := Vector2((s.x - 0.5) * width * 0.9 + sin(_t * 1.3 + s.z * 9.0) * 8.0, bottom - life * height)
		var fade := sin(life * PI)
		draw_line(at, at + Vector2(0.0, 10.0), Color(1.0, 0.85, 0.6, 0.55 * fade), 2.0)     # the head is on top: it is rising
		draw_circle(at, 1.8, Color(1.0, 0.9, 0.7, 0.7 * fade))
