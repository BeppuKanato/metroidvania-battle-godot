class_name ContestIcon
extends RefCounted
## 試合のルールの絵。旗と王冠は、試合中に置かれるものと同じ形にして、見れば分かるようにする。


static func draw(on: CanvasItem, rule: StringName, at: Vector2, size: float, color: Color) -> void:
	match rule:
		&"flags": flag(on, at, size, color, 0.0)
		&"crown": crown(on, at, size, color)
		_: # 交わる2本の剣
			var s := size / 2.0
			for side: float in [-1.0, 1.0]:
				on.draw_line(at + Vector2(-0.75 * side, 0.75) * s, at + Vector2(0.8 * side, -0.85) * s, color, size * 0.11)
				on.draw_line(at + Vector2(-0.75 * side, 0.2) * s, at + Vector2(-0.2 * side, 0.75) * s, color, size * 0.09)


static func flag(on: CanvasItem, at: Vector2, size: float, color: Color, wave: float) -> void:
	var s := size / 2.0
	on.draw_line(at + Vector2(-0.6, 0.95) * s, at + Vector2(-0.6, -0.95) * s, Color("d9c8a0"), size * 0.09)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 6:
		var x := -0.55 + i * 0.28
		var y := sin(wave + i * 1.1) * 0.08 * i / 2.0
		top.append(at + Vector2(x, -0.9 + y) * s)
		low.append(at + Vector2(x, 0.05 + y) * s)
	low.reverse()
	top.append_array(low)
	on.draw_colored_polygon(top, color)


static func crown(on: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	var s := size / 2.0
	var shape := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.8, 0.6), Vector2(-0.95, -0.5), Vector2(-0.42, 0.0), Vector2(0, -0.8), Vector2(0.42, 0.0), Vector2(0.95, -0.5), Vector2(0.8, 0.6)]:
		shape.append(at + p * s)
	on.draw_colored_polygon(shape, color)
	for x: float in [-0.95, 0.0, 0.95]:
		on.draw_circle(at + Vector2(x, -0.55 if x != 0.0 else -0.88) * s, s * 0.13, color.lightened(0.4))
	on.draw_circle(at + Vector2(0, 0.28) * s, s * 0.16, Color("d8485a"))
