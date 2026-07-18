class_name CombatDebug
extends Object





static var enabled := true


static func draw_shape(ci: CanvasItem, shape: Shape2D, xform: Transform2D, fill: Color, outline: Color) -> void:
	if shape == null:
		return
	ci.draw_set_transform_matrix(xform)
	if shape is RectangleShape2D:
		var r := Rect2(-shape.size / 2.0, shape.size)
		ci.draw_rect(r, fill, true)
		ci.draw_rect(r, outline, false, 1.5)
	elif shape is CircleShape2D:
		ci.draw_circle(Vector2.ZERO, shape.radius, fill)
		ci.draw_arc(Vector2.ZERO, shape.radius, 0.0, TAU, 32, outline, 1.5)
	elif shape is CapsuleShape2D:
		var pts := _capsule_points(shape.radius, shape.height)
		ci.draw_colored_polygon(pts, fill)
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, outline, 1.5)
	elif shape is ConvexPolygonShape2D:
		var poly: PackedVector2Array = shape.points
		if poly.size() >= 3:
			ci.draw_colored_polygon(poly, fill)
			var closed_poly := poly.duplicate()
			closed_poly.append(poly[0])
			ci.draw_polyline(closed_poly, outline, 1.5)
	ci.draw_set_transform_matrix(Transform2D())


static func _capsule_points(radius: float, height: float) -> PackedVector2Array:

	var pts := PackedVector2Array()
	var h := maxf(height / 2.0 - radius, 0.0)
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(Vector2(cos(a) * radius, -h + sin(a) * radius))
	for i in 17:
		var a := PI * i / 16.0
		pts.append(Vector2(cos(a) * radius, h + sin(a) * radius))
	return pts
