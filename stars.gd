extends Node2D

const COUNT := 320                  # stars per tile
const TILE := Vector2(1152, 648)    # one tile of stars; the layer repeats it in every direction
const SEED := 7                     # same seed, same stars every run

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for i in range(COUNT):
		var pos := Vector2(rng.randf_range(0.0, TILE.x), rng.randf_range(0.0, TILE.y))
		var radius: float = rng.randf_range(0.6, 1.8)
		var brightness: float = rng.randf_range(0.4, 1.0)
		draw_circle(pos, radius, Color(0.8, 0.85, 1.0, brightness))
