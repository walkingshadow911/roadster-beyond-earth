extends RefCounted

# The look shared by the menu screens: colours, the fonts, the cut-corner button outline and the little icons. Static helpers; use as
# `Style.font(...)` after `const Style = preload("res://menu_style.gd")`.

static var using_keys := false                       # the player is using the keyboard (arrows, Enter): the menu then shows which item is chosen

const PLAYFAIR := preload("res://fonts/playfair_display.ttf")
const PLAYFAIR_ITALIC := preload("res://fonts/playfair_display_italic.ttf")
const GARAMOND := preload("res://fonts/eb_garamond.ttf")
const RED := Color(1.0, 0.24, 0.17)                  # the glowing red of the buttons
const EMBER := Color(1.0, 0.56, 0.28)
const TEXT := Color(1.0, 0.93, 0.86)
const DIM := Color(0.85, 0.7, 0.62, 0.75)

# A variable font at one weight (400 normal, 700 bold).
static func font(file: Font, weight := 500) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = file
	variation.variation_opentype = {"weight": weight}
	return variation

# The six points of a button: a long hexagon with pointed left and right ends.
static func plate(size: Vector2, inset: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, size.y / 2.0), Vector2(inset, 0.0), Vector2(size.x - inset, 0.0), Vector2(size.x, size.y / 2.0),
		Vector2(size.x - inset, size.y), Vector2(inset, size.y)])

# A small line icon, `kind` one of play, car, gear, back; `size` is roughly its half width.
static func draw_icon(canvas: CanvasItem, kind: String, at: Vector2, size: float, colour: Color) -> void:
	match kind:
		"play":
			var pts := PackedVector2Array([Vector2(-0.45, -0.7), Vector2(0.6, 0.0), Vector2(-0.45, 0.7), Vector2(-0.45, -0.7)])
			for i in pts.size():
				pts[i] = at + pts[i] * size
			canvas.draw_polyline(pts, colour, 2.5, true)
		"car":
			var body := PackedVector2Array([Vector2(-1.0, 0.35), Vector2(-0.95, 0.0), Vector2(-0.5, -0.1), Vector2(-0.25, -0.5), Vector2(0.35, -0.5),
				Vector2(0.65, -0.1), Vector2(1.0, 0.0), Vector2(1.0, 0.35), Vector2(-1.0, 0.35)])
			for i in body.size():
				body[i] = at + body[i] * size * 0.9
			canvas.draw_polyline(body, colour, 2.0, true)
			for side in [-0.5, 0.5]:
				canvas.draw_circle(at + Vector2(side, 0.38) * size * 0.9, size * 0.2, Color(0.06, 0.02, 0.03))
				canvas.draw_arc(at + Vector2(side, 0.38) * size * 0.9, size * 0.2, 0.0, TAU, 16, colour, 2.0, true)
		"gear":
			canvas.draw_arc(at, size * 0.55, 0.0, TAU, 28, colour, 2.5, true)
			canvas.draw_arc(at, size * 0.2, 0.0, TAU, 14, colour, 2.0, true)
			for i in 8:
				var direction := Vector2.from_angle(i * TAU / 8.0)
				canvas.draw_line(at + direction * size * 0.6, at + direction * size * 0.9, colour, 4.0, true)
		"back":
			canvas.draw_polyline(PackedVector2Array([at + Vector2(0.35, -0.7) * size, at + Vector2(-0.35, 0.0) * size, at + Vector2(0.35, 0.7) * size]), colour, 3.0, true)

# The point a fraction `t` (0 to 1) of the way round a closed outline.
static func outline_point(points: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for i in points.size():
		total += points[i].distance_to(points[(i + 1) % points.size()])
	var left := fposmod(t, 1.0) * total
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var length := a.distance_to(b)
		if left <= length:
			return a.lerp(b, left / maxf(length, 0.001))
		left -= length
	return points[0]
