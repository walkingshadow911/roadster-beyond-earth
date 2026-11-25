extends Node2D

# A hand-made loop. The road circles once, upside-down at the top, and comes back to the ground further along.
# In a flat world the road has to cross itself where it comes back down, so the loop is built in two lanes:
# `FirstHalf` (the way up) and `SecondHalf` (the way over and down), each on its own collision layer.
# Sensors on the road tell the car which lane to use (the car's `set_road_layers`), so it only touches its own lane
# and drives through the other one.
# This node's position is where the road starts (the road runs left to right). Everything is built from the numbers below.

const FIRST := 2                       # collision layer values (bit 2 and bit 3); the ground is layer 1
const SECOND := 4

@export var radius := 250.0            # px, the size of the circle
@export var pitch := 0.0               # px the road ends higher than it started (0 = back on the same level)
@export var drift := 90.0              # px the road moves to the right over one turn
@export var thickness := 26.0          # px of solid road under the surface
@export var entry_length := 150.0      # px of straight road before the circle
@export var exit_length := 100.0       # px of straight road after it
@export var step_degrees := 4.0        # one collision piece per this many degrees of the circle
@export var straight_step := 40.0      # one collision piece per this many px of straight road
@export var lane_margin := 0.9         # radians either side of the top where both lanes are on. The car is long, so this must be about its length divided by the radius

@onready var fill: Polygon2D = $Fill
@onready var glow: Line2D = $Glow
@onready var edge: Line2D = $Edge
@onready var first_half: StaticBody2D = $FirstHalf
@onready var second_half: StaticBody2D = $SecondHalf

func _ready() -> void:
	build()

func _circle_point(angle: float) -> Vector2:
	return Vector2(radius * sin(angle) + drift * angle / TAU, -radius * (1.0 - cos(angle)) - pitch * angle / TAU)

# The way the road points at an angle round the circle.
func _direction(angle: float) -> Vector2:
	return Vector2(radius * cos(angle) + drift / TAU, -radius * sin(angle) - pitch / TAU).normalized()

func build() -> void:
	var line_direction := _direction(0.0)
	var surface := PackedVector2Array()
	var steps := ceili(entry_length / straight_step)
	for i in range(steps, 0, -1):
		surface.append(_circle_point(0.0) - line_direction * (entry_length * i / steps))
	var turn_steps := 2 * ceili(180.0 / step_degrees)                  # an even number, so the top of the loop is a point
	var first_end := surface.size() + turn_steps / 2                    # the surface index of the top of the loop
	for i in range(turn_steps + 1):
		surface.append(_circle_point(TAU * i / turn_steps))
	steps = ceili(exit_length / straight_step)
	for i in range(1, steps + 1):
		surface.append(_circle_point(TAU) + _direction(TAU) * (exit_length * i / steps))

	var under := PackedVector2Array()
	for i in surface.size():
		var before: Vector2 = surface[maxi(i - 1, 0)]
		var after: Vector2 = surface[mini(i + 1, surface.size() - 1)]
		under.append(surface[i] - (after - before).normalized().rotated(-PI / 2.0) * thickness)

	var outline := surface.duplicate()
	var back := under.duplicate()
	back.reverse()
	outline.append_array(back)
	fill.polygon = outline
	fill.uv = _world_uv(outline)
	glow.points = surface
	edge.points = surface

	for i in range(surface.size() - 1):
		var piece := CollisionPolygon2D.new()
		piece.polygon = PackedVector2Array([surface[i], surface[i + 1], under[i + 1], under[i]])
		(first_half if i < first_end else second_half).add_child(piece)

	# Each sensor moves the car from one lane to the next, and only if it is in the lane before. That matters where the road
	# crosses itself: a car on its way in must not be moved on by the sensor at the way out. Near the top both lanes are on,
	# so the switch is invisible.
	_add_sensor(surface[0], _direction(0.0), 0, FIRST)
	_add_sensor(_circle_point(PI - lane_margin), _direction(PI - lane_margin), FIRST, FIRST | SECOND)
	_add_sensor(_circle_point(PI + lane_margin), _direction(PI + lane_margin), FIRST | SECOND, SECOND)
	_add_sensor(_circle_point(TAU) + _direction(TAU) * exit_length, _direction(TAU), SECOND, 0)

# A thin box across the road, from the surface up into the loop. When a car in lane `from_layers` touches it, the car moves to `to_layers`.
func _add_sensor(on_road: Vector2, direction: Vector2, from_layers: int, to_layers: int) -> void:
	var up := direction.rotated(-PI / 2.0)
	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(24.0, 180.0)
	shape.shape = box
	area.add_child(shape)
	area.position = on_road + up * 90.0
	area.rotation = up.angle() - PI / 2.0
	area.body_entered.connect(_on_sensor.bind(from_layers, to_layers))
	add_child(area)

func _on_sensor(body: Node, from_layers: int, to_layers: int) -> void:
	var car := body.get_parent()
	if car.has_method("set_road_layers") and car.road_layers == from_layers:
		car.set_road_layers(to_layers)

# The same rock position as the ground next to it, so the picture lines up.
func _world_uv(points: PackedVector2Array) -> PackedVector2Array:
	return preload("res://chunk.gd").world_uv(points, global_position)
