extends CanvasLayer

# The heads-up display, drawn by code on `Gauges`: two round dials in the top corners, Battery top-left (electric blue, your bolt picture) and Nitrogen
# top-right (green, your N2 cylinder picture), and nothing at the top-centre. Each dial is a
# riveted rust-iron bezel round a dark face, with a 270 degree arc of 24 notched segments that fills clockwise, the icon in the
# middle and the percentage under it. The arc has a pale ghost where the level just was (it drains away slowly, so you see what a
# burst of thrust or a hard climb just cost). A dial flashes in its own colour when a pickup refills it, and turns red and pulses
# when it is low. It only reads the car and the worlds; they don't know it exists.

@export_node_path("Node2D") var car_path: NodePath = ^"../Car"
@export_node_path("Node") var worlds_path: NodePath = ^"../Worlds"

@onready var car: Node2D = get_node(car_path)
@onready var worlds: Node = get_node(worlds_path)
@onready var gauges: Control = $Gauges
@onready var crash_label: Label = $CrashLabel

const RESTART_DELAY := 1.0   # seconds after a crash before a key restarts the run (so a key you were already holding doesn't skip it)

const BATTERY_SYMBOL := preload("res://assets/battery.png")   # your lightning bolt in a broken ring, drawn in the middle of the battery dial
const NITROGEN_SYMBOL := preload("res://assets/nitrogen.png") # your N2 gas cylinder in a hexagon, drawn in the middle of the nitrogen dial
const DIAL_RADIUS := 38.0                           # the face; the bezel is outside it
const MESSAGE_AT := Vector2(138.0, 40.0)           # the message button, next to the battery dial: shows the latest card again
const MESSAGE_RADIUS := 17.0
const MENU_AT := Vector2(186.0, 40.0)              # the menu button, right of the message button: leaves the run for the main menu (Esc does too)
const MENU_SCENE := "res://menu.tscn"
const MESSAGE_COOLDOWN := 0.6                       # seconds before it can be used again (a tap can arrive as a touch and as a mouse click)
const DIAL_MARGIN := 14.0                           # px from the screen's corner to the bezel's edge
const ARC_START := PI * 0.75                        # the arc starts bottom-left and sweeps clockwise over the top to bottom-right
const ARC_SWEEP := PI * 1.5
const SEGMENTS := 24
const LOW := 0.2                                    # below this share a strip turns red and pulses
const GHOST_FALL := 0.35                            # share per second the ghost drains away
const BATTERY_COLOUR := Color(0.3, 0.7, 1.0)
const NITROGEN_COLOUR := Color(0.5, 1.0, 0.7)
const WARNING_COLOUR := Color(1.0, 0.18, 0.12)
const IRON := Color(0.36, 0.2, 0.13)               # the bezel
const SOOT := Color(0.04, 0.025, 0.025)            # the dial's face and the gaps between segments

var _crashed_at := -1.0
var _message_ready_at := 0.0                        # time (seconds) when the message button can be used again
var _time := 0.0
var _ghost := {&"battery": 1.0, &"nitrogen": 1.0}   # where each strip's level just was, as a share
var _flash_message := 0.0                           # 1 right after the message button is used, easing to 0
var _flash := {&"battery": 0.0, &"nitrogen": 0.0}   # 1 right after a pickup, easing to 0

func _ready() -> void:
	add_to_group("hud")
	gauges.draw.connect(_draw_gauges)
	car.collected.connect(func(kind: StringName) -> void: _flash[kind] = 1.0)

func _process(delta: float) -> void:
	_time += delta
	for kind in _ghost:
		var level := _level(kind)
		_ghost[kind] = level if level > _ghost[kind] else maxf(level, _ghost[kind] - GHOST_FALL * delta)
		_flash[kind] = move_toward(_flash[kind], 0.0, delta * 2.0)
	_flash_message = move_toward(_flash_message, 0.0, delta * 2.5)
	gauges.queue_redraw()
	if car.crashed and not crash_label.visible:
		crash_label.text = "%s\npress any key" % car.crash_reason
		crash_label.visible = true
		_crashed_at = Time.get_ticks_msec() / 1000.0

# After a crash, any key restarts the run: the scene is loaded again, so the car, battery, nitrogen and track start fresh.
func _input(event: InputEvent) -> void:
	if _menu_asked(event):
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	if not car.crashed and _message_asked(event) and _time >= _message_ready_at:
		_message_ready_at = _time + MESSAGE_COOLDOWN
		_flash_message = 1.0
		get_tree().call_group("messages", "toggle_messages")
		return
	if car.crashed and event.is_pressed() and not event.is_echo() and Time.get_ticks_msec() / 1000.0 - _crashed_at >= RESTART_DELAY:
		get_tree().reload_current_scene()

# True when the player pressed M or tapped / clicked the message button.
func _message_asked(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode == KEY_M
	var at := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		at = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
		at = event.position
	else:
		return false
	return at.distance_to(MESSAGE_AT) <= MESSAGE_RADIUS + 12.0   # a little forgiving, like the other buttons

# True when the player pressed Escape or tapped / clicked the menu button.
func _menu_asked(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	var at := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		at = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
		at = event.position
	else:
		return false
	return at.distance_to(MENU_AT) <= MESSAGE_RADIUS + 12.0

# How full a store is, from 0 to 1.
func _level(kind: StringName) -> float:
	if kind == &"nitrogen":
		return car.nitrogen / car.nitrogen_capacity
	return car.battery / car.battery_capacity

func _draw_gauges() -> void:
	var screen := gauges.size
	var inset := DIAL_RADIUS + DIAL_MARGIN + 6.0
	_draw_dial(Vector2(inset, inset), &"battery", BATTERY_COLOUR)
	_draw_dial(Vector2(screen.x - inset, inset), &"nitrogen", NITROGEN_COLOUR)
	_draw_message_button()
	_draw_menu_button()

# One dial, centred on `at`: glow, bezel with rivets, dark face, the notched arc (track, ghost, level), icon and percentage.
func _draw_dial(at: Vector2, kind: StringName, colour: Color) -> void:
	var font := ThemeDB.fallback_font
	var level := _level(kind)
	var low := level < LOW
	var pulse := 0.5 + 0.5 * sin(_time * 9.0)
	var flash: float = _flash[kind]
	var shown := colour
	if low:
		shown = colour.lerp(WARNING_COLOUR, 0.6 + 0.4 * pulse)
	shown = shown.lerp(Color.WHITE, flash * 0.6)
	var glow := 0.05 + 0.3 * flash + (0.2 * pulse if low else 0.0)

	for i in 4:                                                                   # a soft glow behind the bezel
		gauges.draw_circle(at, DIAL_RADIUS + 6.0 + i * 4.0, Color(shown, glow * (1.0 - i * 0.22) * 0.6))
	gauges.draw_circle(at, DIAL_RADIUS + 6.0, Color(0.08, 0.05, 0.04, 0.95))                # the bezel: dark iron with a lighter rim
	gauges.draw_arc(at, DIAL_RADIUS + 3.0, 0.0, TAU, 48, IRON, 5.0, true)
	gauges.draw_arc(at, DIAL_RADIUS + 5.5, PI, TAU, 24, Color(IRON.lerp(Color.WHITE, 0.25), 0.7), 1.5, true)       # light on the top half
	gauges.draw_arc(at, DIAL_RADIUS + 5.5, 0.0, PI, 24, Color(0, 0, 0, 0.6), 1.5, true)                           # shadow on the bottom half
	for r in 8:                                                                   # the rivets
		var spot := at + Vector2.from_angle(TAU * r / 8.0 + 0.2) * (DIAL_RADIUS + 3.0)
		gauges.draw_circle(spot, 1.8, Color(0.12, 0.07, 0.05))
		gauges.draw_circle(spot + Vector2(-0.4, -0.4), 0.9, Color(IRON.lerp(Color.WHITE, 0.35), 0.9))
	gauges.draw_circle(at, DIAL_RADIUS, Color(SOOT, 0.88))                                  # the face
	gauges.draw_arc(at, DIAL_RADIUS - 1.0, 0.0, TAU, 48, Color(shown, 0.25 + 0.4 * flash), 1.0, true)

	var arc_radius := DIAL_RADIUS - 9.0
	gauges.draw_arc(at, arc_radius, ARC_START, ARC_START + ARC_SWEEP, 72, Color(shown, 0.12), 8.0, true)        # the empty track
	var ghost := maxf(_ghost[kind], level)
	if ghost > level:
		gauges.draw_arc(at, arc_radius, ARC_START + ARC_SWEEP * level, ARC_START + ARC_SWEEP * ghost, 40, Color(1, 1, 1, 0.3), 8.0, true)
	if level > 0.003:
		gauges.draw_arc(at, arc_radius, ARC_START, ARC_START + ARC_SWEEP * level, int(72 * level) + 3, Color(shown, 0.95), 8.0, true)
		gauges.draw_arc(at, arc_radius + 2.5, ARC_START, ARC_START + ARC_SWEEP * level, int(72 * level) + 3, Color(1, 1, 1, 0.3), 2.0, true)   # a light edge
	for i in range(1, SEGMENTS):                                                  # dark notches cut the arc into segments
		var direction := Vector2.from_angle(ARC_START + ARC_SWEEP * i / SEGMENTS)
		gauges.draw_line(at + direction * (arc_radius - 5.0), at + direction * (arc_radius + 5.0), SOOT, 2.0)

	var tint := Color.WHITE.lerp(WARNING_COLOUR, 0.5 * pulse) if low else Color.WHITE      # the pictures keep their own colours, a red tint when low
	var symbol: Texture2D = NITROGEN_SYMBOL if kind == &"nitrogen" else BATTERY_SYMBOL
	gauges.draw_texture_rect(symbol, Rect2(at + Vector2(-18.0, -24.0), Vector2(36.0, 36.0)), false, tint)
	var percent := "EMPTY" if level <= 0.001 else "%d%%" % roundi(level * 100.0)
	var width := font.get_string_size(percent, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_text(font, at + Vector2(-width / 2.0, 22.0), percent, 12, Color(1, 1, 1, 0.9) if not low else shown)

# A small round iron button with a letter on it: the latest title card is typed out again.
func _draw_message_button() -> void:
	var at := MESSAGE_AT
	var shown := Color(0.85, 0.22, 0.15).lerp(Color.WHITE, _flash_message * 0.6)     # the card's red
	gauges.draw_circle(at, MESSAGE_RADIUS + 4.0, Color(0.08, 0.05, 0.04, 0.95))
	gauges.draw_arc(at, MESSAGE_RADIUS + 2.0, 0.0, TAU, 32, IRON, 3.0, true)
	gauges.draw_circle(at, MESSAGE_RADIUS, Color(SOOT, 0.88))
	gauges.draw_arc(at, MESSAGE_RADIUS - 1.0, 0.0, TAU, 32, Color(shown, 0.35 + 0.5 * _flash_message), 1.0, true)
	var letter := Rect2(at + Vector2(-8.0, -5.5), Vector2(16.0, 11.0))             # a small letter (envelope)
	gauges.draw_rect(letter, Color(shown, 0.95), false, 1.5)
	gauges.draw_polyline(PackedVector2Array([letter.position + Vector2(0.5, 0.5), at + Vector2(0.0, 1.0), letter.position + Vector2(15.5, 0.5)]), Color(shown, 0.95), 1.5, true)
	var font := ThemeDB.fallback_font
	var key := "M"
	_text(font, at + Vector2(-font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x / 2.0, MESSAGE_RADIUS + 14.0), key, 10, Color(1, 1, 1, 0.55))

func _draw_menu_button() -> void:
	var at := MENU_AT
	gauges.draw_circle(at, MESSAGE_RADIUS + 4.0, Color(0.08, 0.05, 0.04, 0.95))
	gauges.draw_arc(at, MESSAGE_RADIUS + 2.0, 0.0, TAU, 32, IRON, 3.0, true)
	gauges.draw_circle(at, MESSAGE_RADIUS, Color(SOOT, 0.88))
	var shown := Color(0.85, 0.22, 0.15)
	for bar in [-5.0, 0.0, 5.0]:                                                      # three bars: the menu
		gauges.draw_line(at + Vector2(-7.0, bar), at + Vector2(7.0, bar), Color(shown, 0.95), 2.0, true)
	var font := ThemeDB.fallback_font
	_text(font, at + Vector2(-font.get_string_size("ESC", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x / 2.0, MESSAGE_RADIUS + 14.0), "ESC", 10, Color(1, 1, 1, 0.55))

# Text with a soft shadow, so it reads over any background.
func _text(font: Font, at: Vector2, text: String, size: int, colour: Color) -> void:
	gauges.draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.6))
	gauges.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
