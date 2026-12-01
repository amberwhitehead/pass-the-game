extends "res://scenes/escape/walker.gd"
## One of the little green hosts: half-size and quick on its feet. aliens.gd tells it
## where to go.


func _init() -> void:
	model_scale = 0.52
	body_radius = 0.22
	body_height = 0.95
	speed = 0.75
	walk_pace = 1.35
