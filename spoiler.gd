extends Node2D

# The rear wing. In the air it tilts with the thrusters, so you can see the air control working: the nose thruster (nose up) lifts
# its back edge, which would push the tail down; the tail thruster does the opposite. Only the picture moves. The turning comes
# from the thrusters.
# It is a child of the car body, drawn on top of the body picture.

@export var length := 24.0
@export var max_tilt := 0.45                        # radians, about 26 degrees
@export var tilt_speed := 4.0                       # radians per second
@export var colour := Color(0.1, 0.1, 0.13)
@export var edge_colour := Color(0.6, 0.6, 0.65)

@onready var body: RigidBody2D = get_parent()
@onready var car: Node2D = body.get_parent()
@onready var back_thruster: Node2D = body.get_node("BackThruster")
@onready var front_thruster: Node2D = body.get_node("FrontThruster")

var tilt := 0.0

func _process(delta: float) -> void:
	var target := 0.0
	if car.in_air and car.air > 0.0 and not car.controls_dead() and (car.nitrogen > 0.0 or car.infinite_energy):    # no air, no wing
		target = max_tilt * (float(front_thruster.firing) - float(back_thruster.firing))        # the nose thruster is +1: the back edge (on the left) goes up
	var before := tilt
	tilt = move_toward(tilt, target, tilt_speed * delta)
	if tilt != before:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-1.5, 0.0, 3.0, 5.0), colour)                     # the post, which stays put
	draw_set_transform(Vector2.ZERO, tilt)
	draw_rect(Rect2(-length / 2.0, -1.5, length, 3.0), colour)
	draw_line(Vector2(-length / 2.0, -1.5), Vector2(length / 2.0, -1.5), edge_colour, 1.0)
