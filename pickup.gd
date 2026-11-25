extends Area2D

# A pickup orb. Touching it with any part of the car hands the car its contents (the car's collect) and it pops.
# Two kinds: `battery` (electric blue, your lightning bolt picture: refills the battery for the motor and fans) and `nitrogen` (green glow, your N2 cylinder picture: a gas
# cylinder: refills the compressed nitrogen for the thrusters). The track places these as children of the ground pieces,
# so they vanish behind you like the ground does. Set `kind` before adding the orb to the tree.

@export_enum("battery", "nitrogen") var kind := "battery"
@export var battery_amount := 20.0                  # battery added by a battery orb
@export var nitrogen_amount := 25.0                 # nitrogen added by a nitrogen tank

const BATTERY_COLOUR := Color(0.3, 0.7, 1.0)        # electric blue, like the battery dial and its symbol
const BATTERY_SYMBOL := preload("res://assets/battery.png")
const NITROGEN_SYMBOL := preload("res://assets/nitrogen.png")
const NITROGEN_COLOUR := Color(0.5, 1.0, 0.7)       # green, like the nitrogen dial and its symbol
const POP_DURATION := 0.25

var _time := randf() * TAU                          # so neighbouring orbs don't bob in step
var _popped := false
var _pop_time := 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if _popped:
		return
	var car := body.get_parent()
	if car.has_method("collect"):
		car.collect(StringName(kind), nitrogen_amount if kind == "nitrogen" else battery_amount)
		_popped = true
		set_deferred("monitoring", false)

func _process(delta: float) -> void:
	_time += delta
	if _popped:
		_pop_time += delta
		if _pop_time >= POP_DURATION:
			queue_free()
	queue_redraw()

func _draw() -> void:
	var colour := NITROGEN_COLOUR if kind == "nitrogen" else BATTERY_COLOUR
	var bob := Vector2(0, sin(_time * 3.0) * 4.0)
	if _popped:
		var t := _pop_time / POP_DURATION               # a ring that grows and fades
		draw_arc(bob, 14.0 + 26.0 * t, 0.0, TAU, 28, Color(colour, 1.0 - t), 3.0)
		return
	draw_circle(bob, 24.0, Color(colour, 0.12))
	draw_circle(bob, 17.0, Color(colour, 0.25))
	var symbol: Texture2D = NITROGEN_SYMBOL if kind == "nitrogen" else BATTERY_SYMBOL
	draw_texture_rect(symbol, Rect2(bob + Vector2(-22.0, -22.0), Vector2(44.0, 44.0)), false)     # your picture, bobbing in its glow
