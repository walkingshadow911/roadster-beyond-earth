extends Node2D

# One suction fan. Put it as a child of the car body, under the belly. Its feeler (a short line along its Y axis, which
# points out of the car's underside) finds the surface below, and the fan pulls the car along that axis, toward the surface.
# The pull is applied to the wheel on the fan's side, not to the body: the tyres grip harder, and the springs only carry the
# car's own weight, so the body never sinks onto the road.
# The battery and the surface angle come from the car (the body's parent).

@export var action := &"ui_down"                    # the key that turns it on (held)
@export var pull := 7000.0                          # force on the car at full strength
@export var reach := 80.0                           # px the feeler can see; full strength inside half of it, fading to nothing at the end
@export var battery_use_rate := 1.5                 # battery per second while it is pulling
@export var max_surface_angle := 180.0              # degrees between the surface's outward direction and straight up; no pull on steeper surfaces
@export var glow_colour := Color(0.4, 0.85, 1.0)

@onready var body: RigidBody2D = get_parent()
@onready var car: Node2D = body.get_parent()
@onready var feeler: RayCast2D = $Feeler

var active := false
var glow := 0.0                                     # how strong the effect looks, 0 to 1: it eases in and out
var wheel: RigidBody2D
var _hit := Vector2.ZERO                            # where the feeler touches the road, in the fan's own space (kept while pulling)
var _hit_normal := Vector2.UP                       # the road's outward direction there, in the fan's own space
var _has_hit := false

func _ready() -> void:
	add_to_group("fans")                        # the car asks the group whether any fan is pulling
	wheel = car.get_node("RearWheel") if position.x < 0.0 else car.get_node("FrontWheel")
	feeler.target_position = Vector2(0, reach)
	feeler.add_exception(body)
	feeler.add_exception(car.get_node("RearWheel"))
	feeler.add_exception(car.get_node("FrontWheel"))

func _physics_process(delta: float) -> void:
	active = false
	if not car.controls_dead() and Input.is_action_pressed(action) and (car.battery > 0.0 or car.infinite_energy):
		feeler.collision_mask = body.collision_mask       # sees the same roads the car touches
		feeler.force_raycast_update()
		if feeler.is_colliding():
			var normal := feeler.get_collision_normal()
			if absf(normal.angle_to(Vector2.UP)) <= deg_to_rad(max_surface_angle):
				var distance := global_position.distance_to(feeler.get_collision_point())
				var strength := clampf((reach - distance) / (reach * 0.5), 0.0, 1.0)
				var axis := Vector2.DOWN.rotated(global_rotation)       # a fan pulls along its own axis, out of the belly
				wheel.apply_central_force(axis * pull * strength)
				active = true
				_has_hit = true
				_hit = to_local(feeler.get_collision_point())
				_hit_normal = normal.rotated(-global_rotation)
				if not car.infinite_energy:
					car.battery = maxf(car.battery - battery_use_rate * delta, 0.0)
	var before := glow
	if not active and glow <= 0.0:
		_has_hit = false
	glow = 0.0 if car.controls_dead() else move_toward(glow, 1.0 if active else 0.0, delta * 6.0)    # a crash cuts the glow at once
	if glow > 0.0 or before > 0.0:
		queue_redraw()

# The suction, drawn in the fan's own space (+Y points out of the belly toward the road): a soft cone of light from the fan to the road,
# streaks of air that are pulled up from the road into the fan (faster as they near it), a spinning rotor under the belly seen from a low
# angle, rings that shrink inward on the road where it is being pulled, and a few specks of dust lifted off it. Everything fades with `glow`.
func _draw() -> void:
	if glow <= 0.0:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var hit := _hit if _has_hit else Vector2(0.0, reach * 0.6)
	var axis := hit.normalized()
	var side := Vector2(-axis.y, axis.x)
	var bright := glow_colour.lightened(0.45)
	# the cone of light, strongest at the fan
	draw_polygon(PackedVector2Array([side * -6.0, side * 6.0, hit + side * 32.0, hit - side * 32.0]),
		PackedColorArray([Color(glow_colour, 0.22 * glow), Color(glow_colour, 0.22 * glow), Color(glow_colour, 0.0), Color(glow_colour, 0.0)]))
	# streaks of air pulled from the road into the fan
	for i in 14:
		var seed := i * 0.6180339
		var speed := 1.0 + 0.7 * fposmod(seed * 7.0, 1.0)
		var phase := fposmod(t * speed + seed, 1.0)                                 # 0 at the road, 1 at the fan
		var lateral := (fposmod(seed * 13.0, 1.0) - 0.5) * 64.0 * (1.0 - phase * phase)
		var here := hit.lerp(axis * 9.0, pow(phase, 1.7)) + side * lateral
		var before := hit.lerp(axis * 9.0, pow(maxf(phase - 0.09, 0.0), 1.7)) + side * lateral * (1.0 + 0.1)
		var fade := sin(phase * PI) * glow
		draw_line(before, here, Color(bright, 0.85 * fade), 1.6, true)
		draw_circle(here, 1.3, Color(1.0, 1.0, 1.0, 0.9 * fade))
	# the rotor: a ring and six blades, flattened because we see it edge-on, spinning
	draw_set_transform(Vector2(0.0, 9.0), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 16.0, Color(glow_colour, 0.18 * glow))
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 28, Color(bright, 0.8 * glow), 1.8, true)
	for k in 6:
		var angle := t * 16.0 + k * TAU / 6.0
		draw_line(Vector2.from_angle(angle) * 3.0, Vector2.from_angle(angle) * 14.0, Color(1.0, 1.0, 1.0, 0.65 * glow), 1.8, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# where the road is pulled: rings that shrink inward, lying along the road's surface, and a few lifted specks
	if _has_hit:
		draw_set_transform(hit, _hit_normal.angle() + PI / 2.0, Vector2(1.0, 0.26))
		for k in 3:
			var ring := fposmod(t * 1.7 + k / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 40.0 * (1.0 - ring) + 3.0, 0.0, TAU, 32, Color(bright, 0.75 * sin(ring * PI) * glow), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 6:
			var lift := fposmod(t * 1.3 + k * 0.37, 1.0)
			var across := (fposmod(k * 0.71, 1.0) - 0.5) * 50.0 * (1.0 - lift)
			var speck := hit + side * across - axis * lift * 22.0
			draw_circle(speck, 1.6 * (1.0 - lift * 0.5), Color(0.95, 0.8, 0.6, 0.7 * (1.0 - lift) * glow))
