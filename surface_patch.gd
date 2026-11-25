extends Node2D

# A patch of road with its own grip or push: ice, tar or a conveyor belt. track.gd gives it the road's surface points for the stretch
# (world positions; this node sits at the origin) and the kind. It lays a thin strip of collision a couple of pixels above the road,
# so the wheels touch the strip and not the road underneath, and draws a coloured band on top.
#   ice:  almost no grip. The motor only spins the wheels and braking does almost nothing.
#   tar:  normal grip, but it drags the car: while a wheel is on it, every part of the car is pulled back in proportion to its speed.
#         In the air nothing drags, so a flight over it is free.
#   belt: the strip itself moves backwards (`constant_linear_velocity`), so the wheels are carried back and you must out-drive it.
# The numbers for each kind are in KINDS.

const KINDS := {
	"ice": {
		"friction": 0.03, "drag": 0.0, "belt": 0.0,
		"top": Color(0.62, 0.8, 0.95, 0.95), "deep": Color(0.08, 0.12, 0.2, 0.95), "edge": Color(0.85, 0.95, 1.0),
	},
	"tar": {
		"friction": 1.5, "drag": 6.0, "belt": 0.0,
		"top": Color(0.16, 0.14, 0.17, 1.0), "deep": Color(0.02, 0.02, 0.03, 1.0), "edge": Color(0.45, 0.4, 0.5),
	},
	"belt": {
		"friction": 1.5, "drag": 0.0, "belt": 450.0,
		"top": Color(0.3, 0.27, 0.25, 1.0), "deep": Color(0.07, 0.06, 0.06, 1.0), "edge": Color(1.0, 0.55, 0.2),
	},
}
const LIFT := 2.0              # px the strip sits above the road
const TAPER := 48.0            # px at each end over which the strip rises from the road, so a wheel meets no step
const THICK := 40.0            # px of collision under the strip's top
const BAND := 24.0             # px of coloured band drawn

var kind := "ice"
var target: Node2D             # the car's body; the car is its parent
var x_from := 0.0
var x_to := 0.0
var _top := PackedVector2Array()
var _spec: Dictionary
var _t := 0.0

func build(points: PackedVector2Array, patch_kind: String, car_body: Node2D) -> void:
	kind = patch_kind
	target = car_body
	_spec = KINDS[kind]
	x_from = points[0].x
	x_to = points[points.size() - 1].x
	_top = PackedVector2Array()
	for p in points:
		var rise := smoothstep(x_from, x_from + TAPER, p.x) * (1.0 - smoothstep(x_to - TAPER, x_to, p.x))
		_top.append(Vector2(p.x, p.y - LIFT * rise))
	var body := StaticBody2D.new()
	var material := PhysicsMaterial.new()
	material.friction = _spec["friction"]
	body.physics_material_override = material
	body.constant_linear_velocity = Vector2(-float(_spec["belt"]), 0.0)
	var shape := CollisionPolygon2D.new()
	var outline := _top.duplicate()
	for i in range(_top.size() - 1, -1, -1):
		outline.append(_top[i] + Vector2(0.0, THICK))
	shape.polygon = outline
	body.add_child(shape)
	add_child(body)

func _physics_process(delta: float) -> void:
	var drag: float = _spec.get("drag", 0.0)
	if drag <= 0.0 or target == null:
		return
	var car := target.get_parent()
	if car.in_air or car.controls_dead() or target.global_position.x < x_from or target.global_position.x > x_to:
		return
	for part: RigidBody2D in [car.body, car.rear_wheel, car.front_wheel]:
		part.apply_central_force(Vector2(-part.linear_velocity.x * part.mass * drag, 0.0))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	if _top.size() < 2:
		return
	var band := PackedVector2Array(_top)
	var colours := PackedColorArray()
	for i in _top.size():
		colours.append(_spec["top"])
	for i in range(_top.size() - 1, -1, -1):
		band.append(_top[i] + Vector2(0.0, BAND))
		colours.append(_spec["deep"])
	draw_polygon(band, colours)
	draw_polyline(_top, _spec["edge"], 2.5, true)
	match kind:
		"ice":
			_draw_glints()
		"tar":
			_draw_bubbles()
		"belt":
			_draw_ridges()

func _y_at(x: float) -> float:
	var i := clampi(int((x - x_from) / (x_to - x_from) * (_top.size() - 1)), 0, _top.size() - 1)
	return _top[i].y

# Short pale slashes that flash and fade at fixed spots along the ice.
func _draw_glints() -> void:
	var x := x_from + 40.0
	var n := 0
	while x < x_to - 40.0:
		var flash := maxf(0.0, sin(_t * 1.6 + n * 2.3))
		var y := _y_at(x) + 5.0
		draw_line(Vector2(x, y + 4.0), Vector2(x + 14.0, y - 2.0), Color(1, 1, 1, 0.7 * flash), 2.0)
		x += 70.0 + (n % 3) * 23.0
		n += 1

# Slow bubbles that rise out of the tar and pop.
func _draw_bubbles() -> void:
	var x := x_from + 60.0
	var n := 0
	while x < x_to - 60.0:
		var life := fposmod(_t * (0.25 + (n % 4) * 0.07) + n * 0.37, 1.0)
		var y := _y_at(x) + 12.0 - life * 22.0
		var radius := 2.0 + 4.0 * life
		draw_arc(Vector2(x, y), radius, 0.0, TAU, 12, Color(0.55, 0.5, 0.62, 1.0 - life), 1.5, true)
		x += 55.0 + (n % 3) * 19.0
		n += 1

# Dark ridges that run backwards along the belt, the way it carries you.
func _draw_ridges() -> void:
	var speed: float = _spec["belt"]
	var gap := 30.0
	var offset := fposmod(-speed * _t, gap)
	var x := x_from + offset
	while x < x_to:
		if x > x_from:
			var y := _y_at(x)
			draw_line(Vector2(x, y + 1.0), Vector2(x, y + BAND), Color(0.0, 0.0, 0.0, 0.6), 3.0)
			draw_line(Vector2(x - 6.0, y + 1.0), Vector2(x, y + 6.0), Color(1.0, 0.55, 0.2, 0.5), 2.0)
		x += gap
