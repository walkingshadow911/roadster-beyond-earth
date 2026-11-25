extends Area2D

# The portal: a flat circle facing the camera, drawn by code (a fiery cracked ring, a swirling white-gold vortex with a violet edge,
# drifting embers). It faces the screen like the sun does, and the car is drawn in front of it.
# Put your own picture in `picture` and it is shown instead, scaled to the same size; the code drawing is then hidden.
# Everything is a function of one clock, so nothing here keeps state besides `_t`.
# The fly-in: when the car enters, its controls go dead, its three bodies are frozen and carried to the portal's middle along a
# spiral while they shrink and fade, the swirl speeds up and the core flares, then the screen goes white. `finished` is sent after the
# white has held for a moment; whatever comes next (the world change) listens to it. `flash_peak` is sent when the screen is fully white.
# The sensor: an invisible circle in the middle (`sensor_share` of the radius). When any part of the car touches it, `entered(car)` is
# sent once and `triggered` turns true. Missing it does nothing. Tick `show_sensor` to see the circle while tuning.

@export var picture: Texture2D                       # your image (leave empty to use the drawing)
@export var radius := 280.0                          # outer edge of the ring (the car is about 210 px long)
@export var ring_width := 46.0                       # thickness of the fiery ring
@export var swirl_speed := 1.0                       # how fast the vortex turns (the fly-in will raise this)
@export var embers := 46                             # how many sparks drift off the ring
@export var seed_value := 7
@export var sensor_share := 0.6                      # the sensor's radius as a share of `radius`: the car must really go in
@export var show_sensor := false                     # draw the sensor circle (green) for tuning
@export_group("Fly-in")
@export var fly_time := 1.5                          # seconds for the car to reach the middle
@export var fly_turn := 2.2                          # radians the car swings round the middle on the way in
@export var fly_swirl := 6.0                         # the swirl speed it reaches by the end (1 is normal)
@export var flash_hold := 0.4                        # seconds the screen stays white before `finished`

signal entered(car: Node)
signal flash_peak
signal finished

const SEGMENTS := 240                                # the ring is drawn as this many short arcs, each flickering by itself
const ARMS := 5                                      # spiral arms in the vortex
const HOT := Color(1.0, 0.93, 0.7)                   # white-gold
const MOLTEN := Color(1.0, 0.45, 0.08)               # orange
const DEEP := Color(0.55, 0.1, 0.03)                 # dark red between the hot spots
const VIOLET := Color(0.32, 0.12, 0.5)               # the vortex's edge

var triggered := false                               # true once the car has gone in
var _t := 0.0
var _fly := -1.0                                     # seconds into the fly-in, or -1 when it is not running
var _flash: ColorRect
var _parts: Array[Dictionary] = []                   # per car body: the body and where it started (position, rotation) round the middle
var _car: Node2D
var _peaked := false
var _flare := 0.0                                    # 0 to 1 during the fly-in: the core grows and the halo brightens
var _spin := 0.0                                     # the vortex's turn, so changing swirl_speed doesn't jerk it
var _cracks: Array[Vector3] = []                     # (angle, length, width) of the dark cracks, made once
var _ember_seed: Array[Vector3] = []                 # (angle, speed, phase) per ember, made once

func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius * sensor_share
	$Sensor.shape = shape
	body_entered.connect(_on_body_entered)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 34:
		_cracks.append(Vector3(rng.randf() * TAU, rng.randf_range(0.5, 1.0), rng.randf_range(2.0, 4.0)))
	for i in embers:
		_ember_seed.append(Vector3(rng.randf() * TAU, rng.randf_range(0.18, 0.45), rng.randf()))

func _on_body_entered(body: Node) -> void:
	var car := body.get_parent()
	if triggered or not car.has_method("collect"):       # only the car (its body and wheels), once
		return
	triggered = true
	set_deferred("monitoring", false)
	entered.emit(car)
	get_tree().call_group("sounds", "portal_swell")
	_start_fly_in.call_deferred(car)                     # a physics callback can't freeze bodies, so it waits a moment

func _start_fly_in(car: Node2D) -> void:
	_car = car
	car.finished = true
	for body: RigidBody2D in [car.body, car.rear_wheel, car.front_wheel]:
		var at := body.global_position
		var turned := body.global_rotation
		body.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
		body.freeze = true
		body.global_position = at                        # a body that becomes kinematic jumps to where it was first placed, so put it back
		body.global_rotation = turned
		_parts.append({"body": body, "rel": at - global_position, "rot": turned})
	var layer := CanvasLayer.new()
	layer.layer = 50                                     # above the HUD and the touch buttons
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)
	add_child(layer)
	_fly = 0.0

# One step of the fly-in. `k` goes 0 to 1 over `fly_time`. The car eases in (slow, then fast), swings round the middle, shrinks to
# a dot and fades; the last third of the time the white comes up.
func _fly_step(delta: float) -> void:
	_fly += delta
	var k := clampf(_fly / fly_time, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var shrink := lerpf(1.0, 0.03, e * e)
	for part in _parts:
		var body: RigidBody2D = part["body"]
		body.global_position = global_position + (part["rel"] as Vector2).rotated(e * fly_turn) * shrink
		body.global_rotation = part["rot"] + e * fly_turn
		body.scale = Vector2(shrink, shrink)
	_car.modulate.a = 1.0 - smoothstep(0.55, 1.0, k)
	swirl_speed = lerpf(1.0, fly_swirl, e)
	_flare = e
	_flash.color.a = smoothstep(0.6, 1.0, k)
	if k >= 1.0 and not _peaked:
		_peaked = true
		flash_peak.emit()
	if _fly >= fly_time + flash_hold:
		_fly = -1.0
		finished.emit()

func _process(delta: float) -> void:
	if _fly >= 0.0:
		_fly_step(delta)
	_t += delta
	_spin += delta * swirl_speed
	queue_redraw()

func _draw() -> void:
	if picture != null:
		var s := radius * 2.0 * 1.04
		draw_circle(Vector2.ZERO, radius * 1.4, Color(1.0, 0.35, 0.1, 0.05 + 0.1 * _flare))      # a soft halo round the gate, brighter in the fly-in
		draw_texture_rect(picture, Rect2(-s / 2.0, -s / 2.0 - s * 0.01, s, s), false)
		if _flare > 0.0:
			draw_circle(Vector2.ZERO, radius * (0.2 + 0.6 * _flare), Color(1, 1, 1, 0.9 * _flare))   # the core flares white as the car goes in
	else:
		_draw_halo()
		_draw_vortex()
		_draw_ring()
		_draw_embers()
	if show_sensor:
		draw_arc(Vector2.ZERO, radius * sensor_share, 0.0, TAU, 96, Color(0.2, 1.0, 0.4, 0.9), 3.0, true)

# A soft orange light spilling out of the ring, made from stacked see-through discs.
func _draw_halo() -> void:
	for i in 14:
		var k := i / 13.0
		draw_circle(Vector2.ZERO, radius * (1.55 - k * 0.55), Color(1.0, 0.4, 0.1, (0.018 + 0.012 * k) * (1.0 + _flare * 1.5)))

# Inside the ring: a disc fading from violet at the edge to white-gold in the middle, with spiral arms turning over it.
func _draw_vortex() -> void:
	var inner := radius - ring_width * 0.6
	for i in 56:
		var k := i / 55.0                                      # 0 at the edge, 1 in the middle
		var c := VIOLET.lerp(MOLTEN, smoothstep(0.0, 0.55, k)).lerp(HOT, smoothstep(0.45, 1.0, k))
		draw_circle(Vector2.ZERO, inner * (1.0 - k * 0.97), c)
	for a in ARMS:
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		var base := TAU * a / ARMS + _spin * 1.1
		for j in 40:
			var u := j / 39.0                                  # 0 in the middle, 1 at the edge
			var r := inner * (0.04 + u * 0.96)
			var ang := base + (1.0 - u) * 5.2                  # the arm winds in toward the middle
			points.append(Vector2(cos(ang), sin(ang)) * r)
			colours.append(Color(1.0, 0.95, 0.8, 0.55 * sin(u * PI) + 0.05))
		draw_polyline_colors(points, colours, 10.0, true)
	var pulse := 0.5 + 0.5 * sin(_t * 2.3)
	draw_circle(Vector2.ZERO, inner * (0.16 + 0.03 * pulse + 0.5 * _flare), Color(1, 1, 1, 0.9))
	draw_circle(Vector2.ZERO, inner * (0.3 + 0.5 * _flare), Color(1, 0.95, 0.75, 0.25))

# The ring: three layers of short arcs (a wide dark red base, molten orange, a thin white-hot line). The heat is a smooth wave
# around the ring that slowly drifts, so hot patches glide along it and neighbouring arcs never differ much; then dark cracks.
func _draw_ring() -> void:
	var step := TAU / SEGMENTS
	var mid := radius - ring_width / 2.0
	for i in SEGMENTS:
		var a0 := i * step
		var heat := _heat(a0)
		draw_arc(Vector2.ZERO, mid, a0 - 0.01, a0 + step + 0.01, 4, DEEP.lerp(MOLTEN, 0.25 + 0.5 * heat), ring_width, true)
		draw_arc(Vector2.ZERO, mid + ring_width * 0.1, a0 - 0.01, a0 + step + 0.01, 4,
				MOLTEN.lerp(HOT, heat * heat * 0.6), ring_width * 0.5, true)
		draw_arc(Vector2.ZERO, radius - ring_width * 0.85, a0 - 0.01, a0 + step + 0.01, 4,
				Color(HOT, 0.2 + 0.7 * heat * heat), ring_width * 0.12, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 128, Color(1.0, 0.7, 0.3, 0.8), 2.0, true)           # bright outer edge
	for crack in _cracks:
		var dir := Vector2(cos(crack.x), sin(crack.x))
		var from := dir * (radius - ring_width * 0.05)
		var to := dir * (radius - ring_width * crack.y)
		var mid_point := (from + to) / 2.0 + dir.orthogonal() * ring_width * 0.12
		draw_polyline(PackedVector2Array([from, mid_point, to]), Color(0.06, 0.03, 0.03, 0.85), crack.z)

func _heat(angle: float) -> float:
	var h := sin(angle * 3.0 + _t * 0.9) + 0.6 * sin(angle * 7.0 - _t * 1.7) + 0.35 * sin(angle * 17.0 + _t * 3.1)
	return clampf(0.5 + h * 0.3, 0.0, 1.0)

# Sparks leave the ring, drift outward and up, and fade. Position and fade are worked out from the clock alone.
func _draw_embers() -> void:
	for e in _ember_seed:
		var life := fposmod(_t * e.y + e.z, 1.0)               # 0 at the ring, 1 gone
		var dir := Vector2(cos(e.x), sin(e.x))
		var at := dir * (radius - ring_width * 0.4 + life * radius * 0.35) + Vector2(0.0, -life * life * 90.0)
		var size := 3.2 * (1.0 - life) + 0.8
		draw_circle(at, size * 2.2, Color(1.0, 0.4, 0.1, 0.18 * (1.0 - life)))
		draw_circle(at, size, Color(1.0, 0.85, 0.5, 1.0 - life))
