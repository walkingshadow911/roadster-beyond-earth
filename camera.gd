extends Camera2D

@export var target: Node2D   # what to follow; set in the Inspector

func _process(_delta: float) -> void:
	if target:
		global_position = target.global_position
