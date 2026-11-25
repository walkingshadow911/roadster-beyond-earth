extends Node2D

# One piece of the Earth daytime sky, made from your pictures. `kind` picks what it draws:
#   "pictures": the pictures in `pictures`, placed along `tile_width` px (which repeats), each with a random picture, size and mirror.
#               Used for the clouds and the mountain ranges. Every picture rests on `base_y`, or floats up to `height` px above it
#   "backdrop": one wide painted scene (`backdrop_texture`) stretched across the screen. It is the farthest thing, so it slides very slowly
#               with the camera (`backdrop_parallax`) and a little by itself (`backdrop_drift`); past its edge it repeats as a mirror image. It rests on
#               `backdrop_bottom` (a fraction of the screen height), and its top `backdrop_fade` fraction fades out into the sky behind it
#   "sun": the `sun_texture` picture. Put it on a screen-fixed layer, not a parallax one; it sits at `sun_at` (a fraction of the screen) and slides with the backdrop, on top of the painted eclipse
#               With `rest_on_screen_bottom` the pictures stand on the bottom edge of the screen (`bottom_gap` px above it) and do not move
#               up or down with the camera, only sideways: the code undoes the layer's own up and down movement every frame.
#   "backdrop" also continues its last row of fog down to the bottom edge of the screen, so nothing flat shows under it.
# Same `seed_value`, same layout every run. Edit the exports to change it.

@export_enum("pictures", "backdrop", "sun") var kind := "pictures"
@export var tile_width := 1600.0
@export var seed_value := 1
@export var pictures: Array[Texture2D] = []   # pictures: the ones to pick from
@export var picture_width := 360.0  # pictures: how wide an average one is on screen (each is 0.7 to 1.3 times this)
@export var count := 5              # pictures: how many per tile
@export var base_y := 440.0         # pictures: the line their bottom edges rest on
@export var height := 0.0           # pictures: each floats a random 0 to this far above `base_y` (clouds); 0 sits on it (mountains)
@export var tint := Color.WHITE     # pictures: multiplies the colour; less alpha makes them hazy and far away
@export var rest_on_screen_bottom := false   # pictures: stand on the bottom edge of the screen instead of on the line `base_y` in the world
@export var bottom_gap := 0.0       # pictures: with the above, how many px above the bottom edge the bottoms of the pictures rest
@export var equal_area := false     # pictures: wide pictures are drawn wider and lower, tall ones narrower and taller, so all fill about the same area
@export var reference_aspect := 0.6 # pictures: with the above, the width / height of a picture that is drawn exactly `picture_width` wide
@export var fill_below := Color(0, 0, 0, 0)   # pictures: if not clear, a block of this colour under `base_y`, so a range never hangs in the air
@export var backdrop_texture: Texture2D
@export var backdrop_bottom := 0.66
@export var backdrop_fade := 0.4
@export var backdrop_parallax := 0.03   # backdrop and sun: how much of the camera's sideways movement the picture follows (the slowest layer; the clouds use 0.06 and up)
@export var backdrop_drift := 2.0       # backdrop and sun: px per second the picture also slides by itself, so it is never quite still
@export var sun_texture: Texture2D
@export var sun_at := Vector2(0.78, 0.2)
@export var sun_width := 190.0      # sun: how wide it is on screen

const FILL_DEPTH := 1500.0

func _draw() -> void:
	match kind:
		"pictures":
			_draw_pictures()
		"backdrop":
			_draw_backdrop()
		"sun":
			_draw_sun()

func _ready() -> void:
	if kind == "backdrop":
		texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR      # past its edge the picture continues as its own mirror image, so it can slide forever
	if kind == "pictures" and rest_on_screen_bottom:
		process_priority = 100          # after the camera and the parallax layer have moved, so the correction below uses this frame's positions

func _process(_delta: float) -> void:
	if kind != "pictures":
		queue_redraw()                  # the screen can be resized (a phone turning, a window dragged)
	elif rest_on_screen_bottom:
		var want := get_viewport_rect().size.y - bottom_gap                       # where the bottoms should be on the screen
		var have := (get_global_transform_with_canvas() * Vector2(0.0, base_y)).y  # where they are now
		position.y += want - have

func _draw_pictures() -> void:
	if pictures.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if fill_below.a > 0.0:
		draw_rect(Rect2(-tile_width, base_y - 1.0, tile_width * 3.0, FILL_DEPTH), fill_below)
	for i in count:
		var x := (i + rng.randf_range(0.3, 0.7)) * tile_width / count
		var y := base_y - rng.randf_range(0.0, height)
		var tex: Texture2D = pictures[rng.randi() % pictures.size()]
		var w := picture_width * rng.randf_range(0.7, 1.3)
		if equal_area:
			w *= sqrt(float(tex.get_width()) / tex.get_height() / reference_aspect)
		var h := w * tex.get_height() / tex.get_width()
		var flip := -1.0 if rng.randf() < 0.5 else 1.0                   # a negative width mirrors the picture
		draw_texture_rect(tex, Rect2(x - flip * w * 0.5, y - h, flip * w, h), false, tint)

# The eclipse drawn on top of the painted one. The picture slides (see `_scroll_u`) and repeats as mirror images, so the painted eclipse
# is at `sun_at.x` + 2k and 2k - `sun_at.x` (in picture widths) for whole numbers k: this draws one on each that is on the screen.
func _draw_sun() -> void:
	if sun_texture == null:
		return
	var screen := get_viewport_rect().size
	var h := sun_width * sun_texture.get_height() / sun_texture.get_width()
	var scroll := _scroll_u(screen.x)
	for k in range(-3, 4):
		for e in [2.0 * k + sun_at.x, 2.0 * k - sun_at.x]:
			var at := Vector2((e - scroll) * screen.x, screen.y * sun_at.y)
			if at.x > -sun_width and at.x < screen.x + sun_width:
				draw_texture_rect(sun_texture, Rect2(at - Vector2(sun_width, h) * 0.5, Vector2(sun_width, h)), false)

# How far the backdrop picture has slid, in picture widths: a small share of the camera's sideways movement, plus a slow drift.
func _scroll_u(width: float) -> float:
	var camera := get_viewport().get_camera_2d()
	var x := camera.get_screen_center_position().x if camera != null else 0.0
	return (x * backdrop_parallax + Time.get_ticks_msec() / 1000.0 * backdrop_drift) / width

# A quad in two bands. The top band goes from clear to solid, the lower one is solid, so the picture melts into the sky above it.
func _draw_backdrop() -> void:
	if backdrop_texture == null:
		return
	var screen := get_viewport_rect().size
	var w := screen.x
	var h := w * backdrop_texture.get_height() / backdrop_texture.get_width()
	var bottom := screen.y * backdrop_bottom
	var top := bottom - h
	var mid := top + h * backdrop_fade
	var clear := Color(1, 1, 1, 0)
	var scroll := _scroll_u(w)
	_band(top, mid, 0.0, backdrop_fade, clear, Color.WHITE, w, scroll)
	_band(mid, bottom, backdrop_fade, 1.0, Color.WHITE, Color.WHITE, w, scroll)
	if screen.y > bottom:                                                       # the picture's last row of fog, stretched down to the edge
		_band(bottom, screen.y, 1.0, 1.0, Color.WHITE, Color.WHITE, w, scroll)

func _band(y0: float, y1: float, v0: float, v1: float, c0: Color, c1: Color, w: float, u: float) -> void:
	draw_polygon(
		PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
		PackedColorArray([c0, c0, c1, c1]),
		PackedVector2Array([Vector2(u, v0), Vector2(u + 1.0, v0), Vector2(u + 1.0, v1), Vector2(u, v1)]),
		backdrop_texture)
