extends Control

# The panel under the world cards: the picked world's name and a line about it, centred. Call `show_world()` with an entry of worlds.gd's
# WORLDS (the words fade in when the world changes).

const Style = preload("res://menu_style.gd")
const CardFrame = preload("res://card_frame.gd")

var world: Dictionary = {}
var _fade := 0.0                                     # the words fade in when the world changes

func _ready() -> void:
	custom_minimum_size = Vector2(944.0, 92.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_world(new_world: Dictionary) -> void:
	world = new_world
	_fade = 0.0

func _process(delta: float) -> void:
	if world.is_empty():
		return
	_fade = move_toward(_fade, 1.0, delta * 5.0)
	queue_redraw()

func _draw() -> void:
	CardFrame.draw_frame(self, size)
	if world.is_empty():
		return
	var name_font := Style.font(Style.PLAYFAIR, 700)
	var text_font := Style.font(Style.GARAMOND, 500)
	draw_string(name_font, Vector2(0.0, 40.0), str(world["name"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(Style.TEXT, _fade))
	CardFrame.draw_divider(self, 52.0, size.x / 2.0 - 120.0, size.x / 2.0 + 120.0)
	draw_string(text_font, Vector2(0.0, 76.0), str(world["blurb"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color(Style.DIM, _fade))
