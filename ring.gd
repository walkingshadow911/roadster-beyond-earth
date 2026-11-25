extends Area2D

# A glowing ring hung in the air. Flying any part of the car through it refills `amount` of `kind` (nitrogen or battery), once, and it
# bursts. A row of them along a flight path shows where to aim. It is a sensor only: nothing collides with it.

@export_enum("nitrogen", "battery") var kind := "nitrogen"
@export var amount := 12.0
@export var radius := 52.0
@export var picture: Texture2D                       # the ring picture (assets/ring.png); empty: a ring drawn by code

const COLOURS := {"nitrogen": Color(0.55, 1.0, 0.85), "battery": Color(0.3, 0.7, 1.0)}
const POP_TIME := 0.3

var _t := randf() * TAU
var _popped := false
var _pop := 0.0

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius * 0.8                         # the opening, not the rim
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	var car := body.get_parent()
	if _popped or not car.has_method("collect"):
		return
	car.collect(StringName(kind), amount)
	_popped = true
	set_deferred("monitoring", false)

func _process(delta: float) -> void:
	_t += delta
	if _popped:
		_pop += delta
		if _pop >= POP_TIME:
			queue_free()
	queue_redraw()

func _draw() -> void:
	var colour: Color = COLOURS[kind]
	var grow := 1.0 + (_pop / POP_TIME) * 0.8
	var fade := 1.0 - (_pop / POP_TIME)
	var r := radius * grow
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(Vector2.ZERO, r * 1.5, Color(colour, 0.07 * fade))
	draw_circle(Vector2.ZERO, r * 1.2, Color(colour, 0.1 * fade))
	if picture != null:                                  # the picture is a mint-teal ring; a battery ring is tinted blue
		var s := r * 2.0 * 1.16 * (1.0 + 0.03 * pulse)
		var tint := Color(1, 1, 1, fade) if kind == "nitrogen" else Color(0.55, 0.75, 1.0, fade)
		draw_texture_rect(picture, Rect2(-s / 2.0, -s / 2.0, s, s), false, tint)
		return
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(colour, (0.35 + 0.15 * pulse) * fade), 10.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1, 1, 1, (0.8 + 0.2 * pulse) * fade), 3.0, true)
	for i in 4:                                          # sparks running round the ring
		var a := _t * 2.0 + i * TAU / 4.0
		draw_circle(Vector2(cos(a), sin(a)) * r, 3.5, Color(1, 1, 1, fade))
