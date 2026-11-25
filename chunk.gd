extends Node2D

# One piece of ground. track.gd makes the points; this builds the picture and the collision from them.
# `points` runs `overlap` points past both ends of the piece. The picture uses only the piece itself.
# The collision uses all of it, so a neighbouring piece's collision covers the same stretch and a wheel never meets a seam.
const TEXTURE_SCALE := 0.1     # how big the rock picture is drawn: the picture covers its size times this in world px (1254 px wide: about 750). The loop uses the same number

func build(points: PackedVector2Array, bottom_y: float, overlap: int) -> void:
	var top: PackedVector2Array = points.slice(overlap, points.size() - overlap)

	var ground: Polygon2D = $Ground
	ground.polygon = _close(top, bottom_y)
	ground.uv = world_uv(ground.polygon, global_position)     # the picture depends only on the world position, so it lines up across pieces

	$Glow.points = top         # a wide, faint line under the thin bright rim line: a soft lit edge
	$Edge.points = top

	var shape: CollisionPolygon2D = $StaticBody2D/CollisionPolygon2D
	shape.polygon = _close(points, bottom_y)

# The top edge plus two corners far below it, so the shape has an inside.
func _close(top: PackedVector2Array, bottom_y: float) -> PackedVector2Array:
	var outline := top.duplicate()
	outline.append(Vector2(top[top.size() - 1].x, bottom_y))
	outline.append(Vector2(top[0].x, bottom_y))
	return outline

# Where each point sits on the rock picture. `offset` is the node's own position, for pieces whose points are local to it.
static func world_uv(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var uv := PackedVector2Array()
	for point in points:
		uv.append((point + offset) / TEXTURE_SCALE)
	return uv
