class_name GiftIcon
extends RefCounted
## 特別なアイテムの絵。

static func draw(on: CanvasItem, kind: StringName, at: Vector2, size: float) -> void:
	var s := size / 2.0
	var color: Color = (Happening.GIFTS[kind].color as Color) * 1.5
	color.a = 1.0
	match kind:
		&"storm": SkillIcon.draw(on, &"thunder", at, size * 1.1, color)
		&"giant":
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.85, -s * 0.05), at + Vector2(s * 0.35, -s * 0.05), at + Vector2(s * 0.35, s * 0.9), at + Vector2(-s * 0.35, s * 0.9), at + Vector2(-s * 0.35, -s * 0.05), at + Vector2(-s * 0.85, -s * 0.05)]), color)
		&"double":
			for o: Array in [[Vector2(s * 0.3, -s * 0.1), 0.5], [Vector2(-s * 0.2, s * 0.1), 1.0]]:
				var c := Color(color, o[1])
				on.draw_circle(at + o[0] + Vector2(0, -s * 0.4), s * 0.32, c)
				on.draw_colored_polygon(PackedVector2Array([at + o[0] + Vector2(-s * 0.2, -s * 0.15), at + o[0] + Vector2(s * 0.2, -s * 0.15), at + o[0] + Vector2(s * 0.45, s * 0.6), at + o[0] + Vector2(-s * 0.45, s * 0.6)]), c)
