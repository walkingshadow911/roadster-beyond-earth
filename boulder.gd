extends RigidBody2D

# A boulder rolling down the rockfall slope. It is a normal physics circle that rolls on the road (it collides with the ground and nothing
# else; the car's three bodies are put on its ignore list, so it never lands on the roof and can never end a run). Instead a sensor a little
# bigger than the rock notices the car and calls the car's `knock()`: all three bodies get the boulder's own velocity (scaled) plus a hop,
# so a hit throws the car back down the slope. Drawn from one of three pictures (boulder1-3.png), which turn with it (with no picture: a lumpy rock drawn by code).
# `rockfall.gd` makes them with `setup()`.

@export var knock_share := 0.75                      # the share of the boulder's velocity given to the car
@export var knock_up := 220.0                        # px/s of hop added to the hit
@export var knock_max := 950.0                       # the hit never gives more than this speed
@export var lifetime := 22.0                         # seconds before it is deleted wherever it is

const PICTURES := [preload("res://assets/boulder1.png"), preload("res://assets/boulder2.png"), preload("res://assets/boulder3.png")]
const PICTURE_SIZE := 2.25                           # the picture's longer side, in radii (the picture has a glowing edge, so it is a bit bigger than the circle)

var radius := 45.0
var _picture: Texture2D
var _age := 0.0
var _points := PackedVector2Array()
var _cracks: Array[PackedVector2Array] = []

func setup(rock_radius: float, car: Node2D) -> void:
	add_to_group("boulders")                           # the sound system listens for the nearest one
	radius = rock_radius
	mass = 24.0 * (radius / 45.0) * (radius / 45.0)
	var material := PhysicsMaterial.new()
	material.friction = 0.9
	material.bounce = 0.15
	physics_material_override = material
	angular_damp = 0.05
	collision_layer = 32                              # its own layer, so nothing on layer 1 is bumped by it unless it chooses
	collision_mask = 1
	for part: RigidBody2D in [car.body, car.rear_wheel, car.front_wheel]:
		add_collision_exception_with(part)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius * 0.92
	shape.shape = circle
	add_child(shape)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var sensor := CollisionShape2D.new()
	var sensor_circle := CircleShape2D.new()
	sensor_circle.radius = radius + 6.0
	sensor.shape = sensor_circle
	area.add_child(sensor)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_picture = PICTURES[rng.randi() % PICTURES.size()]
	for i in 11:                                        # a lumpy outline
		var a := TAU * i / 11.0
		_points.append(Vector2(cos(a), sin(a)) * radius * rng.randf_range(0.88, 1.04))
	for i in 3:                                         # glowing cracks from near the middle out toward the edge
		var a := rng.randf() * TAU
		var crack := PackedVector2Array()
		for j in 4:
			var r := radius * (0.15 + j * 0.25)
			crack.append(Vector2(cos(a + rng.randf_range(-0.25, 0.25)), sin(a + rng.randf_range(-0.25, 0.25))) * r)
		_cracks.append(crack)

func _on_body_entered(body: Node) -> void:
	var car := body.get_parent()
	if not car.has_method("knock"):
		return
	var change := linear_velocity * knock_share + Vector2(0.0, -knock_up)
	car.knock(change.limit_length(knock_max))

func _physics_process(delta: float) -> void:
	_age += delta
	if _age > lifetime or global_position.y > 2500.0:
		queue_free()

func _draw() -> void:
	if _picture != null:
		var longer := radius * PICTURE_SIZE
		var size := Vector2(longer, longer * _picture.get_height() / _picture.get_width()) if _picture.get_width() >= _picture.get_height() \
				else Vector2(longer * _picture.get_width() / _picture.get_height(), longer)
		draw_texture_rect(_picture, Rect2(-size / 2.0, size), false)
		return
	draw_colored_polygon(_points, Color(0.17, 0.14, 0.14))
	draw_polyline(_points + PackedVector2Array([_points[0]]), Color(0.05, 0.04, 0.04), 3.0)
	for crack in _cracks:
		draw_polyline(crack, Color(1.0, 0.4, 0.1, 0.35), 5.0)
		draw_polyline(crack, Color(1.0, 0.75, 0.35, 0.9), 2.0)
