class_name StatIcon
extends RefCounted
## かけらで上がる能力の絵。ハート=体力、剣=攻撃、二重の矢=速さ、上向きの矢=跳躍、時計=技の早さ。


static func draw(on: CanvasItem, stat: String, at: Vector2, size: float, color: Color) -> void:
	var s := size / 2.0
	var thick := maxf(1.5, size * 0.13)
	match stat:
		"hp":
			on.draw_circle(at + Vector2(-0.4, -0.25) * s, s * 0.48, color)
			on.draw_circle(at + Vector2(0.4, -0.25) * s, s * 0.48, color)
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.84, -0.05) * s, at + Vector2(0, -0.35) * s, at + Vector2(0.84, -0.05) * s, at + Vector2(0, 0.9) * s]), color)
		"attack":
			on.draw_line(at + Vector2(-0.3, 0.3) * s, at + Vector2(0.85, -0.85) * s, color, thick * 1.5)
			on.draw_line(at + Vector2(-0.85, 0.85) * s, at + Vector2(-0.3, 0.3) * s, color, thick)
			on.draw_line(at + Vector2(-0.65, -0.05) * s, at + Vector2(0.05, 0.65) * s, color, thick)
		"speed":
			for x: float in [-0.7, 0.05]:
				on.draw_polyline(PackedVector2Array([at + Vector2(x, -0.7) * s, at + Vector2(x + 0.65, 0) * s, at + Vector2(x, 0.7) * s]), color, thick)
		"jump":
			on.draw_polyline(PackedVector2Array([at + Vector2(-0.65, -0.15) * s, at + Vector2(0, -0.85) * s, at + Vector2(0.65, -0.15) * s]), color, thick)
			on.draw_line(at + Vector2(0, -0.75) * s, at + Vector2(0, 0.5) * s, color, thick)
			on.draw_line(at + Vector2(-0.6, 0.85) * s, at + Vector2(0.6, 0.85) * s, color, thick)
		"quick":
			on.draw_arc(at, s * 0.8, 0, TAU, 20, color, thick)
			on.draw_polyline(PackedVector2Array([at + Vector2(0, -0.5) * s, at, at + Vector2(0.4, 0.2) * s]), color, thick)
