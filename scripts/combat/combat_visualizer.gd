class_name CombatVisualizer
extends Node2D



var _entries: Array[Dictionary] = []


func _ready() -> void:
	z_index = 100


func add_area(area: Area2D, color_cb: Callable) -> void:
	_entries.append({"area": area, "cb": color_cb})


func _process(_delta: float) -> void:
	visible = CombatDebug.enabled
	if visible:
		queue_redraw()


func _draw() -> void:
	if not CombatDebug.enabled:
		return
	for e in _entries:
		var color: Color = e.cb.call()
		if color.a <= 0.0:
			continue
		var area: Area2D = e.area
		for child in area.get_children():
			if child is CollisionShape2D and child.shape and not child.disabled:
				var xf: Transform2D = global_transform.affine_inverse() * child.global_transform
				var fill := Color(color.r, color.g, color.b, color.a * 0.22)
				CombatDebug.draw_shape(self, child.shape, xf, fill, color)
