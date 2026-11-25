extends RigidBody2D

# One slab of the dead highway's bridge. It starts frozen in place, level with the road. The first time any part of the car touches it,
# it shakes for `fall_delay` seconds, then lets go and falls as a heavy rock (a normal physics body: it tumbles, hits the pit floor, and
# can knock the car). Slowing down on the bridge is fatal: the slab under you goes first.
# track.gd calls `setup(width)` right after creating it; the slab's top is its local y = -THICK / 2.

@export var fall_delay := 0.6                        # seconds from the first touch to letting go

const THICK := 24.0
const PICTURE := preload("res://assets/bridge_slab.png")
const PICTURE_OVER := 12.0                           # px the picture is wider than the slab, so neighbours overlap and the rebar ends show

var width := 100.0
var _armed := false
var _countdown := 0.0
var _t := 0.0
var _released := false
var _area: Area2D

func setup(slab_width: float) -> void:
	width = slab_width
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	freeze = true
	mass = 6.0
	var material := PhysicsMaterial.new()
	material.friction = 1.5
	physics_material_override = material
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width + 4.0, THICK)               # a little wider, so there is no crack between slabs
	shape.shape = rect
	add_child(shape)
	_area = Area2D.new()                                  # the sensor: the slab and a thin layer above it
	var sensor := CollisionShape2D.new()
	var sensor_rect := RectangleShape2D.new()
	sensor_rect.size = Vector2(width, THICK + 12.0)
	sensor.shape = sensor_rect
	sensor.position = Vector2(0.0, -6.0)
	_area.add_child(sensor)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if _armed or not body.get_parent().has_method("collect"):    # only the car (its body and wheels)
		return
	_armed = true
	_countdown = fall_delay

func _physics_process(delta: float) -> void:
	if not _armed or _released:
		return
	_countdown -= delta
	if _countdown <= 0.0:
		_released = true
		get_tree().call_group("sounds", "bridge_collapse")
		freeze = false
		_area.set_deferred("monitoring", false)
		linear_velocity = Vector2(randf_range(-30.0, 30.0), 60.0)
		angular_velocity = randf_range(-2.0, 2.0)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

# A cracked concrete slab with an orange-lit top edge. It trembles while it is about to fall, and its cracks open as the time runs out.
func _draw() -> void:
	var shake := 0.0
	var doom := 0.0                                       # 0 untouched, 1 about to fall
	if _armed and not _released:
		doom = clampf(1.0 - _countdown / fall_delay, 0.0, 1.0)
		shake = sin(_t * 70.0) * 2.0 * doom
	if PICTURE != null:
		var w := width + PICTURE_OVER
		var h := w * PICTURE.get_height() / PICTURE.get_width()
		draw_texture_rect(PICTURE, Rect2(-w / 2.0 + shake, -THICK / 2.0 - h * 0.1, w, h), false, Color(1, 1, 1).lerp(Color(1.0, 0.7, 0.55), doom))
		return
	var half := Vector2(width / 2.0, THICK / 2.0)
	var top := Rect2(Vector2(-half.x + shake, -half.y), Vector2(width, THICK))
	draw_rect(top, Color(0.2, 0.18, 0.18).lerp(Color(0.35, 0.2, 0.15), doom))
	draw_rect(Rect2(top.position, Vector2(width, 5.0)), Color(0.32, 0.28, 0.27))
	draw_line(top.position + Vector2(0.0, 1.0), top.position + Vector2(width, 1.0), Color(1.0, 0.6, 0.25, 0.9), 2.0)
	draw_line(top.position + Vector2(width, 0.0), top.position + Vector2(width, THICK), Color(0.0, 0.0, 0.0, 0.7), 2.0)
	for i in 3:                                           # steel rods showing in the slab
		var y := -half.y + 8.0 + i * 5.0
		draw_line(Vector2(-half.x + 6.0 + shake, y), Vector2(half.x - 6.0 + shake, y), Color(0.45, 0.25, 0.15, 0.5), 1.0)
	var cracks := 2 + int(doom * 4.0)
	for i in cracks:                                      # more cracks as it is about to go
		var x := -half.x + (i + 0.5) * width / cracks + shake
		draw_polyline(PackedVector2Array([Vector2(x, -half.y), Vector2(x + 5.0, -half.y + 9.0), Vector2(x - 3.0, half.y)]),
				Color(0.03, 0.02, 0.02, 0.8), 1.5)
