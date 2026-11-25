extends SceneTree

# Finds the outline of a picture's opaque part and prints it as GDScript points, measured from the picture's centre.
# Run: Godot --headless --path . -s tools/trace_outline.gd -- res://assets/picture.png 8
# The number is how far (in pixels) the outline may stray from the real edge. Bigger = fewer points.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0]
	var epsilon: float = float(args[1]) if args.size() > 1 else 8.0
	var image := Image.load_from_file(path)
	var size := image.get_size()
	var mask := BitMap.new()
	mask.create_from_image_alpha(image, 0.5)
	var outline := PackedVector2Array()
	var biggest := 0.0
	for polygon in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, size), epsilon):
		var area: float = absf(_signed_area(polygon))
		if area > biggest:
			biggest = area
			outline = polygon
	var centre := Vector2(size) / 2.0
	var text := PackedStringArray()
	for point in outline:
		text.append("Vector2(%d, %d)" % [roundi(point.x - centre.x), roundi(point.y - centre.y)])
	print("%d points" % outline.size())
	print(", ".join(text))
	quit()

func _signed_area(polygon: PackedVector2Array) -> float:
	var total := 0.0
	for i in polygon.size():
		var next := polygon[(i + 1) % polygon.size()]
		total += polygon[i].x * next.y - next.x * polygon[i].y
	return total / 2.0
