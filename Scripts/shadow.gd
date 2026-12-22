class_name Shadow
extends Node2D

## Soft oval shadow on the ground.

var radius = Vector2(30, 9)

func _draw():
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, radius.y / radius.x))
	draw_circle(Vector2.ZERO, radius.x, Color(0, 0, 0, 0.22))
