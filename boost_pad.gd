extends Area2D

# A boost pad: a lens-shaped strip inlaid in the road that kicks the car forward. It follows the road's own curve exactly: the track gives it
# `surface`, the road under it (points local to the pad), so it lies flush on hills and bumps, tapers to nothing at both ends, and its
# sensor (the zone above the strip) follows the same curve. Any part of the car touching the sensor counts, once per `cooldown` seconds,
# and the kick goes along the road where the car touched it.
# The look: a dark inlay sunk into the surface with a glowing edge, light dashes running forward along it, and a faint curtain of light over
# the sensor zone. Everything brightens for a moment after it fires.

@export var speed_gain := 500.0                     # px/s added to the car, along the road
@export var cooldown := 1.0                         # seconds before the same pad can fire again
@export var length := 160.0
@export var colour := Color(1.0, 0.7, 0.2)

const STEP := 8.0                                   # px between the road points the track gives it
const SENSOR_HEIGHT := 36.0                         # how far above the road the sensor reaches
const INLAY_DEPTH := 6.0                            # how far the dark strip is sunk into the road, in the middle
const CURTAIN_HEIGHT := 26.0                        # how high the faint curtain of light reaches, in the middle
const FLOW_SPEED := 150.0                           # px/s the light dashes run forward

var surface := PackedVector2Array()                 # the road under the pad, local to it: x from -length/2 to length/2, y relative to the pad's origin
var _since := 99.0                                  # seconds since it last fired
var _time := 0.0

@onready var sensor: CollisionPolygon2D = $Sensor

func _ready() -> void:
	if surface.is_empty():                           # not given a road: lie flat
		surface = PackedVector2Array([Vector2(-length / 2.0, 0.0), Vector2(length / 2.0, 0.0)])
	var zone := PackedVector2Array()
	for point in surface:
		zone.append(point + Vector2(0.0, -2.0))
	for i in range(surface.size() - 1, -1, -1):
		zone.append(surface[i] + Vector2(0.0, -SENSOR_HEIGHT))
	sensor.polygon = zone
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	var car := body.get_parent()
	if _since >= cooldown and car.has_method("boost"):
		car.boost(_tangent_at(to_local(body.global_position).x), speed_gain)
		_since = 0.0

func _physics_process(delta: float) -> void:
	_since += delta

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

# The road's height under the pad at local x (a straight line between the two nearest points).
func _y_at(x: float) -> float:
	var span := surface[surface.size() - 1].x - surface[0].x
	var u := clampf((x - surface[0].x) / span, 0.0, 1.0) * (surface.size() - 1)
	var i := mini(int(u), surface.size() - 2)
	return lerpf(surface[i].y, surface[i + 1].y, u - i)

# A unit vector along the road at local x, pointing forward (toward +x): the way a car is kicked.
func _tangent_at(x: float) -> Vector2:
	var local := clampf(x, surface[0].x + 2.0, surface[surface.size() - 1].x - 2.0)
	return Vector2(4.0, _y_at(local + 2.0) - _y_at(local - 2.0)).normalized()

# 0 at the ends of the pad, 1 over most of its length: how much of everything is shown at local x, so it grows out of the road and fades into it.
func _envelope(x: float) -> float:
	var t := (x - surface[0].x) / (surface[surface.size() - 1].x - surface[0].x)
	return smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))

func _draw() -> void:
	var glow := 1.0 + maxf(0.4 - _since, 0.0) * 2.5                      # brighter for a moment after it fires
	var bright := colour.lerp(Color.WHITE, clampf(glow - 1.0, 0.0, 1.0) * 0.6)
	var last := surface.size() - 1

	# the faint curtain of light over the sensor zone: clear at the top
	for i in last:
		var a := surface[i]
		var b := surface[i + 1]
		var ea := _envelope(a.x)
		var eb := _envelope(b.x)
		draw_polygon(
			PackedVector2Array([a, b, b + Vector2(0.0, -CURTAIN_HEIGHT * eb), a + Vector2(0.0, -CURTAIN_HEIGHT * ea)]),
			PackedColorArray([Color(bright, 0.2 * ea * glow), Color(bright, 0.2 * eb * glow), Color(bright, 0.0), Color(bright, 0.0)]))

	# the dark inlay, sunk into the road, thickest in the middle and nothing at the ends
	for i in last:
		var a := surface[i]
		var b := surface[i + 1]
		var da := INLAY_DEPTH * _envelope(a.x)
		var db := INLAY_DEPTH * _envelope(b.x)
		draw_polygon(
			PackedVector2Array([a + Vector2(0.0, -0.5), b + Vector2(0.0, -0.5), b + Vector2(0.0, db), a + Vector2(0.0, da)]),
			PackedColorArray([Color(0.1, 0.07, 0.07), Color(0.1, 0.07, 0.07), Color(0.03, 0.02, 0.03), Color(0.03, 0.02, 0.03)]))

	# the glowing edge along the top of the inlay: a soft wide line and a thin bright one
	var soft := PackedVector2Array()
	var soft_colours := PackedColorArray()
	var edge := PackedVector2Array()
	var edge_colours := PackedColorArray()
	for point in surface:
		var e := _envelope(point.x)
		soft.append(point + Vector2(0.0, -0.5))
		soft_colours.append(Color(bright, 0.28 * e * glow))
		edge.append(point + Vector2(0.0, -0.5))
		edge_colours.append(Color(bright, 0.95 * e))
	draw_polyline_colors(soft, soft_colours, 7.0, true)
	draw_polyline_colors(edge, edge_colours, 1.8, true)

	# light dashes flowing forward along the inlay
	var half := length / 2.0
	for k in int(length / 40.0) + 1:
		var start := fposmod(_time * FLOW_SPEED + k * 40.0, length + 40.0) - half - 20.0
		var dash := PackedVector2Array()
		var dash_colours := PackedColorArray()
		for j in 5:
			var x := start + j * 4.0
			if x <= -half or x >= half:
				continue
			dash.append(Vector2(x, _y_at(x) + 2.2))
			dash_colours.append(Color(1.0, 0.95, 0.8, 0.9 * _envelope(x) * glow * (0.35 + 0.65 * j / 4.0)))
		if dash.size() >= 2:
			draw_polyline_colors(dash, dash_colours, 2.2, true)
