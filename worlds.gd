extends Node

# The worlds along the track, each `length` px long (EARTH is long: it holds the whole story), then the next one, and the list repeats. A world sets the gravity
# (a multiple of the project's default), how thick the air is (1 is like Earth, 0 is space: no air to slow a spin,
# and the wing has nothing to push on). Gravity eases from one world to the next over about a second.

const WORLDS := [
	{"name": "EARTH", "gravity": 1.0, "air": 1.0, "length": 85000.0, "tint": Color(0.9, 0.28, 0.14), "blurb": "The dying world. Your story starts here."},
	{"name": "MOON", "gravity": 0.17, "air": 0.0, "length": 20000.0, "tint": Color(0.78, 0.78, 0.84), "blurb": "Everything weighs less here, and the sky is stars."},
	{"name": "MARS", "gravity": 0.38, "air": 0.4, "length": 20000.0, "tint": Color(0.86, 0.42, 0.2), "blurb": "Thin air and red dust. A light car in a long fall."},
	{"name": "ADRIAN", "gravity": 1.6, "air": 1.0, "length": 20000.0, "tint": Color(0.3, 0.72, 0.62), "blurb": "The world beyond the wormhole. Green, and waiting."},
]
const EASE_RATE := 3.0          # per second: gravity closes about 95% of the gap to the new world in a second

@export var target: Node2D      # what decides which world we are in: the car's body
@export var car: Node2D         # gets the air thickness

var index := 0
var world_name := "EARTH"
var gravity := 1.0              # the multiple in use right now, easing toward the world's own

var _base_gravity := 980.0

func _ready() -> void:
	_base_gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
	_apply()

func _physics_process(delta: float) -> void:
	if target == null:
		return
	index = _index_at(target.global_position.x)
	var world: Dictionary = WORLDS[index % WORLDS.size()]
	world_name = world["name"]
	gravity = lerpf(gravity, float(world["gravity"]), 1.0 - exp(-EASE_RATE * delta))
	if car != null:
		car.air = float(world["air"])
	_apply()

# Which world x is in: counts up forever (index % list size picks the world), because the list repeats.
func _index_at(x: float) -> int:
	var total := 0.0
	for world in WORLDS:
		total += float(world["length"])
	var laps := maxi(floori(x / total), 0)
	var left := x - laps * total
	for i in WORLDS.size():
		left -= float(WORLDS[i]["length"])
		if left < 0.0:
			return laps * WORLDS.size() + i
	return laps * WORLDS.size()

func _apply() -> void:
	PhysicsServer2D.area_set_param(get_viewport().find_world_2d().space, PhysicsServer2D.AREA_PARAM_GRAVITY, _base_gravity * gravity)

# The x where world `index` begins (the worlds follow each other along the track): the menu starts the car 300 px into it.
static func start_x(index: int) -> float:
	var at := 0.0
	for i in index:
		at += float(WORLDS[i % WORLDS.size()]["length"])
	return at
