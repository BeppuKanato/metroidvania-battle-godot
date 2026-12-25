class_name SkillIcon
extends RefCounted
## 技の絵。玉、技の枠、店で使い回す。

static func draw(on: CanvasItem, skill: StringName, at: Vector2, size: float, color := Color.WHITE) -> void:
	var s := size / 2.0
	var thick := maxf(1.5, size * 0.09)
	var line := func(a: Vector2, b: Vector2, w := 1.0) -> void: on.draw_line(at + a * s, at + b * s, color, thick * w)
	match skill:
		&"hammer":
			line.call(Vector2(-0.5, 0.75), Vector2(0.2, -0.3), 1.2)
			on.draw_colored_polygon(_shape(at, s, [Vector2(-0.35, -0.5), Vector2(0.2, -0.95), Vector2(0.8, -0.2), Vector2(0.25, 0.25)]), color)
		&"combo":
			for i in 3:
				var o := (i - 1) * 0.42
				on.draw_colored_polygon(_shape(at, s, [Vector2(-0.6 + o, 0.7), Vector2(0.45 + o, -0.75), Vector2(-0.25 + o, 0.5)]), color)
		&"fire":
			on.draw_colored_polygon(_shape(at, s, [Vector2(0, -0.95), Vector2(0.5, -0.1), Vector2(0.55, 0.4), Vector2(0.25, 0.8), Vector2(-0.25, 0.8), Vector2(-0.55, 0.4), Vector2(-0.35, -0.1), Vector2(-0.12, 0.1)]), color)
		&"ice":
			for i in 3:
				var a := Vector2.from_angle(PI / 2.0 + i * PI / 3.0) * 0.85
				line.call(a, -a)
				for end: Vector2 in [a, -a]:
					line.call(end * 0.6, end * 0.6 + end.rotated(0.8) * 0.35, 0.8)
					line.call(end * 0.6, end * 0.6 + end.rotated(-0.8) * 0.35, 0.8)
		&"counter":
			on.draw_arc(at + Vector2(-0.45, 0) * s, s * 0.95, -1.05, 1.05, 16, color, thick * 1.6)
			line.call(Vector2(-0.75, 0), Vector2(0.1, 0))
			line.call(Vector2(-0.75, 0), Vector2(-0.45, -0.3))
			line.call(Vector2(-0.75, 0), Vector2(-0.45, 0.3))
		&"bow":
			on.draw_arc(at + Vector2(-0.25, 0) * s, s * 0.8, -1.4, 1.4, 16, color, thick * 1.2)
			line.call(Vector2(-0.12, -0.79), Vector2(-0.12, 0.79), 0.6)
			line.call(Vector2(-0.7, 0), Vector2(0.9, 0))
			line.call(Vector2(0.9, 0), Vector2(0.6, -0.22))
			line.call(Vector2(0.9, 0), Vector2(0.6, 0.22))
		&"bomb":
			on.draw_circle(at + Vector2(-0.1, 0.2) * s, s * 0.6, color)
			line.call(Vector2(0.3, -0.25), Vector2(0.55, -0.6))
			on.draw_circle(at + Vector2(0.65, -0.72) * s, s * 0.16, color)
		&"hook":
			line.call(Vector2(0, 0.9), Vector2(0, -0.3))
			on.draw_arc(at + Vector2(0, -0.35) * s, s * 0.5, PI * 0.15, PI * 1.5, 14, color, thick)
		&"dash":
			for i in 3:
				var o := -0.7 + i * 0.5
				line.call(Vector2(o, -0.55), Vector2(o + 0.45, 0))
				line.call(Vector2(o + 0.45, 0), Vector2(o, 0.55))


static func _shape(at: Vector2, s: float, points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(at + p * s)
	return out
