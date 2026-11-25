extends RefCounted

# The look shared by the title card and the message list: a see-through dark glass with cut corners, a rust-gold double line, diamond
# sparkles at the top, the bottom and the sides, and a fine divider. Static helpers: call them from inside a Control's draw
# (`CardFrame.draw_frame(self, size)`) with `const CardFrame = preload("res://card_frame.gd")`.

const CUT := 13.0                                    # how much the corners are cut
const FILL := Color(0.06, 0.015, 0.025, 0.55)        # a see-through dark red-black glass: the sky shows through
const GOLD := Color(1.0, 0.62, 0.36)                 # the lines, the divider and the sparkles
const STAR := Color(1.0, 0.92, 0.75)

# The glass, the double line and the four sparkles, for a card of this size with its corner at the canvas item's origin.
static func draw_frame(canvas: CanvasItem, size: Vector2) -> void:
	var outline := _cut_rect(Vector2.ZERO, size, CUT)
	canvas.draw_colored_polygon(outline, FILL)
	canvas.draw_polyline(outline + PackedVector2Array([outline[0]]), Color(GOLD, 0.14), 6.0, true)          # a soft glow under the line
	canvas.draw_polyline(outline + PackedVector2Array([outline[0]]), Color(GOLD, 0.95), 1.5, true)          # the outer line
	var inner := _cut_rect(Vector2(5.0, 5.0), size - Vector2(10.0, 10.0), CUT - 4.0)
	canvas.draw_polyline(inner + PackedVector2Array([inner[0]]), Color(GOLD, 0.4), 1.0, true)               # the finer inner line
	_sparkle(canvas, Vector2(size.x / 2.0, 0.0), 9.0, true)                                                 # top and bottom
	_sparkle(canvas, Vector2(size.x / 2.0, size.y), 9.0, true)
	_sparkle(canvas, Vector2(0.0, size.y / 2.0), 4.0, false)                                                # the sides: small diamonds
	_sparkle(canvas, Vector2(size.x, size.y / 2.0), 4.0, false)

# A thin line at height `y` that fades out at both ends, between `from` and `to`, with a small star in its middle.
static func draw_divider(canvas: CanvasItem, y: float, from: float, to: float) -> void:
	var middle := (from + to) / 2.0
	var steps := 20
	for side in [-1.0, 1.0]:
		for i in steps:
			var a := float(i) / steps
			var b := float(i + 1) / steps
			var edge: float = from if side < 0.0 else to
			var start: float = middle + side * 8.0
			canvas.draw_line(Vector2(lerpf(start, edge, a), y), Vector2(lerpf(start, edge, b), y), Color(GOLD, 0.8 * (1.0 - b)), 1.0)
	_star(canvas, Vector2(middle, y), 5.0, Color(1.0, 0.85, 0.6))

# The outline of a rectangle with its four corners cut off.
static func _cut_rect(at: Vector2, size: Vector2, cut: float) -> PackedVector2Array:
	var r := at + size
	return PackedVector2Array([
		Vector2(at.x + cut, at.y), Vector2(r.x - cut, at.y), Vector2(r.x, at.y + cut), Vector2(r.x, r.y - cut),
		Vector2(r.x - cut, r.y), Vector2(at.x + cut, r.y), Vector2(at.x, r.y - cut), Vector2(at.x, at.y + cut)])

# A diamond frame on the border; the big ones also hold a four-point star.
static func _sparkle(canvas: CanvasItem, at: Vector2, size: float, star: bool) -> void:
	var diamond := PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)])
	canvas.draw_colored_polygon(diamond, Color(0.06, 0.015, 0.025, 1.0))
	canvas.draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(GOLD, 0.95), 1.3, true)
	if star:
		_star(canvas, at, size * 0.62, STAR)

static func _star(canvas: CanvasItem, at: Vector2, reach: float, colour: Color) -> void:
	var pinch := reach * 0.2
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -reach), at + Vector2(pinch, -pinch), at + Vector2(reach, 0), at + Vector2(pinch, pinch),
		at + Vector2(0, reach), at + Vector2(-pinch, pinch), at + Vector2(-reach, 0), at + Vector2(-pinch, -pinch)]), colour)
