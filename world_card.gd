extends Control

# One world on the worlds page: a glass card (the look of the title cards) with a planet drawn by code, the world's name.
# Click or tap picks it (`picked` carries its index); the picked card glows red and its planet grows a little. With the keyboard,
# moving onto a card picks it, and Enter says `activated` (the menu then moves on to START). Set `index` and `world` (an entry of
# worlds.gd's WORLDS) before adding it. The line about the world is in world_details.gd.

signal picked(index: int)
signal activated(index: int)
signal hovered

const Style = preload("res://menu_style.gd")
const CardFrame = preload("res://card_frame.gd")
const WIDTH := 224.0
const HEIGHT := 196.0
const PLANET_AT := Vector2(112.0, 80.0)
const PLANET_RADIUS := 47.0

var index := 0
var world: Dictionary = {}
var selected := false:
	set(value):
		selected = value
		queue_redraw()

var _lift := 0.0                                     # 0 to 1: how much the card is raised (picked, or the pointer is over it)
var _time := randf() * 10.0

func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_add_label(str(world["name"]), 27, Style.TEXT, Style.font(Style.PLAYFAIR, 600), 148.0)
	mouse_entered.connect(func() -> void: hovered.emit())
	focus_entered.connect(func() -> void:
		if Style.using_keys:
			hovered.emit()
			picked.emit(index))

func _add_label(text: String, font_size: int, colour: Color, font: Font, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(20.0, y)
	label.custom_minimum_size = Vector2(WIDTH - 40.0, 0.0)
	label.size = Vector2(WIDTH - 40.0, font_size + 8.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	return label

func _process(delta: float) -> void:
	_time += delta
	_lift = move_toward(_lift, 1.0 if selected else (0.5 if is_hovered() else 0.0), delta * 6.0)
	modulate.a = 0.78 + 0.22 * _lift
	queue_redraw()

func is_hovered() -> bool:
	return get_global_rect().has_point(get_global_mouse_position()) and not DisplayServer.is_touchscreen_available()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(index)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		picked.emit(index)
		activated.emit(index)
		accept_event()

func _draw() -> void:
	CardFrame.draw_frame(self, size)
	var outline := CardFrame._cut_rect(Vector2.ZERO, size, CardFrame.CUT)
	outline.append(outline[0])
	if selected:
		draw_polyline(outline, Color(Style.RED, 0.22 + 0.08 * sin(_time * 3.0)), 10.0, true)
		draw_polyline(outline, Color(Style.RED, 0.95), 2.5, true)
	if has_focus() and Style.using_keys:
		var frame := CardFrame._cut_rect(Vector2(-6.0, -6.0), size + Vector2(12.0, 12.0), CardFrame.CUT + 3.0)
		frame.append(frame[0])
		draw_polyline(frame, Color(Style.EMBER, 0.65 + 0.35 * sin(_time * 6.0)), 2.0, true)
	_draw_planet(PLANET_AT + Vector2(0.0, -3.0 * _lift), PLANET_RADIUS * (1.0 + 0.08 * _lift), str(world["name"]), world["tint"])
	CardFrame.draw_divider(self, 140.0, 28.0, size.x - 28.0)

# A shaded ball (a stack of circles, each smaller and lighter, nudged toward the light), with what makes this world itself.
func _draw_planet(at: Vector2, radius: float, kind: String, tint: Color) -> void:
	for i in 7:                                                                      # the glow around it
		draw_circle(at, radius + 3.0 + i * 3.5, Color(tint, 0.07 * (1.0 - i / 7.0)))
	var steps := 36
	for i in steps:
		var t := float(i) / (steps - 1)
		draw_circle(at + Vector2(-0.28, -0.3) * radius * t, radius * (1.0 - 0.8 * t), tint.darkened(0.55).lerp(tint.lightened(0.25), t))
	match kind:
		"MOON":
			for crater in [[-0.35, -0.2, 0.2], [0.25, 0.1, 0.26], [-0.1, 0.45, 0.14], [0.4, -0.45, 0.12]]:
				var c := at + Vector2(crater[0], crater[1]) * radius
				draw_circle(c, radius * float(crater[2]), Color(0.3, 0.3, 0.36, 0.45))
				draw_arc(c, radius * float(crater[2]), PI * 1.1, PI * 1.9, 12, Color(1, 1, 1, 0.25), 1.5, true)
		"EARTH":
			for land in [[-0.3, 0.1, 0.34], [0.3, -0.25, 0.26], [0.15, 0.4, 0.22]]:
				draw_circle(at + Vector2(land[0], land[1]) * radius, radius * float(land[2]), Color(0.1, 0.02, 0.02, 0.5))
			draw_arc(at, radius * 0.97, PI * 0.9, PI * 1.6, 24, Color(1.0, 0.7, 0.35, 0.7), 2.5, true)     # embers on the lit edge
		"MARS":
			for blotch in [[-0.25, 0.2, 0.3], [0.3, -0.1, 0.22]]:
				draw_circle(at + Vector2(blotch[0], blotch[1]) * radius, radius * float(blotch[2]), Color(0.4, 0.12, 0.06, 0.4))
			draw_arc(at + Vector2(0.0, -radius * 0.86), radius * 0.22, PI * 1.15, PI * 1.85, 10, Color(1, 0.95, 0.9, 0.8), 4.0, true)
		"ADRIAN":
			for land in [[-0.3, -0.15, 0.3], [0.3, 0.2, 0.28], [-0.1, 0.5, 0.18]]:                  # green land on blue sea
				draw_circle(at + Vector2(land[0], land[1]) * radius, radius * float(land[2]), Color(0.35, 0.78, 0.4, 0.55))
			for cloud in [[-0.2, 0.05, 0.5], [0.15, -0.45, 0.4]]:                                   # white clouds
				draw_line(at + Vector2(cloud[0] - 0.3, cloud[1]) * radius, at + Vector2(cloud[0] + 0.3, cloud[1]) * radius, Color(1, 1, 1, 0.4), 5.0, true)
			draw_arc(at, radius * 0.97, PI * 0.9, PI * 1.6, 24, Color(0.7, 1.0, 0.9, 0.7), 2.5, true)       # light on the edge
