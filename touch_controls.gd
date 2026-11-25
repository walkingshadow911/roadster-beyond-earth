extends CanvasLayer

# The on-screen buttons. On a phone they are the controls: they press and release the same input actions the keys use (Left,
# Right, Up, Down, Z, X), so the rest of the game doesn't know the difference. Each finger is tracked on its own: two fingers
# press two buttons, and sliding a finger from one button to another switches without lifting.
# On a computer they show too (`force_show`, on by default) and the mouse works as a finger. Each button also lights up while its
# action is held by anything (a key, the mouse or a finger), so you can see which one is being pressed right now. The key's name
# is written on it.
# The look matches the dials and every button is the same: one size, one rust-iron bezel with rivets round a dark face, one ember colour
# that glows when held. The picture and the name tell them apart.
# The layout follows the thumbs. Left thumb: Brake and Drive side by side along the bottom, Brake left and Drive right like the keys.
# Right thumb: the four buttons sit round an empty middle where the thumb rests, so each is the same short roll away, laid out like the
# car: Both (lift) on top, Suction (down onto the road) at the bottom, Front on the right (the nose) and Back on the left (the tail).
# A faint round plate shows the cluster.

@export var force_show := true:
	set(value):
		force_show = value
		if is_node_ready():
			_refresh()
@export var size_scale := 1.0                       # scales every button and its place: 1 is the layout below, in the game's 1152 x 648 screen
@export var forgiveness := 12.0                     # px around a button that still counts as touching it

# `side` is the edge the button hangs from, `in` and `up` the distance of its centre from that edge and from the bottom (px, before
# `size_scale`). The right cluster keeps 20 px from the edges, the left pair 20 px from the left and 30 from the bottom.
const BUTTONS := [
	{"action": &"ui_left", "side": "left", "in": 74.0, "up": 84.0, "caption": "BRAKE", "key": "LEFT"},
	{"action": &"ui_right", "side": "left", "in": 194.0, "up": 84.0, "caption": "DRIVE", "key": "RIGHT"},
	{"action": &"ui_down", "side": "right", "in": 158.0, "up": 74.0, "caption": "SUCTION", "key": "DOWN"},
	{"action": &"thrust_front", "side": "right", "in": 74.0, "up": 158.0, "caption": "FRONT", "key": "X"},
	{"action": &"thrust_back", "side": "right", "in": 242.0, "up": 158.0, "caption": "BACK", "key": "Z"},
	{"action": &"ui_up", "side": "right", "in": 158.0, "up": 242.0, "caption": "BOTH", "key": "UP"},
]
const BUTTON_SIZE := 108.0                          # the diameter of every button (about 11 mm on a 6.5 inch phone)
const ACCENT := Color(1.0, 0.66, 0.2)               # ember amber, the same as the battery dial
const RIGHT_PIVOT := Vector2(158.0, 158.0)          # the middle of the right cluster, where the thumb rests
const PLATE_RADIUS := 148.0
const IRON := Color(0.36, 0.2, 0.13)                # the bezels
const SOOT := Color(0.04, 0.025, 0.025)             # the faces

@onready var pad: Control = $Pad

var _fingers := {}                                  # finger number -> index of the button it is on
var _pressed := {}                                  # index of a pressed button -> true
var _drawn := ""                                    # which buttons the last drawing showed as held, to redraw when it changes
var _plate_style := StyleBoxFlat.new()

func _ready() -> void:
	_plate_style.bg_color = Color(0.03, 0.02, 0.02, 0.35)
	_plate_style.set_corner_radius_all(36)
	_plate_style.set_border_width_all(2)
	_plate_style.border_color = Color(IRON, 0.5)
	pad.draw.connect(_draw_buttons)
	get_viewport().size_changed.connect(pad.queue_redraw)
	_refresh()

func _refresh() -> void:
	visible = force_show or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	if not visible:
		_fingers.clear()
		_apply()
	pad.queue_redraw()

# Redraw when the set of held actions changes, whoever holds them (a finger, the mouse or a key).
func _process(_delta: float) -> void:
	if not visible:
		return
	var held := ""
	for button in BUTTONS:
		held += "1" if Input.is_action_pressed(button["action"]) else "0"
	if held != _drawn:
		pad.queue_redraw()

func _exit_tree() -> void:
	_fingers.clear()
	_apply()

# Where a button's centre is on the screen, and how big it is.
func button_centre(index: int) -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	var button: Dictionary = BUTTONS[index]
	var inward: float = float(button["in"]) * size_scale
	var x: float = inward if button["side"] == "left" else screen.x - inward
	return Vector2(x, screen.y - float(button["up"]) * size_scale)

func button_radius(index: int) -> float:
	return BUTTON_SIZE * size_scale / 2.0

# The button the point touches, or -1. The forgiving zones of neighbours overlap in the gap, so the nearest centre wins.
func _button_at(point: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for i in BUTTONS.size():
		var distance := point.distance_to(button_centre(i))
		if distance <= button_radius(i) + forgiveness and distance < best_distance:
			best = i
			best_distance = distance
	return best

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_touch(event.index, event.pressed, event.position)
	elif event is InputEventScreenDrag:
		_touch(event.index, true, event.position)
	elif not _has_touchscreen() and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_touch(100, event.pressed, event.position)
	elif not _has_touchscreen() and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_touch(100, true, event.position)

# With a touchscreen the fingers do the work (the mouse events a touch makes are ignored); without one, the mouse is a finger.
func _has_touchscreen() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")

# A finger is down at `point` (down = true, also while it moves) or has lifted.
func _touch(finger: int, down: bool, point: Vector2) -> void:
	var index := _button_at(point) if down else -1
	if index >= 0:
		_fingers[finger] = index
	else:
		_fingers.erase(finger)
	_apply()

# Presses the actions of the buttons that have a finger on them, and releases the others.
func _apply() -> void:
	var held := {}
	for index in _fingers.values():
		held[index] = true
	var changed := false
	for i in BUTTONS.size():
		var action: StringName = BUTTONS[i]["action"]
		if held.has(i) and not _pressed.has(i):
			Input.action_press(action)
			_pressed[i] = true
			changed = true
		elif not held.has(i) and _pressed.has(i):
			Input.action_release(action)
			_pressed.erase(i)
			changed = true
	if changed and is_node_ready():
		pad.queue_redraw()

func _draw_buttons() -> void:
	var screen := get_viewport().get_visible_rect().size
	_drawn = ""
	var pivot := Vector2(screen.x, screen.y) - RIGHT_PIVOT * size_scale        # the faint plates behind the two clusters
	pad.draw_circle(pivot, PLATE_RADIUS * size_scale, _plate_style.bg_color)
	pad.draw_arc(pivot, PLATE_RADIUS * size_scale, 0.0, TAU, 64, _plate_style.border_color, 2.0, true)
	var left_box := Rect2()
	var first := true
	for i in BUTTONS.size():
		if BUTTONS[i]["side"] == "left":
			var box := Rect2(button_centre(i) - Vector2.ONE * button_radius(i), Vector2.ONE * button_radius(i) * 2.0)
			left_box = box if first else left_box.merge(box)
			first = false
	pad.draw_style_box(_plate_style, left_box.grow(10.0 * size_scale))
	for i in BUTTONS.size():
		_draw_button(i)

# One button: a glow when held, a rust-iron bezel with a light and shadow rim and four rivets, a dark face that fills with its colour
# when held, the picture in the middle, the key's name above it and the job below it.
func _draw_button(i: int) -> void:
	var font := ThemeDB.fallback_font
	var button: Dictionary = BUTTONS[i]
	var centre := button_centre(i)
	var radius := button_radius(i)
	var k := radius / 50.0
	var colour := ACCENT
	var down := Input.is_action_pressed(button["action"])
	_drawn += "1" if down else "0"
	var hot := colour.lerp(Color.WHITE, 0.45)
	if down:
		for g in 3:
			pad.draw_circle(centre, radius + (4.0 + g * 5.0) * k, Color(colour, 0.14 - g * 0.04))
	pad.draw_circle(centre, radius, Color(0.08, 0.05, 0.04, 0.92))
	pad.draw_arc(centre, radius - 2.5 * k, 0.0, TAU, 48, IRON.lerp(colour, 0.7 if down else 0.0), 5.0 * k, true)
	pad.draw_arc(centre, radius - 0.5, PI, TAU, 24, Color(IRON.lerp(Color.WHITE, 0.25), 0.7), 1.5, true)
	pad.draw_arc(centre, radius - 0.5, 0.0, PI, 24, Color(0, 0, 0, 0.6), 1.5, true)
	for r in 4:
		var spot := centre + Vector2.from_angle(PI / 4.0 + r * PI / 2.0) * (radius - 2.5 * k)
		pad.draw_circle(spot, 1.7 * k, Color(0.12, 0.07, 0.05))
		pad.draw_circle(spot + Vector2(-0.4, -0.4) * k, 0.8 * k, Color(IRON.lerp(Color.WHITE, 0.35), 0.9))
	var face := radius - 6.0 * k
	pad.draw_circle(centre, face, Color(SOOT, 0.88))
	pad.draw_circle(centre, face, Color(colour, 0.42 if down else 0.07))
	pad.draw_arc(centre, face - 1.0, 0.0, TAU, 48, Color(colour, 0.95 if down else 0.35), 1.5, true)

	var ink := Color(hot, 1.0 if down else 0.7)
	var action := str(button["action"])
	if action in ["ui_left", "ui_right", "ui_down"]:
		pad.draw_colored_polygon(_arrow(centre + Vector2(0, -2.0 * k), action, 17.0 * k), ink)
	else:
		_draw_lift(centre, k, ink, action in ["thrust_front", "ui_up"], action in ["thrust_back", "ui_up"])
	var small := roundi(11.0 * k)
	var key: String = button["key"]
	var key_width := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	pad.draw_string(font, centre + Vector2(-key_width / 2.0, -radius * 0.58), key, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(1, 1, 1, 0.9 if down else 0.5))
	var caption: String = button["caption"]
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	pad.draw_string(font, centre + Vector2(-width / 2.0, radius * 0.66), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(1, 1, 1, 1.0 if down else 0.7))

# A small car seen from the side (nose to the right) with an up arrow over the nose, the tail or both: where the lift comes from.
func _draw_lift(centre: Vector2, k: float, ink: Color, nose: bool, tail: bool) -> void:
	var body := PackedVector2Array([Vector2(-22, 11), Vector2(-22, 4), Vector2(-10, 0), Vector2(8, 0), Vector2(15, 4), Vector2(23, 7), Vector2(23, 11)])
	for i in body.size():
		body[i] = centre + body[i] * k
	pad.draw_colored_polygon(body, Color(ink, ink.a * 0.55))
	pad.draw_circle(centre + Vector2(-13, 12) * k, 5.0 * k, ink)
	pad.draw_circle(centre + Vector2(14, 12) * k, 5.0 * k, ink)
	for end in [[nose, 14.0], [tail, -14.0]]:
		if end[0]:
			var x: float = end[1]
			pad.draw_colored_polygon(PackedVector2Array([centre + Vector2(x, -19) * k, centre + Vector2(x - 6, -9) * k, centre + Vector2(x + 6, -9) * k]), ink)
			pad.draw_line(centre + Vector2(x, -9) * k, centre + Vector2(x, -3) * k, ink, 3.0 * k)

# A triangle pointing the way the key does.
func _arrow(centre: Vector2, action: String, size: float) -> PackedVector2Array:
	var shape := PackedVector2Array([Vector2(0, -size), Vector2(size, size * 0.7), Vector2(-size, size * 0.7)])
	var angle := 0.0
	match action:
		"ui_left": angle = -PI / 2.0
		"ui_right": angle = PI / 2.0
		"ui_down": angle = PI
	for i in shape.size():
		shape[i] = centre + shape[i].rotated(angle)
	return shape
