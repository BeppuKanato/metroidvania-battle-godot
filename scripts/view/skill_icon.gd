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
		&"spear":
			line.call(Vector2(-0.75, 0.75), Vector2(0.4, -0.4), 1.1)
			on.draw_colored_polygon(_shape(at, s, [Vector2(0.9, -0.9), Vector2(0.62, -0.12), Vector2(0.12, -0.62)]), color)
		&"claw":
			for i in 3:
				var o := (i - 1) * 0.45
				on.draw_arc(at + Vector2(o - 0.75, 0) * s, s * 0.95, -0.75, 0.75, 10, color, thick * 1.2)
		&"iai":
			line.call(Vector2(-0.95, 0.35), Vector2(0.95, -0.35), 1.3)
			line.call(Vector2(-0.5, -0.35), Vector2(0.3, -0.62), 0.7)
			line.call(Vector2(-0.3, 0.65), Vector2(0.5, 0.38), 0.7)
		&"thunder":
			on.draw_colored_polygon(_shape(at, s, [Vector2(0.25, -0.95), Vector2(-0.5, 0.15), Vector2(-0.05, 0.15), Vector2(-0.25, 0.95), Vector2(0.55, -0.2), Vector2(0.08, -0.2)]), color)
		&"gravity":
			on.draw_circle(at, s * 0.28, color)
			for i in 3:
				var a := TAU * i / 3.0
				on.draw_arc(at, s * 0.75, a, a + 1.4, 10, color, thick)
		&"trap":
			line.call(Vector2(-0.85, 0.6), Vector2(0.85, 0.6), 1.3)
			for i in 4:
				var x := -0.63 + i * 0.42
				on.draw_colored_polygon(_shape(at, s, [Vector2(x - 0.18, 0.5), Vector2(x, -0.45), Vector2(x + 0.18, 0.5)]), color)
		&"boomerang":
			line.call(Vector2(-0.7, 0.6), Vector2(0.15, -0.65), 2.0)
			line.call(Vector2(0.1, -0.6), Vector2(0.8, 0.5), 2.0)
		&"poison":
			on.draw_circle(at + Vector2(0, 0.25) * s, s * 0.6, color)
			on.draw_rect(Rect2(at + Vector2(-0.2, -0.75) * s, Vector2(0.4, 0.6) * s), color)
			line.call(Vector2(-0.32, -0.8), Vector2(0.32, -0.8))
		&"shield":
			on.draw_colored_polygon(_shape(at, s, [Vector2(-0.7, -0.75), Vector2(0, -0.95), Vector2(0.7, -0.75), Vector2(0.62, 0.2), Vector2(0, 0.95), Vector2(-0.62, 0.2)]), color)
		&"wind":
			for i in 3:
				var y := -0.55 + i * 0.5
				line.call(Vector2(-0.85, y), Vector2(0.3 + i * 0.12, y))
				on.draw_arc(at + Vector2(0.3 + i * 0.12, y - 0.22) * s, s * 0.22, -PI * 0.9, PI / 2.0, 8, color, thick)
		&"wall":
			for row in 3:
				var y := -0.75 + row * 0.52
				var gap := 0.0 if row % 2 else 0.35
				on.draw_rect(Rect2(at + Vector2(-0.8, y) * s, Vector2(0.75 + gap, 0.42) * s), color)
				on.draw_rect(Rect2(at + Vector2(0.05 + gap, y) * s, Vector2(0.75 - gap, 0.42) * s), color)
		&"decoy":
			TreasureIcon.draw(on, at + Vector2(-0.12, 0.1) * s, size * 0.85, color)
			line.call(Vector2(0.65, -0.95), Vector2(0.65, -0.35), 1.4)
			on.draw_circle(at + Vector2(0.65, -0.08) * s, s * 0.11, color)
		&"arm_std", &"arm_heavy", &"arm_light", &"arm_long": # 性能違いを、刃の太さと長さで見せる
			var long: float = { &"arm_std": 0.7, &"arm_heavy": 0.75, &"arm_light": 0.35, &"arm_long": 0.95 }[skill]
			var wide: float = { &"arm_std": 1.7, &"arm_heavy": 3.4, &"arm_light": 1.5, &"arm_long": 1.3 }[skill]
			line.call(Vector2(-0.35, 0.35), Vector2(long, -long), wide)
			line.call(Vector2(-0.85, 0.85), Vector2(-0.35, 0.35), 1.2)
			line.call(Vector2(-0.65, 0.05), Vector2(-0.05, 0.65), 1.2)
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
