extends Node2D

# Lets boulders loose from the top of the rockfall slope while the car climbs it. It sits at the top of the slope (its position is where
# the boulders appear). Every `interval` seconds (a bit random) it drops a boulder of a random size, which rolls down toward the car.
# It only works while the car is between `active_from` and `active_to` (world x), and never keeps more than `max_boulders` alive.
# track.gd makes it from a piece's `rockfall` entry.

const BOULDER_SCENE := preload("res://boulder.tscn")

@export var interval := 2.0
@export var smallest := 34.0
@export var biggest := 56.0
@export var max_boulders := 8

var target: Node2D                                   # the car's body; the car is its parent
var active_from := 0.0
var active_to := 0.0
var _timer := 0.6                                    # the first one comes soon after the car arrives
var _boulders: Array[Node] = []

func _physics_process(delta: float) -> void:
	if target == null:
		return
	var x := target.global_position.x
	var car := target.get_parent()
	if x < active_from or x > active_to or car.controls_dead():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval * randf_range(0.7, 1.4)
	_boulders = _boulders.filter(func(b: Node) -> bool: return is_instance_valid(b))
	if _boulders.size() >= max_boulders:
		return
	var rock: RigidBody2D = BOULDER_SCENE.instantiate()
	var radius := randf_range(smallest, biggest)
	rock.setup(radius, car)
	rock.position = global_position + Vector2(0.0, -radius - 4.0)
	rock.linear_velocity = Vector2(-60.0, 0.0)
	get_parent().add_child(rock)
	_boulders.append(rock)
