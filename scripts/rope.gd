class_name Rope
extends Node2D



@export var half_length := 516.0

const COLOR := Color(0.78, 0.62, 0.4)


func _ready() -> void:
	add_to_group("rope")


func x_min() -> float:
	return global_position.x - half_length


func x_max() -> float:
	return global_position.x + half_length


func _draw() -> void:
	draw_line(Vector2(-half_length, 0), Vector2(half_length, 0), COLOR, 3.0)
	draw_circle(Vector2(-half_length, 0), 5.0, COLOR)
	draw_circle(Vector2(half_length, 0), 5.0, COLOR)
