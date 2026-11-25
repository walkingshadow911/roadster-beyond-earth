extends Node2D

# The glass canopy on top of the car: a picture (`texture`) at the node's scale, cut into three pieces along two crack lines
# (rear pillar, middle, windshield). It is a picture only: no weight and no collision, so it changes nothing about how the car drives.
# On a roof landing (the run ends with CRASHED) the pieces break away: each becomes a free physics body that starts with the
# car's speed, gets a kick up and a spin, falls under the world's gravity and lies on the road. The car is no longer drawn with a roof.
# It is a child of the car body. The pieces touch only the ground (layer 1): the car's body and wheels are on that layer too, so each
# piece is told to ignore them (and the other pieces), or they would start inside the car and be thrown out of it.

# Outlines of the three pieces, in picture pixels from the picture's centre (the node's origin). Traced from the picture's opaque
# part after cutting along the crack lines.
const PIECES := [
	[
		Vector2(-361, -125), Vector2(-530, -87), Vector2(-535, -87), Vector2(-696, -41),
		Vector2(-700, -41), Vector2(-899, 28), Vector2(-902, 28), Vector2(-993, 70),
		Vector2(-994, 70), Vector2(-991, 78), Vector2(-991, 79), Vector2(-983, 80),
		Vector2(-983, 81), Vector2(-660, 88), Vector2(-633, 88), Vector2(-344, 108),
		Vector2(-338, 108), Vector2(-311, 39), Vector2(-311, 38), Vector2(-370, -80),
		Vector2(-371, -80), Vector2(-361, -126)
	],
	[
		Vector2(68, -173), Vector2(-123, -162), Vector2(-133, -162), Vector2(-351, -127),
		Vector2(-356, -127), Vector2(-370, -85), Vector2(-371, -85), Vector2(-312, 38),
		Vector2(-311, 38), Vector2(-338, 106), Vector2(-338, 108), Vector2(16, 127),
		Vector2(16, 128), Vector2(324, 135), Vector2(387, 135), Vector2(424, 29),
		Vector2(424, 28), Vector2(360, -109), Vector2(359, -109), Vector2(369, -139),
		Vector2(369, -140), Vector2(229, -165), Vector2(229, -166), Vector2(68, -174)
	],
	[
		Vector2(369, -139), Vector2(359, -114), Vector2(359, -109), Vector2(423, 28),
		Vector2(424, 28), Vector2(387, 132), Vector2(387, 135), Vector2(517, 137),
		Vector2(801, 137), Vector2(900, 133), Vector2(916, 133), Vector2(941, 127),
		Vector2(942, 127), Vector2(938, 117), Vector2(938, 116), Vector2(837, 59),
		Vector2(837, 58), Vector2(658, -32), Vector2(658, -33), Vector2(491, -102),
		Vector2(491, -103), Vector2(369, -140)
	]
]
const PICTURE_SIZE := Vector2(2172, 724)

@export var texture: Texture2D
@export var kick := Vector2(130.0, 260.0)           # px/s: how far sideways (each piece goes its own way) and up the pieces are thrown
@export var spin := 5.0                             # radians per second at most
@export var piece_mass := 0.4
@export var bounce := 0.3

@onready var body: RigidBody2D = get_parent()
@onready var car: Node2D = body.get_parent()

var broken := false

func _ready() -> void:
	for outline in PIECES:
		add_child(_make_picture(PackedVector2Array(outline)))

func _physics_process(_delta: float) -> void:
	if not broken and car.crashed and car.crash_reason == "CRASHED":
		_break()

# A Polygon2D that shows the part of the picture inside `outline`.
func _make_picture(outline: PackedVector2Array) -> Polygon2D:
	var picture := Polygon2D.new()
	picture.texture = texture
	picture.polygon = outline
	var uv := PackedVector2Array()
	for point in outline:
		uv.append(point + PICTURE_SIZE / 2.0)
	picture.uv = uv
	picture.antialiased = true
	return picture

func _break() -> void:
	broken = true
	visible = false
	var shape_scale := global_transform.get_scale()
	var sideways := [-1.0, 0.0, 1.0]                    # the rear piece goes back, the windshield forward
	var thrown: Array[RigidBody2D] = []
	for i in PIECES.size():
		var piece := RigidBody2D.new()
		piece.mass = piece_mass
		piece.collision_layer = 0
		piece.collision_mask = 1
		piece.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE        # the pieces are thin and fall fast: without this they pass through the road
		var material := PhysicsMaterial.new()
		material.friction = 0.8
		material.bounce = bounce
		piece.physics_material_override = material
		piece.global_position = global_position
		piece.global_rotation = global_rotation

		var solid := CollisionPolygon2D.new()
		var points := PackedVector2Array()
		var outline := PackedVector2Array(PIECES[i])
		for point in outline:
			points.append(point * shape_scale)
		solid.polygon = points
		piece.add_child(solid)
		var picture := _make_picture(outline)
		picture.scale = shape_scale
		piece.add_child(picture)

		for other in [body, car.get_node("RearWheel"), car.get_node("FrontWheel")] + thrown:
			piece.add_collision_exception_with(other)
		thrown.append(piece)

		piece.linear_velocity = body.linear_velocity + Vector2(kick.x * sideways[i] + randf_range(-30.0, 30.0), -kick.y * randf_range(0.7, 1.2))
		piece.angular_velocity = body.angular_velocity + spin * randf_range(-1.0, 1.0)
		car.get_parent().add_child(piece)
