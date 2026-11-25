extends Node2D

# The numbers here are the car's tuning. Wheel numbers (mass, friction, damping) are on the wheel scenes.
# Godot's world is in pixels, so the car is about 220 px long and 20 px wheels weigh 2: forces and torques work out
# in "pixel units". The motor torque below is multiplied by `torque_scale` to account for that.

@export_group("Body")
@export var body_mass := 8.0                        # kg. With the spring below, the body sinks about 9 px on its springs at rest
@export var center_of_mass := Vector2(0, 5)         # on the body, from the car's origin (the middle of the axles). Low keeps it from flipping on hills

@export_group("Rear wheel motor")
@export var motor_torque := 250.0                   # Nm, pushing forward (Right)
@export var max_angular_velocity := 35.0            # rad/s; the push fades out as the wheel nears this
@export var braking_torque := 150.0                 # Nm, while rolling forward and pressing Left
@export var reverse_torque := 100.0                 # Nm, pressing Left when stopped or rolling back
@export var torque_scale := 700.0                   # turns Nm into Godot's pixel units; raise it for more pull on hills (900 climbed anything; 700 needs a run-up and full gas on a steep climb)
@export var torque_reaction := 0.15                  # the share of the motor's twist that also turns the body the other way: gas lifts the nose, braking dips it. 0 = none

@export_group("Suspension (both wheels)")
@export var spring_stiffness := 450.0               # N per pixel of squash (was 800: softer, so the car rocks and bounces on a rough road)
@export var spring_damping := 40.0                  # N per pixel/second of squash speed
@export var max_travel := 36.0                      # px between fully squashed and fully stretched
@export var rest_length := 15.0                     # px the spring has when it carries nothing

@export_group("Air control")
@export var air_spin_damping := 6.0                 # how fast the body's spin dies away while no wheel touches the ground (the spoiler)

@export_group("End of the run")
@export var crash_time := 0.2                       # seconds the roof must lie on something before the run is over
@export var fall_limit := 900.0                     # the run is over if the body falls below this y (the pits are about 600 px deep)
@export var stall_time := 2.0                       # seconds standing still with an empty battery before the run is over
@export var stall_speed := 8.0                      # px/s: slower than this counts as standing still

@export_group("Hits")
@export var hurt_cooldown := 0.8                    # seconds after a boulder's hit in which the next one is ignored

@export_group("Boost")
@export var boost_duration := 1.2                   # seconds the BOOST state lasts after a boost pad

@export_group("Battery and nitrogen")
@export var infinite_energy := false                # ticked: nothing drains (for testing). Off by default: the motor and fans drain the battery, and the orbs on the track refill it
@export var battery_capacity := 100.0
@export var battery_drain_rate := 2.4               # battery used per second while the motor is at its peak power
@export var regen_share := 0.3                      # the share of braking power that flows back into the battery
@export var nitrogen_capacity := 100.0                  # compressed nitrogen for the thrusters; their push and nitrogen use are on the Thruster nodes. Tank pickups on the track refill it

@onready var body: RigidBody2D = $CarBody
@onready var rear_wheel: RigidBody2D = $RearWheel
@onready var front_wheel: RigidBody2D = $FrontWheel
@onready var rear_joint: GrooveJoint2D = $RearSuspension
@onready var front_joint: GrooveJoint2D = $FrontSuspension

# What the car is doing right now, for the HUD and anything that should react to it. One value, so no part has to work it out
# for itself. Boost will join the list with the boost pads.
enum State { DRIVING, AIRBORNE, SUCTION, BOOST, CRASHED }

signal collected(kind: StringName)

var battery := 0.0
var nitrogen := 0.0
var state := State.DRIVING
var in_air := false                                 # true while neither wheel touches anything
var crashed := false                                # the run is over (roof landing, fall, or empty battery): controls are dead until the scene restarts
var crash_reason := ""                              # why: CRASHED, FELL or OUT OF BATTERY
var finished := false                               # the car has flown into the portal (see portal.gd): controls are dead and it can no longer crash
var air := 1.0                                      # how thick the air is here, set by the world: scales the spin damping; 0 is space
var road_layers := 0                                # the extra road layers the car touches besides the ground (see set_road_layers)

var _ground_spin_damping := 0.0
var _roof_time := 0.0
var _stalled_time := 0.0
var _boost_time := 0.0
var _hurt_time := 0.0                               # seconds left in which another hit is ignored (see knock)

const WHEEL_RADIUS := 20.0                          # px, the tyre (see the wheel scenes)

# One entry per wheel: where the spring is fixed on the body (body-local) and the way it points (down the groove).
var _springs: Array[Dictionary] = []

func _ready() -> void:
	battery = battery_capacity
	nitrogen = nitrogen_capacity
	for wheel in [rear_wheel, front_wheel]:
		wheel.contact_monitor = true            # lets the wheel say what it is touching
		wheel.max_contacts_reported = 4

	body.mass = body_mass
	body.center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = center_of_mass
	_ground_spin_damping = body.angular_damp + ProjectSettings.get_setting("physics/2d/default_angular_damp")
	body.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	body.contact_monitor = true                 # lets the physics state list what the body touches, for the crash check
	body.max_contacts_reported = 8

	# Each spring holds half the body, so it starts already squashed by that much and nothing moves at the start.
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
	var squash: float = body_mass * gravity * 0.5 / spring_stiffness
	var start_length: float = clampf(rest_length - squash, 0.0, max_travel)

	for pair in [[rear_joint, rear_wheel], [front_joint, front_wheel]]:
		var joint: GrooveJoint2D = pair[0]
		var wheel: RigidBody2D = pair[1]
		var axis: Vector2 = Vector2.DOWN.rotated(joint.global_rotation)
		_springs.append({
			"wheel": wheel,
			"mount": body.to_local(joint.global_position),
			"axis": body.global_transform.affine_inverse().basis_xform(axis),
		})
		wheel.global_position = joint.global_position + axis * start_length
		joint.length = max_travel
		joint.initial_offset = start_length

func _physics_process(delta: float) -> void:
	for spring in _springs:
		_push_spring(spring)
	_drive(delta)
	in_air = rear_wheel.get_contact_count() == 0 and front_wheel.get_contact_count() == 0
	body.angular_damp = air_spin_damping * air if in_air else _ground_spin_damping
	_boost_time = maxf(_boost_time - delta, 0.0)
	_hurt_time = maxf(_hurt_time - delta, 0.0)
	_check_crash(delta)
	state = _current_state()

# True when the thrusters, fans, motor and wing should do nothing: the run is over, or the car is flying into the portal.
func controls_dead() -> bool:
	return crashed or finished

func add_battery(amount: float) -> void:
	battery = clampf(battery + amount, 0.0, battery_capacity)

func add_nitrogen(amount: float) -> void:
	nitrogen = clampf(nitrogen + amount, 0.0, nitrogen_capacity)

# A pickup on the track (see pickup.gd) hands the car its contents: `kind` is &"battery" or &"nitrogen". The HUD listens to `collected`.
func collect(kind: StringName, amount: float) -> void:
	if crashed:
		return
	if kind == &"nitrogen":
		add_nitrogen(amount)
	else:
		add_battery(amount)
	collected.emit(kind)

# A boost pad kicks the car along `direction` (a unit vector along the road): all three bodies speed up together, and the
# wheels start turning at the matching rate so the tyres don't fight the ground.
func boost(direction: Vector2, speed_gain: float) -> void:
	if crashed:
		return
	for part in [body, rear_wheel, front_wheel]:
		part.linear_velocity += direction * speed_gain
	for wheel in [rear_wheel, front_wheel]:
		wheel.angular_velocity += signf(direction.x) * speed_gain / WHEEL_RADIUS
	_boost_time = boost_duration

# A hit from a falling boulder (see boulder.gd): all three bodies get the same change of speed, which throws the car back. It does not hurt
# anything and cannot end the run. Hits within `hurt_cooldown` of the last one are ignored, so one boulder cannot hit twice.
func knock(velocity_change: Vector2) -> void:
	if controls_dead() or _hurt_time > 0.0:
		return
	_hurt_time = hurt_cooldown
	for part in [body, rear_wheel, front_wheel]:
		part.linear_velocity += velocity_change

# Crashed beats everything, then boost. Suction beats airborne, because the car can be pulling at a road while no wheel touches it.
func _current_state() -> State:
	if crashed:
		return State.CRASHED
	if _boost_time > 0.0:
		return State.BOOST
	for fan in get_tree().get_nodes_in_group("fans"):
		if fan.active:
			return State.SUCTION
	return State.AIRBORNE if in_air else State.DRIVING

# The run is over when: the roof lies on something for `crash_time`; the body falls below `fall_limit` (into a pit); or the
# battery is empty and the car stands still for `stall_time`.
# A contact is on the roof when the surface's normal (which points toward the body) points against the body's own up.
# Wheels are separate bodies, so a car upside-down on its wheels (the top of the loop, hanging from a ceiling) is fine,
# and a belly scrape has the normal along up.
func _check_crash(delta: float) -> void:
	if crashed or finished:
		return
	var physics := PhysicsServer2D.body_get_direct_state(body.get_rid())
	var up := Vector2.UP.rotated(body.global_rotation)
	var on_roof := false
	for i in physics.get_contact_count():
		if physics.get_contact_local_normal(i).dot(up) < -0.5:
			on_roof = true
	_roof_time = _roof_time + delta if on_roof else 0.0
	if _roof_time >= crash_time:
		_end_run("CRASHED")
	elif body.global_position.y > fall_limit:
		_end_run("FELL")
	var stalled := battery <= 0.0 and not infinite_energy and body.linear_velocity.length() < stall_speed
	_stalled_time = _stalled_time + delta if stalled else 0.0
	if _stalled_time >= stall_time:
		_end_run("OUT OF BATTERY")

func _end_run(reason: String) -> void:
	crashed = true
	crash_reason = reason

# Which extra road layers the car's three bodies touch, besides the ground (layer 1). The loop uses this to put the car in a lane.
func set_road_layers(layers: int) -> void:
	road_layers = layers
	for part in [body, rear_wheel, front_wheel]:
		part.collision_mask = 1 | layers

# A spring and a shock absorber between the body and a wheel, pushing along the groove.
func _push_spring(spring: Dictionary) -> void:
	var wheel: RigidBody2D = spring["wheel"]
	var transform: Transform2D = body.global_transform
	var mount: Vector2 = transform * spring["mount"]
	var axis: Vector2 = transform.basis_xform(spring["axis"])

	var length: float = (wheel.global_position - mount).dot(axis)
	var from_centre: Vector2 = mount - transform * body.center_of_mass
	var mount_velocity: Vector2 = body.linear_velocity + Vector2(-from_centre.y, from_centre.x) * body.angular_velocity
	var squash_speed: float = (wheel.linear_velocity - mount_velocity).dot(axis)

	var force: float = spring_stiffness * (rest_length - length) - spring_damping * squash_speed
	var limit: float = spring_stiffness * max_travel * 2.0   # keeps a hard landing from sending a huge push
	force = clampf(force, -limit, limit)

	wheel.apply_central_force(axis * force)
	body.apply_force(-axis * force, mount - body.global_position)

# Only the rear wheel is driven. Right pushes forward, Left brakes while rolling forward, then reverses.
func _drive(delta: float) -> void:
	if controls_dead():
		return
	var throttle: float = Input.get_axis("ui_left", "ui_right")
	if throttle == 0.0:
		return
	var spin: float = rear_wheel.angular_velocity
	var battery_empty: bool = battery <= 0.0 and not infinite_energy
	var braking := false
	var torque := 0.0
	if throttle > 0.0:
		torque = motor_torque * torque_scale * clampf(1.0 - spin / max_angular_velocity, 0.0, 1.0)
	elif spin > 1.0:
		# Braking pushes against the spin, but never hard enough to turn the wheel backwards in one step.
		var inertia: float = PhysicsServer2D.body_get_param(rear_wheel.get_rid(), PhysicsServer2D.BODY_PARAM_INERTIA)
		torque = -minf(braking_torque * torque_scale, spin * inertia / delta)
		braking = true
	else:
		torque = -reverse_torque * torque_scale * clampf(1.0 + spin / max_angular_velocity, 0.0, 1.0)
	if battery_empty and not braking:
		return                                  # no electricity, so the motor does nothing; the brake still works
	rear_wheel.apply_torque(torque)
	body.apply_torque(-torque * torque_reaction)    # the motor pushes the body back as hard as it pushes the wheel: the nose lifts under gas

	if infinite_energy:
		return
	# The motor's power is its twist times how fast the wheel turns. Braking gives some of it back.
	var peak_power: float = motor_torque * torque_scale * max_angular_velocity / 4.0
	var used: float = battery_drain_rate * absf(torque * spin) / peak_power * delta
	if braking:
		add_battery(used * regen_share)
	else:
		battery = maxf(battery - used, 0.0)
