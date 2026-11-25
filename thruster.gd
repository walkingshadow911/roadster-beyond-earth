extends Node2D

# One lift thruster. Put it as a child of the car body and turn it so its red X axis points the way it pushes the car
# (up, out of the roof). The gas comes out the other way as a short white jet of compressed nitrogen with blurred edges, no longer than a
# wheel is tall, drawn by code (see _draw).
# The car has two, one at the tail and one at the nose, the same distance from its balance point. The tail thruster lifts the
# tail, so the car tips forward (nose down). The nose thruster lifts the nose, so it tips back (nose up). Both together lift
# the whole car. They work on the ground and in the air.
# While Drive (Right) is held, the push leans toward forward by `lean`, so both thrusters together fly the car forward.

@export var action := &"thrust_back"                # the key that fires it
@export var both_action := &"ui_up"                 # a second key that fires it: the one that fires both thrusters together
@export var push := 6500.0                          # force on the car while firing
@export var nitrogen_use_rate := 15.0                   # nitrogen per second while firing
@export var lean := 0.35                            # radians (about 20 degrees) the push leans toward forward while Drive is held
@export var lean_speed := 4.0                       # radians per second the lean moves
@export_group("Exhaust")
@export var exhaust_length := 40.0                  # px the jet reaches at full strength: about a wheel's height (the wheels are 40 px across)
@export var exhaust_width := 12.0                   # px: how wide the jet is at its widest
@export var exhaust_colour := Color(0.94, 0.97, 1.0)  # cold white, with a trace of blue
@export_group("Look")
@export var show_nozzle := true                      # a small dark nozzle mark; off for thrusters under the car, which the body hides

@onready var body: RigidBody2D = get_parent()
@onready var car: Node2D = body.get_parent()

static var _soft: GradientTexture2D                 # one soft round blob (opaque in the middle, clear at the rim) shared by every thruster

var firing := false
var level := 0.0                                    # how strong the jet looks, 0 to 1: it grows quickly and fades out
var lean_level := 0.0                               # how far the push leans toward forward right now (radians): it eases in and out

# The soft blob: white, fully opaque only at the very middle, fading smoothly to nothing at the rim, so nothing drawn with it has a hard edge.
static func _soft_blob() -> GradientTexture2D:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0.0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	return _soft

func _physics_process(delta: float) -> void:
	firing = _can_fire()
	if firing:
		_push(delta)
	var before := level
	level = 0.0 if car.controls_dead() else move_toward(level, 1.0 if firing else 0.0, delta * (12.0 if firing else 6.0))    # a crash cuts the jet at once
	var lean_before := lean_level
	var leaning: bool = Input.is_action_pressed("ui_right") and not car.controls_dead()
	lean_level = move_toward(lean_level, lean if leaning else 0.0, lean_speed * delta)
	if level > 0.0 or before > 0.0 or lean_level != lean_before:
		queue_redraw()

func _can_fire() -> bool:
	if car.controls_dead() or not (Input.is_action_pressed(action) or Input.is_action_pressed(both_action)):
		return false
	return car.nitrogen > 0.0 or car.infinite_energy

func _push(delta: float) -> void:
	var direction := Vector2.RIGHT.rotated(global_rotation + lean_level)
	body.apply_force(direction * push, global_position - body.global_position)
	if not car.infinite_energy:
		car.nitrogen = maxf(car.nitrogen - nitrogen_use_rate * delta, 0.0)

# The nozzle, then the jet: three soft blobs stretched along it (a wide faint one, a denser one, a bright narrow one), each brightest at the
# nozzle and fading to nothing at the tip and the sides. Only the half of the blob that runs from clear to opaque is used. Nothing is
# longer than `exhaust_length`.
func _draw() -> void:
	if show_nozzle:
		draw_rect(Rect2(-1.0, -3.0, 5.0, 6.0), Color(0.1, 0.1, 0.13))
		draw_line(Vector2(-1.0, -3.0), Vector2(-1.0, 3.0), Color(0.6, 0.6, 0.65), 1.5)
	if level <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, lean_level)        # the jet leans with the push
	var blob := _soft_blob()
	var half := Rect2(0.0, 0.0, blob.width / 2.0, blob.height)       # the left half: clear at the edge, opaque in the middle
	var length := exhaust_length * level * randf_range(0.94, 1.0)
	var layers := [[1.0, 1.5, 0.35, exhaust_colour], [0.75, 0.9, 0.8, exhaust_colour], [0.45, 0.45, 0.95, Color.WHITE]]
	for layer in layers:
		var long: float = length * layer[0]
		var wide: float = exhaust_width * layer[1]
		var colour: Color = layer[3]
		draw_texture_rect_region(blob, Rect2(-long, -wide, long, wide * 2.0), half, Color(colour, float(layer[2]) * level))
