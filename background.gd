extends Node2D

# Fades between the two skies. Earth gets the daytime sky (the crimson ruined city, clouds, smoke, near ruins, fog); every other world keeps the space sky
# (stars, nebula, planets). It reads the world's name from the Worlds node and eases `day` toward 1 or 0, so a change of world
# is a fade of about `FADE_TIME` seconds and not a jump.

const FADE_TIME := 1.2
const DAY_WORLD := "EARTH"

@export var worlds_path: NodePath = ^"../Worlds"

@onready var worlds: Node = get_node_or_null(worlds_path)
@onready var _space: Array[Node] = [$StarsLayer, $NebulaLayer, $PlanetsLayer, $MistLayer]
@onready var _day: Array[Node] = [$DaySky/Fade, $CloudsFar, $SmokeFar, $CloudsNear, $RuinsNear, $FogNear]

var day := 1.0          # 1 = full daytime sky, 0 = full space sky

func _ready() -> void:
	_apply()

func _process(delta: float) -> void:
	var target := 1.0 if worlds == null or worlds.world_name == DAY_WORLD else 0.0
	day = move_toward(day, target, delta / FADE_TIME)
	_apply()

func _apply() -> void:
	for layer in _space:
		layer.visible = day < 1.0
		layer.modulate.a = 1.0 - day
	for layer in _day:
		layer.visible = day > 0.0
		layer.modulate.a = day
